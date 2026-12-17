/mob/living/carbon/human/species/vulpkanin
	race = /datum/species/vulpkanin

/mob/living/carbon/human/species/tajaran
	race = /datum/species/tajaran

/mob/living/carbon/human/species/resomi
	race = /datum/species/resomi

/mob/living/carbon/human/species/skrell
	race = /datum/species/skrell

/mob/living
	var/turf/cyberpunk_last_noise
	var/cyberpunk_last_noise_time
	var/cyberpunk_last_swim_time

/mob/living/carbon/human
	var/cp13_charred_fur = FALSE
	var/tmp/cp13_fur_scorch_timer

/datum/species/proc/cp13_register_fur_signals(mob/living/carbon/human/bearer)
	RegisterSignal(bearer, COMSIG_LIVING_IGNITED, PROC_REF(cp13_fur_ignited))
	RegisterSignal(bearer, COMSIG_LIVING_EXTINGUISHED, PROC_REF(cp13_fur_extinguished))
	if(bearer.on_fire)
		bearer.cp13_start_fur_scorch()

/datum/species/proc/cp13_unregister_fur_signals(mob/living/carbon/human/bearer)
	UnregisterSignal(bearer, list(COMSIG_LIVING_IGNITED, COMSIG_LIVING_EXTINGUISHED))
	bearer.cp13_cancel_fur_scorch()

/datum/species/proc/cp13_fur_ignited(mob/living/carbon/human/bearer)
	SIGNAL_HANDLER
	bearer.cp13_start_fur_scorch()

/datum/species/proc/cp13_fur_extinguished(mob/living/carbon/human/bearer)
	SIGNAL_HANDLER
	bearer.cp13_cancel_fur_scorch()

/mob/living/carbon/human/proc/cp13_start_fur_scorch()
	if(cp13_fur_scorch_timer || cp13_charred_fur || HAS_TRAIT(src, "cp13_pelt_taken"))
		return
	cp13_fur_scorch_timer = addtimer(CALLBACK(src, PROC_REF(cp13_scorch_fur)), 15 SECONDS, TIMER_STOPPABLE)

/mob/living/carbon/human/proc/cp13_cancel_fur_scorch()
	if(!cp13_fur_scorch_timer)
		return
	deltimer(cp13_fur_scorch_timer)
	cp13_fur_scorch_timer = null

/mob/living/carbon/human/proc/cp13_scorch_fur()
	cp13_fur_scorch_timer = null
	if(!on_fire || HAS_TRAIT(src, "cp13_pelt_taken"))
		return
	if(!(istype(dna?.species, /datum/species/vulpkanin) || istype(dna?.species, /datum/species/tajaran)))
		return
	cp13_charred_fur = TRUE
	update_body(TRUE)

/// Native parts keep their anatomy. Only the color and body sprite change.
/obj/item/bodypart/proc/cp13_pelt_color()
	if(!ishuman(owner))
		return
	var/mob/living/carbon/human/human_owner = owner
	var/pelt_taken = HAS_TRAIT(human_owner, "cp13_pelt_taken")
	if(!pelt_taken && !human_owner.cp13_charred_fur)
		return
	var/owner_species_id = human_owner.dna?.species?.id
	if((species_id || limb_id) != owner_species_id)
		return
	if(pelt_taken && (owner_species_id == SPECIES_VULPKANIN || owner_species_id == SPECIES_TAJARAN || owner_species_id == "resomi"))
		return skintone2hex(human_owner.skin_tone) || skintone2hex("caucasian1")
	if(human_owner.cp13_charred_fur && (owner_species_id == SPECIES_VULPKANIN || owner_species_id == SPECIES_TAJARAN))
		return "#242126"

/datum/surgery_operation/limb/cp13_harvest_pelt
	name = "Снятие шкуры"
	rnd_name = "Снятие шкуры"
	desc = "Снимает шкуру таярана, вульпканина или резоми. Её можно надеть как маскировочный костюм."
	operation_flags = OPERATION_NOTABLE | OPERATION_AFFECTS_MOOD
	implements = list(TOOL_SCALPEL = 1)
	time = 12 SECONDS
	required_bodytype = ~BODYTYPE_ROBOTIC
	all_surgery_states_required = SURGERY_SKIN_OPEN
	any_surgery_states_blocked = SURGERY_VESSELS_UNCLAMPED

/datum/surgery_operation/limb/cp13_harvest_pelt/get_default_radial_image()
	return image(/obj/item/clothing/suit/cp13_pelt)

/datum/surgery_operation/limb/cp13_harvest_pelt/state_check(obj/item/bodypart/limb)
	if(limb.body_zone != BODY_ZONE_CHEST || !ishuman(limb.owner) || HAS_TRAIT(limb.owner, "cp13_pelt_taken"))
		return FALSE
	var/mob/living/carbon/human/donor = limb.owner
	return istype(donor.dna?.species, /datum/species/tajaran) || istype(donor.dna?.species, /datum/species/vulpkanin) || istype(donor.dna?.species, /datum/species/resomi)

/datum/surgery_operation/limb/cp13_harvest_pelt/on_success(obj/item/bodypart/limb, mob/living/surgeon, obj/item/tool, list/operation_args)
	if(!state_check(limb) || (limb.owner.flags_1 & HOLOGRAM_1))
		return
	var/mob/living/carbon/human/donor = limb.owner
	ADD_TRAIT(donor, "cp13_pelt_taken", "cp13_skin_surgery")
	donor.cp13_cancel_fur_scorch()
	// Surgery completion cannot wait for a pooled preview dummy.
	var/mob/living/carbon/human/dummy/model = new
	donor.dna.copy_dna(model.dna, COPY_DNA_SE|COPY_DNA_SPECIES)
	donor.copy_clothing_prefs(model)
	model.updateappearance(icon_update = TRUE, mutcolor_update = TRUE, mutations_overlay_update = TRUE)
	model.cp13_charred_fur = donor.cp13_charred_fur
	model.physique = donor.physique
	model.update_body(TRUE)
	var/obj/item/clothing/suit/cp13_pelt/pelt = new(donor.drop_location())
	pelt.name = "шкура ([donor.dna.species.name])"
	pelt.capture_disguise(model)
	qdel(model)
	donor.update_body(TRUE)
	limb.receive_damage(brute = 10, wound_bonus = CANT_WOUND)
	to_chat(surgeon, span_notice("Вы сняли шкуру. Она годится для визуальной маскировки."))

/obj/item/clothing/suit/cp13_pelt
	name = "шкура"
	desc = "Маскировочный костюм из шкуры зверолюда."
	icon = 'icons/obj/clothing/suits/costume.dmi'
	icon_state = "bear"
	worn_icon = 'icons/mob/clothing/suits/costume.dmi'
	body_parts_covered = CHEST | GROIN | LEGS | FEET | ARMS | HANDS | HEAD
	flags_inv = HIDEFACE | HIDEHAIR | HIDEFACIALHAIR
	var/datum/weakref/disguised_wearer
	var/static/list/disguise_hidden_layers = list(
		BODY_LAYER, BODYPARTS_LAYER, EYES_LAYER, HAIR_LAYER, DAMAGE_LAYER, WOUND_LAYER,
	)

/// Use the first frame of each facing and keep the wearable costume sprite if the capture is incomplete.
/obj/item/clothing/suit/cp13_pelt/proc/capture_disguise(mob/living/carbon/human/dummy/model)
	var/icon/disguise = icon('icons/effects/effects.dmi', "nothing")
	model.dir = SOUTH
	for(var/direction in GLOB.cardinals)
		var/icon/portrait = getFlatIcon(model, defdir = direction)
		if(!portrait)
			return FALSE
		disguise.Insert(portrait, "pelt", direction, 1, 0)
	for(var/direction in GLOB.cardinals)
		if(!has_visible_facing(disguise, direction))
			return FALSE
	worn_icon = fcopy_rsc(disguise)
	if(!worn_icon)
		worn_icon = initial(worn_icon)
		return FALSE
	worn_icon_state = "pelt"
	return TRUE

/obj/item/clothing/suit/cp13_pelt/proc/has_visible_facing(icon/disguise, direction)
	var/width = disguise.Width()
	var/height = disguise.Height()
	for(var/y in 1 to height)
		for(var/x in 1 to width)
			if(disguise.GetPixel(x, y, "pelt", direction, 1, 0))
				return TRUE
	return FALSE

/obj/item/clothing/suit/cp13_pelt/build_worn_icon(
	default_layer = 0,
	default_icon_file = null,
	isinhands = FALSE,
	female_uniform = NO_FEMALE_UNIFORM,
	override_state = null,
	override_file = null,
	bodyshape = NONE,
	datum/female_uniform/female_version,
)
	if(default_layer == SUIT_LAYER && !isinhands && worn_icon_state == "pelt")
		default_layer = BODYPARTS_LAYER
	return ..(default_layer, default_icon_file, isinhands, female_uniform, override_state, override_file, bodyshape, female_version)

/obj/item/clothing/suit/cp13_pelt/visual_equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot != ITEM_SLOT_OCLOTHING || !ishuman(user) || worn_icon_state != "pelt")
		return
	var/mob/living/carbon/human/wearer = user
	if(!wearer.overlays_standing[SUIT_LAYER])
		return
	disguised_wearer = WEAKREF(wearer)
	RegisterSignal(wearer, COMSIG_CARBON_APPLY_OVERLAY, PROC_REF(hide_wearer_overlay))
	for(var/hidden_layer in disguise_hidden_layers)
		var/standing = wearer.overlays_standing[hidden_layer]
		if(standing)
			wearer.cut_overlay(standing)

/obj/item/clothing/suit/cp13_pelt/proc/hide_wearer_overlay(mob/living/carbon/human/wearer, cache_index, standing)
	SIGNAL_HANDLER
	if(standing && (cache_index in disguise_hidden_layers))
		wearer.cut_overlay(standing)

/obj/item/clothing/suit/cp13_pelt/dropped(mob/living/user)
	restore_wearer_overlays()
	return ..()

/obj/item/clothing/suit/cp13_pelt/Destroy()
	restore_wearer_overlays()
	return ..()

/obj/item/clothing/suit/cp13_pelt/proc/restore_wearer_overlays()
	var/mob/living/carbon/human/wearer = disguised_wearer?.resolve()
	disguised_wearer = null
	if(!wearer)
		return
	UnregisterSignal(wearer, COMSIG_CARBON_APPLY_OVERLAY)
	for(var/hidden_layer in disguise_hidden_layers)
		wearer.apply_overlay(hidden_layer)

/obj/structure/closet/cp13_species_test
	name = "Расовый стенд"
	desc = "Расходные материалы для проверки расовых особенностей."
	icon_door = "blue"

/obj/structure/closet/cp13_species_test/PopulateContents()
	..()
	new /obj/item/reagent_containers/cup/glass/bottle/beer(src)
	new /obj/item/reagent_containers/blood/cp13_dwarf_beer(src)
	new /obj/item/stack/sheet/iron/ten(src)
	new /obj/item/stack/ore/iron(src)
	new /obj/item/stack/cable_coil(src)
	new /obj/item/stock_parts/power_store/battery/high(src)
	new /obj/item/weldingtool(src)
	new /obj/item/scalpel(src)
	new /obj/item/hemostat(src)
	new /obj/item/crowbar(src)
