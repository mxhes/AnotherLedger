local ADDON, ns = ...

local L = ns.L

-- Options registry. Every option is one table passed to Options.define; the
-- options panel (UI/OptionsPanel.lua) builds its widgets from the list, so a
-- new option never touches the panel:
--
--   Options.define({
--     key     = "alpha",              -- db.settings[key] (default in DB.defaults.settings)
--     type    = "slider",             -- slider | dropdown | checkbox | number | text | color | button (see OptionsPanel.WIDGETS)
--     category = "window",            -- page of the panel (Options.CATEGORIES)
--     section = "screen",             -- section on that page (its `sections`; one heading each)
--     label   = "Opacity",            -- short; the heading above it already says where it belongs
--     title   = "Pause when AFK",     -- the full name as the tooltip title (optional, else the label)
--     tooltip = "Fades the window...", -- shown on hover with the default (Options.tooltip)
--     zeroText = "Off",               -- number: text of 0 (optional; such an
--                                     -- option has no "unlimited": an empty
--                                     -- box or a negative value is 0, Off)
--     warn = true,                    -- button: the red warning look (a destructive action)
--     apart = true,                   -- button: a little more space above it
--     tooltipExtra = function() -> text or nil, -- a live line for the tooltip (optional)
--     min = 0.1, max = 1, step = 0.05, -- slider
--     choices = { { value = "a", label = L["A"] }, ... }, -- dropdown (or a function returning that list)
--     (labels go through ns.L, Locale.lua: L["Opacity"])
--     (number: whole number >= 0, or -1 = unlimited; typed into a text box)
--     (text: any non-empty text; button: has no value, `action` runs on click)
--     (color: "rrggbb"; `colors` = the Theme.colors keys it sets)
--     format  = function(v) ... end,  -- optional display text of the value
--     apply   = function(value) ... end, -- optional: make the value take effect
--     confirm = function(value) ... end, -- optional: a question (text) the panel
--                                        -- asks before storing value, or nil
--   })
--
-- Values are validated by type (clamped, snapped, checked against the choices)
-- and fall back to the default; pure, no WoW globals.
local Options = {
  specs = {},
  byKey = {},
}

local num = ns.Util.isNumber

-- Vertical size (px) of one option row in the panel, by type (the controls in
-- it: Theme.options); `header` is a section heading.
Options.HEIGHTS = { slider = 24, dropdown = 24, checkbox = 24, number = 24, text = 24, color = 24, button = 24, header = 20 }
Options.GAP = 4

function Options.define(spec)
  assert(type(spec) == "table" and type(spec.key) == "string", "option needs a key")
  assert(Options.HEIGHTS[spec.type], "unknown option type: " .. tostring(spec.type))
  if Options.byKey[spec.key] then
    for i, s in ipairs(Options.specs) do
      if s.key == spec.key then Options.specs[i] = spec end
    end
  else
    Options.specs[#Options.specs + 1] = spec
  end
  Options.byKey[spec.key] = spec
  return spec
end

function Options.list()
  return Options.specs
end

-- The pages of the panel, in order, and the sections (one heading each) of
-- every page. An option names its page with `category` and its section with
-- `section`; one without a known category lands on a last "Other" page, one
-- without a known section in a last unnamed-by-id "Other" section of its page.
Options.CATEGORIES = {
  { id = "window", label = L["Window"], sections = {
    { id = "screen", label = L["On screen"] },
    { id = "show", label = L["When to show"] },
    { id = "compact", label = L["Compact window"] },
    { id = "minimap", label = L["Minimap"] },
  } },
  { id = "session", label = L["Sessions"], sections = {
    { id = "pauses", label = L["Clock pauses"] },
    { id = "new", label = L["New session"] },
    { id = "goals", label = L["Goals and alerts"] },
    { id = "ending", label = L["When a session ends"] },
  } },
  { id = "gold", label = L["Gold & value"], sections = {
    { id = "counts", label = L["What counts"] },
    { id = "value", label = L["Item value"] },
  } },
  { id = "sources", label = L["Price sources"], sections = {
    { id = "sources", label = L["Sources"] },
    { id = "fresh", label = L["Freshness"] },
    { id = "tsm", label = L["TSM sale info"] },
  } },
  { id = "list", label = L["Loot list"], sections = {
    { id = "rows", label = L["Rows"] },
    { id = "money", label = L["Money"] },
    { id = "tooltips", label = L["Item tooltips"] },
    { id = "items", label = L["Item lists"] },
  } },
  { id = "history", label = L["History"], sections = {
    { id = "daily", label = L["Daily farm"] },
    { id = "zones", label = L["Zones"] },
    { id = "keep", label = L["Keep"] },
    { id = "export", label = L["Export"] },
    { id = "delete", label = L["Delete"] },
  } },
  { id = "look", label = L["Appearance"], sections = {
    { id = "skin", label = L["Skin"] },
    { id = "fonts", label = L["Fonts"] },
    { id = "colors", label = L["Colors"] },
  } },
  { id = "profiles", label = L["Profiles"], sections = {
    { id = "active", label = L["Active profile"] },
    { id = "create", label = L["Create"] },
    { id = "share", label = L["Share"] },
    { id = "manage", label = L["Manage"] },
  } },
}

-- The order of the options inside their section. An option not listed (a new
-- one, the skin parts and colors) follows the listed ones in the order it was
-- defined.
Options.ORDER = {
  "alpha", "brightness", "windowScale", "lockWindow", "snapToGrid",
  "showOnLoot", "showInInstance", "startHidden", "hideInCities", "combatHide",
  "compactDrops", "compactIcons", "minimapButton", "minimapReset",
  "afkPause", "cityPause", "travelPause",
  "instanceSession", "zoneSession", "zoneSessionMinutes", "minSessionMinutes", "keepSession",
  "goalGold", "goalMinutes", "alertGold", "alertSound", "sessionChat", "resetNote",
  "rawGold", "countQuestGold", "countCrafted", "ahCut", "ahMinGain", "destroyMode",
  "priceSource", "tsmSource", "scanPrice", "scanReminder", "refreshSeconds", "staleHours",
  "showMarket", "saleRateGood", "saleRateOk", "soldHigh", "soldMedium",
  "showIcons", "unitPrice", "hideVendorTag", "hideWorthless", "showCurrencies", "showTopFinds", "followLoot", "defaultSort",
  "goldDisplay", "coinIcons", "itemTooltipDrops", "itemTooltipTrend", "ignoredItems", "keptItems", "watchedItems",
  "dailyFarm", "dailyFarmMinutes", "dailyFarmLevel", "accountZones", "historyLimit", "tradeLogDays", "mobDataDays",
  "exportHistory", "clearHistory",
  "skin", "skinBorder", "skinButtons", "skinLines", "skinTabs", "skinListBox",
  "fontFace", "fontOutline", "fontShadow", "fontSizeRows", "fontSizeTotals", "fontSizeTitles",
  "colorPreset",
  "profile", "profileNew", "profileCopy", "profileExport", "profileImport", "profileRename", "profileReset", "profileDelete",
}

-- The pages in panel order, each { id, label, specs = { spec, ... } (every
-- option of the page in order), groups = { { id, label, specs }, ... } } (the
-- sections; one heading each, `label` is nil on the "Other" page): one tab of
-- the options panel each. Empty pages and sections are left out; options
-- without a known category form a last "Other" page.
function Options.sections()
  local rank = {}
  for i, key in ipairs(Options.ORDER) do rank[key] = i end
  local order = {}
  for i, spec in ipairs(Options.specs) do order[i] = { spec = spec, rank = rank[spec.key] or (1000 + i) } end
  table.sort(order, function(a, b) return a.rank < b.rank end)

  local pages, byId = {}, {}
  for _, c in ipairs(Options.CATEGORIES) do
    local page = { id = c.id, label = c.label, specs = {}, groups = {}, byGroup = {} }
    for _, s in ipairs(c.sections) do
      local group = { id = s.id, label = s.label, specs = {} }
      page.groups[#page.groups + 1] = group
      page.byGroup[s.id] = group
    end
    pages[#pages + 1], byId[c.id] = page, page
  end
  local other = { id = "other", label = L["Other"], specs = {}, groups = { { id = "other", label = false, specs = {} } } }
  for _, o in ipairs(order) do
    local spec = o.spec
    local page = byId[spec.category]
    if page then
      local sid = page.byGroup[spec.section] and spec.section or "other"
      local group = page.byGroup[sid]
      if not group then
        group = { id = "other", label = L["Other"], specs = {} }
        page.groups[#page.groups + 1], page.byGroup.other = group, group
      end
      group.specs[#group.specs + 1] = spec
    else
      local list = other.groups[1].specs
      list[#list + 1] = spec
    end
  end
  pages[#pages + 1] = other

  local out = {}
  for _, page in ipairs(pages) do
    local groups = {}
    for _, group in ipairs(page.groups) do
      if #group.specs > 0 then
        groups[#groups + 1] = group
        for _, spec in ipairs(group.specs) do page.specs[#page.specs + 1] = spec end
      end
    end
    if #groups > 0 then
      out[#out + 1] = { id = page.id, label = page.label, specs = page.specs, groups = groups }
    end
  end
  return out
end

function Options.spec(key)
  return Options.byKey[key]
end

-- The value of a "Custom..." dropdown entry; never stored.
Options.CUSTOM = "\1custom"
-- The longest TSM custom price string the prompt takes.
Options.TSM_PRICE_MAX = 255

-- The choices of a dropdown option; a function is asked each time, so a list
-- that grows later (price sources) is always current.
function Options.choices(spec)
  local choices = spec.choices
  if type(choices) == "function" then choices = choices() end
  return type(choices) == "table" and choices or {}
end

-- The default of an option. A color option's default is the color of the
-- preset `settings.colorPreset` (default: the active settings, ns.db), so
-- right-click "default" and the export compare against the chosen preset.
function Options.defaultFor(key, settings)
  local part = Options.skinTargets and Options.skinTargets[key]
  if part then
    if type(settings) ~= "table" then settings = ns.db and ns.db.settings end
    local T = ns.Theme
    local fallback = ns.DB and ns.DB.defaults and ns.DB.defaults.settings and ns.DB.defaults.settings.skin
    local skin = T.skin(type(settings) == "table" and settings.skin or nil) or T.skin(fallback) or T.skins[1]
    return skin[part]
  end
  if Options.colorTargets and Options.colorTargets[key] then
    if type(settings) ~= "table" then settings = ns.db and ns.db.settings end
    local hex = Options.presetColor(type(settings) == "table" and settings.colorPreset or nil, key)
    if hex then return hex end
  end
  local d = ns.DB and ns.DB.defaults and ns.DB.defaults.settings
  return d and d[key]
end

-- Returns a valid value for the option: the given one clamped / snapped, or the
-- default when it is of the wrong type or not an allowed choice.
function Options.normalize(spec, value)
  local default = Options.defaultFor(spec.key)
  if spec.type == "checkbox" then
    if type(value) == "boolean" then return value end
    return default
  elseif spec.type == "slider" then
    if not num(value) then return default end
    local v = math.min(spec.max, math.max(spec.min, value))
    if num(spec.step) and spec.step > 0 then
      v = spec.min + math.floor((v - spec.min) / spec.step + 0.5) * spec.step
      v = math.min(spec.max, math.max(spec.min, v))
      -- Trim floating point noise (0.30000000000000004 -> 0.3).
      v = tonumber(string.format("%.6g", v))
    end
    return v
  elseif spec.type == "text" or (spec.type == "dropdown" and spec.free) then
    -- A `free` dropdown also keeps any typed text (TSM price strings).
    if type(value) ~= "string" or value == Options.CUSTOM then return default end
    local trimmed = value:gsub("^%s+", ""):gsub("%s+$", "")
    if trimmed == "" then return default end
    return trimmed
  elseif spec.type == "number" then
    if not num(value) then return default end
    if value < 0 then return spec.zeroText and 0 or -1 end
    return math.floor(value)
  elseif spec.type == "dropdown" then
    -- `aliases` maps an old saved value (a removed choice) to its successor.
    if type(spec.aliases) == "table" and spec.aliases[value] ~= nil then value = spec.aliases[value] end
    for _, c in ipairs(Options.choices(spec)) do
      if c.value == value and value ~= Options.CUSTOM then return value end
    end
    return default
  elseif spec.type == "color" then
    if type(value) ~= "string" then return default end
    local hex = value:match("^%s*#?(%x%x%x%x%x%x)%s*$")
    if not hex then return default end
    return hex:lower()
  end
  return default
end

-- Where an option's value is stored: db.account for `account = true`
-- options (shared by every profile), else db.settings (the active profile).
local function store(db, spec)
  if type(db) ~= "table" then return nil end
  if spec.account then return db.account end
  return db.settings
end

-- An option with `get` / `store` functions keeps its value elsewhere (the
-- profile choice: AnotherLedgerCharDB); Options.applyAll skips it.
function Options.get(db, key)
  local spec = Options.byKey[key]
  if not spec then return nil end
  if spec.get then return spec.get() end
  local t = store(db, spec)
  local value
  if type(t) == "table" then value = t[key] end -- may be false
  return Options.normalize(spec, value)
end

-- Text typed into a number option -> value, or nil when it is not understood.
-- Digits give that number; an empty box, "unlimited", "inf", "-1" give -1.
function Options.parseNumber(text)
  if type(text) ~= "string" then return nil end
  local t = text:lower():gsub("^%s+", ""):gsub("%s+$", "")
  if t == "" or t == "-1" or t:match("^[ui]") or t:find("\226\136\158", 1, true) then return -1 end
  if t:match("^%d+$") then return tonumber(t) end
  return nil
end

-- Validates, stores and applies. Returns the stored value.
function Options.set(db, key, value)
  local spec = Options.byKey[key]
  if not spec or type(db) ~= "table" then return nil end
  local v = Options.normalize(spec, value)
  if spec.store then
    spec.store(v)
    return v
  end
  local field = spec.account and "account" or "settings"
  if type(db[field]) ~= "table" then db[field] = {} end
  db[field][key] = v
  if spec.apply then spec.apply(v) end
  return v
end

-- A player's choice in the options panel: Options.set, then the option's
-- `picked(db, value)` (things only a fresh choice does, e.g. a color preset
-- writing the single colors; never run by Options.applyAll). An option's
-- `intercept(db, value)` runs first; when it returns true nothing is set
-- (the "Custom..." entry opening a text box).
function Options.pick(db, key, value)
  local spec = Options.byKey[key]
  if spec and spec.intercept and spec.intercept(db, value) then return Options.get(db, key) end
  local v = Options.set(db, key, value)
  if spec and spec.picked and type(db) == "table" then spec.picked(db, v) end
  return v
end

-- Applies every stored value (login, profile switch): repairs invalid saved
-- values as it goes. The window redraws once at the end, not per option.
function Options.applyAll(db)
  -- A single color or skin part that is not saved stays missing (its default
  -- follows the preset / skin, see Profiles defaults()): applied, not stored.
  local function followsDefault(spec)
    local t = store(db, spec)
    local colors, parts = Options.colorTargets or {}, Options.skinTargets or {}
    return (colors[spec.key] or parts[spec.key]) and type(t) == "table" and t[spec.key] == nil
  end
  local function applyEach()
    for _, spec in ipairs(Options.specs) do
      if spec.type ~= "button" and not spec.store then
        if followsDefault(spec) then
          if spec.apply then spec.apply(Options.get(db, spec.key)) end
        else
          Options.set(db, spec.key, Options.get(db, spec.key))
        end
      end
    end
  end
  local ledger = ns.UI and ns.UI.Ledger
  if ledger and ledger.batch then ledger.batch(applyEach) else applyEach() end
end

-- Text of a value for the panel: the spec's formatter, the choice label or the
-- plain value.
function Options.valueText(spec, value)
  if spec.format then return spec.format(value) end
  if spec.type == "checkbox" then return value and L["On"] or L["Off"] end
  if spec.type == "number" and num(value) and value < 0 then return L["Unlimited"] end
  if spec.type == "number" and value == 0 and spec.zeroText then return spec.zeroText end
  if spec.type == "color" and type(value) == "string" then return "#" .. value:upper() end
  if spec.type == "dropdown" then
    for _, c in ipairs(Options.choices(spec)) do
      if c.value == value then return c.label end
    end
  end
  return tostring(value)
end

-- The text on a closed dropdown's button: a choice's `short` text when it has
-- one (a long label would not fit), else valueText.
function Options.buttonText(spec, value)
  if spec.type == "dropdown" then
    for _, c in ipairs(Options.choices(spec)) do
      if c.value == value and type(c.short) == "string" then return c.short end
    end
  end
  return Options.valueText(spec, value)
end

-- The hover tooltip of an option (ns.Tooltip): its label as title, what it
-- does, and its default value (not for a button).
-- Why an option does nothing right now (its `inactive` function: e.g. the
-- price addon it needs is not loaded), or nil. The panel shows it dimmed.
function Options.inactive(spec)
  if type(spec) ~= "table" or type(spec.inactive) ~= "function" then return nil end
  local ok, why = pcall(spec.inactive)
  return ok and type(why) == "string" and why ~= "" and why or nil
end

function Options.tooltip(spec)
  local Tip = ns.Tooltip
  local tip = Tip.new(spec.title or spec.label)
  if spec.tooltip then Tip.para(tip, spec.tooltip) end
  local why = Options.inactive(spec)
  if why then Tip.warn(tip, why) end
  -- Live facts (the profile's characters), worked out on hover.
  local extra = spec.tooltipExtra and spec.tooltipExtra()
  if type(extra) == "string" and extra ~= "" then Tip.note(tip, extra) end
  if spec.type ~= "button" then
    Tip.note(tip, L["Default: "] .. Options.valueText(spec, Options.normalize(spec, nil)))
  end
  if spec.type == "color" then Tip.hint(tip, L["Click: pick a color. Right-click: default."]) end
  return tip
end

-- Panel layout (pure). A page is a list of sections (`groups`), each a heading
-- and its option rows one above the other; the sections fill the columns in
-- order and a section never splits across columns.
Options.SECTION_GAP = 16 -- between two sections in a column
Options.APART_GAP = 10 -- extra space above an `apart` button

-- Height of one section, and the top of each of its options below its
-- heading: { height, tops = { [key] = y } }.
function Options.groupLayout(group)
  local y = 0
  if group.label then y = Options.HEIGHTS.header + Options.GAP end
  local tops = {}
  for i, spec in ipairs(group.specs) do
    if i > 1 then y = y + Options.GAP + (spec.apart and Options.APART_GAP or 0) end
    tops[spec.key] = y
    y = y + Options.HEIGHTS[spec.type]
  end
  return { height = y, tops = tops }
end

-- Splits `heights` (section heights, in order) into at most `columns` runs of
-- neighbors so the tallest column is as low as it gets (`gap` between two
-- sections of a column); on a tie the left columns get more. Returns
-- { cols = { [i] = column }, heights = { [column] = height }, height = tallest }.
function Options.balance(heights, columns, gap)
  columns = math.max(1, math.floor(columns or 1))
  gap = gap or 0
  local n = #heights
  local prefix = { [0] = 0 }
  for i = 1, n do prefix[i] = prefix[i - 1] + heights[i] end
  -- Height of the sections m+1 .. i in one column.
  local function run(m, i) return prefix[i] - prefix[m] + gap * math.max(0, i - m - 1) end
  -- best[c][i]: the lowest tallest column when the first i sections fill c columns.
  local best, cut = {}, {}
  for c = 1, columns do best[c], cut[c] = {}, {} end
  for i = 0, n do best[1][i] = run(0, i); cut[1][i] = 0 end
  for c = 2, columns do
    for i = 0, n do
      local b, at = nil, 0
      for m = i, 0, -1 do
        local v = math.max(best[c - 1][m], run(m, i))
        if not b or v < b then b, at = v, m end
      end
      best[c][i], cut[c][i] = b, at
    end
  end
  local cols, colHeights = {}, {}
  local i = n
  for c = columns, 1, -1 do
    local m = cut[c][i]
    for k = m + 1, i do cols[k] = c end
    colHeights[c] = run(m, i)
    i = m
  end
  return { cols = cols, heights = colHeights, height = best[columns][n] or 0 }
end

-- Where everything of a page goes: `groups` (a page's sections) in `columns`
-- columns. Returns { height, groups = { [i] = { col, top } } (the heading's
-- place), tops = { [key] = y }, cols = { [key] = column } }; y from the top of
-- the page.
function Options.pageLayout(groups, columns)
  local inner, heights = {}, {}
  for i, group in ipairs(groups) do
    inner[i] = Options.groupLayout(group)
    heights[i] = inner[i].height
  end
  local bal = Options.balance(heights, columns, Options.SECTION_GAP)
  local out = { height = bal.height, groups = {}, tops = {}, cols = {} }
  local y, col = 0, 1
  for i, group in ipairs(groups) do
    if bal.cols[i] ~= col then col, y = bal.cols[i], 0 end
    out.groups[i] = { col = col, top = y }
    for _, spec in ipairs(group.specs) do
      out.tops[spec.key], out.cols[spec.key] = y + inner[i].tops[spec.key], col
    end
    y = y + heights[i] + Options.SECTION_GAP
  end
  return out
end

-- ---------------------------------------------------------------------------
-- Built-in options. Apply callbacks look the UI up at call time, so they are
-- harmless before the window exists (and in the tests). Labels are short; the
-- details are in `tooltip` (shown on hover in the panel, Options.tooltip).

local function refreshUI()
  if ns.UI and ns.UI.refresh then ns.UI.refresh() end
end

local function percent(v) return math.floor(v * 100 + 0.5) .. "%" end

local function applyWindowLook()
  if ns.UI and ns.UI.Window and ns.UI.Window.applyLook then ns.UI.Window.applyLook() end
end

-- Window background and border.
Options.define({
  key = "alpha", category = "window", section = "screen", type = "slider", label = L["Opacity"],
  tooltip = L["Fades the background and border of the window and the options window. Text and rows stay fully visible."],
  min = 0, max = 1, step = 0.05, format = percent, apply = applyWindowLook,
})

-- 100 % is the theme color; above that the dark panel gets lighter.
Options.define({
  key = "brightness", category = "window", section = "screen", type = "slider", label = L["Brightness"],
  tooltip = L["Makes the dark background lighter or darker. 100% is the normal look, 0% is black."],
  min = 0, max = 2, step = 0.05, format = percent, apply = applyWindowLook,
})

Options.define({
  key = "windowScale", category = "window", section = "screen", type = "slider", label = L["Scale"],
  tooltip = L["Size of the whole window. It keeps its center on the screen."],
  min = 0.7, max = 1.5, step = 0.05, format = percent,
  apply = function()
    if ns.UI and ns.UI.Window and ns.UI.Window.applyScale then ns.UI.Window.applyScale() end
  end,
})

Options.define({ key = "lockWindow", category = "window", section = "screen", type = "checkbox", label = L["Lock window"],
  tooltip = L["The window can't be moved or resized."],
  apply = function()
    if ns.UI and ns.UI.Window and ns.UI.Window.applyLock then ns.UI.Window.applyLock() end
  end,
})

Options.define({ key = "snapToGrid", category = "window", section = "screen", type = "checkbox", label = L["Snap to grid"],
  tooltip = L["When you let go of the window near a line of the Edit Mode grid, its edge or center snaps onto that line. Uses the grid spacing set in Edit Mode."] })

-- Core: automatic show / hide (UI.Window.autoShow / autoHide).
Options.define({ key = "showOnLoot", category = "window", section = "show", type = "checkbox", label = L["Open on first loot"],
  tooltip = L["Opens the window when a session gets its first item. Close it and it stays closed until the next session."] })
Options.define({ key = "showInInstance", category = "window", section = "show", type = "checkbox", label = L["Open in instances"],
  tooltip = L["Opens the window when you enter a dungeon or raid and closes it again when you leave, unless you closed or opened it yourself in between."] })
Options.define({ key = "hideInCities", category = "window", section = "show", type = "checkbox", label = L["Hide in cities"],
  tooltip = L["Hides the window in cities and inns (resting) and shows it again when you leave, unless you opened it yourself there."] })

Options.define({ key = "startHidden", category = "window", section = "show", type = "checkbox", label = L["Start hidden"],
  tooltip = L["The window stays closed at login. Open it with the minimap button or /al."] })

Options.define({
  key = "combatHide", category = "window", section = "show",
  type = "checkbox",
  label = L["Hide in combat"],
  tooltip = L["Hides the window when combat starts and shows it again afterwards, but only if it was open. A window you closed yourself stays closed."],
  apply = function(v)
    if not v and ns.UI and ns.UI.Window and ns.UI.Window.combatShow then ns.UI.Window.combatShow() end
  end,
})

Options.define({ key = "keepSession", category = "session", section = "new", type = "checkbox", label = L["Keep session"],
  tooltip = L["The session and its clock carry over to your next login instead of starting fresh. Same as /al keep."] })

-- Off: "You create" messages and items received while a merchant, mailbox,
-- trade or auction house window is open are not loot.
Options.define({
  key = "countCrafted", category = "gold", section = "counts", type = "checkbox", label = L["Crafted and bought"],
  tooltip = L["Counts items you craft, and items you get at a vendor, mailbox, trade or the auction house, as loot."],
})

-- `inactive` reasons of the price options (Options.inactive): the addon they
-- need is not loaded. Looked up at hover / panel refresh time.
local L_NEEDS_TSM = L["Does nothing right now: TSM is not loaded."]
local L_NEEDS_DESTROY = L["Does nothing right now: destroy values need TSM or Auctionator."]
local L_OFF_WITH_ADDON = L["Does nothing right now: TSM or Auctionator is loaded."]
local function sourceLoaded(key)
  for _, spec in ipairs(ns.Sources.list()) do
    if spec.key == key then return ns.Sources.isPresent(spec, _G) end
  end
  return false
end
local function needsTSM() if not sourceLoaded("tsm") then return L_NEEDS_TSM end end

Options.define({
  key = "priceSource", category = "sources", section = "sources",
  type = "dropdown",
  label = L["AH price source"],
  tooltip = L["Where auction prices come from. Auto asks TSM first, then Auctionator, then AnotherLedger's own scan, then your own sales. TSM's sale info and destroy values count whenever TSM is loaded."],
  -- "Auto" plus every registered price source (Sources/Sources.lua); one
  -- whose addon is not loaded says so (it acts as Auto).
  choices = function() return ns.Sources.choices(_G) end,
  apply = refreshUI,
})

-- The TSM price string, read live by Sources/TSM.lua (same as /al tsm): the
-- common TSM prices, a typed one as its own entry, and "Custom..." to type one.
local TSM_PRICES = { "DBMarket", "DBMinBuyout", "DBRegionMarketAvg", "DBRecent", "DBHistorical" }
Options.define({
  key = "tsmSource", category = "sources", section = "sources", type = "dropdown", free = true, label = L["TSM price"],
  tooltip = L["The TSM price used for AH values, e.g. DBMarket or DBMinBuyout. Same as /al tsm."],
  inactive = needsTSM,
  choices = function()
    local list, known = {}, {}
    for _, p in ipairs(TSM_PRICES) do
      list[#list + 1] = { value = p, label = p }
      known[p] = true
    end
    local t = ns.db and ns.db.settings
    local current = type(t) == "table" and t.tsmSource or nil
    if type(current) == "string" and current ~= "" and not known[current] and current ~= Options.CUSTOM then
      list[#list + 1] = { value = current, label = current }
    end
    list[#list + 1] = { value = Options.CUSTOM, label = L["Custom..."] }
    return list
  end,
  intercept = function(db, value)
    if value ~= Options.CUSTOM then return false end
    local W = ns.UI and ns.UI.Widgets
    if W and W.prompt then
      W.prompt(L["TSM price:"], L["OK"], Options.get(db, "tsmSource"), function(text)
        Options.pick(db, "tsmSource", text)
        local Panel = ns.UI.OptionsPanel
        if Panel and Panel.refreshAll then Panel.refreshAll() end
      end, Options.TSM_PRICE_MAX)
    end
    return true
  end,
  apply = refreshUI,
})

-- AnotherLedger scan (Scan.lua, Sources/Scan.lua): which of its two prices
-- counts, and the chat reminder when the last full scan is old.
Options.define({
  key = "scanPrice", category = "sources", section = "sources", type = "dropdown", label = L["Scan price"],
  tooltip = L["Which AnotherLedger scan price counts: the market value (average of the cheapest 15% of listed units) or the lowest listed price. Only for prices from AnotherLedger's own scan."],
  choices = {
    { value = "market", label = L["Market value"] },
    { value = "lowest", label = L["Lowest price"] },
  },
  apply = refreshUI,
})

Options.define({
  key = "scanReminder", category = "sources", section = "sources", type = "checkbox", label = L["Scan reminder"],
  tooltip = L["A chat line when you open the auction house and your last AnotherLedger scan is more than a day old. Only without TSM or Auctionator."],
  inactive = function() if ns.Sources.anyPresent(_G) then return L_OFF_WITH_ADDON end end,
})

-- TSM region sale info under the item name (Sources/TSM.lua TSM.market) and
-- the cutoffs of its levels (View.marketLevels).
Options.define({
  key = "showMarket", category = "sources", section = "tsm", type = "checkbox", label = L["TSM sale info"],
  tooltip = L["With TSM loaded, shows under each item name how well it sells in your region (well / okay / poorly) and how many sell per day."],
  inactive = needsTSM,
  apply = refreshUI,
})

-- The two cutoffs of a level pair stay in order: moving one past the other
-- moves the other along (the middle level could never show otherwise). The
-- stored value is written directly (no apply loop); a negative top cutoff
-- (number option: empty = never) leaves the middle one free.
local function keepOrder(topKey, midKey, changed)
  local db = ns.db
  if not (db and db.settings) then return end
  local top, mid = Options.get(db, topKey), Options.get(db, midKey)
  if not (num(top) and num(mid)) or top < 0 or mid <= top then return end
  if changed == topKey then db.settings[midKey] = top else db.settings[topKey] = mid end
  local panel = ns.UI and ns.UI.OptionsPanel
  if panel and panel.refreshAll then panel.refreshAll() end
end
Options.keepOrder = keepOrder

local function ordered(topKey, midKey, changed)
  return function()
    keepOrder(topKey, midKey, changed)
    refreshUI()
  end
end

local function rate(v) return string.format("%.2f", v) end
Options.define({ key = "saleRateGood", category = "sources", section = "tsm", inactive = needsTSM, type = "slider", label = L["Sells well from"],
  tooltip = L["Region sale rate (0 to 1) from which an item counts as selling well."],
  min = 0, max = 1, step = 0.01, format = rate, apply = ordered("saleRateGood", "saleRateOk", "saleRateGood") })
Options.define({ key = "saleRateOk", category = "sources", section = "tsm", inactive = needsTSM, type = "slider", label = L["Sells okay from"],
  tooltip = L["Region sale rate from which an item counts as selling okay. Below it, it sells poorly."],
  min = 0, max = 1, step = 0.01, format = rate, apply = ordered("saleRateGood", "saleRateOk", "saleRateOk") })
Options.define({ key = "soldHigh", category = "sources", section = "tsm", inactive = needsTSM, type = "number", label = L["High volume from"],
  tooltip = L["Average number sold per day in your region from which an item is High volume. Empty = never."],
  apply = ordered("soldHigh", "soldMedium", "soldHigh") })
Options.define({ key = "soldMedium", category = "sources", section = "tsm", inactive = needsTSM, type = "number", label = L["Medium volume from"],
  tooltip = L["Average number sold per day from which an item is Medium volume. Below it, Low volume."],
  apply = ordered("soldHigh", "soldMedium", "soldMedium") })

Options.define({
  key = "refreshSeconds", category = "sources", section = "fresh", type = "slider", label = L["Price refresh"],
  tooltip = L["How often prices and age tags are looked up again while the window is open. The Daily farm is worked out again at the same pace."],
  min = 10, max = 120, step = 5, format = function(v) return v .. " s" end,
})

-- After this long a cached AH price shows its age tag in orange.
Options.define({
  key = "staleHours", category = "sources", section = "fresh", type = "slider", label = L["Old price after"],
  tooltip = L["A cached AH price older than this shows its age tag in orange. The Bank tab's scan note turns orange after the same time."],
  min = 1, max = 72, step = 1, format = function(v) return v .. " h" end,
  apply = function(v)
    if ns.Prices then ns.Prices.STALE_AFTER = v * 3600 end
    refreshUI()
  end,
})

-- Value rules (Prices lookup rules and Prices.best): read at lookup time, so
-- a change only needs a redraw.
Options.define({
  key = "ahCut", category = "gold", section = "value", type = "checkbox", label = L["AH cut (5%)"],
  tooltip = L["Counts Auction values after the auction house's 5% fee, so they show what you would actually get. Sessions already in History keep the prices they were saved with."],
  apply = refreshUI,
})

Options.define({
  key = "ahMinGain", category = "gold", section = "value", type = "slider", label = L["Auction from"],
  tooltip = L["An item counts at its Auction value only when that beats its vendor price by this much; else it counts as Vendor. Off counts the Auction value whenever it is higher. The tooltip always shows both."],
  min = 0, max = 100, step = 5,
  format = function(v) return v == 0 and L["Off"] or string.format(L["+%d%% over vendor"], v) end,
  apply = refreshUI,
})

Options.define({
  key = "destroyMode", category = "gold", section = "value", type = "dropdown", label = L["Destroy values"],
  tooltip = L["When an item counts its disenchant, mill or prospect value: always, only if one of your characters has the profession (Enchanting for gear, Inscription for herbs, Jewelcrafting for ore), only if this character has it, or never."],
  inactive = function()
    if not ns.Sources.offers("createDisenchant", _G) then return L_NEEDS_DESTROY end
  end,
  choices = {
    { value = "always", label = L["Always"] },
    { value = "any", label = L["If one of my characters can"], short = L["Any character"] },
    { value = "self", label = L["If this character can"], short = L["This character"] },
    { value = "never", label = L["Never"] },
  },
  apply = refreshUI,
})

-- Applied at login and whenever changed; the sort button of the filter bar
-- still changes the order for the rest of the session.
Options.define({
  key = "defaultSort", category = "list", section = "rows",
  type = "dropdown",
  label = L["Sort at login"],
  tooltip = L["The list's order at every login. The sort button still changes it for the rest of the session."],
  choices = {
    { value = "ah", label = L["Value"] },
    { value = "vendor", label = L["Vendor"] },
    { value = "name", label = L["Name"] },
    { value = "recent", label = L["Recent"] },
  },
  apply = function(v)
    if ns.db then ns.db.sort = v end
    refreshUI()
  end,
})

Options.define({
  key = "goldDisplay", category = "list", section = "money",
  type = "dropdown",
  label = L["Large amounts"],
  tooltip = L["How amounts of 1 gold and more are shown: all coins, gold and silver, or gold only. Smaller amounts always show in full."],
  choices = {
    { value = "full", label = L["Gold, silver and copper"] },
    { value = "silver", label = L["Gold and silver"] },
    { value = "gold", label = L["Gold only"] },
  },
  apply = function(v)
    if ns.Money then ns.Money.setStyle(v) end
    refreshUI()
  end,
})

-- Coin icons in place of g / s / c; the window's minimum width follows (an
-- icon is wider than a letter), so the sizes are re-applied too.
Options.define({
  key = "coinIcons", category = "list", section = "money", type = "checkbox",
  label = L["Coin icons"],
  tooltip = L["Shows the game's coin icons instead of the letters g, s and c, wherever amounts appear."],
  apply = function(v)
    if ns.Money then ns.Money.setIcons(v) end
    -- New minimum width, and the rows measure their amount column again.
    local UI = ns.UI
    if UI and UI.Fonts and UI.Fonts.applySizes and ns.db then UI.Fonts.applySizes(ns.db) end
    if UI and UI.Ledger and UI.Ledger.relayout then UI.Ledger.relayout() end
    refreshUI()
  end,
})

-- Util.rawGold: counted in the totals, and the footer's own Raw gold row.
Options.define({
  key = "rawGold", category = "gold", section = "counts", type = "dropdown", label = L["Raw gold"],
  tooltip = L["The gold you loot. In Total: it counts in the totals (the footer's Total row, the compact window, the minimap button text, History sessions, Zones and the Daily farm). Own row: the footer lists it apart. Not counted leaves it out everywhere."],
  choices = {
    { value = "row", label = L["In Total, own row"] },
    { value = "total", label = L["In Total only"] },
    { value = "apart", label = L["Own row, not in Total"], short = L["Own row only"] },
    { value = "off", label = L["Not counted"] },
  },
  apply = refreshUI,
})

-- Util.questGoldCounted: quest reward gold (turned in after this option
-- existed; older gold is not split) in every figure, or taken out of all of them.
Options.define({
  key = "countQuestGold", category = "gold", section = "counts", type = "checkbox", label = L["Count quest gold"],
  tooltip = L["Gold from quest rewards counts like any other raw gold. Turn it off to leave it out of every figure (totals, gold per hour, the graph, goals, the compact window, History, Zones and the Daily farm). It works on quest gold you turn in from now on; it can be switched back and forth."],
  apply = refreshUI,
})

Options.define({ key = "sessionChat", category = "session", section = "ending", type = "checkbox", label = L["Session summary in chat"],
  tooltip = L["When a session is saved to History (Reset, a new session per zone or instance, a fresh login), a chat line sums it up: length, place, worth and gold per hour."] })

Options.define({ key = "resetNote", category = "session", section = "ending", type = "checkbox", label = L["Reset: ask for a note"],
  tooltip = L["After Reset (the button or /al reset) a box asks for the saved session's note (where, what). Escape skips it. New sessions per zone or instance never ask."] })

Options.define({ key = "afkPause", category = "session", section = "pauses", type = "checkbox", label = L["When AFK"], title = L["Pause when AFK"],
  tooltip = L["Stops the clock while you are AFK and starts it again when you are back."] })

-- Core.checkRest: the clock stands still in cities and inns; loot still counts.
Options.define({ key = "cityPause", category = "session", section = "pauses", type = "checkbox", label = L["In cities"], title = L["Pause in cities"],
  tooltip = L["Stops the clock while you are in a city or inn (resting), so time spent selling and mailing does not lower your gold per hour. Loot and gold still count."],
  apply = function() if ns.Core and ns.Core.checkRest then ns.Core.checkRest() end end })

-- Core.checkRest: the clock stands still on flight paths.
Options.define({ key = "travelPause", category = "session", section = "pauses", type = "checkbox", label = L["While traveling"], title = L["Pause while traveling"],
  tooltip = L["Stops the clock on flight paths, so the flight does not lower your gold per hour. Your own mount, boats and zeppelins keep it running. Loot and gold still count."],
  apply = function() if ns.Core and ns.Core.checkRest then ns.Core.checkRest() end end })

Options.define({
  key = "instanceSession", category = "session", section = "new", type = "checkbox",
  label = L["Session per instance"],
  tooltip = L["Saves the session to History and starts a new one whenever you enter or leave a dungeon or raid."],
})

-- Core.zoneSwitch: a new zone only counts once you stayed there this long
-- (a flight path or a short detour does not split the session).
Options.define({
  key = "zoneSession", category = "session", section = "new", type = "checkbox", label = L["Session per zone"],
  tooltip = L["Saves the session to History and starts a new one when you change zones and stay in the new one (see Zone change delay). Flights don't count."],
})

Options.define({
  key = "zoneSessionMinutes", category = "session", section = "new", type = "slider", label = L["Zone change delay"],
  tooltip = L["How long you must stay in a new zone before Session per zone starts a new session. Loot from that time still counts for the old session."],
  min = 1, max = 15, step = 1, format = function(v) return v .. " min" end,
})

-- Core.isShort: a short session folds into the next one (manual Reset still
-- saves it).
Options.define({
  key = "minSessionMinutes", category = "session", section = "new", type = "slider", label = L["Min. session length"],
  tooltip = L["A session shorter than this is not saved to History when a new zone or instance or a fresh login would start a new one; it just continues. Reset always saves it. Off saves every session."],
  min = 0, max = 15, step = 1, format = function(v) return v == 0 and L["Off"] or (v .. " min") end,
})

-- Chat line when one drop is worth at least this much (gold). Empty / 0 = off.
Options.define({
  key = "alertGold", category = "session", section = "goals", type = "number", label = L["Drop alert (gold)"],
  tooltip = L["A chat line when one drop is worth at least this much gold. 0 or empty turns it off."],
  zeroText = L["Off"],
})

Options.define({ key = "alertSound", category = "session", section = "goals", type = "checkbox", label = L["Alert sound"],
  tooltip = L["Plays a sound with the drop alert and when a session goal is reached."] })

-- Session goals (Core.checkGoals): a chat line once reached; the goal bars
-- (View.goalFraction: the gold goal, else the minutes goal) and the footer.
Options.define({
  key = "goalGold", category = "session", section = "goals", type = "number", label = L["Gold goal"], title = L["Session goal (gold)"],
  tooltip = L["A target for the session's worth: a gold bar fills up toward it (Session tab and compact window), the footer says how far you are, and a chat line says when it is reached. Counts like the compact total. 0 or empty turns it off."],
  zeroText = L["Off"], apply = refreshUI,
})

Options.define({
  key = "goalMinutes", category = "session", section = "goals", type = "number", label = L["Minutes goal"], title = L["Session goal (minutes)"],
  tooltip = L["A chat line when the session clock reaches this many minutes, with what the session is worth. Without a gold goal the gold bar shows this one. 0 or empty turns it off."],
  zeroText = L["Off"], apply = refreshUI,
})

Options.define({
  key = "showCurrencies", category = "list", section = "rows", type = "checkbox", label = L["Currencies"],
  tooltip = L["Lists looted currencies after the items."],
  apply = refreshUI,
})

Options.define({
  key = "hideWorthless", category = "list", section = "rows", type = "checkbox", label = L["Hide worthless"],
  tooltip = L["Hides items nothing pays for (no vendor, auction or destroy value, shown with a dash) from the lists and the compact drops. They stay recorded."],
  apply = refreshUI,
})

Options.define({
  key = "itemTooltipDrops", category = "list", section = "tooltips", type = "checkbox", label = L["Drop chance in tooltips"],
  tooltip = L["Adds to every item tooltip which mobs and nodes drop it and how often (History > Mobs data: the sessions Zones counts and the running one)."],
})

Options.define({
  key = "itemTooltipTrend", category = "list", section = "tooltips", type = "checkbox", label = L["Price trend in tooltips"],
  tooltip = L["Adds the price trend to every item tooltip: with TSM its market value against its 60 day average, else the newest day of your own auction house scan against the days before."],
})

-- Daily farm strip at the top of the window (View.dailyFarm): the saved place
-- with the best gold per hour; only places with this much recorded time count.
Options.define({
  key = "dailyFarm", category = "history", section = "daily", type = "checkbox", label = L["Daily farm"],
  tooltip = L["Shows the Daily strip: the place in your History with the best gold per hour at today's prices."],
  apply = refreshUI,
})

Options.define({
  key = "dailyFarmMinutes", category = "history", section = "daily", type = "slider", label = L["Min. time"], title = L["Daily farm: min. time"],
  tooltip = L["How long you must have farmed a place before the Daily strip can pick it."],
  min = 5, max = 120, step = 5, format = function(v) return v .. " min" end, apply = refreshUI,
})

-- View.dailyFarm with opts.levelFits (Core.levelFits).
Options.define({
  key = "dailyFarmLevel", category = "history", section = "daily", type = "checkbox", label = L["My level"], title = L["Daily farm: my level"],
  tooltip = L["The Daily strip only picks places whose map is meant for your current level. Places without a known level range still count."],
  apply = refreshUI,
})

-- History Zones and the Daily farm across characters (Core.zoneHistory).
Options.define({
  key = "accountZones", account = true, category = "history", section = "zones", type = "checkbox", label = L["All characters"], title = L["Zones: all characters"],
  tooltip = L["History Zones and the Daily strip use the History of all your characters. Off: only this character's. The Sessions list always shows this character's."],
  apply = refreshUI,
})

-- Off: the Top finds block under the footer stays collapsed.
Options.define({
  key = "showTopFinds", category = "list", section = "rows", type = "checkbox", label = L["Top finds"],
  tooltip = L["Shows the session's three most valuable finds under the footer."],
  apply = refreshUI,
})

-- Compact mode: how many of the last drops it lists (0 hides the block).
Options.define({
  key = "compactDrops", category = "window", section = "compact", type = "slider", label = L["Last drops"], title = L["Compact: last drops"],
  tooltip = L["How many of the last drops the compact window lists. 0 hides them."],
  min = 0, max = ns.Session and ns.Session.RECENT_MAX or 4, step = 1,
  -- Fewer drops: the compact window may be resized smaller (Compact.minHeight).
  apply = function()
    local W = ns.UI and ns.UI.Window
    if W and W.applySizes then W.applySizes() end
    refreshUI()
  end,
})

-- Compact mode: the item icon before each of the last drops.
Options.define({
  key = "compactIcons", category = "window", section = "compact", type = "checkbox", label = L["Drop icons"], title = L["Compact: item icons"],
  tooltip = L["Shows the item icon before each of the last drops in the compact window."],
  apply = refreshUI,
})

-- Off: the list rows have no icon and their text starts at the left edge.
Options.define({
  key = "showIcons", category = "list", section = "rows", type = "checkbox", label = L["Item icons"],
  tooltip = L["Shows the item icon at the start of each list row. Off starts the text at the left edge."],
  apply = function()
    if ns.UI and ns.UI.Ledger and ns.UI.Ledger.relayout then ns.UI.Ledger.relayout() end
  end,
})

-- The value of one item instead of the stack (Rows.rowText).
Options.define({
  key = "unitPrice", category = "list", section = "rows", type = "checkbox", label = L["Price per unit"],
  tooltip = L["List rows show the value of one item instead of the whole stack. Totals and tooltips stay the same."],
  apply = refreshUI,
})

-- Most Bags rows count at their vendor price: their tag can stay blank, so
-- the Auction and Destroy rows stand out (Rows.rowText hideTag).
Options.define({
  key = "hideVendorTag", category = "list", section = "rows", type = "checkbox", label = L["Hide Vendor tags"],
  tooltip = L["Rows whose best value is the vendor price show no Vendor tag; Auction and Destroy tags stay. The ? mark of items without an auction price stays too."],
  apply = refreshUI,
})

-- An item list of Core (ignored, kept) as a menu: a click takes an item off
-- the list (or back on while the menu is open). `empty`: the chat line
-- without any items.
local function itemListMenu(button, which, empty)
  local Core, W = ns.Core, ns.UI and ns.UI.Widgets
  if not (Core and W) then return end
  local items, add, remove = Core[which .. "Items"], Core[which == "ignored" and "ignoreItem" or "keepItem"],
    Core[which == "ignored" and "unignoreItem" or "unkeepItem"]
  local list = Core[which .. "List"]()
  if #list == 0 then
    ns.Util.say(empty)
    return
  end
  local entries = {}
  for _, item in ipairs(list) do
    entries[#entries + 1] = {
      text = item.name,
      isChecked = function() return items()[item.id] ~= nil end,
      onClick = function()
        if items()[item.id] ~= nil then remove(item.id) else add(item.id, item.name) end
      end,
    }
  end
  W.openMenu(button, entries, "checkbox")
end

-- The ignore list (Core.ignoredItems).
Options.define({
  key = "ignoredItems", category = "list", section = "items", type = "button", label = L["Ignored items"],
  tooltip = L["Items you ignored (right-click a row in the list) don't count anywhere. Opens the list: click an item to count it again."],
  action = function(button)
    itemListMenu(button, "ignored", L["no ignored items. Right-click an item in the list to ignore it."])
  end,
})

-- The keep list (Core.keptItems).
Options.define({
  key = "keptItems", category = "list", section = "items", type = "button", label = L["Kept items"],
  tooltip = L["Items you keep (right-click a row in Bags or Bank) are counted apart: the footer shows what is kept and what you can sell. Opens the list: click an item to sell it again."],
  action = function(button)
    itemListMenu(button, "kept", L["no kept items. Right-click an item in Bags or Bank to keep it."])
  end,
})

-- The watch list (Core.watchedItems and the name texts, Core.watchedNames).
Options.define({
  key = "watchedItems", category = "list", section = "items", type = "button", label = L["Watched items"],
  tooltip = L["Items you watch (right-click a row, or /al watch with an item link, an item ID or part of a name) play a sound and show a line in the middle of the screen when you loot them. Opens the list: click an entry to stop watching it."],
  action = function(button)
    local Core, W = ns.Core, ns.UI and ns.UI.Widgets
    if not (Core and W) then return end
    local entries = {}
    for _, item in ipairs(Core.watchedList()) do
      entries[#entries + 1] = {
        text = item.name,
        isChecked = function() return Core.watchedItems()[item.id] ~= nil end,
        onClick = function()
          if Core.watchedItems()[item.id] ~= nil then Core.unwatchItem(item.id) else Core.watchItem(item.id, item.name) end
        end,
      }
    end
    local texts = {}
    for key, text in pairs(Core.watchedNames()) do texts[#texts + 1] = { key = key, text = text } end
    table.sort(texts, function(a, b) return a.key < b.key end)
    for _, t in ipairs(texts) do
      entries[#entries + 1] = {
        text = "\"" .. t.text .. "\"",
        isChecked = function() return Core.watchedNames()[t.key] ~= nil end,
        onClick = function()
          if Core.watchedNames()[t.key] ~= nil then Core.unwatchName(t.text) else Core.watchName(t.text) end
        end,
      }
    end
    if #entries == 0 then
      ns.Util.say(L["the watch list is empty. /al watch <item link, item ID or part of a name> adds to it."])
      return
    end
    W.openMenu(button, entries, "checkbox")
  end,
})

-- Off: new loot only flashes its row when it is in view; the list stays put.
Options.define({
  key = "followLoot", category = "list", section = "rows", type = "checkbox", label = L["Scroll to new loot"],
  tooltip = L["New loot scrolls the Session list to its row. Off keeps the list where it is; a row in view still flashes."],
})

-- Typeface of all addon text; changes live. "WoW default" keeps the game's own font.
Options.define({
  key = "fontFace", category = "look", section = "fonts",
  type = "dropdown",
  label = L["Font"],
  tooltip = L["Typeface of all AnotherLedger text. WoW default uses the game font of your client's language. Other addons are not affected."],
  choices = function()
    if ns.UI and ns.UI.Fonts then return ns.UI.Fonts.choices() end
    return { { value = "default", label = L["WoW default"] } }
  end,
  apply = function(v)
    if ns.UI and ns.UI.Fonts then ns.UI.Fonts.applyFace(v) end
  end,
})

-- Outline and shadow of all addon text (UI/Fonts.lua); applied live. An
-- outline makes the text wider: the glyph estimates and the clock grow
-- (Fonts.applySizes) and the window re-lays itself out, now and once more on
-- the next frame, when the client has drawn the text in the new font.
local function applyFontStyle()
  local UI, db = ns.UI, ns.db
  if not (UI and UI.Fonts and UI.Fonts.applyStyle and db) then return end
  if not UI.Fonts.applyStyle(Options.get(db, "fontOutline"), Options.get(db, "fontShadow")) then return end
  if UI.Fonts.applySizes then UI.Fonts.applySizes(db) end
  local Ledger = UI.Ledger
  if not (Ledger and Ledger.relayout) then return end
  Ledger.relayout()
  local timer = _G.C_Timer
  if type(timer) == "table" and type(timer.After) == "function" then timer.After(0, Ledger.relayout) end
end
Options.define({
  key = "fontOutline", category = "look", section = "fonts", type = "dropdown", label = L["Font outline"],
  tooltip = L["A dark outline around all AnotherLedger text, easier to read over a bright background. Thick is bolder."],
  choices = {
    { value = "none", label = L["None"] },
    { value = "OUTLINE", label = L["Thin"] },
    { value = "THICKOUTLINE", label = L["Thick"] },
  },
  apply = applyFontStyle,
})
Options.define({
  key = "fontShadow", category = "look", section = "fonts", type = "checkbox", label = L["Font shadow"],
  tooltip = L["A soft dark shadow under all AnotherLedger text, as the game draws it. Off gives flat text; with an outline it often looks cleaner."],
  apply = applyFontStyle,
})

-- Font sizes (UI/Fonts.lua): a dropdown of whole px sizes; applied live, the
-- window re-lays itself out.
local function sizeChoices(min, max)
  local list = {}
  for v = min, max do list[#list + 1] = { value = v, label = v .. " px" } end
  return list
end
-- Re-applies every size and re-lays the window out when one changed.
local function applySizes()
  if ns.UI and ns.UI.Ledger and ns.UI.Ledger.applySizes then ns.UI.Ledger.applySizes() end
end
Options.define({ key = "fontSizeRows", category = "look", section = "fonts", type = "dropdown", label = L["List text"],
  tooltip = L["Size of the list text. The rows grow and shrink with it."],
  choices = sizeChoices(8, 18), apply = applySizes })
Options.define({ key = "fontSizeTotals", category = "look", section = "fonts", type = "dropdown", label = L["Totals text"],
  tooltip = L["Size of the footer table and Top finds."],
  choices = sizeChoices(8, 18), apply = applySizes })
Options.define({ key = "fontSizeTitles", category = "look", section = "fonts", type = "dropdown", label = L["Section titles"],
  tooltip = L["Size of section titles such as Top finds."],
  choices = sizeChoices(10, 24), apply = applySizes })

-- Round button on the minimap (UI/Minimap.lua).
Options.define({
  key = "minimapButton", account = true, category = "window", section = "minimap",
  type = "checkbox",
  label = L["Minimap button"],
  tooltip = L["Shows the AnotherLedger button on the minimap. Left-click shows or hides the window, right-click opens these options."],
  apply = function(v)
    if ns.UI and ns.UI.Minimap then ns.UI.Minimap.setShown(v) end
  end,
})

Options.define({
  key = "minimapReset", category = "window", section = "minimap", type = "button", label = L["Reset minimap button"],
  tooltip = L["Moves the minimap button back to the bottom left of the minimap."],
  action = function()
    if ns.UI and ns.UI.Minimap then ns.UI.Minimap.resetPosition() end
  end,
})

Options.define({
  key = "exportHistory", category = "history", section = "export", type = "button", label = L["Export History"],
  tooltip = L["Opens a copy box with your History as CSV, for a spreadsheet. Same as /al export."],
  action = function()
    if ns.UI and ns.UI.Export then ns.UI.Export.history() end
  end,
})

Options.define({
  key = "clearHistory", category = "history", section = "delete", warn = true, type = "button", label = L["Clear History"],
  tooltip = L["Deletes every session of this character's History, after asking. /al undo brings them back until you log out or reload."],
  action = function()
    local history = ns.chardb and ns.chardb.history
    if type(history) ~= "table" or #history == 0 or not (ns.UI and ns.UI.Widgets) then return end
    ns.UI.Widgets.confirm(string.format(L["Delete all %d sessions of your History? /al undo brings them back until you log out or reload."], #history),
      L["Delete"], function() ns.Core.clearHistory() end)
  end,
})

-- Every History list the limit applies to: each character's in
-- AnotherLedgerDB.histories plus this character's own (the same table once
-- Core.linkHistory ran), each once.
local function historyLists()
  local lists, seen = {}, {}
  local function add(list)
    if type(list) == "table" and not seen[list] then
      seen[list] = true
      lists[#lists + 1] = list
    end
  end
  if ns.db and type(ns.db.histories) == "table" then
    for _, list in pairs(ns.db.histories) do add(list) end
  end
  add(ns.chardb and ns.chardb.history)
  return lists
end
Options.historyLists = historyLists

-- How many finished sessions History keeps per character (an account-wide
-- option: every character's list). Lowering it asks first (in the panel),
-- then prunes at once.
Options.define({
  key = "historyLimit", account = true, category = "history", section = "keep",
  type = "number",
  label = L["History kept"],
  tooltip = L["How many sessions each character's History keeps. 0 keeps none, empty keeps all. Lowering it asks first, then deletes the oldest."],
  -- The panel asks before a lower limit deletes saved sessions.
  confirm = function(v)
    if not num(v) or v < 0 then return nil end
    local extra = 0
    for _, list in ipairs(historyLists()) do extra = extra + math.max(0, #list - v) end
    if extra == 0 then return nil end
    return string.format(L["Delete the %d oldest sessions of your History? This can't be undone."], extra)
  end,
  apply = function(v)
    if ns.History then
      for _, list in ipairs(historyLists()) do ns.History.prune(list, v) end
    end
    refreshUI()
  end,
})

-- How many days the Trade log keeps each entry (account-wide, like the
-- Trade data). Applied at the next login; the totals per item stay.
Options.define({
  key = "tradeLogDays", account = true, category = "history", section = "keep", type = "dropdown",
  label = L["Trade log kept"],
  tooltip = L["How many days the Trade log keeps each sale, trade and auction. The totals per item stay."],
  choices = {
    { value = 30, label = L["30 days"] },
    { value = 90, label = L["90 days"] },
    { value = 180, label = L["180 days"] },
    { value = 365, label = L["365 days"] },
  },
})

-- How many days History keeps the mob data of a session (History > Mobs,
-- drop chances); the session itself stays. Applied now (it asks first) and at
-- every login. 0 keeps all of it.
local MOB_DAY = 86400
local function mobCutoff(v)
  local now = type(time) == "function" and time() or os.time()
  return num(v) and v > 0 and (now - v * MOB_DAY) or nil
end
Options.define({
  key = "mobDataDays", account = true, category = "history", section = "keep", type = "dropdown",
  label = L["Mob data kept"],
  tooltip = L["How long History keeps what each mob and node dropped (History > Mobs and the drop chances). Older sessions stay, without their mob data. /al stats shows how much it takes."],
  choices = {
    { value = 0, label = L["All"] },
    { value = 30, label = L["30 days"] },
    { value = 90, label = L["90 days"] },
    { value = 180, label = L["180 days"] },
    { value = 365, label = L["365 days"] },
  },
  confirm = function(v)
    local before = mobCutoff(v)
    if not (before and ns.History) then return nil end
    local n = 0
    for _, list in ipairs(historyLists()) do n = n + ns.History.dropMobs(list, before, true) end
    if n == 0 then return nil end
    return string.format(L["Delete the mob data of %d older sessions? The sessions stay. This can't be undone."], n)
  end,
  apply = function(v)
    local before = mobCutoff(v)
    if not (before and ns.History) then return end
    for _, list in ipairs(historyLists()) do ns.History.dropMobs(list, before) end
    refreshUI()
  end,
})

-- The options panel redraws its values (after a profile or preset change).
function Options.refreshPanel()
  local panel = ns.UI and ns.UI.OptionsPanel
  if panel and panel.refreshAll then panel.refreshAll() end
end

-- Exported for OptionsLook.lua.
Options.refreshUI = refreshUI
Options.applyWindowLook = applyWindowLook

ns.Options = Options
