--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/shield.lua
-- Chaque impact sur bouclier crée une entité du sim pendant 2 s. Au-delà du
-- budget du tick, l'ondulation est sautée. Santé, régénération, débordement
-- et collisions des boucliers ne sont pas touchés.
-- Chaque classe du fichier est redéfinie avec ClassShield (filiation connue
-- de FAF) : les dérivées ont été construites avant ce hook.
--------------------------------------------------------------------------------
do
    local WAFLPerfBudget = import('/mods/WAFL_Perf/lua/Budget.lua')

    local function WAFLPerfWrapShield(class)
        if not class or not class.CreateImpactEffect then
            return class
        end
        local old = class.CreateImpactEffect
        return ClassShield(class) {
            CreateImpactEffect = function(self, vector)
                if WAFLPerfBudget.IsImportantUnit(self.Owner) or WAFLPerfBudget.Take('shield', 1) == 0 then
                    return old(self, vector)
                end
            end,
        }
    end

    Shield = WAFLPerfWrapShield(Shield)
    PersonalBubble = WAFLPerfWrapShield(PersonalBubble)
    TransportShield = WAFLPerfWrapShield(TransportShield)
    PersonalShield = WAFLPerfWrapShield(PersonalShield)
    AntiArtilleryShield = WAFLPerfWrapShield(AntiArtilleryShield)
    CzarShield = WAFLPerfWrapShield(CzarShield)
end
