/datum/modpack/species
	name = "Species"
	desc = "Добавление архитектуры для новых видов и конфигурирования существующих."
	author = "Nlaysi, Podvaldeda, Dekupich"

/datum/species
	var/cyberpunk_species_family
	var/cyberpunk_species_trait
	var/cyberpunk_chromity_bonus = 0
	var/cyberpunk_genetic_stress = 1
	var/cyberpunk_brute_multiplier = 1
	/// Species silhouette multipliers, combined with the character's appearance sliders.
	var/cyberpunk_sprite_width = 1
	var/cyberpunk_sprite_height = 1
	var/list/cyberpunk_species_actions
	var/list/datum/action/cyberpunk_granted_species_actions

/datum/species/human
	cyberpunk_species_family = "Людоподобные"
	cyberpunk_species_trait = "Повышенный предел хромированности."
	cyberpunk_chromity_bonus = 8

/datum/species/human/felinid
	cyberpunk_species_family = "Зверолюди"
	cyberpunk_species_trait = "Приобретённые гены и активные мутации меньше снижают гуманоидность."
	cyberpunk_chromity_bonus = 0
	cyberpunk_genetic_stress = 0.75

/datum/species/tajaran
	cyberpunk_species_family = "Зверолюди"
	cyberpunk_species_trait = "Глаза постепенно привыкают к полумраку. Яркий свет сбрасывает привыкание."
	var/cyberpunk_dark_adaptation = 0
	var/cyberpunk_dark_adapted = FALSE

/datum/species/vulpkanin
	cyberpunk_species_family = "Зверолюди"
	cyberpunk_species_trait = "Запоминает запахи и распознаёт смешанные следы крови и касаний."

/datum/species/lizard
	cyberpunk_species_family = "Чешуйчатые"
	cyberpunk_species_trait = "Унати сохраняют температурные особенности своего вида."

/datum/species/skrell
	cyberpunk_species_family = "Водные"
	cyberpunk_species_trait = "Горловой мешок служит карманом или усиливает удар. Жабрам нужна влага. На суше помогает водный скафандр."

/datum/species/moth
	cyberpunk_species_family = "Крылатые"
	cyberpunk_species_trait = "Дополнительная пара рук. Ткань восстанавливает силы, мясо токсично. Крылья усиливают урон от жара на 50% и отрастают в коконе."

/datum/species/android
	cyberpunk_species_family = "Синтетики"
	cyberpunk_species_trait = "Модульное синтетическое тело с заменяемыми деталями."

/datum/species/cp13_dwarf
	name = "Дварф"
	id = "cp13_dwarf"
	cyberpunk_species_family = "Людоподобные"
	cyberpunk_species_trait = "Плотные кости снижают физический урон на 15%, усиливают удары и увеличивают время сборки механизмов на 20%. Сердце позволяет тянуть машины, а печень превращает алкоголь в питание и восстанавливает пивную кровь."
	cyberpunk_sprite_width = 1.08
	cyberpunk_sprite_height = 0.84
	inherent_traits = list(TRAIT_USES_SKINTONES)

/datum/species/cp13_dwarf/get_species_description()
	return "Низкорослые крепкие гуманоиды. Лучше переносят физические травмы, а пиво восстанавливает им объём крови."

/datum/species/cp13_dwarf/get_species_lore()
	return list("В ремонтных мастерских Брайт Сити дварфы держат запас пива сразу в двух местах: за барной стойкой и рядом с аптечкой.")

/datum/species/vox
	name = "Воксид"
	id = "vox"
	cyberpunk_species_family = "Синтетики"
	cyberpunk_sprite_height = 0.86
	cyberpunk_species_trait = "Роевой процессор помогает красть и уклоняться. Чинит себя запчастями и изготавливает нестабильные детали из железа. Синтетический корпус нельзя облучить или изменить генетически."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_metal_meal)
	inherent_traits = list(TRAIT_MUTANT_COLORS, TRAIT_NOHUNGER, TRAIT_NOBREATH, TRAIT_LIMBATTACHMENT, TRAIT_LIVERLESS_METABOLISM)
	inherent_biotypes = MOB_ROBOTIC | MOB_HUMANOID
	exotic_bloodtype = BLOOD_TYPE_OIL
	mutantappendix = null
	mutanttongue = /obj/item/organ/tongue/cp13_vox
	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/vox,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/vox,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/vox,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/vox,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/vox,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/vox,
	)

/datum/species/vox/get_species_description()
	return "Компактные синтетики с коллективной связью и встроенной микрофабрикой."

/datum/species/vox/get_species_lore()
	return list("Воксиды охотно берутся за работы в тесных сервисных шахтах. На складах после их смены часто недосчитываются обрезков металла.")

/datum/species/vox/on_species_gain(mob/living/carbon/human/new_vox, datum/species/old_species, pref_load, regenerate_icons, replace_missing)
	. = ..()
	new_vox.mob_size = MOB_SIZE_SMALL

/datum/species/vox/on_species_loss(mob/living/carbon/human/former_vox, datum/species/new_species, pref_load)
	former_vox.mob_size = initial(former_vox.mob_size)
	return ..()

/datum/species/resomi
	name = "Резоми"
	id = "resomi"
	cyberpunk_species_family = "Крылатые"
	cyberpunk_species_trait = "Перешагивает через столы и прислушивается к недавним звукам."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_listen)
	inherent_traits = list(TRAIT_MUTANT_COLORS)
	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/resomi,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/resomi,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/resomi,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/resomi,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/resomi,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/resomi,
	)

/datum/species/resomi/get_species_description()
	return "Лёгкие пернатые гуманоиды с острым слухом."

/datum/species/resomi/get_species_lore()
	return list("Городские резоми привыкли ориентироваться по звукам в тесной застройке. По шагам за стеной опытный резоми может понять, что рядом кто-то недавно проходил.")

/datum/species/resomi/on_species_gain(mob/living/carbon/human/new_resomi, datum/species/old_species, pref_load, regenerate_icons, replace_missing)
	. = ..()
	passtable_on(new_resomi, "resomi")

/datum/species/resomi/on_species_loss(mob/living/carbon/human/former_resomi, datum/species/new_species, pref_load)
	passtable_off(former_resomi, "resomi")
	return ..()

/datum/species/cp13_axian
	name = "Аксиан"
	id = "cp13_axian"
	cyberpunk_species_family = "Водные"
	cyberpunk_species_trait = "Чувствует недавнее движение в воде и делает короткий рывок вплавь."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_water_sense, /datum/action/cooldown/cp13_swim_lunge)
	inherent_traits = list(TRAIT_MUTANT_COLORS, TRAIT_NODROWN, TRAIT_SWIMMER)
	fixed_mut_color = "#849da7"
	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/cp13_axian,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/cp13_axian,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/cp13_axian,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/cp13_axian,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/cp13_axian,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/cp13_axian,
	)

/datum/species/cp13_axian/get_species_description()
	return "Водные гуманоиды с акульими чертами. Чувствуют недавнее движение в воде и могут быстро рвануть вплавь."

/datum/species/cp13_axian/get_species_lore()
	return list("В порту Брайт Сити аксиан часто зовут обследовать затопленные тоннели и искать то, что унесло от причала.")

/datum/species/cp13_goblin
	name = "Гоблин"
	id = "cp13_goblin"
	cyberpunk_species_family = "Зеленокожие"
	cyberpunk_sprite_width = 0.88
	cyberpunk_sprite_height = 0.79
	cyberpunk_species_trait = "Собирает простую временную деталь из железа и подручного предмета."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_make_part)
	inherent_traits = list(TRAIT_MUTANT_COLORS, TRAIT_FIXED_MUTANT_COLORS)
	fixed_mut_color = "#78964f"

/datum/species/cp13_goblin/get_species_description()
	return "Мелкие зеленокожие гуманоиды. Умеют собрать временную деталь из листа железа и подручного предмета."

/datum/species/cp13_goblin/get_species_lore()
	return list("На окраинах Брайт Сити гоблинские мастерские берутся за технику, на которую давно перестали выпускать запчасти. Вопрос лишь в том, сколько продержится ремонт.")

/datum/species/cp13_orc
	name = "Орк"
	id = "cp13_orc"
	cyberpunk_species_family = "Зеленокожие"
	cyberpunk_sprite_width = 1.16
	cyberpunk_sprite_height = 1.04
	cyberpunk_species_trait = "Пустыми руками может выполнить некоторые операции ломом и кувалдой."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_orc_pry, /datum/action/cooldown/cp13_orc_break)
	inherent_traits = list(TRAIT_MUTANT_COLORS, TRAIT_FIXED_MUTANT_COLORS)
	fixed_mut_color = "#57734f"

/datum/species/cp13_orc/get_species_description()
	return "Широкоплечие зеленокожие гуманоиды. Часть работ ломом и кувалдой выполняют голыми руками."

/datum/species/cp13_orc/get_species_lore()
	return list("Городские ремонтные бригады зовут орков, когда надо разобрать завал или открыть заклинившую переборку.")

/datum/species/ipc
	parent_type = /datum/species/android
	name = "КПБ"
	id = "ipc"
	exotic_bloodtype = "Охладитель"
	cyberpunk_chromity_bonus = 20
	cyberpunk_species_trait = "Позитронное ядро в груди, батарея с внешней зарядкой и ручной перезапуск. При киберпсихозе корпус сбрасывает конечности и импланты. Геномодификации, облучение и смена вида недоступны."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_ipc_charge)
	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/robot/ipc,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/robot/ipc,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/robot/ipc,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/robot/ipc,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/robot/ipc,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/robot/ipc,
	)

	var/cyberpunk_ipc_charge = 100
	var/cyberpunk_ipc_shutdown = FALSE

// Vox and Resomi body sprites, and the IPC Morpheus chassis, are from Primera.
/obj/item/bodypart/head/vox
	limb_id = "vox"
	bodytype = BODYTYPE_ROBOTIC
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/chest/vox
	limb_id = "vox"
	bodytype = BODYTYPE_ROBOTIC
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/arm/left/vox
	limb_id = "vox"
	bodytype = BODYTYPE_ROBOTIC
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/arm/right/vox
	limb_id = "vox"
	bodytype = BODYTYPE_ROBOTIC
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/leg/left/vox
	limb_id = "vox"
	bodytype = BODYTYPE_ROBOTIC
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/leg/right/vox
	limb_id = "vox"
	bodytype = BODYTYPE_ROBOTIC
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/head/resomi
	limb_id = "resomi"
	icon_greyscale = 'icons/bandastation/mob/species/resomi/bodyparts.dmi'

/obj/item/bodypart/chest/resomi
	limb_id = "resomi"
	icon_greyscale = 'icons/bandastation/mob/species/resomi/bodyparts.dmi'

/obj/item/bodypart/arm/left/resomi
	limb_id = "resomi"
	icon_greyscale = 'icons/bandastation/mob/species/resomi/bodyparts.dmi'

/obj/item/bodypart/arm/right/resomi
	limb_id = "resomi"
	icon_greyscale = 'icons/bandastation/mob/species/resomi/bodyparts.dmi'

/obj/item/bodypart/leg/left/resomi
	limb_id = "resomi"
	icon_greyscale = 'icons/bandastation/mob/species/resomi/bodyparts.dmi'

/obj/item/bodypart/leg/right/resomi
	limb_id = "resomi"
	icon_greyscale = 'icons/bandastation/mob/species/resomi/bodyparts.dmi'

/obj/item/bodypart/head/robot/ipc
	limb_id = "ipc"
	icon_static = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	change_exempt_flags = NONE
	head_flags = HEAD_NO_DISFIGURE

/obj/item/bodypart/chest/robot/ipc
	limb_id = "ipc"
	icon_static = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	change_exempt_flags = NONE

/obj/item/bodypart/head/robot/ipc/prosthesis
	name = "роботизированная голова Morpheus"
	desc = "Шасси головы под штатные органы пациента."
	icon = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	icon_state = "ipc_head"
	change_exempt_flags = BP_BLOCK_CHANGE_SPECIES

/obj/item/bodypart/chest/robot/ipc/prosthesis
	name = "роботизированный торс Morpheus"
	desc = "Шасси торса под штатные органы пациента."
	icon = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	icon_state = "ipc_chest"
	change_exempt_flags = BP_BLOCK_CHANGE_SPECIES

/proc/get_cp13_prosthetic_chassis_icons(body_zone)
	var/static/list/shared_chassis = list(
		"Самантас Кеир Morpheus" = 'modular_bandastation/species/icons/ipc/morpheus.dmi',
		"Bishop Cybernetics" = 'modular_bandastation/species/icons/ipc/bishop.dmi',
		"Hephaestus Industries" = 'modular_bandastation/species/icons/ipc/hephaestus.dmi',
		"Ward-Takahashi" = 'modular_bandastation/species/icons/ipc/wardtakahashi.dmi',
		"Yang Company" = 'modular_bandastation/species/icons/ipc/yangcompany.dmi',
		"Xion Manufacturing Group" = 'modular_bandastation/species/icons/ipc/xion.dmi',
		"Zeng-Hu Pharmaceuticals" = 'modular_bandastation/species/icons/ipc/zenghu.dmi',
		"Shellguard Munitions Standard Series" = 'modular_bandastation/species/icons/ipc/shellguard.dmi',
		"Etamin Industry Gold On Black" = 'modular_bandastation/species/icons/ipc/etaminindustry.dmi',
		"Cybersun Industries" = 'modular_bandastation/species/icons/ipc/cybersun.dmi',
		"Cybersun Industries Black" = 'modular_bandastation/species/icons/ipc/cybersun_cybersun_blacklight.dmi',
	)
	var/static/list/head_chassis = list(
		"Bishop Cybernetics alt." = 'modular_bandastation/species/icons/ipc/bishop_alt1.dmi',
		"Bishop Cybernetics mtr." = 'modular_bandastation/species/icons/ipc/bishop_monitor.dmi',
		"Hephaestus Industries alt." = 'modular_bandastation/species/icons/ipc/hephaestus_alt1.dmi',
		"Hephaestus Industries mtr." = 'modular_bandastation/species/icons/ipc/hephaestus_monitor.dmi',
		"Morpheus Cyberkinetics alt." = 'modular_bandastation/species/icons/ipc/morpheus_alt1.dmi',
		"Ward-Takahashi alt." = 'modular_bandastation/species/icons/ipc/wardtakahashi_alt1.dmi',
		"Ward-Takahashi mtr." = 'modular_bandastation/species/icons/ipc/wardtakahashi_monitor.dmi',
		"Xion Manufacturing Group alt." = 'modular_bandastation/species/icons/ipc/xion_alt1.dmi',
		"Xion Manufacturing Group mtr." = 'modular_bandastation/species/icons/ipc/xion_monitor.dmi',
		"Shellguard Munitions Elite Series" = 'modular_bandastation/species/icons/ipc/shellguard_alt1.dmi',
		"Shellguard Munitions Monitor Series" = 'modular_bandastation/species/icons/ipc/shellguard_monitor.dmi',
	)
	var/static/list/torso_chassis = list(
		"Cybersun Industries Heavy" = 'modular_bandastation/species/icons/ipc/cybersun_cybersun_redheavy.dmi',
		"Cybersun Industries Black Heavy" = 'modular_bandastation/species/icons/ipc/cybersun_cybersun_blackheavy.dmi',
	)
	switch(body_zone)
		if(BODY_ZONE_HEAD)
			return shared_chassis + head_chassis
		if(BODY_ZONE_CHEST)
			return shared_chassis + torso_chassis
	return list()

/obj/item/bodypart/proc/set_cp13_prosthetic_chassis(chassis_name)
	var/list/chassis = get_cp13_prosthetic_chassis_icons(body_zone)
	var/chassis_icon = chassis[chassis_name]
	if(!chassis_icon || icon_static == chassis_icon)
		return
	icon = chassis_icon
	icon_static = chassis_icon
	if(body_zone == BODY_ZONE_HEAD)
		name = "роботизированная голова [chassis_name]"
	else
		name = "роботизированный торс [chassis_name]"
	update_icon_dropped()
	owner?.update_body()

/obj/item/bodypart/proc/select_cp13_prosthetic_chassis(mob/user)
	var/list/choices = list()
	for(var/chassis_name in get_cp13_prosthetic_chassis_icons(body_zone))
		choices += chassis_name
	var/choice = tgui_input_list(user, "Выберите модель шасси", "Роботизированное шасси", choices)
	if(choice && !QDELETED(src) && !owner && user.is_holding(src))
		set_cp13_prosthetic_chassis(choice)
	return ITEM_INTERACT_SUCCESS

/obj/item/bodypart/head/robot/ipc/prosthesis/attack_self(mob/user, modifiers)
	return select_cp13_prosthetic_chassis(user)

/obj/item/bodypart/chest/robot/ipc/prosthesis/attack_self(mob/user, modifiers)
	return select_cp13_prosthetic_chassis(user)

/obj/item/bodypart/arm/left/robot/ipc
	limb_id = "ipc"
	icon_static = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	change_exempt_flags = NONE

/obj/item/bodypart/arm/right/robot/ipc
	limb_id = "ipc"
	icon_static = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	change_exempt_flags = NONE

/obj/item/bodypart/leg/left/robot/ipc
	limb_id = "ipc"
	icon_static = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	change_exempt_flags = NONE

/obj/item/bodypart/leg/right/robot/ipc
	limb_id = "ipc"
	icon_static = 'modular_bandastation/species/icons/ipc/morpheus.dmi'
	change_exempt_flags = NONE

/obj/item/bodypart/head/cp13_axian
	limb_id = "cp13_axian"
	icon_greyscale = 'icons/bandastation/mob/species/cp13_axian/bodyparts.dmi'

/obj/item/bodypart/chest/cp13_axian
	limb_id = "cp13_axian"
	icon_greyscale = 'icons/bandastation/mob/species/cp13_axian/bodyparts.dmi'

/obj/item/bodypart/arm/left/cp13_axian
	limb_id = "cp13_axian"
	icon_greyscale = 'icons/bandastation/mob/species/cp13_axian/bodyparts.dmi'

/obj/item/bodypart/arm/right/cp13_axian
	limb_id = "cp13_axian"
	icon_greyscale = 'icons/bandastation/mob/species/cp13_axian/bodyparts.dmi'

/obj/item/bodypart/leg/left/cp13_axian
	limb_id = "cp13_axian"
	icon_greyscale = 'icons/bandastation/mob/species/cp13_axian/bodyparts.dmi'

/obj/item/bodypart/leg/right/cp13_axian
	limb_id = "cp13_axian"
	icon_greyscale = 'icons/bandastation/mob/species/cp13_axian/bodyparts.dmi'


/datum/species/tajaran/on_species_gain(mob/living/carbon/human/tajaran, datum/species/old_species, pref_load, regenerate_icons, replace_missing)
	. = ..()
	if(cyberpunk_genetics_map())
		REMOVE_TRAIT(tajaran, TRAIT_CATLIKE_GRACE, SPECIES_TRAIT)
	else
		RegisterSignal(tajaran, COMSIG_LIVING_LIFE, PROC_REF(cyberpunk_adapt_to_light))
	cp13_register_fur_signals(tajaran)

/datum/species/tajaran/on_species_loss(mob/living/carbon/human/tajaran, datum/species/new_species, pref_load)
	cp13_unregister_fur_signals(tajaran)
	UnregisterSignal(tajaran, COMSIG_LIVING_LIFE)
	REMOVE_TRAIT(tajaran, TRAIT_MINOR_NIGHT_VISION, "tajaran_dark_adaptation")
	tajaran.update_sight()
	return ..()

/datum/species/vulpkanin/on_species_gain(mob/living/carbon/human/vulpkanin, datum/species/old_species, pref_load, regenerate_icons, replace_missing)
	. = ..()
	cp13_register_fur_signals(vulpkanin)

/datum/species/vulpkanin/on_species_loss(mob/living/carbon/human/vulpkanin, datum/species/new_species, pref_load)
	cp13_unregister_fur_signals(vulpkanin)
	return ..()

/datum/species/tajaran/proc/cyberpunk_adapt_to_light(mob/living/carbon/human/tajaran, seconds_per_tick)
	SIGNAL_HANDLER
	var/turf/current_turf = get_turf(tajaran)
	if(!current_turf)
		return
	var/light = current_turf.get_lumcount()
	if(light >= 0.55)
		cyberpunk_dark_adaptation = 0
	else if(light <= 0.25)
		cyberpunk_dark_adaptation = min(15, cyberpunk_dark_adaptation + seconds_per_tick)
	var/adapted = cyberpunk_dark_adaptation >= 15
	if(cyberpunk_dark_adapted == adapted)
		return
	cyberpunk_dark_adapted = adapted
	if(adapted)
		ADD_TRAIT(tajaran, TRAIT_MINOR_NIGHT_VISION, "tajaran_dark_adaptation")
	else
		REMOVE_TRAIT(tajaran, TRAIT_MINOR_NIGHT_VISION, "tajaran_dark_adaptation")
	tajaran.update_sight()

/obj/item/organ/wings/cp13_vox
	name = "wings"
	sprite_accessory_override = /datum/sprite_accessory/wings/angel
	abstract_type = null

/obj/item/organ/tongue/cp13_vox/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/speechmod, replacements = list("с" = "сс", "С" = "Сс", "s" = "ss", "S" = "Ss"))

/obj/structure/cp13_service_opening
	name = "узкий сервисный проём"
	desc = "Через раму могут пройти только некрупные существа."
	icon = 'icons/obj/structures_paradise.dmi'
	icon_state = "brokengrille"
	anchored = TRUE
	density = TRUE

/obj/structure/cp13_service_opening/CanAllowThrough(atom/movable/mover, border_dir)
	if(isliving(mover))
		var/mob/living/living_mover = mover
		return living_mover.mob_size <= MOB_SIZE_SMALL
	return ..()

/datum/species/ipc/on_species_gain(mob/living/carbon/human/ipc, datum/species/old_species, pref_load, regenerate_icons, replace_missing)
	. = ..()
	REMOVE_TRAIT(ipc, TRAIT_NOBLOOD, SPECIES_TRAIT)
	RegisterSignal(ipc, COMSIG_LIVING_LIFE, PROC_REF(cyberpunk_drain_charge))
	RegisterSignal(ipc, COMSIG_ATOM_EXAMINE, PROC_REF(cyberpunk_examine_ipc))
	RegisterSignal(ipc, COMSIG_ATOM_ITEM_INTERACTION, PROC_REF(cyberpunk_ipc_service))
	RegisterSignal(ipc, COMSIG_ATOM_ATTACK_HAND_SECONDARY, PROC_REF(cyberpunk_request_restart))

/datum/species/ipc/on_species_loss(mob/living/carbon/human/ipc, datum/species/new_species, pref_load)
	UnregisterSignal(ipc, list(COMSIG_LIVING_LIFE, COMSIG_ATOM_EXAMINE, COMSIG_ATOM_ITEM_INTERACTION, COMSIG_ATOM_ATTACK_HAND_SECONDARY))
	REMOVE_TRAIT(ipc, TRAIT_INCAPACITATED, "ipc_power")
	REMOVE_TRAIT(ipc, TRAIT_IMMOBILIZED, "ipc_power")
	return ..()

/datum/species/ipc/proc/cyberpunk_drain_charge(mob/living/carbon/human/ipc, seconds_per_tick)
	SIGNAL_HANDLER
	if(ipc.stat == DEAD || cyberpunk_ipc_shutdown)
		return
	cyberpunk_ipc_charge = max(0, cyberpunk_ipc_charge - seconds_per_tick / 30)
	if(cyberpunk_ipc_charge > 0)
		return
	cyberpunk_ipc_shutdown = TRUE
	ADD_TRAIT(ipc, TRAIT_INCAPACITATED, "ipc_power")
	ADD_TRAIT(ipc, TRAIT_IMMOBILIZED, "ipc_power")
	to_chat(ipc, span_warning("Батарея разряжена. После зарядки потребуется запустить корпус вручную."))

/datum/species/ipc/proc/cyberpunk_examine_ipc(mob/living/carbon/human/ipc, mob/examiner, list/examine_text)
	SIGNAL_HANDLER
	examine_text += "Батарея КПБ: [round(cyberpunk_ipc_charge)]%. [cyberpunk_ipc_shutdown ? "Корпус выключен." : "Корпус включён."]"

/datum/species/ipc/proc/cyberpunk_ipc_service(mob/living/carbon/human/ipc, mob/living/user, obj/item/tool)
	SIGNAL_HANDLER
	if(!user.Adjacent(ipc) || user.combat_mode)
		return NONE
	if(istype(tool, /obj/item/stock_parts/power_store) || istype(tool, /obj/item/stack/cable_coil) || tool.tool_behaviour == TOOL_WELDER)
		INVOKE_ASYNC(src, PROC_REF(cyberpunk_apply_service), ipc, user, tool)
		return ITEM_INTERACT_SUCCESS
	return NONE

/datum/species/ipc/proc/cyberpunk_apply_service(mob/living/carbon/human/ipc, mob/living/user, obj/item/tool)
	var/obj/item/bodypart/limb = ipc.get_bodypart(user.zone_selected)
	if(istype(tool, /obj/item/stock_parts/power_store))
		if(do_after(user, 3 SECONDS, ipc) && !QDELETED(tool) && tool.loc == user && ipc.dna.species == src)
			cyberpunk_charge_from(ipc, user, tool)
		return
	if(!(limb?.bodytype & BODYTYPE_ROBOTIC) || !(limb.brute_dam || limb.burn_dam))
		to_chat(user, span_notice("Здесь нет повреждённого корпуса для ремонта."))
		return
	if(istype(tool, /obj/item/stack/cable_coil))
		var/obj/item/stack/cable_coil/cable = tool
		if(limb.burn_dam && do_after(user, 4 SECONDS, ipc) && limb.owner == ipc && ipc.dna.species == src && cable.loc == user && cable.use(1))
			limb.heal_damage(burn = 12)
	else if(limb.brute_dam && tool.use_tool(ipc, user, 4 SECONDS, amount = 1, volume = 40) && limb.owner == ipc && ipc.dna.species == src)
		limb.heal_damage(brute = 12)

/datum/species/ipc/proc/cyberpunk_charge_from(mob/living/carbon/human/ipc, mob/living/user, obj/item/stock_parts/power_store/cell/cell)
	var/mob/living/carbon/human/species/ipc_chassis/chassis = ipc
	if(istype(chassis) && !chassis.has_ipc_battery())
		to_chat(user, span_notice("Сначала установите исправную микробатарею."))
		return FALSE
	var/energy = min(1000, cell.charge, (100 - cyberpunk_ipc_charge) * 20)
	if(energy <= 0 || !cell.use(energy))
		to_chat(user, span_notice("Подзарядка сейчас невозможна."))
		return FALSE
	cyberpunk_ipc_charge += energy / 20
	to_chat(user, span_notice("Заряд батареи корпуса: [round(cyberpunk_ipc_charge)]%."))
	return TRUE

/datum/species/ipc/proc/cyberpunk_request_restart(mob/living/carbon/human/ipc, mob/living/user)
	SIGNAL_HANDLER
	if(!cyberpunk_ipc_shutdown || ipc.stat == DEAD || user == ipc || user.combat_mode || !user.Adjacent(ipc))
		return NONE
	if(cyberpunk_ipc_charge < 5)
		to_chat(user, span_warning("Для запуска корпуса нужен заряд батареи."))
	else
		INVOKE_ASYNC(src, PROC_REF(cyberpunk_restart), ipc, user)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/species/ipc/proc/cyberpunk_restart(mob/living/carbon/human/ipc, mob/living/user)
	if(!do_after(user, 4 SECONDS, ipc) || ipc.dna.species != src || ipc.stat == DEAD || !cyberpunk_ipc_shutdown || cyberpunk_ipc_charge < 5)
		return
	cyberpunk_ipc_shutdown = FALSE
	REMOVE_TRAIT(ipc, TRAIT_INCAPACITATED, "ipc_power")
	REMOVE_TRAIT(ipc, TRAIT_IMMOBILIZED, "ipc_power")
	to_chat(ipc, span_notice("Ваш корпус снова включён."))

/// A fabricated IPC begins as an unpowered torso with empty component slots.
/mob/living/carbon/human/species/ipc_chassis
	name = "шасси КПБ"
	race = /datum/species/ipc
	use_random_name = FALSE

/mob/living/carbon/human/species/ipc_chassis/Initialize(mapload)
	. = ..()
	fully_replace_character_name(newname = "Шасси КПБ ([rand(1, 9999)])")
	for(var/obj/item/organ/organ as anything in organs.Copy())
		organ.Remove(src, special = TRUE, movement_flags = NO_ID_TRANSFER)
		qdel(organ)
	for(var/obj/item/bodypart/limb as anything in get_bodyparts())
		if(limb.body_zone == BODY_ZONE_CHEST)
			continue
		limb.drop_limb()
		qdel(limb)
	var/datum/species/ipc/ipc_kind = dna.species
	ipc_kind.cyberpunk_ipc_charge = 0
	ipc_kind.cyberpunk_ipc_shutdown = TRUE
	death()

/mob/living/carbon/human/species/ipc_chassis/proc/has_ipc_battery()
	var/obj/item/organ/heart/cp13_ipc_battery/battery = get_organ_slot(ORGAN_SLOT_HEART)
	return istype(battery) && !(battery.organ_flags & ORGAN_FAILING)

/mob/living/carbon/human/species/ipc_chassis/proc/has_assembled_ipc_body()
	for(var/zone in GLOB.all_body_zones)
		var/obj/item/bodypart/limb = get_bodypart(zone)
		if(!limb || IS_STUMP(limb) || !IS_ROBOTIC_LIMB(limb))
			return FALSE
	return TRUE

/mob/living/carbon/human/species/ipc_chassis/can_be_revived()
	var/datum/species/ipc/ipc_kind = dna?.species
	if(!istype(ipc_kind))
		return ..()
	var/obj/item/organ/brain/brain = get_organ_slot(ORGAN_SLOT_BRAIN)
	if(!has_assembled_ipc_body() || !has_ipc_battery() || !brain || !IS_ROBOTIC_ORGAN(brain) || (brain.organ_flags & ORGAN_FAILING))
		return FALSE
	if(ipc_kind.cyberpunk_ipc_charge < 5 || HAS_TRAIT(src, TRAIT_SUICIDED))
		return FALSE
	return ..()

/mob/living/carbon/human/species/ipc_chassis/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/mmi/posibrain) || user.combat_mode || !is_species(src, /datum/species/ipc))
		return ..()
	var/obj/item/mmi/posibrain/interface = tool
	var/mob/living/brain/pilot = interface.brainmob
	if(stat != DEAD || get_organ_slot(ORGAN_SLOT_BRAIN) || mind || key)
		balloon_alert(user, "ядро уже установлено")
		return ITEM_INTERACT_BLOCKING
	if(!has_assembled_ipc_body() || !has_ipc_battery())
		balloon_alert(user, "сначала соберите корпус и установите батарею")
		return ITEM_INTERACT_BLOCKING
	if(interface.brain || !pilot?.mind || pilot.stat == DEAD || HAS_TRAIT(pilot, TRAIT_SUICIDED))
		balloon_alert(user, "нужен активный позитронный блок")
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(interface, drop_location()))
		return ITEM_INTERACT_BLOCKING
	var/obj/item/organ/brain/cybernetic/cp13_ipc_core/core = new(drop_location())
	if(!core.Insert(src))
		qdel(core)
		return ITEM_INTERACT_BLOCKING
	fully_replace_character_name(newname = pilot.real_name)
	pilot.mind.transfer_to(src)
	qdel(interface)
	to_chat(user, span_notice("Личность перенесена. Зарядите корпус и перезапустите его ПКМ."))
	return ITEM_INTERACT_SUCCESS

/mob/living/carbon/human/species/ipc_chassis/revive(full_heal_flags = NONE, excess_healing = 0, force_grab_ghost = FALSE)
	. = ..()
	if(. && is_species(src, /datum/species/ipc))
		var/datum/species/ipc/ipc_kind = dna.species
		ipc_kind.cyberpunk_ipc_shutdown = FALSE
		REMOVE_TRAIT(src, TRAIT_INCAPACITATED, "ipc_power")
		REMOVE_TRAIT(src, TRAIT_IMMOBILIZED, "ipc_power")

/mob/living/carbon/human/species/ipc_chassis/attack_hand_secondary(mob/living/user, list/modifiers)
	if(stat != DEAD || !is_species(src, /datum/species/ipc) || user.combat_mode || !user.Adjacent(src))
		return ..()
	if(!can_be_revived())
		balloon_alert(user, "для запуска нужен собранный корпус, ядро и заряд")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(do_after(user, 4 SECONDS, src) && stat == DEAD && can_be_revived() && revive())
		balloon_alert(user, "корпус запущен")
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/mob/living/carbon/human/species/ipc_chassis/examine(mob/user)
	. = ..()
	if(stat == DEAD && is_species(src, /datum/species/ipc))
		. += span_notice("Установите роботизированные конечности и голову, вживите микробатарею и подключите активный позитронный блок. После зарядки нажмите ПКМ для запуска.")

/obj/item/organ/brain/cybernetic/cp13_ipc_core
	name = "позитронное ядро КПБ"
	desc = "Переносимое ядро личности, монтируется в грудной отсек синтетика."
	icon = 'icons/obj/devices/assemblies.dmi'
	icon_state = "posibrain"
	zone = BODY_ZONE_CHEST
	visual = FALSE
	can_smoothen_out = FALSE

/obj/item/organ/brain/cybernetic/cp13_ipc_core/biogenic_can_implant(mob/living/carbon/receiver)
	return is_species(receiver, /datum/species/ipc) && ..()

/obj/item/organ/heart/cp13_ipc_battery
	name = "микробатарея КПБ"
	desc = "Внутренний контроллер питания. После установки корпус нужно зарядить от внешней батареи."
	icon = 'icons/obj/machines/cell_charger.dmi'
	icon_state = "cell"
	organ_flags = ORGAN_ROBOTIC | ORGAN_VITAL
	decay_factor = 0
	blood_regeneration_multiplier = 0

/obj/item/organ/heart/cp13_ipc_battery/update_icon_state()
	. = ..()
	icon_state = initial(icon_state)

/obj/item/organ/heart/cp13_ipc_battery/biogenic_can_implant(mob/living/carbon/receiver)
	return is_species(receiver, /datum/species/ipc) && ..()

/// The core and power controller stay in the chest for a normal IPC restart.
/mob/living/carbon/human/proc/cp13_ipc_breakdown()
	var/datum/species/ipc/chassis = dna?.species
	if(!istype(chassis) || !cyberpunk_genetics_map())
		return FALSE
	if(chassis.cyberpunk_ipc_shutdown || stat == DEAD)
		return TRUE
	chassis.cyberpunk_ipc_charge = 0
	chassis.cyberpunk_ipc_shutdown = TRUE
	ADD_TRAIT(src, TRAIT_INCAPACITATED, "ipc_power")
	ADD_TRAIT(src, TRAIT_IMMOBILIZED, "ipc_power")
	visible_message(span_danger("Корпус [src] с треском рассыпается!"), span_userdanger("Перегрев хрома. Аварийный сброс конечностей и имплантов. Требуется зарядка и ручной перезапуск."))
	log_message("IPC chassis separated under chrome overload", LOG_ATTACK)
	var/atom/landing = drop_location()
	var/list/ejected = list()
	// Detach implants before their host limbs disappear, so each is recoverable.
	for(var/obj/item/organ/part as anything in organs.Copy())
		if(QDELETED(part) || part.owner != src || !part.is_implant() || part.cp13_parent || (part.organ_flags & ORGAN_UNREMOVABLE))
			continue
		if(part.slot == ORGAN_SLOT_BRAIN || part.slot == ORGAN_SLOT_HEART)
			continue
		part.Remove(src, special = TRUE)
		if(!QDELETED(part) && !part.owner)
			ejected += part
	if(length(implants))
		for(var/obj/item/implant/implant as anything in implants.Copy())
			if(QDELETED(implant) || implant.imp_in != src)
				continue
			implant.removed(src, silent = TRUE)
			if(!QDELETED(implant) && !implant.imp_in)
				ejected += implant
	for(var/obj/item/bodypart/limb as anything in bodyparts.Copy())
		if(!istype(limb, /obj/item/bodypart/arm) && !istype(limb, /obj/item/bodypart/leg))
			continue
		limb.drop_limb()
		if(!QDELETED(limb) && !limb.owner)
			ejected += limb
	for(var/obj/item/piece as anything in ejected)
		if(QDELETED(piece))
			continue
		if(piece.loc != landing)
			piece.forceMove(landing)
		if(isturf(landing) && !QDELETED(piece))
			piece.throw_at(get_ranged_target_turf(piece, pick(GLOB.alldirs), 2), range = 2, speed = 1, gentle = TRUE)
	update_body_parts()
	update_equipment_speed_mods()
	return TRUE

/// CP13 bodies with their own DNA identity. Do not use random-species or
/// slime-extract flags here. The field separator has an explicit list of forms.
/datum/species/human/cp13_kitsune
	name = "Кицунэ"
	id = "cp13_kitsune"
	examine_limb_id = SPECIES_HUMAN
	changesource_flags = MIRROR_BADMIN
	cyberpunk_species_family = "Полулюди"
	cyberpunk_species_trait = "Лисьи уши и пушистый хвост. Легче переносит генетические изменения."
	cyberpunk_chromity_bonus = 0
	cyberpunk_genetic_stress = 0.75
	mutantears = /obj/item/organ/ears/fox
	mutant_organs = list(/obj/item/organ/tail/vulpkanin = /datum/sprite_accessory/tails/vulpkanin/fluffy::name)

/datum/species/ethereal/cp13_twilight
	name = "Сумрачный эльфириал"
	id = "cp13_twilight"
	examine_limb_id = SPECIES_ETHEREAL
	changesource_flags = MIRROR_BADMIN
	cyberpunk_species_family = "Эльфириалы"
	cyberpunk_species_trait = "Желудок накапливает заряд от батарей и АПЦ. Кристаллическое сердце даёт обжигающие удары и вместе с желудком позволяет восстановиться после смерти."
	cyberpunk_chromity_bonus = 12
	cyberpunk_genetic_stress = 1.25
	cyberpunk_species_actions = null
	fixed_mut_color = "#8752ab"

/datum/species/cp13_axian/phoronoid
	name = "Фороноид"
	id = "cp13_phoronoid"
	examine_limb_id = "cp13_axian"
	changesource_flags = MIRROR_BADMIN
	cyberpunk_species_family = "Аквариусы"
	cyberpunk_species_trait = "Не горит и не испытывает голода. Плавает и восстанавливается в облаках форона. На воздухе все характеристики снижаются на 2."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_water_sense)
	inherent_traits = list(TRAIT_MUTANT_COLORS, TRAIT_FIXED_MUTANT_COLORS, TRAIT_NOFIRE, TRAIT_NO_PLASMA_TRANSFORM)
	fixed_mut_color = "#846698"

/datum/species/lizard/cp13_lamia
	name = "Ламия"
	id = "cp13_lamia"
	changesource_flags = MIRROR_BADMIN
	examine_limb_id = SPECIES_LIZARD
	cyberpunk_species_family = "Антропоморфы"
	cyberpunk_species_trait = "Чешуйчатая кожа и чувствительность к температуре."
	cyberpunk_sprite_width = 0.94
	cyberpunk_sprite_height = 1.08

/datum/species/fly/cp13_kidran
	name = "Кидран"
	id = "cp13_kidran"
	changesource_flags = MIRROR_BADMIN
	examine_limb_id = SPECIES_FLYPERSON
	cyberpunk_species_family = "Геннодестабильные"
	cyberpunk_species_trait = "Целый панцирь даёт скорость, усиливает удар и принимает 15% физического урона. Для линьки нужно 90% сытости. На холоде засыпает."
	cyberpunk_sprite_width = 1.10
	cyberpunk_sprite_height = 0.93

/datum/species/fly/cp13_arachnoid
	name = "Арахноид"
	id = "cp13_arachnoid"
	changesource_flags = MIRROR_BADMIN
	examine_limb_id = SPECIES_FLYPERSON
	cyberpunk_species_family = "Геннодестабильные"
	cyberpunk_species_trait = "Железа плетёт паутину или пищевой кокон. Хелицеры требуют жидкой пищи. Спинные клинки режут, но мешают стрельбе. Ганглий связывает с роем кидранов."
	cyberpunk_chromity_bonus = 8
	cyberpunk_genetic_stress = 1.25
	cyberpunk_sprite_height = 1.08

/datum/species/resomi/cp13_rezomer
	name = "Резомер"
	id = "cp13_rezomer"
	changesource_flags = MIRROR_BADMIN
	examine_limb_id = "resomi"
	cyberpunk_species_family = "Геннодестабильные"
	cyberpunk_species_trait = "Наноматрица объединяет сердце и печень. Жар восстанавливает ткани, холод особенно опасен. Мышцы можно чинить сваркой."
	cyberpunk_sprite_height = 0.90

/// CP13 aquatic anatomy. Secondary slots are provided by the organ, never
/// generated independently, so a transplant takes both functions with it.
/datum/species/cp13_axian/phoronoid/cp13_anatomy()
	return list(
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/cp13_phoron,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_phoron,
		ORGAN_SLOT_STOMACH = null,
	)

/datum/blood_type/cp13_phoron
	name = "Форон"
	color = "#9853ca"

/proc/cp13_phoron_cloud(turf/tile)
	if(!isturf(tile))
		return FALSE
	for(var/obj/effect/gas_cloud/cloud in tile)
		if(istype(cloud.effect, /datum/gas_effect/plasma) && cloud.amount > 0)
			return TRUE
	return FALSE

/obj/item/organ/lungs/cp13_phoron
	name = "фороновые жабры"
	desc = "Позволяют дышать и плавать в облаках форона. В кислородной атмосфере снижают все характеристики на 2."
	actions_types = list(/datum/action/cooldown/cp13_swim_lunge)
	safe_plasma_max = 0
	organ_traits = list(TRAIT_SWIMMER, TRAIT_NODROWN, TRAIT_PLASMA_LOVER_METABOLISM)

/obj/item/organ/lungs/cp13_phoron/Initialize(mapload)
	. = ..()
	add_gas_relationship(/datum/gas/plasma, /datum/gas/oxygen, 1)

/obj/item/organ/lungs/cp13_phoron/proc/air_penalty()
	var/turf/tile = get_turf(owner)
	if(!tile || !cp13_working() || is_water_turf(tile) || is_vacuum_turf(tile) || cp13_phoron_cloud(tile))
		return 0
	var/area/atmosphere = get_area(tile)
	return (atmosphere && (atmosphere.is_outdoor_air() || atmosphere.oxygen_level > 0)) ? -2 : 0

/obj/item/organ/stomach/cp13_phoron
	name = "пищеварительная доля фороновой печени"

/obj/item/organ/liver/cp13_phoron
	name = "фороновая печень"
	desc = "Объединяет печень и желудок. Придаёт крови фиолетовый цвет и восстанавливает ткани в облаке форона."
	cp13_functions = list(ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_phoron)
	organ_traits = list(TRAIT_NOHUNGER)
	var/datum/blood_type/previous_blood

/obj/item/organ/liver/cp13_phoron/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	if(!organ_owner.get_bloodtype()?.is_species_universal)
		previous_blood = organ_owner.get_bloodtype()
		organ_owner.set_blood_type(/datum/blood_type/cp13_phoron::name)

/obj/item/organ/liver/cp13_phoron/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	if(previous_blood && istype(organ_owner.get_bloodtype(), /datum/blood_type/cp13_phoron))
		organ_owner.set_blood_type(previous_blood)
	previous_blood = null
	return ..()

/obj/item/organ/liver/cp13_phoron/on_life(seconds_per_tick)
	. = ..()
	if(!cp13_working() || owner.stat == DEAD || !isturf(owner.loc))
		return
	if(cp13_phoron_cloud(owner.loc))
		owner.heal_bodypart_damage(seconds_per_tick, seconds_per_tick)
		owner.adjust_tox_loss(-seconds_per_tick)

/datum/species/skrell/cp13_anatomy()
	return list(
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/skrell/cp13_gills,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_mucous,
		"cp13_bladder" = /obj/item/organ/cp13_bladder,
		"cp13_throat" = /obj/item/organ/cp13_throat,
	)

/obj/item/organ/cp13_bladder
	name = "водяной пузырь"
	desc = "Хранит запас влаги, поступающей через слизистую кожу."
	slot = "cp13_bladder"
	zone = BODY_ZONE_CHEST
	icon_state = "stomach"
	/// Seconds of moisture remaining outside water.
	var/moisture = 0

/obj/item/clothing/suit/cp13_water
	name = "водный скафандр скреллорида"
	desc = "Замкнутый контур омывает жабры и поддерживает влажность кожи на суше."
	icon = 'icons/obj/clothing/suits/bio.dmi'
	worn_icon = 'icons/mob/clothing/suits/bio.dmi'
	icon_state = "bio"
	inhand_icon_state = "bio_suit"
	body_parts_covered = CHEST|GROIN|LEGS|FEET|ARMS|HANDS
	flags_inv = HIDEGLOVES|HIDEJUMPSUIT
	w_class = WEIGHT_CLASS_BULKY

/datum/crafting_recipe/cp13_water_suit
	name = "Водный скафандр скреллорида"
	result = /obj/item/clothing/suit/cp13_water
	time = 8 SECONDS
	reqs = list(
		/obj/item/stack/sheet/cloth = 3,
		/obj/item/stack/sheet/plastic = 2,
		/obj/item/stack/cable_coil = 2,
		/datum/reagent/water = 50,
	)
	category = CAT_CLOTHING

/mob/living/carbon/proc/cp13_wet_environment()
	var/mob/living/carbon/human/wearer = src
	return is_water_turf(loc) || (istype(wearer) && istype(wearer.wear_suit, /obj/item/clothing/suit/cp13_water))

/obj/item/organ/cp13_bladder/on_life(seconds_per_tick)
	. = ..()
	if(!cp13_working())
		return
	if(owner.cp13_wet_environment() && owner.cp13_has(ORGAN_SLOT_SKIN, /obj/item/organ/biogenic_skin/cp13_mucous))
		moisture = min(60, moisture + 3 * seconds_per_tick)
	else
		moisture = max(0, moisture - seconds_per_tick)

/obj/item/organ/biogenic_skin/cp13_mucous
	name = "слизистая кожа скреллорида"
	desc = "В воде наполняет водяной пузырь. Полного запаса хватает на минуту на суше."

/obj/item/organ/lungs/skrell/cp13_gills
	name = "жабры скреллорида"
	desc = "Под водой ускоряют восстановление дыхания, выносливости и энергии. На суше используют влагу из водяного пузыря."
	organ_traits = list(TRAIT_SWIMMER, TRAIT_NODROWN)

/obj/item/organ/lungs/skrell/cp13_gills/proc/moist()
	if(owner.cp13_wet_environment())
		return TRUE
	var/obj/item/organ/cp13_bladder/bladder = owner.get_organ_slot("cp13_bladder")
	return istype(bladder) && bladder.cp13_working() && bladder.moisture > 0

/obj/item/organ/lungs/skrell/cp13_gills/on_life(seconds_per_tick)
	. = ..()
	if(!cp13_working() || owner.stat == DEAD || !moist())
		return
	if(owner.cp13_wet_environment())
		owner.adjust_oxy_loss(-2 * seconds_per_tick)

/mob/living/proc/cp13_dry_gills()
	if(!iscarbon(src))
		return FALSE
	var/mob/living/carbon/host = src
	var/obj/item/organ/lungs/skrell/cp13_gills/gills = host.get_organ_slot(ORGAN_SLOT_LUNGS)
	return istype(gills) && gills.cp13_working() && !gills.moist()

/obj/item/organ/cp13_throat
	name = "горловой мешок"
	desc = "Вмещает один небольшой предмет. Пустой мешок можно раздуть для усиления следующего удара."
	slot = "cp13_throat"
	zone = BODY_ZONE_HEAD
	icon_state = "lungs"
	actions_types = list(/datum/action/item_action/organ_action/cp13_pouch, /datum/action/item_action/organ_action/cp13_inflate)
	var/obj/item/stored
	var/inflated = FALSE
	COOLDOWN_DECLARE(inflate_delay)

/datum/action/item_action/organ_action/cp13_pouch
	name = "Горловой карман"
	desc = "Убрать небольшой предмет из активной руки или достать его пустой рукой."

/datum/action/item_action/organ_action/cp13_inflate
	name = "Раздуть горловой мешок"
	desc = "Потратить 20 единиц сытости, чтобы следующий удар рукой или ногой нанёс двойной урон. Перерыв 15 секунд с момента попадания."

/obj/item/organ/cp13_throat/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignal(organ_owner, COMSIG_HUMAN_PUNCHED, PROC_REF(enhance_strike))

/obj/item/organ/cp13_throat/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_HUMAN_PUNCHED)
	inflated = FALSE
	if(!QDELETED(stored) && stored.loc == src)
		stored.forceMove(organ_owner.drop_location())
	stored = null
	return ..()

/obj/item/organ/cp13_throat/ui_action_click(mob/user, datum/action/source)
	if(user != owner || !cp13_working() || owner.incapacitated)
		return FALSE
	if(istype(source, /datum/action/item_action/organ_action/cp13_inflate))
		if(inflated || !QDELETED(stored) || owner.satiety < 20 || !COOLDOWN_FINISHED(src, inflate_delay))
			return FALSE
		if(owner.adjust_satiation(-20) != -20)
			return FALSE
		inflated = TRUE
		owner.visible_message(span_notice("[owner] раздувает горловой мешок."))
		return TRUE
	var/obj/item/held = owner.get_active_held_item()
	if(inflated || owner.is_mouth_covered())
		return FALSE
	if(!QDELETED(stored) && stored.loc == src)
		if(held || !owner.put_in_hands(stored))
			return FALSE
		stored = null
		return TRUE
	if(!held || held.w_class > WEIGHT_CLASS_SMALL || (held.obj_flags & ABSTRACT) || istype(held, /obj/item/storage))
		return FALSE
	if(!owner.transferItemToLoc(held, src))
		return FALSE
	stored = held
	return TRUE

/obj/item/organ/cp13_throat/proc/enhance_strike(mob/living/carbon/attacker, mob/living/target, strike_damage, attack_type, obj/item/bodypart/affecting, final_armor_block, kicking, limb_sharpness)
	SIGNAL_HANDLER
	if(!inflated || !cp13_working() || QDELETED(target) || strike_damage <= 0 || final_armor_block >= 100)
		return
	inflated = FALSE
	COOLDOWN_START(src, inflate_delay, 15 SECONDS)
	target.apply_damage(strike_damage, attack_type, affecting, final_armor_block, sharpness = limb_sharpness)

/// Synthetic organs have no implant flags. They work without a neural controller.
/datum/blood_type/cp13_coolant
	name = "Охладитель"
	dna_string = "Coolant"
	color = "#57e6ee"
	reagent_type = /datum/reagent/water
	restoration_chem = /datum/reagent/water
	blood_flags = BLOOD_COVER_ALL

/datum/species/ipc/cp13_anatomy()
	return list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain/cybernetic/cp13_ipc_core,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/robotic/cp13_ipc,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cybernetic/cp13_ipc,
		ORGAN_SLOT_TONGUE = null,
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cp13_ipc_battery,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cybernetic/cp13_ipc,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/cybernetic/cp13_ipc,
		ORGAN_SLOT_STOMACH = null,
		ORGAN_SLOT_APPENDIX = null,
		"cp13_nose" = null,
	)

/obj/item/organ/eyes/robotic/cp13_ipc
	name = "оптический блок КПБ"

/obj/item/organ/ears/cybernetic/cp13_ipc
	name = "акустический блок КПБ"
	desc = "Единый модуль слуха и голосового синтеза."
	cp13_functions = list(ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/cp13_ipc)

/obj/item/organ/tongue/cp13_ipc
	parent_type = /obj/item/organ/tongue/robot
	name = "голосовой выход КПБ"

/obj/item/organ/liver/cybernetic/cp13_ipc
	name = "циркуляционная помпа КПБ"
	chromity_overheat = 0
	implant_flags = NONE

/obj/item/organ/lungs/cybernetic/cp13_ipc
	name = "охладитель КПБ"
	chromity_overheat = 0
	implant_flags = NONE

/obj/item/organ/heart/cp13_ipc_battery/emp_act(severity)
	. = ..()
	if(!owner || (. & EMP_PROTECT_SELF))
		return
	owner.Stun(2 SECONDS)
	owner.adjust_confusion_up_to(5 SECONDS, 10 SECONDS)

/datum/species/vox/cp13_anatomy()
	return list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain/cybernetic/cp13_vox,
		ORGAN_SLOT_EARS = null,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/robotic/cp13_vox,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/cp13_vox,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cybernetic/cp13_vox,
		ORGAN_SLOT_LIVER = null,
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cybernetic/cp13_vox,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/cybernetic/cp13_vox,
		ORGAN_SLOT_APPENDIX = null,
		"cp13_nose" = null,
	)

/obj/item/organ/tongue/cp13_vox
	name = "синтезатор речи воксида"
	organ_flags = ORGAN_ROBOTIC
	icon_state = "tonguerobot"

/obj/item/organ/eyes/robotic/cp13_vox
	name = "оптика воксида"

/// The hive processor helps with timing but never grants a free dodge or a perk.
/mob/living/proc/cp13_vox_reflex_bonus()
	var/mob/living/carbon/human/host = src
	if(!istype(host) || !is_species(host, /datum/species/vox))
		return 0
	return host.cp13_has(ORGAN_SLOT_BRAIN, /obj/item/organ/brain/cybernetic/cp13_vox) ? 5 : 0

/obj/item/organ/heart/cybernetic/cp13_vox
	name = "реактор воксида"
	chromity_overheat = 0
	implant_flags = NONE

/obj/item/organ/lungs/cybernetic/cp13_vox
	name = "радиатор воксида"
	chromity_overheat = 0
	implant_flags = NONE

/obj/item/organ/ears/cybernetic/cp13_vox
	name = "слуховой вход роя"

/obj/item/organ/brain/cybernetic/cp13_vox
	name = "роевой мозг воксида"
	desc = "Совмещает процессор, слуховой блок и канал связи с другими носителями."
	cp13_functions = list(ORGAN_SLOT_EARS = /obj/item/organ/ears/cybernetic/cp13_vox)
	actions_types = list(/datum/action/item_action/organ_action/cp13_hive)
	COOLDOWN_DECLARE(transmit_delay)

/datum/action/item_action/organ_action/cp13_hive
	name = "Связь с роем"
	desc = "Передать сообщение носителям исправных роевых мозгов."

/obj/item/organ/brain/cybernetic/cp13_vox/ui_action_click(mob/user, datum/action/source)
	if(user != owner || !cp13_working() || owner.stat != CONSCIOUS || !COOLDOWN_FINISHED(src, transmit_delay))
		return FALSE
	var/message = tgui_input_text(user, "Сообщение рою", "Связь с роем", max_length = 180)
	if(!message || user != owner || !cp13_working() || owner.stat != CONSCIOUS || !COOLDOWN_FINISHED(src, transmit_delay))
		return FALSE
	if(user.client?.prefs?.muted & MUTE_IC)
		return FALSE
	COOLDOWN_START(src, transmit_delay, 2 SECONDS)
	user.log_talk(message, LOG_SAY, tag = "Vox")
	var/transmission = span_robot("[html_encode(user.real_name)] (рой) — [html_encode(message)]")
	for(var/mob/living/carbon/peer in GLOB.player_list)
		if(peer.stat == CONSCIOUS && peer.cp13_has(ORGAN_SLOT_BRAIN, type))
			to_chat(peer, transmission)
	return TRUE

/obj/item/organ/liver/cybernetic/cp13_vox
	name = "фильтр микрофабрики"
	chromity_overheat = 0
	implant_flags = NONE

/obj/item/organ/stomach/cybernetic/cp13_vox
	name = "микрофабрика воксида"
	desc = "Печатает детали из железа. Перерабатывает запчасти и чипы для ремонта тела."
	cp13_functions = list(ORGAN_SLOT_LIVER = /obj/item/organ/liver/cybernetic/cp13_vox)
	actions_types = list(/datum/action/item_action/organ_action/cp13_vox_print)
	implant_flags = NONE

/datum/action/item_action/organ_action/cp13_vox_print
	name = "Напечатать деталь"
	desc = "Из листа железа получится деталь второго уровня. Каждую минуту в работающей машине она может взорваться."

/obj/item/organ/stomach/cybernetic/cp13_vox/ui_action_click(mob/user, datum/action/source)
	if(user != owner || !cp13_working() || owner.incapacitated)
		return FALSE
	var/obj/item/stack/sheet/iron/iron = owner.get_active_held_item()
	if(!istype(iron))
		owner.balloon_alert(owner, "возьмите железо")
		return FALSE
	var/static/list/recipes = list(
		"Конденсатор" = /obj/item/stock_parts/capacitor/adv/cp13_vox,
		"Сканирующий модуль" = /obj/item/stock_parts/scanning_module/adv/cp13_vox,
		"Микросерво" = /obj/item/stock_parts/servo/nano/cp13_vox,
		"Микролазер" = /obj/item/stock_parts/micro_laser/high/cp13_vox,
		"Контейнер материи" = /obj/item/stock_parts/matter_bin/adv/cp13_vox,
	)
	var/choice = tgui_input_list(user, "Выберите деталь. Риск взрыва после установки — 3% в минуту.", name, recipes)
	var/path = recipes[choice]
	if(!path || owner != user || !cp13_working() || owner.get_active_held_item() != iron)
		return FALSE
	if(!do_after(user, 5 SECONDS, target = iron) || owner != user || !cp13_working() || owner.get_active_held_item() != iron || !iron.use(1))
		return FALSE
	var/obj/item/stock_parts/part = new path(owner.drop_location())
	owner.put_in_hands(part)
	return TRUE

// Frames and RPEDs discard the physical item. Dedicated singleton types
// preserve the rating and provenance through assembly and disassembly.
/datum/stock_part
	var/cp13_unstable = FALSE

/datum/stock_part/capacitor/tier2/cp13_vox
	physical_object_type = /obj/item/stock_parts/capacitor/adv/cp13_vox
	cp13_unstable = TRUE

/datum/stock_part/scanning_module/tier2/cp13_vox
	physical_object_type = /obj/item/stock_parts/scanning_module/adv/cp13_vox
	cp13_unstable = TRUE

/datum/stock_part/servo/tier2/cp13_vox
	physical_object_type = /obj/item/stock_parts/servo/nano/cp13_vox
	cp13_unstable = TRUE

/datum/stock_part/micro_laser/tier2/cp13_vox
	physical_object_type = /obj/item/stock_parts/micro_laser/high/cp13_vox
	cp13_unstable = TRUE

/datum/stock_part/matter_bin/tier2/cp13_vox
	physical_object_type = /obj/item/stock_parts/matter_bin/adv/cp13_vox
	cp13_unstable = TRUE

/obj/item/stock_parts/capacitor/adv/cp13_vox
	name = "нестабильный конденсатор"
	desc = "Деталь Т2 микрофабрики воксида. После установки риск взрыва составляет 3% в минуту."

/obj/item/stock_parts/scanning_module/adv/cp13_vox
	name = "нестабильный сканирующий модуль"
	desc = "Деталь Т2 микрофабрики воксида. После установки риск взрыва составляет 3% в минуту."

/obj/item/stock_parts/servo/nano/cp13_vox
	name = "нестабильный сервопривод"
	desc = "Деталь Т2 микрофабрики воксида. После установки риск взрыва составляет 3% в минуту."

/obj/item/stock_parts/micro_laser/high/cp13_vox
	name = "нестабильный микролазер"
	desc = "Деталь Т2 микрофабрики воксида. После установки риск взрыва составляет 3% в минуту."

/obj/item/stock_parts/matter_bin/adv/cp13_vox
	name = "нестабильный контейнер материи"
	desc = "Деталь Т2 микрофабрики воксида. После установки риск взрыва составляет 3% в минуту."

/obj/machinery
	/// Risk belongs to the machine. Stock part datums are shared across the world.
	var/cp13_vox_part_timer

/obj/machinery/proc/cp13_update_vox_timer(has_unstable)
	if(!has_unstable)
		if(cp13_vox_part_timer)
			deltimer(cp13_vox_part_timer)
			cp13_vox_part_timer = null
	else if(!cp13_vox_part_timer && !QDELETED(src))
		cp13_vox_part_timer = addtimer(CALLBACK(src, PROC_REF(cp13_vox_part_tick)), 1 MINUTES, TIMER_STOPPABLE)

/obj/machinery/proc/cp13_vox_part_tick()
	cp13_vox_part_timer = null
	var/failed = 0
	var/remaining = FALSE
	// Two identical components can refer to the same singleton. Roll once
	// per occupied slot, cutting only that slot on failure.
	for(var/i = length(component_parts), i >= 1, i--)
		var/datum/stock_part/part = component_parts[i]
		var/obj/item/stock_parts/physical
		if(istype(part, /obj/item/stock_parts))
			physical = part
			part = GLOB.stock_part_datums_per_object[physical.type]
		if(!istype(part) || !part.cp13_unstable)
			continue
		if(!prob(3))
			remaining = TRUE
			continue
		component_parts.Cut(i, i+1)
		var/wear_key = physical || part
		if(cyberpunk_component_wear && !(wear_key in component_parts))
			cyberpunk_component_wear -= wear_key
		if(physical)
			qdel(physical)
		failed++
	if(!failed)
		cp13_update_vox_timer(remaining)
		return
	recalculate_cyberpunk_machine_wear()
	RefreshParts()
	visible_message(span_danger("В [src] взрываются нестабильные детали!"))
	for(var/i in 1 to failed)
		explosion(src, light_impact_range = 1, flash_range = 1)

/// The original external antenna overlay remains cosmetic. Smell and hearing
/// travel together with the physical sensory organ in the ears slot.
/datum/species/moth/cp13_anatomy()
	return list(
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cp13_antennae,
		"cp13_nose" = null,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/moth/cp13_facets,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_textile,
		ORGAN_SLOT_EXTERNAL_WINGS = /obj/item/organ/wings/moth/cp13,
		"cp13_shoulders" = /obj/item/organ/cp13_shoulders,
		"cp13_silk" = /obj/item/organ/cp13_silk,
	)

/obj/item/organ/ears/cp13_antennae
	name = "чувствительные усики мольперсона"
	desc = "Улавливают звуки и запахи."
	cp13_functions = list("cp13_nose" = /obj/item/organ/cp13_nose)

/obj/item/organ/eyes/moth/cp13_facets
	name = "фасеточные глаза мольперсона"

/obj/item/organ/stomach/cp13_textile
	name = "текстильный желудок"
	desc = "Перерабатывает ткань в питательные вещества и восполняет запас сил."

/obj/item/organ/stomach/cp13_textile/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignal(organ_owner, COMSIG_LIVING_EAT_FOOD, PROC_REF(digest_clothing))

/obj/item/organ/stomach/cp13_textile/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_LIVING_EAT_FOOD)
	return ..()

/obj/item/organ/stomach/cp13_textile/proc/digest_clothing(mob/living/carbon/eater, obj/item/food/food)
	SIGNAL_HANDLER
	if(!istype(food, /obj/item/food/clothing) || !cp13_working())
		return
	eater.heal_bodypart_damage(2, 2)
	eater.adjust_stamina(5)
	eater.adjust_energy_pool(5)
	eater.adjust_satiation(5)

/obj/item/organ/cp13_shoulders
	name = "нижний плечевой пояс"
	desc = "Даёт вторую пару рук. При извлечении предметы из дополнительных рук выпадают."
	slot = "cp13_shoulders"
	icon_state = "heart-on"
	zone = BODY_ZONE_CHEST
	var/granted_arms = FALSE

/obj/item/organ/cp13_shoulders/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	if(!ishuman(organ_owner) || length(organ_owner.held_items) != 2)
		return
	organ_owner.change_number_of_hands(4)
	granted_arms = TRUE

/obj/item/organ/cp13_shoulders/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	var/mob/living/carbon/human/human = organ_owner
	if(!granted_arms || !istype(human) || QDELETED(human) || length(human.held_items) != 4)
		return
	granted_arms = FALSE
	// change_number_of_hands(2) also dismembers hand 2. Remove only our extra
	// slots, allowing either arm to be absent after combat or a species swap.
	for(var/index in 3 to 4)
		if(human.held_items[index])
			human.dropItemToGround(human.held_items[index], force = TRUE)
		var/obj/item/bodypart/arm/arm = human.hand_bodyparts[index]
		if(QDELETED(arm))
			continue
		arm.drop_limb(special = TRUE)
		qdel(arm)
	human.held_items.len = 2
	human.hand_bodyparts.len = 2
	if(human.active_hand_index > 2)
		human.active_hand_index = 1
	human.hud_used?.build_hand_slots(update_hud = TRUE)

/obj/item/organ/wings/moth/cp13
	name = "крылья мольперсона"
	actions_types = list(/datum/action/item_action/organ_action/cp13_moth_flight)
	var/airborne = FALSE

/datum/action/item_action/organ_action/cp13_moth_flight
	name = "Взлететь или приземлиться"
	desc = "Полёт требует неповреждённых крыльев и расходует выносливость."

/obj/item/organ/wings/moth/cp13/proc/can_take_off()
	return cp13_working() && !burnt && owner.stat == CONSCIOUS && !owner.buckled && owner.body_position != LYING_DOWN && !(owner.obscured_slots & HIDEMUTWINGS) && !is_vacuum_turf(get_turf(owner))

/obj/item/organ/wings/moth/cp13/ui_action_click(mob/user, datum/action/source)
	if(user != owner)
		return FALSE
	if(airborne)
		land(owner)
		return TRUE
	if(!can_take_off() || !owner.spend_stamina(3, "flight"))
		return FALSE
	airborne = TRUE
	ADD_TRAIT(owner, TRAIT_MOVE_FLYING, REF(src))
	return TRUE

/obj/item/organ/wings/moth/cp13/proc/land(mob/living/carbon/recipient)
	if(airborne)
		REMOVE_TRAIT(recipient, TRAIT_MOVE_FLYING, REF(src))
		airborne = FALSE

/obj/item/organ/wings/moth/cp13/on_life(seconds_per_tick)
	. = ..()
	if(airborne && (!can_take_off() || !owner.spend_stamina(2 * seconds_per_tick, "flight")))
		land(owner)

/obj/item/organ/wings/moth/cp13/burn_wings()
	land(owner)
	return ..()

/obj/item/organ/wings/moth/cp13/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	land(organ_owner)
	return ..()

/obj/item/organ/cp13_silk
	name = "шёлковая железа"
	desc = "Плетёт кокон, в котором восстанавливаются обгоревшие крылья."
	slot = "cp13_silk"
	icon_state = "appendix"
	zone = BODY_ZONE_CHEST
	actions_types = list(/datum/action/item_action/organ_action/cp13_silk)

/datum/action/item_action/organ_action/cp13_silk
	name = "Сплести кокон"
	desc = "Восстановить обгоревшие крылья за 20 секунд. Разрушение кокона прерывает восстановление."

/obj/item/organ/cp13_silk/ui_action_click(mob/user, datum/action/source)
	if(user != owner || !cp13_working() || !isturf(owner.loc) || owner.on_fire || owner.incapacitated || owner.buckled)
		return FALSE
	var/obj/item/organ/wings/moth/wings = owner.get_organ_slot(ORGAN_SLOT_EXTERNAL_WINGS)
	if(!istype(wings) || !wings.burnt)
		return FALSE
	var/obj/structure/spider/cocoon/silk = new(owner.loc)
	silk.name = "кокон мольперсона"
	owner.forceMove(silk)
	var/success = do_after(user, 20 SECONDS, target = silk) && !QDELETED(silk) && user.loc == silk && owner == user && cp13_working() && !QDELETED(wings) && wings.owner == owner
	if(success)
		wings.heal_wings(owner, HEAL_ORGANS)
	if(!QDELETED(silk))
		qdel(silk)
	return success
