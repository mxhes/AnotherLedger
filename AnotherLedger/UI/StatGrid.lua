local ADDON, ns = ...

ns.UI = ns.UI or {}

-- The Session tab's stat tiles and footer bar in skin Graphite
-- (Theme.style.statTiles): four tiles in two rows (or, in a short window, one
-- row of four small ones) in the footer, and the bar with the zone and the
-- day's best gold per hour at the very bottom of the window. What they say
-- comes from StatTiles.lua (pure); UI/Summary.lua owns this and decides when
-- they show. Client-only widgets: every WoW global is touched inside
-- functions only; StatGrid.rects is pure.
-- UNVERIFIED (check in client): the whole look and fit of the tiles and the bar,
-- and SetFontObject with a font object's name (docs/CHECKLIST.md).
local StatGrid = {}
ns.UI.StatGrid = StatGrid

local function num(v) return type(v) == "number" and v == v end

-- Pure. Where the four tiles go in a block `width` wide: { x, y, w, h } each,
-- reading order. "grid": two columns and two rows (the second row is taller by
-- the goal bar when `goalBar`); "row": four columns in one row.
function StatGrid.rects(mode, width, goalBar)
  local s = ns.Theme.sizes
  local tiles = ns.StatTiles
  local out = {}
  if mode == "row" then
    local gap = s.statGapSmall
    local w = math.floor((width - 3 * gap) / 4)
    local h = tiles.tileHeight("row")
    for i = 1, 4 do
      local x = (i - 1) * (w + gap)
      out[i] = { x = x, y = 0, w = i == 4 and width - x or w, h = h }
    end
    return out
  end
  local gap = s.statGap
  local w = math.floor((width - gap) / 2)
  local h = tiles.tileHeight("grid")
  local h2 = h + (goalBar and (s.statGoalBar + s.statGoalBarGap) or 0)
  local x2 = w + gap
  out[1] = { x = 0, y = 0, w = w, h = h }
  out[2] = { x = x2, y = 0, w = width - x2, h = h }
  out[3] = { x = 0, y = h + gap, w = w, h = h2 }
  out[4] = { x = x2, y = h + gap, w = width - x2, h = h2 }
  return out
end

-- The width of a FontString's text, 0 while the client cannot say.
local function textWidth(fs)
  local w = fs:GetStringWidth()
  return num(w) and w or 0
end

-- Gives every text of a coin cell (UI/Coins.lua) another font object.
local function setCoinFont(cell, font)
  if cell.fontKey == font then return end
  cell.fontKey = font
  for _, u in ipairs(ns.UI.Coins.UNITS) do cell.parts[u]:SetFontObject(font) end
  cell.text:SetFontObject(font)
  ns.UI.Coins.clear(cell)
end

-- ---------------------------------------------------------------------------
-- Tiles

-- One tile: fill and a 1 px edge, label, value (a text, or a coin cell for
-- an amount), sub-line and the goal bar.
local function newTile(parent, index)
  local T, W = ns.Theme, ns.UI.Widgets
  local f = CreateFrame("Frame", nil, parent)
  local fill = W.line(f, T.colors.buttonFill, "BACKGROUND")
  fill:SetAllPoints(f)
  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    local e = W.line(f, T.colors.divider, "BORDER")
    if side == "top" or side == "bottom" then
      e:SetHeight(1)
      e:SetPoint(side == "top" and "TOPLEFT" or "BOTTOMLEFT", f, side == "top" and "TOPLEFT" or "BOTTOMLEFT", 0, 0)
      e:SetPoint(side == "top" and "TOPRIGHT" or "BOTTOMRIGHT", f, side == "top" and "TOPRIGHT" or "BOTTOMRIGHT", 0, 0)
    else
      e:SetWidth(1)
      e:SetPoint(side == "left" and "TOPLEFT" or "TOPRIGHT", f, side == "left" and "TOPLEFT" or "TOPRIGHT", 0, 0)
      e:SetPoint(side == "left" and "BOTTOMLEFT" or "BOTTOMRIGHT", f, side == "left" and "BOTTOMLEFT" or "BOTTOMRIGHT", 0, 0)
    end
  end
  local t = { frame = f, index = index, anchorKey = false, textFont = false, fitKey = false }
  t.label = W.text(f, T.fonts.statLabel, T.colors.hint, "LEFT")
  t.text = W.text(f, T.fonts.statValue, T.colors.ink, "LEFT")
  t.cell = ns.UI.Coins.new(f, T.fonts.statValue, index == 1 and T.colors.gold or T.colors.ink)
  t.cell.fontKey = T.fonts.statValue
  t.sub = W.text(f, T.fonts.statSub, T.colors.hint, "LEFT")
  t.track = W.line(f, T.colors.divider, "ARTWORK")
  t.bar = W.line(f, T.colors.goldLine, "OVERLAY")
  t.track:Hide()
  t.bar:Hide()
  t.cell:Hide()
  f:Hide()
  return t
end

-- Fills and places tile `t` from a StatTiles.build entry in `rect`.
local function fillTile(t, spec, rect, mode)
  local T, W, S = ns.Theme, ns.UI.Widgets, ns.Theme.sizes
  local small = mode == "row"
  local avail = math.max(1, rect.w - 2 * S.statPadX)
  local valueH = small and S.statValueSmallHeight or S.statValueHeight
  local hasBar = not small and spec.bar ~= nil
  t.frame:SetSize(rect.w, rect.h)

  -- The label and the value change places with the layout: the value on top
  -- of the label in the one-row tile.
  local labelY = small and (S.statPadY + valueH) or S.statPadY
  local valueY = small and S.statPadY or (S.statPadY + S.statLabelHeight)
  local key = table.concat({ mode, tostring(hasBar), rect.w, rect.h }, ":")
  if t.anchorKey ~= key then
    t.anchorKey = key
    t.label:ClearAllPoints()
    t.label:SetPoint("TOPLEFT", t.frame, "TOPLEFT", S.statPadX, -labelY)
    t.label:SetWidth(avail)
    t.text:ClearAllPoints()
    t.text:SetPoint("LEFT", t.frame, "TOPLEFT", S.statPadX, -(valueY + valueH / 2))
    t.cell:ClearAllPoints()
    t.cell:SetPoint("LEFT", t.frame, "TOPLEFT", S.statPadX, -(valueY + valueH / 2))
    t.sub:ClearAllPoints()
    t.sub:SetPoint("TOPLEFT", t.frame, "TOPLEFT", S.statPadX, -(valueY + valueH + (hasBar and (S.statGoalBar + S.statGoalBarGap) or 0)))
    t.sub:SetWidth(avail)
    t.track:ClearAllPoints()
    t.track:SetPoint("TOPLEFT", t.frame, "TOPLEFT", S.statPadX, -(valueY + valueH))
    t.track:SetSize(avail, S.statGoalBar)
    t.bar:ClearAllPoints()
    t.bar:SetPoint("TOPLEFT", t.track, "TOPLEFT", 0, 0)
  end
  t.label:SetText(spec.label)

  local big, little = small and T.fonts.statValueSmall or T.fonts.statValue, T.fonts.statValueSmall
  local v = spec.value
  if v.copper ~= nil then
    t.text:Hide()
    t.fitKey = false
    t.cell:Show()
    setCoinFont(t.cell, big)
    ns.UI.Coins.set(t.cell, v.copper, nil)
    -- The exact amount, or the rounded one when it does not fit the tile.
    if ns.UI.Coins.align({ t.cell }) > avail and v.rounded then
      ns.UI.Coins.set(t.cell, v.rounded, nil)
      ns.UI.Coins.align({ t.cell })
    end
  else
    t.cell:Hide()
    t.text:Show()
    W.setTextColor(t.text, T.colors[spec.valueColor] or T.colors.ink)
    -- Big font; the small one, then the short text, when it does not fit.
    local function useFont(font)
      if t.textFont ~= font then
        t.textFont = font
        t.text:SetFontObject(font)
      end
    end
    -- Settled once per text: the next tick leaves a fitted text alone.
    local fitKey = mode .. "|" .. avail .. "|" .. v.text
    if t.fitKey ~= fitKey then
      t.fitKey = fitKey
      useFont(big)
      t.text:SetText(v.text)
      if textWidth(t.text) > avail and big ~= little then
        useFont(little)
      end
      if textWidth(t.text) > avail and v.short then t.text:SetText(v.short) end
    end
  end

  t.sub:SetShown(not small)
  if not small then
    W.setTextColor(t.sub, T.colors[spec.subColor] or T.colors.hint)
    t.sub:SetText(spec.sub or "")
  end
  t.track:SetShown(hasBar)
  local width = hasBar and math.floor(avail * spec.bar) or 0
  t.bar:SetShown(hasBar and width > 0)
  if hasBar and width > 0 then t.bar:SetSize(width, S.statGoalBar) end
  t.frame:Show()
end

-- ---------------------------------------------------------------------------
-- Footer bar

local function newBar(bar)
  local T, W, S = ns.Theme, ns.UI.Widgets, ns.Theme.sizes
  local b = { frame = bar }
  local fill = W.line(bar, T.colors.buttonFill, "BACKGROUND")
  fill:SetAllPoints(bar)
  local top = W.line(bar, T.colors.divider, "BORDER")
  top:SetHeight(1)
  top:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
  b.zoneLabel = W.text(bar, T.fonts.statBar, T.colors.hint, "LEFT")
  b.zoneLabel:SetPoint("LEFT", bar, "LEFT", S.statBarPad, 0)
  b.zone = W.text(bar, T.fonts.statBar, T.colors.ink, "LEFT")
  b.zone:SetPoint("LEFT", b.zoneLabel, "RIGHT", 0, 0)
  -- The right end keeps clear of the resize grip in the window's corner.
  b.suffix = W.text(bar, T.fonts.statBar, T.colors.hint, "RIGHT")
  b.suffix:SetPoint("RIGHT", bar, "RIGHT", -(2 + S.gripSize), 0)
  b.best = ns.UI.Coins.new(bar, T.fonts.statBarBold, T.colors.gold)
  b.best:SetPoint("RIGHT", b.suffix, "LEFT", 0, 0)
  b.bestLabel = W.text(bar, T.fonts.statBar, T.colors.hint, "RIGHT")
  b.bestLabel:SetPoint("RIGHT", b.best, "LEFT", 0, 0)
  return b
end

-- Fills the bar from a StatTiles.footer table.
local function fillBar(b, spec)
  local S = ns.Theme.sizes
  b.zoneLabel:SetText(spec.zoneLabel)
  b.zone:SetText(spec.zone)
  b.bestLabel:SetText(spec.bestLabel)
  b.suffix:SetText(spec.suffix)
  local v = spec.best
  ns.UI.Coins.set(b.best, v.copper, v.text)
  ns.UI.Coins.align({ b.best })
  -- The zone takes what the best today leaves; a long name is cut.
  local width = b.frame:GetWidth()
  if num(width) then
    local right = textWidth(b.bestLabel) + b.best:GetWidth() + textWidth(b.suffix) + 2 + S.gripSize
    local room = width - S.statBarPad - textWidth(b.zoneLabel) - right - S.statBarGap
    b.zone:SetWidth(math.max(1, room))
  end
end

-- ---------------------------------------------------------------------------
-- Attach

-- `parent`: the frame the tiles are drawn in (the footer's table frame, which
-- owns the hover), `footer`: the frame they are laid out in, `statusBar`:
-- the window's bottom strip (Window.setStatusBarHeight sizes it).
function StatGrid.attach(parent, footer, statusBar)
  local grid = { tiles = {}, bar = false, mode = false, specs = false, goalBar = false }
  local block = CreateFrame("Frame", nil, parent)
  block:SetAllPoints(footer)
  block:Hide()
  grid.block = block
  for i = 1, 4 do grid.tiles[i] = newTile(block, i) end
  if statusBar then grid.bar = newBar(statusBar) end

  function grid:SetShown(shown)
    block:SetShown(shown)
  end

  -- Draws `specs` (StatTiles.build) in `mode` ("grid" / "row").
  function grid:SetTiles(specs, mode)
    self.specs, self.mode = specs, mode
    local width = footer:GetWidth()
    if not num(width) or width <= 0 then return end
    local goalBar = specs[4] ~= nil and specs[4].bar ~= nil
    local rects = StatGrid.rects(mode, width, goalBar)
    for i, t in ipairs(self.tiles) do
      local spec = specs[i]
      if spec then
        local r = rects[i]
        t.frame:ClearAllPoints()
        t.frame:SetPoint("TOPLEFT", footer, "TOPLEFT", r.x, -r.y)
        fillTile(t, spec, r, mode)
      else
        t.frame:Hide()
      end
    end
  end

  -- Draws the bar from a StatTiles.footer table.
  function grid:SetBar(spec)
    self.barSpec = spec
    if self.bar and spec then fillBar(self.bar, spec) end
  end

  -- New font sizes: the amounts are measured again on the next draw.
  function grid:ApplySizes()
    for _, t in ipairs(self.tiles) do
      t.anchorKey, t.textFont, t.fitKey = false, false, false
      ns.UI.Coins.clear(t.cell)
    end
    if self.bar then ns.UI.Coins.clear(self.bar.best) end
  end

  -- The window got wider or narrower: the tiles and the bar are laid out again.
  local function again()
    if grid.specs and block:IsShown() then grid:SetTiles(grid.specs, grid.mode) end
    if grid.barSpec then grid:SetBar(grid.barSpec) end
  end
  footer:HookScript("OnSizeChanged", again)
  if statusBar then statusBar:HookScript("OnSizeChanged", function() if grid.barSpec then grid:SetBar(grid.barSpec) end end) end
  return grid
end
