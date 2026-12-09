--------------------------------------------------------------------------------
-- [WAFL] Perf - hook de /lua/simInit.lua
-- Relevé des armes au début de partie, rapport du budget d'effets et relevé
-- mémoire par minute.
--------------------------------------------------------------------------------
do
    local WAFLPerfOldBeginSession = BeginSession
    function BeginSession()
        WAFLPerfOldBeginSession()
        local ok, err = pcall(import('/mods/WAFL_Perf/lua/SalvoMerge.lua').Report)
        if not ok then
            WARN('[WAFL Perf] relevé impossible : ' .. tostring(err))
        end
        ForkThread(import('/mods/WAFL_Perf/lua/Budget.lua').ReportThread)
        ForkThread(import('/mods/WAFL_Perf/lua/MemReport.lua').ReportThread)
    end
end
