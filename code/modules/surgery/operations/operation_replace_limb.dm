/datum/surgery_operation/limb/replace_limb
	name = "Установка торса"
	desc = "Установка роботизированного торса взамен текущего."
	operation_flags = OPERATION_NOTABLE
	implements = list(
		/obj/item/bodypart/chest/robot = 1,
	)
	time = 3.2 SECONDS
	all_surgery_states_required = SURGERY_SKIN_OPEN
	var/installation_zone = BODY_ZONE_CHEST
	var/recommended_part = "роботизированный торс"

/datum/surgery_operation/limb/replace_limb/get_recommended_tool()
	return recommended_part

/datum/surgery_operation/limb/replace_limb/get_default_radial_image()
	return image(implements[1])

/datum/surgery_operation/limb/replace_limb/state_check(obj/item/bodypart/limb)
	return limb.body_zone == installation_zone && limb.owner && !HAS_TRAIT(limb.owner, TRAIT_NO_AUGMENTS) && !(limb.bodypart_flags & BODYPART_UNREMOVABLE)

/datum/surgery_operation/limb/replace_limb/tool_check(obj/item/bodypart/tool)
	return isbodypart(tool) && tool.body_zone == installation_zone && IS_ROBOTIC_LIMB(tool) && !(tool.item_flags & (ABSTRACT | DROPDEL | HAND_ITEM)) && !tool.owner && !length(tool.contents)

/datum/surgery_operation/limb/replace_limb/snowflake_check_availability(obj/item/bodypart/limb, mob/living/surgeon, obj/item/bodypart/tool, operated_zone)
	return surgeon.canUnEquip(tool) && tool.can_attach_limb(limb.owner)

/datum/surgery_operation/limb/replace_limb/on_preop(obj/item/bodypart/limb, mob/living/surgeon, obj/item/bodypart/tool, list/operation_args)
	display_results(
		surgeon,
		limb.owner,
		span_notice("Вы начинаете установку шасси у [limb.owner.declent_ru(GENITIVE)]..."),
		span_notice("[surgeon] начинает установку шасси у [limb.owner.declent_ru(GENITIVE)]."),
		span_notice("[surgeon] готовит [tool.declent_ru(ACCUSATIVE)] к установке."),
	)
	display_pain(limb.owner, "Вы чувствуете сильное давление в [limb.ru_plaintext_zone[PREPOSITIONAL]]!")

/datum/surgery_operation/limb/replace_limb/on_success(obj/item/bodypart/limb, mob/living/surgeon, obj/item/bodypart/tool, list/operation_args)
	if(!surgeon.temporarilyRemoveItemFromInventory(tool))
		return
	var/mob/living/carbon/patient = limb.owner
	if(!tool.replace_limb(patient))
		tool.forceMove(patient.drop_location())
		to_chat(surgeon, span_warning("Не удалось присоединить [tool.declent_ru(ACCUSATIVE)]."))
		return
	limb.damage_cyberpunk_augmentation()
	if(tool.check_for_frankenstein(patient))
		tool.bodypart_flags |= BODYPART_IMPLANTED
	display_results(
		surgeon,
		patient,
		span_notice("Вы устанавливаете [tool.declent_ru(ACCUSATIVE)] [patient.declent_ru(DATIVE)]."),
		span_notice("[surgeon] устанавливает [tool.declent_ru(ACCUSATIVE)] [patient.declent_ru(DATIVE)]."),
		span_notice("[surgeon] завершает установку шасси у [patient.declent_ru(GENITIVE)]."),
	)
	log_combat(surgeon, patient, "installed a robotic body part", addition = tool.plaintext_zone)

/datum/surgery_operation/limb/replace_limb/head
	name = "Установка головы"
	desc = "Установка роботизированной головы взамен текущей."
	implements = list(
		/obj/item/bodypart/head/robot = 1,
	)
	installation_zone = BODY_ZONE_HEAD
	recommended_part = "роботизированная голова"

/datum/surgery_operation/limb/augment_bodypart
	name = "Аугментация"
	rnd_name = "Аугментация части тела"
	desc = "Мастерская операция. Усиливает установленную часть тела на 20% прочности и расходует роботизированную деталь той же зоны."
	operation_flags = OPERATION_NOTABLE
	cyberpunk_step_severity = SURGERY_STEP_SEVERITY_RARE
	implements = list(
		/obj/item/bodypart = 1,
	)
	time = 3.2 SECONDS
	all_surgery_states_required = SURGERY_SKIN_OPEN
	VAR_PRIVATE/list/cached_augment_options

/datum/surgery_operation/limb/augment_bodypart/get_recommended_tool()
	return "роботизированная деталь той же зоны"

/datum/surgery_operation/limb/augment_bodypart/all_required_strings()
	return ..() + list("навык «Хирургия» [PROFESSIONAL_SKILL_MAX_LEVEL]/[PROFESSIONAL_SKILL_MAX_LEVEL]")

/datum/surgery_operation/limb/augment_bodypart/get_default_radial_image()
	return image(/obj/item/bodypart/chest/robot)

/datum/surgery_operation/limb/augment_bodypart/get_radial_options(obj/item/bodypart/limb, obj/item/tool, operating_zone)
	var/option_key = "[tool.type]-[limb.cyberpunk_augmentation_damaged]"
	var/datum/radial_menu_choice/option = LAZYACCESS(cached_augment_options, option_key)
	if(!option)
		option = new()
		option.name = limb.cyberpunk_augmentation_damaged ? "Восстановить аугментацию" : "Аугментировать"
		option.info = "Укрепить текущую часть тела. Расходует [tool.declent_ru(ACCUSATIVE)]."
		option.image = image(tool.type)
		LAZYSET(cached_augment_options, option_key, option)
	return option

/datum/surgery_operation/limb/augment_bodypart/snowflake_check_availability(obj/item/bodypart/limb, mob/living/surgeon, obj/item/bodypart/tool, operated_zone)
	return surgeon.get_character_skill_level(SKILL_SURGERY) >= PROFESSIONAL_SKILL_MAX_LEVEL && surgeon.canUnEquip(tool) && limb.body_zone == tool.body_zone

/datum/surgery_operation/limb/augment_bodypart/state_check(obj/item/bodypart/limb)
	return limb.owner && limb.max_damage > 0 && !limb.cyberpunk_augmentation_bonus && !HAS_TRAIT(limb.owner, TRAIT_NO_AUGMENTS) && !(limb.bodypart_flags & (BODYPART_STUMP | BODYPART_PSEUDOPART))

/datum/surgery_operation/limb/augment_bodypart/tool_check(obj/item/bodypart/tool)
	return isbodypart(tool) && !(tool.item_flags & (ABSTRACT | DROPDEL | HAND_ITEM)) && IS_ROBOTIC_LIMB(tool) && !tool.owner && !length(tool.contents)

/datum/surgery_operation/limb/augment_bodypart/on_preop(obj/item/bodypart/limb, mob/living/surgeon, obj/item/bodypart/tool, list/operation_args)
	display_results(
		surgeon,
		limb.owner,
		span_notice("Вы начинаете вшивать укрепление в [limb.declent_ru(ACCUSATIVE)] у [limb.owner.declent_ru(GENITIVE)]..."),
		span_notice("[surgeon] начинает вшивать укрепление у [limb.owner.declent_ru(GENITIVE)]."),
		span_notice("[surgeon] начинает аугментацию у [limb.owner.declent_ru(GENITIVE)]."),
	)
	display_pain(limb.owner, "Вы чувствуете сильное давление в [limb.ru_plaintext_zone[PREPOSITIONAL]]!")

/datum/surgery_operation/limb/augment_bodypart/on_success(obj/item/bodypart/limb, mob/living/surgeon, obj/item/bodypart/tool, list/operation_args)
	if(!surgeon.temporarilyRemoveItemFromInventory(tool))
		return
	if(!limb.apply_cyberpunk_augmentation())
		tool.forceMove(surgeon.drop_location())
		return
	qdel(tool)
	display_results(
		surgeon,
		limb.owner,
		span_notice("Вы укрепляете [limb.declent_ru(ACCUSATIVE)] у [limb.owner.declent_ru(GENITIVE)]."),
		span_notice("[surgeon] завершает аугментацию у [limb.owner.declent_ru(GENITIVE)]."),
		span_notice("[surgeon] завершает операцию у [limb.owner.declent_ru(GENITIVE)]."),
	)
	log_combat(surgeon, limb.owner, "augmented", addition = limb.plaintext_zone)
