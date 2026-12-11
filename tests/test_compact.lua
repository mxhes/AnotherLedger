local h = ...
local ns = h.load({ "Util.lua", "Money.lua", "Theme.lua", "Tooltip.lua", "History.lua", "View.lua", "ViewZones.lua",
  "ViewTrade.lua", "Waypoint.lua", "UI/Rows.lua", "UI/DailyFarm.lua", "UI/Compact.lua" })
local C, T = ns.UI.Compact, ns.Theme
local S = T.sizes
local DASH = "\226\128\148"
local G = 10000

local function strip(on) T.setStyle("compactStrip", on) end

h.test("Theme: compactStrip is a skin-only flag, on in Graphite only", function()
  h.eq(T.style.compactStrip, false)
  h.eq(T.skin("graphite").compactStrip, true)
  for _, id in ipairs({ "modern", "blizzard", "classic", "forge", "slate" }) do h.eq(T.skin(id).compactStrip, nil, id) end
  h.eq(T.setStyle("compactStrip", true), true)
  h.eq(T.style.compactStrip, true)
  h.eq(T.setStyle("compactStrip", "yes"), false)
  strip(false)
end)

h.test("Compact.stripCells: gold per hour, total and the last 15 minutes in capitals", function()
  local cells = C.stripCells({ total = 456 * G, perHour = 380 * G, recent = 120 * G })
  h.eq({ cells[1].key, cells[2].key, cells[3].key }, { "rate", "total", "recent" })
  h.eq({ cells[1].label, cells[2].label, cells[3].label }, { "GOLD/H", "TOTAL", "15 MIN" })
  h.eq({ cells[1].color, cells[2].color, cells[3].color }, { "gold", "ink", "ink" })
  h.eq(cells[1].value.copper, 380 * G)
  h.eq(cells[1].value.rounded, ns.Money.roundRate(380 * G))
  h.eq(cells[2].value.copper, 456 * G)
  h.eq(cells[3].value.copper, 120 * G)
  -- the rate is rounded to whole copper like Compact.rateText
  h.eq(C.stripCells({ total = 5, perHour = 5000.4 })[1].value.copper, 5000)
end)

h.test("Compact.stripCells: an em dash without a rate, before 15 minutes, and a total of 0", function()
  local cells = C.stripCells({ total = 0 })
  h.eq(cells[1].value, { text = DASH })
  h.eq(cells[2].value.copper, 0)
  h.eq(cells[3].value, { text = DASH })
  -- nothing earned yet is a dash, like the rate text
  h.eq(C.stripCells({ total = 0, perHour = 0 })[1].value, { text = DASH })
  -- a quarter hour that earned nothing is a real 0
  h.eq(C.stripCells({ total = 0, perHour = 5, recent = 0 })[3].value.copper, 0)
end)

h.test("Compact.footerLeft: the Daily farm line when shown, else the zone", function()
  local farm = { best = { zone = "Zone", sub = "Hall", time = 600, value = 10 * G, perHour = 5 * G } }
  local kind, text = C.footerLeft({ zone = "Waking Shores" }, farm, function(f) return "label " .. f.best.zone end)
  h.eq({ kind, text }, { "farm", "label Zone" })
  h.eq({ C.footerLeft({ zone = "Waking Shores" }, nil) }, { "zone", "Waking Shores" })
  h.eq({ C.footerLeft({}, nil) }, { "zone", DASH })
  h.eq({ C.footerLeft({ zone = "" }, nil) }, { "zone", DASH })
  h.eq({ C.footerLeft(nil, nil) }, { "zone", DASH })
  -- the real label has the farm's rate
  local k, t = C.footerLeft({}, farm)
  h.eq(k, "farm"); h.eq(t:find("Zone", 1, true) ~= nil, true)
end)

h.test("Compact.goalText: Goal n% for the gold goal, else the minutes goal; Goal reached; none without", function()
  h.eq(C.goalText({ total = 5 }), nil)
  h.eq(C.goalText({ goal = nil, goalSeconds = nil, elapsed = 100 }), nil)
  h.eq(C.goalText({ goal = { value = 380, goal = 500 } }), "Goal 76%")
  h.eq(C.goalText({ goal = { value = 0, goal = 500 } }), "Goal 0%")
  h.eq(C.goalText({ goal = { value = 499, goal = 500 } }), "Goal 99%")
  h.eq(C.goalText({ goal = { value = 500, goal = 500 } }), "Goal reached")
  h.eq(C.goalText({ goal = { value = 900, goal = 500 } }), "Goal reached")
  -- the gold goal wins over the minutes goal
  h.eq(C.goalText({ goal = { value = 250, goal = 500 }, goalSeconds = 600, elapsed = 540 }), "Goal 50%")
  h.eq(C.goalText({ goalSeconds = 600, elapsed = 150 }), "Goal 25%")
  h.eq(C.goalText({ goalSeconds = 600, elapsed = 600 }), "Goal reached")
  h.eq(C.goalText({ goalSeconds = 600, elapsed = 6000 }), "Goal reached")
end)

h.test("Compact.hint: the goal target shows in Graphite only", function()
  local c = { elapsed = 100, total = 380 * G, items = 380 * G, gold = 0, goal = { value = 380 * G, goal = 500 * G } }
  local plain = ns.Tooltip.text(C.hint(c))
  local with = ns.Tooltip.text(C.hint(c, true))
  h.eq(plain:find("76%%") ~= nil, true)
  h.eq(plain:find(ns.Money.format(500 * G), 1, true), nil)
  h.eq(with:find("76%% of " .. ns.Money.format(500 * G):gsub("%p", "%%%0")) ~= nil, true)
end)

h.test("Compact.fit: three columns in the default window, at the minimum width, with four drops", function()
  local f = C.fit(S.compactWidth - 24, S.compactHeight - 24 - 28 - 4, 4)
  h.eq(f.cols, 3)
  h.eq(f.stripHeight, C.stripHeight())
  h.eq(f.lineY, f.stripHeight)
  h.eq(f.dropsTop, f.stripHeight + 1 + S.compactDropsGap)
  h.eq(f.rowHeight, S.compactChipRowHeight)
  -- the four drops and the bar fit under the strip
  h.eq(f.dropsTop + 4 * f.rowHeight + f.barHeight <= S.compactHeight - 24 - 28 - 4, true)
  -- the minimum width still has room for all three columns
  local min = C.fit(S.compactMinWidth - 24, S.compactHeight - 24 - 28 - 4, 4)
  h.eq(min.cols, 3)
  h.eq(3 * min.colW + 2 * S.compactColGap <= S.compactMinWidth - 24, true)
  h.eq(min.colW >= S.compactColMin, true)
end)

h.test("Compact.fit: the third column goes first by width, then the one-line strip", function()
  local height = 200
  local three = 3 * S.compactColMin + 2 * S.compactColGap
  local two = 2 * S.compactColMin + S.compactColGap
  h.eq(C.fit(three, height, 4).cols, 3)
  h.eq(C.fit(three - 1, height, 4).cols, 2)
  h.eq(C.fit(two, height, 4).cols, 2)
  h.eq(C.fit(two - 1, height, 4).cols, 1)
  h.eq(C.fit(2 * S.compactColMin, height, 4).cols, 1)
  h.eq(C.fit(2 * S.compactColMin - 1, height, 4).cols, 0)
  local f = C.fit(three - 1, height, 4)
  h.eq(f.colW, math.floor((three - 1 - S.compactColGap) / 2))
  h.eq(f.stripHeight, C.stripHeight())
end)

h.test("Compact.fit: too low for the columns gives the one-line strip, never fewer drops", function()
  local rest = 1 + S.compactDropsGap + 4 * S.compactChipRowHeight + S.compactBarHeight
  local need = C.stripHeight() + rest
  h.eq(C.fit(216, need, 4).cols, 3)
  local low = C.fit(216, need - 1, 4)
  h.eq(low.cols, 1)
  h.eq(low.stripHeight, C.lineHeight()); h.eq(low.lineY, C.lineHeight()); h.eq(low.colW, 216)
  h.eq(low.dropsTop, C.lineHeight() + 1 + S.compactDropsGap)
  h.eq(C.lineHeight() <= C.stripHeight(), true)
  -- too low even for the one line: no strip, the divider under the goal bar
  local none = C.fit(216, C.lineHeight() + rest - 1, 4)
  h.eq(none.cols, 0); h.eq(none.stripHeight, 0); h.eq(none.colW, 0)
  h.eq(none.lineY, S.compactGoalBarHeight)
  h.eq(none.dropsTop, S.compactGoalBarHeight + 1 + S.compactDropsGap)
  -- fewer drop rows leave room for the columns; none still keeps a row for the reason
  h.eq(C.fit(216, need - 1, 3).cols, 3)
  h.eq(C.fit(216, need - 3 * S.compactChipRowHeight, 0).cols, 3)
  h.eq(C.fit(216, need - 3 * S.compactChipRowHeight - 1, 0).cols, 1)
  -- the default window's body (210 - 2 * 12 - 28 - 4 = 154) keeps the columns, the minimum's
  -- (190: 134) the one line with four drops, and two drops give the columns back
  h.eq(C.fit(216, 154, 4).cols, 3)
  h.eq(C.fit(216, 134, 4).cols, 1)
  h.eq(C.fit(216, 134, 2).cols, 3)
  h.eq(C.fit(nil, nil, nil).cols, 0)
end)

h.test("Compact.requiredHeight: Graphite never lowers the minimum, the bar and rows are counted", function()
  strip(false)
  local classic = C.requiredHeight(4)
  h.eq(classic, 186)
  strip(true)
  h.eq(C.requiredHeight(4), S.compactMinHeight) -- the compact minimum, 190
  h.eq(C.requiredHeight(4) >= classic, true)
  for drops = 0, 4 do
    local need = 2 * (S.padding + 4) + S.headerRowHeight + S.padding / 2 + C.lineHeight() + 1 + S.compactDropsGap
      + math.max(drops, 1) * S.compactChipRowHeight + S.compactBarHeight
    h.eq(C.requiredHeight(drops) >= need, true, tostring(drops))
  end
  strip(false)
  h.eq(C.requiredHeight(0) < C.requiredHeight(4), true)
end)
