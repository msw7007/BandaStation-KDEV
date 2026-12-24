#define PROB_SPIDER_REPLACEMENT 50

SUBSYSTEM_DEF(minor_mapping)
	name = "Minor Mapping"
	dependencies = list(
		/datum/controller/subsystem/mapping,
		/datum/controller/subsystem/atoms,
	)
	ss_flags = SS_NO_FIRE
	///a list of vermin we pick from to spawn.
	var/list/vermin_chances = list(
		/mob/living/basic/mouse = 72,
		/mob/living/basic/snail = 16,
		/mob/living/basic/stoat = 7,
		/mob/living/basic/stoat/kit = 3,
		/mob/living/basic/regal_rat/controlled = 2,
	)

/datum/controller/subsystem/minor_mapping/Initialize()
// This whole subsystem just introduces a lot of odd confounding variables into unit test situations,
// so let's just not bother with doing an initialize here.
#if defined(MAP_TEST) || defined(UNIT_TESTS)
	return SS_INIT_NO_NEED
#else
	trigger_migration(CONFIG_GET(number/mice_roundstart))
	place_satchels(satchel_amount = 2)
	var/weakpoint_spawns = 3
	if(HAS_TRAIT(SSstation, STATION_TRAIT_SPAWN_WEAKPOINTS))
		weakpoint_spawns = rand(4,8)

	weakpoint_spawns += SSmapping.current_map.bonus_weakpoints //This will add 0 by default, or additional on large maps where it's included in the config.
	place_weakpoints(weakpoint_spawns)
	return SS_INIT_SUCCESS
#endif

/// Spawns some critters on exposed wires, usually but not always mice
/datum/controller/subsystem/minor_mapping/proc/trigger_migration(to_spawn=10)
	if(to_spawn <= 0)
		return
	var/list/exposed_wires = find_exposed_wires()
	var/turf/open/proposed_turf
	while((to_spawn > 0) && exposed_wires.len)
		CHECK_TICK
		proposed_turf = pick_n_take(exposed_wires)
		if (!valid_mouse_turf(proposed_turf))
			continue

		to_spawn--

		var/picked_path
		if(HAS_TRAIT(SSstation, STATION_TRAIT_SPIDER_INFESTATION) && prob(PROB_SPIDER_REPLACEMENT))
			picked_path = /mob/living/basic/spider/maintenance
		else
			picked_path = pick_weight(vermin_chances)

		new picked_path(proposed_turf)

/// Returns true if a mouse won't die if spawned on this turf
/datum/controller/subsystem/minor_mapping/proc/valid_mouse_turf(turf/open/proposed_turf)
	if(!istype(proposed_turf))
		return FALSE
	var/datum/gas_mixture/turf/turf_gasmix = proposed_turf.air
	var/turf_temperature = proposed_turf.temperature
	return turf_gasmix.has_gas(/datum/gas/oxygen, 5) && turf_temperature < NPC_DEFAULT_MAX_TEMP && turf_temperature > NPC_DEFAULT_MIN_TEMP

/datum/controller/subsystem/minor_mapping/proc/place_satchels(satchel_amount)
	if(satchel_amount <= 0)
		return
	var/list/turfs = find_satchel_suitable_turfs()
	///List of areas where satchels should not be placed.
	var/list/blacklisted_area_types = list(
		/area/station/holodeck,
		/area/space/nearstation,
		/area/station/solars,
		)

	while(turfs.len && satchel_amount > 0)
		CHECK_TICK
		var/turf/turf = pick_n_take(turfs)
		if(is_type_in_list(get_area(turf), blacklisted_area_types))
			continue
		var/obj/item/storage/backpack/satchel/flat/flat_satchel = new(turf)

		SEND_SIGNAL(flat_satchel, COMSIG_OBJ_HIDE, turf.underfloor_accessibility)
		satchel_amount--

/// The cable index is populated by atom initialization, before Minor Mapping runs.
/proc/find_exposed_wires()
	var/list/exposed_wires = list()
	for(var/obj/structure/cable/wire as anything in GLOB.cable_list)
		CHECK_TICK
		var/turf/open/floor/plating/tile = wire?.loc
		if(!istype(tile) || !is_station_level(tile.z) || istype(wire, /obj/structure/cable/multilayer/multiz))
			continue
		// Check only the first cable, as in the turf scan. Stacked cables must not give a tile extra rolls.
		if((locate(/obj/structure/cable) in tile) != wire || tile.is_blocked_turf())
			continue
		exposed_wires += tile

	// Callers already sample without replacement using pick_n_take().
	return exposed_wires

/proc/find_satchel_suitable_turfs()
	var/list/suitable = list()
	for(var/turf/tile as anything in GLOB.station_turfs)
		CHECK_TICK
		if(isfloorturf(tile) && tile.underfloor_accessibility == UNDERFLOOR_HIDDEN)
			suitable += tile

	return suitable

/// This behaves nearly the same as spawning underfloot satchels, but instead spawns weakpoints.
/datum/controller/subsystem/minor_mapping/proc/place_weakpoints(weakpoint_amount)
	if(weakpoint_amount <= 0)
		return
	var/list/turfs = find_satchel_suitable_turfs()
	///List of areas where weakpoints should not be placed.
	var/list/blacklisted_area_types = get_blacklist_areas() + /area/station/maintenance
	while(turfs.len && weakpoint_amount > 0)
		CHECK_TICK
		var/turf/turf = pick_n_take(turfs)
		if(is_type_in_list(get_area(turf), blacklisted_area_types))
			continue
		var/obj/effect/weakpoint/new_point = new(turf)
		SEND_SIGNAL(new_point, COMSIG_OBJ_HIDE, turf.underfloor_accessibility)
		weakpoint_amount--

/**
 * Areas for minor_mapping procs to avoid. Mutate or adjust based on use case.
 */
/datum/controller/subsystem/minor_mapping/proc/get_blacklist_areas()
	var/list/blacklist_areas = list(
		/area/station/holodeck,
		/area/space/nearstation,
		/area/station/solars,
	)
	return blacklist_areas


#undef PROB_SPIDER_REPLACEMENT
