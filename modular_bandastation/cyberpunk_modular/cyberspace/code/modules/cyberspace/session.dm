// Cyberpunk 13 cyberspace: avatar projection and session runtime.
// Split from cyberimp internals; keep gameplay logic out of organ item definitions.

/mob/eye/cyberspace_avatar
	name = "cyberspace avatar"
	desc = "A projected digital body."
	invisibility = 0
	mouse_opacity = MOUSE_OPACITY_ICON
	alpha = CYBERSPACE_AVATAR_ALPHA
	color = "#18d8ff"
	var/datum/weakref/body_ref
	var/datum/cyberspace_session/session
	var/obj/effect/cyberspace_avatar_shell/avatar_shell
	var/last_moved = 0
	var/move_delay = 1
	var/cyberdemon_stunned_until = 0

/mob/eye/cyberspace_avatar/Destroy()
	release_body()
	QDEL_NULL(avatar_shell)
	session = null
	body_ref = null
	return ..()

/mob/eye/cyberspace_avatar/update_remote_sight(mob/living/user)
	user.set_invis_see(SEE_INVISIBLE_LIVING)
	user.set_sight(SEE_TURFS|SEE_MOBS|SEE_OBJS)
	user.lighting_cutoff = LIGHTING_CUTOFF_FULLBRIGHT
	user.sync_lighting_plane_cutoff()
	return TRUE

/mob/eye/cyberspace_avatar/GetSource()
	return body_ref?.resolve() || src

/mob/eye/cyberspace_avatar/get_message_chat_color()
	var/mob/living/body = body_ref?.resolve()
	return body?.get_message_chat_color()

/mob/eye/cyberspace_avatar/proc/assign_body(mob/living/new_body, datum/cyberspace_session/new_session)
	if(!new_body)
		return FALSE
	body_ref = WEAKREF(new_body)
	session = new_session
	appearance = cyberspace_body_appearance(new_body)
	alpha = get_mode_alpha(new_session?.mode)
	color = get_mode_color(new_session?.mode)
	name = new_body.get_cyberspace_avatar_name(new_session?.mode || CYBERSPACE_MODE_AVATAR)
	new_body.remote_control = src
	new_body.reset_perspective(src)
	new_body.update_sight()
	update_avatar_shell()
	return TRUE

/mob/eye/cyberspace_avatar/proc/release_body()
	QDEL_NULL(avatar_shell)
	var/mob/living/body = body_ref?.resolve()
	if(body?.remote_control == src)
		body.remote_control = null
		body.reset_perspective(null)
		body.update_sight()

/mob/eye/cyberspace_avatar/proc/update_avatar_shell()
	if(!loc)
		return FALSE
	if(!avatar_shell)
		avatar_shell = new(get_turf(src), src)
	avatar_shell.sync_from_avatar(src)
	return TRUE

/proc/cyberspace_body_appearance(mob/living/body)
	var/mutable_appearance/projection = new(body.appearance)
	if(ishuman(body))
		var/mob/living/carbon/human/human_body = body
		projection.overlays = list()
		projection.underlays = list()
		for(var/body_layer in list(BODYPARTS_LAYER, HAIR_LAYER, EYES_LAYER, MUTATIONS_LAYER))
			projection.overlays += human_body.overlays_standing[body_layer]
	return projection

/obj/effect/cyberspace_avatar_shell
	name = "cyberspace avatar"
	desc = "A visible digital body projected by a neural interface."
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	mouse_opacity = MOUSE_OPACITY_ICON
	var/datum/weakref/avatar_ref

/obj/effect/cyberspace_avatar_shell/Initialize(mapload, mob/eye/cyberspace_avatar/new_avatar)
	. = ..()
	if(new_avatar)
		avatar_ref = WEAKREF(new_avatar)
		sync_from_avatar(new_avatar)

/obj/effect/cyberspace_avatar_shell/proc/sync_from_avatar(mob/eye/cyberspace_avatar/avatar)
	if(!avatar)
		return FALSE
	appearance = avatar.appearance
	name = avatar.name
	desc = avatar.desc
	alpha = avatar.alpha
	color = avatar.color
	dir = avatar.dir
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	mouse_opacity = MOUSE_OPACITY_ICON
	if(loc != get_turf(avatar))
		forceMove(get_turf(avatar))
	return TRUE

/obj/effect/cyberspace_avatar_shell/Destroy(force)
	avatar_ref = null
	return ..()

/obj/effect/cyberspace_avatar_shell/Click(location, control, params)
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, SHIFT_CLICK) && !LAZYACCESS(modifiers, MIDDLE_CLICK))
		var/mob/living/observer = get_cyberspace_user_body(usr)
		observer?.mind?.cp13_mark_subject(src)
		return TRUE
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		return ..()
	attack_hand(usr, modifiers)
	return TRUE

/obj/effect/cyberspace_avatar_shell/attack_hand(mob/user, list/modifiers)
	var/mob/eye/cyberspace_avatar/avatar = avatar_ref?.resolve()
	if(!avatar)
		qdel(src)
		return TRUE
	return avatar.attack_hand(user, modifiers)

/mob/eye/cyberspace_avatar/proc/get_mode_color(mode)
	switch(mode)
		if(CYBERSPACE_MODE_ENGRAM)
			return "#ff334a"
		if(CYBERSPACE_MODE_IMPRINT)
			return "#4cff6b"
	return "#18d8ff"

/mob/eye/cyberspace_avatar/proc/get_mode_alpha(mode)
	switch(mode)
		if(CYBERSPACE_MODE_ENGRAM)
			return CYBERSPACE_ENGRAM_ALPHA
		if(CYBERSPACE_MODE_IMPRINT)
			return CYBERSPACE_IMPRINT_ALPHA
	return CYBERSPACE_AVATAR_ALPHA

/mob/eye/cyberspace_avatar/proc/setLoc(turf/destination)
	if(!destination)
		return FALSE
	forceMove(destination)
	session?.update_engram_veil_clock()
	update_avatar_shell()
	return TRUE

/mob/eye/cyberspace_avatar/proc/stun_from_cyberdemon(stun_duration)
	cyberdemon_stunned_until = max(cyberdemon_stunned_until, world.time + stun_duration)
	return TRUE

/mob/eye/cyberspace_avatar/relaymove(mob/living/user, direction)
	if(world.time < cyberdemon_stunned_until)
		to_chat(user, span_warning("Энграмма оглушена. Движение невозможно."))
		return TRUE
	if(world.time < last_moved)
		return TRUE
	var/turf/destination = get_step(src, direction)
	if(!destination)
		return TRUE
	var/obj/effect/cyberspace_wall_shell/barrier = locate() in destination
	if(barrier?.wall_data?.build_progress >= 100)
		return TRUE
	var/wall_delay = barrier?.wall_data ? round(barrier.wall_data.get_slowdown() / 10) : 0
	if(session && !session.can_avatar_move_to(destination))
		to_chat(user, span_warning("The neural link refuses to stretch any further without a node connector."))
		last_moved = world.time + move_delay
		return TRUE
	setLoc(destination)
	setDir(direction)
	update_avatar_shell()
	last_moved = world.time + (session ? session.get_avatar_move_delay() : move_delay) + wall_delay
	return TRUE

/mob/eye/cyberspace_avatar/attack_hand(mob/user, list/modifiers)
	cp13_open_neural_target(get_cyberspace_user_body(user), body_ref?.resolve(), src)
	return TRUE

/proc/get_cyberspace_user_body(mob/user)
	if(isliving(user))
		return user
	if(istype(user, /mob/eye/cyberspace_avatar))
		var/mob/eye/cyberspace_avatar/avatar = user
		return avatar.body_ref?.resolve()
	return null

/datum/cyberspace_session
	/// World-specific interference is discarded with this avatar, never transferred to its body.
	var/list/demon_modifiers = list()
	var/mob/living/body
	var/turf/body_origin
	var/turf/avatar_origin
	var/turf/connection_origin
	var/list/turf/connection_origins = list()
	var/datum/cyberspace_layer/layer
	var/mob/eye/cyberspace_avatar/avatar
	var/mode = CYBERSPACE_MODE_AVATAR
	var/list/datum/cyberspace_node/local_nodes = list()
	var/active = FALSE
	var/next_layer_refresh = 0
	var/datum/weakref/connected_node_ref
	var/datum/weakref/engram_anchor_ref
	var/datum/weakref/engram_mind_ref
	var/attack_token
	var/next_veil_response = 0
	var/veil_entered_at
	var/next_passive_net_data = 0
	var/free_engram = FALSE
	var/free_engram_stage = 0
	var/next_free_engram_growth = 0
	var/avatar_veil_integrity = CYBERSPACE_VEIL_AVATAR_INTEGRITY
	var/avatar_distance_grace_ticks = 0
	var/list/datum/weakref/veil_alternative_refs = list()
	var/mob/living/carbon/uplink_shell
	var/datum/weakref/uplink_brain_ref
	var/datum/mind/uplink_pilot
	var/datum/action/cp13_leave_uplink_shell/uplink_return_action

/datum/cyberspace_session/New(mob/living/body, mode = CYBERSPACE_MODE_AVATAR, atom/movable/engram_anchor = null)
	. = ..()
	src.body = body
	src.mode = mode
	if(mode == CYBERSPACE_MODE_ENGRAM && body?.mind)
		engram_mind_ref = WEAKREF(body.mind)
	if(engram_anchor)
		engram_anchor_ref = WEAKREF(engram_anchor)

/datum/cyberspace_session/Destroy(force)
	active = FALSE
	return_from_uplink_shell()
	QDEL_NULL(uplink_return_action)
	QDEL_NULL(avatar)
	if(body?.cyberspace_session == src)
		if(demon_modifiers[CYBER_DEMON_EFFECT_BLIND])
			body.clear_fullscreen("cyberdemon_interference")
		UnregisterSignal(body, COMSIG_MOB_RESET_PERSPECTIVE)
		if(mode == CYBERSPACE_MODE_AVATAR)
			REMOVE_TRAIT(body, TRAIT_FLOORED, REF(src))
		body.cyberspace_session = null
		if(body.engram_link && body.engram_link == get_engram_anchor())
			body.engram_link.show_echo()
	layer = null
	body = null
	body_origin = null
	avatar_origin = null
	connection_origin = null
	connection_origins = null
	local_nodes = null
	connected_node_ref = null
	engram_anchor_ref = null
	engram_mind_ref = null
	attack_token = null
	veil_alternative_refs = null
	return ..()

/datum/cyberspace_session/proc/begin()
	if(!body || body.stat > CONSCIOUS)
		return FALSE
	if(mode == CYBERSPACE_MODE_ENGRAM && !engram_mind_ref?.resolve())
		return FALSE
	if(mode != CYBERSPACE_MODE_ENGRAM && !body.has_neural_implant())
		to_chat(body, span_warning("Your body has no functional neural interface."))
		return FALSE
	var/atom/movable/entry_source = body.engram_link?.host || get_engram_anchor() || body
	body_origin = get_turf(entry_source)
	if(!body_origin)
		return FALSE
	layer = SScyberspace?.ensure_ready()
	if(!layer?.origin_turf)
		to_chat(body, span_warning("Your neural interface fails to resolve a stable cyberspace layer."))
		return FALSE
	body.cyberspace_session = src
	local_nodes = layer.nodes
	var/datum/cyberspace_node/entry_node = layer.get_nearest_node(entry_source)
	var/turf/entry_turf = layer.get_entry_turf_for(entry_source)
	if(!entry_turf)
		return FALSE
	avatar = new(entry_turf)
	avatar_origin = entry_turf
	add_connection_origin(entry_turf)
	RegisterSignal(body, COMSIG_MOB_RESET_PERSPECTIVE, PROC_REF(refresh_body_view))
	avatar.assign_body(body, src)
	active = TRUE
	next_passive_net_data = world.time + CYBERSPACE_PASSIVE_NET_DATA_INTERVAL
	if(mode == CYBERSPACE_MODE_AVATAR)
		relax_physical_body()
		// Terminals and vending relays offload some of the work from the neural interface.
		var/overheat_interval = ismachinery(entry_source) ? (30 SECONDS) : (10 SECONDS)
		addtimer(CALLBACK(src, PROC_REF(apply_passive_overheat), overheat_interval), overheat_interval, TIMER_DELETE_ME)
	body.grant_cyberspace_return_action()
	layer.sync_imprints(force = TRUE)
	if(mode == CYBERSPACE_MODE_ENGRAM)
		to_chat(body, span_notice("Вы в Сети. Якорь энграммы — [entry_source]."))
	else if(entry_node)
		to_chat(body, span_notice("Your neural interface projects an avatar into the cyberspace layer near [entry_node.physical_area?.name || "unknown area"] ([entry_node.get_object_count()] linked object(s), [length(local_nodes)] total node(s))."))
	else
		to_chat(body, span_notice("Your neural interface projects an avatar into the cyberspace layer. [length(local_nodes)] total node(s) resolve."))
	addtimer(CALLBACK(src, PROC_REF(check_avatar_link)), CYBERSPACE_AVATAR_CHECK_INTERVAL)
	return TRUE

/datum/cyberspace_session/proc/end_session(message = TRUE)
	return_from_uplink_shell()
	if(message && body)
		to_chat(body, span_notice("Your cyberspace projection collapses back into your body."))
	body?.remove_cyberspace_return_action()
	active = FALSE
	QDEL_NULL(avatar)
	layer = null
	qdel(src)

/datum/cyberspace_session/proc/can_return_to_body()
	if(!body || !avatar || !body_origin)
		return FALSE
	var/atom/movable/anchor = get_engram_anchor()
	if(mode == CYBERSPACE_MODE_ENGRAM && !free_engram)
		var/turf/anchor_turf = get_cyberspace_reference_turf(anchor)
		return anchor_turf && avatar.z == anchor_turf.z && get_dist(avatar, anchor_turf) <= CYBERSPACE_ENGRAM_PHYSICAL_RANGE
	var/turf/body_turf = get_cyberspace_reference_turf(body)
	return body_turf && avatar.z == body_turf.z && get_dist(avatar, body_turf) <= CYBERSPACE_RETURN_TO_BODY_RANGE

/datum/cyberspace_session/proc/check_avatar_link()
	if(!active || QDELETED(src) || !body || !avatar)
		return
	if(body.stat == DEAD || !body.has_neural_implant())
		if(mode != CYBERSPACE_MODE_ENGRAM)
			force_return_body_to_origin()
			end_session(FALSE)
			return
	var/atom/movable/anchor = get_engram_anchor()
	if(mode == CYBERSPACE_MODE_ENGRAM && !free_engram)
		if(!anchor)
			end_session(FALSE)
			return
		var/obj/machinery/engrammator/server = istype(anchor, /obj/item/cyberspace_engram_chip) ? anchor.loc : anchor
		if(istype(server) && !server.is_operational)
			on_engram_anchor_destroyed(anchor, power_loss = TRUE)
			return
	if(uplink_shell)
		addtimer(CALLBACK(src, PROC_REF(check_avatar_link)), CYBERSPACE_AVATAR_CHECK_INTERVAL)
		return
	layer?.sync_imprints()
	handle_distance_strain()
	handle_engram_freedom()
	handle_free_engram_growth()
	handle_passive_net_data()
	handle_veil_presence()
	if(world.time >= next_layer_refresh && layer)
		next_layer_refresh = world.time + CYBERSPACE_LAYER_REFRESH_INTERVAL
		local_nodes = layer.nodes
	addtimer(CALLBACK(src, PROC_REF(check_avatar_link)), CYBERSPACE_AVATAR_CHECK_INTERVAL)

/datum/cyberspace_session/proc/enter_uplink_shell(obj/item/organ/brain/cybernetic/ai/uplink)
	if(!active || mode != CYBERSPACE_MODE_ENGRAM || body?.engram_link || uplink_shell || !body?.client || !body.mind || engram_mind_ref?.resolve() != body.mind || !uplink.can_host_digital_mind())
		return FALSE
	var/mob/living/carbon/chassis = uplink.owner
	// The body might have moved since the last trace refresh.
	var/turf/chassis_turf = get_turf(chassis)
	var/turf/imprint_turf = layer?.resolve_physical_turf(chassis_turf?.x, chassis_turf?.y)
	if(!imprint_turf || avatar.z != imprint_turf.z || get_dist(avatar, imprint_turf) > 1)
		return FALSE
	uplink_shell = chassis
	veil_entered_at = null
	next_free_engram_growth = 0
	uplink_brain_ref = WEAKREF(uplink)
	uplink.engram_session_ref = WEAKREF(src)
	uplink_pilot = body.mind
	RegisterSignals(chassis, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED), PROC_REF(on_uplink_shell_lost))
	avatar.release_body()
	avatar.invisibility = INVISIBILITY_ABSTRACT
	uplink_pilot.transfer_to(chassis)
	if(uplink_pilot.current != chassis)
		return_from_uplink_shell()
		return FALSE
	uplink_return_action = new(src)
	uplink_return_action.Grant(chassis)
	to_chat(chassis, span_notice("Вы заняли шасси. Действие «Покинуть корпус» вернёт вас в Сеть."))
	return TRUE

/datum/cyberspace_session/proc/on_uplink_shell_lost()
	SIGNAL_HANDLER
	return_from_uplink_shell()

/datum/cyberspace_session/proc/return_from_uplink_shell()
	if(!uplink_shell)
		return FALSE
	var/mob/living/carbon/chassis = uplink_shell
	var/datum/mind/pilot = uplink_pilot
	var/obj/item/organ/brain/cybernetic/ai/uplink = uplink_brain_ref?.resolve()
	uplink_shell = null
	uplink_brain_ref = null
	uplink_pilot = null
	if(uplink?.engram_session_ref?.resolve() == src)
		uplink.engram_session_ref = null
	UnregisterSignal(chassis, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED))
	QDEL_NULL(uplink_return_action)
	if(!QDELETED(body) && pilot?.current == chassis)
		pilot.transfer_to(body)
	if(active && !QDELETED(avatar) && !QDELETED(body) && pilot?.current == body)
		avatar.invisibility = 0
		avatar.assign_body(body, src)
		update_engram_veil_clock()
	return TRUE

/datum/action/cp13_leave_uplink_shell
	name = "Покинуть корпус"
	desc = "Вернуться к своей проекции в Сети."
	button_icon = 'icons/obj/devices/circuitry_n_data.dmi'
	button_icon_state = "datadisk1"

/datum/action/cp13_leave_uplink_shell/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return FALSE
	var/datum/cyberspace_session/session = target
	return session.return_from_uplink_shell()

/mob/living/silicon/ai/verb/cp13_project_to_network()
	set name = "Проекция в Сеть"
	set category = "AI"
	if(deployed_shell || controlled_equipment || stat == DEAD)
		return
	start_cyberspace_session(CYBERSPACE_MODE_ENGRAM, src)

/datum/cyberspace_session/proc/force_return_body_to_origin()
	if(!body || !body_origin)
		return FALSE
	var/turf/target_turf = get_turf(body_origin)
	if(!target_turf)
		return FALSE
	body.forceMove(target_turf)
	return TRUE

/datum/cyberspace_session/proc/relax_physical_body()
	body.visible_message(
		span_notice("[body]'s body goes limp as their consciousness slips into the network."),
		span_notice("Your body goes limp as your consciousness slips into the network."),
	)
	ADD_TRAIT(body, TRAIT_FLOORED, REF(src))

/datum/cyberspace_session/proc/refresh_body_view()
	SIGNAL_HANDLER
	body.update_damage_hud()
	var/datum/status_effect/grouped/blindness/blindness = body.has_status_effect(/datum/status_effect/grouped/blindness)
	blindness?.update_blindness()

/datum/cyberspace_session/proc/end_sensory_tap(datum/weakref/target_ref)
	if(!active || !body?.client || !avatar)
		return
	var/mob/living/tapped_body = target_ref.resolve()
	if(tapped_body && body.client.eye != tapped_body)
		return
	body.reset_perspective(avatar)
	body.update_sight()

/datum/cyberspace_session/proc/get_safe_distance()
	return mode == CYBERSPACE_MODE_ENGRAM ? CYBERSPACE_ENGRAM_SAFE_DISTANCE : CYBERSPACE_AVATAR_SAFE_DISTANCE

/datum/cyberspace_session/proc/get_safe_origin_turf()
	return get_nearest_safe_origin_turf(avatar)

/datum/cyberspace_session/proc/get_safe_origin_turfs()
	var/list/turf/origins = list()
	if(connection_origins)
		for(var/turf/origin as anything in connection_origins)
			if(origin)
				origins |= origin
	var/atom/movable/anchor = get_engram_anchor()
	var/turf/anchor_turf = anchor ? get_cyberspace_reference_turf(anchor) : null
	if(anchor_turf)
		origins |= anchor_turf
	var/turf/body_turf = get_cyberspace_reference_turf(body)
	if(body_turf)
		origins |= body_turf
	if(avatar_origin)
		origins |= avatar_origin
	return origins

/datum/cyberspace_session/proc/get_nearest_safe_origin_turf(atom/from_atom)
	if(!from_atom)
		return null
	var/turf/nearest_origin
	var/nearest_distance = INFINITY
	for(var/turf/origin as anything in get_safe_origin_turfs())
		var/distance = get_dist(from_atom, origin)
		if(distance < nearest_distance)
			nearest_distance = distance
			nearest_origin = origin
	return nearest_origin

/datum/cyberspace_session/proc/get_nearest_safe_origin_distance(atom/from_atom)
	var/turf/nearest_origin = get_nearest_safe_origin_turf(from_atom)
	if(!nearest_origin || !from_atom)
		return 0
	return get_dist(from_atom, nearest_origin)

/datum/cyberspace_session/proc/add_connection_origin(turf/new_origin)
	if(!new_origin)
		return FALSE
	if(!connection_origins)
		connection_origins = list()
	connection_origins |= new_origin
	connection_origin = new_origin
	return TRUE

/datum/cyberspace_session/proc/set_demon_modifier(effect, amount, lifetime)
	if(!active || !body || !avatar || lifetime <= 0)
		return FALSE
	var/list/previous = demon_modifiers[effect]
	var/list/entry = list("amount" = amount, "until" = max(previous?["until"] || 0, world.time + lifetime))
	demon_modifiers[effect] = entry
	if(effect == CYBER_DEMON_EFFECT_BLIND)
		body.overlay_fullscreen("cyberdemon_interference", /atom/movable/screen/fullscreen/impaired, 2)
	addtimer(CALLBACK(src, PROC_REF(expire_demon_modifier), effect, entry), entry["until"] - world.time, TIMER_DELETE_ME)
	return TRUE

/datum/cyberspace_session/proc/expire_demon_modifier(effect, list/entry)
	if(demon_modifiers[effect] != entry)
		return
	demon_modifiers -= effect
	if(effect == CYBER_DEMON_EFFECT_BLIND)
		body?.clear_fullscreen("cyberdemon_interference")

/datum/cyberspace_session/proc/demon_multiplier(effect)
	return clamp(1 + (demon_modifiers[effect]?["amount"] || 0) / 100, 0.1, 3)

/datum/cyberspace_session/proc/get_avatar_move_delay()
	return max(1, round(base_avatar_move_delay() * demon_multiplier(CYBER_DEMON_EFFECT_MOVE_SPEED), 1))

/datum/cyberspace_session/proc/base_avatar_move_delay()
	if(mode != CYBERSPACE_MODE_AVATAR || !avatar)
		if(mode == CYBERSPACE_MODE_ENGRAM && free_engram && !istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
			return max(1, (avatar?.move_delay || 1) * get_free_engram_outside_delay_multiplier())
		return avatar?.move_delay || 1
	if(istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		return avatar.move_delay
	var/turf/safe_origin = get_safe_origin_turf()
	if(safe_origin && get_dist(avatar, safe_origin) > get_safe_distance())
		return max(1, (avatar.move_delay || 1) * CYBERSPACE_AVATAR_STRAIN_MOVE_DELAY_MULTIPLIER)
	return avatar?.move_delay || 1

/datum/cyberspace_session/proc/can_avatar_move_to(turf/destination)
	if(!destination || !avatar || avatar.cyberdemon_stunned_until > world.time)
		return FALSE
	var/obj/effect/cyberspace_wall_shell/barrier = locate() in destination
	if(barrier?.wall_data?.build_progress >= 100)
		return FALSE
	if(mode != CYBERSPACE_MODE_AVATAR)
		return TRUE
	if(istype(destination, /turf/open/indestructible/cyberspace/veil))
		return TRUE
	// Connected nodes extend the safe origins; they do not remove the distance limit.
	if(!length(get_safe_origin_turfs()))
		return TRUE
	var/current_distance = get_nearest_safe_origin_distance(avatar)
	var/next_distance = get_nearest_safe_origin_distance(destination)
	var/hard_distance = get_safe_distance() + CYBERSPACE_AVATAR_HARD_DISTANCE_EXTRA
	if(next_distance > hard_distance && next_distance > current_distance)
		return FALSE
	return TRUE

/datum/cyberspace_session/proc/get_engram_anchor()
	return engram_anchor_ref?.resolve()

/datum/cyberspace_session/proc/can_transfer_engram(obj/item/cyberspace_engram_chip/chip, mob/user)
	if(!active || mode != CYBERSPACE_MODE_ENGRAM || !body?.mind || body.mind != engram_mind_ref?.resolve() || uplink_shell || QDELETED(chip) || chip == get_engram_anchor())
		to_chat(user, span_warning("Энграмма недоступна для переноса."))
		return FALSE
	var/blocked_until = max(body.cyberspace_transition_blocked_until, chip.transition_blocked_until)
	if(world.time < blocked_until)
		to_chat(user, span_warning("Канал переноса будет доступен через [DisplayTimeText(blocked_until - world.time)]."))
		return FALSE
	return TRUE

/// Only a transfer or liberation releases the stored identity. Returning to the anchor preserves it.
/datum/cyberspace_session/proc/release_engram_anchor()
	var/atom/movable/anchor = get_engram_anchor()
	if(istype(anchor, /obj/item/cyberspace_engram_chip))
		var/obj/item/cyberspace_engram_chip/chip = anchor
		if(chip.bound_mind_ref == engram_mind_ref)
			chip.bound_body_ref = null
			chip.bound_mind_ref = null
	else if(istype(anchor, /obj/machinery/engrammator))
		var/obj/machinery/engrammator/server = anchor
		if(server.bound_mind_ref == engram_mind_ref)
			server.bound_body_ref = null
			server.bound_mind_ref = null
	engram_anchor_ref = null

/datum/cyberspace_session/proc/set_engram_anchor(atom/movable/new_anchor)
	if(QDELETED(new_anchor))
		return FALSE
	if(new_anchor == get_engram_anchor())
		return TRUE
	if(body?.engram_link && body.engram_link != new_anchor)
		body.engram_link.disconnect_host()
	release_engram_anchor()
	free_engram = FALSE
	free_engram_stage = 0
	next_free_engram_growth = 0
	veil_entered_at = null
	update_engram_veil_clock()
	engram_anchor_ref = WEAKREF(new_anchor)
	body_origin = get_turf(new_anchor)
	var/turf/anchor_turf = get_cyberspace_reference_turf(new_anchor)
	add_connection_origin(anchor_turf || avatar_origin)
	avatar_origin = anchor_turf || avatar_origin
	return TRUE

/datum/cyberspace_session/proc/get_cyberspace_reference_turf(atom/movable/source)
	if(!source)
		return null
	if(body?.engram_link && source == body.engram_link)
		source = body.engram_link.host
	return layer?.get_entry_turf_for(source)

/datum/cyberspace_session/proc/apply_distance_strain(current_distance)
	var/overflow = max(0, current_distance - get_safe_distance())
	if(overflow <= 0 || !body)
		return
	var/overheat = overflow * CYBERSPACE_AVATAR_OVERHEAT_PER_TILE
	body.adjust_chromity_overheat(overheat)
	to_chat(body, span_warning("Your avatar strains the neural link and adds [overheat] overheat."))
	if(prob(overflow * CYBERSPACE_AVATAR_BRAIN_DAMAGE_CHANCE))
		var/obj/item/organ/brain = body.get_organ_slot(ORGAN_SLOT_BRAIN)
		brain?.apply_organ_damage(1)

/datum/cyberspace_session/proc/handle_distance_strain()
	if(istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		avatar_distance_grace_ticks = 0
		return FALSE
	var/current_distance = get_nearest_safe_origin_distance(avatar)
	if(current_distance <= get_safe_distance())
		avatar_distance_grace_ticks = 0
		return FALSE
	if(avatar_distance_grace_ticks < CYBERSPACE_AVATAR_DISTANCE_GRACE_TICKS)
		avatar_distance_grace_ticks++
		if(avatar_distance_grace_ticks == 1 && body)
			to_chat(body, span_warning("Your avatar is outside a stable anchor range. The neural link buffers the strain."))
		return FALSE
	apply_distance_strain(current_distance)
	return TRUE

/datum/cyberspace_session/proc/apply_passive_overheat(interval)
	if(!active || QDELETED(body) || QDELETED(avatar) || body.stat == DEAD)
		return
	if(body.has_neural_implant())
		body.adjust_chromity_overheat(1)
	addtimer(CALLBACK(src, PROC_REF(apply_passive_overheat), interval), interval, TIMER_DELETE_ME)

/datum/cyberspace_session/proc/handle_passive_net_data()
	if(!body?.mind || world.time < next_passive_net_data)
		return FALSE
	next_passive_net_data = world.time + CYBERSPACE_PASSIVE_NET_DATA_INTERVAL
	body.mind.add_cyber_net_data(1)
	to_chat(body, span_notice("Your network presence condenses 1 net-data. Total net-data: [body.mind.cyber_net_data]."))
	return TRUE

/datum/cyberspace_session/proc/update_engram_veil_clock()
	if(mode != CYBERSPACE_MODE_ENGRAM || !avatar)
		return
	if(!istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		veil_entered_at = null
		next_free_engram_growth = 0
	else if(isnull(veil_entered_at))
		veil_entered_at = world.time

/datum/cyberspace_session/proc/handle_engram_freedom()
	if(mode != CYBERSPACE_MODE_ENGRAM || free_engram || !avatar)
		return FALSE
	update_engram_veil_clock()
	if(isnull(veil_entered_at) || world.time < veil_entered_at + CYBERSPACE_ENGRAM_FREE_TIME)
		return FALSE
	body?.engram_link?.disconnect_host()
	free_engram = TRUE
	free_engram_stage = 0
	next_free_engram_growth = world.time + CYBERSPACE_FREE_ENGRAM_GROWTH_INTERVAL
	release_engram_anchor()
	body.cyberspace_transition_blocked_until = max(body.cyberspace_transition_blocked_until, world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK)
	to_chat(body, span_danger("Завеса разорвала связь с якорем. Вы свободны. За пределами Завесы сигнал пока слабеет."))
	return TRUE

/datum/cyberspace_session/proc/handle_free_engram_growth()
	if(mode != CYBERSPACE_MODE_ENGRAM || !free_engram || free_engram_stage >= CYBERSPACE_FREE_ENGRAM_MAX_GROWTH_STAGE || !avatar)
		return FALSE
	if(!istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		next_free_engram_growth = 0
		return FALSE
	if(!next_free_engram_growth)
		next_free_engram_growth = world.time + CYBERSPACE_FREE_ENGRAM_GROWTH_INTERVAL
		return FALSE
	if(world.time < next_free_engram_growth)
		return FALSE
	free_engram_stage++
	next_free_engram_growth = world.time + CYBERSPACE_FREE_ENGRAM_GROWTH_INTERVAL
	switch(free_engram_stage)
		if(1)
			to_chat(body, span_notice("Энграмма стабилизируется. За пределами Завесы сигнал стал сильнее."))
		if(2)
			to_chat(body, span_notice("Энграмма освоилась в Сети. Сигнал за пределами Завесы больше не слабеет."))
		if(3)
			to_chat(body, span_notice("Энграмма окрепла. За пределами Завесы ваши демоны стали мощнее."))
	return TRUE

/datum/cyberspace_session/proc/get_free_engram_outside_delay_multiplier()
	if(mode != CYBERSPACE_MODE_ENGRAM || !free_engram)
		return 1
	if(free_engram_stage >= 2)
		return 1
	if(free_engram_stage >= 1)
		return CYBERSPACE_FREE_ENGRAM_STAGE_ONE_DELAY_MULTIPLIER
	return CYBERSPACE_FREE_ENGRAM_OUTSIDE_VEIL_DELAY_MULTIPLIER

/datum/cyberspace_session/proc/get_free_engram_check_multiplier()
	if(mode != CYBERSPACE_MODE_ENGRAM || !free_engram || !avatar)
		return 1
	if(istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		return 1
	if(free_engram_stage >= 2)
		return 1
	if(free_engram_stage >= 1)
		return 0.75
	return 0.5

/datum/cyberspace_session/proc/get_free_engram_power_multiplier()
	if(mode != CYBERSPACE_MODE_ENGRAM || !free_engram || free_engram_stage < 3 || !avatar)
		return 1
	if(istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		return 1
	return CYBERSPACE_FREE_ENGRAM_STAGE_THREE_POWER_MULTIPLIER

/datum/cyberspace_session/proc/on_engram_anchor_destroyed(atom/movable/destroyed_anchor, power_loss = FALSE)
	if(mode != CYBERSPACE_MODE_ENGRAM || free_engram || !active || !body)
		return FALSE
	// resolve() already returns null inside the anchor's Destroy().
	if(!destroyed_anchor || !engram_anchor_ref || engram_anchor_ref != destroyed_anchor.weak_reference)
		return FALSE
	var/mob/living/anchored_body = body
	var/warning = power_loss ? "Якорь обесточен. Сигнал гаснет." : "Якорь уничтожен. Связь с энграммой потеряна."
	to_chat(anchored_body, span_userdanger(warning))
	end_session(FALSE)
	anchored_body.adjust_organ_loss(ORGAN_SLOT_BRAIN, BRAIN_DAMAGE_DEATH, BRAIN_DAMAGE_DEATH)
	anchored_body.death()
	return TRUE

/datum/cyberspace_session/proc/apply_avatar_damage(amount)
	if(amount <= 0 || !body)
		return 0
	return body.adjust_chromity_overheat(amount)

/datum/cyberspace_session/proc/is_veil_target()
	if(!active || !body || body.stat == DEAD || QDELETED(avatar) || uplink_shell)
		return FALSE
	if(!istype(get_turf(avatar), /turf/open/indestructible/cyberspace/veil))
		return FALSE
	if(mode == CYBERSPACE_MODE_AVATAR)
		return TRUE
	return mode == CYBERSPACE_MODE_ENGRAM && (free_engram || !isnull(get_engram_anchor()))

/datum/cyberspace_session/proc/handle_veil_presence()
	if(!is_veil_target() || !layer)
		return FALSE
	if(mode == CYBERSPACE_MODE_ENGRAM && free_engram)
		avatar_veil_integrity = min(CYBERSPACE_VEIL_AVATAR_INTEGRITY, avatar_veil_integrity + CYBERSPACE_FREE_ENGRAM_VEIL_REPAIR)
		return TRUE
	if(world.time < next_veil_response || avatar.cyberdemon_concealment?.vanish_until > world.time)
		return FALSE
	next_veil_response = world.time + CYBERSPACE_VEIL_RESPONSE_COOLDOWN
	var/live_alternatives = prune_veil_alternatives()
	if(live_alternatives >= CYBERSPACE_VEIL_MAX_ALTERNATIVES_PER_TARGET)
		return FALSE
	var/distance_to_network = layer.get_nearest_network_turf_distance(avatar)
	var/spawn_chance = clamp((distance_to_network / CYBERSPACE_VEIL_FULL_RESPONSE_DISTANCE) * 100, 0, 100)
	if(!prob(spawn_chance))
		return FALSE
	var/spawn_amount = min(CYBERSPACE_VEIL_RESPONSE_COUNT, CYBERSPACE_VEIL_MAX_ALTERNATIVES_PER_TARGET - live_alternatives)
	var/list/mob/living/basic/cyberspace_alternative/spawned_alternatives = layer.spawn_veil_response(avatar, spawn_amount)
	if(!length(spawned_alternatives))
		return FALSE
	for(var/mob/living/basic/cyberspace_alternative/alternative as anything in spawned_alternatives)
		veil_alternative_refs += WEAKREF(alternative)
	if(body)
		to_chat(body, span_danger("В Завесе мелькнул жёлтый силуэт. Аналог вышел на ваш след."))
	return TRUE

/datum/cyberspace_session/proc/prune_veil_alternatives()
	if(!veil_alternative_refs)
		veil_alternative_refs = list()
	var/live_count = 0
	for(var/i = length(veil_alternative_refs), i >= 1, i--)
		var/datum/weakref/alternative_ref = veil_alternative_refs[i]
		var/mob/living/basic/cyberspace_alternative/alternative = alternative_ref?.resolve()
		if(!alternative || QDELETED(alternative) || alternative.stat == DEAD)
			veil_alternative_refs.Cut(i, i + 1)
			continue
		live_count++
	return live_count

/datum/cyberspace_session/proc/apply_veil_avatar_attack(amount, mob/living/basic/cyberspace_alternative/attacker)
	if(amount <= 0 || !is_veil_target())
		return FALSE
	avatar_veil_integrity = max(0, avatar_veil_integrity - amount)
	if(body)
		to_chat(body, span_userdanger("Аналог повредил аватар. Целостность [avatar_veil_integrity]/[CYBERSPACE_VEIL_AVATAR_INTEGRITY]."))
		apply_alternative_feedback(amount)
	if(avatar_veil_integrity > 0)
		return TRUE
	veil_avatar_destroyed(attacker)
	return TRUE

/datum/cyberspace_session/proc/apply_alternative_feedback(amount)
	switch(rand(1, 3))
		if(1)
			body.adjust_chromity_overheat(amount)
			to_chat(body, span_userdanger("Аналог перегрел нейроинтерфейс."))
		if(2)
			var/datum/mind/victim = body.mind
			if(victim?.cyber_net_data > 0)
				var/stolen = min(victim.cyber_net_data, amount)
				victim.cyber_net_data -= stolen
				to_chat(body, span_warning("Аналог похитил [stolen] ед. сетевых данных."))
		if(3)
			var/obj/item/clothing/gloves/cyberdeck/deck = find_held_cyberdeck(body)
			if(length(deck?.demons))
				var/datum/cyberspace_demon/demon = pick(deck.demons)
				demon.integrity = max(0, demon.integrity - amount * 5)
				deck.forget_demon(demon)
				if(demon.integrity <= 0)
					to_chat(body, span_userdanger("Аналог уничтожил программу «[html_encode(demon.demon_name)]»."))
					deck.demons -= demon
					qdel(demon)
					deck.sync_demon_actions(body)
					return
				demon.next_use = max(demon.next_use, world.time + amount SECONDS)
				to_chat(body, span_warning("Аналог повредил программу «[html_encode(demon.demon_name)]». Запуск временно заблокирован."))

/datum/cyberspace_session/proc/veil_avatar_destroyed(mob/living/basic/cyberspace_alternative/killer)
	if(!active || !body)
		return FALSE
	to_chat(body, span_userdanger("Завеса поглотила аватар. Импульс обратной связи ударил по мозгу."))
	body.adjust_organ_loss(ORGAN_SLOT_BRAIN, CYBERSPACE_VEIL_AVATAR_BRAIN_DAMAGE, BRAIN_DAMAGE_DEATH)
	if(mode != CYBERSPACE_MODE_ENGRAM)
		force_return_body_to_origin()
	end_session(FALSE)
	return TRUE

/datum/cyberspace_session/proc/get_connected_node()
	return connected_node_ref?.resolve()

/datum/cyberspace_session/proc/is_connected_to_node(datum/cyberspace_node/node)
	return !isnull(node) && get_connected_node() == node

/datum/cyberspace_session/proc/connect_to_node(datum/cyberspace_node/node, atom/visual_anchor)
	if(!node || !avatar || !body)
		return FALSE
	connected_node_ref = WEAKREF(node)
	add_connection_origin(get_turf(visual_anchor || avatar))
	avatar_distance_grace_ticks = 0
	to_chat(body, span_notice("Аватар подключён к [visual_anchor || "узлу"]."))
	return TRUE

/datum/cyberspace_session/proc/cancel_cyber_attack()
	if(!attack_token)
		return FALSE
	attack_token = null
	if(body)
		to_chat(body, span_warning("Атака прервана."))
	return TRUE

/datum/cyberspace_session/proc/start_cyber_attack(atom/target)
	if(!target || !body)
		return FALSE
	if(attack_token)
		return cancel_cyber_attack()
	attack_token = "\ref[target]-[world.time]"
	return TRUE

/datum/cyberspace_session/proc/is_current_cyber_attack(expected_token)
	return attack_token && attack_token == expected_token

/datum/cyberspace_session/proc/finish_cyber_attack(expected_token)
	if(!is_current_cyber_attack(expected_token))
		return FALSE
	attack_token = null
	return TRUE
