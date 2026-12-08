"""UI-addon API contracts: EUI priority, Naowh buttons, native fallback and callbacks."""
import pathlib
from lupa.lua51 import LuaRuntime

ROOT=pathlib.Path(__file__).resolve().parents[1]
checks=0

# Contract doubles for APIs read in EllesmereUI/SKINNING_API.md and
# NaowhForever/Core/Core.lua. No third-party implementation is bundled.
PROVIDERS='''
nfCalls,euiRegistrations,euiCalls=0,0,0
function InstallNaowh()
    NaowhForever={}
    function NaowhForever.Button(parent,text,w,h,click)
        nfCalls=nfCalls+1
        local b=CreateFrame("Button",nil,parent)
        b:SetSize(w,h);b.label=b:CreateFontString();b.label:SetText(text)
        b.nf=true;b:SetScript("OnClick",click)
        b:SetScript("OnEnter",function(self)self.themeHover=true end)
        b:SetScript("OnLeave",function(self)self.themeHover=false end)
        b.SetText=function()error("Naowh uses its own label")end
        return b
    end
end
function InstallEUI(deferred,off,minimal)
    local S={}
    function S.Button(b)
        euiCalls=euiCalls+1;b.eui=true
        if euiWide and b.text=="Terrain"then b:SetWidth(96)end
        b:HookScript("OnEnter",function(self)self.themeHover=true end)
        b:HookScript("OnLeave",function(self)self.themeHover=false end)
    end
    if not minimal then
        function S.StateButtonLabel(b)b.stateLabel=true end
        function S.Font(label)label.euiFont=true end
    end
    EllesmereUI={RegisterSkin=function(name,callback)
        assert(name=="LakoTerrainMap");euiRegistrations=euiRegistrations+1
        skinCallback=function()callback(S)end
        if not deferred and not off then skinCallback()end
    end}
end
function ExerciseToolbar(mode)
    local bar=NS.toolbar
    assert(bar.point[4]<=-48)
    local x=0
    for _,key in ipairs({"options","minus","plus","reset"})do
        local b=bar[key]
        assert(b.point[4]==x);x=x+b:GetWidth()+4
        assert(b:GetHeight()==22)
        assert(mode~="eui" or b.eui)
        assert(mode~="naowh" or b.nf)
        assert(mode~="blizzard" or b.template=="UIPanelButtonTemplate")
        b.scripts.OnEnter(b)
        assert(GameTooltip:IsShown() and GameTooltip:GetOwner()==b and GameTooltip.textAlpha==1)
        if mode~="blizzard"then assert(b.themeHover)end
        b.scripts.OnLeave(b)
        assert(not GameTooltip:IsShown() and not b.themeHover)
    end
    assert(bar:GetWidth()==x-4)
    local zooms,options,resets={},0,0
    NS.Zoom=function(_,delta)zooms[#zooms+1]=delta end
    NS.ShowOptions=function()options=options+1 end
    NS.ResetView=function()resets=resets+1 end
    for _,key in ipairs({"options","minus","plus","reset"})do bar[key].scripts.OnClick(bar[key])end
    assert(options==1 and resets==1 and zooms[1]==-1 and zooms[2]==1)
    NS.db.enabled=false;NS:UpdateToolbar()
    assert(not bar.minus.enabled and not bar.plus.enabled and not bar.reset.enabled)
    NS.db.enabled=true;NS:UpdateToolbar()
    assert(bar.minus.enabled and bar.plus.enabled and bar.reset.enabled)
    NS:Refresh();NS:Refresh();NS:Refresh();Flush()
    assert(euiRegistrations<=1)
end
'''

def test(setup,verify):
    global checks
    lua=LuaRuntime(unpack_returned_tuples=True)
    load=lua.eval('function(s,n)return assert(loadstring(s,n))end')
    for name in ['wow.lua','native.lua']:
        load((ROOT/'tools/tests'/name).read_text(),name)()
    lua.execute(PROVIDERS)
    lua.execute(setup)
    ns=lua.table()
    for name in (ROOT/'LakoTerrainMap/LakoTerrainMap.toc').read_text().splitlines():
        if name.endswith('.lua'):load((ROOT/'LakoTerrainMap'/name).read_text(),name)('LakoTerrainMap',ns)
    lua.globals().NS=ns
    lua.execute('SetupWorld(); Fire("PLAYER_LOGIN")')
    lua.execute(verify)
    checks+=1

test('', 'ExerciseToolbar("blizzard");assert(nfCalls==0 and euiRegistrations==0)')
test('InstallNaowh()', 'ExerciseToolbar("naowh");assert(nfCalls==4 and euiRegistrations==0)')
test('InstallEUI()', 'ExerciseToolbar("eui");assert(euiRegistrations==1 and euiCalls==4);for _,key in ipairs({"options","minus","plus","reset"})do local b=NS.toolbar[key];assert(b.stateLabel and b:GetFontString().euiFont)end')
test('InstallNaowh();InstallEUI()', 'ExerciseToolbar("eui");assert(nfCalls==0 and euiCalls==4)')
test('InstallEUI(true)', 'assert(euiCalls==0);skinCallback();ExerciseToolbar("eui");assert(euiCalls==4)')
test('InstallNaowh();InstallEUI(true)', 'assert(nfCalls==0);skinCallback();ExerciseToolbar("eui");assert(euiCalls==4)')
test('InstallNaowh();InstallEUI(false,true)', 'ExerciseToolbar("blizzard");assert(nfCalls==0 and euiCalls==0 and euiRegistrations==1)')
test('NaowhForever={}', 'ExerciseToolbar("blizzard")')
test('InstallNaowh();EllesmereUI={}', 'ExerciseToolbar("naowh");assert(nfCalls==4)')
test('InstallEUI(false,false,true)', 'ExerciseToolbar("eui");assert(euiCalls==4)')
test('', 'InstallEUI();Fire("ADDON_LOADED");ExerciseToolbar("eui");assert(euiCalls==4 and euiRegistrations==1)')
test('NaowhForever={Button=true};EllesmereUI={RegisterSkin=true}', 'ExerciseToolbar("blizzard")')
test('InstallNaowh();local factory=NaowhForever.Button;NaowhForever.Button=function(...)local b=factory(...);if b.label.text=="Reset"then b:SetWidth(90)end;return b end', 'ExerciseToolbar("naowh");assert(NS.toolbar:GetWidth()==214)')
test('InstallEUI();euiWide=true', 'ExerciseToolbar("eui");assert(NS.toolbar:GetWidth()==206)')
test('InstallNaowh()', 'NS.toolbar.options:SetWidth(100);NS.toolbar.options.scripts.OnSizeChanged(NS.toolbar.options);ExerciseToolbar("naowh");assert(NS.toolbar:GetWidth()==210)')
print(f'PASS: {checks} EUI/Naowh/native toolbar integration scenarios')
