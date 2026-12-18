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
	return accessory.make_appearance(accessory_color, wearer.physique, wearer.bodyshape)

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
