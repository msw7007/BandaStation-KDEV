SUBSYSTEM_DEF(profiler)
	name = "Profiler"
	init_stage = INITSTAGE_FIRST
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY
	wait = 300 SECONDS
	var/fetch_cost = 0
	var/write_cost = 0
	var/cyberpunk_capture_running = FALSE
	var/list/cyb_client_samples
	var/cyb_capture_serial = 0
	var/list/cyberpunk_capture_start
	var/list/cyberpunk_route_samples
	var/list/cyberpunk_avi_route_samples
	var/list/cyberpunk_avi_route_ticks
	var/datum/weakref/cyberpunk_capture_viewer

/datum/controller/subsystem/profiler/stat_entry(msg)
	msg += "F:[round(fetch_cost,1)]ms"
	msg += "|W:[round(write_cost,1)]ms"
	return msg

/datum/controller/subsystem/profiler/Initialize()
	if(CONFIG_GET(flag/auto_profile))
		StartProfiling()
	else
		StopProfiling() //Stop the early start profiler
	wait = CONFIG_GET(number/profiler_interval)
	return SS_INIT_SUCCESS

/datum/controller/subsystem/profiler/OnConfigLoad()
	if(CONFIG_GET(flag/auto_profile))
		StartProfiling()
		can_fire = TRUE
	else
		StopProfiling()
		can_fire = FALSE

/datum/controller/subsystem/profiler/fire()
	DumpFile()

/datum/controller/subsystem/profiler/Shutdown()
	if(CONFIG_GET(flag/auto_profile))
		DumpFile(allow_yield = FALSE)
		world.Profile(PROFILE_CLEAR, type = "sendmaps")
	return ..()

/datum/controller/subsystem/profiler/proc/StartProfiling()
	world.Profile(PROFILE_START)
	world.Profile(PROFILE_START, type = "sendmaps")

/datum/controller/subsystem/profiler/proc/StopProfiling()
	world.Profile(PROFILE_STOP)
	world.Profile(PROFILE_STOP, type = "sendmaps")

/datum/controller/subsystem/profiler/proc/DumpFile(allow_yield = TRUE, profile_time = round(world.time * 0.1, 10))
	var/timer = TICK_USAGE_REAL
	var/current_profile_data = world.Profile(PROFILE_REFRESH, format = "json")
	var/current_sendmaps_data = world.Profile(PROFILE_REFRESH, type = "sendmaps", format="json")
	fetch_cost = MC_AVERAGE(fetch_cost, TICK_DELTA_TO_MS(TICK_USAGE_REAL - timer))
	if(allow_yield)
		CHECK_TICK

	if(!length(current_profile_data)) //Would be nice to have explicit proc to check this
		stack_trace("Warning, profiling stopped manually before dump.")
	var/prof_file = file("[GLOB.log_directory]/profiler/profiler-[profile_time].json")
	if(fexists(prof_file))
		fdel(prof_file)
	if(!length(current_sendmaps_data)) //Would be nice to have explicit proc to check this
		stack_trace("Warning, sendmaps profiling stopped manually before dump.")
	var/sendmaps_file = file("[GLOB.log_directory]/profiler/sendmaps-[profile_time].json")
	if(fexists(sendmaps_file))
		fdel(sendmaps_file)

	timer = TICK_USAGE_REAL
	WRITE_FILE(prof_file, current_profile_data)
	WRITE_FILE(sendmaps_file, current_sendmaps_data)
	write_cost = MC_AVERAGE(write_cost, TICK_DELTA_TO_MS(TICK_USAGE_REAL - timer))



/// Capture a short in-round sample without leaving the native profiler enabled.
/datum/controller/subsystem/profiler/proc/capture_cyberpunk_round(client/viewer)
	if(cyberpunk_capture_running)
		return FALSE
	cyberpunk_capture_running = TRUE
	cyberpunk_capture_viewer = WEAKREF(viewer)
	cyberpunk_capture_start = cyberpunk_capture_sample(viewer)
	cyb_client_samples = list()
	cyb_sample_clients(++cyb_capture_serial)
	if(CONFIG_GET(flag/auto_profile))
		DumpFile()
	else
		world.Profile(PROFILE_CLEAR)
		world.Profile(PROFILE_CLEAR, type = "sendmaps")
		StartProfiling()
	SSgarbage.start_cyberpunk_gc_profile()
	if(SSmapping.current_map?.map_name == "Cyberpunk Test")
		cyberpunk_route_samples = list()
		cyberpunk_avi_route_samples = list()
		cyberpunk_avi_route_ticks = list()
	// Include the next one-minute Cyberpunk Round pulse where possible.
	var/duration = clamp(SScyberpunk_round.next_fire - world.time + 5 SECONDS, 45 SECONDS, 65 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(finish_cyberpunk_capture)), duration)
	return TRUE

/datum/controller/subsystem/profiler/proc/cyberpunk_capture_sample(client/viewer)
	var/turf/position = get_turf(viewer?.eye) || get_turf(viewer?.mob)
	var/area/current_area = get_area(position)
	var/list/subsystems = list()
	for(var/datum/controller/subsystem/subsystem as anything in list(SScyberpunk_round, SScyberpunk_city_ai, SSmobs, SSobj, SSai_controllers, SSai_idle_controllers, SSpathfinder))
		subsystems[subsystem.name] = list(
			"completed_runs" = subsystem.times_fired,
			"milliseconds_per_run" = subsystem.cost,
			"tick_overrun_percent" = subsystem.tick_overrun,
		)
	return list(
		"world_time" = world.time,
		"area" = current_area?.name,
		"position" = position ? list(position.x, position.y, position.z) : null,
		"time_dilation" = SStime_track.time_dilation_current,
		"subsystems" = subsystems,
	)

/// Only active during an admin capture. Counts physical actors in the viewport
/// rectangle, before line of sight, once per sample without waking distant AI.
/datum/controller/subsystem/profiler/proc/cyb_sample_clients(serial)
	if(!cyberpunk_capture_running || serial != cyb_capture_serial)
		return
	var/list/locations = list()
	var/phantoms = 0
	var/awake = 0
	for(var/mob/living/carbon/human/cyberpunk_npc/person in GLOB.mob_living_list)
		if(person.ai_controller?.phantom_body)
			phantoms++
			continue
		if(person.ai_controller?.ai_status == AI_STATUS_ON)
			awake++
		var/turf/site = get_turf(person)
		if(site)
			locations += site
	var/list/players = list()
	for(var/client/player as anything in GLOB.clients)
		var/turf/eye = get_turf(player.eye) || get_turf(player.mob)
		if(!eye)
			continue
		var/list/size = getviewsize(player.view)
		var/nearby = 0
		for(var/turf/place as anything in locations)
			if(place.z == eye.z && abs(place.x - eye.x) <= size[1] / 2 && abs(place.y - eye.y) <= size[2] / 2)
				nearby++
		players += list(list("player" = player.ckey, "ghost" = isobserver(player.mob), "z" = eye.z, "ping_ms" = player.avgping, "peak_ms" = player.cyb_ping_peak, "reports" = player.cyb_ping_count, "viewport_npc" = nearby))
		player.cyb_ping_peak = 0
		player.cyb_ping_count = 0
	cyb_client_samples += list(list("time" = world.time, "map_cpu" = world.map_cpu, "tidi" = SStime_track.time_dilation_current, "physical" = length(locations), "active" = awake, "phantoms" = phantoms, "clients" = players))
	addtimer(CALLBACK(src, PROC_REF(cyb_sample_clients), serial), 5 SECONDS)

/datum/controller/subsystem/profiler/proc/finish_cyberpunk_capture()
	var/profile_time = round(world.time * 0.1, 10)
	var/list/context = list(
		"map" = SSmapping.current_map?.map_name,
		"start" = cyberpunk_capture_start,
		"client_samples" = cyb_client_samples,
		"end" = cyberpunk_capture_sample(cyberpunk_capture_viewer?.resolve()),
		"short_routes_enabled" = islist(cyberpunk_route_samples) ? SScyberpunk_city_ai.city_short_routes_enabled : null,
		"city_routes" = cyberpunk_route_samples,
		"avi_routes" = cyberpunk_avi_route_samples,
		"avi_horizontal_ms_by_tick" = cyberpunk_avi_route_ticks,
	)
	cyberpunk_route_samples = null
	cyberpunk_avi_route_samples = null
	cyberpunk_avi_route_ticks = null
	DumpFile(profile_time = profile_time)
	if(!CONFIG_GET(flag/auto_profile))
		StopProfiling()
	SSgarbage.finish_cyberpunk_gc_profile(profile_time)
	WRITE_FILE(file("[GLOB.log_directory]/profiler/capture-[profile_time].json"), json_encode(context))
	cyberpunk_capture_start = null
	cyb_client_samples = null
	cyberpunk_capture_viewer = null
	cyberpunk_capture_running = FALSE
	message_admins("Профиль CP13 и источники GC сохранены в папке profiler текущего раунда.")

ADMIN_VERB(cyberpunk_capture_round_profile, R_DEBUG, "CP13 Профиль нагрузки", "Сохранить профиль сервера и координаты наблюдения за 45–65 секунд", ADMIN_CATEGORY_DEBUG)
	if(SSprofiler.capture_cyberpunk_round(user))
		to_chat(user, span_notice("Запись профиля CP13 началась. Результат сохранится в логах раунда."))
	else
		to_chat(user, span_warning("Запись профиля CP13 уже запущена."))
