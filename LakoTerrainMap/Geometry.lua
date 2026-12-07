local _, ns = ...
local G = {}
ns.Geometry = G

function G.Intersection(ax0, ay0, ax1, ay1, bx0, by0, bx1, by1)
    local x0, y0 = math.max(ax0, bx0), math.max(ay0, by0)
    local x1, y1 = math.min(ax1, bx1), math.min(ay1, by1)
    if x1 > x0 and y1 > y0 then return x0, y0, x1, y1 end
end

function G.Tiles(zone, available)
    local out = {}
    local w, h = zone.x1-zone.x0, zone.y1-zone.y0
    if w <= 0 or h <= 0 then return out end
    for col = math.floor(zone.x0/512), math.ceil(zone.x1/512)-1 do
        for row = math.floor(zone.y0/512), math.ceil(zone.y1/512)-1 do
            local key = col*64+row
            if available[key] then
                local px, py = col*512, row*512
                local x0, y0, x1, y1 = G.Intersection(px, py, px+512, py+512,
                    zone.x0, zone.y0, zone.x1, zone.y1)
                if x0 then
                    out[#out+1] = {key=key, inst=zone.inst,
                        x0=(x0-zone.x0)/w, y0=(y0-zone.y0)/h,
                        x1=(x1-zone.x0)/w, y1=(y1-zone.y0)/h,
                        u0=(x0-px)/512, v0=(y0-py)/512,
                        u1=(x1-px)/512, v1=(y1-py)/512}
                end
            end
        end
    end
    return out
end

-- Convert a native reveal overlay into its correctly padded texture files.
-- Geometry is normalized to the current map art layer, not a fixed map size.
function G.RevealPieces(info, layer)
    local out = {}
    local tw, th = layer.tileWidth, layer.tileHeight
    local lw, lh = layer.layerWidth, layer.layerHeight
    if not (tw and th and lw and lh and tw>0 and th>0 and lw>0 and lh>0) then return out end
    local width, height = info.textureWidth, info.textureHeight
    if not (width and height and width>0 and height>0) then return out end
    local cols, rows = math.ceil(width/tw), math.ceil(height/th)
    local function padded(n)
        local p=16
        while p<n do p=p*2 end
        return p
    end
    for row=0,rows-1 do
        local ph=math.min(th,height-row*th)
        local fh=(row<rows-1) and th or padded(ph)
        for col=0,cols-1 do
            local pw=math.min(tw,width-col*tw)
            local fw=(col<cols-1) and tw or padded(pw)
            local file=info.fileDataIDs and info.fileDataIDs[row*cols+col+1]
            if file then
                local x,y=(info.offsetX or 0)+col*tw,(info.offsetY or 0)+row*th
                out[#out+1]={file=file,x0=x/lw,y0=y/lh,x1=(x+pw)/lw,y1=(y+ph)/lh,
                    fileWidth=fw/lw,fileHeight=fh/lh}
            end
        end
    end
    return out
end

function G.Crop(tile, x0, y0, x1, y1)
    local sx=(tile.u1-tile.u0)/(tile.x1-tile.x0)
    local sy=(tile.v1-tile.v0)/(tile.y1-tile.y0)
    return tile.u0+(x0-tile.x0)*sx, tile.u0+(x1-tile.x0)*sx,
        tile.v0+(y0-tile.y0)*sy, tile.v0+(y1-tile.y0)*sy
end
