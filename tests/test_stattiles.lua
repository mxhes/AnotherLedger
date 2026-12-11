local h = ...
local ns = h.load({ "Util.lua", "Money.lua", "Theme.lua", "Prices.lua", "Session.lua", "History.lua", "View.lua", "ViewZones.lua",
  "ViewTrade.lua", "StatTiles.lua", "UI/Header.lua", "UI/StatGrid.lua", "UI/Summary.lua" })
local ST, M, T = ns.StatTiles, ns.Money, ns.Theme
local DASH = "\226\128\148"
local SEP = " \194\183 "
local G = 10000

-- A session view the way View.build shapes it: items 456g, raw gold 120g,
-- rates over an hour and a quarter.
local function view(extra)
  local v = {
    kind = "session", rows = { { quantity = 3 }, { quantity = 5 }, { quantity = 40, isCurrency = true } },
    totals = { best = 456 * G, bestPerHour = 340 * G, unpriced = 0 },
    gold = { total = 120 * G, perHour = 40 * G },
    combined = { best = 576 * G, bestPerHour = 380 * G },
  }
  for k, x in pairs(extra or {}) do v[k] = x end
  return v
end

local NOW = 100000
local function session(extra)
  local s = { running = true, elapsedBase = 3600, runningSince = NOW - 720, items = {} }
  for k, x in pairs(extra or {}) do s[k] = x end
  return s
end

local function byKey(tiles)
  local out = {}
  for _, t in ipairs(tiles) do out[t.key] = t end
  return out
end

h.test("tiles: four tiles in reading order, labels in capitals", function()
  local t = ST.build(view(), session(), NOW)
  h.eq(#t, 4)
  h.eq({ t[1].key, t[2].key, t[3].key, t[4].key }, { "rate", "session", "total", "loot" })
  h.eq({ t[1].label, t[2].label, t[3].label, t[4].label }, { "GOLD/H", "SESSION", "TOTAL", "LOOT" })
end)

h.test("tiles: gold per hour is the Total row's rate, items and raw gold per hour under it", function()
  local t = byKey(ST.build(view(), session(), NOW))
  h.eq(t.rate.value.copper, 380 * G)
  h.eq(t.rate.value.rounded, 380 * G)
  h.eq(t.rate.valueColor, "gold")
  h.eq(t.rate.sub, "340g/h" .. SEP .. "40g/h raw")
  -- the rate is rounded to whole gold in the sub-line, like the History rows
  local u = byKey(ST.build(view({ totals = { best = 1, bestPerHour = 340 * G + 5000 }, combined = { best = 1, bestPerHour = 1 } }), session(), NOW))
  h.eq(u.rate.sub:sub(1, 7), "341g/h" .. SEP:sub(1, 1))
end)

h.test("tiles: no rate yet gives the em dash in the value and the sub-line", function()
  local v = view({ combined = { best = 5 * G }, totals = { best = 5 * G, unpriced = 0 }, gold = { total = 0 } })
  local t = byKey(ST.build(v, session(), NOW))
  h.eq(t.rate.value, { text = DASH })
  h.eq(t.rate.sub, DASH)
end)

h.test("tiles: without a Raw gold row the sub-lines follow the table (items only)", function()
  local saved = ns.Util.rawGold
  ns.Util.rawGold = function() return true, false end -- option "rawGold" = total
  local ok, err = pcall(function()
    local t = byKey(ST.build(view(), session(), NOW))
    h.eq(t.rate.sub, "340g/h")
    h.eq(t.total.sub, "456g")
    h.eq(t.total.value.copper, 576 * G) -- the Total still counts the raw gold
  end)
  ns.Util.rawGold = saved
  assert(ok, err)
end)

h.test("tiles: option raw gold off leaves nothing under Total (it equals the items)", function()
  local saved = ns.Util.rawGold
  ns.Util.rawGold = function() return false, false end
  local ok, err = pcall(function()
    local v = view({ noCombined = true, combined = { best = 456 * G, bestPerHour = 340 * G } })
    local t = byKey(ST.build(v, session(), NOW))
    h.eq(t.total.value.copper, 456 * G)
    h.eq(t.total.sub, "")
    h.eq(t.rate.sub, "340g/h")
  end)
  ns.Util.rawGold = saved
  assert(ok, err)
end)

h.test("tiles: total is the Total row's value, items and raw gold under it", function()
  local t = byKey(ST.build(view(), session(), NOW))
  h.eq(t.total.value.copper, 576 * G)
  h.eq(t.total.valueColor, "ink")
  h.eq(t.total.sub, "456g" .. SEP .. "120g raw")
end)

h.test("tiles: the session clock and its state", function()
  local t = byKey(ST.build(view(), session(), NOW))
  h.eq(t.session.value.text, "01:12:00") -- 3600 + 720 s, the header's format
  h.eq(t.session.state, "running")
  h.eq(t.session.sub, "\226\128\162 " .. ns.L["Running"])
  h.eq(t.session.subColor, "marketGood")
  local stoppedSession = session({ running = false, elapsedBase = 4320 })
  stoppedSession.runningSince = nil
  local stopped = byKey(ST.build(view(), stoppedSession, NOW))
  h.eq(stopped.session.value.text, "01:12:00")
  h.eq(stopped.session.state, "paused")
  h.eq(stopped.session.sub, ns.L["Paused"]); h.eq(stopped.session.subColor, "hint")
  local restSession = session({ resting = "city", elapsedBase = 60 })
  restSession.runningSince = nil
  local rest = byKey(ST.build(view(), restSession, NOW))
  h.eq(rest.session.state, "resting"); h.eq(rest.session.sub, ns.L["Resting"]); h.eq(rest.session.subColor, "hint")
  h.eq(rest.session.value.text, "00:01:00")
  local travel = byKey(ST.build(view(), session({ resting = "travel" }), NOW))
  h.eq(travel.session.state, "traveling"); h.eq(travel.session.sub, ns.L["Traveling"])
end)

h.test("tiles: a session without a clock yet shows zero, not an error", function()
  local t = byKey(ST.build(view(), {}, nil))
  h.eq(t.session.value.text, "00:00:00")
  h.eq(#ST.build(nil, nil, nil), 4)
end)

h.test("tiles: without a goal the fourth tile counts the looted items, currencies left out", function()
  local t = byKey(ST.build(view(), session(), NOW))
  h.eq(t.loot.value.text, "8") -- 3 + 5, not the 40 of the currency row
  h.eq(t.loot.sub, "")
  h.eq(t.goal, nil)
  h.eq(ST.itemCount(view()), 8)
  h.eq(ST.itemCount({}), 0)
end)

h.test("tiles: the item count is the filtered list, as the Items value is", function()
  local v = view({ rows = { { quantity = 2 } }, totals = { best = 1, bestPerHour = 1, filtered = true, unpriced = 0 } })
  h.eq(byKey(ST.build(v, session(), NOW)).loot.value.text, "2")
end)

h.test("tiles: the unpriced count sits under the item count", function()
  local v = view({ totals = { best = 456 * G, bestPerHour = 340 * G, unpriced = 3 } })
  h.eq(byKey(ST.build(v, session(), NOW)).loot.sub, "3" .. ns.L[" without AH price"])
end)

h.test("tiles: a goal replaces the item count: percent, bar and the target", function()
  local v = view({ goal = ns.View.goalProgress(250 * G, 500 * G) })
  local t = byKey(ST.build(v, session(), NOW))
  h.eq(t.loot, nil)
  h.eq(#ST.build(v, session(), NOW), 4)
  h.eq(t.goal.label, "GOAL")
  h.eq(t.goal.value.text, "50%")
  h.eq(t.goal.valueColor, "gold")
  h.eq(t.goal.bar, 0.5)
  h.eq(t.goal.sub, "of 500g")
end)

h.test("tiles: a reached goal says so, with a short percent for small tiles", function()
  local v = view({ goal = ns.View.goalProgress(900 * G, 500 * G) })
  local g = byKey(ST.build(v, session(), NOW)).goal
  h.eq(g.value.text, ns.L["Goal reached"])
  h.eq(g.value.short, "100%")
  h.eq(g.bar, 1)
end)

h.test("tiles: sub-lines follow the money format passed in", function()
  local t = byKey(ST.build(view(), session(), NOW, function(c) return "<" .. c .. ">" end))
  h.eq(t.rate.sub, "<" .. 340 * G .. ">/h" .. SEP .. "<" .. 40 * G .. ">/h raw")
end)

h.test("zoneText: the session's current zone, an em dash without one", function()
  h.eq(ST.zoneText({ at = { zone = "Waking Shores", sub = "Ruby Life Pools" } }), "Waking Shores")
  h.eq(ST.zoneText({}), DASH)
  h.eq(ST.zoneText({ at = {} }), DASH)
  h.eq(ST.zoneText(nil), DASH)
end)

-- ---------------------------------------------------------------------------
-- Best today

local DAY = 86400
local NOWDAY = os.time({ year = 2026, month = 12, day = 11, hour = 15, min = 0, sec = 0 })

local function entry(startedAt, elapsed, best, gold)
  return { startedAt = startedAt, elapsed = elapsed, gold = gold or 0, nItems = 1, vendor = best, ah = best, best = best,
    items = {} }
end

local function opts(extra)
  local o = { now = NOWDAY, dateFn = os.date, includeGold = true, questGold = true }
  for k, x in pairs(extra or {}) do o[k] = x end
  return o
end

h.test("bestSaved: the best rate among today's sessions only", function()
  local list = {
    entry(NOWDAY - 3600, 3600, 100 * G),            -- today, 100g/h
    entry(NOWDAY - 7200, 1800, 80 * G, 20 * G),    -- today, (80 + 20 raw) / 0.5 h = 200g/h
    entry(NOWDAY - DAY - 100, 3600, 900 * G),       -- yesterday: not counted
    entry(NOWDAY - 5 * DAY, 3600, 900 * G),
  }
  h.eq(ST.bestSaved(list, opts()), 200 * G)
  h.eq(ST.bestSaved(list, opts({ includeGold = false })), math.max(100 * G, 80 * G * 2))
end)

h.test("bestSaved: nothing today, a session under a minute and bad input give nil", function()
  h.eq(ST.bestSaved({ entry(NOWDAY - 3 * DAY, 3600, 100 * G) }, opts()), nil)
  h.eq(ST.bestSaved({ entry(NOWDAY - 600, 30, 100 * G) }, opts()), nil)
  h.eq(ST.bestSaved({}, opts()), nil)
  h.eq(ST.bestSaved(nil, opts()), nil)
  h.eq(ST.bestSaved({}, {}), nil)
  h.eq(ST.bestSaved({ { startedAt = NOWDAY } }, opts()), nil) -- not a valid entry
end)

h.test("bestSaved: quest gold follows its option", function()
  local e = entry(NOWDAY - 3600, 3600, 100 * G, 50 * G)
  e.questGold = 50 * G
  h.eq(ST.bestSaved({ e }, opts()), 150 * G)
  h.eq(ST.bestSaved({ e }, opts({ questGold = false })), 100 * G)
end)

h.test("bestSaved: kept until History changes, the day or an option does", function()
  local list = { entry(NOWDAY - 3600, 3600, 100 * G) }
  h.eq(ST.bestSaved(list, opts()), 100 * G)
  list[1].best = 500 * G -- an edit in place is not noticed ...
  h.eq(ST.bestSaved(list, opts()), 100 * G)
  ns.History.changed() -- ... until History says so
  h.eq(ST.bestSaved(list, opts()), 500 * G)
  h.eq(ST.bestSaved(list, opts({ includeGold = false })), 500 * G)
  h.eq(ST.bestSaved(list, opts({ now = NOWDAY + DAY })), nil) -- tomorrow it is yesterday's
end)

h.test("bestSaved: the ignore list takes an item's value off", function()
  local e = entry(NOWDAY - 3600, 3600, 100 * G)
  e.vendor, e.ah = 100 * G, 100 * G
  e.items = { [7] = { id = 7, qty = 1, price = { vendor = 40 * G, ah = 40 * G } } }
  h.eq(ST.bestSaved({ e }, opts()), 100 * G)
  h.eq(ST.bestSaved({ e }, opts({ ignored = { [7] = true } })), 60 * G)
end)

h.test("footer: the running session counts for best today; an em dash without any", function()
  local f = ST.footer(view(), { at = { zone = "Waking Shores" } }, 410 * G)
  h.eq(f.zone, "Waking Shores")
  h.eq(f.best.copper, 410 * G); h.eq(f.suffix, "/h")
  -- the running rate (380g/h) is lower: the saved one stays; higher: it wins
  h.eq(ST.footer(view({ combined = { best = 1, bestPerHour = 500 * G } }), {}, 410 * G).best.copper, 500 * G)
  h.eq(ST.footer(view(), {}, nil).best.copper, 380 * G)
  local none = ST.footer({ combined = { best = 0 } }, {}, nil)
  h.eq(none.best, { text = DASH }); h.eq(none.suffix, ""); h.eq(none.zone, DASH)
end)

-- ---------------------------------------------------------------------------
-- Sizes

h.test("heights: a small tile, the grid with and without the goal bar", function()
  local s = T.sizes
  h.eq(ST.tileHeight("grid"), 2 * s.statPadY + s.statLabelHeight + s.statValueHeight + s.statSubHeight)
  h.eq(ST.tileHeight("row"), 2 * s.statPadY + s.statValueSmallHeight + s.statLabelHeight)
  h.eq(ST.gridHeight("grid", false), 2 * ST.tileHeight("grid") + s.statGap)
  h.eq(ST.gridHeight("grid", true), ST.gridHeight("grid", false) + s.statGoalBar + s.statGoalBarGap)
  h.eq(ST.gridHeight("row", true), ST.tileHeight("row"))
  h.eq(ST.footerHeight("row"), ST.tileHeight("row") + s.statBarHeight)
  h.eq(ST.footerHeight("grid"), ST.gridHeight("grid", true) + s.statBarHeight)
  h.eq(ST.tileHeight("row") < ST.tileHeight("grid"), true)
end)

h.test("rects: two columns and two rows, or four small tiles in one row", function()
  local G2 = ns.UI.StatGrid
  local r = G2.rects("grid", 320, false)
  h.eq(#r, 4)
  local gap, th = T.sizes.statGap, ST.tileHeight("grid")
  h.eq(r[1], { x = 0, y = 0, w = 157, h = th })
  h.eq(r[2], { x = 157 + gap, y = 0, w = 320 - 157 - gap, h = th })
  h.eq(r[3].y, th + gap); h.eq(r[3].h, th)
  h.eq(r[4].x + r[4].w, 320)
  local withBar = G2.rects("grid", 320, true)
  h.eq(withBar[3].h, th + T.sizes.statGoalBar + T.sizes.statGoalBarGap)
  h.eq(withBar[1].h, th)
  local row = G2.rects("row", 322, true)
  h.eq(#row, 4)
  for i = 1, 4 do h.eq(row[i].y, 0); h.eq(row[i].h, ST.tileHeight("row")) end
  h.eq(row[4].x + row[4].w, 322)
  h.eq(row[2].x - (row[1].x + row[1].w), T.sizes.statGapSmall)
end)

-- ---------------------------------------------------------------------------
-- Summary: the tiles replace the table for the Session tab in Graphite only

h.test("Summary: the table stays unless skin Graphite shows the Session tab", function()
  local S = ns.UI.Summary
  local v = view()
  h.eq(S.useTiles(v), false)
  h.eq(S.tableLayout(v).rows, { "items", "gold", "total" })
  T.setStyle("statTiles", true)
  local ok, err = pcall(function()
    h.eq(S.useTiles(v), true)
    h.eq(S.useTiles(view({ kind = "history" })), false)
    h.eq(S.useTiles({ kind = "inventory", totals = {} }), false)
    h.eq(S.useTiles(nil), false)
    h.eq(S.tableLayout(view({ kind = "history" })).rows, { "items", "gold", "total" })
    h.eq(S.tableLayout(view({ kind = "history" })).height, 72)
  end)
  T.setStyle("statTiles", false)
  assert(ok, err)
end)

h.test("Summary: the tile layout keeps the notes line and the tooltip's rates", function()
  local S = ns.UI.Summary
  T.setStyle("statTiles", true)
  local ok, err = pcall(function()
    S.window.height = false
    local l = S.tableLayout(view())
    h.eq(l.tiles, "grid"); h.eq(l.rows, {}); h.eq(l.titles, false); h.eq(l.rates, true)
    h.eq(l.notes, false)
    h.eq(l.gridHeight, ST.gridHeight("grid", false))
    h.eq(l.height, l.gridHeight)
    h.eq(l.bar, T.sizes.statBarHeight)
    local n = S.tableLayout(view({ totals = { best = 1, unpriced = 2 } }))
    h.eq(n.notes, true); h.eq(n.height, n.gridHeight + T.sizes.footerNoteHeight)
    local g = S.tableLayout(view({ goal = ns.View.goalProgress(1, 10) }))
    h.eq(g.gridHeight, ST.gridHeight("grid", true))
    h.eq(S.notesText(view({ goal = ns.View.goalProgress(1, 10) })), ns.L["Goal "] .. "10%")
    -- the hover still has the vendor / AH split and the unpriced names
    local tip = S.tooltipLines(view({ totals = { best = 1, vendor = 1, ah = 2, unpriced = 1, unpricedNames = { "Ore x2" } } }))
    h.eq(#tip > 6, true)
  end)
  T.setStyle("statTiles", false)
  S.window.height = false
  assert(ok, err)
end)

h.test("Summary: two rows of tiles while the window keeps three list rows, else one row", function()
  local S = ns.UI.Summary
  T.setStyle("statTiles", true)
  local ok, err = pcall(function()
    local need = S.requiredWindowHeight("grid")
    h.eq(need, 2 * (T.sizes.padding + 4) + T.sizes.headerHeight + S.topBoxHeight(3) + 3 * T.sizes.rowHeight
      + ST.footerHeight("grid"))
    S.window.height, S.window.header = 520, false
    h.eq(S.tileMode(), "grid")
    S.window.height = need
    h.eq(S.tileMode(), "grid")
    S.window.height = need - 1
    h.eq(S.tileMode(), "row")
    h.eq(S.tableLayout(view()).tiles, "row")
    h.eq(S.tableLayout(view()).gridHeight, ST.tileHeight("row"))
    -- a taller header (the Daily farm row) needs a taller window
    S.window.height, S.window.header = need, T.sizes.headerHeight + 20
    h.eq(S.tileMode(), "row")
    S.window.height = need + 20
    h.eq(S.tileMode(), "grid")
    -- the default window shows two rows, even with the farm row
    S.window.height, S.window.header = ns.DB and 520 or 520, T.sizes.headerHeight + 20
    h.eq(S.tileMode(), "grid")
  end)
  T.setStyle("statTiles", false)
  S.window.height, S.window.header = false, false
  assert(ok, err)
end)

h.test("Summary: the minimum height stays the table's with the tiles (one row and the bar are lower)", function()
  local S = ns.UI.Summary
  local plain = S.requiredWindowHeight()
  h.eq(plain, 388)
  T.setStyle("topCards", true)
  local withCards = S.requiredWindowHeight()
  T.setStyle("statTiles", true)
  local ok, err = pcall(function()
    h.eq(S.requiredWindowHeight(), withCards) -- the tiles in one row + bar fit under the 72 px table
    h.eq(ST.footerHeight("row") <= 72, true)
  end)
  T.setStyle("statTiles", false); T.setStyle("topCards", false)
  assert(ok, err)
  h.eq(S.requiredWindowHeight(), 388)
end)

h.test("Theme: the tile fonts have a px size, the labels and values are semibold", function()
  for _, key in ipairs({ "statLabel", "statValue", "statValueSmall", "statSub", "statBar", "statBarBold" }) do
    h.eq(type(T.fonts[key]), "string", key)
    h.eq(type(T.fontPx[key]), "number", key)
  end
  h.eq(T.fontPx.statValue, 22); h.eq(T.fontPx.statLabel, 10); h.eq(T.fontPx.statSub, 11)
  h.eq(T.fontFiles.statValue, T.fontFiles.interSemiBold)
  h.eq(T.fontFiles.statBarBold, T.fontFiles.interSemiBold)
  h.eq(T.fontFiles.statSub, nil) -- the sub-line follows the skin's font
end)
