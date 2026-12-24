#define TEST_ORGAN_INSERT_MESSAGE(test_organ, message) "`[test_organ.type]/Insert()` [message]"
#define TEST_ORGAN_REMOVE_MESSAGE(test_organ, message) "`[test_organ.type]/Remove()` [message]"

/// Check organ insertion and removal, for all organ subtypes usable in-game.
/// Ensures algorithmic correctness of the "Insert()" and "Remove()" procs.
/// This test is especially useful because developers frequently  override those.
/datum/unit_test/organ_sanity
	// List of organ typepaths which cause species change.
	// Species change swaps out all the organs, making test_organ un-usable after insertion.
	var/static/list/species_changing_organs = typecacheof(list(
		/obj/item/organ/brain/shadow/nightmare,
	))

/datum/unit_test/organ_sanity/Run()
	for(var/obj/item/organ/organ_type as anything in valid_subtypesof(/obj/item/organ) - GLOB.prototype_organs)
		organ_test_insert(organ_type)

/datum/unit_test/organ_sanity/proc/organ_test_insert(obj/item/organ/organ_type)
	var/mob/living/carbon/human/lab_rat = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/test_organ = allocate(organ_type)
	if(istype(test_organ, /obj/item/organ/stomach/cybernetic/ipc_culinary) || istype(test_organ, /obj/item/organ/cyberimp/chest/ipc_upgrade))
		lab_rat.set_species(/datum/species/ipc, pref_load = TRUE)

	// Inappropriate mob (Dog) which will hopefully reject organ.
	var/mob/living/basic/pet/dog/lab_dog = allocate(/mob/living/basic/pet/dog/corgi)
	var/obj/item/organ/reject_organ = allocate(organ_type)

	TEST_ASSERT(test_organ.Insert(lab_rat, special = TRUE, movement_flags = DELETE_IF_REPLACED), TEST_ORGAN_INSERT_MESSAGE(test_organ, "should return TRUE to indicate success."))
	TEST_ASSERT(!reject_organ.Insert(lab_dog, special = TRUE, movement_flags = DELETE_IF_REPLACED), TEST_ORGAN_INSERT_MESSAGE(test_organ, "shouldn't return TRUE when inserting into a basic mob (Corgi)."))

	// Species change swaps out all the organs, making test_organ un-usable by this point.
	if(species_changing_organs[test_organ.type])
		return

	TEST_ASSERT(test_organ.owner == lab_rat, TEST_ORGAN_INSERT_MESSAGE(test_organ, "should assign the human to the organ's `owner` var."))
	TEST_ASSERT(test_organ in lab_rat.organs, TEST_ORGAN_INSERT_MESSAGE(test_organ, "should insert the organ into the human's `internal_organs` list."))
	if(test_organ.slot)
		TEST_ASSERT(lab_rat.organs_slot[test_organ.get_slot_storage_key()] == test_organ, TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add the organ to the human's `internal_organs_slot` list."))
		TEST_ASSERT(lab_rat.get_organ_slot(test_organ.slot, test_organ.slot_index) == test_organ, TEST_ORGAN_INSERT_MESSAGE(test_organ, "should make the organ available via human's `get_organ_slot()` proc."))

	if(LAZYLEN(test_organ.organ_traits))
		TEST_ASSERT(LAZYLEN(lab_rat._status_traits), TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add Traits to lazylist `human._status_traits`."))
		for(var/test_trait in test_organ.organ_traits)
			TEST_ASSERT(HAS_TRAIT(lab_rat, test_trait), TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add Trait `[test_trait]` to lazylist `human._status_traits`"))

	if(LAZYLEN(test_organ.actions))
		TEST_ASSERT(LAZYLEN(lab_rat.actions), TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add Actions to lazylist `human.actions`."))
		for(var/datum/action/test_action as anything in test_organ.actions)
			TEST_ASSERT(test_action in lab_rat.actions, TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add Action `[test_action]` to lazylist `human.actions`."))

	if(LAZYLEN(test_organ.organ_effects))
		TEST_ASSERT(LAZYLEN(lab_rat.status_effects), TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add Status Effects to lazylist `human.status_effects`."))
		for(var/datum/status_effect/test_status as anything in test_organ.organ_effects)
			TEST_ASSERT(test_status in lab_rat.status_effects, TEST_ORGAN_INSERT_MESSAGE(test_organ, "should add Status Effect `[test_status]` to lazylist `human.status_effects`."))

	test_organ.Remove(lab_rat, special = TRUE)

	TEST_ASSERT(test_organ.owner == null, TEST_ORGAN_REMOVE_MESSAGE(test_organ, "should assign the organ's `owner` var to null."))
	TEST_ASSERT(!(test_organ in lab_rat.organs), TEST_ORGAN_REMOVE_MESSAGE(test_organ, "should remove the organ from the human's `internal_organs` list."))
	if(test_organ.slot)
		TEST_ASSERT(lab_rat.organs_slot[test_organ.get_slot_storage_key()] != test_organ, TEST_ORGAN_REMOVE_MESSAGE(test_organ, "should remove the organ from the human's `internal_organs_slot` list."))
		TEST_ASSERT(lab_rat.get_organ_slot(test_organ.slot, test_organ.slot_index) != test_organ, TEST_ORGAN_REMOVE_MESSAGE(test_organ, "should remove the organ from the human's `get_organ_slot()` proc."))

	return

#undef TEST_ORGAN_INSERT_MESSAGE
#undef TEST_ORGAN_REMOVE_MESSAGE

/datum/unit_test/cyberpunk_ear_implant_actions/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/ears/ears = patient.get_organ_slot(ORGAN_SLOT_EARS)
	var/obj/item/organ/cyberimp/ears/radio_scanner/radio = allocate(/obj/item/organ/cyberimp/ears/radio_scanner)
	TEST_ASSERT(radio.Insert(patient), "The radio must fit in the ear implant position.")
	TEST_ASSERT(!radio.get_skill_interface_active(), "The radio must start off.")
	radio.ui_action_click()
	TEST_ASSERT(radio.get_skill_interface_active(), "The radio must show that it is listening.")
	radio.ui_action_click()
	TEST_ASSERT(!radio.get_skill_interface_active(), "The radio must show that listening stopped.")
	radio.Remove(patient)
	TEST_ASSERT_NULL(radio.receiver, "Removing the implant must dispose of its radio.")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_EARS), ears, "The ear module must leave the hearing organ in place.")

	var/obj/item/organ/cyberimp/ears/recorder/recorder = allocate(/obj/item/organ/cyberimp/ears/recorder)
	TEST_ASSERT(recorder.Insert(patient), "The recorder must fit in the ear implant position.")
	recorder.ui_action_click()
	TEST_ASSERT(recorder.get_skill_interface_active(), "The recorder must show that it is recording.")
	recorder.ui_action_click()
	TEST_ASSERT(!recorder.get_skill_interface_active(), "Stopping an empty recording must work.")
	recorder.ui_action_click()
	recorder.transcript += "Test entry"
	recorder.ui_action_click()
	TEST_ASSERT(!recorder.get_skill_interface_active(), "Stopping a populated recording must work.")

/datum/unit_test/cyberpunk_implant_emp_reboot/Run()
	TEST_ASSERT_EQUAL(IMPLANT_EMP_REBOOT_INTERVAL, 1 MINUTES, "EMP reboot attempts must be one minute apart.")
	TEST_ASSERT_EQUAL(IMPLANT_EMP_REBOOT_CHANCE, 1, "Each EMP reboot attempt must have a one percent chance.")
	var/obj/item/organ/cyberimp/brain/neural_interface/organ = allocate(__IMPLIED_TYPE__)
	var/obj/item/implant/implant = allocate(__IMPLIED_TYPE__)
	organ.disable_implant(reason = "EMP")
	implant.disable_implant(reason = "EMP")
	var/organ_timer = organ.implant_emp_reboot_timer
	var/implant_timer = implant.implant_emp_reboot_timer
	TEST_ASSERT_EQUAL(organ.implant_emp_reboot_at, world.time + 1 MINUTES, "The first organ reboot must wait a full minute.")
	TEST_ASSERT_EQUAL(implant.implant_emp_reboot_at, world.time + 1 MINUTES, "The first legacy implant reboot must wait a full minute.")
	TEST_ASSERT(!organ.attempt_implant_emp_reboot(), "An early organ check must not roll for a reboot.")
	TEST_ASSERT(!implant.attempt_implant_emp_reboot(), "An early legacy implant check must not roll for a reboot.")
	TEST_ASSERT_EQUAL(organ.implant_emp_reboot_timer, organ_timer, "Early polling must not replace the organ timer.")
	TEST_ASSERT_EQUAL(implant.implant_emp_reboot_timer, implant_timer, "Early polling must not replace the legacy implant timer.")
	organ.implant_disabled_until = world.time - 1
	implant.implant_disabled_until = world.time - 1
	TEST_ASSERT(organ.is_implant_disabled(), "An elapsed temporary timer must not clear organ EMP shutdown.")
	TEST_ASSERT(implant.is_implant_disabled(), "An elapsed temporary timer must not clear legacy EMP shutdown.")
	organ.apply_organ_damage(10)
	organ.disable_implant(10 MINUTES, "overheat")
	var/temporary_deadline = organ.implant_disabled_until
	organ.implant_emp_reboot_at = world.time - 1
	var/restarted = organ.attempt_implant_emp_reboot()
	if(restarted)
		TEST_ASSERT_EQUAL(organ.implant_emp_reboot_at, 0, "A successful roll must clear EMP shutdown.")
		TEST_ASSERT_NULL(organ.implant_emp_reboot_timer, "A successful roll must stop future attempts.")
	else
		TEST_ASSERT_EQUAL(organ.implant_emp_reboot_at, world.time + 1 MINUTES, "A failed roll must schedule another minute, not restore the organ.")
		TEST_ASSERT(organ.implant_emp_reboot_timer, "A failed roll must keep a pending reboot timer.")
	TEST_ASSERT_EQUAL(organ.damage, 10, "A reboot must not repair physical damage.")
	TEST_ASSERT_EQUAL(organ.implant_disabled_until, temporary_deadline, "A reboot must not clear unrelated temporary shutdown.")
	var/datum/surgery_operation/organ/repair/implant/retune/unit_test/operation = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(operation.test_retune(organ), "A disabled implant must offer surgical retuning.")
	TEST_ASSERT(!organ.is_implant_disabled(), "Successful surgery must immediately retune the organ.")
	TEST_ASSERT_NULL(organ.implant_emp_reboot_timer, "Surgery must cancel the pending reboot.")
	TEST_ASSERT_EQUAL(organ.damage, 10, "Retuning must not repair physical damage.")
	implant.retune_implant()
	TEST_ASSERT(!implant.is_implant_disabled(), "Manual retuning must immediately restart a legacy implant.")
	TEST_ASSERT_NULL(implant.implant_emp_reboot_timer, "Retuning must cancel the legacy implant timer.")
	TEST_ASSERT(!organ.attempt_implant_emp_reboot() && !implant.attempt_implant_emp_reboot(), "Stale callbacks must not schedule attempts after retuning.")

/datum/surgery_operation/organ/repair/implant/retune/unit_test
	abstract_type = /datum/surgery_operation/organ/repair/implant/retune/unit_test

/datum/surgery_operation/organ/repair/implant/retune/unit_test/proc/test_retune(obj/item/organ/organ)
	if(!state_check(organ))
		return FALSE
	on_success(organ)
	return TRUE

/datum/unit_test/cyberpunk_implant_electric_retune/Run()
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/organ/cyberimp/brain/neural_interface/organ = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(organ.Insert(patient), "A neural implant must be insertable for the electric restart test.")
	var/obj/item/implant/implant = allocate(__IMPLIED_TYPE__)
	implant.requires_neural_interface = TRUE
	TEST_ASSERT(implant.implant(patient, silent = TRUE), "A legacy implant must be insertable for the electric restart test.")
	organ.disable_implant(reason = "EMP")
	implant.disable_implant(reason = "EMP")
	TEST_ASSERT(!patient.retune_implants_from_electricity(0), "An absent electrical pulse must not restart implants.")
	TEST_ASSERT(patient.retune_implants_from_electricity(30), "A real electrical pulse must retune EMP-disabled implants.")
	TEST_ASSERT(!organ.is_implant_disabled() && !implant.is_implant_disabled(), "Electricity must immediately clear both kinds of EMP shutdown.")
	TEST_ASSERT_NULL(organ.implant_emp_reboot_timer, "Electricity must cancel the organ reboot timer.")
	TEST_ASSERT_NULL(implant.implant_emp_reboot_timer, "Electricity must cancel the legacy reboot timer.")

/datum/unit_test/cyberpunk_health_report_missing_organs/Run()
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/organ/heart/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	TEST_ASSERT(heart, "The patient must start with a heart.")
	heart.Remove(patient)
	var/advanced_report = healthscan(null, patient, advanced = TRUE, tochat = FALSE)
	TEST_ASSERT(findtext(advanced_report, "Heart: missing."), "An advanced report must flag a missing heart.")
	var/basic_report = healthscan(null, patient, tochat = FALSE)
	TEST_ASSERT(!findtext(basic_report, "Heart: missing."), "A basic report must respect the configured scan depth.")
	TEST_ASSERT(heart.Insert(patient), "The heart must be insertable again.")
	advanced_report = healthscan(null, patient, advanced = TRUE, tochat = FALSE)
	TEST_ASSERT(!findtext(advanced_report, "Heart: missing."), "A fresh report must recognize a restored heart.")

/// Tests organ damage cap.
/// Organ damage should never bypass the cap.
/// Every internal organ is tested.
/datum/unit_test/organ_damage

/datum/unit_test/organ_damage/Run()
	var/mob/living/carbon/human/dummy = allocate(/mob/living/carbon/human/consistent)
	for(var/obj/item/organ/organ_to_test in dummy.organs)
		test_organ(dummy, organ_to_test)

/datum/unit_test/organ_damage/proc/test_organ(mob/living/carbon/human/dummy, obj/item/organ/test_organ)
	var/slot_to_use = test_organ.slot

	// Tests [mob/living/proc/adjust_organ_loss]
	TEST_ASSERT_EQUAL(dummy.adjust_organ_loss(slot_to_use, test_organ.maxHealth * 10), -test_organ.maxHealth, \
		"Mob level \"apply organ damage\" returned the wrong value for [slot_to_use] organ with default arguments.")
	TEST_ASSERT_EQUAL(dummy.get_organ_loss(slot_to_use), test_organ.maxHealth, \
		"Mob level \"apply organ damage\" can exceed the [slot_to_use] organ's damage cap with default arguments.")
	TEST_ASSERT_EQUAL(dummy.get_organ_loss(slot_to_use, required_organ_flag = test_organ.organ_flags), test_organ.maxHealth, \
		"(Testing get_organ_loss() with required_organ_flag = [test_organ.organ_flags]) \
			Mob level \"apply organ damage\" can exceed the [slot_to_use] organ's damage cap with default arguments.")
	dummy.fully_heal(HEAL_ORGANS)

	// Tests [mob/living/proc/set_organ_damage]
	TEST_ASSERT_EQUAL(dummy.set_organ_loss(slot_to_use, test_organ.maxHealth * 10), -test_organ.maxHealth, \
		"Mob level \"set organ damage\" returned the wrong value for [slot_to_use] organ with default arguments.")
	TEST_ASSERT_EQUAL(dummy.get_organ_loss(slot_to_use), test_organ.maxHealth, \
		"Mob level \"set organ damage\" can exceed the [slot_to_use] organ's damage cap with default arguments.")
	dummy.fully_heal(HEAL_ORGANS)

	// Tests [mob/living/proc/adjust_organ_loss] with a large max supplied
	TEST_ASSERT_EQUAL(dummy.adjust_organ_loss(slot_to_use, test_organ.maxHealth * 10, INFINITY), -test_organ.maxHealth, \
		"Mob level \"apply organ damage\" returned the wrong value for [slot_to_use] organ with a large maximum supplied.")
	TEST_ASSERT_EQUAL(dummy.get_organ_loss(slot_to_use), test_organ.maxHealth, \
		"Mob level \"apply organ damage\" can exceed the [slot_to_use] organ's damage cap with a large maximum supplied.")
	TEST_ASSERT_EQUAL(dummy.get_organ_loss(slot_to_use, required_organ_flag = test_organ.organ_flags), test_organ.maxHealth, \
		"(Testing get_organ_loss() with required_organ_flag = [test_organ.organ_flags]) \
			Mob level \"apply organ damage\" can exceed the [slot_to_use] organ's damage cap with a large maximum supplied.")
	dummy.fully_heal(HEAL_ORGANS)

///Allocate a human mob, give 'em a skillchip and a generic trauma, then see if it throws any error when the brain is removed.
/datum/unit_test/chipped_traumatized_brain_removal

/datum/unit_test/chipped_traumatized_brain_removal/Run()
	var/mob/living/carbon/human/dummy/dummy = allocate(__IMPLIED_TYPE__)

	//add the chip and activate it
	var/obj/item/skillchip/basketweaving/chip = new(dummy.loc)
	dummy.implant_skillchip(chip, force = TRUE)
	TEST_ASSERT(chip.holding_brain, "Skillchip couldn't be implanted successfully, 'holding_brain' is null")
	chip.try_activate_skillchip(force = TRUE)
	TEST_ASSERT(chip.active, "Skillchip couldn't be activated")

	//add a trauma
	dummy.gain_trauma_type(BRAIN_TRAUMA_MILD)

	var/obj/item/organ/brain = locate() in dummy.organs
	brain.forceMove(dummy.loc)
	allocated += brain

/datum/unit_test/felinid_ears

/datum/unit_test/felinid_ears/Run()
	var/mob/living/carbon/human/normal_dummy = allocate(/mob/living/carbon/human/consistent)
	normal_dummy.dna.features[FEATURE_EARS] = SPRITE_ACCESSORY_NONE
	normal_dummy.set_species(/datum/species/human/felinid, pref_load = TRUE)
	TEST_ASSERT(!istype(normal_dummy.get_organ_slot(ORGAN_SLOT_EARS), /obj/item/organ/ears/cat), "Felinid with NONE ears set had cat ears on species gain.")
	TEST_ASSERT_NOTNULL(normal_dummy.get_organ_slot(ORGAN_SLOT_EARS), "Felinid with NONE ears set had NO ears on species gain.")

	var/mob/living/carbon/human/anime_dummy = allocate(/mob/living/carbon/human/consistent)
	anime_dummy.set_species(/datum/species/human/felinid, pref_load = TRUE)
	TEST_ASSERT(istype(anime_dummy.get_organ_slot(ORGAN_SLOT_EARS), /obj/item/organ/ears/cat), "Felinid with default ears set did not have cat ears on species gain.")

/datum/unit_test/cp13_chromity_metrics_cybernetic_lungs/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/cyberimp/brain/neural_interface/neural = allocate(/obj/item/organ/cyberimp/brain/neural_interface)
	neural.replace_into(patient)
	TEST_ASSERT(patient.has_neural_implant(), "Test patient should have a functional neural interface.")
	var/list/baseline = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
	var/obj/item/organ/lungs/cybernetic/endurance/lungs = allocate(/obj/item/organ/lungs/cybernetic/endurance)
	lungs.replace_into(patient)
	var/list/metrics = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
	TEST_ASSERT(lungs.is_implant(), "Cybernetic lungs must use the implant API.")
	TEST_ASSERT_EQUAL(metrics["chromityUsed"] - baseline["chromityUsed"], lungs.chromity_overheat, "Installed cybernetic lungs must count toward total chrome.")
	TEST_ASSERT_EQUAL(metrics["overheatFloor"] - baseline["overheatFloor"], lungs.chromity_overheat, "Powered cybernetic lungs must count toward minimum heat.")
	TEST_ASSERT_EQUAL(metrics["overheatLimit"], max(0, metrics["chromityMax"] - metrics["iceChromityPenalty"]), "Displayed heat threshold must account for neural ICE.")
	lungs.set_cp13_implant_power(patient, FALSE)
	metrics = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
	TEST_ASSERT_EQUAL(metrics["chromityUsed"] - baseline["chromityUsed"], lungs.chromity_overheat, "Powering off an implanted organ must retain its installed chrome.")
	TEST_ASSERT_EQUAL(metrics["overheatFloor"], baseline["overheatFloor"], "Powered-off lungs must stop contributing to minimum heat.")

/datum/unit_test/cp13_blood_pressure/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/healthanalyzer/analyzer = allocate(__IMPLIED_TYPE__)
	patient.set_body_position(STANDING_UP)
	patient.handle_oxygenation(2)
	TEST_ASSERT_EQUAL(patient.blood_pressure, 1, "A healthy standing patient should have normal pressure.")

	var/obj/item/organ/heart/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	heart.apply_organ_damage(heart.maxHealth * 0.5)
	patient.stamina = patient.max_stamina * 0.25
	patient.handle_oxygenation(2)
	var/list/standing_reading = analyzer.scan_pressure(patient)
	TEST_ASSERT_EQUAL(standing_reading["value"], 100, "Heart damage and low stamina should not change standing pressure.")
	TEST_ASSERT_EQUAL(standing_reading["baseline"], 100, "The scanner should report 100 percent as the standing baseline.")
	TEST_ASSERT(patient.oxygenation < 100, "Heart damage should still reduce oxygenation.")

	patient.set_blood_volume(BLOOD_VOLUME_SAFE)
	patient.set_body_position(LYING_DOWN)
	patient.handle_oxygenation(2)
	TEST_ASSERT_EQUAL(patient.blood_pressure, 1, "Lying down with sufficient blood should preserve normal pressure.")
	patient.Sleeping(10 SECONDS)
	TEST_ASSERT(patient.IsSleeping(), "The test patient should be asleep.")
	patient.handle_oxygenation(2)
	var/list/sleeping_reading = analyzer.scan_pressure(patient)
	TEST_ASSERT_EQUAL(sleeping_reading["value"], 100, "Sleeping with sufficient blood should preserve normal pressure.")
	TEST_ASSERT_EQUAL(sleeping_reading["baseline"], 100, "The scanner should report normal pressure during sleep with sufficient blood.")

	patient.set_blood_volume(BLOOD_VOLUME_OKAY)
	patient.handle_oxygenation(2)
	var/list/low_blood_reading = analyzer.scan_pressure(patient)
	TEST_ASSERT_EQUAL(low_blood_reading["value"], 98, "Low blood volume should lower pressure during sleep.")
	TEST_ASSERT_EQUAL(low_blood_reading["restingRate"], 1, "The scanner should report the rate per second.")
	patient.handle_oxygenation(10)
	TEST_ASSERT_EQUAL(patient.blood_pressure, 0.9, "Pressure should stop falling at the resting floor.")

	patient.SetSleeping(0)
	patient.set_body_position(STANDING_UP)
	patient.handle_oxygenation(2)
	TEST_ASSERT_EQUAL(patient.blood_pressure, 1, "Standing up should restore normal pressure.")

/datum/unit_test/cp13_bath_immersion/Run()
	var/obj/structure/cyberspace_ice_bath/bath = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/structure/cyberspace_ice_bath/jacuzzi/jacuzzi = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/mob/living/carbon/human/bather = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(bath.max_buckled_mobs, 2, "A standard bath must seat two.")
	TEST_ASSERT_EQUAL(jacuzzi.max_buckled_mobs, 3, "A jacuzzi must seat three.")
	TEST_ASSERT(bath.buckle_mob(bather), "A bather must be able to enter the bath.")
	bath.reagents.add_reagent(/datum/reagent/water, 10)
	var/starting_water = bather.reagents.get_reagent_amount(/datum/reagent/water)
	bath.process(2)
	TEST_ASSERT_EQUAL(bather.reagents.get_reagent_amount(/datum/reagent/water), starting_water, "Fill mode must leave reagents in the bath.")
	bath.click_alt(bather)
	bath.process(2)
	TEST_ASSERT_EQUAL(round(bather.reagents.get_reagent_amount(/datum/reagent/water) - starting_water, 0.1), 0.1, "Absorption should apply 0.1 units in one tick.")
	bather.set_chromity_overheat(bather.get_chromity_overheat_floor() + 10)
	var/starting_heat = bather.chromity_overheat
	bath.cool_occupant(bather)
	TEST_ASSERT_EQUAL(bather.chromity_overheat, starting_heat, "A bath without ice should not cool its occupant.")
	bath.reagents.add_reagent(/datum/reagent/consumable/ice, 5)
	TEST_ASSERT_NOTNULL(bath.cooling_timers?[bather], "Adding ice should start a cooling timer for an immersed bather.")
	bath.cancel_ice_cooling(bather)
	bath.cool_occupant(bather)
	TEST_ASSERT_EQUAL(bather.chromity_overheat, starting_heat - 1, "An ice bath should subtract one point per cooling interval.")
	bath.unbuckle_mob(bather)
	TEST_ASSERT_NULL(bath.cooling_timers?[bather], "Leaving the bath must cancel cooling.")

/datum/unit_test/cp13_chassis_balance/Run()
	if(!cyberpunk_genetics_map())
		return
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/vox = allocate(/mob/living/carbon/human/consistent, start)
	TEST_ASSERT_EQUAL(vox.cp13_vox_reflex_bonus(), 0, "An ordinary human received hive reflexes.")
	vox.set_species(/datum/species/vox, pref_load = TRUE)
	TEST_ASSERT_EQUAL(vox.cp13_vox_reflex_bonus(), 5, "Vox reflexes missing.")
	TEST_ASSERT_EQUAL(vox.cp13_quick_theft_chance(), min(100, vox.get_attribute_value(ATTRIBUTE_DEXTERITY) * 8 + 5), "Quick theft lost the hive bonus.")
	TEST_ASSERT(!vox.can_cyberpunk_dodge_attack(null, PROJECTILE_ATTACK), "Reflexes bypassed the active dodge and perk requirements.")
	var/obj/item/organ/brain/processor = vox.get_organ_slot(ORGAN_SLOT_BRAIN)
	processor.organ_flags |= ORGAN_FAILING
	TEST_ASSERT_EQUAL(vox.cp13_vox_reflex_bonus(), 0, "Failed hive processor still grants reflexes.")
	processor.organ_flags &= ~ORGAN_FAILING

	var/count = 0
	for(var/path in GLOB.stock_part_datums)
		var/datum/stock_part/part = GLOB.stock_part_datums[path]
		if(!part.cp13_unstable)
			continue
		count++
		var/obj/item/stock_parts/physical = part.physical_object_reference
		TEST_ASSERT_EQUAL(part.tier, 2, "Installed [path] is not T2.")
		TEST_ASSERT_EQUAL(physical.get_part_rating(), 2, "Uninstalled [path] is not T2.")
		TEST_ASSERT_EQUAL(GLOB.stock_part_datums_per_object[physical.type], part, "Frame conversion lost the unstable variant of [path].")
	TEST_ASSERT_EQUAL(count, 5, "Unexpected unstable part catalogue.")

	var/obj/machinery/recharger/charger = allocate(__IMPLIED_TYPE__, start)
	var/obj/item/storage/part_replacer/rped = allocate(__IMPLIED_TYPE__, start)
	charger.panel_open = TRUE
	allocate(/obj/item/stock_parts/capacitor/adv/cp13_vox, rped)
	TEST_ASSERT(charger.exchange_parts(vox, rped), "Cannot install unstable capacitor by RPED.")
	TEST_ASSERT_EQUAL(charger.recharge_coeff, 2 * charger.get_cyberpunk_machine_charge_rate_multiplier(), "Machine lost the tier upgrade.")
	var/first_timer = charger.cp13_vox_part_timer
	TEST_ASSERT(first_timer, "Installed capacitor did not start a failure timer.")
	charger.RefreshParts()
	TEST_ASSERT_EQUAL(charger.cp13_vox_part_timer, first_timer, "Refreshing a machine reset its risk timer.")
	allocate(/obj/item/stock_parts/capacitor/super, rped)
	TEST_ASSERT(charger.exchange_parts(vox, rped), "Cannot replace an unstable part.")
	TEST_ASSERT(!charger.cp13_vox_part_timer, "Replacing the last unstable part kept its timer.")
	TEST_ASSERT(locate(/obj/item/stock_parts/capacitor/adv/cp13_vox) in rped, "RPED laundered an unstable part.")
	var/obj/machinery/recharger/other = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	other.panel_open = TRUE
	TEST_ASSERT(other.exchange_parts(vox, rped) && other.cp13_vox_part_timer, "Reinstalling a used capacitor lost its risk.")
	other.deconstruct(TRUE)
	TEST_ASSERT(locate(/obj/item/stock_parts/capacitor/adv/cp13_vox) in run_loc_floor_top_right, "Disassembly returned a stable component.")

	var/mob/living/carbon/human/ipc = allocate(/mob/living/carbon/human/consistent, start)
	ipc.set_species(/datum/species/ipc, pref_load = TRUE)
	var/obj/item/organ/core = ipc.get_organ_slot(ORGAN_SLOT_BRAIN)
	var/obj/item/organ/battery = ipc.get_organ_slot(ORGAN_SLOT_HEART)
	var/obj/item/organ/cyberimp/brain/neural_interface/chip = allocate(__IMPLIED_TYPE__)
	chip.Insert(ipc, special = TRUE, movement_flags = DELETE_IF_REPLACED)
	TEST_ASSERT_EQUAL(chip.owner, ipc, "Failed to install the IPC neural interface.")
	ipc.last_cyberpsychosis_time = world.time - CYBERPSYCHOSIS_COOLDOWN
	ipc.mood = -30
	ipc.process_mood_state(1)
	TEST_ASSERT_EQUAL(ipc.mood, 0, "IPC retained emotional penalties.")
	var/limit = ipc.get_effective_chromity()
	ipc.chromity_overheat = limit + 1
	ipc.cp13_process_chassis_heat(29, limit)
	TEST_ASSERT_EQUAL(ipc.cp13_overload_seconds, 29, "IPC failed before the warning window elapsed.")
	ipc.chromity_overheat = limit
	ipc.cp13_process_chassis_heat(1, limit)
	TEST_ASSERT_EQUAL(ipc.cp13_overload_seconds, 0, "Cooling did not reset the warning.")
	ipc.chromity_overheat = limit + 1
	ipc.cp13_process_chassis_heat(29, limit)
	TEST_ASSERT(!length(ipc.get_missing_limbs()) && chip.owner == ipc, "IPC broke down before 30 continuous seconds.")
	ipc.cp13_process_chassis_heat(1, limit)
	TEST_ASSERT(!ipc.cyberpsychosis_active && !ipc.has_cyberpunk_status_effect("cyberpsychosis"), "IPC started a normal takeover.")
	TEST_ASSERT_EQUAL(length(ipc.get_missing_limbs()), 4, "IPC failed to eject its four limbs.")
	TEST_ASSERT(!QDELETED(chip) && !chip.owner && get_turf(chip), "Interface was not ejected as a recoverable item.")
	TEST_ASSERT(core && battery && core.owner == ipc && battery.owner == ipc && ipc.stat != DEAD, "Breakdown destroyed the recoverable chassis.")
	var/datum/species/ipc/chassis = ipc.dna.species
	TEST_ASSERT(chassis.cyberpunk_ipc_shutdown && !chassis.cyberpunk_ipc_charge, "Breakdown did not power down the chassis.")
	TEST_ASSERT(!vox.cp13_ipc_breakdown(), "The IPC failure applied to a Vox.")
