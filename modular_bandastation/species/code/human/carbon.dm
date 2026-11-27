/mob/living/carbon/human/species/vulpkanin
	race = /datum/species/vulpkanin

/mob/living/carbon/human/species/tajaran
	race = /datum/species/tajaran

/mob/living/carbon/human/species/skrell
	race = /datum/species/skrell

/mob/living
	var/turf/cyberpunk_last_noise
	var/cyberpunk_last_noise_time
	var/cyberpunk_last_swim_time

/datum/surgery_operation/limb/cp13_harvest_pelt
	name = "Снятие шкуры"
	rnd_name = "Снятие шкуры"
	desc = "Снимает шкуру таярана или вульпканина. Её можно надеть как маскировочный костюм."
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
	return istype(donor.dna?.species, /datum/species/tajaran) || istype(donor.dna?.species, /datum/species/vulpkanin)

/datum/surgery_operation/limb/cp13_harvest_pelt/on_success(obj/item/bodypart/limb, mob/living/surgeon, obj/item/tool, list/operation_args)
	if(!state_check(limb) || (limb.owner.flags_1 & HOLOGRAM_1))
		return
	var/mob/living/carbon/human/donor = limb.owner
	ADD_TRAIT(donor, "cp13_pelt_taken", "cp13_skin_surgery")
	var/dummy_slot = "cp13_pelt_[REF(donor)]"
	var/mob/living/carbon/human/dummy/model = generate_dummy_lookalike(dummy_slot, donor)
	var/obj/item/clothing/suit/cp13_pelt/pelt = new(donor.drop_location())
	pelt.name = "шкура ([donor.dna.species.name])"
	var/icon/disguise = icon()
	model.dir = SOUTH
	for(var/direction in GLOB.cardinals)
		disguise.Insert(getFlatIcon(model, defdir = direction, no_anim = TRUE), icon_state = "pelt", dir = direction)
	pelt.worn_icon = disguise
	pelt.worn_icon_state = "pelt"
	clear_human_dummy(dummy_slot)
	limb.receive_damage(brute = 10, wound_bonus = CANT_WOUND)
	to_chat(surgeon, span_notice("Вы сняли шкуру. Она годится для визуальной маскировки."))

/obj/item/clothing/suit/cp13_pelt
	name = "шкура"
	desc = "Маскировочный костюм из шкуры зверолюда."
	icon = 'icons/obj/clothing/suits/costume.dmi'
	icon_state = "bear"
	body_parts_covered = CHEST | GROIN | LEGS | FEET | ARMS | HANDS | HEAD
	flags_inv = HIDEJUMPSUIT | HIDEGLOVES | HIDESHOES | HIDEMASK | HIDEEARS | HIDEEYES | HIDEFACE | HIDEHAIR | HIDEFACIALHAIR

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
