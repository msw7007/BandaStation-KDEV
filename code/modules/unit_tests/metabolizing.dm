/datum/unit_test/metabolization/Run()
	// Pause natural mob life so it can be handled entirely by the test
	SSmobs.pause()

	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human/consistent)
	var/list/blacklisted_reagents = list(
		/datum/reagent/eigenstate, //Creates clones after a delay which get into other tests
	)
	var/list/reagents_to_check = valid_subtypesof(/datum/reagent) - blacklisted_reagents
	for (var/reagent_type in reagents_to_check)
		test_reagent(human, reagent_type)

/datum/unit_test/metabolization/proc/test_reagent(mob/living/carbon/C, reagent_type)
	C.reagents.add_reagent(reagent_type, 10)
	C.reagents.metabolize(C, SSMOBS_DT, 0, can_overdose = TRUE)
	C.reagents.clear_reagents()

/datum/unit_test/metabolization/Destroy()
	SSmobs.ignite()
	return ..()

/datum/unit_test/carbon_life_organ_updates_once/Run()
	SSmobs.pause()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/heart/life_counter/heart = allocate(/obj/item/organ/heart/life_counter)
	heart.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED)

	patient.Life(SSMOBS_DT)
	TEST_ASSERT_EQUAL(heart.life_updates, 1, "An organ must receive exactly one update per carbon Life pass.")

	ADD_TRAIT(patient, TRAIT_STASIS, TRAIT_SOURCE_UNIT_TESTS)
	patient.Life(SSMOBS_DT)
	TEST_ASSERT_EQUAL(heart.life_updates, 1, "Stasis must skip normal organ processing.")

/datum/unit_test/carbon_life_organ_updates_once/Destroy()
	SSmobs.ignite()
	return ..()

/obj/item/organ/heart/life_counter
	var/life_updates = 0

/obj/item/organ/heart/life_counter/on_life(seconds_per_tick)
	life_updates++
	return ..()

/datum/unit_test/carbon_life_pain_threshold/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/list/limbs = patient.get_bodyparts(include_stumps = TRUE)
	var/obj/item/bodypart/first_limb = limbs[1]
	var/obj/item/organ/heart/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	TEST_ASSERT_NOTNULL(heart, "The fixture must have a heart.")

	heart.set_organ_pain(99)
	first_limb.set_bodypart_pain(2.5)
	patient.handle_bodyparts(2)
	TEST_ASSERT(COOLDOWN_FINISHED(patient, cyberpunk_pain_collapse_cd), "The collapse check must use the pain after the first limb update.")

	first_limb.set_bodypart_pain(0)
	first_limb.set_initial_damage(4, 0)
	patient.handle_bodyparts(2)
	TEST_ASSERT(!COOLDOWN_FINISHED(patient, cyberpunk_pain_collapse_cd), "New limb pain must push the rolling total above the collapse threshold.")
	TEST_ASSERT_NULL(patient.bodypart_life_pain, "The rolling sum must expire at the end of the bodypart pass.")
	TEST_ASSERT_NULL(patient.bodypart_life_limbs, "The bodypart pass must release its limb snapshot.")

/datum/unit_test/on_mob_end_metabolize/Run()
	SSmobs.pause()

	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/reagent_containers/applicator/pill/pill = allocate(/obj/item/reagent_containers/applicator/pill)
	var/datum/reagent/drug/methamphetamine/meth = /datum/reagent/drug/methamphetamine

	// Give them enough meth to be consumed in 2 metabolizations
	pill.reagents.add_reagent(meth, 1.9 * initial(meth.metabolization_rate) * SSMOBS_DT)
	pill.layers_remaining = 0
	pill.interact_with_atom(user, user)

	user.Life(SSMOBS_DT)

	TEST_ASSERT(user.reagents.has_reagent(meth), "User does not have meth in their system after consuming it")
	TEST_ASSERT(user.has_movespeed_modifier(/datum/movespeed_modifier/reagent/methamphetamine), "User consumed meth, but did not gain movespeed modifier")

	user.Life(SSMOBS_DT)

	TEST_ASSERT(!user.reagents.has_reagent(meth), "User still has meth in their system when it should've finished metabolizing")
	TEST_ASSERT(!user.has_movespeed_modifier(/datum/movespeed_modifier/reagent/methamphetamine), "User still has movespeed modifier despite not containing any more meth")

/datum/unit_test/on_mob_end_metabolize/Destroy()
	SSmobs.ignite()
	return ..()

/datum/unit_test/addictions/Run()
	SSmobs.pause()

	var/mob/living/carbon/human/pill_user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/syringe_user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/pill_syringe_user = allocate(/mob/living/carbon/human/consistent)

	var/datum/mind/pill_mind = new /datum/mind(null)
	pill_mind.active = TRUE
	pill_mind.transfer_to(pill_user)

	var/datum/mind/syringe_mind = new /datum/mind(null)
	syringe_mind.active = TRUE
	syringe_mind.transfer_to(syringe_user)

	var/datum/mind/pill_syringe_mind = new /datum/mind(null)
	pill_syringe_mind.active = TRUE
	pill_syringe_mind.transfer_to(pill_syringe_user)

	var/obj/item/reagent_containers/applicator/pill/pill = allocate(/obj/item/reagent_containers/applicator/pill)
	var/obj/item/reagent_containers/applicator/pill/pill_two = allocate(/obj/item/reagent_containers/applicator/pill)

	var/obj/item/reagent_containers/syringe/syringe = allocate(/obj/item/reagent_containers/syringe)

	var/datum/reagent/drug/methamphetamine/meth = allocate(/datum/reagent/drug/methamphetamine)

	var/addiction_type_to_check

	for(var/key in meth.addiction_types)
		addiction_type_to_check = key //idk how to do this otherwise

	// Let's start with stomach metabolism
	pill.reagents.add_reagent(meth.type, 5)
	pill.layers_remaining = 0
	pill.interact_with_atom(pill_user, pill_user)

	// Set the metabolism efficiency to 1.0 so it transfers all reagents to the body in one go.
	var/obj/item/organ/stomach/pill_belly = pill_user.get_organ_slot(ORGAN_SLOT_STOMACH)
	pill_belly.metabolism_efficiency = 1

	pill_user.Life()

	TEST_ASSERT(pill_user.mind.addiction_points[addiction_type_to_check], "User did not gain addiction points after metabolizing meth")

	// Then injected metabolism
	syringe.volume = 5
	syringe.amount_per_transfer_from_this = 5
	syringe.reagents.add_reagent(meth.type, 5)
	syringe.melee_attack_chain(syringe_user, syringe_user)

	syringe_user.Life()

	TEST_ASSERT(syringe_user.mind.addiction_points[addiction_type_to_check], "User did not gain addiction points after metabolizing meth")

	// One half syringe
	syringe.reagents.remove_all()
	syringe.volume = 5
	syringe.amount_per_transfer_from_this = 5
	syringe.reagents.add_reagent(meth.type, (5 * 0.5) + 1)

	// One half pill
	pill_two.reagents.add_reagent(meth.type, (5 * 0.5) + 1)
	pill_two.layers_remaining = 0
	pill_two.interact_with_atom(pill_syringe_user, pill_syringe_user)
	syringe.melee_attack_chain(pill_syringe_user, pill_syringe_user)

	// Set the metabolism efficiency to 1.0 so it transfers all reagents to the body in one go.
	pill_belly = pill_syringe_user.get_organ_slot(ORGAN_SLOT_STOMACH)
	pill_belly.metabolism_efficiency = 1

	pill_syringe_user.Life()

	TEST_ASSERT(pill_syringe_user.mind.addiction_points[addiction_type_to_check], "User did not gain addiction points after metabolizing meth")

/datum/unit_test/addictions/Destroy()
	SSmobs.ignite()
	return ..()
