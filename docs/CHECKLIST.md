# AnotherLedger checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

- [ ] **Options window layout** (`UI/OptionsPanel.lua`, `Options.pageLayout`,
  `Widgets.switch`, `Widgets.button` chevron): open the options in English and
  German and visit all eight pages (Window, Sessions, Gold & value, Price
  sources, Loot list, History, Appearance, Profiles): the headings are in
  capitals over a thin line, one setting per row (label left, control right),
  two columns with no section cut in two, nothing clipped or overlapping, the
  page list as wide as its longest name, and the window grows and shrinks with
  the page. Every on/off option is a switch that flips with a click on the pill
  or on its name, shows its tooltip on hover and is lit gold when on. Dropdowns
  show a small arrow at the right end and open their menu; sliders show their
  value right of the track (also "+25% over vendor"); Min. time, History kept
  and the other number boxes still take typing. The red buttons (Clear History,
  Reset profile, Delete profile) are red and still ask first; the item-list
  buttons open their menus. Check Graphite (the rounded pill and knob), Modern,
  Blizzard (dark fields with the game's arrow, off and on switches still
  differ) and Classic; colors follow a changed color preset live. Not run in
  the client yet.
- [ ] **AnotherLedger color preset removed** (`DB.migrateSettings`,
  `DB.migratePresets`, `Theme.colors` = Graphite): a profile saved on the old
  brown AnotherLedger preset (SavedVariables with `colorPreset = "anotherledger"`)
  loads as Graphite with the Graphite colors, not "(edited)"; a color you had
  changed on top of it is kept and then shows "(edited)"; an own preset saved on
  it keeps its colors. The preset list starts with Graphite and has no
  AnotherLedger entry. Picking Classic, Forge and Slate sets the Graphite
  colors (their font stays). Not run in the client yet.
- [ ] **Graphite as the default** (`DB.defaults.settings.skin`, `Profiles`
  encode / decode): a fresh install (delete `AnotherLedgerDB`, or New profile /
  Reset profile) starts in Graphite on the first login without a /reload, with
  the same layout as every skin: header bar, filled chips, Top finds cards, stat tiles
  and status bar, the compact strip, Zones pills and ranking, Underline tabs,
  Inter and the Graphite colors. An existing profile that was Modern (or any
  other skin) stays as it was after the update; Copy profile keeps the skin.
  An old exported line (no `skin=`) imports as Modern with Polaris; a line
  exported now holds `skin=graphite`. Not run in the client yet.
- [ ] **Count quest gold** (option, `Core.recordGold(..., quest)`): turn in a
  quest with a gold reward; with the option off the session total, gold per
  hour, the compact window, History > Zones and the Daily farm leave that gold
  out, and switching it back on counts it again (also for a session already in
  History). Not run in the client yet.

- [ ] **One layout in every skin** (Graphite, Modern, Blizzard, Classic,
  Forge, Slate; Session tab, the compact window and History > Zones in each,
  full and compact): the same layout everywhere (filled chips, Top finds
  cards, stat tiles and status bar, compact strip and footer bar, period pills
  and ranking rows), only the border, buttons, lines, tabs, font and colors
  differ; tiles, cards, pills, ranking rows and the rank chip are filled with
  the Surface color; the chips are rounded in all six; the cards, tiles,
  pills, ranking rows and the rank chip are rounded with Rounded and Round and
  square with Bevel, Thin and Blizzard (changing **Border** re-shapes them at
  once, also on History > Zones); the minimum height is 414 (190 compact) in
  every skin and four list rows still show; no skin loses a figure the table,
  the old compact body or the plain Top finds lines had. Not run in the client
  yet.
- [ ] **Header bar in every skin**: a `surface` bar sits behind the title row
  with a 2 px gold rule under it, in the full and the compact layout; the
  title and the buttons draw over it and nothing moves or overlaps; the bar
  stays inside the edge of every Border (Rounded and Round: inside the
  rounded edge; Bevel: clear of the carved edge, 5 px in; Thin: 2 px in;
  Blizzard with the game's frame: no bar, the title plate shows) and does not
  cover it; it follows the color preset, single colors, Opacity and
  Brightness and re-anchors when the Border changes; after /reload it is there.
  The rule sits in the top 2 px of the filter row: no filter covers it. Not
  run in the client yet.
- [ ] **Surface color in each preset** (Color preset: Graphite, Blizzard,
  Midnight, Polaris, TSM-style): the stat tiles, cards, ranking
  rows, inactive pills, header bar and the status / footer bars are a little
  lighter than the window in the preset's hue (Blizzard warm brown, not red),
  the text and hints on them are readable; **Surface** in Colors changes them
  live and Reset colors / a preset pick restores them; an own preset saved
  before the option exists shows its base preset's Surface. Not run in the
  client yet.
- [ ] **Fonts in the new layout** (Font: Friz Quadrata, Inter, WoW default; in
  English and German): chips, tile labels and values, card names and values, the
  compact strip and the ranking rows use the chosen face (with Inter its
  semibold, otherwise the face itself); nothing is clipped or overlaps in the
  tiles at the minimum width (350), the strip at the minimum compact size and
  the ranking rows, and the chips still line up; changing the face is live.
  Not run in the client yet.
- [ ] **Underline tabs** (Tabs > Underline, also part of Graphite): labels only,
  no fill when idle, hovered or chosen; the chosen tab has a 2 px gold
  underline, one thin line runs under the whole tab row, and hovering lights
  the label. Same in the sub-tab row and the options tabs. Not run in the
  client yet.
- [ ] **Graphite color preset**: text, hints, the three source tags (Vendor
  yellow, Auction blue, Destroy red) and the gold accent are readable on the
  window and on the buttons; the tooltips look right. Not run in the client yet.
- [ ] **Source chips** (every skin): in the list, the compact
  drops and the Top finds cards the Vendor / Auction / Destroy tags are filled
  chips (the tag color at 20% over the window color) with the text in the tag
  color, in capitals, semibold, without a frame; all three the same width
  and the values line up, in English and German (HÄNDLER / AUKTION /
  ZERSTÖREN: the umlauts are capitals too, the dots above fit the chip and
  the text sits centered). The chip corners are rounded (3 px, texture
  `Round3`; see the rounded surfaces entry below). Fill and text follow
  the tag colors and the window color options; with Large text sizes the
  chips grow with the list text size; Hide Vendor tags keeps the room of the
  vendor chip; the age tag (2h) and the ? mark stay after the chip; the
  minimum window width still fits a row (the chips are wider than the framed
  tags), also in German. Switching skins changes the font at once and
  nothing stays half-drawn. Not run in the client yet.
- [ ] **Top finds cards** (every skin): 26 px cards (they grow
  with the Totals text size, nothing clipped at the largest size), 4 px apart,
  `surface`, no gold edge and no lines; icon with a quality-colored edge,
  name in quality color (semibold), `x3` in the hint color right after it,
  value in gold at the right with the chip behind it; a long name is cut with
  "..." before the quantity; the amounts line up across the cards, also with
  coin icons; the chip clears the resize grip. With Item icons off the cards
  show no icon and the text moves left. Tooltip on hover, Shift-click links
  into chat, Ctrl-click tries on. The window at the default size (380x520) and
  at the minimum size (the minimum height is 414,
  because the full Top finds block is 26 px taller than the old lines): four list
  rows still show, nothing overlaps. Show Top finds off collapses the block. Not run in the client yet.

- [ ] **Rounded surfaces** (every skin; new textures
  `Media/Skins/Round3/4/6.tga` and `RoundLine4/6.tga`: restart the game once,
  /reload is not enough for new files): source chips (3 px radius), Top finds
  cards, stat tiles and zone ranking rows (6 px, tiles and rows with a 1 px
  outline), period pills and the rank chip (4 px) have rounded corners that
  are crisp (no blur, no gap or notch between corner and edge, the outline
  one pixel thick all round) at the default UI scale and a larger and a
  smaller one, and with small, default and Large text sizes (a 15 px chip
  with a 3 px corner, the chip grows with the list text), in English and
  German. Fill, outline and chip colors follow the color preset, single color
  options, the tag colors and Opacity / Brightness as before; the hovered
  pill and the first ranking row (gold outline) change at once. Row chips in
  the scrolling list stay equally round while scrolling. The header bar, the
  status bar and the compact strip / footer stay square. With Bevel, Thin and
  Blizzard the cards, tiles, pills and rows are square with a 1 px outline
  (no gaps at the corners) and the chips stay rounded. Not run in the client
  yet.

- [ ] **Stat tiles and status bar** (every skin, Session tab): the
  footer table is replaced by four tiles. At the default size (380x520, also
  with the Daily farm row showing) two rows: Gold/h (gold, the Total rate;
  items/h and raw gold/h under it), Session (the clock; Running with a green
  dot, Paused when stopped, Resting / Traveling with the city and travel
  pause), Total (items plus raw gold; items and raw gold under it) and Loot
  (item count and "N without AH price") or, with a Session goal (gold), Goal
  (percent, a gold bar, "of 500g"; "Goal reached" at 100%). English and
  German: nothing clipped at the default and the minimum width (350), a
  long value like `12345g` still fits (the rounded amount takes over when the
  exact one is too wide); the one-row tiles (value and label only) at the
  minimum size. Shrink the window height: the tiles switch to one row of four
  small ones, the list keeps its rows, the minimum height is still 414, and
  growing the window brings the two rows back. The notes line (filtered,
  unpriced, goal) stays under the tiles; clicking the unpriced count lists
  those items first, again for the normal sort; hovering the tiles shows the
  vendor / AH / best tooltip with the rates and the unpriced names. Option
  Raw gold: Raw gold row (items/h and raw gold/h), Total only and the other
  two (items only under Gold/h and Total); Count quest gold off; Coin icons
  and Large amounts apply to every amount; the Totals text size option
  scales the tiles and the bar (nothing clipped at the largest size). Start /
  Stop and the city pause change the Session tile at once. The History,
  Bags / Bank and Trade tabs keep the table and have no bottom bar. The
  bottom bar (under Top finds, `surface` with a line on top) shows
  "Zone:" with the zone you are in (it updates within a few seconds of
  changing zone, and when stopped at the next redraw) and "Best today:" with
  the best gold per hour among today's saved sessions and the running one (a
  dash before any session has a rate); the right end clears the resize grip;
  a long zone name is cut. Not run in the client yet.

- [ ] **Compact layout** (every skin, compact window): under the
  header three columns, label over value: GOLD/H (gold), TOTAL, 15 MIN (an em
  dash before the session is 15 minutes old and while nothing is earned), a thin
  line under them, and the goal bar (Session goal gold, then minutes) along it.
  At the default size (260x210) with four drops everything fits and nothing
  overlaps or is clipped, in English and German (GOLD/H, TOTAL / GESAMT,
  15 MIN), also with Coin icons, Large amounts and the Totals text size option
  at a larger size (the rounded amount takes over when the exact one is too wide,
  the third column goes first when three do not fit). At the minimum size
  (240x190, the minimum height is 190) with four drops the strip is one line,
  "380g/h  Total  456g" (no label row, the gold per hour in gold, Total in the
  quiet color) under the header, with the line and the goal bar under it, and
  the four drops and the bar fit; with Compact: last drops 2 (or the window made
  taller) the three columns come back; at 240 px wide all three columns still
  fit, in English and German, also with Coin icons and Large amounts (the
  rounded amounts take over when the line is too wide). Drag the window's edge
  slowly: three columns, two, one line return without leftovers; the 15 min
  rate is in the hover then. The drops:
  filled chips, 22 px rows with a thin line between (none under the last), no
  "Last drops" title; Compact: item icons, tooltips on hover, Shift / Ctrl-click,
  "?" for an unpriced item and Hide Vendor tags still work, and the amounts line
  up. With no drops the reason shows in the drops area (No drops yet. / Paused:
  click the clock to start.); with Compact: last drops 0 and the clock running
  there is no text. The bottom bar: the Daily farm line with its star when the
  Daily farm is on (click, right-click and hover as on the strip), else the zone
  (a dash while unknown, it follows a zone change within seconds); at the right
  Goal n% or Goal reached (gold goal, else minutes goal, nothing without one),
  clear of the resize grip; a long farm line or zone is cut, not overlapped.
  Hover the strip: the breakdown with the goal's target (76% of 500g), also over
  the bar's right end when the strip is hidden; dragging by the strip, the
  drops and the bar moves the window. Switching skins and
  compact <-> full, and changing a color preset, leave nothing behind and
  recolor at once. Not run in the client yet.

- [ ] **Zones period** (History > Zones, every skin): the pills above the list
  say Today, 7 days, 30 days, All time with the current one marked. Picking one redraws the
  list, the footer and the header count for only the sessions that started in
  it (a session saved yesterday is out of Today, in 7 days; the running session
  is always in), the footer hover says "Period: ...". It stays after /reload and
  is per profile (another profile starts on All time). The Daily farm strip,
  History > Mobs and Sessions do not change with it. With a large History
  switching the period does not freeze the client (it says "Valuing your
  History..." for a moment, then fills in). The pills fit in German
  (Heute, 7 Tage, 30 Tage, Gesamt) and the sub-tab strip above them is not
  squeezed. Not run in the client yet.

- [ ] **Zone ranking** (every skin, History > Zones): under the
  sub-tabs a row of four pills (24 px, Today / 7 days / 30 days / All time;
  the chosen one has the gold edge and gold text on a dark gold fill, the
  others the button fill, the edge lights on hover) with "by gold/h" at the
  right when it fits; the sub-tab row has no period button. Under the pills up
  to three rows, 48 px each with a 4 px gap: #1 with a gold edge, gold chip and
  gold rate, #2 / #3 grey chip, edge and rate; zone name bold (cut before the
  "N sessions" note, the note goes when even a short name does not fit), the
  rate on the right; a 4 px bar (#1 gold, others grey) relative to #1; the
  third line (11 px) "-21% vs #1 . 6h 12m . 241 items . top: Item" with the
  item in its quality color, no vs part on #1. Hover a row: the same tooltip as
  its list row; click: the zone opens in the list and scrolls to the top, a
  second click closes it. Rows are only zones with the Daily farm's minimum
  time; with fewer than three you see fewer, with none just the pills. Pills
  switch the period and the ranking follows (sessions count, items, top item).
  Resize slowly from tall to the minimum height (414): 3 -> 2 -> 1
  -> 0 rows and the list always keeps three rows; the pills stay. Larger Totals
  text size grows the rows and still fits; English and German; Coin icons /
  Large amounts do not overflow the rate. Switching skins (also
  while on Zones), changing a color preset or color, compact <-> full and
  another sub-tab leave nothing behind and recolor at once. Not run in the
  client yet.

## Release steps

1. `main` is green: `lua tests/run.lua` passes locally and the `test` jobs
   (Lua 5.1 and 5.4) and the `lint` job pass in GitHub Actions.
2. The open checks above are done in the client, or knowingly left for a
   later release.
3. `## Interface:` in `AnotherLedger/AnotherLedger.toc` matches the client
   (`/dump select(4, GetBuildInfo())`, 16001 today).
4. Run the CI workflow by hand on `main` (Actions > CI > Run workflow): the `package-dry-run` job's log lists one
   `AnotherLedger/` folder with the `.toc`, the code and `Libs/` (LibStub,
   CallbackHandler-1.0, LibDataBroker-1.1, LibDBIcon-1.0), and no `docs/`,
   `tests/` or `CLAUDE.md`.
5. Add the version's entry on top of `CHANGELOG.md` (merged into `main`):
   the packager sends it to CurseForge as the release notes. Keep it short
   and precise: one bullet per player-visible change, one or two lines
   each, about ten bullets at most, small fixes together in one "Fixes:"
   bullet; no internals (refactors, tests, caches), no option details or
   reasons (those go in `README.md`).
6. Tag `main` with the version as a maintainer (`git tag -a v0.4.2 -m ...`,
   then `git push origin v0.4.2`). The tag's workflow run gets the repository secret `CF_API_KEY` (the CurseForge API token, set under Settings > Secrets and variables > Actions). The `package` job builds
   the zip (the `.toc` version comes from the tag), uploads it to CurseForge
   (project 1817047, `## X-Curse-Project-ID` in the `.toc`) and keeps it as the run's artifact for 30 days.
7. Check the `package` job log: `CurseForge ID: 1817047 [token set]` near the
   top and `Uploading ... Success!` before `Packaging complete.`; then the file
   on CurseForge shows the changelog and the game version (the packager maps
   `## Interface: 16001` to `1.60.1`). Without `[token set]` the upload is
   skipped silently. After adding a missing secret, re-run the tag's workflow run (Actions, the run, Re-run all jobs).
