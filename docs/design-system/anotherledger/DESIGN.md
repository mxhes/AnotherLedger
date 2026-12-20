# AnotherLedger Design System

> Category: Gaming (World of Warcraft addon UI)
> A dense, dark charcoal-and-gold ledger that values everything a player loots. Calm, legible at small sizes, gold used sparingly as the one accent.

Tokens live in `tokens.css` (default theme Graphite; other color presets as `[data-theme]`). The addon's source of truth is `AnotherLedger/Theme.lua`; these files mirror it. Sizes are WoW UI pixels at scale 1.

## 1. Visual Theme & Atmosphere

- **What it is:** a small floating window inside the game (default about 350 x 414 px, compact mode 260 x 210 px) plus an options window. It sits over a busy 3D game scene, so it must read at a glance and never shout.
- **Mood:** a quiet instrument panel. Charcoal surfaces, off-white text, one warm gold accent. Numbers (gold per hour, totals, values) are the heroes.
- **Density:** high. Many rows, small text (10-12 px), tight 2-8 px gaps. Clarity comes from alignment, hierarchy and color roles, not from whitespace.
- **One layout, many skins.** Every skin shows the same parts in the same places. A skin changes only: border (Rounded, Round, Bevel, Thin, Blizzard frame), buttons (Flat, Bronze, Raised, Blizzard), list lines (Plain, Zebra, Gold, Groove), tabs (Underline, Pills, Folder, Blizzard), font and colors. Design for Graphite first; the others must still work.
- **Nothing is lost between skins.** Any information one skin shows, every skin shows.

## 2. Color Palette & Roles

Use roles, never raw hex, in components. Graphite values:

### Backgrounds
- `--color-bg` #17181b: window background (panelTint).
- `--color-surface` #202227: raised boxes: stat tiles, Top finds cards, zone ranking rows, inactive pills, the header bar, status and footer bars. Always a little lighter than the background, never darker.
- `--color-input` #111214: edit boxes and dropdown fields (sunken).

### Lines
- `--color-border` #3a3d44: window border, button and control edges.
- `--color-divider` #2e3036: 1 px rules, tile and pill edges, the line under section headings.
- `--color-row-separator`: divider at 20% between list rows.

### Text
- `--color-text` #ececec: names, values, body.
- `--color-text-muted` #9aa0aa: labels, column titles, secondary lines, inactive tabs.
- `--color-text-disabled` #6b6f78.

### Accent
- `--color-accent` #f2b632 (gold): the active tab underline, the header bar rule, switch "on", the active pill edge and text, the best value of a row, headings in tooltips and options. Use it for state and emphasis only, never for large fills.
- Row flash on new loot: `--color-accent-soft` fading to nothing.

### Source chips (the value's origin)
- Vendor #f2c14e, Auction #8cc4ff, Destroy (disenchant) #ff9b8f.
- A chip is filled with its color mixed 20% over the background, text in the full color.

### Status
- Good #5fd35f, OK #f2c14e, Bad #ff8a80 (market sale rate), Stale #ff8a4a (old price age tag).
- Money text: gold #ffd100, silver #c7c7cf, copper #eda55f (with or without coin icons).

### Destructive
- Warning buttons: edge #9e3d2b, hover #e65c42, text #ffb39e. Only for Clear History, Reset profile and Delete profile, and they always ask to confirm.

### Presets
Graphite (default), Blizzard (charcoal and bronze, Friz Quadrata), Midnight (deep blue), Polaris (slate blue). Each defines every role; players can change single colors on top.

## 3. Typography Rules

- **Face:** Inter (Regular for text, SemiBold for the bold roles) in Graphite and Modern; Friz Quadrata (the game font) in Blizzard. Players can pick another face; bold roles then use that face too.
- **Bold roles:** chip text, stat tile labels and values, Top finds card names, compact strip values, ranking row names.
- **Scale:**
  - 10 px: chips, tile labels, buttons, second and third row lines, options section headings.
  - 12 px: list item names, values, tabs, option labels.
  - 14-22 px: stat tile values (the largest text in the window).
  - 16 px: the "Top finds" header.
  - Players can scale list, totals and title text separately, so layouts grow with the text; never fix a height that clips text.
- **Uppercase** with 0.06em letter spacing for chips (VENDOR, AUCTION, DESTROY), tile labels (GOLD/H, SESSION, TOTAL) and section headings. Uppercasing must handle German umlauts.
- **Numbers:** money is always formatted the same way (e.g. `1,234g 56s 7c` or with coin icons; large amounts may shorten to `12.3k g`). Right-align numbers in columns.
- **Two languages:** English and German. Every label must fit in both; German runs about 30% longer. Option labels are at most 24 characters.

## 4. Component Stylings

### Window
- Background `--color-bg`, 1 px `--color-border` edge, 8 px radius (Rounded border). Inner padding 8 px. Resizable from a corner grip; minimum 350 x 414.

### Header bar
- A strip across the top inside the border: fill `--color-surface`, 2 px gold rule along its bottom. Holds the title "Session Ledger", the session timer and icon buttons (20 px). Hidden only when the Blizzard skin shows the game's metal frame, which has its own title plate.

### Tabs
- Main tabs: Session, Bags, Bank, History, Trade. Sub-tabs under History: Sessions, Zones, Mobs.
- Graphite style (Underline): text labels, muted when inactive, `--color-text` when active, with a 2 px gold underline. 24 px high.

### Loot list row
- 30 px high: 20 px item icon, item name in its quality color, quantity, value right-aligned, then the source chip in a fixed 52 px column.
- Rows are separated by a faint 1 px line (Plain) or alternate shading (Zebra), depending on the skin.
- New loot flashes the row gold and fades.

### Source chip
- About 15 x 52 px, 3 px radius (rounded in every skin), 10 px bold uppercase text, fill = tag color at 20% over the background, text in the tag color. No border.

### Top finds cards
- Below the list: the best drops of the session as slim cards, 26 px high, radius 6 (square with Bevel / Thin / Blizzard borders), fill `--color-surface`. Each holds a 20 px icon, the item name (bold), quantity, value and a chip. Gap 4 px.

### Stat tiles (Session tab)
- A 2 x 2 grid: Gold/h, Session (time), Total, and Goal (with a 6 px progress bar) or Loot (items).
- Each tile: fill `--color-surface`, 1 px `--color-divider` edge, radius 6 (follows the border), padding 8 x 5. Uppercase muted label (10 px), large value (22 px bold; 14 px when the tiles fall to one line), a small sub line (rate, items/h).
- When the window is short, tiles collapse to a single row.

### Status bar
- 24 px strip at the bottom, fill `--color-surface`: current zone on the left, "Best today" on the right.

### Compact window
- A one-line strip of three values (Gold/h, Total, last 15 min), each with an uppercase label above. Then the last drops. Then a 20 px footer bar showing the Daily farm (or else the zone) and the goal percentage with a 3 px progress bar.
- When narrow, it falls to 2 columns, then to one line; anything dropped stays in the tooltip.

### Period pills (History > Zones)
- 24 px high, radius 4, 10 px side padding, gap 4: "Today", "7 days", "30 days", "All time". Inactive: fill `--color-surface`, edge `--color-border`, muted text. Active: edge gold, text gold.

### Zone ranking rows
- Stacked rows, radius 6, fill `--color-surface`, 1 px divider edge: a rank chip (#1, radius 4), the zone name, its sessions note and gold/h on the first line, a 4 px bar showing gold/h relative to the best zone, then the gap to #1, time, items and the top item on the second line.

### Buttons
- 20 px high, fill `--color-button-fill`, 1 px `--color-button-edge`, text 10 px. Hover: gold edge. Disabled: dimmed text.
- Warning buttons: warning edge and text colors, set apart below a gap.
- Dropdowns: a button showing the current value with a small down-chevron at the right.

### Options window
- Left navigation (120 px): eight pages: Window, Sessions, Gold & value, Price sources, Loot list, History, Appearance, Profiles. Active item: lighter fill and a 2 px gold bar on its left.
- Content: two columns of 300 px. Each page is cut into **headed sections** (10 px uppercase gold heading over a 1 px divider). A section never splits across columns.
- **One setting per row** (24 px): label on the left (muted-to-light text), control right-aligned (160 px wide): switch, dropdown, slider with its value right of the track, or number box.
- **Switch:** 28 x 14 px round track; off = border color, on = gold; 10 px round knob in the background color. Clicking the label also toggles it.
- Every option has a hover tooltip with its full description and default.

### Tooltips
- The game's tooltip frame. Title gold, section headings gold, labels grey-beige, values white, notes muted, warnings red, hints green.

## 5. Layout Principles

- **Fixed vertical order in the main window:** header bar, tabs, filter row, list (scrolls), summary (stat tiles or totals), Top finds cards, status bar.
- **Alignment over decoration:** values right-aligned in one column; chips in a fixed column so rows line up.
- **Spacing scale:** 2, 4, 6, 8, 12 px. Window padding 8; gaps between tiles 6, between cards and pills 4.
- **Pixel-perfect:** everything snaps to whole screen pixels; 1 px lines must stay 1 px at any UI scale.
- **Grows with text:** heights come from font sizes; when space runs out, collapse (tiles to one row, compact strip to fewer columns) instead of clipping. Collapsed information moves to a tooltip; it is never just dropped.
- **Corners follow the border:** chips are always rounded (3 px). Cards, tiles, pills and ranking rows are rounded (4-6 px) with the Rounded and Round borders, square with Bevel, Thin and the Blizzard frame. Full-width bars (header, status, footer) are always square.

## 6. Depth & Elevation

- **No shadows, glows or blur** (the game UI cannot draw them cleanly). Depth comes from tone only:
  - Level 0, sunken: `--color-input` (edit boxes).
  - Level 1, base: `--color-bg` (window).
  - Level 2, raised: `--color-surface` (tiles, cards, bars, pills, rows).
- Edges are 1 px lines in `--color-divider` or `--color-border`; the only 2 px lines are the gold header rule and tab underline.
- The window may be faded (opacity) and dimmed (brightness) by the player; designs must still read at 60% opacity over a bright scene.

## 7. Do's and Don'ts

**Do**
- Use gold for one thing per area: the current state or the best value.
- Keep labels short and plain; put details in the tooltip.
- Show every value in every skin and every size; move it to a tooltip if it does not fit.
- Check both English and German, and large text sizes.
- Keep destructive actions apart, in warning colors, with a confirmation.

**Don't**
- Don't use gradients, shadows, blur, or translucent glass effects.
- Don't fill large areas with gold or with the button color; surfaces are `--color-surface`.
- Don't make one skin show less than another, or give a skin its own layout.
- Don't use rounded corners on Bevel, Thin or Blizzard borders (except chips).
- Don't use icons without a tooltip, or text below 10 px.
- Don't invent new colors; add a role to the theme if one is truly missing.

## 8. Responsive Behavior

- The window is resizable (min 350 x 414; compact min 240 x 190) and the UI can be scaled.
- **Main window:** the list takes the free height; below the height needed for 3 list rows, the stat tiles collapse to one row.
- **Compact window:** 3 columns at 208 px or more, 2 columns at 136 px or more, else a one-line strip; the footer shortens before it drops anything.
- **Options window:** fixed width (two columns); a page grows taller rather than scrolling.
- **Text scale:** list, totals and title text scale independently; tiles, cards and rows grow with them.

## 9. Agent Prompt Guide

When designing a new screen or part for AnotherLedger:

1. Start from Graphite tokens in `tokens.css`; reference roles (`--color-surface`, `--color-accent`), never hex.
2. Draw it at real size (window about 350 x 414 px, 10-12 px text). Mock it inside the window frame with the header bar and tabs.
3. Reuse existing parts: source chip, stat tile, card, pill, ranking row, switch, dropdown, button, warning button, section heading, status bar.
4. Show it in Graphite first, then check one square-cornered skin (Forge: Bevel border, Graphite colors) and Blizzard (bronze, Friz Quadrata) to prove it survives.
5. Show German text next to English when space is tight.
6. List what the design shows. If any other skin or the current version shows something this design does not, say where it went.
7. Remember the medium: WoW frames, textures and font strings. No shadows, no blur, no web-only effects. A rounded box is a small texture drawn in nine pieces.

Example prompt: "Design the Bags tab in AnotherLedger style: header bar, Underline tabs, a 30 px row list with item icon, name in quality color, quantity, right-aligned value and a VENDOR/AUCTION/DESTROY chip; stat tiles for bag value; Graphite tokens; 350 x 414 px."
