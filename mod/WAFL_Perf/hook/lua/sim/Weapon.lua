--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/sim/weapon.lua
-- Fusion des salves (voir /mods/WAFL_Perf/lua/SalvoMerge.lua).
-- Classe redéfinie avec ClassWeapon (filiation connue de FAF).
--------------------------------------------------------------------------------
do
    local WAFLPerfSalvo = import('/mods/WAFL_Perf/lua/SalvoMerge.lua')

    local WAFLPerfBaseWeapon = Weapon
    local OldOnCreate = WAFLPerfBaseWeapon.OnCreate
    local OldAddDamageMod = WAFLPerfBaseWeapon.AddDamageMod

    Weapon = ClassWeapon(WAFLPerfBaseWeapon) {
        OnCreate = function(self)
            OldOnCreate(self)
            WAFLPerfSalvo.Apply(self)
        end,

        -- Un bonus de dégâts plat (DamageMod) s'ajoute à chaque projectile :
        -- avec n fois moins de projectiles, on le multiplie par n pour garder
        -- le même gain de DPS.
        AddDamageMod = function(self, dmgMod)
            local factor = self.WAFLPerfSalvoFactor
            if factor and type(dmgMod) == 'number' then
                dmgMod = dmgMod * factor
            end
            return OldAddDamageMod(self, dmgMod)
        end,
    }
end
