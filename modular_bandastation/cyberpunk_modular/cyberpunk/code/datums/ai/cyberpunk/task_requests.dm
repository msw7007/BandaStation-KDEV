// CP13 city task request layer.
// This is a producer/dispatcher shim over tg AI controllers, not a separate AI core.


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

/proc/cyberpunk_request_avi_delivery(atom/pickup, atom/dropoff, list/cargo_atoms, mob/living/customer = null, corporation_id = CYBERPUNK_CORP_STARLIGHT)
	var/turf/pickup_turf = get_turf(pickup)
	var/turf/dropoff_turf = get_turf(dropoff)
	if(!pickup_turf || !dropoff_turf || !length(cargo_atoms))
		return FALSE
	var/obj/vehicle/ridden/cyberpunk/avi/automated/delivery_drone/avi = new(pickup_turf)
	avi.cyberpunk_route_corporation_id = corporation_id
	if(!avi.start_cyberpunk_avi_delivery(pickup_turf, dropoff_turf, cargo_atoms))
		qdel(avi)
		return FALSE
	avi.track_starlight_delivery(customer, cargo_atoms, dropoff_turf)
	return TRUE

/proc/cyberpunk_request_mule_delivery(atom/pickup, atom/dropoff, list/cargo_atoms, mob/living/customer = null, corporation_id = CYBERPUNK_CORP_STARLIGHT)
	var/turf/pickup_turf = get_turf(pickup)
	var/turf/dropoff_turf = get_turf(dropoff)
	if(!pickup_turf || !dropoff_turf || pickup_turf.z != dropoff_turf.z || !length(cargo_atoms))
		return FALSE
	var/obj/vehicle/ridden/cyberpunk/cargo/mule = new(pickup_turf)
	mule.cyberpunk_route_corporation_id = corporation_id
	if(!mule.start_cyberpunk_mule_delivery(pickup_turf, dropoff_turf, cargo_atoms))
		qdel(mule)
		return FALSE
	mule.track_starlight_delivery(customer, cargo_atoms, dropoff_turf)
	return TRUE

/proc/cyberpunk_starlight_delivery_cost(transport, list/cargo_atoms, corporation_id = CYBERPUNK_CORP_STARLIGHT)
	var/base_cost = transport == "mule" ? 35 : 75
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	return round((base_cost + max(1, length(cargo_atoms)) * 15) * (1 - (company?.get_minor_edict_bonus("freight") || 0)))

/proc/cyberpunk_request_starlight_delivery(mob/living/customer, atom/pickup, atom/dropoff, list/cargo_atoms, transport = "avi", corporation_id = CYBERPUNK_CORP_STARLIGHT)
	if(!pickup || !dropoff || !length(cargo_atoms))
		return FALSE
	transport = lowertext("[transport]")
	var/cost = cyberpunk_starlight_delivery_cost(transport, cargo_atoms, corporation_id)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	var/datum/bank_account/customer_account = customer?.get_bank_account()
	if(customer)
		if(!customer_account || !customer_account.adjust_money(-cost, "Starlight [transport] delivery"))
			to_chat(customer, span_warning("Unable to pay Starlight delivery fee ([cost][MONEY_SYMBOL])."))
			return FALSE
	if(!corporation?.service_auto_enabled || !corporation.dispatch_agent("courier route", 5 MINUTES))
		customer_account?.adjust_money(cost, "Starlight delivery unavailable refund")
		return FALSE
	var/succeeded = transport == "mule" ? cyberpunk_request_mule_delivery(pickup, dropoff, cargo_atoms, customer, corporation_id) : cyberpunk_request_avi_delivery(pickup, dropoff, cargo_atoms, customer, corporation_id)
	if(!succeeded)
		if(customer)
			customer_account?.adjust_money(cost, "Starlight delivery refund")
		return FALSE
	corporation.add_funds(cost, "manual [transport] delivery")
	return TRUE

/proc/cyberpunk_find_security_delivery_turf(atom/nearby, guard_handoff = FALSE)
	var/obj/effect/landmark/cyberpunk_city_point/point = SScyberpunk_city_ai.find_cyberpunk_city_point(guard_handoff ? "police_handoff" : "custody", nearby)
	if(point)
		return get_turf(point)
	var/turf/fallback = SScyberpunk_city_ai.staff_custody_fallback
	if(fallback && !isclosedturf(fallback) && cyberpunk_is_police_custody_area(fallback))
		return fallback
	for(var/area/security_area as anything in GLOB.areas)
		if(!cyberpunk_is_police_custody_area(security_area))
			continue
		for(var/turf/security_turf as anything in cyberpunk_area_turfs(security_area))
			if(security_turf && !isclosedturf(security_turf) && !isspaceturf(security_turf))
				SScyberpunk_city_ai.staff_custody_fallback = security_turf
				return security_turf
	return null

/proc/cyberpunk_is_police_custody_area(atom/location)
	var/area/current_area = isarea(location) ? location : get_area(location)
	return istype(current_area, /area/station/security) || istype(current_area, /area/cyberpunk/city/security) || istype(current_area, /area/cyberpunk/city/civic/police)

/proc/cyberpunk_find_security_record_for_mob(mob/living/person)
	if(!person || !GLOB.manifest)
		return null
	var/person_name = SSeconomy.normalize_cyberpunk_contract_name(person.real_name || person.name)
	if(!person_name)
		return null
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		if(record && SSeconomy.normalize_cyberpunk_contract_name(record.name) == person_name)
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
	if(get_turf(src) != cyberpunk_find_security_delivery_turf(src))
		return FALSE
	var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(src)
	if(record)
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
	if(blackboard[BB_CP_SCHEDULE_REGISTERED])
		set_blackboard_key(BB_CP_SCHEDULE_THREAT_UNTIL, world.time + 10 SECONDS)
		cyberpunk_interrupt_schedule()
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
	if(!target || target.density || isclosedturf(target) || isspaceturf(target) || isgroundlessturf(target) || SScyberpunk_city_ai?.arrival_zones?[target])
		return FALSE
	for(var/atom/movable/content as anything in target)
		if(content.density)
			return FALSE
	return TRUE

/proc/cyberpunk_turf_is_city_district_ground(turf/target)
	return cyb_stopping_place(target)

/proc/cyberpunk_random_turf_in_area_type(area_type, list/near_mobs, min_distance = 0, max_distance = INFINITY)
	if(length(near_mobs) && max_distance < INFINITY)
		return cyberpunk_find_local_spawn_turf(area_type, near_mobs, min_distance, max_distance)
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

/// Bounded local sampling keeps routine spawning and roaming independent of the map area.
/proc/cyberpunk_find_local_spawn_turf(area_type, list/near_mobs, min_distance, max_distance, area/preferred_area)
	for(var/attempt in 1 to 48)
		var/mob/living/person = pick(near_mobs)
		var/turf/origin = get_turf(person)
		if(!origin)
			continue
		var/dx = rand(-max_distance, max_distance)
		var/dy = rand(-max_distance, max_distance)
		if(max(abs(dx), abs(dy)) < min_distance)
			continue
		var/turf/candidate = locate(origin.x + dx, origin.y + dy, origin.z)
		var/area/location = get_area(candidate)
		if(!istype(location, area_type) || (preferred_area && location != preferred_area) || !cyberpunk_turf_is_clear_for_city_spawn(candidate))
			continue
		if(min_distance && length(near_mobs) > 1)
			var/too_close = FALSE
			for(var/mob/living/viewer as anything in near_mobs)
				if(viewer.z == candidate.z && get_dist(viewer, candidate) < min_distance)
					too_close = TRUE
					break
			if(too_close)
				continue
		return candidate
	return null

/obj/effect/cyberpunk_traffic_node
	name = "city traffic node"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE

/obj/effect/cyberpunk_traffic_node/Initialize(mapload)
	. = ..()
	SScyberpunk_city_ai?.traffic_nodes += src

/obj/effect/cyberpunk_traffic_node/Destroy()
	SScyberpunk_city_ai?.traffic_nodes -= src
	return ..()

/obj/effect/cyberpunk_traffic_node/vehicle
	name = "vehicle lane marker"

/obj/machinery/cyberpunk_traffic_light
	var/obj/machinery/cyberpunk_traffic_light/paired_signal
	var/list/turf/crossing_tiles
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
	if(!QDELETED(paired_signal))
		if(pedestrian_green != paired_signal.pedestrian_green || phase_changing != paired_signal.phase_changing)
			pedestrian_green = paired_signal.pedestrian_green
			phase_changing = paired_signal.phase_changing
			update_cyberpunk_traffic_light_icon()
		return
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

/// Background traffic has no cabin, physics or contents. Real cars use the same lane.
/obj/effect/cyberpunk_traffic_vehicle
	name = "городской транспорт"
	animate_movement = SLIDE_STEPS
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/car.dmi'
	icon_state = "car_test"
	base_pixel_x = -8
	base_pixel_y = -16
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	var/next_move_at = 0
	var/retire_at
	var/waiting = FALSE

/obj/effect/cyberpunk_traffic_vehicle/Initialize(mapload)
	. = ..()
	color = pick("#54d6ff", "#ffcf54", "#ff6b6b", "#b28cff", "#d7dde8")
	SScyberpunk_city_ai.traffic_vehicles += src
	retire_at = world.time + 1 MINUTES
	START_PROCESSING(SSfastprocess, src)

/obj/effect/cyberpunk_traffic_vehicle/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	SScyberpunk_city_ai.traffic_vehicles -= src
	return ..()

/obj/effect/cyberpunk_traffic_vehicle/process(seconds_per_tick)
	if(world.time < next_move_at)
		return
	var/turf/next = SScyberpunk_city_ai.lane_next[loc]
	if(!next)
		return PROCESS_KILL
	var/heading = get_dir(src, next)
	if(heading != dir || !next_move_at)
		transform = matrix().Turn(dir2angle(heading))
		setDir(heading)
	// Round to a whole number of processing intervals, including the visual glide.
	var/interval = CEILING(0.3 SECONDS, SSfastprocess.wait)
	next_move_at = world.time + interval
	waiting = SScyberpunk_city_ai.lane_blocked(src, loc)
	if(!waiting)
		Move(next, heading, DELAY_TO_GLIDE_SIZE(interval))

SUBSYSTEM_DEF(cyberpunk_city_ai)
	name = "Cyberpunk City AI"
	wait = 5 SECONDS
	priority = FIRE_PRIORITY_DEFAULT
	ss_flags = SS_NO_INIT
	var/max_bystanders = 18
	var/max_runners = 4
	var/max_workers = 5
	var/max_security = 6
	var/list/datum/cyberpunk_city_staff_slot/staff_slots = list()
	/// Small subset for spacing patrols without walking the entire staff or mob list.
	var/list/datum/cyberpunk_city_staff_slot/police_slots = list()
	var/list/datum/cyberpunk_city_staff_slot/ryaznov_robots = list()
	var/turf/staff_custody_fallback
	var/list/staff_power_machines = list()
	/// Position -> controller weakref, populated only for active terminal assignments.
	var/list/staff_terminal_positions = list()
	var/list/datum/cyberpunk_city_staff_slot/staff_vacancies = list()
	var/list/datum/weakref/staff_remains = list()
	var/staff_initialized = FALSE
	var/list/lane_next = list()
	var/list/lane_starts = list()
	var/max_city_cars = 2
	var/city_cars_created = 0
	var/max_traffic_vehicles = 4
	var/traffic_interest_range = 24
	/// City NPCs must arrive off-screen: minimum spawn distance from any active player (widescreen view radius is ~10).
	var/npc_spawn_min_distance = 14
	/// Upper bound keeps arrivals within the player's district instead of piling everyone into one ring around them.
	var/npc_spawn_max_distance = 30
	var/traffic_network_ready = FALSE
	/// Short paths used by physical city pedestrians on Cyberpunk Test.
	var/city_short_routes_enabled = TRUE
	var/list/city_short_routes = list()
	var/list/traffic_nodes = list()
	var/list/traffic_lights = list()
	var/list/traffic_vehicles = list()
	var/city_vendors_enabled = TRUE
	var/list/city_points = list()
	var/list/city_scheduled_npcs = list()
	var/next_vendor_schedule_at = 0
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
	var/obj/effect/landmark/cyberpunk_city_point/cyberpunk_home_point
	var/obj/effect/landmark/cyberpunk_city_point/cyberpunk_work_point
	var/cyberpunk_idle_social_elapsed = 0
	/// Delay the next attempt to reach the same scheduled activity after a failed task.
	var/cyberpunk_schedule_failure_retry_at = 0
	var/cyberpunk_next_safe_recovery = 0
	var/cyberpunk_next_supply_check = 0
	var/cyberpunk_next_schedule_emote = 0
	var/datum/bank_account/cyberpunk_city_meal_account

/mob/living/carbon/human/cyberpunk_npc/cyberpunk_uses_city_schedule()
	return !!ai_controller && !client && !ckey && !mind?.key

/mob/living/carbon/human/cyberpunk_npc/cyberpunk_city_social_step(seconds_per_tick)
	// Continue every Life tick for breathing, damage, chemistry and combat. Only batch cosmetic body work.
	if(SScyberpunk_city_ai.city_idle_life_experiment && cyberpunk_uses_city_schedule() && ai_controller.blackboard[BB_CP_SCHEDULE_ACTIVITY] == "home" && loc == get_turf(cyberpunk_home_point) && stat == CONSCIOUS && !on_fire && !combat_mode && !pulledby && !buckled && !length(all_wounds) && health >= maxHealth && mood >= 0 && !reagents?.total_volume && ai_controller.blackboard[BB_CP_PHANTOM_STATE] == CP_AI_PHANTOM_INACTIVE && !ai_controller.blackboard[BB_CP_CITY_TASK] && !ai_controller.blackboard[BB_CP_THREAT_TARGET] && !ai_controller.cyberpunk_is_observable())
		cyberpunk_idle_social_elapsed += seconds_per_tick
		if(cyberpunk_idle_social_elapsed < 10)
			SScyberpunk_city_ai.city_idle_social_deferred++
			return 0
		SScyberpunk_city_ai.city_idle_social_batches++
		seconds_per_tick = 0 // current tick has already been added above
	. = seconds_per_tick + cyberpunk_idle_social_elapsed
	cyberpunk_idle_social_elapsed = 0

ADMIN_VERB(cyberpunk_gc_snapshot, R_DEBUG, "CP13: GC Snapshot", "Log the types with the most GC failures in the current round.", ADMIN_CATEGORY_DEBUG)
	var/list/failures = list()
	for(var/item_type in SSgarbage.items)
		var/datum/qdel_item/item = SSgarbage.items[item_type]
		if(item.failures)
			failures[item_type] = item.failures
	sortTim(failures, GLOBAL_PROC_REF(cmp_numeric_dsc), associative = TRUE)
	var/list/top_types = list()
	for(var/index in 1 to min(15, length(failures)))
		var/item_type = failures[index]
		var/datum/qdel_item/item = SSgarbage.items[item_type]
		top_types["[item_type]"] = list("failures" = item.failures, "hard_deletes" = item.hard_deletes, "hard_delete_ms" = item.hard_delete_time)
	log_qdel("Cyberpunk GC snapshot", top_types)
	to_chat(user, span_notice("Снимок сборщика мусора записан в qdel.log.json."))

#ifdef REFERENCE_TRACKING
ADMIN_VERB(cyberpunk_trace_gc_failure, R_DEBUG, "CP13: Trace Next GC Failure", "Trace references to one object after GC fails. Use on a test server, as the search pauses GC.", ADMIN_CATEGORY_DEBUG)
	var/static/list/choices = list(
		"Gas cloud" = /obj/effect/gas_cloud,
		"Thirst status" = /datum/cyberpunk_status_effect/need/thirst,
		"JPS route" = /datum/pathfind/jps,
		"JPS node" = /datum/jps_node,
		"Path heap" = /datum/heap,
		"Emissive blocker" = /atom/movable/render_step/emissive_blocker,
		"Cancel pending trace" = null,
	)
	var/choice = tgui_input_list(user, "Выбери тип для поиска ссылок при следующем сбое GC.", "Диагностика GC", choices)
	if(!choice)
		return
	var/selected_type = choices[choice]
	SSgarbage.trace_next_failure_type = selected_type
	to_chat(user, span_notice(selected_type ? "Запрошен разовый поиск ссылок на [selected_type]." : "Ожидающий поиск ссылок отменён."))
#endif

ADMIN_VERB(cyberpunk_idle_life_experiment, R_ADMIN, "CP13 NPC Idle Life Experiment", "Toggle batching of cosmetic Life work for unobserved NPCs waiting at home.", ADMIN_CATEGORY_GAME)
	if(!SScyberpunk_round.is_cyberpunk_daylight_map())
		return
	SScyberpunk_city_ai.city_idle_life_experiment = !SScyberpunk_city_ai.city_idle_life_experiment
	to_chat(user, span_notice("Эксперимент NPC Life [SScyberpunk_city_ai.city_idle_life_experiment ? "включён" : "выключен"]. Отложенных тиков: [SScyberpunk_city_ai.city_idle_social_deferred]. Пакетов: [SScyberpunk_city_ai.city_idle_social_batches]."))

ADMIN_VERB(cyberpunk_short_paths_experiment, R_DEBUG, "CP13 Короткие маршруты", "Переключить прямые и сохранённые маршруты на Cyberpunk Test для сравнения профилей.", ADMIN_CATEGORY_DEBUG)
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	if(SSprofiler.cyberpunk_capture_running)
		to_chat(user, span_notice("Переключите режим после окончания записи профиля."))
		return
	SScyberpunk_city_ai.city_short_routes_enabled = !SScyberpunk_city_ai.city_short_routes_enabled
	SScyberpunk_city_ai.city_short_routes.Cut()
	to_chat(user, span_notice("Переиспользование коротких маршрутов [SScyberpunk_city_ai.city_short_routes_enabled ? "включено" : "выключено"]."))

/datum/controller/subsystem/cyberpunk_city_ai/fire(resumed)
	var/list/active_players = list()
	for(var/mob/living/player as anything in GLOB.player_list)
		if(player.client && player.stat != DEAD)
			active_players += player
	process_cyberpunk_schedules()
	process_cyberpunk_vendor_cases()
	if(length(cp13_busy_places))
		for(var/datum/cp13_service_place/place as anything in cp13_busy_places.Copy())
			place.tick_visit()
	if(length(active_players) || length(traffic_vehicles))
		ensure_traffic_network()
	if(SSticker.IsRoundInProgress())
		maintain_city_staff(active_players)
	if(!length(active_players) && !length(traffic_vehicles))
		return
	process_traffic_lights()
	maintain_traffic_vehicles(active_players)
	if(!length(active_players))
		return
	// One snapshot per city pulse. All three populations still grow by at most one per pulse.
	var/list/residents = maintain_city_population(active_players)
	process_city_needs(residents)
	maintain_roaming(residents, active_players)
	process_ambient_speech(active_players, residents)

/// Static geometry is shared by ordinary walkers and phantom JPS. Red lights are temporary
/// obstructions: wait at the curb, never invalidate a cached path for a light change.
/datum/controller/subsystem/cyberpunk_city_ai
	/// Increasing danger towards the tracks. NPCs may always walk out, never further in.
	var/list/arrival_zones = list()
	var/list/arrival_exits = list()
	var/list/closed_lanes = list()
	var/list/crossings = list()
	var/list/curbs = list()
	var/list/sidewalks = list()
	var/list/street_stops = list()

/proc/cyb_public_walk(turf/tile)
	if(SScyberpunk_city_ai?.arrival_zones?[tile])
		return FALSE
	var/area/sector = get_area(tile)
	return istype(sector, /area/cyberpunk/city/district) || istype(sector, /area/cyberpunk/city/infrastructure/transit_hub)

/proc/cyb_stopping_place(turf/tile)
	return tile && cyb_public_walk(tile) && !SScyberpunk_city_ai.curbs[tile] && cyberpunk_turf_is_clear_for_city_spawn(tile) && !(locate(/obj/structure/stairs) in tile) && !(locate(/obj/machinery/door) in tile)

/// Cover direct steps, including panic and paths cached before a displacement.
/mob/living/carbon/human/cyberpunk_npc/Move(atom/newloc, direct)
	if(!client && ai_controller && !pulledby && !throwing && isturf(newloc))
		var/list/zones = SScyberpunk_city_ai?.arrival_zones
		if(zones?[newloc] && zones[newloc] > zones[loc])
			return FALSE
	return ..()

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_walks_city_streets()
	if(client || !ai_controller || pulledby || !SScyberpunk_city_ai?.traffic_network_ready)
		return FALSE
	var/list/state = ai_controller.blackboard
	if(state[BB_CP_LAW_CASE] || state[BB_CP_THREAT_TARGET] || state[BB_CP_PANIC_UNTIL] > world.time)
		return FALSE
	if(state[BB_CP_STAFF_DISPATCH])
		return TRUE
	return state[BB_CP_CITY_TASK] in list(CP_AI_TASK_PATROL, CP_AI_TASK_CITY_SCHEDULE, CP_AI_TASK_REPAIR)

/// A slower move loop alone still spends sprint stamina and can cause a sprint collision.
/mob/living/carbon/human/cyberpunk_npc/proc/cyb_set_travel_gait(run)
	if(!run || body_position != STANDING_UP || pulling || wall_hugging || stamina <= max_stamina * STAMINA_LOW_RUN_THRESHOLD)
		if(move_intent == MOVE_INTENT_RUN)
			stop_sprinting(silent = TRUE)
		return
	if(move_intent == MOVE_INTENT_WALK && can_run() && !is_cyberpunk_sprint_blocked_by_cold_trauma())
		toggle_move_intent()

/datum/controller/subsystem/cyberpunk_city_ai/proc/index_streets()
	var/area/roads = GLOB.areas_by_type[/area/cyberpunk/city/road]
	if(!roads)
		return
	for(var/list/floor_tiles as anything in roads.get_zlevel_turf_lists())
		for(var/turf/tile as anything in floor_tiles)
			closed_lanes[tile] = TRUE
		index_vehicle_lane(floor_tiles)
	var/list/signals = list()
	for(var/obj/machinery/cyberpunk_traffic_light/light as anything in traffic_lights)
		signals[get_turf(light)] = light
	for(var/obj/machinery/cyberpunk_traffic_light/light as anything in traffic_lights)
		index_crossing(get_turf(light), light, signals)
	// Streets without mapped signals get short, straight pedestrian crossings between pavements.
	for(var/area/sector as anything in GLOB.areas)
		if(!istype(sector, /area/cyberpunk/city/district) && !istype(sector, /area/cyberpunk/city/infrastructure/transit_hub))
			continue
		for(var/list/floor_tiles as anything in sector.get_zlevel_turf_lists())
			for(var/turf/tile as anything in floor_tiles)
				if(!cyb_staff_dispatch_city_turf(tile) || tile.density || isgroundlessturf(tile))
					continue
				sidewalks += tile
				if(!curbs[tile] && ((tile.x + tile.y) % 17 == 0) && !nearest_traffic_light(tile, 10))
					index_crossing(tile, null, signals)
				if(!curbs[tile])
					index_street_stop(tile)
	for(var/turf/curb as anything in curbs)
		street_stops -= curb

/datum/controller/subsystem/cyberpunk_city_ai/proc/index_crossing(turf/start, obj/machinery/cyberpunk_traffic_light/light, list/signals)
	if(!start || curbs[start] || !cyb_public_walk(start))
		return
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(start, direction)
		if(!closed_lanes[next])
			continue
		var/list/strip = list()
		while(next && closed_lanes[next] && length(strip) < 9 && !next.density && !isgroundlessturf(next))
			strip += next
			next = get_step(next, direction)
		if(!next || !length(strip) || !cyb_public_walk(next) || next.density || curbs[next] || isgroundlessturf(next))
			continue
		if(!light)
			light = new(start)
		var/obj/machinery/cyberpunk_traffic_light/opposite = signals[next]
		if(opposite)
			opposite.paired_signal = light
		light.crossing_tiles = strip
		curbs[start] = curbs[next] = light
		for(var/turf/lane as anything in strip)
			closed_lanes -= lane
			crossings[lane] = light
		return

/// Stable scenery is indexed once. A stop faces the fixture, it never occupies a doorway.
/datum/controller/subsystem/cyberpunk_city_ai/proc/index_street_stop(turf/tile)
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(tile, direction)
		if(!next)
			continue
		for(var/obj/fixture in next)
			if(istype(fixture, /obj/machinery/door))
				return
			if(istype(fixture, /obj/machinery/vending) || istype(fixture, /obj/structure/chair) || istype(fixture, /obj/structure/table) || istype(fixture, /obj/structure/window))
				street_stops[tile] = WEAKREF(fixture)
				break

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_crossing_wait(turf/origin, turf/destination)
	if(closed_lanes[destination])
		return TRUE
	var/obj/machinery/cyberpunk_traffic_light/light = crossings[destination]
	if(!light || crossings[origin] || closed_lanes[origin])
		return FALSE
	if(!QDELETED(light) && (!light.pedestrian_green || light.phase_changing))
		return TRUE
	for(var/obj/effect/cyberpunk_traffic_vehicle/car in traffic_vehicles)
		if(!car.waiting && car.z == destination.z && get_dist(car, destination) <= 3 && (get_dir(car, destination) & car.dir || get_dist(car, destination) <= 1))
			return TRUE
	for(var/obj/vehicle/sealed/car/cyberpunk/car in range(3, destination))
		if(car.cy_get_speed() > 0 && (get_dir(car, destination) & angle2dir(dir2angle(car.cy_visual_fixed_dir) + car.cy_visual_current_rotation) || get_dist(car, destination) <= 1))
			return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/ensure_traffic_network()
	if(traffic_network_ready)
		return
	index_streets()
	traffic_network_ready = TRUE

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

/datum/controller/subsystem/cyberpunk_city_ai/proc/traffic_near_players(atom/location, list/active_players, distance = traffic_interest_range)
	if(!location || !length(active_players))
		return FALSE
	for(var/mob/living/player as anything in active_players)
		if(player.z == location.z && get_dist(player, location) <= distance)
			return TRUE
	return FALSE

/// Both city maps have a ring road. Use mapped lane markers if present, otherwise
/// take the middle lane of each straight. Reject a broken ring instead of cutting corners.
/datum/controller/subsystem/cyberpunk_city_ai/proc/index_vehicle_lane(list/floor_tiles)
	if(!length(floor_tiles))
		return
	var/turf/first = floor_tiles[1]
	var/west = world.maxx
	var/east = 0
	var/south = world.maxy
	var/north = 0
	var/list/markers = list()
	for(var/obj/effect/cyberpunk_traffic_node/vehicle/node in traffic_nodes)
		if(node.z == first.z)
			markers += get_turf(node)
	for(var/turf/tile as anything in (length(markers) ? markers : floor_tiles))
		west = min(west, tile.x)
		east = max(east, tile.x)
		south = min(south, tile.y)
		north = max(north, tile.y)
	if(east - west < 8 || north - south < 8)
		return
	if(!length(markers))
		var/width = 0
		while(width < 10 && closed_lanes[locate(west + width, round((south + north) / 2), first.z)])
			width++
		var/inset = round(width / 2)
		west += inset
		east -= inset
		north -= inset
		south += inset
	var/list/route = list()
	var/turf/current = locate(west, south, first.z)
	for(var/turf/corner as anything in list(locate(west, north, first.z), locate(east, north, first.z), locate(east, south, first.z), locate(west, south, first.z)))
		while(current != corner)
			if(!current || !closed_lanes[current] || current.density || isgroundlessturf(current))
				return
			var/turf/next = get_step(current, get_dir(current, corner))
			route[current] = next
			current = next
	var/index = 0
	for(var/turf/tile as anything in route)
		lane_next[tile] = route[tile]
		if(length(markers) ? (tile in markers) : !(index++ % 7))
			lane_starts += tile

/// A turning car needs three tiles of headway. At two, the rear corner of its
/// 36x62 body can sweep into a stationary follower and deadlock both. A car already
/// on a crossing clears it, even when the signal changes.
/datum/controller/subsystem/cyberpunk_city_ai/proc/lane_blocked(atom/movable/vehicle, turf/position)
	var/turf/ahead = position
	for(var/i in 1 to 3)
		ahead = lane_next[ahead]
		if(!ahead || ahead.density || isgroundlessturf(ahead))
			return TRUE
		if(i == 3)
			return !!(locate(/obj/vehicle) in ahead) || !!(locate(/obj/effect/cyberpunk_traffic_vehicle) in ahead)
		var/obj/machinery/cyberpunk_traffic_light/light = crossings[ahead]
		if(!QDELETED(light) && !crossings[position])
			if(light.pedestrian_green || light.phase_changing)
				return TRUE
			for(var/turf/tile as anything in light.crossing_tiles)
				if(locate(/mob/living) in tile)
					return TRUE
		for(var/atom/movable/obstacle in ahead)
			if(obstacle != vehicle && (obstacle.density || isliving(obstacle) || istype(obstacle, /obj/effect/cyberpunk_traffic_vehicle)))
				return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_traffic_vehicles(list/active_players)
	for(var/obj/effect/cyberpunk_traffic_vehicle/car in traffic_vehicles.Copy())
		if(!traffic_near_players(car, active_players) || (car.retire_at <= world.time && !traffic_near_players(car, active_players, npc_spawn_min_distance)))
			if(!cyberpunk_staff_turf_watched(get_turf(car)))
				qdel(car)
	if(length(traffic_vehicles) >= max_traffic_vehicles || !length(active_players))
		return
	var/list/candidates = list()
	for(var/turf/start as anything in lane_starts)
		if(crossings[start] || !traffic_near_players(start, active_players) || traffic_near_players(start, active_players, npc_spawn_min_distance))
			continue
		if(!cyberpunk_turf_is_clear_for_city_spawn(start) || lane_blocked(null, start))
			continue
		var/clear = TRUE
		for(var/atom/movable/car as anything in traffic_vehicles)
			if(car.z == start.z && get_dist(car, start) < 5)
				clear = FALSE
				break
		if(clear)
			candidates += start
	if(!length(candidates))
		return
	var/turf/start = pick(candidates)
	if(cyberpunk_staff_turf_watched(start))
		return
	if(city_cars_created < max_city_cars)
		var/obj/vehicle/sealed/car/cyberpunk/standard_car/city/car = new(start)
		if(car.cyb_start_drive())
			city_cars_created++
		else
			qdel(car)
	else
		new /obj/effect/cyberpunk_traffic_vehicle(start)

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_city_population(list/active_players)
	var/list/residents = list()
	var/bystanders = 0
	var/runners = 0
	var/workers = 0
	for(var/mob/living/carbon/human/cyberpunk_npc/npc in GLOB.mob_living_list)
		residents += npc
		if(istype(npc, /mob/living/carbon/human/cyberpunk_npc/bystander))
			bystanders++
		else if(istype(npc, /mob/living/carbon/human/cyberpunk_npc/runner))
			runners++
		else if(istype(npc, /mob/living/carbon/human/cyberpunk_npc/worker))
			workers++
	if(bystanders < max_bystanders)
		add_resident(residents, active_players, /mob/living/carbon/human/cyberpunk_npc/bystander)
	if(runners < max_runners)
		add_resident(residents, active_players, /mob/living/carbon/human/cyberpunk_npc/runner)
	if(workers < max_workers)
		add_resident(residents, active_players, /mob/living/carbon/human/cyberpunk_npc/worker)
	return residents

/datum/controller/subsystem/cyberpunk_city_ai/proc/add_resident(list/residents, list/active_players, npc_type)
	var/turf/spawn_turf = cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/district, active_players, npc_spawn_min_distance, npc_spawn_max_distance)
	if(!spawn_turf)
		spawn_turf = cyberpunk_random_turf_in_area_type(/area/cyberpunk/city/infrastructure/transit_hub, active_players, npc_spawn_min_distance, npc_spawn_max_distance)
	if(spawn_turf && cyb_stopping_place(spawn_turf))
		residents += new npc_type(spawn_turf)

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_city_needs(list/residents)
	for(var/mob/living/carbon/human/cyberpunk_npc/worker/worker in residents)
		if(!can_roam(worker) || worker.cyb_station || worker.cyb_train)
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

/obj/effect/landmark/cyberpunk_city_point/staff
	name = "City staff spawn"
	purpose = "staff"

/proc/cyberpunk_city_staff_enabled()
	var/map_name = SSmapping?.current_map?.map_name
	return map_name == "Cyberpunk Test" || map_name == "Bright City"

/// Check actual camera eyes, including a player looking through a remote camera.
/proc/cyberpunk_staff_turf_watched(turf/target)
	if(!target)
		return FALSE
	for(var/client/viewer as anything in GLOB.clients)
		if(!viewer.mob || isnewplayer(viewer.mob))
			continue
		var/atom/eye = viewer.eye || viewer.mob
		var/turf/eye_turf = get_turf(eye)
		if(!eye_turf)
			continue
		var/list/view_size = getviewsize(viewer.view)
		var/view_radius = max(view_size[1], view_size[2]) / 2
		if(target.z == eye_turf.z && get_dist(eye_turf, target) <= view_radius && (isobserver(viewer.mob) || can_see(eye_turf, target, view_radius)))
			return TRUE
		if(abs(target.z - eye_turf.z) == 1)
			var/turf/target_on_eye_level = locate(target.x, target.y, eye_turf.z)
			var/turf/upper = target.z > eye_turf.z ? target : target_on_eye_level
			if(is_space_or_openspace(upper) && get_dist(eye_turf, target_on_eye_level) <= view_radius && can_see(eye_turf, target_on_eye_level, view_radius))
				return TRUE
	return FALSE

/datum/cyberpunk_city_staff_slot
	var/number
	var/role
	var/corporation_id
	var/npc_type
	var/list/turf/posts
	/// Keep recent stops, including failed approaches, out of the next selection.
	var/list/turf/patrol_stops
	var/turf/patrol_progress
	var/next_look_at = 0
	var/datum/weakref/occupant
	var/replacement_at = 0

/datum/cyberpunk_city_staff_slot/New(new_number, new_role, new_corporation, new_type, list/new_posts)
	number = new_number
	role = new_role
	corporation_id = new_corporation
	npc_type = new_type
	posts = new_posts

/datum/cyberpunk_city_staff_slot/proc/update()
	var/mob/living/carbon/human/cyberpunk_npc/npc = occupant?.resolve()
	if(npc && (npc.stat != DEAD || npc.mind?.key))
		if(npc.stat != DEAD)
			replacement_at = 0
		return
	if(world.time < replacement_at || !length(posts))
		return
	var/count = length(posts)
	for(var/i in 1 to count)
		var/turf/post = posts[1 + (number + i - 2) % count]
		if(!cyberpunk_turf_is_clear_for_city_spawn(post) || cyberpunk_staff_turf_watched(post))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/new_npc = new npc_type(post, corporation_id, src)
		if(npc)
			npc.cyberpunk_staff_slot = null
		occupant = WEAKREF(new_npc)
		new_npc.ai_controller?.set_blackboard_key(BB_CP_STAFF_POST, posts[1 + (number - 1) % count])
		patrol_stops = null
		patrol_progress = null
		if(role == "police")
			// Avoid sending every pair through the station exit on the same tick.
			new_npc.ai_controller?.set_blackboard_key(BB_CP_STAFF_NEXT_PLAN, world.time + round((number - 1) / 2) * (2 SECONDS))
		replacement_at = 0
		return

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_city_staff(list/active_players)
	if(!cyberpunk_city_staff_enabled())
		return
	if(!staff_initialized)
		staff_initialized = TRUE
		RegisterSignal(SSdcs, COMSIG_GLOB_EXPLOSION, PROC_REF(on_city_explosion))
		var/test_map = SSmapping.current_map.map_name == "Cyberpunk Test"
		var/list/corporations = SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()
		for(var/corporation_id in corporations)
			var/area_type = corporate_area_type(corporation_id)
			var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
			var/specialists = corporation.is_small_corporation() ? 1 : (test_map ? 3 : 5)
			var/guards = corporation.is_small_corporation() ? 1 : (test_map ? 2 : 8)
			add_city_staff_slots("specialist", corporation_id, corporate_specialist_type(corporation_id), area_type, specialists)
			add_city_staff_slots("guard", corporation_id, /mob/living/carbon/human/cyberpunk_npc/corporate_guard, area_type, guards)
		index_staff_power_machines()
		add_city_staff_slots("police", null, /mob/living/carbon/human/cyberpunk_npc/security, /area/cyberpunk/city/civic/police, max_security)
	for(var/datum/cyberpunk_city_staff_slot/slot as anything in staff_slots)
		slot.update()
		// Idle controllers can finish a phantom leg but do not plan the next leg.
		if(!length(active_players) || !(slot.role in list("police", "guard")))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/officer = slot.occupant?.resolve()
		var/datum/ai_controller/brain = officer?.ai_controller
		if(!brain || brain.ai_status == AI_STATUS_ON || brain.phantom_body || brain.on_failed_planning_timeout || !brain.able_to_run)
			continue
		if(brain.blackboard[BB_CP_STAFF_DISPATCH_STATUS] == "В очереди" || (!brain.blackboard[BB_CP_CITY_TASK] && cyb_patrol_available(officer, slot.role)))
			brain.cyberpunk_plan_staff_work()
		else if(brain.blackboard[BB_CP_ROUTE_VISIBLE] && brain.blackboard[BB_CP_CITY_TASK])
			brain.reset_ai_status()
	process_city_staff_vacancies(active_players)
	process_city_staff_contracts()
	for(var/datum/weakref/body_ref as anything in staff_remains.Copy())
		var/mob/living/carbon/human/cyberpunk_npc/body = body_ref.resolve()
		if(!body || body.stat != DEAD || body.mind?.key)
			staff_remains -= body_ref
			continue
		if(body.pulledby || !isturf(body.loc) || cyberpunk_staff_turf_watched(get_turf(body)))
			continue
		for(var/obj/item/item as anything in body.get_equipped_items(INCLUDE_HELD | INCLUDE_POCKETS))
			body.dropItemToGround(item, force = TRUE)
		staff_remains -= body_ref
		qdel(body)

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_city_staff_vacancies(list/active_players)
	for(var/corporation_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		if(cyberpunk_reorganized_corporations() && corporation_id != CYBERPUNK_CORP_BENN)
			continue
		var/represented = FALSE
		for(var/mob/living/player as anything in active_players)
			var/datum/job/role = player.mind?.assigned_role
			if(role?.get_cyberpunk_role_class() == "representative" && role.get_cyberpunk_corporation_id() == corporation_id)
				represented = TRUE
				break
		var/datum/cyberpunk_city_staff_slot/slot = staff_vacancies[corporation_id]
		if(represented)
			var/mob/living/carbon/human/cyberpunk_npc/acting = slot?.occupant?.resolve()
			if(acting && acting.stat != DEAD && !acting.client && !acting.mind?.key && !acting.pulledby && !cyberpunk_staff_turf_watched(get_turf(acting)))
				slot.occupant = null
				qdel(acting)
			continue
		if(!slot)
			var/list/turf/posts = list()
			for(var/datum/cyberpunk_city_staff_slot/staff as anything in staff_slots)
				if(staff.role == "specialist" && staff.corporation_id == corporation_id)
					posts = staff.posts
					break
			if(!length(posts))
				continue
			slot = new /datum/cyberpunk_city_staff_slot(1, "acting", corporation_id, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist, posts)
			staff_vacancies[corporation_id] = slot
		slot.update()

/datum/controller/subsystem/cyberpunk_city_ai/proc/add_city_staff_slots(role, corporation_id, npc_type, area_type, count)
	var/list/turf/posts = list()
	var/role_key = corporation_id ? "[role]:[corporation_id]" : role
	for(var/obj/effect/landmark/cyberpunk_city_point/staff/point as anything in city_points["staff"])
		if(point.role_key == role_key)
			posts |= get_turf(point)
	if(!length(posts))
		for(var/area/candidate as anything in GLOB.areas)
			if(!istype(candidate, area_type) && !(role == "police" && istype(candidate, /area/cyberpunk/city/security)))
				continue
			for(var/turf/tile as anything in cyberpunk_area_turfs(candidate))
				if(cyberpunk_turf_is_clear_for_city_spawn(tile))
					posts += tile
		shuffle_inplace(posts)
		if(length(posts) > count * 3)
			posts.Cut(count * 3 + 1)
	if(!length(posts))
		return
	for(var/number in 1 to count)
		var/datum/cyberpunk_city_staff_slot/slot = new(number, role, corporation_id, npc_type, posts)
		staff_slots += slot
		if(role == "police")
			police_slots += slot

/datum/ai_controller/basic_controller/simple/cyberpunk_city/corporate/staff
	can_idle = FALSE
	background_planning = TRUE

/datum/ai_controller/basic_controller/simple/cyberpunk_city/corporate/staff/can_lower_planning_frequency()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	if(npc?.cyberpunk_staff_slot?.role != "specialist")
		return FALSE
	if(blackboard[BB_CP_STAFF_DISPATCH] || blackboard[BB_CP_CONTRACT_REF] || blackboard[BB_CP_THREAT_TARGET] || blackboard[BB_CP_LAW_CASE] || blackboard[BB_CP_ROUTE_VISIBLE] || blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_EMERGENCY_RESPONSE)
		return FALSE
	return ..()

/datum/ai_controller/basic_controller/simple/cyberpunk_city/corporate/staff/get_expected_ai_status()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	if(istype(npc) && npc.cyberpunk_staff_slot && !npc.client && npc.stat == CONSCIOUS && isturf(npc.loc) && able_to_run && !on_failed_planning_timeout)
		// Floor transitions and shifts continue when the players stay on another level.
		return AI_STATUS_ON
	return ..()

/datum/ai_controller/basic_controller/simple/cyberpunk_city/corporate/staff/on_last_client_left_z()
	if(get_expected_ai_status() != AI_STATUS_ON)
		return ..()

/// Keep stair landings and door approaches clear during a long watch.
/proc/cyb_watch_spot(turf/site)
	if(!cyberpunk_turf_is_clear_for_city_spawn(site) || (locate(/obj/structure/stairs) in site) || (locate(/obj/machinery/door) in site))
		return FALSE
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(site, direction)
		if(!neighbor)
			continue
		if((locate(/obj/machinery/door) in neighbor) || (locate(/obj/structure/stairs) in neighbor))
			return FALSE
		if(isgroundlessturf(neighbor) && (locate(/obj/structure/stairs) in GET_TURF_BELOW(neighbor)))
			return FALSE
	return TRUE

/// Sample the home building, including rooms behind doors. Only the chosen
/// destination needs a route. Alternate a local sweep with an adjacent floor.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_next_guard_stop(mob/living/carbon/human/cyberpunk_npc/guard, turf/post)
	var/area/sector = get_area(post)
	var/turf/origin = guard.ai_controller.cyberpunk_city_turf()
	var/datum/cyberpunk_city_staff_slot/slot = guard.cyberpunk_staff_slot
	if(!sector || !origin || !slot || get_cyberpunk_corporate_zone_company(sector) != slot.corporation_id)
		return
	var/list/reserved = list()
	for(var/datum/cyberpunk_city_staff_slot/other as anything in staff_slots)
		if(other == slot || other.role != "guard" || other.corporation_id != slot.corporation_id)
			continue
		var/mob/living/peer = other.occupant?.resolve()
		var/turf/stop = peer?.ai_controller?.blackboard[BB_CP_ROUTE_TARGET]
		if(isturf(stop))
			reserved += stop
	var/turf/best
	var/best_score = -INFINITY
	var/leave_floor = slot.number % 2 == 0
	if(length(slot.patrol_stops) >= 2)
		var/turf/previous_stop = slot.patrol_stops[2]
		leave_floor = previous_stop.z == origin.z
	else if(length(slot.patrol_stops))
		leave_floor = !leave_floor
	// A lobby, offices and the main floor are distinct areas with the same owner.
	var/list/floors = list()
	var/building = corporate_area_type(slot.corporation_id)
	for(var/room_type in typesof(building))
		var/area/room = GLOB.areas_by_type[room_type]
		if(get_cyberpunk_corporate_zone_company(room) == slot.corporation_id && !istype(room, /area/cyberpunk/city/corporate/starlight/staff_mine))
			floors += room.get_zlevel_turf_lists()
	for(var/list/tiles as anything in floors)
		var/turf/sample = tiles[1]
		if(abs(sample.z - origin.z) > 1 && sample.z != post.z)
			continue
		var/start = rand(1, length(tiles))
		var/stride = max(1, round(length(tiles) / 32))
		for(var/index in 0 to min(31, length(tiles) - 1))
			var/turf/site = tiles[1 + (start + index * stride - 1) % length(tiles)]
			if(site.z == origin.z && get_dist(origin, site) < 4)
				continue
			if(!cyb_watch_spot(site) || !site.can_cross_safely(guard) || cyb_terminal_position_owner(site))
				continue
			var/spacing = 8
			for(var/turf/stop as anything in reserved)
				if(stop.z == site.z)
					spacing = min(spacing, get_dist(site, stop))
			if(spacing < 3)
				continue
			var/freshness = 8
			for(var/turf/recent as anything in slot.patrol_stops)
				if(recent.z == site.z)
					freshness = min(freshness, get_dist(recent, site))
			if(!freshness)
				continue
			var/score = spacing + freshness + rand(0, 3)
			if((site.z != origin.z) == leave_floor)
				score += 8
			if(score > best_score)
				best = site
				best_score = score
	return best

/// A police beat uses short street legs. Pair members share the direction, not the destination.
/// Sample a bounded part of the local streets and submit only the chosen leg to pathfinding.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_next_patrol_stop(mob/living/carbon/human/cyberpunk_npc/officer)
	var/datum/cyberpunk_city_staff_slot/staff = officer.cyberpunk_staff_slot
	var/turf/origin = get_turf(officer)
	if(!origin || !staff)
		return
	var/list/other_stops = list()
	for(var/datum/cyberpunk_city_staff_slot/other as anything in police_slots)
		if(other == staff)
			continue
		var/mob/living/carbon/human/cyberpunk_npc/peer = other.occupant?.resolve()
		var/datum/ai_controller/brain = peer?.ai_controller
		if(!brain || peer.client || peer.stat != CONSCIOUS)
			continue
		var/turf/stop = brain.blackboard[BB_CP_ROUTE_TARGET]
		if(!isturf(stop) || stop.z != origin.z)
			continue
		other_stops += stop

	var/turf/best
	var/best_score = -INFINITY
	for(var/probe in 1 to 64)
		var/turf/tile = locate(origin.x + rand(-21, 21), origin.y + rand(-21, 21), origin.z)
		if(!tile || get_dist(origin, tile) < 8)
			continue
		if(!cyb_stopping_place(tile) || !tile.can_cross_safely(officer) || !cyb_watch_spot(tile))
			continue
		var/spacing = 16
		for(var/turf/other_stop as anything in other_stops)
			spacing = min(spacing, get_dist(tile, other_stop))
		if(spacing < 5)
			continue
		var/freshness = 14
		for(var/turf/previous as anything in staff.patrol_stops)
			if(previous.z == tile.z)
				freshness = min(freshness, get_dist(tile, previous))
		if(freshness < 4)
			continue
		var/score = 2 * spacing + freshness + (street_stops[tile] ? 6 : 0) + rand(0, 5)
		if(score > best_score)
			best_score = score
			best = tile
	if(best)
		return best
	// A remote post or a completed escort can leave the unit away from any local street.
	var/list/districts = cyb_patrol_districts()
	// Bright City uses transit concourses and footbridges instead of district pavements.
	var/area/approach = length(districts) ? districts[pick(districts)] : GLOB.areas_by_type[/area/cyberpunk/city/infrastructure/transit_hub]
	return cyb_patrol_sector_stop(approach, origin, other_stops, staff.patrol_stops)

/// Both controllers own one leg. No permanent references to bodies, even when a slot is replaced.
/datum/ai_controller
	var/datum/weakref/cyb_partner
	var/cyb_wing = FALSE
	var/list/turf/cyb_trail
	var/cyb_wait_started = 0

/datum/ai_controller/proc/cyb_pair_with(mob/living/carbon/human/cyberpunk_npc/peer)
	var/datum/ai_controller/wing = peer.ai_controller
	cyb_partner = WEAKREF(peer)
	cyb_wing = FALSE
	cyb_trail = list(get_turf(pawn))
	cyb_wait_started = 0
	wing.cyb_partner = WEAKREF(pawn)
	wing.cyb_wing = TRUE
	wing.cyb_wait_started = 0
	wing.cyb_trail = null

/datum/ai_controller/proc/cyb_walking_partner()
	var/mob/living/carbon/human/cyberpunk_npc/peer = cyb_partner?.resolve()
	var/datum/ai_controller/other = peer?.ai_controller
	if(!other || other.cyb_partner?.resolve() != pawn || peer.client || peer.stat != CONSCIOUS || peer.handcuffed || peer.buckled || peer.pulledby)
		return
	var/task = blackboard[BB_CP_CITY_TASK]
	if(!task || task != other.blackboard[BB_CP_CITY_TASK] || blackboard[BB_CP_LAW_CASE] || other.blackboard[BB_CP_LAW_CASE] || blackboard[BB_CP_THREAT_TARGET] || other.blackboard[BB_CP_THREAT_TARGET])
		return
	if(task == CP_AI_TASK_PATROL || (task == CP_AI_TASK_EMERGENCY_RESPONSE && blackboard[BB_CP_STAFF_DISPATCH] && other.blackboard[BB_CP_STAFF_DISPATCH]))
		return peer

/// A normal pair leaves together. A delayed or interrupted officer can rejoin on the next leg.
/datum/ai_controller/proc/cyb_start_patrol_leg(mob/living/carbon/human/cyberpunk_npc/officer)
	var/datum/cyberpunk_city_staff_slot/staff = officer.cyberpunk_staff_slot
	var/mob/living/carbon/human/cyberpunk_npc/peer
	for(var/datum/cyberpunk_city_staff_slot/other as anything in SScyberpunk_city_ai.police_slots)
		if(other == staff || round((staff.number - 1) / 2) != round((other.number - 1) / 2))
			continue
		peer = other.occupant?.resolve()
		break
	// The last step of a dispatch can finish one scheduler pulse later for the other officer.
	var/list/order = peer?.ai_controller?.blackboard[BB_CP_STAFF_DISPATCH]
	var/datum/weakref/order_peer = order?["partner_ref"]
	if(order_peer?.resolve() == officer && !peer.client && peer.stat == CONSCIOUS)
		set_blackboard_key(BB_CP_STAFF_NEXT_PLAN, world.time + 1 SECONDS)
		return
	if(!cyb_patrol_available(peer))
		peer = null
	else if(peer.ai_controller.blackboard[BB_CP_CITY_TASK])
		// If only one partner has finished, do not send them off on another route.
		set_blackboard_key(BB_CP_STAFF_NEXT_PLAN, world.time + 1 SECONDS)
		return

	var/turf/destination = SScyberpunk_city_ai.cyb_next_patrol_stop(officer)
	if(!destination)
		return
	var/turf/flank
	if(peer)
		flank = cyb_patrol_partner_tile(destination, peer)
		if(!flank)
			return
	cyb_assign_beat(officer, destination)
	if(peer)
		peer.ai_controller.cyb_assign_beat(peer, flank)
		cyb_pair_with(peer)

/datum/cyberpunk_city_staff_slot/proc/track_patrol_stop(turf/origin, turf/destination)
	LAZYINITLIST(patrol_stops)
	patrol_stops.Insert(1, destination)
	if(length(patrol_stops) > 5)
		patrol_stops.Cut(6)
	patrol_progress = origin
	next_look_at = 0

/datum/ai_controller/proc/cyb_assign_beat(mob/living/carbon/human/cyberpunk_npc/officer, turf/destination)
	officer.cyberpunk_staff_slot.track_patrol_stop(get_turf(officer), destination)
	// Travel has its own deadline. The watch starts only after arrival and regrouping.
	cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, destination, null, null, 30 SECONDS)
	set_blackboard_key(BB_CP_STAFF_NEXT_PLAN, world.time + 5 SECONDS)
	set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 1 MINUTES)

/// Existing incident reporting stays active throughout the stop. Only turn the visible body.
/datum/cyberpunk_city_staff_slot/proc/look_around(mob/living/observer)
	if(world.time < next_look_at)
		return
	next_look_at = world.time + rand(5 SECONDS, 9 SECONDS)
	var/side = pick(-90, 90)
	for(var/angle in list(side, -side, 180))
		var/direction = turn(observer.dir, angle)
		var/turf/ahead = get_step(observer, direction)
		if(ahead && !ahead.density && !ahead.opacity)
			observer.setDir(direction)
			return

/// Hold a stop for the other officer. A broken route or a new emergency must release the pair.
/datum/ai_controller/proc/cyb_wait_at_stop()
	var/mob/living/peer = cyb_walking_partner()
	if(!peer)
		return FALSE
	var/datum/ai_controller/other = peer.ai_controller
	if(other.cyberpunk_city_turf() == other.blackboard[BB_CP_ROUTE_TARGET])
		cyb_wait_started = 0
		other.cyb_wait_started = 0
		return FALSE
	if(!cyb_wait_started)
		cyb_wait_started = world.time
	if(world.time >= cyb_wait_started + 10 SECONDS)
		return FALSE
	if(!phantom_body && peer.z == pawn.z)
		pawn.setDir(get_dir(pawn, peer))
	return TRUE

/datum/ai_controller/proc/cyberpunk_plan_staff_work()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	var/datum/cyberpunk_city_staff_slot/staff = npc.cyberpunk_staff_slot
	if(!staff || npc.client || npc.stat != CONSCIOUS || blackboard[BB_CP_THREAT_TARGET] || blackboard[BB_CP_LAW_CASE])
		return
	if(staff.role == "specialist" && istype(npc.loc, /obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining))
		return
	if(staff.role == "specialist" && istype(get_area(npc), /area/cyberpunk/city/corporate/starlight/staff_mine))
		return
	var/datum/cyberpunk_contract/job = blackboard[BB_CP_CONTRACT_REF]
	if(job?.organization_contractor && !job.is_organization_pending(npc))
		cyberpunk_clear_city_task()
	var/datum/cyberpunk_contract/paused = blackboard[BB_CP_STAFF_PAUSED_CONTRACT]
	if(paused && !blackboard[BB_CP_CITY_TASK])
		if(paused.status == CYBERPUNK_CONTRACT_ACCEPTED && paused.schedule_organization_job(npc))
			clear_blackboard_key(BB_CP_STAFF_PAUSED_CONTRACT)
			return
		if(paused.status != CYBERPUNK_CONTRACT_ACCEPTED)
			clear_blackboard_key(BB_CP_STAFF_PAUSED_CONTRACT)
	if(istype(npc.loc, /obj/vehicle/ridden/cyberpunk/avi))
		return
	var/list/order = blackboard[BB_CP_STAFF_DISPATCH]
	if(order && blackboard[BB_CP_STAFF_DISPATCH_STATUS] == "В очереди" && !blackboard[BB_CP_CONTRACT_REF] && !isliving(blackboard[BB_CP_CARGO]))
		var/turf/destination = order["target"]
		if(!destination || destination.is_blocked_turf(exclude_mobs = TRUE))
			cyb_finish_staff_dispatch("Точка недоступна")
			return
		set_blackboard_key(BB_CP_STAFF_DISPATCH_STATUS, "В пути")
		var/message = order["partner"] ? "Приказ принят. Выдвигаемся вдвоём в район «[get_area_name(destination)]»." : "Приказ принят. Выдвигаюсь в район «[get_area_name(destination)]»."
		cyberpunk_staff_activity("dispatch", null)
		if(!order["support"] && !npc.cyb_staff_transmit(message))
			npc.say(message, forced = "cyberpunk dispatch")
		cyberpunk_assign_city_task(CP_AI_TASK_EMERGENCY_RESPONSE, null, destination, null, null, order["command"] == "hold" ? 1 MINUTES : 1 SECONDS)
		set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 2 MINUTES)
		var/datum/weakref/peer_ref = order["partner_ref"]
		var/mob/living/carbon/human/cyberpunk_npc/peer = peer_ref?.resolve()
		if(peer?.ai_controller?.blackboard[BB_CP_STAFF_DISPATCH_STATUS] == "В пути")
			if(order["support"])
				peer.ai_controller.cyb_pair_with(npc)
			else
				cyb_pair_with(peer)
		return
	if(world.time < blackboard[BB_CP_STAFF_NEXT_PLAN])
		return
	set_blackboard_key(BB_CP_STAFF_NEXT_PLAN, world.time + 5 SECONDS)
	var/turf/post = blackboard[BB_CP_STAFF_POST]
	if(cyb_staff_terminal_position && !cyb_staff_terminal_duty_available(npc))
		CancelActions()
		cyberpunk_clear_city_task()
	if(staff.role == "specialist" && cyb_plan_corporate_care(npc, post))
		return
	var/hour = FLOOR(SScyberpunk_round.cyberpunk_round_ingame_minutes / 60, 1)
	var/shift = (hour + staff.number) % 4
	if(staff.role == "specialist")
		shift = (FLOOR(world.time / (5 MINUTES), 1) + staff.number - 1) % 4
		var/previous_shift = blackboard["cp_staff_shift"]
		if(previous_shift != shift)
			if(!blackboard[BB_CP_CONTRACT_REF] && !blackboard[BB_CP_STAFF_DISPATCH] && !blackboard[BB_CP_STAFF_DUTY] && (blackboard[BB_CP_CITY_TASK] in list(CP_AI_TASK_WORK, CP_AI_TASK_PATROL)))
				cyberpunk_clear_city_task()
			set_blackboard_key("cp_staff_shift", shift)
	var/has_task = blackboard[BB_CP_CITY_TASK]
	var/routine_work = has_task == CP_AI_TASK_WORK && !blackboard[BB_CP_STAFF_DUTY] && !blackboard[BB_CP_CONTRACT_REF] && !blackboard[BB_CP_STAFF_DISPATCH]
	if(staff.role == "specialist" && (!has_task || routine_work) && cyb_plan_specialist(npc, shift, post))
		return
	if(has_task == CP_AI_TASK_PATROL && length(staff.patrol_stops) && staff.patrol_stops[1] == blackboard[BB_CP_ROUTE_TARGET] && cyb_patrol_available(npc, staff.role))
		// Allow one planning interval to clear a door, including the first step from the post.
		var/turf/position = cyberpunk_city_turf()
		var/turf/stop = staff.patrol_stops[1]
		if(position == stop || (cyb_wait_started && world.time < cyb_wait_started + 5 SECONDS) || (world.time < cyb_wait_light_until))
			return
		if(staff.patrol_progress != position && (position.z != stop.z || get_dist(position, stop) > 2 || cyberpunk_turf_is_clear_for_city_spawn(stop)))
			staff.patrol_progress = position
			return
		var/mob/living/partner = cyb_walking_partner()
		if(partner && cyb_patrol_available(partner))
			partner.ai_controller.CancelActions()
			partner.ai_controller.cyberpunk_fail_city_task("patrol route blocked")
		CancelActions()
		cyberpunk_fail_city_task("patrol route blocked")
		has_task = null
	if(has_task)
		return
	if((staff.role in list("guard", "police")) && (cyb_plan_staff_recharge(npc, post) || cyb_plan_staff_recover_equipment(npc, post)))
		return
	if(staff.role == "police")
		if(cyb_patrol_available(npc))
			cyb_start_patrol_leg(npc)
		return
	if(staff.role == "guard")
		if(cyb_patrol_available(npc, "guard"))
			var/turf/guard_stop = SScyberpunk_city_ai.cyb_next_guard_stop(npc, post)
			if(guard_stop)
				cyb_assign_beat(npc, guard_stop)
		return
	if(staff.role == "acting")
		if(cyb_assign_staff_terminal(npc, post, working = FALSE))
			cyberpunk_staff_activity("acting", "Дежурный представитель на месте.")
		else if(post && !SScyberpunk_city_ai.cyb_terminal_position_owner(post) && !post.is_blocked_turf(source_atom = npc))
			cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, post, null, null, 2 MINUTES, post)
		return
	if(staff.role == "specialist" && shift == 0 && cyb_assign_staff_terminal(npc, post, working = TRUE))
		return
	if(shift == 3)
		cyberpunk_staff_activity("break", "Возвращаюсь на пост. Короткий перерыв.")
		cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, post, null, null, 30 SECONDS, post)
		return
	var/list/turf/patrol_points = list()
	for(var/turf/tile in view(4, npc))
		if(get_dist(npc, tile) < 3 || (tile in staff.patrol_stops) || !cyb_watch_spot(tile) || !tile.can_cross_safely(npc))
			continue
		patrol_points += tile
	var/turf/destination = length(patrol_points) ? pick(patrol_points) : post
	if(!destination || get_turf(npc) == destination)
		return
	staff.track_patrol_stop(get_turf(npc), destination)
	cyberpunk_staff_activity("rounds", "Проверяю рабочее место.")
	cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, destination, null, null, 10 SECONDS, post)
	set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 45 SECONDS)

/datum/ai_controller/proc/cyb_plan_staff_recover_equipment(mob/living/carbon/human/cyberpunk_npc/npc, turf/post)
	if(world.time < blackboard["cp_staff_cooldown_rearm"])
		return FALSE
	var/melee_type = npc.cyberpunk_staff_slot.role == "police" ? /obj/item/melee/baton/security/cattleprod : /obj/item/melee/baton
	var/list/missing = list(/obj/item/gun/energy/laser, /obj/item/gun/energy/e_gun/advtaser, melee_type)
	for(var/obj/item/item in npc.contents)
		for(var/weapon_type in missing)
			if(istype(item, weapon_type))
				missing -= weapon_type
				break
	if(!length(missing))
		return FALSE
	set_blackboard_key("cp_staff_cooldown_rearm", world.time + 10 SECONDS)
	for(var/obj/item/item in view(5, npc))
		if(!isturf(item.loc) || item.anchored || item.invisibility > npc.see_invisible || (item.item_flags & ABSTRACT) || (item.flags_1 & HOLOGRAM_1))
			continue
		for(var/weapon_type in missing)
			if(!istype(item, weapon_type))
				continue
			cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, item, null, null, 10 SECONDS, post)
			set_blackboard_key(BB_CP_STAFF_DUTY, "recover_weapon")
			return TRUE
	return FALSE

/datum/ai_controller/proc/cyb_plan_staff_recharge(mob/living/carbon/human/cyberpunk_npc/npc, turf/post)
	if(world.time < blackboard["cp_staff_cooldown_recharge"])
		return FALSE
	var/obj/item/weapon = blackboard["cp_staff_recharge_weapon"]
	var/obj/machinery/recharger/charger
	if(istype(weapon?.loc, /obj/machinery/recharger))
		charger = weapon.loc
	else
		weapon = null
		var/lowest_charge = 1
		for(var/obj/item/item in npc.contents)
			var/obj/item/gun/energy/gun = item
			if(istype(gun) ? !gun.can_charge : !istype(item, /obj/item/melee/baton/security))
				continue
			var/obj/item/stock_parts/power_store/cell = item.get_cell()
			if(!cell?.maxcharge || cell.charge / cell.maxcharge >= lowest_charge)
				continue
			lowest_charge = cell.charge / cell.maxcharge
			weapon = item
		if(!weapon)
			clear_blackboard_key("cp_staff_recharge_weapon")
			return FALSE
		var/nearest = INFINITY
		var/area/home = get_area(post)
		for(var/obj/machinery/recharger/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/recharger))
			if(!candidate.is_operational || !candidate.anchored || candidate.panel_open || candidate.charging || !isturf(candidate.loc))
				continue
			if(get_area(candidate) != home && (candidate.z != npc.z || !can_see(npc, candidate, 7)))
				continue
			var/distance = max(abs(npc.x - candidate.x), abs(npc.y - candidate.y)) + 30 * abs(npc.z - candidate.z)
			if(distance < nearest)
				charger = candidate
				nearest = distance
	if(!charger)
		return FALSE
	set_blackboard_key("cp_staff_recharge_weapon", weapon)
	cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, charger, null, null, 2 MINUTES, post)
	set_blackboard_key(BB_CP_STAFF_DUTY, "recharge")
	return TRUE

/datum/ai_controller/proc/cyb_staff_work_recharge(mob/living/carbon/human/cyberpunk_npc/npc, obj/machinery/recharger/charger)
	var/obj/item/weapon = blackboard["cp_staff_recharge_weapon"]
	var/finished = FALSE
	var/finish_at = blackboard[BB_CP_CITY_TASK_FINISH_AT]
	if(!QDELETED(weapon) && !QDELETED(charger) && npc.Adjacent(charger) && charger.IsReachableBy(npc))
		if(charger.charging != weapon && !charger.charging && weapon.loc == npc && charger.is_operational && world.time < finish_at && cyb_staff_ready_weapon(npc, weapon))
			charger.item_interaction(npc, weapon)
			if(charger.charging == weapon)
				cyberpunk_staff_activity("recharge", "Ставлю оружие на зарядку.")
		if(charger.charging == weapon)
			var/obj/item/stock_parts/power_store/cell = weapon.get_cell()
			if(cell && cell.charge < cell.maxcharge && charger.is_operational && world.time < finish_at)
				return AI_BEHAVIOR_DELAY
			var/obj/item/gun/energy/gun = weapon
			if(istype(gun))
				gun.recharge_newshot()
			finished = cell && cell.charge >= cell.maxcharge
			weapon.forceMove(npc)
	clear_blackboard_key("cp_staff_recharge_weapon")
	set_blackboard_key("cp_staff_cooldown_recharge", world.time + 5 SECONDS)
	if(!finished)
		cyberpunk_fail_city_task("Зарядка прервана")
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	cyberpunk_complete_city_task("Зарядка завершена")
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/// Before the four-corporation roster, Benn also staffed the medical department.
/proc/cyb_staff_medical_provider(corporation_id)
	return corporation_id == CYBERPUNK_CORP_MEDICAL || (corporation_id == CYBERPUNK_CORP_BENN && !cyberpunk_reorganized_corporations())

/datum/ai_controller/proc/cyb_can_evacuate_patient(mob/living/carbon/human/patient, datum/cyberpunk_corporation/company)
	if(!company || QDELETED(patient) || patient.stat == DEAD || patient.buckled || patient.pulledby || patient.body_position != LYING_DOWN)
		return FALSE
	return cyberpunk_faction_of(patient) == company.id || company.get_employee(patient) || (company.id == CYBERPUNK_CORP_MEDICAL && company.is_subscribed(patient))

/datum/ai_controller/proc/cyb_plan_corporate_care(mob/living/carbon/human/cyberpunk_npc/npc, turf/post)
	if(npc.client || npc.stat != CONSCIOUS || blackboard[BB_CP_THREAT_TARGET] || blackboard[BB_CP_LAW_CASE] || blackboard[BB_CP_STAFF_DUTY] || blackboard[BB_CP_STAFF_WORK_BUSY] || blackboard[BB_CP_STAFF_DISPATCH] || blackboard[BB_CP_CONTRACT_REF])
		return FALSE
	if(world.time < blackboard["cp_staff_next_care"])
		return FALSE
	set_blackboard_key("cp_staff_next_care", world.time + 20 SECONDS)
	var/company = npc.cyberpunk_corporation_id
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[company]
	var/list/nearby = view(6, npc)
	var/mob/living/carbon/human/evacuee
	var/mob/living/carbon/human/field_patient
	for(var/mob/living/carbon/human/patient in nearby)
		if(patient == npc || patient.buckled || patient.pulledby || patient.stat == DEAD || patient.body_position != LYING_DOWN)
			continue
		var/critical = patient.stat == SOFT_CRIT || patient.stat == HARD_CRIT
		var/treatable = cyb_staff_can_treat(patient)
		if(!critical && !treatable)
			continue
		if(treatable && cyb_staff_medical_provider(company))
			field_patient ||= patient
		if(!cyb_can_evacuate_patient(patient, corporation))
			continue
		evacuee ||= patient
		if(critical)
			evacuee = patient
			break
	if(evacuee && cyb_find_staff_clinic(npc))
		cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, evacuee, null, null, 15 SECONDS, post)
		set_blackboard_key(BB_CP_STAFF_DUTY, "evacuate")
		set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 1 MINUTES)
		return TRUE
	if(field_patient && world.time >= blackboard["cp_staff_cooldown_medicine"])
		cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, field_patient, null, null, 30 SECONDS, post)
		set_blackboard_key(BB_CP_STAFF_DUTY, "medicine")
		return TRUE
	if(world.time < blackboard["cp_staff_cooldown_corporate_repair"])
		return FALSE
	var/atom/fault
	var/nearest_fault = INFINITY
	for(var/obj/machinery/machine in nearby)
		if(!cyb_staff_machine_needs_repair(machine) || cyb_staff_machine_company(machine) != company)
			continue
		var/distance = get_dist(machine, npc)
		if(distance <= 1 && !npc.Adjacent(machine))
			continue
		var/obj/machinery/vending/vendor = machine
		// A fallen vendor can pin someone underneath it. Repair the other equipment afterwards.
		var/priority = distance - (istype(vendor) && vendor.tilted ? 7 : 0)
		if(priority < nearest_fault)
			fault = machine
			nearest_fault = priority
	fault ||= cyb_find_corporate_power_fault(npc)
	if(!fault)
		for(var/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/point as anything in SScyberpunk_city_ai.city_points["staff_infrastructure"])
			if(!QDELETED(point) && get_cyberpunk_corporate_zone_company(get_area(point)) == company && point.needs_repair())
				fault = point
				break
	if(!fault)
		return FALSE
	cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, fault, null, null, 4 MINUTES, post)
	set_blackboard_key(BB_CP_STAFF_DUTY, "corporate_repair")
	set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 4 MINUTES)
	return TRUE

/proc/cyb_staff_machine_company(obj/machinery/machine)
	var/obj/machinery/computer/corporate_terminal/corporate_console = machine
	if(istype(corporate_console))
		return corporate_console.corporation_id
	var/obj/machinery/vending/vendor = machine
	if(istype(vendor) && vendor.cyberpunk_corporate_vendor_id)
		return vendor.cyberpunk_corporate_vendor_id
	var/company = machine.get_cyberpunk_staff_research_company() || get_cyberpunk_corporate_zone_company(get_area(machine))
	if(!company && (istype(machine, /obj/machinery/rnd) || istype(machine, /obj/machinery/mecha_part_fabricator)))
		company = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(machine))
	return company

/proc/cyb_staff_machine_needs_repair(obj/machinery/machine)
	if(istype(machine, /obj/machinery/power/apc) || istype(machine, /obj/machinery/power/smes))
		return cyb_staff_power_needs_repair(machine)
	var/obj/machinery/vending/vendor = machine
	if(istype(vendor) && vendor.tilted && !vendor.throwing)
		return TRUE
	var/obj/machinery/modular_computer/modular_console = machine
	if(istype(modular_console))
		var/obj/item/modular_computer/computer = modular_console.cpu
		if(QDELETED(computer))
			return FALSE
		if(computer.get_integrity() < computer.max_integrity)
			return TRUE
	if(machine.uses_integrity && machine.get_integrity() < machine.max_integrity)
		return TRUE
	return machine.cyberpunk_machine_failure_state || ((machine.machine_stat & BROKEN) && cyb_staff_can_restore_broken(machine))

/proc/cyb_staff_can_restore_broken(obj/machinery/machine)
	return istype(machine, /obj/machinery/computer) || istype(machine, /obj/machinery/modular_computer) || istype(machine, /obj/machinery/rnd)

/proc/cyb_staff_restore_machine(obj/machinery/machine)
	var/obj/machinery/modular_computer/modular_console = machine
	if(istype(modular_console))
		var/obj/item/modular_computer/computer = modular_console.cpu
		if(QDELETED(computer))
			return FALSE
		computer.repair_damage(computer.max_integrity)
		computer.update_appearance()
	if(machine.uses_integrity)
		machine.repair_damage(machine.max_integrity)
	if(machine.cyberpunk_machine_failure_state)
		machine.repair_cyberpunk_machine_wear(machine.cyberpunk_machine_wear_limit)
		if(machine.cyberpunk_machine_wear < machine.cyberpunk_machine_wear_damage_threshold)
			machine.clear_cyberpunk_failure_state()
	if(!machine.cyberpunk_machine_failure_state && (machine.machine_stat & BROKEN) && cyb_staff_can_restore_broken(machine))
		machine.set_machine_stat(machine.machine_stat & ~BROKEN)
	machine.power_change()
	machine.update_appearance()
	return !cyb_staff_machine_needs_repair(machine)

/proc/cyb_staff_power_needs_repair(obj/machinery/power/machine)
	var/obj/machinery/power/apc/apc = machine
	if(istype(apc) && apc.has_electronics && apc.terminal)
		var/cover_removed = apc.opened == APC_COVER_REMOVED
		return (apc.machine_stat & BROKEN) ? cover_removed : (length(apc.wires?.cut_wires) || (!cover_removed && apc.get_integrity() < apc.max_integrity))
	var/obj/machinery/power/smes/smes = machine
	return istype(smes) && smes.terminal && ((smes.machine_stat & BROKEN) || smes.get_integrity() < smes.max_integrity)

/datum/ai_controller/proc/cyb_find_staff_clinic(mob/living/carbon/human/cyberpunk_npc/npc)
	var/obj/effect/landmark/cyberpunk_city_point/best
	var/best_distance = INFINITY
	for(var/obj/effect/landmark/cyberpunk_city_point/clinic as anything in SScyberpunk_city_ai.city_points["staff_clinic"])
		if(QDELETED(clinic) || get_cyberpunk_corporate_zone_company(get_area(clinic)) != npc.cyberpunk_corporation_id)
			continue
		var/distance = abs(clinic.x - npc.x) + abs(clinic.y - npc.y) + 30 * abs(clinic.z - npc.z)
		if(distance < best_distance)
			best_distance = distance
			best = clinic
	return best

/obj/effect/landmark/cyberpunk_city_point/staff_clinic
	purpose = "staff_clinic"

/obj/effect/landmark/cyberpunk_city_point/staff_robotics
	purpose = "staff_robotics"
	var/next_assembly = 0

/datum/ai_controller/proc/cyb_plan_specialist(mob/living/carbon/human/cyberpunk_npc/npc, shift, turf/post)
	var/project_until = blackboard["cp_staff_project_until"]
	if(!project_until || world.time >= project_until)
		if(project_until)
			clear_blackboard_key("cp_staff_project_until")
			set_blackboard_key("cp_staff_next_project", world.time + 5 MINUTES)
			return FALSE
		if(shift == 1 && !blackboard[BB_CP_CITY_TASK] && world.time >= blackboard["cp_staff_cooldown_genetics"] && cyb_staff_medical_provider(npc.cyberpunk_corporation_id))
			var/obj/effect/landmark/cyberpunk_city_point/lab = SScyberpunk_city_ai.find_cyberpunk_city_point("staff_genetics", npc, corporation_id = npc.cyberpunk_corporation_id)
			if(lab)
				cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, lab, null, null, 30 SECONDS, post)
				set_blackboard_key(BB_CP_STAFF_DUTY, "genetics")
				set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 3 MINUTES)
				return TRUE
		var/project_shift = npc.cyberpunk_corporation_id == CYBERPUNK_CORP_STARLIGHT ? FLOOR(world.time / (5 MINUTES), 1) % 4 == 1 : shift == 2
		if(!project_shift || world.time < blackboard["cp_staff_next_project"])
			return FALSE
		set_blackboard_key("cp_staff_project_until", world.time + 15 MINUTES)
	var/atom/workplace
	var/duty
	switch(npc.cyberpunk_corporation_id)
		if(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)
			if(cyb_staff_medical_provider(npc.cyberpunk_corporation_id))
				workplace = SScyberpunk_city_ai.find_cyberpunk_city_point("staff_xenobio", npc, corporation_id = npc.cyberpunk_corporation_id)
				duty = "xenobiology"
			if(!workplace && cyberpunk_reorganized_corporations())
				if(world.time < blackboard["cp_staff_cooldown_research_inspection"])
					return FALSE
				workplace = SScyberpunk_city_ai.find_corporate_research_workplace(npc.cyberpunk_corporation_id, npc.cyberpunk_staff_slot?.number)
				duty = "research_inspection"
		if(CYBERPUNK_CORP_RYAZNOV)
			workplace = SScyberpunk_city_ai.find_cyberpunk_city_point("staff_robotics", npc, corporation_id = npc.cyberpunk_corporation_id)
			duty = "robotics"
		if(CYBERPUNK_CORP_STARLIGHT)
			workplace = cyberpunk_staff_mining_departure()
			duty = "mine_outbound"
		if(CYBERPUNK_CORP_HO_SHI, CYBERPUNK_CORP_BLACKROCK)
			workplace = SScyberpunk_city_ai.find_corporate_research_workplace(npc.cyberpunk_corporation_id)
			duty = "research_inspection"
	if(!workplace)
		clear_blackboard_key("cp_staff_project_until")
		set_blackboard_key("cp_staff_next_project", world.time + 5 MINUTES)
		return FALSE
	if(world.time < blackboard["cp_staff_cooldown_[duty]"])
		return FALSE
	cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, workplace, null, null, 30 SECONDS, post)
	set_blackboard_key(BB_CP_STAFF_DUTY, duty)
	set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 3 MINUTES)
	return TRUE

/datum/controller/subsystem/cyberpunk_city_ai/proc/index_staff_power_machines()
	for(var/power_type in list(/obj/machinery/power/apc, /obj/machinery/power/smes))
		for(var/obj/machinery/power/machine as anything in SSmachines.get_machines_by_type_and_subtypes(power_type))
			var/company = get_cyberpunk_corporate_zone_company(get_area(machine))
			if(!company)
				continue
			var/list/company_machines = staff_power_machines[company]
			if(!company_machines)
				company_machines = list()
				staff_power_machines[company] = company_machines
			company_machines += WEAKREF(machine)

/datum/ai_controller/proc/cyb_find_corporate_power_fault(mob/living/carbon/human/cyberpunk_npc/npc)
	var/obj/machinery/power/nearest
	var/nearest_distance = INFINITY
	var/company = npc.cyberpunk_corporation_id
	for(var/datum/weakref/reference as anything in SScyberpunk_city_ai.staff_power_machines[company])
		var/obj/machinery/power/machine = reference.resolve()
		if(!machine || get_cyberpunk_corporate_zone_company(get_area(machine)) != company)
			continue
		if(!cyb_staff_power_needs_repair(machine))
			continue
		var/distance = max(abs(npc.x - machine.x), abs(npc.y - machine.y)) + 30 * abs(npc.z - machine.z)
		if(distance < nearest_distance)
			nearest = machine
			nearest_distance = distance
	return nearest

/datum/ai_controller/proc/cyb_staff_can_treat(mob/living/carbon/human/patient)
	return !QDELETED(patient) && patient.stat != DEAD && !patient.pulledby && !patient.buckled && patient.body_position == LYING_DOWN && (patient.get_total_bleed_rate() > 0 || patient.get_brute_loss() + patient.get_fire_loss() >= 15)

/datum/ai_controller/proc/cyb_perform_specialist_duty()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	if(phantom_body)
		cyberpunk_materialize_phantom("specialist duty")
	if(blackboard[BB_CP_STAFF_DUTY] == "recharge")
		return cyb_staff_work_recharge(npc, blackboard[BB_CP_ROUTE_TARGET])
	if(blackboard[BB_CP_STAFF_WORK_BUSY])
		return AI_BEHAVIOR_DELAY
	set_blackboard_key(BB_CP_STAFF_WORK_BUSY, TRUE)
	INVOKE_ASYNC(src, PROC_REF(cyb_run_specialist_duty), npc, blackboard[BB_CP_STAFF_DUTY], blackboard[BB_CP_ROUTE_TARGET])
	return AI_BEHAVIOR_DELAY

/datum/ai_controller/proc/cyb_run_specialist_duty(mob/living/carbon/human/cyberpunk_npc/npc, duty, atom/target)
	var/succeeded = FALSE
	if(!QDELETED(npc) && !QDELETED(target) && npc.stat == CONSCIOUS && npc.Adjacent(target) && target.IsReachableBy(npc))
		switch(duty)
			if("recover_weapon")
				succeeded = cyb_staff_ready_weapon(npc, target)
			if("medicine")
				var/mob/living/carbon/human/patient = target
				succeeded = cyb_staff_treat(npc, patient)
			if("evacuate")
				var/mob/living/carbon/human/patient = target
				succeeded = cyb_evacuate_patient(npc, patient)
			if("clinic")
				succeeded = cyb_treat_in_clinic(npc, target)
			if("corporate_repair")
				succeeded = cyb_repair_at_workplace(npc, target)
			if("research_inspection")
				succeeded = cyb_inspect_research_workplace(npc, target)
			if("robotics")
				var/obj/effect/landmark/cyberpunk_city_point/staff_robotics/workshop = target
				succeeded = workshop.assemble_guard(npc)
			if("genetics")
				var/obj/effect/landmark/cyberpunk_city_point/staff_genetics/lab = target
				succeeded = istype(lab) && cyb_staff_medical_provider(npc.cyberpunk_corporation_id) && lab.sequence_sample(npc)
			if("xenobiology")
				var/obj/effect/landmark/cyberpunk_city_point/staff_xenobio/pen = target
				succeeded = istype(pen) && cyb_staff_medical_provider(npc.cyberpunk_corporation_id) && pen.raise_specimen(npc)
			if("power")
				if(istype(target, /obj/machinery/power/apc))
					succeeded = cyb_ryaznov_service_apc(npc, target)
				else if(istype(target, /obj/machinery/power/smes))
					succeeded = cyb_ryaznov_service_smes(npc, target)
			if("network")
				var/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/point = target
				succeeded = point.fix_network(npc)
			if("mine_outbound")
				var/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad/pad = target
				succeeded = pad.board_mining_flight(npc)
	if(QDELETED(src))
		return
	var/cooldown = succeeded ? 2 MINUTES : 30 SECONDS
	if(duty == "medicine")
		cooldown = 15 SECONDS
	else if(duty in list("xenobiology", "robotics"))
		cooldown = 3 MINUTES
	else if(succeeded && (duty in list("power", "network", "corporate_repair")))
		cooldown = 5 SECONDS
	set_blackboard_key("cp_staff_cooldown_[duty]", world.time + cooldown)
	if(blackboard[BB_CP_STAFF_DUTY] == duty && blackboard[BB_CP_ROUTE_TARGET] == target)
		if(succeeded)
			cyberpunk_complete_city_task("Работа выполнена")
		else
			cyberpunk_fail_city_task("Рабочее место недоступно")

/datum/ai_controller/proc/cyb_staff_treat(mob/living/carbon/human/cyberpunk_npc/npc, mob/living/carbon/human/patient)
	if(!cyb_staff_medical_provider(npc.cyberpunk_corporation_id) || !cyb_staff_can_treat(patient))
		return FALSE
	if(!HAS_TRAIT(patient, TRAIT_READY_TO_OPERATE))
		return cyb_provide_first_aid(npc, patient)
	var/obj/item/hemostat/tool = locate() in npc.contents
	if(!tool || !npc.cyberpunk_select_work_hand(tool))
		return FALSE
	if(npc.get_active_held_item() != tool && !npc.put_in_active_hand(tool))
		return FALSE
	cyberpunk_staff_activity("treatment", "Вижу раненого. Начинаю обработку.")
	var/succeeded = FALSE
	for(var/obj/item/bodypart/limb as anything in patient.bodyparts)
		if(QDELETED(patient) || QDELETED(npc) || !npc.Adjacent(patient) || patient.body_position != LYING_DOWN)
			break
		var/list/options = npc.get_available_operations(patient, tool, limb.body_zone)
		for(var/choice as anything in options)
			var/list/entry = options[choice]
			var/datum/surgery_operation/operation = entry[1]
			if(!istype(operation, /datum/surgery_operation/limb/clamp_bleeders) && !istype(operation, /datum/surgery_operation/basic/tend_wounds))
				continue
			var/list/operation_args = entry[3]
			operation_args = operation_args.Copy()
			operation_args[OPERATION_TARGET_ZONE] = limb.body_zone
			succeeded = !!(operation.try_perform(entry[2], npc, tool, operation_args) & ITEM_INTERACT_SUCCESS)
			break
		if(succeeded)
			break
	if(!QDELETED(npc) && !QDELETED(tool) && npc.is_holding(tool))
		npc.temporarilyRemoveItemFromInventory(tool, force = TRUE)
		tool.forceMove(npc)
	return succeeded

/datum/ai_controller/proc/cyb_provide_first_aid(mob/living/carbon/human/cyberpunk_npc/npc, mob/living/carbon/human/patient)
	for(var/obj/item/stack/medical/supply in npc.contents)
		for(var/obj/item/bodypart/limb as anything in patient.bodyparts)
			if(!supply.try_heal_checks(patient, npc, limb.body_zone, silent = TRUE))
				continue
			if(!npc.cyberpunk_select_work_hand(supply) || (npc.get_active_held_item() != supply && !npc.put_in_active_hand(supply)))
				return FALSE
			var/damage_before = patient.get_brute_loss() + patient.get_fire_loss()
			var/bleeding_before = patient.get_total_bleed_rate()
			cyberpunk_staff_activity("treatment", "Вижу раненого. Начинаю обработку.")
			supply.try_heal(patient, npc, limb.body_zone)
			if(!QDELETED(npc) && !QDELETED(supply) && npc.is_holding(supply))
				npc.temporarilyRemoveItemFromInventory(supply, force = TRUE)
				supply.forceMove(npc)
			return !QDELETED(patient) && (patient.get_brute_loss() + patient.get_fire_loss() < damage_before || patient.get_total_bleed_rate() < bleeding_before)
	return FALSE

/datum/ai_controller/proc/cyb_ryaznov_service_apc(mob/living/carbon/human/cyberpunk_npc/npc, obj/machinery/power/apc/apc)
	if(!apc.has_electronics || !apc.terminal)
		return FALSE
	cyberpunk_staff_activity("apc", "Обслуживаю щиток питания.")
	if(apc.machine_stat & BROKEN)
		if(apc.opened != APC_COVER_REMOVED)
			return FALSE
		var/obj/item/wallframe/apc/cover = locate() in npc.contents
		if(!cover)
			var/obj/item/stack/sheet/iron/stock = locate() in npc.contents
			if(!stock?.use(2))
				return FALSE
			cover = new(npc)
		if(!(apc.wallframe_act(npc, cover) & ITEM_INTERACT_SUCCESS))
			return FALSE
		if(!apc.operating)
			apc.toggle_breaker(npc)
		return TRUE
	if(length(apc.wires?.cut_wires))
		var/obj/item/wirecutters/cutters = locate() in npc.contents
		if(cutters?.use_tool(apc, npc, 3 SECONDS) && !QDELETED(apc) && apc.wires)
			var/datum/wires/wires = apc.wires
			for(var/wire in wires.cut_wires.Copy())
				wires.cut(wire, npc)
			return TRUE
		return FALSE
	var/obj/item/weldingtool/welder = locate() in npc.contents
	if(!welder || apc.opened == APC_COVER_REMOVED || apc.get_integrity() >= apc.max_integrity)
		return FALSE
	if(!welder.welding)
		welder.attack_self(npc)
	var/previous_integrity = apc.get_integrity()
	apc.welder_act(npc, welder)
	if(!QDELETED(welder) && welder.welding)
		welder.switched_off()
	return !QDELETED(apc) && apc.get_integrity() > previous_integrity

/datum/ai_controller/proc/cyb_ryaznov_service_smes(mob/living/carbon/human/cyberpunk_npc/npc, obj/machinery/power/smes/smes)
	var/obj/item/weldingtool/welder = locate() in npc.contents
	if(!smes.terminal || !welder)
		return FALSE
	cyberpunk_staff_activity("smes", "Восстанавливаю накопитель энергии.")
	if(!welder.welding)
		welder.attack_self(npc)
	var/welded = welder.use_tool(smes, npc, 4 SECONDS, amount = 1, volume = 50)
	if(!QDELETED(welder) && welder.welding)
		welder.switched_off()
	if(!welded || QDELETED(smes) || !smes.terminal)
		return FALSE
	smes.repair_damage(smes.max_integrity)
	if(smes.machine_stat & BROKEN)
		smes.set_machine_stat(smes.machine_stat & ~BROKEN)
	smes.update_appearance()
	return TRUE

/datum/ai_controller/proc/cyberpunk_staff_activity(activity, phrase)
	if(blackboard[BB_CP_STAFF_ACTIVITY] == activity)
		return
	set_blackboard_key(BB_CP_STAFF_ACTIVITY, activity)
	var/mob/living/actor = pawn
	if(phrase && !phantom_body && cyberpunk_is_observable())
		actor.say(phrase)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_equip_staff()
	var/headset_type
	switch(cyberpunk_corporation_id)
		if(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)
			headset_type = /obj/item/radio/headset/headset_med
			cyberpunk_staff_channel = RADIO_CHANNEL_MEDICAL
		if(CYBERPUNK_CORP_RYAZNOV)
			headset_type = /obj/item/radio/headset/headset_eng
			cyberpunk_staff_channel = RADIO_CHANNEL_ENGINEERING
		if(CYBERPUNK_CORP_STARLIGHT)
			headset_type = /obj/item/radio/headset/headset_cargo
			cyberpunk_staff_channel = RADIO_CHANNEL_SUPPLY
		else
			headset_type = /obj/item/radio/headset/headset_sec
			cyberpunk_staff_channel = RADIO_CHANNEL_SECURITY
	var/obj/item/radio/headset/current_headset = ears
	if(!istype(current_headset) || !current_headset.channels[cyberpunk_staff_channel])
		if(ears)
			dropItemToGround(ears, force = TRUE, silent = TRUE)
		equip_to_slot_or_del(new headset_type(src), ITEM_SLOT_EARS, initial = TRUE)
	if(cyberpunk_staff_slot.role in list("guard", "police"))
		new /obj/item/restraints/handcuffs(src)
		new /obj/item/restraints/handcuffs(src)
		new /obj/item/gun/energy/e_gun/advtaser(src)
		new /obj/item/gun/energy/laser(src)
		if(cyberpunk_staff_slot.role == "guard")
			new /obj/item/melee/baton(src)
		else
			new /obj/item/melee/baton/security/cattleprod/loaded(src)
	if(cyberpunk_staff_slot.role == "specialist")
		if(cyb_staff_medical_provider(cyberpunk_corporation_id))
			new /obj/item/hemostat(src)
			new /obj/item/stack/medical/suture(src, 4)
			new /obj/item/stack/medical/mesh(src, 4)
		// All four HQs assign their own staff to repair power and wiring.
		if(cyberpunk_corporation_id == CYBERPUNK_CORP_RYAZNOV || cyberpunk_reorganized_corporations())
			new /obj/item/weldingtool(src)
			new /obj/item/wirecutters(src)
			new /obj/item/stack/cable_coil(src, 20)
			new /obj/item/stack/sheet/iron(src, 10)
	cyberpunk_staff_last_health = health
	RegisterSignal(src, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(cyberpunk_staff_health_updated))
	RegisterSignal(src, COMSIG_LIVING_DEATH, PROC_REF(cyberpunk_staff_died))

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_staff_health_updated(datum/source)
	SIGNAL_HANDLER
	if(stat != DEAD && health < cyberpunk_staff_last_health)
		cyberpunk_staff_report()
	cyberpunk_staff_last_health = health

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_staff_died(datum/source, gibbed)
	SIGNAL_HANDLER
	ai_controller?.cyb_release_staff_terminal()
	if(!cyberpunk_staff_slot)
		return
	cyberpunk_staff_slot.replacement_at = world.time + 15 MINUTES
	SScyberpunk_city_ai.staff_remains |= WEAKREF(src)
	cyberpunk_staff_report(TRUE)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_staff_report(dead = FALSE)
	if(!dead && world.time < cyberpunk_staff_report_at)
		return
	var/message = dead ? "[real_name] погиб. Последнее местоположение — [get_area_name(src)]." : "[real_name] под атакой, [get_area_name(src)]."
	if(cyb_staff_transmit(message, dead) && !dead)
		cyberpunk_staff_report_at = world.time + 5 MINUTES

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_staff_transmit(message, dead = FALSE)
	var/obj/item/radio/headset/headset = ears
	if(!cyberpunk_staff_slot || !istype(headset) || headset.emped || !headset.is_on() || !headset.channels[cyberpunk_staff_channel])
		return FALSE
	headset.talk_into(dead ? headset : src, message, cyberpunk_staff_channel)
	return TRUE

/datum/controller/subsystem/cyberpunk_city_ai/proc/on_city_explosion(datum/source, turf/epicenter, devastation, heavy, light, elapsed, original_devastation, original_heavy, original_light, atom/cause)
	SIGNAL_HANDLER
	var/obj/item/tank/tank = cause
	var/list/activation = istype(tank) ? tank.cyb_witnessed_radio_activation : null
	if(activation && world.time <= activation["expires"])
		var/datum/weakref/sender = activation["sender"]
		var/mob/living/actor = sender?.resolve()
		var/turf/activation_turf = activation["turf"]
		var/list/hearers = get_hearers_in_view(12, epicenter)
		for(var/datum/weakref/witness_ref as anything in activation["witnesses"])
			var/mob/living/carbon/human/cyberpunk_npc/witness = witness_ref.resolve()
			if(actor && witness?.stat == CONSCIOUS && (witness in hearers))
				witness.ai_controller?.cyb_report_law_case(activation_turf, actor, "взрыв по радиосигналу", 4)
	cyberpunk_city_witness_event("взрыв", epicenter, audible_range = 12)

/proc/cyb_record_radio_activation(mob/living/actor)
	if(!actor || !cyberpunk_city_staff_enabled())
		return null
	var/turf/scene = get_turf(actor)
	if(!scene)
		return null
	var/list/witnesses = list()
	for(var/mob/living/carbon/human/cyberpunk_npc/witness in view(6, scene))
		if(witness != actor && witness.cyberpunk_staff_slot?.role == "police" && witness.stat == CONSCIOUS && !witness.is_blind())
			witnesses += WEAKREF(witness)
	if(!length(witnesses))
		return null
	return list("sender" = WEAKREF(actor), "turf" = scene, "witnesses" = witnesses, "expires" = world.time + 30 SECONDS)

/mob/living/proc/cyb_staff_injured_by(mob/living/attacker, inflicted_injury = TRUE, reason = null)
	var/mob/living/carbon/human/cyberpunk_npc/officer = src
	if(!attacker || attacker == src || !istype(officer) || officer.stat == DEAD || !(officer.cyberpunk_staff_slot?.role in list("guard", "police")))
		return
	if(!cyb_staff_can_detain(officer, attacker) || cyb_security_handles(attacker, officer))
		return
	if(inflicted_injury)
		officer.cyberpunk_staff_report()
	var/mob/living/partner = officer.ai_controller?.cyb_walking_partner()
	if(partner && partner != attacker && partner.z == officer.z)
		partner.ai_controller.cyb_report_law_case(get_turf(attacker), attacker, reason || "нападение на напарника", inflicted_injury ? 4 : 2, officer_injured = inflicted_injury)
	officer.ai_controller?.cyb_report_law_case(get_turf(attacker), attacker, reason || "нападение", inflicted_injury ? 4 : 2, officer_injured = inflicted_injury)

/// A response to the handcuff action or an aimed shot must use the same team rules.
/proc/cyb_staff_can_detain(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/person)
	if(!person || person == officer || QDELETED(person) || person.stat == DEAD)
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/staff = person
	switch(officer.cyberpunk_staff_slot?.role)
		if("police")
			return !(istype(staff, /mob/living/carbon/human/cyberpunk_npc/security) || (person.mind?.assigned_role?.get_cyberpunk_role_class() in list("officer", "special_response")))
		if("guard")
			var/company = officer.cyberpunk_corporation_id
			if(!company)
				return TRUE
			var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[company]
			return !(cyberpunk_faction_of(person) == company || corporation?.get_employee(person))
	return FALSE

/// Staff responding to their recorded suspect may cuff, detain and move them without starting a new incident.
/proc/cyb_security_handles(mob/living/actor, mob/living/suspect)
	var/mob/living/carbon/human/cyberpunk_npc/officer = actor
	if(!istype(officer) || !suspect || !(officer.cyberpunk_staff_slot?.role in list("guard", "police")))
		return FALSE
	var/datum/ai_controller/controller = officer.ai_controller
	var/datum/cyberpunk_law_case/incident = controller?.blackboard[BB_CP_LAW_CASE]
	return (incident?.suspect?.resolve() == suspect && incident.severity > 1 && world.time < incident.expires_at) || (controller?.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_GUARD && controller.blackboard[BB_CP_CARGO] == suspect)

/proc/cyberpunk_faction_of(mob/living/person)
	var/mob/living/carbon/human/cyberpunk_npc/npc = person
	if(istype(npc))
		return npc.cyberpunk_corporation_id
	var/company = person?.mind?.assigned_role?.get_cyberpunk_corporation_id()
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[company]
	if(corporation?.former_employees[corporation.get_employee_key(person)])
		return null
	return company

/// Jurisdiction for an offense. Corporate public areas can still contain protected equipment.
/datum/controller/subsystem/cyberpunk_city_ai
	/// Short-lived radio suppression keys, never strong references to suspects.
	var/list/cyb_recent_alerts = list()
	/// A turf and expiry for each active firing position.
	var/list/cyb_operation_sites = list()

/proc/cyb_receives_security_alert(mob/living/recipient, datum/cyberpunk_corporation/company)
	if(!company)
		return cyb_can_dispatch_staff(recipient, null)
	if(company.reorganized)
		return company.can_represent(recipient) || (company.has_technical_policy_access(recipient, "agent") && company.has_technical_policy_access(recipient, "technical"))
	return cyb_is_corporate_agent(recipient, company.id) || recipient.has_cyberpunk_crypto_exact_access("corp:[company.id]:head")

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_security_alert(turf/scene, reason, corporation_id, mob/living/suspect)
	if(!scene || !cyberpunk_city_staff_enabled())
		return
	var/key = "[corporation_id]|[reason]|[REF(suspect || scene)]"
	if(cyb_recent_alerts[key] > world.time)
		return
	if(length(cyb_recent_alerts) >= 128)
		cyb_recent_alerts.Cut(1, 33)
	cyb_recent_alerts[key] = world.time + 10 SECONDS
	var/datum/cyberpunk_corporation/company
	if(corporation_id)
		company = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		if(!company)
			return
	var/channel = company ? "СБ · [company.name]" : "Городская полиция"
	var/place = get_area_name(scene)
	for(var/mob/living/recipient in GLOB.player_list)
		if(recipient.client && recipient.stat != DEAD && cyb_receives_security_alert(recipient, company))
			recipient.cyberpunk_show_police_dispatch(reason, location_label = place, channel = channel)

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_mark_operation(turf/scene)
	if(!scene)
		return
	var/first = !length(cyb_operation_sites)
	cyb_operation_sites[scene] = world.time + 30 SECONDS
	if(first)
		cyb_refresh_operations()

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_operation_near(turf/position)
	if(!position)
		return FALSE
	var/static/radius = ROUND_UP(max(getviewsize(world.view)) * 1.5)
	for(var/turf/scene as anything in cyb_operation_sites)
		if(scene.z == position.z && get_dist(scene, position) <= radius)
			return TRUE
	return FALSE

/// One shared timer while there is gunfire, regardless of the number of officers.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_refresh_operations()
	for(var/turf/scene as anything in cyb_operation_sites)
		if(!scene || cyb_operation_sites[scene] <= world.time)
			cyb_operation_sites -= scene
	for(var/client/viewer as anything in GLOB.clients)
		var/mob/living/player = viewer.mob
		var/turf/position = istype(player) && player.stat != DEAD ? get_turf(player) : null
		if(cyb_operation_near(position))
			viewer.cyb_show_operation(get_area(position))
		else if(viewer.cyb_operation)
			viewer.cyb_show_operation(null)
	if(length(cyb_operation_sites))
		addtimer(CALLBACK(src, PROC_REF(cyb_refresh_operations)), 1 SECONDS, TIMER_UNIQUE)

/proc/cyb_offense_corporation(atom/location)
	var/area/cyberpunk/district = get_area(location)
	if(istype(district))
		return district.cyberpunk_corporation_id || district.cyberpunk_world_owner

/// A physical offense only identifies the actor to staff who saw the activity. Returns whether police witnessed it.
/proc/cyb_report_witnessed_offense(mob/living/actor, atom/event_location, reason, corporation_id, turf/actor_position, severity = 2, list/witnesses_seen)
	if(QDELETED(actor) || !cyberpunk_city_staff_enabled())
		return
	var/turf/scene = get_turf(event_location)
	actor_position ||= get_turf(actor)
	if(!scene || !actor_position || scene.z != actor_position.z)
		return
	for(var/mob/living/carbon/human/witness in view(7, scene))
		var/mob/living/carbon/human/cyberpunk_npc/npc = witness
		var/datum/cyberpunk_city_staff_slot/staff = istype(npc) ? npc.cyberpunk_staff_slot : null
		if(!witness.client && staff?.role != "police" && staff?.role != "guard")
			continue
		if(witness == actor || witness.stat != CONSCIOUS || witness.is_blind() || witness.see_invisible < actor.invisibility || !can_see(witness, actor_position, 7))
			continue
		var/datum/weakref/witness_ref = witnesses_seen && WEAKREF(witness)
		if(witness_ref && (witness_ref in witnesses_seen))
			continue
		var/at_own_company = corporation_id && cyb_offense_corporation(witness) == corporation_id
		if(!witness.client)
			if(staff?.role != "police" && !(at_own_company && staff?.role == "guard" && staff.corporation_id == corporation_id))
				continue
			if(npc.ai_controller && cyb_staff_can_detain(npc, actor))
				npc.ai_controller?.cyb_report_law_case(scene, actor, reason, severity)
				if(staff.role == "police")
					. = TRUE
				if(witness_ref)
					witnesses_seen += witness_ref
		else
			var/police = witness.has_cyberpunk_crypto_access("city:police")
			if(!police && !(at_own_company && cyb_is_corporate_agent(witness, corporation_id)))
				continue
			to_chat(witness, span_warning("Вы замечаете нарушение. [capitalize(reason)] — [actor.name]."))
			if(police)
				. = TRUE
			if(witness_ref)
				witnesses_seen += witness_ref

/// One report per vehicle hack, even if several officers spot it over time.
/datum/cyberpunk_vehicle_intrusion_watch
	var/next_check = 0
	var/list/witnesses = list()
	var/dispatched = FALSE

/datum/cyberpunk_vehicle_intrusion_watch/proc/check(mob/living/actor, atom/vehicle, reason)
	if(world.time < next_check)
		return
	next_check = world.time + 1 SECONDS
	if(!cyb_report_witnessed_offense(actor, vehicle, reason, witnesses_seen = witnesses) || dispatched)
		return
	dispatched = TRUE
	var/turf/scene = get_turf(vehicle)
	SScyberpunk_city_ai.cyb_security_alert(scene, reason, null, actor)
	for(var/mob/living/carbon/human/cyberpunk_npc/officer in range(12, scene))
		if(officer.cyberpunk_staff_slot?.role == "police" && officer.stat == CONSCIOUS && !officer.client)
			officer.ai_controller?.cyb_report_law_case(scene, null, reason, 2)

/proc/cyb_is_corporate_agent(mob/living/person, corporation_id)
	return corporation_id && person.mind?.assigned_role?.get_cyberpunk_role_class() == "agent" && cyberpunk_faction_of(person) == corporation_id

/mob/living/carbon
	/// Corporation IDs and the expiry of their latest attributable network intrusion.
	var/tmp/list/cyb_network_offense_until

/// Entry point for the cyberspace alarm. Report the endpoint and leave identification to a later sighting.
/proc/cyb_report_network_intrusion(mob/living/source, atom/endpoint)
	var/turf/scene = get_turf(endpoint)
	if(!scene || !cyberpunk_city_staff_enabled())
		return
	var/corporation_id = cyb_offense_corporation(endpoint)
	var/mob/living/carbon/suspect = source
	if(istype(suspect) && corporation_id)
		LAZYSET(suspect.cyb_network_offense_until, corporation_id, world.time + 2 MINUTES)
	SScyberpunk_city_ai.cyb_security_alert(scene, "Сетевой взлом")
	if(corporation_id)
		SScyberpunk_city_ai.cyb_security_alert(scene, "Сетевой взлом", corporation_id)
	for(var/mob/living/carbon/human/cyberpunk_npc/officer in range(7, scene))
		if(officer.cyberpunk_staff_slot?.role == "police" && officer.stat == CONSCIOUS && !officer.client)
			officer.ai_controller?.cyb_report_law_case(scene, null, "сетевая тревога", 2)

// One witness scan per identical gun burst in a tick. Hits are separate events.
/mob/living/var/tmp/list/cyb_last_gunshot

/proc/cyberpunk_city_witness_event(reason, atom/event_location, mob/living/actor, mob/living/victim, audible_range = 0, severity = 2, wounded = FALSE)
	// A later, unwitnessed attack must never be attributed to an earlier suspect.
	if(wounded && victim)
		victim.cyb_injury = null
	if(!cyberpunk_city_staff_enabled())
		return
	var/turf/scene = get_turf(event_location)
	if(!scene || (actor == victim && !audible_range) || cyb_security_handles(actor, victim))
		return
	if(actor && reason == "выстрел" && audible_range)
		var/list/last = actor.cyb_last_gunshot
		var/victim_id = victim ? REF(victim) : null
		if(last && last[1] == world.time && last[2] == scene && last[3] == victim_id && last[4] == audible_range && last[5] == severity)
			return
		actor.cyb_last_gunshot = list(world.time, scene, victim_id, audible_range, severity)
	var/mob/living/carbon/human/cyberpunk_npc/hurt_staff = victim
	if(istype(hurt_staff) && reason == "нападение")
		hurt_staff.cyberpunk_staff_report()
		var/datum/ai_controller/basic_controller/simple/cyberpunk_city/civilian = hurt_staff.ai_controller
		if(hurt_staff.pulledby && !hurt_staff.client && actor && istype(civilian) && !civilian.cyberpunk_has_capability(CP_AI_CAP_COMBAT))
			civilian.cyb_escort_attack_until = world.time + 12 SECONDS
			civilian.set_blackboard_key(BB_CP_PANIC_UNTIL, civilian.cyb_escort_attack_until)
			civilian.set_blackboard_key(BB_BASIC_MOB_FLEE_TARGET, actor)
			civilian.cyberpunk_interrupt_schedule()
			civilian.reset_ai_status()
		else if(hurt_staff.cyb_street_role == "unstable" && actor && hurt_staff.cyb_street_available() && world.time >= hurt_staff.cyb_street_action_at)
			hurt_staff.cyb_street_action_at = world.time + 5 MINUTES
			hurt_staff.adjust_jitter(5 SECONDS)
			if(prob(25))
				hurt_staff.trigger_cyberpsychosis()
		else if(ismob(actor) && !hurt_staff.cyberpunk_staff_slot && prob(25) && hurt_staff.Adjacent(actor))
			hurt_staff.ai_controller?.cyberpunk_report_threat(actor, 1, "self defense")
	var/victim_faction = cyberpunk_faction_of(victim)
	var/list/listeners = audible_range ? get_hearers_in_view(audible_range, scene) : null
	for(var/mob/living/carbon/human/cyberpunk_npc/witness in range(max(7, audible_range), scene))
		if(witness == actor || witness.stat != CONSCIOUS || witness.client || !witness.ai_controller || witness.z != scene.z)
			continue
		var/datum/cyberpunk_city_staff_slot/staff = witness.cyberpunk_staff_slot
		if(!staff || (staff.role in list("specialist", "acting")))
			if(witness.cyb_street_role == "informant" || witness.cyb_street_role == "streamer")
				witness.cyb_witness_street_event(scene, reason)
			if(!audible_range)
				continue
			var/datum/ai_controller/brain = witness.ai_controller
			var/previous_panic = brain.blackboard[BB_CP_PANIC_UNTIL]
			var/atom/previous_threat = brain.blackboard[BB_BASIC_MOB_FLEE_TARGET]
			// Choose the nearest perceived danger during a volley, not the last shooter processed.
			if(previous_panic == world.time + 12 SECONDS && previous_threat?.z == witness.z && get_dist(witness, previous_threat) <= get_dist(witness, scene))
				continue
			if(!(witness in listeners) && (witness.is_blind() || !can_see(witness, scene, 7)))
				continue
			brain.set_blackboard_key(BB_CP_PANIC_UNTIL, world.time + 12 SECONDS)
			if(previous_threat != scene)
				brain.set_blackboard_key(BB_BASIC_MOB_FLEE_TARGET, scene)
			if(!previous_threat || previous_panic <= world.time || brain.on_failed_planning_timeout)
				brain.on_failed_planning_timeout = FALSE
				brain.reset_ai_status()
			continue
		if(actor && !cyb_staff_can_detain(witness, actor))
			continue
		if(staff.role == "guard" && victim_faction != staff.corporation_id && cyb_offense_corporation(scene) != staff.corporation_id)
			continue
		var/visible_scene = !witness.is_blind() && can_see(witness, scene, 7)
		if(!visible_scene && !(witness in listeners))
			continue
		var/visible_actor = visible_scene && actor && actor.z == witness.z && witness.see_invisible >= actor.invisibility && (actor == event_location || can_see(witness, actor, 7))
		if(visible_actor && victim && reason == "нападение")
			witness.ai_controller.override_blackboard_key("cp_staff_last_assault", list("attacker" = WEAKREF(actor), "victim" = WEAKREF(victim), "expires" = world.time + 1 MINUTES))
			if(wounded && staff.role == "police" && ishuman(victim) && ishuman(actor))
				victim.cyb_record_injury(actor, witness)
		witness.ai_controller.cyb_report_law_case(scene, visible_actor ? actor : null, reason, severity)

/datum/cyberpunk_law_case
	var/turf/last_seen
	var/last_seen_at
	var/datum/weakref/suspect
	var/datum/weakref/officer_ref
	var/reason
	var/severity
	var/expires_at
	var/surrender_at
	var/pursuit_started_at
	var/next_cuff_at = 0
	var/next_melee_at = 0
	var/next_flank_at = 0
	var/turf/firing_position
	var/static/list/reserved_positions = list()
	var/failed_cuffs = 0
	var/officer_injured = FALSE
	var/cuffing = FALSE
	var/datum/weakref/weapon_rejected
	var/datum/weakref/weapon_unusable
	var/weapon_search_deadline
	var/datum/weakref/weapon_search_target
	var/list/z_edge
	var/list/rejected_z_edges
	var/z_follow_until = 0
	var/next_z_route_at = 0

/datum/cyberpunk_law_case/Destroy()
	release_position()
	return ..()

/datum/cyberpunk_law_case/proc/release_position()
	if(firing_position && reserved_positions[firing_position] == src)
		reserved_positions -= firing_position
	firing_position = null

/datum/cyberpunk_law_case/proc/observe(turf/location)
	last_seen = location
	last_seen_at = world.time

/// Keep the last known position long enough to take a physical route between floors.
/datum/cyberpunk_law_case/proc/begin_z_follow()
	z_follow_until = world.time + 20 SECONDS
	expires_at = max(expires_at, z_follow_until)
	z_edge = null
	rejected_z_edges = null
	next_z_route_at = 0

/datum/cyberpunk_law_case/proc/track_z_changes(datum/ai_controller/controller, mob/living/person)
	officer_ref = WEAKREF(controller.pawn)
	RegisterSignal(controller, COMSIG_QDELETING, PROC_REF(on_controller_deleted))
	if(person)
		RegisterSignal(person, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_suspect_z_changed))

/datum/cyberpunk_law_case/proc/on_controller_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/cyberpunk_law_case/proc/on_suspect_z_changed(mob/living/source, turf/old_turf, turf/new_turf)
	SIGNAL_HANDLER
	if(severity < 2 || world.time >= expires_at || !old_turf || !new_turf || old_turf.z == new_turf.z || !(new_turf.z in SSmapping.get_connected_levels(old_turf)))
		return
	var/mob/living/carbon/human/cyberpunk_npc/officer = officer_ref?.resolve()
	var/datum/ai_controller/controller = officer?.ai_controller
	if(controller?.blackboard[BB_CP_LAW_CASE] != src || officer.stat == DEAD || officer.client)
		return
	var/witnessed = officer.stat == CONSCIOUS && officer.z == old_turf.z && !officer.is_blind() && can_see(officer, old_turf, 7)
	var/recent_contact = last_seen?.z == old_turf.z && world.time <= last_seen_at + 4 SECONDS && get_dist(last_seen, old_turf) <= 2
	if(!witnessed && !recent_contact)
		return
	observe(new_turf)
	begin_z_follow()
	controller.reset_ai_status()

/datum/cyberpunk_law_case/proc/can_detain(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/person)
	if(QDELETED(src) || QDELETED(officer) || !cyb_staff_can_detain(officer, person))
		return FALSE
	if(reason != "вторжение" || officer.cyberpunk_staff_slot?.role != "guard")
		return TRUE
	return !!cyb_visit_violation(person, officer.cyberpunk_corporation_id)

/datum/ai_controller/proc/cyb_report_law_case(turf/scene, mob/living/suspect, reason, severity, officer_injured = FALSE)
	var/datum/cyberpunk_law_case/current = blackboard[BB_CP_LAW_CASE]
	if(current && current.suspect?.resolve() == suspect && world.time < current.expires_at && (current.reason == reason || officer_injured))
		var/changed_floor = scene?.z != current.last_seen?.z
		current.observe(scene)
		current.officer_injured ||= officer_injured
		current.severity = max(current.severity, severity)
		if(scene && suspect && current.severity >= 2 && scene.z != pawn?.z && (changed_floor || world.time >= current.z_follow_until))
			current.begin_z_follow()
			reset_ai_status()
		return
	if(current && world.time < current.expires_at && !officer_injured)
		// Let a positive identification supersede an anonymous sound at the same priority.
		if(current.severity > severity || (current.severity == severity && (!suspect || current.suspect?.resolve())))
			return
	qdel(current)
	current = new
	current.observe(scene)
	current.suspect = WEAKREF(suspect)
	if(suspect && reason)
		LAZYOR(suspect.cp13_witnessed_offenses, reason)
	current.reason = reason
	current.severity = severity
	current.officer_injured = officer_injured
	current.pursuit_started_at = world.time
	current.expires_at = world.time + 1 MINUTES
	set_blackboard_key(BB_CP_LAW_CASE, current)
	current.track_z_changes(src, suspect)
	if(scene && scene.z != pawn?.z && suspect && severity >= 2)
		current.begin_z_follow()
	if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_EMERGENCY_RESPONSE && blackboard[BB_CP_STAFF_DISPATCH])
		cyb_finish_staff_dispatch("Прерван происшествием")
		cyberpunk_clear_city_task()
	else if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_PATROL && !blackboard[BB_CP_CONTRACT_REF] && !blackboard[BB_CP_STAFF_DISPATCH])
		// Release the route, partner and observation deadline when responding.
		cyberpunk_clear_city_task()
		clear_blackboard_key(BB_CP_STAFF_NEXT_PLAN)
	if(suspect && severity >= 2)
		var/mob/living/carbon/human/cyberpunk_npc/responder = pawn
		var/datum/cyberpunk_city_staff_slot/staff = istype(responder) ? responder.cyberpunk_staff_slot : null
		if(staff?.role == "police")
			SScyberpunk_city_ai.cyb_security_alert(scene, reason, null, suspect)
		else if(staff?.role == "guard" && staff.corporation_id)
			SScyberpunk_city_ai.cyb_security_alert(scene, reason, staff.corporation_id, suspect)
		on_failed_planning_timeout = FALSE
	reset_ai_status()
	// Wake only responders to a new incident, outside the attack/shot call stack.
	if(suspect && severity >= 2 && ai_status == AI_STATUS_ON)
		addtimer(CALLBACK(src, PROC_REF(cyb_react_to_incident)), 1, TIMER_UNIQUE)

/datum/ai_controller/proc/cyb_react_to_incident()
	var/mob/living/carbon/human/cyberpunk_npc/officer = pawn
	if(!istype(officer) || officer.client || officer.stat != CONSCIOUS || !blackboard[BB_CP_LAW_CASE] || ai_status != AI_STATUS_ON || !able_to_run || !able_to_plan)
		return
	SelectBehaviors(0.1)

/datum/ai_controller/proc/cyb_clear_law_case()
	var/datum/cyberpunk_law_case/current = blackboard[BB_CP_LAW_CASE]
	var/had_z_follow = current?.z_follow_until
	clear_blackboard_key(BB_CP_LAW_CASE)
	clear_blackboard_key(BB_CP_THREAT_TARGET)
	clear_blackboard_key(BB_CP_THREAT_LEVEL)
	qdel(current)
	if(had_z_follow)
		reset_ai_status()

/// Cuffing clears the pursuit case. The escort still needs physical movement
/// until handoff, including when the only witness stays on the floor above.
/datum/ai_controller/basic_controller/simple/cyberpunk_city/security/proc/cyb_needs_active_response()
	var/datum/cyberpunk_law_case/current = blackboard[BB_CP_LAW_CASE]
	if(!current || world.time >= current.z_follow_until)
		var/mob/living/detainee = blackboard[BB_CP_CARGO]
		if(blackboard[BB_CP_CITY_TASK] != CP_AI_TASK_GUARD || !istype(detainee) || QDELETED(detainee))
			return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/officer = pawn
	return istype(officer) && officer.stat == CONSCIOUS && !officer.client && isturf(officer.loc) && able_to_run && !on_failed_planning_timeout

/// The normal pursuit leash cancels a long street route on every physical step.
/// Only fixed waypoints are exempt. A moving suspect still uses normal combat rules.
/datum/ai_controller/basic_controller/simple/cyberpunk_city/check_target_max_distance()
	if(isturf(current_movement_target))
		if(current_movement_target == blackboard[BB_CP_ARRIVAL_EXIT] || current_movement_target == blackboard[BB_CP_ROUTE_Z_TRANSITION])
			return
		if(current_movement_target == blackboard[BB_CP_ROUTE_TARGET] && (blackboard[BB_CP_CITY_TASK] in list(CP_AI_TASK_PATROL, CP_AI_TASK_CITY_SCHEDULE, CP_AI_TASK_EMERGENCY_RESPONSE, CP_AI_TASK_GUARD)))
			return
	return ..()

/datum/ai_controller/basic_controller/simple/cyberpunk_city/security/get_expected_ai_status()
	if(cyb_needs_active_response())
		return AI_STATUS_ON
	return ..()

/datum/ai_controller/basic_controller/simple/cyberpunk_city/security/on_last_client_left_z()
	if(!cyb_needs_active_response())
		return ..()

/datum/ai_controller/basic_controller/simple/cyberpunk_city/security/should_idle()
	return !cyb_needs_active_response() && ..()

/datum/ai_controller/basic_controller/simple/cyberpunk_city/security/on_changed_z_level(atom/source, turf/old_turf, turf/new_turf, same_z_layer, notify_contents)
	var/datum/cyberpunk_law_case/current = blackboard[BB_CP_LAW_CASE]
	if(current?.severity >= 2 && world.time < current.expires_at && current.suspect?.resolve() && old_turf && new_turf && current.last_seen?.z == old_turf.z && new_turf.z != old_turf.z)
		current.begin_z_follow()
	return ..()

/datum/ai_controller/proc/cyb_staff_watch(mob/living/carbon/human/cyberpunk_npc/officer)
	if(world.time < blackboard["cp_staff_next_watch"])
		return
	set_blackboard_key("cp_staff_next_watch", world.time + 3 SECONDS)
	if(officer.is_blind() || phantom_body)
		return
	if(officer.cyberpunk_staff_slot.role == "police")
		var/turf/handoff = cyberpunk_find_security_delivery_turf(officer, TRUE)
		if(handoff && handoff.z == officer.z && get_dist(officer, handoff) <= 6 && can_see(officer, handoff, 6))
			for(var/mob/living/carbon/detainee in handoff)
				if(detainee.handcuffed && !detainee.pulledby && cyb_staff_can_detain(officer, detainee))
					cyb_report_law_case(handoff, detainee, "передача задержанного", 3)
					return
	for(var/mob/living/carbon/human/person in view(6, officer))
		if(!cyb_staff_can_detain(officer, person) || person.handcuffed || cyb_security_handles(person, person.pulling))
			continue
		var/turf/position = get_turf(person)
		if(officer.cyberpunk_staff_slot.role == "guard")
			var/corp = officer.cyberpunk_corporation_id
			if(corp && person.cyb_network_offense_until?[corp] > world.time && cyb_offense_corporation(person) == corp)
				cyb_report_law_case(position, person, "сетевой взлом корпорации", 3)
				return
			var/violation = cyb_visit_violation(person, corp)
			if(violation)
				if(person.invisibility > officer.see_invisible || (person.stealth_mode && prob(clamp(100 * person.chameleon / STEALTH_CHAMELEON_MAX, 0, 100))))
					continue
				if(violation != "secure" && !person.cyb_ignored_warning(officer, violation))
					continue
				cyb_report_law_case(position, person, "вторжение", 2)
				return
			if(person.cyb_warned_by == corp)
				person.cyb_warned_by = null
			continue
		var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(person)
		if(record?.wanted_status == WANTED_ARREST && (person.get_id_name() == record.name || person.get_face_name() == record.name))
			cyb_report_law_case(position, person, "действующий ордер", 3)
			return
		if(cyb_sees_contraband(person))
			cyb_report_law_case(position, person, "контрабанда на виду", 2)
			return
		var/mob/living/carbon/patient = person.pulling
		if(!istype(patient) || !isturf(patient.loc) || patient.body_position != LYING_DOWN || patient.get_total_bleed_rate() <= 0)
			continue
		if(cyb_staff_medical_provider(get_cyberpunk_corporate_zone_company(get_area(patient))) || person.mind?.assigned_role?.departments_bitflags & DEPARTMENT_BITFLAG_MEDICAL)
			continue
		var/list/last_assault = blackboard["cp_staff_last_assault"]
		var/datum/weakref/assailant = last_assault?["attacker"]
		var/datum/weakref/assault_victim = last_assault?["victim"]
		var/confirmed = last_assault && world.time < last_assault["expires"] && assailant?.resolve() == person && assault_victim?.resolve() == patient
		cyb_report_law_case(position, person, confirmed ? "нападение и волочение раненого" : "волочение раненого", confirmed ? 4 : 1)
		return

/proc/cyb_sees_contraband(mob/living/carbon/human/person)
	var/static/list/contraband_cache = list()
	var/list/visible_items = person.held_items.Copy()
	visible_items += list(person.wear_suit, person.head, person.wear_mask, person.belt, person.back, person.wear_shoulder_l, person.wear_shoulder_r, person.glasses, person.gloves, person.shoes)
	if(!(person.wear_suit?.flags_inv & HIDEJUMPSUIT))
		visible_items += list(person.w_uniform, person.wear_pants)
	for(var/obj/item/item as anything in visible_items)
		if(!item)
			continue
		if(HAS_TRAIT(item, TRAIT_CONTRABAND))
			return TRUE
		if(!SStraitor?.initialized)
			continue
		if(isnull(contraband_cache[item.type]))
			contraband_cache[item.type] = item.is_contraband()
		if(contraband_cache[item.type])
			return TRUE
	return FALSE

/datum/ai_controller/proc/cyb_plan_law_response(mob/living/carbon/human/cyberpunk_npc/officer)
	if(officer.stat != CONSCIOUS || officer.client || !(officer.cyberpunk_staff_slot?.role in list("guard", "police")))
		return FALSE
	if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_GUARD && isliving(blackboard[BB_CP_CARGO]))
		return FALSE
	if(!blackboard[BB_CP_LAW_CASE] && world.time >= blackboard["cp_staff_next_watch"])
		cyb_staff_watch(officer)
	var/datum/cyberpunk_law_case/current = blackboard[BB_CP_LAW_CASE]
	if(!current)
		return FALSE
	var/mob/living/carbon/suspect = current.suspect?.resolve()
	if(world.time >= current.expires_at || (suspect && !current.can_detain(officer, suspect)))
		cyb_clear_law_case()
		return FALSE
	var/turf/officer_turf = get_turf(officer)
	if(!officer_turf || !current.last_seen)
		cyb_clear_law_case()
		return FALSE
	if(phantom_body)
		cyberpunk_materialize_phantom("law incident")
	if(current.last_seen.z != officer_turf.z)
		if(world.time >= current.z_follow_until)
			cyb_clear_law_case()
			return FALSE
		return cyb_plan_law_z_pursuit(current, officer_turf)
	current.z_edge = null
	var/obj/vehicle/sealed/car/cyberpunk/suspect_car = suspect?.loc
	if((current.reason in list("угон транспорта", "наезд на пешехода")) && istype(suspect_car) && suspect_car.z == officer_turf.z && !officer.is_blind() && can_see(officer, suspect_car, 7))
		current.observe(get_turf(suspect_car))
		if(!current.surrender_at)
			current.surrender_at = world.time
			if(world.time >= suspect.cyb_next_police_order)
				suspect.cyb_next_police_order = world.time + 3 SECONDS
				officer.say("Полиция. Остановите машину и выйдите из салона.")
		if(!officer.Adjacent(suspect_car))
			set_blackboard_key(BB_CP_THREAT_TARGET, suspect_car)
			queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent, BB_CP_THREAT_TARGET)
		return TRUE
	if(!istype(suspect) || suspect.z != officer_turf.z || officer.is_blind() || !can_see(officer, suspect, 7))
		if(get_dist(officer, current.last_seen) <= 1)
			if(world.time < current.z_follow_until)
				return TRUE
			cyberpunk_staff_activity("investigate", "Осматриваю место происшествия.")
			cyb_clear_law_case()
			return FALSE
		set_blackboard_key(BB_CP_THREAT_TARGET, current.last_seen)
		queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent, BB_CP_THREAT_TARGET)
		return TRUE
	current.observe(get_turf(suspect))
	if(current.severity == 1)
		if(get_dist(officer, suspect) <= 2)
			officer.say("Остановитесь. Требуется помощь раненому? Куда его несёте?")
			set_blackboard_key("cp_staff_next_watch", world.time + 20 SECONDS)
			cyb_clear_law_case()
			return FALSE
		set_blackboard_key(BB_CP_THREAT_TARGET, suspect)
		queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent, BB_CP_THREAT_TARGET)
		return TRUE
	if(suspect.handcuffed)
		if(cyb_security_handles(suspect.pulledby, suspect) && suspect.pulledby != officer)
			cyb_clear_law_case()
			return FALSE
		var/turf/custody = cyberpunk_find_security_delivery_turf(officer, officer.cyberpunk_staff_slot.role == "guard")
		if(!custody || get_turf(suspect) == custody || (officer.cyberpunk_staff_slot.role == "guard" && cyberpunk_is_police_custody_area(suspect)))
			cyb_clear_law_case()
			return FALSE
		if(!officer.Adjacent(suspect))
			set_blackboard_key(BB_CP_THREAT_TARGET, suspect)
			queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent, BB_CP_THREAT_TARGET)
			return TRUE
		cyb_begin_staff_escort(officer, suspect, custody)
		return FALSE
	var/mob/living/cuffing_officer = suspect.cyb_cuffing_officer?.resolve()
	if(cuffing_officer && cuffing_officer != officer)
		current.release_position()
		queue_behavior(/datum/ai_behavior/cyberpunk_staff_hold_fire)
		return TRUE
	if(!current.surrender_at)
		current.surrender_at = world.time
		if(world.time >= suspect.cyb_next_police_order)
			suspect.cyb_next_police_order = world.time + 3 SECONDS
			officer.say("Стойте. Опустите оружие.")
	var/needs_force = cyb_staff_standing_threat(suspect) && (current.officer_injured || cyb_law_needs_stun(current))
	var/obj/item/weapon
	if(needs_force && (!current.cuffing || current.officer_injured))
		weapon = cyb_staff_find_weapon(officer, current)
		if(weapon && isturf(weapon.loc) && !officer.Adjacent(weapon))
			set_blackboard_key(BB_CP_THREAT_TARGET, weapon)
			queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent, BB_CP_THREAT_TARGET)
			return TRUE
	if(isgun(weapon) && !cyb_staff_clear_firing_line(officer, suspect))
		var/turf/position = current.find_firing_position(officer, suspect)
		if(position)
			set_blackboard_key(BB_CP_THREAT_TARGET, position)
			queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/firing_position, BB_CP_THREAT_TARGET)
		else
			queue_behavior(/datum/ai_behavior/cyberpunk_staff_hold_fire)
		return TRUE
	current.release_position()
	set_blackboard_key(BB_CP_THREAT_TARGET, suspect)
	if(officer.Adjacent(suspect) || (needs_force && isgun(weapon)))
		queue_behavior(/datum/ai_behavior/cyberpunk_staff_detain, current, weapon)
	else
		queue_behavior(/datum/ai_behavior/travel_towards/cyberpunk_city/adjacent, BB_CP_THREAT_TARGET)
	return TRUE

/// Stepping into the opening triggers zFall before cyberpunk_walk_z_edge can move the pair.
/// Match stair_ascend only for the assigned prisoner on the planned downward flight.
/mob/living/carbon/human/cyberpunk_npc/zMove(dir, turf/target, z_move_flags = ZMOVE_FLIGHT_FLAGS)
	if(!client && cyberpunk_staff_slot && pulling && ai_controller?.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_GUARD)
		var/mob/living/carbon/detainee = pulling
		var/list/edge = ai_controller.blackboard[BB_CP_ROUTE_Z_EDGE]
		if(istype(detainee) && detainee.handcuffed && detainee == ai_controller.blackboard[BB_CP_CARGO] && edge && !edge["up"] && edge["entry"] == loc && edge["exit"] == target && istype(edge["link"], /obj/structure/stairs/cyberpunk_auto))
			z_move_flags |= ZMOVE_INCLUDE_PULLED
	return ..(dir, target, z_move_flags)

/datum/ai_controller/proc/cyb_begin_staff_escort(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/detainee, turf/custody)
	if(!custody || !detainee.handcuffed || !cyb_staff_can_detain(officer, detainee) || !officer.Adjacent(detainee))
		return FALSE
	if(cyb_security_handles(detainee.pulledby, detainee) && detainee.pulledby != officer)
		return FALSE
	if(officer.pulling != detainee)
		officer.start_pulling(detainee, supress_message = TRUE)
	if(officer.pulling != detainee)
		return FALSE
	// The approach may have been a sprint. Bumping a door at that speed knocks
	// the escort down and releases the prisoner before the airlock opens.
	officer.cyb_set_travel_gait(FALSE)
	if(blackboard[BB_CP_CONTRACT_REF])
		set_blackboard_key(BB_CP_STAFF_PAUSED_CONTRACT, blackboard[BB_CP_CONTRACT_REF])
	var/datum/cyberpunk_law_case/incident = blackboard[BB_CP_LAW_CASE]
	var/datum/cyb_booking/intake
	if(incident && incident.suspect?.resolve() == detainee && ishuman(detainee) && length(GLOB.cyb_evidence_lockers))
		intake = new
		if(!intake.prepare(officer, detainee, incident.reason))
			qdel(intake)
			cyb_clear_law_case()
			officer.stop_pulling()
			detainee.uncuff()
			officer.say("Оформление недоступно. Отпускаю под наблюдение.")
			set_blackboard_key("cp_staff_next_watch", world.time + 30 SECONDS)
			return FALSE
		custody = get_turf(intake.locker) || intake.destination
	cyb_clear_law_case()
	cyberpunk_assign_city_task(CP_AI_TASK_GUARD, detainee, custody, detainee, null, 2 MINUTES)
	cyb_booking = intake
	set_blackboard_key(BB_CP_CARGO_STATUS, CP_AI_CARGO_CARRIED)
	set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_ROUTE_TO_TARGET)
	var/message = "Задержанный связан. Начинаю конвой в [get_area_name(custody)]."
	if(!officer.cyb_staff_transmit(message))
		cyberpunk_staff_activity("escort", message)
	return TRUE

/mob/living/carbon
	var/datum/weakref/cyb_cuffing_officer
	/// Avoid five simultaneous voice lines for the same suspect.
	var/tmp/cyb_next_police_order = 0

/// A deliberate pause should not trigger the no-plan timeout.
/datum/ai_behavior/cyberpunk_staff_hold_fire
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	action_cooldown = 0.5 SECONDS

/datum/ai_behavior/cyberpunk_staff_hold_fire/perform(seconds_per_tick, datum/ai_controller/controller)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/travel_towards/cyberpunk_city/firing_position

/// Check both neighbours when a shot passes through a corner, including the target's tile.
/proc/cyb_staff_safe_shot_tile(turf/tile, mob/living/officer, mob/living/suspect)
	if(!tile || tile.density)
		return FALSE
	for(var/mob/living/person in tile)
		if(person != officer && person != suspect && person.stat != DEAD)
			return FALSE
	for(var/obj/obstacle in tile)
		if(obstacle.density)
			return FALSE
	return TRUE

/proc/cyb_staff_clear_firing_line(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/suspect, turf/origin)
	origin ||= get_turf(officer)
	var/turf/destination = suspect.loc
	if(!origin || !istype(destination) || origin.z != destination.z || get_dist(origin, destination) > 7 || suspect.pulledby || suspect.cyb_cuffing_officer?.resolve())
		return FALSE
	var/dx = abs(destination.x - origin.x)
	var/dy = abs(destination.y - origin.y)
	var/step_x = destination.x > origin.x ? EAST : WEST
	var/step_y = destination.y > origin.y ? NORTH : SOUTH
	// Times to the next grid boundaries in common integer units. No pathfinding.
	var/cross_x = dy
	var/cross_y = dx
	var/turf/cell = origin
	if(!cyb_staff_safe_shot_tile(cell, officer, suspect))
		return FALSE
	while(cell != destination)
		if(cross_x == cross_y)
			if(!cyb_staff_safe_shot_tile(get_step(cell, step_x), officer, suspect) || !cyb_staff_safe_shot_tile(get_step(cell, step_y), officer, suspect))
				return FALSE
			cell = get_step(cell, step_x | step_y)
			cross_x += 2 * dy
			cross_y += 2 * dx
		else if(cross_x < cross_y)
			cell = get_step(cell, step_x)
			cross_x += 2 * dy
		else
			cell = get_step(cell, step_y)
			cross_y += 2 * dx
		if(!cyb_staff_safe_shot_tile(cell, officer, suspect))
			return FALSE
	return TRUE

/// Only obstructed shooters check side steps. The normal movement controller owns travel.
/datum/cyberpunk_law_case/proc/find_firing_position(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/suspect)
	if(world.time < next_flank_at)
		if(firing_position && get_turf(officer) != firing_position && !firing_position.is_blocked_turf())
			return firing_position
		release_position()
		return
	release_position()
	next_flank_at = world.time + 1 SECONDS
	if(suspect.pulledby || suspect.cyb_cuffing_officer?.resolve() || !isturf(suspect.loc))
		return
	var/forward = get_dir(officer, suspect)
	if(!forward)
		return
	for(var/offset in list(90, -90, 45, -45))
		var/side = turn(forward, offset)
		var/turf/candidate = get_turf(officer)
		for(var/distance in 1 to 2)
			candidate = get_step(candidate, side)
			if(!candidate || candidate.is_blocked_turf() || !can_see(officer, candidate, 2))
				break
			var/datum/cyberpunk_law_case/other = reserved_positions[candidate]
			if(other && world.time < other.next_flank_at)
				continue
			if(cyb_staff_clear_firing_line(officer, suspect, candidate))
				reserved_positions[candidate] = src
				firing_position = candidate
				return candidate

/datum/ai_controller/proc/cyb_plan_law_z_pursuit(datum/cyberpunk_law_case/current, turf/origin)
	var/list/edge = current.z_edge
	var/turf/entry = edge?["entry"]
	if(entry?.z != origin.z)
		if(world.time < current.next_z_route_at)
			return TRUE
		current.next_z_route_at = world.time + 3 SECONDS
		edge = cyberpunk_service_z_next_edge(origin, current.last_seen, cyberpunk_city_z_edges(origin, current.last_seen), current.rejected_z_edges, walking = TRUE)
		current.z_edge = edge
	if(edge)
		queue_behavior(/datum/ai_behavior/cyberpunk_staff_follow_z, current, edge)
	else
		current.rejected_z_edges = null
	return TRUE

/datum/ai_behavior/cyberpunk_staff_follow_z
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM
	required_distance = 0
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_staff_follow_z/setup(datum/ai_controller/controller, datum/cyberpunk_law_case/current, list/edge)
	var/turf/approach = cyberpunk_z_edge_approach(edge)
	if(!approach)
		current.z_edge = null
		LAZYSET(current.rejected_z_edges, cyberpunk_service_z_edge_key(edge), TRUE)
		return FALSE
	set_movement_target(controller, approach, /datum/ai_movement/jps/cyberpunk_city)
	return TRUE

/datum/ai_behavior/cyberpunk_staff_follow_z/perform(seconds_per_tick, datum/ai_controller/controller, datum/cyberpunk_law_case/current, list/edge)
	if(QDELETED(current) || controller.blackboard[BB_CP_LAW_CASE] != current || current.z_edge != edge || world.time >= current.z_follow_until)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	var/mob/living/officer = controller.pawn
	var/turf/exit = edge["exit"]
	if(officer.z == exit.z)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	var/turf/approach = controller.current_movement_target
	if(!approach || officer.z != approach.z)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(officer.loc != approach || !(officer.mobility_flags & MOBILITY_MOVE))
		return AI_BEHAVIOR_DELAY
	return AI_BEHAVIOR_DELAY | (cyberpunk_walk_z_edge(officer, edge) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/cyberpunk_staff_follow_z/finish_action(datum/ai_controller/controller, succeeded, datum/cyberpunk_law_case/current, list/edge)
	if(!QDELETED(current) && current.z_edge == edge)
		current.z_edge = null
		var/turf/exit = edge["exit"]
		if(!succeeded && controller.pawn?.z != exit.z)
			LAZYSET(current.rejected_z_edges, cyberpunk_service_z_edge_key(edge), TRUE)
	return ..()

/proc/cyb_staff_standing_threat(mob/living/carbon/suspect)
	return suspect.stat == CONSCIOUS && suspect.body_position == STANDING_UP && !HAS_TRAIT(suspect, TRAIT_CRITICAL_CONDITION)

/datum/ai_controller/proc/cyb_law_needs_stun(datum/cyberpunk_law_case/current)
	if(current.severity >= 3 && (current.reason in list("выстрел", "нападение", "нападение и волочение раненого", "убийство")))
		return TRUE
	return current.failed_cuffs >= 3 || world.time >= current.pursuit_started_at + 30 SECONDS

/// Prefer a working ranged weapon, then role equipment, then any usable impact or cutting tool.
/proc/cyb_staff_weapon_priority(obj/item/item, mob/living/carbon/human/cyberpunk_npc/officer, lethal)
	if(QDELETED(item) || item.anchored || item.invisibility > officer.see_invisible || (item.item_flags & ABSTRACT) || (item.flags_1 & HOLOGRAM_1))
		return 0
	var/obj/item/gun/gun = item
	if(istype(gun))
		if(!gun.can_shoot())
			return 0
		var/is_hybrid_taser = istype(gun, /obj/item/gun/energy/e_gun/advtaser)
		var/is_stun_gun = is_hybrid_taser || istype(gun, /obj/item/gun/energy/taser) || istype(gun, /obj/item/gun/energy/disabler)
		if(lethal)
			return istype(gun, /obj/item/gun/energy/laser) ? 50 : (is_stun_gun ? 0 : 40)
		return is_hybrid_taser ? 50 : (is_stun_gun ? 40 : 0)
	if(item.type == /obj/item/melee/baton && officer.cyberpunk_staff_slot.role == "guard")
		return 30
	var/obj/item/melee/baton/security/cattleprod/prod = item
	if(istype(prod) && officer.cyberpunk_staff_slot.role == "police" && (lethal || prod.cell?.charge >= prod.cell_hit_cost))
		return 30
	return item.force > 0 ? 10 : 0

/datum/ai_controller/proc/cyb_staff_find_weapon(mob/living/carbon/human/cyberpunk_npc/officer, datum/cyberpunk_law_case/incident)
	var/obj/item/best
	var/best_score = 0
	var/obj/item/unusable = incident.weapon_unusable?.resolve()
	var/obj/item/held = officer.get_active_held_item()
	if(held && held != unusable && cyb_staff_weapon_priority(held, officer, incident.officer_injured) == 50)
		return held
	for(var/obj/item/item in officer.contents)
		if(item == unusable)
			continue
		var/score = cyb_staff_weapon_priority(item, officer, incident.officer_injured)
		if(score > best_score)
			best = item
			best_score = score
	if(best_score == 50)
		return best

	var/obj/item/search_target = incident.weapon_search_target?.resolve()
	if(search_target && incident.weapon_search_deadline <= world.time && !officer.Adjacent(search_target))
		incident.weapon_rejected = incident.weapon_search_target
		incident.weapon_search_target = null
	var/obj/item/rejected = incident.weapon_rejected?.resolve()
	for(var/obj/item/item in view(5, officer))
		if(!isturf(item.loc) || item == unusable || (item == rejected && !officer.Adjacent(item)))
			continue
		var/score = cyb_staff_weapon_priority(item, officer, incident.officer_injured)
		if(score > best_score)
			best = item
			best_score = score
	if(best && isturf(best.loc) && best != search_target)
		incident.weapon_search_target = WEAKREF(best)
		incident.weapon_search_deadline = world.time + 4 SECONDS
	return best

/proc/cyb_staff_ready_weapon(mob/living/carbon/human/cyberpunk_npc/officer, obj/item/weapon)
	if(QDELETED(weapon) || !((weapon.loc == officer) || (isturf(weapon.loc) && officer.Adjacent(weapon) && weapon.IsReachableBy(officer))))
		return FALSE
	if(officer.get_active_held_item() == weapon)
		return TRUE
	if(officer.is_holding(weapon))
		officer.swap_hand(officer.get_held_index_of_item(weapon), silent = TRUE)
		return TRUE
	var/obj/item/previous = officer.get_active_held_item()
	if(previous && !officer.temporarilyRemoveItemFromInventory(previous))
		return FALSE
	return !!officer.put_in_active_hand(weapon)

/datum/ai_behavior/cyberpunk_staff_detain
	action_cooldown = 0.2 SECONDS

/datum/ai_behavior/cyberpunk_staff_detain/perform(seconds_per_tick, datum/ai_controller/controller, datum/cyberpunk_law_case/current, obj/item/weapon)
	var/mob/living/carbon/human/cyberpunk_npc/officer = controller.pawn
	if(QDELETED(current) || controller.blackboard[BB_CP_LAW_CASE] != current || officer.stat != CONSCIOUS)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	var/mob/living/carbon/suspect = current.suspect?.resolve()
	if(!suspect || !current.can_detain(officer, suspect) || suspect.handcuffed || suspect.z != officer.z || !can_see(officer, suspect, 7))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	var/mob/living/cuffing_officer = suspect.cyb_cuffing_officer?.resolve()
	if(cuffing_officer && cuffing_officer != officer)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	var/standing_threat = cyb_staff_standing_threat(suspect)
	var/lethal = current.officer_injured && standing_threat
	var/should_stun = standing_threat && controller.cyb_law_needs_stun(current)
	if(!lethal && !should_stun && officer.Adjacent(suspect))
		if(!current.cuffing && world.time >= current.next_cuff_at)
			var/obj/item/restraints/handcuffs/cuffs = locate() in officer.contents
			if(cuffs && suspect.canBeHandcuffed())
				current.cuffing = TRUE
				suspect.cyb_cuffing_officer = WEAKREF(officer)
				INVOKE_ASYNC(controller, TYPE_PROC_REF(/datum/ai_controller, cyb_staff_attempt_cuff), current, officer, suspect, cuffs)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	if(!lethal && (!should_stun || current.cuffing))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	var/obj/item/gun/gun = weapon
	var/armed = cyb_staff_weapon_priority(weapon, officer, lethal) && cyb_staff_ready_weapon(officer, weapon)
	if(armed && istype(gun))
		if(gun.fire_cd || !cyb_staff_clear_firing_line(officer, suspect))
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
		if(gun.can_trigger_gun(officer) && (gun.process_fire(suspect, officer) & ITEM_INTERACT_SUCCESS))
			if(lethal && officer.cyberpunk_staff_slot?.role == "police")
				SScyberpunk_city_ai.cyb_mark_operation(get_turf(officer))
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
		current.weapon_unusable = WEAKREF(gun)
		armed = FALSE
	if(officer.Adjacent(suspect) && world.time >= max(officer.next_move, current.next_melee_at))
		current.next_melee_at = world.time + CLICK_CD_MELEE
		if(!armed && officer.get_active_held_item() && !officer.temporarilyRemoveItemFromInventory(officer.get_active_held_item()))
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
		var/obj/item/melee/baton/security/baton = weapon
		if(armed && !lethal && istype(baton) && !baton.active)
			baton.attack_self(officer)
		if(armed)
			controller.ai_interact(suspect, combat_mode = TRUE, modifiers = lethal && istype(weapon, /obj/item/melee/baton) ? list(RIGHT_CLICK = TRUE) : null)
		else
			controller.cyb_staff_unarmed_detain(officer, suspect)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_controller/proc/cyb_staff_unarmed_detain(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/suspect)
	var/list/modifiers = list(LEFT_CLICK = TRUE, BUTTON = LEFT_CLICK)
	officer.set_cyberpunk_combat_intent(pick("slash", "stab"))
	if(suspect.body_position == STANDING_UP && isturf(suspect.loc))
		var/direction = get_dir(officer, suspect)
		if(direction)
			var/turf/near_wall = get_step(suspect, direction)
			var/turf/far_wall = get_step(near_wall, direction)
			if(istype(near_wall, /turf/closed/wall))
				modifiers = list(RIGHT_CLICK = TRUE, BUTTON = RIGHT_CLICK)
			else if(istype(far_wall, /turf/closed/wall) && officer.can_cyberpunk_kick())
				modifiers["cyberpunk_charged_intent"] = "kick"
	ai_interact(suspect, combat_mode = TRUE, modifiers = modifiers)

/datum/ai_controller/proc/cyb_staff_attempt_cuff(datum/cyberpunk_law_case/current, mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/suspect, obj/item/restraints/handcuffs/cuffs)
	var/attempted = FALSE
	if(!QDELETED(current) && blackboard[BB_CP_LAW_CASE] == current && !QDELETED(officer) && !QDELETED(cuffs) && officer.stat == CONSCIOUS && current.can_detain(officer, suspect) && officer.Adjacent(suspect) && !suspect.handcuffed && suspect.canBeHandcuffed() && (!current.officer_injured || !cyb_staff_standing_threat(suspect)) && world.time >= current.next_cuff_at)
		if(cyb_staff_ready_weapon(officer, cuffs))
			attempted = TRUE
			current.next_cuff_at = world.time + 5 SECONDS
			var/datum/callback/can_finish
			if(current.reason == "вторжение" && officer.cyberpunk_staff_slot?.role == "guard")
				can_finish = CALLBACK(current, TYPE_PROC_REF(/datum/cyberpunk_law_case, can_detain), officer, suspect)
			cuffs.attempt_to_cuff(suspect, officer, can_finish)
	if(!QDELETED(suspect) && suspect.cyb_cuffing_officer == WEAKREF(officer))
		suspect.cyb_cuffing_officer = null
	if(QDELETED(current) || blackboard[BB_CP_LAW_CASE] != current)
		return
	current.cuffing = FALSE
	if(QDELETED(suspect) || !attempted)
		return
	if(!suspect.handcuffed)
		current.failed_cuffs++
		return
	var/turf/custody = cyberpunk_find_security_delivery_turf(officer, officer.cyberpunk_staff_slot.role == "guard")
	cyb_begin_staff_escort(officer, suspect, custody)

/datum/ai_behavior/cyberpunk_civilian_defend
	action_cooldown = 2 SECONDS

/datum/ai_behavior/cyberpunk_civilian_defend/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/actor = controller.pawn
	var/mob/living/attacker = controller.blackboard[BB_CP_THREAT_TARGET]
	controller.clear_blackboard_key(BB_CP_THREAT_TARGET)
	controller.clear_blackboard_key(BB_CP_THREAT_LEVEL)
	if(attacker && attacker.stat != DEAD && actor.Adjacent(attacker) && actor.can_perform_action(attacker, NEED_HANDS))
		actor.say("Не подходи!")
		controller.ai_interact(attacker, combat_mode = TRUE)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_behavior/cyberpunk_civilian_panic
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cyberpunk_civilian_panic/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/actor = controller.pawn
	if(actor.pulledby)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	var/turf/danger = get_turf(controller.blackboard[BB_BASIC_MOB_FLEE_TARGET])
	if(!danger || !isturf(actor.loc) || actor.z != danger.z)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(controller.blackboard[BB_CP_STAFF_ACTIVITY] != "panic")
		controller.set_blackboard_key(BB_CP_STAFF_ACTIVITY, "panic")
		actor.say("Тревога! В укрытие!")
	var/start_distance = get_dist(actor, danger)
	for(var/direction in shuffle(GLOB.cardinals))
		var/turf/next = get_step(actor, direction)
		if(next && get_dist(next, danger) > start_distance && !isgroundlessturf(next) && !next.is_blocked_turf())
			step(actor, direction)
			break
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/datum/ai_controller/proc/cyb_staff_work_dispatch(mob/living/carbon/human/cyberpunk_npc/npc, turf/destination)
	var/list/order = blackboard[BB_CP_STAFF_DISPATCH]
	if(order["command"] == "escort")
		for(var/mob/living/carbon/detainee in range(1, destination))
			if(!detainee.handcuffed || detainee.stat == DEAD || !can_see(npc, detainee, 3))
				continue
			var/turf/custody = cyberpunk_find_security_delivery_turf(npc, npc.cyberpunk_staff_slot.role == "guard")
			if(!custody || get_turf(detainee) == custody)
				continue
			if(cyb_begin_staff_escort(npc, detainee, custody))
				cyb_finish_staff_dispatch("Конвой начат")
				return TRUE
		cyb_finish_staff_dispatch("Связанный задержанный не найден")
		cyberpunk_clear_city_task()
		return TRUE
	if(order["command"] == "patrol")
		if(!order["patrol_point"])
			order["patrol_point"] = destination
			var/list/turf/patrol_tiles = list()
			for(var/turf/tile in view(3, destination))
				if(tile.z == destination.z && get_dist(destination, tile) >= 2 && cyb_stopping_place(tile))
					patrol_tiles += tile
			if(length(patrol_tiles))
				set_blackboard_key(BB_CP_STAFF_DISPATCH_STATUS, "Обходит точку")
				cyberpunk_assign_city_task(CP_AI_TASK_EMERGENCY_RESPONSE, null, pick(patrol_tiles), null, null, 1 SECONDS)
				set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 2 MINUTES)
				return TRUE
		else if(destination != order["patrol_point"])
			cyberpunk_assign_city_task(CP_AI_TASK_EMERGENCY_RESPONSE, null, order["patrol_point"], null, null, 1 SECONDS)
			set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 2 MINUTES)
			return TRUE
		cyb_finish_staff_dispatch("Обход завершён")
		cyberpunk_clear_city_task()
		return TRUE
	if(order["command"] == "hold")
		set_blackboard_key(BB_CP_STAFF_DISPATCH_STATUS, "Удерживает точку")
	return FALSE

/datum/ai_controller/proc/cyb_finish_staff_dispatch(status)
	clear_blackboard_key(BB_CP_STAFF_DISPATCH)
	set_blackboard_key(BB_CP_STAFF_DISPATCH_STATUS, status)
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	set_blackboard_key(BB_CP_STAFF_NEXT_PLAN, istype(npc) && npc.cyberpunk_staff_slot?.role == "police" ? world.time : world.time + 30 SECONDS)

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_get_staff_dispatch_units(corporation_id, include_busy = TRUE)
	var/list/mob/living/carbon/human/cyberpunk_npc/units = list()
	var/list/slots = corporation_id == CYBERPUNK_CORP_RYAZNOV ? staff_slots + ryaznov_robots : staff_slots
	for(var/datum/cyberpunk_city_staff_slot/slot as anything in slots)
		if(corporation_id ? slot.corporation_id != corporation_id : slot.role != "police")
			continue
		var/mob/living/carbon/human/cyberpunk_npc/npc = slot.occupant?.resolve()
		if(!npc || npc.client || npc.mind?.key || npc.stat != CONSCIOUS || !npc.ai_controller)
			continue
		var/list/state = npc.ai_controller.blackboard
		if(istype(npc.loc, /obj/vehicle/ridden/cyberpunk/avi) || state[BB_CP_STAFF_WORK_BUSY])
			continue
		if(!include_busy && (state[BB_CP_LAW_CASE] || state[BB_CP_STAFF_DISPATCH] || state[BB_CP_CONTRACT_REF] || isliving(state[BB_CP_CARGO])))
			continue
		units += npc
	return units

/// Index only districts actually present on a playable city floor. Keep turfs owned by the area.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_patrol_districts()
	var/static/list/districts
	if(districts)
		return districts
	districts = list()
	for(var/area/cyberpunk/city/district/sector in GLOB.areas)
		if(!sector.cyberpunk_district_id)
			continue
		for(var/list/floor_tiles as anything in sector.get_zlevel_turf_lists())
			if(!length(floor_tiles))
				continue
			var/turf/sample = floor_tiles[1]
			if(GLOB.cyberpunk_city_map_bounds["[sample.z]"] && SSmapping.level_trait(sample.z, ZTRAIT_STATION))
				districts[sector.cyberpunk_district_id] = sector
				break
	return districts

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_district_destination(district_id)
	if(!istext(district_id))
		return
	var/list/districts = cyb_patrol_districts()
	return cyb_patrol_sector_stop(districts[district_id])

/// Orders use the first clear pair of tiles. A remote beat prefers a short approach to the street.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_patrol_sector_stop(area/sector, turf/origin, list/reserved, list/recent)
	if(!sector)
		return
	var/turf/closest
	var/best_distance = INFINITY
	for(var/list/floor_tiles as anything in sector.get_zlevel_turf_lists())
		if(!length(floor_tiles))
			continue
		var/turf/sample = floor_tiles[1]
		if(!GLOB.cyberpunk_city_map_bounds["[sample.z]"] || !SSmapping.level_trait(sample.z, ZTRAIT_STATION))
			continue
		// Spread the bounded sample across the district instead of probing one block of buildings.
		var/start = rand(1, length(floor_tiles))
		var/stride = max(1, round(length(floor_tiles) / 64))
		for(var/offset in 0 to min(63, length(floor_tiles) - 1))
			var/turf/site = floor_tiles[1 + (start + offset * stride - 1) % length(floor_tiles)]
			if(!cyb_staff_dispatch_city_turf(site) || get_area(site) != sector || !cyb_stopping_place(site) || !cyb_watch_spot(site))
				continue
			if(!origin)
				if(cyb_patrol_partner_tile(site))
					return site
				continue
			var/distance = max(abs(site.x - origin.x), abs(site.y - origin.y)) + 24 * abs(site.z - origin.z)
			if(distance < 8 || distance >= best_distance || (site in recent))
				continue
			var/crowded = FALSE
			for(var/turf/other as anything in reserved)
				if(other.z == site.z && get_dist(site, other) < 5)
					crowded = TRUE
					break
			if(crowded || !cyb_patrol_partner_tile(site))
				continue
			best_distance = distance
			closest = site
	return closest

/proc/cyb_patrol_partner_tile(turf/target, mob/living/on_beat)
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(target, direction)
		if(!cyb_staff_dispatch_city_turf(tile) || !cyberpunk_turf_is_clear_for_city_spawn(tile) || !tile.Adjacent(target))
			continue
		if(istype(get_area(tile), /area/cyberpunk/city/road) || SScyberpunk_city_ai.curbs[tile])
			continue
		if(on_beat)
			if(!cyb_stopping_place(tile) || !tile.can_cross_safely(on_beat) || !cyb_watch_spot(tile))
				continue
		return tile

/proc/cyb_patrol_available(mob/living/carbon/human/cyberpunk_npc/npc, role = "police")
	if(!npc || npc.cyberpunk_staff_slot?.role != role || npc.stat != CONSCIOUS || npc.client || npc.mind?.key || !npc.ai_controller || npc.buckled || npc.pulledby || npc.handcuffed)
		return FALSE
	var/list/state = npc.ai_controller.blackboard
	if(state[BB_CP_LAW_CASE] || state[BB_CP_THREAT_TARGET] || state[BB_CP_STAFF_DISPATCH] || state[BB_CP_STAFF_WORK_BUSY] || state[BB_CP_STAFF_DUTY] || state[BB_CP_CONTRACT_REF] || state[BB_CP_CARGO])
		return FALSE
	return !state[BB_CP_CITY_TASK] || (state[BB_CP_CITY_TASK] in list(CP_AI_TASK_PATROL, CP_AI_TASK_WORK))

/proc/cyb_pick_patrol_unit(list/candidates, turf/target, unit_ref, mob/living/excluded)
	var/mob/living/carbon/human/cyberpunk_npc/best
	var/best_distance = INFINITY
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in candidates)
		if(npc == excluded || (unit_ref && REF(npc) != unit_ref) || !cyb_patrol_available(npc))
			continue
		var/turf/origin = npc.ai_controller.cyberpunk_city_turf()
		if(!origin)
			continue
		var/distance = max(abs(origin.x - target.x), abs(origin.y - target.y)) + 30 * abs(origin.z - target.z)
		if(distance < best_distance)
			best = npc
			best_distance = distance
	return best

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_staff_dispatch(turf/target, mob/living/requester, corporation_id, unit_ref, command = "go", partner_ref)
	if(!cyb_staff_dispatch_city_turf(target) || !(command in list("go", "hold", "patrol", "escort")) || target.is_blocked_turf(exclude_mobs = TRUE) || isgroundlessturf(target))
		return FALSE
	if(requester && !cyb_can_dispatch_staff(requester, corporation_id))
		return FALSE
	if(!corporation_id)
		if(istype(get_area(target), /area/cyberpunk/city/road) || curbs[target])
			var/turf/sidewalk
			for(var/turf/tile in range(5, target))
				if(cyb_stopping_place(tile) && (!sidewalk || get_dist(tile, target) < get_dist(sidewalk, target)) && cyb_patrol_partner_tile(tile))
					sidewalk = tile
			if(!sidewalk)
				return FALSE
			target = sidewalk
		var/turf/partner_tile = cyb_patrol_partner_tile(target)
		if(!partner_tile)
			return FALSE
		var/list/police = cyb_get_staff_dispatch_units(null, FALSE)
		// Resolve explicit choices first so auto-selection cannot take a requested officer.
		var/mob/living/carbon/human/cyberpunk_npc/first = cyb_pick_patrol_unit(police, target, unit_ref || partner_ref, null)
		var/mob/living/carbon/human/cyberpunk_npc/second = cyb_pick_patrol_unit(police, target, unit_ref ? partner_ref : null, first)
		if(!first || !second)
			return FALSE
		// Both orders are validated before either is queued. Only the lead handles cuffs.
		cyb_queue_staff_order(first, target, command, second)
		cyb_queue_staff_order(second, partner_tile, command == "escort" ? "hold" : command, first, TRUE)
		return TRUE
	var/mob/living/carbon/human/cyberpunk_npc/chosen
	var/best_distance = INFINITY
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in cyb_get_staff_dispatch_units(corporation_id, !!unit_ref))
		if(unit_ref && REF(npc) != unit_ref)
			continue
		if(command == "escort" && !(npc.cyberpunk_staff_slot.role in list("police", "guard")))
			continue
		var/distance = max(abs(npc.x - target.x), abs(npc.y - target.y)) + 30 * abs(npc.z - target.z)
		if(distance < best_distance)
			chosen = npc
			best_distance = distance
	if(!chosen)
		return FALSE
	cyb_queue_staff_order(chosen, target, command)
	return TRUE

/proc/cyb_queue_staff_order(mob/living/carbon/human/cyberpunk_npc/chosen, turf/target, command, mob/living/partner, support = FALSE)
	var/datum/ai_controller/controller = chosen.ai_controller
	var/list/state = controller.blackboard
	var/task = state[BB_CP_CITY_TASK]
	var/replacing_dispatch = task == CP_AI_TASK_EMERGENCY_RESPONSE && state[BB_CP_STAFF_DISPATCH]
	if(replacing_dispatch || (controller.phantom_body && task == CP_AI_TASK_PATROL && (chosen.cyberpunk_staff_slot?.role in list("guard", "police"))))
		controller.cyberpunk_clear_city_task()
	// A running routine behavior can block planning even when reset_ai_status leaves the AI on.
	var/routine_task = !task || task == CP_AI_TASK_WORK || task == CP_AI_TASK_PATROL
	if((routine_task || replacing_dispatch) && !state[BB_CP_CONTRACT_REF] && !state[BB_CP_LAW_CASE] && !state[BB_CP_THREAT_TARGET] && !isliving(state[BB_CP_CARGO]))
		controller.CancelActions()
	controller.override_blackboard_key(BB_CP_STAFF_DISPATCH, list("target" = target, "command" = command, "partner" = partner?.name, "partner_ref" = WEAKREF(partner), "support" = support))
	controller.set_blackboard_key(BB_CP_STAFF_DISPATCH_STATUS, "В очереди")
	controller.reset_ai_status()

/proc/cyb_can_dispatch_staff(mob/user, corporation_id)
	if(!isliving(user) || !cyberpunk_city_staff_enabled())
		return FALSE
	var/mob/living/living_user = user
	if(living_user.has_cyberpunk_crypto_access("government:all"))
		return TRUE
	if(!corporation_id)
		return living_user.has_cyberpunk_crypto_access("city:council") || living_user.has_cyberpunk_crypto_access("city:police")
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(corporation?.reorganized)
		return corporation.can_represent(living_user) || corporation.has_technical_policy_access(living_user, "technical")
	return living_user.has_cyberpunk_crypto_access("corp:[corporation_id]:head")

/proc/cyb_staff_dispatch_ui_act(mob/living/user, corporation_id, list/params)
	if(!cyb_can_dispatch_staff(user, corporation_id) || user.stat != CONSCIOUS)
		return FALSE
	var/turf/target
	if(!corporation_id && params["district"])
		target = SScyberpunk_city_ai.cyb_district_destination(params["district"])
	else
		var/x = text2num("[params["x"]]")
		var/y = text2num("[params["y"]]")
		var/z = text2num("[params["z"]]")
		if(isnum(x) && isnum(y) && isnum(z) && x == round(x) && y == round(y) && z == round(z))
			target = locate(x, y, z)
	if(SScyberpunk_city_ai.cyb_staff_dispatch(target, user, corporation_id, params["unit"], params["command"], params["partner"]))
		to_chat(user, span_notice(corporation_id ? "Приказ передан наряду." : "Двойка направлена в [get_area_name(target)]."))
	else
		to_chat(user, span_warning(corporation_id ? "Приказ не принят. Проверьте точку и доступность наряда." : "Нужны два свободных патрульных и место для обоих."))
	return TRUE

/proc/cyb_staff_dispatch_ui_data(mob/user, corporation_id)
	if(!cyb_can_dispatch_staff(user, corporation_id))
		return null
	var/list/units = list()
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in SScyberpunk_city_ai.cyb_get_staff_dispatch_units(corporation_id))
		var/datum/ai_controller/controller = npc.ai_controller
		var/turf/location = controller.cyberpunk_city_turf()
		var/datum/cyberpunk_law_case/incident = controller.blackboard[BB_CP_LAW_CASE]
		var/datum/cyberpunk_city_staff_slot/staff = npc.cyberpunk_staff_slot
		var/list/order = controller.blackboard[BB_CP_STAFF_DISPATCH]
		var/static/list/roles = list("specialist" = "Специалист", "guard" = "Охранник", "acting" = "Представитель", "police" = "Полицейский")
		units += list(list(
			"ref" = REF(npc),
			"name" = "[npc.real_name] · [staff.number]",
			"role" = roles[staff.role],
			"status" = controller.blackboard[BB_CP_STAFF_DISPATCH_STATUS] || controller.blackboard[BB_CP_STAFF_ACTIVITY] || "На смене",
			"incident" = incident?.reason,
			"available" = !!corporation_id || cyb_patrol_available(npc),
			"partner" = order?["partner"],
			"destination" = order ? get_area_name(order["target"]) : null,
			"x" = location?.x,
			"y" = location?.y,
			"z" = location?.z,
		))
	var/turf/viewer_turf = get_turf(user)
	var/list/data = list("units" = units, "floors" = cyb_staff_dispatch_floors(), "currentZ" = viewer_turf?.z)
	if(!corporation_id)
		var/list/districts = SScyberpunk_city_ai.cyb_patrol_districts()
		var/list/options = list()
		for(var/id in districts)
			var/area/sector = districts[id]
			options += list(list("value" = id, "displayText" = sector.cyberpunk_district_name || sector.name))
		data["districts"] = options
	return data

/// World coordinates stay authoritative even when the map is offset by CentCom and loader padding.
/proc/cyb_staff_dispatch_city_turf(turf/target)
	if(!target || !SSmapping.level_trait(target.z, ZTRAIT_STATION))
		return FALSE
	var/list/bounds = GLOB.cyberpunk_city_map_bounds["[target.z]"]
	return bounds && target.x >= bounds[MAP_MINX] && target.x <= bounds[MAP_MAXX] && target.y >= bounds[MAP_MINY] && target.y <= bounds[MAP_MAXY] && !is_space_or_openspace(target)

/proc/cyb_staff_dispatch_floors()
	var/static/list/floors
	if(floors)
		return floors
	floors = list()
	var/map_name = SSmapping.current_map.map_name
	var/floor_number = 0
	for(var/z in SSmapping.levels_by_trait(ZTRAIT_STATION))
		var/list/bounds = GLOB.cyberpunk_city_map_bounds["[z]"]
		if(!bounds)
			continue
		floor_number++
		floors += list(list(
			"z" = z,
			"number" = floor_number,
			"west" = bounds[MAP_MINX],
			"north" = bounds[MAP_MAXY],
			"width" = bounds[MAP_MAXX] - bounds[MAP_MINX] + 1,
			"height" = bounds[MAP_MAXY] - bounds[MAP_MINY] + 1,
			"image" = "[map_name]_dispatch_z[floor_number].png",
		))
	return floors

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_city_staff_contracts()
	for(var/contract_key in SSeconomy.cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = SSeconomy.cyberpunk_contracts[contract_key]
		if(!contract.recipient_corporation || contract.status != CYBERPUNK_CONTRACT_CREATED || world.time >= contract.due_time || world.time < contract.created_at + 10 MINUTES)
			continue
		for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in cyb_get_staff_dispatch_units(contract.recipient_corporation, FALSE))
			if(contract.schedule_organization_job(npc, claim = TRUE))
				break
		CHECK_TICK

/obj/structure/sign/departments/security/cyberpunk_test_vacancies/examine(mob/user)
	. = ..()
	for(var/datum/cyberpunk_city_staff_slot/slot as anything in SScyberpunk_city_ai.staff_slots)
		var/mob/living/carbon/human/cyberpunk_npc/body = slot.occupant?.resolve()
		var/status = body?.stat == DEAD ? "ожидается замена" : body?.real_name || "ожидается прибытие"
		. += span_notice("[slot.corporation_id || "Полиция"] · [slot.role] [slot.number] — [status]")

/datum/controller/subsystem/cyberpunk_city_ai/proc/corporate_specialist_type(corporation_id)
	switch(corporation_id)
		if(CYBERPUNK_CORP_MEDICAL)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/field_medical
		if(CYBERPUNK_CORP_BENN)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/benn
		if(CYBERPUNK_CORP_RYAZNOV)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov
		if(CYBERPUNK_CORP_STARLIGHT)
			return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/starlight
	return /mob/living/carbon/human/cyberpunk_npc/corporate_specialist

/datum/controller/subsystem/cyberpunk_city_ai/proc/corporate_area_type(corporation_id)
	switch(corporation_id)
		if(CYBERPUNK_CORP_BENN)
			return /area/cyberpunk/city/corporate/benn
		if(CYBERPUNK_CORP_RYAZNOV)
			return /area/cyberpunk/city/corporate/ryaznov
		if(CYBERPUNK_CORP_STARLIGHT)
			return cyberpunk_reorganized_corporations() ? /area/cyberpunk/city/corporate/trans_travel : /area/cyberpunk/city/corporate/starlight
		if(CYBERPUNK_CORP_MEDICAL)
			return /area/cyberpunk/city/corporate/field_medical
		if(CYBERPUNK_CORP_HO_SHI)
			return /area/cyberpunk/city/corporate/ho_shi
		if(CYBERPUNK_CORP_BLACKROCK)
			return /area/cyberpunk/city/corporate/blackrock
	return /area/cyberpunk/city/corporate

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_corporate_research_workplace(corporation_id, staff_number = 1)
	var/machine_type
	switch(corporation_id)
		if(CYBERPUNK_CORP_BENN)
			if(cyberpunk_reorganized_corporations())
				// Spread the three staggered shifts across live servers. A techfab is the fallback during outages.
				var/list/servers = list()
				for(var/obj/machinery/rnd/server/benn/server as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/server/benn))
					if(server.working && server.is_operational && get_cyberpunk_corporate_zone_company(get_area(server)) == corporation_id)
						servers += server
				if(length(servers))
					return servers[1 + (max(1, staff_number) - 1) % length(servers)]
			machine_type = /obj/machinery/rnd/production/techfab/benn
		if(CYBERPUNK_CORP_MEDICAL)
			machine_type = /obj/machinery/rnd/production/techfab/field_medical
		if(CYBERPUNK_CORP_HO_SHI)
			machine_type = /obj/machinery/rnd/production/techfab/ho_shi
		if(CYBERPUNK_CORP_BLACKROCK)
			machine_type = /obj/machinery/rnd/server/blackrock
		else
			return null
	for(var/obj/machinery/machine as anything in SSmachines.get_machines_by_type_and_subtypes(machine_type))
		if(machine.is_operational && get_cyberpunk_corporate_zone_company(get_area(machine)) == corporation_id)
			return machine
	return null

/datum/ai_controller/proc/cyb_inspect_research_workplace(mob/living/carbon/human/cyberpunk_npc/npc, obj/machinery/machine)
	var/obj/machinery/rnd/server/server = machine
	if(!machine.is_operational || (istype(server) && !server.working))
		return FALSE
	var/corporation_id = npc.cyberpunk_corporation_id
	var/phrase = "Проверяю техфаб R&D."
	if(corporation_id == CYBERPUNK_CORP_HO_SHI)
		phrase = "Проверяю калибровку техфаба аугментики."
	else if(istype(server))
		phrase = "Проверяю состояние исследовательского сервера."
	cyberpunk_staff_activity("research_inspection", phrase)
	if(!do_after(npc, 8 SECONDS, target = machine) || QDELETED(machine) || QDELETED(npc) || !machine.is_operational)
		return FALSE
	if(get_cyberpunk_corporate_zone_company(get_area(machine)) != corporation_id || (istype(server) && !server.working))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	return corporation?.add_data(corporation.get_staff_research_data_type(), 2, "Проверка оборудования R&D")

/obj/machinery/modular_computer/preset/corporate_terminal
	/// Only the researcher currently assigned to this console may operate it.
	var/datum/weakref/staff_terminal_operator

/obj/machinery/modular_computer/preset/corporate_terminal/proc/cyb_terminal_has_player()
	for(var/datum/tgui/window as anything in cpu?.open_uis)
		if(window.status == UI_INTERACTIVE && window.user?.client && Adjacent(window.user))
			return TRUE
	return FALSE

/datum/ai_controller/proc/cyb_staff_terminal_assignment_active()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	return cyb_staff_terminal_position && istype(npc) && npc.stat == CONSCIOUS && !npc.client && !npc.pulledby && !blackboard[BB_CP_THREAT_TARGET] && !blackboard[BB_CP_LAW_CASE] && world.time < blackboard[BB_CP_CITY_TASK_FINISH_AT]

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_terminal_position_owner(turf/position)
	var/datum/weakref/reference = staff_terminal_positions[position]
	var/datum/ai_controller/owner = reference?.resolve()
	if(owner?.cyb_staff_terminal_assignment_active())
		return owner
	if(reference)
		staff_terminal_positions -= position
	return null

/datum/ai_controller/proc/cyb_release_staff_terminal()
	if(!cyb_staff_terminal_position)
		return
	var/datum/weakref/assignment = weak_reference
	var/obj/machinery/modular_computer/preset/corporate_terminal/terminal = cyb_staff_terminal?.resolve()
	if(terminal && terminal.staff_terminal_operator == assignment)
		terminal.staff_terminal_operator = null
	if(SScyberpunk_city_ai.staff_terminal_positions[cyb_staff_terminal_position] == assignment)
		SScyberpunk_city_ai.staff_terminal_positions -= cyb_staff_terminal_position
	cyb_staff_terminal = null
	cyb_staff_terminal_position = null

/// Players with an interactive console open and NPCs on their assigned tiles are given room by city AI.
/mob/living/carbon/human/proc/cyb_occupies_terminal_position()
	if(ai_controller?.cyb_staff_terminal_position && ai_controller.cyb_staff_terminal_position == loc && ai_controller.cyb_staff_terminal_assignment_active())
		return TRUE
	if(!client)
		return FALSE
	for(var/datum/tgui/window as anything in tgui_open_uis)
		if(window.status != UI_INTERACTIVE)
			continue
		var/obj/item/modular_computer/processor/processor = window.src_object
		if(!istype(processor))
			continue
		var/obj/machinery/modular_computer/preset/corporate_terminal/terminal = processor.loc
		if(istype(terminal) && Adjacent(terminal))
			return TRUE
	return FALSE

/datum/ai_controller/proc/cyb_staff_terminal_duty_available(mob/living/carbon/human/cyberpunk_npc/npc)
	var/obj/machinery/modular_computer/preset/corporate_terminal/terminal = cyb_staff_terminal?.resolve()
	if(!terminal || !cyb_staff_terminal_position.Adjacent(terminal) || SScyberpunk_city_ai.staff_terminal_positions[cyb_staff_terminal_position] != weak_reference || cyb_staff_terminal_position.is_blocked_turf(source_atom = npc))
		return FALSE
	return blackboard[BB_CP_CITY_TASK] != CP_AI_TASK_WORK || (terminal.staff_terminal_operator == weak_reference && terminal.is_operational && !terminal.cyb_terminal_has_player())

/datum/ai_controller/proc/cyb_assign_staff_terminal(mob/living/carbon/human/cyberpunk_npc/npc, turf/post, working)
	var/obj/machinery/modular_computer/preset/corporate_terminal/best_terminal
	var/turf/best_position
	var/best_distance = INFINITY
	var/list/machines = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer/preset/corporate_terminal)
	for(var/obj/machinery/modular_computer/preset/corporate_terminal/terminal as anything in machines)
		if(QDELETED(terminal) || !isturf(terminal.loc) || terminal.corporation_id != npc.cyberpunk_corporation_id)
			continue
		if(working && (!terminal.is_operational || terminal.cyb_terminal_has_player()))
			continue
		var/datum/ai_controller/operator = terminal.staff_terminal_operator?.resolve()
		if(working && operator != src && operator?.cyb_staff_terminal_assignment_active())
			continue
		var/turf/position = cyb_find_staff_terminal_position(npc, terminal, working)
		if(position)
			var/distance = max(abs(npc.x - position.x), abs(npc.y - position.y)) + 30 * abs(npc.z - position.z)
			if(distance < best_distance)
				best_terminal = terminal
				best_position = position
				best_distance = distance
	if(!best_position)
		return FALSE
	cyberpunk_assign_city_task(working ? CP_AI_TASK_WORK : CP_AI_TASK_PATROL, null, best_position, null, null, working ? 5 MINUTES : 2 MINUTES, post)
	cyb_staff_terminal_position = best_position
	cyb_staff_terminal = WEAKREF(best_terminal)
	SScyberpunk_city_ai.staff_terminal_positions[best_position] = WEAKREF(src)
	if(working)
		best_terminal.staff_terminal_operator = WEAKREF(src)
		set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 2 MINUTES)
	return TRUE

/datum/ai_controller/proc/cyb_find_staff_terminal_position(mob/living/carbon/human/cyberpunk_npc/npc, obj/machinery/terminal, working)
	// The acting representative takes a side position, leaving the front for hands-on work.
	var/front = terminal.dir
	var/list/directions = list(turn(front, 90), turn(front, -90), turn(front, 45), turn(front, -45), turn(front, 180), turn(front, 135), turn(front, -135))
	if(working)
		directions.Insert(1, front)
	for(var/direction in directions)
		var/turf/position = get_step(terminal, direction)
		if(!position || isspaceturf(position) || isgroundlessturf(position) || !position.Adjacent(terminal) || position.is_blocked_turf(source_atom = npc))
			continue
		var/datum/ai_controller/owner = SScyberpunk_city_ai.cyb_terminal_position_owner(position)
		if(!owner || owner == src)
			return position
	return null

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
	var/mob/living/carbon/human/cyberpunk_npc/employee = person
	if(istype(employee) && (istype(employee, /mob/living/carbon/human/cyberpunk_npc/security) || employee.cyberpunk_corporation_id == corporation_id))
		return TRUE
	var/area/cyberpunk/zone = get_area(person)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[corporation_id]
	if(!istype(zone) || !corporation)
		return FALSE
	var/clearance = zone.cyberpunk_corporate_clearance
	if(clearance == CYBERPUNK_CORP_VISIT && corporation.has_contract_visit(person))
		var/datum/cyb_zone/visits = zone.cyb_zone_at(person.z)
		if(visits.policy != "secure")
			return TRUE
	return corporation.has_employee_access(person, clearance) || person.has_cyberpunk_crypto_exact_access("government:all")

/// An employee can accompany a guest by hand or carry them. A nearby agent can also vouch for a free guest.
/proc/cyb_corporate_guest_is_escorted(mob/living/carbon/person, datum/cyberpunk_corporation/corporation)
	if(!corporation || !isturf(person?.loc))
		return FALSE
	var/mob/living/carbon/human/escort = person.buckled
	if(!istype(escort))
		escort = person.pulledby
		if(!istype(escort) || escort.pulling != person || escort.grab_state != GRAB_PASSIVE)
			escort = null
	if(escort && (corporation.get_employee(escort) || cyberpunk_faction_of(escort) == corporation.id))
		return TRUE

	if(HAS_TRAIT(person, TRAIT_RESTRAINED))
		return FALSE
	for(var/mob/living/carbon/human/agent in range(2, person))
		if(agent == person || agent.stat != CONSCIOUS || agent.incapacitated || agent.cyberpunk_passage_blocked_by_combat())
			continue
		if(cyberpunk_corporate_area_id(agent) != corporation.id)
			continue
		var/list/record = corporation.get_employee(agent)
		if(record?["class"] == "agent" && (record["clearance"] & CYBERPUNK_CORP_TECHNICAL))
			return TRUE
	return FALSE

/datum/ai_controller
	var/cyb_wait_light_until = 0

/mob/living/carbon/human/cyberpunk_npc
	var/turf/cyb_neighborhood
	var/cyb_walk_radius
	var/cyb_walk_delay = 0.4 SECONDS
	var/cyb_outing
	var/list/turf/cyb_recent_stops
	var/cyb_next_trip = 0
	var/datum/weakref/cyb_station
	var/datum/weakref/cyb_train
	var/cyb_boarding = FALSE

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_pick_habits()
	cyb_neighborhood = get_turf(src)
	if(istype(src, /mob/living/carbon/human/cyberpunk_npc/bystander) && (cp13_initial_role == "netrunner" || prob(15)))
		if(!get_neural_interface())
			var/obj/item/organ/cyberimp/brain/neural_interface/bridge = new
			bridge.Insert(src, special = TRUE)
		cp13_net_at = world.time + (cp13_initial_role == "netrunner" ? 30 SECONDS : rand(1 MINUTES, 5 MINUTES))
	cp13_patient = prob(50)
	cp13_interest = pick("food", "drink", "clothes", "food")
	cp13_desire_at = world.time + rand(5 SECONDS, 90 SECONDS)
	cyb_outing = pick("local", "shop", "linger", "passer", "metro")
	if(istype(src, /mob/living/carbon/human/cyberpunk_npc/runner))
		cyb_outing = "passer"
	else if(istype(src, /mob/living/carbon/human/cyberpunk_npc/worker))
		cyb_outing = "worker"
	cyb_set_walk_profile()
	cyb_recent_stops = list()

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_set_walk_profile()
	cyb_walk_delay = rand(3, 5)
	switch(cyb_outing)
		if("local")
			cyb_walk_radius = rand(8, 15)
		if("linger")
			cyb_walk_radius = rand(5, 12)
			cyb_walk_delay = 0.5 SECONDS
		if("worker")
			cyb_walk_radius = rand(20, 50)
		if("passer")
			cyb_walk_radius = rand(30, 60)
			cyb_walk_delay = 0.3 SECONDS
		else
			cyb_walk_radius = rand(15, 30)

/// Sample destinations, not paths. Reservations last only as long as the assigned walk.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_walk_destination(mob/living/carbon/human/cyberpunk_npc/npc, list/reserved)
	var/turf/origin = get_turf(npc)
	var/turf/home = npc.cyb_neighborhood
	var/radius = npc.cyb_walk_radius
	var/turf/best
	var/best_score = -INFINITY
	var/errand = npc.cyb_outing == "shop" || npc.cyb_outing == "linger"
	var/range_limit = min(radius, 22)
	for(var/attempt in 1 to 36)
		var/turf/site
		if(attempt <= 8 && length(street_stops))
			site = pick(street_stops)
		else
			site = locate(origin.x + rand(-range_limit, range_limit), origin.y + rand(-range_limit, range_limit), origin.z)
		if(!site || site.z != origin.z || (site in reserved) || (site in npc.cyb_recent_stops))
			continue
		var/distance = get_dist(site, origin)
		if(distance < 4 || distance > range_limit || !cyb_stopping_place(site) || !site.can_cross_safely(npc))
			continue
		var/from_home = home.z == site.z ? get_dist(site, home) : 0
		if(from_home > radius && from_home >= get_dist(origin, home))
			continue
		var/score = rand(0, 9) + (street_stops[site] ? (errand ? 19 : 6) : 0)
		if(npc.cyb_street_role == "paranoid" && SScameras.is_visible_by_cameras(site))
			score -= 20
		if(npc.cyb_outing == "passer" || npc.cyb_outing == "worker")
			score += distance
		if(cyb_operation_near(site))
			score -= 25
		if(score > best_score)
			best = site
			best_score = score
	return best

/// Habits determine where people walk. Street roles determine what they do there.
/datum/controller/subsystem/cyberpunk_city_ai
	var/list/cyb_street_roles

/datum/controller/subsystem/cyberpunk_city_ai/proc/cyb_assign_street_role(mob/living/carbon/human/cyberpunk_npc/npc)
	if(!length(cyb_street_roles))
		// One shuffled batch for the existing population, including ordinary people.
		cyb_street_roles = list("pickpocket", "wealthy", "beggar", "prophet", "looter", "troublemaker", "streamer", "informant", "musician", "paranoid")
		if(prob(20))
			cyb_street_roles += "unstable"
		while(length(cyb_street_roles) < max_bystanders)
			cyb_street_roles += "ordinary"
	var/role = npc.cp13_initial_role
	if(role)
		if(!cyb_street_roles.Remove(role))
			cyb_street_roles.Remove("ordinary")
	else
		role = pick_n_take(cyb_street_roles)
	if(role != "ordinary" && role != "netrunner")
		npc.cyb_adopt_street_role(role)

/mob/living/carbon/human
	/// One roll per potential victim, shared by all nearby street thieves.
	var/tmp/cyb_pickpocket_check_at = 0

/mob/living/carbon/human/cyberpunk_npc
	var/cyb_street_role
	/// Optional map casting. These residents also count towards max_bystanders.
	var/cp13_initial_role
	var/turf/cyb_street_post
	var/cyb_street_action_at = 0
	var/cyb_street_rumor
	var/cyb_rumor_until = 0
	var/cyb_fled_until = 0

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_adopt_street_role(role)
	if(cyb_street_role || client || mind?.key || cyberpunk_staff_slot || !istype(src, /mob/living/carbon/human/cyberpunk_npc/bystander))
		return FALSE
	cyb_street_role = role
	cyberpunk_ambient_phrase_key = role
	switch(role)
		if("wealthy")
			cyb_outing = "shop"
			equip_to_slot_or_del(new /obj/item/clothing/suit/jacket/leather(src), ITEM_SLOT_OCLOTHING, initial = TRUE)
			equip_to_slot_or_del(new /obj/item/holochip(src, rand(100, 250)), ITEM_SLOT_LPOCKET, initial = TRUE)
			cp13_wallet()
		if("beggar", "musician")
			cyb_outing = "linger"
			if(role == "musician")
				put_in_hands(new /obj/item/instrument/guitar(src))
		if("streamer")
			put_in_hands(new /obj/item/camera(src))
		if("informant")
			equip_to_slot_or_del(new /obj/item/clothing/suit/toggle/jacket/trenchcoat(src), ITEM_SLOT_OCLOTHING, initial = TRUE)
		if("unstable")
			var/obj/item/organ/cyberimp/brain/pain_editor/editor = new
			editor.Insert(src, special = TRUE)
		if("paranoid")
			cyb_outing = "local"
	if(role == "wealthy" || role == "beggar" || role == "musician" || role == "paranoid")
		cyb_set_walk_profile()
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_street_available()
	if(!cyb_street_role || !ai_controller || client || mind?.key || cyberpunk_staff_slot || !isturf(loc))
		return FALSE
	var/task = ai_controller.blackboard[BB_CP_CITY_TASK]
	if((task && task != CP_AI_TASK_PATROL) || cyb_train || cyb_station || cyb_boarding || sleight_attempt)
		return FALSE
	return stat == CONSCIOUS && !incapacitated && !combat_mode && !cyberpsychosis_active && !pulledby && !handcuffed && !cyberpunk_has_active_threat() && ai_controller.blackboard[BB_CP_PANIC_UNTIL] <= world.time

/// Called on the normal city pulse. No per-step searches for targets.
/mob/living/carbon/human/cyberpunk_npc/proc/cyb_street_activity(list/players)
	if(world.time < cyb_street_action_at || !(cyb_street_role in list("pickpocket", "troublemaker", "looter", "paranoid", "musician")) || !cyb_street_available())
		return
	switch(cyb_street_role)
		if("pickpocket", "troublemaker")
			for(var/mob/living/carbon/human/person in players)
				if(!person.client || !isturf(person.loc) || person.z != z || get_dist(src, person) != 1 || person.incapacitated || !Adjacent(person) || !can_see(src, person, 1))
					continue
				if(cyb_street_role == "pickpocket")
					if(!cyb_reserve_pocket_check(person))
						continue
					if(prob(10) && !cp13_risky_mark(person) && cp13_escape_point(person))
						cyb_try_pockets(person)
				else
					if(person.cp13_demand_at > world.time)
						continue
					cyb_street_action_at = world.time + 5 MINUTES
					if(prob(10))
						INVOKE_ASYNC(src, PROC_REF(cp13_demand), person)
						return
					var/turf/landing = get_step(person, get_dir(src, person))
					if(prob(10) && !cp13_risky_mark(person) && person.body_position == STANDING_UP && !person.buckled && cyb_stopping_place(landing) && landing.can_cross_safely(person))
						say("С дороги!")
						disarm(person)
				return
		if("looter", "paranoid", "musician")
			if(!SScyberpunk_city_ai.traffic_near_players(src, players, 10))
				return
			if(cyb_street_role == "musician")
				if(cyb_street_post != loc)
					return
				var/obj/item/instrument/guitar/guitar = get_active_held_item()
				if(istype(guitar) && !guitar.song.playing)
					cyb_street_action_at = world.time + 1 MINUTES
					guitar.song.lines = list(pick("C3-E3-G3,G3,E3,D3,A2-C3-E3,E3,D3,C3", "D3-F3-A3,A3,G3,F3,C3-E3-G3,E3,D3,C3"))
					INVOKE_ASYNC(guitar.song, TYPE_PROC_REF(/datum/song, start_playing), src)
				return
			if(cyb_street_role == "paranoid")
				for(var/mob/living/carbon/human/cyberpunk_npc/officer in view(4, src))
					if(officer.cyberpunk_staff_slot?.role == "police" && officer.stat == CONSCIOUS)
						cyb_leave_scene(officer)
						return
				return
			if(get_active_held_item())
				return
			for(var/mob/living/carbon/human/body in orange(1, src))
				if(body.stat == DEAD && Adjacent(body) && cyb_try_pockets(body))
					return
			for(var/obj/item/holochip/money in range(1, src))
				if(isturf(money.loc) && Adjacent(money))
					money.attack_hand(src)
					return

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_reserve_pocket_check(mob/living/carbon/human/person)
	if(world.time < person.cyb_pickpocket_check_at || world.time < cyb_street_action_at || get_active_held_item() || (!person.l_store && !person.r_store))
		return FALSE
	person.cyb_pickpocket_check_at = world.time + 10 MINUTES
	cyb_street_action_at = world.time + 10 MINUTES
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_try_pockets(mob/living/carbon/human/person)
	if(!cyb_street_available() || person == src || get_active_held_item() || !Adjacent(person) || !can_perform_action(person, NEED_HANDS | FORBID_TELEKINESIS_REACH))
		return FALSE
	if(!person.l_store && !person.r_store)
		return FALSE
	var/datum/cp13_sleight/street/attempt = new(src, person)
	sleight_attempt = attempt
	if(!attempt.can_continue() || !attempt.start())
		qdel(attempt)
		return FALSE
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_leave_scene(mob/living/danger)
	if(!cyb_street_available() || QDELETED(danger) || danger.z != z || buckled)
		return
	cyb_street_action_at = max(cyb_street_action_at, world.time + 30 SECONDS)
	var/turf/best = cp13_escape_point(danger)
	if(best)
		cyb_fled_until = world.time + 5 SECONDS
		ai_controller.CancelActions()
		ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, best, null, null, 3 SECONDS)

/mob/living/carbon/human/cyberpunk_npc/proc/cp13_escape_point(mob/living/danger)
	var/turf/best
	var/best_distance = get_dist(src, danger)
	for(var/attempt in 1 to 12)
		var/turf/site = locate(x + rand(-7, 7), y + rand(-7, 7), z)
		if(!cyb_stopping_place(site) || get_dist(site, danger) <= best_distance || !site.can_cross_safely(src))
			continue
		best = site
		best_distance = get_dist(site, danger)
	return best

/// Reuse the existing witness pass. No knowledge of incidents through walls.
/mob/living/carbon/human/cyberpunk_npc/proc/cyb_witness_street_event(turf/scene, reason)
	if(world.time < cyb_street_action_at || !cyb_street_available() || is_blind() || !can_see(src, scene, 7))
		return
	switch(cyb_street_role)
		if("informant")
			cyb_street_rumor = "В районе «[get_area_name(scene)]» недавно было неспокойно. Причина — [reason]."
			cyb_rumor_until = world.time + 10 MINUTES
			cyb_street_action_at = world.time + 30 SECONDS
		if("streamer")
			var/obj/item/camera/camera = get_active_held_item()
			if(!istype(camera))
				return
			cyb_street_action_at = world.time + 2 MINUTES
			face_atom(scene)
			if(camera.attempt_picture(scene, src))
				SScyberpunk_city_ai.cp13_file_report(scene, reason)
				INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, say), "Видели? Всё попало в кадр!")

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_offer_street_service(mob/living/customer)
	if(!customer.client || !cyb_street_available() || customer.incapacitated || !Adjacent(customer))
		return FALSE
	if(cyb_street_role == "informant")
		if(!cyb_street_rumor || cyb_rumor_until <= world.time)
			return FALSE
	else if(cyb_street_role != "beggar" && cyb_street_role != "musician")
		return FALSE
	INVOKE_ASYNC(src, PROC_REF(cyb_street_payment), customer)
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_street_payment(mob/living/customer)
	var/rumor = cyb_street_role == "informant" ? cyb_street_rumor : null
	var/title = rumor ? "Узнать о происшествии" : (cyb_street_role == "musician" ? "Оставить чаевые" : "Подать милостыню")
	var/price = rumor ? 25 : 5
	var/datum/bank_account/payer = customer.get_bank_account()
	if(!payer)
		to_chat(customer, span_warning("Личный счёт недоступен."))
		return
	if(tgui_alert(customer, "[title] за [price] кр.?", real_name, list("Заплатить", "Отмена")) != "Заплатить")
		return
	if(QDELETED(src) || QDELETED(customer) || !customer.client)
		return
	cyb_finish_street_payment(customer, payer, rumor)

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_finish_street_payment(mob/living/customer, datum/bank_account/payer, rumor)
	if(QDELETED(customer) || customer.incapacitated || customer.combat_mode || !isturf(customer.loc) || !Adjacent(customer) || !cyb_street_available() || QDELETED(payer) || customer.get_bank_account() != payer)
		return FALSE
	if(rumor ? cyb_street_role != "informant" : !(cyb_street_role in list("beggar", "musician")))
		return FALSE
	if(rumor && (cyb_street_rumor != rumor || world.time >= cyb_rumor_until))
		to_chat(customer, span_notice("Сведения уже устарели."))
		return FALSE
	if(!cyberpunk_city_meal_account)
		cyberpunk_city_meal_account = new(real_name, null, 1, FALSE)
	if(!cyberpunk_city_meal_account.transfer_money(payer, rumor ? 25 : 5, rumor ? "Сведения" : "Пожертвование"))
		to_chat(customer, span_warning("Перевод не прошёл."))
		return FALSE
	if(rumor)
		to_chat(customer, span_notice("[real_name] шепчет вам: «[rumor]»"))
		cyb_street_rumor = null
	else
		say("Спасибо!")
	return TRUE

/datum/controller/subsystem/cyberpunk_city_ai/proc/maintain_roaming(list/residents, list/active_players)
	var/list/reserved = list()
	var/list/counters = list()
	for(var/mob/living/carbon/human/cyberpunk_npc/vendor/seller in city_scheduled_npcs)
		if(seller.cyberpunk_vendor_is_open())
			counters += get_turf(seller)
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in residents)
		var/turf/destination = npc.ai_controller?.blackboard[BB_CP_ROUTE_TARGET]
		if(isturf(destination))
			reserved[destination] = TRUE
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in residents)
		if(npc.cp13_visit || npc.cp13_demand_pending)
			continue
		if(npc.cp13_net_until)
			npc.cp13_net_walk()
			continue
		if(npc.cyb_street_role && length(active_players))
			npc.cyb_street_activity(active_players)
		if(!can_roam(npc) || npc.cyb_boarding || npc.sleight_attempt || npc.cyberpsychosis_active)
			continue
		if(!npc.cyb_outing)
			npc.cyb_pick_habits()
			if(istype(npc, /mob/living/carbon/human/cyberpunk_npc/bystander))
				cyb_assign_street_role(npc)
		if(npc.cyb_street_post == npc.loc)
			continue
		if(npc.cp13_demand_pending || npc.cp13_seek_service() || (npc.cp13_net_at && npc.cp13_net_walk()) || npc.cp13_seek_taxi(reserved))
			continue
		if(npc.cyb_train || npc.cyb_station)
			if(npc.cyb_continue_trip())
				continue
		var/turf/site
		if(npc.cyb_outing == "metro" && world.time >= npc.cyb_next_trip)
			site = npc.cyb_pick_platform(reserved)
		if(npc.cyb_outing == "shop" && npc.ai_controller.blackboard[BB_CP_SCHEDULE_LUNCH_DAY] != SScyberpunk_round.cyberpunk_round_day)
			for(var/turf/counter as anything in counters)
				if(counter.z != npc.z || get_dist(counter, npc) > 22 || get_dist(npc.cyb_neighborhood, counter) > npc.cyb_walk_radius)
					continue
				for(var/direction in GLOB.cardinals)
					var/turf/queue = get_step(counter, direction)
					if(!reserved[queue] && !(queue in npc.cyb_recent_stops) && cyb_stopping_place(queue) && queue.Adjacent(counter))
						site = queue
						break
				if(site)
					break
		if(!site)
			site = cyb_walk_destination(npc, reserved)
		if(!site && !cyb_public_walk(get_turf(npc)) && length(sidewalks))
			// A passenger leaving the subway may be one level below the street.
			var/best = INFINITY
			for(var/attempt in 1 to 24)
				var/turf/exit = pick(sidewalks)
				if(abs(exit.z - npc.z) > 1 || reserved[exit] || !cyb_stopping_place(exit))
					continue
				var/distance = max(abs(exit.x - npc.x), abs(exit.y - npc.y)) + 15 * abs(exit.z - npc.z)
				if(distance < best)
					site = exit
					best = distance
		if(!site)
			continue
		reserved[site] = TRUE
		npc.cyb_recent_stops.Insert(1, site)
		if(length(npc.cyb_recent_stops) > 4)
			npc.cyb_recent_stops.Cut(5)
		var/pause = rand(2 SECONDS, 5 SECONDS)
		if(street_stops[site])
			pause = rand(5 SECONDS, 10 SECONDS)
		if(npc.cyb_outing == "linger")
			pause += rand(4 SECONDS, 10 SECONDS)
		npc.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, site, null, null, pause)

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_at_street_stop()
	if(cp13_visit)
		return
	var/datum/weakref/fixture_ref = SScyberpunk_city_ai.street_stops[loc]
	var/obj/fixture = fixture_ref?.resolve()
	if(fixture && Adjacent(fixture))
		face_atom(fixture)
	if(cyberpunk_staff_slot)
		if(!fixture)
			setDir(turn(dir, pick(-90, 90)))
		return
	if(!cyb_outing)
		return
	if(cyb_street_role == "beggar" || cyb_street_role == "musician")
		if(isturf(loc) && cyb_public_walk(loc) && !SScyberpunk_city_ai.curbs[loc] && !SScyberpunk_city_ai.crossings[loc] && !(locate(/obj/machinery/door) in loc) && !(locate(/obj/structure/stairs) in loc))
			cyb_street_post = get_turf(src)
		return
	if(cyb_outing == "shop" && ai_controller.blackboard[BB_CP_SCHEDULE_LUNCH_DAY] != SScyberpunk_round.cyberpunk_round_day)
		for(var/mob/living/carbon/human/cyberpunk_npc/vendor/seller in orange(1, src))
			if(Adjacent(seller) && cyberpunk_buy_city_lunch(SScyberpunk_round.cyberpunk_round_day))
				face_atom(seller)
				return
	if(istype(fixture, /obj/structure/chair) && !length(fixture.buckled_mobs) && !pulledby && !buckled && !client)
		var/obj/structure/chair/seat = fixture
		if(seat.anchored && !(locate(/mob/living) in seat.loc) && seat.buckle_mob(src, check_loc = FALSE))
			addtimer(CALLBACK(src, PROC_REF(cyb_leave_seat), WEAKREF(seat)), rand(4 SECONDS, 8 SECONDS))
			return
	if(fixture)
		return
	for(var/mob/living/carbon/human/cyberpunk_npc/neighbor in orange(2, src))
		if(neighbor.client || neighbor.stat != CONSCIOUS || neighbor.cyberpunk_staff_slot || !can_see(src, neighbor, 2))
			continue
		face_atom(neighbor)
		if(world.time >= cyberpunk_next_schedule_emote && prob(25) && ai_controller.has_nearby_ai_player())
			cyberpunk_next_schedule_emote = world.time + 2 MINUTES
			say(pick("Здорово.", "Как смена?", "До встречи."), forced = "city greeting")
		break

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_leave_seat(datum/weakref/reference)
	var/obj/structure/chair/seat = reference?.resolve()
	if(seat && buckled == seat && !client)
		seat.unbuckle_mob(src, can_fall = FALSE)

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_pick_platform(list/reserved)
	cyb_next_trip = world.time + 1 MINUTES
	var/obj/effect/landmark/cyberpunk_metro_stop/closest
	var/best_distance = INFINITY
	var/turf/platform
	for(var/obj/effect/landmark/cyberpunk_metro_stop/stop as anything in GLOB.cyberpunk_metro_stops)
		if(abs(z - stop.z) > 1 || !cyberpunk_metro_train_for_route(stop.route_id))
			continue
		var/distance = max(abs(x - stop.x), abs(y - stop.y))
		if(distance > 36 || distance >= best_distance)
			continue
		// Wait on the platform, clear of the glass platform doors.
		var/side = get_dir(stop, stop.get_exit_turf())
		var/turf/site = get_step(get_step(stop, side), side)
		if(!site || reserved[site] || !cyberpunk_turf_is_clear_for_city_spawn(site) || cyberpunk_metro_rail_at(site, stop.route_id))
			continue
		closest = stop
		best_distance = distance
		platform = site
	if(closest)
		cyb_station = WEAKREF(closest)
		cyb_next_trip = world.time + 2 MINUTES
	return platform

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_continue_trip()
	var/obj/effect/landmark/cyberpunk_metro_stop/stop = cyb_station?.resolve()
	var/obj/structure/cyberpunk_metro_train/train = cyb_train?.resolve()
	if(train)
		var/obj/effect/landmark/cyberpunk_metro_interior/interior = cyberpunk_metro_interior_landmark(train.route_id, train.train_id)
		if(interior && z == interior.z && get_dist(src, interior) <= 6)
			if(train.state != "docked" || train.current_stop == stop || !train.exit_passenger(src))
				return TRUE
			cyb_neighborhood = get_turf(src)
		cyb_train = null
		cyb_station = null
		cyb_next_trip = world.time + 3 MINUTES
		return FALSE
	if(!stop || stop.z != z || get_dist(src, stop) > 2 || world.time >= cyb_next_trip)
		cyb_station = null
		return FALSE
	for(var/obj/structure/cyberpunk_metro_train/candidate as anything in GLOB.cyberpunk_metro_trains)
		if(!candidate.is_controller || candidate.state != "docked" || candidate.current_stop != stop)
			continue
		if(Adjacent(candidate))
			INVOKE_ASYNC(src, PROC_REF(cyb_board_metro), candidate)
		else if(get_dist(src, candidate) == 2 && candidate.next_departure_at > world.time + 5 SECONDS)
			var/turf/doorway = get_step(src, get_dir(src, candidate))
			if(doorway && !cyberpunk_metro_rail_at(doorway, stop.route_id) && !(locate(/mob/living) in doorway))
				ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, doorway, null, null, 1 SECONDS)
		break
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyb_board_metro(obj/structure/cyberpunk_metro_train/train)
	cyb_boarding = TRUE
	if(!client && train.board_passenger(src, train))
		cyb_train = WEAKREF(train)
	cyb_boarding = FALSE

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_ambient_speech(list/active_players, list/residents)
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
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in residents)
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
	if(!npc || QDELETED(npc) || npc.cyberpunk_staff_slot || npc.cyberpunk_stationary_npc || npc.client || npc.mind?.key || npc.stat != CONSCIOUS || !isturf(npc.loc))
		return FALSE
	if(istype(npc, /mob/living/carbon/human/cyberpunk_npc/vendor))
		return FALSE
	if(!(npc.mobility_flags & MOBILITY_MOVE) || npc.pulledby || npc.buckled)
		return FALSE
	var/datum/ai_controller/controller = npc.ai_controller
	if(!controller || controller.blackboard[BB_CP_SCHEDULE_REGISTERED] || controller.blackboard_key_exists(BB_CP_CITY_TASK) || controller.blackboard_key_exists(BB_CP_THREAT_TARGET))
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

/obj/effect/landmark/cyberpunk_city_point/staff_genetics
	purpose = "staff_genetics"
	var/datum/weakref/sample_ref

/obj/effect/landmark/cyberpunk_city_point/staff_genetics/proc/sequence_sample(mob/living/carbon/human/cyberpunk_npc/npc)
	var/obj/machinery/computer/dna_console/console = locate() in get_turf(src)
	var/obj/machinery/dna_scannernew/scanner = console?.connected_scanner
	if(!console?.is_operational || !scanner?.is_operational || !console.stored_research)
		return FALSE
	var/mob/living/carbon/human/species/monkey/subject = sample_ref?.resolve()
	if(!subject)
		if(scanner.occupant)
			return FALSE
		if(!scanner.state_open)
			scanner.open_machine()
		subject = new(get_turf(scanner))
		sample_ref = WEAKREF(subject)
		scanner.close_machine(subject)
	if(subject.stat == DEAD || subject.mind?.key || scanner.occupant != subject || !console.can_modify_occupant())
		return FALSE
	var/list/candidates = subject.dna.mutation_index - console.stored_research.discovered_mutations
	candidates -= subject.dna.species.inert_mutation
	if(!length(candidates))
		return FALSE
	var/path = pick(candidates)
	var/datum/mutation/mutation = GET_INITIALIZED_MUTATION(path)
	if(!mutation)
		return FALSE
	npc.ai_controller.cyberpunk_staff_activity("genetics", "Начинаю анализ генома образца.")
	if(!subject.dna.get_mutation(path))
		subject.dna.add_mutation(path, list(MUTATION_SOURCE_ACTIVATED))
	return console.check_discovery(mutation.alias)

/obj/effect/landmark/cyberpunk_city_point/staff_xenobio
	purpose = "staff_xenobio"
	var/specimen_type = /mob/living/basic/slime
	var/next_specimen = 0

/obj/effect/landmark/cyberpunk_city_point/staff_xenobio/proc/raise_specimen(mob/living/carbon/human/cyberpunk_npc/npc)
	if(world.time < next_specimen)
		return FALSE
	next_specimen = world.time + 3 MINUTES
	var/count = 0
	for(var/mob/living/basic/specimen in range(5, src))
		if(istype(specimen, specimen_type) && specimen.stat != DEAD && get_area(specimen) == get_area(src) && ++count >= 12)
			return FALSE
	var/turf/nursery = get_turf(src)
	if(!nursery || nursery.density)
		return FALSE
	new specimen_type(nursery)
	npc.ai_controller.cyberpunk_staff_activity("xenobiology", "Переношу новый образец в вольер.")
	return TRUE

/obj/effect/landmark/cyberpunk_city_point/staff_robotics/proc/assemble_guard(mob/living/carbon/human/cyberpunk_npc/npc)
	if(world.time < next_assembly)
		return FALSE
	next_assembly = world.time + 3 MINUTES
	var/list/datum/cyberpunk_city_staff_slot/robots = SScyberpunk_city_ai.ryaznov_robots
	for(var/datum/cyberpunk_city_staff_slot/slot as anything in robots.Copy())
		var/mob/living/carbon/human/cyberpunk_npc/body = slot.occupant?.resolve()
		if(body && body.stat != DEAD)
			continue
		robots -= slot
		if(body)
			body.cyberpunk_staff_slot = null
		qdel(slot)
	if(length(robots) >= 6)
		return FALSE
	var/turf/assembly = get_turf(src)
	if(!assembly || assembly.is_blocked_turf())
		return FALSE
	var/datum/cyberpunk_city_staff_slot/slot = new(length(robots) + 1, "guard", CYBERPUNK_CORP_RYAZNOV, /mob/living/carbon/human/cyberpunk_npc/corporate_guard/ryaznov_robot, list(assembly))
	var/mob/living/carbon/human/cyberpunk_npc/robot = new /mob/living/carbon/human/cyberpunk_npc/corporate_guard/ryaznov_robot(assembly, CYBERPUNK_CORP_RYAZNOV, slot)
	slot.occupant = WEAKREF(robot)
	robot.ai_controller?.set_blackboard_key(BB_CP_STAFF_POST, assembly)
	robots += slot
	npc.ai_controller.cyberpunk_staff_activity("robotics", "Проверка завершена. Робот охраны заступает на пост.")
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/corporate_guard/ryaznov_robot
	name = "охранный робот Рязнова"

/mob/living/carbon/human/cyberpunk_npc/corporate_guard/ryaznov_robot/Initialize(mapload, assigned_corporation, datum/cyberpunk_city_staff_slot/assigned_slot)
	. = ..()
	set_species(/datum/species/ipc, pref_load = TRUE)
	real_name = "Рязнов ОР-[assigned_slot?.number || 0]"
	name = real_name

/datum/ai_controller/proc/cyb_evacuate_patient(mob/living/carbon/human/cyberpunk_npc/npc, mob/living/carbon/human/patient)
	var/obj/effect/landmark/cyberpunk_city_point/clinic = cyb_find_staff_clinic(npc)
	if(!clinic || !cyb_can_evacuate_patient(patient, SScyberpunk_corporations.cyberpunk_corporations[npc.cyberpunk_corporation_id]))
		return FALSE
	if(patient.stat != SOFT_CRIT && patient.stat != HARD_CRIT && !cyb_staff_can_treat(patient))
		return FALSE
	if(!npc.fireman_carry(patient) || patient.buckled != npc)
		return FALSE
	var/turf/post = blackboard[BB_CP_STAFF_POST]
	cyberpunk_assign_city_task(CP_AI_TASK_WORK, null, clinic, null, null, 4 MINUTES, post)
	set_blackboard_key("cp_staff_clinic_patient", patient)
	set_blackboard_key(BB_CP_STAFF_DUTY, "clinic")
	set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, world.time + 5 MINUTES)
	return TRUE

/datum/ai_controller/proc/cyb_treat_in_clinic(mob/living/carbon/human/cyberpunk_npc/npc, atom/clinic)
	var/mob/living/carbon/human/patient = blackboard["cp_staff_clinic_patient"]
	clear_blackboard_key("cp_staff_clinic_patient")
	if(!patient || patient.buckled != npc)
		return FALSE
	npc.unbuckle_mob(patient, force = TRUE)
	if(patient.stat == DEAD)
		return FALSE
	patient.forceMove(get_turf(clinic))
	var/obj/machinery/stasis/bed = locate() in get_turf(clinic)
	if(bed?.is_operational)
		bed.buckle_mob(patient, force = TRUE)
	cyberpunk_staff_activity("treatment", "Пациент в медблоке. Начинаю лечение.")
	var/duration = cyb_staff_medical_provider(npc.cyberpunk_corporation_id) ? 1 MINUTES : 3 MINUTES
	var/treated = do_after(npc, duration, target = patient, timed_action_flags = DO_AFTER_DEFER_STAMINA_COST) && !QDELETED(patient) && patient.stat != DEAD && !blackboard[BB_CP_THREAT_TARGET]
	if(treated)
		patient.fully_heal(HEAL_DAMAGE | HEAL_WOUNDS | HEAL_BLOOD | HEAL_ORGANS)
	if(bed && patient?.buckled == bed)
		bed.unbuckle_mob(patient, force = TRUE)
	return treated

/datum/ai_controller/proc/cyb_repair_at_workplace(mob/living/carbon/human/cyberpunk_npc/npc, atom/target)
	var/obj/machinery/machine = target
	if(istype(machine))
		if(cyb_staff_machine_company(machine) != npc.cyberpunk_corporation_id)
			return FALSE
		if(!cyb_staff_machine_needs_repair(machine))
			return TRUE
	var/obj/machinery/vending/vendor = target
	if(istype(vendor) && vendor.tilted)
		cyberpunk_staff_activity("right_vendor", "Поднимаю упавший торговый автомат.")
		if(!do_after(npc, 5 SECONDS, target = vendor) || QDELETED(vendor) || blackboard[BB_CP_THREAT_TARGET] || vendor.throwing || cyb_staff_machine_company(vendor) != npc.cyberpunk_corporation_id)
			return FALSE
		if(vendor.tilted)
			vendor.untilt(npc)
		return TRUE
	var/duration = npc.cyberpunk_corporation_id == CYBERPUNK_CORP_RYAZNOV ? 1 MINUTES : 2.5 MINUTES
	cyberpunk_staff_activity("repair", "Начинаю ремонт оборудования.")
	if(!do_after(npc, duration, target = target, timed_action_flags = DO_AFTER_DEFER_STAMINA_COST) || QDELETED(target) || blackboard[BB_CP_THREAT_TARGET])
		return FALSE
	if(istype(target, /obj/machinery/power/apc))
		return cyb_ryaznov_service_apc(npc, target)
	if(istype(target, /obj/machinery/power/smes))
		return cyb_ryaznov_service_smes(npc, target)
	var/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/point = target
	if(istype(point))
		return point.fix_network(npc)
	return istype(machine) && cyb_staff_machine_company(machine) == npc.cyberpunk_corporation_id && cyb_staff_restore_machine(machine)

/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure
	purpose = "staff_infrastructure"
	var/pipe_type
	var/pipe_direction
	var/pipe_layer
	var/pipe_color

/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/LateInitialize()
	var/obj/machinery/atmospherics/pipe/pipe = locate() in loc
	if(pipe)
		pipe_type = pipe.type
		pipe_direction = pipe.dir
		pipe_layer = pipe.piping_layer
		pipe_color = pipe.pipe_color

/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/proc/needs_repair()
	var/turf/tile = get_turf(src)
	if(!tile || isclosedturf(tile) || is_space_or_openspace(tile))
		return FALSE
	if(pipe_type)
		var/obj/machinery/atmospherics/pipe/pipe = locate() in tile
		return !pipe || (pipe.uses_integrity && pipe.get_integrity() < pipe.max_integrity)
	return !(locate(/obj/structure/cable) in tile)

/obj/effect/landmark/cyberpunk_city_point/staff_infrastructure/proc/fix_network(mob/living/carbon/human/cyberpunk_npc/npc)
	if(!needs_repair())
		return FALSE
	var/turf/tile = get_turf(src)
	npc.ai_controller.cyberpunk_staff_activity("network", "Осматриваю повреждённый участок сети.")
	if(!do_after(npc, 5 SECONDS, target = src) || QDELETED(npc) || QDELETED(src) || !needs_repair() || !npc.Adjacent(src))
		return FALSE
	if(pipe_type)
		var/obj/machinery/atmospherics/pipe/pipe = locate() in tile
		if(pipe)
			return pipe.repair_damage(30) > 0
		var/obj/item/stack/sheet/iron/stock = locate() in npc.contents
		if(!stock?.use(1))
			return FALSE
		pipe = new pipe_type(tile, TRUE, pipe_direction)
		pipe.on_construction(npc, pipe_color, pipe_layer)
		return TRUE
	var/obj/item/stack/cable_coil/coil = locate() in npc.contents
	coil?.place_turf(tile, npc)
	return !!(locate(/obj/structure/cable) in tile)

/area/cyberpunk/city/corporate/starlight/staff_mine
	name = "Шахта Старлайт"
	cyberpunk_corporate_protected = FALSE
	requires_power = FALSE
	outdoors = FALSE

/// Open ground below the mountain. Only this area belongs to the overmap sector.
/area/cyberpunk/city/corporate/starlight/staff_mine/foothills
	name = "Предгорья шахты Старлайт"
	outdoors = TRUE

/area/cyberpunk/city/corporate/starlight/staff_mine/caverns
	name = "Выработки шахты Старлайт"
	map_generator = /datum/map_generator/cave_generator/starlight_mine
	area_flags_mapping = CAVES_ALLOWED

/// Lavaland's BSP and cellular smoothing, restricted to the mapped cavern area.
/area/cyberpunk/city/corporate/starlight/staff_mine/caverns/lower
	name = "Нижние выработки Старлайта"
	map_generator = /datum/map_generator/cave_generator/starlight_mine/lower

/area/cyberpunk/city/corporate/starlight/staff_mine/deep
	name = "Нижний ярус шахты Старлайт"

/datum/map_generator/cave_generator/starlight_mine
	name = "Starlight mine cave generator"
	weighted_open_turf_types = list(/turf/open/misc/asteroid/basalt = 1)
	weighted_closed_turf_types = list(/turf/closed/mineral/random/high_chance/volcanic/starlight_mine = 1)
	min_bsp_size = 17
	corridor_width = 2
	loop_percent = 22
	edges_are_alive = FALSE

/datum/map_generator/cave_generator/starlight_mine/lower
	name = "Starlight lower mine cave generator"
	min_bsp_size = 12
	corridor_width = 1
	room_fill_percent = 44
	loop_percent = 14

/datum/map_generator/cave_generator/starlight_mine/generate_terrain(list/turfs, area/generate_in)
	var/list/bounds = GLOB.cyberpunk_city_map_bounds["[generate_in.z]"]
	if(!bounds)
		return ..()
	var/list/interior = list()
	var/x_phase = rand(0, 359)
	var/y_phase = rand(0, 359)
	for(var/turf/tile as anything in turfs)
		var/x_edge = 4 + round(3 * sin(tile.y * 7 + x_phase) + 2 * cos(tile.y * 19 + x_phase))
		var/y_edge = 4 + round(3 * sin(tile.x * 9 + y_phase) + 2 * cos(tile.x * 17 + y_phase))
		if(tile.x < bounds[MAP_MINX] + x_edge || tile.x > bounds[MAP_MAXX] - x_edge || tile.y > bounds[MAP_MAXY] - y_edge || tile.y < bounds[MAP_MINY] + y_edge)
			new /turf/closed/indestructible/rock(tile)
		else
			interior += tile
		CHECK_TICK
	return ..(interior, generate_in)

/turf/closed/mineral/random/high_chance/volcanic/starlight_mine
	turf_type = /turf/open/misc/asteroid/basalt
	baseturfs = /turf/open/misc/asteroid/basalt
	initial_gas_mix = OPENTURF_DEFAULT_ATMOS

/obj/machinery/door/airlock/mining/starlight_toll
	name = "шлюз шахты Старлайт"
	desc = "Шахта Старлайт. Вход для посетителей стоит 300 кредитов. Сотрудники проходят бесплатно. Выход со стороны выработок свободный."
	unres_sides = NORTH
	var/entry_fee = 300

/obj/machinery/door/airlock/mining/starlight_toll/allowed(mob/accessor)
	if(emergency)
		return TRUE
	var/mob/living/person = accessor
	if(!istype(person))
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/npc = person
	if(istype(npc) && npc.cyberpunk_corporation_id == CYBERPUNK_CORP_STARLIGHT)
		return TRUE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	return !!corporation?.get_employee(person)

/obj/machinery/door/airlock/mining/starlight_toll/check_access(obj/item/card)
	return FALSE

/obj/machinery/door/airlock/mining/starlight_toll/check_access_list(list/access_list)
	return FALSE

/obj/machinery/door/airlock/mining/starlight_toll/attack_hand(mob/user, list/modifiers)
	if(!isliving(user) || modifiers?[RIGHT_CLICK] || !density || allowed(user) || unrestricted_side(user))
		return ..()
	request_paid_entry(user)
	return TRUE

/obj/machinery/door/airlock/mining/starlight_toll/attackby(obj/item/used_item, mob/living/user, list/modifiers, list/attack_modifiers)
	var/obj/item/card/id/payment_card = used_item
	if(!istype(payment_card) || user.combat_mode)
		return ..()
	if(!density || operating)
		return TRUE
	if(allowed(user) || unrestricted_side(user))
		try_to_activate_door(user)
	else
		request_paid_entry(user, payment_card)
	return TRUE

/obj/machinery/door/airlock/mining/starlight_toll/open(forced = DEFAULT_DOOR_CHECKS)
	var/was_closed = density
	. = ..()
	if(. && was_closed && !QDELETED(src))
		autoclose_in(5 SECONDS)

/obj/machinery/door/airlock/mining/starlight_toll/proc/can_pay_for_entry(mob/living/user, obj/item/card/id/payment_card)
	return !QDELETED(src) && !QDELETED(user) && density && !operating && !locked && !welded && !seal && !cycle_pump && try_to_force_door_open(DEFAULT_DOOR_CHECKS) && Adjacent(user) && (!payment_card || (!QDELETED(payment_card) && user.is_holding(payment_card))) && user.can_perform_action(src, NEED_HANDS)

/obj/machinery/door/airlock/mining/starlight_toll/proc/request_paid_entry(mob/living/user, obj/item/card/id/payment_card)
	if(!can_pay_for_entry(user, payment_card))
		return
	var/datum/bank_account/payer = payment_card ? payment_card.registered_account : user.get_bank_account()
	if(QDELETED(payer))
		to_chat(user, span_warning("Для оплаты нужен банковский счёт."))
		return
	var/choice = tgui_alert(user, "Списать [entry_fee] кредитов со счёта «[payer.account_holder]» за вход в шахту?", name, list("Оплатить", "Отмена"))
	if(choice != "Оплатить" || !can_pay_for_entry(user, payment_card))
		return
	if(allowed(user) || unrestricted_side(user))
		open()
		return
	if(QDELETED(payer) || payer != (payment_card ? payment_card.registered_account : user.get_bank_account()))
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	if(!corporation || !payer.adjust_money(-entry_fee, "Старлайт: вход в шахту"))
		to_chat(user, span_warning("Платёж не прошёл. Проверьте баланс и доступность банка."))
		return
	add_fingerprint(user)
	if(open() && !QDELETED(src))
		corporation.add_funds(entry_fee, "Вход в шахту")
		return
	payer.adjust_money(entry_fee, "Старлайт: возврат платы за вход")
	to_chat(user, span_warning("Шлюз не открылся. Плата возвращена."))

/// The outpost and landing area stay safe during a cave gas release.
/area/cyberpunk/city/corporate/starlight/staff_mine/refuge
	name = "Шахта Старлайт · герметичный аванпост"

/datum/weather/starlight_mine_gas
	name = "Токсичный выброс в шахте"
	desc = "Токсичный туман заполняет выработки. Выйдите в предгорья или укройтесь в развёрнутой герметичной капсуле."
	area_type = /area/cyberpunk/city/corporate/starlight/staff_mine
	protected_areas = list(
		/area/cyberpunk/city/corporate/starlight/staff_mine/foothills,
		/area/cyberpunk/city/corporate/starlight/staff_mine/refuge,
	)
	target_trait = "Starlight mine gas"
	probability = 100
	weather_flags = WEATHER_MOBS | WEATHER_INDOORS | WEATHER_BAROMETER
	telegraph_duration = 45 SECONDS
	telegraph_message = span_boldwarning("Поднимается токсичный газ. До выброса 45 секунд. Выйдите в предгорья или укройтесь в герметичной капсуле!")
	telegraph_overlay = "light_ash"
	weather_message = span_userdanger("Токсичный туман накрыл выработки шахты!")
	weather_duration_lower = 45 SECONDS
	weather_duration_upper = 1 MINUTES
	weather_overlay = "ash_storm"
	weather_color = "#99b068"
	weather_alpha = 105
	use_glow = FALSE
	end_duration = 8 SECONDS
	end_overlay = "light_ash"
	end_message = span_notice("Токсичный туман рассеялся.")

/datum/weather/starlight_mine_gas/can_weather_act_mob(mob/living/victim)
	return iscarbon(victim) && victim.stat != DEAD && ..()

/datum/weather/starlight_mine_gas/weather_act_mob(mob/living/victim)
	victim.adjust_tox_loss(1.25)
	return ..()

/obj/machinery/vending/tool/starlight_mine
	name = "Снаряжение шахты Старлайт"
	desc = "Продаёт шахтные сканеры, страховочные крюки и герметичные капсулы."
	products = list(
		/obj/item/survivalcapsule = 8,
		/obj/item/t_scanner/adv_mining_scanner = 6,
		/obj/item/flashlight = 6,
		/obj/item/climbing_hook = 12,
	)
	contraband = list()
	premium = list()
	refill_canister = null
	default_price = PAYCHECK_COMMAND
	extra_price = PAYCHECK_COMMAND
	payment_department = NO_FREEBIES

/// The inner end of the mapped passage leading in from the landing pad.
/obj/effect/landmark/cyberpunk_mine_entrance
	name = "вход в шахту Старлайт"

/obj/structure/flora/tree/pine/style_random/starlight_foothills
	name = "сосна"
	desc = "Из ствола можно заготовить древесину топором или пилой."

/obj/structure/flora/tree/pine/style_random/starlight_foothills/can_harvest(mob/user, obj/item/harvesting_item)
	if(..())
		return TRUE
	if(!harvesting_item || harvested || !harvestable || (flags_1 & HOLOGRAM_1))
		return FALSE
	if(istype(harvesting_item, /obj/item/hatchet) || istype(harvesting_item, /obj/item/fireaxe))
		return TRUE
	if(!harvesting_item.cyberpunk_weapon_assembled)
		return FALSE
	return !!(locate(/datum/cyberpunk_item_module/melee_axe_element) in harvesting_item.cyberpunk_modules) || !!(locate(/datum/cyberpunk_item_module/melee_twohand_axe_element) in harvesting_item.cyberpunk_modules)

GLOBAL_VAR(cyberpunk_mine_ecology)

/obj/effect/landmark/cyberpunk_mine_ecology
	name = "логово шахты Старлайт"
	var/list/mob/living/tracked_fauna = list()
	var/list/mob/living/ambient_fauna = list()
	var/list/dens = list()
	var/lower_z
	var/next_upper_replenishment
	var/datum/weakref/boss_ref
	var/static/list/boss_types = list(
		/mob/living/basic/mining/goliath/ancient/starlight_boss,
		/mob/living/simple_animal/hostile/megafauna/bubblegum,
		/mob/living/simple_animal/hostile/megafauna/dragon,
		/mob/living/simple_animal/hostile/megafauna/hierophant,
		/mob/living/simple_animal/hostile/megafauna/colossus,
		/mob/living/basic/boss/blood_drunk_miner,
	)
	var/list/remaining_boss_types
	var/kills = 0
	var/boss_timer
	var/population_timer

/obj/effect/landmark/cyberpunk_mine_ecology/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/effect/landmark/cyberpunk_mine_ecology/LateInitialize()
	GLOB.cyberpunk_mine_ecology = src
	var/turf/location = get_turf(src)
	var/turf/below = GET_TURF_BELOW(location)
	lower_z = below?.z
	generate_sites()
	for(var/level in list(z, lower_z))
		for(var/obj/structure/starlight_mine_den/den as anything in dens["[level]"])
			spawn_den_fauna(den)
			if(level == lower_z)
				spawn_den_fauna(den)
	population_timer = addtimer(CALLBACK(src, PROC_REF(check_population)), 25 SECONDS, TIMER_STOPPABLE)

/obj/effect/landmark/cyberpunk_mine_ecology/Destroy()
	if(GLOB.cyberpunk_mine_ecology == src)
		GLOB.cyberpunk_mine_ecology = null
	if(boss_timer)
		deltimer(boss_timer)
	if(population_timer)
		deltimer(population_timer)
	for(var/mob/living/fauna as anything in tracked_fauna)
		UnregisterSignal(fauna, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	var/mob/living/boss = boss_ref?.resolve()
	if(boss)
		UnregisterSignal(boss, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	return ..()

/obj/effect/landmark/cyberpunk_mine_ecology/proc/check_population()
	var/list/upper_miners = list()
	var/list/lower_miners = list()
	for(var/mob/living/miner in GLOB.player_list)
		if(miner.stat == DEAD || !miner.client || !istype(get_area(miner), /area/cyberpunk/city/corporate/starlight/staff_mine))
			continue
		if(miner.z == z)
			upper_miners += miner
		else if(miner.z == lower_z)
			lower_miners += miner
	if(length(lower_miners))
		replenish(lower_z, lower_miners)
	if(length(upper_miners) && world.time >= next_upper_replenishment)
		next_upper_replenishment = world.time + 50 SECONDS
		replenish(z, upper_miners)
	queue_boss()
	population_timer = addtimer(CALLBACK(src, PROC_REF(check_population)), 25 SECONDS, TIMER_STOPPABLE)

/obj/effect/landmark/cyberpunk_mine_ecology/proc/replenish(level, list/miners)
	var/list/level_dens = dens["[level]"]
	if(!length(level_dens))
		return
	var/deep = level == lower_z
	var/active_count = 0
	for(var/mob/living/fauna as anything in ambient_fauna)
		if(fauna.z == level)
			active_count++
	var/capacity = deep ? min(148, 2 * length(level_dens) + 8 * length(miners)) : min(56, length(level_dens) + 4 * length(miners))
	var/budget = min(capacity - active_count, (deep ? 3 : 1) * (length(miners) + 1))
	for(var/obj/structure/starlight_mine_den/den as anything in shuffle(level_dens))
		if(budget <= 0)
			break
		budget -= spawn_den_fauna(den, miners)

/obj/effect/landmark/cyberpunk_mine_ecology/proc/spawn_den_fauna(obj/structure/starlight_mine_den/den, list/miners)
	if(QDELETED(den))
		return FALSE
	var/near_miner = !length(miners)
	for(var/mob/living/miner as anything in miners)
		var/distance = get_dist(miner, den)
		if(distance < 10)
			return FALSE
		if(distance <= 55)
			near_miner = TRUE
	if(!near_miner)
		return FALSE
	var/nearby = 0
	for(var/mob/living/fauna as anything in ambient_fauna)
		if(fauna.z == den.z && get_dist(fauna, den) <= 6)
			nearby++
	if(nearby >= (den.z == lower_z ? 4 : 2))
		return FALSE
	for(var/turf/open/misc/asteroid/basalt/site in spiral_range_turfs(3, den))
		if(site.is_blocked_turf())
			continue
		var/mob/living/created = new den.fauna_type(site)
		ambient_fauna += created
		track_fauna(created)
		return TRUE
	return FALSE


/obj/effect/landmark/cyberpunk_mine_ecology/proc/random_cavern_floor(level, minimum_y = 40, turf/near)
	var/list/bounds = GLOB.cyberpunk_city_map_bounds["[level]"]
	if(!bounds)
		return null
	var/min_x = near ? max(near.x - 50, bounds[MAP_MINX] + 12) : bounds[MAP_MINX] + 12
	var/max_x = near ? min(near.x + 50, bounds[MAP_MAXX] - 12) : bounds[MAP_MAXX] - 12
	var/max_y = near ? min(near.y + 62, bounds[MAP_MAXY] - 12) : bounds[MAP_MAXY] - 12
	var/turf/tile = locate(rand(min_x, max_x), rand(bounds[MAP_MINY] + minimum_y, max_y), level)
	if(istype(tile, /turf/open/misc/asteroid/basalt) && istype(get_area(tile), /area/cyberpunk/city/corporate/starlight/staff_mine/caverns) && !tile.is_blocked_turf())
		return tile

/// Join the mapped passage to the nearest generated cavern through walkable floor or diggable rock.
/obj/effect/landmark/cyberpunk_mine_ecology/proc/connect_entry(turf/mouth)
	var/list/passage = list()
	if(!mouth)
		return passage

	var/list/frontier = list(mouth)
	var/list/parents = list()
	var/list/isolated_floors = list()
	parents[mouth] = mouth
	var/turf/destination
	for(var/index = 1, index <= length(frontier), index++)
		var/turf/tile = frontier[index]
		if(tile.y >= mouth.y + 5 && istype(tile, /turf/open/misc/asteroid/basalt) && leads_into_cavern(tile, isolated_floors))
			destination = tile
			break
		for(var/direction in GLOB.cardinals)
			var/turf/next_tile = get_step(tile, direction)
			if(!next_tile || next_tile.y < mouth.y || parents[next_tile])
				continue
			if(!istype(next_tile, /turf/open/misc/asteroid/basalt) && !istype(next_tile, /turf/closed/mineral/random/high_chance/volcanic/starlight_mine))
				continue
			parents[next_tile] = tile
			frontier += next_tile
		CHECK_TICK

	if(destination)
		for(var/turf/open/misc/asteroid/basalt/outlet in RANGE_TURFS(1, destination))
			passage[outlet] = TRUE
	while(destination && destination != mouth)
		var/turf/previous = parents[destination]
		var/turf/side = get_step(destination, EAST)
		if(istype(side, /turf/closed/mineral/random/high_chance/volcanic/starlight_mine))
			side = side.ChangeTurf(/turf/open/misc/asteroid/basalt)
		if(istype(side, /turf/open/misc/asteroid/basalt))
			passage[side] = TRUE
		if(istype(destination, /turf/closed/mineral/random/high_chance/volcanic/starlight_mine))
			destination = destination.ChangeTurf(/turf/open/misc/asteroid/basalt)
		passage[destination] = TRUE
		destination = previous
	passage[mouth] = TRUE
	return passage

/// Skip pockets cut off from the larger caverns by the mapped mountain face.
/obj/effect/landmark/cyberpunk_mine_ecology/proc/leads_into_cavern(turf/entrance, list/isolated_floors)
	var/area/cavern = get_area(entrance)
	if(isolated_floors[entrance] || !istype(cavern, /area/cyberpunk/city/corporate/starlight/staff_mine/caverns))
		return FALSE
	var/list/floors = list(entrance)
	var/list/visited = list()
	visited[entrance] = TRUE
	for(var/index = 1, index <= length(floors), index++)
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(floors[index], direction)
			if(!istype(neighbor, /turf/open/misc/asteroid/basalt) || visited[neighbor] || get_area(neighbor) != cavern)
				continue
			visited[neighbor] = TRUE
			floors += neighbor
			if(length(floors) >= 128)
				return TRUE
	isolated_floors |= visited
	return FALSE

/obj/effect/landmark/cyberpunk_mine_ecology/proc/generate_sites()
	var/obj/effect/landmark/cyberpunk_mine_entrance/entrance = locate() in GLOB.landmarks_list
	var/turf/mouth = get_turf(entrance)
	if(!mouth || mouth.z != z)
		return
	var/list/surface_passage = connect_entry(mouth)
	connect_entry(get_turf(src))
	if(!lower_z)
		return
	var/list/lower_passage = connect_entry(GET_TURF_BELOW(mouth))

	// Branching swarms of vents. Each new vent has a neighbor in the same stratum.
	var/vent_budget = rand(52, 60)
	var/upper_vent_count = rand(18, 22)
	var/list/vent_sites = list()
	place_vents(lower_z, vent_budget - upper_vent_count, vent_sites, lower_passage)
	place_vents(z, upper_vent_count, vent_sites, surface_passage)
	var/list/chasm_clearance = generate_chasms(mouth, vent_sites, surface_passage)
	for(var/level in list(z, lower_z))
		var/count = level == z ? 36 : 58
		var/min_spacing = level == z ? 20 : 18
		var/list/level_dens = list()
		for(var/attempt in 1 to count * 120)
			var/turf/tile = random_cavern_floor(level, 40, length(level_dens) < 10 ? mouth : null)
			if(!tile || (level == z && get_dist(tile, src) < 8))
				continue
			var/turf/surface = level == z ? tile : GET_TURF_ABOVE(tile)
			if(chasm_clearance[surface])
				continue
			var/too_close = FALSE
			for(var/obj/structure/starlight_mine_den/den as anything in level_dens)
				if(get_dist(tile, den) < min_spacing)
					too_close = TRUE
					break
			if(too_close)
				continue
			var/list/den_types = list(/obj/structure/starlight_mine_den, /obj/structure/starlight_mine_den/watcher, /obj/structure/starlight_mine_den/hivelord)
			var/den_type = pick(den_types)
			var/obj/structure/starlight_mine_den/den = new den_type(tile)
			level_dens += den
			if(length(level_dens) >= count)
				break
		dens["[level]"] = level_dens

/obj/effect/landmark/cyberpunk_mine_ecology/proc/place_vents(level, count, list/all_sites, list/entry_passage)
	var/list/level_sites = list()
	for(var/attempt in 1 to count * 240)
		var/turf/tile = random_cavern_floor(level)
		if(!tile || entry_passage[tile])
			continue
		var/nearest = INFINITY
		var/too_close = FALSE
		for(var/turf/other as anything in all_sites)
			var/distance = max(abs(tile.x - other.x), abs(tile.y - other.y))
			if(distance < 20)
				too_close = TRUE
				break
			if(other.z == level)
				nearest = min(nearest, distance)
		if(too_close || (length(level_sites) && nearest > 60))
			continue
		all_sites += tile
		level_sites += tile
		if(length(level_sites) >= count)
			break
	if(length(level_sites) < 2)
		all_sites -= level_sites
		return
	var/chemical = prob(50)
	for(var/turf/tile as anything in level_sites)
		var/vent_type = chemical ? /obj/structure/ore_vent/starlight_mine/chemical : 			(level == lower_z ? /obj/structure/ore_vent/starlight_mine/deep : /obj/structure/ore_vent/starlight_mine)
		new vent_type(tile)
		chemical = !chemical

/obj/effect/landmark/cyberpunk_mine_ecology/proc/generate_chasms(turf/mouth, list/vent_sites, list/entry_passage)
	var/list/protected_tiles = entry_passage.Copy()
	for(var/turf/vent_site as anything in vent_sites)
		var/turf/surface = vent_site.z == z ? vent_site : GET_TURF_ABOVE(vent_site)
		for(var/turf/near_vent as anything in RANGE_TURFS(2, surface))
			protected_tiles[near_vent] = TRUE
	var/list/chasm_clearance = list()
	var/list/centers = list()
	// A shaft near the entrance can expand on either side of the main footpath.
	for(var/turf/entry as anything in shuffle(RANGE_TURFS(2, mouth)))
		if(entry.x == mouth.x)
			continue
		var/turf/new_entry = make_chasm(entry, rand(5, 10), protected_tiles, chasm_clearance, entry_path_x = mouth.x)
		if(!new_entry)
			continue
		centers += new_entry
		break
	for(var/attempt in 1 to 4800)
		var/turf/center = random_cavern_floor(z, 50)
		if(!center || get_dist(center, src) < 12)
			continue
		var/too_close = FALSE
		for(var/turf/existing as anything in centers)
			if(get_dist(existing, center) < 20)
				too_close = TRUE
				break
		if(too_close)
			continue
		var/turf/new_center = make_chasm(center, rand(5, 18), protected_tiles, chasm_clearance)
		if(!new_center)
			continue
		centers += new_center
		if(length(centers) >= 32)
			break
	return chasm_clearance

/obj/effect/landmark/cyberpunk_mine_ecology/proc/can_cut_chasm(turf/tile, list/protected_tiles, entry_path_x)
	if(!istype(tile, /turf/open/misc/asteroid/basalt) || protected_tiles[tile] || tile.is_blocked_turf())
		return FALSE
	var/turf/below = GET_TURF_BELOW(tile)
	if(!istype(below, /turf/closed/mineral/random/high_chance/volcanic/starlight_mine) && (!istype(below, /turf/open/misc/asteroid/basalt) || below.is_blocked_turf()))
		return FALSE
	if(entry_path_x)
		return tile.x != entry_path_x && !istype(get_area(tile), /area/cyberpunk/city/corporate/starlight/staff_mine/foothills)
	// Cut into broad rooms and leave the tight surface corridors intact.
	for(var/direction in GLOB.cardinals)
		var/turf/rim = get_step(tile, direction)
		if(!istype(rim, /turf/open/misc/asteroid/basalt) || rim.is_blocked_turf())
			return FALSE
	return TRUE

/obj/effect/landmark/cyberpunk_mine_ecology/proc/make_chasm(turf/center, size, list/protected_tiles, list/chasm_clearance, entry_path_x)
	// Start over an existing passage. Excavation below the footprint leaves the whole pit connected to it.
	var/turf/lower_entry = GET_TURF_BELOW(center)
	if(!istype(lower_entry, /turf/open/misc/asteroid/basalt) || !can_cut_chasm(center, protected_tiles, entry_path_x))
		return FALSE
	var/list/tiles = list(center)
	var/list/frontier = list(center)
	var/list/checked = list()
	checked[center] = TRUE
	while(length(frontier) && length(tiles) < size)
		var/turf/next = pick(frontier)
		frontier -= next
		for(var/direction in shuffle(GLOB.cardinals))
			var/turf/candidate = get_step(next, direction)
			if(!candidate || checked[candidate] || get_dist(candidate, center) > 4)
				continue
			checked[candidate] = TRUE
			if(!can_cut_chasm(candidate, protected_tiles, entry_path_x))
				continue
			tiles += candidate
			frontier += candidate
			if(length(tiles) >= size)
				break
	if(length(tiles) < size)
		return FALSE
	var/has_exit = FALSE
	for(var/turf/opening as anything in tiles)
		for(var/direction in GLOB.cardinals)
			var/turf/rim = get_step(opening, direction)
			if(istype(rim, /turf/open/misc/asteroid/basalt) && !(rim in tiles) && !rim.is_blocked_turf())
				has_exit = TRUE
				break
		if(has_exit)
			break
	if(!has_exit)
		return FALSE
	var/turf/chasm_center
	for(var/turf/tile as anything in tiles)
		var/turf/below = GET_TURF_BELOW(tile)
		if(istype(below, /turf/closed/mineral))
			below.ChangeTurf(/turf/open/misc/asteroid/basalt)
		var/is_center = tile == center
		var/turf/opening = tile.ChangeTurf(/turf/open/chasm/starlight_mine)
		if(is_center)
			chasm_center = opening
		for(var/turf/near_chasm as anything in RANGE_TURFS(2, opening))
			chasm_clearance[near_chasm] = TRUE
	return chasm_center

/turf/open/chasm/starlight_mine
	name = "провал в нижние выработки"
	desc = "Под уступом виден нижний ярус. Чтобы выбраться снизу, встаньте под краем провала и примените страховочный крюк."
	initial_gas_mix = OPENTURF_DEFAULT_ATMOS

/obj/structure/starlight_mine_den
	name = "нора голиафов"
	desc = "В глубине осыпавшейся породы слышно движение."
	icon = 'icons/mob/simple/lavaland/nest.dmi'
	icon_state = "ash_walker_nest"
	anchored = TRUE
	density = FALSE
	color = "#987b61"
	var/fauna_type = /mob/living/basic/mining/goliath

/obj/structure/starlight_mine_den/watcher
	name = "гнездо наблюдателей"
	color = "#8d6d7d"
	fauna_type = /mob/living/basic/mining/watcher

/obj/structure/starlight_mine_den/hivelord
	name = "нора роя"
	color = "#8c754e"
	fauna_type = /mob/living/basic/mining/hivelord

/obj/effect/landmark/cyberpunk_mine_ecology/proc/track_fauna(mob/living/fauna)
	if((fauna.z != z && fauna.z != lower_z) || (fauna in tracked_fauna))
		return
	tracked_fauna += fauna
	RegisterSignal(fauna, COMSIG_LIVING_DEATH, PROC_REF(fauna_killed))
	RegisterSignal(fauna, COMSIG_QDELETING, PROC_REF(forget_fauna))

/obj/effect/landmark/cyberpunk_mine_ecology/proc/forget_fauna(mob/living/fauna)
	SIGNAL_HANDLER
	tracked_fauna -= fauna
	ambient_fauna -= fauna
	UnregisterSignal(fauna, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))

/obj/effect/landmark/cyberpunk_mine_ecology/proc/fauna_killed(mob/living/fauna, gibbed)
	SIGNAL_HANDLER
	forget_fauna(fauna)
	if(!istype(get_area(fauna), /area/cyberpunk/city/corporate/starlight/staff_mine))
		return
	kills++
	queue_boss()

/obj/effect/landmark/cyberpunk_mine_ecology/proc/queue_boss()
	if(kills < 50 || boss_timer || boss_ref?.resolve())
		return
	for(var/mob/living/miner in GLOB.player_list)
		if(miner.z == z || miner.z == lower_z)
			to_chat(miner, span_boldwarning("В дальних штреках слышится грохот. Просыпается обитатель логова."))
	boss_timer = addtimer(CALLBACK(src, PROC_REF(spawn_boss)), 12 SECONDS, TIMER_STOPPABLE)

/obj/effect/landmark/cyberpunk_mine_ecology/proc/spawn_boss()
	boss_timer = null
	if(kills < 50 || boss_ref?.resolve())
		return FALSE
	for(var/turf/site in spiral_range_turfs(2, src))
		if(!istype(site, /turf/open/misc/asteroid/basalt) || site.is_blocked_turf())
			continue
		if(!length(remaining_boss_types))
			remaining_boss_types = boss_types.Copy()
		var/boss_type = pick(remaining_boss_types)
		var/mob/living/boss = new boss_type(site)
		remaining_boss_types -= boss_type
		boss_ref = WEAKREF(boss)
		kills -= 50
		RegisterSignal(boss, COMSIG_LIVING_DEATH, PROC_REF(boss_removed))
		RegisterSignal(boss, COMSIG_QDELETING, PROC_REF(boss_removed))
		for(var/mob/living/miner in GLOB.player_list)
			if(miner.z == z || miner.z == lower_z)
				to_chat(miner, span_boldwarning("В логове замечен босс — [boss.name]."))
		return TRUE
	return FALSE

/obj/effect/landmark/cyberpunk_mine_ecology/proc/boss_removed(mob/living/boss)
	SIGNAL_HANDLER
	UnregisterSignal(boss, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	boss_ref = null
	queue_boss()

/mob/living/basic/mining/goliath/ancient/starlight_boss
	name = "старший голиаф"
	desc = "Огромный голиаф с панцирем, покрытым осколками руды."
	maxHealth = 650
	health = 650
	melee_damage_lower = 35
	melee_damage_upper = 40
	guaranteed_butcher_results = list(
		/obj/item/stack/sheet/animalhide/goliath_hide = 3,
		/obj/item/stack/ore/diamond = 5,
	)

/obj/structure/ore_vent/starlight_mine
	name = "рудный вент Старлайт"
	desc = "Держа шахтный сканер в руке, нажмите на вент. Второе нажатие устанавливает бурового дрона после подтверждения. Защитите дрона, чтобы открыть добычу."
	excavation_warning = "Начать вскрытие вента? Придётся защищать дрона от пещерных существ."
	unique_vent = TRUE
	artifact_chance = 0
	defending_mobs = list(
		/mob/living/basic/mining/goliath,
		/mob/living/basic/mining/watcher,
		/mob/living/basic/mining/hivelord,
	)
	mineral_breakdown = list(/datum/material/iron = 5, /datum/material/glass = 3, /datum/material/silver = 2)

/obj/structure/ore_vent/starlight_mine/deep
	boulder_size = BOULDER_SIZE_MEDIUM
	wave_timer = WAVE_DURATION_MEDIUM
	mineral_breakdown = list(/datum/material/plasma = 4, /datum/material/gold = 3, /datum/material/titanium = 2)

/obj/structure/ore_vent/starlight_mine/examine(mob/user)
	. = ..()
	if(node)
		. += span_warning("Буровой дрон работает. Защищайте его до конца волн.")
	else if(tapped)
		. += span_notice("Вент сам выдаёт валуны. Их можно обработать киркой или настроить автоподачу на БРМ.")
		if(!istype(src, /obj/structure/ore_vent/starlight_mine/chemical))
			var/static/list/export_instructions = list(
				"Установите каркас из 5 листов железа.",
				"Проложите 3 кабеля.",
				"Соберите узел гаечным ключом.",
				"Настройте узел отвёрткой.",
				"Запустите узел мультитулом.",
				"Передатчик работает. Связь с БРМ настраивается шахтным сканером через ПКМ.",
			)
			. += span_notice(export_instructions[mine_export_stage + 1])
	else if(discovered)
		. += span_notice("Вент просканирован. Нажмите на него сканером ещё раз и подтвердите установку дрона.")

/obj/structure/ore_vent/starlight_mine/chemical
	name = "химический вент Старлайт"
	desc = "Дважды примените шахтный сканер и защитите дрона. После вскрытия нажимайте пустой рукой, чтобы забирать пробы."
	var/reagent_type
	COOLDOWN_DECLARE(chemical_extraction)

/obj/structure/ore_vent/starlight_mine/chemical/Initialize(mapload)
	. = ..()
	reagent_type = pick(/datum/reagent/lithium, /datum/reagent/silicon, /datum/reagent/phosphorus, /datum/reagent/sulfur)

/obj/structure/ore_vent/starlight_mine/chemical/initiate_wave_win(forced = FALSE)
	. = ..()
	SSore_generation.processed_vents -= src

/obj/structure/ore_vent/starlight_mine/chemical/produce_boulder(apply_cooldown = FALSE)
	return null

/obj/structure/ore_vent/starlight_mine/chemical/examine(mob/user)
	. = list(span_notice(desc))
	if(discovered)
		var/datum/reagent/reagent = GLOB.chemical_reagents_list[reagent_type]
		. += span_notice("Месторождение: [reagent?.name].")
	if(tapped)
		. += span_notice("Добыча открыта. Можно забирать один флакон каждые 30 секунд.")
	else if(node)
		. += span_warning("Дрон работает. Защищайте его до конца волн.")

/obj/structure/ore_vent/starlight_mine/chemical/attack_hand(mob/living/user, list/modifiers)
	if(!tapped)
		balloon_alert(user, "сначала вскройте вент сканером")
		return TRUE
	if(!COOLDOWN_FINISHED(src, chemical_extraction))
		balloon_alert(user, "проба ещё набирается")
		return TRUE
	if(!user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH) || !length(user.get_empty_held_indexes()))
		balloon_alert(user, "нужна свободная рука")
		return TRUE
	var/obj/item/reagent_containers/cup/bottle/starlight_sample/sample = new(drop_location())
	sample.cp13_vent_reagent = reagent_type
	sample.reagents.add_reagent(reagent_type, 30)
	var/datum/reagent/reagent = GLOB.chemical_reagents_list[reagent_type]
	sample.name = "проба · [reagent?.name]"
	user.put_in_hands(sample)
	COOLDOWN_START(src, chemical_extraction, 30 SECONDS)
	return TRUE

/obj/item/reagent_containers/cup/bottle/starlight_sample
	name = "флакон шахтной пробы"
	desc = "Проба из химического вента. Для отправки в город уложите заполненный флакон в ящик для проб."

/obj/structure/closet/crate/starlight_chemical
	name = "ящик для шахтных проб"
	desc = "Ящик для флаконов из химических вентов. Закройте его и перетащите на терминал отгрузки."

/obj/structure/ore_vent/starlight_mine/start_wave_defense()
	var/datum/component/spawner/old_spawner = GetComponent(/datum/component/spawner)
	if(old_spawner)
		qdel(old_spawner)
	. = ..()
	var/datum/component/spawner/wave_spawner = GetComponent(/datum/component/spawner)
	if(wave_spawner)
		wave_spawner.spawn_callback = CALLBACK(src, PROC_REF(on_wave_mob_spawned))

/obj/structure/ore_vent/starlight_mine/proc/on_wave_mob_spawned(mob/living/created)
	log_mob_spawned(src, created)

/obj/structure/ore_vent/starlight_mine/log_mob_spawned(datum/source, mob/living/created)
	. = ..()
	var/obj/effect/landmark/cyberpunk_mine_ecology/ecology = GLOB.cyberpunk_mine_ecology
	ecology?.track_fauna(created)

/obj/structure/ore_vent/starlight_mine/log_mob_killed(mob/living/killed, gibbed)
	log_game("Starlight vent-spawned mob [key_name_and_tag(killed)] was killed")
	SSblackbox.record_feedback("tally", "ore_vent_mobs_killed", 1, killed.type)

/obj/effect/landmark/cyberpunk_city_point/staff_mine
	purpose = "staff_mine"

/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad
	purpose = "staff_mining_pad"

GLOBAL_VAR(cyberpunk_staff_mining_shuttle)
GLOBAL_LIST_EMPTY(cyberpunk_mining_bus_stops)

/proc/cyberpunk_staff_mining_departure()
	for(var/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad/pad as anything in SScyberpunk_city_ai.city_points["staff_mining_pad"])
		if(!QDELETED(pad) && isturf(pad.loc))
			return pad

/proc/cyberpunk_get_staff_mining_shuttle()
	var/datum/weakref/reference = GLOB.cyberpunk_staff_mining_shuttle
	return reference?.resolve()

/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad/proc/get_or_start_flight()
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/shuttle = cyberpunk_get_staff_mining_shuttle()
	if(shuttle)
		return shuttle
	var/obj/effect/landmark/cyberpunk_city_point/mine = SScyberpunk_city_ai.find_cyberpunk_city_point("staff_mine", src)
	var/turf/city_pad = get_turf(src)
	var/turf/mine_pad = get_turf(mine)
	if(!city_pad || !mine_pad || city_pad.z == mine_pad.z || city_pad.is_blocked_turf(exclude_mobs = TRUE))
		return null
	shuttle = new(city_pad)
	shuttle.city_landing = city_pad
	shuttle.mine_landing = mine_pad
	shuttle.depart_at = world.time + 12 SECONDS
	shuttle.boarding_deadline = world.time + 3 MINUTES
	shuttle.avi_state = "city_boarding"
	GLOB.cyberpunk_staff_mining_shuttle = WEAKREF(shuttle)
	return shuttle

/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad/proc/board_mining_flight(mob/living/carbon/human/cyberpunk_npc/npc)
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/shuttle = get_or_start_flight()
	if(shuttle?.avi_state != "city_boarding")
		return FALSE
	return shuttle.board_miner(npc, crew = TRUE)

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle
	anchored = TRUE
	max_drivers = 0
	var/avi_state
	var/turf/city_landing
	var/turf/mine_landing
	var/depart_at

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/attack_hand(mob/living/user, list/modifiers)
	if(!mob_try_enter(user))
		var/reason = boarding_block_reason(user) || "Свободные места зарезервированы за экипажем."
		to_chat(user, span_warning(reason))
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mob_try_enter(mob/rider)
	return board_miner(rider)

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/proc/boarding_block_reason(mob/living/passenger)
	if(avi_airborne)
		return "АВИ в пути. Посадка закрыта."
	if(!(avi_state in list("city_boarding", "mine_boarding")))
		return "Посадка откроется перед отправлением."
	if(!isturf(passenger.loc) || !passenger.Adjacent(src))
		return "Подойдите к борту АВИ."
	if(passenger.stat != CONSCIOUS || passenger.buckled || passenger.anchored)
		return "Вы не можете занять место в салоне."
	if(!enter_checks(passenger))
		return "В салоне нет свободных мест."
	return null

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/proc/board_miner(mob/living/passenger, crew = FALSE)
	if(!istype(passenger) || boarding_block_reason(passenger))
		return FALSE
	return mob_enter(passenger)

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/proc/start_flight()
	visible_message(span_notice("[src] отправляется."))
	set_avi_airborne(TRUE)
	var/z_move_flags = ZMOVE_ALLOW_ANCHORED | ZMOVE_CHECK_PULLS
	var/turf/above = avi_altitude_destination(UP, z_move_flags)
	if(above)
		zMove(UP, above, z_move_flags)
	depart_at = world.time + 15 SECONDS

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/proc/land_at(turf/landing)
	if(!avi_can_land_at(landing))
		depart_at = world.time + 5 SECONDS
		return FALSE
	forceMove(landing)
	set_avi_airborne(FALSE)
	for(var/mob/passenger as anything in occupants?.Copy())
		mob_exit(passenger, silent = TRUE)
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/Destroy()
	city_landing = null
	mine_landing = null
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining
	name = "шахтный АВИ Старлайт"
	desc = "Ведёт рейсы между городом и шахтой. Нажмите на АВИ у площадки, чтобы сесть на борт."
	var/boarding_deadline
	var/next_mining_at
	var/mining_ends_at
	var/manual_dispatch = FALSE
	var/list/datum/weakref/mining_crew = list()
	var/list/datum/weakref/mined_ore = list()

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/mob_try_exit(mob/passenger, mob/user, silent = FALSE)
	. = ..()
	if(.)
		mining_crew -= WEAKREF(passenger)

/// The small Starlight office has a single specialist. Legacy offices send a pair.
/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/proc/required_crew()
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	return company?.is_small_corporation() ? 1 : 2

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/proc/can_reboard(mob/living/miner)
	return miner && isturf(miner.loc) && miner.z == z && get_dist(miner, src) <= 2 && miner.stat == CONSCIOUS && !miner.buckled && !miner.anchored

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/board_miner(mob/living/passenger, crew = FALSE)
	if(crew)
		var/mob/living/carbon/human/cyberpunk_npc/npc = passenger
		if(!istype(npc) || npc.cyberpunk_corporation_id != CYBERPUNK_CORP_STARLIGHT || npc.cyberpunk_staff_slot?.role != "specialist")
			return FALSE
	else if(!manual_dispatch && avi_state == "city_boarding")
		var/open_crew_seats = required_crew()
		for(var/mob/occupant as anything in occupants)
			if(WEAKREF(occupant) in mining_crew)
				open_crew_seats--
		if(occupant_amount() >= max_occupants - max(0, open_crew_seats))
			return FALSE
	else if(avi_state == "mine_boarding")
		var/returning_crew = 0
		for(var/datum/weakref/reference as anything in mining_crew)
			var/mob/living/miner = reference.resolve()
			if(miner != passenger && can_reboard(miner))
				returning_crew++
		if(occupant_amount() >= max_occupants - returning_crew)
			return FALSE
	. = ..()
	if(. && crew)
		mining_crew |= WEAKREF(passenger)

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/proc/request_departure()
	if(avi_state != "city_boarding" || manual_dispatch)
		return FALSE
	manual_dispatch = TRUE
	depart_at = max(depart_at, world.time + 12 SECONDS)
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/process(seconds_per_tick)
	switch(avi_state)
		if("city_boarding")
			var/ready_crew = 0
			for(var/datum/weakref/reference as anything in mining_crew)
				var/mob/living/miner = reference.resolve()
				if(miner?.loc == src && miner.stat == CONSCIOUS)
					ready_crew++
			if(world.time >= depart_at && (manual_dispatch || ready_crew >= required_crew()))
				avi_state = "outbound"
				start_flight()
			else if(!manual_dispatch && world.time >= boarding_deadline)
				qdel(src)
		if("outbound")
			if(world.time >= depart_at && land_at(mine_landing))
				avi_state = "mining"
				next_mining_at = world.time + 30 SECONDS
				mining_ends_at = world.time + 15 MINUTES
		if("mining")
			if(world.time >= next_mining_at)
				next_mining_at = world.time + 30 SECONDS
				collect_mining_ore()
			if(world.time >= mining_ends_at)
				avi_state = "mine_boarding"
				depart_at = world.time + 20 SECONDS
				visible_message(span_notice("[src] начинает посадку для возвращения в город."))
		if("mine_boarding")
			if(world.time < depart_at)
				return
			for(var/datum/weakref/reference as anything in mining_crew)
				var/mob/living/miner = reference.resolve()
				if(can_reboard(miner) && enter_checks(miner))
					mob_enter(miner, silent = TRUE)
			avi_state = "returning"
			start_flight()
		if("returning")
			if(world.time >= depart_at && land_at(city_landing))
				for(var/datum/weakref/reference as anything in mined_ore)
					var/obj/item/stack/ore/ore = reference.resolve()
					var/mob/living/miner = ore?.loc
					if(istype(miner) && (WEAKREF(miner) in mining_crew) && miner.z == z)
						ore.forceMove(get_turf(src))
						ore.merge_with_loc()
				qdel(src)

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/proc/collect_mining_ore()
	var/static/list/ore_types = list(
		/obj/item/stack/ore/iron,
		/obj/item/stack/ore/glass,
		/obj/item/stack/ore/silver,
		/obj/item/stack/ore/gold,
		/obj/item/stack/ore/uranium,
		/obj/item/stack/ore/plasma,
		/obj/item/stack/ore/diamond,
		/obj/item/stack/ore/bluespace_crystal,
	)
	for(var/datum/weakref/reference as anything in mining_crew)
		var/mob/living/carbon/human/cyberpunk_npc/miner = reference.resolve()
		if(!miner || miner.stat != CONSCIOUS || get_area(miner) != get_area(mine_landing) || miner.client)
			continue
		var/ore_type = pick(ore_types)
		var/obj/item/stack/ore/batch = locate(ore_type) in miner
		if(batch && batch.get_amount() < batch.max_amount && (WEAKREF(batch) in mined_ore))
			batch.add(1)
		else
			batch = new ore_type(miner, 1, FALSE)
			mined_ore += WEAKREF(batch)
		miner.ai_controller?.cyberpunk_staff_activity("mining", "Собираю руду на выработке.")

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/Destroy()
	mining_crew = null
	mined_ore = null
	return ..()

/obj/structure/sign/cyberpunk_mining_stop
	name = "остановка шахтного АВИ"
	desc = "Гражданский рейс между парковкой и шахтой. Нажмите на борт для посадки. На борт можно перетащить один рудный ящик."
	icon_state = "cargo"
	var/datum/weakref/shuttle_ref

/obj/structure/sign/cyberpunk_mining_stop/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_mining_bus_stops += src

/obj/structure/sign/cyberpunk_mining_stop/Destroy()
	GLOB.cyberpunk_mining_bus_stops -= src
	return ..()

/obj/structure/sign/cyberpunk_mining_stop/examine(mob/user)
	. = ..()
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/shuttle = shuttle_ref?.resolve()
	var/status = shuttle ? shuttle.departure_message(get_turf(src)) : "Рейс пока недоступен."
	. += span_notice(status)

/obj/structure/sign/cyberpunk_mining_stop/city
	name = "остановка АВИ · Парковка"

/obj/structure/sign/cyberpunk_mining_stop/city/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/structure/sign/cyberpunk_mining_stop/city/LateInitialize()
	. = ..()
	start_service()

/obj/structure/sign/cyberpunk_mining_stop/city/proc/start_service()
	if(QDELETED(src) || shuttle_ref?.resolve())
		return
	var/obj/structure/sign/cyberpunk_mining_stop/mine/other_stop = locate() in GLOB.cyberpunk_mining_bus_stops
	var/turf/city_pad = get_turf(src)
	var/turf/mine_pad = get_turf(other_stop)
	if(!city_pad || !mine_pad || city_pad.z == mine_pad.z)
		return
	if(city_pad.is_blocked_turf(exclude_mobs = TRUE))
		addtimer(CALLBACK(src, PROC_REF(start_service)), 5 SECONDS, TIMER_UNIQUE)
		return
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/shuttle = new(city_pad)
	shuttle.city_stop = WEAKREF(src)
	shuttle.city_landing = city_pad
	shuttle.mine_landing = mine_pad
	shuttle.avi_state = "city_boarding"
	shuttle.depart_at = world.time + 45 SECONDS
	shuttle_ref = WEAKREF(shuttle)
	other_stop.shuttle_ref = shuttle_ref

/obj/structure/sign/cyberpunk_mining_stop/mine
	name = "остановка АВИ · Шахта"

/obj/structure/sign/cyberpunk_mining_stop/mine/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/structure/sign/cyberpunk_mining_stop/mine/LateInitialize()
	// The common mine can be loaded by city maps without a civilian route.
	if(!(locate(/obj/structure/sign/cyberpunk_mining_stop/city) in GLOB.cyberpunk_mining_bus_stops))
		qdel(src)

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus
	name = "гражданский АВИ · Парковка — Шахта"
	desc = "Рейсовый АВИ. Нажмите для посадки или перетащите на борт один рудный ящик."
	var/datum/weakref/city_stop
	var/datum/weakref/ore_box_ref
	var/landing_delayed = FALSE

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/Destroy()
	var/obj/structure/ore_box/box = ore_box_ref?.resolve()
	if(box?.loc == src)
		box.forceMove(drop_location())
	var/obj/structure/sign/cyberpunk_mining_stop/city/stop = city_stop?.resolve()
	if(stop)
		addtimer(CALLBACK(stop, TYPE_PROC_REF(/obj/structure/sign/cyberpunk_mining_stop/city, start_service)), 45 SECONDS, TIMER_UNIQUE)
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/examine(mob/user)
	. = ..()
	. += span_notice(departure_message(get_turf(src)))

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/mouse_drop_receive(atom/dropping, mob/user, params)
	var/obj/structure/ore_box/box = dropping
	if(!istype(box))
		return ..()
	var/obj/structure/ore_box/loaded = ore_box_ref?.resolve()
	if(!isliving(user) || avi_airborne || !(avi_state in list("city_boarding", "mine_boarding")) || box.anchored || !isturf(box.loc) || loaded?.loc == src || !Adjacent(box) || !user.Adjacent(box) || !user.can_perform_action(src, NEED_HANDS))
		return FALSE
	box.forceMove(src)
	ore_box_ref = WEAKREF(box)
	balloon_alert(user, "ящик на борту")
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/boarding_block_reason(mob/living/passenger)
	if(avi_airborne)
		var/turf/departure_stop = avi_state == "outbound" ? city_landing : mine_landing
		return "АВИ в пути. [departure_message(departure_stop)]"
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/proc/departure_message(turf/stop)
	if(landing_delayed)
		return "Рейс задержан, посадочная площадка занята."
	var/seconds = max(0, CEILING((depart_at - world.time) / (1 SECONDS), 1))
	if(avi_state in list("city_boarding", "mine_boarding"))
		if(get_turf(src) == stop)
			return "Посадка открыта. Отправление через [seconds] сек."
		seconds += 15
	else if((avi_state == "outbound" && stop == city_landing) || (avi_state == "returning" && stop == mine_landing))
		seconds += 60
	return "Следующее прибытие через [seconds] сек."

/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/mining_bus/process(seconds_per_tick)
	if(world.time < depart_at)
		return
	switch(avi_state)
		if("city_boarding", "mine_boarding")
			avi_state = avi_state == "city_boarding" ? "outbound" : "returning"
			start_flight()
		if("outbound", "returning")
			var/turf/landing = avi_state == "outbound" ? mine_landing : city_landing
			var/obj/structure/ore_box/box = ore_box_ref?.resolve()
			var/has_box = box?.loc == src
			var/turf/box_dropoff = has_box && landing ? cyberpunk_external_import_crate_turf(landing) : null
			if(has_box && !box_dropoff)
				landing_delayed = TRUE
				depart_at = world.time + 5 SECONDS
				return
			landing_delayed = !land_at(landing)
			if(landing_delayed)
				return
			avi_state = avi_state == "outbound" ? "mine_boarding" : "city_boarding"
			depart_at = world.time + 45 SECONDS
			if(has_box)
				box.forceMove(box_dropoff)
			ore_box_ref = null

/obj/effect/landmark/cyberpunk_city_point/custody
	purpose = "custody"

/obj/effect/landmark/cyberpunk_city_point/police_handoff
	purpose = "police_handoff"

/obj/effect/landmark/cyberpunk_city_point/police
	purpose = "role"
	role_key = "officer"

/obj/effect/landmark/cyberpunk_city_point/proc/has_city_capacity(mob/living/carbon/human/cyberpunk_npc/npc)
	for(var/datum/weakref/occupant as anything in occupants.Copy())
		var/mob/living/carbon/human/cyberpunk_npc/body = occupant.resolve()
		if(!body || body.stat == DEAD || body.ai_controller?.blackboard[BB_CP_SCHEDULE_POINT] != src)
			occupants -= occupant
	return length(occupants) < capacity || (WEAKREF(npc) in occupants)

/datum/controller/subsystem/cyberpunk_city_ai/proc/find_cyberpunk_city_point(purpose, atom/nearby, mob/living/carbon/human/cyberpunk_npc/npc, role_key, needs_meal = FALSE, corporation_id)
	var/turf/origin = get_turf(nearby)
	var/area/origin_area = get_area(origin)
	var/obj/effect/landmark/cyberpunk_city_point/best_point
	var/best_score = INFINITY
	var/minute = SScyberpunk_round?.cyberpunk_round_ingame_minutes || 0
	for(var/obj/effect/landmark/cyberpunk_city_point/point as anything in city_points[purpose])
		if(QDELETED(point) || (role_key && point.role_key != role_key) || (point.role_key && point.role_key != role_key))
			continue
		if(corporation_id && cyberpunk_reorganized_corporations() && get_cyberpunk_corporate_zone_company(get_area(point)) != corporation_id)
			continue
		if(minute < point.opens_at || minute >= point.closes_at)
			continue
		if(npc && !point.has_city_capacity(npc))
			continue
		if(purpose == "home" && point.resident_ref?.resolve() && point.resident_ref.resolve() != npc)
			continue
		var/turf/arrival = get_turf(point)
		if(!arrival || arrival.density || (purpose == "rest" && arrival.is_blocked_turf(source_atom = npc)))
			continue
		if(needs_meal && !npc?.cyberpunk_lunch_vendor(arrival))
			continue
		var/score = origin ? max(abs(origin.x - arrival.x), abs(origin.y - arrival.y)) + 28 * abs(origin.z - arrival.z) : 0
		if(origin_area && origin_area.cyberpunk_district_id != point.district)
			score += 8
		if(score < best_score)
			best_point = point
			best_score = score
	return best_point

/datum/controller/subsystem/cyberpunk_city_ai/proc/close_city_vendors()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!istype(candidate, /mob/living/carbon/human/cyberpunk_npc/vendor))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = candidate
		if(!QDELETED(vendor))
			vendor.cyberpunk_set_vendor_open(FALSE)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_register_city_schedule()
	SScyberpunk_city_ai.city_scheduled_npcs |= src
	ai_controller?.set_blackboard_key(BB_CP_SCHEDULE_REGISTERED, TRUE)
	RegisterSignal(src, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(cyberpunk_delay_safe_recovery))

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_delay_safe_recovery(datum/source, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		cyberpunk_next_safe_recovery = world.time + 30 SECONDS

/datum/controller/subsystem/cyberpunk_city_ai/proc/process_cyberpunk_schedules()
	var/datum/ai_planning_subtree/cyberpunk_city_task/planner = GLOB.ai_subtrees[/datum/ai_planning_subtree/cyberpunk_city_task]
	var/minute = SScyberpunk_round?.cyberpunk_round_ingame_minutes || 0
	var/current_day = SScyberpunk_round?.cyberpunk_round_day || 1
	var/check_vendors = world.time >= next_vendor_schedule_at
	if(check_vendors)
		next_vendor_schedule_at = world.time + 30 SECONDS
	for(var/mob/living/carbon/human/cyberpunk_npc/npc as anything in city_scheduled_npcs.Copy())
		if(QDELETED(npc) || npc.stat == DEAD)
			city_scheduled_npcs -= npc
			continue
		if(!npc.cyberpunk_uses_city_schedule())
			continue
		var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = npc
		if(istype(vendor))
			if(!check_vendors)
				continue
			vendor.cyberpunk_vendor_restock(current_day)
			if(city_vendors_enabled && vendor.stat == CONSCIOUS && !vendor.IsSleeping() && vendor.ai_controller.blackboard[BB_CP_SCHEDULE_ACTIVITY] == "work" && !cyberpunk_district_outage(vendor.cyberpunk_work_point) && vendor.loc != vendor.cyberpunk_vendor_stall_turf)
				if(!vendor.cyb_absent_since)
					vendor.cyb_absent_since = world.time
				if(world.time - vendor.cyb_absent_since >= 2 MINUTES && vendor.cyb_last_reported_absence_day != current_day)
					vendor.cyb_last_reported_absence_day = current_day
					vendor.cyb_report_vendor_incident("пропуск смены")
			else
				vendor.cyb_absent_since = 0
		// Supply the city clock to the same planner for active, sleeping, and phantom NPCs.
		planner?.plan_city_schedule(npc, minute, current_day)

/datum/ai_planning_subtree/cyberpunk_city_task/proc/plan_city_schedule(mob/living/carbon/human/cyberpunk_npc/npc, minute, day)
	var/datum/ai_controller/controller = npc.ai_controller
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = npc
	var/is_vendor = istype(vendor)
	var/atom/threat = controller.blackboard[BB_CP_THREAT_TARGET]
	var/mob/living/suspect = threat
	if(threat && (QDELETED(threat) || (istype(suspect) && suspect.stat == DEAD) || (world.time >= controller.blackboard[BB_CP_SCHEDULE_THREAT_UNTIL] && !can_see(npc, threat, 7))))
		controller.clear_blackboard_key(BB_CP_THREAT_TARGET)
		controller.clear_blackboard_key(BB_CP_THREAT_LEVEL)
	var/working_point_available = !QDELETED(npc.cyberpunk_work_point) && !SScyberpunk_city_ai.cyberpunk_district_outage(npc.cyberpunk_work_point)
	var/at_night = minute < 360 || minute >= 1320
	var/activity = "work"
	if(is_vendor)
		var/rest_day = day - (minute < 360)
		if(vendor.cyb_continue_scheduled_sleep(at_night ? "home" : null))
			return
		if(at_night && vendor.cyb_vendor_rest_day != rest_day)
			activity = "home"
		else if(!working_point_available || !SScyberpunk_city_ai.city_vendors_enabled)
			activity = "rest"
	else if(at_night)
		activity = "home"
	else if(!working_point_available)
		activity = "rest"
	else if(minute >= 720 && minute < 780 && controller.blackboard[BB_CP_SCHEDULE_LUNCH_DAY] != day)
		activity = "lunch"
	var/task = controller.blackboard[BB_CP_CITY_TASK]
	var/current_activity = controller.blackboard[BB_CP_SCHEDULE_ACTIVITY]
	if(npc.stat != CONSCIOUS || npc.on_fire || npc.buckled || HAS_TRAIT(npc, TRAIT_RESTRAINED) || (!isturf(npc.loc) && !controller.phantom_body) || npc.cyberpunk_has_active_threat())
		controller.cyberpunk_interrupt_schedule()
		return
	if(npc.pulledby)
		if(is_vendor)
			vendor.cyberpunk_set_vendor_open(FALSE)
		return
	if(task && task != CP_AI_TASK_CITY_SCHEDULE)
		return
	var/obj/effect/landmark/cyberpunk_city_point/current_point = controller.blackboard[BB_CP_SCHEDULE_POINT]
	if(task && !QDELETED(current_point))
		// A purchased lunch already has a planned return leg.
		if(current_activity == activity || (current_activity == "lunch" && activity == "work" && controller.blackboard[BB_CP_CITY_TASK_STATE] == CP_AI_TASK_RETURNING))
			return
	if(is_vendor && !task && activity == "work" && npc.loc == vendor.cyberpunk_vendor_stall_turf)
		if(current_activity != "work")
			controller.set_blackboard_key(BB_CP_SCHEDULE_ACTIVITY, "work")
		vendor.cyb_run_vendor_counter()
		return
	if(!task && !QDELETED(current_point) && (current_activity == activity || (activity == "lunch" && current_activity == "rest")))
		if(world.time < npc.cyberpunk_schedule_failure_retry_at)
			return
		if(world.time < controller.blackboard[BB_CP_SCHEDULE_RETRY_AT] && controller.cyberpunk_city_turf() == get_turf(current_point))
			return

	if(QDELETED(npc.cyberpunk_home_point))
		npc.cyberpunk_home_point = SScyberpunk_city_ai.find_cyberpunk_city_point("home", npc.cyberpunk_work_point || npc, npc)
		if(npc.cyberpunk_home_point)
			npc.cyberpunk_home_point.resident_ref = WEAKREF(npc)
			npc.cyberpunk_vendor_home_turf = get_turf(npc.cyberpunk_home_point)
	var/turf/location = controller.cyberpunk_city_turf()
	var/obj/effect/landmark/cyberpunk_city_point/point
	switch(activity)
		if("home")
			point = npc.cyberpunk_home_point
		if("work")
			point = npc.cyberpunk_work_point
		if("lunch")
			point = SScyberpunk_city_ai.find_cyberpunk_city_point("rest", location, npc, needs_meal = TRUE)
			if(!point)
				activity = "rest"
				point = SScyberpunk_city_ai.find_cyberpunk_city_point("rest", location, npc)
		if("rest")
			point = SScyberpunk_city_ai.find_cyberpunk_city_point("rest", location, npc)
	if(QDELETED(point) || !point.has_city_capacity(npc))
		controller.cyberpunk_interrupt_schedule()
		var/diagnostic = "[npc.type]: [activity]"
		if(!(diagnostic in SScyberpunk_city_ai.city_missing_points))
			SScyberpunk_city_ai.city_missing_points += diagnostic
			log_game("City NPC has no available activity point for [diagnostic].")
		return

	if(task && point == current_point && activity == current_activity)
		return
	if(is_vendor && (activity != "work" || npc.loc != get_turf(point)))
		vendor.cyberpunk_set_vendor_open(FALSE)
	controller.set_blackboard_key(BB_CP_SCHEDULE_ACTIVITY, activity)
	controller.set_blackboard_key(BB_CP_SCHEDULE_POINT, point)
	controller.set_blackboard_key(BB_CP_SCHEDULE_DAY, day)
	controller.set_blackboard_key(BB_CP_SCHEDULE_RETRY_AT, world.time + 10 SECONDS)
	npc.cyberpunk_schedule_failure_retry_at = 0
	point.occupants |= WEAKREF(npc)
	if(task)
		controller.CancelActions()
	var/turf/arrival = get_turf(point)
	var/turf/return_point = activity == "lunch" ? get_turf(npc.cyberpunk_work_point) : null
	controller.cyberpunk_assign_city_task(CP_AI_TASK_CITY_SCHEDULE, null, arrival, null, null, 2 MINUTES, return_point)

/datum/ai_controller/proc/cyberpunk_interrupt_schedule()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	if(!blackboard[BB_CP_SCHEDULE_REGISTERED] || !istype(npc) || !npc.cyberpunk_uses_city_schedule())
		return
	if(blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_CITY_SCHEDULE)
		CancelActions()
		cyberpunk_clear_city_task()
		reset_ai_status()
	clear_blackboard_key(BB_CP_SCHEDULE_POINT)
	clear_blackboard_key(BB_CP_SCHEDULE_ACTIVITY)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = pawn
	if(istype(vendor))
		vendor.cyberpunk_set_vendor_open(FALSE)
		vendor.cyb_continue_scheduled_sleep(null)

/datum/ai_controller/proc/cyberpunk_do_scheduled_activity()
	var/mob/living/carbon/human/cyberpunk_npc/npc = pawn
	var/obj/effect/landmark/cyberpunk_city_point/point = blackboard[BB_CP_SCHEDULE_POINT]
	if(!istype(npc) || !npc.cyberpunk_uses_city_schedule() || QDELETED(point) || cyberpunk_city_turf() != get_turf(point))
		cyberpunk_fail_city_task("scheduled activity point unavailable")
		return FALSE
	cyberpunk_materialize_phantom("scheduled activity requires physical interaction")
	if(QDELETED(npc) || npc.stat != CONSCIOUS || npc.on_fire || npc.pulledby || npc.buckled || HAS_TRAIT(npc, TRAIT_RESTRAINED) || npc.cyberpunk_has_active_threat())
		cyberpunk_interrupt_schedule()
		return FALSE
	npc.setDir(point.dir)
	var/activity = blackboard[BB_CP_SCHEDULE_ACTIVITY]
	var/day = blackboard[BB_CP_SCHEDULE_DAY]
	if(activity == "lunch")
		if(!npc.cyberpunk_buy_city_lunch(day))
			cyberpunk_fail_city_task("meal unavailable")
			return FALSE
		point.occupants -= WEAKREF(npc)
		set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_RETURNING)
		return TRUE

	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = npc
	if(istype(vendor) && activity == "work")
		vendor.cyb_run_vendor_counter()
	var/retry_delay = activity == "home" ? 30 SECONDS : (activity == "work" ? 1 MINUTES : 10 SECONDS)
	set_blackboard_key(BB_CP_SCHEDULE_RETRY_AT, world.time + retry_delay)
	if(!istype(vendor) || activity != "work")
		npc.cyberpunk_perform_city_activity(activity)
	cyberpunk_complete_city_task("scheduled activity performed")
	return TRUE

/datum/ai_controller/proc/cyberpunk_advance_phantom_schedule()
	var/static/datum/cyberpunk_goap_planner/planner = new
	switch(planner.next_action(src))
		if("route_to_target")
			cyberpunk_process_phantom_route(BB_CP_ROUTE_TARGET, CP_AI_TASK_WORKING)
		if("work_task", "schedule_buy_lunch")
			cyberpunk_do_scheduled_activity()
		if("schedule_return_to_work")
			cyberpunk_process_phantom_route(BB_CP_ROUTE_RETURN_POINT, CP_AI_TASK_RETURNING)
		if("complete_task")
			cyberpunk_complete_city_task("returned to shift after lunch")
		else
			cyberpunk_fail_city_task("no valid schedule plan")

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_perform_city_activity(activity)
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

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_run_vendor_counter()
	cyberpunk_set_vendor_open(SScyberpunk_city_ai.city_vendors_enabled && !SScyberpunk_city_ai.cyberpunk_district_outage(cyberpunk_work_point))
	if(!cyberpunk_vendor_is_open())
		return
	if(world.time >= cyberpunk_next_supply_check)
		cyberpunk_next_supply_check = world.time + 1 MINUTES
		cyb_order_stall_restock()
	cyberpunk_perform_city_activity("work")

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_holds_scheduled_position()
	if(!isturf(loc) || !cyberpunk_uses_city_schedule() || cyberpunk_has_active_threat())
		return FALSE
	if(ai_controller.blackboard[BB_CP_SCHEDULE_ACTIVITY] == "work")
		return loc == cyberpunk_vendor_stall_turf
	return ai_controller.blackboard[BB_CP_SCHEDULE_ACTIVITY] == "home" && loc == get_turf(cyberpunk_home_point)

/mob/living/carbon/human/cyberpunk_npc/vendor/cyberpunk_perform_city_activity(activity)
	. = ..()
	if(activity != "home" || stat != CONSCIOUS || on_fire || buckled || ai_controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return
	var/obj/structure/bed/bed = locate(/obj/structure/bed) in loc
	if(!bed || length(bed.buckled_mobs) || !bed.buckle_mob(src))
		return
	// Lying down and falling asleep are separate steps.
	cyb_scheduled_bed = WEAKREF(bed)
	cyb_waiting_to_sleep = TRUE

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_continue_scheduled_sleep(activity)
	if(!cyb_scheduled_bed)
		return FALSE
	var/obj/structure/bed/bed = cyb_scheduled_bed.resolve()
	var/is_sleeping = !!IsSleeping()
	if(bed && buckled == bed && activity == "home" && loc == get_turf(cyberpunk_home_point) && !on_fire && !pulledby && !HAS_TRAIT(src, TRAIT_RESTRAINED) && !cyberpunk_has_active_threat() && (stat == CONSCIOUS || is_sleeping))
		if(cyb_waiting_to_sleep)
			cyb_waiting_to_sleep = FALSE
			var/minute = SScyberpunk_round.cyberpunk_round_ingame_minutes
			cyb_vendor_rest_day = SScyberpunk_round.cyberpunk_round_day - (minute < 360)
			is_sleeping = !!Sleeping(35 SECONDS)
		else if(is_sleeping)
			Sleeping(35 SECONDS)
		if(is_sleeping)
			cyberpunk_perform_city_activity("home")
			return TRUE
	cyb_waiting_to_sleep = FALSE
	cyb_scheduled_bed = null
	if(bed && buckled == bed)
		bed.unbuckle_mob(src, force = TRUE)
	return FALSE

/// Select a currently open counter with an affordable portion at this activity point.
/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_lunch_vendor(turf/location)
	if(!location || !SSeconomy.is_cyberpunk_bank_online())
		return null
	var/datum/bank_account/budget = cp13_wallet()
	var/available_funds = budget.account_balance
	for(var/mob/living/carbon/human/cyberpunk_npc/vendor/seller in SScyberpunk_city_ai.city_scheduled_npcs)
		if(seller == src || seller.z != location.z || get_dist(location, seller) > 1 || !seller.cyberpunk_vendor_is_open())
			continue
		var/datum/cyberpunk_business/business = seller.cyb_get_stall_business(create_if_missing = FALSE)
		if(!business)
			continue
		for(var/datum/cyberpunk_npc_shop_item/entry in seller.cyberpunk_npc_profile?.shop_items)
			if(entry.category != "food" || entry.buy_price > available_funds)
				continue
			var/obj/item/product = entry.item_path
			if(business.get_sellable_stock_amount(initial(product.name), entry.item_path))
				return seller
	return null

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_buy_city_lunch(day)
	if(ai_controller.blackboard[BB_CP_SCHEDULE_LUNCH_DAY] == day)
		return TRUE
	var/turf/location = get_turf(src)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/seller = cyberpunk_lunch_vendor(location)
	if(!seller || !Adjacent(seller) || !seller.IsReachableBy(src))
		return FALSE
	var/datum/bank_account/budget = cp13_wallet()
	var/datum/cyberpunk_business/business = seller.cyb_get_stall_business()
	var/bought_meal = FALSE
	for(var/category in list("food", "water"))
		var/obj/item/purchased
		for(var/datum/cyberpunk_npc_shop_item/entry in seller.cyberpunk_npc_profile?.shop_items)
			if(entry.category != category)
				continue
			purchased = entry.buy_from_business(business, budget, location)
			if(purchased)
				break
		if(!purchased)
			break
		if(!bought_meal)
			ai_controller.set_blackboard_key(BB_CP_SCHEDULE_LUNCH_DAY, day)
			bought_meal = TRUE
		visible_message(span_notice("[src] покупает [purchased] у [seller]."))
		if(put_in_hands(purchased))
			var/obj/item/food/meal = purchased
			var/obj/item/reagent_containers/cup/soda_cans/drink = purchased
			if(istype(meal))
				INVOKE_ASYNC(meal, TYPE_PROC_REF(/obj/item/food, attack), src, src)
			else if(istype(drink))
				drink.open_soda(src)
				INVOKE_ASYNC(drink, TYPE_PROC_REF(/obj/item/reagent_containers/cup, try_drink), src, src)
	return bought_meal

/datum/cyberpunk_business/city_stall
	var/datum/weakref/counter_ref

/datum/cyberpunk_business/city_stall/get_business_area()
	return get_area(counter_ref?.resolve())

/mob/living/carbon/human/cyberpunk_npc/vendor/proc/cyb_get_stall_business(create_if_missing = TRUE)
	RETURN_TYPE(/datum/cyberpunk_business)
	if(!cyberpunk_work_point || !cyberpunk_npc_profile)
		return null
	// Public counters keep their own till even if a player opens a business nearby.
	if(cyb_stall_business || !create_if_missing)
		return cyb_stall_business
	var/datum/cyberpunk_business/city_stall/business = new
	var/datum/bank_account/account = new("[name] stall", null, 1, TRUE)
	account.adjust_money(istype(src, /mob/living/carbon/human/cyberpunk_npc/vendor/fixer) ? 3000 : 600, "City stall opening balance")
	business.id = SScyberpunk_property.next_cyberpunk_business_id++
	business.name = "[name] stall"
	business.account_id = account.account_id
	business.owner_name = real_name
	business.registered_to = "city"
	business.counter_ref = WEAKREF(cyberpunk_work_point)
	business.warehouse_surplus_percent = 100
	for(var/datum/cyberpunk_npc_shop_item/entry in cyberpunk_npc_profile.shop_items)
		var/obj/item/product = entry.item_path
		var/item_label = entry.stock_label(business)
		if(entry.stock > 0 && !business.get_stock_amount(item_label) && cp13_market_can_supply(product))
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
		if(entry.stock < 2 || entry.market_tier >= 2)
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
	var/cyb_waiting_to_sleep = FALSE
	var/cyb_vendor_rest_day = -1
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
	if(visible_suspect && kind != "пропуск смены")
		ai_controller?.cyberpunk_report_threat(suspect, 2, kind)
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
		SScyberpunk_city_ai.cyb_security_alert(location, "[incident.id] · [kind]")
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
			if(controller && incident.officer_destination && controller.blackboard[BB_CP_ROUTE_TARGET] == incident.officer_destination)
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
			var/turf/escort_point = get_turf(vendor.ai_controller?.blackboard[BB_CP_SCHEDULE_POINT])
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
	set desc = "Выдать и включить личный маяк доставки Старлайт. Нужна подписка или открытый доступ к торговой сети."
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
	var/character_key = SScyberpunk_property.get_cyberpunk_business_key(living_user, living_user.get_bank_account())
	if(!corporation || (!corporation.is_subscribed(living_user) && !corporation.has_edict("starlight_trade_analysis")))
		to_chat(living_user, span_warning("Старлайт · Для активации маяка доставки нужна подписка или открытый доступ к торговой сети."))
		return
	if(!character_key || (owner_key && owner_key != character_key))
		living_user.balloon_alert(living_user, "нет доступа к маяку")
		return
	owner_key = character_key
	active = !active
	if(active)
		for(var/obj/item/cyberpunk_delivery_beacon/other as anything in GLOB.cyberpunk_starlight_beacons)
			if(other != src && other.owner_key == owner_key)
				other.active = FALSE
	living_user.balloon_alert(living_user, active ? "маяк доставки включён" : "маяк доставки выключен")
	if(active)
		to_chat(living_user, span_notice("Старлайт · Положите маяк на пол и выберите доставку к своему маяку при заказе. Повторная активация в руке отключит его."))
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
		// Try the other stops before dispatching another drone to the failed one.
		if(route_kind == "drone")
			next_stop = next_stop % 3 + 1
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
	parent_type = /obj/vehicle/ridden/cyberpunk/avi/automated
	name = "АВИ испытательной службы"
	animate_movement = SLIDE_STEPS
	freight_step_delay = 0.7 SECONDS
	cyberpunk_route_corporation_id = CYBERPUNK_CORP_STARLIGHT
	avi_timeout = 100 SECONDS
	var/datum/weakref/test_route
	var/test_airborne = FALSE
	var/test_takeoff_pending = FALSE

/obj/vehicle/ridden/cyberpunk/avi/logistics_test/cyberpunk_avi_find_exit_turf(turf/origin)
	return null

/obj/vehicle/ridden/cyberpunk/avi/logistics_test/process(seconds_per_tick)
	if(avi_state == "despawn")
		avi_state = null
	return ..()

/obj/vehicle/ridden/cyberpunk/avi/logistics_test/advance_avi_route(turf/target)
	if(throwing || !target)
		return ..()
	var/turf/current = get_turf(src)
	if(current == target)
		if(!test_airborne)
			return ..()
		test_airborne = FALSE
		test_takeoff_pending = FALSE
		animate(src, pixel_z = 0, time = 0.6 SECONDS)
		return TRUE
	if(!test_airborne)
		if(!can_operate_cyberpunk_vehicle(null, altitude_change = TRUE))
			return TRUE
		test_airborne = TRUE
		test_takeoff_pending = TRUE
		animate(src, pixel_z = 12, time = 0.6 SECONDS)
		return TRUE
	if(test_takeoff_pending)
		test_takeoff_pending = FALSE
		if(current.z < target.z)
			var/turf/above = get_step_multiz(current, UP)
			if(cyberpunk_avi_can_occupy(above) && can_z_move(UP, current, above, z_move_flags = ZMOVE_FLIGHT_FLAGS) && zMove(UP, above, z_move_flags = ZMOVE_FLIGHT_FLAGS))
				return TRUE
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
		// Only the dedicated test route services this fixture without a customer contract.
		if(istype(vendor, /obj/machinery/vending/cyberpunk_corporate/ryaznov/cyberpunk_test) && vendor.repair_cyberpunk_machine_wear(25))
			result = "Устранён износ [vendor.name]"
		else
			result = "Не удалось обслужить [vendor.name]. Проверьте автомат стенда Рязнова"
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


/// Regrow only the mined rock on the quarry's natural floor, without overwriting construction.
/proc/cyberpunk_regrow_starlight_ore(x, y, z)
	var/turf/site = locate(x, y, z)
	if(!istype(site, /turf/open/misc/asteroid/basalt) || !istype(get_area(site), /area/cyberpunk/city/corporate/starlight/staff_mine))
		return
	if(site.is_blocked_turf())
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_regrow_starlight_ore), x, y, z), 1 MINUTES)
		return
	site.ChangeTurf(/turf/closed/mineral/random/high_chance/volcanic/starlight_mine)


/// The city carries departmental traffic on a single relay across its public floors.
/obj/machinery/telecomms/allinone/cyberpunk_city
	name = "ретранслятор служебной связи"
	desc = "Ретранслирует служебные каналы между уровнями Брайт-Сити."
	freq_listening = list(FREQ_MEDICAL, FREQ_ENGINEERING, FREQ_SUPPLY, FREQ_SECURITY)

/obj/machinery/telecomms/allinone/cyberpunk_city/receive_signal(datum/signal/subspace/signal)
	if(!istype(signal) || !on || !is_freq_listening(signal) || signal.data["done"])
		return
	var/turf/origin = get_turf(signal.source)
	if(!origin || !GLOB.cyberpunk_city_map_bounds["[origin.z]"])
		return
	var/list/city_levels = list()
	for(var/level in GLOB.cyberpunk_city_map_bounds)
		city_levels += text2num(level)
	var/list/original_levels = signal.levels
	signal.levels = city_levels
	. = ..()
	if(!signal.data["done"])
		signal.levels = original_levels

/mob/living
	var/cyb_warned_by
	var/cyb_warning_kind
	var/cyb_warning_deadline
	var/cyb_exit_until
	var/cyb_exit_company
	var/list/cyb_injury
	var/cyb_murder_until = 0
	var/cyb_petty_history = FALSE

/// Never infer hostility from tools in a bag, an operating scalpel or a holstered weapon.
/proc/cyb_visit_violation(mob/living/carbon/person, company_id)
	if(!company_id || cyberpunk_corporate_area_id(person) != company_id || cyberpunk_living_has_corporate_zone_access(person, company_id))
		return null
	var/area/room = get_area(person)
	var/datum/cyb_zone/zone = room.cyb_zone_at(person.z)
	if(zone.policy == "secure")
		return "secure"
	if(zone.policy == "public" || (person.cyb_exit_company == company_id && world.time < person.cyb_exit_until))
		return null
	if(zone.policy == "guest")
		for(var/obj/item/held in person.held_items)
			if(isgun(held) || istype(held, /obj/item/melee) || istype(held, /obj/item/grenade) || istype(held, /obj/item/knife))
				return "weapon"
		if(person.stealth_mode)
			return "cloak"
		return null
	if(zone.admits(person) || cyb_corporate_guest_is_escorted(person, SScyberpunk_corporations.cyberpunk_corporations[company_id]))
		return null
	return "staff"

/mob/living/proc/cyb_ignored_warning(mob/living/carbon/human/cyberpunk_npc/guard, violation)
	var/company_id = guard.cyberpunk_corporation_id
	if(cyb_warned_by == company_id && cyb_warning_kind == violation && world.time < cyb_warning_deadline + 1 MINUTES)
		return world.time >= cyb_warning_deadline
	cyb_warned_by = company_id
	cyb_warning_kind = violation
	cyb_warning_deadline = world.time + 20 SECONDS
	var/message = "Покиньте служебную зону или предъявите пропуск"
	if(violation == "weapon")
		message = "Уберите оружие"
	else if(violation == "cloak")
		message = "Отключите маскировку"
	guard.say("[name]! [message]. У вас двадцать секунд.")
	to_chat(src, span_warning("[guard.name] требует выполнить распоряжение. [message]."))
	return FALSE

/// Only a witnessed, injurious strike can link a death to an attacker.
/mob/living/proc/cyb_record_injury(mob/living/attacker, mob/living/carbon/human/cyberpunk_npc/witness)
	if(attacker == src || !attacker || !witness || witness.cyberpunk_staff_slot?.role != "police")
		return
	var/mob/living/carbon/injured = src
	if(stat != DEAD && !HAS_TRAIT(src, TRAIT_CRITICAL_CONDITION) && (!istype(injured) || injured.get_total_bleed_rate() <= 0))
		return
	if(!cyb_injury)
		cyb_injury = list("actor" = WEAKREF(attacker), "witnesses" = list(), "time" = world.time)
	var/list/witnesses = cyb_injury["witnesses"]
	witnesses |= WEAKREF(witness)
	if(stat == DEAD)
		cyb_review_death()

/mob/living/proc/cyb_review_death()
	if(!cyb_injury || stat != DEAD)
		return
	var/list/report = cyb_injury
	cyb_injury = null
	var/datum/weakref/source_ref = report["actor"]
	var/mob/living/attacker = source_ref.resolve()
	if(!attacker || world.time - report["time"] > 1 MINUTES)
		return
	for(var/datum/weakref/officer_ref as anything in report["witnesses"])
		var/mob/living/carbon/human/cyberpunk_npc/officer = officer_ref.resolve()
		if(!officer || officer.stat != CONSCIOUS || officer.z != z || officer.is_blind() || !can_see(officer, src, 7))
			continue
		attacker.cyb_murder_until = world.time + 10 MINUTES
		officer.ai_controller?.cyb_report_law_case(get_turf(src), attacker, "убийство", 5)
		log_game("Свидетель убийства [key_name(officer)], погибший [key_name(src)], подозреваемый [key_name(attacker)].")

/datum/ai_controller
	var/datum/cyb_booking/cyb_booking

GLOBAL_LIST_EMPTY(cyb_custody_stops)

/obj/effect/landmark/cyb_custody_stop
	name = "выход с территории"
	var/route

/obj/effect/landmark/cyb_custody_stop/Initialize(mapload)
	. = ..()
	GLOB.cyb_custody_stops[route] = get_turf(src)

/obj/effect/landmark/cyb_custody_stop/Destroy()
	if(GLOB.cyb_custody_stops[route] == get_turf(src))
		GLOB.cyb_custody_stops -= route
	return ..()

/datum/cyb_booking
	var/obj/structure/closet/secure_closet/cyb_evidence/locker
	var/obj/machinery/status_display/door_timer/cyb_cell/cell
	var/obj/vehicle/ridden/cyberpunk/avi/automated/prison/transport
	var/turf/destination
	var/company
	var/reason
	var/duration
	var/strikes = 0
	var/confiscated = FALSE
	var/expulsion_only = FALSE

/datum/cyb_booking/proc/prepare(mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/human/person, charge)
	reason = charge
	if(officer.cyberpunk_staff_slot?.role == "guard")
		company = officer.cyberpunk_corporation_id
		destination = GLOB.cyb_custody_stops[company]
		if(!company || !destination)
			return FALSE
		if(reason == "вторжение" && cyb_visit_violation(person, company) == "staff")
			expulsion_only = TRUE
			return TRUE
	else if(person.cyb_murder_until > world.time || reason == "убийство")
		if(!reserve_flight())
			return FALSE
	else
		switch(reason)
			if("тайный обыск", "карманная кража", "попытка кражи", "кража", "толчок", "толчок в стену")
				duration = person.cyb_petty_history ? 15 MINUTES : 5 MINUTES
			else
				duration = 30 MINUTES
		for(var/obj/machinery/status_display/door_timer/cyb_cell/monitor as anything in GLOB.cyb_cells)
			if(monitor.available())
				cell = monitor
				cell.reservation = WEAKREF(src)
				destination = get_turf(cell)
				break
		if(!destination)
			return FALSE
	for(var/obj/structure/closet/secure_closet/cyb_evidence/candidate as anything in GLOB.cyb_evidence_lockers)
		if(candidate.company != company || !candidate.available())
			continue
		if(!locker || !length(candidate.contents) || candidate.sealed_at < locker.sealed_at)
			locker = candidate
			if(!length(candidate.contents))
				break
	if(!locker)
		return FALSE
	locker.reservation = WEAKREF(src)
	return TRUE

/datum/cyb_booking/proc/reserve_flight()
	var/obj/vehicle/ridden/cyberpunk/avi/automated/prison/plane = locate() in GLOB.cyb_custody_stops["avi"]
	if(!plane || !plane.available())
		return FALSE
	if(cell)
		cell.reservation = null
		cell = null
	reason = "убийство"
	transport = plane
	transport.reservation = WEAKREF(src)
	destination = get_turf(transport)
	return TRUE

/datum/cyb_booking/proc/route_to_destination(datum/ai_controller/ai, mob/living/carbon/human/person)
	// Assigning a new route clears the old task, but this booking spans both legs.
	ai.cyb_booking = null
	ai.cyberpunk_assign_city_task(CP_AI_TASK_GUARD, person, destination, person, null, 2 MINUTES)
	ai.cyb_booking = src
	ai.set_blackboard_key(BB_CP_CARGO_STATUS, CP_AI_CARGO_CARRIED)
	ai.set_blackboard_key(BB_CP_CITY_TASK_STATE, CP_AI_TASK_ROUTE_TO_TARGET)
	return TRUE

/// Keep the patrol's actual cuffs in circulation after a completed transfer.
/mob/living/carbon/proc/cyb_release_cuffs(mob/living/officer)
	var/obj/item/restraints/handcuffs/cuffs = handcuffed
	uncuff()
	if(!QDELETED(cuffs) && cuffs.loc == loc && !QDELETED(officer) && get_dist(src, officer) <= 2 && z == officer.z)
		cuffs.forceMove(officer)

/datum/cyb_booking/proc/arrive(datum/ai_controller/ai, mob/living/carbon/human/cyberpunk_npc/officer, mob/living/carbon/human/person)
	if(!istype(person) || person.stat == DEAD || !person.handcuffed || officer.pulling != person || !officer.Adjacent(person))
		return FALSE
	// A wounded victim may die while the suspect is already under escort.
	if(cell && person.cyb_murder_until > world.time && reserve_flight() && !locker)
		return route_to_destination(ai, person)
	if(locker)
		if(!confiscated)
			if(!locker.store_outfit(person, officer, reason))
				return FALSE
			confiscated = TRUE
		if(company && strikes < 5 && person.stat == CONSCIOUS && !HAS_TRAIT(person, TRAIT_CRITICAL_CONDITION) && person.health > 5)
			var/zone = pick(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
			officer.do_attack_animation(person, ATTACK_EFFECT_PUNCH)
			playsound(person, 'sound/items/weapons/punch1.ogg', 35, TRUE)
			person.apply_damage(rand(1, 3), BRUTE, zone, person.run_armor_check(zone, MELEE))
			log_combat(officer, person, "punched during corporate detention", addition = "([zone])")
			strikes++
			return TRUE
		locker = null
		return route_to_destination(ai, person)
	if(transport)
		if(!transport.board_prisoner(person, officer))
			return FALSE
	else
		if(company)
			if(!ai.cyberpunk_deliver_city_cargo())
				return FALSE
			person.cyb_warned_by = null
			person.cyb_exit_company = company
			person.cyb_exit_until = world.time + 30 SECONDS
			person.cyb_release_cuffs(officer)
			if(!expulsion_only)
				person.Knockdown(3 SECONDS)
				officer.visible_message(span_warning("[officer] подсекает ноги [person]."))
			officer.say("Покиньте территорию.")
		else
			if(!cell || !cell.admit(person, duration, officer))
				person.uncuff()
				return FALSE
			if(duration <= 15 MINUTES)
				person.cyb_petty_history = TRUE
			var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(person)
			if(record)
				record.wanted_status = WANTED_PRISONER
				update_matching_security_huds(record.name)
			officer.say("[person.name], [reason]. Срок [DisplayTimeText(duration)].")
	ai.cyberpunk_complete_city_task("задержание оформлено")
	return TRUE

/mob/living/carbon/human
	var/tmp/cp13_demand_at = 0

/mob/living/carbon/human/cyberpunk_npc
	var/tmp/cp13_demand_pending = FALSE
	var/tmp/cp13_net_at
	var/tmp/cp13_net_until
	var/tmp/datum/weakref/cp13_net_target

/// Called only after a street encounter actually passes its cooldown and chance roll.
/mob/living/carbon/human/cyberpunk_npc/proc/cp13_risky_mark(mob/living/carbon/human/person)
	if(QDELETED(person) || person.combat_mode || person.incapacitated || person.buckled || person.body_position != STANDING_UP || person.handcuffed || !Adjacent(person) || !can_see(src, person, 1))
		return TRUE
	for(var/obj/item/held in person.held_items)
		if(isgun(held) || istype(held, /obj/item/melee) || istype(held, /obj/item/grenade) || istype(held, /obj/item/knife))
			return TRUE
	var/witnesses = 0
	for(var/mob/living/carbon/human/witness in view(5, src))
		if(witness == person || witness == src || witness.stat != CONSCIOUS || witness.is_blind() || !can_see(witness, src, 5))
			continue
		var/mob/living/carbon/human/cyberpunk_npc/staff = witness
		if(istype(staff) && (staff.cyberpunk_staff_slot?.role in list("police", "guard")))
			return TRUE
		if(++witnesses >= 2)
			return TRUE
	return FALSE

/// Find one visible accomplice only when the demand actually starts.
/mob/living/carbon/human/cyberpunk_npc/proc/cp13_lookout(mob/living/carbon/human/person)
	for(var/mob/living/carbon/human/cyberpunk_npc/peer in view(3, src))
		if(peer == src || peer.cyb_street_role != "troublemaker" || peer.cp13_demand_pending || peer.cp13_visit || peer.cp13_net_until || peer.cyb_street_action_at > world.time)
			continue
		if(peer.cyb_street_available() && !peer.is_blind() && can_see(peer, person, 3) && peer.cp13_escape_point(person))
			return peer

/mob/living/carbon/human/cyberpunk_npc/proc/cp13_demand(mob/living/carbon/human/person)
	if(cp13_demand_pending || !cyb_street_available() || person.cp13_demand_at > world.time)
		return
	if(cp13_risky_mark(person) || !cp13_escape_point(person))
		cyb_leave_scene(person)
		return
	var/datum/bank_account/payer = person.get_bank_account()
	if(!payer)
		return
	var/mob/living/carbon/human/cyberpunk_npc/peer = cp13_lookout(person)
	if(peer)
		peer.cp13_demand_pending = TRUE
		peer.cyb_street_action_at = world.time + 5 MINUTES
		if(peer.ai_controller.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_PATROL)
			peer.ai_controller.cyberpunk_complete_city_task("На стрёме")
		peer.face_atom(person)
		peer.say("Я смотрю за улицей.")
	cp13_demand_pending = TRUE
	person.cp13_demand_at = world.time + 10 MINUTES
	if(ai_controller.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_PATROL)
		ai_controller.cyberpunk_complete_city_task("Разговор на улице")
	face_atom(person)
	say("Двадцатку за проход. И разойдёмся.")
	cyberpunk_city_witness_event("вымогательство", src, src, person)
	var/response = tgui_alert(person, "Отдать 20 кр.?", name, list("Отказать", "Заплатить", "Пригрозить"), timeout = 8 SECONDS, autofocus = FALSE)
	if(!QDELETED(peer))
		peer.cp13_demand_pending = FALSE
	if(QDELETED(src))
		return
	cp13_demand_pending = FALSE
	if(QDELETED(person) || !person.client || !cyb_street_available())
		return
	if(response == "Заплатить" && cp13_collect_demand(person, payer))
		say("Проходи.")
	else if(response == "Пригрозить" && Adjacent(person))
		say("Да ладно, шучу я!")
	else if(response == "Отказать" && !QDELETED(peer) && peer.cyb_street_available() && peer.z == z && get_dist(peer, src) <= 3 && can_see(peer, person, 3) && !cp13_risky_mark(person))
		var/turf/landing = get_step(person, get_dir(src, person))
		if(cyb_stopping_place(landing) && landing.can_cross_safely(person))
			disarm(person)
	if(!QDELETED(peer))
		peer.cyb_leave_scene(person)
	cyb_leave_scene(person)

/mob/living/carbon/human/cyberpunk_npc/proc/cp13_collect_demand(mob/living/carbon/human/person, datum/bank_account/payer)
	if(cyb_street_role != "troublemaker" || !cyb_street_available() || cp13_risky_mark(person) || QDELETED(payer) || person.get_bank_account() != payer || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	var/datum/bank_account/wallet = cp13_wallet()
	return wallet != payer && wallet.transfer_money(payer, 20, "Плата за проход")

/datum/controller/subsystem/cyberpunk_city_ai
	var/list/cp13_recent_reports = list()

/// A bounded debounce per area and incident kind. Never publish an actor or a victim.
/datum/controller/subsystem/cyberpunk_city_ai/proc/cp13_file_report(turf/scene, reason)
	if(!scene || !GLOB.news_network || !(reason in list("взрыв", "выстрел", "нападение", "связывание", "толчок в стену", "попытка кражи", "вымогательство")))
		return FALSE
	var/area/district = get_area(scene)
	var/key = "[REF(district)]-[scene.z]-[reason]"
	if(cp13_recent_reports[key] > world.time)
		return FALSE
	var/channel = "Брайт-Сити · очевидцы"
	if(!GLOB.news_network.network_channels_by_name[channel])
		GLOB.news_network.create_feed_channel(channel, "Starlight City Network", "Сводки с улиц города", locked = TRUE)
	if(!GLOB.news_network.submit_article("В кадре · [html_encode(get_area_name(scene))] · [reason].", "Уличный эфир", channel, null, update_alert = FALSE))
		return FALSE
	cp13_recent_reports[key] = world.time + 2 MINUTES
	return TRUE

/// Only civilians with a functioning neural interface use a normal, short-range session.
/// Pick one nearby public landmark per visit. Never issue device commands for a passer-by.
/mob/living/carbon/human/cyberpunk_npc/proc/cp13_net_landmark(datum/cyberspace_session/session)
	var/atom/fallback
	for(var/obj/effect/feature in range(min(2, CYBERSPACE_RETURN_TO_BODY_RANGE), session.avatar_origin))
		if(istype(feature, /obj/effect/cyberspace_node_shell))
			if(cyb_street_role == "informant" || cyb_street_role == "paranoid")
				return feature
			fallback = feature
		else if(istype(feature, /obj/effect/cyberspace_object_trace))
			if(cyb_street_role != "informant" && cyb_street_role != "paranoid")
				return feature
			fallback = feature
	return fallback

/mob/living/carbon/human/cyberpunk_npc/proc/cp13_net_walk()
	if(cp13_net_until)
		var/datum/cyberspace_session/session = cyberspace_session
		if(!session?.active || !session.avatar || client || mind?.key)
			cp13_net_until = null
			cp13_net_target = null
			return FALSE
		if(world.time >= cp13_net_until || stat != CONSCIOUS || handcuffed || pulledby || !has_neural_implant() || cyberpunk_has_active_threat() || ai_controller?.blackboard[BB_CP_PANIC_UNTIL] > world.time)
			cp13_net_until = null
			cp13_net_target = null
			session.end_session(FALSE)
			return TRUE
		var/atom/goal = cp13_net_target?.resolve()
		if(goal && goal.z == session.avatar.z && get_dist(session.avatar, goal) <= 1)
			session.avatar.face_atom(goal)
			cp13_net_until = min(cp13_net_until, world.time + 4 SECONDS)
			return TRUE
		var/direction = goal ? get_dir(session.avatar, goal) : pick(GLOB.cardinals)
		var/turf/destination = get_step(session.avatar, direction)
		if(destination && get_dist(destination, session.avatar_origin) <= min(2, CYBERSPACE_RETURN_TO_BODY_RANGE) && istype(destination, /turf/open/indestructible/cyberspace) && !istype(destination, /turf/open/indestructible/cyberspace/veil))
			session.avatar.relaymove(src, direction)
		return TRUE
	if(!cp13_net_at || world.time < cp13_net_at || cyberspace_session || client || mind?.key || cp13_visit || cyb_station || cyb_train || cp13_demand_pending)
		return FALSE
	cp13_net_at = world.time + rand(6 MINUTES, 12 MINUTES)
	if(!has_neural_implant() || !cyb_public_walk(loc) || SScyberpunk_city_ai.curbs[loc] || (locate(/obj/structure/stairs) in loc) || (locate(/obj/machinery/door) in loc) || !SScyberspace?.global_layer || !start_cyberspace_session())
		return FALSE
	var/atom/goal = cp13_net_landmark(cyberspace_session)
	cp13_net_target = goal ? WEAKREF(goal) : null
	cp13_net_until = world.time + rand(15 SECONDS, 30 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(cp13_net_walk)), cp13_net_until - world.time)
	return TRUE

/mob/living/carbon/human/cyberpunk_npc
	var/tmp/cp13_taxi_at = 0

/// Only a passing pedestrian next to a parked, open taxi can take a ride.
/mob/living/carbon/human/cyberpunk_npc/proc/cp13_seek_taxi(list/reserved)
	if(world.time < cp13_taxi_at || cyb_train || cyb_station || !(cyb_outing == "passer" || cyb_street_role == "wealthy") || !istype(src, /mob/living/carbon/human/cyberpunk_npc/bystander))
		return FALSE
	cp13_taxi_at = world.time + 30 SECONDS
	for(var/obj/vehicle/sealed/car/cyberpunk/car in orange(1, src))
		if(!car.taxi_trip?.driver?.client || car.cy_get_speed() >= 1 || car.doors_locked || length(car.taxi_trip.riders) || !car.enter_checks(src))
			continue
		var/turf/destination = SScyberpunk_city_ai.cyb_walk_destination(src, reserved)
		if(!destination || get_dist(destination, src) < 8 || !car.cp13_board_customer(src, destination))
			continue
		reserved[destination] = TRUE
		return TRUE
	return FALSE

/obj/vehicle/sealed/car/cyberpunk/proc/cp13_board_customer(mob/living/carbon/human/cyberpunk_npc/bystander/rider, turf/destination)
	var/datum/cyberpunk_taxi_trip/meter = taxi_trip
	if(!istype(rider) || rider.client || rider.mind?.key || rider.cp13_visit || !destination || destination.z != z || !meter?.driver || !is_driver(meter.driver) || length(meter.riders) || doors_locked || cy_get_speed() >= 1 || !enter_checks(rider))
		return FALSE
	var/datum/bank_account/wallet = rider.cp13_wallet()
	var/limit = min(wallet.account_balance, rider.cyb_street_role == "wealthy" ? 150 : 40)
	var/estimate = meter.prices["base"] + CEILING(get_dist(src, destination) / 10, 1) * meter.prices["distance"]
	if(!estimate || estimate > limit || wallet == meter.recipient || !SSeconomy.is_cyberpunk_bank_online() || !mob_enter(rider))
		return FALSE
	meter.riders[rider] = list("payer" = wallet, "start" = meter.pixels, "wait" = meter.wait_time, "stop" = destination, "limit" = limit)
	rider.cp13_taxi_at = world.time + 10 MINUTES
	to_chat(meter.driver, span_notice("[rider] · [get_area_name(destination)] ([destination.x], [destination.y]). Остановитесь рядом. Бюджет до [limit] кр."))
	addtimer(CALLBACK(src, PROC_REF(cp13_check_stop), WEAKREF(rider), taxi_sequence, world.time + 2 MINUTES), 2 SECONDS)
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/cp13_check_stop(datum/weakref/rider_ref, sequence, deadline)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/rider = rider_ref?.resolve()
	if(!rider || rider.loc != src || rider.client || rider.mind?.key || rider.stat != CONSCIOUS)
		return
	var/list/ticket = taxi_trip?.riders?[rider]
	if(ticket && sequence != taxi_sequence)
		return
	var/turf/stop = ticket?["stop"]
	if(cy_get_speed() < 1 && (!stop || deadline <= world.time || (stop.z == z && get_dist(stop, src) <= 3)))
		mob_exit(rider)
		return
	addtimer(CALLBACK(src, PROC_REF(cp13_check_stop), rider_ref, sequence, deadline), 2 SECONDS)
