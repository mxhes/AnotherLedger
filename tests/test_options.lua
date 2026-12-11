local h = ...
local ns = h.load({ "Util.lua", "Money.lua", "Theme.lua", "Tooltip.lua", "DB.lua", "Sources/Sources.lua", "Sources/TSM.lua", "Sources/Auctionator.lua", "Sources/Scan.lua", "Options.lua", "OptionsLook.lua" })
local O = ns.Options

local function db(settings)
  return { settings = settings or {} }
end

h.test("Options: the built-in options are registered in panel order", function()
  local keys = {}
  for _, s in ipairs(O.list()) do keys[#keys + 1] = s.key end
  h.eq(keys, { "alpha", "brightness", "windowScale", "lockWindow", "snapToGrid", "showOnLoot", "showInInstance", "hideInCities", "startHidden", "combatHide",
    "keepSession", "countCrafted", "priceSource", "tsmSource", "scanPrice", "scanReminder", "showMarket", "saleRateGood", "saleRateOk",
    "soldHigh", "soldMedium", "refreshSeconds", "staleHours", "ahCut", "ahMinGain", "destroyMode", "defaultSort",
    "goldDisplay", "coinIcons", "rawGold", "countQuestGold",
    "sessionChat", "resetNote", "afkPause", "cityPause", "travelPause", "instanceSession", "zoneSession", "zoneSessionMinutes", "minSessionMinutes",
    "alertGold", "alertSound", "goalGold", "goalMinutes",
    "showCurrencies", "hideWorthless", "itemTooltipDrops", "itemTooltipTrend", "dailyFarm", "dailyFarmMinutes", "dailyFarmLevel", "accountZones", "showTopFinds", "compactDrops", "compactIcons",
    "showIcons", "unitPrice", "hideVendorTag", "ignoredItems", "keptItems", "watchedItems", "followLoot", "fontFace", "fontOutline", "fontShadow", "fontSizeRows", "fontSizeTotals",
    "fontSizeTitles", "minimapButton", "minimapReset",
    "exportHistory", "clearHistory", "historyLimit", "tradeLogDays", "mobDataDays",
    "skin", "skinBorder", "skinButtons", "skinLines", "skinListBox", "skinTabs",
    "colorPreset", "colorText", "colorTitles", "colorHints", "colorVendor", "colorAuction", "colorDestroy", "colorTipLabels",
    "colorBackground", "colorBorder", "colorButtons", "colorSurface", "resetColors", "deleteColorPreset" })
  -- every option but a button has its default in DB.defaults.settings
  for _, s in ipairs(O.list()) do
    if s.type ~= "button" and not s.get then h.eq(ns.DB.defaults.settings[s.key] ~= nil, true, s.key) end
    h.eq(O.HEIGHTS[s.type] ~= nil, true, s.key)
  end
end)

h.test("Options.normalize: scan price is market or lowest", function()
  local spec = O.spec("scanPrice")
  h.eq(O.normalize(spec, "lowest"), "lowest")
  h.eq(O.normalize(spec, "bogus"), "market")
  h.eq(ns.DB.defaults.settings.scanPrice, "market")
  h.eq(ns.DB.defaults.settings.scanReminder, true)
end)

h.test("Options.normalize: Trade log kept is 30, 90, 180 or 365 days, account-wide", function()
  local spec = O.spec("tradeLogDays")
  h.eq(spec.account, true)
  h.eq(O.normalize(spec, 180), 180)
  h.eq(O.normalize(spec, 7), 90)
  h.eq(ns.DB.defaults.settings.tradeLogDays, 90)
end)

h.test("Options.normalize: slider clamps and snaps, falls back to the default", function()
  local a = O.spec("alpha")
  h.eq(O.normalize(a, 0.5), 0.5)
  h.eq(O.normalize(a, 5), 1)
  h.eq(O.normalize(a, -1), 0)
  h.eq(O.normalize(a, 0.52), 0.5)
  h.eq(O.normalize(a, 0.3), 0.3)
  h.eq(O.normalize(a, "x"), 1)
  h.eq(O.normalize(a, 0 / 0), 1)
end)

h.test("Options.normalize: dropdown only takes a listed choice, checkbox a boolean", function()
  local p, c = O.spec("priceSource"), O.spec("combatHide")
  h.eq(O.normalize(p, "tsm"), "tsm")
  h.eq(O.normalize(p, "auctionator"), "auctionator")
  h.eq(O.normalize(p, "nope"), "auto")
  h.eq(O.normalize(p, nil), "auto")
  h.eq(O.normalize(c, true), true)
  h.eq(O.normalize(c, "yes"), false)
end)

h.test("Options.get / set store in db.settings and call apply", function()
  local applied
  local spec = O.spec("alpha")
  local old = spec.apply
  spec.apply = function(v) applied = v end
  local d = db({ alpha = 0.7 })
  h.eq(O.get(d, "alpha"), 0.7)
  h.eq(O.get(db(), "alpha"), 1) -- missing -> default
  h.eq(O.set(d, "alpha", 0.42), 0.4)
  h.eq(d.settings.alpha, 0.4)
  h.eq(applied, 0.4)
  h.eq(O.set(d, "nope", 1), nil)
  spec.apply = old
end)

h.test("Options.applyAll repairs invalid saved values", function()
  local d = db({ alpha = "bad", priceSource = "x", combatHide = 3 })
  O.applyAll(d)
  h.eq(d.settings.alpha, 1)
  h.eq(d.settings.priceSource, "auto")
  h.eq(d.settings.combatHide, false)
end)

h.test("Options.define: a new option is picked up and listed, redefining replaces", function()
  local n = #O.list()
  O.define({ key = "demoFlag", type = "checkbox", label = "Demo" })
  h.eq(#O.list(), n + 1)
  h.eq(O.spec("demoFlag").label, "Demo")
  O.define({ key = "demoFlag", type = "checkbox", label = "Demo 2" })
  h.eq(#O.list(), n + 1)
  h.eq(O.spec("demoFlag").label, "Demo 2")
  -- unknown types are rejected
  h.eq(pcall(O.define, { key = "bad", type = "knob", label = "x" }), false)
  -- remove the demo again
  table.remove(O.specs, #O.specs)
  O.byKey.demoFlag = nil
end)

h.test("Options.groupLayout: the heading first, the rows one above the other, a warning button apart", function()
  local specs = { { key = "a", type = "slider" }, { key = "b", type = "checkbox" }, { key = "c", type = "button", apart = true } }
  local G = O.groupLayout({ label = "Head", specs = specs })
  local y = O.HEIGHTS.header + O.GAP
  h.eq(G.tops.a, y)
  y = y + O.HEIGHTS.slider + O.GAP
  h.eq(G.tops.b, y)
  y = y + O.HEIGHTS.checkbox + O.GAP + O.APART_GAP
  h.eq(G.tops.c, y)
  h.eq(G.height, y + O.HEIGHTS.button)
  -- no heading, no room for one
  h.eq(O.groupLayout({ label = false, specs = { specs[1] } }).tops.a, 0)
  h.eq(O.groupLayout({ label = false, specs = {} }).height, 0)
end)

h.test("Options.balance: runs of neighbors, the tallest column as low as possible, the left one fuller on a tie", function()
  local B = O.balance
  h.eq(B({}, 2, 10).height, 0)
  h.eq(B({ 10 }, 2, 10).cols, { 1 })
  h.eq(B({ 10 }, 2, 10).heights, { 10, 0 })
  h.eq(B({ 100, 50, 50 }, 2, 10).cols, { 1, 2, 2 })
  h.eq(B({ 100, 50, 50 }, 2, 10).height, 110)
  h.eq(B({ 30, 30, 30 }, 2, 0).cols, { 1, 1, 2 })
  h.eq(B({ 50, 50 }, 2, 10).cols, { 1, 2 })
  h.eq(B({ 10, 20, 30 }, 1, 5).height, 10 + 20 + 30 + 2 * 5)
  h.eq(B({ 10, 20, 30 }, 3, 5).cols, { 1, 2, 3 })
  -- as good as trying every split of random pages
  local seed = 7
  local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return seed % n + 1 end
  for _ = 1, 40 do
    local heights = {}
    for i = 1, rnd(7) do heights[i] = rnd(120) end
    local function run(from, to)
      local sum = 0
      for i = from, to do sum = sum + heights[i] end
      return sum + 8 * math.max(0, to - from)
    end
    local best = run(1, #heights)
    for split = 0, #heights do
      best = math.min(best, math.max(split >= 1 and run(1, split) or 0, split < #heights and run(split + 1, #heights) or 0))
    end
    local got = B(heights, 2, 8)
    h.eq(got.height, best)
    -- the runs are contiguous and the left column comes first
    local last = 1
    for i = 1, #heights do h.eq(got.cols[i] >= last, true); last = got.cols[i] end
  end
end)

h.test("Options.pageLayout: a section never splits across columns; the order reads left column first", function()
  for _, page in ipairs(O.sections()) do
    local L = O.pageLayout(page.groups, 2)
    local last = 1
    local colHeight = { 0, 0 }
    for gi, group in ipairs(page.groups) do
      local place = L.groups[gi]
      h.eq(place.col >= last, true, page.id)
      last = place.col
      for _, spec in ipairs(group.specs) do h.eq(L.cols[spec.key], place.col, spec.key) end
      -- every row sits below its heading, inside the page
      local inner = O.groupLayout(group)
      for _, spec in ipairs(group.specs) do h.eq(L.tops[spec.key], place.top + inner.tops[spec.key], spec.key) end
      colHeight[place.col] = math.max(colHeight[place.col], place.top + inner.height)
    end
    h.eq(L.height, math.max(colHeight[1], colHeight[2]), page.id)
    -- two columns are lower than one
    if #page.groups > 1 then h.eq(L.height < O.pageLayout(page.groups, 1).height, true, page.id) end
  end
  -- Appearance: Skin and Fonts left, Colors right
  local look
  for _, s in ipairs(O.sections()) do if s.id == "look" then look = s end end
  local L = O.pageLayout(look.groups, 2)
  h.eq({ L.cols.skin, L.cols.fontFace, L.cols.colorPreset }, { 1, 1, 2 })
  h.eq(L.groups[3].top, 0)
end)

h.test("Options.normalize: text is trimmed and falls back when empty, tsmSource and the new ranges", function()
  local t = O.spec("tsmSource")
  h.eq(O.normalize(t, "  DBMinBuyout "), "DBMinBuyout")
  h.eq(O.normalize(t, "   "), "DBMarket")
  h.eq(O.normalize(t, 5), "DBMarket")
  h.eq(O.normalize(O.spec("windowScale"), 3), 1.5)
  h.eq(O.normalize(O.spec("refreshSeconds"), 7), 10)
  h.eq(O.normalize(O.spec("staleHours"), 100), 72)
  h.eq(O.normalize(O.spec("defaultSort"), "zzz"), "ah")
  h.eq(O.normalize(O.spec("goldDisplay"), "gold"), "gold")
  -- options with an Off (zeroText) have no "unlimited": empty or negative is Off
  h.eq(O.normalize(O.spec("alertGold"), -1), 0)
  h.eq(O.normalize(O.spec("goalMinutes"), O.parseNumber("")), 0)
  h.eq(O.valueText(O.spec("goalGold"), O.normalize(O.spec("goalGold"), -1)), "Off")
  h.eq(O.normalize(O.spec("soldHigh"), -1), -1) -- a cutoff never reached stays possible
end)

h.test("Options: TSM price is a dropdown that keeps any typed price", function()
  local t = O.spec("tsmSource")
  h.eq(t.type, "dropdown")
  h.eq(O.normalize(t, "  DBRecent "), "DBRecent")
  h.eq(O.normalize(t, "first(DBMinBuyout, DBMarket)"), "first(DBMinBuyout, DBMarket)")
  h.eq(O.normalize(t, ""), "DBMarket")
  h.eq(O.normalize(t, 5), "DBMarket")
  local saved = ns.db
  ns.db = db({ tsmSource = "DBMarket" })
  local values = {}
  for _, c in ipairs(O.choices(t)) do values[#values + 1] = c.value end
  h.eq(values, { "DBMarket", "DBMinBuyout", "DBRegionMarketAvg", "DBRecent", "DBHistorical", O.CUSTOM })
  ns.db = db({ tsmSource = "max(DBMarket, 100g)" })
  values = {}
  for _, c in ipairs(O.choices(t)) do values[#values + 1] = c.value end
  h.eq(values, { "DBMarket", "DBMinBuyout", "DBRegionMarketAvg", "DBRecent", "DBHistorical", "max(DBMarket, 100g)", O.CUSTOM })
  h.eq(O.valueText(t, "max(DBMarket, 100g)"), "max(DBMarket, 100g)")
  ns.db = saved
end)

h.test("Options.pick: Custom... asks for a TSM price and leaves the value until then", function()
  local saved, savedUI = ns.db, ns.UI
  local d = db({ tsmSource = "DBRecent" })
  ns.db = d
  local asked
  ns.UI = { Widgets = { prompt = function(text, accept, initial, fn) asked = { initial = initial, fn = fn } end } }
  h.eq(O.pick(d, "tsmSource", O.CUSTOM), "DBRecent")
  h.eq(d.settings.tsmSource, "DBRecent")
  h.eq(asked.initial, "DBRecent")
  asked.fn("  min(DBMarket, DBRecent) ")
  h.eq(d.settings.tsmSource, "min(DBMarket, DBRecent)")
  ns.db, ns.UI = saved, savedUI
end)

h.test("Options: daily farm is on by default with a 20 minute minimum (5..120)", function()
  h.eq(O.get(db(), "dailyFarm"), true)
  h.eq(O.get(db(), "dailyFarmMinutes"), 20)
  h.eq(O.normalize(O.spec("dailyFarmMinutes"), 500), 120)
  h.eq(O.normalize(O.spec("dailyFarmMinutes"), 1), 5)
  h.eq(O.normalize(O.spec("dailyFarmMinutes"), 23), 25)
end)

h.test("Options.applyAll skips buttons", function()
  local d = db({})
  O.applyAll(d)
  h.eq(d.settings.minimapReset, nil)
end)

h.test("Options.applyAll leaves unsaved colors and skin parts unsaved", function()
  local d = db({})
  O.applyAll(d)
  for key in pairs(O.colorTargets) do h.eq(d.settings[key], nil) end
  for key in pairs(O.skinTargets) do h.eq(d.settings[key], nil) end
  h.eq(d.settings.skin ~= nil, true) -- other options are stored
end)

h.test("Options: the window sliders cover 0..100 % (brightness 0..200 %)", function()
  local function range(key)
    local s = O.spec(key)
    return { s.min, s.max, s.type }
  end
  h.eq(range("alpha"), { 0, 1, "slider" })
  h.eq(range("brightness"), { 0, 2, "slider" })
  h.eq(O.normalize(O.spec("brightness"), 1.5), 1.5)
  h.eq(O.normalize(O.spec("alpha"), 0), 0)
  h.eq(O.valueText(O.spec("brightness"), 1.5), "150%")
end)

h.test("Options.valueText: formatter, choice label, plain value", function()
  h.eq(O.valueText(O.spec("alpha"), 0.35), "35%")
  h.eq(O.valueText(O.spec("priceSource"), "tsm"), "TSM (not loaded)")
  _G.TSM_API = {}
  h.eq(O.valueText(O.spec("priceSource"), "tsm"), "TSM")
  _G.TSM_API = nil
  h.eq(O.valueText({ type = "checkbox" }, true), "On")
  h.eq(O.valueText({ type = "checkbox" }, false), "Off")
end)

h.test("Options.buttonText: a choice's short text, else valueText", function()
  local spec = { type = "dropdown", choices = {
    { value = "auto", label = "Auto (A, then B, then C)", short = "Auto" },
    { value = "a", label = "A" },
  } }
  h.eq(O.buttonText(spec, "auto"), "Auto")
  h.eq(O.buttonText(spec, "a"), "A")
  h.eq(O.buttonText(O.spec("priceSource"), "auto"), "Auto")
  h.eq(O.buttonText(O.spec("alpha"), 0.35), "35%")
end)

h.test("Options: number option normalizes to a whole number, negatives mean unlimited", function()
  local s = O.spec("historyLimit")
  h.eq(s.type, "number")
  h.eq(O.normalize(s, 20), 20)
  h.eq(O.normalize(s, 0), 0)
  h.eq(O.normalize(s, 7.9), 7)
  h.eq(O.normalize(s, -5), -1)
  h.eq(O.normalize(s, "x"), 50)
  h.eq(O.normalize(s, 0 / 0), 50)
  h.eq(O.valueText(s, -1), "Unlimited")
  h.eq(O.valueText(s, 12), "12")
end)

h.test("Options.parseNumber: digits, empty / unlimited words, garbage", function()
  h.eq(O.parseNumber("25"), 25)
  h.eq(O.parseNumber("  0 "), 0)
  h.eq(O.parseNumber(""), -1)
  h.eq(O.parseNumber("Unlimited"), -1)
  h.eq(O.parseNumber("inf"), -1)
  h.eq(O.parseNumber("-1"), -1)
  h.eq(O.parseNumber("\226\136\158"), -1)
  h.eq(O.parseNumber("12x"), nil)
  h.eq(O.parseNumber("-4"), nil)
  h.eq(O.parseNumber(nil), nil)
end)

h.test("Options: historyLimit apply prunes the saved history", function()
  ns.History = { prune = function(list, v) list.pruned = v end }
  ns.chardb = { history = {} }
  O.set(db(), "historyLimit", 3)
  h.eq(ns.chardb.history.pruned, 3)
  ns.History, ns.chardb = nil, nil
end)

local PAGES = {
  { "window", { screen = "alpha brightness windowScale lockWindow snapToGrid",
    show = "showOnLoot showInInstance startHidden hideInCities combatHide",
    compact = "compactDrops compactIcons", minimap = "minimapButton minimapReset" },
    { "screen", "show", "compact", "minimap" } },
  { "session", { pauses = "afkPause cityPause travelPause",
    new = "instanceSession zoneSession zoneSessionMinutes minSessionMinutes keepSession",
    goals = "goalGold goalMinutes alertGold alertSound", ending = "sessionChat resetNote" },
    { "pauses", "new", "goals", "ending" } },
  { "gold", { counts = "rawGold countQuestGold countCrafted", value = "ahCut ahMinGain destroyMode" },
    { "counts", "value" } },
  { "sources", { sources = "priceSource tsmSource scanPrice scanReminder", fresh = "refreshSeconds staleHours",
    tsm = "showMarket saleRateGood saleRateOk soldHigh soldMedium" },
    { "sources", "fresh", "tsm" } },
  { "list", { rows = "showIcons unitPrice hideVendorTag hideWorthless showCurrencies showTopFinds followLoot defaultSort",
    money = "goldDisplay coinIcons", tooltips = "itemTooltipDrops itemTooltipTrend",
    items = "ignoredItems keptItems watchedItems" },
    { "rows", "money", "tooltips", "items" } },
  { "history", { daily = "dailyFarm dailyFarmMinutes dailyFarmLevel", zones = "accountZones",
    keep = "historyLimit tradeLogDays mobDataDays", export = "exportHistory", delete = "clearHistory" },
    { "daily", "zones", "keep", "export", "delete" } },
}

local function keysOf(specs)
  local keys = {}
  for _, s in ipairs(specs) do keys[#keys + 1] = s.key end
  return keys
end
local function words(text)
  local out = {}
  for w in text:gmatch("%S+") do out[#out + 1] = w end
  return out
end

h.test("Options.sections: the pages, their sections and the options in each, in order", function()
  local sections = O.sections()
  local ids = {}
  for _, s in ipairs(sections) do ids[#ids + 1] = s.id end
  h.eq(ids, { "window", "session", "gold", "sources", "list", "history", "look" }) -- no empty Other (Profiles is loaded elsewhere)
  for i, page in ipairs(PAGES) do
    local s = sections[i]
    h.eq(s.id, page[1])
    local groupIds = {}
    for gi, g in ipairs(s.groups) do
      groupIds[gi] = g.id
      h.eq(keysOf(g.specs), words(page[2][g.id]), page[1] .. "/" .. g.id)
      h.eq(type(g.label), "string", g.id)
    end
    h.eq(groupIds, page[3], page[1])
  end
  -- Appearance: Skin (and its parts), then Fonts, then Colors
  local look = sections[7]
  local groupIds = {}
  for gi, g in ipairs(look.groups) do groupIds[gi] = g.id end
  h.eq(groupIds, { "skin", "fonts", "colors" })
  h.eq(keysOf(look.groups[1].specs), { "skin", "skinBorder", "skinButtons", "skinLines", "skinTabs", "skinListBox" })
  h.eq(keysOf(look.groups[2].specs), { "fontFace", "fontOutline", "fontShadow", "fontSizeRows", "fontSizeTotals", "fontSizeTitles" })
  h.eq(look.groups[3].specs[1].key, "colorPreset")
  h.eq(look.groups[3].specs[#look.groups[3].specs].key, "deleteColorPreset")
end)

h.test("Options.sections: every option sits on one known page and in one of its sections", function()
  local seen, count = {}, 0
  local pageOf = {}
  for _, c in ipairs(O.CATEGORIES) do
    local known = {}
    for _, s in ipairs(c.sections) do known[s.id] = true; h.eq(#s.label > 0, true) end
    pageOf[c.id] = known
  end
  for _, s in ipairs(O.sections()) do
    local inGroups = 0
    for _, g in ipairs(s.groups) do
      for _, spec in ipairs(g.specs) do
        h.eq(seen[spec.key], nil, spec.key)
        seen[spec.key] = true
        inGroups = inGroups + 1
        h.eq(spec.category, s.id, spec.key)
        h.eq(pageOf[spec.category][spec.section], true, spec.key)
        h.eq(g.id, spec.section, spec.key)
      end
    end
    h.eq(#s.specs, inGroups, s.id)
    count = count + inGroups
  end
  h.eq(count, #O.list()) -- no option lost
  for _, s in ipairs(O.list()) do h.eq(seen[s.key], true, s.key) end
  -- a warning button is a button
  for _, s in ipairs(O.list()) do
    if s.warn or s.apart then h.eq(s.type, "button", s.key) end
  end
  h.eq(O.spec("clearHistory").warn, true)
end)

h.test("Options.sections: an option without a known category goes to Other", function()
  local spec = O.define({ key = "zzTest", type = "checkbox", label = "T" })
  local sections = O.sections()
  h.eq(sections[#sections].label, "Other")
  h.eq(sections[#sections].specs, { spec })
  h.eq(sections[#sections].groups[1].specs, { spec })
  h.eq(sections[#sections].groups[1].label, false) -- no heading
  -- a known page with an unknown section: a last "Other" section of that page
  local lost = O.define({ key = "zzLost", type = "checkbox", label = "T", category = "gold", section = "nope" })
  local gold = O.sections()[3]
  h.eq(gold.id, "gold")
  h.eq(gold.groups[#gold.groups].specs, { lost })
  h.eq(gold.groups[#gold.groups].label, "Other")
  for _, key in ipairs({ "zzTest", "zzLost" }) do
    for i, s in ipairs(O.specs) do if s.key == key then table.remove(O.specs, i) break end end
    O.byKey[key] = nil
  end
end)

h.test("Options: a shortened label keeps its full name as the tooltip title", function()
  for key, full in pairs({ afkPause = "Pause when AFK", goalGold = "Session goal (gold)", dailyFarmMinutes = "Daily farm: min. time",
      compactDrops = "Compact: last drops", accountZones = "Zones: all characters" }) do
    local spec = O.spec(key)
    h.eq(spec.title, full, key)
    h.eq(#spec.label < #full, true, key)
    h.eq(O.tooltip(spec).title, full, key)
  end
  h.eq(O.tooltip(O.spec("alpha")).title, "Opacity") -- no title: the label
end)

h.test("Options: Top finds and the Raw gold footer row show by default", function()
  h.eq(O.get(db(), "showTopFinds"), true)
  h.eq(O.get(db(), "rawGold"), "row")
end)

h.test("Options: compact mode shows 4 last drops by default (0..4)", function()
  h.eq(O.get(db(), "compactDrops"), 4)
  h.eq(O.normalize(O.spec("compactDrops"), 9), 4)
  h.eq(O.normalize(O.spec("compactDrops"), -1), 0)
end)

h.test("Options: the text sizes are dropdowns of px sizes", function()
  for key, range in pairs({ fontSizeRows = { 8, 18 }, fontSizeTotals = { 8, 18 }, fontSizeTitles = { 10, 24 } }) do
    local s = O.spec(key)
    h.eq(s.type, "dropdown")
    local c = O.choices(s)
    h.eq(#c, range[2] - range[1] + 1)
    h.eq(c[1], { value = range[1], label = range[1] .. " px" })
    h.eq(c[#c].value, range[2])
  end
  local rows = O.spec("fontSizeRows")
  h.eq(O.normalize(rows, 15), 15) -- a size saved by the old slider stays
  h.eq(O.normalize(rows, 30), 12) -- outside the list: the default
  h.eq(O.valueText(rows, 12), "12 px")
end)

h.test("Options: every option has a short label and a tooltip", function()
  for _, s in ipairs(O.list()) do
    h.eq(type(s.tooltip) == "string" and s.tooltip ~= "", true, s.key .. " tooltip")
    h.eq(#s.label <= 24, true, s.key .. " label is short: " .. s.label)
  end
end)

h.test("Options.tooltip: title, what it does, the default", function()
  local text = ns.Tooltip.text
  local lock = O.tooltip(O.spec("lockWindow"))
  h.eq(lock.title, "Lock window")
  h.eq(text(lock), "Lock window\nThe window can't be moved or resized.\nDefault: Off")
  h.eq(text(O.tooltip(O.spec("alpha"))):match("[^\n]+$"), "Default: 100%")
  h.eq(text(O.tooltip(O.spec("defaultSort"))):match("[^\n]+$"), "Default: Value")
  h.eq(text(O.tooltip(O.spec("fontSizeTitles"))):match("[^\n]+$"), "Default: 16 px")
  h.eq(text(O.tooltip(O.spec("alertGold"))):match("[^\n]+$"), "Default: Off")
  h.eq(text(O.tooltip(O.spec("historyLimit"))):match("[^\n]+$"), "Default: 50")
  -- a button has no default
  h.eq(text(O.tooltip(O.spec("exportHistory"))):find("Default", 1, true), nil)
  -- the description wraps, the default is a quiet note
  local ops = ns.Tooltip.render(lock)
  h.eq(ops[2].wrap, true)
  h.eq(ops[3].color, ns.Theme.colors.tipNote)
end)

h.test("Options: the sale rate and volume cutoffs stay in order", function()
  local d = db({ saleRateGood = 0.5, saleRateOk = 0.1, soldHigh = 100, soldMedium = 10 })
  ns.db = d
  O.set(d, "saleRateOk", 0.8) -- above "sells well": that one follows
  h.eq(d.settings.saleRateGood, 0.8)
  O.set(d, "saleRateGood", 0.3) -- below "sells okay": that one follows
  h.eq(d.settings.saleRateOk, 0.3)
  O.set(d, "soldMedium", 200)
  h.eq(d.settings.soldHigh, 200)
  O.set(d, "soldHigh", -1) -- empty = never High volume: Medium stays free
  h.eq(d.settings.soldMedium, 200)
  ns.db = nil
end)

h.test("Options: color defaults match the theme colors they set", function()
  for _, o in ipairs(O.COLOR_OPTIONS) do
    local default = O.defaultFor(o[1])
    for _, key in ipairs(o[4]) do
      h.eq(ns.Theme.colorToHex(ns.Theme.colors[key]), default, o[1] .. " -> " .. key)
    end
  end
end)

h.test("Options: default colors (Graphite) are soft white text, gold vendor, blue AH, red destroy", function()
  local d = function(k) return O.defaultFor(k) end
  h.eq(d("colorText"), "ececec")
  h.eq(d("colorVendor"), "f2c14e")
  h.eq(d("colorAuction"), "8cc4ff")
  h.eq(d("colorDestroy"), "ff9b8f")
  h.eq(d("colorSurface"), "202227")
  -- the saved defaults are the Graphite preset's colors
  for _, o in ipairs(O.COLOR_OPTIONS) do
    h.eq(ns.DB.defaults.settings[o[1]], ns.Theme.preset("graphite").colors[o[4][1]], o[1])
  end
  h.eq(ns.Theme.colors.tipValue, { 1, 1, 1, 1 })
end)

h.test("Options.normalize: a color takes rrggbb (any case, # allowed), else the default", function()
  local spec = O.spec("colorVendor")
  h.eq(O.normalize(spec, "FF8000"), "ff8000")
  h.eq(O.normalize(spec, " #00aaFF "), "00aaff")
  for _, bad in ipairs({ "fff", "zzzzzz", "ff80001", 5, false }) do
    h.eq(O.normalize(spec, bad), "f2c14e", tostring(bad))
  end
  h.eq(O.valueText(spec, "ff8000"), "#FF8000")
end)

h.test("Options.set on a color changes the theme color in place, alpha kept", function()
  local db = { settings = {} }
  local panel = ns.Theme.colors.panelTint
  local alpha = panel[4]
  O.set(db, "colorBackground", "ff0000")
  h.eq(ns.Theme.colors.panelTint == panel, true)
  h.eq({ panel[1], panel[2], panel[3], panel[4] }, { 1, 0, 0, alpha })
  O.set(db, "colorText", "000000")
  h.eq(ns.Theme.colors.ink[1], 0)
  h.eq(ns.Theme.colors.buttonText[1], 0)
  local saved = ns.db
  ns.db = db
  O.spec("resetColors").action()
  ns.db = saved
  h.eq(db.settings.colorBackground, "17181b") -- Graphite, the default preset
  h.eq(ns.Theme.colorToHex(ns.Theme.colors.ink), "ececec")
end)

-- Color presets ---------------------------------------------------------------

local function hex(key) return ns.Theme.colorToHex(ns.Theme.colors[key]) end
local function presetHex(id, key) return ns.Theme.preset(id).colors[key] end

h.test("colorPreset is the first color option of Look: four presets and Save as preset", function()
  local first
  for _, s in ipairs(O.list()) do
    if s.category == "look" and s.key:match("^color") then first = s; break end
  end
  h.eq(first.key, "colorPreset")
  h.eq(first.type, "dropdown")
  local values = {}
  for _, c in ipairs(O.choices(first)) do values[#values + 1] = c.value end
  h.eq(values, { "graphite", "blizzard", "midnight", "polaris", O.CUSTOM })
  h.eq(#first.label <= 24, true)
  h.eq(O.defaultFor("colorPreset"), "graphite")
  -- The save entry is never a stored value; the removed Parchment neither.
  h.eq(O.normalize(first, O.CUSTOM), "graphite")
  h.eq(O.normalize(first, "parchment"), "graphite")
  -- the removed AnotherLedger preset reads as Graphite
  h.eq(O.normalize(first, "anotherledger"), "graphite"); h.eq(O.normalize(first, "tsm"), "graphite")
  h.eq(ns.Theme.preset("anotherledger"), nil)
end)

h.test("picking a preset writes the 11 colors", function()
  local d = db()
  ns.db = d
  O.pick(d, "colorPreset", "midnight")
  for _, o in ipairs(O.COLOR_OPTIONS) do
    h.eq(d.settings[o[1]], presetHex("midnight", o[4][1]), o[1])
  end
  h.eq(hex("panelTint"), presetHex("midnight", "panelTint"))
  h.eq(hex("divider"), presetHex("midnight", "divider"))
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("own color preset: saved from the current colors, listed, picked back", function()
  local d = db()
  ns.db = d
  O.pick(d, "colorPreset", "midnight")
  O.pick(d, "colorText", "123456")
  h.eq(O.saveColorPreset(d, "  Mine  "), "user:Mine")
  h.eq(d.settings.colorPreset, "user:Mine")
  h.eq(d.colorPresets[1].base, "midnight")
  h.eq(d.colorPresets[1].colors.colorText, "123456")
  h.eq(O.presetEdited(d.settings), false)
  h.eq(O.valueText(O.spec("colorPreset"), "user:Mine"), "Mine")
  h.eq(hex("ink"), "123456")
  -- listed after the built-in ones, before the save entry
  local values = {}
  for _, c in ipairs(O.choices(O.spec("colorPreset"))) do values[#values + 1] = c.value end
  h.eq(values, { "graphite", "blizzard", "midnight", "polaris", "user:Mine", O.CUSTOM })
  -- another preset, then back: the own colors on the base's other colors
  O.pick(d, "colorPreset", "midnight")
  h.eq(d.settings.colorText, presetHex("midnight", "ink"))
  O.pick(d, "colorPreset", "user:Mine")
  h.eq(d.settings.colorText, "123456")
  h.eq(d.settings.colorBackground, presetHex("midnight", "panelTint"))
  h.eq(hex("divider"), presetHex("midnight", "divider"))
  h.eq(hex("ink"), "123456")
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("own color preset: names are checked, a taken one needs replace", function()
  local d = db()
  ns.db = d
  h.eq(select(2, O.saveColorPreset(d, "   ")), "Enter a name.")
  h.eq(select(2, O.saveColorPreset(d, string.rep("x", 33))), "The name is too long.")
  h.eq(select(2, O.saveColorPreset(d, "midnight")), "A built-in color preset has this name.")
  h.eq(select(2, O.saveColorPreset(d, "Midnight")), "A built-in color preset has this name.")
  h.eq(O.saveColorPreset(d, "Mine"), "user:Mine")
  O.pick(d, "colorText", "abcdef")
  local id, err, taken = O.saveColorPreset(d, "MINE")
  h.eq(id, nil)
  h.eq(err, "exists")
  h.eq(taken, "Mine")
  h.eq(O.saveColorPreset(d, "MINE", true), "user:Mine")
  h.eq(#d.colorPresets, 1)
  h.eq(d.colorPresets[1].colors.colorText, "abcdef")
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("own color preset: delete keeps every profile's colors", function()
  local d = db()
  d.profiles = { Default = d.settings, Other = { colorPreset = "user:Mine" } }
  ns.db = d
  O.pick(d, "colorPreset", "blizzard")
  O.pick(d, "colorBorder", "112233")
  O.saveColorPreset(d, "Mine")
  h.eq(select(2, O.deleteColorPreset("blizzard")), "Pick one of your own color presets first.")
  h.eq(O.deleteColorPreset("user:Mine"), true)
  h.eq(#d.colorPresets, 0)
  h.eq(d.settings.colorPreset, "blizzard")
  h.eq(d.settings.colorBorder, "112233")
  h.eq(d.profiles.Other.colorPreset, "blizzard")
  h.eq(d.profiles.Other.colorBorder, "112233")
  h.eq(d.profiles.Other.colorText, presetHex("blizzard", "ink"))
  h.eq(O.presetEdited(d.settings), true)
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("Save as preset opens a name prompt and stores nothing itself", function()
  local d = db()
  ns.db = d
  local asked, savedUI = nil, ns.UI
  ns.UI = { Widgets = { prompt = function(text, accept, initial, fn) asked = fn end } }
  h.eq(O.pick(d, "colorPreset", O.CUSTOM), "graphite")
  h.eq(d.settings.colorPreset, nil)
  asked("Night")
  h.eq(d.settings.colorPreset, "user:Night")
  ns.UI = savedUI
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("applyAll keeps tweaks over preset", function()
  local d = db({ colorPreset = "midnight", colorText = "ff0000" })
  ns.db = d
  O.applyAll(d)
  h.eq(hex("ink"), "ff0000")
  h.eq(hex("panelTint"), presetHex("midnight", "panelTint"))
  h.eq(hex("divider"), presetHex("midnight", "divider"))
  h.eq(d.settings.colorText, "ff0000")
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("edited marker after a color tweak", function()
  local d = db()
  ns.db = d
  local spec = O.spec("colorPreset")
  O.pick(d, "colorPreset", "midnight")
  h.eq(O.valueText(spec, "midnight"), "Midnight")
  O.set(d, "colorText", "ff0000")
  h.eq(O.valueText(spec, "midnight"), "Midnight (edited)")
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("color default is the active preset's color", function()
  local d = db()
  ns.db = d
  O.pick(d, "colorPreset", "midnight")
  h.eq(O.defaultFor("colorBackground"), presetHex("midnight", "panelTint"))
  h.eq(O.defaultFor("colorBackground", { colorPreset = "midnight" }), presetHex("midnight", "panelTint"))
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("Reset colors goes back to the chosen preset's colors", function()
  local d = db()
  ns.db = d
  O.pick(d, "colorPreset", "midnight")
  O.pick(d, "colorText", "123456")
  h.eq(O.presetEdited(d.settings), true)
  O.spec("resetColors").action()
  h.eq(d.settings.colorPreset, "midnight")
  h.eq(d.settings.colorText, presetHex("midnight", "ink"))
  h.eq(O.presetEdited(d.settings), false)
  h.eq(hex("panelTint"), presetHex("midnight", "panelTint"))
  O.pick(d, "colorPreset", "graphite")
  ns.db = nil
end)

h.test("raw gold is one dropdown: counted in Total and its own row, each on or off", function()
  h.eq(O.spec("rawGold").type, "dropdown")
  h.eq(O.spec("includeGold"), nil)
  h.eq(O.spec("showFooterGold"), nil)
  local values = {}
  for _, c in ipairs(O.choices(O.spec("rawGold"))) do values[#values + 1] = c.value end
  h.eq(values, { "row", "total", "apart", "off" })
end)

h.test("tooltip titles and notes are not tied to the panel colors", function()
  for _, o in ipairs(O.COLOR_OPTIONS) do
    for _, key in ipairs(o[4]) do
      if o[1] ~= "colorTipLabels" then h.eq(key:sub(1, 3) ~= "tip", true, o[1] .. " -> " .. key) end
    end
  end
end)

h.test("account options read and write db.account", function()
  local d = db()
  for _, key in ipairs({ "historyLimit", "accountZones", "minimapButton" }) do
    h.eq(O.spec(key).account, true, key)
  end
  O.set(d, "historyLimit", -1)
  h.eq(d.account.historyLimit, -1)
  h.eq(d.settings.historyLimit, nil)
  h.eq(O.get(d, "historyLimit"), -1)
  h.eq(O.get(db(), "accountZones"), true) -- default without db.account
end)

h.test("Options.inactive: price options without their addon say why", function()
  h.eq(type(O.inactive(O.spec("tsmSource"))), "string")
  h.eq(type(O.inactive(O.spec("showMarket"))), "string")
  h.eq(type(O.inactive(O.spec("destroyMode"))), "string")
  h.eq(O.inactive(O.spec("scanReminder")), nil)
  h.eq(O.inactive(O.spec("priceSource")), nil)
  _G.Auctionator = { API = {} }
  h.eq(O.inactive(O.spec("destroyMode")), nil)
  h.eq(type(O.inactive(O.spec("scanReminder"))), "string")
  h.eq(type(O.inactive(O.spec("saleRateGood"))), "string")
  _G.Auctionator = nil
  h.eq(O.inactive({ inactive = function() error("x") end }), nil)
  h.eq(O.inactive({ inactive = function() return "" end }), nil)
  local warned = false
  for _, line in ipairs(O.tooltip(O.spec("tsmSource")).lines) do
    if line.kind == "warn" then warned = true end
  end
  h.eq(warned, true)
end)

h.test("skin options: picking a skin writes its parts and is not edited", function()
  local saved = ns.db
  ns.db = db()
  O.pick(ns.db, "skin", "forge")
  h.eq(O.get(ns.db, "skinBorder"), "bevel"); h.eq(O.get(ns.db, "skinLines"), "groove")
  h.eq(O.get(ns.db, "skinListBox"), true)
  h.eq(O.skinEdited(ns.db.settings), false)
  O.pick(ns.db, "skinButtons", "flat")
  h.eq(O.skinEdited(ns.db.settings), true)
  h.eq(O.valueText(O.spec("skin"), "forge"):find("Forge", 1, true) ~= nil, true)
  ns.db = saved
end)

h.test("skin options: bad saved values fall back to the skin's part", function()
  local saved = ns.db
  ns.db = db({ skin = "slate", skinBorder = "wavy", skinListBox = "yes" })
  h.eq(O.get(ns.db, "skinBorder"), "thin")
  h.eq(O.get(ns.db, "skinListBox"), false)
  ns.db.settings.skin = "nope"
  h.eq(O.get(ns.db, "skin"), "graphite"); h.eq(O.get(ns.db, "skinBorder"), "rounded")
  h.eq(O.get(ns.db, "skinTabs"), "underline")
  ns.db = saved
end)

h.test("skin options: a saved Gilded skin (removed) loads as Classic", function()
  local saved = ns.db
  ns.db = db({ skin = "gilded", skinBorder = "gilded", skinLines = "dotted" })
  h.eq(O.get(ns.db, "skin"), "classic")
  h.eq(O.get(ns.db, "skinBorder"), "round")
  h.eq(O.get(ns.db, "skinButtons"), "bronze")
  h.eq(O.get(ns.db, "skinLines"), "dotted") -- a part of its own, kept
  h.eq(ns.Theme.skin("gilded").id, "classic")
  for _, s in ipairs(ns.Theme.skins) do h.eq(s.id ~= "gilded", true) end
  ns.db = saved
end)

h.test("skin options: applying a part sets Theme.style", function()
  local d = db()
  O.set(d, "skinButtons", "raised")
  h.eq(ns.Theme.style.buttons, "raised")
  O.set(d, "skinButtons", "bronze")
  h.eq(ns.Theme.style.buttons, "bronze")
  -- No textured backgrounds yet: no Background option.
  h.eq(O.byKey.skinBackground, nil)
end)
