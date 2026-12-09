--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/sim/weapons/defaultprojectileweapon.lua
-- Budget des flashs de bouche. Cadence, projectiles, sons et recul inchangés.
-- Classe redéfinie avec ClassWeapon (filiation connue de FAF).
--------------------------------------------------------------------------------
do
    local WAFLPerfBudget = import('/mods/WAFL_Perf/lua/Budget.lua')

    local WAFLPerfBaseWeapon = DefaultProjectileWeapon
    local OldPlayFxMuzzleSequence = WAFLPerfBaseWeapon.PlayFxMuzzleSequence

    DefaultProjectileWeapon = ClassWeapon(WAFLPerfBaseWeapon) {
        PlayFxMuzzleSequence = function(self, muzzle)
            local fx = self.FxMuzzleFlash
            local n = fx and table.getn(fx) or 0
            if n == 0 or WAFLPerfBudget.IsImportantUnit(self.unit) then
                return OldPlayFxMuzzleSequence(self, muzzle)
            end
            local level = WAFLPerfBudget.Take('muzzle', n)
            if level == 0 then
                return OldPlayFxMuzzleSequence(self, muzzle)
            elseif level == 1 then
                local emit = CreateAttachedEmitter(self.unit, muzzle, self.Army, fx[1])
                if emit then
                    emit:ScaleEmitter(self.FxMuzzleFlashScale or 1)
                end
            end
        end,
    }
end
