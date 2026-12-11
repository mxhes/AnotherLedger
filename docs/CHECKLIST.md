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
