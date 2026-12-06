-- Client <-> server channels (SE NetChannel API, verified present in SE v32). Required by both
-- bootstraps so each side registers the same names. The server half answers read-only queries
-- about game state that only the server knows (Server/Queries); it never acts for the player.
local Threads = Ext.Require("Core/Threads.lua")

local Channels = {}

-- Door states: request { uuids = { uuid, ... } } -> reply { [uuid] = { opened = bool, locked = bool } }
Channels.DoorStates = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_DoorStates")

-- Trap states: request { uuids } -> reply { [uuid] = { discovered = bool } } (Server/Queries:
-- discovered = not invisible)
Channels.TrapStates = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_TrapStates")

-- World items: request { uuids } -> reply { [uuid] = { description (text), value, rarity (enum
-- name, "Common"...), weight (kg), locked, movable } } (Server/Queries: the item's template and Value component; the client's
-- item entity carries neither the template nor its description)
Channels.ItemInfo = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_ItemInfo")

-- Places the party has been: request { character = uuid } -> reply { places = { { name,
-- position = {x,y,z} (where the party entered it), current = bool } } } (Server/Places)
Channels.Places = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Places")

-- Characters' relation to a party member: request { uuids, to = uuid } -> reply { [uuid] =
-- "enemy" / "ally" / "neutral" } (Server/Queries: Osiris IsEnemy / IsAlly)
Channels.Relations = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Relations")

-- A character's details: request { uuid } -> reply Game/CharacterInfo.ReadEntity of the server's
-- entity (the client keeps far characters as visuals only).
Channels.CharacterInfo = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_CharacterInfo")

-- Who sees a character: request { uuids, target = uuid } -> reply { [uuid] = { sees = bool,
-- spotsSneakers = bool } } (Server/Queries: Osiris CanSee(uuid, target), CanSpotSneakers(uuid))
Channels.Watchers = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Watchers")

-- Line of sight for the terrain scanner (Combat/Scanner): request { points = { {x,y,z}, ... },
-- height = the walker's height, watchers = { uuid, ... } } -> reply { seen = { { watcher index,
-- ... } per point }, roof = { bool per point } }: who would see a character standing at each
-- point (Game/Terrain rays, run on the server; the eye is the top of each watcher's bound), and
-- whether something stands overhead.
Channels.Sightlines = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Sightlines")

-- The player's marks (Server/Marks): request { op = "list" | "add" (name, position) | "remove"
-- (id), character = uuid } -> reply { marks = { { id, name, position } } } on its level
Channels.Marks = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Marks")

-- Read signposts (Server/Signposts): request { uuid, text } stores what a sign said (reply {});
-- request { character = uuid } -> reply { signposts = { { uuid, text, position } } } on its level
Channels.RememberSignpost = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_RememberSignpost")
Channels.Signposts = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Signposts")

-- Dialogue scenes (Server/Scenes -> Describe/Scenes): broadcast when a dialogue the player watches
-- moves to another node: { inst = number, dialog = "<dialog file name>", node = "<node uuid>" };
-- { inst, ended = true } when it ends.
Channels.SceneNode = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_SceneNode")

-- Hidden things found (Server/Discoveries -> Exploration/Discoveries), broadcast when a party
-- member wins the game's hidden-item check: { finder = uuid, thing = uuid, buried = bool }.
Channels.Found = Ext.Net.CreateChannel(ModuleUUID, "BG3Access_Found")

-- Client: channel:RequestToServer(data, onReply) sent from the game thread (net sends are not safe
-- from the UI thread) with onReply on the UI side (replies are read with the UI). See Core/Threads.
function Channels.Ask(name, channel, data, onReply)
    Threads.Main(name, function()
        channel:RequestToServer(data, Threads.UiFn(name .. " reply", onReply))
    end)
end

return Channels
