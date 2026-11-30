/datum/unit_test/blood_volume_procs

/datum/unit_test/blood_volume_procs/Run()
	var/mob/living/carbon/human/dummy = allocate(/mob/living/carbon/human/consistent)

	// Test initial blood status.
	TEST_ASSERT(dummy.can_have_blood(), "Initialization of blood volume status is screwed up.")
	TEST_ASSERT(CAN_HAVE_BLOOD(dummy), "Caching of blood volume status is screwed up.")

	// Test initial blood volume.
	TEST_ASSERT_EQUAL(dummy.default_blood_volume, BLOOD_VOLUME_NORMAL, "Default blood volume is incorrect.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), dummy.default_blood_volume, "Blood volume isn't initialized properly.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(apply_modifiers = TRUE), dummy.get_blood_volume(), "Blood volume is modified on initialization.")

	var/set_amount = 400

	// Test setting blood volume.
	TEST_ASSERT_EQUAL(dummy.set_blood_volume(set_amount), set_amount, "Set proc return value is incorrect.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), set_amount, "Final blood volume is different from what was expected.")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	var/adjustment_amount = 100
	var/expected_final_volume = dummy.get_blood_volume() + adjustment_amount

	// Test increasing blood volume.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount), adjustment_amount, "Adjustment proc return value is incorrect.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "Final blood volume is different from what was expected.")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = -100
	expected_final_volume = dummy.get_blood_volume() + adjustment_amount

	// Test decreasing blood volume.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount), adjustment_amount, "Adjustment proc return value is incorrect.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "Final blood volume is different from what was expected.")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = 100
	var/expected_adjustment = 50
	expected_final_volume = dummy.get_blood_volume() + expected_adjustment

	// Test increasing blood volume, clamped to a maximum.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount, maximum = expected_final_volume), expected_adjustment, "Clamped adjustment proc return value is incorrect.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "Clamped final blood volume is different from what was expected.")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = -100
	expected_adjustment = -50
	expected_final_volume = dummy.get_blood_volume() + expected_adjustment

	// Test decreasing blood volume, clamped to a minimum.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount, minimum = expected_final_volume), expected_adjustment, "Clamped adjustment proc return value is incorrect.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "Clamped final blood volume is different from what was expected.")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = 100
	expected_final_volume = dummy.get_blood_volume() + adjustment_amount
	var/minimum = BLOOD_VOLUME_NORMAL + 200

	// Test if increasing an existing volume that is below the minimum causes it to jump to the minimum.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount, minimum = minimum), adjustment_amount, "When existing volume is below the minimum, adjustment the proc return value after trying to increase it is unexpected. (likely jumped to minimum)")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "When existing volume is below the minimum, the final volume after trying to increase it is unexpected. (likely jumped to minimum)")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = -100
	expected_final_volume = dummy.get_blood_volume() + adjustment_amount
	var/maximum = BLOOD_VOLUME_NORMAL - 200

	// Test if decreasing an existing volume that is above the maximum causes it to jump to the maximum.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount, maximum = maximum), adjustment_amount, "When existing volume is above the maximum, the adjustment proc return value after trying to decrease it is unexpected. (likely jumped to maximum)")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "When existing volume is above the maximum, the final volume after trying to decrease it is unexpected. (likely jumped to maximum)")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = BLOOD_VOLUME_MAXIMUM * 10
	expected_final_volume = dummy.get_blood_volume() + adjustment_amount

	// Test increasing blood volume beyond BLOOD_VOLUME_MAXIMUM by setting the maximum to INFINITY. This is allowed. (e.g. setting it to BLOOD_VOLUME_MAX_LETHAL)
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount, maximum = INFINITY), adjustment_amount, "Setting adjustment proc maximum to INFINITY results in an unexpected adjustment proc return value.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "Setting adjustment proc maximum to INFINITY results in an unexpected final volume.")

	dummy.set_blood_volume(BLOOD_VOLUME_NORMAL)
	adjustment_amount = BLOOD_VOLUME_MAXIMUM * -10
	expected_final_volume = dummy.get_blood_volume() + adjustment_amount

	// Test decreasing blood volume below 0 by setting the minimum to -INFINITY. Shouldn't be used, but I want to verify that bypassing the default minimum works as expected.
	TEST_ASSERT_EQUAL(dummy.adjust_blood_volume(adjustment_amount, minimum = -INFINITY), adjustment_amount, "Setting adjustment proc minimum to -INFINITY results in an unexpected adjustment proc return value.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), expected_final_volume, "Setting adjustment proc minimum to -INFINITY results in an unexpected final volume.")

	dummy.reagents.add_reagent(/datum/reagent/medicine/salglu_solution, 10)
	var/datum/reagent/medicine/salglu_solution/saline = dummy.reagents.has_reagent(/datum/reagent/medicine/salglu_solution)
	dummy.set_blood_volume(saline.dilution_cap)

	// Test if saline dilutes blood volume beyond the dilution cap.
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(apply_modifiers = TRUE), saline.dilution_cap, "Saline goes above or below its dilution cap.")

	dummy.set_blood_volume(BLOOD_VOLUME_BAD)
	var/expected_dilution = saline.volume * saline.dilution_per_unit
	expected_final_volume = dummy.get_blood_volume() + expected_dilution

	// Test if saline dilutes low blood volume properly.
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(apply_modifiers = TRUE), expected_final_volume, "Saline didn't dilute low blood by the expected amount.")

	ADD_TRAIT(dummy, TRAIT_NOBLOOD, TRAIT_GENERIC)

	// Test if adding TRAIT_NOBLOOD works properly.
	TEST_ASSERT(!dummy.can_have_blood(), "Adding TRAIT_NOBLOOD didn't make the mob have no blood.")
	TEST_ASSERT(!CAN_HAVE_BLOOD(dummy), "Caching of blood volume status is screwed up after the addition of TRAIT_NOBLOOD.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), 0, "Blood volume wasn't emptied after the addition of TRAIT_NOBLOOD.")

	REMOVE_TRAIT(dummy, TRAIT_NOBLOOD, TRAIT_GENERIC)

	// Test if removing TRAIT_NOBLOOD works properly.
	TEST_ASSERT(dummy.can_have_blood(), "Removing TRAIT_NOBLOOD didn't make the mob have blood again.")
	TEST_ASSERT(CAN_HAVE_BLOOD(dummy), "Caching of blood volume status is screwed up after the removal of TRAIT_NOBLOOD.")
	TEST_ASSERT_EQUAL(dummy.get_blood_volume(), dummy.default_blood_volume, "Blood volume wasn't fixed after the removal of TRAIT_NOBLOOD.")

/datum/unit_test/cyberpunk_phantom_chemistry
	var/received_reagent_tick = FALSE

/datum/unit_test/cyberpunk_phantom_chemistry/proc/on_reagent_tick()
	SIGNAL_HANDLER
	received_reagent_tick = TRUE

/datum/unit_test/cyberpunk_phantom_chemistry/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent)
	var/datum/ai_controller/controller = allocate(/datum/ai_controller/basic_controller/simple/cyberpunk_city, body)
	body.adjust_brute_loss(20)
	var/starting_brute_loss = body.get_brute_loss()
	body.reagents.add_reagent(/datum/reagent/medicine/omnizine, 10)
	RegisterSignal(body, COMSIG_MOB_REAGENT_TICK, PROC_REF(on_reagent_tick))
	var/datum/reagent/medicine/omnizine/medicine = body.reagents.has_reagent(/datum/reagent/medicine/omnizine)
	TEST_ASSERT(controller.cyberpunk_can_suspend_body(), "An NPC with active chemistry must support compact medical processing.")
	controller.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_WAITING)
	controller.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, get_turf(body))
	controller.phantom_body = new(get_turf(body))
	body.forceMove(controller.phantom_body)
	var/starting_cycles = medicine.current_cycle
	controller.phantom_medical_at = world.time - 6 SECONDS
	TEST_ASSERT(controller.cyberpunk_process_phantom_health(force = TRUE), "Compact chemistry processing failed.")
	TEST_ASSERT_EQUAL(medicine.current_cycle - starting_cycles, 3, "Six seconds must account for three reagent cycles.")
	TEST_ASSERT(body.reagents.total_volume < 10, "The compact model did not consume medicine.")
	TEST_ASSERT(body.get_brute_loss() < starting_brute_loss, "The compact model did not apply the healing dose.")
	TEST_ASSERT(!received_reagent_tick, "The compact model dispatched a native reagent tick.")
	var/volume_after_tick = body.reagents.total_volume
	controller.cyberpunk_materialize_phantom("unit test")
	TEST_ASSERT_EQUAL(body.reagents.total_volume, volume_after_tick, "Materialization metabolized the same time twice.")
	TEST_ASSERT(isturf(body.loc), "Materialization did not restore the body to a turf.")
	TEST_ASSERT_NULL(controller.phantom_body, "Materialization leaked the suspended body context.")

	body.reagents.del_reagent(/datum/reagent/medicine/omnizine)
	controller.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_WAITING)
	controller.phantom_body = new(get_turf(body))
	body.forceMove(controller.phantom_body)
	body.reagents.add_reagent(/datum/reagent/drug/bath_salts, 25)
	var/datum/reagent/drug/bath_salts/drug = body.reagents.has_reagent(/datum/reagent/drug/bath_salts)
	TEST_ASSERT_NOTNULL(drug, "Failed to add the test drug.")
	TEST_ASSERT(controller.cyberpunk_can_suspend_body(), "Complex chemistry alone must not prevent profiling.")
	TEST_ASSERT(body.reagents.cyberpunk_has_suspended_owner(), "The bloodstream should defer full reactions while its owner is suspended.")
	var/obj/item/organ/stomach/stomach = body.get_organ_slot(ORGAN_SLOT_STOMACH)
	TEST_ASSERT(stomach.reagents.cyberpunk_has_suspended_owner(), "The stomach should defer full reactions while its owner is suspended.")
	controller.phantom_medical_at = world.time - 6 SECONDS
	TEST_ASSERT(controller.cyberpunk_process_phantom_health(), "Unsupported chemistry must not end profiling.")
	TEST_ASSERT_EQUAL(body.loc, controller.phantom_body, "The body materialized due to chemistry alone.")
	TEST_ASSERT_EQUAL(drug.volume, 25, "An unsupported drug must retain its dose for physical processing.")
	TEST_ASSERT(!received_reagent_tick && !drug.overdosed, "Drug callbacks ran before physical processing resumed.")

	body.reagents.add_reagent(/datum/reagent/toxin/cyanide, 20)
	var/starting_toxin_loss = body.get_tox_loss()
	var/health_before_poisoning = body.health
	controller.phantom_medical_at = world.time - 6 SECONDS
	TEST_ASSERT(controller.cyberpunk_process_phantom_health(), "Poison damage must be counted in the phantom step.")
	TEST_ASSERT(body.get_tox_loss() > starting_toxin_loss, "Active poison stopped doing damage in the phantom.")
	TEST_ASSERT(body.health < health_before_poisoning, "Poison must update health on a safe turf with no existing bleeding or hypoxia.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_PHANTOM_HEALTH_VALUE], body.health, "The phantom snapshot must include the new health.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_PHANTOM_HEALTH_STATE], "[round(body.health)]/[body.maxHealth]", "The debug health state must reflect the latest damage.")
	TEST_ASSERT(body.reagents.get_reagent_amount(/datum/reagent/toxin/cyanide) < 20, "The elapsed poison dose was not consumed.")
	TEST_ASSERT_EQUAL(body.loc, controller.phantom_body, "Poisoning alone materialized a living NPC.")
	TEST_ASSERT_EQUAL(drug.volume, 25, "Advancing poison must not metabolize the unsupported drug.")
	TEST_ASSERT(!received_reagent_tick, "Phantom poisoning dispatched the native reagent tick.")
	body.reagents.del_reagent(/datum/reagent/toxin/cyanide)

	body.set_blood_volume(BLOOD_VOLUME_SURVIVE + 1)
	var/obj/item/bodypart/wound_site = body.get_bodypart(BODY_ZONE_CHEST)
	wound_site.adjustBleedStacks(20)
	TEST_ASSERT(body.get_bleed_rate() > 0, "The test wound must bleed.")
	controller.phantom_bleed_rate = body.get_bleed_rate()
	controller.phantom_medical_at = world.time - 15 SECONDS
	TEST_ASSERT(!controller.cyberpunk_process_phantom_health(), "Lethal blood loss must end the route even with complex chemistry.")
	TEST_ASSERT_EQUAL(body.stat, DEAD, "An unobserved NPC must die of its existing wound.")
	TEST_ASSERT(isturf(body.loc), "The corpse was not left at its last position.")
	TEST_ASSERT_NULL(controller.phantom_body, "The dead NPC retained its suspended context.")
	TEST_ASSERT(!body.reagents.cyberpunk_has_suspended_owner(), "Bloodstream reactions remained deferred after materialization.")
	TEST_ASSERT(!stomach.reagents.cyberpunk_has_suspended_owner(), "Stomach reactions remained deferred after materialization.")
	UnregisterSignal(body, COMSIG_MOB_REAGENT_TICK)

/datum/unit_test/cyberpunk_phantom_poison_critical_route/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent)
	var/datum/ai_controller/controller = allocate(/datum/ai_controller/basic_controller/simple/cyberpunk_city, body)
	var/turf/route_turf = get_turf(body)
	controller.set_blackboard_key(BB_CP_PHANTOM_STATE, CP_AI_PHANTOM_WAITING)
	controller.set_blackboard_key(BB_CP_PHANTOM_APPROX_TURF, route_turf)
	controller.phantom_body = new(route_turf)
	body.forceMove(controller.phantom_body)

	body.set_tox_loss(CARBON_TOX_HARDCRIT_DAMAGE - 1)
	TEST_ASSERT_EQUAL(body.stat, SOFT_CRIT, "The pawn must begin one point below toxin hard crit.")
	body.reagents.add_reagent(/datum/reagent/toxin/cyanide, 20)
	controller.phantom_medical_at = world.time - 6 SECONDS
	TEST_ASSERT(controller.cyberpunk_process_phantom_health(), "Entering hard crit must not end the phantom route.")
	TEST_ASSERT_EQUAL(body.stat, HARD_CRIT, "Poison must cause hard crit in the same phantom step.")
	TEST_ASSERT_EQUAL(body.loc, controller.phantom_body, "A living pawn must remain suspended in hard crit.")
	TEST_ASSERT(body.undergoing_cardiac_arrest(), "The hard-crit transition must start cardiac arrest.")

	body.reagents.del_reagent(/datum/reagent/toxin/cyanide)
	body.set_oxy_loss(CARBON_OXY_DEATH_DAMAGE - 1)
	TEST_ASSERT_EQUAL(body.stat, HARD_CRIT, "The pawn must still be alive before the next step.")
	controller.phantom_medical_at = world.time - 6 SECONDS
	TEST_ASSERT(!controller.cyberpunk_process_phantom_health(), "Lethal cardiac hypoxia must end the phantom route.")
	TEST_ASSERT_EQUAL(body.stat, DEAD, "The pawn must die during the phantom step.")
	TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_PHANTOM_HEALTH_STATE], "dead", "The phantom snapshot must record death.")
	TEST_ASSERT_EQUAL(body.loc, route_turf, "The body must emerge on its last route tile.")
	TEST_ASSERT_NULL(controller.phantom_body, "Death must clear the phantom proxy.")

/datum/unit_test/cyberpunk_phantom_nonhuman
	var/received_life_signal = FALSE

/datum/unit_test/cyberpunk_phantom_nonhuman/proc/on_full_life()
	SIGNAL_HANDLER
	received_life_signal = TRUE

/datum/unit_test/cyberpunk_phantom_nonhuman/Run()
	var/mob/living/carbon/human/species/monkey/monkey = allocate(/mob/living/carbon/human/species/monkey)
	var/datum/ai_controller/monkey_controller = allocate(/datum/ai_controller/basic_controller/simple/cyberpunk_city, monkey)
	TEST_ASSERT(monkey_controller.cyberpunk_can_suspend_body(), "Nonhuman carbon NPCs must support compact medicine.")
	var/mob/living/basic/pet/dog/dog = allocate(/mob/living/basic/pet/dog)
	var/datum/ai_controller/dog_controller = allocate(/datum/ai_controller/basic_controller/simple/cyberpunk_city, dog)
	dog.adjust_brute_loss(1)
	TEST_ASSERT(dog_controller.cyberpunk_can_suspend_body(), "An injured basic NPC must support compact medicine.")
	dog.bodytemperature = 600
	var/health_before_heat = dog.health
	RegisterSignal(dog, COMSIG_LIVING_LIFE, PROC_REF(on_full_life))
	var/processed = dog_controller.cyberpunk_phantom_medical_step(dog, SSMOBS_DT)
	UnregisterSignal(dog, COMSIG_LIVING_LIFE)
	TEST_ASSERT(processed, "Basic NPC physiology processing failed.")
	// Basic mobs apply burn damage to their single health pool.
	TEST_ASSERT(dog.health < health_before_heat, "Compact medicine skipped the basic NPC's native temperature damage.")
	TEST_ASSERT(!received_life_signal, "Phantom temperature must not dispatch the general life signal.")
