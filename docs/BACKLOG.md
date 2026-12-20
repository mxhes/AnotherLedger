# Backlog

Feature ideas that are not built yet, for later.
Sizes: S = under an hour, M = a few hours, L = a bigger piece of work.

## Open ideas

From the fifth review (2026-11-19, screenshots of Bags and compact):

- Sort button: reverse the order (needs every view's sort to take a
  direction). M

From the skins work (2026-11-21, profession window screenshot):

- Gold section bars (the profession window's "Reagents" headers) for list
  headings, once the lists have headings. M
- A title bar strip with the title centered, as a Border option (needs
  header height room). M
- Textured window backgrounds (Grain for Forge) as a
  Background skin part again. `tools/render_skins.py --backgrounds DIR`
  draws them (512 x 512 on a 256 unit tile); the tint needs a lift
  (`LIFT` there) because multiplying only darkens. Check the size in the
  client: the first tries looked too coarse. M

From the code review (2026-12-20), left for later:

- Escape closes the main window (an option; needs an `OnHide` that saves the
  hidden flag, since the game hides special frames directly). S
- An Addon Compartment entry (the game's addon menu by the minimap) for
  players who hide minimap buttons; a new global function per entry. S
- `/al forget <name>`: also drop a deleted character's History and profile
  use, not only its net worth (saved data only grows today). S
- Scan and Own sales prices are saved per realm but also land in the
  region-wide price cache, so another realm can show them as `cache`. Decide
  whether that fallback is wanted; else skip the cache for those sources. S
- Chunk `Scan.commit` at the end of a full scan like the read (one long
  frame with many keys). M
- Throttle the gold goal check (it values the whole session on every loot
  message while a gold goal is open) and give the broker a dirty flag (it
  rebuilds the session view every 15 s). S
- Debounce the search box (each keystroke rebuilds the view; slow on Zones
  and Mobs with a long History). S
- Move the remaining raw pixel numbers in UI files (Export box, Minimap,
  ZoneRanking, FilterBar gaps) into `Theme.sizes`; clamp the Export box to
  the screen. S
- An undo after History kept was lowered can leave the list over the limit
  until the next session is saved (`History.restore` does not prune, on
  purpose: an undo should bring everything back). Decide. S

## Already built

Session goal, session notes, ignore list, price per unit, compact breakdown
tooltip, keybindings, scroll memory per tab, quality presets, clear-filter
hint, account-wide Zones, undo for deleted sessions, session and Zones CSV
export. Later: merging History sessions (with undo), session per zone, the
gold per hour graph, the keep list (kept / sellable in Bags and Bank).
From the second review: separate sorts for History Sessions and Zones, the
History footer, header counts, a movable options window, the session summary
in chat and "Used by" for profiles.
From the third review: Zones header count, unpriced items in the footer
tooltip, the Daily pick starred in Zones, short difficulty names, Reset
profile, AH cut, Auction from, Destroy values, the TSM price dropdown,
Min. session length, Pause in cities, Gold on hand / Net worth / Sell split
/ free slots in Bags, day headings in History, Daily farm: my level, the
window's Open on first loot / Open in instances / Hide in cities, and
History > Mobs.
From the fourth review: Hide worthless, gold per hour on History session
rows, the Mobs hover tooltip, the compact 15 minute rate and goal bar, the
chat hint without a price addon, Reset: ask for a note, `/al export mobs`
and unpriced items first from the footer note. After it: Mobs counts with
the clock stopped and with fast loot addons, and drop chances show in the
Mobs tooltips and in the game's item tooltips.
Then: AnotherLedger scan (own auction house prices without TSM or Auctionator:
full scan, passive recording, Scan price, Scan reminder), two-tone
buttons, and the Trade tab (auction and trade recording, Items and Log, Own
sales price source, Trade log kept).
From the fifth review: "without AH price" with the reason in the footer
tooltip, Hide Vendor tags, colored free bag slots and trade purchases with a
minus sign, net worth with the bank and all characters (`/al worth`). Also:
`/al stats`, Mob data kept, the History cache, the price trend in item
tooltips and the watch list.
After v0.5.0: auction house purchases in the Trade tab, History > Totals
(weeks and months), compact item icons and a quieter quantity (compact
drops already showed `?`), luacheck in CI, a short-changelog test.
Later: right-click on the sort button steps back to the previous sort.
