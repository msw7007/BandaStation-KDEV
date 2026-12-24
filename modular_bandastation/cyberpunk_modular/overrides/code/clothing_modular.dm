/obj/item/clothing
	/// Cyberpunk build: modular clothing can persist visual/material identity through wardrobe storage.
	var/list/cyberpunk_custom_design_data
	/// Explicit opt-in for modular clothing. Greyscale clothing is treated as modular by proc fallback.
	var/cyberpunk_modular_clothing = FALSE
	/// In-game base icons, after the map preview icons have been replaced.
	var/cyberpunk_base_item_icon
	var/cyberpunk_base_worn_icon
	/// Original item icon state used as the design base when runtime custom icons replace icon_state.
	var/cyberpunk_base_icon_state
	/// Original worn icon state used as the design base when runtime custom icons replace worn_icon_state.
	var/cyberpunk_base_worn_icon_state

/obj/item/clothing/proc/cyberpunk_is_modular_clothing()
	return cyberpunk_modular_clothing || greyscale_config || greyscale_config_worn || greyscale_colors

/// Mirrors the human renderer's slot defaults for garments without a worn icon override.
/obj/item/clothing/proc/cyberpunk_get_design_worn_file()
	if(worn_icon)
		return worn_icon
	var/static/list/worn_files = list(
		"[ITEM_SLOT_OCLOTHING]" = DEFAULT_SUIT_FILE,
		"[ITEM_SLOT_PANTS]" = DEFAULT_UNIFORM_FILE,
		"[ITEM_SLOT_ICLOTHING]" = 'icons/mob/clothing/under/default.dmi',
		"[ITEM_SLOT_HEAD]" = 'icons/mob/clothing/head/default.dmi',
		"[ITEM_SLOT_MASK]" = 'icons/mob/clothing/mask.dmi',
		"[ITEM_SLOT_FEET]" = DEFAULT_SHOES_FILE,
		"[ITEM_SLOT_GLOVES]" = 'icons/mob/clothing/hands.dmi',
		"[ITEM_SLOT_NECK]" = 'icons/mob/clothing/neck.dmi',
		"[ITEM_SLOT_EYES]" = 'icons/mob/clothing/eyes.dmi',
		"[ITEM_SLOT_EARS]" = 'icons/mob/clothing/ears.dmi',
		"[ITEM_SLOT_BACK]" = 'icons/mob/clothing/back.dmi',
		"[ITEM_SLOT_BELT]" = 'icons/mob/clothing/belt.dmi',
	)
	for(var/slot in worn_files)
		if(slot_flags & text2num(slot))
			return worn_files[slot]
	return icon

/obj/item/clothing/cyberpunk_underwear
	name = "underwear"
	desc = "A lightweight wearable underlayer."
	icon = 'icons/mob/clothing/underwear.dmi'
	w_class = WEIGHT_CLASS_TINY
	body_parts_covered = NONE
	can_be_bloody = FALSE
	cyberpunk_modular_clothing = TRUE
	var/accessory_name = "Nude"
	var/accessory_color

/obj/item/clothing/cyberpunk_underwear/proc/get_accessory()
	return null

/obj/item/clothing/cyberpunk_underwear/proc/set_accessory(accessory_value, color_value)
	accessory_name = accessory_value || "Nude"
	accessory_color = color_value
	var/datum/sprite_accessory/clothing/accessory = get_accessory()
	if(accessory)
		name = accessory.name
		icon_state = accessory.icon_state
		worn_icon_state = accessory.icon_state
		color = accessory.use_static ? null : accessory_color
	else
		name = initial(name)
		icon_state = null
		worn_icon_state = null
		color = null
	update_appearance()

/obj/item/clothing/cyberpunk_underwear/proc/make_underwear_appearance(mob/living/carbon/human/wearer)
	var/datum/sprite_accessory/clothing/accessory = get_accessory()
	if(!accessory)
		return null
	var/mutable_appearance/layer_icon = accessory.make_appearance(accessory_color, wearer.physique, wearer.bodyshape)
	if(layer_icon && cp13_fabric_color)
		layer_icon.color = color
	return layer_icon

/obj/item/clothing/cyberpunk_underwear/undershirt
	name = "undershirt"
	slot_flags = ITEM_SLOT_UNDERSHIRT

/obj/item/clothing/cyberpunk_underwear/undershirt/get_accessory()
	return SSaccessories.undershirt_list[accessory_name]

/obj/item/clothing/cyberpunk_underwear/underwear
	name = "underwear"
	slot_flags = ITEM_SLOT_UNDERWEAR

/obj/item/clothing/cyberpunk_underwear/underwear/get_accessory()
	return SSaccessories.underwear_list[accessory_name]

/obj/item/clothing/cyberpunk_underwear/tights
	name = "tights"
	slot_flags = ITEM_SLOT_TIGHTS

/obj/item/clothing/cyberpunk_underwear/tights/get_accessory()
	return SSaccessories.socks_list[accessory_name]

/obj/item/clothing/proc/cyberpunk_capture_wardrobe_design()
	var/list/design = list(
		"id" = "[world.realtime]-[rand(1000, 9999)]",
		"name" = name,
		"kind" = "clothing",
		"type_path" = "[type]",
		"icon_state" = cyberpunk_base_icon_state || icon_state,
		"worn_icon_state" = cyberpunk_base_worn_icon_state || worn_icon_state || cyberpunk_base_icon_state || icon_state,
		"greyscale_colors" = greyscale_colors,
		"material_signature" = cyberpunk_material_signature(),
		"directions" = list(
			"north" = "",
			"south" = "",
			"east" = "",
			"west" = "",
		),
		"item_icon" = "",
	)
	if(islist(cyberpunk_custom_design_data))
		for(var/key in cyberpunk_custom_design_data)
			design[key] = cyberpunk_custom_design_data[key]
		design["type_path"] ||= "[type]"
		design["name"] ||= name
		design["kind"] = "clothing"
	design["fabric_color"] = cp13_fabric_color
	return cyberpunk_sanitize_visual_design_record(design)

/obj/item/clothing/proc/cyberpunk_apply_design(list/design)
	design = cyberpunk_sanitize_visual_design_record(design)
	if(!design)
		return FALSE

	if(!cyberpunk_custom_design_data)
		cyberpunk_base_item_icon = icon
		cyberpunk_base_worn_icon = worn_icon
		cyberpunk_base_icon_state = icon_state
		cyberpunk_base_worn_icon_state = worn_icon_state || icon_state

	var/has_pixel_design = cyberpunk_visual_design_has_pixel_payload(design)
	icon = cyberpunk_base_item_icon
	worn_icon = cyberpunk_base_worn_icon
	var/static/regex/valid_palette = regex(@"^(#[0-9a-fA-F]{6})+$")
	var/design_palette = design["greyscale_colors"]
	if(length(design_palette) && length(design_palette) == length(greyscale_colors) && valid_palette.Find(design_palette))
		greyscale_colors = design_palette
	update_greyscale()

	var/base_worn_file = cyberpunk_get_design_worn_file()
	var/base_icon_state = icon_exists(icon, design["icon_state"]) ? design["icon_state"] : cyberpunk_base_icon_state
	var/base_worn_state = icon_exists(base_worn_file, design["worn_icon_state"]) ? design["worn_icon_state"] : cyberpunk_base_worn_icon_state
	name = design["name"] || name
	icon_state = base_icon_state
	worn_icon_state = base_worn_state
	design["icon_state"] = base_icon_state
	design["worn_icon_state"] = base_worn_state
	design["greyscale_colors"] = greyscale_colors
	cyberpunk_custom_design_data = design.Copy()
	if(design["fabric_color"] && !cp13_dye_palette())
		cp13_fabric_color = design["fabric_color"]
		add_atom_colour(cp13_fabric_matrix(cp13_fabric_color), FIXED_COLOUR_PRIORITY)
	if(has_pixel_design)
		var/list/directions = design["directions"]
		var/has_worn_pixel_design = FALSE
		if(islist(directions))
			for(var/key in list("north", "south", "east", "west"))
				if(length("[directions[key] || ""]"))
					has_worn_pixel_design = TRUE
					break
		if(has_worn_pixel_design)
			var/icon/custom_worn_icon = cyberpunk_bake_directional_pixel_icon(directions, base_worn_file, "cyberpunk_custom_worn", base_worn_state, replace_base = TRUE)
			if(custom_worn_icon)
				worn_icon = custom_worn_icon
				worn_icon_state = "cyberpunk_custom_worn"
		if(length("[design["item_icon"] || ""]"))
			var/icon/base_item_icon = icon_exists(icon, base_icon_state) ? icon(icon, base_icon_state, frame = 1) : null
			var/icon/custom_item_icon = cyberpunk_bake_item_pixel_icon(design["item_icon"], base_item_icon, "cyberpunk_custom_item")
			if(custom_item_icon)
				icon = custom_item_icon
				icon_state = "cyberpunk_custom_item"
	update_appearance()
	if(iscarbon(loc))
		var/mob/living/carbon/wearer = loc
		if(src in wearer.held_items)
			wearer.update_held_items()
		if(src in wearer.get_equipped_items())
			wearer.update_clothing(slot_flags)
	return TRUE

/obj/item/clothing/proc/cyberpunk_material_signature()
	if(!length(custom_materials))
		return ""
	var/list/materials = list()
	for(var/datum/material/material as anything in custom_materials)
		materials += "[material.type]:[custom_materials[material]]"
	return jointext(materials, ";")

/// Separate top for the chest slot.
/obj/item/clothing/under/cyberpunk_shirt
	name = "матроска"
	desc = "Форменная рубашка с отложным воротником. Носится с отдельными брюками."
	icon = 'icons/obj/clothing/under/costume.dmi'
	worn_icon = 'icons/mob/clothing/under/costume.dmi'
	icon_state = "seifuku_shirt"
	body_parts_covered = CHEST|ARMS
	can_adjust = FALSE
	female_sprite_flags = NO_FEMALE_UNIFORM
	bodyshapes_with_variations = NONE

/obj/item/clothing/under/cyberpunk_formal
	abstract_type = /obj/item/clothing/under/cyberpunk_formal
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_items.dmi'
	worn_icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_worn.dmi'
	lefthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_lefthand.dmi'
	righthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_righthand.dmi'
	can_adjust = FALSE
	supports_variations_flags = CLOTHING_DIGITIGRADE_VARIATION_NO_NEW_ICON
	bodyshapes_with_variations = NONE

/obj/item/clothing/under/cyberpunk_formal/shirt
	name = "белая рубашка"
	desc = "Форменная рубашка. Цвет ткани можно менять в стиральной машине."
	icon_state = "shirt_white"
	inhand_icon_state = "shirt_white"
	dying_key = "cyberpunk_formal_shirt"
	body_parts_covered = CHEST|ARMS
	female_sprite_flags = FEMALE_UNIFORM_TOP_ONLY
	/// Only job outfits issue a matching bottom. Equipping a loose shirt never creates clothes.
	var/issued_bottom = /obj/item/clothing/under/pants/cyberpunk_formal

/obj/item/clothing/under/cyberpunk_formal/shirt/Initialize(mapload)
	. = ..()
	cp13_formal_sprites(FALSE)

/obj/item/clothing/under/cyberpunk_formal/shirt/dye_item(dye_color, dye_key)
	. = ..()
	if(ispath(., /obj/item/clothing/under/cyberpunk_formal/shirt))
		cp13_formal_sprites(FALSE)

/obj/item/clothing/under/cyberpunk_formal/shirt/on_outfit_equip(mob/living/carbon/human/outfit_wearer, visuals_only, item_slot)
	. = ..()
	if(item_slot != ITEM_SLOT_ICLOTHING || outfit_wearer.w_uniform != src || outfit_wearer.wear_pants)
		return
	outfit_wearer.equip_to_slot_or_del(SSwardrobe.provide_type(issued_bottom, outfit_wearer), ITEM_SLOT_PANTS, initial = TRUE)

/obj/item/clothing/under/cyberpunk_formal/shirt/skirt
	icon_state = "skirt_white"
	inhand_icon_state = "skirt_white"
	dying_key = "cyberpunk_formal_skirt"
	issued_bottom = /obj/item/clothing/under/pants/cyberpunk_formal/skirt

/obj/item/clothing/under/cyberpunk_formal/shirt/benn
	name = "красная рубашка"
	icon_state = "shirt_red"
	inhand_icon_state = "shirt_red"

/obj/item/clothing/under/cyberpunk_formal/shirt/benn/skirt
	parent_type = /obj/item/clothing/under/cyberpunk_formal/shirt/skirt
	name = "красная рубашка"
	icon_state = "skirt_red"
	inhand_icon_state = "skirt_red"

/obj/item/clothing/under/cyberpunk_formal/shirt/starlight
	name = "фиолетовая рубашка"
	icon_state = "shirt_purple"
	inhand_icon_state = "shirt_purple"

/obj/item/clothing/under/cyberpunk_formal/shirt/starlight/skirt
	parent_type = /obj/item/clothing/under/cyberpunk_formal/shirt/skirt
	name = "фиолетовая рубашка"
	icon_state = "skirt_purple"
	inhand_icon_state = "skirt_purple"

/obj/item/clothing/under/cyberpunk_formal/shirt/ryaznov
	name = "оранжевая рубашка"
	icon_state = "shirt_orange"
	inhand_icon_state = "shirt_orange"

/obj/item/clothing/under/cyberpunk_formal/shirt/ryaznov/skirt
	parent_type = /obj/item/clothing/under/cyberpunk_formal/shirt/skirt
	name = "оранжевая рубашка"
	icon_state = "skirt_orange"
	inhand_icon_state = "skirt_orange"

/obj/item/clothing/under/cyberpunk_formal/shirt/black
	name = "чёрная рубашка"
	icon_state = "shirt_black"
	inhand_icon_state = "shirt_black"

/obj/item/clothing/under/cyberpunk_formal/shirt/black/skirt
	parent_type = /obj/item/clothing/under/cyberpunk_formal/shirt/skirt
	name = "чёрная рубашка"
	icon_state = "skirt_black"
	inhand_icon_state = "skirt_black"

/obj/item/clothing/under/pants/cyberpunk_formal
	name = "тёмные форменные брюки"
	desc = "Брюки прямого кроя с карманами и шлёвками для ремня."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_items.dmi'
	worn_icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_worn.dmi'
	icon_state = "shirt_white"
	inhand_icon_state = "lawyer_black"
	can_adjust = FALSE
	has_sensor = NO_SENSORS
	dying_key = null
	bodyshapes_with_variations = NONE

/obj/item/clothing/under/pants/cyberpunk_formal/skirt
	name = "тёмная форменная юбка"
	desc = "Юбка с боковыми карманами и шлёвками для ремня."
	gender = FEMALE
	icon_state = "skirt_white"
	inhand_icon_state = "blackskirt"
	body_parts_covered = GROIN

/obj/item/clothing/under/pants/cyberpunk_formal/Initialize(mapload)
	. = ..()
	cp13_formal_sprites(TRUE)

/// The original DMI combines both garments. Cache each half once, retaining the named states and all directions.
/obj/item/clothing/under/proc/cp13_formal_sprites(lower)
	var/static/list/parts = list()
	var/key = "[icon_state]-[lower]"
	if(!parts[key])
		var/skirt = findtext(icon_state, "skirt_") == 1
		var/waist = skirt ? 13 : 15
		var/icon/item_layer = icon(icon, icon_state)
		var/icon/worn_layer = icon(worn_icon, icon_state)
		// The inventory sprites are centred differently. All worn sprites meet at row 12.
		if(lower)
			item_layer.DrawBox(null, 1, waist + 1, 32, 32)
			item_layer.Shift(NORTH, 5)
			worn_layer.DrawBox(null, 1, 13, 32, 32)
		else
			item_layer.DrawBox(null, 1, 1, 32, waist)
			item_layer.Shift(SOUTH, skirt ? 2 : 4)
			worn_layer.DrawBox(null, 1, 1, 32, 12)
		var/icon/item_sheet = icon()
		var/icon/worn_sheet = icon()
		item_sheet.Insert(item_layer, icon_state)
		worn_sheet.Insert(worn_layer, icon_state)
		parts[key] = list(item_sheet, worn_sheet)
	icon = parts[key][1]
	worn_icon = parts[key][2]

/obj/item/clothing/under/cyberpunk_formal/three_piece
	name = "официальный костюм-тройка"
	desc = "Пиджак, жилет и брюки с фирменной окантовкой."
	icon_state = "three_piece_white"
	inhand_icon_state = "three_piece_white"
	female_sprite_flags = FEMALE_UNIFORM_NO_BREASTS

/obj/item/clothing/under/cyberpunk_formal/dress
	name = "официальное платье до колен"
	desc = "Приталенное платье с фирменной окантовкой."
	icon_state = "dress_white"
	inhand_icon_state = "dress_white"
	body_parts_covered = CHEST|GROIN
	female_sprite_flags = FEMALE_UNIFORM_TOP_ONLY

/obj/item/clothing/suit/jacket/cyberpunk_formal
	name = "официальный пиджак"
	desc = "Пиджак с открытыми лацканами, чтобы была видна рубашка."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_items.dmi'
	worn_icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_worn.dmi'
	lefthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_lefthand.dmi'
	righthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_righthand.dmi'
	icon_state = "jacket_white"
	inhand_icon_state = "jacket_white"
	body_parts_covered = CHEST|ARMS

/obj/item/clothing/under/cyberpunk_formal/three_piece/benn
	name = "костюм-тройка Бэнь"
	icon_state = "three_piece_red"
	inhand_icon_state = "three_piece_red"

/obj/item/clothing/under/cyberpunk_formal/dress/benn
	name = "платье Бэнь"
	icon_state = "dress_red"
	inhand_icon_state = "dress_red"
	female_sprite_flags = NO_FEMALE_UNIFORM

/obj/item/clothing/suit/jacket/cyberpunk_formal/benn
	name = "пиджак Бэнь"
	icon_state = "jacket_red"
	inhand_icon_state = "jacket_red"

/obj/item/clothing/under/cyberpunk_formal/three_piece/starlight
	name = "костюм-тройка Старлайт"
	icon_state = "three_piece_purple"
	inhand_icon_state = "three_piece_purple"

/obj/item/clothing/under/cyberpunk_formal/dress/starlight
	name = "платье Старлайт"
	icon_state = "dress_purple"
	inhand_icon_state = "dress_purple"
	female_sprite_flags = NO_FEMALE_UNIFORM

/obj/item/clothing/suit/jacket/cyberpunk_formal/starlight
	name = "пиджак Старлайт"
	icon_state = "jacket_purple"
	inhand_icon_state = "jacket_purple"

/obj/item/clothing/under/cyberpunk_formal/three_piece/ryaznov
	name = "костюм-тройка Рязнов"
	icon_state = "three_piece_orange"
	inhand_icon_state = "three_piece_orange"

/obj/item/clothing/under/cyberpunk_formal/dress/ryaznov
	name = "платье Рязнов"
	icon_state = "dress_orange"
	inhand_icon_state = "dress_orange"

/obj/item/clothing/suit/jacket/cyberpunk_formal/ryaznov
	name = "пиджак Рязнов"
	icon_state = "jacket_orange"
	inhand_icon_state = "jacket_orange"

/obj/item/clothing/under/cyberpunk_formal/three_piece/black
	name = "костюм-тройка с графитовой окантовкой"
	icon_state = "three_piece_black"
	inhand_icon_state = "three_piece_black"

/obj/item/clothing/under/cyberpunk_formal/dress/black
	name = "платье с графитовой окантовкой"
	icon_state = "dress_black"
	inhand_icon_state = "dress_black"

/obj/item/clothing/suit/jacket/cyberpunk_formal/black
	name = "пиджак с графитовой окантовкой"
	icon_state = "jacket_black"
	inhand_icon_state = "jacket_black"

/obj/item/clothing/under/cyberpunk_formal/three_piece/representative
	abstract_type = /obj/item/clothing/under/cyberpunk_formal/three_piece/representative
	female_sprite_flags = NO_FEMALE_UNIFORM

/obj/item/clothing/under/cyberpunk_formal/three_piece/representative/benn
	name = "костюм-тройка главы Бэнь"
	icon_state = "three_piece_benn_head"
	inhand_icon_state = "three_piece_benn_head"

/obj/item/clothing/under/cyberpunk_formal/three_piece/representative/ryaznov
	name = "костюм-тройка главы Рязнова"
	icon_state = "three_piece_ryaznov_head"
	inhand_icon_state = "three_piece_ryaznov_head"

/obj/item/clothing/under/cyberpunk_formal/three_piece/representative/starlight
	name = "костюм-тройка главы Старлайта"
	icon_state = "three_piece_starlight_head"
	inhand_icon_state = "three_piece_starlight_head"

/obj/item/clothing/under/cyberpunk_formal/police
	name = "форма городской полиции"
	desc = "Тёмно-синяя форма свободного кроя с чёрными рукавами и низом брюк. На груди и спине по две голубые полосы."
	icon_state = "police_service"
	inhand_icon_state = "police_service"
	female_sprite_flags = NO_FEMALE_UNIFORM

/obj/item/clothing/under/cyberpunk_formal/ryaznov_security
	name = "форма охраны Рязнова"
	desc = "Оранжевая форма свободного кроя с жёлтыми полосами на груди и чёрным низом брюк."
	icon_state = "ryaznov_service"
	inhand_icon_state = "ryaznov_service"
	female_sprite_flags = NO_FEMALE_UNIFORM

/obj/item/clothing/suit/armor/vest/cyberpunk/city_issue
	abstract_type = /obj/item/clothing/suit/armor/vest/cyberpunk/city_issue
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_items.dmi'
	worn_icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_worn.dmi'
	lefthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_lefthand.dmi'
	righthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_righthand.dmi'

/obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/police
	name = "бронежилет городской полиции"
	desc = "Синий модульный бронежилет с защитной подкладкой и бронепластиной первого уровня."
	icon_state = "police_vest"
	inhand_icon_state = "police_vest"
	cyberpunk_initial_module_types = list(/datum/cyberpunk_item_module/armor_lining, /datum/cyberpunk_item_module/armor_plate)

/obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/benn
	name = "серый бронежилет охраны Бэнь"
	cyberpunk_manufacturer = "Benn"
	icon_state = "benn_vest"
	inhand_icon_state = "benn_vest"

/obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/ryaznov
	name = "чёрный бронежилет охраны Рязнова"
	cyberpunk_manufacturer = "Ryaznov"
	icon_state = "ryaznov_vest"
	inhand_icon_state = "ryaznov_vest"

/obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/starlight
	name = "бронежилет охраны Старлайта"
	cyberpunk_manufacturer = "Starlight"
	icon_state = "starlight_vest"
	inhand_icon_state = "starlight_vest"

/obj/item/clothing/glasses/hud/security/cyberpunk_police
	name = "визор городской полиции"
	desc = "Синий полицейский визор с доступом к данным охраны."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_items.dmi'
	worn_icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_worn.dmi'
	lefthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_lefthand.dmi'
	righthand_file = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/clothing/uniform_righthand.dmi'
	icon_state = "police_hud"
	inhand_icon_state = "police_hud"
	glass_colour_type = /datum/client_colour/glass_colour/lightblue

/obj/item/storage/belt/security/cyberpunk_police
	name = "оружейный пояс городской полиции"
	desc = "Держит служебное оружие, наручники и боеприпасы."
	storage_type = /datum/storage/security_belt/cyberpunk_police

/datum/storage/security_belt/cyberpunk_police/New(atom/parent, max_slots, max_specific_storage, max_total_storage, rustle_sound, remove_rustle_sound)
	. = ..()
	set_holdable(list(
		/obj/item/gun,
		/obj/item/ammo_box,
		/obj/item/ammo_casing,
		/obj/item/assembly/flash/handheld,
		/obj/item/flashlight/seclite,
		/obj/item/grenade,
		/obj/item/knife/combat,
		/obj/item/melee/baton,
		/obj/item/restraints/handcuffs,
		/obj/item/restraints/legcuffs/bola,
	))

/obj/item/clothing/accessory/holster/tacticool/cyberpunk_police
	name = "кобура городской полиции"
	desc = "Тактическая кобура, которую можно носить поверх брони."
	above_suit = TRUE

/obj/item/clothing/accessory/holster/tacticool/cyberpunk_police/Initialize(mapload)
	. = ..()
	atom_storage?.set_holdable(list(
		/obj/item/gun/energy/disabler,
		/obj/item/gun/energy/taser,
		/obj/item/gun/energy/e_gun/advtaser,
		/obj/item/gun/energy/laser/pistol,
		/obj/item/gun/ballistic/automatic/pistol,
		/obj/item/gun/ballistic/revolver,
	))

/obj/item/clothing/accessory/holster/tacticool/cyberpunk_police/issued/PopulateContents()
	new /obj/item/gun/energy/disabler(src)

/proc/cyberpunk_staff_uniform(corporation_id, role, feminine)
	switch(role)
		if("police")
			return /obj/item/clothing/under/cyberpunk_formal/police
		if("acting", "representative")
			switch(corporation_id)
				if(CYBERPUNK_CORP_BENN)
					return /obj/item/clothing/under/cyberpunk_formal/three_piece/representative/benn
				if(CYBERPUNK_CORP_RYAZNOV)
					return /obj/item/clothing/under/cyberpunk_formal/three_piece/representative/ryaznov
				if(CYBERPUNK_CORP_STARLIGHT)
					return /obj/item/clothing/under/cyberpunk_formal/three_piece/representative/starlight
			return /obj/item/clothing/under/cyberpunk_formal/three_piece
		if("guard")
			switch(corporation_id)
				if(CYBERPUNK_CORP_BENN)
					return /obj/item/clothing/under/cyberpunk_formal/shirt/benn
				if(CYBERPUNK_CORP_RYAZNOV)
					return /obj/item/clothing/under/cyberpunk_formal/ryaznov_security
				if(CYBERPUNK_CORP_STARLIGHT)
					return feminine ? /obj/item/clothing/under/cyberpunk_formal/dress/starlight : /obj/item/clothing/under/cyberpunk_formal/three_piece/starlight
		if("specialist", "agent")
			switch(corporation_id)
				if(CYBERPUNK_CORP_MEDICAL)
					if(role == "specialist")
						return /obj/item/clothing/under/rank/medical/doctor
				if(CYBERPUNK_CORP_BENN)
					if(role == "specialist")
						return feminine ? /obj/item/clothing/under/cyberpunk_formal/dress/benn : /obj/item/clothing/under/cyberpunk_formal/three_piece/benn
					return feminine ? /obj/item/clothing/under/cyberpunk_formal/shirt/benn/skirt : /obj/item/clothing/under/cyberpunk_formal/shirt/benn
				if(CYBERPUNK_CORP_RYAZNOV)
					return feminine && role == "agent" ? /obj/item/clothing/under/cyberpunk_formal/shirt/ryaznov/skirt : /obj/item/clothing/under/cyberpunk_formal/shirt/ryaznov
				if(CYBERPUNK_CORP_STARLIGHT)
					return feminine ? /obj/item/clothing/under/cyberpunk_formal/shirt/starlight/skirt : /obj/item/clothing/under/cyberpunk_formal/shirt/starlight
	return /obj/item/clothing/under/cyberpunk_formal/shirt

/// Work equipment travels in one case. Its own size prevents recursive case storage.
/obj/item/storage/briefcase/cyberpunk_kit
	name = "служебный чемодан"
	desc = "Чемодан для рабочего снаряжения."
	w_class = WEIGHT_CLASS_HUGE
	storage_type = /datum/storage/briefcase/cyberpunk_kit

/obj/item/storage/briefcase/cyberpunk_kit/PopulateContents()
	return

/datum/storage/briefcase/cyberpunk_kit
	max_specific_storage = WEIGHT_CLASS_BULKY
	cyberpunk_grid_width = 6
	cyberpunk_grid_height = 5

/obj/item/storage/briefcase/cyberpunk_kit/staff
	name = "служебная сумка"
	desc = "Портфель с рабочим снаряжением. Носится в руке."

/// Existing saves can still reference the former shoulder bag.
/obj/item/storage/backpack/satchel/leather/cyberpunk_staff
	parent_type = /obj/item/storage/briefcase/cyberpunk_kit/staff

/datum/storage/briefcase/cyberpunk_kit/representative
	max_slots = 9
	max_total_storage = 26
	cyberpunk_grid_width = 7
	cyberpunk_grid_height = 6

/obj/item/storage/briefcase/cyberpunk_representative
	w_class = WEIGHT_CLASS_HUGE
	storage_type = /datum/storage/briefcase/cyberpunk_kit/representative
	name = "портфель представителя"
	desc = "Официальный портфель для бумаг и служебного снаряжения."
	var/list/cyberpunk_case_contents

/obj/item/storage/briefcase/cyberpunk_representative/PopulateContents()
	. = ..()
	if(length(cyberpunk_case_contents))
		generate_items_inside(cyberpunk_case_contents, src)

/obj/item/storage/briefcase/cyberpunk_representative/benn
	cyberpunk_case_contents = list(
		/obj/item/storage/box/survival/medical = 1,
		/obj/item/melee/baton/telescopic/silver = 1,
		/obj/item/flashlight/pen/paramedic = 1,
		/obj/item/storage/medkit/surgery = 1,
	)

/obj/item/storage/briefcase/cyberpunk_representative/ryaznov
	cyberpunk_case_contents = list(
		/obj/item/storage/box/survival/engineer = 1,
		/obj/item/melee/baton/telescopic/silver = 1,
		/obj/item/construction/rcd/ce = 1,
		/obj/item/clothing/head/utility/hardhat/welding/white/up = 1,
	)

/obj/item/storage/briefcase/cyberpunk_representative/starlight
	cyberpunk_case_contents = list(
		/obj/item/storage/box/survival = 1,
		/obj/item/melee/baton/telescopic/bronze = 1,
		/obj/item/clipboard = 1,
	)

/// Clothing dye targets the item's own colour channels. Attachments and damage are not channels.
/proc/cp13_valid_dye(value)
	var/static/regex/hex = regex(@"^#[0-9a-fA-F]{6}$")
	return istext(value) && length(value) == 7 && hex.Find(value)

/obj/item/clothing
	/// A flat sprite keeps its original icon and its own tint, never a modified shared DMI.
	var/cp13_fabric_color

/obj/item/clothing/proc/cp13_can_dye()
	return !(flags_1 & UNPAINTABLE_1) && !(item_flags & DROPDEL) && icon && icon_state

/// A design drawn over the garment replaces the original sprites. Regenerating GAGS would erase it.
/obj/item/clothing/proc/cp13_dye_palette()
	var/static/regex/palette = regex(@"^(#[0-9a-fA-F]{6})+$")
	if(!greyscale_config || !greyscale_config_worn || !istext(greyscale_colors) || !palette.Find(greyscale_colors))
		return null
	if(cyberpunk_visual_design_has_pixel_payload(cyberpunk_custom_design_data))
		return null
	return SSgreyscale.ParseColorString(greyscale_colors)

/obj/item/clothing/proc/cp13_dye_labels(count)
	if(count == 1)
		return list("Вся вещь")
	var/list/labels = list()
	for(var/index in 1 to count)
		labels += "Слой [index]"
	return labels

/obj/item/clothing/under/dress/striped/cp13_dye_labels(count)
	if(count == 3)
		return list("Жакет", "Основа", "Полосы")
	return ..()

/// Convert original luminance to tinted light. Retain some contrast even for black dye.
/proc/cp13_fabric_matrix(dye)
	var/list/channels = rgb2num(dye)
	var/red = 0.16 + 0.84 * channels[1] / 255
	var/green = 0.16 + 0.84 * channels[2] / 255
	var/blue = 0.16 + 0.84 * channels[3] / 255
	return list(
		0.30 * red, 0.30 * green, 0.30 * blue, 0,
		0.59 * red, 0.59 * green, 0.59 * blue, 0,
		0.11 * red, 0.11 * green, 0.11 * blue, 0,
		0, 0, 0, 1,
		0, 0, 0, 0,
	)

/obj/item/clothing/proc/cp13_apply_dye(list/shades)
	var/list/previous = cp13_dye_palette()
	if(!cp13_can_dye() || length(shades) != max(1, length(previous)))
		return FALSE
	for(var/shade in shades)
		if(!cp13_valid_dye(shade))
			return FALSE
	if(previous)
		set_greyscale(shades)
		if(cyberpunk_custom_design_data)
			cyberpunk_custom_design_data["greyscale_colors"] = greyscale_colors
	else
		cp13_fabric_color = shades[1]
		add_atom_colour(cp13_fabric_matrix(cp13_fabric_color), FIXED_COLOUR_PRIORITY)
	update_appearance()
	if(isliving(loc))
		var/mob/living/holder = loc
		if(holder.is_holding(src))
			holder.update_held_items()
		else
			holder.update_clothing(slot_flags)
	return TRUE

/// Render a disposable copy of just the selected state. Drafts never enter the global GAGS cache.
/obj/item/clothing/proc/cp13_dye_preview(list/shades, worn)
	var/source_file = worn ? cyberpunk_get_design_worn_file() : icon
	var/sprite_state = worn ? (worn_icon_state || icon_state) : icon_state
	var/icon/sample
	if(shades && cp13_dye_palette())
		var/config_path = worn ? greyscale_config_worn : greyscale_config
		var/datum/greyscale_config/config = SSgreyscale.configurations["[config_path]"]
		if(!config?.icon_states[sprite_state] || length(shades) < config.expected_colors)
			return null
		var/icon/rendered = config.GenerateLayerGroup(shades, config.icon_states[sprite_state])
		sample = icon(rendered, dir = SOUTH, frame = 1)
	else
		if(!icon_exists(source_file, sprite_state))
			return null
		sample = icon(source_file, sprite_state, SOUTH, 1)
		if(shades)
			sample.MapColors(arglist(cp13_fabric_matrix(shades[1])))
		else if(islist(color))
			sample.MapColors(arglist(color))
		else if(color)
			sample.Blend(color, ICON_MULTIPLY)
	return icon2base64(sample)

/// Subscribe only while held. An ordinary Alt-click on the can itself still toggles its cap.
/obj/item/toy/crayon/spraycan/equipped(mob/user, slot, initial)
	. = ..()
	if(actually_paints && (slot & ITEM_SLOT_HANDS))
		RegisterSignal(user, COMSIG_MOB_ALTCLICKON, PROC_REF(cp13_pick_dye_layer), override = TRUE)

/obj/item/toy/crayon/spraycan/dropped(mob/user, silent = FALSE)
	UnregisterSignal(user, COMSIG_MOB_ALTCLICKON)
	return ..()

/obj/item/toy/crayon/spraycan/proc/cp13_pick_dye_layer(mob/living/user, atom/target)
	SIGNAL_HANDLER
	if(!isclothing(target) || user.get_active_held_item() != src)
		return NONE
	INVOKE_ASYNC(src, PROC_REF(cp13_spray_garment), target, user, TRUE)
	return COMSIG_MOB_CANCEL_CLICKON

/obj/item/toy/crayon/spraycan/proc/cp13_can_spray(obj/item/clothing/garment, mob/living/user)
	if(QDELETED(src) || QDELETED(user) || QDELETED(garment) || user.get_active_held_item() != src)
		return FALSE
	if(!user.can_perform_action(garment, NEED_HANDS|NEED_DEXTERITY|ALLOW_RESTING))
		return FALSE
	if(is_capped)
		balloon_alert(user, "снимите колпачок")
		return FALSE
	if(!actually_paints || !cp13_valid_dye(paint_color) || !garment.cp13_can_dye())
		balloon_alert(user, "покраска невозможна")
		return FALSE
	if(!isturf(garment.loc) && garment.loc != user)
		to_chat(user, span_warning("Положите вещь перед собой или возьмите в руку."))
		return FALSE
	return !check_empty(user)

/obj/item/toy/crayon/spraycan/proc/cp13_spray_garment(obj/item/clothing/garment, mob/living/user, choose_layer = FALSE)
	if(!cp13_can_spray(garment, user))
		return ITEM_INTERACT_BLOCKING
	var/list/shades = garment.cp13_dye_palette() || list(garment.cp13_fabric_color || "")
	if(choose_layer)
		if(length(shades) < 2)
			to_chat(user, span_notice("У вещи один цвет. Нанесите краску обычным щелчком."))
			return ITEM_INTERACT_BLOCKING
		var/list/options = garment.cp13_dye_labels(length(shades))
		for(var/i in 1 to length(options))
			options[i] = "[options[i]] · [shades[i]]"
		var/selected_dye = paint_color
		var/choice = tgui_input_list(user, "Краска [selected_dye] ляжет сразу.", "Выберите слой", options)
		var/index = options.Find(choice)
		if(!index || !cp13_can_spray(garment, user))
			return ITEM_INTERACT_BLOCKING
		if(paint_color != selected_dye)
			balloon_alert(user, "цвет баллончика изменился")
			return ITEM_INTERACT_BLOCKING
		// Another painter may have changed the other channels while this menu was open.
		shades = garment.cp13_dye_palette()
		if(length(shades) != length(options))
			return ITEM_INTERACT_BLOCKING
		shades[index] = paint_color
	else
		for(var/index in 1 to length(shades))
			shades[index] = paint_color

	var/list/before = garment.cp13_dye_palette() || list(garment.cp13_fabric_color || "")
	if(lowertext(shades.Join()) == lowertext(before.Join()))
		balloon_alert(user, "уже такой цвет")
		return ITEM_INTERACT_BLOCKING
	if(!use_charges(user, 1))
		return ITEM_INTERACT_BLOCKING
	garment.cp13_apply_dye(shades)
	if(pre_noise || post_noise)
		playsound(garment, 'sound/effects/spray.ogg', 5, TRUE, 5)
	user.visible_message(span_notice("[user] наносит краску на [garment]."), span_notice("Вы окрашиваете [garment] в [paint_color]."))
	return ITEM_INTERACT_SUCCESS

#define CP13_DYE_FEE 200

/obj/machinery/cp13_paint_station
	name = "автомат покраски одежды"
	desc = "Вставьте одежду и выберите цвет. Примерка обойдётся в 200 кредитов. При отмене плата не возвращается."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/paint_station.dmi'
	icon_state = "paint"
	density = TRUE
	processing_flags = NONE
	/// Only the person who inserted the garment may operate this machine.
	var/mob/living/customer
	var/obj/item/clothing/garment
	var/list/original_shades
	/// Non-null only after a successful debit. No preview operation changes the real item.
	var/list/draft
	var/list/samples
	var/finish_timer

/obj/machinery/cp13_paint_station/update_icon_state()
	if(machine_stat & BROKEN)
		icon_state = "paint_broken"
	else if(!is_operational)
		icon_state = "paint_off"
	else if(finish_timer)
		icon_state = "paint_work"
	else
		icon_state = garment ? "paint_loaded" : "paint"
	return ..()

/obj/machinery/cp13_paint_station/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!isclothing(tool))
		return ..()
	if(!is_operational || panel_open || !user.Adjacent(src))
		balloon_alert(user, "автомат недоступен")
		return ITEM_INTERACT_BLOCKING
	if(garment)
		balloon_alert(user, "автомат занят")
		return ITEM_INTERACT_BLOCKING
	var/obj/item/clothing/offered = tool
	if(!offered.cp13_can_dye())
		balloon_alert(user, "не подходит для покраски")
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(offered, src))
		return ITEM_INTERACT_BLOCKING
	garment = offered
	customer = user
	original_shades = garment.cp13_dye_palette() || list(garment.cp13_fabric_color || "")
	samples = render_samples(null)
	if(!samples["item"] && !samples["worn"])
		to_chat(customer, span_warning("Автомат не распознал выкройку. Плата не списана."))
		eject_garment()
		return ITEM_INTERACT_BLOCKING
	update_appearance()
	ui_interact(user)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/cp13_paint_station/ui_interact(mob/user, datum/tgui/ui)
	if(!garment)
		balloon_alert(user, "вставьте одежду")
		return
	if(customer != user || finish_timer)
		balloon_alert(user, "автомат занят")
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkPaintStation", name)
		ui.set_autoupdate(FALSE)
		if(!ui.open())
			eject_garment()

/obj/machinery/cp13_paint_station/ui_status(mob/user, datum/ui_state/state)
	if(user != customer || !garment || !user.Adjacent(src) || !is_operational || panel_open)
		return UI_CLOSE
	return ..()

/obj/machinery/cp13_paint_station/proc/has_changes(list/shades)
	return shades && lowertext(shades.Join()) != lowertext(original_shades.Join())

/obj/machinery/cp13_paint_station/proc/render_samples(list/shades)
	var/list/changed = has_changes(shades) ? shades : null
	return list(
		"item" = garment.cp13_dye_preview(changed, FALSE),
		"worn" = garment.cp13_dye_preview(changed, TRUE),
	)

/obj/machinery/cp13_paint_station/ui_data(mob/user)
	if(!garment || user != customer)
		return list()
	var/datum/bank_account/account = customer.get_bank_account()
	return list(
		"garment" = garment.name,
		"fee" = CP13_DYE_FEE,
		"balance" = account?.account_balance || 0,
		"paid" = !!draft,
		"labels" = garment.cp13_dye_labels(length(original_shades)),
		"shades" = draft || original_shades,
		"changed" = has_changes(draft),
		"samples" = samples,
	)

/obj/machinery/cp13_paint_station/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	if(QDELETED(customer) || ui.user != customer || finish_timer || QDELETED(garment) || garment.loc != src)
		return FALSE
	if(!is_operational || panel_open || !customer.Adjacent(src) || !customer.can_perform_action(src, NEED_HANDS|NEED_DEXTERITY))
		return FALSE
	switch(action)
		if("cancel")
			ui.close()
			return TRUE
		if("confirm")
			if(!has_changes(draft))
				return FALSE
			if(!garment.cp13_apply_dye(draft))
				to_chat(customer, span_warning("Вещь изменилась. Покраска отменена."))
				ui.close()
				return TRUE
			finish_timer = addtimer(CALLBACK(src, PROC_REF(eject_garment)), 0.9 SECONDS, TIMER_STOPPABLE)
			update_appearance()
			playsound(src, 'sound/effects/spray.ogg', 35, TRUE)
			ui.close()
			return TRUE
		if("reset")
			if(!draft)
				return FALSE
			draft = original_shades.Copy()
			samples = render_samples(null)
			return TRUE
		if("pay", "tint")
			var/layer_id = params["index"]
			var/dye = params["color"]
			if(!cp13_valid_dye(dye) || !isnum(layer_id) || round(layer_id) != layer_id || layer_id < 0 || layer_id > length(original_shades))
				return FALSE
			if((action == "pay" && draft) || (action == "tint" && !draft))
				return FALSE
			var/list/next_shades = draft ? draft.Copy() : original_shades.Copy()
			if(layer_id)
				next_shades[layer_id] = dye
			else
				for(var/index in 1 to length(next_shades))
					next_shades[index] = dye
			if(draft && draft.Join() == next_shades.Join())
				return FALSE
			var/datum/bank_account/account = customer.get_bank_account()
			if(!draft && !account?.has_money(CP13_DYE_FEE))
				to_chat(customer, span_warning("Для примерки нужно [CP13_DYE_FEE] кр. Проверьте счёт."))
				return TRUE
			var/list/next_samples = render_samples(next_shades)
			if(!next_samples["item"] && !next_samples["worn"])
				to_chat(customer, span_warning("Не удалось показать цвет на этой вещи."))
				return FALSE
			if(!draft && !account.adjust_money(-CP13_DYE_FEE, name))
				to_chat(customer, span_warning("Не удалось оплатить примерку."))
				return TRUE
			draft = next_shades
			samples = next_samples
			return TRUE
	return FALSE

/obj/machinery/cp13_paint_station/ui_close(mob/user)
	. = ..()
	if(user == customer && !finish_timer)
		eject_garment()

/obj/machinery/cp13_paint_station/proc/eject_garment()
	if(!garment)
		return
	var/obj/item/clothing/returned = garment
	var/mob/living/recipient = customer
	// Exited also handles external removals. Clear ownership before closing the UI.
	clear_session()
	if(!QDELETED(returned) && returned.loc == src)
		returned.forceMove(drop_location())
		if(!QDELETED(recipient) && recipient.Adjacent(src) && !recipient.incapacitated)
			recipient.put_in_hands(returned)

/obj/machinery/cp13_paint_station/proc/clear_session()
	if(finish_timer)
		deltimer(finish_timer)
		finish_timer = null
	garment = null
	customer = null
	draft = null
	original_shades = null
	samples = null
	SStgui.close_uis(src)
	update_appearance()

/obj/machinery/cp13_paint_station/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == garment)
		clear_session()

/obj/machinery/cp13_paint_station/on_set_is_operational(old_value)
	. = ..()
	if(!is_operational)
		eject_garment()
	update_appearance()

/obj/machinery/cp13_paint_station/Destroy()
	eject_garment()
	return ..()

#undef CP13_DYE_FEE
