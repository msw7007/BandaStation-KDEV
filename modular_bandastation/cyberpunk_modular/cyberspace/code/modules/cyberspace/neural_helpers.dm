// Cyberpunk 13 cyberspace: neural interface helpers and IC debug verbs.

/mob/living/var/tmp/datum/cyberdemon_debug_compiler/cyberdemon_debug_compiler

/proc/create_debug_cyberdemon_disk(mob/living/user, disk_label = "Primary: wall / blink / cloak / vanish")
	if(!istype(user))
		return null
	var/list/disk_types = list(
		"Primary: wall / blink / cloak / vanish" = /obj/item/cyberdemon_disk/primary,
		"Soul: soulcatcher / soulconduit / wall / blink" = /obj/item/cyberdemon_disk/prebuilt/soul,
		"Debug: all prebuilt demons" = /obj/item/cyberdemon_disk/prebuilt/debug_all,
	)
	var/selected_label = disk_label
	if(!(selected_label in disk_types))
		selected_label = "Primary: wall / blink / cloak / vanish"
	var/disk_type = disk_types[selected_label]
	var/obj/item/cyberdemon_disk/disk = new disk_type(get_turf(user))
	if(user.put_in_hands(disk, forced = TRUE))
		to_chat(user, span_notice("You create [disk] ([selected_label])."))
	else
		to_chat(user, span_notice("[disk] ([selected_label]) appears at your feet."))
	return disk

/proc/create_debug_cyberdeck(mob/living/user)
	if(!istype(user))
		return null
	var/obj/item/clothing/gloves/cyberdeck/deck = new(get_turf(user))
	if(user.put_in_hands(deck, forced = TRUE))
		to_chat(user, span_notice("You create [deck]."))
	else
		to_chat(user, span_notice("[deck] appears at your feet."))
	return deck

/mob/living/proc/has_living_brain()
	var/obj/item/organ/brain = get_organ_slot(ORGAN_SLOT_BRAIN)
	return !isnull(brain) && !(brain.organ_flags & ORGAN_FAILING) && brain.damage < brain.maxHealth

/mob/living/proc/get_neural_interface() as /obj/item/organ/cyberimp/brain/neural_interface
	var/obj/item/organ/cyberimp/brain/neural_interface/neural_interface = get_organ_slot(ORGAN_SLOT_NEURAL_IMPLANT)
	return istype(neural_interface) ? neural_interface : null

/mob/living/proc/has_neural_implant()
	if(!has_living_brain())
		return FALSE
	var/obj/item/organ/cyberimp/brain/neural_interface/neural_interface = get_neural_interface()
	return !isnull(neural_interface) && neural_interface.is_implant_functional()

/mob/living/proc/can_be_net_target()
	return has_neural_implant()

/mob/living/proc/get_neural_ice_chromity_penalty()
	var/obj/item/organ/cyberimp/brain/neural_interface/neural_interface = get_neural_interface()
	if(!neural_interface)
		return 0
	return neural_interface.get_ice_chromity_penalty()

/mob/living/proc/get_neural_manufacturer()
	var/obj/item/organ/cyberimp/brain/neural_interface/neural_interface = get_neural_interface()
	if(!neural_interface)
		return null
	return neural_interface.corp_manufacturer

/mob/living/proc/get_corporate_synergy_multiplier(equipment_manufacturer)
	if(!has_neural_implant())
		return 1
	return cyberpunk_corporate_synergy_multiplier(get_neural_manufacturer(), equipment_manufacturer)

/mob/living/verb/enter_cyberspace()
	set name = "Enter Cyberspace"
	set category = "IC"
	set desc = "Enter or leave the local digital layer through your neural interface."

	if(stat > CONSCIOUS)
		return
	if(!has_neural_implant())
		to_chat(src, span_warning("Your body has no functional neural interface."))
		return
	start_cyberspace_session()

/mob/living/verb/exit_cyberspace()
	set name = "Exit Cyberspace"
	set category = "IC"
	set desc = "Collapse your current cyberspace projection."

	if(!stop_cyberspace_session())
		to_chat(src, span_warning("You are not projected into cyberspace."))

/mob/living/proc/can_run_cyber_tests()
	if(!client || stat != CONSCIOUS)
		return FALSE
	if(SSmapping?.current_map?.map_name == "Cyberpunk Test" || check_rights_for(client, R_DEBUG))
		return TRUE
	balloon_alert(src, "только на тестовом полигоне")
	return FALSE

/mob/living/verb/test_random_ice_hack()
	set name = "Test Random ICE Hack"
	set category = "IC"
	set desc = "Взлом случайного ЛЬДа на тренажёре без риска для своего нейроинтерфейса."

	if(!can_run_cyber_tests())
		return
	var/datum/cyber_ice/defense = new
	defense.configure_model(pick(CYBER_ICE_MODEL_BASIC, CYBER_ICE_MODEL_MK2, CYBER_ICE_MODEL_CORPORATE, CYBER_ICE_MODEL_IMPROVED))
	defense.restart()
	var/datum/cyber_ice_hack_session/practice/attempt = new(src, defense, src, get_cyber_hacking_skill())
	attempt.ui_interact(src)

#ifdef TESTING
/mob/living/verb/test_local_cybernode_hack()
	set name = "Test Local Cybernode Hack"
	set category = "Debug"
	set desc = "Build a local cyberspace node from this area and attack its ICE."

	if(!client || !check_rights_for(client, R_DEBUG))
		return
	if(stat > CONSCIOUS)
		return
	if(!has_neural_implant())
		to_chat(src, span_warning("Your body has no functional neural interface."))
		return
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	var/list/nodes = layer?.nodes || build_cyberspace_nodes_for_area(src)
	if(!length(nodes))
		to_chat(src, span_warning("No cyberspace nodes resolve in this area."))
		return
	var/datum/cyberspace_node/node = layer?.get_nearest_node(src) || nodes[1]
	to_chat(src, span_notice("Resolved local node at [node.cyber_x], [node.cyber_y], source Z [node.source_z], area [node.physical_area?.name || "unknown"], with [node.get_object_count()] object(s) and [node.net_data] net-data."))
	node.start_ice_hack(src)

#endif

/mob/living/verb/test_demon_workstation()
	set name = "Test Demon Station"
	set category = "IC"
	set desc = "Установить перед собой консоль с компилятором демонов и выдать пустую щепку."

	if(!can_run_cyber_tests())
		return
	var/turf/site = get_step(src, dir)
	if(!isturf(loc) || !isopenturf(site) || isspaceturf(site) || site.is_blocked_turf())
		balloon_alert(src, "освободите место перед собой")
		return
	new /obj/machinery/cyberdemon_terminal(site)
	put_in_hands(new /obj/item/cyberdemon_disk(site))

/mob/living/verb/test_demon_compiler()
	set name = "Test Demon Compiler"
	set category = "IC"
	set desc = "Проверить сборку демона, записать его на щепку или считать с неё."

	if(!can_run_cyber_tests())
		return
	if(QDELETED(cyberdemon_debug_compiler))
		cyberdemon_debug_compiler = new(src)
	cyberdemon_debug_compiler.ui_interact(src)

#ifdef TESTING
/mob/living/verb/create_test_demon_disk()
	set name = "Create Test Demon Disk"
	set category = "Debug"
	set desc = "Create a temporary disk with prebuilt demons for development testing."

	if(!client || !check_rights_for(client, R_DEBUG))
		return
	if(stat > CONSCIOUS)
		return
	create_debug_cyberdemon_disk(src)

/mob/living/verb/create_test_cyberdeck()
	set name = "Create Test Cyberdeck"
	set category = "Debug"
	set desc = "Create a temporary cyberdeck for development testing."

	if(!client || !check_rights_for(client, R_DEBUG))
		return
	if(stat > CONSCIOUS)
		return
	create_debug_cyberdeck(src)

/mob/living/verb/create_test_engram_chip()
	set name = "Create Test Engram Chip"
	set category = "Debug"
	set desc = "Create a temporary engram chip bound to your body for development testing."

	if(!client || !check_rights_for(client, R_DEBUG))
		return
	if(stat > CONSCIOUS)
		return
	var/obj/item/cyberspace_engram_chip/chip = new(get_turf(src))
	chip.bind_body(src, src)
	if(src.put_in_hands(chip))
		to_chat(src, span_notice("You create [chip]."))
	else
		to_chat(src, span_notice("[chip] appears at your feet."))

/mob/living/verb/create_test_engrammator()
	set name = "Create Test Engrammator"
	set category = "Debug"
	set desc = "Create a temporary engrammator for development testing."

	if(!client || !check_rights_for(client, R_DEBUG))
		return
	if(stat > CONSCIOUS)
		return
	var/obj/machinery/engrammator/engrammator = new(get_turf(src))
	engrammator.bind_body(src, src)
	to_chat(src, span_notice("You create [engrammator]."))
#endif

/proc/cyberpunk_uses_city_comms()
	var/map_name = SSmapping?.current_map?.map_name
	return map_name == "Bright City" || map_name == "Cyberpunk Test"

/datum/mind
	var/citylink_key
	var/list/citylink_contacts
	var/datum/weakref/citylink_active_search
	var/datum/weakref/citylink_peer
	var/citylink_pending_until
	var/citylink_incoming = FALSE

/datum/mind/proc/get_citylink_key()
	if(!citylink_key)
		citylink_key = uppertext(copytext(md5("citylink|[REF(src)]|[world.realtime]"), 1, 17))
	return citylink_key

/mob/living/carbon/proc/get_citylink_interface() as /obj/item/organ/cyberimp/brain/neural_interface
	if(!cyberpunk_uses_city_comms() || !mind || stat != CONSCIOUS || !client || cyberdemon_implants_blocked())
		return null
	var/obj/item/organ/cyberimp/brain/neural_interface/neural = get_neural_interface()
	return neural?.is_implant_functional() ? neural : null

/datum/mind/proc/end_citylink_ringing(notify_peer = TRUE)
	var/datum/mind/peer = citylink_peer?.resolve()
	citylink_peer = null
	citylink_pending_until = null
	citylink_incoming = FALSE
	if(peer?.citylink_peer?.resolve() == src)
		peer.end_citylink_ringing(FALSE)
		if(notify_peer && peer.current)
			to_chat(peer.current, span_notice("Ситилинк: вызов завершён."))

/datum/mind/proc/get_citylink_ringing_peer()
	var/datum/mind/peer = citylink_peer?.resolve()
	var/mob/living/carbon/peer_body = peer?.current
	if(istype(peer_body) && peer_body.get_citylink_interface() && peer.citylink_peer?.resolve() == src)
		if(!citylink_pending_until || world.time < citylink_pending_until)
			return peer
	if(citylink_peer)
		end_citylink_ringing()
	return null

/datum/mind/proc/expire_citylink_call(deadline)
	if(citylink_pending_until == deadline)
		end_citylink_ringing()

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_citylink_modlink()
	if(!citylink_modlink)
		citylink_modlink = new(
			src,
			"CP13_CITYLINK",
			CALLBACK(src, PROC_REF(get_citylink_user)),
			CALLBACK(src, PROC_REF(can_continue_citylink_call)),
			CALLBACK(src, PROC_REF(make_citylink_visual)),
			CALLBACK(src, PROC_REF(receive_citylink_visual)),
			CALLBACK(src, PROC_REF(remove_citylink_visual)),
		)
	return citylink_modlink

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_citylink_user()
	return owner

/obj/item/organ/cyberimp/brain/neural_interface/proc/can_continue_citylink_call()
	return !QDELETED(src) && owner?.get_citylink_interface() == src

/obj/item/organ/cyberimp/brain/neural_interface/proc/make_citylink_visual()
	var/obj/effect/overlay/citylink_projection/projection = make_link_visual_generic(citylink_modlink, PROC_REF(on_citylink_overlay_change), /obj/effect/overlay/citylink_projection, list())
	projection.name = "Голограмма Ситилинка ([owner.real_name])"
	projection.sender_ref = WEAKREF(owner)
	return projection

/obj/item/organ/cyberimp/brain/neural_interface/proc/receive_citylink_visual(atom/movable/projection)
	return get_link_visual_generic(citylink_modlink, projection, PROC_REF(on_citylink_user_dir), owner)

/obj/item/organ/cyberimp/brain/neural_interface/proc/remove_citylink_visual(mob/living/old_user)
	return delete_link_visual_generic(citylink_modlink, old_user)

/obj/item/organ/cyberimp/brain/neural_interface/proc/on_citylink_overlay_change(atom/source)
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(update_citylink_visual)), 1 TICKS, TIMER_UNIQUE)

/obj/item/organ/cyberimp/brain/neural_interface/proc/update_citylink_visual()
	var/obj/effect/overlay/projection = citylink_modlink?.visual
	if(QDELETED(projection) || !owner)
		return
	projection.cut_overlay(citylink_modlink.visual_overlays)
	citylink_modlink.visual_overlays = owner.overlays - owner.active_thinking_indicator
	projection.add_overlay(citylink_modlink.visual_overlays)

/obj/item/organ/cyberimp/brain/neural_interface/proc/on_citylink_user_dir(atom/source, old_dir, new_dir)
	SIGNAL_HANDLER
	on_user_set_dir_generic(citylink_modlink, new_dir || SOUTH)

/obj/item/organ/cyberimp/brain/neural_interface/Hear(atom/movable/speaker, message_language, raw_message, radio_freq, radio_freq_name, radio_freq_color, list/spans, list/message_mods, message_range)
	. = ..()
	var/datum/mod_link_call/active_call = citylink_modlink?.link_call
	var/obj/effect/overlay/projection = citylink_modlink?.visual
	if(speaker != owner || radio_freq || QDELETED(active_call) || QDELETED(projection) || !active_call.can_continue_call())
		return
	projection.say(raw_message, spans = spans?.Copy() || list(), sanitize = FALSE, language = message_language, message_range = 3, message_mods = message_mods?.Copy() || list())

/obj/effect/overlay/citylink_projection
	var/datum/weakref/sender_ref

/obj/effect/overlay/citylink_projection/proc/get_search_direction(mob/living/listener)
	var/datum/cyberpunk_citylink_location/search = listener.mind?.citylink_active_search?.resolve()
	var/mob/living/carbon/sender = sender_ref?.resolve()
	if(sender && search?.viewer?.resolve() == listener && search.contact?.resolve() == sender)
		return listener.get_speech_direction_marker(sender)
	return ""

/datum/action/item_action/organ_action/citylink
	name = "Ситилинк"
	desc = "Контакты, личные вызовы и поиск по ключу."
	button_icon = 'icons/hud/implants.dmi'
	button_icon_state = "minimap"

/datum/action/item_action/organ_action/citylink/IsAvailable(feedback = FALSE)
	return cyberpunk_uses_city_comms() && ..()

/datum/action/item_action/organ_action/citylink/do_effect(trigger_flags)
	var/obj/item/organ/cyberimp/brain/neural_interface/neural = target
	neural.ui_interact(owner)
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/citylink_examine(mob/living/carbon/person, mob/examiner, list/examine_list)
	SIGNAL_HANDLER
	var/mob/living/carbon/viewer = examiner
	var/obj/item/organ/cyberimp/brain/neural_interface/their_link = istype(viewer) ? viewer.get_citylink_interface() : null
	if(their_link && viewer != person && person.get_citylink_interface() == src && get_dist(viewer, person) <= 7)
		examine_list += span_notice("Ситилинк: <a href='?src=[REF(their_link)];citylink_contact=[REF(person)]'>добавить контакт</a>.")

/obj/item/organ/cyberimp/brain/neural_interface/Topic(href, href_list)
	. = ..()
	if(. || !href_list["citylink_contact"])
		return
	var/mob/living/carbon/viewer = usr
	var/mob/living/carbon/person = locate(href_list["citylink_contact"])
	if(!istype(viewer) || viewer.get_citylink_interface() != src || !istype(person) || person == viewer || !person.get_citylink_interface() || !(person in view(7, viewer)))
		return
	var/key = person.mind.get_citylink_key()
	LAZYSET(viewer.mind.citylink_contacts, key, person.real_name)
	to_chat(viewer, span_notice("Ситилинк: [person.real_name] добавлен в контакты."))
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/ui_state(mob/user)
	return GLOB.conscious_state

/obj/item/organ/cyberimp/brain/neural_interface/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/carbon/subscriber = user
	return istype(subscriber) && subscriber.get_citylink_interface() == src ? ..() : UI_CLOSE

/obj/item/organ/cyberimp/brain/neural_interface/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/carbon/subscriber = user
	if(!istype(subscriber) || subscriber.get_citylink_interface() != src)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkCitylink", "Ситилинк")
		ui.open()

/obj/item/organ/cyberimp/brain/neural_interface/proc/citylink_directory_group(datum/job/own_role, datum/job/contact_role)
	if(!contact_role)
		return null
	var/corporation = contact_role.get_cyberpunk_corporation_id()
	if(corporation && corporation == own_role?.get_cyberpunk_corporation_id())
		return "Корпорация"
	if(istype(contact_role, /datum/job/cyberpunk/councilor) || istype(contact_role, /datum/job/cyberpunk/police_officer))
		return "Городские службы"
	if(istype(contact_role, /datum/job/cyberpunk/city_worker))
		return "Жители"
	return null

/obj/item/organ/cyberimp/brain/neural_interface/ui_data(mob/user)
	var/mob/living/carbon/subscriber = user
	if(!istype(subscriber) || subscriber.get_citylink_interface() != src)
		return list()
	var/datum/mind/account = subscriber.mind
	var/datum/mind/ringing_peer = account.get_citylink_ringing_peer()
	var/datum/mod_link/connected_link = citylink_modlink?.get_other()
	var/mob/living/connected_peer = connected_link?.get_user_callback.Invoke()
	var/list/contacts = list()
	var/list/contact_rows = list()
	for(var/client/connection as anything in GLOB.clients)
		var/mob/living/carbon/contact = connection.mob
		if(!istype(contact) || contact == subscriber || !contact.get_citylink_interface())
			continue
		var/key = contact.mind.get_citylink_key()
		var/listed = LAZYACCESS(account.citylink_contacts, key)
		var/group = citylink_directory_group(account.assigned_role, contact.mind.assigned_role)
		if(!listed && !group)
			continue
		contacts[key] = TRUE
		contact_rows += list(list("key" = key, "name" = listed || contact.real_name, "group" = group || "Контакты", "online" = TRUE))
	for(var/key in account.citylink_contacts)
		if(!contacts[key])
			contact_rows += list(list("key" = key, "name" = account.citylink_contacts[key], "group" = "Контакты", "online" = FALSE))
	return list(
		"ownKey" = account.get_citylink_key(),
		"contacts" = contact_rows,
		"peer" = connected_peer?.real_name || ringing_peer?.current?.real_name,
		"incoming" = !!account.citylink_incoming,
		"ringing" = !!ringing_peer,
	)

/obj/item/organ/cyberimp/brain/neural_interface/proc/find_citylink_contact(key)
	if(!istext(key) || length(key) != 16)
		return null
	for(var/client/connection as anything in GLOB.clients)
		var/mob/living/carbon/contact = connection.mob
		if(istype(contact) && contact.mind?.citylink_key == key && contact.get_citylink_interface())
			return contact
	return null

/obj/item/organ/cyberimp/brain/neural_interface/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/subscriber = ui.user
	if(!istype(subscriber) || subscriber.get_citylink_interface() != src)
		return FALSE
	var/datum/mind/account = subscriber.mind
	var/datum/mind/peer = account.get_citylink_ringing_peer()
	switch(action)
		if("passport", "call", "locate", "invoice")
			var/entered_key = params["key"]
			var/mob/living/carbon/contact = find_citylink_contact(istext(entered_key) ? uppertext(trim(entered_key)) : null)
			if(!contact || contact == subscriber)
				to_chat(subscriber, span_warning("Ситилинк: абонент недоступен."))
				return TRUE
			if(action == "passport")
				if(contact.mind.city_passport)
					var/datum/cp13_passport_view/browser = new(subscriber)
					browser.selected = contact.mind.city_passport
					browser.ui_interact(subscriber)
				else
					to_chat(subscriber, span_warning("Абонента нет в городском реестре."))
				return TRUE
			if(action == "invoice")
				subscriber.compose_holopay_invoice(contact, contact.mind.citylink_key)
				return TRUE
			if(action == "locate")
				var/turf/position = get_turf(contact)
				if(position)
					return_to_citylink_map(subscriber, contact, position)
				return TRUE
			var/datum/mind/recipient = contact.mind
			if(peer || recipient.get_citylink_ringing_peer() || HAS_TRAIT(subscriber, TRAIT_IN_CALL) || HAS_TRAIT(contact, TRAIT_IN_CALL))
				to_chat(subscriber, span_warning("Ситилинк: линия занята."))
				return TRUE
			var/deadline = world.time + 30 SECONDS
			account.citylink_peer = WEAKREF(recipient)
			account.citylink_pending_until = deadline
			recipient.citylink_peer = WEAKREF(account)
			recipient.citylink_pending_until = deadline
			recipient.citylink_incoming = TRUE
			addtimer(CALLBACK(account, TYPE_PROC_REF(/datum/mind, expire_citylink_call), deadline), 30 SECONDS)
			to_chat(contact, span_notice("Ситилинк: входящий вызов от [subscriber.real_name]."))
			contact.playsound_local(get_turf(contact), 'sound/items/weapons/ring.ogg', 15, vary = TRUE)
			var/obj/item/organ/cyberimp/brain/neural_interface/receiver = contact.get_citylink_interface()
			receiver.ui_interact(contact)
			return TRUE
		if("accept")
			if(!peer || !account.citylink_incoming)
				return FALSE
			var/mob/living/carbon/caller_body = peer.current
			var/obj/item/organ/cyberimp/brain/neural_interface/caller_interface = caller_body.get_citylink_interface()
			if(!caller_interface || HAS_TRAIT(subscriber, TRAIT_IN_CALL) || HAS_TRAIT(caller_body, TRAIT_IN_CALL))
				account.end_citylink_ringing()
				to_chat(subscriber, span_warning("Ситилинк: линия недоступна."))
				return TRUE
			account.end_citylink_ringing(FALSE)
			new /datum/mod_link_call(caller_interface.get_citylink_modlink(), get_citylink_modlink())
			return TRUE
		if("hangup")
			account.end_citylink_ringing()
			citylink_modlink?.end_call()
			return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/return_to_citylink_map(mob/living/carbon/subscriber, mob/living/carbon/contact, turf/position)
	var/datum/cyberpunk_citylink_location/marker = new(subscriber, contact, position)
	marker.ui_interact(subscriber)

/datum/cyberpunk_citylink_location
	var/datum/weakref/viewer
	var/datum/weakref/contact
	var/person_name
	var/list/position
	var/map_image

/datum/cyberpunk_citylink_location/New(mob/living/carbon/subscriber, mob/living/carbon/person, turf/target)
	viewer = WEAKREF(subscriber)
	contact = WEAKREF(person)
	person_name = person.real_name
	position = cyberpunk_overmap_location(target)
	if(is_station_level(target.z))
		var/datum/minimap/city_map = get_minimap_for_z(target.z)
		if(city_map?.base_map)
			map_image = icon2base64(city_map.base_map)
			position["mapX"] = target.x - city_map.min_x + 1
			position["mapY"] = target.y - city_map.min_y + 1
			position["sizeX"] = city_map.base_map.Width() / MINIMAP_PIXEL_MULTIPLIER
			position["sizeY"] = city_map.base_map.Height() / MINIMAP_PIXEL_MULTIPLIER

/datum/cyberpunk_citylink_location/ui_state(mob/user)
	return GLOB.conscious_state

/datum/cyberpunk_citylink_location/ui_interact(mob/user, datum/tgui/ui)
	if(viewer?.resolve() != user)
		return
	ui = new(user, src, "CyberpunkCitylinkLocation", "Ситилинк — положение")
	if(!ui.open())
		qdel(ui)
		qdel(src)
		return
	user.mind.citylink_active_search = WEAKREF(src)
	ui.set_autoupdate(FALSE)

/datum/cyberpunk_citylink_location/ui_data(mob/user)
	if(viewer?.resolve() == user)
		return list("person" = person_name, "position" = position, "mapImage" = map_image)
	return list()

/datum/cyberpunk_citylink_location/ui_close(mob/user)
	if(user.mind?.citylink_active_search?.resolve() == src)
		user.mind.citylink_active_search = null
	qdel(src)

/obj/item/cyberpunk_alarm_trigger
	name = "триггер тревоги"
	desc = "Инженерный модуль оповещения о сработавшей тревоге доступа. Активируйте модуль в руке, чтобы записать свой номер Ситилинка, затем установите под сервисную панель."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "skillchip"
	w_class = WEIGHT_CLASS_SMALL
	var/citylink_number
	COOLDOWN_DECLARE(notification_cooldown)

/obj/item/cyberpunk_alarm_trigger/attack_self(mob/user, modifiers)
	var/mob/living/carbon/operator = user
	if(!istype(operator) || !operator.get_citylink_interface())
		to_chat(user, span_warning("Для записи номера нужен исправный нейроинтерфейс с Ситилинком."))
		return
	citylink_number = operator.mind.get_citylink_key()
	to_chat(operator, span_notice("Номер Ситилинка записан в триггер тревоги."))

/obj/item/cyberpunk_alarm_trigger/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/obj/machinery/machine = interacting_with
	if(!istype(machine))
		return ..()
	if(!citylink_number || !machine.panel_open || !machine.has_cyberpunk_crypto_access(user, "settings"))
		to_chat(user, span_warning("Для установки нужны записанный номер Ситилинка, открытая панель и доступ к настройкам."))
		return ITEM_INTERACT_BLOCKING
	if(locate(/obj/item/cyberpunk_alarm_trigger) in machine)
		to_chat(user, span_warning("В механизме уже установлен триггер тревоги."))
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(src, machine))
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("Триггер тревоги установлен."))
	return ITEM_INTERACT_SUCCESS

/proc/cyberpunk_notify_installed_alarm(atom/endpoint, mob/living/source, network = FALSE, trace_started = FALSE, label)
	if(!network && !trace_started)
		start_cyberspace_intrusion_trace(source, null, endpoint)
	var/obj/machinery/machine = endpoint
	if(!istype(machine) || QDELETED(machine) || !machine.is_operational)
		return
	var/obj/item/cyberpunk_alarm_trigger/module = locate() in machine
	if(!module?.citylink_number || !COOLDOWN_FINISHED(module, notification_cooldown))
		return
	COOLDOWN_START(module, notification_cooldown, 5 SECONDS)
	var/origin = cp13_intrusion_origin(source, network)
	if(!network && source)
		origin += " · [html_encode(source.real_name || source.name)]"
	for(var/client/connection as anything in GLOB.clients)
		var/mob/living/carbon/recipient = connection.mob
		if(istype(recipient) && recipient.mind?.citylink_key == module.citylink_number && recipient.get_citylink_interface())
			var/notice = label || cp13_intrusion_label(machine)
			to_chat(recipient, span_danger("Ситилинк · [notice] [origin]."))
			return recipient
