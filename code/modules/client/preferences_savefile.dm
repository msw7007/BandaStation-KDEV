/// Placeholder to check against the SAVE_DATA_EMPTY and SAVE_DATA_OBSOLETE values.
/// _Any_ generated save data version will be zero or a positive integer, so it's only necessary to check against this value for anything negative (error states).
#define SAVE_DATA_NO_ERROR 0
/// Typically signifies an empty list, where the savefile is not loaded or the character is new. Will just trigger a regeneration.
#define SAVE_DATA_EMPTY -1
/// The save data is below the accepted minimum and should be reset.
#define SAVE_DATA_OBSOLETE -2

/// This is the lowest supported version, anything below this is completely obsolete and the entire savefile will be wiped.
#define SAVEFILE_VERSION_MIN 32

/// This is the current version, anything below this will attempt to update (if it's not obsolete)
/// You do not need to raise this if you are adding new values that have sane defaults.
/// Only raise this value when changing the meaning/format/name/layout of an existing value
/// where you would want the updater procs below to run
#define SAVEFILE_VERSION_MAX 52

#define IS_DATA_OBSOLETE(version) (version == SAVE_DATA_OBSOLETE)
#define SHOULD_UPDATE_DATA(version) (version >= SAVE_DATA_NO_ERROR && version < SAVEFILE_VERSION_MAX)

/*
SAVEFILE UPDATING/VERSIONING - 'Simplified', or rather, more coder-friendly ~Carn
	This proc checks if the current directory of the savefile S needs updating
	It is to be used by the load_character and load_preferences procs.
	(S.cd == "/" is preferences, S.cd == "/character[integer]" is a character slot, etc)

	if the current directory's version is below SAVEFILE_VERSION_MIN it will simply wipe everything in that directory
	(if we're at root "/" then it'll just wipe the entire savefile, for instance.)

	if its version is below SAVEFILE_VERSION_MAX but above the minimum, it will load data but later call the
	respective update_preferences() or update_character() proc.
	Those procs allow coders to specify format changes so users do not lose their setups and have to redo them again.

	Failing all that, the standard sanity checks are performed. They simply check the data is suitable, reverting to
	initial() values if necessary.
*/
/datum/preferences/proc/check_savedata_version(list/save_data)
	if(!save_data)
		return SAVE_DATA_EMPTY
	var/save_version = save_data["version"]

	if(save_version < SAVEFILE_VERSION_MIN)
		return SAVE_DATA_OBSOLETE
	if(save_version < SAVEFILE_VERSION_MAX)
		return save_version
	return SAVE_DATA_EMPTY

//should these procs get fairly long
//just increase SAVEFILE_VERSION_MIN so it's not as far behind
//SAVEFILE_VERSION_MAX and then delete any obsolete if clauses
//from these procs.
//This only really meant to avoid annoying frequent players
//if your savefile is 3 months out of date, then 'tough shit'.

/datum/preferences/proc/update_preferences(current_version, datum/json_savefile/S)
	if(current_version < 34)
		write_preference(/datum/preference/toggle/auto_fit_viewport, TRUE)

	if(current_version < 35) //makes old keybinds compatible with #52040, sets the new default
		var/newkey = FALSE
		for(var/list/key in key_bindings)
			for(var/bind in key)
				if(bind == "quick_equipbelt")
					key -= "quick_equipbelt"
					key |= "quick_equip_belt"

				if(bind == "bag_equip")
					key -= "bag_equip"
					key |= "quick_equip_bag"

				if(bind == "quick_equip_suit_storage")
					newkey = TRUE
		if(!newkey && !key_bindings["ShiftQ"])
			key_bindings["ShiftQ"] = list("quick_equip_suit_storage")

	if(current_version < 36)
		if(key_bindings["ShiftQ"] == "quick_equip_suit_storage")
			key_bindings["ShiftQ"] = list("quick_equip_suit_storage")

	if(current_version < 37)
		if(read_preference(/datum/preference/numeric/fps) == 0)
			write_preference(GLOB.preference_entries[/datum/preference/numeric/fps], -1)

	if (current_version < 38)
		var/found_block_movement = FALSE

		for (var/list/key in key_bindings)
			for (var/bind in key)
				if (bind == "block_movement")
					found_block_movement = TRUE
					break
			if (found_block_movement)
				break

		if (!found_block_movement)
			LAZYADD(key_bindings["Ctrl"], "block_movement")

	if (current_version < 39)
		LAZYADD(key_bindings["F"], "toggle_combat_mode")
		LAZYADD(key_bindings["4"], "toggle_combat_mode")
	if (current_version < 40)
		LAZYADD(key_bindings["Space"], "hold_throw_mode")

	if (current_version < 41)
		migrate_preferences_to_tgui_prefs_menu()

	if (current_version < 44)
		update_tts_blip_prefs()

/datum/preferences/proc/update_character(current_version, list/save_data)
	if (current_version < 41)
		migrate_character_to_tgui_prefs_menu()

	if (current_version < 42)
		migrate_body_types(save_data)

	if (current_version < 43)
		migrate_legacy_sound_toggles(savefile)

	if (current_version < 45)
		migrate_quirk_to_loadout(
			quirk_to_migrate = "Pride Pin",
			new_typepath = /obj/item/clothing/accessory/pride,
			data_to_migrate = list(INFO_RESKIN = save_data?["pride_pin"]),
		)
	if (current_version < 46)
		migrate_boolean_sound_prefs_to_default_volume()
	if (current_version < 47)
		migrate_boolean_sound_prefs_to_default_volume_v2()
	if (current_version < 48)
		migrate_quirk_to_loadout(
			quirk_to_migrate = "Colorist",
			new_typepath = /obj/item/dyespray,
		)
	if(current_version < 49)
		migrate_quirk_to_loadout(
			quirk_to_migrate = "Cyborg Pre-screened dogtag",
			new_typepath = /obj/item/clothing/accessory/dogtag/borg_ready,
		)
	if(current_version < 50)
		migrate_quirk_to_personality(
			quirk_to_migrate = "Extrovert",
			new_typepath = /datum/personality/extrovert,
		)
		migrate_quirk_to_personality(
			quirk_to_migrate = "Introvert",
			new_typepath = /datum/personality/introvert,
		)
		migrate_quirk_to_personality(
			quirk_to_migrate = "Bad Touch",
			new_typepath = /datum/personality/aloof,
		)
		migrate_quirk_to_personality(
			quirk_to_migrate = "Apathetic",
			new_typepath = /datum/personality/apathetic,
		)
		migrate_quirk_to_personality(
			quirk_to_migrate = "Snob",
			new_typepath = /datum/personality/snob,
		)
		migrate_quirk_to_personality(
			quirk_to_migrate = "Spiritual",
			new_typepath = /datum/personality/spiritual,
		)
	if(current_version < 51)
		migrate_felinid_feature_keys(save_data)

	if(current_version < 52)
		migrate_gendered_nonbinary_physique(save_data)

/// checks through keybindings for outdated unbound keys and updates them
/datum/preferences/proc/check_keybindings()
	if(!parent)
		return
	var/list/binds_by_key = get_key_bindings_by_key(key_bindings)
	var/list/notadded = list()
	for (var/name in GLOB.keybindings_by_name)
		var/datum/keybinding/kb = GLOB.keybindings_by_name[name]
		if(kb.name in key_bindings)
			continue // key is unbound and or bound to something

		var/addedbind = FALSE
		key_bindings[kb.name] = list()

		if(parent.hotkeys)
			for(var/hotkeytobind in kb.hotkey_keys)
				if(hotkeytobind == UNBOUND_KEY)
					addedbind = TRUE
				else if(!length(binds_by_key[hotkeytobind])) //Only bind to the key if nothing else is bound
					key_bindings[kb.name] |= hotkeytobind
					addedbind = TRUE
		else
			for(var/classickeytobind in kb.classic_keys)
				if(classickeytobind == UNBOUND_KEY)
					addedbind = TRUE
				else if(!length(binds_by_key[classickeytobind])) //Only bind to the key if nothing else is bound
					key_bindings[kb.name] |= classickeytobind
					addedbind = TRUE

		if(!addedbind)
			notadded += kb
	save_preferences() //Save the players pref so that new keys that were set to UNBOUND_KEY as default are permanently stored
	if(length(notadded))
		addtimer(CALLBACK(src, PROC_REF(announce_conflict), notadded), 5 SECONDS)

/datum/preferences/proc/announce_conflict(list/notadded)
	to_chat(parent, "<span class='warningplain'><b><u>Keybinding Conflict</u></b></span>\n\
					<span class='warningplain'><b>There are new <a href='byond://?src=[REF(src)];open_keybindings=1'>keybindings</a> that default to keys you've already bound. The new ones will be unbound.</b></span>")
	for(var/item in notadded)
		var/datum/keybinding/conflicted = item
		to_chat(parent, span_danger("[conflicted.category]: [conflicted.full_name] needs updating"))

/datum/preferences/proc/load_path(ckey, filename="preferences.json")
	if(!ckey || !load_and_save)
		return
	path = "data/player_saves/[ckey[1]]/[ckey]/[filename]"

/datum/preferences/proc/load_savefile()
	if(load_and_save && !path)
		CRASH("Attempted to load savefile without first loading a path!")
	savefile = new /datum/json_savefile(load_and_save ? path : null)

/datum/preferences/proc/load_preferences()
	if(!savefile)
		stack_trace("Attempted to load the preferences of [parent] without a savefile; did you forget to call load_savefile?")
		load_savefile()
		if(!savefile)
			stack_trace("Failed to load the savefile for [parent] after manually calling load_savefile; something is very wrong.")
			return FALSE

	var/data_validity_integer = check_savedata_version(savefile.get_entry())
	if(load_and_save && IS_DATA_OBSOLETE(data_validity_integer)) //fatal, can't load any data
		var/bacpath = PREFS_BACKUP_PATH(path) //todo: if the savefile version is higher then the server, check the backup, and give the player a prompt to load the backup
		if (fexists(bacpath))
			fdel(bacpath) //only keep 1 version of backup
		fcopy(savefile.path, bacpath) //byond helpfully lets you use a savefile for the first arg.
		return FALSE

	apply_all_client_preferences()

	//general preferences
	lastchangelog = savefile.get_entry("lastchangelog", lastchangelog)
	be_special = savefile.get_entry("be_special", be_special)
	default_slot = savefile.get_entry("default_slot", default_slot)
	chat_toggles = savefile.get_entry("chat_toggles", chat_toggles)
	toggles = savefile.get_entry("toggles", toggles)
	ignoring = savefile.get_entry("ignoring", ignoring)
	// BANDASTATION ADDITION - START - Pref Job Slots
	pref_job_slots = savefile.get_entry("pref_job_slots", pref_job_slots)
	job_preferences = savefile.get_entry("job_preferences", job_preferences)
	// BANDASTATION ADDITION - END

	// OOC commendations
	hearted_until = savefile.get_entry("hearted_until", hearted_until)
	if(hearted_until > world.realtime)
		hearted = TRUE
	//favorite outfits
	favorite_outfits = savefile.get_entry("favorite_outfits", favorite_outfits)

	var/list/parsed_favs = list()
	for(var/typetext in favorite_outfits)
		var/datum/outfit/path = text2path(typetext)
		if(ispath(path)) //whatever typepath fails this check probably doesn't exist anymore
			parsed_favs += path
	favorite_outfits = unique_list(parsed_favs)

	// Custom hotkeys
	key_bindings = savefile.get_entry("key_bindings", key_bindings)

	//try to fix any outdated data if necessary
	if(SHOULD_UPDATE_DATA(data_validity_integer))
		var/bacpath = PREFS_BACKUP_PATH(path) //todo: if the savefile version is higher then the server, check the backup, and give the player a prompt to load the backup
		if (fexists(bacpath))
			fdel(bacpath) //only keep 1 version of backup
		fcopy(savefile.path, bacpath) //byond helpfully lets you use a savefile for the first arg.
		update_preferences(data_validity_integer, savefile)

	check_keybindings() // this apparently fails every time and overwrites any unloaded prefs with the default values, so don't load anything after this line or it won't actually save

	//Sanitize
	lastchangelog = sanitize_text(lastchangelog, initial(lastchangelog))
	default_slot = sanitize_integer(default_slot, 1, max_save_slots, initial(default_slot))
	toggles = sanitize_integer(toggles, 0, SHORT_REAL_LIMIT-1, initial(toggles))
	be_special = sanitize_be_special(SANITIZE_LIST(be_special))
	key_bindings = sanitize_keybindings(key_bindings)
	favorite_outfits = SANITIZE_LIST(favorite_outfits)
	// BANDASTATION ADDITION - START - Pref Job Slots
	pref_job_slots = SANITIZE_LIST(pref_job_slots)
	job_preferences = SANITIZE_LIST(job_preferences)
	job_preferences -= list("Corporate Intern", "Benn Intern", "Ryaznov Intern", "Starlight Intern")
	for(var/legacy_title in job_preferences.Copy())
		var/active_title = cyb_active_job_title(legacy_title)
		if(active_title != legacy_title)
			job_preferences[active_title] = max(job_preferences[active_title], job_preferences[legacy_title])
			job_preferences -= legacy_title
	// BANDASTATION ADDITION - END

	// BANDASTATION ADDITION - START - Pref Job Slots
	//Validate job prefs
	for(var/j in job_preferences)
		if(job_preferences[j] != JP_LOW && job_preferences[j] != JP_MEDIUM && job_preferences[j] != JP_HIGH)
			job_preferences -= j
	// BANDASTATION ADDITION - END

	key_bindings_by_key = get_key_bindings_by_key(key_bindings)

	if(SHOULD_UPDATE_DATA(data_validity_integer)) //save the updated version
		var/old_default_slot = default_slot
		var/old_max_save_slots = max_save_slots

		for (var/slot in savefile.get_entry()) //but first, update all current character slots.
			if (copytext(slot, 1, 10) != "character")
				continue
			var/slotnum = text2num(copytext(slot, 10))
			if (!slotnum)
				continue
			max_save_slots = max(max_save_slots, slotnum) //so we can still update byond member slots after they lose memeber status
			default_slot = slotnum
			if (load_character())
				save_character()
		default_slot = old_default_slot
		max_save_slots = old_max_save_slots
		save_preferences()

	return TRUE

/datum/preferences/proc/save_preferences()
	if(!savefile)
		CRASH("Attempted to save the preferences of [parent] without a savefile. This should have been handled by load_preferences()")
	if(path == DEV_PREFS_PATH)
		// Don't save over dev preferences
		return TRUE

	savefile.set_entry("version", SAVEFILE_VERSION_MAX) //updates (or failing that the sanity checks) will ensure data is not invalid at load. Assume up-to-date

	for (var/preference_type in GLOB.preference_entries)
		var/datum/preference/preference = GLOB.preference_entries[preference_type]
		if (preference.savefile_identifier != PREFERENCE_PLAYER)
			continue

		if (!(preference.type in recently_updated_keys))
			continue

		recently_updated_keys -= preference.type

		if (preference_type in value_cache)
			write_preference(preference, preference.serialize(value_cache[preference_type]))

	savefile.set_entry("lastchangelog", lastchangelog)
	savefile.set_entry("be_special", be_special)
	savefile.set_entry("default_slot", default_slot)
	savefile.set_entry("toggles", toggles)
	savefile.set_entry("chat_toggles", chat_toggles)
	savefile.set_entry("ignoring", ignoring)
	savefile.set_entry("key_bindings", key_bindings)
	savefile.set_entry("hearted_until", (hearted_until > world.realtime ? hearted_until : null))
	savefile.set_entry("favorite_outfits", favorite_outfits)
	// BANDASTATION ADDITION - START
	savefile.set_entry("pref_job_slots", pref_job_slots)
	savefile.set_entry("job_preferences", job_preferences)
	// BANDASTATION ADDITION - END
	savefile.save()
	return TRUE

/datum/preferences/proc/load_character(slot)
	SHOULD_NOT_SLEEP(TRUE)
	if(!slot)
		slot = default_slot
	slot = sanitize_integer(slot, 1, max_save_slots, initial(default_slot))
	if(slot != default_slot)
		default_slot = slot
		savefile.set_entry("default_slot", slot)

	var/tree_key = "character[slot]"
	var/list/save_data = savefile.get_entry(tree_key)
	var/data_validity_integer = check_savedata_version(save_data)
	if(IS_DATA_OBSOLETE(data_validity_integer)) //fatal, can't load any data
		return FALSE

	cp13_upgrade_tattoo_layers(save_data)

	// Read everything into cache
	// Uses priority order as some values may rely on others for creating default values
	for (var/datum/preference/preference as anything in get_preferences_in_priority_order())
		if (preference.savefile_identifier != PREFERENCE_CHARACTER)
			continue

		value_cache -= preference.type
		read_preference(preference.type)

	//Character
	randomise = save_data?["randomise"]

	//Load prefs
	// job_preferences = save_data?["job_preferences"] // BANDASTATION MOVED - Pref Job Slots

	//Custom emote panel
	custom_emote_panel = save_data?["custom_emote_panel"] // BANDASTATION ADD - Emote Panel
	load_character_setup_data(save_data)

	//Quirks
	all_quirks = save_data?["all_quirks"]

	//try to fix any outdated data if necessary
	//preference updating will handle saving the updated data for us.
	if(SHOULD_UPDATE_DATA(data_validity_integer))
		update_character(data_validity_integer, save_data)

	//Sanitize
	randomise = SANITIZE_LIST(randomise)
	// job_preferences = SANITIZE_LIST(job_preferences) // BANDASTATION MOVED - Pref Job Slots
	all_quirks = SANITIZE_LIST(all_quirks)

	custom_emote_panel = SANITIZE_LIST(custom_emote_panel) // BANDASTATION ADD - Emote Panel

	//Validate job prefs
	// BANDASTATION MOVED - START - Pref Job Slots
	// for(var/j in job_preferences)
	// 	if(job_preferences[j] != JP_LOW && job_preferences[j] != JP_MEDIUM && job_preferences[j] != JP_HIGH)
	// 		job_preferences -= j
	// BANDASTATION MOVED - END

	all_quirks = SSquirks.filter_invalid_quirks(SANITIZE_LIST(all_quirks))
	validate_quirks()
	if(isnewplayer(parent?.mob))
		apply_character_setup_to_mind(parent.mob.mind)

	return TRUE

/datum/preferences/proc/save_character()
	SHOULD_NOT_SLEEP(TRUE)
	if(!path)
		return FALSE
	if(isnewplayer(parent?.mob))
		sync_character_setup_from_mind(parent.mob.mind)
	var/tree_key = "character[default_slot]"
	if(!(tree_key in savefile.get_entry()))
		savefile.set_entry(tree_key, list())
	var/save_data = savefile.get_entry(tree_key)

	for (var/datum/preference/preference as anything in get_preferences_in_priority_order())
		if (preference.savefile_identifier != PREFERENCE_CHARACTER)
			continue

		if (!(preference.type in recently_updated_keys))
			continue

		recently_updated_keys -= preference.type

		if (preference.type in value_cache)
			write_preference(preference, preference.serialize(value_cache[preference.type]))

	save_data["version"] = SAVEFILE_VERSION_MAX //load_character will sanitize any bad data, so assume up-to-date.

	// This is the version when the random security department was removed.
	// When the minimum is higher than that version, it's impossible for someone to have the "Random" department.
	#if SAVEFILE_VERSION_MIN > 40
	#warn The prefered_security_department check in code/modules/client/preferences/security_department.dm is no longer necessary.
	#endif

	//Character
	save_data["randomise"] = randomise

	//Write prefs
	// save_data["job_preferences"] = job_preferences // BANDASTATION MOVED - Pref Job Slots

	// BANDASTATION ADD - Emote Panel
	save_data["custom_emote_panel"] = custom_emote_panel // BANDASTATION ADD - Emote Panel
	save_character_setup_data(save_data)

	//Quirks
	save_data["all_quirks"] = all_quirks

	return TRUE

/datum/preferences/proc/reset_character_setup_data()
	character_setup_attributes = list()
	character_setup_perks = list()
	character_setup_skill_levels = list()
	character_setup_professional_skill_points = PROFESSIONAL_SKILL_POINTS_DEFAULT
	character_setup_weapon_skill_points = WEAPON_SKILL_POINTS_DEFAULT
	character_role_setups = list()

/datum/preferences/proc/load_character_setup_data(list/save_data)
	reset_character_setup_data()
	if(!islist(save_data))
		return

	character_setup_attributes = sanitize_character_setup_attributes(save_data["character_setup_attributes"])
	character_setup_perks = sanitize_character_setup_perks(save_data["character_setup_perks"])
	character_setup_skill_levels = sanitize_character_setup_skill_levels(save_data["character_setup_skill_levels"])
	character_setup_professional_skill_points = sanitize_integer(save_data["character_setup_professional_skill_points"], 0, PROFESSIONAL_SKILL_POINTS_DEFAULT, PROFESSIONAL_SKILL_POINTS_DEFAULT)
	character_setup_weapon_skill_points = sanitize_integer(save_data["character_setup_weapon_skill_points"], 0, WEAPON_SKILL_POINTS_DEFAULT, WEAPON_SKILL_POINTS_DEFAULT)
	character_role_setups = sanitize_character_role_setups(save_data["character_role_setups"])
	for(var/legacy_title in character_role_setups.Copy())
		var/active_title = cyb_active_job_title(legacy_title)
		if(active_title == legacy_title)
			continue
		if(!character_role_setups[active_title])
			character_role_setups[active_title] = character_role_setups[legacy_title]
		character_role_setups -= legacy_title

/datum/preferences/proc/save_character_setup_data(list/save_data)
	if(!islist(save_data))
		return
	save_data["character_setup_attributes"] = character_setup_attributes
	save_data["character_setup_perks"] = character_setup_perks
	save_data["character_setup_skill_levels"] = character_setup_skill_levels
	save_data["character_setup_professional_skill_points"] = character_setup_professional_skill_points
	save_data["character_setup_weapon_skill_points"] = character_setup_weapon_skill_points
	save_data["character_role_setups"] = character_role_setups

/datum/preferences/proc/sync_character_setup_from_mind(datum/mind/source_mind)
	if(!source_mind)
		return FALSE

	var/list/saved_attributes = list()
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/role_bonus = source_mind.applied_character_role_attributes?[attribute_id] || 0
		saved_attributes[attribute_id] = clamp(round(source_mind.get_attribute_base_value(attribute_id) - role_bonus), ATTRIBUTE_MINIMUM, ATTRIBUTE_MAXIMUM)
	character_setup_attributes = saved_attributes

	var/list/saved_perks = list()
	for(var/perk_skill_type in source_mind.character_skill_perks)
		var/datum/skill/perk_skill_datum = GetSkillRef(perk_skill_type)
		var/temporary_perk_skill = FALSE
		if(isnull(perk_skill_datum) && ispath(perk_skill_type, /datum/skill))
			perk_skill_datum = new perk_skill_type
			temporary_perk_skill = TRUE
		if(!perk_skill_datum || !perk_skill_datum.uses_perks())
			if(temporary_perk_skill)
				qdel(perk_skill_datum)
			continue
		var/list/saved_skill_perks = list()
		for(var/perk_index in 1 to length(perk_skill_datum.perks))
			var/list/role_skill_perks = source_mind.applied_character_role_perks?["[perk_skill_type]"]
			var/role_bonus = islist(role_skill_perks) ? (role_skill_perks["[perk_index]"] || 0) : 0
			var/rank = source_mind.get_character_perk_rank(perk_skill_type, perk_index) - role_bonus
			if(rank > 0)
				saved_skill_perks["[perk_index]"] = rank
		if(length(saved_skill_perks))
			saved_perks["[perk_skill_type]"] = saved_skill_perks
		if(temporary_perk_skill)
			qdel(perk_skill_datum)
	character_setup_perks = saved_perks

	var/list/saved_skill_levels = list()
	for(var/level_skill_type in source_mind.character_skill_levels)
		var/datum/skill/level_skill_datum = GetSkillRef(level_skill_type)
		var/temporary_level_skill = FALSE
		if(isnull(level_skill_datum) && ispath(level_skill_type, /datum/skill))
			level_skill_datum = new level_skill_type
			temporary_level_skill = TRUE
		if(!level_skill_datum || level_skill_datum.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
			if(temporary_level_skill)
				qdel(level_skill_datum)
			continue
		var/role_bonus = source_mind.applied_character_role_skill_levels?["[level_skill_type]"] || 0
		var/level = source_mind.get_character_skill_level(level_skill_type) - role_bonus
		if(level > CHARACTER_SKILL_LEVEL_NONE)
			saved_skill_levels["[level_skill_type]"] = level
		if(temporary_level_skill)
			qdel(level_skill_datum)
	character_setup_skill_levels = saved_skill_levels

	character_setup_professional_skill_points = clamp(round(source_mind.professional_skill_points), 0, PROFESSIONAL_SKILL_POINTS_DEFAULT)
	character_setup_weapon_skill_points = clamp(round(source_mind.weapon_skill_points), 0, WEAPON_SKILL_POINTS_DEFAULT)
	return TRUE

/datum/preferences/proc/apply_character_setup_to_mind(datum/mind/target_mind, list/role_allocation)
	if(!target_mind)
		return FALSE
	target_mind.clear_cyberpunk_allocation()
	var/list/attributes = role_allocation ? role_allocation["attributes"] : character_setup_attributes
	var/list/perks = role_allocation ? role_allocation["perks"] : character_setup_perks
	var/list/skill_levels = role_allocation ? role_allocation["skill_levels"] : character_setup_skill_levels

	for(var/attribute_id in ATTRIBUTE_ALL)
		target_mind.set_attribute_value(attribute_id, min(cp13_setup_max(), attributes[attribute_id] || ATTRIBUTE_DEFAULT))
	target_mind.level_points = max(0, get_character_role_attribute_balance(target_mind))

	target_mind.character_skill_perks = list()
	for(var/perk_skill_key in perks)
		var/perk_skill_type = text2path(perk_skill_key)
		if(!ispath(perk_skill_type, /datum/skill))
			continue
		var/datum/skill/perk_skill_datum = GetSkillRef(perk_skill_type)
		var/temporary_perk_skill = FALSE
		if(isnull(perk_skill_datum))
			perk_skill_datum = new perk_skill_type
			temporary_perk_skill = TRUE
		if(!perk_skill_datum || !perk_skill_datum.uses_perks())
			if(temporary_perk_skill)
				qdel(perk_skill_datum)
			continue
		var/list/saved_skill_perks = perks[perk_skill_key]
		var/list/target_skill_perks = list()
		if(islist(saved_skill_perks))
			for(var/perk_key in saved_skill_perks)
				var/perk_index = text2num("[perk_key]")
				if(perk_index < 1 || perk_index > length(perk_skill_datum.perks))
					continue
				var/rank = clamp(round(saved_skill_perks[perk_key]), 0, perk_skill_datum.max_perk_rank)
				if(rank > 0)
					target_skill_perks["[perk_index]"] = rank
		target_mind.character_skill_perks[perk_skill_type] = target_skill_perks
		if(temporary_perk_skill)
			qdel(perk_skill_datum)

	target_mind.character_skill_levels = list()
	for(var/level_skill_key in skill_levels)
		var/level_skill_type = text2path(level_skill_key)
		if(!ispath(level_skill_type, /datum/skill))
			continue
		var/datum/skill/level_skill_datum = GetSkillRef(level_skill_type)
		var/temporary_level_skill = FALSE
		if(isnull(level_skill_datum))
			level_skill_datum = new level_skill_type
			temporary_level_skill = TRUE
		if(!level_skill_datum || level_skill_datum.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
			if(temporary_level_skill)
				qdel(level_skill_datum)
			continue
		target_mind.character_skill_levels[level_skill_type] = clamp(round(skill_levels[level_skill_key]), CHARACTER_SKILL_LEVEL_NONE, level_skill_datum.max_character_level)
		if(temporary_level_skill)
			qdel(level_skill_datum)

	var/professional_points_spent = 0
	for(var/stored_skill_type in target_mind.character_skill_perks)
		var/datum/skill/professional_skill_datum = GetSkillRef(stored_skill_type)
		var/temporary_professional_skill = FALSE
		if(isnull(professional_skill_datum) && ispath(stored_skill_type, /datum/skill))
			professional_skill_datum = new stored_skill_type
			temporary_professional_skill = TRUE
		if(!professional_skill_datum || professional_skill_datum.skill_kind != CHARACTER_SKILL_KIND_PROFESSIONAL)
			if(temporary_professional_skill)
				qdel(professional_skill_datum)
			continue
		var/list/stored_professional_perks = target_mind.character_skill_perks[stored_skill_type]
		for(var/stored_professional_perk_index in stored_professional_perks)
			professional_points_spent += max(0, round(stored_professional_perks[stored_professional_perk_index]))
		if(temporary_professional_skill)
			qdel(professional_skill_datum)

	var/weapon_points_spent = 0
	for(var/stored_weapon_skill_type in target_mind.character_skill_levels)
		var/datum/skill/weapon_skill_datum = GetSkillRef(stored_weapon_skill_type)
		var/temporary_weapon_skill = FALSE
		if(isnull(weapon_skill_datum) && ispath(stored_weapon_skill_type, /datum/skill))
			weapon_skill_datum = new stored_weapon_skill_type
			temporary_weapon_skill = TRUE
		if(!weapon_skill_datum || weapon_skill_datum.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
			if(temporary_weapon_skill)
				qdel(weapon_skill_datum)
			continue
		weapon_points_spent += max(0, round(target_mind.character_skill_levels[stored_weapon_skill_type]))
		if(temporary_weapon_skill)
			qdel(weapon_skill_datum)

	target_mind.professional_skill_points = max(0, PROFESSIONAL_SKILL_POINTS_DEFAULT - professional_points_spent)
	target_mind.weapon_skill_points = max(0, WEAPON_SKILL_POINTS_DEFAULT - weapon_points_spent)
	return TRUE

/datum/preferences/proc/get_character_role_newcomer_state(datum/job/job)
	if(!job?.get_cyberpunk_newcomer_title())
		return null
	var/minutes = exp?[job.title] || 0
	if(minutes >= 6000)
		return "expired"
	if(minutes <= 600)
		return "required"
	return "optional"

/datum/preferences/proc/is_character_role_newcomer(datum/job/job)
	var/state = get_character_role_newcomer_state(job)
	if(state == "required")
		return TRUE
	var/list/setup = character_role_setups[job.title]
	return state == "optional" && !setup?["hide_newcomer"]

/datum/preferences/proc/expire_character_role_newcomer(mob/living/carbon/human/character, datum/job/job)
	var/list/setup = character_role_setups[job.title]
	if(setup?["hide_newcomer"])
		setup -= "hide_newcomer"
		save_character()
	var/obj/item/card/id/id_card = character.get_idcard(FALSE)
	if(!id_card || id_card.registered_name != character.real_name || id_card.assignment != job.get_cyberpunk_newcomer_title())
		return
	var/display_title = job.cyberpunk_allow_custom_title ? setup?["custom_title"] : null
	apply_character_role_custom_title(character, display_title || job_title_ru(job.title), update_job = FALSE)

/datum/preferences/proc/get_character_role_attribute_budget(datum/job/job)
	return length(ATTRIBUTE_ALL) * ATTRIBUTE_DEFAULT + cp13_level() + (job?.get_cyberpunk_role_attribute_points() || 0)

/datum/preferences/proc/set_character_role_point_pools(datum/mind/target, datum/job/job)
	target.professional_skill_points = max(0, PROFESSIONAL_SKILL_POINTS_DEFAULT + job.cyberpunk_role_professional_skill_points - target.get_character_skill_spent_points_by_kind(CHARACTER_SKILL_KIND_PROFESSIONAL))
	target.weapon_skill_points = max(0, WEAPON_SKILL_POINTS_DEFAULT + job.cyberpunk_role_weapon_skill_points - target.get_character_skill_spent_points_by_kind(CHARACTER_SKILL_KIND_WEAPON))
	target.level_points = max(0, get_character_role_attribute_balance(target, job))

/datum/preferences/proc/get_character_role_attribute_balance(datum/mind/target, datum/job/job)
	var/attribute_budget = get_character_role_attribute_budget(job)
	for(var/attribute_id in ATTRIBUTE_ALL)
		attribute_budget -= target.get_attribute_base_value(attribute_id)
	return attribute_budget

/datum/preferences/proc/get_character_role_attribute_minimum(datum/mind/target, attribute_id)
	var/minimum = max(ATTRIBUTE_MINIMUM, target.get_attribute_physical_perk_points(attribute_id))
	for(var/skill_type in target.character_skill_perks + target.character_skill_levels)
		var/datum/skill/skill = GetSkillRef(skill_type)
		if(skill?.attribute_id == attribute_id && skill.skill_kind != CHARACTER_SKILL_KIND_PHYSICAL)
			minimum = max(minimum, target.get_character_skill_spent_points(skill_type))
	return minimum

/// Copy the build the role inherits before any role-specific edits.
/datum/preferences/proc/get_character_role_baseline(datum/job/job)
	var/list/attributes = list()
	var/list/attribute_bonuses = job.get_cyberpunk_role_attribute_point_limits()
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/base_value = character_setup_attributes[attribute_id] || ATTRIBUTE_DEFAULT
		var/bonus = clamp(round(attribute_bonuses[attribute_id] || 0), 0, ATTRIBUTE_MAXIMUM - ATTRIBUTE_MINIMUM)
		attributes[attribute_id] = min(cp13_setup_max(), base_value + bonus)
	return list(
		"attributes" = attributes,
		"perks" = deep_copy_list(character_setup_perks),
		"skill_levels" = character_setup_skill_levels.Copy(),
	)

/// Reapply the player's allocation differences to the current biometric build.
/datum/preferences/proc/rebase_character_role_values(list/current, list/previous, list/selected)
	var/list/rebased = list()
	for(var/key in current | previous | selected)
		if(islist(current[key]) || islist(previous[key]) || islist(selected[key]))
			rebased[key] = rebase_character_role_values(current[key] || list(), previous[key] || list(), selected[key] || list())
		else
			rebased[key] = (current[key] || 0) + (selected[key] || 0) - (previous[key] || 0)
	return rebased

/// A biometric change can make a previously valid set of role edits exceed its limits.
/datum/preferences/proc/character_role_skills_fit(datum/mind/target, datum/job/job)
	if(target.get_character_skill_spent_points_by_kind(CHARACTER_SKILL_KIND_PROFESSIONAL) > PROFESSIONAL_SKILL_POINTS_DEFAULT + job.cyberpunk_role_professional_skill_points)
		return FALSE
	if(target.get_character_skill_spent_points_by_kind(CHARACTER_SKILL_KIND_WEAPON) > WEAPON_SKILL_POINTS_DEFAULT + job.cyberpunk_role_weapon_skill_points)
		return FALSE
	for(var/attribute_id in ATTRIBUTE_ALL)
		if(target.get_attribute_base_value(attribute_id) < get_character_role_attribute_minimum(target, attribute_id))
			return FALSE
	return TRUE

/// Reclaim excess attributes in older role allocations without lowering the requirements of chosen perks.
/datum/preferences/proc/apply_saved_character_role_allocation(datum/mind/target, datum/job/job, list/allocation)
	if(!allocation)
		return FALSE
	var/list/current_baseline = get_character_role_baseline(job)
	var/list/previous_baseline = allocation["baseline"]
	if(previous_baseline && !deep_compare_list(previous_baseline, current_baseline))
		var/list/rebased = rebase_character_role_values(current_baseline, previous_baseline, allocation - "baseline")
		apply_character_setup_to_mind(target, sanitize_character_role_allocation(rebased))
		if(!character_role_skills_fit(target, job))
			apply_character_setup_to_mind(target, allocation)
	else
		apply_character_setup_to_mind(target, allocation)
		if(!previous_baseline)
			allocation["baseline"] = current_baseline
	var/points_to_reclaim = -get_character_role_attribute_balance(target, job)
	if(points_to_reclaim <= 0)
		return TRUE

	var/list/default_role_bonuses = job.get_cyberpunk_role_attribute_point_limits()
	var/list/refund_order = list()
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/default_value = (character_setup_attributes[attribute_id] || ATTRIBUTE_DEFAULT) + (default_role_bonuses[attribute_id] || 0)
		if(target.get_attribute_base_value(attribute_id) > default_value)
			refund_order += attribute_id
	refund_order |= ATTRIBUTE_ALL
	for(var/attribute_id in refund_order)
		var/current_value = target.get_attribute_base_value(attribute_id)
		var/reclaimed = min(points_to_reclaim, current_value - get_character_role_attribute_minimum(target, attribute_id))
		if(reclaimed <= 0)
			continue
		target.set_attribute_value(attribute_id, current_value - reclaimed)
		points_to_reclaim -= reclaimed
		if(!points_to_reclaim)
			return TRUE
	return FALSE

/datum/preferences/proc/build_character_role_view(datum/job/job)
	var/datum/mind/cyberpunk_allocation_preview/view = new(null)
	var/list/setup = character_role_setups[job.title]
	if(!apply_saved_character_role_allocation(view, job, setup?["allocation"]))
		apply_character_setup_to_mind(view)
		apply_character_role_bonuses(view, job, setup || list())
	set_character_role_point_pools(view, job)
	return view

/datum/preferences/proc/capture_character_role_allocation(datum/mind/view)
	var/list/attributes = list()
	for(var/attribute_id in ATTRIBUTE_ALL)
		attributes[attribute_id] = view.get_attribute_base_value(attribute_id)
	var/list/perks = list()
	for(var/skill in view.character_skill_perks)
		var/list/ranks = view.character_skill_perks[skill]
		if(length(ranks))
			perks["[skill]"] = ranks.Copy()
	var/list/skill_levels = list()
	for(var/skill in view.character_skill_levels)
		if(view.character_skill_levels[skill] > 0)
			skill_levels["[skill]"] = view.character_skill_levels[skill]
	return list("attributes" = attributes, "perks" = perks, "skill_levels" = skill_levels)

/datum/preferences/proc/apply_character_role_setup_to_human(mob/living/carbon/human/target_human, datum/job/job)
	var/datum/mind/target = target_human?.mind
	if(!target || !job)
		return FALSE
	var/list/setup = character_role_setups[job.title] || list()
	var/list/allocation = setup["allocation"]
	if(allocation)
		if(!apply_saved_character_role_allocation(target, job, allocation))
			apply_character_setup_to_mind(target)
			apply_character_role_bonuses(target, job, setup)
		set_character_role_point_pools(target, job)
	else
		apply_character_role_bonuses(target, job, setup)
		if(job.cyberpunk_standalone_role)
			set_character_role_point_pools(target, job)

	if(is_character_role_newcomer(job))
		apply_character_role_custom_title(target_human, job.get_cyberpunk_newcomer_title(), update_job = FALSE)
	else if(job.cyberpunk_allow_custom_title)
		apply_character_role_custom_title(target_human, setup["custom_title"])
	return TRUE

/datum/preferences/proc/apply_character_role_bonuses(datum/mind/target, datum/job/job, list/setup)
	var/list/attribute_bonuses = job.get_cyberpunk_role_attribute_point_limits()
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/bonus = clamp(round(attribute_bonuses[attribute_id] || 0), 0, ATTRIBUTE_MAXIMUM - ATTRIBUTE_MINIMUM)
		if(bonus <= 0)
			continue
		var/current_value = target.get_attribute_base_value(attribute_id)
		var/new_value = min(cp13_setup_max(), current_value + bonus)
		target.set_attribute_value(attribute_id, new_value)
		var/applied_bonus = new_value - current_value
		if(applied_bonus > 0)
			target.applied_character_role_attributes[attribute_id] = applied_bonus

	var/list/perks = setup["perks"]
	var/remaining_professional_points = job.cyberpunk_role_professional_skill_points
	var/list/remaining_physical_points_by_attribute = job.get_cyberpunk_role_attribute_point_limits()
	if(islist(perks))
		for(var/skill_key in perks)
			var/skill_type = text2path(skill_key)
			if(!ispath(skill_type, /datum/skill))
				continue
			var/datum/skill/skill_datum = GetSkillRef(skill_type)
			if(!skill_datum || !skill_datum.uses_perks() || !(skill_datum.skill_kind in list(CHARACTER_SKILL_KIND_PHYSICAL, CHARACTER_SKILL_KIND_PROFESSIONAL)))
				continue
			var/list/skill_perks = perks[skill_key]
			if(!islist(skill_perks))
				continue
			for(var/perk_index in 1 to length(skill_datum.perks))
				var/remaining_role_points = 0
				switch(skill_datum.skill_kind)
					if(CHARACTER_SKILL_KIND_PHYSICAL)
						remaining_role_points = max(0, round(remaining_physical_points_by_attribute[skill_datum.attribute_id] || 0))
					if(CHARACTER_SKILL_KIND_PROFESSIONAL)
						remaining_role_points = remaining_professional_points
				if(remaining_role_points <= 0)
					break
				var/attribute_room = get_character_role_skill_attribute_room(target, skill_datum, skill_type)
				if(attribute_room <= 0)
					break
				var/bonus_rank = min(attribute_room, remaining_role_points, clamp(round(skill_perks["[perk_index]"] || 0), 0, skill_datum.max_perk_rank))
				if(bonus_rank <= 0)
					continue
				var/current_rank = target.get_character_perk_rank(skill_type, perk_index)
				var/new_rank = min(skill_datum.max_perk_rank, current_rank + bonus_rank)
				target.set_character_perk_rank(skill_type, perk_index, new_rank, TRUE, TRUE)
				var/applied_bonus = new_rank - current_rank
				var/list/applied_skill_perks = target.applied_character_role_perks[skill_key]
				if(!islist(applied_skill_perks))
					applied_skill_perks = list()
					target.applied_character_role_perks[skill_key] = applied_skill_perks
				applied_skill_perks["[perk_index]"] = applied_bonus
				switch(skill_datum.skill_kind)
					if(CHARACTER_SKILL_KIND_PHYSICAL)
						remaining_physical_points_by_attribute[skill_datum.attribute_id] = max(0, remaining_role_points - applied_bonus)
					if(CHARACTER_SKILL_KIND_PROFESSIONAL)
						remaining_professional_points -= applied_bonus

	var/list/skill_levels = setup["skill_levels"]
	var/remaining_weapon_points = job.cyberpunk_role_weapon_skill_points
	if(islist(skill_levels))
		for(var/skill_key in skill_levels)
			if(remaining_weapon_points <= 0)
				break
			var/skill_type = text2path(skill_key)
			if(!ispath(skill_type, /datum/skill))
				continue
			var/datum/skill/skill_datum = GetSkillRef(skill_type)
			if(!skill_datum || skill_datum.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
				continue
			var/attribute_room = get_character_role_skill_attribute_room(target, skill_datum, skill_type)
			if(attribute_room <= 0)
				continue
			var/bonus_level = min(attribute_room, remaining_weapon_points, clamp(round(skill_levels[skill_key] || 0), 0, skill_datum.max_character_level))
			if(bonus_level <= 0)
				continue
			var/current_level = target.get_character_skill_level(skill_type)
			var/new_level = min(skill_datum.max_character_level, current_level + bonus_level)
			target.set_character_skill_level(skill_type, new_level, TRUE)
			var/applied_bonus = new_level - current_level
			target.applied_character_role_skill_levels[skill_key] = applied_bonus
			remaining_weapon_points -= applied_bonus

/datum/preferences/proc/get_character_role_skill_attribute_room(datum/mind/target_mind, datum/skill/skill_datum, skill)
	if(!skill_datum?.attribute_id)
		return INFINITY
	var/effective_attribute_value = target_mind?.get_attribute_perk_point_limit(skill_datum.attribute_id) || ATTRIBUTE_DEFAULT
	var/current_points = skill_datum.skill_kind == CHARACTER_SKILL_KIND_PHYSICAL ? (target_mind?.get_attribute_physical_perk_points(skill_datum.attribute_id) || 0) : (target_mind?.get_character_skill_spent_points(skill) || 0)
	return max(0, effective_attribute_value - current_points)

/datum/preferences/proc/apply_character_role_custom_title(mob/living/carbon/human/target_human, custom_title, update_job = TRUE)
	custom_title = sanitize_role_custom_title(custom_title)
	if(!target_human || !custom_title)
		return FALSE

	if(update_job)
		target_human.job = custom_title

	var/obj/item/card/id/id_card = target_human.get_idcard(FALSE)
	if(istype(id_card))
		id_card.assignment = custom_title
		if(istype(id_card, /obj/item/card/id/advanced))
			var/obj/item/card/id/advanced/advanced_id = id_card
			advanced_id.trim_assignment_override = custom_title
		id_card.update_label()
		target_human.update_ID_card()

	var/obj/item/modular_computer/pda/pda = target_human.get_item_by_slot(ITEM_SLOT_BELT)
	if(pda && !istype(pda))
		pda = locate() in pda
	if(istype(pda))
		pda.imprint_id(target_human.real_name, custom_title)
		pda.UpdateDisplay()

	return TRUE

/datum/preferences/proc/sanitize_character_setup_attributes(value)
	var/list/input = sanitize_islist(value, list())
	var/list/output = list()
	for(var/attribute_id in ATTRIBUTE_ALL)
		output[attribute_id] = sanitize_integer(input[attribute_id], ATTRIBUTE_MINIMUM, ATTRIBUTE_MAXIMUM, ATTRIBUTE_DEFAULT)
	return output

/datum/preferences/proc/sanitize_character_setup_perks(value)
	var/list/input = sanitize_islist(value, list())
	var/list/output = list()
	for(var/skill_key in input)
		var/skill_type = text2path(skill_key)
		if(!ispath(skill_type, /datum/skill))
			continue
		var/datum/skill/skill_datum = GetSkillRef(skill_type)
		var/temporary_skill = FALSE
		if(isnull(skill_datum))
			skill_datum = new skill_type
			temporary_skill = TRUE
		if(!skill_datum || !skill_datum.uses_perks())
			if(temporary_skill)
				qdel(skill_datum)
			continue
		var/list/source_perks = sanitize_islist(input[skill_key], list())
		var/list/perks = list()
		for(var/perk_index in 1 to length(skill_datum.perks))
			var/rank = sanitize_integer(source_perks["[perk_index]"], 0, skill_datum.max_perk_rank, 0)
			if(rank > 0)
				perks["[perk_index]"] = rank
		if(length(perks))
			output[skill_key] = perks
		if(temporary_skill)
			qdel(skill_datum)
	return output

/datum/preferences/proc/sanitize_character_setup_skill_levels(value)
	var/list/input = sanitize_islist(value, list())
	var/list/output = list()
	for(var/skill_key in input)
		var/skill_type = text2path(skill_key)
		if(!ispath(skill_type, /datum/skill))
			continue
		var/datum/skill/skill_datum = GetSkillRef(skill_type)
		var/temporary_skill = FALSE
		if(isnull(skill_datum))
			skill_datum = new skill_type
			temporary_skill = TRUE
		if(!skill_datum || skill_datum.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
			if(temporary_skill)
				qdel(skill_datum)
			continue
		var/level = sanitize_integer(input[skill_key], CHARACTER_SKILL_LEVEL_NONE, skill_datum.max_character_level, CHARACTER_SKILL_LEVEL_NONE)
		if(level > CHARACTER_SKILL_LEVEL_NONE)
			output[skill_key] = level
		if(temporary_skill)
			qdel(skill_datum)
	return output

/datum/preferences/proc/sanitize_character_role_allocation(list/allocation)
	return list(
		"attributes" = sanitize_character_setup_attributes(allocation["attributes"]),
		"perks" = sanitize_character_setup_perks(allocation["perks"]),
		"skill_levels" = sanitize_character_setup_skill_levels(allocation["skill_levels"]),
	)

/datum/preferences/proc/sanitize_character_role_setups(value)
	var/list/input = sanitize_islist(value, list())
	var/list/output = list()
	for(var/job_title in input)
		var/list/source_setup = sanitize_islist(input[job_title], list())
		var/list/setup = list()
		var/list/allocation = source_setup["allocation"]
		if(islist(allocation) && islist(allocation["attributes"]))
			var/list/sanitized_allocation = sanitize_character_role_allocation(allocation)
			var/list/baseline = allocation["baseline"]
			if(islist(baseline) && islist(baseline["attributes"]))
				sanitized_allocation["baseline"] = sanitize_character_role_allocation(baseline)
			setup["allocation"] = sanitized_allocation
		if(source_setup["hide_newcomer"] == TRUE)
			setup["hide_newcomer"] = TRUE

		var/list/perks = sanitize_character_setup_perks(source_setup["perks"])
		if(length(perks))
			setup["perks"] = perks

		var/list/skill_levels = sanitize_character_setup_skill_levels(source_setup["skill_levels"])
		if(length(skill_levels))
			setup["skill_levels"] = skill_levels

		var/custom_title = sanitize_role_custom_title(source_setup["custom_title"])
		if(custom_title)
			setup["custom_title"] = custom_title

		if(length(setup))
			output[copytext_char("[job_title]", 1, MAX_NAME_LEN)] = setup
	return output

/datum/preferences/proc/sanitize_role_custom_title(value)
	if(!istext(value))
		return null
	var/sanitized_title = trim(strip_html(value, MAX_NAME_LEN))
	if(!sanitized_title)
		return null
	return sanitized_title

/datum/preferences/proc/switch_to_slot(new_slot)
	if(new_slot == default_slot) // sanity check, nothing to do here.
		return
	// SAFETY: `load_character` performs sanitization on the slot number
	if (!load_character(new_slot))
		tainted_character_profiles = TRUE
		randomise_appearance_prefs()
		save_character()

	for (var/datum/preference_middleware/preference_middleware as anything in middleware)
		preference_middleware.on_new_character(usr)

	character_preview_view?.update_body() // BANDASTATION EDIT - Pref Job Slots

/datum/preferences/proc/remove_current_slot()
	PRIVATE_PROC(TRUE)

	var/closest_slot
	for (var/other_slot in default_slot - 1 to 1 step -1)
		var/save_data = savefile.get_entry("character[other_slot]")
		if (!isnull(save_data))
			closest_slot = other_slot
			break

	if (isnull(closest_slot))
		for (var/other_slot in default_slot + 1 to max_save_slots)
			var/save_data = savefile.get_entry("character[other_slot]")
			if (!isnull(save_data))
				closest_slot = other_slot
				break

	if (isnull(closest_slot))
		stack_trace("remove_current_slot() being called when there are no slots to go to, the client should prevent this")
		return

	savefile.remove_entry("character[default_slot]")
	tainted_character_profiles = TRUE
	switch_to_slot(closest_slot)

/datum/preferences/proc/sanitize_be_special(list/input_be_special)
	var/list/output = list()

	for (var/role in input_be_special)
		if (role in get_all_antag_flags())
			output += role

	return output.len == input_be_special.len ? input_be_special : output

/proc/sanitize_keybindings(value)
	var/list/base_bindings = sanitize_islist(value,list())
	for(var/keybind_name in base_bindings)
		if (!(keybind_name in GLOB.keybindings_by_name))
			base_bindings -= keybind_name
	return base_bindings

#undef SAVEFILE_VERSION_MAX
#undef SAVEFILE_VERSION_MIN
#undef SAVE_DATA_NO_ERROR
#undef SAVE_DATA_EMPTY
#undef SAVE_DATA_OBSOLETE
#undef IS_DATA_OBSOLETE
#undef SHOULD_UPDATE_DATA
