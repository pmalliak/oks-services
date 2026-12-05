-- History.lua: a log of what people asked for, and the History tab.
-- Logs every request you got, plus requests you could not take ("missed":
-- an enchant you do not know, another profession, a portal you do not offer),
-- so you can see what is in demand and tell your guildies.

local ADDON, ns = ...

local H = {}
ns.History = H

local MAX = 600            -- entries kept
local REPEAT = 10 * 60     -- same player, same text within this long: logged once

local function Log()
    local db = ns.DB()
    db.history = db.history or {}
    return db.history
end

local function Recent(name, text)
    local log = Log()
    local now = time()
    for i = #log, math.max(1, #log - 60), -1 do
        local e = log[i]
        if now - e.t > REPEAT then break end
        if e.name == name and e.text == text then return true end
    end
    return false
end

local function Push(e)
    local log = Log()
    log[#log + 1] = e
    while #log > MAX do table.remove(log, 1) end
    if H.page and H.page:IsShown() then H.Render() end
end

-- A request that made it to your list.
function H.Add(req)
    if Recent(req.name, req.text) then return end
    local line = ns.Match.Read(req.text)
    local labels = {}
    for _, f in ipairs(req.found) do labels[#labels + 1] = (f.label:gsub("^Portal: ", "Portal ")) end
    local e = { t = time(), name = req.name, class = req.class, text = req.text, topic = ns.Match.Topic(line),
        want = ns.Match.WantKey(line), labels = table.concat(labels, ", "), status = req.status }
    req.hist = e
    Push(e)
end

-- A request you could not take. Only lines that name a service or profession.
function H.Missed(name, text, line)
    local topic = ns.Match.Topic(line)
    if not topic or Recent(name, text) then return end
    Push({ t = time(), name = name, text = text, topic = topic, want = ns.Match.WantKey(line), missed = true })
end

-- Keep the logged status in step with the request (Invited, Joined, Thanked...).
ns.OnChange(function()
    for _, r in ipairs(ns.requests or {}) do
        if r.hist then r.hist.status = r.status end
    end
end)

-- Stats --------------------------------------------------------------------

local PERIODS = { { "Today", 86400 }, { "7 days", 7 * 86400 }, { "30 days", 30 * 86400 }, { "All", nil } }

local function Count(list, key)
    local out = {}
    for _, k in ipairs(list) do out[k] = (out[k] or 0) + 1 end
    local sorted = {}
    for k, n in pairs(out) do sorted[#sorted + 1] = { k, n } end
    table.sort(sorted, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    return sorted
end

-- How a request ended: "done" (you thanked them), "notip" (they joined but
-- left, or sat in the group half an hour, without your thank-you), or nil.
function H.Outcome(e)
    if e.missed then return nil end
    if e.status == "Thanked" then return "done" end
    if e.status == "Left" then return "notip" end
    if (e.status == "Joined" or e.status == "Wrong city, kick") and time() - e.t > 1800 then return "notip" end
    return nil
end

function H.Stats(since, filter)
    local got, invited, joined, done, notip, missed = 0, 0, 0, 0, 0, 0
    local asked, miss, profs, rows = {}, {}, {}, {}
    for i = #Log(), 1, -1 do
        local e = Log()[i]
        if since and e.t < since then break end
        local mine = not e.missed
        local out = H.Outcome(e)
        if mine and e.status ~= "Wrong city" and e.status ~= "Wrong city, kick" then
            got = got + 1
            if e.status and e.status ~= "New" and e.status ~= "Not found" then invited = invited + 1 end
            if e.status == "Joined" or e.status == "Thanked" or e.status == "Left" or e.status == "In group" then joined = joined + 1 end
            if out == "done" then done = done + 1 elseif out == "notip" then notip = notip + 1 end
            for l in (e.labels or ""):gmatch("[^,]+") do asked[#asked + 1] = strtrim(l) end
        elseif not mine then
            missed = missed + 1
            if e.topic == "Enchanting" or e.topic == "Tailoring" or e.topic == "Portal" or e.topic == "Water" or e.topic == "Food" then
                miss[#miss + 1] = e.topic .. ((e.want and e.want ~= "") and (": " .. e.want) or "")
            else
                profs[#profs + 1] = e.topic
            end
        end
        if filter == "all" or (filter == "mine" and mine) or (filter == "missed" and e.missed)
            or (filter == "done" and out == "done") or (filter == "notip" and out == "notip") then
            rows[#rows + 1] = e
        end
    end
    return { got = got, invited = invited, joined = joined, done = done, notip = notip, missed = missed,
        asked = Count(asked), miss = Count(miss), profs = Count(profs), rows = rows }
end

-- Page -----------------------------------------------------------------------

local ROW_H, ROW_MAX, LEFT_W = 18, 40, 250
local offset = 0

local function When(t)
    local s = time() - t
    if s < 3600 then return math.floor(s / 60) .. "m" end
    if s < 86400 then return math.floor(s / 3600) .. "h" end
    return math.floor(s / 86400) .. "d"
end

local function Top(list, n)
    local out = {}
    for i = 1, math.min(n, #list) do out[#out + 1] = ("|cffffd100%d|r  %s"):format(list[i][2], list[i][1]) end
    if #out == 0 then out[1] = "|cff777777none yet|r" end
    return table.concat(out, "\n")
end

function H.Render()
    local page = H.page
    if not page then return end
    local db = ns.DB()
    local p = PERIODS[db.histPeriod or 2] or PERIODS[2]
    local filter = db.histFilter or "all"
    for i, b in ipairs(page.periodBtns) do b:SetAlpha(i == (db.histPeriod or 2) and 1 or 0.5) end
    for k, b in pairs(page.filterBtns) do b:SetAlpha(k == filter and 1 or 0.5) end
    local s = H.Stats(p[2] and (time() - p[2]) or nil, filter)
    page.summary:SetText(("Requests |cffffffff%d|r   Invited |cffffffff%d|r   Joined |cffffffff%d|r\nDone (thanked) |cff33ff66%d|r   No thanks |cffff9933%d|r   Missed |cffff7744%d|r")
        :format(s.got, s.invited, s.joined, s.done, s.notip, s.missed))
    page.asked:SetText(Top(s.asked, 8))
    page.miss:SetText(Top(s.miss, 8))
    page.profs:SetText(Top(s.profs, 6))

    local h = page:GetHeight() or 400
    local fit = math.max(5, math.min(ROW_MAX, math.floor((h - 70) / ROW_H)))
    offset = math.max(0, math.min(offset, #s.rows - fit))
    for i, row in ipairs(page.rows) do
        local e = s.rows[i + offset]
        if e and i <= fit then
            row.e = e
            local c = ns.UI.ClassColor(e.class)
            local out = H.Outcome(e)
            local what = e.missed and ("|cffff7744" .. (e.topic or "?") .. "|r")
                or ((out == "done" and "|cff33ff66" or out == "notip" and "|cffff9933" or "|cffdddddd") .. (e.labels or "") .. "|r")
            row.left:SetText(("|cff888888%s|r  |c%s%s|r  %s"):format(When(e.t), c, e.name or "?", what))
            row.text:SetText("|cffaaaaaa" .. (e.text or "") .. "|r")
            row:Show()
        else
            row.e = nil
            row:Hide()
        end
    end
    page.empty:SetShown(#s.rows == 0)
    page.more:SetText(#s.rows > fit and ("%d-%d of %d (scroll)"):format(offset + 1, math.min(#s.rows, offset + fit), #s.rows) or "")
end

function ns.BuildHistoryPage(parent)
    local S = ns.Style
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    H.page = page

    -- Left: stats.
    local y = -36
    page.periodBtns = {}
    for i, per in ipairs(PERIODS) do
        local b = S.Button(page, per[1], 58, 20, function() ns.DB().histPeriod = i; H.Render() end)
        b:SetPoint("TOPLEFT", 12 + (i - 1) * 61, y)
        page.periodBtns[i] = b
    end
    local function Head(label, yy)
        local t = S.Text(page, "GameFontNormalSmall")
        t:SetPoint("TOPLEFT", 14, yy)
        t:SetText(label)
        t:SetTextColor(S.ACCENT[1], S.ACCENT[2], S.ACCENT[3])
        return t
    end
    local function Body(yy)
        local t = S.Text(page, "GameFontHighlightSmall")
        t:SetPoint("TOPLEFT", 14, yy)
        t:SetWidth(LEFT_W - 10)
        t:SetWordWrap(true)
        t:SetJustifyV("TOP")
        t:SetSpacing(2)
        return t
    end
    page.summary = Body(-66)
    Head("Asked of you", -104)
    page.asked = Body(-120)
    Head("Missed (you could not take)", -250)
    page.miss = Body(-266)
    Head("Other professions asked", -396)
    page.profs = Body(-412)

    -- Right: the log.
    local x = LEFT_W + 16
    page.filterBtns = {}
    local fx = x
    for _, f in ipairs({ { "all", "All", 40 }, { "mine", "Mine", 46 }, { "done", "Done", 46 }, { "notip", "No thanks", 72 }, { "missed", "Missed", 56 } }) do
        local b = S.Button(page, f[2], f[3], 20, function() ns.DB().histFilter = f[1]; offset = 0; H.Render() end)
        b:SetPoint("TOPLEFT", fx, y)
        page.filterBtns[f[1]] = b
        fx = fx + f[3] + 3
    end
    local clear = S.Button(page, "Clear", 50, 20, function()
        if IsShiftKeyDown() then wipe(Log()); offset = 0; H.Render()
        else ns.Print("Shift-click Clear to delete the history log.") end
    end)
    clear:SetPoint("TOPRIGHT", -16, y)
    ns.UI.Tooltip(clear, "Clear history", "Shift-click to delete the whole log.")
    ns.UI.Tooltip(page.filterBtns.done, "Done", "Requests you closed with Thanks.")
    ns.UI.Tooltip(page.filterBtns.notip, "No thanks", "They joined, then left (or stayed half an hour) without you pressing Thanks. Usually no tip or no trade.")

    page.rows = {}
    for i = 1, ROW_MAX do
        local row = CreateFrame("Button", nil, page)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", x, y - 26 - (i - 1) * ROW_H)
        row:SetPoint("RIGHT", page, "RIGHT", -16, 0)
        local hl = row:CreateTexture(nil, "BACKGROUND")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.04)
        hl:Hide()
        row.left = S.Text(row, "GameFontHighlightSmall")
        row.left:SetPoint("LEFT", 2, 0)
        row.left:SetWidth(200)
        row.text = S.Text(row, "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", row.left, "RIGHT", 6, 0)
        row.text:SetPoint("RIGHT", -2, 0)
        row:SetScript("OnEnter", function(self)
            hl:Show()
            local e = self.e
            if not e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(e.name or "?", 1, 1, 1)
            GameTooltip:AddLine(date("%d/%m %H:%M", e.t), 0.6, 0.6, 0.6)
            GameTooltip:AddLine(e.text or "", 0.9, 0.9, 0.9, true)
            if e.missed then
                GameTooltip:AddLine("Missed: " .. (e.topic or "?") .. ((e.want and e.want ~= "") and (", " .. e.want) or ""), 1, 0.47, 0.27, true)
            else
                GameTooltip:AddLine((e.labels or "") .. ((e.status and ("  (" .. e.status .. ")")) or ""), 0.2, 1, 0.4, true)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() hl:Hide(); GameTooltip:Hide() end)
        page.rows[i] = row
    end
    page.empty = S.Text(page, "GameFontDisable", "CENTER")
    page.empty:SetPoint("TOPLEFT", x, -120)
    page.empty:SetPoint("RIGHT", -16, 0)
    page.empty:SetWordWrap(true)
    page.empty:SetText("Nothing logged yet.\nRequests you get, and the ones you could not take, show up here.")
    page.more = S.Text(page, "GameFontDisableSmall", "RIGHT")
    page.more:SetPoint("BOTTOMRIGHT", -16, 10)
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function(_, d)
        offset = math.max(0, offset - d * 3)
        H.Render()
    end)
    return page
end
