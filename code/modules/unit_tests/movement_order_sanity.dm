/datum/unit_test/movement_order_sanity/Run()
	var/obj/movement_tester/test_obj = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/list/movement_cache = test_obj.movement_order

	var/obj/movement_interceptor/interceptor = allocate(__IMPLIED_TYPE__)
	interceptor.forceMove(locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))

	var/did_move = step(test_obj, EAST)

	TEST_ASSERT(did_move, "Object did not move at all.")
	TEST_ASSERT(QDELETED(test_obj), "Object was not qdeleted.")
	TEST_ASSERT(length(movement_cache) == 4, "Movement order length was not the expected value of 4, got: [length(movement_cache)].\nMovement Log\n[jointext(movement_cache, "\n")]")

	// Due to when the logging takes place, it will always be Move Move > Moved Moved instead of the reality of
	// Move > Moved > Move > Moved
	TEST_ASSERT(findtext(movement_cache[1], "Moving from"),"Movement step 1 was not a Move attempt.\nMovement Log\n[jointext(movement_cache, "\n")]")
	TEST_ASSERT(findtext(movement_cache[2], "Moving from"),"Movement step 2 was not a Move attempt.\nMovement Log\n[jointext(movement_cache, "\n")]")
	TEST_ASSERT(findtext(movement_cache[3], "Moved from"),"Movement step 3 was not a Moved() call.\nMovement Log\n[jointext(movement_cache, "\n")]")
	TEST_ASSERT(findtext(movement_cache[4], "Moved from"),"Movement step 4 was not a Moved() call.\nMovement Log\n[jointext(movement_cache, "\n")]")

/datum/unit_test/cyberpunk_overmap_edge_obstacles/Run()
	var/turf/edge = run_loc_floor_bottom_left
	var/turf/destination = get_step(edge, EAST)
	var/mob/living/carbon/human/mover = allocate(/mob/living/carbon/human/consistent, edge)
	TEST_ASSERT(cyberpunk_overmap_edge_is_clear(mover, edge, EAST), "A clear edge must allow the overmap.")

	var/original_density = destination.density
	destination.set_density(TRUE)
	var/can_exit_toward_wall = cyberpunk_overmap_edge_is_clear(mover, edge, EAST)
	destination.set_density(original_density)
	TEST_ASSERT(!can_exit_toward_wall, "A dense turf must block the overmap.")

	var/obj/structure/closet/blocker = allocate(/obj/structure/closet, destination)
	TEST_ASSERT(!cyberpunk_overmap_edge_is_clear(mover, edge, EAST), "A closed obstacle on the next tile must block the overmap.")
	blocker.forceMove(edge)
	TEST_ASSERT(!cyberpunk_overmap_edge_is_clear(mover, edge, EAST), "The current edge tile must be passable too.")
	blocker.set_density(FALSE)
	TEST_ASSERT(cyberpunk_overmap_edge_is_clear(mover, edge, EAST), "Removing the obstacle must restore the exit.")

/datum/unit_test/cyberpunk_pedestrian_swap
	var/player_move_attempts = 0
	var/player_steps = 0

/datum/unit_test/cyberpunk_pedestrian_swap/Run()
	var/previous_map_name = SSmapping.current_map.map_name
	SSmapping.current_map.map_name = "Cyberpunk Test"
	check_swaps()
	SSmapping.current_map.map_name = previous_map_name

/datum/unit_test/cyberpunk_pedestrian_swap/proc/check_swaps()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/occupied = get_step(start, EAST)
	var/mob/living/carbon/human/consistent/player_mob = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/npc = allocate(__IMPLIED_TYPE__, occupied, CYBERPUNK_CORP_BENN)
	player_mob.move_intent = MOVE_INTENT_WALK
	npc.move_intent = MOVE_INTENT_WALK
	npc.set_combat_mode(FALSE)

	TEST_ASSERT(!npc.CanAllowThrough(player_mob, WEST), "A peaceful pedestrian tile must still be dense to another pedestrian.")
	player_mob.set_combat_mode(TRUE)
	TEST_ASSERT(!step(player_mob, EAST), "A combatant cannot swap with a peaceful NPC.")
	TEST_ASSERT(!step(npc, WEST), "A peaceful NPC cannot swap with a combatant.")
	TEST_ASSERT_EQUAL(player_mob.loc, start, "A blocked combatant must stay on the starting tile.")
	TEST_ASSERT_EQUAL(npc.loc, occupied, "The peaceful blocker must stay on its tile.")
	player_mob.set_combat_mode(FALSE)

	npc.set_combat_mode(TRUE)
	TEST_ASSERT(!step(player_mob, EAST), "An NPC in combat mode blocks swaps.")
	npc.set_combat_mode(FALSE)
	npc.ai_controller.set_blackboard_key(BB_CP_THREAT_TARGET, player_mob)
	TEST_ASSERT(!step(player_mob, EAST), "An NPC with an active threat blocks swaps even with combat mode off.")
	npc.ai_controller.clear_blackboard_key(BB_CP_THREAT_TARGET)

	RegisterSignal(player_mob, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_step))
	TEST_ASSERT(!player_mob.Move(occupied, EAST), "A canceled step must not swap.")
	TEST_ASSERT_EQUAL(npc.loc, occupied, "Canceling the forward step must leave the NPC on its tile.")
	UnregisterSignal(player_mob, COMSIG_MOVABLE_PRE_MOVE)

	ADD_TRAIT(npc, TRAIT_IMMOBILIZED, TRAIT_SOURCE_UNIT_TESTS)
	npc.setDir(NORTH)
	RegisterSignal(player_mob, COMSIG_MOVABLE_ATTEMPTED_MOVE, PROC_REF(count_attempt))
	RegisterSignal(player_mob, COMSIG_MOVABLE_MOVED, PROC_REF(count_step))
	TEST_ASSERT(player_mob.Move(occupied, EAST), "Walking into a peaceful stationary specialist must complete the standard swap.")
	TEST_ASSERT_EQUAL(player_move_attempts, 1, "The bump must not re-enter the player's movement proc.")
	TEST_ASSERT_EQUAL(player_steps, 1, "The swap must emit one successful movement for the player.")
	UnregisterSignal(player_mob, list(COMSIG_MOVABLE_ATTEMPTED_MOVE, COMSIG_MOVABLE_MOVED))
	REMOVE_TRAIT(npc, TRAIT_IMMOBILIZED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_EQUAL(player_mob.loc, occupied, "The moving pedestrian must end on the other pedestrian's tile.")
	TEST_ASSERT_EQUAL(npc.loc, start, "The other pedestrian must move to the starting tile.")
	TEST_ASSERT_EQUAL(player_mob.dir, EAST, "The player must still face in the direction of the step.")
	TEST_ASSERT_EQUAL(npc.dir, NORTH, "The displaced NPC keeps its facing.")
	TEST_ASSERT(!step(npc, EAST), "An NPC must not immediately undo the swap.")

	var/mob/living/carbon/human/consistent/third_pedestrian = allocate(__IMPLIED_TYPE__, start)
	TEST_ASSERT(!step(player_mob, WEST), "A swap must not allow passage through a third pedestrian.")
	TEST_ASSERT_EQUAL(player_mob.loc, occupied, "A failed swap must leave the mover at its starting tile.")
	TEST_ASSERT_EQUAL(npc.loc, start, "A failed swap must return the other pedestrian to its starting tile.")
	TEST_ASSERT_EQUAL(third_pedestrian.loc, start, "The third pedestrian must not be displaced.")

	var/turf/npc_start = get_step(start, NORTH)
	npc.forceMove(npc_start)
	third_pedestrian.set_combat_mode(TRUE)
	TEST_ASSERT(!step(player_mob, WEST), "Combat on the other player body must block a swap.")
	third_pedestrian.set_combat_mode(FALSE)
	TEST_ASSERT(step(player_mob, WEST), "Two peaceful player bodies can swap while walking.")
	TEST_ASSERT_EQUAL(player_mob.loc, start, "The first player must reach the other player's tile.")
	TEST_ASSERT_EQUAL(third_pedestrian.loc, occupied, "The second player must reach the vacated tile.")

	var/turf/npc_destination = get_step(npc_start, EAST)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/other_npc = allocate(__IMPLIED_TYPE__, npc_destination)
	other_npc.set_combat_mode(FALSE)
	TEST_ASSERT(step(npc, EAST), "Two peaceful NPCs can swap while walking.")
	TEST_ASSERT_EQUAL(npc.loc, npc_destination, "The first NPC must reach the other NPC's tile.")
	TEST_ASSERT_EQUAL(other_npc.loc, npc_start, "The second NPC must reach the vacated tile.")

/datum/unit_test/cyberpunk_pedestrian_swap/proc/block_step(datum/source)
	SIGNAL_HANDLER
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/unit_test/cyberpunk_pedestrian_swap/proc/count_attempt(datum/source)
	SIGNAL_HANDLER
	player_move_attempts++

/datum/unit_test/cyberpunk_pedestrian_swap/proc/count_step(datum/source)
	SIGNAL_HANDLER
	player_steps++

/datum/unit_test/cyberpunk_temporary_skill_cleanup/Run()
	var/datum/skill/physical/dexterity/acrobatics/skill = new
	var/datum/skill_perk/perk = skill.perks[1]
	TEST_ASSERT_EQUAL(perk.owner, skill, "The fixture must reproduce the owner reference held by temporary skills.")
	qdel(skill)
	TEST_ASSERT(QDELETED(perk), "Deleting the skill must dispose of its perk datums.")
	TEST_ASSERT_NULL(perk.owner, "Disposing of a perk must release its reference to the deleted skill.")

/datum/unit_test/cyberpunk_jump_from_table/Run()
	var/turf/table_turf = run_loc_floor_bottom_left
	var/turf/landing_turf = get_step(get_step(table_turf, EAST), EAST)
	allocate(/obj/structure/table, table_turf)
	var/mob/living/carbon/human/consistent/jumper = allocate(__IMPLIED_TYPE__, table_turf)
	jumper.add_offsets("jump_from_table_test", x_add = 3, y_add = -2, z_add = 4, animate = FALSE)
	TEST_ASSERT_EQUAL(jumper.pixel_z, jumper.base_pixel_z + 12 + 4, "The jumper must start at table height with its own offset.")

	TEST_ASSERT(jumper.perform_jump_sequence(EAST), "A short jump from a table must reach the open landing turf.")
	TEST_ASSERT_EQUAL(get_turf(jumper), landing_turf, "The jumper must land two tiles east.")
	TEST_ASSERT_EQUAL(jumper.pixel_x, jumper.base_pixel_x + 3, "Landing must preserve the unrelated horizontal offset.")
	TEST_ASSERT_EQUAL(jumper.pixel_y, jumper.base_pixel_y - 2, "Landing must preserve the unrelated vertical offset.")
	TEST_ASSERT_EQUAL(jumper.pixel_z, jumper.base_pixel_z + 4, "Landing must clear only the table elevation.")

/datum/unit_test/shuttle_missing_destination/Run()
	var/obj/docking_port/mobile/shuttle = new(run_loc_floor_bottom_left)
	var/list/ripple_turfs = shuttle.ripple_area(null)
	var/docking_result = shuttle.initiate_docking(null)
	qdel(shuttle, force = TRUE)

	TEST_ASSERT(islist(ripple_turfs) && !length(ripple_turfs), "A missing destination must not produce landing ripples.")
	TEST_ASSERT_EQUAL(docking_result, DOCKING_NULL_DESTINATION, "Docking must return the missing-destination error.")

/obj/movement_tester
	name = "movement debugger"
	var/list/movement_order = list()

/obj/movement_tester/Move(atom/newloc, direct, glide_size_override, z_movement_flags)
	movement_order += "Moving from ([loc.x], [loc.y]) to [newloc ? "([newloc.x], [newloc.y])" : "NULL"]"
	return ..()

/obj/movement_tester/doMove(atom/destination)
	movement_order += "Abstractly Moving from ([loc.x], [loc.y]) to [destination ? "([destination.x], [destination.y])" : "NULL"]"
	return ..()

/obj/movement_tester/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	movement_order += "Moved from ([old_loc.x], [old_loc.y]) to [loc ? "([loc.x], [loc.y])" : "NULL"]"
	return ..()

/obj/movement_interceptor
	name = "movement interceptor"

/obj/movement_interceptor/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/connect_loc, list(COMSIG_ATOM_ENTERED = PROC_REF(on_crossed)))

/obj/movement_interceptor/proc/on_crossed(datum/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(src == arrived)
		return

	qdel(arrived)

/datum/unit_test/cyberpunk_service_z_links/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/other_level
	for(var/check_z in 1 to world.maxz)
		if(check_z != start.z && !(check_z in SSmapping.get_connected_levels(start.z)))
			other_level = locate(start.x, start.y, check_z)
			break
	if(!other_level)
		TEST_NOTICE(src, "No independent Z level exists; cross-stack graph assertions require a multi-stack test map.")
		return
	TEST_ASSERT(!cyberpunk_service_z_connected(start.z, other_level.z, list()), "Disconnected stacks must not be serviceable without a physical link.")
	var/list/edge = list("entry" = start, "exit" = other_level)
	var/list/edges = list(edge)
	TEST_ASSERT(cyberpunk_service_z_connected(start.z, other_level.z, edges), "A physical link must permit cross-Z service dispatch.")
	var/list/rejected = list()
	rejected[cyberpunk_service_z_edge_key(edge)] = TRUE
	TEST_ASSERT(!cyberpunk_service_z_connected(start.z, other_level.z, edges, rejected), "Failed links must be excluded from route planning.")
	edges += list(list("entry" = run_loc_floor_top_right, "exit" = other_level))
	TEST_ASSERT(cyberpunk_service_z_connected(start.z, other_level.z, edges, rejected), "Rejecting one link must not reject another entry on the same floor.")

/datum/unit_test/cyberpunk_service_z_progress/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/levels = list()
	for(var/check_z in 1 to world.maxz)
		if(check_z != start.z)
			levels += check_z
	if(length(levels) < 2)
		TEST_NOTICE(src, "Three Z levels are needed to test forward progress.")
		return
	var/turf/middle = locate(start.x, start.y, levels[1])
	var/turf/destination = locate(start.x, start.y, levels[2])
	var/turf/far_entry = locate(min(start.x + 4, world.maxx), start.y, middle.z)
	var/list/backward = list("entry" = middle, "exit" = start)
	var/list/forward = list("entry" = far_entry, "exit" = destination)
	var/list/edges = list(list("entry" = start, "exit" = middle), backward, forward)
	TEST_ASSERT(!cyberpunk_service_z_connected(start.z, middle.z, list()), "Stack membership alone must not authorize travel.")
	TEST_ASSERT_EQUAL(cyberpunk_service_z_next_edge(middle, destination, edges), forward, "A nearby reverse ladder must not win over a route toward the destination.")

/datum/unit_test/cyberpunk_city_route_reuse/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/blocked = get_step(start, EAST)
	var/turf/rejoin = get_step(blocked, EAST)
	var/turf/destination = get_step(rejoin, EAST)
	var/mob/living/carbon/human/consistent/traveler = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/consistent/leader = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	var/obj/structure/closet/crate/obstacle = allocate(__IMPLIED_TYPE__, blocked)
	obstacle.anchored = TRUE
	var/datum/ai_controller/basic_controller/simple/cyberpunk_city/controller = allocate(__IMPLIED_TYPE__, traveler)
	var/datum/ai_planning_subtree/generic_resist/cyberpunk_city/resistance = allocate(__IMPLIED_TYPE__)
	var/datum/movement_packet/packet = allocate(__IMPLIED_TYPE__, traveler)
	var/datum/move_loop/has_target/jps/cyberpunk_city/route = allocate(__IMPLIED_TYPE__, packet, SSai_movement, traveler, MOVEMENT_DEFAULT_PRIORITY, NONE, controller)
	var/list/original_path = list(blocked, rejoin, destination)
	TEST_ASSERT(route.setup(1, INFINITY, destination, 1.5 SECONDS, 30, 0, list(), TRUE, null, TRUE, DIAGONAL_REMOVE_CLUNKY, original_path), "The test route must be configured.")
	route.route_position = start

	TEST_ASSERT(leader.start_pulling(traveler, GRAB_AGGRESSIVE, supress_message = TRUE), "Start with a real, non-hostile hold.")
	route.process()
	route.recalculate_path()
	TEST_ASSERT(!resistance.SelectBehaviors(controller, 1), "A grab alone must not trigger the civilian's resist action.")
	TEST_ASSERT_EQUAL(traveler.loc, start, "The traveler must stay in place while held.")
	TEST_ASSERT_EQUAL(length(route.movement_path), 3, "The held traveler must keep the original route.")
	TEST_ASSERT_NULL(route.path_request, "A held traveler must not submit a new path request.")
	leader.stop_pulling()
	leader.forceMove(get_step(destination, NORTH))

	TEST_ASSERT_EQUAL(route.move(), MOVELOOP_NOT_READY, "The traveler should give an occupied step time to clear.")
	TEST_ASSERT_EQUAL(route.movement_path[1], blocked, "The first bump must preserve the blocked step for a retry.")
	route.retry_blocked_step_at = world.time
	TEST_ASSERT_EQUAL(route.move(), MOVELOOP_NOT_READY, "The traveler should prepare the local detour after retrying.")
	TEST_ASSERT_EQUAL(length(route.movement_path), 5, "A four-step detour must preserve the final step of the old route.")
	TEST_ASSERT_EQUAL(route.movement_path[4], rejoin, "The short detour must rejoin the second waypoint.")
	TEST_ASSERT_EQUAL(route.movement_path[5], destination, "The old route must resume after rejoining.")
	TEST_ASSERT_NULL(route.path_request, "A successful detour must not submit a full search.")

	traveler.forceMove(rejoin)
	TEST_ASSERT(route.rejoin_route(rejoin), "A traveler placed back on the route should discard its obsolete prefix immediately.")
	TEST_ASSERT_EQUAL(length(route.movement_path), 1, "Only the remaining waypoint should survive rejoining.")

	leader.forceMove(get_step(rejoin, NORTH))
	TEST_ASSERT(leader.start_pulling(traveler, GRAB_PASSIVE, supress_message = TRUE), "The second holder must be able to lead the traveler.")
	controller.cyb_escort_attack_until = world.time + 12 SECONDS
	TEST_ASSERT_EQUAL(resistance.SelectBehaviors(controller, 1), SUBTREE_RETURN_FINISH_PLANNING, "A recent attack must trigger resistance even during a passive hold.")
	TEST_ASSERT(controller.current_behaviors[GET_AI_BEHAVIOR(/datum/ai_behavior/resist)], "The attack response must use the normal resist action.")

/datum/unit_test/cyberpunk_city_short_path/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/between = get_step(start, EAST)
	var/turf/destination = get_step(between, EAST)
	var/mob/living/carbon/human/consistent/traveler = allocate(__IMPLIED_TYPE__, start)
	var/datum/movement_packet/packet = allocate(__IMPLIED_TYPE__, traveler)
	var/datum/move_loop/has_target/jps/cyberpunk_city/route = allocate(__IMPLIED_TYPE__, packet, SSai_movement, traveler, MOVEMENT_DEFAULT_PRIORITY, NONE, null)
	var/datum/can_pass_info/pass_info = allocate(__IMPLIED_TYPE__, traveler, list())
	var/list/direct = route.cyb_build_direct_route(start, destination, pass_info)
	TEST_ASSERT_EQUAL(length(direct), 2, "A clear corridor must produce two steps.")
	TEST_ASSERT_EQUAL(direct[1], between, "A short path must visit the intervening tile.")
	TEST_ASSERT_EQUAL(direct[2], destination, "A short path must reach the destination.")
	TEST_ASSERT(route.cyb_can_reuse_short_route(start, direct, pass_info), "Another city walker must be able to follow a still-open route.")

	var/obj/structure/railing/rail = allocate(__IMPLIED_TYPE__, start)
	rail.setDir(EAST)
	TEST_ASSERT(!route.cyb_can_reuse_short_route(start, direct, pass_info), "A new directional obstacle must invalidate reuse.")
	TEST_ASSERT_NULL(route.cyb_build_direct_route(start, destination, pass_info), "The direct check must defer a blocked corridor to JPS.")
	TEST_ASSERT(!route.cyb_can_reuse_short_route(start, list(destination), pass_info), "A cached path must contain each physical step.")

/datum/unit_test/cyberpunk_city_z_transition_interrupt/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/approach = run_loc_floor_top_right
	var/mob/living/carbon/human/consistent/traveler = allocate(__IMPLIED_TYPE__, start)
	var/datum/ai_controller/controller = allocate(__IMPLIED_TYPE__, traveler)
	var/datum/ai_behavior/cyberpunk_use_z_transition/behavior = allocate(__IMPLIED_TYPE__)
	var/list/edge = list("entry" = approach, "exit" = get_step(start, EAST))
	controller.override_blackboard_key(BB_CP_ROUTE_Z_EDGE, edge)
	controller.set_blackboard_key(BB_CP_ROUTE_Z_TRANSITION, approach)
	controller.set_blackboard_key(BB_CP_ROUTE_TARGET_Z, start.z + 1)
	controller.set_blackboard_key(BB_CP_ROUTE_PHASE, CP_AI_TASK_ROUTE_TO_TARGET)
	controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_USE_Z_TRANSITION)

	ADD_TRAIT(traveler, TRAIT_AI_MOVEMENT_HALTED, TRAIT_SOURCE_UNIT_TESTS)
	var/result = behavior.perform(1, controller)
	REMOVE_TRAIT(traveler, TRAIT_AI_MOVEMENT_HALTED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_EQUAL(result, AI_BEHAVIOR_DELAY, "The traveler must wait when movement is halted.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_CITY_TASK_STATE], CP_AI_TASK_USE_Z_TRANSITION, "A temporary halt must preserve the transition phase.")

	behavior.perform(1, controller)
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_CITY_TASK_STATE], CP_AI_TASK_ROUTE_TO_Z_TRANSITION, "A displaced traveler on the same floor must approach the same transition again.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_Z_TRANSITION], approach, "Displacement must preserve the selected approach.")
	TEST_ASSERT_NULL(controller.blackboard[BB_CP_ROUTE_Z_REJECTED], "A temporary halt or displacement must not blacklist the transition.")

	traveler.forceMove(approach)
	controller.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_USE_Z_TRANSITION)
	behavior.perform(1, controller)
	var/list/rejected = controller.blackboard[BB_CP_ROUTE_Z_REJECTED]
	TEST_ASSERT(rejected?[cyberpunk_service_z_edge_key(edge)], "Attempting an unusable transition at its entrance must blacklist it.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_CITY_TASK_STATE], CP_AI_TASK_ROUTE_TO_TARGET, "A failed transition must return control to the route planner.")

/datum/unit_test/cyberpunk_law_z_follow/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/other_floor
	for(var/level in SSmapping.get_connected_levels(start))
		if(level != start.z)
			other_floor = locate(start.x, start.y, level)
			break
	var/can_witness_transition = !!other_floor
	if(!other_floor && world.maxz > 1)
		other_floor = locate(start.x, start.y, start.z == 1 ? 2 : 1)
	if(!other_floor)
		TEST_NOTICE(src, "A second Z level is required to test pursuit.")
		return
	var/mob/living/carbon/human/cyberpunk_npc/corporate_guard/guard = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/consistent/suspect = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	var/turf/last_seen = get_turf(suspect)
	var/datum/ai_controller/controller = guard.ai_controller
	controller.cyb_report_law_case(last_seen, suspect, "test pursuit", 4, officer_injured = TRUE)
	var/datum/cyberpunk_law_case/incident = controller.blackboard[BB_CP_LAW_CASE]
	incident.z_edge = list("entry" = start, "exit" = last_seen)
	if(can_witness_transition)
		SEND_SIGNAL(suspect, COMSIG_MOVABLE_Z_CHANGED, last_seen, other_floor, TRUE)
	else
		controller.cyb_report_law_case(other_floor, suspect, "test pursuit", 4, officer_injured = TRUE)
	TEST_ASSERT_EQUAL(incident.last_seen, other_floor, "A known transition must replace the stale tile on the previous floor.")
	TEST_ASSERT_EQUAL(incident.z_follow_until, world.time + 20 SECONDS, "A known transition must grant time to follow.")
	TEST_ASSERT_NULL(incident.z_edge, "A new destination floor invalidates the old route.")
	TEST_ASSERT_EQUAL(controller.get_expected_ai_status(), AI_STATUS_ON, "The pursuing guard must stay active during the grace period.")
	controller.on_last_client_left_z()
	TEST_ASSERT_EQUAL(controller.ai_status, AI_STATUS_ON, "The last client leaving cannot shut off a guard pursuing across Z levels.")
	controller.cyb_clear_law_case()

/datum/unit_test/cyberpunk_staff_console_work_hand/Run()
	var/turf/approach = run_loc_floor_bottom_left
	var/staff_type = /mob/living/carbon/human/cyberpunk_npc/corporate_specialist
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "acting", CYBERPUNK_CORP_BENN, staff_type, list(approach))
	var/mob/living/carbon/human/cyberpunk_npc/npc = allocate(staff_type, approach, CYBERPUNK_CORP_BENN, slot)
	var/obj/item/storage/briefcase/cyberpunk_representative/briefcase = npc.get_active_held_item()
	TEST_ASSERT(istype(briefcase), "The acting representative starts with a briefcase in the active hand.")
	var/obj/machinery/modular_computer/preset/corporate_terminal/benn/console = allocate(__IMPLIED_TYPE__, get_step(approach, EAST))
	console.cpu.shutdown_computer(loud = FALSE)
	var/start_integrity = console.get_integrity()
	var/datum/ai_controller/controller = npc.ai_controller
	TEST_ASSERT(controller.cyberpunk_has_capability(CP_AI_CAP_USE_TERMINAL), "The acting representative must be able to use the terminal.")
	controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, console, null, null, 2 MINUTES, approach)
	controller.set_blackboard_key(BB_CP_CITY_WORK_STARTED, TRUE)

	var/obj/item/storage/briefcase/empty/second_briefcase = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(npc.put_in_inactive_hand(second_briefcase), "Fill the second hand with another briefcase.")
	npc.next_move = 0
	controller.cyberpunk_work_city_task(1)
	TEST_ASSERT(!console.cpu.enabled, "With a briefcase in each hand the NPC must skip using the console.")
	TEST_ASSERT_EQUAL(console.get_integrity(), start_integrity, "Skipping the interaction must preserve the console.")
	TEST_ASSERT(npc.is_holding(briefcase) && npc.is_holding(second_briefcase), "The NPC must keep both briefcases.")

	var/obj/item/crowbar/tool = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(npc.temporarilyRemoveItemFromInventory(second_briefcase), "Free the second hand for an ordinary item.")
	TEST_ASSERT(npc.put_in_inactive_hand(tool), "Fill the second hand with an item the NPC can put down.")
	npc.next_move = 0
	controller.cyberpunk_work_city_task(1)
	var/console_started = console.cpu.enabled
	console.cpu.shutdown_computer(loud = FALSE)
	TEST_ASSERT_EQUAL(tool.loc, approach, "The NPC must put the spare item on the ground.")
	TEST_ASSERT_NULL(npc.get_active_held_item(), "The NPC must switch to the empty hand.")
	TEST_ASSERT(npc.is_holding(briefcase), "The briefcase must stay in the other hand.")
	TEST_ASSERT(console_started, "The NPC must turn the terminal on with the empty hand.")
	TEST_ASSERT_EQUAL(console.get_integrity(), start_integrity, "Operating the terminal must preserve its integrity.")

	TEST_ASSERT(npc.put_in_active_hand(tool), "Give the NPC a tool in the working hand.")
	TEST_ASSERT(npc.swap_hand(npc.get_held_index_of_item(briefcase), silent = TRUE), "Select the other item before requesting the tool.")
	TEST_ASSERT(npc.cyberpunk_select_work_hand(tool), "The NPC must find the selected tool in its other hand.")
	TEST_ASSERT_EQUAL(npc.get_active_held_item(), tool, "A task that needs a tool must select that tool.")

/datum/unit_test/cyberpunk_corporate_console_care/Run()
	var/turf/approach = run_loc_floor_bottom_left
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "specialist", CYBERPUNK_CORP_RYAZNOV, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov, list(approach))
	var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov/specialist = allocate(__IMPLIED_TYPE__, approach, CYBERPUNK_CORP_RYAZNOV, slot)
	var/obj/machinery/modular_computer/preset/corporate_terminal/ryaznov/console = allocate(__IMPLIED_TYPE__, get_step(approach, EAST))
	var/obj/item/modular_computer/processor/computer = console.cpu
	TEST_ASSERT(computer, "A mapped corporate workstation needs an internal computer.")
	TEST_ASSERT(!cyb_staff_machine_needs_repair(console), "An undamaged console must not be sent for repairs.")
	var/datum/ai_controller/controller = specialist.ai_controller
	controller.cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, console, null, null, 5 MINUTES, approach)
	controller.set_blackboard_key(BB_CP_CITY_WORK_STARTED, TRUE)
	computer.update_integrity(computer.max_integrity * 0.4)
	TEST_ASSERT_EQUAL(console.get_integrity(), console.max_integrity, "The fault is only in the internal computer.")
	TEST_ASSERT(controller.cyberpunk_work_city_task(1) & AI_BEHAVIOR_SUCCEEDED, "Routine research must yield to nearby repair without waiting for the shift to end.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_STAFF_DUTY], "corporate_repair", "A technician must notice a damaged internal computer.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_TARGET], console, "The technician must take the workstation as the repair target.")
	TEST_ASSERT(cyb_staff_restore_machine(console), "Corporate repair must restore the internal computer.")
	TEST_ASSERT_EQUAL(computer.get_integrity(), computer.max_integrity, "The CPU must be repaired as well as the housing.")
	console.set_machine_stat(console.machine_stat | BROKEN)
	TEST_ASSERT(cyb_staff_machine_needs_repair(console), "A broken machine flag is a fault even at full integrity.")
	TEST_ASSERT(cyb_staff_restore_machine(console), "Repair must clear the broken flag.")
	TEST_ASSERT(!(console.machine_stat & BROKEN), "The repaired workstation must no longer be broken.")

/datum/unit_test/cyberpunk_corporate_equipment_care/Run()
	var/turf/approach = run_loc_floor_bottom_left
	var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov/specialist = allocate(__IMPLIED_TYPE__, approach)
	var/obj/machinery/rnd/production/techfab/ryaznov/fabricator = allocate(__IMPLIED_TYPE__, get_step(approach, NORTH))
	var/obj/machinery/rnd/server/ryaznov/server = allocate(__IMPLIED_TYPE__, get_step(fabricator, NORTH))
	var/obj/machinery/vending/cyberpunk_corporate/ryaznov/vendor = allocate(__IMPLIED_TYPE__, get_step(approach, EAST))
	vendor.cyberpunk_corporate_vendor_id = CYBERPUNK_CORP_RYAZNOV
	fabricator.update_integrity(fabricator.max_integrity - 5)
	server.update_integrity(server.max_integrity - 5)
	vendor.tilted = TRUE
	var/datum/ai_controller/controller = specialist.ai_controller
	TEST_ASSERT(controller.cyb_plan_corporate_care(specialist, approach), "A fallen corporate vendor must be serviced even at full integrity.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_TARGET], vendor, "A fallen vendor takes priority over nearby minor damage.")
	vendor.untilt()
	controller.cyberpunk_clear_city_task()
	controller.clear_blackboard_key("cp_staff_next_care")
	TEST_ASSERT(controller.cyb_plan_corporate_care(specialist, approach), "Minor structural damage must trigger repairs.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_TARGET], fabricator, "The nearest damaged machine must be selected.")
	TEST_ASSERT(cyb_staff_restore_machine(fabricator), "The fabricator must be restored.")
	controller.cyberpunk_clear_city_task()
	controller.clear_blackboard_key("cp_staff_next_care")
	TEST_ASSERT(controller.cyb_plan_corporate_care(specialist, approach), "The specialist must move on to the damaged R&D server.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_TARGET], server, "Repaired machines must no longer be selected.")

/datum/unit_test/cyberpunk_avi_cargo_location/Run()
	var/obj/vehicle/ridden/cyberpunk/avi/courier = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/loaded = allocate(__IMPLIED_TYPE__, courier)
	var/obj/item/not_loaded = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	courier.avi_dropoff_turf = run_loc_floor_top_right
	courier.avi_cargo = list(loaded, not_loaded)
	TEST_ASSERT(!courier.cyberpunk_avi_unload_cargo(), "Cargo cannot unload before the courier arrives.")
	TEST_ASSERT_EQUAL(loaded.loc, courier, "Cargo must remain aboard before arrival.")
	courier.forceMove(run_loc_floor_top_right)
	TEST_ASSERT(courier.cyberpunk_avi_unload_cargo(), "The delivery must finish after unloading cargo.")
	TEST_ASSERT_EQUAL(loaded.loc, run_loc_floor_top_right, "Loaded cargo must arrive at the destination.")
	TEST_ASSERT_EQUAL(not_loaded.loc, run_loc_floor_bottom_left, "Unloaded cargo must not teleport to the destination.")

/datum/unit_test/cyberpunk_staff_credentials_and_patrol/Run()
	var/turf/post = run_loc_floor_bottom_left
	var/turf/next_tile = get_step(post, EAST)
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/corporate_guard
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "guard", "starlight", guard_type, list(post))
	var/mob/living/carbon/human/cyberpunk_npc/guard = allocate(guard_type, post, "starlight", slot)
	var/mob/living/carbon/human/cyberpunk_npc/security/officer = allocate(__IMPLIED_TYPE__, next_tile)
	TEST_ASSERT(guard.has_cyberpunk_crypto_access("corp:starlight:basic"), "A staff member must carry access accepted by their company's doors.")
	TEST_ASSERT(!guard.has_cyberpunk_crypto_access("corp:benn:basic"), "A company badge must not give access to other companies.")
	TEST_ASSERT(officer.has_cyberpunk_crypto_access("city:police"), "Police must carry a valid police credential.")
	var/datum/ai_controller/controller = guard.ai_controller
	controller.set_blackboard_key(BB_CP_STAFF_POST, post)
	controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, next_tile, null)
	TEST_ASSERT(!controller.cyb_city_work_target_reached(next_tile), "An adjacent patrol tile must not count as already visited.")
	guard.forceMove(next_tile)
	TEST_ASSERT(controller.cyb_city_work_target_reached(next_tile), "The assigned tile must count once actually reached.")
	controller.override_blackboard_key("cp_staff_last_assault", list("expires" = 1))
	controller.override_blackboard_key("cp_staff_last_assault", list("expires" = 2))
	TEST_ASSERT_EQUAL(controller.blackboard["cp_staff_last_assault"]["expires"], 2, "A new assault record must replace the previous list.")

/datum/unit_test/cyberpunk_staff_office_door/Run()
	var/turf/approach = run_loc_floor_bottom_left
	var/turf/doorway = get_step(approach, EAST)
	var/obj/machinery/door/airlock/instant/door = allocate(__IMPLIED_TYPE__, doorway)
	door.req_access = list("corp:starlight:basic")
	door.cyberpunk_requires_device_key = TRUE
	door.set_machine_stat(door.machine_stat & ~NOPOWER)
	var/datum/weakref/door_ref = WEAKREF(door)
	GLOB.cyberpunk_role_device_targets += door_ref
	var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/starlight/specialist = allocate(__IMPLIED_TYPE__, approach)
	var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/benn/outsider = allocate(__IMPLIED_TYPE__, approach)
	GLOB.cyberpunk_role_device_targets -= door_ref

	var/datum/can_pass_info/staff_pass = allocate(__IMPLIED_TYPE__, specialist)
	var/datum/can_pass_info/outsider_pass = allocate(__IMPLIED_TYPE__, outsider)
	staff_pass.path_link_cache = list()
	staff_pass.path_blocker_cache = list()
	outsider_pass.path_link_cache = list()
	outsider_pass.path_blocker_cache = list()
	TEST_ASSERT(door.density, "The office door must start closed.")
	TEST_ASSERT(!approach.LinkBlockedWithAccess(doorway, staff_pass), "The specialist's issued keys must allow a route through the closed office.")
	TEST_ASSERT(approach.LinkBlockedWithAccess(doorway, outsider_pass), "Another corporation's badge must not admit its specialist.")

	specialist.last_bumped = world.time - 1 SECONDS
	specialist.Bump(door)
	TEST_ASSERT(!door.density, "The specialist must be able to bump-open their own office.")
	outsider_pass.path_link_cache = list()
	outsider_pass.path_blocker_cache = list()
	TEST_ASSERT(!approach.LinkBlockedWithAccess(doorway, outsider_pass), "A new search slice must see the door open.")

/datum/unit_test/cyberpunk_jps_directional_links/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/east = get_step(start, EAST)
	var/turf/north = get_step(start, NORTH)
	var/obj/structure/railing/rail = allocate(__IMPLIED_TYPE__, start)
	rail.setDir(EAST)
	var/datum/can_pass_info/pass_info = allocate(__IMPLIED_TYPE__)
	pass_info.path_link_cache = list()
	pass_info.path_blocker_cache = list()

	TEST_ASSERT(start.LinkBlockedWithAccess(east, pass_info), "A railing must block its marked edge.")
	TEST_ASSERT(!start.LinkBlockedWithAccess(north, pass_info), "A blocked edge must not block other directions on the same turf.")
	TEST_ASSERT(start.LinkBlockedWithAccess(east, pass_info), "A repeated edge check must preserve the blocked result.")
	rail.setDir(NORTH)
	pass_info.path_link_cache = list()
	pass_info.path_blocker_cache = list()
	TEST_ASSERT(!start.LinkBlockedWithAccess(east, pass_info), "A new search slice must see the railing's new direction.")
	TEST_ASSERT(start.LinkBlockedWithAccess(north, pass_info), "A new search slice must check a newly blocked direction.")

/datum/unit_test/cyberpunk_smooth_freight_custody/Run()
	var/turf/pickup = run_loc_floor_bottom_left
	var/turf/dropoff = get_step(pickup, EAST)
	var/obj/vehicle/ridden/cyberpunk/cargo/mule = allocate(__IMPLIED_TYPE__, pickup)
	var/obj/item/mule_cargo = allocate(__IMPLIED_TYPE__, pickup)
	TEST_ASSERT(mule.start_cyberpunk_mule_delivery(pickup, dropoff, list(mule_cargo)), "The mule must register a delivery loop.")
	var/datum/move_loop/cyberpunk_freight/mule_loop = mule.freight_move_loop
	TEST_ASSERT_NOTNULL(mule_loop, "The mule must use the dedicated move loop.")
	mule_loop.move()
	TEST_ASSERT_EQUAL(mule_cargo.loc, mule, "The mule must physically load cargo.")
	mule_loop.move()
	TEST_ASSERT_EQUAL(mule.loc, dropoff, "A movement iteration must move the mule to the next tile.")
	TEST_ASSERT_EQUAL(mule_cargo.loc, mule, "The cargo must stay aboard for the movement iteration.")
	TEST_ASSERT_EQUAL(mule.glide_size, DELAY_TO_GLIDE_SIZE(mule_loop.delay), "Glide must use the same delay as the movement loop.")
	mule_loop.move()
	TEST_ASSERT_EQUAL(mule_cargo.loc, dropoff, "The mule must unload after reaching its destination.")
	qdel(mule)
	TEST_ASSERT(QDELETED(mule_loop), "Deleting a mule must remove its scheduled movement.")

	var/obj/vehicle/ridden/cyberpunk/avi/warehouse/restock_drone/drone = allocate(__IMPLIED_TYPE__, pickup)
	var/obj/item/drone_cargo = allocate(__IMPLIED_TYPE__, pickup)
	TEST_ASSERT(drone.start_cyberpunk_avi_delivery(pickup, dropoff, list(drone_cargo)), "A restock drone must register a delivery loop.")
	var/datum/move_loop/cyberpunk_freight/drone_loop = drone.freight_move_loop
	TEST_ASSERT_NOTNULL(drone_loop, "The restock drone must use the dedicated move loop.")
	TEST_ASSERT_EQUAL(drone.animate_movement, SLIDE_STEPS, "The restock drone must interpolate its tile changes.")
	drone_loop.move()
	TEST_ASSERT_EQUAL(drone_cargo.loc, drone, "The restock drone must physically load cargo.")
	drone.avi_route_destination = dropoff
	drone.avi_route_path = list(dropoff)
	drone_loop.move()
	TEST_ASSERT_EQUAL(drone.loc, dropoff, "A restock drone must follow the stored path.")
	TEST_ASSERT_EQUAL(drone_cargo.loc, drone, "The restock cargo must stay aboard while moving.")
	drone_loop.move()
	TEST_ASSERT_EQUAL(drone_cargo.loc, dropoff, "The restock drone must unload at the destination.")

/datum/unit_test/cyberpunk_avi_direct_path/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/first_step = get_step(start, EAST)
	var/turf/destination = get_step(first_step, EAST)
	var/obj/vehicle/ridden/cyberpunk/avi/courier = allocate(__IMPLIED_TYPE__, start)
	var/list/direct = courier.cyberpunk_avi_direct_path(start, destination, INFINITY)
	TEST_ASSERT_EQUAL(length(direct), 2, "A clear flight must cross two adjacent tiles.")
	TEST_ASSERT_EQUAL(direct[1], first_step, "The aircraft must take an ordinary step along the corridor.")
	TEST_ASSERT_EQUAL(direct[2], destination, "The direct route must reach the requested tile.")

	var/obj/structure/closet/crate/obstacle = allocate(__IMPLIED_TYPE__, destination)
	obstacle.anchored = TRUE
	direct = courier.cyberpunk_avi_direct_path(start, destination, INFINITY)
	TEST_ASSERT_EQUAL(length(direct), 1, "The clear prefix must stop before an occupied landing.")
	TEST_ASSERT_EQUAL(direct[1], first_step, "A direct route must not cross a dense obstacle.")
	TEST_ASSERT(!length(courier.cyberpunk_avi_direct_path(start, destination, 0)), "An exhausted tick budget must defer the direct route.")

/datum/unit_test/cyberpunk_avi_blocked_transition/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/destination = run_loc_floor_top_right
	var/obj/vehicle/ridden/cyberpunk/avi/courier = allocate(__IMPLIED_TYPE__, start)
	var/list/blocked_edge = list("entry" = start, "exit" = null, "up" = TRUE)
	courier.avi_route_destination = destination
	courier.avi_route_leg = start
	courier.avi_route_edge = blocked_edge
	courier.cyberpunk_avi_step_towards(destination)
	TEST_ASSERT_NULL(courier.avi_route_edge, "A rejected transition must be released so the aircraft can try another.")
	var/list/rejected = courier.avi_route_rejected
	TEST_ASSERT(rejected?[cyberpunk_service_z_edge_key(blocked_edge)], "The aircraft must remember the blocked transition.")
	TEST_ASSERT_EQUAL(courier.avi_blocked_route_retry, world.time + 1 SECONDS, "The aircraft must wait briefly before its next approach.")

/datum/unit_test/cyberpunk_avi_path_generation/Run()
	var/obj/vehicle/ridden/cyberpunk/avi/courier = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	courier.avi_route_generation = 2
	courier.avi_route_pending = TRUE
	courier.cyberpunk_avi_path_ready(1, list(run_loc_floor_top_right))
	TEST_ASSERT(courier.avi_route_pending, "An old callback must not complete the new route request.")
	TEST_ASSERT_NULL(courier.avi_route_path, "An old route must not replace the current path.")
	var/list/current_path = list(run_loc_floor_top_right)
	courier.cyberpunk_avi_path_ready(2, current_path)
	TEST_ASSERT_EQUAL(courier.avi_route_path, current_path, "The current callback must install the new route.")
	courier.cyberpunk_avi_path_ready(2, null)
	TEST_ASSERT_EQUAL(courier.avi_route_path, current_path, "A duplicate callback must not clear a finished request.")

	courier.avi_route_generation++
	courier.avi_route_pending = TRUE
	courier.avi_route_destination = run_loc_floor_top_right
	courier.avi_route_climb_attempted = TRUE
	var/expected_retry = world.time + 5 SECONDS
	courier.cyberpunk_avi_path_ready(courier.avi_route_generation, null)
	TEST_ASSERT_EQUAL(courier.avi_blocked_route_retry, expected_retry, "An exhausted route must wait before searching the same leg again.")

/datum/unit_test/cyberpunk_dungeon_marker_cleanup/Run()
	var/datum/cyberpunk_dungeon_instance/dungeon = allocate(/datum/cyberpunk_dungeon_instance)
	dungeon.reservation = allocate(/datum/turf_reservation/cyberpunk_dungeon)
	var/obj/effect/landmark/cyberpunk_dungeon/start/entrance = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/effect/landmark/cyberpunk_dungeon/exit/reward = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	dungeon.dungeon_landmarks = list(entrance, reward)

	TEST_ASSERT(dungeon.spawn_content(), "The dungeon failed to consume its markers.")
	TEST_ASSERT_EQUAL(dungeon.start_turf, run_loc_floor_bottom_left, "The entrance position should survive marker removal.")
	TEST_ASSERT_EQUAL(dungeon.reward_turf, run_loc_floor_top_right, "The reward position should survive marker removal.")
	TEST_ASSERT(QDELETED(entrance) && QDELETED(reward), "Both consumed markers must be deleted.")
	TEST_ASSERT(!length(dungeon.dungeon_landmarks), "The dungeon must release its references to deleted markers.")

/datum/unit_test/cyberpunk_city_cargo_custody/Run()
	var/mob/living/carbon/human/consistent/carrier = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/ai_controller/controller = allocate(/datum/ai_controller, carrier)
	controller.set_blackboard_key(BB_CP_AI_CAPABILITIES, CP_AI_CAP_CARGO_SLOT)
	var/obj/item/cargo = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	controller.set_blackboard_key(BB_CP_CARGO, cargo)
	controller.set_blackboard_key(BB_CP_CARGO_RECEIVER, run_loc_floor_top_right)
	TEST_ASSERT(controller.cyberpunk_pickup_city_cargo(), "A cargo-slot carrier must load its item.")
	TEST_ASSERT_EQUAL(cargo.loc, carrier, "A cargo slot must contain the actual item.")
	TEST_ASSERT(controller.cyberpunk_has_city_cargo(), "Loaded cargo must be recognized.")
	cargo.forceMove(run_loc_floor_top_right)
	controller.set_blackboard_key(BB_CP_CARGO_STATUS, CP_AI_CARGO_CARRIED)
	TEST_ASSERT(!controller.cyberpunk_has_city_cargo(), "The carried flag must not substitute for possession.")
	TEST_ASSERT(!controller.cyberpunk_deliver_city_cargo(), "Missing cargo must not be teleported to a recipient.")
	TEST_ASSERT_EQUAL(cargo.loc, run_loc_floor_top_right, "A failed delivery must leave lost cargo untouched.")

/datum/unit_test/cyberpunk_city_work_completion/Run()
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/ai_controller/controller = allocate(/datum/ai_controller, worker)
	controller.cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, null, null, null, 10 SECONDS)
	controller.cyberpunk_work_city_task(1)
	controller.set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time)
	var/datum/cyberpunk_goap_planner/planner = allocate(__IMPLIED_TYPE__)
	var/list/state = planner.build_world_state(controller)
	TEST_ASSERT(!state["timed_out"], "Finished work must be completed, not failed as an overdue delivery.")
	controller.cyberpunk_work_city_task(1)
	TEST_ASSERT_NULL(controller.blackboard[BB_CP_CITY_TASK], "Finished work must clear the task.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_CITY_TASK_RESULT], "work finished", "Work must report successful completion.")

/datum/unit_test/cyberpunk_phantom_repair/Run()
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/ai_controller/controller = allocate(/datum/ai_controller, worker)
	var/obj/structure/table/target = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	target.take_damage(80, BRUTE, MELEE)
	var/before = target.get_integrity()
	controller.cyberpunk_assign_city_task(CP_AI_TASK_REPAIR, null, target, null, null, 1 MINUTES)
	controller.phantom_body = allocate(/obj/effect/cyberpunk_phantom_body, run_loc_floor_bottom_left)
	controller.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, run_loc_floor_bottom_left)
	controller.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_WAITING)
	worker.forceMove(controller.phantom_body)
	controller.cyberpunk_work_city_task(1)
	controller.cyberpunk_work_city_task(2)
	TEST_ASSERT(target.get_integrity() > before, "Phantom repair must repair the actual object without requiring cargo.")
	controller.cyberpunk_work_city_task(30)
	TEST_ASSERT_EQUAL(target.get_integrity(), target.max_integrity, "Repair may complete only after restoring integrity.")
	TEST_ASSERT_NULL(controller.blackboard[BB_CP_CITY_TASK], "Completed phantom repair must clear the task.")

/datum/unit_test/cyberpunk_vendor_schedule/Run()
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/bystander = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/turf/bed_turf = get_step(run_loc_floor_bottom_left, EAST)
	var/obj/effect/landmark/cyberpunk_npc_trader_home/home = allocate(__IMPLIED_TYPE__, bed_turf)
	var/obj/structure/bed/bed = allocate(__IMPLIED_TYPE__, bed_turf)
	vendor.cyberpunk_vendor_stall_turf = run_loc_floor_bottom_left
	vendor.ai_controller.set_blackboard_key(BB_CP_SCHEDULE_ACTIVITY, "work")
	TEST_ASSERT(vendor.cyb_holds_scheduled_position(), "A vendor on shift must hold their counter.")
	vendor.ai_controller.set_blackboard_key(BB_CP_THREAT_TARGET, bystander)
	TEST_ASSERT(!vendor.cyb_holds_scheduled_position(), "A threat must let the vendor abandon the counter.")
	vendor.ai_controller.clear_blackboard_key(BB_CP_THREAT_TARGET)
	vendor.forceMove(bed_turf)
	TEST_ASSERT(!vendor.cyb_holds_scheduled_position(), "A vendor away from the counter must be able to return.")
	vendor.cyberpunk_home_point = home
	vendor.ai_controller.set_blackboard_key(BB_CP_SCHEDULE_ACTIVITY, "home")
	vendor.cyberpunk_perform_city_activity("home")
	TEST_ASSERT_EQUAL(vendor.buckled, bed, "A vendor must use the bed at their assigned home.")
	TEST_ASSERT(vendor.IsSleeping(), "A vendor at home must actually go to sleep.")
	TEST_ASSERT(vendor.cyb_continue_scheduled_sleep("home"), "Scheduled sleep must be planned through the night.")
	TEST_ASSERT(!vendor.cyb_continue_scheduled_sleep("work"), "The morning shift must end bed use.")
	TEST_ASSERT_NULL(vendor.buckled, "The schedule must release the vendor from their bed.")
	TEST_ASSERT(vendor.IsSleeping(), "The schedule must not remove sleep effects. They expire naturally.")
	vendor.SetSleeping(0)
	vendor.cyberpunk_perform_city_activity("home")
	TEST_ASSERT_EQUAL(vendor.buckled, bed, "A vendor must be able to sleep again.")
	vendor.ai_controller.set_blackboard_key(BB_CP_THREAT_TARGET, bystander)
	TEST_ASSERT(!vendor.cyb_continue_scheduled_sleep("home") && !vendor.buckled, "Danger must interrupt scheduled bed use.")

/datum/unit_test/cyberpunk_schedule_goap_handoff/Run()
	var/turf/workplace = run_loc_floor_bottom_left
	var/turf/meal_turf = get_step(workplace, EAST)
	var/turf/counter = get_step(meal_turf, EAST)
	var/mob/living/carbon/human/cyberpunk_npc/worker/buyer = allocate(__IMPLIED_TYPE__, workplace)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/food/seller = allocate(__IMPLIED_TYPE__, counter)
	var/obj/effect/landmark/cyberpunk_city_point/meal_point = allocate(__IMPLIED_TYPE__, meal_turf)
	var/obj/effect/landmark/cyberpunk_city_point/work_point = allocate(__IMPLIED_TYPE__, workplace)
	var/obj/effect/landmark/cyberpunk_city_point/stall_point = allocate(__IMPLIED_TYPE__, counter)
	buyer.cyberpunk_work_point = work_point
	seller.cyberpunk_work_point = stall_point
	seller.cyberpunk_vendor_stall_turf = counter
	seller.cyberpunk_register_city_schedule()
	seller.cyberpunk_set_vendor_open(TRUE)
	var/datum/cyberpunk_business/city_stall/business = allocate(__IMPLIED_TYPE__)
	var/datum/job/assistant/test_job = allocate(__IMPLIED_TYPE__)
	var/datum/bank_account/cash_register = allocate(__IMPLIED_TYPE__, "GOAP test counter", test_job)
	business.account_id = cash_register.account_id
	business.warehouse_surplus_percent = 100
	seller.cyb_stall_business = business
	var/obj/item/food/bread/plain/bread = /obj/item/food/bread/plain
	var/bread_name = initial(bread.name)
	business.set_stock_item_type(bread_name, /obj/item/food/bread/plain)
	business.add_stock(bread_name, 1)
	var/datum/bank_account/budget = allocate(__IMPLIED_TYPE__, "GOAP test buyer", null, 1, FALSE)
	budget.adjust_money(100, "Test budget")
	buyer.cyberpunk_city_meal_account = budget

	buyer.cyberpunk_register_city_schedule()
	var/datum/ai_controller/controller = buyer.ai_controller
	var/datum/ai_planning_subtree/cyberpunk_city_task/schedule = allocate(__IMPLIED_TYPE__)
	var/datum/cyberpunk_goap_planner/planner = allocate(__IMPLIED_TYPE__)
	controller.set_blackboard_key(BB_CP_SCHEDULE_ACTIVITY, "lunch")
	controller.set_blackboard_key(BB_CP_SCHEDULE_POINT, meal_point)
	controller.set_blackboard_key(BB_CP_SCHEDULE_DAY, 1)
	controller.cyberpunk_assign_city_task(CP_AI_TASK_CITY_SCHEDULE, null, meal_turf, null, null, 2 MINUTES, workplace)

	var/list/plan = planner.build_plan(controller)
	TEST_ASSERT_EQUAL(jointext(plan, " "), "route_to_target schedule_buy_lunch schedule_return_to_work complete_task", "Lunch must plan a round trip.")
	// Simulate the end of a hidden route, then reveal the NPC inside the purchase action.
	controller.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_TRAVELING)
	controller.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, meal_turf)
	controller.phantom_body = allocate(/obj/effect/cyberpunk_phantom_body, workplace)
	controller.phantom_medical_at = world.time
	buyer.forceMove(controller.phantom_body)
	controller.cyberpunk_advance_phantom_schedule()
	TEST_ASSERT_EQUAL(get_turf(buyer), meal_turf, "Materialization must preserve the final route tile.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_CITY_TASK_STATE], CP_AI_TASK_RETURNING, "The return must survive materialization. Failure reason: [controller.blackboard[BB_CP_CITY_TASK_FAILURE_REASON]].")
	TEST_ASSERT_EQUAL(business.get_stock_amount(bread_name), 0, "The last portion must be removed from stock.")
	TEST_ASSERT_EQUAL(budget.account_balance, 65, "The buyer must pay for the portion exactly once.")
	TEST_ASSERT(buyer.cyberpunk_buy_city_lunch(1), "Replaying a committed purchase must preserve its success.")
	TEST_ASSERT(!buyer.cyberpunk_buy_city_lunch(2), "With no stock available, a fresh purchase must fail.")
	TEST_ASSERT_EQUAL(budget.account_balance, 65, "A retry or a sold-out purchase must not charge the buyer.")

	controller.cyberpunk_report_threat(seller, 1, "test threat")
	TEST_ASSERT_NULL(controller.blackboard[BB_CP_CITY_TASK], "A threat must interrupt the schedule immediately.")
	controller.clear_blackboard_key(BB_CP_THREAT_TARGET)
	schedule.plan_city_schedule(buyer, 740, 1)
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_SCHEDULE_ACTIVITY], "work", "After danger at lunchtime, a buyer who already ate should return to work.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_TARGET], workplace, "The new destination must be the buyer's assigned workplace.")

/datum/unit_test/cyberpunk_starlight_queue_custody/Run()
	var/mob/living/carbon/human/consistent/customer = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/thief = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_STARLIGHT)
	corporation.update_agent_pool()
	corporation.agents_available = 0
	var/obj/machinery/vending/source = allocate(/obj/machinery/vending/medical, run_loc_floor_bottom_left)
	var/obj/item/cargo = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_starlight_shipment/shipment = corporation.register_starlight_tracking(customer, cargo)
	TEST_ASSERT(shipment, "A purchase must create a buyer-owned shipment.")
	var/obj/item/cyberpunk_delivery_beacon/beacon = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	beacon.owner_key = shipment.owner_key
	beacon.active = TRUE
	shipment.source_ref = WEAKREF(source)
	shipment.beacon_ref = WEAKREF(beacon)
	shipment.status = "queued"
	shipment.process(1)
	TEST_ASSERT_EQUAL(shipment.status, "queued", "A busy agent pool must retain the queue.")
	TEST_ASSERT_EQUAL(cargo.loc, run_loc_floor_bottom_left, "Queued cargo must remain at the pickup point.")
	cargo.forceMove(thief)
	shipment.next_dispatch_at = 0
	shipment.process(1)
	TEST_ASSERT_EQUAL(shipment.status, "failed", "Stolen queued cargo must invalidate dispatch.")
	TEST_ASSERT_EQUAL(cargo.loc, thief, "A queue must never reclaim stolen cargo by teleportation.")

/datum/unit_test/cyberpunk_test_logistics_custody/Run()
	var/obj/effect/landmark/cyberpunk_test_logistics/mule/route = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/vehicle/ridden/cyberpunk/cargo/logistics_test/mule = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/obj/structure/closet/crate/cyberpunk_logistics_test/cargo = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	route.courier_ref = WEAKREF(mule)
	route.cargo_ref = WEAKREF(cargo)
	route.in_transit = TRUE
	mule.cyberpunk_route_corporation_id = null
	mule.test_route = WEAKREF(route)
	mule.mule_dropoff_turf = run_loc_floor_top_right
	mule.mule_cargo = list(cargo)

	mule.cyberpunk_mule_unload_cargo()
	TEST_ASSERT(!route.delivered, "Arriving without test cargo must not advance the route.")
	TEST_ASSERT_EQUAL(cargo.loc, run_loc_floor_bottom_left, "Missing test cargo must not jump to the drop-off.")

	cargo.forceMove(mule)
	mule.mule_cargo = list(cargo)
	mule.cyberpunk_mule_unload_cargo()
	TEST_ASSERT(route.delivered, "The route should advance after physical unloading.")
	TEST_ASSERT_EQUAL(route.next_stop, 2, "The next stop should be scheduled after unloading.")
	TEST_ASSERT_EQUAL(cargo.loc, run_loc_floor_top_right, "The container should be physically dropped off.")
	mule.mule_state = "despawn"
	mule.process(1)
	TEST_ASSERT(!QDELETED(mule) && !mule.mule_state, "A test mule should park for reuse at the end of delivery.")

/datum/unit_test/cyberpunk_vehicle_driver_requires_ignition_key/Run()
	var/turf/parking = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/operator = allocate(__IMPLIED_TYPE__, parking)
	operator.mind_initialize()
	operator.mind.set_assigned_role(SSjob.get_job("Benn Agent"))
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
	if(!operator.has_neural_implant())
		interface.Insert(operator, special = TRUE)

	var/obj/vehicle/sealed/car/cyberpunk/standard_car/road_car = allocate(__IMPLIED_TYPE__, parking)
	var/obj/vehicle/sealed/car/cyberpunk/grav_car/grav_car = allocate(__IMPLIED_TYPE__, parking)
	var/obj/vehicle/sealed/car/cyberpunk/avi/avi = allocate(__IMPLIED_TYPE__, parking)
	for(var/obj/vehicle/sealed/car/cyberpunk/vehicle as anything in list(road_car, grav_car, avi))
		vehicle.activate_vehicle_ignition()
		TEST_ASSERT_NULL(vehicle.registered_owner, "A freshly spawned vehicle must be unregistered for this test.")
		TEST_ASSERT(vehicle.mob_enter(operator, silent = TRUE), "Passenger boarding should stay available.")
		TEST_ASSERT(vehicle.is_occupant(operator) && !vehicle.is_driver(operator), "An empty unregistered vehicle must not hand out the driver seat without its key.")
		vehicle.mob_exit(operator, silent = TRUE)

	TEST_ASSERT(operator.remember_cyberpunk_crypto_key(road_car.get_vehicle_cryptokey()), "The driver can learn the unique key.")
	TEST_ASSERT(!grav_car.can_start_ignition(operator) && !avi.can_start_ignition(operator), "A key to one vehicle must not start another vehicle.")
	road_car.mob_enter(operator, silent = TRUE)
	TEST_ASSERT(road_car.is_driver(operator), "The correct key must unlock the driver's seat before registration.")
	road_car.mob_exit(operator, silent = TRUE)

	road_car.registered_owner = "test owner"
	road_car.mob_enter(operator, silent = TRUE)
	TEST_ASSERT(road_car.is_driver(operator), "The correct key must also work after registration.")

/datum/unit_test/cyberpunk_vehicle_ignition_methods/Run()
	var/turf/parking = run_loc_floor_bottom_left
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/car = allocate(__IMPLIED_TYPE__, parking)
	var/mob/living/carbon/human/consistent/operator = allocate(__IMPLIED_TYPE__, get_step(parking, EAST))
	operator.mind_initialize()
	var/obj/item/multitool/tool = allocate(__IMPLIED_TYPE__, get_turf(operator))
	car.activate_vehicle_ignition()
	var/datum/cyberpunk_crypto_hack_session/vehicle/session = allocate(__IMPLIED_TYPE__, operator, car, car.get_vehicle_cryptokey(), tool)

	TEST_ASSERT_EQUAL(car.ignition_reconnection_time(operator), 60 SECONDS, "An untrained driver should need sixty seconds to reconnect.")
	TEST_ASSERT(operator.set_character_skill_level(SKILL_THEFT, 3, free = TRUE), "Could not train the test driver to theft level three.")
	TEST_ASSERT_EQUAL(car.ignition_reconnection_time(operator), 36 SECONDS, "Each theft level should subtract eight seconds before the Expert perk.")
	TEST_ASSERT(operator.set_character_skill_level(SKILL_THEFT, PHYSICAL_SKILL_MAX_LEVEL, free = TRUE), "Could not train the test driver to the maximum theft level.")
	TEST_ASSERT_EQUAL(car.ignition_reconnection_time(operator), 8 SECONDS, "The first rank of Expert should apply a fifty percent speed bonus to the remaining twelve seconds.")
	TEST_ASSERT(operator.set_character_perk_rank(SKILL_THEFT, 4, PHYSICAL_PERK_MAX_RANK, free = TRUE), "Could not upgrade the Expert perk.")
	TEST_ASSERT_EQUAL(car.ignition_reconnection_time(operator), 6 SECONDS, "Expert at its highest rank should double the remaining reconnection speed.")

	TEST_ASSERT(operator.put_in_active_hand(tool), "The operator should be holding a multitool.")
	TEST_ASSERT(!session.can_pick_key(operator), "A closed hood must prevent the cryptokey puzzle.")
	car.panel_open = TRUE
	TEST_ASSERT(session.can_pick_key(operator), "An open hood and a held multitool should enable the cryptokey puzzle.")
	car.ignition_hack_running = TRUE
	TEST_ASSERT(!session.can_pick_key(operator), "The puzzle must pause when another operator reconnects the ignition.")
	car.ignition_hack_running = FALSE
	operator.dropItemToGround(tool)
	TEST_ASSERT(!session.can_pick_key(operator), "Dropping the connected multitool must invalidate the cryptokey puzzle.")

/datum/unit_test/cyberpunk_vehicle_digital_key/Run()
	var/turf/parking = run_loc_floor_bottom_left
	var/turf/driver_tile = get_step(parking, EAST)
	var/obj/vehicle/sealed/car/cyberpunk/coupe/car = allocate(__IMPLIED_TYPE__, parking)
	var/mob/living/carbon/human/consistent/driver = allocate(__IMPLIED_TYPE__, driver_tile)
	driver.mind_initialize()
	if(!driver.has_neural_implant())
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(driver, special = TRUE)
	TEST_ASSERT(car.public_ignition && car.can_start_ignition(driver), "A newly created vehicle should start with public ignition.")
	TEST_ASSERT_NULL(car.get_vehicle_cryptokey(), "An unpaired vehicle should not have an ignition key yet.")

	var/obj/item/cyberpunk_vehicle_digital_key/chip = allocate(__IMPLIED_TYPE__, driver_tile)
	TEST_ASSERT(driver.put_in_active_hand(chip), "The driver should hold the unpaired chip.")
	TEST_ASSERT_EQUAL(chip.interact_with_atom(car, driver), ITEM_INTERACT_SUCCESS, "Using the chip on a public vehicle should issue its key.")
	var/datum/cyberpunk_crypto_key/car_key = car.get_vehicle_cryptokey()
	TEST_ASSERT(car_key && !car.public_ignition && !car.can_start_ignition(driver), "Pairing should close the ignition without granting drive permission until import.")
	TEST_ASSERT_EQUAL(chip.recorded_key, car_key, "The chip should contain the issued key.")
	var/mob/living/carbon/human/consistent/visitor = allocate(__IMPLIED_TYPE__, driver_tile)
	var/obj/item/cyberpunk_vehicle_digital_key/visitor_chip = allocate(__IMPLIED_TYPE__, driver_tile)
	TEST_ASSERT(visitor.put_in_active_hand(visitor_chip), "The visitor should hold a blank chip.")
	TEST_ASSERT_EQUAL(visitor_chip.interact_with_atom(car, visitor), ITEM_INTERACT_BLOCKING, "A visitor without the key must not be able to copy it after pairing.")
	TEST_ASSERT_NULL(visitor_chip.recorded_key, "A denied copy should leave the chip blank.")
	chip.attack_self(driver)
	TEST_ASSERT(QDELETED(chip) && car.can_start_ignition(driver), "Import should consume the chip and unlock the ignition.")

	var/obj/item/cyberpunk_vehicle_digital_key/spare = allocate(__IMPLIED_TYPE__, driver_tile)
	var/obj/item/card/id/advanced/card = allocate(__IMPLIED_TYPE__, driver_tile)
	TEST_ASSERT(driver.put_in_active_hand(spare), "The driver should hold a blank spare chip.")
	TEST_ASSERT_EQUAL(spare.interact_with_atom(car, driver), ITEM_INTERACT_SUCCESS, "The current key holder may copy the key to a blank chip.")
	TEST_ASSERT_EQUAL(spare.interact_with_atom(card, driver), ITEM_INTERACT_SUCCESS, "A charged chip should write its key to an ID.")
	TEST_ASSERT(QDELETED(spare) && card.has_cyberpunk_crypto_key(car_key, "use"), "Writing to an ID must also consume the chip.")

	var/list/record = car.cyberpunk_to_persistent_record()
	qdel(car)
	var/obj/vehicle/sealed/car/cyberpunk/coupe/restored_car = allocate(__IMPLIED_TYPE__, parking)
	restored_car.cyberpunk_apply_persistent_record(record)
	TEST_ASSERT(restored_car.can_start_ignition(driver), "A saved vehicle should retain its paired key after restoration.")

/datum/unit_test/cyberpunk_car_exit/Run()
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/car = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/driver = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/passenger = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/card/id/advanced/driver_badge = allocate(__IMPLIED_TYPE__)
	driver_badge.store_cyberpunk_crypto_key(car.activate_vehicle_ignition())
	TEST_ASSERT(driver.put_in_active_hand(driver_badge), "The test driver should hold the matching backup key.")
	car.mob_enter(driver, silent = TRUE)
	car.mob_enter(passenger, silent = TRUE)

	TEST_ASSERT(car.is_driver(driver) && !car.is_driver(passenger), "Test setup must cover both seats.")
	for(var/mob/occupant in list(driver, passenger))
		TEST_ASSERT(occupant.has_alert("cyberpunk_car_exit"), "Vehicle occupants must have a separate exit button.")
		TEST_ASSERT(car.cyberpunk_use_exit_action(occupant), "The exit controls must invoke the seat's normal action.")
		TEST_ASSERT_EQUAL(occupant.loc, run_loc_floor_bottom_left, "The occupant must return to the vehicle's turf.")
		TEST_ASSERT(!car.is_occupant(occupant) && !occupant.has_alert("cyberpunk_car_exit"), "Exiting must clear the seat and its exit button.")
		TEST_ASSERT(!car.cyberpunk_use_exit_action(occupant), "Exit must have no effect after leaving the vehicle.")

/datum/unit_test/cyberpunk_mining_avi_passenger_exit/Run()
	var/turf/city = run_loc_floor_bottom_left
	var/turf/mine = run_loc_floor_top_right
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/shuttle = allocate(__IMPLIED_TYPE__, city)
	var/mob/living/carbon/human/consistent/passenger = allocate(__IMPLIED_TYPE__, get_step(city, EAST))
	shuttle.city_landing = city
	shuttle.mine_landing = mine
	shuttle.avi_state = "city_boarding"
	shuttle.attack_hand(passenger)
	TEST_ASSERT(shuttle.is_occupant(passenger) && !shuttle.is_driver(passenger), "A visitor must board a passenger seat of the closed cabin.")
	TEST_ASSERT(passenger.has_alert("cyberpunk_car_exit") && !passenger.buckled, "A passenger must get the car exit control.")
	TEST_ASSERT(shuttle.cyberpunk_use_exit_action(passenger), "The exit control should work before takeoff.")
	TEST_ASSERT_EQUAL(passenger.loc, city, "A passenger can leave at the departure stop.")

	shuttle.attack_hand(passenger)
	shuttle.depart_at = world.time
	shuttle.process(1)
	TEST_ASSERT(shuttle.avi_airborne, "The bus should take off on schedule.")
	TEST_ASSERT(shuttle.cyberpunk_use_exit_action(passenger), "The exit control should reach the seat's action.")
	shuttle.container_resist_act(passenger)
	TEST_ASSERT_EQUAL(passenger.loc, shuttle, "Exit and resist must keep the passenger inside during flight.")

	shuttle.depart_at = world.time
	shuttle.process(1)
	TEST_ASSERT_EQUAL(passenger.loc, mine, "Arrival must put the passenger on the landing pad.")
	TEST_ASSERT(!shuttle.is_occupant(passenger) && !passenger.has_alert("cyberpunk_car_exit"), "Arrival must clear the seat and exit control.")
