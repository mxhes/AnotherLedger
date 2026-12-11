local ADDON, ns = ...

local L = ns.L
local num = ns.Util.isNumber

-- The Session tab's stat tiles and footer bar in skin Graphite
-- (Theme.style.statTiles). Pure, like View.lua: this file decides what every
-- tile and the bar say and how high they are; UI/StatGrid.lua draws them and
-- UI/Summary.lua swaps the footer value table for them.
--
-- Every figure is one the footer table shows (Summary.rowTexts reads the same
-- view fields): the counting options (raw gold, quest gold, includeGold) have
-- already shaped view.totals / view.gold / view.combined.
local StatTiles = {}
ns.StatTiles = StatTiles

local L_RATE = L["Gold/h"]
local L_SESSION = L["Session"]
local L_TOTAL = L["Total"]
local L_GOAL = L["Goal"]
local L_LOOT = L["Loot"]
local L_GOAL_REACHED = L["Goal reached"]
local L_OF = L["of %s"]
local L_RUNNING = L["Running"]
local L_PAUSED = L["Paused"]
local L_RESTING = L["Resting"]
local L_TRAVELING = L["Traveling"]
local L_RAW = L["raw"]
local L_UNPRICED = L[" without AH price"]
local L_PER_HOUR = L["/h"]
local L_ZONE = L["Zone: "]
local L_BEST_TODAY = L["Best today: "]

local DASH = "\226\128\148" -- em dash (UTF-8)
local SEP = " \194\183 " -- middle dot
local DOT = "\226\128\162 " -- bullet and a space (the dot of "running")
local NONE = {}

-- ---------------------------------------------------------------------------
-- Sizes

-- Height of one tile: "grid" (label, value, sub-line) or "row" (the small
-- tile of the one-row layout: value and label).
function StatTiles.tileHeight(mode)
  local s = ns.Theme.sizes
  if mode == "row" then return 2 * s.statPadY + s.statValueSmallHeight + s.statLabelHeight end
  return 2 * s.statPadY + s.statLabelHeight + s.statValueHeight + s.statSubHeight
end

-- Height of the whole tile block: two rows of tiles with a gap ("grid"; the
-- second row is taller by the goal bar when `goalBar`), or one row ("row").
function StatTiles.gridHeight(mode, goalBar)
  local s = ns.Theme.sizes
  if mode == "row" then return StatTiles.tileHeight("row") end
  return 2 * StatTiles.tileHeight("grid") + s.statGap + (goalBar and (s.statGoalBar + s.statGoalBarGap) or 0)
end

-- What the tile block and the footer bar need together (the window's minimum
-- height counts the bar's worst case: a goal bar under the grid).
function StatTiles.footerHeight(mode)
  return StatTiles.gridHeight(mode, true) + ns.Theme.sizes.statBarHeight
end

-- ---------------------------------------------------------------------------
-- Tiles

local function money(v, formatMoney)
  return (formatMoney or ns.Money.format)(ns.Money.roundRate(tonumber(v) or 0))
end

-- A money figure for a tile's big value: the exact amount and the rounded one
-- (the widget falls back to it when the exact one does not fit); `copper` nil
-- gives the em dash.
local function amount(copper)
  if copper == nil then return { text = DASH } end
  return { copper = copper, rounded = ns.Money.roundRate(copper) }
end

local function ratePart(perHour, formatMoney)
  if perHour == nil then return DASH end
  return money(perHour, formatMoney) .. L_PER_HOUR
end

-- Pure. The session clock text: the header's timer (UI/Header.lua).
local function clockText(seconds)
  local header = ns.UI and ns.UI.Header
  if header and header.formatElapsed then return header.formatElapsed(seconds) end
  return ns.History.duration(seconds)
end

-- The session's own state: "running", "paused" (stopped) or "resting" (the
-- clock waits in a city or while traveling; session.resting says which).
function StatTiles.sessionState(session)
  session = session or NONE
  if session.running == false then return "paused" end
  if session.resting == "travel" then return "traveling" end
  if session.resting then return "resting" end
  return "running"
end

local STATE_TEXT = { running = L_RUNNING, paused = L_PAUSED, resting = L_RESTING, traveling = L_TRAVELING }

-- The number of items the list shows (the sum of the rows' quantities, the
-- currencies left out): the same rows the Items value adds up, so a filter
-- narrows both.
function StatTiles.itemCount(view)
  local n = 0
  for _, row in ipairs((view or NONE).rows or NONE) do
    if not row.isCurrency and num(row.quantity) and row.quantity > 0 then n = n + row.quantity end
  end
  return n
end

-- Pure. The tiles of the Session tab for `view` (View.build), `session` and
-- `now`: a list of { key, label, value = { copper, rounded } or { text },
-- valueColor ("gold" / "ink"), sub (text), subColor ("hint" / "marketGood"),
-- bar (0..1, the goal tile only) } in reading order (left to right, top to
-- bottom). `formatMoney` formats the sub-lines (default Money.format, which
-- follows the coin icon and large amount options).
--   GOLD/H  the Total row's rate; sub-line: items per hour (and raw gold per
--           hour, when the table has a Raw gold row)
--   SESSION the clock; sub-line: running / paused / resting
--   TOTAL   the Total row's value; sub-line: items value (and raw gold)
--   GOAL    percent of the gold goal with a bar, the target under it; without
--           a goal LOOT: the number of items, and how many have no AH price
function StatTiles.build(view, session, now, formatMoney)
  view = view or NONE
  session = session or NONE
  local totals, gold, combined = view.totals or NONE, view.gold or NONE, view.combined or NONE
  local _, goldRow = ns.Util.rawGold()
  local U = ns.Util.upper
  local tiles = {}

  -- Gold per hour.
  local rate = combined.bestPerHour
  local sub = DASH
  if rate ~= nil then
    sub = ratePart(totals.bestPerHour, formatMoney)
    if goldRow then sub = sub .. SEP .. ratePart(gold.perHour, formatMoney) .. " " .. L_RAW end
  end
  tiles[#tiles + 1] = { key = "rate", label = U(L_RATE), value = amount(rate), valueColor = "gold",
    sub = sub, subColor = "hint" }

  -- The session clock and its state.
  local elapsed = 0
  if num(session.elapsedBase) and num(now) then elapsed = ns.Session.elapsed(session, now) end
  local state = StatTiles.sessionState(session)
  tiles[#tiles + 1] = { key = "session", label = U(L_SESSION), value = { text = clockText(elapsed) },
    valueColor = "ink", state = state,
    sub = (state == "running" and DOT or "") .. STATE_TEXT[state],
    subColor = state == "running" and "marketGood" or "hint" }

  -- The value counted: items plus raw gold as the Total row has it.
  local total = combined.best
  local totalSub = money(totals.best, formatMoney)
  if goldRow then totalSub = totalSub .. SEP .. money(gold.total, formatMoney) .. " " .. L_RAW
  elseif view.noCombined then totalSub = "" end
  tiles[#tiles + 1] = { key = "total", label = U(L_TOTAL), value = amount(num(total) and total or 0),
    valueColor = "ink", sub = totalSub, subColor = "hint" }

  -- The goal, or the item count without one.
  local goal = view.goal
  if type(goal) == "table" and num(goal.goal) and goal.goal > 0 then
    local pct = ns.View.goalPercent(goal)
    tiles[#tiles + 1] = { key = "goal", label = U(L_GOAL),
      value = { text = pct >= 100 and L_GOAL_REACHED or (pct .. "%"), short = pct .. "%" }, valueColor = "gold",
      sub = string.format(L_OF, (formatMoney or ns.Money.format)(goal.goal)), subColor = "hint",
      bar = ns.View.goalFraction(goal) }
  else
    local unpriced = tonumber(totals.unpriced) or 0
    tiles[#tiles + 1] = { key = "loot", label = U(L_LOOT), value = { text = tostring(StatTiles.itemCount(view)) },
      valueColor = "ink", sub = unpriced > 0 and (unpriced .. L_UNPRICED) or "", subColor = "hint" }
  end
  return tiles
end

-- ---------------------------------------------------------------------------
-- Footer bar

-- The zone the session is in now (the place Session.enterPlace tracks), or
-- the em dash.
function StatTiles.zoneText(session)
  local at = type(session) == "table" and session.at
  if type(at) == "table" and type(at.zone) == "string" and at.zone ~= "" then return at.zone end
  return DASH
end

-- Pure. The footer bar's pieces: { zoneLabel, zone, bestLabel, best = { copper,
-- rounded } or { text }, suffix }. `savedBest`: StatTiles.bestSaved of the
-- saved sessions; the running session's own rate (the tile's) counts too.
function StatTiles.footer(view, session, savedBest)
  local running = ((view or NONE).combined or NONE).bestPerHour
  local best = savedBest
  if num(running) and (not num(best) or running > best) then best = running end
  return { zoneLabel = L_ZONE, zone = StatTiles.zoneText(session), bestLabel = L_BEST_TODAY,
    best = amount(num(best) and best or nil), suffix = num(best) and L_PER_HOUR or "" }
end

-- The best gold per hour among today's saved sessions, or nil. A session's
-- value is what its History row shows (the best value of its items without
-- ignored ones, plus raw gold with opts.includeGold; History.totals), its
-- rate over its own length (nil under a minute). `opts`: now, dateFn
-- (os.date-like), includeGold, questGold, ignored.
-- Kept until History changes (History.version), the day, or an option it
-- reads does; the walk only looks at the start times first.
local cache = { list = false }

local function ignoredSig(ignored)
  local n, sum = 0, 0
  for id in pairs(type(ignored) == "table" and ignored or NONE) do n, sum = n + 1, sum + (tonumber(id) or 0) end
  return n .. ":" .. sum
end

function StatTiles.bestSaved(list, opts)
  opts = opts or NONE
  if type(list) ~= "table" or not num(opts.now) or type(opts.dateFn) ~= "function" then return nil end
  local History = ns.History
  local today = opts.dateFn("%Y-%m-%d", opts.now)
  local key = table.concat({ History.version, today, tostring(opts.includeGold ~= false), tostring(opts.questGold),
    ignoredSig(opts.ignored) }, "|")
  if cache.list == list and cache.key == key then return cache.value end
  local best
  for _, e in ipairs(list) do
    -- A session of today started within the last day.
    if History.valid(e) and e.startedAt >= opts.now - 86400 and opts.dateFn("%Y-%m-%d", e.startedAt) == today then
      local _, _, bestItems = History.totals(e, opts.ignored)
      local value = bestItems + (opts.includeGold ~= false and History.goldOf(e, opts.questGold) or 0)
      local perHour = History.perHour(value, e.elapsed)
      if perHour and (not best or perHour > best) then best = perHour end
    end
  end
  cache.list, cache.key, cache.value = list, key, best
  return best
end
