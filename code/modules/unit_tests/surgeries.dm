/datum/unit_test/amputation/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/circular_saw/saw = allocate(/obj/item/circular_saw)

	TEST_ASSERT_EQUAL(patient.get_missing_limbs().len, 0, "Patient is somehow missing limbs before surgery")

	var/datum/surgery_operation/limb/amputate/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]

	UNLINT(surgery.success(patient.get_bodypart(BODY_ZONE_R_ARM), user, saw, list()))

	TEST_ASSERT_EQUAL(patient.get_missing_limbs().len, 1, "Patient did not lose any limbs")
	TEST_ASSERT_EQUAL(patient.get_missing_limbs()[1], BODY_ZONE_R_ARM, "Patient is missing a limb that isn't the one we operated on")

/datum/unit_test/brain_surgery/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	patient.gain_trauma_type(BRAIN_TRAUMA_MILD, TRAUMA_RESILIENCE_SURGERY)
	patient.set_organ_loss(ORGAN_SLOT_BRAIN, 20)

	TEST_ASSERT(patient.has_trauma_type(), "Patient does not have any traumas, despite being given one")

	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)

	var/datum/surgery_operation/organ/repair/brain/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(surgery.success(patient.get_organ_slot(ORGAN_SLOT_BRAIN), user, hemostat, list()))

	TEST_ASSERT(!patient.has_trauma_type(), "Patient kept their brain trauma after brain surgery")
	TEST_ASSERT(patient.get_organ_loss(ORGAN_SLOT_BRAIN) < 20, "Patient did not heal their brain damage after brain surgery")

	patient.set_organ_loss(ORGAN_SLOT_BRAIN, 40)
	var/brute_loss_before = patient.get_brute_loss()
	UNLINT(surgery.failure(patient.get_organ_slot(ORGAN_SLOT_BRAIN), user, hemostat, list()))

	TEST_ASSERT(patient.get_organ_loss(ORGAN_SLOT_BRAIN) < 40, "An ordinary brain surgery complication should still heal some brain damage.")
	TEST_ASSERT_EQUAL(patient.get_brute_loss(), brute_loss_before, "Reduced brain healing should not also damage the head.")

/datum/unit_test/head_transplant/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)

	var/mob/living/carbon/human/alice = allocate(/mob/living/carbon/human/consistent)
	alice.fully_replace_character_name(null, "Alice")
	alice.set_haircolor(COLOR_LIGHT_PINK, update = FALSE)
	alice.set_hairstyle("Very Long Hair", update = FALSE)
	alice.set_facial_haircolor(COLOR_LIGHT_PINK, update = FALSE)
	alice.set_facial_hairstyle("Shaved", update = TRUE)

	var/mob/living/carbon/human/bob = allocate(/mob/living/carbon/human/consistent)
	bob.fully_replace_character_name(null, "Bob")
	bob.set_haircolor(COLOR_LIGHT_BROWN, update = FALSE)
	bob.set_hairstyle("Short Hair", update = FALSE)
	bob.set_facial_haircolor(COLOR_LIGHT_BROWN, update = FALSE)
	bob.set_facial_hairstyle("Beard (Full)", update = TRUE)

	var/obj/item/bodypart/head/alices_head = alice.get_bodypart(BODY_ZONE_HEAD)
	alices_head.drop_limb()

	var/obj/item/bodypart/head/bobs_head = bob.get_bodypart(BODY_ZONE_HEAD)
	bobs_head.drop_limb()

	TEST_ASSERT_EQUAL(alice.get_bodypart(BODY_ZONE_HEAD), null, "Alice still has a head after dismemberment")
	TEST_ASSERT_EQUAL(alice.get_visible_name(), alice.get_incognito_description(), "Dismemberment must replace the visible name with Alice's incognito description.")

	TEST_ASSERT_EQUAL(bobs_head.real_name, "Bob", "Bob's head does not remember that it is from Bob")

	// Put Bob's head onto Alice's body
	var/datum/surgery_operation/limb/prosthetic_replacement/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	user.put_in_active_hand(bobs_head)
	UNLINT(surgery.success(alice.get_bodypart(BODY_ZONE_HEAD, TRUE), user, bobs_head, list()))

	TEST_ASSERT(!isnull(alice.get_bodypart(BODY_ZONE_HEAD)), "Alice has no head after prosthetic replacement")
	TEST_ASSERT_EQUAL(alice.get_visible_name(), "Bob", "Bob's head was transplanted onto Alice's body, but their name is not Bob")
	TEST_ASSERT_EQUAL(alice.hairstyle, "Short Hair", "Bob's head was transplanted onto Alice's body, but their hairstyle is not Short Hair")
	TEST_ASSERT_EQUAL(alice.hair_color, COLOR_LIGHT_BROWN, "Bob's head was transplanted onto Alice's body, but their hair color is not COLOR_LIGHT_BROWN")
	TEST_ASSERT_EQUAL(alice.facial_hairstyle, "Beard (Full)", "Bob's head was transplanted onto Alice's body, but their facial hairstyle is not Beard (Full)")
	TEST_ASSERT_EQUAL(alice.facial_hair_color, COLOR_LIGHT_BROWN, "Bob's head was transplanted onto Alice's body, but their facial hair color is not COLOR_LIGHT_BROWN")

/// Covers the timed availability check and the slot selected on successful insertion.
/datum/unit_test/cp13_surgical_implant_zones/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	var/datum/surgery_operation/limb/organ_manipulation/internal/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]

	var/obj/item/bodypart/head = patient.get_bodypart(BODY_ZONE_HEAD)
	head.add_surgical_state(SURGERY_SKIN_OPEN | SURGERY_ORGANS_CUT)
	var/obj/item/organ/cyberimp/utility/skull/subdermal_armor/armor = allocate(/obj/item/organ/cyberimp/utility/skull/subdermal_armor)
	TEST_ASSERT(surgeon.put_in_active_hand(armor), "Surgeon could not hold the armor")
	var/list/neck_operation = list(OPERATION_TARGET_ZONE = BODY_ZONE_PRECISE_NECK, OPERATION_ACTION = "insert")
	TEST_ASSERT(UNLINT(surgery.operate_check(patient, head, surgeon, armor, neck_operation)), "Selecting the neck did not let the armor operation continue")
	var/list/head_operation = list(OPERATION_TARGET_ZONE = BODY_ZONE_HEAD, OPERATION_ACTION = "insert")
	TEST_ASSERT(!UNLINT(surgery.operate_check(patient, head, surgeon, armor, head_operation)), "Selecting the head also allowed the neck implant")
	UNLINT(surgery.success(head, surgeon, armor, neck_operation))
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_NECK_AUG), armor, "The operation did not install armor into the neck slot")

	var/obj/item/bodypart/left_arm = patient.get_bodypart(BODY_ZONE_L_ARM)
	left_arm.add_surgical_state(SURGERY_SKIN_OPEN | SURGERY_ORGANS_CUT)
	var/obj/item/organ/cyberimp/arm/strongarm/augment = allocate(/obj/item/organ/cyberimp/arm/strongarm)
	TEST_ASSERT(surgeon.put_in_active_hand(augment), "Surgeon could not hold the arm implant")
	var/list/arm_operation = list(OPERATION_TARGET_ZONE = BODY_ZONE_L_ARM, OPERATION_ACTION = "insert")
	TEST_ASSERT(UNLINT(surgery.operate_check(patient, left_arm, surgeon, augment, arm_operation)), "The left arm rejected a two-sided implant")
	UNLINT(surgery.success(left_arm, surgeon, augment, arm_operation))
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_LEFT_ARM_AUG), augment, "The implant did not switch to the left arm slot")
	TEST_ASSERT_EQUAL(augment.bodypart_owner, left_arm, "The implant attached to the wrong limb")

/// Reinforcements consume a donor, stay with the original limb, and stop working after detachment.
/datum/unit_test/cp13_bodypart_augmentation/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	surgeon.mind_initialize()
	patient.set_body_position(LYING_DOWN)
	var/obj/item/bodypart/leg = patient.get_bodypart(BODY_ZONE_L_LEG)
	var/original_hp = leg.max_damage
	var/augmented_hp = original_hp + round(original_hp * 0.2, DAMAGE_PRECISION)
	leg.add_surgical_state(SURGERY_SKIN_OPEN)
	var/obj/item/bodypart/leg/left/robot/donor = allocate(/obj/item/bodypart/leg/left/robot)
	var/obj/item/bodypart/leg/right/robot/wrong_donor = allocate(/obj/item/bodypart/leg/right/robot)
	var/datum/surgery_operation/limb/augment_bodypart/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]

	TEST_ASSERT(!surgery.check_availability(patient, leg, surgeon, donor, BODY_ZONE_L_LEG), "An untrained surgeon could augment a limb")
	TEST_ASSERT(surgeon.set_character_skill_level(SKILL_SURGERY, PROFESSIONAL_SKILL_MAX_LEVEL, free = TRUE), "Could not train the test surgeon")
	TEST_ASSERT(!surgery.check_availability(patient, leg, surgeon, wrong_donor, BODY_ZONE_L_LEG), "A donor part for the wrong side was accepted")
	TEST_ASSERT(surgery.check_availability(patient, leg, surgeon, donor, BODY_ZONE_L_LEG), "The matching donor was rejected")
	TEST_ASSERT(surgeon.put_in_active_hand(donor), "Surgeon could not hold the donor")
	UNLINT(surgery.success(leg, surgeon, donor, list(OPERATION_TARGET_ZONE = BODY_ZONE_L_LEG)))
	TEST_ASSERT(QDELETED(donor), "A successful augmentation did not consume its donor")
	TEST_ASSERT_EQUAL(patient.get_bodypart(BODY_ZONE_L_LEG), leg, "Augmentation replaced the original limb")
	TEST_ASSERT_EQUAL(leg.max_damage, augmented_hp, "The original limb did not get exactly 20% more durability")

	var/obj/item/bodypart/leg/left/robot/repair_donor = allocate(/obj/item/bodypart/leg/left/robot)
	TEST_ASSERT(!surgery.check_availability(patient, leg, surgeon, repair_donor, BODY_ZONE_L_LEG), "A second augmentation was allowed to stack")
	leg.drop_limb()
	TEST_ASSERT_NULL(surgery.get_operation_target(patient, BODY_ZONE_L_LEG), "Surgery could augment a stump")
	TEST_ASSERT_EQUAL(leg.max_damage, original_hp, "Detachment did not disable the reinforcement")
	TEST_ASSERT(leg.cyberpunk_augmentation_damaged, "Detachment did not mark the reinforcement as damaged")
	TEST_ASSERT(leg.try_attach_limb(patient), "Could not put the detached limb back")
	leg.add_surgical_state(SURGERY_SKIN_OPEN)
	TEST_ASSERT_EQUAL(leg.max_damage, original_hp, "Reattaching the limb restored the reinforcement without repair")
	TEST_ASSERT(surgery.check_availability(patient, leg, surgeon, repair_donor, BODY_ZONE_L_LEG), "Could not re-augment the reattached limb")
	TEST_ASSERT(surgeon.put_in_active_hand(repair_donor), "Surgeon could not hold the repair donor")
	UNLINT(surgery.success(leg, surgeon, repair_donor, list(OPERATION_TARGET_ZONE = BODY_ZONE_L_LEG)))
	TEST_ASSERT(QDELETED(repair_donor), "Repair did not consume the replacement donor")
	TEST_ASSERT_EQUAL(leg.max_damage, augmented_hp, "Repair did not restore exactly the original bonus")
	TEST_ASSERT(!leg.cyberpunk_augmentation_damaged, "Repair left the augmentation damaged")

	var/obj/item/bodypart/chest/old_chest = patient.get_bodypart(BODY_ZONE_CHEST)
	var/obj/item/bodypart/chest/robot/new_chest = allocate(/obj/item/bodypart/chest/robot/ipc/prosthesis)
	var/datum/surgery_operation/limb/replace_limb/install_torso = GLOB.operations.operations_by_typepath[/datum/surgery_operation/limb/replace_limb]
	old_chest.add_surgical_state(SURGERY_SKIN_OPEN)
	TEST_ASSERT(install_torso.check_availability(patient, old_chest, surgeon, new_chest, BODY_ZONE_CHEST), "Torso installation was unavailable")
	TEST_ASSERT(surgeon.put_in_active_hand(new_chest), "Surgeon could not hold the replacement torso")
	UNLINT(install_torso.success(old_chest, surgeon, new_chest, list(OPERATION_TARGET_ZONE = BODY_ZONE_CHEST)))
	TEST_ASSERT_EQUAL(patient.get_bodypart(BODY_ZONE_CHEST), new_chest, "Torso installation did not attach the new torso")

	new_chest.add_surgical_state(SURGERY_SKIN_OPEN)
	var/obj/item/bodypart/chest/robot/chest_donor = allocate(/obj/item/bodypart/chest/robot)
	TEST_ASSERT(surgery.check_availability(patient, new_chest, surgeon, chest_donor, BODY_ZONE_CHEST), "A robotic torso could not be augmented")
	TEST_ASSERT(surgeon.put_in_active_hand(chest_donor), "Surgeon could not hold the torso donor")
	var/chest_hp = new_chest.max_damage
	UNLINT(surgery.success(new_chest, surgeon, chest_donor, list(OPERATION_TARGET_ZONE = BODY_ZONE_CHEST)))
	TEST_ASSERT(QDELETED(chest_donor), "Augmentation did not consume the torso donor")
	TEST_ASSERT_EQUAL(patient.get_bodypart(BODY_ZONE_CHEST), new_chest, "Augmentation replaced the installed torso")
	TEST_ASSERT_EQUAL(new_chest.max_damage, chest_hp + round(chest_hp * 0.2, DAMAGE_PRECISION), "Robotic torso did not get exactly 20% more durability")

/datum/unit_test/cp13_morpheus_head_installation/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	var/obj/item/organ/brain = patient.get_organ_slot(ORGAN_SLOT_BRAIN)
	var/obj/item/bodypart/old_head = patient.get_bodypart(BODY_ZONE_HEAD)
	var/obj/item/bodypart/head/robot/new_head = allocate(/obj/item/bodypart/head/robot/ipc/prosthesis)
	var/obj/item/bodypart/chest/robot/torso = allocate(/obj/item/bodypart/chest/robot/ipc/prosthesis)
	var/datum/surgery_operation/limb/replace_limb/head/installation = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	old_head.add_surgical_state(SURGERY_SKIN_OPEN)
	TEST_ASSERT(!installation.check_availability(patient, old_head, surgeon, torso, BODY_ZONE_HEAD), "A torso was accepted by the head installation")
	TEST_ASSERT(installation.check_availability(patient, old_head, surgeon, new_head, BODY_ZONE_HEAD), "Morpheus head installation was unavailable")
	TEST_ASSERT(surgeon.put_in_active_hand(new_head), "Surgeon could not hold the replacement head")
	UNLINT(installation.success(old_head, surgeon, new_head, list(OPERATION_TARGET_ZONE = BODY_ZONE_HEAD)))
	TEST_ASSERT_EQUAL(patient.get_bodypart(BODY_ZONE_HEAD), new_head, "Head installation did not attach the new head")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_BRAIN), brain, "Head installation removed the original brain")
	TEST_ASSERT_EQUAL(brain.bodypart_owner, new_head, "Head installation did not move the brain into the new head")

/datum/unit_test/multiple_surgeries/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent/slow)
	ADD_TRAIT(user, TRAIT_HIPPOCRATIC_OATH, TRAIT_SOURCE_UNIT_TESTS)

	var/mob/living/carbon/human/patient_zero = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/patient_one = allocate(/mob/living/carbon/human/consistent)

	patient_zero.set_body_position(LYING_DOWN)
	patient_one.set_body_position(LYING_DOWN)

	ADD_TRAIT(patient_zero, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(patient_one, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/obj/item/bodypart/chest/patient_zero_chest = patient_zero.get_bodypart(BODY_ZONE_CHEST)
	var/obj/item/bodypart/chest/patient_one_chest = patient_one.get_bodypart(BODY_ZONE_CHEST)

	ADD_TRAIT(patient_zero_chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(patient_one_chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	user.put_in_active_hand(scalpel)

	ASYNC
		user.perform_surgery(patient_zero, scalpel)

	TEST_ASSERT(DOING_INTERACTION(user, patient_zero), "User is not performing surgery on patient zero as expected")

	ASYNC
		user.perform_surgery(patient_one, scalpel)

	TEST_ASSERT(DOING_INTERACTION(user, patient_one), "User is not able to perform surgery on two patients at once despite having the Hippocratic Oath trait")

// Ensures that the tend wounds surgery can be started
/datum/unit_test/start_tend_wounds

/datum/unit_test/start_tend_wounds/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)

	patient.set_body_position(LYING_DOWN)

	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/chest/patient_chest = patient.get_bodypart(BODY_ZONE_CHEST)
	ADD_TRAIT(patient_chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/datum/surgery_operation/basic/tend_wounds/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	TEST_ASSERT(!surgery.check_availability(patient, patient, user, hemostat, BODY_ZONE_CHEST), "Tend wounds surgery was available on an undamaged, unoperated patient")

	patient.take_overall_damage(10, 10)
	TEST_ASSERT(!surgery.check_availability(patient, patient, user, hemostat, BODY_ZONE_CHEST), "Tend wounds surgery was available on a damaged but unoperated patient")

	patient_chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_VESSELS_CLAMPED)
	TEST_ASSERT(surgery.check_availability(patient, patient, user, hemostat, BODY_ZONE_CHEST), "Tend wounds surgery was not available on a damaged, operated patient")

/datum/unit_test/tend_wounds/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	patient.take_overall_damage(100, 100)

	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)

	// Test that tending wounds actually lowers damage
	var/datum/surgery_operation/basic/tend_wounds/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(surgery.success(patient, user, hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))
	TEST_ASSERT(patient.get_brute_loss() < 100, "Tending brute wounds didn't lower brute damage ([patient.get_brute_loss()])")

	// Test that wearing clothing lowers heal amount
	var/mob/living/carbon/human/naked_patient = allocate(/mob/living/carbon/human/consistent)
	naked_patient.take_overall_damage(100)

	var/mob/living/carbon/human/clothed_patient = allocate(/mob/living/carbon/human/consistent)
	clothed_patient.equipOutfit(/datum/outfit/job/doctor, TRUE)
	clothed_patient.take_overall_damage(100)

	UNLINT(surgery.success(naked_patient, user, hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))
	UNLINT(surgery.success(clothed_patient, user, hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))

	TEST_ASSERT(naked_patient.get_brute_loss() < clothed_patient.get_brute_loss(), "Naked patient did not heal more from wounds tending than a clothed patient")

/// Tests items-as-prosthetic-limbs can apply
/datum/unit_test/prosthetic_item

/datum/unit_test/prosthetic_item/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/claymore/sword = allocate(/obj/item/claymore)

	patient.make_item_prosthetic(sword)

	TEST_ASSERT(HAS_TRAIT_FROM(sword, TRAIT_NODROP, HAND_REPLACEMENT_TRAIT), "Prosthetic item attachment failed! Item does not have the nodrop trait")

/// Specifically checks the chainsaw nullrod
/datum/unit_test/prosthetic_item/nullrod

/datum/unit_test/prosthetic_item/nullrod/Run()
	var/mob/living/carbon/human/picker = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/nullrod/chainsaw/nullrod = allocate(/obj/item/nullrod/chainsaw)

	nullrod.on_selected(null, null, picker)

	TEST_ASSERT(HAS_TRAIT_FROM(nullrod, TRAIT_NODROP, HAND_REPLACEMENT_TRAIT), "Chainsaw nullrod item attachment failed! Item does not have the nodrop trait")

/// Checks all operations have a name and description
/datum/unit_test/verify_surgery_setup

/datum/unit_test/verify_surgery_setup/Run()
	for(var/datum/surgery_operation/operation as anything in GLOB.operations.get_instances_from(subtypesof(/datum/surgery_operation), filter_replaced = FALSE))
		if (isnull(operation.name))
			TEST_FAIL("Surgery operation [operation.type] has no name set")
		if (isnull(operation.desc))
			TEST_FAIL("Surgery operation [operation.type] has no description set")

/// Checks replaced surgeries are filtered out correctly
/datum/unit_test/verify_surgery_replacements

/datum/unit_test/verify_surgery_replacements/Run()
	for(var/datum/surgery_operation/operation as anything in GLOB.operations.get_instances_from(subtypesof(/datum/surgery_operation), filter_replaced = TRUE))
		if(!operation.replaced_by || operation.replaced_by.type == operation.type)
			continue
		TEST_FAIL("Surgery operation [operation.type] is marked as replaced by [operation.replaced_by.type], \
			but the operation was not correctly filtered by get_instances.")

/// Tests that make incision shows up when expected
/datum/unit_test/incision_check

/datum/unit_test/incision_check/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	var/list/operations

	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	surgeon.put_in_active_hand(scalpel)
	operations = surgeon.get_available_operations(patient, scalpel, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(length(operations), 0, "Surgery operations were available on a standing patient")

	patient.set_body_position(LYING_DOWN)
	operations = surgeon.get_available_operations(patient, scalpel, BODY_ZONE_CHEST)
	if(length(operations) > 1)
		TEST_FAIL("More operations than expected were available on the patient")
		return

	if(length(operations) == 1)
		var/list/found_operation_data = operations[operations[1]]
		var/datum/surgery_operation/operation = found_operation_data[1]
		var/atom/movable/operating_on = found_operation_data[2]
		TEST_ASSERT_EQUAL(operation.type, /datum/surgery_operation/limb/incise_skin, "The available surgery operation was not \"make incision\"")
		TEST_ASSERT_EQUAL(operating_on, patient.get_bodypart(BODY_ZONE_CHEST), "The available surgery operation was not on the chest bodypart")
		return

	TEST_ASSERT_EQUAL(patient.body_position, LYING_DOWN, "Patient is not lying down as expected")

	var/datum/surgery_operation/incise_operation = GLOB.operations.operations_by_typepath[/datum/surgery_operation/limb/incise_skin]
	var/atom/movable/operate_on = incise_operation.get_operation_target(patient, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(operate_on, patient.get_bodypart(BODY_ZONE_CHEST), "Incise skin operation did not return the chest bodypart as a valid operation target")

	if(incise_operation.check_availability(patient, operate_on, surgeon, scalpel, BODY_ZONE_CHEST))
		TEST_FAIL("Make incision operation was not found among available operations despite being available")
	else
		TEST_FAIL("Make incision operation was not available when it should have been")

/// Checks is_location_accessible works as intended
/datum/unit_test/location_accessibility

/datum/unit_test/location_accessibility/Run()
	var/mob/living/carbon/human/test_mob = allocate(/mob/living/carbon/human/consistent)

	test_mob.equipOutfit(/datum/outfit/job/assistant/consistent)
	TEST_ASSERT(!test_mob.is_location_accessible(BODY_ZONE_CHEST), "Chest should be inaccessible when wearing a jumpsuit")

	var/obj/item/clothing/under/jumpsuit = test_mob.get_item_by_slot(ITEM_SLOT_ICLOTHING)
	jumpsuit.adjust_to_alt()
	TEST_ASSERT(test_mob.is_location_accessible(BODY_ZONE_CHEST), "Chest should be accessible after rolling jumpsuit down")
	jumpsuit.adjust_to_alt()

	jumpsuit.flags_cover |= ALLOW_SURGERY_THROUGH
	TEST_ASSERT(test_mob.is_location_accessible(BODY_ZONE_CHEST), "Chest should be accessible if it has the ALLOW_SURGERY_THROUGH flag")

/// Tests surgeries which just modify basic surgical states
/datum/unit_test/state_surgeries

/datum/unit_test/state_surgeries/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/retractor/retractor = allocate(/obj/item/retractor)
	var/obj/item/circular_saw/saw = allocate(/obj/item/circular_saw)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)
	var/obj/item/cautery/cautery = allocate(/obj/item/cautery)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)

	var/datum/surgery_operation/limb/incise_skin/isurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(isurgery.success(chest, surgeon, scalpel, list()))

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Making an incision did not apply the skin cut surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Making an incision did not apply the vessels unclamped surgical state")

	var/datum/surgery_operation/limb/retract_skin/rsurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(rsurgery.success(chest, surgeon, retractor, list()))

	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Retracting skin did not remove the skin cut surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Retracting skin did not apply the skin open surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Retracting skin removed the vessels unclamped surgical state unexpectedly")

	var/datum/surgery_operation/limb/clamp_bleeders/csurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(csurgery.success(chest, surgeon, hemostat, list()))

	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Clamping bleeders did not remove the vessels unclamped surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_CLAMPED), "Clamping bleeders did not apply the vessels clamped surgical state")

	var/datum/surgery_operation/limb/saw_bones/ssurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(ssurgery.success(chest, surgeon, saw, list()))

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_SAWED), "Sawing bones did not apply the bone sawed surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_CLAMPED), "Sawing bones removed the vessels clamped surgical state unexpectedly")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Sawing bones removed the skin open surgical state unexpectedly")

	var/datum/surgery_operation/limb/incise_organs/osurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(osurgery.success(chest, surgeon, scalpel, list()))

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_ORGANS_CUT), "Incising organs did not apply the organs incision surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_SAWED), "Incising organs removed the bone sawed surgical state unexpectedly")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_CLAMPED), "Incising organs removed the vessels clamped surgical state unexpectedly")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Incising organs removed the skin open surgical state unexpectedly")

	var/datum/surgery_operation/limb/close_skin/msurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(msurgery.success(chest, surgeon, cautery, list()))

	TEST_ASSERT(!LIMB_HAS_ANY_SURGERY_STATE(chest, ALL), "Closing surgery did not remove all surgical states applied during surgery")

/// Checks wounds apply surgical state and remove surgical state when healed
/datum/unit_test/wound_state

/datum/unit_test/wound_state/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)

	var/datum/wound/slash/flesh/severe/wound = new()
	wound.surgery_states = SURGERY_SKIN_CUT | SURGERY_VESSELS_UNCLAMPED
	wound.apply_wound(chest)

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT|SURGERY_VESSELS_UNCLAMPED), "Wound did not apply correct surgery states to limb")

	qdel(wound)

	TEST_ASSERT(!LIMB_HAS_ANY_SURGERY_STATE(chest, SURGERY_SKIN_CUT|SURGERY_VESSELS_UNCLAMPED), "Wound did not remove surgery states from limb upon healing")

/// Checks surgical states applied by surgery while wounded don't get removed when the wound heals
/datum/unit_test/wound_state_with_surgery

/datum/unit_test/wound_state_with_surgery/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)

	var/datum/wound/slash/flesh/severe/wound = new()
	wound.surgery_states = SURGERY_SKIN_CUT | SURGERY_VESSELS_UNCLAMPED | SURGERY_BONE_DRILLED
	wound.apply_wound(chest)

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT|SURGERY_VESSELS_UNCLAMPED|SURGERY_BONE_DRILLED), "Wound did not apply correct surgery states to limb")

	var/datum/surgery_operation/limb/retract_skin/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/retractor/retractor = allocate(/obj/item/retractor)

	UNLINT(surgery.success(chest, surgeon, retractor, list()))

	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Surgical state for skin cut was not removed after surgery opened the cut")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Surgical state for skin open was not applied after surgery opened the cut")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Surgical state for unclamped vessels was incorrectly removed by surgery that only opened the skin")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_DRILLED), "Surgical state for bone drilled was incorrectly removed by surgery that only opened the skin")

	qdel(wound)

	TEST_ASSERT(!LIMB_HAS_ANY_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Surgical state for skin cut was somehow re-applied upon wound healing")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Surgical state for skin open was incorrectly removed upon wound healing")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Surgical state for unclamped vessels was incorrectly removed upon wound healing")
	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_DRILLED), "Surgical state for bone drilled was not correctly removed upon wound healing")

/datum/unit_test/cp13_surgery_field_gestures/Run()
	var/list/anchor = cp13_surgery_anchor(BODY_ZONE_CHEST)
	for(var/shape in list("line", "spread", "loop", "saw", "drill"))
		var/list/guide = cp13_surgery_points(shape, anchor)
		TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(guide, guide, 22, shape == "loop"), 1, "The [shape] guide didn't score full accuracy")
		TEST_ASSERT_NULL(cp13_score_surgery_stroke(guide.Copy(1, 3), guide, 48, shape == "loop"), "A short [shape] was accepted")
		var/list/backwards = list()
		for(var/index in length(guide) to 1 step -1)
			backwards += list(guide[index])
		TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(backwards, guide, 22, shape == "loop"), 1, "The [shape] was incorrectly restricted to one direction")

	var/list/incision = cp13_surgery_points("line", anchor)
	var/novice_tolerance = cp13_surgery_tolerance(0, SURGERY_STEP_SEVERITY_BASIC)
	var/expert_tolerance = cp13_surgery_tolerance(5, SURGERY_STEP_SEVERITY_BASIC)
	var/list/offset_stroke = list()
	for(var/list/point as anything in incision)
		offset_stroke += list(list(point[1] + 14, point[2]))
	TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(offset_stroke, incision, novice_tolerance), 0, "A novice accepted a stroke outside the narrower guide")
	TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(offset_stroke, incision, expert_tolerance), 1, "An expert penalized a stroke within the wider guide")
	TEST_ASSERT(cp13_surgery_tolerance(0, SURGERY_STEP_SEVERITY_RARE) < novice_tolerance, "A more complex step did not narrow the guide")
	var/list/tight_offset = list()
	for(var/list/point as anything in incision)
		tight_offset += list(list(point[1] + 6, point[2]))
	TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(tight_offset, incision, cp13_surgery_tolerance(0, SURGERY_STEP_SEVERITY_RARE)), 0, "A novice got full credit outside a rare guide")
	TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(tight_offset, incision, cp13_surgery_tolerance(5, SURGERY_STEP_SEVERITY_RARE)), 1, "An expert was penalized for the same rare gesture")
	TEST_ASSERT_EQUAL(cp13_surgery_gesture_risk(1, 0, SURGERY_STEP_SEVERITY_BASIC), 0, "A perfect basic gesture added a skill penalty")
	TEST_ASSERT_EQUAL(cp13_surgery_gesture_risk(1, 0, SURGERY_STEP_SEVERITY_ADVANCED), 12, "A novice had no meaningful risk on an advanced step")
	TEST_ASSERT_EQUAL(cp13_surgery_gesture_risk(1, 0, SURGERY_STEP_SEVERITY_RARE), 28, "A novice had no meaningful risk on a rare step")
	TEST_ASSERT_EQUAL(cp13_surgery_gesture_risk(1, 5, SURGERY_STEP_SEVERITY_RARE), 0, "An expert still faced the untrained risk on a perfect rare step")
	TEST_ASSERT(abs(cp13_surgery_gesture_risk(0.9, 0, SURGERY_STEP_SEVERITY_BASIC) - 50) <= 0.11, "Ten percent deviation was not halfway to guaranteed failure")
	TEST_ASSERT(abs(cp13_surgery_gesture_risk(0.9, 0, SURGERY_STEP_SEVERITY_ADVANCED) - 56) <= 0.11, "Deviation was not scaled from the advanced untrained risk")
	var/list/expected_multipliers = list(5, 4.2, 3.4, 2.6, 1.8, 1)
	for(var/skill in 0 to PROFESSIONAL_SKILL_MAX_LEVEL)
		TEST_ASSERT(abs(cp13_surgery_error_multiplier(skill) - expected_multipliers[skill + 1]) < 0.001, "The surgery error multiplier was wrong at skill [skill]")
	TEST_ASSERT(abs(cp13_surgery_gesture_risk(0.8, 3, SURGERY_STEP_SEVERITY_ADVANCED) - 52) <= 0.11, "A trained surgeon inherited the novice penalty")
	for(var/severity in list(SURGERY_STEP_SEVERITY_BASIC, SURGERY_STEP_SEVERITY_ADVANCED, SURGERY_STEP_SEVERITY_RARE))
		TEST_ASSERT(cp13_surgery_gesture_risk(0.801, 0, severity) < 100, "A gesture above the novice cutoff failed by rounding")
		TEST_ASSERT_EQUAL(cp13_surgery_gesture_risk(0.8, 0, severity), 100, "A novice did not fail at twenty percent deviation")
		TEST_ASSERT(abs(cp13_surgery_gesture_risk(0.8, 5, severity) - 20) <= 0.11, "An expert did not receive the unscaled deviation")
		TEST_ASSERT_EQUAL(cp13_surgery_gesture_risk(0, 5, severity), 100, "An expert was allowed to complete a wholly inaccurate gesture")

	var/list/detour = incision.Copy()
	detour.Insert(5, list(list(anchor[1] + 52, anchor[2])))
	var/score = cp13_score_surgery_stroke(detour, incision, 22)
	TEST_ASSERT(isnum(score) && score > 0 && score < 1, "A complete stroke with a detour received no penalty")
	TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(detour, incision, 56), 1, "Extra tolerance didn't help the same gesture")
	TEST_ASSERT_NULL(cp13_score_surgery_stroke(list(list(-1, 0), list(0, 0)), incision, 22), "A point outside the field was accepted")
	TEST_ASSERT_NULL(cp13_score_surgery_stroke(list(list("500", 400), list(500, 500)), incision, 22), "A text coordinate was accepted")
	var/list/ring = cp13_surgery_points("loop", anchor)
	TEST_ASSERT_NULL(cp13_score_surgery_stroke(ring.Copy(1, 9), ring, 48, TRUE), "An open loop was accepted")
	TEST_ASSERT_NULL(cp13_score_surgery_stroke(list(ring[1], ring[7], ring[1]), ring, 48, TRUE), "A chord was accepted as a loop")

/datum/tgui/cp13_surgery_field_test
	var/list/received_data

/datum/tgui/cp13_surgery_field_test/send_update(custom_data, force)
	received_data = src_object.ui_data(user)

/datum/unit_test/cp13_surgery_field_operation/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS, TRAIT_SOURCE_UNIT_TESTS)
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)
	TEST_ASSERT(session.can_operate(surgeon), "The ready patient was excluded from the operating field")
	var/list/snapshot = session.ui_data(surgeon)
	var/list/anchor = snapshot["anchor"]
	TEST_ASSERT_EQUAL(anchor[1], 500, "The chest target was not centered on the scanner anatomy")
	TEST_ASSERT_EQUAL(anchor[2], 272, "The chest target was not positioned on the scanner anatomy")
	TEST_ASSERT(get_asset_datum(/datum/asset/simple/cp13_medical_scanner) in session.ui_assets(surgeon), "The surgery field did not send the scanner anatomy asset")

	var/list/tool_types = list(/obj/item/scalpel, /obj/item/retractor, /obj/item/hemostat)
	var/list/shapes = list("line", "spread", "loop")
	var/list/expected_states = list(SURGERY_SKIN_CUT, SURGERY_SKIN_OPEN, SURGERY_VESSELS_CLAMPED)
	var/list/state_fields = list("skinCut", "skinOpen", "clamped")
	var/datum/tgui/cp13_surgery_field_test/test_ui = allocate(/datum/tgui/cp13_surgery_field_test, surgeon, session, "CyberpunkSurgeryField")
	var/obj/item/previous_tool
	for(var/index in 1 to length(tool_types))
		var/obj/item/tool = allocate(tool_types[index])
		if(previous_tool)
			TEST_ASSERT(surgeon.put_in_inactive_hand(tool), "Failed to equip the [tool] in the other hand")
			TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), previous_tool, "Equipping the [tool] prematurely changed the active hand")
			TEST_ASSERT(surgeon.swap_hand(surgeon.get_held_index_of_item(tool)), "Failed to switch the active hand to the [tool]")
			TEST_ASSERT(surgeon.dropItemToGround(previous_tool), "Failed to free the previous hand")
		else
			TEST_ASSERT(surgeon.put_in_active_hand(tool), "Failed to equip the [tool]")
		previous_tool = tool
		TEST_ASSERT(session.ui_interact(surgeon, test_ui), "The open window did not update after switching to [tool]")
		TEST_ASSERT_EQUAL(test_ui.received_data["activeTool"], tool.name, "The window still showed the previous tool")
		var/list/visible_guide = test_ui.received_data["guide"]
		TEST_ASSERT_EQUAL(visible_guide?["shape"], shapes[index], "The open window did not update its gesture for [tool]")
		var/list/points = session.guide["points"]
		var/current_revision = session.revision
		session.submit_stroke(current_revision - 1, points)
		TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, expected_states[index]), "A stale gesture advanced the operation")
		session.submit_stroke(current_revision, points.Copy(1, 3))
		TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, expected_states[index]), "An incomplete gesture advanced the operation")
		if(index == 1)
			var/list/missed_cut = list()
			for(var/list/point as anything in points)
				missed_cut += list(list(point[1] + 14, point[2]))
			session.submit_stroke(session.revision, missed_cut)
			TEST_ASSERT_EQUAL(session.penalty, 100, "A complete gesture outside the corridor did not reach guaranteed failure")
			TEST_ASSERT_EQUAL(session.feedback, "Этап провален.", "The guaranteed gesture failure only caused a normal complication")
			TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "A failed gesture still advanced the incision")
		session.submit_stroke(session.revision, points)
		TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, expected_states[index]), "The [tool] gesture didn't advance the operation")
		TEST_ASSERT_EQUAL(session.accuracy, 100, "The [tool] gesture did not report full accuracy")
		TEST_ASSERT_EQUAL(session.penalty, 0, "The [tool] gesture added risk at full accuracy")
		TEST_ASSERT(session.ui_interact(surgeon, test_ui), "The open window did not update after surgery")
		TEST_ASSERT(test_ui.received_data[state_fields[index]], "The open window still showed the previous surgical state")
		if(index == 1)
			TEST_ASSERT(!length(test_ui.received_data["steps"]), "The scalpel still offered a chest step after cutting the skin")
			TEST_ASSERT_NULL(session.guide, "The completed incision left a guide in the surgery session")
			TEST_ASSERT_NULL(test_ui.received_data["guide"], "The open window still received the completed incision guide")

	var/old_revision = session.revision
	patient.forceMove(get_step(patient, NORTH))
	TEST_ASSERT(session.revision > old_revision, "Patient movement didn't invalidate the current gesture")
	patient.set_body_position(STANDING_UP)
	TEST_ASSERT(!session.can_operate(surgeon), "The field remained available after the patient stood up")
	TEST_ASSERT(!session.ui_interact(surgeon, test_ui), "An invalid operation caused the closed window to reopen")
	qdel(session)

/datum/unit_test/cp13_surgery_field_saw_and_zone/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/arm = patient.get_bodypart(BODY_ZONE_L_ARM)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	ADD_TRAIT(arm, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS, TRAIT_SOURCE_UNIT_TESTS)

	var/obj/item/circular_saw/saw = allocate(/obj/item/circular_saw)
	TEST_ASSERT(surgeon.put_in_active_hand(saw), "The saw could not be equipped")
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)
	session.refresh_operations()
	var/old_revision = session.revision
	var/list/old_guide = session.guide?["points"]
	TEST_ASSERT(!session.select_zone("invalid"), "The field accepted an invalid zone")
	TEST_ASSERT(session.select_zone(BODY_ZONE_L_ARM), "The field could not switch from the chest to the left arm")
	var/list/payload = session.ui_data(surgeon)
	TEST_ASSERT_EQUAL(payload["zoneId"], BODY_ZONE_L_ARM, "The UI showed the previous body zone")
	var/list/anchor = payload["anchor"]
	TEST_ASSERT_EQUAL(anchor[1], 601, "The guide did not move to the left arm")
	TEST_ASSERT_EQUAL(session.guide?["shape"], "line", "A saw substituting for a scalpel did not draw the incision line")
	session.submit_stroke(old_revision, old_guide)
	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(arm, SURGERY_SKIN_CUT), "An old gesture was applied to the new zone")
	var/list/arm_step
	for(var/step_id in session.field_steps)
		var/list/step = session.field_steps[step_id]
		if(step["zone"] == BODY_ZONE_L_ARM && istype(step["operation"], /datum/surgery_operation/limb/incise_skin))
			arm_step = step
			break
	TEST_ASSERT_NOTNULL(arm_step, "The left arm did not expose its incision path")
	TEST_ASSERT(session.select_zone(BODY_ZONE_CHEST), "The general zone could not return to the chest")
	var/list/arm_guide = arm_step["guide"]
	session.submit_stroke(session.revision, arm_guide["points"], arm_step["id"])
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(arm, SURGERY_SKIN_CUT), "The saw did not make the skin incision on the selected arm")
	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "The gesture was applied to the chest")

	arm.add_surgical_state(SURGERY_SKIN_OPEN)
	arm.remove_surgical_state(SURGERY_SKIN_CUT)
	session.refresh_operations()
	var/list/selected_step = session.operations[session.selected]
	TEST_ASSERT(istype(selected_step["operation"], /datum/surgery_operation/limb/saw_bones), "The saw did not select the bone-sawing phase")
	TEST_ASSERT_EQUAL(session.guide?["shape"], "saw", "The bone-sawing phase did not get a saw guide")
	session.submit_stroke(session.revision, session.guide["points"])
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(arm, SURGERY_BONE_SAWED), "The bone-sawing gesture did not advance the surgery")
	qdel(session)

/datum/unit_test/cp13_surgery_field_observation/Run()
	var/mob/living/carbon/human/viewer = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/datum/cp13_surgery_field/observation/session = allocate(/datum/cp13_surgery_field/observation, viewer, patient)
	TEST_ASSERT_EQUAL(session.ui_status(viewer), UI_CLOSE, "A standing patient was available for observation")
	patient.set_body_position(LYING_DOWN)
	TEST_ASSERT_EQUAL(session.ui_status(viewer), UI_INTERACTIVE, "The viewer could not observe a lying patient")
	TEST_ASSERT_EQUAL(session.ui_status(patient), UI_CLOSE, "The observation UI accepted another user")
	TEST_ASSERT(!session.can_operate(viewer), "The observer was authorized to operate")
	var/datum/tgui/cp13_surgery_field_test/window = allocate(__IMPLIED_TYPE__, viewer, session, "CyberpunkSurgeryField")
	session.ui_act("select_zone", list("zone" = BODY_ZONE_L_ARM), window, window.state)
	TEST_ASSERT_EQUAL(session.zone, BODY_ZONE_CHEST, "An observer changed the operative zone through ui_act")

	var/obj/item/bodypart/arm = patient.get_bodypart(BODY_ZONE_L_ARM)
	TEST_ASSERT(!length(patient.get_exposed_cp13_surgery_parts()), "An uncut limb was exposed")
	arm.surgery_state = SURGERY_SKIN_CUT
	var/list/data = session.ui_data(viewer)
	var/list/areas = data["areas"]
	TEST_ASSERT_EQUAL(length(areas), 1, "The incision was not shown")
	var/list/area = areas[1]
	TEST_ASSERT_EQUAL(area["zoneId"], BODY_ZONE_L_ARM, "The wrong zone was shown")
	TEST_ASSERT("Кожа разрезана" in area["states"], "The incision status was missing")
	TEST_ASSERT_NULL(data["tools"], "The observation UI exposed tools")
	TEST_ASSERT_NULL(data["paths"], "The observation UI exposed surgical gestures")
	TEST_ASSERT_NULL(data["vitals"], "The observation UI exposed readings without equipment")

	arm.surgery_state |= SURGERY_SKIN_OPEN
	areas = session.ui_data(viewer)["areas"]
	area = areas[1]
	TEST_ASSERT("Кожа раскрыта" in area["states"], "The observation did not update after retraction")
	arm.surgery_state = NONE
	TEST_ASSERT(!length(session.ui_data(viewer)["areas"]), "The observation still showed a closed incision")

	var/datum/wound/avulsion = arm.force_wound_upwards(/datum/wound/slash/flesh/critical, smited = TRUE)
	TEST_ASSERT_NOTNULL(avulsion, "Failed to make a wound distinct from the surgical incision")
	arm.surgery_state = NONE
	arm.refresh_bleed_rate()
	data = session.ui_data(viewer)
	TEST_ASSERT(!length(data["areas"]), "The wound was mistaken for a surgical incision")
	var/list/injuries = data["injuries"]
	TEST_ASSERT_EQUAL(length(injuries), 1, "The remaining wound was not displayed")
	var/list/injury = injuries[1]
	TEST_ASSERT(injury["bleeding"], "The remaining blood loss was not displayed")
	var/list/wounds = injury["wounds"]
	var/list/wound = wounds[1]
	TEST_ASSERT_EQUAL(wound["name"], avulsion.name, "The display misidentified the injury")

	var/obj/item/healthanalyzer/analyzer = allocate(/obj/item/healthanalyzer)
	TEST_ASSERT(viewer.put_in_inactive_hand(analyzer), "Failed to equip the viewer's analyzer")
	patient.adjust_brute_loss(12)
	patient.adjust_fire_loss(8)
	patient.adjust_tox_loss(4)
	patient.adjust_oxy_loss(2)
	var/list/vitals = session.ui_data(viewer)["vitals"]
	TEST_ASSERT_NOTNULL(vitals, "The analyzer did not enable patient readings")
	TEST_ASSERT_EQUAL(vitals["bruteLoss"], round(patient.get_brute_loss(), 0.1), "Brute damage was incorrect")
	TEST_ASSERT_EQUAL(vitals["fireLoss"], round(patient.get_fire_loss(), 0.1), "Burn damage was incorrect")
	TEST_ASSERT_EQUAL(vitals["toxLoss"], round(patient.get_tox_loss(), 0.1), "Toxin damage was incorrect")
	TEST_ASSERT_EQUAL(vitals["oxyLoss"], round(patient.get_oxy_loss(), 0.1), "Oxygen damage was incorrect")
	viewer.forceMove(run_loc_floor_top_right)
	TEST_ASSERT_EQUAL(session.ui_status(viewer), UI_CLOSE, "The viewer kept observing from out of range")

	var/obj/machinery/computer/operating/console = allocate(/obj/machinery/computer/operating)
	var/mob/living/carbon/human/farther = allocate(/mob/living/carbon/human/consistent, get_step(console, EAST))
	farther.set_body_position(LYING_DOWN)
	TEST_ASSERT_EQUAL(console.get_cp13_observation_patient(viewer), patient, "The console did not find the closest lying patient")
	patient.set_body_position(STANDING_UP)
	TEST_ASSERT_EQUAL(console.get_cp13_observation_patient(viewer), farther, "The console selected a standing patient")

/datum/unit_test/cp13_surgery_field_equipment/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)
	TEST_ASSERT_NULL(session.get_vitals(), "Patient readings were exposed without diagnostic equipment")

	var/obj/item/healthanalyzer/analyzer = allocate(/obj/item/healthanalyzer)
	TEST_ASSERT(surgeon.put_in_inactive_hand(analyzer), "Failed to equip the analyzer in the other hand")
	TEST_ASSERT_NOTNULL(session.get_vitals(), "Readings required the analyzer to be in the active hand")
	TEST_ASSERT(surgeon.dropItemToGround(analyzer), "Failed to drop the analyzer")
	TEST_ASSERT_NULL(session.get_vitals(), "A floor analyzer exposed live readings")

	var/obj/machinery/computer/operating/computer = allocate(/obj/machinery/computer/operating)
	computer.set_machine_stat(NONE)
	TEST_ASSERT_NOTNULL(session.get_vitals(), "The working operating computer didn't expose readings")
	computer.set_machine_stat(NOPOWER)
	TEST_ASSERT_NULL(session.get_vitals(), "An unpowered computer exposed readings")

	// The mapped Cyberpunk Test spawner puts a folded tray on an adjacent turf.
	var/turf/tray_turf = get_step(surgeon, EAST)
	var/obj/item/surgery_tray/tray = allocate(/obj/item/surgery_tray/full, tray_turf)
	TEST_ASSERT(tray.is_portable, "The test tray should begin folded")
	var/obj/item/scalpel/scalpel = locate() in tray
	TEST_ASSERT_NOTNULL(scalpel, "The surgery tray didn't contain a scalpel")
	var/obj/item/scalpel/floor_scalpel = allocate(/obj/item/scalpel, tray_turf)
	var/list/tools = session.find_tools()
	TEST_ASSERT_EQUAL(tools[scalpel]?["group"], "Лоток", "The folded tray wasn't listed as a source")
	var/scalpel_cards = 0
	for(var/list/card as anything in session.get_tools())
		if(card["key"] != "[scalpel.type]:[scalpel.tool_behaviour]")
			continue
		scalpel_cards++
		TEST_ASSERT_EQUAL(card["ref"], REF(scalpel), "A floor copy won over the tray copy")
		TEST_ASSERT_EQUAL(card["icon"], scalpel.icon, "The tool card did not use the scalpel sprite")
		TEST_ASSERT_EQUAL(card["iconState"], scalpel.icon_state, "The tool card used the wrong icon state")
	TEST_ASSERT_EQUAL(scalpel_cards, 1, "Identical scalpels appeared on separate tool cards")
	var/obj/item/surgery_tray/distant_tray = allocate(/obj/item/surgery_tray/full, run_loc_floor_top_right)
	var/obj/item/scalpel/distant_scalpel = locate() in distant_tray
	TEST_ASSERT(!(distant_scalpel in tools), "An out-of-range tray was listed as a source")
	var/obj/item/hemostat/distant_tool = allocate(/obj/item/hemostat, run_loc_floor_top_right)
	session.take_tool(REF(distant_tool))
	TEST_ASSERT_NULL(surgeon.get_active_held_item(), "The panel picked up an out-of-range tool")
	session.take_tool(REF(scalpel))
	TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), scalpel, "The tray tool didn't move into the surgeon's active hand")
	TEST_ASSERT_EQUAL(session.find_tools()[scalpel]?["group"], "Руки", "The held tool wasn't updated in the toolbar")
	TEST_ASSERT(surgeon.put_in_inactive_hand(floor_scalpel), "Failed to equip the second scalpel in the other hand")
	TEST_ASSERT(surgeon.swap_hand(surgeon.get_held_index_of_item(floor_scalpel)), "Failed to switch the active scalpel")
	var/list/first_card = session.get_tools()[1]
	TEST_ASSERT_EQUAL(first_card["ref"], REF(floor_scalpel), "The shared card did not prefer the active copy")
	TEST_ASSERT(first_card["held"], "The active copy was not highlighted")

	tray.set_tray_mode(FALSE)
	var/obj/item/retractor/retractor = locate() in tray
	TEST_ASSERT_EQUAL(session.find_tools()[retractor]?["group"], "Лоток", "Deploying the tray hid its other tools")
	qdel(session)


/datum/unit_test/cp13_surgery_field_stowing/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)

	var/obj/item/surgery_tray/tray = allocate(/obj/item/surgery_tray, get_step(surgeon, EAST))
	var/obj/item/surgery_tray/unreachable_tray = allocate(/obj/item/surgery_tray, run_loc_floor_top_right)
	var/obj/item/storage/backpack/bag = allocate(/obj/item/storage/backpack)
	var/obj/item/storage/belt/medical/belt = allocate(/obj/item/storage/belt/medical)
	surgeon.equip_to_slot(bag, ITEM_SLOT_SHOULDER_LEFT)
	surgeon.equip_to_slot(belt, ITEM_SLOT_BELT)
	var/list/containers = list("tray" = tray, "bag" = bag, "belt" = belt)

	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	TEST_ASSERT(surgeon.put_in_active_hand(scalpel), "Failed to equip the scalpel")
	TEST_ASSERT(!session.stow_tool("tray", REF(unreachable_tray), REF(scalpel)), "An out-of-range tray accepted a tool")
	TEST_ASSERT(!session.stow_tool("bag", REF(bag), REF(tray)), "A stale tool reference moved the item in the active hand")

	var/available_slots = bag.atom_storage.max_slots
	bag.atom_storage.max_slots = 0
	var/list/destinations = session.find_stow_destinations(scalpel, session.nearby_trays())
	TEST_ASSERT_NULL(destinations["bag"], "A full bag was offered as a destination")
	TEST_ASSERT(!session.stow_tool("bag", REF(bag), REF(scalpel)), "A full bag accepted a tool")
	bag.atom_storage.max_slots = available_slots
	belt.atom_storage.set_locked(STORAGE_FULLY_LOCKED)
	destinations = session.find_stow_destinations(scalpel, session.nearby_trays())
	TEST_ASSERT_NULL(destinations["belt"], "A locked belt was offered as a destination")
	belt.atom_storage.set_locked(STORAGE_NOT_LOCKED)

	for(var/kind in containers)
		var/obj/item/container = containers[kind]
		TEST_ASSERT(session.stow_tool(kind, REF(container), REF(scalpel)), "Failed to stow a scalpel in [container]")
		TEST_ASSERT_EQUAL(scalpel.loc, container, "The tool did not move into [container]")
		TEST_ASSERT_NULL(surgeon.get_active_held_item(), "Stowing the tool did not free the hand")
		session.take_tool(REF(scalpel))
		TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), scalpel, "Failed to take a previously stowed tool from [container]")
	qdel(session)


/datum/unit_test/cp13_surgery_field_motion_catalog/Run()
	var/list/anchor = cp13_surgery_anchor(BODY_ZONE_CHEST)
	var/list/checked_motions = list()
	for(var/operation_path in GLOB.operations.operations_by_typepath)
		var/datum/surgery_operation/operation = GLOB.operations.operations_by_typepath[operation_path]
		var/motion = cp13_surgery_motion(operation, "remove")
		TEST_ASSERT_NOTNULL(motion, "[operation_path] has no surgery field motion")
		if(motion in checked_motions)
			continue
		checked_motions += motion
		var/list/points = cp13_surgery_points(motion, anchor)
		TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(points, points, 7, motion == "loop", cp13_surgery_motion_has_direction(motion)), 1, "The [motion] guide rejected its own path")

	var/datum/surgery_operation/organ_operation = GLOB.operations.operations_by_typepath[/datum/surgery_operation/limb/organ_manipulation/internal]
	var/insert_motion = cp13_surgery_motion(organ_operation, "insert")
	var/extract_motion = cp13_surgery_motion(organ_operation, "remove")
	TEST_ASSERT_EQUAL(insert_motion, "insert", "Organ insertion has the wrong motion")
	TEST_ASSERT_EQUAL(extract_motion, "extract", "Organ extraction has the wrong motion")
	TEST_ASSERT(cp13_surgery_motion_has_direction(insert_motion), "Insertion should be directional")
	TEST_ASSERT(cp13_surgery_motion_has_direction(extract_motion), "Extraction should be directional")
	var/list/inserting = cp13_surgery_points(insert_motion, anchor)
	var/list/extracting = cp13_surgery_points(extract_motion, anchor)
	TEST_ASSERT_EQUAL(cp13_score_surgery_stroke(inserting, inserting, 7, FALSE, TRUE), 1, "The insertion guide rejected its own path")
	TEST_ASSERT_NULL(cp13_score_surgery_stroke(extracting, inserting, 27, FALSE, TRUE), "An outward stroke was accepted for insertion")
	TEST_ASSERT_NULL(cp13_score_surgery_stroke(inserting, extracting, 27, FALSE, TRUE), "An inward stroke was accepted for extraction")


/datum/unit_test/cp13_surgery_field_improvised_tools/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_ORGANS_CUT|SURGERY_CAVITY_WIDENED)
	var/obj/item/pen/pen = allocate(/obj/item/pen)
	pen.forceMove(patient)
	chest.cavity_item = pen

	var/obj/item/kitchen/fork/fork = allocate(/obj/item/kitchen/fork)
	var/obj/item/organ/heart/heart = allocate(/obj/item/organ/heart)
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)
	var/list/tools = session.find_tools()
	TEST_ASSERT(fork in tools, "The field did not list a loose improvised instrument")
	TEST_ASSERT(heart in tools, "The field did not list a donor organ")

	session.refresh_operations()
	var/list/payload = session.ui_data(surgeon)
	TEST_ASSERT_EQUAL(payload["activeTool"], "Руки", "The field did not select empty hands for a hand step")
	var/found_extraction = FALSE
	for(var/list/step as anything in session.operations)
		if(!istype(step["operation"], /datum/surgery_operation/limb/undo_cavity_implant))
			continue
		TEST_ASSERT_EQUAL(step["shape"], "extract", "A hand extraction did not get its own guide")
		found_extraction = TRUE
	TEST_ASSERT(found_extraction, "The field hid the empty-hand cavity extraction")

	TEST_ASSERT(surgeon.put_in_active_hand(fork), "The fork could not be equipped")
	session.refresh_operations()
	found_extraction = FALSE
	for(var/list/step as anything in session.operations)
		if(!istype(step["operation"], /datum/surgery_operation/limb/undo_cavity_implant))
			continue
		TEST_ASSERT_EQUAL(step["shape"], "extract", "The fork did not inherit the same extraction gesture")
		found_extraction = TRUE
	TEST_ASSERT(found_extraction, "The field hid a native substitute for cavity extraction")

	var/obj/item/paper/paper = allocate(/obj/item/paper)
	TEST_ASSERT(!(paper in session.find_tools()), "The field offered an implant with the chest cavity occupied")
	chest.cavity_item = null
	TEST_ASSERT(paper in session.find_tools(), "The field hid an eligible object from the open chest cavity")
	qdel(session)


/datum/unit_test/cp13_surgery_field_anatomical_sites/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	var/obj/item/bodypart/head = patient.get_bodypart(BODY_ZONE_HEAD)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(head, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_ORGANS_CUT|SURGERY_BONE_SAWED)
	head.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_ORGANS_CUT|SURGERY_BONE_SAWED)

	var/obj/item/organ/heart/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	var/obj/item/organ/eyes/eyes = patient.get_organ_slot(ORGAN_SLOT_EYES)
	TEST_ASSERT_NOTNULL(heart, "The patient needs a heart for this case")
	TEST_ASSERT_NOTNULL(eyes, "The patient needs eyes for this case")
	heart.apply_organ_damage(heart.maxHealth * 0.6)
	var/obj/item/organ/cyberimp/brain/anti_drop/first = allocate(/obj/item/organ/cyberimp/brain/anti_drop)
	var/obj/item/organ/cyberimp/brain/anti_drop/second = allocate(/obj/item/organ/cyberimp/brain/anti_drop)
	second.slot_index = 2
	TEST_ASSERT(first.Insert(patient, special = TRUE), "Failed to install the first implant")
	TEST_ASSERT(second.Insert(patient, special = TRUE), "Failed to install the second implant")
	TEST_ASSERT_EQUAL(first.owner, patient, "The second implant replaced the first")
	second.apply_organ_damage(10)

	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)
	TEST_ASSERT(surgeon.put_in_active_hand(hemostat), "The hemostat could not be equipped")
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)
	session.refresh_operations()
	TEST_ASSERT(session.select_site("heart"), "The hemostat did not expose a heart marker")
	var/list/step = session.operations[session.selected]
	TEST_ASSERT(istype(step["operation"], /datum/surgery_operation/organ/repair/coronary_bypass), "The heart marker did not prioritize coronary bypass over removal")
	TEST_ASSERT_EQUAL(step["organ"], heart, "The bypass resolved to the wrong organ")
	TEST_ASSERT_EQUAL(session.guide["shape"], "connect", "The bypass lost its connection gesture")
	var/list/heart_site = step["site"]
	var/list/heart_anchor = heart_site["anchor"]
	TEST_ASSERT(heart_anchor[1] > 500, "The heart guide remained on the chest midline")
	var/heart_revision = session.revision
	var/list/heart_path = session.guide["points"]

	TEST_ASSERT(session.select_site("eyes"), "The field hid the eyes behind the head zone")
	step = session.operations[session.selected]
	TEST_ASSERT_EQUAL(step["zone"], BODY_ZONE_PRECISE_EYES, "The eye marker used the general head zone")
	TEST_ASSERT_EQUAL(step["organ"], eyes, "The eye marker resolved to the wrong organ")
	session.submit_stroke(heart_revision, heart_path)
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_EYES), eyes, "A stale gesture could affect the newly selected eyes")

	TEST_ASSERT(session.select_site("os"), "Cyberpunk OS implants had no marker")
	var/list/removal_targets = list()
	for(var/list/removal as anything in session.operations)
		if(removal["action"] == "remove")
			removal_targets[removal["id"]] = removal["organ"]
	TEST_ASSERT_EQUAL(length(removal_targets), 2, "Two identical implants did not get separate extraction options")
	for(var/removal_id in removal_targets)
		TEST_ASSERT(session.select_step(removal_id), "An implant extraction could not be selected by ID")
		step = session.operations[session.selected]
		TEST_ASSERT_EQUAL(step["organ"], removal_targets[removal_id], "The selected extraction referred to the wrong implant")

	TEST_ASSERT(surgeon.dropItemToGround(hemostat), "The hemostat could not be dropped")
	var/obj/item/multitool/multitool = allocate(/obj/item/multitool)
	TEST_ASSERT(surgeon.put_in_active_hand(multitool), "The multitool could not be equipped")
	session.refresh_operations()
	TEST_ASSERT(session.select_site("os"), "The damaged second implant was hidden by the first implant")
	step = session.operations[session.selected]
	TEST_ASSERT_EQUAL(step["organ"], second, "The repair selected the wrong implant")
	qdel(session)


/datum/unit_test/cp13_surgery_field_donor_inventory/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_ORGANS_CUT|SURGERY_BONE_SAWED)
	var/obj/item/organ/heart/original = patient.get_organ_slot(ORGAN_SLOT_HEART)
	TEST_ASSERT_NOTNULL(original, "The patient needs a native heart to prepare the transplant case")
	original.Remove(patient, special = TRUE)
	qdel(original)

	var/obj/item/storage/organbox/box = allocate(/obj/item/storage/organbox, get_step(surgeon, EAST))
	var/obj/item/organ/heart/boxed = allocate(/obj/item/organ/heart)
	boxed.forceMove(box)
	var/obj/item/organ/heart/loose = allocate(/obj/item/organ/heart)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)

	var/list/cards = list()
	for(var/list/card as anything in session.get_tools())
		cards[card["ref"]] = card
	var/list/boxed_card = cards[REF(boxed)]
	var/list/loose_card = cards[REF(loose)]
	var/list/scalpel_card = cards[REF(scalpel)]
	TEST_ASSERT(boxed_card?["donor"] && loose_card?["donor"], "Both hearts should be listed as separate donors")
	TEST_ASSERT(boxed_card["key"] != loose_card["key"], "Identical donor organs shared a card key")
	TEST_ASSERT_EQUAL(boxed_card["group"], "Контейнер", "The transport box was not listed as an organ source")
	TEST_ASSERT_EQUAL(loose_card["group"], "Рядом", "The loose donor was not listed with its source")
	TEST_ASSERT(scalpel_card && !scalpel_card["donor"], "The scalpel was classified as a donor")

	box.atom_storage.set_locked(STORAGE_FULLY_LOCKED)
	TEST_ASSERT(!(boxed in session.find_tools()), "The inventory listed a donor in a locked transport box")
	session.take_tool(REF(boxed))
	TEST_ASSERT_NULL(surgeon.get_active_held_item(), "The inventory picked up a donor from the locked box")
	box.atom_storage.set_locked(STORAGE_NOT_LOCKED)
	session.take_tool(REF(boxed))
	TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), boxed, "The selected donor did not enter the active hand")

	session.refresh_operations()
	var/has_insert_step = FALSE
	for(var/step_id in session.field_steps)
		var/list/step = session.field_steps[step_id]
		if(step["action"] != "insert" || step["organ"] != boxed)
			continue
		TEST_ASSERT_EQUAL(step["zone"], BODY_ZONE_CHEST, "The heart was offered for the wrong body zone")
		TEST_ASSERT_EQUAL(step["shape"], "insert", "The donor did not receive an insertion guide")
		has_insert_step = TRUE
	TEST_ASSERT(has_insert_step, "No insertion step appeared after taking the donor")
	qdel(session)


/datum/unit_test/cp13_surgery_field_implant_insertion/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	surgeon.mind_initialize()
	TEST_ASSERT(surgeon.set_character_skill_level(SKILL_SURGERY, PROFESSIONAL_SKILL_MAX_LEVEL, free = TRUE), "Could not train the test surgeon")
	ADD_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS, TRAIT_SOURCE_UNIT_TESTS)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	for(var/obj/item/bodypart/part as anything in patient.bodyparts)
		part.add_surgical_state(SURGERY_SKIN_OPEN | SURGERY_ORGANS_CUT | SURGERY_BONE_SAWED | SURGERY_VESSELS_CLAMPED)
		ADD_TRAIT(part, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)
	var/datum/tgui/cp13_surgery_field_test/window = allocate(/datum/tgui/cp13_surgery_field_test, surgeon, session, "CyberpunkSurgeryField")
	var/list/cases = list(
		list(/obj/item/organ/cyberimp/utility/skull/subdermal_armor, BODY_ZONE_PRECISE_NECK, ORGAN_SLOT_NECK_AUG),
		list(/obj/item/organ/cyberimp/brain/anti_drop, BODY_ZONE_HEAD, ORGAN_SLOT_OS),
		list(/obj/item/organ/cyberimp/brain/anti_drop, BODY_ZONE_HEAD, ORGAN_SLOT_OS, TRUE),
		list(/obj/item/organ/cyberimp/eyes/hud/medical, BODY_ZONE_PRECISE_EYES, ORGAN_SLOT_EYELID_AUG),
		list(/obj/item/organ/cyberimp/chest/blood_pump, BODY_ZONE_CHEST, ORGAN_SLOT_BELLY_AUG),
		list(/obj/item/organ/cyberimp/arm/strongarm, BODY_ZONE_L_ARM, ORGAN_SLOT_LEFT_ARM_AUG),
		list(/obj/item/organ/cyberimp/arm/strongarm, BODY_ZONE_R_ARM, ORGAN_SLOT_RIGHT_ARM_AUG),
		list(/obj/item/organ/cyberimp/leg/speed, BODY_ZONE_L_LEG, ORGAN_SLOT_LEFT_LEG_AUG),
		list(/obj/item/organ/cyberimp/leg/speed, BODY_ZONE_R_LEG, ORGAN_SLOT_RIGHT_LEG_AUG),
	)
	var/list/installed_implants = list()
	for(var/list/test_case as anything in cases)
		var/obj/item/organ/implant = allocate(test_case[1], get_step(surgeon, EAST))
		var/target_zone = test_case[2]
		var/expected_slot = test_case[3]
		var/slot_already_occupied = length(test_case) >= 4 && test_case[4]
		var/list/data = session.ui_data(surgeon)
		var/list/implant_card
		for(var/list/card as anything in data["tools"])
			if(card["ref"] == REF(implant))
				implant_card = card
				break
		TEST_ASSERT(implant_card?["donor"], "[implant] was missing from the organs and implants tab")
		TEST_ASSERT(session.ui_act("take", list("ref" = implant_card["ref"]), window, window.state), "[implant] card did not handle pickup")
		TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), implant, "Selecting [implant] did not put it into the active hand")

		data = session.ui_data(surgeon)
		var/list/insertion_path
		for(var/list/path as anything in data["paths"])
			var/list/step = session.field_steps[path["id"]]
			if(step["action"] == "insert" && step["organ"] == implant && step["zone"] == target_zone)
				insertion_path = path
				break
		if(slot_already_occupied)
			TEST_ASSERT_NULL(insertion_path, "A second [implant] could replace an installed module through the interface")
			TEST_ASSERT_EQUAL(patient.get_organ_slot(expected_slot), installed_implants[expected_slot], "The installed module changed when the slot was full")
			TEST_ASSERT(session.ui_act("drop", list(), window, window.state), "The interface did not handle putting [implant] down")
			TEST_ASSERT_NULL(surgeon.get_active_held_item(), "[implant] remained in hand after being dropped")
			continue
		TEST_ASSERT_NOTNULL(insertion_path, "Taking [implant] did not show an insertion path for [target_zone]")
		var/list/insertion_guide = insertion_path["guide"]
		TEST_ASSERT_EQUAL(insertion_guide["shape"], "insert", "The operation for [implant] did not use an insertion gesture")
		TEST_ASSERT(session.ui_act("submit", list("revision" = data["revision"], "step" = insertion_path["id"], "points" = insertion_guide["points"]), window, window.state), "The interface did not handle the gesture for [implant]")
		TEST_ASSERT_EQUAL(patient.get_organ_slot(expected_slot), implant, "[implant] was not installed in [expected_slot]. Interface result: [session.feedback]")
		TEST_ASSERT_EQUAL(implant.bodypart_owner, patient.get_bodypart(deprecise_zone(target_zone)), "[implant] was attached to the wrong limb")
		TEST_ASSERT_NULL(surgeon.get_active_held_item(), "[implant] remained in the surgeon's active hand")
		installed_implants[expected_slot] = implant
	for(var/slot in installed_implants)
		TEST_ASSERT_EQUAL(patient.get_organ_slot(slot), installed_implants[slot], "A later surgery replaced the previously installed implant in [slot]")

/datum/unit_test/cp13_surgery_field_automatic_tool_stow/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/surgery_tray/tray = allocate(/obj/item/surgery_tray, get_step(surgeon, EAST))
	TEST_ASSERT_EQUAL(tray.atom_storage.cyberpunk_insert_delay, 1 SECONDS, "The surgical tray insertion delay was not halved")
	TEST_ASSERT_EQUAL(tray.atom_storage.cyberpunk_remove_delay, 1 SECONDS, "The surgical tray removal delay was not halved")
	var/obj/item/storage/backpack/bag = allocate(/obj/item/storage/backpack)
	// Manual stowing covers the left shoulder. Exercise the other side on automatic swap.
	surgeon.equip_to_slot(bag, ITEM_SLOT_SHOULDER_RIGHT)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/retractor/retractor = allocate(/obj/item/retractor)
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench)
	TEST_ASSERT(surgeon.put_in_active_hand(scalpel), "Failed to equip the scalpel")
	TEST_ASSERT(surgeon.put_in_inactive_hand(wrench), "Failed to occupy the other hand")
	var/datum/cp13_surgery_field/session = allocate(/datum/cp13_surgery_field, surgeon, patient, BODY_ZONE_CHEST)

	session.take_tool(REF(retractor))
	TEST_ASSERT_EQUAL(scalpel.loc, tray, "The current tool did not go into the first available tray")
	TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), retractor, "The requested tool did not enter the freed hand")
	TEST_ASSERT_EQUAL(surgeon.get_inactive_held_item(), wrench, "The swap disturbed the other hand")

	tray.atom_storage.max_slots = 1
	session.take_tool(REF(scalpel))
	TEST_ASSERT_EQUAL(retractor.loc, bag, "The next available storage was not used when the tray was full")
	TEST_ASSERT_EQUAL(surgeon.get_active_held_item(), scalpel, "The tool could not be taken from a previously full tray")
	session.take_tool(REF(scalpel))
	TEST_ASSERT_EQUAL(scalpel.loc, tray, "Clicking the active tool did not put it away")
	TEST_ASSERT_NULL(surgeon.get_active_held_item(), "Putting away the selected tool incorrectly picked up another one")
	qdel(session)


/datum/unit_test/cp13_surgery_extract_stomach/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	var/obj/item/organ/stomach/stomach = patient.get_organ_slot(ORGAN_SLOT_STOMACH)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)
	var/datum/surgery_operation/limb/organ_manipulation/operation = GLOB.operations.operations_by_typepath[/datum/surgery_operation/limb/organ_manipulation/internal]
	TEST_ASSERT_NOTNULL(stomach, "The patient did not spawn with a stomach")
	operation.on_success_remove_organ(chest, surgeon, stomach, hemostat)
	TEST_ASSERT_NULL(patient.get_organ_slot(ORGAN_SLOT_STOMACH), "The stomach was not extracted")
	TEST_ASSERT_EQUAL(stomach.loc, patient.drop_location(), "The extracted stomach did not drop as a usable item")
	qdel(stomach)
