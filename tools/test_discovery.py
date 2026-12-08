"""Exercise discovery destinations, character progress and the native pin lifecycle."""
import pathlib
from lupa.lua51 import LuaRuntime

ROOT=pathlib.Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
load=lua.eval('function(s,n)return assert(loadstring(s,n))end')
for name in ['wow.lua','native.lua']:
    load((ROOT/'tools/tests'/name).read_text(),name)()
ns=lua.table()
for name in (ROOT/'LakoTerrainMap/LakoTerrainMap.toc').read_text().splitlines():
    if name.endswith('.lua'):load((ROOT/'LakoTerrainMap'/name).read_text(),name)('LakoTerrainMap',ns)
lua.globals().NS=ns
lua.execute('SetupWorld(); Fire("PLAYER_LOGIN"); D=NS.Discovery; T="LakoTerrainMapDiscoveryPinTemplate"')
checks=0
def test(code):
    global checks
    lua.execute(code);checks+=1

# Only generated overworld destinations, including actual exploration ground coordinates.
test('''local zones,total=0,0
for id,z in pairs(NS.DiscoveryData)do
    assert(NS.Data.zones[id]);zones=zones+1
    for _,p in ipairs(z.points)do
        total=total+1;assert(#p[2]>0 and p[3]>=0 and p[3]<=1 and p[4]>=0 and p[4]<=1)
    end
end
assert(zones==43 and total==549 and not NS.DiscoveryData[219])''')
test('assert(NS.db.discovery and D.count==14); pool=WorldMapFrame.pinPools[T]; assert(#pool.items==14)')
test('p=NS.DiscoveryData[1412].points[1];assert(p[1]=="121:136:458:389" and p[3]==0.5193 and p[4]==0.6866)')
test('dot=pool.items[1];assert(dot.normalizedX==0.5193 and dot.normalizedY==0.6866 and dot.w==10 and dot.dot.w==7 and dot.dot.vertex[1]==1)')
test('assert(dot.level>NS.provider.pin.level and dot.ignoreGlobalPinScale and dot.passthrough[1]=="LeftButton" and dot.passthrough[2]=="RightButton")')
test('manager=WorldMapFrame:GetPinFrameLevelsManager();assert(manager:GetValidFrameLevel("PIN_FRAME_LEVEL_DEFAULT")<NS.provider.pin.level);for _,pin in ipairs(pool.items)do assert(pin.level>manager:GetValidFrameLevel("PIN_FRAME_LEVEL_QUEST_BLOB"))end')
test('for _,scale in ipairs({1,2,8,12})do WorldMapFrame.ScrollContainer.currentScale=scale;dot:ApplyCurrentScale();assert(dot.w*dot.scale*scale==10)end')
test('local created=pool.created;D:Refresh();D:Refresh();assert(pool.created==created and pool.items[1]==dot)')

# Exact overlays, resized art, hover-only overlays, and ground exploration.
test('explored[1412]={{textureWidth=121,textureHeight=136,offsetX=458,offsetY=389}};Fire("MAP_EXPLORATION_UPDATED");assert(D.count==13)')
test('explored[1412][1].isShownByMouseOver=true;Fire("MAP_EXPLORATION_UPDATED");assert(D.count==14)')
test('explored[1412]={{textureWidth=200,textureHeight=200,offsetX=460,offsetY=386}};Fire("MAP_EXPLORATION_UPDATED");assert(D.count==13)')
test('explored[1412][1].offsetX=480;Fire("MAP_EXPLORATION_UPDATED");assert(D.count==14)')
test('explored[1412]={};function CreateVector2D(x,y)return {x=x,y=y}end;function C_MapExplorationInfo.GetExploredAreaIDsAtPosition(id,at)if at.x==p[3] and at.y==p[4]then return {p[2][1]}end return {}end;Fire("MAP_EXPLORATION_UPDATED");assert(D.count==13)')
test('function C_MapExplorationInfo.GetExploredAreaIDsAtPosition()return {999999}end;D:Refresh();assert(D.count==14)')
test('function C_MapExplorationInfo.GetExploredAreaIDsAtPosition()error("not available")end;D:Refresh();assert(D.count==14);C_MapExplorationInfo.GetExploredAreaIDsAtPosition=nil')

# Account-wide achievements never hide this character's unfinished exploration.
test('function GetAchievementInfo()return 736,"Explore Mulgore",0,true,0,0,0,0,0,0,0,0,false end;Fire("ACHIEVEMENT_EARNED");assert(D.count==14)')
test('function GetAchievementInfo()return 736,"Explore Mulgore",0,true,0,0,0,0,0,0,0,0,true end;Fire("ACHIEVEMENT_EARNED");assert(D.count==14 and #pool.items==14)')
test('function GetAchievementInfo()return 736,"Explore Mulgore",0,false end;Fire("ACHIEVEMENT_EARNED");assert(D.count==14 and pool.created==14)')
test('function GetAchievementInfo()return 736,"Explore Mulgore",0,true end;D:Refresh();assert(D.count==14);GetAchievementInfo=nil')

# Discovery refreshes independently of fog shading, including criterion-only updates.
test('NS.db.fog=false;NS:Refresh();Flush();explored[1412]={{textureWidth=121,textureHeight=136,offsetX=458,offsetY=389}};Fire("CRITERIA_UPDATE");assert(D.count==13 and NS.provider.pin.colorCount==0)')
test('explored[1412]={};Fire("CRITERIA_UPDATE");assert(D.count==14)')
test('SlashCmdList.LAKOTERRAINMAP("dots");Flush();assert(not NS.db.discovery and D.count==0 and #pool.items==0);SlashCmdList.LAKOTERRAINMAP("dots");Flush();assert(D.count==14 and pool.created==14)')
test('NS:ShowOptions();assert(NS.options.discovery:GetChecked());NS.options.discovery:SetChecked(false);NS.options.discovery.scripts.OnClick(NS.options.discovery);Flush();assert(not NS.db.discovery and D.count==0);NS.options:Hide();SlashCmdList.LAKOTERRAINMAP("dots");Flush()')

# Tooltip inspection has the same five-second follow pause without becoming a quest pin.
test('dot=pool.items[1];function C_Map.GetAreaInfo()return "Test area" end;dot:OnMouseEnter();assert(D:IsHovered() and NS.View:FollowPaused() and GameTooltip:GetOwner()==dot and GameTooltip.text=="Test area" and not dot.questID and not NS.View:IsQuestFrame(dot))')
test('clock=100;dot:OnMouseLeave();assert(not D:IsHovered() and not GameTooltip:IsShown() and NS.View:FollowPaused());clock=104.99;assert(NS.View:FollowPaused());clock=105;assert(not NS.View:FollowPaused())')
test('dot:OnMouseEnter();SlashCmdList.LAKOTERRAINMAP("dots");Flush();assert(not D:IsHovered() and not GameTooltip:IsShown());SlashCmdList.LAKOTERRAINMAP("dots");Flush()')
test('dot=pool.items[1];dot:OnMouseEnter();NS.provider:OnHide();assert(D.count==0 and not D:IsHovered() and not GameTooltip:IsShown());NS.provider:OnShow();Flush();assert(D.count==14)')

# Native pool reuse, combat deferral, global alpha, settings and map boundaries.
test('NS.db.discovery=false;D:Refresh();inCombat=true;NS.db.discovery=true;D:Refresh();assert(D.count==14);inCombat=false;Fire("PLAYER_REGEN_ENABLED");assert(pool.items[1].passthrough[1]=="LeftButton")')
test('local old=WorldMapFrame.GetGlobalAlpha;function WorldMapFrame:GetGlobalAlpha()return 0.4 end;NS.provider:OnGlobalAlphaChanged();for _,pin in ipairs(pool.items)do assert(pin.alpha==0.4)end;WorldMapFrame.GetGlobalAlpha=old')
test('SlashCmdList.LAKOTERRAINMAP("off");Flush();assert(D.count==0);SlashCmdList.LAKOTERRAINMAP("on");Flush();assert(D.count==14)')
test('loaded.OpenMap=true;NS:Refresh();Flush();assert(D.count==0);loaded.OpenMap=nil;NS:Refresh();Flush();assert(D.count==14)')
test('currentMapID=1411;WorldMapFrame.ScrollContainer.mapID=1411;NS.provider:OnMapChanged();Flush();assert(D.count==11 and #pool.items==11);for _,pin in ipairs(pool.items)do assert(pin.mapID==1411)end')
test('currentMapID=219;WorldMapFrame.ScrollContainer.mapID=219;NS.provider:OnMapChanged();Flush();assert(D.count==0 and #pool.items==0 and not NS.toolbar:IsShown())')
test('currentMapID=1412;WorldMapFrame.ScrollContainer.mapID=1412;NS.provider:OnMapChanged();Flush();assert(D.count==14 and pool.created==14)')
# The reported partly explored Dun Morogh map must have visible remaining dots.
test('currentMapID=1426;WorldMapFrame.ScrollContainer.mapID=1426;local p=NS.DiscoveryData[1426].points[1];local w,h,x,y=p[1]:match("^(%d+):(%d+):(%d+):(%d+)$");explored[1426]={{textureWidth=tonumber(w),textureHeight=tonumber(h),offsetX=tonumber(x),offsetY=tonumber(y)}};NS.provider:OnMapChanged();Flush();assert(D.count==17);for _,pin in ipairs(pool.items)do assert(pin.mapID==1426 and pin.level>NS.provider.pin.level)end')
print(f'PASS: {checks} discovery-marker regression scenarios (549 destinations, 43 zones)')
