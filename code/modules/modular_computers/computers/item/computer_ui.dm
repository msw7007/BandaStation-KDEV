/obj/item/modular_computer/var/list/desktop_store_viewers
/obj/item/modular_computer/var/list/cp13_remote_links

/// A remote NtOS window belongs to one projection or one App Cracker connection.
/// Never replace the access state of the owner's local window.
/datum/ui_state/cp13_pc_link
	var/datum/weakref/node_ref
	var/datum/weakref/route_ref
	var/datum/weakref/app_ref
	var/generation

/datum/ui_state/cp13_pc_link/New(datum/cyberspace_node/node, atom/route)
	. = ..()
	node_ref = WEAKREF(node)
	route_ref = WEAKREF(route)
	var/obj/item/modular_computer/source_pc = route
	if(istype(source_pc) && istype(source_pc.active_program, /datum/computer_file/program/app_cracker))
		var/datum/computer_file/program/app_cracker/app = source_pc.active_program
		app_ref = WEAKREF(app)
		generation = app.connection_generation

/datum/ui_state/cp13_pc_link/can_use_topic(atom/movable/target, mob/living/user)
	var/datum/cyberspace_node/node = node_ref?.resolve()
	var/atom/route = route_ref?.resolve()
	if(!node || !route || !isliving(user) || user.stat == DEAD || !cyberspace_node_is_adjacent(user, route))
		return UI_CLOSE
	var/obj/item/modular_computer/host = cp13_network_computer(target)
	if(!host?.enabled || !cyberspace_target_can_open_ui(target) || !node.has_object_access(user, target, "use"))
		return UI_CLOSE
	var/obj/item/modular_computer/source_pc = route
	if(istype(source_pc))
		var/datum/computer_file/program/app_cracker/app = source_pc.active_program
		if(source_pc == host || !source_pc.enabled || !istype(app) || app.operator_ref?.resolve() != user || user.incapacitated)
			return UI_CLOSE
		if(app_ref?.resolve() != app || app.connection_generation != generation || app.connected_node != node || app.selected_object != target || !app.connection_valid())
			return UI_CLOSE
	else
		if(!user.cyberspace_session?.active || !node.valid_projection(route) || user.cyberspace_session.avatar?.cyberdemon_stunned_until > world.time)
			return UI_CLOSE
		if(istype(route, /obj/effect/cyberspace_object_trace) && node.get_visual_anchor_object(route) != target)
			return UI_CLOSE
	return UI_INTERACTIVE

/obj/item/modular_computer/proc/cp13_open_remote(mob/living/user, datum/cyberspace_node/node, atom/route)
	if(!user?.client || !route || !node || !user.can_read(src, READING_CHECK_LITERACY))
		return FALSE
	if(!enabled && (!istype(physical, /obj/machinery/modular_computer) || !turn_on(null, open_ui = FALSE)))
		to_chat(user, span_warning("Устройство отключено."))
		return FALSE
	var/datum/ui_state/cp13_pc_link/link = new(node, route)
	if(link.can_use_topic(physical, user) != UI_INTERACTIVE)
		to_chat(user, span_warning("Не удалось установить связь с [physical]."))
		return FALSE
	var/datum/tgui/existing = SStgui.get_open_ui(user, src)
	if(existing)
		existing.close()
	LAZYSET(cp13_remote_links, user, link)
	if(!update_tablet_open_uis(user))
		LAZYREMOVE(cp13_remote_links, user)
		to_chat(user, span_warning("Рабочий стол [physical] недоступен."))
		return FALSE
	to_chat(user, span_notice("Сеанс NtOS открыт — [physical]."))
	return TRUE


/**
 * update_tablet_open_uis
 *
 * Will search the user to see if they have the tablet open.
 * If they don't, we'll open a new UI depending on the tab the tablet is meant to be on.
 * If they do, we'll update the interface and title, then update all static data and re-send assets.
 *
 * This is best called when you're actually changing the app, as we don't check
 * if we're swapping to the current UI repeatedly.
 * Args:
 * user - The person whose UI we're updating. Only necessary if we're opening the UI for the first time.
 */
/obj/item/modular_computer/proc/update_tablet_open_uis(mob/user)
	if(user)
		var/datum/tgui/active_ui = SStgui.get_open_ui(user, src)
		if(!active_ui)
			if(active_program)
				active_ui = new(user, src, active_program.tgui_id, active_program.filedesc)
				active_program.ui_interact(user, active_ui)
			else
				active_ui = new(user, src, "NtosMain")
			return active_ui.open()

	for (var/datum/tgui/window as anything in open_uis)
		if(active_program)
			window.interface = active_program.tgui_id
			window.title = active_program.filedesc
			active_program.ui_interact(window.user, window)
		else
			window.interface = "NtosMain"
		window.send_assets()
	update_static_data_for_all_viewers()


/obj/item/modular_computer/ui_state(mob/user)
	var/datum/ui_state/cp13_pc_link/link = LAZYACCESS(cp13_remote_links, user)
	if(link)
		return link
	if(inserted_pai && (user == inserted_pai.pai))
		return GLOB.contained_state
	return ..()

/obj/item/modular_computer/interact(mob/user)
	if(enabled)
		ui_interact(user)
	else
		turn_on(user)

// Operates TGUI
/obj/item/modular_computer/ui_interact(mob/user, datum/tgui/ui)
	if(!enabled || !user.can_read(src, READING_CHECK_LITERACY))
		ui?.close()
		return

	// Robots don't really need to see the screen, their wireless connection works as long as computer is on.
	if(!screen_on && !issilicon(user) && !istype(ui?.state, /datum/ui_state/cp13_pc_link))
		ui?.close()
		return

	if(honkvirus_amount > 0) // EXTRA annoying, huh!
		honkvirus_amount--
		playsound(src, 'sound/items/bikehorn.ogg', 30, TRUE)

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		update_tablet_open_uis(user)
	else if(active_program?.always_update_ui)
		active_program.ui_interact(user, ui)

/obj/item/modular_computer/ui_assets(mob/user)
	var/list/data = list()
	data += get_asset_datum(/datum/asset/simple/headers)
	if(active_program)
		data += active_program.ui_assets(user)
	return data

/obj/item/modular_computer/ui_static_data(mob/user)
	var/list/data = list()
	if(active_program)
		data += active_program.ui_static_data(user)
		return data

	data["show_imprint"] = istype(src, /obj/item/modular_computer/pda)
	return data

/obj/item/modular_computer/proc/get_cyberpunk_crypto_write_target()
	if(stored_id)
		return stored_id
	if(inserted_disk)
		return inserted_disk
	return null

/obj/item/modular_computer/proc/can_write_cyberpunk_crypto_memory(mob/user)
	var/mob/living/living_user = isliving(user) ? user : null
	return !!(length(living_user?.get_cyberpunk_crypto_memory()) && get_cyberpunk_crypto_write_target())

/obj/item/modular_computer/proc/write_cyberpunk_crypto_memory_to_inserted_storage(mob/user)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return FALSE
	var/obj/item/target = get_cyberpunk_crypto_write_target()
	var/result = living_user.write_cyberpunk_crypto_memory_to_item(target, src)
	if(result)
		to_chat(living_user, span_notice(result))
	return !!result

/obj/item/modular_computer/ui_data(mob/user)
	var/list/data = get_header_data()
	if(active_program)
		data += active_program.ui_data(user)
		return data

	data["pai"] = inserted_pai
	data["has_light"] = has_light
	data["light_on"] = light_on
	data["comp_light_color"] = comp_light_color

	data["login"] = list(
		IDName = saved_identification || "Unknown",
		IDJob = saved_job || "Unknown",
	)

	data["proposed_login"] = list(
		IDInserted = stored_id ? TRUE : FALSE,
		IDName = stored_id?.registered_name,
		IDJob = stored_id?.assignment,
	)
	var/obj/item/crypto_write_target = get_cyberpunk_crypto_write_target()
	data["can_write_crypto_key"] = can_write_cyberpunk_crypto_memory(user)
	data["crypto_key_target"] = crypto_write_target?.name

	data["removable_media"] = list()
	if(inserted_disk)
		data["removable_media"] += "Eject Disk"
	var/datum/computer_file/program/ai_restorer/airestore_app = locate() in stored_files
	if(airestore_app?.stored_card)
		data["removable_media"] += "intelliCard"

	data["programs"] = list()
	for(var/datum/computer_file/program/program in stored_files)
		data["programs"] += list(list(
			"name" = program.filename,
			"desc" = program.filedesc,
			"header_program" = !!(program.program_flags & PROGRAM_HEADER),
			"running" = !!(program in idle_threads),
			"icon" = program.program_icon,
			"alert" = program.alert_pending,
		))

	// A netrunner uses the desktop file browser even when inspecting a phone.
	if(LAZYACCESS(cp13_remote_links, user))
		data["PC_is_workstation"] = TRUE
	if(data["PC_is_workstation"])
		data["desktop_drive"] = list("used" = used_capacity, "capacity" = max_capacity, "files" = desktop_file_entries(stored_files))
		data["desktop_disk"] = inserted_disk ? list(
			"id" = REF(inserted_disk),
			"name" = inserted_disk.name,
			"used" = inserted_disk.used_capacity,
			"capacity" = inserted_disk.max_capacity,
			"files" = desktop_file_entries(inserted_disk.stored_files, from_disk = TRUE, user = user),
		) : null
		if(user in desktop_store_viewers)
			var/datum/computer_file/program/ntnetdownload/store = find_file_by_name("ntsoftwarehub")
			if(istype(store))
				data["desktop_store"] = store.ui_data(user)
			data["desktop_corporate_store"] = desktop_corporate_store(user)

	data["alert_style"] = get_security_level_relevancy(user)
	data["alert_color"] = SSsecurity_level?.current_security_level?.announcement_color
	data["alert_name"] = SSsecurity_level?.current_security_level?.name_shortform

	return data

/obj/item/modular_computer/proc/desktop_file_entries(list/datum/computer_file/files, from_disk = FALSE, mob/user)
	var/list/entries = list()
	for(var/datum/computer_file/file as anything in files)
		var/datum/computer_file/program/program = file
		var/is_program = istype(program)
		entries += list(list(
			"id" = file.uid,
			"name" = file.filename,
			"label" = is_program ? program.filedesc : file.filename,
			"type" = file.filetype,
			"size" = file.size,
			"locked" = file.undeletable,
			"copyable" = from_disk ? can_store_file(file, user) : inserted_disk && !find_file_by_name(file.filename, inserted_disk) && file.size + inserted_disk.used_capacity <= inserted_disk.max_capacity,
		))
	return entries

/obj/item/modular_computer/proc/desktop_file_action(action, list/params, mob/user)
	var/obj/item/disk/computer/disk = inserted_disk
	var/from_disk = action == "PC_disk_copy_in" || action == "PC_disk_delete"
	if(action != "PC_drive_delete" && (!disk || params["disk"] != REF(disk)))
		return FALSE
	var/datum/computer_file/file = find_file_by_uid(params["id"], from_disk ? disk : null)
	if(!file)
		return FALSE
	switch(action)
		if("PC_drive_delete")
			return !file.undeletable && remove_file(file)
		if("PC_disk_delete")
			return !file.undeletable && disk.remove_file(file)
		if("PC_disk_copy_out")
			if(find_file_by_name(file.filename, disk) || file.size + disk.used_capacity > disk.max_capacity)
				return FALSE
			var/datum/computer_file/copy = file.clone()
			if(disk.add_file(copy))
				return TRUE
			qdel(copy)
		if("PC_disk_copy_in")
			if(!can_store_file(file, user))
				return FALSE
			var/datum/computer_file/copy = file.clone()
			if(store_file(copy, user))
				return TRUE
			qdel(copy)
	return FALSE

// Handles user's GUI input
/obj/item/modular_computer/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/remote = istype(state, /datum/ui_state/cp13_pc_link)
	if(remote)
		if(state != ui?.state || state != LAZYACCESS(cp13_remote_links, ui.user) || state.can_use_topic(physical, ui.user) != UI_INTERACTIVE)
			return FALSE
		if(action in list("PC_Eject_Disk", "PC_Pai_Interact", "PC_Imprint_ID"))
			to_chat(ui.user, span_warning("Для этого нужен физический доступ к устройству."))
			return FALSE
	if(ishuman(usr) && !allow_chunky)
		var/mob/living/carbon/human/human_user = usr
		if(human_user.check_chunky_fingers())
			balloon_alert(human_user, "слишком большие пальцы!")
			return TRUE

	switch(action)
		if("PC_store_mode", "PC_store_download", "PC_store_reset", "PC_store_corporate", "PC_drive_delete", "PC_disk_delete", "PC_disk_copy_out", "PC_disk_copy_in")
			if(active_program || (!is_workstation() && !remote))
				return FALSE
			var/mob/user = ui.user
			switch(action)
				if("PC_store_mode")
					if(params["visible"])
						LAZYINITLIST(desktop_store_viewers)
						desktop_store_viewers |= user
					else
						LAZYREMOVE(desktop_store_viewers, user)
					return TRUE
				if("PC_store_corporate")
					return desktop_install_corporate_app(user, params["company"], params["app"])
				if("PC_store_download", "PC_store_reset")
					var/datum/computer_file/program/ntnetdownload/store = find_file_by_name("ntsoftwarehub")
					if(!istype(store))
						return FALSE
					if(action == "PC_store_reset")
						store.downloaderror = null
						return TRUE
					if(!store.can_begin_file_download(params["name"], user))
						return FALSE
					if(!(store in idle_threads))
						if(!open_program(user, store, open_ui = FALSE) || !store.background_program())
							return FALSE
						store.desktop_download = TRUE
					return store.begin_file_download(params["name"], user)
			return desktop_file_action(action, params, user)

		if("PC_exit")
			//you can't close apps in emergency mode.
			if(active_program && (isnull(internal_cell) || internal_cell.charge))
				active_program.kill_program(usr)
			return TRUE
		if("PC_shutdown")
			shutdown_computer()
			return TRUE
		if("PC_minimize")
			if(!active_program || (!isnull(internal_cell) && !internal_cell.charge))
				return
			active_program.background_program(usr)
			return TRUE

		if("PC_killprogram")
			var/prog = params["name"]
			var/datum/computer_file/program/killed_program = find_file_by_name(prog)

			if(!istype(killed_program))
				return

			killed_program.kill_program(usr)
			to_chat(usr, span_notice("Program [killed_program.filename].[killed_program.filetype] with PID [rand(100,999)] has been killed."))
			return TRUE

		if("PC_runprogram")
			open_program(usr, find_file_by_name(params["name"]))
			return TRUE

		if("PC_toggle_light")
			toggle_flashlight()
			return TRUE

		if("PC_light_color")
			var/mob/user = usr
			var/new_color
			while(!new_color)
				new_color = tgui_color_picker(user, "Choose a new color for [src]'s flashlight.", "Light Color",light_color)
				if(!new_color)
					return
				if(is_color_dark(new_color, 50) ) //Colors too dark are rejected
					to_chat(user, span_warning("That color is too dark! Choose a lighter one."))
					new_color = null
			set_flashlight_color(new_color)
			return TRUE

		if("PC_Eject_Disk")
			var/param = params["name"]
			var/mob/user = usr
			switch(param)
				if("Eject Disk")
					if(!inserted_disk)
						return

					if(!user || !Adjacent(user))
						inserted_disk.forceMove(drop_location())
					else
						user.put_in_hands(inserted_disk)
					inserted_disk = null
					playsound(src, 'sound/machines/card_slide.ogg', 50)
					return TRUE

				if("intelliCard")
					var/datum/computer_file/program/ai_restorer/airestore_app = locate() in stored_files
					if(!airestore_app)
						return

					if(airestore_app.try_eject(user))
						playsound(src, 'sound/machines/card_slide.ogg', 50)
						return TRUE

				if("ID")
					if(remove_id(user))
						playsound(src, 'sound/machines/card_slide.ogg', 50)
						return TRUE

		if("PC_Imprint_ID")
			imprint_id()
			UpdateDisplay()
			playsound(src, 'sound/machines/terminal/terminal_processing.ogg', 15, TRUE)
			return TRUE

		if("PC_Write_Crypto_Key")
			if(write_cyberpunk_crypto_memory_to_inserted_storage(usr))
				playsound(src, 'sound/machines/terminal/terminal_processing.ogg', 15, TRUE)
			return TRUE

		if("PC_Pai_Interact")
			switch(params["option"])
				if("eject")
					if(!ishuman(usr))
						return
					remove_pai(usr)
				if("interact")
					inserted_pai.attack_self(usr)
			return TRUE

	if(active_program)
		return active_program.ui_act(action, params, ui, state)

/obj/item/modular_computer/ui_host()
	if(physical)
		return physical
	return src

/obj/item/modular_computer/ui_close(mob/user)
	. = ..()
	LAZYREMOVE(desktop_store_viewers, user)
	LAZYREMOVE(cp13_remote_links, user)
	if(active_program)
		active_program.ui_close(user)
