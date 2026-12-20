local ADDON, ns = ...

ns.UI = ns.UI or {}

-- Building blocks shared by the UI files: themed buttons and texts, flat
-- colored lines, the window backdrop, tooltips and a small context menu.
-- Client-only; every WoW global is touched inside functions only.
local Widgets = {}
ns.UI.Widgets = Widgets

local MENU_FRAME = "AnotherLedgerMenu" -- global name of the legacy dropdown frame

-- ---------------------------------------------------------------------------
-- Colors

-- Every region colored from a theme color is remembered with that color
-- table (weak keys), so a color option can recolor it live: Theme.setColor
-- changes the table in place, Widgets.recolor applies it again.
--   text     -> { "text", color }
--   line     -> { "line", color, alpha }
--   button   -> { "button" }        (repainted in its current state)
--   input    -> { "input" }
--   backdrop -> { "backdrop", opaque }
local tracked = setmetatable({}, { __mode = "k" })
Widgets.tracked = tracked

-- Sets the text color of a FontString from a theme color {r, g, b[, a]}.
-- Rows call this on every redraw: an entry of the same kind is reused.
function Widgets.setTextColor(fontString, color)
  fontString:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  local t = tracked[fontString]
  if t and t[1] == "text" then t[2] = color else tracked[fontString] = { "text", color } end
end

-- A color not from the theme (item quality): set, and no longer recolored.
function Widgets.setTextRGB(fontString, r, g, b, a)
  fontString:SetTextColor(r, g, b, a or 1)
  tracked[fontString] = nil
end

local function tint(tex, color, alpha)
  tex:SetVertexColor(color[1], color[2], color[3], alpha or color[4] or 1)
end

-- ---------------------------------------------------------------------------
-- The game's art (Blizzard skin, Theme.blizzard)

-- Whether the client knows the atlas `name` (C_Texture.GetAtlasInfo); false
-- without the API (tests), so the addon's own drawing is used.
function Widgets.hasAtlas(name)
  local CT = _G.C_Texture
  if type(name) ~= "string" or type(CT) ~= "table" or type(CT.GetAtlasInfo) ~= "function" then return false end
  return CT.GetAtlasInfo(name) ~= nil
end

-- Width / height of atlas `name`, or nil.
local function atlasRatio(name)
  local info = _G.C_Texture.GetAtlasInfo(name)
  if type(info) ~= "table" or not info.width or not info.height or info.height == 0 then return nil end
  return info.width / info.height
end

local function blizzardButtons() return ns.Theme.style.buttons == "blizzard" end

-- The InputBoxTemplate edge (one file cut in three) on `e`, made once; shown
-- while the buttons are Blizzard.
local function inputParts(e)
  if type(e.blizInput) == "table" then return e.blizInput end
  local B, T = ns.Theme.blizzard, ns.Theme
  local parts = {}
  for _, side in ipairs({ "left", "middle", "right" }) do
    local t = e:CreateTexture(nil, "BACKGROUND", nil, 4)
    t:SetTexture(B.inputBorder)
    t:SetTexCoord(unpack(B.inputCoords[side]))
    parts[side] = t
  end
  local edge = T.sizes and B.inputEdge or 8
  parts.left:SetPoint("TOPLEFT", e, "TOPLEFT", 0, 0)
  parts.left:SetPoint("BOTTOMLEFT", e, "BOTTOMLEFT", 0, 0)
  parts.left:SetWidth(edge)
  parts.right:SetPoint("TOPRIGHT", e, "TOPRIGHT", 0, 0)
  parts.right:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", 0, 0)
  parts.right:SetWidth(edge)
  parts.middle:SetPoint("TOPLEFT", parts.left, "TOPRIGHT", 0, 0)
  parts.middle:SetPoint("BOTTOMRIGHT", parts.right, "BOTTOMLEFT", 0, 0)
  e.blizInput = parts
  return parts
end

local function showParts(parts, shown)
  if type(parts) ~= "table" then return end
  for _, region in pairs(parts) do region:SetShown(shown) end
end

local function inputColors(e)
  local T = ns.Theme
  local fill, edge = T.colors.inputFill, T.colors.buttonEdge
  local bliz = blizzardButtons()
  if bliz then showParts(inputParts(e), true) else showParts(e.blizInput, false) end
  if e.SetBackdropColor then
    e:SetBackdropColor(fill[1], fill[2], fill[3], fill[4] or 1)
    -- Blizzard: the game's edge replaces the addon's thin one.
    e:SetBackdropBorderColor(edge[1], edge[2], edge[3], bliz and 0 or (edge[4] or 1))
  end
  -- The search box: the magnifier shows with the Blizzard buttons, the text
  -- and its hint move right of it.
  if e.blizMagnifier then
    e.blizMagnifier:SetShown(bliz)
    local left = bliz and 18 or 4
    if e.SetTextInsets then e:SetTextInsets(left, 4, 0, 0) end
    if type(e.hint) == "table" then
      e.hint:ClearAllPoints()
      e.hint:SetPoint("LEFT", e, "LEFT", left, 0)
    end
  end
end

local function backdropColors(frame, opaque)
  local T = ns.Theme
  local bg, border = T.scaleColor(T.colors.panelTint, T.backgroundLift(T.style.border)), T.colors.panelBorder
  bg[4] = T.colors.panelTint[4]
  frame:SetBackdropColor(bg[1], bg[2], bg[3], opaque and 1 or bg[4])
  frame:SetBackdropBorderColor(border[1], border[2], border[3], opaque and 1 or border[4])
  Widgets.paintEdges(frame, { border[1], border[2], border[3], opaque and 1 or border[4] })
end

local paint -- defined with the buttons below

-- Applies the theme colors again to every remembered region. `changed` (a set
-- of color tables) limits texts and lines to those colors, so a text another
-- part colored differently keeps its color; buttons, inputs and backdrops are
-- always repainted. Window.applyLook (opacity / brightness) runs after this.
function Widgets.recolor(changed)
  for region, t in pairs(tracked) do
    local kind = t[1]
    if kind == "text" then
      local c = t[2]
      if not changed or changed[c] then region:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
    elseif kind == "line" then
      if not changed or changed[t[2]] then tint(region, t[2], t[3]) end
    elseif kind == "button" then
      paint(region, region.look or "normal")
    elseif kind == "input" then
      inputColors(region)
    elseif kind == "backdrop" then
      backdropColors(region, t[2])
    elseif kind == "rule" then
      Widgets.restyleRule(region)
    end
  end
end

-- ---------------------------------------------------------------------------
-- Regions

-- Single-line FontString in a theme font and color.
function Widgets.text(parent, font, color, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  Widgets.setTextColor(fs, color)
  return fs
end

-- Flat texture tinted with a theme color (lines, separators, dividers).
-- `alpha` overrides the color's own alpha.
function Widgets.line(parent, color, layer, alpha)
  local tex = parent:CreateTexture(nil, layer or "ARTWORK")
  tex:SetTexture(ns.Theme.textures.rowHighlight)
  tint(tex, color, alpha)
  tracked[tex] = { "line", color, alpha }
  return tex
end

-- Gives a line of Widgets.line (or a styled Widgets.rule) another theme color
-- (still recolored live).
function Widgets.setLineColor(tex, color, alpha)
  if tracked[tex] and tracked[tex][1] == "rule" then
    tracked[tex] = { "rule", color, alpha }
    Widgets.restyleRule(tex)
    return
  end
  tint(tex, color, alpha)
  local t = tracked[tex]
  if t and t[1] == "line" then
    t[2], t[3] = color, alpha
  else
    tracked[tex] = { "line", color, alpha }
  end
end

-- ---------------------------------------------------------------------------
-- Whole screen pixels. One UI unit is 1.17 or 1.4 screen pixels at most UI
-- scales, and frames start anywhere inside a pixel, so a thin line comes out
-- 0, 1 or 2 px thick depending on where it lands. A region whose size AND
-- position are whole pixels draws every edge exactly. Uses
-- PixelUtil.GetPixelToUIUnitFactor and Region:GetLeft / GetTop right after
-- SetPoint (both fine in the client); without them the plain UI units are used.

local function effectiveScale(region)
  local s = region.GetEffectiveScale and region:GetEffectiveScale()
  return type(s) == "number" and s > 0 and s or nil
end

-- One screen pixel in `region`'s units, or nil when unknown.
function Widgets.pixelSize(region)
  local P = _G.PixelUtil
  local scale = effectiveScale(region)
  if not (scale and type(P) == "table" and type(P.GetPixelToUIUnitFactor) == "function") then return nil end
  local factor = P.GetPixelToUIUnitFactor()
  if type(factor) ~= "number" or factor <= 0 then return nil end
  return factor / scale
end

-- Pure. How far `v` lies past the nearest whole pixel of size `p`.
function Widgets.pixelError(v, p)
  return v - math.floor(v / p + 0.5) * p
end

-- `units` UI units of `region` rounded to whole screen pixels, at least one.
function Widgets.pixels(region, units)
  units = units or 1
  local p = Widgets.pixelSize(region)
  if not p then return units end
  return math.max(1, math.floor(units / p + 0.5)) * p
end

-- SetPoint, then moved by less than a pixel so the region's left and top edge
-- sit on whole screen pixels (with a whole pixel size, so do the others). Run
-- it again whenever the window moved.
function Widgets.snapPoint(region, point, rel, relPoint, x, y)
  region:ClearAllPoints()
  region:SetPoint(point, rel, relPoint, x, y)
  local p = Widgets.pixelSize(region)
  if not p then return end
  local left, top = region:GetLeft(), region:GetTop()
  if type(left) ~= "number" or type(top) ~= "number" then return end
  region:ClearAllPoints()
  region:SetPoint(point, rel, relPoint, x - Widgets.pixelError(left, p), y - Widgets.pixelError(top, p))
end

-- ---------------------------------------------------------------------------
-- Rounded boxes. The addon has no 9-slice API to lean on (SetTextureSliceMargins
-- is newer than some clients), so a box is nine plain textures of one small
-- rounded-square file (Theme.textures.roundFill<R> / roundLine<R>, drawn by
-- tools/render_skins.py): four corners of R x R screen pixels, four edge
-- strips and the middle stretched between them, tinted with SetVertexColor.
-- The pieces are regions of the parent, so the parent's texts stay above.

Widgets.ROUND_TEX = 16                 -- side of the texture files (texels)
Widgets.ROUND_FILL_RADII = { 3, 4, 6 } -- radii that have a Round<R> file
Widgets.ROUND_LINE_RADII = { 4, 6 }    -- radii that have a RoundLine<R> file

local PIECES = { "tl", "t", "tr", "l", "c", "r", "bl", "b", "br" }

-- Pure. The entry of `radii` closest to `radius` (the smaller on a tie).
function Widgets.roundRadius(radius, radii)
  local best = radii[1]
  for _, r in ipairs(radii) do
    if math.abs(r - radius) < math.abs(best - radius) then best = r end
  end
  return best
end

-- Pure. Texture coordinates { left, right, top, bottom } of the nine pieces
-- ("tl" "t" "tr" "l" "c" "r" "bl" "b" "br") of a file whose corners are
-- `texRadius` texels: the corners are the outer texRadius texels, the edges
-- and the middle the flat texels between them.
function Widgets.roundCoords(texRadius)
  local t = texRadius / Widgets.ROUND_TEX
  local u = 1 - t
  return {
    tl = { 0, t, 0, t }, t = { t, u, 0, t }, tr = { u, 1, 0, t },
    l = { 0, t, t, u }, c = { t, u, t, u }, r = { u, 1, t, u },
    bl = { 0, t, u, 1 }, b = { t, u, u, 1 }, br = { u, 1, u, 1 },
  }
end

-- Pure. The corner of a box of width x height UI units whose pixels are `p`
-- units: { px = whole screen pixels, size = px * p }. `radius` pixels, at
-- most half of the shorter side (a corner never overlaps the opposite one);
-- an unknown size (nil, 0) keeps the radius.
function Widgets.roundGeometry(width, height, radius, p)
  p = (type(p) == "number" and p > 0) and p or 1
  local px = math.max(0, math.floor(radius + 0.5))
  if type(width) == "number" and width > 0 and type(height) == "number" and height > 0 then
    px = math.min(px, math.floor(math.min(width, height) / p / 2 + 1e-6))
  end
  return { px = px, size = px * p }
end

local RoundedBox = {}
RoundedBox.__index = RoundedBox

-- Nine (or, for the outline, eight) textures of `path` on `parent`.
local function roundPieces(parent, layer, sub, path, texRadius, middle)
  local coords = Widgets.roundCoords(texRadius)
  local pieces = {}
  for _, name in ipairs(PIECES) do
    if name ~= "c" or middle then
      local tex = parent:CreateTexture(nil, layer)
      if tex.SetDrawLayer then tex:SetDrawLayer(layer, sub) end
      tex:SetTexture(path)
      local c = coords[name]
      tex:SetTexCoord(c[1], c[2], c[3], c[4])
      pieces[name] = tex
    end
  end
  return pieces
end

-- Anchors the pieces: corners `size` units square in the parent's corners, the
-- strips between them, the middle (if any) in the rest.
local function placePieces(parent, pieces, size)
  local function put(name, p1, rel, x1, y1, p2, x2, y2, w, h)
    local tex = pieces[name]
    if not tex then return end
    tex:ClearAllPoints()
    tex:SetPoint(p1, parent, rel, x1, y1)
    if p2 then tex:SetPoint(p2, parent, p2, x2, y2) end
    if w then tex:SetWidth(w) end
    if h then tex:SetHeight(h) end
  end
  local c = size
  put("tl", "TOPLEFT", "TOPLEFT", 0, 0, nil, nil, nil, c, c)
  put("tr", "TOPRIGHT", "TOPRIGHT", 0, 0, nil, nil, nil, c, c)
  put("bl", "BOTTOMLEFT", "BOTTOMLEFT", 0, 0, nil, nil, nil, c, c)
  put("br", "BOTTOMRIGHT", "BOTTOMRIGHT", 0, 0, nil, nil, nil, c, c)
  put("t", "TOPLEFT", "TOPLEFT", c, 0, "TOPRIGHT", -c, 0, nil, c)
  put("b", "BOTTOMLEFT", "BOTTOMLEFT", c, 0, "BOTTOMRIGHT", -c, 0, nil, c)
  put("l", "TOPLEFT", "TOPLEFT", 0, -c, "BOTTOMLEFT", 0, c, c, nil)
  put("r", "TOPRIGHT", "TOPRIGHT", 0, -c, "BOTTOMRIGHT", 0, c, c, nil)
  put("c", "TOPLEFT", "TOPLEFT", c, -c, "BOTTOMRIGHT", -c, c)
end

-- A rounded box filling `parent`: radius `radius` screen pixels (nearest of
-- the available textures; clamped to half the box's height / width), the
-- fill on `layer` and, with `edgeLayer`, a 1 px outline on that layer above
-- it. `radius` may also be a kind of Theme.surfaceRadius ("chip", "pill",
-- "card"): the box then follows the border (square with Bevel, Thin and
-- Blizzard: a plain fill and four 1 px lines) and takes a new shape on every
-- skin change (Widgets.reshape). Returns the box:
--   :SetColor(color, alpha, fixed)   fill color (a theme color table, recolored
--                                    live; `fixed` = a computed color: not)
--   :SetEdgeColor(color, alpha)      outline color (needs edgeLayer)
--   :SetShown(v) / :Show() / :Hide() / :IsShown()   fill and outline together
--   :Layout(w, h)                    sizes the corners again (w, h = the
--                                    parent's size, or read from the parent);
--                                    runs on its own when the parent resizes
--   :SetRadius(px)                   another corner radius (0 = square)
-- .fill and .edge are the piece tables ("tl" ... "br"; the outline has no
-- "c"). Whole-pixel corners stay crisp when the parent sits on whole pixels
-- (Widgets.snapPoint).
local shaped = setmetatable({}, { __mode = "k" }) -- boxes of a kind: [box] = true

function Widgets.roundedBox(parent, layer, radius, edgeLayer)
  local T = ns.Theme
  local kind = type(radius) == "string" and radius or nil
  -- The textures are those of the kind's own radius; a square border only
  -- hides the corners.
  local nominal = kind and T.radiusOf(kind) or radius
  local fillR = Widgets.roundRadius(nominal, Widgets.ROUND_FILL_RADII)
  local box = setmetatable({ parent = parent, radius = kind and T.surfaceRadius(kind) or radius, kind = kind,
    shown = true, key = false, square = false }, RoundedBox)
  box.fill = roundPieces(parent, layer, 0, T.textures["roundFill" .. fillR], fillR, true)
  box.edge, box.lines = false, false
  if edgeLayer then
    local lineR = Widgets.roundRadius(nominal, Widgets.ROUND_LINE_RADII)
    box.edge = roundPieces(parent, edgeLayer, 1, T.textures["roundLine" .. lineR], lineR, false)
    -- The square outline: four 1 px lines, shown instead of the round pieces.
    box.lines = {}
    for _, name in ipairs({ "t", "b", "l", "r" }) do
      local tex = parent:CreateTexture(nil, edgeLayer)
      if tex.SetDrawLayer then tex:SetDrawLayer(edgeLayer, 1) end
      tex:SetTexture(T.textures.rowHighlight)
      box.lines[name] = tex
    end
  end
  if kind then shaped[box] = true end
  box:Layout()
  if type(parent.HookScript) == "function" then
    parent:HookScript("OnSizeChanged", function(_, w, h) box:Layout(w, h) end)
  end
  return box
end

-- Shows the pieces that belong to the shape (round: the nine and eight
-- pieces; square: the middle and the four lines), all hidden while the box is.
function RoundedBox:ApplyShown()
  local on, square = self.shown, self.square
  for name, tex in pairs(self.fill) do tex:SetShown(on and (not square or name == "c")) end
  if self.edge then
    for _, tex in pairs(self.edge) do tex:SetShown(on and not square) end
  end
  if self.lines then
    for _, tex in pairs(self.lines) do tex:SetShown(on and square) end
  end
end

-- The four lines of a square outline, `px` units thick.
local function placeLines(parent, lines, px)
  local function put(name, p1, x1, y1, p2, x2, y2, w, h)
    local tex = lines[name]
    tex:ClearAllPoints()
    tex:SetPoint(p1, parent, p1, x1, y1)
    tex:SetPoint(p2, parent, p2, x2, y2)
    if w then tex:SetWidth(w) end
    if h then tex:SetHeight(h) end
  end
  put("t", "TOPLEFT", 0, 0, "TOPRIGHT", 0, 0, nil, px)
  put("b", "BOTTOMLEFT", 0, 0, "BOTTOMRIGHT", 0, 0, nil, px)
  put("l", "TOPLEFT", 0, -px, "BOTTOMLEFT", 0, px, px, nil)
  put("r", "TOPRIGHT", 0, -px, "BOTTOMRIGHT", 0, px, px, nil)
end

function RoundedBox:Layout(w, h)
  local parent = self.parent
  if w == nil and parent.GetWidth then w, h = parent:GetWidth(), parent:GetHeight() end
  local p = Widgets.pixelSize(parent)
  local square = self.radius <= 0
  local g = Widgets.roundGeometry(w, h, self.radius, p)
  local key = g.px .. ":" .. g.size .. (square and ":square" or "")
  if key == self.key then return end
  self.key = key
  self.square = square
  placePieces(parent, self.fill, g.size)
  if self.edge then placePieces(parent, self.edge, g.size) end
  if square and self.lines then placeLines(parent, self.lines, Widgets.pixels(parent, 1)) end
  self:ApplyShown()
end

-- Another corner radius in screen pixels (0: square).
function RoundedBox:SetRadius(radius)
  radius = math.max(0, tonumber(radius) or 0)
  if radius == self.radius then return end
  self.radius, self.key = radius, false
  self:Layout()
end

-- The boxes made for a kind take the shape of the current border
-- (Theme.surfaceRadius); runs on every skin change.
function Widgets.reshape()
  for box in pairs(shaped) do box:SetRadius(ns.Theme.surfaceRadius(box.kind)) end
end

local function paintPieces(pieces, color, alpha, fixed)
  for _, tex in pairs(pieces) do
    tint(tex, color, alpha)
    tracked[tex] = (not fixed) and { "line", color, alpha } or nil
  end
end

function RoundedBox:SetColor(color, alpha, fixed)
  paintPieces(self.fill, color, alpha, fixed)
end

function RoundedBox:SetEdgeColor(color, alpha, fixed)
  if self.edge then paintPieces(self.edge, color, alpha, fixed) end
  if self.lines then paintPieces(self.lines, color, alpha, fixed) end
end

function RoundedBox:SetShown(shown)
  self.shown = shown and true or false
  self:ApplyShown()
end

function RoundedBox:Show() self:SetShown(true) end
function RoundedBox:Hide() self:SetShown(false) end
function RoundedBox:IsShown() return self.shown end

-- ---------------------------------------------------------------------------
-- Two-tone buttons: one style for every button of the addon. An outer
-- dark line, a fill that is light in its top third, dark in its bottom third
-- and fades between them, and the edge color as a thin line just inside.
-- Gold edge on hover, the halves swapped while pressed, dimmed text when
-- disabled; a warning button such as Reset keeps a red edge and text. All
-- colors come from the preset's button fill and edge.

Widgets.BUTTON_TOP = 1.8      -- top third: the fill this much lighter
Widgets.BUTTON_BOTTOM = 0.75  -- bottom third: this much darker
Widgets.BUTTON_OUTLINE = 0.3  -- the outer line
Widgets.BUTTON_HOVER = 1.25   -- hover lightens both halves by this

-- Pure. Colors of a button in `state` ("normal" / "hover" / "pressed" /
-- "disabled"): fill (the preset color), top / bottom of the fill, outline,
-- edge (the inner line) and text.
function Widgets.buttonColors(state, warn)
  local T = ns.Theme
  local c = T.colors
  local lit, disabled = state == "hover" or state == "pressed", state == "disabled"
  local edge
  if warn then
    edge = lit and c.buttonWarnEdgeHover or c.buttonWarnEdge
  else
    edge = lit and c.buttonEdgeHover or c.buttonEdge
  end
  local text = disabled and c.buttonTextDisabled or (warn and c.buttonWarnText or c.buttonText)
  -- A light button background keeps its label (and arrow) readable.
  text = ns.Theme.readableOn(text, c.buttonFill, disabled)
  local top = T.scaleColor(c.buttonFill, Widgets.BUTTON_TOP)
  local bottom = T.scaleColor(c.buttonFill, Widgets.BUTTON_BOTTOM)
  if state == "hover" then
    top, bottom = T.scaleColor(top, Widgets.BUTTON_HOVER), T.scaleColor(bottom, Widgets.BUTTON_HOVER)
  elseif state == "pressed" then
    top, bottom = bottom, top
  end
  -- Raised style: a light top / left and a dark bottom / right edge line.
  local k = T.skinScales
  local light, dark = T.scaleColor(c.buttonFill, k.raisedLight), T.scaleColor(c.buttonFill, k.raisedDark)
  if state == "hover" then
    light, dark = T.scaleColor(light, Widgets.BUTTON_HOVER), T.scaleColor(dark, Widgets.BUTTON_HOVER)
  elseif state == "pressed" then
    light, dark = dark, light
  end
  return {
    fill = c.buttonFill, top = top, bottom = bottom,
    outline = T.scaleColor(c.buttonFill, Widgets.BUTTON_OUTLINE), edge = edge, text = text,
    light = light, dark = dark,
  }
end

-- The shared backdrop of buttons and input boxes.
local function buttonBackdrop(frame)
  if not frame.SetBackdrop then return end
  local T = ns.Theme
  local inset = T.sizes.buttonInset
  frame:SetBackdrop({
    bgFile = T.textures.parchment,
    edgeFile = T.textures.buttonEdge,
    edgeSize = T.sizes.buttonEdge,
    insets = { left = inset, right = inset, top = inset, bottom = inset },
  })
end

-- A vertical fade from `bottom` (low) to `top` (high) on a texture:
-- SetGradient with CreateColor on retail, SetGradientAlpha on older clients,
-- else a flat color halfway.
local function setFade(tex, bottom, top)
  if tex.SetGradient and type(CreateColor) == "function" then
    tex:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottom[4] or 1),
      CreateColor(top[1], top[2], top[3], top[4] or 1))
  elseif tex.SetGradientAlpha then
    tex:SetGradientAlpha("VERTICAL", bottom[1], bottom[2], bottom[3], bottom[4] or 1,
      top[1], top[2], top[3], top[4] or 1)
  else
    tex:SetVertexColor((top[1] + bottom[1]) / 2, (top[2] + bottom[2]) / 2, (top[3] + bottom[3]) / 2, top[4] or 1)
  end
end

-- The fill of a button `height` units tall: three bands inside the outer
-- line (top third light, middle fading, bottom third dark) and the inner
-- line, a backdrop edge on a child frame just inside the outer one.
local function buttonFill(b, height)
  local T = ns.Theme
  local inset = T.sizes.buttonInset
  local band = math.max(1, (height - 2 * inset) / 3)
  local function tex()
    local t = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    t:SetTexture(T.textures.parchment)
    return t
  end
  local top, mid, bottom = tex(), tex(), tex()
  top:SetPoint("TOPLEFT", b, "TOPLEFT", inset, -inset)
  top:SetPoint("TOPRIGHT", b, "TOPRIGHT", -inset, -inset)
  top:SetHeight(band)
  bottom:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", inset, inset)
  bottom:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
  bottom:SetHeight(band)
  mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
  mid:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0)
  local inner = CreateFrame("Frame", nil, b, "BackdropTemplate")
  inner:SetPoint("TOPLEFT", b, "TOPLEFT", inset, -inset)
  inner:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
  if inner.SetBackdrop then
    inner:SetBackdrop({ edgeFile = T.textures.buttonEdge, edgeSize = T.sizes.buttonEdge })
  end
  b.fill = { top = top, mid = mid, bottom = bottom, inner = inner }
  b.raise = false -- Raised style edge lines (raiseLines), made when first needed
end

-- The four 1 px edge lines of a Raised button, just inside its outer edge
-- (made the first time a button is drawn Raised).
local function raiseLines(b)
  if type(b.raise) == "table" then return b.raise end
  local T = ns.Theme
  local inset = T.sizes.buttonInset
  local px = Widgets.pixels(b, 1)
  local function tex() local t = b:CreateTexture(nil, "BACKGROUND", nil, 2); t:SetTexture(T.textures.buttonEdge); return t end
  local r = { top = tex(), left = tex(), bottom = tex(), right = tex() }
  r.top:SetPoint("TOPLEFT", b, "TOPLEFT", inset, -inset)
  r.top:SetPoint("TOPRIGHT", b, "TOPRIGHT", -inset, -inset)
  r.top:SetHeight(px)
  r.bottom:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", inset, inset)
  r.bottom:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
  r.bottom:SetHeight(px)
  r.left:SetPoint("TOPLEFT", b, "TOPLEFT", inset, -inset)
  r.left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", inset, inset)
  r.left:SetWidth(px)
  r.right:SetPoint("TOPRIGHT", b, "TOPRIGHT", -inset, -inset)
  r.right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
  r.right:SetWidth(px)
  b.raise = r
  return r
end

-- The red panel button of the Blizzard skin on `b`: left / center / right
-- atlases (one atlas for the close button) and the hover highlight. Made
-- once; nil when the client lacks the atlases (the button keeps the addon's
-- own look).
local function blizParts(b)
  if b.blizTried then return b.blizParts or nil end
  b.blizTried = true
  local B = ns.Theme.blizzard
  local close = b.glyphName == "close"
  local first = close and B.close.normal or B.button.normal[1]
  if not Widgets.hasAtlas(first) then
    b.blizParts = false
    return nil
  end
  local parts = {}
  local function tex(sub) return b:CreateTexture(nil, "BACKGROUND", nil, sub) end
  if close then
    parts.single = tex(3)
    parts.single:SetAllPoints(b)
    parts.hl = tex(4)
    parts.hl:SetAllPoints(b)
    parts.hl:SetAtlas(B.closeHighlight)
  else
    local h = b:GetHeight() or ns.Theme.sizes.buttonHeight
    parts.left, parts.center, parts.right = tex(3), tex(3), tex(3)
    local function side(t, name)
      t:SetAtlas(name)
      t:SetWidth(math.floor(h * (atlasRatio(name) or 0.5) + 0.5))
    end
    side(parts.left, B.button.normal[1])
    side(parts.right, B.button.normal[3])
    parts.left:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    parts.left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
    parts.right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
    parts.right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    parts.center:SetPoint("TOPLEFT", parts.left, "TOPRIGHT", 0, 0)
    parts.center:SetPoint("BOTTOMRIGHT", parts.right, "BOTTOMLEFT", 0, 0)
    parts.hl = tex(4)
    parts.hl:SetAllPoints(b)
    parts.hl:SetAtlas(B.buttonHighlight)
  end
  if parts.hl.SetBlendMode then parts.hl:SetBlendMode("ADD") end
  b.blizParts = parts
  return parts
end

-- The small down arrow at the right end of a dropdown (b.field): Blizzard
-- dropdowns always have it, others with `opts.chevron` (Widgets.button). Made
-- once; the caller colors and shows it.
local function fieldArrow(b)
  if not b.fieldArrow then
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetTexture(ns.Theme.textures.arrow)
    if t.SetTexCoord then t:SetTexCoord(Widgets.arrowCoords("down")) end
    t:SetSize(10, 10)
    t:SetPoint("RIGHT", b, "RIGHT", -5, 0)
    b.fieldArrow = t
  end
  return b.fieldArrow
end

-- Paints `b` in the Blizzard style; false when it cannot (the atlases are
-- missing), so the caller paints the addon's own look. A dropdown (b.field)
-- is a dark field with the game's input edge, an icon button other than
-- close a dark square with the edge color (Blizzard has no such button).
local function paintBlizzard(b, state, c)
  local T = ns.Theme
  local B = T.blizzard
  local key = state == "pressed" and "pressed" or (state == "disabled" and "disabled" or "normal")
  local fill = T.colors.inputFill
  if b.field or (b.kind == "icon" and b.glyphName ~= "close") then
    showParts(b.fill, false); showParts(b.raise, false); showParts(b.blizParts, false)
    b:SetBackdropColor(fill[1], fill[2], fill[3], fill[4] or 1)
    if b.field then
      showParts(inputParts(b), true)
      b:SetBackdropBorderColor(0, 0, 0, 0)
      -- A small down arrow at the right end, like the game's dropdowns.
      local arrow = fieldArrow(b)
      arrow:SetVertexColor(B.buttonText[1], B.buttonText[2], B.buttonText[3], state == "disabled" and 0.4 or 1)
      arrow:Show()
    else
      b:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], c.edge[4] or 1)
    end
    return true
  end
  local parts = blizParts(b)
  if not parts then return false end
  showParts(b.fill, false); showParts(b.raise, false); showParts(b.blizInput, false)
  b:SetBackdropColor(0, 0, 0, 0)
  b:SetBackdropBorderColor(0, 0, 0, 0)
  if parts.single then
    parts.single:SetAtlas(B.close[key])
    parts.single:Show()
  else
    local names = B.button[key]
    parts.left:SetAtlas(names[1]); parts.center:SetAtlas(names[2]); parts.right:SetAtlas(names[3])
    parts.left:Show(); parts.center:Show(); parts.right:Show()
  end
  parts.hl:SetShown(state == "hover")
  return true
end

function paint(b, state)
  b.look = state
  local c = Widgets.buttonColors(state, b.warn)
  local style = ns.Theme.style.buttons
  local bliz = false
  if style == "blizzard" and b.SetBackdropColor then bliz = paintBlizzard(b, state, c) end
  if not bliz then
    showParts(b.blizParts, false)
    showParts(b.blizInput, false)
    if b.fieldArrow and not b.chevron then b.fieldArrow:Hide() end
  end
  -- Blizzard text buttons: the game's yellow label, white on hover, grey
  -- when disabled; dropdowns keep the text color.
  if bliz and not b.field and b.kind ~= "icon" then
    local B = ns.Theme.blizzard
    c.text = state == "disabled" and B.buttonTextDisabled or (state == "hover" and B.buttonTextHover or B.buttonText)
  end
  -- The close glyph is part of the game's close button art.
  if b.glyph and b.glyphName == "close" then b.glyph:SetShown(not (bliz and b.blizParts)) end
  -- (Blizzard: paintBlizzard drew the button.)
  if not bliz and b.SetBackdropColor and type(b.fill) == "table" and style ~= "bronze" and style ~= "blizzard" then
    -- Raised / Flat: one fill and the edge color; Raised adds its edge lines.
    showParts(b.fill, false)
    b:SetBackdropColor(c.fill[1], c.fill[2], c.fill[3], c.fill[4] or 1)
    b:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], c.edge[4] or 1)
    if style == "raised" then
      local r = raiseLines(b)
      showParts(r, true)
      tint(r.top, c.light); tint(r.left, c.light)
      tint(r.bottom, c.dark); tint(r.right, c.dark)
    else
      showParts(b.raise, false)
    end
  elseif not bliz and b.SetBackdropColor then
    if type(b.fill) == "table" then
      local f = b.fill
      showParts(f, true)
      showParts(b.raise, false)
      b:SetBackdropColor(c.bottom[1], c.bottom[2], c.bottom[3], c.bottom[4] or 1)
      b:SetBackdropBorderColor(c.outline[1], c.outline[2], c.outline[3], 1)
      tint(f.top, c.top)
      tint(f.bottom, c.bottom)
      setFade(f.mid, c.bottom, c.top)
      if f.inner.SetBackdropBorderColor then
        f.inner:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], c.edge[4] or 1)
      end
    else
      b:SetBackdropColor(c.fill[1], c.fill[2], c.fill[3], c.fill[4] or 1)
      b:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], c.edge[4] or 1)
    end
  end
  -- A dropdown with a chevron (Widgets.button opts.chevron) shows its arrow in
  -- every skin, in the label color.
  if b.chevron and not bliz then
    local arrow = fieldArrow(b)
    arrow:SetVertexColor(c.text[1], c.text[2], c.text[3], c.text[4] or 1)
    arrow:Show()
  end
  if b.label then b.label:SetTextColor(c.text[1], c.text[2], c.text[3], c.text[4] or 1) end
  if b.glyph and b.glyph.SetDesaturated then b.glyph:SetDesaturated(state == "disabled") end
  if type(b.arrowTex) == "table" then
    b.arrowTex:SetVertexColor(c.text[1], c.text[2], c.text[3], c.text[4] or 1)
  end
end

-- A button counts as disabled only when IsEnabled says false.
local function isDisabled(b)
  return b.IsEnabled ~= nil and b:IsEnabled() == false
end

local function restingState(b)
  return isDisabled(b) and "disabled" or "normal"
end

-- Hover / enable handlers shared by both button kinds.
local function wireStates(b)
  b:SetScript("OnEnter", function(self)
    if not isDisabled(self) then paint(self, "hover") end
    if self.onEnter then self.onEnter(self) end
  end)
  b:SetScript("OnLeave", function(self)
    paint(self, restingState(self))
    if self.onLeave then self.onLeave(self) end
  end)
  b:SetScript("OnEnable", function(self) paint(self, "normal") end)
  b:SetScript("OnDisable", function(self) paint(self, "disabled") end)
  -- Pressed while the mouse is held down; back to hover (still over it) or
  -- normal on release.
  b:SetScript("OnMouseDown", function(self)
    if not isDisabled(self) then paint(self, "pressed") end
  end)
  b:SetScript("OnMouseUp", function(self)
    local over = type(MouseIsOver) == "function" and MouseIsOver(self)
    paint(self, isDisabled(self) and "disabled" or (over and "hover" or "normal"))
  end)
  paint(b, "normal")
  tracked[b] = { "button" }
end

-- Text button. `opts.warn` gives the red warning look (Reset); `opts.chevron` a
-- down arrow at the right end (a dropdown, with `opts.field`).
-- SetText / GetText work on the label; hover / leave hooks go in b.onEnter /
-- b.onLeave (the button's own OnEnter / OnLeave repaint it).
function Widgets.button(parent, label, width, opts)
  local T = ns.Theme
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  if width then
    b:SetSize(width, T.sizes.buttonHeight)
  else
    b:SetHeight(T.sizes.buttonHeight)
  end
  buttonBackdrop(b)
  buttonFill(b, T.sizes.buttonHeight)
  local fs = b:CreateFontString(nil, "OVERLAY", T.fonts.button)
  -- Anchored to both sides so a long label is cut off inside the button.
  fs:SetPoint("LEFT", b, "LEFT", T.sizes.buttonTextPad, 0)
  local chevron = (opts and opts.chevron) and true or false
  fs:SetPoint("RIGHT", b, "RIGHT", -T.sizes.buttonTextPad - (chevron and T.options.chevron or 0), 0)
  fs:SetWordWrap(false)
  -- The label is a plain FontString of the button, not the button's own
  -- (SetFontString): the game redraws a button's own text with its state
  -- fonts, which kept the label off the Font outline / shadow options.
  function b:SetText(text) fs:SetText(text) end
  function b:GetText() return fs:GetText() end
  b.label, b.glyph, b.onEnter, b.onLeave = fs, false, false, false
  b.kind, b.warn = "bronze", (opts and opts.warn) and true or false
  -- `opts.field`: a dropdown, drawn as an input field by the Blizzard buttons.
  b.field, b.glyphName = (opts and opts.field) and true or false, false
  b.blizTried, b.blizParts, b.blizInput, b.fieldArrow = false, false, false, false
  b.chevron = chevron
  b:SetText(label or "")
  wireStates(b)
  return b
end

-- Pure. Width of a text button that fits its widest label: `base` (the theme
-- width), wider when one of `textWidths` (px) needs more with buttonTextPad on
-- both sides. Longer translations widen the button instead of being cut off.
function Widgets.fitWidth(base, textWidths)
  local pad = ns.Theme.sizes.buttonTextPad
  local w = tonumber(base) or 0
  for _, tw in ipairs(type(textWidths) == "table" and textWidths or {}) do
    if type(tw) == "number" and tw == tw and tw > 0 then w = math.max(w, math.ceil(tw + 2 * pad)) end
  end
  return w
end

-- The natural width of a FontString's text, also when its box is narrower.
function Widgets.textWidth(fs)
  local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()
  if type(w) == "number" and w > 0 then return w end
  w = fs.GetStringWidth and fs:GetStringWidth()
  return type(w) == "number" and w or 0
end

-- Sizes text button `b` (Widgets.button) to its widest label of `texts`, at
-- least `base` px; the shown text stays. Call again after a font change.
function Widgets.fitButton(b, texts, base)
  local fs = b and b.label
  if not fs then return end
  local shown = fs.GetText and fs:GetText()
  local widths = {}
  for i, text in ipairs(texts) do
    fs:SetText(text)
    widths[i] = Widgets.textWidth(fs)
  end
  fs:SetText(type(shown) == "string" and shown or "")
  if not b.fitTexts then Widgets.fitted[#Widgets.fitted + 1] = b end
  b.fitTexts, b.fitBase = texts, base
  b:SetWidth(Widgets.fitWidth(base, widths))
end

-- Every button sized by fitButton, to fit again after a font change (Ledger.relayout).
Widgets.fitted = {}

function Widgets.refitButtons()
  for _, b in ipairs(Widgets.fitted) do Widgets.fitButton(b, b.fitTexts, b.fitBase) end
end

-- Pure. SetTexCoord(ULx, ULy, LLx, LLy, URx, URy, LRx, LRy) that turns the
-- right-pointing arrow texture (Theme.textures.arrow) to point "up" or "down".
function Widgets.arrowCoords(direction)
  if direction == "up" then return 1, 0, 0, 0, 1, 1, 0, 1 end
  return 0, 1, 1, 1, 0, 0, 1, 0
end

-- Arrow glyphs of the mode button: a smooth (anti-aliased) white arrow
-- texture tinted with the button's text color (paint), so it follows hover and
-- disabled like a label.
local ARROWS = { compact = "up", full = "down" }

local function setArrow(b, direction)
  local T = ns.Theme
  if not b.arrowTex then
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(T.textures.arrow)
    local pad = T.sizes.arrowPad
    tex:SetPoint("TOPLEFT", b, "TOPLEFT", pad, -pad)
    tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -pad, pad)
    b.arrowTex = tex
  end
  if b.arrowTex.SetTexCoord then b.arrowTex:SetTexCoord(Widgets.arrowCoords(direction)) end
  b.arrow = direction
end

-- Square icon button in the same style: `glyph` = "gear" or "close" (game
-- textures), "compact" (an up arrow) or "full" (a down arrow); b:SetGlyph(glyph)
-- swaps it.
function Widgets.iconButton(parent, glyph, size, onClick)
  local T = ns.Theme
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  size = size or T.sizes.buttonHeight
  b:SetSize(size, size)
  buttonBackdrop(b)
  buttonFill(b, size)
  local tex = b:CreateTexture(nil, "ARTWORK")
  local pad = T.sizes.iconButtonPad
  tex:SetPoint("TOPLEFT", b, "TOPLEFT", pad, -pad)
  tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -pad, pad)
  b.glyph, b.label, b.onEnter, b.onLeave = tex, false, false, false
  b.arrowTex, b.arrow, b.look = false, false, false
  b.field, b.glyphName = false, glyph
  b.blizTried, b.blizParts, b.blizInput, b.fieldArrow = false, false, false, false
  function b:SetGlyph(name)
    self.glyphName = name
    local direction = ARROWS[name]
    if direction then
      self.glyph:Hide()
      setArrow(self, direction)
      self.arrowTex:Show()
      if self.look then paint(self, self.look) end
      return
    end
    if self.arrowTex then self.arrowTex:Hide() end
    self.arrow = false
    self.glyph:Show()
    self.glyph:SetTexture(name == "close" and T.textures.iconClose or T.textures.iconGear)
    if self.glyph.SetTexCoord then
      if name == "close" then self.glyph:SetTexCoord(0, 1, 0, 1)
      else self.glyph:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
    end
  end
  b:SetGlyph(glyph)
  b.kind, b.warn = "icon", false
  wireStates(b)
  b:SetScript("OnClick", function() if onClick then onClick() end end)
  return b
end

-- Single-line input box with the same edge (Min g, Search).
function Widgets.input(parent, width)
  local T = ns.Theme
  local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
  e:SetSize(width, T.sizes.buttonHeight)
  e.blizInput, e.blizMagnifier = false, false
  buttonBackdrop(e)
  inputColors(e)
  tracked[e] = { "input" }
  e.kind = "input"
  return e
end

-- ---------------------------------------------------------------------------
-- Switch: a small pill for an on / off option (the options panel). The whole
-- row, label and pill, is one button; the knob sits left when off and right
-- when on. The pill and the knob are rounded boxes (Widgets.roundedBox).

-- Pure. How a switch looks: { track (color), trackAlpha, knob (color),
-- knobSide ("left" / "right") }. On: the bright line color; off: the button
-- edge, fainter, lit on hover. The knob is the panel tint in every skin.
function Widgets.switchLook(on, hovered)
  local c = ns.Theme.colors
  if on then
    return { track = c.goldLine, trackAlpha = 1, knob = c.panelTint, knobSide = "right" }
  end
  return { track = hovered and c.buttonEdgeHover or c.buttonEdge, trackAlpha = hovered and 0.9 or 0.55,
    knob = c.panelTint, knobSide = "left" }
end

local function paintSwitch(b)
  local look = Widgets.switchLook(b.on, b.hovered)
  local O = ns.Theme.options
  b.track:SetColor(look.track, look.trackAlpha)
  b.knob:SetColor(look.knob, 1)
  b.knobFrame:ClearAllPoints()
  if look.knobSide == "right" then
    b.knobFrame:SetPoint("RIGHT", b.trackFrame, "RIGHT", -O.switchPad, 0)
  else
    b.knobFrame:SetPoint("LEFT", b.trackFrame, "LEFT", O.switchPad, 0)
  end
end

-- A switch row `width` wide with `text` at its left and the pill at its right.
-- Returns the button: :SetChecked(on) / :GetChecked() like a check button,
-- b.onToggle(on) after a click, b.onEnter / b.onLeave on hover, b.label.
function Widgets.switch(parent, text, width)
  local T = ns.Theme
  local O = T.options
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(width, O.switchRow)
  b.kind, b.on, b.hovered = "switch", false, false
  b.onEnter, b.onLeave, b.onToggle = false, false, false
  b.label = Widgets.text(b, T.fonts.small, T.colors.ink)
  b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
  b.label:SetPoint("RIGHT", b, "RIGHT", -(O.switchWidth + 8), 0)
  b.label:SetText(text or "")
  b.trackFrame = CreateFrame("Frame", nil, b)
  b.trackFrame:SetSize(O.switchWidth, O.switchHeight)
  b.trackFrame:SetPoint("RIGHT", b, "RIGHT", 0, 0)
  b.track = Widgets.roundedBox(b.trackFrame, "BACKGROUND", O.switchRadius)
  b.knobFrame = CreateFrame("Frame", nil, b.trackFrame)
  b.knobFrame:SetSize(O.switchKnob, O.switchKnob)
  b.knob = Widgets.roundedBox(b.knobFrame, "ARTWORK", O.switchKnobRadius)
  function b:SetChecked(on)
    self.on = on and true or false
    paintSwitch(self)
  end
  function b:GetChecked() return self.on end
  b:SetScript("OnClick", function(self)
    self:SetChecked(not self.on)
    if self.onToggle then self.onToggle(self.on) end
  end)
  b:SetScript("OnEnter", function(self)
    self.hovered = true
    paintSwitch(self)
    if self.onEnter then self.onEnter(self) end
  end)
  b:SetScript("OnLeave", function(self)
    self.hovered = false
    paintSwitch(self)
    if self.onLeave then self.onLeave(self) end
  end)
  paintSwitch(b)
  return b
end

-- The search box's magnifier (SearchBoxTemplate's), shown with the Blizzard
-- buttons only; `x` its left inset. The text and the hint (e.hint) move
-- right of it (inputColors).
function Widgets.addMagnifier(e, x)
  local B = ns.Theme.blizzard
  if not Widgets.hasAtlas(B.magnifier) then return false end
  local t = e:CreateTexture(nil, "OVERLAY")
  t:SetAtlas(B.magnifier)
  t:SetSize(10, 10)
  t:SetPoint("LEFT", e, "LEFT", x or 6, 0)
  e.blizMagnifier = t
  inputColors(e)
  return true
end

-- The dark backdrop of the ledger window and the options panel.
-- `opaque`: full alpha. Both get the opacity / brightness options from
-- Window.applyLook afterwards.
-- The border and background follow the skin (Theme.style): Round is the
-- backdrop's own tooltip edge; Bevel / Thin are line rectangles on the frame
-- (frame.skinEdges, Theme.edgeRects). Called again on a skin change: the
-- regions are made once and shown / hidden.
local function edgeRect(frame)
  local T = ns.Theme
  local function tex()
    local t = frame:CreateTexture(nil, "BORDER")
    t:SetTexture(T.textures.rowHighlight)
    return t
  end
  return { top = tex(), bottom = tex(), left = tex(), right = tex() }
end

local function placeRect(frame, r, inset)
  local p = Widgets.pixelSize(frame) or 1
  local o, t = inset * p, p
  r.top:ClearAllPoints(); r.bottom:ClearAllPoints(); r.left:ClearAllPoints(); r.right:ClearAllPoints()
  r.top:SetPoint("TOPLEFT", frame, "TOPLEFT", o, -o); r.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -o, -o)
  r.top:SetHeight(t)
  r.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", o, o); r.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -o, o)
  r.bottom:SetHeight(t)
  r.left:SetPoint("TOPLEFT", frame, "TOPLEFT", o, -o); r.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", o, o)
  r.left:SetWidth(t)
  r.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -o, -o); r.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -o, o)
  r.right:SetWidth(t)
end

local function skinEdges(frame)
  local T = ns.Theme
  local border = T.style.border
  local rects = T.edgeRects(border)
  if type(frame.skinEdges) ~= "table" then frame.skinEdges = {} end
  local edges = frame.skinEdges
  for i, spec in ipairs(rects) do
    edges[i] = edges[i] or edgeRect(frame)
    edges[i].shade = spec.shade
    placeRect(frame, edges[i], spec.inset)
    showParts({ edges[i].top, edges[i].bottom, edges[i].left, edges[i].right }, true)
  end
  for i = #rects + 1, #edges do
    showParts({ edges[i].top, edges[i].bottom, edges[i].left, edges[i].right }, false)
  end
end

-- Colors the edge lines of `frame` from `border` (the backdrop
-- border color with opacity / brightness already applied): each line its
-- shade of it, alpha kept.
function Widgets.paintEdges(frame, border)
  if type(frame) ~= "table" then return end
  local T = ns.Theme
  if type(frame.skinEdges) == "table" then
    for _, r in ipairs(frame.skinEdges) do
      local c = T.scaleColor(border, r.shade or 1)
      c[4] = border[4] or 1
      tint(r.top, c); tint(r.bottom, c); tint(r.left, c); tint(r.right, c)
    end
  end
end

-- ---------------------------------------------------------------------------
-- Blizzard border: the game's metal window frame (NineSliceUtil layouts, on
-- a child frame at the window's own level, so every part of the window draws
-- over it), the round badge with the addon's logo in its portrait corner, and
-- for the compact layout the Game Menu's dialog frame with a header plate.
-- Made once per frame; Widgets.frameArt shows the right one.

local artTried = setmetatable({}, { __mode = "k" })

-- A child of `frame` with the NineSlice layout `layout`, or nil (no API, or
-- the client does not know the layout).
local function nineFrame(frame, layout)
  local NS = _G.NineSliceUtil
  if type(NS) ~= "table" or type(NS.ApplyLayoutByName) ~= "function" or type(layout) ~= "string" then return nil end
  local f = CreateFrame("Frame", nil, frame)
  f:SetAllPoints(frame)
  f:SetFrameLevel(frame:GetFrameLevel())
  f:EnableMouse(false)
  if not pcall(NS.ApplyLayoutByName, f, layout) then
    f:Hide()
    return nil
  end
  return f
end

-- The header plate on the compact frame: the game's plate atlases, or a dark
-- bar with gold lines (the addon's own) when they are missing.
local function makePlate(parent)
  local T = ns.Theme
  local B, S = T.blizzard, T.sizes
  local plate = CreateFrame("Frame", nil, parent)
  plate:SetHeight(S.blizzardPlateHeight)
  plate:SetPoint("TOP", parent, "TOP", 0, S.blizzardPlateRise)
  plate:EnableMouse(false)
  if Widgets.hasAtlas(B.plateCenter) then
    local l, c, r = plate:CreateTexture(nil, "OVERLAY"), plate:CreateTexture(nil, "OVERLAY"), plate:CreateTexture(nil, "OVERLAY")
    l:SetAtlas(B.plateLeft, true); r:SetAtlas(B.plateRight, true); c:SetAtlas(B.plateCenter)
    l:SetPoint("LEFT", plate, "LEFT", 0, 0); r:SetPoint("RIGHT", plate, "RIGHT", 0, 0)
    c:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0); c:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
  else
    local fill = plate:CreateTexture(nil, "OVERLAY")
    fill:SetTexture(T.textures.rowHighlight)
    fill:SetAllPoints(plate)
    local c = T.colors.panelTint
    fill:SetVertexColor(c[1], c[2], c[3], 1)
    for _, point in ipairs({ "TOP", "BOTTOM" }) do
      local line = plate:CreateTexture(nil, "OVERLAY", nil, 1)
      line:SetTexture(T.textures.rowHighlight)
      line:SetHeight(1)
      line:SetPoint(point .. "LEFT", plate, point .. "LEFT", 0, 0)
      line:SetPoint(point .. "RIGHT", plate, point .. "RIGHT", 0, 0)
      local g = T.colors.goldLine
      line:SetVertexColor(g[1], g[2], g[3], 1)
    end
  end
  return plate
end

-- The round badge: the logo cut round by the game's portrait mask, under the
-- portrait corner's ring.
local function makeBadge(parent, frame)
  local T = ns.Theme
  local S = T.sizes
  local tex = parent:CreateTexture(nil, "BACKGROUND")
  tex:SetSize(S.blizzardPortrait, S.blizzardPortrait)
  tex:SetPoint("TOPLEFT", frame, "TOPLEFT", S.blizzardPortraitX, S.blizzardPortraitY)
  tex:SetTexture(T.textures.logo)
  if parent.CreateMaskTexture then
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(T.blizzard.portraitMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(tex)
    tex:AddMaskTexture(mask)
  end
  return tex
end

local function makeArt(frame)
  local B = ns.Theme.blizzard
  local full = nineFrame(frame, B.layoutPortrait)
  local portrait = full ~= nil
  if not full then full = nineFrame(frame, B.layoutPlain) end
  if not full then return nil end
  local art = { full = full, compact = nineFrame(frame, B.layoutCompact) or false, badge = false, plate = false }
  if portrait then art.badge = makeBadge(full, frame) end
  art.plate = makePlate(art.compact or full)
  return art
end

-- Shows the Blizzard frame art of `frame` while the border is Blizzard:
-- the portrait frame, or with `frame.blizCompact` the dialog frame and its
-- plate. Returns the art table ({ full, compact, badge, plate }), or nil
-- (another border, or the client lacks the game's layouts: the caller
-- falls back to the addon's own edge).
function Widgets.frameArt(frame)
  local art = artTried[frame]
  if ns.Theme.style.border ~= "blizzard" then
    if type(art) == "table" then
      art.full:Hide()
      if art.compact then art.compact:Hide() end
    end
    return nil
  end
  if art == nil then
    art = makeArt(frame) or false
    artTried[frame] = art
  end
  if not art then return nil end
  local compact = frame.blizCompact == true
  local dialog = compact and art.compact or false
  art.full:SetShown(not dialog)
  if art.compact then art.compact:SetShown(dialog and true or false) end
  if art.badge then art.badge:SetShown(not compact) end
  art.plate:SetShown(compact)
  return art
end

-- Width of the compact frame's header plate (fits the title).
function Widgets.setPlateWidth(frame, width)
  local art = artTried[frame]
  if type(art) == "table" then art.plate:SetWidth(width) end
end

-- The Blizzard art of `frame` follows the window's opacity (option "alpha").
function Widgets.setArtAlpha(frame, alpha)
  local art = artTried[frame]
  if type(art) ~= "table" then return end
  art.full:SetAlpha(alpha)
  if art.compact then art.compact:SetAlpha(alpha) end
end

function Widgets.applyBackdrop(frame, opaque)
  local T = ns.Theme
  frame:SetBackdrop(T.backdropSpec(T.style.border))
  -- Without the game's frame art the Blizzard border keeps the stone fill
  -- and borrows the Round edge.
  if not Widgets.frameArt(frame) and T.style.border == "blizzard" then
    local spec = T.backdropSpec("round")
    spec.bgFile, spec.tileSize = T.blizzard.background, T.sizes.blizzardTile
    frame:SetBackdrop(spec)
  end
  skinEdges(frame)
  backdropColors(frame, opaque)
  tracked[frame] = { "backdrop", opaque and true or false }
end

-- ---------------------------------------------------------------------------
-- Styled lines (option "skinLines"): dividers and separators that follow the
-- Lines pick. Gold is one line in its color; Groove adds a light line right
-- under it; Plain is greyed toward the panel; Dotted tiles a dash texture.
-- Zebra draws its dividers like Plain; the list rows drop their separators
-- for stripes (UI/Rows.lua).
-- Plain lines and bars that are not dividers stay Widgets.line.

local function styleRule(tex)
  local T = ns.Theme
  local t = tracked[tex]
  if not t then return end
  local color, alpha = t[2], t[3]
  local lines = T.style.lines
  local main, second = T.lineColors(lines, color, T.colors.panelTint)
  local dotted = false
  if lines == "dotted" then
    -- An addon texture tiled along the line with SetHorizTile.
    dotted = tex:SetTexture(T.textures.skinDotted, "REPEAT", "CLAMP") ~= false
  end
  if not dotted then tex:SetTexture(T.textures.rowHighlight) end
  if tex.SetHorizTile then tex:SetHorizTile(dotted) end
  tint(tex, main, alpha)
  if second then
    if not tex.groove then
      local g = tex.ruleParent:CreateTexture(nil, tex.ruleLayer)
      g:SetTexture(T.textures.rowHighlight)
      g:SetPoint("TOPLEFT", tex, "BOTTOMLEFT", 0, 0)
      g:SetPoint("TOPRIGHT", tex, "BOTTOMRIGHT", 0, 0)
      g:SetHeight(Widgets.pixels(tex, 1))
      tex.groove = g
    end
    tint(tex.groove, second, alpha)
    tex.groove:SetShown(tex:IsShown() ~= false)
  elseif tex.groove then
    tex.groove:Hide()
  end
end

Widgets.restyleRule = styleRule

-- Shows / hides a styled line with its groove line.
function Widgets.showRule(tex, shown)
  tex:SetShown(shown)
  if tex.groove then tex.groove:SetShown(shown and ns.Theme.style.lines == "groove") end
end

-- A horizontal divider line in a theme color that follows the Lines pick.
function Widgets.rule(parent, color, layer, alpha)
  local tex = parent:CreateTexture(nil, layer or "ARTWORK")
  tex.ruleParent, tex.ruleLayer, tex.groove = parent, layer or "ARTWORK", false
  tracked[tex] = { "rule", color, alpha }
  styleRule(tex)
  return tex
end

-- ---------------------------------------------------------------------------
-- Skin changes: hooks of UI parts that draw something of their own (tabs,
-- the sunken list box), run after the shared regions are redrawn.
local skinHooks = {}

function Widgets.onSkin(fn)
  skinHooks[#skinHooks + 1] = fn
end

-- Redraws every backdrop, button and styled line in the current Theme.style,
-- runs the hooks, then the window look (opacity / brightness).
function Widgets.applySkin()
  for region, t in pairs(tracked) do
    local kind = t[1]
    if kind == "backdrop" then
      Widgets.applyBackdrop(region, t[2])
    elseif kind == "button" then
      paint(region, region.look or "normal")
    elseif kind == "input" then
      inputColors(region)
    elseif kind == "rule" then
      styleRule(region)
    end
  end
  Widgets.reshape()
  for _, fn in ipairs(skinHooks) do fn() end
  local Window = ns.UI.Window
  if Window and Window.applyLook then Window.applyLook() end
end

-- ---------------------------------------------------------------------------
-- Tooltips

-- Item tooltip for a link (or "item:<id>" string). Returns whether it is shown.
function Widgets.showItemTooltip(owner, link, anchor)
  if not GameTooltip or not link then return false end
  GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
  GameTooltip:SetHyperlink(link)
  GameTooltip:Show()
  return true
end

-- `text` is a string, or a rich tooltip from ns.Tooltip (drawn line by line
-- with its colors; the first line takes the tooltip's header font).
-- Adds the lines of a rich tooltip (ns.Tooltip) to the shown GameTooltip.
function Widgets.addTooltipLines(tip)
  if not GameTooltip then return end
  for _, o in ipairs(ns.Tooltip.render(tip)) do
    if o.op == "double" then
      local l, r = o.lc, o.rc
      GameTooltip:AddDoubleLine(o.left, o.right, l[1], l[2], l[3], r[1], r[2], r[3])
    else
      local c = o.color or ns.Theme.colors.tipValue
      GameTooltip:AddLine(o.text, c[1], c[2], c[3], o.wrap and true or false)
    end
  end
end

function Widgets.showTextTooltip(owner, text, anchor)
  text = ns.Tooltip.resolve(text)
  if not GameTooltip or not text then return false end
  GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
  if type(text) == "table" then
    if GameTooltip.ClearLines then GameTooltip:ClearLines() end
    Widgets.addTooltipLines(text)
  else
    GameTooltip:SetText(text)
  end
  GameTooltip:Show()
  return true
end

function Widgets.hideTooltip()
  if GameTooltip then GameTooltip:Hide() end
end

function Widgets.tooltipOwnedBy(owner)
  return GameTooltip ~= nil and GameTooltip:IsOwned(owner) and true or false
end

-- ---------------------------------------------------------------------------
-- Color picker: the game's ColorPickerFrame, opened on `hex` ("rrggbb").
-- `onChange(hex)` runs while the color is dragged and with the old color on
-- Cancel. Returns whether the picker opened (false without it, in the tests).
-- SetupColorPickerAndShow and GetColorRGB; the legacy fields (func,
-- cancelFunc) are the older fallback.
-- Saturation slider docked under the picker (only while AnotherLedger opened
-- it): moving it sets the color's saturation and keeps hue and brightness;
-- moving the wheel moves the slider.
-- Client API: ColorPickerFrame.Content.ColorPicker (the ColorSelect; older
-- clients: ColorPickerFrame itself) with SetColorRGB and an OnColorSelect
-- script, and OptionsSliderTemplate parented to the picker.
local L_SATURATION = ns.L["Saturation"]
local satDock = false

local function colorSelect(cp)
  local content = type(cp.Content) == "table" and cp.Content or nil
  local sel = content and type(content.ColorPicker) == "table" and content.ColorPicker or cp
  if type(sel.SetColorRGB) ~= "function" then return nil end
  return sel
end

local function saturationDock(cp)
  if satDock then return satDock end
  if type(CreateFrame) ~= "function" then return nil end
  local sel = colorSelect(cp)
  if not sel then return nil end
  local T = ns.Theme
  local dock = CreateFrame("Frame", nil, cp, "BackdropTemplate")
  dock:SetSize(220, 44)
  dock:SetPoint("TOP", cp, "BOTTOM", 0, 2)
  if dock.SetBackdrop then
    dock:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    dock:SetBackdropColor(0, 0, 0, 0.9)
  end
  local slider = CreateFrame("Slider", nil, dock, "OptionsSliderTemplate")
  slider:SetPoint("BOTTOM", dock, "BOTTOM", 0, 8)
  slider:SetWidth(190)
  slider:SetMinMaxValues(0, 100)
  slider:SetValueStep(1)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  for _, part in ipairs({ "Low", "High" }) do
    if type(slider[part]) == "table" and slider[part].SetText then slider[part]:SetText("") end
  end
  dock.slider, dock.syncing, dock.hue = slider, false, 0

  local function show(pct)
    if type(slider.Text) == "table" and slider.Text.SetText then
      slider.Text:SetText(L_SATURATION .. ": " .. math.floor(pct + 0.5) .. "%")
    end
  end
  -- The slider follows the picker's color (wheel, value bar, hex box).
  function dock.sync()
    local h, s = T.rgbToHsv(cp:GetColorRGB())
    if s > 0 then dock.hue = h end
    dock.syncing = true
    slider:SetValue(s * 100)
    dock.syncing = false
    show(s * 100)
  end
  slider:SetScript("OnValueChanged", function(_, value)
    show(value)
    if dock.syncing or not dock:IsShown() then return end
    local cr, cg, cb = cp:GetColorRGB()
    local r, g, b = T.withSaturation(cr, cg, cb, value / 100, dock.hue)
    dock.syncing = true
    sel:SetColorRGB(r, g, b) -- fires OnColorSelect: the picker's swatchFunc runs
    dock.syncing = false
  end)
  if type(sel.HookScript) == "function" then
    sel:HookScript("OnColorSelect", function()
      if dock:IsShown() and not dock.syncing then dock.sync() end
    end)
  end
  if type(cp.HookScript) == "function" then
    cp:HookScript("OnHide", function() dock:Hide() end)
  end
  dock:Hide()
  satDock = dock
  return dock
end

function Widgets.pickColor(hex, onChange)
  local cp = ColorPickerFrame
  if type(cp) ~= "table" or type(cp.GetColorRGB) ~= "function" then return false end
  local T = ns.Theme
  local r, g, b = T.hexToRGB(hex)
  if not r then r, g, b = 1, 1, 1 end
  local function dock()
    local d = saturationDock(cp)
    if d then
      d:Show()
      d.sync()
    end
  end
  local function changed()
    local nr, ng, nb = cp:GetColorRGB()
    onChange(T.colorToHex({ nr, ng, nb }))
  end
  local function cancel() onChange(hex) end
  if type(cp.SetupColorPickerAndShow) == "function" then
    cp:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false,
      swatchFunc = changed, cancelFunc = cancel })
  else
    cp.hasOpacity, cp.opacityFunc = false, nil
    cp.func, cp.cancelFunc = changed, cancel
    cp.previousValues = { r = r, g = g, b = b }
    cp:SetColorRGB(r, g, b)
    cp:Hide()
    cp:Show()
  end
  dock()
  return true
end

-- ---------------------------------------------------------------------------
-- Confirmation popup: one shared dialog, its text and handlers set per call.
-- `accept` is the confirm button's text; `onCancel` (optional) runs on Cancel
-- or Esc. Without the popup API (tests) nothing happens and nothing is done.
-- The popup formats its text (SetFormattedText): a `%` in a name the player
-- typed is doubled so it shows as typed. UNVERIFIED (check in client)
local function popupText(text)
  return (tostring(text or ""):gsub("%%", "%%%%"))
end

local CONFIRM = "ANOTHERLEDGER_CONFIRM"
local L_CANCEL = ns.L["Cancel"]

function Widgets.confirm(text, accept, onAccept, onCancel)
  if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then return false end
  local dialog = StaticPopupDialogs[CONFIRM]
  if not dialog then
    dialog = { timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3, button2 = L_CANCEL }
    StaticPopupDialogs[CONFIRM] = dialog
  end
  dialog.text = popupText(text)
  dialog.button1 = accept
  dialog.OnAccept = function() if onAccept then onAccept() end end
  dialog.OnCancel = function() if onCancel then onCancel() end end
  StaticPopup_Show(CONFIRM)
  return true
end

-- Text popup: the shared dialog with an edit box, filled with `initial`;
-- `onAccept(text)` gets what was typed (Enter or the `accept` button).
-- `maxLetters` (optional): the box's limit, PROMPT_MAX_LETTERS by default (a
-- TSM custom price needs more; a saved text longer than the limit would be cut
-- when the box shows it). The popup reads maxLetters on every show.
-- UNVERIFIED (check in client)
-- The popup's edit box is GetEditBox() (newer clients) or the editBox /
-- EditBox field.
local PROMPT = "ANOTHERLEDGER_PROMPT"
Widgets.PROMPT_MAX_LETTERS = 60

local function popupEditBox(popup)
  if type(popup) ~= "table" then return nil end
  if type(popup.GetEditBox) == "function" then return popup:GetEditBox() end
  return popup.editBox or popup.EditBox
end

function Widgets.prompt(text, accept, initial, onAccept, maxLetters)
  if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then return false end
  local dialog = StaticPopupDialogs[PROMPT]
  if not dialog then
    dialog = { timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3, button2 = L_CANCEL,
      hasEditBox = true }
    dialog.OnShow = function(self)
      local box = popupEditBox(self)
      if box then
        box:SetText(dialog.initial or "")
        box:HighlightText()
      end
    end
    dialog.OnAccept = function(self)
      local box = popupEditBox(self)
      if dialog.onAccept then dialog.onAccept(box and box:GetText() or "") end
    end
    dialog.EditBoxOnEnterPressed = function(box)
      local popup = box:GetParent()
      if dialog.onAccept then dialog.onAccept(box:GetText() or "") end
      if popup then popup:Hide() end
    end
    dialog.EditBoxOnEscapePressed = function(box)
      local popup = box:GetParent()
      if popup then popup:Hide() end
    end
    StaticPopupDialogs[PROMPT] = dialog
  end
  dialog.text = popupText(text)
  dialog.button1 = accept
  dialog.maxLetters = maxLetters or Widgets.PROMPT_MAX_LETTERS
  dialog.initial = initial
  dialog.onAccept = onAccept
  StaticPopup_Show(PROMPT)
  return true
end

-- ---------------------------------------------------------------------------
-- Context menu (feature-detected at call time)
--
-- entries = { { text, isChecked = function() -> bool, onClick = function(),
--   kind = (optional, else the menu's kind), title = true (a heading) }, ... }
-- kind = "checkbox" (independent toggles, the menu stays open), "radio"
-- (pick one, the menu closes) or "button" (an action, the menu closes).

local function entryKind(entry, kind)
  if entry.title then return "title" end
  return entry.kind or kind
end

local function notChecked() return false end

local function openModernMenu(anchor, entries, kind)
  MenuUtil.CreateContextMenu(anchor, function(_, root)
    for _, entry in ipairs(entries) do
      local k = entryKind(entry, kind)
      -- The client menu calls isChecked for every radio / checkbox; a missing
      -- one is a "call a nil value" warning per entry.
      if type(entry.isChecked) ~= "function" then entry.isChecked = notChecked end
      if k == "title" then
        if root.CreateTitle then root:CreateTitle(entry.text) end
      elseif k == "checkbox" then
        root:CreateCheckbox(entry.text, entry.isChecked, function()
          entry.onClick()
          return MenuResponse and MenuResponse.Refresh or nil
        end)
      elseif k == "button" then
        root:CreateButton(entry.text, function() entry.onClick() end)
      else
        root:CreateRadio(entry.text, entry.isChecked, entry.onClick)
      end
    end
  end)
end

local legacyMenu
local function openLegacyMenu(anchor, entries, kind)
  if not legacyMenu then
    legacyMenu = CreateFrame("Frame", MENU_FRAME, UIParent, "UIDropDownMenuTemplate")
  end
  UIDropDownMenu_Initialize(legacyMenu, function()
    for _, entry in ipairs(entries) do
      local k = entryKind(entry, kind)
      local info = UIDropDownMenu_CreateInfo()
      info.text = entry.text
      if k == "title" then
        info.isTitle, info.notCheckable = true, true
      elseif k == "button" then
        info.notCheckable = true
        info.func = entry.onClick
      else
        info.checked = type(entry.isChecked) == "function" and entry.isChecked() or false
        info.func = entry.onClick
        if k == "checkbox" then
          info.isNotRadio = true
          info.keepShownOnClick = true
        end
      end
      UIDropDownMenu_AddButton(info)
    end
  end, "MENU")
  ToggleDropDownMenu(1, nil, legacyMenu, anchor, 0, 0)
end

function Widgets.openMenu(anchor, entries, kind)
  if MenuUtil and MenuUtil.CreateContextMenu then
    openModernMenu(anchor, entries, kind)
  else
    openLegacyMenu(anchor, entries, kind)
  end
end
