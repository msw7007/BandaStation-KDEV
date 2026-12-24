/obj/item/bodypart/generate_icon_key()
	. = ..()

	if(!should_draw_greyscale && icon_static)
		. += "[icon_static]"

/datum/preference/body_modifications
	savefile_key = "body_modifications"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	priority = PREFERENCE_PRIORITY_LOADOUT
	can_randomize = FALSE
	should_update_preview = TRUE

/// The test map can offer current implant models without requiring a paid preset.
/datum/body_modification/proc/cp13_allowed_in_setup()
	if(!istype(src, /datum/body_modification/cybernetic_implant) || !cyberpunk_uses_city_comms())
		return TRUE
	return cp13_test_catalog_open() && listed_in_biometrics

/datum/preference/body_modifications/deserialize(input, datum/preferences/preferences)
	if(!islist(input))
		return list()

	var/list/result = list()
	var/list/modifications_by_slot = list()
	for(var/key, value in input)
		var/datum/body_modification/modification = GLOB.body_modifications[key]
		if(!istype(modification) || !modification.cp13_allowed_in_setup())
			continue
		if(!modification.preference_value_valid(value))
			continue

		var/slot_position = modification.get_slot_position()
		if(!isnull(slot_position))
			var/previous_key = modifications_by_slot[slot_position]
			if(previous_key)
				result -= previous_key
			modifications_by_slot[slot_position] = key
		result[key] = value

	return result

/datum/preference/body_modifications/create_default_value()
	return list()

/datum/preference/body_modifications/apply_to_human(mob/living/carbon/human/target, value)
	if(!istype(target))
		return

	if(!islist(value) || !length(value))
		return

	apply_body_modifications(target, value)

/datum/preference/body_modifications/is_valid(value, datum/preferences/preferences)
	if(!islist(value))
		return FALSE

	for(var/key in value)
		var/datum/body_modification/modification = GLOB.body_modifications[key]
		if(!istype(modification) || !modification.cp13_allowed_in_setup())
			return FALSE

		if(!modification.preference_value_valid(value[key]))
			return FALSE

	return TRUE

/datum/preference/body_modifications/proc/apply_body_modifications(mob/living/carbon/human/target, list/body_modifications)
	if(!istype(target) || !length(body_modifications))
		return

	// Chassis must be in place before the modules that require it are applied.
	for(var/key in body_modifications)
		var/datum/body_modification/bodypart_prosthesis/morpheus/chassis = GLOB.body_modifications[key]
		if(istype(chassis))
			chassis.apply_to_human(target, body_modifications[key])

	for(var/key in body_modifications)
		var/datum/body_modification/modification = GLOB.body_modifications[key]
		if(!istype(modification) || !modification.cp13_allowed_in_setup() || istype(modification, /datum/body_modification/bodypart_prosthesis/morpheus))
			continue

		modification.apply_to_human(target, body_modifications[key])
