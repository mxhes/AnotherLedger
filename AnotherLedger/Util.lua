local ADDON, ns = ...

-- Small helpers shared by every module. Loaded first; pure except `say`.
local Util = {}

local huge = math.huge
local floor = math.floor

-- A "secret" value: unit names, GUIDs and tooltip lines the client hides
-- from addons in restricted contexts (instances, combat). Comparing,
-- concatenating or matching one raises "attempt to compare ... a secret
-- string value" and taints the addon, so such values are dropped unread.
-- issecretvalue is looked up at call time; without it nothing is secret.
function Util.isSecret(v)
  local f = _G.issecretvalue
  if type(f) ~= "function" then return false end
  local ok, secret = pcall(f, v)
  return not ok or secret == true
end

-- A unit-state call's result as a plain boolean, or nil when the client hides
-- it (a secret boolean raises "attempt to perform boolean test" when tested).
function Util.plainBool(v)
  if Util.isSecret(v) then return nil end
  return v and true or false
end

-- A real, finite number (saved variables and addon APIs can hand back
-- anything, the client also secret numbers, which are never compared).
function Util.isNumber(v)
  return type(v) == "number" and not Util.isSecret(v) and v == v and v ~= huge and v ~= -huge
end

local isNumber = Util.isNumber

-- `v` when it is a readable, non-empty string, else nil.
function Util.plainString(v)
  if type(v) ~= "string" or Util.isSecret(v) or v == "" then return nil end
  return v
end

function Util.isPositive(v)
  return isNumber(v) and v > 0
end

function Util.isPositiveInt(v)
  return isNumber(v) and v > 0 and v == floor(v)
end

-- `v` when it is a number >= 0, else 0.
function Util.nonNegative(v)
  return isNumber(v) and v >= 0 and v or 0
end

-- Characters of a UTF-8 string (bytes that do not continue a sequence), so
-- "Bär" is 3, not 4.
function Util.charCount(s)
  return select(2, s:gsub("[^\128-\191]", ""))
end

-- A deep copy of `v` (tables copied all the way down; other values as they are).
function Util.copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = Util.copy(x) end
  return out
end

function Util.clamp(v, lo, hi)
  if hi < lo then hi = lo end
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

-- Capitals for the filled source chips: ASCII letters and the German umlauts
-- (UTF-8 a-, o-, u-umlaut become A-, O-, U-umlaut); every other byte stays, the
-- sharp s too. Not string.upper, which follows the client's locale. A value
-- that is not a string gives "".
function Util.upper(s)
  if type(s) ~= "string" then return "" end
  s = s:gsub("[a-z]+", string.upper)
  return (s:gsub("\195([\164\182\188])", function(c) return "\195" .. string.char(c:byte() - 32) end))
end

-- Age in its largest whole unit: "3d", "5h", "12m" (never below "1m").
function Util.shortAge(seconds)
  if seconds >= 86400 then return floor(seconds / 86400) .. "d" end
  if seconds >= 3600 then return floor(seconds / 3600) .. "h" end
  return math.max(1, floor(seconds / 60)) .. "m"
end

-- The saved value of option `key` (Options.get), or `fallback` before the
-- saved variables are loaded or without the option registry (some tests).
function Util.setting(key, fallback)
  local O = ns.Options
  if not (O and ns.db) then return fallback end
  local v = O.get(ns.db, key)
  if v == nil then return fallback end
  return v
end

-- Option "rawGold": whether looted raw gold counts in the totals, and whether
-- the footer table shows its own Raw gold row. Returns counted, row.
local RAW_GOLD = { row = { true, true }, total = { true, false }, apart = { false, true }, off = { false, false } }
function Util.rawGold()
  local mode = RAW_GOLD[Util.setting("rawGold", "row")] or RAW_GOLD.row
  return mode[1], mode[2]
end

-- Whether raw gold counts in the totals (option "rawGold").
function Util.goldCounted()
  return (Util.rawGold())
end

-- Whether quest reward gold counts in every figure (option "countQuestGold").
function Util.questGoldCounted()
  return Util.setting("countQuestGold", true) ~= false
end

local PREFIX = "|cff33ff99AnotherLedger|r: "

-- Chat line with the addon prefix.
function Util.say(msg)
  print(PREFIX .. msg)
end

ns.Util = Util
