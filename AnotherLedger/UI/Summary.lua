local ADDON, ns = ...

local L = ns.L

ns.UI = ns.UI or {}

-- The footer value table (rows Items / Raw gold / Total, columns Value and per hour,
-- a notes line and a vendor / AH tooltip; in skin Graphite the Session tab shows
-- the stat tiles of UI/StatGrid.lua in its place, with the same notes line and
-- tooltip) and the Top finds block (topBox, at
-- the bottom of the window under the footer; plain lines, or in skin Graphite
-- (Theme.style.topCards) slim cards with the item icon and a filled source
-- chip). Client-only widgets; every WoW
-- global is touched inside functions only. The helpers up to "Widgets" are pure.
local Summary = {}
ns.UI.Summary = Summary

local L_TOP = L["Top finds"]
local L_VENDOR = L["Vendor: "]
local L_AH = L["AH: "]
local L_PER_HOUR = L["/h"]
local L_PER_HOUR_TITLE = L["per hour"]
local L_UNPRICED = L[" without AH price"]
local L_MARKED = L[" (marked ?)"]
local L_MARKED_FIRST = L[" (marked ?, listed first)"]
local L_CLICK_FIRST = L["Click: list the items without an AH price first."]
local L_CLICK_BACK = L["Click: back to the chosen sort."]
local L_FILTERED = L["filtered"]
local L_LABEL_ITEMS = L["Items"]
local L_LABEL_GOLD = L["Raw gold"]
local L_TOTAL = L["Total"]
local L_EARNED = L["Earned"]
local L_SPENT = L["Spent"]
local L_NET = L["Net"]
local L_KEPT = L["Kept"]
local L_SELLABLE = L["Sellable"]
local L_VALUE = L["Value"]
local L_BEST = L["Best: "]
local L_GOAL = L["Goal "]
local L_GOAL_REACHED = L["Goal reached"]
local L_UNPRICED_TITLE = L["Without AH price"]
local L_WHY_NO_SOURCE = L["No TSM or Auctionator and no scan yet: open the auction house and type /al scan."]
local L_WHY_NO_PRICE = L["Your price sources have no auction price for these items (yet)."]
local L_AND_MORE = L["and %d more"]
local L_MONEY = L["Gold on hand"]
local L_WORTH = L["Net worth"]
local L_ALL_WORTH = L["All characters"]
local L_WORTH_BAGS = L["Bags: "]
local L_WORTH_BANK = L["Bank: "]
local L_WORTH_GOLD = L["Gold: "]
local L_WORTH_NO_BANK = L["not scanned"]
local L_WORTH_SAVED = L["Saved at logout and while Bags is shown; /al worth lists them."]
local L_SELL_SPLIT = L["Sell split"]
local L_DESTROY = L["Destroy: "]
local DASH = "\226\128\148" -- em dash (UTF-8)
local MAX_TOP = 3
local num = ns.Util.isNumber

-- ---------------------------------------------------------------------------
-- Pure helpers

-- Every text helper takes an optional `formatMoney`; it defaults to the colored
-- coin format (Money.formatColored), the tests pass Money.format for plain text.
local NONE = {}

local function amountText(v, formatMoney)
  return (formatMoney or ns.Money.formatColored)(tonumber(v) or 0)
end

-- "12g 5s" (the column title says per hour), or an em dash while there is no
-- rate yet.
function Summary.rateText(perHour, formatMoney)
  if perHour == nil then return DASH end
  return (formatMoney or ns.Money.formatColored)(perHour)
end

-- ---------------------------------------------------------------------------
-- Value table (rows Items / Raw gold / Total, columns Value and per hour)

Summary.ROWS = { "items", "gold", "total", "kept", "sellable", "money", "worth", "allWorth", "earned", "spent", "net" }
local ROW_LABELS = { items = L_LABEL_ITEMS, gold = L_LABEL_GOLD, total = L_TOTAL, kept = L_KEPT,
  sellable = L_SELLABLE, money = L_MONEY, worth = L_WORTH, allWorth = L_ALL_WORTH,
  earned = L_EARNED, spent = L_SPENT, net = L_NET }

-- The Trade tab's views: gold earned, spent and the difference, no clock.
local function isTrade(view) return view.kind == "tradeItems" or view.kind == "tradeLog" end
local SEP = " \194\183 " -- middle dot

-- One line of notes under the table: the filtered / unpriced markers and the
-- view's note (bank scan age). Returns text, orange; nil without any part.
-- `unpricedFirst`: the unpriced items are listed first (Ledger.unpricedFirst).
function Summary.notesText(view, unpricedFirst)
  view = view or NONE
  local totals = view.totals or NONE
  local parts, orange = {}, false
  if totals.filtered then
    parts[#parts + 1] = L_FILTERED
    orange = true
  end
  local unpriced = tonumber(totals.unpriced) or 0
  if unpriced > 0 then
    -- Item rows mark unpriced items "?" (Zones and Mobs in their opened places
    -- and mobs). Clicking the line lists them first (Summary.attach).
    parts[#parts + 1] = unpriced .. L_UNPRICED .. (unpricedFirst and L_MARKED_FIRST or L_MARKED)
    orange = true
  end
  if view.note then
    parts[#parts + 1] = view.note
    if view.noteStale then orange = true end
  end
  -- The session goal (option "goalGold"): how far, in percent.
  if view.goal then
    local pct = ns.View.goalPercent(view.goal)
    parts[#parts + 1] = pct >= 100 and L_GOAL_REACHED or (L_GOAL .. pct .. "%")
  end
  if #parts == 0 then return nil end
  return table.concat(parts, SEP), orange
end

-- Pure. Whether the footer shows the stat tiles for `view`: skin Graphite
-- (Theme.style.statTiles) and the Session tab. Every other tab, and every other
-- skin, keeps the value table.
function Summary.useTiles(view)
  return ns.Theme.style.statTiles == true and (view or NONE).kind == "session"
end

-- The window's and its header's height as the last draw saw them (set by the
-- widgets; false before the window exists).
Summary.window = { height = false, header = false }

-- Pure. The tiles' layout for a window as high as Summary.window says:
-- "grid" (two rows of tiles) while the list keeps Theme.sizes.statGridListRows
-- rows beside it, else "row" (one row of four small tiles).
function Summary.tileMode()
  local w = Summary.window
  if not num(w.height) then return "grid" end
  return w.height >= Summary.requiredWindowHeight("grid", w.header) and "grid" or "row"
end

-- Which rows, columns and lines the table shows for `view`, and its height.
-- History and Zones show the same table as the Session tab: the listed
-- sessions (or places) added up, with rates over their recorded time.
function Summary.tableLayout(view)
  view = view or NONE
  local s = ns.Theme.sizes
  -- Skin Graphite, Session tab: the stat tiles instead of the table. The notes
  -- line stays under them and `rates` stays true for the tooltip.
  if Summary.useTiles(view) then
    local mode = Summary.tileMode()
    local notes = Summary.notesText(view) ~= nil
    local gridHeight = ns.StatTiles.gridHeight(mode, type(view.goal) == "table")
    return { tiles = mode, rates = true, titles = false, rows = {}, notes = notes, gridHeight = gridHeight,
      bar = s.statBarHeight, height = gridHeight + (notes and s.footerNoteHeight or 0) }
  end
  local inventory = view.kind == "inventory"
  -- Mobs has no clock to divide by: no per hour column.
  local layout = { rates = not inventory and view.kind ~= "mobs" and not isTrade(view), titles = not inventory }
  -- Option "rawGold": its own Raw gold row or not (Total follows the counting).
  local _, goldRow = ns.Util.rawGold()
  if inventory then
    -- With kept items in the list: what is kept and what is left to sell.
    local totals = view.totals or NONE
    layout.rows = totals.kept and { "items", "kept", "sellable" } or { "items" }
    -- Bags: the character's gold and the net worth (bags + bank + gold), and
    -- with more than one character saved, all of theirs (Worth.lua).
    if totals.money ~= nil then
      layout.rows[#layout.rows + 1] = "money"
      layout.rows[#layout.rows + 1] = "worth"
      if totals.allWorth ~= nil then layout.rows[#layout.rows + 1] = "allWorth" end
    end
  elseif isTrade(view) then
    layout.rows = { "earned", "spent", "net" }
  elseif view.noCombined then
    layout.rows = goldRow and { "items", "gold" } or { "items" }
  else
    layout.rows = goldRow and { "items", "gold", "total" } or { "items", "total" }
  end
  layout.notes = Summary.notesText(view) ~= nil
  layout.height = ((layout.titles and 1 or 0) + #layout.rows) * s.footerRowHeight
    + (layout.notes and s.footerNoteHeight or 0)
  return layout
end

-- Value (best) and rate text of every row, and both as numbers for the coin
-- columns (`valueCopper`; `rateCopper` nil while there is no rate: the text
-- is then the em dash).
function Summary.rowTexts(view, formatMoney)
  view = view or NONE
  local totals, gold, combined = view.totals or NONE, view.gold or NONE, view.combined or NONE
  local function row(amount, perHour)
    return { value = amountText(amount, formatMoney), rate = Summary.rateText(perHour, formatMoney),
      valueCopper = tonumber(amount) or 0, rateCopper = perHour }
  end
  -- An unscanned bank has no total yet: a dash, not "0c".
  local items = row(totals.best, totals.bestPerHour)
  if view.unscanned then items.value = DASH end
  return {
    items = items,
    gold = row(gold.total, gold.perHour),
    total = row(combined.best, combined.bestPerHour),
    kept = row(totals.kept, nil),
    sellable = row(totals.sellable, nil),
    money = row(totals.money, nil),
    worth = row(totals.worth, nil),
    allWorth = row(totals.allWorth, nil),
    earned = row(totals.earned, nil),
    spent = row(totals.spent, nil),
    net = row(totals.best, nil),
  }
end

-- Hover tooltip: vendor / AH / best of the items and of items + gold, each
-- followed by its rate where the view has rates. Returns { {left, right[, source]}, ... };
-- `source` ("vendor" / "ah") colors the label (Theme.sourceColor).
function Summary.tooltipLines(view, formatMoney)
  view = view or NONE
  local layout = Summary.tableLayout(view)
  local lines = {}
  -- Trade: the footer rows say it all (no vendor / AH split).
  if isTrade(view) then return lines end
  local function section(title, t)
    t = t or NONE
    lines[#lines + 1] = { title, "" }
    local function line(label, amount, perHour, source)
      local right = amountText(amount, formatMoney)
      if layout.rates then
        right = right .. "  " .. Summary.rateText(perHour, formatMoney) .. (perHour ~= nil and L_PER_HOUR or "")
      end
      lines[#lines + 1] = { label, right, source }
    end
    line(L_VENDOR, t.vendor, t.vendorPerHour, "vendor")
    line(L_AH, t.ah, t.ahPerHour, "ah")
    line(L_BEST, t.best, t.bestPerHour)
  end
  section(L_LABEL_ITEMS, view.totals)
  if layout.rates and not view.noCombined then section(L_TOTAL, view.combined) end
  -- Inventory: what the items not kept would bring, by how each is valued.
  local split = (view.totals or NONE).sellSplit
  if view.kind == "inventory" and type(split) == "table" then
    lines[#lines + 1] = { L_SELL_SPLIT, "" }
    lines[#lines + 1] = { L_VENDOR, amountText(split.vendor, formatMoney), "vendor" }
    lines[#lines + 1] = { L_AH, amountText(split.ah, formatMoney), "ah" }
    lines[#lines + 1] = { L_DESTROY, amountText(split.de, formatMoney), "de" }
  end
  -- Bags: what the net worth adds up, and every saved character's.
  local totals = view.totals or NONE
  if view.kind == "inventory" and totals.worth ~= nil then
    lines[#lines + 1] = { L_WORTH, "" }
    lines[#lines + 1] = { L_WORTH_BAGS, amountText(totals.bagsWorth, formatMoney) }
    lines[#lines + 1] = { L_WORTH_BANK, totals.bank ~= nil and amountText(totals.bank, formatMoney) or L_WORTH_NO_BANK }
    lines[#lines + 1] = { L_WORTH_GOLD, amountText(totals.money, formatMoney) }
    if type(view.worthList) == "table" and totals.allWorth ~= nil then
      lines[#lines + 1] = { L_ALL_WORTH, "" }
      for _, c in ipairs(view.worthList) do
        local label = c.key
        if not c.own and type(view.now) == "number" and type(c.at) == "number" and c.at > 0 then
          label = label .. " (" .. ns.Util.shortAge(math.max(0, view.now - c.at)) .. ")"
        end
        lines[#lines + 1] = { label, amountText(c.total, formatMoney) }
      end
      lines[#lines + 1] = { L_WORTH_SAVED, "", wrap = true }
    end
  end
  -- The unpriced items by name (the notes line only counts them).
  local names = type(totals.unpricedNames) == "table" and totals.unpricedNames or NONE
  if #names > 0 then
    lines[#lines + 1] = { L_UNPRICED_TITLE, "" }
    for _, name in ipairs(names) do lines[#lines + 1] = { name, "" } end
    local more = (tonumber(totals.unpriced) or 0) - #names
    if more > 0 then lines[#lines + 1] = { string.format(L_AND_MORE, more), "" } end
    -- Why: nothing gives auction prices yet (view.noAuctionPrices, set by the
    -- Ledger), or the sources there are know nothing of these items.
    lines[#lines + 1] = { view.noAuctionPrices and L_WHY_NO_SOURCE or L_WHY_NO_PRICE, "", wrap = true }
  end
  -- History: which sessions the table adds up (the tabs differ, see view.scope).
  if type(view.scope) == "string" then
    lines[#lines + 1] = { " ", "" }
    lines[#lines + 1] = { view.scope, "", wrap = true }
  end
  return lines
end

-- Estimated width of the widest table line: an 11-character label
-- ("Gegenstände"), a 15-character value ("123456g 78s 90c") and a 14-character
-- rate ("999g 59s 59c/h") in the summary font, with 6 and 8 px gaps.
-- With coin icons each of the three units is about two glyphs wide instead of
-- one letter: one more glyph per unit in the value and in the rate.
local function iconExtra()
  return (ns.Money.iconsOn and ns.Money.iconsOn()) and 3 or 0
end

function Summary.tableWorstWidth()
  local s = ns.Theme.sizes
  return (11 + 15 + 14 + 2 * iconExtra()) * s.summaryCharPx + 6 + 8 + 2 * s.textOverhang
end

-- Width of the /h column: the 14-character worst-case rate.
local function rateColumnWidth()
  return (14 + iconExtra()) * ns.Theme.sizes.summaryCharPx
end

-- ---------------------------------------------------------------------------
-- Top finds

-- Window height the list needs: chrome around the content, header, a full Top
-- finds block, `minListRows` rows and the full session footer table. In skin
-- Graphite the Session tab's tiles in one row plus the status bar are smaller
-- than the table, so the minimum stays the table's.
-- With `mode` "grid": the height from which the two-row tiles fit (the list
-- keeps statGridListRows rows); `headerHeight` is the header as high as it is
-- now (optional rows), default the three fixed rows.
function Summary.requiredWindowHeight(mode, headerHeight)
  local s = ns.Theme.sizes
  local chrome = 2 * (s.padding + 4) + (num(headerHeight) and headerHeight or s.headerHeight)
    + Summary.topBoxHeight(MAX_TOP)
  if mode == "grid" then return chrome + s.statGridListRows * s.rowHeight + ns.StatTiles.footerHeight("grid") end
  local need = chrome + s.minListRows * s.rowHeight + Summary.tableLayout(NONE).height
  if ns.Theme.style.statTiles == true then
    need = math.max(need, chrome + s.minListRows * s.rowHeight + ns.StatTiles.footerHeight("row"))
  end
  return need
end

function Summary.topLines(top, formatMoney)
  local out = {}
  if type(top) ~= "table" then return out end
  formatMoney = formatMoney or ns.Money.formatColored
  for i = 1, math.min(#top, MAX_TOP) do
    local r = top[i]
    out[i] = {
      name = r.name or "?",
      qty = "x" .. (tonumber(r.quantity) or 0),
      value = formatMoney(r.value),
      copper = r.value,
      quality = r.quality,
      link = r.link,
      tooltipLink = ns.UI.Rows and ns.UI.Rows.tooltipLink(r) or nil,
      -- The cards (skin Graphite): the item's icon and the source chip of the
      -- find's counted value ("vendor" / "ah" / "de"); the option "Hide
      -- Vendor tags" hides the vendor chip but keeps its room.
      icon = ns.UI.Rows and ns.UI.Rows.iconOf(r) or nil,
      source = r.bestKind,
      hideTag = r.bestKind == "vendor" and ns.Util.setting("hideVendorTag", false) == true,
    }
  end
  return out
end

-- Pure. What decides how the Top finds block is built (the skin flag), to
-- notice a skin change that needs a new layout.
function Summary.skinKey()
  local style = ns.Theme.style
  return (style.topCards == true and "cards" or "lines") .. ":" .. (style.filledTags == true and "chips" or "tags")
    .. ":" .. (style.statTiles == true and "tiles" or "table") .. ":" .. (style.compactStrip == true and "strip" or "plain")
end

-- Height of the Top finds block with `count` finds: the title, the finds as
-- lines or (skin Graphite) cards with a gap between them, and the divider.
function Summary.topBoxHeight(count)
  count = math.min(tonumber(count) or 0, MAX_TOP)
  if count <= 0 then return 0 end
  local s = ns.Theme.sizes
  local finds = count * s.topRowHeight
  if ns.Theme.style.topCards == true then finds = count * s.topCardHeight + (count - 1) * s.topCardGap end
  return s.topHeaderHeight + finds + s.padding / 2 + s.dividerHeight
end

-- ---------------------------------------------------------------------------
-- Widgets

function Summary.attach(topBox, footer)
  if Summary.instance then return Summary.instance end
  local T = ns.Theme
  local W = ns.UI.Widgets
  local makeText = W.text
  local S = T.sizes
  local ink, stale, gold = T.colors.ink, T.colors.stale, T.colors.gold
  local titleColor = T.colors.sectionTitle
  local line = T.colors.goldLine

  local summary = { topBox = topBox, footer = footer, rows = {}, height = nil }

  -- Top finds (bottom of the window, under the footer). The divider is the
  -- top edge of the topBox; the content starts below it.
  local off = S.dividerHeight + S.padding / 2
  -- Section title in the header font: below the window title, not above it.
  local header = makeText(topBox, T.fonts.title, titleColor)
  header:SetPoint("TOPLEFT", topBox, "TOPLEFT", 0, -off)
  header:SetText(L_TOP)
  summary.header = header

  -- Height and place of Top finds row `i` (again after a size or skin change):
  -- a line, or in skin Graphite a card with a gap to the next one.
  local function placeTopRow(row, i)
    local cards = T.style.topCards == true
    local step = cards and (S.topCardHeight + S.topCardGap) or S.topRowHeight
    local y = -(off + S.topHeaderHeight + (i - 1) * step)
    row:SetHeight(cards and S.topCardHeight or S.topRowHeight)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", topBox, "TOPLEFT", 0, y)
    row:SetPoint("TOPRIGHT", topBox, "TOPRIGHT", 0, y)
  end

  summary.cards = T.style.topCards == true
  for i = 1, MAX_TOP do
    local row = CreateFrame("Frame", nil, topBox)
    placeTopRow(row, i)
    -- The plain line (every skin but Graphite) is drawn in its own frame, the
    -- card (skin Graphite) in another; SetTop shows one of them.
    local plain = CreateFrame("Frame", nil, row)
    plain:SetAllPoints(row)
    local edge = W.line(plain, line, "ARTWORK", 0.9)
    edge:SetWidth(2)
    edge:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
    edge:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
    local value = ns.UI.Coins.new(plain, T.fonts.topRow, ink)
    -- Keep clear of the resize grip in the window's bottom-right corner.
    value:SetPoint("RIGHT", row, "RIGHT", -(2 + S.gripSize), 0)
    local qty = makeText(plain, T.fonts.topRow, ink, "RIGHT")
    qty:SetPoint("RIGHT", value, "LEFT", -6, 0)
    local name = makeText(plain, T.fonts.topRow, ink, "LEFT")
    name:SetPoint("LEFT", row, "LEFT", 6, 0)
    name:SetPoint("RIGHT", qty, "LEFT", -6, 0)
    -- The card: fill, icon with its quality edge, name and quantity, the value
    -- and the filled source chip at the right (kept clear of the grip).
    local cardFrame = CreateFrame("Frame", nil, row)
    cardFrame:SetAllPoints(row)
    local fill = W.roundedBox(cardFrame, "BACKGROUND", S.cardRadius)
    fill:SetColor(T.colors.buttonFill)
    local iconEdge = cardFrame:CreateTexture(nil, "ARTWORK")
    iconEdge:SetSize(S.topCardIcon, S.topCardIcon)
    iconEdge:SetPoint("LEFT", cardFrame, "LEFT", S.topCardPad, 0)
    iconEdge:SetColorTexture(1, 1, 1, 1)
    local icon = cardFrame:CreateTexture(nil, "OVERLAY")
    icon:SetPoint("TOPLEFT", iconEdge, "TOPLEFT", S.topCardIconEdge, -S.topCardIconEdge)
    icon:SetPoint("BOTTOMRIGHT", iconEdge, "BOTTOMRIGHT", -S.topCardIconEdge, S.topCardIconEdge)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local chip = ns.UI.Rows.sourceTag(cardFrame)
    chip:Hide()
    local cardValue = ns.UI.Coins.new(cardFrame, T.fonts.topCardBold, gold)
    cardValue:SetPoint("RIGHT", chip, "LEFT", -S.topCardTextGap, 0)
    local cardName = makeText(cardFrame, T.fonts.topCardBold, ink, "LEFT")
    local cardQty = makeText(cardFrame, T.fonts.topRow, T.colors.hint, "LEFT")
    cardQty:SetPoint("LEFT", cardName, "RIGHT", S.rowQtyGap, 0)
    cardFrame:Hide()
    row:Hide()
    local entry = { frame = row, plain = plain, name = name, qty = qty, value = value,
      card = { frame = cardFrame, fill = fill, edge = iconEdge, icon = icon, chip = chip, value = cardValue,
        name = cardName, qty = cardQty, icons = true } }
    -- Item tooltip while the mouse is over the find.
    row:EnableMouse(true)
    row:SetScript("OnEnter", function() W.showItemTooltip(row, entry.tooltipLink) end)
    row:SetScript("OnLeave", W.hideTooltip)
    -- Shift / Ctrl-click: link in chat / try on, like a list row.
    row:SetScript("OnMouseUp", function() ns.UI.Rows.modifiedClick(entry.link) end)
    summary.rows[i] = entry
  end

  -- Divider between the footer and the Top finds block: the top edge of the
  -- topBox, so it disappears together with a collapsed topBox.
  local divider = W.rule(topBox, T.colors.divider)
  divider:SetHeight(S.dividerHeight)
  divider:SetPoint("TOPLEFT", topBox, "TOPLEFT", 0, 0)
  divider:SetPoint("TOPRIGHT", topBox, "TOPRIGHT", 0, 0)
  summary.divider = divider

  -- Footer: the value table. Every line is a frame of footerRowHeight stacked
  -- from the footer top in the order of Summary.tableLayout (re-anchored when
  -- the layout changes). The table frame covers the footer and owns the tooltip.
  local tbl = CreateFrame("Frame", nil, footer)
  tbl:SetAllPoints(footer)
  tbl:EnableMouse(true)
  summary.table = tbl

  -- Skin Graphite, Session tab: the stat tiles (and the window's status bar)
  -- in place of the table. They take no mouse: the table frame keeps the hover.
  local win = ns.UI.Window and ns.UI.Window.frame
  summary.grid = ns.UI.StatGrid and ns.UI.StatGrid.attach(tbl, footer, win and win.statusBar or nil) or false
  summary.layout = {}
  summary.session, summary.now = false, false

  local rateW = rateColumnWidth() -- recomputed by ApplySizes
  local function makeLine()
    local f = CreateFrame("Frame", nil, tbl)
    f:SetHeight(S.footerRowHeight)
    return f
  end
  -- Value right edge: left of the /h column, or flush right without rates.
  -- Both keep S.textOverhang free on their right: an outlined text draws past
  -- its measured end (Fonts.applySizes).
  local function placeValue(fs, f, rates)
    fs:ClearAllPoints()
    fs:SetPoint("RIGHT", f, "RIGHT", -(S.textOverhang + (rates and (rateW + 8 + S.textOverhang) or 0)), 0)
  end
  local function placeRate(fs, f)
    fs:ClearAllPoints()
    fs:SetPoint("RIGHT", f, "RIGHT", -S.textOverhang, 0)
  end

  local titles = { frame = makeLine() }
  titles.value = makeText(titles.frame, T.fonts.summaryMarker, T.colors.columnTitle, "RIGHT")
  titles.value:SetText(L_VALUE)
  placeValue(titles.value, titles.frame, true)
  titles.rate = makeText(titles.frame, T.fonts.summaryMarker, T.colors.columnTitle, "RIGHT")
  placeRate(titles.rate, titles.frame)
  titles.rate:SetText(L_PER_HOUR_TITLE)
  summary.titles = titles

  local cells = {}
  for _, key in ipairs(Summary.ROWS) do
    local color = key == "total" and gold or ink
    local f = makeLine()
    local c = { frame = f }
    c.label = makeText(f, T.fonts.summary, color, "LEFT")
    c.label:SetPoint("LEFT", f, "LEFT", 0, 0)
    c.label:SetText(ROW_LABELS[key])
    -- Value and rate in coin columns (UI/Coins.lua), lined up down the table.
    c.value = ns.UI.Coins.new(f, T.fonts.summary, color)
    placeValue(c.value, f, true)
    c.rate = ns.UI.Coins.new(f, T.fonts.summary, color)
    placeRate(c.rate, f)
    cells[key] = c
  end
  summary.cells = cells

  local notesFrame = makeLine()
  notesFrame:SetHeight(S.footerNoteHeight)
  local notes = makeText(notesFrame, T.fonts.summaryMarker, ink, "LEFT")
  notes:SetPoint("LEFT", notesFrame, "LEFT", 0, 0)
  notes:SetPoint("RIGHT", notesFrame, "RIGHT", 0, 0)
  summary.notes, summary.notesFrame = notes, notesFrame
  -- With unpriced items, a click lists them first (and back again).
  local function hasUnpriced()
    local totals = summary.view and summary.view.totals
    return type(totals) == "table" and (tonumber(totals.unpriced) or 0) > 0
  end
  -- Takes the mouse only then (SetNotes), else the table's hover covers it.
  notesFrame:SetScript("OnMouseUp", function()
    if hasUnpriced() and ns.UI.Ledger then ns.UI.Ledger.toggleUnpricedFirst() end
  end)
  notesFrame:SetScript("OnEnter", function(self)
    if not (hasUnpriced() and GameTooltip and ns.UI.Ledger) then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    local C = T.colors
    GameTooltip:AddLine(ns.UI.Ledger.unpricedFirst and L_CLICK_BACK or L_CLICK_FIRST, C.hint[1], C.hint[2], C.hint[3])
    GameTooltip:Show()
  end)
  notesFrame:SetScript("OnLeave", W.hideTooltip)

  -- Hover: vendor / AH / best of the last view.
  tbl:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    local lines = Summary.tooltipLines(summary.view)
    local graph = summary.view and summary.view.graph
    if #lines == 0 and not graph then return end -- Trade: the rows say it all
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    local C = T.colors
    for _, l in ipairs(lines) do
      if l.wrap then
        GameTooltip:AddLine(l[1], C.tipLabel[1], C.tipLabel[2], C.tipLabel[3], true)
      else
        local lc = (l[3] and T.sourceColor(l[3])) or C.tipValue
        GameTooltip:AddDoubleLine(l[1], l[2], lc[1], lc[2], lc[3], C.tipValue[1], C.tipValue[2], C.tipValue[3])
      end
    end
    -- Session tab: the gold per hour graph under the values.
    if graph then
      local tip = ns.Tooltip.new()
      ns.View.addRateGraph(tip, graph)
      GameTooltip:AddLine(" ")
      W.addTooltipLines(tip)
    end
    GameTooltip:Show()
  end)
  tbl:SetScript("OnLeave", W.hideTooltip)

  -- Shows the lines of `layout` stacked from the top and hides the rest.
  local function setShown(c, shown, rates)
    c.frame:SetShown(shown)
    c.label:SetShown(shown)
    c.value:SetShown(shown)
    c.rate:SetShown(shown and rates)
  end
  function summary:SetLayout(layout)
    -- The tiles take the top of the footer; the notes line comes under them.
    local stack, y = {}, layout.gridHeight or 0
    self.layout = layout
    if self.grid then self.grid:SetShown(layout.tiles ~= nil) end
    if ns.UI.Window and ns.UI.Window.setStatusBarHeight then
      local bar = layout.tiles and layout.bar or 0
      if bar ~= self.barHeight then
        self.barHeight = bar
        ns.UI.Window.setStatusBarHeight(bar)
      end
    end
    tbl:SetShown(layout.height > 0)
    titles.frame:SetShown(layout.titles)
    titles.value:SetShown(layout.titles)
    titles.rate:SetShown(layout.titles and layout.rates)
    placeValue(titles.value, titles.frame, layout.rates)
    if layout.titles then stack[#stack + 1] = titles.frame end
    local shown = {}
    for _, key in ipairs(layout.rows) do
      shown[key] = true
      stack[#stack + 1] = cells[key].frame
    end
    for _, key in ipairs(Summary.ROWS) do
      local c = cells[key]
      setShown(c, shown[key] == true, layout.rates)
      placeValue(c.value, c.frame, layout.rates)
    end
    notesFrame:SetShown(layout.notes)
    notes:SetShown(layout.notes)
    if layout.notes then stack[#stack + 1] = notesFrame end
    for _, f in ipairs(stack) do
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, -y)
      f:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, -y)
      y = y + f:GetHeight()
    end
    if layout.height ~= self.footerHeight then
      self.footerHeight = layout.height
      if ns.UI.Window and ns.UI.Window.setFooterHeight then
        ns.UI.Window.setFooterHeight(layout.height)
      end
    end
  end

  -- Theme.sizes changed (font size options): new line heights, Top finds
  -- places and /h column width; the next Set re-stacks the table and resizes
  -- the footer and the Top finds box.
  function summary:ApplySizes()
    rateW = rateColumnWidth()
    -- Measure the amounts again in the new font (an outline, a size).
    for _, key in ipairs(Summary.ROWS) do
      ns.UI.Coins.clear(cells[key].value)
      ns.UI.Coins.clear(cells[key].rate)
    end
    for i = 1, MAX_TOP do
      ns.UI.Coins.clear(self.rows[i].value)
      ns.UI.Coins.clear(self.rows[i].card.value)
      -- The names are measured again in the new font.
      self.rows[i].card.name:SetText("")
    end
    self.cards = T.style.topCards == true
    titles.frame:SetHeight(S.footerRowHeight)
    for _, key in ipairs(Summary.ROWS) do cells[key].frame:SetHeight(S.footerRowHeight) end
    notesFrame:SetHeight(S.footerNoteHeight)
    for i = 1, MAX_TOP do placeTopRow(self.rows[i].frame, i) end
    placeValue(titles.value, titles.frame, true)
    placeRate(titles.rate, titles.frame)
    for _, key in ipairs(Summary.ROWS) do placeRate(cells[key].rate, cells[key].frame) end
    self.footerHeight, self.height, self.barHeight = nil, nil, nil
    if self.grid then self.grid:ApplySizes() end
    self:Set(self.view, self.session or nil, self.now or nil)
  end

  function summary:SetNotes(view)
    local text, orange = Summary.notesText(view, ns.UI.Ledger and ns.UI.Ledger.unpricedFirst)
    local totals = type(view) == "table" and view.totals
    notesFrame:EnableMouse(type(totals) == "table" and (tonumber(totals.unpriced) or 0) > 0)
    if not text then return end
    W.setTextColor(notes, orange and stale or ink)
    notes:SetText(text)
  end

  -- Lays one card out (skin Graphite): the name takes what is left between the
  -- icon and the value, so the quantity right after it always stays visible.
  -- `valueW`: the width of the values' coin column.
  local function layoutCard(entry, valueW)
    local c = entry.card
    local left = S.topCardPad + (c.icons and (S.topCardIcon + S.topCardTextGap) or 0)
    c.name:ClearAllPoints()
    c.name:SetPoint("LEFT", c.frame, "LEFT", left, 0)
    local w = entry.frame:GetWidth()
    if type(w) ~= "number" or w <= 0 then return end
    c.name:SetWidth(0) -- auto width, to read the natural text width
    local chipW = c.chip:IsShown() and c.chip:GetWidth() or 1
    if type(chipW) ~= "number" then chipW = 1 end
    local qtyW = c.qty:GetStringWidth()
    if type(qtyW) ~= "number" then qtyW = 0 end
    local right = 2 + S.gripSize + chipW + S.topCardTextGap + (valueW or 0) + S.topCardTextGap
    c.name:SetWidth(ns.UI.Rows.nameFit(w - left - right, qtyW, c.name:GetStringWidth()))
  end

  -- Fills one card from a Summary.topLines entry.
  local function fillCard(entry, l)
    local c = entry.card
    local r, g, b = T.qualityColor(l.quality)
    local icons = ns.UI.Rows.showIcons()
    c.icons = icons
    c.edge:SetShown(icons)
    c.icon:SetShown(icons)
    if icons then
      c.edge:SetColorTexture(r, g, b, 1)
      c.icon:SetTexture(l.icon)
    end
    W.setTextRGB(c.name, r, g, b, 1)
    c.name:SetText(l.name)
    c.qty:SetText(l.qty)
    ns.UI.Coins.set(c.value, l.copper, l.value)
    -- The filled chip of the counted value's source, as wide as the widest
    -- one of the list; the right edge keeps clear of the resize grip.
    ns.UI.Rows.setSourceTag(c.chip, l.source, ns.UI.Rows.widestSource)
    c.chip:SetAlpha(l.hideTag and 0 or 1)
    W.snapPoint(c.chip, "RIGHT", c.frame, "RIGHT", -(2 + S.gripSize), 0)
  end

  -- Top finds: up to MAX_TOP lines or cards; the box collapses without any.
  function summary:SetTop(top)
    local lines = Summary.topLines(top)
    local cards = T.style.topCards == true
    if cards ~= self.cards then
      self.cards = cards
      for i = 1, MAX_TOP do placeTopRow(self.rows[i].frame, i) end
    end
    local values = {}
    for i = 1, MAX_TOP do
      local w, l = self.rows[i], lines[i]
      if l then
        w.plain:SetShown(not cards)
        w.card.frame:SetShown(cards)
        if cards then
          fillCard(w, l)
          values[#values + 1] = w.card.value
        else
          local r, g, b = T.qualityColor(l.quality)
          W.setTextRGB(w.name, r, g, b, 1)
          w.name:SetText(l.name)
          w.qty:SetText(l.qty)
          ns.UI.Coins.set(w.value, l.copper, l.value)
          values[#values + 1] = w.value
        end
        w.tooltipLink, w.link = l.tooltipLink, l.link
        w.frame:Show()
      else
        w.frame:Hide()
      end
    end
    local valueW = ns.UI.Coins.align(values)
    self.cardValueW = valueW
    if cards then
      for i = 1, MAX_TOP do
        if lines[i] then layoutCard(self.rows[i], valueW) end
      end
    end
    -- Option "showTopFinds" off: the block stays collapsed.
    local shown = ns.Util.setting("showTopFinds", true)
    local height = shown and Summary.topBoxHeight(#lines) or 0
    if height ~= self.height then
      self.height = height
      if ns.UI.Window and ns.UI.Window.setTopBoxHeight then
        ns.UI.Window.setTopBoxHeight(height)
      end
    end
  end

  -- The amounts and rates of the table (the rates are the only texts that
  -- change with the clock; a tick redraws the values too, which is cheap).
  -- The stat tiles and the status bar (skin Graphite, Session tab) from the
  -- view, the session and the time; also on every clock tick.
  function summary:SetTiles(view, session, now)
    if not (self.grid and self.layout.tiles) then return end
    local tiles = ns.StatTiles.build(view, session, now)
    self.grid:SetTiles(tiles, self.layout.tiles)
    local opts = { now = now, dateFn = type(date) == "function" and date or os.date,
      includeGold = ns.Util.goldCounted(), questGold = ns.Util.questGoldCounted(),
      ignored = ns.db and ns.db.ignored or nil }
    local saved = ns.StatTiles.bestSaved(ns.chardb and ns.chardb.history, opts)
    self.grid:SetBar(ns.StatTiles.footer(view, session, saved))
  end

  function summary:SetValues(view)
    local texts = Summary.rowTexts(view)
    local values, rates = {}, {}
    for _, key in ipairs(Summary.ROWS) do
      local t, c = texts[key], cells[key]
      ns.UI.Coins.set(c.value, t.valueCopper, t.value)
      ns.UI.Coins.set(c.rate, t.rateCopper, t.rate)
      values[#values + 1], rates[#rates + 1] = c.value, c.rate
    end
    -- Each column in shared coin columns (the cells of hidden rows are hidden).
    ns.UI.Coins.align(values)
    ns.UI.Coins.align(rates)
  end

  -- The window's and the header's height decide the tiles' layout.
  local function readWindow()
    local frame = ns.UI.Window and ns.UI.Window.frame
    local w, header = Summary.window, frame and frame.header
    local height, hh = frame and frame:GetHeight(), header and header:GetHeight()
    w.height, w.header = num(height) and height or false, num(hh) and hh or false
  end

  function summary:Set(view, session, now)
    view = view or NONE
    self.view = view
    if session then self.session, self.now = session, now end
    readWindow()
    self:SetLayout(Summary.tableLayout(view))
    self:SetNotes(view)
    self:SetTop(view.top)
    self:SetValues(view)
    self:SetTiles(view, self.session or nil, self.now or nil)
  end

  -- Ledger part: everything on a full refresh, only the amounts on a clock tick.
  local part = {}
  function part:Update(view, session, now) summary:Set(view, session, now) end
  function part:Relayout() summary:ApplySizes() end
  function part:Tick(view, session, now)
    summary.view = view or NONE
    summary.session, summary.now = session or summary.session, now or summary.now
    summary:SetValues(summary.view)
    summary:SetTiles(summary.view, summary.session or nil, summary.now or nil)
  end
  if ns.UI.Ledger then ns.UI.Ledger.register(part) end

  -- A card's width follows the window: lay the cards out again.
  for i = 1, MAX_TOP do
    local entry = summary.rows[i]
    entry.frame:SetScript("OnSizeChanged", function()
      if summary.cards and entry.frame:IsShown() then layoutCard(entry, summary.cardValueW) end
    end)
  end

  -- A taller or shorter window may switch the stat tiles between two rows and
  -- one row of small tiles (Summary.tileMode): redraw when it does.
  local frame = ns.UI.Window and ns.UI.Window.frame
  if frame then
    frame:HookScript("OnSizeChanged", function()
      if not summary.layout.tiles then return end
      readWindow()
      if Summary.tileMode() ~= summary.layout.tiles then summary:Set(summary.view, summary.session or nil, summary.now or nil) end
    end)
  end

  -- A skin with other Top finds or source tags (Graphite): sizes, minimum
  -- window height and the whole window are laid out again. Widgets.onSkin
  -- runs after every skin pick and part change; only a change of the flags
  -- needs this.
  local skinKey = Summary.skinKey()
  W.onSkin(function()
    if Summary.skinKey() == skinKey then return end
    skinKey = Summary.skinKey()
    if ns.UI.Fonts and ns.db then ns.UI.Fonts.applySizes(ns.db) end
    if ns.UI.Ledger and ns.UI.Ledger.relayout then ns.UI.Ledger.relayout() end
  end)

  Summary.instance = summary
  return summary
end
