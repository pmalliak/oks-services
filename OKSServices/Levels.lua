-- Levels.lua: the level of each player who asked, when the game lets us see
-- it: once they are in your group, or when they are your target, under your
-- mouse or have a nameplate shown. "?" means not seen yet; clicking it sends
-- a /who for that player.
local ADDON, ns = ...

-- Conjured water and food by the level that can use them.
local WATER = { { 55, "Crystal Water" }, { 45, "Sparkling Water" }, { 35, "Mineral Water" },
    { 25, "Spring Water" }, { 15, "Purified Water" }, { 5, "Fresh Water" }, { 0, "Water" } }
local FOOD = { { 55, "Cinnamon Roll" }, { 45, "Sweet Roll" }, { 35, "Sourdough" },
    { 25, "Pumpernickel" }, { 15, "Rye" }, { 5, "Bread" }, { 0, "Muffin" } }

local function Best(list, level)
    for _, e in ipairs(list) do
        if level >= e[1] then return e[2] end
    end
end

local function Readable(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end

-- Reads the level from a unit token if that unit is the asker.
local function FromUnit(unit, req)
    if not UnitExists(unit) or not UnitIsPlayer(unit) then return end
    local name = UnitName(unit)
    if not Readable(name) or name ~= req.name then return end
    local level = UnitLevel(unit)
    if Readable(level) and type(level) == "number" and level > 0 then return level end
end

local function Look(req)
    if ns.InGroup(req.name) then
        local level = UnitLevel(req.name)
        if Readable(level) and type(level) == "number" and level > 0 then return level end
    end
    for _, unit in ipairs({ "target", "mouseover", "focus" }) do
        local l = FromUnit(unit, req)
        if l then return l end
    end
    if C_NamePlate and C_NamePlate.GetNamePlates then
        for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
            if unit then
                local l = FromUnit(unit, req)
                if l then return l end
            end
        end
    end
end

function ns.UpdateLevels()
    local changed = false
    for _, req in ipairs(ns.requests) do
        if not req.level then
            local ok, l = pcall(Look, req)
            if ok and l then
                req.level = l
                changed = true
            end
        end
    end
    if changed then ns.Changed() end
end

-- "Lv 37" plus the water or food rank that fits, when they asked for it.
function ns.LevelText(req)
    if not req.level then return "|cff808080Lv ?|r" end
    local hints = {}
    for _, f in ipairs(req.found) do
        if f.group == "water" then hints[#hints + 1] = Best(WATER, req.level) end
        if f.group == "food" then hints[#hints + 1] = Best(FOOD, req.level) end
    end
    local text = "|cffffffffLv " .. req.level .. "|r"
    if #hints > 0 then text = text .. " |cff69ccf0(" .. table.concat(hints, ", ") .. ")|r" end
    return text
end

-- A /who for one player. Called from a click, which the game asks for.
local whoFor
function ns.Who(req)
    if req.level or not (C_FriendList and C_FriendList.SendWho) then return end
    whoFor = req
    if C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi, false) end
    pcall(C_FriendList.SendWho, ('n-"%s"'):format(req.name))
end

local function OnWho()
    if not whoFor then return end
    local req = whoFor
    whoFor = nil
    for i = 1, (C_FriendList.GetNumWhoResults() or 0) do
        local info = C_FriendList.GetWhoInfo(i)
        if info and Readable(info.fullName) and Ambiguate(info.fullName, "none") == req.name and info.level then
            req.level = info.level
            if not req.class and info.filename then req.class = info.filename end
            ns.Changed()
            return
        end
    end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT",
                     "NAME_PLATE_UNIT_ADDED", "PLAYER_FOCUS_CHANGED", "WHO_LIST_UPDATE" }) do
    events:RegisterEvent(e)
end
events:SetScript("OnEvent", function(_, event)
    if not OKSServicesDB then return end
    if event == "WHO_LIST_UPDATE" then return pcall(OnWho) end
    ns.UpdateLevels()
end)
