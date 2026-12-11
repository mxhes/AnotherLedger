local h = ...
local ns = h.load({ "Util.lua", "Money.lua", "Theme.lua", "Tooltip.lua", "Prices.lua", "Session.lua", "History.lua",
  "View.lua", "ViewZones.lua", "UI/RowSwitch.lua", "UI/ZoneRanking.lua" })
local V, T = ns.View, ns.Theme

-- ---------------------------------------------------------------------------
-- The period cut (View.zoneSince), DST-safe through the injected date function

local DAY = 86400
local NOON = os.time({ year = 2026, month = 12, day = 11, hour = 12 })

h.test("Zones period: the first day of Today, 7 days and 30 days", function()
  local function day(t) return os.date("%Y-%m-%d", t) end
  h.eq(V.zoneSince("today", NOON, os.date).day, "2026-12-11")
  h.eq(V.zoneSince("7", NOON, os.date).day, "2026-12-05")
  h.eq(V.zoneSince("30", NOON, os.date).day, "2026-11-12")
  -- the key names the period and the day: it changes with the day, not with the second
  h.eq(V.zoneSince("7", NOON, os.date).key, "7:2026-12-05")
  h.eq(V.zoneSince("7", NOON + 600, os.date).key, "7:2026-12-05")
  h.eq(V.zoneSince("7", NOON + DAY, os.date).key, "7:2026-12-06")
  -- just after midnight and just before it count the same day
  local early = os.time({ year = 2026, month = 12, day = 11, hour = 0, min = 5 })
  local late = os.time({ year = 2026, month = 12, day = 11, hour = 23, min = 55 })
  h.eq(V.zoneSince("today", early, os.date).day, "2026-12-11")
  h.eq(V.zoneSince("today", late, os.date).day, "2026-12-11")
  h.eq(day(NOON), "2026-12-11")
end)

h.test("Zones period: all time, unknown periods and a missing clock or date function have no cut", function()
  h.eq(V.zoneSince("all", NOON, os.date), nil)
  h.eq(V.zoneSince("nonsense", NOON, os.date), nil)
  h.eq(V.zoneSince(nil, NOON, os.date), nil)
  h.eq(V.zoneSince("7", nil, os.date), nil)
  h.eq(V.zoneSince("7", NOON, nil), nil)
  h.eq(V.zoneSince("7", NOON, function() return nil end), nil)
  h.eq(V.ZONE_PERIODS, { "today", "7", "30", "all" })
  h.eq(V.ZONE_PERIOD_DEFAULT, "all")
end)

-- A zone whose clock goes forward an hour (UTC+1 until 01:00 UTC on 2026-03-29,
-- then UTC+2): local 29 March has 23 hours.
local function utc(y, m, d, hh, mm)
  -- seconds since the epoch of a UTC time (days from civil, whatever zone the machine is in)
  if m <= 2 then y = y - 1 end
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
  local days = era * 146097 + yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy - 719468
  return days * 86400 + hh * 3600 + (mm or 0) * 60
end
local function dstDate(fmt, t)
  local switch = utc(2026, 3, 29, 1)
  return os.date("!" .. fmt, t + (t < switch and 3600 or 7200))
end

h.test("Zones period: a day of 23 hours is still one day (clock forward in spring)", function()
  -- Local 2 April 00:10: 7 days start on 27 March. Six times 86400 s back would
  -- land at 23:10 on 26 March, because 29 March was an hour short.
  local now = utc(2026, 4, 1, 22, 10) -- 00:10 local (UTC+2)
  h.eq(dstDate("%Y-%m-%d", now), "2026-04-02")
  h.eq(dstDate("%Y-%m-%d", now - 6 * DAY), "2026-03-26")
  local since = V.zoneSince("7", now, dstDate)
  h.eq(since.day, "2026-03-27")
  h.eq(V.zoneSince("today", now, dstDate).day, "2026-04-02")
  h.eq(V.zoneSince("30", now, dstDate).day, "2026-03-04")
  -- the entries around midnight of the first day
  h.eq(V.inZoneSince(since, { startedAt = utc(2026, 3, 26, 23, 30) }), true) -- 00:30 on the 27th (UTC+1)
  h.eq(V.inZoneSince(since, { startedAt = utc(2026, 3, 26, 22, 30) }), false) -- 23:30 on the 26th
end)

h.test("Zones period: which entries count (the running session always)", function()
  local since = V.zoneSince("7", NOON, os.date)
  local function at(day, hour) return os.time({ year = 2026, month = 12, day = day, hour = hour }) end
  h.eq(V.inZoneSince(since, { startedAt = at(5, 0) }), true)
  h.eq(V.inZoneSince(since, { startedAt = at(4, 23) }), false)
  h.eq(V.inZoneSince(since, { startedAt = at(11, 12) }), true)
  h.eq(V.inZoneSince(since, { startedAt = at(12, 9) }), true) -- a clock ahead: not dropped
  h.eq(V.inZoneSince(since, { live = true }), true)
  h.eq(V.inZoneSince(since, { startedAt = "x" }), false)
  h.eq(V.inZoneSince(since, {}), false)
  h.eq(V.inZoneSince(nil, { startedAt = 1 }), true)
end)

-- ---------------------------------------------------------------------------
-- History Zones over a period

local function link(name) return "|cff0070dd|Hitem:1::|h[" .. name .. "]|h|r" end
local PRICES = { [1] = { ah = 100 }, [2] = { ah = 1000 }, [3] = { ah = 10 } }
local INFO = { [1] = { name = "Dust", quality = 1 }, [2] = { name = "Gem", quality = 4 }, [3] = { name = "Cloth", quality = 2 } }
local function lookup(id) return PRICES[id] end
local function itemInfo(id) return INFO[id] end

local function at(day, hour) return os.time({ year = 2026, month = 12, day = day, hour = hour or 12 }) end

-- A saved session of `day` December: zones = { Zone = { time, items = { [id] = qty } } }
local function saved(day, zones, extra)
  local e = { startedAt = at(day), elapsed = 3600, gold = 0, nItems = 0, vendor = 0, ah = 0, items = {}, zones = {} }
  for zone, z in pairs(zones) do
    local subItems = {}
    for id, qty in pairs(z.items or {}) do
      e.items[id] = e.items[id] or { id = id, key = id, link = link("I" .. id), qty = 0, lastSeen = 5 }
      e.items[id].qty = e.items[id].qty + qty
      subItems[id] = qty
    end
    e.zones[zone] = { subs = { S = { time = z.time, gold = z.gold or 0, items = subItems } } }
  end
  for k, v in pairs(extra or {}) do e[k] = v end
  return e
end

local function live(zones)
  local e = { live = true, gold = 0, items = {}, zones = {} }
  for zone, z in pairs(zones) do
    local subItems = {}
    for id, qty in pairs(z.items or {}) do
      e.items[id] = { id = id, key = id, link = link("I" .. id), qty = qty, lastSeen = 9 }
      subItems[id] = qty
    end
    e.zones[zone] = { subs = { S = { time = z.time, gold = 0, items = subItems } } }
  end
  return e
end

local function opts(extra)
  local o = { lookup = lookup, itemInfo = itemInfo, sort = "ah", now = NOON, dateFn = os.date }
  for k, v in pairs(extra or {}) do o[k] = v end
  return o
end

local function byZone(view)
  local out = {}
  for _, r in ipairs(view.rows) do
    if r.zoneKey and not r.subKey then out[r.zoneKey] = r end
  end
  return out
end

local function history()
  return {
    saved(11, { A = { time = 3600, items = { [1] = 10 } } }),               -- today: 1000
    saved(8, { A = { time = 3600, items = { [1] = 5 } }, B = { time = 3600, items = { [2] = 1 } } }), -- 3 days ago
    saved(1, { B = { time = 7200, items = { [2] = 2 } }, C = { time = 3600, items = { [3] = 1 } } }),  -- 10 days ago
    saved(10, { A = { time = 60, items = { [3] = 1 } } }, { startedAt = at(10, 8) }),
  }
end

h.test("Zones period: only the saved sessions of the period are added up", function()
  local zones = byZone(V.buildZones(history(), opts({ zonePeriod = "all" }), {}))
  h.eq(zones.A.placeTime, 3600 + 3600 + 60); h.eq(zones.A.value, 1000 + 500 + 10)
  h.eq(zones.B.placeTime, 3600 + 7200); h.eq(zones.C ~= nil, true)
  local week = V.buildZones(history(), opts({ zonePeriod = "7" }), {})
  zones = byZone(week)
  h.eq(zones.A.value, 1000 + 500 + 10); h.eq(zones.B.placeTime, 3600); h.eq(zones.C, nil)
  h.eq(week.period, "7")
  local today = V.buildZones(history(), opts({ zonePeriod = "today" }), {})
  zones = byZone(today)
  h.eq(zones.A.value, 1000); h.eq(zones.B, nil); h.eq(zones.C, nil)
  h.eq(today.period, "today")
  local month = byZone(V.buildZones(history(), opts({ zonePeriod = "30" }), {}))
  h.eq(month.C ~= nil, true)
  -- footer and header follow the list
  h.eq(today.totals.best, 1000)
  h.eq(today.headerInfo, "1 place")
  -- no period, an unknown one, or no clock: all time
  h.eq(V.buildZones(history(), opts(), {}).period, "all")
  h.eq(#V.buildZones(history(), opts({ zonePeriod = "nonsense" }), {}).rows, 3)
  h.eq(#V.buildZones(history(), opts({ zonePeriod = "today", dateFn = false }), {}).rows, 3)
end)

h.test("Zones period: the running session always counts", function()
  local entries = history()
  entries[#entries + 1] = live({ A = { time = 600, items = { [2] = 1 } }, D = { time = 600, items = { [1] = 1 } } })
  local zones = byZone(V.buildZones(entries, opts({ zonePeriod = "today" }), {}))
  h.eq(zones.A.value, 1000 + 1000); h.eq(zones.D.value, 100); h.eq(zones.B, nil)
  -- and the same through the cache
  local cached = byZone(V.buildZones(entries, opts({ zonePeriod = "today", historyKey = "k1", valueKey = "v1" }), {}))
  h.eq(cached.A.value, 2000); h.eq(cached.D.value, 100); h.eq(cached.B, nil)
  -- a session with nothing yet adds nothing
  local empty = V.buildZones({ live({}) }, opts({ zonePeriod = "7" }), {})
  h.eq(#empty.rows, 0)
end)

h.test("Zones period: cached builds match the plain ones, over a period too", function()
  local entries = history()
  entries[#entries + 1] = live({ A = { time = 600, items = { [2] = 1 } } })
  for _, period in ipairs(V.ZONE_PERIODS) do
    local plain = V.buildZones(entries, opts({ zonePeriod = period }), {})
    for _ = 1, 2 do
      local cached = V.buildZones(entries, opts({ zonePeriod = period, historyKey = "k2", valueKey = "v2" }), {})
      h.eq(#cached.rows, #plain.rows, period)
      for i, r in ipairs(plain.rows) do
        h.eq(cached.rows[i].key, r.key, period); h.eq(cached.rows[i].value, r.value, period)
      end
      h.eq(cached.totals.best, plain.totals.best, period)
    end
  end
end)

h.test("Zones period: the Daily farm and Mobs keep reading all of History", function()
  local entries = history()
  local base = V.dailyFarm(entries, opts({ historyKey = "k3", valueKey = "v3" }), 0)
  h.eq(base ~= nil, true)
  -- the period given to the farm's options changes nothing
  local withPeriod = V.dailyFarm(entries, opts({ zonePeriod = "today", historyKey = "k3", valueKey = "v3" }), 0)
  h.eq(withPeriod.best.zone, base.best.zone); h.eq(withPeriod.best.value, base.best.value)
  -- today alone has only A; the farm still knows B and C of the older sessions
  local only = V.buildZones(entries, opts({ zonePeriod = "today", historyKey = "k3", valueKey = "v3" }), {})
  h.eq(#only.rows, 1)
  local farm = V.dailyFarm(entries, opts({ historyKey = "k3", valueKey = "v3" }), 0)
  h.eq(farm.best.value, base.best.value)
  -- the Mobs build ignores the option as well
  local mobsAll = V.buildMobs(entries, opts({ historyKey = "k3", valueKey = "v3" }))
  local mobsPeriod = V.buildMobs(entries, opts({ zonePeriod = "today", historyKey = "k3", valueKey = "v3" }))
  h.eq(#mobsPeriod.rows, #mobsAll.rows)
end)

h.test("Zones period: a period does not recount the saved History for all time, and repeats are kept", function()
  local entries = history()
  local calls = 0
  local valid = ns.History.valid
  ns.History.valid = function(e) calls = calls + 1; return valid(e) end
  local function build(period)
    return V.buildZones(entries, opts({ zonePeriod = period, historyKey = "k4", valueKey = "v4" }), {})
  end
  build("all")
  local all = calls
  h.eq(all, 4)
  build("7")
  local week = calls - all
  h.eq(week, 3) -- only the three saved sessions of the week were added up
  local before = calls
  build("all"); build("7"); build("all")
  h.eq(calls, before) -- both kept
  build("30")
  build("today")
  local kept = calls
  build("7"); build("30"); build("today"); build("all")
  h.eq(calls, kept) -- three periods are kept at a time
  -- a History change drops them all
  local changed = V.buildZones(entries, opts({ zonePeriod = "7", historyKey = "k5", valueKey = "v4" }), {})
  h.eq(#changed.rows, 2)
  h.eq(calls > kept, true)
  ns.History.valid = valid
end)

h.test("Zones period: more periods than the cache keeps drop the oldest and still build right", function()
  local entries = history()
  local function build(now, period)
    return V.buildZones(entries, opts({ zonePeriod = period, now = now, historyKey = "k6", valueKey = "v6" }), {})
  end
  local a = build(NOON, "7")
  local rows = #a.rows
  -- four more days: each is a new key (the first day moves); the first is dropped
  for i = 1, 4 do build(NOON + i * DAY, "7") end
  h.eq(#build(NOON, "7").rows, rows)
  h.eq(byZone(build(NOON + 4 * DAY, "7")).B, nil) -- the 8th..: the session of the 8th is out
end)

h.test("Zones period: the budgeted valuation is tracked per period (a finished all-time one is not a finished week)", function()
  local entries = history()
  local function budgeted(period, spend)
    local o = opts({ zonePeriod = period, historyKey = "k7", valueKey = "v7", valueBase = "base" })
    local used = 0
    o.expired = function() used = used + 1; return spend and used > 1 end
    return V.buildZones(entries, o, {})
  end
  h.eq(budgeted("all", false).pending, nil) -- all time valued completely
  -- the week was not: with a spent budget it is not complete, whatever all time did
  local week = budgeted("7", true)
  h.eq(week.pending, true)
  -- given time, it completes and a later build is complete at once
  h.eq(budgeted("7", false).pending, nil)
  h.eq(budgeted("7", true).pending, nil)
end)

-- ---------------------------------------------------------------------------
-- Ranking

local function ranking(entries, extra)
  local o = opts({ zoneRanking = true, rankMinSeconds = 1200 })
  for k, v in pairs(extra or {}) do o[k] = v end
  return V.buildZones(entries, o, {}).ranking
end

-- Zones: Fast 1h 1000 g (qty 10 Gem? see below); values are copper per item (Dust 100, Gem 1000, Cloth 10).
local function rankHistory()
  return {
    saved(11, {
      Fast = { time = 3600, items = { [2] = 4, [1] = 10 } }, -- 4000 + 1000 = 5000 / h
      Mid = { time = 3600, items = { [2] = 2 } },            -- 2000 / h
      Slow = { time = 3600, items = { [1] = 5 } },           -- 500 / h
      Short = { time = 600, items = { [2] = 9 } },           -- 10 minutes: under the minimum
      Fourth = { time = 3600, items = { [3] = 1 } },         -- 10 / h
    }),
    saved(10, { Fast = { time = 3600, items = { [1] = 1 } }, Mid = { time = 1800, items = { [1] = 5 } } }),
  }
end

h.test("ranking: the best zones by gold per hour, with a minimum time and at most three", function()
  local r = ranking(rankHistory())
  h.eq(#r, 3)
  h.eq({ r[1].zoneKey, r[2].zoneKey, r[3].zoneKey }, { "Fast", "Mid", "Slow" })
  h.eq({ r[1].rank, r[2].rank, r[3].rank }, { 1, 2, 3 })
  -- Fast: (5000 + 100) over 2 h
  h.near(r[1].perHour, 2550, 0.001)
  h.eq(r[1].fraction, 1); h.eq(r[1].vsPercent, nil)
  h.eq(r[2].vsPercent, math.floor((1 - r[2].perHour / r[1].perHour) * 100 + 0.5))
  h.eq(r[1].name, "Fast"); h.eq(r[1].time, 7200)
  h.eq(type(r[1].hint), "function")
  h.eq(r[1].rateText, ns.Money.format(ns.Money.roundRate(r[1].perHour)) .. "/h")
  -- the minimum is the option's: a lower one lets Short in (9 gems in 10 minutes)
  local low = ranking(rankHistory(), { rankMinSeconds = 0 })
  h.eq(low[1].zoneKey, "Short")
  h.eq(low[1].vsPercent, nil)
end)

h.test("ranking: sessions, items looted and the top item", function()
  local r = ranking(rankHistory())
  h.eq(r[1].sessions, 2); h.eq(r[2].sessions, 2); h.eq(r[3].sessions, 1)
  h.eq(r[1].items, 4 + 10 + 1); h.eq(r[2].items, 2 + 5)
  h.eq(r[1].topName, "Gem"); h.eq(r[1].topQuality, 4)
  h.eq(r[3].topName, "Dust"); h.eq(r[3].topQuality, 1)
  -- the running session is a session of its zone, and its loot counts
  local entries = rankHistory()
  entries[#entries + 1] = live({ Slow = { time = 600, items = { [2] = 1 } } })
  local with = ranking(entries)
  local slow
  for _, e in ipairs(with) do if e.zoneKey == "Slow" then slow = e end end
  h.eq(slow.sessions, 2); h.eq(slow.items, 6); h.eq(slow.topName, "Gem")
end)

h.test("ranking: a zone without priced loot has no top item; zones without time are left out", function()
  local entries = { saved(11, { Cheap = { time = 3600, items = { [9] = 3 } } }) }
  local r = ranking(entries, { lookup = function(id) return id == 9 and { vendor = 5 } or nil end })
  h.eq(#r, 1); h.eq(r[1].topName, "I9")
  h.eq(r[1].items, 3)
  -- no item has a value: a rate of 0 does not rank
  h.eq(#ranking(entries, { lookup = function() return nil end }), 0)
  -- loot without recorded time is no zone to rank
  local old = { startedAt = at(11), elapsed = 3600, gold = 0, nItems = 1, vendor = 0, ah = 0, places = { "Old" },
    items = { [2] = { id = 2, key = 2, link = link("x"), qty = 1 } } }
  h.eq(#ranking({ old }), 0)
end)

h.test("ranking: ties go to the longer time, then the name; fewer than three show fewer", function()
  local entries = { saved(11, {
    Beta = { time = 3600, items = { [2] = 1 } }, Alpha = { time = 3600, items = { [2] = 1 } },
    Long = { time = 7200, items = { [2] = 2 } } }) }
  local r = ranking(entries)
  h.eq({ r[1].zoneKey, r[2].zoneKey, r[3].zoneKey }, { "Long", "Alpha", "Beta" })
  h.eq(r[2].vsPercent, 0)
  h.eq(#ranking({ saved(11, { Only = { time = 3600, items = { [2] = 1 } } }) }), 1)
  h.eq(#ranking({}), 0)
end)

h.test("ranking: follows the period and the counting options; off it is empty", function()
  local entries = rankHistory()
  h.eq(#V.buildZones(entries, opts(), {}).ranking, 0)
  local today = ranking(entries, { zonePeriod = "today" })
  h.eq(today[1].zoneKey, "Fast"); h.eq(today[1].sessions, 1); h.eq(today[1].time, 3600)
  -- raw gold counts like the rows: a zone's gold per hour includes it
  local gold = { saved(11, { A = { time = 3600, items = {}, gold = 30000 }, B = { time = 3600, items = { [2] = 1 } } }) }
  local both = ranking(gold, { includeGold = true })
  h.eq(both[1].zoneKey, "A")
  local without = ranking(gold, { includeGold = false })
  h.eq(without[1].zoneKey, "B"); h.eq(#without, 1)
  -- the ranking is the cached build's too
  local cached = ranking(entries, { historyKey = "k8", valueKey = "v8" })
  h.eq(cached[1].zoneKey, "Fast"); h.eq(cached[1].items, 15)
end)

h.test("ranking: texts", function()
  local r = ranking(rankHistory())
  local first = ns.View.rankingDetail(r[1], "a335ee")
  h.eq(first, "2h 0m \194\183 15 items \194\183 top: |cffa335eeGem|r")
  local second = ns.View.rankingDetail(r[2], nil)
  h.eq(second:find("^\226\136\146%d+%% vs #1 \194\183 ") ~= nil, true)
  h.eq(second:find("top: Gem", 1, true) ~= nil, true)
  h.eq(ns.View.rankingSessions(r[1]), "\194\183 2 sessions")
  h.eq(ns.View.rankingSessions(r[3]), "\194\183 1 session")
  -- no priced item: no top part
  h.eq(ns.View.rankingDetail({ time = 3600, items = 1 }, "ffffff"), "1h 0m \194\183 1 item")
end)

-- ---------------------------------------------------------------------------
-- The fit rule: the list under the block keeps statGridListRows rows

h.test("ranking fit: 3 rows, then 2, 1 and 0 as the window gets lower", function()
  local Z, S = ns.UI.ZoneRanking, T.sizes
  h.eq(Z.rowHeight(), 48)
  h.eq(Z.pillsHeight(), 28)
  h.eq(Z.blockHeight(0), 28); h.eq(Z.blockHeight(3), 28 + 3 * 52)
  -- chrome 24, header 112 (rows + sub-tabs), footer table 72, no Top finds, 3 list rows
  local function fit(window, footer, available)
    return Z.rowsFit(window, 112, footer or 72, 0, 0, available or 3)
  end
  local fixed = 24 + 112 + 28 + 72 + S.statGridListRows * S.rowHeight
  h.eq(fit(fixed + 3 * 52), 3)
  h.eq(fit(fixed + 3 * 52 - 1), 2)
  h.eq(fit(fixed + 2 * 52), 2)
  h.eq(fit(fixed + 52), 1)
  h.eq(fit(fixed + 51), 0)
  h.eq(fit(fixed - 100), 0)
  -- never more than there are
  h.eq(fit(fixed + 1000, 72, 2), 2)
  h.eq(fit(fixed + 1000, 72, 0), 0)
  -- a taller footer (the notes line) or the Top finds block cost rows
  h.eq(fit(fixed + 3 * 52, 72 + 16), 2)
  h.eq(Z.rowsFit(fixed + 3 * 52, 112, 72, 20, 0, 3), 2)
  -- the Blizzard frame's title bar takes room too
  h.eq(Z.rowsFit(fixed + 3 * 52, 112, 72, 0, 10, 3), 2)
  -- the list keeps its rows at the window's minimum height
  h.eq(fit(S.minHeight) * 52 <= S.minHeight - fixed + 52, true)
  h.eq(S.minHeight - (fixed + fit(S.minHeight) * 52) >= 0, true)
end)

h.test("ranking: it shows on Zones in every skin", function()
  local Z = ns.UI.ZoneRanking
  h.eq(Z.shows({ kind = "zones" }), true)
  h.eq(Z.shows({ kind = "mobs" }), false)
  h.eq(Z.shows(nil), false)
end)

h.test("Zones period switch: saved with the profile and validated; the pills are its only control", function()
  local P = ns.UI.ZonePeriod
  h.eq(P.current(nil), "all")
  h.eq(P.current({ settings = { zonePeriod = "7" } }), "7")
  h.eq(P.current({ settings = { zonePeriod = "yesterday" } }), "all")
  h.eq(P.current({ zonePeriod = "7" }), "all") -- not the account table
  h.eq(P.label("today"), "Today"); h.eq(P.label("all"), "All time"); h.eq(P.label("nonsense"), "All time")
  h.eq(P.labels(), { "Today", "7 days", "30 days", "All time" })
  -- no button: the sub-tab row's switches are the Trade and Mobs ones
  h.eq(#ns.UI.RowSwitch.all, 2)
  for _, switch in ipairs(ns.UI.RowSwitch.all) do h.eq(switch ~= P, true) end
end)
