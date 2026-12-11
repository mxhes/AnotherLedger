local h = ...
local ns = h.load({ "Util.lua", "Money.lua", "Theme.lua", "Tooltip.lua", "DB.lua", "Sources/Sources.lua", "Sources/TSM.lua",
  "Sources/Auctionator.lua", "Options.lua", "OptionsLook.lua", "Profiles.lua" })
local P, O = ns.Profiles, ns.Options

local function fresh(settings, profile)
  local db = { settings = settings or {} }
  local chardb = { profile = profile }
  P.init(db, chardb)
  return db, chardb
end

h.test("init drops old settings", function()
  local db, chardb = fresh({ alpha = 0.5 })
  h.eq(O.get(db, "alpha"), 1)
  h.eq(db.profilesMigrated, true)
  h.eq(type(db.profiles.Default), "table")
  h.eq(db.settings == db.profiles.Default, true)
  h.eq(P.active(chardb), "Default")
end)

h.test("init keeps profiles on later logins", function()
  local db, chardb = fresh()
  O.set(db, "alpha", 0.4)
  P.beforeLogout(db)
  P.init(db, chardb)
  h.eq(O.get(db, "alpha"), 0.4)
end)

h.test("activate unknown name falls back to Default", function()
  local db, chardb = fresh(nil, "Gone")
  h.eq(P.active(chardb), "Default")
  h.eq(db.settings == db.profiles.Default, true)
  P.activate(db, chardb, "Nope")
  h.eq(P.active(chardb), "Default")
end)

h.test("create, copy, rename, delete", function()
  local db, chardb = fresh()
  O.set(db, "alpha", 0.3)
  h.eq(P.create(db, "Farm"), true)
  h.eq(db.profiles.Farm.alpha, nil) -- from defaults
  h.eq(P.create(db, "Copy", db.settings), true)
  h.eq(db.profiles.Copy.alpha, 0.3)
  db.profiles.Copy.alpha = 0.9
  h.eq(db.settings.alpha, 0.3) -- deep copy
  local ok, err = P.create(db, "farm")
  h.eq(ok, false); h.eq(type(err), "string")
  ok = P.create(db, string.rep("x", 33))
  h.eq(ok, false)
  ok = P.create(db, "   ")
  h.eq(ok, false)
  h.eq(P.create(db, string.rep("x", 32)), true)
  h.eq(P.rename(db, chardb, "Farm", "farm"), true) -- case only
  h.eq(db.profiles.farm ~= nil and db.profiles.Farm == nil, true)
  h.eq(P.rename(db, chardb, "farm", "Copy"), false)
  h.eq(P.rename(db, chardb, "Default", "Main"), false)
  h.eq(P.delete(db, chardb, "Default"), false)
  h.eq(P.delete(db, chardb, "farm"), true)
  h.eq(db.profiles.farm, nil)
end)

h.test("rename the active profile keeps it active", function()
  local db, chardb = fresh()
  P.create(db, "Farm")
  P.activate(db, chardb, "Farm")
  h.eq(P.rename(db, chardb, "Farm", "Gold"), true)
  h.eq(P.active(chardb), "Gold")
  h.eq(db.settings == db.profiles.Gold, true)
end)

h.test("delete active profile switches to Default", function()
  local db, chardb = fresh()
  P.create(db, "Farm")
  P.activate(db, chardb, "Farm")
  O.set(db, "alpha", 0.2)
  h.eq(P.delete(db, chardb, "Farm"), true)
  h.eq(P.active(chardb), "Default")
  h.eq(O.get(db, "alpha"), 1)
end)

h.test("activate applies the profile's options", function()
  local db, chardb = fresh()
  P.create(db, "Night", { colorPreset = "midnight" })
  ns.db = db
  P.activate(db, chardb, "Night")
  h.eq(ns.Theme.colorToHex(ns.Theme.colors.panelTint), ns.Theme.preset("midnight").colors.panelTint)
  P.activate(db, chardb, "Default")
  h.eq(ns.Theme.colorToHex(ns.Theme.colors.panelTint), "17181b") -- Graphite, the default preset
  ns.db = nil
end)

h.test("names order", function()
  local db = fresh()
  P.create(db, "zeta"); P.create(db, "Alpha"); P.create(db, "beta")
  h.eq(P.names(db), { "Default", "Alpha", "beta", "zeta" })
end)

h.test("account options are not in profiles", function()
  local db, chardb = fresh()
  O.set(db, "historyLimit", 5)
  P.create(db, "Farm")
  P.activate(db, chardb, "Farm")
  h.eq(O.get(db, "historyLimit"), 5)
end)

-- Export / import strings ------------------------------------------------------

-- Skin and color preset are always written (the default skin changed, so a
-- string says what it was made with); everything else only when it differs.
h.test("encode only changed values", function()
  local base = "colorPreset=graphite;skin=graphite"
  h.eq(P.encode({}), "LP1:" .. base)
  h.eq(P.encode({ alpha = 0.5, coinIcons = false }), "LP1:alpha=0.5;coinIcons=f;" .. base)
  h.eq(P.encode({ alpha = 1, coinIcons = true }), "LP1:" .. base) -- the defaults
end)

h.test("encode always writes the skin and the color preset", function()
  h.eq(P.encode({ skin = "modern", colorPreset = "polaris" }), "LP1:colorPreset=polaris;skin=modern")
  h.eq(P.encode({ skin = "classic" }), "LP1:colorPreset=graphite;skin=classic")
  h.eq(P.encode({ skin = "graphite", colorPreset = "graphite" }):find("skin=graphite", 1, true) ~= nil, true)
end)

h.test("decode: a string without skin and color preset was made before Graphite and reads as Modern + Polaris", function()
  local back = P.decode("LP1:alpha=0.5")
  h.eq(back, { alpha = 0.5, skin = "modern", colorPreset = "polaris" })
  -- a skin or preset in the string is not touched
  back = P.decode("LP1:alpha=0.5;skin=classic")
  h.eq(back, { alpha = 0.5, skin = "classic", colorPreset = "polaris" })
  back = P.decode("LP1:colorPreset=midnight;alpha=0.5")
  h.eq(back, { alpha = 0.5, skin = "modern", colorPreset = "midnight" })
  back = P.decode("LP1:skin=graphite;colorPreset=graphite")
  h.eq(back, { skin = "graphite", colorPreset = "graphite" })
end)

h.test("a Graphite profile exports with skin=graphite and imports as Graphite; an old string as Modern", function()
  local text = P.encode({ skin = "graphite", colorPreset = "graphite", alpha = 0.5 })
  h.eq(text:find("skin=graphite", 1, true) ~= nil, true)
  local back, taken, skipped = P.decode(text)
  h.eq(back, { skin = "graphite", colorPreset = "graphite", alpha = 0.5 })
  h.eq(taken, 3); h.eq(skipped, 0)
  -- imported and loaded: the old string keeps its look under the new default
  local db = { settings = {}, profilesMigrated = true, profiles = { [P.DEFAULT] = {} } }
  ns.db = db -- Options.get reads a part's default from the active db
  P.create(db, "Old", P.decode("LP1:alpha=0.5"))
  P.activate(db, {}, "Old")
  h.eq(O.get(db, "skin"), "modern"); h.eq(O.get(db, "colorPreset"), "polaris")
  h.eq(O.get(db, "skinTabs"), "pills"); h.eq(O.get(db, "skinLines"), "zebra")
  P.create(db, "New", back)
  P.activate(db, {}, "New")
  h.eq(O.get(db, "skin"), "graphite"); h.eq(O.get(db, "skinTabs"), "underline")
  ns.db = nil
end)

h.test("a saved profile with Modern + Polaris and no skin parts stays Modern after the default became Graphite", function()
  local db = { settings = {}, profilesMigrated = true,
    profiles = { [P.DEFAULT] = { skin = "modern", colorPreset = "polaris", alpha = 0.8 } } }
  ns.db = db
  P.init(db, {})
  h.eq(db.settings.skin, "modern"); h.eq(db.settings.colorPreset, "polaris")
  h.eq(db.settings.skinTabs, nil) -- parts stay missing and follow the skin
  h.eq(O.get(db, "skinTabs"), "pills"); h.eq(O.get(db, "skinLines"), "zebra")
  h.eq(O.get(db, "colorBackground"), ns.Theme.preset("polaris").colors.panelTint)
  -- a profile that never saved a skin (an empty one) gets the new default
  local fresh2 = { settings = {}, profilesMigrated = true, profiles = { [P.DEFAULT] = {} } }
  P.init(fresh2, {})
  h.eq(fresh2.settings.skin, "graphite")
  ns.db = nil
end)

h.test("encode keeps large numbers", function()
  local s = P.encode({ goalGold = 123456789 })
  h.eq(s:find("goalGold=123456789", 1, true) ~= nil, true)
end)

h.test("encode compares colors with the profile's preset", function()
  h.eq(P.encode({ colorPreset = "midnight", colorBackground = ns.Theme.preset("midnight").colors.panelTint }),
    "LP1:colorPreset=midnight;skin=graphite")
  h.eq(P.encode({ colorPreset = "midnight", colorBackground = "261a0f" }),
    "LP1:colorBackground=261a0f;colorPreset=midnight;skin=graphite")
end)

h.test("encode turns an own color preset into its base and its colors", function()
  ns.db = { settings = {}, colorPresets = {
    { name = "Mine", base = "midnight", colors = { colorText = "123456" } },
  } }
  local line = P.encode({ colorPreset = "user:Mine", colorBorder = "abcdef" })
  h.eq(line, "LP1:colorBorder=abcdef;colorPreset=midnight;colorText=123456;skin=graphite")
  ns.db = nil
end)

h.test("the Surface color is portable like the other colors", function()
  local line = P.encode({ colorPreset = "midnight", colorSurface = "123456" })
  h.eq(line, "LP1:colorPreset=midnight;colorSurface=123456;skin=graphite")
  local back = P.decode(line)
  h.eq(back.colorSurface, "123456")
  -- the preset's own value is not written
  h.eq(P.encode({ colorPreset = "midnight", colorSurface = ns.Theme.preset("midnight").colors.surface }),
    "LP1:colorPreset=midnight;skin=graphite")
end)

h.test("an own color preset saved without a Surface falls back to its base preset's", function()
  ns.db = { settings = {}, colorPresets = {
    { name = "Old", base = "midnight", colors = { colorText = "123456" } },
  } }
  h.eq(O.presetColor("user:Old", "colorSurface"), ns.Theme.preset("midnight").colors.surface)
  h.eq(O.presetColor("midnight", "colorSurface"), "102c4a")
  h.eq(O.presetColor("graphite", "colorSurface"), "202227")
  ns.db = nil
end)

h.test("round trip", function()
  local s = { colorPreset = "midnight", colorText = "ff0000", tsmSource = "max(DBMarket;x=1%)",
    alpha = 0.35, goalGold = 987654321, coinIcons = false, fontOutline = "THICKOUTLINE" }
  local text = P.encode(s)
  h.eq(text:find("max(DBMarket;", 1, true), nil) -- ; escaped
  local back, taken, skipped = P.decode(text)
  h.eq(skipped, 0)
  h.eq(taken, 8) -- and the skin, which is always in the string
  for k, v in pairs(s) do h.eq(back[k], v, k) end
end)

h.test("decode skips unknown and invalid", function()
  local back, taken, skipped = P.decode("  LP1:alpha=0.5;nope=1;alpha2=x;windowScale=9  ")
  h.eq(back, { alpha = 0.5, skin = "modern", colorPreset = "polaris" })
  h.eq(taken, 1)
  h.eq(skipped, 3)
  back, taken, skipped = P.decode("LP1:coinIcons=yes;alpha=abc;colorText=zz")
  h.eq(back, nil)
end)

h.test("decode reads the old raw gold checkboxes of an older export as the dropdown", function()
  local back, taken = P.decode("LP1:alpha=0.5;includeGold=f")
  h.eq(back, { alpha = 0.5, rawGold = "apart", skin = "modern", colorPreset = "polaris" })
  h.eq(taken, 2)
  back = P.decode("LP1:showFooterGold=f")
  h.eq(back, { rawGold = "total", skin = "modern", colorPreset = "polaris" })
end)

h.test("a saved profile with the old raw gold checkboxes is migrated at login", function()
  local db = { settings = {}, profilesMigrated = true,
    profiles = { [P.DEFAULT] = { includeGold = false, showFooterGold = false } } }
  P.init(db, {})
  h.eq(db.settings.rawGold, "off")
  h.eq(db.settings.includeGold, nil)
  h.eq(O.get(db, "rawGold"), "off")
end)

h.test("decode rejects garbage", function()
  for _, bad in ipairs({ "", "hello", "LP2:alpha=1", "LP1:nope=1", "LP1:", 5 }) do
    local back, err = P.decode(bad)
    h.eq(back, nil, tostring(bad))
    h.eq(type(err), "string", tostring(bad))
  end
end)

h.test("decode ignores account options", function()
  local back, taken, skipped = P.decode("LP1:historyLimit=5;alpha=0.5")
  h.eq(back, { alpha = 0.5, skin = "modern", colorPreset = "polaris" })
  h.eq(taken, 1); h.eq(skipped, 1)
  h.eq(P.encode({ historyLimit = 5 }), "LP1:colorPreset=graphite;skin=graphite")
end)

-- Profiles section of the options -------------------------------------------

h.test("profiles section", function()
  local sections = O.sections()
  local last = sections[#sections]
  h.eq(last.id, "profiles")
  local keys = {}
  for _, spec in ipairs(last.specs) do
    keys[#keys + 1] = spec.key
    h.eq(#spec.label <= 24, true, spec.key)
    h.eq(type(spec.tooltip), "string", spec.key)
  end
  h.eq(table.concat(keys, ","), "profile,profileNew,profileCopy,profileExport,profileImport,profileRename,profileReset,profileDelete")
  -- Active profile / Create / Share / Manage; Reset and Delete are red buttons, Reset apart
  local ids = {}
  for _, g in ipairs(last.groups) do ids[#ids + 1] = g.id .. ":" .. #g.specs end
  h.eq(table.concat(ids, ","), "active:1,create:2,share:2,manage:3")
  h.eq(O.spec("profileReset").warn and O.spec("profileDelete").warn, true)
  h.eq(O.spec("profileReset").apart, true)
  h.eq(O.spec("profileRename").warn, nil)
end)

h.test("the profile dropdown reads and switches the character's profile", function()
  local db, chardb = fresh()
  ns.db, ns.chardb = db, chardb
  P.create(db, "Farm")
  h.eq(O.get(db, "profile"), "Default")
  local values = {}
  for _, c in ipairs(O.choices(O.spec("profile"))) do values[#values + 1] = c.value end
  h.eq(values, { "Default", "Farm" })
  O.set(db, "profile", "Farm")
  h.eq(P.active(chardb), "Farm")
  h.eq(db.settings == db.profiles.Farm, true)
  h.eq(db.settings.profile, nil) -- not stored in a profile
  O.applyAll(db) -- skips it
  h.eq(P.active(chardb), "Farm")
  h.eq(P.encode({ profile = "Farm" }), "LP1:colorPreset=graphite;skin=graphite")
  ns.db, ns.chardb = nil, nil
end)

h.test("rename keeps other characters on the renamed profile", function()
  local db, a = fresh()
  local b = { profile = "Farm" }
  P.create(db, "Farm")
  P.activate(db, a, "Farm")
  h.eq(P.rename(db, a, "Farm", "Gold"), true)
  P.beforeLogout(db)
  P.init(db, b) -- character B logs in later
  h.eq(P.active(b), "Gold")
  h.eq(db.settings == db.profiles.Gold, true)
  -- renamed twice, and a new profile under the old name wins over the map
  h.eq(P.rename(db, b, "Gold", "Silver"), true)
  local c = { profile = "Farm" }
  P.init(db, c)
  h.eq(P.active(c), "Silver")
  P.create(db, "Farm")
  local d = { profile = "Farm" }
  P.init(db, d)
  h.eq(P.active(d), "Farm")
end)

h.test("users: who uses a profile follows rename and delete", function()
  local db, chardb = fresh()
  P.create(db, "Farm")
  P.noteUser(db, "Wren-Realm", "Farm")
  P.noteUser(db, "Ada-Realm", "Farm")
  P.noteUser(db, "Bob-Realm", "Default")
  h.eq(P.users(db, "Farm"), { "Ada-Realm", "Wren-Realm" })
  P.rename(db, chardb, "Farm", "Gold")
  h.eq(P.users(db, "Farm"), {})
  h.eq(P.users(db, "Gold"), { "Ada-Realm", "Wren-Realm" })
  P.delete(db, chardb, "Gold")
  h.eq(P.users(db, "Default"), { "Ada-Realm", "Bob-Realm", "Wren-Realm" })
  P.noteUser(db, nil, "Default") -- unknown character: nothing noted
  h.eq(#P.users(db, "Default"), 3)
end)

h.test("the profile tooltip lists its characters", function()
  local db, chardb = fresh()
  ns.db, ns.chardb = db, chardb
  P.noteUser(db, "Wren-Realm", "Default")
  local text = ns.Tooltip.text(O.tooltip(O.spec("profile")))
  h.eq(text:find("Used by: Wren-Realm", 1, true) ~= nil, true)
  ns.db, ns.chardb = nil, nil
end)

h.test("reset sets the active profile's options back to the defaults", function()
  local db, chardb = fresh()
  P.create(db, "Farm", { alpha = 0.5 })
  P.activate(db, chardb, "Farm")
  h.eq(O.get(db, "alpha"), 0.5)
  h.eq(P.reset(db), true)
  h.eq(O.get(db, "alpha"), 1)
  h.eq(type(db.profiles.Farm), "table")
  h.eq(P.active(chardb), "Farm")
  h.eq(db.settings == db.profiles.Farm, true)
end)

h.test("validName counts characters, not bytes; numbers export exactly", function()
  local name = string.rep("\195\164", 32) -- 32 times "ä" (64 bytes)
  h.eq(P.validName({ profiles = {} }, name), name)
  h.eq(select(2, P.validName({ profiles = {} }, name .. "a")) ~= nil, true)
  local line = P.encode({ goalGold = 3000000000 })
  h.eq(line:find("3000000000", 1, true) ~= nil, true)
end)

h.test("a saved profile on the removed AnotherLedger preset loads as Graphite, every profile at login", function()
  local db = { settings = {}, profilesMigrated = true, profiles = {
    [P.DEFAULT] = { skin = "classic", colorPreset = "anotherledger", colorText = "ffffff",
      colorBackground = "261a0f", colorTitles = "00ff00" },
    Other = { colorPreset = "anotherledger", colorSurface = "362416" } },
    colorPresets = { { name = "Mine", base = "anotherledger", colors = { colorText = "123456" } } } }
  ns.db = db
  P.init(db, {})
  h.eq(db.settings.colorPreset, "graphite")
  h.eq(db.settings.colorText, nil) -- the old preset's color follows the preset
  h.eq(db.settings.colorBackground, nil)
  h.eq(O.get(db, "colorBackground"), "17181b")
  h.eq(O.get(db, "colorText"), "ececec")
  -- a color edited on top is kept (and the preset shows it as edited)
  h.eq(db.settings.colorTitles, "00ff00")
  h.eq(O.presetEdited(db.settings), true)
  -- the profile that is not in use was migrated too
  h.eq(db.profiles.Other, { colorPreset = "graphite" })
  -- an own preset on it stands on Graphite
  h.eq(db.colorPresets[1].base, "graphite")
  h.eq(O.basePreset("user:Mine"), "graphite")
  ns.db = nil
end)

h.test("decode: a string made on the AnotherLedger preset reads as Graphite", function()
  local back, taken = P.decode("LP1:alpha=0.5;colorPreset=anotherledger;skin=classic")
  h.eq(back, { alpha = 0.5, colorPreset = "graphite", skin = "classic" })
  h.eq(taken, 3)
  -- its own colors (as written by hand) go, an edited one stays
  back = P.decode("LP1:colorPreset=anotherledger;colorText=ffffff;colorVendor=ff0000")
  h.eq(back, { colorPreset = "graphite", colorVendor = "ff0000", skin = "modern" })
  -- no color preset at all is still the old default, Polaris
  h.eq(P.decode("LP1:alpha=0.5").colorPreset, "polaris")
end)
