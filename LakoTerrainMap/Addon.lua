local addonName, ns = ...
ns.VERSION="0.1.0"
ns.hookedExploration=setmetatable({},{__mode="k"})
ns.hiddenExploration=setmetatable({},{__mode="k"})
local defaults={enabled=true,fog=true,discovery=true,unexploredBrightness=0.6,maxZoom=8}
local conflicts={"LakoMap","OpenMap","HighFidelityWorldMap","HighFidelityWorldMap_Forever"}

function ns:Print(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff8dd78dLakoTerrainMap:|r "..text) end
end

function ns:GetConflict()
    local loaded=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if loaded then
        for _,name in ipairs(conflicts) do if loaded(name) then return name end end
    end
end

function ns:CanDraw(mapID)
    return self.db and self.db.enabled and self.Art:Supports(mapID) and not self:GetConflict()
        and self.Art:GetTiles(mapID)~=nil
end

function ns:ExtendZoom(sc)
    if not self:CanDraw(sc.mapID) then return end
    if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then return end
    local levels=sc.zoomLevels
    if not (levels and #levels>0 and sc.baseScale and sc.baseScale>0) then return end
    local last=levels[#levels]
    local limit=math.max(last.scale,sc.baseScale*self.db.maxZoom)
    if last.scale<limit then self.CombatGuard:Engage(self.map) end
    local scale=last.scale
    while scale<limit-0.001 do
        scale=math.min(scale*1.25,limit)
        levels[#levels+1]={scale=scale,layerIndex=last.layerIndex}
    end
end

function ns:Zoom(delta)
    if not (self.map and self:CanDraw(self.map:GetMapID())) then return end
    if delta>0 then self.map:ZoomIn() else self.map:ZoomOut() end
end

function ns:ResetView()
    if not (self.map and self:CanDraw(self.map:GetMapID())) then return end
    self.View:Reset()
end

function ns:RefreshZoom()
    local sc=self.map and self.map.ScrollContainer
    if not (sc and sc.mapID and sc.CreateZoomLevels) then return end
    if not self.Art:Supports(sc.mapID) then return end
    if not self.CombatGuard.map and not self:CanDraw(sc.mapID) then return end
    if InCombatLockdown and InCombatLockdown() then self.zoomPending=true;return end
    self.CombatGuard:Engage(self.map)
    sc:CreateZoomLevels()
    local levels=sc.zoomLevels
    local max=levels and levels[#levels] and levels[#levels].scale
    if max and sc.currentScale and sc.currentScale>max and sc.InstantPanAndZoom then
        sc:InstantPanAndZoom(max,sc.currentScrollX or 0.5,sc.currentScrollY or 0.5,true)
    end
end

function ns:Refresh()
    if self.provider then self.provider:Schedule() end
    self:SkinToolbar()
    self:UpdateToolbar()
end

function ns:CheckCriteria()
    if self.criteriaPending or not self.provider then return end
    self.criteriaPending=true
    C_Timer.After(0.5,function()
        self.criteriaPending=nil
        if not (self.map:IsShown() and self:CanDraw(self.map:GetMapID())) then return end
        self.Discovery:Refresh()
        if not (self.active and self.db.fog) then return end
        local id=self.map:GetMapID()
        local zone=self.Data.zones[id]
        if not (zone and zone.fog) then return end
        local pin=self.provider.pin
        local signature=self.Exploration.Signature(self.Exploration.GetRegions(id))
        if pin.renderedMapID~=id or pin.regionSignature~=signature then self:Refresh() end
    end)
end

local function tooltip(button,text)
    button:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(text,1,1,1,1,true)
        GameTooltip:Show()
    end)
    button:HookScript("OnLeave",function() GameTooltip:Hide() end)
end

function ns:SkinToolbar()
    if not self.toolbar or self.skinRegistered then return end
    local eui=EllesmereUI
    if not (eui and type(eui.RegisterSkin)=="function") then return end
    self.skinRegistered=true
    -- Public EUI API: honors the user's skin toggle and follows live themes.
    -- Register after the toolbar exists; EUI may invoke this immediately.
    eui.RegisterSkin(addonName,function(S)
        if type(S.Button)~="function" then return end
        for _,key in ipairs({"options","minus","plus","reset"}) do
            local b=ns.toolbar[key]
            S.Button(b)
            if S.StateButtonLabel then S.StateButtonLabel(b) end
            local label=b.label or (b.GetFontString and b:GetFontString())
            if label and S.Font then S.Font(label) end
        end
        ns:LayoutToolbar()
    end)
end

function ns:LayoutToolbar()
    local bar=self.toolbar
    if not bar then return end
    local x=0
    for _,key in ipairs({"options","minus","plus","reset"}) do
        local b=bar[key]
        b:ClearAllPoints();b:SetPoint("LEFT",bar,"LEFT",x,0)
        x=x+b:GetWidth()+4
    end
    bar:SetWidth(x-4)
end

function ns:CreateToolbar()
    local bar=CreateFrame("Frame",nil,self.map)
    bar:SetSize(174,24)
    -- Reserve the bottom-right corner for the game's own map control.
    bar:SetPoint("BOTTOMRIGHT",self.map.ScrollContainer,"BOTTOMRIGHT",-52,8)
    local manager=self.map.GetPinFrameLevelsManager and self.map:GetPinFrameLevelsManager()
    local top=manager and manager:GetValidFrameLevel("PIN_FRAME_LEVEL_TOPMOST") or self.map:GetFrameLevel()+120
    bar:SetFrameLevel(top+10)
    local useEUI=EllesmereUI and type(EllesmereUI.RegisterSkin)=="function"
    local nf=not useEUI and NaowhForever
    local function button(text,width,fn,tip)
        local b
        if nf and type(nf.Button)=="function" then
            -- Use Naowh's own factory for its current font, colors and skin.
            b=nf.Button(bar,text,width,22,fn)
        else
            b=CreateFrame("Button",nil,bar,"UIPanelButtonTemplate")
            b:SetSize(width,22);b:SetText(text);b:SetScript("OnClick",fn)
        end
        tooltip(b,tip)
        b:HookScript("OnSizeChanged",function() ns:LayoutToolbar() end)
        return b
    end
    bar.options=button("Terrain",64,function() ns:ShowOptions() end,
        "Terrain map settings\nMouse wheel: zoom\nLeft-drag: pan\nRight-click: parent map")
    bar.minus=button("-",24,function() ns:Zoom(-1) end,"Zoom out")
    bar.plus=button("+",24,function() ns:Zoom(1) end,"Zoom in")
    bar.reset=button("Reset",50,function() ns:ResetView() end,"Fit the entire map")
    self.toolbar=bar
    self:LayoutToolbar()
    self:SkinToolbar()
end

function ns:UpdateToolbar()
    if not self.toolbar then return end
    local supported=self.Art:Supports(self.map:GetMapID())
    self.toolbar:SetShown(supported and not self:GetConflict())
    local active=self:CanDraw(self.map:GetMapID())
    self.toolbar.plus:SetEnabled(active)
    self.toolbar.minus:SetEnabled(active)
    self.toolbar.reset:SetEnabled(active)
end

function ns:ShowOptions()
    if not self.options then
        local f=CreateFrame("Frame","LakoTerrainMapOptions",UIParent,"BasicFrameTemplateWithInset")
        f:SetSize(350,320);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG")
        f.TitleText:SetText("LakoTerrainMap")
        f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
        if UISpecialFrames then table.insert(UISpecialFrames,"LakoTerrainMapOptions") end
        local function check(label,y,key)
            local c=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
            c:SetPoint("TOPLEFT",16,y);c:SetSize(26,26)
            local text=c:CreateFontString(nil,"ARTWORK","GameFontNormal")
            text:SetPoint("LEFT",c,"RIGHT",3,0);text:SetText(label)
            c:SetScript("OnClick",function(self)
                ns.db[key]=self:GetChecked() and true or false
                ns:RefreshZoom();ns:Refresh()
            end)
            return c
        end
        f.enabled=check("Enable terrain artwork",-37,"enabled")
        f.fog=check("Desaturate unexplored areas",-72,"fog")
        f.discovery=check("Show unexplored locations (red dots)",-107,"discovery")
        local function slider(label,y,low,high,step,changed)
            local t=f:CreateFontString(nil,"ARTWORK","GameFontNormal")
            t:SetPoint("TOPLEFT",22,y)
            local s=CreateFrame("Slider",nil,f,"OptionsSliderTemplate")
            s:SetPoint("TOPLEFT",24,y-25);s:SetSize(294,16)
            s:SetMinMaxValues(low,high);s:SetValueStep(step);s:SetObeyStepOnDrag(true)
            if s.Low then s.Low:SetText("") end
            if s.High then s.High:SetText("") end
            if s.Text then s.Text:SetText("") end
            s:SetScript("OnValueChanged",function(self,value)
                t:SetText(label(value))
                if not ns.syncingOptions then changed(value) end
            end)
            return s
        end
        f.brightness=slider(function(v)return ("Unexplored brightness: %d%%"):format(math.floor(v*100+0.5)) end,
            -153,0.2,1,0.05,function(v) ns.db.unexploredBrightness=v;ns:Refresh() end)
        f.zoom=slider(function(v)return ("Maximum zoom: %dx"):format(math.floor(v+0.5)) end,
            -224,2,12,1,function(v) ns.db.maxZoom=math.floor(v+0.5);ns:RefreshZoom() end)
        self.options=f
    end
    self.syncingOptions=true
    self.options.enabled:SetChecked(self.db.enabled)
    self.options.fog:SetChecked(self.db.fog)
    self.options.discovery:SetChecked(self.db.discovery)
    self.options.brightness:SetValue(self.db.unexploredBrightness)
    self.options.zoom:SetValue(self.db.maxZoom)
    self.syncingOptions=false
    self.options:Show()
end

function ns:Attach()
    if self.provider or self.attaching then return end
    if self:GetConflict() then return end
    self.attaching=true
    if not WorldMapFrame then
        local load=C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
        if load then pcall(load,"Blizzard_WorldMap") end
    end
    if not (WorldMapFrame and MapCanvasDataProviderMixin and MapCanvasPinMixin) then self.attaching=nil;return end
    self.map=WorldMapFrame
    self.map:GetPinFrameLevelsManager():InsertFrameLevelAbove(
        "PIN_FRAME_LEVEL_LAKO_TERRAIN","PIN_FRAME_LEVEL_MAP_EXPLORATION")
    Mixin(LakoTerrainMapPinMixin,MapCanvasPinMixin,self.Pin)
    Mixin(LakoTerrainMapDiscoveryPinMixin,MapCanvasPinMixin,self.Discovery.Pin)
    local provider=CreateFromMixins(MapCanvasDataProviderMixin,self.Provider)
    self.provider=provider
    self.map:AddDataProvider(provider)
    local sc=self.map.ScrollContainer
    if sc and sc.CreateZoomLevels then
        hooksecurefunc(sc,"CreateZoomLevels",function(container) ns:ExtendZoom(container) end)
        self:RefreshZoom()
    end
    self:CreateToolbar()
    self.View:Start()
    self:Refresh()
    self.attaching=nil
end

function ns:Initialize()
    if type(LakoTerrainMapDB)~="table" then LakoTerrainMapDB={} end
    self.db=LakoTerrainMapDB
    for k,v in pairs(defaults) do if type(self.db[k])~=type(v) then self.db[k]=v end end
    self.db.maxZoom=math.max(2,math.min(12,self.db.maxZoom))
    self.db.unexploredBrightness=math.max(0.2,math.min(1,self.db.unexploredBrightness))
    if type(LakoTerrainMapCharDB)~="table" then LakoTerrainMapCharDB={} end
    self.char=LakoTerrainMapCharDB
    if type(self.char.zoom)~="table" then self.char.zoom={} end
    if type(self.char.centers)~="table" then self.char.centers={} end
    self:Attach()
    local conflict=self:GetConflict()
    if conflict then self:Print("Disable "..conflict.." and /reload to use this map.") end
end

local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("MAP_EXPLORATION_UPDATED")
events:RegisterEvent("CRITERIA_UPDATE")
events:RegisterEvent("ACHIEVEMENT_EARNED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("ZONE_CHANGED")
events:RegisterEvent("ZONE_CHANGED_INDOORS")
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then ns:Initialize()
    elseif event=="ADDON_LOADED" then
        if ns.db then ns:Attach();ns:Refresh() end
    elseif event=="PLAYER_REGEN_ENABLED" then
        ns.CombatGuard:Flush()
        if ns.zoomPending then ns.zoomPending=nil;ns:RefreshZoom() end
    elseif event=="CRITERIA_UPDATE" then ns:CheckCriteria()
    elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED" or event=="ZONE_CHANGED_INDOORS" then
        if ns.map then
            ns.View:QueueRestore()
            ns:Refresh()
        end
    elseif ns.provider and ns.map:IsShown() then ns:Refresh() end
end)

SLASH_LAKOTERRAINMAP1="/ltm"
SLASH_LAKOTERRAINMAP2="/lakoterrainmap"
SlashCmdList.LAKOTERRAINMAP=function(message)
    if not ns.db then ns:Initialize() end
    local command=(message or ""):lower():match("^%s*(%S+)")
    if command=="on" or command=="off" then
        ns.db.enabled=command=="on";ns:RefreshZoom();ns:Refresh()
    elseif command=="fog" then
        ns.db.fog=not ns.db.fog;ns:Refresh()
        ns:Print("Unexplored shading "..(ns.db.fog and "on." or "off."))
    elseif command=="dots" then
        ns.db.discovery=not ns.db.discovery;ns:Refresh()
        ns:Print("Exploration dots "..(ns.db.discovery and "on." or "off."))
    elseif command=="reset" then
        if ns.map then ns:ResetView() end
    elseif command=="status" then
        local id=ns.map and ns.map:GetMapID() or 0
        local p=ns.provider and ns.provider.pin
        ns:Print(("v%s | map %s | terrain %s | regions %d | tiles %d | fog %s | dots %d | conflict %s"):format(
            ns.VERSION,tostring(id),tostring(ns.active==true),p and p.regionCount or 0,
            p and p.baseCount or 0,tostring(ns.db.fog),ns.Discovery.count or 0,ns:GetConflict() or "none"))
    else ns:ShowOptions() end
end
