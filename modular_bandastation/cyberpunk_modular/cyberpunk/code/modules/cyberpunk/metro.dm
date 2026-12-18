GLOBAL_LIST_EMPTY(cyberpunk_metro_stops)
GLOBAL_LIST_EMPTY(cyberpunk_metro_route_points)
GLOBAL_LIST_EMPTY(cyberpunk_metro_route_path_cache)
GLOBAL_LIST_EMPTY(cyberpunk_metro_interiors)
GLOBAL_LIST_EMPTY(cyberpunk_metro_trains)
GLOBAL_LIST_EMPTY(cyberpunk_metro_doors)

#define CYBERPUNK_METRO_TRAIN_TEMPLATE "_maps/templates/cyberpunk_metro_train_32x5.dmm"
#define CYBERPUNK_METRO_EXTERIOR_CARS 3
#define CYBERPUNK_METRO_MOVE_STEP_DELAY (0.1 SECONDS)

SUBSYSTEM_DEF(cyberpunk_metro)
	name = "Cyberpunk Metro"
	wait = CYBERPUNK_METRO_MOVE_STEP_DELAY
	priority = FIRE_PRIORITY_DEFAULT
	/// Interior reservations created for generated trains. Kept alive for the whole round.
	var/list/datum/turf_reservation/generated_reservations = list()
	/// Generated route/train keys, so re-initialization does not duplicate consists.
	var/list/generated_trains = list()
	/// Route generation is delayed until map landmarks finish initializing.
	var/routes_built = FALSE

/datum/controller/subsystem/cyberpunk_metro/Initialize(start_timeofday)
	return SS_INIT_SUCCESS

/datum/controller/subsystem/cyberpunk_metro/proc/try_build_route_trains()
	if(routes_built)
		return TRUE
	if(!length(GLOB.cyberpunk_metro_stops))
		return FALSE
	var/created_trains = build_route_trains()
	routes_built = TRUE
	return !!created_trains

/datum/controller/subsystem/cyberpunk_metro/proc/build_route_trains()
	var/created_trains = 0
	var/list/routes = list()
	for(var/obj/effect/landmark/cyberpunk_metro_stop/stop as anything in GLOB.cyberpunk_metro_stops)
		if(QDELETED(stop) || !stop.route_id)
			continue
		if(!routes[stop.route_id])
			routes[stop.route_id] = list(
				"train_count" = 1,
				"template_path" = CYBERPUNK_METRO_TRAIN_TEMPLATE,
			)
		var/list/route_data = routes[stop.route_id]
		route_data["train_count"] = max(route_data["train_count"], stop.train_count)
		if(stop.train_template_path)
			route_data["template_path"] = stop.train_template_path

	for(var/route_id as anything in routes)
		if(cyberpunk_metro_train_for_route(route_id))
			continue
		var/list/stops = cyberpunk_metro_route_stops(route_id)
		if(length(stops) < 2)
			stack_trace("Cyberpunk metro route '[route_id]' needs at least two stop landmarks.")
			continue
		if(!length(cyberpunk_metro_route_path(route_id)))
			continue
		var/list/route_data = routes[route_id]
		var/train_count = max(1, route_data["train_count"])
		var/start_offset = 0
		for(var/train_index in 1 to train_count)
			var/train_id = "[route_id]#[train_index]"
			if(generated_trains[train_id] || cyberpunk_metro_train_for_route(route_id, train_id))
				continue
			var/obj/effect/landmark/cyberpunk_metro_stop/start_stop = stops[((start_offset + train_index - 1) % length(stops)) + 1]
			if(!load_train_interior(route_id, train_id, route_data["template_path"]))
				continue
			var/obj/structure/cyberpunk_metro_train/controller = create_train_consist(route_id, train_id, start_stop)
			if(!controller)
				continue
			generated_trains[train_id] = TRUE
			created_trains++
	return created_trains

/datum/controller/subsystem/cyberpunk_metro/proc/load_train_interior(route_id, train_id, template_path)
	if(!fexists(template_path))
		stack_trace("Cyberpunk metro route '[route_id]' could not find train template '[template_path]'.")
		return FALSE
	var/datum/map_template/template = new(template_path, "Cyberpunk Metro Train [route_id] [train_id]")
	if(!template.width || !template.height)
		stack_trace("Cyberpunk metro route '[route_id]' train template '[template_path]' has invalid bounds.")
		qdel(template)
		return FALSE
	var/datum/turf_reservation/reservation = SSmapping.request_turf_block_reservation(template.width, template.height, 1)
	if(!reservation || !length(reservation.bottom_left_turfs))
		stack_trace("Cyberpunk metro route '[route_id]' failed to reserve [template.width]x[template.height] train interior.")
		qdel(template)
		return FALSE
	generated_reservations += reservation
	template.returns_created_atoms = TRUE
	var/turf/load_turf = reservation.bottom_left_turfs[1]
	if(!template.load(load_turf))
		stack_trace("Cyberpunk metro route '[route_id]' failed to load train interior template '[template_path]'.")
		generated_reservations -= reservation
		reservation.Release()
		qdel(reservation)
		qdel(template)
		return FALSE

	var/updated_landmarks = FALSE
	for(var/atom/created as anything in template.created_atoms)
		if(istype(created, /obj/effect/landmark/cyberpunk_metro_interior))
			var/obj/effect/landmark/cyberpunk_metro_interior/interior = created
			interior.route_id = route_id
			interior.train_id = train_id
			updated_landmarks = TRUE
			continue
		if(istype(created, /obj/structure/cyberpunk_metro_door))
			var/obj/structure/cyberpunk_metro_door/door = created
			door.route_id = route_id
			door.train_id = train_id

	if(!updated_landmarks)
		for(var/turf/reserved_turf as anything in reservation.reserved_turfs)
			for(var/obj/effect/landmark/cyberpunk_metro_interior/interior in reserved_turf)
				interior.route_id = route_id
				interior.train_id = train_id
				updated_landmarks = TRUE
			for(var/obj/structure/cyberpunk_metro_door/door in reserved_turf)
				door.route_id = route_id
				door.train_id = train_id

	template.created_atoms.Cut()
	qdel(template)
	if(!updated_landmarks)
		stack_trace("Cyberpunk metro route '[route_id]' train interior has no interior landmark.")
		return FALSE
	return TRUE

/datum/controller/subsystem/cyberpunk_metro/proc/create_train_consist(route_id, train_id, obj/effect/landmark/cyberpunk_metro_stop/start_stop)
	var/turf/origin = get_turf(start_stop)
	if(!origin)
		return null
	var/list/created_segments = list()
	var/list/segment_types = list(
		/obj/structure/cyberpunk_metro_train/locomotive,
		/obj/structure/cyberpunk_metro_train/car,
		/obj/structure/cyberpunk_metro_train/car/second,
	)
	for(var/index in 1 to min(CYBERPUNK_METRO_EXTERIOR_CARS, length(segment_types)))
		var/segment_type = segment_types[index]
		var/obj/structure/cyberpunk_metro_train/segment = new segment_type(origin)
		segment.route_id = route_id
		segment.train_id = train_id
		segment.name = "[segment.name] ([route_id] #[index])"
		created_segments += segment
	var/obj/structure/cyberpunk_metro_train/controller = created_segments[1]
	controller.arrive_at(start_stop)
	log_game("Cyberpunk metro generated train [train_id] for route [route_id] at [origin.x],[origin.y],[origin.z].")
	return controller

/datum/controller/subsystem/cyberpunk_metro/fire(resumed)
	if(!routes_built)
		try_build_route_trains()
	for(var/obj/structure/cyberpunk_metro_train/train as anything in GLOB.cyberpunk_metro_trains)
		if(QDELETED(train))
			GLOB.cyberpunk_metro_trains -= train
			continue
		train.process_metro()

/proc/cyberpunk_metro_route_stops(route_id)
	var/list/stops = list()
	for(var/obj/effect/landmark/cyberpunk_metro_stop/stop as anything in GLOB.cyberpunk_metro_stops)
		if(QDELETED(stop) || stop.route_id != route_id)
			continue
		cyberpunk_metro_insert_route_landmark(stops, stop)
	return stops

/proc/cyberpunk_metro_route_path(route_id)
	var/list/cached_route_path = GLOB.cyberpunk_metro_route_path_cache[route_id]
	if(length(cached_route_path))
		return cached_route_path
	var/list/control_points = cyberpunk_metro_route_control_points(route_id)
	if(length(control_points) < 2)
		return control_points
	var/list/route_path = list()
	route_path += control_points[1]
	for(var/index in 1 to length(control_points))
		var/atom/start_point = control_points[index]
		var/atom/end_point = control_points[1]
		if(index < length(control_points))
			end_point = control_points[index + 1]
		var/list/segment = cyberpunk_metro_path_between(start_point, end_point, route_id)
		if(!length(segment))
			stack_trace("Cyberpunk metro route '[route_id]' has no connected rail path between [start_point] and [end_point].")
			return null
		if(length(segment) < 2)
			continue
		for(var/segment_index in 2 to length(segment))
			var/turf/segment_turf = segment[segment_index]
			if(segment_turf == get_turf(end_point))
				if(route_path[length(route_path)] != end_point)
					route_path += end_point
			else if(route_path[length(route_path)] != segment_turf)
				route_path += segment_turf
	GLOB.cyberpunk_metro_route_path_cache[route_id] = route_path
	return route_path

/proc/cyberpunk_metro_route_control_points(route_id)
	var/list/route_points = list()
	for(var/obj/effect/landmark/cyberpunk_metro_stop/stop as anything in GLOB.cyberpunk_metro_stops)
		if(QDELETED(stop) || stop.route_id != route_id)
			continue
		cyberpunk_metro_insert_route_landmark(route_points, stop)
	for(var/obj/effect/landmark/cyberpunk_metro_route_point/route_point as anything in GLOB.cyberpunk_metro_route_points)
		if(QDELETED(route_point) || route_point.route_id != route_id)
			continue
		cyberpunk_metro_insert_route_landmark(route_points, route_point)
	return route_points

/proc/cyberpunk_metro_path_between(atom/start_point, atom/end_point, route_id = "main")
	var/turf/start_turf = get_turf(start_point)
	var/turf/end_turf = get_turf(end_point)
	if(!cyberpunk_metro_rail_at(start_turf, route_id) || !cyberpunk_metro_rail_at(end_turf, route_id) || start_turf.z != end_turf.z)
		return null
	if(start_turf == end_turf)
		return list(start_turf)
	var/list/open_queue = list(start_turf)
	var/list/visited = list()
	var/list/came_from = list()
	visited[start_turf] = TRUE
	while(length(open_queue))
		var/turf/current_turf = open_queue[1]
		open_queue.Cut(1, 2)
		if(current_turf == end_turf)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/next_turf = get_step(current_turf, direction)
			if(!cyberpunk_metro_can_step(current_turf, next_turf, route_id))
				continue
			if(visited[next_turf])
				continue
			visited[next_turf] = TRUE
			came_from[next_turf] = current_turf
			open_queue += next_turf
	if(!visited[end_turf])
		return null
	var/list/reversed_path = list()
	var/turf/walk_turf = end_turf
	while(walk_turf)
		reversed_path += walk_turf
		if(walk_turf == start_turf)
			break
		walk_turf = came_from[walk_turf]
	var/list/path = list()
	var/index = length(reversed_path)
	while(index >= 1)
		path += reversed_path[index]
		index--
	return path

/// Explicit rail edges are authoritative; a metro area alone is never a track.
/obj/structure/fluff/tram_rail/cyberpunk
	name = "metro rail"
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/metro_rails.dmi'
	icon_state = "track_3"
	var/route_id = "main"
	/// Cardinal exits; corners need two perpendicular exits.
	var/rail_connections = NORTH | SOUTH

/obj/structure/fluff/tram_rail/cyberpunk/Initialize(mapload)
	. = ..()
	update_appearance(UPDATE_ICON_STATE)
	cyberpunk_metro_invalidate_route_path(route_id)

/obj/structure/fluff/tram_rail/cyberpunk/update_icon_state()
	. = ..()
	icon_state = "track_[rail_connections & (NORTH | SOUTH | EAST | WEST)]"

/obj/structure/fluff/tram_rail/cyberpunk/Destroy(force)
	cyberpunk_metro_invalidate_route_path(route_id)
	return ..()

/// One rail of the paired tracks beneath the intercity train.
/obj/structure/fluff/tram_rail/cyberpunk_arrival
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/metro_rails.dmi'
	icon_state = "arrival"

/proc/cyberpunk_metro_rail_at(turf/track_turf, route_id)
	if(!isopenturf(track_turf))
		return null
	for(var/obj/structure/fluff/tram_rail/cyberpunk/rail in track_turf)
		if(!QDELETED(rail) && rail.route_id == route_id)
			return rail
	return null

/proc/cyberpunk_metro_can_step(turf/origin_turf, turf/destination_turf, route_id)
	if(!origin_turf || !destination_turf || origin_turf.z != destination_turf.z || get_dist(origin_turf, destination_turf) != 1)
		return FALSE
	var/direction = get_dir(origin_turf, destination_turf)
	if(!(direction in GLOB.cardinals))
		return FALSE
	var/obj/structure/fluff/tram_rail/cyberpunk/from_rail = cyberpunk_metro_rail_at(origin_turf, route_id)
	var/obj/structure/fluff/tram_rail/cyberpunk/to_rail = cyberpunk_metro_rail_at(destination_turf, route_id)
	return from_rail && to_rail && (from_rail.rail_connections & direction) && (to_rail.rail_connections & REVERSE_DIR(direction))

/proc/cyberpunk_metro_invalidate_route_path(route_id)
	if(!route_id)
		GLOB.cyberpunk_metro_route_path_cache.Cut()
		return
	GLOB.cyberpunk_metro_route_path_cache -= route_id

/proc/cyberpunk_metro_insert_route_landmark(list/route_landmarks, atom/route_landmark)
	var/inserted = FALSE
	var/route_order = cyberpunk_metro_route_landmark_order(route_landmark)
	for(var/index in 1 to length(route_landmarks))
		var/atom/other = route_landmarks[index]
		if(route_order < cyberpunk_metro_route_landmark_order(other))
			route_landmarks.Insert(index, route_landmark)
			inserted = TRUE
			break
	if(!inserted)
		route_landmarks += route_landmark

/proc/cyberpunk_metro_route_landmark_order(atom/route_landmark)
	if(istype(route_landmark, /obj/effect/landmark/cyberpunk_metro_stop))
		var/obj/effect/landmark/cyberpunk_metro_stop/stop = route_landmark
		return stop.route_order
	if(istype(route_landmark, /obj/effect/landmark/cyberpunk_metro_route_point))
		var/obj/effect/landmark/cyberpunk_metro_route_point/route_point = route_landmark
		return route_point.route_order
	return 0

/proc/cyberpunk_metro_train_segments(route_id, train_id)
	var/list/segments = list()
	for(var/obj/structure/cyberpunk_metro_train/segment as anything in GLOB.cyberpunk_metro_trains)
		if(QDELETED(segment) || segment.route_id != route_id || segment.train_id != train_id)
			continue
		var/inserted = FALSE
		for(var/index in 1 to length(segments))
			var/obj/structure/cyberpunk_metro_train/other = segments[index]
			if(segment.segment_order < other.segment_order)
				segments.Insert(index, segment)
				inserted = TRUE
				break
		if(!inserted)
			segments += segment
	return segments

/proc/cyberpunk_metro_interior_landmark(route_id, train_id = null)
	var/list/interiors = list()
	for(var/obj/effect/landmark/cyberpunk_metro_interior/interior as anything in GLOB.cyberpunk_metro_interiors)
		if(QDELETED(interior) || interior.route_id != route_id)
			continue
		if(!isnull(train_id) && interior.train_id != train_id)
			continue
		interiors += interior
	if(!length(interiors))
		return null
	return pick(interiors)

/proc/cyberpunk_metro_train_for_route(route_id, train_id = null)
	for(var/obj/structure/cyberpunk_metro_train/train as anything in GLOB.cyberpunk_metro_trains)
		if(QDELETED(train) || train.route_id != route_id || !train.is_controller)
			continue
		if(!isnull(train_id) && train.train_id != train_id)
			continue
		return train
	return null

/obj/effect/landmark/cyberpunk_metro_stop
	name = "CP13 metro stop"
	icon_state = "navigate"
	color = "#00d9ff"
	/// Stops with the same route id are connected into one cyclic route.
	var/route_id = "main"
	/// Lower values are visited earlier.
	var/route_order = 1
	/// Stable mapper-facing id.
	var/stop_id = "stop"
	/// Where passengers appear relative to the stop landmark.
	var/exit_x_offset = 0
	var/exit_y_offset = -1
	/// Number of generated trains for this route. The subsystem uses the highest value across route stops.
	var/train_count = 1
	/// Template used for generated train interiors on this route.
	var/train_template_path = CYBERPUNK_METRO_TRAIN_TEMPLATE

/obj/effect/landmark/cyberpunk_metro_stop/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_metro_stops += src
	cyberpunk_metro_invalidate_route_path(route_id)

/obj/effect/landmark/cyberpunk_metro_stop/Destroy(force)
	GLOB.cyberpunk_metro_stops -= src
	cyberpunk_metro_invalidate_route_path(route_id)
	return ..()

/obj/effect/landmark/cyberpunk_metro_stop/proc/get_exit_turf()
	var/turf/origin = get_turf(src)
	if(!origin)
		return null
	var/turf/target = locate(origin.x + exit_x_offset, origin.y + exit_y_offset, origin.z)
	if(cyberpunk_turf_is_clear_for_city_spawn(target))
		return target
	for(var/direction in GLOB.cardinals)
		target = get_step(origin, direction)
		if(cyberpunk_turf_is_clear_for_city_spawn(target))
			return target
	return origin

/obj/effect/landmark/cyberpunk_metro_route_point
	name = "CP13 metro route point"
	icon_state = "x2"
	color = "#ff3b4f"
	/// Points with the same route id are inserted between metro stops by route_order.
	var/route_id = "main"
	/// Lower values are visited earlier. Use values between stops to draw turns.
	var/route_order = 1

/obj/effect/landmark/cyberpunk_metro_route_point/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_metro_route_points += src
	cyberpunk_metro_invalidate_route_path(route_id)

/obj/effect/landmark/cyberpunk_metro_route_point/Destroy(force)
	GLOB.cyberpunk_metro_route_points -= src
	cyberpunk_metro_invalidate_route_path(route_id)
	return ..()

/obj/effect/landmark/cyberpunk_metro_interior
	name = "CP13 metro interior spawn"
	icon_state = "x2"
	/// Route whose passengers enter here.
	var/route_id = "main"
	/// Specific generated train on the route. Null keeps legacy/manual single-train behavior.
	var/train_id

/obj/effect/landmark/cyberpunk_metro_interior/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_metro_interiors += src

/obj/effect/landmark/cyberpunk_metro_interior/Destroy(force)
	GLOB.cyberpunk_metro_interiors -= src
	return ..()

/obj/structure/cyberpunk_metro_train
	name = "metro train"
	desc = "A city metro train. Drag yourself onto it or click it while it is stopped to board."
	icon = 'icons/obj/tram/tram_structure.dmi'
	icon_state = "tram-part-0"
	base_icon_state = "tram-part"
	anchored = TRUE
	density = TRUE
	layer = TRAM_WALL_LAYER
	resistance_flags = INDESTRUCTIBLE
	/// Route id matching /obj/effect/landmark/cyberpunk_metro_stop and interior landmarks.
	var/route_id = "main"
	/// Specific generated train on a route. Null keeps legacy/manual single-train behavior.
	var/train_id
	var/state = "docked"
	var/dwell_time = 20 SECONDS
	var/travel_time = 30 SECONDS
	var/move_step_delay = CYBERPUNK_METRO_MOVE_STEP_DELAY
	var/next_departure_at = 0
	var/arrival_at = 0
	var/next_move_at = 0
	var/movement_dir = SOUTH
	var/obj/effect/landmark/cyberpunk_metro_stop/current_stop
	var/obj/effect/landmark/cyberpunk_metro_stop/target_stop
	/// Ordered stop + route point list currently used by the locomotive.
	var/list/route_path = list()
	var/route_path_index = 0
	var/target_route_index = 0
	/// Turf history of the locomotive. Following cars move through this trail instead of using a fixed offset.
	var/list/travel_history = list()
	/// Only one segment per train should control movement.
	var/is_controller = TRUE
	/// Position inside the consist. 1 is the locomotive, higher values follow its travel history.
	var/segment_order = 1
	/// Visual placement relative to the current stop. Cars use this when the controller arrives.
	var/segment_x_offset = 0
	var/segment_y_offset = 0

/obj/structure/cyberpunk_metro_train/Initialize(mapload)
	. = ..()
	set_glide_size(DELAY_TO_GLIDE_SIZE(move_step_delay))
	GLOB.cyberpunk_metro_trains += src

/obj/structure/cyberpunk_metro_train/Destroy(force)
	GLOB.cyberpunk_metro_trains -= src
	current_stop = null
	target_stop = null
	route_path = null
	travel_history = null
	return ..()

/obj/structure/cyberpunk_metro_train/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!istype(user))
		return
	board_passenger(user, src)

/obj/structure/cyberpunk_metro_train/mouse_drop_receive(atom/dropped, mob/user, params)
	. = ..()
	if(!isliving(dropped) || dropped != user)
		return
	var/mob/living/passenger = dropped
	board_passenger(passenger, src)

/obj/structure/cyberpunk_metro_train/proc/process_metro()
	if(!is_controller)
		return
	var/list/stops = cyberpunk_metro_route_stops(route_id)
	if(!length(stops))
		return
	if(!current_stop || QDELETED(current_stop))
		if(!length(travel_history))
			arrive_at(stops[1])
		return
	if(state == "docked")
		if(world.time < next_departure_at)
			return
		target_stop = next_stop(stops)
		if(!target_stop || target_stop == current_stop)
			next_departure_at = world.time + dwell_time
			return
		if(!prepare_route_to(target_stop, cyberpunk_metro_route_path(route_id)))
			next_departure_at = world.time + dwell_time
			return
		close_interior_doors()
		state = "moving"
		arrival_at = 0
		next_move_at = world.time
		sync_consist_state()
		visible_message(span_notice("[capitalize(src.name)] leaves [current_stop.stop_id]."))
		return
	if(state == "moving")
		process_train_movement()

/obj/structure/cyberpunk_metro_train/proc/next_stop(list/stops)
	if(!length(stops))
		return null
	var/current_index = stops.Find(current_stop)
	if(!current_index)
		return stops[1]
	current_index++
	if(current_index > length(stops))
		current_index = 1
	return stops[current_index]

/obj/structure/cyberpunk_metro_train/proc/prepare_route_to(obj/effect/landmark/cyberpunk_metro_stop/stop, list/new_route_path)
	if(!stop || QDELETED(stop))
		return FALSE
	if(!length(new_route_path))
		return FALSE
	if(length(new_route_path) < 2)
		return FALSE
	route_path = new_route_path.Copy()
	route_path_index = route_path.Find(current_stop)
	if(!route_path_index)
		route_path_index = route_path.Find(src)
	if(!route_path_index)
		route_path_index = 1
	target_route_index = next_route_path_index(route_path_index)
	return !!target_route_index

/obj/structure/cyberpunk_metro_train/proc/next_route_path_index(index)
	if(!length(route_path))
		return 0
	index++
	if(index > length(route_path))
		index = 1
	return index

/obj/structure/cyberpunk_metro_train/proc/advance_route_point()
	if(!target_route_index)
		return FALSE
	route_path_index = target_route_index
	target_route_index = next_route_path_index(route_path_index)
	return !!target_route_index

/obj/structure/cyberpunk_metro_train/proc/arrive_at(obj/effect/landmark/cyberpunk_metro_stop/stop)
	if(!stop || QDELETED(stop))
		return
	var/turf/origin = get_turf(stop)
	if(!origin || get_turf(src) != origin || !cyberpunk_metro_rail_at(origin, route_id))
		return
	current_stop = stop
	target_stop = null
	state = "docked"
	next_move_at = 0
	next_departure_at = world.time + dwell_time
	route_path = cyberpunk_metro_route_path(route_id)
	route_path_index = route_path.Find(stop)
	target_route_index = 0
	var/new_movement_dir = movement_dir
	if(route_path_index && length(route_path) > 1)
		var/next_index = next_route_path_index(route_path_index)
		var/atom/next_point = route_path[next_index]
		var/turf/next_turf = get_turf(next_point)
		new_movement_dir = get_cardinal_step_dir(origin, next_turf) || movement_dir
	movement_dir = new_movement_dir
	if(!length(travel_history))
		rebuild_travel_history(origin)
	var/list/segments = cyberpunk_metro_train_segments(route_id, train_id)
	for(var/obj/structure/cyberpunk_metro_train/segment as anything in segments)
		segment.current_stop = stop
		segment.target_stop = null
		segment.state = state
		segment.next_departure_at = next_departure_at
		segment.next_move_at = next_move_at
		segment.route_path = route_path
		segment.route_path_index = route_path_index
		segment.target_route_index = target_route_index
		segment.travel_history = travel_history
		var/turf/segment_turf = origin
		if(segment.segment_order > 1 && length(travel_history) >= segment.segment_order - 1)
			segment_turf = travel_history[segment.segment_order - 1]
		segment.forceMove(segment_turf || origin)
	visible_message(span_notice("[capitalize(src.name)] arrives at [stop.stop_id]."))
	open_interior_doors()

/obj/structure/cyberpunk_metro_train/proc/rebuild_travel_history(turf/origin)
	travel_history = list()
	if(!origin || !route_path_index || !length(route_path))
		return
	var/history_index = route_path_index
	var/turf/history_turf = origin
	for(var/index in 2 to CYBERPUNK_METRO_EXTERIOR_CARS)
		history_index--
		if(history_index < 1)
			history_index = length(route_path)
		var/turf/previous_turf = get_turf(route_path[history_index])
		// The cyclic route may end with the first stop a second time.
		if(previous_turf == history_turf)
			history_index--
			if(history_index < 1)
				history_index = length(route_path)
			previous_turf = get_turf(route_path[history_index])
		if(!cyberpunk_metro_can_step(previous_turf, history_turf, route_id))
			return
		travel_history += previous_turf
		history_turf = previous_turf

/obj/structure/cyberpunk_metro_train/proc/process_train_movement()
	if(!target_stop || QDELETED(target_stop))
		return
	if(world.time < next_move_at)
		return
	if(!length(route_path) || !target_route_index)
		if(!prepare_route_to(target_stop, cyberpunk_metro_route_path(route_id)))
			next_move_at = world.time + 1 SECONDS
			return
	var/turf/current_turf = get_turf(src)
	var/atom/target_point = route_path[target_route_index]
	var/turf/target_turf = get_turf(target_point)
	if(!current_turf || !target_turf)
		return
	if(current_turf == target_turf)
		if(target_point == target_stop)
			arrive_at(target_stop)
		else
			advance_route_point()
		return
	var/step_dir = get_cardinal_step_dir(current_turf, target_turf)
	if(!step_dir)
		next_move_at = world.time + 1 SECONDS
		return
	var/turf/next_turf = get_step(current_turf, step_dir)
	if(next_turf != target_turf || !cyberpunk_metro_can_step(current_turf, next_turf, route_id))
		next_move_at = world.time + 1 SECONDS
		return
	movement_dir = step_dir
	if(!move_consist_to(next_turf, step_dir))
		next_move_at = world.time + 1 SECONDS
		return
	next_move_at = world.time + move_step_delay
	if(get_turf(src) == target_turf)
		if(target_point == target_stop)
			arrive_at(target_stop)
		else
			advance_route_point()

/obj/structure/cyberpunk_metro_train/proc/get_cardinal_step_dir(turf/current_turf, turf/target_turf)
	var/delta_x = target_turf.x - current_turf.x
	var/delta_y = target_turf.y - current_turf.y
	if(abs(delta_x) >= abs(delta_y) && delta_x)
		return delta_x > 0 ? EAST : WEST
	if(delta_y)
		return delta_y > 0 ? NORTH : SOUTH
	return NONE

/obj/structure/cyberpunk_metro_train/proc/move_consist_to(turf/origin, step_dir)
	var/turf/old_origin = get_turf(src)
	if(!cyberpunk_metro_can_step(old_origin, origin, route_id))
		return FALSE
	var/list/new_history = travel_history.Copy()
	new_history.Insert(1, old_origin)
	if(length(new_history) > CYBERPUNK_METRO_EXTERIOR_CARS + 2)
		new_history.Cut(CYBERPUNK_METRO_EXTERIOR_CARS + 3)
	var/list/segments_to_move = list()
	var/list/segment_dirs = list()
	var/list/segments = cyberpunk_metro_train_segments(route_id, train_id)
	for(var/obj/structure/cyberpunk_metro_train/segment as anything in segments)
		var/turf/segment_turf = origin
		if(segment.segment_order > 1)
			var/history_index = segment.segment_order - 1
			if(length(new_history) >= history_index)
				segment_turf = new_history[history_index]
			else
				segment_turf = get_turf(segment)
		if(!segment_turf)
			continue
		var/turf/current_segment_turf = get_turf(segment)
		if(!cyberpunk_metro_can_step(current_segment_turf, segment_turf, route_id))
			return FALSE
		var/segment_dir = get_cardinal_step_dir(current_segment_turf, segment_turf) || step_dir
		segments_to_move[segment] = segment_turf
		segment_dirs[segment] = segment_dir
	travel_history = new_history
	for(var/obj/structure/cyberpunk_metro_train/segment as anything in segments_to_move)
		var/turf/segment_turf = segments_to_move[segment]
		var/segment_dir = segment_dirs[segment]
		segment.clear_metro_path(segment_turf, segment_dir)
		segment.current_stop = current_stop
		segment.target_stop = target_stop
		segment.state = state
		segment.next_departure_at = next_departure_at
		segment.next_move_at = next_move_at
		segment.movement_dir = segment_dir
		segment.route_path = route_path
		segment.route_path_index = route_path_index
		segment.target_route_index = target_route_index
		segment.travel_history = travel_history
		segment.dir = segment_dir
		segment.set_glide_size(DELAY_TO_GLIDE_SIZE(segment.move_step_delay))
		segment.forceMove(segment_turf)
	return TRUE

/obj/structure/cyberpunk_metro_train/proc/clear_metro_path(turf/target_turf, step_dir)
	if(!target_turf)
		return
	if(iswallturf(target_turf))
		var/turf/closed/wall/hit_wall = target_turf
		visible_message(span_danger("[capitalize(src.name)] smashes through [hit_wall]!"))
		hit_wall.dismantle_wall(devastated = TRUE)
	else if(ismineralturf(target_turf))
		var/turf/closed/mineral/hit_mineral = target_turf
		visible_message(span_danger("[capitalize(src.name)] drills through [hit_mineral]!"))
		hit_mineral.gets_drilled()
	for(var/obj/structure/victim_structure in target_turf)
		if(QDELING(victim_structure) || istype(victim_structure, /obj/structure/cyberpunk_metro_train) || istype(victim_structure, /obj/structure/fluff/tram_rail))
			continue
		if(!victim_structure.density && victim_structure.layer <= LOW_OBJ_LAYER)
			continue
		if(victim_structure.anchored)
			visible_message(span_danger("[capitalize(src.name)] smashes through [victim_structure]!"))
			victim_structure.deconstruct(FALSE)
		else
			visible_message(span_danger("[capitalize(src.name)] rams [victim_structure] out of the way!"))
			victim_structure.take_damage(50, BRUTE, MELEE, FALSE)
			victim_structure.throw_at(get_edge_target_turf(victim_structure, step_dir), 8, 3)
	for(var/obj/machinery/victim_machine in target_turf)
		if(QDELING(victim_machine))
			continue
		if(victim_machine.layer < LOW_OBJ_LAYER)
			continue
		visible_message(span_danger("[capitalize(src.name)] smashes through [victim_machine]!"))
		qdel(victim_machine)
	for(var/mob/living/victim_living in target_turf)
		if(QDELING(victim_living))
			continue
		to_chat(victim_living, span_userdanger("[capitalize(src.name)] collides with you!"))
		visible_message(span_danger("[capitalize(src.name)] collides with [victim_living]!"))
		log_combat(src, victim_living, "collided with")
		victim_living.apply_damage(30, BRUTE, BODY_ZONE_CHEST, wound_bonus = 30)
		victim_living.apply_damage(20, BRUTE, BODY_ZONE_HEAD, wound_bonus = 25)
		victim_living.apply_damage(10, BRUTE, BODY_ZONE_L_LEG, wound_bonus = 15)
		victim_living.apply_damage(10, BRUTE, BODY_ZONE_R_LEG, wound_bonus = 15)
		victim_living.throw_at(get_edge_target_turf(victim_living, step_dir), 8, 3)

/obj/structure/cyberpunk_metro_train/proc/sync_consist_state()
	for(var/obj/structure/cyberpunk_metro_train/segment as anything in GLOB.cyberpunk_metro_trains)
		if(QDELETED(segment) || segment.route_id != route_id || segment.train_id != train_id)
			continue
		segment.current_stop = current_stop
		segment.target_stop = target_stop
		segment.state = state
		segment.next_departure_at = next_departure_at
		segment.arrival_at = arrival_at
		segment.next_move_at = next_move_at
		segment.movement_dir = movement_dir
		segment.route_path = route_path
		segment.route_path_index = route_path_index
		segment.target_route_index = target_route_index
		segment.travel_history = travel_history

/obj/structure/cyberpunk_metro_train/proc/board_passenger(mob/living/passenger, atom/boarding_source)
	if(!is_controller)
		var/obj/structure/cyberpunk_metro_train/controller = cyberpunk_metro_train_for_route(route_id, train_id)
		return controller?.board_passenger(passenger, boarding_source || src)
	if(state != "docked" || !current_stop)
		passenger.balloon_alert(passenger, "train moving")
		return FALSE
	var/atom/source = boarding_source || src
	if(get_dist(passenger, source) > 1)
		return FALSE
	var/obj/effect/landmark/cyberpunk_metro_interior/interior = cyberpunk_metro_interior_landmark(route_id, train_id)
	if(!interior)
		passenger.balloon_alert(passenger, "no interior")
		return FALSE
	passenger.visible_message(span_notice("[passenger] starts boarding [source]."), span_notice("You start boarding [source]..."))
	if(!do_after(passenger, 1 SECONDS, target = source))
		return FALSE
	if(state != "docked" || !current_stop || QDELETED(interior))
		passenger.balloon_alert(passenger, "doors closed")
		return FALSE
	passenger.forceMove(get_turf(interior))
	to_chat(passenger, span_notice("You board the metro train."))
	return TRUE

/obj/structure/cyberpunk_metro_train/proc/exit_passenger(mob/living/passenger)
	if(!is_controller)
		var/obj/structure/cyberpunk_metro_train/controller = cyberpunk_metro_train_for_route(route_id, train_id)
		return controller?.exit_passenger(passenger)
	if(state != "docked" || !current_stop)
		passenger.balloon_alert(passenger, "train moving")
		return FALSE
	var/turf/exit_turf = current_stop.get_exit_turf()
	if(!exit_turf)
		passenger.balloon_alert(passenger, "no exit")
		return FALSE
	passenger.forceMove(exit_turf)
	to_chat(passenger, span_notice("You step out at [current_stop.stop_id]."))
	return TRUE

/obj/structure/cyberpunk_metro_train/proc/open_interior_doors()
	for(var/obj/structure/cyberpunk_metro_door/door as anything in GLOB.cyberpunk_metro_doors)
		if(door.route_id == route_id && door.train_id == train_id)
			door.set_open(TRUE)

/obj/structure/cyberpunk_metro_train/proc/close_interior_doors()
	for(var/obj/structure/cyberpunk_metro_door/door as anything in GLOB.cyberpunk_metro_doors)
		if(door.route_id == route_id && door.train_id == train_id)
			door.set_open(FALSE)

/obj/structure/cyberpunk_metro_train/locomotive
	name = "metro locomotive"
	is_controller = TRUE
	segment_order = 1

/obj/structure/cyberpunk_metro_train/car
	name = "metro car"
	is_controller = FALSE
	segment_order = 2
	segment_x_offset = 1

/obj/structure/cyberpunk_metro_train/car/second
	name = "metro second car"
	segment_order = 3
	segment_x_offset = 2

/obj/structure/cyberpunk_metro_door
	name = "metro door"
	desc = "A metro interior door that opens only while the train is stopped."
	icon = 'icons/obj/doors/airlocks/station/public.dmi'
	icon_state = "closed"
	anchored = TRUE
	density = TRUE
	/// Route id of the train this door belongs to.
	var/route_id = "main"
	/// Specific generated train on a route. Null keeps legacy/manual single-train behavior.
	var/train_id
	var/opened = FALSE

/obj/structure/cyberpunk_metro_door/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_metro_doors += src
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/structure/cyberpunk_metro_door/Destroy(force)
	GLOB.cyberpunk_metro_doors -= src
	return ..()

/obj/structure/cyberpunk_metro_door/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!istype(user))
		return
	try_exit(user)

/obj/structure/cyberpunk_metro_door/proc/on_entered(datum/source, atom/movable/entered)
	SIGNAL_HANDLER
	if(isliving(entered))
		try_exit(entered)

/obj/structure/cyberpunk_metro_door/proc/try_exit(mob/living/user)
	if(!opened)
		user.balloon_alert(user, "doors closed")
		return
	var/obj/structure/cyberpunk_metro_train/train = cyberpunk_metro_train_for_route(route_id, train_id)
	if(!train)
		user.balloon_alert(user, "no train")
		return
	train.exit_passenger(user)

/obj/structure/cyberpunk_metro_door/proc/set_open(new_open)
	opened = new_open
	density = !opened
	icon_state = opened ? "open" : "closed"

/// The arrivals train uses the same moving-platform engine as the tram.
/// Its cabin is a converted copy of cyberpunk_metro_train_32x5.dmm.
/turf/open/floor/tram/cyberpunk_intercity
	name = "intercity railway guideway"

/obj/machinery/cryopod/cyberpunk_ticket_terminal
	name = "Терминал выезда из города"
	desc = "Оформляет бесплатный выезд из Брайт-Сити и завершает участие персонажа в текущем раунде."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/metro_ticket_terminal.dmi'
	icon_state = "terminal"
	base_icon_state = "terminal"
	open_icon_state = "terminal"
	interaction_flags_mouse_drop = NONE
	cyberpunk_public_access = TRUE

/obj/machinery/cryopod/cyberpunk_ticket_terminal/find_control_computer(force)
	return FALSE

/obj/machinery/cryopod/cyberpunk_ticket_terminal/mouse_drop_receive(atom/dropped, mob/user, params)
	return FALSE

/obj/machinery/cryopod/cyberpunk_ticket_terminal/can_be_put_inside(mob/target)
	return FALSE

/obj/machinery/cryopod/cyberpunk_ticket_terminal/proc/can_depart(mob/living/customer)
	if(QDELETED(src) || QDELETED(customer) || !customer.client || customer.mind?.current != customer)
		return FALSE
	if(customer.stat != CONSCIOUS || customer.incapacitated || customer.buckled || customer.has_buckled_mobs())
		return FALSE
	return Adjacent(customer) && is_operational && !occupant && SSticker.IsRoundInProgress()

/obj/machinery/cryopod/cyberpunk_ticket_terminal/attack_hand(mob/user, list/modifiers)
	var/mob/living/customer = user
	if(!istype(customer) || !can_depart(customer))
		return TRUE
	var/answer = tgui_alert(
		customer,
		"Персонаж покинет город до конца раунда. Вы перейдёте в наблюдатели, а вещи останутся у терминала.",
		"Желаете покинуть город?",
		list("Покинуть город", "Остаться"),
	)
	if(answer != "Покинуть город" || !can_depart(customer))
		return TRUE

	set_occupant(customer)
	despawn_occupant()
	return TRUE

/obj/machinery/cryopod/cyberpunk_ticket_terminal/despawn_occupant()
	var/mob/living/passenger = occupant
	if(!istype(passenger) || QDELETED(passenger))
		return
	var/role_title = passenger.mind?.assigned_role?.title
	GLOB.joined_player_list -= passenger.ckey || passenger.mind?.key
	handle_occupant_items()
	handle_objectives()
	erase_crew_manifest_record(passenger)
	SSjob.free_job_position(role_title)

	log_game("[key_name(passenger)] departed Bright City via the departure terminal at [AREACOORD(src)].")
	visible_message(span_notice("[passenger] покидает Брайт-Сити."))
	to_chat(passenger, span_notice("Вы покидаете Брайт-Сити."))
	passenger.ghostize(can_reenter_corpse = FALSE)
	set_occupant(null)
	qdel(passenger)

/obj/effect/landmark/cyberpunk_intercity_platform
	name = "intercity platform anchor (southwest corner)"
	var/platform_id = "city"

/obj/structure/transport/linear/tram/cyberpunk_intercity
	name = "intercity train chassis"
	transport_id = "cyberpunk_intercity"
	transport_controller_type = /datum/transport_controller/linear/cyberpunk_intercity
	/// The 32x5 chassis is baked once after its modules merge, before emissive overlays are added.
	var/chassis_icon_composed = FALSE

/obj/structure/transport/linear/tram/cyberpunk_intercity/update_overlays()
	// The parent merge leaves one subfloor overlay per additional tile. Flatten
	// those static sprites before ..() adds an emissive blocker: 159 + 1 exceeds
	// MAX_ATOM_OVERLAYS. Keep unrelated overlays and the physical platform intact.
	if(!chassis_icon_composed && (width > 1 || height > 1))
		var/icon/chassis_icon = icon(icon, icon_state, dir, 1)
		chassis_icon.Crop(1, 1, bound_width, bound_height)
		var/list/chassis_overlays = list()
		for(var/mutable_appearance/tile_appearance as anything in overlays)
			if(tile_appearance.icon != initial(icon) || tile_appearance.plane != plane || findtext(tile_appearance.icon_state, "subfloor") != 1)
				continue
			var/icon/tile_icon = icon(tile_appearance.icon, tile_appearance.icon_state, tile_appearance.dir || dir, 1)
			chassis_icon.Blend(tile_icon, ICON_OVERLAY, tile_appearance.pixel_x + 1, tile_appearance.pixel_y + 1)
			chassis_overlays += tile_appearance
		cut_overlay(chassis_overlays)
		icon = chassis_icon
		icon_state = ""
		chassis_icon_composed = TRUE
	return ..()

/obj/structure/transport/linear/tram/cyberpunk_intercity/register_collision(points = 1)
	SSblackbox.record_feedback("amount", "cyberpunk_intercity_collision", points)


/datum/transport_controller/linear/cyberpunk_intercity
	var/datum/weakref/arrival_ref
	var/turf/target_turf
	var/moving = FALSE
	// A six-tile final approach must remain visible on the compact map.
	var/move_delay = 0.3 SECONDS
	var/next_move_at = 0
	var/datum/looping_sound/tram/rail_sound
	var/datum/turf_reservation/depot_reservation

/datum/transport_controller/linear/cyberpunk_intercity/Destroy()
	STOP_PROCESSING(SStransport, src)
	QDEL_NULL(rail_sound)
	QDEL_NULL(depot_reservation)
	arrival_ref = null
	target_turf = null
	return ..()

/datum/transport_controller/linear/cyberpunk_intercity/proc/start_trip(turf/destination)
	if(moving || !length(transport_modules) || !z_sorted)
		return FALSE
	var/obj/structure/transport/linear/train = transport_modules[1]
	if(!destination || train.z != destination.z || train.y != destination.y || train.x == destination.x)
		return FALSE
	target_turf = destination
	moving = TRUE
	for(var/obj/structure/transport/linear/tram/module as anything in transport_modules)
		module.verify_transport_contents()
		module.internal_movement_delay = move_delay
		module.glide_size_override = DELAY_TO_GLIDE_SIZE(move_delay)
		module.set_travelling(TRUE)
	next_move_at = world.time + move_delay
	SStransport.can_fire = TRUE
	rail_sound?.start()
	START_PROCESSING(SStransport, src)
	return TRUE

/datum/transport_controller/linear/cyberpunk_intercity/process(seconds_per_tick)
	if(!moving || !length(transport_modules) || !target_turf)
		return PROCESS_KILL
	if(world.time < next_move_at)
		return
	var/obj/structure/transport/linear/train = transport_modules[1]
	if(get_turf(train) == target_turf)
		finish_trip()
		return PROCESS_KILL
	if(train.z != target_turf.z || train.y != target_turf.y)
		finish_trip(FALSE)
		return PROCESS_KILL
	var/direction = train.x < target_turf.x ? EAST : WEST
	// Check the entire entering edge before the tram engine can smash anything.
	var/list/casualties
	for(var/obj/structure/transport/linear/module as anything in transport_modules)
		var/edge_x = direction == EAST ? module.x + ROUND_UP(module.bound_width / ICON_SIZE_X) : module.x - 1
		for(var/turf/occupied as anything in module.locs)
			var/turf/next_turf = get_step(occupied, direction)
			if(!istype(next_turf, /turf/open/floor/tram/cyberpunk_intercity))
				finish_trip(FALSE)
				return PROCESS_KILL
			if(next_turf.x == edge_x)
				for(var/mob/living/victim in next_turf)
					LAZYOR(casualties, victim)
	crush_on_tracks(casualties)
	var/old_x = train.x
	move_transport_horizontally(direction)
	if(train.x != old_x + (direction == EAST ? 1 : -1))
		finish_trip(FALSE)
		return PROCESS_KILL
	next_move_at = world.time + move_delay

/// Only the newly occupied rails are lethal. Validate the move before applying any damage.
/datum/transport_controller/linear/cyberpunk_intercity/proc/crush_on_tracks(list/casualties)
	for(var/mob/living/victim as anything in casualties)
		if(!QDELETED(victim) && istype(victim.loc, /turf/open/floor/tram/cyberpunk_intercity))
			victim.gib(DROP_ITEMS)

/// Transfers one assembled cabin between the off-map departure bay and its final approach.
/// The city approach itself still uses tram movement, one rail tile at a time.
/datum/transport_controller/linear/cyberpunk_intercity/proc/transfer_train(turf/destination)
	if(moving || !z_sorted || length(transport_modules) != 1 || !destination)
		return FALSE
	var/obj/structure/transport/linear/module = transport_modules[1]
	module.verify_transport_contents()
	var/list/atom/movable/riders = module.transport_contents.Copy()
	var/list/target_positions = list()
	var/list/casualties
	var/offset_x = destination.x - module.x
	var/offset_y = destination.y - module.y
	for(var/turf/occupied as anything in module.locs)
		var/turf/target = locate(occupied.x + offset_x, occupied.y + offset_y, destination.z)
		if(!istype(target, /turf/open/floor/tram/cyberpunk_intercity))
			return FALSE
		for(var/atom/movable/obstacle in target)
			if(obstacle == module || (obstacle in riders))
				continue
			if(isliving(obstacle))
				LAZYOR(casualties, obstacle)
			else if(obstacle.density)
				return FALSE
	for(var/atom/movable/rider as anything in riders)
		target_positions[rider] = locate(rider.x + offset_x, rider.y + offset_y, destination.z)
	// Snapshot before moving chairs: they can move their buckled occupants too.
	module.unset_movement_registrations()
	module.forceMove(destination)
	if(get_turf(module) != destination)
		module.set_movement_registrations()
		return FALSE
	crush_on_tracks(casualties)
	for(var/atom/movable/rider as anything in riders)
		if(!QDELETED(rider) && rider.loc != target_positions[rider])
			rider.forceMove(target_positions[rider])
	module.set_movement_registrations()
	module.verify_transport_contents()
	target_turf = null
	return TRUE

/datum/transport_controller/linear/cyberpunk_intercity/proc/finish_trip(success = TRUE)
	moving = FALSE
	rail_sound?.stop()
	for(var/obj/structure/transport/linear/tram/module as anything in transport_modules)
		module.set_travelling(FALSE)
	var/obj/docking_port/mobile/arrivals/cyberpunk_intercity/arrival = arrival_ref?.resolve()
	arrival?.train_stopped(success)

/// Adapter for latejoin and announcements. Physical movement belongs to SStransport.
/obj/docking_port/mobile/arrivals/cyberpunk_intercity
	name = "intercity arrivals train"
	invisibility = INVISIBILITY_MAXIMUM // Must travel with the tram's contents.
	dir = NORTH
	width = 32
	height = 5
	mode = SHUTTLE_CALL
	var/datum/transport_controller/linear/cyberpunk_intercity/train_controller
	var/turf/city_platform
	var/turf/approach_platform
	var/turf/depot_platform
	var/list/train_doors = list()
	var/departure_at = 0
	var/departing = FALSE
	var/old_require_undocked
	var/configured_latejoin = FALSE

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/LateInitialize()
	var/obj/structure/transport/linear/tram/cyberpunk_intercity/chassis = locate() in loc
	train_controller = chassis?.transport_controller_datum
	if(!istype(train_controller))
		stack_trace("Intercity arrival port has no matching tram chassis.")
		return
	train_controller.arrival_ref = WEAKREF(src)
	train_controller.rail_sound = new(src)
	for(var/obj/effect/landmark/cyberpunk_intercity_platform/platform in world)
		if(platform.z != z)
			continue
		if(platform.platform_id == "city")
			city_platform = get_turf(platform)
		else if(platform.platform_id == "approach")
			approach_platform = get_turf(platform)
	if(!city_platform || !approach_platform || city_platform.y != approach_platform.y || get_turf(chassis) != approach_platform)
		stack_trace("Intercity train needs aligned city/approach anchors and must be mapped at the approach.")
		return
	index_arrivals_platform()
	var/list/seats = list()
	for(var/obj/structure/transport/linear/module as anything in train_controller.transport_modules)
		for(var/atom/movable/rider as anything in module.transport_contents)
			if(istype(rider, /obj/structure/chair))
				seats |= rider
			else if(istype(rider, /obj/machinery/door/airlock/shuttle/cyberpunk_intercity))
				train_doors |= rider
			else if(istype(rider, /obj/machinery/requests_console))
				console = rider
	if(!length(seats) || !length(train_doors))
		stack_trace("Intercity train has no passenger seats or platform doors.")
		return
	SSjob.latejoin_trackers = seats
	old_require_undocked = CONFIG_GET(flag/arrivals_shuttle_require_undocked)
	CONFIG_SET(flag/arrivals_shuttle_require_undocked, TRUE)
	configured_latejoin = TRUE
	if(!registered)
		register()
	// Let the tram's LateInitialize merge all 160 chassis tiles first.
	addtimer(CALLBACK(src, PROC_REF(setup_remote_depot)), 1 TICKS)

/// The metro and the city exits share the hub area. Index only the two platform rows
/// and the intercity guideway once, while the anchors are still at the station.
/obj/docking_port/mobile/arrivals/cyberpunk_intercity/proc/index_arrivals_platform()
	var/datum/controller/subsystem/cyberpunk_city_ai/city = SScyberpunk_city_ai
	var/turf/sw = locate(min(city_platform.x, approach_platform.x), max(1, city_platform.y - 2), z)
	var/turf/ne = locate(min(world.maxx, max(city_platform.x, approach_platform.x) + width), min(world.maxy, city_platform.y + height - 1), z)
	for(var/turf/tile as anything in block(sw, ne))
		if(istype(tile, /turf/open/floor/tram/cyberpunk_intercity))
			city.arrival_zones[tile] = 2
		else if(istype(tile, /turf/open/floor/noslip/tram))
			city.arrival_zones[tile] = 1
			var/turf/exit = get_step(tile, SOUTH)
			if(isopenturf(exit) && !istype(exit, /turf/open/floor/noslip/tram) && !isgroundlessturf(exit))
				city.arrival_exits |= exit

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/proc/setup_remote_depot()
	if(QDELETED(train_controller) || depot_platform)
		return
	if(!train_controller.z_sorted)
		addtimer(CALLBACK(src, PROC_REF(setup_remote_depot)), 1 TICKS)
		return
	var/datum/map_template/template = new("_maps/templates/cyberpunk_intercity_depot_34x7.dmm", "Intercity departure bay")
	var/datum/turf_reservation/reservation = SSmapping.request_turf_block_reservation(template.width, template.height, 1)
	if(!reservation || !length(reservation.bottom_left_turfs))
		QDEL_NULL(reservation)
		qdel(template)
		stack_trace("Could not reserve the intercity departure bay.")
		return
	var/turf/load_turf = reservation.bottom_left_turfs[1]
	if(!template.load(load_turf))
		qdel(reservation)
		qdel(template)
		stack_trace("Could not load the intercity departure bay.")
		return
	var/turf/remote_platform = locate(load_turf.x + 1, load_turf.y + 1, load_turf.z)
	qdel(template)
	if(!train_controller.transfer_train(remote_platform))
		qdel(reservation)
		stack_trace("Could not transfer the intercity train to its departure bay.")
		return
	train_controller.depot_reservation = reservation
	depot_platform = remote_platform
	mode = SHUTTLE_CALL

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/Destroy(force)
	if(!force)
		return ..()
	if(configured_latejoin)
		CONFIG_SET(flag/arrivals_shuttle_require_undocked, old_require_undocked)
	if(!QDELETED(train_controller))
		train_controller.arrival_ref = null
	train_controller = null
	train_doors = null
	city_platform = null
	approach_platform = null
	depot_platform = null
	return ..()

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/proc/at_platform(turf/platform)
	if(!platform || QDELETED(train_controller) || train_controller.moving || !length(train_controller.transport_modules))
		return FALSE
	return get_turf(train_controller.transport_modules[1]) == platform

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/PersonCheck()
	if(QDELETED(train_controller))
		return FALSE
	for(var/obj/structure/transport/linear/module as anything in train_controller.transport_modules)
		for(var/turf/cabin_turf as anything in module.locs)
			for(var/mob/player in cabin_turf)
				if(player.client && player.stat != DEAD)
					return TRUE
	return FALSE

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/check()
	if(QDELETED(train_controller) || train_controller.moving || damaged || !depot_platform)
		return
	if(at_platform(approach_platform))
		if(mode == SHUTTLE_IGNITING)
			train_stopped(TRUE)
		else
			begin_train_trip(city_platform)
		return
	if(at_platform(depot_platform))
		mode = SHUTTLE_CALL
		if(PersonCheck())
			if(!departure_at)
				departure_at = world.time + 5 SECONDS
			if(world.time >= departure_at)
				begin_train_trip(city_platform)
	else if(at_platform(city_platform) && world.time >= departure_at)
		if(force_depart || !PersonCheck())
			begin_train_trip(depot_platform)

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/proc/begin_train_trip(turf/destination)
	// Doors can take time to close or be obstructed; never move until every door is shut.
	departing = TRUE
	var/doors_ready = TRUE
	for(var/obj/machinery/door/airlock/shuttle/cyberpunk_intercity/door as anything in train_doors)
		if(QDELETED(door))
			damaged = TRUE
			return FALSE
		if(door.operating || !door.density)
			doors_ready = FALSE
			if(!door.operating)
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, close))
	if(!doors_ready)
		return FALSE
	mode = destination == city_platform ? SHUTTLE_CALL : SHUTTLE_IGNITING
	var/turf/rail_destination = approach_platform
	if(destination == city_platform)
		if(at_platform(depot_platform) && !train_controller.transfer_train(approach_platform))
			return FALSE
		rail_destination = city_platform
	if(!train_controller.start_trip(rail_destination))
		return FALSE
	departure_at = 0
	console?.say("Двери закрываются. Поезд отправляется.")
	return TRUE

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/proc/train_stopped(success)
	if(!success)
		damaged = TRUE
		console?.say("Поезд остановлен: проверьте непрерывность путей.")
		return
	if(mode == SHUTTLE_IGNITING && at_platform(approach_platform))
		if(!train_controller.transfer_train(depot_platform))
			return
	force_depart = FALSE
	departing = FALSE
	departure_at = 0
	if(at_platform(city_platform))
		mode = SHUTTLE_IDLE
		departure_at = world.time + 15 SECONDS
		console?.say("Брайт Сити. Конечная. Выход на городской перрон.")
		for(var/obj/machinery/door/airlock/shuttle/cyberpunk_intercity/door as anything in train_doors)
			INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, open))
		for(var/datum/callback/announcement as anything in queued_announces)
			announcement.Invoke()
		LAZYCLEARLIST(queued_announces)
	else
		mode = SHUTTLE_CALL

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/Launch(pickingup)
	if(pickingup)
		force_depart = TRUE
	if(at_platform(city_platform))
		departure_at = min(departure_at, world.time)

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/RequireUndocked(mob/user)
	if(at_platform(depot_platform))
		return
	Launch(TRUE)
	to_chat(user, span_notice("Ожидаем междугородний поезд на станции отправления..."))
	while(!QDELETED(src) && !at_platform(depot_platform))
		stoplag()

/obj/docking_port/mobile/arrivals/cyberpunk_intercity/check_effects()
	return // No hyperspace ripples on a physical railway.

/obj/machinery/door/airlock/shuttle/cyberpunk_intercity
	name = "intercity platform door"
	autoclose = FALSE

/obj/machinery/door/airlock/shuttle/cyberpunk_intercity/open(forced = DEFAULT_DOOR_CHECKS)
	var/obj/docking_port/mobile/arrivals/cyberpunk_intercity/train = SSshuttle.arrivals
	if(!istype(train) || train.departing || !train.at_platform(train.city_platform) || train.mode != SHUTTLE_IDLE)
		return FALSE
	return ..()

#undef CYBERPUNK_METRO_TRAIN_TEMPLATE
#undef CYBERPUNK_METRO_EXTERIOR_CARS
#undef CYBERPUNK_METRO_MOVE_STEP_DELAY

GLOBAL_LIST_EMPTY(cyberpunk_dungeon_instances)
GLOBAL_LIST_EMPTY(cyberpunk_dungeon_generation_queue)
GLOBAL_VAR_INIT(cyberpunk_dungeon_generation_running, FALSE)
GLOBAL_VAR_INIT(cyberpunk_dungeon_sequence, 0)

#define CYBERPUNK_DUNGEON_CHUNK_SIZE 16
#define CYBERPUNK_DUNGEON_DEFAULT_WIDTH 5
#define CYBERPUNK_DUNGEON_DEFAULT_HEIGHT 5

#define CYBERPUNK_DUNGEON_EXIT_NORTH (1<<0)
#define CYBERPUNK_DUNGEON_EXIT_EAST (1<<1)
#define CYBERPUNK_DUNGEON_EXIT_SOUTH (1<<2)
#define CYBERPUNK_DUNGEON_EXIT_WEST (1<<3)
#define CYBERPUNK_DUNGEON_EXIT_ALL (CYBERPUNK_DUNGEON_EXIT_NORTH|CYBERPUNK_DUNGEON_EXIT_EAST|CYBERPUNK_DUNGEON_EXIT_SOUTH|CYBERPUNK_DUNGEON_EXIT_WEST)

/turf/closed/wall/rust/cyberpunk_dungeon
	// An adjacent chunk can be smoothed before this wall is initialized.
	smoothing_groups = null

/turf/closed/wall/rust/cyberpunk_dungeon/Initialize(mapload)
	var/turf/closed/wall/rust/wall_type = /turf/closed/wall/rust
	smoothing_groups = initial(wall_type.smoothing_groups)
	. = ..()
	QUEUE_SMOOTH_NEIGHBORS(src)

/datum/cyberpunk_dungeon_chunk
	/// Stable id used by logs and future config files.
	var/id = "chunk"
	/// Human-readable label.
	var/name = "dungeon chunk"
	/// Visual/mechanical set. Current first pass ships with cave.
	var/theme = "cave"
	/// DMM template path. Chunk templates are expected to be 16x16 for now.
	var/template_path
	/// Bitfield of open edges this chunk can satisfy.
	var/exit_flags = CYBERPUNK_DUNGEON_EXIT_ALL
	/// Weighted selection inside matching candidates.
	var/weight = 1
	/// Roles this template can serve: normal/start/loot/boss/exit.
	var/list/roles = list("normal")
	/// Depth gates are intentionally loose; depth is path distance from entry.
	var/min_depth = 0
	var/max_depth = INFINITY

/datum/cyberpunk_dungeon_chunk/proc/can_place(required_theme, required_exits, role, depth)
	if(required_theme && theme != required_theme)
		return FALSE
	if(!template_path || !fexists(template_path))
		return FALSE
	if((exit_flags & required_exits) != required_exits)
		return FALSE
	if(role && !(role in roles))
		return FALSE
	if(depth < min_depth || depth > max_depth)
		return FALSE
	return TRUE

/datum/cyberpunk_dungeon_chunk/cave/chamber
	id = "cave_chamber"
	name = "cave chamber"
	template_path = "_maps/templates/cyberpunk_dungeons/cave_chamber_16.dmm"
	weight = 6

/datum/cyberpunk_dungeon_chunk/cave/start
	id = "cave_start"
	name = "cave entry chamber"
	template_path = "_maps/templates/cyberpunk_dungeons/cave_start_16.dmm"
	roles = list("start")

/datum/cyberpunk_dungeon_chunk/cave/loot
	id = "cave_loot"
	name = "cave resource pocket"
	template_path = "_maps/templates/cyberpunk_dungeons/cave_loot_16.dmm"
	roles = list("loot")
	weight = 2

/datum/cyberpunk_dungeon_chunk/cave/boss
	id = "cave_boss"
	name = "cave boss chamber"
	template_path = "_maps/templates/cyberpunk_dungeons/cave_boss_16.dmm"
	roles = list("boss")
	min_depth = 3

/datum/cyberpunk_dungeon_chunk/cave/exit
	id = "cave_exit"
	name = "cave exit chamber"
	template_path = "_maps/templates/cyberpunk_dungeons/cave_exit_16.dmm"
	roles = list("exit")
	min_depth = 2

/proc/cyberpunk_dungeon_chunks()
	var/static/list/chunks
	if(chunks)
		return chunks
	chunks = list()
	for(var/chunk_type in subtypesof(/datum/cyberpunk_dungeon_chunk))
		chunks += new chunk_type
	return chunks

/proc/cyberpunk_dungeon_exit_flag(direction)
	switch(direction)
		if(NORTH)
			return CYBERPUNK_DUNGEON_EXIT_NORTH
		if(EAST)
			return CYBERPUNK_DUNGEON_EXIT_EAST
		if(SOUTH)
			return CYBERPUNK_DUNGEON_EXIT_SOUTH
		if(WEST)
			return CYBERPUNK_DUNGEON_EXIT_WEST
	return 0

/proc/cyberpunk_dungeon_opposite_exit_flag(direction)
	switch(direction)
		if(NORTH)
			return CYBERPUNK_DUNGEON_EXIT_SOUTH
		if(EAST)
			return CYBERPUNK_DUNGEON_EXIT_WEST
		if(SOUTH)
			return CYBERPUNK_DUNGEON_EXIT_NORTH
		if(WEST)
			return CYBERPUNK_DUNGEON_EXIT_EAST
	return 0

/proc/cyberpunk_dungeon_dir_between(from_x, from_y, to_x, to_y)
	if(to_x > from_x)
		return EAST
	if(to_x < from_x)
		return WEST
	if(to_y > from_y)
		return NORTH
	if(to_y < from_y)
		return SOUTH
	return NONE

/proc/cyberpunk_dungeon_cell_key(x_pos, y_pos)
	return "[x_pos],[y_pos]"

/proc/cyberpunk_dungeon_pick_chunk(theme, required_exits, role, depth)
	var/list/themed_candidates = list()
	var/list/candidates = list()
	var/list/normal_candidates = list()
	for(var/datum/cyberpunk_dungeon_chunk/chunk as anything in cyberpunk_dungeon_chunks())
		if(chunk.can_place(null, required_exits, role, depth))
			candidates[chunk] = chunk.weight
			if(chunk.theme == theme)
				themed_candidates[chunk] = chunk.weight
		else if((role == "boss" || role == "loot") && chunk.can_place(null, required_exits, "normal", depth))
			normal_candidates[chunk] = chunk.weight
	if(length(themed_candidates))
		return pick_weight(themed_candidates)
	if(length(candidates))
		return pick_weight(candidates)
	if(length(normal_candidates))
		return pick_weight(normal_candidates)
	return null

/proc/cyberpunk_dungeon_theme_name(theme)
	switch(theme)
		if("metro")
			return "abandoned metro"
		if("corporate")
			return "corporate blacksite"
		if("wasteland")
			return "wasteland bunker"
	return "underground cave"

/proc/cyberpunk_dungeon_threat_name(theme, boss = FALSE)
	switch(theme)
		if("metro")
			return boss ? "metro alpha predator" : "metro tunnel threat"
		if("corporate")
			return boss ? "blacksite security chief" : "blacksite security remnant"
		if("wasteland")
			return boss ? "wasteland apex mutant" : "wasteland scavenger beast"
	return boss ? "dungeon boss" : "dungeon threat"

/proc/cyberpunk_dungeon_style_registry()
	var/static/list/styles
	if(styles)
		return styles
	styles = list(
		"cave" = list(
			"id" = "cave",
			"name" = "Underground Cave",
			"description" = "Natural underground routes and resource pockets.",
			"entrance_type" = /obj/structure/cyberpunk_dungeon_entrance,
			"theme" = "cave",
			"difficulty" = 1,
			"chunk_templates" = list(
				"_maps/templates/cyberpunk_dungeons/cave_start_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_chamber_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_loot_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_boss_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_exit_16.dmm",
			),
			"room_templates" = list(),
			"threat_types" = list(
				/mob/living/basic/mining/watcher,
				/mob/living/basic/mining/goliath,
				/mob/living/basic/mining/legion,
			),
			"loot_types" = list(
				/obj/item/stack/ore/iron,
				/obj/item/stack/ore/silver,
				/obj/item/stack/ore/titanium,
				/obj/item/stack/ore/gold,
			),
		),
		"metro" = list(
			"id" = "metro",
			"name" = "Abandoned Metro",
			"description" = "Old tunnels, cable salvage, broken city infrastructure.",
			"entrance_type" = /obj/structure/cyberpunk_dungeon_entrance/metro,
			"theme" = "metro",
			"difficulty" = 2,
			"chunk_templates" = list(
				"_maps/templates/cyberpunk_dungeons/cave_start_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_chamber_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_loot_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_boss_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_exit_16.dmm",
			),
			"room_templates" = list(),
			"threat_types" = list(
				/mob/living/basic/mining/watcher,
				/mob/living/basic/mining/legion,
				/mob/living/basic/mining/goliath,
			),
			"loot_types" = list(
				/obj/item/stack/sheet/iron,
				/obj/item/stack/cable_coil,
				/obj/item/stack/sheet/glass,
				/obj/item/stack/ore/silver,
			),
		),
		"corporate" = list(
			"id" = "corporate",
			"name" = "Corporate Blacksite",
			"description" = "Sealed installations, plasteel, glass, high-value ore.",
			"entrance_type" = /obj/structure/cyberpunk_dungeon_entrance/corporate,
			"theme" = "corporate",
			"difficulty" = 3,
			"chunk_templates" = list(
				"_maps/templates/cyberpunk_dungeons/cave_start_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_chamber_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_loot_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_boss_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_exit_16.dmm",
			),
			"room_templates" = list(),
			"threat_types" = list(
				/mob/living/basic/mining/watcher,
				/mob/living/basic/mining/goliath,
			),
			"loot_types" = list(
				/obj/item/stack/sheet/plasteel,
				/obj/item/stack/sheet/glass,
				/obj/item/stack/ore/gold,
				/obj/item/stack/ore/titanium,
			),
		),
		"wasteland" = list(
			"id" = "wasteland",
			"name" = "Wasteland Bunker",
			"description" = "Edge-city bunkers, heavy beasts, mixed salvage.",
			"entrance_type" = /obj/structure/cyberpunk_dungeon_entrance/wasteland,
			"theme" = "wasteland",
			"difficulty" = 2,
			"chunk_templates" = list(
				"_maps/templates/cyberpunk_dungeons/cave_start_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_chamber_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_loot_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_boss_16.dmm",
				"_maps/templates/cyberpunk_dungeons/cave_exit_16.dmm",
			),
			"room_templates" = list(),
			"threat_types" = list(
				/mob/living/basic/mining/goliath,
				/mob/living/basic/mining/legion,
				/mob/living/basic/mining/watcher,
			),
			"loot_types" = list(
				/obj/item/stack/ore/iron,
				/obj/item/stack/sheet/iron,
				/obj/item/stack/ore/titanium,
				/obj/item/stack/ore/gold,
			),
		),
	)
	return styles

/proc/cyberpunk_dungeon_style_record(style_id)
	var/list/styles = cyberpunk_dungeon_style_registry()
	return styles[style_id]

/proc/cyberpunk_dungeon_style_path_rows(list/paths)
	var/list/rows = list()
	for(var/path in paths)
		rows += "[path]"
	return rows

/datum/turf_reservation/cyberpunk_dungeon
	incremental_turf_initialization = TRUE

/// A single worker staggers map writes across all entrances, including contracts posted together.
/proc/cyberpunk_generate_queued_dungeons()
	while(length(GLOB.cyberpunk_dungeon_generation_queue))
		var/datum/cyberpunk_dungeon_instance/dungeon = GLOB.cyberpunk_dungeon_generation_queue[1]
		GLOB.cyberpunk_dungeon_generation_queue.Cut(1, 2)
		CHECK_TICK
		if(!QDELETED(dungeon))
			dungeon.run_generation()
		sleep(world.tick_lag)
	GLOB.cyberpunk_dungeon_generation_running = FALSE

/datum/cyberpunk_dungeon_instance
	var/instance_id
	var/theme = "cave"
	var/difficulty = 1
	var/width_chunks = CYBERPUNK_DUNGEON_DEFAULT_WIDTH
	var/height_chunks = CYBERPUNK_DUNGEON_DEFAULT_HEIGHT
	var/chunk_size = CYBERPUNK_DUNGEON_CHUNK_SIZE
	var/generated = FALSE
	var/generating = FALSE
	var/datum/weakref/entry_ref
	var/datum/weakref/contract_ref
	var/turf/return_turf
	var/z_value
	var/turf/start_turf
	var/turf/reward_turf
	var/list/generated_atoms = list()
	var/list/dungeon_landmarks = list()
	var/datum/turf_reservation/reservation
	var/closing = FALSE
	var/completed = FALSE

/datum/cyberpunk_dungeon_instance/New(obj/structure/cyberpunk_dungeon_entrance/entry, new_theme, new_difficulty, new_width_chunks, new_height_chunks)
	. = ..()
	instance_id = "dungeon_[++GLOB.cyberpunk_dungeon_sequence]"
	if(entry)
		entry_ref = WEAKREF(entry)
		return_turf = get_turf(entry)
	if(new_theme)
		theme = new_theme
	if(new_difficulty)
		difficulty = max(1, new_difficulty)
	if(new_width_chunks)
		width_chunks = max(3, new_width_chunks)
	if(new_height_chunks)
		height_chunks = max(3, new_height_chunks)
	GLOB.cyberpunk_dungeon_instances += src

/datum/cyberpunk_dungeon_instance/Destroy(force)
	GLOB.cyberpunk_dungeon_instances -= src
	GLOB.cyberpunk_dungeon_generation_queue -= src
	var/obj/structure/cyberpunk_dungeon_entrance/entry = entry_ref?.resolve()
	if(entry?.instance == src)
		entry.instance = null
	for(var/obj/effect/landmark/cyberpunk_dungeon/landmark as anything in dungeon_landmarks)
		if(!QDELETED(landmark))
			qdel(landmark)
	QDEL_NULL(reservation)
	entry_ref = null
	contract_ref = null
	return_turf = null
	start_turf = null
	reward_turf = null
	generated_atoms = null
	dungeon_landmarks = null
	return ..()

/datum/cyberpunk_dungeon_instance/proc/contains_turf(turf/location)
	return reservation && location && SSmapping.used_turfs[location] == reservation

/datum/cyberpunk_dungeon_instance/proc/begin_collapse(reason = "entrance destroyed")
	if(closing)
		return
	closing = TRUE
	var/obj/structure/cyberpunk_dungeon_entrance/entry = entry_ref?.resolve()
	if(entry)
		entry.closed = TRUE
		SSpoints_of_interest?.remove_point_of_interest(entry)
	if(!completed)
		var/datum/cyberpunk_contract/dungeon/contract = contract_ref?.resolve()
		contract?.fail("dungeon entrance closed")
	if(!generated)
		// The worker owns partial map loads and will release the reservation on return.
		if(!generating)
			qdel(src)
		return
	for(var/mob/living/person as anything in GLOB.mob_living_list)
		if(contains_turf(get_turf(person)))
			to_chat(person, span_warning("Подземелье рушится. Вернитесь к порталу у входа в течение двух минут."))
	SScyberpunk_round?.record_cyberpunk_round_event("dungeon_closed", "poi", "city", SScyberpunk_round.cyberpunk_round_chaos, "[instance_id]: [reason]", "completed")
	addtimer(CALLBACK(src, PROC_REF(finish_collapse)), 2 MINUTES)

/datum/cyberpunk_dungeon_instance/proc/finish_collapse()
	if(reservation)
		for(var/mob/living/person as anything in GLOB.mob_living_list)
			var/datum/ai_controller/controller = person.ai_controller
			var/turf/person_turf = get_turf(person)
			if(isnull(person.loc))
				person_turf = controller?.blackboard[BB_CP_PHANTOM_APPROX_TURF]
			if(contains_turf(person_turf))
				if(!return_turf)
					return
				controller?.cyberpunk_materialize_phantom("dungeon closing")
				if(person.buckled)
					person.buckled.unbuckle_mob(person, force = TRUE)
				person.forceMove(return_turf)
	var/datum/cyberpunk_contract/dungeon/contract = contract_ref?.resolve()
	contract?.close_entrance()
	qdel(src)

/datum/cyberpunk_dungeon_instance/proc/queue_generation()
	if(generated || generating || closing)
		return
	generating = TRUE
	GLOB.cyberpunk_dungeon_generation_queue += src
	if(!GLOB.cyberpunk_dungeon_generation_running)
		GLOB.cyberpunk_dungeon_generation_running = TRUE
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_generate_queued_dungeons)), 1 TICKS)

/datum/cyberpunk_dungeon_instance/proc/run_generation()
	var/succeeded = !closing && generate()
	if(QDELETED(src))
		return
	generating = FALSE
	if(closing)
		qdel(src)
		return

	var/obj/structure/cyberpunk_dungeon_entrance/entry = entry_ref?.resolve()
	if(!succeeded)
		entry?.on_dungeon_failed()
		var/datum/cyberpunk_contract/dungeon/contract = contract_ref?.resolve()
		qdel(src)
		contract?.fail("dungeon generation failed")
		return
	generated = TRUE
	entry?.on_dungeon_ready()

/datum/cyberpunk_dungeon_instance/proc/enter(mob/living/user)
	if(!istype(user) || closing)
		return FALSE
	if(!generated)
		queue_generation()
		user.balloon_alert(user, "вход готовится")
		return FALSE
	if(!start_turf)
		user.balloon_alert(user, "no entry")
		return FALSE
	user.forceMove(start_turf)
	to_chat(user, span_notice("You descend into [cyberpunk_dungeon_theme_name(theme)]."))
	to_chat(user, span_notice("Здесь находится портал выхода. Нажмите на него пустой рукой, чтобы вернуться."))
	return TRUE

/datum/cyberpunk_dungeon_instance/proc/leave(mob/living/user)
	if(!istype(user))
		return FALSE
	if(!return_turf)
		var/obj/structure/cyberpunk_dungeon_entrance/entry = entry_ref?.resolve()
		return_turf = get_turf(entry)
	if(!return_turf)
		user.balloon_alert(user, "no return")
		return FALSE
	user.forceMove(return_turf)
	to_chat(user, span_notice("Вы вернулись к месту входа в подземелье."))
	return TRUE

/datum/cyberpunk_dungeon_instance/proc/generate()
	var/total_width = width_chunks * chunk_size
	var/total_height = height_chunks * chunk_size
	// The reservation system supplies its own one-tile cordon around the dungeon.
	var/max_reservation_width = world.maxx - 2 * SHUTTLE_TRANSIT_BORDER - 1
	var/max_reservation_height = world.maxy - 2 * SHUTTLE_TRANSIT_BORDER - 1
	if(total_width > max_reservation_width || total_height > max_reservation_height)
		stack_trace("Cyberpunk dungeon [instance_id] is too large for its reservation: [total_width]x[total_height].")
		return FALSE

	var/list/plan = build_plan()
	if(!length(plan))
		stack_trace("Cyberpunk dungeon [instance_id] generated an empty plan.")
		return FALSE

	var/datum/turf_reservation/new_reservation = SSmapping.request_turf_block_reservation(total_width, total_height, reservation_type = /datum/turf_reservation/cyberpunk_dungeon)
	if(QDELETED(src))
		qdel(new_reservation)
		return FALSE
	reservation = new_reservation
	if(!reservation)
		stack_trace("Cyberpunk dungeon [instance_id] could not reserve [total_width]x[total_height] turfs.")
		return FALSE
	var/turf/origin = reservation.bottom_left_turfs[1]
	z_value = origin.z

	var/origin_x = origin.x
	var/origin_y = origin.y
	for(var/key as anything in plan)
		sleep(world.tick_lag)
		CHECK_TICK
		if(closing || QDELETED(src) || QDELETED(reservation))
			return FALSE
		var/list/cell = plan[key]
		var/datum/cyberpunk_dungeon_chunk/chunk = cyberpunk_dungeon_pick_chunk(theme, cell["exits"], cell["role"], cell["depth"])
		if(!chunk)
			stack_trace("Cyberpunk dungeon [instance_id] has no chunk for role [cell["role"]] exits [cell["exits"]].")
			return FALSE
		if(!load_chunk(chunk, origin_x + ((cell["x"] - 1) * chunk_size), origin_y + ((cell["y"] - 1) * chunk_size)))
			return FALSE

	if(!spawn_content())
		return FALSE
	if(!start_turf || !reward_turf)
		stack_trace("Cyberpunk dungeon [instance_id] generated without a start or reward landmark.")
		return FALSE
	var/obj/structure/cyberpunk_dungeon_exit/exit = new(start_turf)
	exit.instance = src
	generated_atoms += exit
	var/obj/structure/closet/crate/cyberpunk_dungeon_reward/reward = new(reward_turf)
	reward.instance_ref = WEAKREF(src)
	generated_atoms += reward
	log_game("Cyberpunk dungeon [instance_id] generated [length(plan)] [theme] chunks on z[z_value].")
	SScyberpunk_round?.record_cyberpunk_round_event("dungeon_generated", "poi", "city", SScyberpunk_round.cyberpunk_round_chaos, "Generated [theme] dungeon [instance_id] with [length(plan)] chunks.", "executed")
	return TRUE

/datum/cyberpunk_dungeon_instance/proc/build_plan()
	var/list/cells = list()
	var/start_y = round((height_chunks + 1) / 2)
	var/current_x = 1
	var/current_y = start_y
	var/list/main_path = list()

	var/list/start_cell = ensure_cell(cells, current_x, current_y)
	start_cell["role"] = "start"
	main_path += list(start_cell)

	while(current_x < width_chunks)
		// East is always available and weighted 3:1 against each vertical branch.
		var/list/choices = list(EAST, EAST, EAST)
		if(current_y < height_chunks && !cells[cyberpunk_dungeon_cell_key(current_x, current_y + 1)])
			choices += NORTH
		if(current_y > 1 && !cells[cyberpunk_dungeon_cell_key(current_x, current_y - 1)])
			choices += SOUTH
		var/chosen_dir = pick(choices)
		var/next_x = current_x
		var/next_y = current_y
		switch(chosen_dir)
			if(EAST)
				next_x++
			if(NORTH)
				next_y++
			if(SOUTH)
				next_y--
		connect_cells(cells, current_x, current_y, next_x, next_y)
		current_x = next_x
		current_y = next_y
		var/list/current_cell = ensure_cell(cells, current_x, current_y)
		main_path += list(current_cell)

	var/list/end_cell = ensure_cell(cells, current_x, current_y)
	end_cell["role"] = "exit"
	if(length(main_path) >= 3)
		var/list/boss_cell = main_path[max(2, length(main_path) - 1)]
		if(boss_cell["role"] == "normal")
			boss_cell["role"] = "boss"

	for(var/list/path_cell as anything in main_path)
		if(prob(25))
			try_add_branch(cells, path_cell)

	for(var/key as anything in cells)
		var/list/cell = cells[key]
		cell["depth"] = abs(cell["x"] - 1) + abs(cell["y"] - start_y)

	return cells

/datum/cyberpunk_dungeon_instance/proc/ensure_cell(list/cells, x_pos, y_pos)
	var/key = cyberpunk_dungeon_cell_key(x_pos, y_pos)
	var/list/cell = cells[key]
	if(!cell)
		cell = list(
			"x" = x_pos,
			"y" = y_pos,
			"exits" = 0,
			"role" = "normal",
			"depth" = 0,
		)
		cells[key] = cell
	return cell

/datum/cyberpunk_dungeon_instance/proc/connect_cells(list/cells, from_x, from_y, to_x, to_y)
	var/direction = cyberpunk_dungeon_dir_between(from_x, from_y, to_x, to_y)
	if(!direction)
		return FALSE
	var/list/from_cell = ensure_cell(cells, from_x, from_y)
	var/list/to_cell = ensure_cell(cells, to_x, to_y)
	from_cell["exits"] |= cyberpunk_dungeon_exit_flag(direction)
	to_cell["exits"] |= cyberpunk_dungeon_opposite_exit_flag(direction)
	return TRUE

/datum/cyberpunk_dungeon_instance/proc/try_add_branch(list/cells, list/path_cell)
	var/list/options = list(NORTH, SOUTH, EAST, WEST)
	while(length(options))
		var/chosen_dir = pick(options)
		options -= chosen_dir
		var/branch_x = path_cell["x"]
		var/branch_y = path_cell["y"]
		switch(chosen_dir)
			if(NORTH)
				branch_y++
			if(SOUTH)
				branch_y--
			if(EAST)
				branch_x++
			if(WEST)
				branch_x--
		if(branch_x < 1 || branch_x > width_chunks || branch_y < 1 || branch_y > height_chunks)
			continue
		var/key = cyberpunk_dungeon_cell_key(branch_x, branch_y)
		if(cells[key])
			continue
		connect_cells(cells, path_cell["x"], path_cell["y"], branch_x, branch_y)
		var/list/branch_cell = cells[key]
		branch_cell["role"] = prob(45) ? "loot" : "normal"
		return TRUE
	return FALSE

/datum/cyberpunk_dungeon_instance/proc/load_chunk(datum/cyberpunk_dungeon_chunk/chunk, x_pos, y_pos)
	var/turf/load_turf = locate(x_pos, y_pos, z_value)
	if(!load_turf)
		stack_trace("Cyberpunk dungeon [instance_id] failed to locate chunk turf [x_pos],[y_pos],[z_value].")
		return FALSE
	var/datum/map_template/template = new(chunk.template_path, "Cyberpunk Dungeon [chunk.id]")
	if(template.width != chunk_size || template.height != chunk_size)
		stack_trace("Cyberpunk dungeon chunk [chunk.id] must be [chunk_size]x[chunk_size], got [template.width]x[template.height].")
		qdel(template)
		return FALSE
	template.returns_created_atoms = TRUE
	if(!template.load(load_turf))
		stack_trace("Cyberpunk dungeon [instance_id] failed to load chunk [chunk.id] at [x_pos],[y_pos],[z_value].")
		qdel(template)
		return FALSE
	generated_atoms += template.created_atoms
	// Landmarks initialize in New() and are absent from the template's created_atoms list.
	for(var/turf/chunk_turf as anything in template.get_affected_turfs(load_turf))
		for(var/obj/effect/landmark/cyberpunk_dungeon/landmark in chunk_turf)
			landmark.instance_id = instance_id
			dungeon_landmarks += landmark
	template.created_atoms.Cut()
	qdel(template)
	return TRUE

/datum/cyberpunk_dungeon_instance/proc/spawn_content()
	for(var/marker_index in 1 to length(dungeon_landmarks))
		CHECK_TICK
		if(closing || QDELETED(src) || QDELETED(reservation))
			return FALSE
		var/obj/effect/landmark/cyberpunk_dungeon/landmark = dungeon_landmarks[marker_index]
		// Release the instance's reference before the landmark enters the GC queue.
		dungeon_landmarks[marker_index] = null
		if(QDELETED(landmark))
			continue
		var/turf/landmark_turf = get_turf(landmark)
		if(!landmark_turf)
			qdel(landmark)
			continue
		if(istype(landmark, /obj/effect/landmark/cyberpunk_dungeon/start))
			start_turf = landmark_turf
		else if(istype(landmark, /obj/effect/landmark/cyberpunk_dungeon/exit))
			reward_turf = landmark_turf
		else if(istype(landmark, /obj/effect/landmark/cyberpunk_dungeon/enemy))
			spawn_enemy(landmark_turf)
		else if(istype(landmark, /obj/effect/landmark/cyberpunk_dungeon/boss))
			spawn_boss(landmark_turf)
		else if(istype(landmark, /obj/effect/landmark/cyberpunk_dungeon/loot))
			spawn_loot(landmark_turf)
		qdel(landmark)
	dungeon_landmarks.Cut()
	return TRUE

/datum/cyberpunk_dungeon_instance/proc/spawn_enemy(turf/spawn_turf)
	var/list/enemies = list(
		/mob/living/basic/mining/watcher = 4,
		/mob/living/basic/mining/goliath = 2,
		/mob/living/basic/mining/legion = 1,
	)
	if(theme == "metro")
		enemies = list(
			/mob/living/basic/mining/watcher = 3,
			/mob/living/basic/mining/legion = 3,
			/mob/living/basic/mining/goliath = 1,
		)
	else if(theme == "corporate")
		enemies = list(
			/mob/living/basic/mining/watcher = 5,
			/mob/living/basic/mining/goliath = 1,
		)
	else if(theme == "wasteland")
		enemies = list(
			/mob/living/basic/mining/goliath = 4,
			/mob/living/basic/mining/legion = 2,
			/mob/living/basic/mining/watcher = 1,
		)
	var/enemy_type = pick_weight(enemies)
	var/mob/living/enemy = new enemy_type(spawn_turf)
	enemy.name = cyberpunk_dungeon_threat_name(theme)
	generated_atoms += enemy
	return enemy

/datum/cyberpunk_dungeon_instance/proc/spawn_boss(turf/spawn_turf)
	var/boss_type = difficulty >= 3 ? /mob/living/basic/mining/goliath/ancient : /mob/living/basic/mining/goliath
	var/mob/living/boss = new boss_type(spawn_turf)
	boss.name = cyberpunk_dungeon_threat_name(theme, TRUE)
	generated_atoms += boss
	return boss

/datum/cyberpunk_dungeon_instance/proc/spawn_loot(turf/spawn_turf)
	var/list/loot = list(
		/obj/item/stack/ore/iron = 5,
		/obj/item/stack/ore/silver = 2,
		/obj/item/stack/ore/titanium = 2,
		/obj/item/stack/ore/gold = 1,
	)
	if(theme == "metro")
		loot = list(
			/obj/item/stack/sheet/iron = 4,
			/obj/item/stack/cable_coil = 3,
			/obj/item/stack/sheet/glass = 2,
			/obj/item/stack/ore/silver = 1,
		)
	else if(theme == "corporate")
		loot = list(
			/obj/item/stack/sheet/plasteel = 3,
			/obj/item/stack/sheet/glass = 2,
			/obj/item/stack/ore/gold = 2,
			/obj/item/stack/ore/titanium = 2,
		)
	else if(theme == "wasteland")
		loot = list(
			/obj/item/stack/ore/iron = 4,
			/obj/item/stack/sheet/iron = 3,
			/obj/item/stack/ore/titanium = 2,
			/obj/item/stack/ore/gold = 1,
		)
	var/loot_type = pick_weight(loot)
	var/obj/item/spawned_loot = new loot_type(spawn_turf)
	spawned_loot.name = "[theme] salvage"
	generated_atoms += spawned_loot
	return spawned_loot

/obj/structure/cyberpunk_dungeon_entrance
	name = "unstable underground entrance"
	desc = "A route into generated underground space."
	icon = 'icons/obj/anomaly.dmi'
	icon_state = "portal"
	layer = HIGH_OBJ_LAYER
	anchored = TRUE
	density = FALSE
	var/theme = "cave"
	var/difficulty = 1
	var/width_chunks = CYBERPUNK_DUNGEON_DEFAULT_WIDTH
	var/height_chunks = CYBERPUNK_DUNGEON_DEFAULT_HEIGHT
	var/datum/cyberpunk_dungeon_instance/instance
	var/closed = FALSE

/obj/structure/cyberpunk_dungeon_entrance/metro
	name = "abandoned metro entrance"
	desc = "A route into old tunnels below the city."
	theme = "metro"
	difficulty = 2

/obj/structure/cyberpunk_dungeon_entrance/corporate
	name = "sealed blacksite entrance"
	desc = "A corporate service route into a sealed underground installation."
	theme = "corporate"
	difficulty = 3

/obj/structure/cyberpunk_dungeon_entrance/wasteland
	name = "wasteland bunker entrance"
	desc = "A half-buried route into the badlands infrastructure under the city edge."
	theme = "wasteland"
	difficulty = 2

/obj/structure/cyberpunk_dungeon_entrance/Initialize(mapload)
	. = ..()
	desc = "[desc] Ghosts may track it as a city point of interest."
	SSpoints_of_interest?.make_point_of_interest(src)

/obj/structure/cyberpunk_dungeon_entrance/examine(mob/user)
	. = ..()
	if(closed)
		. += span_warning("Проход закрыт.")
	else if(instance?.generated)
		. += span_notice("Проход открыт. Нажмите пустой рукой и подождите пять секунд.")
	else if(instance?.generating)
		. += span_notice("Подземелье готовится. Когда проход откроется, можно будет войти.")

/obj/structure/cyberpunk_dungeon_entrance/proc/on_dungeon_ready()
	visible_message(span_notice("Подземный проход открыт."))

/obj/structure/cyberpunk_dungeon_entrance/proc/on_dungeon_failed()
	visible_message(span_warning("Проход не удалось открыть."))

/obj/structure/cyberpunk_dungeon_entrance/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!istype(user))
		return
	enter_dungeon(user)

/obj/structure/cyberpunk_dungeon_entrance/proc/enter_dungeon(mob/living/user)
	if(closed || !Adjacent(user))
		return FALSE
	var/datum/cyberpunk_dungeon_instance/dungeon = get_or_create_dungeon_instance()
	if(!dungeon.generated)
		return dungeon.enter(user)
	var/datum/cyberpunk_dungeon_entry_attempt/attempt = new(user)
	var/finished = do_after(user, 5 SECONDS, target = src, timed_action_flags = IGNORE_SLOWDOWNS | DO_AFTER_DEFER_STAMINA_COST | DO_AFTER_CHECK_NEXT_MOVE, extra_checks = CALLBACK(attempt, TYPE_PROC_REF(/datum/cyberpunk_dungeon_entry_attempt, can_continue)), interaction_key = "cyberpunk_dungeon_entry")
	qdel(attempt)
	if(!finished || QDELETED(src) || closed || !Adjacent(user) || instance != dungeon || QDELETED(dungeon))
		return FALSE
	return dungeon.enter(user)

/datum/cyberpunk_dungeon_entry_attempt
	var/interrupted = FALSE
	var/started = FALSE

/datum/cyberpunk_dungeon_entry_attempt/New(mob/living/user)
	. = ..()
	RegisterSignals(user, list(COMSIG_MOB_CLICKON, COMSIG_MOB_THROW, COMSIG_LIVING_EARLY_UNARMED_ATTACK, COMSIG_ATOM_WAS_ATTACKED), PROC_REF(interrupt))
	RegisterSignal(user, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_damage))
	RegisterSignal(user, COMSIG_DO_AFTER_BEGAN, PROC_REF(on_action_start))

/datum/cyberpunk_dungeon_entry_attempt/proc/interrupt()
	SIGNAL_HANDLER
	interrupted = TRUE

/datum/cyberpunk_dungeon_entry_attempt/proc/on_damage(mob/living/user, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		interrupted = TRUE

/datum/cyberpunk_dungeon_entry_attempt/proc/on_action_start()
	SIGNAL_HANDLER
	if(started)
		interrupted = TRUE
	started = TRUE

/datum/cyberpunk_dungeon_entry_attempt/proc/can_continue()
	return !interrupted

/obj/structure/cyberpunk_dungeon_entrance/proc/get_or_create_dungeon_instance()
	if(QDELETED(instance))
		instance = new /datum/cyberpunk_dungeon_instance(src, theme, difficulty, width_chunks, height_chunks)
	return instance

/obj/structure/cyberpunk_dungeon_entrance/Destroy(force)
	SSpoints_of_interest?.remove_point_of_interest(src)
	instance?.begin_collapse()
	instance = null
	return ..()

/obj/structure/cyberpunk_dungeon_entrance/metro/systems_test
	name = "Тест систем · вход в данж"
	desc = "Тестовый вход в автоматически сгенерированное подземелье. Внутри есть путь назад и тайник с добычей."

/obj/structure/cyberpunk_dungeon_entrance/metro/systems_test/Initialize(mapload)
	. = ..()
	if(mapload)
		addtimer(CALLBACK(src, PROC_REF(generate_test_dungeon)), 1 SECONDS)

/obj/structure/cyberpunk_dungeon_entrance/metro/systems_test/proc/generate_test_dungeon()
	if(closed)
		return
	var/datum/cyberpunk_dungeon_instance/dungeon = get_or_create_dungeon_instance()
	dungeon.queue_generation()

/obj/structure/cyberpunk_dungeon_entrance/metro/systems_test/on_dungeon_ready()
	. = ..()
	log_game("CP13 dungeon test: [instance.instance_id] ready at [AREACOORD(src)].")

/obj/structure/closet/crate/cyberpunk_dungeon_reward
	name = "sealed salvage cache"
	desc = "The final cache of this underground route. Opening it completes the expedition."
	var/datum/weakref/instance_ref
	var/rewards_generated = FALSE

/obj/structure/closet/crate/cyberpunk_dungeon_reward/before_open(mob/living/user, force)
	if(!..())
		return FALSE
	var/datum/cyberpunk_dungeon_instance/instance = instance_ref?.resolve()
	var/datum/cyberpunk_contract/dungeon/contract = instance?.contract_ref?.resolve()
	if(contract && !instance.completed && !contract.can_act_as_contractor(user))
		if(user)
			balloon_alert(user, "требуется исполнитель контракта")
		return FALSE
	if(!rewards_generated && instance)
		rewards_generated = TRUE
		for(var/index in 1 to (2 + instance.difficulty))
			var/obj/item/reward = instance.spawn_loot(get_turf(src))
			reward.forceMove(src)
	return TRUE

/obj/structure/closet/crate/cyberpunk_dungeon_reward/after_open(mob/living/user, force)
	. = ..()
	var/datum/cyberpunk_dungeon_instance/instance = instance_ref?.resolve()
	if(instance && !instance.completed)
		var/datum/cyberpunk_contract/dungeon/contract = instance.contract_ref?.resolve()
		if(contract?.can_act_as_contractor(user) && contract.complete("final dungeon cache opened"))
			contract.delivered_amount = 1
			for(var/datum/cyberpunk_contract_condition/condition as anything in contract.completion_conditions)
				condition.delivered_amount = 1
		instance.completed = TRUE
		instance.begin_collapse("final cache opened")

/obj/structure/cyberpunk_dungeon_exit
	name = "портал выхода из подземелья"
	desc = "Нажмите пустой рукой, чтобы вернуться к месту входа в подземелье."
	icon = 'icons/obj/anomaly.dmi'
	icon_state = "portal"
	layer = HIGH_OBJ_LAYER
	anchored = TRUE
	density = FALSE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	light_system = COMPLEX_LIGHT
	light_range = 2
	light_power = 1
	light_on = TRUE
	light_color = LIGHT_COLOR_CYAN
	var/datum/cyberpunk_dungeon_instance/instance

/obj/structure/cyberpunk_dungeon_exit/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!istype(user) || !Adjacent(user) || QDELETED(instance))
		return
	instance.leave(user)

/obj/structure/cyberpunk_dungeon_exit/Destroy(force)
	instance = null
	return ..()

/obj/effect/landmark/cyberpunk_dungeon
	name = "cyberpunk dungeon marker"
	icon_state = "x2"
	var/instance_id

/obj/effect/landmark/cyberpunk_dungeon/start
	name = "cyberpunk dungeon start"
	icon_state = "x"

/// The existing end-room marker in dungeon templates locates the final reward.
/obj/effect/landmark/cyberpunk_dungeon/exit
	name = "cyberpunk dungeon reward site"
	icon_state = "portal_exit"

/obj/effect/landmark/cyberpunk_dungeon/enemy
	name = "cyberpunk dungeon enemy"
	icon_state = "xeno_spawn"

/obj/effect/landmark/cyberpunk_dungeon/loot
	name = "cyberpunk dungeon loot"
	icon_state = "generic_event"

/obj/effect/landmark/cyberpunk_dungeon/boss
	name = "cyberpunk dungeon boss"
	icon_state = "xeno_spawn"

#undef CYBERPUNK_DUNGEON_CHUNK_SIZE
#undef CYBERPUNK_DUNGEON_DEFAULT_WIDTH
#undef CYBERPUNK_DUNGEON_DEFAULT_HEIGHT
#undef CYBERPUNK_DUNGEON_EXIT_NORTH
#undef CYBERPUNK_DUNGEON_EXIT_EAST
#undef CYBERPUNK_DUNGEON_EXIT_SOUTH
#undef CYBERPUNK_DUNGEON_EXIT_WEST
#undef CYBERPUNK_DUNGEON_EXIT_ALL

#define CYBERPUNK_OVERMAP_SIZE 100
#define CYBERPUNK_OVERMAP_RADIUS 4

GLOBAL_LIST_EMPTY(cyberpunk_overmap_sectors)
GLOBAL_LIST_EMPTY(cyberpunk_overmap_sectors_by_reservation)
GLOBAL_LIST_EMPTY(cyberpunk_overmap_city_bounds)
GLOBAL_LIST_EMPTY(cyberpunk_city_map_bounds)
GLOBAL_VAR(cyberpunk_overmap_city_boundary_gate)
GLOBAL_VAR(cyberpunk_overmap_city_arrival)
GLOBAL_VAR(cyberpunk_overmap_starlight_mine)
GLOBAL_VAR(cyberpunk_overmap_city_edge_landing)
GLOBAL_VAR(cyberpunk_overmap_city_routes)
GLOBAL_VAR(cyberpunk_overmap_generating)
GLOBAL_LIST_EMPTY(cyberpunk_overmap_journeys)

/area/cyberpunk/overmap
	name = "Загородный сектор"
	requires_power = FALSE
	default_gravity = STANDARD_GRAVITY
	static_lighting = FALSE
	base_lighting_alpha = 255

/turf/open/water/beach/cyberpunk_overmap/Enter(atom/movable/mover)
	if(istype(mover, /obj/vehicle/sealed/car))
		return FALSE
	return ..()

/turf/open/water/deep_beach/cyberpunk_overmap/Enter(atom/movable/mover)
	if(istype(mover, /obj/vehicle/sealed/car))
		return FALSE
	return ..()

/proc/cyberpunk_overmap_sector_at(turf/position)
	if(!position)
		return null
	var/area/local_area = get_area(position)
	if(istype(local_area, /area/cyberpunk/city/corporate/starlight/staff_mine/foothills))
		return GLOB.cyberpunk_overmap_starlight_mine
	if(!istype(local_area, /area/cyberpunk/overmap))
		return null
	var/datum/turf_reservation/reservation = SSmapping.used_turfs[position]
	return reservation ? GLOB.cyberpunk_overmap_sectors_by_reservation[reservation] : null

/proc/cyberpunk_overmap_request_sector(x_position, y_position)
	var/key = "[x_position],[y_position]"
	var/datum/cyberpunk_overmap_sector/destination = GLOB.cyberpunk_overmap_sectors[key]
	if(QDELETED(destination))
		destination = new(x_position, y_position)
		GLOB.cyberpunk_overmap_sectors[key] = destination
		addtimer(CALLBACK(destination, TYPE_PROC_REF(/datum/cyberpunk_overmap_sector, prepare)), 1 TICKS)
	return destination

/proc/cyberpunk_overmap_location(turf/position)
	var/datum/cyberpunk_overmap_sector/sector = cyberpunk_overmap_sector_at(position)
	if(sector)
		var/list/bounds = sector.map_bounds
		return list(
			"x" = position.x - bounds[MAP_MINX] + 1,
			"y" = position.y - bounds[MAP_MINY] + 1,
			"sizeX" = bounds[MAP_MAXX] - bounds[MAP_MINX] + 1,
			"sizeY" = bounds[MAP_MAXY] - bounds[MAP_MINY] + 1,
			"label" = "Сектор ([sector.sector_x], [sector.sector_y])",
		)
	var/area/zone = get_area(position)
	return list("x" = position.x, "y" = position.y, "sizeX" = world.maxx, "sizeY" = world.maxy, "label" = "[zone?.name] · Z[position.z]")

/datum/cyberpunk_overmap_sector
	var/sector_x
	var/sector_y
	var/name
	var/datum/turf_reservation/reservation
	var/ready = FALSE
	var/list/pois = list()
	var/list/landing_turfs = list()
	var/list/land_routes
	var/list/map_bounds
	var/datum/cyberpunk_overmap_boundary/boundary_gate

/datum/cyberpunk_overmap_sector/New(sector_x, sector_y)
	src.sector_x = sector_x
	src.sector_y = sector_y

/datum/cyberpunk_overmap_sector/Destroy()
	var/key = "[sector_x],[sector_y]"
	if(GLOB.cyberpunk_overmap_sectors[key] == src)
		GLOB.cyberpunk_overmap_sectors -= key
	if(reservation)
		GLOB.cyberpunk_overmap_sectors_by_reservation -= reservation
	QDEL_NULL(boundary_gate)
	QDEL_NULL(reservation)
	map_bounds = null
	pois = null
	landing_turfs = null
	land_routes = null
	return ..()

/datum/cyberpunk_overmap_sector/proc/prepare()
	// Players travelling to the same sector share this preparation.
	UNTIL(!GLOB.cyberpunk_overmap_generating || QDELETED(src))
	if(QDELETED(src))
		return
	GLOB.cyberpunk_overmap_generating = TRUE
	var/generated = generate()
	GLOB.cyberpunk_overmap_generating = FALSE
	if(!generated)
		qdel(src)

/datum/cyberpunk_overmap_sector/proc/generate()
	var/elevation = cyberpunk_overmap_elevation(sector_x, sector_y)
	if(elevation <= 0)
		return FALSE
	reservation = SSmapping.request_turf_block_reservation(CYBERPUNK_OVERMAP_SIZE, CYBERPUNK_OVERMAP_SIZE)
	if(!reservation)
		return FALSE
	var/area/exterior = GLOB.areas_by_type[/area/cyberpunk/overmap] || new /area/cyberpunk/overmap
	var/profile = cyberpunk_overmap_terrain(elevation)
	name = cyberpunk_overmap_sector_name(sector_x, sector_y, elevation, cyberpunk_overmap_medium(sector_x, sector_y, elevation))
	var/open_roads = NONE
	for(var/direction in GLOB.cardinals)
		if(cyberpunk_overmap_land_edge(sector_x, sector_y, direction))
			open_roads |= direction

	var/turf/origin = reservation.bottom_left_turfs[1]
	var/turf/far_corner = reservation.top_right_turfs[1]
	map_bounds = list(origin.x, origin.y, origin.z, far_corner.x, far_corner.y, far_corner.z)
	GLOB.cyberpunk_overmap_sectors_by_reservation[reservation] = src
	for(var/turf/plot as anything in block(origin, far_corner))
		var/local_x = plot.x - origin.x + 1
		var/local_y = plot.y - origin.y + 1
		var/height = cyberpunk_overmap_elevation(sector_x + (local_x - 50.5) / CYBERPUNK_OVERMAP_SIZE, sector_y + (local_y - 50.5) / CYBERPUNK_OVERMAP_SIZE)
		var/vertical_road = abs(local_x - 50) <= 2 && (abs(local_y - 50) <= 2 || (open_roads & (local_y > 50 ? NORTH : SOUTH)))
		var/horizontal_road = abs(local_y - 50) <= 2 && (abs(local_x - 50) <= 2 || (open_roads & (local_x > 50 ? EAST : WEST)))
		var/turf_type = /turf/open/misc/dirt/jungle/wasteland
		if(height <= -30)
			turf_type = /turf/open/water/deep_beach/cyberpunk_overmap
		else if(height <= 0)
			turf_type = /turf/open/water/beach/cyberpunk_overmap
		else if(vertical_road || horizontal_road)
			turf_type = /turf/open/floor/asphalt
		else if(profile == 2 && local_x > 12 && local_x < 35 && local_y > 65 && local_y < 86)
			turf_type = /turf/open/floor/iron
		else if(height < 100)
			turf_type = /turf/open/misc/dirt
		else if(height < 500)
			turf_type = /turf/open/misc/grass/jungle
		else if(height < 840)
			turf_type = /turf/open/misc/dirt/dark/jungle
		var/area/old_area = get_area(plot)
		if(old_area != exterior)
			plot.change_area(old_area, exterior)
		plot.ChangeTurf(turf_type, turf_type)
		CHECK_TICK

	for(var/direction in GLOB.cardinals)
		if(!(open_roads & direction))
			continue
		switch(direction)
			if(NORTH)
				landing_turfs["[direction]"] = local_turf(50, 99)
			if(SOUTH)
				landing_turfs["[direction]"] = local_turf(50, 2)
			if(WEST)
				landing_turfs["[direction]"] = local_turf(2, 50)
			if(EAST)
				landing_turfs["[direction]"] = local_turf(99, 50)

	var/turf/poi_site = find_land_poi()
	if(!poi_site)
		ready = TRUE
		return TRUE

	var/obj/structure/cyberpunk_overmap_poi/point = new(poi_site)
	switch(profile)
		if(1)
			point.name = "Рудная россыпь"
			new /obj/item/stack/ore/iron(get_step(point, EAST), rand(4, 12))
			new /obj/item/stack/ore/silver(get_step(point, WEST), rand(2, 5))
		if(2)
			point.name = "Заброшенный промышленный бункер"
			new /obj/structure/cyberpunk_dungeon_entrance/wasteland(get_step(point, EAST))
		if(3)
			point.name = "Старая ремонтная стоянка"
			new /obj/item/stack/cable_coil(get_step(point, NORTH), rand(4, 15))
			new /obj/item/stack/sheet/iron(get_step(point, SOUTH), rand(3, 8))
	pois += point
	ready = TRUE
	return TRUE

/datum/cyberpunk_overmap_sector/proc/find_land_poi()
	for(var/attempt in 1 to 35)
		var/turf/site = local_turf(rand(7, 93), rand(7, 93))
		if(istype(site, /turf/open/floor/asphalt))
			continue
		var/dry_patch = TRUE
		for(var/turf/open/water/water in range(2, site))
			dry_patch = FALSE
			break
		if(dry_patch)
			return site
	return null

/datum/cyberpunk_overmap_sector/proc/local_turf(x_position, y_position)
	var/turf/origin = reservation.bottom_left_turfs[1]
	return locate(origin.x + x_position - 1, origin.y + y_position - 1, origin.z)

/obj/structure/cyberpunk_overmap_poi
	name = "точка интереса"
	desc = "Поставьте здесь радиомаяк, чтобы отметить точку на общей карте."
	icon = 'icons/obj/machines/computer.dmi'
	icon_state = "computer"
	anchored = TRUE
	density = FALSE
	var/obj/structure/cyberpunk_overmap_transmitter/beacon

/obj/structure/cyberpunk_overmap_transmitter
	name = "развёрнутый полевой радиомаяк"
	desc = "Передаёт отметку ближайшей точки интереса на овермапу."
	icon = 'icons/obj/machines/telecomms.dmi'
	icon_state = "relay"
	anchored = TRUE
	density = FALSE

/obj/item/cyberpunk_overmap_beacon
	name = "полевой радиомаяк"
	desc = "Включите его рядом с точкой интереса, чтобы отметить её на овермапе."
	icon = 'icons/obj/machines/telecomms.dmi'
	icon_state = "relay"
	w_class = WEIGHT_CLASS_SMALL

/obj/item/cyberpunk_overmap_beacon/attack_self(mob/user)
	var/datum/cyberpunk_overmap_sector/sector = cyberpunk_overmap_sector_at(get_turf(user))
	for(var/obj/structure/cyberpunk_overmap_poi/point as anything in sector?.pois)
		if(QDELETED(point) || !QDELETED(point.beacon) || get_dist(point, user) > 2)
			continue
		point.beacon = new(get_turf(point))
		to_chat(user, span_notice("Маяк передаёт отметку «[point.name]»."))
		qdel(src)
		return TRUE
	to_chat(user, span_warning("Рядом нет точки интереса без маяка."))
	return TRUE

/obj/effect/landmark/cyberpunk_overmap_city_arrival
	name = "овермапа · прибытие в город"

/obj/effect/landmark/cyberpunk_overmap_city_arrival/Initialize(mapload)
	..()
	GLOB.cyberpunk_overmap_city_arrival = get_turf(src)
	return INITIALIZE_HINT_QDEL

/obj/effect/landmark/cyberpunk_overmap_mine_arrival
	name = "прибытие в предгорья шахты Старлайт"
	var/datum/cyberpunk_overmap_sector/registered_sector

/obj/effect/landmark/cyberpunk_overmap_mine_arrival/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/effect/landmark/cyberpunk_overmap_mine_arrival/LateInitialize()
	var/list/bounds = GLOB.cyberpunk_city_map_bounds["[z]"]
	if(!bounds || GLOB.cyberpunk_overmap_starlight_mine)
		return
	var/turf/arrival = get_turf(src)
	var/datum/cyberpunk_overmap_sector/sector = new(CYBERPUNK_OVERMAP_RADIUS, CYBERPUNK_OVERMAP_RADIUS)
	sector.name = "Шахта Старлайт"
	// Use the outer map boundary so a journey is never offered at the cave mouth.
	sector.map_bounds = bounds.Copy()
	for(var/direction in GLOB.cardinals)
		sector.landing_turfs["[direction]"] = arrival
	sector.ready = TRUE
	GLOB.cyberpunk_overmap_sectors["[sector.sector_x],[sector.sector_y]"] = sector
	GLOB.cyberpunk_overmap_starlight_mine = sector
	registered_sector = sector

/obj/effect/landmark/cyberpunk_overmap_mine_arrival/Destroy()
	if(GLOB.cyberpunk_overmap_starlight_mine == registered_sector)
		GLOB.cyberpunk_overmap_starlight_mine = null
	QDEL_NULL(registered_sector)
	return ..()

/datum/cyberpunk_overmap_boundary
	var/datum/cyberpunk_overmap_sector/sector

/datum/cyberpunk_overmap_boundary/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_overmap_boundary/ui_status(mob/user, datum/ui_state/state)
	return can_access(user) ? ..() : UI_CLOSE

/datum/cyberpunk_overmap_boundary/ui_interact(mob/user, datum/tgui/ui)
	if(!can_access(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkOvermap", "Овермапа")
		ui.open()

/proc/cyberpunk_overmap_register_city_bounds(list/maps)
	for(var/datum/parsed_map/map as anything in maps)
		var/list/bounds = map.bounds
		if(!bounds || bounds[MAP_MINZ] > bounds[MAP_MAXZ])
			continue
		for(var/z_level in bounds[MAP_MINZ] to bounds[MAP_MAXZ])
			GLOB.cyberpunk_city_map_bounds["[z_level]"] = bounds
			// The mine has its own sector on the foothills and must not use the city boundary.
			if(!endswith(map.original_path, "/StarlightMine.dmm"))
				GLOB.cyberpunk_overmap_city_bounds["[z_level]"] = cyberpunk_overmap_playable_bounds(bounds, z_level)

/proc/cyberpunk_overmap_playable_bounds(list/map_bounds, z_level)
	var/turf/bottom_left = locate(map_bounds[MAP_MINX], map_bounds[MAP_MINY], z_level)
	var/turf/top_right = locate(map_bounds[MAP_MAXX], map_bounds[MAP_MAXY], z_level)
	var/list/ground_bounds = list(INFINITY, INFINITY, z_level, 0, 0, z_level)
	// Many floors have padding or open air outside their built footprint.
	for(var/turf/tile as anything in block(bottom_left, top_right))
		if(istype(tile, /turf/open/floor) || istype(tile, /turf/open/misc))
			ground_bounds[MAP_MINX] = min(ground_bounds[MAP_MINX], tile.x)
			ground_bounds[MAP_MINY] = min(ground_bounds[MAP_MINY], tile.y)
			ground_bounds[MAP_MAXX] = max(ground_bounds[MAP_MAXX], tile.x)
			ground_bounds[MAP_MAXY] = max(ground_bounds[MAP_MAXY], tile.y)
		CHECK_TICK
	return ground_bounds[MAP_MAXX] ? ground_bounds : map_bounds

/proc/cyberpunk_overmap_get_map_bounds(turf/position)
	if(!position || !length(GLOB.cyberpunk_overmap_city_bounds))
		return null
	var/datum/cyberpunk_overmap_sector/sector = cyberpunk_overmap_sector_at(position)
	var/list/bounds = sector ? sector.map_bounds : GLOB.cyberpunk_overmap_city_bounds["[position.z]"]
	if(!bounds || position.x < bounds[MAP_MINX] || position.x > bounds[MAP_MAXX] || position.y < bounds[MAP_MINY] || position.y > bounds[MAP_MAXY])
		return null
	return bounds

/proc/cyberpunk_overmap_at_map_edge(turf/position, direction, margin = 0)
	if(!direction || (direction & (UP|DOWN)))
		return FALSE
	var/list/bounds = cyberpunk_overmap_get_map_bounds(position)
	if(!bounds)
		return FALSE
	return ((direction & WEST) && position.x <= bounds[MAP_MINX] + margin) 		|| ((direction & EAST) && position.x >= bounds[MAP_MAXX] - margin) 		|| ((direction & SOUTH) && position.y <= bounds[MAP_MINY] + margin) 		|| ((direction & NORTH) && position.y >= bounds[MAP_MAXY] - margin)

/proc/cyberpunk_overmap_edge_is_clear(atom/movable/mover, turf/position, direction, check_next_turf = TRUE)
	if(position.density)
		return FALSE
	for(var/atom/movable/obstacle as anything in position)
		if(obstacle != mover && obstacle.density && !obstacle.CanPass(mover, direction))
			return FALSE
	if(check_next_turf)
		var/turf/destination = get_step(position, direction)
		if(destination?.is_blocked_turf(source_atom = mover))
			return FALSE
	return TRUE

/proc/cyberpunk_overmap_try_map_edge(mob/living/user, direction, margin = 0, check_next_turf = TRUE)
	if(!user?.client || user.incapacitated)
		return FALSE
	var/turf/position = get_turf(user)
	if(!cyberpunk_overmap_at_map_edge(position, direction, margin))
		return FALSE
	var/atom/movable/mover = istype(user.loc, /obj/vehicle/sealed/car) ? user.loc : user
	if(!cyberpunk_overmap_edge_is_clear(mover, position, direction, check_next_turf))
		return FALSE
	var/datum/cyberpunk_overmap_sector/sector = cyberpunk_overmap_sector_at(position)
	var/datum/cyberpunk_overmap_boundary/gate
	if(sector)
		if(QDELETED(sector.boundary_gate))
			sector.boundary_gate = new
			sector.boundary_gate.sector = sector
		gate = sector.boundary_gate
	else
		gate = GLOB.cyberpunk_overmap_city_boundary_gate
		if(QDELETED(gate))
			gate = new
			GLOB.cyberpunk_overmap_city_boundary_gate = gate
	if(!SStgui.get_open_ui(user, gate))
		gate.ui_interact(user)
	return TRUE

/datum/cyberpunk_overmap_boundary/proc/can_access(mob/living/user)
	if(!istype(user) || user.incapacitated)
		return FALSE
	var/turf/position = get_turf(user)
	if(!position || cyberpunk_overmap_sector_at(position) != sector)
		return FALSE
	// At the time of contact, the front bumper can be on the next turf.
	var/margin = istype(user.loc, /obj/vehicle/sealed/car/cyberpunk) ? 1 : 0
	return cyberpunk_overmap_at_map_edge(position, NORTH|SOUTH|EAST|WEST, margin)

/proc/cyberpunk_overmap_elevation(x, y)
	var/static/phase = rand(0, 359)
	var/bay_offset = (y - 1.65) / 0.71
	var/shore = -1.15 + 0.92 * sin(y * 35 + 9) + 0.42 * sin(y * 100 - 24) + 1.63 / (1 + bay_offset * bay_offset) + 0.16 * sin(y * 174 + phase)
	var/mainland = x - shore + 0.16 * sin(x * 87 + y * 61 + phase) + 0.07 * sin(x * 149 - y * 123)
	var/island_x = x + 2.95
	var/island_y = (y + 1.85) * 1.34
	var/island = 0.81 - sqrt(island_x * island_x + island_y * island_y) + 0.07 * sin(x * 134 - y * 92 + phase)
	var/coast_distance = max(mainland, island)
	if(coast_distance <= 0)
		return -clamp(round(-coast_distance * (82 + 13 * cos(y * 22 + 10))), 1, 650)

	var/hills = 680 + 320 * sin(x * 22 + y * 15 + phase) + 210 * cos(y * 40 - x * 18 - phase) + 130 * sin(x * 67 + y * 49 + phase) + 95 * cos(y * 109 - x * 59)
	return max(1, round(clamp(coast_distance / 2.35, 0, 1) * max(180, hills) + min(215, 48 * coast_distance)))

/proc/cyberpunk_overmap_land_edge(x, y, direction)
	var/delta_x = (direction == EAST) - (direction == WEST)
	var/delta_y = (direction == NORTH) - (direction == SOUTH)
	for(var/sample in 0 to 16)
		if(cyberpunk_overmap_elevation(x + delta_x * sample / 16, y + delta_y * sample / 16) <= 16)
			return FALSE
	return TRUE

/proc/cyberpunk_overmap_medium(x, y, elevation)
	if(elevation <= 0)
		return "sea"
	for(var/y_offset in list(-0.5, 0, 0.5))
		for(var/x_offset in list(-0.5, 0, 0.5))
			if(cyberpunk_overmap_elevation(x + x_offset, y + y_offset) <= 0)
				return "coast"
	return "land"

/proc/cyberpunk_overmap_build_land_routes(current_x, current_y)
	var/list/start = list("x" = current_x, "y" = current_y, "steps" = 0)
	var/list/queue = list(start)
	var/list/routes = list("[current_x],[current_y]" = start)
	for(var/index = 1, index <= length(queue), index++)
		var/list/node = queue[index]
		var/x = node["x"]
		var/y = node["y"]
		for(var/direction in GLOB.cardinals)
			var/other_x = x + (direction == EAST) - (direction == WEST)
			var/other_y = y + (direction == NORTH) - (direction == SOUTH)
			var/key = "[other_x],[other_y]"
			if(routes[key] || abs(other_x - current_x) > CYBERPUNK_OVERMAP_RADIUS || abs(other_y - current_y) > CYBERPUNK_OVERMAP_RADIUS)
				continue
			if(!cyberpunk_overmap_land_edge(x, y, direction))
				continue
			var/list/neighbor = list(
				"x" = other_x,
				"y" = other_y,
				"steps" = node["steps"] + 1,
				"parentX" = x,
				"parentY" = y,
				"approach" = turn(direction, 180),
			)
			routes[key] = neighbor
			queue += list(neighbor)
	return routes

/proc/cyberpunk_overmap_terrain(elevation)
	if(elevation >= 1120)
		return 1
	if(elevation >= 640)
		return 2
	return 3

/proc/cyberpunk_overmap_sector_name(x, y, elevation, medium)
	if(!x && !y)
		return "Брайт Сити"
	switch(medium)
		if("sea")
			return "Открытое море"
		if("coast")
			return "Побережье"
	switch(cyberpunk_overmap_terrain(elevation))
		if(1)
			return "Каменистая пустошь"
		if(2)
			return "Промышленное плато"
		if(3)
			return "Заросшая низина"

/proc/cyberpunk_overmap_relief(current_x, current_y)
	var/resolution = (2 * CYBERPUNK_OVERMAP_RADIUS + 1) * 4 + 1
	var/list/elevations = list()
	for(var/row in 0 to resolution - 1)
		for(var/column in 0 to resolution - 1)
			elevations += cyberpunk_overmap_elevation(current_x - CYBERPUNK_OVERMAP_RADIUS - 0.5 + column / 4, current_y + CYBERPUNK_OVERMAP_RADIUS + 0.5 - row / 4)
	return list("elevations" = elevations, "reliefSize" = resolution, "gridSize" = 2 * CYBERPUNK_OVERMAP_RADIUS + 1)

/proc/cyberpunk_overmap_map_data(current_x, current_y, pace, transport, list/routes)
	var/list/cells = list()
	for(var/y_pos in current_y + CYBERPUNK_OVERMAP_RADIUS to current_y - CYBERPUNK_OVERMAP_RADIUS step -1)
		for(var/x_pos in current_x - CYBERPUNK_OVERMAP_RADIUS to current_x + CYBERPUNK_OVERMAP_RADIUS)
			var/datum/cyberpunk_overmap_sector/known = GLOB.cyberpunk_overmap_sectors["[x_pos],[y_pos]"]
			var/list/marks = list()
			for(var/obj/structure/cyberpunk_overmap_poi/point as anything in known?.pois)
				if(!QDELETED(point) && !QDELETED(point.beacon))
					marks += point.name
			var/elevation = cyberpunk_overmap_elevation(x_pos, y_pos)
			var/medium = cyberpunk_overmap_medium(x_pos, y_pos, elevation)
			var/list/route = routes["[x_pos],[y_pos]"]
			cells += list(list(
				"x" = x_pos,
				"y" = y_pos,
				"city" = !x_pos && !y_pos,
				"visited" = !!known?.ready,
				"name" = known?.name || cyberpunk_overmap_sector_name(x_pos, y_pos, elevation, medium),
				"mine" = !!(known && known == GLOB.cyberpunk_overmap_starlight_mine),
				"marks" = marks,
				"elevation" = elevation,
				"medium" = medium,
				"reachable" = !!route,
				"steps" = route?["steps"],
				"parentX" = route?["parentX"],
				"parentY" = route?["parentY"],
				"seconds" = route ? round(route["steps"] * pace / (1 SECONDS), 0.1) : null,
			))
	return list(
		"cells" = cells,
		"origin" = list("x" = current_x, "y" = current_y),
		"transport" = transport,
		"rate" = round(1 MINUTES / pace, 0.1),
	)

/proc/cyberpunk_overmap_travel_pace(mob/living/user, obj/vehicle/sealed/car/carrier)
	if(!carrier)
		return 12 SECONDS
	var/obj/vehicle/sealed/car/cyberpunk/city_car = carrier
	if(!istype(city_car))
		return clamp(5 SECONDS * max(1, carrier.vehicle_move_delay), 4 SECONDS, 12 SECONDS)
	var/nominal_pace = istype(city_car, /obj/vehicle/sealed/car/cyberpunk/cargo_truck) ? 8 SECONDS : 5 SECONDS
	var/speed = city_car.base_max_speed / 180 * city_car.get_vehicle_stat_multiplier("speed") * user.get_cyberpunk_driving_speed_multiplier()
	return round(clamp(nominal_pace / max(0.25, speed), 3 SECONDS, 24 SECONDS))

/datum/cyberpunk_overmap_boundary/proc/get_land_routes()
	if(sector)
		if(!sector.land_routes)
			sector.land_routes = cyberpunk_overmap_build_land_routes(sector.sector_x, sector.sector_y)
		return sector.land_routes
	if(!GLOB.cyberpunk_overmap_city_routes)
		GLOB.cyberpunk_overmap_city_routes = cyberpunk_overmap_build_land_routes(0, 0)
	return GLOB.cyberpunk_overmap_city_routes

/datum/cyberpunk_overmap_boundary/ui_static_data(mob/user)
	return cyberpunk_overmap_relief(sector?.sector_x || 0, sector?.sector_y || 0)

/datum/cyberpunk_overmap_boundary/ui_data(mob/user)
	var/mob/living/traveller = user
	var/obj/vehicle/sealed/car/carrier = traveller.loc
	if(!istype(carrier))
		carrier = null
	var/list/data = cyberpunk_overmap_map_data(sector?.sector_x || 0, sector?.sector_y || 0, cyberpunk_overmap_travel_pace(traveller, carrier), carrier ? carrier.name : "Пешком", get_land_routes())
	data["canTravel"] = carrier ? (carrier.is_driver(traveller) && carrier.canmove) : (isturf(traveller.loc) && !traveller.buckled)
	return data

/datum/cyberpunk_overmap_boundary/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(. || action != "travel")
		return
	var/mob/living/user = ui.user
	var/target_x = text2num(params["x"])
	var/target_y = text2num(params["y"])
	var/current_x = sector?.sector_x || 0
	var/current_y = sector?.sector_y || 0
	if(!can_access(user) || !isnum(target_x) || !isnum(target_y) || target_x != round(target_x) || target_y != round(target_y))
		return FALSE
	if(target_x == current_x && target_y == current_y)
		return FALSE
	var/list/routes = get_land_routes()
	var/list/route = routes["[target_x],[target_y]"]
	if(!route)
		to_chat(user, span_warning("К этой точке нет сухопутного маршрута."))
		return TRUE

	var/obj/vehicle/sealed/car/carrier = user.loc
	if(!istype(carrier))
		carrier = null
	if(carrier)
		var/obj/vehicle/sealed/car/cyberpunk/city_car = carrier
		if(!carrier.is_driver(user) || !carrier.canmove || (istype(city_car) && city_car.fuel <= 0))
			to_chat(user, span_warning("Для поездки нужен водитель и исправная заправленная машина."))
			return TRUE
	else if(!isturf(user.loc) || user.buckled)
		to_chat(user, span_warning("Чтобы отправиться пешком, нужно стоять на земле и отстегнуться."))
		return TRUE

	var/atom/movable/traveller = carrier || user
	var/trip_id = REF(traveller)
	if(GLOB.cyberpunk_overmap_journeys[trip_id])
		return TRUE
	var/datum/cyberpunk_overmap_journey/journey = new
	GLOB.cyberpunk_overmap_journeys[trip_id] = journey
	journey.traveller_id = trip_id
	journey.origin_x = current_x
	journey.origin_y = current_y
	journey.goal_x = target_x
	journey.goal_y = target_y
	journey.land_routes = routes
	journey.steps = route["steps"]
	journey.approach = route["approach"]
	journey.arrow_mode = params["mode"] == "arrows"
	if(!journey.begin(src, user, traveller, carrier))
		qdel(journey)
	return TRUE

/area/cyberpunk/overmap_transit
	name = "Комната перехода"
	requires_power = FALSE
	default_gravity = STANDARD_GRAVITY
	static_lighting = FALSE
	base_lighting_alpha = 255

/obj/structure/cyberpunk_overmap_transit_console
	name = "навигационный экран"
	desc = "Показывает маршрут, скорость и остаток времени в пути."
	icon = 'icons/obj/machines/computer.dmi'
	icon_state = "computer"
	anchored = TRUE
	density = FALSE
	var/datum/weakref/journey_ref

/obj/structure/cyberpunk_overmap_transit_console/ui_interact(mob/user, datum/tgui/ui)
	var/datum/cyberpunk_overmap_journey/journey = journey_ref?.resolve()
	journey?.ui_interact(user)

/datum/cyberpunk_overmap_journey
	var/traveller_id
	var/datum/weakref/carrier_ref
	var/datum/weakref/console_ref
	var/datum/weakref/destination_ref
	var/turf/departure
	var/datum/turf_reservation/reservation
	var/list/turf/room_floors
	var/origin_x
	var/origin_y
	var/goal_x
	var/goal_y
	var/list/land_routes
	var/steps
	var/approach
	var/pace
	var/transport
	var/arrival_at
	var/duration
	var/arrow_mode = FALSE
	var/wait_reason
	var/returning = FALSE
	var/landing_blocked_since

/datum/cyberpunk_overmap_journey/Destroy()
	SStgui.close_uis(src)
	var/obj/vehicle/sealed/car/carrier = carrier_ref?.resolve()
	if(carrier)
		carrier.canmove = TRUE
	GLOB.cyberpunk_overmap_journeys -= traveller_id
	QDEL_NULL(reservation)
	room_floors = null
	land_routes = null
	departure = null
	carrier_ref = null
	console_ref = null
	destination_ref = null
	return ..()

/datum/cyberpunk_overmap_journey/proc/begin(datum/cyberpunk_overmap_boundary/gate, mob/living/user, atom/movable/traveller, obj/vehicle/sealed/car/carrier)
	departure = get_turf(traveller)
	pace = cyberpunk_overmap_travel_pace(user, carrier)
	transport = carrier ? carrier.name : "Пешком"
	duration = steps * pace
	// The outer wall tiles enclose a 3×3 usable interior.
	reservation = SSmapping.request_turf_block_reservation(5, 5)
	if(!reservation)
		to_chat(user, span_warning("Комната перехода пока недоступна."))
		return FALSE
	var/can_depart = carrier ? (user.loc == carrier && carrier.is_driver(user) && carrier.canmove) : (isturf(user.loc) && !user.buckled)
	if(QDELETED(traveller) || !gate.can_access(user) || get_turf(traveller) != departure || !can_depart)
		to_chat(user, span_warning("Отправление отменено: условия поездки изменились."))
		return FALSE

	var/area/transit = GLOB.areas_by_type[/area/cyberpunk/overmap_transit] || new /area/cyberpunk/overmap_transit
	var/turf/origin = reservation.bottom_left_turfs[1]
	room_floors = list()
	for(var/turf/tile as anything in block(origin, reservation.top_right_turfs[1]))
		tile.change_area(get_area(tile), transit)
		var/wall = tile.x == origin.x || tile.x == origin.x + 4 || tile.y == origin.y || tile.y == origin.y + 4
		var/turf_type = wall ? /turf/closed/indestructible/riveted : /turf/open/floor/iron/dark
		var/turf/built_tile = tile.ChangeTurf(turf_type, turf_type)
		if(!wall)
			room_floors += built_tile
	var/turf/center = locate(origin.x + 2, origin.y + 2, origin.z)
	var/obj/structure/cyberpunk_overmap_transit_console/console = new(locate(origin.x + 1, origin.y + 3, origin.z))
	console.journey_ref = WEAKREF(src)
	console_ref = WEAKREF(console)

	if(!traveller.forceMove(center))
		to_chat(user, span_warning("Не удалось переместиться в комнату перехода."))
		return FALSE
	if(!origin_x && !origin_y && !GLOB.cyberpunk_overmap_city_edge_landing)
		GLOB.cyberpunk_overmap_city_edge_landing = departure
	if(carrier)
		carrier_ref = WEAKREF(carrier)
		carrier.canmove = FALSE
		var/obj/vehicle/sealed/car/cyberpunk/city_car = carrier
		if(istype(city_car))
			city_car.clear_control_vector()
			city_car.cy_set_velocity_from_dir(city_car.dir, 0)

	arrival_at = world.time + duration
	if(goal_x || goal_y)
		var/datum/cyberpunk_overmap_sector/destination = cyberpunk_overmap_request_sector(goal_x, goal_y)
		destination_ref = WEAKREF(destination)
	addtimer(CALLBACK(src, PROC_REF(try_arrive)), duration)
	if(carrier)
		for(var/mob/living/passenger in carrier)
			ui_interact(passenger)
	else
		ui_interact(user)
	return TRUE

/datum/cyberpunk_overmap_journey/proc/in_transit(mob/user)
	return isliving(user) && (get_turf(user) in room_floors)

/datum/cyberpunk_overmap_journey/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_overmap_journey/ui_status(mob/user, datum/ui_state/state)
	return in_transit(user) ? ..() : UI_CLOSE

/datum/cyberpunk_overmap_journey/ui_interact(mob/user, datum/tgui/ui)
	if(!in_transit(user) || !user.client)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkOvermap", "Овермапа")
		ui.open()

/datum/cyberpunk_overmap_journey/ui_static_data(mob/user)
	return cyberpunk_overmap_relief(origin_x, origin_y)

/datum/cyberpunk_overmap_journey/ui_data(mob/user)
	var/list/data = cyberpunk_overmap_map_data(origin_x, origin_y, pace, transport, land_routes)
	data["journey"] = list(
		"x" = goal_x,
		"y" = goal_y,
		"remaining" = max(0, arrival_at - world.time) / (1 SECONDS),
		"duration" = duration / (1 SECONDS),
		"reason" = wait_reason,
		"arrowMode" = arrow_mode,
	)
	return data

/datum/cyberpunk_overmap_journey/proc/try_arrive()
	var/turf/landing
	if(returning)
		landing = cyberpunk_overmap_find_landing(departure, road_only = FALSE)
	else if(!goal_x && !goal_y)
		landing = cyberpunk_overmap_find_landing(GLOB.cyberpunk_overmap_city_arrival) || cyberpunk_overmap_find_landing(GLOB.cyberpunk_overmap_city_edge_landing, road_only = FALSE)
	else
		var/datum/cyberpunk_overmap_sector/destination = destination_ref?.resolve()
		if(!destination)
			returning = TRUE
			retry_arrival("Сектор недоступен. Возвращаемся")
			return
		if(!destination.ready)
			retry_arrival("Подготавливаем сектор")
			return
		var/turf/arrival = destination.landing_turfs["[approach]"]
		if(!arrival)
			returning = TRUE
			retry_arrival("Место остановки недоступно. Возвращаемся")
			return
		landing = cyberpunk_overmap_find_landing(arrival)
	if(!landing)
		landing_blocked_since ||= world.time
		if(!returning && world.time >= landing_blocked_since + 20 SECONDS)
			returning = TRUE
			retry_arrival("Площадка занята. Возвращаемся")
		else
			retry_arrival("Площадка остановки занята")
		return
	landing_blocked_since = null

	var/obj/vehicle/sealed/car/carrier = carrier_ref?.resolve()
	var/obj/structure/cyberpunk_overmap_transit_console/console = console_ref?.resolve()
	if(carrier && (get_turf(carrier) in room_floors))
		if(!carrier.forceMove(landing))
			retry_arrival("Машина не может выехать")
			return
		carrier.canmove = TRUE
		var/obj/vehicle/sealed/car/cyberpunk/city_car = carrier
		if(istype(city_car))
			city_car.cy_sync_occupant_cameras()

	var/delivered_all = TRUE
	for(var/turf/floor as anything in room_floors)
		for(var/atom/movable/occupant in floor.contents.Copy())
			if(occupant == console || QDELETED(occupant))
				continue
			if(!occupant.forceMove(landing))
				delivered_all = FALSE
	if(!delivered_all)
		retry_arrival("Ожидаем выхода из комнаты перехода")
		return
	qdel(src)

/datum/cyberpunk_overmap_journey/proc/retry_arrival(reason)
	wait_reason = reason
	addtimer(CALLBACK(src, PROC_REF(try_arrive)), 2 SECONDS)

/proc/cyberpunk_overmap_find_landing(turf/center, road_only = TRUE)
	if(!center)
		return null
	for(var/radius in 1 to 2)
		for(var/turf/landing in range(radius, center))
			if(landing.density || !(istype(landing, /turf/open/floor) || istype(landing, /turf/open/misc)))
				continue
			if(road_only && !istype(landing, /turf/open/floor/asphalt))
				continue
			var/clear = TRUE
			for(var/atom/movable/obstacle in landing)
				if(obstacle.density || ismob(obstacle))
					clear = FALSE
					break
			if(clear)
				return landing
	return null

#undef CYBERPUNK_OVERMAP_RADIUS
#undef CYBERPUNK_OVERMAP_SIZE
