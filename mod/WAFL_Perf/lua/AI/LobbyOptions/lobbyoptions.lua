-- [WAFL] Perf - options de lobby (section "AI Options").
-- "default" = index dans values (1 = premier). Le sim accepte le texte ou l'index.
AIOpts = {
    {
        default = 1,
        label = "WAFL Perf : effets en bataille",
        help = "Budget d'effets visuels par tick, identique chez tous les joueurs. En petite escarmouche tout est affiché ; quand une grosse bataille dépasse le budget, les impacts, flashs, explosions, débris et ondulations de bouclier en trop sont simplifiés puis sautés. ACU, expérimentaux et armes stratégiques gardent toujours leurs effets. balanced = équilibré, light = léger (budget divisé par deux), full = effets d'origine.",
        key = 'WAFLPerf_Effects',
        value_text = "%s",
        value_help = "Effets en bataille : %s",
        values = {
            'balanced', 'light', 'full',
        },
    },
    {
        default = 1,
        label = "WAFL Perf : fusion des salves",
        help = "Moins de projectiles, chacun plus puissant, même DPS. moderate = salves de 4 tirs ou plus divisées par 2. strong = salves de 2 tirs ou plus divisées par 4. off = désactivé. Exclus : ACU, armes manuelles, missiles tactiques et stratégiques, bombes, anti-projectiles, armes à buffs ou dégâts sur la durée, faisceaux.",
        key = 'WAFLPerf_Salvo',
        value_text = "%s",
        value_help = "Fusion des salves : %s",
        values = {
            'moderate', 'strong', 'off',
        },
    },
}
