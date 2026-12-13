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

/datum/unit_test/cyberpunk_contract_mining_custody/Run()
	var/mob/living/carbon/human/consistent/creator = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/mob/living/carbon/human/consistent/contractor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	creator.real_name = "Mining test creator"
	contractor.real_name = "Mining test contractor"
	var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
	contract.id = -1240
	contract.creator_character_key = contract.user_character_key(creator)
	contract.contractor_character_key = contract.user_character_key(contractor)
	contract.contract_type = CYBERPUNK_CONTRACT_MINING
	contract.status = CYBERPUNK_CONTRACT_ACCEPTED
	contract.creator_confirm_required = TRUE
	var/datum/cyberpunk_contract_condition/mining/condition = allocate(__IMPLIED_TYPE__)
	var/obj/item/reagent_containers/cup/glass/bottle/beer/beer = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	condition.target_type = beer.type
	contract.completion_conditions += condition
	contractor.put_in_active_hand(beer)

	condition.destination_kind = "zone"
	var/area/other_zone = get_area(locate(1, 1, 1))
	TEST_ASSERT(other_zone && other_zone != get_area(contractor), "The wrong-zone fixture must reference a different area.")
	condition.destination_ref = WEAKREF(other_zone)
	TEST_ASSERT(!contract.submit_held_item(contractor), "A matching bottle outside the specified area must remain in the contractor's hands.")
	condition.destination_ref = WEAKREF(get_area(contractor))
	TEST_ASSERT(contract.submit_held_item(contractor), "An accepted mining contract must take matching beer from the active hand.")
	TEST_ASSERT(!QDELETED(beer) && isnull(beer.loc), "Submission must preserve the original bottle in custody.")
	TEST_ASSERT(!contract.can_collect_submitted_resources(creator), "The bottle must remain in custody while the contract is pending.")
	contract.status = CYBERPUNK_CONTRACT_COMPLETED
	TEST_ASSERT(!contract.collect_submitted_resources(contractor), "Only the orderer may collect the completed order.")
	TEST_ASSERT(contract.collect_submitted_resources(creator), "The orderer must be able to collect the completed order.")
	TEST_ASSERT_EQUAL(beer.loc, creator, "The original submitted bottle must reach the orderer.")
	TEST_ASSERT(!contract.collect_submitted_resources(creator), "Collecting twice must not duplicate cargo.")

/datum/unit_test/cyberpunk_contract_request_two_people/Run()
	var/mob/living/carbon/human/consistent/orderer = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	orderer.real_name = "Request orderer"
	worker.real_name = "Request worker"
	var/datum/job/city_job = SSjob.get_job_type(/datum/job/cyberpunk/city_worker)
	var/datum/bank_account/orderer_account = allocate(__IMPLIED_TYPE__, orderer.real_name, city_job)
	var/datum/bank_account/worker_account = allocate(__IMPLIED_TYPE__, worker.real_name, city_job)
	var/obj/item/card/id/advanced/orderer_id = allocate(__IMPLIED_TYPE__)
	var/obj/item/card/id/advanced/worker_id = allocate(__IMPLIED_TYPE__)
	orderer_id.registered_account = orderer_account
	worker_id.registered_account = worker_account
	orderer.equip_to_slot(orderer_id, ITEM_SLOT_ID)
	worker.equip_to_slot(worker_id, ITEM_SLOT_ID)
	orderer_account.account_balance = 300
	worker_account.account_balance = 50

	var/obj/item/reagent_containers/cup/glass/bottle/beer/beer = allocate(__IMPLIED_TYPE__)
	worker.put_in_active_hand(beer)
	var/list/params = list("contract_type" = CYBERPUNK_CONTRACT_MINING, "title" = "Request two people", "target" = beer.name, "target_type" = "[beer.type]", "destination_kind" = "creator", "payment" = "100", "deposit" = "10")
	var/datum/cyberpunk_contract/contract = SSeconomy.create_cyberpunk_contract(orderer, params)
	TEST_ASSERT_NOTNULL(contract, "An orderer with funding must be able to publish a request.")
	TEST_ASSERT_EQUAL(orderer_account.account_balance, 200, "Publishing reserves the payment.")
	TEST_ASSERT(!contract.accept(orderer), "The orderer cannot take their own request.")
	TEST_ASSERT(contract.accept(worker), "A second participant must be able to accept the request.")
	TEST_ASSERT_EQUAL(worker_account.account_balance, 40, "Accepting reserves the deposit.")
	TEST_ASSERT(!contract.submit_held_item(worker), "A remote worker must not be able to submit to a person.")
	TEST_ASSERT_EQUAL(beer.loc, worker, "A failed remote submission leaves the original item in hand.")
	orderer.forceMove(get_step(worker, EAST))
	TEST_ASSERT(contract.submit_held_item(worker), "A worker next to the orderer must be able to hand in the item.")
	TEST_ASSERT_EQUAL(contract.status, CYBERPUNK_CONTRACT_COMPLETED, "A valid physical hand-off must complete the request.")
	TEST_ASSERT_EQUAL(beer.loc, orderer, "The orderer must receive the original item.")
	TEST_ASSERT_EQUAL(worker_account.account_balance, 150, "Completion pays once and returns the deposit.")
	TEST_ASSERT(!contract.submit_held_item(worker), "The completed request cannot be submitted again.")
	SSeconomy.cyberpunk_contracts -= "[contract.id]"
	qdel(contract)

	var/datum/cyberpunk_contract/expired = SSeconomy.create_cyberpunk_contract(orderer, params)
	TEST_ASSERT_NOTNULL(expired, "A second request must be publishable after the first.")
	TEST_ASSERT(expired.accept(worker), "The second request must be accepted before expiration.")
	expired.timeout_check()
	TEST_ASSERT_EQUAL(expired.status, CYBERPUNK_CONTRACT_FAILED, "A request with no submission must fail at the deadline.")
	TEST_ASSERT_EQUAL(orderer_account.account_balance, 210, "Failure must return the reserved payment and settle the forfeited deposit.")
	SSeconomy.cyberpunk_contracts -= "[expired.id]"
	qdel(expired)

	var/obj/structure/closet/target = allocate(__IMPLIED_TYPE__, get_step(worker, NORTH))
	var/mob/living/carbon/human/consistent/target_person = allocate(__IMPLIED_TYPE__, get_step(worker, NORTH))
	target_person.real_name = "Contract elimination fixture"
	for(var/contract_type in list(CYBERPUNK_CONTRACT_REPAIR, CYBERPUNK_CONTRACT_BUILD, CYBERPUNK_CONTRACT_GUARD, CYBERPUNK_CONTRACT_SABOTAGE, CYBERPUNK_CONTRACT_ELIMINATION, CYBERPUNK_CONTRACT_DELIVERY))
		var/atom/subject = contract_type == CYBERPUNK_CONTRACT_ELIMINATION ? target_person : target
		var/list/next_params = list("contract_type" = contract_type, "title" = "Two people [contract_type]", "target" = subject.name, "target_type" = "[subject.type]", "payment" = "20", "required_percent" = "50")
		if(contract_type == CYBERPUNK_CONTRACT_ELIMINATION)
			next_params["target"] = target_person.real_name
		if(contract_type == CYBERPUNK_CONTRACT_GUARD)
			next_params["target_ref"] = REF(subject)
		if(contract_type == CYBERPUNK_CONTRACT_DELIVERY)
			orderer.put_in_active_hand(beer)
			next_params["reserved_item_ref"] = REF(beer)
			next_params["target_type"] = "[beer.type]"
			next_params["target"] = beer.name
			next_params["destination_kind"] = "creator"
		var/datum/cyberpunk_contract/job = SSeconomy.create_cyberpunk_contract(orderer, next_params)
		TEST_ASSERT_NOTNULL(job, "The orderer must be able to publish [contract_type].")
		TEST_ASSERT(job.accept(worker), "The worker must be able to accept [contract_type].")
		switch(contract_type)
			if(CYBERPUNK_CONTRACT_REPAIR)
				target.update_integrity(target.max_integrity * 0.25)
				TEST_ASSERT(!job.try_record_atom_condition(contract_type, worker, target), "Unrepaired equipment must not qualify.")
				target.repair_damage(target.max_integrity)
				job.try_record_atom_condition(contract_type, worker, target)
			if(CYBERPUNK_CONTRACT_BUILD)
				SSeconomy.record_cyberpunk_contract_construction(worker, target)
			if(CYBERPUNK_CONTRACT_GUARD)
				job.timeout_check()
			if(CYBERPUNK_CONTRACT_SABOTAGE)
				TEST_ASSERT(!job.try_record_atom_condition(contract_type, worker, target), "An undamaged target must not qualify.")
				target.update_integrity(target.max_integrity * 0.25)
				job.try_record_atom_condition(contract_type, worker, target)
			if(CYBERPUNK_CONTRACT_ELIMINATION)
				TEST_ASSERT(!job.try_record_atom_condition(contract_type, worker, subject), "A healthy target must not qualify.")
				target_person.death()
				job.try_record_atom_condition(contract_type, worker, subject)
			if(CYBERPUNK_CONTRACT_DELIVERY)
				orderer.forceMove(run_loc_floor_top_right)
				TEST_ASSERT(orderer.transferItemToLoc(beer, get_turf(worker), animated = FALSE), "The orderer must be able to hand the reserved cargo off.")
				TEST_ASSERT(worker.put_in_active_hand(beer), "The worker must be able to carry the reserved cargo.")
				TEST_ASSERT(!job.submit_held_item(worker), "Reserved cargo is not delivered while it is far from the orderer.")
				worker.forceMove(get_step(orderer, WEST))
				job.submit_held_item(worker)
		TEST_ASSERT_EQUAL(job.status, CYBERPUNK_CONTRACT_COMPLETED, "[contract_type] must reach completion with the actual condition.")
		log_game("CP13 acceptance contract | [contract_type] | published, accepted, completed with separate orderer and worker")
		SSeconomy.cyberpunk_contracts -= "[job.id]"
		qdel(job)

/datum/unit_test/cyberpunk_contract_dropoff_matrix/Run()
	var/mob/living/carbon/human/consistent/orderer = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	orderer.real_name = "Drop-off orderer"
	worker.real_name = "Drop-off worker"
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/turf/lobby = company.get_contract_lobby()
	TEST_ASSERT_NOTNULL(lobby, "The corporate lobby must be mapped.")
	var/turf/endpoint = run_loc_floor_top_right
	var/obj/machinery/vending/selected = allocate(/obj/machinery/vending/custom, endpoint)
	var/turf/recipient_tile = get_step(endpoint, SOUTH)
	var/mob/living/carbon/human/cyberpunk_npc/recipient = allocate(__IMPLIED_TYPE__, recipient_tile)
	var/obj/machinery/vending/other = allocate(/obj/machinery/vending/custom, run_loc_floor_bottom_left)
	TEST_ASSERT(selected.install_cyberpunk_module(allocate(/datum/cyberpunk_machine_module/vending_contract_terminal)), "The selected vendor must be a contract terminal.")
	TEST_ASSERT(other.install_cyberpunk_module(allocate(/datum/cyberpunk_machine_module/vending_contract_terminal)), "A different terminal must not count as the selected vendor.")
	selected.set_machine_stat(selected.machine_stat & ~NOPOWER)
	other.set_machine_stat(other.machine_stat & ~NOPOWER)
	var/list/destinations = list("recipient" = recipient, "terminal" = selected, "zone" = get_area(lobby), "corporate_lobby" = lobby)
	for(var/contract_type in list(CYBERPUNK_CONTRACT_MINING, CYBERPUNK_CONTRACT_DELIVERY))
		for(var/kind in destinations)
			worker.forceMove(run_loc_floor_bottom_left)
			var/atom/destination = destinations[kind]
			var/datum/cyberpunk_contract/contract = allocate(__IMPLIED_TYPE__)
			contract.id = -1250
			contract.contract_type = contract_type
			contract.creator_character_key = contract.user_character_key(orderer)
			contract.contractor_character_key = contract.user_character_key(worker)
			contract.source_corporation = company.id
			contract.status = CYBERPUNK_CONTRACT_ACCEPTED
			contract.creator_confirm_required = TRUE
			var/datum/cyberpunk_contract_condition/dropoff/condition = allocate(contract_type == CYBERPUNK_CONTRACT_MINING ? /datum/cyberpunk_contract_condition/mining : /datum/cyberpunk_contract_condition/delivery)
			contract.completion_conditions += condition
			condition.destination_kind = kind
			condition.destination_ref = WEAKREF(destination)
			condition.target_type = /obj/item/screwdriver
			var/obj/item/screwdriver/item = allocate(__IMPLIED_TYPE__)
			TEST_ASSERT(worker.put_in_active_hand(item), "Worker needs a held item for [contract_type] to [kind].")
			if(contract_type == CYBERPUNK_CONTRACT_DELIVERY)
				var/datum/cyberpunk_contract_condition/delivery/delivery = condition
				delivery.target_kind = "item"
				item.cyberpunk_contract_id = contract.id
				contract.track_delivery_item(item)
			TEST_ASSERT(!contract.submit_held_item(worker), "[contract_type] must fail at a wrong drop-off for [kind].")
			if(kind == "terminal" && contract_type == CYBERPUNK_CONTRACT_MINING)
				TEST_ASSERT(!contract.try_record_item_condition(contract_type, worker, item, selected), "A remote terminal submission must fail.")
			var/turf/turn_in_tile = lobby
			if(kind == "recipient" || kind == "terminal")
				turn_in_tile = get_step(get_turf(destination), WEST)
			worker.forceMove(turn_in_tile)
			if(kind == "recipient")
				TEST_ASSERT(worker.Adjacent(recipient), "The worker must reach the NPC from an unobstructed tile.")
				TEST_ASSERT_EQUAL(condition.get_person_recipient(contract, worker), recipient, "The selected NPC must resolve as the recipient.")
			TEST_ASSERT(contract.submit_held_item(worker), "[contract_type] must record hand-in at the selected [kind].")
			TEST_ASSERT_EQUAL(contract.delivered_amount, 1, "Exactly one item must be recorded.")
			TEST_ASSERT_EQUAL(contract.status, CYBERPUNK_CONTRACT_ACCEPTED, "Manual hand-in waits for confirmation.")
			log_game("CP13 acceptance drop-off | [contract_type] | [kind] | wrong location rejected, selected location recorded")
			qdel(contract)
			qdel(item)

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

/datum/unit_test/cyberpunk_attributes_without_neural_interface/Run()
	var/mob/living/carbon/human/character = allocate(/mob/living/carbon/human/consistent)
	qdel(character.get_neural_interface())
	character.mind_initialize()
	var/datum/mind/player = character.mind
	player.level_points = 0
	player.unconverted_general_experience = ATTRIBUTE_LEVEL_POINT_EXPERIENCE
	TEST_ASSERT_EQUAL(player.level_points, 0, "Banked general experience must wait for sleep.")
	character.Sleeping(2 SECONDS)
	TEST_ASSERT_EQUAL(player.level_points, 1, "Sleep onset must award the point immediately.")
	var/original_strength = player.get_attribute_base_value(ATTRIBUTE_STRENGTH)
	var/list/adjust_strength = list("attributeId" = ATTRIBUTE_STRENGTH, "delta" = 1)
	var/list/attribute_data = cyberpunk_skill_interface_ui_data(character)["attributes"]
	TEST_ASSERT(attribute_data[ATTRIBUTE_STRENGTH]["editable"], "Base attributes must be editable without an implant.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("adjust_attribute", adjust_strength, character), "Unallocated attribute points must be spendable without an implant or branch XP.")
	TEST_ASSERT_EQUAL(player.get_attribute_base_value(ATTRIBUTE_STRENGTH), original_strength, "The live attribute must change on confirmation.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("confirm_allocation", list(), character), "An attribute-only draft must be confirmable without an implant.")
	TEST_ASSERT_EQUAL(player.get_attribute_base_value(ATTRIBUTE_STRENGTH), original_strength + 1, "Confirmation must raise the chosen attribute.")
	TEST_ASSERT_EQUAL(player.level_points, 0, "Training the attribute must cost exactly one attribute point.")
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("adjust_attribute", adjust_strength, character), "Training still requires an attribute point.")
	var/list/professional_edit = list("skill" = "[SKILL_SURGERY]", "perkIndex" = 1, "delta" = 1)
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("adjust_perk", professional_edit, character), "Unused starting professional points must be spendable immediately.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("confirm_allocation", list(), character), "A starting rank must be confirmable.")
	player.professional_skill_points = 0
	player.level_points = 1
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("convert_level_points", list(), character), "An attribute point can become professional points.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("confirm_allocation", list(), character), "Conversion must be confirmable.")
	TEST_ASSERT_EQUAL(player.skill_points, 2, "Conversion must award exactly two professional points.")
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("adjust_perk", professional_edit, character), "Converted professional points require practice.")
	player.add_character_branch_experience(SKILL_SURGERY, player.get_character_skill_experience_goal(SKILL_SURGERY))
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("adjust_perk", professional_edit, character), "Practiced professional perks can be raised immediately.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("confirm_allocation", list(), character), "The practiced rank must be confirmable.")
	TEST_ASSERT_EQUAL(player.skill_points, 1, "Training must use one converted professional point.")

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
	TEST_ASSERT(player.converted_skill_experience[weapon_skill] > 0, "A damaging hit must award experience in the gun's category.")

	var/initial_weapon_points = player.weapon_skill_points
	TEST_ASSERT(player.edit_cyberpunk_allocation("adjust_skill_level", weapon_skill, null, 1), "Unused starting weapon points must be spendable immediately.")
	TEST_ASSERT(!player.edit_cyberpunk_allocation("adjust_skill_level", weapon_skill, null, -1), "In-game allocation must be additive.")
	TEST_ASSERT(player.confirm_cyberpunk_allocation(), "Starting weapon purchases must be confirmable.")
	TEST_ASSERT_EQUAL(player.weapon_skill_points, initial_weapon_points - 1, "Confirmation must debit only the starting combat point pool.")
	player.add_character_branch_experience(weapon_skill, 2 * ATTRIBUTE_LEVEL_POINT_EXPERIENCE)
	TEST_ASSERT_EQUAL(player.get_character_skill_level(weapon_skill), 2, "Weapon practice must raise the level automatically, while awake.")
	TEST_ASSERT_EQUAL(player.weapon_skill_points, initial_weapon_points - 1, "Automatic progression must not spend any starting combat points.")
	player.weapon_skill_points = 0
	player.skill_points = 2
	TEST_ASSERT(!player.edit_cyberpunk_allocation("adjust_skill_level", weapon_skill, null, 1), "Converted professional points cannot buy weapons.")
	var/datum/skill/weapon = GetSkillRef(weapon_skill)
	var/experience_cap = weapon.max_character_level * ATTRIBUTE_LEVEL_POINT_EXPERIENCE
	player.add_character_branch_experience(weapon_skill, experience_cap)
	TEST_ASSERT_EQUAL(player.get_character_skill_level(weapon_skill), weapon.max_character_level, "Combat progression must stop at the branch's maximum level.")
	player.add_character_branch_experience(weapon_skill, ATTRIBUTE_LEVEL_POINT_EXPERIENCE)
	TEST_ASSERT_EQUAL(player.converted_skill_experience[weapon_skill], experience_cap, "A maxed combat branch must stop collecting experience.")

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
	var/datum/cyberpunk_item_module/insulation_lining/lining = locate() in vest.cyberpunk_modules
	TEST_ASSERT_NOTNULL(lining?.active_action, "The lining must provide its thermal dump action.")
	var/datum/cyberpunk_item_module/ablative_mesh/mesh = locate() in vest.cyberpunk_modules
	TEST_ASSERT_NOTNULL(mesh, "The anti-energy vest must have ablative mesh.")
	TEST_ASSERT_NULL(mesh.active_action, "The passive mesh must not create an action.")
	TEST_ASSERT_EQUAL(length(vest.actions), 2, "The vest must expose both active modules exactly once.")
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
	var/representative_key = corporation.get_employee_key(representative)
	TEST_ASSERT(!corporation.set_employee_access_level(representative, representative, representative_key, "guest"), "A representative must not lock themselves out of personnel management.")
	TEST_ASSERT(!corporation.remove_employee(representative_key, representative), "A representative cannot be dismissed.")
	var/employee_key = corporation.get_employee_key(employee)
	TEST_ASSERT(corporation.set_employee_access_level(representative, representative, employee_key, "agent"), "A representative can issue the agent access level.")
	TEST_ASSERT(corporation.has_technical_policy_access(employee, "specialist"), "The issued policy is effective.")
	TEST_ASSERT(corporation.set_employee_access_level(representative, representative, employee_key, "guest"), "A representative can lower the employee's access level.")
	TEST_ASSERT(!corporation.has_technical_policy_access(employee, "specialist"), "The guest level must remove technical access.")
	TEST_ASSERT_EQUAL(corporation.get_employee(employee)["clearance"], CYBERPUNK_CORP_GUEST | CYBERPUNK_CORP_VISIT, "The guest level must include visit and guest access.")
	TEST_ASSERT(corporation.set_employee_access_level(representative, representative, employee_key, "management"), "A representative can issue management access to an employee.")
	TEST_ASSERT_EQUAL(corporation.get_employee(employee)["clearance"], CYBERPUNK_CORP_ALL_ACCESS, "Management includes all access levels.")
	TEST_ASSERT(corporation.set_employee_access_level(representative, representative, employee_key, "none"), "A representative can remove all access from another employee.")
	TEST_ASSERT_EQUAL(corporation.get_employee(employee)?["clearance"], 0, "Removing all access must preserve the employee record.")
	TEST_ASSERT(corporation.remove_employee(employee_key, representative), "The representative can dismiss the employee.")
	TEST_ASSERT(!corporation.has_technical_policy_access(employee, "specialist"), "Dismissal must immediately revoke technical access.")
	TEST_ASSERT(!corporation.register_employee(employee, appointment = TRUE, give_service_chip = FALSE), "Opening a terminal must not restore a dismissed appointment.")

/datum/unit_test/cyberpunk_corporate_guest_escort/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	var/turf/guest_tile = run_loc_floor_bottom_left
	var/turf/adjacent_tile = get_step(guest_tile, EAST)
	var/mob/living/carbon/human/consistent/guest = allocate(__IMPLIED_TYPE__, guest_tile)
	var/mob/living/carbon/human/consistent/employee = allocate(__IMPLIED_TYPE__, adjacent_tile)
	employee.mind_initialize()
	TEST_ASSERT(corporation.register_employee(employee, appointment = TRUE, give_service_chip = FALSE), "The guide needs a corporate record.")
	employee.start_pulling(guest, GRAB_PASSIVE, supress_message = TRUE)
	TEST_ASSERT(cyb_corporate_guest_is_escorted(guest, corporation), "An employee may lead a visitor by hand.")
	employee.setGrabState(GRAB_AGGRESSIVE)
	TEST_ASSERT(!cyb_corporate_guest_is_escorted(guest, corporation), "An aggressive grab alone must not grant a visit.")
	employee.stop_pulling()
	employee.forceMove(guest_tile)
	TEST_ASSERT(employee.buckle_mob(guest, force = TRUE), "Set up a shoulder carry.")
	TEST_ASSERT(cyb_corporate_guest_is_escorted(guest, corporation), "An employee may carry a visitor.")
	employee.unbuckle_mob(guest, force = TRUE)

	var/turf/agent_tile = get_step(adjacent_tile, EAST)
	var/mob/living/carbon/human/consistent/agent = allocate(__IMPLIED_TYPE__, agent_tile)
	var/datum/job/cyberpunk/corporate/benn_agent/agent_job = allocate(__IMPLIED_TYPE__)
	agent.mind_initialize()
	agent.mind.set_assigned_role(agent_job)
	TEST_ASSERT(corporation.register_employee(agent, give_service_chip = FALSE), "The agent must register with their corporation.")
	TEST_ASSERT(corporation.has_technical_policy_access(agent, "specialist"), "Agents must start with technical access.")
	TEST_ASSERT(!corporation.set_employee_access_level(agent, agent, corporation.get_employee_key(agent), "none"), "An agent must not remove their own access.")
	var/employee_key = corporation.get_employee_key(employee)
	TEST_ASSERT(corporation.set_employee_access_level(agent, agent, employee_key, "management"), "An agent can propose management access.")
	TEST_ASSERT(!corporation.has_technical_policy_access(employee, "management"), "One agent cannot grant management access.")
	TEST_ASSERT(corporation.set_employee_access_level(agent, agent, employee_key, "agent"), "An agent can propose a level change for another employee.")
	TEST_ASSERT(corporation.set_employee_access_level(agent, agent, employee_key, "agent"), "An agent can renew their own vote.")
	TEST_ASSERT_EQUAL(length(corporation.access_level_votes[employee_key]), 1, "One agent must count as one vote.")
	TEST_ASSERT(!corporation.has_technical_policy_access(employee, "specialist"), "A single agent cannot grant technical access.")

	var/datum/cyberpunk_corporation/mapped_company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/turf/lobby = mapped_company.get_contract_lobby()
	var/turf/proximity_tile
	for(var/turf/open/floor/tile in range(2, lobby))
		if(get_dist(lobby, tile) == 2 && !tile.is_blocked_turf(exclude_mobs = TRUE))
			proximity_tile = tile
			break
	TEST_ASSERT(lobby && proximity_tile, "The Benn lobby must have a two-tile escort fixture.")
	agent.forceMove(lobby)
	guest.forceMove(proximity_tile)
	agent.set_combat_mode(FALSE)
	var/peaceful_escort = cyb_corporate_guest_is_escorted(guest, corporation)
	agent.set_combat_mode(TRUE)
	var/combat_escort = cyb_corporate_guest_is_escorted(guest, corporation)
	agent.set_combat_mode(FALSE)
	ADD_TRAIT(guest, TRAIT_RESTRAINED, TRAIT_SOURCE_UNIT_TESTS)
	var/restrained_escort = cyb_corporate_guest_is_escorted(guest, corporation)
	REMOVE_TRAIT(guest, TRAIT_RESTRAINED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(peaceful_escort, "A peaceful agent two tiles away on their territory must cover a free visitor.")
	TEST_ASSERT(!combat_escort, "An agent in combat must not cover a visitor by proximity.")
	TEST_ASSERT(!restrained_escort, "Proximity to an agent must not cover a restrained visitor.")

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

/datum/unit_test/cyberpunk_corporate_lobby_access/Run()
	if(!cyberpunk_reorganized_corporations())
		return

	var/static/list/representatives = list(
		CYBERPUNK_CORP_BENN = /datum/job/cyberpunk/corporate/benn_representative,
		CYBERPUNK_CORP_RYAZNOV = /datum/job/cyberpunk/corporate/ryaznov_representative,
		CYBERPUNK_CORP_STARLIGHT = /datum/job/cyberpunk/corporate/starlight_representative,
		CYBERPUNK_CORP_MEDICAL = /datum/job/cyberpunk/corporate/field_medical_representative,
		CYBERPUNK_CORP_HO_SHI = /datum/job/cyberpunk/corporate/ho_shi_representative,
		CYBERPUNK_CORP_BLACKROCK = /datum/job/cyberpunk/corporate/blackrock_representative,
	)
	var/mob/living/carbon/human/consistent/visitor = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	visitor.mind_initialize()
	visitor.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/city_worker))
	var/list/entrances = SSmachines.get_machines_by_type(/obj/machinery/door/airlock/cyberpunk_corporate/visit)
	for(var/company in representatives)
		var/datum/job/role = SSjob.get_job_type(representatives[company])
		TEST_ASSERT(role, "Cyberpunk Test needs a representative job for [company].")
		var/mob/living/carbon/human/consistent/representative = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
		representative.mind_initialize()
		representative.mind.set_assigned_role(role)
		representative.mind.late_joiner = TRUE
		role.after_spawn(representative, null)
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(company)
		var/employee_key = corporation.get_employee_key(representative)
		var/lobbies = 0
		var/representative_allowed = TRUE
		var/visitor_allowed = FALSE
		for(var/obj/machinery/door/airlock/cyberpunk_corporate/visit/entrance as anything in entrances)
			if(get_cyberpunk_corporate_zone_company(get_area(entrance)) != company || !findtext(entrance.name, ": вестибюль"))
				continue
			lobbies++
			representative_allowed = representative_allowed && entrance.allowed(representative)
			visitor_allowed = visitor_allowed || entrance.allowed(visitor)
		corporation.employees -= employee_key
		TEST_ASSERT(lobbies, "There must be a mapped [company] vestibule.")
		TEST_ASSERT(representative_allowed, "The [company] representative must retain lobby access after latejoin.")
		TEST_ASSERT(!visitor_allowed, "The [company] vestibule must reject an uninvited resident.")

/datum/unit_test/cyberpunk_corporate_lobby_trespass/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/mob/living/carbon/human/consistent/resident = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	resident.mind_initialize()
	resident.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/city_worker))
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/corporate_guard
	var/list/entrances = SSmachines.get_machines_by_type(/obj/machinery/door/airlock/cyberpunk_corporate/visit)
	for(var/company in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/turf/post
		var/turf/street
		for(var/obj/machinery/door/airlock/cyberpunk_corporate/visit/door as anything in entrances)
			if(get_cyberpunk_corporate_zone_company(get_area(door)) != company || !findtext(door.name, ": вестибюль"))
				continue
			post = null
			street = null
			for(var/turf/open/floor/tile in range(3, door))
				if(tile.is_blocked_turf(exclude_mobs = TRUE))
					continue
				if(get_area(tile) == get_area(door))
					if(!post || get_dist(door, tile) < get_dist(door, post))
						post = tile
				else if(!cyberpunk_corporate_area_id(tile))
					if(!street || get_dist(door, tile) < get_dist(door, street))
						street = tile
			if(post && street)
				break
		TEST_ASSERT(post && street, "[company] must have walkable space on both sides of its entrance.")
		var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "guard", company, guard_type, list(post))
		var/mob/living/carbon/human/cyberpunk_npc/guard = allocate(guard_type, street, company, slot)
		resident.forceMove(street)
		guard.ai_controller.cyb_staff_watch(guard)
		var/outside_case = guard.ai_controller.blackboard[BB_CP_LAW_CASE]
		guard.ai_controller.cyb_clear_law_case()
		guard.ai_controller.set_blackboard_key("cp_staff_next_watch", 0)
		guard.forceMove(post)
		resident.forceMove(post)
		guard.ai_controller.cyb_staff_watch(guard)
		var/datum/cyberpunk_law_case/incident = guard.ai_controller.blackboard[BB_CP_LAW_CASE]
		var/reason = incident?.reason
		var/mob/living/suspect = incident?.suspect?.resolve()
		guard.ai_controller.cyb_clear_law_case()
		qdel(guard)
		TEST_ASSERT_NULL(outside_case, "[company] must leave residents alone outside the lobby.")
		TEST_ASSERT_EQUAL(suspect, resident, "[company] must identify the unescorted visitor inside the lobby.")
		TEST_ASSERT_EQUAL(reason, "вторжение", "[company] must report trespass.")
		log_game("CP13 acceptance guard | [company] | street clear | restricted lobby reports trespass")

/datum/unit_test/cyberpunk_corporate_guard_z_pursuit/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/fixture
	for(var/list/edge as anything in cyberpunk_service_z_edges())
		var/turf/approach = cyberpunk_z_edge_approach(edge)
		var/turf/exit = edge["exit"]
		if(edge["up"] && approach && exit && !approach.is_blocked_turf(exclude_mobs = TRUE) && !exit.is_blocked_turf(exclude_mobs = TRUE))
			fixture = edge
			break
	TEST_ASSERT_NOTNULL(fixture, "The test map must have a physical upward route.")
	var/turf/start = cyberpunk_z_edge_approach(fixture)
	var/turf/destination = fixture["exit"]
	var/mob/living/carbon/human/consistent/resident = allocate(__IMPLIED_TYPE__, start)
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/corporate_guard
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "guard", CYBERPUNK_CORP_BENN, guard_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/guard = allocate(guard_type, start, CYBERPUNK_CORP_BENN, slot)
	var/datum/ai_controller/controller = guard.ai_controller
	controller.cyb_report_law_case(start, resident, "вторжение", 2)
	var/datum/cyberpunk_law_case/incident = controller.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT_NOTNULL(incident, "The active guard must record the incident.")
	TEST_ASSERT(cyberpunk_walk_z_edge(resident, fixture), "The suspect must physically use the mapped transition.")
	TEST_ASSERT_EQUAL(incident.last_seen, destination, "The guard must retain the suspect's new floor after a witnessed change.")
	TEST_ASSERT(incident.z_follow_until > world.time, "A witnessed crossing must retain the pursuit window.")
	TEST_ASSERT(controller.cyb_plan_law_z_pursuit(incident, start), "The guard must plan a physical route during pursuit.")
	TEST_ASSERT_NOTNULL(incident.z_edge, "The guard must find a usable connection.")
	var/turf/guard_approach = cyberpunk_z_edge_approach(incident.z_edge)
	guard.forceMove(guard_approach)
	TEST_ASSERT(cyberpunk_walk_z_edge(guard, incident.z_edge), "The planned physical connection must accept the guard.")
	TEST_ASSERT_EQUAL(guard.z, destination.z, "The guard must reach the suspect's floor.")
	controller.cyb_clear_law_case()
	log_game("CP13 acceptance guard Z | benn | witnessed stair crossing retained target and reached Z[destination.z]")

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

/datum/unit_test/cyberpunk_reorganized_edicts/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	corporation.setup_reorganized_profile()
	TEST_ASSERT(corporation.offers_cyberpunk_subscription(), "Start-of-round subscriptions should be offered without selecting an edict.")
	TEST_ASSERT(corporation.has_edict("benn_med_insurance"), "The built-in subscription must support existing consumers.")
	TEST_ASSERT_EQUAL(length(corporation.edicts), 20, "Benn has four options on each of its five levels.")
	TEST_ASSERT(corporation.choose_edict("benn_self_analysis"), "The first slot should be available.")
	TEST_ASSERT(corporation.choose_edict("ryaznov_self_diagnostics"), "The second slot should be available.")
	TEST_ASSERT(!corporation.choose_edict("starlight_self_statistics"), "The third activation must explicitly replace an edict.")
	TEST_ASSERT(!corporation.choose_edict("benn_med_report"), "Higher levels are locked.")
	TEST_ASSERT(corporation.ensure_account().adjust_money(25000, "Unit test funding"), "The test company must be able to afford reorientation.")
	var/balance = corporation.get_account().account_balance
	TEST_ASSERT(corporation.choose_edict("benn_supply_cert", expected_edict = "ryaznov_self_diagnostics", allow_switch = TRUE), "Reorientation should replace the selected slot.")
	TEST_ASSERT(corporation.has_edict("benn_self_analysis"), "The other slot must survive reorientation.")
	TEST_ASSERT(corporation.has_edict("starlight_supply_cert"), "All bundled supply effects must be active.")
	TEST_ASSERT(!corporation.has_edict("ryaznov_self_diagnostics"), "The replaced effect must deactivate.")
	TEST_ASSERT_EQUAL(corporation.get_account().account_balance, balance - 25000, "Reorientation must charge once.")
	TEST_ASSERT(!corporation.choose_edict("starlight_self_statistics", expected_edict = "ryaznov_self_diagnostics", allow_switch = TRUE), "A stale replacement request must not charge or change another slot.")

/datum/unit_test/cyberpunk_reorganized_research/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_HO_SHI)
	corporation.setup_reorganized_profile()
	TEST_ASSERT(corporation.has_edict("corporate_subscription"), "Small companies also start with a subscription.")
	TEST_ASSERT_EQUAL(corporation.get_level_upgrade_cost(2), 30000, "Small companies pay less for the first upgrade.")
	TEST_ASSERT_EQUAL(corporation.get_level_upgrade_cost(3), 90000, "The next upgrade must follow the small company price scale.")
	var/datum/techweb_node/syndicate_node = SSresearch.techweb_node_by_id(TECHWEB_NODE_SYNDICATE_BASIC)
	TEST_ASSERT_NOTNULL(syndicate_node, "Syndicate research must exist in the live techweb.")
	TEST_ASSERT(corporation.can_view_technology_node(syndicate_node), "A small company must see the Syndicate node.")
	TEST_ASSERT_EQUAL(corporation.get_profile_research_cost(syndicate_node), 5 * get_cyberpunk_techweb_node_cost(syndicate_node), "Syndicate research costs five times its baseline.")
	var/datum/techweb_node/regular_node = SSresearch.techweb_node_by_id(TECHWEB_NODE_CYBER_ORGANS_UPGRADED)
	TEST_ASSERT_EQUAL(corporation.get_profile_research_cost(regular_node), get_cyberpunk_techweb_node_cost(regular_node), "Regular NT specialty research uses its normal price.")
	var/datum/techweb_node/medical_node = SSresearch.techweb_node_by_id(TECHWEB_NODE_GENE_ENGINEERING)
	TEST_ASSERT(!corporation.can_view_technology_node(medical_node), "Ho Shi must not have the genetics branch.")

/datum/unit_test/cyberpunk_corporate_software_keys/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/item/modular_computer/laptop/portable = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/computer_file/program/corporate_suite/catalog/catalog = allocate(__IMPLIED_TYPE__)
	catalog.bind_corporation(CYBERPUNK_CORP_BENN)
	TEST_ASSERT(!portable.can_store_file(catalog), "A clean laptop cannot install the corporate catalog.")
	var/obj/item/card/id/advanced/card = allocate(__IMPLIED_TYPE__, portable)
	portable.stored_id = card
	card.access = cyberpunk_corporation_role_accesses(CYBERPUNK_CORP_RYAZNOV, "agent")
	TEST_ASSERT(!portable.can_store_file(catalog), "A foreign key cannot authorize Benn software.")
	card.access = cyberpunk_corporation_role_accesses(CYBERPUNK_CORP_BENN, "basic")
	TEST_ASSERT(!portable.can_store_file(catalog), "A visit key cannot authorize software.")
	card.access = cyberpunk_corporation_role_accesses(CYBERPUNK_CORP_BENN, "agent")
	TEST_ASSERT(portable.store_file(catalog), "The matching inserted key authorizes installation.")
	var/datum/computer_file/program/corporate_research/research = allocate(__IMPLIED_TYPE__)
	research.bind_research_corporation(CYBERPUNK_CORP_BENN)
	portable.stored_id = null
	TEST_ASSERT(!portable.can_store_file(research), "Ejecting the key stops further installations.")
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/obj/machinery/modular_computer/preset/corporate_terminal/workstation = company.get_corporate_workstation()
	TEST_ASSERT(workstation.cpu.can_install_cyberpunk_corporate_software(company.id), "The mapped workstation has its own built-in key.")
	TEST_ASSERT(!workstation.cpu.can_install_cyberpunk_corporate_software(CYBERPUNK_CORP_RYAZNOV), "The built-in key is bound to its owner.")
	var/obj/machinery/modular_computer/preset/corporate_terminal/government/council = locate()
	TEST_ASSERT(council?.cpu?.find_file_by_name("city_council"), "The mapped council terminal must load the council program.")
	TEST_ASSERT(!council.cpu.can_install_cyberpunk_corporate_software(CYBERPUNK_CORP_BENN), "The council must not carry a commercial download key.")
	for(var/obj/machinery/modular_computer/preset/corporate_terminal/external_market/market as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer/preset/corporate_terminal/external_market))
		TEST_ASSERT(market.cpu.find_file_by_name("public_market"), "A public terminal must start with the public market app.")
		TEST_ASSERT(!market.cpu.can_install_cyberpunk_corporate_software(market.corporation_id), "A public market must not carry a corporate download key.")

/datum/unit_test/cyberpunk_corporate_all_edict_choices/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		TEST_ASSERT(company.offers_cyberpunk_subscription() && company.has_edict("corporate_subscription"), "[company_id] must begin with the L0 subscription.")
		log_game("CP13 acceptance edict | [company_id] | L0 | corporate_subscription | subscription available at round start")
		for(var/list/edict as anything in company.edicts)
			var/edict_id = edict["id"]
			var/required_level = edict["level"]
			company.active_edicts.Cut()
			company.level = required_level - 1
			var/rejected_below = !company.choose_edict(edict_id)
			company.level = required_level
			var/activated = company.choose_edict(edict_id)
			var/rejected_duplicate = !company.choose_edict(edict_id)
			var/list/effects = edict["effects"]
			var/list/missing = list()
			for(var/effect in effects)
				if(!company.has_edict(effect))
					missing += effect
			var/passed = rejected_below && activated && rejected_duplicate && !length(missing)
			log_game("CP13 acceptance edict | [company_id] | L[required_level] | [edict_id] | [passed ? "PASS" : "FAIL"] | effects [effects.Join(", ")]")
			if(!passed)
				TEST_FAIL("[company_id] [edict_id]: locked below=[rejected_below], activation=[activated], duplicate blocked=[rejected_duplicate], missing [missing.Join(", ")]")

/datum/unit_test/cyberpunk_desktop_storage/Run()
	var/obj/item/modular_computer/laptop/laptop = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/disk/computer/first = allocate(__IMPLIED_TYPE__, laptop)
	var/obj/item/disk/computer/second = allocate(__IMPLIED_TYPE__, laptop)
	laptop.inserted_disk = first
	var/datum/computer_file/document = allocate(/datum/computer_file)
	document.filename = "Test document"
	TEST_ASSERT(laptop.store_file(document), "The document must be writable to the laptop.")
	var/list/selection = list("id" = document.uid, "disk" = REF(first))
	TEST_ASSERT(laptop.desktop_file_action("PC_disk_copy_out", selection), "The file must copy to the inserted disk.")
	TEST_ASSERT(!laptop.desktop_file_action("PC_disk_copy_out", selection), "The same name may only be stored once.")
	var/datum/computer_file/copied = laptop.find_file_by_name("Test document", first)
	TEST_ASSERT(copied && copied != document, "Copying must preserve an independent original.")
	laptop.inserted_disk = second
	var/list/disk_selection = list("id" = copied.uid, "disk" = REF(first))
	TEST_ASSERT(!laptop.desktop_file_action("PC_disk_delete", disk_selection), "A stale action must never touch a different disk.")
	TEST_ASSERT(laptop.desktop_file_action("PC_drive_delete", selection), "A user file can be deleted locally.")
	laptop.inserted_disk = first
	TEST_ASSERT(laptop.desktop_file_action("PC_disk_copy_in", disk_selection), "The original disk can restore the file.")
	var/datum/computer_file/system_file = laptop.find_file_by_name("ntsoftwarehub")
	TEST_ASSERT(system_file && !laptop.desktop_file_action("PC_drive_delete", list("id" = system_file.uid)), "The desktop must preserve protected system files.")
	if(cyberpunk_reorganized_corporations())
		var/datum/computer_file/program/corporate_suite/catalog/corporate = allocate(__IMPLIED_TYPE__)
		corporate.bind_corporation(CYBERPUNK_CORP_BENN)
		TEST_ASSERT(first.add_file(corporate), "Insert a drive with a copy of a corporate catalog.")
		TEST_ASSERT(!laptop.desktop_file_action("PC_disk_copy_in", list("id" = corporate.uid, "disk" = REF(first))), "Importing from a disk must still require the corporate key.")
	log_game("CP13 desktop storage | copied, removed, restored | stale disk and protected deletion rejected")

/datum/unit_test/cyberpunk_corporate_rd_all_sites/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/fabricators = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/techfab)
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		TEST_ASSERT(company?.reorganized, "[company_id] must be seeded with its Cyberpunk Test profile.")
		var/obj/machinery/rnd/production/techfab/site
		for(var/obj/machinery/rnd/production/techfab/machine as anything in fabricators)
			if(machine.stored_research == company.research_web)
				site = machine
				break
		TEST_ASSERT_NOTNULL(site, "[company_id] must have a fabricator on its own R&D network.")
		var/datum/cyberpunk_machine_module/research_link/link = site.get_cyberpunk_rd_module()
		var/obj/machinery/rnd/server/server = link?.get_linked_server(site)
		TEST_ASSERT_NOTNULL(server, "[company_id] must have a module linked to a physical server.")
		TEST_ASSERT_EQUAL(server.stored_research, company.research_web, "[company_id] must not use a foreign server.")
		var/online = site.has_cyberpunk_rd_connection()
		var/was_disabled = server.research_disabled
		server.research_disabled = TRUE
		server.refresh_working()
		var/blocked = !site.has_cyberpunk_rd_connection()
		server.research_disabled = was_disabled
		server.refresh_working()
		var/restored = site.has_cyberpunk_rd_connection()
		log_game("CP13 acceptance RD | [company_id] | online [online] | blocked [blocked] | restored [restored]")
		TEST_ASSERT(online && blocked && restored, "[company_id] must respond to powering down and restoring its server.")

/datum/unit_test/cyberpunk_corporate_rd_print_resume/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/rnd/production/techfab/benn/fabricator = locate()
	var/obj/machinery/rnd/server/server = fabricator?.get_cyberpunk_rd_module()?.get_linked_server(fabricator)
	var/datum/material_container/container = fabricator?.materials?.mat_container
	var/datum/design/design = SSresearch.techweb_design_by_id("screwdriver")
	TEST_ASSERT(fabricator?.is_operational && server?.working && container && design, "The mapped Benn printing path must be ready.")
	var/datum/material/iron = SSmaterials.get_material(/datum/material/iron)
	var/material_cost = OPTIMAL_COST(design.materials[design.materials[1]])
	var/initial_amount = container.materials[iron]
	var/inserted = container.insert_amount_mat(material_cost, iron)
	TEST_ASSERT_EQUAL(inserted, material_cost, "The fabricator must load iron.")
	var/loaded_amount = container.materials[iron]
	var/turf/output = run_loc_floor_bottom_left
	fabricator.busy = TRUE
	server.research_disabled = TRUE
	server.refresh_working()
	var/datum/callback/print = CALLBACK(fabricator, TYPE_PROC_REF(/obj/machinery/rnd/production, do_make_item), design, 1, 1, 1, 1, output, null, null, design.materials, null, "Benn")
	print.Invoke()
	var/paused = fabricator.cyberpunk_paused_print && fabricator.busy
	var/uncharged = container.materials[iron] == loaded_amount && !(locate(/obj/item/screwdriver) in output)
	server.research_disabled = FALSE
	server.refresh_working()
	sleep(1 SECONDS)
	var/obj/item/screwdriver/produced = locate() in output
	var/printed = !!produced
	var/material_consumed = loaded_amount - container.materials[iron]
	var/finished = !fabricator.busy && !fabricator.cyberpunk_paused_print
	container.materials[iron] = initial_amount
	qdel(produced)
	TEST_ASSERT(paused && uncharged, "Losing the server must pause printing without consuming materials.")
	TEST_ASSERT(finished && printed && material_consumed == material_cost, "Restoring the server must print one item and consume one material charge. Finished [finished], printed [printed], consumed [material_consumed] of [material_cost].")
	log_game("CP13 acceptance RD print | benn | print paused without consumption | restored one output and [material_consumed] iron used")

/datum/unit_test/cyberpunk_corporate_vendor_stock/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		var/obj/machinery/vending/chosen
		var/datum/data/vending_product/stock
		var/list/checked = list()
		for(var/vendor_key in company.vendor_registry)
			var/datum/weakref/vendor_ref = company.vendor_registry[vendor_key]
			var/obj/machinery/vending/vendor = vendor_ref.resolve()
			var/list/amounts = vendor?.total_stock()
			checked += "[vendor?.type] [cyberpunk_corporate_area_id(vendor)] [amounts?.Join("/")]"
			if(cyberpunk_corporate_area_id(vendor) != company_id)
				continue
			for(var/datum/data/vending_product/product as anything in vendor.product_records)
				if(product.amount > 0 && product.cyberpunk_sale_available)
					chosen = vendor
					stock = product
					break
			if(chosen)
				break
		TEST_ASSERT(chosen && stock, "[company_id] must start with working stock at its own vendor. Checked [checked.Join(", ")].")
		var/amount_before = stock.amount
		var/obj/item/item = chosen.dispense(stock, run_loc_floor_bottom_left, silent = TRUE)
		var/amount_after = stock.amount
		stock.amount = amount_before
		TEST_ASSERT(istype(item, stock.product_path), "[company_id] must dispense the selected product.")
		qdel(item)
		TEST_ASSERT_EQUAL(amount_after, amount_before - 1, "[company_id] dispensing must consume a single unit of stock.")
		log_game("CP13 acceptance vending | [company_id] | [stock.name] | [amount_before] to [amount_after]")

/datum/unit_test/cyberpunk_corporate_medical_edict_effects/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	var/obj/machinery/vending/cyberpunk_corporate/field_medical/vendor = locate()
	TEST_ASSERT_NOTNULL(vendor, "The Starlight medical vendor must be mapped.")
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/list/old_edicts = company.active_edicts
	var/old_level = company.level
	company.active_edicts = list()
	company.level = 3
	var/report_before = vendor.get_cyberpunk_diagnostic_service(company)
	var/selected_report = company.choose_edict("benn_self_analysis")
	var/report_after = vendor.get_cyberpunk_diagnostic_service(company)
	company.active_edicts.Cut()
	var/selected_aid = company.choose_edict("benn_med_tracking")
	var/list/aid = vendor.get_cyberpunk_local_aid(patient)
	var/list/chip = vendor.get_cyberpunk_service_chip_offer()
	var/stock_before = vendor.get_cyberpunk_corporate_stock_multiplier()
	var/selected_stock = company.choose_edict("benn_med_observation")
	var/stock_after = vendor.get_cyberpunk_corporate_stock_multiplier()
	company.active_edicts = old_edicts
	company.level = old_level
	company.refresh_cyberpunk_edict_vendors()
	TEST_ASSERT(!report_before && selected_report && report_after == "medical", "Starlight's analysis edict must open medical diagnosis.")
	TEST_ASSERT(selected_aid && aid?["service"] == "medical" && chip, "Tracking must enable aid and a service chip at the Starlight vendor.")
	TEST_ASSERT(selected_stock && stock_after > stock_before, "The Starlight supply edict must increase stock capacity.")
	log_game("CP13 acceptance effect | field_medical | benn_self_analysis | no diagnostic to medical diagnostic")
	log_game("CP13 acceptance effect | field_medical | benn_med_tracking | medical aid and service chip available")
	log_game("CP13 acceptance effect | field_medical | benn_med_observation | certified stock [stock_before] to [stock_after]")
	patient.adjust_brute_loss(20)
	var/damage_before = patient.get_brute_loss()
	var/datum/cyberpunk_corporate_service_request/request = allocate(__IMPLIED_TYPE__)
	request.corporation_id = company.id
	request.service_id = "medical"
	request.customer_ref = WEAKREF(patient)
	TEST_ASSERT(request.complete(), "The manual queue must execute medical service for Starlight.")
	TEST_ASSERT(patient.get_brute_loss() < damage_before, "Successful request completion must actually heal.")

/datum/unit_test/cyberpunk_corporate_calibration_effects/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_HO_SHI)
	var/obj/machinery/rnd/production/techfab/ho_shi/fabricator = locate()
	TEST_ASSERT_NOTNULL(fabricator, "The Ho Shi fabricator must be mapped.")
	var/obj/item/cyberpunk_item_module/lightweight = allocate(__IMPLIED_TYPE__)
	var/obj/item/cyberpunk_item_module/precision = allocate(__IMPLIED_TYPE__)
	var/list/previous = company.active_edicts
	var/previous_level = company.level
	company.active_edicts = list()
	company.level = 3
	var/selected_lightweight = company.choose_edict("ho_shi_reflex_calibration")
	fabricator.apply_cyberpunk_fabrication_profile(lightweight, "Ho Shi")
	company.active_edicts.Cut()
	var/selected_precision = company.choose_edict("ho_shi_precision_calibration")
	fabricator.apply_cyberpunk_fabrication_profile(precision, "Ho Shi")
	company.active_edicts = previous
	company.level = previous_level
	TEST_ASSERT(selected_lightweight && lightweight.module_variant == "lightweight", "Reflex calibration must print a lightweight component.")
	TEST_ASSERT(selected_precision && precision.module_variant == "precision", "Precision calibration must print a precision component.")
	log_game("CP13 acceptance effect | ho_shi | ho_shi_reflex_calibration | resulting variant [lightweight.module_variant]")
	log_game("CP13 acceptance effect | ho_shi | ho_shi_precision_calibration | resulting variant [precision.module_variant]")

/datum/unit_test/cyberpunk_minor_edict_progression/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		if(company_id == CYBERPUNK_CORP_BENN)
			continue
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		var/list/first = company.edicts[1]
		var/list/first_alternative = company.edicts[2]
		var/list/second = company.edicts[3]
		TEST_ASSERT_EQUAL(first["level"], 1, "Small companies choose a first bonus at L1.")
		TEST_ASSERT_EQUAL(second["level"], 3, "Small companies choose a second bonus at L3.")
		TEST_ASSERT(!company.choose_edict(second["id"]), "The second branch must be locked at L1.")
		TEST_ASSERT(company.choose_edict(first["id"]), "The first branch must be selectable at L1.")
		TEST_ASSERT(!company.choose_edict(first_alternative["id"]), "Only one choice can occupy the first tier.")
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(first), 1, "L1 should grant the base rank.")
		company.level = 2
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(first), 2, "L2 should strengthen the first bonus automatically.")
		TEST_ASSERT(!company.choose_edict(second["id"]), "L2 should have no additional choice.")
		company.level = 3
		TEST_ASSERT(company.choose_edict(second["id"]), "The second branch must be selectable at L3.")
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(first), 2, "L3 should keep the first bonus.")
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(second), 1, "L3 should grant the base rank of the second bonus.")
		company.level = 4
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(second), 2, "L4 should strengthen the second bonus automatically.")
		company.level = 5
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(first), 3, "L5 should strengthen the first bonus.")
		TEST_ASSERT_EQUAL(company.get_minor_edict_rank(second), 3, "L5 should strengthen the second bonus.")
		TEST_ASSERT_EQUAL(round(company.get_minor_edict_bonus(first["bonus"]) * 100), 30, "The first gameplay bonus should reach 30%.")
		TEST_ASSERT_EQUAL(round(company.get_minor_edict_bonus(second["bonus"]) * 100), 30, "The second gameplay bonus should reach 30%.")
		log_game("CP13 minor edict progression | [company_id] | L1 choice, L2 rank 2, L3 second choice, L4 rank 2, L5 both rank 3")

/datum/unit_test/cyberpunk_corporate_avi_landings/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		var/obj/machinery/workstation = company.get_corporate_workstation()
		var/turf/landing = workstation?.get_external_import_landing()
		var/turf/cruise = cyberpunk_external_import_cruise_turf(landing)
		TEST_ASSERT(landing && cruise, "[company_id] must have a clear landing and an open descent column.")
		var/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/courier = allocate(__IMPLIED_TYPE__, cruise)
		var/datum/cyberpunk_external_import_order/order = allocate(__IMPLIED_TYPE__)
		courier.import_order = order
		courier.import_corporation_ref = WEAKREF(company)
		courier.cyberpunk_route_corporation_id = company_id
		courier.import_item_type = /obj/item/wrench
		courier.import_quantity = 1
		courier.import_abort_at = world.time + 1 MINUTES
		courier.import_cruise_turf = cruise
		courier.avi_dropoff_turf = landing
		courier.avi_state = "descend"
		for(var/floor in landing.z to cruise.z)
			courier.process(1)
		TEST_ASSERT_EQUAL(get_turf(courier), landing, "[company_id] AVI must fly down to its own pad.")
		TEST_ASSERT_EQUAL(courier.avi_state, "landing", "[company_id] must complete descent.")
		courier.import_landing_complete_at = world.time
		var/turf/crate_tile = cyberpunk_external_import_crate_turf(landing)
		courier.process(1)
		TEST_ASSERT_EQUAL(order.status, "delivered", "[company_id] AVI must unload.")
		var/obj/structure/closet/crate/freight = locate() in crate_tile
		TEST_ASSERT(freight && locate(/obj/item/wrench) in freight, "[company_id] must unload the physical order.")
		qdel(freight)
		qdel(courier)
		company.external_import_history -= order
		log_game("CP13 acceptance AVI | [company_id] | [cruise.z] to [landing.z] | loaded order unloaded next to pad")

/datum/unit_test/cyberpunk_corporate_production_edict_effects/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/obj/machinery/rnd/production/techfab/benn/fabricator = locate()
	var/obj/machinery/vending/cyberpunk_corporate/benn/vendor = locate()
	var/obj/item/product = allocate(__IMPLIED_TYPE__)
	var/obj/machinery/computer/dna_console/genetics = allocate(__IMPLIED_TYPE__, get_turf(fabricator))
	TEST_ASSERT(fabricator && vendor, "Benn needs a fabricator and vendor to measure production edicts.")
	var/list/previous = company.active_edicts
	var/previous_level = company.level
	var/list/old_history = company.history.Copy()
	var/list/old_data = company.research_data.Copy()
	var/old_points = company.research_points
	var/old_experience = company.experience
	var/old_influence = company.influence
	company.active_edicts = list()
	company.level = 5
	var/points_before = company.research_points
	company.add_data("general", 20, "unit test baseline")
	var/baseline_points = company.research_points - points_before
	points_before = company.research_points
	company.choose_edict("benn_self_analysis")
	company.add_data("general", 20, "unit test analysis")
	var/analyzed_points = company.research_points - points_before
	vendor.apply_cyberpunk_corporate_supply_quality(product)
	var/quality_before = product.cyberpunk_quality
	company.choose_edict("benn_supply_cert")
	vendor.apply_cyberpunk_corporate_supply_quality(product)
	var/quality_after = product.cyberpunk_quality
	var/genetics_before = genetics.get_analysis_speed_multiplier()
	var/chemistry_before = fabricator.get_cyberpunk_machine_chem_speed_multiplier()
	var/manufacturing_before = fabricator.get_cyberpunk_fabrication_edict_multiplier()
	company.choose_edict("benn_med_help")
	var/genetics_after = genetics.get_analysis_speed_multiplier()
	var/chemistry_after = fabricator.get_cyberpunk_machine_chem_speed_multiplier()
	company.choose_edict("starlight_mass_production")
	var/manufacturing_after = fabricator.get_cyberpunk_fabrication_edict_multiplier()
	company.active_edicts.Cut()
	company.choose_edict("ryaznov_field_support")
	var/engineering_after = fabricator.get_cyberpunk_fabrication_edict_multiplier()
	company.active_edicts = previous
	company.level = previous_level
	company.history = old_history
	company.research_data = old_data
	company.research_points = old_points
	company.experience = old_experience
	company.influence = old_influence
	company.update_agent_pool()
	company.refresh_cyberpunk_edict_vendors()
	TEST_ASSERT(baseline_points == 20 && analyzed_points == 25, "Self-analysis must raise the recorded intelligence yield.")
	TEST_ASSERT(quality_after > quality_before, "Supply certification must improve newly vended stock.")
	TEST_ASSERT(genetics_after < genetics_before && chemistry_after < chemistry_before, "Benn's medical package must speed up genetics and chemistry.")
	TEST_ASSERT(manufacturing_after > manufacturing_before && engineering_after > manufacturing_before, "Both manufacturing edicts must affect Benn equipment.")
	log_game("CP13 acceptance effect | benn | benn_self_analysis | research [baseline_points] to [analyzed_points]")
	log_game("CP13 acceptance effect | benn | benn_supply_cert | vended item quality [quality_before] to [quality_after]")
	log_game("CP13 acceptance effect | benn | benn_med_help | genetics time [genetics_before] to [genetics_after], chemistry time [chemistry_before] to [chemistry_after]")
	log_game("CP13 acceptance effect | benn | starlight_mass_production | production speed [manufacturing_before] to [manufacturing_after]")
	log_game("CP13 acceptance effect | benn | ryaznov_field_support | production speed [manufacturing_before] to [engineering_after]")

/datum/unit_test/cyberpunk_corporate_edict_service_gates/Run()
	var/datum/cyberpunk_corporation/benn = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	var/datum/cyberpunk_corporation/trans = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_STARLIGHT)
	var/datum/cyberpunk_corporation/blackrock = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BLACKROCK)
	benn.setup_reorganized_profile()
	trans.setup_reorganized_profile()
	blackrock.setup_reorganized_profile()
	benn.level = 3
	trans.level = 2
	blackrock.level = 2
	benn.unlocked_technologies[TECHWEB_NODE_CHEM_SYNTHESIS] = TRUE
	benn.unlocked_technologies[TECHWEB_NODE_TELECOMS] = TRUE
	blackrock.unlocked_technologies[TECHWEB_NODE_TELECOMS] = TRUE
	var/obj/machinery/vending/cyberpunk_corporate/benn/vendor = locate()
	TEST_ASSERT(vendor && !vendor.get_cyberpunk_diagnostic_service(benn), "Benn diagnostics are locked before their edicts.")
	TEST_ASSERT(!benn.can_request_service("chemistry") && !benn.can_request_service("return") && !benn.can_request_service("influence"), "Technology alone must not grant the three Benn edict services.")
	TEST_ASSERT(!trans.can_request_service("return") && !blackrock.can_request_service("influence"), "Small-company signature services require their edicts.")
	TEST_ASSERT(benn.choose_edict("benn_chem_synthesis") && benn.can_request_service("chemistry"), "Chem synthesis must enable Benn's chemistry kit.")
	TEST_ASSERT(benn.choose_edict("starlight_trade_analysis") && benn.can_request_service("return"), "The Benn trade bundle must enable returns.")
	benn.active_edicts.Cut()
	TEST_ASSERT(benn.choose_edict("benn_med_report") && benn.choose_edict("ryaznov_industrial_analysis"), "Benn can activate both diagnostics.")
	TEST_ASSERT_EQUAL(vendor.get_cyberpunk_diagnostic_service(benn, "medical"), "medical", "Medical diagnostics must remain available.")
	TEST_ASSERT_EQUAL(vendor.get_cyberpunk_diagnostic_service(benn, "technical"), "technical", "The industrial package must enable technical diagnostics on Benn vendors.")
	TEST_ASSERT(benn.choose_edict("starlight_cargo_tracking") && benn.can_request_service("influence"), "The Benn cargo bundle must enable the influence service.")
	TEST_ASSERT(trans.choose_edict("starlight_route_registry") && trans.can_request_service("return"), "The Trans Travel route bundle must enable returns.")
	TEST_ASSERT(blackrock.choose_edict("starlight_aggressive_ads") && blackrock.can_request_service("influence"), "Aggressive advertising must enable the Blackrock influence service.")
	log_game("CP13 acceptance effect | benn | benn_chem_synthesis | chemistry service requires edict after research")
	log_game("CP13 acceptance effect | benn | benn_med_report | medical diagnostic is available with both options active")
	log_game("CP13 acceptance effect | benn | ryaznov_industrial_analysis | industrial diagnostic is available with both options active")
	log_game("CP13 acceptance effect | benn | starlight_trade_analysis | returns closed before activation, open after")
	log_game("CP13 acceptance effect | benn | starlight_cargo_tracking | influence closed before activation, open after")
	log_game("CP13 acceptance effect | starlight | starlight_route_registry | returns closed before activation, open after")
	log_game("CP13 acceptance effect | blackrock_investigate | starlight_aggressive_ads | influence closed before activation, open after")

/datum/unit_test/cyberpunk_reorganized_paid_levels/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	corporation.setup_reorganized_profile()
	var/datum/bank_account/account = corporation.ensure_account()
	var/cost = corporation.get_level_upgrade_cost(2)
	TEST_ASSERT_EQUAL(cost, 90000, "Benn's first upgrade costs 90,000 credits.")
	TEST_ASSERT_NULL(corporation.get_level_upgrade_cost(6), "Corporations may only advance through level five.")
	TEST_ASSERT(!corporation.buy_level_upgrade(3), "A corporation cannot skip a level.")
	TEST_ASSERT(corporation.add_data("bio", 1000), "Research must still award data.")
	TEST_ASSERT(corporation.exchange_data_to_research("bio", 500), "Data must still convert to research.")
	TEST_ASSERT_EQUAL(corporation.level, 1, "Research activity cannot purchase a level.")
	TEST_ASSERT(!corporation.choose_edict("benn_med_report"), "A level two edict is locked before the purchase.")

	var/before = account.account_balance
	TEST_ASSERT(!corporation.buy_level_upgrade(2), "The starting balance is insufficient for the upgrade.")
	TEST_ASSERT_EQUAL(account.account_balance, before, "A failed purchase cannot charge the company.")
	TEST_ASSERT(account.adjust_money(cost - before, "Unit test funding"), "Fund exactly the first upgrade.")
	TEST_ASSERT(corporation.buy_level_upgrade(2), "Buy the next level with exactly its price on the account.")
	TEST_ASSERT_EQUAL(corporation.level, 2, "A successful purchase advances one level.")
	TEST_ASSERT_EQUAL(account.account_balance, 0, "The upgrade must charge exactly its price.")
	var/next_cost = corporation.get_level_upgrade_cost(3)
	TEST_ASSERT(account.adjust_money(next_cost, "Unit test funding"), "The balance would allow another upgrade.")
	TEST_ASSERT(!corporation.buy_level_upgrade(2), "A repeated request cannot buy another upgrade.")
	TEST_ASSERT_EQUAL(account.account_balance, next_cost, "A repeated request cannot charge the company.")
	TEST_ASSERT(corporation.choose_edict("benn_med_report"), "The new level unlocks its edicts.")

/datum/unit_test/cyberpunk_reorganized_test_map/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/corporation_ids = SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()
	TEST_ASSERT_EQUAL(length(corporation_ids), 6, "The test map must have six commercial companies.")
	var/list/company_games = list()
	for(var/corporation_id in corporation_ids)
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		TEST_ASSERT(corporation?.reorganized, "[corporation_id] was not seeded with its test profile.")
		var/obj/machinery/modular_computer/preset/corporate_terminal/workstation = corporation.get_corporate_workstation()
		TEST_ASSERT_NOTNULL(workstation, "[corporation_id] needs a working HQ terminal.")
		TEST_ASSERT(length(corporation.research_web?.techweb_servers), "[corporation_id] needs a research server on its own web.")
		TEST_ASSERT(length(corporation.vendor_registry), "[corporation_id] needs its mapped in-house vendor.")
		var/obj/effect/landmark/cyberpunk_import_pad/pad = workstation.get_external_import_pad()
		TEST_ASSERT(pad?.corporation_id == corporation_id, "[corporation_id] needs its own mapped AVI pad.")
		TEST_ASSERT(workstation.get_external_import_landing(pad), "[corporation_id] needs a free flight column and a tile to unload.")
		var/vendor_near_exit = FALSE
		for(var/vendor_key in corporation.vendor_registry)
			var/datum/weakref/vendor_ref = corporation.vendor_registry[vendor_key]
			var/obj/machinery/vending/vendor = vendor_ref.resolve()
			for(var/obj/machinery/door/airlock/cyberpunk_corporate/visit/exit in range(2, vendor))
				if(get_cyberpunk_corporate_zone_company(get_area(exit)) == corporation_id)
					vendor_near_exit = TRUE
					break
			if(vendor_near_exit)
				break
		TEST_ASSERT(vendor_near_exit, "[corporation_id] needs its own vending machine by the exit.")
		var/list/workstation_games = list()
		for(var/datum/computer_file/program/corporate_research/program in workstation.cpu.stored_files)
			TEST_ASSERT_EQUAL(program.corporation_id, corporation_id, "Game data must go to the company that owns the terminal.")
			TEST_ASSERT_NULL(program.data_type, "The game must use the owning company's primary research data type.")
			workstation_games += program.game_id
			if(program.game_id != "research")
				company_games |= program.game_id
		TEST_ASSERT_EQUAL(length(workstation_games), 2, "Each workstation needs its own game and the shared game.")
		TEST_ASSERT("research" in workstation_games, "Every company must have the shared research game.")
	TEST_ASSERT_EQUAL(length(company_games), 6, "Each company must have a distinct game.")

	var/obj/machinery/rnd/production/techfab/benn/fabricator = locate()
	TEST_ASSERT_NOTNULL(fabricator, "Benn has no mapped techfab.")
	var/datum/cyberpunk_machine_module/research_link/module = fabricator.get_cyberpunk_rd_module()
	TEST_ASSERT_NOTNULL(module, "The mapped techfab must have a research module.")
	var/obj/machinery/rnd/server/server = module.get_linked_server(fabricator)
	TEST_ASSERT_NOTNULL(server, "The module must be bound to an actual server.")
	var/was_disabled = server.research_disabled
	server.research_disabled = TRUE
	server.refresh_working()
	var/offline_result = fabricator.has_cyberpunk_rd_connection()
	server.research_disabled = was_disabled
	server.refresh_working()
	TEST_ASSERT(!offline_result, "A powered-off or disabled server must stop production.")
	TEST_ASSERT(!was_disabled && fabricator.has_cyberpunk_rd_connection(), "The techfab should come online again after the server is restored.")

/datum/unit_test/cyberpunk_management_program_access/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/mob/living/carbon/human/agent = allocate(__IMPLIED_TYPE__)
	agent.mind_initialize()
	agent.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/corporate/benn_agent))
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	TEST_ASSERT(corporation.register_employee(agent, give_service_chip = FALSE), "The Benn agent must receive their registered access.")
	var/datum/computer_file/program/corporate_suite/program = allocate(__IMPLIED_TYPE__)
	program.bind_corporation(corporation.id)
	var/list/data = program.ui_data(agent)
	TEST_ASSERT_NOTNULL(data["staffDispatch"], "A technical agent must see their company's dispatch controls.")
	TEST_ASSERT_NOTNULL(data["supplyVendors"], "A technical agent must be able to view supply.")
	TEST_ASSERT(!data["canManageSupply"], "Supply settings must require the representative.")
	TEST_ASSERT(!data["selected"]?["canManage"], "Corporate edicts must require the representative.")
	TEST_ASSERT(!cyb_can_dispatch_staff(agent, CYBERPUNK_CORP_RYAZNOV), "A Benn agent cannot command another company's NPCs.")

	var/mob/living/carbon/human/representative = allocate(__IMPLIED_TYPE__)
	representative.mind_initialize()
	representative.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/corporate/benn_representative))
	TEST_ASSERT(corporation.register_employee(representative, give_service_chip = FALSE), "The Benn representative must be registered.")
	data = program.ui_data(representative)
	TEST_ASSERT(data["selected"]?["canManage"], "The program must let the representative adopt edicts.")
	TEST_ASSERT(data["canManageSupply"], "The representative must be able to manage supply.")
	TEST_ASSERT_NOTNULL(data["staffDispatch"], "The representative must be able to dispatch.")

	var/list/agent_record = corporation.get_employee(agent)
	agent_record["clearance"] = CYBERPUNK_CORP_GUEST
	TEST_ASSERT(!cyb_can_dispatch_staff(agent, corporation.id), "Dispatch must stop when technical access is withdrawn.")
	corporation.employees -= corporation.get_employee_key(agent)
	corporation.employees -= corporation.get_employee_key(representative)

/datum/unit_test/cyberpunk_reorganized_business_vendor/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/vending/tool/vendor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_machine_module/business_vending_bus/business_bus = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(vendor.install_cyberpunk_module(business_bus), "The vending machine must accept the business module.")
	vendor.cyberpunk_business_id = -42
	var/datum/cyberpunk_machine_module/corporate_vending_bus/ho_shi/partner_chip = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(vendor.install_cyberpunk_module(partner_chip), "A business vendor must accept a provider chip.")
	var/datum/cyberpunk_corporation/provider = vendor.get_cyberpunk_vendor_service_corporation()
	TEST_ASSERT_EQUAL(provider?.id, CYBERPUNK_CORP_HO_SHI, "The chip must offer its own company's subscriptions.")
	TEST_ASSERT(provider.offers_cyberpunk_subscription(), "The provider must offer subscriptions from the start.")
	TEST_ASSERT_EQUAL(vendor.cyberpunk_business_id, -42, "Installing a chip must preserve the vending machine's business.")
	TEST_ASSERT_NULL(vendor.get_cyberpunk_supply_corporation(), "A partner chip must not make the vending machine a corporate asset.")
	TEST_ASSERT(vendor.remove_cyberpunk_module(partner_chip.id), "The provider chip must be removable.")
	TEST_ASSERT_NULL(vendor.get_cyberpunk_vendor_service_corporation(), "Chip removal must end the partnership.")

/datum/unit_test/cyberpunk_reorganized_production/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/rnd/production/techfab/ho_shi/fabricator = locate()
	TEST_ASSERT_NOTNULL(fabricator, "Ho Shi must have its own techfab.")
	var/datum/cyberpunk_corporation/ho_shi = SScyberpunk_corporations.get_cyberpunk_corporation_by_techweb(fabricator.stored_research)
	var/datum/cyberpunk_corporation/benn = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	TEST_ASSERT_EQUAL(ho_shi?.id, CYBERPUNK_CORP_HO_SHI, "The techfab must use the Ho Shi techweb.")
	var/datum/design/ordinary = SSresearch.techweb_designs["starlight_speed_trigger_t3"]
	var/datum/design/syndicate = SSresearch.techweb_designs["suppressor"]
	TEST_ASSERT_NOTNULL(ordinary, "The NT trigger must have a valid design.")
	TEST_ASSERT_NOTNULL(syndicate, "The native Syndicate suppressor must have a valid design.")
	TEST_ASSERT_EQUAL(ordinary.get_cyberpunk_required_technology_id(), TECHWEB_NODE_CYBER_ORGANS_UPGRADED, "NT T3 must use its ordinary technology node.")
	TEST_ASSERT_EQUAL(syndicate.get_cyberpunk_required_technology_id(), TECHWEB_NODE_SYNDICATE_BASIC, "The suppressor must use its native Syndicate node.")
	TEST_ASSERT(syndicate.build_type & fabricator.allowed_buildtypes, "The Syndicate design must fit the mapped techfab.")

	var/list/ho_shi_original = ho_shi.unlocked_technologies
	var/list/benn_original = benn.unlocked_technologies
	ho_shi.unlocked_technologies = list(TECHWEB_NODE_CYBER_ORGANS_UPGRADED = TRUE)
	benn.unlocked_technologies = ho_shi.unlocked_technologies.Copy()
	var/minor_has_nt = ho_shi.can_produce_technology_design(ordinary)
	var/benn_has_nt = benn.can_produce_technology_design(ordinary)
	var/ordinary_can_make_syndicate = ho_shi.can_produce_technology_design(syndicate)
	ho_shi.unlocked_technologies = list(TECHWEB_NODE_SYNDICATE_BASIC = TRUE)
	benn.unlocked_technologies[TECHWEB_NODE_SYNDICATE_BASIC] = TRUE
	var/syndicate_can_make_nt = ho_shi.can_produce_technology_design(ordinary)
	var/minor_has_syndicate = ho_shi.can_produce_technology_design(syndicate)
	var/benn_has_syndicate = benn.can_produce_technology_design(syndicate)
	ho_shi.unlocked_technologies = ho_shi_original
	benn.unlocked_technologies = benn_original

	TEST_ASSERT(minor_has_nt && benn_has_nt, "Both corporations must unlock the NT T3 through normal research.")
	TEST_ASSERT(!ordinary_can_make_syndicate, "NT research must not unlock the Syndicate recipe.")
	TEST_ASSERT(!syndicate_can_make_nt, "Syndicate research must not unlock the NT recipe.")
	TEST_ASSERT(minor_has_syndicate, "Native Syndicate research must independently unlock the Syndicate recipe.")
	TEST_ASSERT(!benn_has_syndicate, "Benn must be capped at NT T3 even if given the Syndicate unlock.")

	var/obj/item/cyberpunk_item_module/speed_trigger/t3/trigger = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/suppressor/attachment = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	fabricator.apply_cyberpunk_fabrication_profile(trigger, "Ho Shi")
	fabricator.apply_cyberpunk_fabrication_profile(attachment, "Benn")
	TEST_ASSERT_EQUAL(trigger.get_cyberpunk_item_tier(), 3, "The ordinary NT module must stay T3 under the specialist brand.")
	TEST_ASSERT_EQUAL(attachment.get_cyberpunk_item_tier(), 4, "The native Syndicate item must stay T4 under a print profile.")
	TEST_ASSERT_EQUAL(get_cyberpunk_item_tier_for_type(attachment.type), 4, "Contracts and catalogs must see the native T4 item.")
	TEST_ASSERT_EQUAL(trigger.get_cyberpunk_manufacturer(), "Ho Shi", "Manufacturing must still mark the manufacturer.")

/datum/unit_test/cyberpunk_reorganized_jobs_and_staff/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/jobs_by_company = list(
		CYBERPUNK_CORP_BENN = list(/datum/job/cyberpunk/corporate/benn_agent, /datum/job/cyberpunk/corporate/benn_representative),
		CYBERPUNK_CORP_RYAZNOV = list(/datum/job/cyberpunk/corporate/ryaznov_agent, /datum/job/cyberpunk/corporate/ryaznov_representative),
		CYBERPUNK_CORP_STARLIGHT = list(/datum/job/cyberpunk/corporate/starlight_agent, /datum/job/cyberpunk/corporate/starlight_representative),
		CYBERPUNK_CORP_MEDICAL = list(/datum/job/cyberpunk/corporate/field_medical_agent, /datum/job/cyberpunk/corporate/field_medical_representative),
		CYBERPUNK_CORP_HO_SHI = list(/datum/job/cyberpunk/corporate/ho_shi_agent, /datum/job/cyberpunk/corporate/ho_shi_representative),
		CYBERPUNK_CORP_BLACKROCK = list(/datum/job/cyberpunk/corporate/blackrock_agent, /datum/job/cyberpunk/corporate/blackrock_representative),
	)
	for(var/corporation_id in jobs_by_company)
		var/list/job_types = jobs_by_company[corporation_id]
		var/datum/job/agent = SSjob.get_job_type(job_types[1])
		var/datum/job/representative = SSjob.get_job_type(job_types[2])
		TEST_ASSERT(agent in SSjob.joinable_occupations, "[corporation_id] agents must be selectable.")
		TEST_ASSERT(representative in SSjob.joinable_occupations, "[corporation_id] representatives must be selectable.")
		var/is_benn = corporation_id == CYBERPUNK_CORP_BENN
		var/agent_seats = is_benn ? 19 : 5
		TEST_ASSERT_EQUAL(agent.total_positions, agent_seats, "[corporation_id] has the wrong agent quota.")
		TEST_ASSERT_EQUAL(agent.spawn_positions, agent_seats, "[corporation_id] must offer those agent slots at round start.")
		TEST_ASSERT_EQUAL(representative.total_positions, 1, "[corporation_id] must have exactly one representative.")
		TEST_ASSERT_EQUAL(representative.spawn_positions, 1, "[corporation_id] must offer one representative at round start.")
		TEST_ASSERT_EQUAL(agent.get_cyberpunk_role_attribute_points(), is_benn ? 2 : 1, "[corporation_id] agent attribute bonus is incorrect.")
		TEST_ASSERT_EQUAL(agent.cyberpunk_role_professional_skill_points, 4, "[corporation_id] agents must get four professional points.")
		TEST_ASSERT_EQUAL(agent.cyberpunk_role_weapon_skill_points, 2, "[corporation_id] agents must get two weapon points.")
		TEST_ASSERT_EQUAL(representative.get_cyberpunk_role_attribute_points(), is_benn ? 4 : 2, "[corporation_id] representative attribute bonus is incorrect.")
		TEST_ASSERT_EQUAL(representative.cyberpunk_role_professional_skill_points, 6, "[corporation_id] representatives must get six professional points.")
		TEST_ASSERT_EQUAL(representative.cyberpunk_role_weapon_skill_points, 2, "[corporation_id] representatives must get two weapon points.")
		var/list/mapped_agent_turfs = list()
		var/list/mapped_rep_turfs = list()
		for(var/obj/effect/landmark/start/spawn_point as anything in GLOB.start_landmarks_list)
			if(spawn_point.name == agent.title)
				mapped_agent_turfs |= get_turf(spawn_point)
			else if(spawn_point.name == representative.title)
				mapped_rep_turfs |= get_turf(spawn_point)
		TEST_ASSERT(length(mapped_agent_turfs) >= agent_seats, "[agent.title] needs a separate mapped tile for each slot.")
		TEST_ASSERT(length(mapped_rep_turfs) >= 1, "[representative.title] needs a mapped spawn tile.")

	for(var/corporation_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_HO_SHI, CYBERPUNK_CORP_BLACKROCK))
		TEST_ASSERT_NOTNULL(SScyberpunk_city_ai.find_corporate_research_workplace(corporation_id), "[corporation_id] needs an operational workplace for NPC research inspections.")

/datum/unit_test/cyberpunk_corporate_specialist_projects/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/duties = list(
		CYBERPUNK_CORP_BENN = "research_inspection",
		CYBERPUNK_CORP_RYAZNOV = "robotics",
		CYBERPUNK_CORP_STARLIGHT = "mine_outbound",
		CYBERPUNK_CORP_MEDICAL = "xenobiology",
		CYBERPUNK_CORP_HO_SHI = "research_inspection",
		CYBERPUNK_CORP_BLACKROCK = "research_inspection",
	)
	for(var/corporation_id in duties)
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		var/turf/post = get_turf(company.get_corporate_workstation())
		TEST_ASSERT_NOTNULL(post, "[corporation_id] needs an HQ for its specialist.")
		var/staff_type = SScyberpunk_city_ai.corporate_specialist_type(corporation_id)
		var/datum/cyberpunk_city_staff_slot/staff = allocate(__IMPLIED_TYPE__, 1, "specialist", corporation_id, staff_type, list(post))
		var/mob/living/carbon/human/cyberpunk_npc/specialist = allocate(staff_type, post, corporation_id, staff)
		var/datum/ai_controller/controller = specialist.ai_controller
		TEST_ASSERT_NOTNULL(controller, "[corporation_id] needs an active specialist controller.")
		controller.set_blackboard_key("cp_staff_project_until", world.time + 1 MINUTES)
		TEST_ASSERT(controller.cyb_plan_specialist(specialist, 2, post), "[corporation_id] must be able to assign a project.")
		TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_STAFF_DUTY], duties[corporation_id], "[corporation_id] picked the wrong duty for its specialization.")
		var/atom/workplace = controller.blackboard[BB_CP_ROUTE_TARGET]
		TEST_ASSERT_NOTNULL(workplace, "[corporation_id] must route to actual equipment or a workplace.")
		if(corporation_id == CYBERPUNK_CORP_STARLIGHT)
			TEST_ASSERT(istype(workplace, /obj/effect/landmark/cyberpunk_city_point/staff_mining_pad), "Trans Travel must depart through the mapped launch pad.")
		else
			TEST_ASSERT_EQUAL(get_cyberpunk_corporate_zone_company(get_area(workplace)), corporation_id, "[corporation_id] must use its own facilities.")
		controller.cyberpunk_clear_city_task()

/datum/unit_test/cyberpunk_corporate_specialist_treatment/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/turf/post = run_loc_floor_bottom_left
	var/turf/patient_tile = get_step(post, EAST)
	for(var/company_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL))
		var/specialist_type = SScyberpunk_city_ai.corporate_specialist_type(company_id)
		var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "specialist", company_id, specialist_type, list(post))
		var/mob/living/carbon/human/cyberpunk_npc/specialist = allocate(specialist_type, post, company_id, slot)
		var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, patient_tile)
		patient.adjust_brute_loss(30)
		patient.set_resting(TRUE, instant = TRUE)
		var/datum/ai_controller/controller = specialist.ai_controller
		TEST_ASSERT(controller.cyb_plan_corporate_care(specialist, post), "[company_id] must notice a wounded civilian lying within reach.")
		TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_STAFF_DUTY], "medicine", "The specialist must choose treatment for the injured civilian.")
		TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_ROUTE_TARGET], patient, "The specialist must target the wounded civilian.")
		var/before = patient.get_brute_loss()
		controller.cyb_run_specialist_duty(specialist, "medicine", patient)
		var/after = patient.get_brute_loss()
		TEST_ASSERT(after < before, "[company_id] must apply real treatment. Brute damage [before] to [after].")
		log_game("CP13 acceptance treatment | [company_id] | ordinary injury, lying patient | brute [before] to [after]")
		qdel(specialist)
		qdel(patient)


/datum/unit_test/cp13_object_pull_occupies_hand/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/turf/nearby = get_step(user, EAST)
	var/obj/item/surgery_tray/tray = allocate(/obj/item/surgery_tray, nearby)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/retractor/retractor = allocate(/obj/item/retractor)
	TEST_ASSERT(user.put_in_inactive_hand(scalpel), "Failed to occupy the other hand")

	if(cyberpunk_uses_city_comms())
		user.base_click_ctrl(tray)
	else
		user.pull_cyberpunk_object_by_hand(tray)
	TEST_ASSERT_EQUAL(user.pulling, tray, "Pulling did not attach the tray")
	var/obj/item/cyberpunk_grab_hold/grip = user.get_active_held_item()
	TEST_ASSERT(istype(grip), "The tray pull did not occupy a hand")
	TEST_ASSERT_EQUAL(grip.grabbed, tray, "The occupied hand was not linked to the tray")

	var/obj/item/surgery_tray/next_tray = allocate(/obj/item/surgery_tray, nearby)
	TEST_ASSERT(user.pull_cyberpunk_object_by_hand(next_tray), "Switching objects could not reuse the hand occupied by the pull")
	TEST_ASSERT_NULL(tray.pulledby, "Switching objects did not release the first tray")
	TEST_ASSERT_EQUAL(user.pulling, next_tray, "The second tray did not become the active pull")
	user.stop_pulling()
	TEST_ASSERT_NULL(user.get_active_held_item(), "Stopping the pull kept the hand occupied")
	TEST_ASSERT_NULL(user.cyberpunk_grab_hold_item, "Stopping the pull left a registered grip")

	TEST_ASSERT(user.put_in_active_hand(retractor), "Failed to fill the second hand")
	TEST_ASSERT(!user.pull_cyberpunk_object_by_hand(tray), "The user pulled an object with both hands occupied")
	TEST_ASSERT_NULL(user.pulling, "A rejected pull left the object attached")
	TEST_ASSERT_EQUAL(user.get_active_held_item(), retractor, "The rejected pull displaced an existing item")
