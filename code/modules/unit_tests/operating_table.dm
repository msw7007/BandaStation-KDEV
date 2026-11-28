/// Make a mob hop on an optable, rest, get up, rest again, and then move to another tile.
/// While the mob is still an active patient, move another mob in too.
/// This is so the replacement code can kick in when the original mob is no longer valid.
/datum/unit_test/operating_table

/datum/unit_test/operating_table/Run()
	var/obj/structure/table/optable/table = allocate(/obj/structure/table/optable)
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human/consistent, get_step(table, NORTH))
	var/mob/living/carbon/human/replacement_human = allocate(/mob/living/carbon/human/consistent, get_step(table, NORTH))

	// Resting is a bit more high level than bodypos, gets us nicer coverage.
	human.set_resting(new_resting = FALSE, instant = TRUE)
	replacement_human.set_resting(new_resting = FALSE, instant = TRUE)

	human.forceMove(get_turf(table))
	TEST_ASSERT_NULL(table.patient, "Operating table is occupied by a non-resting patient.")

	human.set_resting(new_resting = TRUE, instant = TRUE)
	TEST_ASSERT_EQUAL(table.patient, human, "Operating table failed to update for a resting patient.")

	human.set_resting(new_resting = FALSE, instant = TRUE)
	TEST_ASSERT_NULL(table.patient, "Operating table is occupied by a non-resting patient.")

	human.set_resting(new_resting = TRUE, instant = TRUE)
	TEST_ASSERT_EQUAL(table.patient, human, "Operating table failed to update for a resting patient.")

	replacement_human.forceMove(get_turf(table))
	replacement_human.set_resting(new_resting = TRUE, instant = TRUE)
	TEST_ASSERT_EQUAL(table.patient, human, "Operating table patient unset by another patient jumping in.")

	human.forceMove(get_step(get_turf(table), NORTH))
	TEST_ASSERT_EQUAL(table.patient, replacement_human, "Operating table failed to find a replacement patient.")

/datum/unit_test/operating_table_protocols/Run()
	var/obj/structure/table/optable/table = allocate(/obj/structure/table/optable)
	var/obj/machinery/computer/operating/computer = allocate(/obj/machinery/computer/operating, get_step(table, NORTH))
	var/datum/techweb/techweb = allocate(/datum/techweb)
	computer.set_machine_stat(computer.machine_stat & ~(NOPOWER | BROKEN))
	computer.connect_research_techweb(techweb)
	TEST_ASSERT_EQUAL(table.computer, computer, "Operating table did not link to its computer.")

	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, get_turf(table))
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent, get_step(table, EAST))
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/bodypart/head = patient.get_bodypart(BODY_ZONE_HEAD)
	patient.set_resting(new_resting = TRUE, instant = TRUE)
	ADD_TRAIT(head, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	head.add_surgical_state(SURGERY_SKIN_OPEN | SURGERY_BONE_SAWED)
	TEST_ASSERT_EQUAL(table.patient, patient, "Operating table did not register its patient.")

	TEST_ASSERT(!has_lobotomy(surgeon, patient, scalpel), "Lobotomy was available before its protocol was researched.")
	techweb.add_design_by_id("surgery_lobotomy")
	TEST_ASSERT(has_lobotomy(surgeon, patient, scalpel), "Lobotomy did not reach the operating table from the linked techweb.")
	techweb.remove_design_by_id("surgery_lobotomy")
	TEST_ASSERT(!has_lobotomy(surgeon, patient, scalpel), "Lobotomy remained available after its protocol was removed.")

/datum/unit_test/operating_table_protocols/proc/has_lobotomy(mob/living/surgeon, mob/living/patient, obj/item/scalpel)
	var/list/operations = surgeon.get_available_operations(patient, scalpel, BODY_ZONE_HEAD)
	for(var/entry in operations)
		var/list/choice = operations[entry]
		var/datum/surgery_operation/operation = choice[1]
		if(operation.type == /datum/surgery_operation/organ/lobotomy)
			return TRUE
	return FALSE
