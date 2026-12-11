local ADDON, ns = ...

local L = ns.L

ns.UI = ns.UI or {}

-- Options panel: a small window next to the ledger that shows every option
-- registered with Options.define (Options.lua). Client-only widgets; every WoW
-- global is touched inside functions only.
--
-- Expandability: the panel never names an option. It lists the sections of
-- Options.sections() (the option pages) down the left side (Panel.nav); a
-- page is its sections (a heading and one row per option, laid out in two
-- columns by Options.pageLayout) and asks WIDGETS[spec.type] for a widget per
-- option. A new option is one Options.define call; a new kind of control is
-- one entry in WIDGETS (plus its height in Options.HEIGHTS).
local Panel = {}
ns.UI.OptionsPanel = Panel

local TITLE = L["Options"]
local L_DELETE = L["Delete"]
local COLUMNS = 2

local function theme() return ns.Theme end
local function sizes() return ns.Theme.options end

local function get(spec) return ns.Options.get(ns.db, spec.key) end
-- A choice in the panel: Options.pick (runs the option's `picked` hook too).
local function set(spec, value) return ns.Options.pick(ns.db, spec.key, value) end

local function label(parent, font, color)
  return ns.UI.Widgets.text(parent, font, color)
end

-- One radio entry per choice of a dropdown option.
local function openChoiceMenu(anchor, spec, onPick)
  local entries = {}
  for _, choice in ipairs(ns.Options.choices(spec)) do
    entries[#entries + 1] = {
      text = choice.label,
      isChecked = function() return get(spec) == choice.value end,
      onClick = function() onPick(choice.value) end,
    }
  end
  ns.UI.Widgets.openMenu(anchor, entries, "radio")
end

-- ---------------------------------------------------------------------------
-- Widget factories: (block, spec) -> { refresh = function() end, controls = { frame, ... } }
-- A block is one row of a section: the label at its left, the control
-- right-aligned (an action button spans the row). `controls` are the frames
-- that take the mouse; hovering them (or the block) shows the option's
-- tooltip (Options.tooltip).

Panel.WIDGETS = {}

-- The label at the left end of a row, cut off before `control` (the control's
-- left edge, `labelGap` px away) when it is too long.
local function rowLabel(block, text, control)
  local T = theme()
  local title = label(block, T.fonts.small, T.colors.ink)
  title:SetPoint("LEFT", block, "LEFT", 0, 0)
  if control then title:SetPoint("RIGHT", control, "LEFT", -sizes().labelGap, 0) end
  title:SetText(text)
  return title
end

function Panel.WIDGETS.slider(block, spec)
  local T, O = theme(), sizes()
  local W = ns.UI.Widgets
  -- The value right of the track, as wide as its longest text (the first or
  -- the last value) needs.
  local value = label(block, T.fonts.small, T.colors.ink)
  value:SetJustifyH("RIGHT")
  value:SetPoint("RIGHT", block, "RIGHT", 0, 0)
  local valueWidth = O.sliderValueMin
  for _, v in ipairs({ spec.min, spec.max }) do
    value:SetText(ns.Options.valueText(spec, v))
    valueWidth = math.max(valueWidth, math.ceil(W.textWidth(value)))
  end
  value:SetWidth(valueWidth)

  local slider = CreateFrame("Slider", nil, block, "OptionsSliderTemplate")
  slider:SetPoint("RIGHT", value, "LEFT", -6, 0)
  slider:SetWidth(math.max(O.sliderTrackMin, O.slider - valueWidth - 6))
  slider:SetMinMaxValues(spec.min, spec.max)
  slider:SetValueStep(spec.step or 0.05)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  -- The value is shown by the text next to the track; hide the template's own texts.
  for _, part in ipairs({ "Text", "Low", "High" }) do
    if type(slider[part]) == "table" and slider[part].SetText then slider[part]:SetText("") end
  end
  rowLabel(block, spec.label, slider)

  local syncing = false
  local function show(v)
    value:SetText(ns.Options.valueText(spec, v))
  end
  slider:SetScript("OnValueChanged", function(_, v)
    if syncing then return end
    show(set(spec, v))
  end)

  return {
    refresh = function()
      local v = get(spec)
      syncing = true
      slider:SetValue(v)
      syncing = false
      show(v)
    end,
    controls = { slider },
  }
end

-- An input box in the window's own look (Widgets.input, like the search box),
-- not the game's InputBoxTemplate.
local function inputBox(block, width)
  local T = theme()
  local box = ns.UI.Widgets.input(block, width)
  box:SetHeight(sizes().boxHeight)
  box:SetAutoFocus(false)
  box:SetFontObject(T.fonts.small)
  box:SetTextInsets(4, 4, 0, 0)
  box:SetPoint("RIGHT", block, "RIGHT", 0, 0)
  return box
end

function Panel.WIDGETS.number(block, spec)
  local box = inputBox(block, sizes().numberBox)
  box:SetMaxLetters(10)
  rowLabel(block, spec.label, box)

  -- Unlimited shows as an empty box, 0 as the option's zeroText ("Off").
  local function show(value)
    if value < 0 then
      box:SetText("")
    elseif value == 0 and spec.zeroText then
      box:SetText(spec.zeroText)
    else
      box:SetText(tostring(value))
    end
  end
  -- Typing into "Off" starts from the number it stands for.
  box:SetScript("OnEditFocusGained", function(self)
    if spec.zeroText and self:GetText() == spec.zeroText then
      self:SetText("0")
      self:HighlightText()
    end
  end)
  -- A value the option wants confirmed (History kept: deletes sessions) waits
  -- for the popup; the box shows the stored value until then.
  local function commit()
    local parsed = ns.Options.parseNumber(box:GetText())
    if not parsed or ns.Options.normalize(spec, parsed) == get(spec) then
      show(get(spec))
      return
    end
    local question = spec.confirm and spec.confirm(ns.Options.normalize(spec, parsed))
    if question then
      show(get(spec))
      ns.UI.Widgets.confirm(question, L_DELETE, function() show(set(spec, parsed)) end)
      return
    end
    show(set(spec, parsed))
  end
  box:SetScript("OnEnterPressed", function(self)
    commit()
    self:ClearFocus()
  end)
  box:SetScript("OnEscapePressed", function(self)
    show(get(spec))
    self:ClearFocus()
  end)
  box:SetScript("OnEditFocusLost", function() commit() end)

  return {
    refresh = function() show(get(spec)) end,
    controls = { box },
  }
end

-- Section heading: the name in capitals over a thin line (Panel.populate).
function Panel.heading(parent, text, width)
  local T = theme()
  local head = CreateFrame("Frame", nil, parent)
  head:SetSize(width, ns.Options.HEIGHTS.header)
  local title = label(head, T.fonts.small, T.colors.gold)
  title:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
  title:SetPoint("RIGHT", head, "RIGHT", 0, 0)
  title:SetText(ns.Util.upper(text))
  local line = ns.UI.Widgets.line(head, T.colors.divider, "ARTWORK")
  line:SetHeight(1)
  line:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
  line:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
  head.title, head.line = title, line
  return head
end

function Panel.WIDGETS.text(block, spec)
  local box = inputBox(block, sizes().control)
  box:SetMaxLetters(200)
  rowLabel(block, spec.label, box)

  local function show(value) box:SetText(tostring(value)) end
  local function commit() show(set(spec, box:GetText())) end
  box:SetScript("OnEnterPressed", function(self)
    commit()
    self:ClearFocus()
  end)
  box:SetScript("OnEscapePressed", function(self)
    show(get(spec))
    self:ClearFocus()
  end)
  box:SetScript("OnEditFocusLost", function() commit() end)

  return {
    refresh = function() show(get(spec)) end,
    controls = { box },
  }
end

-- An action: a button as wide as the row (a warning one in red).
function Panel.WIDGETS.button(block, spec)
  local button = ns.UI.Widgets.button(block, spec.label, sizes().columnWidth, { warn = spec.warn })
  button:SetPoint("LEFT", block, "LEFT", 0, 0)
  button:SetPoint("RIGHT", block, "RIGHT", 0, 0)
  button:SetScript("OnClick", function(self)
    if spec.action then spec.action(self) end
  end)
  return { refresh = function() end, controls = { button } }
end

-- On / off: a switch (Widgets.switch); the label is part of it, so a click on
-- the label flips it too.
function Panel.WIDGETS.checkbox(block, spec)
  local sw = ns.UI.Widgets.switch(block, spec.label, sizes().columnWidth)
  sw:SetPoint("LEFT", block, "LEFT", 0, 0)
  sw:SetPoint("RIGHT", block, "RIGHT", 0, 0)
  sw.onToggle = function(on) set(spec, on and true or false) end
  return {
    refresh = function() sw:SetChecked(get(spec) == true) end,
    controls = { sw },
  }
end

function Panel.WIDGETS.dropdown(block, spec)
  local button = ns.UI.Widgets.button(block, nil, sizes().control, { field = true, chevron = true })
  button:SetPoint("RIGHT", block, "RIGHT", 0, 0)
  rowLabel(block, spec.label, button)

  local function show(value)
    button:SetText(ns.Options.buttonText(spec, value))
  end
  button:SetScript("OnClick", function(self)
    openChoiceMenu(self, spec, function(value) show(set(spec, value)) end)
  end)

  return {
    refresh = function() show(get(spec)) end,
    controls = { button },
  }
end

-- Pure. A color option's label with its hex code after it, in the hint color.
function Panel.colorLabel(text, hex)
  if type(hex) ~= "string" or hex == "" then return text end
  return text .. "  " .. ns.Money.colorCode(ns.Theme.colors.hint) .. "#" .. hex .. "|r"
end

-- Color: the label and a swatch at the right. Click opens the game's color
-- picker (the color changes live while you drag, Cancel restores it);
-- right-click sets the default.
function Panel.WIDGETS.color(block, spec)
  local T = theme()
  local W = ns.UI.Widgets
  -- A wide chip with a light frame: a dark color on the dark panel still
  -- reads as a color, not as an empty checkbox.
  local swatch = CreateFrame("Button", nil, block, "BackdropTemplate")
  swatch:SetSize(2 * sizes().swatch, sizes().swatch)
  swatch:SetPoint("RIGHT", block, "RIGHT", 0, 0)
  if swatch.SetBackdrop then swatch:SetBackdrop({ edgeFile = T.textures.buttonEdge, edgeSize = 1 }) end
  local fill = swatch:CreateTexture(nil, "ARTWORK")
  fill:SetTexture(T.textures.rowHighlight)
  fill:SetPoint("TOPLEFT", swatch, "TOPLEFT", 1, -1)
  fill:SetPoint("BOTTOMRIGHT", swatch, "BOTTOMRIGHT", -1, 1)
  local text = rowLabel(block, spec.label, swatch)

  -- The hex code after the label, quiet: a dark color on the dark panel still
  -- reads as a color, not as an empty checkbox.
  local function show(value)
    -- The frame follows the Text color (set again on every refresh).
    local e = T.colors.ink
    if swatch.SetBackdropBorderColor then swatch:SetBackdropBorderColor(e[1], e[2], e[3], 0.8) end
    local r, g, b = T.hexToRGB(value)
    if r then fill:SetVertexColor(r, g, b, 1) end
    text:SetText(Panel.colorLabel(spec.label, value))
  end
  if swatch.RegisterForClicks then swatch:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  swatch:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      show(set(spec, ns.Options.defaultFor(spec.key)))
      return
    end
    W.pickColor(get(spec), function(hex) show(set(spec, hex)) end)
  end)
  return {
    refresh = function() show(get(spec)) end,
    controls = { swatch },
  }
end

-- ---------------------------------------------------------------------------
-- Panel

-- Hover on an option's block and its controls shows the option's tooltip.
-- Bronze buttons (Widgets.button) and switches take their hover hooks as
-- fields; other controls keep their template's scripts and get ours hooked
-- after them.
local function wireTooltip(widget, block, spec)
  local W = ns.UI.Widgets
  local function show(owner) W.showTextTooltip(owner, ns.Options.tooltip(spec), "ANCHOR_RIGHT") end
  block:EnableMouse(true)
  block:SetScript("OnEnter", show)
  block:SetScript("OnLeave", W.hideTooltip)
  for _, c in ipairs(widget.controls or {}) do
    if c.kind == "bronze" or c.kind == "switch" then
      c.onEnter, c.onLeave = show, W.hideTooltip
    elseif c.HookScript then
      c:HookScript("OnEnter", show)
      c:HookScript("OnLeave", W.hideTooltip)
    end
  end
end

-- Builds the headings and one widget per option into `parent`, `pad` from the
-- left and `top` from the top: the sections `groups` of a page (Options.sections)
-- where `layout` (Options.pageLayout) puts them. Returns { [key] = widget }.
function Panel.populate(parent, pad, top, groups, layout, columnWidth)
  local widgets = {}
  for gi, group in ipairs(groups) do
    local place = layout.groups[gi]
    local x = pad + (place.col - 1) * (columnWidth + sizes().columnGap)
    if group.label then
      local head = Panel.heading(parent, group.label, columnWidth)
      head:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(top + place.top))
    end
    for _, spec in ipairs(group.specs) do
      local factory = Panel.WIDGETS[spec.type]
      if factory then
        local block = CreateFrame("Frame", nil, parent)
        block:SetSize(columnWidth, ns.Options.HEIGHTS[spec.type])
        block:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(top + layout.tops[spec.key]))
        local widget = factory(block, spec)
        widget.block = block
        -- Dimmed (still usable) while the option does nothing (Options.inactive).
        local refresh = widget.refresh
        widget.refresh = function()
          refresh()
          block:SetAlpha(ns.Options.inactive(spec) and sizes().inactiveAlpha or 1)
        end
        wireTooltip(widget, block, spec)
        widgets[spec.key] = widget
      end
    end
  end
  return widgets
end

-- Pure. Height of the options area for one page: its sections laid out in
-- `columns`, at least as tall as the category list of `count` entries. The
-- panel takes the shown page's height (a short one leaves no empty space
-- under it); a tall one makes the panel taller, there is no scrolling.
function Panel.tabbedHeight(section, columns, count)
  local O = sizes()
  local listHeight = (count or 0) * (O.navItemHeight + O.navItemGap)
  return math.max(listHeight, ns.Options.pageLayout(section.groups, columns).height)
end

-- The selected section, shared by the panel and the options page and kept for
-- the session. A section id; an unknown one falls back to the first section.
Panel.tab = nil

-- Pure. Colors of a category in the list: { fill (color), fillAlpha, bar
-- (the accent bar on its left, color or false), text }. The chosen one is
-- filled and has the bar, hovering half fills the others. The same for every
-- skin; the colors follow the color options.
function Panel.navLook(selected, hovered)
  local c = theme().colors
  if selected then
    return { fill = c.buttonFill, fillAlpha = 1, bar = c.tabBorderSelected, text = c.tabTextSelected }
  end
  return { fill = c.buttonFill, fillAlpha = hovered and 0.5 or 0, bar = false,
    text = hovered and c.tabTextSelected or c.tabText }
end

-- Pure. Width of the category list: Theme.options.navWidth, wider when a
-- label (`textWidths`, px) needs more with its padding and the bar.
function Panel.navWidth(textWidths)
  local O = sizes()
  local w = O.navWidth
  for _, tw in ipairs(type(textWidths) == "table" and textWidths or {}) do
    if type(tw) == "number" and tw == tw then w = math.max(w, math.ceil(tw + 2 * O.navTextPad + O.navBar)) end
  end
  return w
end

-- The category list in `parent`: one button per item ({ key, label }) from
-- the top down, `width` wide. Returns { buttons = { [key] = button },
-- selected, SetSelected = function(self, key) }; a click calls onSelect(key).
function Panel.nav(parent, items, width, onSelect)
  local T, O = theme(), sizes()
  local W = ns.UI.Widgets
  local nav = { buttons = {}, selected = false }
  local function paintItem(b)
    local look = Panel.navLook(nav.selected == b.key, b.hovered)
    W.setLineColor(b.fill, look.fill, look.fillAlpha)
    if look.bar then W.setLineColor(b.bar, look.bar) end
    b.bar:SetShown(look.bar and true or false)
    W.setTextColor(b.text, look.text)
  end
  for i, item in ipairs(items) do
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, O.navItemHeight)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(i - 1) * (O.navItemHeight + O.navItemGap))
    b.key, b.hovered = item.key, false
    b.fill = W.line(b, T.colors.buttonFill, "BACKGROUND", 0)
    b.fill:SetAllPoints(b)
    b.bar = W.line(b, T.colors.tabBorderSelected, "ARTWORK")
    b.bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
    b.bar:SetWidth(O.navBar)
    b.text = W.text(b, T.fonts.tab, T.colors.tabText)
    b.text:SetPoint("LEFT", b, "LEFT", O.navBar + O.navTextPad, 0)
    b.text:SetPoint("RIGHT", b, "RIGHT", -O.navTextPad, 0)
    b.text:SetText(item.label)
    b:SetScript("OnEnter", function() b.hovered = true; paintItem(b) end)
    b:SetScript("OnLeave", function() b.hovered = false; paintItem(b) end)
    b:SetScript("OnClick", function() onSelect(item.key) end)
    nav.buttons[item.key] = b
    paintItem(b)
  end
  function nav:SetSelected(key)
    self.selected = key
    for _, b in pairs(self.buttons) do paintItem(b) end
  end
  return nav
end

-- One page per section (Options.sections) in `parent`, `pad` from the left
-- and `top` from the top: the category list on the left, a divider, and right
-- of it the selected section's options in COLUMNS columns; only that page is
-- shown. Returns { widgets = { [key] = widget }, select = function(id), nav,
-- pages, width (of the whole area), height (the shown section's), heights =
-- { [id] = height }, onResize = function(height) or nil }.
function Panel.buildTabbed(parent, pad, top)
  local T, O = theme(), sizes()
  local W = ns.UI.Widgets
  local sections = ns.Options.sections()
  local tabbed = { widgets = {}, pages = {}, heights = {}, height = 0 }

  -- The list is as wide as its longest label needs (German).
  local items, widths = {}, {}
  local probe = W.text(parent, T.fonts.tab, T.colors.tabText)
  for i, section in ipairs(sections) do
    items[i] = { key = section.id, label = section.label }
    probe:SetText(section.label)
    widths[i] = W.textWidth(probe)
  end
  probe:SetText("")
  probe:Hide()
  local navWidth = Panel.navWidth(widths)
  local left = navWidth + O.navGap
  tabbed.width = left + COLUMNS * O.columnWidth + (COLUMNS - 1) * O.columnGap

  local list = CreateFrame("Frame", nil, parent)
  list:SetPoint("TOPLEFT", parent, "TOPLEFT", pad, -top)
  list:SetSize(navWidth, 1)
  local divider = W.line(parent, T.colors.divider)
  divider:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + navWidth + math.floor(O.navGap / 2), -top)
  divider:SetWidth(1)
  tabbed.divider = divider

  for _, section in ipairs(sections) do
    local height = Panel.tabbedHeight(section, COLUMNS, #sections)
    tabbed.heights[section.id] = height
    local page = CreateFrame("Frame", nil, parent)
    page:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + left, -top)
    page:SetSize(tabbed.width - left, height)
    page:Hide()
    local layout = ns.Options.pageLayout(section.groups, COLUMNS)
    for key, w in pairs(Panel.populate(page, 0, 0, section.groups, layout, O.columnWidth)) do
      tabbed.widgets[key] = w
    end
    tabbed.pages[section.id] = page
  end

  local nav
  function tabbed.select(id)
    if not tabbed.pages[id] then id = sections[1] and sections[1].id end
    if not id then return end
    Panel.tab = id
    for key, page in pairs(tabbed.pages) do page:SetShown(key == id) end
    if nav then nav:SetSelected(id) end
    tabbed.height = tabbed.heights[id]
    divider:SetHeight(tabbed.height)
    if tabbed.onResize then tabbed.onResize(tabbed.height) end
  end
  nav = Panel.nav(list, items, navWidth, tabbed.select)
  tabbed.nav = nav
  -- Moves the list, the divider and the pages to `newTop` below the
  -- parent's top (the Blizzard frame's title bar and badge need room).
  tabbed.top = top
  function tabbed.setTop(newTop)
    tabbed.top = newTop
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", parent, "TOPLEFT", pad, -newTop)
    divider:ClearAllPoints()
    divider:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + navWidth + math.floor(O.navGap / 2), -newTop)
    for _, page in pairs(tabbed.pages) do
      page:ClearAllPoints()
      page:SetPoint("TOPLEFT", parent, "TOPLEFT", pad + left, -newTop)
    end
    if tabbed.onResize then tabbed.onResize(tabbed.height) end
  end
  tabbed.select(Panel.tab)
  return tabbed
end

local function build()
  local T = theme()
  local O = sizes()
  local pad = T.sizes.padding + 4

  local frame = CreateFrame("Frame", "AnotherLedgerOptions", UIParent, "BackdropTemplate")
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  -- Dragging the panel moves it; the place is kept (Panel.savePosition) and
  -- used from then on instead of the spot next to the ledger window.
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if self.SetUserPlaced then self:SetUserPlaced(false) end
    Panel.savePosition(self)
  end)
  local tabbed = Panel.buildTabbed(frame, pad, pad + O.titleHeight)
  frame.tabbed = tabbed
  frame:SetWidth(2 * pad + tabbed.width)
  -- The shown section sets the height; the top edge stays where it is, so
  -- the category list never moves under the mouse.
  function tabbed.onResize(height)
    -- Any anchor but the top one (the default CENTER, or where a drag left
    -- it) becomes TOP at the current spot first.
    local point = frame:GetPoint(1)
    if point and point ~= "TOP" and point ~= "TOPLEFT" and point ~= "TOPRIGHT" then
      local fx, ftop = frame:GetCenter(), frame:GetTop()
      local ux, utop = UIParent:GetCenter(), UIParent:GetTop()
      if fx and ftop and ux and utop then
        frame:ClearAllPoints()
        frame:SetPoint("TOP", UIParent, "TOP", fx - ux, ftop - utop)
      end
    end
    frame:SetHeight(pad + tabbed.top + height)
  end
  tabbed.onResize(tabbed.height)
  -- Same background as the ledger window: its opacity and brightness too.
  ns.UI.Widgets.applyBackdrop(frame)
  if ns.UI.Window and ns.UI.Window.paintLook then ns.UI.Window.paintLook(frame) end

  local title = label(frame, T.fonts.title, T.colors.gold)
  title:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -pad)
  title:SetText(TITLE)

  local close = ns.UI.Widgets.iconButton(frame, "close", T.widths.header.hide, function() frame:Hide() end)

  -- Blizzard frame: the title in the frame's title bar, the close button in
  -- its corner, and the options below the round badge. Other borders: the
  -- title and close button inside the padding.
  local function applyChrome()
    local S = theme().sizes
    local art = ns.UI.Widgets.frameArt(frame)
    title:ClearAllPoints()
    close:ClearAllPoints()
    if art then
      title:SetPoint("TOP", frame, "TOP", 0, S.blizzardTitleY)
      close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", S.blizzardBarButtonX, S.blizzardBarButtonY)
      tabbed.setTop(S.blizzardPortrait - S.blizzardPortraitY + S.padding)
    else
      title:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -pad)
      close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -pad, -pad + 2)
      tabbed.setTop(pad + O.titleHeight)
    end
  end
  applyChrome()
  ns.UI.Widgets.onSkin(applyChrome)

  frame.widgets = tabbed.widgets

  function frame:RefreshAll()
    for _, w in pairs(self.widgets) do w.refresh() end
  end
  -- Opens on the tab last used (here or on the options page).
  frame:SetScript("OnShow", function(self)
    self.tabbed.select(Panel.tab)
    self:RefreshAll()
  end)

  -- Esc closes the panel.
  if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "AnotherLedgerOptions") end
  frame:Hide()
  return frame
end

-- Shows the stored values again in the panel and the options page (after a
-- slash command changed a setting).
function Panel.refreshAll()
  for _, f in ipairs({ Panel.frame or false, Panel.page or false }) do
    if f and f.RefreshAll and f:IsShown() then f:RefreshAll() end
  end
end

-- Remembers where the panel was dragged to (db.optionsWindow: its top edge's
-- middle as an offset from the screen's top middle; the height changes with
-- the tab, the top stays).
function Panel.savePosition(frame)
  if not ns.db then return end
  local fx, ftop = frame:GetCenter(), frame:GetTop()
  local ux, utop = UIParent:GetCenter(), UIParent:GetTop()
  if not (fx and ftop and ux and utop) then return end
  ns.db.optionsWindow = { x = fx - ux, top = ftop - utop }
end

-- Pure. Where the panel opens once it was dragged, else nil (next to the
-- ledger window): { x, top } (TOP offset), or { x, y } (CENTER offset, saved
-- by versions before the height followed the tab).
function Panel.savedPosition(db)
  local p = type(db) == "table" and db.optionsWindow
  if type(p) ~= "table" or not ns.Util.isNumber(p.x) then return nil end
  if ns.Util.isNumber(p.top) or ns.Util.isNumber(p.y) then return p end
  return nil
end

-- Opens the panel where it was dragged to (else next to the ledger window),
-- or closes it.
function Panel.toggle()
  if not ns.db then return end
  if not Panel.frame then Panel.frame = build() end
  local frame = Panel.frame
  if frame:IsShown() then
    frame:Hide()
    return
  end
  local saved = Panel.savedPosition(ns.db)
  local anchor = ns.UI.Window and ns.UI.Window.frame
  frame:ClearAllPoints()
  if saved and saved.top then
    frame:SetPoint("TOP", UIParent, "TOP", saved.x, saved.top)
  elseif saved then
    frame:SetPoint("CENTER", UIParent, "CENTER", saved.x, saved.y)
  elseif anchor then
    frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, 0)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
  frame:Show()
end

-- ---------------------------------------------------------------------------
-- Page in the game's own options window (Esc > Options > AddOns > AnotherLedger):
-- the same widgets as the floating panel, so both always show the same values.

local PAGE_NAME = "AnotherLedger"

local function buildPage()
  local T = theme()
  local pad = 16

  local page = CreateFrame("Frame", "AnotherLedgerOptionsPage")
  page.name = PAGE_NAME
  local title = label(page, T.fonts.title, T.colors.gold)
  title:SetPoint("TOPLEFT", page, "TOPLEFT", pad, -pad)
  title:SetText(PAGE_NAME)

  -- The category list and the two columns (the canvas may be wider).
  local tabbed = Panel.buildTabbed(page, pad, pad + sizes().titleHeight)
  page.tabbed = tabbed
  page.widgets = tabbed.widgets
  function page:RefreshAll()
    for _, w in pairs(self.widgets) do w.refresh() end
  end
  page:SetScript("OnShow", function(self)
    self.tabbed.select(Panel.tab)
    self:RefreshAll()
  end)
  -- Callbacks of the legacy interface options window; values save as they change.
  page.refresh = function(self) self:RefreshAll() end
  page.okay = function() end
  page.cancel = function() end
  page.default = function() end
  return page
end

-- Registers the page once. Safe when neither options API exists.
function Panel.registerPage()
  if Panel.page or not ns.db then return Panel.page end
  local page = buildPage()
  if type(Settings) == "table" and Settings.RegisterCanvasLayoutCategory then
    local category = Settings.RegisterCanvasLayoutCategory(page, PAGE_NAME)
    Settings.RegisterAddOnCategory(category)
    Panel.category = category
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(page)
  end
  Panel.page = page
  return page
end
