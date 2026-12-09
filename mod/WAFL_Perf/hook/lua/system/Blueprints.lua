--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/system/Blueprints.lua
-- Correctif DarkLegacy Units : le missile de croisière tifmissilecruise09 (pack
-- xw) n'a pas de modèle 3D. Le moteur le cherchait sur le disque à chaque tir
-- (« Failed to load mesh », 3 084 fois en une partie, à-coups d'affichage).
-- On lui donne le modèle d'un missile de croisière d'origine.
-- Purement visuel : vitesse, dégâts et collisions du projectile inchangés.
--------------------------------------------------------------------------------
do
    -- projectiles sans modèle -> modèles d'origine candidats, par ordre de préférence
    local WAFLPerfMeshFixes = {
        { broken = 'tifmissilecruise09_proj.bp',
          donors = { 'tifmissilecruise04', 'tifmissilecruise01', 'tifmissilecruise02', 'tifmissilecruise03' } },
    }

    local function FindProjectile(projectiles, suffix, vanillaOnly)
        local found = nil
        for id, bp in projectiles do
            local lid = string.lower(id)
            local n = string.len(lid)
            local m = string.len(suffix)
            if n >= m and string.sub(lid, n - m + 1) == suffix
                and (not vanillaOnly or string.sub(lid, 1, 6) ~= '/mods/')
            then
                -- plus petit id d'abord : même choix sur tous les PC
                if not found or lid < found.lid then
                    found = { lid = lid, bp = bp }
                end
            end
        end
        return found
    end

    local WAFLPerfOldModBlueprints = ModBlueprints
    function ModBlueprints(all_bps)
        WAFLPerfOldModBlueprints(all_bps)
        local projectiles = all_bps and all_bps.Projectile
        if not projectiles then
            return
        end
        for _, fix in WAFLPerfMeshFixes do
            local broken = FindProjectile(projectiles, fix.broken, false)
            if broken and broken.bp.Display then
                for _, donorName in fix.donors do
                    local donor = FindProjectile(projectiles, donorName .. '_proj.bp', true)
                    local mesh = donor and donor.bp.Display and donor.bp.Display.MeshBlueprint
                    if mesh then
                        broken.bp.Display.MeshBlueprint = mesh
                        LOG('[WAFL Perf] modèle manquant corrigé : ' .. broken.lid .. ' -> ' .. tostring(mesh))
                        break
                    end
                end
            end
        end
    end
end
