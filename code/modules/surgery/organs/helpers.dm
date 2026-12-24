/**
 * Get the organ object from the mob matching the passed in typepath
 *
 * Arguments:
 * * typepath The typepath of the organ to get
 */
/mob/proc/get_organ_by_type(typepath)
	RETURN_TYPE(/obj/item/organ)
	return

/**
 * Get organ objects by zone
 *
 * This will return a list of all the organs that are relevant to the zone that is passedin
 *
 * Arguments:
 * * zone [a BODY_ZONE_X define](https://github.com/tgstation/tgstation/blob/master/code/__DEFINES/combat.dm#L187-L200)
 */
/mob/proc/get_organs_for_zone(zone)
	return

/**
 * Returns a list of all organs in specified slot
 *
 * Arguments:
 * * slot Slot to get the organs from
 */
/mob/proc/get_organ_slot(slot, slot_index = 1)
	return

/mob/living/carbon/get_organ_by_type(typepath)
	return (locate(typepath) in organs)

/mob/living/carbon/get_organs_for_zone(zone, include_children = FALSE)
	var/valid_organs = list()
	for(var/obj/item/organ/organ as anything in organs)
		if(zone == organ.zone)
			valid_organs += organ
		else if(include_children && zone == deprecise_zone(organ.zone))
			valid_organs += organ
	return valid_organs

/proc/organ_slot_storage_key(slot, slot_index = 1)
	if(slot_index <= 1)
		return slot
	return "[slot]#[slot_index]"

/proc/organ_slot_base_key(slot)
	if(!istext(slot))
		return slot
	var/index_suffix = findtext(slot, "#")
	return index_suffix ? copytext(slot, 1, index_suffix) : slot

/mob/living/carbon/get_organ_slot(slot, slot_index = 1)
	. = organs_slot[organ_slot_storage_key(slot, slot_index)]

/**
 * Returns a list of all missing organs this species should have
 *
 * list [key] is the ORGAN_SLOT missing an organ, list value is the text name of the slot organ
 */
/mob/living/carbon/human/proc/get_missing_organs()
	var/mob/living/carbon/human/humantarget = src
	var/list/missing_organs = list()

	if(!humantarget.get_organ_slot(ORGAN_SLOT_BRAIN))
		missing_organs[ORGAN_SLOT_BRAIN] = "Brain"
	if(humantarget.needs_heart() && !humantarget.get_organ_slot(ORGAN_SLOT_HEART))
		missing_organs[ORGAN_SLOT_HEART] = "Heart"
	if(!HAS_TRAIT_FROM(humantarget, TRAIT_NOBREATH, SPECIES_TRAIT) && !isnull(humantarget.dna.species.mutantlungs) && !humantarget.get_organ_slot(ORGAN_SLOT_LUNGS))
		missing_organs[ORGAN_SLOT_LUNGS] = "Lungs"
	if(!HAS_TRAIT_FROM(humantarget, TRAIT_LIVERLESS_METABOLISM, SPECIES_TRAIT) && !isnull(humantarget.dna.species.mutantliver) && !humantarget.get_organ_slot(ORGAN_SLOT_LIVER))
		missing_organs[ORGAN_SLOT_LIVER] = "Liver"
	if(!HAS_TRAIT_FROM(humantarget, TRAIT_NOHUNGER, SPECIES_TRAIT) && !isnull(humantarget.dna.species.mutantstomach) && !humantarget.get_organ_slot(ORGAN_SLOT_STOMACH))
		missing_organs[ORGAN_SLOT_STOMACH] ="Stomach"
	if(!isnull(humantarget.dna.species.mutanttongue) && !humantarget.get_organ_slot(ORGAN_SLOT_TONGUE))
		missing_organs[ORGAN_SLOT_TONGUE] = "Tongue"
	if(!isnull(humantarget.dna.species.mutantears) && !humantarget.get_organ_slot(ORGAN_SLOT_EARS))
		missing_organs[ORGAN_SLOT_EARS] = "Ears"
	if(!isnull(humantarget.dna.species.mutanteyes) && !humantarget.get_organ_slot(ORGAN_SLOT_EYES))
		missing_organs[ORGAN_SLOT_EYES] = "Eyes"

	var/list/layout = dna?.species?.cp13_layout()
	for(var/key in layout)
		var/obj/item/organ/expected = layout[key]
		if(!expected)
			missing_organs -= key
		else if(!get_organ_slot(key))
			missing_organs[key] = initial(expected.name)
	return missing_organs

/// Only CP13 playable species opt into anatomy overrides. A null value reserves
/// a function supplied by a different organ, or omits it entirely.
/datum/species/proc/cp13_anatomy()
	return list()

/datum/species/proc/cp13_layout()
	if(!cyberpunk_genetics_map() || !cp13_species_catalog()[id])
		return
	var/static/list/layouts = list()
	if(!layouts[type])
		var/list/layout = cp13_anatomy()
		if(!("cp13_nose" in layout))
			layout["cp13_nose"] = /obj/item/organ/cp13_nose
		layouts[type] = layout
	return layouts[type]

/obj/item/organ/cp13_nose
	name = "нос"
	slot = "cp13_nose"
	zone = BODY_ZONE_HEAD
	icon_state = "tongue"

/obj/item/organ
	/// Only the primary item is a physical graft. Typed functions live in
	/// organs_slot for e.g. hearing and metabolism, never in a limb or organs.
	var/list/cp13_functions
	var/list/cp13_parts
	var/obj/item/organ/cp13_parent
	var/cp13_hit_tick
	var/cp13_hit_slot
	var/cp13_hit_amount
	var/cp13_forwarding

/obj/item/organ/proc/cp13_working()
	return owner && !(organ_flags & (ORGAN_FAILING | ORGAN_UNUSABLE)) && damage < maxHealth && !implant_power_off && (!cp13_parent || cp13_parent.cp13_working())

/mob/living/carbon/proc/cp13_has(organ_slot, organ_path)
	var/obj/item/organ/installed = get_organ_slot(organ_slot)
	return istype(installed, organ_path) && installed.cp13_working()

/obj/item/organ/proc/cp13_slots_free(mob/living/carbon/receiver, obj/item/organ/replacing)
	for(var/key in cp13_functions)
		var/obj/item/organ/occupied = receiver?.get_organ_slot(key)
		if(occupied && (!replacing || occupied.cp13_parent != replacing))
			return FALSE
	return TRUE

/obj/item/organ/proc/cp13_install_parts(mob/living/carbon/receiver)
	for(var/key in cp13_functions)
		var/path = cp13_functions[key]
		var/obj/item/organ/part = new path
		part.cp13_parent = src
		part.maxHealth = maxHealth
		part.low_threshold = maxHealth * 0.25
		part.high_threshold = maxHealth * 0.75
		if(!part.mob_insert(receiver, TRUE, NO_ID_TRANSFER))
			part.cp13_parent = null
			qdel(part)
			continue
		receiver.organs -= part
		LAZYADD(cp13_parts, part)
	cp13_sync_damage()

/obj/item/organ/proc/cp13_release_parts()
	for(var/obj/item/organ/part as anything in cp13_parts)
		part.cp13_parent = null
		if(part.owner)
			part.mob_remove(part.owner, TRUE, NO_ID_TRANSFER)
		qdel(part)
	cp13_parts = null

/obj/item/organ/proc/cp13_sync_damage()
	for(var/obj/item/organ/part as anything in cp13_parts)
		part.maxHealth = maxHealth
		part.damage = damage
		part.check_damage_thresholds()
		part.prev_damage = damage
		if(part.slot == ORGAN_SLOT_EYES)
			owner?.update_code_fov()

/// An area effect may visit eyes, ears and brain in one tick. Apply the
/// strongest hit once. Repeated hits to a single slot are still independent.
/obj/item/organ/proc/cp13_shared_delta(channel, amount)
	if(amount < 0)
		cp13_hit_tick = null
		return amount
	if(cp13_hit_tick == world.time && channel != cp13_hit_slot && cp13_hit_amount * amount > 0)
		if(abs(amount) <= abs(cp13_hit_amount))
			return 0
		. = amount - cp13_hit_amount
	else
		. = amount
	cp13_hit_tick = world.time
	cp13_hit_amount = amount
	cp13_hit_slot = channel

/obj/item/organ/proc/cp13_scan_name()
	var/static/list/functions = list(ORGAN_SLOT_BRAIN = "мозг", ORGAN_SLOT_EYES = "зрение", ORGAN_SLOT_EARS = "слух", ORGAN_SLOT_HEART = "сердце", ORGAN_SLOT_LIVER = "печень", ORGAN_SLOT_STOMACH = "пищеварение", ORGAN_SLOT_LUNGS = "дыхание", ORGAN_SLOT_TONGUE = "речь", ORGAN_SLOT_SKIN = "кожа", "cp13_nose" = "обоняние")
	. = capitalize(name)
	if(length(cp13_functions))
		var/list/labels = list(functions[slot] || name)
		for(var/key in cp13_functions)
			labels += functions[key] || key
		. += " ([jointext(labels, ", ")])"
	var/list/origin = cp13_species_catalog()[cp13_donor_species]
	if(origin)
		. += " — [origin[2]]"
