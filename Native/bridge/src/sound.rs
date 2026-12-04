//! Sound cues: a small stereo mixer on the default output device (cpal, WASAPI shared mode).
//! Cues are WAV files in `bin\BG3Access\sounds` (decoded with hound on first use, kept in memory,
//! mixed down to mono so they can be panned). Messages from Lua (channel.rs):
//!   `sound play <name> <pan> <gain> <pitch>`         one shot; name is a path under sounds\ without
//!                                                    ".wav" ("interactables/door"); pan -1 (left)
//!                                                    .. 1 (right), gain 0..1, pitch 1 = as recorded
//!   `sound loop <slot> <name> <pan> <gain> <pitch>`  a looping voice in a named slot; the same cue
//!                                                    in the same slot only changes pan/gain/pitch
//!   `sound stop <slot>` / `sound stopall`
//!   `sound volume <gain>`                            master volume 0..1
//! Pan is equal-power. Playback runs on its own thread; failures are logged, never fatal.

use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, OnceLock};

const MAX_VOICES: usize = 48;

struct Cue {
    samples: Arc<Vec<f32>>, // mono
    rate: f32,
}

struct Voice {
    cue: Arc<Vec<f32>>,
    pos: f64,
    step: f64, // cue frames per output frame (cue rate / device rate * pitch)
    left: f32,
    right: f32,
    looping: bool,
    slot: Option<String>,
    name: String,
    cue_rate: f32,
}

struct Mixer {
    voices: Vec<Voice>,
    master: f32,
    device_rate: f32,
}

struct State {
    dir: PathBuf,
    mixer: Arc<Mutex<Mixer>>,
    cues: Mutex<HashMap<String, Arc<Cue>>>,
}

static STATE: OnceLock<State> = OnceLock::new();

fn gains(pan: f32, gain: f32) -> (f32, f32) {
    let p = pan.clamp(-1.0, 1.0);
    let angle = (p + 1.0) * std::f32::consts::FRAC_PI_4; // 0 .. pi/2
    let g = gain.clamp(0.0, 1.0);
    (angle.cos() * g, angle.sin() * g)
}

fn load_cue(path: &Path) -> Result<Cue, String> {
    let mut reader = hound::WavReader::open(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let spec = reader.spec();
    let channels = spec.channels.max(1) as usize;
    let raw: Vec<f32> = match spec.sample_format {
        hound::SampleFormat::Float => reader.samples::<f32>().filter_map(Result::ok).collect(),
        hound::SampleFormat::Int => {
            let scale = 1.0 / (1i64 << (spec.bits_per_sample.saturating_sub(1))) as f32;
            if spec.bits_per_sample == 8 {
                // 8-bit WAV is unsigned; hound returns it as i8 already centred.
                reader.samples::<i8>().filter_map(Result::ok).map(|s| s as f32 / 128.0).collect()
            } else {
                reader.samples::<i32>().filter_map(Result::ok).map(|s| s as f32 * scale).collect()
            }
        }
    };
    let samples: Vec<f32> = raw.chunks(channels).map(|c| c.iter().sum::<f32>() / channels as f32).collect();
    Ok(Cue { samples: Arc::new(samples), rate: spec.sample_rate as f32 })
}

fn cue(state: &State, name: &str) -> Option<Arc<Cue>> {
    if name.contains("..") || name.contains(':') {
        return None;
    }
    let mut cues = state.cues.lock().ok()?;
    if let Some(c) = cues.get(name) {
        return Some(c.clone());
    }
    let path = state.dir.join(format!("{}.wav", name.replace('/', "\\")));
    match load_cue(&path) {
        Ok(c) => {
            let c = Arc::new(c);
            cues.insert(name.to_string(), c.clone());
            Some(c)
        }
        Err(e) => {
            crate::log::info(&format!("sound: {e}"));
            None
        }
    }
}

fn mix(mixer: &mut Mixer, out: &mut [f32], channels: usize) {
    for s in out.iter_mut() {
        *s = 0.0;
    }
    let master = mixer.master;
    for v in mixer.voices.iter_mut() {
        let len = v.cue.len() as f64;
        if len < 2.0 {
            v.pos = f64::MAX;
            continue;
        }
        for frame in out.chunks_mut(channels) {
            if v.pos >= len - 1.0 {
                if v.looping {
                    v.pos %= len - 1.0;
                } else {
                    v.pos = f64::MAX;
                    break;
                }
            }
            let i = v.pos as usize;
            let t = (v.pos - i as f64) as f32;
            let s = v.cue[i] * (1.0 - t) + v.cue[i + 1] * t;
            if channels >= 2 {
                frame[0] += s * v.left * master;
                frame[1] += s * v.right * master;
            } else {
                frame[0] += s * (v.left + v.right) * 0.5 * master;
            }
            v.pos += v.step;
        }
    }
    mixer.voices.retain(|v| v.pos != f64::MAX);
    for s in out.iter_mut() {
        *s = s.clamp(-1.0, 1.0);
    }
}

fn run_stream(mixer: Arc<Mutex<Mixer>>) -> Result<(), String> {
    let host = cpal::default_host();
    let device = host.default_output_device().ok_or("no output device")?;
    let supported = device.default_output_config().map_err(|e| e.to_string())?;
    let format = supported.sample_format();
    let config: cpal::StreamConfig = supported.into();
    let channels = config.channels as usize;
    if let Ok(mut m) = mixer.lock() {
        m.device_rate = config.sample_rate.0 as f32;
    }
    let err = |e| crate::log::info(&format!("sound stream: {e}"));
    let stream = match format {
        cpal::SampleFormat::F32 => {
            let m = mixer.clone();
            device.build_output_stream(
                &config,
                move |data: &mut [f32], _| {
                    if let Ok(mut mx) = m.lock() {
                        mix(&mut mx, data, channels);
                    } else {
                        data.iter_mut().for_each(|s| *s = 0.0);
                    }
                },
                err,
                None,
            )
        }
        cpal::SampleFormat::I16 => {
            let m = mixer.clone();
            let mut buf: Vec<f32> = Vec::new();
            device.build_output_stream(
                &config,
                move |data: &mut [i16], _| {
                    buf.resize(data.len(), 0.0);
                    if let Ok(mut mx) = m.lock() {
                        mix(&mut mx, &mut buf, channels);
                    } else {
                        buf.iter_mut().for_each(|s| *s = 0.0);
                    }
                    for (d, s) in data.iter_mut().zip(buf.iter()) {
                        *d = (s * i16::MAX as f32) as i16;
                    }
                },
                err,
                None,
            )
        }
        other => return Err(format!("unsupported sample format {other:?}")),
    }
    .map_err(|e| e.to_string())?;
    stream.play().map_err(|e| e.to_string())?;
    crate::log::info(&format!("sound: {} Hz, {} channels, {:?}", config.sample_rate.0, channels, format));
    // The stream lives as long as this thread (cpal streams are not Send on every platform).
    loop {
        std::thread::park();
    }
}

/// Starts the mixer thread; dir is the bridge's folder (`bin\BG3Access`).
pub fn start(dir: &Path) {
    let mixer = Arc::new(Mutex::new(Mixer { voices: Vec::new(), master: 1.0, device_rate: 48000.0 }));
    let state = State { dir: dir.join("sounds"), mixer: mixer.clone(), cues: Mutex::new(HashMap::new()) };
    if STATE.set(state).is_err() {
        return;
    }
    std::thread::spawn(move || {
        if let Err(e) = run_stream(mixer) {
            crate::log::info(&format!("sound: no output ({e})"));
        }
    });
}

fn num(s: Option<&&str>, default: f32) -> f32 {
    s.and_then(|v| v.parse::<f32>().ok()).filter(|v| v.is_finite()).unwrap_or(default)
}

fn add_voice(name: &str, slot: Option<&str>, pan: f32, gain: f32, pitch: f32, looping: bool) -> Result<(), String> {
    let state = STATE.get().ok_or("sound not started")?;
    let c = cue(state, name).ok_or_else(|| format!("no cue '{name}'"))?;
    let (left, right) = gains(pan, gain);
    let mut m = state.mixer.lock().map_err(|_| "mixer poisoned")?;
    let device_rate = m.device_rate;
    let step = (c.rate / device_rate * pitch.clamp(0.25, 4.0)) as f64;
    if let Some(slot) = slot {
        if let Some(v) = m.voices.iter_mut().find(|v| v.slot.as_deref() == Some(slot)) {
            if v.name == name {
                v.left = left;
                v.right = right;
                v.step = (v.cue_rate / device_rate * pitch.clamp(0.25, 4.0)) as f64;
                return Ok(());
            }
        }
        m.voices.retain(|v| v.slot.as_deref() != Some(slot));
    }
    if m.voices.len() >= MAX_VOICES {
        // The oldest one-shot goes first.
        if let Some(i) = m.voices.iter().position(|v| !v.looping) {
            m.voices.remove(i);
        } else {
            return Err("too many voices".into());
        }
    }
    m.voices.push(Voice {
        cue: c.samples.clone(),
        pos: 0.0,
        step,
        left,
        right,
        looping,
        slot: slot.map(str::to_string),
        name: name.to_string(),
        cue_rate: c.rate,
    });
    Ok(())
}

/// Handles the text after `sound `.
pub fn command(rest: &str) -> Result<(), String> {
    let args: Vec<&str> = rest.split(' ').filter(|s| !s.is_empty()).collect();
    match args.as_slice() {
        ["play", name, more @ ..] => add_voice(name, None, num(more.first(), 0.0), num(more.get(1), 1.0), num(more.get(2), 1.0), false),
        ["loop", slot, name, more @ ..] => add_voice(name, Some(slot), num(more.first(), 0.0), num(more.get(1), 1.0), num(more.get(2), 1.0), true),
        ["stop", slot] => {
            let state = STATE.get().ok_or("sound not started")?;
            state.mixer.lock().map_err(|_| "mixer poisoned")?.voices.retain(|v| v.slot.as_deref() != Some(*slot));
            Ok(())
        }
        ["stopall"] => {
            let state = STATE.get().ok_or("sound not started")?;
            state.mixer.lock().map_err(|_| "mixer poisoned")?.voices.clear();
            Ok(())
        }
        ["volume", g] => {
            let state = STATE.get().ok_or("sound not started")?;
            state.mixer.lock().map_err(|_| "mixer poisoned")?.master = num(Some(g), 1.0).clamp(0.0, 1.0);
            Ok(())
        }
        _ => Err(format!("bad sound command '{rest}'")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pan_is_equal_power() {
        let (l, r) = gains(0.0, 1.0);
        assert!((l - r).abs() < 1e-6 && (l * l + r * r - 1.0).abs() < 1e-5);
        let (l, r) = gains(-1.0, 1.0);
        assert!((l - 1.0).abs() < 1e-6 && r.abs() < 1e-6);
        let (l, r) = gains(1.0, 0.5);
        assert!(l.abs() < 1e-6 && (r - 0.5).abs() < 1e-6);
    }

    #[test]
    fn one_shot_plays_once_and_ends() {
        let cue = Arc::new(vec![0.5f32; 10]);
        let mut m = Mixer { voices: vec![], master: 1.0, device_rate: 10.0 };
        m.voices.push(Voice { cue: cue.clone(), pos: 0.0, step: 1.0, left: 1.0, right: 0.0, looping: false, slot: None, name: "x".into(), cue_rate: 10.0 });
        let mut out = vec![0.0f32; 40]; // 20 stereo frames
        mix(&mut m, &mut out, 2);
        assert_eq!(out[0], 0.5);
        assert_eq!(out[1], 0.0);
        assert_eq!(out[38], 0.0, "silent after the cue");
        assert!(m.voices.is_empty());
    }

    #[test]
    fn loop_keeps_playing() {
        let cue = Arc::new(vec![0.25f32; 4]);
        let mut m = Mixer { voices: vec![], master: 1.0, device_rate: 10.0 };
        m.voices.push(Voice { cue, pos: 0.0, step: 1.0, left: 0.0, right: 1.0, looping: true, slot: Some("a".into()), name: "x".into(), cue_rate: 10.0 });
        let mut out = vec![0.0f32; 40];
        mix(&mut m, &mut out, 2);
        assert_eq!(out[39], 0.25);
        assert_eq!(m.voices.len(), 1);
    }
}
