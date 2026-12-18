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

/datum/unit_test/cyberpunk_benn_stair_exit/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/obj/effect/landmark/cyberpunk_city_point/staff_genetics/lab
	for(var/obj/effect/landmark/cyberpunk_city_point/staff_genetics/point as anything in SScyberpunk_city_ai.city_points["staff_genetics"])
		if(get_cyberpunk_corporate_zone_company(get_area(point)) == CYBERPUNK_CORP_BENN)
			lab = point
			break
	TEST_ASSERT_NOTNULL(lab, "Missing Benn genetics lab.")
	var/list/descent
	for(var/list/edge as anything in cyberpunk_service_z_edges())
		var/turf/foot = edge["exit"]
		// The landing and the restricted lab now have separate visitor policies.
		if(!edge["up"] && istype(edge["link"], /obj/structure/stairs/cyberpunk_auto) && foot.z == lab.z && get_cyberpunk_corporate_zone_company(get_area(foot)) == CYBERPUNK_CORP_BENN)
			descent = edge
			break
	TEST_ASSERT_NOTNULL(descent, "Missing stairs down to the genetics floor.")
	var/turf/landing = cyberpunk_z_edge_approach(descent)
	var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/benn/worker = allocate(__IMPLIED_TYPE__, landing)
	TEST_ASSERT(cyberpunk_walk_z_edge(worker, descent), "Specialist must physically descend the Benn stairs.")
	var/turf/start = get_turf(worker)
	var/obj/structure/stairs/stair = descent["link"]
	TEST_ASSERT(!cyb_watch_spot(landing) && !cyb_watch_spot(start), "A watch cannot block either end of a flight.")
	var/turf/high_side = get_step(start, stair.dir)
	TEST_ASSERT(!cyb_watch_spot(high_side), "A guard must leave the approach clear.")
	var/datum/can_pass_info/pass_info = allocate(__IMPLIED_TYPE__, worker)
	TEST_ASSERT(high_side.LinkBlockedWithAccess(start, pass_info), "Cross forbids entering the stair from behind.")
	TEST_ASSERT(start.LinkBlockedWithAccess(high_side, pass_info), "Walking straight back up is not a same-floor exit.")
	// Target the corridor before the lab door. Its lock and power are unrelated to this step.
	var/turf/corridor = get_step(high_side, stair.dir)
	// get_path_to yields to the simulation. Only the test should command this worker.
	worker.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/list/route = get_path_to(worker, corridor, max_distance = 12, mintargetdist = 0, access = worker.ai_controller.get_access())
	TEST_ASSERT(length(route), "No way off the stair to the lab corridor.")
	var/turf/next = route[1]
	// A live patrol may occupy the first planned step by the time JPS responds.
	if(locate(/mob/living) in next)
		route = get_path_to(worker, corridor, max_distance = 12, mintargetdist = 0, access = worker.ai_controller.get_access(), exclude = next)
		TEST_ASSERT(length(route), "No alternative route off a crowded stair.")
		next = route[1]
	TEST_ASSERT(worker.loc == start && get_dist(start, next) == 1, "Unexpected path origin [AREACOORD(worker)] or first step [AREACOORD(next)].")
	var/direction = get_dir(start, route[1])
	TEST_ASSERT(!(direction & stair.dir), "First step towards genetics would immediately climb back up.")
	step(worker, direction)
	TEST_ASSERT(worker.z == lab.z && worker.loc != start, "Stair [AREACOORD(start)] to [AREACOORD(next)] ended at [AREACOORD(worker)]. Contents [english_list(next.contents)].")

/datum/unit_test/cyberpunk_stair_escort/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/post
	for(var/obj/effect/landmark/cyberpunk_city_point/staff/point as anything in SScyberpunk_city_ai.city_points["staff"])
		if(point.role_key == "guard:benn")
			post = get_turf(point)
			break
	TEST_ASSERT_NOTNULL(post, "Missing Benn guard post.")
	var/kind = /mob/living/carbon/human/cyberpunk_npc/corporate_guard
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "guard", CYBERPUNK_CORP_BENN, kind, list(post))
	var/turf/above = GET_TURF_ABOVE(post)
	var/mob/living/carbon/human/cyberpunk_npc/guard = allocate(kind, above, CYBERPUNK_CORP_BENN, slot)
	var/datum/ai_controller/ai = guard.ai_controller
	var/list/descent
	for(var/list/edge as anything in ai.cyberpunk_city_z_edges(above, post))
		var/turf/exit = edge["exit"]
		if(edge["up"] || exit.z != post.z || !istype(edge["link"], /obj/structure/stairs/cyberpunk_auto) || get_cyberpunk_corporate_zone_company(get_area(exit)) != CYBERPUNK_CORP_BENN)
			continue
		var/turf/clearance = get_step(exit, SOUTH)
		TEST_ASSERT(!clearance.is_blocked_turf(exclude_mobs = TRUE), "The terminal blocks this half of the stairs.")
		descent = edge
	TEST_ASSERT_NOTNULL(descent, "Missing Benn stairs.")
	var/turf/landing = cyberpunk_z_edge_approach(descent)
	var/turf/foot = descent["exit"]
	guard.forceMove(landing)
	var/mob/living/carbon/human/consistent/detainee = allocate(__IMPLIED_TYPE__, get_step(landing, NORTH))
	detainee.set_handcuffed(allocate(/obj/item/restraints/handcuffs, detainee))
	guard.cyb_set_travel_gait(TRUE)
	TEST_ASSERT(ai.cyb_begin_staff_escort(guard, detainee, post), "Guard must take hold before descending.")
	TEST_ASSERT_EQUAL(guard.move_intent, MOVE_INTENT_WALK, "An escort must stop sprinting before bumping a closed door.")
	ai.override_blackboard_key(BB_CP_ROUTE_Z_EDGE, descent)
	TEST_ASSERT(cyberpunk_walk_z_edge(guard, descent), "Guard must descend the stairs.")
	TEST_ASSERT_EQUAL(detainee.loc, foot, "The prisoner was left upstairs.")
	TEST_ASSERT(ai.cyberpunk_has_city_cargo(), "The escort must keep hold and continue to custody.")
	TEST_ASSERT_EQUAL(ai.ai_status, AI_STATUS_ON, "The escort froze below the stairs with no player on the lower floor.")
	ai.on_last_client_left_z()
	ai.recalculate_idle()
	TEST_ASSERT(ai.ai_status == AI_STATUS_ON && !ai.should_idle() && !ai.phantom_body && !ai.cyberpunk_should_process_phantom(), "An active escort must keep moving when the last witness leaves.")
	step(guard, SOUTH)
	TEST_ASSERT(guard.loc == get_step(foot, SOUTH) && ai.cyberpunk_has_city_cargo(), "The pair must be able to leave the flight.")
	ai.cyberpunk_fail_city_task("escort cancelled")
	ai.on_last_client_left_z()
	TEST_ASSERT_EQUAL(ai.ai_status, AI_STATUS_OFF, "An ended escort must no longer keep the guard awake.")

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

/datum/unit_test/cyberpunk_patrol_crossfire/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/center = locate(start.x + 2, start.y, start.z)
	var/turf/front = get_step(get_step(center, NORTH), NORTH)
	var/mob/living/carbon/human/consistent/suspect = allocate(__IMPLIED_TYPE__, locate(center.x, run_loc_floor_top_right.y, center.z))
	var/list/patrol = list()
	var/cop_type = /mob/living/carbon/human/cyberpunk_npc/security
	for(var/turf/post as anything in list(center, get_step(center, NORTH), front, get_step(front, WEST), get_step(center, NORTHWEST)))
		var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, length(patrol) + 1, "police", null, cop_type, list(post))
		var/mob/living/carbon/human/cyberpunk_npc/cop = allocate(cop_type, post, null, slot)
		patrol += cop
		cop.ai_controller.cyb_report_law_case(get_turf(suspect), suspect, "выстрел", 3)
	var/mob/living/carbon/human/cyberpunk_npc/rear = patrol[1]
	var/mob/living/carbon/human/cyberpunk_npc/middle = patrol[2]
	var/mob/living/carbon/human/cyberpunk_npc/lead = patrol[3]
	TEST_ASSERT_EQUAL(rear.get_attribute_value(ATTRIBUTE_SPIRIT), 9, "Missing patrol spirit.")
	TEST_ASSERT_EQUAL(rear.get_attribute_value(ATTRIBUTE_DEXTERITY), 8, "Missing patrol dexterity.")
	TEST_ASSERT_EQUAL(rear.get_attribute_value(ATTRIBUTE_PERCEPTION), 9, "Missing patrol perception.")
	TEST_ASSERT_EQUAL(rear.get_character_skill_level(SKILL_LIGHT_RANGED), 4, "Missing patrol weapons training.")
	TEST_ASSERT(!cyb_staff_clear_firing_line(rear, suspect), "A rear guard must hold fire.")
	TEST_ASSERT(!cyb_staff_clear_firing_line(middle, suspect), "A middle guard must hold fire.")
	TEST_ASSERT(cyb_staff_clear_firing_line(lead, suspect), "A clear front rank should have a shot.")
	var/datum/cyberpunk_law_case/incident = rear.ai_controller.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(rear.ai_controller.cyb_law_needs_stun(incident), "A visible shooter needs an immediate response.")
	TEST_ASSERT(!incident.officer_injured, "A shot alone should not enable lethal force.")
	var/mob/living/carbon/human/consistent/bystander = allocate(__IMPLIED_TYPE__, get_turf(suspect))
	TEST_ASSERT(!cyb_staff_clear_firing_line(lead, suspect), "A bystander sharing the target tile is in danger.")
	bystander.forceMove(locate(start.x, start.y + 3, start.z))
	TEST_ASSERT(rear.ai_controller.cyb_plan_law_response(rear), "A blocked shooter should have a plan.")
	var/turf/side = incident.firing_position
	TEST_ASSERT_EQUAL(rear.ai_controller.current_movement_target, side, "The rear officer should move to its reserved position.")
	TEST_ASSERT_NOTNULL(side, "One of the open flanks should be usable.")
	TEST_ASSERT(cyb_staff_clear_firing_line(rear, suspect, side), "A claimed position needs a safe shot.")
	var/datum/cyberpunk_law_case/second = middle.ai_controller.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(middle.ai_controller.cyb_plan_law_response(middle), "A second officer should be able to reposition.")
	var/turf/other_side = second.firing_position
	TEST_ASSERT(other_side && other_side != side, "Two guards may not claim the same position.")
	bystander.forceMove(side)
	TEST_ASSERT(!cyb_staff_clear_firing_line(rear, suspect, side), "A new bystander must cancel a previously safe shot.")
	TEST_ASSERT_NULL(incident.find_firing_position(rear, suspect), "Do not move into an occupied reservation.")
	var/obj/item/card/id/badge = rear.get_idcard(FALSE)
	TEST_ASSERT(badge.icon_state in icon_states(badge.icon), "Dropped police ID needs a visible icon.")
	TEST_ASSERT(finish_unequip_mob(badge, rear, suspect) && isturf(badge.loc), "Stripping the badge must drop the real card.")
	TEST_ASSERT(!rear.has_cyberpunk_crypto_access("city:police"), "The stripped patrol should lose card access.")

/datum/unit_test/cyberpunk_patrol_shove/Run()
	var/turf/start = get_step(run_loc_floor_bottom_left, NORTHEAST)
	var/kind = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "police", null, kind, list(start))
	var/datum/cyberpunk_city_staff_slot/other_slot = allocate(__IMPLIED_TYPE__, 2, "police", null, kind, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/cop = allocate(kind, start, null, slot)
	var/mob/living/carbon/human/cyberpunk_npc/partner = allocate(kind, get_step(start, NORTH), null, other_slot)
	var/mob/living/carbon/human/consistent/actor = allocate(__IMPLIED_TYPE__, get_step(start, SOUTH))
	cop.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, start, null)
	partner.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, partner.loc, null)
	cop.ai_controller.cyb_pair_with(partner)
	actor.disarm(cop)
	for(var/mob/living/officer as anything in list(cop, partner))
		var/datum/cyberpunk_law_case/report = officer.ai_controller.blackboard[BB_CP_LAW_CASE]
		TEST_ASSERT(report?.suspect?.resolve() == actor, "Both officers must react to a shove into a partner.")
		TEST_ASSERT(!report.officer_injured && report.severity == 2, "A harmless shove must not count as wounding an officer.")
		TEST_ASSERT_EQUAL(report.reason, "толчок", "Both partners must record the petty charge.")

/datum/unit_test/cyberpunk_patrol_witness/Run()
	if(!cyberpunk_city_staff_enabled())
		TEST_NOTICE(src, "City patrols are disabled on this map.")
		return
	var/turf/start = run_loc_floor_bottom_left
	var/cop_type = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "police", null, cop_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/cop = allocate(cop_type, start, null, slot)
	var/mob/living/carbon/human/consistent/actor = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	var/mob/living/carbon/human/consistent/victim = allocate(__IMPLIED_TYPE__, get_step(actor, NORTH))
	var/datum/ai_controller/brain = cop.ai_controller
	var/datum/strippable_item/mob_item_slot/neck/strip_card = allocate(__IMPLIED_TYPE__)
	cop.get_idcard(FALSE).strip_delay = 1
	strip_card.start_unequip(cop, actor)
	var/datum/cyberpunk_law_case/report = brain.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(report?.suspect?.resolve() == actor && report.reason == "попытка кражи", "An attempt to strip the patrol should trigger a response before the card is removed.")
	TEST_ASSERT(!brain.cyb_law_needs_stun(report), "A non-shooter should have a chance to surrender.")
	brain.cyb_clear_law_case()
	// Face the south wall of the unit test room.
	victim.forceMove(get_step(start, EAST))
	actor.forceMove(get_step(victim, NORTH))
	actor.disarm(victim)
	report = brain.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(report?.suspect?.resolve() == actor && report.reason == "толчок в стену", "A wall shove should identify the attacker.")
	brain.cyb_clear_law_case()
	var/obj/item/restraints/handcuffs/cuffs = allocate(__IMPLIED_TYPE__, actor)
	cuffs.handcuff_time = 1
	actor.put_in_hands(cuffs)
	cuffs.attempt_to_cuff(victim, actor)
	report = brain.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(report?.suspect?.resolve() == actor && report.reason == "связывание", "An attempted civilian arrest should be witnessed.")
	brain.cyb_clear_law_case()
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/car = allocate(__IMPLIED_TYPE__, get_turf(actor))
	actor.mind_initialize()
	if(!actor.has_neural_implant())
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(actor, special = TRUE)
	car.activate_vehicle_ignition()
	actor.remember_cyberpunk_crypto_key(car.get_vehicle_cryptokey())
	car.mob_enter(actor, silent = TRUE)
	TEST_ASSERT(car.is_driver(actor), "Test driver could not start the vehicle.")
	car.knock_living_from_vehicle_collision(victim, NORTH, 2)
	TEST_ASSERT_NULL(brain.blackboard[BB_CP_LAW_CASE], "A gentle bump must not trigger a pursuit.")
	car.knock_living_from_vehicle_collision(victim, NORTH, 12)
	var/datum/cyberpunk_law_case/collision = brain.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(collision?.suspect?.resolve() == actor && collision.reason == "наезд на пешехода", "Police should identify the driver inside the car.")
	car.mob_exit(actor, silent = TRUE)
	brain.cyb_clear_law_case()
	var/obj/machinery/vending/coffee/machine = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	var/obj/item/crowbar/tool = allocate(__IMPLIED_TYPE__, actor)
	machine.attacked_by(tool, actor, list(), list())
	var/datum/cyberpunk_law_case/damage = brain.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(damage?.suspect?.resolve() == actor && damage.reason == "порча оборудования", "Damage to a vending machine should be witnessed.")

/datum/unit_test/cyberpunk_patrol_dispatch/Run()
	if(!cyberpunk_city_staff_enabled())
		return
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	var/list/districts = city.cyb_patrol_districts()
	TEST_ASSERT(length(districts), "The city needs a mapped patrol district.")
	TEST_ASSERT(!city.cyb_district_destination("invalid"), "Unknown districts must be rejected.")
	var/turf/target = city.cyb_district_destination(districts[1])
	TEST_ASSERT(target && get_area(target) == districts[districts[1]], "The assignment must be in the chosen district.")
	var/turf/start = run_loc_floor_bottom_left
	var/cop_type = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/a = allocate(__IMPLIED_TYPE__, 1, "police", null, cop_type, list(start))
	var/datum/cyberpunk_city_staff_slot/b = allocate(__IMPLIED_TYPE__, 2, "police", null, cop_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/first = allocate(cop_type, start, null, a)
	var/mob/living/carbon/human/cyberpunk_npc/second = allocate(cop_type, get_step(start, EAST), null, b)
	a.occupant = WEAKREF(first)
	b.occupant = WEAKREF(second)
	var/mob/living/carbon/human/consistent/civilian = allocate(__IMPLIED_TYPE__, start)
	TEST_ASSERT(!cyb_can_dispatch_staff(civilian, null), "A civilian cannot dispatch police.")
	TEST_ASSERT(cyb_receives_security_alert(first, null), "Police must receive municipal alerts.")
	TEST_ASSERT(!cyb_receives_security_alert(civilian, null), "Civilian devices must not receive restricted alerts.")
	var/obj/item/modular_computer/pda/security/pda = allocate(__IMPLIED_TYPE__, first)
	var/datum/job/cyberpunk/police_officer/job = SSjob.get_job_type(/datum/job/cyberpunk/police_officer)
	job.apply_cyberpunk_role_grants(first, TRUE)
	var/datum/computer_file/program/cyberpunk_patrol/app = pda.find_file_by_name("city_patrol")
	TEST_ASSERT(app && app.can_run(first) && !app.can_run(civilian), "Patrol dispatch must be installed and check its current operator.")
	var/list/data = app.ui_data(first)
	TEST_ASSERT(data["staffDispatch"] && !data["corporations"], "Field dispatch must not expose government data.")
	var/list/saved_slots = city.staff_slots
	city.staff_slots = list(a)
	var/solo = city.cyb_staff_dispatch(target, first, null)
	var/partial = first.ai_controller.blackboard[BB_CP_STAFF_DISPATCH]
	city.staff_slots += b
	var/duplicate = city.cyb_staff_dispatch(target, first, null, REF(first), "go", REF(first))
	var/sent = city.cyb_staff_dispatch(target, first, null, null, "patrol", REF(second))
	var/reassigned = city.cyb_staff_dispatch(target, first, null)
	city.staff_slots = saved_slots
	TEST_ASSERT(!solo && !partial && !duplicate, "A partial or duplicated pair must not receive an order.")
	TEST_ASSERT(sent && !reassigned, "A pair must accept exactly one order while en route.")
	var/list/order_a = first.ai_controller.blackboard[BB_CP_STAFF_DISPATCH]
	var/list/order_b = second.ai_controller.blackboard[BB_CP_STAFF_DISPATCH]
	TEST_ASSERT(order_a && order_b && order_b["target"] == target && get_dist(order_a["target"], target) == 1, "Patrol partners must have distinct adjacent destinations.")

	first.ai_controller.cyberpunk_plan_staff_work()
	second.ai_controller.cyberpunk_plan_staff_work()
	TEST_ASSERT_EQUAL(first.ai_controller.blackboard[BB_CP_CITY_TASK], CP_AI_TASK_EMERGENCY_RESPONSE, "The partner must leave on dispatch.")
	TEST_ASSERT_EQUAL(second.ai_controller.blackboard[BB_CP_CITY_TASK], CP_AI_TASK_EMERGENCY_RESPONSE, "The lead must leave on dispatch.")

/datum/unit_test/cyberpunk_patrol_movement/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/cop_type = /mob/living/carbon/human/cyberpunk_npc/security
	// Keep the isolated officer out of a live pair that may already be on duty.
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, length(SScyberpunk_city_ai.police_slots) + 2, "police", null, cop_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/officer = allocate(cop_type, start, null, slot)
	var/datum/ai_controller/brain = officer.ai_controller
	brain.set_blackboard_key(BB_CP_STAFF_POST, start)
	var/turf/stop = get_step(get_step(start, NORTH), NORTH)
	// Cross the pursuit leash while walking a fixed beat. The movement must survive grid updates.
	brain.max_target_distance = 1
	brain.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, stop, null)
	brain.queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city, BB_CP_ROUTE_TARGET)
	brain.check_target_max_distance()
	TEST_ASSERT_EQUAL(brain.current_movement_target, stop, "A street waypoint must not get cancelled by the combat leash.")
	brain.CancelActions()
	brain.cyberpunk_clear_city_task()

	// The final step from an adjacent tile must also exist in a phantom route.
	officer.forceMove(get_step(start, NORTH))
	brain.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, stop, null)
	brain.phantom_body = allocate(/obj/effect/cyberpunk_phantom_body, get_turf(officer))
	brain.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, get_turf(officer))
	brain.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_TRAVELING)
	officer.forceMove(brain.phantom_body)
	brain.cyberpunk_process_phantom_route(BB_CP_CARGO_RECEIVER, CP_AI_TASK_WORKING)
	var/list/route = brain.blackboard[BB_CP_PHANTOM_PATH]
	TEST_ASSERT(brain.blackboard[BB_CP_PHANTOM_PATH_PENDING] || (length(route) && route[length(route)] == stop), "The phantom route must not stop one tile early.")
	brain.cyberpunk_materialize_phantom("patrol test")
	TEST_ASSERT_EQUAL(brain.blackboard[BB_CP_ROUTE_TARGET], stop, "Entering player view must retain the current leg.")
	TEST_ASSERT(!brain.cyb_city_work_target_reached(stop), "The physical patrol must complete its final step.")
	brain.cyberpunk_clear_city_task()

	if(!cyberpunk_city_staff_enabled())
		return
	var/area/street = GLOB.areas_by_type[/area/cyberpunk/city/road]
	TEST_ASSERT(!SScyberpunk_city_ai.cyb_patrol_sector_stop(street, start), "A remote post must never fall back to a live lane.")
	// A route that has stopped progressing must be replaced without changing manual orders.
	slot.patrol_stops = list(stop)
	slot.patrol_progress = get_turf(officer)
	brain.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, stop, null)
	brain.cyberpunk_plan_staff_work()
	TEST_ASSERT(brain.blackboard[BB_CP_ROUTE_TARGET] && brain.blackboard[BB_CP_ROUTE_TARGET] != stop, "A blocked routine stop must be abandoned.")
	TEST_ASSERT_EQUAL(slot.patrol_progress, get_turf(officer), "The next leg must track movement from its first step.")
	brain.cyberpunk_clear_city_task()
	brain.cyb_finish_staff_dispatch("На месте")
	TEST_ASSERT(brain.blackboard[BB_CP_STAFF_NEXT_PLAN] <= world.time, "A completed dispatch must release the unit for its next patrol.")

/datum/unit_test/cyberpunk_benn_guard_rounds/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/post
	for(var/obj/effect/landmark/cyberpunk_city_point/staff/point as anything in SScyberpunk_city_ai.city_points["staff"])
		if(point.role_key == "guard:benn")
			post = get_turf(point)
			break
	TEST_ASSERT(istype(get_area(post), /area/cyberpunk/city/corporate/benn/lobby), "Missing guard post in the Benn lobby.")
	var/kind = /mob/living/carbon/human/cyberpunk_npc/corporate_guard
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 2, "guard", CYBERPUNK_CORP_BENN, kind, list(post))
	var/mob/living/carbon/human/cyberpunk_npc/guard = allocate(kind, post, CYBERPUNK_CORP_BENN, slot)
	var/datum/ai_controller/ai = guard.ai_controller
	ai.set_blackboard_key(BB_CP_STAFF_POST, post)
	ai.cyberpunk_plan_staff_work()
	var/turf/stop = ai.blackboard[BB_CP_ROUTE_TARGET]
	TEST_ASSERT(stop && get_area(stop) != get_area(post), "The guard must be able to leave the lobby.")
	TEST_ASSERT_EQUAL(ai.cyb_patrol_company(post, stop), CYBERPUNK_CORP_BENN, "Routine guard patrol left company premises.")
	TEST_ASSERT(cyb_watch_spot(stop), "The guard must not block a passage.")
	for(var/list/edge as anything in ai.cyberpunk_city_z_edges(post, stop))
		TEST_ASSERT_EQUAL(get_cyberpunk_corporate_zone_company(get_area(edge["exit"])), CYBERPUNK_CORP_BENN, "A routine patrol must use internal stairs.")

/datum/unit_test/cyberpunk_patrol_watch/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/stop = get_step(start, NORTH)
	var/turf/incident = get_step(start, EAST)
	for(var/role in list("guard", "police"))
		var/kind = role == "guard" ? /mob/living/carbon/human/cyberpunk_npc/corporate_guard : /mob/living/carbon/human/cyberpunk_npc/security
		var/company = role == "guard" ? CYBERPUNK_CORP_BENN : null
		var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, role, company, kind, list(start))
		var/mob/living/carbon/human/cyberpunk_npc/unit = allocate(kind, start, company, slot)
		var/datum/ai_controller/ai = unit.ai_controller
		ai.set_blackboard_key(BB_CP_STAFF_POST, start)
		ai.cyb_assign_beat(unit, stop)
		ai.cyberpunk_work_city_task(1)
		TEST_ASSERT(!ai.blackboard[BB_CP_CITY_WORK_STARTED], "A [role] must reach the observation point before stopping.")
		unit.forceMove(stop)
		ai.cyberpunk_work_city_task(1)
		TEST_ASSERT_EQUAL(ai.blackboard[BB_CP_CITY_TASK_FINISH_AT], world.time + 30 SECONDS, "Wrong watch duration.")
		TEST_ASSERT_EQUAL(ai.blackboard[BB_CP_CITY_TASK_STATE], CP_AI_TASK_WORKING, "Observation is not a travel timeout.")
		TEST_ASSERT(slot.next_look_at > world.time, "The [role] must look around while on watch.")
		ai.set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time)
		ai.cyberpunk_work_city_task(1)
		TEST_ASSERT_NULL(ai.blackboard[BB_CP_CITY_TASK], "The [role] must finish the watch.")
		TEST_ASSERT(ai.blackboard[BB_CP_STAFF_NEXT_PLAN] <= world.time, "The next leg must be available immediately.")
		ai.cyb_assign_beat(unit, stop)
		ai.cyberpunk_work_city_task(1)
		ai.cyb_report_law_case(incident, null, "выстрел", 2)
		TEST_ASSERT(ai.blackboard[BB_CP_LAW_CASE] && !ai.blackboard[BB_CP_CITY_TASK], "An incident must interrupt the watch immediately.")
		ai.cyb_clear_law_case()
		ai.cyb_assign_beat(unit, stop)
		ai.cyberpunk_work_city_task(1)
		cyb_queue_staff_order(unit, incident, "go")
		ai.cyberpunk_plan_staff_work()
		TEST_ASSERT_EQUAL(ai.blackboard[BB_CP_CITY_TASK], CP_AI_TASK_EMERGENCY_RESPONSE, "An order must interrupt observation.")
		TEST_ASSERT_EQUAL(ai.blackboard[BB_CP_ROUTE_TARGET], incident, "The [role] kept the old stop.")
		qdel(unit)

/datum/unit_test/cyberpunk_arrivals_train/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/obj/docking_port/mobile/arrivals/cyberpunk_intercity/port = SSshuttle.arrivals
	TEST_ASSERT(istype(port) && port.at_platform(port.depot_platform), "Train not ready in departure bay.")
	var/datum/transport_controller/linear/cyberpunk_intercity/train = port.train_controller
	var/turf/approach = port.approach_platform
	var/turf/edge = get_step(approach, WEST)
	var/turf/safe = get_step(approach, SOUTH)
	var/mob/living/carbon/human/consistent/on_track = allocate(__IMPLIED_TYPE__, approach)
	var/mob/living/carbon/human/consistent/in_front = allocate(__IMPLIED_TYPE__, edge)
	var/mob/living/carbon/human/consistent/near = allocate(__IMPLIED_TYPE__, safe)
	var/mob/living/carbon/human/consistent/passenger = allocate(__IMPLIED_TYPE__, get_step(port.depot_platform, NORTHEAST))
	var/obj/structure/closet/crate/blocker = allocate(__IMPLIED_TYPE__, get_step(approach, EAST))
	TEST_ASSERT(!train.transfer_train(approach) && !QDELETED(on_track), "No damage on invalid transfer.")
	qdel(blocker)
	TEST_ASSERT(train.transfer_train(approach) && QDELETED(on_track), "Living obstacle blocked arrival.")
	TEST_ASSERT(!QDELETED(in_front) && !QDELETED(passenger) && get_turf(passenger) == get_step(approach, NORTHEAST), "Invalid transfer passenger or front edge.")
	train.target_turf = port.city_platform
	train.moving = TRUE
	train.next_move_at = 0
	train.process(0.3)
	train.moving = FALSE
	TEST_ASSERT(QDELETED(in_front) && port.at_platform(edge), "Leading edge did not clear.")
	TEST_ASSERT(!QDELETED(passenger) && get_turf(passenger) == get_step(edge, NORTHEAST) && !QDELETED(near), "Passenger or platform victim.")
	TEST_ASSERT(train.transfer_train(port.depot_platform), "Could not restore train.")

/datum/unit_test/cyberpunk_arrivals_walk/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	TEST_ASSERT(length(city.arrival_exits) >= 2, "Missing the side exits from the intercity platform.")
	var/turf/exit = city.arrival_exits[1]
	var/turf/platform = get_step(exit, NORTH)
	var/turf/rail = get_step(get_step(platform, NORTH), NORTH)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/walker = allocate(__IMPLIED_TYPE__, exit)
	var/datum/can_pass_info/walk_info = allocate(__IMPLIED_TYPE__, walker)
	TEST_ASSERT(!cyb_stopping_place(platform) && !cyberpunk_turf_is_clear_for_city_spawn(rail), "No stopping or spawning in arrivals.")
	TEST_ASSERT(exit.LinkBlockedWithAccess(platform, walk_info) && !walker.Move(platform, NORTH), "NPCs must stay outside arrivals even when taking a direct step.")
	walker.forceMove(rail)
	var/datum/ai_planning_subtree/cyberpunk_leave_arrivals/evacuate = GLOB.ai_subtrees[/datum/ai_planning_subtree/cyberpunk_leave_arrivals]
	evacuate.SelectBehaviors(walker.ai_controller, 0.1)
	var/turf/target = walker.ai_controller.blackboard[BB_CP_ARRIVAL_EXIT]
	TEST_ASSERT(target in city.arrival_exits, "The NPC must choose an exit when placed on the rails.")
	var/list/route = get_path_to(walker, target, mintargetdist = 0, access = walker.ai_controller.get_access())
	TEST_ASSERT(length(route), "The platform restriction must allow escape.")
	for(var/turf/tile as anything in route)
		TEST_ASSERT(walker.Move(tile, get_dir(walker, tile)), "The actual escape path is blocked.")
	TEST_ASSERT(!city.arrival_zones[walker.loc], "NPC did not reach the city.")
	walker.forceMove(run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, exit)
	TEST_ASSERT(person.Move(platform, NORTH), "Passengers must still be able to board.")

/datum/unit_test/cyberpunk_city_car_stride/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	city.ensure_traffic_network()
	var/turf/start
	for(var/turf/candidate as anything in city.lane_next)
		var/turf/check = candidate
		for(var/i in 1 to 8)
			if(city.crossings[check] || city.lane_next[check] != get_step(check, NORTH) || city.lane_blocked(null, check))
				break
			check = city.lane_next[check]
		if(check.y - candidate.y == 8)
			start = candidate
			break
	TEST_ASSERT_NOTNULL(start, "No clear straight road for the stride test.")
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/city/car = allocate(__IMPLIED_TYPE__, start)
	STOP_PROCESSING(SSfastprocess, car)
	TEST_ASSERT(car.cyb_start_drive(), "Missing city driver.")
	var/mob/living/driver = car.city_driver.resolve()
	car.current_speed = 72
	var/initial_y = car.cy_world_py
	for(var/tick in 1 to 9)
		car.update_pixel_movement(0.2)
		TEST_ASSERT(abs(car.cy_world_py - initial_y - 14.4 * tick) < 0.02, "Car lost distance at step [tick].")
	TEST_ASSERT_EQUAL(car.lane_position.y, start.y + 4, "The lane must advance with the vehicle.")
	var/before_stop = car.cy_world_py
	allocate(/mob/living/carbon/human/consistent, get_step(car.lane_position, NORTH))
	car.update_pixel_movement(0.2)
	TEST_ASSERT(car.cy_world_py == before_stop && !car.current_speed, "A pedestrian must still stop the car.")
	qdel(driver)
	var/obj/effect/cyberpunk_traffic_vehicle/background = allocate(__IMPLIED_TYPE__, start)
	STOP_PROCESSING(SSfastprocess, background)
	background.process(0.2)
	var/interval = background.next_move_at - world.time
	TEST_ASSERT(background.loc == get_step(start, NORTH) && interval > 0 && !(interval % SSfastprocess.wait), "Background car must advance on whole processing ticks.")
	TEST_ASSERT_EQUAL(background.glide_size, DELAY_TO_GLIDE_SIZE(interval), "The glide must cover the entire step interval.")

/datum/unit_test/cyberpunk_city_streets/Run()
	if(!cyberpunk_city_staff_enabled())
		return
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	city.ensure_traffic_network()
	TEST_ASSERT(length(city.lane_starts) && length(city.crossings), "City needs a vehicle lane and crossings.")
	var/turf/start = city.lane_starts[1]
	var/turf/here = start
	var/turf/approach
	for(var/i in 1 to length(city.lane_next))
		var/turf/next = city.lane_next[here]
		TEST_ASSERT(next && get_dist(here, next) == 1 && (city.closed_lanes[next] || city.crossings[next]), "Traffic must stay on a continuous road.")
		TEST_ASSERT(!cyb_stopping_place(here), "A traffic lane must not be a destination.")
		if(city.crossings[next])
			approach = here
		here = next
		if(here == start)
			break
	TEST_ASSERT_EQUAL(here, start, "The vehicle lane must close.")
	TEST_ASSERT(approach, "No vehicle approach to a crossing.")
	var/turf/crossing = city.lane_next[approach]
	var/obj/machinery/cyberpunk_traffic_light/light = city.crossings[crossing]
	var/turf/curb = get_turf(light)
	var/turf/entry = get_step(curb, get_dir(curb, crossing))
	TEST_ASSERT(!cyb_stopping_place(curb), "Pedestrians must leave the approach free.")
	var/old_green = light.pedestrian_green
	var/old_changing = light.phase_changing
	light.phase_changing = FALSE
	light.pedestrian_green = FALSE
	var/at_red = city.cyb_crossing_wait(curb, entry)
	light.pedestrian_green = TRUE
	var/car_waits = city.lane_blocked(null, approach)
	var/at_green = city.cyb_crossing_wait(curb, entry)
	light.phase_changing = TRUE
	var/at_yellow = city.cyb_crossing_wait(curb, entry)
	var/can_finish = !city.cyb_crossing_wait(entry, crossing)
	light.pedestrian_green = old_green
	light.phase_changing = old_changing
	TEST_ASSERT(at_red && !at_green && at_yellow && can_finish && car_waits, "Cars and pedestrians must yield in turn and clear the crossing.")
	var/turf/post
	for(var/turf/tile as anything in city.sidewalks)
		if(cyb_stopping_place(tile) && !city.crossings[tile])
			post = tile
			break
	TEST_ASSERT(post, "Missing a free street performance spot.")
	for(var/role in list("beggar", "musician"))
		var/mob/living/carbon/human/cyberpunk_npc/bystander/performer = allocate(__IMPLIED_TYPE__, curb)
		performer.cyb_pick_habits()
		performer.cyb_adopt_street_role(role)
		performer.cyb_at_street_stop()
		TEST_ASSERT_NULL(performer.cyb_street_post, "The [role] must not block a crossing.")
		performer.forceMove(post)
		performer.cyb_at_street_stop()
		TEST_ASSERT_EQUAL(performer.cyb_street_post, post, "The [role] must settle at a safe street stop.")
		city.maintain_roaming(list(performer), list())
		TEST_ASSERT_NULL(performer.ai_controller.blackboard[BB_CP_CITY_TASK], "The [role] should stay at their post.")
		qdel(performer)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/walker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	walker.cyb_pick_habits()
	var/datum/ai_controller/ai = walker.ai_controller
	ai.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, curb, null)
	var/datum/can_pass_info/pedestrian = new(walker, ai.get_access())
	TEST_ASSERT(pedestrian.cyb_closed_lanes[approach] && !pedestrian.cyb_closed_lanes[entry], "Walkers may only cross at crossings.")
	qdel(pedestrian)
	ai.set_blackboard_key(BB_CP_PANIC_UNTIL, world.time + 1 SECONDS)
	TEST_ASSERT(!walker.cyb_walks_city_streets(), "A fleeing civilian must not wait at the light.")

	// Deleting an off-screen pedestrian must not re-enter the world from the holder.
	ai.phantom_body = allocate(/obj/effect/cyberpunk_phantom_body, get_turf(walker))
	ai.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, get_turf(walker))
	ai.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_TRAVELING)
	walker.forceMove(ai.phantom_body)
	var/obj/effect/cyberpunk_phantom_body/holder = ai.phantom_body
	qdel(walker)
	TEST_ASSERT(QDELETED(holder), "Cleanup must release the pedestrian's phantom body.")

/datum/unit_test/cyberpunk_street_profiles/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/near = get_step(start, NORTH)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, near)
	var/datum/bank_account/account = allocate(__IMPLIED_TYPE__, "Street test", null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = account
	person.equip_to_slot(badge, ITEM_SLOT_NECK)
	account.account_balance = 50
	for(var/role in list("wealthy", "beggar", "prophet", "streamer", "musician", "paranoid", "informant", "unstable", "troublemaker", "pickpocket", "looter"))
		var/mob/living/carbon/human/cyberpunk_npc/bystander/npc = allocate(__IMPLIED_TYPE__, start)
		npc.cyb_pick_habits()
		TEST_ASSERT(npc.cyb_adopt_street_role(role) && !npc.cyb_adopt_street_role(role), "Role [role] must only be assigned once.")
		TEST_ASSERT(length(pick_list(CYBERPUNK_NPC_AMBIENT_FILE, npc.cyberpunk_ambient_phrase_key)), "No phrases for [role].")
		switch(role)
			if("wealthy")
				TEST_ASSERT(npc.cyb_outing == "shop" && istype(npc.l_store, /obj/item/holochip), "Wealthy shopper missing money.")
			if("musician")
				TEST_ASSERT(istype(npc.get_active_held_item(), /obj/item/instrument/guitar), "Musician must hold the guitar.")
				TEST_ASSERT_EQUAL(npc.cyb_walk_delay, 0.5 SECONDS, "The musician must use the strolling pace.")
			if("streamer")
				TEST_ASSERT(istype(npc.get_active_held_item(), /obj/item/camera), "Streamer has no camera.")
			if("informant")
				npc.cyb_witness_street_event(near, "выстрел")
				var/rumor = npc.cyb_street_rumor
				TEST_ASSERT(rumor, "No eyewitness account.")
				npc.cyb_rumor_until = world.time
				TEST_ASSERT(!npc.cyb_finish_street_payment(person, account, rumor), "Expired information must be free of charges.")
				npc.cyb_rumor_until = world.time + 1 MINUTES
				TEST_ASSERT(npc.cyb_finish_street_payment(person, account, rumor), "Failed to pay the informant.")
				TEST_ASSERT(!npc.cyb_finish_street_payment(person, account, rumor), "A second confirmation sold stale information.")
			if("beggar")
				TEST_ASSERT(npc.cyb_finish_street_payment(person, account, null), "Could not donate.")
				TEST_ASSERT_EQUAL(npc.cyberpunk_city_meal_account.account_balance, 5, "Donation did not reach the recipient.")
		qdel(npc)
	TEST_ASSERT_EQUAL(account.account_balance, 20, "Street services should charge exactly once.")

/datum/unit_test/cyberpunk_street_pockets/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/cyberpunk_npc/bystander/first = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/second = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	var/mob/living/carbon/human/cyberpunk_npc/bystander/victim = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	first.cyb_adopt_street_role("pickpocket")
	second.cyb_adopt_street_role("pickpocket")
	var/datum/cp13_sleight/street/attempt = allocate(__IMPLIED_TYPE__, first, victim)
	attempt.scan_zone()
	TEST_ASSERT_NULL(attempt.loot, "Empty pockets must not fall through to shoes.")
	TEST_ASSERT(!first.cyb_reserve_pocket_check(victim), "Empty pockets consumed a roll.")
	var/obj/item/holochip/cash = allocate(__IMPLIED_TYPE__, victim, 10)
	victim.equip_to_slot(cash, ITEM_SLOT_LPOCKET)
	TEST_ASSERT(first.cyb_reserve_pocket_check(victim), "First roll should be available.")
	TEST_ASSERT(!second.cyb_reserve_pocket_check(victim), "A crowd must not multiply theft rolls.")
	TEST_ASSERT_EQUAL(victim.cyb_pickpocket_check_at, world.time + 10 MINUTES, "Wrong protection window.")
	attempt.scan_zone()
	TEST_ASSERT_EQUAL(attempt.loot, cash, "The pocket action must select the real item.")
	TEST_ASSERT(attempt.can_continue() && attempt.take_loot(), "Failed to take a loose pocket item.")
	TEST_ASSERT_EQUAL(first.get_active_held_item(), cash, "The stolen item should be recoverable.")
	var/mob/living/carbon/human/cyberpunk_npc/bystander/looter = allocate(__IMPLIED_TYPE__, start)
	looter.cyb_adopt_street_role("looter")
	var/datum/cp13_sleight/street/raid = allocate(__IMPLIED_TYPE__, looter, victim)
	TEST_ASSERT(!raid.can_continue(), "A looter must leave living people alone.")
	victim.death()
	TEST_ASSERT(raid.can_continue(), "A looter must be able to reach a corpse.")

/datum/unit_test/cyberpunk_city_step_timing/Run()
	if(!cyberpunk_city_staff_enabled())
		return
	SScyberpunk_city_ai.ensure_traffic_network()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/ai_movement/jps/cyberpunk_city/movement = SSai_movement.movement_types[/datum/ai_movement/jps/cyberpunk_city]
	for(var/kind in list(/mob/living/carbon/human/cyberpunk_npc/runner, /mob/living/carbon/human/cyberpunk_npc/security, /mob/living/carbon/human/cyberpunk_npc/corporate_guard))
		var/mob/living/carbon/human/cyberpunk_npc/walker = allocate(kind, start)
		var/datum/ai_controller/ai = walker.ai_controller
		var/list/steps = list()
		for(var/i in 1 to 4)
			steps += get_ranged_target_turf(start, NORTH, i)
		walker.cyb_pick_habits()
		var/is_runner = istype(walker, /mob/living/carbon/human/cyberpunk_npc/runner)
		if(is_runner)
			TEST_ASSERT_EQUAL(walker.cyb_walk_delay, 0.3 SECONDS, "Runner must use the brisk walking profile.")
		else
			walker.cyb_walk_delay = 0.4 SECONDS
		ai.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, steps[4], null)
		var/datum/movement_packet/packet = allocate(__IMPLIED_TYPE__, walker)
		var/datum/move_loop/has_target/jps/cyberpunk_city/route = allocate(__IMPLIED_TYPE__, packet, SSai_movement, walker, MOVEMENT_DEFAULT_PRIORITY, NONE, ai)
		TEST_ASSERT(route.setup(1, INFINITY, steps[4], 1.5 SECONDS, 30, 0, list(), TRUE, null, TRUE, DIAGONAL_REMOVE_CLUNKY, steps), "Missing test path.")
		for(var/i in 1 to 4)
			if(i == 2)
				// A collision or sudden turn leaves the character in walk mode.
				walker.stop_sprinting(silent = TRUE)
				ai.set_blackboard_key(BB_CP_THREAT_TARGET, steps[4])
			if(i == 3)
				ai.clear_blackboard_key(BB_CP_THREAT_TARGET)
			if(i == 4)
				walker.stamina = 0
				ai.set_blackboard_key(BB_CP_THREAT_TARGET, steps[4])
			var/before_step = walker.stamina
			TEST_ASSERT(!movement.pre_move(route), "[kind] cannot start step [i].")
			route.process()
			var/running = i == 2 || (is_runner && i != 4)
			var/pace = (i == 1 || i == 3) ? max(ai.movement_delay, walker.cyb_walk_delay) : ai.movement_delay
			var/expected = CEILING(pace, world.tick_lag)
			TEST_ASSERT_EQUAL(walker.move_intent, running ? MOVE_INTENT_RUN : MOVE_INTENT_WALK, "[kind] wrong gait on step [i].")
			TEST_ASSERT_EQUAL(walker.stamina < before_step, running, "Only running should consume stamina.")
			TEST_ASSERT_EQUAL(walker.loc, steps[i], "[kind] must advance one tile per scheduled step.")
			TEST_ASSERT_EQUAL(route.delay, expected, "[kind] wrong step interval on step [i].")
			TEST_ASSERT(abs(walker.glide_size - MOVEMENT_ADJUSTED_GLIDE_SIZE(expected, SSai_movement.visual_delay)) < 0.01, "[kind] glide must last until the next scheduled step.")
		start = get_step(start, EAST)

/datum/unit_test/cyberpunk_patrol_pair/Run()
	var/turf/a = run_loc_floor_bottom_left
	var/turf/b = get_step(a, NORTH)
	var/mob/living/carbon/human/cyberpunk_npc/security/lead = allocate(__IMPLIED_TYPE__, a)
	var/mob/living/carbon/human/cyberpunk_npc/security/wing = allocate(__IMPLIED_TYPE__, b)
	var/datum/ai_controller/ai = lead.ai_controller
	ai.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, a, null)
	wing.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, get_step(a, EAST), null)
	ai.cyb_pair_with(wing)
	TEST_ASSERT_EQUAL(wing.ai_controller.cyb_walking_partner(), lead, "The follower needs the same partner.")
	TEST_ASSERT(ai.cyb_wait_at_stop(), "Lead must wait for an approaching partner.")
	wing.forceMove(get_step(a, EAST))
	TEST_ASSERT(!ai.cyb_wait_at_stop(), "A reunited pair must be free to leave.")
	var/datum/movement_packet/packet = allocate(__IMPLIED_TYPE__, lead)
	var/datum/move_loop/has_target/jps/cyberpunk_city/route = allocate(__IMPLIED_TYPE__, packet, SSai_movement, lead, MOVEMENT_DEFAULT_PRIORITY, NONE, ai)
	var/turf/behind = get_step(a, NORTH)
	ai.cyb_trail = list(behind)
	wing.forceMove(get_ranged_target_turf(a, NORTH, 4))
	TEST_ASSERT_EQUAL(route.cyb_walk_pair(ai, wing, a), MOVELOOP_NOT_READY, "Leader must pause when the partner drops behind.")
	ai.cyb_wait_started = world.time - 4 SECONDS
	TEST_ASSERT_EQUAL(route.cyb_walk_pair(ai, wing, a), MOVELOOP_SUCCESS, "Leader must return along the trail after waiting.")
	TEST_ASSERT_EQUAL(get_turf(lead), behind, "Leader must take a physical step back.")

	// If only one partner is suspended, a slow background update must not split the pair.
	var/datum/ai_controller/follower = wing.ai_controller
	var/turf/virtual_tile = get_turf(wing)
	follower.phantom_body = allocate(/obj/effect/cyberpunk_phantom_body, virtual_tile)
	follower.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, virtual_tile)
	follower.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_TRAVELING)
	wing.forceMove(follower.phantom_body)
	TEST_ASSERT_EQUAL(route.cyb_walk_pair(ai, wing, behind), MOVELOOP_NOT_READY, "Physical officer must respect the virtual partner's position.")
	follower.set_blackboard_key(BB_CP_PHANTOM_PATH, list(virtual_tile, get_step(virtual_tile, NORTH)))
	follower.set_blackboard_key(BB_CP_PHANTOM_FINISH_AT, world.time)
	follower.cyberpunk_process_phantom_route(BB_CP_ROUTE_TARGET, CP_AI_TASK_WORKING)
	TEST_ASSERT_EQUAL(follower.cyberpunk_city_turf(), virtual_tile, "A background tick must not skip the separation limit.")
	wing.ai_controller.cyberpunk_clear_city_task()
	TEST_ASSERT(!ai.cyb_walking_partner() && !ai.cyb_wait_at_stop(), "An interrupted partner must release the other officer.")

/datum/unit_test/cyberpunk_patrol_shots/Run()
	var/turf/post = run_loc_floor_bottom_left
	var/cop_type = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "police", null, cop_type, list(post))
	var/mob/living/carbon/human/cyberpunk_npc/officer = allocate(cop_type, post, null, slot)
	var/mob/living/carbon/human/consistent/suspect = allocate(__IMPLIED_TYPE__, get_step(get_step(post, NORTH), NORTH))
	var/datum/ai_behavior/cyberpunk_staff_detain/behavior = allocate(__IMPLIED_TYPE__)
	var/obj/item/gun/energy/disabler/stunner = allocate(__IMPLIED_TYPE__, post)
	var/obj/item/gun/energy/laser/laser = allocate(__IMPLIED_TYPE__, post)
	var/datum/ai_controller/brain = officer.ai_controller
	brain.cyb_report_law_case(get_turf(suspect), suspect, "выстрел", 3)
	var/datum/cyberpunk_law_case/incident = brain.blackboard[BB_CP_LAW_CASE]
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	var/list/saved_sites = city.cyb_operation_sites
	city.cyb_operation_sites = list()
	behavior.perform(0.2, brain, incident, stunner)
	var/stunned = stunner.fire_cd && !length(city.cyb_operation_sites)
	brain.cyb_report_law_case(get_turf(suspect), suspect, "нападение", 4, officer_injured = TRUE)
	var/mob/living/carbon/human/consistent/bystander = allocate(__IMPLIED_TYPE__, get_step(post, NORTH))
	behavior.perform(0.2, brain, incident, laser)
	var/blocked = !laser.fire_cd && !length(city.cyb_operation_sites)
	bystander.forceMove(get_step(post, EAST))
	behavior.perform(0.2, brain, incident, laser)
	var/fired = laser.fire_cd && city.cyb_operation_sites[post] > world.time
	city.cyb_operation_sites = saved_sites
	TEST_ASSERT(stunned, "A successful non-lethal police shot must not announce an operation.")
	TEST_ASSERT(blocked, "A blocked lethal shot must not announce an operation.")
	TEST_ASSERT(fired, "A successful lethal police shot must announce an operation from the shooter's position.")

/datum/unit_test/cyberpunk_operation_zone/Run()
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	var/turf/scene = locate(2, 2, run_loc_floor_bottom_left.z)
	var/radius = ROUND_UP(max(getviewsize(world.view)) * 1.5)
	var/list/saved_sites = city.cyb_operation_sites
	city.cyb_operation_sites = list()
	city.cyb_mark_operation(scene)
	city.cyb_operation_sites[scene] = world.time
	city.cyb_mark_operation(scene)
	var/renewed = length(city.cyb_operation_sites) == 1 && city.cyb_operation_sites[scene] == world.time + 30 SECONDS
	var/inside = city.cyb_operation_near(locate(scene.x + radius, scene.y, scene.z))
	var/outside = city.cyb_operation_near(locate(scene.x + radius + 1, scene.y, scene.z))
	var/other_floor = city.cyb_operation_near(locate(scene.x, scene.y, scene.z == 1 ? 2 : 1))
	city.cyb_operation_sites[scene] = world.time
	city.cyb_refresh_operations()
	var/expired = !length(city.cyb_operation_sites)
	city.cyb_operation_sites = saved_sites
	TEST_ASSERT(renewed && expired, "Repeated shots must refresh a single site, and silence must end the operation.")
	TEST_ASSERT(inside && !outside && !other_floor, "A police operation covers one and a half screens on its own floor only.")
	var/atom/movable/screen/text/cyb_operation_banner/banner = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(banner.sweep && (banner.sweep in banner.vis_contents), "The operation indicator must have its animated sweep.")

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
	TEST_ASSERT(vendor.cyb_waiting_to_sleep && !vendor.IsSleeping(), "A vendor must lie down before falling asleep.")
	TEST_ASSERT(vendor.cyb_continue_scheduled_sleep("home") && vendor.IsSleeping(), "A vendor at home must fall asleep on the next schedule update.")
	TEST_ASSERT(vendor.cyb_continue_scheduled_sleep("home"), "Scheduled sleep must be planned through the night.")
	TEST_ASSERT(!vendor.cyb_continue_scheduled_sleep("work"), "The morning shift must end bed use.")
	TEST_ASSERT_NULL(vendor.buckled, "The schedule must release the vendor from their bed.")
	TEST_ASSERT(vendor.IsSleeping(), "The schedule must not remove sleep effects. They expire naturally.")
	vendor.SetSleeping(0)
	vendor.cyberpunk_perform_city_activity("home")
	TEST_ASSERT_EQUAL(vendor.buckled, bed, "A vendor must be able to sleep again.")
	vendor.ai_controller.set_blackboard_key(BB_CP_THREAT_TARGET, bystander)
	TEST_ASSERT(!vendor.cyb_continue_scheduled_sleep("home") && !vendor.buckled, "Danger must interrupt scheduled bed use.")
	TEST_ASSERT(!vendor.cyb_waiting_to_sleep && !vendor.IsSleeping(), "An interrupted vendor must not go to sleep after leaving the bed.")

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
