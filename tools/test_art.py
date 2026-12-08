"""Replacement artwork: exact source tiles, native coordinate crops and map lifecycle."""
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
lua.execute('A=NS.Art;defaultRect=C_Map.GetMapRectOnMap')
checks=0
def test(code):
    global checks
    lua.execute(code);checks+=1

test('for _,id in ipairs({947,1414,1415})do local tiles=A:GetTiles(id);assert(#tiles==704);local area=0;for _,t in ipairs(tiles)do area=area+(t.x1-t.x0)*(t.y1-t.y0);assert(t.file:find("HD",1,true) and not t.inst and not t.key)end;assert(math.abs(area-1)<0.000001)end')
test('for _,id in ipairs({947,1414,1415})do local t=A:GetTiles(id)[704];assert(t.x1==1 and t.y1==1 and t.u1==1 and t.v1==85/256 and t.y0==5376/5461)end')
test('A.cache={};function C_Map.GetMapRectOnMap(id,parent)seenParent=parent;return 256/8192,512/8192,512/5461,768/5461 end;t=A:GetTiles(1412);assert(seenParent==1414 and #t==1 and t[1].file=="KalimdorHD\\\\kalimdorhd66.blp" and t[1].x0==0 and t[1].y0==0 and t[1].x1==1 and t[1].y1==1 and t[1].u0==0 and t[1].v1==1)')
test('t=A:GetTiles(1428);assert(seenParent==1415 and t[1].file=="EasternKingdomsHD\\\\easternkingdomshd66.blp")')
test('A.cache={};function C_Map.GetMapRectOnMap()return 128/8192,384/8192,128/5461,384/5461 end;t=A:GetTiles(1412);assert(#t==4 and t[1].x0==0 and t[1].x1==0.5 and t[1].u0==0.5 and t[1].v0==0.5 and t[4].u1==0.5 and t[4].v1==0.5)')
test('A.cache={};function C_Map.GetMapRectOnMap()return -128/8192,128/8192,0,256/5461 end;t=A:GetTiles(1412);assert(#t==1 and t[1].x0==0.5 and t[1].x1==1 and t[1].u0==0)')
test('A.cache={};function C_Map.GetMapRectOnMap()return 2,3,2,3 end;assert(not A:GetTiles(1412))')
test('function C_Map.GetMapRectOnMap()return 0.5,0.5,0,1 end;assert(not A:GetTiles(1412));function C_Map.GetMapRectOnMap()return 0/0,1,0,1 end;assert(not A:GetTiles(1412))')
test('function C_Map.GetMapRectOnMap()error("map data unavailable")end;assert(not A:GetTiles(1412))')
test('C_Map.GetMapRectOnMap=nil;assert(not A:GetTiles(1412) and #A:GetTiles(947)==704);C_Map.GetMapRectOnMap=defaultRect')
test('A.cache={};SetupWorld();Fire("PLAYER_LOGIN");pin=NS.provider.pin;assert(NS.active and pin.baseCount>0);for i=1,pin.baseCount do assert(pin.base[i].texture:find("Art\\\\KalimdorHD",1,true) and pin.base[i].desaturated)end')
test('explored[1412]={{textureWidth=121,textureHeight=136,offsetX=458,offsetY=389,fileDataIDs={7938961}}};Fire("MAP_EXPLORATION_UPDATED");assert(pin.colorCount>0 and NS.Discovery.count==13);for i=1,pin.colorCount do assert(pin.colors[i].texture:find("Art\\\\KalimdorHD",1,true) and pin.colors[i].ltmMask)end')
test('currentMapID=947;WorldMapFrame.ScrollContainer.mapID=947;NS.provider:OnMapChanged();Flush();assert(NS.active and pin.baseCount==704 and pin.colorCount==0 and NS.Discovery.count==0);for i=1,pin.baseCount do assert(not pin.base[i].desaturated and pin.base[i].texture:find("AzerothHD",1,true))end')
test('currentMapID=1412;WorldMapFrame.ScrollContainer.mapID=1412;NS.provider:OnMapChanged();Flush();assert(NS.active and pin.colorCount>0 and NS.Discovery.count==13)')
test('for _,id in ipairs({2521,2665,219,1455,1458})do assert(not A:Supports(id) and not NS:CanDraw(id))end')
test('currentMapID=2521;WorldMapFrame.ScrollContainer.mapID=2521;NS.provider:OnMapChanged();Flush();assert(not NS.active and not pin:IsShown() and not NS.toolbar:IsShown())')
test('currentMapID=1414;WorldMapFrame.ScrollContainer.mapID=1414;WorldMapFrame.ScrollContainer:CreateZoomLevels();NS.provider:OnMapChanged();Flush();WorldMapFrame.ScrollContainer.currentScale=3;WorldMapFrame.ScrollContainer.targetScale=3;NS.View:Capture();assert(NS.char.zoom[1414]==3);currentMapID=1415;WorldMapFrame.ScrollContainer.mapID=1415;NS.provider:OnMapChanged();Flush();currentMapID=1414;WorldMapFrame.ScrollContainer.mapID=1414;NS.provider:OnMapChanged();Flush();assert(WorldMapFrame.ScrollContainer.currentScale==3)')
test('A.cache={};calls=0;function C_Map.GetMapRectOnMap(...)calls=calls+1;return defaultRect(...)end;local first=A:GetTiles(1412);assert(first==A:GetTiles(1412) and calls==1)')
test('local t=A:GetTiles(1412)[1];local u0,u1,v0,v1=NS.Geometry.Crop(t,t.x0,t.y0,(t.x0+t.x1)/2,(t.y0+t.y1)/2);assert(math.abs(u1-(t.u0+t.u1)/2)<0.000001 and math.abs(v1-(t.v0+t.v1)/2)<0.000001)')
test('NS.db.enabled=false;NS:Refresh();Flush();assert(not NS.active);NS.db.enabled=true;NS:Refresh();Flush();assert(NS.active and pin.baseCount==704)')
print(f'PASS: {checks} replacement-art crop/render regression scenarios')
