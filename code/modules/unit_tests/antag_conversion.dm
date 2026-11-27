/// Tests that headrevs can convert people by clicking on them with flashes
/datum/unit_test/revolution_conversion

/datum/unit_test/revolution_conversion/Run()
	var/mob/living/carbon/human/leader = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/peasant = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)

	leader.mind_initialize()
	leader.mock_client = new()
	peasant.mind_initialize()
	peasant.mock_client = new()

	var/datum/antagonist/rev/head/lead_datum = leader.mind.add_antag_datum(/datum/antagonist/rev/head)
	var/datum/team/revolution/revolution = lead_datum.get_team()

	var/obj/item/assembly/flash/handheld/converter = allocate(/obj/item/assembly/flash/handheld)
	converter.burnout_resistance = INFINITY
	converter.cooldown = 0 SECONDS
	leader.put_in_active_hand(converter, forced = TRUE)

	// Fail state
	converter.attack_self(leader)
	TEST_ASSERT(!IS_REVOLUTIONARY(peasant), "Peasant gained revolution antag datum from being AOE flashed, which is not intended.")
	leader.next_move = 0
	leader.next_click = 0

	// Fail state again
	var/obj/item/clothing/glasses = allocate(/obj/item/clothing/glasses/sunglasses)
	peasant.equip_to_appropriate_slot(glasses)
	leader.ClickOn(peasant)
	TEST_ASSERT(!IS_REVOLUTIONARY(peasant), "Peasant gained revolution antag datum despite being flashproof.")
	qdel(glasses)
	leader.next_move = 0
	leader.next_click = 0

	// Success state
	leader.ClickOn(peasant)

	TEST_ASSERT((peasant.get_timed_status_effect_duration(/datum/status_effect/confusion) > 0), "Peasant was not confused after being flashed by the leader.") // Flash confuse
	TEST_ASSERT(peasant.IsStun(), "Peasant was not stunned after being converted by the leader.") // Conversion stun
	TEST_ASSERT(IS_REVOLUTIONARY(peasant), "Peasant did not gain revolution antag datum on conversion.")
	TEST_ASSERT_EQUAL(length(revolution.members), 2, "Expected revolution to have 2 members after the leader flashes the peasant.")

/// Tests that cults can convert people with their rune
/datum/unit_test/cult_conversion

/datum/unit_test/cult_conversion/Run()
	var/mob/living/carbon/human/cult_a = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/cult_b = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/new_cultist = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)

	cult_a.mind_initialize()
	cult_a.mock_client = new()
	cult_b.mind_initialize()
	cult_b.mock_client = new()
	new_cultist.mind_initialize()
	new_cultist.mock_client = new()

	var/datum/antagonist/cult/a_cult_datum = cult_a.mind.add_antag_datum(/datum/antagonist/cult)
	var/datum/team/cult/cult_team = a_cult_datum.get_team()

	var/obj/effect/rune/convert/convert_rune = allocate(/obj/effect/rune/convert, run_loc_floor_bottom_left)

	// Fail case
	cult_a.ClickOn(convert_rune)
	TEST_ASSERT(!IS_CULTIST(new_cultist), "New cultist became a cultist with only 1 person converting them.")
	TEST_ASSERT_EQUAL(length(cult_team.members), 1, "Expected cult to have 1 member after the cultist failed to convert anyone.")
	cult_a.next_move = 0
	cult_a.next_click = 0

	// Success case
	cult_b.mind.add_antag_datum(/datum/antagonist/cult)
	cult_a.ClickOn(convert_rune)
	TEST_ASSERT(IS_CULTIST(new_cultist), "New cultist did not become a cultist after being converted by two people.")
	TEST_ASSERT_EQUAL(length(cult_team.members), 3, "Expected cult to have 3 members after the cultists convert the new cultist.")

/datum/unit_test/cyberpunk_construct_salvage/Run()
	var/mob/living/carbon/human/consistent/construct = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/bystander = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/antagonist/cyberpunk/major/transformer/transformer = allocate(__IMPLIED_TYPE__)
	var/datum/antagonist/cyberpunk/major/combat_synthetic/synthetic = allocate(__IMPLIED_TYPE__)
	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/food/bread/plain/bread = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/radio/radio = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(bystander.put_in_active_hand(radio), "The bystander must hold the protected equipment.")
	TEST_ASSERT(!transformer.can_salvage_tech(construct, radio), "Another mob's equipment must be protected.")
	TEST_ASSERT(!transformer.can_salvage_tech(construct, bread), "Organic food must not provide parts.")
	TEST_ASSERT(tool in synthetic.get_primary_targets(construct), "The synthetic must be able to select portable equipment.")
	TEST_ASSERT(construct.put_in_active_hand(tool), "The construct must hold the tool.")
	var/starting_parts = transformer.parts
	TEST_ASSERT(transformer.salvage_tech(construct, tool), "A construct must be able to absorb its held tool.")
	TEST_ASSERT(QDELETED(tool), "An absorbed item must be consumed.")
	TEST_ASSERT(transformer.parts > starting_parts, "Consumed equipment must replenish parts.")
	TEST_ASSERT(!transformer.salvage_tech(construct, tool), "A consumed item cannot award parts twice.")
