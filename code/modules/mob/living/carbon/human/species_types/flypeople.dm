/datum/species/fly
	cyberpunk_species_trait = "Фасеточные глаза замечают движение. Крылатый покров ускоряет шаг и позволяет летать. Зоб переваривает только мусор из активной руки. На 30% меньше урона от токсинов и удушья."
	name = "Flyperson"
	plural_form = "Flypeople"
	id = SPECIES_FLYPERSON
	inherent_biotypes = MOB_ORGANIC|MOB_HUMANOID|MOB_BUG
	meat = /obj/item/food/meat/slab/human/mutant/fly
	mutanteyes = /obj/item/organ/eyes/fly
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_PRIDE | MIRROR_MAGIC | RACE_SWAP | ERT_SPAWN | SLIME_EXTRACT
	species_language_holder = /datum/language_holder/fly
	payday_modifier = 1.0

	mutanttongue = /obj/item/organ/tongue/fly
	mutantheart = /obj/item/organ/heart/fly
	mutantlungs = /obj/item/organ/lungs/fly
	mutantliver = /obj/item/organ/liver/fly
	mutantstomach = /obj/item/organ/stomach/fly
	mutantappendix = /obj/item/organ/appendix/fly
	mutant_organs = list(/obj/item/organ/fly, /obj/item/organ/fly/groin)

	bodypart_overrides = list(
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/fly,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/fly,
		BODY_ZONE_HEAD = /obj/item/bodypart/head/fly,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/fly,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/fly,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/fly,
	)

/datum/species/fly/get_physical_attributes()
	return "These hideous creatures suffer from pesticide immensely, eat waste, and are incredibly vulnerable to bright lights. They do have wings though."

/datum/species/fly/get_species_description()
	return "With no official documentation or knowledge of the origin of \
		this species, they remain a mystery to most. Any and all rumours among \
		Nanotrasen staff regarding flypeople are often quickly silenced by high \
		ranking staff or officials."

/datum/species/fly/get_species_lore()
	return list(
		"Flypeople are a curious species with a striking resemblance to the insect order of Diptera, \
		commonly known as flies. With no publically known origin, flypeople are rumored to be a side effect of bluespace travel, \
		despite statements from Nanotrasen officials.",

		"Little is known about the origins of this race, \
		however they posess the ability to communicate with giant spiders, originally discovered in the Australicus sector \
		and now a common occurence in black markets as a result of a breakthrough in syndicate bioweapon research.",

		"Flypeople are often feared or avoided among other species, their appearance often described as unclean or frightening in some cases, \
		and their eating habits even more so with an insufferable accent to top it off.",
	)

/datum/species/fly/create_pref_unique_perks()
	var/list/to_add = list()

	to_add += list(
		list(
			SPECIES_PERK_TYPE = SPECIES_POSITIVE_PERK,
			SPECIES_PERK_ICON = "grin-tongue",
			SPECIES_PERK_NAME = "Uncanny Digestive System",
			SPECIES_PERK_DESC = "Flypeople regurgitate their stomach contents and drink it \
				off the floor to eat and drink with little care for taste, favoring gross foods.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEGATIVE_PERK,
			SPECIES_PERK_ICON = "fist-raised",
			SPECIES_PERK_NAME = "Insectoid Biology",
			SPECIES_PERK_DESC = "Fly swatters will deal significantly higher amounts of damage to a Flyperson.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEGATIVE_PERK,
			SPECIES_PERK_ICON = "sun",
			SPECIES_PERK_NAME = "Radial Eyesight",
			SPECIES_PERK_DESC = "Flypeople can be flashed from all angles.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEGATIVE_PERK,
			SPECIES_PERK_ICON = "briefcase-medical",
			SPECIES_PERK_NAME = "Weird Organs",
			SPECIES_PERK_DESC = "Flypeople take specialized medical knowledge to be \
				treated. Their organs are disfigured and organ manipulation can be interesting...",
		),
	)

	return to_add

/datum/species/fly/cp13_anatomy()
	return list(
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/fly/cp13_facets,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/fly/cp13_proboscis,
		"cp13_nose" = null,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_crop,
		ORGAN_SLOT_STOMACH = null,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_tracheae/winged,
		ORGAN_SLOT_LUNGS = null,
	)

/obj/item/organ/tongue/fly/cp13_proboscis
	name = "хоботок челомуха"
	cp13_functions = list("cp13_nose" = /obj/item/organ/cp13_nose)

/obj/item/organ/liver/cp13_crop
	name = "пищеварительный зоб челомуха"
	desc = "Заменяет желудок и печень. Питается мусором из активной руки, снижает токсический урон на 30%."
	cp13_functions = list(ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/fly)
	actions_types = list(/datum/action/item_action/organ_action/cp13_eat_trash)

/datum/action/item_action/organ_action/cp13_eat_trash
	name = "Переварить мусор"
	desc = "Съесть обёртку или другой мусор в активной руке. Восполняет 35 сытости."

/obj/item/organ/liver/cp13_crop/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	RegisterSignal(recipient, COMSIG_CARBON_ATTEMPT_EAT, PROC_REF(reject_food))

/obj/item/organ/liver/cp13_crop/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	UnregisterSignal(recipient, COMSIG_CARBON_ATTEMPT_EAT)
	return ..()

/obj/item/organ/liver/cp13_crop/proc/reject_food(mob/living/carbon/eater, atom/food)
	SIGNAL_HANDLER
	eater.balloon_alert(eater, "зоб принимает только мусор")
	return BLOCK_EAT_ATTEMPT

/obj/item/organ/liver/cp13_crop/ui_action_click(mob/user, datum/action/source)
	if(!cp13_working() || user != owner || owner.stat != CONSCIOUS || owner.incapacitated || owner.is_mouth_covered())
		return FALSE
	var/obj/item/trash/waste = owner.get_active_held_item()
	if(!istype(waste) || length(waste.contents) || (waste.flags_1 & HOLOGRAM_1))
		owner.balloon_alert(owner, "возьмите мусор в руку")
		return FALSE
	if(!owner.temporarilyRemoveItemFromInventory(waste))
		return FALSE
	owner.visible_message(span_notice("[owner] с хрустом пережёвывает [waste]."))
	qdel(waste)
	owner.adjust_satiation(35)
	return TRUE

/obj/item/organ/biogenic_skin/cp13_tracheae
	name = "трахейный покров челомуха"
	cp13_functions = list(ORGAN_SLOT_LUNGS = /obj/item/organ/lungs)

/obj/item/organ/biogenic_skin/cp13_tracheae/winged
	name = "крылатый покров челомуха"
	desc = "Ускоряет движение. Дыхальца уменьшают урон от удушья на 30%."
	actions_types = list(/datum/action/item_action/organ_action/cp13_fly_flight)
	var/airborne = FALSE

/datum/movespeed_modifier/cp13_fly
	multiplicative_slowdown = -0.15

/datum/action/item_action/organ_action/cp13_fly_flight
	name = "Взлететь или приземлиться"
	desc = "Взлёт стоит 3 выносливости. Полёт тратит ещё 2 в секунду."

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/proc/can_fly()
	return cp13_working() && owner.stat == CONSCIOUS && !owner.buckled && owner.body_position != LYING_DOWN && !(owner.obscured_slots & HIDEMUTWINGS) && !is_vacuum_turf(get_turf(owner))

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/proc/land(mob/living/carbon/recipient)
	if(airborne)
		REMOVE_TRAIT(recipient, TRAIT_MOVE_FLYING, REF(src))
		airborne = FALSE

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/ui_action_click(mob/user, datum/action/source)
	if(user != owner || !owner)
		return FALSE
	if(airborne)
		land(owner)
		return TRUE
	if(!can_fly() || !owner.spend_stamina(3, "flight"))
		return FALSE
	ADD_TRAIT(owner, TRAIT_MOVE_FLYING, REF(src))
	airborne = TRUE
	return TRUE

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	if(cp13_working())
		recipient.add_movespeed_modifier(/datum/movespeed_modifier/cp13_fly)

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	land(recipient)
	recipient.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_fly)
	return ..()

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/on_begin_failure()
	. = ..()
	if(owner)
		land(owner)
		owner.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_fly)

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/on_failure_recovery()
	. = ..()
	if(cp13_working())
		owner.add_movespeed_modifier(/datum/movespeed_modifier/cp13_fly)

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/on_life(seconds_per_tick)
	. = ..()
	if(airborne && (!can_fly() || !owner.spend_stamina(2 * seconds_per_tick, "flight")))
		land(owner)

/obj/item/organ/biogenic_skin/cp13_tracheae/winged/on_death(seconds_per_tick)
	land(owner)
	return ..()

/obj/item/organ/eyes/fly/cp13_facets
	name = "фасеточные глаза"
	actions_types = list(/datum/action/item_action/organ_action/cp13_motion)

/datum/action/item_action/organ_action/cp13_motion
	name = "Уловить движение"
	desc = "Отмечает направление движения существ, которые сместились за секунду в поле зрения."

/obj/item/organ/eyes/fly/cp13_facets/ui_action_click()
	if(!cp13_working() || owner.stat != CONSCIOUS || owner.is_blind())
		return FALSE
	var/mob/living/carbon/watcher = owner
	var/list/positions = list()
	for(var/mob/living/subject in view(6, watcher))
		if(subject != watcher && subject.alpha >= 160)
			positions[subject] = get_turf(subject)
	if(!do_after(watcher, 1 SECONDS, target = watcher) || owner != watcher || !cp13_working() || watcher.is_blind())
		return FALSE
	var/count = 0
	for(var/mob/living/subject in view(6, watcher))
		if(positions[subject] && positions[subject] != get_turf(subject) && subject.alpha >= 160)
			count++
			to_chat(watcher, span_notice("Движение на [dir2text(get_dir(watcher, subject))], дистанция [get_dist(watcher, subject)]."))
	if(!count)
		watcher.balloon_alert(watcher, "движения нет")
	return TRUE

/datum/species/fly/cp13_kidran/cp13_anatomy()
	return list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_herbivore,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes,
		ORGAN_SLOT_APPENDIX = null, ORGAN_SLOT_LUNGS = null,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_tracheae/carapace,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cp13_kidran_antennae,
		"cp13_nose" = null,
		"cp13_molt" = /obj/item/organ/cp13_molt,
		"cp13_hive" = /obj/item/organ/cp13_hive,
	)

/datum/species/fly/cp13_arachnoid/cp13_anatomy()
	return list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach,
		ORGAN_SLOT_APPENDIX = null,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/cp13_octet,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/cp13_chelicerae,
		"cp13_hive" = /obj/item/organ/cp13_hive,
		"cp13_spinner" = /obj/item/organ/cp13_spinner,
		"cp13_blade_left" = /obj/item/organ/cp13_blade,
		"cp13_blade_right" = /obj/item/organ/cp13_blade/right,
	)

/obj/item/organ/ears/cp13_kidran_antennae
	name = "слуховые усики кидрана"
	cp13_functions = list("cp13_nose" = /obj/item/organ/cp13_nose)

/obj/item/organ/cp13_hive
	name = "роевой ганглий"
	slot = "cp13_hive"
	zone = BODY_ZONE_HEAD
	icon_state = "brain"
	actions_types = list(/datum/action/item_action/organ_action/cp13_hive)

/datum/action/item_action/organ_action/cp13_hive
	name = "Обратиться к рою"
	desc = "Мысленная связь с носителями роевого ганглия на этом уровне."

/obj/item/organ/cp13_hive/ui_action_click()
	if(!cp13_working() || owner.stat != CONSCIOUS || !owner.client || owner.client.prefs.muted & MUTE_IC)
		return FALSE
	var/mob/living/carbon/sender = owner
	var/words = tgui_input_text(sender, "Сообщение рою", name, max_length = 180)
	if(!length(words) || sender != owner || !cp13_working() || sender.stat != CONSCIOUS || !sender.client || sender.client.prefs.muted & MUTE_IC)
		return FALSE
	sender.log_talk(words, LOG_SAY, tag = "CP13 hive")
	for(var/mob/living/carbon/listener in GLOB.player_list)
		if(listener.z == sender.z && listener.stat == CONSCIOUS && listener.cp13_has(slot, /obj/item/organ/cp13_hive))
			to_chat(listener, span_notice("<b>Рой · [sender]</b> [html_encode(words)]"))
	return TRUE

/obj/item/organ/stomach/cp13_herbivore
	name = "растительный желудок кидрана"

/obj/item/organ/stomach/cp13_herbivore/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	RegisterSignal(receiver, COMSIG_CARBON_ATTEMPT_EAT, PROC_REF(check_diet))

/obj/item/organ/stomach/cp13_herbivore/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_CARBON_ATTEMPT_EAT)
	return ..()

/obj/item/organ/stomach/cp13_herbivore/proc/check_diet(mob/living/carbon/eater, obj/item/food/food)
	SIGNAL_HANDLER
	if(!istype(food) || !(food.foodtypes & (VEGETABLES | FRUIT | GRAIN | NUTS)) || (food.foodtypes & (MEAT | SEAFOOD)))
		eater.balloon_alert(eater, "нужна растительная пища")
		return BLOCK_EAT_ATTEMPT

/obj/item/organ/biogenic_skin/cp13_tracheae/carapace
	name = "хитиновый панцирь кидрана"
	desc = "Берёт на себя часть физических повреждений. Под панцирем расположены дыхальца."
	var/accelerated = FALSE

/datum/movespeed_modifier/cp13_chitin
	multiplicative_slowdown = -0.18

/obj/item/organ/biogenic_skin/cp13_tracheae/carapace/on_life(seconds_per_tick)
	. = ..()
	if(!owner)
		return
	if(owner.bodytemperature < T0C)
		owner.Sleeping(3 SECONDS)
	var/active = cp13_working() && owner.bodytemperature >= T0C
	if(active == accelerated)
		return
	accelerated = active
	if(active)
		owner.add_movespeed_modifier(/datum/movespeed_modifier/cp13_chitin)
	else
		owner.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_chitin)

/obj/item/organ/biogenic_skin/cp13_tracheae/carapace/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_MOB_AFTER_APPLY_DAMAGE)
	organ_owner.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_chitin)
	accelerated = FALSE
	return ..()

/obj/item/organ/biogenic_skin/cp13_tracheae/carapace/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	RegisterSignal(receiver, COMSIG_MOB_AFTER_APPLY_DAMAGE, PROC_REF(absorb_hit))

/obj/item/organ/biogenic_skin/cp13_tracheae/carapace/proc/absorb_hit(mob/living/user, amount, kind, zone, blocked)
	SIGNAL_HANDLER
	if(kind == BRUTE && amount > 0 && blocked < 100 && cp13_working())
		apply_organ_damage(amount * 0.15 * (1 - max(0, blocked) * 0.01))

/obj/item/organ/cp13_molt
	name = "линочная железа"
	icon_state = "appendix"
	slot = "cp13_molt"
	actions_types = list(/datum/action/item_action/organ_action/cp13_molt)

/datum/action/item_action/organ_action/cp13_molt
	name = "Сбросить панцирь"
	desc = "Восстановить панцирь за 15 секунд неподвижности. Расход сытости пропорционален повреждениям, до 90% за полное восстановление."

/obj/item/organ/cp13_molt/proc/molt_cost(obj/item/organ/biogenic_skin/cp13_tracheae/carapace/shell)
	var/fraction = shell ? clamp(shell.damage / shell.maxHealth, 0, 1) : 1
	return CEILING(MAX_SATIETY * 0.9 * fraction, 1)

/obj/item/organ/cp13_molt/ui_action_click()
	var/mob/living/carbon/patient = owner
	if(!cp13_working() || patient.stat != CONSCIOUS)
		return FALSE
	var/obj/item/organ/biogenic_skin/cp13_tracheae/carapace/shell = patient.get_organ_slot(ORGAN_SLOT_SKIN)
	if((shell && (!istype(shell) || !shell.damage)) || (!shell && patient.get_organ_slot(ORGAN_SLOT_LUNGS)))
		return FALSE
	var/cost = molt_cost(shell)
	if(patient.satiety < cost)
		to_chat(patient, span_warning("Для линьки нужно [cost] сытости."))
		return FALSE
	if(!do_after(patient, 15 SECONDS, target = patient) || patient != owner || !cp13_working() || patient.get_organ_slot(ORGAN_SLOT_SKIN) != shell)
		return FALSE
	var/final_cost = molt_cost(shell)
	if(!final_cost || final_cost > cost || patient.satiety < final_cost)
		return FALSE
	if(shell)
		shell.set_organ_damage(0)
	else
		shell = new
		if(!shell.Insert(patient))
			qdel(shell)
			return FALSE
	patient.adjust_satiation(-final_cost)
	return TRUE

/obj/item/organ/eyes/cp13_octet
	name = "глазной пучок арахноида"
	desc = "Восемь глаз воспринимают движение при слабом освещении."
	color_cutoffs = list(24, 20, 32)
	flash_protect = FLASH_PROTECTION_SENSITIVE

/obj/item/organ/tongue/cp13_chelicerae
	name = "хелицеры"
	desc = "Прокалывают пищевые коконы. Твёрдую пищу необходимо сначала разжижить."

/obj/item/organ/tongue/cp13_chelicerae/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	RegisterSignal(receiver, COMSIG_CARBON_ATTEMPT_EAT, PROC_REF(block_solids))

/obj/item/organ/tongue/cp13_chelicerae/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_CARBON_ATTEMPT_EAT)
	return ..()

/obj/item/organ/tongue/cp13_chelicerae/proc/block_solids(mob/living/carbon/eater, atom/meal)
	SIGNAL_HANDLER
	eater.balloon_alert(eater, "сначала нужен кокон")
	return BLOCK_EAT_ATTEMPT

/obj/item/organ/cp13_spinner
	name = "паутинная железа"
	desc = "Прядёт паутину, чувствует колебания и позволяет разжижать пищу."
	slot = "cp13_spinner"
	icon_state = "appendix"
	organ_traits = list(TRAIT_WEB_WEAVER, TRAIT_WEB_SURFER)
	actions_types = list(/datum/action/item_action/organ_action/cp13_spin)
	var/surfing = FALSE

/datum/action/item_action/organ_action/cp13_spin
	name = "Сплести паутину"
	desc = "С едой в активной руке сплетает пищевой кокон. С пустой рукой оплетает пол."

/obj/item/organ/cp13_spinner/ui_action_click()
	if(!cp13_working() || owner.stat != CONSCIOUS || !isturf(owner.loc) || owner.incapacitated)
		return FALSE
	var/mob/living/carbon/weaver = owner
	var/obj/item/food/food = weaver.get_active_held_item()
	if(food)
		if(!istype(food) || !food.reagents?.total_volume || weaver.is_mouth_covered() || (food.flags_1 & HOLOGRAM_1))
			return FALSE
		weaver.visible_message(span_notice("[weaver] обматывает [food] паутиной."))
		if(!do_after(weaver, 8 SECONDS, target = food) || owner != weaver || QDELETED(food) || weaver.get_active_held_item() != food || !cp13_working() || weaver.is_mouth_covered() || !food.reagents?.total_volume)
			return FALSE
		food.reagents.trans_to(weaver, food.reagents.total_volume, transferred_by = weaver, methods = INGEST)
		if(!QDELETED(food) && !food.reagents.total_volume)
			qdel(food)
		return TRUE
	var/turf/spot = weaver.loc
	if((locate(/obj/structure/spider/stickyweb) in spot) || weaver.satiety < 15)
		return FALSE
	if(!do_after(weaver, 3 SECONDS, target = spot) || owner != weaver || weaver.loc != spot || !cp13_working() || (locate(/obj/structure/spider/stickyweb) in spot) || weaver.satiety < 15)
		return FALSE
	weaver.adjust_satiation(-15)
	new /obj/structure/spider/stickyweb/cp13_web(spot)
	return TRUE

/obj/structure/spider/stickyweb/cp13_web
	name = "ловчая паутина"
	stuck_chance = 100
	projectile_stuck_chance = 0

/obj/structure/spider/stickyweb/cp13_web/stuck_react(mob/living/victim)
	victim.apply_status_effect(/datum/status_effect/cp13_chemical_slow)
	for(var/mob/living/carbon/weaver in range(6, src))
		if(weaver.stat == CONSCIOUS && weaver.cp13_has("cp13_spinner", /obj/item/organ/cp13_spinner) && (locate(/obj/structure/spider/stickyweb) in weaver.loc))
			weaver.balloon_alert(weaver, "вибрация · [get_dist(src, weaver)] м")

/datum/movespeed_modifier/cp13_web
	multiplicative_slowdown = -0.35

/obj/item/organ/cp13_spinner/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	RegisterSignal(receiver, COMSIG_MOVABLE_MOVED, PROC_REF(refresh_web_speed))
	refresh_web_speed(receiver)

/obj/item/organ/cp13_spinner/proc/refresh_web_speed(mob/living/carbon/weaver)
	SIGNAL_HANDLER
	var/active = cp13_working() && !!(locate(/obj/structure/spider/stickyweb) in weaver.loc)
	if(active == surfing)
		return
	surfing = active
	if(active)
		weaver.add_movespeed_modifier(/datum/movespeed_modifier/cp13_web)
	else
		weaver.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_web)

/obj/item/organ/cp13_spinner/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_MOVABLE_MOVED)
	organ_owner.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_web)
	surfing = FALSE
	return ..()

/obj/item/organ/cp13_blade
	name = "левый спинной клинок"
	slot = "cp13_blade_left"
	icon_state = "appendix"
	actions_types = list(/datum/action/item_action/organ_action/cp13_blade)
	var/extended = FALSE

/obj/item/organ/cp13_blade/right
	name = "правый спинной клинок"
	slot = "cp13_blade_right"

/datum/action/item_action/organ_action/cp13_blade
	name = "Выпустить или убрать клинок"

/obj/item/organ/cp13_blade/ui_action_click()
	if(!cp13_working() || owner.stat != CONSCIOUS)
		return FALSE
	extended = !extended
	owner.visible_message(span_notice("[owner] [extended ? "выпускает" : "убирает"] [name]."))
	return TRUE

/obj/item/organ/cp13_blade/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	RegisterSignal(receiver, COMSIG_MOB_FIRED_GUN, PROC_REF(widen_spread))
	RegisterSignal(receiver, COMSIG_MOB_AFTER_APPLY_DAMAGE, PROC_REF(lose_grip))

/obj/item/organ/cp13_blade/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, list(COMSIG_MOB_FIRED_GUN, COMSIG_MOB_AFTER_APPLY_DAMAGE))
	extended = FALSE
	return ..()

/obj/item/organ/cp13_blade/proc/widen_spread(mob/living/user, obj/item/gun/gun, atom/target, params, zone_override, list/bonus)
	SIGNAL_HANDLER
	bonus[MIN_BONUS_SPREAD_INDEX] += (extended ? 2 : 1)
	bonus[MAX_BONUS_SPREAD_INDEX] += (extended ? 8 : 4)

/obj/item/organ/cp13_blade/proc/lose_grip(mob/living/carbon/user, amount, kind)
	SIGNAL_HANDLER
	if(kind == BRUTE && amount > 0 && prob(min(30, amount) * (extended ? 1 : 0.5)))
		var/obj/item/held = user.get_item_for_held_index(slot == "cp13_blade_left" ? 1 : 2)
		if(held)
			user.dropItemToGround(held)
