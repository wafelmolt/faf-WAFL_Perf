--------------------------------------------------------------------------------
-- [WAFL] Perf - relevé mémoire (log seulement).
-- Chaque minute de jeu : mémoire Lua, unités par armée (dont mobiles),
-- épaves et autres objets récupérables sur la carte.
-- La mémoire diffère d'un PC à l'autre : elle est seulement écrite dans le
-- log, rien dans le jeu n'en dépend (sinon désynchro).
--------------------------------------------------------------------------------

local function LuaHeapMB()
    if not gcinfo then
        return -1
    end
    local ok, kb = pcall(gcinfo)
    if ok and kb then
        return kb / 1024
    end
    return -1
end

local function CountReclaimables()
    local size = ScenarioInfo and ScenarioInfo.size
    if not size or not Rect or not GetReclaimablesInRect then
        return -1, -1, ''
    end
    local list = GetReclaimablesInRect(Rect(0, 0, size[1], size[2]))
    if not list then
        return 0, 0, ''
    end
    local props, wrecks = 0, 0
    local byBp = {}
    for _, e in list do
        if not (IsUnit and IsUnit(e)) then
            props = props + 1
            if e.IsWreckage then
                wrecks = wrecks + 1
            end
            local bp = e.GetBlueprint and e:GetBlueprint()
            local id = (bp and (bp.BlueprintId or bp.Name)) or '?'
            byBp[id] = (byBp[id] or 0) + 1
        end
    end
    -- Ventilation par blueprint (diagnostic des pics de props) : 8 plus gros.
    local rows = {}
    for id, n in byBp do
        table.insert(rows, { id = id, n = n })
    end
    table.sort(rows, function(a, b) return a.n > b.n end)
    local parts = {}
    for i = 1, math.min(8, table.getn(rows)) do
        table.insert(parts, rows[i].id .. ' ' .. rows[i].n)
    end
    return props, wrecks, table.concat(parts, ', ')
end

local function UnitsLine()
    local parts = {}
    local total, mobile = 0, 0
    for i, brain in ArmyBrains do
        if not brain:IsDefeated() then
            local n = brain:GetCurrentUnits(categories.ALLUNITS) or 0
            local m = brain:GetCurrentUnits(categories.MOBILE) or 0
            total = total + n
            mobile = mobile + m
            table.insert(parts, string.format('%s %d/%d', tostring(brain.Nickname or i), n, m))
        end
    end
    return total, mobile, table.concat(parts, ', ')
end

function Snapshot()
    local total, mobile, detail = UnitsLine()
    local props, wrecks, top = CountReclaimables()
    LOG(string.format('[WAFL Perf] mémoire : Lua %.0f Mo, unités %d (mobiles %d), récupérables %d (épaves %d), tick %d',
        LuaHeapMB(), total, mobile, props, wrecks, GetGameTick()))
    LOG('[WAFL Perf] récupérables par blueprint : ' .. top)
    LOG('[WAFL Perf] unités par armée (total/mobiles) : ' .. detail)
end

function ReportThread()
    while true do
        WaitSeconds(60)
        local ok, err = pcall(Snapshot)
        if not ok then
            WARN('[WAFL Perf] relevé mémoire impossible : ' .. tostring(err))
            return
        end
    end
end
