--------------------------------------------------------------------------------
-- [WAFL] Perf - fusion des salves (sim).
--
-- FAF lit MuzzleSalvoSize et les dégâts dans weapon.Blueprint (Lua), jamais
-- dans le moteur. On donne aux armes concernées une copie de leur blueprint
-- avec moins de tirs par salve et des dégâts par projectile multipliés
-- d'autant : DPS identique, beaucoup moins de projectiles. La copie est faite
-- une fois par type d'arme, à la création, selon l'option de lobby : même
-- résultat chez tous les joueurs.
-- MuzzleSalvoSize n'est utilisé que si MuzzleSalvoDelay > 0 (sinon FAF tire
-- un projectile par bouche) : seules ces armes sont concernées.
--------------------------------------------------------------------------------

local SETTINGS = {
    moderate = { minSalvo = 4, divisor = 2 },
    strong   = { minSalvo = 2, divisor = 4 },
}

local setting = nil
local settingLoaded = false
local cache = {}  -- blueprint d'arme d'origine -> { bp = copie, factor = n } ou false

local function LoadSetting()
    settingLoaded = true
    local name = import('/mods/WAFL_Perf/lua/Options.lua').Get('WAFLPerf_Salvo')
    setting = SETTINGS[name]
    LOG('[WAFL Perf] fusion des salves : ' .. tostring(name))
end

local function Lower(s)
    if type(s) == 'string' then
        return string.lower(s)
    end
    return ''
end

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

--- Arme exclue : comportement particulier ou dégâts dont le nombre de coups compte.
function IsExcluded(wbp)
    if wbp.DummyWeapon or wbp.ManualFire or wbp.CountedProjectile or wbp.NukeWeapon
        or wbp.NeedToComputeBombDrop or wbp.FixBombTrajectory
        or wbp.OverChargeWeapon or wbp.Overcharge or wbp.FireOnDeath
        or wbp.BeamLifetime ~= nil or wbp.BeamCollisionDelay ~= nil or wbp.ContinuousBeam
        or wbp.Buffs ~= nil or (wbp.DoTPulses or 1) > 1 or (wbp.DoTTime or 0) > 0
        or wbp.RangeCategory == 'UWRC_Countermeasure' or wbp.TargetType == 'RULEWTT_Projectile'
        or wbp.DamageType == 'DeathExplosion'
    then
        return true
    end
    local label = Lower(wbp.Label)
    local cat = Lower(wbp.WeaponCategory)
    if label == 'deathweapon' or label == 'deathimpact'
        or cat == 'death' or cat == 'defense' or cat == 'bomb' or cat == 'kamikaze'
        or cat == 'teleport' or cat == 'strategic missile' or cat == 'tactical missile'
    then
        return true
    end
    return type(wbp.Damage) ~= 'number' or wbp.Damage <= 0
end

--- Nouvelle taille de salve pour ce blueprint d'arme, ou nil.
function NewSalvoSize(wbp, cfg)
    cfg = cfg or setting
    if not cfg then
        return nil
    end
    local size = wbp.MuzzleSalvoSize or 1
    if (wbp.MuzzleSalvoDelay or 0) <= 0 or size < cfg.minSalvo or IsExcluded(wbp) then
        return nil
    end
    local newSize = math.ceil(size / cfg.divisor)
    if newSize >= size then
        return nil
    end
    return newSize
end

local function Build(wbp, unitBp)
    if HasCategory(unitBp, 'COMMAND') then
        return false
    end
    local newSize = NewSalvoSize(wbp)
    if not newSize then
        return false
    end
    local factor = wbp.MuzzleSalvoSize / newSize
    local copy = {}
    for k, v in pairs(wbp) do
        copy[k] = v
    end
    copy.MuzzleSalvoSize = newSize
    copy.Damage = wbp.Damage * factor
    if type(wbp.DamageToShields) == 'number' then
        copy.DamageToShields = wbp.DamageToShields * factor
    end
    if type(wbp.InitialDamage) == 'number' then
        copy.InitialDamage = wbp.InitialDamage * factor
    end
    copy.WAFLPerfSalvoFactor = factor
    return { bp = copy, factor = factor }
end

--- Appelé à la création de chaque arme.
function Apply(weapon)
    if not settingLoaded then
        LoadSetting()
    end
    if not setting then
        return
    end
    local wbp = weapon.Blueprint
    if not wbp then
        return
    end
    local entry = cache[wbp]
    if entry == nil then
        local unit = weapon.unit
        entry = Build(wbp, unit and unit.Blueprint)
        cache[wbp] = entry
    end
    if entry then
        weapon.Blueprint = entry.bp
        weapon.WAFLPerfSalvoFactor = entry.factor
        weapon.damageTableCache = nil
        weapon.damageTableCacheValid = false
    end
end

--------------------------------------------------------------------------------
-- Relevé des armes qui tirent le plus de projectiles (log au début de partie)
--------------------------------------------------------------------------------

local function ProjectilesPerSecond(wbp, salvoSize)
    local rof = wbp.RateOfFire
    if type(rof) ~= 'number' or rof <= 0 then
        return 0
    end
    -- le moteur ne tire pas plus d'une fois par tick
    rof = math.min(rof, 10)
    local racks = wbp.RackBones or {}
    local nRacks = math.max(1, table.getn(racks))
    local muzzles = 1
    if racks[1] and racks[1].MuzzleBones then
        muzzles = math.max(1, table.getn(racks[1].MuzzleBones))
    end
    local perRack = muzzles
    if (wbp.MuzzleSalvoDelay or 0) > 0 then
        perRack = salvoSize or wbp.MuzzleSalvoSize or 1
    end
    local rackCount = 1
    if wbp.RackFireTogether then
        rackCount = nRacks
    end
    return rof * perRack * rackCount * (wbp.ProjectilesPerOnFire or 1)
end

function Report()
    if not settingLoaded then
        LoadSetting()
    end
    local rows = {}
    for id, bp in pairs(__blueprints) do
        if type(id) == 'string' and not string.find(id, '/', 1, true)
            and type(bp) == 'table' and bp.Weapon and bp.Categories
            and not HasCategory(bp, 'COMMAND')
        then
            for _, wbp in ipairs(bp.Weapon) do
                if not IsExcluded(wbp) then
                    local pps = ProjectilesPerSecond(wbp)
                    if pps > 0 then
                        local newSize = NewSalvoSize(wbp)
                        local after = pps
                        if newSize then
                            after = ProjectilesPerSecond(wbp, newSize)
                        end
                        table.insert(rows, { id = id, label = tostring(wbp.Label or wbp.DisplayName or '?'), pps = pps, after = after })
                    end
                end
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.pps ~= b.pps then
            return a.pps > b.pps
        end
        if a.id ~= b.id then
            return a.id < b.id
        end
        return a.label < b.label
    end)
    LOG(string.format('[WAFL Perf] relevé : %d armes de projectiles. Top 30 (projectiles/s par unité, avant -> après fusion) :', table.getn(rows)))
    for i = 1, math.min(30, table.getn(rows)) do
        local r = rows[i]
        LOG(string.format('[WAFL Perf]   %2d. %s / %s : %.1f -> %.1f', i, r.id, r.label, r.pps, r.after))
    end
end
