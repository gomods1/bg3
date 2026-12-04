-- Description data (the visual descriptions for blind players): JSON files shipped in the mod's
-- pak under Mods/BG3Access/Descriptions/<language>/<set>.json, read with Ext.IO.LoadFile(path,
-- "data") the first time a set is needed and kept. A key missing in the player's language falls
-- back along Strings.LanguageChain (es-419 -> es -> en). Sets: "images" (loading screens,
-- gazette pictures, the illithid brain...), "videos" (timed tracks of the intro films) and one
-- set per dialogue for the cinematic scenes ("scenes/<dialog name>").
local Log = Ext.Require("Core/Log.lua")
local Strings = Ext.Require("Core/Strings.lua")

local Data = {}

local ROOT = "Mods/BG3Access/Descriptions/"

local cache = {} -- "<code>/<set>" -> table, or false when missing/broken

local function load(code, set)
    local key = code .. "/" .. set
    if cache[key] == nil then
        local ok, text = pcall(Ext.IO.LoadFile, ROOT .. key .. ".json", "data")
        local parsed = false
        if ok and text and text ~= "" then
            local ok2, t = pcall(Ext.Json.Parse, text)
            if ok2 and type(t) == "table" then parsed = t
            else Log.Error("descriptions: cannot parse " .. key) end
        end
        cache[key] = parsed
    end
    return cache[key] or nil
end

-- The whole set in the first language that has it (for tracks read in order), or nil.
function Data.Set(set)
    for _, code in ipairs(Strings.LanguageChain()) do
        local t = load(code, set)
        if t then return t end
    end
    return nil
end

-- Character names in translated descriptions are tokens "{{n<k>}}" (tools/scenes/
-- translate_descriptions.py: only English and Spanish game text was at hand); names.json maps
-- them to loca handles, so the game's own name in the player's language is spoken.
local names = nil

local function fillNames(text)
    if not text:find("{{", 1, true) then return text end
    if names == nil then
        local ok, raw = pcall(Ext.IO.LoadFile, ROOT .. "names.json", "data")
        local ok2, t = false, nil
        if ok and raw then ok2, t = pcall(Ext.Json.Parse, raw) end
        names = (ok2 and type(t) == "table") and t or {}
    end
    return (text:gsub("{{(n%d+)}}", function(id)
        local handle = names[id]
        local ok, name = pcall(Ext.Loca.GetTranslatedString, handle or "")
        if ok and name and name ~= "" then return name end
        return ""
    end))
end

function Data.FillNames(text)
    return type(text) == "string" and fillNames(text) or text
end

local function fill(v)
    if type(v) == "string" then return fillNames(v) end
    if type(v) ~= "table" then return v end
    local out = {}
    for i, beat in ipairs(v) do
        out[i] = { beat[1], type(beat[2]) == "string" and fillNames(beat[2]) or beat[2] }
    end
    return out
end

-- Entry id of set in the player's language (falling back along the chain), or nil. An empty
-- string means "nothing worth saying" (decorative) and is returned as nil.
function Data.Get(set, id)
    if not id then return nil end
    for _, code in ipairs(Strings.LanguageChain()) do
        local t = load(code, set)
        local v = t and t[id]
        if v ~= nil then
            if v == "" then return nil end
            return fill(v)
        end
    end
    return nil
end

-- Forget what was loaded (language change, hot reload of the data).
function Data.Reset()
    cache = {}
    names = nil
end

return Data
