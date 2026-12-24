// Cyberpunk 13 cyberspace: ICE datums and hacking session.
// Split from cyberimp internals; keep gameplay logic out of organ item definitions.

#define COMSIG_CP13_ICE_INTERRUPT "cp13_ice_interrupt"

/datum/cyber_ice
	/// Firewall model. It fixes total ICE level; tuning only redistributes points.
	var/model = CYBER_ICE_MODEL_BASIC
	/// Human-readable firewall model label for UI.
	var/model_name = "Базовая"
	/// V ice: detection timer pressure.
	var/timer_points = NEURAL_INTERFACE_DEFAULT_ICE_STAT
	/// B ice: hacking grid size pressure.
	var/size_points = NEURAL_INTERFACE_DEFAULT_ICE_STAT
	/// A ice: required sequence length pressure.
	var/sequence_points = NEURAL_INTERFACE_DEFAULT_ICE_STAT
	/// Protection reserve pressure.
	var/reserve_points = NEURAL_INTERFACE_DEFAULT_ICE_STAT
	/// Current reserve left before this ice is considered breached.
	var/current_reserve
	/// Optional max reserve for object ICE. Neural and aggregate node ICE use point-derived reserve.
	var/max_reserve_override
	/// Whether this ice has raised an alarm during the current attack window.
	var/alarm_triggered = FALSE
	var/datum/weakref/last_intruder
	COOLDOWN_DECLARE(intrusion_notice)
	/// Old neural contacts and delayed actions expire when the firewall is rebooted.
	var/revision = 0
	/// Separate from the breach. A runner must attack the brain through the open interface.
	var/neural_exposed = FALSE
	var/next_implant_fault = 0
	var/list/overridden_organs
	var/datum/cyber_neural_contact/live_control

/datum/cyber_ice/New()
	. = ..()
	current_reserve = get_max_reserve()

/proc/get_cyber_ice_model_points(model)
	switch(model)
		if(CYBER_ICE_MODEL_MK2)
			return 12
		if(CYBER_ICE_MODEL_CORPORATE)
			return 16
		if(CYBER_ICE_MODEL_IMPROVED)
			return 20
	return 4 * NEURAL_INTERFACE_DEFAULT_ICE_STAT

/proc/get_starting_neural_ice_model(manufacturer)
	return cyberpunk_normalize_manufacturer_id(manufacturer) == "none" ? CYBER_ICE_MODEL_BASIC : CYBER_ICE_MODEL_CORPORATE

/datum/cyber_ice/proc/configure_model(new_model)
	switch(new_model)
		if(CYBER_ICE_MODEL_MK2)
			model = CYBER_ICE_MODEL_MK2
			model_name = "Гражданская MK2"
		if(CYBER_ICE_MODEL_CORPORATE)
			model = CYBER_ICE_MODEL_CORPORATE
			model_name = "Корпоративная"
		if(CYBER_ICE_MODEL_IMPROVED)
			model = CYBER_ICE_MODEL_IMPROVED
			model_name = "Улучшенная"
		else
			model = CYBER_ICE_MODEL_BASIC
			model_name = "Базовая"
	set_even_distribution(get_cyber_ice_model_points(model))
	return TRUE

/datum/cyber_ice/proc/get_total_points()
	return max(0, timer_points + size_points + sequence_points + reserve_points)

/datum/cyber_ice/proc/get_level()
	return FLOOR(get_total_points() / 4, 1)

/datum/cyber_ice/proc/get_chromity_penalty()
	return get_total_points()

/datum/cyber_ice/proc/get_timer_duration(hacking_skill = 0, infinite_timer = FALSE)
	if(infinite_timer)
		return INFINITY
	return max(NEURAL_INTERFACE_MIN_TIMER, NEURAL_INTERFACE_BASE_TIMER - (timer_points * NEURAL_INTERFACE_TIMER_STEP) + (hacking_skill * NEURAL_INTERFACE_HACKING_TIMER_STEP))

/datum/cyber_ice/proc/get_node_timer_duration(object_count, hacking_skill = 0)
	return max(NEURAL_INTERFACE_MIN_TIMER, ((max(0, object_count - 10)) SECONDS) - (timer_points * NEURAL_INTERFACE_TIMER_STEP) + (hacking_skill * NEURAL_INTERFACE_HACKING_TIMER_STEP))

/datum/cyber_ice/proc/get_grid_size(hacking_skill = 0, is_node = FALSE)
	var/reduction = is_node ? 0 : hacking_skill
	return clamp(NEURAL_INTERFACE_MIN_GRID + size_points - reduction, NEURAL_INTERFACE_MIN_GRID, NEURAL_INTERFACE_MAX_GRID)

/datum/cyber_ice/proc/get_node_grid_size(object_count)
	var/grid_size = max(NEURAL_INTERFACE_MIN_GRID, round(sqrt(max(1, object_count))))
	while(grid_size * grid_size < object_count)
		grid_size++
	return clamp(grid_size, NEURAL_INTERFACE_MIN_GRID, NEURAL_INTERFACE_MAX_GRID)

/datum/cyber_ice/proc/get_sequence_length(hacking_skill = 0, grid_size = NEURAL_INTERFACE_MIN_GRID)
	var/max_cells = grid_size * grid_size
	return clamp(NEURAL_INTERFACE_MIN_SEQUENCE + sequence_points - hacking_skill, NEURAL_INTERFACE_MIN_SEQUENCE, min(NEURAL_INTERFACE_MAX_SEQUENCE, max_cells))

/datum/cyber_ice/proc/get_node_sequence_length(object_count, hacking_skill = 0)
	var/grid_size = get_node_grid_size(object_count)
	var/max_cells = grid_size * grid_size
	return clamp(round(sqrt(max(1, object_count)) * 1.5) - hacking_skill, NEURAL_INTERFACE_MIN_SEQUENCE, min(NEURAL_INTERFACE_MAX_SEQUENCE, max_cells))

/datum/cyber_ice/proc/get_max_reserve()
	if(!isnull(max_reserve_override))
		return max(0, round(max_reserve_override))
	return clamp(NEURAL_INTERFACE_BASE_RESERVE + (get_level() * NEURAL_INTERFACE_RESERVE_PER_LEVEL), 0, NEURAL_INTERFACE_MAX_RESERVE)

/datum/cyber_ice/proc/set_distribution(timer, size, sequence, reserve, max_points = 0)
	timer = max(0, round(timer))
	size = max(0, round(size))
	sequence = max(0, round(sequence))
	reserve = max(0, round(reserve))
	if(max_points && (timer + size + sequence + reserve) > max_points)
		return FALSE
	var/was_full = current_reserve >= get_max_reserve()
	timer_points = timer
	size_points = size
	sequence_points = sequence
	reserve_points = reserve
	current_reserve = was_full ? get_max_reserve() : min(current_reserve, get_max_reserve())
	return TRUE

/datum/cyber_ice/proc/set_even_distribution(total_points)
	total_points = max(0, round(total_points))
	var/base_points = FLOOR(total_points / 4, 1)
	var/remainder = total_points - (base_points * 4)
	return set_distribution(
		base_points + (remainder >= 1),
		base_points + (remainder >= 2),
		base_points + (remainder >= 3),
		base_points,
		total_points,
	)

/datum/cyber_ice/proc/apply_reserve_damage(amount)
	if(amount <= 0)
		return 0
	var/old_reserve = current_reserve
	current_reserve = max(0, current_reserve - amount)
	return old_reserve - current_reserve

/datum/cyber_ice/proc/is_breached()
	return current_reserve <= 0

/datum/cyber_ice/proc/expose_brain()
	if(!is_breached() || neural_exposed)
		return FALSE
	neural_exposed = TRUE
	return TRUE

/datum/cyber_ice/proc/restore_reserve(amount)
	if(amount <= 0 || is_breached())
		return 0
	var/old_reserve = current_reserve
	current_reserve = min(get_max_reserve(), current_reserve + amount)
	return current_reserve - old_reserve

/datum/cyber_ice/proc/reset_alarm()
	alarm_triggered = FALSE

/datum/cyber_ice/proc/override_organ(obj/item/organ/implant, mode)
	if(!is_breached() || !implant.owner || implant.cp13_signal_mode == mode)
		return FALSE
	if(!implant.cp13_signal_mode)
		LAZYADD(overridden_organs, implant)
		RegisterSignals(implant, list(COMSIG_ORGAN_REMOVED, COMSIG_QDELETING), PROC_REF(clear_override))
	var/was_off = implant.cp13_signal_mode == "off"
	implant.cp13_signal_mode = mode
	if(was_off != (mode == "off"))
		implant.apply_cp13_implant_power(was_off && !implant.implant_power_off)
	return TRUE

/datum/cyber_ice/proc/clear_override(obj/item/organ/implant)
	SIGNAL_HANDLER
	UnregisterSignal(implant, list(COMSIG_ORGAN_REMOVED, COMSIG_QDELETING))
	LAZYREMOVE(overridden_organs, implant)
	var/was_off = implant.cp13_signal_mode == "off"
	implant.cp13_signal_mode = null
	if(was_off && implant.owner && !QDELETED(implant))
		implant.apply_cp13_implant_power(!implant.implant_power_off)

/datum/cyber_ice/proc/clear_interference()
	for(var/obj/item/organ/implant as anything in overridden_organs?.Copy())
		clear_override(implant)
	SEND_SIGNAL(src, COMSIG_CP13_ICE_INTERRUPT, null)

/datum/cyber_ice/Destroy(force)
	clear_interference()
	return ..()

/datum/cyber_ice/proc/restart()
	revision++
	neural_exposed = FALSE
	next_implant_fault = 0
	current_reserve = get_max_reserve()
	reset_alarm()
	clear_interference()

/datum/cyber_ice/proc/trigger_alarm(mob/living/source, atom/target, reason = "bad sequence", atom/physical_target)
	// Closing the puzzle destroys the session and clears its projection references.
	var/atom/endpoint = physical_target || cp13_alarm_physical_endpoint(target)
	var/atom/projection = target != endpoint ? target : null
	SEND_SIGNAL(src, COMSIG_CP13_ICE_INTERRUPT, source)
	// A repeated alarm renews the trace without duplicating dispatches.
	start_cyberspace_intrusion_trace(source, projection, endpoint)
	var/obj/effect/cyberspace_node_shell/shell = projection
	var/datum/cyberspace_node/attacked_node = istype(shell) && shell.node?.ice == src ? shell.node : null
	var/notify = !alarm_triggered || COOLDOWN_FINISHED(src, intrusion_notice) || last_intruder?.resolve() != source
	var/network = !!source?.cyberspace_session?.active
	if(notify)
		cy_benn_firewall(source, endpoint)
	cp13_report_access_alarm(source, endpoint, projection, attacked_node, network, notify)
	if(notify)
		COOLDOWN_START(src, intrusion_notice, 5 SECONDS)
		last_intruder = source ? WEAKREF(source) : null
	if(alarm_triggered)
		return FALSE
	alarm_triggered = TRUE
	cyb_report_network_intrusion(source, endpoint)
	return TRUE

/// Public use and breached ICE are not credentials for private intrusion alerts.
/proc/cp13_receives_intrusion(mob/living/viewer, atom/movable/device)
	if(!viewer || !istype(device) || QDELETED(device))
		return FALSE
	if(isliving(device))
		return viewer == device
	if(get_atom_on_turf(device, /mob/living) == viewer)
		return TRUE
	if(istype(device, /obj/vehicle/sealed/car/cyberpunk))
		var/obj/vehicle/sealed/car/cyberpunk/car = device
		if(car.has_vehicle_ignition_key(viewer))
			return TRUE
	if(istype(device, /obj/machinery/cyberpunk_mine_store))
		var/obj/machinery/cyberpunk_mine_store/store = device
		if(store.owner_key && (viewer.has_cyberpunk_crypto_key(store.owner_key, "settings") || viewer.held_or_neck_card_has_cyberpunk_crypto_key(store.owner_key, "settings")))
			return TRUE
	var/obj/machinery/machine = device
	if(istype(machine))
		if(machine.cyberpunk_business_id)
			var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(machine.cyberpunk_business_id)
			if(company?.has_access(viewer, CYBERPUNK_BUSINESS_ACCESS_STOCK))
				return TRUE
	// The normal access check also covers corporate staff, but grants public machines
	// to everybody. For a public device require an explicit credential instead.
	if(device.has_cyberpunk_direct_crypto_requirements() || length(device.req_access) || length(device.req_one_access) || device.cyberpunk_requires_device_key)
		return device.check_cyberpunk_crypto_access(viewer, "view", allow_bypass = FALSE)
	return (istype(machine) && machine.has_cyberpunk_employee_device_access(viewer, "view")) || device.has_cyberpunk_network_access(viewer, "view")

/proc/cp13_intrusion_label(atom/endpoint, atom/projection, datum/cyberspace_node/attacked_node)
	var/subject = html_encode(endpoint?.name || "Устройство")
	var/datum/cyberspace_node/node
	if(istype(projection, /obj/effect/cyberspace_node_shell))
		var/obj/effect/cyberspace_node_shell/shell = projection
		node = shell.node
	else if(istype(projection, /obj/effect/cyberspace_object_trace))
		var/obj/effect/cyberspace_object_trace/trace = projection
		node = trace.node
		subject = "TRACE · [subject]"
	if(node)
		var/prefix = "NODE · [html_encode(node.physical_area?.name || "Сеть")]"
		subject = attacked_node ? prefix : "[prefix] · [subject]"
	return "[subject] — тревога!"

/proc/cp13_intrusion_origin(mob/living/source, network)
	if(network)
		var/profile = source?.client?.prefs?.read_preference(/datum/preference/name/hacker_alias)
		return "Сеть · [html_encode(profile || "профиль не распознан")]"
	var/atom/origin = cp13_alarm_physical_endpoint(source)
	return "Локальный доступ · [origin ? html_encode(get_area_name(origin)) : "источник неизвестен"]"

/proc/cp13_report_access_alarm(mob/living/source, atom/endpoint, atom/projection, datum/cyberspace_node/attacked_node, network = FALSE, notify = TRUE)
	var/label = cp13_intrusion_label(endpoint, projection, attacked_node)
	if(source)
		to_chat(source, span_warning(label))
	if(!notify || QDELETED(endpoint))
		return
	var/list/notified = list()
	var/mob/living/subscriber = cyberpunk_notify_installed_alarm(endpoint, source, network, trace_started = TRUE, label = label)
	if(subscriber)
		notified += subscriber
	if(source)
		notified += source
	var/origin = cp13_intrusion_origin(source, network)
	var/list/devices = attacked_node ? attacked_node.get_live_objects() : list(endpoint)
	for(var/client/connection as anything in GLOB.clients)
		var/mob/living/viewer = connection.mob
		if(!istype(viewer) || viewer == source || viewer == subscriber)
			continue
		for(var/atom/movable/device as anything in devices)
			if(!cp13_receives_intrusion(viewer, device))
				continue
			to_chat(viewer, span_danger("[label] [origin]."))
			notified += viewer
			break
	endpoint.visible_message(span_warning(label), ignored_mobs = notified)
	if(projection && projection != endpoint)
		projection.visible_message(span_warning(label), ignored_mobs = notified)

/// The chip's carrier (or server) is the physical endpoint of an anchored engram.
/proc/cp13_alarm_physical_endpoint(atom/endpoint)
	if(istype(endpoint, /obj/effect/cyberspace_node_shell))
		var/obj/effect/cyberspace_node_shell/shell = endpoint
		return shell.node?.anchor
	if(istype(endpoint, /obj/effect/cyberspace_object_trace))
		var/obj/effect/cyberspace_object_trace/trace = endpoint
		return trace.linked_object_ref?.resolve()
	if(istype(endpoint, /obj/effect/cyberspace_avatar_shell))
		var/obj/effect/cyberspace_avatar_shell/shell = endpoint
		endpoint = shell.avatar_ref?.resolve()
	if(istype(endpoint, /mob/eye/cyberspace_avatar))
		var/mob/eye/cyberspace_avatar/avatar = endpoint
		endpoint = avatar.body_ref?.resolve()
	if(istype(endpoint, /obj/effect/cyberspace_imprint_shell))
		var/obj/effect/cyberspace_imprint_shell/imprint = endpoint
		endpoint = imprint.body_ref?.resolve()
	if(isliving(endpoint))
		var/mob/living/body = endpoint
		return body.engram_link?.host || body.cyberspace_session?.get_engram_anchor() || body
	return endpoint

/// Physical access can also leave a visible trail between two existing network images.
/proc/cp13_alarm_projection(atom/endpoint)
	if(QDELETED(endpoint))
		return null
	var/datum/cyberspace_layer/layer = SScyberspace?.global_layer
	if(isliving(endpoint))
		var/mob/living/body = endpoint
		return body.cyberspace_session?.avatar || layer?.imprints[WEAKREF(body)]
	if(!ismovable(endpoint))
		return null
	var/obj/effect/cyberspace_node_shell/fallback
	for(var/obj/effect/entity as anything in layer?.rendered_entities)
		if(istype(entity, /obj/effect/cyberspace_object_trace))
			var/obj/effect/cyberspace_object_trace/trace = entity
			if(trace.linked_object_ref?.resolve() == endpoint)
				return trace
		else if(istype(entity, /obj/effect/cyberspace_node_shell))
			var/obj/effect/cyberspace_node_shell/shell = entity
			if(!fallback && shell.node?.has_object(endpoint))
				fallback = shell
	return fallback

/mob/living/var/tmp/list/cyberspace_intrusion_traces

/proc/start_cyberspace_intrusion_trace(mob/living/source, atom/network_target, atom/physical_target, signal = 100)
	if(QDELETED(source))
		return
	var/atom/network_source = cp13_alarm_projection(source)
	if(network_source)
		cp13_draw_intrusion_trace(source, network_source, network_target || cp13_alarm_projection(physical_target), signal)
	var/atom/physical_source = cp13_alarm_physical_endpoint(source)
	physical_target = cp13_alarm_physical_endpoint(physical_target)
	if(!physical_target || (network_target == physical_target && !isliving(physical_target)))
		return
	if(ismovable(physical_source))
		physical_source = get_atom_on_turf(physical_source)
	if(ismovable(physical_target))
		physical_target = get_atom_on_turf(physical_target)
	cp13_draw_intrusion_trace(source, physical_source, physical_target, signal)

/proc/cp13_draw_intrusion_trace(mob/living/source, atom/start, atom/end, signal)
	if(QDELETED(start) || QDELETED(end) || start == end || !get_turf(start) || !get_turf(end))
		return
	for(var/datum/beam/cyberspace_trace/previous as anything in source.cyberspace_intrusion_traces)
		if(previous.origin == start && previous.target == end)
			qdel(previous)
			break
	var/datum/beam/cyberspace_trace/trace = new(start, end, icon_state = "rped_upgrade", time = 10 SECONDS, beam_color = "#ff334a", emissive = FALSE)
	trace.source_ref = WEAKREF(source)
	LAZYADD(source.cyberspace_intrusion_traces, trace)
	if(signal < 100)
		var/neutralization = source.get_character_skill_level(SKILL_NEUTRALIZATION)
		trace.reveal_amount = clamp((signal - 5 * neutralization) / 100, 0.08, 1)
		trace.reveal_step = max(0.02, 0.10 - (source.get_cyber_hacking_skill() + neutralization) * 0.01)
	trace.Start()
	return trace

/datum/beam/cyberspace_trace
	var/datum/weakref/source_ref
	var/reveal_amount = 1
	var/reveal_step

/datum/beam/cyberspace_trace/Destroy()
	var/mob/living/source = source_ref?.resolve()
	if(source)
		LAZYREMOVE(source.cyberspace_intrusion_traces, src)
	source_ref = null
	return ..()

/datum/beam/cyberspace_trace/Start()
	. = ..()
	reveal_next_step()

/datum/beam/cyberspace_trace/proc/reveal_next_step()
	if(!visuals)
		return
	visuals.alpha = round(reveal_amount * 255)
	if(reveal_amount < 1)
		reveal_amount = min(1, reveal_amount + reveal_step)
		addtimer(CALLBACK(src, PROC_REF(reveal_next_step)), 1 SECONDS, TIMER_DELETE_ME)

/// The normal beam is planar. Keep a visible endpoint on each floor until the pair meets again.
/datum/beam/cyberspace_trace/redrawing(atom/movable/mover, atom/oldloc, direction)
	if(!QDELETED(src) && !QDELETED(origin) && !QDELETED(target) && origin.z != target.z)
		Draw()
		return
	return ..()

/datum/beam/cyberspace_trace/Draw()
	var/turf/start_tile = get_turf(origin)
	var/turf/end_tile = get_turf(target)
	if(start_tile && end_tile && start_tile != end_tile && start_tile.z == end_tile.z)
		return ..()
	QDEL_LIST(elements)
	elements = list()
	last_draw_valid = FALSE
	for(var/turf/tile as anything in (list(start_tile) | list(end_tile)))
		if(!tile)
			continue
		var/obj/effect/ebeam/marker = new(tile, src)
		set_subsegment_appearance(marker)
		marker.pixel_y = 16
		elements += marker

/proc/get_cyberspace_detection_context(mob/living/source, atom/target)
	var/list/context = list(
		"summary" = "No nearby sensors amplify it.",
		"signal" = 25,
		"witnesses" = 0,
	)
	if(!target)
		return context
	var/sensor_count = 0
	var/owner_count = 0
	for(var/obj/machinery/camera/camera in range(CYBERSPACE_DETECTION_SENSOR_RANGE, target))
		if(camera.can_use())
			sensor_count++
	for(var/mob/living/nearby_living in range(CYBERSPACE_DETECTION_SENSOR_RANGE, target))
		if(nearby_living != source && nearby_living.has_neural_implant())
			owner_count++
	var/hacking_skill = source?.get_cyber_hacking_skill() || 0
	var/signal = clamp(25 + (sensor_count * 20) + (owner_count * 15) - (hacking_skill * 10), 10, 100)
	context["signal"] = signal
	context["witnesses"] = sensor_count + owner_count
	var/list/parts = list()
	if(sensor_count)
		parts += "[sensor_count] camera sensor(s)"
	if(owner_count)
		parts += "[owner_count] neural owner signature(s)"
	if(!length(parts))
		parts += "no nearby sensors"
	context["summary"] = "Detection sources: [english_list(parts)]."
	return context

/datum/cyber_ice/proc/get_attack_timer(hacking_skill = 0, is_node = FALSE, object_count = 0, infinite_timer = FALSE)
	if(is_node)
		return get_node_timer_duration(object_count, hacking_skill)
	return get_timer_duration(hacking_skill, infinite_timer)

/datum/cyber_ice/proc/get_attack_grid_size(hacking_skill = 0, is_node = FALSE, object_count = 0)
	if(is_node)
		return get_node_grid_size(object_count)
	return get_grid_size(hacking_skill)

/datum/cyber_ice/proc/get_attack_sequence_length(hacking_skill = 0, grid_size = NEURAL_INTERFACE_MIN_GRID, is_node = FALSE, object_count = 0)
	if(is_node)
		return get_node_sequence_length(object_count, hacking_skill)
	return get_sequence_length(hacking_skill, grid_size)

/datum/cyber_ice_configurator
	/// Neural interface being configured.
	var/datum/weakref/interface_ref
	/// Patient body that owns the interface.
	var/datum/weakref/patient_ref

/datum/cyber_ice_configurator/New(obj/item/organ/cyberimp/brain/neural_interface/interface, mob/living/patient)
	. = ..()
	if(interface)
		interface_ref = WEAKREF(interface)
	if(patient)
		patient_ref = WEAKREF(patient)

/datum/cyber_ice_configurator/proc/get_interface() as /obj/item/organ/cyberimp/brain/neural_interface
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = interface_ref?.resolve()
	return istype(interface) ? interface : null

/datum/cyber_ice_configurator/proc/get_patient() as /mob/living
	var/mob/living/patient = patient_ref?.resolve()
	return istype(patient) ? patient : null

/datum/cyber_ice_configurator/ui_state(mob/user)
	return GLOB.always_state

/datum/cyber_ice_configurator/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/surgeon = user
	var/mob/living/patient = get_patient()
	if(!istype(surgeon) || surgeon.incapacitated || !patient || !surgeon.Adjacent(patient) || get_interface()?.owner != patient)
		return UI_CLOSE
	return ..()

/datum/cyber_ice_configurator/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberIceConfig", "Настройка ЛЬДА")
		ui.open()

/datum/cyber_ice_configurator/ui_close(mob/user)
	qdel(src)

/datum/cyber_ice_configurator/ui_data(mob/user)
	var/list/data = list()
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = get_interface()
	var/mob/living/patient = get_patient()
	if(!interface)
		data["missing"] = TRUE
		return data
	var/datum/cyber_ice/ice = interface.get_ice()
	data["patient_name"] = patient?.real_name || patient?.name || "unknown"
	data["model"] = ice.model
	data["model_name"] = ice.model_name
	data["timer"] = ice.timer_points
	data["size"] = ice.size_points
	data["sequence"] = ice.sequence_points
	data["reserve"] = ice.reserve_points
	data["total"] = ice.get_total_points()
	data["level"] = ice.get_level()
	data["chromity_penalty"] = ice.get_chromity_penalty()
	data["effective_chromity"] = patient?.get_effective_chromity() || 0
	data["max_reserve"] = ice.get_max_reserve()
	data["current_reserve"] = ice.current_reserve
	data["timer_seconds"] = ice.get_timer_duration(0) / 10
	data["grid_size"] = ice.get_grid_size(0)
	data["sequence_length"] = ice.get_sequence_length(0, ice.get_grid_size(0))
	return data

/datum/cyber_ice_configurator/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(ui.user, state) != UI_INTERACTIVE)
		return .
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = get_interface()
	if(!interface)
		return FALSE
	var/datum/cyber_ice/ice = interface.get_ice()
	switch(action)
		if("set_distribution")
			var/timer = text2num("[params["timer"]]")
			var/size = text2num("[params["size"]]")
			var/sequence = text2num("[params["sequence"]]")
			var/reserve = text2num("[params["reserve"]]")
			var/total_points = ice.get_total_points()
			if(isnull(timer) || isnull(size) || isnull(sequence) || isnull(reserve) || min(timer, size, sequence, reserve) < 0 || round(timer) + round(size) + round(sequence) + round(reserve) != total_points)
				to_chat(ui.user, span_warning("Распредели все очки защиты. Всего доступно [total_points]."))
				return TRUE
			if(!interface.set_ice_distribution(timer, size, sequence, reserve))
				to_chat(ui.user, span_warning("Контроллер отклонил настройки."))
				return TRUE
			to_chat(ui.user, span_notice("Настройки защиты обновлены."))
			SStgui.update_uis(src)
			return TRUE
		if("restore")
			interface.restart_neural_ice()
			to_chat(ui.user, span_notice("ЛЁД пациента перезапущен."))
			SStgui.update_uis(src)
			return TRUE
		if("set_model")
			var/model = params["model"]
			if(!(model in list(CYBER_ICE_MODEL_BASIC, CYBER_ICE_MODEL_MK2, CYBER_ICE_MODEL_CORPORATE, CYBER_ICE_MODEL_IMPROVED)))
				return TRUE
			interface.set_ice_model(model)
			to_chat(ui.user, span_notice("Модель защиты заменена. Проверь распределение очков."))
			SStgui.update_uis(src)
			return TRUE
	return FALSE

/datum/cyber_ice/proc/generate_hex_pool()
	var/list/pool = list()
	var/list/generated_values = list()
	while(length(pool) < CYBER_ICE_HEX_POOL_SIZE)
		var/generated = generate_hex_number()
		if(generated_values[generated])
			continue
		generated_values[generated] = TRUE
		pool += generated
	return pool

/datum/cyber_ice/proc/generate_hex_number()
	var/static/list/hex_symbols = list("0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "A", "B", "C", "D", "E", "F")
	var/generated = ""
	for(var/symbol_index in 1 to 2)
		generated += pick(hex_symbols)
	return generated

/datum/cyber_ice/proc/generate_grid_values(grid_size, list/hex_pool)
	var/list/grid_values = list()
	var/cell_count = grid_size * grid_size
	for(var/cell_index in 1 to cell_count)
		grid_values += pick(hex_pool)
	return grid_values

/datum/cyber_ice/proc/generate_sequences(list/grid_values, sequence_length, sequence_count, grid_size = NEURAL_INTERFACE_MIN_GRID)
	var/list/generated_sequences = list()
	if(!length(grid_values))
		return generated_sequences
	sequence_length = clamp(round(sequence_length), 1, min(NEURAL_INTERFACE_MAX_SEQUENCE, length(grid_values)))
	sequence_count = clamp(round(sequence_count), 1, CYBER_ICE_MAX_SEQUENCE_COUNT)
	// Avoid duplicate objectives, but keep the requested count even on a uniform grid.
	var/list/seen = list()
	var/retries = sequence_count * 3
	while(length(generated_sequences) < sequence_count)
		var/list/trace = generate_trace(grid_size, sequence_length)
		var/list/sequence = list()
		for(var/index in trace)
			sequence += grid_values[index]
		var/signature = jointext(sequence, "-")
		if(seen[signature] && retries > 0)
			retries--
			continue
		seen[signature] = TRUE
		generated_sequences += list(sequence)
	return generated_sequences

/// Start in the top row. Backtrack instead of reusing a cell at a dead end.
/datum/cyber_ice/proc/generate_trace(grid_size, sequence_length)
	var/list/trace = list(rand(1, grid_size))
	if(!extend_trace(trace, grid_size, sequence_length))
		CRASH("Invalid ICE path of length [sequence_length] on a [grid_size]x[grid_size] board")
	return trace

/datum/cyber_ice/proc/extend_trace(list/trace, grid_size, sequence_length)
	var/count = length(trace)
	if(count >= sequence_length)
		return TRUE
	var/list/candidates = get_trace_indexes(trace[count], grid_size, trace_axis(count), trace)
	while(length(candidates))
		trace += pick_n_take(candidates)
		if(extend_trace(trace, grid_size, sequence_length))
			return TRUE
		trace.Cut(count + 1)
	return FALSE

/datum/cyber_ice/proc/trace_axis(selected_count)
	if(!selected_count)
		return null
	return (selected_count % 2) ? "vertical" : "horizontal"

/datum/cyber_ice/proc/get_trace_indexes(current_index, grid_size, axis, list/excluded_indexes)
	var/list/trace_indexes = list()
	var/current_row = CEILING(current_index / grid_size, 1)
	var/current_column = ((current_index - 1) % grid_size) + 1
	for(var/candidate_index in 1 to grid_size * grid_size)
		if(candidate_index in excluded_indexes)
			continue
		var/candidate_row = CEILING(candidate_index / grid_size, 1)
		var/candidate_column = ((candidate_index - 1) % grid_size) + 1
		if(axis == "vertical" && candidate_column == current_column)
			trace_indexes += candidate_index
		else if(axis == "horizontal" && candidate_row == current_row)
			trace_indexes += candidate_index
	return trace_indexes

/datum/cyber_ice/proc/get_sequence_count_for_skill(hacking_skill)
	return clamp(max(1, round(hacking_skill)), 1, CYBER_ICE_MAX_SEQUENCE_COUNT)

/datum/cyber_ice/proc/get_sequence_damage(completed_sequences, hacking_skill)
	completed_sequences = max(0, round(completed_sequences))
	if(completed_sequences <= 0)
		return 0
	return completed_sequences * max(1, round(hacking_skill))

/datum/cyber_ice/proc/get_ui_summary(hacking_skill = 0, is_node = FALSE, object_count = 0)
	var/grid_size = get_attack_grid_size(hacking_skill, is_node, object_count)
	return list(
		"model" = model,
		"model_name" = model_name,
		"timer" = get_attack_timer(hacking_skill, is_node, object_count),
		"grid_size" = grid_size,
		"sequence_length" = get_attack_sequence_length(hacking_skill, grid_size, is_node, object_count),
		"sequence_count" = get_sequence_count_for_skill(hacking_skill),
		"reserve" = current_reserve,
		"max_reserve" = get_max_reserve(),
		"timer_points" = timer_points,
		"size_points" = size_points,
		"sequence_points" = sequence_points,
		"reserve_points" = reserve_points,
		"total_points" = get_total_points(),
		"level" = get_level(),
		"breached" = is_breached(),
		"alarm" = alarm_triggered,
	)

/datum/cyber_ice_hack_session
	var/atom/neural_projection
	var/datum/cyberspace_session/connection
	/// Actor performing this intrusion.
	var/mob/living/hacker
	/// ICE being attacked.
	var/datum/cyber_ice/ice
	/// Physical or virtual thing represented by this ICE.
	var/atom/target
	var/hacking_skill = 0
	var/is_node = FALSE
	var/object_count = 0
	var/grid_size = NEURAL_INTERFACE_MIN_GRID
	var/sequence_length = NEURAL_INTERFACE_MIN_SEQUENCE
	var/sequence_count = 1
	var/time_limit = 0
	var/started_at = 0
	var/list/hex_pool = list()
	var/list/grid_values = list()
	var/list/sequences = list()
	var/list/selected_indexes = list()
	var/list/selected_values = list()
	var/list/completed_sequence_indexes = list()
	var/list/sequence_progress = list()
	var/list/decoy_indexes = list()
	var/alarm_risk = 0
	var/last_index = 0
	/// null before first click, then "vertical" and "horizontal" alternate.
	var/next_axis
	var/closed = FALSE
	/// Only set for a direct, adjacent connection made through a neck relay.
	var/datum/weakref/physical_relay
	var/datum/weakref/relay_contact
	var/datum/weakref/node_ref
	var/datum/weakref/node_projection_ref
	var/next_witness_check = 0
	var/list/witnesses_seen

/datum/cyber_ice_hack_session/New(mob/living/hacker, datum/cyber_ice/ice, atom/target, hacking_skill = 0, is_node = FALSE, object_count = 0)
	. = ..()
	src.hacker = hacker
	src.ice = ice
	src.target = target
	src.hacking_skill = max(0, round(hacking_skill))
	src.is_node = is_node
	src.object_count = max(0, round(object_count))
	if(ice)
		RegisterSignal(ice, COMSIG_CP13_ICE_INTERRUPT, PROC_REF(on_ice_interrupt))
	build_session()

// Practice runs the regular puzzle with a disposable defense and no world alarms.
/datum/cyber_ice_hack_session/practice/check_for_witnesses()
	return

/datum/cyber_ice_hack_session/practice/raise_alarm(reason)
	to_chat(hacker, span_warning("Тренажёр ЛЬДа · Тревога!"))
	close_attempt()
	return TRUE

/datum/cyber_ice_hack_session/practice/Destroy(force)
	var/datum/cyber_ice/defense = ice
	. = ..()
	qdel(defense)

/datum/cyber_ice_hack_session/proc/on_ice_interrupt(datum/cyber_ice/source, mob/living/intruder)
	SIGNAL_HANDLER
	if(!intruder || intruder == hacker)
		close_attempt()

/datum/cyber_ice_hack_session/proc/close_attempt()
	if(closed)
		return
	closed = TRUE
	SStgui.close_uis(src)
	qdel(src)

/datum/cyber_ice_hack_session/proc/check_for_witnesses()
	if(QDELETED(hacker) || QDELETED(target) || world.time < next_witness_check)
		return
	if(relay_contact || (!physical_relay?.resolve() && (hacker.cyberspace_session?.active || !hacker.Adjacent(target))))
		return
	next_witness_check = world.time + 3 SECONDS
	LAZYINITLIST(witnesses_seen)
	cyb_report_witnessed_offense(hacker, target, "взлом ICE", cyb_offense_corporation(target), witnesses_seen = witnesses_seen)

/datum/cyber_ice_hack_session/Destroy(force)
	if(ice)
		UnregisterSignal(ice, COMSIG_CP13_ICE_INTERRUPT)
	hacker = null
	ice = null
	neural_projection = null
	connection = null
	target = null
	hex_pool = null
	grid_values = null
	sequences = null
	selected_indexes = null
	selected_values = null
	completed_sequence_indexes = null
	sequence_progress = null
	decoy_indexes = null
	return ..()

/datum/cyber_ice_hack_session/proc/build_session()
	if(!ice)
		return
	ice.reset_alarm()
	grid_size = ice.get_attack_grid_size(hacking_skill, is_node, object_count)
	sequence_length = ice.get_attack_sequence_length(hacking_skill, grid_size, is_node, object_count)
	sequence_count = ice.get_sequence_count_for_skill(hacking_skill)
	time_limit = ice.get_attack_timer(hacking_skill, is_node, object_count)
	started_at = world.time
	hex_pool = ice.generate_hex_pool()
	grid_values = ice.generate_grid_values(grid_size, hex_pool)
	generate_new_sequences()
	if(time_limit && time_limit < INFINITY)
		addtimer(CALLBACK(src, PROC_REF(check_time_alarm)), time_limit, TIMER_DELETE_ME)

/datum/cyber_ice_hack_session/proc/generate_new_sequences()
	sequences = ice.generate_sequences(grid_values, sequence_length, sequence_count, grid_size)
	completed_sequence_indexes = list()
	generate_decoy_indexes()
	alarm_risk = 0
	reset_selection(FALSE)

/datum/cyber_ice_hack_session/proc/generate_decoy_indexes()
	decoy_indexes = list()
	var/list/candidate_indexes = list()
	for(var/cell_index in 1 to length(grid_values))
		if(value_exists_in_any_sequence(grid_values[cell_index]))
			continue
		candidate_indexes += cell_index
	var/decoy_count = min(length(candidate_indexes), max(1, round(length(grid_values) * 0.08)))
	for(var/decoy_number in 1 to decoy_count)
		var/cell_index = pick_n_take(candidate_indexes)
		decoy_indexes += "[cell_index]"

/datum/cyber_ice_hack_session/proc/remaining_time()
	if(!time_limit || time_limit >= INFINITY)
		return null
	return max(0, (started_at + time_limit - world.time) / (1 SECONDS))

/datum/cyber_ice_hack_session/proc/bind_node(datum/cyberspace_node/node, atom/projection)
	node_ref = WEAKREF(node)
	node_projection_ref = WEAKREF(projection)
	connection = hacker.cyberspace_session

/datum/cyber_ice_hack_session/proc/valid_neural_link()
	if(node_ref)
		var/datum/cyberspace_node/node = node_ref.resolve()
		var/atom/projection = node_projection_ref?.resolve()
		if(!node || !projection || !connection?.active || connection != hacker?.cyberspace_session || QDELETED(connection.avatar))
			return FALSE
		if(!cyberspace_node_is_adjacent(hacker, projection) || connection.avatar.cyberdemon_stunned_until > world.time)
			return FALSE
		if(!node.valid_projection(projection))
			return FALSE
		if(istype(projection, /obj/effect/cyberspace_object_trace) && (is_node || node.get_visual_anchor_object(projection) != target))
			return FALSE
		return is_node ? node.ice == ice : (node.has_object(target) && node.get_object_ice(target) == ice)
	if(relay_contact)
		var/datum/cyber_neural_contact/contact = relay_contact.resolve()
		var/obj/item/organ/cyberimp/utility/neck/relay = physical_relay?.resolve()
		return contact?.link_valid() && contact.hacker == hacker && relay?.owner == contact.patient && relay.is_implant_functional() && (target in view(1, contact.patient))
	if(!neural_projection && !connection)
		return TRUE
	return !QDELETED(connection) && connection == hacker?.cyberspace_session && cp13_neural_target_ice(hacker, target, neural_projection) == ice

/datum/cyber_ice_hack_session/proc/raise_alarm(reason)
	var/atom/projection = neural_projection || node_projection_ref?.resolve()
	return ice.trigger_alarm(hacker, projection || target, reason, target)

/datum/cyber_ice_hack_session/proc/check_time_alarm()
	if(closed || QDELETED(ice) || ice.is_breached())
		return FALSE
	if(!valid_neural_link())
		close_attempt()
		return FALSE
	var/remaining = remaining_time()
	if(!isnull(remaining) && remaining <= 0)
		raise_alarm("время подключения истекло")
		return FALSE
	return TRUE

/datum/cyber_ice_hack_session/proc/select_cell(cell_index)
	if(!check_time_alarm())
		return FALSE
	cell_index = text2num("[cell_index]")
	if(isnull(cell_index))
		return FALSE
	cell_index = round(cell_index)
	if(cell_index < 1 || cell_index > length(grid_values))
		return FALSE
	if("[cell_index]" in selected_indexes)
		return FALSE
	if(!is_valid_next_cell(cell_index))
		raise_alarm("нарушено направление хода")
		return TRUE
	var/selected_value = grid_values[cell_index]
	selected_indexes += "[cell_index]"
	selected_values += selected_value
	last_index = cell_index
	next_axis = ice.trace_axis(length(selected_values))
	var/advanced_sequences = advance_sequences_with_value(selected_value)
	if(!advanced_sequences)
		roll_noise_alarm(cell_index)
		if(closed)
			return TRUE
	SStgui.update_uis(src)
	return TRUE

/datum/cyber_ice_hack_session/proc/is_valid_next_cell(cell_index)
	if(!last_index)
		return cell_index >= 1 && cell_index <= grid_size
	var/last_row = CEILING(last_index / grid_size, 1)
	var/last_column = ((last_index - 1) % grid_size) + 1
	var/new_row = CEILING(cell_index / grid_size, 1)
	var/new_column = ((cell_index - 1) % grid_size) + 1
	if(next_axis == "vertical")
		return new_column == last_column
	if(next_axis == "horizontal")
		return new_row == last_row
	return TRUE

/datum/cyber_ice_hack_session/proc/value_is_in_any_sequence(value)
	for(var/sequence_index in 1 to length(sequences))
		if(is_sequence_index_completed(sequence_index))
			continue
		var/list/sequence = sequences[sequence_index]
		if(value in sequence)
			return TRUE
	return FALSE

/datum/cyber_ice_hack_session/proc/value_exists_in_any_sequence(value)
	for(var/list/sequence as anything in sequences)
		if(value in sequence)
			return TRUE
	return FALSE

/datum/cyber_ice_hack_session/proc/get_completed_sequence_count()
	return length(completed_sequence_indexes)

/datum/cyber_ice_hack_session/proc/is_sequence_index_completed(sequence_index)
	return "[sequence_index]" in completed_sequence_indexes

/// Only the first cell of a path is constrained to row one. Every subsequent
/// valid pick can advance or start any unfinished objective in this buffer.
/datum/cyber_ice_hack_session/proc/advance_sequences_with_value(value)
	var/advanced = 0
	for(var/sequence_index in 1 to length(sequences))
		if(is_sequence_index_completed(sequence_index))
			continue
		var/list/sequence = sequences[sequence_index]
		var/progress_key = "[sequence_index]"
		var/current_progress = sequence_progress[progress_key] || 0
		if(current_progress >= length(sequence))
			continue
		if(value != sequence[current_progress + 1])
			continue
		current_progress++
		sequence_progress[progress_key] = current_progress
		advanced++
		if(current_progress < length(sequence))
			continue
		completed_sequence_indexes += "[sequence_index]"
	return advanced

/datum/cyber_ice_hack_session/proc/roll_noise_alarm(cell_index)
	var/alarm_chance = 100
	var/reason = "выбрана ловушка"
	if(!("[cell_index]" in decoy_indexes))
		alarm_risk = min(100, alarm_risk + CYBER_ICE_NOISE_ALARM_STEP)
		alarm_chance = alarm_risk
		reason = "лишний символ"
	alarm_chance = clamp(alarm_chance - get_alarm_chance_reduction(), 0, 100)
	if(prob(alarm_chance))
		raise_alarm(reason)

/datum/cyber_ice_hack_session/proc/get_alarm_chance_reduction()
	var/reduction = hacking_skill * CYBER_ICE_HACKING_ALARM_REDUCTION
	if(hacker?.mind)
		reduction += round(hacker.mind.get_character_skill_check_value(SKILL_HACKING) / CYBER_ICE_HACKING_CHECK_ALARM_REDUCTION_DIVISOR)
		reduction += round(hacker.mind.get_character_perk_effectiveness(SKILL_HACKING, 1))
	return clamp(reduction, 0, 100)

/datum/cyber_ice_hack_session/proc/get_current_alarm_chance()
	return clamp(alarm_risk - get_alarm_chance_reduction() - (cy_benn()?.has_edict("benn_analysis") ? 10 : 0), 0, 100)

/datum/cyber_ice_hack_session/proc/submission_damage()
	var/damage = ice.get_sequence_damage(get_completed_sequence_count(), hacking_skill)
	if(!damage)
		return 0
	var/damage_bonus = hacker?.mind?.get_character_perk_effectiveness(SKILL_HACKING, 2) || 0
	if(damage_bonus > 0)
		damage += round(damage * (damage_bonus / 100))
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(company?.has_edict("benn_analysis") && company.is_subscribed(hacker))
		damage++
	return min(ice.current_reserve, damage)

/datum/cyber_ice_hack_session/proc/confirm_sequences()
	if(!check_time_alarm())
		return FALSE
	var/completed_count = get_completed_sequence_count()
	if(!completed_count)
		raise_alarm("нет завершённых последовательностей")
		return TRUE
	var/damage = ice.apply_reserve_damage(submission_damage())
	if(hacker)
		to_chat(hacker, span_notice("Отправлено цепочек: [completed_count]. ЛЁД потерял [damage] ед. защиты."))
	if(ice.is_breached() && hacker)
		to_chat(hacker, span_notice("ЛЁД пробит."))
		if(neural_projection)
			cp13_open_neural_target(hacker, target, neural_projection)
	close_attempt()
	return TRUE

/datum/cyber_ice_hack_session/proc/reset_selection(update_ui = TRUE)
	// Keep finished chains. Discard only the incomplete paths, never the timer or noise.
	sequence_progress = list()
	selected_indexes = list()
	selected_values = list()
	last_index = 0
	next_axis = null
	if(update_ui)
		SStgui.update_uis(src)

/datum/cyber_ice_hack_session/proc/grid_ui_data()
	var/list/cells = list()
	for(var/cell_index in 1 to length(grid_values))
		var/value = grid_values[cell_index]
		cells += list(list(
			"index" = cell_index,
			"value" = value,
			"row" = CEILING(cell_index / grid_size, 1),
			"column" = ((cell_index - 1) % grid_size) + 1,
			"selected" = ("[cell_index]" in selected_indexes),
			"playable" = !("[cell_index]" in selected_indexes) && is_valid_next_cell(cell_index),
		))
	return cells

/datum/cyber_ice_hack_session/proc/sequences_ui_data()
	var/list/sequence_data = list()
	for(var/sequence_index in 1 to length(sequences))
		var/list/sequence = sequences[sequence_index]
		sequence_data += list(list(
			"values" = sequence,
			"completed" = is_sequence_index_completed(sequence_index),
			"progress" = sequence_progress["[sequence_index]"] || 0,
		))
	return sequence_data

/datum/cyber_ice_hack_session/ui_state(mob/user)
	return GLOB.always_state

/datum/cyber_ice_hack_session/ui_status(mob/user, datum/ui_state/state)
	if(closed || user != hacker || QDELETED(ice) || ice.is_breached() || QDELETED(target) || !valid_neural_link())
		return UI_CLOSE
	if(physical_relay && !relay_contact)
		var/obj/item/organ/cyberimp/utility/neck/relay = physical_relay.resolve()
		if(user != hacker || relay?.owner != hacker || !relay.is_implant_functional() || hacker.incapacitated || !target || !(target in view(1, hacker)))
			return UI_CLOSE
	return ..()

/datum/cyber_ice_hack_session/ui_interact(mob/user, datum/tgui/ui)
	check_for_witnesses()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberIceHack", "Взлом ЛЬДА")
		ui.open()

/datum/cyber_ice_hack_session/ui_close(mob/user)
	if(!closed)
		closed = TRUE
		qdel(src)

/datum/cyber_ice_hack_session/ui_data(mob/user)
	return list(
		"grid_size" = grid_size,
		"cells" = grid_ui_data(),
		"sequences" = sequences_ui_data(),
		"selected_values" = selected_values,
		"submission_damage" = submission_damage(),
		"alarm_risk" = alarm_risk,
		"alarm_chance" = get_current_alarm_chance(),
		"alarm_reduction" = get_alarm_chance_reduction(),
		"next_axis" = next_axis,
		"time_left" = remaining_time(),
		"hacking_skill" = hacking_skill,
		"reserve" = ice?.current_reserve || 0,
		"max_reserve" = ice?.get_max_reserve() || 0,
		"breached" = ice?.is_breached() || FALSE,
	)

/datum/cyber_ice_hack_session/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return .
	if(ui_status(ui.user, state) != UI_INTERACTIVE)
		return FALSE
	switch(action)
		if("select")
			check_for_witnesses()
			return select_cell(params["index"])
		if("confirm")
			check_for_witnesses()
			return confirm_sequences()
		if("reset")
			if(!check_time_alarm())
				return FALSE
			reset_selection()
			return TRUE
	return FALSE

/proc/create_cyber_node_ice(object_count, manufacturer_diversity_bonus = 0)
	var/datum/cyber_ice/node_ice = new()
	var/base_points = max(4, round(max(1, object_count)))
	node_ice.set_even_distribution(max(4, round(base_points * (1 + max(0, manufacturer_diversity_bonus)))))
	return node_ice

/proc/create_cyber_object_ice(atom/movable/target)
	var/datum/cyber_ice/object_ice = new()
	var/max_reserve = get_cyberspace_object_ice_reserve(target)
	object_ice.max_reserve_override = max_reserve
	object_ice.current_reserve = max_reserve
	return object_ice

/proc/get_cyberspace_object_ice_reserve(atom/movable/target)
	if(istype(target, /obj/machinery/door) || istype(target, /obj/machinery/camera))
		return 1
	if(is_cyberspace_ice_hack_target(target))
		return 10
	return rand(2, 9)

/// Index by issued code for manual imports. Do not retain decommissioned devices.
GLOBAL_LIST_EMPTY(cyberpunk_network_keys_by_code)

/datum/cyberspace_cryptokey
	parent_type = /datum/cyberpunk_crypto_key
	/// Shared digital key. Objects of the same type/manufacturer/area resolve to the same key.
	var/key
	var/object_type
	var/area_type
	var/manufacturer = "independent"
	var/list/rights = list("view", "use", "control", "settings")

/datum/cyberspace_cryptokey/authorizes(required_right)
	return !required_right || (required_right in rights)

GLOBAL_LIST_EMPTY(cyberpunk_device_keys)

/proc/get_cyberpunk_device_key_type(atom/movable/target)
	if(istype(target, /obj/machinery/door))
		return /obj/machinery/door
	if(istype(target, /obj/machinery/computer) || istype(target, /obj/machinery/modular_computer))
		return /obj/machinery/computer
	return target.type

/proc/get_cyberpunk_device_key(atom/movable/target) as /datum/cyberspace_cryptokey
	if(!target)
		return null
	var/obj/machinery/rnd/server/server = target
	if(istype(server) && server.local_ice_key)
		return server.local_ice_key
	var/obj/machinery/cyberpunk_mine_store/store = target
	if(istype(store))
		if(!store.local_store_key)
			store.local_store_key = new(store, TRUE)
		return store.local_store_key
	var/object_type = get_cyberpunk_device_key_type(target)
	var/area/target_area = get_area(target)
	var/manufacturer = ckey(get_cyberspace_manufacturer(target)) || "independent"
	var/group = "[manufacturer]|[object_type]|[REF(target_area)]"
	var/obj/machinery/door/airlock/cyberpunk_corporate/door = target
	if(istype(door))
		group += "|corporate|[door.clearance]"
	var/datum/cyberspace_cryptokey/key_datum = GLOB.cyberpunk_device_keys[group]
	if(!key_datum)
		key_datum = new(target, group)
		GLOB.cyberpunk_device_keys[group] = key_datum
	return key_datum

/datum/cyberspace_cryptokey/New(atom/movable/target, group)
	. = ..()
	if(target)
		object_type = get_cyberpunk_device_key_type(target)
		var/area/target_area = get_area(target)
		area_type = target_area?.type
		manufacturer = ckey(get_cyberspace_manufacturer(target)) || "independent"
		if(!group)
			code = uppertext(copytext(md5("[manufacturer]|[object_type]|[REF(target_area)]"), 1, 21))
		name = "[target.name] / [target_area?.name]"
		owner = manufacturer
	key = code
	GLOB.cyberpunk_network_keys_by_code[code] = WEAKREF(src)

/datum/cyberspace_cryptokey/Destroy(force)
	if(GLOB.cyberpunk_network_keys_by_code[code] == weak_reference)
		GLOB.cyberpunk_network_keys_by_code -= code
	return ..()

/// A projection is only an entry point. The implant owns the breach across dives.
/proc/cp13_neural_target_ice(mob/living/hacker, mob/living/carbon/patient, atom/projection) as /datum/cyber_ice
	if(QDELETED(hacker) || !istype(patient) || QDELETED(patient) || QDELETED(projection) || patient == hacker)
		return null
	if(!hacker.cyberspace_session?.active || QDELETED(hacker.cyberspace_session.avatar) || hacker.cyberspace_session.avatar.cyberdemon_stunned_until > world.time || !cyberspace_node_is_adjacent(hacker, projection))
		return null
	if(patient.stat == DEAD || !patient.has_neural_implant())
		return null
	if(istype(projection, /mob/eye/cyberspace_avatar))
		var/mob/eye/cyberspace_avatar/avatar = projection
		if(avatar.body_ref?.resolve() != patient || !patient.cyberspace_session?.active || patient.cyberspace_session.avatar != avatar)
			return null
	else
		var/obj/effect/cyberspace_imprint_shell/imprint = projection
		if(!istype(imprint) || istype(imprint, /obj/effect/cyberspace_imprint_shell/uplink) || imprint.body_ref?.resolve() != patient || patient.is_projected_into_cyberspace())
			return null
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = patient.get_neural_interface()
	return interface.get_ice()

/proc/cp13_live_projection(mob/living/carbon/patient)
	if(patient.is_projected_into_cyberspace())
		return patient.cyberspace_session.avatar
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	return layer?.imprints[WEAKREF(patient)]

/proc/cp13_contact_memory_ice(mob/living/hacker, mob/living/carbon/patient) as /datum/cyber_ice
	if(QDELETED(hacker) || !istype(patient) || QDELETED(patient) || hacker == patient || hacker.incapacitated || hacker.is_projected_into_cyberspace() || hacker.engram_link?.echo)
		return null
	if(patient.stat == DEAD || !patient.has_neural_implant() || !hacker.Adjacent(patient))
		return null
	return patient.get_neural_interface()?.get_ice()

/proc/cp13_open_neural_target(mob/living/hacker, mob/living/carbon/patient, atom/projection, memory_permission)
	var/physical = projection == patient && memory_permission
	var/datum/cyber_ice/ice = physical ? cp13_contact_memory_ice(hacker, patient) : cp13_neural_target_ice(hacker, patient, projection)
	if(!ice)
		if(hacker)
			to_chat(hacker, span_warning("Нет связи с нейроинтерфейсом цели."))
		return
	if(memory_permission)
		cy_benn_memory_notice(hacker, patient, !physical)
	if(!ice.is_breached())
		if(memory_permission)
			return FALSE
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = patient.get_neural_interface()
		if(!interface.start_ice_hack(hacker, projection = projection))
			to_chat(hacker, span_warning("Не удалось открыть сеанс взлома нейроинтерфейса."))
			return FALSE
		to_chat(hacker, span_notice("Начат взлом личного ЛЬДа."))
		return TRUE
	var/datum/cyber_neural_contact/contact = new(hacker, patient, projection, ice)
	if(memory_permission)
		contact.show_memory = TRUE
		contact.memory_permission = memory_permission
		contact.memory_until = world.time + 30 SECONDS
	contact.ui_interact(hacker)
	to_chat(hacker, span_notice("Связь с нейроинтерфейсом установлена."))
	return TRUE

/datum/cyber_neural_contact
	var/mob/living/hacker
	var/mob/living/carbon/patient
	var/atom/projection
	var/datum/cyberspace_session/connection
	var/datum/cyber_ice/ice
	var/revision
	var/tapping = FALSE
	var/obj/item/organ/controlled
	var/control_mode
	var/image/false_marker
	var/client/marker_recipient
	var/memory_permission
	var/memory_until
	var/show_memory = FALSE

/datum/cyber_neural_contact/New(mob/living/hacker, mob/living/carbon/patient, atom/projection, datum/cyber_ice/ice)
	. = ..()
	src.hacker = hacker
	src.patient = patient
	src.projection = projection
	connection = hacker.cyberspace_session
	src.ice = ice
	revision = ice.revision
	RegisterSignal(ice, COMSIG_CP13_ICE_INTERRUPT, PROC_REF(on_restart))
	RegisterSignals(hacker, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(disconnect))
	RegisterSignals(patient, list(COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING), PROC_REF(disconnect))
	RegisterSignal(patient, COMSIG_LIVING_RESIST, PROC_REF(resist_control))
	if(connection)
		RegisterSignal(connection, COMSIG_QDELETING, PROC_REF(disconnect))
		if(connection.avatar)
			RegisterSignal(connection.avatar, COMSIG_MOVABLE_MOVED, PROC_REF(check_range))
	if(projection == patient)
		RegisterSignal(hacker, COMSIG_MOVABLE_MOVED, PROC_REF(check_range))
		RegisterSignal(patient, COMSIG_MOVABLE_MOVED, PROC_REF(check_range))
	else if(projection)
		RegisterSignal(projection, COMSIG_MOVABLE_MOVED, PROC_REF(check_range))
		RegisterSignal(projection, COMSIG_QDELETING, PROC_REF(disconnect))

/datum/cyber_neural_contact/proc/resist_control(datum/source)
	SIGNAL_HANDLER
	if(!controlled && !tapping)
		return
	stop_control()
	end_tap()
	if(ice)
		ice.next_implant_fault = max(ice.next_implant_fault, world.time + 3 SECONDS)
	to_chat(patient, span_notice("Ты прерываешь перехват нейросигнала."))
	to_chat(hacker, span_warning("Цель прервала перехват."))

/datum/cyber_neural_contact/proc/check_range(datum/source)
	SIGNAL_HANDLER
	if(!link_valid())
		disconnect()

/datum/cyber_neural_contact/proc/disconnect(datum/source)
	SIGNAL_HANDLER
	stop_control()
	end_tap()
	SStgui.close_uis(src)
	if(!QDELETED(src))
		qdel(src)

/datum/cyber_neural_contact/proc/on_restart(datum/cyber_ice/source, mob/living/intruder)
	SIGNAL_HANDLER
	if(!intruder)
		disconnect()

/datum/cyber_neural_contact/Destroy(force)
	if(ice)
		UnregisterSignal(ice, COMSIG_CP13_ICE_INTERRUPT)
	stop_control()
	end_tap()
	connection = null
	ice = null
	hacker = null
	patient = null
	projection = null
	return ..()

/datum/cyber_neural_contact/ui_state(mob/user)
	return GLOB.always_state

/datum/cyber_neural_contact/proc/link_valid()
	if(QDELETED(hacker) || QDELETED(ice) || ice.revision != revision || !ice.is_breached())
		return FALSE
	if(projection == patient)
		return memory_permission && world.time < memory_until && cp13_contact_memory_ice(hacker, patient) == ice
	return hacker.cyberspace_session == connection && cp13_neural_target_ice(hacker, patient, projection) == ice

/datum/cyber_neural_contact/ui_status(mob/user, datum/ui_state/state)
	if(user != hacker || !link_valid())
		return UI_CLOSE
	return ..()

/datum/cyber_neural_contact/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberIceHack", "Нейроинтерфейс")
		ui.open()

/datum/cyber_neural_contact/ui_close(mob/user)
	qdel(src)

/datum/cyber_neural_contact/proc/available_implants()
	var/list/result = list()
	for(var/obj/item/organ/organ as anything in patient.organs)
		if((organ.organ_flags & ORGAN_HIDDEN) || organ.slot == ORGAN_SLOT_NEURAL_IMPLANT || organ.slot == ORGAN_SLOT_BRAIN)
			continue
		// Inert plating and teeth have no addressable electronics.
		if(organ.type in list(/obj/item/organ/cyberimp/utility/chest, /obj/item/organ/cyberimp/utility/belly, /obj/item/organ/cyberimp/utility/eyelids))
			continue
		if(istype(organ, /obj/item/organ/cyberimp/utility/jaw) || istype(organ, /obj/item/organ/cyberimp/mouth/fangs))
			continue
		if(istype(organ, /obj/item/organ/cyberimp/utility/skull) && !istype(organ, /obj/item/organ/cyberimp/utility/skull/chitin) && !istype(organ, /obj/item/organ/cyberimp/utility/skull/opticamo_surface))
			continue
		if(istype(organ, /obj/item/organ/cyberimp) || IS_ROBOTIC_ORGAN(organ))
			result += organ
	return result

/datum/cyber_neural_contact/ui_data(mob/user)
	var/list/implants = list()
	if(controlled && (!controlled.can_use_chrome_effects() || patient.cyberdemon_implants_blocked()))
		stop_control()
	for(var/obj/item/organ/implant as anything in available_implants())
		var/list/commands = list()
		var/list/options = implant_commands(implant)
		for(var/id in options)
			commands += list(list("id" = id, "label" = options[id]))
		implants += list(list("id" = REF(implant), "name" = implant.name, "failed" = implant.is_implant_broken(), "mode" = implant.cp13_signal_mode, "commands" = commands))
	return list(
		"contact" = TRUE,
		"physical" = projection == patient,
		"target" = projection.name,
		"exposed" = ice.neural_exposed,
		"tapping" = tapping,
		"control" = controlled?.name,
		"arms" = has_drive(FALSE),
		"legs" = has_drive(TRUE),
		"memory" = show_memory ? memory_data() : null,
		"permission" = world.time < memory_until ? memory_permission : null,
		"cooldown" = max(0, CEILING((ice.next_implant_fault - world.time) / (1 SECONDS), 1)),
		"implants" = implants,
	)

/datum/cyber_neural_contact/proc/end_tap()
	if(tapping && !QDELETED(connection) && !QDELETED(patient) && hacker?.cyberspace_session == connection)
		connection.end_sensory_tap(WEAKREF(patient))
	tapping = FALSE

/datum/cyber_neural_contact/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(ui.user, state) != UI_INTERACTIVE)
		return .
	if(projection == patient && action != "plant" && action != "erase")
		return FALSE
	switch(action)
		if("memory")
			if(params["open"] && !show_memory)
				cy_benn_memory_notice(hacker, patient, TRUE)
			show_memory = !!params["open"]
			return TRUE
		if("copy", "erase", "plant")
			if(projection != patient && action != "copy")
				cy_benn_memory_notice(hacker, patient, TRUE)
			return memory_action(action, params)
		if("stop")
			stop_control()
			end_tap()
			return TRUE
		if("drive", "command")
			if(world.time < ice.next_implant_fault)
				return FALSE
			ice.next_implant_fault = world.time + (action == "drive" ? 1 SECONDS : 3 SECONDS)
			if(action == "drive")
				if(!drive(params["command"]))
					hacker?.balloon_alert(hacker, "привод не сработал")
				return TRUE
			for(var/obj/item/organ/implant as anything in available_implants())
				if(REF(implant) != params["id"])
					continue
				var/command = params["command"]
				if(!issue_command(implant, command, params["text"]))
					hacker?.balloon_alert(hacker, "команда отклонена")
				return TRUE
			return FALSE
		if("brain")
			if(!ice.expose_brain())
				return FALSE
			to_chat(patient, span_userdanger("Взломана нейрозащита! Враждебные демоны усилены вдвое. Перезапусти ЛЁД."))
			return TRUE
		if("tap")
			if(tapping || !hacker.client || hacker.client.eye == patient || world.time < ice.next_implant_fault)
				return FALSE
			tapping = TRUE
			hacker.reset_perspective(patient)
			hacker.update_sight()
			addtimer(CALLBACK(src, PROC_REF(end_tap)), CYBERSPACE_IMPRINT_SENSOR_TAP_DURATION, TIMER_UNIQUE | TIMER_OVERRIDE | TIMER_DELETE_ME)
			return TRUE
		if("fault")
			if(world.time < ice.next_implant_fault)
				return FALSE
			for(var/obj/item/organ/implant as anything in available_implants())
				if(REF(implant) != params["id"] || (implant.organ_flags & ORGAN_FAILING))
					continue
				ice.next_implant_fault = world.time + 3 SECONDS
				to_chat(patient, span_userdanger("Сетевое вмешательство! Сбой импланта «[implant.name]»."))
				implant.emp_act(EMP_LIGHT)
				if(!QDELETED(implant))
					implant.apply_organ_damage(5)
				return TRUE
	return FALSE


/// Only expose commands for the installed hardware. Rebuilt on every request.
/datum/cyber_neural_contact/proc/implant_commands(obj/item/organ/implant)
	var/list/options = list()
	var/obj/item/organ/cyberimp/chrome = implant
	if(implant.owner != patient || !implant.can_use_chrome_effects() || implant.implant_power_off || implant.is_implant_disabled())
		return options
	if(istype(implant, /obj/item/organ/lungs))
		options["breath"] = "Остановить дыхание"
	if(istype(implant, /obj/item/organ/heart))
		options["rhythm"] = "Сбить ритм"
	if(istype(implant, /obj/item/organ/stomach))
		options["vomit"] = "Вызвать рвоту"
	if(istype(implant, /obj/item/organ/tongue))
		options["say"] = "Произнести"
	if(istype(implant, /obj/item/organ/eyes))
		options["blind"] = "Затемнить зрение"
	if(istype(implant, /obj/item/organ/ears))
		options["deaf"] = "Заглушить слух"
		options["listen"] = "Подслушать"
	if(istype(implant, /obj/item/organ/cyberimp/ears/radio_scanner) && chrome.get_skill_interface_active())
		options["radio"] = "Перехватить эфир"
	if(istype(implant, /obj/item/organ/cyberimp/ears/recorder))
		var/obj/item/organ/cyberimp/ears/recorder/recorder = implant
		if(length(recorder.transcript))
			options["transcript"] = "Скачать запись"
	if(istype(implant, /obj/item/organ/cyberimp/chest/biomonitor))
		if(implant.reagents?.total_volume)
			options["inject"] = "Израсходовать дозу"
		options["spoof"] = "Ложная тревога"
	if(istype(implant, /obj/item/organ/cyberimp/eyes/hud) || istype(implant, /obj/item/organ/cyberimp/eyes/sentry) || istype(implant, /obj/item/organ/eyes/robotic/thermals))
		options["spoof"] = "Подменить метку"
	if(istype(implant, /obj/item/organ/cyberimp/chest/metabolism_booster))
		options["fast"] = "Ускорить обмен"
		options["slow"] = "Замедлить обмен"
	if(istype(implant, /obj/item/organ/cyberimp/brain/neurostabilizer))
		options["invert"] = "Усилить стресс"
	if(istype(implant, /obj/item/organ/cyberimp/ears/stress_analyzer))
		options["invert"] = "Инвертировать показания"
	if(istype(implant, /obj/item/organ/cyberimp/brain/surgical_processor))
		options["invert"] = "Скрыть доступные процедуры"
	if(istype(implant, /obj/item/organ/cyberimp/brain/operating_system/cyberdeck))
		options["block"] = "Блокировать запуск"
	else if(istype(implant, /obj/item/organ/cyberimp/brain/operating_system) || istype(implant, /obj/item/organ/cyberimp/utility/skull/opticamo_surface) || istype(implant, /obj/item/organ/cyberimp/brain/anti_drop))
		options["toggle"] = chrome.get_skill_interface_active() ? "Отключить" : "Включить"
	if(istype(implant, /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice))
		var/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/shield = implant
		if(COOLDOWN_FINISHED(shield, shield_recharge))
			options["drain"] = "Разрядить Self-ICE"
	if(istype(implant, /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk))
		options["off"] = "Занять память"
	if(istype(implant, /obj/item/organ/cyberimp/mouth/air_reserve))
		options["purge"] = "Стравить воздух"
	if(istype(implant, /obj/item/organ/cyberimp/chest/adrenaline_booster))
		options["toggle"] = "Запустить выброс"
	if(istype(implant, /obj/item/organ/cyberimp/leg/vertical_booster))
		options["toggle"] = "Прыгнуть"
	if(istype(implant, /obj/item/organ/cyberimp/leg/skate_foot))
		options["skate"] = "Рывок вперёд"
	if(istype(implant, /obj/item/organ/cyberimp/arm/toolkit))
		var/obj/item/organ/cyberimp/arm/toolkit/kit = implant
		if(kit.active_item?.loc == patient)
			options["retract"] = "Убрать [kit.active_item.name]"
		else
			for(var/obj/item/tool in kit)
				options["extend_[REF(tool)]"] = "Выдвинуть [tool.name]"
	if(istype(implant, /obj/item/organ/cyberimp/chest/subdermal_pocket))
		for(var/obj/item/stored in implant)
			options["eject_[REF(stored)]"] = "Выбросить [stored.name]"
	if(istype(implant, /obj/item/organ/cyberimp/utility/neck))
		for(var/obj/device in view(1, patient))
			if(is_cyberspace_ice_hack_target(device))
				options["relay_[REF(device)]"] = "ЛЁД • [device.name]"
	var/static/list/suppressible = typecacheof(list(
		/obj/item/organ/liver,
		/obj/item/organ/stomach,
		/obj/item/organ/cyberimp/brain/pain_editor,
		/obj/item/organ/cyberimp/brain/anti_stun,
		/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov,
		/obj/item/organ/cyberimp/leg/speed,
		/obj/item/organ/cyberimp/leg/silent_step,
		/obj/item/organ/cyberimp/leg/grip_foot,
		/obj/item/organ/cyberimp/leg/lynx_paws,
		/obj/item/organ/cyberimp/utility/skull/chitin,
		/obj/item/organ/cyberimp/mouth/nasal_filter,
		/obj/item/organ/cyberimp/chest/bioconditioner,
		/obj/item/organ/cyberimp/chest/ipc_upgrade/shield,
		/obj/item/organ/cyberimp/chest/ipc_upgrade/repair,
		/obj/item/organ/cyberimp/chest/nutriment,
		/obj/item/organ/cyberimp/chest/reviver,
		/obj/item/organ/cyberimp/chest/blood_pump,
		/obj/item/organ/cyberimp/chest/spine,
		/obj/item/organ/cyberimp/chest/blackrock_reverse_cordial,
		/obj/item/organ/cyberimp/arm/smart_link,
		/obj/item/organ/cyberimp/arm/tactile_boost,
		/obj/item/organ/cyberimp/arm/shock_absorber,
	))
	if(is_type_in_typecache(implant, suppressible))
		options["off"] = "Подавить"
	if(implant.cp13_signal_mode)
		options -= implant.cp13_signal_mode
	return options


/datum/cyber_neural_contact/proc/issue_command(obj/item/organ/implant, command, phrase)
	if(!link_valid() || !istext(command) || patient.cyberdemon_implants_blocked() || !(implant in available_implants()))
		return FALSE
	if(!implant_commands(implant)[command])
		return FALSE
	log_game("[key_name(hacker)] used [command] on [implant] of [key_name(patient)].")
	switch(command)
		if("off", "block", "fast", "slow", "invert")
			if(!ice.override_organ(implant, command))
				return FALSE
			to_chat(patient, span_warning("Параметры импланта «[implant.name]» изменены извне. Для сброса перезапусти ЛЁД."))
			return TRUE
		if("breath", "rhythm", "blind", "deaf", "listen", "radio", "spoof")
			return start_control(implant, command)
		if("say")
			if(!istext(phrase) || patient.stat != CONSCIOUS || patient.incapacitated)
				return FALSE
			phrase = trim(copytext_char(phrase, 1, 121))
			// Only plain local speech. Don't feed emote, radio or command prefixes into say().
			var/static/regex/plain_speech = regex(@"^[а-яА-ЯёЁa-zA-Z0-9]")
			if(!plain_speech.Find(phrase))
				return FALSE
			log_game("[key_name(hacker)] forced [key_name(patient)] to say [html_encode(phrase)].")
			patient.say(phrase, forced = "нейроперехват [key_name(hacker)]")
			return TRUE
		if("vomit")
			patient.vomit()
			return TRUE
		if("inject")
			var/obj/item/organ/cyberimp/chest/biomonitor/monitor = implant
			return monitor.inject_reserve()
		if("purge")
			var/obj/item/organ/cyberimp/mouth/air_reserve/reserve = implant
			reserve.stop_air_supply(patient)
			reserve.refill_remaining = 60
			return TRUE
		if("drain")
			var/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/shield = implant
			COOLDOWN_START(shield, shield_recharge, shield.shield_cooldown)
			to_chat(patient, span_warning("Self-ICE • принудительная перезарядка."))
			return TRUE
		if("toggle")
			var/obj/item/organ/cyberimp/chrome = implant
			var/was_active = chrome.get_skill_interface_active()
			chrome.ui_action_click(patient, null)
			if(istype(chrome, /obj/item/organ/cyberimp/leg/vertical_booster) || istype(chrome, /obj/item/organ/cyberimp/chest/adrenaline_booster))
				return TRUE
			return was_active != chrome.get_skill_interface_active()
		if("skate")
			var/obj/item/organ/cyberimp/leg/skate_foot/skate = implant
			if(skate.skating || !can_step())
				return FALSE
			skate.ui_action_click()
			return skate.skating && step(patient, patient.dir)
		if("transcript")
			var/obj/item/organ/cyberimp/ears/recorder/recorder = implant
			if(!hacker.mind || !length(recorder.transcript))
				return FALSE
			var/note = recorder.transcript.Join(" • ")
			return hacker.import_cyberpunk_memory_record(null, list("kind" = "note", "value" = note))
		if("retract")
			var/obj/item/organ/cyberimp/arm/toolkit/kit = implant
			kit.Retract()
			return TRUE
	if(istype(implant, /obj/item/organ/cyberimp/arm/toolkit))
		var/obj/item/organ/cyberimp/arm/toolkit/kit = implant
		for(var/obj/item/tool in kit)
			if(command == "extend_[REF(tool)]")
				kit.Extend(tool)
				return kit.active_item == tool
	if(istype(implant, /obj/item/organ/cyberimp/chest/subdermal_pocket))
		for(var/obj/item/stored in implant)
			if(command == "eject_[REF(stored)]")
				return stored.forceMove(patient.drop_location())
	if(istype(implant, /obj/item/organ/cyberimp/utility/neck))
		var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
		for(var/obj/device in view(1, patient))
			if(command != "relay_[REF(device)]" || !is_cyberspace_ice_hack_target(device))
				continue
			for(var/datum/cyberspace_node/node as anything in layer?.nodes)
				if(node.source_z != device.z || !(device in node.get_live_objects()))
					continue
				if(node.has_object_access(hacker, device, "use") || !implant.try_cp13_implant_energy())
					return FALSE
				var/datum/cyber_ice_hack_session/session = new(hacker, node.get_object_ice(device), device, hacker.get_cyber_hacking_skill())
				session.physical_relay = WEAKREF(implant)
				session.relay_contact = WEAKREF(src)
				session.ui_interact(hacker)
				return TRUE
	return FALSE

/datum/cyber_neural_contact/proc/controls(obj/item/organ/implant, mode)
	return controlled == implant && control_mode == mode && implant.owner == patient && !implant.is_implant_broken() && link_valid()

/// One live stream per target. An old timer must never shut down a subsequent stream.
/datum/cyber_neural_contact/proc/start_control(obj/item/organ/implant, mode)
	ice.live_control?.stop_control()
	ice.live_control = src
	controlled = implant
	implant.cp13_controller = src
	control_mode = mode
	RegisterSignals(implant, list(COMSIG_ORGAN_REMOVED, COMSIG_QDELETING), PROC_REF(stop_control))
	switch(mode)
		if("blind")
			patient.become_blind(REF(src))
		if("deaf")
			ADD_TRAIT(patient, TRAIT_DEAF, REF(src))
		if("listen", "radio")
			RegisterSignal(patient, COMSIG_MOVABLE_HEAR, PROC_REF(intercept_speech))
		if("spoof")
			if(!spoof_indicator(implant))
				stop_control()
				return FALSE
		if("rhythm")
			to_chat(patient, span_userdanger("Сердце сбивается с ритма!"))
		if("breath")
			to_chat(patient, span_userdanger("Дыхательный привод заблокирован!"))
	addtimer(CALLBACK(src, PROC_REF(stop_control)), 8 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE | TIMER_DELETE_ME)
	return TRUE

/datum/cyber_neural_contact/proc/stop_control(datum/source)
	SIGNAL_HANDLER
	if(!controlled)
		return
	UnregisterSignal(controlled, list(COMSIG_ORGAN_REMOVED, COMSIG_QDELETING))
	controlled.cp13_controller = null
	controlled = null
	if(ice?.live_control == src)
		ice.live_control = null
	if(marker_recipient && false_marker)
		marker_recipient.images -= false_marker
	marker_recipient = null
	false_marker = null
	if(patient)
		switch(control_mode)
			if("blind")
				patient.cure_blind(REF(src))
			if("deaf")
				REMOVE_TRAIT(patient, TRAIT_DEAF, REF(src))
			if("listen", "radio")
				UnregisterSignal(patient, COMSIG_MOVABLE_HEAR)
	control_mode = null

/datum/cyber_neural_contact/proc/intercept_speech(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	if(!controlled || !controls(controlled, control_mode) || HAS_TRAIT(patient, TRAIT_DEAF) || !patient.has_language(hearing_args[HEARING_LANGUAGE]))
		return
	if(control_mode == "radio")
		var/obj/item/organ/cyberimp/ears/radio_scanner/scanner = controlled
		if(!scanner.get_skill_interface_active() || !scanner.receiver || scanner.receiver.get_frequency() != hearing_args[HEARING_RADIO_FREQ])
			return
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	var/message = hearing_args[HEARING_RAW_MESSAGE]
	if(speaker && istext(message))
		to_chat(hacker, span_notice("Перехват • [html_encode(speaker.name)] — [html_encode(message)]"))

/datum/cyber_neural_contact/proc/spoof_indicator(obj/item/organ/implant)
	if(!patient.client)
		return FALSE
	var/atom/subject
	var/label = "ЦЕЛЬ"
	if(istype(implant, /obj/item/organ/cyberimp/chest/biomonitor))
		subject = patient
		label = "ПУЛЬС 190"
		to_chat(patient, span_userdanger("Biomonitor • Критическая тахикардия!"))
	else if(istype(implant, /obj/item/organ/cyberimp/eyes/hud/diagnostic))
		subject = locate(/obj/machinery) in view(6, patient)
		label = "СБОЙ"
	else if(istype(implant, /obj/item/organ/cyberimp/eyes/hud))
		for(var/mob/living/carbon/person in view(6, patient))
			if(person != patient)
				subject = person
				break
		label = istype(implant, /obj/item/organ/cyberimp/eyes/hud/medical) ? "КРИТ" : "РОЗЫСК"
	else
		for(var/turf/open/tile in view(5, patient))
			if(get_dist(patient, tile) >= 2 && !(locate(/mob/living) in tile))
				subject = tile
				break
		if(istype(implant, /obj/item/organ/eyes/robotic/thermals))
			label = "37°C"
	if(!subject)
		return FALSE
	marker_recipient = patient.client
	if(istype(implant, /obj/item/organ/cyberimp/eyes/sentry))
		false_marker = image('icons/obj/supplypods_32x32.dmi', subject, "LZ", FLY_LAYER)
		false_marker.color = istype(implant, /obj/item/organ/cyberimp/eyes/sentry/stalker) ? "#ff6348" : "#25d9ed"
		marker_recipient.images += false_marker
		return TRUE
	false_marker = image(loc = subject, layer = FLY_LAYER)
	false_marker.maptext_width = 96
	false_marker.maptext_x = -32
	false_marker.maptext_y = isturf(subject) ? 8 : 32
	false_marker.maptext = "<center><b><font color='#ff3344'>[label]</font></b></center>"
	marker_recipient.images += false_marker
	return TRUE

/datum/cyber_neural_contact/proc/has_drive(legs)
	for(var/obj/item/bodypart/limb as anything in patient.bodyparts)
		if(!(limb.bodytype & BODYTYPE_ROBOTIC) || limb.bodypart_disabled)
			continue
		if(legs && (limb.body_zone == BODY_ZONE_L_LEG || limb.body_zone == BODY_ZONE_R_LEG))
			return TRUE
		if(!legs && (limb.body_zone == BODY_ZONE_L_ARM || limb.body_zone == BODY_ZONE_R_ARM))
			return TRUE
	return FALSE

/datum/cyber_neural_contact/proc/can_step()
	return isturf(patient.loc) && !patient.anchored && !patient.buckled && !patient.incapacitated && (patient.mobility_flags & MOBILITY_MOVE)

/datum/cyber_neural_contact/proc/drive(command)
	if(!link_valid() || !istext(command) || patient.incapacitated || patient.cyberdemon_implants_blocked())
		return FALSE
	var/static/list/directions = list("north" = NORTH, "south" = SOUTH, "east" = EAST, "west" = WEST)
	if(directions[command])
		return has_drive(TRUE) && can_step() && step(patient, directions[command])
	if(!has_drive(FALSE) || !(patient.mobility_flags & MOBILITY_USE) || (command == "take" && !(patient.mobility_flags & MOBILITY_PICKUP)))
		return FALSE
	for(var/obj/item/bodypart/arm as anything in patient.hand_bodyparts)
		if(!arm || !(arm.bodytype & BODYTYPE_ROBOTIC) || arm.bodypart_disabled)
			continue
		var/obj/item/held = patient.held_items[arm.held_index]
		if(command == "drop" && held)
			if(patient.dropItemToGround(held))
				return TRUE
		if(command == "take" && !held && isturf(patient.loc))
			for(var/obj/item/loose in get_step(patient, patient.dir))
				if(loose.anchored || loose.invisibility || (loose.item_flags & ABSTRACT) || !patient.Adjacent(loose))
					continue
				if(patient.active_hand_index != arm.held_index)
					patient.swap_hand(arm.held_index)
				if(patient.active_hand_index != arm.held_index)
					return FALSE
				loose.attack_hand(patient)
				return TRUE
	return FALSE


/// Deliberately omit the backing key, demon datum and all other raw values.
/datum/cyber_neural_contact/proc/memory_data()
	var/list/rows = list()
	if(!patient.mind)
		return rows
	var/list/entries = patient.get_cyberpunk_memory_choices()
	for(var/id in entries)
		var/list/entry = entries[id]
		var/kind = entry["kind"]
		rows += list(list(
			"id" = id, "kind" = kind, "label" = entry["label"], "detail" = entry["detail"], "preview" = entry["preview"],
			"erasable" = kind == "note" || kind == "identity" || kind == "story" || (kind == "citylink" && entry["detail"] != patient.mind.citylink_key),
		))
	// CityLink is voice-only. Messages are stored on the owner's personal computer.
	for(var/obj/item/modular_computer/computer in patient.contents)
		if(!computer.saved_identification || computer.saved_identification != patient.real_name)
			continue
		var/datum/computer_file/program/messenger/messenger = locate() in computer.stored_files
		for(var/chat_id in messenger?.saved_chats)
			var/datum/pda_chat/chat = messenger.saved_chats[chat_id]
			if(!istype(chat))
				continue
			var/list/lines = list()
			for(var/datum/pda_message/message as anything in chat.messages)
				lines += "[message.timestamp] [message.outgoing ? "→" : "←"] [message.message]"
			if(length(lines))
				rows += list(list("id" = "chat:[REF(chat)]", "kind" = "chat", "label" = chat.cached_name, "preview" = lines.Join("\n")))
	return rows

/datum/cyber_neural_contact/proc/memory_action(action, list/params)
	if(!show_memory || !link_valid() || !hacker.mind || !patient.mind)
		return FALSE
	var/permission = world.time < memory_until ? memory_permission : null
	if(action == "plant")
		if(permission != CYBER_DEMON_EFFECT_PLANT_MEMORY || !istext(params["text"]))
			return FALSE
		var/phrase = trim(sanitize(copytext_char(params["text"], 1, 241), apply_ic_filter = TRUE))
		if(!length(phrase))
			return FALSE
		var/area/place = get_area(patient)
		var/list/story = list("name" = phrase, "quality" = 1, "area" = place?.name)
		if(!patient.import_cyberpunk_memory_record("story:[md5("[phrase]|1")]", list("kind" = "story", "value" = story)))
			return FALSE
		log_game("[key_name(hacker)] implanted a memory in [key_name(patient)]: [phrase]")
	else
		var/id = params["id"]
		if(!istext(id))
			return FALSE
		var/list/entry = patient.get_cyberpunk_memory_choices()[id]
		if(!entry)
			return FALSE
		if(action == "copy")
			if(!copy_entry(id, entry))
				hacker.balloon_alert(hacker, "не удалось скопировать")
				return FALSE
			hacker.balloon_alert(hacker, "запись скопирована")
			return TRUE
		if(action != "erase" || permission != CYBER_DEMON_EFFECT_ERASE_MEMORY || !erase_entry(id, entry))
			return FALSE
		log_game("[key_name(hacker)] erased a [entry["kind"]] memory of [key_name(patient)].")
	memory_permission = null
	memory_until = 0
	hacker.balloon_alert(hacker, "память изменена")
	return TRUE

/datum/cyber_neural_contact/proc/copy_entry(id, list/entry)
	switch(entry["kind"])
		if("cryptokey")
			var/datum/cyberpunk_crypto_key/key = entry["value"]
			return hacker.remember_cyberpunk_crypto_key(key)
		if("demon")
			var/obj/item/clothing/gloves/cyberdeck/deck = hacker.get_cyberpunk_memory_deck() || find_held_cyberdeck(hacker)
			if(!deck)
				to_chat(hacker, span_warning("Для копирования демона нужна кибердека."))
				return FALSE
			for(var/datum/cyberspace_demon/installed as anything in deck.demons)
				if(installed.get_memory_archive_id() == id)
					return FALSE
			var/datum/cyberspace_demon/original = entry["value"]
			var/datum/cyberspace_demon/duplicate = original.copy()
			duplicate.memory_archive_id = id
			if(deck.store_demon(duplicate, hacker))
				return TRUE
			qdel(duplicate)
			return FALSE
	return hacker.import_cyberpunk_memory_record(id, entry)

/datum/cyber_neural_contact/proc/erase_entry(id, list/entry)
	var/datum/mind/mind = patient.mind
	switch(entry["kind"])
		if("note")
			LAZYREMOVE(mind.cyberpunk_memory_notes, entry["value"])
		if("citylink")
			var/address = entry["detail"]
			if(address == mind.citylink_key)
				return FALSE
			LAZYREMOVE(mind.citylink_contacts, address)
		if("identity")
			LAZYREMOVE(mind.cyberpunk_archived_observations, id)
			for(var/key in patient.memory_holder)
				if(patient.memory_holder[key] == entry["value"])
					patient.memory_holder -= key
					break
		if("story")
			LAZYREMOVE(mind.cyberpunk_archived_stories, id)
			for(var/key in mind.memories)
				var/datum/memory/memory = mind.memories[key]
				if(id == "story:[md5("[memory.name]|[memory.story_value]")]")
					mind.wipe_memory_type(key)
					break
		else
			return FALSE
	return TRUE

#undef COMSIG_CP13_ICE_INTERRUPT
