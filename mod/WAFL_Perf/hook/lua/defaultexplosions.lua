--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/defaultexplosions.lua
-- Budget des explosions de mort, des débris projetés et des fumées d'épave.
-- Épaves, valeurs de récupération, armes de mort et dégâts inchangés.
--------------------------------------------------------------------------------
do
    local WAFLPerfBudget = import('/mods/WAFL_Perf/lua/Budget.lua')

    local WAFLPerfOldCreateScalableUnitExplosion = CreateScalableUnitExplosion
    function CreateScalableUnitExplosion(unit, debrisMultiplier, circularDebris)
        if not unit or IsDestroyed(unit) or not IsUnit(unit) or WAFLPerfBudget.IsImportantUnit(unit) then
            return WAFLPerfOldCreateScalableUnitExplosion(unit, debrisMultiplier, circularDebris)
        end
        local level = WAFLPerfBudget.Take('death', 1)
        if level == 0 then
            -- explosion complète ; débris seulement sous le budget de débris
            if WAFLPerfBudget.Take('debris', 1) ~= 0 then
                debrisMultiplier = 0
            end
            return WAFLPerfOldCreateScalableUnitExplosion(unit, debrisMultiplier, circularDebris)
        elseif level == 1 then
            -- explosion sans débris
            return WAFLPerfOldCreateScalableUnitExplosion(unit, 0, circularDebris)
        end
        -- au-delà du budget : un simple éclair
        local bp = unit.Blueprint
        local r = 0.25 * ((bp and bp.SizeX or 1) + (bp and bp.SizeZ or 1))
        CreateLightParticle(unit, -1, unit.Army, 2.5 * r, 10, 'glow_03', 'ramp_flare_02')
    end

    local WAFLPerfOldCreateWreckageEffects = CreateWreckageEffects
    if WAFLPerfOldCreateWreckageEffects then
        function CreateWreckageEffects(unit, prop)
            if WAFLPerfBudget.IsImportantUnit(unit) or WAFLPerfBudget.Take('wreck', 1) == 0 then
                return WAFLPerfOldCreateWreckageEffects(unit, prop)
            end
        end
    end
end
