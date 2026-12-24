/proc/generate_icon_with_head_accessory(datum/sprite_accessory/sprite_accessory, y_offset = 0)
	var/static/datum/universal_icon/head_icon
	if (isnull(head_icon))
		head_icon = uni_icon('icons/mob/human/bodyparts_greyscale.dmi', "human_head_m")
		head_icon.blend_color(skintone2hex("caucasian1"), ICON_MULTIPLY)

	var/datum/universal_icon/final_icon = head_icon.copy()
	if (!isnull(sprite_accessory) && sprite_accessory.icon_state != SPRITE_ACCESSORY_NONE)
		ASSERT(istype(sprite_accessory))

		var/datum/universal_icon/head_accessory_icon = uni_icon(sprite_accessory.icon, sprite_accessory.icon_state)
		if(y_offset)
			head_accessory_icon.shift(NORTH, y_offset)
		head_accessory_icon.blend_color(COLOR_DARK_BROWN, ICON_MULTIPLY)
		final_icon.blend_icon(head_accessory_icon, ICON_OVERLAY)

	final_icon.crop(10, 19, 22, 31)
	final_icon.scale(32, 32)

	return final_icon

/datum/preference/color/eye_color
	priority = PREFERENCE_PRIORITY_BODYPARTS
	savefile_key = "eye_color"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	relevant_head_flag = HEAD_EYECOLOR

/datum/preference/color/eye_color/apply_to_human(mob/living/carbon/human/target, value)
	target.eye_color_left = value
	target.eye_color_right = value

	var/obj/item/organ/eyes/eyes_organ = target.get_organ_by_type(/obj/item/organ/eyes)
	if (!eyes_organ || !istype(eyes_organ))
		return

	if (!initial(eyes_organ.eye_color_left))
		eyes_organ.eye_color_left = value

	if (!initial(eyes_organ.eye_color_right))
		eyes_organ.eye_color_right = value
	eyes_organ.refresh()

/datum/preference/color/eye_color/create_default_value()
	return random_eye_color()

/datum/preference/choiced/facial_hairstyle
	priority = PREFERENCE_PRORITY_LATE_BODY_TYPE
	savefile_key = "facial_style_name"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_FEATURES
	main_feature_name = "Лицевая растительность"
	should_generate_icons = TRUE
	relevant_head_flag = HEAD_FACIAL_HAIR

/datum/preference/choiced/facial_hairstyle/init_possible_values()
	return assoc_to_keys_features(SSaccessories.facial_hairstyles_list)

/datum/preference/choiced/facial_hairstyle/icon_for(value)
	return generate_icon_with_head_accessory(SSaccessories.facial_hairstyles_list[value])

/datum/preference/choiced/facial_hairstyle/apply_to_human(mob/living/carbon/human/target, value)
	target.set_facial_hairstyle(value, update = FALSE)

/datum/preference/choiced/facial_hairstyle/create_default_value()
	return /datum/sprite_accessory/facial_hair/shaved::name

/datum/preference/choiced/facial_hairstyle/create_informed_default_value(datum/preferences/preferences)
	var/gender = preferences.read_preference(/datum/preference/choiced/gender)
	var/species_type = preferences.read_preference(/datum/preference/choiced/species)
	var/datum/species/species_real = GLOB.species_prototypes[species_type]
	if(!gender || !species_real || !species_real.sexes)
		return ..()

	var/picked_beard = random_facial_hairstyle(gender)
	var/datum/sprite_accessory/beard_style = SSaccessories.facial_hairstyles_list[picked_beard]
	if(!beard_style || !beard_style.natural_spawn || beard_style.locked) // Invalid, go with god(bald)
		return ..()

	return picked_beard

/datum/preference/choiced/facial_hairstyle/compile_constant_data()
	var/list/data = ..()

	data[SUPPLEMENTAL_FEATURE_KEY] = /datum/preference/color/facial_hair_color::savefile_key

	return data

/datum/preference/color/facial_hair_color
	priority = PREFERENCE_PRORITY_LATE_BODY_TYPE // Need to happen after hair oclor is set so we can match by default
	savefile_key = "facial_hair_color"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_SUPPLEMENTAL_FEATURES
	relevant_head_flag = HEAD_FACIAL_HAIR

/datum/preference/color/facial_hair_color/apply_to_human(mob/living/carbon/human/target, value)
	target.set_facial_haircolor(value, update = FALSE)

/datum/preference/color/facial_hair_color/create_informed_default_value(datum/preferences/preferences)
	return preferences.read_preference(/datum/preference/color/hair_color) || random_hair_color()

/datum/preference/choiced/facial_hair_gradient
	priority = PREFERENCE_PRORITY_LATE_BODY_TYPE
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "facial_hair_gradient"
	relevant_head_flag = HEAD_FACIAL_HAIR
	can_randomize = FALSE

/datum/preference/choiced/facial_hair_gradient/init_possible_values()
	return assoc_to_keys_features(SSaccessories.facial_hair_gradients_list)

/datum/preference/choiced/facial_hair_gradient/apply_to_human(mob/living/carbon/human/target, value)
	target.set_facial_hair_gradient_style(new_style = value, update = FALSE)

/datum/preference/choiced/facial_hair_gradient/create_default_value()
	return /datum/sprite_accessory/gradient/none::name

/datum/preference/color/facial_hair_gradient
	priority = PREFERENCE_PRORITY_LATE_BODY_TYPE
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "facial_hair_gradient_color"
	relevant_head_flag = HEAD_FACIAL_HAIR

/datum/preference/color/facial_hair_gradient/apply_to_human(mob/living/carbon/human/target, value)
	target.set_facial_hair_gradient_color(new_color = value, update = FALSE)

/datum/preference/color/facial_hair_gradient/is_accessible(datum/preferences/preferences)
	if (!..(preferences))
		return FALSE
	return preferences.read_preference(/datum/preference/choiced/facial_hair_gradient) != /datum/sprite_accessory/gradient/none::name

/datum/preference/color/hair_color
	priority = PREFERENCE_PRIORITY_BODY_TYPE
	savefile_key = "hair_color"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_SUPPLEMENTAL_FEATURES
	relevant_head_flag = HEAD_HAIR

/datum/preference/color/hair_color/has_relevant_feature(datum/preferences/preferences)
	return ..() || (/datum/quirk/item_quirk/bald::name in preferences.all_quirks)

/datum/preference/color/hair_color/apply_to_human(mob/living/carbon/human/target, value)
	target.set_haircolor(value, update = FALSE)

/datum/preference/color/hair_color/create_informed_default_value(datum/preferences/preferences)
	return random_hair_color()

/datum/preference/choiced/hairstyle
	priority = PREFERENCE_PRIORITY_BODY_TYPE // Happens after gender so we can picka hairstyle based on that
	savefile_key = "hairstyle_name"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_FEATURES
	main_feature_name = "Прическа"
	should_generate_icons = TRUE
	relevant_head_flag = HEAD_HAIR

/datum/preference/choiced/hairstyle/has_relevant_feature(datum/preferences/preferences)
	return ..() || (/datum/quirk/item_quirk/bald::name in preferences.all_quirks)

/datum/preference/choiced/hairstyle/init_possible_values()
	cyberpunk_ensure_custom_hair_accessory()
	return assoc_to_keys_features(SSaccessories.hairstyles_list)

/datum/preference/choiced/hairstyle/deserialize(input, datum/preferences/preferences)
	cyberpunk_ensure_custom_hair_accessory()
	if(preferences)
		cyberpunk_register_custom_hair_designs(preferences.cyberpunk_read_custom_hair_designs())
	if(istext(input) && findtext(input, "Custom:") == 1)
		input = "Custom Hair"
	return ..()

/datum/preference/choiced/hairstyle/icon_for(value)
	if(value == "Custom Hair")
		return uni_icon('icons/obj/art/artstuff.dmi', "palette")
	var/datum/sprite_accessory/hair/hairstyle = SSaccessories.hairstyles_list[value]
	return generate_icon_with_head_accessory(hairstyle, hairstyle?.y_offset)

/datum/preference/choiced/hairstyle/apply_to_human(mob/living/carbon/human/target, value)
	target.set_hairstyle(value, update = FALSE)

/datum/preference/choiced/hairstyle/create_default_value()
	return /datum/sprite_accessory/hair/bald::name

/datum/preference/choiced/hairstyle/create_informed_default_value(datum/preferences/preferences)
	var/gender = preferences.read_preference(/datum/preference/choiced/gender)
	var/species_type = preferences.read_preference(/datum/preference/choiced/species)
	var/datum/species/species_real = GLOB.species_prototypes[species_type]
	if(!gender || !species_real || !species_real.sexes)
		return ..()

	var/picked_hair = cyberpunk_uses_city_comms() ? pick(cp13_basic_hair()) : random_hairstyle(gender)
	var/datum/sprite_accessory/hair_style = SSaccessories.hairstyles_list[picked_hair]
	if(!hair_style || !hair_style.natural_spawn || hair_style.locked) // Invalid, go with god(bald)
		return ..()

	return picked_hair

/datum/preference/choiced/hairstyle/compile_constant_data()
	var/list/data = ..()

	data[SUPPLEMENTAL_FEATURE_KEY] = /datum/preference/color/hair_color::savefile_key

	return data

/datum/preference/choiced/hair_gradient
	priority = PREFERENCE_PRIORITY_BODY_TYPE
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "hair_gradient"
	relevant_head_flag = HEAD_HAIR
	can_randomize = FALSE

/datum/preference/choiced/hair_gradient/init_possible_values()
	return assoc_to_keys_features(SSaccessories.hair_gradients_list)

/datum/preference/choiced/hair_gradient/apply_to_human(mob/living/carbon/human/target, value)
	target.set_hair_gradient_style(new_style = value, update = FALSE)

/datum/preference/choiced/hair_gradient/create_default_value()
	return /datum/sprite_accessory/gradient/none::name

/datum/preference/color/hair_gradient
	priority = PREFERENCE_PRIORITY_BODY_TYPE
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "hair_gradient_color"
	relevant_head_flag = HEAD_HAIR

/datum/preference/color/hair_gradient/apply_to_human(mob/living/carbon/human/target, value)
	target.set_hair_gradient_color(new_color = value, update = FALSE)

/datum/preference/color/hair_gradient/is_accessible(datum/preferences/preferences)
	if (!..(preferences))
		return FALSE
	return preferences.read_preference(/datum/preference/choiced/hair_gradient) != /datum/sprite_accessory/gradient/none::name

/datum/preference/choiced/species_feature/human_tattoo
	abstract_type = /datum/preference/choiced/species_feature/human_tattoo
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_FEATURES
	can_randomize = FALSE
	randomize_by_default = FALSE

/datum/preference/choiced/species_feature/human_tattoo/create_default_value()
	return SPRITE_ACCESSORY_NONE

/datum/preference/choiced/species_feature/human_tattoo/compile_constant_data()
	var/list/data = ..()
	data[CHOICED_PREFERENCE_DISPLAY_NAMES] = list(
		SPRITE_ACCESSORY_NONE = "Нет",
		"Circuit Tattoo" = "Микросхема",
		"Tribal Tattoo" = "Шипы",
		"Torso Tattoo" = "Контур",
		"Custom Tattoo" = "Авторская татуировка",
	)
	data[SUPPLEMENTAL_FEATURE_KEY] = /datum/preference/color/human_tattoo_color::savefile_key
	return data

/datum/preference/choiced/species_feature/human_tattoo/head_1
	savefile_key = "feature_human_tattoo_head_1"
	main_feature_name = "Tattoo: Head 1"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/head_1

/datum/preference/choiced/species_feature/human_tattoo/head_2
	savefile_key = "feature_human_tattoo_head_2"
	main_feature_name = "Tattoo: Head 2"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/head_2

/datum/preference/choiced/species_feature/human_tattoo/chest_1
	savefile_key = "feature_human_tattoo_chest_1"
	main_feature_name = "Tattoo: Torso 1"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/chest_1

/datum/preference/choiced/species_feature/human_tattoo/chest_2
	savefile_key = "feature_human_tattoo_chest_2"
	main_feature_name = "Tattoo: Torso 2"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/chest_2

/datum/preference/choiced/species_feature/human_tattoo/l_arm_1
	savefile_key = "feature_human_tattoo_l_arm_1"
	main_feature_name = "Tattoo: Left Arm 1"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/l_arm_1

/datum/preference/choiced/species_feature/human_tattoo/l_arm_2
	savefile_key = "feature_human_tattoo_l_arm_2"
	main_feature_name = "Tattoo: Left Arm 2"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/l_arm_2

/datum/preference/choiced/species_feature/human_tattoo/r_arm_1
	savefile_key = "feature_human_tattoo_r_arm_1"
	main_feature_name = "Tattoo: Right Arm 1"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/r_arm_1

/datum/preference/choiced/species_feature/human_tattoo/r_arm_2
	savefile_key = "feature_human_tattoo_r_arm_2"
	main_feature_name = "Tattoo: Right Arm 2"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/r_arm_2

/datum/preference/choiced/species_feature/human_tattoo/l_leg_1
	savefile_key = "feature_human_tattoo_l_leg_1"
	main_feature_name = "Tattoo: Left Leg 1"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/l_leg_1

/datum/preference/choiced/species_feature/human_tattoo/l_leg_2
	savefile_key = "feature_human_tattoo_l_leg_2"
	main_feature_name = "Tattoo: Left Leg 2"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/l_leg_2

/datum/preference/choiced/species_feature/human_tattoo/r_leg_1
	savefile_key = "feature_human_tattoo_r_leg_1"
	main_feature_name = "Tattoo: Right Leg 1"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/r_leg_1

/datum/preference/choiced/species_feature/human_tattoo/r_leg_2
	savefile_key = "feature_human_tattoo_r_leg_2"
	main_feature_name = "Tattoo: Right Leg 2"
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/r_leg_2

/datum/preference/color/human_tattoo_color
	randomize_by_default = FALSE
	savefile_key = "human_tattoo_color"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_SUPPLEMENTAL_FEATURES
	relevant_body_markings = /datum/bodypart_overlay/simple/body_marking/human_tattoo/chest_1

/datum/preference/color/human_tattoo_color/create_default_value()
	return COLOR_ALMOST_BLACK

/datum/preference/color/human_tattoo_color/apply_to_human(mob/living/carbon/human/target, value)
	target.dna.features[FEATURE_HUMAN_TATTOO_COLOR] = value

/datum/preference/color/human_tattoo_color/is_accessible(datum/preferences/preferences)
	return ..()

/// Keep a copy of the old choices. Six identical default circuits were generated even
/// for characters who never opened the tattoo tab.
/proc/cp13_upgrade_tattoo_layers(list/save_data)
	if(!islist(save_data) || save_data["cp13_legacy_tattoos"])
		return
	var/list/backup = list()
	for(var/zone in cp13_tattoo_zones())
		var/prefix = "feature_human_tattoo_[zone]_"
		if(!("[prefix]3" in save_data) && !("[prefix]4" in save_data) && !("[prefix]5" in save_data) && !("[prefix]6" in save_data))
			continue
		var/list/selected = list()
		var/all_defaults = TRUE
		for(var/index in 1 to 6)
			var/key = "[prefix][index]"
			var/choice = save_data[key]
			backup[key] = choice
			if(choice != "Circuit Tattoo")
				all_defaults = FALSE
			if(choice in list("Circuit Tattoo", "Tribal Tattoo", "Torso Tattoo"))
				selected += choice
		for(var/index in 1 to 2)
			save_data["[prefix][index]"] = !all_defaults && index <= length(selected) ? selected[index] : SPRITE_ACCESSORY_NONE
	if(length(backup))
		save_data["cp13_legacy_tattoos"] = backup

/// Custom ink is stored on the character, one drawing per body zone and layer.
/datum/preference/cyberpunk_tattoo_designs
	savefile_key = "cyberpunk_tattoo_designs"
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	priority = PREFERENCE_PRIORITY_PRE_SPECIES
	can_randomize = FALSE

/datum/preference/cyberpunk_tattoo_designs/create_default_value()
	return list()

/datum/preference/cyberpunk_tattoo_designs/is_valid(value, datum/preferences/preferences)
	return islist(value)

/datum/preference/cyberpunk_tattoo_designs/should_show_on_page(preference_tab)
	return FALSE

/datum/preference/cyberpunk_tattoo_designs/deserialize(input, datum/preferences/preferences)
	var/list/designs = list()
	if(!islist(input))
		return designs
	for(var/zone in cp13_tattoo_zones())
		for(var/index in 1 to 2)
			var/key = "human_tattoo_[zone]_[index]"
			if(!islist(input[key]))
				continue
			var/list/ink = cp13_tattoo_pixels(input[key], zone)
			if(length(ink))
				designs[key] = ink
	return designs

/datum/preference/cyberpunk_tattoo_designs/apply_to_human(mob/living/carbon/human/target, value)
	target.cp13_tattoo_designs = value

/mob/living/carbon/human/var/list/cp13_tattoo_designs

/proc/cp13_tattoo_zones()
	var/static/list/zones = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	return zones

/proc/cp13_tattoo_directions()
	var/static/list/facings = list("south" = SOUTH, "north" = NORTH, "east" = EAST, "west" = WEST)
	return facings

/// Accept only visible skin pixels. On profile load keep pixels valid on either physique.
/proc/cp13_tattoo_pixels(list/input, zone, build)
	if(!islist(input) || !istext(zone) || !(zone in cp13_tattoo_zones()))
		return null
	var/list/facings = cp13_tattoo_directions()
	var/list/output = list()
	var/static/regex/valid_pixel = regex("^\[0-9\]{1,4}:#\[0-9a-fA-F\]{6}$")
	for(var/side in facings)
		var/payload = input[side]
		if(isnull(payload) || payload == "")
			continue
		if(!istext(payload) || length(payload) > 2048)
			return null
		var/icon/mask = cp13_tattoo_mask(zone, build || "m", facings[side])
		var/icon/other = !build ? cp13_tattoo_mask(zone, "f", facings[side]) : null
		var/list/pixels = list()
		for(var/entry in splittext(payload, ";"))
			if(!valid_pixel.Find(entry))
				return null
			var/index = text2num(copytext(entry, 1, findtext(entry, ":")))
			if(index >= 1024)
				return null
			var/x = index % 32 + 1
			var/y = 32 - round(index / 32)
			if(cp13_tattoo_skin_pixel(mask, x, y) || cp13_tattoo_skin_pixel(other, x, y))
				pixels += entry
		if(length(pixels))
			output[side] = pixels.Join(";")
	return output

/datum/preference/choiced/species_feature/human_tattoo/init_possible_values()
	return ..() + "Custom Tattoo"

/datum/preference/choiced/species_feature/human_tattoo/apply_to_human(mob/living/carbon/human/target, value)
	if(value == "Custom Tattoo")
		var/list/ink = target.cp13_tattoo_designs?[feature_key]
		if(!length(ink))
			value = SPRITE_ACCESSORY_NONE
	..(target, value)

/proc/cp13_basic_hair()
	var/static/list/styles = list(
		/datum/sprite_accessory/hair/bald::name,
		/datum/sprite_accessory/hair/short::name,
		/datum/sprite_accessory/hair/long::name,
		/datum/sprite_accessory/hair/bob::name,
		/datum/sprite_accessory/hair/messy::name,
		/datum/sprite_accessory/hair/shortbraid::name,
	)
	return styles
