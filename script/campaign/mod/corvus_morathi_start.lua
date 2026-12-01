-- Morathi's campaign setup and Mod Configuration Tool options (script/mct/settings/corvus_morathi.lua).
--
-- New campaign:
--   * Ghrond (the faction holding Ghrond) starts with 125 Seductive Influence
--   * MCT "Cult of Excess in the north" (on by default): the three settlements east of Valkia's start go to the Cult of
--     Excess (ruins rebuilt as level 1 settlements), at war with Valkia; Ghrond makes peace with Valkia and Mung; Ghrond's
--     starting army moves to Ghrond; Morathi and Ghrond get a non-aggression pact and military access both ways
-- Any time:
--   * MCT "Dominate cooldown of 1 turn" (off by default): Morathi's Dominate ritual's cooldown is set to 1 turn after use

local morathi_key = "wh2_main_def_cult_of_pleasure"
local mct_mod_key = "corvus_morathi"

local ghrond_region = "wh3_main_combi_region_ghrond"
local ghrond_seductive_influence = 125
local seductive_influence = "wh3_main_sla_seductive_influence"
local seductive_influence_factor = "other"

local cult_of_excess_key = "wh2_main_def_cult_of_excess"
local valkia_key = "wh3_dlc20_chs_valkia"
local mung_key = "wh2_main_nor_mung"
local cult_of_excess_regions = {
    "wh3_main_combi_region_dagraks_end",
    "wh3_dlc20_combi_region_glacial_gardens",
    "wh3_main_combi_region_the_palace_of_ruin",
}

local dominate_ritual = "corv_morathi_ritual_dominate"
local fast_dominate_cooldown = 1

local function log(text)
    out("Morathi start: "..text)
end

local function safe(name, f, ...)
    local ok, err = pcall(f, ...)
    if not ok then
        log("error in "..name..": "..tostring(err))
    end
    return ok
end

-- An MCT option's setting, or its default when MCT isn't installed
local function mct_setting(option_key, default)
    local value = default
    pcall(function ()
        local mct = get_mct and get_mct()
        local mod = mct and mct:get_mod_by_key(mct_mod_key)
        local option = mod and mod:get_option_by_key(option_key)
        if option then
            local setting = option:get_finalized_setting()
            if setting ~= nil then
                value = setting
            end
        end
    end)
    return value
end

local function living_faction(key)
    local faction = cm:get_faction(key)
    if faction and not faction:is_null_interface() then
        return faction
    end
end

-- The faction holding Ghrond (Ghrond's Dark Elves, unless something has changed)
local function ghrond_faction()
    local region = cm:get_region(ghrond_region)
    if region and not region:is_abandoned() then
        return region:owning_faction()
    end
end

local function give_ghrond_seductive_influence()
    local ghrond = ghrond_faction()
    if not ghrond then
        log("Ghrond has no owner, no Seductive Influence given")
        return
    end
    cm:faction_add_pooled_resource(ghrond:name(), seductive_influence, seductive_influence_factor, ghrond_seductive_influence)
    log(ghrond:name().." starts with "..ghrond_seductive_influence.." Seductive Influence")
end

local function move_ghrond_army(ghrond)
    local leader = ghrond:faction_leader()
    local general = leader and not leader:is_null_interface() and leader:has_military_force() and leader or nil
    if not general then
        -- otherwise the first army that isn't a garrison
        local forces = ghrond:military_force_list()
        for i = 0, forces:num_items() - 1 do
            local force = forces:item_at(i)
            if not force:is_armed_citizenry() and force:has_general() then
                general = force:general_character()
                break
            end
        end
    end
    if not general then
        log(ghrond:name().." has no army to move")
        return
    end
    local x, y = cm:find_valid_spawn_location_for_character_from_settlement(ghrond:name(), ghrond_region, false, true, 5)
    if x == -1 then
        log("no place for "..ghrond:name().."'s army next to Ghrond")
        return
    end
    cm:teleport_to(cm:char_lookup_str(general), x, y)
    log("moved "..ghrond:name().."'s army next to Ghrond")
end

local function setup_cult_of_excess()
    local cult = living_faction(cult_of_excess_key)
    if not cult then
        log("the Cult of Excess isn't in this campaign")
        return
    end
    for _, region_key in ipairs(cult_of_excess_regions) do
        safe("giving "..region_key.." to the Cult of Excess", function ()
            cm:transfer_region_to_faction(region_key, cult_of_excess_key)
            log("gave "..region_key.." to the Cult of Excess")
        end)
    end
    -- Ruins come back as level 0 settlements: rebuild them to level 1 (as vanilla's Empire politics does for returned
    -- regions), a moment later once the transfers have happened
    cm:callback(function ()
        for _, region_key in ipairs(cult_of_excess_regions) do
            safe("rebuilding "..region_key, function ()
                local region = cm:get_region(region_key)
                if not region or region:is_abandoned() or region:owning_faction():name() ~= cult_of_excess_key then
                    return
                end
                local slot = region:settlement():primary_slot()
                if not slot:has_building() or slot:building():building_level() == 0 then
                    cm:instantly_set_settlement_primary_slot_level(region:settlement(), 1)
                    cm:heal_garrison(region:cqi())
                    log("rebuilt "..region_key.." as a level 1 settlement")
                end
            end)
        end
    end, 0.2)

    local valkia = living_faction(valkia_key)
    local ghrond = ghrond_faction()
    if valkia then
        safe("Cult of Excess war with Valkia", cm.force_declare_war, cm, cult_of_excess_key, valkia_key, false, false)
        if ghrond and ghrond:at_war_with(valkia) then
            safe("peace between Valkia and Ghrond", cm.force_make_peace, cm, valkia_key, ghrond:name())
        end
    end

    if ghrond then
        local mung = living_faction(mung_key)
        if mung and ghrond:at_war_with(mung) then
            safe("peace between Ghrond and Mung", cm.force_make_peace, cm, ghrond:name(), mung_key)
            log("peace between "..ghrond:name().." and Mung")
        end
        safe("moving Ghrond's army", move_ghrond_army, ghrond)
        local ghrond_key = ghrond:name()
        if safe("non-aggression pact", cm.force_non_aggression_pact, cm, morathi_key, ghrond_key) then
            log("non-aggression pact between Morathi and "..ghrond_key)
        end
        -- Granting faction, receiving faction, and (probably) whether the grant goes both ways. Granted from each side
        -- so both have access whatever the last argument means.
        for _, pair in ipairs({ { ghrond_key, morathi_key }, { morathi_key, ghrond_key } }) do
            if safe("military access", cm.force_grant_military_access, cm, pair[1], pair[2], true) then
                log(pair[1].." grants military access to "..pair[2])
            end
        end
    end
end

cm:add_first_tick_callback(function ()
    if cm:is_new_game() then
        safe("Ghrond's Seductive Influence", give_ghrond_seductive_influence)
        local enabled = mct_setting("cult_of_excess_in_the_north", true)
        log("Cult of Excess in the north: "..tostring(enabled))
        if enabled then
            safe("Cult of Excess in the north", setup_cult_of_excess)
        end
    end

    core:add_listener(
        "corvus_morathi_fast_dominate",
        "RitualCompletedEvent",
        function (context)
            return context:performing_faction():name() == morathi_key and context:ritual():ritual_key() == dominate_ritual
        end,
        function ()
            if not mct_setting("fast_dominate", false) then
                return
            end
            -- A moment later, after the game has started the ritual's own cooldown
            cm:callback(function ()
                safe("Dominate cooldown", function ()
                    cm:apply_ritual_cooldown(cm:get_faction(morathi_key), dominate_ritual, fast_dominate_cooldown)
                    log("Dominate cooldown set to "..fast_dominate_cooldown.." turn")
                end)
            end, 0.1)
        end,
        true)
end)
