local h = ...
local ns = h.load({ "Util.lua", "Theme.lua", "View.lua", "ViewZones.lua", "ViewTrade.lua", "UI/FilterBar.lua" })
local F = ns.UI.FilterBar

h.test("parseMinGold", function()
  h.eq(F.parseMinGold(""), 0)
  h.eq(F.parseMinGold("   "), 0)
  h.eq(F.parseMinGold(nil), 0)
  h.eq(F.parseMinGold("abc"), 0)
  h.eq(F.parseMinGold("-5"), 0)
  h.eq(F.parseMinGold("nan"), 0)
  h.eq(F.parseMinGold("inf"), 0)
  h.eq(F.parseMinGold("5"), 50000)
  h.eq(F.parseMinGold(" 2.5 "), 25000)
  h.eq(F.parseMinGold("0"), 0)
  h.eq(F.parseMinGold("99999999999"), 10000000 * 10000)
end)

h.test("formatMinGold", function()
  h.eq(F.formatMinGold(0), "")
  h.eq(F.formatMinGold(nil), "")
  h.eq(F.formatMinGold(50000), "5")
  h.eq(F.formatMinGold(25000), "2.5")
  h.eq(F.formatMinGold(12345), "1.2345")
  h.eq(F.parseMinGold(F.formatMinGold(12345)), 12345)
end)

h.test("toggleQuality", function()
  local f = {}
  F.toggleQuality(f, 3)
  h.eq(f.qualities[3], false)
  h.eq(f.qualities[0], true)
  h.eq(f.qualities[7], true)
  F.toggleQuality(f, 3)
  h.eq(f.qualities[3], true)
  F.toggleQuality(f, 9)
  F.toggleQuality(f, -1)
  F.toggleQuality(f, 1.5)
  h.eq(f.qualities[9], nil)
  h.eq(f.qualities[-1], nil)
end)

h.test("sorts", function()
  h.eq(#F.SORTS, 4)
  h.eq(F.nextSort("ah"), "vendor")
  h.eq(F.nextSort("recent"), "ah")
  h.eq(F.nextSort("bogus"), "ah")
  h.eq(type(F.sortLabel("name")), "string")
  h.eq(F.sortLabel("bogus"), F.sortLabel("ah"))
end)

h.test("FilterBar.nextSort steps back with the third argument, wrapping around", function()
  local ZONES = { "ah", "perHour", "vendor", "name", "recent" }
  h.eq(F.nextSort("perHour", ZONES, true), "ah")
  h.eq(F.nextSort("ah", ZONES, true), "recent")
  h.eq(F.nextSort("recent", ZONES, true), "name")
  -- a left click after a right click returns to where it was
  for _, key in ipairs(ZONES) do
    h.eq(F.nextSort(F.nextSort(key, ZONES, true), ZONES), key)
  end
  -- a known sort the view does not offer shows as "ah": back goes before "ah"
  h.eq(F.nextSort("perHour", nil, true), F.SORTS[#F.SORTS])
  h.eq(F.nextSort("bogus", ZONES, true), "recent")
end)

h.test("isActive", function()
  h.eq(F.isActive({ filter = { qualities = nil, minValue = 0, search = "" } }), false)
  h.eq(F.isActive({ filter = { minValue = 1, search = "" } }), true)
  h.eq(F.isActive({}), false)
end)

h.test("repair fixes wrong-typed saved state in place", function()
  local db = { filter = "x", sort = 5 }
  F.repair(db)
  h.eq(type(db.filter), "table")
  h.eq(db.filter.qualities[0], true)
  h.eq(db.filter.qualities[7], true)
  h.eq(db.filter.minValue, 0)
  h.eq(db.filter.search, "")
  h.eq(db.sort, "ah")
  local f = { qualities = { [2] = false }, minValue = 5, search = "a" }
  local db2 = { filter = f, sort = "name" }
  F.repair(db2)
  h.eq(db2.filter, f)
  h.eq(f.qualities[2], false)
  h.eq(db2.sort, "name")
  h.eq(F.repair(nil), nil)
end)

h.test("FilterBar sort cycling respects the allowed sorts", function()
  local ZONES = { "ah", "perHour", "vendor", "name", "recent" }
  h.eq(F.nextSort("recent", ZONES), "ah")
  h.eq(F.nextSort("ah", ZONES), "perHour")
  h.eq(F.nextSort("perHour"), "vendor") -- shown as Value elsewhere: the next one follows it
  h.eq(F.nextSort("ah"), "vendor")
  h.eq(F.sortLabel("perHour"), F.sortLabel("ah"))
  h.eq(F.sortLabel("perHour", ZONES) ~= F.sortLabel("ah", ZONES), true)
  h.eq(F.repair({ sort = "perHour" }).sort, "perHour")
  h.eq(F.repair({ sort = "bogus" }).sort, "ah")
end)

h.test("FilterBar.qualityLabel counts the shown qualities, clear resets every filter", function()
  local f = { qualities = { [0] = true, true, true, true, true, true, true, true }, minValue = 0, search = "" }
  h.eq(F.qualityLabel(f), "Quality")
  F.toggleQuality(f, 0); F.toggleQuality(f, 1)
  h.eq(F.qualityLabel(f), "Quality 6/8")
  f.minValue, f.search = 50000, "ore"
  F.clear(f)
  h.eq(F.qualityLabel(f), "Quality")
  h.eq(f.minValue, 0); h.eq(f.search, "")
  h.eq(F.isActive({ filter = f }), false)
end)

h.test("FilterBar.setMinQuality: a preset shows that quality and better", function()
  local f = { qualities = {} }
  ns.UI.FilterBar.setMinQuality(f, 2)
  h.eq(f.qualities, { [0] = false, false, true, true, true, true, true, true })
  ns.UI.FilterBar.setMinQuality(f, 0)
  h.eq(ns.View.isFiltered(f), false)
  h.eq(#ns.UI.FilterBar.PRESETS, 5)
end)
