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
	// The world chart needs initialized map landmarks, including the Starlight mine.
	dependencies = list(/datum/controller/subsystem/atoms)
	wait = CYBERPUNK_METRO_MOVE_STEP_DELAY
	priority = FIRE_PRIORITY_DEFAULT
	/// Interior reservations created for generated trains. Kept alive for the whole round.
	var/list/datum/turf_reservation/generated_reservations = list()
	/// Generated route/train keys, so re-initialization does not duplicate consists.
	var/list/generated_trains = list()
	/// Route generation is delayed until map landmarks finish initializing.
	var/routes_built = FALSE

/datum/controller/subsystem/cyberpunk_metro/Initialize(start_timeofday)
	if(length(GLOB.cyberpunk_overmap_city_bounds))
		if(!GLOB.cyberpunk_world_map)
			GLOB.cyberpunk_world_map = new
		GLOB.cyberpunk_world_map.prepare()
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

// Drop the wall's self-listener before the reservation is recycled. ChangeTurf
// preserves external listeners and may replace the turf without calling Destroy.
/turf/closed/wall/rust/cyberpunk_dungeon/ChangeTurf(path, list/new_baseturfs, flags)
	if(path && path != type)
		UnregisterSignal(src, COMSIG_ATOM_REQUESTING_CONTEXT_FROM_ITEM)
	return ..()

/turf/closed/wall/cyberpunk_overmap/ChangeTurf(path, list/new_baseturfs, flags)
	if(path && path != type)
		UnregisterSignal(src, COMSIG_ATOM_REQUESTING_CONTEXT_FROM_ITEM)
	return ..()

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
	// Repeated rooms share the parsed DMM, but each placement needs its own
	// bounds, atom list and area state. load_map returns a copy of the cached map.
	var/datum/map_template/template = new(null, "Cyberpunk Dungeon [chunk.id]")
	template.mappath = chunk.template_path
	template.cached_map = load_map(file(chunk.template_path), measure_only = TRUE)
	template.width = template.cached_map.bounds[MAP_MAXX]
	template.height = template.cached_map.bounds[MAP_MAXY]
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
	var/trackable = TRUE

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

/obj/structure/cyberpunk_dungeon_entrance/wasteland/forgotten
	name = "лаз в старый бункер"
	desc = "Из-под ржавого люка тянет сквозняком. Откройте его пустой рукой."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/overmap.dmi'
	icon_state = "bunker"
	trackable = FALSE

/obj/structure/cyberpunk_dungeon_entrance/lighthouse
	name = "спуск под маяк"
	desc = "Под фундаментом уцелел ход. Нажмите пустой рукой, чтобы подготовить спуск."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/overmap.dmi'
	icon_state = "bunker"
	trackable = FALSE

/obj/structure/cyberpunk_dungeon_entrance/Initialize(mapload)
	. = ..()
	if(trackable)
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
	if(trackable)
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
#define CYBERPUNK_OVERMAP_MINE 4
#define CYBERPUNK_WORLD_RADIUS 8
// Keep the city at (0, 0) and the island inside the western edge.
#define CYBERPUNK_WORLD_WEST (5 - CYBERPUNK_WORLD_RADIUS)
#define CYBERPUNK_WORLD_EAST (CYBERPUNK_WORLD_WEST + 2 * CYBERPUNK_WORLD_RADIUS)
#define CYBERPUNK_WORLD_ICONS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/overmap.dmi'
#define CYBERPUNK_LANDMARK_ICONS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/overmap_landmarks.dmi'
#define CYBERPUNK_LANDMARK_NIGHT_ICONS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/overmap_landmarks_night.dmi'
#define CYBERPUNK_WORLD_CELL 5
#define CYBERPUNK_WORLD_WIDTH ((2 * CYBERPUNK_WORLD_RADIUS + 1) * CYBERPUNK_WORLD_CELL)
#define CYBERPUNK_WORLD_STRIDE (CYBERPUNK_OVERMAP_SIZE / CYBERPUNK_WORLD_CELL)

GLOBAL_LIST_EMPTY(cyberpunk_overmap_sectors)
GLOBAL_LIST_EMPTY(cyberpunk_overmap_sectors_by_reservation)
GLOBAL_LIST_EMPTY(cyberpunk_overmap_city_bounds)
GLOBAL_LIST_EMPTY(cyberpunk_city_map_bounds)
GLOBAL_DATUM(cyberpunk_world_map, /datum/cyberpunk_world_map)
GLOBAL_VAR(cyberpunk_overmap_city_arrival)
GLOBAL_VAR(cyberpunk_overmap_starlight_mine)
GLOBAL_VAR(cyberpunk_overmap_city_edge_landing)
GLOBAL_VAR(cyberpunk_overmap_generating)

/// Only these two exteriors occupy flat reservations. A dungeon can share their Z.
/area/cyberpunk/overmap_surface
	requires_power = FALSE
	default_gravity = STANDARD_GRAVITY
	static_lighting = FALSE
	var/mutable_appearance/surface_light

/area/cyberpunk/overmap_surface/Initialize(mapload)
	. = ..()
	// The first local sector may be created long after the last clock update.
	if(SScyberpunk_round?.cyberpunk_daylight_current_alpha)
		set_surface_light(SScyberpunk_round.cyberpunk_daylight_current_color, SScyberpunk_round.cyberpunk_daylight_current_alpha)

/// Area overlays cannot use render_source. Swap one additive light per area instead
/// of rebuilding base lighting on every turf in every loaded sector.
/area/cyberpunk/overmap_surface/proc/set_surface_light(tint, intensity)
	if(surface_light)
		cut_overlay(surface_light)
		surface_light = null
	if(!intensity)
		return
	surface_light = mutable_appearance('icons/effects/alphacolors.dmi', "white", LIGHTING_PRIMARY_LAYER)
	surface_light.blend_mode = BLEND_ADD
	surface_light.appearance_flags = RESET_TRANSFORM | RESET_ALPHA | RESET_COLOR
	surface_light.color = tint
	surface_light.alpha = intensity
	SET_PLANE_W_SCALAR(surface_light, LIGHTING_PLANE, 0)
	add_overlay(surface_light)

/area/cyberpunk/overmap
	parent_type = /area/cyberpunk/overmap_surface
	name = "Загородный сектор"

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

/proc/cyberpunk_overmap_in_bounds(sx, sy)
	return sx >= CYBERPUNK_WORLD_WEST && sx <= CYBERPUNK_WORLD_EAST && abs(sy) <= CYBERPUNK_WORLD_RADIUS

/proc/cyberpunk_overmap_request_sector(x_position, y_position)
	if(!cyberpunk_overmap_in_bounds(x_position, y_position))
		return null
	var/key = "[x_position],[y_position]"
	var/datum/cyberpunk_overmap_sector/destination = GLOB.cyberpunk_overmap_sectors[key]
	if(QDELETED(destination))
		destination = new(x_position, y_position)
		GLOB.cyberpunk_overmap_sectors[key] = destination
		addtimer(CALLBACK(destination, TYPE_PROC_REF(/datum/cyberpunk_overmap_sector, prepare)), 1 TICKS)
	return destination

/proc/cyberpunk_overmap_location(turf/position)
	var/list/world_position = GLOB.cyberpunk_world_map?.coordinates(position)
	if(world_position)
		return list(
			"x" = world_position["dx"] + 1,
			"y" = world_position["dy"] + 1,
			"sizeX" = CYBERPUNK_WORLD_CELL,
			"sizeY" = CYBERPUNK_WORLD_CELL,
			"label" = "Овермапа ([world_position["x"]], [world_position["y"]])",
		)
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
	var/obj/structure/cyberpunk_dungeon_entrance/wasteland/forgotten/hidden_entrance
	var/list/landing_turfs = list()
	var/list/map_bounds
	var/obj/effect/cyberpunk_world_marker/camp/camp

/datum/cyberpunk_overmap_sector/New(sector_x, sector_y)
	src.sector_x = sector_x
	src.sector_y = sector_y

/datum/cyberpunk_overmap_sector/Destroy()
	var/key = "[sector_x],[sector_y]"
	if(GLOB.cyberpunk_overmap_sectors[key] == src)
		GLOB.cyberpunk_overmap_sectors -= key
	if(reservation)
		GLOB.cyberpunk_overmap_sectors_by_reservation -= reservation
	QDEL_NULL(camp)
	hidden_entrance = null
	QDEL_NULL(reservation)
	map_bounds = null
	pois = null
	landing_turfs = null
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
	reservation = SSmapping.request_turf_block_reservation(CYBERPUNK_OVERMAP_SIZE, CYBERPUNK_OVERMAP_SIZE, reservation_type = /datum/turf_reservation/cyberpunk_overmap)
	if(!reservation)
		return FALSE
	var/area/exterior = GLOB.areas_by_type[/area/cyberpunk/overmap] || new /area/cyberpunk/overmap
	var/profile = cyberpunk_overmap_terrain(elevation)
	name = cyberpunk_overmap_sector_name(sector_x, sector_y, elevation, cyberpunk_overmap_medium(sector_x, sector_y, elevation))
	var/key = "[sector_x],[sector_y]"
	var/open_roads = GLOB.cyberpunk_world_map.highways[key]
	var/tracks = GLOB.cyberpunk_world_map.trails[key]

	var/turf/origin = reservation.bottom_left_turfs[1]
	var/turf/far_corner = reservation.top_right_turfs[1]
	map_bounds = list(origin.x, origin.y, origin.z, far_corner.x, far_corner.y, far_corner.z)
	GLOB.cyberpunk_overmap_sectors_by_reservation[reservation] = src
	for(var/turf/plot as anything in block(origin, far_corner))
		var/local_x = plot.x - origin.x + 1
		var/local_y = plot.y - origin.y + 1
		var/height = cyberpunk_overmap_elevation(sector_x + (local_x - 50.5) / CYBERPUNK_OVERMAP_SIZE, sector_y + (local_y - 50.5) / CYBERPUNK_OVERMAP_SIZE)
		var/turf_type = /turf/open/misc/dirt/jungle/wasteland
		if(height <= -30)
			turf_type = /turf/open/water/deep_beach/cyberpunk_overmap
		else if(height <= 0)
			turf_type = /turf/open/water/beach/cyberpunk_overmap
		else if(open_roads && cyberpunk_overmap_local_road(open_roads, local_x - 50, local_y - 50, 2))
			turf_type = /turf/open/floor/asphalt
		else if(tracks && cyberpunk_overmap_local_road(tracks, local_x - 50, local_y - 50, 1))
			turf_type = /turf/open/misc/dirt/jungle/cyberpunk_track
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

	var/datum/cyberpunk_world_map/board = GLOB.cyberpunk_world_map
	board.project_terraces(src)
	var/site_id = board.site_plan[key]
	if(site_id)
		var/lane = !open_roads && (tracks in GLOB.cardinals) ? tracks : NONE
		place_planned_site(site_id, board.site_sizes[key], lane)
	// Reserve the secret entrance before optional sites can take its plot.
	if(board.hidden_bunkers[key])
		var/turf/hatch = find_land_poi(2)
		if(hatch)
			hidden_entrance = new(hatch)
			hidden_entrance.set_overmap_size(board.hidden_bunkers[key])
	var/list/extras = board.secondary_sites[key]
	for(var/extra in extras)
		place_planned_site(extra, extras[extra], NONE)
		CHECK_TICK
	ready = TRUE
	return TRUE

/// Use the actual footprint for placement, construction and traveller clearance.
/proc/cyberpunk_overmap_layout(site_id, site_size)
	var/static/list/layouts = json_decode(file2text('modular_bandastation/cyberpunk_modular/cyberpunk/code/modules/cyberpunk/overmap_sites.json'))
	return layouts[site_id][site_size]

/// The field lab and the slime farm share a map pictogram, but not their name, floor plan or loot.
/proc/cyberpunk_overmap_site_symbol(site_id)
	return site_id == "slime_farm" ? "lab" : site_id

/datum/cyberpunk_overmap_sector/proc/place_planned_site(site_id, planned_size, lane)
	for(var/size in planned_size to 1 step -1)
		if(place_site(site_id, size, lane))
			return TRUE
	return FALSE

/// Try the whole footprint at the road end before looking farther afield.
/// Only shrink a site if the coast or cliffs leave no safe plot at its planned size.
/datum/cyberpunk_overmap_sector/proc/place_site(site_id, site_size, lane)
	var/radius = round(length(cyberpunk_overmap_layout(site_id, site_size)) / 2)
	if(lane)
		var/turf/stop = local_turf(50, 50)
		for(var/facing in list(lane, turn(lane, 90), turn(lane, -90)))
			// A 25x25 site extends well into the next landing square. Keep its
			// far side reachable with a 3x3 vehicle still inside that square.
			var/turf/candidate = get_ranged_target_turf(stop, turn(facing, 180), radius + (site_size == 3 ? 2 : 3))
			if(can_place_site(candidate, radius))
				return spawn_site(candidate, site_id, entrance_dir = facing, site_size = site_size)
		// Prefer a smaller building at a mountain road over a detached one beyond the cliff.
		if(site_size > 1)
			return
	if(site_id == "lighthouse")
		var/turf/shore = local_turf(50, 20)
		if(can_place_site(shore, radius))
			return spawn_site(shore, site_id, entrance_dir = SOUTH, site_size = site_size)
	var/turf/plot = find_land_poi(radius)
	if(!plot)
		return
	// A dry footprint may still back directly onto a cliff or the sea.
	for(var/facing in shuffle(GLOB.cardinals))
		var/turf/approach = get_ranged_target_turf(plot, facing, radius + 1)
		if(!approach.density && !istype(approach, /turf/open/water) && !(locate(/obj/structure/cyberpunk_scarp) in approach))
			return spawn_site(plot, site_id, entrance_dir = facing, site_size = site_size)

/// Each 20x20 local square projects onto exactly one of the sector's 5x5 world tiles.
/datum/cyberpunk_overmap_sector/proc/world_tile(atom/site)
	var/dx = round((site.x - map_bounds[MAP_MINX]) / CYBERPUNK_WORLD_STRIDE)
	var/dy = round((site.y - map_bounds[MAP_MINY]) / CYBERPUNK_WORLD_STRIDE)
	return GLOB.cyberpunk_world_map?.tile_at(sector_x, sector_y, dx, dy)

/// Small footprints fit between the fixed landings. Large ones need a dry perimeter
/// and enough space to move the closest landing within its own 20x20 square.
/datum/cyberpunk_overmap_sector/proc/can_place_site(turf/site, radius)
	var/large = radius >= CYBERPUNK_WORLD_STRIDE / 2
	var/margin = large ? radius + 3 : radius
	if(!site || site.z != map_bounds[MAP_MINZ] || site.x - margin <= map_bounds[MAP_MINX] || site.y - margin <= map_bounds[MAP_MINY] || site.x + margin >= map_bounds[MAP_MAXX] || site.y + margin >= map_bounds[MAP_MAXY])
		return FALSE
	var/offset_x = (site.x - map_bounds[MAP_MINX]) % CYBERPUNK_WORLD_STRIDE - 9
	var/offset_y = (site.y - map_bounds[MAP_MINY]) % CYBERPUNK_WORLD_STRIDE - 9
	var/nearest = max(abs(offset_x), abs(offset_y))
	// The centre can move eight tiles, leaving one more for the vehicle's footprint.
	if(large ? (nearest + 8 < radius + 2) : (nearest <= radius + 2))
		return FALSE
	// Keep a driveable gap between compounds and prevent 64px icons from
	// covering each other. The hidden hatch has no world marker.
	var/turf/projection = radius > 2 ? world_tile(site) : null
	if(hidden_entrance && get_dist(site, hidden_entrance) < max(15, radius + 3))
		return FALSE
	for(var/obj/structure/cyberpunk_overmap_poi/existing as anything in pois)
		if(QDELETED(existing))
			continue
		if(get_dist(site, existing) < max(15, radius + existing.site_radius + 4))
			return FALSE
		if(projection && get_dist(projection, world_tile(existing)) < 2)
			return FALSE
	for(var/turf/part as anything in RANGE_TURFS(margin, site))
		if(part.density || istype(part, /turf/open/water) || (locate(/obj/structure/cyberpunk_scarp) in part) || (locate(/obj/effect/cyberpunk_ramp) in part))
			return FALSE
		if((istype(part, /turf/open/floor/asphalt) || istype(part, /turf/open/misc/dirt/jungle/cyberpunk_track)) && get_dist(part, site) <= radius)
			return FALSE
	return TRUE

/datum/cyberpunk_overmap_sector/proc/find_land_poi(radius)
	for(var/attempt in 1 to 35)
		CHECK_TICK
		var/turf/site = local_turf(rand(radius + 2, CYBERPUNK_OVERMAP_SIZE - radius - 1), rand(radius + 2, CYBERPUNK_OVERMAP_SIZE - radius - 1))
		if(can_place_site(site, radius))
			return site
	// Narrow coasts and the gaps between landings can defeat random sampling.
	for(var/col in 10 to 90 step 10)
		for(var/row in 10 to 90 step 10)
			var/turf/site = local_turf(col, row)
			if(can_place_site(site, radius))
				return site
		CHECK_TICK
	return null

/datum/cyberpunk_overmap_sector/proc/local_turf(x_position, y_position)
	var/turf/origin = reservation.bottom_left_turfs[1]
	return locate(origin.x + x_position - 1, origin.y + y_position - 1, origin.z)

/obj/structure/cyberpunk_overmap_poi
	name = "точка интереса"
	desc = "Поставьте здесь радиомаяк, чтобы отметить точку на общей карте."
	// The large animated symbol belongs exclusively to a transmitter on the world map.
	icon = 'icons/obj/mining.dmi'
	icon_state = "marker"
	anchored = TRUE
	density = FALSE
	var/obj/structure/cyberpunk_overmap_transmitter/beacon
	var/world_icon
	var/site_rotation
	var/site_size
	var/site_radius
	var/net_data_left = 0

/datum/cyberpunk_overmap_sector/proc/spawn_site(turf/site, site_id, variant = rand(1, 3), entrance_dir, site_size = rand(1, 3))
	var/list/sites = cyberpunk_overmap_sites()
	if(!site || !sites[site_id])
		return
	var/obj/structure/cyberpunk_overmap_poi/point = new(site)
	point.name = sites[site_id]
	point.world_icon = site_id
	point.site_rotation = entrance_dir ? (dir2angle(SOUTH) - dir2angle(entrance_dir)) : pick(0, 90, 180, 270)
	point.site_size = site_size
	point.build_site(variant)
	point.populate(variant)
	pois += point
	return point

/obj/structure/fluff/cyberpunk_scrap_server
	name = "списанная серверная стойка"
	desc = "С дисков сняты пломбы, из корзин торчат обрезки шлейфов. Корпус ещё можно разобрать ключом."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "RD-server-off"
	density = TRUE

/// Coordinates relative to the gate. The rotations also apply to loot and fence sprites.
/obj/structure/cyberpunk_overmap_poi/proc/site_turf(across, depth)
	var/turf/row = get_ranged_target_turf(src, turn(depth < 0 ? SOUTH : NORTH, site_rotation), abs(depth))
	return get_ranged_target_turf(row, turn(across < 0 ? WEST : EAST, site_rotation), abs(across))

/// Site plans run north to south, with the entrance centered on the last row.
/// Leave the terrain unchanged for spaces. The central 5x5 also receives the rolled
/// contents in populate(). All tiles and fixtures turn with the entrance.
/obj/structure/cyberpunk_overmap_poi/proc/build_site(variant)
	var/static/list/surfaces = list(
		"=" = /turf/open/floor/asphalt,
		":" = /turf/open/floor/iron,
		"," = /turf/open/floor/iron/grimy,
		"_" = /turf/open/floor/plating,
		"." = /turf/open/misc/dirt/dark/jungle,
	)
	var/static/list/fixtures = list(
		"+" = /obj/structure/fence/post,
		"S" = /obj/structure/fluff/cyberpunk_scrap_server,
		"r" = /obj/structure/rack,
		"W" = /obj/structure/mecha_wreckage/overmap,
		"b" = /obj/structure/fluff/broken_canister_frame,
		"d" = /obj/effect/decal/remains/robot,
		"t" = /obj/structure/table,
		"c" = /obj/structure/closet/crate,
		"B" = /obj/structure/bed/maint,
		"M" = /obj/structure/bed/medical/emergency,
		"g" = /obj/structure/flora/grass,
		"p" = /obj/machinery/hydroponics/soil,
		"f" = /obj/structure/bonfire,
		"a" = /obj/structure/barricade/sandbags,
		"L" = /obj/item/flashlight/lantern,
		"O" = /obj/structure/flora/rock/style_random,
		"I" = /obj/item/stack/ore/iron,
	)
	var/static/list/salvage = list(/obj/structure/fluff/cyberpunk_scrap_server, /obj/structure/frame/machine/secured, /obj/structure/rack)
	var/list/plan = cyberpunk_overmap_layout(world_icon, site_size)
	var/list/slime_pens
	site_radius = round(length(plan) / 2)
	for(var/row in 1 to length(plan))
		var/line = plan[row]
		for(var/column in 1 to length(line))
			var/symbol = line[column]
			if(symbol == " ")
				continue
			var/turf/plot = site_turf(column - site_radius - 1, site_radius + 1 - row)
			if(symbol == "#")
				plot.ChangeTurf(/turf/closed/wall/cyberpunk_overmap, /turf/open/floor/plating)
				continue
			var/surface = surfaces[symbol]
			if(!surface)
				surface = findtextEx("gpafOI", symbol) ? surfaces["."] : surfaces["_"]
			plot = plot.ChangeTurf(surface, surface)
			if(symbol == "Z")
				LAZYADD(slime_pens, plot)
				continue
			if(symbol == "-" || symbol == "|" || symbol == "~" || symbol == "D")
				var/fence_type = /obj/structure/fence
				if(symbol == "~")
					fence_type = /obj/structure/fence/cut/large
				else if(symbol == "D")
					fence_type = /obj/structure/fence/door
				var/obj/structure/fence/panel = new fence_type(plot)
				panel.setDir(turn(symbol == "|" ? SOUTH : EAST, site_rotation))
				continue
			var/fixture = symbol == "s" ? salvage[variant] : fixtures[symbol]
			if(fixture)
				new fixture(plot)
		CHECK_TICK
	// Build every fence before a live slime can start moving between mapgen ticks.
	for(var/turf/pen as anything in slime_pens)
		new /mob/living/basic/slime(pen)

/// Size the underground reservation lazily without revealing its entrance on GPS.
/obj/structure/cyberpunk_dungeon_entrance/proc/set_overmap_size(site_size)
	width_chunks = 2 + site_size
	height_chunks = width_chunks

/// Rotate the whole setup, keeping the four tiles next to the beacon accessible.
/obj/structure/cyberpunk_overmap_poi/proc/spot(facing)
	var/heading = turn(facing, site_rotation)
	return get_step(get_step(src, heading), heading)

/obj/structure/cyberpunk_overmap_poi/proc/populate(variant)
	switch(world_icon)
		if("lighthouse")
			new /obj/structure/marker_beacon(spot(NORTH), "Yellow")
			new /obj/item/cyberpunk_overmap_beacon(spot(SOUTHWEST))
			new /obj/structure/bed/maint(spot(EAST))
			if(variant == 3)
				var/obj/structure/closet/crate/supplies = new(spot(WEST))
				new /obj/item/flashlight/lantern(supplies)
				new /obj/item/storage/medkit/emergency(supplies)
				desc += " Спуск обвалился, но уцелел запас смотрителя."
			else
				var/obj/structure/cyberpunk_dungeon_entrance/lighthouse/stairs = new(spot(WEST))
				stairs.set_overmap_size(site_size)
				if(variant == 2)
					stairs.theme = "wasteland"
					stairs.difficulty = 2
				desc += " У фундамента видна лестница вниз."
		if("ore")
			new /obj/item/stack/ore/iron(spot(EAST), rand(4, 12))
			if(variant == 1)
				new /obj/item/stack/ore/silver(spot(WEST), rand(2, 5))
			else if(variant == 2)
				new /obj/item/stack/ore/glass(spot(WEST), rand(4, 8))
			else
				new /obj/item/stack/ore/titanium(spot(WEST), rand(1, 2))
		if("garage")
			new /obj/item/stack/cable_coil(spot(NORTH), rand(4, 12))
			new /obj/item/stack/sheet/iron(spot(SOUTH), rand(3, 8))
			if(variant == 1)
				new /obj/item/cyberpunk_overmap_beacon(spot(EAST))
			else if(variant == 2)
				new /obj/item/wrench(spot(EAST))
			else
				new /obj/item/crowbar(spot(EAST))
		if("nomads")
			// Leave the centre lane clear. The short camp has no vehicle bay.
			if(site_size >= 2)
				var/across = site_size == 3 ? 9 : 5
				var/obj/vehicle/sealed/car/cyberpunk/cargo_truck/truck = new(site_turf(across, -4))
				truck.cy_set_forward_from_dir(turn(SOUTH, site_rotation))
				truck.cy_visual_current_rotation = truck.get_vehicle_target_visual_rotation()
				truck.transform = truck.get_vehicle_visual_transform()
				var/obj/structure/cyberpunk_nomad_body/body = new(site_turf(across, -2))
				body.set_pose((body.x - 1) * ICON_SIZE_X, (body.y - 1) * ICON_SIZE_Y, truck.cy_visual_current_rotation, 1)
			new /mob/living/carbon/human/cyberpunk_npc/vendor/fixer/nomad(spot(NORTH))
			new /obj/structure/bonfire(spot(WEST))
			new /obj/structure/bed/maint(spot(EAST))
			new /obj/item/cyberpunk_overmap_beacon(spot(SOUTHWEST))
			if(variant == 1)
				new /obj/item/lighter(spot(SOUTH))
			else if(variant == 2)
				new /obj/structure/bed/maint(spot(SOUTHEAST))
			else
				new /obj/item/flashlight/lantern(spot(SOUTH))
		if("clinic")
			new /obj/structure/bed/medical/emergency(spot(WEST))
			new /obj/structure/table(spot(NORTH))
			new /obj/item/storage/medkit/emergency(spot(NORTH))
			if(variant == 1)
				new /obj/item/stack/medical/wrap/gauze(spot(NORTH))
			else if(variant == 2)
				new /obj/item/reagent_containers/hypospray/medipen/atropine(spot(NORTH))
			else
				new /obj/item/flashlight/lantern(spot(EAST))
		if("scrap")
			new /obj/structure/frame/machine/secured(spot(WEST))
			new /obj/item/wirecutters(spot(SOUTH))
			var/obj/structure/closet/crate/parts = new(spot(NORTHEAST))
			if(variant == 1)
				new /obj/item/stock_parts/capacitor(parts)
			else if(variant == 2)
				new /obj/item/stock_parts/scanning_module(parts)
			else
				new /obj/item/stock_parts/micro_laser(parts)
		if("relay")
			icon = 'icons/obj/machines/telecomms.dmi'
			icon_state = "relay_off"
			net_data_left = variant * 5
			new /obj/structure/frame/machine/secured(spot(NORTHEAST))
			new /obj/item/cyberpunk_overmap_beacon(spot(SOUTH))
			new /obj/item/stack/cable_coil(spot(NORTHWEST), rand(3, 7))
		if("convoy", "avi")
			var/obj/structure/mecha_wreckage/overmap/wreck
			if(world_icon == "avi")
				wreck = new /obj/structure/mecha_wreckage/overmap/avi(spot(NORTH))
				if(variant == 1)
					wreck.crowbar_salvage += new /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles(wreck)
				else if(variant == 2)
					wreck.crowbar_salvage += new /obj/item/stock_parts/scanning_module/adv(wreck)
				else
					wreck.crowbar_salvage += new /obj/item/stock_parts/power_store/cell/high(wreck)
			else
				wreck = new(spot(NORTH))
				var/obj/structure/closet/crate/cargo = new(spot(SOUTHWEST))
				wreck.crowbar_salvage += new /obj/item/cyberpunk_vehicle_part/drivetrain/offroad(wreck)
				if(variant == 1)
					new /obj/item/storage/medkit/emergency(cargo)
				else if(variant == 2)
					new /obj/item/stack/sheet/iron(cargo, 6)
				else
					new /obj/item/cyberpunk_overmap_beacon(cargo)
			new /obj/item/crowbar(spot(EAST))
		if("slime_farm")
			stock_slime_farm(variant)
		if("lab")
			new /obj/structure/table(spot(NORTH))
			new /obj/item/paper/cp13_slime_waybill(spot(NORTH))
			new /obj/item/ph_meter(spot(WEST))
			new /obj/item/reagent_containers/dropper(spot(EAST))
			new /obj/item/reagent_containers/cup/beaker(spot(EAST))
			var/obj/item/reagent_containers/cup/bottle/medicine = new /obj/item/reagent_containers/cup/bottle/salglu_solution(spot(NORTH))
			var/obj/item/reagent_containers/cup/bottle/control = new /obj/item/reagent_containers/cup/bottle/water(spot(NORTH))
			var/swapped = prob(50)
			medicine.name = swapped ? "проба Б" : "проба А"
			control.name = swapped ? "проба А" : "проба Б"
			if(variant == 1)
				new /obj/item/reagent_containers/cup/mortar(spot(SOUTH))
				new /obj/item/pestle(spot(SOUTH))
			else if(variant == 2)
				new /obj/item/reagent_containers/syringe(spot(SOUTH))
			else
				new /obj/item/reagent_containers/cup/bottle(spot(SOUTH))
		if("fuel")
			var/obj/structure/closet/crate/stock = new(spot(WEST))
			stock.name = "резерв АЗС"
			new /obj/item/stack/sheet/mineral/plasma(stock, variant == 1 ? 3 : 1)
			new /obj/item/stock_parts/power_store/cell(stock)
			if(variant == 2)
				new /obj/item/stock_parts/power_store/cell(stock)
			var/obj/item/reagent_containers/cup/jerrycan/can = new(spot(EAST))
			can.reagents.add_reagent(/datum/reagent/fuel/gasoline, variant == 3 ? 100 : 50)
		if("warehouse")
			var/obj/structure/closet/crate/secure/overmap/locker = new(spot(NORTH))
			locker.stock(variant)
			name = locker.name
			new /obj/structure/closet/crate(spot(WEST))
			new /obj/structure/closet/crate(spot(EAST))
			desc += " Груз опечатан. Для вскрытия нужна карта владельца."
		if("gang")
			new /mob/living/basic/trooper/russian/overmap(spot(NORTH))
			if(variant != 1)
				new /mob/living/basic/trooper/russian/overmap(spot(EAST))
			new /obj/structure/bonfire(spot(WEST))
			var/obj/structure/closet/crate/stash = new(spot(NORTHWEST))
			new /obj/item/stack/spacecash/c100(stash)
			if(variant == 3)
				new /obj/item/storage/medkit/emergency(stash)
		if("farm")
			new /obj/machinery/hydroponics/soil(spot(WEST))
			new /obj/machinery/hydroponics/soil(spot(EAST))
			var/obj/structure/closet/crate/seeds = new(spot(NORTH))
			new /obj/item/paper/cp13_slime_waybill(seeds)
			new /obj/item/cultivator(seeds)
			if(variant != 2)
				new /obj/item/seeds/wheat(seeds)
			if(variant != 1)
				new /obj/item/seeds/potato(seeds)
			new /obj/item/reagent_containers/cup/glass/waterbottle(seeds)
			new /obj/structure/flora/grass(spot(NORTHEAST))
			new /obj/structure/flora/grass(spot(SOUTHWEST))

/// Paper directions only. Discovery and sharing a pin still require a deployed beacon.
/obj/item/paper/cp13_slime_waybill
	name = "накладная на поставку корма для слизней"
	can_become_message_in_bottle = FALSE

/obj/item/paper/cp13_slime_waybill/Initialize(mapload)
	var/datum/cyberpunk_world_map/board = GLOB.cyberpunk_world_map
	var/list/destinations = list()
	for(var/key in board?.site_plan)
		if(board.site_plan[key] == "slime_farm")
			destinations += "([key])"
	default_raw_text = "Доставка корма. Загородные слизнефермы в секторах [jointext(destinations, ", ")]. С трассы не видно, ищите загоны в глубине сектора. Обратным рейсом забрать экстракты."
	return ..()

/obj/structure/cyberpunk_overmap_poi/proc/stock_slime_farm(variant)
	desc += " За оградой содержатся слизни. Переработчик извлекает ядра из погибших особей. Станция принимает свежие экстракты."
	new /obj/machinery/cp13_mutatoxin_station(spot(WEST))
	new /obj/machinery/processor/slime(spot(EAST))
	var/obj/structure/closet/crate/stock = new(spot(SOUTHEAST))
	stock.name = "запасы слизнефермы"
	new /obj/item/slime_scanner(stock)
	new /obj/item/slime_extract/grey(stock)
	new /obj/item/reagent_containers/cup/bottle/water(stock)
	new /obj/item/reagent_containers/syringe(stock)
	for(var/index in 1 to site_size)
		new /obj/item/storage/box/monkeycubes(stock)
	if(site_size == 1)
		return
	var/static/list/extra_cores = list(/obj/item/slime_extract/purple, /obj/item/slime_extract/blue, /obj/item/slime_extract/orange)
	var/extra_core = extra_cores[variant]
	new extra_core(stock)
	var/obj/machinery/camera/cp13_slime_farm/camera = new(site_turf(0, site_size + 1))
	var/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm/console = new(spot(NORTHWEST))
	console.farm_camera = WEAKREF(camera)
	if(site_size == 3)
		var/obj/machinery/monkey_recycler/recycler = new(spot(NORTHEAST))
		console.connected_recycler_ref = WEAKREF(recycler)
		new /obj/item/storage/box/monkeycubes(stock)
		new /obj/item/slime_extract/green(stock)

/// All loaded sectors share an area. Restrict this console to its own camera even
/// when another farm has loaded on the same reservation Z level.
/obj/machinery/camera/cp13_slime_farm
	network = list("cp13_slime_farm")
	c_tag = "Загон слизней"

/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm
	networks = list("cp13_slime_farm")
	jump_action = null
	move_up_action = null
	move_down_action = null
	var/datum/weakref/farm_camera

/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm/proc/in_pen_range(turf/target)
	var/obj/machinery/camera/camera = farm_camera?.resolve()
	return camera?.can_use() && target && camera.z == target.z && get_dist(camera, target) <= camera.view_range

/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm/validate_turf(mob/living/user, turf/open/target_turf)
	return in_pen_range(target_turf) && ..()

/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm/CreateEye()
	eyeobj = new /mob/eye/camera/remote/xenobio/cp13_slime_farm(get_turf(src), src)
	return TRUE

/mob/eye/camera/remote/xenobio/cp13_slime_farm/setLoc(turf/destination, force_update = FALSE)
	var/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm/console = origin_ref?.resolve()
	if(console?.in_pen_range(destination))
		return ..()

/obj/structure/cyberpunk_overmap_poi/examine(mob/user)
	. = ..()
	if(site_size)
		var/static/list/sizes = list("малая", "средняя", "большая")
		. += span_notice("Площадка [sizes[site_size]].")
	if(world_icon == "relay")
		if(net_data_left)
			. += span_notice("Снимите архив на щепку пустой рукой. В буфере осталось [net_data_left] нетданных.")
		else
			. += span_notice("Буфер ретранслятора пуст.")

/obj/structure/cyberpunk_overmap_poi/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || world_icon != "relay" || user.combat_mode)
		return
	if(!net_data_left)
		user.balloon_alert(user, "буфер пуст")
		return TRUE
	user.balloon_alert(user, "выгрузка архива")
	if(do_after(user, 4 SECONDS, target = src))
		var/obj/item/cyberdemon_disk/shard = take_archive()
		if(shard)
			user.put_in_hands(shard)
		else
			user.balloon_alert(user, "буфер пуст")
	return TRUE

/obj/structure/cyberpunk_overmap_poi/proc/take_archive()
	if(!net_data_left)
		return
	var/amount = net_data_left
	net_data_left = 0
	var/obj/item/cyberdemon_disk/shard = new(drop_location())
	shard.name = "щепка с архивом ретранслятора"
	shard.stored_net_data = amount
	return shard

/obj/structure/closet/crate/secure/overmap
	name = "Корпоративный склад"
	anchored = TRUE
	var/company

/obj/structure/closet/crate/secure/overmap/can_unlock(mob/living/user, obj/item/card/id/player_id, obj/item/card/id/registered_id)
	return company && cyb_evidence_card(player_id, company)

/obj/structure/closet/crate/secure/overmap/proc/stock(variant)
	if(company)
		return
	switch(variant)
		if(1)
			company = "benn"
			name = "Склад Бэнь"
			new /obj/item/reagent_containers/hypospray/medipen/salbutamol/benn(src)
			new /obj/item/storage/medkit/emergency(src)
		if(2)
			company = "ryaznov"
			name = "Склад Рязнова"
			new /obj/item/crowbar/ryaznov_prybar(src)
			new /obj/item/stock_parts/power_store/cell(src)
			new /obj/item/stack/cable_coil(src, 10)
		if(3)
			company = "starlight"
			name = "Склад Старлайта"
			new /obj/item/flashlight/starlight_beacon(src)
			new /obj/item/cyberpunk_overmap_beacon(src)

/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/nomad
	name = "торговец кочевников"
	real_name = "торговец кочевников"
	cyberpunk_vendor_profile = "Кочевники · припасы и заказы"
	cyberpunk_vendor_categories = list("food", "water")
	cyberpunk_stationary_npc = TRUE
	cyberpunk_issue_city_passport = FALSE
	cyberpunk_vendor_night_cycle = FALSE
	ai_controller = null

/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/nomad/Initialize(mapload)
	. = ..()
	cyberpunk_vendor_stall_turf = get_turf(src)
	// Fixer rewards are tied to the issuing counter. Keep this point out of city routes.
	cyberpunk_work_point = new(cyberpunk_vendor_stall_turf)
	var/list/city_points = SScyberpunk_city_ai.city_points[cyberpunk_work_point.purpose]
	city_points?.Remove(cyberpunk_work_point)
	cyberpunk_npc_profile.buys_items = FALSE

	// Camps share one round-long escrow account, but each has its own finite supplies.
	var/static/datum/bank_account/caravan_account
	if(QDELETED(caravan_account))
		caravan_account = new("Кочевники", null, 1, TRUE)
		caravan_account.adjust_money(3000, "Начальная касса кочевников")
	var/datum/cyberpunk_business/city_stall/stall = new
	cyb_stall_business = stall
	stall.name = cyberpunk_vendor_profile
	stall.account_id = caravan_account.account_id
	stall.registered_to = "nomad"
	stall.counter_ref = WEAKREF(cyberpunk_work_point)
	stall.warehouse_surplus_percent = 100
	for(var/datum/cyberpunk_npc_shop_item/entry as anything in cyberpunk_npc_profile.shop_items)
		entry.sell_price = 0
		var/label = entry.stock_label(stall)
		if(entry.stock > 0 && !stall.get_stock_amount(label))
			stall.set_stock_item_type(label, entry.item_path)
			stall.add_stock(label, entry.stock)

/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/nomad/Destroy()
	QDEL_NULL(cyberpunk_work_point)
	QDEL_NULL(cyb_stall_business)
	return ..()

/mob/living/basic/trooper/russian/overmap
	name = "налётчик Пустошей"
	desc = "Охраняет добычу своей банды."
	mob_spawner = /obj/effect/mob_spawn/corpse/human/generic_assistant
	corpse = /obj/effect/mob_spawn/corpse/human/generic_assistant

/mob/living/basic/trooper/russian/overmap/Initialize(mapload)
	. = ..()
	if(ai_controller)
		ai_controller.idle_behavior = null

/obj/structure/mecha_wreckage/overmap
	name = "остов машины конвоя"
	desc = "Ломом можно извлечь уцелевшую деталь. Для разбора корпуса пригодятся кусачки и сварка."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/car.dmi'
	icon_state = "car_test"
	pixel_x = -8
	pixel_y = -16
	color = "#9c786c"
	anchored = TRUE
	salvage_num = 2
	welder_salvage = list(/obj/item/stack/sheet/iron, /obj/item/stack/rods)

/obj/structure/mecha_wreckage/overmap/avi
	name = "обломки грузового АВИ"
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/cargo_avi.dmi'
	icon_state = "cargo_avi"
	pixel_x = 0
	pixel_y = 0

/obj/structure/cyberpunk_overmap_poi/Destroy()
	QDEL_NULL(beacon)
	return ..()

/obj/structure/cyberpunk_overmap_poi/proc/deploy_beacon(datum/cyberpunk_overmap_sector/sector)
	if(!QDELETED(beacon) || !sector?.ready || !(src in sector.pois) || !cyberpunk_overmap_sites()[world_icon])
		return FALSE
	var/turf/plot = sector.world_tile(src)
	if(!plot)
		return FALSE
	beacon = new(get_turf(src))
	beacon.marker = new(plot)
	beacon.marker.name = name
	beacon.marker.icon_state = cyberpunk_overmap_site_symbol(world_icon)
	// A 64px landmark can also cover an adjacent camp. Reveal it again on teardown.
	if(sector.camp && get_dist(sector.camp, plot) <= 1)
		beacon.covered_camp = WEAKREF(sector.camp)
		sector.camp.covering_markers++
		sector.camp.alpha = 0
	return TRUE

/obj/structure/cyberpunk_overmap_transmitter
	name = "развёрнутый полевой радиомаяк"
	desc = "Передаёт отметку ближайшей точки интереса на овермапу."
	icon = 'icons/obj/machines/telecomms.dmi'
	icon_state = "relay"
	anchored = TRUE
	density = FALSE
	var/obj/effect/cyberpunk_world_marker/marker
	var/datum/weakref/covered_camp

/obj/structure/cyberpunk_overmap_transmitter/Destroy()
	var/obj/effect/cyberpunk_world_marker/camp/covered = covered_camp?.resolve()
	if(covered)
		covered.covering_markers--
		if(!covered.covering_markers)
			covered.alpha = initial(covered.alpha)
	covered_camp = null
	QDEL_NULL(marker)
	return ..()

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
		if(!point.deploy_beacon(sector))
			continue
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
	var/datum/cyberpunk_overmap_sector/sector = new(CYBERPUNK_OVERMAP_MINE, CYBERPUNK_OVERMAP_MINE)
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
	if(!position)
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
		// The reservation cordon is outside the playable sector. Walls inside still block.
		if(istype(destination, /turf/cordon) && cyberpunk_overmap_sector_at(position))
			return TRUE
		if(destination?.is_blocked_turf(source_atom = mover))
			return FALSE
	return TRUE

/proc/cyberpunk_overmap_elevation(x, y)
	var/static/phase = rand(0, 359)
	var/bay_offset = (y - 1.65) / 0.71
	var/shore = -1.15 + 0.92 * sin(y * 35 + 9) + 0.42 * sin(y * 100 - 24) + 1.63 / (1 + bay_offset * bay_offset) + 0.16 * sin(y * 174 + phase)
	var/mainland = x - shore + 0.16 * sin(x * 87 + y * 61 + phase) + 0.07 * sin(x * 149 - y * 123)
	var/island_x = x + 2
	var/island_y = (y - 1.55) * 1.34
	var/island = 0.81 - sqrt(island_x * island_x + island_y * island_y) + 0.07 * sin(x * 134 - y * 92 + phase)
	var/coast_distance = max(mainland, island)
	if(coast_distance <= 0)
		return -clamp(round(-coast_distance * (82 + 13 * cos(y * 22 + 10))), 1, 650)

	var/hills = 680 + 320 * sin(x * 22 + y * 15 + phase) + 210 * cos(y * 40 - x * 18 - phase) + 130 * sin(x * 67 + y * 49 + phase) + 95 * cos(y * 109 - x * 59)
	return max(1, round(clamp(coast_distance / 2.35, 0, 1) * max(180, hills) + min(215, 48 * coast_distance)))

/proc/cyberpunk_overmap_is_hub(sx, sy)
	return sx == CYBERPUNK_OVERMAP_MINE && sy == -CYBERPUNK_OVERMAP_MINE

/proc/cyberpunk_overmap_local_road(mask, dx, dy, half_width)
	if(abs(dx) <= half_width && (abs(dy) <= half_width || (mask & (dy > 0 ? NORTH : SOUTH))))
		return TRUE
	return abs(dy) <= half_width && (mask & (dx > 0 ? EAST : WEST))

/// Avoid the surf and leave space on either side of the wheel tracks.
/proc/cyberpunk_overmap_land_edge(x, y, direction)
	var/delta_x = (direction == EAST) - (direction == WEST)
	var/delta_y = (direction == NORTH) - (direction == SOUTH)
	if(!cyberpunk_overmap_in_bounds(x + delta_x, y + delta_y))
		return FALSE
	for(var/sample in 0 to 16)
		if(cyberpunk_overmap_elevation(x + delta_x * sample / 16, y + delta_y * sample / 16) < 68)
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

/proc/cyberpunk_overmap_terrain(elevation)
	if(elevation >= 1120)
		return 1
	if(elevation >= 640)
		return 2
	return 3

/proc/cyberpunk_overmap_sector_name(x, y, elevation, medium)
	if(!x && !y)
		return "Брайт Сити"
	if(cyberpunk_overmap_is_hub(x, y))
		return "Съезд к Хабу"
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

/// The board is a shared physical reservation. GPS and movement use the same coordinates.
/datum/turf_reservation/cyberpunk_overmap
	incremental_turf_initialization = TRUE

/area/cyberpunk/world_map
	parent_type = /area/cyberpunk/overmap_surface
	name = "Пустоши · овермапа"

/turf/open/indestructible/cyberpunk_trail
	name = "пустоши"
	desc = "Здесь можно разбить лагерь и войти в зону."
	slowdown = 3
	planetary_atmos = TRUE
	initial_gas_mix = OPENTURF_DEFAULT_ATMOS

/turf/open/indestructible/cyberpunk_trail/road
	name = "загородная трасса"
	slowdown = 1

/turf/open/indestructible/cyberpunk_trail/road/track
	name = "грунтовая дорога"
	slowdown = 2

/turf/open/misc/dirt/jungle/cyberpunk_track
	name = "грунтовая дорога"

/turf/closed/indestructible/cyberpunk_world_edge
	name = "граница региона"
	icon = 'icons/turf/floors.dmi'
	icon_state = "dirt"
	color = "#342c39"

/obj/effect/cyberpunk_world_marker
	name = "ориентир"
	icon = CYBERPUNK_LANDMARK_ICONS
	pixel_x = -16
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_NORMAL_TURF_LAYER

/obj/effect/cyberpunk_world_marker/Initialize(mapload)
	. = ..()
	var/datum/cyberpunk_world_map/board = GLOB.cyberpunk_world_map
	if(board)
		board.markers += src
		if(board.markers_at_night)
			icon = CYBERPUNK_LANDMARK_NIGHT_ICONS

/obj/effect/cyberpunk_world_marker/Destroy()
	GLOB.cyberpunk_world_map?.markers?.Remove(src)
	return ..()

/obj/effect/cyberpunk_world_marker/camp
	name = "полевой лагерь"
	icon_state = "camp"
	var/covering_markers = 0
	/// One marker per loading sector, shared by all pending entry actions.
	var/list/waiters = list()

#define CYBERPUNK_BEACH_BAND 4

/// The first three bands are water. Sample once per vertex, shared by up to four tiles.
/proc/cyberpunk_overmap_band(height)
	if(height <= -140)
		return 1
	if(height <= -22)
		return 2
	if(height <= 0)
		return 3
	if(height < 68)
		return CYBERPUNK_BEACH_BAND
	if(height < 360)
		return 5
	if(height < 640)
		return 6
	if(height < 930)
		return 7
	if(height < 1120)
		return 8
	return 9

/// Cross a contour at the same place on both sides of each shared edge.
/// A steep coast can cross several bands on one tile. Keep the surf on top.
/proc/cyberpunk_overmap_ground(nw, ne, se, sw, variant, dry)
	var/static/list/textures = list("deep", "sea", "surf", "beach", "low", "steppe", "plateau", "ridge", "high")
	var/lowest = min(nw, ne, se, sw)
	var/highest = max(nw, ne, se, sw)
	if(lowest == highest)
		return "[textures[lowest]][variant]"
	var/ground = "[textures[lowest]]1"
	var/foam
	for(var/band in lowest + 1 to highest)
		var/mask = (nw >= band) | ((ne >= band) << 1) | ((se >= band) << 2) | ((sw >= band) << 3)
		ground += "|[textures[band]]_[mask]"
		if(band == CYBERPUNK_BEACH_BAND)
			foam = "|coast[mask][dry ? "b" : "a"]"
	return "[ground][foam]"

/proc/cyberpunk_overmap_relief(height, variant)
	if(height < 180)
		return null
	if(height < 360)
		return "hill1"
	if(height < 640)
		return "hill2"
	if(height < 860)
		return "hill3"
	if(height < 1120)
		return variant == 1 ? "peak1" : "peak2"
	return variant == 1 ? "peak3" : "peak4"

/// One flattened icon per combination for the entire round. Terrain is never an obstacle.
/proc/cyberpunk_overmap_art(ground, feature)
	var/static/list/tiles = list()
	var/key = "[ground]:[feature]"
	if(tiles[key])
		return tiles[key]
	var/list/layers = splittext(ground, "|")
	var/icon/art = icon(CYBERPUNK_WORLD_ICONS, layers[1])
	for(var/index in 2 to length(layers))
		art.Blend(icon(CYBERPUNK_WORLD_ICONS, layers[index]), ICON_OVERLAY)
	if(feature)
		art.Blend(icon(CYBERPUNK_WORLD_ICONS, feature), ICON_OVERLAY)
	tiles[key] = art
	return art

#define CYBERPUNK_SLOPE_ICONS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/overmap_cliffs.dmi'

/obj/effect/cyberpunk_ramp
	name = "горная рампа"
	desc = "Пологий участок склона. Здесь можно пройти пешком или проехать на машине в обе стороны."
	icon = CYBERPUNK_SLOPE_ICONS
	icon_state = "ramp1-2-0"
	blocks_emissive = EMISSIVE_BLOCK_NONE
	layer = ABOVE_NORMAL_TURF_LAYER
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/cyberpunk_ramp/Initialize(mapload, facing = SOUTH, altitude = 1, ends = 0)
	. = ..()
	var/suffix = "[altitude]-[facing]-[ends]"
	if(istype(loc, /turf/open/indestructible/cyberpunk_trail/road) || istype(loc, /turf/open/floor/asphalt) || istype(loc, /turf/open/misc/dirt/jungle/cyberpunk_track))
		icon_state = "grade[suffix]"
		return
	icon_state = "ramp[suffix]"
	// Fade the loose gravel onto the lower ground without placing another object.
	var/mutable_appearance/apron = mutable_appearance(icon, "apron[suffix]")
	apron.pixel_x = ((facing == EAST) - (facing == WEST)) * ICON_SIZE_X
	apron.pixel_y = ((facing == NORTH) - (facing == SOUTH)) * ICON_SIZE_Y
	add_overlay(apron)

/obj/structure/cyberpunk_scarp
	name = "скальный уступ"
	desc = "Машинам нужна рампа. Для подъёма или спуска встаньте у кромки и нажмите на неё пустой рукой. Нужно суммарно два уровня атлетики и акробатики."
	icon = CYBERPUNK_SLOPE_ICONS
	icon_state = "ledge1-2"
	blocks_emissive = EMISSIVE_BLOCK_NONE
	layer = ABOVE_NORMAL_TURF_LAYER
	anchored = TRUE
	density = TRUE
	flags_1 = ON_BORDER_1
	resistance_flags = INDESTRUCTIBLE
	move_resist = INFINITY
	pass_flags_self = NONE
	var/tmp/mob/living/crossing

/obj/structure/cyberpunk_scarp/Initialize(mapload, facing = SOUTH, altitude = 1)
	. = ..()
	setDir(facing)
	var/roadside = istype(loc, /turf/open/indestructible/cyberpunk_trail/road) || istype(loc, /turf/open/floor/asphalt) || istype(loc, /turf/open/misc/dirt/jungle/cyberpunk_track)
	icon_state = "[roadside ? "shoulder" : "ledge"][altitude]-[facing]"
	// Keep BYOND bounds tile-aligned. Sub-tile bounds can disable gliding world-wide
	// in LEGACY_MOVEMENT_MODE. Only the vehicle collision check needs a thin edge.
	var/static/list/loc_connections = list(COMSIG_ATOM_EXIT = PROC_REF(on_exit))
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/structure/cyberpunk_scarp/CanPass(atom/movable/mover, border_dir)
	return !(dir & border_dir) || crossing == mover || (mover.movement_type & (PHASING|MOVETYPES_NOT_TOUCHING_GROUND))

/obj/structure/cyberpunk_scarp/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return !(dir & to_dir)

/obj/structure/cyberpunk_scarp/proc/on_exit(datum/source, atom/movable/leaving, direction)
	SIGNAL_HANDLER
	if(leaving == src || CanPass(leaving, direction))
		return
	leaving.Bump(src)
	return COMPONENT_ATOM_BLOCK_EXIT

/obj/structure/cyberpunk_scarp/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || !istype(user))
		return
	return climb(user)

/obj/structure/cyberpunk_scarp/proc/can_climb(mob/living/user)
	if(QDELETED(user) || user.stat != CONSCIOUS || user.incapacitated || !isturf(user.loc) || user.buckled || user.has_buckled_mobs() || user.pulling || user.pulledby)
		return FALSE
	if(!(user.mobility_flags & MOBILITY_MOVE) || !(user.mobility_flags & MOBILITY_USE))
		return FALSE
	return user.get_character_skill_level(SKILL_ATHLETICS) + user.get_character_skill_level(SKILL_ACROBATICS) >= 2

/obj/structure/cyberpunk_scarp/proc/climb(mob/living/user)
	var/turf/from = user.loc
	var/turf/foot = get_step(src, dir)
	if(!foot || (from != loc && from != foot))
		user.balloon_alert(user, "встаньте у кромки")
		return FALSE
	if(!can_climb(user))
		user.balloon_alert(user, "нужны свободные руки и атлетика + акробатика ≥ 2")
		return FALSE
	var/turf/target = from == foot ? loc : foot
	var/duration = user.get_cyberpunk_acrobatics_climb_duration(3 SECONDS, changing_floor = TRUE)
	if(duration && !do_after(user, duration, target = src, stamina_cost_per_second = 0, interaction_key = "cyberpunk_rock_climb"))
		return FALSE
	if(QDELETED(src) || !can_climb(user) || user.loc != from || crossing || target.density)
		return FALSE
	var/cost = max(6, 18 - 2 * user.get_character_skill_level(SKILL_ATHLETICS))
	if(!user.spend_stamina(cost, "vertical_movement"))
		user.balloon_alert(user, "мало выносливости")
		return FALSE
	// Exempt only this person, on this edge, during one ordinary movement check.
	crossing = user
	var/moved = user.Move(target, get_dir(from, target))
	crossing = null
	if(moved)
		user.apply_cyberpunk_acrobatics_speed_bonus()
	return moved

/// Jumps use forceMove after testing the flight path. Check both faces of each step,
/// including a drop from the starting tile, before testing ordinary jumpable objects.
/proc/cyberpunk_crosses_scarp(turf/from, turf/destination)
	var/facing = get_dir(from, destination)
	for(var/obj/structure/cyberpunk_scarp/edge in from)
		if(edge.dir & facing)
			return TRUE
	var/reverse = turn(facing, 180)
	for(var/obj/structure/cyberpunk_scarp/edge in destination)
		if(edge.dir & reverse)
			return TRUE
	return FALSE

#undef CYBERPUNK_SLOPE_ICONS

/datum/cyberpunk_world_map
	/// Cardinal exit masks keyed by sector, shared by GPS, the board and local maps.
	var/list/highways = list()
	var/list/trails = list()
	var/list/site_plan = list()
	var/list/site_sizes = list()
	/// Optional extra sites by sector, keyed by type with their planned size.
	var/list/secondary_sites = list()
	var/list/hidden_bunkers = list()
	var/list/tiers
	var/list/cliffs
	var/list/ramps
	var/datum/turf_reservation/reservation
	var/turf/origin
	var/list/chart
	var/list/departures = list()
	/// Physical landmarks only. GPS symbols and the sites inside sectors stay unchanged.
	var/list/markers = list()
	var/markers_at_night = FALSE
	var/ready = FALSE
	var/preparing = FALSE

/datum/cyberpunk_world_map/Destroy()
	if(GLOB.cyberpunk_world_map == src)
		GLOB.cyberpunk_world_map = null
	departures = null
	markers = null
	origin = null
	chart = null
	highways = null
	trails = null
	site_plan = null
	site_sizes = null
	secondary_sites = null
	hidden_bunkers = null
	tiers = null
	cliffs = null
	ramps = null
	QDEL_NULL(reservation)
	return ..()

/datum/cyberpunk_world_map/proc/set_marker_night(night)
	if(markers_at_night == night)
		return
	markers_at_night = night
	var/marker_icon = night ? CYBERPUNK_LANDMARK_NIGHT_ICONS : CYBERPUNK_LANDMARK_ICONS
	for(var/obj/effect/cyberpunk_world_marker/marker as anything in markers)
		marker.icon = marker_icon

/datum/cyberpunk_world_map/proc/tile_at(sx, sy, dx = 2, dy = 2)
	if(!origin || !cyberpunk_overmap_in_bounds(sx, sy) || dx < 0 || dy < 0 || dx >= CYBERPUNK_WORLD_CELL || dy >= CYBERPUNK_WORLD_CELL)
		return null
	return locate(origin.x + (sx - CYBERPUNK_WORLD_WEST) * CYBERPUNK_WORLD_CELL + dx, origin.y + (sy + CYBERPUNK_WORLD_RADIUS) * CYBERPUNK_WORLD_CELL + dy, origin.z)

/datum/cyberpunk_world_map/proc/coordinates(turf/tile)
	if(!origin || !tile || tile.z != origin.z)
		return null
	var/dx = tile.x - origin.x
	var/dy = tile.y - origin.y
	if(dx < 0 || dy < 0 || dx >= CYBERPUNK_WORLD_WIDTH || dy >= CYBERPUNK_WORLD_WIDTH)
		return null
	return list(
		"x" = round(dx / CYBERPUNK_WORLD_CELL) + CYBERPUNK_WORLD_WEST,
		"y" = round(dy / CYBERPUNK_WORLD_CELL) - CYBERPUNK_WORLD_RADIUS,
		"dx" = dx % CYBERPUNK_WORLD_CELL,
		"dy" = dy % CYBERPUNK_WORLD_CELL,
	)

/// Altitude is discrete for movement. Every entry is one physical tile, in GPS order (north first).
/// Only a higher tile owns an edge. Its lower neighbour remains usable up to that edge.
#define CYBERPUNK_TERRACE_SIDE (2 * (2 * CYBERPUNK_WORLD_RADIUS + 1))
#define CYBERPUNK_TERRACE_START(BAND) (round((BAND) * CYBERPUNK_WORLD_CELL / 2))
#define CYBERPUNK_HEIGHT_INDEX(COL, ROW) (1 + (COL) + (ROW) * CYBERPUNK_WORLD_WIDTH)

/datum/cyberpunk_world_map/proc/height_index(turf/tile)
	return CYBERPUNK_HEIGHT_INDEX(tile.x - origin.x, CYBERPUNK_WORLD_WIDTH - 1 - (tile.y - origin.y))

/datum/cyberpunk_world_map/proc/chart_tile(col, row)
	return locate(origin.x + col, origin.y + CYBERPUNK_WORLD_WIDTH - 1 - row, origin.z)

/// Join connected stretches of dry ground. This runs only during world generation.
/datum/cyberpunk_world_map/proc/merge_plateaus(list/parents, first, second)
	while(parents[first] != first)
		parents[first] = parents[parents[first]]
		first = parents[first]
	while(parents[second] != second)
		parents[second] = parents[parents[second]]
		second = parents[second]
	if(first == second)
		return FALSE
	parents[first] = second
	return TRUE

/// Two strips per sector (2 and 3 tiles) give every road cut enough width for a turning car.
/datum/cyberpunk_world_map/proc/build_terraces(list/heights)
	var/side = CYBERPUNK_TERRACE_SIDE
	var/list/levels = new/list(side * side)
	var/list/parents = new/list(side * side)
	var/list/shores = new/list(side * side)
	for(var/row in 0 to side - 1)
		for(var/col in 0 to side - 1)
			var/index = 1 + row * side + col
			var/total = 0
			var/count = 0
			var/dry = TRUE
			for(var/y_sample in CYBERPUNK_TERRACE_START(row) to CYBERPUNK_TERRACE_START(row + 1) - 1)
				for(var/x_sample in CYBERPUNK_TERRACE_START(col) to CYBERPUNK_TERRACE_START(col + 1) - 1)
					var/height = heights[CYBERPUNK_HEIGHT_INDEX(x_sample, y_sample)]
					total += height
					count++
					if(height <= 0)
						dry = FALSE
			// Hand-mapped destinations have a shared landing, so each needs a single level.
			var/sx = round(col / 2) + CYBERPUNK_WORLD_WEST
			var/sy = CYBERPUNK_WORLD_RADIUS - round(row / 2)
			var/mean = total / count
			var/level = (mean >= 360) + (mean >= 680) + (mean >= 1120)
			if(!dry)
				shores[index] = TRUE
				level = 0
			else if(!sx && !sy)
				level = 0
			else if(sx == CYBERPUNK_OVERMAP_MINE && sy == CYBERPUNK_OVERMAP_MINE && GLOB.cyberpunk_overmap_starlight_mine)
				level = 2
			levels[index] = level
			parents[index] = index
		CHECK_TICK

	// Leave beaches flat. Limit jumps between adjacent terraces to one step.
	for(var/index in 1 to length(shores))
		if(!shores[index])
			continue
		if(index > side)
			levels[index - side] = 0
		if(index <= side * (side - 1))
			levels[index + side] = 0
		if((index - 1) % side)
			levels[index - 1] = 0
		if(index % side)
			levels[index + 1] = 0
	if(GLOB.cyberpunk_overmap_starlight_mine)
		// Keep the entire mapped mine on the same terrace even in a low valley.
		var/mine_left = 2 * (CYBERPUNK_OVERMAP_MINE - CYBERPUNK_WORLD_WEST)
		var/mine_top = 2 * (CYBERPUNK_WORLD_RADIUS - CYBERPUNK_OVERMAP_MINE)
		for(var/row in mine_top - 1 to mine_top + 2)
			for(var/col in mine_left - 1 to mine_left + 2)
				var/index = 1 + row * side + col
				levels[index] = max(1, levels[index])
	for(var/sweep in 1 to 2)
		for(var/index in 1 to length(levels))
			if(index % side)
				levels[index] = min(levels[index], levels[index + 1] + 1)
				levels[index + 1] = min(levels[index + 1], levels[index] + 1)
			if(index + side <= length(levels))
				levels[index] = min(levels[index], levels[index + side] + 1)
				levels[index + side] = min(levels[index + side], levels[index] + 1)
		CHECK_TICK

	tiers = new/list(length(heights))
	cliffs = new/list(length(heights))
	ramps = new/list(length(heights))
	var/list/cuts = list()
	for(var/row in 0 to side - 1)
		for(var/col in 0 to side - 1)
			var/index = 1 + col + row * side
			var/left = CYBERPUNK_TERRACE_START(col)
			var/top = CYBERPUNK_TERRACE_START(row)
			var/right = CYBERPUNK_TERRACE_START(col + 1) - 1
			var/bottom = CYBERPUNK_TERRACE_START(row + 1) - 1
			for(var/y_sample in top to bottom)
				for(var/x_sample in left to right)
					tiers[CYBERPUNK_HEIGHT_INDEX(x_sample, y_sample)] = levels[index]
			for(var/delta in list(1, side))
				var/horizontal = delta == 1
				if(horizontal ? (col == side - 1) : (row == side - 1))
					continue
				var/other = index + delta
				if(levels[index] == levels[other])
					if(!shores[index] && !shores[other])
						merge_plateaus(parents, index, other)
					continue
				var/first_high = levels[index] > levels[other]
				var/facing = horizontal ? (first_high ? EAST : WEST) : (first_high ? SOUTH : NORTH)
				var/x_start = horizontal ? right : left
				var/y_start = horizontal ? top : bottom
				var/span = horizontal ? bottom - top + 1 : right - left + 1
				var/road = FALSE
				for(var/offset in 0 to span - 1)
					var/turf/near = chart_tile(x_start + (horizontal ? 0 : offset), y_start + (horizontal ? offset : 0))
					if(istype(near, /turf/open/indestructible/cyberpunk_trail/road) && istype(get_step(near, horizontal ? EAST : SOUTH), /turf/open/indestructible/cyberpunk_trail/road))
						road = TRUE
						break
				if(road)
					merge_plateaus(parents, index, other)
				if(!first_high)
					x_start += horizontal
					y_start += !horizontal
				cuts += list(list(
					"first" = index, "second" = other, "facing" = facing,
					"x" = x_start, "y" = y_start, "span" = span, "road" = road,
				))
		CHECK_TICK
	// Open mandatory highways first, then connect isolated plateaus and add occasional alternate routes.
	shuffle_inplace(cuts)
	var/list/open_tiles = list()
	for(var/list/cut as anything in cuts)
		var/is_pass = cut["road"] || merge_plateaus(parents, cut["first"], cut["second"]) || prob(9)
		var/facing = cut["facing"]
		for(var/offset in 0 to cut["span"] - 1)
			var/col = cut["x"] + ((facing & (NORTH|SOUTH)) ? offset : 0)
			var/row = cut["y"] + ((facing & (EAST|WEST)) ? offset : 0)
			var/index = CYBERPUNK_HEIGHT_INDEX(col, row)
			if(is_pass)
				ramps[index] |= facing
				open_tiles[chart_tile(col, row)] = index
			else
				cliffs[index] |= facing
				place_slope(chart_tile(col, row), index, facing, FALSE)
		CHECK_TICK
	for(var/turf/tile as anything in open_tiles)
		var/index = open_tiles[tile]
		for(var/facing in GLOB.cardinals)
			if(ramps[index] & facing)
				place_slope(tile, index, facing, TRUE, ramp_ends(index, facing))
		CHECK_TICK

/// Only the outside edges of a pass have rocky shoulders, even across a sector seam.
/datum/cyberpunk_world_map/proc/ramp_ends(index, facing)
	var/across = facing & (NORTH|SOUTH)
	var/stride = across ? 1 : CYBERPUNK_WORLD_WIDTH
	var/left = across ? !((index - 1) % CYBERPUNK_WORLD_WIDTH) : index <= stride
	var/right = across ? !(index % CYBERPUNK_WORLD_WIDTH) : index > length(ramps) - stride
	var/ends = NONE
	if(left || !(ramps[index - stride] & facing))
		ends |= 1
	if(right || !(ramps[index + stride] & facing))
		ends |= 2
	return ends

/datum/cyberpunk_world_map/proc/place_slope(turf/plot, index, facing, is_pass, ends = 0)
	if(is_pass)
		new /obj/effect/cyberpunk_ramp(plot, facing, tiers[index], ends)
	else
		new /obj/structure/cyberpunk_scarp(plot, facing, tiers[index])

/// A local 20x20 patch inherits the exact borders of its world tile. External borders
/// are crossed only after returning to that same world tile, never in the reservation.
/datum/cyberpunk_world_map/proc/project_terraces(datum/cyberpunk_overmap_sector/sector)
	if(!ready)
		return
	for(var/dx in 0 to CYBERPUNK_WORLD_CELL - 1)
		for(var/dy in 0 to CYBERPUNK_WORLD_CELL - 1)
			var/index = height_index(tile_at(sector.sector_x, sector.sector_y, dx, dy))
			var/edges = cliffs[index] | ramps[index]
			if(!edges)
				continue
			for(var/facing in GLOB.cardinals)
				if(!(edges & facing))
					continue
				if((facing == NORTH && dy == CYBERPUNK_WORLD_CELL - 1) || (facing == SOUTH && !dy) || (facing == EAST && dx == CYBERPUNK_WORLD_CELL - 1) || (facing == WEST && !dx))
					continue
				var/along_y = facing & (EAST|WEST)
				var/is_pass = ramps[index] & facing
				var/ends = is_pass ? ramp_ends(index, facing) : NONE
				for(var/offset in 1 to CYBERPUNK_WORLD_STRIDE)
					var/local_x = dx * CYBERPUNK_WORLD_STRIDE + (along_y ? (facing == EAST ? CYBERPUNK_WORLD_STRIDE : 1) : offset)
					var/local_y = dy * CYBERPUNK_WORLD_STRIDE + (along_y ? offset : (facing == NORTH ? CYBERPUNK_WORLD_STRIDE : 1))
					var/across = along_y ? CYBERPUNK_WORLD_STRIDE + 1 - offset : offset
					var/cap = across == 1 ? 1 : (across == CYBERPUNK_WORLD_STRIDE ? 2 : 0)
					place_slope(sector.local_turf(local_x, local_y), index, facing, is_pass, ends & cap)
				CHECK_TICK

#undef CYBERPUNK_HEIGHT_INDEX
#undef CYBERPUNK_TERRACE_START
#undef CYBERPUNK_TERRACE_SIDE

/// If the arrival tile is occupied, never teleport to the other side of a cliff.
/// The bounded flood runs only on fallback (at most the 25 tiles in this sector).
/datum/cyberpunk_world_map/proc/landing_region(turf/start, turf/center, require_land)
	var/list/seen = list()
	seen[start] = TRUE
	var/list/queue = list(start)
	var/cursor = 1
	while(cursor <= length(queue))
		var/turf/here = queue[cursor++]
		for(var/facing in GLOB.cardinals)
			var/turf/next = get_step(here, facing)
			if(!next || seen[next] || get_dist(next, center) > 2 || next.density)
				continue
			// A corner exit can point offshore. Reach the nearest beach, then stay on land.
			if(require_land && istype(next, /turf/open/water) && !istype(here, /turf/open/water))
				continue
			if(tiers[height_index(here)] != tiers[height_index(next)])
				continue
			seen[next] = TRUE
			queue += next
	return seen

/// Only these landmarks accept field transmitters. Forgotten entrances are separate scenery.
/proc/cyberpunk_overmap_sites()
	var/static/list/sites = list(
		"ore" = "Рудная россыпь",
		"garage" = "Старая ремонтная стоянка",
		"lighthouse" = "Островной маяк",
		"nomads" = "Лагерь кочевников",
		"clinic" = "Заброшенный медпункт",
		"scrap" = "Свалка электроники",
		"relay" = "Полевой ретранслятор",
		"convoy" = "Разбитый конвой",
		"lab" = "Подпольная лаборатория",
		"slime_farm" = "Загородная слизнеферма",
		"fuel" = "Придорожная АЗС",
		"warehouse" = "Корпоративный склад",
		"gang" = "Логово банды",
		"farm" = "Заброшенная ферма",
		"avi" = "Упавший АВИ",
	)
	return sites

/// Server-only assignment. No local reservations, NPCs or loot until a player visits.
/// Deal each roadside type once before repeats. The rare wrecks and lairs stay off the roads.
/datum/cyberpunk_world_map/proc/plan_sites(list/cells)
	var/list/road_types = list("nomads", "clinic", "scrap", "relay", "convoy", "fuel", "warehouse", "farm", "garage")
	var/list/road_bag = shuffle(road_types)
	var/list/wild = list()
	var/list/inland = list()
	for(var/list/cell as anything in cells)
		var/sx = cell["x"]
		var/sy = cell["y"]
		if(cell["city"] || cell["hub"] || (sx == CYBERPUNK_OVERMAP_MINE && sy == CYBERPUNK_OVERMAP_MINE) || cell["height"] <= 0)
			continue
		var/key = "[sx],[sy]"
		if(sx == -2 && sy == 2)
			site_plan[key] = "lighthouse"
			continue
		if(!cell["roads"] && (cell["trails"] in GLOB.cardinals))
			if(!length(road_bag))
				road_bag = shuffle(road_types)
			site_plan[key] = popleft(road_bag)
			continue
		// Common scavenging sites offer small amounts of salvage outside the main destinations.
		var/height = cell["height"]
		if(height >= 930)
			site_plan[key] = pick("ore", "ore", "ore", "scrap")
		else if(height >= 360)
			site_plan[key] = pick("ore", "scrap", "garage")
		else
			site_plan[key] = pick("garage", "garage", "scrap", "ore")
		if(!cell["roads"] && !cell["trails"] && cell["biome"] != "coast")
			wild += key
			if(sx >= CYBERPUNK_OVERMAP_MINE)
				inland += key
	// One of each size on dry, roadless mainland. Remove these plots from both
	// the rare-site deal and the hidden bunker lottery before either is run.
	for(var/index in 1 to min(3, length(inland)))
		var/key = pick_n_take(inland)
		wild -= key
		site_plan[key] = "slime_farm"
	shuffle_inplace(wild)
	for(var/rare in list("lab", "avi", "gang", "clinic", "relay", "convoy", "warehouse", "farm", "ore", "garage"))
		for(var/count in 1 to rand(1, 3))
			if(!length(wild))
				break
			site_plan[popleft(wild)] = rare
	// Shuffle independently per type. Three occurrences guarantee all three sizes.
	// Keep sizes off the public chart and roll contents separately on first visit.
	var/list/size_bags = list()
	for(var/key in site_plan)
		var/site_id = site_plan[key]
		var/list/bag = size_bags[site_id]
		if(!length(bag))
			bag = shuffle(list(1, 2, 3))
			size_bags[site_id] = bag
		site_sizes[key] = popleft(bag)
		// 16% pairs, 4% triples. Keep the island unique and the extra sites
		// unstaffed. Only the primary destination can claim the road end.
		if(site_id == "lighthouse" || !prob(20))
			continue
		var/list/options = list("ore", "garage", "scrap", "relay", "farm", "convoy") - site_id
		var/list/extras = list()
		var/count = prob(20) ? 2 : 1
		for(var/index in 1 to count)
			extras[pick_n_take(options)] = rand(1, 3)
		secondary_sites[key] = extras
	// Separate roll, separate tile. Even a discovered surface site cannot reveal the bunker.
	var/remaining = min(length(wild), rand(4, 7))
	for(var/index in 1 to remaining)
		hidden_bunkers[wild[index]] = rand(1, 3)

/// Plan the road network once on the 17x17 sector grid, before any local maps load.
/// The asphalt runs east to the junction, then north to the mine and south to the Hub.
/datum/cyberpunk_world_map/proc/plan_roads()
	var/list/parents = list()
	for(var/sx in 0 to CYBERPUNK_OVERMAP_MINE - 1)
		highways["[sx],0"] = sx ? (EAST|WEST) : EAST
		var/turf/road = tile_at(sx, 0)
		parents[road] = road
	for(var/sy in -CYBERPUNK_OVERMAP_MINE to CYBERPUNK_OVERMAP_MINE)
		var/exits = sy ? NONE : WEST
		if(sy < CYBERPUNK_OVERMAP_MINE)
			exits |= NORTH
		if(sy > -CYBERPUNK_OVERMAP_MINE)
			exits |= SOUTH
		highways["[CYBERPUNK_OVERMAP_MINE],[sy]"] = exits
		var/turf/road = tile_at(CYBERPUNK_OVERMAP_MINE, sy)
		parents[road] = road

	// Multi-source BFS. Only keep branches to a few well-spaced sites.
	// Use the original reservation turfs as temporary keys before ChangeTurf.
	var/list/candidates = list()
	var/cursor = 1
	while(cursor <= length(parents))
		var/turf/here = parents[cursor++]
		var/list/pos = coordinates(here)
		var/sx = pos["x"]
		var/sy = pos["y"]
		if((!sx && !sy) || (sx == CYBERPUNK_OVERMAP_MINE && abs(sy) == CYBERPUNK_OVERMAP_MINE))
			continue
		for(var/facing in shuffle(GLOB.cardinals))
			var/turf/next = tile_at(sx + (facing == EAST) - (facing == WEST), sy + (facing == NORTH) - (facing == SOUTH))
			if(!next || parents[next] || !cyberpunk_overmap_land_edge(sx, sy, facing))
				continue
			parents[next] = here
			if(parents[here] != here)
				candidates += next
		CHECK_TICK

	shuffle_inplace(candidates)
	var/list/destinations = list()
	var/list/branches = list()
	for(var/turf/site as anything in candidates)
		if(length(destinations) >= 12)
			break
		if(branches[site])
			continue
		var/close = FALSE
		for(var/turf/other as anything in destinations)
			if(get_dist(site, other) < 3 * CYBERPUNK_WORLD_CELL)
				close = TRUE
				break
		if(close)
			continue
		var/turf/current = site
		var/list/route = list()
		// Avoid converting another destination into a through road.
		while(parents[current] != current && !branches[current])
			route += current
			current = parents[current]
		if(current in destinations)
			continue
		destinations += site
		for(var/turf/path_tile as anything in route)
			var/turf/previous = parents[path_tile]
			var/facing = get_dir(path_tile, previous)
			branches[path_tile] |= facing
			branches[previous] |= turn(facing, 180)
		CHECK_TICK
	for(var/turf/site as anything in branches)
		var/list/position = coordinates(site)
		trails["[position["x"]],[position["y"]]"] = branches[site]

/// A sector exit renders two straight tiles and joins the other exits at the center.
/proc/cyberpunk_overmap_lane(mask, dx, dy)
	if(!mask)
		return NONE
	if(dx == 2)
		if(dy == 2)
			return mask
		return (mask & (dy > 2 ? NORTH : SOUTH)) ? (NORTH|SOUTH) : NONE
	if(dy == 2 && (mask & (dx > 2 ? EAST : WEST)))
		return EAST|WEST
	return NONE

/// Baked scenery only. This never consults site_plan, so it cannot give away an undiscovered site.
/proc/cyberpunk_overmap_scenery(roads, tracks, dx, dy, height, variant)
	// Align power pylons along one shoulder on long straight runs.
	var/along_x = dx == 2 || (roads & (dx < 2 ? WEST : EAST))
	var/along_y = dy == 2 || (roads & (dy < 2 ? SOUTH : NORTH))
	if(roads && ((dx == 3 && dy == 2 && (roads & (NORTH|SOUTH))) || (dy == 1 && dx == 2 && (roads & (EAST|WEST)))))
		return "pylon"
	if(roads && ((abs(dx - 2) == 1 && along_y) || (abs(dy - 2) == 1 && along_x)))
		// At most one ad per sector. Keep the rest of the shoulder sparsely littered.
		if(dx == 3 && dy == 3 && prob(65))
			return pick("billboard", "billboard_blue", "billboard_red")
		if(prob(12))
			return pick("car_wreck", "overpass", "pipe_ruin", "dry_scrub")
	else if(tracks && abs(dx - 2) + abs(dy - 2) == 2 && prob(9))
		return pick("car_wreck", "oil_spill", "dry_scrub", "pipe_ruin")
	if(prob(height >= 860 ? 17 : 6))
		return cyberpunk_overmap_relief(height, variant)
	if(prob(height >= 860 ? 2 : 5))
		return pick("dry_scrub", "dry_scrub", "dry_scrub", "oil_spill", "pipe_ruin", "windmill")
	return null

/datum/cyberpunk_world_map/proc/prepare()
	if(ready || preparing)
		return
	preparing = TRUE
	reservation = SSmapping.request_turf_block_reservation(CYBERPUNK_WORLD_WIDTH + 2, CYBERPUNK_WORLD_WIDTH + 2, reservation_type = /datum/turf_reservation/cyberpunk_overmap)
	if(!reservation)
		preparing = FALSE
		return
	var/area/region = GLOB.areas_by_type[/area/cyberpunk/world_map] || new /area/cyberpunk/world_map
	var/turf/corner = reservation.bottom_left_turfs[1]
	origin = locate(corner.x + 1, corner.y + 1, corner.z)
	for(var/turf/tile as anything in reservation.reserved_turfs)
		if(tile.x == corner.x || tile.y == corner.y || tile.x > corner.x + CYBERPUNK_WORLD_WIDTH || tile.y > corner.y + CYBERPUNK_WORLD_WIDTH)
			tile.change_area(get_area(tile), region)
			tile.ChangeTurf(/turf/closed/indestructible/cyberpunk_world_edge, /turf/closed/indestructible/cyberpunk_world_edge)
		CHECK_TICK
	plan_roads()
	// Sample each vertex once, including the shared edges of the 5x5 sectors.
	var/stride = CYBERPUNK_WORLD_WIDTH + 1
	var/list/bands = new/list(stride * stride)
	for(var/row in 0 to CYBERPUNK_WORLD_WIDTH)
		for(var/col in 0 to CYBERPUNK_WORLD_WIDTH)
			var/vertex_height = cyberpunk_overmap_elevation(col / CYBERPUNK_WORLD_CELL + CYBERPUNK_WORLD_WEST - 0.5, row / CYBERPUNK_WORLD_CELL - CYBERPUNK_WORLD_RADIUS - 0.5)
			bands[1 + row * stride + col] = cyberpunk_overmap_band(vertex_height)
		CHECK_TICK
	var/list/heights = new/list(CYBERPUNK_WORLD_WIDTH * CYBERPUNK_WORLD_WIDTH)
	var/list/relief_sites = list()
	var/list/cells = list()
	for(var/sy in CYBERPUNK_WORLD_RADIUS to -CYBERPUNK_WORLD_RADIUS step -1)
		for(var/sx in CYBERPUNK_WORLD_WEST to CYBERPUNK_WORLD_EAST)
			var/height = cyberpunk_overmap_elevation(sx, sy)
			var/medium = cyberpunk_overmap_medium(sx, sy, height)
			var/biome = medium == "land" ? (height < 640 ? "low" : (height < 1120 ? "plateau" : "high")) : medium
			var/roads = highways["[sx],[sy]"] || NONE
			var/tracks = trails["[sx],[sy]"] || NONE
			var/hub = cyberpunk_overmap_is_hub(sx, sy)
			var/city = !sx && !sy
			var/mine = sx == CYBERPUNK_OVERMAP_MINE && sy == CYBERPUNK_OVERMAP_MINE && GLOB.cyberpunk_overmap_starlight_mine
			var/title = mine ? "Шахта Старлайт" : cyberpunk_overmap_sector_name(sx, sy, height, medium)
			cells += list(list("x" = sx, "y" = sy, "name" = title, "biome" = biome, "height" = height, "roads" = roads, "trails" = tracks, "hub" = hub, "city" = city, "mine" = !!mine, "relief" = cyberpunk_overmap_relief(height, 1)))
			for(var/dx in 0 to CYBERPUNK_WORLD_CELL - 1)
				for(var/dy in 0 to CYBERPUNK_WORLD_CELL - 1)
					var/turf/tile = tile_at(sx, sy, dx, dy)
					var/lane = cyberpunk_overmap_lane(roads, dx, dy)
					var/track = cyberpunk_overmap_lane(tracks, dx, dy)
					var/col = tile.x - origin.x
					var/row = tile.y - origin.y
					var/sw = 1 + row * stride + col
					var/northwest = bands[sw + stride]
					var/northeast = bands[sw + stride + 1]
					var/southeast = bands[sw + 1]
					var/southwest = bands[sw]
					var/tile_height = cyberpunk_overmap_elevation(sx + (dx - 2) / CYBERPUNK_WORLD_CELL, sy + (dy - 2) / CYBERPUNK_WORLD_CELL)
					// The GPS reads the same elevation samples, north first.
					heights[1 + (CYBERPUNK_WORLD_WIDTH - 1 - row) * CYBERPUNK_WORLD_WIDTH + col] = tile_height
					var/turf_type = /turf/open/indestructible/cyberpunk_trail
					if(lane)
						turf_type = /turf/open/indestructible/cyberpunk_trail/road
					else if(track)
						turf_type = /turf/open/indestructible/cyberpunk_trail/road/track
					else if(tile_height <= 0)
						turf_type = /turf/open/water/deep_beach/cyberpunk_overmap
					var/variant = rand(1, 3)
					var/ground = cyberpunk_overmap_ground(northwest, northeast, southeast, southwest, variant, tile_height > 0)
					var/feature
					if(track)
						ground += "|track[track]"
					if(lane)
						feature = "road[lane]"
					else if(!track && tile_height > 0 && min(northwest, northeast, southeast, southwest) >= CYBERPUNK_BEACH_BAND)
						// Reserve the full skyline, including its 64px overhang.
						if(!((city || mine || hub) && dx <= 2 && dy >= 3))
							feature = cyberpunk_overmap_scenery(roads, tracks, dx, dy, tile_height, variant)
					tile.change_area(get_area(tile), region)
					tile = tile.ChangeTurf(turf_type, turf_type)
					if(feature && !lane)
						relief_sites[tile] = list(ground, feature)
						feature = null
					tile.icon = cyberpunk_overmap_art(ground, feature)
					tile.icon_state = ""
					CHECK_TICK
			if(city || mine || hub)
				var/obj/effect/cyberpunk_world_marker/landmark = new(tile_at(sx, sy, 1, 3))
				// Keep the full 64px skyline clear of the northbound approach to the Hub.
				if(hub)
					landmark.pixel_x -= 16
				landmark.icon_state = city ? "city" : (hub ? "hub" : "mine")
				landmark.name = title

	plan_sites(cells)
	build_terraces(heights)
	// Keep silhouettes off the lip of a cliff or ramp.
	for(var/turf/site as anything in relief_sites)
		var/index = height_index(site)
		if(cliffs[index] || ramps[index])
			continue
		var/list/art = relief_sites[site]
		site.icon = cyberpunk_overmap_art(art[1], art[2])
	var/list/symbols = list()
	var/list/symbol_states = list("city", "mine", "hub", "hill1", "hill2", "hill3", "peak1", "peak2", "peak3", "peak4")
	for(var/site_id in cyberpunk_overmap_sites())
		symbol_states |= cyberpunk_overmap_site_symbol(site_id)
	for(var/state in symbol_states)
		symbols[state] = icon2base64(icon(CYBERPUNK_WORLD_ICONS, state))
	// Only send non-empty edge masks. The arrays for movement stay server-side.
	var/list/chart_cliffs = list()
	var/list/chart_ramps = list()
	for(var/index in 1 to length(heights))
		if(cliffs[index])
			chart_cliffs += list(list(index - 1, cliffs[index]))
		if(ramps[index])
			chart_ramps += list(list(index - 1, ramps[index]))
	chart = list(
		"cells" = cells, "side" = 2 * CYBERPUNK_WORLD_RADIUS + 1, "span" = CYBERPUNK_WORLD_CELL,
		"heights" = heights, "symbols" = symbols, "tiers" = tiers,
		"cliffs" = chart_cliffs, "ramps" = chart_ramps,
	)
	ready = TRUE
	preparing = FALSE

/datum/cyberpunk_world_map/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_world_map/ui_status(mob/user, datum/ui_state/state)
	if(!ready || !isliving(user) || !istype(get_area(user), /area/cyberpunk/world_map))
		return UI_CLOSE
	return ..()

/datum/cyberpunk_world_map/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkOvermap", "GPS · Пустоши")
		ui.open()

/datum/cyberpunk_world_map/ui_static_data(mob/user)
	return chart

/datum/cyberpunk_world_map/ui_data(mob/user)
	var/list/marks = list()
	for(var/key in GLOB.cyberpunk_overmap_sectors)
		var/datum/cyberpunk_overmap_sector/known = GLOB.cyberpunk_overmap_sectors[key]
		for(var/obj/structure/cyberpunk_overmap_poi/point as anything in known.pois)
			if(QDELETED(point) || QDELETED(point.beacon))
				continue
			var/list/position = coordinates(get_turf(point.beacon.marker))
			if(!position)
				continue
			if(!marks[key])
				marks[key] = list()
			marks[key] += list(list("name" = point.name, "symbol" = cyberpunk_overmap_site_symbol(point.world_icon), "dx" = position["dx"], "dy" = position["dy"]))
	var/obj/vehicle/sealed/car/carrier = user.loc
	return list("position" = coordinates(get_turf(user)), "marks" = marks, "transport" = istype(carrier) ? carrier.name : "Пешком")

/// Only a driver can take a car through a boundary. Passengers stay inside it.
/proc/cyberpunk_overmap_traveller(mob/living/user)
	if(QDELETED(user) || user.stat != CONSCIOUS || user.incapacitated)
		return null
	if(isturf(user.loc))
		return (!user.buckled && (user.mobility_flags & MOBILITY_MOVE)) ? user : null
	var/obj/vehicle/sealed/car/carrier = user.loc
	if(!istype(carrier) || !isturf(carrier.loc) || !carrier.is_driver(user) || !carrier.canmove || carrier.trailer)
		return null
	var/obj/vehicle/sealed/car/cyberpunk/auto = carrier
	if(istype(auto) && auto.fuel <= 0)
		return null
	return carrier

/// Check the rear of a coupled truck at the destination scale before moving either end.
/obj/vehicle/sealed/car/cyberpunk/proc/nomad_landing_clear(turf/front, list/sites)
	if(!towed_body)
		return TRUE
	var/on_board = istype(get_area(front), /area/cyberpunk/world_map)
	var/scale = on_board ? 0.45 : 1
	var/dx = -2 * scale * sin(cy_visual_current_rotation)
	var/dy = -2 * scale * cos(cy_visual_current_rotation)
	var/turf/rear = locate(front.x + round(dx + 0.5), front.y + round(dy + 0.5), front.z)
	if(!rear)
		return FALSE
	var/clearance = on_board ? 0 : 1
	for(var/obj/structure/cyberpunk_overmap_poi/site as anything in sites)
		if(!QDELETED(site) && get_dist(rear, site) <= site.site_radius + clearance)
			return FALSE
	var/datum/turf_reservation/zone = SSmapping.used_turfs[front]
	for(var/turf/tile as anything in RANGE_TURFS(clearance, rear))
		if(SSmapping.used_turfs[tile] != zone || get_area(tile) != get_area(front) || tile.density || is_space_or_openspace(tile) || istype(tile, /turf/open/water))
			return FALSE
		for(var/atom/movable/obstacle in tile)
			if(obstacle != src && obstacle != towed_body && (obstacle.density || ismob(obstacle)))
				return FALSE
	return TRUE

/// Movement key timestamps let us ignore repeats after "Stay" until a fresh press.
/client/var/cyberpunk_overmap_declined_at

/proc/cyberpunk_overmap_fresh_input(declined_at, list/keys_held, list/movement_keys)
	if(isnull(declined_at))
		return TRUE
	var/held = FALSE
	for(var/key in keys_held)
		if(!movement_keys[key])
			continue
		if(keys_held[key] > declined_at)
			return TRUE
		held = TRUE
	return !held

/proc/cyberpunk_overmap_try_map_edge(mob/living/user, direction, margin = 0, check_next_turf = TRUE)
	if(!user?.client || user.incapacitated)
		return FALSE
	var/turf/position = get_turf(user)
	if(!cyberpunk_overmap_at_map_edge(position, direction, margin))
		return FALSE
	var/atom/movable/mover = cyberpunk_overmap_traveller(user)
	if(!mover)
		user.balloon_alert(user, "проверьте транспорт и прицеп")
		return TRUE
	if(!cyberpunk_overmap_edge_is_clear(mover, position, direction, check_next_turf))
		return FALSE
	if(!GLOB.cyberpunk_world_map)
		GLOB.cyberpunk_world_map = new
	var/datum/cyberpunk_world_map/board = GLOB.cyberpunk_world_map
	// Defer the warp until after the driving tick computes distance, fuel and camera offsets.
	if(board.departures[user])
		return TRUE
	var/client/pilot = user.client
	var/automatic = pilot.prefs?.read_preference(/datum/preference/toggle/cyberpunk_auto_overmap)
	if(!automatic && !cyberpunk_overmap_fresh_input(pilot.cyberpunk_overmap_declined_at, pilot.keys_held, pilot.movement_keys))
		return TRUE
	board.departures[user] = TRUE
	addtimer(CALLBACK(board, TYPE_PROC_REF(/datum/cyberpunk_world_map, depart), user, mover, position, direction, margin, check_next_turf, automatic), 1 TICKS)
	return TRUE

/datum/cyberpunk_world_map/proc/can_depart(client/pilot, mob/living/user, atom/movable/mover, turf/from)
	return pilot && !QDELETED(user) && user.client == pilot && !QDELETED(mover) && get_turf(user) == from && cyberpunk_overmap_traveller(user) == mover

/datum/cyberpunk_world_map/proc/depart(mob/living/user, atom/movable/mover, turf/from, direction, margin, check_next, automatic)
	var/client/pilot = user?.client
	if(!can_depart(pilot, user, mover, from))
		departures -= user
		return
	if(!automatic)
		var/answer = tgui_alert(
			user,
			istype(mover, /obj/vehicle/sealed/car) ? "Выехать на овермапу вместе с пассажирами?" : "Выйти на овермапу?",
			"Граница зоны",
			list("Остаться", "На овермапу"),
			timeout = 15 SECONDS,
			autofocus = FALSE,
		)
		if(QDELETED(src))
			return
		if(!can_depart(pilot, user, mover, from))
			departures -= user
			return
		if(answer != "На овермапу")
			pilot.cyberpunk_overmap_declined_at = world.time
			departures -= user
			return
	if(!ready)
		if(!QDELETED(user))
			to_chat(user, span_notice("Подготавливаем карту Пустошей. Оставайтесь у выезда."))
		if(!preparing)
			prepare()
		else
			UNTIL(!preparing || QDELETED(src))
	if(QDELETED(src))
		return
	departures -= user
	if(!can_depart(pilot, user, mover, from))
		return
	if(!cyberpunk_overmap_at_map_edge(from, direction, margin) || !cyberpunk_overmap_edge_is_clear(mover, from, direction, check_next))
		return
	if(!ready)
		to_chat(user, span_warning("Овермапа недоступна. Повторите попытку позже."))
		return
	if(!place_on_board(mover, from, direction))
		user.balloon_alert(user, "выезд занят")
		return
	to_chat(user, span_notice("Вы на овермапе. Навигация откроет GPS. Чтобы развернуть текущий квадрат, остановитесь и нажмите «Войти в зону»."))

/datum/cyberpunk_world_map/proc/place_on_board(atom/movable/mover, turf/from, direction)
	var/datum/cyberpunk_overmap_sector/sector = cyberpunk_overmap_sector_at(from)
	var/sx = sector?.sector_x || 0
	var/sy = sector?.sector_y || 0
	var/dx = 2
	var/dy = 2
	if(sector?.reservation)
		dx = round((from.x - sector.map_bounds[MAP_MINX]) / CYBERPUNK_WORLD_STRIDE)
		dy = round((from.y - sector.map_bounds[MAP_MINY]) / CYBERPUNK_WORLD_STRIDE)
	else
		dx = (direction & EAST) ? 4 : ((direction & WEST) ? 0 : 2)
		dy = (direction & NORTH) ? 4 : ((direction & SOUTH) ? 0 : 2)
		if(!sector && !GLOB.cyberpunk_overmap_city_edge_landing)
			GLOB.cyberpunk_overmap_city_edge_landing = from
	var/turf/landing = cyberpunk_overmap_find_landing(tile_at(sx, sy, dx, dy), mover, tile_at(sx, sy), 2)
	return landing && cyberpunk_overmap_transfer(mover, landing)

/proc/cyberpunk_overmap_transfer(atom/movable/mover, turf/landing)
	var/obj/vehicle/sealed/car/cyberpunk/auto = mover
	if(istype(auto))
		if(auto.towed_body && !auto.nomad_landing_clear(landing))
			return FALSE
		auto.cy_reset_driver_input()
		auto.cy_set_velocity_from_dir(NONE, 0)
		auto.current_speed = 0
		auto.pixel_x = 0
		auto.pixel_y = 0
	if(!mover.forceMove(landing))
		return FALSE
	if(istype(auto))
		auto.cy_sync_occupant_cameras()
	return TRUE

/// Keep the entire footprint clear. A blocked 5×5 never spills into a neighbouring sector.
/proc/cyberpunk_overmap_find_landing(turf/preferred, atom/movable/mover, turf/limit_center, limit_radius, list/sites)
	if(!preferred || !limit_center)
		return null
	var/vehicle = istype(mover, /obj/vehicle/sealed/car)
	var/obj/vehicle/sealed/car/cyberpunk/rig = mover
	var/towing = istype(rig) && rig.towed_body
	// Keep swimmers free to travel, but never drop a dry traveller into the surf.
	var/require_land = vehicle || !istype(get_turf(mover), /turf/open/water)
	var/on_board = istype(get_area(limit_center), /area/cyberpunk/world_map)
	var/list/reachable
	var/footprint = vehicle && !on_board ? 1 : 0
	if(length(sites))
		limit_radius -= footprint
	// With the gap between compounds, at most one can cover the arrival point.
	for(var/obj/structure/cyberpunk_overmap_poi/site as anything in sites)
		if(QDELETED(site))
			continue
		var/gap = site.site_radius + 2 - get_dist(preferred, site)
		if(gap > 0)
			var/dx = preferred.x - site.x
			var/dy = preferred.y - site.y
			var/outward = abs(dx) >= abs(dy) ? (dx > 0 ? EAST : WEST) : (dy > 0 ? NORTH : SOUTH)
			preferred = get_ranged_target_turf(preferred, outward, gap)
			break
	var/datum/turf_reservation/zone = SSmapping.used_turfs[limit_center]
	var/search_radius = limit_radius + max(abs(preferred.x - limit_center.x), abs(preferred.y - limit_center.y))
	for(var/radius in 0 to search_radius)
		for(var/turf/open/tile in RANGE_TURFS(radius, preferred))
			// Compare coordinates explicitly so the preferred turf is always tested first.
			if(max(abs(tile.x - preferred.x), abs(tile.y - preferred.y)) != radius || get_dist(tile, limit_center) > limit_radius)
				continue
			if(get_area(tile) != get_area(limit_center) || SSmapping.used_turfs[tile] != zone)
				continue
			if(on_board && tile != preferred)
				if(!reachable)
					reachable = GLOB.cyberpunk_world_map.landing_region(preferred, limit_center, require_land)
				if(!reachable[tile])
					continue
			var/clear = TRUE
			for(var/obj/structure/cyberpunk_overmap_poi/site as anything in sites)
				if(!QDELETED(site) && get_dist(tile, site) <= site.site_radius + footprint)
					clear = FALSE
					break
			if(!clear)
				continue
			for(var/turf/part as anything in RANGE_TURFS(footprint, tile))
				if(part.density || isspaceturf(part) || isopenspaceturf(part) || (require_land && istype(part, /turf/open/water)))
					clear = FALSE
					break
				for(var/atom/movable/obstacle in part)
					if(istype(obstacle, /obj/structure/cyberpunk_scarp) && !vehicle)
						continue
					if(obstacle.density || ismob(obstacle))
						clear = FALSE
						break
				if(!clear)
					break
			if(clear && (!towing || rig.nomad_landing_clear(tile, sites)))
				return tile
	return null

/area/cyberpunk/world_map/Entered(atom/movable/arrived, area/old_area)
	. = ..()
	update_travellers(arrived, TRUE)

/area/cyberpunk/world_map/Exited(atom/movable/gone, direction)
	. = ..()
	update_travellers(gone, FALSE)

/area/cyberpunk/world_map/proc/update_travellers(atom/movable/mover, entering)
	if(isliving(mover))
		var/mob/living/walker = mover
		walker.cyberpunk_world_presence(entering)
		return
	var/obj/vehicle/sealed/car/carrier = mover
	if(!istype(carrier))
		return
	var/obj/vehicle/sealed/car/cyberpunk/auto = carrier
	if(istype(auto))
		auto.cy_set_overmap_scale(entering)
	for(var/mob/living/rider in carrier)
		rider.cyberpunk_world_presence(entering)

/mob/living
	var/datum/action/cyberpunk_enter_sector/world_entry

/mob/living/proc/cyberpunk_world_presence(entering)
	if(entering == !QDELETED(world_entry))
		return
	var/atom/movable/screen/navigation = hud_used?.screen_objects[HUD_MOB_NAVIGATE_MENU]
	if(navigation)
		navigation.name = entering ? "GPS · овермапа" : initial(navigation.name)
	if(entering)
		if(length(client?.navigation_images))
			cut_navigation()
		world_entry = new(src)
		world_entry.Grant(src)
		update_transform(0.625)
	else
		QDEL_NULL(world_entry)
		update_transform(1.6)

/datum/action/cyberpunk_enter_sector
	name = "Войти в зону"
	desc = "Разбить лагерь на месте и войти в текущий сектор. Движение отменит вход."
	button_icon = 'icons/hud/screen_midnight.dmi'
	button_icon_state = "navigate"
	check_flags = AB_CHECK_CONSCIOUS
	var/turf/start
	var/atom/movable/traveller
	var/datum/weakref/destination
	var/deadline
	var/started_online
	var/last_run = -INFINITY

/datum/action/cyberpunk_enter_sector/Grant(mob/grant_to)
	. = ..()
	RegisterSignal(grant_to, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))

/datum/action/cyberpunk_enter_sector/Remove(mob/remove_from)
	UnregisterSignal(remove_from, COMSIG_MOVABLE_MOVED)
	cancel_entry()
	return ..()

/datum/action/cyberpunk_enter_sector/proc/on_move(mob/living/walker, atom/old_loc, direction, forced)
	SIGNAL_HANDLER
	if(!forced && isturf(walker.loc))
		last_run = walker.move_intent == MOVE_INTENT_RUN ? world.time : -INFINITY
	cancel_entry()

/datum/action/cyberpunk_enter_sector/proc/cancel_entry()
	SIGNAL_HANDLER
	if(traveller && traveller != owner)
		UnregisterSignal(traveller, COMSIG_MOVABLE_MOVED)
	// Called on cancellation and immediately before transfer, including for vehicles.
	var/datum/cyberpunk_overmap_sector/sector = destination?.resolve()
	if(sector?.camp && sector.camp.waiters.Remove(src))
		if(!length(sector.camp.waiters))
			QDEL_NULL(sector.camp)
		else if(!sector.ready && sector.camp.loc == start)
			var/datum/action/cyberpunk_enter_sector/next_waiter = sector.camp.waiters[1]
			sector.camp.forceMove(next_waiter.start)
	start = null
	traveller = null
	destination = null

/datum/action/cyberpunk_enter_sector/proc/drain_multiplier()
	if(start)
		return 0
	if(istype(owner.loc, /obj/vehicle/sealed/car))
		return 3
	return world.time < last_run + 2 SECONDS ? 9 : 6

/datum/action/cyberpunk_enter_sector/Trigger(mob/clicker, trigger_flags)
	if(!..() || start)
		return FALSE
	var/mob/living/user = owner
	var/atom/movable/mover = cyberpunk_overmap_traveller(user)
	var/obj/vehicle/sealed/car/cyberpunk/auto = mover
	if(!mover || (istype(auto) && auto.cy_get_speed() >= 1))
		user.balloon_alert(user, "остановитесь или выйдите из машины")
		return FALSE
	var/turf/tile = get_turf(user)
	var/datum/cyberpunk_world_map/board = GLOB.cyberpunk_world_map
	var/list/position = board?.coordinates(tile)
	if(!position || !board.ready || !istype(get_area(tile), /area/cyberpunk/world_map))
		return FALSE
	var/sx = position["x"]
	var/sy = position["y"]
	start = tile
	started_online = !!user.client
	traveller = mover
	if(mover != owner)
		RegisterSignal(mover, COMSIG_MOVABLE_MOVED, PROC_REF(cancel_entry))
	if(sx || sy)
		var/datum/cyberpunk_overmap_sector/sector = cyberpunk_overmap_request_sector(sx, sy)
		destination = WEAKREF(sector)
		if(!sector.ready)
			user.visible_message(span_notice("[user] разбивает полевой лагерь."))
			if(!sector.camp)
				sector.camp = new(tile)
			sector.camp.waiters += src
	deadline = world.time + 90 SECONDS
	addtimer(CALLBACK(src, PROC_REF(try_enter), deadline), 1 TICKS)
	return TRUE

/datum/action/cyberpunk_enter_sector/proc/try_enter(request_deadline)
	if(!start || request_deadline != deadline)
		return
	var/mob/living/user = owner
	var/obj/vehicle/sealed/car/cyberpunk/auto = traveller
	if(QDELETED(user) || (started_online && !user.client) || get_turf(user) != start || QDELETED(traveller) || cyberpunk_overmap_traveller(user) != traveller || (istype(auto) && auto.cy_get_speed() >= 1))
		cancel_entry()
		return
	var/turf/landing
	if(destination)
		var/datum/cyberpunk_overmap_sector/sector = destination.resolve()
		if(sector && !sector.ready && world.time < deadline)
			addtimer(CALLBACK(src, PROC_REF(try_enter), request_deadline), 0.5 SECONDS)
			return
		if(sector?.ready)
			if(sector.reservation)
				var/list/position = GLOB.cyberpunk_world_map.coordinates(start)
				var/turf/target = sector.local_turf(position["dx"] * CYBERPUNK_WORLD_STRIDE + 10, position["dy"] * CYBERPUNK_WORLD_STRIDE + 10)
				landing = cyberpunk_overmap_find_landing(target, traveller, target, 9, sector.pois)
			else
				var/turf/mine = sector.landing_turfs["[NORTH]"]
				landing = cyberpunk_overmap_find_landing(mine, traveller, mine, 3)
	else
		var/turf/city = GLOB.cyberpunk_overmap_city_arrival || GLOB.cyberpunk_overmap_city_edge_landing
		landing = cyberpunk_overmap_find_landing(city, traveller, city, 3)
	var/atom/movable/mover = traveller
	cancel_entry()
	if(!landing || !cyberpunk_overmap_transfer(mover, landing))
		to_chat(user, span_warning("Не удалось войти в зону. Попробуйте соседний тайл или повторите попытку позже."))

#undef CYBERPUNK_BEACH_BAND
#undef CYBERPUNK_WORLD_EAST
#undef CYBERPUNK_WORLD_WEST
#undef CYBERPUNK_WORLD_STRIDE
#undef CYBERPUNK_WORLD_WIDTH
#undef CYBERPUNK_WORLD_CELL
#undef CYBERPUNK_LANDMARK_NIGHT_ICONS
#undef CYBERPUNK_LANDMARK_ICONS
#undef CYBERPUNK_WORLD_ICONS
#undef CYBERPUNK_WORLD_RADIUS
#undef CYBERPUNK_OVERMAP_MINE
#undef CYBERPUNK_OVERMAP_SIZE
