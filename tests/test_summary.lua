local h = ...
local ns = h.load({ "Util.lua", "Money.lua", "Theme.lua", "View.lua", "ViewZones.lua", "ViewTrade.lua", "UI/Summary.lua" })
local S = ns.UI.Summary
local M = ns.Money

h.test("rateText: money per hour, em dash without a rate", function()
  h.eq(S.rateText(5000, M.format), "50s") -- the column title says per hour
  h.eq(S.rateText(nil, M.format), "\226\128\148")
  h.eq(S.rateText(nil), "\226\128\148")
  h.eq(S.rateText(5000), M.formatColored(5000, ns.Theme.colors))
end)

h.test("topLines", function()
  h.eq(#S.topLines({}), 0)
  h.eq(#S.topLines(nil), 0)
  local l = S.topLines({ { name = "Ore", quantity = 4, value = 500, quality = 2 } })
  h.eq(#l, 1)
  h.eq(l[1].name, "Ore")
  h.eq(l[1].qty, "x4")
  h.eq(l[1].value, M.formatColored(500, ns.Theme.colors))
  h.eq(S.topLines({ { name = "Ore", quantity = 4, value = 500 } }, M.format)[1].value, M.format(500))
  h.eq(l[1].quality, 2)
end)

h.test("topBoxHeight", function()
  h.eq(S.topBoxHeight(0), 0)
  h.eq(S.topBoxHeight(nil), 0)
  local T = ns.Theme.sizes
  h.eq(S.topBoxHeight(1), T.topHeaderHeight + T.topRowHeight + T.padding / 2 + T.dividerHeight)
  h.eq(S.topBoxHeight(3), T.topHeaderHeight + 3 * T.topRowHeight + T.padding / 2 + T.dividerHeight)
  h.eq(S.topBoxHeight(3), 22 + 3 * 20 + 4 + 2)
  h.eq(S.topBoxHeight(5), S.topBoxHeight(3))
end)

h.test("minHeight leaves the list at least four rows beside a full Top finds block", function()
  local T = ns.Theme.sizes
  h.eq(T.minListRows, 4)
  h.eq(S.requiredWindowHeight(), 24 + 84 + 88 + 4 * 30 + 72)
  h.eq(T.minHeight >= S.requiredWindowHeight(), true)
  h.eq(T.minHeight, 388)
  h.eq(T.footerHeight, 72)
end)

h.test("topLines carries a tooltip link when Rows is loaded", function()
  local rows = { { name = "A", quantity = 1, value = 5, quality = 1, id = 7, link = "L" } }
  h.eq(S.topLines(rows)[1].tooltipLink, nil) -- test namespace has no Rows
  ns.UI.Rows = { tooltipLink = function(r) return r.link end, iconOf = function(r) return r.id * 10 end }
  h.eq(S.topLines(rows)[1].tooltipLink, "L")
  h.eq(S.topLines(rows)[1].icon, 70)
  ns.UI.Rows = nil
end)

h.test("topLines carries the source of the counted value for the cards' chips", function()
  local rows = { { name = "A", quantity = 1, value = 5, bestKind = "ah" },
    { name = "B", quantity = 1, value = 4, bestKind = "vendor" }, { name = "C", quantity = 1, value = 3 } }
  local l = S.topLines(rows)
  h.eq(l[1].source, "ah"); h.eq(l[2].source, "vendor"); h.eq(l[3].source, nil)
  h.eq(l[1].hideTag, false); h.eq(l[2].hideTag, false)
  local saved = ns.Util.setting
  ns.Util.setting = function(key, default) if key == "hideVendorTag" then return true end return default end
  l = S.topLines(rows)
  ns.Util.setting = saved
  h.eq(l[1].hideTag, false); h.eq(l[2].hideTag, true) -- only the vendor chip hides
end)

h.test("topBoxHeight with Top finds cards (skin Graphite): slim cards with a gap", function()
  local T = ns.Theme
  local plain = S.topBoxHeight(3)
  T.setStyle("topCards", true)
  local ok, err = pcall(function()
    local s = T.sizes
    h.eq(s.topCardHeight, 26); h.eq(s.topCardGap, 4); h.eq(s.topCardIcon, 20)
    h.eq(S.topBoxHeight(0), 0)
    h.eq(S.topBoxHeight(1), s.topHeaderHeight + 26 + s.padding / 2 + s.dividerHeight)
    h.eq(S.topBoxHeight(3), s.topHeaderHeight + 3 * 26 + 2 * 4 + s.padding / 2 + s.dividerHeight)
    h.eq(S.topBoxHeight(3), 22 + 78 + 8 + 4 + 2)
    h.eq(S.topBoxHeight(5), S.topBoxHeight(3))
    -- the window minimum follows the block (Fonts.applySizes sets minHeight from it)
    h.eq(S.requiredWindowHeight(), 24 + 84 + 114 + 4 * 30 + 72)
  end)
  T.setStyle("topCards", false)
  assert(ok, err)
  h.eq(S.topBoxHeight(3), plain)
  h.eq(S.requiredWindowHeight(), 388)
end)

h.test("skinKey tells the Top finds and chip layouts apart", function()
  local T = ns.Theme
  h.eq(S.skinKey(), "lines:tags:table:plain")
  T.setStyle("topCards", true); h.eq(S.skinKey(), "cards:tags:table:plain")
  T.setStyle("filledTags", true); h.eq(S.skinKey(), "cards:chips:table:plain")
  T.setStyle("statTiles", true); h.eq(S.skinKey(), "cards:chips:tiles:plain")
  T.setStyle("compactStrip", true); h.eq(S.skinKey(), "cards:chips:tiles:strip")
  T.setStyle("topCards", false); T.setStyle("filledTags", false); T.setStyle("statTiles", false)
  T.setStyle("compactStrip", false)
  h.eq(S.skinKey(), "lines:tags:table:plain")
end)

h.test("tableLayout: session, inventory, noCombined", function()
  local r = ns.Theme.sizes.footerRowHeight
  local s = S.tableLayout({ totals = {} })
  h.eq(s.rows, { "items", "gold", "total" })
  h.eq(s.rates, true)
  h.eq(s.titles, true)
  h.eq(s.height, 72)
  h.eq(4 * r, 72)
  h.eq(S.tableLayout(nil).height, 72)
  local inv = S.tableLayout({ kind = "inventory", totals = {} })
  h.eq(inv.rows, { "items" })
  h.eq(inv.rates, false)
  h.eq(inv.titles, false)
  h.eq(inv.height, 18)
  h.eq(S.tableLayout({ noCombined = true, totals = {} }).rows, { "items", "gold" })
  h.eq(S.tableLayout({ noCombined = true, totals = {} }).height, 54)
  h.eq(S.tableLayout({ kind = "inventory", note = "x", totals = {} }).height, 18 + 16)
  h.eq(S.tableLayout({ totals = { unpriced = 1 } }).notes, true)
end)

h.test("tableLayout: Trade shows Earned / Spent / Net without a per hour column or tooltip", function()
  for _, kind in ipairs({ "tradeItems", "tradeLog" }) do
    local v = { kind = kind, history = true, totals = { best = 550, earned = 950, spent = 400 } }
    local layout = S.tableLayout(v)
    h.eq(layout.rows, { "earned", "spent", "net" }); h.eq(layout.rates, false)
    local t = S.rowTexts(v, ns.Money.format)
    h.eq(t.earned.valueCopper, 950); h.eq(t.spent.valueCopper, 400); h.eq(t.net.valueCopper, 550)
    h.eq(#S.tooltipLines(v), 0)
  end
end)

h.test("rowTexts: best value and rate per row, em dash without a rate", function()
  local t = S.rowTexts({ totals = { best = 1000, bestPerHour = 300 }, gold = { total = 50 },
    combined = { best = 1050, bestPerHour = 320 } }, M.format)
  h.eq(t.items.value, M.format(1000))
  h.eq(t.items.rate, M.format(300))
  h.eq(t.gold.value, M.format(50))
  h.eq(t.gold.rate, "\226\128\148")
  h.eq(t.total.value, M.format(1050))
  h.eq(t.total.rate, M.format(320))
  local e = S.rowTexts({}, M.format)
  h.eq(e.items.value, "0c")
  h.eq(e.total.rate, "\226\128\148")
  for _, row in pairs(e) do h.eq(row.rate:find("n/a", 1, true), nil) end
  h.eq(S.rowTexts(nil, M.format).gold.value, "0c")
end)

h.test("notesText: markers and bank note on one line", function()
  h.eq(S.notesText({ totals = {} }), nil)
  h.eq(S.notesText(nil), nil)
  local text, orange = S.notesText({ totals = { filtered = true, unpriced = 3 } })
  h.eq(text, "filtered \194\183 3 without AH price (marked ?)")
  h.eq(orange, true)
  text, orange = S.notesText({ kind = "inventory", totals = {}, note = "Scanned 3h ago" })
  h.eq(text, "Scanned 3h ago")
  h.eq(orange, false)
  text, orange = S.notesText({ totals = { unpriced = 2 }, note = "Scanned 2d ago", noteStale = true })
  h.eq(text, "2 without AH price (marked ?) \194\183 Scanned 2d ago")
  h.eq(orange, true)
end)

h.test("tooltipLines: items and items + gold with rates; inventory without", function()
  local view = { totals = { vendor = 1, ah = 2, best = 2, vendorPerHour = 10, ahPerHour = 20, bestPerHour = 20 },
    combined = { vendor = 3, ah = 4, best = 4 } }
  local l = S.tooltipLines(view, M.format)
  h.eq(l[1], { "Items", "" })
  h.eq(l[2], { "Vendor: ", M.format(1) .. "  " .. M.format(10) .. "/h", "vendor" })
  h.eq(l[3][3], "ah")
  h.eq(l[4], { "Best: ", M.format(2) .. "  " .. M.format(20) .. "/h" })
  h.eq(l[5], { "Total", "" })
  h.eq(l[6], { "Vendor: ", M.format(3) .. "  " .. "\226\128\148", "vendor" })
  h.eq(#l, 8)
  local inv = S.tooltipLines({ kind = "inventory", totals = { vendor = 1, ah = 2, best = 2 } }, M.format)
  h.eq(#inv, 4)
  h.eq(inv[2], { "Vendor: ", M.format(1), "vendor" })
  h.eq(#S.tooltipLines({ noCombined = true, totals = view.totals, combined = view.combined }, M.format), 4)
end)

h.test("table worst case fits the minimum window width", function()
  local T = ns.Theme.sizes
  h.eq(S.tableWorstWidth() <= T.minWidth - 2 * (T.padding + 4), true)
end)

h.test("notesText: says when the unpriced items are listed first", function()
  h.eq(S.notesText({ totals = { unpriced = 2 } }, true), "2 without AH price (marked ?, listed first)")
  h.eq(S.notesText({ totals = { unpriced = 2 } }, false), "2 without AH price (marked ?)")
end)

h.test("notesText: Zones and Mobs say where the unpriced items are, like Bags", function()
  h.eq(S.notesText({ history = true, kind = "zones", totals = { unpriced = 2 } }), "2 without AH price (marked ?)")
end)

h.test("tooltipLines end with what a History view counts, as a wrapping line", function()
  local lines = S.tooltipLines({ kind = "zones", history = true, totals = { best = 1 }, scope = "Counts X." }, M.format)
  h.eq(lines[#lines][1], "Counts X.")
  h.eq(lines[#lines].wrap, true)
  h.eq(S.tooltipLines({ totals = {} }, M.format)[1].wrap, nil)
end)

h.test("tooltipLines keep the per hour suffix on rates", function()
  local lines = S.tooltipLines({ totals = { best = 1000, bestPerHour = 300 } }, M.format)
  local found = false
  for _, l in ipairs(lines) do if l[2]:find(M.format(300) .. "/h", 1, true) then found = true end end
  h.eq(found, true)
end)

h.test("tableLayout: raw gold In Total only drops the Raw gold row", function()
  ns.Options, ns.db = { get = function(_, key) if key == "rawGold" then return "total" end end }, {}
  local ok, err = pcall(function()
    h.eq(S.tableLayout({ totals = {} }).rows, { "items", "total" })
    h.eq(S.tableLayout({ noCombined = true, totals = {} }).rows, { "items" })
    h.eq(S.tableLayout({ totals = {} }).height, 3 * ns.Theme.sizes.footerRowHeight)
  end)
  ns.Options, ns.db = nil, nil
  assert(ok, err)
end)

h.test("table worst case still fits the minimum width with coin icons", function()
  local T = ns.Theme.sizes
  local plain = S.tableWorstWidth()
  M.setIcons(true)
  local ok, err = pcall(function()
    h.eq(S.tableWorstWidth() > plain, true)
    h.eq(S.tableWorstWidth() <= T.minWidth - 2 * (T.padding + 4), true)
  end)
  M.setIcons(false)
  assert(ok, err)
end)

h.test("tableLayout: History and Zones show the session table", function()
  for _, kind in ipairs({ "history", "zones" }) do
    local l = S.tableLayout({ kind = kind, history = true, totals = { unpriced = 2, filtered = true } })
    h.eq(l.rows, { "items", "gold", "total" }, kind)
    h.eq(l.titles, true, kind)
    h.eq(l.rates, true, kind)
    h.eq(l.notes, true, kind)
    h.eq(l.height > 0, true, kind)
  end
end)

h.test("notesText: the session goal in percent, reached at 100", function()
  h.eq(S.notesText({ totals = {}, goal = { value = 2500, goal = 10000 } }), "Goal 25%")
  h.eq(S.notesText({ totals = {}, goal = { value = 20000, goal = 10000 } }), "Goal reached")
end)

h.test("tableLayout: Bags with kept items show Kept and Sellable", function()
  local layout = S.tableLayout({ kind = "inventory", totals = { best = 800, kept = 500, sellable = 300 } })
  h.eq(layout.rows, { "items", "kept", "sellable" })
  h.eq(layout.height, 3 * ns.Theme.sizes.footerRowHeight)
  h.eq(S.tableLayout({ kind = "inventory", totals = { best = 800 } }).rows, { "items" })
  local t = S.rowTexts({ totals = { best = 800, kept = 500, sellable = 300 } }, M.format)
  h.eq({ t.kept.value, t.sellable.value }, { "5s", "3s" })
end)

h.test("tooltipLines: lists the unpriced items and how many more", function()
  local l = S.tooltipLines({ history = true, totals = { vendor = 1, ah = 2, best = 2, unpriced = 3,
    unpricedNames = { "Ore x2" } } }, M.format)
  local n = #l
  h.eq(l[n - 3][1], "Without AH price")
  h.eq(l[n - 2][1], "Ore x2")
  h.eq(l[n - 1][1], "and 2 more")
  h.eq(l[n][1]:find("no auction price", 1, true) ~= nil, true)
  l = S.tooltipLines({ noAuctionPrices = true, totals = { unpriced = 1, unpricedNames = { "Ore x1" } } }, M.format)
  h.eq(l[#l][1]:find("/al scan", 1, true) ~= nil, true)
end)

h.test("rowTexts / notesText: an unscanned bank shows a dash, no note", function()
  local view = { kind = "inventory", unscanned = true, totals = { best = 0 } }
  h.eq(S.rowTexts(view, M.format).items.value, "\226\128\148")
  h.eq(S.notesText(view), nil)
end)

h.test("tableLayout: Bags with more characters saved adds All characters; the tooltip lists them", function()
  local view = { kind = "inventory", now = 3 * 86400,
    totals = { best = 3, bagsWorth = 4, money = 5, worth = 9, allWorth = 29 },
    worthList = { { key = "Alt-R", total = 20, at = 86400 }, { key = "Me-R", total = 9, own = true, at = 0 } } }
  h.eq(S.tableLayout(view).rows, { "items", "money", "worth", "allWorth" })
  h.eq(S.rowTexts(view, M.format).allWorth.value, M.format(29))
  local lines = S.tooltipLines(view, M.format)
  local byLeft = {}
  for _, l in ipairs(lines) do byLeft[l[1]] = l[2] end
  h.eq(byLeft["Bags: "], M.format(4))
  h.eq(byLeft["Bank: "], "not scanned")
  h.eq(byLeft["Gold: "], M.format(5))
  h.eq(byLeft["Alt-R (2d)"], M.format(20))
  h.eq(byLeft["Me-R"], M.format(9))
  h.eq(byLeft["All characters"], "")
end)

h.test("tableLayout: Bags with gold on hand adds Gold on hand and Net worth; tooltip has the sell split", function()
  h.eq(S.tableLayout({ kind = "inventory", totals = { kept = 1, sellable = 2, money = 5, worth = 8 } }).rows,
    { "items", "kept", "sellable", "money", "worth" })
  h.eq(S.tableLayout({ kind = "inventory", totals = { money = 5, worth = 8 } }).rows, { "items", "money", "worth" })
  local t = S.rowTexts({ kind = "inventory", totals = { best = 3, money = 5, worth = 8 } }, M.format)
  h.eq(t.money.value, M.format(5))
  h.eq(t.worth.value, M.format(8))
  local lines = S.tooltipLines({ kind = "inventory",
    totals = { vendor = 1, ah = 2, best = 2, sellSplit = { vendor = 10, ah = 20, de = 30 } } }, M.format)
  h.eq(lines[5], { "Sell split", "" })
  h.eq(lines[6], { "Vendor: ", M.format(10), "vendor" })
  h.eq(lines[7], { "AH: ", M.format(20), "ah" })
  h.eq(lines[8], { "Destroy: ", M.format(30), "de" })
end)
