///Tests all projectiles that none of them are phasing.
/datum/unit_test/projectile_movetypes

/datum/unit_test/projectile_movetypes/Run()
	for(var/obj/projectile/projectile as anything in typesof(/obj/projectile))
		if(initial(projectile.movement_type) & PHASING)
			TEST_FAIL("[projectile] has default movement type PHASING. Piercing projectiles should be done using the projectile piercing system, not movement_types!")

///Shoots a victim with a gun to ensure the gun properly loads and the victim take the correct amount of damage.
/datum/unit_test/gun_go_bang

/datum/unit_test/gun_go_bang/Run()
	// test is for a ballistic gun that starts loaded + chambered
	var/obj/item/gun/ballistic/test_gun = allocate(/obj/item/gun/ballistic/automatic/pistol)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human/consistent)
	ADD_TRAIT(victim, TRAIT_PIERCEIMMUNE, INNATE_TRAIT) // So the human isn't randomly affected by shrapnel
	test_gun.can_misfire = FALSE //just in case

	var/obj/item/ammo_casing/loaded_casing = test_gun.chambered
	TEST_ASSERT(loaded_casing, "Gun started without round chambered, should be loaded")
	var/obj/projectile/loaded_bullet = loaded_casing.loaded_projectile
	TEST_ASSERT(loaded_bullet, "Ammo casing has no loaded bullet")

	gunner.put_in_hands(test_gun, forced=TRUE)
	gunner.set_combat_mode(FALSE) // just to make sure we know we're not trying to pistol-whip them
	var/expected_damage = loaded_bullet.damage
	loaded_bullet.def_zone = BODY_ZONE_CHEST
	var/did_we_shoot = test_gun.melee_attack_chain(gunner, victim)
	TEST_ASSERT(did_we_shoot, "Gun does not appeared to have successfully fired.")
	TEST_ASSERT_EQUAL(victim.get_brute_loss(), expected_damage, "Victim took incorrect amount of damage, expected [expected_damage], got [victim.get_brute_loss()].")

	var/obj/item/bodypart/expected_part = victim.get_bodypart(BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(expected_part.brute_dam, expected_damage, "Intended bodypart took incorrect amount of damage, either it hit another bodypart or armor was incorrectly applied. Expected [expected_damage], got [expected_part.brute_dam].")

/datum/unit_test/cyberpunk_revolver_cylinder/Run()
	var/turf/test_floor = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/gunner = allocate(__IMPLIED_TYPE__, test_floor)
	var/obj/item/gun/ballistic/revolver/cyberpunk/frame = allocate(__IMPLIED_TYPE__, test_floor)
	TEST_ASSERT_NULL(frame.magazine, "A bare frame must start without a cylinder.")
	frame.process_fire(gunner, gunner)
	TEST_ASSERT_NULL(frame.chambered, "Dry firing a frame without a cylinder must leave the chamber empty.")

	var/obj/item/gun/ballistic/revolver/cyberpunk/sentinel/sentinel = allocate(__IMPLIED_TYPE__, test_floor)
	TEST_ASSERT_NOTNULL(sentinel.magazine, "The Sentinel must spawn with its cylinder installed.")
	TEST_ASSERT_EQUAL(sentinel.magazine.caliber, CALIBER_357, "The Sentinel must use the .357 cylinder.")
	TEST_ASSERT_EQUAL(sentinel.get_ammo(), 0, "Installing a cylinder cannot also create ammunition.")

	var/obj/item/gun/ballistic/revolver/cyberpunk/bruiser/bruiser = allocate(__IMPLIED_TYPE__, test_floor)
	var/obj/item/ammo_box/magazine/cylinder = bruiser.magazine
	TEST_ASSERT_NOTNULL(cylinder, "The Bruiser must spawn with its cylinder installed.")
	TEST_ASSERT_EQUAL(cylinder.caliber, CALIBER_50AE, "The Bruiser must use the .50 AE cylinder.")
	var/obj/item/ammo_casing/a50ae/round = allocate(__IMPLIED_TYPE__, test_floor)
	TEST_ASSERT(bruiser.load_gun(round, gunner), "The empty .50 AE cylinder must accept a round.")
	bruiser.recalculate_cyberpunk_weapon_stats()
	TEST_ASSERT_EQUAL(bruiser.magazine, cylinder, "Recalculating weapon stats must retain the matching cylinder.")
	TEST_ASSERT_EQUAL(round.loc, cylinder, "Recalculating weapon stats must retain loaded ammunition.")

	bruiser.cyberpunk_weapon_assembled = FALSE
	var/datum/cyberpunk_item_module/cylinder_357/replacement = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(bruiser.install_cyberpunk_module(replacement, gunner), "An unlocked frame must accept a replacement cylinder.")
	TEST_ASSERT_NOTNULL(bruiser.magazine, "The replacement cylinder must be installed.")
	TEST_ASSERT_EQUAL(bruiser.magazine.caliber, CALIBER_357, "The new module must set the working caliber.")
	TEST_ASSERT_EQUAL(round.loc, test_floor, "Replacing the cylinder must eject its ammunition.")
	TEST_ASSERT_EQUAL(bruiser.get_ammo(), 0, "The replacement cylinder must start empty.")
