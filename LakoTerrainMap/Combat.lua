local _, ns = ...
-- Deeper zoom writes MapCanvas's scale table. Its native pin lifecycle can then
-- reach restricted mouse/clipboard methods from addon execution. Keep those
-- operations local to this map and defer combat-restricted mouse updates.
local Guard={}
ns.CombatGuard=Guard
local pending=setmetatable({},{__mode="k"})
local patched=setmetatable({},{__mode="k"})
local pools=setmetatable({},{__mode="k"})

local function patch(pin)
    if patched[pin] then return end
    patched[pin]=true
    for _,name in ipairs({"SetPassThroughButtons","SetPropagateMouseClicks"}) do
        local method=pin[name]
        if method then
            pin[name]=function(frame,...)
                if InCombatLockdown and InCombatLockdown() then
                    pending[frame]=pending[frame] or {}
                    pending[frame][name]={n=select("#",...),...}
                    return
                end
                return method(frame,...)
            end
        end
    end
    -- The native waypoint handler still inserts its link in chat. Copying a
    -- slash command to the OS clipboard is forbidden from tainted execution.
    if pin.CopySlashCommandToClipboard then
        pin.CopySlashCommandToClipboard=function() end
    end
end

function Guard:Flush()
    if InCombatLockdown and InCombatLockdown() then return end
    local old=pending
    pending=setmetatable({},{__mode="k"})
    for pin,calls in pairs(old) do
        for name,args in pairs(calls) do pin[name](pin,unpack(args,1,args.n)) end
    end
end

function Guard:Engage(map)
    if self.map or not map.pinPools then return end
    self.map=map
    local function scan()
        for _,pool in pairs(map.pinPools) do
            local function scanPool()
                if pool.EnumerateActive then for pin in pool:EnumerateActive() do patch(pin) end end
                if pool.EnumerateInactive then for pin in pool:EnumerateInactive() do patch(pin) end end
            end
            if not pools[pool] then
                pools[pool]=true
                if pool.Acquire then hooksecurefunc(pool,"Acquire",scanPool) end
            end
            scanPool()
        end
    end
    scan()
    if map.ScrollContainer and map.ScrollContainer.MarkCanvasDirty then
        hooksecurefunc(map.ScrollContainer,"MarkCanvasDirty",scan)
    end
end
