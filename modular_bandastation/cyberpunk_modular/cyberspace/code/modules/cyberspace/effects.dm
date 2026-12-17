// Cyberpunk 13 cyberspace: node, imprint and veil effects.
// Split from cyberimp internals; keep gameplay logic out of organ item definitions.

/obj/effect/cyberspace_node_shell
	name = "cyberspace node"
	desc = "A compressed digital shell of local equipment and access routes."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shield2"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	alpha = 200
	color = "#18d8ff"
	mouse_opacity = MOUSE_OPACITY_ICON
	var/datum/cyberspace_node/node

/obj/effect/cyberspace_node_shell/Initialize(mapload, datum/cyberspace_node/new_node)
	. = ..()
	node = new_node
	if(node?.physical_area)
		name = "node: [node.physical_area.name]"
	desc = "Objects: [node?.get_object_count() || 0]. Net-data: [node?.net_data || 0]. LMB activates access, combat LMB attacks protection. RMB connects first, then extracts data."
	maptext = "<span class='maptext' style='color:#18d8ff;text-shadow:0 0 4px #18d8ff;font-size:8px'>NODE</span>"
	maptext_width = 64
	maptext_x = -16
	maptext_y = 20

/obj/effect/cyberspace_node_shell/Destroy(force)
	node = null
	return ..()

/obj/effect/cyberspace_node_shell/Click(location, control, params)
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		return ..()
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		attack_hand_secondary(usr, modifiers)
	else
		attack_hand(usr, modifiers)
	return TRUE

/obj/effect/cyberspace_node_shell/attack_hand(mob/user, list/modifiers)
	if(!cyberspace_node_requires_adjacent(user, src))
		return TRUE
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node?.valid_projection(src))
		to_chat(body || user, span_warning("Проекция потеряла связь с устройством."))
		return TRUE
	if(body.combat_mode)
		node.start_cyberspace_attack(body, src)
		return TRUE
	ui_interact(body)
	return TRUE

/obj/effect/cyberspace_node_shell/attack_hand_secondary(mob/user, list/modifiers)
	if(!cyberspace_node_requires_adjacent(user, src))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node?.valid_projection(src))
		to_chat(body || user, span_warning("Проекция потеряла связь с устройством."))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(!body.cyberspace_session?.is_connected_to_node(node))
		node.start_cyberspace_connection(body, src)
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	node.extract_connected_net_data(body, src)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/effect/cyberspace_node_shell/proc/open_node_actions(mob/living/user)
	if(!user || !node)
		return FALSE
	ui_interact(user)
	return TRUE

/obj/effect/cyberspace_node_shell/ui_state(mob/user)
	return GLOB.always_state

/obj/effect/cyberspace_node_shell/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node)
		return
	ui = SStgui.try_update_ui(body, src, ui)
	if(!ui)
		ui = new(body, src, "CyberNode", name)
		ui.open()

/obj/effect/cyberspace_node_shell/ui_data(mob/user)
	return cyberspace_node_ui_data(user, node, name, src)

/obj/effect/cyberspace_node_shell/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(action == "change_ui_state")
		return
	return cyberspace_node_ui_act(action, params, ui, ui.user || usr, node, src, name)

/obj/effect/cyberspace_node_shell/proc/get_ui_target(list/params)
	return cyberspace_node_ui_target(node, params)

/proc/cyberspace_node_interaction_actor(mob/user)
	if(istype(user, /mob/eye/cyberspace_avatar))
		return user
	var/mob/living/body = get_cyberspace_user_body(user)
	if(body?.cyberspace_session?.avatar)
		return body.cyberspace_session.avatar
	return user

/proc/cyberspace_node_is_adjacent(mob/user, atom/target)
	var/mob/actor = cyberspace_node_interaction_actor(user)
	if(!actor || !target)
		return FALSE
	var/turf/actor_turf = get_turf(actor)
	var/turf/target_turf = get_turf(target)
	if(!actor_turf || !target_turf || actor_turf.z != target_turf.z)
		return FALSE
	var/max_distance = 1
	var/mob/living/body = get_cyberspace_user_body(user)
	var/remote_range = body?.mind?.get_character_perk_effectiveness(SKILL_HACKING, 4) || 0
	if(remote_range > 0)
		max_distance = max(max_distance, round(remote_range))
	return get_dist(actor_turf, target_turf) <= max_distance

/proc/cyberspace_node_requires_adjacent(mob/user, atom/target)
	var/mob/eye/cyberspace_avatar/avatar = cyberspace_node_interaction_actor(user)
	if(istype(avatar) && avatar.cyberdemon_stunned_until > world.time)
		to_chat(get_cyberspace_user_body(user) || user, span_warning("Аватар оглушён. Дождитесь восстановления связи."))
		return FALSE
	if(cyberspace_node_is_adjacent(user, target))
		return TRUE
	var/mob/living/body = get_cyberspace_user_body(user)
	var/mob/message_target = body || user
	if(message_target)
		to_chat(message_target, span_warning("Подойдите вплотную к [target] в киберпространстве."))
	return FALSE

/proc/cyberspace_node_ui_data(mob/user, datum/cyberspace_node/node, node_name, atom/visual_anchor)
	var/list/data = list()
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node)
		return data
	var/datum/cyber_ice/ice = node.get_ice()
	var/is_trace = istype(visual_anchor, /obj/effect/cyberspace_object_trace)
	var/atom/movable/only_target = node.get_visual_anchor_object(visual_anchor)
	if(is_trace)
		if(!node.has_object(only_target))
			return data
		ice = node.get_object_ice(only_target)
		if(!ice)
			return data
	data["is_trace"] = is_trace
	data["node_name"] = node_name
	data["area"] = node.physical_area?.name || "—"
	data["net_data"] = is_trace ? node.object_net_data_by_ref[node.get_object_ref_key(only_target)] : node.net_data
	data["extracted"] = is_trace ? !!node.extracted_object_refs[node.get_object_ref_key(only_target)] : node.extracted
	data["has_access"] = node.has_object_access(body, only_target)
	data["connected"] = body.cyberspace_session?.is_connected_to_node(node)
	data["can_ice"] = !is_trace && !ice.is_breached() && node.can_open_ice_hack()
	data["combat_mode"] = body.combat_mode
	data["protection_integrity"] = is_trace ? node.get_object_protection_integrity_percent(only_target) : node.get_protection_integrity_percent()
	data["protection"] = list(
		"model" = ice.model,
		"model_name" = ice.model_name,
		"reserve" = ice.current_reserve,
		"max_reserve" = ice.get_max_reserve(),
		"breached" = ice.is_breached(),
		"alarm" = ice.alarm_triggered,
		"manufacturer_diversity" = node.get_manufacturer_diversity_count(),
		"manufacturer_diversity_bonus" = round(node.get_manufacturer_diversity_bonus() * 100),
	)

	var/list/live_objects = is_trace ? list(only_target) : node.get_live_objects()
	data["objects_count"] = length(live_objects)
	var/list/objects = list()
	var/object_index = 1
	for(var/atom/movable/live_object as anything in live_objects)
		objects += list(cyberspace_node_object_ui_data(live_object, object_index, node, body))
		object_index++
	data["objects"] = objects
	return data

/proc/cyberspace_node_ui_act(action, list/params, datum/tgui/ui, mob/user, datum/cyberspace_node/node, atom/visual_anchor, node_name)
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body?.cyberspace_session?.active || QDELETED(body.cyberspace_session.avatar) || QDELETED(node) || !node.valid_projection(visual_anchor))
		to_chat(body || user, span_warning("Связь с узлом потеряна. Откройте проекцию заново."))
		return FALSE
	if(!cyberspace_node_requires_adjacent(body, visual_anchor))
		return FALSE
	var/is_trace = istype(visual_anchor, /obj/effect/cyberspace_object_trace)
	if(is_trace && (action == "attack" || action == "ice"))
		to_chat(body, span_warning("Через след доступно только связанное устройство. Выберите его в списке."))
		return FALSE
	switch(action)
		if("connect")
			return node.start_cyberspace_connection(body, visual_anchor)
		if("extract")
			return !!node.extract_connected_net_data(body, visual_anchor)
		if("attack")
			return node.start_cyberspace_attack(body, visual_anchor)
		if("ice")
			return !!node.start_ice_hack(body, visual_anchor)
		if("refresh")
			to_chat(body, span_notice("Сведения о [node_name] обновлены."))
			return TRUE
	var/atom/movable/target = cyberspace_node_ui_target(node, params)
	if(!target || (is_trace && node.get_visual_anchor_object(visual_anchor) != target))
		to_chat(body, span_warning("Устройство больше недоступно через [node_name]."))
		return FALSE
	switch(action)
		if("attack_object")
			return node.start_cyberspace_attack(body, visual_anchor, target)
		if("ice_object")
			return node.start_object_ice_hack(body, target, visual_anchor = visual_anchor)
	return node.run_control_mode(body, target, action, visual_anchor)

/proc/cyberspace_node_ui_target(datum/cyberspace_node/node, list/params)
	if(!node || !params)
		return null
	var/target_ref = params["target_ref"]
	if(!istext(target_ref))
		return null
	for(var/atom/movable/linked_object as anything in node.get_live_objects())
		if(node.get_object_ref_key(linked_object) == target_ref)
			return linked_object
	return null

/proc/cyberspace_target_functions(atom/movable/target)
	if(QDELETED(target))
		return list()
	if(iscarbon(target))
		return list("interface")
	var/list/functions = list()
	if(cyberspace_target_can_open_ui(target))
		functions += "interface"
	if(cyberspace_target_can_emag(target))
		functions += "emag_activate"
	if(cyberspace_target_can_emp(target))
		functions += "emp_activate"
	if(cyberspace_target_can_shutdown(target))
		functions += "shutdown"
	if(cyberspace_target_can_toggle_door(target))
		functions += "door_toggle"
	if(cyberspace_target_can_toggle_bolts(target))
		functions += "bolt_toggle"
	if(cyberspace_target_can_toggle_electrified(target))
		functions += "electrify_toggle"
	if(cyberspace_target_can_inspect_camera(target))
		functions += "camera_inspect"
	if(cyberspace_target_can_rotate_camera(target))
		functions += "camera_rotate"
	if(cyberspace_target_can_toggle_panel(target))
		functions += "panel_toggle"
	if(cyberspace_target_can_toggle_power(target))
		functions += "power_toggle"
	if(cyberspace_target_can_toggle_contraband(target))
		functions += "contraband_toggle"
	if(cyberspace_target_can_toggle_apc_breaker(target))
		functions += "apc_breaker_toggle"
	if(cyberspace_target_can_toggle_apc_nightshift(target))
		functions += "apc_nightshift_toggle"
	if(cyberspace_target_can_toggle_turret_power(target))
		functions += "turret_power_toggle"
	if(cyberspace_target_can_toggle_turret_lethal(target))
		functions += "turret_lethal_toggle"
	if(cyberspace_target_can_toggle_turret_silicons(target))
		functions += "turret_silicon_toggle"
	if(cyberspace_target_can_toggle_light(target))
		functions += "light_toggle"
	if(cyberspace_target_can_toggle_device(target))
		functions += "device_toggle"
	return functions

/proc/cyberspace_node_object_ui_data(atom/movable/target, object_index, datum/cyberspace_node/node = null, mob/living/user = null)
	var/list/functions = cyberspace_target_functions(target)
	// A local-only TGUI would close at once when requested by a distant avatar.
	if(("interface" in functions) && !iscarbon(target) && !cp13_network_computer(target) && (!user?.client || target.ui_status(user, target.ui_state(user)) < UI_INTERACTIVE))
		functions -= "interface"
	var/list/permissions = node?.control_permissions(user, target, functions)
	var/datum/cyber_ice/object_ice = node?.get_object_ice(target)
	var/ref_key = node?.get_object_ref_key(target)
	var/obj/machinery/machine = target
	var/list/service
	if(istype(machine) && permissions?["panel_toggle"] && machine.panel_open)
		service = list(
			"operational" = machine.is_operational,
			"powered" = !(machine.machine_stat & NOPOWER),
			"integrity" = machine.uses_integrity ? round(machine.get_integrity() / max(machine.max_integrity, 1) * 100) : null,
			"alarm" = !!(locate(/obj/item/cyberpunk_alarm_trigger) in machine),
		)
		if(istype(machine, /obj/machinery/power/apc))
			var/obj/machinery/power/apc/controller = machine
			service["breaker"] = controller.operating
			service["nightshift"] = controller.nightshift_lights
			service["charge"] = controller.cell ? round(controller.cell.percent()) : null
	return list(
		"service" = service,
		"index" = object_index,
		"ref" = ref_key,
		"name" = target.name,
		"type" = "[target.type]",
		"category" = cyberspace_node_object_category(target),
		"status" = cyberspace_node_object_status(target),
		"can_attack" = node && object_ice && !iscarbon(target) && !object_ice.is_breached() && !node.get_ice().is_breached(),
		"critical_ice" = is_cyberspace_ice_hack_target(target),
		"access" = node?.has_object_access(user, target),
		"can_breach_ice" = is_cyberspace_ice_hack_target(target) && node && object_ice && !object_ice.is_breached() && (iscarbon(target) || !node.get_ice().is_breached()),
		"permissions" = permissions,
		"extracted" = ref_key ? !!node?.extracted_object_refs[ref_key] : FALSE,
		"reserve" = object_ice?.current_reserve || 0,
		"max_reserve" = object_ice?.get_max_reserve() || 0,
		"protection_integrity" = node ? node.get_object_protection_integrity_percent(target) : 0,
		"functions" = functions,
	)

/proc/cyberspace_node_object_category(atom/movable/target)
	if(istype(target, /obj/machinery/door))
		return "door"
	if(istype(target, /obj/machinery/computer) || cp13_network_computer(target))
		return "computer"
	if(istype(target, /obj/machinery/camera))
		return "camera"
	if(istype(target, /obj/machinery/vending))
		return "vending"
	if(istype(target, /obj/machinery/power/apc))
		return "power"
	if(istype(target, /obj/machinery/airalarm) || istype(target, /obj/machinery/firealarm))
		return "alarm"
	if(istype(target, /obj/structure/server) || istype(target, /obj/machinery/telecomms/server) || istype(target, /obj/machinery/rnd/server))
		return "server"
	if(isliving(target))
		return "neural"
	if(istype(target, /obj/item/organ/cyberimp))
		return "implant"
	if(istype(target, /obj/machinery))
		return "machine"
	return "object"

/proc/cyberspace_node_object_status(atom/movable/target)
	if(!target)
		return "missing"
	if("machine_stat" in target.vars)
		var/machine_state = target.vars["machine_stat"]
		if(machine_state & BROKEN)
			return "broken"
		if(machine_state & NOPOWER)
			return "no power"
		if(machine_state & EMPED)
			return "emp"
		return "online"
	if(QDELETED(target))
		return "deleted"
	return "active"

/obj/effect/cyberspace_object_trace
	name = "network trace"
	desc = "A local object's digital trace inside this cyberspace node."
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	alpha = 170
	color = "#18d8ff"
	mouse_opacity = MOUSE_OPACITY_ICON
	var/datum/weakref/linked_object_ref
	var/datum/cyberspace_node/node

/obj/effect/cyberspace_object_trace/Initialize(mapload, atom/movable/linked_object, datum/cyberspace_node/source_node)
	. = ..()
	node = source_node
	if(linked_object)
		linked_object_ref = WEAKREF(linked_object)
		if(cp13_is_portable_computer(linked_object))
			RegisterSignals(linked_object, list(COMSIG_MODULAR_COMPUTER_SHUT_DOWN, COMSIG_QDELETING), PROC_REF(on_mobile_offline))
		appearance = linked_object.appearance
		dir = linked_object.dir
		layer = ABOVE_MOB_LAYER
		plane = GAME_PLANE
		alpha = 170
		color = "#18d8ff"
		name = "trace: [linked_object.name]"
		desc = "Digital trace of [linked_object] ([linked_object.type]). LMB opens node actions, combat LMB attacks protection. RMB connects first, then extracts data."
		maptext = "<span class='maptext' style='color:#18d8ff;text-shadow:0 0 4px #18d8ff;font-size:7px'>TRACE</span>"
		maptext_width = 64
		maptext_x = -16
		maptext_y = 18

/// Hide the endpoint immediately, even when the network has no active viewers.
/obj/effect/cyberspace_object_trace/proc/on_mobile_offline()
	SIGNAL_HANDLER
	var/datum/cyberspace_layer/network = SScyberspace?.get_layer()
	if(network && network.mobile_traces[linked_object_ref] == src)
		network.mobile_traces -= linked_object_ref
	qdel(src)

/obj/effect/cyberspace_object_trace/Destroy(force)
	linked_object_ref = null
	node = null
	return ..()

/obj/effect/cyberspace_object_trace/Click(location, control, params)
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		return ..()
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		attack_hand_secondary(usr, modifiers)
	else
		attack_hand(usr, modifiers)
	return TRUE

/obj/effect/cyberspace_object_trace/attack_hand(mob/user, list/modifiers)
	if(!cyberspace_node_requires_adjacent(user, src))
		return TRUE
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node?.valid_projection(src))
		to_chat(body || user, span_warning("Проекция потеряла связь с устройством."))
		return TRUE
	if(body.combat_mode)
		node.start_cyberspace_attack(body, src)
		return TRUE
	ui_interact(body)
	return TRUE

/obj/effect/cyberspace_object_trace/attack_hand_secondary(mob/user, list/modifiers)
	if(!cyberspace_node_requires_adjacent(user, src))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node?.valid_projection(src))
		to_chat(body || user, span_warning("Проекция потеряла связь с устройством."))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(!body.cyberspace_session?.is_connected_to_node(node))
		node.start_cyberspace_connection(body, src)
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	node.extract_connected_net_data(body, src)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/effect/cyberspace_object_trace/ui_state(mob/user)
	return GLOB.always_state

/obj/effect/cyberspace_object_trace/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!body || !node)
		return
	ui = SStgui.try_update_ui(body, src, ui)
	if(!ui)
		ui = new(body, src, "CyberNode", name)
		ui.open()

/obj/effect/cyberspace_object_trace/ui_data(mob/user)
	return cyberspace_node_ui_data(user, node, name, src)

/obj/effect/cyberspace_object_trace/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(action == "change_ui_state")
		return
	return cyberspace_node_ui_act(action, params, ui, ui.user || usr, node, src, name)

/obj/effect/cyberspace_imprint_shell
	name = "neural imprint"
	desc = "A green neural-interface trace. It can be attacked as a personal ICE target."
	icon = 'icons/obj/lighting.dmi'
	icon_state = "orb"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	alpha = CYBERSPACE_IMPRINT_ALPHA
	color = "#4cff6b"
	mouse_opacity = MOUSE_OPACITY_ICON
	var/datum/weakref/body_ref

/obj/effect/cyberspace_imprint_shell/Initialize(mapload, mob/living/target_body)
	. = ..()
	if(target_body)
		body_ref = WEAKREF(target_body)
		name = "[target_body.real_name || target_body.name]'s neural imprint"

/obj/effect/cyberspace_imprint_shell/Destroy(force)
	body_ref = null
	return ..()

/obj/effect/cyberspace_imprint_shell/Click(location, control, params)
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		return ..()
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		attack_hand_secondary(usr, modifiers)
	else
		attack_hand(usr, modifiers)
	return TRUE

/obj/effect/cyberspace_imprint_shell/attack_hand(mob/user, list/modifiers)
	cp13_open_neural_target(get_cyberspace_user_body(user), body_ref?.resolve(), src)
	return TRUE

/obj/effect/cyberspace_imprint_shell/attack_hand_secondary(mob/user, list/modifiers)
	return attack_hand(user, modifiers)

/obj/effect/cyberspace_imprint_shell/uplink
	desc = "Сетевой маяк шасси с ИИ-аплинком. Энграмма может занять свободный корпус, подойдя к маяку."
	color = "#ffb94b"

/obj/effect/cyberspace_imprint_shell/uplink/Initialize(mapload, mob/living/target_body)
	. = ..()
	name = "Корпус: [target_body?.name || "ИИ-аплинк"]"

/obj/effect/cyberspace_imprint_shell/uplink/attack_hand(mob/user, list/modifiers)
	var/mob/living/pilot = get_cyberspace_user_body(user)
	var/datum/cyberspace_session/session = pilot?.cyberspace_session
	if(!session?.active || !session.avatar || !Adjacent(session.avatar))
		pilot?.balloon_alert(pilot, "подойдите к маяку корпуса")
		return TRUE
	var/mob/living/carbon/chassis = body_ref?.resolve()
	var/obj/item/organ/brain/cybernetic/ai/uplink = chassis?.get_organ_slot(ORGAN_SLOT_BRAIN)
	if(!istype(uplink) || !session.enter_uplink_shell(uplink))
		pilot.balloon_alert(pilot, "корпус недоступен")
	return TRUE

/obj/effect/cyberspace_imprint_shell/uplink/attack_hand_secondary(mob/user, list/modifiers)
	return attack_hand(user, modifiers)

/obj/effect/cyberspace_storage_node
	name = "network storage node"
	desc = "A Veil storage node. It can be pulled into the physical world and opened by a dedigitizer."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shield2"
	color = "#ffd447"
	alpha = 210
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	var/claimed = FALSE

/obj/effect/cyberspace_storage_node/Click(location, control, params)
	attack_hand(usr, params2list(params))
	return TRUE

/obj/effect/cyberspace_storage_node/attack_hand(mob/user, list/modifiers)
	if(claimed)
		to_chat(user, span_warning("The storage node has already been extracted."))
		return TRUE
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!istype(body))
		to_chat(user, span_warning("You need a physical body link to pull the storage out."))
		return TRUE
	claimed = TRUE
	color = "#7a6b28"
	alpha = 90
	var/obj/item/cyberspace_storage/storage = new(body.drop_location())
	if(body.put_in_hands(storage))
		to_chat(body, span_notice("You pull [storage] through your neural interface."))
	else
		to_chat(body, span_notice("[storage] materializes near your body."))
	return TRUE

/obj/effect/cyberspace_old_data_vault
	name = "old data vault"
	desc = "An ancient Veil data vault. Its shell resists extraction until its structure is broken."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shield2"
	color = "#b315ff"
	alpha = 230
	anchored = TRUE
	density = TRUE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE
	var/integrity = CYBERSPACE_VEIL_DATA_VAULT_BASE_INTEGRITY
	var/vault_max_integrity = CYBERSPACE_VEIL_DATA_VAULT_BASE_INTEGRITY
	var/vault_level = 1
	var/charge = 0
	var/claimed = FALSE
	var/next_guard_spawn = 0
	var/list/datum/weakref/guard_refs = list()

/obj/effect/cyberspace_old_data_vault/Initialize(mapload)
	. = ..()
	update_vault_integrity()
	addtimer(CALLBACK(src, PROC_REF(guard_loop)), CYBERSPACE_VEIL_DATA_VAULT_GUARD_COOLDOWN)

/obj/effect/cyberspace_old_data_vault/Destroy(force)
	guard_refs = null
	return ..()

/obj/effect/cyberspace_old_data_vault/Click(location, control, params)
	attack_hand(usr, params2list(params))
	return TRUE

/obj/effect/cyberspace_old_data_vault/attack_hand(mob/user, list/modifiers)
	if(claimed)
		to_chat(user, span_warning("[src] is already collapsing."))
		return TRUE
	var/mob/living/body = get_cyberspace_user_body(user)
	if(!istype(body))
		to_chat(user, span_warning("You need a physical body link to crack [src]."))
		return TRUE
	take_vault_damage(CYBERSPACE_VEIL_DATA_VAULT_ATTACK_DAMAGE, body)
	return TRUE

/obj/effect/cyberspace_old_data_vault/proc/update_vault_integrity()
	vault_max_integrity = CYBERSPACE_VEIL_DATA_VAULT_BASE_INTEGRITY + ((vault_level - 1) * CYBERSPACE_VEIL_DATA_VAULT_LEVEL_INTEGRITY)
	integrity = min(integrity || vault_max_integrity, vault_max_integrity)
	name = "old data vault L[vault_level]"
	return TRUE

/obj/effect/cyberspace_old_data_vault/proc/take_vault_damage(amount, mob/living/body)
	if(amount <= 0 || claimed)
		return FALSE
	integrity = max(0, integrity - amount)
	visible_message(span_warning("[src] flickers under the attack. Integrity: [integrity]/[vault_max_integrity]."))
	if(integrity > 0)
		return TRUE
	release_data_chip(body)
	return TRUE

/obj/effect/cyberspace_old_data_vault/proc/release_data_chip(mob/living/body)
	if(claimed)
		return FALSE
	claimed = TRUE
	var/obj/item/cyberspace_old_data_chip/chip = new(body?.drop_location() || drop_location())
	chip.reward_level = vault_level
	chip.reward_key = generate_veil_reward_key()
	if(body?.put_in_hands(chip))
		to_chat(body, span_notice("You pull [chip] from the collapsing old data vault."))
	else if(body)
		to_chat(body, span_notice("[chip] materializes near your body."))
	visible_message(span_danger("[src] collapses into old data fragments."))
	qdel(src)
	return TRUE

/obj/effect/cyberspace_old_data_vault/proc/absorb_alternative(mob/living/basic/cyberspace_alternative/alternative)
	if(claimed || !alternative || get_dist(src, alternative) > CYBERSPACE_VEIL_DATA_VAULT_GUARD_RANGE)
		return FALSE
	charge++
	visible_message(span_notice("[src] absorbs a broken alternative imprint. Charge: [charge]/[CYBERSPACE_VEIL_DATA_VAULT_CHARGE_PER_LEVEL]."))
	if(charge < CYBERSPACE_VEIL_DATA_VAULT_CHARGE_PER_LEVEL || vault_level >= CYBERSPACE_VEIL_DATA_VAULT_MAX_LEVEL)
		return TRUE
	charge = 0
	vault_level++
	var/old_max = vault_max_integrity
	update_vault_integrity()
	integrity += vault_max_integrity - old_max
	visible_message(span_danger("[src] rises to level [vault_level]. More alternatives answer its call."))
	return TRUE

/obj/effect/cyberspace_old_data_vault/proc/get_max_guards()
	return CYBERSPACE_VEIL_DATA_VAULT_BASE_GUARDS + ((vault_level - 1) * CYBERSPACE_VEIL_DATA_VAULT_GUARDS_PER_LEVEL)

/obj/effect/cyberspace_old_data_vault/proc/prune_guards()
	if(!guard_refs)
		guard_refs = list()
	var/live_count = 0
	for(var/i = length(guard_refs), i >= 1, i--)
		var/datum/weakref/guard_ref = guard_refs[i]
		var/mob/living/basic/cyberspace_alternative/guard = guard_ref?.resolve()
		if(!guard || QDELETED(guard) || guard.stat == DEAD)
			guard_refs.Cut(i, i + 1)
			continue
		live_count++
	return live_count

/obj/effect/cyberspace_old_data_vault/proc/guard_loop()
	if(QDELETED(src) || claimed)
		return
	if(world.time >= next_guard_spawn)
		next_guard_spawn = world.time + CYBERSPACE_VEIL_DATA_VAULT_GUARD_COOLDOWN
		var/live_guards = prune_guards()
		if(live_guards < get_max_guards())
			spawn_guard()
	addtimer(CALLBACK(src, PROC_REF(guard_loop)), CYBERSPACE_VEIL_DATA_VAULT_GUARD_COOLDOWN)

/obj/effect/cyberspace_old_data_vault/proc/spawn_guard()
	var/turf/destination = SScyberspace.global_layer?.pick_veil_turf_near(src, CYBERSPACE_VEIL_DATA_VAULT_GUARD_RANGE)
	if(!destination)
		return FALSE
	var/mob/living/basic/cyberspace_alternative/guard = new(destination)
	guard_refs += WEAKREF(guard)
	guard.find_veil_target()
	return TRUE

#define APP_CRACKER_SCAN_RANGE 10
#define APP_CRACKER_CRACK_INTERVAL (10 SECONDS)
#define APP_CRACKER_LOG_LIMIT 80

// Physical NTOS-side cyberspace access. Kept here to avoid adding a new DME include while the
// cyberspace app pipeline is still being proven out.
/datum/computer_file/program/app_cracker
	filename = "appcracker"
	filedesc = "App Cracker"
	extended_desc = "Command-line cyberspace node scanner and ICE breaker."
	downloader_category = PROGRAM_CATEGORY_SCIENCE
	size = 8
	tgui_id = "NtosAppCracker"
	program_icon = "terminal"
	always_update_ui = TRUE
	alert_able = TRUE
	var/list/terminal_log = list()
	var/datum/cyberspace_node/connected_node
	var/atom/movable/selected_object
	/// A T-address stays scoped even if its device is removed mid-command.
	var/datum/weakref/trace_ref
	var/datum/weakref/operator_ref
	var/crack_active = FALSE
	var/next_crack_at = 0
	var/crack_ticks = 0
	/// Invalidate remote windows even if the same device is selected again.
	var/connection_generation = 0

/datum/computer_file/program/app_cracker/New()
	. = ..()
	append_log("App Cracker booted. Type help.")

/datum/computer_file/program/app_cracker/Destroy()
	terminal_log = null
	connected_node = null
	selected_object = null
	trace_ref = null
	operator_ref = null
	return ..()

/datum/computer_file/program/app_cracker/on_start(mob/living/user)
	. = ..()
	if(!.)
		return FALSE
	set_operator(user)
	append_log("Local endpoint: [computer || "unknown"].")
	return TRUE

/datum/computer_file/program/app_cracker/proc/reset_connection()
	connection_generation++
	stop_crack(null)
	crack_ticks = 0
	connected_node = null
	selected_object = null
	trace_ref = null

/datum/computer_file/program/app_cracker/proc/set_operator(mob/living/user)
	if(operator_ref?.resolve() == user && user)
		return
	reset_connection()
	operator_ref = user ? WEAKREF(user) : null

/datum/computer_file/program/app_cracker/on_made_active_program(mob/user)
	. = ..()
	set_operator(isliving(user) ? user : null)

/datum/computer_file/program/app_cracker/ui_close(mob/user)
	. = ..()
	// Closing a second viewer's window must not interrupt the operator.
	if(user && operator_ref?.resolve() == user)
		set_operator(null)

/datum/computer_file/program/app_cracker/kill_program(mob/user)
	. = ..()
	if(.)
		set_operator(null)

/datum/computer_file/program/app_cracker/process_tick(seconds_per_tick)
	. = ..()
	if(!crack_active || world.time < next_crack_at)
		return TRUE
	var/mob/living/operator = operator_ref?.resolve()
	if(!operator || !connected_node)
		stop_crack("Crack stopped: operator or node lost.")
		return TRUE
	run_crack_tick(operator)
	return TRUE

/datum/computer_file/program/app_cracker/ui_data(mob/user)
	var/list/data = list()
	data["log"] = terminal_log || list()
	data["connected"] = !!connected_node
	data["connectedName"] = connected_node ? app_cracker_node_name(connected_node) : "none"
	data["connectedDns"] = connected_node ? app_cracker_dns(connected_node, "N") : ""
	data["selected"] = !!selected_object
	data["selectedName"] = selected_object ? selected_object.name : "none"
	data["selectedDns"] = selected_object ? app_cracker_dns(selected_object, "O") : ""
	data["cracking"] = crack_active
	data["nextCrack"] = crack_active ? max(0, round((next_crack_at - world.time) / 10)) : 0
	data["integrity"] = connection_integrity()
	return data

/datum/computer_file/program/app_cracker/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	var/mob/living/user = ui?.user || usr
	if(!istype(user))
		return FALSE
	set_operator(user)
	switch(action)
		if("submit")
			return run_command(user, params?["command"])
		if("clear")
			terminal_log = list()
			append_log("Screen cleared.")
			return TRUE
	return FALSE

/datum/computer_file/program/app_cracker/proc/append_log(message)
	LAZYINITLIST(terminal_log)
	terminal_log += "[time_stamp()] [message]"
	if(length(terminal_log) > APP_CRACKER_LOG_LIMIT)
		terminal_log.Cut(1, length(terminal_log) - APP_CRACKER_LOG_LIMIT + 1)

/datum/computer_file/program/app_cracker/proc/time_stamp()
	return time2text(world.timeofday, "hh:mm:ss")

/datum/computer_file/program/app_cracker/proc/run_command(mob/living/user, command)
	if(!user)
		append_log("ERR: no operator.")
		return FALSE
	var/raw_command = trim("[command]", 120)
	if(!length(raw_command))
		to_chat(user, span_warning("Введите команду терминала."))
		return FALSE
	append_log("> [raw_command]")
	var/list/parts = app_cracker_command_parts(raw_command)
	if(!length(parts))
		return FALSE
	var/verb = LOWER_TEXT(parts[1])
	var/arg = length(parts) >= 2 ? parts[2] : null
	switch(verb)
		if("help")
			print_help()
		if("status")
			print_status(user)
		if("clear")
			terminal_log = list()
			append_log("Screen cleared.")
		if("ls")
			run_ls(arg)
		if("ping")
			run_ping(arg)
		if("connect")
			if(run_connect(arg))
				to_chat(user, span_notice("Подключение установлено — [selected_object || connected_node.anchor]."))
			else
				to_chat(user, span_warning("Узел или след недоступен."))
		if("disconnect")
			reset_connection()
			append_log("Disconnected.")
			to_chat(user, span_notice("Терминал отключён от узла."))
		if("select")
			if(run_select(arg))
				to_chat(user, span_notice("Выбрано устройство — [selected_object]."))
			else
				to_chat(user, span_warning("Устройство недоступно через это подключение."))
		if("crack")
			run_crack(user, arg)
		if("stop")
			if(crack_active)
				stop_crack("Crack stopped.")
				to_chat(user, span_notice("Взлом остановлен."))
			else
				append_log("No active crack.")
				to_chat(user, span_warning("Активного взлома нет."))
		if("key")
			run_key(user)
		else
			if(findtext(verb, "proc/") == 1)
				run_proc_command(user, verb)
			else
				append_log("ERR: unknown command. Type help.")
				to_chat(user, span_warning("Команда не распознана. Введите help для справки."))
	return TRUE

/datum/computer_file/program/app_cracker/proc/app_cracker_command_parts(raw_command)
	var/list/parts = list()
	for(var/segment in splittext(raw_command, " "))
		segment = trim(segment)
		if(length(segment))
			parts += segment
	return parts

/datum/computer_file/program/app_cracker/proc/print_help()
	append_log("Core: help, status, ls -node, ls -trace, ls -objs, ping <id>, connect <id>, select <id>, crack id, stop, key, disconnect.")
	append_log("Use ls -objs to find an object, then select <id> and enter one of its listed proc/ commands, for example proc/light_toggle.")
	append_log("Examples: proc/interface opens the selected device's interface, and proc/emp activates EMP.")
	append_log("Crack repeats every 10 seconds. Hacking skill improves ICE damage and lowers detection chance.")
	append_log("Key copies breached device keys to your neural memory. Select an object to limit the transfer.")
	if(connected_node)
		append_log("Connected node functions depend on selected object type.")

/datum/computer_file/program/app_cracker/proc/print_status(mob/living/user)
	append_log("Scan range: [APP_CRACKER_SCAN_RANGE] tiles. Hacking skill: [user.get_cyber_hacking_skill()].")
	if(!connected_node)
		append_log("No active node connection.")
		return
	if(trace_ref)
		append_log(connection_valid() ? "TRACE [selected_object.name] integrity [connection_integrity()]%." : "ERR: trace lost.")
		return
	append_log("Node [app_cracker_dns(connected_node, "N")] [app_cracker_node_name(connected_node)] integrity [connected_node.get_protection_integrity_percent()]%, access [connected_node.get_ice().is_breached() ? "open" : (connected_node.has_access(user) ? "partial" : "locked")].")
	if(selected_object)
		append_log("Selected [app_cracker_dns(selected_object, "O")] [selected_object.name].")

/datum/computer_file/program/app_cracker/proc/run_ls(arg)
	switch(LOWER_TEXT("[arg]"))
		if("-node", "-nodes", "node", "nodes")
			var/list/nodes = get_scanned_nodes()
			append_log("Nodes in range: [length(nodes)].")
			for(var/datum/cyberspace_node/node as anything in nodes)
				append_log("[app_cracker_dns(node, "N")] [app_cracker_node_name(node)]")
		if("-trace", "-traces", "trace", "traces")
			var/count = 0
			for(var/datum/cyberspace_node/node as anything in get_scanned_nodes())
				for(var/atom/movable/object as anything in node.get_live_objects())
					if(!object_in_scan_range(object))
						continue
					count++
					append_log("[app_cracker_dns(object, "T")] trace:[object.name] node:[app_cracker_dns(node, "N")]")
			if(!count)
				append_log("No traces in scan range.")
		if("-objs", "-obj", "objs", "obj")
			if(!connected_node)
				append_log("ERR: connect to a node first.")
				return
			var/index = 1
			for(var/atom/movable/object as anything in connected_node.get_live_objects())
				if(trace_ref && trace_ref.resolve() != object)
					continue
				var/list/object_data = cyberspace_node_object_ui_data(object, index, connected_node, operator_ref?.resolve())
				append_log("[app_cracker_dns(object, "O")] [object.name] ice:[object_data["reserve"]]/[object_data["max_reserve"]] access:[object_data["access"] ? "open" : "locked"] commands:[format_proc_commands(object_data["functions"])]")
				index++
			if(index == 1)
				append_log("Node has no live objects.")
		else
			append_log("Usage: ls -node | ls -trace | ls -objs")

/datum/computer_file/program/app_cracker/proc/run_ping(arg)
	if(!length(arg))
		append_log("Usage: ping <dns>")
		return
	var/datum/cyberspace_node/node = findtext(arg, "T-") == 1 ? null : find_node_by_dns(arg)
	if(node)
		append_log("PING [app_cracker_dns(node, "N")]: [app_cracker_node_name(node)] integrity [node.get_protection_integrity_percent()]%, objects [node.get_object_count()], net-data [node.net_data].")
		return
	var/atom/movable/object = find_object_by_dns(arg)
	if(object)
		var/datum/cyberspace_node/object_node = find_node_for_object(object)
		var/list/object_data = cyberspace_node_object_ui_data(object, 1, object_node, operator_ref?.resolve())
		append_log("PING [app_cracker_dns(object, "O")]: [object.name] [object_data["category"]] ice:[object_data["reserve"]]/[object_data["max_reserve"]] commands:[format_proc_commands(object_data["functions"])]")
		return
	append_log("ERR: no node, trace, or object matches [arg].")

/datum/computer_file/program/app_cracker/proc/connection_valid()
	if(QDELETED(connected_node))
		return FALSE
	if(cp13_is_portable_computer(connected_node.anchor))
		var/obj/item/modular_computer/device = connected_node.anchor
		if(!device.cp13_mobile_online() || !object_in_scan_range(device))
			return FALSE
	return !trace_ref || (trace_ref.resolve() == selected_object && connected_node.has_object(selected_object))

/datum/computer_file/program/app_cracker/proc/connection_integrity()
	if(!connection_valid())
		return 0
	return trace_ref ? connected_node.get_object_protection_integrity_percent(selected_object) : connected_node.get_protection_integrity_percent()

/datum/computer_file/program/app_cracker/proc/run_connect(arg)
	var/datum/cyberspace_node/node = find_node_by_dns(arg)
	if(!node)
		append_log("ERR: node not found. Use ls -node or connect by trace dns.")
		return FALSE
	var/atom/movable/trace
	if(cp13_is_portable_computer(node.anchor))
		trace = node.anchor
	else if(findtext(uppertext(arg), "T-") == 1)
		for(var/atom/movable/device as anything in node.get_live_objects())
			if(app_cracker_dns(device, "T") == uppertext(arg))
				trace = device
				break
		if(!trace)
			append_log("ERR: trace lost.")
			return FALSE
	reset_connection()
	connected_node = node
	selected_object = trace
	trace_ref = trace ? WEAKREF(trace) : null
	append_log("Connected to [uppertext(arg)] [trace ? trace.name : app_cracker_node_name(node)]. Integrity [connection_integrity()]%.")
	return TRUE

/datum/computer_file/program/app_cracker/proc/run_select(arg)
	if(!connected_node)
		append_log("ERR: connect to a node first.")
		return
	var/atom/movable/object = find_connected_object_by_dns(arg)
	if(!object || (trace_ref && object != trace_ref.resolve()))
		append_log("ERR: object not found in connected node. Use ls -objs.")
		return
	if(selected_object != object)
		connection_generation++
	selected_object = object
	var/list/object_data = cyberspace_node_object_ui_data(object, 1, connected_node, operator_ref?.resolve())
	append_log("Selected [app_cracker_dns(object, "O")] [object.name]. ICE [object_data["reserve"]]/[object_data["max_reserve"]]. Commands: [format_proc_commands(object_data["functions"])].")
	return TRUE

/datum/computer_file/program/app_cracker/proc/run_crack(mob/living/user, arg)
	if(length(arg) && !run_connect(arg))
		to_chat(user, span_warning("Адрес недоступен."))
		return
	if(!connection_valid() || (trace_ref && iscarbon(selected_object)))
		append_log("ERR: connect to a live node or device first.")
		to_chat(user, span_warning("Выберите доступный узел или след устройства."))
		return
	crack_active = TRUE
	crack_ticks = 0
	next_crack_at = world.time
	append_log("Crack started.")
	run_crack_tick(user)

/datum/computer_file/program/app_cracker/proc/run_crack_tick(mob/living/user)
	if(!connection_valid() || !user || (trace_ref && iscarbon(selected_object)))
		stop_crack("Crack stopped: endpoint lost.")
		if(user)
			to_chat(user, span_warning("Связь с целью потеряна. Взлом остановлен."))
		return FALSE
	var/atom/movable/device = trace_ref?.resolve()
	var/datum/cyber_ice/defense = device ? connected_node.get_object_ice(device) : connected_node.get_ice()
	if(!connected_node.get_ice().is_breached() && !defense.is_breached())
		var/damage = connected_node.get_cyber_attack_damage(user)
		defense.apply_reserve_damage(damage)
		crack_ticks++
		if(connected_node.roll_connection_alarm(user, null, TRUE, device))
			ping_laptop("TRACE DETECTED: node pinged this terminal endpoint.")
		append_log("Crack tick [crack_ticks]: -[damage] reserve, [defense.current_reserve] left, integrity [connection_integrity()]%.")
	if(connected_node.get_ice().is_breached() || defense.is_breached())
		stop_crack("Crack complete: ICE reserve broken.")
		to_chat(user, span_notice("ЛЁД [device || connected_node.anchor] снят."))
		return TRUE
	if(crack_ticks == 1)
		to_chat(user, span_notice("Взлом запущен. Остаток защиты — [connection_integrity()]%."))
	next_crack_at = world.time + APP_CRACKER_CRACK_INTERVAL
	return TRUE

/datum/computer_file/program/app_cracker/proc/stop_crack(message)
	crack_active = FALSE
	next_crack_at = 0
	if(length(message))
		append_log(message)

/datum/computer_file/program/app_cracker/proc/ping_laptop(message)
	append_log(message)
	alert_pending = TRUE
	if(computer)
		computer.visible_message(span_warning("[computer] emits a sharp intrusion warning ping."))

/datum/computer_file/program/app_cracker/proc/run_key(mob/living/user)
	if(!connection_valid())
		append_log("ERR: connect to a node first.")
		to_chat(user, span_warning("Нет активного подключения к цели."))
		return
	// The terminal log can outlive the operator. Keep the codes in their neural memory.
	var/key_count = connected_node.copy_breached_keys(user, selected_object)
	if(!key_count)
		to_chat(user, span_warning("Нет доступных ключей. Проверьте нейроинтерфейс и защиту цели."))
		append_log("ERR: no keys available. Check the neural link and breach the target ICE.")
		return
	to_chat(user, span_notice("Криптоключи загружены в память ([key_count])."))
	append_log("OK: [key_count] key(s) transferred to neural memory.")

/// List full terminal commands without changing the function IDs used by the node UI.
/datum/computer_file/program/app_cracker/proc/format_proc_commands(list/functions)
	if(!length(functions))
		return "none"
	var/list/commands = list()
	for(var/function_id in functions)
		commands += "proc/[function_id]"
	return commands.Join(", ")

/datum/computer_file/program/app_cracker/proc/run_proc_command(mob/living/user, command)
	if(!connection_valid())
		to_chat(user, span_warning("Сначала подключитесь к узлу или следу."))
		append_log("ERR: connect to a node first.")
		return
	var/function_id = proc_command_to_function(command)
	if(!function_id)
		to_chat(user, span_warning("Неизвестная команда."))
		append_log("ERR: unknown proc command.")
		return
	if(function_id == "key")
		return run_key(user)
	if(function_id == "extract")
		var/extracted = connected_node.extract_net_data(user, selected_object)
		to_chat(user, extracted ? span_notice("Получено данных — [extracted].") : span_warning("Нет доступных сетевых данных."))
		append_log(extracted > 0 ? "Extracted [extracted] net-data." : "No net-data extracted.")
		return
	if(!connected_node.has_object(selected_object))
		selected_object = null
		to_chat(user, span_warning("Выберите подключённое устройство."))
		append_log("ERR: select an object first with select <id>. Use ls -objs to find its ID.")
		return
	var/list/object_data = cyberspace_node_object_ui_data(selected_object, 1, connected_node, user)
	if(!(function_id in object_data["functions"]))
		to_chat(user, span_warning("Устройство не поддерживает эту команду."))
		append_log("ERR: [selected_object.name] has no [function_id] endpoint.")
		return
	var/control_mode = function_id == "interface" ? "open_ui" : function_id
	var/success = connected_node.run_control_mode(user, selected_object, control_mode, computer)
	append_log(success ? "OK: [function_id] executed." : "ERR: [function_id] rejected.")

/datum/computer_file/program/app_cracker/proc/proc_command_to_function(command)
	switch(command)
		if("proc/emp")
			return "emp_activate"
		if("proc/shut", "proc/shutdown")
			return "shutdown"
		if("proc/hack", "proc/open_ui")
			return "interface"
		if("proc/setting", "proc/settings")
			return "interface"
		if("proc/key")
			return "key"
		if("proc/extract")
			return "extract"
	var/function_id = copytext(command, 6)
	if(length(function_id))
		return function_id
	return null

/datum/computer_file/program/app_cracker/proc/get_scanned_nodes()
	var/list/results = list()
	var/datum/cyberspace_layer/layer = SScyberspace.ensure_ready()
	if(!layer || !computer)
		return results
	for(var/datum/cyberspace_node/node as anything in layer.nodes)
		if(node_in_range(node))
			results += node
	for(var/obj/item/modular_computer/device as anything in GLOB.cp13_portable_computers)
		if(device == computer || !object_in_scan_range(device))
			continue
		var/datum/cyberspace_node/mobile = device.cp13_get_mobile_node()
		if(mobile)
			results += mobile
	return results

/datum/computer_file/program/app_cracker/proc/get_scan_origin_turf()
	if(connected_node && !cp13_is_portable_computer(connected_node.anchor))
		var/turf/cyber_point = locate(connected_node.cyber_x, connected_node.cyber_y, connected_node.source_z)
		if(cyber_point)
			return cyber_point
		var/turf/anchor_turf = get_turf(connected_node.anchor)
		if(anchor_turf)
			return anchor_turf
	return get_turf(computer)

/datum/computer_file/program/app_cracker/proc/turf_in_scan_range(turf/target_turf)
	var/turf/source_turf = get_scan_origin_turf()
	if(!source_turf || !target_turf || source_turf.z != target_turf.z)
		return FALSE
	return get_dist(source_turf, target_turf) <= APP_CRACKER_SCAN_RANGE

/datum/computer_file/program/app_cracker/proc/object_in_scan_range(atom/movable/object)
	// A portable radio is visible from this computer, even while a fixed node is selected.
	if(cp13_is_portable_computer(object))
		var/turf/source_site = get_turf(computer)
		var/turf/target_site = get_turf(object)
		return source_site && target_site && source_site.z == target_site.z && get_dist(source_site, target_site) <= APP_CRACKER_SCAN_RANGE
	return turf_in_scan_range(get_turf(object))

/datum/computer_file/program/app_cracker/proc/node_in_range(datum/cyberspace_node/node)
	if(!node)
		return FALSE
	var/turf/anchor_turf = get_turf(node.anchor)
	if(turf_in_scan_range(anchor_turf))
		return TRUE
	for(var/atom/movable/object as anything in node.get_live_objects())
		if(object_in_scan_range(object))
			return TRUE
	return FALSE

/datum/computer_file/program/app_cracker/proc/find_node_by_dns(dns)
	var/query = uppertext(trim("[dns]"))
	for(var/datum/cyberspace_node/node as anything in get_scanned_nodes())
		if(uppertext(app_cracker_dns(node, "N")) == query)
			return node
		for(var/atom/movable/object as anything in node.get_live_objects())
			if(!object_in_scan_range(object))
				continue
			if(uppertext(app_cracker_dns(object, "T")) == query)
				return node
	return null

/datum/computer_file/program/app_cracker/proc/find_object_by_dns(dns)
	var/query = uppertext(trim("[dns]"))
	if(connected_node)
		var/atom/movable/connected_match = find_connected_object_by_dns(query)
		if(connected_match)
			return connected_match
	for(var/datum/cyberspace_node/node as anything in get_scanned_nodes())
		for(var/atom/movable/object as anything in node.get_live_objects())
			if(!object_in_scan_range(object))
				continue
			if(uppertext(app_cracker_dns(object, "T")) == query || uppertext(app_cracker_dns(object, "O")) == query)
				return object
	return null

/datum/computer_file/program/app_cracker/proc/find_node_for_object(atom/movable/target)
	if(!target)
		return null
	if(connected_node?.has_object(target))
		return connected_node
	for(var/datum/cyberspace_node/node as anything in get_scanned_nodes())
		if(node.has_object(target))
			return node
	return null

/datum/computer_file/program/app_cracker/proc/find_connected_object_by_dns(dns)
	var/query = uppertext(trim("[dns]"))
	for(var/atom/movable/object as anything in connected_node?.get_live_objects())
		if(uppertext(app_cracker_dns(object, "O")) == query || uppertext(app_cracker_dns(object, "T")) == query || LOWER_TEXT(object.name) == LOWER_TEXT(query))
			return object
	return null

/proc/app_cracker_dns(datum/target, prefix = "X")
	if(!target)
		return ""
	var/static/list/dns_cache = list()
	var/key = "[prefix]-[REF(target)]"
	if(!dns_cache[key])
		dns_cache[key] = "[prefix]-[uppertext(copytext(md5("[key]-[GLOB.round_id]"), 1, 7))]"
	return dns_cache[key]

/proc/app_cracker_node_name(datum/cyberspace_node/node)
	return node?.physical_area?.name || "unmapped node"

#undef APP_CRACKER_SCAN_RANGE
#undef APP_CRACKER_CRACK_INTERVAL
#undef APP_CRACKER_LOG_LIMIT
