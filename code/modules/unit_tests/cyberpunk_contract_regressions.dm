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

/datum/unit_test/cyberpunk_contract_found_object/Run()
	var/mob/living/carbon/human/consistent/creator = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	creator.real_name = "Delivery test creator"
	var/mob/living/carbon/human/consistent/contractor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.id = -1238
	contract.creator_character_key = contract.user_character_key(creator)
	contract.contract_type = CYBERPUNK_CONTRACT_DELIVERY
	contract.status = CYBERPUNK_CONTRACT_ACCEPTED
	contract.contractor_character_key = contract.user_character_key(contractor)
	contract.creator_confirm_required = TRUE
	var/datum/cyberpunk_contract_condition/delivery/condition = allocate(__IMPLIED_TYPE__)
	condition.target_kind = "object"
	condition.target_text = "screwdriver"
	condition.destination_kind = "coordinates"
	condition.target_x = contractor.x
	condition.target_y = contractor.y
	condition.target_z = contractor.z
	contract.completion_conditions += condition
	var/obj/item/screwdriver/deliverable = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/obj/item/wrench/wrong_item = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(!contract.can_confirm_completion(creator), "The creator must not confirm an undelivered contract.")
	TEST_ASSERT(!condition.record_item(contract, contractor, wrong_item), "A different tool must not satisfy the named delivery.")
	TEST_ASSERT(!condition.record_item(contract, contractor, deliverable), "The matching object must reach the requested coordinates.")
	deliverable.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT(contract.check_nearby_target(contractor), "A matching unreserved item at its destination must be deliverable as an object.")
	TEST_ASSERT_EQUAL(contract.delivered_amount, 1, "The delivery must be recorded before manual confirmation.")
	TEST_ASSERT_EQUAL(contract.status, CYBERPUNK_CONTRACT_ACCEPTED, "A delivery requiring confirmation must remain accepted until confirmed.")
	TEST_ASSERT(contract.can_confirm_completion(creator), "The creator may confirm a recorded delivery.")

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

/datum/unit_test/cyberpunk_wardrobe_uniform_sprite/Run()
	var/mob/living/carbon/human/wearer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/under/uniform = allocate(/obj/item/clothing/under/color/white)
	wearer.physique = MALE
	var/list/design = uniform.cyberpunk_capture_wardrobe_design()
	design["item_icon"] = "495:#b03030"
	design["directions"]["south"] = "495:#3080b0"
	TEST_ASSERT(uniform.cyberpunk_apply_design(design), "The saved design must apply to the uniform.")
	TEST_ASSERT(uniform.icon_state != uniform.worn_icon_state, "The item and worn sprites must have distinct states.")

	wearer.equip_to_slot(uniform, ITEM_SLOT_ICLOTHING)
	wearer.update_worn_undersuit()
	var/mutable_appearance/uniform_overlay = wearer.overlays_standing[UNIFORM_LAYER]
	TEST_ASSERT_NOTNULL(uniform_overlay, "The uniform must create an overlay on the wearer.")
	TEST_ASSERT_EQUAL(uniform_overlay.icon_state, uniform.worn_icon_state, "The wearer must render the worn sprite, even with a custom inventory sprite.")

/datum/unit_test/cyberpunk_active_module_cell/Run()
	var/mob/living/carbon/human/wearer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/suit/armor/vest/cyberpunk/anti_energy/vest = allocate(__IMPLIED_TYPE__)
	var/datum/cyberpunk_item_module/grounding_bus/bus = locate() in vest.cyberpunk_modules
	TEST_ASSERT_NOTNULL(bus, "The anti-energy vest must have a grounding bus.")
	var/datum/action/item_action/cyberpunk_active_module/action = bus.active_action
	TEST_ASSERT_NOTNULL(action, "The grounding bus must create an action.")
	TEST_ASSERT_EQUAL(length(vest.actions), 1, "The passive modules must not create buttons.")
	TEST_ASSERT_NULL(action.owner, "An unworn vest must not grant an action.")
	wearer.equip_to_slot(vest, ITEM_SLOT_OCLOTHING)
	TEST_ASSERT_EQUAL(action.owner, wearer, "The wearer must receive the grounding pulse action.")
	TEST_ASSERT(!action.Trigger(wearer), "The action must require an installed cell.")

	var/obj/item/stock_parts/power_store/cell/cell = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(wearer.put_in_active_hand(cell), "The user must be able to hold the cell.")
	TEST_ASSERT(vest.try_install_cyberpunk_module_cell(wearer), "The active-hand cell must fit the vest.")
	var/full_charge = cell.charge
	var/charge_cost = bus.get_active_charge_cost()
	cell.charge = charge_cost - 1
	TEST_ASSERT(!action.Trigger(wearer), "Insufficient charge must prevent activation.")
	TEST_ASSERT_EQUAL(cell.charge, charge_cost - 1, "A failed activation must preserve the remaining charge.")

	cell.charge = full_charge
	TEST_ASSERT(action.Trigger(wearer), "A charged cell must allow activation from the HUD action.")
	TEST_ASSERT_EQUAL(cell.charge, full_charge - charge_cost, "Successful activation must consume one charge cost.")
	TEST_ASSERT(!action.Trigger(wearer), "The cooldown must still prevent a second activation.")
	TEST_ASSERT_EQUAL(cell.charge, full_charge - charge_cost, "The cooldown must prevent a second charge cost.")
	TEST_ASSERT(vest.eject_cyberpunk_module_cell(wearer), "The vest must release the same cell.")
	TEST_ASSERT_EQUAL(cell.loc, wearer, "The ejected cell must be returned to the user.")
	wearer.dropItemToGround(vest)
	TEST_ASSERT_NULL(action.owner, "Dropping the vest must remove the action.")
	TEST_ASSERT(wearer.put_in_hands(vest), "The wearer must be able to pick the vest back up.")
	TEST_ASSERT_EQUAL(action.owner, wearer, "A held vest must grant its action.")
	TEST_ASSERT(vest.remove_cyberpunk_module(bus, wearer), "The active module must be removable.")
	TEST_ASSERT(QDELETED(action) && !(action in wearer.actions), "Removing the module must delete its action.")


/datum/unit_test/cyberpunk_corporate_dismissal/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	var/mob/living/carbon/human/consistent/representative = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/employee = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	representative.mind_initialize()
	employee.mind_initialize()
	TEST_ASSERT(corporation.register_employee(representative, appointment = TRUE, give_service_chip = FALSE), "The representative needs a personnel record.")
	TEST_ASSERT(corporation.register_employee(employee, appointment = TRUE, give_service_chip = FALSE), "The employee needs a distinct personnel record.")
	var/list/representative_record = corporation.get_employee(representative)
	representative_record["class"] = "representative"
	representative_record["clearance"] = CYBERPUNK_CORP_ALL_ACCESS
	var/employee_key = corporation.get_employee_key(employee)
	TEST_ASSERT(corporation.change_employee_access(representative, representative, employee_key, CYBERPUNK_CORP_TECHNICAL, TRUE), "A representative can issue technical access.")
	TEST_ASSERT(corporation.has_technical_policy_access(employee, "specialist"), "The issued policy is effective.")
	TEST_ASSERT(corporation.change_employee_access(representative, representative, employee_key, CYBERPUNK_CORP_GUEST, FALSE), "Guest access can be revoked separately.")
	TEST_ASSERT(corporation.has_technical_policy_access(employee, "specialist"), "Revoking guest access must preserve technical access.")
	TEST_ASSERT(corporation.remove_employee(employee_key, representative), "The representative can dismiss the employee.")
	TEST_ASSERT(!corporation.has_technical_policy_access(employee, "specialist"), "Dismissal must immediately revoke technical access.")
	TEST_ASSERT(!corporation.register_employee(employee, appointment = TRUE, give_service_chip = FALSE), "Opening a terminal must not restore a dismissed appointment.")

/datum/unit_test/cyberpunk_corporate_visit_overlap/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_STARLIGHT)
	var/mob/living/carbon/human/consistent/contractor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	contractor.mind_initialize()
	var/visitor_key = corporation.get_employee_key(contractor)
	var/first_deadline = world.time + 5 MINUTES
	var/second_deadline = world.time + 10 MINUTES
	corporation.update_contract_visit(visitor_key, "first", first_deadline)
	corporation.update_contract_visit(visitor_key, "second", second_deadline)
	corporation.expire_contract_visit(visitor_key, "first", first_deadline)
	TEST_ASSERT(corporation.has_contract_visit(contractor), "Closing one contract must preserve the other visit.")
	TEST_ASSERT(!corporation.has_technical_policy_access(contractor, "specialist"), "Temporary visit must not authorize technical areas.")
	corporation.expire_contract_visit(visitor_key, "second", second_deadline)
	TEST_ASSERT(!corporation.has_contract_visit(contractor), "No visit should survive after the last pass expires.")


/datum/unit_test/cyberpunk_representative_program_access/Run()
	var/static/list/representative_jobs = list(
		/datum/job/cyberpunk/corporate/benn_representative = CYBERPUNK_CORP_BENN,
		/datum/job/cyberpunk/corporate/ryaznov_representative = CYBERPUNK_CORP_RYAZNOV,
		/datum/job/cyberpunk/corporate/starlight_representative = CYBERPUNK_CORP_STARLIGHT,
	)
	for(var/job_type in representative_jobs)
		var/datum/job/job = allocate(job_type)
		var/mob/living/carbon/human/consistent/representative = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
		representative.mind_initialize()
		representative.mind.set_assigned_role(job)
		var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, representative_jobs[job_type])
		TEST_ASSERT(corporation.register_employee(representative, give_service_chip = FALSE), "[job_type] must register in the correct corporation.")
		TEST_ASSERT_EQUAL(corporation.personnel_clearance(representative), CYBERPUNK_CORP_ALL_ACCESS, "[job_type] must be able to open Personnel.")
		TEST_ASSERT(corporation.can_manage(representative), "[job_type] must be able to open Dispatch and Corporate Delivery.")

/datum/unit_test/cyberpunk_painkiller_priority/Run()
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	ADD_TRAIT(patient, TRAIT_ANALGESIA, TRAIT_SOURCE_UNIT_TESTS)
	patient.reagents.add_reagent(/datum/reagent/medicine/granibitaluri, 5, no_react = TRUE)
	patient.reagents.add_reagent(/datum/reagent/medicine/morphine, 5, no_react = TRUE)
	patient.reagents.add_reagent(/datum/reagent/medicine/adminordrazine, 5, no_react = TRUE)
	var/datum/reagent/weak_painkiller = patient.reagents.has_reagent(/datum/reagent/medicine/granibitaluri)
	var/datum/reagent/strong_painkiller = patient.reagents.has_reagent(/datum/reagent/medicine/morphine)
	var/datum/reagent/instant_painkiller = patient.reagents.has_reagent(/datum/reagent/medicine/adminordrazine)
	TEST_ASSERT(weak_painkiller && strong_painkiller && instant_painkiller, "All three reagents must be present.")
	TEST_ASSERT_EQUAL(patient.get_medical_painkiller_strength(), PAINKILLER_STRONG, "Without metabolizing drugs, analgesia supplies the fallback strength.")
	weak_painkiller.metabolizing = TRUE
	TEST_ASSERT_EQUAL(patient.get_medical_painkiller_strength(), PAINKILLER_WEAK, "A metabolizing weak drug must still take precedence over the trait fallback.")
	strong_painkiller.metabolizing = TRUE
	TEST_ASSERT_EQUAL(patient.get_medical_painkiller_strength(), PAINKILLER_STRONG, "A metabolizing strong drug must take precedence over weak drugs.")
	instant_painkiller.metabolizing = TRUE
	TEST_ASSERT_EQUAL(patient.get_medical_painkiller_strength(), PAINKILLER_INSTANT, "Instant relief must win even when added after weaker drugs.")

/datum/unit_test/cyberpunk_contract_item_requirements/Run()
	for(var/item_type in list(/obj/item/reagent_containers/cup/glass/bottle/beer, /obj/item/reagent_containers/cup/soda_cans/beer))
		var/list/beer = cyberpunk_contract_item_requirements(item_type)
		TEST_ASSERT(!beer["quality"], "Space beer has no variable quality requirement.")
		TEST_ASSERT(!beer["condition"], "Bottle or can wear must not be a requirement for the beverage.")
		TEST_ASSERT(!length(beer["rarities"]), "Space beer must not offer a rarity selector.")

	var/list/ore = cyberpunk_contract_item_requirements(/obj/item/stack/ore/iron)
	TEST_ASSERT(ore["quality"], "Ore must retain its variable material quality.")
	TEST_ASSERT(!ore["condition"], "A stack of ore must not get a durability requirement.")

	var/datum/cyberpunk_contract_condition/delivery/condition = allocate(__IMPLIED_TYPE__)
	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__)
	condition.minimum_condition = 50
	TEST_ASSERT(condition.item_meets_requirements(tool), "A sound tool must satisfy the condition threshold.")
	tool.update_integrity(round(tool.max_integrity * 0.25))
	TEST_ASSERT(!condition.item_meets_requirements(tool), "A damaged tool must fail the condition threshold.")

/datum/unit_test/cyberpunk_disposable_datum_references/Run()
	var/datum/probe = new
	var/ref_count_before = refcount(probe)
	qdel(probe)
	TEST_ASSERT_EQUAL(refcount(probe), ref_count_before + 1, "Disposing a plain datum must retain only the garbage queue reference.")
