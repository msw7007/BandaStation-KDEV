/// For body markings applied on the species, which need some extra code
/datum/bodypart_overlay/simple/body_marking
	layers = EXTERNAL_ADJACENT
	offset_location = ENTIRE_BODY
	/// Listen to the gendercode, if the limb is bimorphic
	var/use_gender = FALSE
	/// Which dna feature key to draw from
	var/dna_feature_key

	/// BANDASTATION ADDITION START - Species
	/// Which dna color feature use to color the markings
	var/dna_color_feature_key
	/// BANDASTATION ADDITION START - Species

	/// Which bodyparts do we apply ourselves to?
	var/list/applies_to = list(
		/obj/item/bodypart/arm/left,
		/obj/item/bodypart/arm/right,
		/obj/item/bodypart/chest,
		/obj/item/bodypart/head,
		/obj/item/bodypart/leg/left,
		/obj/item/bodypart/leg/right,
	)

/// Get the accessory list from SSaccessories. Used in species.dm to get the right sprite
/datum/bodypart_overlay/simple/body_marking/proc/get_accessory(name)
	CRASH("get_accessories() not overriden on [type] !")

/datum/bodypart_overlay/simple/body_marking/set_appearance(name, set_color)
	var/datum/sprite_accessory/accessory = get_accessory(name)
	if(isnull(accessory))
		return

	icon = accessory.icon
	icon_state = accessory.icon_state
	use_gender = accessory.gender_specific
	draw_color = accessory.color_src ? set_color : null

/datum/bodypart_overlay/simple/body_marking/icon_render_key(obj/item/bodypart/limb)
	. = ..()
	. += use_gender
	. += draw_color

/datum/bodypart_overlay/simple/body_marking/can_draw_on_bodypart(obj/item/bodypart/bodypart_owner, mob/living/carbon/owner)
	return ..() && icon_state != SPRITE_ACCESSORY_NONE

/datum/bodypart_overlay/simple/body_marking/get_image(layer, obj/item/bodypart/limb)
	var/gender_string = (use_gender && limb.is_dimorphic) ? (limb.gender == MALE ? MALE : FEMALE + "_") : "" //we only got male and female sprites
	return mutable_appearance(icon, gender_string + icon_state + "_" + limb.body_zone, layer = layer)

/datum/bodypart_overlay/simple/body_marking/get_accessory(name)
	return SSaccessories.feature_list[dna_feature_key][name]

/datum/bodypart_overlay/simple/body_marking/moth
	dna_feature_key = FEATURE_MOTH_MARKINGS

/datum/bodypart_overlay/simple/body_marking/lizard
	dna_feature_key = FEATURE_LIZARD_MARKINGS
	applies_to = list(/obj/item/bodypart/chest)

/datum/bodypart_overlay/simple/body_marking/human_tattoo
	dna_color_feature_key = FEATURE_HUMAN_TATTOO_COLOR
	blocks_emissive = EMISSIVE_BLOCK_NONE
	var/tattoo_layer = 1
	var/list/custom_pixels
	var/custom_key

/// Body icons use lower-left coordinates, while the design grid counts from the top left.
/proc/cp13_tattoo_mask(zone, build, facing)
	RETURN_TYPE(/icon)
	var/state = "human_[zone]"
	if(zone == BODY_ZONE_HEAD || zone == BODY_ZONE_CHEST)
		state += build == "f" ? "_f" : "_m"
	var/static/list/masks = list()
	var/key = "[state]-[facing]"
	if(!masks[key])
		masks[key] = icon(DEFAULT_BODYPART_ICON_ORGANIC, state, facing, 1)
	return masks[key]

/// GetPixel can also return an RGBA value with zero alpha.
/proc/cp13_tattoo_skin_pixel(icon/mask, x, y)
	var/pixel = mask?.GetPixel(x, y)
	return pixel && copytext(pixel, 8, 10) != "00"

/// Compact hand-drawn patterns. The far arm has a transparent frame in profile.
/proc/cp13_tattoo_preset(pattern, zone, build)
	RETURN_TYPE(/icon)
	var/static/list/cache = list()
	var/key = "[pattern]-[zone]-[build]"
	if(cache[key])
		return cache[key]
	var/static/list/patterns = list(
		"circuit" = list("head" = list("..#", "##.", ".#."), "chest" = list("#.....#", ".#...#.", "..###..", "..#.#..", "..###..", "...#...", "...###.", ".....#."), "limb" = list("#..", "##.", ".#.", ".##")),
		"tribal" = list("head" = list("#.#", ".#.", "#.."), "chest" = list("#.....#", "##...##", ".##.##.", "#.###.#", ".#.#.#.", "...#...", "..#.#..", "...#..."), "limb" = list("#.#", ".#.", "#.#", ".#.")),
		"contour" = list("head" = list("##.", "#.#", ".#."), "chest" = list("..###..", ".#...#.", "#..#..#", "#.#.#.#", "#..#..#", ".#...#.", "..###..", "...#..."), "limb" = list("###", "#..", "..#", "###")),
	)
	var/shape = zone == BODY_ZONE_HEAD || zone == BODY_ZONE_CHEST ? zone : "limb"
	var/list/rows = patterns[pattern][shape]
	var/icon/sheet = icon()
	for(var/facing in GLOB.cardinals)
		var/icon/mask = cp13_tattoo_mask(zone, build, facing)
		var/icon/frame = icon('icons/effects/effects.dmi', "nothing")
		var/x
		var/y
		switch(zone)
			if(BODY_ZONE_HEAD)
				x = facing == WEST ? 17 : 13
				y = 26
			if(BODY_ZONE_CHEST)
				x = facing == WEST ? 14 : 13
				y = 21
			if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)
				if(facing == EAST || facing == WEST)
					x = facing == EAST ? 13 : 18
					y = 18
				else
					x = (zone == BODY_ZONE_L_ARM) == (facing == SOUTH) ? 21 : 9
					y = 19
			if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
				if(facing == EAST || facing == WEST)
					x = 15
				else
					x = (zone == BODY_ZONE_L_LEG) == (facing == SOUTH) ? 17 : 13
				y = 8
		for(var/row in rows)
			for(var/column in 1 to length(row))
				var/px = x + column - 1
				if(row[column] == "#" && cp13_tattoo_skin_pixel(mask, px, y))
					DrawPixel(frame, COLOR_WHITE, px, y)
			y--
		sheet.Insert(frame, "ink", facing, 1)
	cache[key] = sheet
	return sheet

/datum/bodypart_overlay/simple/body_marking/human_tattoo/set_appearance(name, set_color)
	if(name == "Custom Tattoo")
		icon_state = "custom"
		draw_color = null
		return
	custom_pixels = null
	custom_key = null
	if(!name || name == SPRITE_ACCESSORY_NONE || !get_accessory(name))
		icon_state = SPRITE_ACCESSORY_NONE
		draw_color = null
		return
	..(name, sanitize_hexcolor(set_color, default = COLOR_ALMOST_BLACK))

/// Keep the artwork on a detached limb. Only recompute the cache key after an edit.
/datum/bodypart_overlay/simple/body_marking/human_tattoo/proc/update_custom_pixels(obj/item/bodypart/limb)
	var/mob/living/carbon/human/person = limb.owner
	if(!istype(person))
		return
	var/list/ink = person.cp13_tattoo_designs?[dna_feature_key]
	if(ink != custom_pixels)
		custom_pixels = ink
		custom_key = ink ? md5(json_encode(ink)) : null

/datum/bodypart_overlay/simple/body_marking/human_tattoo/can_draw_on_bodypart(obj/item/bodypart/bodypart_owner, mob/living/carbon/owner)
	if(!..() || !icon_state || !IS_ORGANIC_LIMB(bodypart_owner))
		return FALSE
	if(icon_state == "custom")
		update_custom_pixels(bodypart_owner)
		return !!custom_key
	return TRUE

/datum/bodypart_overlay/simple/body_marking/human_tattoo/icon_render_key(obj/item/bodypart/limb)
	. = ..()
	. += dna_feature_key
	if(icon_state == "custom")
		update_custom_pixels(limb)
		. += custom_key

/datum/bodypart_overlay/simple/body_marking/human_tattoo/get_image(layer, obj/item/bodypart/limb)
	var/icon/ink
	if(icon_state == "custom")
		var/list/pixels = cp13_tattoo_pixels(custom_pixels, limb.body_zone, limb.limb_gender)
		if(!length(pixels))
			return mutable_appearance('icons/effects/effects.dmi', "nothing")
		ink = cyberpunk_bake_directional_pixel_icon(pixels, null, "ink")
	else
		ink = cp13_tattoo_preset(icon_state, limb.body_zone, limb.limb_gender)
	// The CP13 limb renderer passes a layer flag. Place ink above skin but under clothing.
	return mutable_appearance(ink, "ink", layer = -BODY_ADJ_LAYER + tattoo_layer * 0.001)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/head_1
	dna_feature_key = FEATURE_HUMAN_TATTOO_HEAD_1
	tattoo_layer = 1
	applies_to = list(/obj/item/bodypart/head)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/head_2
	dna_feature_key = FEATURE_HUMAN_TATTOO_HEAD_2
	tattoo_layer = 2
	applies_to = list(/obj/item/bodypart/head)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/chest_1
	dna_feature_key = FEATURE_HUMAN_TATTOO_CHEST_1
	tattoo_layer = 1
	applies_to = list(/obj/item/bodypart/chest)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/chest_2
	dna_feature_key = FEATURE_HUMAN_TATTOO_CHEST_2
	tattoo_layer = 2
	applies_to = list(/obj/item/bodypart/chest)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/l_arm_1
	dna_feature_key = FEATURE_HUMAN_TATTOO_L_ARM_1
	tattoo_layer = 1
	applies_to = list(/obj/item/bodypart/arm/left)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/l_arm_2
	dna_feature_key = FEATURE_HUMAN_TATTOO_L_ARM_2
	tattoo_layer = 2
	applies_to = list(/obj/item/bodypart/arm/left)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/r_arm_1
	dna_feature_key = FEATURE_HUMAN_TATTOO_R_ARM_1
	tattoo_layer = 1
	applies_to = list(/obj/item/bodypart/arm/right)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/r_arm_2
	dna_feature_key = FEATURE_HUMAN_TATTOO_R_ARM_2
	tattoo_layer = 2
	applies_to = list(/obj/item/bodypart/arm/right)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/l_leg_1
	dna_feature_key = FEATURE_HUMAN_TATTOO_L_LEG_1
	tattoo_layer = 1
	applies_to = list(/obj/item/bodypart/leg/left)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/l_leg_2
	dna_feature_key = FEATURE_HUMAN_TATTOO_L_LEG_2
	tattoo_layer = 2
	applies_to = list(/obj/item/bodypart/leg/left)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/r_leg_1
	dna_feature_key = FEATURE_HUMAN_TATTOO_R_LEG_1
	tattoo_layer = 1
	applies_to = list(/obj/item/bodypart/leg/right)

/datum/bodypart_overlay/simple/body_marking/human_tattoo/r_leg_2
	dna_feature_key = FEATURE_HUMAN_TATTOO_R_LEG_2
	tattoo_layer = 2
	applies_to = list(/obj/item/bodypart/leg/right)
