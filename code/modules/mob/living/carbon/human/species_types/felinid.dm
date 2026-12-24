//Subtype of human
/datum/species/human/felinid
	name = "Felinid"
	id = SPECIES_FELINE
	examine_limb_id = SPECIES_HUMAN
	mutantbrain = /obj/item/organ/brain/felinid
	mutanttongue = /obj/item/organ/tongue/cat
	mutantears = /obj/item/organ/ears/cat
	mutanteyes = /obj/item/organ/eyes/felinid
	mutant_organs = list(
		/obj/item/organ/tail/cat = "Cat",
	)
	inherent_traits = list(
		TRAIT_CATLIKE_GRACE,
		TRAIT_HATED_BY_DOGS,
		TRAIT_USES_SKINTONES,
		TRAIT_WATER_HATER,
	)
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_PRIDE | MIRROR_MAGIC | RACE_SWAP | ERT_SPAWN | SLIME_EXTRACT
	species_language_holder = /datum/language_holder/felinid
	payday_modifier = 1.0
	family_heirlooms = list(/obj/item/toy/cattoy)
	/// When false, this is a felinid created by mass-purrbation
	var/original_felinid = TRUE
	/// Yummy!
	species_cookie = /obj/item/food/nugget

/datum/species/human/felinid/on_species_gain(mob/living/carbon/human/human_who_gained_species, datum/species/old_species, pref_load, regenerate_icons = TRUE, replace_missing = TRUE)
	if(!pref_load) //Hah! They got forcefully purrbation'd. Force default felinid parts on them if they have no mutant parts in those areas!
		if(human_who_gained_species.dna.features[FEATURE_TAIL_CAT] == SPRITE_ACCESSORY_NONE)
			human_who_gained_species.dna.features[FEATURE_TAIL_CAT] = get_consistent_feature_entry(SSaccessories.feature_list[FEATURE_TAIL_CAT])
		if(human_who_gained_species.dna.features[FEATURE_EARS] == SPRITE_ACCESSORY_NONE)
			human_who_gained_species.dna.features[FEATURE_EARS] = get_consistent_feature_entry(SSaccessories.feature_list[FEATURE_EARS])

	if(cyberpunk_genetics_map() && human_who_gained_species.dna.features[FEATURE_EARS] == SPRITE_ACCESSORY_NONE)
		human_who_gained_species.dna.features[FEATURE_EARS] = /datum/sprite_accessory/ears/cat::name
	// Swapping out feline ears for normal ol' human ears if they have invisible cat ears.
	if(human_who_gained_species.dna.features[FEATURE_EARS] == SPRITE_ACCESSORY_NONE)
		mutantears = /obj/item/organ/ears
	. = ..()
	if(cyberpunk_genetics_map())
		REMOVE_TRAIT(human_who_gained_species, TRAIT_CATLIKE_GRACE, SPECIES_TRAIT)

/datum/species/human/felinid/get_hiss_sound(mob/living/carbon/human/felinid)
	return 'sound/mobs/humanoids/felinid/felinid_hiss.ogg'

/datum/species/human/felinid/cp13_anatomy()
	return list(
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/cat/cp13_feline,
		ORGAN_SLOT_VOICE = /obj/item/organ/vocal_cords/cp13_feline,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cat/cp13_feline,
	)

/obj/item/organ/ears/cat/cp13_feline
	name = "уши фелинида"
	desc = "Вестибулярный аппарат помогает удержать равновесие при падении."

/obj/item/organ/tongue/cat/cp13_feline
	name = "шершавый язык фелинида"
	actions_types = list(/datum/action/cooldown/cp13_species/groom)

/datum/action/cooldown/cp13_species/groom
	name = "Вылизать рану"
	desc = "За пять секунд ускоряет заживление пореза, прокола или ожога мягких тканей. Не восстанавливает очки здоровья."
	button_icon_state = "scan"

/datum/action/cooldown/cp13_species/groom/proc/can_groom(datum/wound/injury)
	if(QDELETED(injury) || !injury.limb || !IS_ORGANIC_LIMB(injury.limb))
		return FALSE
	return istype(injury, /datum/wound/slash/flesh) || istype(injury, /datum/wound/pierce/bleed) || istype(injury, /datum/wound/burn/flesh)

/datum/action/cooldown/cp13_species/groom/Activate(atom/target)
	var/mob/living/carbon/human/cat = owner
	if(!istype(cat) || cat.is_mouth_covered() || !cat.cp13_has(ORGAN_SLOT_TONGUE, /obj/item/organ/tongue/cat/cp13_feline))
		return FALSE
	var/datum/wound/selected
	for(var/datum/wound/injury as anything in cat.all_wounds)
		if(!can_groom(injury))
			continue
		selected = injury
		if(injury.limb.body_zone == cat.zone_selected)
			break
	if(!selected)
		cat.balloon_alert(cat, "нет ран мягких тканей")
		return FALSE
	if(!do_after(cat, 5 SECONDS, target = cat) || owner != cat || !can_groom(selected) || selected.victim != cat || cat.is_mouth_covered() || !cat.cp13_has(ORGAN_SLOT_TONGUE, /obj/item/organ/tongue/cat/cp13_feline))
		return FALSE
	selected.on_xadone(12)
	StartCooldown()
	return TRUE

/obj/item/organ/vocal_cords/cp13_feline
	name = "голосовые связки фелинида"
	actions_types = list(/datum/action/cooldown/cp13_species/purr)

/datum/action/cooldown/cp13_species/purr
	name = "Мурчать"
	desc = "Улучшает настроение слушателей в трёх клетках. На полулюдей и антропоморфов не действует."
	button_icon_state = "voice_of_god"
	cooldown_time = 1 MINUTES

/mob/living/carbon/human/var/cp13_last_purr_until = 0

/datum/action/cooldown/cp13_species/purr/Activate(atom/target)
	var/mob/living/carbon/human/cat = owner
	if(!istype(cat) || !cat.can_speak() || !cat.cp13_has(ORGAN_SLOT_VOICE, /obj/item/organ/vocal_cords/cp13_feline))
		return FALSE
	cat.audible_message(span_notice("[cat] тихо мурлычет."))
	for(var/mob/living/carbon/human/listener in hearers(3, cat))
		if(listener == cat || listener.stat != CONSCIOUS || HAS_TRAIT(listener, TRAIT_DEAF) || listener.cp13_last_purr_until > world.time)
			continue
		var/list/entry = cp13_species_catalog()[listener.dna?.species?.id]
		if(entry && (entry[1] == "Полулюди" || entry[1] == "Антропоморфы"))
			continue
		listener.cp13_last_purr_until = world.time + 1 MINUTES
		listener.adjust_mood(1, share_cohort = FALSE)
	StartCooldown()
	return TRUE

/datum/species/human/cp13_kitsune/on_species_gain(mob/living/carbon/human/recipient, datum/species/old_species, pref_load, regenerate_icons = TRUE, replace_missing = TRUE)
	if(cyberpunk_genetics_map())
		if(recipient.dna.features[FEATURE_EARS] == SPRITE_ACCESSORY_NONE)
			recipient.dna.features[FEATURE_EARS] = /datum/sprite_accessory/ears/fox::name
		if(recipient.dna.features[FEATURE_VULPKANIN_TAIL] == SPRITE_ACCESSORY_NONE)
			recipient.dna.features[FEATURE_VULPKANIN_TAIL] = /datum/sprite_accessory/tails/vulpkanin/fluffy::name
	return ..()

/datum/species/human/cp13_kitsune/cp13_anatomy()
	return list(
		ORGAN_SLOT_EARS = /obj/item/organ/ears/fox/cp13_kitsune,
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain/cp13_kitsune,
		ORGAN_SLOT_EXTERNAL_TAIL = /obj/item/organ/tail/vulpkanin/cp13_kitsune,
	)

/obj/item/organ/ears/fox/cp13_kitsune
	name = "уши кицунэ"
	desc = "Различают обычную речь на девять клеток дальше и указывают направление и расстояние."

/obj/item/organ/tail/vulpkanin/cp13_kitsune
	name = "хвост кицунэ"
	desc = "Удерживает равновесие при падении."

/obj/item/organ/brain/cp13_kitsune
	name = "мозг кицунэ"
	/// Remember only voices actually heard while their owner was visible.
	var/list/familiar_voices = list()

/mob/living/proc/cp13_fox_hearing()
	var/mob/living/carbon/listener = src
	return istype(listener) && listener.cp13_has(ORGAN_SLOT_EARS, /obj/item/organ/ears/fox/cp13_kitsune)

/mob/living/proc/cp13_known_voice(mob/living/carbon/human/speaker, visible)
	var/mob/living/carbon/listener = src
	if(!istype(listener) || !istype(speaker) || !listener.cp13_has(ORGAN_SLOT_BRAIN, /obj/item/organ/brain/cp13_kitsune) || HAS_TRAIT(speaker, TRAIT_UNKNOWN_VOICE) || speaker.is_incognito())
		return FALSE
	var/obj/item/organ/brain/cp13_kitsune/brain = get_organ_slot(ORGAN_SLOT_BRAIN)
	var/voice = speaker.get_voice()
	if(!voice)
		return FALSE
	if(visible && !(voice in brain.familiar_voices))
		if(length(brain.familiar_voices) >= 40)
			brain.familiar_voices.Cut(1, 2)
		brain.familiar_voices += voice
	return voice in brain.familiar_voices

/proc/mass_purrbation()
	for(var/mob in GLOB.human_list)
		purrbation_apply(mob)
		CHECK_TICK

/proc/mass_remove_purrbation()
	for(var/mob in GLOB.human_list)
		purrbation_remove(mob)
		CHECK_TICK

/proc/purrbation_toggle(mob/living/carbon/human/target_human, silent = FALSE)
	if(!ishuman(target_human))
		return
	if(!istype(target_human.get_organ_slot(ORGAN_SLOT_EARS), /obj/item/organ/ears/cat))
		purrbation_apply(target_human, silent = silent)
		. = TRUE
	else
		purrbation_remove(target_human, silent = silent)
		. = FALSE

/proc/purrbation_apply(mob/living/carbon/human/soon_to_be_felinid, silent = FALSE)
	if(!ishuman(soon_to_be_felinid) || isfelinid(soon_to_be_felinid))
		return
	if(ishumanbasic(soon_to_be_felinid))
		soon_to_be_felinid.set_species(/datum/species/human/felinid)
		var/datum/species/human/felinid/cat_species = soon_to_be_felinid.dna.species
		cat_species.original_felinid = FALSE
	else
		// This removes the spines if they exist
		var/obj/item/organ/spines/current_spines = soon_to_be_felinid.get_organ_slot(ORGAN_SLOT_EXTERNAL_SPINES)
		if(current_spines)
			current_spines.Remove(soon_to_be_felinid, special = TRUE)
			qdel(current_spines)

		// Without this line the tails would be invisible. This is because cat tail and ears default to None.
		// Humans get converted directly to felinids, and the key is handled in on_species_gain.
		// Now when we get mob.dna.features[feature_key], it returns None, which is why the tail is invisible.
		// stored_feature_id is only set once (the first time an organ is inserted), so this should be safe.
		var/obj/item/organ/ears/cat/kitty_ears = new
		kitty_ears.Insert(soon_to_be_felinid, special = TRUE, movement_flags = DELETE_IF_REPLACED)
		if(should_visual_organ_apply_to(/obj/item/organ/tail/cat, soon_to_be_felinid)) //only give them a tail if they actually have sprites for it / are a compatible subspecies.
			var/obj/item/organ/tail/cat/kitty_tail = new
			kitty_tail.Insert(soon_to_be_felinid, special = TRUE, movement_flags = DELETE_IF_REPLACED)

	if(!silent)
		to_chat(soon_to_be_felinid, span_boldnotice("Something is nya~t right."))
		playsound(get_turf(soon_to_be_felinid), 'sound/effects/meow1.ogg', 50, TRUE, -1)

/proc/purrbation_remove(mob/living/carbon/human/purrbated_human, silent = FALSE)
	if(isfelinid(purrbated_human))
		var/datum/species/human/felinid/cat_species = purrbated_human.dna.species
		if(cat_species.original_felinid)
			return // Don't display the to_chat message
		purrbated_human.set_species(/datum/species/human)
	else if(ishuman(purrbated_human) && !ishumanbasic(purrbated_human))
		var/datum/species/target_species = purrbated_human.dna.species

		// From the previous check we know they're not a felinid, therefore removing cat ears and tail is safe
		var/obj/item/organ/tail/old_tail = purrbated_human.get_organ_slot(ORGAN_SLOT_EXTERNAL_TAIL)
		if(istype(old_tail, /obj/item/organ/tail/cat))
			old_tail.Remove(purrbated_human, special = TRUE)
			qdel(old_tail)
			// Locate does not work on assoc lists, so we do it by hand
			for(var/external_organ in target_species.mutant_organs)
				if(!should_visual_organ_apply_to(external_organ, purrbated_human))
					continue
				if(ispath(external_organ, /obj/item/organ/tail))
					var/obj/item/organ/tail/new_tail = new external_organ()
					new_tail.Insert(purrbated_human, special = TRUE, movement_flags = DELETE_IF_REPLACED)
				// Don't forget the spines we removed earlier
				else if(ispath(external_organ, /obj/item/organ/spines))
					var/obj/item/organ/spines/new_spines = new external_organ()
					new_spines.Insert(purrbated_human, special = TRUE, movement_flags = DELETE_IF_REPLACED)

		var/obj/item/organ/ears/old_ears = purrbated_human.get_organ_slot(ORGAN_SLOT_EARS)
		if(istype(old_ears, /obj/item/organ/ears/cat))
			var/obj/item/organ/new_ears = new target_species.mutantears()
			new_ears.Insert(purrbated_human, special = TRUE, movement_flags = DELETE_IF_REPLACED)
	if(!silent)
		to_chat(purrbated_human, span_boldnotice("You are no longer a cat."))

/datum/species/human/felinid/prepare_human_for_preview(mob/living/carbon/human/human_for_preview)
	human_for_preview.set_haircolor("#ffcccc", update = FALSE) // pink
	human_for_preview.set_hairstyle("Hime Cut", update = TRUE)

	var/obj/item/organ/ears/cat/cat_ears = human_for_preview.get_organ_by_type(/obj/item/organ/ears/cat)
	if (cat_ears)
		cat_ears.color = human_for_preview.hair_color
		human_for_preview.update_hair()

/datum/species/human/felinid/get_physical_attributes()
	return "Felinids are very similar to humans in almost all respects, with their biggest differences being the ability to lick their wounds, \
		and an increased sensitivity to noise, which is often detrimental. They are also rather fond of eating oranges."

/datum/species/human/felinid/get_species_description()
	return "Felinids are one of the many types of bespoke genetic \
		modifications to come of humanity's mastery of genetic science, and are \
		also one of the most common. Meow?"

/datum/species/human/felinid/get_species_lore()
	return list(
		"Bio-engineering at its felinest, Felinids are the peak example of humanity's mastery of genetic code. \
			One of many \"Animalid\" variants, Felinids are the most popular and common, as well as one of the \
			biggest points of contention in genetic-modification.",

		"Body modders were eager to splice human and feline DNA in search of the holy trifecta: ears, eyes, and tail. \
			These traits were in high demand, with the corresponding side effects of vocal and neurochemical changes being seen as a minor inconvenience.",

		"Sadly for the Felinids, they were not minor inconveniences. Shunned as subhuman and monstrous by many, Felinids (and other Animalids) \
			sought their greener pastures out in the colonies, cloistering in communities of their own kind. \
			As a result, outer Human space has a high Animalid population.",
	)

// Felinids are subtypes of humans.
// This shouldn't call parent or we'll get a buncha human related perks (though it doesn't have a reason to).
/datum/species/human/felinid/create_pref_unique_perks()
	var/list/to_add = list()

	to_add += list(
		list(
			SPECIES_PERK_TYPE = SPECIES_POSITIVE_PERK,
			SPECIES_PERK_ICON = "grin-tongue",
			SPECIES_PERK_NAME = "Уход за собой",
			SPECIES_PERK_DESC = "Фелиниды могут лизать раны, чтобы остановить кровотечение.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEUTRAL_PERK,
			SPECIES_PERK_ICON = FA_ICON_PERSON_FALLING,
			SPECIES_PERK_NAME = "Кошачья грация",
			SPECIES_PERK_DESC = "Фелиниды обладают кошачьими инстинктами, позволяющими им приземляться на ноги.  \
				Вместо того, чтобы быть сбитым с ног при падении, вы получите только короткое замедление. \
				Однако у них нет кошачьих лап, и падение наносит повышенный урон.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEGATIVE_PERK,
			SPECIES_PERK_ICON = "assistive-listening-systems",
			SPECIES_PERK_NAME = "Чувствительный слух",
			SPECIES_PERK_DESC = "Фелиниды более чувствительны к громким звукам, например от светошумовых гранат.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEGATIVE_PERK,
			SPECIES_PERK_ICON = "shower",
			SPECIES_PERK_NAME = "Гидрофобия",
			SPECIES_PERK_DESC = "Фелиниды не любят, когда на них попадает вода.",
		),
		list(
			SPECIES_PERK_TYPE = SPECIES_NEGATIVE_PERK,
			SPECIES_PERK_ICON = FA_ICON_ANGRY,
			SPECIES_PERK_NAME = "'Fight or Flight' Defense Response",
			SPECIES_PERK_DESC = "Felinids who become mentally unstable (and deprived of food) exhibit an \
				extreme 'fight or flight' response against aggressors. They sometimes bite people. Violently.",
		),
	)
	return to_add
