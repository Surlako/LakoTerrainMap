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

    -- Some Forever art pieces cover several exploration criteria. Recover only pieces
    -- whose corresponding criterion this character actually completed.
    local artID=C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
    local all=ns.MapReveal and ns.MapReveal[artID]
    local criteria=ns.MapRevealCriteria and ns.MapRevealCriteria[artID]
    if not (all and criteria and GetAchievementInfo) then return regions end
    local owners={}
    for k,criterion in pairs(criteria) do
        if not seen[k] and all[k] then
            local achievementID, criterionID=criterion[1],criterion[2]
            local owner=owners[achievementID]
            if not owner then
                local good,_,_,_,completed,_,_,_,_,_,_,_,_,mine=pcall(GetAchievementInfo,achievementID)
                if not good then owner="other"
                elseif completed then owner=mine==true and "mine" or "other"
                else owner="partial" end
                owners[achievementID]=owner
            end
            local done=owner=="mine"
            if owner=="partial" and GetAchievementCriteriaInfoByID then
                local good,_,_,complete=pcall(GetAchievementCriteriaInfoByID,achievementID,criterionID)
                done=good and complete==true
            end
            if done then
                local w,h,x,y=k:match("^(%d+):(%d+):(%d+):(%d+)$")
                if w then
                    local ids={}
                    for id in all[k]:gmatch("%d+") do ids[#ids+1]=tonumber(id) end
                    regions[#regions+1]={textureWidth=tonumber(w),textureHeight=tonumber(h),
                        offsetX=tonumber(x),offsetY=tonumber(y),fileDataIDs=ids}
                end
            end
        end
    end
    return regions
end
