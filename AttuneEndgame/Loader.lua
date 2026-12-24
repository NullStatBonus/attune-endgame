local name,ns=...
local frame=CreateFrame("Frame")
local initialized
function ns.Enable()
    if ns.enabled or not initialized then return end
    if ns.Resting and ns.Resting() then return end
    for event in pairs(ns.events or {}) do frame:RegisterEvent(event) end
    ns.enabled=true
    ns.Start()
end
function ns.Disable()
    if ns.waker then ns.waker:UnregisterAllEvents(); ns.waker=nil end
    if not ns.enabled then return end
    ns.enabled=false
    for event in pairs(ns.events or {}) do frame:UnregisterEvent(event) end
    ns.Stop()
end
frame:SetScript("OnEvent",function(_,event,arg,...)
    if event=="ADDON_LOADED" and arg==name then
        frame:UnregisterEvent("ADDON_LOADED")
        initialized=ns.Initialize()
        if IsLoggedIn() then ns.Enable() else frame:RegisterEvent("PLAYER_LOGIN") end
    elseif event=="PLAYER_LOGIN" then
        frame:UnregisterEvent(event)
        ns.Enable()
    elseif ns.enabled and ns.events and ns.events[event] then
        ns.events[event](event,arg,...)
    end
end)
frame:RegisterEvent("ADDON_LOADED")
