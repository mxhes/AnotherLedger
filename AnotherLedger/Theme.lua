local ADDON, ns = ...

-- All look-and-feel values live here so the art can be swapped in one place.
local Theme = {}

Theme.textures = {
  -- The addon's logo (ledger book with the AL coin): minimap and broker icon.
  -- Drawn by tools/render_logo.py; no extension, the client finds the .tga.
  logo = "Interface\\AddOns\\AnotherLedger\\Media\\Logo",
  -- No certain retail leather path; a flat tile tinted with colors.panelTint.
  parchment = "Interface\\Buttons\\WHITE8X8",
  -- Rounded window edge (tinted with colors.panelBorder); the fill sits inside
  -- its curve (sizes.backdropInset), so the corners read round.
  frameBorder = "Interface\\Tooltips\\UI-Tooltip-Border",
  rowHighlight = "Interface\\Buttons\\WHITE8X8",
  -- Gold per hour graph in tooltips: one flat bar per stretch (Tooltip.barsText).
  graphBar = "Interface\\Buttons\\WHITE8X8",
  -- Daily farm strip: a star, tinted with colors.dailyFarm.
  dailyFarm = "Interface\\Common\\FavoritesIcon",
  -- History Mobs rows: a mob or a gathering node.
  mob = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
  node = "Interface\\Icons\\Trade_Mining",
  resizeGrip = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up",
  -- Options button: a gear-like trade icon, present in every client.
  optionsIcon = "Interface\\Icons\\Trade_Engineering",
  -- Bronze buttons: a thin 1 px edge (tinted per state) and the icon glyphs.
  buttonEdge = "Interface\\Buttons\\WHITE8X8",
  iconGear = "Interface\\Icons\\Trade_Engineering",
  iconClose = "Interface\\Buttons\\UI-StopButton",
  buttonHighlight = "Interface\\Buttons\\ButtonHilight-Square",
  -- Mode button arrow: a plain white triangle pointing right (turned up / down
  -- by Widgets.arrowCoords, tinted with the button text color).
  arrow = "Interface\\ChatFrame\\ChatFrameExpandArrow",
  -- Thin rounded edge of the tab buttons (tinted with colors.tabBorder*).
  tabBorder = "Interface\\Tooltips\\UI-Tooltip-Border",
  -- Skins (Theme.skins): the addon's own textures, drawn by
  -- tools/render_skins.py; grey-scale, tinted with the theme colors.
  skinDotted = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\Dotted",
  -- Backdrop edge strip of the Rounded border (1 unit line, rounded corners).
  skinRounded = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\Rounded",
  -- Rounded boxes (Widgets.roundedBox; chips, cards, tiles, pills,
  -- ranking rows): a 16 x 16 white rounded square per corner radius in screen
  -- pixels (roundFill<R> filled, roundLine<R> its 1 px outline), cut into nine
  -- pieces and tinted. Radii: Widgets.ROUND_FILL_RADII / ROUND_LINE_RADII.
  roundFill3 = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\Round3",
  roundFill4 = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\Round4",
  roundFill6 = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\Round6",
  roundLine4 = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\RoundLine4",
  roundLine6 = "Interface\\AddOns\\AnotherLedger\\Media\\Skins\\RoundLine6",
}

Theme.fonts = {
  title = "GameFontNormal",
  body = "GameFontHighlight",
  number = "GameFontHighlight",
  small = "GameFontHighlightSmall",
  rowSmall = "GameFontHighlightSmall", -- second and third line of a list row
  -- Filled source chip (Vendor / Auction / Destroy; every skin): the row's
  -- small size, set in capitals. Bold font (Theme.boldFonts).
  chipTag = "GameFontHighlightSmall",
  -- Name and value of a Top finds card: the totals font's size, bold.
  topCardBold = "GameFontHighlight",
  -- Stat tiles and the footer bar of the Session tab: label, value (big and,
  -- in the one-row layout, small) and sub-line of a tile, and the bar's text.
  -- The px sizes are in Theme.fontPx (the game font only lends its file); the
  -- labels and values are bold (Theme.boldFonts).
  statLabel = "GameFontHighlightSmall",
  statValue = "GameFontHighlight",
  statValueSmall = "GameFontHighlight",
  statSub = "GameFontHighlightSmall",
  statBar = "GameFontHighlight",
  statBarBold = "GameFontHighlight",
  -- Compact stat strip and footer bar: the strip's label (10 px) and value
  -- (16 px, bold) and the bar's text (11 px).
  compactStatLabel = "GameFontHighlightSmall",
  compactStatValue = "GameFontHighlight",
  compactBar = "GameFontHighlightSmall",
  -- Summary (footer table, Top finds): about 12 pt; column titles and the notes
  -- line stay small.
  summary = "GameFontHighlight",
  summaryMarker = "GameFontHighlightSmall",
  topHeader = "GameFontHighlightLarge",
  tab = "GameFontHighlight", -- tab labels, white (dimmed through colors.tabText)
  topRow = "GameFontHighlight", -- the quantity on a Top finds card
  button = "GameFontHighlightSmall", -- white; the disabled state stays gray
  buttonHighlight = "GameFontHighlightSmall",
  buttonDisabled = "GameFontDisableSmall",
  file = "Fonts\\FRIZQT__.TTF",
}

-- The addon's own fonts (Media/Fonts; Inter is the Modern and Graphite
-- skins' font).
Theme.fontFiles = {
  inter = "Interface\\AddOns\\AnotherLedger\\Media\\Fonts\\Inter-Regular.ttf",
  interSemiBold = "Interface\\AddOns\\AnotherLedger\\Media\\Fonts\\Inter-SemiBold.ttf",
}
-- The bold font objects (chips, cards, stat tiles, the compact strip, the
-- ranking rows). They follow the option "fontFace" like every font; only
-- with Inter they take its semibold (Theme.boldFace).
Theme.boldFonts = {}
for _, key in ipairs({ "chipTag", "topCardBold", "statLabel", "statValue", "statValueSmall", "statBarBold",
    "compactStatLabel", "compactStatValue" }) do
  Theme.boldFonts[key] = true
end
-- Pure. The typeface of a bold font object when the option "fontFace" is
-- `chosen` ("default" or a file): Inter's semibold for Inter, else the chosen
-- face itself (the game font of the object for "default").
function Theme.boldFace(chosen)
  if chosen == Theme.fontFiles.inter then return Theme.fontFiles.interSemiBold end
  return chosen
end
-- Font objects with a px size of their own (the game font of the same key
-- gives only the file); scaled by their group's size option (UI/Fonts.lua).
Theme.fontPx = { statLabel = 10, statValue = 22, statValueSmall = 14, statSub = 11, statBar = 12, statBarBold = 12,
  compactStatLabel = 10, compactStatValue = 16, compactBar = 11 }

-- Dark leather look: a dark warm brown panel with light text and the real,
-- bright game coin / quality colors. tests/test_theme.lua pins the contrast.
Theme.colors = {
  -- Body text: white. The colors the "Colors" options change (Options.lua,
  -- COLOR_OPTIONS) are overwritten in place by Theme.setColor; their defaults
  -- in DB.defaults.settings match these values (tests/test_options.lua).
  ink = { 1, 1, 1, 1 },
  -- Age tag of stale prices: bright orange (ff8a4a).
  stale = { 1.00, 0.54, 0.29, 1 },
  -- Section title (Top finds): white.
  sectionTitle = { 1, 1, 1, 1 },
  -- Label of the line that holds a row's value (best of vendor / AH / DE).
  best = { 1.00, 0.82, 0.00, 1 },
  -- Daily farm strip text (header row between the filters and the tabs).
  dailyFarm = { 1.00, 0.82, 0.00, 1 },
  -- The in-game gold (ffd100).
  gold = { 1.00, 0.82, 0.00, 1 },
  -- Bright gold for lines (divider, edge, filter underline); not for text.
  goldLine = { 1.00, 0.82, 0.20, 1 },
  -- Divider between the footer summaries and Top finds below them (goldLine at
  -- partial alpha). Window stack, top to bottom: header, list, footer, Top finds.
  divider = { 1.00, 0.82, 0.20, 0.85 },
  -- Row flash: soft warm glow, strong one brighter (alpha highlight on dark).
  -- Thin line between ledger rows: goldLine at low alpha (quiet but visible).
  rowSeparator = { 1.00, 0.82, 0.20, 0.20 },
  flashNormal = { 1.00, 0.90, 0.60, 0.22 },
  flashStrong = { 1.00, 0.80, 0.35, 0.45 },
  -- Dark warm leather brown.
  -- Fully opaque: the Opacity option scales this alpha, so 100% is solid.
  panelTint = { 0.15, 0.10, 0.06, 1 },
  -- Border tint (a shade lighter and warmer than the panel so the frame reads).
  panelBorder = { 0.55, 0.42, 0.24, 1 },
  -- Real game coin colors.
  moneyGold = { 1.00, 0.82, 0.00, 1 },   -- ffd100
  moneySilver = { 0.780, 0.780, 0.812, 1 }, -- c7c7cf
  moneyCopper = { 0.929, 0.647, 0.373, 1 }, -- eda55f
  hint = { 0.68, 0.63, 0.55, 1 },
  -- TSM sale info under the item name: good / high, ok / medium, bad / low.
  marketGood = { 0.45, 0.85, 0.35, 1 },
  marketOk = { 0.95, 0.80, 0.40, 1 },
  marketBad = { 0.95, 0.38, 0.32, 1 },
  -- Source tags of a row's value (frame and text) and the Vendor / AH /
  -- Destroy labels of tooltips: cream, blue, grey.
  tagVendor = { 0.93, 0.87, 0.72, 1 },
  tagAh = { 0.50, 0.82, 1.00, 1 },
  tagDe = { 0.70, 0.70, 0.70, 1 },
  -- Bronze dark buttons (Widgets.buttonColors) and input boxes.
  buttonFill = { 0.10, 0.07, 0.04, 0.95 },
  -- Fill of the raised surfaces: stat tiles, Top finds cards, ranking rows,
  -- the idle period pills, the header bar and the status / footer bars. A
  -- little lighter than the panel so they read raised.
  surface = { 0.21, 0.14, 0.085, 1 },
  buttonEdge = { 0.55, 0.42, 0.24, 1 },
  buttonEdgeHover = { 1.00, 0.82, 0.20, 1 },
  buttonText = { 1, 1, 1, 1 },
  buttonTextDisabled = { 0.50, 0.46, 0.38, 1 },
  buttonWarnEdge = { 0.62, 0.24, 0.17, 1 },
  buttonWarnEdgeHover = { 0.90, 0.36, 0.26, 1 },
  buttonWarnText = { 1.00, 0.70, 0.62, 1 },
  inputFill = { 0.06, 0.04, 0.02, 0.95 },
  -- Column titles of the footer table (Value, /h): the hint color.
  columnTitle = { 0.68, 0.63, 0.55, 1 },
  -- Tab buttons: no fill of their own (they show the window background, so its
  -- opacity / brightness options apply), a thin tan edge on top and both sides,
  -- open at the bottom; the selected tab has a bright gold edge and a gold glow
  -- falling from its top edge. tabBorder is also the line under the tab row.
  tabBorder = { 0.62, 0.56, 0.45, 1 },
  tabBorderHover = { 0.86, 0.76, 0.52, 1 },
  tabBorderSelected = { 1.00, 0.82, 0.00, 1 },
  tabGlow = { 1.00, 0.84, 0.10, 0.55 },
  tabText = { 0.86, 0.86, 0.86, 1 },
  tabTextSelected = { 1, 1, 1, 1 },
  -- Rich tooltips (Tooltip.render): gold title and sub-headings, tan labels,
  -- white values (coins in the game colors), quiet notes, red warnings and
  -- green click hints, like the game's own tooltips.
  tipTitle = { 1.00, 0.82, 0.00, 1 },
  tipSection = { 1.00, 0.82, 0.00, 1 },
  tipLabel = { 0.80, 0.74, 0.62, 1 },
  tipValue = { 1, 1, 1, 1 },
  tipNote = { 0.68, 0.63, 0.55, 1 },
  tipWarn = { 0.95, 0.38, 0.32, 1 },
  tipHint = { 0.25, 0.90, 0.25, 1 },
  scrollTrack = { 0.93, 0.87, 0.72, 0.10 },
  scrollThumb = { 0.93, 0.87, 0.72, 0.45 },
}

-- ---------------------------------------------------------------------------
-- Color presets (option "colorPreset"): each sets every color above except the
-- fixed coin colors (item quality colors are fixed too, Theme.qualityColor).
-- Alphas stay as above. tests/test_theme.lua checks every preset is complete
-- and readable. The player's own presets (saved from the color options) are
-- kept by Options.lua in AnotherLedgerDB.colorPresets, on top of one of these.

Theme.FIXED_COLORS = { moneyGold = true, moneySilver = true, moneyCopper = true }
-- The game tooltip AnotherLedger tooltips are drawn on: near-black on every preset.
Theme.TOOLTIP_BG = { 0, 0, 0 }

-- Tooltip colors shared by the presets (the game tooltip stays dark).
local TIPS = {
  tipTitle = "ffd100", tipSection = "ffd100", tipLabel = "ccbd9e", tipValue = "ffffff",
  tipNote = "ada18c", tipWarn = "f26152", tipHint = "40e640",
}
local function withTips(colors, tips)
  for k, v in pairs(TIPS) do if colors[k] == nil then colors[k] = (tips and tips[k]) or v end end
  return colors
end

Theme.presets = {
  { id = "anotherledger", label = "AnotherLedger", colors = {} }, -- filled from Theme.colors below
  -- The Blizzard skin's colors, shared with AnotherHUD and AnotherBars:
  -- charcoal panel, bronze border, muted gold titles, Blizzard red buttons.
  { id = "blizzard", label = "Blizzard", colors = withTips({
    ink = "ffffff", stale = "ff8a4a", sectionTitle = "e6c35c", best = "ffd100", dailyFarm = "ffd100",
    gold = "e6c35c", goldLine = "c9a24a", divider = "c9a24a", rowSeparator = "c9a24a",
    flashNormal = "ffe699", flashStrong = "ffcc59",
    panelTint = "15120f", surface = "2b241c", panelBorder = "8c6a3a", hint = "9d9d9d", columnTitle = "9d9d9d",
    marketGood = "73d959", marketOk = "f2cc66", marketBad = "f26152",
    tagVendor = "eddeb8", tagAh = "80d1ff", tagDe = "b3b3b3",
    buttonFill = "8a2b12", buttonEdge = "c9a24a", buttonEdgeHover = "ffd100", buttonText = "ffffff",
    buttonTextDisabled = "8a7e6a", buttonWarnEdge = "9e3d2b", buttonWarnEdgeHover = "e65c42",
    buttonWarnText = "ffb39e", inputFill = "0e0c0a",
    tabBorder = "6b5532", tabBorderHover = "c9a24a", tabBorderSelected = "c9a24a", tabGlow = "f2d679",
    tabText = "d8cfbf", tabTextSelected = "ffffff", scrollTrack = "8c6a3a", scrollThumb = "c9a24a",
  }) },
  { id = "midnight", label = "Midnight", colors = withTips({
    ink = "ffffff", stale = "ff8a4a", sectionTitle = "ffffff", best = "ffd100", dailyFarm = "ffd100",
    gold = "ffd100", goldLine = "5b8fd9", divider = "5b8fd9", rowSeparator = "7fa6e0",
    flashNormal = "99c2ff", flashStrong = "66a3ff",
    panelTint = "081a2e", surface = "102c4a", panelBorder = "3d5a80", hint = "9aa8bd", columnTitle = "9aa8bd",
    marketGood = "73d959", marketOk = "f2cc66", marketBad = "f26152",
    tagVendor = "e0e6f0", tagAh = "80d1ff", tagDe = "b3b3b3",
    buttonFill = "0d2440", buttonEdge = "3d5a80", buttonEdgeHover = "82c5ff", buttonText = "ffffff",
    buttonTextDisabled = "66758a", buttonWarnEdge = "9e3d2b", buttonWarnEdgeHover = "e65c42",
    buttonWarnText = "ffb39e", inputFill = "050f1c",
    tabBorder = "4d6a91", tabBorderHover = "82a8d9", tabBorderSelected = "82c5ff", tabGlow = "4d9fff",
    tabText = "d0d8e4", tabTextSelected = "ffffff", scrollTrack = "c0d0e8", scrollThumb = "82a8d9",
  }) },
  -- The Modern skin's colors: navy panel, amber titles, sky blue accents
  -- (the Superdesign board "AnotherLedger Modern skin").
  { id = "polaris", label = "Polaris", colors = withTips({
    ink = "ffffff", stale = "ff8a4a", sectionTitle = "ffffff", best = "e6ba66", dailyFarm = "e6ba66",
    gold = "e6ba66", goldLine = "5f6f99", divider = "2e3650", rowSeparator = "2e3650",
    flashNormal = "80d1ff", flashStrong = "4db8ff",
    panelTint = "1c2234", surface = "262d44", panelBorder = "3a4566", hint = "9aa8bd", columnTitle = "9aa8bd",
    marketGood = "73d959", marketOk = "f2cc66", marketBad = "f26152",
    tagVendor = "e0e6f0", tagAh = "80d1ff", tagDe = "b3b3b3",
    buttonFill = "232a40", buttonEdge = "2e3650", buttonEdgeHover = "80d1ff", buttonText = "ffffff",
    buttonTextDisabled = "66758a", buttonWarnEdge = "9e3d2b", buttonWarnEdgeHover = "e65c42",
    buttonWarnText = "ffb39e", inputFill = "161b2a",
    tabBorder = "2e3650", tabBorderHover = "4d5a80", tabBorderSelected = "80d1ff", tabGlow = "80d1ff",
    tabText = "9aa8bd", tabTextSelected = "ffffff", scrollTrack = "2e3650", scrollThumb = "4d5a80",
  }, { tipTitle = "e6ba66", tipSection = "e6ba66", tipLabel = "ccbd9e" }) },
  { id = "tsm", label = "TSM-style", colors = withTips({
    ink = "ffffff", stale = "ff8a4a", sectionTitle = "ffffff", best = "f0b429", dailyFarm = "f0b429",
    gold = "f0b429", goldLine = "dbb431", divider = "dbb431", rowSeparator = "8fa3a8",
    flashNormal = "f0c75e", flashStrong = "f0b429",
    panelTint = "192428", surface = "26363b", panelBorder = "3a4a50", hint = "9aa5a8", columnTitle = "9aa5a8",
    marketGood = "73d959", marketOk = "f2cc66", marketBad = "f26152",
    tagVendor = "e6e6e6", tagAh = "6cc4f0", tagDe = "b3b3b3",
    buttonFill = "0a1519", buttonEdge = "3a4a50", buttonEdgeHover = "f0b429", buttonText = "ffffff",
    buttonTextDisabled = "66767a", buttonWarnEdge = "9e3d2b", buttonWarnEdgeHover = "e65c42",
    buttonWarnText = "ffb39e", inputFill = "0f1a1d",
    tabBorder = "3a4a50", tabBorderHover = "8fa3a8", tabBorderSelected = "f0b429", tabGlow = "f0b429",
    tabText = "c8d0d2", tabTextSelected = "ffffff", scrollTrack = "c8d0d2", scrollThumb = "8fa3a8",
  }, { tipTitle = "f0b429", tipSection = "f0b429" }) },
  { id = "graphite", label = "Graphite", colors = withTips({
    ink = "ececec", stale = "ff8a4a", sectionTitle = "ececec", best = "f2b632", dailyFarm = "f2b632",
    gold = "f2b632", goldLine = "f2b632", divider = "2e3036", rowSeparator = "2e3036",
    flashNormal = "f2c96b", flashStrong = "f2b632",
    panelTint = "17181b", surface = "202227", panelBorder = "3a3d44", hint = "9aa0aa", columnTitle = "9aa0aa",
    marketGood = "5fd35f", marketOk = "f2c14e", marketBad = "ff8a80",
    tagVendor = "f2c14e", tagAh = "8cc4ff", tagDe = "ff9b8f",
    buttonFill = "202227", buttonEdge = "3a3d44", buttonEdgeHover = "f2b632", buttonText = "ececec",
    buttonTextDisabled = "6b6f78", buttonWarnEdge = "9e3d2b", buttonWarnEdgeHover = "e65c42",
    buttonWarnText = "ffb39e", inputFill = "111214",
    tabBorder = "2e3036", tabBorderHover = "6b6f78", tabBorderSelected = "f2b632", tabGlow = "f2b632",
    tabText = "9aa0aa", tabTextSelected = "ececec", scrollTrack = "2e3036", scrollThumb = "6b6f78",
  }, { tipTitle = "f2b632", tipSection = "f2b632", tipLabel = "b8bdc6" }) },
}

do -- AnotherLedger = the colors above, so it can never drift from them.
  local own = Theme.presets[1].colors
  for key, c in pairs(Theme.colors) do
    if not Theme.FIXED_COLORS[key] then
      own[key] = string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5),
        math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
    end
  end
end

-- Seconds a looted row's flash takes to fade.
Theme.durations = {
  flashNormal = 1.0,
  flashStrong = 2.2,
}

Theme.sizes = {
  minWidth = 350,
  -- Window chrome 2 * 12 + header 84 (filters, buttons, tabs) + Top finds (3
  -- cards) 114 + 4 list rows (4 * 30) + footer 72 = 414 (tests/test_summary.lua
  -- recomputes it).
  minHeight = 414,
  minListRows = 4,
  -- The Session tab's two-row stat tiles need the list to keep
  -- this many rows; a shorter window shows one row of small tiles instead
  -- (Summary.tileMode).
  statGridListRows = 3,
  -- Two text lines: name and Vendor, then Best (the better of AH and DE). The
  -- icon scales with the list text size (UI/Fonts.lua) like the row height.
  rowHeight = 30,
  iconSize = 20,
  scrollbarWidth = 10,
  scrollThumbHeight = 24,
  padding = 8,
  headerHeight = 84, -- three header rows: title/buttons, filters, tabs
  headerRowHeight = 28,
  -- Bronze buttons: edge thickness, fill inset, glyph padding of icon buttons.
  buttonEdge = 1,
  buttonInset = 1,
  iconButtonPad = 3,
  buttonTextPad = 6, -- a label longer than the button is cut off this far inside
  -- Mode button arrow: inset of the arrow texture inside its 20 px square.
  arrowPad = 4,
  -- Compact mode: default size and minimum; the title's double-click area.
  compactWidth = 260,
  compactHeight = 210,
  compactMinWidth = 240, -- title, clock, mode, gear and close in one row
  compactMinHeight = 190, -- >= UI.Compact.requiredHeight() (the four-drop strip)
  compactRowHeight = 16,
  -- Gold per hour graph in tooltips: height of the tallest bar and the
  -- width all bars share (each bar 2 to 10 px).
  graphHeight = 36,
  graphWidth = 180,
  -- The session goal's progress: a bar of this height over the divider under
  -- the rate (color `gold`), as long as the share of the goal reached.
  compactGoalBarHeight = 3,
  -- Compact stat strip and footer bar: padding above and below the strip's text, its label and value line heights,
  -- the gap between columns and the narrowest a column may be (so three fit the
  -- 240 px minimum), the drop rows' height with their gap under the divider, and
  -- the footer bar's height, side padding and the gap between its two texts.
  -- The line heights, column width and bar height scale with the totals font
  -- (UI/Fonts.lua); the rest is fixed.
  compactStripPadY = 3,
  compactStripLabelHeight = 12,
  compactStripValueHeight = 20,
  compactColGap = 8,
  -- The one-line strip (a window too low or too narrow for the columns): pad
  -- above and below the value, and the gap between its label and the value.
  compactLinePad = 1,
  compactLineGap = 4,
  compactColMin = 64,
  compactChipRowHeight = 22,
  compactDropsGap = 2,
  compactBarHeight = 20,
  compactBarPad = 8,
  compactBarGap = 8,
  -- The hover area of the breakdown on the footer bar's right end, when the
  -- strip is not shown (at least this wide).
  compactHoverMin = 64,
  titleButtonWidth = 140,
  -- Star in front of the Daily farm strip.
  dailyFarmIcon = 16,
  -- Footer = the value table: a column-title line and the rows Items / Raw gold
  -- / Total, footerRowHeight each; footerHeight = 4 lines (the full session table).
  -- Summary.tableLayout gives the real height per view.
  footerRowHeight = 18,
  footerHeight = 72,
  -- Notes line under the table (filtered / unpriced / bank scan age), when shown.
  footerNoteHeight = 16,
  buttonHeight = 20,
  -- The AnotherLedger scan button on the auction house window (UI/ScanButton.lua):
  -- width, its offset below the window's bottom right corner and how many
  -- frame levels above the window it is drawn (nothing of the game's sits
  -- there; confirmed in the client).
  scanButtonWidth = 150,
  tradePeriodWidth = 80, -- the Trade tab's 7 days / 30 days / All button
  scanButtonX = -4,
  scanButtonY = -2,
  scanButtonLevel = 10,
  -- Tab buttons (header row 3, 28 px high): body height, edge size and the
  -- height of the selected tab's glow.
  tabHeight = 24,
  tabEdge = 12,
  tabGlowHeight = 12,
  tabUnderline = 2, -- the selected tab's underline (tabs "pills", "underline")
  -- Header bar: a strip behind the title row, from the window's inner edge
  -- (Theme.headerBarInset: inside the border, which differs per border;
  -- headerBarInset here is the Rounded border's) to headerBarPad below the
  -- row; the rule (headerBarRule high) is drawn along its bottom, so it sits
  -- under the row and moves nothing.
  headerBarInset = 4,
  headerBarRule = 2,
  headerBarPad = 2,
  tabTextPad = 10, -- space left and right of a label wider than widths.tab
  tabLine = 1, -- the line under the tab row (open below the selected tab)
  buttonGap = 2,
  timerWidth = 54,
  -- Extra width per glyph of an outlined font (option "fontOutline", seen in
  -- the client: Thick is about 1 px per letter wider than Thin). Added to the
  -- glyph estimates (summaryCharPx, markerCharPx) and the clock (8 glyphs).
  outlineGlyphPx = { OUTLINE = 1, THICKOUTLINE = 2 },
  -- Coin columns (UI/Coins.lua): space between the gold, silver and copper
  -- columns (about the space the one-line amounts had), and the line height
  -- of a cell while its font cannot be measured.
  coinGap = 3,
  coinHeight = 12,
  timerGlyphs = 8,
  -- An outlined text (with its coin icons) also draws a few px past the end
  -- the client measures (client screenshots: about 1 px Thin, 4 px Thick).
  -- Fonts.applySizes copies the current value to textOverhang, the room kept
  -- right of a right-aligned amount (rows, compact, footer).
  outlineOverhangPx = { OUTLINE = 2, THICKOUTLINE = 5 },
  textOverhang = 0,
  -- Source chips with an outline: the client centers the text a little too far
  -- left (screen px to move it right) and the outline needs more room above
  -- and below (screen px added to chipPadY). Copied by Fonts.applySizes to
  -- tagTextShift / tagPadExtra.
  outlineTagShiftPx = { OUTLINE = 2, THICKOUTLINE = 3 },
  outlineTagPadPx = { OUTLINE = 1, THICKOUTLINE = 1 },
  tagTextShift = 0,
  tagPadExtra = 0,
  topHeaderHeight = 22,
  -- Top finds cards: card height, gap between
  -- cards, item icon with its quality edge, padding left of the icon, gap
  -- between the card's parts.
  topCardHeight = 26,
  topCardGap = 4,
  topCardIcon = 20,
  topCardIconEdge = 2,
  topCardPad = 4,
  topCardTextGap = 6,
  -- Filled source chip: padding left and right of the text, screen pixels above and below it, height of the
  -- capitals as a share of the font size (Inter), to center them on whole pixels.
  chipPad = 6,
  chipPadY = 2,
  chipCapRatio = 0.73,
  -- Corner radii in screen pixels (the design's 3 px at a 15 px chip): the
  -- source chip (always), the pill of the period switch and the rank chip, and
  -- the Top finds cards, stat tiles and zone ranking rows; the last two kinds
  -- are square with the Bevel, Thin and Blizzard borders
  -- (Theme.surfaceRadius). Only 3, 4 and 6 have a texture
  -- (Theme.textures.round*); a box clamps its radius to half its height.
  chipRadius = 3,
  pillRadius = 4,
  cardRadius = 6,
  -- Stat tiles (Session tab): the line heights of the label, the value (big, or small in the one-row layout)
  -- and the sub-line, and the footer bar's height; they scale with the totals
  -- font (UI/Fonts.lua). The rest is fixed: padding inside a tile, gap between
  -- tiles (two rows / one row of four), the goal bar and its gap above, the
  -- bar's padding and the gap between its zone and its best today.
  statLabelHeight = 12,
  statValueHeight = 24,
  statValueSmallHeight = 18,
  statSubHeight = 13,
  statBarHeight = 24,
  statPadX = 8,
  statPadY = 5,
  statGap = 6,
  statGapSmall = 4,
  statGoalBar = 6,
  statGoalBarGap = 3,
  statBarPad = 8,
  statBarGap = 12,
  -- Zones period pills and ranking rows (History > Zones). A pill: height inside the 28 px sub-tab row, padding left
  -- and right of its label, the gap between pills. A ranking row: padding left
  -- and right, above and below, the height of its first line (name and rate;
  -- scales with the totals font like the chip's height), the bar under it and
  -- its gap above and below (the third line is statSubHeight high), the gap
  -- between rows (and under the last), the rank chip's padding and the gap
  -- between the name, the sessions note and the rate. UI/ZoneRanking.rowHeight
  -- adds them up (48 px by default).
  pillHeight = 24,
  pillPad = 10,
  pillGap = 4,
  rankPadX = 8,
  rankPadY = 4,
  rankLine1Height = 17,
  rankBar = 4,
  rankBarGap = 3,
  rankGap = 4,
  rankChipPad = 6,
  rankChipHeight = 15,
  rankTextGap = 6,
  dividerHeight = 2,
  -- Estimated average glyph widths in FRIZQT (px) of the 12 pt summary font and
  -- the 10 pt marker font; Summary.tableWorstWidth() budgets with them.
  summaryCharPx = 6.6,
  markerCharPx = 5.5,
  -- The same estimates for the overflow test (tests/test_overflow.lua): 12 pt
  -- fonts (titles, tabs, option labels) and the 10 pt button font. The client
  -- measures the real widths (Widgets.fitButton, Ledger.measureHeader).
  charPx = 6.6,
  smallCharPx = 5.5,
  gripSize = 16,
  -- Option "snapToGrid": how close (px) an edge or the center has to be to an
  -- Edit Mode grid line to snap onto it.
  gridSnapDistance = 12,
  -- Ledger row geometry (Rows.worstCase / Rows.blockLayout). Text inset with the
  -- icon (Rows.textLeft) = rowIconInset + iconSize + rowIconGap; rowRightInset is
  -- the right edge of the Vendor / Best block.
  rowIconInset = 2,
  rowIconGap = 5,
  -- Text inset of a row without its icon (option "showIcons" off).
  rowTextLeftNoIcon = 4,
  rowRightInset = 4,
  -- Window chrome around the row area: 2 * (padding 8 + 4) + scrollbar 10 + 2.
  rowChrome = 36,
  -- Space between the top/bottom row edge and the two text lines (3: the
  -- source tag's frame keeps clear of the separator above the row).
  rowLineInset = 3,
  -- Separator at the bottom edge of a row (inside the row height): thickness and
  -- left inset (= the icon's left edge).
  rowSeparator = 1,
  rowSeparatorInset = 2,
  -- Minimum width of the name column (name + quantity).
  rowNameMin = 90,
  -- Gap between the name column and the Vendor/AH block; between the name and
  -- the quantity; between the AH amount and its age tag.
  rowNameGap = 6,
  rowQtyGap = 4,
  rowTagGap = 3,
  -- Fixed FALLBACK widths, used only while the runtime font measurement
  -- (Rows.attach) returns nothing; measured widths + rowMeasurePad replace them.
  rowQtyW = 36,
  rowLabelGap = 2,
  rowVendorColW = 84,
  -- Source chip after the value (Vendor / AH / DE): fallback width while the
  -- font cannot be measured, fallback height while the font size is unknown;
  -- rowTagW: fallback width of the age tag.
  rowSourceW = 52,
  rowTagHeight = 12,
  rowTagW = 36,
  -- Padding added around each measured string width.
  rowMeasurePad = 2,
  gripInset = 4,
  -- Window edge: the game tooltip's proportions (16 px edge, fill inset 5 px),
  -- so the square fill stays hidden behind the rounded corners.
  backdropTile = 16,
  backdropEdge = 16,
  backdropInset = 5,
  -- Skins: how far the Sunken list box reaches past the list (inside the
  -- window padding).
  listBoxPad = 3,
  -- Rounded border: edge size of the strip (4 unit corner radius) and the
  -- fill inset under its 1 unit line.
  roundedEdge = 8,
  roundedInset = 1,
  -- Blizzard border (Theme.blizzard): the frame's title bar takes this much
  -- more room above the header (the title sits in the bar); the stone fill
  -- starts this far inside the frame, under the metal edge; the round badge
  -- (size, offset of its top left corner from the frame's) and the title's
  -- and title bar buttons' offset from the frame's top; the header plate of
  -- the compact frame (height, how far it reaches above the frame, text pad).
  blizzardTop = 14,
  blizzardFillInset = 4,
  blizzardPortrait = 60,
  blizzardPortraitX = -5,
  blizzardPortraitY = 7,
  blizzardBadgeRoom = 48, -- header row 1 keeps clear of the badge
  blizzardTitleY = -4,
  blizzardBarButtonX = -2,
  blizzardBarButtonY = -1,
  blizzardPlateHeight = 26,
  blizzardPlateRise = 12,
  blizzardPlatePad = 24,
  blizzardTile = 256, -- tile size of the stone and marble textures
}

-- Button / box widths of the header rows. Row 1 at the 350 px minimum is
-- 326 px wide (350 - 2 * (padding 8 + 4)): buttons 38 (Start / Stop) + 40 (reset)
-- + 20 (mode) + 20 (options) + 20 (close) = 138 plus four 2 px gaps = 146, timer
-- 54 + 6 px gap, leaving ~120 px for the title (~95 px).
-- Row 2: quality 78 ("Quality 5/8") + min 44 + sort 78 + three 2 px gaps (plus
-- ~8 px of inset) = ~214, leaving ~112 px for the flexible search box, ~92 px
-- while the clear button (18 + 2) shows.
-- minWidth 350 is the header's budget above; the footer table needs less
-- (Summary.tableWorstWidth, ~278 px of the 326 px content width).
Theme.widths = {
  header = { toggle = 38, reset = 40, hide = 20, options = 20, mode = 20 },
  filter = { quality = 78, min = 44, sort = 78, clear = 18, searchMin = 60 },
  tab = 72, -- tab buttons in header row 3
}

-- Options window (UI/OptionsPanel.lua): two columns of sections, one option
-- per row: the label left, the control right-aligned (a dropdown or a text box
-- `control` wide, a slider with its value in `slider`, a number box, a switch);
-- an action button spans the column. The column fits the longest label with
-- its control (German too). The row heights per option type are Options.HEIGHTS.
Theme.options = {
  columnWidth = 300,
  columnGap = 24,
  titleHeight = 22, -- the window title above the category list
  -- The category list on the left (UI/OptionsPanel.lua Panel.nav)
  navWidth = 120, -- at least; wider when a label needs it
  navItemHeight = 24,
  navItemGap = 2,
  navBar = 2, -- the accent bar on the chosen category
  navTextPad = 10,
  navGap = 17, -- between the list and the options (the divider in its middle)
  control = 160, -- width of a dropdown or a text box
  chevron = 16, -- room at the right end of a dropdown for its arrow
  slider = 150, -- a slider's track and its value text together
  sliderValueMin = 40, -- the value text is at least this wide
  sliderTrackMin = 50,
  labelGap = 8, -- between a row's label and its control
  switchWidth = 28, -- the pill of a switch
  switchHeight = 14,
  switchRadius = 6,
  switchKnob = 10,
  switchKnobRadius = 4,
  switchPad = 2, -- the knob's inset in the pill
  switchRow = 20, -- height of the clickable row of a switch
  swatch = 16,
  numberBox = 80,
  boxHeight = 18,
  inactiveAlpha = 0.45, -- an option that does nothing right now (Options.inactive)
}

-- Pure. A color with r, g, b multiplied by `k` (clamped to 0..1); alpha kept.
function Theme.scaleColor(c, k)
  if type(k) ~= "number" or k ~= k then k = 1 end
  local function ch(v) return math.min(1, math.max(0, (v or 0) * k)) end
  return { ch(c[1]), ch(c[2]), ch(c[3]), c[4] or 1 }
end

-- Pure. "rrggbb" (a leading "#" allowed, any case) -> r, g, b in 0..1; nil
-- for anything else.
function Theme.hexToRGB(hex)
  if type(hex) ~= "string" then return nil end
  local r, g, b = hex:match("^#?(%x%x)(%x%x)(%x%x)$")
  if not r then return nil end
  return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

-- Pure. A color {r, g, b[, a]} -> "rrggbb" (lower case; alpha left out).
function Theme.colorToHex(c)
  local function byte(v) return math.min(255, math.max(0, math.floor((v or 0) * 255 + 0.5))) end
  return string.format("%02x%02x%02x", byte(c[1]), byte(c[2]), byte(c[3]))
end

-- Pure. r, g, b (0..1) -> hue, saturation, value (all 0..1). Greys have hue 0.
function Theme.rgbToHsv(r, g, b)
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local d = max - min
  local s = max > 0 and d / max or 0
  local h = 0
  if d > 0 then
    if max == r then
      h = ((g - b) / d) % 6
    elseif max == g then
      h = (b - r) / d + 2
    else
      h = (r - g) / d + 4
    end
    h = h / 6
  end
  return h, s, max
end

-- Pure. hue, saturation, value (0..1; hue wraps) -> r, g, b (0..1).
function Theme.hsvToRgb(h, s, v)
  h = (h % 1) * 6
  local i = math.floor(h)
  local f = h - i
  local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
  if i == 0 then return v, t, p end
  if i == 1 then return q, v, p end
  if i == 2 then return p, v, t end
  if i == 3 then return p, q, v end
  if i == 4 then return t, p, v end
  return v, p, q
end

-- Pure. The color r, g, b with saturation `s` (0..1); hue and value kept.
-- `hue` (optional) is used for greys, which have none of their own.
function Theme.withSaturation(r, g, b, s, hue)
  local h, old, v = Theme.rgbToHsv(r, g, b)
  if old == 0 and hue then h = hue end
  s = math.min(1, math.max(0, s or 0))
  return Theme.hsvToRgb(h, s, v)
end

-- Sets the r, g, b of Theme.colors[key] from "rrggbb", in place (every UI part
-- holding the table sees the new color; alpha kept). Returns the table, or
-- nil for an unknown key or bad hex.
function Theme.setColor(key, hex)
  local c = Theme.colors[key]
  local r, g, b = Theme.hexToRGB(hex)
  if type(c) ~= "table" or not r then return nil end
  c[1], c[2], c[3] = r, g, b
  return c
end

-- The preset with this id, or nil.
function Theme.preset(id)
  for _, p in ipairs(Theme.presets) do
    if p.id == id then return p end
  end
  return nil
end

-- Sets every color of the preset `id` in place (alpha kept); an unknown id
-- gets the AnotherLedger look. Returns { [color table] = true } of the colors set
-- (for Widgets.recolor).
function Theme.applyPreset(id)
  local p = Theme.preset(id) or Theme.presets[1]
  local changed = {}
  for key, hex in pairs(p.colors) do
    local c = Theme.setColor(key, hex)
    if c then changed[c] = true end
  end
  return changed
end

-- ---------------------------------------------------------------------------
-- Skins (options "skin", "skinBorder", ...): the shape of the window border,
-- the buttons, the lines and the tabs, and the Sunken list box. Every skin
-- draws the same layout (source chips, Top finds cards, stat tiles, the
-- compact strip, the Zones pills and ranking rows, the header bar); a skin
-- changes only its look. The window background is flat (textured
-- backgrounds are planned: tools/render_skins.py).
-- They never change colors: every style is tinted with Theme.colors.

-- The choices of each part, in option order.
Theme.skinParts = {
  border = { "rounded", "round", "bevel", "thin", "blizzard" },
  buttons = { "bronze", "raised", "flat", "blizzard" },
  lines = { "zebra", "gold", "groove", "plain", "dotted" },
  tabs = { "pills", "underline", "folder", "blizzard" },
}

-- Graphite is the default of new profiles (DB.defaults); Modern is the look
-- before it and Classic the one before that. Modern, Graphite and Blizzard
-- also bring their font (option "fontFace") and color preset ("colorPreset"):
-- `font` / `preset`, set when the skin is picked.
Theme.skins = {
  { id = "modern", label = "Modern", border = "rounded", buttons = "flat",
    lines = "zebra", listBox = true, tabs = "pills",
    font = Theme.fontFiles.inter, preset = "polaris" },
  -- Graphite: charcoal and gold; tabs are labels with an underline.
  { id = "graphite", label = "Graphite", border = "rounded", buttons = "flat", lines = "plain", listBox = true,
    tabs = "underline", font = Theme.fontFiles.inter, preset = "graphite" },
  -- Blizzard: the game's own window frame, red buttons, input boxes and stone
  -- backgrounds (Theme.blizzard), Friz Quadrata and the Blizzard colors.
  { id = "blizzard", label = "Blizzard", border = "blizzard", buttons = "blizzard",
    lines = "zebra", listBox = true, tabs = "blizzard",
    font = "Fonts\\FRIZQT__.TTF", preset = "blizzard" },
  { id = "classic", label = "Classic", border = "round", buttons = "bronze",
    lines = "gold", listBox = false, tabs = "folder" },
  { id = "forge", label = "Forge", border = "bevel", buttons = "raised",
    lines = "groove", listBox = true, tabs = "folder" },
  { id = "slate", label = "Slate", border = "thin", buttons = "flat",
    lines = "plain", listBox = false, tabs = "folder" },
}

-- How the styles shade the theme colors: the dark edge lines, the groove's
-- dark / light line, the raised buttons' light / dark edge, how far Plain
-- moves a line color toward grey and the panel, the Sunken list fill.
-- Strong on purpose: the dark presets swallow small differences (client).
Theme.skinScales = {
  edgeDark = 0.2, edgeLight = 1.7, grooveDark = 0.3, grooveLight = 2.0,
  raisedLight = 3.5, raisedDark = 0.3, plainMix = 0.5, listBox = 0.5,
  -- Zebra: every other row lifted toward the text color by this much.
  zebra = 0.04,
  -- Pill tabs: the chosen tab's fill is the button fill lifted by this much,
  -- so it stands out from the window background.
  pillSelected = 1.6,
  -- Blizzard border: the stone texture is mid grey, so the panel color is
  -- lifted by this much before it tints it (the result reads about as dark
  -- as the flat panel); the marble of the sunken list the same.
  blizzardStone = 2.4,
  blizzardInset = 2.0,
  -- Blizzard tabs: the idle tab's fill (the panel color lifted) and the
  -- chosen tab's (its glow color darkened).
  blizzardTab = 1.8,
  blizzardTabSelected = 0.35,
  -- Filled source chip: the tag color this far over the panel color.
  chipMix = 0.2,
  -- The chosen period pill (Zones): the gold this far over the panel color.
  pillMix = 0.15,
}

-- The Blizzard skin's game art (border, buttons and tabs "blizzard"). Every
-- name here is the game's own; the code checks an atlas exists
-- (Widgets.hasAtlas) and falls back to the addon's own drawing when it does
-- not. Checked in the client on WoW Forever (2026-12-03).
Theme.blizzard = {
  -- NineSliceUtil layouts: the window frame with the round portrait corner
  -- (ledger and options), and the Game Menu's dialog frame (compact).
  layoutPortrait = "PortraitFrameTemplate",
  layoutPlain = "ButtonFrameTemplateNoPortrait",
  layoutCompact = "Dialog",
  -- Tiled backgrounds: the window (stone) and the sunken list (marble).
  background = "Interface\\FrameGeneral\\UI-Background-Rock",
  inset = "Interface\\FrameGeneral\\UI-Background-Marble",
  -- The badge in the portrait corner: the addon's logo cut round.
  portraitMask = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
  -- The header plate of the compact (dialog) frame.
  plateLeft = "UI-Frame-DiamondMetal-Header-CornerLeft",
  plateCenter = "_UI-Frame-DiamondMetal-Header-Tile",
  plateRight = "UI-Frame-DiamondMetal-Header-CornerRight",
  -- Red panel button (UIPanelButtonTemplate): left / center / right per state.
  button = {
    normal = { "128-RedButton-Left", "_128-RedButton-Center", "128-RedButton-Right" },
    pressed = { "128-RedButton-Left-Pressed", "_128-RedButton-Center-Pressed", "128-RedButton-Right-Pressed" },
    disabled = { "128-RedButton-Left-Disabled", "_128-RedButton-Center-Disabled", "128-RedButton-Right-Disabled" },
  },
  buttonHighlight = "128-RedButton-Highlight",
  -- Close button (UIPanelCloseButton).
  close = { normal = "RedButton-Exit", pressed = "RedButton-exit-pressed", disabled = "RedButton-Exit-Disabled" },
  closeHighlight = "RedButton-Highlight",
  -- Input box edge (InputBoxTemplate): one file, cut in left / middle / right.
  inputBorder = "Interface\\Common\\Common-Input-Border",
  inputCoords = { left = { 0, 0.0625, 0, 0.625 }, middle = { 0.0625, 0.9375, 0, 0.625 },
    right = { 0.9375, 1, 0, 0.625 } },
  inputEdge = 8, -- width of the left and right piece
  -- Search box magnifier (SearchBoxTemplate).
  magnifier = "common-search-magnifyingglass",
  -- Text color of the red buttons (the game's NORMAL_FONT_COLOR), fixed.
  buttonText = { 1.00, 0.82, 0.00, 1 },
  buttonTextHover = { 1, 1, 1, 1 },
  buttonTextDisabled = { 0.50, 0.50, 0.50, 1 },
}

-- The active picks; the options write them with Theme.setStyle.
-- The starting values only: Options.applyAll sets every pick at login, before
-- any window is drawn (the defaults live in DB.defaults).
Theme.style = { border = "rounded", buttons = "flat", lines = "zebra", listBox = true, tabs = "pills" }

-- Removed skins and the skin a saved one becomes (option "skin" reads it
-- through `aliases`).
Theme.removedSkins = { gilded = "classic" }

function Theme.skin(id)
  id = Theme.removedSkins[id] or id
  for _, s in ipairs(Theme.skins) do
    if s.id == id then return s end
  end
  return nil
end

-- Stores one pick; false (nothing stored) for an unknown part or value.
function Theme.setStyle(part, value)
  if part == "listBox" then
    if type(value) ~= "boolean" then return false end
    Theme.style[part] = value
    return true
  end
  local list = Theme.skinParts[part]
  if not list then return false end
  for _, v in ipairs(list) do
    if v == value then
      Theme.style[part] = value
      return true
    end
  end
  return false
end

-- The SetBackdrop table of the window: Round keeps the tooltip edge; the
-- other borders are drawn as lines (Theme.edgeRects), so the fill reaches
-- the frame's edge.
function Theme.backdropSpec(border)
  local S = Theme.sizes
  local bg, tileSize = Theme.textures.parchment, S.backdropTile
  if border == "round" then
    local inset = S.backdropInset
    return { bgFile = bg, edgeFile = Theme.textures.frameBorder, tile = true, tileSize = tileSize,
      edgeSize = S.backdropEdge, insets = { left = inset, right = inset, top = inset, bottom = inset } }
  end
  -- Rounded: the addon's edge strip; the fill starts under the line, so its
  -- square corners stay inside the rounded ones (the strip:
  -- tools/render_skins.py rounded()).
  if border == "rounded" then
    local inset = S.roundedInset
    return { bgFile = bg, edgeFile = Theme.textures.skinRounded, tile = true, tileSize = tileSize,
      edgeSize = S.roundedEdge, insets = { left = inset, right = inset, top = inset, bottom = inset } }
  end
  -- Blizzard: the game's stone texture, tiled; the metal frame is drawn over
  -- it (Widgets.frameArt), so the backdrop has no edge.
  if border == "blizzard" then
    local inset = S.blizzardFillInset
    return { bgFile = Theme.blizzard.background, tile = true, tileSize = S.blizzardTile,
      insets = { left = inset, right = inset, top = inset, bottom = inset } }
  end
  return { bgFile = bg, tile = true, tileSize = tileSize,
    insets = { left = 0, right = 0, top = 0, bottom = 0 } }
end

-- The line rectangles of a border: inset (px from the frame edge) and shade
-- (a factor on the border color). Round has none (the backdrop edge).
-- (Seen in the client: single 1 px lines in the border color barely show on
-- the dark panel, so Bevel uses a light highlight line and is 5 px
-- wide; all stay inside the 12 px content inset.)
function Theme.edgeRects(border)
  local d, l = Theme.skinScales.edgeDark, Theme.skinScales.edgeLight
  if border == "thin" then return { { inset = 0, shade = d }, { inset = 1, shade = 1 } } end
  if border == "bevel" then
    return { { inset = 0, shade = d }, { inset = 1, shade = l }, { inset = 2, shade = 1 },
      { inset = 3, shade = 1 }, { inset = 4, shade = d } }
  end
  return {}
end

-- Borders with square corners: the surfaces drawn inside them (cards, tiles,
-- ranking rows, pills) are square too.
Theme.squareBorders = { bevel = true, thin = true, blizzard = true }

-- Pure. The own corner radius in screen pixels of a surface `kind` ("chip",
-- "pill", "card"), whatever the border; the texture a box of that kind uses.
function Theme.radiusOf(kind)
  local S = Theme.sizes
  if kind == "chip" then return S.chipRadius end
  if kind == "pill" then return S.pillRadius end
  return S.cardRadius
end

-- Pure. The corner radius in screen pixels of a rounded surface of `kind` in
-- the current border (Theme.style.border): "chip" (the source chips) is always
-- rounded; "pill" (the period pills and the rank chip) and "card" (Top finds
-- cards, stat tiles, ranking rows) are rounded with the Rounded and Round
-- borders and 0 (square) with Bevel, Thin and Blizzard.
function Theme.surfaceRadius(kind)
  if kind ~= "chip" and Theme.squareBorders[Theme.style.border] then return 0 end
  return Theme.radiusOf(kind)
end

-- Pure. How far inside the window's edge (px) the header bar starts for
-- `border`: past the lines of Thin (2) and Bevel (5), past the Round tooltip
-- edge's fill inset, inside the Rounded corners, and (the frame art not
-- shown) the Blizzard stone's fill inset.
function Theme.headerBarInset(border)
  local S = Theme.sizes
  if border == "round" then return S.backdropInset end
  if border == "blizzard" then return S.blizzardFillInset end
  local rects = Theme.edgeRects(border)
  if #rects > 0 then
    local deepest = 0
    for _, r in ipairs(rects) do deepest = math.max(deepest, r.inset) end
    return deepest + 1
  end
  return S.headerBarInset
end

-- Pure. How much more room the window frame of `border` takes above the
-- header: the Blizzard frame's title bar in the full layout (the compact
-- dialog frame's plate sits on its edge instead).
function Theme.extraTop(border, compact)
  if border == "blizzard" and not compact then return Theme.sizes.blizzardTop end
  return 0
end

-- Pure. The factor the panel color is lifted by before it tints the
-- background of `border` (the textured Blizzard stone is mid grey).
function Theme.backgroundLift(border)
  if border == "blizzard" then return Theme.skinScales.blizzardStone end
  return 1
end

-- Pure. `a` moved toward `b` by t (0..1); alpha of `a`.
function Theme.mix(a, b, t)
  local function m(i) return a[i] + (b[i] - a[i]) * t end
  return { m(1), m(2), m(3), a[4] or 1 }
end

-- The colors of a styled line (Widgets.rule) in `lines` style: the main line
-- and, for Groove, the light line under it. Plain takes the line color halfway
-- to grey (losing the gold) and then halfway to the panel. Alpha kept.
local GREY = { 0.5, 0.5, 0.5 }
function Theme.lineColors(lines, color, panel)
  local k = Theme.skinScales
  if lines == "groove" then
    return Theme.scaleColor(color, k.grooveDark), Theme.scaleColor(color, k.grooveLight)
  elseif lines == "plain" or lines == "zebra" then
    return Theme.mix(Theme.mix(color, GREY, k.plainMix), panel, k.plainMix), nil
  end
  return color, nil
end

-- The color of a value source ("vendor" / "ah" / "de"), or nil.
local SOURCE_COLORS = { vendor = "tagVendor", ah = "tagAh", de = "tagDe" }
function Theme.sourceColor(source)
  local key = SOURCE_COLORS[source]
  return key and Theme.colors[key] or nil
end

-- Pure. Fill of a filled source chip: the tag color mixed
-- chipMix over the panel color, opaque.
function Theme.chipFill(color)
  local m = Theme.mix(Theme.colors.panelTint, color, Theme.skinScales.chipMix)
  m[4] = 1
  return m
end

-- Pure. Fill of the chosen period pill: the gold mixed
-- pillMix over the panel color, opaque (a dark gold).
function Theme.pillFill()
  local m = Theme.mix(Theme.colors.panelTint, Theme.colors.gold, Theme.skinScales.pillMix)
  m[4] = 1
  return m
end

-- WCAG 2 contrast ratio (1..21) between two sRGB colors (components 0..1).
local function linear(c)
  if c <= 0.03928 then return c / 12.92 end
  return ((c + 0.055) / 1.055) ^ 2.4
end
local function luminance(r, g, b)
  return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end
function Theme.contrast(r1, g1, b1, r2, g2, b2)
  local x, y = luminance(r1, g1, b1), luminance(r2, g2, b2)
  if x < y then x, y = y, x end
  return (x + 0.05) / (y + 0.05)
end

-- Text on a colored fill (a button background picked in the options): `color`
-- when it stands out enough (Theme.MIN_TEXT_CONTRAST), else a near-black or
-- white text, whichever reads better on `fill`. `dim`: the dimmed variant
-- (a disabled button).
Theme.MIN_TEXT_CONTRAST = 3
local DARK, LIGHT = { 0.08, 0.06, 0.04, 1 }, { 1, 1, 1, 1 }
local DARK_DIM, LIGHT_DIM = { 0.08, 0.06, 0.04, 0.55 }, { 1, 1, 1, 0.55 }
function Theme.readableOn(color, fill, dim)
  local r, g, b = fill[1], fill[2], fill[3]
  if Theme.contrast(color[1], color[2], color[3], r, g, b) >= Theme.MIN_TEXT_CONTRAST then return color end
  local dark = Theme.contrast(DARK[1], DARK[2], DARK[3], r, g, b) >= Theme.contrast(1, 1, 1, r, g, b)
  if dim then return dark and DARK_DIM or LIGHT_DIM end
  return dark and DARK or LIGHT
end

-- Item quality 0..5 (poor..legendary) plus 6 artifact, 7 heirloom: the game's
-- exact colors. Fixed: no color preset changes them.
local function rgb(hex)
  return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
end
local QUALITY = {
  [0] = rgb("9d9d9d"),
  [1] = rgb("ffffff"),
  [2] = rgb("1eff00"),
  [3] = rgb("0070dd"),
  [4] = rgb("a335ee"),
  [5] = rgb("ff8000"),
  [6] = rgb("e6cc80"),
  [7] = rgb("00ccff"),
}

-- Returns r, g, b; an unknown quality gets the common (white) color.
function Theme.qualityColor(quality)
  local c = QUALITY[quality]
  if type(quality) ~= "number" or not c then c = QUALITY[1] end
  return c[1], c[2], c[3]
end

ns.Theme = Theme
