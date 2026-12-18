/datum/idle_behavior/idle_random_walk
	///Chance that the mob random walks per second
	var/walk_chance = 25

/datum/idle_behavior/idle_random_walk/perform_idle_behavior(seconds_per_tick, datum/ai_controller/controller)
	. = ..()
	var/mob/living/living_pawn = controller.pawn
	if(LAZYLEN(living_pawn.do_afters))
		return FALSE

	var/actual_chance = controller.blackboard[BB_BASIC_MOB_IDLE_WALK_CHANCE] || walk_chance
	if(SPT_PROB(actual_chance, seconds_per_tick) && (living_pawn.mobility_flags & MOBILITY_MOVE) && isturf(living_pawn.loc) && !living_pawn.pulledby)
		var/move_dir = pick(GLOB.alldirs)
		var/turf/destination_turf = get_step(living_pawn, move_dir)
		if(!destination_turf?.can_cross_safely(living_pawn))
			return FALSE
		living_pawn.Move(destination_turf, move_dir)
	return TRUE

/// Processes Cyberpunk city tasks in compact mode while the tg controller is idle.
/datum/idle_behavior/cyberpunk_phantom
	///Chance that the mob random walks if no phantom task can run.
	var/walk_chance = 15

/datum/idle_behavior/cyberpunk_phantom/perform_idle_behavior(seconds_per_tick, datum/ai_controller/controller)
	. = ..()
	if(controller.cyberpunk_should_process_phantom())
		return controller.cyberpunk_process_phantom(seconds_per_tick)
	if(controller.cyberpunk_materialize_phantom("physical processing resumed") && controller.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_CITY_SCHEDULE)
		controller.reset_ai_status()

	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn) || LAZYLEN(living_pawn.do_afters))
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = living_pawn
	if(controller.blackboard[BB_CP_SCHEDULE_REGISTERED] || (istype(vendor) && vendor.cyb_holds_scheduled_position()))
		return TRUE
	// A gap between city routes is a stop, not an invitation to wander one tile.
	var/mob/living/carbon/human/cyberpunk_npc/resident = living_pawn
	if(istype(resident) && (resident.cyb_outing || resident.cyberpunk_staff_slot || controller.blackboard[BB_CP_CITY_TASK]))
		return TRUE
	if(!SPT_PROB(walk_chance, seconds_per_tick) || !(living_pawn.mobility_flags & MOBILITY_MOVE) || !isturf(living_pawn.loc) || living_pawn.pulledby)
		return TRUE

	var/move_dir = pick(GLOB.alldirs)
	var/turf/destination_turf = get_step(living_pawn, move_dir)
	if(istype(living_pawn, /mob/living/carbon/human/cyberpunk_npc) && !cyberpunk_turf_is_city_district_ground(destination_turf))
		return TRUE
	if(destination_turf?.can_cross_safely(living_pawn))
		living_pawn.Move(destination_turf, move_dir)
	return TRUE

/datum/idle_behavior/cyberpunk_phantom/runner
	walk_chance = 35

/datum/idle_behavior/idle_random_walk/less_walking
	walk_chance = 10

/// Only walk if we don't have a target
/datum/idle_behavior/idle_random_walk/no_target
	/// Where do we look for a target?
	var/target_key = BB_BASIC_MOB_CURRENT_TARGET

/datum/idle_behavior/idle_random_walk/no_target/perform_idle_behavior(seconds_per_tick, datum/ai_controller/controller)
	if (!controller.blackboard_key_exists(target_key))
		return
	return ..()

/// Only walk if we are not on the target's location
/datum/idle_behavior/idle_random_walk/not_while_on_target
	///What is the spot we have to stand on?
	var/target_key

/datum/idle_behavior/idle_random_walk/not_while_on_target/perform_idle_behavior(seconds_per_tick, datum/ai_controller/controller)
	var/atom/target = controller.blackboard[target_key]

	//Don't move, if we are are already standing on it
	if(!QDELETED(target) && ((isturf(target) && controller.pawn.loc == target) || (target.loc == controller.pawn.loc)))
		return

	return ..()

/// walk randomly however stick near a target
/datum/idle_behavior/walk_near_target
	/// chance to walk
	var/walk_chance = 25
	/// distance we are to target
	var/minimum_distance = 20
	/// key that holds target
	var/target_key

/datum/idle_behavior/walk_near_target/perform_idle_behavior(seconds_per_tick, datum/ai_controller/controller)
	. = ..()
	var/mob/living/living_pawn = controller.pawn
	if(LAZYLEN(living_pawn.do_afters))
		return

	if(!SPT_PROB(walk_chance, seconds_per_tick) || !(living_pawn.mobility_flags & MOBILITY_MOVE) || !isturf(living_pawn.loc) || living_pawn.pulledby)
		return

	var/atom/target = controller.blackboard[target_key]
	var/distance = get_dist(target, living_pawn)
	if(isnull(target) || distance > minimum_distance) //if we are too far away from target, just walk randomly
		var/move_dir = pick(GLOB.alldirs)
		living_pawn.Move(get_step(living_pawn, move_dir), move_dir)
		return

	var/list/possible_turfs = list()
	for(var/direction in GLOB.alldirs)
		var/turf/possible_step = get_step(living_pawn, direction)
		if(get_dist(possible_step, target) > minimum_distance)
			continue
		if(possible_step.is_blocked_turf() || !possible_step.can_cross_safely(living_pawn))
			continue
		possible_turfs += possible_step

	if(!length(possible_turfs))
		return

	var/turf/picked_turf = pick(possible_turfs)

	living_pawn.Move(picked_turf, get_dir(living_pawn, picked_turf))
