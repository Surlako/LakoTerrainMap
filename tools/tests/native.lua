-- Minimal host implementations for exercising addon state transitions offline.
MapCanvasDataProviderMixin={}
function MapCanvasDataProviderMixin:OnAdded(map)self.owningMap=map end
function MapCanvasDataProviderMixin:GetMap()return self.owningMap end
MapCanvasPinMixin={}
function MapCanvasPinMixin:SetOwningMap(map)self.owningMap=map end
function MapCanvasPinMixin:GetMap()return self.owningMap end
function MapCanvasPinMixin:SetIgnoreGlobalPinScale(v)self.ignoreGlobalPinScale=v end
function MapCanvasPinMixin:UseFrameLevelType(v)self.pinFrameLevelType=v end
function MapCanvasPinMixin:ApplyFrameLevel()
    self:SetFrameLevel(self:GetMap():GetPinFrameLevelsManager():GetValidFrameLevel(self.pinFrameLevelType))
end
function MapCanvasPinMixin:SetPosition(x,y)self.normalizedX=x;self.normalizedY=y end
function MapCanvasPinMixin:SetScalingLimits(f,a,b)self.scaleFactor=f;self.startScale=a;self.endScale=b end
function MapCanvasPinMixin:ApplyCurrentScale()
    if self.startScale and self.endScale then
        self:SetScale(self.startScale/self:GetMap():GetCanvasScale())
    end
end
function MapCanvasPinMixin:OnReleased()end
function MapCanvasPinMixin:ShouldMouseButtonBePassthrough(button)return button=='RightButton' end
function MapCanvasPinMixin:CheckMouseButtonPassthrough(...)
    local buttons={}
    for i=1,select('#',...)do
        local button=select(i,...)
        if self:ShouldMouseButtonBePassthrough(button)then buttons[#buttons+1]=button end
    end
    self:SetPassThroughButtons(unpack(buttons))
end
MapCanvasScrollControllerMixin={}
function MapCanvasScrollControllerMixin:CreateZoomLevels()
    self.baseScale=1;self.zoomLevels={{scale=1,layerIndex=1},{scale=2,layerIndex=1}}
end
function MapCanvasScrollControllerMixin:GetScaleForMinZoom()return self.zoomLevels[1].scale end
function MapCanvasScrollControllerMixin:GetScaleForMaxZoom()return self.zoomLevels[#self.zoomLevels].scale end
function MapCanvasScrollControllerMixin:GetCanvasScale()return self.currentScale or self.targetScale or 1 end
function MapCanvasScrollControllerMixin:CalculateScrollExtentsAtScale(scale)
    return 0.5/scale,1-0.5/scale,0.5/scale,1-0.5/scale
end
function MapCanvasScrollControllerMixin:SetPanTarget(x,y)self.targetScrollX=x;self.targetScrollY=y end
function MapCanvasScrollControllerMixin:IsPanning()return self.testDragging==true end
function MapCanvasScrollControllerMixin:ZoomIn()self.targetScale=math.min(self:GetScaleForMaxZoom(),(self.targetScale or 1)*1.25)end
function MapCanvasScrollControllerMixin:ZoomOut()self.targetScale=math.max(1,(self.targetScale or 1)/1.25)end

local dummy=CreateFrame('Frame')
local Widget=getmetatable(dummy).__index
function Widget:SetHeight(v)self.h=v end
function Widget:SetWidth(v)self.w=v end
function Widget:SetClipsChildren(v)self.clips=v end
function Widget:EnableMouseWheel(v)self.wheel=v end
function Widget:GetEffectiveScale()return 1 end
function Widget:GetLeft()return 0 end
function Widget:GetTop()return 668 end
function Widget:GetParent()return self.parent end
function Widget:GetName()return self.testName end
function Widget:GetPinTemplate()return self.testTemplate end
function Widget:SetRotation(v)self.rotation=v end
function Widget:GetOwner()return self.owner end
function Widget:SetWordWrap(value)self.wordWrap=value end
function Widget:SetJustifyH(value)self.justifyH=value end
function Widget:SetDrawLayer(layer,sublevel)self.drawLayer=layer;self.sublevel=sublevel end
function Widget:SetPassThroughButtons(...)assert(not inCombat);self.passthrough={...}end
mouseFrames={}
function GetMouseFoci()return mouseFrames end
function GetCursorPosition()return cursorX or 501,cursorY or 334 end
clock=0
function GetTime()return clock end
function IsInInstance()return instanceID~=nil,instanceID and 'party' or 'none' end
function C_Map.GetBestMapForUnit()return playerMapID or 1412 end
function C_Map.GetMapInfo(id)return {parentMapID=0,mapType=3}end
function C_Map.GetMapRectOnMap(id,parent)return 0.25,0.45,0.30,0.45 end
function C_Map.GetPlayerMapPosition(id)
    if hidePosition then return nil end
    return {GetXY=function()return playerX or 0.7,playerY or 0.65 end}
end
