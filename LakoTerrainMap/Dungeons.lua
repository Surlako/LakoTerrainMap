local _,ns=...
local D={}
ns.Dungeons=D
local function number(n)return ns.View.Finite(n)end
local function clamp(n,a,b)return math.max(a,math.min(b,n))end

function D:CurrentInstance()
    if not (IsInInstance and GetInstanceInfo) then return end
    local inside,kind=IsInInstance()
    if not inside or (kind~="party" and kind~="raid") then return end
    local name,_,_,_,_,_,_,id=GetInstanceInfo()
    if number(id) and (ns.MapDungeonMaps[id] or ns.DungeonTerrain[id] or ns.DungeonInteriors[id]) then return id,name end
end

function D:BuildFloors(id)
    local floors={}
    local interiors=ns.DungeonInteriors[id]
    for i,floor in ipairs(ns.MapDungeonMaps[id] or {}) do
        floors[#floors+1]={tiles=floor.tiles,name=floor.name,wing=floor.wing,minimap=interiors and interiors.floors[i]}
    end
    for _,floor in ipairs(interiors and interiors.extras or {}) do
        floors[#floors+1]={minimap=floor,name=floor.name,viewKey="M"..floor.uiMapID}
    end
    -- Surface WDT grids are not extra dungeon floors. They can include roofs,
    -- surrounding mountains and missing tiles; use the actual room maps here.
    if #floors>0 and floors[1].minimap then return floors end
    local terrain=ns.DungeonTerrain[id]
    if not terrain then return floors end
    local left,top,right,bottom=64,64,0,0
    for key in pairs(terrain.tiles) do
        local col,row=math.floor(key/64),key%64
        left=math.min(left,col);top=math.min(top,row)
        right=math.max(right,col+1);bottom=math.max(bottom,row+1)
    end
    floors[#floors+1]={name="Minimap terrain",terrain=terrain.tiles,left=left,top=top,right=right,bottom=bottom}
    return floors
end

function D:Key()
    local floor=self.floors[self.floorIndex]
    return "D:"..self.instanceID..":"..(floor.viewKey or (floor.terrain and "T" or self.floorIndex))
end

function D:ToggleArtwork()
    local floor=self.floors[self.floorIndex]
    if floor.terrain and self.terrainIndex>1 then
        self:SelectFloor(clamp(tonumber(ns.char.dungeonFloors[self.instanceID]) or 1,1,self.terrainIndex-1))
    elseif floor.minimap and floor.tiles then
        ns.char.dungeonArtwork[self.instanceID]=ns.char.dungeonArtwork[self.instanceID]=="parchment" and "minimap" or "parchment"
        self:Draw()
    elseif self.terrainIndex and self.terrainIndex>1 then self:SelectFloor(self.terrainIndex) end
end

function D:SaveView()
    if not self.active then return end
    ns.View:SaveZoom(self:Key(),self.zoom)
    ns.View:SaveCenter(self:Key(),self.cx,self.cy,ns.View:FollowPaused() or self.drag~=nil)
end

function D:RestoreView()
    -- Keep saved views of the four terrain-only maps from releases <= 0.1.5.
    if self.floors[self.floorIndex].terrain and not ns.MapDungeonMaps[self.instanceID] and ns.char.zoom[self:Key()]==nil then
        local old="D:"..self.instanceID..":1"
        if ns.char.zoom[old] then ns.View:SaveZoom(self:Key(),ns.View:GetZoom(old)) end
        local view=ns.View:GetCenter(old)
        if view then ns.View:SaveCenter(self:Key(),view.x,view.y,view.paused) end
    end
    ns.View.viewKey=self:Key()
    local view=ns.View:GetCenter(self:Key())
    self.zoom=ns.View:GetZoom(self:Key())
    self.cx,self.cy=view and view.x or 0.5,view and view.y or 0.5
    if not ns.View:RestoreFollow(view) then
        local x,y=self:Position()
        if x then self.cx,self.cy=x,y end
    end
end

function D:Create()
    if self.frame then return end
    local f=CreateFrame("Frame",nil,ns.map.ScrollContainer)
    f:SetAllPoints(ns.map.ScrollContainer)
    local manager=ns.map:GetPinFrameLevelsManager()
    f:SetFrameLevel(manager:GetValidFrameLevel("PIN_FRAME_LEVEL_TOPMOST")+5)
    f:SetClipsChildren(true);f:EnableMouse(true);f:EnableMouseWheel(true)
    local bg=f:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints(f);bg:SetColorTexture(0.025,0.03,0.025,1)
    local viewport=CreateFrame("Frame",nil,f)
    viewport:SetPoint("TOPLEFT",f,"TOPLEFT",0,-36);viewport:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,44)
    viewport:SetClipsChildren(true);viewport:EnableMouse(false)
    self.viewport=viewport
    local canvas=CreateFrame("Frame",nil,viewport);canvas:EnableMouse(false)
    self.frame,self.canvas,self.textures=f,canvas,{}
    self.arrow=canvas:CreateTexture(nil,"OVERLAY")
    self.arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
    self.arrow:SetSize(22,22);self.arrow:Hide()
    local header=CreateFrame("Frame",nil,f)
    self.header=header
    header:SetPoint("TOPLEFT",8,-7);header:SetPoint("TOPRIGHT",-8,-7);header:SetHeight(26)
    header:SetFrameLevel(f:GetFrameLevel()+5)
    local headerBG=header:CreateTexture(nil,"BACKGROUND");headerBG:SetAllPoints(header);headerBG:SetColorTexture(0.035,0.035,0.035,0.9)
    self.title=header:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    self.title:SetJustifyH("LEFT")
    self.title:SetPoint("LEFT",header,"LEFT",0,0)
    self.title:SetPoint("RIGHT",header,"RIGHT",-275,0);self.title:SetWordWrap(false)
    local function button(text,x,fn)
        local b=CreateFrame("Button",nil,header,"UIPanelButtonTemplate")
        b:SetSize(30,22);b:SetPoint("RIGHT",header,"RIGHT",x,0);b:SetText(text);b:SetScript("OnClick",fn)
        return b
    end
    self.next=button(">",0,function()self:SelectFloor(self.floorIndex+1)end)
    self.previous=button("<",-33,function()self:SelectFloor(self.floorIndex-1)end)
    local world=CreateFrame("Button",nil,header,"UIPanelButtonTemplate")
    self.world=world
    world:SetSize(58,22);world:SetPoint("RIGHT",header,"RIGHT",-69,0);world:SetText("World")
    world:SetScript("OnClick",function()self.dismissed=true;self:Hide()end)
    self.artwork=CreateFrame("Button",nil,header,"UIPanelButtonTemplate")
    self.artwork:SetSize(64,22);self.artwork:SetPoint("RIGHT",header,"RIGHT",-132,0)
    self.artwork:SetScript("OnClick",function()self:ToggleArtwork()end)
    self.myFloor=CreateFrame("Button",nil,header,"UIPanelButtonTemplate")
    self.myFloor:SetSize(64,22);self.myFloor:SetPoint("RIGHT",header,"RIGHT",-201,0);self.myFloor:SetText("My floor")
    self.myFloor:SetScript("OnClick",function()
        if self.playerFloor then self.pendingFloor=nil;self:SelectFloor(self.playerFloor,true) end
    end)
    local footer=CreateFrame("Frame",nil,f)
    footer:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",8,8);footer:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-8,8)
    footer:SetHeight(40);footer:SetFrameLevel(f:GetFrameLevel()+5)
    self.floorStatus=footer:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    self.floorStatus:SetWordWrap(false)
    self.floorStatus:SetPoint("BOTTOMLEFT",footer,"BOTTOMLEFT",0,17)
    self.status=footer:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    self.status:SetWordWrap(false)
    self.status:SetPoint("BOTTOMLEFT",footer,"BOTTOMLEFT",0,0)
    f:SetScript("OnMouseWheel",function(_,delta)self:Zoom(delta)end)
    f:SetScript("OnMouseDown",function(_,button)
        if button=="LeftButton" and self.zoom>1.001 then
            local x,y=GetCursorPosition()
            self.drag={x=x,y=y,cx=self.cx,cy=self.cy}
        end
    end)
    f:SetScript("OnMouseUp",function(_,button)
        if button=="LeftButton" then
            ns.View:FinishDrag(self.drag,f);self.drag=nil
            self:SaveView()
        end
        if button=="RightButton" then self:Reset() end
    end)
    f:SetScript("OnHide",function()self:SaveView();self.drag=nil end)
    f:SetScript("OnSizeChanged",function()if self.active then self:Layout()end end)
    f:SetScript("OnUpdate",function(_,elapsed)self:Tick(elapsed)end)
    f:Hide()
end

function D:LayoutHeader()
    if not self.header then return end
    local offset=0
    for _,button in ipairs({self.world,self.next,self.previous,self.artwork,self.myFloor}) do
        if button:IsShown() then
            button:ClearAllPoints();button:SetPoint("RIGHT",self.header,"RIGHT",-offset,0)
            offset=offset+button:GetWidth()+5
        end
    end
    self.title:ClearAllPoints();self.title:SetPoint("LEFT",self.header,"LEFT",6,0)
    self.title:SetPoint("RIGHT",self.header,"RIGHT",-offset-4,0)
end

function D:Hide()
    self:SaveView()
    self.active=false;self.drag=nil
    if self.frame then self.frame:Hide() end
    ns:RefreshZoom()
    ns:Refresh()
end

function D:Refresh(opening)
    if not (ns.db and ns.db.enabled and not ns:GetConflict()) then self:Hide();return end
    local id,name=self:CurrentInstance()
    if not id then
        if self.active then self:Hide() end
        self.instanceID=nil;self.dismissed=nil
        return
    end
    if opening or id~=self.instanceID then self.dismissed=nil end
    if self.dismissed then return end
    if not ns.map:IsShown() then return end
    self:Create()
    local changed=id~=self.instanceID
    if changed then
        self:SaveView()
        self.instanceID,self.instanceName=id,name or ns.DungeonNames[id] or (ns.DungeonInteriors[id] and ns.DungeonInteriors[id].name) or "Dungeon"
        self.floors=self:BuildFloors(id)
        self.terrainIndex=self.floors[#self.floors].terrain and #self.floors or nil
        if self.floors[1].minimap then
            self.floorIndex=clamp(tonumber(ns.char.dungeonFloors[id]) or 1,1,(self.terrainIndex or (#self.floors+1))-1)
        else self.floorIndex=self.terrainIndex or 1 end
    end
    if changed or opening then self:RestoreView() end
    self.active=true;self.frame:Show()
    ns.Floors:Update(self,changed or opening)
    self:Draw()
    ns:UpdateToolbar()
end

function D:SelectFloor(index,automatic)
    if not self.floors then return end
    if not automatic then self.pendingFloor=nil end
    index=clamp(index,1,#self.floors)
    if index==self.floorIndex then return end
    self:SaveView()
    self.floorIndex=index
    if not self.floors[index].terrain then
        ns.char.dungeonFloors[self.instanceID]=index
    end
    self:RestoreView()
    if automatic then
        ns.View:RestoreFollow(nil)
        local x,y=self:Position()
        if x then self.cx,self.cy=x,y end
    end
    self:Draw()
end

function D:Draw()
    for _,texture in ipairs(self.textures) do texture:Hide() end
    self.records={}
    self.missingArt=nil
    local floor=self.floors[self.floorIndex]
    local minimap=floor.minimap and (not floor.tiles or ns.char.dungeonArtwork[self.instanceID]~="parchment")
    if floor.terrain then
        self.mapWidth=(floor.right-floor.left)*512;self.mapHeight=(floor.bottom-floor.top)*512
        for key,file in pairs(floor.terrain) do
            local x,y=(math.floor(key/64)-floor.left)*512,(key%64-floor.top)*512
            self.records[#self.records+1]={file=file,x=x,y=y,w=512,h=512,u=1,v=1}
        end
    elseif minimap then
        self.mapWidth,self.mapHeight=1002,668
        for _,p in ipairs(floor.minimap.parts) do
            self.records[#self.records+1]={file=p[1],x=p[2],y=p[3],w=p[4],h=p[5],
                uv={p[6],p[7],p[8],p[9],p[10],p[11],p[12],p[13]},level=p[14]}
        end
    else
        self.mapWidth,self.mapHeight=1002,668
        for i,file in ipairs(floor.tiles) do
            local col,row=(i-1)%4,math.floor((i-1)/4)
            local width,height=math.min(256,1002-col*256),math.min(256,668-row*256)
            if width>0 and height>0 then
                self.records[#self.records+1]={file=file,x=col*256,y=row*256,w=width,h=height,u=width/256,v=height/256}
            end
        end
    end
    for i,record in ipairs(self.records) do
        local t=self.textures[i]
        if not t then t=self.canvas:CreateTexture(nil,"ARTWORK");self.textures[i]=t end
        local wrap=record.uv and "CLAMPTOBLACKADDITIVE" or "CLAMP"
        local ready=t:SetTexture(record.file,wrap,wrap,"TRILINEAR")~=false
        if not ready then self.missingArt=true end
        if record.uv then t:SetTexCoord(unpack(record.uv)) else t:SetTexCoord(0,record.u,0,record.v) end
        t:SetDrawLayer("ARTWORK",record.level or 0);t:SetShown(ready)
    end
    local title=self.instanceName
    if floor.name and floor.name~="Map" and floor.name~=self.instanceName then title=title.." - "..floor.name end
    if #self.floors>1 then title=title..(" (%d/%d)"):format(self.floorIndex,#self.floors) end
    self.title:SetText(title)
    self.artwork:SetShown((floor.minimap~=nil and floor.tiles~=nil) or (self.terrainIndex~=nil and self.terrainIndex>1))
    self.artwork:SetText(floor.terrain and "Floors" or (floor.tiles and (minimap and "Parchment" or "Minimap") or "Terrain"))
    self.previous:SetShown(#self.floors>1);self.next:SetShown(#self.floors>1)
    self.previous:SetEnabled(self.floorIndex>1);self.next:SetEnabled(self.floorIndex<#self.floors)
    self:Layout()
    ns.Floors:Display(self)
end

function D:Layout()
    if not (self.active and self.records) then return end
    local w,h=self.viewport:GetWidth(),self.viewport:GetHeight()
    if w<=0 or h<=0 then return end
    self.floorStatus:SetWidth(math.max(80,w-195));self.status:SetWidth(math.max(80,w-195))
    local fit=math.min(w/self.mapWidth,h/self.mapHeight)
    self.displayW,self.displayH=self.mapWidth*fit*self.zoom,self.mapHeight*fit*self.zoom
    local hx,hy=math.min(0.5,w/(2*self.displayW)),math.min(0.5,h/(2*self.displayH))
    self.cx=clamp(self.cx,hx,1-hx);self.cy=clamp(self.cy,hy,1-hy)
    self.canvas:ClearAllPoints();self.canvas:SetSize(self.displayW,self.displayH)
    self.canvas:SetPoint("TOPLEFT",self.viewport,"TOPLEFT",w/2-self.cx*self.displayW,self.cy*self.displayH-h/2)
    for i,record in ipairs(self.records) do
        local texture=self.textures[i]
        texture:ClearAllPoints();texture:SetPoint("TOPLEFT",self.canvas,"TOPLEFT",record.x/self.mapWidth*self.displayW,-record.y/self.mapHeight*self.displayH)
        texture:SetSize(record.w/self.mapWidth*self.displayW,record.h/self.mapHeight*self.displayH)
    end
    self:SaveView()
end

function D:Zoom(delta)
    if not self.active then return end
    local old=self.zoom
    local nextZoom=clamp(old*1.25^delta,1,ns.db.maxZoom)
    if GetCursorPosition and self.viewport.GetLeft then
        local x,y=GetCursorPosition();local scale=self.frame:GetEffectiveScale()
        local dx=x/scale-self.viewport:GetLeft()-self.viewport:GetWidth()/2
        local dy=self.viewport:GetTop()-y/scale-self.viewport:GetHeight()/2
        self.cx=self.cx+dx/self.displayW*(1-old/nextZoom)
        self.cy=self.cy+dy/self.displayH*(1-old/nextZoom)
    end
    self.zoom=nextZoom;ns.View:SaveZoom(self:Key(),nextZoom);self:Layout()
end

function D:Reset()
    self.zoom,self.cx,self.cy=1,0.5,0.5
    ns.View:SaveZoom(self:Key(),1);self:Layout()
end

function D:Position()
    local floor=self.floors[self.floorIndex]
    if floor.minimap and self.playerFloor and self.playerFloor~=self.floorIndex then return end
    local minimap=floor.minimap and (not floor.tiles or ns.char.dungeonArtwork[self.instanceID]~="parchment")
    if minimap and floor.minimap.overview then return end
    local id=(minimap and floor.minimap.uiMapID) or (floor.tiles and ns.DungeonFloorIDs[floor.tiles[1]])
    if id then
        local x,y=ns.View:PlayerPosition(id)
        if x then return x,y end
    end
    if not ((floor.terrain or (minimap and floor.minimap.world)) and UnitPosition) then return end
    local ok,x,y,_,inst=pcall(UnitPosition,"player")
    if not (ok and number(x) and number(y) and number(inst) and inst==self.instanceID) then return end
    local u,v
    if floor.terrain then
        u=(32-y/(1600/3)-floor.left)/(floor.right-floor.left)
        v=(32-x/(1600/3)-floor.top)/(floor.bottom-floor.top)
    else
        local world=floor.minimap.world
        u=(world[4]-y)/(world[4]-world[2]);v=(world[3]-x)/(world[3]-world[1])
    end
    if u>=0 and u<=1 and v>=0 and v<=1 then return u,v end
end

function D:Tick(elapsed)
    if not self.active then return end
    self.floorElapsed=(self.floorElapsed or 0)+elapsed
    if self.floorElapsed>=0.25 then
        self.floorElapsed=0;ns.Floors:Update(self)
    end
    if self.drag then
        ns.View:TrackDrag(self.drag,self.frame)
        local x,y=GetCursorPosition();local scale=self.frame:GetEffectiveScale()
        self.cx=self.drag.cx-(x-self.drag.x)/(scale*self.displayW)
        self.cy=self.drag.cy+(y-self.drag.y)/(scale*self.displayH)
        self:Layout()
    end
    self.elapsed=(self.elapsed or 0)+elapsed
    if self.elapsed<0.05 then return end
    self.elapsed=0
    local paused=ns.View:FollowPaused()
    local x,y=self:Position()
    if x then
        self.arrow:ClearAllPoints();self.arrow:SetPoint("CENTER",self.canvas,"TOPLEFT",x*self.displayW,-y*self.displayH)
        if GetPlayerFacing and self.arrow.SetRotation then
            local ok,facing=pcall(GetPlayerFacing)
            if ok and number(facing) then self.arrow:SetRotation(facing) end
        end
        self.arrow:Show();self.status:SetText(self.missingArt and "Restart WoW to load the added dungeon artwork" or "")
        if self.zoom>1.001 and not self.drag and not paused then self.cx,self.cy=x,y;self:Layout() end
    else
        self.arrow:Hide()
        self.status:SetText(self.missingArt and "Restart WoW to load the added dungeon artwork"
            or ((self.floors[self.floorIndex].minimap and self.floors[self.floorIndex].minimap.overview)
                and "Minimap overview; player position is unavailable" or "Player position is unavailable in this instance"))
    end
end
