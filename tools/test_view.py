"""Behavioral regression checks for remembered views, following and dungeon transitions."""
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
# Dungeon overlays open inside the normal M window, retain floor-specific zoom and
# hide the arrow when the client has no usable position data.
test('instanceID=36;instanceName="Deadmines";hidePosition=true;Fire("ZONE_CHANGED_NEW_AREA");assert(NS.Dungeons.active and #NS.Dungeons.floors==3 and NS.Dungeons.floors[NS.Dungeons.floorIndex].terrain and not NS.active)')
test('NS.Dungeons:SelectFloor(1);assert(not NS.Dungeons.floors[NS.Dungeons.floorIndex].terrain)')
test('NS.Dungeons:Zoom(2);assert(NS.char.zoom["D:36:1"]==1.5625)')
test('NS.Dungeons:SelectFloor(2);assert(NS.Dungeons.zoom==1);NS.Dungeons:Zoom(1);NS.Dungeons:SelectFloor(1);assert(NS.Dungeons.zoom==1.5625)')
test('NS.Dungeons:Tick(0.1);assert(not NS.Dungeons.arrow:IsShown())')
test('NS.Dungeons:Refresh(true);assert(NS.Dungeons.zoom==1.5625)')
# Supply coordinates only to exercise dungeon follow timing, independently of
# the real client's usual lack of instance coordinates.
test('d=NS.Dungeons;originalPosition=d.Position;function d:Position()return 0.6,0.6 end;d.zoom=4;d:Layout();d:Tick(0.1);assert(d.cx==0.6)')
test('cursorX=501;cursorY=334;d.frame.scripts.OnMouseDown(d.frame,"LeftButton");cursorX=600;d:Tick(0.1);clock=clock+20;d.frame.scripts.OnMouseUp(d.frame,"LeftButton");released=clock;panX=d.cx;d:Tick(0.1);assert(d.cx==panX and panX~=0.6)')
test('clock=released+4.99;d:Tick(0.1);assert(d.cx==panX)')
test('clock=released+5;d:Tick(0.1);assert(d.cx==0.6)')
test('d.cx=0.4;d.frame.scripts.OnMouseDown(d.frame,"LeftButton");d.frame.scripts.OnMouseUp(d.frame,"LeftButton");d:Tick(0.1);assert(d.cx==0.6)')
test('d.cx=0.4;d:Zoom(1);d:Tick(0.1);assert(d.cx==0.6)')
test('mouseFrames={quest};d.cx=0.4;d:Tick(0.1);assert(d.cx==0.4);clock=clock+20;mouseFrames={};d:Tick(0.1);leftQuest=clock;assert(d.cx==0.4)')
test('clock=leftQuest+4.99;d:Tick(0.1);assert(d.cx==0.4)')
test('clock=leftQuest+5;d:Tick(0.1);assert(d.cx==0.6);d.Position=originalPosition;d.zoom=1.5625')

# Dungeon center/follow state is saved separately for each floor, too.
test('d.Position=function()return 0.6,0.6 end;d.zoom=4;d.cx=0.35;d.cy=0.45;NS.View:DelayFollow();d:Layout();assert(NS.char.centers["D:36:1"].x==0.35 and NS.char.centers["D:36:1"].paused)')
test('d:SelectFloor(2);d:SelectFloor(1);reopened=clock;assert(d.cx==0.35 and d.cy==0.45 and d.zoom==4)')
test('clock=reopened+9.99;d:Tick(0.1);assert(d.cx==0.35)')
test('clock=reopened+10;d:Tick(0.1);assert(d.cx==0.6)')
test('d:SaveView();assert(not NS.char.centers["D:36:1"].paused);d:SelectFloor(2);d:SelectFloor(1);assert(d.cx==0.6 and not NS.View:FollowPaused())')
test('d.cx=0.4;NS.View:DelayFollow();d:SaveView();WorldMapFrame:Hide();WorldMapFrame.scripts.OnHide(WorldMapFrame);clock=clock+100;WorldMapFrame:Show();WorldMapFrame.scripts.OnShow(WorldMapFrame);Flush();reopened=clock;assert(d.cx==0.4 and NS.View:FollowPaused());clock=reopened+10;d:Tick(0.1);assert(d.cx==0.6);d.Position=originalPosition')
test('hidePosition=true;d.cx=0.4;d.cy=0.45;NS.View:DelayFollow();d:SaveView();d:RestoreView();d:Layout();assert(d.cx==0.4 and d.cy==0.45 and NS.View:FollowPaused());clock=NS.View.resumeAt;d:Tick(0.1);assert(d.cx==0.4)')
test('SlashCmdList.LAKOTERRAINMAP("off");Flush();assert(not NS.Dungeons.active);SlashCmdList.LAKOTERRAINMAP("on");Flush();assert(NS.Dungeons.active)')
test('NS.Dungeons.zoom=12;NS.db.maxZoom=4;NS:RefreshZoom();assert(NS.Dungeons.zoom==4);NS.db.maxZoom=8')
test('instanceID=nil;hidePosition=nil;Fire("ZONE_CHANGED_NEW_AREA");assert(not NS.Dungeons.active and NS.active and NS.char.zoom[1412]==3, tostring(NS.Dungeons.active).."/"..tostring(NS.active).."/"..tostring(NS.char.zoom[1412]))')
test('instanceID=2999;Fire("ZONE_CHANGED_NEW_AREA");assert(NS.Dungeons.active and NS.Dungeons.floors[1].terrain)')
test('NS.Dungeons.dismissed=true;NS.Dungeons:Hide();NS.Dungeons:Refresh();assert(not NS.Dungeons.active);NS.Dungeons:Refresh(true);assert(NS.Dungeons.active)')
test('NS.char.dungeonFloors[209]=1;NS.char.zoom["D:209:1"]=1;instanceID=209;instanceName="Zul Farrak";hidePosition=true;Fire("ZONE_CHANGED_NEW_AREA");assert(NS.Dungeons.active and NS.Dungeons.floors[NS.Dungeons.floorIndex].terrain and NS.Dungeons:Key()=="D:209:T" and #NS.Dungeons.records==21)')
test('d=NS.Dungeons;for _,r in ipairs(d.records)do assert(r.file>=209802 and r.file<=209822 and r.file~=449820)end;assert(d.mapWidth==1536 and d.mapHeight==3584 and d.artwork:IsShown())')
test('d:Zoom(2);terrainZoom=d.zoom;d.cx=0.4;d.cy=0.4;NS.View:DelayFollow();d:Layout();terrainX=d.cx;d:ToggleArtwork();assert(d.floorIndex==1 and d:Key()=="D:209:1" and d.records[1].file==449820 and d.zoom==1)')
test('d:Zoom(1);floorZoom=d.zoom;d:ToggleArtwork();assert(d:Key()=="D:209:T" and d.zoom==terrainZoom and d.cx==terrainX)')
test('d:Hide();d.instanceID=nil;d:Refresh(true);assert(d:Key()=="D:209:T" and d.zoom==terrainZoom);d:ToggleArtwork();d:Hide();d.instanceID=nil;d:Refresh(true);assert(d:Key()=="D:209:1" and d.zoom==floorZoom)')
# A dungeon lacking a classic map still opens a terrain overview.
test('instanceID=2784;instanceName="Demon Fall Canyon";Fire("ZONE_CHANGED_NEW_AREA");assert(d.active and d.floors[1].terrain and #d.records==9 and not d.artwork:IsShown());d:Tick(0.1);assert(not d.arrow:IsShown())')
# Terrain-only v0.1.5 saves migrate without changing their zoom/position.
test('NS.char.zoom["D:2959:1"]=3;NS.char.centers["D:2959:1"]={x=0.4,y=0.45,paused=true};instanceID=2959;Fire("ZONE_CHANGED_NEW_AREA");assert(d:Key()=="D:2959:T" and d.zoom==3 and d.cx==0.4 and d.cy==0.45)')
# Existing interior-only maps retain their original floor artwork and keys.
test('instanceID=43;instanceName="Wailing Caverns";Fire("ZONE_CHANGED_NEW_AREA");assert(d.active and not d.floors[1].terrain and d:Key()=="D:43:1" and not d.artwork:IsShown())')
# Validate all terrain extents and that no tile references fall outside the view.
test('terrainCount=0;for id,terrain in pairs(NS.DungeonTerrain)do terrainCount=terrainCount+1;local floors=d:BuildFloors(id);local f=floors[#floors];assert(f.terrain and f.right>f.left and f.bottom>f.top);for key,file in pairs(f.terrain)do assert(file>0 and math.floor(key/64)>=f.left and math.floor(key/64)<f.right and key%64>=f.top and key%64<f.bottom)end end;assert(terrainCount==33)')
test('instanceID=999999;Fire("ZONE_CHANGED_NEW_AREA");assert(not NS.Dungeons.active)')
test('for id,floors in pairs(NS.MapDungeonMaps)do assert(#floors>0);for _,floor in ipairs(floors)do assert(#floor.tiles==12)end end')
print(f'PASS: {checks} view/follow/dungeon regression scenarios')
