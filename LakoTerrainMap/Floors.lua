local _,ns=...
local F={cache={}}
ns.Floors=F

local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

local function text(value)
    if type(value)~="string" or (issecretvalue and issecretvalue(value)) then return end
    value=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("%s+"," "):match("^%s*(.-)%s*$")
    if value~="" then return value:lower() end
end

function F:MapID(floor)
    return floor.minimap and floor.minimap.uiMapID or (floor.tiles and ns.DungeonFloorIDs[floor.tiles[1]])
end

function F:Index(d)
    local cached=self.cache[d.instanceID]
    if cached then return cached end
    local hints=ns.DungeonFloorHints[d.instanceID] or {}
    cached={rooms={},names={},maps={},labels=hints.labels or {}}
    for index,floor in ipairs(d.floors) do
        local id=self:MapID(floor)
        if id then cached.maps[id]=index end
    end
    for id,names in pairs(cached.labels) do
        for _,name in pairs(names) do
            local key=text(name)
            if key then
                cached.names[key]=cached.names[key] or {}
                cached.names[key][id]=true
            end
        end
    end
    for _,room in ipairs(hints.rooms or {}) do
        for _,name in ipairs(room.names) do
            local key=text(name)
            if key then
                local entry=cached.rooms[key] or {ids={}}
                for _,id in ipairs(room.floors) do entry.ids[id]=true end
                entry.ambiguous=entry.ambiguous or room.ambiguous
                cached.rooms[key]=entry
            end
        end
    end
    self.cache[d.instanceID]=cached
    return cached
end

local function locale()
    local value=call(GetLocale) or "enUS"
    return value=="esMX" and "esES" or value
end

function F:Label(d,index)
    local floor=d.floors[index]
    local names=self:Index(d).labels[self:MapID(floor)]
    return (names and (names[locale()] or names.enUS)) or floor.name or "Map"
end

function F:Resolve(d,ids,native)
    local index=self:Index(d)
    local only,count=nil,0
    for id in pairs(ids) do only=id;count=count+1 end
    if count>1 then
        if native and ids[native] then return index.maps[native] end
        return -- One room name can span several floors. Do not guess its height.
    end
    if count==1 then
        if index.maps[only] then return index.maps[only] end
        local names=index.labels[only]
        return nil,names and (names[locale()] or names.enUS)
    end
end

function F:Detect(d)
    local index=self:Index(d)
    local native=call(C_Minimap and C_Minimap.GetUiMapID)
    if not (ns.View.Finite(native) and index.maps[native]) then
        native=call(C_Map and C_Map.GetBestMapForUnit,"player")
    end
    -- This client's generic Blackrock Spire map can name the lower wing even
    -- while the player is in the upper wing; named rooms are the usable signal.
    if d.instanceID==229 or not (ns.View.Finite(native) and index.maps[native]) then native=nil end
    local names={call(GetSubZoneText),call(GetMinimapZoneText)}
    for i=1,2 do
        local entry=index.rooms[text(names[i])]
        if entry then
            if entry.ambiguous then return end
            return self:Resolve(d,entry.ids,native)
        end
    end
    for i=1,2 do
        local ids=index.names[text(names[i])]
        if ids then return self:Resolve(d,ids,native) end
    end
    if native then return index.maps[native] end
    local only,count=nil,0
    for id in pairs(index.labels) do only=id;count=count+1 end
    if count==1 then return index.maps[only] end
end

function F:Display(d)
    if d.floorStatus then
        local label="Your floor: unknown"
        if d.playerFloor then
            label="Your floor: "..self:Label(d,d.playerFloor)
            if d.playerFloor~=d.floorIndex then label=label.." (browsing another floor)" end
        elseif d.floorLocationLabel then label="Your floor: "..d.floorLocationLabel.." (map unavailable)" end
        d.floorStatus:SetText(label)
    end
    if d.myFloor then
        d.myFloor:SetShown(d.playerFloor~=nil and d.playerFloor~=d.floorIndex)
        d.myFloor:SetEnabled(d.playerFloor~=nil)
    end
    d:LayoutHeader()
end

function F:Update(d,opening)
    if not d.active then return end
    if d.floorDetectionInstance~=d.instanceID then
        d.floorDetectionInstance=d.instanceID;d.lastDetectedFloor=nil;d.pendingFloor=nil;opening=true
    end
    if opening then d.needInitialFloor=true end
    local index,label=self:Detect(d)
    d.playerFloor,d.floorLocationLabel=index,label
    if index then
        if d.needInitialFloor or index~=d.lastDetectedFloor then d.pendingFloor=index end
        d.needInitialFloor=nil;d.lastDetectedFloor=index
    else d.pendingFloor=nil end
    if d.pendingFloor==d.floorIndex then d.pendingFloor=nil end
    if d.pendingFloor and not d.drag and not ns.View:FollowPaused() then
        local target=d.pendingFloor;d.pendingFloor=nil
        d:SelectFloor(target,true)
    end
    self:Display(d)
end
