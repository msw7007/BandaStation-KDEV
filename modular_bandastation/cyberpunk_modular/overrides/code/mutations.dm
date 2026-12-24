// Cyberpunk modular overrides for selected mutation files.
// Core mutation files stay upstream-clean; this file loads late.

// From code/datums/mutations/adaptation.dm

/datum/mutation/adaptation
	name = "Adaptation"
	desc = "Странная мутация, которая адаптирует иммунную систему организма к экстремальным температурам. Не защищает от вакуума."
	quality = POSITIVE
	difficulty = 16
	text_gain_indication = span_notice("Твоё тело окутывает тепло!")
	instability = HUMANOIDITY_RECOVERY_MAJOR
	locked = TRUE // fake parent
	conflicts = list(/datum/mutation/adaptation)
	mutation_traits = list(TRAIT_WADDLING)
	/// Icon used for the adaptation overlay
	mutation_icon_state = "meow"
	layer_used = MUTATIONS_LAYER
	offset_location = ENTIRE_BODY

/datum/mutation/adaptation/New(datum/mutation/copymut)
	..()
	conflicts = typesof(/datum/mutation/adaptation)


/datum/mutation/adaptation/cold
	name = "Cold Adaptation"
	desc = "Странная мутация, которая адаптирует иммунную систему организма к низким температурам. Она также предотвращает подсклазьзование на льду."
	text_gain_indication = span_notice("Твое тело наполняет освежающий холод.")
	instability = HUMANOIDITY_LOAD_MODERATE
	mutation_traits = list(TRAIT_RESISTCOLD, TRAIT_NO_SLIP_ICE)
	mutation_icon_state = "cold"
	locked = FALSE

/datum/mutation/adaptation/heat
	name = "Heat Adaptation"
	desc = "Странная мутация, которая адаптирует иммунную систему организма к высоким температурам, а также предотвращает возгорание её обладателя, хотя пламя всё ещё сжигает одежду. Также делает носителя невосприимчивым к пепельным штормам."
	text_gain_indication = span_notice("Твоё тело наполняет лёгкое тепло.")
	instability = HUMANOIDITY_LOAD_MODERATE
	mutation_traits = list(TRAIT_RESISTHEAT, TRAIT_ASHSTORM_IMMUNE)
	mutation_icon_state = "fire"
	locked = FALSE

/datum/mutation/adaptation/thermal
	name = "Thermal Adaptation"
	desc = "Странная мутация, которая даёт невосприимчивость к урону от высокой и низкой температур. Не защищает от высокого и низкого давления."
	difficulty = 32
	text_gain_indication = span_notice("Твоё тело ощущает комфорто-комнатную температуру.")
	instability = HUMANOIDITY_LOAD_MAJOR
	mutation_traits = list(TRAIT_RESISTHEAT, TRAIT_RESISTCOLD)
	mutation_icon_state = "thermal"
	locked = TRUE // recipe

/datum/mutation/adaptation/pressure
	name = "Pressure Adaptation"
	desc = "Странная мутация, которая адаптирует иммунную систему организма к низкому и высокому давлению. Не защищает от температуры и холодного космоса в том числе."
	text_gain_indication = span_notice("Ваше тело испытывает сильное давление.")
	instability = HUMANOIDITY_LOAD_MODERATE
	mutation_icon_state = "pressure"
	mutation_traits = list(TRAIT_RESISTLOWPRESSURE, TRAIT_RESISTHIGHPRESSURE)
	locked = TRUE

// From code/datums/mutations/antenna.dm

/datum/mutation/antenna
	name = "Antenna"
	desc = "У лица, подверженного данной мутации, вырастает антенна. Известно, что она позволяет получать доступ к общим радиоканалам."
	quality = POSITIVE
	text_gain_indication = span_notice("Ты чувствуешь, что на твоём лбу вырастает антенна.")
	text_lose_indication = span_notice("Твоя антенна убавляется и пропадает окончательно.")
	instability = HUMANOIDITY_LOAD_MINOR
	difficulty = 8
	locked = TRUE
	mutation_icon_state = "antenna"
	layer_used = FRONT_MUTATIONS_LAYER - 1

/obj/item/implant/radio/antenna
	name = "internal antenna organ"
	desc = "The internal organ part of the antenna. Science has not yet given it a good name."
	icon = 'icons/obj/devices/voice.dmi'//maybe make a unique sprite later. not important
	icon_state = "walkietalkie"

/obj/item/implant/radio/antenna/Initialize(mapload)
	. = ..()
	radio.name = "internal antenna"

/datum/mutation/antenna/on_acquiring(mob/living/carbon/human/owner)
	. = ..()
	if(!.)
		return
	var/obj/item/implant/radio/antenna/linked_radio = new(owner)
	linked_radio.implant(owner, null, TRUE, TRUE)
	radio_weakref = WEAKREF(linked_radio)

/datum/mutation/antenna/on_losing(mob/living/carbon/human/owner)
	if(..())
		return
	var/obj/item/implant/radio/antenna/linked_radio = radio_weakref.resolve()
	if(linked_radio)
		QDEL_NULL(linked_radio)

/datum/mutation/antenna/New(datum/mutation/copymut)
	..()


/datum/mutation/mindreader
	name = "Mind Reader"
	desc = "Лицо, подверженное данной мутации, может заглянуть в недавние воспоминания других."
	quality = POSITIVE
	text_gain_indication = span_notice("Ты слышишь голоса вдали в закромах своего разума.")
	text_lose_indication = span_notice("Голоса вдали затихают.")
	power_path = /datum/action/cooldown/spell/pointed/mindread
	instability = HUMANOIDITY_LOAD_MINOR
	difficulty = 8
	locked = TRUE
	mutation_icon_state = "antenna"
	layer_used = FRONT_MUTATIONS_LAYER - 1

/datum/action/cooldown/spell/pointed/mindread
	name = "Mindread"
	desc = "Read the target's mind."
	button_icon_state = "mindread"
	school = SCHOOL_PSYCHIC
	cooldown_time = 5 SECONDS
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC
	antimagic_flags = MAGIC_RESISTANCE_MIND

	ranged_mousepointer = 'icons/effects/mouse_pointers/mindswap_target.dmi'

/datum/action/cooldown/spell/pointed/mindread/is_valid_target(atom/cast_on)
	if(!isliving(cast_on))
		return FALSE
	var/mob/living/living_cast_on = cast_on
	if(!living_cast_on.mind)
		to_chat(owner, span_warning("[cast_on] has no mind to read!"))
		return FALSE
	if(living_cast_on.stat == DEAD)
		to_chat(owner, span_warning("[cast_on] is dead!"))
		return FALSE
	if(living_cast_on.mob_biotypes & MOB_ROBOTIC)
		to_chat(owner, span_warning("[cast_on] is robotic, you can't read [cast_on.p_their()] mind!"))
		return FALSE

	return TRUE

/datum/action/cooldown/spell/pointed/mindread/cast(mob/living/cast_on)
	. = ..()
	if(cast_on.can_block_magic(antimagic_flags, charge_cost = 0))
		to_chat(owner, span_warning("As you reach into [cast_on]'s mind, \
			you are stopped by a mental blockage. It seems you've been foiled."))
		return

	if(cast_on == owner)
		to_chat(owner, span_warning("You plunge into your mind... Yep, it's your mind."))
		return

	if(cast_on.has_status_effect(/datum/status_effect/heretic_passive/moon))
		to_chat(owner, span_hypnophrase(span_bolddanger("YOU SEEK THE TRUTH? I WILL SHOW YOU EVERYTHING.")))
		if(isliving(owner))
			var/mob/living/reader = owner
			reader.apply_status_effect(/datum/status_effect/moon_converted)
		return

	if(HAS_TRAIT(cast_on, TRAIT_EVIL))
		to_chat(owner, span_warning("As you reach into [cast_on]'s mind, \
			you feel the overwhelming emptiness within. A truly evil being. \
			[HAS_TRAIT(owner, TRAIT_EVIL) ? "It's nice to find someone who is like-minded." : "What is wrong with this person?"]"))

	var/list/log_info = list()
	var/list/discovered_info = list("<i>You plunge into [cast_on]'s mind and discover...</i>")
	if(prob(20))
		// chance to alert the read-ee
		to_chat(cast_on, span_danger("You feel something foreign enter your mind."))
		log_info += "Target alerted!"

	var/list/recent_speech = cast_on.copy_recent_speech(copy_amount = 3, line_chance = 50)
	if(length(recent_speech))
		discovered_info += "...Drifting memories of past conversations:"
		var/list/speech_block = list()
		for(var/spoken_memory in recent_speech)
			speech_block += "&emsp;\"[spoken_memory]\"..."
			log_info += "Recent speech: \"[spoken_memory]\""
		discovered_info += jointext(speech_block, "<br>")

	if(iscarbon(cast_on))
		var/mob/living/carbon/carbon_cast_on = cast_on
		discovered_info += "...Intent to <b>[carbon_cast_on.combat_mode ? "harm" : "help"]</b>."
		discovered_info += "...True identity of <b>[carbon_cast_on.mind.name]</b>."
		log_info += "Intent: \"[carbon_cast_on.combat_mode ? "harm" : "help"]\""
		log_info += "Identity: \"[carbon_cast_on.mind.name]\""

	to_chat(owner, boxed_message(span_notice(jointext(discovered_info, "<br>"))))
	log_combat(owner, cast_on, "mind read (cast intentionally)", null, "info: [english_list(log_info, and_text = ", ")]")

/datum/action/cooldown/spell/pointed/mindread/on_examining(mob/examiner, atom/examining)
	if(!isliving(examining) || examiner == examining)
		return

	INVOKE_ASYNC(src, PROC_REF(read_mind), examiner, examining)

/datum/action/cooldown/spell/pointed/mindread/read_mind(mob/living/examiner, mob/living/examined)
	if(examined.stat >= UNCONSCIOUS || isnull(examined.mind) || (examined.mob_biotypes & MOB_ROBOTIC))
		return

	var/antimagic = examined.can_block_magic(antimagic_flags, charge_cost = 0)
	var/read_text = ""
	if(!antimagic)
		read_text = examined.get_typing_text()
		if(!read_text)
			return

	sleep(0.5 SECONDS) // small pause so it comes after all examine text and effects
	if(QDELETED(examiner))
		return
	if(antimagic)
		to_chat(examiner, boxed_message(span_warning("You attempt to analyze [examined]'s current thoughts, but fail to penetrate [examined.p_their()] mind - It seems you've been foiled.")))
		return

	var/list/log_info = list()
	if(prob(10))
		to_chat(examined, span_danger("You feel something foreign enter your mind."))
		log_info += "Target alerted!"

	to_chat(examiner, boxed_message(span_notice("<i>You analyze [examined]'s current thoughts...</i><br>&emsp;\"[read_text]\"...")))
	log_info += "Current thought: \"[read_text]\""

	log_combat(examiner, examined, "mind read (triggered on examine)", null, "info: [english_list(log_info, and_text = ", ")]")

/datum/mutation/mindreader/New(datum/mutation/copymut)
	..()


// From code/datums/mutations/reach.dm

///Telekinesis lets you interact with objects from range, and gives you a light blue halo around your head.
/datum/mutation/telekinesis
	name = "Telekinesis"
	desc = "Странная мутация, которая позволяет её обладателю взаимодействовать с объектами при помощи силы мыслей."
	quality = POSITIVE
	difficulty = 18
	text_gain_indication = span_notice("You feel smarter!")
	limb_req = BODY_ZONE_HEAD
	instability = HUMANOIDITY_LOAD_MAJOR
	mutation_icon_state = "telekinesishead"
	layer_used = MUTATIONS_LAYER

/datum/mutation/telekinesis/New(datum/mutation/copymut)
	..()

///Triggers on COMSIG_MOB_ATTACK_RANGED. Usually handles stuff like picking up items at range.
/datum/mutation/telekinesis/on_ranged_attack(mob/source, atom/target)
	if(!HAS_TRAIT(source, TRAIT_PSI_EYES))
		to_chat(source, span_warning("Your psionic sense cannot resolve the target without psi eyes."))
		return
	if(is_type_in_typecache(target, blacklisted_atoms))
		return
	if(!tkMaxRangeCheck(source, target) || source.z != target.z)
		return
	return target.attack_tk(source)

/datum/mutation/elastic_arms
	name = "Elastic Arms"
	desc = "Руки субъекта становятся эластичными, позволяя им растягиваться до метра. Однако, такая эластичность затрудняет ношение перчаток, выполнение сложных задач и взятие больших объектов."
	quality = POSITIVE
	instability = HUMANOIDITY_LOAD_MAJOR
	text_gain_indication = span_warning("Твои руки становятся похожими на... на... НА СПАГЕТТИ!")
	text_lose_indication = span_warning("Твои руки перестают быть такими отвисшими всё время.")
	difficulty = 32
	mutation_traits = list(TRAIT_CHUNKYFINGERS, TRAIT_NO_TWOHANDING)

/// signal sent when prompting if an item can be equipped
/datum/mutation/elastic_arms/on_owner_equipping_item(mob/living/carbon/human/owner, obj/item/pick_item)
	if((pick_item.w_class > WEIGHT_CLASS_BULKY) && !(pick_item.item_flags & (ABSTRACT|HAND_ITEM))) // cant decide if i should limit to huge or bulky.
		pick_item.balloon_alert(owner, "arms too floppy to wield!")
		return COMPONENT_LIVING_CANT_PUT_IN_HAND

/// signal sent when owner tries to pull
/datum/mutation/elastic_arms/on_owner_try_pull(mob/living/carbon/owner, atom/movable/target, force)
	if(isliving(target))
		var/mob/living/living_target = target
		if(living_target.mob_size > MOB_SIZE_HUMAN)
			living_target.balloon_alert(owner, "arms too floppy to pull this!")
			return COMSIG_LIVING_CANCEL_PULL
	if(isitem(target))
		var/obj/item/item_target = target
		if(item_target.w_class > WEIGHT_CLASS_BULKY)
			item_target.balloon_alert(owner, "arms too floppy to pull this!")
			return COMSIG_LIVING_CANCEL_PULL



/datum/mutation/city_release
	name = "Вывернуться"
	desc = "Позволяет один раз вырваться из захвата. Рабочая рука на несколько секунд немеет."
	quality = POSITIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MINOR
	power_path = /datum/action/cooldown/city_gene/release

/datum/mutation/city_suction
	name = "Присоски"
	desc = "Мгновенный перехват ближайшей стены, в том числе в падении. Вис тратит выносливость."
	quality = POSITIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MINOR
	power_path = /datum/action/cooldown/city_gene/suction

/datum/mutation/city_tail
	name = "Хватательный хвост"
	desc = "Перехватывает один небольшой предмет из активной руки и возвращает его при повторном нажатии."
	quality = POSITIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MODERATE
	power_path = /datum/action/cooldown/city_gene/tail

/datum/mutation/city_ink
	name = "Чернильное облако"
	desc = "На несколько секунд перекрывает обзор на вашей клетке. В глубокой воде рассеивается медленнее."
	quality = POSITIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MODERATE
	power_path = /datum/action/cooldown/city_gene/ink

/datum/mutation/city_stasis
	name = "Анабиоз"
	desc = "На 20 секунд вводит тело в стазис. Помощь снаружи завершает анабиоз досрочно."
	quality = POSITIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MODERATE
	power_path = /datum/action/cooldown/city_gene/stasis

/datum/mutation/city_squeeze
	name = "Сжатие корпуса"
	desc = "На 20 секунд позволяет пролезать в вентиляцию и под деревянными дверями со щелью. Нужны свободные руки и открытое тело."
	quality = POSITIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MODERATE
	power_path = /datum/action/cooldown/city_gene/squeeze

/datum/action/cooldown/city_gene
	button_icon = 'icons/mob/actions/actions_genetic.dmi'
	button_icon_state = "adrenaline"
	check_flags = AB_CHECK_CONSCIOUS
	cooldown_time = 1 MINUTES

/datum/action/cooldown/city_gene/release
	name = "Вывернуться"
	cooldown_time = 3 MINUTES

/datum/action/cooldown/city_gene/release/Activate(atom/target)
	var/mob/living/carbon/human/patient = owner
	if(!istype(patient) || !ismovable(patient.pulledby))
		return FALSE
	var/atom/movable/puller = patient.pulledby
	puller.stop_pulling()
	var/arm = (patient.active_hand_index % 2) ? TRAIT_PARALYSIS_L_ARM : TRAIT_PARALYSIS_R_ARM
	ADD_TRAIT(patient, arm, "genetic_release")
	addtimer(CALLBACK(patient, TYPE_PROC_REF(/mob/living, remove_city_gene_trait), arm, "genetic_release"), 5 SECONDS)
	return ..()

/mob/living/proc/remove_city_gene_trait(trait, source)
	REMOVE_TRAIT(src, trait, source)

/datum/action/cooldown/city_gene/suction
	name = "Ухватиться за стену"
	cooldown_time = 20 SECONDS

/datum/action/cooldown/city_gene/suction/Activate(atom/target)
	var/mob/living/patient = owner
	var/turf/anchor = patient.find_vertical_anchor()
	if(!anchor || !patient.start_vertical_hanging(anchor_turf = anchor))
		to_chat(owner, span_warning("Здесь не за что ухватиться."))
		return FALSE
	return ..()

/datum/action/cooldown/city_gene/tail
	name = "Перехватить предмет хвостом"
	cooldown_time = 1 SECONDS
	var/obj/item/held_item
	var/hold_timer

/datum/action/cooldown/city_gene/tail/Activate(atom/target)
	var/mob/living/patient = owner
	if(QDELETED(held_item) || held_item.loc != patient)
		held_item = null
	if(held_item)
		if(!patient.put_in_hands(held_item, del_on_fail = FALSE))
			return FALSE
		held_item = null
		if(hold_timer)
			deltimer(hold_timer)
			hold_timer = null
	else
		var/obj/item/item = patient.get_active_held_item()
		if(!item || item.w_class > WEIGHT_CLASS_SMALL || !patient.temporarilyRemoveItemFromInventory(item))
			return FALSE
		item.forceMove(patient)
		held_item = item
		hold_timer = addtimer(CALLBACK(src, PROC_REF(drop_tail_item)), 30 SECONDS, TIMER_STOPPABLE)
	return ..()

/datum/action/cooldown/city_gene/tail/proc/drop_tail_item()
	if(hold_timer)
		deltimer(hold_timer)
		hold_timer = null
	if(!QDELETED(held_item) && held_item.loc == owner)
		held_item.forceMove(get_turf(owner))
	held_item = null

/datum/action/cooldown/city_gene/tail/Remove(mob/living/remove_from)
	drop_tail_item()
	return ..()

/datum/action/cooldown/city_gene/ink
	name = "Выпустить чернила"

/datum/action/cooldown/city_gene/ink/Activate(atom/target)
	var/turf/location = get_turf(owner)
	if(!location || locate(/obj/effect/city_genetic_ink) in location)
		return FALSE
	new /obj/effect/city_genetic_ink(location, HAS_TRAIT(owner, TRAIT_IMMERSED))
	return ..()

/obj/effect/city_genetic_ink
	name = "чернильное облако"
	desc = "Преграждает обзор."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	color = "#18222d"
	opacity = TRUE

/obj/effect/city_genetic_ink/Initialize(mapload, in_water = FALSE)
	. = ..()
	QDEL_IN(src, in_water ? 8 SECONDS : 4 SECONDS)

/datum/action/cooldown/city_gene/stasis
	name = "Впасть в анабиоз"
	cooldown_time = 3 MINUTES

/datum/action/cooldown/city_gene/stasis/Activate(atom/target)
	var/mob/living/patient = owner
	if(!patient.apply_status_effect(/datum/status_effect/city_genetic_stasis))
		return FALSE
	return ..()

/datum/action/cooldown/city_gene/stasis/Remove(mob/living/remove_from)
	remove_from?.remove_status_effect(/datum/status_effect/city_genetic_stasis)
	return ..()

/datum/status_effect/city_genetic_stasis
	id = "genetic_anabiosis"
	duration = 20 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/stasis

/datum/status_effect/city_genetic_stasis/on_apply()
	owner.add_traits(list(TRAIT_IMMOBILIZED, TRAIT_HANDS_BLOCKED, TRAIT_STASIS), id)
	owner.reagents?.end_metabolization(owner, FALSE)
	RegisterSignal(owner, COMSIG_CARBON_HELP_ACT, PROC_REF(wake))
	return TRUE

/datum/status_effect/city_genetic_stasis/on_remove()
	UnregisterSignal(owner, COMSIG_CARBON_HELP_ACT)
	owner.remove_traits(list(TRAIT_IMMOBILIZED, TRAIT_HANDS_BLOCKED, TRAIT_STASIS), id)

/datum/status_effect/city_genetic_stasis/proc/wake()
	SIGNAL_HANDLER
	qdel(src)

/datum/action/cooldown/city_gene/squeeze
	name = "Сжать корпус"

/datum/action/cooldown/city_gene/squeeze/Activate(atom/target)
	if(!ishuman(owner))
		return FALSE
	var/mob/living/carbon/human/patient = owner
	if(length(patient.get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD)))
		to_chat(patient, span_warning("Одежда и предметы мешают сжаться."))
		return FALSE
	ADD_TRAIT(patient, TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze")
	addtimer(CALLBACK(src, PROC_REF(expire_squeeze), WEAKREF(patient)), 20 SECONDS)
	return ..()

/datum/action/cooldown/city_gene/squeeze/Remove(mob/living/remove_from)
	if(remove_from)
		expire_squeeze(WEAKREF(remove_from))
	return ..()

/obj/structure/mineral_door/wood/CanAllowThrough(atom/movable/mover, border_dir)
	var/mob/living/carbon/human/patient = mover
	if(istype(patient) && HAS_TRAIT_FROM(patient, TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze") && !length(patient.get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD)))
		return TRUE
	return ..()

/datum/action/cooldown/city_gene/squeeze/proc/expire_squeeze(datum/weakref/patient_ref)
	var/mob/living/patient = patient_ref?.resolve()
	if(!patient)
		return
	if(istype(patient.loc, /obj/machinery/atmospherics))
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(expire_city_ventcrawl), patient_ref), 2 SECONDS)
		return
	patient.remove_city_gene_trait(TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze")

/proc/expire_city_ventcrawl(datum/weakref/patient_ref)
	var/mob/living/patient = patient_ref?.resolve()
	if(!patient)
		return
	if(istype(patient.loc, /obj/machinery/atmospherics))
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(expire_city_ventcrawl), patient_ref), 2 SECONDS)
	else
		patient.remove_city_gene_trait(TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze")

/datum/mutation/city_photophobia
	name = "Светобоязнь"
	desc = "Яркое постоянное освещение вызывает временное помутнение зрения."
	quality = NEGATIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MINOR

/datum/mutation/city_photophobia/on_life(seconds_per_tick)
	var/turf/location = get_turf(owner)
	if(location?.get_lumcount() > 0.65)
		owner.set_eye_blur_if_lower(3 SECONDS)

/datum/mutation/city_tremor
	name = "Сбой мелкой моторики"
	desc = "Дрожь в руках снижает точность ручных действий."
	quality = NEGATIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MINOR

/datum/mutation/city_tremor/on_acquiring(mob/living/carbon/human/owner)
	. = ..()
	if(.)
		ADD_TRAIT(owner, TRAIT_CLUMSY, REF(src))

/datum/mutation/city_tremor/on_losing(mob/living/carbon/human/owner)
	REMOVE_TRAIT(owner, TRAIT_CLUMSY, REF(src))
	return ..()

/datum/mutation/city_drug_reaction
	name = "Реакция на медпрепараты II класса"
	desc = "Лекарства второго класса во время метаболизма вызывают тошноту и боль."
	quality = NEGATIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MINOR

/datum/mutation/city_drug_reaction/on_life(seconds_per_tick)
	if(owner.reagents?.has_reagent(/datum/reagent/medicine/c2, needs_metabolizing = TRUE, check_subtypes = TRUE))
		owner.adjust_disgust(seconds_per_tick * 2)
		owner.get_bodypart(BODY_ZONE_CHEST)?.add_bodypart_pain(seconds_per_tick)

/datum/mutation/city_chrome_intolerance
	name = "Непереносимость хрома"
	desc = "Во время сильного перегрева вызывает сбои работы с нейроинтерфейсом."
	quality = NEGATIVE
	locked = TRUE
	instability = HUMANOIDITY_LOAD_MODERATE

/datum/mutation/hulk/rescue
	name = "Спасательное отупление"
	desc = "Кратковременная форма для работы в завале. Сохраняет связную речь."
	locked = TRUE
	scream_delay = 0
	conflicts = list(/datum/mutation/hulk, /datum/mutation/hulk/ork, /datum/mutation/hulk/superhuman)
	mutation_traits = list(TRAIT_HULK, TRAIT_PUSHIMMUNE)

/datum/mutation/hulk/rescue/add_speechmod()
	return

/datum/mutation/hulk/rescue/proc/end_rescue()
	if(dna)
		dna.remove_mutation(type, GLOB.standard_mutation_sources)

/datum/mutation/hulk/rescue/on_acquiring(mob/living/carbon/human/owner)
	. = ..()
	if(.)
		addtimer(CALLBACK(src, PROC_REF(end_rescue)), 45 SECONDS)

/datum/mutation/city_chrome_intolerance/on_life(seconds_per_tick)
	if(owner.chromity_overheat < owner.get_effective_chromity() * 0.75 || !owner.chromity || !SPT_PROB(5, seconds_per_tick))
		return
	var/obj/item/organ/cyberimp/implant = locate(/obj/item/organ/cyberimp) in owner.organs
	if(implant)
		implant.emp_act(EMP_LIGHT)
		to_chat(owner, span_warning("Перегрев вызвал кратковременный сбой импланта."))

/mob/living
	var/list/city_genetics_attributes
	var/list/city_genetics_attribute_timers

/mob/living/proc/apply_city_genetic_attribute(attribute_id, value)
	if(cp13_genemod_block_reason(src))
		return FALSE
	LAZYINITLIST(city_genetics_attributes)
	LAZYINITLIST(city_genetics_attribute_timers)
	var/timer = city_genetics_attribute_timers[attribute_id]
	if(timer)
		deltimer(timer)
	city_genetics_attributes[attribute_id] = value
	city_genetics_attribute_timers[attribute_id] = addtimer(CALLBACK(src, PROC_REF(clear_city_genetic_attribute), attribute_id), 5 MINUTES, TIMER_STOPPABLE)
	to_chat(src, span_notice("Генетическая коррекция [value > 0 ? "+" : ""][value] ([attribute_id]) действует пять минут."))

/mob/living/proc/clear_city_genetic_attribute(attribute_id)
	city_genetics_attributes -= attribute_id
	city_genetics_attribute_timers -= attribute_id
	to_chat(src, span_notice("Генетическая коррекция ([attribute_id]) завершилась."))
