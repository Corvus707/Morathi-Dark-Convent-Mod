-- Mod Configuration Tool (groovy_mct) options for Morathi. Read by corvus_morathi_start.lua.
-- MCT loads every script/mct/settings/*.lua; without MCT this file never runs and the defaults are used.

local mct = get_mct and get_mct()
if not mct then
    return
end

local mct_mod = mct:register_mod("corvus_morathi")
mct_mod:set_title("Morathi, Queen of the Cult of Pleasure")
mct_mod:set_author("Corvus")
mct_mod:set_description("Options for the Morathi mod.")

local cult_of_excess = mct_mod:add_new_option("cult_of_excess_in_the_north", "checkbox")
cult_of_excess:set_default_value(true)
cult_of_excess:set_text("Cult of Excess in the north (new campaigns)")
cult_of_excess:set_tooltip_text("Gives the three settlements east of Valkia's start (Dagrak's End, the Glacial Gardens and the "
    .."Palace of Ruin) to the Cult of Excess, at war with Valkia. Ghrond starts at peace with Valkia and Mung, Ghrond's army starts at "
    .."Ghrond, and Morathi and Ghrond start with a non-aggression pact and military access.")

local fast_dominate = mct_mod:add_new_option("fast_dominate", "checkbox")
fast_dominate:set_default_value(false)
fast_dominate:set_text("Dominate cooldown of 1 turn")
fast_dominate:set_tooltip_text("Morathi's Dominate (forced vassalisation through Seductive Influence) can be used again after "
    .."1 turn instead of 10.")
