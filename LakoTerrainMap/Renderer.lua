local addonName, ns = ...
local G=ns.Geometry
ns.Pin={}
local Pin=ns.Pin
LakoTerrainMapPinMixin={}

function Pin:OnAcquired()
    self:SetIgnoreGlobalPinScale(true)
    -- EUI and Naowh can paint every unexplored parchment region on the native
    -- exploration layer. Keep our complete terrain + fog above those pictures.
    self:UseFrameLevelType("PIN_FRAME_LEVEL_LAKO_TERRAIN")
    self:EnableMouse(false)
    self.base=self.base or {}
    self.colors=self.colors or {}
    self.masks=self.masks or {}
    if not self.backdrop then
        self.backdrop=self:CreateTexture(nil,"BACKGROUND",nil,-8)
        self.backdrop:SetAllPoints(self)
        self.backdrop:SetColorTexture(4/255,6/255,4/255,1)
    end
    self:SetPosition(0.5,0.5)
end

function Pin:ClearArt()
    for _,t in ipairs(self.base or {}) do t:Hide() end
    for _,t in ipairs(self.colors or {}) do
        t:Hide()
        if t.ltmMask then t:RemoveMaskTexture(t.ltmMask);t.ltmMask=nil end
    end
    for _,m in ipairs(self.masks or {}) do m:Hide();m:ClearAllPoints() end
    self.baseCount,self.colorCount,self.maskCount=0,0,0
end

local function acquireTexture(pin,kind)
    local field=kind=="colors" and "colorCount" or "baseCount"
    pin[field]=pin[field]+1
    local pool=pin[kind]
    local t=pool[pin[field]]
    if not t then
        t=pin:CreateTexture(nil,kind=="base" and "BACKGROUND" or "ARTWORK",nil,kind=="base" and -7 or 0)
        pool[pin[field]]=t
    end
    t:ClearAllPoints()
    return t
end

local function place(pin,t,tile,x0,y0,x1,y1,w,h)
    t:SetTexture(("Interface\\AddOns\\%s\\Art\\%d\\%d.blp"):format(addonName,tile.inst,tile.key),"CLAMP","CLAMP","TRILINEAR")
    t:SetSize((x1-x0)*w,(y1-y0)*h)
    t:SetPoint("TOPLEFT",pin,"TOPLEFT",x0*w,-y0*h)
    t:SetTexCoord(G.Crop(tile,x0,y0,x1,y1))
    t:Show()
end

function Pin:Render()
    self:ClearArt()
    local map=self:GetMap()
    local id=map:GetMapID()
    self.renderedMapID=id
    local zone=ns.Data.zones[id]
    if not ns:CanDraw(id) then
        ns.active=false
        self:Hide()
        ns:SetNativeExplorationVisible(true)
        return
    end
    local w,h=map:DenormalizeHorizontalSize(1),map:DenormalizeVerticalSize(1)
    if not (w and h and w>0 and h>0) then self:Hide();return end
    local container=map:GetCanvasContainer()
    local layerIndex=container.GetCurrentLayerIndex and container:GetCurrentLayerIndex() or 1
    local layers=C_Map.GetMapArtLayers(id)
    local layer=layers and (layers[layerIndex] or layers[1])
    if not layer then
        ns.active=false;self:Hide();ns:SetNativeExplorationVisible(true);return
    end
    ns.active=true
    self:SetSize(w,h)
    self:SetPosition(0.5,0.5)
    self:SetAlpha(map:GetGlobalAlpha())
    self:Show()
    ns:SetNativeExplorationVisible(false)
    local tiles=ns.tileCache[id]
    if not tiles then
        tiles=G.Tiles(zone,ns.Data.tiles[zone.inst])
        ns.tileCache[id]=tiles
    end
    local fog=ns.db.fog and zone.fog
    local brightness=fog and ns.db.unexploredBrightness or 1
    for _,tile in ipairs(tiles) do
        local t=acquireTexture(self,"base")
        place(self,t,tile,tile.x0,tile.y0,tile.x1,tile.y1,w,h)
        t:SetDesaturated(fog)
        t:SetVertexColor(brightness,brightness,brightness,1)
    end
    self.regionCount=0
    if not fog then return end
    local regions=ns.Exploration.GetRegions(id)
    self.regionSignature=ns.Exploration.Signature(regions)
    self.regionCount=#regions
    for _,region in ipairs(regions) do
        for _,piece in ipairs(G.RevealPieces(region,layer)) do
            local mask
            for _,tile in ipairs(tiles) do
                local x0,y0,x1,y1=G.Intersection(tile.x0,tile.y0,tile.x1,tile.y1,
                    piece.x0,piece.y0,piece.x1,piece.y1)
                if x0 then
                    if not mask then
                        self.maskCount=self.maskCount+1
                        mask=self.masks[self.maskCount]
                        if not mask then
                            mask=self:CreateMaskTexture(nil,"ARTWORK")
                            self.masks[self.maskCount]=mask
                        end
                        -- Position the entire power-of-two source file. Each colored fragment
                        -- is separately clipped to its visible piece, avoiding padded texels.
                        mask:ClearAllPoints()
                        mask:SetTexture(piece.file,"CLAMP","CLAMP")
                        mask:SetTexCoord(0,1,0,1)
                        mask:SetPoint("TOPLEFT",self,"TOPLEFT",piece.x0*w,-piece.y0*h)
                        mask:SetSize(piece.fileWidth*w,piece.fileHeight*h)
                        mask:Show()
                    end
                    local t=acquireTexture(self,"colors")
                    place(self,t,tile,x0,y0,x1,y1,w,h)
                    t:SetDesaturated(false)
                    t:SetVertexColor(1,1,1,1)
                    t:AddMaskTexture(mask)
                    t.ltmMask=mask
                end
            end
        end
    end
end

function Pin:OnCanvasSizeChanged()
    if ns.provider then ns.provider:Schedule() end
end

function Pin:OnCanvasScaleChanged()
    -- MapCanvas scales this pin and the quest/player pins together. Nothing is
    -- rebuilt every animation frame. A different native art layer needs a refresh.
    local c=self:GetMap():GetCanvasContainer()
    local index=c.GetCurrentLayerIndex and c:GetCurrentLayerIndex() or 1
    if index~=self.lastLayer then
        self.lastLayer=index
        if ns.provider then ns.provider:Schedule() end
    end
end

ns.Provider={}
local Provider=ns.Provider
function Provider:OnAdded(map)
    MapCanvasDataProviderMixin.OnAdded(self,map)
    self.pin=map:AcquirePin("LakoTerrainMapPinTemplate")
end
function Provider:Schedule()
    if self.pending then return end
    self.pending=true
    C_Timer.After(0,function()
        self.pending=false
        if self:GetMap():IsShown() then
            self.pin:Render()
            ns.Discovery:Refresh()
            ns:UpdateToolbar()
        end
    end)
end
function Provider:OnShow() self:Schedule() end
function Provider:OnHide() ns.Discovery:Clear() end
function Provider:OnCanvasPanChanged()
    if ns.View then ns.View:CapturePosition() end
end
function Provider:OnMapChanged()
    if ns.View then ns.View:QueueRestore() end
    self:Schedule()
end
function Provider:RefreshAllData() self:Schedule() end
function Provider:OnCanvasSizeChanged() self:Schedule() end
function Provider:OnCanvasScaleChanged() self.pin:OnCanvasScaleChanged() end
function Provider:OnGlobalAlphaChanged()
    self.pin:SetAlpha(self:GetMap():GetGlobalAlpha())
    ns.Discovery:UpdateAlpha()
end
function Provider:RemoveAllData()
    ns.Discovery:Clear()
    self.pin:ClearArt();self.pin:Hide();ns.active=false
    ns:SetNativeExplorationVisible(true)
end

function ns:SetNativeExplorationVisible(visible)
    local map=self.map
    if not (map and map.EnumeratePinsByTemplate) then return end
    for pin in map:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
        if not self.hookedExploration[pin] then
            self.hookedExploration[pin]=true
            if pin.RefreshAlpha then
                hooksecurefunc(pin,"RefreshAlpha",function(p)
                    if ns.active then p:SetAlpha(0) end
                end)
            end
            if pin.RefreshOverlays then
                hooksecurefunc(pin,"RefreshOverlays",function(p)
                    if ns.active then p:SetAlpha(0) end
                    if ns.provider then ns.provider:Schedule() end
                end)
            end
        end
        if visible then
            if self.hiddenExploration[pin] then
                self.hiddenExploration[pin]=nil
                if pin.RefreshAlpha then pin:RefreshAlpha() else pin:SetAlpha(map:GetGlobalAlpha()) end
            end
        else
            self.hiddenExploration[pin]=true
            pin:SetAlpha(0)
        end
    end
end
