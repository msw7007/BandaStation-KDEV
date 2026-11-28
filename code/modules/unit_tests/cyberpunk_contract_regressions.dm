/datum/unit_test/cyberpunk_contract_cargo_binding/Run()
	var/mob/living/carbon/human/consistent/contractor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.id = -1234
	contract.status = CYBERPUNK_CONTRACT_ACCEPTED
	contract.contractor_character_key = contract.user_character_key(contractor)
	contract.creator_confirm_required = TRUE
	var/datum/cyberpunk_contract_condition/delivery/condition = allocate(__IMPLIED_TYPE__)
	condition.destination_kind = "coordinates"
	condition.target_x = contractor.x
	condition.target_y = contractor.y
	condition.target_z = contractor.z
	contract.completion_conditions += condition
	var/obj/item/original = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/replacement = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	original.cyberpunk_contract_id = contract.id
	contract.delivery_items += original
	contractor.put_in_active_hand(replacement)
	TEST_ASSERT(!contract.mark_held_item(contractor), "A contractor must not replace reserved cargo.")
	replacement.cyberpunk_contract_id = contract.id
	TEST_ASSERT(!condition.record_item(contract, contractor, replacement), "A forged tag must not authorize another item.")
	TEST_ASSERT(condition.record_item(contract, contractor, original), "The original cargo must remain deliverable.")

/datum/unit_test/cyberpunk_contract_cargo_cleanup/Run()
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.id = -1236
	contract.contract_type = CYBERPUNK_CONTRACT_DELIVERY
	contract.creator_character_key = "contract_cleanup_test_[REF(src)]"
	var/datum/cyberpunk_contract_condition/delivery/delivery = allocate(__IMPLIED_TYPE__)
	var/obj/item/delivery_cargo = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	delivery_cargo.cyberpunk_contract_id = contract.id
	contract.track_delivery_item(delivery_cargo)
	contract.completion_conditions += delivery

	var/datum/cyberpunk_contract_condition/guard/guard = allocate(__IMPLIED_TYPE__)
	var/obj/item/guarded_cargo = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	guarded_cargo.cyberpunk_contract_id = contract.id
	guard.guard_kind = "cargo"
	guard.protected_ref = REF(guarded_cargo)
	contract.completion_conditions += guard

	contract.clear_delivery_tracking()
	TEST_ASSERT_EQUAL(length(contract.delivery_items), 0, "Closing the contract must stop tracking delivery cargo.")
	TEST_ASSERT(!delivery_cargo.cyberpunk_contract_id, "Closing the contract must clear the delivery tag.")
	TEST_ASSERT(!guarded_cargo.cyberpunk_contract_id, "Cleanup must reach the guarded item even when a delivery condition comes first.")

/datum/unit_test/cyberpunk_contract_missing_recipient/Run()
	var/mob/living/carbon/human/consistent/creator = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.creator_character_key = contract.user_character_key(creator)
	var/datum/cyberpunk_contract_condition/delivery/condition = allocate(__IMPLIED_TYPE__)
	condition.destination_kind = "recipient"
	condition.destination_text = "nonexistent_contract_recipient_987654321"
	var/obj/item/cargo = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(!condition.item_at_destination(contract, cargo, creator), "A missing recipient must not fall back to the creator.")
	TEST_ASSERT_NULL(condition.get_ai_destination(contract), "AI delivery must use the same recipient rule.")

/datum/unit_test/cyberpunk_contract_guard_binding/Run()
	var/mob/living/carbon/human/consistent/contractor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.id = -1235
	contract.contract_type = CYBERPUNK_CONTRACT_GUARD
	contract.status = CYBERPUNK_CONTRACT_ACCEPTED
	contract.contractor_character_key = contract.user_character_key(contractor)
	var/datum/cyberpunk_contract_condition/guard/condition = allocate(__IMPLIED_TYPE__)
	condition.guard_kind = "area"
	contract.completion_conditions += condition
	var/obj/item/replacement = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	contractor.put_in_active_hand(replacement)
	TEST_ASSERT(!contract.mark_held_item(contractor), "Guarding an area must not be replaceable with a held item.")
	TEST_ASSERT_EQUAL(condition.guard_kind, "area", "The original guard kind must be preserved.")
	TEST_ASSERT_NULL(condition.protected_ref, "Marking must not assign a new protected target.")

/datum/unit_test/cyberpunk_contract_penalty_debt/Run()
	var/datum/bank_account/debtor = allocate(__IMPLIED_TYPE__, "Contract debtor", null, 1, FALSE)
	var/datum/bank_account/creditor = allocate(__IMPLIED_TYPE__, "Contract creditor", null, 1, FALSE)
	creditor.account_id = "contract_test_[REF(src)]"
	SSeconomy.get_bank_accounts()["[creditor.account_id]"] = creditor
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.penalty = 100
	debtor.account_balance = 25
	contract.charge_penalty(debtor, creditor, "unit test")
	var/paid_immediately = creditor.account_balance
	var/debt_recorded = debtor.account_debt
	debtor.account_balance = 75
	debtor.pay_debt(75)
	var/paid_total = creditor.account_balance
	var/outstanding = contract.penalty_outstanding
	var/list/bank_registry = SSeconomy.get_bank_accounts()
	bank_registry -= "[creditor.account_id]"
	TEST_ASSERT_EQUAL(paid_immediately, 25, "Available funds must be paid immediately.")
	TEST_ASSERT_EQUAL(debt_recorded, 75, "The unpaid balance must become bank debt.")
	TEST_ASSERT_EQUAL(paid_total, 100, "Debt collection must pay the contractual creditor.")
	TEST_ASSERT_EQUAL(outstanding, 0, "The claim must be fully settled.")
	TEST_ASSERT_EQUAL(debtor.account_debt, 0, "The bank debt must be fully settled.")
	TEST_ASSERT(!length(debtor.cyberpunk_contract_debts), "Settled claims must be removed.")

/datum/unit_test/cyberpunk_business_vendor_empty_categories/Run()
	var/obj/machinery/vending/tool/cyberpunk_business/vendor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(vendor.has_business_vending_module(), "Empty categories must not interrupt business vendor initialization.")
	TEST_ASSERT_EQUAL(length(vendor.product_records), 3, "The test vendor must offer its three standard products.")
	for(var/datum/data/vending_product/product as anything in vendor.product_records)
		TEST_ASSERT_EQUAL(product.amount, 0, "The business vendor starts empty for warehouse testing.")
		TEST_ASSERT_EQUAL(product.max_amount, vendor.products[product.product_path], "An empty business vendor must still have space for warehouse stock.")
	var/obj/item/vending_refill/youtool/refill = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(vendor.restock(refill) > 0, "An ordinary refill must work when both optional categories are absent.")

/datum/unit_test/cyberpunk_warehouse_surplus_limit/Run()
	var/datum/cyberpunk_business/business = allocate(__IMPLIED_TYPE__)
	business.add_stock("cable", 11)
	business.set_stock_item_type("cable", /obj/item/stack/cable_coil)
	business.warehouse_surplus_percent = 0
	TEST_ASSERT_EQUAL(business.get_sellable_stock_amount("cable"), 0, "A disabled listing must reserve all stock.")
	business.warehouse_surplus_percent = 50
	TEST_ASSERT_EQUAL(business.get_sellable_stock_amount("cable"), 5, "A fractional unit must not exceed the sale limit.")
	business.warehouse_surplus_percent = 100
	TEST_ASSERT_EQUAL(business.get_sellable_stock_amount("cable"), 11, "A full listing may offer all units.")

/datum/unit_test/cyberpunk_machine_part_persistence/Run()
	var/turf/test_floor = run_loc_floor_bottom_left
	var/obj/machinery/reagentgrinder/original = allocate(__IMPLIED_TYPE__, test_floor)
	var/datum/stock_part/servo/old_part = locate() in original.component_parts
	TEST_ASSERT_NOTNULL(old_part, "The machine must start with a servo.")
	var/datum/stock_part/servo/upgrade = GLOB.stock_part_datums[/datum/stock_part/servo/tier3]
	original.component_parts -= old_part
	original.component_parts += upgrade
	original.cyberpunk_component_wear = list()
	original.cyberpunk_component_wear[upgrade] = 21
	original.recalculate_cyberpunk_machine_wear()
	original.RefreshParts()
	var/list/snapshot = cyberpunk_persistent_capture_movable(original, test_floor, test_floor, null)
	var/list/saved_parts = snapshot["machine_parts"]
	TEST_ASSERT_EQUAL(length(saved_parts), length(original.component_parts), "A snapshot must capture each installed component.")
	var/obj/machinery/reagentgrinder/restored = allocate(__IMPLIED_TYPE__, test_floor)
	TEST_ASSERT(cyberpunk_persistent_restore_machine_parts(restored, saved_parts, null, test_floor, null), "A valid saved part list must restore successfully.")
	TEST_ASSERT(upgrade in restored.component_parts, "The upgraded part must replace the default part.")
	TEST_ASSERT_EQUAL(length(restored.component_parts), length(original.component_parts), "Restoring must not duplicate factory parts.")
	TEST_ASSERT(!QDELETED(restored.circuit) && (restored.circuit in restored.component_parts), "The machine must reference its restored circuit board.")
	TEST_ASSERT_EQUAL(restored.get_cyberpunk_component_wear(upgrade), 21, "The upgraded part must retain its wear.")
	TEST_ASSERT_EQUAL(restored.cyberpunk_machine_wear, 21, "The overall machine state must reflect the restored wear.")
	TEST_ASSERT_EQUAL(restored.speed, upgrade.tier, "The restored part tier must affect processing speed.")

/datum/unit_test/cyberpunk_weapon_progression/Run()
	var/mob/living/carbon/human/shooter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	shooter.mind_initialize()
	var/datum/mind/player = shooter.mind
	var/obj/item/gun/gun = allocate(/obj/item/gun/ballistic/rifle/cyberpunk/marksman)
	var/weapon_skill = SKILL_PRECISE_RANGED
	TEST_ASSERT_EQUAL(gun.get_cyberpunk_weapon_skill(), weapon_skill, "The marksman rifle must train the precise ranged category.")
	var/obj/projectile/bullet/projectile = allocate(/obj/projectile/bullet)
	projectile.firer = shooter
	projectile.fired_from = gun
	projectile.starting = get_turf(shooter)
	projectile.damage = 30
	target.apply_projectile_effects(projectile, BODY_ZONE_CHEST, 0)
	TEST_ASSERT(player.pending_skill_experience[weapon_skill] > 0, "A damaging hit must award experience in the gun's category.")

	var/initial_weapon_points = player.weapon_skill_points
	player.pending_skill_experience[weapon_skill] = ATTRIBUTE_LEVEL_POINT_EXPERIENCE
	TEST_ASSERT(!player.edit_cyberpunk_allocation("adjust_skill_level", weapon_skill, null, 1), "Pending experience must require rest.")
	player.convert_rest_experience()
	TEST_ASSERT(player.edit_cyberpunk_allocation("adjust_skill_level", weapon_skill, null, 1), "Converted experience must unlock the combat point purchase.")
	var/datum/mind/draft = player.get_cyberpunk_allocation_view()
	TEST_ASSERT_EQUAL(draft.weapon_skill_points, initial_weapon_points - 1, "The draft must spend one combat point.")
	TEST_ASSERT_EQUAL(player.weapon_skill_points, initial_weapon_points, "The live point balance must stay intact until confirmation.")
	TEST_ASSERT(player.confirm_cyberpunk_allocation(), "The unlocked draft should confirm.")
	TEST_ASSERT_EQUAL(player.weapon_skill_points, initial_weapon_points - 1, "Confirmation must debit the live combat point pool.")
	TEST_ASSERT_EQUAL(player.get_character_skill_level(weapon_skill), 1, "Confirmation must advance the weapon skill.")
	TEST_ASSERT(!player.edit_cyberpunk_allocation("adjust_skill_level", weapon_skill, null, -1), "A confirmed rank cannot be refunded.")

/datum/unit_test/cyberpunk_emote_overlay/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/bodypart/head = human.get_bodypart(BODY_ZONE_HEAD)
	var/datum/bodypart_overlay/simple/emote/cry/tears = human.give_emote_overlay(/datum/bodypart_overlay/simple/emote/cry)
	TEST_ASSERT_NOTNULL(tears, "Giving an emote overlay must return an instance so it can be deleted later.")
	TEST_ASSERT(tears in head.bodypart_overlays, "The instance must be attached to the head.")
	TEST_ASSERT(head.generate_icon_key(), "A face with tears must have a valid icon cache key.")
	var/datum/bodypart_overlay/duplicate_tears = human.give_emote_overlay(/datum/bodypart_overlay/simple/emote/cry)
	TEST_ASSERT_NULL(duplicate_tears, "A repeated emote must not attach a duplicate.")
	qdel(tears)
	TEST_ASSERT(!(locate(/datum/bodypart_overlay/simple/emote/cry) in head.bodypart_overlays), "Expiring tears must remove the overlay from the head.")
	TEST_ASSERT(head.generate_icon_key(), "The cache key must still render after the overlay expires.")
