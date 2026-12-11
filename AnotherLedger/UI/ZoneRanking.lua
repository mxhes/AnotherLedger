local ADDON, ns = ...

local L = ns.L

ns.UI = ns.UI or {}

-- History > Zones in skin Graphite (Theme.style.zoneRanking): under the
-- sub-tabs, in header row 5 (Window.setZoneBlock), the period as a row of
-- filter pills (Today / 7 days / 30 days / All time) and, under them, up to
-- three full-width ranking rows: rank chip, zone, sessions and average gold
-- per hour; a bar relative to #1; and a line with the time farmed, the items
-- looted and the item worth most. What they say comes from View.buildZones
-- (view.ranking, ViewZones.lua); the other skins draw the period as a button
-- (UI/RowSwitch.lua) and no ranking. Client-only widgets: every WoW global is
-- touched inside functions only; the sizes and the fit rule are pure.
-- UNVERIFIED (check in client): the whole look and fit of the pills and rows
-- and the hover / click on a row (docs/CHECKLIST.md).
local ZoneRanking = {}
ns.UI.ZoneRanking = ZoneRanking

local L_NOTE = L["by gold/h"]
local num = ns.Util.isNumber

-- ---------------------------------------------------------------------------
-- Sizes and the fit rule (pure)

-- One ranking row: padding, the name line, the bar with its gaps, and the
-- detail line (48 px by default).
function ZoneRanking.rowHeight()
  local s = ns.Theme.sizes
  return 2 * s.rankPadY + s.rankLine1Height + s.rankBarGap + s.rankBar + s.rankBarGap + s.statSubHeight
end

-- The pill row: as high as a header row.
function ZoneRanking.pillsHeight()
  return ns.Theme.sizes.headerRowHeight
end

-- Pure. Width of a pill whose label is `textWidth` px wide.
function ZoneRanking.pillWidth(textWidth)
  local pad = ns.Theme.sizes.pillPad
  return math.max(2 * pad, math.ceil(tonumber(textWidth) or 0) + 2 * pad)
end

-- Pure. The width of the whole pill row for labels `textWidths` (px).
function ZoneRanking.pillsNeed(textWidths)
  local gap = ns.Theme.sizes.pillGap
  local w = 0
  for i, tw in ipairs(textWidths) do w = w + ZoneRanking.pillWidth(tw) + (i > 1 and gap or 0) end
  return w
end

-- The whole block with `n` ranking rows (each followed by the gap).
function ZoneRanking.blockHeight(n)
  return ZoneRanking.pillsHeight() + (n or 0) * (ZoneRanking.rowHeight() + ns.Theme.sizes.rankGap)
end

-- How many of `available` ranking rows fit: the list under the block keeps
-- Theme.sizes.statGridListRows rows. `window` is the window's height, `header`
-- the header without the block (Window.baseHeaderHeight), `footer` and `top`
-- the footer table and the Top finds block, `extraTop` what the border frame
-- takes above the header (Theme.extraTop). 3 -> 2 -> 1 -> 0 as the window gets lower.
function ZoneRanking.rowsFit(window, header, footer, top, extraTop, available)
  local s = ns.Theme.sizes
  local free = window - 2 * (s.padding + 4) - extraTop - header - ZoneRanking.pillsHeight() - footer - top
    - s.statGridListRows * s.rowHeight
  local n = math.floor(free / (ZoneRanking.rowHeight() + s.rankGap))
  return math.max(0, math.min(n, available))
end

-- Pure. Whether the block shows for `view`: skin Graphite on History > Zones.
function ZoneRanking.shows(view)
  return ns.Theme.style.zoneRanking == true and type(view) == "table" and view.kind == "zones"
end

-- Pure. The hex of an item quality's color.
local function qualityHex(quality)
  local r, g, b = ns.Theme.qualityColor(quality)
  local function byte(v) return math.floor((tonumber(v) or 1) * 255 + 0.5) end
  return string.format("%02x%02x%02x", byte(r), byte(g), byte(b))
end

-- The ranking rows that fit the window now, for `view`.
function ZoneRanking.fitNow(view)
  local W, S = ns.UI.Window, ns.Theme.sizes
  local frame = W and W.frame
  local available = type(view) == "table" and type(view.ranking) == "table" and #view.ranking or 0
  if available == 0 or not (frame and W.baseHeaderHeight) then return 0 end
  local height = frame:GetHeight()
  if not num(height) then return available end
  local Summary = ns.UI.Summary
  local footer = Summary and Summary.tableLayout(view).height or S.footerHeight
  local top = Summary and Summary.topBoxHeight(type(view.top) == "table" and #view.top or 0) or 0
  return ZoneRanking.rowsFit(height, W.baseHeaderHeight(), footer, top,
    ns.Theme.extraTop(ns.Theme.style.border, false), available)
end

-- ---------------------------------------------------------------------------
-- Widgets

local SIDES = { "top", "bottom", "left", "right" }

-- A 1 px frame of four lines around `f`; returns them.
local function newEdges(f)
  local T, W = ns.Theme, ns.UI.Widgets
  local edges = {}
  for _, side in ipairs(SIDES) do
    local e = W.line(f, T.colors.buttonEdge, "BORDER")
    if side == "top" or side == "bottom" then
      e:SetHeight(1)
      e:SetPoint(side == "top" and "TOPLEFT" or "BOTTOMLEFT", f, side == "top" and "TOPLEFT" or "BOTTOMLEFT", 0, 0)
      e:SetPoint(side == "top" and "TOPRIGHT" or "BOTTOMRIGHT", f, side == "top" and "TOPRIGHT" or "BOTTOMRIGHT", 0, 0)
    else
      e:SetWidth(1)
      e:SetPoint(side == "left" and "TOPLEFT" or "TOPRIGHT", f, side == "left" and "TOPLEFT" or "TOPRIGHT", 0, 0)
      e:SetPoint(side == "left" and "BOTTOMLEFT" or "BOTTOMRIGHT", f, side == "left" and "BOTTOMLEFT" or "BOTTOMRIGHT", 0, 0)
    end
    edges[#edges + 1] = e
  end
  return edges
end

local function setEdges(edges, color)
  for _, e in ipairs(edges) do ns.UI.Widgets.setLineColor(e, color) end
end

-- One period pill: fill, edge and label.
local function newPill(parent, value)
  local T, W = ns.Theme, ns.UI.Widgets
  local b = CreateFrame("Button", nil, parent)
  b:RegisterForClicks("LeftButtonUp")
  local p = { frame = b, value = value, hover = false }
  p.fill = W.line(b, T.colors.buttonFill, "BACKGROUND")
  p.fill:SetAllPoints(b)
  p.edges = newEdges(b)
  p.text = W.text(b, T.fonts.tab, T.colors.ink, "CENTER")
  p.text:SetPoint("LEFT", b, "LEFT", 0, 0)
  p.text:SetPoint("RIGHT", b, "RIGHT", 0, 0)
  b:SetScript("OnClick", function() ns.UI.ZonePeriod.set(value) end)
  b:SetScript("OnEnter", function() p.hover = true; ZoneRanking.paintPill(p) end)
  b:SetScript("OnLeave", function() p.hover = false; ZoneRanking.paintPill(p) end)
  return p
end

-- Colors of a pill: the chosen one has the gold edge and text on a dark gold
-- fill; the others the button fill and edge, the edge lit under the mouse.
function ZoneRanking.paintPill(p)
  local T, W = ns.Theme, ns.UI.Widgets
  local c = T.colors
  local chosen = p.chosen == true
  W.setLineColor(p.fill, chosen and T.pillFill() or c.buttonFill)
  setEdges(p.edges, chosen and c.goldLine or (p.hover and c.buttonEdgeHover or c.buttonEdge))
  W.setTextColor(p.text, chosen and c.gold or c.ink)
end

-- One ranking row (a button: hover shows the zone row's tooltip, a click opens
-- the zone in the list).
local function newRow(parent)
  local T, W = ns.Theme, ns.UI.Widgets
  local f = CreateFrame("Button", nil, parent)
  f:RegisterForClicks("LeftButtonUp")
  local r = { frame = f, entry = false, key = false }
  r.fill = W.line(f, T.colors.buttonFill, "BACKGROUND")
  r.fill:SetAllPoints(f)
  r.edges = newEdges(f)
  r.chip = CreateFrame("Frame", nil, f)
  r.chipFill = W.line(r.chip, T.colors.buttonEdge, "ARTWORK")
  r.chipFill:SetAllPoints(r.chip)
  r.chipText = W.text(r.chip, T.fonts.statLabel, T.colors.ink, "CENTER")
  r.chipText:SetPoint("CENTER", r.chip, "CENTER", 0, 0)
  r.name = W.text(f, T.fonts.statBarBold, T.colors.ink, "LEFT")
  r.sessions = W.text(f, T.fonts.statSub, T.colors.hint, "LEFT")
  r.rate = W.text(f, T.fonts.statBarBold, T.colors.ink, "RIGHT")
  r.track = W.line(f, T.colors.divider, "ARTWORK")
  r.bar = W.line(f, T.colors.goldLine, "OVERLAY")
  r.detail = W.text(f, T.fonts.statSub, T.colors.hint, "LEFT")
  f:SetScript("OnEnter", function(self)
    if r.entry and r.entry.hint then W.showTextTooltip(self, r.entry.hint) end
  end)
  f:SetScript("OnLeave", W.hideTooltip)
  f:SetScript("OnClick", function()
    if r.entry and ns.UI.Ledger and ns.UI.Ledger.showZone then ns.UI.Ledger.showZone(r.entry.zoneKey) end
  end)
  f:Hide()
  return r
end

-- Fills and places ranking row `r` for `entry` at `y` (px below the block's
-- top), `width` wide.
local function fillRow(r, entry, y, width, parent)
  local T, W, S = ns.Theme, ns.UI.Widgets, ns.Theme.sizes
  local first = entry.rank == 1
  local c = T.colors
  local f = r.frame
  r.entry = entry
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
  f:SetSize(width, ZoneRanking.rowHeight())
  W.setLineColor(r.fill, c.buttonFill)
  setEdges(r.edges, first and c.goldLine or c.buttonEdge)

  -- Line 1: chip, name, sessions note, rate.
  local mid = S.rankPadY + S.rankLine1Height / 2
  r.chipText:SetText("#" .. entry.rank)
  W.setTextColor(r.chipText, first and c.panelTint or c.ink)
  W.setLineColor(r.chipFill, first and c.gold or c.buttonEdge)
  local chipW = math.max(S.rankChipHeight, math.ceil(W.textWidth(r.chipText)) + 2 * S.rankChipPad)
  r.chip:SetSize(chipW, S.rankChipHeight)
  r.chip:ClearAllPoints()
  r.chip:SetPoint("LEFT", f, "TOPLEFT", S.rankPadX, -mid)

  r.rate:SetText(entry.rateText)
  W.setTextColor(r.rate, first and c.gold or c.ink)
  r.rate:ClearAllPoints()
  r.rate:SetPoint("RIGHT", f, "TOPRIGHT", -S.rankPadX, -mid)
  local rateW = math.ceil(W.textWidth(r.rate))
  r.rate:SetWidth(math.max(1, rateW))

  r.name:SetText(entry.name)
  r.sessions:SetText(ns.View.rankingSessions(entry))
  local gap = S.rankTextGap
  local room = width - 2 * S.rankPadX - chipW - gap - rateW - gap
  local nameW, sessionsW = math.ceil(W.textWidth(r.name)), math.ceil(W.textWidth(r.sessions))
  -- The name is cut before the sessions note is; the note goes when even a
  -- short name does not fit beside it.
  local showSessions = room - sessionsW - gap >= math.min(nameW, 60)
  local nameRoom = showSessions and (room - sessionsW - gap) or room
  r.name:ClearAllPoints()
  r.name:SetPoint("LEFT", r.chip, "RIGHT", gap, 0)
  r.name:SetWidth(math.max(1, math.min(nameW > 0 and nameW or nameRoom, nameRoom)))
  r.sessions:ClearAllPoints()
  r.sessions:SetPoint("LEFT", r.name, "RIGHT", gap, 0)
  r.sessions:SetShown(showSessions)

  -- Line 2: the bar relative to #1.
  local inner = math.max(1, width - 2 * S.rankPadX)
  local barY = S.rankPadY + S.rankLine1Height + S.rankBarGap
  r.track:ClearAllPoints()
  r.track:SetPoint("TOPLEFT", f, "TOPLEFT", S.rankPadX, -barY)
  r.track:SetSize(inner, S.rankBar)
  W.setLineColor(r.track, c.divider)
  r.bar:ClearAllPoints()
  r.bar:SetPoint("TOPLEFT", f, "TOPLEFT", S.rankPadX, -barY)
  r.bar:SetSize(math.max(1, math.floor(inner * entry.fraction)), S.rankBar)
  W.setLineColor(r.bar, first and c.goldLine or c.hint)

  -- Line 3: vs #1, time farmed, items looted, the top item in its color.
  r.detail:SetText(ns.View.rankingDetail(entry, entry.topName and qualityHex(entry.topQuality) or nil))
  r.detail:ClearAllPoints()
  r.detail:SetPoint("TOPLEFT", f, "TOPLEFT", S.rankPadX, -(barY + S.rankBar + S.rankBarGap))
  r.detail:SetWidth(inner)
  f:Show()
end

-- ---------------------------------------------------------------------------
-- Attach

-- `row`: header row 5 (UI/Window.lua). Registers the Ledger part that draws
-- the block from the Zones view.
function ZoneRanking.attach(row)
  if ZoneRanking.instance or not row then return ZoneRanking.instance end
  local T, W, S = ns.Theme, ns.UI.Widgets, ns.Theme.sizes
  local block = { view = false, skin = false, n = -1 }
  local holder = CreateFrame("Frame", nil, row)
  holder:SetAllPoints(row)
  holder:Hide()
  block.holder = holder

  block.pills = {}
  for _, value in ipairs(ns.View.ZONE_PERIODS) do block.pills[#block.pills + 1] = newPill(holder, value) end
  block.note = W.text(holder, T.fonts.statSub, T.colors.hint, "RIGHT")
  block.note:SetText(L_NOTE)
  block.rows = {}
  for i = 1, ns.View.RANK_MAX do block.rows[i] = newRow(holder) end

  local function width()
    local w = holder:GetWidth()
    if num(w) and w > 0 then return w end
    return S.minWidth - 2 * (S.padding + 4)
  end

  -- Draws the pills (always) and the ranking rows that fit.
  function block:Draw()
    local view = self.view
    local w = width()
    local current = ns.UI.ZonePeriod.current(ns.db)
    local x = 0
    local top = math.floor((S.headerRowHeight - S.pillHeight) / 2)
    for _, p in ipairs(self.pills) do
      p.text:SetText(ns.UI.ZonePeriod.label(p.value))
      local pw = ZoneRanking.pillWidth(W.textWidth(p.text))
      p.frame:ClearAllPoints()
      p.frame:SetPoint("TOPLEFT", holder, "TOPLEFT", x, -top)
      p.frame:SetSize(pw, S.pillHeight)
      p.chosen = p.value == current
      ZoneRanking.paintPill(p)
      p.frame:Show()
      x = x + pw + S.pillGap
    end
    -- The note right of the pills, when it fits.
    local noteW = math.ceil(W.textWidth(self.note))
    self.note:ClearAllPoints()
    self.note:SetPoint("RIGHT", holder, "TOPRIGHT", 0, -S.headerRowHeight / 2)
    self.note:SetShown(noteW > 0 and x + noteW + S.rankTextGap <= w)

    -- The ranking rows: as many as the window leaves the list room for.
    local n = ZoneRanking.fitNow(view)
    local y = S.headerRowHeight
    for i, r in ipairs(self.rows) do
      local entry = i <= n and view.ranking[i] or nil
      if entry then
        fillRow(r, entry, y, w, holder)
        y = y + ZoneRanking.rowHeight() + S.rankGap
      else
        r.entry = false
        r.frame:Hide()
      end
    end
    self.n = n
    holder:Show()
    ns.UI.Window.setZoneBlock(ZoneRanking.blockHeight(n))
  end

  function block:Clear()
    self.view, self.n = false, -1
    holder:Hide()
    for _, r in ipairs(self.rows) do
      r.entry = false
      r.frame:Hide()
    end
    ns.UI.Window.setZoneBlock(0)
  end

  local part = {}
  function part:Update(view)
    if ZoneRanking.shows(view) then
      block.view = view
      block:Draw()
    else
      block:Clear()
    end
  end
  function part:Relayout()
    if block.view then block:Draw() end
  end
  ns.UI.Ledger.register(part)

  -- A taller or lower window may fit more or fewer ranking rows; a wider one
  -- lays the rows out again.
  local frame = ns.UI.Window and ns.UI.Window.frame
  if frame then
    frame:HookScript("OnSizeChanged", function()
      if block.view and ZoneRanking.shows(block.view) then block:Draw() end
    end)
  end
  -- A skin change that takes the block away (or brings it): redraw once.
  block.skin = ns.Theme.style.zoneRanking == true
  W.onSkin(function()
    local now = ns.Theme.style.zoneRanking == true
    if now == block.skin then return end
    block.skin = now
    if ns.UI.Ledger and ns.UI.Ledger.refresh then ns.UI.Ledger.refresh() end
  end)

  ZoneRanking.instance = block
  return block
end
