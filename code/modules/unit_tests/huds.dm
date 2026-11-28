/// Tests huds are applied and removed correctly when relevant traits are added/removed
/datum/unit_test/huds

/datum/unit_test/huds/Run()
	var/datum/atom_hud/testhud = GLOB.huds[GLOB.trait_to_hud[TRAIT_SECURITY_HUD]]
	var/mob/living/carbon/human/consistent/dummy = allocate(__IMPLIED_TYPE__)

	ADD_TRAIT(dummy, TRAIT_SECURITY_HUD, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!!testhud.hud_users_all_z_levels[dummy], "HUD not applied when trait of HUD was added")

	ADD_TRAIT(dummy, TRAIT_BLOCK_SECHUD, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!testhud.hud_users_all_z_levels[dummy], "HUD not removed when trait blocking HUD was added")

	REMOVE_TRAIT(dummy, TRAIT_BLOCK_SECHUD, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!!testhud.hud_users_all_z_levels[dummy], "HUD not reapplied when trait blocking HUD was removed")

	REMOVE_TRAIT(dummy, TRAIT_SECURITY_HUD, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!testhud.hud_users_all_z_levels[dummy], "HUD not removed when trait of HUD was removed")

/datum/unit_test/map_popup_plane_reuse/Run()
	var/mob/living/carbon/human/consistent/viewer = allocate(__IMPLIED_TYPE__)
	var/datum/hud/human/viewing_hud = allocate(__IMPLIED_TYPE__, viewer)
	var/atom/movable/screen/map_view/popup = allocate(__IMPLIED_TYPE__)
	popup.generate_view("popup_test_map")

	var/group_key = PLANE_GROUP_POPUP_WINDOW(popup)
	var/datum/plane_master_group/popup/original = allocate(__IMPLIED_TYPE__, group_key, popup.assigned_map)
	original.attach_to(viewing_hud)
	TEST_ASSERT_EQUAL(length(popup.viewers_to_huds), 0, "Simulate a HUD with planes but no recorded viewer.")
	TEST_ASSERT_EQUAL(popup.get_or_create_popup_planes(viewing_hud), original, "Reopening a known popup must reuse the registered planes.")
	TEST_ASSERT_EQUAL(viewing_hud.get_plane_group(group_key), original, "The original popup group must stay registered.")

	var/datum/weakref/viewer_ref = WEAKREF(viewer)
	popup.viewers_to_huds[viewer_ref] = WEAKREF(viewing_hud)
	popup.remove_viewer_hud(viewer_ref)
	TEST_ASSERT_NULL(viewing_hud.get_plane_group(group_key), "Removing the viewer must release its popup group.")
	TEST_ASSERT_EQUAL(length(popup.viewers_to_huds), 0, "Removing the viewer must clear the HUD record.")

///We're gonna give every HUD type to a mob to see if they are missing action intent/health doll.
///This destroys the HUD of the mob we're using (but it doesn't matter cause it's a test)
/datum/unit_test/verify_basic_huds

/datum/unit_test/verify_basic_huds/Run()
	for(var/mob/living/basic/mobs as anything in subtypesof(/mob/living/basic))
		if(mobs::abstract_type == mobs)
			continue
		var/mob/living/basic/dummy = allocate(mobs)
		var/mob_hud_type = mobs::hud_type
		var/datum/hud/initialized_hud = new mob_hud_type(dummy)
		//mobs that don't use combat mode don't need it.
		var/atom/movable/screen/action_intent = initialized_hud.screen_objects[HUD_MOB_INTENTS]
		if(!HAS_TRAIT(dummy, TRAIT_COMBAT_MODE_LOCK) && isnull(action_intent))
			TEST_FAIL("[dummy] using [initialized_hud.type] does not have an Action Intent.")
		//Mobs that need a health indicator should have at least a healthdoll or healths.
		var/atom/movable/screen/healthdoll/healthdoll = initialized_hud.screen_objects[HUD_MOB_HEALTHDOLL]
		var/atom/movable/screen/healths/healths = initialized_hud.screen_objects[HUD_MOB_HEALTH]
		if(initialized_hud.needs_health_indicator && isnull(healthdoll) && isnull(healths))
			TEST_FAIL("[dummy] using [initialized_hud.type] does not have a Health Doll or Health HUD.")
		//Because we're not setting hud_used, the HUD doesn't delete with the mob, let's clear it here.
		qdel(initialized_hud)

/datum/unit_test/cyberpunk_aimed_jump/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/aim = get_step(start, EAST)
	var/turf/landing = get_step(aim, EAST)
	var/mob/living/carbon/human/consistent/jumper = allocate(__IMPLIED_TYPE__, start)
	var/datum/hud/human/test_hud = allocate(__IMPLIED_TYPE__, jumper)
	jumper.set_hud_used(test_hud)
	jumper.move_intent = MOVE_INTENT_WALK
	jumper.setDir(NORTH)

	var/atom/movable/screen/cp13_jump/button = test_hud.screen_objects[HUD_MOB_CP13_JUMP]
	TEST_ASSERT(istype(button) && button.cp13_frame, "The human HUD must display an independent jump button.")
	jumper.ClickOn(aim, "middle=1;button=middle")
	TEST_ASSERT_EQUAL(jumper.loc, start, "Regular middle click must not trigger a jump.")

	button.set_armed(TRUE)
	TEST_ASSERT_EQUAL(button.cp13_frame_state, "active", "The jump mode must be visible on the button.")
	button.set_armed(FALSE)
	TEST_ASSERT_EQUAL(button.cp13_frame_state, "idle", "Cancelling must clear the active frame.")

	button.set_armed(TRUE)
	jumper.next_click = world.time - 1
	jumper.ClickOn(aim, "middle=1;button=middle;shift=1")
	TEST_ASSERT(!button.armed && button.cp13_frame_state == "idle", "The first aimed click must consume jump mode.")
	sleep(0.2 SECONDS)
	TEST_ASSERT_EQUAL(jumper.loc, landing, "Jump in the cursor direction regardless of initial facing.")

/datum/unit_test/cyberpunk_stealth_button/Run()
	var/mob/living/carbon/human/consistent/pawn = allocate(__IMPLIED_TYPE__)
	var/datum/hud/human/test_hud = allocate(__IMPLIED_TYPE__, pawn)
	pawn.set_hud_used(test_hud)
	var/atom/movable/screen/cp13_stealth/button = test_hud.screen_objects[HUD_MOB_CP13_STEALTH]
	TEST_ASSERT(istype(button) && button.cp13_frame, "The human HUD must display a stealth control.")
	TEST_ASSERT_EQUAL(button.cp13_frame_state, "idle", "The button must start inactive.")

	pawn.toggle_stealth_mode()
	TEST_ASSERT(pawn.stealth_mode && button.cp13_frame_state == "active", "Entering stealth must highlight the button.")

	pawn.reveal_from_stealth_attack()
	TEST_ASSERT(!pawn.stealth_mode && button.cp13_frame_state == "idle", "An attack that reveals the player must clear the highlight.")
