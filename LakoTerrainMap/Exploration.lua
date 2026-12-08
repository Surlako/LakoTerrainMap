local _, ns = ...
ns.Exploration = {}
local E = ns.Exploration

local function key(info)
    return ("%d:%d:%d:%d"):format(info.textureWidth,info.textureHeight,info.offsetX or 0,info.offsetY or 0)
end

function E.Signature(regions)
    local entries={}
    for _,info in ipairs(regions) do
        local ids={}
        for _,id in ipairs(info.fileDataIDs or {}) do ids[#ids+1]=tostring(id) end
        entries[#entries+1]=key(info)..":"..table.concat(ids,",")
    end
    table.sort(entries)
    return table.concat(entries,";")
end

-- The game's overlay list is character-specific. Never persist it in account-wide settings.
function E.GetRegions(mapID)
    local regions, seen = {}, {}
    if not (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures) then return regions end
    local ok, live = pcall(C_MapExplorationInfo.GetExploredMapTextures,mapID)
    if not ok then return regions end
    for _,info in ipairs(live or {}) do
        if not info.isShownByMouseOver and info.textureWidth and info.textureHeight then
            local k=key(info)
            if not seen[k] then regions[#regions+1]=info; seen[k]=true end
        end
    end

    -- Achievement/criterion completion can be account-wide on Forever, even
    -- when the achievement API appears to attribute it to this character.
    -- Only the live map exploration list may put color back onto the terrain.
    return regions
end
