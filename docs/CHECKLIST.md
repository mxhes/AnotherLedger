# AnotherLedger checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

- [ ] **Count quest gold** (option, `Core.recordGold(..., quest)`): turn in a
  quest with a gold reward; with the option off the session total, gold per
  hour, the compact window, History > Zones and the Daily farm leave that gold
  out, and switching it back on counts it again (also for a session already in
  History). Not run in the client yet.

- [ ] **Graphite skin** (Skin > Graphite, not the default yet): a `buttonFill`
  bar sits behind the title row with a 2 px gold rule under it, in the full
  and the compact layout; the title and the buttons (gear, close, mode) draw
  over it and nothing moves or overlaps; the rule and fill follow the color
  preset, single colors, Opacity and Brightness; switching to Modern or
  Blizzard removes the bar at once, and after /reload with Graphite it is
  there. The bar's square corners stay inside the rounded window corners, and
  with Border changed to Round / Bevel / Thin it does not cover the edge. The
  rule sits in the top 2 px of the filter row: no filter covers it. Not run in
  the client yet.
- [ ] **Underline tabs** (Tabs > Underline, also part of Graphite): labels only,
  no fill when idle, hovered or chosen; the chosen tab has a 2 px gold
  underline, one thin line runs under the whole tab row, and hovering lights
  the label. Same in the sub-tab row and the options tabs. Not run in the
  client yet.
- [ ] **Graphite color preset**: text, hints, the three source tags (Vendor
  yellow, Auction blue, Destroy red) and the gold accent are readable on the
  window and on the buttons; the tooltips look right. Not run in the client yet.
- [ ] **Graphite source chips** (Skin > Graphite): in the list, the compact
  drops and the Top finds cards the Vendor / Auction / Destroy tags are filled
  chips (the tag color at 20% over the window color) with the text in the tag
  color, in capitals, semibold, without a frame; all three the same width
  and the values line up, in English and German (HÄNDLER / AUKTION /
  ZERSTÖREN: the umlauts are capitals too, the dots above fit the chip and
  the text sits centered). The chip corners are square (no small rounded
  texture exists; check it looks acceptable at this size). Fill and text follow
  the tag colors and the window color options; with Large text sizes the
  chips grow with the list text size; Hide Vendor tags keeps the room of the
  vendor chip; the age tag (2h) and the ? mark stay after the chip; the
  minimum window width still fits a row (the chips are wider than the framed
  tags), also in German. Switching to Modern and back changes the tags at
  once and nothing stays half-drawn. Not run in the client yet.
- [ ] **Graphite Top finds cards** (Skin > Graphite): 26 px cards (they grow
  with the Totals text size, nothing clipped at the largest size), 4 px apart,
  `buttonFill`, no gold edge and no lines; icon with a quality-colored edge,
  name in quality color (semibold), `x3` in the hint color right after it,
  value in gold at the right with the chip behind it; a long name is cut with
  "..." before the quantity; the amounts line up across the cards, also with
  coin icons; the chip clears the resize grip. With Item icons off the cards
  show no icon and the text moves left. Tooltip on hover, Shift-click links
  into chat, Ctrl-click tries on. The window at the default size (380x520) and
  at the minimum size (the minimum height is 414 while the cards are on,
  because the full Top finds block is 26 px taller than the lines): four list
  rows still show, nothing overlaps. Show Top finds off collapses the block.
  Live skin switching: the other skins show the plain lines again. Not run in
  the client yet.

- [ ] **Graphite stat tiles and status bar** (Skin > Graphite, Session tab): the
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
  bottom bar (under Top finds, `buttonFill` with a line on top) shows
  "Zone:" with the zone you are in (it updates within a few seconds of
  changing zone, and when stopped at the next redraw) and "Best today:" with
  the best gold per hour among today's saved sessions and the running one (a
  dash before any session has a rate); the right end clears the resize grip;
  a long zone name is cut. Switching skins back and forth leaves nothing
  behind (the table returns, the bar is gone). Not run in the client yet.

- [ ] **Graphite compact layout** (Skin > Graphite, compact window): under the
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
  drops and the bar moves the window. Switching Modern <-> Graphite and
  compact <-> full, and changing a color preset, leave nothing behind and
  recolor at once. Not run in the client yet.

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
