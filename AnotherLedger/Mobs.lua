local ADDON, ns = ...

local num = ns.Util.isNumber

-- What each mob (by NPC ID) and gathering node (by object ID) dropped and
-- how often it was looted. Pure: the loot window calls are passed in (Core
-- wires them). `kills` stays 0: the combat log is closed to addons on this
-- client; the field keeps the saved shape. Shape of `mobs` (session.mobs and
-- History entries):
--   mobs[key] = { name, kind = "npc" | "node", kills, looted, gold,
--                 items = { [itemKey] = qty }, places = { [place] = n },
--                 seen, drops = { [itemKey] = corpses } }
-- `seen` counts the corpses or nodes whose loot window was read and `drops`
-- how many of them had each item (Mobs.noteWindow), taken or not: the drop
-- chance is drops / seen. Both are missing in data saved before they existed.
-- `key` is "npc:<id>" or "obj:<id>". `state` is the caller's per-login
-- bookkeeping (GUIDs seen), never saved.
local Mobs = {}
ns.Mobs = Mobs

-- Per-login GUID sets are emptied once they grow this large (long sessions).
local MAX_GUIDS = 5000

local GUID_KINDS = { Creature = "npc", Vehicle = "npc", GameObject = "node" }

-- "Creature-0-3110-0-12-2546-000012ABCD" -> "npc:2546", "npc";
-- "GameObject-...-1731-..." -> "obj:1731", "node"; anything else nil.
function Mobs.idOf(guid)
  if type(guid) ~= "string" or ns.Util.isSecret(guid) then return nil end
  -- One match, no table: the combat log and mouseover call this often.
  local prefix, idText = guid:match("^([^%-]+)%-[^%-]+%-[^%-]+%-[^%-]+%-[^%-]+%-([^%-]+)")
  local kind = GUID_KINDS[prefix]
  local id = tonumber(idText)
  if not (kind and id) then return nil end
  return (kind == "node" and "obj:" or "npc:") .. id, kind
end

local function call(env, name, ...)
  local fn = env[name]
  if type(fn) ~= "function" then return false end
  return pcall(fn, ...)
end

local LOOT_SLOT_ITEM, LOOT_SLOT_MONEY = 1, 2

-- One loot window slot: { kind = "item" | "money", link, qty, sources =
-- { { guid, qty }, ... } }, or nil (currency, empty, no API). A money slot's
-- qty is its copper, the sum of its sources.
-- Uses GetLootSlotType, GetLootSlotLink, GetLootSlotInfo (3rd return the
-- quantity) and GetLootSourceInfo (guid, qty pairs, copper for money).
function Mobs.readSlot(env, slot)
  local ok, slotType = call(env, "GetLootSlotType", slot)
  if not ok or (slotType ~= LOOT_SLOT_ITEM and slotType ~= LOOT_SLOT_MONEY) then return nil end
  local okInfo, _, _, quantity = call(env, "GetLootSlotInfo", slot)
  local qty = okInfo and num(quantity) and quantity or 0
  local sources = {}
  local okSrc, packed = false, nil
  if type(env.GetLootSourceInfo) == "function" then
    packed = { pcall(env.GetLootSourceInfo, slot) }
    okSrc = packed[1]
  end
  if okSrc then
    local i = 2
    while type(packed[i]) == "string" and not ns.Util.isSecret(packed[i]) do
      sources[#sources + 1] = { guid = packed[i], qty = num(packed[i + 1]) and packed[i + 1] or nil }
      i = i + 2
    end
  end
  -- A single source without its quantity has the whole slot.
  if #sources == 1 and sources[1].qty == nil then sources[1].qty = qty end
  for i = #sources, 1, -1 do
    if not num(sources[i].qty) then table.remove(sources, i) end
  end
  if slotType == LOOT_SLOT_MONEY then
    local copper = 0
    for _, s in ipairs(sources) do copper = copper + s.qty end
    return { kind = "money", qty = copper, sources = sources }
  end
  local okLink, link = call(env, "GetLootSlotLink", slot)
  if not (okLink and type(link) == "string") then return nil end
  return { kind = "item", link = link, qty = qty, sources = sources }
end

local function entry(mobs, key, kind)
  local e = mobs[key]
  if not e then
    e = { kind = kind, kills = 0, looted = 0, gold = 0, items = {}, places = {} }
    mobs[key] = e
  end
  return e
end

local function kindOf(key)
  return type(key) == "string" and key:sub(1, 4) == "obj:" and "node" or "npc"
end

-- The GUID sets. When one is full they all start over together: a seen set
-- kept while the drop set was emptied would count a corpse read again as a
-- new drop of something already seen (a chance over 100%).
local GUID_SETS = { "lootedGUIDs", "seenGUIDs", "dropGUIDs" }

local function guidSet(state, field)
  for _, name in ipairs(GUID_SETS) do
    if (state[name .. "N"] or 0) >= MAX_GUIDS then
      for _, n in ipairs(GUID_SETS) do state[n], state[n .. "N"] = {}, 0 end
      break
    end
  end
  local set = state[field]
  if type(set) ~= "table" then
    set = {}
    state[field], state[field .. "N"] = set, 0
  end
  return set
end

local function remember(state, field, guid)
  local set = guidSet(state, field)
  if set[guid] then return false end
  set[guid] = true
  state[field .. "N"] = (state[field .. "N"] or 0) + 1
  return true
end

-- `looted` counts each corpse or node (GUID) once. Returns true for a new one.
function Mobs.noteLooted(mobs, key, guid, state)
  local e = entry(mobs, key, kindOf(key))
  if type(guid) == "string" and remember(state, "lootedGUIDs", guid) then
    e.looted = e.looted + 1
    return true
  end
  return false
end

-- The slots of a loot window just read (Mobs.readSlot, by slot number): each
-- corpse or node in it is `seen` once, and each item it holds counts once in
-- its `drops`, however many slots or how large the stack.
function Mobs.noteWindow(mobs, slots, state)
  if type(slots) ~= "table" then return end
  for _, slot in pairs(slots) do
    local itemKey = type(slot) == "table" and slot.kind == "item" and ns.LootParse.itemKey(slot.link) or nil
    for _, s in ipairs(type(slot) == "table" and type(slot.sources) == "table" and slot.sources or {}) do
      local key, kind = Mobs.idOf(s.guid)
      if key then
        local e = entry(mobs, key, kind)
        if remember(state, "seenGUIDs", s.guid) then e.seen = (e.seen or 0) + 1 end
        if itemKey and remember(state, "dropGUIDs", s.guid .. "|" .. itemKey) then
          if type(e.drops) ~= "table" then e.drops = {} end
          e.drops[itemKey] = (e.drops[itemKey] or 0) + 1
        end
      end
    end
  end
end

-- A money slot with every source's copper scaled by `factor` (your share in
-- a group); other slots unchanged. A new table.
function Mobs.scaleMoney(slot, factor)
  if type(slot) ~= "table" or slot.kind ~= "money" or not num(factor) then return slot end
  local sources, total = {}, 0
  for i, s in ipairs(slot.sources or {}) do
    local q = num(s.qty) and math.floor(s.qty * factor + 0.5) or nil
    sources[i] = { guid = s.guid, qty = q }
    total = total + (q or 0)
  end
  return { kind = "money", qty = total, sources = sources }
end

-- One cleared loot slot: each source (a mob or node) gets its own share.
function Mobs.credit(mobs, slot, place, names, state)
  if type(slot) ~= "table" or type(slot.sources) ~= "table" then return end
  local itemKey = slot.kind == "item" and ns.LootParse.itemKey(slot.link) or nil
  if slot.kind == "item" and not itemKey then return end
  for _, s in ipairs(slot.sources) do
    local key, kind = Mobs.idOf(s.guid)
    if key and num(s.qty) and s.qty > 0 then
      local e = entry(mobs, key, kind)
      if itemKey then
        e.items[itemKey] = (e.items[itemKey] or 0) + s.qty
      else
        e.gold = e.gold + s.qty
      end
      local name = type(names) == "table" and names[key] or nil
      if type(name) == "string" and name ~= "" then e.name = name end
      -- A place counts each corpse or node once, like `looted`.
      if Mobs.noteLooted(mobs, key, s.guid, state) and type(place) == "string" then
        e.places[place] = (e.places[place] or 0) + 1
      end
    end
  end
end

local function validEntry(e)
  return type(e) == "table" and (e.kind == "npc" or e.kind == "node") and num(e.kills) and num(e.looted)
    and num(e.gold) and type(e.items) == "table" and type(e.places) == "table"
end

local function addInto(dst, src)
  for key, e in pairs(src) do
    if type(key) == "string" and validEntry(e) then
      local d = dst[key]
      if not d then
        d = { kind = e.kind, kills = 0, looted = 0, gold = 0, items = {}, places = {} }
        dst[key] = d
      end
      if type(e.name) == "string" and d.name == nil then d.name = e.name end
      d.kills, d.looted, d.gold = d.kills + e.kills, d.looted + e.looted, d.gold + e.gold
      for k, q in pairs(e.items) do
        if num(q) and q > 0 then d.items[k] = (d.items[k] or 0) + q end
      end
      for p, n in pairs(e.places) do
        if type(p) == "string" and num(n) then d.places[p] = (d.places[p] or 0) + n end
      end
      if num(e.seen) and e.seen > 0 then
        d.seen = (d.seen or 0) + e.seen
        if type(d.drops) ~= "table" then d.drops = {} end
        for k, n in pairs(type(e.drops) == "table" and e.drops or {}) do
          if num(n) and n > 0 then d.drops[k] = (d.drops[k] or 0) + n end
        end
      end
    end
  end
  return dst
end

-- A deep copy of the valid entries.
function Mobs.copy(mobs)
  return addInto({}, type(mobs) == "table" and mobs or {})
end

-- The entries of `a` and `b` added up (new table).
function Mobs.merge(a, b)
  local out = Mobs.copy(a)
  return addInto(out, type(b) == "table" and b or {})
end
