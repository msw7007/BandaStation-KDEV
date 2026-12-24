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
	cyberpunk_species_trait = "Дышит под водой и приспособлен к плаванию."

/datum/species/moth
	cyberpunk_species_family = "Крылатые"
	cyberpunk_species_trait = "Целые крылья дают дополнительное время для манёвра при падении."

/datum/species/android
	cyberpunk_species_family = "Синтетики"
	cyberpunk_species_trait = "Модульное синтетическое тело с заменяемыми деталями."

/datum/species/cp13_dwarf
	name = "Дварф"
	id = "cp13_dwarf"
	cyberpunk_species_family = "Людоподобные"
	cyberpunk_species_trait = "Получает меньше физического урона. Пиво восстанавливает объём крови."
	cyberpunk_brute_multiplier = 0.85
	cyberpunk_sprite_width = 1.08
	cyberpunk_sprite_height = 0.84
	exotic_bloodtype = "Пиво"
	inherent_traits = list(TRAIT_USES_SKINTONES)

/datum/species/cp13_dwarf/get_species_description()
	return "Низкорослые крепкие гуманоиды. Лучше переносят физические травмы, а пиво восстанавливает им объём крови."

/datum/species/cp13_dwarf/get_species_lore()
	return list("В ремонтных мастерских Брайт Сити дварфы держат запас пива сразу в двух местах: за барной стойкой и рядом с аптечкой.")

/datum/species/vox
	name = "Вокс-кобольд"
	id = "vox"
	cyberpunk_species_family = "Крылатые"
	cyberpunk_sprite_height = 0.86
	cyberpunk_species_trait = "Ест металл и пролезает в узкие сервисные проёмы."
	cyberpunk_species_actions = list(/datum/action/cooldown/cp13_metal_meal)
	inherent_traits = list(TRAIT_MUTANT_COLORS)
	mutant_organs = list(/obj/item/organ/wings/cp13_vox = /datum/sprite_accessory/wings/angel::name)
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
	return "Невысокие крылатые гуманоиды с клювом и способностью есть металл."

/datum/species/vox/get_species_lore()
	return list("Воксы-кобольды охотно берутся за работы в тесных сервисных шахтах. На складах после их смены часто недосчитываются обрезков металла.")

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
	cyberpunk_species_trait = "Синтетическое тело с батареей, внешней зарядкой и ручным перезапуском."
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
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/chest/vox
	limb_id = "vox"
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/arm/left/vox
	limb_id = "vox"
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/arm/right/vox
	limb_id = "vox"
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/leg/left/vox
	limb_id = "vox"
	icon_greyscale = 'icons/bandastation/mob/species/vox/bodyparts.dmi'
	is_dimorphic = FALSE

/obj/item/bodypart/leg/right/vox
	limb_id = "vox"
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
	return istype(receiver, /mob/living/carbon/human/species/ipc_chassis) && is_species(receiver, /datum/species/ipc) && ..()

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
	cyberpunk_species_trait = "Кристаллическое тело с повышенным пределом хромирования."
	cyberpunk_chromity_bonus = 12
	cyberpunk_genetic_stress = 0.75
	cyberpunk_species_actions = null
	fixed_mut_color = "#8752ab"

/datum/species/cp13_axian/phoronoid
	name = "Фороноид"
	id = "cp13_phoronoid"
	examine_limb_id = "cp13_axian"
	changesource_flags = MIRROR_BADMIN
	cyberpunk_species_family = "Аквариусы"
	cyberpunk_species_trait = "Не горит, не испытывает голод, приспособлен к форону."
	inherent_traits = list(TRAIT_MUTANT_COLORS, TRAIT_FIXED_MUTANT_COLORS, TRAIT_NODROWN, TRAIT_SWIMMER, TRAIT_NOHUNGER, TRAIT_NOFIRE, TRAIT_PLASMA_LOVER_METABOLISM, TRAIT_NO_PLASMA_TRANSFORM)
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
	cyberpunk_species_trait = "Панцирь снижает физический урон на 15%."
	cyberpunk_brute_multiplier = 0.85
	cyberpunk_sprite_width = 1.10
	cyberpunk_sprite_height = 0.93

/datum/species/fly/cp13_arachnoid
	name = "Арахноид"
	id = "cp13_arachnoid"
	changesource_flags = MIRROR_BADMIN
	examine_limb_id = SPECIES_FLYPERSON
	cyberpunk_species_family = "Геннодестабильные"
	cyberpunk_species_trait = "Повышенный предел хромирования. Мутации сильнее снижают гуманоидность."
	cyberpunk_chromity_bonus = 8
	cyberpunk_genetic_stress = 1.25
	cyberpunk_sprite_height = 1.08

/datum/species/resomi/cp13_rezomer
	name = "Резомер"
	id = "cp13_rezomer"
	changesource_flags = MIRROR_BADMIN
	examine_limb_id = "resomi"
	cyberpunk_species_family = "Геннодестабильные"
	cyberpunk_species_trait = "Небольшое тело. Может перешагивать через столы."
	cyberpunk_sprite_height = 0.90
