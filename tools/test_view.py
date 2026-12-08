"""Behavioral regression checks for overworld views, following and unsupported-map boundaries."""
import pathlib
from lupa.lua51 import LuaRuntime

ROOT=pathlib.Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
compile_lua=lua.eval('function(s,n)return assert(loadstring(s,n))end')
def load(path,ns=None):
    chunk=compile_lua(path.read_text(),'@'+path.name)
    if ns is None:chunk()
    else:chunk('LakoTerrainMap',ns)
for name in ['wow.lua','native.lua']:load(ROOT/'tools/tests'/name)
ns=lua.table()
toc=(ROOT/'LakoTerrainMap/LakoTerrainMap.toc').read_text()
for line in toc.splitlines():
    if line.endswith('.lua'):load(ROOT/'LakoTerrainMap'/line,ns)
lua.globals().NS=ns
lua.execute('SetupWorld(); Fire("PLAYER_LOGIN")')
checks=0
def test(code):
    global checks
    lua.execute(code);checks+=1

test('assert(NS.active and NS.char.zoom[1412]==1)')
test('WorldMapFrame.ScrollContainer:ZoomIn(); assert(NS.char.zoom[1412]==1.25)')
test('WorldMapFrame.ScrollContainer.currentScale=1.25; NS.View:Tick(); assert(WorldMapFrame.ScrollContainer.targetScrollX==0.6)')
# More zoom permits a true center; it remains clamped at the zone's edges.
test('WorldMapFrame.ScrollContainer.targetScale=4; WorldMapFrame.ScrollContainer.currentScale=4; NS.View:Capture(); NS.View:Tick(); assert(NS.char.zoom[1412]==4 and WorldMapFrame.ScrollContainer.targetScrollX==0.7)')
test('currentMapID=1411; WorldMapFrame.ScrollContainer.mapID=1411; WorldMapFrame.ScrollContainer:CreateZoomLevels(); NS.provider:OnMapChanged(); Flush(); assert(WorldMapFrame.ScrollContainer.currentScale==1)')
test('WorldMapFrame.ScrollContainer.targetScale=2; NS.View:Capture(); currentMapID=1412; WorldMapFrame.ScrollContainer.mapID=1412; WorldMapFrame.ScrollContainer:CreateZoomLevels(); Flush(); assert(WorldMapFrame.ScrollContainer.currentScale==4 and NS.char.zoom[1411]==2)')
test('WorldMapFrame:Hide(); WorldMapFrame.ScrollContainer.currentScale=1; WorldMapFrame:Show(); WorldMapFrame.scripts.OnShow(WorldMapFrame); Flush(); assert(WorldMapFrame.ScrollContainer.currentScale==4)')
test('WorldMapFrame.ScrollContainer.baseScale=0.5; WorldMapFrame.ScrollContainer.zoomLevels={{scale=0.5,layerIndex=1},{scale=4,layerIndex=1}}; NS.View:QueueRestore(); Flush(); assert(WorldMapFrame.ScrollContainer.currentScale==2 and NS.char.zoom[1412]==4)')
# Native quest icons, Questie icons and actual quest-blob tooltips pause following.
test('quest=CreateFrame("Frame");quest.questID=42;mouseFrames={quest};WorldMapFrame.ScrollContainer.targetScrollX=0.4;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4)')
test('quest.questID=nil;quest.testName="QuestieFrame123";assert(NS.View:QuestHovered())')
test('quest.testName="QuestieMapFrame";assert(not NS.View:QuestHovered())')
test('mouseFrames={};blob=CreateFrame("Frame");blob.testTemplate="QuestBlobPinTemplate";mouseFrames={blob};GameTooltip:Hide();assert(not NS.View:QuestHovered())')
test('GameTooltip.owner=blob;GameTooltip:Show();assert(NS.View:QuestHovered());WorldMapFrame.ScrollContainer.targetScrollX=0.4;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4)')
# The five-second clock starts when the cursor leaves, even after a long hover.
test('clock=100;NS.View:Tick();GameTooltip:Hide();mouseFrames={};NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4)')
test('clock=104.99;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4)')
test('clock=105;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.7)')
test('oldEnumerate=WorldMapFrame.EnumeratePinsByTemplate;function WorldMapFrame:EnumeratePinsByTemplate(kind) if kind=="QuestBlobPinTemplate" then local done=false;return function()if not done then done=true;return blob end end end return oldEnumerate(self,kind)end;function WorldMapFrame:GetNormalizedCursorPosition()return 0.4,0.5 end;function WorldMapFrame.ScrollContainer:IsMouseOver()return true end;function blob:UpdateMouseOverTooltip(x,y)assert(x==0.4 and y==0.5);return 123 end;assert(NS.View:QuestHovered());blob.UpdateMouseOverTooltip=nil')
test('NS.View.questHighlight=true;WorldMapFrame.ScrollContainer.targetScrollX=0.4;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4);NS.View.questHighlight=nil')
test('NS.View:Tick();clock=clock+4.99;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4)')
# A second hover restarts the delay; a zoom or resize must not bypass it.
test('mouseFrames={quest};quest.questID=42;NS.View:Tick();clock=clock+10;NS.View:Tick();mouseFrames={};NS.View:Tick();hoverEnded=clock;WorldMapFrame.ScrollContainer.currentScrollX=0.4;NS.View:QueueRestore();Flush();assert(WorldMapFrame.ScrollContainer.currentScrollX==0.4)')
test('clock=hoverEnded+4.99;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4)')
test('clock=hoverEnded+5;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.7);WorldMapFrame.ScrollContainer.targetScrollX=0.4')
test('playerMapID=1411;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4);playerMapID=1412')
test('hidePosition=true;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4);hidePosition=nil')
test('WorldMapFrame.ScrollContainer.testDragging=true;NS.View:Tick();assert(WorldMapFrame.ScrollContainer.targetScrollX==0.4);WorldMapFrame.ScrollContainer.testDragging=nil')
# Actual native left-button drags pause until five seconds after release.
test('sc=WorldMapFrame.ScrollContainer;cursorX=501;cursorY=334;sc.testDragging=true;sc.scripts.OnMouseDown(sc,"LeftButton");cursorX=560;NS.View:Tick();assert(sc.targetScrollX==0.4);clock=clock+20;sc.testDragging=nil;sc.scripts.OnMouseUp(sc,"LeftButton");released=clock;NS.View:Tick();assert(sc.targetScrollX==0.4)')
test('clock=released+4.99;NS.View:Tick();assert(sc.targetScrollX==0.4)')
test('clock=released+5;NS.View:Tick();assert(sc.targetScrollX==0.7)')
# A zoom during cooldown neither cancels it nor extends it.
test('sc.testDragging=true;sc.scripts.OnMouseDown(sc,"LeftButton");cursorX=600;sc.testDragging=nil;sc.scripts.OnMouseUp(sc,"LeftButton");released=clock;sc.targetScrollX=0.4;clock=clock+2;NS:Zoom(1);sc.scripts.OnMouseWheel(sc,1);NS.View:Tick();assert(sc.targetScrollX==0.4)')
test('clock=released+5;NS.View:Tick();assert(sc.targetScrollX==0.7)')
# Clicks, tiny cursor jitter and wheel zoom alone do not start a cooldown.
test('sc.testDragging=true;sc.scripts.OnMouseDown(sc,"LeftButton");cursorX=cursorX+1;sc.testDragging=nil;sc.scripts.OnMouseUp(sc,"LeftButton");sc.targetScrollX=0.4;NS.View:Tick();assert(sc.targetScrollX==0.7)')
test('sc.targetScrollX=0.4;NS:Zoom(1);sc.scripts.OnMouseWheel(sc,1);NS.View:Tick();assert(sc.targetScrollX==0.7)')
# Missing mouse-up delivery is recovered once the native pan stops.
test('sc.testDragging=true;sc.scripts.OnMouseDown(sc,"LeftButton");cursorX=650;NS.View:Tick();sc.testDragging=nil;sc.targetScrollX=0.4;NS.View:Tick();released=clock;assert(sc.targetScrollX==0.4)')
test('clock=released+5;NS.View:Tick();assert(sc.targetScrollX==0.7)')
# Shape-only quest areas receive the same cooldown without a tooltip.
test('function blob:UpdateMouseOverTooltip()return 123 end;sc.targetScrollX=0.4;NS.View:Tick();blob.UpdateMouseOverTooltip=nil;clock=clock+20;NS.View:Tick();leftArea=clock;assert(sc.targetScrollX==0.4)')
test('clock=leftArea+4.99;NS.View:Tick();assert(sc.targetScrollX==0.4)')
test('clock=leftArea+5;NS.View:Tick();assert(sc.targetScrollX==0.7)')
test('NS.View:Reset();NS.View:QueueRestore();Flush();assert(NS.char.zoom[1412]==1)')
# Naowh Forever's anonymous MapCanvas pins have pinTemplate fields, no getter,
# and a quest list or target object instead of a top-level questID.
test('nf=CreateFrame("Button");nf.GetPinTemplate=false;nf.pinTemplate="NaowhForeverQuestGiverPinTemplate";nf.quests={3252};mouseFrames={nf};GameTooltip:Hide();sc.targetScrollX=0.4;NS.View:Tick();assert(sc.targetScrollX==0.4 and NS.View:QuestHovered())')
test('nfChild=CreateFrame("Frame",nil,nf);mouseFrames={nfChild};assert(NS.View:QuestHovered())')
test('mouseFrames={};GameTooltip.owner=nf;GameTooltip:Show();assert(NS.View:QuestHovered());NS.View:Tick()')
test('GameTooltip:Hide();NS.View:Tick();leftNF=clock;clock=leftNF+4.99;NS.View:Tick();assert(sc.targetScrollX==0.4)')
test('clock=leftNF+5;sc.currentScale=4;sc.targetScale=4;NS.View:Tick();assert(sc.targetScrollX==0.7)')
test('nf.pinTemplate="NaowhForeverQuestObjectivePinTemplate";nf.quests=nil;nf.target={handIn=true,lines={{quest=42}}};mouseFrames={nf};assert(NS.View:QuestHovered())')
test('nf.pinTemplate="NaowhForeverRarePinTemplate";assert(not NS.View:QuestHovered());nf.pinTemplate=nil;nf.testName="NaowhForeverMapFrame";assert(not NS.View:QuestHovered());mouseFrames={}')
test('blob.pinTemplate="QuestBlobPinTemplate";blob.GetPinTemplate=false;mouseFrames={blob};assert(not NS.View:QuestHovered());GameTooltip.owner=blob;GameTooltip:Show();assert(NS.View:QuestHovered());GameTooltip:Hide();mouseFrames={}')
# Saved native centers survive map closing/client resets. A paused view gets a
# fresh ten seconds on reopening; an actively following view follows immediately.
test('sc.currentScale=4;sc.targetScale=4;sc.currentScrollX=0.35;sc.currentScrollY=0.45;NS.View:Capture();NS.View:DelayFollow();NS.provider:OnCanvasPanChanged();assert(NS.char.centers[1412].x==0.35 and NS.char.centers[1412].paused)')
test('WorldMapFrame:Hide();WorldMapFrame.scripts.OnHide(WorldMapFrame);sc.currentScrollX=nil;sc.currentScrollY=nil;clock=clock+100;WorldMapFrame:Show();WorldMapFrame.scripts.OnShow(WorldMapFrame);Flush();reopened=clock;assert(sc.currentScrollX==0.35 and sc.currentScrollY==0.45 and sc.currentScale==4)')
test('sc.targetScrollX=0.35;clock=reopened+9.99;NS.View:Tick();assert(sc.targetScrollX==0.35)')
test('clock=reopened+10;NS.View:Tick();assert(sc.targetScrollX==0.7)')
test('sc.currentScrollX=0.7;sc.currentScrollY=0.65;NS.provider:OnCanvasPanChanged();assert(not NS.char.centers[1412].paused);WorldMapFrame:Hide();WorldMapFrame.scripts.OnHide(WorldMapFrame);playerX=0.6;sc.currentScrollX=nil;WorldMapFrame:Show();WorldMapFrame.scripts.OnShow(WorldMapFrame);Flush();assert(sc.currentScrollX==0.6 and not NS.View:FollowPaused());playerX=nil')
# Each zone retains its own view, including when a native reset has already
# replaced the scroll values by the time the change notification is delivered.
test('sc.currentScrollX=0.35;sc.currentScrollY=0.45;NS.View:DelayFollow();NS.provider:OnCanvasPanChanged();currentMapID=1411;sc.mapID=1411;sc.currentScrollX=0.5;NS.provider:OnMapChanged();Flush();assert(NS.char.centers[1412].x==0.35);sc.currentScrollX=0.4;sc.currentScrollY=0.4;NS.View:DelayFollow();NS.provider:OnCanvasPanChanged()')
test('currentMapID=1412;sc.mapID=1412;sc.currentScrollX=0.5;NS.provider:OnMapChanged();Flush();assert(sc.currentScrollX==0.35 and NS.char.centers[1411].x==0.4 and NS.View:FollowPaused())')
# Resizing/rebuilding zoom levels in the same view keeps the remaining deadline.
test('deadline=NS.View.resumeAt;clock=clock+2;NS.View:QueueRestore();Flush();assert(NS.View.resumeAt==deadline);clock=deadline;NS.View:Tick();assert(not NS.View:FollowPaused())')
test('NS.View:SaveCenter("bad",0/0,0.5,true);assert(not NS.View:GetCenter("bad"));NS.char.centers.bad={x=2,y=0.5};assert(not NS.View:GetCenter("bad"))')
test('NS.View:RestoreFollow({paused=true});tenDeadline=NS.View.resumeAt;mouseFrames={quest};NS.View:FollowPaused();clock=clock+1;mouseFrames={};NS.View:FollowPaused();assert(NS.View.resumeAt==tenDeadline);clock=tenDeadline')
test('savedChar=NS.char;NS.char={zoom={},centers={}};assert(not NS.View:GetCenter(1412));NS.char=savedChar;assert(NS.View:GetCenter(1412).x==0.35)')

# Saved variables survive a second initialization without becoming account-wide.
test('NS.char.zoom[1412]=3;NS:Initialize();NS.View:QueueRestore();Flush();assert(NS.char.zoom[1412]==3)')
test('firstCharacter=LakoTerrainMapCharDB;LakoTerrainMapCharDB={};NS:Initialize();NS.View:QueueRestore();Flush();assert(NS.char.zoom[1412]==1 and firstCharacter.zoom[1412]==3);LakoTerrainMapCharDB=firstCharacter;NS:Initialize();NS.View:QueueRestore();Flush()')
# Dungeon/raid maps are left entirely to the native map and other addons.
test('assert(NS.Dungeons==nil and NS.Floors==nil and NS.DungeonTerrain==nil and NS.DungeonInteriors==nil and NS.DungeonFloorHints==nil and NS.MapDungeonMaps==nil)')
test('instanceID=209;playerMapID=219;currentMapID=219;sc.mapID=219;sc.currentScale=1;sc.targetScale=1;sc.currentScrollX=0.3;sc.currentScrollY=0.4;sc.targetScrollX=0.3;sc.targetScrollY=0.4;sc:CreateZoomLevels();NS.provider:OnMapChanged();Fire("ZONE_CHANGED_NEW_AREA");assert(not NS.active and not NS.toolbar:IsShown() and not NS.View:CanUseNative() and currentMapID==219)')
test('NS.View:Tick();WorldMapFrame:Hide();WorldMapFrame.scripts.OnHide(WorldMapFrame);WorldMapFrame:Show();WorldMapFrame.scripts.OnShow(WorldMapFrame);Flush();assert(sc.currentScale==1 and sc.currentScrollX==0.3 and sc.currentScrollY==0.4 and sc.targetScrollX==0.3)')
test('originalZoomLevels=sc.CreateZoomLevels;sc.CreateZoomLevels=function()error("Unsupported map must remain native")end;SlashCmdList.LAKOTERRAINMAP("off");SlashCmdList.LAKOTERRAINMAP("on");NS:RefreshZoom();Flush();sc.CreateZoomLevels=originalZoomLevels;assert(not NS.active and not NS.toolbar:IsShown())')
test('for _,event in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED","ZONE_CHANGED_INDOORS"})do Fire(event)end;assert(currentMapID==219 and sc.currentScale==1 and not NS.toolbar:IsShown())')
test('beforeResets=WorldMapFrame.resets;beforeZoomIns=WorldMapFrame.zoomIns;NS:Zoom(1);SlashCmdList.LAKOTERRAINMAP("reset");assert(WorldMapFrame.resets==beforeResets and WorldMapFrame.zoomIns==beforeZoomIns and NS.char.zoom[219]==nil)')
# Browsing an overworld map still works; returning outside restores its saved zoom.
test('instanceID=nil;playerMapID=1412;currentMapID=1412;sc.mapID=1412;sc:CreateZoomLevels();NS.provider:OnMapChanged();Fire("ZONE_CHANGED_NEW_AREA");assert(NS.active and NS.toolbar:IsShown() and NS.char.zoom[1412]==3 and sc.currentScale==3)')
# Hover every map control through the real callback, including tooltip alpha/wrap.
test('assert(NS.toolbar.point[1]=="BOTTOMRIGHT" and NS.toolbar.point[2]==WorldMapFrame.ScrollContainer and NS.toolbar.point[4]<=-48,"Leave room for the native corner button")')
for button,tip in [('options','Terrain map settings'),('minus','Zoom out'),('plus','Zoom in'),('reset','Fit the entire map')]:
    test(f'b=NS.toolbar.{button};b.scripts.OnEnter(b);assert(GameTooltip:IsShown() and GameTooltip:GetOwner()==b and GameTooltip.text:find("{tip}",1,true) and GameTooltip.textAlpha==1 and GameTooltip.textWrap);b.scripts.OnLeave(b);assert(not GameTooltip:IsShown())')
print(f'PASS: {checks} overworld view/follow regression scenarios')
