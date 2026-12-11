local ADDON, ns = ...

local L = ns.L

ns.UI = ns.UI or {}

-- Compact mode body (the glance between pulls): gold per hour in large type
-- with the session total next to it, the last drops (name, the counted value
-- and its source tag) and the Daily farm line. Draws view.compact
-- (View.buildCompact); only while the window is in compact mode.
-- Skin Graphite (Theme.style.compactStrip) draws it as a strip of three
-- columns (gold per hour, total, the last 15 minutes) over the drops, with a
-- footer bar (the Daily farm line, else the zone, and the goal percent); when
-- the window is too small for the strip the strip goes first (the third
-- column by width, the whole strip by height), never the drops (Compact.fit).
-- Client-only; every WoW global is touched inside functions only. The texts,
-- Compact.fit and the heights are pure.
local Compact = {}
ns.UI.Compact = Compact

local L_PER_HOUR = L["/h"]
local L_LAST_DROPS = L["Last drops"]
local L_SESSION = L["Session"]
local L_NO_DROPS = L["No drops yet."]
local L_PAUSED = L["Paused: click the clock to start."]
local L_TIME = L["Time: "]
local L_ITEMS = L["Items: "]
local L_RAW_GOLD = L["Raw gold: "]
local L_TOTAL = L["Total: "]
local L_GOLD_PER_HOUR = L["Gold per hour: "]
local L_NO_RATE = L["Gold per hour shows after the first minute."]
local L_BEST_FIND = L["Best find: "]
local L_GOAL = L["Goal: "]
local L_RECENT = L["Last 15 min: "]
local L_RECENT_TIP = L["Last 15 minutes: "]
local L_RATE_LABEL = L["Gold/h"]
local L_TOTAL_LABEL = L["Total"]
local L_RECENT_LABEL = L["15 min"]
local L_GOAL_WORD = L["Goal"]
local L_GOAL_REACHED = L["Goal reached"]
local L_OF = L["of %s"]
local DASH = "\226\128\148" -- em dash (UTF-8)
local MAX_DROPS = 4

-- Pure. Texts of one drop line: name, quantity, amount, source (nil without).
-- An unpriced drop shows "?" like its list row.
function Compact.dropText(row, formatMoney)
  local t = ns.UI.Rows.rowText(row, formatMoney)
  return { name = t.name, qty = t.qty, amount = t.amount, copper = t.copper, source = t.source,
    sourceText = t.sourceText, hideTag = t.hideTag }
end

-- Pure. The name with its quantity ("x47") in the quiet color `hint` (a
-- color code), so the names stand out.
function Compact.nameText(t, hint)
  if t.qty == nil or t.qty == "" then return t.name end
  if not hint then return t.name .. " " .. t.qty end
  return t.name .. " " .. hint .. t.qty .. "|r"
end

-- Pure. Window height the compact body needs: chrome, the title row, the top
-- block, `drops` drop rows (option "Compact: last drops", default four) and
-- the Daily farm line (Theme.sizes.compactMinHeight must not be smaller than
-- the four-drop height). Fewer drops let the window be resized smaller.
function Compact.requiredHeight(drops)
  local S = ns.Theme.sizes
  local inset = S.padding + 4
  drops = Compact.slots(drops)
  local classic = 2 * inset + S.headerRowHeight + S.padding / 2
    + S.compactDropsTop + (drops + 1) * S.compactRowHeight + S.compactGap
  if not Compact.stripSkin() then return classic end
  -- Skin Graphite: the one-line strip, the drops (one row at least, for the
  -- reason text) and the footer bar; the minimum never gets lower than the
  -- other skins', and with four drops it is the compact minimum height.
  local need = 2 * inset + S.headerRowHeight + S.padding / 2 + Compact.lineHeight() + 1 + S.compactDropsGap
    + math.max(drops, 1) * S.compactChipRowHeight + S.compactBarHeight
  if drops == MAX_DROPS then need = math.max(need, S.compactMinHeight) end
  return math.max(classic, need)
end

-- The compact window's resize minimum for the current drop count.
function Compact.minHeight()
  local S = ns.Theme.sizes
  local drops = ns.Util.setting("compactDrops", MAX_DROPS)
  return math.min(S.compactMinHeight, math.ceil(Compact.requiredHeight(drops)))
end

-- Pure. The number of drop rows (0 to 4) for an option value (nil: all four).
function Compact.slots(drops)
  drops = tonumber(drops) or MAX_DROPS
  return math.max(0, math.min(MAX_DROPS, math.floor(drops)))
end

-- Skin Graphite's compact layout (Theme.style.compactStrip)?
function Compact.stripSkin()
  return ns.Theme.style.compactStrip == true
end

-- Pure. Height of the stat strip without its divider.
function Compact.stripHeight()
  local S = ns.Theme.sizes
  return 2 * S.compactStripPadY + S.compactStripLabelHeight + S.compactStripValueHeight
end

-- Pure. Height of the one-line strip (gold per hour and total on one line).
function Compact.lineHeight()
  local S = ns.Theme.sizes
  return S.compactStripValueHeight + 2 * S.compactLinePad
end

-- Pure. What the Graphite compact body shows in an area `width` x `height`
-- with `drops` drop rows (the option): { cols (3, 2, 1 = the one-line strip,
-- or 0 = no strip), colW (a column's width), stripHeight, lineY (the divider's
-- offset from the top: under the strip, else just under the goal bar), dropsTop
-- (the first drop row's offset), rowHeight, barHeight }. The columns need
-- their height on top of the drops and the footer bar; by width the third
-- column goes first. Too low, or too narrow for two columns: the one-line
-- strip (no label row), and only when even that does not fit (a large font) no
-- strip at all. The drops never go. Every size is in Theme.sizes.
function Compact.fit(width, height, drops)
  local S = ns.Theme.sizes
  local strip = Compact.stripHeight()
  local rows = math.max(Compact.slots(drops), 1) * S.compactChipRowHeight
  local out = { cols = 0, colW = 0, stripHeight = 0, lineY = 0, rowHeight = S.compactChipRowHeight,
    barHeight = S.compactBarHeight }
  local rest = 1 + S.compactDropsGap + rows + S.compactBarHeight
  height, width = tonumber(height) or 0, tonumber(width) or 0
  if height >= strip + rest and width >= 2 * S.compactColMin + S.compactColGap then
    out.cols = width >= 3 * S.compactColMin + 2 * S.compactColGap and 3 or 2
  elseif height >= Compact.lineHeight() + rest and width >= 2 * S.compactColMin then
    out.cols = 1
  end
  -- Without the strip the divider sits under the goal bar's height, so the bar shows.
  out.lineY = S.compactGoalBarHeight
  if out.cols > 1 then
    out.stripHeight, out.lineY = strip, strip
    out.colW = math.floor((width - (out.cols - 1) * S.compactColGap) / out.cols)
  elseif out.cols == 1 then
    out.stripHeight, out.lineY, out.colW = Compact.lineHeight(), Compact.lineHeight(), width
  end
  out.dropsTop = out.lineY + 1 + S.compactDropsGap
  return out
end

-- Pure. The strip's columns in order, each { key, label (capitals), value =
-- { copper, rounded } or { text } (an em dash), color ("gold" / "ink") }:
-- gold per hour (an em dash like Compact.rateText), the session total, the
-- last 15 minutes' rate (an em dash before the session is that old).
function Compact.stripCells(c)
  local U = ns.Util.upper
  local function rate(v, zeroDash)
    if v == nil or (zeroDash and v <= 0) then return { text = DASH } end
    local copper = math.max(0, math.floor(v + 0.5))
    return { copper = copper, rounded = ns.Money.roundRate(copper) }
  end
  local total = math.max(0, c.total or 0)
  return {
    { key = "rate", label = U(L_RATE_LABEL), value = rate(c.perHour, true), color = "gold" },
    { key = "total", label = U(L_TOTAL_LABEL), value = { copper = total, rounded = ns.Money.roundRate(total) }, color = "ink" },
    { key = "recent", label = U(L_RECENT_LABEL), value = rate(c.recent, false), color = "ink" },
  }
end

-- Pure. The footer bar's left end: "farm", the Daily farm line (`farm` is
-- view.dailyFarm, `label` its text function) when it is shown, else "zone",
-- the zone the session is in (an em dash when unknown).
function Compact.footerLeft(c, farm, label)
  if farm then
    label = label or (ns.UI.DailyFarm and ns.UI.DailyFarm.label)
    if label then return "farm", label(farm) end
  end
  local zone = type(c) == "table" and c.zone
  return "zone", (type(zone) == "string" and zone ~= "") and zone or DASH
end

-- Pure. The footer bar's right end: "Goal 76%" or "Goal reached" for the gold
-- goal, else the minutes goal (the rule of Compact.goalFraction); nil without
-- a goal.
function Compact.goalText(c)
  if not Compact.goalFraction(c) then return nil end
  local pct
  if type(c.goal) == "table" and (c.goal.goal or 0) > 0 then
    pct = ns.View.goalPercent(c.goal)
  else
    pct = math.min(100, math.floor((c.elapsed or 0) * 100 / c.goalSeconds))
  end
  if pct >= 100 then return L_GOAL_REACHED end
  return L_GOAL_WORD .. " " .. pct .. "%"
end

-- Pure. The big number: gold per hour, or an em dash under a minute and
-- while nothing has earned money yet (a bare "0/h" reads like a broken count).
function Compact.rateText(perHour, formatMoney)
  if perHour == nil or perHour <= 0 then return DASH .. L_PER_HOUR end
  return (formatMoney or ns.Money.formatColored)(math.floor(perHour + 0.5)) .. L_PER_HOUR
end

-- Pure. The text right of the rate: "Session 312g", or "Session 312g / 500g"
-- with a session goal. `hint` wraps the quiet parts (a color code, or none).
function Compact.totalText(c, formatMoney, hint)
  formatMoney = formatMoney or ns.Money.formatColored
  local open, close = hint or "", hint and "|r" or ""
  local text = open .. L_SESSION .. close .. " " .. formatMoney(c.total or 0)
  if c.goal then text = text .. open .. " / " .. close .. formatMoney(c.goal.goal) end
  return text
end

-- Pure. The title over the drops: "Last drops", else why the list is empty;
-- nil (no title) while the clock runs and the option "Compact: last drops" is 0.
function Compact.titleText(c)
  if type(c.drops) == "table" and #c.drops > 0 then return L_LAST_DROPS end
  if not c.running then return L_PAUSED end
  if c.dropLimit == 0 then return nil end
  return L_NO_DROPS
end

-- Pure. The text right of the drops title: the gold per hour of the last 15
-- minutes ("Last 15 min: 120g/h"), nil before the session is that old.
function Compact.recentText(c, formatMoney)
  if not c.recent then return nil end
  return L_RECENT .. (formatMoney or ns.Money.format)(ns.Money.roundRate(c.recent)) .. L_PER_HOUR
end

-- Pure. How much of the session goal is reached (0 to 1): the gold goal,
-- else the minutes goal; nil without a goal.
function Compact.goalFraction(c)
  return ns.View.goalFraction(c.goal, c.elapsed, c.goalSeconds)
end

-- Pure. The hover breakdown of the rate and total (ns.Tooltip): the clock,
-- the items, the raw gold, the total, its rate and the last 15 minutes' rate,
-- the best find and the goal.
function Compact.hint(c, target)
  local Tip = ns.Tooltip
  local tip = Tip.new(L_SESSION)
  Tip.pair(tip, L_TIME, ns.History.duration(c.elapsed or 0))
  Tip.money(tip, L_ITEMS, c.items or 0)
  if (c.gold or 0) > 0 then Tip.money(tip, L_RAW_GOLD, c.gold) end
  Tip.money(tip, L_TOTAL, c.total or 0)
  if c.perHour then
    Tip.rate(tip, L_GOLD_PER_HOUR, c.perHour)
    if c.recent then Tip.rate(tip, L_RECENT_TIP, c.recent) end
  else
    Tip.note(tip, L_NO_RATE)
  end
  if c.top then
    local qty = (c.top.quantity or 1) > 1 and (" x" .. c.top.quantity) or ""
    Tip.money(tip, L_BEST_FIND .. c.top.name .. qty, c.top.value)
  end
  if c.goal then
    local text = ns.View.goalPercent(c.goal) .. "%"
    -- The Graphite strip has no "/ 500g" after the total: the target is here.
    if target then text = text .. " " .. string.format(L_OF, ns.Money.format(c.goal.goal)) end
    Tip.pair(tip, L_GOAL, text)
  end
  ns.View.addRateGraph(tip, c.graph)
  return tip
end

-- ---------------------------------------------------------------------------
-- Widgets

local part = {}

-- The layout drawn now: false before the first draw, "classic" or the key of
-- the Graphite layout (columns, width, drops top). Reset by a skin or size change.
Compact.layoutKey = false
Compact.fitNow = false

-- The compact area's size, with the default window's when the client has not
-- laid it out yet.
function Compact.areaSize()
  local S = ns.Theme.sizes
  local inset = S.padding + 4
  local area = Compact.area
  local w = area and area:GetWidth()
  local h = area and area:GetHeight()
  if type(w) ~= "number" or w <= 0 then w = S.compactWidth - 2 * inset end
  if type(h) ~= "number" or h <= 0 then h = S.compactHeight - 2 * inset - S.headerRowHeight - S.padding / 2 end
  return w, h
end

-- The layout the area gets now: its key and, in skin Graphite, Compact.fit.
local function wantedLayout()
  if not Compact.stripSkin() then return "classic", nil end
  local w, h = Compact.areaSize()
  local fit = Compact.fit(w, h, ns.Util.setting("compactDrops", MAX_DROPS))
  return table.concat({ "strip", fit.cols, math.floor(w), fit.dropsTop }, ":"), fit
end

-- Anchors the texts that follow an amount, keeping the overhang of an
-- outlined text free (Theme.sizes.textOverhang): the total right of the rate,
-- each drop's amount left of its tag.
local function placeTexts()
  local S = ns.Theme.sizes
  local total, area = Compact.total, Compact.area
  total:ClearAllPoints()
  total:SetPoint("TOPRIGHT", area, "TOPRIGHT", -S.textOverhang, -3)
  total:SetPoint("LEFT", Compact.perHour, "RIGHT", S.rowNameGap + S.textOverhang, 0)
  for _, w in ipairs(Compact.drops or {}) do
    w.amount:ClearAllPoints()
    w.amount:SetPoint("RIGHT", w.tag, "LEFT", -ns.UI.Rows.labelGap(), 0)
  end
end

-- Places the drop rows: `top` (offset of the first from the area's top), their
-- height, and the separator between rows (Graphite only).
local function placeDrops(top, rowHeight, iconPad, separators)
  local S, W, area = ns.Theme.sizes, ns.UI.Widgets, Compact.area
  for i, w in ipairs(Compact.drops) do
    local y = -top - (i - 1) * rowHeight
    w.frame:SetHeight(rowHeight)
    w.frame:ClearAllPoints()
    w.frame:SetPoint("TOPLEFT", area, "TOPLEFT", 0, y)
    w.frame:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, y)
    w.icon:SetSize(rowHeight - iconPad, rowHeight - iconPad)
    if separators then w.sep:SetHeight(W.pixels(w.frame, S.rowSeparator)) end
    W.showRule(w.sep, false)
  end
end

-- The classic body (every skin but Graphite): the rate and total on top, the
-- drops title with the 15 minute rate, 16 px drop rows, the Daily farm line.
local function layoutClassic()
  local S, T = ns.Theme.sizes, ns.Theme
  local area = Compact.area
  Compact.bar:Hide()
  for _, col in ipairs(Compact.stripCols) do
    col.label:Hide()
    col.cell:Hide()
  end
  Compact.perHour:Show()
  Compact.total:Show()
  Compact.recent:Show()
  placeTexts()
  Compact.hover:ClearAllPoints()
  Compact.hover:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
  Compact.hover:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, 0)
  Compact.hover:SetHeight(26)
  Compact.line:ClearAllPoints()
  Compact.line:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -28)
  Compact.line:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, -28)
  local title = Compact.dropsTitle
  title:ClearAllPoints()
  title:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -32)
  title:SetPoint("RIGHT", Compact.recent, "LEFT", -S.rowNameGap, 0)
  placeDrops(S.compactDropsTop, S.compactRowHeight, 2, false)
  local farm = Compact.farm
  farm:ClearAllPoints()
  farm:SetHeight(S.compactRowHeight)
  farm:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 0, 0)
  farm:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", 0, 0)
  Compact.farmText:SetFontObject(T.fonts.small)
end

-- Skin Graphite: the strip (when `fit.cols` > 0), its divider, the drop rows
-- with separators and the footer bar.
local function layoutStrip(fit)
  local S, T = ns.Theme.sizes, ns.Theme
  local area, bar = Compact.area, Compact.bar
  Compact.perHour:Hide()
  Compact.total:Hide()
  Compact.recent:Hide()
  for i, col in ipairs(Compact.stripCols) do
    if fit.cols == 1 and i <= 2 then
      -- One line: the rate, "/h", "Total" and the total, side by side.
      local mid = -(Compact.lineHeight() / 2)
      col.label:ClearAllPoints()
      col.label:SetWidth(0)
      col.cell:ClearAllPoints()
      if i == 1 then
        col.cell:SetPoint("LEFT", area, "TOPLEFT", 0, mid)
        col.label:SetPoint("LEFT", col.cell, "RIGHT", 1, 0)
      else
        col.label:SetPoint("LEFT", Compact.stripCols[1].label, "RIGHT", S.compactColGap, 0)
        col.cell:SetPoint("LEFT", col.label, "RIGHT", S.compactLineGap, 0)
      end
    elseif i <= fit.cols then
      local x = (i - 1) * (fit.colW + S.compactColGap)
      col.label:ClearAllPoints()
      col.label:SetPoint("TOPLEFT", area, "TOPLEFT", x, -S.compactStripPadY)
      col.label:SetWidth(fit.colW)
      col.cell:ClearAllPoints()
      col.cell:SetPoint("LEFT", area, "TOPLEFT", x,
        -(S.compactStripPadY + S.compactStripLabelHeight + S.compactStripValueHeight / 2))
    else
      col.label:Hide()
      col.cell:Hide()
    end
  end
  -- The breakdown: over the strip, else over the bar's right end.
  local hover = Compact.hover
  hover:ClearAllPoints()
  if fit.cols > 0 then
    hover:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
    hover:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, 0)
    hover:SetHeight(fit.stripHeight)
  else
    hover:SetPoint("TOPLEFT", Compact.barRight, "TOPLEFT", -S.compactBarPad, 0)
    hover:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", 0, 0)
  end
  Compact.line:ClearAllPoints()
  Compact.line:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -fit.lineY)
  Compact.line:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, -fit.lineY)
  local title = Compact.dropsTitle
  title:ClearAllPoints()
  title:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -fit.dropsTop)
  title:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, -fit.dropsTop)
  title:SetHeight(fit.rowHeight)
  placeDrops(fit.dropsTop, fit.rowHeight, 4, true)
  placeTexts()
  -- The footer bar: the left text (the Daily farm button or the zone) up to
  -- the goal text; the right end keeps clear of the resize grip.
  bar:SetHeight(fit.barHeight)
  bar:Show()
  local right = Compact.barRight
  right:ClearAllPoints()
  right:SetHeight(fit.barHeight)
  right:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -(2 + S.gripSize), 0)
  local zone = Compact.barZone
  zone:ClearAllPoints()
  zone:SetHeight(fit.barHeight)
  zone:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", S.compactBarPad, 0)
  zone:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", -S.compactBarGap, 0)
  local farm = Compact.farm
  farm:ClearAllPoints()
  farm:SetHeight(fit.barHeight)
  farm:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", S.compactBarPad, 0)
  farm:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", -S.compactBarGap, 0)
  Compact.farmText:SetFontObject(T.fonts.compactBar)
end

-- Lays the body out for the skin and the area's size, when either changed
-- since the last time. Returns Compact.fit's table in skin Graphite, else nil.
function Compact.applyLayout()
  local key, fit = wantedLayout()
  if key ~= Compact.layoutKey then
    Compact.layoutKey, Compact.fitNow = key, fit or false
    if fit then layoutStrip(fit) else layoutClassic() end
  end
  return Compact.fitNow or nil
end

-- Draws the strip's columns from view.compact `c` (Compact.stripCells): an
-- amount in the coin columns, the rounded one when the exact one does not
-- fit the column.
local function drawStrip(c, fit)
  local Coins = ns.UI.Coins
  local function S_GAPS()
    local S = ns.Theme.sizes
    return 1 + S.compactColGap + S.compactLineGap
  end
  local cells = Compact.stripCells(c)
  if fit.cols == 1 then
    -- One line: "380g/h  Total  456g", the labels in the quiet color, not in capitals.
    local one, two = Compact.stripCols[1], Compact.stripCols[2]
    local a, b = cells[1].value, cells[2].value
    one.label:SetText(L_PER_HOUR); two.label:SetText(L_TOTAL_LABEL)
    for _, col in ipairs({ one, two }) do col.label:Show(); col.cell:Show() end
    Coins.set(one.cell, a.copper, a.text)
    Coins.set(two.cell, b.copper, b.text)
    local function need()
      local w = Coins.align({ one.cell }) + Coins.align({ two.cell }) + S_GAPS()
      for _, col in ipairs({ one, two }) do
        local lw = col.label:GetStringWidth()
        if type(lw) == "number" then w = w + lw end
      end
      return w
    end
    if need() > fit.colW and a.rounded then
      Coins.set(one.cell, a.rounded, nil)
      Coins.set(two.cell, b.rounded, nil)
      need()
    end
    Compact.stripCols[3].label:Hide(); Compact.stripCols[3].cell:Hide()
    return
  end
  for i, col in ipairs(Compact.stripCols) do
    local spec = cells[i]
    if i <= fit.cols and spec then
      col.label:SetText(spec.label)
      col.label:Show()
      col.cell:Show()
      local v = spec.value
      Coins.set(col.cell, v.copper, v.text)
      if Coins.align({ col.cell }) > fit.colW and v.rounded then
        Coins.set(col.cell, v.rounded, nil)
        Coins.align({ col.cell })
      end
    else
      col.label:Hide()
      col.cell:Hide()
    end
  end
end

-- Draws the footer bar: the Daily farm line or the zone, and the goal text.
local function drawBar(c, view, fit)
  local S = ns.Theme.sizes
  local kind, text = Compact.footerLeft(c, view.dailyFarm)
  if kind == "farm" then
    Compact.farmText:SetText(text)
    Compact.farm:Show()
    Compact.barZone:Hide()
  else
    Compact.farm:Hide()
    Compact.barZone:SetText(text)
    Compact.barZone:Show()
  end
  local goal = Compact.goalText(c)
  Compact.barRight:SetText(goal or "")
  local width = 1
  if goal then
    local w = Compact.barRight:GetStringWidth()
    if type(w) == "number" and w > 0 then width = math.ceil(w) end
  end
  -- Without the strip the breakdown hovers here: not narrower than a target.
  if fit.cols == 0 then width = math.max(width, S.compactHoverMin) end
  Compact.barRight:SetWidth(width)
end

function part:Update(view)
  if not (ns.UI.Ledger and ns.UI.Ledger.mode == "compact") then return end
  local c = view and view.compact
  if not c then return end
  local T = ns.Theme
  local S = T.sizes
  local fit = Compact.applyLayout()
  if fit then
    drawStrip(c, fit)
    drawBar(c, view, fit)
  else
    Compact.perHour:SetText(Compact.rateText(c.perHour))
    Compact.total:SetText(Compact.totalText(c, nil, ns.Money.colorCode(T.colors.hint)))
  end
  Compact.view = c
  -- A shown breakdown follows the numbers.
  local W = ns.UI.Widgets
  if Compact.hover and W.tooltipOwnedBy(Compact.hover) then W.showTextTooltip(Compact.hover, Compact.hint(c, fit ~= nil)) end

  local drops = c.drops or {}
  local title = Compact.titleText(c)
  -- Graphite: the title row is only the reason the list is empty.
  if fit and #drops > 0 then title = nil end
  Compact.dropsTitle:SetText(title or "")
  Compact.dropsTitle:SetShown(title ~= nil)
  Compact.recent:SetText(fit and "" or Compact.recentText(c) or "")
  -- The goal bar: its share of the area's width (a resize catches up on the
  -- next redraw, at the latest the next clock tick).
  local frac = Compact.goalFraction(c)
  local width = Compact.area:GetWidth() or 0
  if frac and frac > 0 and width > 0 then
    Compact.goalBar:SetWidth(math.max(1, math.floor(width * frac + 0.5)))
    Compact.goalBar:Show()
  else
    Compact.goalBar:Hide()
  end
  local cells = {}
  local hint = ns.Money.colorCode(T.colors.hint)
  local icons = ns.Util.setting("compactIcons", false) == true
  local count = math.min(#drops, MAX_DROPS)
  for i = 1, MAX_DROPS do
    local w = Compact.drops[i]
    local row = drops[i]
    if row then
      local t = Compact.dropText(row)
      local r, g, b = T.qualityColor(row.quality)
      w.name:SetText(Compact.nameText(t, hint))
      ns.UI.Widgets.setTextRGB(w.name, r, g, b, 1)
      -- Option "compactIcons": the item icon before the name.
      if icons then w.icon:SetTexture(ns.UI.Rows.iconOf(row)) end
      w.icon:SetShown(icons)
      w.name:ClearAllPoints()
      w.name:SetPoint("LEFT", icons and w.icon or w.frame, icons and "RIGHT" or "LEFT", icons and S.rowIconGap or 0, 0)
      w.name:SetPoint("RIGHT", w.amount, "LEFT", -S.rowNameGap, 0)
      ns.UI.Coins.set(w.amount, t.copper, t.amount)
      cells[#cells + 1] = w.amount
      -- The same framed tag as the list rows (a filled chip in Graphite),
      -- lined up with the widest one.
      ns.UI.Rows.setSourceTag(w.tag, t.source, ns.UI.Rows.widestSource)
      w.tag:SetAlpha(t.hideTag and 0 or 1)
      -- On whole screen pixels, so its frame is equally thin on every side.
      ns.UI.Widgets.snapPoint(w.tag, "RIGHT", w.frame, "RIGHT", 0, 0)
      -- Graphite: a line between the rows.
      ns.UI.Widgets.showRule(w.sep, fit ~= nil and i < count)
      -- Hover: the item tooltip and its values, as on the full window's rows.
      local f = w.frame
      f.row = row
      f.tooltipLink = ns.UI.Rows.tooltipLink(row)
      f.tooltipLines = ns.UI.Rows.tooltipLines(row)
      if ns.UI.Widgets.tooltipOwnedBy(f) then ns.UI.Rows.showTooltip(f) end
      f:Show()
    else
      ns.UI.Widgets.showRule(w.sep, false)
      w.frame:Hide()
    end
  end
  -- The drops' values in shared coin columns.
  ns.UI.Coins.align(cells)

  if not fit then
    local farm = view.dailyFarm
    if farm and ns.UI.DailyFarm then
      Compact.farmText:SetText(ns.UI.DailyFarm.label(farm))
      Compact.farm:Show()
    else
      Compact.farm:Hide()
    end
  end
end

-- The rate and total change with the clock (Ledger.tick rebuilds view.compact).
part.Tick = part.Update

-- Font outline or sizes changed: new gaps, and the texts measured again in
-- the new font (a FontString given the same text may keep its old width).
function part:Relayout()
  Compact.layoutKey = false
  placeTexts()
  Compact.perHour:SetText("")
  Compact.total:SetText("")
  for _, col in ipairs(Compact.stripCols) do ns.UI.Coins.clear(col.cell) end
  for _, w in ipairs(Compact.drops) do
    w.name:SetText("")
    ns.UI.Coins.clear(w.amount)
  end
end

-- Attaches to the window's compact area (Window.frame.compact).
function Compact.attach(area)
  if Compact.area then return Compact end
  local T = ns.Theme
  local W = ns.UI.Widgets
  local S = T.sizes
  Compact.area = area

  -- The rate never shrinks; the total takes what is left right of it.
  local perHour = W.text(area, T.fonts.compactBig, T.colors.gold, "LEFT")
  perHour:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
  if perHour.SetWordWrap then perHour:SetWordWrap(false) end
  local total = W.text(area, T.fonts.compactMid, T.colors.ink, "RIGHT")
  if total.SetWordWrap then total:SetWordWrap(false) end
  Compact.perHour, Compact.total = perHour, total

  -- Hovering the rate and total shows the breakdown; it is still a drag handle.
  local hover = CreateFrame("Frame", nil, area)
  hover:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
  hover:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, 0)
  hover:SetHeight(26)
  hover:EnableMouse(true)
  hover:RegisterForDrag("LeftButton")
  hover:SetScript("OnDragStart", function() ns.UI.Window.beginDrag() end)
  hover:SetScript("OnDragStop", function() ns.UI.Window.endDrag() end)
  hover:SetScript("OnEnter", function(self)
    if Compact.view then
      W.showTextTooltip(self, Compact.hint(Compact.view, Compact.stripSkin()), "ANCHOR_BOTTOM")
    end
  end)
  hover:SetScript("OnLeave", W.hideTooltip)
  Compact.hover = hover

  local line = W.rule(area, T.colors.divider)
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -28)
  line:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, -28)
  Compact.line = line

  -- Session goal progress over the divider, from the left.
  local goalBar = W.line(area, T.colors.gold, "OVERLAY")
  goalBar:SetHeight(S.compactGoalBarHeight)
  goalBar:SetPoint("BOTTOMLEFT", line, "BOTTOMLEFT", 0, 0)
  goalBar:Hide()
  Compact.goalBar = goalBar

  local title = W.text(area, T.fonts.small, T.colors.hint, "LEFT")
  title:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -32)
  title:SetText(L_LAST_DROPS)
  Compact.dropsTitle = title

  -- The last 15 minutes' rate, right of the title.
  local recent = W.text(area, T.fonts.small, T.colors.hint, "RIGHT")
  recent:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, -32)
  if recent.SetWordWrap then recent:SetWordWrap(false) end
  Compact.recent = recent
  -- A long title (Paused: ...) ends before the rate instead of under it.
  title:SetPoint("RIGHT", recent, "LEFT", -S.rowNameGap, 0)
  if title.SetWordWrap then title:SetWordWrap(false) end

  -- The stat strip's three columns (skin Graphite): a label and an amount.
  Compact.stripCols = {}
  for i = 1, 3 do
    local label = W.text(area, T.fonts.compactStatLabel, T.colors.hint, "LEFT")
    label:Hide()
    local cell = ns.UI.Coins.new(area, T.fonts.compactStatValue, i == 1 and T.colors.gold or T.colors.ink)
    cell:Hide()
    Compact.stripCols[i] = { label = label, cell = cell }
  end

  Compact.drops = {}
  for i = 1, MAX_DROPS do
    local f = CreateFrame("Frame", nil, area)
    f:SetHeight(S.compactRowHeight)
    local y = -S.compactDropsTop - (i - 1) * S.compactRowHeight
    f:SetPoint("TOPLEFT", area, "TOPLEFT", 0, y)
    f:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, y)
    local tag = ns.UI.Rows.sourceTag(f)
    tag:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    tag:Hide()
    local amount = ns.UI.Coins.new(f, T.fonts.rowSmall, T.colors.ink)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(S.compactRowHeight - 2, S.compactRowHeight - 2)
    icon:SetPoint("LEFT", f, "LEFT", 0, 0)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:Hide()
    local name = W.text(f, T.fonts.rowSmall, T.colors.ink, "LEFT")
    name:SetPoint("LEFT", f, "LEFT", 0, 0)
    name:SetPoint("RIGHT", amount, "LEFT", -S.rowNameGap, 0)
    if name.SetWordWrap then name:SetWordWrap(false) end
    -- Graphite: the line under the row (hidden under the last one).
    local sep = W.rule(f, T.colors.rowSeparator, "BORDER")
    sep:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    sep:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    W.showRule(sep, false)
    -- Hover: the item tooltip (Update sets its link and values); Shift /
    -- Ctrl-click as on the list rows; still a drag handle.
    f.row, f.tooltipLink, f.tooltipLines, f.tooltipText = false, false, false, false
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() ns.UI.Window.beginDrag() end)
    f:SetScript("OnDragStop", function() ns.UI.Window.endDrag() end)
    f:SetScript("OnEnter", function(self) if self.tooltipLink then ns.UI.Rows.showTooltip(self) end end)
    f:SetScript("OnLeave", W.hideTooltip)
    f:SetScript("OnMouseUp", function(self)
      if self.row then ns.UI.Rows.modifiedClick(self.row.link) end
    end)
    f:Hide()
    Compact.drops[i] = { frame = f, name = name, amount = amount, tag = tag, icon = icon, sep = sep }
  end
  placeTexts()

  -- The footer bar (skin Graphite): a fill with a divider on top, the zone and
  -- the goal text. Made before the Daily farm button, which sits above it.
  local bar = CreateFrame("Frame", nil, area)
  bar:SetHeight(S.compactBarHeight)
  bar:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 0, 0)
  bar:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", 0, 0)
  local fill = W.line(bar, T.colors.buttonFill, "BACKGROUND")
  fill:SetAllPoints(bar)
  local top = W.line(bar, T.colors.divider, "BORDER")
  top:SetHeight(1)
  top:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
  local barRight = W.text(bar, T.fonts.compactBar, T.colors.hint, "RIGHT")
  barRight:SetJustifyV("MIDDLE")
  local barZone = W.text(bar, T.fonts.compactBar, T.colors.hint, "LEFT")
  barZone:SetJustifyV("MIDDLE")
  bar:Hide()
  Compact.bar, Compact.barRight, Compact.barZone = bar, barRight, barZone

  -- Daily farm line at the bottom: same text and clicks as the strip.
  local farm = CreateFrame("Button", nil, area)
  farm:SetHeight(S.compactRowHeight)
  farm:SetPoint("BOTTOMLEFT", area, "BOTTOMLEFT", 0, 0)
  farm:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", 0, 0)
  if ns.UI.DailyFarm then ns.UI.DailyFarm.wire(farm) end
  local farmText = W.text(farm, T.fonts.small, T.colors.dailyFarm, "LEFT")
  farmText:SetPoint("LEFT", farm, "LEFT", 0, 0)
  farmText:SetPoint("RIGHT", farm, "RIGHT", 0, 0)
  if farmText.SetWordWrap then farmText:SetWordWrap(false) end
  farm:Hide()
  Compact.farm, Compact.farmText = farm, farmText

  -- A resize that changes the layout (columns, or the strip) draws again;
  -- a skin change starts from the other layout.
  area:HookScript("OnSizeChanged", function()
    if not (Compact.view and Compact.layoutKey and Compact.stripSkin()) then return end
    if wantedLayout() ~= Compact.layoutKey and ns.UI.Ledger and ns.UI.Ledger.refresh then ns.UI.Ledger.refresh() end
  end)
  W.onSkin(function() Compact.layoutKey = false end)

  if ns.UI.Ledger then ns.UI.Ledger.register(part) end
  return Compact
end
