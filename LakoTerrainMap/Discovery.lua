local _, ns = ...
local D={}
ns.Discovery=D
LakoTerrainMapDiscoveryPinMixin={}
local Spot={}
D.Pin=Spot
local TEMPLATE="LakoTerrainMapDiscoveryPinTemplate"

local function personallyEarned(achievement)
    if not GetAchievementInfo then return false end
    local ok,_,_,_,completed,_,_,_,_,_,_,_,_,mine=pcall(GetAchievementInfo,achievement)
    return ok and completed==true and mine==true
end

-- Ask the game about this character every refresh. Do not cache progress across
-- logins or infer an explored place from the center of a rectangular art overlay.
function D:Missing(mapID)
    local data=ns.DiscoveryData[mapID]
    local missing={}
    if not data or personallyEarned(data.achievement) then return missing end
    local regions=ns.Exploration.GetRegions(mapID)
    local keys={}
    for _,r in ipairs(regions) do
        keys[("%d:%d:%d:%d"):format(r.textureWidth,r.textureHeight,r.offsetX or 0,r.offsetY or 0)]=true
    end
    for _,point in ipairs(data.points) do
        local found=keys[point[1]]
        if not found then
            -- Forever's newer artwork changes overlay sizes. Their upper-left
            -- corners still match within a few pixels in most zones (OpenMap).
            local x,y=point[1]:match("^%d+:%d+:(%d+):(%d+)$")
            x,y=tonumber(x),tonumber(y)
            for _,r in ipairs(regions) do
                if math.abs((r.offsetX or 0)-x)<=8 and math.abs((r.offsetY or 0)-y)<=8 then
                    found=true;break
                end
            end
        end
        local at=C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition
        if not found and at and CreateVector2D then
            local ok,areas=pcall(at,mapID,CreateVector2D(point[3],point[4]))
            if ok and type(areas)=="table" then
                for _,area in ipairs(areas) do
                    for _,own in ipairs(point[2]) do if area==own then found=true;break end end
                    if found then break end
                end
            end
        end
        if not found then missing[#missing+1]=point end
    end
    return missing
end

function D:IsHovered()
    return self.hovered and self.hovered:IsShown() and ns.map and ns.map:IsShown()
        and self.mapID==ns.map:GetMapID() and ns:CanDraw(self.mapID) and ns.db.discovery or false
end

function Spot:OnAcquired(mapID,point)
    self.mapID,self.point=mapID,point
    self:SetIgnoreGlobalPinScale(true)
    self:SetScalingLimits(1,1,1) -- Keep a small, fixed size on screen at every zoom.
    -- WorldMap adds exploration artwork ABOVE the default pin level. Use
    -- the POI layer so dots clear both the terrain and quest-area overlays,
    -- while quest icons and the player arrow retain their higher layers.
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:SetSize(10,10)
    if not self.dot then
        self.border=self:CreateTexture(nil,"BACKGROUND")
        self.border:SetAtlas("WhiteCircle-RaidBlips")
        self.border:SetAllPoints(self)
        self.border:SetVertexColor(0.12,0.02,0.02,0.95)
        self.dot=self:CreateTexture(nil,"ARTWORK")
        self.dot:SetAtlas("WhiteCircle-RaidBlips")
        self.dot:SetSize(7,7);self.dot:SetPoint("CENTER")
        self.dot:SetVertexColor(1,0.08,0.08,1)
    end
    self:SetPosition(point[3],point[4])
    self:SetAlpha(self:GetMap():GetGlobalAlpha())
end

-- Motion shows the tooltip; both mouse buttons pass through for normal map
-- dragging/navigation. The existing combat guard defers restricted setters.
function Spot:ShouldMouseButtonBePassthrough() return true end
function Spot:CheckMouseButtonPassthrough()
    MapCanvasPinMixin.CheckMouseButtonPassthrough(self,"LeftButton","RightButton")
end

function Spot:OnMouseEnter()
    D.hovered=self
    if ns.View then ns.View:FollowPaused() end
    local name=C_Map.GetAreaInfo and C_Map.GetAreaInfo(self.point[2][1])
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText(name or "Undiscovered area",1,0.25,0.25)
    GameTooltip:AddLine("Visit this spot to explore the area.",1,1,1)
    GameTooltip:AddLine(("Coordinates: %.1f, %.1f"):format(self.point[3]*100,self.point[4]*100),0.8,0.8,0.8)
    if self.point[5] then GameTooltip:AddLine("Inside a cave or building.",1,0.82,0.3) end
    GameTooltip:Show()
end

function Spot:OnMouseLeave()
    if D.hovered==self then
        D.hovered=nil
        if ns.View then ns.View:FollowPaused() end
    end
    if GameTooltip:GetOwner()==self then GameTooltip:Hide() end
end

function Spot:OnReleased()
    self:OnMouseLeave()
    self.mapID,self.point=nil,nil
    MapCanvasPinMixin.OnReleased(self)
end

function D:Clear()
    if self.hovered then self.hovered:OnMouseLeave() end
    if ns.map then ns.map:RemoveAllPinsByTemplate(TEMPLATE) end
    self.mapID,self.signature=nil,nil
    self.count=0
end

function D:Refresh()
    local map=ns.map
    local id=map and map:GetMapID()
    if not (map and map:IsShown() and ns.db.discovery and ns:CanDraw(id) and ns.DiscoveryData[id]) then
        self:Clear();return
    end
    local missing=self:Missing(id)
    local keys={}
    for _,p in ipairs(missing) do keys[#keys+1]=p[1] end
    local signature=table.concat(keys,";")
    if self.mapID==id and self.signature==signature then return end
    self:Clear()
    self.mapID,self.signature=id,signature
    for _,point in ipairs(missing) do map:AcquirePin(TEMPLATE,id,point) end
    self.count=#missing
end

function D:UpdateAlpha()
    if not ns.map then return end
    for pin in ns.map:EnumeratePinsByTemplate(TEMPLATE) do pin:SetAlpha(ns.map:GetGlobalAlpha()) end
end
