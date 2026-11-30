// CP13 city task request layer.
// This is a producer/dispatcher shim over tg AI controllers, not a separate AI core.

/mob/living/var/next_cyberpunk_corporate_trespass_report = 0

/datum/cyberpunk_ai_task_request
	var/task_type = CP_AI_TASK_WORK
	var/atom/source
	var/atom/target
	var/atom/cargo
	var/contract_id
	var/atom/return_point
	var/required_capabilities = 0
	var/faction
	var/priority = 0
	var/duration = 30 SECONDS
	var/created_at = 0
	var/failure_reason

/datum/cyberpunk_ai_task_request/New(new_task_type, atom/new_source, atom/new_target, atom/new_cargo, new_contract_id, new_duration = 30 SECONDS, atom/new_return_point, new_required_capabilities = 0, new_faction = null)
	task_type = new_task_type || CP_AI_TASK_WORK
	source = new_source
	target = new_target
	cargo = new_cargo
	contract_id = new_contract_id
	duration = new_duration
	return_point = new_return_point
	required_capabilities = new_required_capabilities
	faction = new_faction
	created_at = world.time

/datum/cyberpunk_ai_task_request/proc/is_valid()
	if((source && QDELETED(source)) || (target && QDELETED(target)) || (cargo && QDELETED(cargo)) || (return_point && QDELETED(return_point)))
		failure_reason = "target deleted"
		return FALSE
	if(task_type in list(CP_AI_TASK_DELIVERY, CP_AI_TASK_CONTRACT, CP_AI_TASK_CARGO))
		if(!target)
			failure_reason = "missing delivery target"
			return FALSE
	return TRUE

/datum/cyberpunk_ai_task_request/proc/can_use_controller(datum/ai_controller/controller)
	if(!controller?.pawn || QDELETED(controller.pawn))
		return FALSE
	if(controller.blackboard_key_exists(BB_CP_CITY_TASK))
		return FALSE
	if(required_capabilities && ((controller.blackboard[BB_CP_AI_CAPABILITIES] || 0) & required_capabilities) != required_capabilities)
		return FALSE
	if(!isnull(faction) && controller.blackboard[BB_CP_AI_FACTION] && controller.blackboard[BB_CP_AI_FACTION] != faction)
		return FALSE
	var/mob/living/living_pawn = controller.pawn
	if(!istype(living_pawn) || living_pawn.client || living_pawn.stat == DEAD)
		return FALSE
	return TRUE

/datum/cyberpunk_ai_task_request/proc/score_controller(datum/ai_controller/controller)
	var/turf/pawn_turf = get_turf(controller.pawn)
	var/turf/source_turf = get_turf(source || target)
	if(!pawn_turf || !source_turf)
		return 0
	var/level_bonus = (controller.blackboard[BB_CP_AI_LEVEL] || 1) * 10
	return priority + level_bonus + controller.cyberpunk_role_task_weight(task_type) - get_dist(pawn_turf, source_turf)

/datum/cyberpunk_ai_task_request/proc/dispatch()
	if(!is_valid())
		return FALSE
	var/datum/ai_controller/best_controller
	var/best_score = -INFINITY
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		var/datum/ai_controller/controller = candidate.ai_controller
		if(!can_use_controller(controller))
			continue
		var/current_score = score_controller(controller)
		if(current_score <= best_score)
			continue
		best_score = current_score
		best_controller = controller
	if(!best_controller)
		failure_reason = "no available city AI"
		return FALSE
	best_controller.cyberpunk_assign_city_task(task_type, source, target, cargo, contract_id, duration, return_point)
	return TRUE

/proc/cyberpunk_dispatch_ai_task(datum/cyberpunk_ai_task_request/request)
	return request?.dispatch()

/proc/cyberpunk_request_ai_delivery(atom/source, atom/target, atom/cargo, contract_id = null, atom/return_point = null, required_capabilities = CP_AI_CAP_CARGO_SLOT)
	var/datum/cyberpunk_ai_task_request/request = new /datum/cyberpunk_ai_task_request(
		CP_AI_TASK_DELIVERY,
		source,
		target,
		cargo,
		contract_id,
		30 SECONDS,
		return_point,
		required_capabilities,
	)
	var/succeeded = request.dispatch()
	qdel(request)
	return succeeded

/proc/cyberpunk_request_ai_repair(atom/target, atom/source = null)
	var/datum/cyberpunk_ai_task_request/request = new /datum/cyberpunk_ai_task_request(
		CP_AI_TASK_REPAIR,
		source,
		target,
		null,
		null,
		2 MINUTES,
		source,
		CP_AI_CAP_REPAIR,
	)
	var/succeeded = request.dispatch()
	qdel(request)
	return succeeded

/proc/cyberpunk_request_ai_evacuate(mob/living/target, atom/destination, atom/source = null)
	if(!target || !destination)
		return FALSE
	var/datum/cyberpunk_ai_task_request/request = new /datum/cyberpunk_ai_task_request(
		CP_AI_TASK_DELIVERY,
		source || target,
		destination,
		target,
		null,
		2 MINUTES,
		source,
		CP_AI_CAP_HANDS,
	)
	var/succeeded = request.dispatch()
	qdel(request)
	return succeeded

/proc/cyberpunk_request_avi_delivery(atom/pickup, atom/dropoff, list/cargo_atoms, mob/living/customer = null)
	var/turf/pickup_turf = get_turf(pickup)
	var/turf/dropoff_turf = get_turf(dropoff)
	if(!pickup_turf || !dropoff_turf || !length(cargo_atoms))
		return FALSE
	var/obj/vehicle/ridden/cyberpunk/avi/avi = new(pickup_turf)
	avi.cyberpunk_route_corporation_id = CYBERPUNK_CORP_STARLIGHT
	if(!avi.start_cyberpunk_avi_delivery(pickup_turf, dropoff_turf, cargo_atoms))
		qdel(avi)
		return FALSE
	avi.track_starlight_delivery(customer, cargo_atoms, dropoff_turf)
	return TRUE

/proc/cyberpunk_request_mule_delivery(atom/pickup, atom/dropoff, list/cargo_atoms, mob/living/customer = null)
	var/turf/pickup_turf = get_turf(pickup)
	var/turf/dropoff_turf = get_turf(dropoff)
	if(!pickup_turf || !dropoff_turf || pickup_turf.z != dropoff_turf.z || !length(cargo_atoms))
		return FALSE
	var/obj/vehicle/ridden/cyberpunk/cargo/mule = new(pickup_turf)
	mule.cyberpunk_route_corporation_id = CYBERPUNK_CORP_STARLIGHT
	if(!mule.start_cyberpunk_mule_delivery(pickup_turf, dropoff_turf, cargo_atoms))
		qdel(mule)
		return FALSE
	mule.track_starlight_delivery(customer, cargo_atoms, dropoff_turf)
	return TRUE

/proc/cyberpunk_starlight_delivery_cost(transport, list/cargo_atoms)
	var/base_cost = transport == "mule" ? 35 : 75
	return base_cost + max(1, length(cargo_atoms)) * 15

/proc/cyberpunk_request_starlight_delivery(mob/living/customer, atom/pickup, atom/dropoff, list/cargo_atoms, transport = "avi")
	if(!pickup || !dropoff || !length(cargo_atoms))
		return FALSE
	transport = lowertext("[transport]")
	var/cost = cyberpunk_starlight_delivery_cost(transport, cargo_atoms)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	var/datum/bank_account/customer_account = customer?.get_bank_account()
	if(customer)
		if(!customer_account || !customer_account.adjust_money(-cost, "Starlight [transport] delivery"))
			to_chat(customer, span_warning("Unable to pay Starlight delivery fee ([cost][MONEY_SYMBOL])."))
			return FALSE
	if(!corporation?.service_auto_enabled || !corporation.dispatch_agent("courier route", 5 MINUTES))
		customer_account?.adjust_money(cost, "Starlight delivery unavailable refund")
		return FALSE
	var/succeeded = transport == "mule" ? cyberpunk_request_mule_delivery(pickup, dropoff, cargo_atoms, customer) : cyberpunk_request_avi_delivery(pickup, dropoff, cargo_atoms, customer)
	if(!succeeded)
		if(customer)
			customer_account?.adjust_money(cost, "Starlight delivery refund")
		return FALSE
	corporation.add_funds(cost, "manual [transport] delivery")
	return TRUE

/proc/cyberpunk_find_security_delivery_turf()
	for(var/area/security_area as anything in GLOB.areas)
		if(!istype(security_area, /area/cyberpunk/city/security))
			continue
		for(var/turf/security_turf as anything in cyberpunk_area_turfs(security_area))
			if(security_turf && !isclosedturf(security_turf) && !isspaceturf(security_turf))
				return security_turf
	return null

/proc/cyberpunk_is_police_custody_area(atom/location)
	var/area/current_area = get_area(location)
	return istype(current_area, /area/station/security) || istype(current_area, /area/cyberpunk/city/security) || istype(current_area, /area/cyberpunk/city/civic/police)

/proc/cyberpunk_find_security_record_for_mob(mob/living/person)
	if(!person || !GLOB.manifest)
		return null
	var/person_name = ckey(person.real_name || person.name)
	if(!person_name)
		return null
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		if(record && ckey(record.name) == person_name)
			return record
	return null

/proc/cyberpunk_notify_ai_cargo_delivered(atom/cargo, mob/living/courier)
	if(!cargo || QDELETED(cargo))
		return FALSE
	if(hascall(cargo, "on_cyberpunk_ai_delivered"))
		return call(cargo, "on_cyberpunk_ai_delivered")(courier)
	return FALSE

/mob/living/proc/on_cyberpunk_ai_delivered(mob/living/courier)
	if(!istype(courier, /mob/living/carbon/human/cyberpunk_npc/security))
		return FALSE
	if(!cyberpunk_is_police_custody_area(src))
		return FALSE
	var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(src)
	if(!record || !(record.wanted_status in list(WANTED_ARREST, WANTED_SUSPECT)))
		return FALSE
	record.wanted_status = WANTED_PRISONER
	update_matching_security_huds(record.name)
	return TRUE

/// Explicit city-AI threat hook for systems that own the hostile event.
/datum/ai_controller/proc/cyberpunk_report_threat(atom/threat, level = 1, reason = "threat")
	if(!threat || QDELETED(threat))
		return FALSE
	level = max(1, round(level))
	var/current_level = blackboard[BB_CP_THREAT_LEVEL] || 0
	if(level < current_level && blackboard[BB_CP_THREAT_TARGET])
		return FALSE
	set_blackboard_key(BB_CP_THREAT_TARGET, threat)
	set_blackboard_key(BB_CP_THREAT_LEVEL, level)
	if(reason)
		set_blackboard_key(BB_CP_CITY_TASK_RESULT, "threat: [reason]")
	return TRUE

/datum/ai_controller/proc/cyberpunk_call_for_help(atom/threat, reason = "help")
	var/mob/living/living_pawn = pawn
	if(!istype(living_pawn))
		return FALSE
	for(var/mob/living/candidate as anything in view(12, living_pawn))
		var/datum/ai_controller/controller = candidate.ai_controller
		if(!controller || controller == src || !controller.cyberpunk_has_capability(CP_AI_CAP_COMBAT))
			continue
		controller.cyberpunk_report_threat(threat, (blackboard[BB_CP_THREAT_LEVEL] || 1) + 1, reason)
	living_pawn.say("Need backup.")
	return TRUE

/mob/living/proc/cyberpunk_report_ai_threat(atom/threat, level = 1, reason = "threat")
	return ai_controller?.cyberpunk_report_threat(threat, level, reason)

/proc/cyberpunk_city_ai_mobs()
	var/list/results = list()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(candidate.ai_controller)
			results += candidate
	return results

/proc/cyberpunk_ai_is_city_managed(mob/living/candidate)
	return candidate?.ai_controller?.blackboard_key_exists(BB_CP_AI_ROLE_PROFILE)

/proc/cyberpunk_is_safe_zone(atom/location)
	var/area/current_area = get_area(location)
	return current_area?.cyberpunk_safe_zone

/mob/living/proc/cyberpunk_report_violence_by(mob/living/attacker, level = 2)
	if(!attacker || attacker == src || QDELETED(attacker) || stat == DEAD)
		return FALSE
	return cyberpunk_report_city_violence(attacker, get_turf(src), cyberpunk_is_safe_zone(src), level)

/proc/cyberpunk_ai_ref(atom/target)
	return target ? REF(target) : null

/proc/cyberpunk_turf_is_clear_for_city_spawn(turf/target)
	if(!target || target.density || isclosedturf(target) || isspaceturf(target) || isgroundlessturf(target))
		return FALSE
	for(var/atom/movable/content as anything in target)
		if(content.density)
			return FALSE
	return TRUE

/proc/cyberpunk_turf_is_city_district_ground(turf/target)
	if(!cyberpunk_turf_is_clear_for_city_spawn(target))
		return FALSE
	return istype(get_area(target), /area/cyberpunk/city/district)

/proc/cyberpunk_random_turf_in_area_type(area_type, list/near_mobs, min_distance = 0, max_distance = INFINITY)
	var/list/candidates = list()
	for(var/area/current_area as anything in GLOB.areas)
		if(!istype(current_area, area_type))
			continue
		for(var/turf/current_turf as anything in cyberpunk_area_turfs(current_area))
			if(!cyberpunk_turf_is_clear_for_city_spawn(current_turf))
				continue
			if(length(near_mobs))
				var/near_someone = FALSE
				for(var/mob/living/nearby as anything in near_mobs)
					var/dist = get_dist(current_turf, nearby)
					if(dist >= min_distance && dist <= max_distance)
						near_someone = TRUE
						break
				if(!near_someone)
					continue
			candidates += current_turf
	if(!length(candidates))
		return null
	return pick(candidates)

/proc/cyberpunk_random_city_roam_turf(mob/living/carbon/human/cyberpunk_npc/npc, min_distance = 4, max_distance = 14)
	if(!npc)
		return null
	var/list/candidates = list()
	var/area/current_area = get_area(npc)
	if(istype(current_area, /area/cyberpunk/city/district))
		for(var/turf/current_turf as anything in cyberpunk_area_turfs(current_area))
			if(!cyberpunk_turf_is_city_district_ground(current_turf))
				continue
			var/turf_distance = get_dist(npc, current_turf)
			if(turf_distance < min_distance || turf_distance > max_distance)
				continue
			candidates += current_turf
	if(length(candidates))
		return pick(candidates)
	return cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district, list(npc), min_distance, max_distance)

/proc/cyberpunk_turf_is_city_road_ground(turf/target)
	if(!cyberpunk_turf_is_clear_for_city_spawn(target))
		return FALSE
	return istype(get_area(target), /area/cyberpunk/city/road)

/obj/effect/cyberpunk_traffic_node
	name = "city traffic node"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	var/node_kind = "pedestrian"
	var/list/linked_nodes = list()
	var/obj/machinery/cyberpunk_traffic_light/traffic_light

/obj/effect/cyberpunk_traffic_node/Initialize(mapload)
	. = ..()
	for(var/obj/machinery/cyberpunk_traffic_light/light in get_turf(src))
		traffic_light = light
		break
	SScyberpunk_city_ai?.traffic_nodes += src

/obj/effect/cyberpunk_traffic_node/Destroy()
	SScyberpunk_city_ai?.traffic_nodes -= src
	linked_nodes = null
	traffic_light = null
	return ..()

/obj/effect/cyberpunk_traffic_node/proc/link_to(obj/effect/cyberpunk_traffic_node/other)
	if(!other || other == src)
		return FALSE
	linked_nodes |= other
	other.linked_nodes |= src
	return TRUE

/obj/effect/cyberpunk_traffic_node/proc/pedestrian_can_enter()
	return QDELETED(traffic_light) || (!traffic_light.phase_changing && traffic_light.pedestrian_green)

/obj/effect/cyberpunk_traffic_node/proc/vehicle_can_enter()
	return QDELETED(traffic_light) || (!traffic_light.phase_changing && !traffic_light.pedestrian_green)

/obj/effect/cyberpunk_traffic_node/vehicle
	node_kind = "vehicle"

/obj/machinery/cyberpunk_traffic_light
	name = "городской светофор"
	desc = "Красный останавливает транспорт и разрешает переход. На жёлтый оба потока ждут."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/traffic_light.dmi'
	icon_state = "signal"
	anchored = TRUE
	density = FALSE
	var/pedestrian_green = TRUE
	var/phase_changing = FALSE
	var/next_switch_at = 0
	var/switch_interval = 20 SECONDS

/obj/machinery/cyberpunk_traffic_light/Initialize(mapload)
	. = ..()
	next_switch_at = world.time + rand(5 SECONDS, switch_interval)
	SScyberpunk_city_ai?.traffic_lights += src
	update_cyberpunk_traffic_light_icon()

/obj/machinery/cyberpunk_traffic_light/Destroy()
	SScyberpunk_city_ai?.traffic_lights -= src
	return ..()

/obj/machinery/cyberpunk_traffic_light/proc/process_cyberpunk_traffic_light()
	if(world.time < next_switch_at)
		return
	if(phase_changing)
		pedestrian_green = !pedestrian_green
		phase_changing = FALSE
		next_switch_at = world.time + switch_interval
	else
		phase_changing = TRUE
		next_switch_at = world.time + 5 SECONDS
	update_cyberpunk_traffic_light_icon()

/obj/machinery/cyberpunk_traffic_light/proc/update_cyberpunk_traffic_light_icon()
	update_appearance(UPDATE_OVERLAYS)
	set_light(1.5, 0.8, phase_changing ? COLOR_YELLOW : (pedestrian_green ? COLOR_RED : COLOR_GREEN))

/obj/machinery/cyberpunk_traffic_light/update_overlays()
	. = ..()
	var/phase = phase_changing ? "yellow" : (pedestrian_green ? "red" : "green")
	var/mutable_appearance/signal_lens = mutable_appearance(icon, phase)
	signal_lens.dir = dir
	. += signal_lens

/obj/structure/cyberpunk_parked_car
	name = "припаркованный седан"
	desc = "Припаркованная городская машина."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/parked_cars.dmi'
	icon_state = "Car"
	base_pixel_x = -24
	base_pixel_y = -24
	anchored = TRUE
	density = FALSE

/obj/structure/cyberpunk_parked_car/wagon
	name = "припаркованный универсал"
	icon_state = "Car-1"

/obj/structure/cyberpunk_parked_car/hatchback
	name = "припаркованный хетчбэк"
	icon_state = "Car-2"

/obj/structure/cyberpunk_parked_car/compact
	name = "припаркованная малолитражка"
	icon_state = "Car-3"

/obj/effect/cyberpunk_traffic_vehicle
	name = "city traffic"
	desc = "A lightweight city traffic proxy."
	icon = 'icons/obj/toys/car.dmi'
	icon_state = "car"
	anchored = FALSE
	density = FALSE
	var/obj/effect/cyberpunk_traffic_node/vehicle/current_node
	var/obj/effect/cyberpunk_traffic_node/vehicle/target_node
	var/obj/effect/cyberpunk_traffic_node/vehicle/previous_node
	var/next_move_at = 0
	var/route_hops = 0
	var/max_route_hops = 18

/obj/effect/cyberpunk_traffic_vehicle/Initialize(mapload, obj/effect/cyberpunk_traffic_node/vehicle/start_node)
	. = ..()
	current_node = start_node
	if(current_node)
		forceMove(get_turf(current_node))
	color = pick("#54d6ff", "#ffcf54", "#ff6b6b", "#b28cff", "#d7dde8")
	SScyberpunk_city_ai?.traffic_vehicles += src
	pick_next_node()

/obj/effect/cyberpunk_traffic_vehicle/Destroy()
	SScyberpunk_city_ai?.traffic_vehicles -= src
	current_node = null
	target_node = null
	previous_node = null
	return ..()

/obj/effect/cyberpunk_traffic_vehicle/proc/pick_next_node()
	if(!current_node || !length(current_node.linked_nodes))
		target_node = null
		return FALSE
	var/list/candidates = list()
	for(var/obj/effect/cyberpunk_traffic_node/vehicle/candidate as anything in current_node.linked_nodes)
		if(istype(candidate) && candidate != previous_node)
			candidates += candidate
	if(!length(candidates))
		for(var/obj/effect/cyberpunk_traffic_node/vehicle/candidate as anything in current_node.linked_nodes)
			if(istype(candidate))
				candidates += candidate
	target_node = length(candidates) ? pick(candidates) : null
	return !!target_node

/obj/effect/cyberpunk_traffic_vehicle/proc/process_cyberpunk_traffic()
	if(world.time < next_move_at)
		return
	next_move_at = world.time + 1 SECONDS
	if(!target_node || QDELETED(target_node))
		pick_next_node()
		return
	var/distance_to_target = get_dist(src, target_node)
	if(distance_to_target <= 0)
		previous_node = current_node
		current_node = target_node
		route_hops++
		if(route_hops >= max_route_hops)
			qdel(src)
			return
		pick_next_node()
		return
	if(distance_to_target == 1 && !target_node.vehicle_can_enter())
		return
	var/turf/next_turf = get_step(src, get_dir(src, target_node))
	if(next_turf && !cyberpunk_turf_is_city_road_ground(next_turf) && distance_to_target > 1)
		current_node = SScyberpunk_city_ai?.nearest_traffic_node(src, "vehicle", 4)
		pick_next_node()
		return
	if(next_turf && SScyberpunk_city_ai?.traffic_turf_blocked(next_turf, src))
		return
	dir = get_dir(src, target_node)
	step_towards(src, target_node)

/proc/cyberpunk_goap_extend_traffic_world_state(datum/ai_controller/controller, list/state)
	if(controller.blackboard[BB_CP_CITY_TASK] != "traffic_roam")
		return
	state["traffic_task"] = TRUE
	var/obj/effect/cyberpunk_traffic_node/target_node = controller.blackboard[BB_CP_ROUTE_TARGET]
	if(istype(target_node) && !target_node.pedestrian_can_enter())
		state["traffic_clear"] = FALSE

/proc/cyberpunk_goap_extend_traffic_actions(list/actions)
	actions += new /datum/cyberpunk_goap_action("wait_traffic_light", list("traffic_task" = TRUE, "target_exists" = TRUE, "traffic_clear" = FALSE), list("traffic_clear" = TRUE), 1)

/proc/cyberpunk_goap_queue_traffic_action(datum/ai_controller/controller, action_id)
	if(action_id != "wait_traffic_light")
		return FALSE
	controller.queue_behavior(/datum/ai_behavior/cyberpunk_wait_traffic_light)
	return TRUE

/datum/ai_behavior/cyberpunk_wait_traffic_light
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_wait_traffic_light/perform(seconds_per_tick, datum/ai_controller/controller)
	var/obj/effect/cyberpunk_traffic_node/target_node = controller.blackboard[BB_CP_ROUTE_TARGET]
	if(!istype(target_node) || target_node.pedestrian_can_enter())
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	controller.set_blackboard_key(BB_CP_CITY_TASK_RESULT, "waiting for pedestrian green")
	return AI_BEHAVIOR_DELAY

SUBSYSTEM_DEF(cyberpunk_city_ai)
	name = "Cyberpunk City AI"
	wait = 5 SECONDS
	priority = FIRE_PRIORITY_DEFAULT
	ss_flags = SS_NO_INIT
	var/max_bystanders = 18
	var/max_runners = 4
	var/max_workers = 5
	var/max_security = 6
	var/max_corporate_specialists_per_corp = 1
	var/max_traffic_nodes = 48
	var/max_traffic_lights = 12
	var/max_traffic_vehicles = 4
	var/traffic_interest_range = 24
	/// City NPCs must arrive off-screen: minimum spawn distance from any active player (widescreen view radius is ~10).
	var/npc_spawn_min_distance = 14
	/// Upper bound keeps arrivals within the player's district instead of piling everyone into one ring around them.
	var/npc_spawn_max_distance = 30
	var/traffic_network_ready = FALSE
	var/list/traffic_nodes = list()
	var/list/traffic_lights = list()
	var/list/traffic_vehicles = list()
	var/city_vendors_enabled = TRUE
	var/list/city_points = list()
	var/list/city_scheduled_npcs = list()
	var/list/city_missing_points = list()
	var/list/city_vendor_cases = list()
	var/list/city_grid_relays = list()
	var/city_case_sequence = 0
	/// Opt-in profiling experiment for calm NPCs waiting at home in their physical bodies.
	var/city_idle_life_experiment = FALSE
	var/city_idle_social_deferred = 0
	var/city_idle_social_batches = 0
	/// Player ckeys that recently had a visible NPC speak.
	var/list/ambient_speech_cooldowns = list()

/mob/living/carbon/human/cyberpunk_npc
	/// Staff hired to cover a vacancy, independent of the ambient population.
	var/cyberpunk_vacancy_role
	var/obj/effect/landmark/cyberpunk_city_point/cyberpunk_home_point
	var/obj/effect/landmark/cyberpunk_city_point/cyberpunk_work_point
	var/obj/effect/landmark/cyberpunk_city_point/cyberpunk_activity_point
	var/cyberpunk_schedule_activity
	var/cyberpunk_schedule_interrupted
	var/cyberpunk_next_activity = 0
	var/cyberpunk_idle_social_elapsed = 0
	var/cyberpunk_next_safe_recovery = 0
	var/cyberpunk_next_supply_check = 0
	var/cyberpunk_next_schedule_emote = 0
	var/cyberpunk_last_lunch_day = 0
	var/datum/bank_account/cyberpunk_city_meal_account
	var/turf/cyberpunk_schedule_route_target

/mob/living/carbon/human/cyberpunk_npc/cyberpunk_uses_city_schedule()
	return !!ai_controller && !client && !ckey && !mind?.key

/mob/living/carbon/human/cyberpunk_npc/cyberpunk_city_social_step(seconds_per_tick)
	// Continue every Life tick for breathing, damage, chemistry and combat. Only batch cosmetic body work.
	if(SScyberpunk_city_ai.city_idle_life_experiment && cyberpunk_uses_city_schedule() && cyberpunk_schedule_activity == "home" && loc == get_turf(cyberpunk_home_point) && stat == CONSCIOUS && !on_fire && !combat_mode && !pulledby && !buckled && !length(all_wounds) && health >= maxHealth && mood >= 0 && !reagents?.total_volume && ai_controller.blackboard[BB_CP_PHANTOM_STATE] == CP_AI_PHANTOM_INACTIVE && !ai_controller.blackboard[BB_CP_CITY_TASK] && !ai_controller.blackboard[BB_CP_THREAT_TARGET] && !ai_controller.cyberpunk_is_observable())
		cyberpunk_idle_social_elapsed += seconds_per_tick
		if(cyberpunk_idle_social_elapsed < 10)
			SScyberpunk_city_ai.city_idle_social_deferred++
			return 0
		SScyberpunk_city_ai.city_idle_social_batches++
		seconds_per_tick = 0 // current tick has already been added above
	. = seconds_per_tick + cyberpunk_idle_social_elapsed
	cyberpunk_idle_social_elapsed = 0

ADMIN_VERB(cyberpunk_idle_life_experiment, R_ADMIN, "CP13 NPC Idle Life Experiment", "Toggle batching of cosmetic Life work for unobserved NPCs waiting at home.", ADMIN_CATEGORY_GAME)
	if(!SScyberpunk_round.is_cyberpunk_daylight_map())
		return
	SScyberpunk_city_ai.city_idle_life_experiment = !SScyberpunk_city_ai.city_idle_life_experiment
	to_chat(user, span_notice("Эксперимент NPC Life [SScyberpunk_city_ai.city_idle_life_experiment ? "включён" : "выключен"]. Отложенных тиков: [SScyberpunk_city_ai.city_idle_social_deferred]. Пакетов: [SScyberpunk_city_ai.city_idle_social_batches]."))

/datum/controller/subsystem/cyberpunk_city_ai/fire(resumed)
	var/list/active_players = list()
	for(var/mob/living/player as anything in GLOB.player_list)
		if(player.client && player.stat != DEAD)
			active_players += player
	process_cyberpunk_schedules()
	process_cyberpunk_vendor_cases()
	if(!length(active_players))
		return
	ensure_traffic_network()
	process_traffic_lights()
	maintain_traffic_vehicles(active_players)
	process_traffic_vehicles(active_players)
	maintain_bystanders(active_players)
	maintain_runners(active_players)
	maintain_workers(active_players)
	maintain_security(active_players)
	maintain_corporate_specialists(active_players)
	process_city_needs(active_players)
	process_corporate_specialist_work(active_players)
	process_corporate_trespass(active_players)
	maintain_roaming(active_players)
	process_ambient_speech(active_players)

/datum/controller/subsystem/cyberpunk_city_ai/proc/ensure_traffic_network()
	if(traffic_network_ready)
		return
	traffic_network_ready = TRUE
	if(length(traffic_nodes))
		link_traffic_nodes()
		return
	create_automatic_traffic_network()
	link_traffic_nodes()

/datum/controller/subsystem/cyberpunk_city_ai/proc/create_automatic_traffic_network()
	for(var/obj/machinery/cyberpunk_traffic_light/light as anything in traffic_lights)
		if(QDELETED(light))
			continue
		add_mapped_crossing_nodes(light)
	for(var/area/current_area as anything in GLOB.areas)
		if(!istype(current_area, /area/cyberpunk/city/district))
			continue
		for(var/turf/current_turf as anything in cyberpunk_area_turfs(current_area))
			if(length(traffic_lights) >= max_traffic_lights)
				break
			if(!cyberpunk_turf_is_city_district_ground(current_turf))
				continue
			var/road_adjacent = FALSE
			for(var/direction in list(NORTH, SOUTH, EAST, WEST))
				if(istype(get_area(get_step(current_turf, direction)), /area/cyberpunk/city/road))
					road_adjacent = TRUE
					break
			if(!road_adjacent || ((current_turf.x + current_turf.y) % 7) || nearest_traffic_light(current_turf, 6))
				continue
			var/obj/machinery/cyberpunk_traffic_light/light = new(current_turf)
			var/obj/effect/cyberpunk_traffic_node/node = new(current_turf)
			node.traffic_light = light
	for(var/area/current_area as anything in GLOB.areas)
		if(!istype(current_area, /area/cyberpunk/city/road))
			continue
		for(var/turf/current_turf as anything in cyberpunk_area_turfs(current_area))
			if(length(traffic_nodes) >= max_traffic_nodes)
				break
			if(!cyberpunk_turf_is_city_road_ground(current_turf) || ((current_turf.x + current_turf.y) % 6) || nearest_traffic_node(current_turf, "vehicle", 5))
				continue
			var/obj/effect/cyberpunk_traffic_node/vehicle/node = new(current_turf)
			node.traffic_light = nearest_traffic_light(current_turf, 3)

/datum/controller/subsystem/cyberpunk_city_ai/proc/add_mapped_crossing_nodes(obj/machinery/cyberpunk_traffic_light/light)
	new /obj/effect/cyberpunk_traffic_node(get_turf(light))
	for(var/road_direction in GLOB.cardinals)
		var/turf/crossing = get_step(light, road_direction)
		if(!cyberpunk_turf_is_city_road_ground(crossing))
			continue
		var/turf/inner_lane = get_step(crossing, road_direction)
		if(cyberpunk_turf_is_city_road_ground(inner_lane))
			crossing = inner_lane
		var/obj/effect/cyberpunk_traffic_node/vehicle/node = new(crossing)
		node.traffic_light = light
		// Put approaches on the same lane so the normal route linker includes the crossing.
		for(var/angle in list(90, -90))
			var/turf/approach = get_ranged_target_turf(crossing, turn(road_direction, angle), 6)
			if(cyberpunk_turf_is_city_road_ground(approach) && !nearest_traffic_node(approach, "vehicle", 2))
				new /obj/effect/cyberpunk_traffic_node/vehicle(approach)
		return

/datum/controller/subsystem/cyberpunk_city_ai/proc/link_traffic_nodes()
	for(var/obj/effect/cyberpunk_traffic_node/node as anything in traffic_nodes)
		if(QDELETED(node))
			continue
		node.linked_nodes = list()
	for(var/obj/effect/cyberpunk_traffic_node/node as anything in traffic_nodes)
		if(QDELETED(node))
			continue
		if(!node.traffic_light)
			node.traffic_light = nearest_traffic_light(node, node.node_kind == "vehicle" ? 3 : 0)
		var/list/candidates = list()
		for(var/obj/effect/cyberpunk_traffic_node/other as anything in traffic_nodes)
			if(QDELETED(other) || node == other || node.node_kind != other.node_kind || node.z != other.z)
				continue
			if(get_dist(node, other) > (node.node_kind == "vehicle" ? 8 : 12))
				continue
			if(node.node_kind == "vehicle" && node.x != other.x && node.y != other.y)
				continue
			candidates += other
		for(var/i in 1 to min(3, length(candidates)))
			var/obj/effect/cyberpunk_traffic_node/best_node
			var/best_distance = INFINITY
			for(var/obj/effect/cyberpunk_traffic_node/candidate as anything in candidates)
				var/distance = get_dist(node, candidate)
				if(distance >= best_distance)
					continue
				best_node = candidate
				best_distance = distance
			if(!best_node)
				break
			node.link_to(best_node)
			candidates -= best_node

/datum/controller/subsystem/cyberpunk_city_ai/proc/nearest_traffic_light(atom/location, max_distance = 8)
	var/obj/machinery/cyberpunk_traffic_light/best_light
	var/best_distance = INFINITY
	for(var/obj/machinery/cyberpunk_traffic_light/light as anything in traffic_lights)
		if(QDELETED(light) || light.z != location.z)
			continue
		var/distance = get_dist(location, light)
		if(distance > max_distance || distance >= best_distance)
			continue
		best_light = light
		best_distance = distance
	return best_light

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_traffic_lights()
	for(var/obj/machinery/cyberpunk_traffic_light/light as anything in traffic_lights)
		if(QDELETED(light))
			traffic_lights -= light
			continue
		light.process_cyberpunk_traffic_light()

/datum/controller/subsystem/cyberpunk_city_ai/proc/traffic_turf_blocked(turf/target_turf, atom/ignore)
	if(!target_turf)
		return TRUE
	for(var/obj/effect/cyberpunk_traffic_vehicle/vehicle in target_turf)
		if(vehicle != ignore)
			return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/traffic_near_players(atom/location, list/active_players)
	if(!location || !length(active_players))
		return FALSE
	for(var/mob/living/player as anything in active_players)
		if(player.z == location.z && get_dist(player, location) <= traffic_interest_range)
			return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_traffic_vehicles(list/active_players)
	var/live_count = 0
	for(var/obj/effect/cyberpunk_traffic_vehicle/vehicle as anything in traffic_vehicles)
		if(!QDELETED(vehicle))
			live_count++
	if(live_count >= max_traffic_vehicles)
		return
	var/list/vehicle_nodes = list()
	for(var/obj/effect/cyberpunk_traffic_node/vehicle/node as anything in traffic_nodes)
		if(istype(node) && length(node.linked_nodes) && node.vehicle_can_enter() && traffic_near_players(node, active_players) && !traffic_turf_blocked(get_turf(node), null))
			vehicle_nodes += node
	if(length(vehicle_nodes))
		new /obj/effect/cyberpunk_traffic_vehicle(null, pick(vehicle_nodes))

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_traffic_vehicles(list/active_players)
	for(var/obj/effect/cyberpunk_traffic_vehicle/vehicle as anything in traffic_vehicles)
		if(QDELETED(vehicle))
			traffic_vehicles -= vehicle
			continue
		if(!traffic_near_players(vehicle, active_players))
			qdel(vehicle)
			continue
		vehicle.process_cyberpunk_traffic()

/datum/controller/subsystem/cyberpunk_city_ai/proc/count_city_npcs(typepath)
	var/count = 0
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/npc = candidate
		// Dead city NPCs keep holding their population slot until the body is actually cleaned up,
		// otherwise every kill triggers an instant replacement spawn on the next subsystem fire.
		if(istype(npc, typepath))
			count++
	return count

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_bystanders(list/active_players)
	var/current_count = count_city_npcs(/mob/living/carbon/human/cyberpunk_npc/bystander)
	if(current_count >= max_bystanders)
		return
	var/turf/spawn_turf = cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district, active_players, npc_spawn_min_distance, npc_spawn_max_distance)
	if(!spawn_turf)
		return
	new /mob/living/carbon/human/cyberpunk_npc/bystander(spawn_turf)

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_runners(list/active_players)
	var/current_count = count_city_npcs(/mob/living/carbon/human/cyberpunk_npc/runner)
	if(current_count >= max_runners)
		return
	var/turf/spawn_turf = cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district, active_players, npc_spawn_min_distance, npc_spawn_max_distance)
	if(spawn_turf)
		new /mob/living/carbon/human/cyberpunk_npc/runner(spawn_turf)

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_workers(list/active_players)
	var/current_count = count_city_npcs(/mob/living/carbon/human/cyberpunk_npc/worker)
	if(current_count >= max_workers)
		return
	var/turf/spawn_turf = cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district, active_players, npc_spawn_min_distance, npc_spawn_max_distance)
	if(spawn_turf)
		new /mob/living/carbon/human/cyberpunk_npc/worker(spawn_turf)

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_city_needs(list/active_players)
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/worker))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/worker/worker = candidate
		if(!can_roam(worker))
			continue
		var/atom/repair_target = find_nearby_city_repair_target(worker)
		if(repair_target)
			worker.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_REPAIR, worker, repair_target, null, null, 30 SECONDS, worker)

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_nearby_city_repair_target(mob/living/carbon/human/cyberpunk_npc/worker)
	for(var/atom/movable/candidate as anything in view(8, worker))
		if(!candidate.uses_integrity || QDELETED(candidate))
			continue
		if(candidate.get_integrity() >= candidate.max_integrity)
			continue
		var/area/current_area = get_area(candidate)
		if(!istype(current_area, /area/cyberpunk/city))
			continue
		return candidate
	return null

/obj/effect/landmark/cyberpunk_test_vacancy
	parent_type = /obj/effect/landmark/cyberpunk_city_point
	purpose = "role"

/datum/controller/subsystem/cyberpunk_city_ai/proc/city_role_spawn(role_key, atom/nearby)
	return get_turf(find_cyberpunk_city_point("role", nearby, role_key = role_key))

/obj/structure/sign/departments/security/cyberpunk_test_vacancies/examine(mob/user)
	. = ..()
	for(var/role_key in list("officer", "specialist:benn", "specialist:ryaznov", "specialist:starlight"))
		var/mob/living/carbon/human/cyberpunk_npc/cover = SScyberpunk_city_ai.find_vacancy_cover(role_key)
		var/location = cover ? get_area_name(cover) : "замещающего NPC нет"
		. += span_notice("[role_key]: [cover?.name || "—"] — [location]")

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_security(list/active_players)
	var/has_officer = has_player_in_role(active_players, "officer")
	var/mob/living/carbon/human/cyberpunk_npc/cover = find_vacancy_cover("officer")
	if(has_officer && cover && cover.stat != DEAD)
		retire_vacancy_cover(cover)
		cover = null
	var/current_count = count_city_npcs(/mob/living/carbon/human/cyberpunk_npc/security)
	var/target = max(0, max_security - (has_officer ? 1 : 0))
	if(current_count >= target)
		return
	var/turf/role_post = !has_officer && !cover ? city_role_spawn("officer", active_players[1]) : null
	var/turf/spawn_turf = role_post || cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/security)
	if(!spawn_turf)
		return
	var/mob/living/carbon/human/cyberpunk_npc/security/security_npc = new(spawn_turf)
	if(!has_officer && !cover)
		security_npc.cyberpunk_vacancy_role = "officer"
	if(role_post)
		security_npc.cyberpunk_stationary_npc = TRUE
		return
	var/turf/patrol_turf = cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district)
	if(patrol_turf)
		cyberpunk_order_city_ai(security_npc, CP_AI_TASK_PATROL, spawn_turf, patrol_turf, null)

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_corporate_specialists(list/active_players)
	for(var/corporation_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT))
		var/cover_key = "specialist:[corporation_id]"
		if(has_player_in_role(active_players, "specialist", corporation_id))
			var/mob/living/carbon/human/cyberpunk_npc/cover = find_vacancy_cover(cover_key)
			if(cover && cover.stat != DEAD)
				retire_vacancy_cover(cover)
			continue
		if(count_corporate_specialists(corporation_id) >= max_corporate_specialists_per_corp)
			continue
		if(!find_corporate_data_terminal(corporation_id))
			continue
		var/turf/spawn_turf = city_role_spawn(cover_key) || cyberpunk_random_turf_in_area_type(corporate_area_type(corporation_id), active_players, 0, INFINITY) || cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district, active_players, npc_spawn_min_distance, npc_spawn_max_distance)
		if(!spawn_turf)
			continue
		var/specialist_type = corporate_specialist_type(corporation_id)
		if(specialist_type)
			var/mob/living/carbon/human/cyberpunk_npc/cover = new specialist_type(spawn_turf)
			cover.cyberpunk_vacancy_role = cover_key

/datum/controller/subsystem/cyberpunk_city_ai/proc/has_player_in_role(list/active_players, role_class, corporation_id)
	for(var/mob/living/player in active_players)
		var/datum/job/job = player.mind?.assigned_role
		var/player_role = job?.get_cyberpunk_role_class()
		if(!corporation_id && player_role == role_class)
			return TRUE
		if(corporation_id && findtext(player_role, "specialist-", 1, 12) == 1 && job.get_cyberpunk_corporation_id() == corporation_id)
			return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_vacancy_cover(role_key)
	for(var/mob/living/carbon/human/cyberpunk_npc/npc in GLOB.mob_living_list)
		if(!QDELETED(npc) && !npc.client && npc.cyberpunk_vacancy_role == role_key)
			return npc
	return null

/datum/controller/subsystem/cyberpunk_city_ai/proc/retire_vacancy_cover(mob/living/carbon/human/cyberpunk_npc/npc)
	var/datum/ai_controller/controller = npc.ai_controller
	var/atom/movable/cargo = controller?.blackboard[BB_CP_CARGO]
	if(cargo?.loc == npc)
		cargo.forceMove(controller.cyberpunk_city_turf() || get_turf(npc))
	qdel(npc)

/datum/controller/subsystem/cyberpunk_city_ai/proc/count_corporate_specialists(corporation_id)
	var/count = 0
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/specialist = candidate
		if(QDELETED(specialist))
			continue
		// Dead specialists hold their slot until cleanup, same as count_city_npcs(), to avoid instant respawn on kill.
		if(specialist.cyberpunk_corporation_id == corporation_id)
			count++
	return count

/datum/controller/subsystem/cyberpunk_city_ai/proc/corporate_specialist_type(corporation_id)
	switch(corporation_id)
		if(CYBERPUNK_CORP_BENN)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/benn
		if(CYBERPUNK_CORP_RYAZNOV)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov
		if(CYBERPUNK_CORP_STARLIGHT)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/starlight
	return null

/datum/controller/subsystem/cyberpunk_city_ai/proc/corporate_area_type(corporation_id)
	switch(corporation_id)
		if(CYBERPUNK_CORP_BENN)
			return /area/cyberpunk/city/corporate/benn
		if(CYBERPUNK_CORP_RYAZNOV)
			return /area/cyberpunk/city/corporate/ryaznov
		if(CYBERPUNK_CORP_STARLIGHT)
			return /area/cyberpunk/city/corporate/starlight
	return /area/cyberpunk/city/corporate

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_corporate_data_terminal(corporation_id, atom/nearby = null)
	var/obj/machinery/computer/corporate_data_terminal/best_terminal
	var/best_distance = INFINITY
	for(var/obj/machinery/computer/corporate_data_terminal/terminal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/corporate_data_terminal))
		if(QDELETED(terminal) || terminal.corporation_id != corporation_id)
			continue
		if(!nearby)
			return terminal
		var/distance = get_dist(nearby, terminal)
		if(distance >= best_distance)
			continue
		best_terminal = terminal
		best_distance = distance
	return best_terminal

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_corporate_specialist_work(list/active_players)
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/specialist = candidate
		if(QDELETED(specialist) || !specialist.cyberpunk_corporation_id || !can_roam(specialist))
			continue
		var/obj/machinery/computer/corporate_data_terminal/terminal = find_corporate_data_terminal(specialist.cyberpunk_corporation_id, specialist)
		if(!terminal)
			continue
		specialist.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, terminal, null, null, 2 MINUTES, terminal)

/proc/cyberpunk_corporate_area_id(atom/location)
	var/area/current_area = get_area(location)
	if(!istype(current_area, /area/cyberpunk))
		return null
	var/area/cyberpunk/cyber_area = current_area
	if(!cyber_area.cyberpunk_corporate_protected || cyber_area.cyberpunk_corporate_public)
		return null
	return cyber_area.cyberpunk_corporation_id || cyber_area.cyberpunk_world_owner

/proc/cyberpunk_living_has_corporate_zone_access(mob/living/person, corporation_id)
	if(!istype(person) || !corporation_id)
		return FALSE
	if(istype(person, /mob/living/carbon/human/cyberpunk_npc/security))
		return TRUE
	for(var/access_level in list("basic", "agent", "specialist", "head"))
		if(person.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(corporation_id, access_level)))
			return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_corporate_trespass(list/active_players)
	for(var/mob/living/person as anything in GLOB.mob_living_list)
		if(QDELETED(person) || person.stat == DEAD || world.time < person.next_cyberpunk_corporate_trespass_report)
			continue
		var/corporation_id = cyberpunk_corporate_area_id(person)
		if(!corporation_id || cyberpunk_living_has_corporate_zone_access(person, corporation_id))
			continue
		var/turf/public_turf = find_corporate_public_turf(corporation_id, person)
		if(!public_turf)
			continue
		person.next_cyberpunk_corporate_trespass_report = world.time + 30 SECONDS
		var/mob/living/carbon/human/cyberpunk_npc/security/security = find_nearby_corporate_security(person)
		if(security)
			cyberpunk_order_city_ai(security, CP_AI_TASK_GUARD, person, public_turf, person)
		report_corporate_trespass_to_police(person, corporation_id)

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_corporate_public_turf(corporation_id, atom/origin)
	var/turf/best_turf
	var/best_distance = INFINITY
	for(var/area/current_area as anything in GLOB.areas)
		if(!istype(current_area, /area/cyberpunk))
			continue
		var/area/cyberpunk/cyber_area = current_area
		if(cyber_area.cyberpunk_corporate_protected && !cyber_area.cyberpunk_corporate_public)
			continue
		if(cyber_area.cyberpunk_corporation_id && cyber_area.cyberpunk_corporation_id != corporation_id)
			continue
		if(!istype(cyber_area, /area/cyberpunk/city/district) && !cyber_area.cyberpunk_corporate_public)
			continue
		for(var/turf/current_turf as anything in cyberpunk_area_turfs(cyber_area))
			if(!cyberpunk_turf_is_clear_for_city_spawn(current_turf))
				continue
			var/distance = origin ? get_dist(origin, current_turf) : 0
			if(distance >= best_distance)
				continue
			best_turf = current_turf
			best_distance = distance
	return best_turf

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_nearby_corporate_security(atom/origin)
	var/mob/living/carbon/human/cyberpunk_npc/security/best_security
	var/best_distance = INFINITY
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/security))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/security/security = candidate
		if(QDELETED(security) || security.stat == DEAD || !security.ai_controller || security.ai_controller.blackboard_key_exists(BB_CP_CITY_TASK))
			continue
		var/distance = get_dist(origin, security)
		if(distance >= best_distance)
			continue
		best_security = security
		best_distance = distance
	return best_security

/datum/controller/subsystem/cyberpunk_city_ai/proc/report_corporate_trespass_to_police(mob/living/person, corporation_id)
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		var/datum/ai_controller/controller = candidate.ai_controller
		if(!controller || controller.blackboard[BB_CP_AI_ROLE_PROFILE] != CP_AI_ROLE_POLICE)
			continue
		controller.cyberpunk_report_threat(person, 2, "[corporation_id] corporate trespass")

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_roaming(list/active_players)
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/npc = candidate
		if(!can_roam(npc))
			continue
		if(assign_traffic_roam(npc))
			continue
		var/turf/roam_turf = cyberpunk_random_city_roam_turf(npc)
		if(!roam_turf)
			continue
		npc.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, roam_turf, null, null, rand(1 SECONDS, 3 SECONDS))

/datum/controller/subsystem/cyberpunk_city_ai/proc/assign_traffic_roam(mob/living/carbon/human/cyberpunk_npc/npc)
	if(!traffic_network_ready || istype(npc, /mob/living/carbon/human/cyberpunk_npc/security))
		return FALSE
	var/obj/effect/cyberpunk_traffic_node/current_node = nearest_traffic_node(npc, "pedestrian", 14)
	if(!current_node || !length(current_node.linked_nodes))
		return FALSE
	var/list/candidates = list()
	for(var/obj/effect/cyberpunk_traffic_node/candidate as anything in current_node.linked_nodes)
		if(istype(candidate) && candidate.node_kind == "pedestrian")
			candidates += candidate
	if(!length(candidates))
		return FALSE
	var/obj/effect/cyberpunk_traffic_node/target_node = pick(candidates)
	npc.ai_controller.cyberpunk_assign_city_task("traffic_roam", current_node, target_node, null, null, rand(1 SECONDS, 3 SECONDS))
	return TRUE

/datum/controller/subsystem/cyberpunk_city_ai/proc/nearest_traffic_node(atom/location, node_kind, max_distance = 12)
	var/obj/effect/cyberpunk_traffic_node/best_node
	var/best_distance = INFINITY
	for(var/obj/effect/cyberpunk_traffic_node/node as anything in traffic_nodes)
		if(QDELETED(node) || node.node_kind != node_kind || node.z != location.z)
			continue
		var/distance = get_dist(location, node)
		if(distance > max_distance || distance >= best_distance)
			continue
		best_node = node
		best_distance = distance
	return best_node

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_ambient_speech(list/active_players)
	for(var/listener_key in ambient_speech_cooldowns)
		if(world.time >= ambient_speech_cooldowns[listener_key])
			ambient_speech_cooldowns -= listener_key

	var/available_listeners = 0
	for(var/mob/living/player as anything in active_players)
		if(player.ckey && !ambient_speech_cooldowns[player.ckey])
			available_listeners++
	if(!available_listeners)
		return

	var/list/ready_npcs = list()
	for(var/mob/living/carbon/human/cyberpunk_npc/npc in GLOB.mob_living_list)
		if(world.time >= npc.cyberpunk_next_ambient_speech)
			ready_npcs += npc
	sortTim(ready_npcs, GLOBAL_PROC_REF(cmp_cyberpunk_ambient_speech_ready))
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in ready_npcs)
		available_listeners -= npc.cyberpunk_try_ambient_speech(active_players, ambient_speech_cooldowns)
		if(available_listeners <= 0)
			return

/proc/cmp_cyberpunk_ambient_speech_ready(mob/living/carbon/human/cyberpunk_npc/left, mob/living/carbon/human/cyberpunk_npc/right)
	return left.cyberpunk_next_ambient_speech - right.cyberpunk_next_ambient_speech

/datum/controller/subsystem/cyberpunk_city_ai/proc/can_roam(mob/living/carbon/human/cyberpunk_npc/npc)
	if(!npc || QDELETED(npc) || npc.cyberpunk_stationary_npc || npc.client || npc.stat != CONSCIOUS)
		return FALSE
	if(istype(npc, /mob/living/carbon/human/cyberpunk_npc/vendor))
		return FALSE
	if(!(npc.mobility_flags & MOBILITY_MOVE) || npc.pulledby || npc.buckled)
		return FALSE
	var/datum/ai_controller/controller = npc.ai_controller
	if(!controller || controller.blackboard_key_exists(BB_CP_CITY_TASK) || controller.blackboard_key_exists(BB_CP_THREAT_TARGET))
		return FALSE
	if(controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return FALSE
	return TRUE

/obj/effect/landmark/cyberpunk_city_point
	name = "city activity"
	icon_state = "generic_event"
	invisibility = INVISIBILITY_ABSTRACT
	var/purpose = "rest"
	var/role_key
	var/district
	var/opens_at = 0
	var/closes_at = 1440
	var/capacity = 1
	var/list/occupants = list()
	var/datum/weakref/resident_ref

/obj/effect/landmark/cyberpunk_city_point/Initialize(mapload)
	. = ..()
	var/area/area = get_area(src)
	district = area?.cyberpunk_district_id
	var/list/points = SScyberpunk_city_ai.city_points[purpose]
	if(!points)
		points = list()
		SScyberpunk_city_ai.city_points[purpose] = points
	points += src

/obj/effect/landmark/cyberpunk_city_point/Destroy()
	var/list/points = SScyberpunk_city_ai?.city_points[purpose]
	points?.Remove(src)
	occupants = null
	return ..()

/obj/effect/landmark/cyberpunk_city_point/work
	purpose = "work"
	opens_at = 360
	closes_at = 1320

/obj/effect/landmark/cyberpunk_city_point/work/LateInitialize()
	var/mob/living/carbon/human/cyberpunk_npc/worker/resident = new(get_turf(src))
	resident.cyberpunk_work_point = src
	resident.cyberpunk_register_city_schedule()

/obj/effect/landmark/cyberpunk_city_point/work/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/effect/landmark/cyberpunk_city_point/rest
	opens_at = 360
	closes_at = 1320
	capacity = 2

/obj/effect/landmark/cyberpunk_city_point/event_cache
	purpose = "cache"

/obj/effect/landmark/cyberpunk_city_point/incident
	purpose = "incident"

/obj/effect/landmark/cyberpunk_city_point/incident/Initialize(mapload)
	. = ..()
	if(mapload)
		return INITIALIZE_HINT_LATELOAD

/obj/effect/landmark/cyberpunk_city_point/incident/LateInitialize()
	var/turf/location = get_turf(src)
	if(location && !location.density)
		new /obj/machinery/cyberpunk_district_relay(location)

/obj/machinery/cyberpunk_district_relay
	name = "районное реле питания"
	desc = "Реле питает торговые точки района. Повреждённый корпус можно заварить."
	icon = 'icons/obj/machines/wallmounts.dmi'
	icon_state = "apc0"
	anchored = TRUE
	density = FALSE
	use_power = NO_POWER_USE
	uses_integrity = TRUE
	max_integrity = 120
	integrity_failure = 0.2
	var/event_fault = FALSE

/obj/machinery/cyberpunk_district_relay/Initialize(mapload)
	. = ..()
	SScyberpunk_city_ai.city_grid_relays += src

/obj/machinery/cyberpunk_district_relay/Destroy()
	SScyberpunk_city_ai.city_grid_relays -= src
	return ..()

/obj/machinery/cyberpunk_district_relay/welder_act(mob/living/user, obj/item/tool)
	if(get_integrity() >= max_integrity)
		return ..()
	if(tool.use_tool(src, user, 3 SECONDS, amount = 1, volume = 50))
		repair_damage(max_integrity)
		update_appearance()
	return ITEM_INTERACT_SUCCESS

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyberpunk_relay_district(atom/location)
	var/area/station_area = get_area(location)
	return station_area?.cyberpunk_district_id || station_area?.type

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyberpunk_district_outage(atom/location)
	var/district = cyberpunk_relay_district(location)
	if(!district)
		return FALSE
	for(var/obj/machinery/cyberpunk_district_relay/relay in city_grid_relays)
		if(relay.event_fault && relay.get_integrity() < relay.max_integrity && cyberpunk_relay_district(relay) == district)
			return TRUE
	return FALSE

/obj/item/cyberpunk_cache_token
	name = "пропуск к тайнику"
	desc = "На пропуске указан район тайника."
	icon = 'icons/obj/card.dmi'
	icon_state = "id"
	var/datum/weakref/cache_ref

/obj/structure/closet/crate/cyberpunk_story_cache
	name = "корпоративный тайник"
	desc = "Ящик с электронным замком. Поищите пропуск в этом районе."
	locked = TRUE
	var/claimed = FALSE

/obj/structure/closet/crate/cyberpunk_story_cache/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/cyberpunk_cache_token/token = tool
	if(!istype(token) || token.cache_ref?.resolve() != src || claimed)
		return ..()
	locked = FALSE
	claimed = TRUE
	update_appearance()
	balloon_alert(user, "тайник открыт")
	return ITEM_INTERACT_SUCCESS

/obj/effect/landmark/cyberpunk_city_point/police
	purpose = "role"
	role_key = "officer"

/obj/effect/landmark/cyberpunk_city_point/proc/has_city_capacity(mob/living/carbon/human/cyberpunk_npc/npc)
	for(var/datum/weakref/occupant as anything in occupants.Copy())
		var/mob/living/carbon/human/cyberpunk_npc/body = occupant.resolve()
		if(!body || body.stat == DEAD || body.cyberpunk_activity_point != src)
			occupants -= occupant
	return length(occupants) < capacity || (WEAKREF(npc) in occupants)

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_cyberpunk_city_point(purpose, atom/nearby, mob/living/carbon/human/cyberpunk_npc/npc, role_key)
	var/turf/origin = get_turf(nearby)
	var/area/origin_area = get_area(origin)
	var/obj/effect/landmark/cyberpunk_city_point/best_point
	var/best_score = INFINITY
	var/minute = SScyberpunk_round?.cyberpunk_round_ingame_minutes || 0
	for(var/obj/effect/landmark/cyberpunk_city_point/point as anything in city_points[purpose])
		if(QDELETED(point) || (role_key && point.role_key != role_key) || (point.role_key && point.role_key != role_key))
			continue
		if(minute < point.opens_at || minute >= point.closes_at)
			continue
		if(npc && !point.has_city_capacity(npc))
			continue
		if(purpose == "home" && point.resident_ref?.resolve() && point.resident_ref.resolve() != npc)
			continue
		var/turf/arrival = get_turf(point)
		if(!arrival || arrival.density)
			continue
		var/score = origin ? max(abs(origin.x - arrival.x), abs(origin.y - arrival.y)) + 28 * abs(origin.z - arrival.z) : 0
		if(origin_area && origin_area.cyberpunk_district_id != point.district)
			score += 8
		if(score < best_score)
			best_point = point
			best_score = score
	return best_point

/datum/controller/subsystem/cyberpunk_city_ai/proc/city_vendors_should_open()
	var/minute = SScyberpunk_round?.cyberpunk_round_ingame_minutes || 0
	return city_vendors_enabled && minute >= 360 && minute < 1320 && !(minute >= 780 && minute < 840)

/datum/controller/subsystem/cyberpunk_city_ai/proc/close_city_vendors()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/vendor))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = candidate
		if(!QDELETED(vendor))
			vendor.cyberpunk_set_vendor_open(FALSE)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_register_city_schedule()
	SScyberpunk_city_ai.city_scheduled_npcs |= src
	RegisterSignal(src, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(cyberpunk_delay_safe_recovery))

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_delay_safe_recovery(datum/source, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		cyberpunk_next_safe_recovery = world.time + 30 SECONDS

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_cyberpunk_schedules()
	var/minute = SScyberpunk_round?.cyberpunk_round_ingame_minutes || 0
	var/current_day = SScyberpunk_round?.cyberpunk_round_day || 1
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in city_scheduled_npcs.Copy())
		if(QDELETED(npc) || npc.stat == DEAD)
			city_scheduled_npcs -= npc
			continue
		var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = npc
		var/datum/ai_controller/controller = npc.ai_controller
		if(!controller || !npc.cyberpunk_uses_city_schedule())
			continue
		if(istype(vendor))
			vendor.cyberpunk_vendor_restock(current_day)
			vendor.cyberpunk_set_vendor_open(FALSE)
			if(city_vendors_should_open() && !cyberpunk_district_outage(vendor.cyberpunk_work_point) && vendor.loc != vendor.cyberpunk_vendor_stall_turf)
				if(!vendor.cyb_absent_since)
					vendor.cyb_absent_since = world.time
				if(world.time - vendor.cyb_absent_since >= 2 MINUTES && vendor.cyb_last_reported_absence_day != current_day)
					vendor.cyb_last_reported_absence_day = current_day
					vendor.cyb_report_vendor_incident("пропуск смены")
			else
				vendor.cyb_absent_since = 0
		if(QDELETED(npc.cyberpunk_home_point))
			npc.cyberpunk_home_point = find_cyberpunk_city_point("home", npc.cyberpunk_work_point || npc, npc)
			if(npc.cyberpunk_home_point)
				npc.cyberpunk_home_point.resident_ref = WEAKREF(npc)
				npc.cyberpunk_vendor_home_turf = get_turf(npc.cyberpunk_home_point)
		var/break_start = istype(vendor) ? 780 : 720
		var/desired_activity = (minute < 360 || minute >= 1320) ? "home" : ((minute >= break_start && minute < break_start + 60) ? "rest" : "work")
		if(istype(vendor) && vendor.cyb_continue_scheduled_sleep(desired_activity))
			vendor.cyberpunk_perform_city_activity("home", current_day)
			continue
		if(npc.stat != CONSCIOUS || npc.pulledby || npc.buckled || HAS_TRAIT(npc, TRAIT_RESTRAINED) || (!isturf(npc.loc) && controller.blackboard[BB_CP_PHANTOM_STATE] == CP_AI_PHANTOM_INACTIVE) || controller.blackboard_key_exists(BB_CP_THREAT_TARGET))
			if(controller.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_CITY_SCHEDULE)
				controller.cyberpunk_clear_city_task()
			npc.cyberpunk_schedule_route_target = null
			npc.cyberpunk_schedule_interrupted = npc.cyberpunk_schedule_activity
			npc.cyberpunk_activity_point = null
			npc.cyberpunk_next_activity = world.time + 5 SECONDS
			continue
		if(desired_activity == "work" && cyberpunk_district_outage(npc.cyberpunk_work_point))
			desired_activity = "rest"
		var/obj/effect/landmark/cyberpunk_city_point/point
		switch(desired_activity)
			if("home")
				point = npc.cyberpunk_home_point
			if("work")
				point = npc.cyberpunk_work_point
			if("rest")
				point = npc.cyberpunk_schedule_activity == "rest" ? npc.cyberpunk_activity_point : null
				if(QDELETED(point))
					point = find_cyberpunk_city_point("rest", npc, npc)
		if(QDELETED(point) || !point.has_city_capacity(npc))
			if(controller.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_CITY_SCHEDULE)
				controller.cyberpunk_clear_city_task()
			npc.cyberpunk_schedule_route_target = null
			npc.cyberpunk_activity_point = null
			var/diagnostic = "[npc.type]: [desired_activity]"
			if(!(diagnostic in city_missing_points))
				city_missing_points += diagnostic
				log_game("City NPC has no available activity point for [diagnostic].")
			npc.cyberpunk_next_activity = world.time + 5 SECONDS
			continue
		npc.cyberpunk_schedule_activity = desired_activity
		npc.cyberpunk_activity_point = point
		point.occupants |= WEAKREF(npc)
		var/turf/arrival = get_turf(point)
		if(controller.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_CITY_SCHEDULE && arrival != npc.cyberpunk_schedule_route_target)
			controller.cyberpunk_clear_city_task()
			npc.cyberpunk_schedule_route_target = null
		if(isturf(npc.loc) && npc.loc == arrival)
			npc.setDir(point.dir)
			if(istype(vendor) && desired_activity == "work")
				vendor.cyberpunk_set_vendor_open(city_vendors_should_open())
				if(vendor.cyberpunk_vendor_is_open() && world.time >= vendor.cyberpunk_next_supply_check)
					vendor.cyberpunk_next_supply_check = world.time + 1 MINUTES
					vendor.cyb_order_stall_restock()
			npc.cyberpunk_schedule_interrupted = null
			npc.cyberpunk_perform_city_activity(desired_activity, current_day)
			continue
		if(world.time < npc.cyberpunk_next_activity || controller.blackboard_key_exists(BB_CP_CITY_TASK))
			continue
		npc.cyberpunk_next_activity = world.time + 10 SECONDS
		npc.cyberpunk_schedule_route_target = arrival
		controller.cyberpunk_assign_city_task(CP_AI_TASK_CITY_SCHEDULE, null, arrival, null, null, 1 MINUTES, null)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_perform_city_activity(activity, day)
	if(ai_controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return
	if(activity == "home")
		var/injury = get_brute_loss() + get_fire_loss()
		if(injury > 0 && injury < 35 && health > 70 && !length(all_wounds) && world.time >= cyberpunk_next_safe_recovery)
			cyberpunk_next_safe_recovery = world.time + 30 SECONDS
			heal_overall_damage(1, 1)
		return
	if(world.time < cyberpunk_next_schedule_emote || !ai_controller.cyberpunk_is_observable())
		return
	cyberpunk_next_schedule_emote = world.time + 1 MINUTES
	if(activity == "work")
		var/atom/work_surface = locate(/obj/machinery) in orange(1, src)
		if(!work_surface)
			work_surface = locate(/obj/structure/table) in orange(1, src)
		if(work_surface)
			face_atom(work_surface)
			visible_message(span_notice("[src] проверяет [work_surface]."))
	else if(cyberpunk_last_lunch_day != day && cyberpunk_buy_city_lunch())
		cyberpunk_last_lunch_day = day

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_holds_scheduled_position()
	if(!isturf(loc) || !cyberpunk_uses_city_schedule() || cyberpunk_has_active_threat())
		return FALSE
	if(cyberpunk_schedule_activity == "work")
		return loc == cyberpunk_vendor_stall_turf
	return cyberpunk_schedule_activity == "home" && loc == get_turf(cyberpunk_home_point)

/mob/living/carbon/human/cyberpunk_npc/vendor/cyberpunk_perform_city_activity(activity, day)
	. = ..()
	if(activity != "home" || stat != CONSCIOUS || on_fire || buckled || ai_controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return
	var/obj/structure/bed/bed = locate(/obj/structure/bed) in loc
	if(!bed || length(bed.buckled_mobs) || !bed.buckle_mob(src))
		return
	if(!Sleeping(10 SECONDS))
		bed.unbuckle_mob(src, force = TRUE)
		return
	cyb_scheduled_bed = WEAKREF(bed)

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_continue_scheduled_sleep(activity)
	if(!cyb_scheduled_bed)
		return FALSE
	var/obj/structure/bed/bed = cyb_scheduled_bed.resolve()
	if(bed && buckled == bed && activity == "home" && loc == get_turf(cyberpunk_home_point) && !on_fire && !pulledby && !HAS_TRAIT(src, TRAIT_RESTRAINED) && !cyberpunk_has_active_threat() && (stat == CONSCIOUS || IsSleeping()))
		if(AmountSleeping() < 5 SECONDS)
			Sleeping(10 SECONDS)
		return TRUE
	cyb_scheduled_bed = null
	if(bed && buckled == bed)
		bed.unbuckle_mob(src, force = TRUE)
	return FALSE

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_buy_city_lunch()
	var/turf/location = get_turf(src)
	if(!location)
		return FALSE
	var/datum/bank_account/budget = get_bank_account()
	if(!budget)
		if(!cyberpunk_city_meal_account)
			cyberpunk_city_meal_account = new("[real_name] meal allowance", null, 1, FALSE)
			cyberpunk_city_meal_account.adjust_money(100, "City meal allowance")
		budget = cyberpunk_city_meal_account
	var/bought_lunch = FALSE
	for(var/category in list("food", "water"))
		for(var/mob/living/carbon/human/cyberpunk_npc/vendor/seller in SScyberpunk_city_ai.city_scheduled_npcs)
			if(seller == src || !Adjacent(seller) || !seller.cyberpunk_vendor_is_open())
				continue
			var/datum/cyberpunk_business/business = seller.cyb_get_stall_business()
			var/obj/item/purchased
			for(var/datum/cyberpunk_npc_shop_item/entry in seller.cyberpunk_npc_profile?.shop_items)
				if(entry.category != category)
					continue
				purchased = entry.buy_from_business(business, budget, location)
				if(purchased)
					break
			if(!purchased)
				continue
			bought_lunch = TRUE
			visible_message(span_notice("[src] покупает [purchased] у [seller]."))
			if(put_in_hands(purchased))
				var/obj/item/food/meal = purchased
				var/obj/item/reagent_containers/cup/soda_cans/drink = purchased
				if(istype(meal))
					meal.attack(src, src)
				else if(istype(drink))
					drink.open_soda(src)
					INVOKE_ASYNC(drink, TYPE_PROC_REF(/obj/item/reagent_containers/cup, try_drink), src, src)
			break
	return bought_lunch

/datum/cyberpunk_business/city_stall
	var/datum/weakref/counter_ref

/datum/cyberpunk_business/city_stall/get_business_area()
	return get_area(counter_ref?.resolve())

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_get_stall_business()
	if(!cyberpunk_work_point || !cyberpunk_npc_profile)
		return null
	var/area/premises = get_area(cyberpunk_work_point)
	if(!premises)
		return null
	for(var/business_id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/existing = SScyberpunk_property.get_cyberpunk_business(business_id)
		if(existing?.terminal && existing.get_business_area() == premises)
			return existing
	if(cyb_stall_business)
		return cyb_stall_business
	var/datum/cyberpunk_business/city_stall/business = new
	var/datum/bank_account/account = new("[name] stall", null, 1, TRUE)
	account.adjust_money(600, "City stall opening balance")
	business.id = SScyberpunk_property.next_cyberpunk_business_id++
	business.name = "[name] stall"
	business.account_id = account.account_id
	business.owner_name = real_name
	business.registered_to = "city"
	business.counter_ref = WEAKREF(cyberpunk_work_point)
	business.warehouse_surplus_percent = 100
	for(var/datum/cyberpunk_npc_shop_item/entry in cyberpunk_npc_profile.shop_items)
		var/obj/item/product = entry.item_path
		var/item_label = initial(product.name)
		if(entry.stock > 0 && !business.get_stock_amount(item_label))
			business.set_stock_item_type(item_label, product)
			business.add_stock(item_label, entry.stock)
	SScyberpunk_property.cyberpunk_businesses["[business.id]"] = business
	cyb_stall_business = business
	return business

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_order_stall_restock()
	var/datum/cyberpunk_business/business = cyb_get_stall_business()
	if(!business?.warehouse_auto_restock || !business.warehouse_enabled || !business.warehouse_valid)
		return
	for(var/datum/cyberpunk_npc_shop_item/entry in cyberpunk_npc_profile.shop_items)
		if(entry.stock < 2)
			continue
		var/obj/item/product = entry.item_path
		var/item_label = initial(product.name)
		var/missing = entry.stock - business.get_stock_amount(item_label)
		if(missing < 2)
			continue
		for(var/datum/cyberpunk_business_delivery/delivery in business.deliveries)
			if(delivery.required_type == product && delivery.status == "enroute")
				missing -= delivery.amount
		if(missing > 0)
			SScyberpunk_property.create_cyberpunk_business_delivery(business, item_label, missing, "auto", required_type = product)

/datum/cyberpunk_vendor_case
	var/id
	var/datum/weakref/vendor_ref
	var/datum/weakref/suspect_ref
	var/datum/weakref/officer_ref
	var/turf/last_seen
	var/turf/officer_destination
	var/suspect_description
	var/list/incidents = list()
	var/list/evidence = list()
	var/started_at
	var/turf/scene
	var/expires_at
	var/next_dispatch
	var/status = "searching"
	var/demanded_compliance = FALSE
	var/escorting_vendor = FALSE

/datum/cyberpunk_vendor_case/proc/offer_cyberpunk_surrender(mob/living/carbon/suspect, mob/living/carbon/human/cyberpunk_npc/security/officer)
	if(!istype(suspect) || !suspect.client || suspect.handcuffed)
		return
	var/response = tgui_alert(suspect, "Патруль предлагает сдаться. Выйдите из боевого режима и оставайтесь на месте, пока на вас надевают наручники.", "Городская полиция", list("Сдаться", "Отказаться"), 8 SECONDS)
	if(response != "Сдаться" || status != "searching" || QDELETED(suspect) || QDELETED(officer) || suspect.combat_mode || !officer.Adjacent(suspect) || officer.stat != CONSCIOUS || officer.client)
		return
	var/obj/item/restraints/handcuffs/cuffs = locate() in officer
	if(cuffs && officer.put_in_hands(cuffs))
		cuffs.attempt_to_cuff(suspect, officer)

/mob/living/carbon/human/cyberpunk_npc/vendor
	/// The bed used by this NPC's schedule. Other buckling or sleep remains outside the schedule.
	var/datum/weakref/cyb_scheduled_bed
	var/datum/cyberpunk_vendor_case/cyberpunk_vendor_case
	var/list/cyberpunk_transport_containers
	var/cyb_absent_since = 0
	var/cyb_last_reported_absence_day = 0
	var/datum/cyberpunk_business/cyb_stall_business

/mob/living/carbon/human/cyberpunk_npc/vendor/Destroy()
	for(var/atom/movable/container as anything in cyberpunk_transport_containers)
		UnregisterSignal(container, COMSIG_MOVABLE_MOVED)
	cyberpunk_transport_containers = null
	return ..()

/mob/living/carbon/human/cyberpunk_npc/vendor/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!ai_controller || ai_controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return
	if(old_loc != loc)
		cyb_update_vendor_containment()
	var/mob/living/transporter = pulledby
	if(!isturf(loc) || (transporter && (transporter.grab_state >= GRAB_AGGRESSIVE || HAS_TRAIT(src, TRAIT_RESTRAINED))))
		var/turf/entry_scene = isturf(old_loc) && !isturf(loc) ? old_loc : null
		cyb_report_vendor_incident("насильственное перемещение", transporter, entry_scene)

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_update_vendor_containment()
	for(var/atom/movable/old_container as anything in cyberpunk_transport_containers)
		UnregisterSignal(old_container, COMSIG_MOVABLE_MOVED)
	cyberpunk_transport_containers = null
	var/atom/movable/container = loc
	while(ismovable(container))
		LAZYADD(cyberpunk_transport_containers, container)
		RegisterSignal(container, COMSIG_MOVABLE_MOVED, PROC_REF(cyb_on_vendor_container_moved))
		container = container.loc

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_on_vendor_container_moved(atom/movable/source, atom/old_loc)
	SIGNAL_HANDLER
	// A turf-to-turf move does not alter the list of nested containers.
	if(!isturf(old_loc) || !isturf(source.loc))
		cyb_update_vendor_containment()
	var/mob/living/transporter = source.pulledby
	if(isliving(source.loc))
		transporter = source.loc
	if(cyberpunk_vendor_case?.suspect_ref?.resolve() == transporter && transporter)
		cyb_report_vendor_incident("насильственное перемещение", transporter)

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_report_vendor_incident(kind, mob/living/suspect, turf/entry_scene)
	if(!cyberpunk_uses_city_schedule() || suspect == src)
		return
	if(suspect && kind == "насильственное перемещение" && (suspect.has_cyberpunk_crypto_access("city:police") || ((suspect.mind?.assigned_role?.departments_bitflags & DEPARTMENT_BITFLAG_MEDICAL) && stat != CONSCIOUS)))
		return
	if(suspect?.has_cyberpunk_crypto_access("city:police") && kind == "successfully handcuffed")
		return
	var/turf/location = entry_scene || get_turf(src)
	if(!location)
		return
	if(kind != "пропуск смены")
		cyberpunk_next_safe_recovery = world.time + 30 SECONDS
	var/visible_suspect = suspect && ((isturf(loc) && stat == CONSCIOUS && can_see(src, suspect, 7)) || SScameras?.is_visible_by_cameras(suspect))
	var/witnessed = (isturf(loc) && stat == CONSCIOUS) || SScameras?.is_visible_by_cameras(location)
	if(!witnessed || (suspect && !visible_suspect))
		for(var/mob/living/witness in SSmobs.clients_by_zlevel[location.z])
			if(witness == suspect || witness.stat != CONSCIOUS || witness.is_blind() || !can_see(witness, location, 7))
				continue
			witnessed = TRUE
			if(suspect && can_see(witness, suspect, 7))
				visible_suspect = TRUE
				break
	if(kind == "пропуск смены")
		location = cyberpunk_vendor_stall_turf
	else if(!witnessed)
		return
	if(!location)
		return
	var/datum/cyberpunk_vendor_case/incident = cyberpunk_vendor_case
	if(!incident || incident.status != "searching")
		incident = new
		SScyberpunk_city_ai.city_case_sequence++
		incident.id = "BC-[SScyberpunk_city_ai.city_case_sequence]"
		incident.vendor_ref = WEAKREF(src)
		incident.last_seen = location
		incident.scene = location
		incident.started_at = world.time
		incident.expires_at = world.time + 4 MINUTES
		incident.next_dispatch = world.time
		cyberpunk_vendor_case = incident
		SScyberpunk_city_ai.city_vendor_cases += incident
		var/area/scene_area = get_area(location)
		for(var/mob/living/officer in GLOB.player_list)
			if(officer.has_cyberpunk_crypto_access("city:police"))
				officer.cyberpunk_show_police_dispatch("[incident.id] · [kind] · [scene_area?.name] ([location.x], [location.y], [location.z])")
		log_game("City case [incident.id]: [kind] at [AREACOORD(location)].")
	else if(kind != "пропуск смены")
		if(kind in incident.incidents && incident.last_seen == location)
			return
		incident.last_seen = location
	incident.incidents |= kind
	if(visible_suspect)
		incident.suspect_ref = WEAKREF(suspect)
		incident.suspect_description = suspect.name

/datum/controller/subsystem/cyberpunk_city_ai/proc/match_cyberpunk_casing_to_case(obj/item/ammo_casing/casing)
	var/turf/shot = casing.cyberpunk_shot_turf
	if(!shot)
		return null
	var/datum/cyberpunk_vendor_case/matching
	for(var/datum/cyberpunk_vendor_case/incident in city_vendor_cases)
		if(incident.scene.z != shot.z || get_dist(incident.scene, shot) > 7 || abs(incident.started_at - casing.cyberpunk_shot_time) > 30 SECONDS)
			continue
		if(matching)
			return null
		matching = incident
	return matching

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_cyberpunk_vendor_cases()
	for(var/datum/cyberpunk_vendor_case/incident in city_vendor_cases)
		var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = incident.vendor_ref?.resolve()
		var/mob/living/carbon/human/cyberpunk_npc/security/officer = incident.officer_ref?.resolve()
		var/mob/living/suspect = incident.suspect_ref?.resolve()
		var/datum/ai_controller/controller = officer?.ai_controller
		if(incident.status == "custody")
			if(suspect && cyberpunk_is_police_custody_area(suspect))
				incident.status = "delivered"
			else if(world.time >= incident.expires_at)
				incident.status = "lost contact"
			continue
		if(incident.status != "searching")
			continue
		if(world.time >= incident.expires_at)
			incident.status = "lost contact"
			if(controller?.blackboard[BB_CP_ROUTE_TARGET] == incident.officer_destination)
				controller.cyberpunk_clear_city_task()
			continue
		if(!controller || officer.stat != CONSCIOUS || officer.client)
			var/best_distance = INFINITY
			for(var/mob/living/carbon/human/cyberpunk_npc/security/candidate in GLOB.mob_living_list)
				if(candidate.stat != CONSCIOUS || candidate.client || !candidate.ai_controller || candidate.ai_controller.blackboard_key_exists(BB_CP_CITY_TASK) || !candidate.z)
					continue
				var/distance = max(abs(candidate.x - incident.last_seen.x), abs(candidate.y - incident.last_seen.y)) + 30 * abs(candidate.z - incident.last_seen.z)
				if(distance < best_distance)
					officer = candidate
					best_distance = distance
			controller = officer?.ai_controller
			if(!controller || officer.stat != CONSCIOUS || officer.client)
				continue
			incident.officer_ref = WEAKREF(officer)
		if(vendor && officer.Adjacent(vendor) && can_see(officer, vendor, 1) && isturf(vendor.loc) && vendor.handcuffed && !vendor.pulledby)
			vendor.uncuff()
			incident.escorting_vendor = !vendor.handcuffed
		// Keep the locator on witnessed turf. Never path to the suspect's live mob reference.
		var/suspect_in_sight = suspect && suspect.z == officer.z && can_see(officer, suspect, 7)
		if(suspect_in_sight)
			incident.last_seen = get_turf(suspect)
		if(suspect_in_sight && officer.Adjacent(suspect))
			if(!incident.demanded_compliance)
				incident.demanded_compliance = TRUE
				officer.say("Полиция. Остановитесь и сложите оружие.")
				INVOKE_ASYNC(incident, TYPE_PROC_REF(/datum/cyberpunk_vendor_case, offer_cyberpunk_surrender), suspect, officer)
			var/mob/living/carbon/cuffed_suspect = suspect
			if(istype(cuffed_suspect) && cuffed_suspect.handcuffed)
				var/turf/custody = cyberpunk_find_security_delivery_turf()
				if(custody && cyberpunk_order_city_ai(officer, CP_AI_TASK_GUARD, custody, custody, suspect))
					var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(suspect)
					if(record)
						record.wanted_status = WANTED_ARREST
						update_matching_security_huds(record.name)
					incident.status = "custody"
					incident.expires_at = world.time + 2 MINUTES
					continue
			if(suspect.combat_mode)
				controller.cyberpunk_report_threat(suspect, 2, "witnessed vendor assault")
		if(vendor && incident.escorting_vendor && !suspect_in_sight)
			var/turf/escort_point = get_turf(vendor.cyberpunk_activity_point)
			if(escort_point && vendor.loc == escort_point && get_dist(officer, vendor) <= 1 && can_see(officer, vendor, 3))
				incident.status = "vendor returned"
				continue
			if(escort_point && !controller.blackboard_key_exists(BB_CP_CITY_TASK) && can_see(officer, vendor, 7))
				controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, escort_point, null, null, 1 MINUTES, escort_point)
				continue
		if(vendor?.cyberpunk_vendor_is_open() && get_dist(officer, vendor) <= 3 && can_see(officer, vendor, 4) && !suspect)
			incident.status = "vendor returned"
			continue
		if(world.time < incident.next_dispatch || controller.blackboard_key_exists(BB_CP_CITY_TASK))
			continue
		incident.next_dispatch = world.time + 20 SECONDS
		if(officer.z == incident.last_seen.z && get_dist(officer, incident.last_seen) <= 1)
			continue
		incident.officer_destination = incident.last_seen
		controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, incident.last_seen, null, null, 1 MINUTES, incident.last_seen)

/proc/cyberpunk_order_city_ai(mob/living/npc, task_type, atom/source, atom/target, atom/cargo)
	var/datum/ai_controller/controller = npc?.ai_controller
	if(!controller)
		return FALSE
	if(task_type == CP_AI_TASK_REPAIR)
		if(!target?.uses_integrity)
			return FALSE
		controller.cyberpunk_assign_city_task(CP_AI_TASK_REPAIR, null, target, null, null, 2 MINUTES, source)
		return TRUE
	if(task_type == CP_AI_TASK_FLEE)
		controller.cyberpunk_report_threat(target || source, 3, "manual order")
		return TRUE
	if(task_type == CP_AI_TASK_GUARD)
		var/turf/security_turf = target ? get_turf(target) : cyberpunk_find_security_delivery_turf()
		var/mob/living/escort_target = cargo
		if(!security_turf || !istype(escort_target))
			return FALSE
		controller.cyberpunk_assign_city_task(CP_AI_TASK_GUARD, escort_target, security_turf, escort_target, null, 2 MINUTES, source || security_turf)
		return TRUE
	if(task_type == CP_AI_TASK_DELIVERY)
		controller.cyberpunk_assign_city_task(CP_AI_TASK_DELIVERY, source || cargo, target, cargo, null, 2 MINUTES, source)
		return TRUE
	if(task_type == CP_AI_TASK_PATROL)
		controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, target, null, null, 2 SECONDS, source)
		return TRUE
	if(task_type == CP_AI_TASK_EMERGENCY_RESPONSE)
		controller.cyberpunk_assign_city_task(CP_AI_TASK_EMERGENCY_RESPONSE, null, target, null, null, 2 SECONDS, source)
		controller.set_blackboard_key(BB_CP_CITY_TASK_RESULT, "responding to council emergency")
		return TRUE
	return FALSE

/datum/cyberpunk_city_ai_console
	var/mob/living/owner

/datum/cyberpunk_city_ai_console/New(mob/living/new_owner)
	owner = new_owner

/datum/cyberpunk_city_ai_console/Destroy(force)
	owner = null
	return ..()

/datum/cyberpunk_city_ai_console/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_city_ai_console/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkCityAI", "AI Debug Command")
		ui.open()

/datum/cyberpunk_city_ai_console/ui_data(mob/user)
	var/list/data = list()
	var/list/ai = list()
	for(var/mob/living/npc as anything in cyberpunk_city_ai_mobs())
		var/datum/ai_controller/controller = npc.ai_controller
		var/atom/target = controller.blackboard[BB_CP_ROUTE_TARGET] || controller.blackboard[BB_CP_CARGO_RECEIVER]
		var/atom/threat = controller.blackboard[BB_CP_THREAT_TARGET]
		var/turf/location = get_turf(npc) || controller.blackboard[BB_CP_PHANTOM_APPROX_TURF]
		var/list/goap_plan = controller.blackboard[BB_CP_GOAP_PLAN]
		ai += list(list(
			"ref" = cyberpunk_ai_ref(npc),
			"name" = npc.name,
			"type" = "[npc.type]",
			"managed" = cyberpunk_ai_is_city_managed(npc),
			"role" = controller.blackboard[BB_CP_AI_ROLE_PROFILE] || "unknown",
			"capabilities" = controller.blackboard[BB_CP_AI_CAPABILITIES] || 0,
			"task" = controller.blackboard[BB_CP_CITY_TASK] || "idle",
			"state" = controller.blackboard[BB_CP_CITY_TASK_STATE] || "-",
			"successCondition" = controller.blackboard[BB_CP_CITY_TASK_SUCCESS_CONDITION] || "-",
			"failureCondition" = controller.blackboard[BB_CP_CITY_TASK_FAILURE_CONDITION] || "-",
			"cargoType" = controller.blackboard[BB_CP_CARGO_TYPE] || "-",
			"cargoAmount" = controller.blackboard[BB_CP_CARGO_AMOUNT] || 0,
			"goapAction" = controller.blackboard[BB_CP_GOAP_CURRENT_ACTION] || "-",
			"goapPlan" = islist(goap_plan) && length(goap_plan) ? jointext(goap_plan, " -> ") : "-",
			"phantom" = controller.blackboard[BB_CP_PHANTOM_STATE] || "-",
			"phantomHealth" = controller.blackboard[BB_CP_PHANTOM_HEALTH_STATE] || "-",
			"phantomRisk" = controller.blackboard[BB_CP_PHANTOM_RISK_RESULT] || "-",
			"zMethod" = controller.blackboard[BB_CP_ROUTE_Z_METHOD] || "-",
			"proxy" = controller.blackboard[BB_CP_ROUTE_OBSERVATION_PROXY] || "-",
			"location" = location ? "[location.x],[location.y],[location.z]" : "-",
			"target" = target ? "[target]" : "-",
			"threat" = threat ? "[threat]" : "-",
			"health" = npc.maxHealth ? round((npc.health / npc.maxHealth) * 100) : 0,
		))
	data["ai"] = ai
	data["trafficNodes"] = length(SScyberpunk_city_ai?.traffic_nodes || list())
	data["trafficLights"] = length(SScyberpunk_city_ai?.traffic_lights || list())
	data["trafficVehicles"] = length(SScyberpunk_city_ai?.traffic_vehicles || list())
	data["cityVendorsEnabled"] = SScyberpunk_city_ai?.city_vendors_enabled
	var/vendor_count = 0
	var/open_vendors = 0
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/vendor))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = candidate
		if(QDELETED(vendor))
			continue
		vendor_count++
		if(vendor.cyberpunk_vendor_active)
			open_vendors++
	data["vendorCount"] = vendor_count
	data["openVendors"] = open_vendors
	data["idleLifeExperiment"] = SScyberpunk_city_ai.city_idle_life_experiment
	data["idleLifeDeferrals"] = SScyberpunk_city_ai.city_idle_social_deferred
	data["idleLifeBatches"] = SScyberpunk_city_ai.city_idle_social_batches
	var/list/cases = list()
	var/mob/living/viewer = user
	var/list/registry = SScyberpunk_city_ai.city_vendor_cases
	if(length(registry) && (is_admin(user.client) || (istype(viewer) && viewer.has_cyberpunk_crypto_access("city:police"))))
		for(var/entry in max(1, length(registry) - 19) to length(registry))
			var/datum/cyberpunk_vendor_case/incident = registry[entry]
			var/area/last_seen_area = get_area(incident.last_seen)
			cases += list(list(
				"id" = incident.id,
				"status" = incident.status,
				"lastSeen" = last_seen_area?.name,
				"suspect" = incident.suspect_description,
				"evidence" = incident.evidence.Copy(),
			))
	data["vendorCases"] = cases
	data["safeZone"] = cyberpunk_is_safe_zone(user)
	var/turf/user_turf = get_turf(user)
	data["userLocation"] = user_turf ? "[user_turf.x],[user_turf.y],[user_turf.z]" : "-"
	return data

/datum/cyberpunk_city_ai_console/proc/get_selected_ai(list/params)
	var/ref = params["ai"]
	if(!ref || ref == "auto")
		return null
	var/mob/living/npc = locate(ref)
	if(!npc?.ai_controller)
		return null
	return npc

/datum/cyberpunk_city_ai_console/proc/order_ai_or_dispatch(mob/living/npc, task_type, atom/source, atom/target, atom/cargo)
	if(npc)
		return cyberpunk_order_city_ai(npc, task_type, source, target, cargo)
	switch(task_type)
		if(CP_AI_TASK_REPAIR)
			return cyberpunk_request_ai_repair(target, source)
		if(CP_AI_TASK_DELIVERY)
			if(isliving(cargo))
				return cyberpunk_request_ai_evacuate(cargo, target, source)
			return cyberpunk_request_ai_delivery(cargo || source, target, cargo, null, source, CP_AI_CAP_HANDS)
		if(CP_AI_TASK_GUARD)
			return cyberpunk_request_ai_evacuate(cargo, target, source)
		if(CP_AI_TASK_PATROL)
			var/datum/cyberpunk_ai_task_request/request = new /datum/cyberpunk_ai_task_request(CP_AI_TASK_PATROL, source, target, null, null, 30 SECONDS, source, 0)
			var/succeeded = request.dispatch()
			qdel(request)
			return succeeded
		if(CP_AI_TASK_EMERGENCY_RESPONSE)
			var/datum/cyberpunk_ai_task_request/request = new /datum/cyberpunk_ai_task_request(CP_AI_TASK_EMERGENCY_RESPONSE, source, target, null, null, 30 SECONDS, source, CP_AI_CAP_COMBAT)
			request.priority = 100
			var/succeeded = request.dispatch()
			qdel(request)
			return succeeded
	return FALSE

/datum/cyberpunk_city_ai_console/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!istype(user))
		return TRUE
	var/mob/living/npc = get_selected_ai(params)
	var/atom/target
	var/atom/cargo
	switch(action)
		if("refresh")
			return TRUE
		if("toggle_vendors")
			if(SScyberpunk_city_ai)
				SScyberpunk_city_ai.city_vendors_enabled = !SScyberpunk_city_ai.city_vendors_enabled
				if(!SScyberpunk_city_ai.city_vendors_enabled)
					SScyberpunk_city_ai.close_city_vendors()
			return TRUE
		if("threat")
			target = tgui_input_list(user, "Threat target.", "City AI", view(12, user))
			if(!target)
				return TRUE
			if(npc)
				npc.cyberpunk_report_ai_threat(target, 2, "manual order")
			else
				cyberpunk_report_city_violence(target, get_turf(target), TRUE, 3)
		if("repair")
			target = tgui_input_list(user, "Damaged target.", "City AI", view(12, user))
			if(!target)
				return TRUE
			if(!order_ai_or_dispatch(npc, CP_AI_TASK_REPAIR, user, target, null))
				to_chat(user, span_warning("No available repair AI."))
		if("evacuate")
			cargo = tgui_input_list(user, "Mob to evacuate.", "City AI", view(12, user))
			if(!isliving(cargo))
				return TRUE
			target = tgui_input_list(user, "Destination beacon/point.", "City AI", view(12, user))
			if(!target)
				return TRUE
			if(!order_ai_or_dispatch(npc, CP_AI_TASK_DELIVERY, cargo, target, cargo))
				to_chat(user, span_warning("No available evacuation AI."))
		if("escort")
			cargo = tgui_input_list(user, "Restrained mob.", "City AI", view(12, user))
			if(!isliving(cargo))
				return TRUE
			var/mob/living/escort_target = cargo
			if(!HAS_TRAIT(escort_target, TRAIT_RESTRAINED))
				to_chat(user, span_warning("Target is not restrained."))
				return TRUE
			target = tgui_input_list(user, "Destination, or cancel to use security.", "City AI", view(12, user))
			target ||= cyberpunk_find_security_delivery_turf()
			if(!target || !order_ai_or_dispatch(npc, CP_AI_TASK_GUARD, user, target, cargo))
				to_chat(user, span_warning("No available escort AI."))
		if("deliver")
			cargo = tgui_input_list(user, "Object to deliver.", "City AI", view(12, user))
			if(!isobj(cargo))
				return TRUE
			target = tgui_input_list(user, "Destination beacon/point.", "City AI", view(12, user))
			if(!target)
				return TRUE
			if(!order_ai_or_dispatch(npc, CP_AI_TASK_DELIVERY, cargo, target, cargo))
				to_chat(user, span_warning("No available delivery AI."))
		if("avi_delivery")
			var/obj/item/cyberpunk_delivery_beacon/beacon = tgui_input_list(user, "Delivery beacon.", "Starlight Delivery", view(12, user))
			if(!istype(beacon))
				return TRUE
			beacon.open_cyberpunk_delivery_menu(user)
		if("patrol")
			target = tgui_input_list(user, "Point to patrol.", "City AI", view(12, user))
			if(!target)
				return TRUE
			if(!order_ai_or_dispatch(npc, CP_AI_TASK_PATROL, user, target, null))
				to_chat(user, span_warning("No available patrol AI."))
	SStgui.update_uis(src)
	return TRUE

/mob/living/verb/cyberpunk_city_ai_panel()
	set name = "AI Debug Panel"
	set desc = "Show AI state and issue debug orders."
	set category = "IC"

	var/datum/cyberpunk_city_ai_console/console = new(src)
	console.ui_interact(src)

/mob/living/verb/cyberpunk_issue_city_ai_order()
	set name = "Test Starlight Beacon"
	set desc = "Create and activate a Starlight delivery beacon for testing."
	set category = "IC"

	var/obj/item/cyberpunk_delivery_beacon/beacon = new(get_turf(src))
	put_in_hands(beacon)
	beacon.open_cyberpunk_delivery_menu(src)

/proc/cyberpunk_report_city_violence(atom/threat, atom/location, safe_zone = FALSE, level = null)
	if(!threat)
		return FALSE
	var/handled = FALSE
	var/threat_level = isnull(level) ? (safe_zone ? 3 : 2) : level
	SScyberpunk_round?.record_cyberpunk_district_violence(location || threat, threat_level, safe_zone ? "safe-zone violence" : "district violence")
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		var/datum/ai_controller/controller = candidate.ai_controller
		if(!controller?.cyberpunk_has_capability(CP_AI_CAP_COMBAT))
			continue
		if(!safe_zone && location && get_dist(candidate, location) > 12)
			continue
		controller.cyberpunk_report_threat(threat, threat_level, safe_zone ? "safe-zone violence" : "nearby violence")
		handled = TRUE
	return handled

GLOBAL_LIST_EMPTY(cyberpunk_starlight_beacons)

/obj/item/cyberpunk_delivery_beacon
	name = "Starlight delivery beacon"
	desc = "A compact route beacon for paid Starlight cargo delivery."
	icon = 'icons/obj/machines/beacon.dmi'
	icon_state = "beacon"
	w_class = WEIGHT_CLASS_SMALL
	cyberpunk_manufacturer = "Starlight"
	cyberpunk_base_price = 125
	cyberpunk_rarity = "uncommon"
	var/owner_key
	var/active = FALSE

/obj/item/cyberpunk_delivery_beacon/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_starlight_beacons += src

/obj/item/cyberpunk_delivery_beacon/Destroy(force)
	GLOB.cyberpunk_starlight_beacons -= src
	return ..()

/obj/item/cyberpunk_delivery_beacon/attack_self(mob/user)
	. = ..()
	if(!isliving(user))
		return
	open_cyberpunk_delivery_menu(user)

/obj/item/cyberpunk_delivery_beacon/proc/open_cyberpunk_delivery_menu(mob/living/living_user)
	if(!istype(living_user))
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	var/character_key = SSeconomy.get_cyberpunk_contract_character_key(living_user, living_user.get_bank_account())
	if(!corporation || (!corporation.is_subscribed(living_user) && !corporation.has_edict("starlight_trade_analysis")) || !character_key || (owner_key && owner_key != character_key))
		return
	owner_key = character_key
	active = !active
	if(active)
		for(var/obj/item/cyberpunk_delivery_beacon/other as anything in GLOB.cyberpunk_starlight_beacons)
			if(other != src && other.owner_key == owner_key)
				other.active = FALSE
	living_user.balloon_alert(living_user, active ? "beacon activated" : "beacon deactivated")
	return

/obj/item/cyberpunk_delivery_beacon/proc/open_cyberpunk_debug_delivery_menu(mob/living/living_user)
	if(!living_user?.client?.holder)
		return
	var/transport = tgui_input_list(living_user, "Transport type.", "Starlight Delivery", list("AVI", "Mule"))
	if(!transport)
		return
	var/use_mode = tgui_input_list(living_user, "Beacon role.", "Starlight Delivery", list("This beacon is pickup", "This beacon is dropoff"))
	if(!use_mode)
		return
	var/atom/pickup
	var/atom/dropoff
	if(use_mode == "This beacon is pickup")
		pickup = src
		dropoff = tgui_input_list(living_user, "Dropoff beacon/point.", "Starlight Delivery", view(12, living_user))
	else
		dropoff = src
		pickup = tgui_input_list(living_user, "Pickup beacon/source.", "Starlight Delivery", view(12, living_user))
	if(!pickup || !dropoff)
		return
	var/cargo_count = tgui_input_number(living_user, "How many cargo objects?", "Starlight Delivery", 1, 1, 8)
	if(!cargo_count)
		return
	var/list/cargo_atoms = list()
	for(var/i in 1 to cargo_count)
		var/atom/movable/selected_cargo = tgui_input_list(living_user, "Cargo #[i].", "Starlight Delivery", view(12, living_user))
		if(!selected_cargo)
			continue
		cargo_atoms += selected_cargo
	if(!length(cargo_atoms))
		return
	var/cost = cyberpunk_starlight_delivery_cost(lowertext(transport), cargo_atoms)
	if(tgui_alert(living_user, "Start [transport] delivery for [cost][MONEY_SYMBOL]?", "Starlight Delivery", list("Yes", "No")) != "Yes")
		return
	if(cyberpunk_request_starlight_delivery(living_user, pickup, dropoff, cargo_atoms, lowertext(transport)))
		to_chat(living_user, span_notice("Starlight accepts the delivery route."))
	else
		to_chat(living_user, span_warning("Starlight delivery request failed."))

// Test-map fixtures use the ordinary service drone and transport state machines.
/obj/effect/landmark/cyberpunk_test_logistics
	name = "точка тестового маршрута"
	invisibility = 0
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = BELOW_OBJ_LAYER
	alpha = 140
	var/route_kind
	var/stop_index = 0
	var/dispatch_delay = 20 SECONDS
	var/dispatch_timer
	var/next_stop = 1
	var/datum/weakref/courier_ref
	var/datum/weakref/cargo_ref
	var/turf/destination
	var/last_result = "Ожидает первого задания"
	var/last_failure
	var/commissioned_vending_stop = FALSE
	var/in_transit = FALSE
	var/delivered = FALSE

/obj/effect/landmark/cyberpunk_test_logistics/drone
	name = "маршрут техдрона"
	route_kind = "drone"
	color = "#fdc64e"
	dispatch_delay = 16 SECONDS

/obj/effect/landmark/cyberpunk_test_logistics/avi
	name = "маршрут АВИ"
	route_kind = "avi"
	color = "#56d9ff"
	dispatch_delay = 24 SECONDS

/obj/effect/landmark/cyberpunk_test_logistics/mule
	name = "маршрут мула"
	route_kind = "mule"
	color = "#73e588"
	dispatch_delay = 32 SECONDS

/obj/effect/landmark/cyberpunk_test_logistics/Initialize(mapload)
	. = ..()
	if(mapload && !stop_index && route_kind)
		dispatch_timer = addtimer(CALLBACK(src, PROC_REF(run_route)), dispatch_delay, TIMER_STOPPABLE)

/obj/effect/landmark/cyberpunk_test_logistics/Destroy()
	if(dispatch_timer)
		deltimer(dispatch_timer)
	return ..()

/obj/effect/landmark/cyberpunk_test_logistics/proc/get_stop(index)
	if(!index)
		return src
	var/list/connected_z = SSmapping.get_connected_levels(z)
	for(var/obj/effect/landmark/cyberpunk_test_logistics/point in GLOB.landmarks_list)
		if(point.route_kind == route_kind && point.stop_index == index && (point.z == z || (point.z in connected_z)))
			return point
	return null

/obj/effect/landmark/cyberpunk_test_logistics/proc/report_result(message, failed = FALSE)
	last_result = message
	if(failed)
		last_failure = message
	log_game("CP13 logistics test ([route_kind]): [message]")

/obj/effect/landmark/cyberpunk_test_logistics/proc/arrived(atom/courier, message)
	if(!in_transit || delivered || courier_ref?.resolve() != courier)
		return FALSE
	delivered = TRUE
	report_result(message)
	next_stop++
	if(route_kind == "drone")
		if(next_stop > 3)
			next_stop = 1
	else if(next_stop > 2)
		next_stop = 0
	return TRUE

/obj/effect/landmark/cyberpunk_test_logistics/proc/run_route()
	dispatch_timer = null
	if(SSmapping.current_map?.map_name != "Cyberpunk Test" || SSticker?.IsPostgame())
		return
	if(!SSticker?.IsRoundInProgress())
		schedule_route(dispatch_delay)
		return
	var/atom/movable/courier = courier_ref?.resolve()
	if(courier_is_working(courier))
		schedule_route(8 SECONDS)
		return
	if(in_transit && !delivered)
		report_result("Маршрут до [destination?.x], [destination?.y], Z[destination?.z] прерван до выполнения задания.", failed = TRUE)
	in_transit = FALSE
	delivered = FALSE
	destination = get_turf(get_stop(next_stop))
	if(!destination)
		report_result("Отсутствует маршрутная точка [next_stop].", failed = TRUE)
	else if(route_kind == "drone")
		start_drone_route()
	else
		start_cargo_route(courier)
	schedule_route(dispatch_delay)

/obj/effect/landmark/cyberpunk_test_logistics/proc/schedule_route(delay)
	dispatch_timer = addtimer(CALLBACK(src, PROC_REF(run_route)), delay, TIMER_STOPPABLE)

/obj/effect/landmark/cyberpunk_test_logistics/proc/courier_is_working(atom/movable/courier)
	if(istype(courier, /mob/living/basic/cyberpunk_corporate_agent/service_drone/logistics_test))
		return TRUE
	if(istype(courier, /obj/vehicle/ridden/cyberpunk/avi/logistics_test))
		var/obj/vehicle/ridden/cyberpunk/avi/avi = courier
		return !!avi.avi_state
	if(istype(courier, /obj/vehicle/ridden/cyberpunk/cargo/logistics_test))
		var/obj/vehicle/ridden/cyberpunk/cargo/mule = courier
		return !!mule.mule_state
	return FALSE

/obj/effect/landmark/cyberpunk_test_logistics/proc/start_drone_route()
	var/obj/machinery/vending/vendor = locate(/obj/machinery/vending) in destination
	if(!vendor)
		report_result("На точке обслуживания нет автомата.", failed = TRUE)
		next_stop = next_stop % 3 + 1
		return
	var/mob/living/basic/cyberpunk_corporate_agent/service_drone/logistics_test/drone = new(get_turf(src), CYBERPUNK_CORP_RYAZNOV, "logistics inspection")
	drone.test_route = WEAKREF(src)
	drone.target_ref = WEAKREF(vendor)
	drone.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, vendor)
	courier_ref = WEAKREF(drone)
	in_transit = TRUE
	last_result = "На выезде к автомату [vendor.name]"

/obj/effect/landmark/cyberpunk_test_logistics/proc/start_cargo_route(obj/vehicle/ridden/cyberpunk/courier)
	var/obj/structure/closet/crate/cyberpunk_logistics_test/cargo = cargo_ref?.resolve()
	if(!cargo)
		cargo = new(get_turf(src))
		cargo_ref = WEAKREF(cargo)
		// The replacement cargo starts at the depot, so the first delivery is to stop 1.
		next_stop = 1
		destination = get_turf(get_stop(next_stop))
		if(!destination)
			report_result("Нет первой точки для отправки нового контейнера.", failed = TRUE)
			return
	var/turf/pickup = cargo.loc
	if(!isturf(pickup) || (pickup != get_turf(src) && pickup != get_turf(get_stop(1)) && pickup != get_turf(get_stop(2))))
		last_result = "Контейнер снят с маршрута. Положите его на любую площадку этого маршрута."
		return
	if(pickup == destination)
		next_stop = (next_stop + 1) % 3
		destination = get_turf(get_stop(next_stop))
		if(!destination)
			return
	if(length(courier?.buckled_mobs))
		last_result = "Ожидает освобождения транспорта"
		return

	var/accepted
	if(route_kind == "avi")
		var/obj/vehicle/ridden/cyberpunk/avi/logistics_test/avi = courier || new /obj/vehicle/ridden/cyberpunk/avi/logistics_test(pickup)
		avi.test_route = WEAKREF(src)
		if(!courier || get_turf(avi) == get_turf(src))
			refuel_at_test_dock(avi)
		accepted = avi.start_cyberpunk_avi_delivery(pickup, destination, list(cargo))
		courier = avi
	else
		var/obj/vehicle/ridden/cyberpunk/cargo/logistics_test/mule = courier || new /obj/vehicle/ridden/cyberpunk/cargo/logistics_test(pickup)
		mule.test_route = WEAKREF(src)
		if(!courier || get_turf(mule) == get_turf(src))
			refuel_at_test_dock(mule)
		accepted = mule.start_cyberpunk_mule_delivery(pickup, destination, list(cargo))
		courier = mule
	courier_ref = WEAKREF(courier)
	if(!accepted)
		report_result("Транспорт не принял грузовое задание.", failed = TRUE)
		return
	in_transit = TRUE
	last_result = "Выезд за контейнером, выгрузка на точке [next_stop]"

/obj/effect/landmark/cyberpunk_test_logistics/proc/refuel_at_test_dock(obj/vehicle/ridden/cyberpunk/vehicle)
	if(vehicle.get_engine_resource_type() == "fuel" && vehicle.reagents.total_volume < vehicle.max_fuel)
		vehicle.reagents.add_reagent(/datum/reagent/fuel/gasoline, vehicle.max_fuel - vehicle.reagents.total_volume)

/obj/structure/closet/crate/cyberpunk_logistics_test
	name = "оборотный контейнер · испытание логистики"
	desc = "Возвращается в оборот, если оставить на размеченной площадке."
	density = FALSE
	anchored = FALSE

/obj/vehicle/ridden/cyberpunk/avi/logistics_test
	name = "АВИ испытательной службы"
	cyberpunk_route_corporation_id = CYBERPUNK_CORP_STARLIGHT
	avi_timeout = 100 SECONDS
	var/datum/weakref/test_route

/obj/vehicle/ridden/cyberpunk/avi/logistics_test/cyberpunk_avi_find_exit_turf(turf/origin)
	return null

/obj/vehicle/ridden/cyberpunk/avi/logistics_test/process(seconds_per_tick)
	if(avi_state == "despawn")
		avi_state = null
	return ..()

/obj/vehicle/ridden/cyberpunk/avi/logistics_test/cyberpunk_avi_unload_cargo()
	var/obj/effect/landmark/cyberpunk_test_logistics/route = test_route?.resolve()
	var/atom/movable/cargo = route?.cargo_ref?.resolve()
	var/had_cargo = cargo?.loc == src
	. = ..()
	if(. && had_cargo && cargo.loc == avi_dropoff_turf)
		route.arrived(src, "АВИ выгрузил контейнер в [avi_dropoff_turf.x], [avi_dropoff_turf.y], Z[avi_dropoff_turf.z].")

/obj/vehicle/ridden/cyberpunk/cargo/logistics_test
	name = "мул испытательной службы"
	cyberpunk_route_corporation_id = CYBERPUNK_CORP_STARLIGHT
	mule_timeout = 75 SECONDS
	var/datum/weakref/test_route

/obj/vehicle/ridden/cyberpunk/cargo/logistics_test/cyberpunk_mule_find_exit_turf(turf/origin)
	return null

/obj/vehicle/ridden/cyberpunk/cargo/logistics_test/process(seconds_per_tick)
	if(mule_state == "despawn")
		mule_state = null
	return ..()

/obj/vehicle/ridden/cyberpunk/cargo/logistics_test/cyberpunk_mule_unload_cargo()
	var/obj/effect/landmark/cyberpunk_test_logistics/route = test_route?.resolve()
	var/atom/movable/cargo = route?.cargo_ref?.resolve()
	var/had_cargo = cargo?.loc == src
	. = ..()
	if(had_cargo && cargo.loc == mule_dropoff_turf)
		route.arrived(src, "Мул выгрузил контейнер в [mule_dropoff_turf.x], [mule_dropoff_turf.y], Z[mule_dropoff_turf.z].")

/mob/living/basic/cyberpunk_corporate_agent/service_drone/logistics_test
	service_lifetime = 65 SECONDS
	var/datum/weakref/test_route
	var/returning_to_dock = FALSE

/mob/living/basic/cyberpunk_corporate_agent/service_drone/logistics_test/complete_treatment()
	var/obj/effect/landmark/cyberpunk_test_logistics/route = test_route?.resolve()
	var/atom/target = target_ref?.resolve()
	if(!route || !target?.IsReachableBy(src))
		return FALSE
	if(returning_to_dock)
		route.report_result("Техдрон вернулся на базу после обслуживания.")
		QDEL_IN(src, 1 SECONDS)
		return TRUE
	var/obj/machinery/vending/vendor = target
	if(!istype(vendor))
		return FALSE
	var/obj/effect/landmark/cyberpunk_test_logistics/stop = route.get_stop(route.next_stop)
	if(vendor.is_operational)
		if(stop && !stop.commissioned_vending_stop && cyberpunk_queue_logistics_test_refill(vendor))
			stop.commissioned_vending_stop = TRUE
			if(vendor.cyberpunk_corporate_vendor_id == CYBERPUNK_CORP_RYAZNOV && vendor.cyberpunk_machine_wear < 5)
				vendor.apply_cyberpunk_machine_wear(100, "logistics test")
			log_game("CP13 logistics test: first inspection requested a physical refill for [vendor.name].")
		vendor.process_cyberpunk_corporate_supply()
	var/result = "Проведён осмотр [vendor.name]"
	if(vendor.cyberpunk_corporate_vendor_id == CYBERPUNK_CORP_RYAZNOV && vendor.cyberpunk_machine_wear > 0)
		if(SScyberpunk_corporations.cyberpunk_corporation_has_edict(CYBERPUNK_CORP_RYAZNOV, "ryaznov_tech_observation") && vendor.repair_cyberpunk_machine_wear(25))
			result = "Устранён износ [vendor.name]"
		else
			result = "Обнаружен износ [vendor.name]. Для ремонта проверьте эдикт технического наблюдения Рязнова"
	visible_message(span_notice("[src]: [result]."))
	route.arrived(src, "[result]. Возвращается на базу.")
	// The native behavior clears its target after this action returns.
	addtimer(CALLBACK(src, PROC_REF(return_to_test_dock)), 3 SECONDS)
	return TRUE

/mob/living/basic/cyberpunk_corporate_agent/service_drone/logistics_test/proc/return_to_test_dock()
	var/obj/effect/landmark/cyberpunk_test_logistics/route = test_route?.resolve()
	if(!route || stat == DEAD)
		return
	returning_to_dock = TRUE
	target_ref = WEAKREF(route)
	ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, route)
