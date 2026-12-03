SUBSYSTEM_DEF(profiler)
	name = "Profiler"
	init_stage = INITSTAGE_FIRST
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY
	wait = 300 SECONDS
	var/fetch_cost = 0
	var/write_cost = 0
	var/cyberpunk_capture_running = FALSE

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
/datum/controller/subsystem/profiler/proc/capture_cyberpunk_round()
	if(cyberpunk_capture_running)
		return FALSE
	cyberpunk_capture_running = TRUE
	if(CONFIG_GET(flag/auto_profile))
		DumpFile()
	else
		world.Profile(PROFILE_CLEAR)
		world.Profile(PROFILE_CLEAR, type = "sendmaps")
		StartProfiling()
	SSgarbage.start_cyberpunk_gc_profile()
	addtimer(CALLBACK(src, PROC_REF(finish_cyberpunk_capture)), 45 SECONDS)
	return TRUE

/datum/controller/subsystem/profiler/proc/finish_cyberpunk_capture()
	var/profile_time = round(world.time * 0.1, 10)
	DumpFile(profile_time = profile_time)
	if(!CONFIG_GET(flag/auto_profile))
		StopProfiling()
	SSgarbage.finish_cyberpunk_gc_profile(profile_time)
	cyberpunk_capture_running = FALSE
	message_admins("Профиль CP13 и источники GC сохранены в папке profiler текущего раунда.")

ADMIN_VERB(cyberpunk_capture_round_profile, R_DEBUG, "CP13 Профиль 45 секунд", "Сохранить короткий профиль работы сервера во время раунда", ADMIN_CATEGORY_DEBUG)
	if(SSprofiler.capture_cyberpunk_round())
		to_chat(user, span_notice("Запись профиля CP13 началась. Результат сохранится в логах раунда."))
	else
		to_chat(user, span_warning("Запись профиля CP13 уже запущена."))
