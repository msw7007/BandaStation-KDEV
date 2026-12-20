/datum/component/examine_panel
	/// The screen containing the appearance of the mob
	var/atom/movable/screen/map_view/examine_panel_screen/examine_panel_screen
	/// Flavor text
	var/flavor_text

/datum/component/examine_panel/Initialize(flavor_override)
	if(!iscarbon(parent) && !issilicon(parent))
		return COMPONENT_INCOMPATIBLE
	if(flavor_override)
		flavor_text = flavor_override
		return
	if(iscarbon(parent))
		var/mob/living/carbon/carbon = parent
		flavor_text = carbon.dna.features["flavor_text"]
		return
	if(issilicon(parent))
		var/mob/living/silicon/silicon = parent
		flavor_text = silicon.flavor_text

/datum/component/examine_panel/RegisterWithParent()
	RegisterSignal(parent, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	if(ishuman(parent))
		RegisterSignal(parent, COMSIG_ATOM_EXAMINE_MORE, PROC_REF(on_examine_more))

/datum/component/examine_panel/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_ATOM_EXAMINE, COMSIG_ATOM_EXAMINE_MORE))

/datum/component/examine_panel/proc/on_examine(mob/living/source, mob/user, list/examine_list)
	SIGNAL_HANDLER

	if(ishuman(source))
		var/mob/living/carbon/human/person = source
		if(person.is_incognito())
			return
		// A single examine only sends the short public description to chat and memory.
		if(length(flavor_text) && !person.flavor_text)
			var/preview = copytext_char(flavor_text, 1, FLAVOR_PREVIEW_LIMIT + 1)
			if(length_char(flavor_text) > FLAVOR_PREVIEW_LIMIT)
				preview += "…"
			examine_list += span_notice(html_encode(preview))
		examine_list += span_notice("<a href='byond://?src=[REF(src)];lookup_info=open_examine_panel'>Профиль персонажа</a> · двойной Shift + ЛКМ")
	else if(iscarbon(source))
		examine_list += get_carbon_flavor_text(source)
	else if(issilicon(source))
		examine_list += get_silicon_flavor_text(source)

	if(user == source && !source.build_incapacitated())
		var/edit_link = "byond://?src=[REF(src)];lookup_info=edit_flavor_text"
		examine_list += span_notice("<a href='[edit_link]'>Изменить описание</a>")

/datum/component/examine_panel/proc/on_examine_more(mob/living/carbon/human/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(user?.client && !source.is_incognito())
		INVOKE_ASYNC(src, PROC_REF(ui_interact), user)

/datum/component/examine_panel/proc/get_carbon_flavor_text(mob/living/carbon/source)
	var/flavor_text_link
	/// The first 1-FLAVOR_PREVIEW_LIMIT characters in the mob's "flavor_text" DNA feature. FLAVOR_PREVIEW_LIMIT is defined in flavor_defines.dm.
	var/preview_text = copytext_char(flavor_text, 1, FLAVOR_PREVIEW_LIMIT)
	// What examine_tgui.dm uses to determine if flavor text appears as "Obscured".
	var/face_obscured = (source.wear_mask && (source.wear_mask.flags_inv & HIDEFACE)) || (source.head && (source.head.flags_inv & HIDEFACE))

	if (!(face_obscured))
		flavor_text_link = span_notice("[preview_text]... <a href='byond://?src=[REF(src)];lookup_info=open_examine_panel'>Раскрыть описание</a>")
	else
		flavor_text_link = span_notice("<a href='byond://?src=[REF(src)];lookup_info=open_examine_panel'>Раскрыть описание</a>")
	if (flavor_text_link)
		return flavor_text_link

/datum/component/examine_panel/proc/get_silicon_flavor_text(mob/living/silicon/source)
	var/flavor_text_link
	/// The first 1-FLAVOR_PREVIEW_LIMIT characters in the mob's client's silicon_flavor_text preference datum. FLAVOR_PREVIEW_LIMIT is defined in flavor_defines.dm.
	var/preview_text = copytext_char(flavor_text, 1, FLAVOR_PREVIEW_LIMIT)

	flavor_text_link = span_notice("[preview_text]... <a href='byond://?src=[REF(src)];lookup_info=open_examine_panel'>Раскрыть описание</a>")

	if (flavor_text_link)
		return flavor_text_link

/datum/component/examine_panel/Topic(href, list/href_list)
	. = ..()

	if(href_list["lookup_info"])
		switch(href_list["lookup_info"])
			if("open_examine_panel")
				ui_interact(usr)
			if("edit_flavor_text")
				attempt_edit_flavor_text(usr)

/datum/component/examine_panel/proc/attempt_edit_flavor_text(mob/user)
	var/mob/living/L = parent
	if(QDELETED(user) || user != L)
		return
	var/new_text = tgui_input_text(user, "Введите новое описание", "Изменение описания", flavor_text, MAX_FLAVOR_LEN, TRUE)
	if(length(new_text) >= MAX_FLAVOR_LEN)
		return
	new_text = STRIP_HTML_SIMPLE(new_text, MAX_FLAVOR_LEN)
	L.save_new_flavor_text(new_text)
	flavor_text = new_text

/datum/component/examine_panel/ui_state(mob/user)
	return GLOB.always_state

/datum/component/examine_panel/ui_close(mob/user)
	if(examine_panel_screen)
		user.client?.clear_map(examine_panel_screen.assigned_map)

/atom/movable/screen/map_view/examine_panel_screen
	name = "examine panel screen"

/datum/component/examine_panel/ui_interact(mob/user, datum/tgui/ui)
	if(ishuman(parent))
		if(!can_read_profile(user))
			return
		ui = SStgui.try_update_ui(user, src, ui)
		if(!ui)
			ui = new(user, src, "ExaminePanel", "Профиль персонажа")
			ui.set_autoupdate(FALSE)
			if(!ui.open())
				qdel(ui)
		return

	if(!examine_panel_screen)
		examine_panel_screen = new
		examine_panel_screen.name = "screen"
		examine_panel_screen.assigned_map = "examine_panel_[REF(parent)]_map"
		examine_panel_screen.del_on_map_removal = FALSE
		examine_panel_screen.screen_loc = "[examine_panel_screen.assigned_map]:1,1"

	var/mutable_appearance/current_mob_appearance = new(parent)
	current_mob_appearance.setDir(SOUTH)
	current_mob_appearance.transform = matrix() // We reset their rotation, in case they're lying down.

	// In case they're pixel-shifted, we bring 'em back!
	current_mob_appearance.pixel_x = 0
	current_mob_appearance.pixel_y = 0

	examine_panel_screen.cut_overlays()
	examine_panel_screen.add_overlay(current_mob_appearance)

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ExaminePanel")
		ui.open()
		examine_panel_screen.display_to(user, ui.window)

/datum/component/examine_panel/proc/can_read_profile(mob/user)
	var/mob/living/carbon/human/person = parent
	if(!user?.client || QDELETED(person) || !istype(person) || person.is_incognito())
		return FALSE
	if(user == person)
		return TRUE
	if(user.is_blind() || person.invisibility > user.see_invisible)
		return FALSE
	return person in view(user.client.view, user.client.eye || user)

/datum/component/examine_panel/proc/profile_page(adult = FALSE)
	var/mob/living/carbon/human/person = parent
	var/list/fields = person.examine_profile
	if(adult && person.age < 18)
		adult = FALSE
	return list(
		"profile" = TRUE,
		"character_name" = person.name,
		"tab" = adult ? "nsfw" : "sfw",
		"adult_allowed" = person.age >= 18,
		"headshot" = fields?[adult ? "nsfw_headshot" : "profile_headshot"] || "",
		"arts" = fields?[adult ? "nsfw_art" : "profile_art"] || list(),
		"flavor_text" = adult ? (fields?["nsfw_flavor_text"] || "") : (flavor_text || person.flavor_text || ""),
	)

/datum/component/examine_panel/ui_data(mob/user)
	if(ishuman(parent))
		return can_read_profile(user) ? profile_page() : list("profile" = TRUE, "obscured" = TRUE)
	return list(
		"character_name" = "[parent]",
		"assigned_map" = examine_panel_screen.assigned_map,
		"flavor_text" = flavor_text,
	)

/datum/component/examine_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action != "profile_tab" || !ishuman(parent))
		return
	if(!can_read_profile(ui.user))
		ui.close()
		return FALSE
	var/tab = params["tab"]
	if(tab != "sfw" && tab != "nsfw")
		return FALSE
	// Only the requesting window receives this page. A fresh open always starts on SFW.
	ui.send_update(profile_page(tab == "nsfw"))
	return FALSE
