-- Presets.lua: named setups of the Services tab. A preset keeps which services
-- and recipes are on, their Auto-invite and "I travel" switches, and the master
-- auto-invite switch. Pick one from the Presets button next to Auto-inv/Manual.

local ADDON, ns = ...
local P = {}
ns.Presets = P

local KEYS = { "services", "recipeOff", "travelRecipes", "travelGroups" }

local function Copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = Copy(x) end
    return out
end

local function Same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local function Snapshot()
    local db = ns.DB()
    local data = { autoInvite = db.autoInvite and true or false }
    for _, k in ipairs(KEYS) do data[k] = Copy(db[k] or {}) end
    -- Your own services: on or off, by name.
    data.custom = {}
    for _, c in ipairs(db.custom or {}) do
        if c.label then data.custom[c.label] = c.on ~= false end
    end
    return data
end

local function Find(name)
    local db = ns.DB()
    db.presets = db.presets or {}
    for i, p in ipairs(db.presets) do
        if p.name:lower() == (name or ""):lower() then return p, i end
    end
end

function P.Save(name)
    name = strtrim(name or "")
    if name == "" then return end
    local db = ns.DB()
    local p = Find(name)
    if p then
        p.data = Snapshot()
    else
        table.insert(db.presets, { name = name, data = Snapshot() })
        table.sort(db.presets, function(a, b) return a.name:lower() < b.name:lower() end)
    end
    db.activePreset = (p and p.name) or name
    ns.Print("Preset \"%s\" saved.", db.activePreset)
    ns.Changed()
end

function P.Apply(name)
    local p = Find(name)
    if not p then return ns.Print("No preset named \"%s\".", tostring(name)) end
    local db = ns.DB()
    for _, k in ipairs(KEYS) do db[k] = Copy(p.data[k] or {}) end
    db.autoInvite = p.data.autoInvite and true or false
    for _, c in ipairs(db.custom or {}) do
        local on = c.label and p.data.custom and p.data.custom[c.label]
        if on ~= nil then c.on = on end
    end
    db.activePreset = p.name
    ns.Print("Preset \"%s\" is on.", p.name)
    ns.Changed()
end

function P.Delete(name)
    local p, i = Find(name)
    if not p then return end
    local db = ns.DB()
    table.remove(db.presets, i)
    if db.activePreset == p.name then db.activePreset = nil end
    ns.Print("Preset \"%s\" deleted.", p.name)
    ns.Changed()
end

function P.Rename(name, new)
    new = strtrim(new or "")
    local p = Find(name)
    if not p or new == "" or Find(new) then return end
    local db = ns.DB()
    if db.activePreset == p.name then db.activePreset = new end
    p.name = new
    ns.Changed()
end

-- The active preset and whether the setup was changed since it was picked.
function P.Active()
    local db = ns.DB()
    local p = db.activePreset and Find(db.activePreset)
    if not p then return nil end
    return p.name, not Same(p.data, Snapshot())
end

-- Button text: "Preset" when none, the name, or the name with * when changed.
function P.Label()
    local name, changed = P.Active()
    if not name then return "|cff999999Preset|r" end
    if #name > 14 then name = name:sub(1, 13) .. "." end
    return ("|cff69ccf0%s%s|r"):format(name, changed and "*" or "")
end

local function Ask(prompt, value, set)
    if ns.UI and ns.UI.Ask then ns.UI.Ask(prompt, value, set) end
end

function P.Menu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu and owner) then return end
    local db = ns.DB()
    db.presets = db.presets or {}
    local active, changed = P.Active()
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Presets")
        if #db.presets == 0 then
            root:CreateTitle("|cff999999None yet. Set up the Services tab, then save it here.|r")
        end
        for _, p in ipairs(db.presets) do
            local name = p.name
            root:CreateButton((name == active and "|cff69ccf0" or "") .. name .. (name == active and (changed and " *" or "") .. "|r" or ""),
                function() P.Apply(name) end)
        end
        root:CreateDivider()
        if active and changed then
            root:CreateButton(("Save changes to \"%s\""):format(active), function() P.Save(active) end)
        end
        root:CreateButton("Save current setup as...", function()
            Ask("Name for this preset (it keeps what is on in the Services tab right now):", "", function(v) P.Save(v) end)
        end)
        if #db.presets > 0 then
            local ren = root:CreateButton("Rename")
            local del = root:CreateButton("Delete")
            for _, p in ipairs(db.presets) do
                local name = p.name
                ren:CreateButton(name, function()
                    Ask(("New name for \"%s\":"):format(name), name, function(v) P.Rename(name, v) end)
                end)
                del:CreateButton(name, function() P.Delete(name) end)
            end
        end
    end)
end

P.TIP = "Named setups of the Services tab: which services and recipes are on, Auto-invite and I travel. Click to pick one or save the current setup. A * means you changed things since picking it. Macro: /svc preset Name"
