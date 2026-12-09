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
