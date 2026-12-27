local _, ns = ...
ns.LibThatThatPins = {
    {major="LibThatThat-1.0", minor=21, sha256="1b9b783254e9a0db468764e7164d024bf589c49827d4d57d7933eadc3f59ee1b", revision="c7d377ade7635e1b8ec01cfe92e37b591942725b"},
    {major="AceDB-3.0", minor=40, sha256="eb264524d978a457b926a38337ff82df3c86e86dc15cfe72518b13198ee69a6b"},
    {major="CallbackHandler-1.0", minor=8, sha256="24f7342068e0d1b8d38ee1b8c7ceeea625bea079a01f0222e341660c7b104432"},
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
