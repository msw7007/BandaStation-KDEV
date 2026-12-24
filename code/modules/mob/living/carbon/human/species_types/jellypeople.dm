///The rate at which slimes regenerate their jelly normally
#define JELLY_REGEN_RATE 1.5
///The rate at which slimes regenerate their jelly when they completely run out of it and start taking damage, usually after having cannibalized all their limbs already
#define JELLY_REGEN_RATE_EMPTY 2.5
///The blood volume at which slimes begin to start losing nutrition -- so that IV drips can work for blood deficient slimes
#define BLOOD_VOLUME_LOSE_NUTRITION 550

/datum/species/jelly
	// Entirely alien beings that seem to be made entirely out of gel. They have three eyes and a skeleton visible within them.
	name = "\improper Jellyperson"
	plural_form = "Jellypeople"
	id = SPECIES_JELLYPERSON
	examine_limb_id = SPECIES_JELLYPERSON
	inherent_biotypes = MOB_ORGANIC|MOB_HUMANOID|MOB_SLIME
	inherent_traits = list(
		TRAIT_MUTANT_COLORS,
		TRAIT_TOXINLOVER,
	)
	mutanttongue = /obj/item/organ/tongue/jelly
	mutantlungs = /obj/item/organ/lungs/slime
	mutanteyes = /obj/item/organ/eyes/jelly
	mutantheart = null
	meat = /obj/item/food/meat/slab/human/mutant/slime
	exotic_bloodtype = BLOOD_TYPE_TOX
	blood_deficiency_drain_rate = JELLY_REGEN_RATE + BLOOD_DEFICIENCY_MODIFIER
	coldmod = 6   // = 3x cold damage
	heatmod = 0.5 // = 1/4x heat damage
	payday_modifier = 1.0
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_PRIDE | MIRROR_MAGIC | RACE_SWAP | ERT_SPAWN | SLIME_EXTRACT
	inherent_factions = list(FACTION_SLIME)
	species_language_holder = /datum/language_holder/jelly
	hair_color_mode = USE_MUTANT_COLOR
	hair_alpha = 150
	facial_hair_alpha = 150
	bodypart_overrides = list(
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/jelly,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/jelly,
		BODY_ZONE_HEAD = /obj/item/bodypart/head/jelly,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/jelly,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/jelly,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/jelly,
	)
	var/datum/action/innate/regenerate_limbs/regenerate_limbs

/datum/species/jelly/on_species_gain(mob/living/carbon/new_jellyperson, datum/species/old_species, pref_load, regenerate_icons)
	. = ..()
	if(id == "slime" && cp13_layout())
		new_jellyperson.AddElement(/datum/element/soft_landing)
		return
	if(ishuman(new_jellyperson))
		regenerate_limbs = new
		regenerate_limbs.Grant(new_jellyperson)
	new_jellyperson.AddElement(/datum/element/soft_landing)
	RegisterSignal(new_jellyperson, COMSIG_HUMAN_ON_HANDLE_BLOOD, PROC_REF(slime_blood))

/datum/species/jelly/on_species_loss(mob/living/carbon/former_jellyperson, datum/species/new_species, pref_load)
	if(regenerate_limbs)
		regenerate_limbs.Remove(former_jellyperson)
	former_jellyperson.RemoveElement(/datum/element/soft_landing)
	UnregisterSignal(former_jellyperson, COMSIG_HUMAN_ON_HANDLE_BLOOD)
	return ..()

/datum/species/jelly/proc/slime_blood(mob/living/carbon/human/slime, seconds_per_tick)
	SIGNAL_HANDLER

	if(slime.stat == DEAD)
		return HANDLE_BLOOD_HANDLED

	// In the following code, do not cache blood volumes.
	// They are repeadetly updated and caching can introduce bugs.

	// Blood regen thresholds use your real amount of blood.
	if(slime.get_blood_volume() <= 0)
		slime.adjust_blood_volume(JELLY_REGEN_RATE_EMPTY * slime.physiology.blood_regen_mod * seconds_per_tick)
		slime.adjust_brute_loss(2.5 * seconds_per_tick)
		to_chat(slime, span_danger("You feel empty!"))

	// Same logic applies here.
	if(slime.get_blood_volume() < BLOOD_VOLUME_NORMAL)
		if(slime.nutrition >= NUTRITION_LEVEL_STARVING)
			slime.adjust_blood_volume(JELLY_REGEN_RATE * slime.physiology.blood_regen_mod * seconds_per_tick)
			if(slime.get_blood_volume() <= BLOOD_VOLUME_LOSE_NUTRITION) // don't lose nutrition if we are above a certain threshold, otherwise slimes on IV drips will still lose nutrition
				slime.adjust_nutrition(-1.25 * seconds_per_tick)

	// If you're on saline, you don't feel the effects of bloodloss.
	if(slime.get_blood_volume(apply_modifiers = TRUE) < BLOOD_VOLUME_OKAY)
		if(SPT_PROB(2.5, seconds_per_tick))
			to_chat(slime, span_danger("You feel drained!"))

	// Saline can prevent you from cannibalizing yourself.
	if(slime.get_blood_volume(apply_modifiers = TRUE) < BLOOD_VOLUME_BAD)
		Cannibalize_Body(slime)

	regenerate_limbs?.build_all_button_icons(UPDATE_BUTTON_STATUS)
	return HANDLE_BLOOD_NO_NUTRITION_DRAIN|HANDLE_BLOOD_NO_OXYLOSS

/datum/species/jelly/proc/Cannibalize_Body(mob/living/carbon/human/H)
	var/list/limbs_to_consume = list(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG) - H.get_missing_limbs()
	var/obj/item/bodypart/consumed_limb
	if(!length(limbs_to_consume))
		H.losebreath++
		return
	if(H.num_legs) //Legs go before arms
		limbs_to_consume -= list(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM)
	consumed_limb = H.get_bodypart(pick(limbs_to_consume))
	consumed_limb.drop_limb()
	to_chat(H, span_userdanger("Your [consumed_limb] is drawn back into your body, unable to maintain its shape!"))
	qdel(consumed_limb)
	H.adjust_blood_volume(20 * H.physiology.blood_regen_mod)

/datum/species/jelly/get_species_description()
	return "Jellypeople are a strange and alien species with three eyes, made entirely out of gel."

/datum/species/jelly/get_species_lore()
	return list(
		"Jellypeople are actively being experimented on my Nanotrasen scientists, who are trying to unlock the secrets of their unique biology.",
	)

/datum/species/jelly/prepare_human_for_preview(mob/living/carbon/human/human)
	human.dna.features[FEATURE_MUTANT_COLOR] = COLOR_PINK
	human.hairstyle = "Bob Hair 2"
	human.hair_color = COLOR_PINK
	human.update_body(is_creating = TRUE)

// Unique handling for slime blood here, it's got some unique properties that warrant a more detailed desc.
// They may not be roundstart but in the unlikely event they become one might as well not leave a glaring issue open.
/datum/species/jelly/create_pref_blood_perks()
	var/list/to_add = list()
	var/datum/blood_type/blood_type = get_blood_type(exotic_bloodtype)

	to_add += list(list(
		SPECIES_PERK_TYPE = SPECIES_NEUTRAL_PERK,
		SPECIES_PERK_ICON = "tint",
		SPECIES_PERK_NAME = "Jelly Blood",
		SPECIES_PERK_DESC = "[plural_form] don't have blood, but instead have toxic [initial(blood_type.reagent_type.name)]! \
			Jelly is extremely important, as losing it will cause you to lose limbs. Having low jelly will make medical treatment very difficult.",
	))

	return to_add

/datum/action/innate/regenerate_limbs
	name = "Regenerate Limbs"
	check_flags = AB_CHECK_CONSCIOUS
	button_icon_state = "slimeheal"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"

	var/blood_per_limb = 40

/datum/action/innate/regenerate_limbs/IsAvailable(feedback = FALSE)
	. = ..()
	if(!.)
		return
	var/mob/living/carbon/human/H = owner
	var/list/limbs_to_heal = H.get_missing_limbs()
	if(!length(limbs_to_heal))
		return FALSE
	if(H.get_blood_volume() >= BLOOD_VOLUME_OKAY + blood_per_limb)
		return TRUE

/datum/action/innate/regenerate_limbs/Activate()
	var/mob/living/carbon/human/H = owner
	var/list/limbs_to_heal = H.get_missing_limbs()
	if(!length(limbs_to_heal))
		to_chat(H, span_notice("You feel intact enough as it is."))
		return
	to_chat(H, span_notice("You focus intently on your missing [length(limbs_to_heal) >= 2 ? "limbs" : "limb"]..."))
	if(H.get_blood_volume() >= blood_per_limb * length(limbs_to_heal) + BLOOD_VOLUME_OKAY)
		H.regenerate_limbs()
		H.adjust_blood_volume(-blood_per_limb * length(limbs_to_heal))
		to_chat(H, span_notice("...and after a moment you finish reforming!"))
		return
	else if(H.get_blood_volume() >= blood_per_limb)//We can partially heal some limbs
		while(H.get_blood_volume() >= BLOOD_VOLUME_OKAY + blood_per_limb)
			var/healed_limb = pick(limbs_to_heal)
			H.regenerate_limb(healed_limb)
			limbs_to_heal -= healed_limb
			H.adjust_blood_volume(-blood_per_limb)
		to_chat(H, span_warning("...but there is not enough of you to fix everything! You must attain more mass to heal completely!"))
		return
	to_chat(H, span_warning("...but there is not enough of you to go around! You must attain more mass to heal!"))

////////////////////////////////////////////////////////SLIMEPEOPLE///////////////////////////////////////////////////////////////////

//Slime people are able to split like slimes, retaining a single mind that can swap between bodies at will, even after death.

/datum/species/jelly/slime
	cyberpunk_species_trait = "Зрение, слух и сознание зависят от одного ядра. Поглощает мёртвые тела, выплёвывая органы. Может отращивать конечности, менять форму рук и облик. Удары живыми руками наносят кислотный урон."
	name = "\improper Slimeperson"
	plural_form = "Slimepeople"
	id = SPECIES_SLIMEPERSON
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_PRIDE | RACE_SWAP | ERT_SPAWN | SLIME_EXTRACT
	mutanteyes = /obj/item/organ/eyes
	var/datum/action/innate/split_body/slime_split
	var/list/mob/living/carbon/bodies
	var/datum/action/innate/swap_body/swap_body

	bodypart_overrides = list(
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/jelly/slime,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/jelly/slime,
		BODY_ZONE_HEAD = /obj/item/bodypart/head/jelly/slime,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/jelly/slime,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/jelly/slime,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/jelly/slime,
	)

/datum/species/jelly/slime/get_physical_attributes()
	return "Slimepeople have jelly for blood and their vacuoles can extremely quickly convert plasma to it if they're breathing it in.\
		They can then use the excess blood to split off an excess body, which their consciousness can transfer to at will or on death.\
		Most things that are toxic heal them, but most things that prevent toxicity damage them!"

/datum/species/jelly/slime/on_species_loss(mob/living/carbon/C)
	if(cp13_layout())
		return ..()
	if(slime_split)
		slime_split.Remove(C)
	if(swap_body)
		swap_body.Remove(C)
	bodies -= C // This means that the other bodies maintain a link
	// so if someone mindswapped into them, they'd still be shared.
	bodies = null
	C.set_blood_volume(C.get_blood_volume(), maximum = BLOOD_VOLUME_NORMAL)
	UnregisterSignal(C, list(
		COMSIG_LIVING_DEATH,
		COMSIG_LIVING_LIFE,
	))
	..()

/datum/species/jelly/slime/on_species_gain(mob/living/carbon/C, datum/species/old_species, pref_load, regenerate_icons)
	..()
	if(cp13_layout())
		return
	if(ishuman(C))
		slime_split = new
		slime_split.Grant(C)
		swap_body = new
		swap_body.Grant(C)

		if(!bodies || !length(bodies))
			bodies = list(C)
		else
			bodies |= C

	RegisterSignal(C, COMSIG_LIVING_DEATH, PROC_REF(on_death_move_body))
	RegisterSignal(C, COMSIG_LIVING_LIFE, PROC_REF(on_life))

/datum/species/jelly/slime/proc/on_death_move_body(mob/living/carbon/human/source, gibbed)
	SIGNAL_HANDLER

	if(!slime_split)
		return
	if(!source.mind?.active)
		return

	var/list/available_bodies = bodies - source
	for(var/mob/living/other_body as anything in available_bodies)
		if(!swap_body.can_swap(other_body))
			available_bodies -= other_body

	if(!length(available_bodies))
		return

	swap_body.swap_to_dupe(source.mind, pick(available_bodies))

//If you're cloned you get your body pool back
/datum/species/jelly/slime/copy_properties_from(datum/species/jelly/slime/old_species)
	bodies = old_species.bodies

/datum/species/jelly/slime/proc/on_life(mob/living/carbon/human/source, seconds_per_tick)
	SIGNAL_HANDLER
	if(source.get_blood_volume() >= BLOOD_VOLUME_SLIME_SPLIT)
		if(SPT_PROB(2.5, seconds_per_tick))
			to_chat(source, span_notice("You feel very bloated!"))

	else if(source.nutrition >= NUTRITION_LEVEL_WELL_FED)
		source.adjust_blood_volume(1.5 * seconds_per_tick)
		if(source.get_blood_volume() <= BLOOD_VOLUME_LOSE_NUTRITION)
			source.adjust_nutrition(-1.25 * seconds_per_tick)

/datum/action/innate/split_body
	name = "Split Body"
	check_flags = AB_CHECK_CONSCIOUS
	button_icon_state = "slimesplit"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"

/datum/action/innate/split_body/IsAvailable(feedback = FALSE)
	. = ..()
	if(!.)
		return
	var/mob/living/carbon/human/H = owner
	if(H.get_blood_volume() >= BLOOD_VOLUME_SLIME_SPLIT)
		return TRUE
	return FALSE

/datum/action/innate/split_body/Activate()
	var/mob/living/carbon/human/H = owner
	if(!isslimeperson(H))
		return
	CHECK_DNA_AND_SPECIES(H)
	H.visible_message(
		span_notice("[owner] gains a look of concentration while standing perfectly still."),
		span_notice("You focus intently on moving your body while standing perfectly still..."),
	)

	ADD_TRAIT(src, TRAIT_NO_TRANSFORM, REF(src))

	if(do_after(owner, delay = 6 SECONDS, target = owner, timed_action_flags = IGNORE_HELD_ITEM))
		if(H.get_blood_volume() >= BLOOD_VOLUME_SLIME_SPLIT)
			make_dupe()
		else
			to_chat(H, span_warning("...but there is not enough of you to go around! You must attain more mass to split!"))
	else
		to_chat(H, span_warning("...but fail to stand perfectly still!"))

	REMOVE_TRAIT(src, TRAIT_NO_TRANSFORM, REF(src))

/datum/action/innate/split_body/proc/make_dupe()
	var/mob/living/carbon/human/H = owner
	CHECK_DNA_AND_SPECIES(H)

	var/mob/living/carbon/human/spare = new /mob/living/carbon/human(H.loc)

	spare.underwear = "Nude"
	H.dna.copy_dna(spare.dna, COPY_DNA_SE|COPY_DNA_SPECIES|COPY_DNA_MUTATIONS)
	spare.dna.features[FEATURE_MUTANT_COLOR] = "#[pick("7F", "FF")][pick("7F", "FF")][pick("7F", "FF")]"
	spare.dna.update_uf_block(/datum/dna_block/feature/mutant_color)
	spare.real_name = spare.dna.real_name
	spare.name = spare.dna.real_name
	spare.updateappearance(mutcolor_update=1)
	spare.Move(get_step(H.loc, pick(NORTH,SOUTH,EAST,WEST)))

	H.set_blood_volume(H.get_blood_volume() * 0.45)
	REMOVE_TRAIT(H, TRAIT_NO_TRANSFORM, REF(src))

	var/datum/species/jelly/slime/origin_datum = H.dna.species
	origin_datum.bodies |= spare

	var/datum/species/jelly/slime/spare_datum = spare.dna.species
	spare_datum.bodies = origin_datum.bodies

	H.transfer_quirk_datums(spare)
	H.mind.transfer_to(spare)
	// BANDASTATION ADD START - SSD INDICATOR
	SEND_SIGNAL(owner, COMSIG_SLIMEMAN_SWAPPED_BODY)
	// BANDASTATION ADD END - SSD INDICATOR
	spare.visible_message(
		span_warning("[H] distorts as a new body \"steps out\" of [H.p_them()]."),
		span_notice("...and after a moment of disorentation, you're besides yourself!"),
	)


/datum/action/innate/swap_body
	name = "Swap Body"
	check_flags = NONE
	button_icon_state = "slimeswap"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"

/datum/action/innate/swap_body/Activate()
	if(!isslimeperson(owner))
		to_chat(owner, span_warning("You are not a slimeperson."))
		Remove(owner)
	else
		ui_interact(owner)

/datum/action/innate/swap_body/ui_host(mob/user)
	return owner

/datum/action/innate/swap_body/ui_state(mob/user)
	return GLOB.always_state

/datum/action/innate/swap_body/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SlimeBodySwapper", name)
		ui.open()

/datum/action/innate/swap_body/ui_data(mob/user)
	var/mob/living/carbon/human/H = owner
	if(!isslimeperson(H))
		return

	var/datum/species/jelly/slime/SS = H.dna.species

	var/list/data = list()
	data["bodies"] = list()
	for(var/b in SS.bodies)
		var/mob/living/carbon/human/body = b
		if(!body || QDELETED(body) || !isslimeperson(body))
			SS.bodies -= b
			continue

		var/list/L = list()
		L["htmlcolor"] = body.dna.features[FEATURE_MUTANT_COLOR]
		L["area"] = get_area_name(body, TRUE)
		var/stat = "error"
		switch(body.stat)
			if(CONSCIOUS)
				stat = "Conscious"
			if(SOFT_CRIT to HARD_CRIT) // Also includes UNCONSCIOUS
				stat = "Unconscious"
			if(DEAD)
				stat = "Dead"
		var/occupied
		if(body == H)
			occupied = "owner"
		else if(body.mind && body.mind.active)
			occupied = "stranger"
		else
			occupied = "available"

		L["status"] = stat
		L["exoticblood"] = body.get_blood_volume()
		L["name"] = body.name
		L["ref"] = "[REF(body)]"
		L["occupied"] = occupied
		var/button
		if(occupied == "owner")
			button = "selected"
		else if(occupied == "stranger")
			button = "danger"
		else if(can_swap(body))
			button = null
		else
			button = "disabled"

		L["swap_button_state"] = button
		L["swappable"] = (occupied == "available") && can_swap(body)

		data["bodies"] += list(L)

	return data

/datum/action/innate/swap_body/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/H = owner
	if(!isslimeperson(owner))
		return
	if(!H.mind || !H.mind.active)
		return
	switch(action)
		if("swap")
			var/datum/species/jelly/slime/SS = H.dna.species
			var/mob/living/carbon/human/selected = locate(params["ref"]) in SS.bodies
			if(!can_swap(selected))
				return
			SStgui.close_uis(src)
			swap_to_dupe(H.mind, selected)

/datum/action/innate/swap_body/proc/can_swap(mob/living/carbon/human/dupe)
	var/mob/living/carbon/human/H = owner
	if(!isslimeperson(H))
		return FALSE
	var/datum/species/jelly/slime/SS = H.dna.species

	if(QDELETED(dupe)) //Is there a body?
		SS.bodies -= dupe
		return FALSE

	if(!isslimeperson(dupe)) //Is it a slimeperson?
		SS.bodies -= dupe
		return FALSE

	if(dupe.stat == DEAD) //Is it alive?
		return FALSE

	if(dupe.stat != CONSCIOUS) //Is it awake?
		return FALSE

	if(dupe.mind && dupe.mind.active) //Is it unoccupied?
		return FALSE

	if(!(dupe in SS.bodies)) //Do we actually own it?
		return FALSE

	return TRUE

/datum/action/innate/swap_body/proc/swap_to_dupe(datum/mind/M, mob/living/carbon/human/dupe)
	if(!can_swap(dupe)) //sanity check
		return
	if(M.current.stat == CONSCIOUS)
		M.current.visible_message(span_notice("[M.current] stops moving and starts staring vacantly into space."),
			span_notice("You stop moving this body..."))
	else
		to_chat(M.current, span_notice("You abandon this body..."))
	M.current.transfer_quirk_datums(dupe)
	M.transfer_to(dupe)
	// BANDASTATION ADD START - SSD INDICATOR
	SEND_SIGNAL(owner, COMSIG_SLIMEMAN_SWAPPED_BODY)
	// BANDASTATION ADD END - SSD INDICATOR
	dupe.visible_message(span_notice("[dupe] blinks and looks around."), span_notice("...and move this one instead."))


///////////////////////////////////LUMINESCENTS//////////////////////////////////////////

//Luminescents are able to consume and use slime extracts, without them decaying.

/datum/species/jelly/luminescent
	name = "Luminescent"
	plural_form = null
	id = SPECIES_LUMINESCENT
	examine_limb_id = SPECIES_LUMINESCENT
	bodypart_overrides = list(
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/jelly/luminescent,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/jelly/luminescent,
		BODY_ZONE_HEAD = /obj/item/bodypart/head/jelly/luminescent,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/jelly/luminescent,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/jelly/luminescent,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/jelly/luminescent,
	)
	mutanteyes = /obj/item/organ/eyes
	/// How strong is our glow
	var/glow_intensity = LUMINESCENT_DEFAULT_GLOW
	/// Internal dummy used to glow (very cool)
	var/obj/effect/dummy/lighting_obj/moblight/glow
	/// The slime extract we currently have integrated
	var/obj/item/slime_extract/current_extract
	/// A list of all luminescent related actions we have
	var/list/luminescent_actions
	/// The cooldown of us using exteracts
	COOLDOWN_DECLARE(extract_cooldown)

/datum/species/jelly/luminescent/get_physical_attributes()
	return "Luminescent are able to integrate slime extracts into themselves for wondrous effects. \
		Most things that are toxic heal them, but most things that prevent toxicity damage them!"

//Species datums don't normally implement destroy, but JELLIES SUCK ASS OUT OF A STEEL STRAW and have to i guess
/datum/species/jelly/luminescent/Destroy(force)
	current_extract = null
	QDEL_NULL(glow)
	QDEL_LIST(luminescent_actions)
	return ..()

/datum/species/jelly/luminescent/on_species_gain(mob/living/carbon/new_jellyperson, datum/species/old_species, pref_load, regenerate_icons)
	. = ..()
	glow = new_jellyperson.mob_light(light_type = /obj/effect/dummy/lighting_obj/moblight/species)
	update_glow(new_jellyperson)

	luminescent_actions = list()

	var/datum/action/innate/integrate_extract/integrate_extract = new(src)
	integrate_extract.Grant(new_jellyperson)
	luminescent_actions += integrate_extract

	var/datum/action/innate/use_extract/extract_minor = new(src)
	extract_minor.Grant(new_jellyperson)
	luminescent_actions += extract_minor

	var/datum/action/innate/use_extract/major/extract_major = new(src)
	extract_major.Grant(new_jellyperson)
	luminescent_actions += extract_major

/datum/species/jelly/luminescent/on_species_loss(mob/living/carbon/C)
	. = ..()
	if(current_extract)
		current_extract.forceMove(C.drop_location())
		current_extract = null
	QDEL_NULL(glow)
	QDEL_LIST(luminescent_actions)

/// Updates the glow of our internal glow object
/datum/species/jelly/luminescent/proc/update_glow(mob/living/carbon/human/glowie, intensity)
	if(intensity)
		glow_intensity = intensity
	glow.set_light_range_power_color(glow_intensity, glow_intensity, glowie.dna.features[FEATURE_MUTANT_COLOR])

/datum/action/innate/integrate_extract
	name = "Integrate Extract"
	desc = "Eat a slime extract to use its properties."
	check_flags = AB_CHECK_CONSCIOUS
	button_icon_state = "slimeconsume"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"

/datum/action/innate/integrate_extract/New(Target)
	. = ..()
	AddComponent(/datum/component/action_item_overlay, item_callback = CALLBACK(src, PROC_REF(locate_extract)))

/// Callback for /datum/component/action_item_overlay to find the slime extract from within the species
/datum/action/innate/integrate_extract/proc/locate_extract()
	var/datum/species/jelly/luminescent/species = target
	if(!istype(species))
		return null

	return species.current_extract

/datum/action/innate/integrate_extract/update_button_name(atom/movable/screen/movable/action_button/button, force = FALSE)
	var/datum/species/jelly/luminescent/species = target
	if(!istype(species) || !species.current_extract)
		name = "Integrate Extract"
		desc = "Eat a slime extract to use its properties."
	else
		name = "Eject Extract"
		desc = "Eject your current slime extract."

	return ..()

/datum/action/innate/integrate_extract/apply_button_icon(atom/movable/screen/movable/action_button/current_button, force)
	var/datum/species/jelly/luminescent/species = target
	if(!istype(species) || !species.current_extract)
		button_icon_state = "slimeconsume"
	else
		button_icon_state = "slimeeject"

	return ..()

/datum/action/innate/integrate_extract/Activate()
	var/mob/living/carbon/human/human_owner = owner
	var/datum/species/jelly/luminescent/species = target
	if(!istype(species))
		return

	if(species.current_extract)
		var/obj/item/slime_extract/to_remove = species.current_extract
		if(!human_owner.put_in_active_hand(to_remove))
			to_remove.forceMove(human_owner.drop_location())

		species.current_extract = null
		human_owner.balloon_alert(human_owner, "[to_remove.name] ejected")

	else
		var/obj/item/slime_extract/to_integrate = human_owner.get_active_held_item()
		if(!istype(to_integrate) || to_integrate.extract_uses <= 0)
			human_owner.balloon_alert(human_owner, "need an unused slime extract!")
			return
		if(!human_owner.temporarilyRemoveItemFromInventory(to_integrate))
			return
		to_integrate.forceMove(human_owner)
		species.current_extract = to_integrate
		human_owner.balloon_alert(human_owner, "[to_integrate.name] consumed")

	for(var/datum/action/to_update as anything in species.luminescent_actions)
		to_update.build_all_button_icons()

/datum/action/innate/use_extract
	name = "Extract Minor Activation"
	desc = "Pulse the slime extract with energized jelly to activate it."
	check_flags = AB_CHECK_CONSCIOUS
	button_icon_state = "slimeuse1"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"
	var/activation_type = SLIME_ACTIVATE_MINOR

/datum/action/innate/use_extract/New(Target)
	. = ..()
	AddComponent(/datum/component/action_item_overlay, item_callback = CALLBACK(src, PROC_REF(locate_extract)))

/// Callback for /datum/component/action_item_overlay to find the slime extract from within the species
/datum/action/innate/use_extract/proc/locate_extract()
	var/datum/species/jelly/luminescent/species = target
	if(!istype(species))
		return null

	return species.current_extract

/datum/action/innate/use_extract/IsAvailable(feedback = FALSE)
	. = ..()
	if(!.)
		return

	var/datum/species/jelly/luminescent/species = target
	if(istype(species) && species.current_extract && (COOLDOWN_FINISHED(species, extract_cooldown)))
		return TRUE
	return FALSE

/datum/action/innate/use_extract/Activate()
	var/mob/living/carbon/human/human_owner = owner
	var/datum/species/jelly/luminescent/species = human_owner.dna?.species
	if(!istype(species) || !species.current_extract)
		return

	COOLDOWN_START(species, extract_cooldown, 10 SECONDS)
	var/after_use_cooldown = species.current_extract.activate(human_owner, species, activation_type)
	COOLDOWN_START(species, extract_cooldown, after_use_cooldown)

/datum/action/innate/use_extract/major
	name = "Extract Major Activation"
	desc = "Pulse the slime extract with plasma jelly to activate it."
	button_icon_state = "slimeuse2"
	activation_type = SLIME_ACTIVATE_MAJOR

///////////////////////////////////STARGAZERS//////////////////////////////////////////

//Stargazers are the telepathic branch of jellypeople, able to project psychic messages and to link minds with willing participants.

/datum/species/jelly/stargazer
	name = "\improper Stargazer"
	plural_form = null
	id = SPECIES_STARGAZER
	examine_limb_id = SPECIES_JELLYPERSON
	/// Special "project thought" telepathy action for stargazers.
	var/datum/action/innate/project_thought/project_action

/datum/species/jelly/stargazer/get_physical_attributes()
	return "Stargazers can link others' minds with their own, creating a private communication channel. \
		Most things that are toxic heal them, but most things that prevent toxicity damage them!"

/datum/species/jelly/stargazer/on_species_gain(mob/living/carbon/grant_to, datum/species/old_species, pref_load, regenerate_icons)
	. = ..()
	project_action = new(src)
	project_action.Grant(grant_to)

	grant_to.AddComponent( \
		/datum/component/mind_linker/active_linking, \
		network_name = "Slime Link", \
		signals_which_destroy_us = list(COMSIG_SPECIES_LOSS), \
		show_balloon_alert = TRUE, \
		linker_action_path = /datum/action/innate/link_minds, \
	)

//Species datums don't normally implement destroy, but JELLIES SUCK ASS OUT OF A STEEL STRAW
/datum/species/jelly/stargazer/Destroy()
	QDEL_NULL(project_action)
	return ..()

/datum/species/jelly/stargazer/on_species_loss(mob/living/carbon/remove_from)
	QDEL_NULL(project_action)
	return ..()

/datum/action/innate/project_thought
	name = "Send Thought"
	desc = "Send a private psychic message to someone you can see."
	button_icon_state = "send_mind"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"

/datum/action/innate/project_thought/Activate()
	var/mob/living/carbon/human/telepath = owner
	if(telepath.stat == DEAD)
		return
	if(!is_species(telepath, /datum/species/jelly/stargazer))
		return
	var/list/recipient_options = list()
	for(var/mob/living/recipient in oview(telepath))
		recipient_options.Add(recipient)
	if(!length(recipient_options))
		to_chat(telepath, span_warning("You don't see anyone to send your thought to."))
		return
	var/mob/living/recipient = tgui_input_list(telepath, "Choose a telepathic message recipient", "Telepathy", sort_names(recipient_options))
	if(isnull(recipient) || telepath.stat == DEAD || !is_species(telepath, /datum/species/jelly/stargazer))
		return
	var/msg = tgui_input_text(telepath, title = "Telepathy", max_length = MAX_MESSAGE_LEN)
	if(isnull(msg) || telepath.stat == DEAD || !is_species(telepath, /datum/species/jelly/stargazer))
		return
	if(!(recipient in oview(telepath)))
		to_chat(telepath, span_warning("You can't see [recipient] anymore!"))
		return
	if(recipient.can_block_magic(MAGIC_RESISTANCE_MIND, charge_cost = 0))
		to_chat(telepath, span_warning("As you reach into [recipient]'s mind, you are stopped by a mental blockage. It seems you've been foiled."))
		return
	log_directed_talk(telepath, recipient, msg, LOG_SAY, "slime telepathy")
	to_chat(recipient, "[span_notice("You hear an alien voice in your head... ")]<font color=#008CA2>[msg]</font>")
	to_chat(telepath, span_notice("You telepathically said: \"[msg]\" to [recipient]"))
	for(var/dead in GLOB.dead_mob_list)
		if(!isobserver(dead))
			continue
		var/follow_link_user = FOLLOW_LINK(dead, telepath)
		var/follow_link_target = FOLLOW_LINK(dead, recipient)
		to_chat(dead, "[follow_link_user] [span_name("[telepath]")] [span_alertalien("Slime Telepathy --> ")] [follow_link_target] [span_name("[recipient]")] [span_noticealien("[msg]")]")

/datum/action/innate/link_minds
	name = "Link Minds"
	desc = "Link someone's mind to your Slime Link, allowing them to communicate telepathically with other linked minds."
	button_icon_state = "mindlink"
	button_icon = 'icons/mob/actions/actions_slime.dmi'
	background_icon_state = "bg_alien"
	overlay_icon_state = "bg_alien_border"
	/// The species required to use this ability. Typepath.
	var/req_species = /datum/species/jelly/stargazer
	/// Whether we're currently linking to someone.
	var/currently_linking = FALSE

/datum/action/innate/link_minds/New(Target)
	. = ..()
	if(!istype(Target, /datum/component/mind_linker))
		stack_trace("[name] ([type]) was instantiated on a non-mind_linker target, this doesn't work.")
		qdel(src)

/datum/action/innate/link_minds/IsAvailable(feedback = FALSE)
	. = ..()
	if(!.)
		return
	if(!ishuman(owner) || !is_species(owner, req_species))
		return FALSE
	if(currently_linking)
		return FALSE

	return TRUE

/datum/action/innate/link_minds/Activate()
	if(!isliving(owner.pulling) || owner.grab_state < GRAB_AGGRESSIVE)
		to_chat(owner, span_warning("You need to aggressively grab someone to link minds!"))
		return

	var/mob/living/living_target = owner.pulling
	if(living_target.stat == DEAD)
		to_chat(owner, span_warning("They're dead!"))
		return

	to_chat(owner, span_notice("You begin linking [living_target]'s mind to yours..."))
	to_chat(living_target, span_warning("You feel a foreign presence within your mind..."))
	currently_linking = TRUE

	if(!do_after(owner, 6 SECONDS, target = living_target, extra_checks = CALLBACK(src, PROC_REF(while_link_callback), living_target)))
		to_chat(owner, span_warning("You can't seem to link [living_target]'s mind."))
		to_chat(living_target, span_warning("The foreign presence leaves your mind."))
		currently_linking = FALSE
		return

	currently_linking = FALSE
	if(QDELETED(src) || QDELETED(owner) || QDELETED(living_target))
		return

	var/datum/component/mind_linker/linker = target
	if(!linker.link_mob(living_target))
		to_chat(owner, span_warning("You can't seem to link [living_target]'s mind."))
		to_chat(living_target, span_warning("The foreign presence leaves your mind."))


/// Callback ran during the do_after of Activate() to see if we can keep linking with someone.
/datum/action/innate/link_minds/proc/while_link_callback(mob/living/linkee)
	if(!is_species(owner, req_species))
		return FALSE
	if(!owner.pulling)
		return FALSE
	if(owner.pulling != linkee)
		return FALSE
	if(owner.grab_state < GRAB_AGGRESSIVE)
		return FALSE
	if(linkee.stat == DEAD)
		return FALSE

	return TRUE

#undef JELLY_REGEN_RATE
#undef JELLY_REGEN_RATE_EMPTY
#undef BLOOD_VOLUME_LOSE_NUTRITION

/// One physical organ per system. A transplant moves every function with it.
/datum/species/jelly/slime/cp13_anatomy()
	return list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain/cp13_sensorium,
		ORGAN_SLOT_EYES = null, ORGAN_SLOT_EARS = null,
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cp13_slime,
		ORGAN_SLOT_LIVER = null, ORGAN_SLOT_STOMACH = null,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_membrane,
		ORGAN_SLOT_TONGUE = null, "cp13_nose" = null,
		ORGAN_SLOT_APPENDIX = null, ORGAN_SLOT_LUNGS = null,
	)

/obj/item/organ/brain/cp13_sensorium
	name = "сенсорное ядро слизнера"
	desc = "Объединяет мозг, глаза и уши. Для лечения подойдёт любой из трёх способов."
	cp13_functions = list(ORGAN_SLOT_EYES = /obj/item/organ/eyes/jelly, ORGAN_SLOT_EARS = /obj/item/organ/ears)

/obj/item/organ/brain/cp13_sensorium/on_life(seconds_per_tick)
	. = ..()
	if(!owner || owner.stat == DEAD)
		return
	if(damage >= 0.25 * maxHealth)
		owner.adjust_eye_blur_up_to(3 SECONDS, 4 SECONDS)
	if(damage >= 0.5 * maxHealth)
		var/obj/item/organ/ears/hearing = owner.get_organ_slot(ORGAN_SLOT_EARS)
		if(hearing && hearing.temporary_deafness < 3 SECONDS)
			hearing.adjust_temporary_deafness(3 SECONDS - hearing.temporary_deafness)
	if(damage >= 0.75 * maxHealth && prob(15 * seconds_per_tick))
		owner.Unconscious(2 SECONDS)
	if(damage >= maxHealth && !HAS_TRAIT(owner, TRAIT_GODMODE))
		owner.death()

/obj/item/organ/heart/cp13_slime
	name = "пищеварительное ядро слизнера"
	desc = "Переваривает мёртвые тела, восстанавливает конечности и позволяет менять форму рук."
	cp13_functions = list(ORGAN_SLOT_LIVER = /obj/item/organ/liver, ORGAN_SLOT_STOMACH = /obj/item/organ/stomach)
	organ_traits = list(TRAIT_NOBLOOD)
	actions_types = list(
		/datum/action/item_action/organ_action/cp13_regrow,
		/datum/action/item_action/organ_action/cp13_consume_body,
		/datum/action/item_action/organ_action/cp13_reshape,
	)
	/// Original attack of each reshaped arm, restored before a transplant.
	var/list/reshaped_arms = list()

/obj/item/organ/heart/cp13_slime/get_availability(datum/species/owner_species, mob/living/owner_mob)
	return TRUE

/datum/action/item_action/organ_action/cp13_regrow
	name = "Отрастить конечность"
	desc = "Цена — 100 сытости за одну утраченную руку или ногу."

/obj/item/organ/heart/cp13_slime/ui_action_click(mob/user, datum/action/source)
	if(!cp13_working() || owner.stat != CONSCIOUS)
		return FALSE
	if(istype(source, /datum/action/item_action/organ_action/cp13_consume_body))
		return consume_body()
	if(istype(source, /datum/action/item_action/organ_action/cp13_reshape))
		return choose_shape()
	var/list/missing = owner.get_missing_limbs() & list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	if(!length(missing) || owner.satiety < 100)
		to_chat(owner, span_warning("Для регенерации нужна утраченная конечность и 100 сытости."))
		return FALSE
	if(owner.regenerate_limb(missing[1]))
		owner.adjust_satiation(-100)
		return TRUE
	return FALSE

/datum/action/item_action/organ_action/cp13_consume_body
	name = "Поглотить тело"
	desc = "За 12 секунд переварить мёртвое органическое тело рядом. Предметы, мозг и прочие органы останутся на полу. Восстанавливает 150 сытости."

/obj/item/organ/heart/cp13_slime/proc/can_consume_body(mob/living/carbon/human/body)
	return cp13_working() && owner.stat == CONSCIOUS && !owner.incapacitated && !owner.is_mouth_covered() && !QDELETED(body) && body != owner && body.stat == DEAD && (body.mob_biotypes & MOB_ORGANIC) && !cp13_synthetic_species(body.dna?.species) && !HAS_TRAIT(body, TRAIT_GODMODE) && isturf(body.loc) && !body.buckled && owner.Adjacent(body)

/obj/item/organ/heart/cp13_slime/proc/consume_body()
	var/mob/living/carbon/eater = owner
	var/list/candidates = list()
	for(var/mob/living/carbon/human/body in view(1, eater))
		if(can_consume_body(body))
			candidates += body
	if(!length(candidates))
		eater.balloon_alert(eater, "нет подходящего тела")
		return FALSE
	var/mob/living/carbon/human/victim = tgui_input_list(eater, "Выберите тело. Оно будет уничтожено, органы и вещи останутся.", "Поглощение", candidates)
	if(owner != eater || !can_consume_body(victim))
		return FALSE
	eater.visible_message(span_warning("[eater] обволакивает [victim] и начинает поглощение."))
	if(!do_after(eater, 12 SECONDS, target = victim) || owner != eater)
		return FALSE
	return digest_body(victim)

/obj/item/organ/heart/cp13_slime/proc/digest_body(mob/living/carbon/human/victim)
	if(!can_consume_body(victim))
		return FALSE
	var/mob/living/carbon/eater = owner
	log_combat(eater, victim, "consumed the body with a slime core")
	eater.visible_message(span_warning("[eater] поглощает [victim] и выплёвывает органы."))
	victim.gib(DROP_ITEMS | DROP_BRAIN | DROP_ORGANS)
	eater.adjust_satiation(150)
	return TRUE

/datum/action/item_action/organ_action/cp13_reshape
	name = "Изменить форму руки"
	desc = "Преобразовать активную органическую руку в лезвие или шип за 25 сытости. Вернуть обычную форму можно бесплатно."

/obj/item/organ/heart/cp13_slime/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	RegisterSignal(recipient, COMSIG_CARBON_REMOVE_LIMB, PROC_REF(restore_arm))

/obj/item/organ/heart/cp13_slime/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	UnregisterSignal(recipient, COMSIG_CARBON_REMOVE_LIMB)
	restore_arms()
	return ..()

/obj/item/organ/heart/cp13_slime/on_begin_failure()
	. = ..()
	restore_arms()

/obj/item/organ/heart/cp13_slime/proc/restore_arms()
	for(var/obj/item/bodypart/arm/limb as anything in reshaped_arms.Copy())
		restore_arm(owner, limb)

/obj/item/organ/heart/cp13_slime/proc/restore_arm(mob/living/carbon/recipient, obj/item/bodypart/limb)
	SIGNAL_HANDLER
	var/list/previous = reshaped_arms[limb]
	if(!previous)
		return
	reshaped_arms -= limb
	if(!QDELETED(limb))
		limb.unarmed_sharpness = previous[1]
		limb.unarmed_attack_effect = previous[2]

/obj/item/organ/heart/cp13_slime/proc/choose_shape()
	var/mob/living/carbon/wearer = owner
	var/obj/item/bodypart/arm/limb = wearer.get_active_hand()
	if(!istype(limb) || !IS_ORGANIC_LIMB(limb))
		wearer.balloon_alert(wearer, "нужна живая рука")
		return FALSE
	var/shape = tgui_input_list(wearer, "Форма активной руки", name, list("Лезвие", "Шип", "Обычная рука"))
	if(!shape || wearer != owner || limb != wearer.get_active_hand())
		return FALSE
	return reshape_arm(limb, shape)

/obj/item/organ/heart/cp13_slime/proc/reshape_arm(obj/item/bodypart/arm/limb, shape)
	if(!cp13_working() || owner.stat != CONSCIOUS || !istype(limb) || limb.owner != owner || !IS_ORGANIC_LIMB(limb))
		return FALSE
	if(shape == "Обычная рука")
		restore_arm(owner, limb)
		return TRUE
	if(!(shape in list("Лезвие", "Шип")) || owner.satiety < 25)
		return FALSE
	var/sharpness = shape == "Лезвие" ? SHARP_EDGED : SHARP_POINTY
	if(limb.unarmed_sharpness == sharpness)
		return FALSE
	if(!reshaped_arms[limb])
		reshaped_arms[limb] = list(limb.unarmed_sharpness, limb.unarmed_attack_effect)
	limb.unarmed_sharpness = sharpness
	limb.unarmed_attack_effect = shape == "Лезвие" ? ATTACK_EFFECT_SLASH : ATTACK_EFFECT_CLAW
	owner.adjust_satiation(-25)
	owner.visible_message(span_notice("[owner] меняет форму руки. Теперь это [lowertext(shape)]."))
	return TRUE

/// Acid is delivered by the membrane on a landed organic punch, never by weapons or kicks.
/mob/living/carbon/proc/cp13_slime_strike(mob/living/target, obj/item/bodypart/striker, obj/item/bodypart/hit)
	if(QDELETED(target) || !istype(striker, /obj/item/bodypart/arm) || !IS_ORGANIC_LIMB(striker) || !cp13_has(ORGAN_SLOT_SKIN, /obj/item/organ/biogenic_skin/cp13_membrane))
		return 0
	var/zone = hit || BODY_ZONE_CHEST
	return target.apply_damage(2, BURN, zone, target.run_armor_check(zone, ACID, silent = TRUE), burn_type = BODYPART_DAMAGE_ACID)

/obj/item/organ/biogenic_skin/cp13_membrane
	name = "мимикрирующая мембрана слизнера"
	desc = "Хранит один облик даже после пересадки и наносит 2 единицы кислотного урона при ударе живой рукой. Для маскировки нужна пища."
	organ_traits = list(TRAIT_NOBREATH)
	cp13_functions = list(ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/jelly, "cp13_nose" = /obj/item/organ/cp13_nose)
	actions_types = list(/datum/action/item_action/organ_action/cp13_mimic)
	var/mutable_appearance/pattern
	var/mimicking = FALSE

/datum/action/item_action/organ_action/cp13_mimic
	name = "Сменить облик"
	desc = "Встаньте рядом с образцом. Повторное нажатие снимает маскировку. Каждую секунду расходуется единица сытости."

/obj/item/organ/biogenic_skin/cp13_membrane/ui_action_click()
	if(mimicking)
		stop_mimic(owner)
		return TRUE
	if(!cp13_working() || owner.stat != CONSCIOUS || owner.satiety <= 0)
		return FALSE
	var/mob/living/carbon/wearer = owner
	var/list/forms = list()
	if(pattern)
		forms += "Сохранённый облик"
	for(var/mob/living/carbon/human/model in view(1, wearer))
		if(model != wearer && model.alpha >= 200 && !wearer.is_blind())
			forms += model
	if(!length(forms))
		to_chat(wearer, span_notice("Для запоминания облика подойдите ближе."))
		return FALSE
	var/chosen = tgui_input_list(wearer, "Выберите облик", name, forms)
	if(!chosen || wearer != owner || !cp13_working() || wearer.stat != CONSCIOUS || mimicking)
		return FALSE
	if(ishuman(chosen))
		var/mob/living/carbon/human/model = chosen
		if(QDELETED(model) || !wearer.Adjacent(model) || wearer.is_blind() || !(model in view(1, wearer)))
			return FALSE
		pattern = new(model.appearance)
	if(!pattern)
		return FALSE
	var/image/mask = image(pattern, wearer)
	mask.override = TRUE
	wearer.add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/everyone, "cp13_mimic", mask)
	mimicking = TRUE
	return TRUE

/obj/item/organ/biogenic_skin/cp13_membrane/proc/stop_mimic(mob/living/carbon/wearer)
	if(mimicking)
		wearer.remove_alt_appearance("cp13_mimic")
		mimicking = FALSE

/datum/movespeed_modifier/cp13_cold_slime
	multiplicative_slowdown = 0.45

/obj/item/organ/biogenic_skin/cp13_membrane/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	organ_owner.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_cold_slime)
	stop_mimic(organ_owner)
	return ..()

/obj/item/organ/biogenic_skin/cp13_membrane/on_death(seconds_per_tick)
	if(owner)
		stop_mimic(owner)
	return ..()

/obj/item/organ/biogenic_skin/cp13_membrane/on_life(seconds_per_tick)
	. = ..()
	if(!owner)
		return
	if(owner.bodytemperature < T0C + 15)
		owner.add_movespeed_modifier(/datum/movespeed_modifier/cp13_cold_slime)
	else
		owner.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_cold_slime)
	if(owner.bodytemperature < T0C)
		owner.Sleeping(3 SECONDS)
	if(!mimicking)
		return
	if(!cp13_working() || owner.satiety < seconds_per_tick)
		stop_mimic(owner)
		return
	owner.adjust_satiation(-seconds_per_tick)
