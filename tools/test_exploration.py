"""A fresh character must not inherit another character's map colors or missing dots."""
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
lua.execute('''
currentMapID=1428;playerMapID=1428
-- Real Burning Steppes art and all ten achievement criteria: the reported map.
for id,criteria in pairs(NS.MapRevealCriteria)do
    for _,criterion in pairs(criteria)do if criterion[1]==775 then artID=id;break end end
    if artID then break end
end
assert(artID and NS.MapReveal[artID])
accountCompleted=false;earnedByMe=false
function GetAchievementInfo()return 775,"Explore Burning Steppes",0,accountCompleted,0,0,0,0,0,0,0,0,earnedByMe end
function GetAchievementCriteriaInfoByID()return "Place",0,true end
SetupWorld();Fire("PLAYER_LOGIN")
pin=NS.provider.pin
function AssertFresh()
    assert(NS.db.fog and pin.regionCount==0 and pin.colorCount==0 and NS.Discovery.count==10)
    assert(pin.baseCount>0)
    for i=1,pin.baseCount do assert(pin.base[i].desaturated and pin.base[i].vertex[1]==NS.db.unexploredBrightness)end
end
function Overlay(key,files)
    local w,h,x,y=key:match("^(%d+):(%d+):(%d+):(%d+)$")
    local ids={};for id in files:gmatch("%d+")do ids[#ids+1]=tonumber(id)end
    return {textureWidth=tonumber(w),textureHeight=tonumber(h),offsetX=tonumber(x),offsetY=tonumber(y),fileDataIDs=ids}
end
''')
checks=0
def test(code):
    global checks
    lua.execute(code);checks+=1

# Criteria alone used to add all ten regions, even though the live map was empty.
test('AssertFresh()')
test('accountCompleted=true;earnedByMe=false;Fire("ACHIEVEMENT_EARNED");AssertFresh()')
test('earnedByMe=true;Fire("ACHIEVEMENT_EARNED");AssertFresh()')
test('for _,event in ipairs({"CRITERIA_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD"})do Fire(event);AssertFresh()end')
# Only actually explored overlays add full-color fragments; the rest stays gray.
test('native={};for key,files in pairs(NS.MapReveal[artID])do native[#native+1]=Overlay(key,files)end;assert(#native==10);explored[1428]={native[1]};Fire("MAP_EXPLORATION_UPDATED");assert(pin.regionCount==1 and pin.colorCount>0 and NS.Discovery.count>0);for i=1,pin.baseCount do assert(pin.base[i].desaturated)end')
test('explored[1428]=native;Fire("MAP_EXPLORATION_UPDATED");assert(pin.regionCount==10 and pin.colorCount>0 and NS.Discovery.count==0)')
# Switching to an empty character clears pooled color textures as well as counts.
test('oldColors=pin.colorCount;oldChar=LakoTerrainMapCharDB;LakoTerrainMapCharDB={};explored[1428]={};NS:Initialize();NS:Refresh();Flush();AssertFresh();for i=1,oldColors do assert(not pin.colors[i]:IsShown() and not pin.colors[i].ltmMask)end')
test('explored[1428]={native[1]};native[1].isShownByMouseOver=true;Fire("MAP_EXPLORATION_UPDATED");AssertFresh();native[1].isShownByMouseOver=nil;explored[1428]={}')
# A temporarily missing API response must not fall back to account achievements.
test('liveAPI=C_MapExplorationInfo.GetExploredMapTextures;C_MapExplorationInfo.GetExploredMapTextures=function()return nil end;NS:Refresh();Flush();AssertFresh()')
test('C_MapExplorationInfo.GetExploredMapTextures=function()error("map data pending")end;NS:Refresh();Flush();AssertFresh();C_MapExplorationInfo.GetExploredMapTextures=liveAPI')
# Other UI suites paint unexplored parchment on this shared native layer.
test('externalReveal=CreateFrame("Frame",nil,WorldMapFrame:GetCanvas());externalReveal:SetFrameLevel(WorldMapFrame:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_MAP_EXPLORATION"));externalReveal:CreateTexture():SetColorTexture(1,1,1,1);assert(pin.level>externalReveal.level);AssertFresh()')
test('manager=WorldMapFrame:GetPinFrameLevelsManager();assert(pin.level<manager:GetValidFrameLevel("PIN_FRAME_LEVEL_QUEST_BLOB"));for dot in WorldMapFrame:EnumeratePinsByTemplate("LakoTerrainMapDiscoveryPinTemplate")do assert(dot.level>pin.level)end')
# The explicit fog toggle still works without hiding unvisited destinations.
test('SlashCmdList.LAKOTERRAINMAP("fog");Flush();assert(not NS.db.fog and pin.colorCount==0 and NS.Discovery.count==10);for i=1,pin.baseCount do assert(not pin.base[i].desaturated and pin.base[i].vertex[1]==1)end;SlashCmdList.LAKOTERRAINMAP("fog");Flush();AssertFresh()')
test('currentMapID=219;WorldMapFrame.ScrollContainer.mapID=219;NS.provider:OnMapChanged();Flush();assert(not pin:IsShown() and externalReveal:IsShown())')
test('currentMapID=1428;WorldMapFrame.ScrollContainer.mapID=1428;NS.provider:OnMapChanged();Flush();AssertFresh()')
print(f'PASS: {checks} fresh-character exploration/overlay regression scenarios')
