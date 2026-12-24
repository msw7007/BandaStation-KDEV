// Cyberpunk 13 cyberspace: cryptokeys and node access.
// Split from cyberimp internals; keep gameplay logic out of organ item definitions.

/datum/mind/proc/remember_cyber_cryptokey(datum/cyberspace_cryptokey/cryptokey)
	if(!cryptokey?.key)
		return FALSE
	cryptokey.code = cryptokey.key
	return remember_cyberpunk_crypto_key(cryptokey)

/datum/mind/proc/has_cyber_cryptokey(datum/cyberspace_cryptokey/cryptokey, required_right = "view")
	var/mob/living/memory_owner = current
	if(!cryptokey?.key || !istype(memory_owner))
		return FALSE
	return memory_owner.has_cyberpunk_crypto_key(cryptokey, required_right) || memory_owner.held_or_neck_card_has_cyberpunk_crypto_key(cryptokey, required_right)

/datum/mind/proc/add_cyber_net_data(amount)
	if(amount <= 0)
		return cyber_net_data
	cyber_net_data += amount
	return cyber_net_data

/datum/cyberspace_node
	/// Physical area this node abstracts.
	var/area/physical_area
	/// Physical area type is kept separately so nearest-node lookup can prefer the local area even if the area datum changes.
	var/physical_area_type
	/// Representative source-world Z level. Aggregate nodes can merge same-area objects across main-map Z levels.
	var/source_z = 0
	/// Single-object trace nodes are rendered as TRACE and never merged into aggregate area nodes.
	var/trace_only = FALSE
	/// Representative physical object for messages and fallback targeting.
	var/atom/movable/anchor
	var/cyber_x = 0
	var/cyber_y = 0
	var/list/linked_object_refs = list()
	var/list/datum/cyberspace_cryptokey/cryptokeys = list()
	var/datum/cyber_ice/ice
	var/net_data = 0
	var/list/datum/cyber_ice/object_ice_by_ref = list()
	var/list/object_net_data_by_ref = list()
	var/list/extracted_object_refs = list()
	var/extracted = FALSE

/datum/cyberspace_node/New(atom/movable/source)
	. = ..()
	anchor = source
	physical_area = get_area(source)
	physical_area_type = physical_area?.type
	if(source)
		source_z = source.z
		cyber_x = source.x
		cyber_y = source.y

/datum/cyberspace_node/Destroy(force)
	anchor = null
	physical_area = null
	physical_area_type = null
	linked_object_refs = null
	cryptokeys = null
	object_ice_by_ref = null
	object_net_data_by_ref = null
	extracted_object_refs = null
	QDEL_NULL(ice)
	return ..()

/datum/cyberspace_node/proc/prune_dead_object_refs()
	if(!linked_object_refs)
		linked_object_refs = list()
		return 0
	for(var/index in length(linked_object_refs) to 1 step -1)
		var/datum/weakref/object_ref = linked_object_refs[index]
		if(!object_ref || !object_ref.resolve())
			linked_object_refs.Cut(index, index + 1)
	return length(linked_object_refs)

/datum/cyberspace_node/proc/add_object(atom/movable/target, recenter = TRUE)
	prune_dead_object_refs()
	if(!target || length(linked_object_refs) >= CYBERSPACE_NODE_MAX_OBJECTS)
		return FALSE
	if(has_object(target))
		return FALSE
	var/old_count = length(linked_object_refs)
	linked_object_refs += WEAKREF(target)
	cryptokeys |= get_cyberpunk_device_key(target)
	var/ref_key = get_object_ref_key(target)
	var/object_net_data = get_cyberspace_net_data_amount(target)
	if(!iscarbon(target))
		object_ice_by_ref[ref_key] = create_cyber_object_ice(target)
	object_net_data_by_ref[ref_key] = object_net_data
	net_data += object_net_data
	if(recenter)
		var/new_count = old_count + 1
		cyber_x = round(((cyber_x * old_count) + target.x) / new_count)
		cyber_y = round(((cyber_y * old_count) + target.y) / new_count)
	QDEL_NULL(ice)
	return TRUE

/datum/cyberspace_node/proc/has_object(atom/movable/target)
	if(!target)
		return FALSE
	prune_dead_object_refs()
	for(var/datum/weakref/object_ref as anything in linked_object_refs)
		if(!object_ref)
			continue
		if(object_ref.resolve() == target)
			return TRUE
	return FALSE

/datum/cyberspace_node/proc/get_object_count()
	prune_dead_object_refs()
	return length(linked_object_refs)

/datum/cyberspace_node/proc/can_merge_with(datum/cyberspace_node/other_node)
	if(!other_node)
		return FALSE
	if(trace_only || other_node.trace_only)
		return FALSE
	if(get_object_count() + other_node.get_object_count() > CYBERSPACE_NODE_MAX_OBJECTS)
		return FALSE
	var/x_delta = cyber_x - other_node.cyber_x
	var/y_delta = cyber_y - other_node.cyber_y
	return sqrt((x_delta * x_delta) + (y_delta * y_delta)) <= CYBERSPACE_NODE_MERGE_RANGE

/datum/cyberspace_node/proc/merge_from(datum/cyberspace_node/other_node)
	if(!other_node || !can_merge_with(other_node))
		return FALSE
	var/original_count = max(1, get_object_count())
	var/other_count = max(1, other_node.get_object_count())
	if(!source_z)
		source_z = other_node.source_z
	cyber_x = round(((cyber_x * original_count) + (other_node.cyber_x * other_count)) / (original_count + other_count))
	cyber_y = round(((cyber_y * original_count) + (other_node.cyber_y * other_count)) / (original_count + other_count))
	var/list/refs_to_merge = other_node.linked_object_refs?.Copy() || list()
	for(var/datum/weakref/object_ref as anything in refs_to_merge)
		if(!object_ref)
			continue
		var/atom/movable/object = object_ref.resolve()
		if(object)
			add_object(object, FALSE)
	return TRUE

/datum/cyberspace_node/proc/get_ice() as /datum/cyber_ice
	if(!ice)
		ice = create_cyber_node_ice(max(1, get_object_count()), get_manufacturer_diversity_bonus())
	return ice

/datum/cyberspace_node/proc/get_object_ref_key(atom/movable/target)
	return target ? REF(target) : null

/datum/cyberspace_node/proc/get_object_ice(atom/movable/target) as /datum/cyber_ice
	// A node listing is not a second firewall on the same player.
	if(iscarbon(target))
		var/mob/living/carbon/patient = target
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = patient.get_neural_interface()
		return interface?.get_ice()
	var/ref_key = get_object_ref_key(target)
	if(!ref_key)
		return null
	var/datum/cyber_ice/object_ice = object_ice_by_ref[ref_key]
	if(!object_ice)
		object_ice = create_cyber_object_ice(target)
		object_ice_by_ref[ref_key] = object_ice
	var/obj/machinery/rnd/server/research_server = target
	if(istype(research_server) && cyberpunk_reorganized_corporations())
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation_by_techweb(research_server.stored_research)
		if(corporation?.id == CYBERPUNK_CORP_BLACKROCK)
			var/reserve = corporation.has_edict("blackrock_research_protection") ? 15 : 10
			if(object_ice.max_reserve_override != reserve)
				var/remaining = object_ice.current_reserve
				var/was_full = remaining >= object_ice.get_max_reserve()
				object_ice.max_reserve_override = reserve
				object_ice.current_reserve = was_full ? reserve : min(remaining, reserve)
	return object_ice

/datum/cyberspace_node/proc/get_object_protection_integrity_percent(atom/movable/target)
	var/datum/cyber_ice/object_ice = get_object_ice(target)
	if(!object_ice)
		return 0
	var/max_reserve = max(1, object_ice.get_max_reserve())
	return clamp(round((object_ice.current_reserve / max_reserve) * 100), 0, 100)

/datum/cyberspace_node/proc/object_key_matches_user(mob/living/user, atom/movable/target, required_right = "view")
	if(!user?.mind || !target)
		return FALSE
	return user.mind.has_cyber_cryptokey(get_cyberpunk_device_key(target), required_right)

/datum/cyberspace_node/proc/has_object_access(mob/living/user, atom/movable/target, required_right = "view")
	if(!target)
		return has_access(user, required_right = required_right)
	return has_object(target) && has_linked_access(user, target, required_right)

/// For callers already iterating this node’s live objects.
/datum/cyberspace_node/proc/has_linked_access(mob/living/user, atom/movable/target, required_right)
	PRIVATE_PROC(TRUE)
	var/datum/cyber_ice/object_ice = get_object_ice(target)
	if(iscarbon(target))
		return object_ice?.is_breached()
	var/has_mapped_access = target.cyberpunk_requires_device_key || target.has_cyberpunk_direct_crypto_requirements() || length(target.req_access) || length(target.req_one_access)
	return get_ice().is_breached() || object_key_matches_user(user, target, required_right) || (has_mapped_access && target.check_cyberpunk_crypto_access(user, required_right, allow_bypass = FALSE)) || object_ice?.is_breached()

/datum/cyberspace_node/proc/get_manufacturer_diversity_count()
	var/list/seen_manufacturers = list()
	for(var/datum/cyberspace_cryptokey/cryptokey as anything in cryptokeys)
		var/manufacturer = cyberpunk_normalize_manufacturer_id(cryptokey.manufacturer)
		if(!manufacturer || manufacturer == "none")
			continue
		seen_manufacturers[manufacturer] = TRUE
	return length(seen_manufacturers)

/datum/cyberspace_node/proc/get_manufacturer_diversity_bonus()
	return max(0, get_manufacturer_diversity_count() - 1) * CYBERSPACE_NODE_MANUFACTURER_DIVERSITY_BONUS

/datum/cyberspace_node/proc/can_open_ice_hack()
	for(var/atom/movable/object as anything in get_live_objects())
		if(is_cyberspace_ice_hack_target(object))
			return TRUE
	return FALSE

/datum/cyberspace_node/proc/start_ice_hack(mob/living/hacker, atom/visual_anchor)
	if(!hacker)
		return null
	if(!can_open_ice_hack())
		to_chat(hacker, span_warning("У узла нет отдельного контура взлома. Доступна прямая атака."))
		return null
	if(get_ice().is_breached())
		to_chat(hacker, span_notice("ЛЁД узла уже снят."))
		return TRUE
	if(!visual_anchor)
		if(!hacker.client || !check_rights_for(hacker.client, R_DEBUG))
			to_chat(hacker, span_warning("Для подключения нужна проекция узла."))
			return FALSE
	else if(!hacker.cyberspace_session?.active || !istype(visual_anchor, /obj/effect/cyberspace_node_shell) || !valid_projection(visual_anchor) || !cyberspace_node_is_adjacent(hacker, visual_anchor))
		to_chat(hacker, span_warning("Проекция узла вне досягаемости."))
		return FALSE
	var/datum/cyber_ice_hack_session/session = new(hacker, get_ice(), anchor, hacker.get_cyber_hacking_skill(), TRUE, get_object_count())
	if(visual_anchor)
		session.bind_node(src, visual_anchor)
	to_chat(hacker, span_notice("Сеанс взлома ЛЬДа начат."))
	session.ui_interact(hacker)
	return session

/datum/cyberspace_node/proc/start_object_ice_hack(mob/living/hacker, atom/movable/target, obj/item/organ/cyberimp/utility/neck/relay, atom/visual_anchor)
	if(!hacker || QDELETED(target) || !has_object(target) || !is_cyberspace_ice_hack_target(target))
		if(hacker)
			to_chat(hacker, span_warning("Устройство недоступно или не имеет отдельного контура ЛЬДа."))
		return FALSE
	if(iscarbon(target))
		return cp13_open_neural_target(hacker, target, cp13_live_projection(target))
	if(get_ice().is_breached() || get_object_ice(target)?.is_breached())
		to_chat(hacker, span_notice("Доступ к [target] уже открыт."))
		return FALSE
	if(!relay && (!valid_projection(visual_anchor) || !hacker.cyberspace_session?.active || !cyberspace_node_is_adjacent(hacker, visual_anchor) || (istype(visual_anchor, /obj/effect/cyberspace_object_trace) && get_visual_anchor_object(visual_anchor) != target)))
		to_chat(hacker, span_warning("Проекция устройства вне досягаемости."))
		return FALSE
	var/datum/cyber_ice_hack_session/session = new(hacker, get_object_ice(target), target, hacker.get_cyber_hacking_skill())
	if(relay)
		session.physical_relay = WEAKREF(relay)
	else
		session.bind_node(src, visual_anchor)
	to_chat(hacker, span_notice("Сеанс взлома ЛЬДа начат."))
	session.ui_interact(hacker)
	return TRUE

/datum/cyberspace_node/proc/has_access(mob/living/user, datum/cyberspace_cryptokey/provided_key = null, required_right = "view")
	if(get_ice().is_breached())
		return TRUE
	for(var/atom/movable/target as anything in get_live_objects())
		if(iscarbon(target))
			continue
		if(provided_key)
			var/datum/cyberspace_cryptokey/device_key = get_cyberpunk_device_key(target)
			if(device_key.matches(provided_key) && device_key.authorizes(required_right) && provided_key.authorizes(required_right))
				return TRUE
		if(has_linked_access(user, target, required_right))
			return TRUE
	return FALSE

/datum/cyberspace_node/proc/get_protection_integrity_percent()
	var/datum/cyber_ice/node_ice = get_ice()
	var/max_reserve = max(1, node_ice.get_max_reserve())
	return clamp(round((node_ice.current_reserve / max_reserve) * 100), 0, 100)

/// Build the same grants for the UI and command dispatch. Resolve each right once per device.
/datum/cyberspace_node/proc/control_permissions(mob/living/user, atom/movable/target, list/functions)
	var/list/permissions = list()
	if(!user || !has_object(target))
		return permissions
	if(iscarbon(target))
		permissions["open_ui"] = has_linked_access(user, target, "use")
		return permissions
	var/datum/antagonist/cyberpunk/major/rogue_ai/rogue = user.mind?.has_antag_datum(/datum/antagonist/cyberpunk/major/rogue_ai)
	var/unrestricted = rogue?.operates_machine(target) || get_ice().is_breached()
	var/integrity = unrestricted ? 0 : get_object_protection_integrity_percent(target)
	var/list/rights = list()
	for(var/function_id in functions)
		var/action = function_id == "interface" ? "open_ui" : function_id
		var/right = "control"
		switch(action)
			if("emag_activate")
				permissions[action] = integrity <= CYBERSPACE_NODE_EMAG_INTEGRITY_THRESHOLD
				continue
			if("emp_activate")
				permissions[action] = integrity <= CYBERSPACE_NODE_EMP_INTEGRITY_THRESHOLD
				continue
			if("shutdown")
				permissions[action] = integrity <= CYBERSPACE_NODE_SHUTDOWN_INTEGRITY_THRESHOLD
				continue
			if("bolt_toggle", "electrify_toggle")
				if(integrity <= CYBERSPACE_NODE_EMP_INTEGRITY_THRESHOLD)
					permissions[action] = TRUE
					continue
			if("open_ui", "door_toggle")
				right = "use"
			if("camera_inspect")
				right = "view"
			if("panel_toggle", "contraband_toggle", "apc_nightshift_toggle", "turret_lethal_toggle", "turret_silicon_toggle")
				right = "settings"
		if(isnull(rights[right]))
			rights[right] = unrestricted || has_linked_access(user, target, right)
		permissions[action] = rights[right]
	return permissions

/datum/cyberspace_node/proc/can_use_control_function(mob/living/user, function_id, atom/movable/target)
	if(function_id == "control")
		return has_object_access(user, target, "control")
	var/list/grants = control_permissions(user, target, cyberspace_target_functions(target))
	return !!grants[function_id]

/// A service pass allows use, not export. Only breached devices issue permanent copies.
/// A trace never expands to its neighbours, even when the entire node is open.
/datum/cyberspace_node/proc/copy_breached_keys(mob/living/user, atom/movable/only_target, check_only = FALSE)
	if(!user?.can_use_cyberpunk_crypto_memory() || (only_target && !has_object(only_target)))
		return 0
	var/node_open = get_ice().is_breached()
	var/list/copied = list()
	for(var/atom/movable/device as anything in get_live_objects())
		if(iscarbon(device) || (only_target && device != only_target))
			continue
		if(!node_open && !get_object_ice(device)?.is_breached())
			continue
		var/datum/cyberspace_cryptokey/device_key = get_cyberpunk_device_key(device)
		if(check_only)
			if(device_key?.key)
				return TRUE
			continue
		if(user.mind.remember_cyber_cryptokey(device_key))
			copied |= device_key
	return length(copied)

/datum/cyberspace_node/proc/extract_net_data(mob/living/user, atom/movable/only_target)
	if(!user || (only_target && !has_object(only_target)))
		return 0
	// A teammate may already have collected the data before this operator breached ICE.
	var/key_count = copy_breached_keys(user, only_target)
	if(key_count)
		to_chat(user, span_notice("Криптоключи загружены в память ([key_count])."))
	if(extracted)
		return 0
	var/extracted_data = 0
	var/extracted_count = 0
	for(var/atom/movable/object as anything in get_live_objects())
		var/ref_key = get_object_ref_key(object)
		if((only_target && object != only_target) || !ref_key || extracted_object_refs[ref_key] || !has_linked_access(user, object, "view"))
			continue
		extracted_count++
		extracted_object_refs[ref_key] = TRUE
		var/object_data = object_net_data_by_ref[ref_key] || 0
		extracted_data += object_data
		net_data = max(0, net_data - object_data)
	if(extracted_count > 0)
		extracted_data += round(user.mind?.get_character_perk_effectiveness(SKILL_HACKING, 6) || 0)
	if(net_data <= 0)
		extracted = TRUE
	user.mind?.add_cyber_net_data(extracted_data)
	return extracted_data

/datum/cyberspace_node/proc/get_cyber_attack_damage(mob/living/user)
	var/damage = max(1, user?.get_cyber_hacking_skill() || 0)
	var/damage_bonus = user?.mind?.get_character_perk_effectiveness(SKILL_HACKING, 2) || 0
	if(damage_bonus > 0)
		damage += round(damage * (damage_bonus / 100))
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(company?.has_edict("benn_analysis") && company.is_subscribed(user))
		damage++
	return max(1, damage)

/datum/cyberspace_node/proc/get_cyber_attack_time(mob/living/user)
	return max(1 SECONDS, CYBERSPACE_BASE_ATTACK_TIME - ((user?.get_cyber_hacking_skill() || 0) SECONDS))

/datum/cyberspace_node/proc/get_cyber_connection_time(mob/living/user, stealth = TRUE)
	var/base_time = stealth ? CYBERSPACE_STEALTH_CONNECTION_BASE_TIME : CYBERSPACE_OPEN_CONNECTION_BASE_TIME
	var/connection_time = base_time - ((user?.get_cyber_hacking_skill() || 0) SECONDS)
	var/connection_bonus = user?.mind?.get_character_perk_effectiveness(SKILL_HACKING, 3) || 0
	if(connection_bonus > 0)
		connection_time *= max(0, 1 - (connection_bonus / 100))
	return max(CYBERSPACE_CONNECTION_MIN_TIME, round(connection_time))

/datum/cyberspace_node/proc/get_stealth_alarm_chance(mob/living/user)
	var/alarm_chance = CYBERSPACE_STEALTH_ALARM_CHANCE - ((user?.get_cyber_hacking_skill() || 0) * CYBERSPACE_HACKING_ALARM_REDUCTION_PER_LEVEL)
	alarm_chance -= round(user?.mind?.get_character_perk_effectiveness(SKILL_HACKING, 1) || 0)
	if(cy_benn()?.has_edict("benn_analysis"))
		alarm_chance -= 10
	return clamp(alarm_chance, 0, 100)

/datum/cyberspace_node/proc/roll_connection_alarm(mob/living/user, atom/visual_anchor, stealth = TRUE, atom/physical_target)
	if(stealth)
		var/alarm_chance = get_stealth_alarm_chance(user)
		if(alarm_chance <= 0 || !prob(alarm_chance))
			return FALSE
	else if(should_suppress_damage_alarm(user))
		return FALSE
	var/atom/movable/device = physical_target || get_visual_anchor_object(visual_anchor)
	var/datum/cyber_ice/defense = device ? get_object_ice(device) : get_ice()
	var/atom/endpoint = device || anchor
	if(!defense || QDELETED(endpoint))
		return FALSE
	defense.trigger_alarm(user, visual_anchor || endpoint, stealth ? "обнаружено скрытое подключение" : "прямое вторжение", endpoint)
	return TRUE

/datum/cyberspace_node/proc/perform_cyber_attack(mob/living/user, atom/visual_anchor, atom/movable/target_object)
	if(!user)
		return FALSE
	if(target_object && (!has_object(target_object) || iscarbon(target_object)))
		to_chat(user, span_warning("Цель недоступна для прямой атаки."))
		return FALSE
	var/damage = get_cyber_attack_damage(user)
	var/atom/target = target_object || visual_anchor || anchor
	var/datum/cyber_ice/target_ice = target_object ? get_object_ice(target_object) : get_ice()
	if(get_ice().is_breached() || target_ice.is_breached())
		to_chat(user, span_notice("ЛЁД уже снят."))
		return FALSE
	target_ice.apply_reserve_damage(damage)
	roll_connection_alarm(user, visual_anchor, FALSE, target_object)
	if(target_ice.is_breached())
		to_chat(user, span_notice("ЛЁД [target] снят."))
	else
		to_chat(user, span_notice("ЛЁД [target] получил [damage] урона. Остаток защиты — [target_ice.current_reserve]."))
	return TRUE

/datum/cyberspace_node/proc/should_suppress_damage_alarm(mob/living/user)
	var/suppress_chance = user?.mind?.get_character_perk_effectiveness(SKILL_HACKING, 5) || 0
	return suppress_chance > 0 && prob(suppress_chance)

/datum/cyberspace_node/proc/get_visual_anchor_object(atom/visual_anchor)
	var/obj/effect/cyberspace_object_trace/trace = visual_anchor
	if(istype(trace))
		return trace.linked_object_ref?.resolve()
	return null

/// TRACE is bound to one live device, even when its node has many members.
/datum/cyberspace_node/proc/valid_projection(atom/visual_anchor)
	if(QDELETED(visual_anchor))
		return FALSE
	if(istype(visual_anchor, /obj/effect/cyberspace_object_trace))
		var/obj/effect/cyberspace_object_trace/trace = visual_anchor
		return trace.node == src && has_object(trace.linked_object_ref?.resolve())
	var/obj/effect/cyberspace_node_shell/shell = visual_anchor
	return istype(shell) && shell.node == src && get_object_count()

/datum/cyberspace_node/proc/start_cyberspace_attack(mob/living/user, atom/visual_anchor, atom/movable/target_object)
	if(!user?.cyberspace_session?.active || !valid_projection(visual_anchor))
		if(user)
			to_chat(user, span_warning("Связь с проекцией потеряна."))
		return FALSE
	if(!cyberspace_node_requires_adjacent(user, visual_anchor))
		return FALSE
	var/datum/cyberspace_session/session = user.cyberspace_session
	if(session.attack_token)
		return session.cancel_cyber_attack()
	target_object ||= get_visual_anchor_object(visual_anchor)
	var/atom/target = target_object || visual_anchor
	if(iscarbon(target_object))
		return cp13_open_neural_target(user, target_object, cp13_live_projection(target_object))
	if(target_object && (!has_object(target_object) || (istype(visual_anchor, /obj/effect/cyberspace_object_trace) && get_visual_anchor_object(visual_anchor) != target_object)))
		to_chat(user, span_warning("Устройство отключилось от узла."))
		return FALSE
	if(get_ice().is_breached() || (target_object && get_object_ice(target_object)?.is_breached()))
		to_chat(user, span_notice("Доступ к [target] уже открыт."))
		return FALSE
	if(!session.start_cyber_attack(visual_anchor))
		to_chat(user, span_warning("Аватар не может начать атаку."))
		return FALSE
	var/current_token = session.attack_token
	to_chat(user, span_notice("Начата прямая атака на [target]."))
	var/completed = do_after(user, get_cyber_attack_time(user), target = visual_anchor, timed_action_flags = IGNORE_USER_LOC_CHANGE|IGNORE_TARGET_LOC_CHANGE|IGNORE_HELD_ITEM, hidden = TRUE)
	if(QDELETED(session))
		if(!QDELETED(user))
			to_chat(user, span_warning("Атака прервана. Сеанс завершён."))
		return FALSE
	if(!session.finish_cyber_attack(current_token))
		return FALSE // Cancellation already notified the operator.
	if(!completed || QDELETED(src) || !session.active || user.cyberspace_session != session || !valid_projection(visual_anchor) || (target_object && !has_object(target_object)))
		to_chat(user, span_warning("Атака прервана. Цель потеряна."))
		return FALSE
	if(!cyberspace_node_requires_adjacent(user, visual_anchor))
		return FALSE
	return perform_cyber_attack(user, visual_anchor, target_object)

/datum/cyberspace_node/proc/start_cyberspace_connection(mob/living/user, atom/visual_anchor)
	if(!user?.cyberspace_session?.active || !valid_projection(visual_anchor))
		if(user)
			to_chat(user, span_warning("Связь с проекцией потеряна."))
		return FALSE
	if(!cyberspace_node_requires_adjacent(user, visual_anchor))
		return FALSE
	var/datum/cyberspace_session/session = user.cyberspace_session
	if(session.is_connected_to_node(src))
		to_chat(user, span_notice("Аватар уже подключён к [visual_anchor]."))
		return TRUE
	var/stealth = !user.combat_mode
	var/connection_time = get_cyber_connection_time(user, stealth)
	to_chat(user, span_notice("Начато [stealth ? "скрытое" : "открытое"] подключение к [visual_anchor]."))
	if(!do_after(user, connection_time, target = visual_anchor, timed_action_flags = IGNORE_USER_LOC_CHANGE|IGNORE_TARGET_LOC_CHANGE|IGNORE_HELD_ITEM, hidden = TRUE))
		to_chat(user, span_warning("Подключение прервано."))
		return FALSE
	if(QDELETED(session) || !session.active || user.cyberspace_session != session || QDELETED(src) || !valid_projection(visual_anchor))
		to_chat(user, span_warning("Связь с проекцией оборвалась во время подключения."))
		return FALSE
	if(!cyberspace_node_requires_adjacent(user, visual_anchor))
		return FALSE
	if(!session.connect_to_node(src, visual_anchor))
		to_chat(user, span_warning("Узел не подтвердил подключение."))
		return FALSE
	roll_connection_alarm(user, visual_anchor, stealth)
	return TRUE

/datum/cyberspace_node/proc/extract_connected_net_data(mob/living/user, atom/visual_anchor)
	if(!user?.cyberspace_session?.active || (visual_anchor && !valid_projection(visual_anchor)))
		if(user)
			to_chat(user, span_warning("Нет активного соединения с проекцией."))
		return 0
	if(visual_anchor && !cyberspace_node_requires_adjacent(user, visual_anchor))
		return 0
	if(!user.cyberspace_session.is_connected_to_node(src))
		to_chat(user, span_warning("Сначала подключитесь к [visual_anchor || anchor]."))
		return 0
	var/atom/movable/only_target = get_visual_anchor_object(visual_anchor)
	var/extracted_data = extract_net_data(user, only_target)
	if(extracted_data > 0)
		to_chat(user, span_notice("Получено данных — [extracted_data]. Всего — [user.mind?.cyber_net_data || 0]."))
	else if(!has_object_access(user, only_target))
		to_chat(user, span_warning("Данные защищены. Снимите ЛЁД или используйте ключ с правом просмотра."))
	else
		to_chat(user, span_warning("Доступных сетевых данных больше нет."))
	return extracted_data

/datum/cyberspace_node/proc/run_control_mode(mob/living/user, atom/movable/target, mode = "control", atom/visual_anchor)
	if(!user)
		return FALSE
	if(!has_object(target) || (istype(visual_anchor, /obj/effect/cyberspace_object_trace) && get_visual_anchor_object(visual_anchor) != target))
		to_chat(user, span_warning("Устройство недоступно через эту проекцию."))
		return FALSE
	if(visual_anchor && !cyberspace_node_requires_adjacent(user, visual_anchor))
		return FALSE
	var/function_id = mode == "open_ui" ? "interface" : mode
	if(mode != "control" && !(function_id in cyberspace_target_functions(target)))
		to_chat(user, span_warning("[target] не поддерживает эту команду. Обновите список устройств."))
		return FALSE
	if(!can_use_control_function(user, mode, target))
		to_chat(user, span_warning("[target] отклоняет запрос. Проверьте права ключа и остаток ЛЬДа."))
		return FALSE
	if(iscarbon(target))
		return cp13_open_neural_target(user, target, cp13_live_projection(target))
	switch(mode)
		if("control")
			to_chat(user, span_notice("[target] передаёт состояние — [cyberspace_node_object_status(target)]."))
		if("open_ui")
			var/obj/item/modular_computer/host = cp13_network_computer(target)
			if(host)
				return host.cp13_open_remote(user, src, visual_anchor)
			return cyberspace_target_open_ui(user, target)
		if("emag_activate")
			return cyberspace_target_emag(user, target)
		if("emp_activate")
			return cyberspace_target_emp(user, target)
		if("shutdown")
			return cyberspace_target_shutdown(user, target)
		if("door_toggle")
			return cyberspace_target_toggle_door(user, target)
		if("bolt_toggle")
			return cyberspace_target_toggle_bolts(user, target)
		if("electrify_toggle")
			return cyberspace_target_toggle_electrified(user, target)
		if("camera_inspect")
			return cyberspace_target_inspect_camera(user, target)
		if("camera_rotate")
			return cyberspace_target_rotate_camera(user, target)
		if("panel_toggle")
			return cyberspace_target_toggle_panel(user, target)
		if("power_toggle")
			return cyberspace_target_toggle_power(user, target)
		if("contraband_toggle")
			return cyberspace_target_toggle_contraband(user, target)
		if("apc_breaker_toggle")
			return cyberspace_target_toggle_apc_breaker(user, target)
		if("apc_nightshift_toggle")
			return cyberspace_target_toggle_apc_nightshift(user, target)
		if("turret_power_toggle")
			return cyberspace_target_toggle_turret_power(user, target)
		if("turret_lethal_toggle")
			return cyberspace_target_toggle_turret_lethal(user, target)
		if("turret_silicon_toggle")
			return cyberspace_target_toggle_turret_silicons(user, target)
		if("light_toggle")
			return cyberspace_target_toggle_light(user, target)
		if("device_toggle")
			return cyberspace_target_toggle_device(user, target)
		else
			to_chat(user, span_warning("Устройство не распознало команду."))
			return FALSE
	return TRUE

// hascall() also matches /datum/ui_interact and /atom/emag_act stubs.
// Advertise only device families with an actual handler.
/proc/cyberspace_target_can_open_ui(atom/movable/target)
	var/obj/item/modular_computer/host = cp13_network_computer(target)
	if(host)
		if(istype(target, /obj/machinery/modular_computer))
			var/obj/machinery/modular_computer/console = target
			return console.is_operational
		return host.cp13_mobile_online()
	if(!istype(target, /obj/machinery/computer))
		return iscarbon(target) || istype(target, /obj/machinery/door/airlock) \
			|| istype(target, /obj/machinery/vending) || istype(target, /obj/machinery/power/apc) \
			|| istype(target, /obj/machinery/airalarm) || istype(target, /obj/machinery/requests_console) \
			|| istype(target, /obj/machinery/rnd/server)

	// The base computer's ui_interact only changes power usage. Only list
	// branches that actually open a UI, without invoking it while browsing.
	var/static/list/computers_with_ui = typecacheof(list(
		/obj/machinery/computer/accounting,
		/obj/machinery/computer/aifixer,
		/obj/machinery/computer/apartment_terminal,
		/obj/machinery/computer/apc_control,
		/obj/machinery/computer/arcade/battle,
		/obj/machinery/computer/arcade/orion_trail,
		/obj/machinery/computer/atmos_alert,
		/obj/machinery/computer/atmos_control,
		/obj/machinery/computer/auxiliary_base,
		/obj/machinery/computer/bank_machine,
		/obj/machinery/computer/biogenics,
		/obj/machinery/computer/bsa_control,
		/obj/machinery/computer/business_terminal,
		/obj/machinery/computer/cargo,
		/obj/machinery/computer/communications,
		/obj/machinery/computer/corporate_terminal,
		/obj/machinery/computer/crew,
		/obj/machinery/computer/cryopod,
		/obj/machinery/computer/diagnostic_analysis,
		/obj/machinery/computer/dna_console,
		/obj/machinery/computer/emergency_shuttle,
		/obj/machinery/computer/exodrone_control_console,
		/obj/machinery/computer/exoscanner_control,
		/obj/machinery/computer/experimental_cloner,
		/obj/machinery/computer/gateway_control,
		/obj/machinery/computer/holodeck,
		/obj/machinery/computer/launchpad,
		/obj/machinery/computer/libraryconsole,
		/obj/machinery/computer/mech_bay_power_console,
		/obj/machinery/computer/mecha,
		/obj/machinery/computer/mechpad,
		/obj/machinery/computer/message_monitor,
		/obj/machinery/computer/modular_shield,
		/obj/machinery/computer/monitor,
		/obj/machinery/computer/operating,
		/obj/machinery/computer/order_console,
		/obj/machinery/computer/pandemic,
		/obj/machinery/computer/piratepad_control,
		/obj/machinery/computer/pod,
		/obj/machinery/computer/prisoner/gulag_teleporter_computer,
		/obj/machinery/computer/prisoner/management,
		/obj/machinery/computer/quantum_console,
		/obj/machinery/computer/rdconsole,
		/obj/machinery/computer/rdservercontrol,
		/obj/machinery/computer/records/medical,
		/obj/machinery/computer/records/security,
		/obj/machinery/computer/robotics,
		/obj/machinery/computer/sat_control,
		/obj/machinery/computer/security,
		/obj/machinery/computer/shuttle,
		/obj/machinery/computer/slot_machine,
		/obj/machinery/computer/station_alert,
		/obj/machinery/computer/telecomms/monitor,
		/obj/machinery/computer/telecomms/server,
		/obj/machinery/computer/teleporter,
		/obj/machinery/computer/terminal,
		/obj/machinery/computer/tram_controls,
		/obj/machinery/computer/turbine_computer,
		/obj/machinery/computer/vaultcontroller,
		/obj/machinery/computer/warrant,
	))
	return !!computers_with_ui[target.type]

/proc/cyberspace_target_can_emag(atom/movable/target)
	return istype(target, /obj/machinery/door/airlock) || istype(target, /obj/machinery/vending) \
		|| istype(target, /obj/machinery/airalarm) || istype(target, /obj/machinery/firealarm) \
		|| istype(target, /obj/machinery/power/apc) || istype(target, /obj/machinery/modular_computer) \
		|| istype(target, /obj/machinery/computer/cargo) || istype(target, /obj/machinery/computer/communications) \
		|| istype(target, /obj/machinery/computer/holodeck) || istype(target, /obj/machinery/computer/shuttle) \
		|| istype(target, /obj/machinery/computer/rdconsole) || istype(target, /obj/machinery/computer/rdservercontrol) \
		|| istype(target, /obj/machinery/computer/arcade/orion_trail) || istype(target, /obj/machinery/computer/arcade/battle) \
		|| istype(target, /obj/machinery/computer/apc_control) || istype(target, /obj/machinery/computer/upload) \
		|| istype(target, /obj/machinery/computer/emergency_shuttle) || istype(target, /obj/machinery/computer/libraryconsole/bookmanagement)

/proc/cyberspace_target_can_emp(atom/movable/target)
	var/obj/machinery/machine = target
	return (istype(machine) && (machine.use_power || istype(machine, /obj/machinery/power/apc) || istype(machine, /obj/machinery/light))) \
		|| istype(target, /mob/living/basic/bot) || istype(target, /obj/item/organ/cyberimp)

/proc/cyberspace_target_can_shutdown(atom/movable/target)
	return istype(target, /obj/machinery)

/proc/cyberspace_target_can_toggle_door(atom/movable/target)
	return istype(target, /obj/machinery/door)

/proc/cyberspace_target_can_toggle_bolts(atom/movable/target)
	return istype(target, /obj/machinery/door/airlock)

/proc/cyberspace_target_can_toggle_electrified(atom/movable/target)
	return istype(target, /obj/machinery/door/airlock) || istype(target, /obj/machinery/vending)

/proc/cyberspace_target_can_inspect_camera(atom/movable/target)
	return istype(target, /obj/machinery/camera)

/proc/cyberspace_target_can_rotate_camera(atom/movable/target)
	return istype(target, /obj/machinery/camera)

/proc/cyberspace_target_can_toggle_panel(atom/movable/target)
	return istype(target, /obj/machinery)

/proc/cyberspace_target_can_toggle_power(atom/movable/target)
	return istype(target, /obj/machinery)

/proc/cyberspace_target_can_toggle_contraband(atom/movable/target)
	var/obj/machinery/vending/vendor = target
	return istype(vendor) && length(vendor.hidden_records) > 0

/proc/cyberspace_target_can_toggle_apc_breaker(atom/movable/target)
	return istype(target, /obj/machinery/power/apc)

/proc/cyberspace_target_can_toggle_apc_nightshift(atom/movable/target)
	return istype(target, /obj/machinery/power/apc)

/proc/cyberspace_target_can_toggle_turret_power(atom/movable/target)
	return istype(target, /obj/machinery/turretid)

/proc/cyberspace_target_can_toggle_turret_lethal(atom/movable/target)
	return istype(target, /obj/machinery/turretid)

/proc/cyberspace_target_can_toggle_turret_silicons(atom/movable/target)
	return istype(target, /obj/machinery/turretid)

/proc/cyberspace_target_can_toggle_light(atom/movable/target)
	return istype(target, /obj/machinery/light)

/proc/cyberspace_target_can_toggle_device(atom/movable/target)
	return istype(target, /obj/machinery/rnd/server)

/proc/cyberspace_target_open_ui(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_open_ui(target) || !user.client || target.ui_status(user, target.ui_state(user)) < UI_INTERACTIVE)
		to_chat(user, span_warning("Консоль [target] недоступна удалённо. Используйте команды узла."))
		return FALSE
	target.ui_interact(user)
	if(QDELETED(target) || !SStgui.get_open_ui(user, target))
		to_chat(user, span_warning("Устройство не открыло интерфейс."))
		return FALSE
	to_chat(user, span_notice("Интерфейс [target] открыт."))
	return TRUE

/proc/cyberspace_target_emag(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_emag(target) || !target.emag_act(user))
		to_chat(user, span_warning("[target] отклоняет сигнал ЭМАГ."))
		return FALSE
	to_chat(user, span_notice("[target] принял сигнал ЭМАГ."))
	return TRUE

/proc/cyberspace_target_emp(mob/living/user, atom/movable/target)
	var/obj/machinery/machine = target
	if(!cyberspace_target_can_emp(target) || (istype(machine) && !machine.is_operational))
		to_chat(user, span_warning("Устройство не отвечает на импульс."))
		return FALSE
	if(target.emp_act(EMP_HEAVY) & EMP_PROTECT_SELF)
		to_chat(user, span_warning("[target] блокирует электромагнитный импульс."))
		return FALSE
	to_chat(user, span_notice("Электромагнитный импульс передан на [target]."))
	return TRUE

/proc/cyberspace_target_shutdown(mob/living/user, atom/movable/target)
	var/obj/machinery/machine = target
	if(!istype(machine) || (machine.machine_stat & NOPOWER))
		to_chat(user, span_warning("Питание уже отключено."))
		return FALSE
	machine.set_machine_stat(machine.machine_stat | NOPOWER)
	to_chat(user, span_notice("Питание [target] отключено."))
	return TRUE

/proc/cyberspace_target_toggle_door(mob/living/user, atom/movable/target)
	var/obj/machinery/door/door = target
	if(!istype(door) || door.operating)
		to_chat(user, span_warning("Привод двери занят или недоступен."))
		return FALSE
	var/was_closed = door.density
	if(was_closed)
		door.open()
	else
		door.close()
	if(QDELETED(door) || door.density == was_closed)
		to_chat(user, span_warning("Привод заблокирован. Дверь осталась на месте."))
		return FALSE
	to_chat(user, span_notice("[target] — [door.density ? "закрыто" : "открыто"]."))
	return TRUE

/proc/cyberspace_target_toggle_bolts(mob/living/user, atom/movable/target)
	var/obj/machinery/door/airlock/door = target
	if(!istype(door) || !door.wires || door.wires.is_cut(WIRE_BOLTS) || (door.locked && !door.hasPower()))
		to_chat(user, span_warning("Привод засовов не отвечает."))
		return FALSE
	var/was_locked = door.locked
	if(was_locked)
		door.unbolt()
	else
		door.bolt()
	if(door.locked == was_locked)
		to_chat(user, span_warning("Положение засовов не изменилось."))
		return FALSE
	log_combat(user, door, door.locked ? "bolted" : "unbolted")
	to_chat(user, span_notice("Засовы [target] [door.locked ? "опущены" : "подняты"]."))
	return TRUE

/proc/cyberspace_target_toggle_electrified(mob/living/user, atom/movable/target)
	var/obj/machinery/machine = target
	if(!cyberspace_target_can_toggle_electrified(target) || !machine.is_operational)
		to_chat(user, span_warning("Контур напряжения не отвечает."))
		return FALSE
	var/obj/machinery/door/airlock/door = target
	var/was_active
	if(istype(door))
		was_active = door.isElectrified()
		door.set_electrified(was_active ? MACHINE_NOT_ELECTRIFIED : MACHINE_ELECTRIFIED_PERMANENT, user)
	else
		var/obj/machinery/vending/vendor = target
		was_active = vendor.seconds_electrified != MACHINE_NOT_ELECTRIFIED
		vendor.seconds_electrified = was_active ? MACHINE_NOT_ELECTRIFIED : MACHINE_DEFAULT_ELECTRIFY_TIME
	to_chat(user, span_notice("Напряжение на корпусе [target] [was_active ? "снято" : "подано"]."))
	return TRUE

/proc/cyberspace_target_inspect_camera(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_inspect_camera(target))
		to_chat(user, span_warning("[target] does not expose a camera diagnostics channel."))
		return FALSE
	var/obj/machinery/camera/target_camera = target
	var/list/report = list(
		"tag: [target_camera.c_tag || "untagged"]",
		"network: [length(target_camera.network) ? english_list(target_camera.network) : "none"]",
		"range: [target_camera.view_range]",
		"direction: [dir2text(target_camera.dir)]",
		"state: [target_camera.can_use() ? "online" : "offline"]",
		"alarm: [target_camera.alarm_on ? "active" : "clear"]",
		"xray: [target_camera.isXRay(TRUE) ? "yes" : "no"]",
		"motion: [target_camera.isMotion() ? "yes" : "no"]",
		"emp-shield: [target_camera.isEmpProof(TRUE) ? "yes" : "no"]",
	)
	to_chat(user, span_notice("Camera diagnostics for [target_camera]: [jointext(report, "; ")]."))
	return TRUE

/proc/cyberspace_target_rotate_camera(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_rotate_camera(target))
		to_chat(user, span_warning("[target] does not expose a camera pan channel."))
		return FALSE
	var/old_direction = target.dir
	target.setDir(turn(target.dir, 90))
	if(target.dir == old_direction)
		to_chat(user, span_warning("Камера не повернулась."))
		return FALSE
	to_chat(user, span_notice("Камера [target] повёрнута на 90°. Направление — [dir2text(target.dir)]."))
	return TRUE

/proc/cyberspace_target_toggle_panel(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_panel(target))
		to_chat(user, span_warning("У этого устройства нет сервисной панели."))
		return FALSE
	var/obj/machinery/target_machine = target
	var/was_open = target_machine.panel_open
	target_machine.toggle_panel_open()
	if(target_machine.panel_open == was_open)
		to_chat(user, span_warning("Механизм панели заблокирован."))
		return FALSE
	to_chat(user, span_notice("Панель [target] [target_machine.panel_open ? "открыта" : "закрыта"]."))
	return TRUE

/proc/cyberspace_target_toggle_power(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_power(target))
		to_chat(user, span_warning("[target] does not expose a local power channel."))
		return FALSE
	var/obj/machinery/target_machine = target
	if(!(target_machine.machine_stat & NOPOWER))
		return cyberspace_target_shutdown(user, target)
	if(!target_machine.powered())
		to_chat(user, span_warning("На линии [target] нет питания."))
		return FALSE
	target_machine.set_machine_stat(target_machine.machine_stat & ~NOPOWER)
	to_chat(user, span_notice("Питание [target] восстановлено."))
	return TRUE

/proc/cyberspace_target_toggle_contraband(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_contraband(target))
		to_chat(user, span_warning("[target] does not expose a contraband inventory channel."))
		return FALSE
	var/obj/machinery/vending/vendor = target
	vendor.extended_inventory = !vendor.extended_inventory
	SStgui.update_uis(vendor)
	to_chat(user, span_notice("Скрытые товары [target] [vendor.extended_inventory ? "доступны" : "скрыты"]."))
	return TRUE

/proc/cyberspace_target_toggle_apc_breaker(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_apc_breaker(target))
		to_chat(user, span_warning("[target] does not expose an APC breaker channel."))
		return FALSE
	var/obj/machinery/power/apc/apc = target
	var/was_operating = apc.operating
	apc.toggle_breaker(user)
	if(apc.operating == was_operating)
		to_chat(user, span_warning("Рубильник [target] не отвечает. Проверьте состояние контроллера."))
		return FALSE
	to_chat(user, span_notice("Рубильник [target] [apc.operating ? "включён" : "выключен"]."))
	return TRUE

/proc/cyberspace_target_toggle_apc_nightshift(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_apc_nightshift(target))
		to_chat(user, span_warning("[target] does not expose an APC lighting profile channel."))
		return FALSE
	var/obj/machinery/power/apc/apc = target
	var/was_night = apc.nightshift_lights
	apc.toggle_nightshift_lights(user)
	if(apc.nightshift_lights == was_night)
		var/reason = apc.low_power_nightshift_lights ? "Недостаточно питания для смены освещения." : "Освещение можно менять раз в 10 секунд."
		to_chat(user, span_warning(reason))
		return FALSE
	to_chat(user, span_notice("Ночной режим [target] [apc.nightshift_lights ? "включён" : "выключен"]."))
	return TRUE

/proc/cyberspace_target_toggle_turret_power(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_turret_power(target))
		to_chat(user, span_warning("[target] does not expose a turret power channel."))
		return FALSE
	var/obj/machinery/turretid/turret_control = target
	turret_control.toggle_on(user)
	to_chat(user, span_notice("Cyberspace command accepted: toggling linked turret power."))
	return TRUE

/proc/cyberspace_target_toggle_turret_lethal(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_turret_lethal(target))
		to_chat(user, span_warning("[target] does not expose a turret lethality channel."))
		return FALSE
	var/obj/machinery/turretid/turret_control = target
	turret_control.toggle_lethal(user)
	to_chat(user, span_notice("Cyberspace command accepted: toggling linked turret lethality."))
	return TRUE

/proc/cyberspace_target_toggle_turret_silicons(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_turret_silicons(target))
		to_chat(user, span_warning("[target] does not expose a turret silicon targeting channel."))
		return FALSE
	var/obj/machinery/turretid/turret_control = target
	turret_control.shoot_silicons(user)
	to_chat(user, span_notice("Cyberspace command accepted: toggling linked turret silicon targeting."))
	return TRUE

/proc/cyberspace_target_toggle_light(mob/living/user, atom/movable/target)
	if(!cyberspace_target_can_toggle_light(target))
		to_chat(user, span_warning("[target] does not expose a lighting channel."))
		return FALSE
	var/obj/machinery/light/light = target
	var/was_on = light.on
	light.set_on(!was_on)
	if(light.on == was_on)
		to_chat(user, span_warning("Светильник [target] не переключился. Проверьте лампу и питание."))
		return FALSE
	to_chat(user, span_notice("Светильник [target] [light.on ? "включён" : "выключен"]."))
	return TRUE

/proc/cyberspace_target_toggle_device(mob/living/user, atom/movable/target)
	var/obj/machinery/rnd/server/server = target
	if(!istype(server))
		to_chat(user, span_warning("Сервер исследований недоступен."))
		return FALSE
	server.toggle_disable(user)
	to_chat(user, span_notice("Вычисления на [target] [server.research_disabled ? "приостановлены" : "разрешены"]."))
	return TRUE

/datum/cyberspace_node/proc/get_live_objects()
	var/list/live_objects = list()
	prune_dead_object_refs()
	for(var/datum/weakref/object_ref as anything in linked_object_refs)
		if(!object_ref)
			continue
		var/atom/movable/object = object_ref.resolve()
		if(object)
			live_objects += object
	return live_objects

/// Reboot the shared entry point and the server, leaving other endpoints' ICE alone.
/proc/cp13_restart_server_ice(atom/movable/server)
	if(cp13_is_portable_computer(server))
		var/obj/item/modular_computer/device = server
		if(QDELETED(device.cp13_mobile_node))
			return FALSE
		device.cp13_mobile_node.restart_server_ice(server)
		return TRUE
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	var/found = FALSE
	for(var/datum/cyberspace_node/node as anything in layer?.nodes)
		if(!node.has_object(server))
			continue
		node.restart_server_ice(server)
		found = TRUE
	return found

/datum/cyberspace_node/proc/restart_server_ice(atom/movable/server)
	cryptokeys.Cut()
	for(var/atom/movable/object as anything in get_live_objects())
		cryptokeys |= get_cyberpunk_device_key(object)
	get_ice().restart()
	get_object_ice(server).restart()
