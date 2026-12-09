--------------------------------------------------------------------------------
-- [WAFL] Perf - lecture des options de lobby (sim).
-- ScenarioInfo.Options est identique chez tous les joueurs.
--------------------------------------------------------------------------------

local VALUES = {
    WAFLPerf_Effects = { 'balanced', 'light', 'full' },
    WAFLPerf_Salvo = { 'moderate', 'strong', 'off' },
}

function Get(key)
    local values = VALUES[key]
    local opts = ScenarioInfo and ScenarioInfo.Options
    local v = opts and opts[key]
    if type(v) == 'number' then
        v = values[v]
    elseif type(v) == 'string' and tonumber(v) and values[tonumber(v)] then
        v = values[tonumber(v)]
    end
    for _, allowed in ipairs(values) do
        if v == allowed then
            return v
        end
    end
    return values[1]
end
