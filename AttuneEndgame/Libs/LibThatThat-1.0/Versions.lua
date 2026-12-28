local _, ns = ...
ns.LibThatThatPins = {
    {major="LibThatThat-1.0", minor=21, sha256="16d59a62e0df88437ce7aff0109683c19ca2115d4e367e112c9c2ff93c09b15e", revision="d529b3eaaad6688cdceae4caf12074b99693a6b1"},
    {major="CallbackHandler-1.0", minor=8, sha256="24f7342068e0d1b8d38ee1b8c7ceeea625bea079a01f0222e341660c7b104432", revision="ac3d1225037e0dc74e025a72342c0f7824aae147"},
    {major="AceDB-3.0", minor=40, sha256="eb264524d978a457b926a38337ff82df3c86e86dc15cfe72518b13198ee69a6b", revision="ac3d1225037e0dc74e025a72342c0f7824aae147"},
}
-- Look up the current provider at use time, including after a LibStub upgrade.
function ns.LTTProvider(minimum, ...)
    local stub = _G.LibStub
    if type(stub) ~= "table" then return nil, "missing" end
    local ok, lib, minor = pcall(stub.GetLibrary, stub, "LibThatThat-1.0", true)
    if not ok or type(lib) ~= "table" or type(minor) ~= "number" then return nil, "missing" end
    if minor < minimum then return nil, "older" end
    for i = 1, select("#", ...) do
        local method = select(i, ...)
        if type(lib[method]) ~= "function" then return nil, method end
    end
    return lib, minor
end
