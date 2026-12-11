local h = ...
local ns = h.load({ "Util.lua" })
local U = ns.Util

h.test("Util.upper: ASCII letters and the German umlauts, nothing else", function()
  h.eq(U.upper("Vendor"), "VENDOR")
  h.eq(U.upper("Auction"), "AUCTION")
  h.eq(U.upper("H\195\164ndler"), "H\195\132NDLER") -- Haendler with a-umlaut
  h.eq(U.upper("Zerst\195\182ren"), "ZERST\195\150REN") -- o-umlaut
  h.eq(U.upper("Gr\195\188n"), "GR\195\156N") -- u-umlaut
  h.eq(U.upper("Stra\195\159e"), "STRA\195\159E") -- the sharp s stays
  h.eq(U.upper("\195\132\195\150\195\156 12 (x)"), "\195\132\195\150\195\156 12 (X)")
  h.eq(U.upper("\226\128\148"), "\226\128\148") -- an em dash is untouched
  h.eq(U.upper(""), "")
end)

h.test("Util.upper: anything but a string gives an empty text", function()
  h.eq(U.upper(nil), "")
  h.eq(U.upper(5), "")
  h.eq(U.upper({}), "")
end)
