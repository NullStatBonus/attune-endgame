local name,ns=...
local key=name.."DB"
local changes={"OnProfileChanged","OnProfileCopied","OnProfileReset","OnProfileDeleted"}
local applying=false

function ns.OpenDatabase(defaults,before)
    local callbacks,cb=LibStub("CallbackHandler-1.0",true)
    local storage,minor=LibStub("AceDB-3.0",true)
    if not callbacks or cb<8 or type(callbacks.New)~="function" then return nil,"CallbackHandler-1.0" end
    if not storage or minor<40 or type(storage.New)~="function" then return nil,"AceDB-3.0" end
    local saved=rawget(_G,key)
    if saved~=nil then
        if type(saved)~="table" then return nil,key end
        for field,kind in pairs({profiles="table",profileKeys="string"}) do
            local values=saved[field]
            if values~=nil and type(values)~="table" then return nil,field end
            for id,value in pairs(values or {}) do
                if type(id)~="string" or type(value)~=kind then return nil,field end
            end
        end
        if before then before(saved) end
    end
    return storage:New(key,defaults,true)
end

-- The page already refreshes after a local operation. Observe only external changes.
function ns.WatchProfiles(enabled)
    local function refresh()
        if not applying and ns.window then ns.window.Refresh() end
    end
    for _,event in ipairs(changes) do
        if enabled then ns.db.RegisterCallback(ns,event,refresh)
        else ns.db.UnregisterCallback(ns,event) end
    end
end

function ns.ProfileActions(db)
    local function read()
        if ns.db~=db or db.sv~=_G[key] then return nil end
        local names,unused=db:GetProfiles(),{}
        for _,k in ipairs(names) do unused[k]=true end
        for character,active in pairs(db.sv.profileKeys) do
            unused[character],unused[active]=nil,nil
        end
        unused.Default=nil
        return {owner=db,active=db:GetCurrentProfile(),character=db.keys.char,
            names=names,deletable=unused}
    end
    local function apply(op,target,expected)
        local state=read()
        if applying or not state or expected~=state.active then return false end
        if type(target)~="string" or not target:find("%S") then return false end
        local saved,duplicate=false,false
        for _,profile in ipairs(state.names) do
            if profile==target then saved=true end
            if profile:lower()==target:lower() then duplicate=true end
        end
        local method
        if op=="switch" and target~=expected and
            (saved or target=="Default" or target==state.character) then method=db.SetProfile
        elseif op=="create" and not duplicate and target:lower()~="default"
            and target:lower()~=state.character:lower() and not target:find("[|%c]")
            and select(2,target:gsub("[^\128-\191]",""))<=50 then method=db.SetProfile
        elseif op=="copy" and saved and target~=expected then method=db.CopyProfile
        elseif op=="reset" and target==state.active then method,target=db.ResetProfile,nil
        elseif op=="delete" and target~=expected and state.deletable[target] then method=db.DeleteProfile
        else return false end
        applying=true
        local ok,result=pcall(method,db,target)
        applying=false
        return ok and result~=false
    end
    return {read=read,apply=apply}
end
