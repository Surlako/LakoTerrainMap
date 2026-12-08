frames={}; afterQueue={}; messages={}; loaded={}; currentMapID=1412; inCombat=false
SlashCmdList={}; UISpecialFrames={}; TaggableObjectMixin={}; C_AddOns={}
function C_AddOns.IsAddOnLoaded(name) return loaded[name]==true end
function InCombatLockdown() return inCombat end
InputUtil={IsGamepadUIEnabled=function()return gamepad==true end}
function Mixin(obj,...)
    for i=1,select('#',...) do for k,v in pairs(select(i,...) or {})do obj[k]=v end end
    return obj
end
function CreateFromMixins(...) return Mixin({},...) end
function hooksecurefunc(obj,name,hook)
    local old=obj[name]
    assert(type(old)=='function',name)
    obj[name]=function(...)
        local r={old(...)};hook(...);return unpack(r)
    end
end
C_Timer={After=function(_,f)afterQueue[#afterQueue+1]=f end}
function Flush()
    local n=0
    while #afterQueue>0 do
        local q=afterQueue;afterQueue={}
        for _,f in ipairs(q)do f();n=n+1;assert(n<100,'Refresh loop') end
    end
end
local Widget={}
function Widget:SetSize(w,h) assert(w>0 and h>0);self.w=w;self.h=h end
function Widget:GetWidth()return self.w or 1002 end
function Widget:GetHeight()return self.h or 668 end
function Widget:SetPoint(...)self.point={...}end
function Widget:SetAllPoints(p)self.allPoints=p end
function Widget:ClearAllPoints()self.point=nil end
function Widget:SetTexture(src,...)self.texture=src;self.wrap={...}end
function Widget:SetAtlas(name)self.atlas=name end
function Widget:SetColorTexture(...)self.color={...}end
function Widget:SetTexCoord(...)self.uv={...}end
function Widget:SetDesaturated(v)self.desaturated=v end
function Widget:SetVertexColor(...)self.vertex={...}end
function Widget:SetAlpha(a)self.alpha=a end
function Widget:GetAlpha()return self.alpha or 1 end
function Widget:Show()self.shown=true end
function Widget:Hide()self.shown=false end
function Widget:IsShown()return self.shown~=false end
function Widget:SetShown(v)self.shown=v end
function Widget:SetEnabled(v)self.enabled=v end
function Widget:SetFrameLevel(v)self.level=v end
function Widget:GetFrameLevel()return self.level or 20 end
function Widget:SetFrameStrata(v)self.strata=v end
function Widget:SetScale(v)self.scale=v end
function Widget:EnableMouse(v)self.mouseEnabled=v end
function Widget:RegisterEvent(e)self.events[e]=true end
function Widget:SetScript(e,f)self.scripts[e]=f end
function Widget:HookScript(e,f)local old=self.scripts[e];self.scripts[e]=function(...)if old then old(...)end;f(...)end end
function Widget:SetText(v,...)
    if self.kind=='Tooltip' then
        local args={...}
        for i=1,4 do
            local channel=args[i]
            assert(channel==nil or (type(channel)=='number' and channel>=0 and channel<=1),
                'GameTooltip:SetText expects numeric color/alpha channels')
        end
        assert(args[5]==nil or type(args[5])=='boolean','GameTooltip:SetText wrap must be boolean')
        self.textAlpha=args[4] or 1;self.textWrap=args[5]
    end
    self.text=v
    if self.fontString then self.fontString.text=v end
end
function Widget:GetFontString()return self.fontString end
function Widget:SetMovable(v)self.movable=v end
function Widget:RegisterForDrag()end
function Widget:StartMoving()end
function Widget:StopMovingOrSizing()end
function Widget:SetChecked(v)self.checked=v end
function Widget:GetChecked()return self.checked end
function Widget:SetMinMaxValues(a,b)self.low=a;self.high=b end
function Widget:SetValueStep(v)self.step=v end
function Widget:SetObeyStepOnDrag()end
function Widget:SetValue(v)
    self.value=v
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end
end
function Widget:AddMaskTexture(m)self.mask=m end
function Widget:RemoveMaskTexture(m)assert(self.mask==m);self.mask=nil end
local function widget(kind)
    return setmetatable({kind=kind,scripts={},events={},shown=true},{__index=Widget})
end
function Widget:CreateTexture()local t=widget('Texture');self.textures=self.textures or {};table.insert(self.textures,t);return t end
function Widget:CreateMaskTexture()return widget('MaskTexture')end
function Widget:CreateFontString()return widget('FontString')end
function CreateFrame(kind,name,parent,template)
    local f=widget(kind);f.parent=parent;f.template=template;frames[#frames+1]=f
    if name then _G[name]=f end
    if template=='BasicFrameTemplateWithInset' then f.TitleText=widget('FontString') end
    if template=='UIPanelButtonTemplate' then f.fontString=widget('FontString') end
    if template=='OptionsSliderTemplate' then f.Low=widget('FontString');f.High=widget('FontString');f.Text=widget('FontString') end
    return f
end
UIParent=CreateFrame('Frame')
DEFAULT_CHAT_FRAME={AddMessage=function(_,s)messages[#messages+1]=s end}
GameTooltip=widget('Tooltip')
function GameTooltip:SetOwner(owner)self.owner=owner;self.lines={}end
function GameTooltip:AddLine(text)self.lines=self.lines or {};self.lines[#self.lines+1]=text end
layer={layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256,minScale=1,maxScale=2,additionalZoomSteps=0}
C_Map={GetMapArtLayers=function()return {layer}end,GetMapArtID=function()return artID or 0 end}
explored={}
C_MapExplorationInfo={GetExploredMapTextures=function(id)return explored[id]end}

function SetupWorld()
    local m=CreateFrame('Frame','WorldMapFrame')
    function m:GetMapID()return currentMapID end
    function m:GetCanvas()return self.canvas end
    function m:GetGlobalAlpha()return 1 end
    function m:GetCanvasScale()return self.ScrollContainer:GetCanvasScale()end
    function m:DenormalizeHorizontalSize(v)return layer.layerWidth*v end
    function m:DenormalizeVerticalSize(v)return layer.layerHeight*v end
    function m:GetCanvasContainer()return self.ScrollContainer end
    function m:SetPinPosition(pin,x,y)pin.normalizedX=x;pin.normalizedY=y end
    -- Forever's WorldMapMixin:OnLoad adds these ABOVE default (2000).
    -- Source: reckhou/WoWBlzCode, Forever/BlizzardInterfaceCode/Interface/
    -- AddOns/Blizzard_WorldMap/Blizzard_WorldMap.lua. Never assign levels
    -- based on our template name: that concealed discovery dots below terrain.
    local levels={PIN_FRAME_LEVEL_DEFAULT=2000,PIN_FRAME_LEVEL_MAP_EXPLORATION=2002,
        PIN_FRAME_LEVEL_QUEST_BLOB=2007,PIN_FRAME_LEVEL_AREA_POI=2023,PIN_FRAME_LEVEL_TOPMOST=4000}
    local manager={GetValidFrameLevel=function(_,kind)return assert(levels[kind or 'PIN_FRAME_LEVEL_DEFAULT'],kind)end}
    function manager:InsertFrameLevelAbove(kind,relative)
        if levels[kind] then return false end
        local target=assert(levels[relative])+1
        for key,value in pairs(levels)do if value>=target then levels[key]=value+1 end end
        levels[kind]=target
        return true
    end
    function m:GetPinFrameLevelsManager()return manager end
    m.canvas=CreateFrame('Frame',nil,m)
    m.ScrollContainer=CreateFrame('Frame',nil,m)
    Mixin(m.ScrollContainer,MapCanvasScrollControllerMixin)
    m.ScrollContainer.mapID=currentMapID
    function m.ScrollContainer:GetCurrentLayerIndex()return 1 end
    function m.ScrollContainer:MarkCanvasDirty()end
    function m.ScrollContainer:InstantPanAndZoom(scale,x,y)self.currentScale=scale;self.currentScrollX=x;self.currentScrollY=y end
    function m:ZoomIn()self.zoomIns=(self.zoomIns or 0)+1 end
    function m:ZoomOut()self.zoomOuts=(self.zoomOuts or 0)+1 end
    function m:ResetZoom()self.resets=(self.resets or 0)+1 end
    local native=CreateFrame('Frame',nil,m.canvas)
    function native:RefreshAlpha()self:SetAlpha(1)end
    function native:RefreshOverlays()self:RefreshAlpha()end
    m.nativeExploration=native
    local marker=CreateFrame('Frame',nil,m.canvas)
    function marker:SetPassThroughButtons(...)assert(not inCombat);self.passthrough={...}end
    function marker:SetPropagateMouseClicks(v)assert(not inCombat);self.propagate=v end
    function marker:CopySlashCommandToClipboard()self.clipboard=true end
    m.marker=marker
    local pool={items={marker,native}}
    function pool:EnumerateActive()
        local i=0;return function()i=i+1;return self.items[i]end
    end
    function pool:EnumerateInactive()return function()end end
    function pool:Acquire()local p=CreateFrame('Frame');self.items[#self.items+1]=p;return p end
    m.pinPools={native=pool}
    function m:EnumeratePinsByTemplate(template)
        if template=='MapExplorationPinTemplate' then
            local once=false;return function()if not once then once=true;return native end end
        end
        local pool=self.pinPools[template]
        return pool and pool:EnumerateActive() or function()end
    end
    function m:AcquirePin(template,...)
        local pool=self.pinPools[template]
        if not pool then
            pool={items={},inactive={},created=0};self.pinPools[template]=pool
            function pool:EnumerateActive()
                local i=0;return function()i=i+1;return self.items[i]end
            end
            function pool:EnumerateInactive()
                local i=0;return function()i=i+1;return self.inactive[i]end
            end
            function pool:Acquire()
                local p=table.remove(self.inactive)
                local fresh=not p
                if fresh then
                    p=CreateFrame('Frame',nil,m.canvas);self.created=self.created+1
                    Mixin(p,template=='LakoTerrainMapPinTemplate' and LakoTerrainMapPinMixin or LakoTerrainMapDiscoveryPinMixin)
                end
                self.items[#self.items+1]=p
                return p,fresh
            end
        end
        local p=pool:Acquire()
        self.ScrollContainer:MarkCanvasDirty()
        p.pinTemplate=template;p:SetOwningMap(self);p:Show();p:OnAcquired(...)
        p:ApplyFrameLevel()
        if p.CheckMouseButtonPassthrough then p:CheckMouseButtonPassthrough('RightButton')end
        if p.ApplyCurrentScale then p:ApplyCurrentScale()end
        return p
    end
    function m:RemoveAllPinsByTemplate(template)
        local pool=self.pinPools[template]
        if not pool then return end
        for _,p in ipairs(pool.items)do
            if p.OnReleased then p:OnReleased()end
            p:Hide();pool.inactive[#pool.inactive+1]=p
        end
        pool.items={}
    end
    function m:AddDataProvider(provider)
        self.addedProviders=(self.addedProviders or 0)+1
        provider:OnAdded(self)
    end
    m.ScrollContainer:CreateZoomLevels()
    return m
end

function Fire(event)
    for _,f in ipairs(frames)do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f,event)end
    end
    Flush()
end
