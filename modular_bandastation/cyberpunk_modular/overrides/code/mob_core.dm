// Cyberpunk mob overrides kept outside core to reduce upstream merge conflicts.

/mob/Cell()
	set category = "Admin"
	set hidden = TRUE

	if(!loc)
		return

	var/datum/gas_mixture/environment = lightweight_atmos_scan_gasmix(src)

	var/t = "[span_notice("Coordinates: [x],[y] ")]\n"
	t += "[span_danger("Temperature: [environment.temperature] ")]\n"
	for(var/id in environment.gases)
		var/gas = environment.gases[id]
		if(gas[MOLES])
			t += "[span_notice("[gas[GAS_META][META_GAS_NAME]]: [gas[MOLES]] ")]\n"

	to_chat(usr, t)

/mob/run_examinate(atom/examinify, force_examinate_more = FALSE)
	if(QDELETED(examinify))
		return

	if(isturf(examinify) && !(sight & SEE_TURFS) && !(examinify in view(client ? client.view : world.view, src)))
		return

	var/turf/examine_turf = get_turf(examinify)
	if(is_blind())
		if(!blind_examine_check(examinify))
			return
	else if(examine_turf && !(examine_turf.luminosity || examine_turf.dynamic_lumcount) && \
		get_dist(src, examine_turf) > 1 && \
		!has_nightvision())
		return

	face_atom(examinify)
	var/result_combined
	var/removes_double_click = client?.prefs.read_preference(/datum/preference/toggle/remove_double_click)
	if(client)
		LAZYINITLIST(client.recent_examines)
		var/ref_to_atom = REF(examinify)
		var/examine_time = client.recent_examines[ref_to_atom]
		if(force_examinate_more || (examine_time && (world.time - examine_time < EXAMINE_MORE_WINDOW) && !removes_double_click))
			var/list/result = examinify.examine_more(src)
			if(!length(result))
				result += span_notice("<i>You examine [examinify] closer, but find nothing of interest...</i>")
			result_combined = boxed_message(jointext(result, "<br>"))

		else
			client.recent_examines[ref_to_atom] = world.time
			addtimer(CALLBACK(src, PROC_REF(clear_from_recent_examines), ref_to_atom), RECENT_EXAMINE_MAX_WINDOW)
			handle_eye_contact(examinify)

	if(!result_combined)
		var/list/result = examinify.examine(src)
		var/atom_title = examinify.examine_title(src, thats = TRUE)
		examining(examinify, result)
		var/alist/overrides = alist()
		SEND_SIGNAL(src, COMSIG_MOB_EXAMINING, examinify, result, overrides)
		if(length(overrides))
			result = overrides[max(overrides)]
		remember_examined_identity(examinify, result, atom_title)
		if(removes_double_click)
			result += span_notice("<i>You can <a href=byond://?src=[REF(src)];run_examinate=[REF(examinify)]>examine</a> [examinify] closer...</i>")
		result_combined = (atom_title ? fieldset_block("[atom_title].", jointext(result, "<br>"), "boxed_message") : boxed_message(jointext(result, "<br>")))

	to_chat(src, span_infoplain(result_combined))
	SEND_SIGNAL(src, COMSIG_MOB_EXAMINATE, examinify)

/mob/mode()
	DEFAULT_QUEUE_OR_CALL_VERB(VERB_CALLBACK(src, PROC_REF(execute_mode)))

/mob/proc/remember_data(title, information)
	if(!title)
		return FALSE
	LAZYINITLIST(memory_holder)
	memory_holder[title] = information
	return TRUE

/mob/proc/remember_examined_identity(atom/examined_atom, list/examine_lines, atom_title)
	if(!ismob(examined_atom) || examined_atom == src || !length(examine_lines))
		return FALSE
	var/mob/examined_mob = examined_atom
	var/stable_name = examined_mob.name
	if("real_name" in examined_mob.vars)
		stable_name = examined_mob.vars["real_name"] || stable_name
	if(!stable_name)
		stable_name = "[examined_mob]"
	var/area/current_area = get_area(examined_mob)
	var/plain_snapshot = strip_html_full(jointext(examine_lines, "\n"), 2048)
	return remember_data("identity:[stable_name]", list(
		"cyberpunk_kind" = "identity_snapshot",
		"name" = stable_name,
		"title" = atom_title || examined_mob.name,
		"area" = current_area?.name || "unknown",
		"last_seen" = round_timestamp("hh:mm"),
		"last_seen_time" = world.time,
		"snapshot" = plain_snapshot,
	))

/mob/proc/read_memory_data(title)
	if(!title || !memory_holder)
		return null
	return memory_holder[title]

/mob/proc/forget_memory_data(title)
	if(!title || !memory_holder)
		return FALSE
	if(isnull(memory_holder[title]))
		return FALSE
	memory_holder -= title
	return TRUE

/mob/perform_hand_swap(held_index)
	if(!HAS_TRAIT(src, TRAIT_CAN_HOLD_ITEMS))
		return FALSE

	if(!held_index)
		held_index = (active_hand_index % held_items.len) + 1

	if(!isnum(held_index))
		CRASH("You passed [held_index] into swap_hand instead of a number. WTF man")

	var/previous_index = active_hand_index
	active_hand_index = held_index
	if(hud_used)
		hud_used.update_inventory_slot(ITEM_SLOT_HANDS, previous_index)
		hud_used.update_inventory_slot(ITEM_SLOT_HANDS, held_index)
	return TRUE

/mob/verb/open_language_menu_verb()
	set name = "Open Language Menu"
	set category = null

	get_language_holder().open_language_menu(usr)

/mob/verb/memory()
	set name = "Memories"
	set category = null
	set desc = "View your character's memories."
	if(!mind)
		var/fail_message = "You have no mind!"
		if(isobserver(src))
			fail_message += " You need to participate in the round to get one."
		to_chat(src, span_warning(fail_message))
		return
	if(!mind.memory_panel)
		mind.memory_panel = new(usr, mind)
	mind.memory_panel.ui_interact(usr)

/datum/mind
	var/datum/weakref/cyberpunk_memory_disk_ref
	var/list/cyberpunk_archived_observations
	var/list/cyberpunk_archived_stories

/mob/living/proc/get_cyberpunk_memory_deck()
	RETURN_TYPE(/obj/item/clothing/gloves/cyberdeck/implant_proxy)
	var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/deck_os = get_organ_slot(ORGAN_SLOT_NETWORK_OS)
	if(istype(deck_os) && deck_os.is_implant_functional())
		return deck_os.internal_deck

/mob/living/proc/get_cyberpunk_memory_disk()
	var/obj/item/cyberdemon_disk/disk = mind?.cyberpunk_memory_disk_ref?.resolve()
	if(disk?.is_connected_to_memory(src))
		return disk
	disk = get_neural_interface()?.get_memory_shard()
	if(disk?.is_connected_to_memory(src))
		return disk
	for(var/obj/item/clothing/gloves/cyberdeck/deck in contents)
		if(deck.inserted_disk?.is_connected_to_memory(src))
			return deck.inserted_disk
	return null

/mob/living/proc/open_cyberpunk_memory_writer(obj/item/cyberdemon_disk/disk)
	if(!disk?.is_connected_to_memory(src))
		return FALSE
	mind.cyberpunk_memory_disk_ref = WEAKREF(disk)
	if(!mind.memory_panel)
		mind.memory_panel = new(src, mind)
	mind.memory_panel.selecting_cyberpunk_memory = TRUE
	mind.memory_panel.ui_interact(src)
	return TRUE

/mob/living/proc/get_cyberpunk_observations()
	var/list/observations = mind?.cyberpunk_archived_observations?.Copy() || list()
	for(var/key in memory_holder)
		var/list/record = memory_holder[key]
		if(islist(record) && record["cyberpunk_kind"] == "identity_snapshot")
			var/id = md5("[key]|[record["area"]]|[record["last_seen_time"]]|[record["snapshot"]]")
			observations[id] = record
	return observations

/mob/living/proc/import_cyberpunk_memory_record(id, list/data)
	var/value = data["value"]
	switch(data["kind"])
		if("note")
			if(value in mind.cyberpunk_memory_notes)
				return FALSE
			LAZYADD(mind.cyberpunk_memory_notes, value)
		if("citylink")
			var/list/contact = value
			var/address = contact["address"]
			if(address == mind.citylink_key || mind.citylink_contacts?[address])
				return FALSE
			LAZYSET(mind.citylink_contacts, address, contact["name"])
		if("identity")
			if(get_cyberpunk_observations()[id])
				return FALSE
			var/list/observation = value
			LAZYSET(mind.cyberpunk_archived_observations, id, observation.Copy())
		if("story")
			if(mind.cyberpunk_archived_stories?[id])
				return FALSE
			var/list/story = value
			LAZYSET(mind.cyberpunk_archived_stories, id, story.Copy())
		else
			return FALSE
	return TRUE

/mob/living/proc/get_cyberpunk_memory_choices()
	var/list/entries = list()
	for(var/note in mind.cyberpunk_memory_notes)
		entries["note:[md5(note)]"] = list("kind" = "note", "label" = note, "value" = note)

	for(var/datum/cyberpunk_crypto_key/key as anything in get_cyberpunk_crypto_memory())
		entries["cryptokey:[md5(key.code)]"] = list("kind" = "cryptokey", "label" = key.name, "detail" = "[key.owner] · …[copytext(key.code, -5)]", "value" = key)

	var/list/observations = get_cyberpunk_observations()
	for(var/id in observations)
		var/list/record = observations[id]
		entries[id] = list("kind" = "identity", "label" = record["name"], "detail" = "[record["area"]] / [record["last_seen"]]", "preview" = record["snapshot"], "value" = record)

	var/list/contacts = mind.citylink_contacts?.Copy() || list()
	if(mind.citylink_key)
		contacts[mind.citylink_key] = mind.name || real_name
	for(var/address in contacts)
		entries["citylink:[address]"] = list("kind" = "citylink", "label" = contacts[address], "detail" = address, "value" = list("address" = address, "name" = contacts[address]))

	var/obj/item/clothing/gloves/cyberdeck/deck = get_cyberpunk_memory_deck()
	for(var/datum/cyberspace_demon/demon as anything in deck?.demons)
		entries[demon.get_memory_archive_id()] = list("kind" = "demon", "label" = demon.demon_name, "detail" = "[demon.memory_cost] ед. памяти", "value" = demon)

	for(var/key in mind.memories)
		var/datum/memory/memory = mind.memories[key]
		var/id = "story:[md5("[memory.name]|[memory.story_value]")]"
		entries[id] = list("kind" = "story", "label" = memory.name, "detail" = memory.where, "value" = list("name" = memory.name, "quality" = memory.story_value, "area" = memory.where))
	for(var/id in mind.cyberpunk_archived_stories)
		var/list/story = mind.cyberpunk_archived_stories[id]
		entries[id] = list("kind" = "story", "label" = story["name"], "detail" = story["area"], "value" = story)
	return entries

/datum/memory_panel/var/selecting_cyberpunk_memory = FALSE

/datum/memory_panel/ui_data(mob/user)
	var/list/data = list()
	var/list/memories = list()
	var/list/notes = list()
	var/list/cryptokeys = list()
	var/list/identity_memories = list()
	if(!mind_reference || user?.mind != mind_reference)
		return data

	for(var/memory_key in mind_reference.memories)
		var/datum/memory/memory = user.mind.memories[memory_key]
		memories += list(list("name" = memory.name, "quality" = memory.story_value))

	var/mob/living/living_holder = isliving(mind_reference?.current) ? mind_reference.current : null
	if(mind_reference && user?.mind == mind_reference && cyberpunk_uses_city_comms())
		// A remembered address stays available even if the interface is removed.
		if(mind_reference.citylink_key || (iscarbon(living_holder) && living_holder.get_neural_interface()))
			data["citylinkKey"] = mind_reference.get_citylink_key()

	if(length(mind_reference?.cyberpunk_memory_notes))
		for(var/note in mind_reference.cyberpunk_memory_notes)
			notes += list(list("text" = note))
	if(living_holder?.can_use_cyberpunk_crypto_memory())
		for(var/datum/cyberpunk_crypto_key/key_datum as anything in mind_reference.cyberpunk_crypto_memory)
			cryptokeys += list(list(
				"name" = key_datum.name,
				"owner" = key_datum.owner,
				"code" = key_datum.code,
			))
	var/list/observations = living_holder?.get_cyberpunk_observations()
	for(var/id in observations)
		identity_memories += list(observations[id])
	for(var/id in mind_reference.cyberpunk_archived_stories)
		memories += list(mind_reference.cyberpunk_archived_stories[id])

	var/list/contacts = list()
	for(var/address in mind_reference.citylink_contacts)
		contacts += list(list("address" = address, "name" = mind_reference.citylink_contacts[address]))
	data["contacts"] = contacts
	var/list/direct_demons = list()
	var/obj/item/clothing/gloves/cyberdeck/deck = living_holder?.get_cyberpunk_memory_deck()
	for(var/datum/cyberspace_demon/demon as anything in deck?.demons)
		direct_demons += list(list("name" = demon.demon_name, "memory" = demon.memory_cost))
	data["directDemons"] = direct_demons

	var/obj/item/cyberdemon_disk/disk = living_holder?.get_cyberpunk_memory_disk()
	if(disk)
		data["memoryDisk"] = list("ref" = REF(disk), "name" = disk.port_label())
	if(disk && selecting_cyberpunk_memory)
		var/list/entries = living_holder.get_cyberpunk_memory_choices()
		var/list/choices = list()
		for(var/id in entries)
			var/list/entry = entries[id]
			choices += list(list("id" = id, "kind" = entry["kind"], "label" = entry["label"], "detail" = entry["detail"], "preview" = entry["preview"]))
		data["memoryChoices"] = choices

	data["memories"] = memories
	data["notes"] = notes
	data["cryptokeys"] = cryptokeys
	data["identityMemories"] = identity_memories
	return data

/datum/memory_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return .
	var/mob/living/living_holder = isliving(mind_reference?.current) ? mind_reference.current : null
	if(!living_holder || ui.user?.mind != mind_reference)
		return FALSE
	switch(action)
		if("select_memory_data")
			selecting_cyberpunk_memory = !!living_holder.get_cyberpunk_memory_disk()
			return TRUE
		if("cancel_memory_write")
			selecting_cyberpunk_memory = FALSE
			return TRUE
		if("write_memory_data")
			var/obj/item/cyberdemon_disk/disk = living_holder.get_cyberpunk_memory_disk()
			var/list/selected = params["entries"]
			if(!selecting_cyberpunk_memory || !disk || params["disk"] != REF(disk) || !islist(selected))
				return FALSE
			var/list/entries = living_holder.get_cyberpunk_memory_choices()
			var/written = 0
			var/skipped = 0
			for(var/id in selected & entries)
				if(disk.store_memory_archive_entry(id, entries[id], living_holder))
					written++
				else
					skipped++
			selecting_cyberpunk_memory = FALSE
			to_chat(living_holder, span_notice("Записано: [written]. Пропущено: [skipped]."))
			return TRUE
		if("add_note")
			var/text = trim(params["text"], MAX_MESSAGE_LEN)
			if(!text)
				return TRUE
			LAZYINITLIST(mind_reference.cyberpunk_memory_notes)
			mind_reference.cyberpunk_memory_notes += text
			return TRUE
		if("add_key")
			var/key_name = trim(params["name"], MAX_NAME_LEN)
			var/key_owner = trim(params["owner"], MAX_NAME_LEN)
			if(!living_holder.can_use_cyberpunk_crypto_memory() || !istext(params["code"]))
				return FALSE
			var/datum/cyberpunk_crypto_key/issued = cyberpunk_key_from_code(trim(params["code"]), key_name, key_owner)
			if(!issued)
				to_chat(living_holder, span_warning("Введите все 20 символов криптоключа."))
				return TRUE
			living_holder.remember_cyberpunk_crypto_key(issued)
			return TRUE
	return FALSE

/mob/verb/view_skills()
	set category = null
	set name = "View Skills"

	open_cyberpunk_skill_interface()
