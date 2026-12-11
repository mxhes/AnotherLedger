local h = ...
local ns = h.load({ "Util.lua", "DB.lua" })
local DB = ns.DB

h.test("DB.defaults shape", function()
  local d = DB.defaults
  h.eq(d.version, 1)
  h.eq(d.cache, {})
  h.eq(d.settings, { keepSession = false, tsmSource = "DBMarket", alpha = 1, brightness = 1, priceSource = "auto", combatHide = false, historyLimit = 50, tradeLogDays = 90, minimapButton = true, mobDataDays = 0,
    lockWindow = false, snapToGrid = true, windowScale = 1, startHidden = false, defaultSort = "ah", goldDisplay = "full", coinIcons = true,
    rawGold = "row", countQuestGold = true, refreshSeconds = 30, staleHours = 12, ahCut = true, ahMinGain = 0, destroyMode = "always",
    alertGold = 0, alertSound = false,
    fontFace = "Interface\\AddOns\\AnotherLedger\\Media\\Fonts\\Inter-Regular.ttf", fontOutline = "none", fontShadow = true, fontSizeRows = 12, fontSizeTotals = 12, fontSizeTitles = 16,
    countCrafted = false, showCurrencies = true, hideWorthless = false, itemTooltipDrops = true, itemTooltipTrend = true, dailyFarm = true, dailyFarmMinutes = 20, dailyFarmLevel = false, zonePeriod = "all", showOnLoot = false, showInInstance = false, hideInCities = false, showTopFinds = true, compactDrops = 4, compactIcons = false, showIcons = true, followLoot = true, afkPause = false, sessionChat = false, resetNote = false, instanceSession = false,
    zoneSession = false, zoneSessionMinutes = 2, minSessionMinutes = 2, cityPause = true, travelPause = true,
    goalGold = 0, goalMinutes = 0, unitPrice = false, hideVendorTag = false, accountZones = true,
    showMarket = true, saleRateGood = 0.5, saleRateOk = 0.1, scanPrice = "market", scanReminder = true, soldHigh = 100, soldMedium = 10,
    skin = "graphite", skinBorder = "rounded", skinButtons = "flat", skinLines = "plain",
    skinListBox = true, skinTabs = "underline",
    colorPreset = "graphite", colorText = "ffffff", colorTitles = "e6ba66", colorHints = "9aa8bd", colorVendor = "e0e6f0",
    colorAuction = "80d1ff", colorDestroy = "b3b3b3", colorTipLabels = "ccbd9e", colorBackground = "1c2234",
    colorBorder = "3a4566", colorButtons = "232a40", colorSurface = "262d44" })
  h.eq(d.window, { point = "CENTER", x = 0, y = 0, width = 420, height = 440, hidden = false,
    compact = { width = 260, height = 210 } })
  h.eq(d.mode, "full")
  h.eq(d.filter.minValue, 0)
  h.eq(d.filter.search, "")
  h.eq(d.sort, "ah")
  h.eq(d.tab, "session")
  for q = 0, 7 do h.eq(d.filter.qualities[q], true) end
end)

h.test("applyDefaults(nil) is an equal, independent copy", function()
  local D = DB.defaults
  local r = DB.applyDefaults(nil, D)
  h.eq(r, D)
  r.settings.keepSession = true
  r.filter.qualities[3] = false
  r.cache.x = 1
  h.eq(D.settings.keepSession, false)
  h.eq(D.filter.qualities[3], true)
  h.eq(D.cache, {})
end)

h.test("applyDefaults handles non-table saved", function()
  h.eq(DB.applyDefaults("oops", DB.defaults), DB.defaults)
  h.eq(DB.applyDefaults(5, DB.defaults), DB.defaults)
end)

h.test("applyDefaults keeps saved values and fills the rest", function()
  local r = DB.applyDefaults({ settings = { keepSession = true } }, DB.defaults)
  h.eq(r.settings.keepSession, true)
  h.eq(r.settings.tsmSource, "DBMarket")
  h.eq(r.window.width, 420)
end)

h.test("applyDefaults replaces wrong-typed values", function()
  local r = DB.applyDefaults({ settings = "oops", window = { width = "x" }, sort = 5 }, DB.defaults)
  h.eq(r.settings, DB.defaults.settings)
  h.eq(r.window.width, 420)
  h.eq(r.sort, "ah")
end)

h.test("applyDefaults preserves unknown keys such as cache entries", function()
  local saved = { cache = { ["EU-1"] = { [2589] = { price = 5, seenAt = 9 } } }, extra = 7 }
  local r = DB.applyDefaults(saved, DB.defaults)
  h.eq(r.cache["EU-1"][2589].price, 5)
  h.eq(r.extra, 7)
  h.eq(r, saved)
end)

h.test("applyDefaults never mutates defaults and shares no tables", function()
  local D = DB.defaults
  local a = DB.applyDefaults({}, D)
  local b = DB.applyDefaults({}, D)
  h.eq(a.filter.qualities == b.filter.qualities, false)
  h.eq(a.filter.qualities == D.filter.qualities, false)
  a.filter.qualities[0] = false
  h.eq(b.filter.qualities[0], true)
  h.eq(D.filter.qualities[0], true)
  local r = DB.applyDefaults({ filter = { qualities = { [1] = false } } }, D)
  h.eq(r.filter.qualities[1], false)
  h.eq(r.filter.qualities[2], true)
  h.eq(D.filter.qualities[1], true)
end)

h.test("migration keeps account options", function()
  local db = { settings = { historyLimit = -1, accountZones = false, minimapButton = false, minimapAngle = 90, alpha = 0.5 } }
  ns.DB.migrateAccount(db)
  h.eq(db.account, { historyLimit = -1, accountZones = false, minimapButton = false })
  h.eq(db.minimapAngle, 90)
  h.eq(db.accountMigrated, true)
  db.settings.historyLimit = 7
  db.settings.minimapAngle = 1
  ns.DB.migrateAccount(db)
  h.eq(db.account.historyLimit, -1)
  h.eq(db.minimapAngle, 90)
end)

h.test("migration of a fresh install sets nothing but the flag", function()
  local db = { settings = {} }
  ns.DB.migrateAccount(db)
  h.eq(db.account, {})
  h.eq(db.minimapAngle, nil)
  h.eq(db.accountMigrated, true)
end)

h.test("migrateSettings turns the two raw gold checkboxes into the dropdown", function()
  local M = ns.DB.migrateSettings
  h.eq(M({ includeGold = true, showFooterGold = true }), { rawGold = "row" })
  h.eq(M({ includeGold = true, showFooterGold = false }), { rawGold = "total" })
  h.eq(M({ includeGold = false, showFooterGold = true }), { rawGold = "apart" })
  h.eq(M({ includeGold = false, showFooterGold = false }), { rawGold = "off" })
  h.eq(M({ includeGold = false }), { rawGold = "apart" }) -- the row was shown by default
  h.eq(M({ alpha = 0.5 }), { alpha = 0.5 }) -- a fresh profile keeps the default
  h.eq(M({ rawGold = "off", includeGold = true }), { rawGold = "off" }) -- already migrated
  h.eq(M(nil), nil)
end)
