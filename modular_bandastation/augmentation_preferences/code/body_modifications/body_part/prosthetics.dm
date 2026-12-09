/datum/body_modification/bodypart_prosthesis
	name = "Body Part Prosthesis"
	abstract_type = /datum/body_modification/bodypart_prosthesis
	modification_kind = "prosthesis"
	grade = "T1-T3"
	var/obj/item/bodypart/replacement_bodypart_type = null
	var/manufacturers = list(
		"Сульфур T1",
		"Сан Йон Корпорейшн MK-2",
		"Ишикава Индастриз MK-2",
		"Хо Ши Текнолоджис MK-2",
		"Ковальски и Ко MK-2",
		"ТяжМарш Продакшен MK-2",
		"Тесла Саенс MK-2",
		"Блэкрок Инвестигейт MK-2",
		"Транс Трэвел MK-2",
		"Самантас Кеир MK-2",
		"Сан Йон Корпорейшн MK-3",
		"Ишикава Индастриз MK-3",
		"Хо Ши Текнолоджис MK-3",
	)

	var/static/list/manufacturer_suffixes = list(
		"Сан Йон Корпорейшн MK-2" = "bishop",
		"Ишикава Индастриз MK-2" = "etamin_industry",
		"Хо Ши Текнолоджис MK-2" = "zenghu",
		"Ковальски и Ко MK-2" = "gromtech",
		"ТяжМарш Продакшен MK-2" = "hephaestus",
		"Тесла Саенс MK-2" = "xion",
		"Блэкрок Инвестигейт MK-2" = "shellguard",
		"Транс Трэвел MK-2" = "wardtakahashi",
		"Самантас Кеир MK-2" = "morpheus",
		"Сан Йон Корпорейшн MK-3" = "advanced/bishop",
		"Ишикава Индастриз MK-3" = "advanced/etamin_industry",
		"Хо Ши Текнолоджис MK-3" = "advanced/zenghu",
	)

/datum/body_modification/bodypart_prosthesis/New()
	. = ..()
	if(!replacement_bodypart_type)
		return

	if(isnull(body_zone))
		body_zone = get_body_zone()
	if(isnull(body_part))
		body_part = body_zone_to_character_setup_part(body_zone)
	if(isnull(icon))
		icon = initial(replacement_bodypart_type.icon)
	if(isnull(icon_state))
		icon_state = initial(replacement_bodypart_type.icon_state)

/datum/body_modification/bodypart_prosthesis/apply_to_human(mob/living/carbon/target, additional_params)
	. = ..()
	if(!.)
		return

	var/manufacturer = additional_params["selected_manufacturer"] || get_default_manufacturer()
	var/type_to_spawn = get_replacement_type(manufacturer)
	if(!ispath(type_to_spawn))
		stack_trace("Failed to resolve prosthesis type for [type], manufacturer '[manufacturer]' and replacement type '[replacement_bodypart_type]'.")
		return FALSE

	var/body_zone = get_body_zone()
	if(!body_zone)
		stack_trace("[type] has no valid body zone for replacement type [replacement_bodypart_type].")
		return FALSE

	var/obj/item/bodypart/current_bodypart = target.get_bodypart(body_zone)
	if(current_bodypart?.type == type_to_spawn)
		return TRUE

	var/obj/item/bodypart/replacement_bodypart = new type_to_spawn()
	if(!replacement_bodypart.replace_limb(target))
		qdel(replacement_bodypart)
		return FALSE

	if(current_bodypart)
		qdel(current_bodypart)

	return TRUE

/datum/body_modification/bodypart_prosthesis/preference_value_valid(value)
	if(!islist(value))
		return FALSE

	var/list/value_list = value
	var/brand = value_list["selected_manufacturer"]
	return !isnull(brand) && (brand in manufacturers)

/datum/body_modification/bodypart_prosthesis/default_preference_value(params)
	return list("selected_manufacturer" = get_default_manufacturer())

/datum/body_modification/bodypart_prosthesis/ui_params_valid(params)
	var/brand = params["manufacturer"]
	return !isnull(brand) && (brand in manufacturers)

/datum/body_modification/bodypart_prosthesis/handle_ui_params(params)
	var/brand = params["manufacturer"]
	return list("selected_manufacturer" = brand)

/datum/body_modification/bodypart_prosthesis/get_manufacturers()
	return manufacturers || list()

/datum/body_modification/bodypart_prosthesis/proc/get_replacement_type(manufacturer)
	var/base_type_str = "[replacement_bodypart_type]"
	if(!findtext(base_type_str, "/"))
		base_type_str = "/[base_type_str]"

	if(isnull(manufacturer) || manufacturer == get_default_manufacturer())
		return text2path(base_type_str)

	var/suffix = manufacturer_suffixes[manufacturer]
	if(isnull(suffix) || !length(suffix))
		return text2path(base_type_str)

	return text2path("[base_type_str]/[suffix]") || text2path(base_type_str)

/datum/body_modification/bodypart_prosthesis/get_default_manufacturer()
	return length(manufacturers) ? manufacturers[1] : ""

/datum/body_modification/bodypart_prosthesis/proc/get_body_zone()
	return initial(replacement_bodypart_type.body_zone)

/datum/body_modification/bodypart_prosthesis/morpheus
	abstract_type = /datum/body_modification/bodypart_prosthesis/morpheus
	grade = null

/datum/body_modification/bodypart_prosthesis/morpheus/New()
	. = ..()
	manufacturers = list()
	for(var/chassis_name in get_cp13_prosthetic_chassis_icons(body_zone))
		manufacturers += chassis_name

/datum/body_modification/bodypart_prosthesis/morpheus/get_replacement_type(manufacturer)
	return replacement_bodypart_type

/datum/body_modification/bodypart_prosthesis/morpheus/apply_to_human(mob/living/carbon/target, additional_params)
	. = ..()
	if(.)
		var/obj/item/bodypart/installed = target.get_bodypart(body_zone)
		installed?.set_cp13_prosthetic_chassis(additional_params["selected_manufacturer"] || get_default_manufacturer())

/datum/body_modification/bodypart_prosthesis/morpheus/get_description()
	return "Роботизированное шасси со штатными внутренними органами персонажа."

/datum/body_modification/bodypart_prosthesis/morpheus/head
	key = "head_prosthesis"
	name = "Роботизированная голова"
	replacement_bodypart_type = /obj/item/bodypart/head/robot/ipc/prosthesis
	category = "Голова"

/datum/body_modification/bodypart_prosthesis/morpheus/torso
	key = "torso_prosthesis"
	name = "Роботизированный торс"
	replacement_bodypart_type = /obj/item/bodypart/chest/robot/ipc/prosthesis
	category = "Торс"

/datum/body_modification/bodypart_prosthesis/arm
	abstract_type = /datum/body_modification/bodypart_prosthesis/arm

/datum/body_modification/bodypart_prosthesis/arm/left
	key = "left_arm_prosthesis"
	name = "Протез левой руки"
	replacement_bodypart_type = /obj/item/bodypart/arm/left/robot
	incompatible_body_modifications = list("left_arm_amputation")
	category = "Левая рука"

/datum/body_modification/bodypart_prosthesis/arm/right
	key = "right_arm_prosthesis"
	name = "Протез правой руки"
	replacement_bodypart_type = /obj/item/bodypart/arm/right/robot
	incompatible_body_modifications = list("right_arm_amputation")
	category = "Правая рука"

/datum/body_modification/bodypart_prosthesis/leg
	abstract_type = /datum/body_modification/bodypart_prosthesis/leg

/datum/body_modification/bodypart_prosthesis/leg/left
	key = "left_leg_prosthesis"
	name = "Протез левой ноги"
	replacement_bodypart_type = /obj/item/bodypart/leg/left/robot
	incompatible_body_modifications = list("left_leg_amputation")
	category = "Левая нога"

/datum/body_modification/bodypart_prosthesis/leg/right
	key = "right_leg_prosthesis"
	name = "Протез правой ноги"
	replacement_bodypart_type = /obj/item/bodypart/leg/right/robot
	incompatible_body_modifications = list("right_leg_amputation")
	category = "Правая нога"
