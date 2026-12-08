"""Validate addon syntax, TOC dependencies and exploration geometry before release."""
import pathlib,sys,subprocess,xml.etree.ElementTree as ET
from lupa.lua51 import LuaRuntime

ROOT=pathlib.Path(__file__).resolve().parents[1]
addon=ROOT/'LakoTerrainMap'
lua=LuaRuntime(unpack_returned_tuples=True)
compile_lua=lua.eval('function(s,n)return assert(loadstring(s,n))end')
for path in addon.glob('*.lua'):compile_lua(path.read_text(),'@'+path.name)
ET.parse(addon/'Templates.xml')
for toc in addon.glob('*.toc'):
    for line in toc.read_text().splitlines():
        if line.strip() and not line.startswith('#'):assert (addon/line.strip().replace('\\','/')).exists(),line
ns=lua.table()
for name in ['Data.lua','Geometry.lua','Art.lua','Exploration.lua']:
    compile_lua((addon/name).read_text(),name)('LakoTerrainMap',ns)
lua.execute('C_Map={GetMapRectOnMap=function()return 0.25,0.45,0.30,0.45 end}')
supported=list(ns.Art.maps.keys())+[mid for mid,_ in ns.Data.zones.items() if ns.Art.Supports(ns.Art,mid)]
assert len(supported)==50
for mid in supported:
    tiles=ns.Art.GetTiles(ns.Art,mid)
    assert len(tiles)>0,mid
    for _,tile in tiles.items():
        assert 0<=tile.x0<tile.x1<=1 and 0<=tile.y0<tile.y1<=1
        assert 0<=tile.u0<tile.u1<=1 and 0<=tile.v0<tile.v1<=1
lua.globals().NS=ns
lua.execute('''
C_Map={GetMapArtID=function()return 99999 end}
C_MapExplorationInfo={GetExploredMapTextures=function()return {}end}
NS.MapReveal={[99999]={["100:100:100:100"]="1234"}}
NS.MapRevealCriteria={[99999]={["100:100:100:100"]={1,2}}}
function GetAchievementInfo()return 1,"Explore",0,true,0,0,0,0,0,0,0,0,false end
function GetAchievementCriteriaInfoByID()return "Place",0,true end
assert(#NS.Exploration.GetRegions(1412)==0,"Another character's achievement must not reveal this map")
function GetAchievementInfo()return 1,"Explore",0,false end
assert(#NS.Exploration.GetRegions(1412)==0,"Achievement criteria alone must never reveal map terrain")
''')
print('Lua 5.1 syntax, XML, TOC paths, 50 replacement-art map IDs and personal exploration checks passed')
subprocess.run([sys.executable,str(ROOT/'tools/test_view.py')],check=True)
subprocess.run([sys.executable,str(ROOT/'tools/test_discovery.py')],check=True)
subprocess.run([sys.executable,str(ROOT/'tools/test_ui.py')],check=True)
subprocess.run([sys.executable,str(ROOT/'tools/test_exploration.py')],check=True)
subprocess.run([sys.executable,str(ROOT/'tools/test_art.py')],check=True)
