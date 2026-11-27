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

	body.set_species(/datum/species/vox)
	TEST_ASSERT_EQUAL(body.mob_size, MOB_SIZE_SMALL, "Vox should fit through service openings.")
	TEST_ASSERT_EQUAL(length(body.dna.species.cyberpunk_granted_species_actions), 1, "The metal-eating action was not granted.")
	body.set_species(/datum/species/human)
	TEST_ASSERT_EQUAL(body.mob_size, initial(body.mob_size), "Vox size should clear on species change.")

	body.set_species(/datum/species/ethereal)
	var/starting_satiety = body.satiety
	body.adjust_satiation(10)
	TEST_ASSERT_EQUAL(body.satiety, starting_satiety, "Ordinary food should not satisfy the elf's network diet.")
	body.adjust_satiation(10, network_feed = TRUE)
	TEST_ASSERT(body.satiety > starting_satiety, "A network meal should restore satiation.")
