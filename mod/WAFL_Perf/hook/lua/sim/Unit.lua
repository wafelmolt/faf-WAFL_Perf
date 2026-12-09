--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/sim/unit.lua
-- Les pièces arrachées à la mort sont de vrais projectiles du sim : elles
-- passent par le même budget de débris que les explosions.
-- Classe redéfinie avec ClassUnit (filiation connue de FAF).
--------------------------------------------------------------------------------
do
    local WAFLPerfBudget = import('/mods/WAFL_Perf/lua/Budget.lua')

    local WAFLPerfBaseUnit = Unit
    local OldCreateUnitDestructionDebris = WAFLPerfBaseUnit.CreateUnitDestructionDebris

    Unit = ClassUnit(WAFLPerfBaseUnit) {
        CreateUnitDestructionDebris = function(self, high, low, chassis)
            if WAFLPerfBudget.IsImportantUnit(self) or WAFLPerfBudget.Take('debris', 1) == 0 then
                return OldCreateUnitDestructionDebris(self, high, low, chassis)
            end
        end,
    }
end
