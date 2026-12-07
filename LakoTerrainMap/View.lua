local _,ns=...
local V={FOLLOW_DELAY=5}
ns.View=V

function V.Finite(n)
    return type(n)=="number" and not (issecretvalue and issecretvalue(n)) and n==n and math.abs(n)<math.huge
end

local function safe(method,object,...)
    if type(method)~="function" then return end
    local ok,a,b=pcall(method,object,...)
    if ok then return a,b end
end

local function pinTemplate(frame)
    -- MapCanvas pins store this field directly; GetPinTemplate belongs to
    -- certain data providers and is absent on Naowh Forever's quest pins.
    return frame.pinTemplate or safe(frame.GetPinTemplate,frame)
end

function V:GetZoom(key)
    local value=ns.char and ns.char.zoom and ns.char.zoom[key]
    if not self.Finite(value) then return 1 end
    return math.max(1,math.min(ns.db.maxZoom,value))
end

function V:SaveZoom(key,value)
    if ns.char and key and self.Finite(value) then
        ns.char.zoom[key]=math.max(1,math.min(ns.db.maxZoom,value))
    end
end

function V:GetCenter(key)
    local view=ns.char and ns.char.centers and ns.char.centers[key]
    if type(view)=="table" and self.Finite(view.x) and self.Finite(view.y)
        and view.x>=0 and view.x<=1 and view.y>=0 and view.y<=1 then return view end
end

function V:SaveCenter(key,x,y,paused)
    if not (ns.char and key and self.Finite(x) and self.Finite(y)
        and x>=0 and x<=1 and y>=0 and y<=1) then return end
    ns.char.centers=ns.char.centers or {}
    local view=self:GetCenter(key) or {}
    view.x,view.y,view.paused=x,y,paused==true
    ns.char.centers[key]=view
end

function V:RestoreFollow(view)
    self.resumeAt=nil;self.wasQuestHovered=nil
    if view and view.paused==true then self:DelayFollow(10) end
    return self:FollowPaused()
end

function V:CapturePosition(closing,paused)
    if self.applying or self.restorePending or not ns.map then return end
    local id=ns.map:GetMapID()
    if id~=self.nativeKey or id~=self.viewKey or not ns:CanDraw(id)
        or (ns.Dungeons and ns.Dungeons.active) then return end
    local sc=ns.map.ScrollContainer
    local prior=self:GetCenter(id)
    local x=sc.currentScrollX or (prior and prior.x)
    local y=sc.currentScrollY or (prior and prior.y)
    if paused==nil then paused=self:FollowPaused() end
    paused=paused or (sc.IsPanning and sc:IsPanning())
        or (closing and self.nativeDrag~=nil)
    self:SaveCenter(id,x,y,paused)
end

function V:PlayerPosition(mapID)
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local ok,best=pcall(C_Map.GetBestMapForUnit,"player")
    if not ok or not self.Finite(best) then return end
    local here=best==mapID or (ns.Data.zones[best] and ns.Data.zones[best]==ns.Data.zones[mapID])
    local parent=best
    for _=1,8 do
        if here or not C_Map.GetMapInfo then break end
        local good,info=pcall(C_Map.GetMapInfo,parent)
        if not (good and info and info.parentMapID and info.parentMapID~=parent) then break end
        parent=info.parentMapID
        here=parent==mapID
    end
    if not here then return end
    local good,position=pcall(C_Map.GetPlayerMapPosition,mapID,"player")
    if not (good and position and position.GetXY) then return end
    local valid,x,y=pcall(position.GetXY,position)
    if valid and self.Finite(x) and self.Finite(y) and x>=0 and x<=1 and y>=0 and y<=1 then return x,y end
end

function V:IsQuestFrame(frame)
    for _=1,8 do
        if not frame then return false end
        local template=pinTemplate(frame)
        -- The blob pin covers the entire canvas. Its tooltip tells us whether
        -- the cursor is over the actual irregular quest shape.
        if type(template)=="string" and template~="QuestBlobPinTemplate" and template:lower():find("quest",1,true) then return true end
        if template~="QuestBlobPinTemplate" then
            local quest=safe(frame.GetQuestID,frame)
            if self.Finite(quest) and quest>0 then return true end
            for _,key in ipairs({"questID","questId","questieId"}) do
                local id=frame[key]
                if self.Finite(id) and id>0 then return true end
            end
            local name=safe(frame.GetName,frame)
            if type(name)=="string" and (name:lower():match("^questieframe%d+$") or name:lower():match("^questieicon")) then return true end
        end
        frame=safe(frame.GetParent,frame)
    end
    return false
end

function V:QuestHovered()
    if self.questHighlight then return true end
    if POIButtonHighlightManager and POIButtonHighlightManager.HasHighlight then
        local ok,highlight=pcall(POIButtonHighlightManager.HasHighlight,POIButtonHighlightManager)
        if ok and highlight then return true end
    end
    local map=ns.map
    local scroll=map and map.ScrollContainer
    if map and map.GetNormalizedCursorPosition and map.EnumeratePinsByTemplate
        and scroll and scroll.IsMouseOver and scroll:IsMouseOver() then
        local x,y=map:GetNormalizedCursorPosition()
        if self.Finite(x) and self.Finite(y) and x>=0 and x<=1 and y>=0 and y<=1 then
            for pin in map:EnumeratePinsByTemplate("QuestBlobPinTemplate") do
                local quest=safe(pin.UpdateMouseOverTooltip,pin,x,y)
                if self.Finite(quest) and quest>0 then return true end
            end
        end
    end
    if GameTooltip and GameTooltip.IsShown and GameTooltip:IsShown() then
        local owner=safe(GameTooltip.GetOwner,GameTooltip)
        if owner then
            if pinTemplate(owner)=="QuestBlobPinTemplate" or self:IsQuestFrame(owner) then return true end
        end
    end
    if GetMouseFoci then
        local ok,frames=pcall(GetMouseFoci)
        if ok and type(frames)=="table" then
            for _,frame in ipairs(frames) do if self:IsQuestFrame(frame) then return true end end
        end
    elseif GetMouseFocus then
        local ok,frame=pcall(GetMouseFocus)
        if ok and self:IsQuestFrame(frame) then return true end
    end
    return false
end

function V:DelayFollow(seconds)
    self.resumeAt=math.max(self.resumeAt or 0,GetTime()+(seconds or self.FOLLOW_DELAY))
end

function V:FollowPaused()
    local hovered=self:QuestHovered()
    if hovered then
        self.wasQuestHovered=true
    elseif self.wasQuestHovered then
        self.wasQuestHovered=nil
        self:DelayFollow()
    end
    return hovered or (self.resumeAt~=nil and GetTime()<self.resumeAt)
end

-- Observe cursor movement only during a left-button pan. Zooming and automatic
-- centering also change the scroll targets, so they must not start this delay.
function V:TrackDrag(drag,frame)
    local x,y=GetCursorPosition()
    local scale=frame:GetEffectiveScale()
    if math.abs(x-drag.x)>2*scale or math.abs(y-drag.y)>2*scale then drag.moved=true end
end

function V:FinishDrag(drag,frame)
    if not drag then return end
    self:TrackDrag(drag,frame)
    if drag.moved then self:DelayFollow() end
end

function V:CanUseNative()
    return ns.map and ns.map:IsShown() and ns:CanDraw(ns.map:GetMapID())
        and not (ns.Dungeons and ns.Dungeons.active)
end

function V:Capture()
    if self.applying or self.restorePending or not self:CanUseNative() then return end
    local sc=ns.map.ScrollContainer
    local minimum=sc:GetScaleForMinZoom()
    local scale=sc.targetScale or sc.currentScale
    if self.Finite(scale) and self.Finite(minimum) and minimum>0 then
        self:SaveZoom(ns.map:GetMapID(),scale/minimum)
    end
end

function V:QueueRestore()
    self.restorePending=true
    if self.restoreQueued then return end
    self.restoreQueued=true
    C_Timer.After(0,function()
        self.restoreQueued=nil
        if not self:CanUseNative() then self.restorePending=nil;return end
        local sc=ns.map.ScrollContainer
        local minimum,maximum=sc:GetScaleForMinZoom(),sc:GetScaleForMaxZoom()
        if not (self.Finite(minimum) and self.Finite(maximum) and minimum>0) then self.restorePending=nil;return end
        local id=ns.map:GetMapID()
        local scale=math.min(maximum,minimum*self:GetZoom(id))
        local x,y,paused
        if self.restoreView or self.viewKey~=id then
            local view=self:GetCenter(id)
            paused=self:RestoreFollow(view)
            if view then x,y=view.x,view.y end
            self.nativeDrag=nil
        else paused=self:FollowPaused() end
        if not paused then
            local px,py=self:PlayerPosition(id)
            if px then x,y=px,py end
        end
        x,y=x or sc.currentScrollX or 0.5,y or sc.currentScrollY or 0.5
        ns.CombatGuard:Engage(ns.map)
        self.applying=true
        sc:InstantPanAndZoom(scale,x,y,true)
        self.applying=nil
        self.restorePending=nil
        self.nativeKey=id;self.viewKey=id;self.restoreView=nil
        self:SaveZoom(id,scale/minimum)
        self:SaveCenter(id,sc.currentScrollX or x,sc.currentScrollY or y,paused)
    end)
end

function V:Tick()
    if not self:CanUseNative() then return end
    local sc=ns.map.ScrollContainer
    if self.nativeDrag then
        if sc.IsPanning and sc:IsPanning() then
            self:TrackDrag(self.nativeDrag,sc)
        else
            self:FinishDrag(self.nativeDrag,sc);self.nativeDrag=nil
        end
    end
    local paused=self:FollowPaused()
    self:CapturePosition(nil,paused)
    if self.restorePending or self.applying or paused then return end
    if ns.options and ns.options:IsShown() then return end
    if sc.IsPanning and sc:IsPanning() then return end
    local minimum=sc:GetScaleForMinZoom()
    local target=sc.targetScale or sc.currentScale or minimum
    if not (self.Finite(target) and self.Finite(minimum)) or target<=minimum*1.001 then return end
    local x,y=self:PlayerPosition(ns.map:GetMapID())
    if not x then return end
    local current=sc.GetCanvasScale and sc:GetCanvasScale() or target
    if sc.CalculateScrollExtentsAtScale then
        local minX,maxX,minY,maxY=sc:CalculateScrollExtentsAtScale(current)
        x=math.max(minX,math.min(maxX,x));y=math.max(minY,math.min(maxY,y))
    end
    ns.CombatGuard:Engage(ns.map)
    sc:SetPanTarget(x,y)
end

function V:Reset()
    if not ns.map then return end
    self:SaveZoom(ns.map:GetMapID(),1)
    self:SaveCenter(ns.map:GetMapID(),0.5,0.5,false)
    self.applying=true;ns.map:ResetZoom();self.applying=nil
end

function V:Start()
    if self.started then return end
    self.started=true
    local sc=ns.map.ScrollContainer
    for _,method in ipairs({"ZoomIn","ZoomOut"}) do
        if sc[method] then hooksecurefunc(sc,method,function()self:Capture()end) end
    end
    if sc.HookScript then
        sc:HookScript("OnMouseWheel",function()self:Capture()end)
        sc:HookScript("OnMouseDown",function(_,button)
            if button~="LeftButton" or not self:CanUseNative() then return end
            local minimum=sc:GetScaleForMinZoom()
            local scale=sc.targetScale or sc.currentScale or minimum
            if scale>minimum*1.001 and sc.IsPanning and sc:IsPanning() then
                local x,y=GetCursorPosition()
                self.nativeDrag={x=x,y=y}
            end
        end)
        sc:HookScript("OnMouseUp",function(_,button)
            if button=="LeftButton" then
                self:FinishDrag(self.nativeDrag,sc);self.nativeDrag=nil
                self:CapturePosition()
            end
        end)
    end
    hooksecurefunc(sc,"CreateZoomLevels",function()self:QueueRestore()end)
    ns.map:HookScript("OnShow",function()
        self.questHighlight=nil
        self.restoreView=true
        if ns.Dungeons then ns.Dungeons:Refresh(true) end
        self:QueueRestore()
    end)
    ns.map:HookScript("OnHide",function()
        self:CapturePosition(true)
        if ns.Dungeons then ns.Dungeons:SaveView() end
        self:FinishDrag(self.nativeDrag,sc);self.nativeDrag=nil
        if self.wasQuestHovered then self:DelayFollow() end
        self.questHighlight=nil;self.wasQuestHovered=nil
    end)
    if ns.map.RegisterCallback then
        ns.map:RegisterCallback("SetHighlightedQuestID",function(_,id)
            self.questHighlight=self.Finite(id) and id>0 or nil
        end,self)
        ns.map:RegisterCallback("ClearHighlightedQuestID",function()self.questHighlight=nil end,self)
    end
    local timer=CreateFrame("Frame",nil,ns.map)
    local elapsed=0
    timer:SetScript("OnUpdate",function(_,delta)
        elapsed=elapsed+delta
        if elapsed<0.05 then return end
        elapsed=0
        self:Tick()
    end)
    self:QueueRestore()
end
