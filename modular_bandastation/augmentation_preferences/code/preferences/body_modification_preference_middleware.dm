/datum/preference_middleware/body_modifications
	action_delegations = list(
		"apply_body_modification" = PROC_REF(apply_body_modification),
		"remove_body_modification" = PROC_REF(remove_body_modification),
		"set_body_modification_manufacturer" = PROC_REF(set_body_modification_manufacturer),
	)

/datum/preference_middleware/body_modifications/get_ui_data(mob/user)
	var/list/data = list()
	data["cp13_test_catalog"] = cp13_test_catalog_open()
	data["applied_body_modifications"] = get_applied_body_modifications()
	data["incompatible_body_modifications"] = get_incompatible_body_modifications(user)
	data["manufacturers"] = get_body_modification_manufacturers()
	data["selected_manufacturer"] = get_selected_manufacturers(user)
	return data

/datum/preference_middleware/body_modifications/get_constant_data(mob/user)
	var/list/data = list()
	for(var/body_modification_key in GLOB.body_modifications)
		var/datum/body_modification/body_modification = GLOB.body_modifications[body_modification_key]
		if(!body_modification.cp13_allowed_in_setup())
			continue
		var/datum/body_modification/cybernetic_implant/implant = body_modification
		data += list(
			list(
				"key" = body_modification.key,
				"name" = body_modification.name,
				"description" = body_modification.get_description(),
				"cost" = body_modification.cost,
				"buyback" = (istype(implant) && cp13_test_catalog_open()) ? cp13_catalog_buyback_prices(implant.implant_type) : null,
				"category" = body_modification.category,
				"body_part" = body_modification.body_part,
				"body_zone" = body_modification.body_zone,
				"slot_id" = body_modification.slot_id,
				"kind" = body_modification.modification_kind,
				"icon" = body_modification.icon,
				"icon_state" = body_modification.icon_state,
				"tier" = body_modification.tier,
				"grade" = body_modification.grade,
				"listed_in_biometrics" = body_modification.listed_in_biometrics,
				"pair_type" = body_modification.pair_type,
				"availability" = body_modification.availability,
				"locked_reason" = body_modification.locked_reason,
				"chromity_cost" = body_modification.chromity_cost,
			)
		)

	return data

/datum/preference_middleware/body_modifications/proc/get_body_modifications_copy()
	PRIVATE_PROC(TRUE)

	var/list/current = preferences.read_preference(/datum/preference/body_modifications)
	return islist(current) ? current.Copy() : list()

/datum/preference_middleware/body_modifications/proc/commit_body_modifications(list/new_value)
	PRIVATE_PROC(TRUE)

	var/datum/preference/preference = GLOB.preference_entries[/datum/preference/body_modifications]
	return istype(preference) ? preferences.update_preference(preference, new_value) : FALSE

/datum/preference_middleware/body_modifications/proc/get_applied_body_modifications()
	PRIVATE_PROC(TRUE)

	var/list/applied_body_modifications = preferences.read_preference(/datum/preference/body_modifications)
	var/list/modifications = list()
	for(var/body_modification_key in applied_body_modifications)
		modifications += body_modification_key

	return modifications

/datum/preference_middleware/body_modifications/proc/get_incompatible_body_modifications(mob/user)
	PRIVATE_PROC(TRUE)

	var/list/incompatible_body_modifications = list()
	var/list/applied = preferences.read_preference(/datum/preference/body_modifications)

	for(var/body_modification_key in GLOB.body_modifications)
		var/datum/body_modification/modification = GLOB.body_modifications[body_modification_key]
		if(!istype(modification))
			continue

		if(!LAZYLEN(modification.incompatible_body_modifications & applied))
			continue

		incompatible_body_modifications += body_modification_key

	return incompatible_body_modifications

/datum/preference_middleware/body_modifications/proc/get_body_modification_manufacturers()
	PRIVATE_PROC(TRUE)

	var/list/manufacturers_map = list()
	for(var/key in GLOB.body_modifications)
		var/datum/body_modification/modification = GLOB.body_modifications[key]
		var/list/manufacturers = modification.get_manufacturers()
		if(!length(manufacturers))
			continue

		manufacturers_map[key] = manufacturers

	return manufacturers_map

/datum/preference_middleware/body_modifications/proc/get_selected_manufacturers(mob/user)
	PRIVATE_PROC(TRUE)

	var/list/current_brands = list()
	var/list/player_modifications = preferences.read_preference(/datum/preference/body_modifications)

	for(var/key in GLOB.body_modifications)
		var/datum/body_modification/modification = GLOB.body_modifications[key]
		if(!length(modification.get_manufacturers()))
			continue

		current_brands[key] = player_modifications[key]?["selected_manufacturer"] || modification.get_default_manufacturer()

	return current_brands

/datum/preference_middleware/body_modifications/proc/apply_body_modification(list/params, mob/user)
	var/key = params["body_modification_key"]
	if(!key)
		return FALSE

	var/datum/body_modification/modification = GLOB.body_modifications[key]
	if(!istype(modification) || !modification.cp13_allowed_in_setup() || !modification.listed_in_biometrics || !modification.can_be_applied(user))
		return FALSE

	var/list/updated_preference = get_body_modifications_copy()
	if(!isnull(updated_preference[key]))
		return FALSE

	var/slot_position = modification.get_slot_position()
	if(!isnull(slot_position))
		for(var/current_key in updated_preference.Copy())
			var/datum/body_modification/current_modification = GLOB.body_modifications[current_key]
			if(current_modification?.get_slot_position() == slot_position)
				updated_preference -= current_key

	if(modification.ui_params_valid(params))
		updated_preference[key] = modification.handle_ui_params(params)
	else
		updated_preference[key] = modification.default_preference_value(params)

	return commit_body_modifications(updated_preference)

/datum/preference_middleware/body_modifications/proc/remove_body_modification(list/params, mob/user)
	var/body_modification_key = params["body_modification_key"]
	if(!body_modification_key)
		return FALSE

	var/list/body_modifications = get_body_modifications_copy()
	if(isnull(body_modifications[body_modification_key]))
		return FALSE

	body_modifications -= body_modification_key
	return commit_body_modifications(body_modifications)

/datum/preference_middleware/body_modifications/proc/set_body_modification_manufacturer(list/params, mob/user)
	var/key = params["body_modification_key"]
	if(!key)
		return FALSE

	var/list/updated_preference = get_body_modifications_copy()
	if(!islist(updated_preference[key]))
		return FALSE

	var/datum/body_modification/modification = GLOB.body_modifications[key]
	if(!istype(modification))
		return FALSE

	if(!modification.ui_params_valid(params))
		return FALSE

	updated_preference[key] = modification.handle_ui_params(params)
	return commit_body_modifications(updated_preference)
