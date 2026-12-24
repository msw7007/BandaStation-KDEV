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

/// Build the actual HUD without requiring a connected client in CI.
/datum/storage/proc/cp13_test_open_grid(mob/user)
	var/datum/storage_interface/window = new storage_type('icons/hud/screen_midnight.dmi', src, user)
	LAZYSET(storage_interfaces, user, window)
	user.active_storage = src
	orient_storage()
	return window

/datum/unit_test/cp13_grid_placement/Run()
	var/turf/floor_tile = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/user = allocate(__IMPLIED_TYPE__, floor_tile)
	var/datum/hud/human/test_hud = allocate(__IMPLIED_TYPE__, user)
	user.set_hud_used(test_hud)
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, floor_tile)
	var/obj/item/storage/medkit/regular/kit = allocate(__IMPLIED_TYPE__, floor_tile)
	TEST_ASSERT(user.equip_to_slot_if_possible(bag, ITEM_SLOT_SHOULDER_LEFT) && bag.atom_storage.attempt_insert(kit, user), "Could not nest medkit in equipped backpack.")
	var/datum/storage/grid = kit.atom_storage
	grid.cyberpunk_remove_delay = 0
	grid.cyberpunk_insert_delay = 0
	var/datum/storage_interface/window = grid.cp13_test_open_grid(user)
	// The CP13 close control recolours the stock art without adding a frame.
	TEST_ASSERT(window.closer.icon && !window.closer.icon_state && !window.closer.cp13_frame_file, "Storage retained the old close button or an extra frame.")
	var/icon/close_art = icon(window.closer.icon)
	var/icon/stock_art = icon('icons/hud/screen_midnight.dmi', "storage_close")
	var/recoloured = FALSE
	for(var/x in 1 to stock_art.Width())
		for(var/y in 1 to stock_art.Height())
			var/pixel = close_art.GetPixel(x, y)
			var/original = stock_art.GetPixel(x, y)
			TEST_ASSERT_EQUAL(!!pixel, !!original, "Storage close button silhouette changed at [x],[y].")
			if(pixel != original)
				recoloured = TRUE
	TEST_ASSERT(recoloured, "Storage close button still uses the stock colours.")
	var/obj/item/healthanalyzer/simple/scanner = locate() in kit
	var/obj/item/stack/medical/wrap/gauze/gauze = locate() in kit
	TEST_ASSERT(grid.move_cyberpunk_grid_item(scanner, 4, 3, user) && grid.move_cyberpunk_grid_item(gauze, 1, 3, user), "Could not prepare the two free cells.")
	user.UnarmedAttack(scanner, TRUE)
	TEST_ASSERT(user.get_active_held_item() == scanner, "Could not take analyzer from the nested kit.")
	var/old_usr = usr
	usr = user
	window.cells.MouseMove(null, null, "screen-loc=7:20,4:20")
	var/hint = window.preview.screen_loc
	window.cells.Click(null, null, "left=1;button=left;screen-loc=7:20,4:20")
	usr = old_usr
	grid.orient_storage()
	TEST_ASSERT_EQUAL(hint, "7:16,4:16", "The preview did not reach the last cell.")
	TEST_ASSERT(scanner.loc == kit && scanner.cyberpunk_grid_x == 4 && scanner.cyberpunk_grid_y == 3 && scanner.screen_loc == hint, "Click ignored the chosen cell.")
	TEST_ASSERT(!window.preview.screen_loc && !user.get_active_held_item(), "Successful placement retained a ghost or the held item.")

	user.UnarmedAttack(scanner, TRUE)
	TEST_ASSERT(grid.attempt_hand_insert(scanner, user) && scanner.cyberpunk_grid_x == 4 && scanner.cyberpunk_grid_y == 3, "Normal return forgot the last position.")
	user.UnarmedAttack(scanner, TRUE)
	grid.move_cyberpunk_grid_item(gauze, 4, 3, user)
	window.show_preview(user, scanner, "screen-loc=7:20,4:20")
	var/icon/occupied = icon(window.preview.icon)
	TEST_ASSERT_EQUAL(lowertext(occupied.GetPixel(8, 2)), "#ff334d", "An occupied cell should have a red preview.")
	TEST_ASSERT(!grid.insert_at_cyberpunk_grid(scanner, user, list(4, 3)) && user.is_holding(scanner), "Targeted insertion fell back to a different slot.")
	TEST_ASSERT(grid.attempt_hand_insert(scanner, user) && scanner.cyberpunk_grid_x == 1 && scanner.cyberpunk_grid_y == 1, "Normal return failed to find the first free slot.")
	scanner.cyberpunk_grid_x = gauze.cyberpunk_grid_x
	scanner.cyberpunk_grid_y = gauze.cyberpunk_grid_y
	grid.orient_storage()
	TEST_ASSERT_EQUAL(length(grid.get_cyberpunk_grid_occupied()), grid.get_cyberpunk_used_grid_capacity(), "Refresh retained overlapping footprints.")
	TEST_ASSERT(scanner.screen_loc != gauze.screen_loc, "Different items share a HUD position.")
	usr = user
	window.closer.Click()
	usr = old_usr
	TEST_ASSERT(!user.active_storage && QDELETED(window), "Close did not remove the storage UI.")

/// Exercise the actual drop chain after the client proximity check.
/obj/item/proc/cp13_test_drop_on_grid(atom/target, params)
	base_mouse_drop_handler(target, null, null, params)

/datum/unit_test/cp13_grid_rotation/Run()
	var/turf/floor_tile = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/user = allocate(__IMPLIED_TYPE__, floor_tile)
	var/datum/hud/human/test_hud = allocate(__IMPLIED_TYPE__, user)
	user.set_hud_used(test_hud)
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, floor_tile)
	var/obj/item/part = allocate(__IMPLIED_TYPE__, floor_tile)
	part.cyberpunk_grid_width = 1
	part.cyberpunk_grid_height = 2
	TEST_ASSERT(user.put_in_active_hand(part), "Cannot hold test item.")
	var/datum/storage/grid = bag.atom_storage
	grid.cyberpunk_insert_delay = 0
	var/datum/storage_interface/window = grid.cp13_test_open_grid(user)
	var/old_usr = usr
	usr = user
	window.cells.MouseEntered(null, null, "screen-loc=7:20,6:20")
	var/icon/bad = icon(window.preview.icon)
	window.cells.Click(null, null, "right=1;button=right;screen-loc=7:20,6:20")
	var/icon/good = icon(window.preview.icon)
	window.cells.MouseExited(null, null, "")
	usr = old_usr
	TEST_ASSERT(user.is_holding(part) && part.cyberpunk_grid_rotated, "Right click inserted the item or failed to rotate it.")
	TEST_ASSERT(bad.Width() == 32 && bad.Height() == 64 && good.Width() == 64 && good.Height() == 32, "Preview dimensions did not rotate.")
	TEST_ASSERT(bad.GetPixel(8, 2) != good.GetPixel(8, 2), "Invalid and valid placements have the same outline.")
	TEST_ASSERT(!window.preview.screen_loc, "Cursor exit retained a ghost.")
	TEST_ASSERT(!grid.insert_at_cyberpunk_grid(part, user, list(5, 5)), "Placed outside the right edge.")
	usr = user
	part.cp13_test_drop_on_grid(window.cells, "left=1;screen-loc=7:20,6:20")
	usr = old_usr
	TEST_ASSERT(part.loc == bag && part.cyberpunk_grid_x == 4 && part.cyberpunk_grid_y == 5, "Hand drag ignored its target.")
	grid.cyberpunk_allow_rotation = FALSE
	TEST_ASSERT(!grid.rotate_cyberpunk_grid_item(part, user) && part.cyberpunk_grid_rotated, "Turned an item in a fixed grid.")
	var/obj/item/storage/backpack/other = allocate(__IMPLIED_TYPE__, floor_tile)
	TEST_ASSERT(other.atom_storage.attempt_insert(part, user) && part.cyberpunk_grid_x == 1 && part.cyberpunk_grid_y == 1, "Transfer reused a different bag's position or cleared the destination.")
	TEST_ASSERT(!length(grid.get_cyberpunk_grid_occupied()), "Transfer left stale occupancy.")

	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__, floor_tile)
	var/obj/item/screwdriver/blocker = allocate(__IMPLIED_TYPE__, floor_tile)
	TEST_ASSERT(user.put_in_active_hand(tool), "Cannot hold the second item.")
	grid.cyberpunk_insert_delay = 1 SECONDS
	user.cached_multiplicative_actions_slowdown = 1
	addtimer(CALLBACK(grid, TYPE_PROC_REF(/datum/storage, attempt_insert), blocker, null, FALSE, STORAGE_NOT_LOCKED, FALSE), 2)
	TEST_ASSERT(!grid.insert_at_cyberpunk_grid(tool, user, list(1, 1)) && user.is_holding(tool) && blocker.loc == bag, "A late collision displaced an item.")
	addtimer(CALLBACK(grid, TYPE_PROC_REF(/datum/storage, hide_contents), user), 2)
	TEST_ASSERT(!grid.insert_at_cyberpunk_grid(tool, user, list(3, 1)) && user.is_holding(tool) && !user.active_storage, "Placement survived closing the inventory.")

/datum/unit_test/common_item_inserting

/datum/unit_test/cyberpunk_storage_drag_to_hand/Run()
	var/mob/living/carbon/human/consistent/user = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(user.equip_to_slot_if_possible(bag, ITEM_SLOT_SHOULDER_LEFT), "Could not equip the backpack")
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
