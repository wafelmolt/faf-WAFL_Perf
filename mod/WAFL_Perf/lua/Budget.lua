--------------------------------------------------------------------------------
-- [WAFL] Perf - budget d'effets visuels par tick (sim).
--
-- Masquage adaptatif : tant qu'un type d'effet reste sous son budget du tick,
-- l'effet d'origine est joué. Au-delà du seuil "soft" il est simplifié, au-delà
-- du seuil "hard" il est sauté. Les compteurs ne dépendent que de l'ordre des
-- appels du sim, identique chez tous les joueurs : aucune donnée locale
-- (caméra, FPS, armée suivie) n'intervient, donc aucune désynchro possible.
--------------------------------------------------------------------------------

local GetGameTick = GetGameTick

-- Budgets par tick (0,1 s). soft = au-delà, effet simplifié ; hard = au-delà, sauté.
local PROFILES = {
    balanced = {
        impact = { 30, 80 },  -- emitters d'impact et de terrain des projectiles
        muzzle = { 20, 60 },  -- flashs de bouche
        death  = { 3, 8 },    -- explosions de mort (unités ordinaires)
        debris = { 2, 2 },    -- morts avec débris projetés (vrais projectiles du sim)
        wreck  = { 2, 2 },    -- fumées d'épave (40 à 115 s chacune)
        shield = { 4, 4 },    -- ondulations d'impact sur bouclier (une entité chacune)
    },
    light = {
        impact = { 15, 40 },
        muzzle = { 10, 30 },
        death  = { 2, 4 },
        debris = { 1, 1 },
        wreck  = { 1, 1 },
        shield = { 2, 2 },
    },
}

local KINDS = { 'impact', 'muzzle', 'death', 'debris', 'wreck', 'shield' }

local profile = nil
local profileLoaded = false
local currentTick = -1
local used = { impact = 0, muzzle = 0, death = 0, debris = 0, wreck = 0, shield = 0 }

-- Statistiques pour le log (par minute de jeu)
local stats = {}
for _, k in ipairs(KINDS) do
    stats[k] = { full = 0, reduced = 0, skipped = 0 }
end

local function LoadProfile()
    profileLoaded = true
    local name = import('/mods/WAFL_Perf/lua/Options.lua').Get('WAFLPerf_Effects')
    profile = PROFILES[name]
    LOG('[WAFL Perf] budget d\'effets : ' .. tostring(name))
end

local function Refresh()
    local tick = GetGameTick()
    if tick ~= currentTick then
        currentTick = tick
        used.impact = 0
        used.muzzle = 0
        used.death = 0
        used.debris = 0
        used.wreck = 0
        used.shield = 0
    end
end

--- Réserve `n` unités de budget pour `kind`.
--- Rend 0 (effet complet), 1 (effet simplifié) ou 2 (effet sauté).
function Take(kind, n)
    if not profileLoaded then
        LoadProfile()
    end
    if not profile then
        return 0
    end
    Refresh()
    local limits = profile[kind]
    local u = used[kind]
    local s = stats[kind]
    if u < limits[1] then
        used[kind] = u + (n or 1)
        s.full = s.full + 1
        return 0
    elseif u < limits[2] then
        used[kind] = u + 1
        s.reduced = s.reduced + 1
        return 1
    end
    s.skipped = s.skipped + 1
    return 2
end

function IsActive()
    if not profileLoaded then
        LoadProfile()
    end
    return profile ~= nil
end

--------------------------------------------------------------------------------
-- Unités et projectiles toujours prioritaires (effets d'origine)
--------------------------------------------------------------------------------

local function HasCategory(bp, cat)
    if not bp then
        return false
    end
    local hash = bp.CategoriesHash
    if hash then
        return hash[cat] == true
    end
    for _, c in ipairs(bp.Categories or {}) do
        if c == cat then
            return true
        end
    end
    return false
end

-- Cache par blueprint : la réponse ne dépend que du blueprint
local importantBp = {}

local function IsImportantBlueprint(bp)
    if not bp then
        return false
    end
    local cached = importantBp[bp]
    if cached == nil then
        cached = HasCategory(bp, 'COMMAND') or HasCategory(bp, 'EXPERIMENTAL')
        importantBp[bp] = cached
    end
    return cached
end

function IsImportantUnit(unit)
    if not unit then
        return false
    end
    return IsImportantBlueprint(unit.Blueprint)
end

local importantProjBp = {}

function IsImportantProjectile(proj)
    local pbp = proj.Blueprint
    if pbp then
        local cached = importantProjBp[pbp]
        if cached == nil then
            cached = HasCategory(pbp, 'NUKE') or HasCategory(pbp, 'STRATEGIC')
            importantProjBp[pbp] = cached
        end
        if cached then
            return true
        end
    end
    local launcher = proj.Launcher
    return launcher ~= nil and IsImportantBlueprint(launcher.Blueprint)
end

--------------------------------------------------------------------------------
-- Rapport périodique dans le log
--------------------------------------------------------------------------------

function ReportThread()
    if not IsActive() then
        return
    end
    while true do
        WaitSeconds(60)
        local parts = {}
        local any = false
        for _, k in ipairs(KINDS) do
            local s = stats[k]
            if s.reduced > 0 or s.skipped > 0 then
                any = true
            end
            table.insert(parts, string.format('%s %d/%d/%d', k, s.full, s.reduced, s.skipped))
            s.full = 0
            s.reduced = 0
            s.skipped = 0
        end
        if any then
            LOG('[WAFL Perf] dernière minute (complets/simplifiés/sautés) : ' .. table.concat(parts, ', '))
        end
    end
end
