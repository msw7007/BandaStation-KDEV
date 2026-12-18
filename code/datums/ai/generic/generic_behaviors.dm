
/datum/ai_behavior/resist/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	living_pawn.ai_controller.set_blackboard_key(BB_RESISTING, TRUE)
	living_pawn.execute_resist()
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/battle_screech
	///List of possible screeches the behavior has
	var/list/screeches

/datum/ai_behavior/battle_screech/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	INVOKE_ASYNC(living_pawn, TYPE_PROC_REF(/mob, emote), pick(screeches))
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

///Moves to target then finishes
/datum/ai_behavior/move_to_target
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT

/datum/ai_behavior/move_to_target/perform(seconds_per_tick, datum/ai_controller/controller)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED


/datum/ai_behavior/break_spine
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH
	action_cooldown = 0.7 SECONDS
	var/give_up_distance = 10

/datum/ai_behavior/break_spine/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return FALSE
	set_movement_target(controller, target)

/datum/ai_behavior/break_spine/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/mob/living/batman = controller.blackboard[target_key]
	var/mob/living/big_guy = controller.pawn //he was molded by the darkness

	if(QDELETED(batman) || get_dist(batman, big_guy) >= give_up_distance)
		return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_FAILED

	if(batman.stat != CONSCIOUS)
		return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

	big_guy.start_pulling(batman)
	big_guy.face_atom(batman)

	batman.visible_message(span_warning("[batman] gets a slightly too tight hug from [big_guy]!"), span_userdanger("You feel your body break as [big_guy] embraces you!"))

	for(var/zone in GLOB.all_body_zones - BODY_ZONE_HEAD)
		batman.apply_damage(15, BRUTE, zone, wound_bonus = 35)

	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/break_spine/finish_action(datum/ai_controller/controller, succeeded, target_key)
	if(succeeded)
		var/mob/living/bane = controller.pawn
		if(QDELETED(bane)) // pawn can be null at this point
			return ..()
		bane.stop_pulling()
		controller.clear_blackboard_key(target_key)
	return ..()

/// Use in hand the currently held item
/datum/ai_behavior/use_in_hand
	behavior_flags = AI_BEHAVIOR_MOVE_AND_PERFORM


/datum/ai_behavior/use_in_hand/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/pawn = controller.pawn
	var/obj/item/held = pawn.get_active_held_item()
	if(!held)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	pawn.activate_hand()
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/// Use the currently held item, or unarmed, on a weakref to an object in the world
/datum/ai_behavior/use_on_object
	required_distance = 1
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH

/datum/ai_behavior/use_on_object/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return FALSE
	if(target == controller.pawn) // this can sometimes end up as ourselves, in which case there is no reason to move
		return FALSE
	set_movement_target(controller, target)

/datum/ai_behavior/use_on_object/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	controller.ai_interact(target = target, combat_mode = FALSE)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/give
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH


/datum/ai_behavior/give/setup(datum/ai_controller/controller, target_key)
	. = ..()
	set_movement_target(controller, controller.blackboard[target_key])

/datum/ai_behavior/give/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/mob/living/pawn = controller.pawn
	var/obj/item/held_item = pawn.get_active_held_item()
	var/atom/target = controller.blackboard[target_key]

	if(!held_item) //if held_item is null, we pretend that action was successful
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	if(QDELETED(target) || !target.IsReachableBy(pawn))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/mob/living/living_target = target
	if(!isliving(living_target)) // target should reasonably only ever be set to a living mob
		stack_trace("Tried to give an item to a non-living target!")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/perform_flags = try_to_give_item(controller, living_target, held_item)
	if(perform_flags & AI_BEHAVIOR_FAILED)
		return perform_flags
	controller.PauseAi(1.5 SECONDS)
	living_target.visible_message(
		span_info("[pawn] starts trying to give [held_item] to [living_target]!"),
		span_warning("[pawn] tries to give you [held_item]!")
	)
	if(!do_after(pawn, 1 SECONDS, living_target))
		return AI_BEHAVIOR_DELAY | perform_flags

	perform_flags |= try_to_give_item(controller, living_target, held_item, actually_give = TRUE)
	return AI_BEHAVIOR_DELAY | perform_flags

/datum/ai_behavior/give/proc/try_to_give_item(datum/ai_controller/controller, mob/living/target, obj/item/held_item, actually_give)
	if(QDELETED(held_item) || QDELETED(target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/has_left_pocket = target.can_equip(held_item, ITEM_SLOT_LPOCKET)
	var/has_right_pocket = target.can_equip(held_item, ITEM_SLOT_RPOCKET)
	var/has_valid_hand

	for(var/hand_index in target.get_empty_held_indexes())
		if(target.can_put_in_hand(held_item, hand_index))
			has_valid_hand = TRUE
			break

	if(!has_left_pocket && !has_right_pocket && !has_valid_hand)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	if(!actually_give)
		return AI_BEHAVIOR_DELAY

	if(!has_valid_hand || prob(50))
		target.equip_to_slot_if_possible(held_item, (!has_left_pocket ? ITEM_SLOT_RPOCKET : (prob(50) ? ITEM_SLOT_LPOCKET : ITEM_SLOT_RPOCKET)))
	else
		target.put_in_hands(held_item)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/give/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	controller.clear_blackboard_key(target_key)

/datum/ai_behavior/consume
	action_cooldown = 2 SECONDS

/datum/ai_behavior/consume/perform(seconds_per_tick, datum/ai_controller/controller, target_key, hunger_timer_key)
	var/mob/living/living_pawn = controller.pawn
	var/obj/item/target = controller.blackboard[target_key]
	if(QDELETED(target) || !living_pawn.is_holding(target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	controller.ai_interact(target = living_pawn, combat_mode = FALSE)

	return AI_BEHAVIOR_DELAY | (is_content(living_pawn, target) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/consume/finish_action(datum/ai_controller/controller, succeeded, target_key, hunger_timer_key)
	. = ..()
	if(!succeeded)
		return
	controller.set_blackboard_key(hunger_timer_key, world.time + rand(12 SECONDS, 60 SECONDS))

	var/mob/living/living_pawn = controller.pawn
	var/obj/item/target = controller.blackboard[target_key]
	if(!QDELETED(target) && !DOING_INTERACTION_WITH_TARGET(living_pawn, target))
		controller.clear_blackboard_key(target_key)
		living_pawn.dropItemToGround(target) // drops empty drink glasses
	for(var/obj/item/trash/trash in living_pawn.held_items)
		living_pawn.dropItemToGround(trash) // drops spawned trash items

/// Check if the target is fully consumed, or being actively consumed, or if we're just bored of eating it
/datum/ai_behavior/consume/proc/is_content(mob/living/living_pawm, obj/item/target)
	if(QDELETED(target))
		return TRUE
	if(DOING_INTERACTION_WITH_TARGET(living_pawm, target))
		return TRUE
	if(target.reagents?.total_volume <= 0)
		return TRUE
	// Even if we don't finish it all we can randomly decide to be done
	return prob(10)

// navigate to target item and pick it up if we can
/datum/ai_behavior/navigate_to_and_pick_up
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH
	action_cooldown = 2 SECONDS

/datum/ai_behavior/navigate_to_and_pick_up/setup(datum/ai_controller/controller, target_key, drop_held = TRUE)
	. = ..()
	set_movement_target(controller, controller.blackboard[target_key])

/datum/ai_behavior/navigate_to_and_pick_up/setup(datum/ai_controller/controller, target_key, drop_held = TRUE)
	var/mob/living/living_pawn = controller.pawn
	var/obj/item/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	if(living_pawn.is_holding(target)) // already in hands
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	if(!target.IsReachableBy(living_pawn)) // can't reach it, despite being adjacent
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(living_pawn.get_active_held_item()) // something is in our hands already
		if(!drop_held || !living_pawn.dropItemToGround(living_pawn.get_active_held_item()))
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	controller.ai_interact(target, combat_mode = FALSE)
	return AI_BEHAVIOR_DELAY | (target.loc == living_pawn ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/**
 * Drops items in hands, very important for future behaviors that require the pawn to grab stuff
 */
/datum/ai_behavior/drop_item

/datum/ai_behavior/drop_item/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	var/list/my_held_items = living_pawn.held_items - GetBestWeapon(controller, null, living_pawn.held_items)
	if(!length(my_held_items))
		return AI_BEHAVIOR_FAILED | AI_BEHAVIOR_DELAY
	living_pawn.dropItemToGround(pick(my_held_items))
	return AI_BEHAVIOR_SUCCEEDED | AI_BEHAVIOR_DELAY

/// This behavior involves attacking a target.
/datum/ai_behavior/attack
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM | AI_BEHAVIOR_REQUIRE_REACH

/datum/ai_behavior/attack/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn) || !isturf(living_pawn.loc))
		return AI_BEHAVIOR_DELAY

	var/atom/movable/attack_target = controller.blackboard[BB_ATTACK_TARGET]
	if(!attack_target || !can_see(living_pawn, attack_target, length = controller.blackboard[BB_VISION_RANGE]))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/mob/living/living_target = attack_target
	if(istype(living_target) && (living_target.stat == DEAD))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	set_movement_target(controller, living_target)
	attack(controller, living_target)
	return AI_BEHAVIOR_DELAY

/datum/ai_behavior/attack/finish_action(datum/ai_controller/controller, succeeded)
	. = ..()
	controller.clear_blackboard_key(BB_ATTACK_TARGET)

/// A proc representing when the mob is pushed to actually attack the target. Again, subtypes can be used to represent different attacks from different animals, or it can be some other generic behavior
/datum/ai_behavior/attack/proc/attack(datum/ai_controller/controller, mob/living/living_target)
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn))
		return
	living_pawn.ClickOn(living_target, list())

/// This behavior involves attacking a target.
/datum/ai_behavior/follow
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM

/datum/ai_behavior/follow/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn) || !isturf(living_pawn.loc))
		return AI_BEHAVIOR_DELAY

	var/atom/movable/follow_target = controller.blackboard[BB_FOLLOW_TARGET]
	if(!follow_target || get_dist(living_pawn, follow_target) > controller.blackboard[BB_VISION_RANGE])
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/mob/living/living_target = follow_target
	if(istype(living_target) && (living_target.stat == DEAD))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	set_movement_target(controller, living_target)
	return AI_BEHAVIOR_DELAY

/datum/ai_behavior/follow/finish_action(datum/ai_controller/controller, succeeded)
	. = ..()
	controller.clear_blackboard_key(BB_FOLLOW_TARGET)

/datum/ai_behavior/perform_emote

/datum/ai_behavior/perform_emote/perform(seconds_per_tick, datum/ai_controller/controller, emote, speech_sound)
	. = ..()
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn))
		return AI_BEHAVIOR_INSTANT
	living_pawn.manual_emote(emote)
	if(speech_sound) // Only audible emotes will pass in a sound
		playsound(living_pawn, speech_sound, 80, vary = TRUE, pressure_affected =TRUE, ignore_walls = FALSE)
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/perform_speech

/datum/ai_behavior/perform_speech/perform(seconds_per_tick, datum/ai_controller/controller, speech, speech_sound)
	. = ..()

	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn))
		return AI_BEHAVIOR_INSTANT
	living_pawn.say(speech, forced = "AI Controller")
	if(speech_sound)
		playsound(living_pawn, speech_sound, 80, vary = TRUE)
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/perform_speech_radio

/datum/ai_behavior/perform_speech_radio/perform(seconds_per_tick, datum/ai_controller/controller, speech, obj/item/radio/speech_radio, list/try_channels = list(RADIO_CHANNEL_COMMON))
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn) || !istype(speech_radio) || QDELETED(speech_radio) || !length(try_channels))
		return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_FAILED
	speech_radio.talk_into(living_pawn, speech, pick(try_channels))
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

// Cyberpunk city task behaviors. They intentionally use tg AI controller
// blackboard/movement and do not introduce a separate AI core.

/proc/cyberpunk_city_cardinal_dir_to(atom/source, atom/target)
	var/direction = get_dir(source, target)
	if(direction & NORTH)
		return NORTH
	if(direction & SOUTH)
		return SOUTH
	if(direction & EAST)
		return EAST
	if(direction & WEST)
		return WEST
	return 0

/proc/cyberpunk_city_find_climb_obstacle(mob/living/living_pawn, atom/target)
	if(!istype(living_pawn) || QDELETED(target))
		return null
	var/direction = cyberpunk_city_cardinal_dir_to(living_pawn, target)
	if(!direction)
		return null
	var/turf/next_turf = get_step(living_pawn, direction)
	if(!next_turf || next_turf.density)
		return null
	for(var/atom/movable/obstacle as anything in next_turf)
		if(obstacle.density && !(obstacle.flags_1 & ON_BORDER_1) && HAS_TRAIT(obstacle, TRAIT_CLIMBABLE))
			return obstacle
	return null

/datum/ai_behavior/cyberpunk_set_task_state

/datum/ai_behavior/cyberpunk_set_task_state/perform(seconds_per_tick, datum/ai_controller/controller, new_state)
	controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, new_state)
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/cyberpunk_complete_task

/datum/ai_behavior/cyberpunk_complete_task/perform(seconds_per_tick, datum/ai_controller/controller, result = "completed")
	controller.cyberpunk_complete_city_task(result)
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/cyberpunk_fail_task

/datum/ai_behavior/cyberpunk_fail_task/perform(seconds_per_tick, datum/ai_controller/controller, reason = "failed")
	controller.cyberpunk_fail_city_task(reason)
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/cyberpunk_climb_obstacle
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_climb_obstacle/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn) || !isturf(living_pawn.loc))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/atom/target = controller.blackboard[target_key]
	var/atom/movable/obstacle = cyberpunk_city_find_climb_obstacle(living_pawn, target)
	if(!obstacle)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/direction = cyberpunk_city_cardinal_dir_to(living_pawn, target)
	var/original_density = obstacle.density
	obstacle.set_density(FALSE)
	var/succeeded = step(living_pawn, direction)
	obstacle.set_density(original_density)
	return AI_BEHAVIOR_DELAY | (succeeded ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/cyberpunk_pickup_cargo
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_pickup_cargo/perform(seconds_per_tick, datum/ai_controller/controller)
	if(!controller.cyberpunk_pickup_city_cargo())
		controller.set_blackboard_key(BB_CP_CARGO_STATUS, CP_AI_CARGO_LOST)
		controller.cyberpunk_fail_city_task("cargo unavailable at pickup")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	controller.set_blackboard_key(BB_CP_CARGO_STATUS, CP_AI_CARGO_CARRIED)
	controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_ROUTE_TO_TARGET)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/cyberpunk_deliver_cargo
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_deliver_cargo/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/atom/receiver = controller.blackboard[BB_CP_CARGO_RECEIVER]
	if(!receiver)
		receiver = controller.blackboard[BB_CP_ROUTE_TARGET]
	if(QDELETED(receiver))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/atom/cargo = controller.blackboard[BB_CP_CARGO]
	var/obj/item/cargo_item = cargo
	var/contract_id = controller.blackboard[BB_CP_CONTRACT_ID]
	if(!controller.cyberpunk_has_city_cargo())
		controller.cyberpunk_fail_city_task("cargo lost before unloading")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(!controller.cyberpunk_city_adjacent(receiver))
		controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_ROUTE_TO_TARGET)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	if(controller.cyb_booking)
		if(!controller.cyb_booking.arrive(controller, living_pawn, cargo))
			var/mob/living/carbon/person = cargo
			if(istype(person) && living_pawn.pulling == person)
				person.uncuff()
			controller.cyberpunk_fail_city_task("оформление прервано")
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	if(!controller.cyberpunk_deliver_city_cargo())
		controller.cyberpunk_fail_city_task("local cargo handoff failed")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(istype(cargo_item))
		SSeconomy?.record_cyberpunk_contract_item_in_hands(living_pawn, cargo_item)
	cyberpunk_notify_ai_cargo_delivered(cargo, living_pawn)

	var/datum/cyberpunk_contract/contract = controller.blackboard[BB_CP_CONTRACT_REF]
	if(!contract && contract_id)
		contract = SSeconomy?.get_cyberpunk_contract(contract_id)
	if(contract)
		if(contract.organization_contractor && istype(cargo_item))
			contract.record_organization_delivery(living_pawn, cargo_item)
		contract.add_history("[living_pawn.real_name || living_pawn.name] AI delivery reached [receiver]")
		contract.check_nearby_target(living_pawn)

	controller.set_blackboard_key(BB_CP_CARGO_STATUS, CP_AI_CARGO_DELIVERED)
	if(controller.blackboard_key_exists(BB_CP_ROUTE_RETURN_POINT))
		controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_RETURNING)
	else
		controller.cyberpunk_complete_city_task("cargo delivered")
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_movement/jps/cyberpunk_city
	maximum_length = AI_MAX_PATH_LENGTH * 4
	repath_interval = 1.5 SECONDS

/datum/ai_movement/jps/cyberpunk_city/setup_moveloop(datum/ai_controller/controller, atom/current_movement_target, atom/movable/moving, delay)
	return GLOB.move_manager.add_to_loop(moving, SSai_movement, /datum/move_loop/has_target/jps/cyberpunk_city, MOVEMENT_DEFAULT_PRIORITY, NONE, controller,
		delay, INFINITY, current_movement_target, repath_interval, maximum_length, controller.get_minimum_distance(), controller.get_access(),
		!HAS_TRAIT(moving, TRAIT_SPACEWALK), null, TRUE, diagonal_flags)

/// Preserves the remaining path while someone is leading the NPC.
/datum/move_loop/has_target/jps/cyberpunk_city
	/// Position from which the remaining path is valid.
	var/turf/route_position
	var/turf/blocked_step
	var/retry_blocked_step_at
	/// Reason for the next search after abandoning an existing path.
	var/route_restart_reason
	var/short_route_key
	COOLDOWN_DECLARE(detour_cooldown)

/datum/move_loop/has_target/jps/cyberpunk_city/process()
	if(moving?.pulledby)
		return
	return ..()

/datum/move_loop/has_target/jps/cyberpunk_city/loop_stopped()
	. = ..()
	route_position = null
	blocked_step = null
	route_restart_reason = null
	short_route_key = null

/datum/move_loop/has_target/jps/cyberpunk_city/recalculate_path()
	if(path_request || moving?.pulledby)
		return
	var/turf/origin = get_turf(moving)
	var/datum/ai_controller/ai = extra_info
	var/mob/living/peer = ai?.cyb_wing ? ai.cyb_walking_partner() : null
	var/rejoining = peer && peer.z == origin.z && get_dist(origin, peer) > 1 && peer.loc != peer.ai_controller.blackboard[BB_CP_ROUTE_TARGET]
	var/turf/destination = rejoining ? get_turf(peer) : get_turf(target)
	if(!origin || origin.z != destination?.z)
		return
	if(!rejoining && SSmapping.current_map?.map_name != "Cyberpunk Test")
		. = ..()
		if(path_request)
			route_position = origin
		return
	if(QDELETED(src) || QDELETED(moving) || QDELETED(target) || !COOLDOWN_FINISHED(src, repath_cooldown))
		return

	COOLDOWN_START(src, repath_cooldown, repath_delay)
	access = ai.get_access()
	minimum_distance = rejoining ? 1 : ai.get_minimum_distance()
	var/turf/route_avoid = avoid
	var/mob/living/carbon/human/blocker = cyb_workplace_blocker?.resolve()
	if(blocker?.cyb_occupies_terminal_position() && isturf(blocker.loc))
		route_avoid ||= blocker.loc
	else
		cyb_workplace_blocker = null

	var/list/samples = SSprofiler.cyberpunk_route_samples
	var/list/sample
	var/lookup_started
	if(islist(samples) && length(samples) < 2048)
		lookup_started = TICK_USAGE_REAL
		sample = list(
			"from" = list(origin.x, origin.y, origin.z),
			"to" = list(destination.x, destination.y, destination.z),
			"task" = ai.blackboard[BB_CP_CITY_TASK],
			"phase" = ai.blackboard[BB_CP_CITY_TASK_STATE],
			"reason" = route_restart_reason || (route_position ? "empty_path" : "start"),
			"submitted_at_ds" = world.time,
			"result" = "queued",
			"search_ms" = 0,
			"slices" = 0,
			"scan_steps" = 0,
		)
		samples += list(sample)
	route_restart_reason = null
	route_position = origin

	short_route_key = null
	if(!rejoining && SScyberpunk_city_ai.city_short_routes_enabled && origin != destination && !blocked_step && !route_avoid && !moving.pulling && get_dist(origin, destination) <= 24 && (isturf(target) || istype(target, /obj/effect/cyberpunk_traffic_node) || istype(target, /obj/effect/landmark/cyberpunk_city_point)))
		short_route_key = "[REF(origin)]>[REF(destination)]/[minimum_distance]"
		var/list/shared_path = SScyberpunk_city_ai.city_short_routes[short_route_key]
		var/datum/can_pass_info/pass_info = new(moving, access)
		var/cached = cyb_can_reuse_short_route(origin, shared_path, pass_info)
		var/list/ready_path = cached ? shared_path.Copy() : cyb_build_direct_route(origin, destination, pass_info)
		qdel(pass_info)
		if(length(ready_path))
			// Reused paths already have a private copy. Avoid copying it back into the cache.
			if(cached)
				short_route_key = null
			if(sample)
				sample["result"] = cached ? "cached" : "direct"
				sample["length"] = length(ready_path)
				sample["lookup_ms"] = TICK_USAGE_TO_MS(lookup_started)
			on_finish_pathing(ready_path)
			return

	var/datum/pathfind/jps/cyberpunk_city/request = new
	request.setup(moving, access, max_path_length, simulated_only, route_avoid, on_finish_callbacks, rejoining ? destination : target, minimum_distance, skip_first, diagonal_handling)
	request.route_sample = sample
	request.route_samples = sample ? samples : null
	if(sample)
		sample["lookup_ms"] = TICK_USAGE_TO_MS(lookup_started)
	if(request.start() && SSpathfinder.run_pathfind(request))
		path_request = request
		SEND_SIGNAL(src, COMSIG_MOVELOOP_JPS_REPATH)
		return
	if(sample)
		sample["result"] = "rejected"
	request.cancel()

/datum/move_loop/has_target/jps/cyberpunk_city/on_finish_pathing(list/path)
	if(short_route_key && SScyberpunk_city_ai.city_short_routes_enabled && length(path) && length(path) <= 24)
		var/list/shared_routes = SScyberpunk_city_ai.city_short_routes
		if(!shared_routes[short_route_key] && length(shared_routes) >= 128)
			shared_routes.Cut(1, 2)
		shared_routes[short_route_key] = path.Copy()
	short_route_key = null
	return ..()

/// The caller checks every step with this traveler's current movement rules before sharing a path.
/datum/move_loop/has_target/jps/cyberpunk_city/proc/cyb_can_reuse_short_route(turf/origin, list/route, datum/can_pass_info/pass_info)
	if(!length(route))
		return FALSE
	for(var/turf/next as anything in route)
		if(!next || next.z != origin.z || get_dist(origin, next) != 1 || !cyb_can_take_short_route_step(origin, next, pass_info))
			return FALSE
		origin = next
	return TRUE

/// Try an unobstructed line before allocating a JPS request. A corner that needs a sidestep falls back to JPS.
/datum/move_loop/has_target/jps/cyberpunk_city/proc/cyb_build_direct_route(turf/origin, turf/destination, datum/can_pass_info/pass_info)
	var/distance = get_dist(origin, destination)
	var/list/route = list()
	var/turf/current = origin
	for(var/index in 1 to distance)
		var/x = round(origin.x + (destination.x - origin.x) * index / distance + 0.5)
		var/y = round(origin.y + (destination.y - origin.y) * index / distance + 0.5)
		var/turf/next = locate(x, y, origin.z)
		if(!cyb_can_take_short_route_step(current, next, pass_info))
			return null
		route += next
		current = next
	return route

/datum/move_loop/has_target/jps/cyberpunk_city/proc/cyb_can_take_short_route_step(turf/current, turf/next, datum/can_pass_info/pass_info)
	if(!CAN_STEP(current, next, simulated_only, pass_info, null) || isgroundlessturf(next))
		return FALSE
	var/direction = get_dir(current, next)
	if(!ISDIAGONALDIR(direction))
		return TRUE
	var/turf/vertical_step = get_step(current, direction & (NORTH | SOUTH))
	return CAN_STEP(current, vertical_step, simulated_only, pass_info, null) && !isgroundlessturf(vertical_step) && CAN_STEP(vertical_step, next, simulated_only, pass_info, null)

/datum/pathfind/jps/cyberpunk_city
	var/list/route_sample
	var/list/route_samples

/datum/pathfind/jps/cyberpunk_city/search_step()
	if(!route_sample || route_samples != SSprofiler.cyberpunk_route_samples)
		return ..()
	var/start_tick_usage = TICK_USAGE_REAL
	. = ..()
	route_sample["search_ms"] += TICK_USAGE_TO_MS(start_tick_usage)
	route_sample["slices"]++
	route_sample["scan_steps"] += scanned_tiles

/datum/pathfind/jps/cyberpunk_city/cancel()
	if(route_sample && route_sample["result"] == "queued")
		route_sample["result"] = "cancelled"
	return ..()

/datum/pathfind/jps/cyberpunk_city/hand_back(list/value)
	if(route_sample && route_samples == SSprofiler.cyberpunk_route_samples)
		if(route_sample["result"] == "queued")
			route_sample["result"] = length(value) ? "found" : "no_path"
		route_sample["length"] = length(value)
		route_sample["latency_ms"] = (world.time - route_sample["submitted_at_ds"]) * 100
	route_sample = null
	route_samples = null
	return ..()

/// The second officer retraces the lead's actual steps. JPS is still available for the
/// initial approach, blocked steps, the last adjacent stop and returning from another floor.
/datum/move_loop/has_target/jps/cyberpunk_city/proc/cyb_walk_pair(datum/ai_controller/ai, mob/living/peer, turf/current)
	var/datum/ai_controller/lead = ai.cyb_wing ? peer.ai_controller : ai
	var/list/trail = lead.cyb_trail
	if(!trail)
		return
	if(peer.ai_controller.phantom_body)
		// During a visibility change the two controllers can switch modes on different ticks.
		var/turf/virtual_peer = peer.ai_controller.cyberpunk_city_turf()
		if(virtual_peer?.z == current.z && get_dist(current, virtual_peer) >= 3 && !SScyberpunk_city_ai.crossings[current])
			if(!ai.cyb_wait_started)
				ai.cyb_wait_started = world.time
			return MOVELOOP_NOT_READY
		return
	if(!isturf(peer.loc) || current.z != peer.z)
		return
	var/distance = get_dist(current, peer)
	if(!ai.cyb_wing)
		if(SScyberpunk_city_ai.crossings[current])
			return
		if(distance < 3 && (distance < 2 || can_see(moving, peer, 4)))
			ai.cyb_wait_started = 0
			return
		if(!ai.cyb_wait_started)
			ai.cyb_wait_started = world.time
		moving.setDir(get_dir(current, peer))
		if(world.time < ai.cyb_wait_started + 3 SECONDS)
			return MOVELOOP_NOT_READY
		// Backtrack to the partner instead of choosing another random destination.
		var/turf/back = length(trail) ? trail[length(trail)] : null
		if(back && back != current && get_dist(current, back) == 1 && !SScyberpunk_city_ai.cyb_crossing_wait(current, back) && moving.Move(back, get_dir(current, back)))
			trail.Cut(length(trail))
			route_position = null
			movement_path = null
			return MOVELOOP_SUCCESS
		if(world.time < ai.cyb_wait_started + 5 SECONDS)
			return MOVELOOP_NOT_READY
		ai.cyb_wait_started = 0
		return MOVELOOP_NOT_READY

	if(peer.loc == lead.blackboard[BB_CP_ROUTE_TARGET] && distance <= 2)
		return
	var/index = trail.Find(current)
	if(index)
		trail.Cut(1, index + 1)
	// Never let an independent route to the final stop send the follower ahead of the lead.
	// Rejoin the latest reachable turn, even if a passer-by pushed us off the trail.
	var/turf/footstep
	for(var/i = length(trail), i >= 1, i--)
		var/turf/step_tile = trail[i]
		if(step_tile != peer.loc && get_dist(current, step_tile) == 1 && current.Adjacent(step_tile))
			footstep = step_tile
			break
	if(!footstep)
		if(distance <= 1)
			return MOVELOOP_NOT_READY
		footstep = get_step(current, get_dir(current, peer))
		if(!footstep || !current.Adjacent(footstep) || !footstep.can_cross_safely(moving) || SScyberpunk_city_ai.closed_lanes[footstep])
			// A corner or a wall requires a path back to the partner.
			return
	if(SScyberpunk_city_ai.cyb_crossing_wait(current, footstep))
		ai.cyb_wait_light_until = world.time + 2 SECONDS
		return MOVELOOP_NOT_READY
	if(!moving.Move(footstep, get_dir(current, footstep)))
		return MOVELOOP_NOT_READY
	movement_path = null
	route_position = get_turf(moving)
	return MOVELOOP_SUCCESS

/datum/move_loop/has_target/jps/cyberpunk_city/move()
	if(path_request)
		return MOVELOOP_NOT_READY
	var/turf/current = get_turf(moving)
	var/datum/ai_controller/ai = extra_info
	var/mob/living/carbon/human/cyberpunk_npc/npc = moving
	if(istype(npc) && (npc.sleight_attempt || npc.cyberpsychosis_active))
		return MOVELOOP_NOT_READY
	var/walking = istype(npc) && npc.cyb_walks_city_streets()
	var/mob/living/peer = ai?.cyb_partner ? ai.cyb_walking_partner() : null
	if(istype(npc) && !npc.client && ai)
		var/catching_up = peer && ai.cyb_wing && current.z == peer.z && get_dist(current, peer) >= 3
		if(npc.pulling || ai.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_GUARD)
			npc.cyb_set_travel_gait(FALSE)
		else if(walking)
			npc.cyb_set_travel_gait(peer ? catching_up : (world.time < npc.cyb_fled_until || npc.cyb_walk_delay < 0.4 SECONDS))
		else if(ai.blackboard[BB_CP_LAW_CASE] || ai.blackboard[BB_CP_THREAT_TARGET])
			npc.cyb_set_travel_gait(TRUE)
		// Changing gait updates the controller's physical speed. Use the same
		// tick-aligned interval for the next step and this step's glide.
		delay = ai.movement_delay
		if(peer)
			delay = max(delay, catching_up ? 0.2 SECONDS : 0.3 SECONDS)
		else if(walking && world.time >= npc.cyb_fled_until && !SScyberpunk_city_ai.crossings[current])
			delay = max(delay, npc.cyb_walk_delay)
		delay = CEILING(max(delay, world.tick_lag), world.tick_lag)
	if(peer && !ai.blackboard[BB_CP_ARRIVAL_EXIT])
		var/result = cyb_walk_pair(ai, peer, current)
		if(!isnull(result))
			return result
	if(length(movement_path) && route_position && current != route_position)
		if(!rejoin_route(current))
			route_restart_reason = "displaced"
			movement_path = null
		else if(!length(movement_path))
			return MOVELOOP_NOT_READY
	if(walking && length(movement_path) && SScyberpunk_city_ai.cyb_crossing_wait(current, movement_path[1]))
		ai.cyb_wait_light_until = world.time + 2 SECONDS
		return MOVELOOP_NOT_READY
	. = ..()
	route_position = get_turf(moving)
	if(. == MOVELOOP_SUCCESS)
		blocked_step = null
		if(walking && route_position != current && npc.cyberpunk_staff_slot && ai.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_PATROL && ai.blackboard[BB_CP_STAFF_ACTIVITY] != "patrol" && (npc.cyberpunk_staff_slot.role in list("guard", "police")))
			ai.cyberpunk_staff_activity("patrol", ai.cyb_wing ? null : "Начинаю обход.")
		if(peer && ai.cyb_trail && !ai.cyb_wing && route_position != current)
			var/list/trail = ai.cyb_trail
			if(!length(trail) || trail[length(trail)] != current)
				trail += current
			if(length(trail) > 10)
				trail.Cut(1, 2)

/datum/move_loop/has_target/jps/cyberpunk_city/handle_move_attempt_failure()
	var/turf/current = get_turf(moving)
	var/turf/next_step = movement_path?[1]
	if(current && next_step && current.z != next_step.z)
		// Stepping onto a staircase can put the pawn directly on its landing.
		movement_path = null
		return MOVELOOP_SUCCESS
	if(!QDELETED(src) && current && next_step)
		if(blocked_step != next_step)
			blocked_step = next_step
			retry_blocked_step_at = world.time + 0.5 SECONDS
		if(world.time < retry_blocked_step_at || rejoin_route(current, next_step))
			return MOVELOOP_NOT_READY

	route_restart_reason = "blocked_step"
	movement_path = null
	return ..()

/// Try to join one of the next six waypoints using up to four cardinal steps.
/datum/move_loop/has_target/jps/cyberpunk_city/proc/rejoin_route(turf/origin, turf/obstacle)
	var/turf/destination = get_turf(target)
	if(!origin || origin.z != destination?.z || !length(movement_path))
		return FALSE

	var/end_index = min(length(movement_path), 6) + 1
	var/join_index = movement_path.Find(origin, 1, end_index)
	if(join_index)
		movement_path.Cut(1, join_index + 1)
		return TRUE
	if(!COOLDOWN_FINISHED(src, detour_cooldown))
		return FALSE
	COOLDOWN_START(src, detour_cooldown, repath_delay)

	var/datum/ai_controller/ai = extra_info
	var/datum/can_pass_info/pass_info = new(moving, ai?.get_access() || access)
	var/list/turf/frontier = list(origin)
	var/list/previous = list()
	var/list/distances = list()
	previous[origin] = origin
	distances[origin] = 0

	var/turf/join_tile
	var/read_index = 1
	while(read_index <= length(frontier) && !join_tile)
		var/turf/from = frontier[read_index++]
		var/next_distance = distances[from] + 1
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(from, direction)
			if(!next || previous[next] || next == obstacle || isgroundlessturf(next) || !CAN_STEP(from, next, simulated_only, pass_info, avoid))
				continue
			var/occupied = FALSE
			for(var/mob/living/occupant in next)
				if(occupant.density)
					occupied = TRUE
					break
			if(occupied)
				continue
			previous[next] = from
			join_index = movement_path.Find(next, 1, end_index)
			if(join_index)
				join_tile = next
				break
			if(next_distance < 4)
				distances[next] = next_distance
				frontier += next

	qdel(pass_info)
	if(!join_tile)
		return FALSE
	movement_path.Cut(1, join_index + 1)
	while(join_tile != origin)
		movement_path.Insert(1, join_tile)
		join_tile = previous[join_tile]
	EVLOG_TEXT(moving, EVLOG_CATEGORY_JPS, "City NPC rejoined its existing path with a short detour")
	return TRUE

/datum/ai_behavior/travel_towards/cyberpunk_city
	new_movement_type = /datum/ai_movement/jps/cyberpunk_city

/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent
	required_distance = 1

/datum/ai_behavior/travel_towards/cyberpunk_city/leave_arrivals
	clear_target = TRUE

/datum/ai_movement/jps/cyberpunk_city/z_transition
	max_pathing_attempts = 8

/datum/ai_behavior/travel_towards/cyberpunk_city/z_transition
	new_movement_type = /datum/ai_movement/jps/cyberpunk_city/z_transition

/datum/ai_behavior/travel_towards/cyberpunk_city/z_transition/finish_action(datum/ai_controller/controller, succeeded, target_key)
	var/mob/living/traveler = controller.pawn
	var/turf/approach = controller.blackboard[BB_CP_ROUTE_Z_TRANSITION]
	if(!succeeded && !QDELETED(traveler) && approach && controller.blackboard[BB_CP_CITY_TASK_STATE] == CP_AI_TASK_ROUTE_TO_Z_TRANSITION && controller.current_movement_target == approach)
		if(traveler.z != approach.z)
			controller.cyberpunk_finish_z_leg()
		else if(controller.consecutive_pathing_attempts >= controller.ai_movement.max_pathing_attempts && !cyberpunk_z_transition_is_paused(traveler))
			controller.cyberpunk_finish_z_leg(reject_transition = TRUE)
	return ..()

/proc/cyberpunk_z_transition_is_paused(mob/living/traveler)
	return (!isturf(traveler.loc) || traveler.pulledby || traveler.buckled || !(traveler.mobility_flags & MOBILITY_MOVE) \
		|| traveler.incapacitated || HAS_TRAIT(traveler, TRAIT_AI_MOVEMENT_HALTED) || HAS_TRAIT(traveler, TRAIT_NO_TRANSFORM))

/datum/ai_behavior/cyberpunk_use_z_transition
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_use_z_transition/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	if(cyberpunk_z_transition_is_paused(living_pawn))
		return AI_BEHAVIOR_DELAY

	var/target_z = controller.blackboard[BB_CP_ROUTE_TARGET_Z]
	var/list/edge = controller.blackboard[BB_CP_ROUTE_Z_EDGE]
	if(living_pawn.z == target_z || living_pawn.loc == edge?["exit"])
		controller.cyberpunk_finish_z_leg()
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	var/turf/approach = controller.blackboard[BB_CP_ROUTE_Z_TRANSITION]
	if(living_pawn.loc != approach && living_pawn.loc != edge?["entry"])
		if(living_pawn.z == approach?.z)
			controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_ROUTE_TO_Z_TRANSITION)
		else
			controller.cyberpunk_finish_z_leg()
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/succeeded = cyberpunk_walk_z_edge(living_pawn, edge)
	controller.cyberpunk_finish_z_leg(reject_transition = !succeeded)
	return AI_BEHAVIOR_DELAY | (succeeded ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/cyberpunk_work_task
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_work_task/perform(seconds_per_tick, datum/ai_controller/controller)
	return controller.cyberpunk_work_city_task(max(1, seconds_per_tick))

/datum/ai_controller/proc/cyberpunk_work_city_task(elapsed_seconds)
	var/mob/living/living_pawn = pawn
	var/task = blackboard[BB_CP_CITY_TASK]
	if(!task || (task == CP_AI_TASK_CITY_SCHEDULE && living_pawn.pulledby))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	var/mob/living/carbon/human/cyberpunk_npc/researcher = living_pawn
	if((task == CP_AI_TASK_WORK || task == CP_AI_TASK_PATROL) && world.time >= blackboard["cp_staff_next_care"] && !blackboard[BB_CP_STAFF_DUTY] && istype(researcher) && researcher.cyberpunk_staff_slot?.role == "specialist")
		if(cyb_plan_corporate_care(researcher, blackboard[BB_CP_STAFF_POST]))
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	var/atom/target = blackboard[BB_CP_ROUTE_TARGET]
	if(target && !cyb_city_work_target_reached(target))
		set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_ROUTE_TO_TARGET)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	var/obj/machinery/modular_computer/preset/corporate_terminal/staff_terminal
	if(cyb_staff_terminal_position)
		if(!cyb_staff_terminal_duty_available(researcher))
			cyberpunk_fail_city_task("Corporate terminal position unavailable")
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
		staff_terminal = cyb_staff_terminal.resolve()
		var/facing = get_dir(living_pawn, staff_terminal)
		if(living_pawn.dir != facing)
			living_pawn.setDir(facing)
	if(phantom_body)
		phantom_body.forceMove(cyberpunk_city_turf())
	if(blackboard[BB_CP_STAFF_DUTY])
		return cyb_perform_specialist_duty()
	var/datum/cyberpunk_contract/organization_job = blackboard[BB_CP_CONTRACT_REF]
	if(organization_job?.is_organization_resource_job())
		if(organization_job.collect_organization_resource(living_pawn, target))
			cyberpunk_complete_city_task("Ресурс сдан")
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
		cyberpunk_fail_city_task("Ресурс недоступен")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_CITY_SCHEDULE)
		return AI_BEHAVIOR_DELAY | (cyberpunk_do_scheduled_activity() ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)
	if(cyb_partner && cyb_wait_at_stop())
		return AI_BEHAVIOR_DELAY
	if(task == CP_AI_TASK_PATROL && !phantom_body && istype(researcher) && (researcher.cyberpunk_staff_slot?.role in list("guard", "police")))
		researcher.cyberpunk_staff_slot.look_around(researcher)
	if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_EMERGENCY_RESPONSE && blackboard[BB_CP_STAFF_DISPATCH] && cyb_staff_work_dispatch(living_pawn, get_turf(target)))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	if(!blackboard[BB_CP_CITY_WORK_STARTED])
		set_blackboard_key(BB_CP_CITY_WORK_STARTED, TRUE)
		if(task == CP_AI_TASK_PATROL)
			set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_WORKING)
		if(task == CP_AI_TASK_PATROL && istype(researcher) && !phantom_body)
			researcher.cyb_at_street_stop()
		if(!organization_job?.organization_contractor)
			set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + (blackboard[BB_CP_CITY_TASK_DURATION] || (30 SECONDS)))
		return AI_BEHAVIOR_DELAY
	if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_REPAIR)
		var/atom/repair_target = target
		if(!repair_target?.uses_integrity)
			cyberpunk_fail_city_task("repair target invalid")
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
		if(repair_target.get_integrity() < repair_target.max_integrity)
			repair_target.repair_damage(max(5, round(repair_target.max_integrity * 0.05)) * max(1, elapsed_seconds))
			if(repair_target.get_integrity() < repair_target.max_integrity)
				if(world.time >= blackboard[BB_CP_CITY_TASK_FINISH_AT])
					cyberpunk_fail_city_task("repair timed out")
					return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
				return AI_BEHAVIOR_DELAY
		cyberpunk_complete_city_task("repair completed")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	var/finish_at = blackboard[BB_CP_CITY_TASK_FINISH_AT]
	var/obj/machinery/machine = staff_terminal || target
	var/research_work = istype(researcher) && researcher.cyberpunk_staff_slot?.role == "specialist" && istype(machine) && machine.get_cyberpunk_staff_research_company() == researcher.cyberpunk_corporation_id && blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_WORK
	if(research_work)
		if(!machine.is_operational)
			cyberpunk_fail_city_task("Research terminal went offline")
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
		var/work_started_at = finish_at - (blackboard[BB_CP_CITY_TASK_DURATION] || (30 SECONDS))
		var/next_theory = max(blackboard["cp_staff_next_theory_at"], work_started_at + 15 SECONDS)
		if(world.time >= next_theory && world.time <= finish_at)
			set_blackboard_key("cp_staff_next_theory_at", world.time + 15 SECONDS)
			if(machine.record_ai_theory_tick(living_pawn) && blackboard[BB_CP_STAFF_POST])
				cyberpunk_staff_activity("research", "Приступаю к работе у терминала.")
	if(finish_at && world.time < finish_at)
		if(target && !isturf(target) && !staff_terminal && !research_work && cyberpunk_has_capability(CP_AI_CAP_USE_TERMINAL))
			if(phantom_body)
				cyberpunk_materialize_phantom("work requires physical interaction")
			else if(!istype(researcher) || researcher.cyberpunk_select_work_hand())
				ai_interact(target, combat_mode = FALSE)
		return AI_BEHAVIOR_DELAY

	var/datum/cyberpunk_contract/contract = blackboard[BB_CP_CONTRACT_REF]
	if(contract && istype(living_pawn))
		contract.check_nearby_target(living_pawn)
	cyberpunk_complete_city_task("work finished")
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

//song behaviors

/datum/ai_behavior/setup_instrument

/datum/ai_behavior/setup_instrument/perform(seconds_per_tick, datum/ai_controller/controller, song_instrument_key, song_lines_key)
	var/obj/item/instrument/song_instrument = controller.blackboard[song_instrument_key]
	var/datum/song/song = song_instrument.song
	var/song_lines = controller.blackboard[song_lines_key]

	//just in case- it won't do anything if the instrument isn't playing
	song.stop_playing()
	song.ParseSong(new_song = song_lines)
	song.repeat = 10
	song.volume = song.max_volume - 10
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/play_instrument

/datum/ai_behavior/play_instrument/perform(seconds_per_tick, datum/ai_controller/controller, song_instrument_key)
	var/obj/item/instrument/song_instrument = controller.blackboard[song_instrument_key]
	var/datum/song/song = song_instrument.song

	song.start_playing(controller.pawn)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/find_nearby

/datum/ai_behavior/find_nearby/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/list/possible_targets = list()
	for(var/atom/thing in view(2, controller.pawn))
		if(!thing.mouse_opacity)
			continue
		if(thing.IsObscured())
			continue
		if(isitem(thing))
			var/obj/item/item = thing
			if(item.item_flags & ABSTRACT)
				continue
		possible_targets += thing
	if(!possible_targets.len)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	controller.set_blackboard_key(target_key, pick(possible_targets))
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
