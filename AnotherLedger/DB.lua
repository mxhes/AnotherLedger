local ADDON, ns = ...

local DB = {}

DB.defaults = {
  version = 1,
  cache = {},
  settings = {
    keepSession = false,
    tsmSource = "DBMarket",
    -- Options panel (see Options.lua): opacity 0..1 and brightness (1 = the
    -- theme color) of the window background / border, price source
    -- auto / tsm / auctionator, hide the window in combat.
    alpha = 1,
    brightness = 1,
    priceSource = "auto",
    -- AnotherLedger scan: the price that counts ("market" / "lowest") and the
    -- chat reminder when the last full scan is more than a day old.
    scanPrice = "market",
    scanReminder = true,
    combatHide = false,
    -- Past sessions kept in History: 0 = none, -1 = unlimited.
    historyLimit = 50,
    tradeLogDays = 90, -- account-wide: days the Trade log keeps each entry
    mobDataDays = 0, -- account-wide: days History keeps mob data (0 = all of it)
    -- Minimap button shown (account-wide like historyLimit, tradeLogDays,
    -- mobDataDays and accountZones: options with `account = true` are stored in
    -- AnotherLedgerDB.account; their defaults stay here. DB.migrateAccount
    -- moves only the three that existed before that table).
    minimapButton = true,
    lockWindow = false,
    snapToGrid = true,
    windowScale = 1,
    startHidden = false,
    defaultSort = "ah",
    goldDisplay = "full",
    -- The game's coin icons in place of the g / s / c letters.
    coinIcons = true,
    -- Raw gold (Util.rawGold): "row" (in Total and its own row), "total" (in
    -- Total only), "apart" (its own row, not in Total) or "off".
    rawGold = "row",
    -- Quest reward gold counts in the figures (Util.questGoldCounted).
    countQuestGold = true,
    refreshSeconds = 30,
    staleHours = 12,
    -- Value rules (Prices.best / Prices lookup rules): AH values after the
    -- 5% fee, the percent an AH value must beat vendor by (0 = any), and when
    -- destroy values count: always / any (a character of mine can) / self / never.
    ahCut = true,
    ahMinGain = 0,
    destroyMode = "always",
    alertGold = 0,
    alertSound = false,
    -- Crafted items and items received at a merchant / mailbox / trade / AH
    -- count as loot only with this on.
    countCrafted = false,
    showCurrencies = true,
    hideWorthless = false,
    itemTooltipDrops = true,
    itemTooltipTrend = true, -- price trend line in the game's item tooltips
    -- Daily farm strip and the minimum recorded time of a place it may pick.
    dailyFarm = true,
    dailyFarmMinutes = 20,
    -- The Daily farm only picks places whose map fits your level.
    dailyFarmLevel = false,
    -- History > Zones adds up this period of saved sessions: "today", "7",
    -- "30" or "all" (the switch of the sub-tab row, UI/RowSwitch.lua; not an
    -- option of the panel, but saved with the profile).
    zonePeriod = "all",
    -- Top finds block under the footer table.
    showTopFinds = true,
    -- Compact mode: how many last drops it lists (0..4).
    compactDrops = 4,
    compactIcons = false,
    -- Item icon at the left of each list row.
    showIcons = true,
    -- New loot scrolls the Session list to its row.
    followLoot = true,
    -- TSM region sale info under the item name and its level cutoffs: sale
    -- rate (0..1) for good / ok, average sold per day for high / medium.
    showMarket = true,
    saleRateGood = 0.5,
    saleRateOk = 0.1,
    soldHigh = 100,
    soldMedium = 10,
    -- Pause the clock while AFK; a new session per dungeon / raid visit.
    afkPause = false,
    -- The window shows itself on a session's first loot / in instances and
    -- hides while resting in a city.
    showOnLoot = false,
    showInInstance = false,
    hideInCities = false,
    -- Stop the clock (not the loot) while resting in a city or inn.
    cityPause = true,
    -- Stop the clock (not the loot) on flight paths.
    travelPause = true,
    -- A chat line with the length, place and worth of each saved session.
    sessionChat = false,
    resetNote = false,
    instanceSession = false,
    -- A new session per zone, after this many minutes in the new zone.
    zoneSession = false,
    zoneSessionMinutes = 2,
    -- A session shorter than this (minutes) continues instead of going to
    -- History on a zone / instance split or a login; 0 = off.
    minSessionMinutes = 2,
    -- Session goals: gold (best value + raw gold) and minutes; 0 = off.
    goalGold = 0,
    goalMinutes = 0,
    -- List rows show the value of one item instead of the stack.
    unitPrice = false,
    hideVendorTag = false, -- the Vendor source tag stays blank (the others show)
    -- History Zones and the Daily farm use the History of every character.
    accountZones = true,
    -- Font size in px of the list text, the totals and the section titles (applied live).
    -- Typeface: "default" (the WoW font) or a font file path; Inter, the
    -- Modern skin's font (Theme.fontFiles.inter), for new profiles.
    fontFace = "Interface\\AddOns\\AnotherLedger\\Media\\Fonts\\Inter-Regular.ttf",
    -- Outline ("none" / "OUTLINE" / "THICKOUTLINE") and shadow of all text.
    fontOutline = "none",
    fontShadow = true,
    fontSizeRows = 12,
    fontSizeTotals = 12,
    fontSizeTitles = 16,
    -- Colors ("rrggbb", Options COLOR_OPTIONS): text, titles / totals, hints,
    -- the Vendor / Auction / Destroy sources, tooltip labels, window background
    -- and border, button fill and surface fill (tiles, cards, bars). They match Theme.colors
    -- (the Graphite colors; tests/test_options.lua checks).
    -- Skin (Theme.skins) and its parts; new profiles start on Graphite with
    -- its font and the Graphite colors (profiles saved before keep what they
    -- have, Modern and Polaris included: DB.applyDefaults only fills missing
    -- keys, and every loaded profile has skin / colorPreset saved). The parts'
    -- and colors' defaults follow the chosen skin / preset (Options.defaultFor);
    -- the values below are only the fallback for a missing one.
    skin = "graphite",
    skinBorder = "rounded",
    skinButtons = "flat",
    skinLines = "plain",
    skinListBox = true,
    skinTabs = "underline",
    colorPreset = "graphite",
    colorText = "ececec",
    colorTitles = "f2b632",
    colorHints = "9aa0aa",
    colorVendor = "f2c14e",
    colorAuction = "8cc4ff",
    colorDestroy = "ff9b8f",
    colorTipLabels = "b8bdc6",
    colorBackground = "17181b",
    colorBorder = "3a3d44",
    colorButtons = "202227",
    colorSurface = "202227",
  },
  -- Account-wide options (Options.define `account = true`): { [key] = value }.
  account = {},
  -- The player's own color presets, shared by every profile (Options.lua):
  -- list of { name, base = a Theme.presets id, colors = { [color option] = "rrggbb" } }.
  colorPresets = {},
  -- Place of the own minimap button on the rim in degrees (0 = right,
  -- counter-clockwise; the default is bottom left).
  minimapAngle = 225,
  window = { point = "CENTER", x = 0, y = 0, width = 420, height = 440, hidden = false,
    compact = { width = 260, height = 210 } },
  mode = "full", -- layout: "full" (the ledger) or "compact" (the glance)
  filter = {
    qualities = { [0] = true, true, true, true, true, true, true, true },
    minValue = 0,
    search = "",
  },
  sort = "ah", -- sort of the item lists (Session, Bags, Bank)
  -- Views with their own sort (History Sessions / Zones): { ["history/zones"] = "perHour" }.
  sorts = {},
  tab = "session", -- last shown tab: session / bags / bank / history
  subtab = {}, -- last shown sub-tab per tab: { history = "sessions" / "zones" }
  tradePeriod = "30", -- the Trade tab's Items period: "7", "30" or "all"
  mobKind = "all", -- History > Mobs lists "all", only "mobs" or only "nodes"
  -- LibDBIcon's saved state (hide, minimapPos) when that library draws the
  -- minimap button (UI/Broker.lua).
  minimapIcon = {},
  -- The ignore list: { [itemID] = item name } (Core.ignoredItems).
  ignored = {},
  -- The keep list: { [itemID] = item name } (Core.keptItems): Bags and Bank
  -- split their total into kept and sellable.
  kept = {},
  -- The watch list: { [itemID] = item name } and { [lower case text] = text }
  -- (Core.watchedItems, Core.watchedNames): a sound and a screen line on loot.
  watched = {},
  watchedNames = {},
  -- Every character's net worth when last saved: { ["Name-Realm"] = { bags,
  -- bank, money, at } } (Worth.lua; copper).
  worth = {},
  -- Every character's History: { ["Name-Realm"] = list } (Core.linkHistory).
  histories = {},
  -- Destroy professions per character: { ["Name-Realm"] = { enchanting = true, ... } }
  -- (Core.noteProfessions; option Destroy values).
  professions = {},
}

-- Per-character defaults (AnotherLedgerCharDB): the last bank scan for the Bank tab.
-- `history` (finished sessions, newest first, see History.lua) is this
-- character's list in AnotherLedgerDB.histories while logged in; it is only
-- written here by versions before the account-wide History.
DB.charDefaults = {
  bank = { scannedAt = 0, items = {} },
  history = {},
}

local copy = ns.Util.copy

-- Once: the account-wide options and the minimap angle move out of the old
-- settings table (which profiles replace) to AnotherLedgerDB.account and
-- AnotherLedgerDB.minimapAngle, keeping the player's values.
local ACCOUNT_KEYS = { "historyLimit", "accountZones", "minimapButton" }
function DB.migrateAccount(db)
  if type(db) ~= "table" or db.accountMigrated == true then return end
  if type(db.account) ~= "table" then db.account = {} end
  local old = type(db.settings) == "table" and db.settings or {}
  for _, key in ipairs(ACCOUNT_KEYS) do
    if old[key] ~= nil and db.account[key] == nil then db.account[key] = old[key] end
  end
  if type(old.minimapAngle) == "number" then db.minimapAngle = old.minimapAngle end
  db.accountMigrated = true
end

-- Removed color presets (the brown "anotherledger", "tsm" TSM-style): a
-- profile on one becomes Graphite. Its single colors that still hold the old
-- preset's values are dropped (they follow the preset, so they turn
-- Graphite); a color the player edited on top of it is kept (the preset then
-- shows "(edited)"). Keys are the color options, values the old preset's colors.
DB.removedPresets = {
  anotherledger = {
    colorText = "ffffff", colorTitles = "ffd100", colorHints = "ada18c", colorVendor = "eddeb8",
    colorAuction = "80d1ff", colorDestroy = "b3b3b3", colorTipLabels = "ccbd9e",
    colorBackground = "261a0f", colorBorder = "8c6b3d", colorButtons = "1a120a", colorSurface = "362416",
  },
  tsm = {
    colorText = "ffffff", colorTitles = "f0b429", colorHints = "9aa5a8", colorVendor = "e6e6e6",
    colorAuction = "6cc4f0", colorDestroy = "b3b3b3", colorTipLabels = "ccbd9e",
    colorBackground = "192428", colorBorder = "3a4a50", colorButtons = "0a1519", colorSurface = "26363b",
  },
}
local function migratePreset(settings)
  local old = type(settings.colorPreset) == "string" and DB.removedPresets[settings.colorPreset]
  if not old then return end
  settings.colorPreset = "graphite"
  for key, was in pairs(old) do
    local v = settings[key]
    if type(v) == "string" and (v:match("^%s*#?(%x%x%x%x%x%x)%s*$") or ""):lower() == was then
      settings[key] = nil
    end
  end
end

-- The old checkboxes "Count raw gold" (includeGold) and "Show raw gold row"
-- (showFooterGold) of a profile's settings become the dropdown rawGold, with
-- the same footer; the old keys are dropped.
function DB.migrateSettings(settings)
  if type(settings) ~= "table" then return settings end
  local oldCounted, oldRow = settings.includeGold, settings.showFooterGold
  if settings.rawGold == nil and (type(oldCounted) == "boolean" or type(oldRow) == "boolean") then
    -- A missing checkbox was on (both defaulted to true).
    local counted, row = oldCounted ~= false, oldRow ~= false
    if counted then
      settings.rawGold = row and "row" or "total"
    else
      settings.rawGold = row and "apart" or "off"
    end
  end
  settings.includeGold, settings.showFooterGold = nil, nil
  migratePreset(settings)
  return settings
end

-- The player's own color presets (AnotherLedgerDB.colorPresets) that stood
-- on a removed preset stand on Graphite now (they keep their colors; one
-- they do not set comes from Graphite).
function DB.migratePresets(db)
  if type(db) ~= "table" or type(db.colorPresets) ~= "table" then return end
  for _, p in ipairs(db.colorPresets) do
    if type(p) == "table" and DB.removedPresets[p.base] then p.base = "graphite" end
  end
end

-- Fills missing keys of `saved` from `defaults` (recursively), replaces values
-- whose type differs from the default's, keeps unknown keys. Returns the table
-- to use; never mutates `defaults` and shares no tables with it.
function DB.applyDefaults(saved, defaults)
  if type(saved) ~= "table" then return copy(defaults) end
  for k, d in pairs(defaults) do
    local v = saved[k]
    if type(d) == "table" then
      if type(v) ~= "table" then
        saved[k] = copy(d)
      else
        DB.applyDefaults(v, d)
      end
    elseif type(v) ~= type(d) then
      saved[k] = d
    end
  end
  return saved
end

ns.DB = DB
