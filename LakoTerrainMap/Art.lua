local _, ns = ...
local A={cache={}}
ns.Art=A

-- The uploaded HFWM Art 2.0.0 pack: 32 x 22 BLPs per 8192 x 5461 map.
-- Only these source images are shipped. Individual zones crop their own
-- rectangle from the continent art using the game's map-coordinate transform.
A.maps={
    [947]={name="Azeroth",path="AzerothHD\\azerothhd"},
    [1414]={name="Kalimdor",path="KalimdorHD\\kalimdorhd"},
    [1415]={name="Eastern Kingdoms",path="EasternKingdomsHD\\easternkingdomshd"},
}
local WIDTH,HEIGHT,TILE,COLS=8192,5461,256,32

function A:Supports(mapID)
    local zone=ns.Data.zones[mapID]
    return self.maps[mapID]~=nil or (zone~=nil and (zone.inst==0 or zone.inst==1))
end

local function finite(n)
    return type(n)=="number" and not (issecretvalue and issecretvalue(n))
        and n==n and math.abs(n)<math.huge
end

function A:Rect(mapID)
    if self.maps[mapID] then return mapID,0,0,1,1 end
    local zone=ns.Data.zones[mapID]
    if not (zone and self:Supports(mapID) and C_Map.GetMapRectOnMap) then return end
    local parent=zone.inst==0 and 1415 or 1414
    local ok,left,right,top,bottom=pcall(C_Map.GetMapRectOnMap,mapID,parent)
    if not (ok and finite(left) and finite(right) and finite(top) and finite(bottom)
        and right>left and bottom>top) then return end
    if right<=0 or bottom<=0 or left>=1 or top>=1 then return end
    return parent,left,top,right,bottom
end

function A:GetTiles(mapID)
    if self.cache[mapID] then return self.cache[mapID] end
    local parent,left,top,right,bottom=self:Rect(mapID)
    if not parent then return end -- No old-art fallback or guessed coordinates.
    local source=self.maps[parent]
    local x0,y0,x1,y1=left*WIDTH,top*HEIGHT,right*WIDTH,bottom*HEIGHT
    local width,height=x1-x0,y1-y0
    local out={}
    local firstCol=math.max(0,math.floor(x0/TILE))
    local lastCol=math.min(COLS-1,math.ceil(x1/TILE)-1)
    local firstRow=math.max(0,math.floor(y0/TILE))
    local lastRow=math.min(21,math.ceil(y1/TILE)-1)
    for row=firstRow,lastRow do
        for col=firstCol,lastCol do
            local px,py=col*TILE,row*TILE
            local a,b,c,d=ns.Geometry.Intersection(x0,y0,x1,y1,px,py,px+TILE,math.min(py+TILE,HEIGHT))
            if a then
                out[#out+1]={file=source.path..(row*COLS+col+1)..".blp",
                    x0=(a-x0)/width,y0=(b-y0)/height,x1=(c-x0)/width,y1=(d-y0)/height,
                    u0=(a-px)/TILE,v0=(b-py)/TILE,u1=(c-px)/TILE,v1=(d-py)/TILE}
            end
        end
    end
    if #out==0 then return end
    self.cache[mapID]=out
    return out
end
