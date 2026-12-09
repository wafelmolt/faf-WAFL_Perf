--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/sim/projectile.lua
-- Budget des emitters d'impact et de terrain. Dégâts, collisions, décalques,
-- sons et buffs d'impact ne sont pas touchés.
-- La classe est redéfinie avec ClassProjectile (et non modifiée champ par
-- champ) pour que le système de classes de FAF connaisse la filiation des
-- fonctions : sinon les classes à plusieurs bases échouent (« ambiguous »).
--------------------------------------------------------------------------------
do
    local WAFLPerfBudget = import('/mods/WAFL_Perf/lua/Budget.lua')

    local function FirstEmitterOnly(self, army, effectTable, effectScale, atBone)
        local v = effectTable[1]
        if not v then
            return
        end
        local emit
        if atBone then
            emit = CreateEmitterAtBone(self, -2, army, v)
        else
            emit = CreateEmitterAtEntity(self, army, v)
        end
        if emit and effectScale and effectScale ~= 1 then
            emit:ScaleEmitter(effectScale)
        end
    end

    local WAFLPerfBaseProjectile = Projectile
    local OldCreateImpactEffects = WAFLPerfBaseProjectile.CreateImpactEffects
    local OldCreateTerrainEffects = WAFLPerfBaseProjectile.CreateTerrainEffects

    Projectile = ClassProjectile(WAFLPerfBaseProjectile) {
        CreateImpactEffects = function(self, army, effectTable, effectScale)
            local n = effectTable and table.getn(effectTable) or 0
            if n == 0 or WAFLPerfBudget.IsImportantProjectile(self) then
                return OldCreateImpactEffects(self, army, effectTable, effectScale)
            end
            local level = WAFLPerfBudget.Take('impact', n)
            if level == 0 then
                return OldCreateImpactEffects(self, army, effectTable, effectScale)
            elseif level == 1 then
                return FirstEmitterOnly(self, army, effectTable, effectScale, self.FxImpactTrajectoryAligned)
            end
        end,

        CreateTerrainEffects = function(self, army, effectTable, effectScale)
            local n = effectTable and table.getn(effectTable) or 0
            if n == 0 or WAFLPerfBudget.IsImportantProjectile(self) then
                return OldCreateTerrainEffects(self, army, effectTable, effectScale)
            end
            local level = WAFLPerfBudget.Take('impact', n)
            if level == 0 then
                return OldCreateTerrainEffects(self, army, effectTable, effectScale)
            elseif level == 1 then
                return FirstEmitterOnly(self, army, effectTable, effectScale, true)
            end
        end,
    }
end
