--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/sim/projectiles/nukeprojectile.lua
-- Correctif : un projectile qui hérite de NukeProjectile sans définir
-- effectEntityPath (missile de bombardement orbital de Legacy ACU) plantait
-- dans OnImpact avant d'infliger ses dégâts et d'être détruit. Il restait en
-- jeu et re-percutait à chaque tick (des centaines de milliers d'erreurs).
-- Sans effet de nuke défini, on applique l'impact standard : dégâts du
-- blueprint de l'arme, effets d'impact, destruction du projectile.
-- Classe redéfinie avec ClassProjectile (filiation connue de FAF, nécessaire
-- pour AQuantumWarheadProjectile qui a deux bases).
--------------------------------------------------------------------------------
do
    local WAFLPerfNullShell = import('/lua/sim/projectiles/nullprojectile.lua').NullShell
    local WAFLPerfWarned = {}

    local WAFLPerfBaseNuke = NukeProjectile
    local OldOnImpact = WAFLPerfBaseNuke.OnImpact

    NukeProjectile = ClassProjectile(WAFLPerfBaseNuke) {
        OnImpact = function(self, targetType, targetEntity)
            if self.effectEntityPath == nil then
                local bp = self.Blueprint
                local id = bp and bp.BlueprintId or '?'
                if not WAFLPerfWarned[id] then
                    WAFLPerfWarned[id] = true
                    LOG('[WAFL Perf] ' .. tostring(id) .. ' : effectEntityPath absent, impact standard appliqué')
                end
                return WAFLPerfNullShell.OnImpact(self, targetType, targetEntity)
            end
            return OldOnImpact(self, targetType, targetEntity)
        end,
    }
end
