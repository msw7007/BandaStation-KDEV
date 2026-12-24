/datum/species/lizard
	// Reptilian humanoids with scaled skin and tails.
	name = "\improper Lizardperson"
	plural_form = "Lizardfolk"
	id = SPECIES_LIZARD
	inherent_traits = list(
		TRAIT_MUTANT_COLORS,
	)
	inherent_biotypes = MOB_ORGANIC|MOB_HUMANOID|MOB_REPTILE
	body_markings = list(
		/datum/bodypart_overlay/simple/body_marking/lizard = SPRITE_ACCESSORY_NONE,
	)
	mutant_organs = list(
		/obj/item/organ/horns = SPRITE_ACCESSORY_NONE,
		/obj/item/organ/frills = SPRITE_ACCESSORY_NONE,
		/obj/item/organ/snout = "Round",
		/obj/item/organ/spines = SPRITE_ACCESSORY_NONE,
		/obj/item/organ/tail/lizard = "Smooth",
	)
	mutanttongue = /obj/item/organ/tongue/lizard
	mutanteyes = /obj/item/organ/eyes/lizard
	mutantbrain = /obj/item/organ/brain/lizard
	coldmod = 1.5
	heatmod = 0.67
	payday_modifier = 1.0
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_PRIDE | MIRROR_MAGIC | RACE_SWAP | ERT_SPAWN | SLIME_EXTRACT
	species_cookie = /obj/item/food/meat/slab
	meat = /obj/item/food/meat/slab/human/mutant/lizard
	skinned_type = /obj/item/stack/sheet/animalhide/carbon/lizard
	exotic_bloodtype = BLOOD_TYPE_LIZARD
	inert_mutation = /datum/mutation/firebreath
	death_sound = 'sound/mobs/humanoids/lizard/deathsound.ogg'
	species_language_holder = /datum/language_holder/lizard
	digitigrade_customization = DIGITIGRADE_OPTIONAL

	// Lizards are coldblooded and can stand a greater temperature range than humans
	bodytemp_heat_damage_limit = BODYTEMP_HEAT_LAVALAND_SAFE
	bodytemp_cold_damage_limit = (BODYTEMP_COLD_DAMAGE_LIMIT - 10)

	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/lizard,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/lizard,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/lizard,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/lizard,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/lizard,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/lizard,
	)

/datum/species/lizard/on_species_gain(mob/living/carbon/human/recipient, datum/species/old_species, pref_load, regenerate_icons = TRUE, replace_missing = TRUE)
	if(id == SPECIES_LIZARD && cyberpunk_genetics_map())
		cyberpunk_genetic_stress = 0.75
		if(recipient.dna.features[FEATURE_WINGS] == SPRITE_ACCESSORY_NONE)
			recipient.dna.features[FEATURE_WINGS] = /datum/sprite_accessory/wings/dragon::name
	return ..()

/datum/species/lizard/cp13_anatomy()
	return list(
		"cp13_breath" = /obj/item/organ/cp13_breath_gland,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/cp13_lizard,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_lizard,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_lizard,
		ORGAN_SLOT_EXTERNAL_WINGS = /obj/item/organ/wings/functional/dragon/cp13_lizard,
	)

/obj/item/organ/wings/functional/dragon/cp13_lizard
	name = "крылья лизардмана"

/obj/item/organ/wings/functional/dragon/cp13_lizard/can_fly()
	return cp13_working() && ..()

/// The choice belongs to each physical graft. A transplanted liver keeps its original effect.
/obj/item/organ
	var/cp13_breath_type

/obj/item/organ/lungs/cp13_lizard
	name = "лёгкие лизардмана"

/obj/item/organ/lungs/cp13_lizard/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	cp13_bind_breath(recipient)

/obj/item/organ/biogenic_skin/cp13_lizard
	name = "чешуя лизардмана"

/obj/item/organ/biogenic_skin/cp13_lizard/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	cp13_bind_breath(recipient)

/// Newly grown tissue adopts the installed gland's element once. Existing donor organs keep theirs.
/obj/item/organ/proc/cp13_bind_breath(mob/living/carbon/recipient)
	if(cp13_breath_type)
		return
	var/obj/item/organ/cp13_breath_gland/gland = recipient.get_organ_slot("cp13_breath")
	if(istype(gland) && gland.cp13_breath_type && gland.cp13_working())
		cp13_breath_type = gland.cp13_breath_type
		name = "[initial(name)] ([cp13_breath_type])"

/obj/item/organ/liver/cp13_lizard
	name = "печень лизардмана"
	var/next_cloud = 0
	var/datum/blood_type/previous_blood

/datum/blood_type/cp13_lizard_acid
	name = "Кислотная кровь"
	color = "#9dd54e"
	reagent_type = /datum/reagent/blood/cp13_lizard_acid
	compatible_types = list(/datum/blood_type/cp13_lizard_acid)

/datum/reagent/blood/cp13_lizard_acid
	name = "кислотная кровь лизардмана"
	description = "Ядовитая кровь, безопасная для носителей кислотной печени."
	color = "#9dd54e"

/datum/reagent/blood/cp13_lizard_acid/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.cp13_liver_element() != "Кислота")
		affected_mob.adjust_tox_loss(2 * seconds_per_tick * affected_mob.cp13_scale_factor("Кислота"))
		return UPDATE_MOB_HEALTH

/mob/living/carbon/proc/cp13_elemental_multiplier(element)
	var/factor = cp13_scale_factor(element)
	if(element == BODYPART_DAMAGE_HEAT && cp13_has(ORGAN_SLOT_EXTERNAL_WINGS, /obj/item/organ/wings/moth/cp13))
		factor *= 1.5
	return factor

/mob/living/carbon/proc/cp13_scale_factor(element)
	var/obj/item/organ/biogenic_skin/cp13_lizard/scales = get_organ_slot(ORGAN_SLOT_SKIN)
	if(!istype(scales) || !scales.cp13_breath_type || !scales.cp13_working())
		return 1
	switch(element)
		if(BODYPART_DAMAGE_HEAT)
			element = "Огонь"
		if(BODYPART_DAMAGE_COLD)
			element = "Холод"
		if(BODYPART_DAMAGE_ACID)
			element = "Кислота"
	return scales.cp13_breath_type == element ? 0.5 : 1.25

/mob/living/proc/cp13_liver_element()
	var/obj/item/organ/liver/cp13_lizard/liver = get_organ_slot(ORGAN_SLOT_LIVER)
	if(istype(liver) && liver.cp13_working())
		return liver.cp13_breath_type

/obj/item/organ/liver/cp13_lizard/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	cp13_bind_breath(recipient)
	apply_acid_blood(recipient)
	RegisterSignal(recipient, COMSIG_CARBON_GAIN_WOUND, PROC_REF(acid_cloud))

/obj/item/organ/liver/cp13_lizard/proc/apply_acid_blood(mob/living/carbon/recipient)
	if(cp13_breath_type != "Кислота" || recipient.get_bloodtype()?.is_species_universal || istype(recipient.get_bloodtype(), /datum/blood_type/cp13_lizard_acid))
		return
	previous_blood = recipient.get_bloodtype()
	recipient.set_blood_type(/datum/blood_type/cp13_lizard_acid::name)

/obj/item/organ/liver/cp13_lizard/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	UnregisterSignal(recipient, COMSIG_CARBON_GAIN_WOUND)
	if(previous_blood && istype(recipient.get_bloodtype(), /datum/blood_type/cp13_lizard_acid))
		recipient.set_blood_type(previous_blood)
	previous_blood = null
	return ..()

/obj/item/organ/liver/cp13_lizard/proc/acid_cloud(mob/living/carbon/source, datum/wound/injury, obj/item/bodypart/limb)
	SIGNAL_HANDLER
	if(cp13_breath_type != "Кислота" || !cp13_working() || world.time < next_cloud || !IS_ORGANIC_LIMB(limb))
		return
	var/turf/open/origin = source.loc
	if(!istype(origin))
		return
	next_cloud = world.time + 5 SECONDS
	for(var/turf/open/tile in view(1, origin))
		if(tile == origin || cloud_can_pass(origin, tile))
			spawn_gas_cloud(tile, /datum/gas_effect/cp13_acid_vapour, 10)

/obj/item/organ/cp13_breath_gland
	name = "дыхательная железа"
	desc = "Определяет тип выдоха при первом пробуждении. Нужны подходящие лёгкие."
	icon_state = "appendix"
	slot = "cp13_breath"
	zone = BODY_ZONE_CHEST
	actions_types = list(/datum/action/cooldown/cp13_species/breathe)
	var/choice_offered = FALSE
	var/choosing = FALSE

/obj/item/organ/cp13_breath_gland/on_life(seconds_per_tick)
	. = ..()
	if(!choice_offered && !cp13_breath_type && owner?.client && owner.stat == CONSCIOUS && cp13_working())
		choice_offered = TRUE
		INVOKE_ASYNC(src, PROC_REF(choose_breath), owner)

/obj/item/organ/cp13_breath_gland/proc/choose_breath(mob/living/carbon/user)
	if(choosing || cp13_breath_type)
		return
	choosing = TRUE
	var/choice = tgui_input_list(user, "Огонь повышает порог перегрева на 15. Холод снижает нагрев имплантов на 25%. Кислота делает кровь ядовитой. Изменить выбор можно только пересадкой.", name, list("Огонь", "Холод", "Кислота"))
	choosing = FALSE
	if(QDELETED(src) || QDELETED(user) || owner != user || user.stat != CONSCIOUS)
		return
	attune(choice)

/obj/item/organ/cp13_breath_gland/proc/attune(choice)
	if(cp13_breath_type || !cp13_working() || !(choice in list("Огонь", "Холод", "Кислота")))
		return FALSE
	cp13_breath_type = choice
	name = "[initial(name)] ([choice])"
	for(var/obj/item/organ/graft as anything in owner.organs)
		if(istype(graft, /obj/item/organ/lungs/cp13_lizard) || istype(graft, /obj/item/organ/liver/cp13_lizard) || istype(graft, /obj/item/organ/biogenic_skin/cp13_lizard))
			graft.cp13_bind_breath(owner)
	var/obj/item/organ/liver/cp13_lizard/liver = owner.get_organ_slot(ORGAN_SLOT_LIVER)
	if(istype(liver))
		liver.apply_acid_blood(owner)
	return TRUE

/datum/action/cooldown/cp13_species/breathe
	name = "Дыхание лизардмана"
	desc = "Выдох по прямой до четырёх клеток. Нужны железа и лёгкие одного типа."
	cooldown_time = 20 SECONDS
	click_to_activate = TRUE
	button_icon_state = "voice_of_god"

/datum/action/cooldown/cp13_species/breathe/Activate(atom/target)
	var/mob/living/carbon/user = owner
	if(!istype(user) || !isturf(user.loc) || user.is_mouth_covered() || !user.cp13_has("cp13_breath", /obj/item/organ/cp13_breath_gland))
		return FALSE
	var/obj/item/organ/cp13_breath_gland/gland = user.get_organ_slot("cp13_breath")
	if(!gland.cp13_breath_type)
		gland.choose_breath(user)
		return FALSE
	var/obj/item/organ/lungs/cp13_lizard/lungs = user.get_organ_slot(ORGAN_SLOT_LUNGS)
	if(!istype(lungs) || !lungs.cp13_working() || lungs.cp13_breath_type != gland.cp13_breath_type)
		user.balloon_alert(user, "нужны подходящие лёгкие")
		return FALSE
	var/turf/end = get_turf(target)
	if(!end || user.z != end.z || end == user.loc || get_dist(user, end) > 4)
		return FALSE
	var/element = gland.cp13_breath_type
	for(var/turf/tile as anything in get_line(user, end))
		if(tile == user.loc)
			continue
		if(tile.is_blocked_turf(exclude_mobs = TRUE))
			break
		var/obj/effect/temp_visual/small_smoke/halfsecond/cloud = new(tile)
		cloud.color = element == "Огонь" ? "#ff7733" : (element == "Холод" ? "#49d0ff" : "#9dd54e")
		for(var/mob/living/carbon/victim in tile)
			var/factor = victim.cp13_scale_factor(element)
			switch(element)
				if("Огонь")
					victim.adjust_bodytemperature(40 * factor)
					victim.adjust_fire_loss(12, burn_type = BODYPART_DAMAGE_HEAT)
				if("Холод")
					victim.adjust_bodytemperature(-40 * factor)
					victim.adjust_fire_loss(10, burn_type = BODYPART_DAMAGE_COLD)
				if("Кислота")
					victim.adjust_tox_loss(12 * factor)
			log_combat(user, victim, "used lizard breath", addition = element)
	StartCooldown()
	return TRUE

/// Keep the standard two injury zones for surgery and for a later species change.
/// Lamias walk on their tail and cannot equip shoes.
/datum/species/lizard/cp13_lamia/cp13_anatomy()
	return list(
		ORGAN_SLOT_EXTERNAL_TAIL = /obj/item/organ/tail/lizard/cp13_lamia,
		ORGAN_SLOT_SPINE = /obj/item/organ/cp13_flexible_spine,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/lizard/cp13_lamia,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_carnivore,
		"cp13_tail_heart" = /obj/item/organ/cp13_tail_heart,
	)

/datum/species/lizard/cp13_lamia/on_species_gain(mob/living/carbon/human/recipient, datum/species/old_species, pref_load, regenerate_icons = TRUE, replace_missing = TRUE)
	if(cyberpunk_genetics_map())
		if(recipient.dna.features[FEATURE_TAIL_LIZARD] == SPRITE_ACCESSORY_NONE)
			recipient.dna.features[FEATURE_TAIL_LIZARD] = /datum/sprite_accessory/tails/lizard/smooth::name
		no_equip_flags |= ITEM_SLOT_FEET
		bodypart_overrides = bodypart_overrides.Copy()
		bodypart_overrides[BODY_ZONE_L_LEG] = /obj/item/bodypart/leg/left/lizard/cp13_coil
		bodypart_overrides[BODY_ZONE_R_LEG] = /obj/item/bodypart/leg/right/lizard/cp13_coil
	return ..()

/obj/item/bodypart/leg/left/lizard/cp13_coil/get_limb_icon(dropped)
	return dropped ? ..() : list()

/obj/item/bodypart/leg/right/lizard/cp13_coil/get_limb_icon(dropped)
	return dropped ? ..() : list()

/obj/item/bodypart/leg/left/lizard/cp13_coil/generate_icon_key()
	return ..() + "cp13_coil"

/obj/item/bodypart/leg/right/lizard/cp13_coil/generate_icon_key()
	return ..() + "cp13_coil"

/obj/item/organ/tail/lizard/cp13_lamia
	name = "хватательный хвост ламии"
	desc = "Работает вместе со вторым сердцем. Ускоряет бег и позволяет схватить противника без помощи рук."
	actions_types = list(/datum/action/cooldown/cp13_species/coil)

/obj/item/organ/cp13_tail_heart
	name = "хвостовое сердце"
	desc = "Обеспечивает кровоснабжение мышц хвоста ламии."
	slot = "cp13_tail_heart"
	zone = BODY_ZONE_CHEST
	icon_state = "heart"

/mob/living/carbon/proc/cp13_tail_ready()
	return cp13_has(ORGAN_SLOT_EXTERNAL_TAIL, /obj/item/organ/tail/lizard/cp13_lamia) && cp13_has("cp13_tail_heart", /obj/item/organ/cp13_tail_heart)

/mob/living/var/cp13_using_tail = FALSE

/obj/item/organ/tail/lizard/cp13_lamia/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	if(recipient.cp13_using_tail)
		recipient.stop_pulling()
	return ..()

/obj/item/organ/cp13_tail_heart/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	if(recipient.cp13_using_tail)
		recipient.stop_pulling()
	return ..()

/datum/action/cooldown/cp13_species/coil
	name = "Захват хвостом"
	desc = "Мгновенная попытка силового захвата рядом стоящего противника."
	click_to_activate = TRUE
	cooldown_time = 15 SECONDS

/datum/action/cooldown/cp13_species/coil/Activate(atom/target)
	var/mob/living/carbon/grabber = owner
	var/mob/living/carbon/victim = target
	if(!istype(grabber) || !istype(victim) || victim == grabber || !grabber.Adjacent(victim) || grabber.pulling || !grabber.cp13_tail_ready() || !isturf(victim.loc) || !isturf(grabber.loc))
		return FALSE
	grabber.cp13_using_tail = TRUE
	if(!grabber.start_pulling(victim, GRAB_PASSIVE, supress_message = TRUE) || grabber.pulling != victim)
		grabber.cp13_using_tail = FALSE
		return FALSE
	grabber.setGrabState(GRAB_AGGRESSIVE)
	grabber.visible_message(span_warning("[grabber] обвивает хвостом [victim.declent_ru(ACCUSATIVE)]!"))
	StartCooldown()
	return TRUE

/obj/item/organ/cp13_flexible_spine
	name = "гибкий позвоночник ламии"
	slot = ORGAN_SLOT_SPINE
	zone = BODY_ZONE_CHEST
	icon_state = "appendix"
	actions_types = list(/datum/action/cooldown/cp13_species/slither)

/datum/action/cooldown/cp13_species/slither
	name = "Протиснуться"
	desc = "За три секунды проползти под обычной бытовой дверью. Защищённые и герметичные двери не пропускают."
	click_to_activate = TRUE
	cooldown_time = 10 SECONDS

/// Exact types only. Corporate gates and incinerators inherit ordinary glass doors.
/obj/machinery/door/airlock/proc/cp13_allows_slither()
	var/static/list/ordinary_doors = list(
		/obj/machinery/door/airlock,
		/obj/machinery/door/airlock/glass,
		/obj/machinery/door/airlock/public,
		/obj/machinery/door/airlock/public/glass,
		/obj/machinery/door/airlock/wood,
		/obj/machinery/door/airlock/wood/glass,
	)
	if(!(type in ordinary_doors) || !density || locked || welded || operating || seal || air_tight || security_level || hackProof)
		return FALSE
	if(elevator_mode || cycle_pump || cyclelinkedairlock || closeOtherId || closeOther || length(close_others) || !can_open_with_hands)
		return FALSE
	if(length(req_access) || length(req_one_access) || cyberpunk_requires_device_key || has_cyberpunk_direct_crypto_requirements())
		return FALSE
	var/area/room = get_area(src)
	return room && !room.cyb_zone_owner && !get_cyberpunk_corporate_zone_company(room) && !cyberpunk_is_business_area(room)

/datum/action/cooldown/cp13_species/slither/proc/passage(mob/living/carbon/user, obj/machinery/door/airlock/door)
	if(!istype(door) || !isturf(user.loc) || !isturf(door.loc) || user.buckled || user.pulledby || user.pulling || !user.cp13_has(ORGAN_SLOT_SPINE, /obj/item/organ/cp13_flexible_spine))
		return
	if(!door.cp13_allows_slither() || !user.Adjacent(door) || !(get_dir(user, door) in GLOB.cardinals))
		return
	var/turf/open/exit_turf = get_step(door, get_dir(user, door))
	var/turf/threshold = get_turf(door)
	if(!istype(exit_turf) || exit_turf.is_blocked_turf() || threshold.is_blocked_turf(ignore_atoms = list(door)))
		return
	return exit_turf

/datum/action/cooldown/cp13_species/slither/Activate(atom/target)
	var/mob/living/carbon/user = owner
	var/turf/exit_turf = passage(user, target)
	if(!exit_turf || !do_after(user, 3 SECONDS, target = target) || owner != user || QDELETED(target) || passage(user, target) != exit_turf)
		return FALSE
	user.forceMove(exit_turf)
	StartCooldown()
	return TRUE

/obj/item/organ/tongue/lizard/cp13_lamia
	name = "раздвоенный язык ламии"
	actions_types = list(/datum/action/cooldown/cp13_species/taste_air)

/datum/action/cooldown/cp13_species/taste_air
	name = "Попробовать воздух"
	desc = "Определяет направление на ближайшее живое существо по запаху."
	cooldown_time = 8 SECONDS

/datum/action/cooldown/cp13_species/taste_air/Activate(atom/target)
	var/mob/living/carbon/user = owner
	if(!istype(user) || user.is_mouth_covered() || !user.cp13_has(ORGAN_SLOT_TONGUE, /obj/item/organ/tongue/lizard/cp13_lamia))
		return FALSE
	var/mob/living/carbon/nearest
	for(var/mob/living/carbon/prey in oview(6, user))
		if(prey.stat != DEAD && (prey.mob_biotypes & MOB_ORGANIC) && (!nearest || get_dist(user, prey) < get_dist(user, nearest)))
			nearest = prey
	to_chat(user, span_notice(nearest ? "Живой запах [user.get_speech_direction_marker(nearest)], [get_dist(user, nearest)] кл." : "Никого не чуете."))
	StartCooldown()
	return TRUE

/// Lizards are cold blooded and do not stabilize body temperature naturally
/datum/species/lizard/body_temperature_core(mob/living/carbon/human/humi, seconds_per_tick)
	return

/datum/species/lizard/randomize_features()
	var/list/features = ..()
	features[FEATURE_LIZARD_MARKINGS] = pick(SSaccessories.feature_list[FEATURE_LIZARD_MARKINGS])
	return features

/datum/species/lizard/get_scream_sound(mob/living/carbon/human/lizard)
	return pick(
		'sound/mobs/humanoids/lizard/lizard_scream_1.ogg',
		'sound/mobs/humanoids/lizard/lizard_scream_2.ogg',
		'sound/mobs/humanoids/lizard/lizard_scream_3.ogg',
	)

/datum/species/lizard/get_cough_sound(mob/living/carbon/human/lizard)
	if(lizard.physique == FEMALE)
		return pick(
			'sound/mobs/humanoids/human/cough/female_cough1.ogg',
			'sound/mobs/humanoids/human/cough/female_cough2.ogg',
			'sound/mobs/humanoids/human/cough/female_cough3.ogg',
			'sound/mobs/humanoids/human/cough/female_cough4.ogg',
			'sound/mobs/humanoids/human/cough/female_cough5.ogg',
			'sound/mobs/humanoids/human/cough/female_cough6.ogg',
		)
	return pick(
		'sound/mobs/humanoids/human/cough/male_cough1.ogg',
		'sound/mobs/humanoids/human/cough/male_cough2.ogg',
		'sound/mobs/humanoids/human/cough/male_cough3.ogg',
		'sound/mobs/humanoids/human/cough/male_cough4.ogg',
		'sound/mobs/humanoids/human/cough/male_cough5.ogg',
		'sound/mobs/humanoids/human/cough/male_cough6.ogg',
	)


/datum/species/lizard/get_cry_sound(mob/living/carbon/human/lizard)
	if(lizard.physique == FEMALE)
		return pick(
			'sound/mobs/humanoids/human/cry/female_cry1.ogg',
			'sound/mobs/humanoids/human/cry/female_cry2.ogg',
		)
	return pick(
		'sound/mobs/humanoids/human/cry/male_cry1.ogg',
		'sound/mobs/humanoids/human/cry/male_cry2.ogg',
		'sound/mobs/humanoids/human/cry/male_cry3.ogg',
	)


/datum/species/lizard/get_sneeze_sound(mob/living/carbon/human/lizard)
	if(lizard.physique == FEMALE)
		return 'sound/mobs/humanoids/human/sneeze/female_sneeze1.ogg'
	return 'sound/mobs/humanoids/human/sneeze/male_sneeze1.ogg'

/datum/species/lizard/get_laugh_sound(mob/living/carbon/human/lizard)
	return 'sound/mobs/humanoids/lizard/lizard_laugh1.ogg'

/datum/species/lizard/get_sigh_sound(mob/living/carbon/human/lizard)
	if(lizard.physique == FEMALE)
		return SFX_FEMALE_SIGH
	return SFX_MALE_SIGH

/datum/species/lizard/get_sniff_sound(mob/living/carbon/human/lizard)
	if(lizard.physique == FEMALE)
		return 'sound/mobs/humanoids/human/sniff/female_sniff.ogg'
	return 'sound/mobs/humanoids/human/sniff/male_sniff.ogg'

/datum/species/lizard/get_snore_sound(mob/living/carbon/human/lizard)
	if(lizard.physique == FEMALE)
		return SFX_SNORE_FEMALE
	return SFX_SNORE_MALE

/datum/species/lizard/get_hiss_sound(mob/living/carbon/human/lizard)
	return 'sound/mobs/humanoids/lizard/lizard_hiss.ogg'

/datum/species/lizard/get_physical_attributes()
	return "Lizardpeople can withstand slightly higher temperatures than most species, but they are very vulnerable to the cold \
		and can't regulate their body-temperature internally, making the vacuum of space extremely deadly to them."

/datum/species/lizard/get_species_description()
	return "The militaristic Lizardpeople hail originally from Tizira, but have grown \
		throughout their centuries in the stars to possess a large spacefaring \
		empire: though now they must contend with their younger, more \
		technologically advanced Human neighbours."

/datum/species/lizard/get_species_lore()
	return list(
		"The face of conspiracy theory was changed forever the day mankind met the lizards.",

		"Hailing from the arid world of Tizira, lizards were travelling the stars back when mankind was first discovering how neat trains could be. \
		However, much like the space-fable of the space-tortoise and space-hare, lizards have rejected their kin's motto of \"slow and steady\" \
		in favor of resting on their laurels and getting completely surpassed by 'bald apes', due in no small part to their lack of access to plasma.",

		"The history between lizards and humans has resulted in many conflicts that lizards ended on the losing side of, \
		with the finale being an explosive remodeling of their moon. Today's lizard-human relations are seeing the continuance of a record period of peace.",

		"Lizard culture is inherently militaristic, though the influence the military has on lizard culture \
		begins to lessen the further colonies lie from their homeworld - \
		with some distanced colonies finding themselves subsumed by the cultural practices of other species nearby.",

		"On their homeworld, lizards celebrate their 16th birthday by enrolling in a mandatory 5 year military tour of duty. \
		Roles range from combat to civil service and everything in between. As the old slogan goes: \"Your place will be found!\"",
	)

// Override for the default temperature perks, so we can give our specific "cold blooded" perk.
/datum/species/lizard/create_pref_temperature_perks()
	var/list/to_add = list()

	to_add += list(list(
		SPECIES_PERK_TYPE = SPECIES_NEUTRAL_PERK,
		SPECIES_PERK_ICON = "thermometer-empty",
		SPECIES_PERK_NAME = "Хладнокровный",
		SPECIES_PERK_DESC = "[plural_form] лучше переносят высокие температуры, но хуже \
			низкие. Кроме того, они не могут самостоятельно регулировать температуру своего тела - \
			они имеют такую же температуру, что и окружающая среда. Держитесь в тепле!",
	))

	return to_add

/*
Lizard subspecies: ASHWALKERS
*/
/datum/species/lizard/ashwalker
	name = "Ash Walker"
	id = SPECIES_LIZARD_ASH
	examine_limb_id = SPECIES_LIZARD
	mutantlungs = /obj/item/organ/lungs/lavaland
	mutantbrain = /obj/item/organ/brain/primitive
	inherent_traits = list(
		TRAIT_MUTANT_COLORS,
		TRAIT_VIRUSIMMUNE,
	)
	inherent_factions = list(FACTION_ASHWALKER)
	species_language_holder = /datum/language_holder/lizard/ash
	digitigrade_customization = DIGITIGRADE_FORCED
	examine_limb_id = SPECIES_LIZARD
	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/lizard,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/lizard,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/lizard/ashwalker,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/lizard/ashwalker,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/lizard,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/lizard,
	)

/datum/species/lizard/ashwalker/get_physical_attributes()
	return "Ash Walkers are identical to lizardpeople in almost all aspects. \
		Unlike them, they're always digitigrade, they can breathe Lavaland's often noxious atmosphere and resist viruses. They are usually illiterate."

/*
Lizard subspecies: SILVER SCALED
*/
/datum/species/lizard/silverscale
	name = "Silver Scale"
	id = SPECIES_LIZARD_SILVER
	inherent_biotypes = MOB_ORGANIC|MOB_HUMANOID|MOB_REPTILE
	inherent_traits = list(
		TRAIT_HOLY,
		TRAIT_NOBREATH,
		TRAIT_PIERCEIMMUNE,
		TRAIT_RESISTHIGHPRESSURE,
		TRAIT_RESISTLOWPRESSURE,
		TRAIT_VIRUSIMMUNE,
		TRAIT_WINE_TASTER,
	)
	mutantlungs = null
	damage_modifier = 10 //very light silvery scales soften blows
	species_language_holder = /datum/language_holder/lizard/silver
	mutanttongue = /obj/item/organ/tongue/lizard/silver
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_PRIDE | MIRROR_MAGIC | RACE_SWAP | ERT_SPAWN
	examine_limb_id = SPECIES_LIZARD
	///stored mutcolor for when we turn back off of a silverscale.
	var/old_mutcolor

/datum/species/lizard/silverscale/get_physical_attributes()
	return "Silver Scales are to lizardpeople what angels are to humans. \
		Mostly identical, they are holy, don't breathe, don't get viruses, their hide cannot be pierced, love the taste of wine, \
		and their tongue allows them to turn into a statue, for some reason."

/datum/species/lizard/silverscale/on_species_gain(mob/living/carbon/human/new_silverscale, datum/species/old_species, pref_load, regenerate_icons)
	old_mutcolor = new_silverscale.dna.features[FEATURE_MUTANT_COLOR]
	new_silverscale.dna.features[FEATURE_MUTANT_COLOR] = "#eeeeee"
	new_silverscale.add_eye_color("#0000a0", EYE_COLOR_SPECIES_PRIORITY)
	. = ..()
	new_silverscale.add_filter("silver_glint", 2, list("type" = "outline", "color" = "#ffffff63", "size" = 2))

/datum/species/lizard/silverscale/on_species_loss(mob/living/carbon/human/was_silverscale, datum/species/new_species, pref_load)
	was_silverscale.dna.features[FEATURE_MUTANT_COLOR] = old_mutcolor
	was_silverscale.remove_eye_color(EYE_COLOR_SPECIES_PRIORITY)
	was_silverscale.remove_filter("silver_glint")
	return ..()
