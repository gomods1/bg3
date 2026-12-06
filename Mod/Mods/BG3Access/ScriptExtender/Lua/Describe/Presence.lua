-- Scene descriptions (Describe/Scenes) were written offline for any party and can name a companion
-- who is not there: "Te alejas con miedo; Wyll lo fulmina con la mirada" was said in Raphael's
-- House of Hope with Wyll never recruited (Tav, Gale, Shadowheart; 2026-12-06). Presence.Filter
-- leaves out the parts that name an absent companion: a clause after "; " goes alone, a sentence
-- whose first clause names one goes whole (no case changes in code: the next clause would start
-- in lower case). Pure: the absent names come from the caller (Game/Origins.Absent).
local Presence = {}

-- Whether name stands in s as a whole word (no letter, digit or non-ASCII byte touching it).
local function hasWord(s, name)
    local from = 1
    while true do
        local i, j = s:find(name, from, true)
        if not i then return false end
        local before = i > 1 and s:sub(i - 1, i - 1) or ""
        local after = s:sub(j + 1, j + 1)
        local function letter(c) return c ~= "" and (c:match("[%w]") or c:byte() >= 128) end
        if not letter(before) and not letter(after) then return true end
        from = j + 1
    end
end

local function namesAny(s, names)
    for _, n in ipairs(names) do
        if n ~= "" and hasWord(s, n) then return true end
    end
    return false
end

-- text without the clauses and sentences that name any of absent (a list of names); nil when
-- nothing is left.
function Presence.Filter(text, absent)
    if not text or not absent or #absent == 0 or not namesAny(text, absent) then return text end
    local out = {}
    -- Sentences: up to a ".", "!", "?" or "…" followed by a space or the end.
    local pos = 1
    while pos <= #text do
        local i, j = text:find("[%.!%?]+%s", pos)
        local sentence, sep
        if i then
            sentence, sep = text:sub(pos, i - 1), text:sub(i, j)
            pos = j + 1
        else
            sentence, sep = text:sub(pos), ""
            local k = sentence:find("[%.!%?]+$")
            if k then sentence, sep = sentence:sub(1, k - 1), sentence:sub(k) end
            pos = #text + 1
        end
        local clauses = {}
        local cpos = 1
        while true do
            local a, b = sentence:find("; ", cpos, true)
            clauses[#clauses + 1] = sentence:sub(cpos, (a or #sentence + 1) - 1)
            if not a then break end
            cpos = b + 1
        end
        if not namesAny(clauses[1], absent) then
            local kept = {}
            for _, c in ipairs(clauses) do
                if not namesAny(c, absent) then kept[#kept + 1] = c end
            end
            out[#out + 1] = table.concat(kept, "; ") .. sep
        end
    end
    local result = table.concat(out):gsub("%s+$", "")
    if result == "" then return nil end
    return result
end

return Presence
