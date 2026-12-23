local _,ns=...
local translated={
    deDE={Home="Start",Profiles="Profile",About="Info",["Show greeting"]="Begrüßung anzeigen",
        ["Linen cloth"]="Leinenstoff",Unavailable="Nicht verfügbar",Addon="Addon",
        Missing="Fehlt",Matching="Gleich",Newer="Neuer",Older="Älter",["Hello!"]="Hallo!",Libraries="Bibliotheken",Embedded="Enthalten",Active="Aktiv"},
}
ns.L=setmetatable(translated[GetLocale()] or {},{__index=function(_,key)return key end})
