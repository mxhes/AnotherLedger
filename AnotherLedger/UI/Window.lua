local ADDON, ns = ...

local L = ns.L

ns.UI = ns.UI or {}

-- Client-only module: every WoW global is touched inside functions only.
local Window = {}
ns.UI.Window = Window

local TITLE = L["Session Ledger"]
local TOPBOX_EMPTY = 0.001     -- zero-height frames anchor badly; keep a hair
local COLLAPSED_ROW = TOPBOX_EMPTY -- height of the hidden Daily farm row

local function theme() return ns.Theme end

local function winDB()
  local db = Window.db
  if not db then return nil end
  db.window = db.window or {}
  return db.window
end

-- Screen size expressed in the frame's own scale units.
local function screenSize(frame)
  local fs = frame:GetEffectiveScale()
  if not fs or fs == 0 then fs = 1 end
  local us = UIParent:GetEffectiveScale()
  return UIParent:GetWidth() * us / fs, UIParent:GetHeight() * us / fs
end

-- CENTER-relative offsets from the UIParent center, in the frame's scale units.
local function centerOffset(frame)
  local fx, fy = frame:GetCenter()
  local ux, uy = UIParent:GetCenter()
  if not fx or not ux then return nil end
  local fs = frame:GetEffectiveScale()
  if not fs or fs == 0 then fs = 1 end
  local us = UIParent:GetEffectiveScale()
  return (fx * fs - ux * us) / fs, (fy * fs - uy * us) / fs
end

-- Pure. Resize minimum width: the Theme minimum, raised (never lowered) to the
-- width the rows need with the measured font.
function Window.effectiveMinWidth(themeMin, required)
  if type(required) == "number" and required == required and required > themeMin then
    return required
  end
  return themeMin
end

-- Layout mode: "full" (the ledger) or "compact" (the glance). Ledger.setMode
-- switches it through Window.applyMode.
Window.MODES = { full = true, compact = true }
Window.mode = "full"
-- Hide in combat: true from combat start to its end (Window.combatHide /
-- combatShow), so an automatic show waits.
Window.inCombat = false

local function compact() return Window.mode == "compact" end

local function minWidth()
  if compact() then return theme().sizes.compactMinWidth end
  local need = Window.requiredWidth
  local header = Window.headerWidth
  if type(header) == "number" and header == header and (type(need) ~= "number" or header > need) then need = header end
  return Window.effectiveMinWidth(theme().sizes.minWidth, need)
end

local function minHeight()
  local T = theme()
  local S = T.sizes
  -- The Blizzard frame's title bar takes room above the header.
  if not compact() then return S.minHeight + T.extraTop(T.style.border, false) end
  local C = ns.UI.Compact
  return C and C.minHeight and C.minHeight() or S.compactMinHeight
end

-- Pure. A theme color with its alpha scaled by `scale` (0..1).
function Window.scaledColor(c, scale)
  local a = c[4] or 1
  if type(scale) ~= "number" or scale ~= scale then scale = 1 end
  scale = math.min(1, math.max(0, scale))
  return { c[1], c[2], c[3], a * scale }
end

-- Opacity and brightness (options "alpha" / "brightness") of the background
-- and border of `frame`; text and rows are not touched.
function Window.paintLook(frame)
  if not frame or not frame.SetBackdropColor then return end
  local T = theme()
  local alpha, k = ns.Util.setting("alpha", 1), ns.Util.setting("brightness", 1)
  local bliz = T.style.border == "blizzard"
  local bg = Window.scaledColor(T.scaleColor(T.colors.panelTint, k * T.backgroundLift(T.style.border)), alpha)
  frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
  local bd = Window.scaledColor(T.scaleColor(T.colors.panelBorder, k), alpha)
  frame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4])
  ns.UI.Widgets.paintEdges(frame, bd)
  Window.paintHeaderBar(frame)
  -- The game's metal frame (Blizzard border) fades with the window.
  ns.UI.Widgets.setArtAlpha(frame, alpha)
  local box = frame.listBox
  if type(box) == "table" and type(box.edge) == "table" then
    local scales = T.skinScales
    -- Blizzard: the game's marble inside the list box, tinted like the stone.
    if bliz then
      box.fill:SetTexture(T.blizzard.inset, "REPEAT", "REPEAT")
    else
      box.fill:SetTexture(T.textures.rowHighlight)
    end
    if box.fill.SetHorizTile then box.fill:SetHorizTile(bliz); box.fill:SetVertTile(bliz) end
    local lift = bliz and scales.blizzardInset or scales.listBox
    local fill = Window.scaledColor(T.scaleColor(T.colors.panelTint, lift * k), alpha)
    box.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4])
    local dark = Window.scaledColor(T.scaleColor(T.colors.panelBorder, scales.edgeDark * k), alpha)
    local px = ns.UI.Widgets.pixels(box, 1)
    for side, c in pairs({ top = dark, left = dark, bottom = bd, right = bd }) do
      if side == "top" or side == "bottom" then box.edge[side]:SetHeight(px) else box.edge[side]:SetWidth(px) end
      box.edge[side]:SetVertexColor(c[1], c[2], c[3], c[4])
    end
  end
end

-- Header bar (every skin but with the Blizzard frame art): colors of the strip
-- behind the title row (the surface color) and its rule (the gold line), with
-- the window's opacity and brightness. Runs from paintLook, so a color change
-- recolors it.
function Window.paintHeaderBar(frame)
  local bar = frame and frame.headerBar
  if type(bar) ~= "table" then return end
  local T = theme()
  local alpha, k = ns.Util.setting("alpha", 1), ns.Util.setting("brightness", 1)
  local fill = Window.scaledColor(T.scaleColor(T.colors.surface, k), alpha)
  bar.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4])
  local rule = Window.scaledColor(T.scaleColor(T.colors.goldLine, k), alpha)
  bar.rule:SetVertexColor(rule[1], rule[2], rule[3], rule[4])
end

-- The header bar's place: from the inner edge of the border (Theme.headerBarInset
-- follows the border: past Thin's and Bevel's lines, the Round tooltip edge)
-- to just under the title row.
function Window.placeHeaderBar(frame)
  local bar = frame and frame.headerBar
  if type(bar) ~= "table" or not frame.header then return end
  local T = theme()
  local inset = T.headerBarInset(T.style.border)
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -inset)
  bar:SetPoint("BOTTOM", frame.header.row1, "BOTTOM", 0, -T.sizes.headerBarPad)
end

-- Option "skinListBox": the sunken box shows behind the list in the full
-- layout only.
function Window.applyListBox()
  local frame = Window.frame
  if not frame or type(frame.listBox) ~= "table" then return end
  local full = Window.mode ~= "compact"
  frame.listBox:SetShown(ns.Theme.style.listBox == true and full)
end

-- The ledger window and the options panel share one background look.
function Window.applyLook()
  Window.paintLook(Window.frame)
  local P = ns.UI.OptionsPanel
  if P then Window.paintLook(P.frame) end
end

local function applyBounds(frame)
  if frame.SetResizeBounds then
    frame:SetResizeBounds(minWidth(), minHeight())
  elseif frame.SetMinResize then
    frame:SetMinResize(minWidth(), minHeight())
  end
end

-- The saved size of the current mode: db.window.width / height for full,
-- db.window.compact for compact.
local function sizeSlot(w)
  if not compact() then return w end
  if type(w.compact) ~= "table" then w.compact = {} end
  return w.compact
end

local clamp = ns.Util.clamp

-- Option "lockWindow": no moving, no resizing.
local function locked()
  return ns.Util.setting("lockWindow", false) == true
end

local function scaleSetting()
  return ns.Util.setting("windowScale", 1)
end

local function save()
  local frame, w = Window.frame, winDB()
  if not frame or not w then return end
  local x, y = centerOffset(frame)
  if x then
    w.point = "CENTER"
    w.x = x
    w.y = y
  end
  local slot = sizeSlot(w)
  slot.width = frame:GetWidth()
  slot.height = frame:GetHeight()
  -- Hidden for combat or shown / hidden by an automatic option: keep the
  -- player's own state.
  if not (Window.hiddenByCombat or Window.shownBy or Window.hiddenBy) then w.hidden = not frame:IsShown() end
end

-- Pure. (x, y) = CENTER offset of a w x h window from the screen center on a
-- sw x sh screen. Returns the offset and size moved the shortest way back onto
-- the screen: a window that is only `tol` (default 1) px outside stays where it
-- is, and one larger than the screen shrinks to the screen size.
function Window.clampToScreen(x, y, w, h, sw, sh, tol)
  tol = tol or 1
  if w > sw then w = sw end
  if h > sh then h = sh end
  local maxX, maxY = (sw - w) / 2, (sh - h) / 2
  if x > maxX + tol then x = maxX elseif x < -maxX - tol then x = -maxX end
  if y > maxY + tol then y = maxY elseif y < -maxY - tol then y = -maxY end
  return x, y, w, h
end

-- Moves the frame back onto the screen (nearest valid position) when any part
-- of it lies outside; flush against an edge is fine.
local function ensureOnScreen(frame)
  local sw, sh = screenSize(frame)
  local x, y = centerOffset(frame)
  if not x then return end
  local w, h = frame:GetWidth(), frame:GetHeight()
  local nx, ny, nw, nh = Window.clampToScreen(x, y, w, h, sw, sh, 1)
  if nx ~= x or ny ~= y or nw ~= w or nh ~= h then
    frame:ClearAllPoints()
    frame:SetSize(nw, nh)
    frame:SetPoint("CENTER", UIParent, "CENTER", nx, ny)
  end
end

-- The current mode's saved size, clamped to its minimum and the screen.
local function modeSize(frame)
  local S = theme().sizes
  local w = winDB() or {}
  local slot = compact() and (type(w.compact) == "table" and w.compact or {}) or w
  local sw, sh = screenSize(frame)
  local defaults = ns.DB.defaults.window
  local dw, dh = defaults.width, defaults.height
  if compact() then dw, dh = S.compactWidth, S.compactHeight end
  return clamp(tonumber(slot.width) or dw, minWidth(), sw), clamp(tonumber(slot.height) or dh, minHeight(), sh)
end

local function restore(frame)
  local w = winDB() or {}
  frame:SetSize(modeSize(frame))
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "CENTER", tonumber(w.x) or 0, tonumber(w.y) or 0)
  ensureOnScreen(frame)
end

-- Pure. One axis of Window.snapToGrid: `pos` = center offset, `half` = half
-- the size. Moves the edge or center nearest to a grid line (a multiple of
-- `spacing` from the screen center) onto it, if that is at most `dist` away.
local function snapAxis(pos, half, spacing, dist)
  local best
  for _, c in ipairs({ pos - half, pos, pos + half }) do
    local d = math.floor(c / spacing + 0.5) * spacing - c
    if not best or math.abs(d) < math.abs(best) then best = d end
  end
  if math.abs(best) <= dist then return pos + best end
  return pos
end

-- Pure. (x, y) = CENTER offset of a w x h window from the screen center. The
-- Edit Mode grid has lines through the screen center and every `spacing` from
-- it; each axis snaps its nearest edge or center onto a line within `dist`.
-- Returns the (maybe) moved offset; no valid spacing = unchanged.
function Window.snapToGrid(x, y, w, h, spacing, dist)
  if type(spacing) ~= "number" or spacing ~= spacing or spacing <= 0 then return x, y end
  dist = dist or 0
  return snapAxis(x, w / 2, spacing, dist), snapAxis(y, h / 2, spacing, dist)
end

-- Spacing of the Edit Mode grid in UIParent units, or nil when unknown.
-- EditModeManagerFrame.Grid.gridSpacing, else
-- EditModeManagerFrame:GetAccountSettingValue(Enum.EditModeAccountSetting.GridSpacing).
local function gridSpacing()
  local em = EditModeManagerFrame
  if type(em) ~= "table" then return nil end
  local s = type(em.Grid) == "table" and em.Grid.gridSpacing
  if type(s) ~= "number" and type(em.GetAccountSettingValue) == "function"
    and type(Enum) == "table" and type(Enum.EditModeAccountSetting) == "table"
    and Enum.EditModeAccountSetting.GridSpacing ~= nil then
    local ok, v = pcall(em.GetAccountSettingValue, em, Enum.EditModeAccountSetting.GridSpacing)
    if ok then s = v end
  end
  if type(s) == "number" and s > 0 then return s end
  return nil
end

-- Option "snapToGrid": after a drag, snap the window onto the Edit Mode grid.
local function snapFrame(frame)
  if not ns.Util.setting("snapToGrid", false) then return end
  local spacing = gridSpacing()
  local x, y = centerOffset(frame)
  if not spacing or not x then return end
  -- The grid is in UIParent units, the offsets in the frame's own (scaled) units.
  local fs = frame:GetEffectiveScale()
  if not fs or fs == 0 then fs = 1 end
  local k = UIParent:GetEffectiveScale() / fs
  local nx, ny = Window.snapToGrid(x, y, frame:GetWidth(), frame:GetHeight(),
    spacing * k, theme().sizes.gridSnapDistance * k)
  if nx ~= x or ny ~= y then
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", nx, ny)
    ensureOnScreen(frame)
  end
end

-- Dragging the header (or a header part that catches the mouse, like the
-- Daily farm strip) moves the window unless it is locked.
function Window.beginDrag()
  local frame = Window.frame
  if frame and not locked() then frame:StartMoving() end
end

function Window.endDrag()
  local frame = Window.frame
  if not frame then return end
  frame:StopMovingOrSizing()
  frame:SetUserPlaced(false) -- db.window is the only position store
  snapFrame(frame)
  Window.rememberCorner()
  save()
  -- Redraw so the source tags snap to whole screen pixels at the new place.
  if ns.UI.Ledger and ns.UI.Ledger.refresh then ns.UI.Ledger.refresh() end
end

local function makeRow(parent, anchorTo, firstRow)
  local row = CreateFrame("Frame", nil, parent)
  row:SetHeight(theme().sizes.headerRowHeight)
  if firstRow then
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
  else
    row:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", anchorTo, "BOTTOMRIGHT", 0, 0)
  end
  return row
end

local function build(db)
  local T = theme()
  local inset = T.sizes.padding + 4

  local frame = CreateFrame("Frame", "AnotherLedgerWindow", UIParent, "BackdropTemplate")
  frame:SetFrameStrata("MEDIUM")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:SetUserPlaced(false)
  frame:SetResizable(true)
  frame:EnableMouse(true)
  applyBounds(frame)

  ns.UI.Widgets.applyBackdrop(frame)

  -- Header rows: row1 title and buttons, row2 filters, rowFarm the Daily
  -- strip (optional), row3 tabs, row4 sub-tabs (optional). Dragging the header
  -- moves the window.
  local header = CreateFrame("Frame", nil, frame)
  header:SetHeight(T.sizes.headerHeight)
  header:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -inset)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", Window.beginDrag)
  header:SetScript("OnDragStop", Window.endDrag)
  header.row1 = makeRow(header, nil, true)
  header.row2 = makeRow(header, header.row1, false)
  -- Daily farm strip between the filters and the tabs, only while there is a
  -- pick (Window.setFarmRow); collapsed to (almost) no height while hidden.
  header.rowFarm = makeRow(header, header.row2, false)
  header.rowFarm:SetHeight(COLLAPSED_ROW)
  header.rowFarm:Hide()
  header.row3 = makeRow(header, header.rowFarm, false)
  -- Row 4: sub-tabs (History: Sessions / Zones), only while the shown tab has
  -- them (Window.setSubtabRow).
  header.row4 = makeRow(header, header.row3, false)
  header.row4:Hide()
  -- Row 5: the Zones period pills and ranking rows (skin Graphite,
  -- UI/ZoneRanking.lua), under the sub-tabs; as high as the block
  -- (Window.setZoneBlock), collapsed while there is none.
  header.row5 = makeRow(header, header.row4, false)
  header.row5:SetHeight(COLLAPSED_ROW)
  header.row5:Hide()

  -- In the titles color (option "Titles and totals"), like the options title.
  local title = ns.UI.Widgets.text(header.row1, T.fonts.title, T.colors.gold)
  title:SetPoint("LEFT", header.row1, "LEFT", 0, 0)
  title:SetText(TITLE)
  header.title = title

  -- Double-clicking the title switches full / compact (Window.onTitleDoubleClick,
  -- set by the Ledger); dragging it still moves the window.
  -- OnDoubleClick does not fire after a drag.
  local titleButton = CreateFrame("Button", nil, header.row1)
  titleButton:SetPoint("TOPLEFT", header.row1, "TOPLEFT", 0, 0)
  titleButton:SetSize(T.sizes.titleButtonWidth, T.sizes.headerRowHeight)
  titleButton:RegisterForClicks("LeftButtonUp")
  titleButton:RegisterForDrag("LeftButton")
  titleButton:SetScript("OnDoubleClick", function()
    if Window.onTitleDoubleClick then Window.onTitleDoubleClick() end
  end)
  titleButton:SetScript("OnDragStart", function() Window.beginDrag() end)
  titleButton:SetScript("OnDragStop", function() Window.endDrag() end)
  header.titleButton = titleButton

  -- Top finds box at the very bottom, under the summaries; collapsed (hidden,
  -- ~0 high) until Summary sizes it. Stack from the bottom: topBox, footer
  -- (the three summaries), list area, header.
  -- Under it the status bar (skin Graphite, Session tab; UI/StatGrid.lua):
  -- the window's very bottom strip, collapsed like the Top finds box.
  local statusBar = CreateFrame("Frame", nil, frame)
  statusBar:SetHeight(TOPBOX_EMPTY)
  statusBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", inset, inset)
  statusBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  statusBar:Hide()

  local topBox = CreateFrame("Frame", nil, frame)
  topBox:SetHeight(TOPBOX_EMPTY)
  topBox:SetPoint("BOTTOMLEFT", statusBar, "TOPLEFT", 0, 0)
  topBox:SetPoint("BOTTOMRIGHT", statusBar, "TOPRIGHT", 0, 0)
  topBox:Hide()

  local footer = CreateFrame("Frame", nil, frame)
  footer:SetHeight(T.sizes.footerHeight)
  footer:SetPoint("BOTTOMLEFT", topBox, "TOPLEFT", 0, 0)
  footer:SetPoint("BOTTOMRIGHT", topBox, "TOPRIGHT", 0, 0)

  local listArea = CreateFrame("Frame", nil, frame)
  listArea:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
  listArea:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 0)
  listArea:SetClipsChildren(true)

  -- Sunken list (option "skinListBox"): a darker box behind the list rows with
  -- a sunken edge (dark top / left, light bottom / right). It reaches
  -- listBoxPad into the side padding only, so no row moves.
  local listBox = CreateFrame("Frame", nil, frame)
  local pad = T.sizes.listBoxPad
  listBox:SetPoint("TOPLEFT", listArea, "TOPLEFT", -pad, 0)
  listBox:SetPoint("BOTTOMRIGHT", listArea, "BOTTOMRIGHT", pad, 0)
  -- Above the window's own background, below the list and its rows.
  listBox:SetFrameLevel(frame:GetFrameLevel() + 1)
  listArea:SetFrameLevel(frame:GetFrameLevel() + 3)
  listBox:EnableMouse(false)
  local function boxTex(layer)
    local t = listBox:CreateTexture(nil, layer)
    t:SetTexture(T.textures.rowHighlight)
    return t
  end
  listBox.fill = boxTex("BACKGROUND")
  listBox.fill:SetAllPoints(listBox)
  local edge = { top = boxTex("BORDER"), left = boxTex("BORDER"), bottom = boxTex("BORDER"), right = boxTex("BORDER") }
  edge.top:SetPoint("TOPLEFT", listBox, "TOPLEFT", 0, 0); edge.top:SetPoint("TOPRIGHT", listBox, "TOPRIGHT", 0, 0)
  edge.bottom:SetPoint("BOTTOMLEFT", listBox, "BOTTOMLEFT", 0, 0); edge.bottom:SetPoint("BOTTOMRIGHT", listBox, "BOTTOMRIGHT", 0, 0)
  edge.left:SetPoint("TOPLEFT", listBox, "TOPLEFT", 0, 0); edge.left:SetPoint("BOTTOMLEFT", listBox, "BOTTOMLEFT", 0, 0)
  edge.right:SetPoint("TOPRIGHT", listBox, "TOPRIGHT", 0, 0); edge.right:SetPoint("BOTTOMRIGHT", listBox, "BOTTOMRIGHT", 0, 0)
  listBox.edge = edge
  listBox:Hide()

  -- Header bar (Window.applyChrome): a strip behind the title row with a rule
  -- along its bottom. A child at the window's own level, so the header and its
  -- rows draw over it; hidden over the Blizzard frame art.
  local headerBar = CreateFrame("Frame", nil, frame)
  headerBar:SetFrameLevel(frame:GetFrameLevel())
  headerBar:EnableMouse(false)
  headerBar.fill = headerBar:CreateTexture(nil, "BACKGROUND")
  headerBar.fill:SetTexture(T.textures.rowHighlight)
  headerBar.fill:SetAllPoints(headerBar)
  headerBar.rule = headerBar:CreateTexture(nil, "BORDER")
  headerBar.rule:SetTexture(T.textures.rowHighlight)
  headerBar.rule:SetHeight(T.sizes.headerBarRule)
  headerBar.rule:SetPoint("BOTTOMLEFT", headerBar, "BOTTOMLEFT", 0, 0)
  headerBar.rule:SetPoint("BOTTOMRIGHT", headerBar, "BOTTOMRIGHT", 0, 0)
  headerBar:Hide()
  frame.headerBar = headerBar

  -- Compact mode body (UI/Compact.lua): under the title row, hidden in full.
  local compactArea = CreateFrame("Frame", nil, frame)
  compactArea:SetPoint("TOPLEFT", header.row1, "BOTTOMLEFT", 0, -T.sizes.padding / 2)
  compactArea:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  compactArea:SetClipsChildren(true)
  compactArea:Hide()

  -- Resize grip, bottom right.
  local grip = CreateFrame("Button", nil, frame)
  grip:SetSize(T.sizes.gripSize, T.sizes.gripSize)
  grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -T.sizes.gripInset, T.sizes.gripInset)
  grip:SetFrameLevel(frame:GetFrameLevel() + 10)
  grip:SetNormalTexture(T.textures.resizeGrip)
  grip:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" and not locked() then frame:StartSizing("BOTTOMRIGHT") end
  end)
  grip:SetScript("OnMouseUp", function()
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false)
    -- StartSizing leaves the frame anchored on a corner; normalize to CENTER.
    local x, y = centerOffset(frame)
    if x then
      local w, h = frame:GetWidth(), frame:GetHeight()
      frame:ClearAllPoints()
      frame:SetPoint("CENTER", UIParent, "CENTER", x, y)
      frame:SetSize(w, h)
    end
    Window.rememberCorner()
    save()
  end)

  frame:RegisterEvent("UI_SCALE_CHANGED")
  frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
  frame:SetScript("OnEvent", function(self) ensureOnScreen(self) end)

  frame.header = header
  frame.topBox = topBox
  frame.statusBar = statusBar
  frame.listArea = listArea
  frame.listBox = listBox
  ns.UI.Widgets.onSkin(Window.applyListBox)
  ns.UI.Widgets.onSkin(Window.applyChrome)
  frame.footer = footer
  frame.grip = grip
  frame.compact = compactArea
  grip:SetShown(not locked())

  Window.db = db
  -- The scale first: the saved position and size are in the scaled units.
  frame:SetScale(scaleSetting())
  restore(frame)
  local w = winDB()
  local startHidden = ns.Options ~= nil and ns.Options.get(db, "startHidden") == true
  frame:SetShown(not ((w and w.hidden) or startHidden))
  return frame
end

-- Option "windowScale": rescales the window and keeps its center where it is
-- on the screen.
function Window.applyScale()
  local frame = Window.frame
  if not frame then return end
  local scale = scaleSetting()
  local old = frame:GetScale()
  if not old or old == 0 then old = 1 end
  if math.abs(old - scale) < 0.0001 then return end
  local x, y = centerOffset(frame)
  frame:SetScale(scale)
  if x then
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", x * old / scale, y * old / scale)
  end
  ensureOnScreen(frame)
  save()
end

-- Option "lockWindow": the resize grip only shows while the window can be resized.
function Window.applyLock()
  local frame = Window.frame
  if frame and frame.grip then frame.grip:SetShown(not locked()) end
end

-- Creates the window once; later calls return the same frame.
function Window.create(db)
  if db then Window.db = db end
  if Window.frame then return Window.frame end
  if not Window.db then return nil end
  Window.frame = build(Window.db)
  return Window.frame
end

local CORNERS = { TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }

-- Pure. The corner nearest to the screen edges of a window whose CENTER is
-- (x, y) from the screen center: left half LEFT (else RIGHT), top half TOP
-- (else BOTTOM).
function Window.cornerFor(x, y)
  return (y >= 0 and "TOP" or "BOTTOM") .. (x <= 0 and "LEFT" or "RIGHT")
end

-- Pure. The CENTER offset (x, y) of a window resized from oldW x oldH to
-- newW x newH so that `corner` ("TOPLEFT", ...) stays put; without a valid
-- corner the one nearest to the screen edge (Window.cornerFor).
function Window.keepCorner(x, y, oldW, oldH, newW, newH, corner)
  if not CORNERS[corner] then corner = Window.cornerFor(x, y) end
  local dx, dy = (newW - oldW) / 2, (newH - oldH) / 2
  local left = corner:sub(-4) == "LEFT"
  local top = corner:sub(1, 3) == "TOP"
  return left and x + dx or x - dx, top and y - dy or y + dy
end

-- The corner a resize keeps: picked where the player put the window
-- (Window.rememberCorner) and saved as db.window.corner. Picking it from the
-- current center at every resize let a switch move the center over the screen
-- middle, so the way back kept the other edge and the window walked.
local function anchorCorner(frame)
  local w = winDB()
  if w and CORNERS[w.corner] then return w.corner end
  local x, y = centerOffset(frame)
  if not x then return nil end
  local corner = Window.cornerFor(x, y)
  if w then w.corner = corner end
  return corner
end

-- After a drag or resize by the player: the corner nearest to the edge now.
function Window.rememberCorner()
  local frame, w = Window.frame, winDB()
  if not (frame and w) then return end
  local x, y = centerOffset(frame)
  if x then w.corner = Window.cornerFor(x, y) end
end

-- Resizes the frame so its anchor corner stays where it is on the screen.
local function resizeKeepingCorner(frame, newW, newH)
  local oldW, oldH = frame:GetWidth(), frame:GetHeight()
  local x, y = centerOffset(frame)
  frame:SetSize(newW, newH)
  if x and (newW ~= oldW or newH ~= oldH) then
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER",
      Window.keepCorner(x, y, oldW, oldH, newW, newH, anchorCorner(frame)))
  end
end

-- Raises the resize minimum to what the measured rows need (never below the
-- Theme minimum) and widens the window when it is currently narrower (its
-- anchor corner stays put).
function Window.setMinWidth(required)
  Window.requiredWidth = required
  local frame = Window.frame
  if not frame then return end
  applyBounds(frame)
  local min = minWidth()
  if frame:GetWidth() < min then
    resizeKeepingCorner(frame, min, frame:GetHeight())
    ensureOnScreen(frame)
    save()
  end
end

-- The header rows' measured need (Ledger.measureHeader, window chrome
-- included) also raises the minimum: long translations never clip a tab or
-- a button.
function Window.setHeaderWidth(required)
  Window.headerWidth = required
  Window.setMinWidth(Window.requiredWidth)
end

-- Theme.sizes changed (font size options): new resize bounds, and a window
-- that is now below the minimum grows to it.
function Window.applySizes()
  local frame = Window.frame
  if not frame then return end
  applyBounds(frame)
  local w, h = frame:GetWidth(), frame:GetHeight()
  local nw, nh = math.max(w, minWidth()), math.max(h, minHeight())
  if nw ~= w or nh ~= h then
    resizeKeepingCorner(frame, nw, nh)
    ensureOnScreen(frame)
    save()
  end
end

-- The optional parts shown right now: sub-tab row, Daily farm row, Top finds,
-- the height of the Zones block under the sub-tabs (0: none).
local optionalRows = { subtab = false, farm = false, topBox = false, statusBar = false, zones = 0 }

-- Pure. Which parts of the window a mode shows. Full: the filter and tab rows,
-- list and footer (the Daily farm row, sub-tab row and Top finds follow their
-- own setters); compact: only the compact body.
function Window.modeParts(mode)
  if mode == "compact" then
    return { row2 = false, rowFarm = false, row3 = false, row4 = false, row5 = false, listArea = false,
      footer = false, topBox = false, compact = true }
  end
  return { row2 = true, row3 = true, listArea = true, footer = true, compact = false }
end

-- Pure. Header height: the three fixed rows plus each optional row shown
-- (and `zones`, the height of the Zones block under the sub-tabs, 0 or nil:
-- none); compact mode has the title row only.
function Window.headerHeight(subtab, farm, mode, zones)
  local S = theme().sizes
  if mode == "compact" then return S.headerRowHeight end
  local h = S.headerHeight
  if subtab then h = h + S.headerRowHeight end
  if farm then h = h + S.headerRowHeight end
  if subtab and type(zones) == "number" and zones > 0 then h = h + zones end
  return h
end

-- The header's height without the Zones block, as it is now (the block fits
-- itself into what the window leaves, UI/ZoneRanking.lua).
function Window.baseHeaderHeight()
  return Window.headerHeight(optionalRows.subtab, optionalRows.farm, Window.mode, 0)
end

local function applyHeaderHeight()
  local frame = Window.frame
  if not (frame and frame.header) then return end
  frame.header:SetHeight(Window.headerHeight(optionalRows.subtab, optionalRows.farm, Window.mode,
    optionalRows.zones))
end

-- Row 5 under the sub-tabs is `height` high (0: collapsed); the list below
-- moves with the header.
function Window.setZoneBlock(height)
  local frame = Window.frame
  if not (frame and frame.header and frame.header.row5) then return end
  if type(height) ~= "number" or height ~= height or height < 0 then height = 0 end
  optionalRows.zones = height
  local row = frame.header.row5
  row:SetHeight(height > 0 and height or COLLAPSED_ROW)
  row:SetShown(height > 0 and optionalRows.subtab and not compact())
  applyHeaderHeight()
end

-- Shows or hides header row 4 (sub-tabs); the list area below the header
-- follows by anchoring.
function Window.setSubtabRow(shown)
  local frame = Window.frame
  if not (frame and frame.header and frame.header.row4) then return end
  optionalRows.subtab = shown and true or false
  frame.header.row4:SetShown(optionalRows.subtab and not compact())
  frame.header.row5:SetShown(optionalRows.zones > 0 and optionalRows.subtab and not compact())
  applyHeaderHeight()
end

-- Shows or hides the Daily farm row (between the filters and the tabs).
function Window.setFarmRow(shown)
  local frame = Window.frame
  if not (frame and frame.header and frame.header.rowFarm) then return end
  optionalRows.farm = shown and true or false
  local row = frame.header.rowFarm
  row:SetHeight(optionalRows.farm and theme().sizes.headerRowHeight or COLLAPSED_ROW)
  row:SetShown(optionalRows.farm and not compact())
  applyHeaderHeight()
end

-- Switches the layout mode: the old mode's size is saved, the new mode's size
-- and minimum applied, the parts shown / hidden. The anchor corner (nearest
-- to the screen edge where the player put the window) stays where it is.
function Window.applyMode(mode)
  if not Window.MODES[mode] then mode = "full" end
  local frame = Window.frame
  if not frame then
    Window.mode = mode
    return
  end
  -- The first call (login) only applies the saved layout: the saved center
  -- is already that layout's own.
  local changed = mode ~= Window.mode and Window.modeApplied == true
  if changed then save() end
  Window.mode = mode
  applyBounds(frame)
  local newW, newH = modeSize(frame)
  if changed then resizeKeepingCorner(frame, newW, newH) else frame:SetSize(newW, newH) end
  local parts = Window.modeParts(mode)
  local full = mode == "full"
  local h = frame.header
  h.row2:SetShown(parts.row2)
  h.row3:SetShown(parts.row3)
  h.rowFarm:SetShown(full and optionalRows.farm)
  h.row4:SetShown(full and optionalRows.subtab)
  h.row5:SetShown(full and optionalRows.subtab and optionalRows.zones > 0)
  frame.listArea:SetShown(parts.listArea)
  frame.footer:SetShown(parts.footer)
  frame.topBox:SetShown(full and optionalRows.topBox)
  frame.statusBar:SetShown(full and optionalRows.statusBar)
  frame.compact:SetShown(parts.compact)
  Window.applyListBox()
  applyHeaderHeight()
  Window.applyChrome()
  ensureOnScreen(frame)
  save()
  Window.modeApplied = true
end

-- The window chrome of the border: with the Blizzard frame the header moves
-- under the frame's title bar and the title into the bar (compact: onto the
-- dialog frame's plate, sized to fit it); the close, options and mode
-- buttons move into the bar (Header:SetBar). Other borders: the title on the
-- left of header row 1. Runs on a skin, mode or title change.
function Window.applyChrome()
  local frame = Window.frame
  if not (frame and frame.header) then return end
  local T = theme()
  local S, W = T.sizes, ns.UI.Widgets
  local isCompact = compact()
  frame.blizCompact = isCompact
  local art = W.frameArt(frame)
  local h = frame.header
  local inset = S.padding + 4
  local top = inset + (art and T.extraTop(T.style.border, isCompact) or 0)
  h:ClearAllPoints()
  h:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -top)
  h:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -top)
  local title, button = h.title, h.titleButton
  title:ClearAllPoints()
  button:ClearAllPoints()
  if art then
    if isCompact then
      title:SetPoint("CENTER", frame, "TOP", 0, S.blizzardPlateRise - S.blizzardPlateHeight / 2)
    else
      title:SetPoint("TOP", frame, "TOP", 0, S.blizzardTitleY)
    end
    local w = math.ceil(W.textWidth(title)) + 2 * S.blizzardPlatePad
    button:SetPoint("CENTER", title, "CENTER", 0, 0)
    button:SetSize(w, S.buttonHeight)
    W.setPlateWidth(frame, w)
  else
    title:SetPoint("LEFT", h.row1, "LEFT", 0, 0)
    button:SetPoint("TOPLEFT", h.row1, "TOPLEFT", 0, 0)
    button:SetSize(S.titleButtonWidth, S.headerRowHeight)
  end
  -- Header bar: not over the Blizzard frame art (its own title plate); inside
  -- the border's edge.
  if type(frame.headerBar) == "table" then
    Window.placeHeaderBar(frame)
    frame.headerBar:SetShown(not art)
    Window.paintHeaderBar(frame)
  end
  local Header = ns.UI.Header
  if Header and type(Header.instance) == "table" then Header.instance:SetBar(art ~= nil and not isCompact, frame) end
  applyBounds(frame)
end

function Window.setTitle(text)
  local frame = Window.frame
  if frame and frame.header and frame.header.title then
    frame.header.title:SetText(text)
    if ns.Theme.style.border == "blizzard" then Window.applyChrome() end
  end
end

-- Height of the footer (the summaries); the list area reflows by anchoring.
function Window.setFooterHeight(h)
  local frame = Window.frame
  if not frame then return end
  h = tonumber(h) or ns.Theme.sizes.footerHeight
  -- No footer (History, Zones): a hair, not 0, or the list anchored on it
  -- does not draw (zero-height frames anchor badly).
  frame.footer:SetHeight(h > 0 and h or TOPBOX_EMPTY)
end

-- Resizes the Top finds box; 0 collapses it. listArea reflows by anchoring.
function Window.setTopBoxHeight(h)
  local frame = Window.frame
  if not frame then return end
  h = tonumber(h) or 0
  optionalRows.topBox = h > 0
  if h <= 0 then
    frame.topBox:SetHeight(TOPBOX_EMPTY)
    frame.topBox:Hide()
  else
    frame.topBox:SetHeight(h)
    frame.topBox:SetShown(not compact())
  end
end

-- Resizes the status bar under Top finds (the Session tab's zone and best
-- today in skin Graphite); 0 collapses it. The Top finds box sits on it.
function Window.setStatusBarHeight(h)
  local frame = Window.frame
  if not frame or not frame.statusBar then return end
  h = tonumber(h) or 0
  optionalRows.statusBar = h > 0
  if h <= 0 then
    frame.statusBar:SetHeight(TOPBOX_EMPTY)
    frame.statusBar:Hide()
  else
    frame.statusBar:SetHeight(h)
    frame.statusBar:SetShown(not compact())
  end
end

local function ensure()
  return Window.frame or Window.create(Window.db or ns.db)
end

-- Combat auto hide: remembers that the window was hidden by combat, so only
-- that case is shown again afterwards. The saved hidden flag is not touched.
function Window.combatHide()
  Window.inCombat = true -- automatic shows wait for combatShow
  local frame = Window.frame
  if not frame or not frame:IsShown() then return end
  Window.hiddenByCombat = true
  frame:Hide()
end

function Window.combatShow()
  Window.inCombat = false
  local frame = Window.frame
  if not Window.hiddenByCombat then return end
  Window.hiddenByCombat = false
  if frame then frame:Show() end
end

function Window.show()
  local frame = ensure()
  if not frame then return end
  Window.hiddenByCombat = false
  Window.shownBy, Window.hiddenBy = nil, nil
  frame:Show()
  save()
end

function Window.hide()
  local frame = ensure()
  if not frame then return end
  Window.hiddenByCombat = false
  Window.shownBy, Window.hiddenBy = nil, nil
  frame:Hide()
  save()
end

-- Automatic show / hide (options Open on first loot, Open in instances, Hide
-- in cities): `reason` is remembered so Window.autoUndo only reverses its own
-- action; showing or hiding by hand clears both marks. While either mark is
-- set the saved hidden flag keeps the player's own choice. In combat (Hide in
-- combat) a show waits for the combat's end, and a hide also cancels the
-- show after combat.
local function autoShown(frame, shown)
  if not shown then
    Window.hiddenByCombat = false
    if frame:IsShown() then frame:Hide() end
  elseif Window.inCombat then
    Window.hiddenByCombat = true -- combatShow shows it
  else
    Window.hiddenByCombat = false
    if not frame:IsShown() then frame:Show() end
  end
end

function Window.autoShow(reason)
  local frame = ensure()
  if not frame or frame:IsShown() or Window.hiddenByCombat then return end
  Window.shownBy = reason
  autoShown(frame, true)
end

function Window.autoHide(reason)
  local frame = Window.frame
  if not frame or not (frame:IsShown() or Window.hiddenByCombat) then return end
  Window.hiddenBy = reason
  autoShown(frame, false)
end

function Window.autoUndo(reason)
  local frame = Window.frame
  if not frame then return end
  if Window.shownBy == reason then
    Window.shownBy = nil
    autoShown(frame, false)
  elseif Window.hiddenBy == reason then
    Window.hiddenBy = nil
    autoShown(frame, true)
  end
end

function Window.toggle()
  local frame = ensure()
  if not frame then return end
  if frame:IsShown() then Window.hide() else Window.show() end
end

function Window.isShown()
  return Window.frame ~= nil and Window.frame:IsShown() or false
end
