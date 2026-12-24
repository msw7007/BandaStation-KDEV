/**
 * Unit test to ensure that, when a mob changes species,
 * certain aspects are carried over between their old and new set of organs
 * (brain traumas, cybernetics, and organ damage)
 */
/datum/unit_test/species_change_organs

/datum/unit_test/species_change_organs/Run()
	var/mob/living/carbon/human/dummy = allocate(/mob/living/carbon/human/consistent)

	// Give a trauma
	dummy.gain_trauma(/datum/brain_trauma/severe/blindness)
	// Give a cyber heart
	var/obj/item/organ/heart/cybernetic/cyber_heart = allocate(/obj/item/organ/heart/cybernetic)
	cyber_heart.Insert(dummy, special = TRUE, movement_flags = DELETE_IF_REPLACED)
	// Give one of their organs a bit of damage
	var/obj/item/organ/appendix/existing_appendix = dummy.get_organ_slot(ORGAN_SLOT_APPENDIX)
	existing_appendix.set_organ_damage(25)

	// Changing species should
	// - Persist brain traumas
	// - Persist cybernetic implants
	// - Persist organ damage to identical types

	// Set up a species to pass over
	var/datum/species/lizard/changed_species = new()
	// But make sure the lizard's mutant organs are "normal"
	changed_species.mutantheart = dummy.dna.species.mutantheart
	changed_species.mutantappendix = dummy.dna.species.mutantappendix
	// and make sure they're not a TRAIT_NOBLOOD species so they need a heart
	changed_species.inherent_traits -= TRAIT_NOBLOOD

	// Now make them a lizard
	dummy.set_species(changed_species)
	TEST_ASSERT(istype(dummy.dna.species, /datum/species/lizard), "Dummy didn't transform into a lizard when testing species organ changes.")

	// Grab the lizard's appendix for comparison later
	// They should've been given a new one, but our damage should also have transferred over
	var/obj/item/organ/appendix/lizard_appendix = dummy.get_organ_slot(ORGAN_SLOT_APPENDIX)

	// They should have the trauma still
	TEST_ASSERT(dummy.has_trauma_type(/datum/brain_trauma/severe/blindness), "Dummy, upon changing species, did not carry over their brain trauma!")
	// They should have their cybernetic heart still
	TEST_ASSERT_EQUAL(dummy.get_organ_slot(ORGAN_SLOT_HEART), cyber_heart, "Dummy, upon changing species, did not carry over their cybernetic organs!")
	// They should have appendix damage still
	TEST_ASSERT_EQUAL(lizard_appendix.damage, 25, "Dummy, upon changing species, did not carry over appendix damage!")

/datum/unit_test/cyberpunk_species_traits

/datum/unit_test/cyberpunk_species_traits/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent)
	body.set_species(/datum/species/human)
	var/human_chromity = body.get_effective_chromity()
	body.dna.humanoidity_genetic_penalty = 20
	body.dna.update_humanoidity()
	var/human_humanoidity = body.dna.humanoidity

	body.set_species(/datum/species/human/felinid)
	body.dna.update_humanoidity()
	TEST_ASSERT(body.dna.humanoidity > human_humanoidity, "Felinids should retain more humanoidity from the same genes.")
	body.dna.humanoidity_genetic_penalty = 0
	body.dna.update_humanoidity()
	TEST_ASSERT(human_chromity > body.get_effective_chromity(), "The human implant capacity bonus leaked into Felinids.")

	body.set_species(/datum/species/cp13_dwarf)
	TEST_ASSERT_EQUAL(body.get_blood_reagent(), /datum/reagent/blood/cp13_dwarf_beer, "Dwarf blood must use its own transfusion reagent.")

	body.set_species(/datum/species/skrell)
	TEST_ASSERT(body.has_underwater_breathing(), "Skrell should breathe underwater without diving equipment.")
	body.set_species(/datum/species/human)
	TEST_ASSERT(!body.has_underwater_breathing(), "Underwater breathing should clear on species change.")

	var/mob/living/carbon/human/chassis = allocate(/mob/living/carbon/human/consistent)
	chassis.set_species(/datum/species/vox, pref_load = TRUE)
	TEST_ASSERT_EQUAL(chassis.mob_size, MOB_SIZE_SMALL, "Vox should fit through service openings.")
	TEST_ASSERT_EQUAL(length(chassis.dna.species.cyberpunk_granted_species_actions), 1, "The metal-eating action was not granted.")
	TEST_ASSERT_EQUAL(body.mob_size, initial(body.mob_size), "Vox size should not leak to humans.")

	body.set_species(/datum/species/ethereal)
	// Only player minds use survival needs. Leave room for both meals below the cap.
	body.mind_initialize()
	body.mind.key = "cp13_species_traits"
	body.satiety = MAX_SATIETY - 20
	var/starting_satiety = body.satiety
	body.adjust_satiation(10)
	TEST_ASSERT_EQUAL(body.satiety, starting_satiety, "Ordinary food should not satisfy the elf's network diet.")
	body.adjust_satiation(10, network_feed = TRUE)
	TEST_ASSERT_EQUAL(body.satiety, starting_satiety + 10, "A network meal should restore satiation.")

/datum/unit_test/cyberpunk_pelt_worn_sprite/Run()
	var/mob/living/carbon/human/consistent/donor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	donor.set_species(/datum/species/tajaran)
	var/mob/living/carbon/human/consistent/wearer = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/obj/item/clothing/suit/cp13_pelt/pelt = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/dummy_slot = "pelt_test_[REF(src)]"
	var/mob/living/carbon/human/dummy/model = generate_dummy_lookalike(dummy_slot, donor)
	var/captured = pelt.capture_disguise(model)
	clear_human_dummy(dummy_slot)
	TEST_ASSERT(captured, "A Tajaran pelt must have a visible sprite in all four directions.")
	wearer.equip_to_slot(pelt, ITEM_SLOT_OCLOTHING)
	var/mutable_appearance/worn_pelt = wearer.overlays_standing[SUIT_LAYER]
	TEST_ASSERT(worn_pelt, "Equipping the pelt must create a suit overlay.")
	TEST_ASSERT_EQUAL(worn_pelt.icon_state, "pelt", "Equipping the pelt must render the captured sprite.")
	TEST_ASSERT_EQUAL(pelt.disguised_wearer?.resolve(), wearer, "The pelt must only mask the body after the suit overlay is drawn.")
	wearer.dropItemToGround(pelt, force = TRUE)
	TEST_ASSERT_NULL(pelt.disguised_wearer, "Removing the pelt must clear the visual disguise.")

/datum/unit_test/cp13_field_mutatoxins/Run()
	TEST_ASSERT(cyberpunk_genetics_map(), "Run this scenario on the city test map.")
	var/list/catalog = cp13_mutatoxin_catalog()
	TEST_ASSERT_EQUAL(length(catalog), 10, "Only ten biological city forms should have field mutatoxins.")
	var/obj/machinery/cp13_mutatoxin_station/station = allocate(__IMPLIED_TYPE__)
	var/mob/living/carbon/human/chemist = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/slime_extract/grey/empty = allocate(__IMPLIED_TYPE__)
	chemist.put_in_hands(empty)
	empty.extract_uses = 0
	TEST_ASSERT(!station.separate_sample(chemist, empty, "Человек"), "Spent extract produced a vial.")
	empty.extract_uses = 1
	TEST_ASSERT(!station.separate_sample(chemist, empty, "Таяр"), "Paid body was offered at the station.")
	for(var/blocked_label in list("КПБ", "Воксид"))
		TEST_ASSERT(!station.separate_sample(chemist, empty, blocked_label), "Separator offered [blocked_label].")
		TEST_ASSERT(!QDELETED(empty) && empty.extract_uses == 1 && chemist.is_holding(empty), "Rejected [blocked_label] consumed an extract.")
	chemist.dropItemToGround(empty, force = TRUE)
	TEST_ASSERT(!station.separate_sample(chemist, empty, "Человек"), "Station took a dropped extract.")
	var/list/seen = list()
	for(var/label in catalog)
		var/obj/item/slime_extract/grey/sample = allocate(__IMPLIED_TYPE__)
		chemist.put_in_hands(sample)
		var/obj/item/reagent_containers/cup/bottle/vial = station.separate_sample(chemist, sample, label)
		TEST_ASSERT(vial && QDELETED(sample), "Separator failed to exchange extract for [label].")
		var/datum/reagent/mutationtoxin/toxin_path = catalog[label]
		var/species_type = initial(toxin_path.race)
		TEST_ASSERT(ispath(species_type, /datum/species) && !(species_type in seen), "Missing or duplicated form for [label].")
		seen += species_type
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		if(species_type == /datum/species/human)
			patient.set_species(/datum/species/cp13_dwarf)
		var/before = patient.dna.species.type
		vial.reagents.trans_to(patient, 10)
		qdel(vial)
		var/datum/reagent/mutationtoxin/dose = patient.reagents.has_reagent(toxin_path)
		TEST_ASSERT(dose && dose.cp13_permitted(), "Vial has no usable [label] dose.")
		dose.current_cycle = 1
		dose.on_mob_life(patient, 2, 1)
		TEST_ASSERT_EQUAL(patient.dna.species.type, before, "Transformed too soon for [label].")
		dose.current_cycle = 20
		dose.on_mob_life(patient, 2, 1)
		TEST_ASSERT_EQUAL(patient.dna.species.type, species_type, "Failed transformation for [label].")
		TEST_ASSERT(!patient.reagents.has_reagent(toxin_path), "Transformation did not consume [label].")
	var/mob/living/carbon/human/control = allocate(/mob/living/carbon/human/consistent)
	for(var/blocked in list(/datum/reagent/mutationtoxin/tajaran, /datum/reagent/mutationtoxin/vulpkanin, /datum/reagent/mutationtoxin/fly, /datum/reagent/mutationtoxin/shadow, /datum/reagent/mutationtoxin/classic, /datum/reagent/mutationtoxin/jelly, /datum/reagent/mutationtoxin/cp13_vox, /datum/reagent/mutationtoxin/cp13_ipc))
		control.reagents.add_reagent(blocked, 10)
		var/datum/reagent/mutationtoxin/legacy = control.reagents.has_reagent(blocked)
		TEST_ASSERT(legacy && !legacy.cp13_permitted(), "Blocked legacy form [blocked] passed validation.")
		legacy.current_cycle = 20
		legacy.on_mob_life(control, 2, 1)
		TEST_ASSERT_EQUAL(control.dna.species.type, /datum/species/human, "Old toxin [blocked] bypassed city species restrictions.")
		control.reagents.del_reagent(blocked)
	for(var/synthetic_type in list(/datum/species/ipc, /datum/species/vox))
		var/mob/living/carbon/human/synthetic = allocate(/mob/living/carbon/human/consistent)
		synthetic.set_species(synthetic_type, pref_load = TRUE)
		TEST_ASSERT_EQUAL(synthetic.dna.species.type, synthetic_type, "Could not create [synthetic_type] from settings.")
		// A temporary organic flag must not bypass the species restriction.
		synthetic.mob_biotypes |= MOB_ORGANIC
		for(var/label in catalog)
			var/chemical = catalog[label]
			synthetic.reagents.add_reagent(chemical, 10)
			var/datum/reagent/mutationtoxin/toxin = synthetic.reagents.has_reagent(chemical)
			TEST_ASSERT(toxin, "Could not prepare [label] test.")
			toxin.current_cycle = 20
			toxin.on_mob_life(synthetic, 2, 1)
			TEST_ASSERT_EQUAL(synthetic.dna.species.type, synthetic_type, "Mutatoxin [label] transformed [synthetic_type].")
			TEST_ASSERT(synthetic.reagents.has_reagent(chemical), "Mutatoxin [label] triggered its conversion on a synthetic.")
			synthetic.reagents.del_reagent(chemical)
		for(var/extract_type in list(/obj/item/slimecross/charged/black, /obj/item/slimecross/charged/green, /obj/item/slimecross/chilling/black))
			var/obj/item/slimecross/extract = allocate(extract_type)
			extract.reagents.add_reagent(/datum/reagent/toxin/plasma, 10)
			extract.attack_self(synthetic)
			TEST_ASSERT(!QDELETED(extract) && extract.reagents.has_reagent(/datum/reagent/toxin/plasma, 10), "Failed conversion consumed [extract_type].")

/datum/unit_test/cp13_setup_species/Run()
	TEST_ASSERT(cyberpunk_genetics_map(), "Run the species picker test on a CP13 map.")
	var/datum/preference/choiced/species/preference = GLOB.preference_entries[/datum/preference/choiced/species]
	var/list/choices = preference.get_choices()
	var/list/ui_rows = preference.compile_constant_data()
	TEST_ASSERT_EQUAL(length(ui_rows), 21, "The picker should expose 21 city forms.")
	var/list/groups = list()
	var/list/icons = list()
	var/list/field = list()
	var/list/labels = cp13_mutatoxin_catalog()
	for(var/label in labels)
		var/datum/reagent/mutationtoxin/toxin = labels[label]
		field += initial(toxin.race)
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.progress["funds"] = 49999
	for(var/id in ui_rows)
		var/list/row = ui_rows[id]
		groups |= row["family"]
		TEST_ASSERT(row["name"] && row["desc"] && row["icon"] && !(row["icon"] in icons), "Missing or duplicate entry for [id].")
		icons += row["icon"]
		var/datum/species/path = GLOB.species_list[id]
		TEST_ASSERT(path && (path in choices), "Missing species path for [id].")
		TEST_ASSERT_EQUAL(preference.deserialize(id), path, "Failed to deserialize [id].")
		if(row["family"] == "Антропоморфы")
			TEST_ASSERT(!cp13_species_transform_allowed(path), "Random transformation bypass for [id].")
			TEST_ASSERT(!(path in field) && !cp13_species_available(id, profile.progress), "Purchased species [id] leaked to a new character.")
			TEST_ASSERT(!profile.unlock_species(id, "genome") && !profile.unlock_species(id, "paid"), "Could bypass cost for [id].")
		else if(row["family"] == "Синтетики")
			TEST_ASSERT(cp13_synthetic_species(path) && !(path in field) && !cp13_species_transform_allowed(path), "Synthetic [id] leaked into genome modification.")
		else if(row["family"] == "Геннодестабильные")
			TEST_ASSERT(!(path in field) && cp13_species_available(id, profile.progress), "Unstable form [id] must use settings only.")
		else
			TEST_ASSERT(path in field, "Ordinary body [id] lacks a field mutatoxin.")
	TEST_ASSERT_EQUAL(length(groups), 8, "Expected eight species groups.")
	var/mob/living/carbon/human/owner = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human/consistent)
	owner.set_species(/datum/species/lizard/cp13_lamia)
	var/datum/dna/saved_dna = allocate(__IMPLIED_TYPE__)
	owner.dna.copy_dna(saved_dna)
	TEST_ASSERT(!saved_dna.cp13_can_copy_species_to(stranger.dna), "A foreign sample bypassed the passport.")
	owner.set_species(/datum/species/human)
	TEST_ASSERT(saved_dna.cp13_can_copy_species_to(owner.dna), "Owner could not restore their own body.")
	TEST_ASSERT_EQUAL(profile.progress["funds"], 49999, "Failed purchases consumed funds.")
	TEST_ASSERT(!profile.unlock_species("invalid", "paid"), "Unknown species accepted.")
	profile.progress["funds"] = 100000
	TEST_ASSERT(profile.unlock_species("cp13_lamia", "paid"), "Paid selection failed.")
	TEST_ASSERT(!profile.unlock_species("cp13_lamia", "paid"), "Duplicate charged again.")
	TEST_ASSERT(!profile.unlock_species("skrell", "paid"), "Sold an unsequenced genome.")
	TEST_ASSERT(!cp13_species_available("skrell", profile.progress), "Genetic access granted at start.")
	TEST_ASSERT(profile.unlock_species("skrell", "genome"), "Could not register sequenced species.")
	var/datum/cp13_passport/next_round = allocate(__IMPLIED_TYPE__)
	next_round.load_history(json_decode(json_encode(profile.history())))
	TEST_ASSERT_EQUAL(next_round.progress["funds"], 50000, "Incorrect balance after reload.")
	TEST_ASSERT(cp13_species_available("cp13_lamia", next_round.progress) && cp13_species_available("skrell", next_round.progress), "Lost passport access between rounds.")
	TEST_ASSERT(!cp13_species_available("vulpkanin", next_round.progress) && !cp13_species_available("cp13_lamia", null), "Unlock leaked to another species or passport.")
	for(var/attempt in 1 to 100)
		var/datum/species/random_path = preference.create_random_value()
		TEST_ASSERT(cp13_species_access(initial(random_path.id)) == "free", "Randomization bypassed the cost for [random_path].")

/datum/unit_test/cp13_hybrid_organs/Run()
	TEST_ASSERT(cyberpunk_genetics_map(), "Run this scenario on a city map.")
	for(var/form in list(/datum/species/human/felinid, /datum/species/human/cp13_kitsune, /datum/species/lizard, /datum/species/tajaran, /datum/species/vulpkanin, /datum/species/lizard/cp13_lamia))
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		patient.set_species(form)
		var/list/anatomy = patient.dna.species.cp13_anatomy()
		TEST_ASSERT(length(anatomy) >= 3, "[form] lacks its special organs.")
		for(var/slot in anatomy)
			TEST_ASSERT(patient.cp13_has(slot, anatomy[slot]), "[form] did not grow [anatomy[slot]] in [slot].")
			var/obj/item/organ/graft = patient.get_organ_slot(slot)
			graft.organ_flags |= ORGAN_FAILING
			TEST_ASSERT(!patient.cp13_has(slot, anatomy[slot]), "Failed [graft] was still functional.")
			graft.organ_flags &= ~ORGAN_FAILING
		if(form == /datum/species/lizard/cp13_lamia)
			TEST_ASSERT(patient.cp13_tail_ready(), "A healthy lamia cannot use its tail.")
			var/obj/item/organ/tail_heart = patient.get_organ_slot("cp13_tail_heart")
			tail_heart.organ_flags |= ORGAN_FAILING
			TEST_ASSERT(!patient.cp13_tail_ready(), "The tail still works without its heart.")
		patient.set_species(/datum/species/human)
		TEST_ASSERT(!patient.cp13_tail_ready() && !patient.cp13_fox_hearing() && !patient.get_organ_slot("cp13_breath"), "Species effects leaked from [form] to human.")
	for(var/element in list("Огонь", "Кислота", "Холод"))
		var/mob/living/carbon/human/dragon = allocate(/mob/living/carbon/human/consistent)
		dragon.set_species(/datum/species/lizard)
		var/obj/item/organ/cp13_breath_gland/gland = dragon.get_organ_slot("cp13_breath")
		TEST_ASSERT(gland?.attune(element) && !gland.attune(element), "The breath gland should accept exactly one choice.")
		TEST_ASSERT_EQUAL(dragon.cp13_liver_element(), element, "The liver did not match the gland.")
		TEST_ASSERT_EQUAL(dragon.cp13_scale_factor(element), 0.5, "The scales did not protect against [element].")
		if(element == "Кислота")
			TEST_ASSERT_EQUAL(dragon.get_blood_reagent(), /datum/reagent/blood/cp13_lizard_acid, "Toxic blood missing.")
			var/obj/item/organ/liver/graft = dragon.get_organ_slot(ORGAN_SLOT_LIVER)
			graft.Remove(dragon, special = TRUE)
			TEST_ASSERT_NOTEQUAL(dragon.get_blood_reagent(), /datum/reagent/blood/cp13_lizard_acid, "Acid blood remained after the liver was removed.")
			var/mob/living/carbon/human/receiver = allocate(/mob/living/carbon/human/consistent)
			graft.Insert(receiver, special = TRUE, movement_flags = DELETE_IF_REPLACED)
			TEST_ASSERT_EQUAL(receiver.get_blood_reagent(), /datum/reagent/blood/cp13_lizard_acid, "Acid blood did not transfer with the liver.")

/datum/unit_test/cp13_hybrid_balance/Run()
	TEST_ASSERT(cyberpunk_genetics_map(), "Run the hybrid test on a city map.")
	var/mob/living/carbon/human/subject = allocate(/mob/living/carbon/human/consistent)
	var/datum/action/cooldown/cp13_species/groom/groom = allocate(__IMPLIED_TYPE__)
	for(var/wound_type in list(/datum/wound/slash/flesh/moderate, /datum/wound/pierce/bleed/moderate, /datum/wound/burn/flesh/moderate, /datum/wound/blunt/bone/severe))
		var/datum/wound/injury = allocate(wound_type)
		injury.limb = subject.get_bodypart(BODY_ZONE_L_ARM)
		var/eligible = groom.can_groom(injury)
		injury.limb = null
		TEST_ASSERT_EQUAL(eligible, wound_type != /datum/wound/blunt/bone/severe, "Unexpected grooming access for [wound_type].")

	var/obj/machinery/door/airlock/wood/domestic = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	TEST_ASSERT(domestic.cp13_allows_slither(), "A regular interior door should allow slithering.")
	domestic.welded = TRUE
	TEST_ASSERT(!domestic.cp13_allows_slither(), "Welded door allowed slithering.")
	domestic.welded = FALSE
	domestic.locked = TRUE
	TEST_ASSERT(!domestic.cp13_allows_slither(), "Bolted door allowed slithering.")
	domestic.locked = FALSE
	domestic.air_tight = TRUE
	TEST_ASSERT(!domestic.cp13_allows_slither(), "Airtight door allowed slithering.")
	domestic.air_tight = FALSE
	domestic.security_level = 1
	TEST_ASSERT(!domestic.cp13_allows_slither(), "Reinforced door allowed slithering.")
	domestic.security_level = 0
	domestic.req_access = list("city:police")
	TEST_ASSERT(!domestic.cp13_allows_slither(), "Mapped access was bypassed.")
	domestic.req_access = null
	domestic.cyberpunk_requires_device_key = TRUE
	TEST_ASSERT(!domestic.cp13_allows_slither(), "Device key was bypassed.")
	for(var/door_type in list(/obj/machinery/door/airlock/vault, /obj/machinery/door/airlock/cyberpunk_corporate, /obj/machinery/door/airlock/security))
		var/obj/machinery/door/airlock/restricted = allocate(door_type, get_step(run_loc_floor_top_right, WEST))
		TEST_ASSERT(!restricted.cp13_allows_slither(), "Restricted door [door_type] allowed slithering.")
		qdel(restricted)

	var/list/elements = list(BODYPART_DAMAGE_HEAT = "Огонь", BODYPART_DAMAGE_COLD = "Холод", BODYPART_DAMAGE_ACID = "Кислота")
	for(var/element in elements)
		var/mob/living/carbon/human/dragon = allocate(/mob/living/carbon/human/consistent)
		dragon.set_species(/datum/species/lizard)
		var/obj/item/organ/cp13_breath_gland/gland = dragon.get_organ_slot("cp13_breath")
		TEST_ASSERT(gland.attune(elements[element]), "Could not attune [element].")
		var/obj/item/bodypart/arm = dragon.get_bodypart(BODY_ZONE_L_ARM)
		for(var/variant in elements)
			var/expected = variant == element ? 4 : 10
			var/before = dragon.get_fire_loss()
			arm.receive_damage(burn = 8, burn_type = variant, wound_bonus = CANT_WOUND)
			TEST_ASSERT(abs(dragon.get_fire_loss() - before - expected) < 0.15, "Bad local damage for [element] against [variant].")
			dragon.heal_overall_damage(burn = 50)
			dragon.adjust_fire_loss(8, burn_type = variant)
			TEST_ASSERT(abs(dragon.get_fire_loss() - expected) < 0.15, "Spread [variant] was rescaled or redistributed for [element].")
			dragon.heal_overall_damage(burn = 50)
		if(element != BODYPART_DAMAGE_ACID)
			continue
		var/obj/item/organ/liver/cp13_lizard/liver = dragon.get_organ_slot(ORGAN_SLOT_LIVER)
		liver.acid_cloud(dragon, null, arm)
		liver.acid_cloud(dragon, null, arm)
		var/obj/effect/gas_cloud/acid
		for(var/obj/effect/gas_cloud/cloud in range(1, dragon))
			if(!istype(cloud.effect, /datum/gas_effect/cp13_acid_vapour))
				continue
			allocated += cloud
			if(cloud.loc == dragon.loc)
				acid = cloud
		TEST_ASSERT(acid && acid.amount == 10, "Acid cloud missing or wound cooldown failed.")
		TEST_ASSERT_EQUAL(subject.get_tox_loss(), 0, "Cloud dealt instant damage before inhalation.")
		SSgas_effects.process_cloud(acid, 1)
		var/first_dose = subject.get_tox_loss()
		TEST_ASSERT(first_dose > 0 && first_dose < 4, "First inhalation should only deliver part of the dose.")
		SSgas_effects.process_cloud(acid, 1)
		TEST_ASSERT(subject.get_tox_loss() > first_dose && !dragon.get_tox_loss(), "Cloud did not persist or poisoned its owner.")
