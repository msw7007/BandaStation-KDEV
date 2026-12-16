/// Test storage datums
/datum/unit_test/storage

/datum/unit_test/storage/Run()
	var/obj/item/big_thing = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	big_thing.w_class = WEIGHT_CLASS_BULKY
	var/obj/item/small_thing =  allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	small_thing.w_class = WEIGHT_CLASS_SMALL

	var/obj/item/storage/backpack/storage_item =  allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)

	storage_item.atom_storage.attempt_insert(big_thing)
	TEST_ASSERT_NOTEQUAL(big_thing.loc, storage_item, "A bulky item should have failed to insert into a backpack")

	storage_item.atom_storage.attempt_insert(small_thing)
	TEST_ASSERT_EQUAL(small_thing.loc, storage_item, "A small item should have successfully inserted into a backpack")

	small_thing.update_weight_class(WEIGHT_CLASS_NORMAL)
	TEST_ASSERT_EQUAL(small_thing.loc, storage_item, "A small item changed into normal size should not have ejected from the backpack")

	small_thing.update_weight_class(WEIGHT_CLASS_BULKY)
	TEST_ASSERT_NOTEQUAL(small_thing.loc, storage_item, "A small item changed back into bulky size should have ejected from the backpack")

/datum/unit_test/common_item_inserting

/datum/unit_test/cyberpunk_storage_drag_to_hand/Run()
	var/mob/living/carbon/human/consistent/user = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(user.equip_to_slot_if_possible(bag, ITEM_SLOT_BACK), "Could not equip the backpack")
	var/atom/movable/screen/inventory/hand/hand = allocate(__IMPLIED_TYPE__)
	hand.held_index = 2
	var/result = SEND_SIGNAL(bag, COMSIG_MOUSEDROP_ONTO, hand, user)
	TEST_ASSERT(result & COMPONENT_CANCEL_MOUSEDROP_ONTO, "Dragging the backpack did not consume the drop")
	TEST_ASSERT_EQUAL(user.get_item_for_held_index(hand.held_index), bag, "The backpack did not go into the selected hand")

/datum/unit_test/cyberpunk_storage_delays/Run()
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/clothing/shoes/jackboots/boots = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/storage/holster/holster = allocate(__IMPLIED_TYPE__, bag)
	TEST_ASSERT_EQUAL(bag.atom_storage.cyberpunk_remove_delay, 2 SECONDS, "Normal storage takes two seconds.")
	TEST_ASSERT_EQUAL(boots.atom_storage.cyberpunk_remove_delay, 1 SECONDS, "Boot quickdraw takes one second.")
	TEST_ASSERT_EQUAL(holster.cyberpunk_remove_delay, 1 SECONDS, "Holster quickdraw takes one second.")

/datum/unit_test/cyberpunk_storage_transfers_do_not_spend_stamina/Run()
	var/turf/workspace = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/operator = allocate(__IMPLIED_TYPE__, workspace)
	var/obj/item/storage/toolbox/mechanical/toolbox = allocate(__IMPLIED_TYPE__, workspace)
	toolbox.atom_storage.remove_all()
	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__, workspace)

	operator.cached_multiplicative_actions_slowdown = 1
	operator.set_combat_mode(TRUE)
	var/initial_stamina = operator.stamina
	TEST_ASSERT(operator.put_in_active_hand(tool), "Could not put the test tool in hand.")
	TEST_ASSERT(toolbox.atom_storage.attempt_hand_insert(tool, operator), "The tool should go into the toolbox after the usual wait.")
	TEST_ASSERT_EQUAL(operator.stamina, initial_stamina, "Storing a tool must not spend stamina.")

	operator.UnarmedAttack(tool, TRUE)
	TEST_ASSERT_EQUAL(operator.get_active_held_item(), tool, "A click should pick up the stored tool even in combat mode.")
	TEST_ASSERT_EQUAL(operator.stamina, initial_stamina, "Taking a tool from the toolbox must not spend stamina in combat mode.")

/datum/unit_test/common_item_inserting/Run()
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/dummy = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	bag.atom_storage.max_slots = INFINITY
	bag.atom_storage.max_total_storage = INFINITY

	var/list/common_noncombat_insertion_items = list(
		/obj/item/rag,
		/obj/item/soap,
		/obj/item/card/emag,
		/obj/item/detective_scanner,
	)

	dummy.set_combat_mode(TRUE)
	for(var/item_type in common_noncombat_insertion_items)
		var/obj/item/item = allocate(item_type, run_loc_floor_bottom_left)
		item.melee_attack_chain(dummy, bag)
		TEST_ASSERT_EQUAL(item.loc, bag, "[item_type] was unable to be inserted into a backpack on click while off combat mode")
