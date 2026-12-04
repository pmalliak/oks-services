-- Sounds.lua: the sound played for a new request. Built-in game sounds, plus
-- every sound other addons share through LibSharedMedia (EllesmereUI, ElvUI...).
local ADDON, ns = ...

-- name, SOUNDKIT key, sound kit id (used when the key is missing).
local BUILTIN = {
    { "Whisper", "TELL_MESSAGE", 3081 },
    { "Ready check", "READY_CHECK", 8960 },
    { "Raid warning", "RAID_WARNING", 8959 },
    { "Alarm clock", "ALARM_CLOCK_WARNING_3", 12889 },
    { "Map ping", "MAP_PING", 3175 },
    { "Queue ready", "PVP_THROUGH_QUEUE", 8458 },
    { "Coins", "LOOT_WINDOW_COIN_SOUND", 120 },
    { "Auction house", "AUCTION_WINDOW_OPEN", 5274 },
    { "Bell toast", "UI_BNET_TOAST", 18019 },
}

local function LSM()
    return LibStub and LibStub("LibSharedMedia-3.0", true)
end

-- Every choice as a list of names. Shared sounds start with "LSM: ".
function ns.SoundList()
    local list = {}
    for _, s in ipairs(BUILTIN) do list[#list + 1] = s[1] end
    local lsm = LSM()
    if lsm then
        local ok, names = pcall(lsm.List, lsm, "sound")
        if ok and type(names) == "table" then
            for _, n in ipairs(names) do
                if n ~= "None" then list[#list + 1] = "LSM: " .. n end
            end
        end
    end
    return list
end

function ns.SoundName()
    return ns.DB().soundName or "Whisper"
end

-- Plays the chosen sound (or `name` for a preview) on the Master channel.
function ns.PlayAlert(name)
    name = name or ns.SoundName()
    local shared = name:match("^LSM: (.+)$")
    if shared then
        local lsm = LSM()
        local file = lsm and lsm:Fetch("sound", shared, true)
        if file then
            PlaySoundFile(file, "Master")
            return
        end
        name = "Whisper"   -- the addon that shared it is gone
    end
    for _, s in ipairs(BUILTIN) do
        if s[1] == name then
            local id = SOUNDKIT and SOUNDKIT[s[2]] or s[3]
            pcall(PlaySound, id, "Master")
            return
        end
    end
    pcall(PlaySound, SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081, "Master")
end

-- Steps to the next (or previous, step = -1) sound, plays it and saves it.
function ns.CycleSound(step)
    local list = ns.SoundList()
    local cur, at = ns.SoundName(), 1
    for i, n in ipairs(list) do if n == cur then at = i end end
    local nextName = list[((at - 1 + (step or 1)) % #list) + 1]
    ns.DB().soundName = nextName
    ns.PlayAlert(nextName)
    return nextName
end
