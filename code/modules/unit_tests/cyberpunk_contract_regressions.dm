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
	orderer.equip_to_slot(orderer_id, ITEM_SLOT_NECK)
	worker.equip_to_slot(worker_id, ITEM_SLOT_NECK)
	orderer_account.account_balance = 300
	worker_account.account_balance = 50

	var/obj/item/reagent_containers/cup/glass/bottle/beer/beer = allocate(__IMPLIED_TYPE__)
	worker.put_in_active_hand(beer)
	var/list/params = list("contract_type" = CYBERPUNK_CONTRACT_MINING, "title" = "Request two people", "target" = beer.name, "target_type" = "[beer.type]", "destination_kind" = "creator", "payment" = "100", "deposit" = "10")
	var/datum/cyberpunk_contract/contract = SSeconomy.create_cyberpunk_contract(orderer, params)
	TEST_ASSERT_NOTNULL(contract, "An orderer with funding must be able to publish a request.")
	TEST_ASSERT_EQUAL(orderer_account.account_balance, 200, "Publishing reserves the payment.")
	TEST_ASSERT(!contract.accept(orderer), "The orderer cannot take their own request.")
	if(!worker.mind)
		worker.mind_initialize()
	var/datum/cp13_passport/passport = allocate(__IMPLIED_TYPE__)
	worker.mind.city_passport = passport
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
	worker.mind.city_passport = null
	expired.timeout_check()
	TEST_ASSERT_EQUAL(expired.status, CYBERPUNK_CONTRACT_FAILED, "A request with no submission must fail at the deadline.")
	TEST_ASSERT(!expired.fail(), "An expired contract must not settle twice.")
	TEST_ASSERT_EQUAL(passport.completed(), 1, "A completed request must count once.")
	TEST_ASSERT_EQUAL(passport.results[CYBERPUNK_CONTRACT_MINING][2], 1, "The original contractor retains their failure when offline.")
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

/datum/unit_test/cyberpunk_business_pending_order/Run()
	var/datum/cyberpunk_business/business = allocate(__IMPLIED_TYPE__)
	var/datum/job/job = SSjob.get_job_type(/datum/job/cyberpunk/city_worker)
	var/datum/bank_account/account = allocate(__IMPLIED_TYPE__, "QA Business", job)
	business.account_id = account.account_id
	business.tax_debt = 11
	business.access_id = "test-business"
	account.account_debt = 353
	var/datum/cyberpunk_business_delivery/pending = allocate(__IMPLIED_TYPE__)
	pending.cost = 456
	pending.financed = 333
	business.deliveries += pending
	for(var/repeat in 1 to 2)
		var/list/record = business.to_persistent_record()
		var/list/meta = record["meta"]
		TEST_ASSERT_EQUAL(meta["account_balance"], 123, "Only the paid portion of an unfulfilled order is refundable.")
		TEST_ASSERT_EQUAL(meta["account_debt"], 20, "Existing bank debt survives a mid-round or disconnected save.")
		TEST_ASSERT_EQUAL(account.account_balance, 0, "Saving must never credit the live account.")
		TEST_ASSERT_EQUAL(account.account_debt, 353, "Saving must never reduce live debt.")
		TEST_ASSERT_EQUAL(pending.status, "enroute", "The shipment must remain live.")
	var/list/final_record = business.to_persistent_record(clear_bank_debt = TRUE)
	TEST_ASSERT_EQUAL(final_record["meta"]["account_balance"], 123, "Forgiven debt must never be converted to cash.")
	TEST_ASSERT_EQUAL(final_record["meta"]["account_debt"], 0, "Online round-end settlement clears the residual bank debt.")
	TEST_ASSERT_EQUAL(final_record["meta"]["tax_debt"], 11, "Taxes are independent of the bank loan.")
	pending.status = "completed"
	var/list/complete_record = business.to_persistent_record()
	TEST_ASSERT_EQUAL(complete_record["meta"]["account_balance"], 0, "Delivered orders must not be refunded.")
	TEST_ASSERT_EQUAL(complete_record["meta"]["account_debt"], 353, "Delivered orders remain due.")

/datum/unit_test/cyberpunk_business_staff_permissions/Run()
	var/datum/cyberpunk_business/business = allocate(__IMPLIED_TYPE__)
	business.terminal = allocate(/obj/machinery/computer/business_terminal, run_loc_floor_bottom_left)
	business.access_id = "test-business"
	var/mob/living/carbon/human/consistent/owner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	owner.real_name = "Business Owner"
	business.owner_character_key = business.user_key(owner)
	worker.real_name = "Иван Сергеев"
	TEST_ASSERT(!business.can_view(worker), "A public terminal cannot grant access to the business.")
	TEST_ASSERT(business.add_employee(owner, worker.real_name, 55), "A Cyrillic name must be accepted.")
	var/list/invitation = business.to_ui_data(worker)
	TEST_ASSERT(invitation["canAcceptEmployment"] && invitation["offeredWage"] == 55 && !length(business.employees), "The candidate sees the wage before accepting.")
	TEST_ASSERT(!("balance" in invitation) && !("warehouse" in invitation), "A job offer must not disclose business records.")
	TEST_ASSERT(!business.answer_employee_invite(worker, 60, TRUE), "An outdated offer cannot be accepted at another rate.")
	TEST_ASSERT(business.answer_employee_invite(worker, 55, FALSE), "The candidate can decline.")
	TEST_ASSERT(!length(business.employees) && !business.can_view(worker), "Refusal grants neither employment nor access.")
	TEST_ASSERT(business.add_employee(owner, worker.real_name, 55), "The owner can send another invitation.")
	TEST_ASSERT(business.answer_employee_invite(worker, 55, TRUE), "The worker must be able to claim the invitation.")
	TEST_ASSERT(business.toggle_employee_access(owner, worker.real_name, CYBERPUNK_BUSINESS_ACCESS_STAFF), "Grant personnel access.")
	TEST_ASSERT(!business.set_employee_wage(worker, worker.real_name, 95), "Personnel access does not confer wage authority.")
	TEST_ASSERT(!business.remove_employee(worker, worker.real_name), "Personnel access does not confer dismissal rights.")
	TEST_ASSERT(!business.set_employee_wage(owner, worker.real_name, -15), "The owner cannot set an invalid wage.")
	TEST_ASSERT(business.set_employee_wage(owner, worker.real_name, 35), "The owner can reduce a wage.")
	TEST_ASSERT(business.set_employee_wage(owner, worker.real_name, 95), "The owner can raise a wage without a second invitation.")
	var/datum/bank_account/funds = allocate(__IMPLIED_TYPE__, "Employer", null)
	var/datum/bank_account/personal = allocate(__IMPLIED_TYPE__, worker.real_name, null)
	business.account_id = funds.account_id
	funds.account_balance = 300
	personal.account_balance = 0
	business.last_payroll_at = world.time - CYBERPUNK_BUSINESS_PAYROLL_INTERVAL
	TEST_ASSERT(business.process_payroll() && personal.account_balance == 95 && funds.account_balance == 205, "The next payroll must use the latest wage.")
	TEST_ASSERT(!business.has_access(worker, CYBERPUNK_BUSINESS_ACCESS_FINANCE), "A new employee cannot withdraw funds.")
	TEST_ASSERT(!business.set_auto_pay_taxes(worker, TRUE), "Automatic payments require finance permission.")
	TEST_ASSERT(business.toggle_employee_access(owner, worker.real_name, CYBERPUNK_BUSINESS_ACCESS_STOCK), "Grant stock permission.")
	TEST_ASSERT(business.has_access(worker, CYBERPUNK_BUSINESS_ACCESS_STOCK), "The new permission must take effect.")
	TEST_ASSERT(!business.set_settings(worker, list("name" = "Unapproved")), "Access to the terminal cannot change the registration.")
	var/list/worker_view = business.to_ui_data(worker)
	TEST_ASSERT(worker_view["canStock"] && !worker_view["canFinance"] && !worker_view["isOwner"], "The terminal must show only the worker's actual permissions.")
	var/list/owner_view = business.to_ui_data(owner)
	TEST_ASSERT(owner_view["canEdit"] && owner_view["isOwner"], "The owner must be able to edit the registration.")
	var/obj/machinery/computer/business_terminal/mapped/fixed_terminal = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	business.id = -1
	SScyberpunk_property.cyberpunk_businesses["[business.id]"] = business
	var/list/fixed_view = fixed_terminal.ui_data(worker)
	SScyberpunk_property.cyberpunk_businesses -= "[business.id]"
	TEST_ASSERT(fixed_view["fixedBusiness"] && !fixed_view["business"] && !length(fixed_view["businesses"]), "A fixed terminal must never fall back to another employer.")
	TEST_ASSERT(business.remove_employee(owner, worker.real_name), "Remove the employee.")
	TEST_ASSERT(!business.set_employee_wage(owner, worker.real_name, 50), "A dismissed employee cannot be paid via a stale action.")
	business.last_payroll_at = world.time - CYBERPUNK_BUSINESS_PAYROLL_INTERVAL
	TEST_ASSERT(!business.process_payroll() && personal.account_balance == 95, "Payroll stops immediately after dismissal.")
	TEST_ASSERT(!business.has_access(worker, CYBERPUNK_BUSINESS_ACCESS_STOCK), "A former employee cannot manage the warehouse.")

/datum/unit_test/cyberpunk_holopay_commission/Run()
	var/datum/cyberpunk_business/business = allocate(__IMPLIED_TYPE__)
	business.terminal = allocate(/obj/machinery/computer/business_terminal, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/owner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	owner.real_name = "Shop Owner"
	worker.real_name = "Водитель такси"
	business.owner_character_key = business.user_key(owner)
	var/datum/bank_account/funds = allocate(__IMPLIED_TYPE__, "Taxi", null)
	var/datum/bank_account/personal = allocate(__IMPLIED_TYPE__, worker.real_name, null)
	var/datum/bank_account/payer = allocate(__IMPLIED_TYPE__, "Customer", null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = personal
	worker.equip_to_slot(badge, ITEM_SLOT_NECK)
	business.account_id = funds.account_id
	funds.account_balance = 0
	personal.account_balance = 0
	payer.account_balance = 110
	TEST_ASSERT(business.add_employee(owner, worker.real_name, 10) && business.answer_employee_invite(worker, 10, TRUE), "Hire the cashier.")
	var/employee_key = SSeconomy.get_cyberpunk_contract_participant_key(worker, personal)
	TEST_ASSERT(!business.set_commission_limit(worker, employee_key, 100), "A cashier cannot raise their own limit.")
	TEST_ASSERT(business.set_commission_limit(owner, employee_key, 40), "The owner sets a maximum.")
	TEST_ASSERT(!business.set_commission(worker, 41) && business.set_commission(worker, 30), "The cashier may reduce their share within the limit.")
	var/list/preset = business.register_settings(worker)
	preset["name"] = "Cab"
	preset["fee"] = 101
	var/datum/cyberpunk_business/restored = allocate(__IMPLIED_TYPE__)
	restored.hydrate_from_persistent(list("name" = "Taxi", "meta" = list("employees" = business.employees.Copy())))
	TEST_ASSERT(restored.register_settings(worker)["fee"] == 101 && restored.commission(worker) == 30, "Restored registers use the employee's last preset.")
	TEST_ASSERT(holopay_transaction(payer, personal, 101, "Service", business, worker), "Accept an odd total.")
	TEST_ASSERT(funds.account_balance == 71 && personal.account_balance == 30 && payer.account_balance == 9, "No rounding loss.")
	TEST_ASSERT(!holopay_transaction(payer, personal, 10, "Service", business, worker), "Do not split a declined payment.")
	TEST_ASSERT(holopay_transaction(payer, personal, 8, "Service", business, worker, TRUE), "Accept a tip.")
	TEST_ASSERT(funds.account_balance == 71 && personal.account_balance == 38 && payer.account_balance == 1, "The tip goes only to the cashier.")
	TEST_ASSERT(business.remove_employee(owner, employee_key), "Dismiss the cashier.")
	TEST_ASSERT(!holopay_transaction(payer, personal, 1, "Service", business, worker) && payer.account_balance == 1, "Old register sessions cannot charge after dismissal.")

/datum/unit_test/cyberpunk_holopay_register/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/mob/living/carbon/human/customer = cp13_demon_subject()
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = allocate(/datum/bank_account, operator.real_name, null)
	TEST_ASSERT(operator.put_in_active_hand(badge), "Cashier could not hold the projection card.")
	var/turf/desk = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/structure/holopay/stand = allocate(__IMPLIED_TYPE__, desk)
	TEST_ASSERT(stand.assign_card(desk, badge, operator), "Cannot place the personal register.")
	badge.my_store = stand
	var/list/settings = stand.ui_data(operator)
	TEST_ASSERT(settings["canEdit"] && !stand.can_configure(customer), "Only the ID holder should open settings.")
	TEST_ASSERT(operator.can_invoice(customer) && !operator.can_invoice(operator), "Invoice adjacency or self check failed.")
	TEST_ASSERT_EQUAL(customer.click_alt(operator), CLICK_ACTION_BLOCKING, "An offline target cannot accept an invoice.")
	customer.forceMove(run_loc_floor_top_right)
	TEST_ASSERT(findtext(customer.holopay_contact_error(operator), "вплотную"), "Missing invoice range feedback.")
	TEST_ASSERT(!operator.can_invoice(customer), "A local invoice remained possible after walking away.")
	operator.dropItemToGround(badge)
	TEST_ASSERT(!stand.can_configure(operator), "Cashier retained control after losing the projection card.")
	TEST_ASSERT(operator.put_in_active_hand(badge), "Failed to recover the projection card.")
	TEST_ASSERT(stand.attackby_secondary(badge, operator) == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN && QDELETED(stand) && !badge.my_store, "The original ID failed to retract its register.")

/datum/unit_test/cyberpunk_taxi_passengers/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/vehicle/sealed/car/cyberpunk/car = allocate(__IMPLIED_TYPE__, start)
	STOP_PROCESSING(SSfastprocess, car)
	var/obj/item/cyberpunk_vehicle_part/taximeter/module = allocate(__IMPLIED_TYPE__)
	car.install_vehicle_part(module.build_part_datum())
	var/list/seats = list()
	for(var/index in 1 to 3)
		var/mob/living/carbon/human/consistent/rider = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
		var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
		badge.registered_account = allocate(/datum/bank_account, "Rider [index]", null)
		badge.registered_account.account_balance = 100
		rider.equip_to_slot(badge, ITEM_SLOT_NECK)
		seats += rider
	var/mob/living/driver = seats[1]
	var/mob/living/first = seats[2]
	var/mob/living/second = seats[3]
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.is_driver(driver), "The first rider can drive an unpaired car.")
	TEST_ASSERT(car.cabin_action(driver, "lock", list()) && !car.enter_checks(first), "A locked door rejects entry.")
	TEST_ASSERT(car.cabin_action(driver, "lock", list()) && car.mob_enter(first, TRUE), "Unlock and board.")
	TEST_ASSERT(!car.cabin_action(first, "lock", list()), "Only the driver controls the doors.")
	TEST_ASSERT(car.cabin_action(driver, "startTaxi", list()), "Start the meter.")
	var/datum/cyberpunk_taxi_trip/trip = car.taxi_trip
	TEST_ASSERT(!car.cabin_action(first, "acceptFare", list("trip" = car.taxi_sequence - 1)), "A confirmation for a previous ride is invalid.")
	TEST_ASSERT(!trip.accept(driver) && car.cabin_action(first, "acceptFare", list("trip" = car.taxi_sequence)), "Passengers must opt in independently.")
	TEST_ASSERT(!car.cabin_action(driver, "setTariff", list("base" = 500, "distance" = 20, "wait" = 50)), "Never change an accepted fare.")
	trip.pixels += 10 * ICON_SIZE_X
	TEST_ASSERT(car.mob_enter(second, TRUE) && !trip.fare(second), "Late boarders are not charged automatically.")
	TEST_ASSERT(trip.accept(second) && !trip.accept(first), "Accepting twice cannot reset the initial fare.")
	trip.wait_time += 1 MINUTES
	TEST_ASSERT(trip.fare(first) == 17 && trip.fare(second) == 15, "Bill only the distance and waiting time since acceptance.")
	car.mob_exit(first, TRUE)
	TEST_ASSERT(first.get_bank_account().account_balance == 83 && !trip.settle(first), "Exit charges once.")
	trip.pixels += 10 * ICON_SIZE_X
	car.mob_exit(driver, TRUE)
	TEST_ASSERT(!car.taxi_trip && second.get_bank_account().account_balance == 83 && driver.get_bank_account().account_balance == 134, "Driver exit settles remaining passengers once.")
	var/list/record = car.cyberpunk_to_persistent_record()
	car.cyberpunk_apply_persistent_record(record)
	var/datum/cyberpunk_vehicle_part/restored = car.get_vehicle_part("taximeter")
	TEST_ASSERT(restored?.taxi_settings?["wait"] == 5 && !car.taxi_trip, "The garage keeps the device, never passenger debts.")

/datum/unit_test/cyberpunk_business_bay/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/turf/center = locate(base.x + 3, base.y + 3, base.z)
	var/mob/living/carbon/human/consistent/owner = allocate(__IMPLIED_TYPE__, base)
	owner.real_name = "Warehouse Owner"
	var/datum/cyberpunk_business/business = allocate(__IMPLIED_TYPE__)
	business.id = -11
	business.terminal = allocate(/obj/machinery/computer/business_terminal, base)
	business.owner_character_key = business.user_key(owner)
	business.legal = FALSE
	business.premises_valid = TRUE
	business.warehouse_enabled = TRUE
	var/obj/structure/cyberpunk_business_unload_zone/marked = allocate(__IMPLIED_TYPE__, center)
	TEST_ASSERT(business.validate_warehouse(owner), "A new warehouse should connect its marked bay.")
	TEST_ASSERT_EQUAL(business.get_unload_zone(), marked, "Use the existing bay, not the operator's position.")
	TEST_ASSERT(business.set_warehouse(owner, list("enabled" = "1", "unload_zone" = "1,1,1", "buy_links" = "2, 4")), "Warehouse configuration failed.")
	TEST_ASSERT_EQUAL(business.get_unload_zone(), marked, "Changing warehouse settings must not relocate the bay.")
	TEST_ASSERT_EQUAL(length(business.warehouse_buy_links), 2, "Two selected suppliers should be stored.")
	var/list/record = business.to_ui_data(owner, TRUE)
	TEST_ASSERT(!("unloadZone" in record["warehouse"]), "Coordinates are not a terminal control.")
	TEST_ASSERT(!("registeredTo" in record), "Registration is managed by the city.")
	business.registered_to = CYBERPUNK_CORP_STARLIGHT
	business.set_settings(owner, list("name" = "Market", "legal" = "0", "registered_to" = "city"))
	TEST_ASSERT_EQUAL(business.registered_to, CYBERPUNK_CORP_STARLIGHT, "Editing a shop cannot redirect its taxes.")
	var/datum/cyberpunk_business/second = allocate(__IMPLIED_TYPE__)
	second.id = -12
	second.terminal = business.terminal
	second.legal = FALSE
	second.owner_character_key = business.owner_character_key
	second.premises_valid = TRUE
	second.warehouse_enabled = TRUE
	TEST_ASSERT(!second.validate_warehouse(owner) && !second.get_unload_zone() && marked.business_id == business.id, "An occupied beacon must not be taken.")
	var/obj/machinery/autolathe/lathe = allocate(__IMPLIED_TYPE__, center)
	var/list/available = business.get_warehouse_equipment()
	TEST_ASSERT(available["unlinkedFabricators"] > 0, "A new lathe should be available for supply.")
	TEST_ASSERT(business.link_nearby_production_machines(owner), "A lathe can draw materials from its own warehouse.")
	TEST_ASSERT_EQUAL(lathe.cyberpunk_business_id, business.id, "The lathe was not linked to the warehouse.")
	var/list/linked = business.get_warehouse_equipment()
	TEST_ASSERT_EQUAL(linked["unlinkedFabricators"], 0, "No repeated link button after connecting the machines.")
	second.link_nearby_production_machines(owner)
	TEST_ASSERT_EQUAL(lathe.cyberpunk_business_id, business.id, "Another warehouse cannot claim a linked lathe.")
	TEST_ASSERT(business.set_buyer_adjustment(owner, "civilian", -5), "The available customer group must be selectable.")
	SScyberpunk_property.cyberpunk_businesses["[business.id]"] = business
	var/list/view_data = cyberpunk_business_terminal_ui_data(owner, business.id, business.terminal)
	SScyberpunk_property.cyberpunk_businesses -= "[business.id]"
	TEST_ASSERT(!view_data["canRegisterHere"] && !view_data["canTransferHere"], "No duplicate registration at an occupied terminal.")
	TEST_ASSERT_EQUAL(view_data["adjustments"]?["civilian"], -5, "Displayed price adjustment must match saved terms.")

/// Isolate the destructive room replacement from test landmarks and other fixtures.
/area/cp13_archive_fixture
	name = "Archive fixture"
	requires_power = FALSE
	static_lighting = FALSE
	cyberpunk_world_tags = list("apartment", "business")

/// In-memory character archive. Unit tests never read or replace a player's preferences.
/mob/living/carbon/human/consistent/property_owner
	var/list/property_records = list()

/mob/living/carbon/human/consistent/property_owner/cyberpunk_read_persistent_area_records(preference_type)
	return property_records[preference_type] || list()

/datum/unit_test/cyberpunk_apartment_registration/Run()
	var/turf/base = get_step(run_loc_floor_bottom_left, NORTHEAST)
	var/area/previous = get_area(base)
	var/area/address = new /area/cp13_archive_fixture
	base.change_area(previous, address)
	previous.get_zlevel_turf_lists()
	var/mob/living/carbon/human/consistent/property_owner/owner = allocate(__IMPLIED_TYPE__, base)
	owner.real_name = "Apartment Owner"
	if(!owner.has_neural_implant())
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(owner, special = TRUE)
	var/obj/machinery/computer/apartment_terminal/home = allocate(__IMPLIED_TYPE__, base)
	var/obj/machinery/computer/apartment_terminal/other = allocate(__IMPLIED_TYPE__, get_step(base, EAST))
	home.set_is_operational(TRUE)
	other.set_is_operational(TRUE)
	var/owner_key = SScyberpunk_property.get_cyberpunk_business_key(owner, owner.get_bank_account())
	owner.property_records[/datum/preference/cyberpunk_apartment_records] = list(list(
		"id" = "[owner_key]:[address.type]", "owner_key" = owner_key, "area_type" = "[address.type]",
		"name" = "Home", "snapshot" = cyberpunk_persistent_area_capture(address, home),
	))
	var/list/before = home.ui_data(owner)
	var/skipped = SScyberpunk_property.transfer_property_record(owner, home)
	var/bypassed = cyberpunk_apartment_terminal_ui_act("load", list("id" = 1), owner, home)
	cyberpunk_apartment_terminal_ui_act("create", list("name" = "Home"), owner, home)
	var/datum/cyberpunk_apartment/apartment = SScyberpunk_property.get_cyberpunk_apartment(home.apartment_id)
	var/list/registered = home.ui_data(owner)
	other.apartment_id = home.apartment_id
	var/list/remote = other.ui_data(owner)
	var/foreign_load = cyberpunk_apartment_terminal_ui_act("load", list("id" = home.apartment_id), owner, other)
	var/transfer = SScyberpunk_property.transfer_property_record(owner, home)
	var/overwritten = apartment?.save_apartment(owner)
	var/first_restore = apartment?.load_apartment(owner)
	var/second_restore = apartment?.load_apartment(owner)
	base.change_area(address, previous)
	qdel(address)
	SScyberpunk_property.cyberpunk_apartments -= "[home.apartment_id]"
	TEST_ASSERT(before["canBindHere"] && !before["apartment"] && !skipped && !bypassed, "An archive cannot bind an unregistered apartment.")
	TEST_ASSERT(apartment && registered["apartment"]?["canRestore"] && !registered["apartment"]["loadedThisRound"], "Only registration unlocks an explicit restore.")
	TEST_ASSERT(!registered["apartments"] && !registered["apartment"]["history"], "Only the local property is sent to its terminal.")
	TEST_ASSERT(!foreign_load && !remote["apartment"] && !transfer, "Neither a second terminal nor an import may overwrite the pending archive.")
	TEST_ASSERT(!overwritten && first_restore && !second_restore && !apartment.restore_pending, "A pending archive must be protected and load exactly once.")
	qdel(apartment)

/datum/unit_test/cyberpunk_business_registration/Run()
	var/turf/base = get_step(run_loc_floor_bottom_left, NORTHEAST)
	var/area/previous = get_area(base)
	var/area/address = new /area/cp13_archive_fixture
	base.change_area(previous, address)
	previous.get_zlevel_turf_lists()
	var/mob/living/carbon/human/consistent/property_owner/owner = allocate(__IMPLIED_TYPE__, base)
	owner.real_name = "Business Owner"
	if(!owner.has_neural_implant())
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(owner, special = TRUE)
	var/obj/machinery/computer/business_terminal/terminal = allocate(__IMPLIED_TYPE__, base)
	terminal.set_is_operational(TRUE)
	var/owner_key = SScyberpunk_property.get_cyberpunk_business_key(owner, owner.get_bank_account())
	var/obj/structure/chair/chair = allocate(__IMPLIED_TYPE__, base)
	var/list/record = list(
		"id" = "[owner_key]:[address.type]", "owner_key" = owner_key, "area_type" = "[address.type]", "saved_at" = 123,
		"name" = "Old Shop", "meta" = list("account_balance" = 777, "tax_debt" = 15, "warehouse_enabled" = TRUE),
		"snapshot" = cyberpunk_persistent_area_capture(address, terminal),
	)
	qdel(chair)
	owner.property_records[/datum/preference/cyberpunk_business_records] = list(record)
	var/list/form = list("name" = "New Shop", "legal" = "0")
	cyberpunk_business_terminal_ui_act("create", form, owner, terminal)
	var/stale_accepted = terminal.business_id
	form["archiveVersion"] = "123"
	cyberpunk_business_terminal_ui_act("create", form, owner, terminal)
	var/datum/cyberpunk_business/fresh = SScyberpunk_property.get_cyberpunk_business(terminal.business_id)
	var/can_equip = fresh?.can_collect_equipment(owner, terminal)
	if(fresh)
		cyberpunk_business_terminal_ui_act("set_auto_pay_taxes", list("id" = fresh.id, "enabled" = 1), owner, terminal)
	SScyberpunk_property.cyberpunk_businesses -= "[terminal.business_id]"
	terminal.business_id = null
	cyberpunk_business_terminal_ui_act("resume", form, owner, terminal)
	var/datum/cyberpunk_business/resumed = SScyberpunk_property.get_cyberpunk_business(terminal.business_id)
	SScyberpunk_property.cyberpunk_businesses -= "[terminal.business_id]"
	var/restored_furniture = locate(/obj/structure/chair) in base
	base.change_area(address, previous)
	qdel(address)
	TEST_ASSERT(!stale_accepted, "Stale registration must not overwrite an existing archive.")
	TEST_ASSERT(fresh && fresh.name == "New Shop" && !fresh.restore_snapshot && !fresh.tax_debt, "A new registration must not hydrate the old business.")
	TEST_ASSERT(can_equip && fresh.auto_pay_taxes, "A new business can use its warehouse equipment and switch on automatic payments.")
	qdel(fresh.get_account())
	qdel(fresh)
	TEST_ASSERT(resumed && resumed.name == "Old Shop" && resumed.tax_debt == 15 && resumed.get_account()?.account_balance == 777, "Explicit resumption returns the saved account and taxes.")
	TEST_ASSERT(restored_furniture && resumed.loaded_this_round && !resumed.restore_snapshot && resumed.can_collect_equipment(owner, terminal), "Resuming restores furniture and makes equipment available immediately.")
	qdel(resumed.get_account())
	qdel(resumed)

/datum/unit_test/cyberpunk_business_equipment/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/turf/center = locate(base.x + 3, base.y + 3, base.z)
	var/mob/living/carbon/human/consistent/owner = allocate(__IMPLIED_TYPE__, base)
	owner.real_name = "Business Equipment Owner"
	var/mob/living/carbon/human/consistent/visitor = allocate(__IMPLIED_TYPE__, base)
	visitor.real_name = "Other Shop"
	var/obj/machinery/computer/business_terminal/terminal = allocate(__IMPLIED_TYPE__, base)
	terminal.set_is_operational(TRUE)
	var/datum/cyberpunk_business/business = allocate(__IMPLIED_TYPE__)
	business.id = -15
	business.terminal = terminal
	business.owner_character_key = business.user_key(owner)
	business.legal = FALSE
	business.premises_valid = TRUE
	business.warehouse_enabled = TRUE
	TEST_ASSERT(!business.validate_warehouse(owner), "An empty room must keep its beacon at the terminal.")
	TEST_ASSERT(!business.collect_beacon(owner, null), "Remote programs cannot dispense hardware.")
	TEST_ASSERT(!business.collect_beacon(visitor, terminal), "A visitor cannot take a beacon.")
	TEST_ASSERT(business.collect_beacon(owner, terminal), "The warehouse manager can take the folded beacon.")
	var/obj/item/cyberpunk_business_beacon/beacon = business.portable_beacon?.resolve()
	TEST_ASSERT(beacon && owner.is_holding(beacon), "The beacon should be issued in hand.")
	TEST_ASSERT(!business.collect_beacon(owner, terminal), "Cannot issue another beacon while the first one exists.")
	TEST_ASSERT(!business.deploy_beacon(owner, beacon, base) && owner.is_holding(beacon), "A blocked tile must not consume the beacon.")
	TEST_ASSERT_NULL(cyberpunk_persistent_capture_movable(beacon, base, base, terminal), "A portable beacon cannot be duplicated by snapshots.")
	TEST_ASSERT(beacon.interact_with_atom(terminal, owner, list()) == ITEM_INTERACT_SUCCESS && QDELETED(beacon), "Return the beacon to its own terminal.")
	TEST_ASSERT(business.collect_beacon(owner, terminal), "Returned equipment is available for pickup.")
	beacon = business.portable_beacon?.resolve()
	owner.forceMove(center)
	beacon.attack_self(owner)
	var/obj/structure/cyberpunk_business_unload_zone/zone = business.get_unload_zone()
	TEST_ASSERT(zone && get_turf(zone) == center && business.warehouse_valid, "Deployment should activate the warehouse at the chosen center.")
	var/datum/cyberpunk_business_delivery/job = allocate(__IMPLIED_TYPE__)
	business.deliveries += job
	TEST_ASSERT(!business.fold_beacon(owner, zone), "A delivery needs a stable landing point.")
	job.status = "completed"
	SScyberpunk_property.cyberpunk_businesses["[business.id]"] = business
	zone.attack_hand(owner, list())
	SScyberpunk_property.cyberpunk_businesses -= "[business.id]"
	TEST_ASSERT(QDELETED(zone) && !business.warehouse_valid, "Folding should pause deliveries.")
	TEST_ASSERT(!business.validate_warehouse(owner) && !business.get_unload_zone(), "Warehouse updates cannot replace an issued beacon.")
	beacon = business.portable_beacon?.resolve()
	// The eastern neighbor borders the wall of the 5x5 test room. Only the western footprint fits.
	TEST_ASSERT(!business.deploy_beacon(owner, beacon, get_step(center, EAST)) && owner.is_holding(beacon), "All nine tiles must fit before deploying.")
	var/turf/next = get_step(center, WEST)
	TEST_ASSERT_EQUAL(beacon.interact_with_atom(next, owner, list()), ITEM_INTERACT_SUCCESS, "A moved beacon should be reusable.")
	zone = business.get_unload_zone()
	TEST_ASSERT_EQUAL(get_turf(zone), next, "Moved warehouse must use the new destination.")
	var/list/saved = cyberpunk_persistent_capture_movable(zone, next, base, terminal)
	TEST_ASSERT_EQUAL(saved["cyberpunk_unload_business_id"], business.id, "The deployed pad must survive a save.")
	TEST_ASSERT_EQUAL(saved["x"], next.x - base.x, "Store the new pad relative to the terminal.")
	qdel(zone)

	owner.forceMove(base)
	var/obj/machinery/vending/tool/vendor = allocate(__IMPLIED_TYPE__, center)
	TEST_ASSERT(!business.collect_vendor_module(visitor, terminal), "Only stock managers may request a module.")
	TEST_ASSERT(business.collect_vendor_module(owner, terminal), "Dispense a business bus for an unequipped vendor.")
	var/obj/item/cyberpunk_machine_module/business_vending_bus/bus = locate() in owner
	TEST_ASSERT(bus && vendor.business_bus_issued, "The terminal must issue a real vending bus.")
	TEST_ASSERT(!business.collect_vendor_module(owner, terminal), "One machine cannot dispense unlimited modules.")
	var/list/vendor_entry = cyberpunk_persistent_capture_movable(vendor, center, base, terminal)
	TEST_ASSERT(vendor_entry["business_bus_issued"], "Saving must remember issued modules.")
	TEST_ASSERT(vendor.apply_cyberpunk_module(bus.create_module_datum(), owner), "The issued module must fit the vendor.")
	qdel(bus)
	TEST_ASSERT(business.link_nearby_vendors(owner) && vendor.cyberpunk_business_id == business.id, "Equipped vendor can link to business.")
	TEST_ASSERT(vendor.remove_cyberpunk_module("business_vending_bus", owner) && !vendor.cyberpunk_business_id, "Extracting the link module disconnects the vendor.")

/datum/unit_test/cyberpunk_business_offers/Run()
	var/datum/cyberpunk_business/seller = allocate(__IMPLIED_TYPE__)
	var/datum/cyberpunk_business/buyer = allocate(__IMPLIED_TYPE__)
	var/turf/base = run_loc_floor_bottom_left
	var/turf/center = locate(base.x + 3, base.y + 3, base.z)
	seller.id = -13
	buyer.id = -14
	seller.terminal = allocate(/obj/machinery/computer/business_terminal, base)
	seller.legal = FALSE
	seller.warehouse_enabled = TRUE
	seller.warehouse_valid = TRUE
	var/obj/structure/cyberpunk_business_unload_zone/zone = allocate(__IMPLIED_TYPE__, center)
	zone.bind_business(seller)
	var/datum/bank_account/account = allocate(__IMPLIED_TYPE__, "Warehouse", SSjob.get_job_type(/datum/job/cyberpunk/city_worker))
	seller.account_id = account.account_id
	seller.add_stock("cable", 11)
	seller.set_stock_item_type("cable", /obj/item/stack/cable_coil)
	seller.warehouse_prices["cable"] = 20
	seller.warehouse_buyer_adjustments["civilian"] = -10
	seller.warehouse_surplus_percent = 50
	SScyberpunk_property.cyberpunk_businesses["[seller.id]"] = seller
	var/list/quoted = SScyberpunk_property.get_cyberpunk_business_warehouse_options(buyer)
	seller.warehouse_sell_links = list("42")
	var/list/restricted = SScyberpunk_property.get_cyberpunk_business_warehouse_options(buyer)
	SScyberpunk_property.cyberpunk_businesses -= "[seller.id]"
	var/list/offer
	for(var/list/partner as anything in quoted)
		if(partner["id"] == seller.id && length(partner["offers"]))
			offer = partner["offers"][1]
	TEST_ASSERT_NOTNULL(offer, "Available partner goods must be selectable.")
	TEST_ASSERT_EQUAL(offer["amount"], 5, "Only sellable units should be offered.")
	TEST_ASSERT_EQUAL(offer["price"], 18, "The order form must quote the buyer's actual price.")
	for(var/list/partner as anything in restricted)
		if(partner["id"] == seller.id)
			TEST_ASSERT(!length(partner["offers"]), "A restricted seller must not expose goods to this buyer.")

/datum/unit_test/cyberpunk_human_ai_missing_department/Run()
	if(HAS_TRAIT(SSstation, STATION_TRAIT_HUMAN_AI))
		return
	var/datum/station_trait/job/human_ai/trait = allocate(__IMPLIED_TYPE__)
	var/list/previous = SSjob.joinable_departments_by_type
	SSjob.joinable_departments_by_type = list()
	trait.remove_ai_job(SSjob)
	SSjob.joinable_departments_by_type = previous
	TEST_ASSERT(QDELETED(trait), "A roster without silicon must disable the Human AI replacement.")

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

/datum/unit_test/cyberpunk_shop_contents/Run()
	var/turf/floor_tile = run_loc_floor_bottom_left
	var/obj/item/reagent_containers/cup/glass/bottle/vodka/bottle = allocate(__IMPLIED_TYPE__, floor_tile)
	var/list/catalog = cyberpunk_business_import_catalog()
	TEST_ASSERT_EQUAL(catalog[lowertext(bottle.name)], bottle.type, "The warehouse should be able to import bar supplies.")
	TEST_ASSERT_NULL(cyberpunk_business_export_type(bottle.name), "A bottle alone must not qualify as a full drink for export.")
	bottle.reagents.clear_reagents()
	var/list/snapshot = cyberpunk_persistent_capture_movable(bottle, floor_tile, floor_tile, null)
	var/obj/item/reagent_containers/cup/glass/bottle/vodka/empty = cyberpunk_persistent_restore_movable(snapshot, floor_tile, null, floor_tile, null)
	TEST_ASSERT_EQUAL(empty.reagents.total_volume, 0, "Restoring an empty bottle must not create another drink.")
	qdel(empty)

	var/obj/machinery/vending/custom/shop = allocate(__IMPLIED_TYPE__, floor_tile)
	shop.credits_contained = 40
	bottle.custom_price = 95
	bottle.forceMove(shop)
	shop.register_stock_item(bottle)
	snapshot = cyberpunk_persistent_capture_movable(shop, floor_tile, floor_tile, null)
	var/obj/machinery/vending/custom/reopened = cyberpunk_persistent_restore_movable(snapshot, floor_tile, null, floor_tile, null)
	var/obj/item/reagent_containers/cup/glass/bottle/vodka/listing = locate() in reopened
	TEST_ASSERT_EQUAL(reopened.credits_contained, 40, "The till must survive restoration.")
	TEST_ASSERT_EQUAL(length(reopened.products), 1, "The restored bottle must appear exactly once.")
	TEST_ASSERT_EQUAL(listing?.custom_price, 95, "The restored product lost its price.")
	qdel(reopened)

	var/obj/item/surgery_tray/full/tray = allocate(__IMPLIED_TYPE__, floor_tile)
	tray.set_tray_mode(FALSE)
	var/obj/item/scalpel/removed = locate() in tray
	removed.forceMove(floor_tile)
	snapshot = cyberpunk_persistent_capture_movable(tray, floor_tile, floor_tile, null)
	var/obj/item/surgery_tray/full/cart = cyberpunk_persistent_restore_movable(snapshot, floor_tile, null, floor_tile, null)
	TEST_ASSERT(!cart.is_portable && cart.density, "A deployed surgical cart must remain deployed.")
	TEST_ASSERT_NULL(locate(/obj/item/scalpel) in cart, "The factory kit must not replace a missing tool.")
	TEST_ASSERT_EQUAL(length(cart.contents), length(tray.contents), "Restoring a cart must not duplicate tools.")
	qdel(cart)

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


/mob/living/carbon/human/consistent/cp13_sleeper
	var/accept_sleep = FALSE

/mob/living/carbon/human/consistent/cp13_sleeper/confirm_cyberpunk_sleep()
	return accept_sleep

/datum/unit_test/cyberpunk_voluntary_sleep/Run()
	var/mob/living/carbon/human/consistent/cp13_sleeper/sleeper = allocate(__IMPLIED_TYPE__)
	sleeper.mind_initialize()
	sleeper.set_hud_used(new /datum/hud/human(sleeper))
	var/atom/movable/screen/sleep/cp13/button = sleeper.hud_used.screen_objects[HUD_MOB_SLEEP]
	TEST_ASSERT(istype(button) && button.cp13_frame, "The human HUD should use the voluntary sleep control.")
	sleeper.set_body_position(LYING_DOWN)
	TEST_ASSERT(!button.invisibility && !button.cp13_frame.invisibility, "Lying down without toggling rest must expose the sleep control and its frame.")
	sleeper.mob_sleep()
	TEST_ASSERT(!sleeper.IsSleeping() && !sleeper.cyberpunk_sleep_preparing, "Cancelling sleep must leave the next attempt available.")
	sleeper.accept_sleep = TRUE
	ADD_TRAIT(sleeper, TRAIT_SLEEPIMMUNE, TRAIT_SOURCE_UNIT_TESTS)
	sleeper.mob_sleep()
	REMOVE_TRAIT(sleeper, TRAIT_SLEEPIMMUNE, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!sleeper.IsSleeping(), "Sleep immunity must not queue a nap for later.")

	sleeper.cached_multiplicative_actions_slowdown = 0.025
	addtimer(CALLBACK(sleeper, TYPE_PROC_REF(/atom/movable, forceMove), get_step(sleeper, EAST)), 0.3 SECONDS)
	sleeper.mob_sleep()
	TEST_ASSERT(!sleeper.IsSleeping() && !sleeper.cyberpunk_sleep_preparing, "Moving during preparation must cancel sleep and allow a retry.")

	// Cover at least one full progress tick with no stamina available.
	sleeper.stamina = 0
	sleeper.last_stamina_spend = world.time
	var/start = world.time
	sleeper.cached_multiplicative_actions_slowdown = 0.025
	sleeper.mob_sleep()
	TEST_ASSERT(world.time >= start + 1 SECONDS, "Voluntary sleep must still take time.")
	TEST_ASSERT_EQUAL(sleeper.last_stamina_spend, start, "Falling asleep must not consume stamina.")
	TEST_ASSERT(sleeper.IsSleeping() && !sleeper.cyberpunk_sleep_preparing, "An exhausted character must be able to fall asleep.")

/datum/unit_test/cyberpunk_mine_chasm/Run()
	if(SSmapping.current_map.map_name != "Cyberpunk Test")
		return
	var/obj/effect/landmark/cyberpunk_mine_ecology/mine = GLOB.cyberpunk_mine_ecology
	TEST_ASSERT(mine?.lower_z, "The mine needs two linked levels.")
	var/turf/open/chasm/starlight_mine/opening
	var/turf/open/misc/asteroid/basalt/rim
	for(var/turf/open/chasm/starlight_mine/shaft in block(locate(1, 1, mine.z), locate(world.maxx, world.maxy, mine.z)))
		for(var/direction in GLOB.cardinals)
			var/turf/edge = get_step(shaft, direction)
			if(istype(edge, /turf/open/misc/asteroid/basalt) && !edge.is_blocked_turf())
				opening = shaft
				rim = edge
				break
		if(opening)
			break
	TEST_ASSERT(opening && rim, "No generated shaft with an accessible rim found.")
	var/turf/bottom = GET_TURF_BELOW(opening)
	TEST_ASSERT(bottom?.z == mine.lower_z && !bottom.density, "The shaft must lead to the lower mine.")
	ADD_TRAIT(opening, TRAIT_CHASM_STOPPED, TRAIT_SOURCE_UNIT_TESTS)
	var/covered_visible = cp13_can_look_through_floor(opening)
	REMOVE_TRAIT(opening, TRAIT_CHASM_STOPPED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!covered_visible && !cp13_can_look_through_floor(rim), "Covered shafts and solid floors must not reveal the next level.")

	var/mob/living/carbon/human/acrobat = cp13_demon_subject()
	acrobat.set_character_skill_level(SKILL_ACROBATICS, 6, free = TRUE)
	TEST_ASSERT(!acrobat.can_cyberpunk_break_fall(), "Rank one already negates falls.")
	acrobat.set_character_perk_rank(SKILL_ACROBATICS, 6, 2, free = TRUE)
	acrobat.forceMove(opening)
	TEST_ASSERT_EQUAL(get_turf(acrobat), bottom, "Safe landing prevented falling.")
	TEST_ASSERT(!acrobat.IsParalyzed() && acrobat.get_brute_loss() == 0, "Rank two failed to absorb a one-floor fall.")
	acrobat.setDir(get_dir(opening, rim))
	TEST_ASSERT(!acrobat.try_cyberpunk_ledge_jump(), "Jump unlocked too early.")
	acrobat.set_character_perk_rank(SKILL_ACROBATICS, 6, 3, free = TRUE)
	ADD_TRAIT(opening, TRAIT_CHASM_STOPPED, TRAIT_SOURCE_UNIT_TESTS)
	var/covered_jump = acrobat.try_cyberpunk_ledge_jump()
	REMOVE_TRAIT(opening, TRAIT_CHASM_STOPPED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!covered_jump, "Jumped through a sealed shaft.")
	acrobat.stamina = acrobat.max_stamina
	acrobat.up()
	TEST_ASSERT_EQUAL(get_turf(acrobat), rim, "Rank three did not reach the mine rim.")
	TEST_ASSERT(acrobat.stamina < acrobat.max_stamina, "Climbing jump was free.")
	acrobat.forceMove(run_loc_floor_bottom_left)

	for(var/hook_type in list(/obj/item/climbing_hook, /obj/item/climbing_hook/cp13_grapple))
		var/mob/living/carbon/human/consistent/miner = allocate(__IMPLIED_TYPE__, rim)
		miner.mind_initialize()
		miner.setDir(get_dir(rim, opening))
		TEST_ASSERT_EQUAL(miner.get_looking_turf(DOWN), bottom, "The lower mine must be visible from the edge.")
		miner.forceMove(opening)
		TEST_ASSERT_EQUAL(get_turf(miner), bottom, "Looking through a shaft must not disable falling.")
		TEST_ASSERT(miner.IsParalyzed(), "Falling must still incapacitate the miner.")
		miner.look_up()
		TEST_ASSERT(!miner.looking_vertically, "Looking up must remain blocked until the miner recovers from the fall.")
		miner.SetParalyzed(0)
		miner.next_move = 0
		miner.look_up()
		TEST_ASSERT(miner.looking_vertically == UP && get_turf(miner.looking_holder) == opening, "Looking up must show the upper shaft and its rim.")
		var/obj/item/climbing_hook/hook = allocate(hook_type, bottom)
		TEST_ASSERT(miner.put_in_active_hand(hook), "The miner must be able to equip the hook.")
		miner.setDir(get_dir(opening, rim))
		miner.next_move = 0
		miner.ClickOn(hook_type == /obj/item/climbing_hook ? rim : hook, "left=1;button=left")
		TEST_ASSERT_EQUAL(get_turf(miner), rim, "[hook_type] must pull the miner onto solid ground.")
		TEST_ASSERT(!miner.looking_vertically && !miner.looking_holder, "Climbing must return the view to the miner.")

/// Script only the recipient's reply. Run the normal offer, registration and payroll paths.
/mob/living/carbon/human/consistent/corporate_candidate
	var/accept_terms = FALSE
	var/last_offer

/mob/living/carbon/human/consistent/corporate_candidate/confirm_corporate_hire(prompt)
	last_offer = prompt
	return accept_terms

/datum/unit_test/cyberpunk_corporate_terms/Run()
	var/turf/location = run_loc_floor_bottom_left
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	var/mob/living/carbon/human/consistent/manager = allocate(__IMPLIED_TYPE__, location)
	var/mob/living/carbon/human/consistent/corporate_candidate/worker = allocate(__IMPLIED_TYPE__, location)
	manager.mind_initialize()
	worker.mind_initialize()
	manager.real_name = "Company representative"
	worker.real_name = "Company candidate"
	var/datum/bank_account/funds = allocate(__IMPLIED_TYPE__, company.name, null)
	var/datum/bank_account/personal = allocate(__IMPLIED_TYPE__, worker.real_name, null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = personal
	worker.equip_to_slot(badge, ITEM_SLOT_NECK)
	company.account_id = funds.account_id
	funds.account_balance = 500
	personal.account_balance = 0
	TEST_ASSERT(company.register_employee(manager, give_service_chip = FALSE, appointment = TRUE), "Manager must have a staff record.")
	var/list/manager_record = company.get_employee(manager)
	manager_record["class"] = "agent"
	manager_record["clearance"] = CYBERPUNK_CORP_VISIT | CYBERPUNK_CORP_GUEST | CYBERPUNK_CORP_TECHNICAL
	TEST_ASSERT(!company.offer_employment(manager, manager, worker, 75), "An agent cannot set a custom starting salary.")
	TEST_ASSERT(company.offer_employment(manager, manager, worker, PAYCHECK_LOWER), "An agent can invite at the standard rate.")
	TEST_ASSERT(!company.get_employee(worker), "A declined offer must not grant access or create a payroll record.")
	manager_record["class"] = "representative"
	manager_record["clearance"] = CYBERPUNK_CORP_ALL_ACCESS
	TEST_ASSERT(!company.offer_employment(manager, manager, worker, -1), "Reject a negative salary.")
	TEST_ASSERT(!company.offer_employment(manager, manager, worker, 2.5), "Reject fractional credits.")
	TEST_ASSERT(!company.offer_employment(manager, manager, worker, CYBERPUNK_CORP_MAX_WAGE + 1), "Reject out-of-range amounts.")
	worker.accept_terms = TRUE
	TEST_ASSERT(company.offer_employment(manager, manager, worker, 75), "A candidate may accept a custom offer.")
	var/list/record = company.get_employee(worker)
	TEST_ASSERT(record && record["wage"] == 75 && findtext(worker.last_offer, "75") && findtext(worker.last_offer, company.name), "The offered salary and employer must match the new record.")
	var/worker_key = company.get_employee_key(worker)
	worker.last_offer = null
	worker.accept_terms = FALSE
	manager_record["class"] = "agent"
	TEST_ASSERT(!company.set_employee_wage(manager, manager, worker_key, 90), "An agent cannot change the wage of a current employee.")
	TEST_ASSERT(!company.remove_employee(worker_key, manager), "An agent cannot dismiss an employee.")
	manager_record["class"] = "representative"
	TEST_ASSERT(!company.set_employee_wage(manager, manager, company.get_employee_key(manager), 200), "No self-assigned wages.")
	TEST_ASSERT(!company.set_employee_wage(manager, manager, worker_key, -1), "Invalid salary changes must be rejected.")
	TEST_ASSERT(company.set_employee_wage(manager, manager, worker_key, 15), "The representative can lower an existing wage.")
	TEST_ASSERT_EQUAL(record["wage"], 15, "A pay cut takes effect without a new contract.")
	TEST_ASSERT(company.set_employee_wage(manager, manager, worker_key, 120), "The representative can raise an existing wage.")
	TEST_ASSERT_EQUAL(record["wage"], 120, "An offline worker's wage changes immediately.")
	TEST_ASSERT_EQUAL(personal.account_balance, 0, "A wage change must not trigger an immediate bonus.")
	var/datum/cp13_passport/payee = allocate(__IMPLIED_TYPE__)
	payee.round_registry = allocate(/datum/cp13_passport_registry)
	personal.city_earner = payee
	company.last_payroll_at = world.time - CYBERPUNK_CORP_PAYROLL_INTERVAL
	TEST_ASSERT(company.process_payroll(), "The new wage is due in the next payroll.")
	TEST_ASSERT_EQUAL(personal.account_balance, 120, "The employee receives the new amount.")
	TEST_ASSERT_EQUAL(funds.account_balance, 380, "The corporate account pays for it.")
	TEST_ASSERT(!company.process_payroll(), "The same payroll period cannot pay twice.")
	TEST_ASSERT_EQUAL(payee.round_income, 120, "Corporate wages must count only once toward the character's income.")
	TEST_ASSERT(company.remove_employee(worker_key, manager), "The representative can dismiss the employee.")
	TEST_ASSERT(!worker.last_offer, "Only hiring prompts the employee.")
	TEST_ASSERT(!company.set_employee_wage(manager, manager, worker_key, 150), "A stale action cannot pay a dismissed worker.")
	company.offer_employment(manager, manager, worker, 80)
	TEST_ASSERT(company.former_employee_accounts["[personal.account_id]"] && !company.get_employee(worker), "A declined invitation preserves the dismissal.")
	worker.accept_terms = TRUE
	company.offer_employment(manager, manager, worker, 80)
	TEST_ASSERT(!company.former_employee_accounts["[personal.account_id]"] && company.get_employee(worker)?["wage"] == 80, "Only an accepted new offer clears dismissal.")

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
	// Assigned roles outlive the fixture through the mind. Use the job subsystem's singleton.
	var/datum/job/cyberpunk/corporate/benn_agent/agent_job = SSjob.get_job_type(/datum/job/cyberpunk/corporate/benn_agent)
	TEST_ASSERT_NOTNULL(agent_job, "Benn must have a registered agent role.")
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
	var/list/representative_jobs = list(
		/datum/job/cyberpunk/corporate/benn_representative = CYBERPUNK_CORP_BENN,
		/datum/job/cyberpunk/corporate/ryaznov_representative = CYBERPUNK_CORP_RYAZNOV,
		/datum/job/cyberpunk/corporate/starlight_representative = CYBERPUNK_CORP_STARLIGHT,
	)
	if(cyberpunk_reorganized_corporations())
		representative_jobs[/datum/job/cyberpunk/corporate/field_medical_representative] = CYBERPUNK_CORP_MEDICAL
	for(var/job_type in representative_jobs)
		var/datum/job/job = SSjob.get_job_type(job_type)
		TEST_ASSERT_NOTNULL(job, "Missing representative role [job_type].")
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
		var/visitor_allowed = TRUE
		for(var/obj/machinery/door/airlock/cyberpunk_corporate/visit/entrance as anything in entrances)
			if(get_cyberpunk_corporate_zone_company(get_area(entrance)) != company)
				continue
			lobbies++
			representative_allowed = representative_allowed && entrance.allowed(representative)
			visitor_allowed = visitor_allowed && entrance.allowed(visitor)
		corporation.employees -= employee_key
		TEST_ASSERT(lobbies, "There must be a mapped [company] vestibule.")
		TEST_ASSERT(representative_allowed, "The [company] representative must retain lobby access after latejoin.")
		TEST_ASSERT(visitor_allowed, "The [company] public lobby must admit a resident.")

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
			if(get_cyberpunk_corporate_zone_company(get_area(door)) != company)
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
		TEST_ASSERT_NULL(suspect, "[company] must admit a peaceful visitor to its public lobby.")
		TEST_ASSERT_NULL(reason, "[company] must not report trespass for a public visit.")
		log_game("CP13 acceptance guard | [company] | street and public lobby clear")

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
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.setup_reorganized_profile()
	TEST_ASSERT(company.offers_cyberpunk_subscription() && company.has_edict("corporate_subscription"), "T0 must be active.")
	TEST_ASSERT_EQUAL(company.level, 0, "Unexpected result for company.level.")
	TEST_ASSERT_EQUAL(length(company.edicts), 16, "Unexpected result for length(company.edicts).")
	TEST_ASSERT(!company.choose_edict("benn_guard") && !company.choose_edict("corporate_subscription"), "T0 cannot choose a T1 directive or duplicate the subscription.")
	company.level = 2
	var/datum/bank_account/wallet = company.ensure_account()
	wallet.account_balance = 50000
	TEST_ASSERT(company.choose_edict("benn_guard"), "Free T1 pick failed.")
	TEST_ASSERT(company.choose_edict("benn_cloud"), "Free T2 pick failed.")
	TEST_ASSERT_EQUAL(wallet.account_balance, 50000, "Unexpected result for wallet.account_balance.")
	TEST_ASSERT(!company.choose_edict("benn_installment"), "Additional selection needs explicit consent.")
	TEST_ASSERT(company.choose_edict("benn_installment", expected_cost = 20000), "Second T1 selection failed.")
	TEST_ASSERT_EQUAL(company.edict_price(2), 30000, "Unexpected result for company.edict_price(2).")
	TEST_ASSERT(!company.choose_edict("benn_credit", expected_cost = 20000), "Outdated price must be rejected.")
	TEST_ASSERT(company.choose_edict("benn_credit", expected_cost = 30000), "Cross-tier price did not advance.")
	TEST_ASSERT(!company.choose_edict("benn_chip", expected_cost = 40000), "Insufficient balance must block the purchase.")
	TEST_ASSERT(company.has_edict("benn_guard") && company.has_edict("benn_cloud"), "Paid selection displaced a free selection.")
	TEST_ASSERT_EQUAL(wallet.account_balance, 0, "Unexpected result for wallet.account_balance.")
	TEST_ASSERT(!company.choose_edict("benn_credit", expected_cost = 40000), "Duplicate activation.")
	TEST_ASSERT(!company.set_edict_subscription_price(49) && !company.set_edict_subscription_price(151), "Subscription bounds.")
	TEST_ASSERT(company.set_edict_subscription_price(50) && company.get_subscription_cost() == 50, "Subscription price was ignored.")
	var/datum/cyberpunk_corporation/council = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_GOVERNMENT)
	TEST_ASSERT(!council.offers_cyberpunk_subscription() && !council.choose_edict("benn_guard") && !council.buy_level_upgrade(1), "Government must remain independent.")

/datum/unit_test/cyberpunk_reorganized_research/Run()
	var/datum/cyberpunk_corporation/corporation = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_RYAZNOV)
	corporation.setup_reorganized_profile()
	TEST_ASSERT(corporation.has_edict("corporate_subscription"), "Small companies also start with a subscription.")
	TEST_ASSERT_EQUAL(corporation.get_level_upgrade_cost(1), 45000, "Small company T1 cost.")
	TEST_ASSERT_EQUAL(corporation.get_level_upgrade_cost(3), 270000, "Small company T3 cost.")
	var/datum/techweb_node/arsenal = SSresearch.techweb_nodes["cp_arsenal"]
	TEST_ASSERT(corporation.can_view_technology_node(arsenal), "Ryaznov needs an arsenal branch.")
	TEST_ASSERT_EQUAL(corporation.get_profile_research_cost(arsenal), 240, "Small-company T4 pricing.")
	TEST_ASSERT_EQUAL(corporation.get_profile_research_cost(SSresearch.techweb_nodes["cp_ballistic"]), TECHWEB_TIER_2_POINTS, "T2 price.")
	TEST_ASSERT(!corporation.can_view_technology_node(SSresearch.techweb_nodes["cp_neural"]), "A foreign branch must not be researchable.")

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
	var/checked = 0
	var/list/ids = list()
	for(var/company_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_MEDICAL))
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		company.setup_reorganized_profile()
		TEST_ASSERT(company.has_edict("corporate_subscription") && company.edict_subscription_description, "Missing subscription.")
		var/list/branches = list()
		for(var/list/edict as anything in company.edicts)
			var/edict_id = edict["id"]
			var/tier = edict["level"]
			TEST_ASSERT(edict["description"] && edict["branch"] && !ids[edict_id], "Missing data or duplicate [edict_id].")
			ids[edict_id] = TRUE
			branches[edict["branch"]] = (branches[edict["branch"]] || 0) + 1
			company.active_edicts.Cut()
			company.level = tier - 1
			TEST_ASSERT(!company.choose_edict(edict_id), "[edict_id] available early.")
			company.level = tier
			TEST_ASSERT(company.choose_edict(edict_id) && company.has_edict(edict_id) && !company.choose_edict(edict_id), "[edict_id] activation or duplicate check failed.")
			checked++
		TEST_ASSERT_EQUAL(length(branches), 4, "Unexpected result for length(branches).")
		for(var/branch in branches)
			TEST_ASSERT_EQUAL(branches[branch], company.edict_max_tier, "Unexpected result for branches[branch].")
	TEST_ASSERT_EQUAL(checked, 52, "Unexpected result for checked.")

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
	var/area/workshop = get_area(fabricator)
	TEST_ASSERT(!workshop.requires_power || workshop.apc?.operating, "The mapped Benn fabricator needs a working local APC.")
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

/datum/unit_test/cyberpunk_crimson_dispatch/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_MEDICAL)
	company.setup_reorganized_profile()
	var/datum/bank_account/corporate = allocate(__IMPLIED_TYPE__, company.name, null)
	company.account_id = corporate.account_id
	corporate.account_balance = 5000
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	patient.real_name = "Crimson subscription test"
	var/datum/bank_account/personal = allocate(__IMPLIED_TYPE__, patient.real_name, null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = personal
	patient.equip_to_slot(badge, ITEM_SLOT_NECK)
	personal.account_balance = 500
	TEST_ASSERT(company.set_edict_subscription_price(100) && company.subscribe(patient), "Crimson T0 subscription was rejected.")
	TEST_ASSERT_EQUAL(personal.account_balance, 400, "Wrong policy price.")
	TEST_ASSERT(company.subscribe(patient) && company.set_edict_subscription_price(150), "Duplicate subscription or repricing failed.")
	TEST_ASSERT_EQUAL(personal.account_balance, 400, "Subscription was charged twice.")
	var/key = SScyberpunk_property.get_cyberpunk_business_key(patient, personal)
	patient.death()
	var/datum/cy_crimson_call/ticket = company.cy_crimson_calls[key]
	TEST_ASSERT_NOTNULL(ticket, "Subscriber death did not open a medical call.")
	TEST_ASSERT_EQUAL(ticket.claim_until, world.time + 1 MINUTES, "Incorrect acceptance window.")
	TEST_ASSERT(ticket.claim() && !ticket.claim(), "Two responders accepted the same ticket.")
	TEST_ASSERT_EQUAL(ticket.due, world.time + 5 MINUTES, "Countdown must start when the employee accepts.")
	ticket.dispatch()
	TEST_ASSERT_NULL(ticket.drone_ref, "Already claimed call launched a drone.")
	var/area/ward = GLOB.areas_by_type[/area/cyberpunk/city/corporate/field_medical/ward]
	if(!ward)
		ward = allocate(/area/cyberpunk/city/corporate/field_medical/ward)
	corporate.account_balance = 50
	ticket.on_arrival(patient, ward)
	ticket.on_arrival(patient, ward)
	TEST_ASSERT_EQUAL(corporate.account_debt, 450, "Only the uncovered portion of compensation is debt.")
	TEST_ASSERT_EQUAL(personal.account_balance, 900, "Outsider reimbursement must be five original fees, once.")
	ticket.due = world.time - 2 MINUTES
	ticket.check_overdue()
	TEST_ASSERT_EQUAL(personal.account_balance, 1100, "A delivered corpse is still owed one fee per overdue minute.")
	patient.revive(full_heal_flags = HEAL_ALL)
	TEST_ASSERT(!company.cy_crimson_calls[key] && QDELETED(ticket), "Revival must close the ticket.")
	patient.death()
	ticket = company.cy_crimson_calls[key]
	TEST_ASSERT_NOTNULL(ticket, "A second death must create a fresh call.")
	ticket.claim_until = world.time
	TEST_ASSERT(!ticket.claim(), "An expired claim link was accepted.")
	ticket.dispatch()
	TEST_ASSERT_EQUAL(ticket.due, world.time + 5 MINUTES, "NPC dispatch must start a five minute countdown.")
	ticket.by_drone = TRUE
	ticket.on_arrival(patient, ward)
	TEST_ASSERT_EQUAL(personal.account_balance, 1100, "Company delivery incorrectly paid an outsider fee.")
	qdel(ticket)

/datum/unit_test/cyberpunk_crimson_clinic/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_MEDICAL)
	company.setup_reorganized_profile()
	company.level = 3
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	patient.real_name = "Crimson clinic test"
	var/datum/bank_account/personal = allocate(__IMPLIED_TYPE__, patient.real_name, null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = personal
	patient.equip_to_slot(badge, ITEM_SLOT_NECK)
	personal.account_balance = 0
	patient.dna.add_mutation(/datum/mutation/farsight, MUTATION_SOURCE_MUTATOR)
	TEST_ASSERT(!company.cy_crimson_discover(patient, /datum/mutation/farsight), "Inactive genetics paid out.")
	TEST_ASSERT(company.choose_edict("crimson_registration"), "Cannot enable registration.")
	var/before = company.research_points
	TEST_ASSERT(company.cy_crimson_discover(patient, /datum/mutation/farsight), "Active mutation registration was rejected.")
	TEST_ASSERT(!company.cy_crimson_discover(patient, /datum/mutation/farsight), "Duplicate registered a second time.")
	TEST_ASSERT_EQUAL(company.research_points, before + 5, "Mutation research reward was not exactly five points.")
	TEST_ASSERT_EQUAL(personal.account_balance, 50, "Unsubscribed carrier reward was incorrect.")
	var/datum/cyberpunk_npc_service/healing/doctor = allocate(__IMPLIED_TYPE__)
	patient.adjust_oxy_loss(20)
	var/price = doctor.get_price(patient, null)
	var/list/basic = doctor.cy_crimson_quote(patient, FALSE)
	var/list/discount = doctor.cy_crimson_quote(patient, TRUE)
	TEST_ASSERT_EQUAL(basic["amount"], CEILING(price * 120 / 100, 1), "Incorrect normal clinic quote.")
	TEST_ASSERT_EQUAL(discount["amount"], CEILING(price * 95 / 100, 1), "Incorrect discounted clinic quote.")
	TEST_ASSERT_EQUAL(basic["time"], 10 SECONDS, "Clinic must take five seconds per ten damage.")
	var/obj/item/implant/cy_crimson_formal/implant = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(implant.implant(patient, patient), "Could not install formalprin.")
	patient.apply_status_effect(/datum/status_effect/determined)
	TEST_ASSERT(!implant.dose_ready && patient.reagents.has_reagent(/datum/reagent/determination), "Formalprin did not extend determination.")
	var/obj/item/organ/heart/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	patient.death()
	TEST_ASSERT(QDELETED(implant) && heart.cy_crimson_preserved_until == world.time + 5 MINUTES, "Death did not consume the implant or protect the heart.")
	var/old_damage = heart.damage
	heart.on_death(1)
	TEST_ASSERT_EQUAL(heart.damage, old_damage, "A preserved heart decayed.")

/datum/unit_test/cyberpunk_corporate_medical_edict_effects/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_MEDICAL)
	company.setup_reorganized_profile()
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human/consistent)
	customer.real_name = "Тест Кириллицы"
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, null)
	TEST_ASSERT(key && !company.is_subscribed(customer), "Cyrillic names need a usable key.")
	company.subscribers[key] = TRUE
	TEST_ASSERT(company.is_subscribed(customer), "Subscription lookup failed for a Cyrillic character.")
	TEST_ASSERT(company.can_request_service("medical") && !company.can_request_service("technical"), "Medical service profile mismatch.")
	company.level = 3
	TEST_ASSERT(company.choose_edict("crimson_scan") && company.choose_edict("crimson_genome") && company.choose_edict("crimson_regen"), "Crimson tier picks failed.")
	TEST_ASSERT(!company.has_edict("benn_body") && !company.choose_edict("benn_body"), "Off-profile service leaked.")

/datum/unit_test/cp13_corporate_roster/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/companies = SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()
	TEST_ASSERT_EQUAL(length(companies), 4, "Four commercial corporations must be active.")
	var/list/analyzed = list()
	for(var/obj/machinery/rnd/destructive_analyzer/machine in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/destructive_analyzer))
		var/owner_id = cyberpunk_corporate_area_id(machine)
		if(!(owner_id in companies))
			continue
		var/datum/cyberpunk_corporation/owner = SScyberpunk_corporations.get_cyberpunk_corporation_by_techweb(machine.stored_research)
		TEST_ASSERT_EQUAL(owner?.id, owner_id, "Wrong mapped analyzer web [owner_id].")
		analyzed |= owner_id
	TEST_ASSERT_EQUAL(length(analyzed), length(companies), "Missing mapped analyzers. Connected [analyzed.Join(", ")].")
	for(var/company_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_MEDICAL))
		TEST_ASSERT(company_id in companies, "Missing company [company_id].")
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		TEST_ASSERT_EQUAL(SScyberpunk_corporations.cyberpunk_normalize_corporation_id(company.name), company_id, "Displayed company name must resolve to its own account.")
		var/found = FALSE
		for(var/obj/machinery/rnd/production/techfab/fabricator in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/techfab))
			if(SScyberpunk_corporations.get_cyberpunk_corporation_by_techweb(fabricator.stored_research) == company)
				found = TRUE
				break
		TEST_ASSERT(found, "[company_id] needs a mapped techfab with its own research web.")
	for(var/datum/job/role as anything in SSjob.joinable_occupations)
		TEST_ASSERT(!(role.get_cyberpunk_corporation_id() in list(CYBERPUNK_CORP_HO_SHI, CYBERPUNK_CORP_BLACKROCK)), "Obsolete corporate job [role.title] is still joinable.")

/datum/unit_test/cyberpunk_minor_edict_progression/Run()
	for(var/type_id in list(CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_MEDICAL))
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, type_id)
		company.setup_reorganized_profile()
		var/datum/bank_account/wallet = company.ensure_account()
		wallet.account_balance = 450000
		TEST_ASSERT_EQUAL(company.edict_max_tier, 3, "Unexpected result for company.edict_max_tier.")
		TEST_ASSERT(company.buy_level_upgrade(1) && company.buy_level_upgrade(2) && company.buy_level_upgrade(3), "Could not purchase minor company tiers.")
		TEST_ASSERT_EQUAL(wallet.account_balance, 0, "Unexpected result for wallet.account_balance.")
		TEST_ASSERT(!company.buy_level_upgrade(4) && !company.get_level_upgrade_cost(4), "Minor companies cannot buy T4.")
		wallet.account_balance = 540000
		for(var/list/edict as anything in company.edicts)
			TEST_ASSERT(company.choose_edict(edict["id"], expected_cost = company.edict_price(edict["level"])), "Complete branch purchase failed.")
		TEST_ASSERT_EQUAL(wallet.account_balance, 0, "Unexpected result for wallet.account_balance.")
		for(var/tier in 1 to 3)
			TEST_ASSERT_EQUAL(length(company.get_active_edicts_at_level(tier)), 4, "Unexpected result for length(company.get_active_edicts_at_level(tier)).")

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
		courier.avi_dropoff_turf = landing
		// Prepare the real route. Launch and advance manually so the test need not wait for delivery timers.
		courier.import_due_at = world.time + 30 SECONDS
		courier.prepare_external_import()
		TEST_ASSERT(!QDELETED(courier) && courier.avi_exit_turf && courier.import_route_length, "[company_id] cannot reach its pad from the map perimeter.")
		courier.import_due_at = world.time
		courier.launch_external_import()
		STOP_PROCESSING(SSfastprocess, courier)
		for(var/step_index in 1 to courier.import_route_length + 1)
			courier.process(1)
		TEST_ASSERT_EQUAL(get_turf(courier), cruise, "[company_id] failed its approach.")
		TEST_ASSERT_EQUAL(courier.avi_state, "hover", "[company_id] never reached the descent point.")
		courier.import_landing_complete_at = world.time
		courier.process(1)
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
		courier.import_depart_at = world.time
		courier.process(1)
		courier.import_depart_at = world.time
		for(var/floor in landing.z to cruise.z)
			courier.process(1)
		TEST_ASSERT_EQUAL(get_turf(courier), cruise, "[company_id] failed to climb after unloading.")
		TEST_ASSERT_EQUAL(courier.avi_state, "exit", "[company_id] failed to resume its flight.")
		qdel(courier)
		company.external_import_history -= order
		log_game("CP13 acceptance AVI | [company_id] | [cruise.z] to [landing.z] | loaded order unloaded next to pad")

/datum/unit_test/cyberpunk_corporate_production_edict_effects/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.setup_reorganized_profile()
	company.level = 2
	company.ensure_account().account_balance = 10000
	var/datum/bank_account/cyberpunk_corporation/buyer = allocate(__IMPLIED_TYPE__, "Edict buyer")
	buyer.account_balance = 9
	TEST_ASSERT(company.choose_edict("benn_installment"), "Installments missing.")
	TEST_ASSERT(!company.cy_grant_installment(buyer, 100, TRUE, TRUE), "Under 10% down accepted.")
	buyer.account_balance = 10
	TEST_ASSERT(!company.cy_grant_installment(buyer, 100, FALSE, TRUE), "Foreign credit without T2.")
	TEST_ASSERT(company.cy_grant_installment(buyer, 100, TRUE, TRUE), "Local purchase rejected.")
	TEST_ASSERT_EQUAL(buyer.cy_benn_debt, 108, "Unexpected result for buyer.cy_benn_debt.")
	buyer.adjust_money(50, "Partial collection")
	TEST_ASSERT_EQUAL(buyer.cy_benn_debt, 58, "Unexpected result for buyer.cy_benn_debt.")
	TEST_ASSERT_EQUAL(buyer.account_balance, 0, "Unexpected result for buyer.account_balance.")
	buyer.adjust_money(68, "Full collection")
	TEST_ASSERT_EQUAL(buyer.cy_benn_debt, 0, "Unexpected result for buyer.cy_benn_debt.")
	TEST_ASSERT_EQUAL(buyer.account_balance, 10, "Unexpected result for buyer.account_balance.")
	TEST_ASSERT(company.choose_edict("benn_credit") && company.cy_grant_installment(buyer, 100, FALSE, TRUE), "Foreign credit not activated.")
	TEST_ASSERT_EQUAL(buyer.cy_benn_debt, 135, "Unexpected result for buyer.cy_benn_debt.")
	buyer.adjust_money(135, "Final repayment")
	buyer.account_balance = 10
	TEST_ASSERT(!company.cy_grant_installment(buyer, 101, TRUE, FALSE), "Minimum down payment must round up.")
	buyer.account_balance = 11
	TEST_ASSERT(company.cy_grant_installment(buyer, 101, TRUE, FALSE), "Local unsubscribed purchase failed.")
	TEST_ASSERT_EQUAL(buyer.cy_benn_debt, 135, "Unsubscribed local terms must charge 150% on the remainder.")
	buyer.adjust_money(146, "Pay off local purchase")
	TEST_ASSERT(company.cy_grant_installment(buyer, 101, FALSE, FALSE), "Foreign unsubscribed purchase failed.")
	TEST_ASSERT_EQUAL(buyer.cy_benn_debt, 180, "Unsubscribed foreign terms must charge 200% on the remainder.")
	buyer.adjust_money(180, "Pay off foreign purchase")
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.round_income = 500
	profile.cy_principal = 200
	profile.cy_deposit = 200
	profile.cy_pay_interest(200)
	TEST_ASSERT_EQUAL(profile.cy_convertible_income(), 530, "The deposit principal was counted twice.")

/datum/unit_test/cyberpunk_benn_customer/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.setup_reorganized_profile()
	company.ensure_account().account_balance = 100000
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	person.real_name = "Тест Нейро"
	person.mind_initialize()
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, person.real_name, null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = wallet
	person.equip_to_slot(badge, ITEM_SLOT_NECK)
	wallet.account_balance = 5000
	var/datum/cyberpunk_corporation/previous = cy_benn()
	SScyberpunk_corporations.cyberpunk_corporations[company.id] = company
	var/list/request = list("corporation_id" = company.id, "price" = 95)
	var/client_key = SScyberpunk_property.get_cyberpunk_business_key(person, wallet)
	company.set_edict_subscription_price(100)
	cyberpunk_corporations_ui_act("subscribe", request, person)
	var/stale_balance = wallet.account_balance
	var/rejected_price = stale_balance == 5000 && !company.is_subscribed(person)
	request["price"] = 100
	cyberpunk_corporations_ui_act("subscribe", request, person)
	cyberpunk_corporations_ui_act("subscribe", request, person)
	var/paid_balance = wallet.account_balance
	var/paid_once = paid_balance == 4900 && company.is_subscribed(person)
	var/direct_fallback = FALSE
	if(!paid_once)
		// Isolate a UI routing failure from independent service scenarios below.
		direct_fallback = company.subscribe(person)
	company.cashback_categories["retail"] = FALSE
	wallet.cy_benn_cashback(person, 100, "retail")
	wallet.cy_benn_cashback(person, 100, "services")
	var/after_cashback = wallet.account_balance
	var/list/upgrade = list("corporation_id" = company.id, "target_level" = 1)
	cyberpunk_corporations_ui_act("buy_level_upgrade", upgrade, person)
	var/rejected_upgrade = company.level == 0
	company.employees[company.get_employee_key(person)] = list("class" = "representative", "clearance" = CYBERPUNK_CORP_MANAGEMENT)
	cyberpunk_corporations_ui_act("buy_level_upgrade", upgrade, person)
	var/bought = company.level == 1
	company.level = 4
	company.choose_edict("benn_experience")
	company.choose_edict("benn_chip")
	company.choose_edict("benn_body")
	company.choose_edict("benn_investment")
	var/datum/skill/skill = SSskills.all_skills[SKILL_SURGERY]
	var/datum/skill_perk/perk = skill.get_perk(1)
	person.mind.cy_rented_perk = perk
	person.mind.cy_renew_perk(perk)
	// A subscription discounts the rent to 150 and rebates 5% (7 whole credits).
	var/full_rank = perk.has_rank(person.mind, 4) && person.mind.get_character_perk_rank(SKILL_SURGERY, 1) == 0 && wallet.account_balance == 4762
	perk.adjust_rank(person.mind, 1, TRUE)
	person.mind.cy_rent_until = 0
	var/learned = perk.get_rank(person.mind)
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	person.mind.city_passport = profile
	profile.round_xp = ATTRIBUTE_LEVEL_POINT_EXPERIENCE
	person.mind.level_points = 1
	person.mind.character_level = 2
	var/sold = person.mind.cy_sell_level(person, company) && !person.mind.cy_sell_level(person, company) && person.mind.character_level == 1 && !profile.round_xp && !person.mind.level_points && wallet.account_balance == 5012
	profile.round_income = 200
	var/invested = profile.cy_invest(person, 100) && profile.cy_convertible_income() == 200 && wallet.account_balance == 4912
	person.mind.city_passport = null
	// A consistent dummy reserves empty gene slots. Also test a normal, populated set.
	var/mob/living/carbon/human/shell = company.cy_benn_body(person)
	person.dna.generate_dna_blocks()
	wallet.account_balance = 3000
	var/mob/living/carbon/human/second_shell = company.cy_benn_body(person)
	SScyberpunk_corporations.cyberpunk_corporations[company.id] = previous
	var/copied_genes = second_shell && second_shell.dna.mutation_index != person.dna.mutation_index && length(second_shell.dna.mutation_index) == DNA_MUTATION_BLOCKS && second_shell.dna.unique_identity == person.dna.unique_identity && !second_shell.get_organ_slot(ORGAN_SLOT_BRAIN)
	for(var/gene in person.dna.mutation_index)
		if(!second_shell || second_shell.dna.mutation_index[gene] != person.dna.mutation_index[gene])
			copied_genes = FALSE
			break
	if(second_shell)
		qdel(second_shell)
	TEST_ASSERT(copied_genes, "A normal carrier needs an independent copy of the subscriber's genes.")
	var/shell_ok = shell && !shell.mind && !shell.get_organ_slot(ORGAN_SLOT_BRAIN) && shell.stat == DEAD && shell.real_name == person.real_name && person.stat != DEAD && person.get_organ_slot(ORGAN_SLOT_BRAIN)
	if(shell)
		qdel(shell)
	if(!rejected_price || !paid_once)
		Fail("Subscription balance after stale request [stale_balance], after repeat [paid_balance], tariff [company.get_subscription_cost()], active [company.is_subscribed(person)], wallet identified [person.get_bank_account() == wallet], key [client_key], direct API [direct_fallback].", __FILE__, __LINE__)
	if(after_cashback != 4905)
		Fail("T0 cashback must respect selected categories. Balance [after_cashback].", __FILE__, __LINE__)
	TEST_ASSERT(rejected_upgrade && bought, "Only the representative should be able to upgrade the company.")
	if(!full_rank || learned != 1)
		Fail("The rented perk must not persist or grant free ranks. Full rank [full_rank], learned [learned].", __FILE__, __LINE__)
	if(!sold || !invested)
		Fail("Level sale, payout or investment failed. Sold [sold], invested [invested], balance [wallet.account_balance].", __FILE__, __LINE__)
	TEST_ASSERT(shell_ok, "Expected a dead, brainless copy and an unharmed original.")

/datum/unit_test/cyberpunk_corporate_edict_service_gates/Run()
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(!company?.reorganized)
		return
	var/obj/item/clothing/gloves/cyberdeck/deck = allocate(__IMPLIED_TYPE__)
	var/obj/item/clothing/gloves/cyberdeck/implant_proxy/proxy = allocate(__IMPLIED_TYPE__)
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.net_data_cost = 10
	var/list/previous = company.active_edicts
	var/old_level = company.level
	company.active_edicts = list()
	company.level = 4
	var/old_hand = deck.get_memory_capacity()
	var/old_embedded = proxy.get_memory_capacity()
	var/before = program.compile_price(null)
	var/chosen = company.choose_edict("benn_demonology") && company.choose_edict("benn_cloud")
	var/hand = deck.get_memory_capacity()
	var/embedded = proxy.get_memory_capacity()
	var/discount = program.compile_price(null)
	program.net_data_cost = 1
	var/min_price = program.compile_price(null)
	company.active_edicts = previous
	company.level = old_level
	company.refresh_cyberpunk_edict_vendors()
	TEST_ASSERT(chosen && hand == old_hand + 2 && embedded == old_embedded + 1, "Deck memory did not increase by 2/1.")
	TEST_ASSERT(before == 10 && discount == 9 && min_price == 1, "Demon compilation cost mismatch.")

/datum/unit_test/cyberpunk_reorganized_paid_levels/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.setup_reorganized_profile()
	var/datum/bank_account/wallet = company.ensure_account()
	wallet.account_balance = 29999
	TEST_ASSERT(!company.buy_level_upgrade(1) && !company.buy_level_upgrade(2), "Cannot skip or overdraw.")
	wallet.account_balance = 600000
	for(var/tier in 1 to 4)
		TEST_ASSERT(company.buy_level_upgrade(tier), "Cannot advance to T[tier].")
		TEST_ASSERT(!company.buy_level_upgrade(tier), "Replayed tier request succeeded.")
	TEST_ASSERT_EQUAL(wallet.account_balance, 0, "Unexpected result for wallet.account_balance.")
	TEST_ASSERT(company.choose_edict("benn_memory") && !company.buy_level_upgrade(5) && !company.get_level_upgrade_cost(5), "Benn must cap at T4.")

/datum/unit_test/cyberpunk_city_station_areas/Run()
	if(SSmapping.current_map.map_name != "Cyberpunk Test")
		return
	TEST_ASSERT(/area/cyberpunk/city/business/lot_12/property_test/west in GLOB.the_station_areas, "The mapped business must be a station area.")
	TEST_ASSERT(/area/cyberpunk/city/housing/apartment/property_test/unit_a in GLOB.the_station_areas, "The mapped apartment must be a station area.")
	TEST_ASSERT(!(/area/cyberpunk/debug/test_ground in GLOB.the_station_areas), "The test range must stay outside the city registry.")
	for(var/area_type as anything in GLOB.the_station_areas)
		var/area/registered = GLOB.areas_by_type[area_type]
		TEST_ASSERT(registered && (registered.area_flags_mapping & UNIQUE_AREA), "[area_type] must be a unique mapped area.")
		TEST_ASSERT(is_station_level(registered.z), "[area_type] must be on a station level.")
		TEST_ASSERT(!istype(registered, /area/cyberpunk/city/corporate/starlight/staff_mine), "Mining levels must not receive station events.")

/datum/unit_test/cyberpunk_reorganized_test_map/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/corporation_ids = SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()
	TEST_ASSERT_EQUAL(length(corporation_ids), 4, "The test map must have four commercial companies.")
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
			TEST_ASSERT_NULL(program.data_type, "No stale legacy data type should override the research directions.")
			workstation_games += program.game_id
			if(program.game_id != "research")
				company_games |= program.game_id
		TEST_ASSERT_EQUAL(length(workstation_games), 3, "Each workstation needs two profile games and shared processing.")
		TEST_ASSERT("research" in workstation_games, "Every company must have the shared research game.")
	TEST_ASSERT_EQUAL(length(company_games), 2 * length(corporation_ids), "Each company must have two distinct games.")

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
	TEST_ASSERT(cyb_receives_security_alert(agent, corporation), "The agent must receive security alerts from Benn.")
	TEST_ASSERT(!cyb_receives_security_alert(agent, SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_RYAZNOV)), "An agent cannot listen to the security channel of another corporation.")

	var/mob/living/carbon/human/representative = allocate(__IMPLIED_TYPE__)
	representative.mind_initialize()
	representative.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/corporate/benn_representative))
	TEST_ASSERT(corporation.register_employee(representative, give_service_chip = FALSE), "The Benn representative must be registered.")
	data = program.ui_data(representative)
	TEST_ASSERT(data["selected"]?["canManage"], "The program must let the representative adopt edicts.")
	TEST_ASSERT(data["canManageSupply"], "The representative must be able to manage supply.")
	TEST_ASSERT_NOTNULL(data["hireCandidates"], "Personnel tools must also be reachable in the management app.")
	TEST_ASSERT_EQUAL(data["selected"]["defaultWage"], PAYCHECK_LOWER, "The terminal must display the real starting wage.")
	TEST_ASSERT_NOTNULL(data["staffDispatch"], "The representative must be able to dispatch.")
	TEST_ASSERT(cyb_receives_security_alert(representative, corporation), "The representative must receive alerts for their own security team.")

	var/list/agent_record = corporation.get_employee(agent)
	agent_record["clearance"] = CYBERPUNK_CORP_GUEST
	TEST_ASSERT(!cyb_can_dispatch_staff(agent, corporation.id), "Dispatch must stop when technical access is withdrawn.")
	TEST_ASSERT(!cyb_receives_security_alert(agent, corporation), "A revoked agent cannot keep receiving security alerts.")
	corporation.employees -= corporation.get_employee_key(agent)
	corporation.employees -= corporation.get_employee_key(representative)

/datum/unit_test/cyberpunk_reorganized_business_vendor/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/vending/tool/vendor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberpunk_machine_module/business_vending_bus/business_bus = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(vendor.install_cyberpunk_module(business_bus), "The vending machine must accept the business module.")
	vendor.cyberpunk_business_id = -42
	var/datum/cyberpunk_machine_module/corporate_vending_bus/field_medical/partner_chip = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(vendor.install_cyberpunk_module(partner_chip), "A business vendor must accept a provider chip.")
	var/datum/cyberpunk_corporation/provider = vendor.get_cyberpunk_vendor_service_corporation()
	TEST_ASSERT_EQUAL(provider?.id, CYBERPUNK_CORP_MEDICAL, "The chip must offer its own company's subscriptions.")
	TEST_ASSERT(provider.offers_cyberpunk_subscription(), "The provider must offer subscriptions from the start.")
	TEST_ASSERT_EQUAL(vendor.cyberpunk_business_id, -42, "Installing a chip must preserve the vending machine's business.")
	TEST_ASSERT_NULL(vendor.get_cyberpunk_supply_corporation(), "A partner chip must not make the vending machine a corporate asset.")
	TEST_ASSERT(vendor.remove_cyberpunk_module(partner_chip.id), "The provider chip must be removable.")
	TEST_ASSERT_NULL(vendor.get_cyberpunk_vendor_service_corporation(), "Chip removal must end the partnership.")

/datum/unit_test/cyberpunk_reorganized_production/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/rnd/production/techfab/ryaznov/fabricator = locate()
	TEST_ASSERT_NOTNULL(fabricator, "Ryaznov must have its own techfab.")
	var/datum/cyberpunk_corporation/ryaznov = SScyberpunk_corporations.get_cyberpunk_corporation_by_techweb(fabricator.stored_research)
	var/datum/cyberpunk_corporation/benn = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	TEST_ASSERT_EQUAL(ryaznov?.id, CYBERPUNK_CORP_RYAZNOV, "The techfab must use the Ryaznov techweb.")
	var/datum/design/ordinary = SSresearch.techweb_designs["starlight_speed_trigger_t3"]
	var/datum/design/syndicate = SSresearch.techweb_designs["suppressor"]
	TEST_ASSERT_NOTNULL(ordinary, "The NT trigger must have a valid design.")
	TEST_ASSERT_NOTNULL(syndicate, "The native Syndicate suppressor must have a valid design.")
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	TEST_ASSERT_EQUAL(ordinary.get_cyberpunk_required_technology_id(), "exotic_ammo", "Speed triggers require advanced ballistics. [ordinary.id], [length(tree.by_design)] designs, [length(tree.recipes)] nodes.")
	TEST_ASSERT_EQUAL(syndicate.get_cyberpunk_required_technology_id(), "cp_shadow", "Suppressors require covert T4 research.")
	TEST_ASSERT(syndicate.build_type & fabricator.allowed_buildtypes, "The suppressor must fit the mapped techfab.")
	TEST_ASSERT(!syndicate.cp13_can_fabricate(null), "Standalone printers must not bypass corporate research.")
	TEST_ASSERT(!ryaznov.can_view_technology_node(SSresearch.techweb_nodes["cp_shadow"]), "A foreign design requires an import.")
	TEST_ASSERT(benn.can_view_technology_node(SSresearch.techweb_nodes["cp_shadow"]), "Benn must have its own T4 branch.")
	var/datum/cyberpunk_corporation/owner = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	owner.research_points = 10000
	TEST_ASSERT(!owner.unlock_technology("cp_shadow"), "T4 cannot be purchased before its prerequisite.")
	TEST_ASSERT_EQUAL(owner.research_points, 10000, "A failed purchase must cost nothing.")
	TEST_ASSERT(owner.unlock_technology("cp13_covert1") && owner.unlock_technology("cp13_covert2") && owner.unlock_technology("cp_covert"), "The covert chain must reach T3.")
	TEST_ASSERT(!owner.can_produce_technology_design(syndicate), "T3 alone may not print T4.")
	TEST_ASSERT(!owner.unlock_technology("cp_shadow"), "T3 alone may not skip the test.")
	var/obj/item/wire = allocate(/obj/item/organ/cyberimp/arm/toolkit/monowire/t3, run_loc_floor_bottom_left)
	TEST_ASSERT(owner.cp13_analyze_experiment(wire), "The matching T3 item completes the covert experiment.")
	qdel(wire)
	TEST_ASSERT(owner.unlock_technology("cp_shadow") && owner.can_produce_technology_design(syndicate), "T4 unlocks the correct recipe.")
	TEST_ASSERT(!owner.can_produce_technology_design(SSresearch.techweb_designs["cp4_katana"]), "T4 does not unlock sibling branches.")
	TEST_ASSERT(!owner.can_produce_technology_design(ordinary), "A covert branch does not grant Ryaznov ballistics.")

	var/obj/item/cyberpunk_item_module/speed_trigger/t3/trigger = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/suppressor/attachment = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	fabricator.apply_cyberpunk_fabrication_profile(trigger, "Ryaznov")
	fabricator.apply_cyberpunk_fabrication_profile(attachment, "Benn")
	TEST_ASSERT_EQUAL(trigger.get_cyberpunk_item_tier(), 3, "The ordinary NT module must stay T3 under the specialist brand.")
	TEST_ASSERT_EQUAL(attachment.get_cyberpunk_item_tier(), 4, "The native Syndicate item must stay T4 under a print profile.")
	TEST_ASSERT_EQUAL(get_cyberpunk_item_tier_for_type(attachment.type), 4, "Contracts and catalogs must see the native T4 item.")
	TEST_ASSERT_EQUAL(trigger.get_cyberpunk_manufacturer(), "Ryaznov", "Manufacturing must still mark the manufacturer.")

// Simulate a live circuit even when the unit-test room has no APC.
/obj/machinery/cy_dragon_pod/unit_test/powered(chan = power_channel, ignore_use_power = FALSE)
	return TRUE

/datum/unit_test/cy_dragon_pod/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.setup_reorganized_profile()
	allocate(/obj/structure/cy_project_core, run_loc_floor_top_right, company)
	company.cy_project_active = TRUE
	var/obj/machinery/cy_dragon_pod/unit_test/pod = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH), company)
	pod.set_machine_stat(0)
	var/mob/living/carbon/human/original = cp13_demon_subject()
	original.real_name = "Dragon Pod Guest"
	var/datum/mind/identity = original.mind
	var/key = SScyberpunk_property.get_cyberpunk_business_key(original, original.get_bank_account())
	TEST_ASSERT(!pod.board(original), "A stranger must not enter the nest.")
	company.subscribers[key] = original.real_name
	TEST_ASSERT(pod.board(original) && pod.disengage(), "Cancelling immersion must free the capsule.")
	TEST_ASSERT(isturf(original.loc) && original.mind == identity && original.stat != DEAD && !pod.projection, "Cancellation changed the original.")
	var/obj/item/clothing/neck/tie/blue/souvenir = allocate(__IMPLIED_TYPE__)
	original.equip_to_slot(souvenir, ITEM_SLOT_NECK)
	TEST_ASSERT(pod.board(original), "Reboarding failed, machine [pod.machine_stat], eligible [pod.eligible(original)].")
	TEST_ASSERT(pod.immerse(original, FALSE), "Temporary projection failed, machine [pod.machine_stat], eligible [pod.eligible(original)].")
	var/mob/living/carbon/human/clone = pod.projection
	TEST_ASSERT(clone?.mind == identity && !original.mind && HAS_TRAIT(original, TRAIT_STASIS) && clone.real_name == original.real_name && souvenir.loc == original && !clone.get_active_held_item(), "Clone must carry only the mind, leaving equipment in stasis.")
	var/obj/item/pen/borrowed = allocate(__IMPLIED_TYPE__)
	clone.put_in_hands(borrowed)
	clone.forceMove(run_loc_floor_top_right)
	original.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT(original.mind == identity && !HAS_TRAIT(original, TRAIT_STASIS) && !pod.occupant && !pod.projection && borrowed.loc == run_loc_floor_top_right, "Extraction should recall consciousness and drop acquired gear at the clone's position.")
	TEST_ASSERT(pod.board(original) && pod.immerse(original, FALSE), "Capsule did not reset after recall.")
	pod.set_machine_stat(NOPOWER)
	TEST_ASSERT(original.mind == identity && isturf(original.loc) && !HAS_TRAIT(original, TRAIT_STASIS), "A blackout must release the original and restore its mind.")
	pod.set_machine_stat(0)
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.subject = WEAKREF(original)
	identity.city_passport = profile
	TEST_ASSERT(pod.board(original) && pod.immerse(original, TRUE), "Digitization failed.")
	var/mob/living/carbon/human/carrier = pod.projection
	var/datum/cyberspace_session/session = carrier.cyberspace_session
	TEST_ASSERT(original.stat == DEAD && !original.mind && isturf(original.loc) && souvenir.loc == original && identity.current == carrier, "Digitization duplicated the mind or equipment.")
	TEST_ASSERT(session?.active && session.mode == CYBERSPACE_MODE_ENGRAM && session.get_engram_anchor() == pod, "Missing engram or wrong anchor.")
	TEST_ASSERT(!pod.recall(original) && pod.recall(carrier) && !pod.recall(carrier), "Only the engram should be able to claim the body once.")
	TEST_ASSERT(identity.current == carrier && !carrier.cyberspace_session && carrier.stat != DEAD && isturf(carrier.loc) && !pod.occupant, "The new body must be playable and independent of the pod.")
	TEST_ASSERT(profile.subject?.resolve() == carrier && !isnull(profile.revived_at), "A new body must retain its passport and respect the normal revival lockout.")
	qdel(carrier)
	qdel(pod)
	TEST_ASSERT(!length(company.cy_dragon_pods), "The company retained a deleted capsule.")

/datum/unit_test/cy_dragon_capacity/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.setup_reorganized_profile()
	var/turf/center = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/structure/cy_project_core/core = allocate(__IMPLIED_TYPE__, center, company)
	company.cy_project_active = TRUE
	var/list/pilots = list()
	for(var/heading in GLOB.diagonals)
		var/turf/place = get_step(center, heading)
		var/obj/machinery/cy_dragon_pod/unit_test/pod = allocate(__IMPLIED_TYPE__, place, company)
		pod.set_machine_stat(0)
		var/mob/living/carbon/human/person = cp13_demon_subject()
		person.forceMove(get_step(center, heading & (NORTH|SOUTH)))
		person.real_name = "Nest visitor [heading]"
		var/key = SScyberpunk_property.get_cyberpunk_business_key(person, person.get_bank_account())
		company.subscribers[key] = person.real_name
		pilots[person] = person.mind
		TEST_ASSERT(pod.board(person) && pod.immerse(person, FALSE), "Could not occupy diagonal [heading].")
		TEST_ASSERT(!pod.board(pod.projection), "An occupied pod accepted another body.")
	TEST_ASSERT_EQUAL(length(company.cy_dragon_pods), 4, "One core must support four parallel users.")
	for(var/mob/living/carbon/human/person as anything in pilots)
		var/obj/machinery/cy_dragon_pod/pod = person.loc
		TEST_ASSERT(istype(pod) && pod.occupant == person && pod.projection?.mind == pilots[person], "Another capsule displaced the pilot.")
	qdel(core)
	for(var/mob/living/carbon/human/person as anything in pilots)
		TEST_ASSERT(isturf(person.loc) && person.mind == pilots[person] && !HAS_TRAIT(person, TRAIT_STASIS), "A pilot was stranded after loss of the Nest.")

/datum/unit_test/cy_steel_rain_project/Run()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_RYAZNOV)
	company.setup_reorganized_profile()
	var/obj/structure/cy_project_core/factory = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right, company)
	TEST_ASSERT(company.cy_steel_launch(factory), "The orbital workshop must launch beside the project core.")
	var/turf/center = get_step(get_step(run_loc_floor_bottom_left, NORTHEAST), NORTHEAST)
	var/mob/living/carbon/human/consistent/customer = allocate(__IMPLIED_TYPE__, center)
	customer.real_name = "Ryaznov Orbital Customer"
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	company.cy_project_active = TRUE
	TEST_ASSERT(!company.cy_steel_dispatch(customer), "Non-subscribers must not launch a pod.")
	company.subscribers[key] = customer.real_name
	company.cy_project_active = FALSE
	TEST_ASSERT(!company.cy_steel_dispatch(customer), "A subscription must not bypass the orbital workshop.")
	company.cy_project_active = TRUE
	TEST_ASSERT(company.cy_steel_dispatch(customer) && !company.cy_steel_dispatch(customer), "A pod in flight must reserve the subscriber's slot.")
	var/datum/weakref/order = company.cy_steel_units[key]
	company.subscribers -= key
	TEST_ASSERT(!company.cy_steel_unpack(WEAKREF(customer), key, order, WEAKREF(factory)) && !company.cy_steel_units[key], "Cancelled subscription must block landing.")
	company.subscribers[key] = customer.real_name
	TEST_ASSERT(company.cy_steel_dispatch(customer), "A failed landing should leave the service available.")
	var/mob/living/basic/cy_steel_guard/guard = company.cy_steel_unpack(WEAKREF(customer), key, company.cy_steel_units[key], WEAKREF(factory))
	TEST_ASSERT(guard && guard.select_order() == customer, "Newly deployed android must escort its subscriber.")
	company.cy_steel_ready_at[key] = 0
	TEST_ASSERT(!company.cy_steel_dispatch(customer), "An active escort must block duplicate orders beyond the assembly delay.")
	var/turf/workspot = get_step(guard, get_dir(center, guard))
	var/obj/machinery/vending/cyberpunk_corporate/ryaznov/vendor = allocate(__IMPLIED_TYPE__, workspot)
	vendor.update_integrity(vendor.max_integrity - 20)
	var/mob/living/carbon/human/consistent/assailant = allocate(__IMPLIED_TYPE__, get_step(guard, turn(get_dir(center, guard), 90)))
	TEST_ASSERT(!guard.request_repair(vendor, assailant) && guard.request_repair(vendor, customer), "Only the subscriber can order repairs.")
	SEND_SIGNAL(customer, COMSIG_ATOM_WAS_ATTACKED, assailant, ATTACKER_SHOVING)
	TEST_ASSERT(guard.select_order() == vendor, "A shove should not trigger combat.")
	SEND_SIGNAL(customer, COMSIG_ATOM_WAS_ATTACKED, assailant, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT(guard.select_order() == assailant && !guard.execute_order(vendor), "A real attack should interrupt maintenance.")
	guard.threat_until = 0
	TEST_ASSERT(guard.execute_order(vendor) && vendor.get_integrity() == vendor.max_integrity, "The escort should resume repairs after the threat expires.")
	qdel(factory)
	TEST_ASSERT(QDELETED(guard) && !company.cy_steel_units[key], "Destroying the core must release the android and its slot.")

/datum/unit_test/cy_sup_network/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_STARLIGHT)
	company.setup_reorganized_profile()
	var/datum/cyberpunk_corporation/live = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	var/atom/terminal = live.get_corporate_workstation()
	TEST_ASSERT(terminal && company.cy_sup_launch(terminal), "No safe central SUP pad next to Starlight.")
	var/obj/structure/cy_sup_beacon/receiver = company.cy_sup_beacons["Старлайт · центральная станция"]
	var/turf/destination = get_turf(receiver)
	var/turf/origin
	for(var/turf/tile as anything in spiral_range_turfs(5, destination, orange = TRUE))
		if(company.cy_sup_floor(tile) && !tile.is_blocked_turf() && get_area(tile) == get_area(destination))
			origin = tile
			break
	if(!origin)
		qdel(receiver)
		Fail("No free departure floor near Starlight SUP.")
		return
	var/mob/living/carbon/human/consistent/customer = allocate(__IMPLIED_TYPE__, origin)
	customer.real_name = "Тест СУП"
	customer.mind_initialize()
	var/obj/machinery/ntnet_relay/relay = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	relay.set_is_operational(TRUE)
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	company.subscribers[key] = TRUE
	var/offline = !company.cy_sup_transfer(customer, receiver, origin, destination)
	company.cy_project_active = TRUE
	company.subscribers -= key
	var/private_trip = !company.cy_sup_transfer(customer, receiver, origin, destination) && !company.cy_sup_builder(customer, origin)
	company.subscribers[key] = TRUE
	company.employees[company.get_employee_key(customer)] = list("clearance" = CYBERPUNK_CORP_TECHNICAL)
	var/authorized = company.cy_sup_builder(customer, origin)
	var/unique = !company.cy_sup_place(destination, "Второй") && !company.cy_sup_place(origin, receiver.beacon_title, customer)
	var/obj/structure/closet/crate/box = allocate(__IMPLIED_TYPE__, destination)
	var/blocked = !company.cy_sup_transfer(customer, receiver, origin, destination)
	qdel(box)
	var/moved = company.cy_sup_transfer(customer, receiver, origin, destination) && customer.loc == destination
	qdel(receiver)
	TEST_ASSERT(offline && private_trip && authorized, "SUP must require an active project, a subscriber for transfers and an employee for placement.")
	TEST_ASSERT(unique && blocked && !length(company.cy_sup_beacons), "SUP must refuse duplicate or obstructed pads and forget destroyed ones.")
	TEST_ASSERT(moved, "SUP failed to move the original customer to an empty registered pad.")

/datum/unit_test/cy_starlight_taxi_navigation/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	SScyberpunk_city_ai.ensure_traffic_network()
	var/turf/start
	for(var/turf/tile as anything in SScyberpunk_city_ai.lane_next)
		if(!SScyberpunk_city_ai.crossings[tile] && !tile.is_blocked_turf())
			start = tile
			break
	TEST_ASSERT_NOTNULL(start, "No free taxi start on the mapped ring.")
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/taxi = allocate(__IMPLIED_TYPE__, start)
	STOP_PROCESSING(SSfastprocess, taxi)
	var/mob/living/carbon/human/consistent/driver = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/consistent/customer = allocate(__IMPLIED_TYPE__, start)
	TEST_ASSERT(taxi.mob_enter(driver, TRUE), "Taxi needs a driver.")
	taxi.city_driver = WEAKREF(driver)
	taxi.lane_position = start
	taxi.cy_taxi_customer = WEAKREF(customer)
	TEST_ASSERT(taxi.mob_enter(customer, TRUE) && taxi.brake_until > world.time, "Boarding should wait for a navigation choice.")
	TEST_ASSERT(taxi.cy_taxi_can_direct(customer) && !taxi.cy_taxi_can_direct(driver), "Only the caller may direct the NPC taxi.")
	var/list/options = taxi.cy_taxi_destinations()
	TEST_ASSERT(length(options) > 1, "The mapped city needs reachable destinations.")
	var/turf/stop = options[options[1]]
	TEST_ASSERT(stop && !SScyberpunk_city_ai.crossings[stop] && stop.z == start.z, "Taxi stop should be on the same road, off crossings.")
	taxi.cy_taxi_set_stop(stop, options[1])
	TEST_ASSERT(!taxi.brake_until && taxi.cy_taxi_target == stop, "Choosing a destination must release the brake.")
	// Simulate reaching the requested lane centre without advancing traffic on the live map.
	taxi.forceMove(stop)
	taxi.lane_position = stop
	taxi.brake_until = world.time + 1 SECONDS
	taxi.update_pixel_movement(0.1)
	TEST_ASSERT(!taxi.cy_taxi_target && !taxi.current_speed && taxi.brake_until > world.time, "Driver failed to stop on arrival.")

/datum/unit_test/cy_project_construction/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cyberpunk_corporation/government = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_GOVERNMENT)
	TEST_ASSERT(!government.cy_project_title() && !government.cy_project_ready(), "Government must stay out of commercial projects.")
	var/list/finals = list(CYBERPUNK_CORP_BENN = "cp_shadow", CYBERPUNK_CORP_RYAZNOV = "cp_arsenal", CYBERPUNK_CORP_STARLIGHT = "cp_phase", CYBERPUNK_CORP_MEDICAL = "cp_smart")
	for(var/company_id in finals)
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		var/key = finals[company_id]
		company.level = company.edict_max_tier
		company.stolen_technologies[key] = "foreign"
		TEST_ASSERT(!company.cy_project_ready(), "Import is not a native T4 for [company_id].")
		company.stolen_technologies.Cut()
		company.unlocked_technologies[key] = TRUE
		company.level--
		TEST_ASSERT(!company.cy_project_ready(), "Early edict tier for [company_id].")
		company.level++
		TEST_ASSERT(company.cy_project_ready(), "Locked with both requirements satisfied for [company_id].")
		var/turf/spot
		for(var/area/cyberpunk/city/corporate/zone in GLOB.areas)
			if(zone.cyberpunk_corporation_id != company_id)
				continue
			for(var/list/tiles as anything in zone.get_zlevel_turf_lists())
				for(var/turf/open/floor/tile in tiles)
					if(is_station_level(tile.z) && company.cy_project_space(tile) && company.cy_steel_site(tile))
						spot = tile
						break
				if(spot)
					break
			if(spot)
				break
		TEST_ASSERT(spot, "No buildable site on Cyberpunk Test for [company_id].")
		var/obj/structure/cy_project_core/site = allocate(__IMPLIED_TYPE__, spot, company)
		TEST_ASSERT(!site.cy_launch_project(), "Empty construction site started for [company_id].")
		var/list/bill = company.cy_project_materials()
		for(var/material in bill)
			var/obj/item/stack/sheet/bundle = allocate(material, run_loc_floor_bottom_left, bill[material] + 1, FALSE)
			TEST_ASSERT(site.cy_add_material(bundle) && bundle.get_amount() == 1, "Excess material consumed for [company_id] [material].")
			TEST_ASSERT(!site.cy_add_material(bundle), "Same material taken twice for [company_id].")
			qdel(bundle)
		TEST_ASSERT(site.cy_launch_project() && company.cy_project_active, "Launch failed for [company_id] at [AREACOORD(spot)].")
		TEST_ASSERT(!site.cy_launch_project(), "Launch duplicated for [company_id].")
		if(company_id == CYBERPUNK_CORP_BENN)
			TEST_ASSERT_EQUAL(length(company.cy_dragon_pods), 4, "One Nest has four beds.")
			for(var/heading in GLOB.diagonals)
				var/obj/machinery/cy_dragon_pod/pod = locate() in get_step(spot, heading)
				TEST_ASSERT(pod && (WEAKREF(pod) in company.cy_dragon_pods), "Missing Nest bed at [heading].")
		if(company_id == CYBERPUNK_CORP_STARLIGHT)
			TEST_ASSERT_EQUAL(length(company.cy_sup_beacons), 1, "SUP must start with one central receiver.")
		qdel(site)
		TEST_ASSERT(!company.cy_project_active && !company.cy_project_site && !length(company.cy_sup_beacons) && !length(company.cy_dragon_pods), "Project assets survived destruction for [company_id].")

/datum/unit_test/cy_project_reverse/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/controller/subsystem/cyberpunk_corporations/registry = SScyberpunk_corporations
	var/datum/cyberpunk_corporation/owner = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	var/datum/cyberpunk_corporation/recipient = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_RYAZNOV)
	var/obj/item/suppressor/sample = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	sample.set_cyberpunk_manufacturer("Benn")
	owner.unlocked_technologies["cp_shadow"] = TRUE
	recipient.stolen_technologies["cp_covert"] = owner.id
	var/old_owner = registry.cyberpunk_corporations[owner.id]
	var/old_recipient = registry.cyberpunk_corporations[recipient.id]
	registry.cyberpunk_corporations[owner.id] = owner
	registry.cyberpunk_corporations[recipient.id] = recipient
	var/before = recipient.research_points
	var/glance = recipient.cy_duplicate_research(sample)
	registry.record_cyberpunk_reverse_engineering(recipient.id, sample, "test")
	var/key = recipient.get_foreign_progress_key(owner.id, "cp_shadow")
	var/progress = recipient.has_technology("cp_shadow") ? 100 : recipient.stolen_technology_progress[key]
	recipient.add_foreign_technology_progress(owner.id, "cp_shadow", 100)
	var/obj/item/wire = allocate(/obj/item/organ/cyberimp/arm/toolkit/monowire/t3, run_loc_floor_bottom_left)
	recipient.cp13_analyze_experiment(wire)
	qdel(wire)
	var/quote = recipient.cy_duplicate_research(sample)
	registry.record_cyberpunk_reverse_engineering(recipient.id, sample, "non-destructive")
	var/no_sale = recipient.research_points == before
	var/obj/machinery/rnd/destructive_analyzer/analyzer = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/techweb/cyberpunk_corporate/web = allocate(__IMPLIED_TYPE__, recipient, "Ryaznov")
	analyzer.stored_research = web
	sample.forceMove(analyzer)
	var/obj/item/suppressor/nested = allocate(__IMPLIED_TYPE__, sample)
	nested.set_cyberpunk_manufacturer("Benn")
	analyzer.loaded_item = sample
	var/consumed = analyzer.destroy_item(TRUE)
	registry.cyberpunk_corporations[owner.id] = old_owner
	registry.cyberpunk_corporations[recipient.id] = old_recipient
	TEST_ASSERT(!glance && (progress == 25 || progress == 100), "Unexpected initial reverse progress [progress].")
	TEST_ASSERT(quote == 50 && no_sale, "Preview/inspection should not pay. Quote [quote].")
	TEST_ASSERT(consumed && QDELETED(sample) && recipient.research_points == before + 50, "One destroyed assembly must award 50 points. Received [recipient.research_points - before].")
	TEST_ASSERT_EQUAL(owner.get_profile_research_cost(SSresearch.techweb_nodes["cp_shadow"]), 160, "Benn T4 price.")
	TEST_ASSERT_EQUAL(recipient.get_profile_research_cost(SSresearch.techweb_nodes["cp_arsenal"]), 240, "Small T4 price.")

/datum/unit_test/cy_project_biomorph/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_MEDICAL)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/key = SScyberpunk_property.get_cyberpunk_business_key(person, person.get_bank_account())
	company.cy_project_active = TRUE
	TEST_ASSERT(!company.cy_project_client(person), "No project access without subscription.")
	company.subscribers[key] = person.real_name
	TEST_ASSERT(company.cy_project_client(person) && !company.cy_morph_ready(person), "Subscription alone must not install a swarm.")
	person.cy_morph_slots = list("original" = person.cy_capture_form())
	var/original_shape = person.body_shape
	var/original_name = person.real_name
	var/brain = person.get_organ_slot(ORGAN_SLOT_BRAIN)
	person.body_shape = "lean"
	TEST_ASSERT(company.cy_morph_service(person, "save1"), "Could not capture appearance.")
	TEST_ASSERT(company.cy_morph_service(person, "original") && person.body_shape == original_shape, "Original form was not restored.")
	TEST_ASSERT(company.cy_morph_service(person, "use1") && person.body_shape == "lean", "Stored appearance did not apply.")
	TEST_ASSERT(person.real_name == original_name && person.get_organ_slot(ORGAN_SLOT_BRAIN) == brain, "Appearance switch replaced the actual character.")
	company.cy_project_active = FALSE
	TEST_ASSERT(!company.cy_morph_service(person, "use1"), "Disabled project accepted a change.")


/datum/unit_test/cp13_supply_routes/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	for(var/obj/item/path as anything in tree.preset_parts)
		var/obj/item/product = allocate(path, run_loc_floor_bottom_left)
		var/list/manifest = tree.preset_parts[path]
		TEST_ASSERT_EQUAL(length(product.cyberpunk_initial_module_types), length(manifest), "Factory module count changed on [path].")
		for(var/datum/cyberpunk_item_module/component as anything in product.cyberpunk_initial_module_types)
			var/loose = cp13_module_product_type(component, initial(component.module_tier))
			if(!(loose in manifest) || !tree.key_for_type(loose))
				Fail("Missing [component] in [path] bill of materials, identified as [loose].", __FILE__, __LINE__)
	var/datum/design/suit = SSresearch.techweb_designs["cyberpunk_preset_benn_mirage"]
	var/key = suit.get_cyberpunk_required_technology_id()
	company.unlocked_technologies[key] = TRUE
	TEST_ASSERT(length(tree.module_keys[suit.id]), "Preset missing separate module gates.")
	TEST_ASSERT(!company.can_produce_technology_design(suit), "One technology produced a cross-branch preset.")
	for(var/part_key in tree.module_keys[suit.id])
		company.stolen_technologies[part_key] = CYBERPUNK_CORP_RYAZNOV
	TEST_ASSERT(company.can_produce_technology_design(suit), "Imported module did not release a complete preset.")
	var/datum/design/board = SSresearch.techweb_designs["cyberpunk_nuclear_block_board"]
	var/obj/item/circuitboard/model = board.build_path
	var/machine_path = initial(model.build_path)
	TEST_ASSERT_EQUAL(tree.key_for_type(machine_path), tree.key_for_type(model), "Board and reactor diverged.")
	TEST_ASSERT(!cp13_market_can_supply(machine_path) && !cp13_market_can_supply(model), "New T3 reactor via market.")
	var/datum/cyberpunk_business/shop = allocate(__IMPLIED_TYPE__)
	shop.add_stock("reactor", 2)
	shop.set_stock_item_type("reactor", model)
	shop.warehouse_items[shop.get_stock_key("reactor")] = list(list("type" = "[model]", "stack_amount" = 1))
	var/list/order = shop.take_stock("reactor", 2, model)
	TEST_ASSERT(order && order["amount"] == 1 && length(order["items"]) == 1, "Physical T3 lot missing or duplicated.")
	TEST_ASSERT(!shop.take_stock("reactor", 1, model), "Warehouse invented a T3 board.")

/datum/unit_test/cp13_slime_farm_equipment/Run()
	if(!cyberpunk_genetics_map())
		return
	for(var/recipe in list("xenobioconsole", "slime_scanner", "monkey_recycler"))
		TEST_ASSERT(!SSresearch.techweb_designs[recipe], "Field recipe [recipe] leaked into the station web.")
	for(var/product in list(
		/obj/item/slime_scanner,
		/obj/item/circuitboard/computer/xenobiology,
		/obj/machinery/computer/camera_advanced/xenobio,
		/obj/machinery/computer/camera_advanced/xenobio/cp13_slime_farm,
		/obj/machinery/camera/cp13_slime_farm,
		/obj/item/circuitboard/machine/processor/slime,
		/obj/item/circuitboard/machine/processor/slime/fullupgrade,
		/obj/machinery/processor/slime,
		/obj/machinery/processor/slime/fullupgrade,
		/obj/item/circuitboard/machine/monkey_recycler,
		/obj/machinery/monkey_recycler,
		/obj/machinery/cp13_mutatoxin_station,
		/obj/machinery/smartfridge/extract/preloaded,
		/obj/item/slime_extract/grey,
		/mob/living/basic/slime,
	))
		TEST_ASSERT(!length(SSresearch.item_to_design[product]), "Reverse engineering found a farm-only recipe for [product].")
		TEST_ASSERT(!cp13_market_can_supply(product), "Market generated farm-only stock [product].")
	var/mob/living/carbon/human/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/circuitboard/machine/processor/kitchen = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/circuitboard/machine/processor/slime/salvage = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	kitchen.screwdriver_act(worker, tool)
	salvage.screwdriver_act(worker, tool)
	TEST_ASSERT_EQUAL(kitchen.build_path, /obj/machinery/processor, "Kitchen board converted to a slime processor.")
	TEST_ASSERT_EQUAL(salvage.build_path, /obj/machinery/processor/slime, "Salvaged board lost its slime processing mode.")
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_MEDICAL)
	company.unlocked_technologies[TECHWEB_NODE_XENOBIOLOGY] = TRUE
	company.unlocked_technologies[TECHWEB_NODE_CYTOLOGY] = TRUE
	company.unlocked_technologies[TECHWEB_NODE_CAFETERIA_EQUIP] = TRUE
	for(var/recipe in list("limbgrower", "biogenics", "processor", "limbdesign_ethereal", "limbdesign_felinid", "limbdesign_lizard", "limbdesign_plasmaman", "cyberpunk_bioreactor_board"))
		var/datum/design/retained = SSresearch.techweb_designs[recipe]
		TEST_ASSERT(retained && company.can_produce_technology_design(retained), "Losing xenobiology also removed [recipe].")
	TEST_ASSERT(!tree.key_for_type(salvage.type) && !tree.key_for_type(salvage.build_path), "A processor still indexes the bioprinting branch.")
	var/datum/design/scanner = allocate(/datum/design/slime_scanner)
	TEST_ASSERT(!scanner.cp13_can_fabricate(null) && !company.can_produce_technology_design(scanner), "An injected farm design bypassed printer checks.")

/datum/unit_test/cp13_experiments/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	TEST_ASSERT_EQUAL(length(tree.tiers), 168, "Corporate branches missing.")
	TEST_ASSERT_EQUAL(length(tree.experiments), 35, "Missing lab assignments.")
	TEST_ASSERT_EQUAL(length(tree.recipes["cyberpunk_basic_tools"]) + length(tree.recipes["cyberpunk_first_aid"]), 35, "Starter set changed.")
	TEST_ASSERT_EQUAL(tree.key_for_type(/obj/item/stock_parts/capacitor/adv), "parts_upg", "Mismatch between supply and recipe.")
	TEST_ASSERT(cp13_market_can_supply(/obj/item/stock_parts/capacitor/adv), "T2 repair exception unavailable.")
	TEST_ASSERT(!cp13_market_can_supply(/obj/item/circuitboard/machine/rtg), "Sealed hardware sold at retail.")
	TEST_ASSERT(!cp13_market_can_supply(/obj/item/stock_parts/scanning_module/phasic), "T3 stock must be physical.")
	var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_RYAZNOV)
	var/datum/cyberpunk_corporation/other = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	company.research_points = 10000
	var/mob/living/carbon/human/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/a = allocate(/obj/item/stock_parts/capacitor/super, run_loc_floor_bottom_left)
	worker.put_in_active_hand(a)
	var/key = "parts_bluespace"
	TEST_ASSERT(!company.cp13_submit_experiment(key, worker), "Lab accepted sample before prerequisites.")
	company.unlocked_technologies["parts_adv"] = TRUE
	other.unlocked_technologies["parts_adv"] = TRUE
	a.cp13_issued = TRUE
	TEST_ASSERT(!company.cp13_submit_experiment(key, worker) && !QDELETED(a), "Lab took issued gear.")
	a.cp13_issued = FALSE
	TEST_ASSERT(company.cp13_submit_experiment(key, worker) && QDELETED(a), "Valid item was not consumed.")
	var/list/row = company.get_technology(key)
	TEST_ASSERT(row["experiment_progress"] == 1 && !row["canUnlock"], "Partial progress should remain blocked.")
	TEST_ASSERT(!length(other.cp13_lab_results), "Results leaked between companies.")
	var/obj/item/b = allocate(/obj/item/stock_parts/scanning_module/phasic, run_loc_floor_bottom_left)
	worker.put_in_active_hand(b)
	TEST_ASSERT(company.cp13_submit_experiment(key, worker), "Second sample not accepted.")
	TEST_ASSERT(company.unlock_technology(key), "Lab did not release research.")
	TEST_ASSERT(!company.cy_project_researched(), "Shared workshop T4 unlocked the project.")

/datum/unit_test/cp13_research_routes/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	var/datum/cyberpunk_corporation/source = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/datum/cyberpunk_corporation/recipient = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_RYAZNOV)
	var/list/original = source.unlocked_technologies
	source.unlocked_technologies = list("cp_covert" = TRUE, "cp_shadow" = TRUE)
	var/skipped = recipient.add_foreign_technology_progress(source.id, "cp_shadow", 100)
	var/copied_base = recipient.add_foreign_technology_progress(source.id, "cp_covert", 100)
	var/pending = recipient.add_foreign_technology_progress(source.id, "cp_shadow", 100)
	var/obj/item/wire = allocate(/obj/item/organ/cyberimp/arm/toolkit/monowire/t3, run_loc_floor_bottom_left)
	recipient.cp13_analyze_experiment(wire)
	qdel(wire)
	var/copied_final = recipient.has_technology("cp_shadow")
	// Shared T4 has no exclusive profile. A full key must still finish after its last assay.
	source.unlocked_technologies["parts_bluespace"] = TRUE
	recipient.unlocked_technologies["parts_adv"] = TRUE
	var/shared_key = "parts_bluespace"
	var/shared_pending = recipient.add_foreign_technology_progress(source.id, shared_key, 100)
	var/obj/item/capacitor = allocate(/obj/item/stock_parts/capacitor/super, run_loc_floor_bottom_left)
	var/obj/item/phasic_module = allocate(/obj/item/stock_parts/scanning_module/phasic, run_loc_floor_bottom_left)
	var/partial = recipient.cp13_analyze_experiment(capacitor) && !recipient.has_technology(shared_key)
	var/completed = recipient.cp13_analyze_experiment(phasic_module)
	source.unlocked_technologies = original
	TEST_ASSERT(!shared_pending && partial && completed, "Shared T4 must wait for both samples.")
	TEST_ASSERT_EQUAL(recipient.stolen_technologies[shared_key], source.id, "The final assay did not release a fully copied shared node.")
	TEST_ASSERT(!length(recipient.stolen_technology_progress) && !recipient.cy_project_researched(), "Import left pending data or counted as a personal T4.")
	TEST_ASSERT(!skipped && copied_base && !pending && copied_final, "A foreign T4 key must require its matching T3.")
	TEST_ASSERT(recipient.can_produce_technology_design(SSresearch.techweb_designs["suppressor"]), "An imported T4 must unlock production.")
	for(var/technology_id in tree.tiers)
		TEST_ASSERT_NOTNULL(SSresearch.techweb_nodes[technology_id], "Missing node [technology_id].")
		TEST_ASSERT(length(tree.recipes[technology_id]), "Empty research [technology_id].")
		var/previous = tree.parent[technology_id]
		if(tree.tiers[technology_id])
			TEST_ASSERT(previous && tree.tiers[previous] == tree.tiers[technology_id] - 1, "Broken prerequisite for [technology_id].")
	for(var/design_id in tree.by_design)
		var/datum/design/design = SSresearch.techweb_designs[design_id]
		if(!design)
			Fail("Unknown corporate recipe [design_id].", __FILE__, __LINE__)
			continue
		var/technology_id = tree.by_design[design_id]
		TEST_ASSERT_EQUAL(design.get_cyberpunk_required_technology_id(), technology_id, "Recipe mapping changed for [design_id].")
		if(istype(design, /datum/design/cp13_restricted))
			TEST_ASSERT_EQUAL(tree.tiers[technology_id], 4, "Special equipment must be T4.")
			TEST_ASSERT_EQUAL(get_cyberpunk_syndicate_research(design.build_path), technology_id, "Missing T4 item gate for [design_id].")
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		company.research_points = 100000
		var/final_count = 0
		for(var/tier in 0 to 4)
			for(var/key in tree.tiers)
				if(tree.tiers[key] != tier || !tree.available_to(company_id, key))
					continue
				if(!tier)
					TEST_ASSERT(company.owns_technology(key), "Missing starter node [key] for [company_id].")
					continue
				TEST_ASSERT(!company.has_technology(key), "Free unlock [key] for [company_id].")
				if(tier == 4)
					TEST_ASSERT(length(tree.samples[key]), "T4 missing experiment [key].")
				for(var/recipe in tree.samples[key])
					var/points = company.research_points
					TEST_ASSERT(!company.unlock_technology(key), "Skipped test for [key].")
					TEST_ASSERT_EQUAL(company.research_points, points, "Failed test charged for [key].")
					var/obj/item/part
					if(recipe == "autopsy_report")
						var/obj/item/paper/copy = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
						copy.name = "autopsy report"
						TEST_ASSERT(!company.cp13_analyze_experiment(copy), "Forged autopsy report accepted.")
						var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
						var/mob/living/carbon/human/subject = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
						var/obj/item/autopsy_scanner/scanner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
						subject.death()
						TEST_ASSERT(scanner.scan_cadaver(operator, subject), "Postmortem report missing.")
						part = locate(/obj/item/paper/cp13_postmortem) in operator
					else if(recipe == "vent_sample")
						var/obj/item/reagent_containers/cup/bottle/starlight_sample/vial = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
						vial.cp13_vent_reagent = /datum/reagent/silicon
						TEST_ASSERT(!company.cp13_analyze_experiment(vial), "Empty vial accepted.")
						vial.reagents.add_reagent(vial.cp13_vent_reagent, 30)
						part = vial
					else
						TEST_ASSERT_EQUAL(tree.by_design[recipe], tree.parent[key], "Impossible sample [recipe] for [key].")
						var/datum/design/design = SSresearch.techweb_designs[recipe]
						part = allocate(design.build_path, run_loc_floor_bottom_left)
					if(istype(part, /obj/item/healthanalyzer))
						var/obj/item/healthanalyzer/scanner = part
						TEST_ASSERT(!company.cp13_analyze_experiment(scanner), "Unused scanner accepted.")
						var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
						scanner.last_scan_text = healthscan(operator, operator, advanced = TRUE, tochat = FALSE)
					if(istype(part, /obj/item/cyberpunk_power_part/coolant_rod))
						var/obj/item/cyberpunk_power_part/coolant_rod/rod = part
						TEST_ASSERT(!company.cp13_analyze_experiment(rod), "Unused rod accepted.")
						rod.rod_integrity = 93
					if(istype(part, /obj/item/cyberspace_engram_chip))
						var/obj/item/cyberspace_engram_chip/chip = part
						chip.bound_body_ref = WEAKREF(company)
						TEST_ASSERT(!company.cp13_analyze_experiment(chip), "Bound chip accepted.")
						chip.bound_body_ref = null
					if(istype(part, /obj/item/ammo_box/magazine))
						var/obj/item/ammo_box/magazine/mag = part
						TEST_ASSERT(!company.cp13_analyze_experiment(mag), "Loaded magazine accepted.")
						mag.empty_magazine()
					if(!company.cp13_analyze_experiment(part))
						Fail("Could not analyze [recipe] for [key].", __FILE__, __LINE__)
					TEST_ASSERT(!company.cp13_analyze_experiment(part), "Duplicate [recipe] accepted.")
					qdel(part)
				if(!company.unlock_technology(key))
					Fail("Unreachable node [key] for [company_id].", __FILE__, __LINE__)
				if(tier == 4)
					final_count++
		TEST_ASSERT(final_count > 0, "No T4 path for [company_id].")

/datum/unit_test/cyberpunk_reorganized_jobs_and_staff/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/jobs_by_company = list(
		CYBERPUNK_CORP_BENN = list(/datum/job/cyberpunk/corporate/benn_agent, /datum/job/cyberpunk/corporate/benn_representative),
		CYBERPUNK_CORP_RYAZNOV = list(/datum/job/cyberpunk/corporate/ryaznov_agent, /datum/job/cyberpunk/corporate/ryaznov_representative),
		CYBERPUNK_CORP_STARLIGHT = list(/datum/job/cyberpunk/corporate/starlight_agent, /datum/job/cyberpunk/corporate/starlight_representative),
		CYBERPUNK_CORP_MEDICAL = list(/datum/job/cyberpunk/corporate/field_medical_agent, /datum/job/cyberpunk/corporate/field_medical_representative),
	)
	var/datum/preference_middleware/jobs/role_editor = allocate(__IMPLIED_TYPE__)
	var/list/preferences_data = role_editor.get_constant_data()
	var/list/latejoin_data = GLOB.latejoin_menu.ui_static_data(null)
	for(var/corporation_id in jobs_by_company)
		var/list/job_types = jobs_by_company[corporation_id]
		var/datum/job/agent = SSjob.get_job_type(job_types[1])
		var/datum/job/representative = SSjob.get_job_type(job_types[2])
		TEST_ASSERT(agent in SSjob.joinable_occupations, "[corporation_id] agents must be selectable.")
		TEST_ASSERT(representative in SSjob.joinable_occupations, "[corporation_id] representatives must be selectable.")
		var/datum/job_department/menu_group = agent.get_cyberpunk_role_menu_department()
		TEST_ASSERT_NOTNULL(menu_group, "[corporation_id] needs a role menu group.")
		var/group_name = initial(menu_group.department_name)
		TEST_ASSERT(group_name in preferences_data["role_menu_groups"], "Missing [group_name] role filter.")
		var/list/latejoin_group = latejoin_data["departments_static"][group_name]
		TEST_ASSERT_NOTNULL(latejoin_group, "Missing [group_name] latejoin group.")
		for(var/datum/job/role as anything in list(agent, representative))
			var/list/entry = preferences_data["jobs"][role.title]
			TEST_ASSERT_NOTNULL(entry, "Missing [role.title] in character preferences.")
			TEST_ASSERT(entry["cyberpunk_role"]["standalone"], "[role.title] must pass the Roles tab filter.")
			TEST_ASSERT_EQUAL(entry["department"], group_name, "Wrong group for [role.title] in preferences.")
			TEST_ASSERT_NOTNULL(latejoin_group["jobs"][role.title], "Missing [role.title] in the [group_name] latejoin group.")
		var/is_benn = corporation_id == CYBERPUNK_CORP_BENN
		var/agent_seats = is_benn ? 19 : 9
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

	TEST_ASSERT_NOTNULL(SScyberpunk_city_ai.find_corporate_research_workplace(CYBERPUNK_CORP_BENN), "Benn needs an operational workplace for NPC research inspections.")

/datum/unit_test/cyberpunk_corporate_specialist_projects/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/duties = list(
		CYBERPUNK_CORP_BENN = "research_inspection",
		CYBERPUNK_CORP_RYAZNOV = "robotics",
		CYBERPUNK_CORP_STARLIGHT = "mine_outbound",
		CYBERPUNK_CORP_MEDICAL = "research_inspection",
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
		TEST_ASSERT_EQUAL(specialist.cyberpunk_npc_profile?.faction, company.id, "The dialogue must identify the specialist's employer.")
		TEST_ASSERT(findtext(specialist.cyberpunk_npc_profile.title, company.name), "The displayed job must include the company name.")
		TEST_ASSERT(locate(/obj/item/weldingtool) in specialist.contents, "[corporation_id] must have tools to service its own power supply.")
		if(corporation_id == CYBERPUNK_CORP_BENN)
			TEST_ASSERT(!controller.cyb_plan_specialist(specialist, 1, post), "Benn must not resume its old genetics shift.")
			TEST_ASSERT_EQUAL(company.get_staff_research_data_type("bio"), "network", "The old Benn console must now yield network data for NPC shifts.")
			TEST_ASSERT_EQUAL(company.get_staff_research_data_type(), "network", "Benn inspections must yield network data.")
		if(corporation_id == CYBERPUNK_CORP_MEDICAL)
			TEST_ASSERT(istype(specialist, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/field_medical), "Crimson needs its own specialist type.")
			TEST_ASSERT(istype(specialist.w_uniform, /obj/item/clothing/under/rank/medical/doctor), "Crimson staff must be identifiable as medics.")
			TEST_ASSERT_EQUAL(company.get_staff_research_data_type(), "bio", "Crimson inspections must yield biological data.")
			TEST_ASSERT(controller.cyb_plan_specialist(specialist, 1, post), "Crimson must reach its own lab on the first research shift.")
			TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_STAFF_DUTY], "genetics", "Crimson missed its laboratory shift.")
			var/atom/lab = controller.blackboard[BB_CP_ROUTE_TARGET]
			var/obj/machinery/computer/dna_console/console = locate() in get_turf(lab)
			TEST_ASSERT_EQUAL(get_cyberpunk_corporate_zone_company(get_area(lab)), corporation_id, "The lab must be in Crimson HQ.")
			TEST_ASSERT_NOTNULL(console?.connected_scanner, "The laboratory marker needs a linked console and scanner.")
			var/atom/clinic = controller.cyb_find_staff_clinic(specialist)
			TEST_ASSERT(locate(/obj/machinery/stasis) in get_turf(clinic), "The Crimson evacuation destination must be a stasis bed.")
			controller.cyberpunk_clear_city_task()
		controller.set_blackboard_key("cp_staff_project_until", world.time + 1 MINUTES)
		TEST_ASSERT(controller.cyb_plan_specialist(specialist, 2, post), "[corporation_id] must be able to assign a project.")
		TEST_ASSERT_EQUAL(controller.blackboard[BB_CP_STAFF_DUTY], duties[corporation_id], "[corporation_id] picked the wrong duty for its specialization.")
		var/atom/workplace = controller.blackboard[BB_CP_ROUTE_TARGET]
		TEST_ASSERT_NOTNULL(workplace, "[corporation_id] must route to actual equipment or a workplace.")
		if(corporation_id == CYBERPUNK_CORP_STARLIGHT)
			TEST_ASSERT(istype(workplace, /obj/effect/landmark/cyberpunk_city_point/staff_mining_pad), "Starlight must depart through the mapped launch pad.")
		else
			if(corporation_id == CYBERPUNK_CORP_BENN)
				TEST_ASSERT(istype(workplace, /obj/machinery/rnd/server/benn), "Benn specialists must inspect their own servers.")
				var/obj/machinery/rnd/server/benn/server = workplace
				var/turf/approach = controller.cyb_find_staff_terminal_position(specialist, server, TRUE)
				TEST_ASSERT_NOTNULL(approach, "The selected server must have a usable approach.")
				// The scripted inspector shares the lab with live shifts. Keep their
				// traffic from swapping or pushing it out of the eight-second do_after.
				controller.PauseAi(30 SECONDS)
				specialist.forceMove(approach)
				specialist.add_traits(list(TRAIT_NOMOBSWAP, TRAIT_PUSHIMMUNE), REF(src))
				TEST_ASSERT(specialist.Adjacent(server), "The specialist cannot reach the server from [AREACOORD(approach)].")
				var/old_data = company.research_data["network"] || 0
				var/inspected = controller.cyb_inspect_research_workplace(specialist, server)
				TEST_ASSERT_EQUAL(get_turf(specialist), approach, "The specialist left [AREACOORD(approach)] for [AREACOORD(specialist)].")
				TEST_ASSERT(inspected, "The specialist must complete the inspection at [AREACOORD(server)].")
				TEST_ASSERT(company.research_data["network"] > old_data, "The completed inspection must credit network data.")
			if(corporation_id == CYBERPUNK_CORP_RYAZNOV)
				TEST_ASSERT(istype(workplace, /obj/effect/landmark/cyberpunk_city_point/staff_robotics), "Ryaznov needs the robotics workshop.")
			if(corporation_id == CYBERPUNK_CORP_MEDICAL)
				TEST_ASSERT(istype(workplace, /obj/machinery/rnd/production/techfab/field_medical), "Crimson needs its medical techfab when no specimen pen is mapped.")
				TEST_ASSERT_EQUAL(specialist.cyberpunk_corporation_id, corporation_id, "The researcher must credit Crimson for the inspection.")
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
		if(company_id == CYBERPUNK_CORP_BENN)
			TEST_ASSERT_NULL(locate(/obj/item/hemostat) in specialist.contents, "Benn must not carry a field medic's kit.")
			controller.cyb_plan_corporate_care(specialist, post)
			TEST_ASSERT(controller.blackboard[BB_CP_ROUTE_TARGET] != patient, "Benn must not take Crimson's civilian patient.")
			TEST_ASSERT(!controller.cyb_staff_treat(specialist, patient), "Stale treatment orders must be rejected.")
			qdel(specialist)
			qdel(patient)
			continue
		TEST_ASSERT(locate(/obj/item/hemostat) in specialist.contents, "The Crimson medic must carry a treatment kit.")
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

/datum/unit_test/cyberpunk_ryaznov_staff_service/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/turf/post = run_loc_floor_bottom_left
	var/turf/battery_tile = get_step(post, EAST)
	var/obj/machinery/power/terminal/connector = allocate(__IMPLIED_TYPE__, get_step(battery_tile, NORTH))
	connector.setDir(SOUTH)
	var/obj/machinery/power/smes/battery = allocate(__IMPLIED_TYPE__, battery_tile)
	TEST_ASSERT_EQUAL(battery.terminal, connector, "The test battery needs a working connector.")
	battery.update_integrity(battery.max_integrity - 10)
	var/staff_type = SScyberpunk_city_ai.corporate_specialist_type(CYBERPUNK_CORP_RYAZNOV)
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "specialist", CYBERPUNK_CORP_RYAZNOV, staff_type, list(post))
	var/mob/living/carbon/human/cyberpunk_npc/engineer = allocate(staff_type, post, CYBERPUNK_CORP_RYAZNOV, slot)
	var/obj/item/weldingtool/welder = locate() in engineer.contents
	TEST_ASSERT_NOTNULL(welder, "Ryaznov needs a welding tool.")
	TEST_ASSERT(engineer.ai_controller.cyb_ryaznov_service_smes(engineer, battery), "The engineer must finish welding a damaged battery.")
	TEST_ASSERT_EQUAL(battery.get_integrity(), battery.max_integrity, "The repaired battery must be intact.")
	TEST_ASSERT(!welder.welding, "An idle engineer must not burn the remaining fuel.")

/datum/unit_test/cyberpunk_starlight_staff_flight/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/turf/city = run_loc_floor_bottom_left
	var/turf/mine = run_loc_floor_top_right
	var/staff_type = SScyberpunk_city_ai.corporate_specialist_type(CYBERPUNK_CORP_STARLIGHT)
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "specialist", CYBERPUNK_CORP_STARLIGHT, staff_type, list(city))
	var/mob/living/carbon/human/cyberpunk_npc/miner = allocate(staff_type, get_step(city, EAST), CYBERPUNK_CORP_STARLIGHT, slot)
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/shuttle = allocate(__IMPLIED_TYPE__, city)
	shuttle.city_landing = city
	shuttle.mine_landing = mine
	shuttle.avi_state = "city_boarding"
	shuttle.depart_at = world.time
	shuttle.boarding_deadline = world.time + 1 MINUTES
	shuttle.max_occupants = 2
	var/mob/living/carbon/human/consistent/visitor = allocate(__IMPLIED_TYPE__, get_step(city, NORTH))
	var/mob/living/carbon/human/consistent/extra = allocate(__IMPLIED_TYPE__, get_step(city, NORTH))
	TEST_ASSERT(!shuttle.board_miner(visitor, crew = TRUE), "A visitor must not impersonate a miner.")
	TEST_ASSERT(shuttle.board_miner(visitor), "A two-seat flight should accept a passenger.")
	TEST_ASSERT(!shuttle.board_miner(extra), "The last outbound seat belongs to the specialist.")
	shuttle.process(1)
	TEST_ASSERT_EQUAL(shuttle.avi_state, "city_boarding", "The automatic flight must wait for the miner.")
	TEST_ASSERT(shuttle.board_miner(miner, crew = TRUE), "The specialist must be able to board.")
	shuttle.process(1)
	TEST_ASSERT_EQUAL(shuttle.avi_state, "outbound", "The only Starlight specialist must be enough for departure.")
	shuttle.depart_at = world.time
	shuttle.process(1)
	TEST_ASSERT_EQUAL(miner.loc, mine, "The miner must disembark at the mine.")
	shuttle.next_mining_at = world.time
	shuttle.mining_ends_at = world.time
	shuttle.process(1)
	TEST_ASSERT_EQUAL(length(shuttle.mined_ore), 1, "One mining interval must produce a batch of ore.")
	extra.forceMove(get_step(mine, SOUTH))
	TEST_ASSERT(shuttle.board_miner(visitor), "A passenger may return with the miner.")
	TEST_ASSERT(!shuttle.board_miner(extra), "A passenger must not strand the miner at the mine.")
	shuttle.depart_at = world.time
	shuttle.process(1)
	TEST_ASSERT(shuttle.is_occupant(miner), "The miner must reboard with the ore.")
	shuttle.depart_at = world.time
	shuttle.process(1)
	TEST_ASSERT_EQUAL(miner.loc, city, "The miner must return to the city.")
	TEST_ASSERT(locate(/obj/item/stack/ore) in city, "The crew must unload the ore on arrival.")
	TEST_ASSERT(QDELETED(shuttle), "The completed flight must release the shuttle.")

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

/datum/unit_test/cp13_ice_paths/Run()
	var/datum/cyber_ice/ice = allocate(__IMPLIED_TYPE__)
	var/datum/cyber_ice_hack_session/attempt = allocate(__IMPLIED_TYPE__, null, ice, null)
	for(var/size in NEURAL_INTERFACE_MIN_GRID to NEURAL_INTERFACE_MAX_GRID)
		attempt.grid_size = size
		for(var/steps in NEURAL_INTERFACE_MIN_SEQUENCE to NEURAL_INTERFACE_MAX_SEQUENCE)
			var/list/path = ice.generate_trace(size, steps)
			TEST_ASSERT_EQUAL(length(path), steps, "A generated ICE path was truncated.")
			attempt.reset_selection(FALSE)
			TEST_ASSERT(!attempt.is_valid_next_cell(size + 1), "First selection must be on the top row.")
			var/list/seen = list()
			for(var/index in path)
				TEST_ASSERT(!(index in seen), "A generated path reused a cell.")
				TEST_ASSERT(attempt.is_valid_next_cell(index), "A generated path violated the input rules.")
				seen += index
				attempt.last_index = index
				attempt.next_axis = ice.trace_axis(length(seen))
				TEST_ASSERT_EQUAL(attempt.next_axis, (length(seen) % 2) ? "vertical" : "horizontal", "Incorrect direction.")
	attempt.grid_size = 5
	attempt.grid_values = list("AA", "BB", "CC", "DD", "EE", "AA", "FF")
	attempt.sequences = list(list("AA", "AA", "FF"))
	attempt.reset_selection(FALSE)
	TEST_ASSERT(!attempt.is_valid_next_cell(6), "A fresh buffer must start in row one.")
	TEST_ASSERT(attempt.select_cell(1), "First selection on the top row rejected.")
	TEST_ASSERT(!attempt.is_valid_next_cell(2) && attempt.is_valid_next_cell(6), "Second move must stay in the first column.")
	TEST_ASSERT(attempt.select_cell(6), "Second move down the column rejected.")
	TEST_ASSERT(!attempt.is_valid_next_cell(1) && attempt.select_cell(7), "Third move must stay in the second row.")
	TEST_ASSERT_EQUAL(attempt.get_completed_sequence_count(), 1, "The sequence was not recognized.")
	attempt.reset_selection(FALSE)
	TEST_ASSERT_EQUAL(attempt.get_completed_sequence_count(), 1, "Starting another path must retain completed chains.")
	TEST_ASSERT(!attempt.is_valid_next_cell(7), "A new path must start on top.")
	attempt.started_at = world.time - attempt.time_limit - 1
	var/reserve = ice.current_reserve
	attempt.confirm_sequences()
	TEST_ASSERT(ice.alarm_triggered && QDELETED(attempt), "A timeout must eject the player even with a complete sequence.")
	TEST_ASSERT_EQUAL(ice.current_reserve, reserve, "An expired submission damaged the ICE.")
	var/datum/cyber_ice_hack_session/invalid = allocate(__IMPLIED_TYPE__, null, ice, null)
	invalid.select_cell(invalid.grid_size + 1)
	TEST_ASSERT(ice.alarm_triggered && QDELETED(invalid), "Invalid first click must end the attempt.")

	var/datum/cyber_ice_hack_session/wrong_axis = allocate(__IMPLIED_TYPE__, null, ice, null)
	wrong_axis.grid_values = list("AA", "BB")
	wrong_axis.sequences = list(list("AA", "BB"))
	wrong_axis.reset_selection(FALSE)
	wrong_axis.select_cell(1)
	TEST_ASSERT(!QDELETED(wrong_axis), "Valid first click ended the attempt.")
	wrong_axis.select_cell(2)
	TEST_ASSERT(QDELETED(wrong_axis), "A second click along the top row must end the attempt.")

/datum/unit_test/cp13_ice_combo/Run()
	var/mob/living/carbon/human/runner = cp13_demon_subject()
	TEST_ASSERT(runner.mind.set_character_perk_rank(SKILL_HACKING, 2, 1, TRUE, TRUE), "Failed to set the damage perk.")
	var/datum/cyber_ice/ice = allocate(__IMPLIED_TYPE__)
	ice.max_reserve_override = 21
	ice.current_reserve = 21
	var/datum/cyber_ice_hack_session/attempt = allocate(__IMPLIED_TYPE__, runner, ice, null, 5)
	attempt.grid_size = 5
	attempt.grid_values = list(
		"48", "11", "5C", "0E", "11",
		"95", "F1", "79", "11", "79",
		"0E", "7E", "95", "57", "F1",
		"5C", "2B", "91", "79", "7E",
		"79", "91", "0E", "79", "57",
	)
	attempt.sequences = list(list("11", "F1", "95"), list("5C", "79", "F1"), list("48", "5C", "7E"))
	for(var/index in list(2, 7, 6, 16, 19))
		TEST_ASSERT(attempt.select_cell(index), "Combo path failed at [index].")
	var/list/data = attempt.ui_data(runner)
	TEST_ASSERT(data["sequences"][1]["completed"] && data["sequences"][2]["progress"] == 2, "Unfinished second chain did not light up.")
	TEST_ASSERT_EQUAL(data["submission_damage"], 6, "Preview credited an unfinished chain.")
	TEST_ASSERT_EQUAL(attempt.alarm_risk, 0, "A useful continuation added noise.")
	// Supply a reachable last symbol in column four and complete without resetting.
	attempt.grid_values[14] = "F1"
	TEST_ASSERT(attempt.select_cell(14), "Second chain could not finish.")
	data = attempt.ui_data(runner)
	TEST_ASSERT(data["sequences"][1]["completed"] && data["sequences"][2]["completed"] && data["submission_damage"] == 12, "HUD and damage must count both chains.")
	attempt.reset_selection(FALSE)
	for(var/symbol in list("11", "F1", "95"))
		TEST_ASSERT(!attempt.advance_sequences_with_value(symbol), "Replayed a completed chain.")
	TEST_ASSERT_EQUAL(attempt.get_completed_sequence_count(), 2, "Replayed chain counted twice.")
	TEST_ASSERT(attempt.confirm_sequences() && ice.current_reserve == 9, "Two chains at skill five with a 25% bonus should remove twelve.")
	var/datum/cyber_ice_hack_session/overlap = allocate(__IMPLIED_TYPE__, runner, ice, null, 5)
	overlap.grid_size = 3
	overlap.grid_values = list("AA", "BB", "CC", "DD", "EE", "FF", "11", "22", "33")
	overlap.sequences = list(list("AA", "DD", "EE"), list("DD", "EE", "22"))
	for(var/index in list(1, 4, 5, 8))
		TEST_ASSERT(overlap.select_cell(index), "Overlapping chains failed at [index].")
	TEST_ASSERT(overlap.get_completed_sequence_count() == 2 && overlap.submission_damage() == 9, "Damage must stop at remaining reserve.")
	TEST_ASSERT(overlap.confirm_sequences() && ice.is_breached(), "Overlapping chains did not breach ICE.")

/datum/unit_test/cp13_ice_neural_exposure/Run()
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = patient.get_neural_interface()
	if(!interface)
		interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(patient, special = TRUE)
	var/datum/cyber_ice/ice = interface.get_ice()
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, patient)
	node.add_object(patient)
	TEST_ASSERT_EQUAL(node.get_object_ice(patient), ice, "A linked body must use its own neural firewall.")
	node.get_ice().apply_reserve_damage(100)
	TEST_ASSERT(!node.has_object_access(null, patient), "A breached node must not bypass personal ICE.")
	TEST_ASSERT(!ice.expose_brain(), "An intact firewall must protect the brain.")
	ice.apply_reserve_damage(ice.get_max_reserve())
	TEST_ASSERT(!ice.neural_exposed, "A breach alone must not double demon attacks.")
	TEST_ASSERT(ice.expose_brain() && !ice.expose_brain(), "Exposure must not stack.")
	ice.set_even_distribution(ice.get_total_points())
	ice.restore_reserve(1)
	TEST_ASSERT(ice.is_breached(), "Tuning or reserve repair closed a breach.")
	var/datum/cyberspace_demon/demon = allocate(__IMPLIED_TYPE__)
	demon.effect = CYBER_DEMON_EFFECT_OVERHEAT
	var/list/application = list()
	TEST_ASSERT(demon.apply_primary_effect(null, patient, 3, TRUE, FALSE, application), "Hostile effect failed.")
	TEST_ASSERT_EQUAL(application["power"], 6, "Hostile demon power must double.")
	demon.apply_primary_effect(null, patient, -2, TRUE, FALSE, application)
	TEST_ASSERT_EQUAL(application["power"], -2, "Cooling must not double.")
	var/obj/effect/cyberspace_imprint_shell/imprint = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, patient)
	demon.effect = CYBER_DEMON_EFFECT_BLOCK_DEMONS
	demon.duration = 2 SECONDS
	TEST_ASSERT(demon.apply_primary_effect(null, imprint, 1, FALSE, FALSE), "Network attack did not reach the implant.")
	TEST_ASSERT_EQUAL(patient.cyberdemon_block_demons_until, world.time + 4 SECONDS, "Fixed-duration debuffs must last twice as long.")
	demon.effect = CYBER_DEMON_EFFECT_OVERHEAT
	var/mob/living/carbon/human/consistent/runner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberspace_session/connection = allocate(__IMPLIED_TYPE__, runner)
	connection.avatar = new(run_loc_floor_bottom_left)
	connection.active = TRUE
	runner.cyberspace_session = connection
	TEST_ASSERT_EQUAL(cp13_neural_target_ice(runner, patient, imprint), ice, "The imprint must open the patient's neural ICE.")
	var/datum/cyber_neural_contact/contact = allocate(__IMPLIED_TYPE__, runner, patient, imprint, ice)
	TEST_ASSERT_EQUAL(contact.ui_status(runner, GLOB.always_state), UI_INTERACTIVE, "Breached imprint should accept the runner.")
	var/datum/cyberspace_session/dive = allocate(__IMPLIED_TYPE__, patient)
	dive.avatar = new(run_loc_floor_bottom_left)
	dive.avatar.body_ref = WEAKREF(patient)
	dive.avatar.session = dive
	dive.active = TRUE
	patient.cyberspace_session = dive
	TEST_ASSERT_EQUAL(contact.ui_status(runner, GLOB.always_state), UI_CLOSE, "A stale imprint must disconnect.")
	TEST_ASSERT_EQUAL(cp13_neural_target_ice(runner, patient, dive.avatar), ice, "Avatar must keep the same ICE after a dive.")
	var/datum/cyber_neural_contact/avatar_contact = allocate(__IMPLIED_TYPE__, runner, patient, dive.avatar, ice)
	interface.restart_neural_ice()
	TEST_ASSERT(!demon.apply_primary_effect(null, dive.avatar, 3, FALSE, FALSE), "Rebooted ICE must reject a network attack.")
	TEST_ASSERT(!ice.neural_exposed && !ice.is_breached() && !ice.alarm_triggered, "Reboot did not restore protection.")
	demon.apply_primary_effect(null, patient, 3, TRUE, FALSE, application)
	TEST_ASSERT_EQUAL(application["power"], 3, "Exposure survived reboot.")
	ice.apply_reserve_damage(100)
	TEST_ASSERT(QDELETED(avatar_contact) || avatar_contact.ui_status(runner, GLOB.always_state) == UI_CLOSE, "An old contact must not revive after a second breach.")

/datum/unit_test/cp13_ice_interference/Run()
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/runner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	patient.mind_initialize()
	runner.mind_initialize()
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = patient.get_neural_interface()
	if(!interface)
		interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(patient, special = TRUE)
	var/datum/cyber_ice/ice = interface.get_ice()
	ice.apply_reserve_damage(ice.get_max_reserve())
	var/obj/effect/cyberspace_imprint_shell/imprint = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, patient)
	var/datum/cyberspace_session/connection = allocate(__IMPLIED_TYPE__, runner)
	connection.avatar = new(run_loc_floor_bottom_left)
	connection.active = TRUE
	runner.cyberspace_session = connection
	var/datum/cyber_neural_contact/contact = allocate(__IMPLIED_TYPE__, runner, patient, imprint, ice)
	var/obj/item/organ/cyberimp/leg/silent_step/gait = allocate(__IMPLIED_TYPE__)
	gait.Insert(patient, special = TRUE)
	TEST_ASSERT(HAS_TRAIT(patient, TRAIT_CP13_GAIT_SUPPRESSOR), "Gait implant did not engage.")
	TEST_ASSERT(!contact.issue_command(patient.get_organ_slot(ORGAN_SLOT_LUNGS), "breath"), "Organic lungs accepted a command.")
	TEST_ASSERT(!contact.issue_command(gait, "inject"), "A forged command was accepted.")
	TEST_ASSERT(contact.issue_command(gait, "off"), "Suppression failed.")
	TEST_ASSERT(!gait.is_implant_functional() && !HAS_TRAIT(patient, TRAIT_CP13_GAIT_SUPPRESSOR), "A suppressed implant still grants its passive trait.")
	var/obj/item/organ/ears/cybernetic/ears = allocate(__IMPLIED_TYPE__)
	ears.Insert(patient, special = TRUE)
	TEST_ASSERT(contact.issue_command(ears, "deaf") && HAS_TRAIT(patient, TRAIT_DEAF), "Live control did not start.")
	SEND_SIGNAL(patient, COMSIG_LIVING_RESIST, patient)
	TEST_ASSERT(!HAS_TRAIT(patient, TRAIT_DEAF) && !gait.is_implant_functional(), "Stopping a stream must leave persistent suppression alone.")
	contact.show_memory = TRUE
	var/datum/cyberpunk_crypto_key/key = allocate(__IMPLIED_TYPE__, "Test key", "Test issuer")
	patient.remember_cyberpunk_crypto_key(key)
	var/list/key_request = list("id" = "cryptokey:[md5(key.code)]")
	TEST_ASSERT(contact.memory_action("copy", key_request) && (key in runner.mind.cyberpunk_crypto_memory), "A copied key must reach the runner's mind.")
	TEST_ASSERT(key in patient.mind.cyberpunk_crypto_memory, "A copied key must stay in the original owner's memory.")
	var/note = "Испытание памяти"
	LAZYADD(patient.mind.cyberpunk_memory_notes, note)
	var/list/request = list("id" = "note:[md5(note)]")
	TEST_ASSERT(contact.memory_action("copy", request) && (note in runner.mind.cyberpunk_memory_notes), "Record did not reach the runner's mind.")
	TEST_ASSERT(!contact.memory_action("erase", request), "A breach alone allowed erasure.")
	contact.memory_permission = CYBER_DEMON_EFFECT_ERASE_MEMORY
	contact.memory_until = world.time + 30 SECONDS
	TEST_ASSERT(!contact.memory_action("erase", key_request) && contact.memory_permission, "Memory erasure must leave cryptokeys untouched.")
	TEST_ASSERT(contact.memory_action("erase", request) && !contact.memory_permission && !length(patient.mind.cyberpunk_memory_notes), "Erasure did not consume exactly one edit.")
	TEST_ASSERT(!contact.memory_action("plant", list("text" = note)), "A spent edit granted write access.")
	contact.memory_permission = CYBER_DEMON_EFFECT_PLANT_MEMORY
	contact.memory_until = world.time + 30 SECONDS
	TEST_ASSERT(contact.memory_action("plant", list("text" = note)) && length(patient.mind.cyberpunk_archived_stories), "Planting a memory failed.")
	TEST_ASSERT(contact.issue_command(ears, "deaf"), "Second stream did not start.")
	ice.restart()
	TEST_ASSERT(!HAS_TRAIT(patient, TRAIT_DEAF) && !ears.cp13_controller, "A live stream survived ICE restart.")
	TEST_ASSERT(gait.is_implant_functional() && HAS_TRAIT(patient, TRAIT_CP13_GAIT_SUPPRESSOR), "Reboot did not restore the implant.")
	ice.apply_reserve_damage(ice.get_max_reserve())
	ice.override_organ(gait, "off")
	gait.Remove(patient, special = TRUE)
	TEST_ASSERT(!gait.cp13_signal_mode && !length(ice.overridden_organs), "A removed implant retained the previous owner's override.")

/datum/unit_test/cp13_server_ice/Run()
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/machinery/rnd/server/neighbor = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, EAST))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	node.add_object(neighbor)
	var/datum/cyberspace_cryptokey/old_key = get_cyberpunk_device_key(server)
	var/datum/cyberspace_cryptokey/neighbor_key = get_cyberpunk_device_key(neighbor)
	node.get_ice().apply_reserve_damage(100)
	node.get_object_ice(server).apply_reserve_damage(100)
	node.get_object_ice(neighbor).apply_reserve_damage(100)
	node.restart_server_ice(server)
	TEST_ASSERT(!node.get_ice().is_breached() && !node.get_object_ice(server).is_breached(), "Server reboot must close both entry points.")
	TEST_ASSERT(node.get_object_ice(neighbor).is_breached(), "Rebooting one server must leave other devices alone.")
	TEST_ASSERT_EQUAL(get_cyberpunk_device_key(server), old_key, "A reset chip must preserve the server key.")
	var/mob/living/carbon/human/consistent/operator = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	server.set_is_operational(TRUE)
	server.req_access = list()
	server.req_one_access = list()
	server.cyberpunk_crypto_keys = list()
	server.grant_cyberpunk_crypto_bypass(operator)
	TEST_ASSERT(server.rotate_archive_key(operator), "A local administrator could not rotate the server key.")
	TEST_ASSERT(!old_key.matches(get_cyberpunk_device_key(server)), "The old key is still valid.")
	TEST_ASSERT(!server.has_cyberpunk_crypto_bypass(operator), "A temporary bypass survived rekeying.")
	TEST_ASSERT_EQUAL(get_cyberpunk_device_key(neighbor), neighbor_key, "Rekeying affected a second server.")
	node.restart_server_ice(server)
	TEST_ASSERT(get_cyberpunk_device_key(server) in node.cryptokeys, "Node still advertises stale credentials.")

/datum/unit_test/cp13_cryptokey_export/Run()
	var/mob/living/carbon/human/consistent/runner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	runner.mind_initialize()
	if(!runner.has_neural_implant())
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(runner, special = TRUE)
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/machinery/engrammator/other = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/machinery/cyberpunk_mine_store/foreign = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	node.add_object(other)
	var/datum/cyberspace_cryptokey/server_key = get_cyberpunk_device_key(server)
	var/datum/cyberspace_cryptokey/other_key = get_cyberpunk_device_key(other)
	var/datum/cyberpunk_crypto_key/service_pass = server.create_and_add_cyberpunk_crypto_key()
	server.cyberpunk_requires_device_key = FALSE
	runner.remember_cyberpunk_crypto_key(service_pass)
	TEST_ASSERT(node.has_object_access(runner, server), "The operator's service pass should allow viewing the server.")
	node.extract_net_data(runner)
	TEST_ASSERT(!runner.has_cyberpunk_crypto_key(server_key), "A service pass became a permanent device key.")
	var/datum/computer_file/program/app_cracker/app = allocate(__IMPLIED_TYPE__)
	app.connected_node = node
	app.run_key(runner)
	TEST_ASSERT(!runner.has_cyberpunk_crypto_key(other_key), "The program copied the neighbour's key through a partial grant.")
	TEST_ASSERT(!findtext(jointext(app.terminal_log, " "), other_key.code), "An unrelated device code leaked into the shared terminal log.")
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, runner)
	runner.cyberspace_session = link
	link.active = TRUE
	link.connected_node_ref = WEAKREF(node)
	var/obj/effect/cyberspace_object_trace/trace = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, server, node)
	var/datum/cyberspace_demon/copier = allocate(__IMPLIED_TYPE__)
	copier.effect = CYBER_DEMON_EFFECT_CRYPTOKEY
	TEST_ASSERT(!copier.can_target(runner, trace, 1, FALSE), "Protected key accepted before payment.")
	TEST_ASSERT(!copier.apply_primary_effect(runner, trace, 1, FALSE, FALSE), "The demon copied a protected key.")
	node.get_object_ice(server).apply_reserve_damage(1000)
	TEST_ASSERT_EQUAL(node.copy_breached_keys(runner, other), 0, "An object breach leaked to its neighbour.")
	link.connected_node_ref = null
	TEST_ASSERT(!copier.apply_primary_effect(runner, trace, 1, FALSE, FALSE), "The demon worked after disconnecting.")
	link.connected_node_ref = WEAKREF(node)
	TEST_ASSERT(copier.can_target(runner, trace, 1, FALSE) && !runner.has_cyberpunk_crypto_key(server_key), "Key preview must be read only.")
	TEST_ASSERT(copier.apply_primary_effect(runner, trace, 1, FALSE, FALSE), "The connected demon could not copy a breached device.")
	TEST_ASSERT(runner.has_cyberpunk_crypto_key(server_key) && !runner.has_cyberpunk_crypto_key(other_key), "A trace must yield only its own key.")
	node.get_ice().apply_reserve_damage(1000)
	TEST_ASSERT_EQUAL(node.copy_breached_keys(runner, server), 1, "A trace expanded to the entire open node.")
	TEST_ASSERT(!node.has_object_access(runner, foreign) && !node.copy_breached_keys(runner, foreign), "A different node accepted a stale object.")
	app.selected_object = foreign
	app.run_key(runner)
	TEST_ASSERT(!runner.has_cyberpunk_crypto_key(other_key), "A stale selection expanded to the new node.")
	app.selected_object = null
	app.run_key(runner)
	TEST_ASSERT(runner.has_cyberpunk_crypto_key(other_key), "An open node did not transfer the other key to the operator.")
	TEST_ASSERT(!findtext(jointext(app.terminal_log, " "), other_key.code), "The program left a raw code on a shared terminal.")

/datum/unit_test/cp13_cryptokey_scope/Run()
	var/obj/machinery/door/airlock/cyberpunk_corporate/guest/visitor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/machinery/door/airlock/cyberpunk_corporate/technical = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(!get_cyberpunk_device_key(visitor).matches(get_cyberpunk_device_key(technical)), "Guest and technical doors share a device key.")
	var/obj/machinery/cyberpunk_mine_store/store = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/machinery/cyberpunk_mine_store/other = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, EAST))
	store.owner_key = allocate(/datum/cyberpunk_crypto_key)
	var/datum/cyberpunk_crypto_key/local_key = store.get_or_create_cyberpunk_crypto_key()
	TEST_ASSERT(!local_key.matches(store.owner_key) && !local_key.matches(get_cyberpunk_device_key(other)), "A controller disclosed its owner's key or shared a neighbour's key.")
	var/datum/cyberspace_cryptokey/limited = allocate(__IMPLIED_TYPE__)
	limited.rights = list("view")
	var/datum/cyberpunk_crypto_key/typed = cyberpunk_key_from_code(limited.code, "Copy", "Test")
	TEST_ASSERT(typed?.authorizes("view") && !typed.authorizes("settings"), "Manual input escalated a read-only credential.")
	var/obj/item/cyberdemon_disk/chip = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(chip.store_cyberpunk_crypto_key(typed), "The held-item command cannot write a chip.")
	TEST_ASSERT_EQUAL(chip.stored_cryptokeys[typed.code], limited, "The chip's importer cannot find the key written by the held-item command.")

/datum/unit_test/cp13_cryptokey_local_session/Run()
	var/mob/living/carbon/human/consistent/operator = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/namesake = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	operator.mind_initialize()
	namesake.mind_initialize()
	namesake.mind.name = operator.mind.name
	var/obj/machinery/engrammator/machine = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/item/multitool/tool = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(operator.put_in_active_hand(tool), "Could not equip the tool.")
	machine.panel_open = TRUE
	var/key_count = length(machine.cyberpunk_crypto_keys)
	var/datum/cyberpunk_crypto_key/key = machine.get_or_create_cyberpunk_crypto_key()
	TEST_ASSERT_EQUAL(length(machine.cyberpunk_crypto_keys), key_count, "Inspecting a panel changed its access requirements.")
	var/datum/cyberpunk_crypto_hack_session/attempt = allocate(__IMPLIED_TYPE__, operator, machine, key, tool)
	TEST_ASSERT(attempt.can_pick_key(operator), "Valid panel interaction refused.")
	TEST_ASSERT(!attempt.submit_code("") && !attempt.submit_code("1234"), "An empty or partial code entered the alarm path.")
	machine.panel_open = FALSE
	TEST_ASSERT(!attempt.can_pick_key(operator), "Closing the panel must interrupt the attempt.")
	machine.panel_open = TRUE
	operator.dropItemToGround(tool)
	TEST_ASSERT(!attempt.can_pick_key(operator), "Dropping the multitool must interrupt the attempt.")
	machine.cyberpunk_requires_device_key = TRUE
	TEST_ASSERT(machine.grant_cyberpunk_crypto_bypass(operator), "A local pass could not be issued.")
	TEST_ASSERT(!machine.has_cyberpunk_crypto_bypass(namesake), "A namesake shared the local pass.")
	TEST_ASSERT(!machine.check_cyberpunk_crypto_access(operator, "settings"), "A local pass granted administrative access.")
	TEST_ASSERT(machine.check_cyberpunk_crypto_access(operator) && machine.has_cyberpunk_crypto_bypass(operator), "A read-only access probe spent the pass.")
	TEST_ASSERT(machine.consume_cyberpunk_crypto_bypass(operator) && !machine.consume_cyberpunk_crypto_bypass(operator), "A single-use pass was reusable.")

/datum/unit_test/cp13_cryptokey_node_connection/Run()
	var/mob/living/carbon/human/consistent/runner = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, runner)
	runner.cyberspace_session = link
	link.active = TRUE
	link.avatar = allocate(/mob/eye/cyberspace_avatar, run_loc_floor_bottom_left)
	var/obj/effect/cyberspace_node_shell/shell = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, node)
	var/datum/cyber_ice_hack_session/attempt = allocate(__IMPLIED_TYPE__, runner, node.get_ice(), server, 0, TRUE, 1)
	attempt.bind_node(node, shell)
	TEST_ASSERT(attempt.valid_neural_link(), "The nearby avatar should reach the projected node.")
	link.avatar.forceMove(run_loc_floor_top_right)
	TEST_ASSERT(!attempt.valid_neural_link(), "The puzzle remained connected outside projection range.")
	link.avatar.forceMove(run_loc_floor_bottom_left)
	link.active = FALSE
	TEST_ASSERT(!attempt.valid_neural_link(), "The puzzle remained connected after leaving cyberspace.")

/// Exercise the same projection, compiler and timed modifiers used by player casts.
/datum/unit_test/proc/cp13_demon_subject()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	person.mind_initialize()
	if(!person.get_neural_interface())
		var/obj/item/organ/cyberimp/brain/neural_interface/implant = allocate(__IMPLIED_TYPE__)
		implant.Insert(person, special = TRUE)
	return person

/datum/unit_test/cp13_demon_stats/Run()
	var/mob/living/carbon/human/person = cp13_demon_subject()
	var/obj/effect/cyberspace_imprint_shell/imprint = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, person)
	var/datum/cyber_ice/ice = person.get_neural_interface().get_ice()
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_SKILL
	program.target_skill = SKILL_HACKING
	program.duration = 2 SECONDS
	var/learned = person.mind.get_character_skill_level(SKILL_HACKING)
	var/check = person.mind.get_character_skill_check_value(SKILL_HACKING, apply_body_penalty = FALSE)
	TEST_ASSERT(program.apply_primary_effect(null, imprint, 2, FALSE, FALSE), "Friendly skill buff failed on a protected imprint.")
	TEST_ASSERT_EQUAL(person.get_cyber_hacking_skill(), learned + 2, "ICE ignores the temporary skill.")
	TEST_ASSERT_EQUAL(person.mind.get_character_skill_level(SKILL_HACKING), learned, "Learned level changed.")
	TEST_ASSERT_EQUAL(person.mind.get_character_skill_check_value(SKILL_HACKING, apply_body_penalty = FALSE), check + 20, "Skill bonus missing or counted twice.")
	TEST_ASSERT(!program.apply_primary_effect(null, imprint, -1, FALSE, FALSE), "Debuff bypassed ICE.")
	ice.apply_reserve_damage(ice.get_max_reserve())
	TEST_ASSERT(program.apply_primary_effect(null, imprint, -1, FALSE, FALSE), "Debuff did not reach breached imprint.")
	TEST_ASSERT_EQUAL(person.get_cyber_hacking_skill(), learned + 1, "Overlapping skill effects did not combine.")
	program.effect = CYBER_DEMON_EFFECT_ATTRIBUTE
	program.target_attribute = ATTRIBUTE_INTELLIGENCE
	person.mind.set_attribute_value(ATTRIBUTE_INTELLIGENCE, 6)
	var/base = person.mind.get_attribute_base_value(ATTRIBUTE_INTELLIGENCE)
	TEST_ASSERT(program.apply_primary_effect(null, imprint, 2, FALSE, FALSE), "Attribute boost did not reach body.")
	ice.expose_brain()
	TEST_ASSERT(program.apply_primary_effect(null, imprint, -1, FALSE, FALSE), "Attribute debuff failed.")
	TEST_ASSERT_EQUAL(person.get_attribute_value(ATTRIBUTE_INTELLIGENCE), base, "Exposed debuff did not cancel +2.")
	program.effect = CYBER_DEMON_EFFECT_BUFF
	program.affects_attribute = TRUE
	var/datum/cyberspace_demon/copied = program.copy()
	TEST_ASSERT(copied.affects_attribute && copied.target_attribute == ATTRIBUTE_INTELLIGENCE, "Stat choice lost in copy.")
	qdel(copied)
	TEST_ASSERT(program.apply_primary_effect(null, person, 20, TRUE, FALSE), "Combined buff rejected.")
	TEST_ASSERT_EQUAL(person.get_attribute_value(ATTRIBUTE_INTELLIGENCE), base + 2, "Combined buff affected the wrong stat.")
	TEST_ASSERT_EQUAL(person.mind.get_attribute_base_value(ATTRIBUTE_INTELLIGENCE), base, "Temporary change entered allocation.")
	program.effect = CYBER_DEMON_EFFECT_DEBUFF
	program.affects_attribute = FALSE
	TEST_ASSERT(!program.apply_primary_effect(null, run_loc_floor_bottom_left, 10, TRUE, FALSE), "Empty tile accepted a debuff.")
	var/list/shown = cyberpunk_skill_interface_demon_modifiers(person)
	TEST_ASSERT_EQUAL(length(shown), 5, "Skill screen lost an overlapping effect.")
	for(var/list/modifier as anything in shown)
		TEST_ASSERT(length(modifier["name"]) && modifier["seconds"] > 0, "Missing stat label or expiry.")
	var/heat_before = person.chromity_overheat
	TEST_ASSERT(program.apply_primary_effect(null, imprint, 10, FALSE, FALSE), "Combined debuff rejected.")
	TEST_ASSERT_EQUAL(person.mind.get_cyberdemon_skill_modifier(SKILL_HACKING), -1, "Exposed debuff did not subtract two skill points.")
	TEST_ASSERT_EQUAL(person.chromity_overheat - heat_before, 40, "Exposed debuff applied the wrong heat.")
	sleep(2.5 SECONDS)
	TEST_ASSERT(!length(cyberpunk_skill_interface_demon_modifiers(person)), "Expired effects still displayed.")
	TEST_ASSERT_EQUAL(person.get_cyber_hacking_skill(), learned, "Skill modifier did not expire.")
	TEST_ASSERT_EQUAL(person.get_attribute_value(ATTRIBUTE_INTELLIGENCE), base, "Attribute modifier did not expire.")

/datum/unit_test/cp13_demon_practice_disk/Run()
	var/mob/living/carbon/human/person = cp13_demon_subject()
	var/datum/cyberdemon_debug_compiler/compiler = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/cyberdemon_disk/disk = allocate(__IMPLIED_TYPE__)
	var/initial_data = person.mind.cyber_net_data
	var/list/params = list("target" = "terminal", "name" = "Roundtrip", "effect" = CYBER_DEMON_EFFECT_SKILL, "power" = -2, "target_skill" = "[SKILL_HACKING]", "duration" = 5)
	TEST_ASSERT(compiler.compile_practice(params) && compiler.last_build, "Dry run failed.")
	params["target"] = "disk"
	TEST_ASSERT(!compiler.compile_practice(params), "Write succeeded without a disk.")
	TEST_ASSERT(person.put_in_active_hand(disk), "Could not hold the test disk.")
	var/list/data = compiler.ui_data(person)
	params["disk_ref"] = data["disk"]["ref"]
	params["mode"] = "both"
	params["physical_profile"] = list("power" = 1, "target_skill" = "[SKILL_HACKING]", "duration" = 5)
	TEST_ASSERT(compiler.compile_practice(params), "Could not write a real demon payload.")
	TEST_ASSERT_EQUAL(length(disk.data_payloads), 1, "The disk must own one real payload.")
	disk.demons.Cut()
	var/datum/cyberdemon_debug_compiler/reader = allocate(__IMPLIED_TYPE__, person)
	data = reader.ui_data(person)
	var/list/program = data["disk"]["demons"][1]
	TEST_ASSERT(program["name"] == "Roundtrip" && program["power"] == -2, "Fresh compiler could not read the recorded profile.")
	TEST_ASSERT(program["mode"] == "both" && program["physical_profile"]["power"] == 1, "The physical profile did not survive the disk round trip.")
	TEST_ASSERT_EQUAL(person.mind.cyber_net_data, initial_data, "Practice consumed net data.")
	TEST_ASSERT_EQUAL(length(disk.demons), 1, "Program could not be rebuilt from payloads.")
	disk.memory_capacity = disk.get_used_memory()
	TEST_ASSERT(!compiler.compile_practice(params) && length(disk.data_payloads) == 1, "Writing to a full disk changed its contents.")
	person.dropItemToGround(disk)
	var/obj/item/cyberdemon_disk/replacement = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(person.put_in_active_hand(replacement), "Could not swap disks.")
	TEST_ASSERT(!compiler.compile_practice(params) && !length(replacement.data_payloads), "A stale request wrote to a replacement disk.")

/datum/unit_test/cp13_demon_compiler/Run()
	var/list/params = list("effect" = CYBER_DEMON_EFFECT_SKILL, "power" = -2, "target_skill" = "[SKILL_HACKING]", "duration" = 5, "frequency" = 8, "cast_time" = 0, "stamina_cost" = 0, "specials" = list(CYBER_DEMON_SPECIAL_MASS))
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT(program && program.target_skill == SKILL_HACKING && program.effect_power == -2, "Signed skill choice lost.")
	TEST_ASSERT_EQUAL(program.effect_frequency, 1, "Inapplicable frequency charged.")
	TEST_ASSERT(!program.stamina_cost && !program.cast_time, "Zero preparation or stamina replaced.")
	qdel(program)
	params["duration"] = 0
	TEST_ASSERT(!create_custom_cyberdemon_from_params(params), "Zero duration stat accepted.")
	params["effect"] = CYBER_DEMON_EFFECT_BLOCK_DEMONS
	params["power"] = 90
	TEST_ASSERT(!create_custom_cyberdemon_from_params(params), "Duration bypass accepted.")
	params["effect"] = CYBER_DEMON_EFFECT_PLANT_MEMORY
	TEST_ASSERT(!create_custom_cyberdemon_from_params(params), "Mass memory editor accepted.")
	params["effect"] = CYBER_DEMON_EFFECT_MOVEMENT
	params["specials"] = list(CYBER_DEMON_SPECIAL_REPEAT)
	TEST_ASSERT(!create_custom_cyberdemon_from_params(params), "Delayed teleport allowed.")
	params["effect"] = CYBER_DEMON_EFFECT_DAMAGE
	params["specials"] = list(CYBER_DEMON_SPECIAL_EMP_LIGHT, CYBER_DEMON_SPECIAL_EMP_HEAVY)
	TEST_ASSERT(!create_custom_cyberdemon_from_params(params), "Two EMP intensities accepted.")
	var/obj/item/clothing/gloves/cyberdeck/advanced/deck = allocate(__IMPLIED_TYPE__)
	program = allocate(/datum/cyberspace_demon/custom)
	program.memory_cost = CYBER_DEMON_MAX_COMPILED_MEMORY + 1
	var/mob/living/person = cp13_demon_subject()
	TEST_ASSERT(!deck.store_demon(program, person), "Disk bypassed the size limit.")
	var/datum/cyberspace_demon/wall/wall = new
	TEST_ASSERT(deck.store_demon(wall, person), "Stock program failed to load.")
	TEST_ASSERT(delete_cyberdemon_from_list(deck.demons, 1, person, deck), "Stock copy trapped in deck.")

/datum/unit_test/cp13_demon_projection/Run()
	var/mob/living/carbon/human/runner = cp13_demon_subject()
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, runner)
	runner.cyberspace_session = link
	link.active = TRUE
	link.avatar = new(run_loc_floor_bottom_left)
	link.avatar.session = link
	link.avatar.body_ref = WEAKREF(runner)
	var/mob/eye/cyberspace_avatar/eye = link.avatar
	var/turf/destination = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/effect/cyberspace_wall_shell/barrier = allocate(__IMPLIED_TYPE__, destination)
	barrier.build_wall(100)
	var/datum/cyberspace_demon/blink/blink = allocate(__IMPLIED_TYPE__)
	eye.relaymove(runner, NORTH)
	TEST_ASSERT_EQUAL(get_turf(eye), run_loc_floor_bottom_left, "Avatar walked through a finished wall.")
	TEST_ASSERT(!blink.apply_primary_effect(runner, destination, 1, FALSE, FALSE), "Blink landed inside wall.")
	var/datum/cyberspace_demon/strike = allocate(__IMPLIED_TYPE__)
	strike.effect = CYBER_DEMON_EFFECT_DAMAGE
	TEST_ASSERT(strike.apply_primary_effect(runner, barrier, 5, FALSE, FALSE), "Nonlethal wall hit reported failure.")
	TEST_ASSERT_EQUAL(barrier.wall_data.integrity, 95, "Wrong wall damage.")
	barrier.wall_data.build_progress = 50
	eye.relaymove(runner, NORTH)
	TEST_ASSERT_EQUAL(get_turf(eye), destination, "Incomplete wall stopped movement.")
	TEST_ASSERT(eye.last_moved >= world.time + 5, "Wall slowdown lost.")
	eye.stun_from_cyberdemon(5 SECONDS)
	TEST_ASSERT(!blink.apply_primary_effect(runner, run_loc_floor_bottom_left, 1, FALSE, FALSE), "Stun allowed blink.")
	var/datum/weakref/old_link = WEAKREF(link)
	link.end_session(FALSE)
	TEST_ASSERT(!blink.activate_deployment(WEAKREF(runner), WEAKREF(destination), 1, FALSE, old_link), "Disconnected blink activated.")
	TEST_ASSERT(!blink.apply_repeat_effect(WEAKREF(runner), WEAKREF(destination), 1, FALSE, 1), "Movement repeated after disconnect.")
	TEST_ASSERT_EQUAL(get_turf(runner), run_loc_floor_bottom_left, "Blink moved the physical body.")

/datum/unit_test/cp13_demon_secondary/Run()
	var/mob/living/carbon/human/person = cp13_demon_subject()
	var/mob/living/carbon/human/runner = cp13_demon_subject()
	var/obj/effect/cyberspace_imprint_shell/imprint = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, person)
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, person)
	person.cyberspace_session = link
	link.active = TRUE
	link.avatar = new(run_loc_floor_bottom_left)
	link.avatar.session = link
	link.avatar.body_ref = WEAKREF(person)
	link.avatar.update_avatar_shell()
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_SKILL
	program.target_skill = SKILL_HACKING
	program.duration = 4 SECONDS
	TEST_ASSERT(program.can_apply_secondary_effect(runner, link.avatar.avatar_shell, list(runner), 1, FALSE), "Avatar shell excluded.")
	TEST_ASSERT(!program.can_apply_secondary_effect(runner, link.avatar, list(person), 1, FALSE), "Duplicate avatar accepted.")
	TEST_ASSERT(program.apply_mass_effect(runner, run_loc_floor_bottom_left, 1, FALSE), "Mass failed on projections.")
	TEST_ASSERT_EQUAL(person.mind.get_cyberdemon_skill_modifier(SKILL_HACKING), 1, "Duplicate mass application.")
	TEST_ASSERT(!program.can_apply_secondary_effect(runner, imprint, list(runner), -1, FALSE), "ICE bypassed on secondary.")
	program.effect = CYBER_DEMON_EFFECT_MOVE_SPEED
	TEST_ASSERT(program.can_apply_secondary_effect(runner, link.avatar, list(runner), 5, FALSE), "Missing movement secondary.")
	program.effect = CYBER_DEMON_EFFECT_PROTECTION
	TEST_ASSERT(!program.can_apply_secondary_effect(runner, link.avatar, list(runner), -1, FALSE), "Reserve targeted avatar.")
	program.effect = CYBER_DEMON_EFFECT_EMP
	TEST_ASSERT(!program.can_target(runner, run_loc_floor_bottom_left, 1, TRUE), "Empty tile accepted EMP.")
	program.effect = CYBER_DEMON_EFFECT_BURN
	TEST_ASSERT_EQUAL(program.periodic_hit_count(5 SECONDS), 5, "1 Hz is not periodic.")
	program.effect_frequency = 6
	TEST_ASSERT_EQUAL(program.periodic_hit_count(5 SECONDS), 30, "6 Hz count.")
	TEST_ASSERT_EQUAL(program.periodic_hit_count(60 SECONDS), CYBER_DEMON_MAX_PERIODIC_TICKS, "Pulse limit ignored.")
	var/alpha_before = link.avatar.alpha
	program.apply_visibility_alpha(link.avatar, CYBER_DEMON_CLOAK_ALPHA, 1 SECONDS)
	TEST_ASSERT_EQUAL(link.avatar.avatar_shell.alpha, CYBER_DEMON_CLOAK_ALPHA, "Stationary shell still visible.")
	program.apply_visibility_alpha(link.avatar, CYBER_DEMON_VANISH_ALPHA, 2 SECONDS)
	sleep(1.3 SECONDS)
	TEST_ASSERT_EQUAL(link.avatar.avatar_shell.alpha, 0, "Vanish removed early.")
	sleep(1 SECONDS)
	TEST_ASSERT_EQUAL(link.avatar.avatar_shell.alpha, alpha_before, "Stale cloak restored.")

/datum/unit_test/cp13_demon_matrix/Run()
	var/list/effects = get_cyberdemon_effect_choices()
	var/list/modifiers = get_cyberdemon_special_choices()
	var/list/params = list("power" = 2, "duration" = 2, "cast_time" = 12, "target_skill" = "[SKILL_HACKING]", "target_attribute" = ATTRIBUTE_INTELLIGENCE)
	var/list/variants = list(list())
	for(var/first in 1 to length(modifiers))
		var/primary = modifiers[modifiers[first]]
		variants += list(list(primary))
		for(var/second in (first + 1) to length(modifiers))
			variants += list(list(primary, modifiers[modifiers[second]]))
	for(var/label in effects)
		var/effect_id = effects[label]
		params["effect"] = effect_id
		var/list/rules = cyberdemon_design_rules(effect_id)
		for(var/list/variant as anything in variants)
			params["specials"] = variant
			var/valid = !length(variant - rules["allowed"]) && !cyberdemon_conflicting_specials(variant)
			var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params)
			TEST_ASSERT_EQUAL(!!program, valid, "Unexpected modifier acceptance for [label] ([jointext(variant, ", ")]).")
			if(!program)
				continue
			TEST_ASSERT_EQUAL(program.effect, effect_id, "Effect changed at compile time.")
			TEST_ASSERT(program.net_data_cost >= 1 && program.memory_cost >= rules["base_memory"], "Missing tariff for [label].")
			if(!length(variant))
				TEST_ASSERT(program.memory_cost <= CYBER_DECK_DEFAULT_MEMORY, "[label] cannot fit a standard deck at baseline.")
			var/list/alternate = params.Copy()
			alternate["mode"] = "physical"
			var/datum/cyberspace_demon/physical = create_custom_cyberdemon_from_params(alternate)
			TEST_ASSERT(physical && !physical.profile_for(FALSE), "Invalid standalone physical profile for [label].")
			alternate["physical_profile"] = params
			alternate["mode"] = "both"
			var/datum/cyberspace_demon/dual = create_custom_cyberdemon_from_params(alternate)
			TEST_ASSERT(dual?.physical_profile, "Missing dual profile for [label].")
			TEST_ASSERT_EQUAL(dual.memory_cost, max(program.memory_cost, physical.memory_cost) + 1, "Dual memory for [label].")
			TEST_ASSERT_EQUAL(dual.net_data_cost, CEILING(max(program.net_data_cost, physical.net_data_cost) * 1.25, 1), "Dual price for [label].")
			qdel(physical)
			qdel(dual)
			TEST_ASSERT_EQUAL(length(program.special_effects), length(variant), "Modifier lost.")
			TEST_ASSERT_EQUAL(program.cooldown, rules["cooldown"] SECONDS, "Cooldown changed at compile time.")
			qdel(program)
	var/list/catalog = get_cyberdemon_catalog()
	for(var/label in catalog)
		var/program_type = catalog[label]
		var/datum/cyberspace_demon/stock = new program_type()
		if(stock.effect != CYBER_DEMON_EFFECT_PREBUILT)
			var/list/rules = cyberdemon_design_rules(stock.effect)
			TEST_ASSERT_EQUAL(stock.cooldown, rules["cooldown"] SECONDS, "Cooldown bypass when editing [label].")
		qdel(stock)

/datum/unit_test/cp13_demon_neural_shard/Run()
	var/mob/living/carbon/human/runner = cp13_demon_subject()
	var/mob/living/carbon/human/other = cp13_demon_subject()
	var/obj/item/organ/cyberimp/brain/neural_interface/port = runner.get_neural_interface()
	var/obj/item/cyberdemon_disk/shard = allocate(__IMPLIED_TYPE__)
	var/obj/item/cyberdemon_disk/spare = allocate(__IMPLIED_TYPE__)
	var/obj/item/skillchip/wine_taster/skill = allocate(__IMPLIED_TYPE__)
	var/list/request = list("ref" = REF(shard))
	TEST_ASSERT(shard.store_memory_archive_entry("note:test", list("kind" = "note", "value" = "Test note"), runner), "Missing note.")
	TEST_ASSERT(runner.put_in_active_hand(shard) && cyberpunk_skill_interface_ui_act("install_skillchip", list(), runner), "Could not install a shard through the character window.")
	TEST_ASSERT(port.get_memory_shard() == shard && !runner.get_active_held_item() && runner.get_cyberpunk_memory_disk() == shard, "Neural port failed to take the shard.")
	TEST_ASSERT(("Test note" in runner.mind.cyberpunk_memory_notes) && !shard.is_connected_to_memory(other), "Wrong memory owner.")
	var/list/data = cyberpunk_skill_interface_ui_data(runner)
	TEST_ASSERT(data["chipCapacity"] == 4 && length(data["neuralChips"]) == 1 && data["neuralChips"][1]["selected"], "Missing shared slots.")
	TEST_ASSERT(runner.put_in_active_hand(spare), "Cannot hold the spare shard.")
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("remove_skillchip", list("ref" = REF(spare)), runner), "Stale request ejected a different disk.")
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("remove_skillchip", request, other), "Different user ejected a disk.")
	var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/os = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(os.Insert(runner), "Could not install network OS.")
	TEST_ASSERT(find_accessible_cyberdemon_disk(runner, os.internal_deck) == shard && os.internal_deck.ui_data(runner)["disk"]["memory_writer"], "Deck must use the installed shard before a handheld disk.")
	runner.dropItemToGround(spare)
	TEST_ASSERT(runner.put_in_active_hand(skill) && cyberpunk_skill_interface_ui_act("install_skillchip", list(), runner), "Skillchip failed with a shard in the port.")
	var/obj/item/organ/brain/brain = runner.get_organ_slot(ORGAN_SLOT_BRAIN)
	TEST_ASSERT((skill in brain.skillchips) && port.get_memory_shard() == shard, "Skillchip displaced the shard.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("remove_skillchip", request, runner), "Ejection failed.")
	TEST_ASSERT((shard in runner.held_items) && (skill in brain.skillchips) && !runner.get_cyberpunk_memory_disk(), "Ejection retained access or removed the skillchip.")
	TEST_ASSERT(port.install_neural_chip(runner) && length(runner.mind.cyberpunk_memory_notes) == 1, "Reinsertion duplicated data.")
	var/obj/item/cyberdemon_disk/third = allocate(__IMPLIED_TYPE__)
	var/obj/item/cyberdemon_disk/extra = allocate(__IMPLIED_TYPE__)
	for(var/obj/item/cyberdemon_disk/disk in list(spare, third))
		TEST_ASSERT(runner.put_in_active_hand(disk) && port.install_neural_chip(runner), "Cannot install three shards with one skillchip.")
	TEST_ASSERT(brain.get_used_skillchip_slots() == 4 && brain.get_max_skillchip_slots() == 4 && port.get_memory_shard() == third, "Wrong capacity or active shard.")
	TEST_ASSERT(runner.put_in_active_hand(extra) && !port.install_neural_chip(runner) && runner.get_active_held_item() == extra, "Fifth chip was not rejected cleanly.")
	runner.dropItemToGround(extra)
	var/obj/item/skillchip/bonsai/bonsai = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(bonsai.has_mob_incompatibility(runner) && runner.implant_skillchip(bonsai), "Station bypassed the slot limit.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("select_shard", request, runner) && port.get_memory_shard() == shard, "Could not switch active shard.")
	TEST_ASSERT(os.internal_deck.ui_data(runner)["disk"]["ref"] == REF(shard), "Compiler ignored selected shard.")
	TEST_ASSERT(!handle_cyberdemon_storage_action("delete_disk_keys", list("disk_ref" = REF(third)), runner, os.internal_deck, shard), "Stale disk action accepted.")
	TEST_ASSERT(port.eject_neural_chip(runner, REF(spare)) && port.get_memory_shard() == shard, "Ejecting another shard disturbed the selection.")
	runner.dropItemToGround(spare)
	TEST_ASSERT(port.eject_neural_chip(runner, REF(third)), "Could not reclaim third slot.")
	runner.dropItemToGround(third)
	var/obj/item/skillchip/light_remover/light = allocate(__IMPLIED_TYPE__)
	for(var/obj/item/skillchip/chip in list(bonsai, light))
		TEST_ASSERT(runner.put_in_active_hand(chip) && port.install_neural_chip(runner), "Cannot install three skillchips with one shard.")
	TEST_ASSERT(length(brain.skillchips) == 3 && brain.get_used_skillchip_slots() == 4 && port.get_memory_shard() == shard, "Mixed slot accounting failed.")
	TEST_ASSERT(port.eject_neural_chip(runner, REF(bonsai)) && (bonsai in runner.held_items) && brain.get_used_skillchip_slots() == 3, "Wrong skillchip ejected.")
	runner.dropItemToGround(bonsai)
	TEST_ASSERT(runner.put_in_active_hand(spare) && port.install_neural_chip(runner), "Reusing a slot failed.")
	port.Remove(runner)
	TEST_ASSERT(isturf(shard.loc) && isturf(spare.loc) && !shard.is_connected_to_memory(runner), "Removed implant trapped a shard.")

/datum/unit_test/cp13_demon_implanted_deck/Run()
	var/mob/living/carbon/human/runner = cp13_demon_subject()
	var/mob/living/carbon/human/other = cp13_demon_subject()
	var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2/network_os = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(network_os.Insert(runner), "Could not install the network OS.")
	TEST_ASSERT(!length(network_os.actions) && !network_os.can_skill_interface_toggle(), "The network OS must not grant a duplicate HUD action.")
	var/obj/item/clothing/gloves/cyberdeck/implanted = runner.get_cyberpunk_memory_deck()
	TEST_ASSERT(implanted && implanted.loc == runner, "Implanted deck is not in the wearer's inventory.")
	var/obj/item/clothing/gloves/cyberdeck/manual = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(runner.put_in_active_hand(manual), "Could not equip a second deck.")
	var/obj/item/cyberdemon_disk/disk = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(runner.put_in_inactive_hand(disk), "Could not hold the disk.")
	var/list/request = list("ref" = REF(network_os))
	var/list/implants = cyberpunk_skill_interface_build_implants(runner)
	var/deck_listed = FALSE
	for(var/list/implant as anything in implants)
		if(implant["slot"] == ORGAN_SLOT_NETWORK_OS)
			deck_listed = implant["ref"] == request["ref"] && implant["canOpenDeck"]
	TEST_ASSERT(deck_listed, "The character window lost the installed deck.")
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("open_cyberdeck", request, other), "Another character opened the deck.")
	TEST_ASSERT(cyberpunk_skill_interface_ui_act("open_cyberdeck", request, runner), "Character window could not open the implanted deck.")
	var/list/settings = list("mode" = "physical", "effect" = CYBER_DEMON_EFFECT_SKILL, "power" = 1, "target_skill" = "[SKILL_HACKING]", "duration" = 5, "cast_time" = 0, "activation_delay" = 0, "specials" = list(CYBER_DEMON_SPECIAL_STEALTH))
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(settings, runner)
	TEST_ASSERT(program && disk.store_demon(program, runner), "Could not prepare disk.")
	var/list/data = implanted.ui_data(runner)
	TEST_ASSERT(data["deck"]["memory_capacity"] == 9 && length(data["disk"]["demons"]) == 1, "Wrong deck or disk in compiler.")
	TEST_ASSERT(handle_cyberdemon_storage_action("load_from_disk", list("index" = 1, "disk_ref" = REF(disk)), runner, implanted, disk), "Could not import from disk.")
	TEST_ASSERT(length(implanted.demons) == 1 && !length(manual.demons) && length(disk.demons) == 1, "Wrong storage changed on import.")
	TEST_ASSERT(manual.store_demon(program.copy(), runner), "External deck unavailable.")
	runner.set_cp13_sleight_mode(CP13_SLEIGHT_SEARCH)
	TEST_ASSERT(manual.select_demon(manual.demons[1], runner), "External selection failed.")
	TEST_ASSERT(!runner.cp13_sleight_mode, "Selected demon still shares middle mouse with search.")
	runner.set_cp13_sleight_mode(CP13_SLEIGHT_STEAL)
	TEST_ASSERT(!manual.selected_demon, "Theft left the external deck armed.")
	var/datum/action/cooldown/cyberdemon/shortcut = implanted.demon_actions[1]
	TEST_ASSERT(shortcut.owner == runner && shortcut.Activate(null), "Missing implanted action.")
	TEST_ASSERT(!runner.cp13_sleight_mode && !manual.selected_demon && implanted.selected_demon == implanted.demons[1], "More than one middle mouse handler was armed.")
	runner.energy_pool = 100
	var/base_skill = runner.get_cyber_hacking_skill()
	SEND_SIGNAL(runner, COMSIG_MOB_MIDDLEMOUSEDOWNON, runner, "")
	TEST_ASSERT(implanted.ready_demon && !manual.ready_demon, "Middle mouse prepared the wrong program.")
	SEND_SIGNAL(runner, COMSIG_MOB_MIDDLEMOUSEUPON, runner, "")
	TEST_ASSERT(runner.get_cyber_hacking_skill() == base_skill + 1 && runner.energy_pool < 100, "The implant did not deploy or draw energy.")
	runner.cyberdemon_block_implants(5 SECONDS)
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("open_cyberdeck", request, runner), "Suppressed deck opened.")
	runner.cyberdemon_block_implants_until = 0
	network_os.cp13_signal_mode = "block"
	TEST_ASSERT(!implanted.can_run_demons(runner), "Blocked OS ran a demon.")
	network_os.cp13_signal_mode = "off"
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("open_cyberdeck", request, runner), "Powered down deck opened.")
	network_os.cp13_signal_mode = null
	network_os.Remove(runner)
	TEST_ASSERT(!implanted.selected_demon && !length(implanted.demon_actions), "Removal left a selection or HUD action behind.")
	TEST_ASSERT(!cyberpunk_skill_interface_ui_act("open_cyberdeck", request, runner), "Stale window opened a removed implant.")

/datum/unit_test/cp13_demon_preparation/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/item/clothing/gloves/cyberdeck/advanced/deck = allocate(__IMPLIED_TYPE__)
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_SKILL
	program.target_skill = SKILL_HACKING
	program.duration = 1 SECONDS
	program.cast_time = 0
	program.effect_power = 1
	program.activation_delay = 0
	program.special_effects = list(CYBER_DEMON_SPECIAL_STEALTH)
	TEST_ASSERT(deck.store_demon(program, runner), "Could not load a skill demon.")
	runner.cyberdemon_next_power_multiplier = 2
	runner.cyberdemon_next_prepare_multiplier = 0.5
	var/list/pending = runner.cyberdemon_pending_bonuses()
	TEST_ASSERT(deck.prepare_selected_demon(runner, program), "Preparation refused.")
	deck.clear_prepared_demon()
	TEST_ASSERT_EQUAL(runner.cyberdemon_next_power_multiplier, 2, "Cancelled prep spent next power.")
	TEST_ASSERT(!program.apply(runner, run_loc_floor_bottom_left, deck), "Invalid target accepted.")
	TEST_ASSERT_EQUAL(runner.cyberdemon_next_prepare_multiplier, 0.5, "Invalid target spent next prep.")
	TEST_ASSERT(program.apply(runner, runner, deck), "Legal cast failed.")
	TEST_ASSERT(!runner.cyberdemon_pending_bonuses(), "Spent bonuses still available.")
	TEST_ASSERT(!program.release_prepared(runner, runner, deck, 2, TRUE, bonuses = pending), "Second deck reused a bonus.")

/datum/unit_test/cp13_demon_timers/Run()
	var/mob/living/person = cp13_demon_subject()
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	for(var/status in list(CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE, CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED))
		program.effect = status
		program.duration = 1 SECONDS
		TEST_ASSERT(program.apply_primary_effect(null, person, 5, TRUE, FALSE), "First [status] failed.")
		program.duration = 3 SECONDS
		TEST_ASSERT(program.apply_primary_effect(null, person, 10, TRUE, FALSE), "Second [status] failed.")
	sleep(1.5 SECONDS)
	TEST_ASSERT(HAS_TRAIT(person, TRAIT_DEAF) && HAS_TRAIT(person, TRAIT_MUTE), "Earlier timer ended a newer status.")
	TEST_ASSERT(person.has_movespeed_modifier(/datum/movespeed_modifier/cyberdemon), "Movement effect ended early.")
	TEST_ASSERT(person.has_actionspeed_modifier(/datum/actionspeed_modifier/cyberdemon), "Action effect ended early.")
	sleep(2 SECONDS)
	TEST_ASSERT(!HAS_TRAIT(person, TRAIT_DEAF) && !HAS_TRAIT(person, TRAIT_MUTE), "Statuses stuck.")
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/cyberdemon), "Movement modifier stuck.")
	TEST_ASSERT(!person.has_actionspeed_modifier(/datum/actionspeed_modifier/cyberdemon), "Action modifier stuck.")

/datum/unit_test/cp13_demon_shield/Run()
	var/mob/living/carbon/human/person = cp13_demon_subject()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/shield = allocate(__IMPLIED_TYPE__)
	shield.Insert(person, special = TRUE)
	person.energy_pool = 100
	var/obj/effect/cyberspace_imprint_shell/imprint = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, person)
	var/datum/cyber_ice/ice = person.get_neural_interface().get_ice()
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_BLOCK_DEMONS
	program.duration = 2 SECONDS
	TEST_ASSERT(!program.apply_secondary_hit(runner, imprint, 0, FALSE), "Intact ICE did not block a secondary hit.")
	TEST_ASSERT(COOLDOWN_FINISHED(shield, shield_recharge), "Intact ICE spent the shield.")
	ice.apply_reserve_damage(ice.get_max_reserve())
	TEST_ASSERT(!program.apply_secondary_hit(runner, imprint, 0, FALSE), "Secondary hit bypassed Self-ICE.")
	TEST_ASSERT(!COOLDOWN_FINISHED(shield, shield_recharge) && !person.cyberdemon_demons_blocked(), "Shield failed to intercept.")
	TEST_ASSERT(program.apply_secondary_hit(runner, imprint, 0, FALSE) && person.cyberdemon_demons_blocked(), "Recharging shield intercepted a second hit.")

/datum/unit_test/cp13_demon_pulses/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	var/obj/effect/cyberspace_object_trace/trace = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, server, node)
	var/datum/cyber_ice/device_ice = node.get_object_ice(server)
	var/device_reserve = device_ice.current_reserve
	var/node_reserve = node.get_ice().current_reserve
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_BURN
	program.duration = 3 SECONDS
	program.effect_frequency = 1
	TEST_ASSERT(program.apply_secondary_hit(runner, trace, 2, FALSE), "Device refused a periodic hit.")
	TEST_ASSERT_EQUAL(device_ice.current_reserve, device_reserve - 2, "Wrong initial pulse.")
	sleep(2.5 SECONDS)
	TEST_ASSERT_EQUAL(device_ice.current_reserve, device_reserve - 6, "Expected exactly three 1 Hz pulses.")
	TEST_ASSERT_EQUAL(node.get_ice().current_reserve, node_reserve, "Pulses damaged the entire node.")

/datum/unit_test/cp13_demon_prices/Run()
	var/list/params = list("cast_time" = 2, "stamina_cost" = 10, "power" = 1, "duration" = 5, "target_skill" = "[SKILL_HACKING]", "effect" = CYBER_DEMON_EFFECT_SKILL)
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 20, "Single skill point priced incorrectly.")
	qdel(program)
	params["power"] = -6
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 34, "Large debuff priced incorrectly.")
	qdel(program)
	params["effect"] = CYBER_DEMON_EFFECT_BURN
	params["power"] = 10
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 17, "Unexpected cost for five hits.")
	qdel(program)
	params["frequency"] = 10
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 41, "Fifty hits should cost more than five.")
	TEST_ASSERT_EQUAL(program.memory_cost, 7, "Wrong footprint for fifty hits.")
	qdel(program)
	params["cast_time"] = 60
	params["activation_delay"] = 120
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 25, "Waiting saved more than forty percent.")
	TEST_ASSERT_EQUAL(program.memory_cost, 7, "Delayed deployment compressed memory.")
	qdel(program)
	params["cast_time"] = 2
	params["activation_delay"] = 0
	params["effect"] = CYBER_DEMON_EFFECT_WALL
	params["power"] = 100
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.memory_cost, 6, "Full wall priced as 100 damage.")
	qdel(program)
	params["effect"] = CYBER_DEMON_EFFECT_ERASE_MEMORY
	params["physical_range"] = 20
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 100, "Network-only editor charged for physical range or power.")
	qdel(program)
	params["effect"] = CYBER_DEMON_EFFECT_EMP
	params["mode"] = "physical"
	params["physical_range"] = 6
	params["specials"] = list(CYBER_DEMON_SPECIAL_MASS, CYBER_DEMON_SPECIAL_STEALTH)
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 141, "Modifier multipliers must be applied together.")
	TEST_ASSERT_EQUAL(program.memory_cost, 6, "Modifier memory costs must add.")
	qdel(program)
	params["specials"] = list(CYBER_DEMON_SPECIAL_STEALTH, CYBER_DEMON_SPECIAL_MASS)
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT_EQUAL(program.net_data_cost, 141, "Selection order changed price.")
	qdel(program)
	params["network_range"] = 30
	params["stamina_cost"] = 0
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT(program.net_data_cost > 141 && program.memory_cost > 6, "Extra range and zero stamina had no cost.")
	qdel(program)

/datum/unit_test/cp13_demon_installer/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/item/cyberdemon_disk/veil/reward = create_veil_reward_from_key("COMPILER", CYBERSPACE_VEIL_DATA_VAULT_MAX_LEVEL, run_loc_floor_bottom_left, runner)
	TEST_ASSERT((locate(/datum/computer_file/program/demon_compiler) in reward.stored_files) && length(reward.demons), "Veil shard lost installer or demons.")
	qdel(reward)
	var/obj/item/disk/computer/advanced/demon_compiler/installer = allocate(__IMPLIED_TYPE__)
	var/product
	if(cyberpunk_reorganized_corporations())
		var/datum/cyberpunk_corporation/benn = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
		var/list/original = benn.unlocked_technologies
		benn.unlocked_technologies = list("cp13_deck" = TRUE)
		var/early_listing = cyberpunk_external_trade_product(lowertext(installer.name), runner)
		benn.unlocked_technologies["cp13_cyber"] = TRUE
		product = cyberpunk_external_trade_product(lowertext(installer.name), runner)
		benn.unlocked_technologies = original
		TEST_ASSERT(!early_listing, "A T1 deck unlock must not supply the T2 compiler.")
	else
		product = cyberpunk_external_trade_product(lowertext(installer.name), runner)
	TEST_ASSERT(product == installer.type && cyberpunk_external_trade_product_price(product) == 5000, "Wrong market listing or price.")
	var/datum/computer_file/program/demon_compiler/source = locate() in installer.stored_files
	TEST_ASSERT(source && !(source.program_flags & (PROGRAM_ON_NTNET_STORE | PROGRAM_ON_SYNDINET_STORE)), "Compiler missing or freely downloadable.")
	var/obj/item/modular_computer/pda/pda = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(source.size > pda.max_capacity, "Compiler fits a standard PDA.")
	pda.max_capacity = 512
	TEST_ASSERT(!pda.can_store_file(source, runner) && !source.is_supported_by_hardware(pda.hardware_flag), "Upgraded PDA accepted the compiler.")
	var/obj/item/modular_computer/laptop/laptop = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(runner.put_in_active_hand(installer) && laptop.computer_disk_act(runner, installer) == ITEM_INTERACT_SUCCESS, "Could not insert installer.")
	TEST_ASSERT(laptop.desktop_file_action("PC_disk_copy_in", list("id" = source.uid, "disk" = REF(installer)), runner), "Installer failed on laptop.")
	var/datum/computer_file/program/demon_compiler/app = locate() in laptop.stored_files
	TEST_ASSERT(app && app != source && !app.is_running(), "Invalid installed compiler state.")
	laptop.enabled = TRUE
	laptop.screen_on = TRUE
	TEST_ASSERT(laptop.open_program(runner, app, open_ui = FALSE) && app.is_running(), "Laptop could not start compiler.")
	TEST_ASSERT(!app.get_shard(), "Ordinary installation disk treated as a neural shard.")
	app.kill_program()
	var/obj/item/cyberdemon_disk/shard = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(runner.put_in_active_hand(shard) && laptop.computer_disk_act(runner, shard) == ITEM_INTERACT_SUCCESS, "Laptop refused a shard.")
	TEST_ASSERT(laptop.desktop_file_action("PC_disk_copy_out", list("id" = app.uid, "disk" = REF(shard)), runner), "Cannot copy the application onto a shard.")
	var/datum/computer_file/program/demon_compiler/portable = locate() in shard.stored_files
	TEST_ASSERT(portable && !shard.is_blank_cyberpunk_research_disk(), "Shard installation files were lost.")
	TEST_ASSERT(laptop.remove_file(app), "Could not remove compiler.")
	TEST_ASSERT(laptop.desktop_file_action("PC_disk_copy_in", list("id" = portable.uid, "disk" = REF(shard)), runner), "Unable to reinstall from shard.")

/datum/unit_test/cp13_demon_payments/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/item/clothing/gloves/cyberdeck/advanced/deck = allocate(__IMPLIED_TYPE__)
	var/obj/item/cyberdemon_disk/disk = allocate(__IMPLIED_TYPE__)
	var/obj/machinery/cyberdemon_terminal/station = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	station.set_machine_stat(0)
	var/obj/item/modular_computer/host = station.cpu
	var/datum/computer_file/program/demon_compiler/terminal = locate() in host.stored_files
	TEST_ASSERT(terminal, "Workshop did not ship with the compiler.")
	host.enabled = TRUE
	TEST_ASSERT(host.open_program(runner, terminal, open_ui = FALSE), "Could not launch the installed compiler.")
	TEST_ASSERT(runner.put_in_active_hand(disk) && station.item_interaction(runner, disk, list()) == ITEM_INTERACT_SUCCESS, "Station rejected the shard.")
	TEST_ASSERT(terminal.get_shard() == disk && disk.loc == host, "Compiler lost its physical shard.")
	var/list/params = list("effect" = CYBER_DEMON_EFFECT_EMP, "mode" = "physical", "cast_time" = 2, "net_data_cost" = 0, "memory" = 1, "compile_discount" = 100)
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params, runner)
	TEST_ASSERT(program, "An EMP must compile without a target skill or attribute.")
	TEST_ASSERT_EQUAL(program.physical_range, 6, "EMP lost its physical range.")
	TEST_ASSERT_EQUAL(program.compile_price(runner), 45, "Client price override accepted.")
	runner.mind.cyber_net_data = 9
	TEST_ASSERT(!terminal.store_compiled_demon(program, runner, disk), "Disk bypassed balance check.")
	TEST_ASSERT(!terminal.store_compiled_demon(program, runner), "Terminal bypassed balance check.")
	TEST_ASSERT_EQUAL(runner.mind.cyber_net_data, 9, "Rejected order debited.")
	runner.mind.grant_character_giga_perk(ATTRIBUTE_INTELLIGENCE)
	runner.mind.add_cyberdemon_skill_modifier(SKILL_HACKING, 1, 10 SECONDS)
	TEST_ASSERT_EQUAL(program.compile_price(runner), 40, "Botanist bonus not applied.")
	runner.mind.cyber_net_data = 80
	params["target"] = "deck"
	params["disk_ref"] = REF(disk)
	TEST_ASSERT(!terminal.handle_action("compile_custom", params, runner), "Compiled straight to a deck.")
	params["target"] = "terminal"
	TEST_ASSERT(terminal.handle_action("compile_custom", params, runner), "Could not compile on terminal.")
	TEST_ASSERT_EQUAL(runner.mind.cyber_net_data, 40, "Wrong terminal debit.")
	params["target"] = "disk"
	TEST_ASSERT(!terminal.handle_action("compile_custom", params, runner), "Writing to disk bypassed the cooldown.")
	var/list/request = list("index" = 1, "disk_ref" = REF(disk))
	TEST_ASSERT(terminal.handle_action("copy_terminal_disk", request, runner), "Could not copy to an inserted shard.")
	TEST_ASSERT_EQUAL(runner.mind.cyber_net_data, 40, "Copy charged twice.")
	host.click_ctrl_shift(runner)
	TEST_ASSERT(!terminal.get_shard() && disk.loc == runner, "Shard stayed in the station.")
	TEST_ASSERT(!terminal.handle_action("copy_terminal_disk", request, runner), "Station wrote to a held shard.")
	TEST_ASSERT(runner.put_in_hands(deck) && deck.insert_demon_disk(disk, runner), "Handheld deck refused the shard.")
	TEST_ASSERT(deck.ui_data(runner)["disk"]["ref"] == REF(disk), "Wrong shard in deck library.")
	TEST_ASSERT(!handle_cyberdemon_storage_action("compile_custom", params, runner, deck, disk), "Deck compiled to disk.")
	TEST_ASSERT(!handle_cyberdemon_storage_action("compile_custom", params, runner, null, disk), "Loose shard compiled to itself.")
	TEST_ASSERT(handle_cyberdemon_storage_action("load_from_disk", request, runner, deck, disk), "Deck import failed.")
	TEST_ASSERT(length(deck.demons) == 1 && length(disk.demons) == 1, "Expected independent deck and disk copies.")
	TEST_ASSERT(deck.eject_demon_disk(runner) && disk.loc == runner, "Could not retrieve the shard.")
	TEST_ASSERT(host.computer_disk_act(runner, disk) == ITEM_INTERACT_SUCCESS, "Could not reinsert the shard.")
	TEST_ASSERT(!terminal.handle_action("load_from_terminal", request, runner), "Terminal bypassed shard import.")
	terminal.compile_cooldown_until = 0
	TEST_ASSERT(terminal.handle_action("compile_custom", params, runner), "Could not compile to an inserted shard.")
	TEST_ASSERT_EQUAL(runner.mind.cyber_net_data, 0, "Wrong write debit.")
	var/datum/cyberspace_demon/stored = deck.demons[1]
	TEST_ASSERT_EQUAL(stored.net_data_cost, 45, "Personal discount persisted in a copy.")
	program.net_data_cost = 1
	TEST_ASSERT_EQUAL(program.compile_price(runner), 1, "Botanist made a program free.")
	qdel(program)
	var/obj/item/clothing/gloves/cyberdeck/advanced/empty = allocate(__IMPLIED_TYPE__)
	params = list("effect" = CYBER_DEMON_EFFECT_BURN, "power" = 10, "duration" = 10, "frequency" = 10, "cast_time" = 2)
	program = create_custom_cyberdemon_from_params(params, runner)
	TEST_ASSERT(program, "A periodic burn must compile without a target skill or attribute.")
	TEST_ASSERT_EQUAL(program.memory_cost, 12, "High-end configuration changed.")
	runner.mind.cyber_net_data = 500
	terminal.compile_cooldown_until = 0
	TEST_ASSERT(!terminal.store_compiled_demon(program, runner, disk), "Full disk accepted a program.")
	TEST_ASSERT_EQUAL(runner.mind.cyber_net_data, 500, "Failed write charged the user.")
	var/obj/item/cyberdemon_disk/replacement = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(runner.put_in_hands(replacement) && host.computer_disk_act(runner, replacement) == ITEM_INTERACT_SUCCESS, "Disk swap failed.")
	TEST_ASSERT(!terminal.handle_action("copy_terminal_disk", request, runner), "Replaced disk accepted a stale copy.")
	TEST_ASSERT(terminal.store_compiled_demon(program, runner, replacement), "A fresh disk refused twelve units.")
	request["disk_ref"] = REF(replacement)
	TEST_ASSERT(handle_cyberdemon_storage_action("load_from_disk", request, runner, empty, replacement), "Advanced deck refused a twelve-unit program.")
	TEST_ASSERT_EQUAL(empty.get_free_memory(), 0, "High-end program left unexpected memory.")
	qdel(program)

/datum/unit_test/cp13_demon_modes/Run()
	var/list/physical = list("power" = 10, "duration" = 5, "frequency" = 1, "cast_time" = 2, "effect" = CYBER_DEMON_EFFECT_ERASE_MEMORY)
	var/list/params = list("effect" = CYBER_DEMON_EFFECT_BURN, "power" = 2, "cast_time" = 2, "mode" = "both", "physical_profile" = physical)
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT(program?.physical_profile, "Dual compiler failed.")
	TEST_ASSERT_EQUAL(program.profile_for(FALSE).effect_power, 2, "Network power lost.")
	TEST_ASSERT_EQUAL(program.profile_for(TRUE).effect_power, 10, "Physical power lost.")
	TEST_ASSERT_EQUAL(program.profile_for(TRUE).effect, CYBER_DEMON_EFFECT_BURN, "Second effect injected.")
	TEST_ASSERT_EQUAL(program.memory_cost, 4, "Dual memory should be max + 1.")
	TEST_ASSERT_EQUAL(program.net_data_cost, 22, "Dual data should be ceil(max * 1.25).")
	var/datum/cyberspace_demon/duplicate = program.copy()
	qdel(program)
	TEST_ASSERT_EQUAL(duplicate.physical_profile.parent_program.resolve(), duplicate, "Profile still points at original.")
	qdel(duplicate)
	params["mode"] = "network"
	program = create_custom_cyberdemon_from_params(params)
	TEST_ASSERT(!program.profile_for(TRUE), "Single profile worked in the other world.")
	qdel(program)
	params["mode"] = "forged"
	TEST_ASSERT(!create_custom_cyberdemon_from_params(params), "Invalid mode accepted.")
	program = create_custom_cyberdemon_from_params(list("effect" = CYBER_DEMON_EFFECT_STIM, "mode" = "physical", "power" = 10, "duration" = 5, "frequency" = 1, "cast_time" = 2))
	TEST_ASSERT_EQUAL(program.periodic_hit_count(program.duration), 5, "Physical stimulant lost ticks.")
	TEST_ASSERT_EQUAL(program.net_data_cost, 17, "Physical stimulant priced as one tick.")
	qdel(program)
	TEST_ASSERT_EQUAL(length(get_cyberdemon_effect_choices()), 25, "Unexpected number of effects.")
	TEST_ASSERT(!is_valid_cyberdemon_effect(CYBER_DEMON_EFFECT_TOX) && !is_valid_cyberdemon_effect(CYBER_DEMON_EFFECT_ACID), "Retired effects remain editable.")
	var/mob/living/carbon/human/person = cp13_demon_subject()
	var/mob/living/carbon/human/runner = cp13_demon_subject()
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, person)
	person.cyberspace_session = link
	link.active = TRUE
	link.avatar = new(run_loc_floor_bottom_left)
	link.avatar.session = link
	link.avatar.body_ref = WEAKREF(person)
	var/datum/cyberspace_demon/mask = allocate(/datum/cyberspace_demon/vanish)
	var/initial_alpha = person.alpha
	TEST_ASSERT(mask.apply_primary_effect(runner, link.avatar, 1, FALSE, TRUE), "No digital concealment.")
	TEST_ASSERT_EQUAL(link.avatar.alpha, 0, "Avatar visible.")
	TEST_ASSERT_EQUAL(person.alpha, initial_alpha, "Network cloak hid physical body.")
	TEST_ASSERT(mask.apply_primary_effect(runner, person, 1, TRUE, TRUE), "No physical camouflage.")
	TEST_ASSERT_EQUAL(person.alpha, CYBER_DEMON_CLOAK_ALPHA, "Body fully vanished.")
	var/datum/cyberspace_demon/lock = allocate(__IMPLIED_TYPE__)
	lock.effect = CYBER_DEMON_EFFECT_BLOCK_DEMONS
	lock.duration = 2 SECONDS
	TEST_ASSERT(lock.apply_primary_effect(runner, person, 0, TRUE, FALSE), "Physical block failed.")
	TEST_ASSERT(person.cyberdemon_implants_blocked() && !person.cyberdemon_demons_blocked(), "Wrong physical block.")
	var/turf/destination = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/structure/barricade/blocker = allocate(__IMPLIED_TYPE__, destination)
	blocker.density = TRUE
	var/datum/cyberspace_demon/blink/dash = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(!dash.move_caster_projection(runner, get_step(destination, NORTH), TRUE, FALSE), "Dash crossed a physical obstacle.")
	var/obj/item/clothing/gloves/cyberdeck/advanced/deck = allocate(__IMPLIED_TYPE__)
	program = create_custom_cyberdemon_from_params(list("effect" = CYBER_DEMON_EFFECT_VANISH, "duration" = 3, "mode" = "both", "physical_profile" = list("duration" = 5)))
	TEST_ASSERT(program.apply(runner, runner, deck), "The current world did not select the physical profile.")
	TEST_ASSERT(program.next_use > world.time && program.next_use == program.physical_profile.next_use, "Profiles failed to share cooldown.")
	qdel(program)

/datum/unit_test/cp13_demon_benn_station/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/cyberdemon_terminal/station
	for(var/obj/machinery/cyberdemon_terminal/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/cyberdemon_terminal))
		if(istype(get_area(candidate), /area/cyberpunk/city/corporate/benn))
			station = candidate
			break
	TEST_ASSERT(station?.is_operational && station.cpu?.find_file_by_name("demonforge"), "Benn needs a powered workstation with the demon compiler.")

/datum/unit_test/cp13_demon_signal/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/mob/living/witness = cp13_demon_subject()
	witness.forceMove(get_step(run_loc_floor_bottom_left, NORTH))
	var/obj/item/clothing/gloves/cyberdeck/advanced/deck = allocate(__IMPLIED_TYPE__)
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_SKILL
	program.target_skill = SKILL_HACKING
	program.duration = 1 SECONDS
	program.cast_time = 0
	program.activation_delay = 0
	TEST_ASSERT(deck.store_demon(program, runner), "Signal test could not load demon.")
	TEST_ASSERT(deck.prepare_selected_demon(runner, program) && deck.ready_demon, "Preparation failed.")
	TEST_ASSERT(!length(runner.cyberspace_intrusion_traces), "Charging exposed an unrelated device.")
	TEST_ASSERT(!deck.release_ready_demon(runner, run_loc_floor_bottom_left), "Invalid release succeeded.")
	TEST_ASSERT(!length(runner.cyberspace_intrusion_traces), "Invalid release exposed a target.")
	TEST_ASSERT(deck.prepare_selected_demon(runner, program), "Second preparation failed.")
	TEST_ASSERT(deck.release_ready_demon(runner, witness), "Release on witness failed.")
	TEST_ASSERT_EQUAL(length(runner.cyberspace_intrusion_traces), 1, "Expected exactly one real-world beam.")
	var/datum/beam/cyberspace_trace/trace = runner.cyberspace_intrusion_traces[1]
	TEST_ASSERT(trace.origin == runner && trace.target == witness, "Wrong release target.")
	qdel(trace)
	program.special_effects = list(CYBER_DEMON_SPECIAL_STEALTH)
	program.trace_open_deployment(runner, witness, TRUE)
	TEST_ASSERT(!length(runner.cyberspace_intrusion_traces), "Stealth deployment emitted a trace.")

/datum/unit_test/cp13_engram_anchors/Run()
	var/mob/living/guest = cp13_demon_subject()
	var/mob/living/operator = cp13_demon_subject()
	var/obj/machinery/engrammator/server = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	var/obj/item/cyberspace_engram_chip/occupied = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(occupied.bind_body(operator), "Could not prepare occupied chip.")
	TEST_ASSERT(server.eject_stored_engram(guest), "Server projection failed.")
	var/datum/cyberspace_session/link = guest.cyberspace_session
	TEST_ASSERT(!server.bind_body(operator) && server.get_bound_body() == guest, "Changed identity of a running server.")
	operator.put_in_hands(occupied)
	TEST_ASSERT(server.insert_engram_chip(occupied, operator), "Chip insertion failed.")
	TEST_ASSERT(!server.operate(operator), "Overwrote or activated an occupied chip.")
	TEST_ASSERT(occupied.get_bound_body() == operator && !operator.cyberspace_session && link.get_engram_anchor() == server, "Failed write changed one of the identities.")
	occupied.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT(!server.inserted_chip, "Removed chip was still writable.")
	var/obj/item/cyberspace_engram_chip/chip = allocate(__IMPLIED_TYPE__)
	operator.put_in_hands(chip)
	TEST_ASSERT(server.insert_engram_chip(chip, operator) && server.write_active_engram_to_chip(operator), "Transfer to blank chip failed.")
	TEST_ASSERT(!server.get_bound_body() && link.get_engram_anchor() == chip && chip.get_bound_body() == guest, "Transfer left a duplicate binding.")
	TEST_ASSERT(server.eject_engram_chip(operator), "Ejection failed.")
	qdel(server)
	TEST_ASSERT(guest.cyberspace_session == link && guest.stat != DEAD, "Loss of the old anchor killed its former occupant.")
	TEST_ASSERT(!link.can_transfer_engram(occupied, operator), "Transfer cooldown bypassed.")
	TEST_ASSERT(guest.stop_cyberspace_session() && !guest.cyberspace_session && chip.get_bound_body() == guest, "Return did not preserve the new anchor.")
	TEST_ASSERT(!chip.eject_bound_engram(operator), "Could immediately re-project.")
	chip.transition_blocked_until = 0
	guest.cyberspace_transition_blocked_until = 0
	TEST_ASSERT(chip.eject_bound_engram(operator), "Could not project after cooldown.")
	qdel(chip)
	TEST_ASSERT(!guest.cyberspace_session && guest.stat == DEAD, "Destroying the active anchor did not collapse its engram.")

/datum/unit_test/cp13_engram_power_loss/Run()
	var/mob/living/guest = cp13_demon_subject()
	var/obj/machinery/engrammator/server = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	server.set_machine_stat(0)
	TEST_ASSERT(server.operate(guest) && guest.cyberspace_session?.get_engram_anchor() == server, "Could not anchor at a powered server.")
	server.set_machine_stat(NOPOWER)
	guest.cyberspace_session.check_avatar_link()
	TEST_ASSERT(!guest.cyberspace_session && guest.stat == DEAD, "Power loss did not collapse the anchored engram.")

/datum/unit_test/cp13_engram_freedom/Run()
	var/mob/living/guest = cp13_demon_subject()
	var/obj/item/cyberspace_engram_chip/chip = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(chip.bind_body(guest) && chip.eject_bound_engram(guest), "Chip projection failed.")
	var/datum/cyberspace_session/link = guest.cyberspace_session
	var/turf/veil = link.layer.pick_veil_turf()
	TEST_ASSERT(istype(veil, /turf/open/indestructible/cyberspace/veil), "No playable Veil turf.")
	link.avatar.setLoc(veil)
	TEST_ASSERT(!link.handle_engram_freedom(), "Immediate liberation.")
	link.veil_entered_at = world.time - CYBERSPACE_ENGRAM_FREE_TIME
	link.avatar.setLoc(run_loc_floor_top_right)
	TEST_ASSERT(isnull(link.veil_entered_at), "Leaving the Veil preserved liberation time.")
	link.avatar.setLoc(veil)
	TEST_ASSERT(!link.handle_engram_freedom(), "Re-entry did not reset the clock.")
	link.veil_entered_at = world.time - CYBERSPACE_ENGRAM_FREE_TIME
	TEST_ASSERT(link.handle_engram_freedom() && link.free_engram, "Liberation failed.")
	TEST_ASSERT(!link.get_engram_anchor() && !chip.get_bound_body(), "Released chip kept control.")
	qdel(chip)
	link.avatar_veil_integrity = 1
	TEST_ASSERT(link.handle_veil_presence() && !length(link.veil_alternative_refs), "Free engram triggered a pursuit.")
	TEST_ASSERT_EQUAL(link.avatar_veil_integrity, 1 + CYBERSPACE_FREE_ENGRAM_VEIL_REPAIR, "Free engram did not repair.")
	for(var/stage in 1 to CYBERSPACE_FREE_ENGRAM_MAX_GROWTH_STAGE)
		link.next_free_engram_growth = world.time
		TEST_ASSERT(link.handle_free_engram_growth() && link.free_engram_stage == stage, "Missed growth stage.")
	link.end_session(FALSE)

/datum/unit_test/cp13_veil_hunt/Run()
	var/mob/living/runner = cp13_demon_subject()
	TEST_ASSERT(runner.start_cyberspace_session(), "Projection failed.")
	var/datum/cyberspace_session/link = runner.cyberspace_session
	var/turf/veil = link.layer.pick_veil_turf()
	TEST_ASSERT(veil && link.avatar.setLoc(veil), "No Veil for hunt.")
	// An isolated layer without nearby network tiles makes the response deterministic.
	var/datum/cyberspace_layer/isolated = allocate(__IMPLIED_TYPE__)
	isolated.origin_turf = veil
	link.layer = isolated
	TEST_ASSERT(link.handle_veil_presence(), "No response far from the network.")
	TEST_ASSERT(!link.handle_veil_presence(), "Response ignored its cooldown.")
	link.next_veil_response = 0
	TEST_ASSERT(link.handle_veil_presence(), "Second pursuit missing.")
	link.next_veil_response = 0
	TEST_ASSERT(!link.handle_veil_presence() && link.prune_veil_alternatives() == CYBERSPACE_VEIL_MAX_ALTERNATIVES_PER_TARGET, "Pursuit cap failed.")
	var/mob/living/basic/cyberspace_alternative/hunter = isolated.rendered_entities[1]
	var/mob/living/basic/cyberspace_alternative/other = isolated.rendered_entities[2]
	TEST_ASSERT(hunter.loc != other.loc && hunter.loc != veil && other.loc != veil, "Response spawned on an occupied tile.")
	TEST_ASSERT(hunter.get_veil_target() == link.avatar, "Hunter lost its target on spawn.")
	var/turf/distant
	for(var/attempt in 1 to 30)
		var/turf/candidate = SScyberspace.global_layer.pick_veil_turf()
		if(candidate && min(get_dist(hunter, candidate), get_dist(other, candidate)) > CYBERSPACE_VEIL_HUNT_RANGE)
			distant = candidate
			break
	TEST_ASSERT(distant && link.avatar.setLoc(distant), "Missing distant Veil tile.")
	TEST_ASSERT(hunter.get_veil_target() == link.avatar, "An active pursuit ended at the detection radius.")
	TEST_ASSERT(!hunter.strike_veil_target(link.avatar), "Pursuit range leaked into melee range.")
	other.set_veil_target(null)
	TEST_ASSERT(other.find_veil_target() != link.avatar, "An idle patrol spotted an avatar beyond its detection radius.")
	var/turf/nearby = isolated.pick_veil_turf_near(hunter, 1)
	TEST_ASSERT(nearby && link.avatar.setLoc(nearby), "Missing adjacent tile.")
	TEST_ASSERT(hunter.strike_veil_target(link.avatar) && link.avatar_veil_integrity < CYBERSPACE_VEIL_AVATAR_INTEGRITY, "Hunter could not damage an avatar.")
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.apply_visibility_alpha(link.avatar, CYBER_DEMON_VANISH_ALPHA, 2 SECONDS)
	TEST_ASSERT(!hunter.get_veil_target() && !hunter.find_veil_target() && !hunter.strike_veil_target(link.avatar), "Hunter saw a vanished avatar.")
	link.avatar.cyberdemon_concealment.vanish_until = 0
	link.avatar.cyberdemon_concealment.refresh(WEAKREF(link.avatar))
	TEST_ASSERT(hunter.find_veil_target() == link.avatar, "Patrol could not reacquire visible avatar.")
	for(var/attack in list(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN))
		program.effect = attack
		var/old_health = hunter.health
		TEST_ASSERT(!program.can_target(runner, hunter, 5, TRUE), "Physical attack accepted.")
		TEST_ASSERT(program.apply_effect(runner, hunter, 5, FALSE), "Network attack rejected.")
		TEST_ASSERT_EQUAL(hunter.health, old_health - 5, "Hunter ignored [attack].")
	program.effect = CYBER_DEMON_EFFECT_DAMAGE
	TEST_ASSERT(program.can_apply_secondary_effect(runner, other, list(), 5, FALSE), "Analogs were excluded from secondary hits.")
	var/obj/effect/cyberspace_old_data_vault/vault = allocate(__IMPLIED_TYPE__, other.loc)
	TEST_ASSERT(program.apply_effect(runner, other, 100, FALSE), "Could not destroy a hunter.")
	TEST_ASSERT_EQUAL(vault.charge, 1, "The vault did not absorb its fallen guard.")
	TEST_ASSERT_EQUAL(link.prune_veil_alternatives(), 1, "Destroyed hunter still occupies a response slot.")
	link.avatar.setLoc(run_loc_floor_top_right)
	TEST_ASSERT(!hunter.get_veil_target() && !hunter.strike_veil_target(link.avatar), "Hunter followed a departed avatar.")
	link.end_session(FALSE)

/datum/unit_test/cp13_demon_engram/Run()
	var/mob/living/carbon/human/host = cp13_demon_subject()
	var/mob/living/carbon/human/guest = cp13_demon_subject()
	var/datum/mind/resident = host.mind
	var/datum/mind/visitor = guest.mind
	resident.set_original_character(host)
	visitor.set_original_character(guest)
	var/obj/machinery/cyberpunk_mine_store/store = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/datum/cyberpunk_crypto_key/pass = store.create_and_add_cyberpunk_crypto_key()
	guest.remember_cyberpunk_crypto_key(pass)
	var/obj/item/cyberspace_engram_chip/chip = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(chip.bind_body(guest, guest), "Chip binding failed.")
	host.put_in_hands(chip)
	TEST_ASSERT(chip.connect_host(host), "Chip installation failed.")
	TEST_ASSERT_EQUAL(host.get_neural_interface().engram_chip, chip, "No port association.")
	TEST_ASSERT(chip.echo && guest.remote_control == chip.echo, "Private projection missing.")
	guest.cyberspace_transition_blocked_until = world.time + 5 MINUTES
	TEST_ASSERT(chip.switch_plane(), "Could not enter the Net from an installed chip.")
	TEST_ASSERT(guest.cyberspace_session?.get_engram_anchor() == chip && !chip.echo, "Wrong anchor on entering the Net.")
	TEST_ASSERT(!chip.switch_plane(), "Plane transition cooldown bypassed.")
	chip.next_shift = 0
	TEST_ASSERT(guest.stop_cyberspace_session() && chip.echo && guest.remote_control == chip.echo && !guest.cyberspace_session, "Did not return to the carrier.")
	TEST_ASSERT(!chip.start_takeover(), "Initial resistance ignored.")
	TEST_ASSERT(!host.has_cyberpunk_crypto_key(pass), "Host received a visitor key during installation.")
	chip.resistance_until = 0
	TEST_ASSERT(chip.start_takeover() && !chip.take_control(), "Warning window skipped.")
	chip.takeover_at = world.time - 1
	TEST_ASSERT(chip.take_control(), "Takeover failed.")
	TEST_ASSERT(host.mind == visitor && chip.passenger.mind == resident, "Mind lost during takeover.")
	TEST_ASSERT(host.has_cyberpunk_crypto_key(pass), "Visitor's key did not follow their mind.")
	host.reagents.add_reagent(/datum/reagent/medicine/cp13_alpha_blocker, 3)
	chip.check_link()
	TEST_ASSERT(host.mind == resident && guest.mind == visitor && !chip.passenger, "Blocker failed to return both minds.")
	chip.resistance_until = 0
	TEST_ASSERT(!chip.start_takeover(), "Takeover bypassed blocker.")
	TEST_ASSERT(guest.has_cyberpunk_crypto_key(pass) && !host.has_cyberpunk_crypto_key(pass), "Identity keys leaked across minds.")
	TEST_ASSERT(resident.original_character?.resolve() == host && visitor.original_character?.resolve() == guest, "Lost original character after takeover.")
	host.reagents.del_reagent(/datum/reagent/medicine/cp13_alpha_blocker)
	TEST_ASSERT(chip.start_takeover(), "Could not attempt takeover after blocker cleared.")
	chip.takeover_at = world.time - 1
	TEST_ASSERT(chip.take_control(), "Second takeover failed.")
	chip.release_at = world.time - 1
	chip.check_link()
	TEST_ASSERT(host.mind == resident && guest.mind == visitor && chip.echo, "Expired takeover left the host displaced.")
	chip.resistance_until = 0
	TEST_ASSERT(chip.start_takeover(), "Third takeover failed to start.")
	chip.takeover_at = world.time - 1
	TEST_ASSERT(chip.take_control(), "Third takeover failed.")
	chip.disconnect_host()
	TEST_ASSERT(!guest.remote_control && !guest.engram_link && !host.get_neural_interface().engram_chip, "Stale connection after removal.")
	TEST_ASSERT(host.mind == resident && guest.mind == visitor, "Emergency removal lost a mind.")

/datum/unit_test/cp13_cyber_practice/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/mob/living/carbon/human/other = cp13_demon_subject()
	var/datum/cyberpunk_crypto_key/key = new("Training", "independent")
	var/datum/cyberpunk_crypto_hack_session/practice/puzzle = allocate(__IMPLIED_TYPE__, operator, null, key)
	TEST_ASSERT(puzzle.can_pick_key(operator) && !puzzle.can_pick_key(other), "Training session did not check its owner.")
	var/old_keys = length(operator.get_cyberpunk_crypto_memory())
	TEST_ASSERT(puzzle.submit_code(key.code) && QDELETED(puzzle) && QDELETED(key), "Training key survived completion.")
	TEST_ASSERT_EQUAL(length(operator.get_cyberpunk_crypto_memory()), old_keys, "Training granted a real key.")
	var/datum/cyber_ice/defense = new
	var/datum/cyber_ice_hack_session/practice/training = allocate(__IMPLIED_TYPE__, operator, defense, operator)
	training.raise_alarm("test")
	TEST_ASSERT(QDELETED(training) && QDELETED(defense) && !length(operator.cyberspace_intrusion_traces), "Training alarm leaked into the world.")
	var/obj/machinery/engrammator/device = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, device)
	node.add_object(device)
	node.get_ice().apply_reserve_damage(10000)
	TEST_ASSERT(!cp13_receives_intrusion(other, device), "A breach let an outsider read private reports.")
	operator.mind.remember_cyber_cryptokey(get_cyberpunk_device_key(device))
	TEST_ASSERT(cp13_receives_intrusion(operator, device), "Device key holder did not get private alerts.")
	TEST_ASSERT(cp13_receives_intrusion(operator, operator) && !cp13_receives_intrusion(other, operator), "Personal alert went to the wrong person.")
	var/obj/effect/cyberspace_object_trace/projection = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right, device, node)
	var/label = cp13_intrusion_label(device, projection)
	TEST_ASSERT(findtext(label, "NODE") && findtext(label, "TRACE") && !findtext(label, "секунд"), "Trace alert is missing its origin or exposing a timer.")

/datum/unit_test/cp13_cyber_trace/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/turf/near = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/machinery/engrammator/device = allocate(__IMPLIED_TYPE__, near)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, device)
	node.add_object(device)
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, operator)
	operator.cyberspace_session = link
	link.active = TRUE
	link.avatar = allocate(/mob/eye/cyberspace_avatar, run_loc_floor_top_right)
	link.avatar.body_ref = WEAKREF(operator)
	var/obj/effect/cyberspace_object_trace/projection = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_top_right, SOUTH), device, node)
	var/datum/cyber_ice/defense = node.get_object_ice(device)
	var/datum/cyber_ice_hack_session/attempt = allocate(__IMPLIED_TYPE__, operator, defense, device)
	attempt.bind_node(node, projection)
	TEST_ASSERT(attempt.valid_neural_link(), "Missing projection before ICE timeout.")
	attempt.time_limit = 1
	attempt.started_at = world.time - 2
	TEST_ASSERT(!attempt.check_time_alarm() && QDELETED(attempt), "Timeout did not eject the intruder.")
	TEST_ASSERT_EQUAL(length(operator.cyberspace_intrusion_traces), 2, "ICE must expose both endpoints after closing the puzzle.")
	var/datum/beam/cyberspace_trace/digital = operator.cyberspace_intrusion_traces[1]
	var/datum/beam/cyberspace_trace/physical = operator.cyberspace_intrusion_traces[2]
	TEST_ASSERT(digital.origin == link.avatar && digital.target == projection && length(digital.elements), "Wrong network endpoint.")
	TEST_ASSERT(physical.origin == operator && physical.target == device && length(physical.elements), "Wrong physical endpoint.")
	TEST_ASSERT(!defense.trigger_alarm(operator, projection, physical_target = device), "Repeat alarm sent a second dispatch.")
	TEST_ASSERT(QDELETED(physical) && QDELETED(digital) && length(operator.cyberspace_intrusion_traces) == 2, "Duplicate beams after renewed alarm.")
	physical = operator.cyberspace_intrusion_traces[2]
	operator.forceMove(run_loc_floor_top_right)
	TEST_ASSERT(physical.last_origin_x == operator.x && physical.last_origin_y == operator.y, "Beam did not follow player.")
	qdel(projection)
	TEST_ASSERT_EQUAL(length(operator.cyberspace_intrusion_traces), 1, "Removed network object left a beam or erased the physical trace.")
	sleep(9 SECONDS)
	TEST_ASSERT(!QDELETED(physical), "Physical beam ended before 10 seconds.")
	sleep(1 SECONDS + 2 * world.tick_lag)
	TEST_ASSERT(QDELETED(physical) && !length(operator.cyberspace_intrusion_traces), "Physical beam outlived alarm.")

/datum/unit_test/cp13_cyber_node_levels/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/obj/machinery/door/airlock/door = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, door)
	node.add_object(door)
	var/datum/cyber_ice/defense = node.get_object_ice(door)
	defense.max_reserve_override = 100
	for(var/level in list(100, 71, 70, 41, 40, 11, 10, 1, 0))
		defense.current_reserve = level
		var/list/row = cyberspace_node_object_ui_data(door, 1, node, operator)
		var/list/rights = row["permissions"]
		TEST_ASSERT_EQUAL(!!rights["emag_activate"], level <= 70, "EMAG at [level]%.")
		TEST_ASSERT_EQUAL(!!rights["emp_activate"], level <= 40, "EMP at [level]%.")
		TEST_ASSERT_EQUAL(!!rights["bolt_toggle"], level <= 40, "Bolts at [level]%.")
		TEST_ASSERT_EQUAL(!!rights["electrify_toggle"], level <= 40, "Electrification at [level]%.")
		TEST_ASSERT_EQUAL(!!rights["shutdown"], level <= 10, "Shutdown at [level]%.")
		TEST_ASSERT_EQUAL(!!rights["door_toggle"], !level, "Door at [level]%.")
		TEST_ASSERT_EQUAL(!!rights["panel_toggle"], !level, "Panel at [level]%.")
		for(var/action in rights)
			TEST_ASSERT_EQUAL(rights[action], node.can_use_control_function(operator, action, door), "Button [action] disagrees with server.")
	defense.restart()
	var/datum/cyberspace_cryptokey/device_key = get_cyberpunk_device_key(door)
	var/list/original_rights = device_key.rights
	device_key.rights = list("view")
	operator.remember_cyberpunk_crypto_key(device_key)
	var/list/view_only = cyberspace_node_object_ui_data(door, 1, node, operator)
	device_key.rights = original_rights
	TEST_ASSERT(view_only["access"] && !view_only["permissions"]["door_toggle"] && !view_only["permissions"]["panel_toggle"], "Read-only key exposed controls.")
	node.get_ice().apply_reserve_damage(10000)
	TEST_ASSERT(node.can_use_control_function(operator, "shutdown", door), "A breached node did not release its device.")
	TEST_ASSERT(!node.can_use_control_function(operator, "unknown_action", door), "Unknown action accepted.")
	var/obj/item/inert = allocate(/obj/item, run_loc_floor_bottom_left)
	TEST_ASSERT(!length(cyberspace_target_functions(inert)), "Inherited stubs advertised as commands.")
	TEST_ASSERT(!node.run_control_mode(operator, inert, "power_toggle"), "Unlinked object accepted.")
	var/obj/machinery/computer/old/old_console = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(!("interface" in cyberspace_target_functions(old_console)), "A power-only ui_interact advertised an interface.")
	TEST_ASSERT("interface" in cyberspace_target_functions(door), "Airlock interface was lost.")
	var/obj/machinery/light/lamp = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/list/lamp_functions = cyberspace_target_functions(lamp)
	TEST_ASSERT(("light_toggle" in lamp_functions) && !("interface" in lamp_functions), "Lamp should expose light control without a console.")

/datum/unit_test/cp13_cyber_node_routes/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/turf/near = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, near)
	var/obj/machinery/camera/camera = allocate(__IMPLIED_TYPE__, get_step(near, EAST))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	node.add_object(camera)
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, operator)
	operator.cyberspace_session = link
	link.active = TRUE
	link.avatar = allocate(/mob/eye/cyberspace_avatar, run_loc_floor_top_right)
	link.avatar.body_ref = WEAKREF(operator)
	var/turf/projection_tile = get_step(run_loc_floor_top_right, SOUTH)
	var/obj/effect/cyberspace_node_shell/shell = allocate(__IMPLIED_TYPE__, projection_tile, node)
	var/obj/effect/cyberspace_object_trace/trace = allocate(__IMPLIED_TYPE__, projection_tile, server, node)
	var/list/selected = list("target_ref" = REF(server))
	var/list/neighbor = list("target_ref" = REF(camera))
	var/list/trace_data = trace.ui_data(operator)
	TEST_ASSERT_EQUAL(length(trace_data["objects"]), 1, "TRACE disclosed other devices.")
	TEST_ASSERT_EQUAL(length(shell.ui_data(operator)["objects"]), 2, "NODE lost a member.")
	TEST_ASSERT(!cyberspace_node_ui_act("ice", selected, null, operator, node, trace, trace.name), "TRACE opened whole-node ICE.")
	TEST_ASSERT(!cyberspace_node_ui_act("device_toggle", selected, null, operator, node, trace, trace.name), "Protected server accepted a command.")
	node.get_ice().apply_reserve_damage(10000)
	TEST_ASSERT(!cyberspace_node_ui_act("camera_rotate", neighbor, null, operator, node, trace, trace.name), "TRACE affected its neighbor.")
	TEST_ASSERT(!cyberspace_node_ui_act("door_toggle", selected, null, operator, node, trace, trace.name), "Unimplemented command reported success.")
	TEST_ASSERT(!cyberspace_node_ui_act("bad_action", selected, null, operator, node, shell, shell.name), "Unknown command reported success.")
	TEST_ASSERT(cyberspace_node_ui_act("refresh", null, null, operator, node, trace, trace.name), "Refresh failed.")
	var/previous_state = server.research_disabled
	TEST_ASSERT(cyberspace_node_ui_act("device_toggle", selected, null, operator, node, trace, trace.name) && previous_state != server.research_disabled, "TRACE did not toggle research.")
	var/old_dir = camera.dir
	TEST_ASSERT(cyberspace_node_ui_act("camera_inspect", neighbor, null, operator, node, shell, shell.name), "Camera report unavailable.")
	TEST_ASSERT(cyberspace_node_ui_act("camera_rotate", neighbor, null, operator, node, shell, shell.name) && camera.dir != old_dir, "Camera did not turn.")
	TEST_ASSERT(!cyberspace_node_ui_act("extract", null, null, operator, node, trace, trace.name), "Offline extraction succeeded.")
	TEST_ASSERT(link.connect_to_node(node, trace), "Could not connect.")
	cyberspace_node_ui_act("extract", null, null, operator, node, trace, trace.name)
	TEST_ASSERT(node.extracted_object_refs[REF(server)] && !node.extracted_object_refs[REF(camera)], "TRACE extracted from a second object.")
	var/before = operator.mind.cyber_net_data
	cyberspace_node_ui_act("extract", null, null, operator, node, trace, trace.name)
	TEST_ASSERT_EQUAL(operator.mind.cyber_net_data, before, "Double extraction paid twice.")
	link.avatar.cyberdemon_stunned_until = world.time + 5 SECONDS
	TEST_ASSERT(!cyberspace_node_ui_act("device_toggle", selected, null, operator, node, trace, trace.name), "Stun bypass via UI.")
	link.avatar.cyberdemon_stunned_until = 0
	link.avatar.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT(!cyberspace_node_ui_act("device_toggle", selected, null, operator, node, trace, trace.name), "Stale window worked from afar.")
	link.avatar.forceMove(run_loc_floor_top_right)
	qdel(server)
	TEST_ASSERT(!cyberspace_node_ui_act("device_toggle", selected, null, operator, node, trace, trace.name), "Dead trace accepted a command.")
	TEST_ASSERT(!cyberspace_node_ui_act("camera_rotate", selected, null, operator, node, shell, shell.name), "Stale ref switched to another object.")

/datum/unit_test/cp13_cyber_action_devices/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/turf/near = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, near)
	var/obj/machinery/door/airlock/door = allocate(__IMPLIED_TYPE__, get_step(near, EAST))
	var/obj/machinery/vending/medical/vendor = allocate(__IMPLIED_TYPE__, get_step(near, NORTH))
	var/obj/machinery/light/light = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_top_right, SOUTH))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	for(var/obj/machinery/device as anything in list(server, door, vendor, light))
		node.add_object(device)
		device.set_machine_stat(0)
		device.set_is_operational(TRUE)
	node.get_ice().apply_reserve_damage(10000)
	var/panel = server.panel_open
	TEST_ASSERT(node.run_control_mode(operator, server, "panel_toggle") && server.panel_open != panel, "Service hatch did not change.")
	TEST_ASSERT(node.run_control_mode(operator, server, "shutdown") && (server.machine_stat & NOPOWER), "Server still powered.")
	TEST_ASSERT(!node.run_control_mode(operator, server, "shutdown"), "Shutdown succeeded twice.")
	TEST_ASSERT(node.run_control_mode(operator, server, "power_toggle") && !(server.machine_stat & NOPOWER), "Power toggle did not restore power.")
	TEST_ASSERT(node.run_control_mode(operator, server, "emp_activate") && (server.machine_stat & EMPED), "No effect from server EMP.")
	TEST_ASSERT(!node.run_control_mode(operator, light, "open_ui"), "Light exposed an inherited interface.")
	light.status = LIGHT_OK
	light.set_on(FALSE)
	TEST_ASSERT(node.run_control_mode(operator, light, "light_toggle") && light.on, "Light did not turn on.")
	light.set_on(FALSE)
	light.status = LIGHT_BROKEN
	TEST_ASSERT(!node.run_control_mode(operator, light, "light_toggle") && !light.on, "Broken light falsely reported success.")
	TEST_ASSERT(node.run_control_mode(operator, door, "bolt_toggle") && door.locked, "Bolts did not engage.")
	TEST_ASSERT(!node.run_control_mode(operator, door, "door_toggle") && door.density, "Locked door reported opening.")
	TEST_ASSERT(node.run_control_mode(operator, door, "bolt_toggle") && !door.locked, "Bolts did not disengage.")
	TEST_ASSERT(node.run_control_mode(operator, door, "door_toggle") && !door.density, "Motor did not open door.")
	TEST_ASSERT(node.run_control_mode(operator, door, "electrify_toggle") && door.isElectrified(), "Door did not switch.")
	TEST_ASSERT(node.run_control_mode(operator, door, "electrify_toggle") && !door.isElectrified(), "Door did not reset.")
	TEST_ASSERT(node.run_control_mode(operator, vendor, "contraband_toggle") && vendor.extended_inventory, "Hidden inventory stayed hidden.")
	TEST_ASSERT(node.run_control_mode(operator, vendor, "emag_activate") && (vendor.obj_flags & EMAGGED), "EMAG did not affect vendor.")
	TEST_ASSERT(!node.run_control_mode(operator, vendor, "emag_activate"), "Vendor accepted a duplicate EMAG.")

/datum/unit_test/cp13_pc_software/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/machinery/modular_computer/preset/station = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/obj/item/modular_computer/host = station.cpu
	var/datum/computer_file/program/ntnetdownload/hub = host.find_file_by_name("ntsoftwarehub")
	TEST_ASSERT_NOTNULL(hub, "Console has no software hub.")
	TEST_ASSERT(!hub.can_begin_file_download("demonforge", runner), "The disk-only compiler leaked into the public store.")
	var/datum/computer_file/program/budgetorders/orders = new()
	TEST_ASSERT(host.store_file(orders, runner) && host.open_program(runner, orders, open_ui = FALSE), "Cargo orders cannot run on console hardware.")
	orders.kill_program(runner)
	TEST_ASSERT(hub.begin_file_download("appcracker", runner), "Cannot download App Cracker to a wired console.")
	hub.complete_file_download()
	var/datum/computer_file/program/app_cracker/app = host.find_file_by_name("appcracker")
	TEST_ASSERT_NOTNULL(app, "The downloaded program is missing.")
	TEST_ASSERT(host.open_program(runner, app, open_ui = FALSE), "Cannot launch the downloaded program.")
	app.run_command(runner, "help")
	app.run_command(runner, "status")
	TEST_ASSERT(app.background_program() && (app in host.idle_threads), "Cannot minimize the terminal.")
	TEST_ASSERT(host.open_program(runner, app, open_ui = FALSE) && host.active_program == app, "Cannot resume the terminal.")
	TEST_ASSERT(app.kill_program(runner) && !host.active_program, "Cannot close the terminal.")

	var/obj/item/disk/computer/disk = allocate(__IMPLIED_TYPE__, host)
	host.inserted_disk = disk
	TEST_ASSERT(host.desktop_file_action("PC_disk_copy_out", list("id" = app.uid, "disk" = REF(disk)), runner), "Console did not export the program.")
	var/datum/computer_file/program/exported = host.find_file_by_name("appcracker", disk)
	TEST_ASSERT(exported && exported != app, "Export must create an independent file.")
	host.inserted_disk = null
	var/obj/item/modular_computer/laptop/preset/civilian/laptop = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	disk.forceMove(laptop)
	laptop.inserted_disk = disk
	var/list/request = list("id" = exported.uid, "disk" = REF(disk))
	TEST_ASSERT(laptop.desktop_file_action("PC_disk_copy_in", request, runner), "Laptop refused the disk.")
	TEST_ASSERT(!laptop.desktop_file_action("PC_disk_copy_in", request, runner), "Duplicate program installed.")
	var/datum/computer_file/program/app_cracker/installed = laptop.find_file_by_name("appcracker")
	TEST_ASSERT(installed && installed != exported && !installed.operator_ref, "The laptop should receive a fresh copy.")
	TEST_ASSERT(laptop.open_program(runner, installed, open_ui = FALSE), "Laptop cannot run the disk copy.")
	var/obj/item/modular_computer/pda/pda = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/computer_file/program/mobile = exported.clone()
	TEST_ASSERT(pda.store_file(mobile, runner) && pda.open_program(runner, mobile, open_ui = FALSE), "The standard PDA should fit and run App Cracker.")

/datum/unit_test/cp13_pc_handoff/Run()
	var/mob/living/first = cp13_demon_subject()
	var/mob/living/second = cp13_demon_subject()
	var/obj/item/modular_computer/laptop/preset/civilian/laptop = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/computer_file/program/app_cracker/app = new()
	TEST_ASSERT(laptop.store_file(app, first), "Could not install terminal.")
	var/list/apps = cyberpunk_pc_build_app_index(laptop)
	var/list/seen = list()
	for(var/list/entry as anything in apps)
		var/filename = entry["nativeProgram"]
		if(!filename)
			continue
		TEST_ASSERT(!seen[filename] && laptop.find_file_by_name(filename), "Duplicate or missing City Shell program.")
		seen[filename] = TRUE
	TEST_ASSERT(seen["appcracker"] && !seen["cityshell"] && !seen["nt_messenger"], "City Shell must list only installed shortcuts.")
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	TEST_ASSERT(laptop.open_program(first, app, open_ui = FALSE), "Could not start terminal.")
	app.connected_node = node
	var/datum/cyber_ice/defense = node.get_ice()
	defense.current_reserve = node.get_cyber_attack_damage(first) + 2
	app.run_command(first, "crack")
	TEST_ASSERT(app.crack_active, "Multi-hit test stopped early.")
	app.background_program()
	laptop.open_program(first, app, open_ui = FALSE)
	TEST_ASSERT(app.crack_active, "Same operator lost a minimized job.")
	app.background_program()
	laptop.open_program(second, app, open_ui = FALSE)
	TEST_ASSERT(!app.connected_node && !app.crack_active && app.operator_ref?.resolve() == second, "New operator inherited a minimized job.")
	app.connected_node = node
	app.selected_object = server
	app.trace_ref = WEAKREF(server)
	app.crack_active = TRUE
	app.kill_program(second)
	TEST_ASSERT(!app.operator_ref && !app.trace_ref && !app.selected_object && !app.connected_node && !app.crack_active, "Closing left a live connection.")
	laptop.open_program(first, app, open_ui = FALSE)
	app.process_tick(1)
	TEST_ASSERT_EQUAL(defense.current_reserve, 2, "Reopening resumed the previous attack.")
	app.connected_node = node
	app.crack_active = TRUE
	laptop.ui_close(second)
	TEST_ASSERT(app.crack_active, "A different viewer stopped the active operator.")
	laptop.ui_close(first)
	TEST_ASSERT(!app.connected_node && !app.crack_active && !app.operator_ref, "Closing the operator window kept the session alive.")

/datum/unit_test/cp13_pc_mobile_trace/Run()
	if(SSmapping.current_map.map_name != "Cyberpunk Test")
		return
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/obj/machinery/base = company.get_corporate_workstation()
	var/turf/site = get_turf(base.get_external_import_pad())
	var/mob/living/runner = cp13_demon_subject()
	runner.forceMove(site)
	var/obj/item/modular_computer/laptop/source_pc = allocate(__IMPLIED_TYPE__, site)
	var/obj/item/modular_computer/pda/target = allocate(__IMPLIED_TYPE__, runner)
	var/datum/computer_file/program/app_cracker/app = new()
	source_pc.enabled = TRUE
	target.enabled = TRUE
	TEST_ASSERT(source_pc.store_file(app, runner) && source_pc.open_program(runner, app, open_ui = FALSE), "Terminal launch failed.")
	var/datum/cyberspace_node/node = target.cp13_get_mobile_node()
	TEST_ASSERT(node && node.trace_only && node.has_object(target), "Carried PDA has no trace.")
	TEST_ASSERT(app.run_connect(app_cracker_dns(target, "T")) && app.selected_object == target, "Terminal missed a carried device.")
	var/datum/ui_state/cp13_pc_link/link = allocate(__IMPLIED_TYPE__, node, source_pc)
	TEST_ASSERT_EQUAL(link.can_use_topic(target, runner), UI_CLOSE, "Intact ICE allowed a desktop session.")
	var/datum/cyber_ice/defense = node.get_object_ice(target)
	defense.current_reserve = 1
	app.run_command(runner, "crack")
	TEST_ASSERT_EQUAL(link.can_use_topic(target, runner), UI_INTERACTIVE, "Breached handset did not open.")
	var/obj/item/disk/computer/disk = allocate(__IMPLIED_TYPE__, target)
	target.inserted_disk = disk
	LAZYSET(target.cp13_remote_links, runner, link)
	var/list/desktop = target.ui_data(runner)
	TEST_ASSERT(desktop["PC_is_workstation"] && length(desktop["desktop_drive"]["files"]) && desktop["desktop_disk"]["id"] == REF(disk), "Remote view is missing the handset's actual files or disk.")
	target.ui_close(runner)
	TEST_ASSERT(target.ui_state(runner) != link && target.inserted_disk == disk, "Closing a remote desktop should leave the disk in the phone.")
	var/datum/cyberspace_layer/layer = SScyberspace.get_layer()
	layer.sync_mobile_traces()
	var/obj/effect/cyberspace_object_trace/trace = layer.mobile_traces[WEAKREF(target)]
	TEST_ASSERT(trace && trace.node == node && trace.loc == layer.resolve_physical_turf(site.x, site.y), "Missing mobile projection.")
	var/turf/moved = get_step(site, EAST)
	target.forceMove(moved)
	layer.sync_mobile_traces()
	TEST_ASSERT(trace.loc == layer.resolve_physical_turf(moved.x, moved.y) && node.get_object_ice(target) == defense, "Moving changed the device or left a stale trace.")
	app.run_command(runner, "disconnect")
	TEST_ASSERT_EQUAL(link.can_use_topic(target, runner), UI_CLOSE, "Lost connection retained access.")
	TEST_ASSERT(app.run_connect(app_cracker_dns(target, "T")), "Mobile reconnect failed.")
	TEST_ASSERT_EQUAL(link.can_use_topic(target, runner), UI_CLOSE, "Old desktop revived after reconnect.")
	var/datum/ui_state/cp13_pc_link/reopened = allocate(__IMPLIED_TYPE__, node, source_pc)
	TEST_ASSERT_EQUAL(reopened.can_use_topic(target, runner), UI_INTERACTIVE, "Fresh session failed.")
	TEST_ASSERT(cp13_restart_server_ice(target), "Could not reset portable ICE.")
	TEST_ASSERT_EQUAL(reopened.can_use_topic(target, runner), UI_CLOSE, "ICE reset did not close the desktop.")
	target.shutdown_computer(FALSE)
	TEST_ASSERT(QDELETED(trace) && !app.connection_valid() && !target.cp13_get_mobile_node(), "Offline device kept a network endpoint.")
	TEST_ASSERT(!app.run_connect(app_cracker_dns(target, "T")), "A powered-off PDA was reachable by address.")
	for(var/obj/item/modular_computer/device as anything in list(target, source_pc))
		var/datum/weakref/device_ref = WEAKREF(device)
		device.enabled = TRUE
		layer.sync_mobile_traces()
		var/obj/effect/cyberspace_object_trace/online = layer.mobile_traces[device_ref]
		TEST_ASSERT(!QDELETED(online) && online.node == device.cp13_get_mobile_node(), "Powered [device.type] missing trace.")
		device.shutdown_computer(FALSE)
		TEST_ASSERT(QDELETED(online) && !layer.mobile_traces[device_ref], "Shutdown left a visible trace for [device.type].")
		layer.sync_mobile_traces()
		TEST_ASSERT(!device.cp13_get_mobile_node() && !layer.mobile_traces[device_ref], "Refresh revived offline [device.type].")
		device.enabled = TRUE
		layer.sync_mobile_traces()
		online = layer.mobile_traces[device_ref]
		TEST_ASSERT(!QDELETED(online), "Power cycle lost [device.type] trace.")

/datum/unit_test/cp13_pc_rooftop_access/Run()
	if(SSmapping.current_map.map_name != "Cyberpunk Test")
		return
	var/obj/machinery/computer/apartment_terminal/home
	var/obj/machinery/computer/business_terminal/shop
	for(var/obj/machinery/computer/apartment_terminal/site as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/apartment_terminal))
		if(istype(get_area(site), /area/cyberpunk/city/housing/apartment/property_test/unit_a))
			TEST_ASSERT(!home, "Duplicate test apartment terminal.")
			home = site
	for(var/obj/machinery/computer/business_terminal/site as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/business_terminal))
		if(istype(get_area(site), /area/cyberpunk/city/business/lot_12/property_test/west))
			TEST_ASSERT(!shop, "Duplicate test enterprise terminal.")
			shop = site
	var/obj/machinery/computer/cyberpunk_logistics_test/console = locate() in SSmachines.get_machines_by_type(/obj/machinery/computer/cyberpunk_logistics_test)
	TEST_ASSERT(home && shop && console, "Missing test apartment, business or roof terminal.")
	var/turf/street = cp13_morgue_intake()
	TEST_ASSERT(street && street.z == home.z, "The apartment must be at street level.")
	TEST_ASSERT_EQUAL(length(SSmapping.get_connected_levels(street)), 4, "The city must have four connected floors.")
	TEST_ASSERT(shop.z == home.z + 1 && console.z == shop.z + 1, "Expected home, business, test range on consecutive floors.")
	TEST_ASSERT(!SSmapping.level_trait(console.z, ZTRAIT_UP), "A stray floor is connected above the range.")
	var/mob/living/runner = cp13_demon_subject()
	// The registered lot includes the walls. A smaller or irregular lot can
	// pass the normal size cap, so also check both dimensions on the test map.
	var/datum/cyberpunk_business/enterprise = allocate(__IMPLIED_TYPE__)
	enterprise.terminal = shop
	enterprise.owner_character_key = enterprise.user_key(runner)
	TEST_ASSERT(enterprise.validate_premises(runner), "The mapped enterprise cannot register its premises.")
	var/list/lot = enterprise.get_business_turfs()
	TEST_ASSERT_EQUAL(length(lot), 17 * 17, "The test enterprise needs a complete 17 by 17 lot.")
	var/min_x = shop.x
	var/max_x = shop.x
	var/min_y = shop.y
	var/max_y = shop.y
	var/obj/structure/cyberpunk_business_unload_zone/bay
	for(var/turf/tile as anything in lot)
		TEST_ASSERT(tile.z == shop.z && !isopenspaceturf(tile) && !(locate(/obj/structure/stairs) in tile), "Invalid business tile [AREACOORD(tile)].")
		if(!bay)
			bay = locate() in tile
		min_x = min(min_x, tile.x)
		max_x = max(max_x, tile.x)
		min_y = min(min_y, tile.y)
		max_y = max(max_y, tile.y)
	TEST_ASSERT_EQUAL(max_x - min_x + 1, 17, "Unexpected enterprise width.")
	TEST_ASSERT_EQUAL(max_y - min_y + 1, 17, "Unexpected enterprise height.")
	TEST_ASSERT(bay && enterprise.fits_unload_zone(get_turf(bay)), "The delivery bay needs a clear 3 by 3 floor inside the enterprise.")
	for(var/obj/machinery/computer/destination in list(shop, console))
		var/obj/structure/stairs/cyberpunk_auto/stair
		for(var/obj/structure/stairs/cyberpunk_auto/candidate in GLOB.stairs)
			if(candidate.z != destination.z - 1 || !istype(get_area(candidate), /area/cyberpunk/city/housing/property_lobby))
				continue
			stair = candidate
			break
		TEST_ASSERT_NOTNULL(stair, "Missing lobby stairs to [destination].")
		var/turf/approach = get_step(stair, turn(stair.dir, 180))
		if(destination == shop)
			runner.forceMove(approach)
			TEST_ASSERT(runner.Adjacent(home) || length(get_path_to(runner, home, max_distance = 40, mintargetdist = 1)), "Apartment terminal unreachable from the lobby.")
		else
			var/list/public_route = get_path_to(runner, approach, max_distance = 40, mintargetdist = 0)
			TEST_ASSERT(runner.loc == approach || length(public_route), "No route between the two flights of stairs.")
			for(var/turf/step_tile as anything in public_route)
				TEST_ASSERT(get_area(step_tile) != get_area(shop), "The public route to the roof crosses the enterprise.")
		var/turf/landing = get_step_multiz(stair, stair.dir | UP)
		TEST_ASSERT(istype(landing, /turf/open/floor), "Lobby stairs lead into open air.")
		runner.forceMove(get_turf(stair))
		if(runner.z == stair.z)
			stair.stair_ascend(runner)
		TEST_ASSERT_EQUAL(get_turf(runner), landing, "The stair landing is obstructed.")
		TEST_ASSERT(runner.Adjacent(destination) || length(get_path_to(runner, destination, max_distance = 40, mintargetdist = 1)), "Terminal [destination] unreachable from the stairs.")

/datum/unit_test/cp13_pc_desktop/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/machinery/modular_computer/preset/station = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/obj/item/modular_computer/host = station.cpu
	TEST_ASSERT(is_cyberspace_network_object(station) && is_cyberspace_ice_hack_target(station), "Station has no addressable interface.")
	TEST_ASSERT(!is_cyberspace_network_object(host), "Station processor was registered twice.")
	TEST_ASSERT_EQUAL(cp13_network_computer(station), host, "Network interface does not use the installed processor.")
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, station)
	node.add_object(station)
	TEST_ASSERT(runner.start_cyberspace_session(), "Projection failed.")
	var/mob/eye/cyberspace_avatar/avatar = runner.cyberspace_session.avatar
	var/obj/effect/cyberspace_node_shell/shell = allocate(__IMPLIED_TYPE__, get_turf(avatar), node)
	var/datum/ui_state/cp13_pc_link/link = allocate(__IMPLIED_TYPE__, node, shell)
	host.enabled = TRUE
	station.set_machine_stat(0)
	TEST_ASSERT_EQUAL(link.can_use_topic(station, runner), UI_CLOSE, "Intact console allowed an unauthorized projection.")
	node.get_ice().current_reserve = 0
	TEST_ASSERT_EQUAL(link.can_use_topic(station, runner), UI_INTERACTIVE, "Breached console rejected the local projection.")
	var/list/device_data = cyberspace_node_object_ui_data(station, 1, node, runner)
	TEST_ASSERT(("interface" in device_data["functions"]) && device_data["permissions"]["open_ui"], "Console failed to advertise remote NtOS.")
	station.set_machine_stat(NOPOWER)
	TEST_ASSERT_EQUAL(link.can_use_topic(station, runner), UI_CLOSE, "Unpowered console stayed reachable.")
	station.set_machine_stat(0)
	runner.stop_cyberspace_session()
	TEST_ASSERT_EQUAL(link.can_use_topic(station, runner), UI_CLOSE, "Remote access survived leaving the network.")

/datum/unit_test/cp13_pc_node_commands/Run()
	var/mob/living/runner = cp13_demon_subject()
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	var/datum/computer_file/program/app_cracker/app = allocate(__IMPLIED_TYPE__)
	app.computer = allocate(/obj/item/modular_computer/laptop, run_loc_floor_bottom_left)
	app.operator_ref = WEAKREF(runner)
	var/datum/cyberspace_layer/layer = SScyberspace.get_layer()
	layer.nodes += node
	app.run_command(runner, "ls -node")
	app.run_command(runner, "connect [app_cracker_dns(node, "N")]")
	layer.nodes -= node
	TEST_ASSERT(app.connected_node == node && !app.trace_ref, "Terminal failed to connect by node address.")
	app.run_command(runner, "ls -objs")
	app.run_command(runner, "select [app_cracker_dns(server, "O")]")
	TEST_ASSERT_EQUAL(app.selected_object, server, "Could not select the server.")
	var/was_disabled = server.research_disabled
	app.run_command(runner, "proc/device_toggle")
	TEST_ASSERT_EQUAL(server.research_disabled, was_disabled, "Terminal bypassed intact ICE.")
	var/datum/cyber_ice/defense = node.get_ice()
	defense.current_reserve = node.get_cyber_attack_damage(runner) + 1
	var/device_reserve = node.get_object_ice(server).current_reserve
	app.run_command(runner, "crack")
	TEST_ASSERT(app.crack_active && defense.current_reserve == 1, "First hit should target the node.")
	app.run_command(runner, "stop")
	app.next_crack_at = world.time
	app.process_tick(1)
	TEST_ASSERT(!app.crack_active && defense.current_reserve == 1, "Stopped crack kept dealing damage.")
	app.run_command(runner, "crack")
	TEST_ASSERT(defense.is_breached() && !app.crack_active, "Terminal did not finish the node breach.")
	TEST_ASSERT_EQUAL(node.get_object_ice(server).current_reserve, device_reserve, "Node attack also damaged the device.")
	app.run_command(runner, "proc/device_toggle")
	TEST_ASSERT(server.research_disabled != was_disabled, "Server ignored commands after node breach.")
	var/was_open = server.panel_open
	app.run_command(runner, "proc/panel_toggle")
	TEST_ASSERT(server.panel_open != was_open, "Service panel did not change.")
	var/list/device_data = cyberspace_node_object_ui_data(server, 1, node, runner)
	TEST_ASSERT_EQUAL(!!device_data["service"], !!server.panel_open, "Diagnostics disagree with the physical service panel.")
	app.run_command(runner, "key")
	TEST_ASSERT(runner.has_cyberpunk_crypto_key(get_cyberpunk_device_key(server)), "Missing device key after node breach.")
	app.run_command(runner, "disconnect")
	app.run_command(runner, "proc/device_toggle")
	TEST_ASSERT(server.research_disabled != was_disabled && !app.connected_node, "Disconnected terminal still controlled the device.")

/datum/unit_test/cp13_cyber_action_terminal/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/machinery/engrammator/neighbor = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	node.add_object(neighbor)
	var/datum/computer_file/program/app_cracker/app = allocate(__IMPLIED_TYPE__)
	app.computer = allocate(/obj/item/modular_computer/laptop, run_loc_floor_bottom_left)
	var/datum/cyberspace_layer/layer = SScyberspace.get_layer()
	layer.nodes += node
	var/connected = app.run_connect(app_cracker_dns(server, "T"))
	layer.nodes -= node
	TEST_ASSERT(connected && app.selected_object == server, "T-address did not select the traced object.")
	app.run_select(app_cracker_dns(neighbor, "O"))
	TEST_ASSERT_EQUAL(app.selected_object, server, "Selected a neighbor through TRACE.")
	var/datum/cyber_ice/defense = node.get_object_ice(server)
	defense.current_reserve = 1
	var/node_reserve = node.get_ice().current_reserve
	app.run_crack(operator)
	TEST_ASSERT(defense.is_breached() && !app.crack_active, "Terminal missed the traced object's ICE.")
	TEST_ASSERT_EQUAL(node.get_ice().current_reserve, node_reserve, "TRACE damaged the node.")
	app.run_command(operator, "proc/key")
	TEST_ASSERT(operator.has_cyberpunk_crypto_key(get_cyberpunk_device_key(server)), "Terminal failed to copy key.")
	TEST_ASSERT(!length(node.extracted_object_refs), "Key command consumed net-data.")
	app.run_command(operator, "proc/extract")
	TEST_ASSERT(node.extracted_object_refs[REF(server)] && !node.extracted_object_refs[REF(neighbor)], "Terminal extraction exceeded scope.")
	var/old_state = server.research_disabled
	app.run_command(operator, "proc/device_toggle")
	TEST_ASSERT(server.research_disabled != old_state, "No effect from advertised terminal command.")
	qdel(server)
	TEST_ASSERT(!app.run_crack_tick(operator), "Vanished TRACE redirected an active crack.")
	TEST_ASSERT_EQUAL(node.get_ice().current_reserve, node_reserve, "A removed trace fell back to the node.")
	app.run_command(operator, "disconnect")
	TEST_ASSERT(!app.connected_node && !app.selected_object && !app.trace_ref, "Stale TRACE on disconnect.")

/datum/unit_test/cp13_cyber_action_power/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/obj/machinery/power/apc/controller = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, controller)
	node.add_object(controller)
	node.get_ice().apply_reserve_damage(10000)
	controller.set_machine_stat(0)
	controller.set_is_operational(TRUE)
	TEST_ASSERT(node.run_control_mode(operator, controller, "panel_toggle"), "APC service panel failed to open.")
	var/list/device_data = cyberspace_node_object_ui_data(controller, 1, node, operator)
	var/list/service = device_data["service"]
	TEST_ASSERT(islist(service) && service["breaker"] == controller.operating && service["nightshift"] == controller.nightshift_lights, "Open service panel is missing APC diagnostics.")
	TEST_ASSERT(node.run_control_mode(operator, controller, "panel_toggle"), "APC panel failed to close.")
	device_data = cyberspace_node_object_ui_data(controller, 1, node, operator)
	TEST_ASSERT(!device_data["service"], "Panel diagnostics persisted after closing.")
	controller.failure_timer = 5
	TEST_ASSERT(!node.run_control_mode(operator, controller, "apc_breaker_toggle"), "Failed controller reported success.")
	controller.failure_timer = 0
	var/was_operating = controller.operating
	TEST_ASSERT(node.run_control_mode(operator, controller, "apc_breaker_toggle") && controller.operating != was_operating, "Breaker did not switch.")
	node.run_control_mode(operator, controller, "apc_breaker_toggle")
	controller.last_nightshift_switch = world.time - 11 SECONDS
	controller.low_power_nightshift_lights = FALSE
	var/was_night = controller.nightshift_lights
	TEST_ASSERT(node.run_control_mode(operator, controller, "apc_nightshift_toggle") && controller.nightshift_lights != was_night, "Lighting profile did not change.")
	TEST_ASSERT(!node.run_control_mode(operator, controller, "apc_nightshift_toggle"), "Nightshift cooldown reported success.")
	controller.set_nightshift(was_night)

/datum/unit_test/cp13_cyber_trace_planes/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/turf/near = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, near)
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	var/datum/cyberspace_layer/layer = SScyberspace.get_layer()
	var/turf/other_floor = layer.origin_turf
	TEST_ASSERT(other_floor && other_floor.z != near.z, "Expected a separate network level.")
	cyberpunk_notify_installed_alarm(server, operator)
	TEST_ASSERT_EQUAL(length(operator.cyberspace_intrusion_traces), 1, "Missing physical-only alarm.")
	var/datum/beam/cyberspace_trace/beam = operator.cyberspace_intrusion_traces[1]
	TEST_ASSERT(beam.origin == operator && beam.target == server, "Wrong physical alarm endpoint.")
	server.forceMove(other_floor)
	TEST_ASSERT(!QDELETED(beam) && length(beam.elements) == 2, "Cross-floor markers disappeared.")
	server.forceMove(near)
	TEST_ASSERT(beam.last_draw_valid && length(beam.elements), "Beam did not recover when floors matched.")
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, operator)
	operator.cyberspace_session = link
	link.active = TRUE
	link.avatar = allocate(/mob/eye/cyberspace_avatar, other_floor)
	link.avatar.body_ref = WEAKREF(operator)
	var/obj/effect/cyberspace_node_shell/shell = allocate(__IMPLIED_TYPE__, other_floor, node)
	layer.rendered_entities += shell
	cyberpunk_notify_installed_alarm(server, operator)
	layer.rendered_entities -= shell
	TEST_ASSERT_EQUAL(length(operator.cyberspace_intrusion_traces), 2, "Physical alarm did not resolve network image.")
	var/datum/beam/cyberspace_trace/digital = operator.cyberspace_intrusion_traces[1]
	TEST_ASSERT(digital.origin == link.avatar && digital.target == shell && length(digital.elements) == 1, "Coincident projection missing marker.")
	TEST_ASSERT(!cyberspace_node_is_adjacent(operator, server), "Cross-floor action allowed.")
	node.roll_connection_alarm(operator, shell, FALSE)
	TEST_ASSERT(node.get_ice().alarm_triggered && length(operator.cyberspace_intrusion_traces) == 2, "Loud connection omitted an alarm.")
	qdel(server)
	qdel(shell)
	TEST_ASSERT(!length(operator.cyberspace_intrusion_traces), "Dead endpoints left visible beams.")

/datum/unit_test/cp13_cyber_action_inspection/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/obj/item/clothing/shoes/cyberpunk/boots = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	operator.put_in_hands(boots)
	TEST_ASSERT_EQUAL(boots.click_alt_secondary(operator), CLICK_ACTION_SUCCESS, "Alt RMB failed to inspect a modular item.")
	operator.set_combat_mode(TRUE)
	TEST_ASSERT_EQUAL(boots.click_alt_secondary(operator), CLICK_ACTION_SUCCESS, "Fight mode refused item inspection.")

/// Timed clicks use the avatar for reach and the operator's current skill for duration.
/datum/unit_test/cp13_cyber_node_session/Run()
	var/mob/living/carbon/human/operator = cp13_demon_subject()
	var/obj/machinery/rnd/server/server = allocate(__IMPLIED_TYPE__, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, server)
	node.add_object(server)
	var/datum/cyberspace_session/link = allocate(__IMPLIED_TYPE__, operator)
	operator.cyberspace_session = link
	link.active = TRUE
	var/turf/destination = SScyberspace.get_layer().origin_turf
	link.avatar = allocate(/mob/eye/cyberspace_avatar, destination)
	link.avatar.body_ref = WEAKREF(operator)
	var/obj/effect/cyberspace_node_shell/shell = allocate(__IMPLIED_TYPE__, destination, node)
	var/obj/effect/cyberspace_object_trace/trace = allocate(__IMPLIED_TYPE__, destination, server, node)
	var/list/params = list("target_ref" = REF(server))
	var/old_delay = node.get_cyber_attack_time(operator)
	var/old_chance = node.get_stealth_alarm_chance(operator)
	operator.mind.add_cyberdemon_skill_modifier(SKILL_HACKING, 4, 60 SECONDS)
	TEST_ASSERT(node.get_cyber_attack_time(operator) < old_delay && node.get_stealth_alarm_chance(operator) <= old_chance, "Skill boost did not affect node timing or detection.")
	operator.set_combat_mode(TRUE)
	TEST_ASSERT(cyberspace_node_ui_act("connect", null, null, operator, node, shell, shell.name), "Timed connection failed.")
	TEST_ASSERT(link.is_connected_to_node(node) && node.get_ice().alarm_triggered, "Loud connection had no effect.")
	var/datum/cyber_ice/defense = node.get_object_ice(server)
	var/initial_reserve = defense.current_reserve
	var/node_reserve = node.get_ice().current_reserve
	TEST_ASSERT(cyberspace_node_ui_act("attack_object", params, null, operator, node, trace, trace.name), "TRACE attack failed.")
	TEST_ASSERT(defense.current_reserve < initial_reserve && defense.alarm_triggered, "TRACE damage or alarm missing.")
	TEST_ASSERT_EQUAL(node.get_ice().current_reserve, node_reserve, "TRACE leaked damage into the node.")
	TEST_ASSERT(cyberspace_node_ui_act("attack", null, null, operator, node, shell, shell.name), "NODE attack failed.")
	TEST_ASSERT(node.get_ice().current_reserve < node_reserve, "NODE damage missing.")
	TEST_ASSERT(!link.attack_token, "Attack left a stale token.")
	TEST_ASSERT(link.start_cyber_attack(trace), "Could not start cancellable action.")
	TEST_ASSERT(cyberspace_node_ui_act("attack_object", params, null, operator, node, trace, trace.name) && !link.attack_token, "Repeated click did not cancel.")

/// A perk is tested in isolation first, then in normal purchase order. Rank zero must not leak effects.
/datum/unit_test/cp13_sk_perk_ranks/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/datum/mind/player = actor.mind
	var/physical_count = 0
	var/professional_count = 0
	for(var/branch in GLOB.skill_types)
		var/datum/skill/skill = GetSkillRef(branch)
		if(!skill?.is_character_skill() || !skill.uses_perks())
			continue
		var/physical = skill.skill_kind == CHARACTER_SKILL_KIND_PHYSICAL
		var/ranks = physical ? PHYSICAL_PERK_MAX_RANK : PROFESSIONAL_PERK_MAX_RANK
		if(physical)
			physical_count++
		else
			professional_count++
		TEST_ASSERT_EQUAL(length(skill.perks), physical ? PHYSICAL_SKILL_MAX_LEVEL : PROFESSIONAL_SKILL_MAX_LEVEL, "[branch] missing perk.")
		player.set_character_skill_level(branch, 0, free = TRUE)
		for(var/datum/skill_perk/perk as anything in skill.perks)
			var/index = perk.index
			TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_perk_bonus(branch, index), 0, "Untrained [perk.type] already applies.")
			TEST_ASSERT_EQUAL(perk.can_set_rank(player, 1, free = TRUE), !physical || index == 1, "Wrong purchase order for [perk.type].")
			TEST_ASSERT(!perk.can_set_rank(player, ranks + 1, free = TRUE, allow_sequence_break = TRUE), "Invalid rank accepted by [perk.type].")
			TEST_ASSERT_EQUAL(length(perk.effectiveness_values), ranks, "[perk.type] has missing effects.")
			for(var/rank in 1 to ranks)
				TEST_ASSERT(player.set_character_perk_rank(branch, index, rank, free = TRUE, allow_sequence_break = TRUE), "Cannot set [perk.type] to [rank].")
				TEST_ASSERT_EQUAL(player.get_character_skill_level(branch), 1, "Ranks counted as separate skills.")
				TEST_ASSERT_EQUAL(player.get_character_skill_spent_points(branch), rank, "Incorrect spend on [perk.type].")
				TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_perk_bonus(branch, index), perk.effectiveness_values[rank], "[perk.type] did not apply rank [rank].")
				TEST_ASSERT(!findtext(perk.get_description(rank), "{value"), "Unresolved effect text for [perk.type].")
				for(var/effect_key in perk.effectiveness_by_key)
					var/list/values = perk.effectiveness_by_key[effect_key]
					TEST_ASSERT_EQUAL(length(values), ranks, "Missing [effect_key] in [perk.type].")
					TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_perk_bonus(branch, index, effect_key), values[rank], "Wrong keyed effect for [perk.type].")
			TEST_ASSERT(player.set_character_perk_rank(branch, index, 0, free = TRUE), "Could not reset [perk.type].")
			TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_perk_bonus(branch, index), 0, "[perk.type] persisted after removal.")
			for(var/effect_key in perk.effectiveness_by_key)
				TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_perk_bonus(branch, index, effect_key), 0, "Stale [effect_key] for [perk.type].")
		for(var/index in 1 to length(skill.perks))
			TEST_ASSERT(player.set_character_perk_rank(branch, index, 1, free = TRUE), "[branch] failed in order.")
			TEST_ASSERT_EQUAL(player.get_character_skill_level(branch), index, "[branch] progression skipped a level.")
		if(physical)
			TEST_ASSERT(!player.set_character_perk_rank(branch, 1, 0, free = TRUE), "Cannot remove a prerequisite.")
		player.set_character_skill_level(branch, 0, free = TRUE)
		TEST_ASSERT_EQUAL(player.get_character_skill_spent_points(branch), 0, "[branch] did not reset.")
	TEST_ASSERT_EQUAL(physical_count, 24, "Check the physical skill roster.")
	TEST_ASSERT_EQUAL(professional_count, 11, "Check the professional skill roster.")

/datum/unit_test/cp13_sk_neck_theft/Run()
	var/mob/living/carbon/human/thief = cp13_demon_subject()
	var/mob/living/carbon/human/victim = cp13_demon_subject()
	victim.forceMove(get_step(thief, EAST))
	var/obj/item/organ/cyberimp/brain/neural_interface/port = victim.get_neural_interface()
	var/obj/item/organ/brain/brain = victim.get_organ_slot(ORGAN_SLOT_BRAIN)
	var/obj/item/skillchip/wine_taster/skill = allocate(__IMPLIED_TYPE__)
	var/obj/item/cyberdemon_disk/shard = allocate(__IMPLIED_TYPE__)
	var/obj/item/clothing/neck/tie/tie = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(victim.equip_to_slot_if_possible(tie, ITEM_SLOT_NECK), "Could not equip a neck accessory.")
	TEST_ASSERT(victim.put_in_active_hand(skill) && port.install_neural_chip(victim) && HAS_TRAIT(victim, TRAIT_WINE_TASTER), "No skillchip effect.")
	TEST_ASSERT(victim.put_in_active_hand(shard) && port.install_neural_chip(victim), "Could not install a shard.")
	shard.stored_net_data = 17
	victim.set_body_position(LYING_DOWN)
	thief.zone_selected = BODY_ZONE_PRECISE_NECK
	thief.set_character_skill_level(SKILL_THEFT, 6, free = TRUE)
	cp13_sk_train(thief, SKILL_THEFT)
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_SEARCH)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Neck search failed.")
	TEST_ASSERT_EQUAL(length(thief.sleight_attempt.neck_chips()), 2, "Search missed one of the two chip types.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(brain.get_used_skillchip_slots() == 2 && !thief.get_active_held_item(), "Search removed a chip.")

	thief.set_cp13_sleight_mode(CP13_SLEIGHT_STEAL)
	skill.removable = FALSE
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim) && thief.sleight_attempt.loot == shard, "Nonremovable chip or accessory took priority.")
	TEST_ASSERT(port.eject_neural_chip(victim, REF(shard)), "Victim could not unplug the shard.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(victim.is_holding(shard) && !thief.get_active_held_item(), "Stole a disconnected chip or switched targets.")
	TEST_ASSERT(port.install_neural_chip(victim), "Could not reinsert the shard.")
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Could not steal the shard.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(thief.get_active_held_item() == shard && shard.stored_net_data == 17 && !shard.is_connected_to_memory(victim), "Shard transfer lost data or left access.")
	TEST_ASSERT(skill.is_active() && brain.get_used_skillchip_slots() == 1, "Shard theft affected the other chip.")
	thief.dropItemToGround(shard)

	skill.removable = TRUE
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim) && thief.sleight_attempt.loot == skill, "Could not target skillchip.")
	victim.covered_slots |= HIDENECK
	thief.sleight_attempt.finish()
	TEST_ASSERT(skill.is_active() && !thief.get_active_held_item(), "Theft ignored new neck coverage.")
	victim.covered_slots &= ~HIDENECK
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Could not steal skillchip.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(thief.get_active_held_item() == skill && !skill.is_active() && !HAS_TRAIT(victim, TRAIT_WINE_TASTER), "Skillchip remained active after theft.")
	TEST_ASSERT(!brain.get_used_skillchip_slots() && victim.get_item_by_slot(ITEM_SLOT_NECK) == tie, "Wrong slot freed.")
	thief.dropItemToGround(skill)

	var/mob/living/carbon/human/guest = cp13_demon_subject()
	var/obj/item/cyberspace_engram_chip/engram = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(engram.bind_body(guest, guest) && victim.put_in_active_hand(engram) && engram.connect_host(victim), "Could not install engram.")
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Could not steal engram.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(thief.get_active_held_item() == engram && !port.engram_chip && !guest.engram_link && !guest.remote_control, "Stolen engram retained host control.")
	thief.dropItemToGround(engram)
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim) && thief.sleight_attempt.loot == tie, "Empty port still blocked the neck accessory.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(thief.get_active_held_item() == tie && victim.get_neural_interface() == port, "Theft removed the implant.")

/datum/unit_test/cp13_sk_theft/Run()
	var/mob/living/carbon/human/thief = cp13_demon_subject()
	var/mob/living/carbon/human/victim = cp13_demon_subject()
	victim.forceMove(get_step(thief, EAST))
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__)
	var/obj/item/wrench/tool = allocate(__IMPLIED_TYPE__, bag)
	var/obj/item/clothing/under/color/grey/uniform = allocate(__IMPLIED_TYPE__)
	var/obj/item/screwdriver/loot = allocate(__IMPLIED_TYPE__)
	victim.equip_to_slot_if_possible(bag, ITEM_SLOT_SHOULDER_LEFT)
	victim.equip_to_slot_if_possible(uniform, ITEM_SLOT_ICLOTHING)
	victim.equip_to_slot_if_possible(loot, ITEM_SLOT_LPOCKET)
	var/datum/strippable_item/mob_item_slot/shoulder_left/pack = allocate(__IMPLIED_TYPE__)
	var/datum/strippable_item/mob_item_slot/pocket/left/pocket = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(pack.get_item(victim) == bag && pocket.get_item(victim) == loot, "Theft fixture could not equip items.")
	thief.set_character_skill_level(SKILL_THEFT, 0, free = TRUE)
	TEST_ASSERT(pack.try_unequip(victim, thief), "Ordinary stripping still needs Master.")
	TEST_ASSERT_EQUAL(pocket.get_obscuring(victim, thief), STRIPPABLE_OBSCURING_HIDDEN, "Pocket preview leaked.")
	thief.mind.set_attribute_value(ATTRIBUTE_DEXTERITY, 5)
	TEST_ASSERT_EQUAL(thief.cp13_sleight_time(FALSE), 15, "Wrong careful delay at DEX 5.")
	TEST_ASSERT_EQUAL(thief.cp13_quick_theft_chance(), 40, "Wrong quick chance at DEX 5.")
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_SEARCH)
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Novice could search.")
	thief.zone_selected = BODY_ZONE_L_LEG
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_STEAL)
	victim.set_body_position(LYING_DOWN)
	ADD_TRAIT(loot, TRAIT_NO_STRIP, "theft_test")
	TEST_ASSERT(!pocket.start_unequip(victim, thief), "Pocket ignored NO_STRIP.")
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Sleight ignored NO_STRIP.")
	REMOVE_TRAIT(loot, TRAIT_NO_STRIP, "theft_test")
	COOLDOWN_RESET(thief, sleight_cooldown)
	thief.MiddleMouseDownOn(victim, "middle=1")
	thief.MiddleMouseUpOn(victim, "middle=1")
	TEST_ASSERT(thief.sleight_attempt?.loot == loot, "Novice should steal blind after the full delay.")
	TEST_ASSERT_EQUAL(loot.loc, victim, "Novice skipped the delay.")
	sleep(2 SECONDS)
	TEST_ASSERT(thief.get_active_held_item() == loot && !pocket.get_item(victim), "Timed pocket transfer failed.")
	TEST_ASSERT(!thief.sleight_attempt, "Timed theft did not release its state.")
	thief.dropItemToGround(loot)
	victim.equip_to_slot_if_possible(loot, ITEM_SLOT_LPOCKET)
	thief.set_character_skill_level(SKILL_THEFT, 6, free = TRUE)
	TEST_ASSERT_EQUAL(pocket.get_obscuring(victim, thief), STRIPPABLE_OBSCURING_HIDDEN, "Strip menu leaked a pocket to a thief.")
	TEST_ASSERT_EQUAL(thief.cp13_sleight_time(FALSE), 10, "Pro I should be 50% faster.")
	thief.zone_selected = BODY_ZONE_CHEST
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Search I reached inside a backpack.")
	cp13_sk_train(thief, SKILL_THEFT)
	TEST_ASSERT_EQUAL(thief.cp13_sleight_time(FALSE), 7.5, "Pro III should double speed.")
	thief.mind.set_attribute_value(ATTRIBUTE_DEXTERITY, 13)
	TEST_ASSERT_EQUAL(thief.cp13_quick_theft_chance(), 100, "DEX 13 must guarantee a clean extraction.")
	thief.mind.set_attribute_value(ATTRIBUTE_DEXTERITY, 20)
	TEST_ASSERT_EQUAL(thief.cp13_sleight_time(FALSE), 3, "The careful action must retain a 0.3 second floor.")
	COOLDOWN_RESET(thief, sleight_cooldown)
	bag.atom_storage.locked = TRUE
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Locked storage leaked its contents.")
	bag.atom_storage.locked = FALSE
	COOLDOWN_RESET(thief, sleight_cooldown)
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_SEARCH)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Could not search a bag.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(tool.loc == bag && !thief.get_active_held_item(), "Search took an item.")
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_STEAL)
	COOLDOWN_RESET(thief, sleight_cooldown)
	thief.MiddleMouseDownOn(victim, "middle=1")
	TEST_ASSERT(thief.sleight_attempt?.loot == tool, "Chose the entire bag instead of the wrench.")
	thief.MiddleMouseUpOn(victim, "middle=1")
	TEST_ASSERT(thief.get_active_held_item() == tool && pack.get_item(victim) == bag, "Quick theft removed the wrong object.")
	thief.dropItemToGround(tool)
	thief.zone_selected = BODY_ZONE_R_LEG
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Quick theft ignored cooldown.")
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim) && thief.sleight_attempt.loot == loot, "Right leg did not include left pocket.")
	victim.dropItemToGround(loot)
	victim.equip_to_slot_if_possible(tool, ITEM_SLOT_LPOCKET)
	thief.MiddleMouseUpOn(victim, "middle=1")
	thief.sleight_attempt?.finish()
	TEST_ASSERT(!thief.get_active_held_item() && tool.loc == victim, "Swapped loot was silently retargeted.")
	COOLDOWN_RESET(thief, sleight_cooldown)
	thief.zone_selected = BODY_ZONE_CHEST
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Failed to plan a theft of an empty bag.")
	var/obj/item/screwdriver/replacement = allocate(__IMPLIED_TYPE__, bag)
	thief.sleight_attempt.finish()
	TEST_ASSERT(!thief.get_active_held_item() && replacement.loc == bag && pack.get_item(victim) == bag, "A newly loaded bag was stolen.")
	thief.set_cp13_sleight_mode(NONE)

/datum/unit_test/cp13_sk_weapon_ranks/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/obj/item/knife/knife = allocate(__IMPLIED_TYPE__, actor)
	var/obj/item/gun/ballistic/rifle/cyberpunk/marksman/gun = allocate(__IMPLIED_TYPE__, actor)
	var/count = 0
	for(var/branch in GLOB.skill_types)
		var/datum/skill/skill = GetSkillRef(branch)
		if(skill?.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
			continue
		count++
		var/ranged = branch in list(SKILL_LIGHT_RANGED, SKILL_MEDIUM_RANGED, SKILL_HEAVY_RANGED, SKILL_PRECISE_RANGED)
		var/obj/item/weapon = ranged ? gun : knife
		weapon.cyberpunk_weapon_skill = branch
		actor.set_character_skill_level(branch, 0, free = TRUE)
		var/base_damage = actor.get_cyberpunk_weapon_damage_multiplier(weapon)
		var/base_delay = actor.get_cyberpunk_weapon_cooldown_multiplier(weapon)
		for(var/rank in 0 to WEAPON_SKILL_MAX_LEVEL)
			TEST_ASSERT(actor.set_character_skill_level(branch, rank, free = TRUE), "Cannot set [branch] to [rank].")
			TEST_ASSERT_EQUAL(actor.get_character_skill_level(branch), rank, "[branch] did not take effect.")
			TEST_ASSERT(abs(actor.get_cyberpunk_weapon_damage_multiplier(weapon) - base_damage * (1 + rank * 0.1)) < 0.001, "Wrong [branch] damage at [rank].")
			TEST_ASSERT(abs(actor.get_cyberpunk_weapon_cooldown_multiplier(weapon) - base_delay * (1 - rank * 0.05)) < 0.001, "Wrong [branch] cooldown at [rank].")
			TEST_ASSERT_EQUAL(actor.get_weapon_skill_defense_break_bonus(branch), 5 * rank, "Wrong [branch] defense break.")
			if(ranged)
				var/obj/item/ammo_casing/casing = allocate(/obj/item/ammo_casing, gun)
				var/obj/projectile/bullet/bullet = allocate(__IMPLIED_TYPE__, casing)
				bullet.damage = 20
				casing.loaded_projectile = bullet
				casing.ready_proj(get_turf(actor), actor, FALSE, "", gun)
				TEST_ASSERT(abs(bullet.damage - 20 * gun.projectile_damage_multiplier * gun.get_cyberpunk_synergy_multiplier(actor) * (1 + rank * 0.1)) < 0.001, "Shot did not carry [branch] damage at [rank].")
				TEST_ASSERT_EQUAL(bullet.cyberpunk_defense_break, rank * 5, "Shot did not carry [branch] defense break.")
		actor.set_character_skill_level(branch, 0, free = TRUE)
	TEST_ASSERT_EQUAL(count, 13, "Check weapon categories.")

/// Compare the same character and equipment before training, at full rank and after a respec.
/datum/unit_test/proc/cp13_sk_train(mob/living/actor, branch)
	var/datum/skill/skill = GetSkillRef(branch)
	var/rank = skill.skill_kind == CHARACTER_SKILL_KIND_PHYSICAL ? PHYSICAL_PERK_MAX_RANK : PROFESSIONAL_PERK_MAX_RANK
	for(var/datum/skill_perk/perk as anything in skill.perks)
		TEST_ASSERT(actor.set_character_perk_rank(branch, perk.index, rank, free = TRUE), "Failed to train [perk.type].")

/datum/unit_test/cp13_sk_physical/Run()
	var/mob/living/carbon/human/actor = cp13_demon_subject()
	var/obj/item/knife/knife = allocate(__IMPLIED_TYPE__, actor)
	var/obj/item/gun/ballistic/rifle/cyberpunk/marksman/gun = allocate(__IMPLIED_TYPE__, actor)
	gun.w_class = WEIGHT_CLASS_BULKY
	var/datum/cyberpunk_cohort/team = allocate(__IMPLIED_TYPE__, actor)

	var/punch = actor.get_cyberpunk_unarmed_damage_multiplier()
	cp13_sk_train(actor, SKILL_POWER_UNARMED)
	TEST_ASSERT(actor.get_cyberpunk_unarmed_damage_multiplier() > punch, "POWER_UNARMED failed to change punch.")
	actor.set_character_skill_level(SKILL_POWER_UNARMED, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_unarmed_damage_multiplier(), punch, "POWER_UNARMED survived a respec.")

	var/heavy = actor.get_cyberpunk_weapon_damage_multiplier(gun)
	cp13_sk_train(actor, SKILL_HEAVY_WEAPON)
	TEST_ASSERT(actor.get_cyberpunk_weapon_damage_multiplier(gun) > heavy, "HEAVY_WEAPON failed to change heavy.")
	actor.set_character_skill_level(SKILL_HEAVY_WEAPON, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_weapon_damage_multiplier(gun), heavy, "HEAVY_WEAPON survived a respec.")

	var/grab = actor.get_cyberpunk_grapple_power_damage_multiplier()
	cp13_sk_train(actor, SKILL_GRAPPLING)
	TEST_ASSERT(actor.get_cyberpunk_grapple_power_damage_multiplier() > grab, "GRAPPLING failed to change grab.")
	actor.set_character_skill_level(SKILL_GRAPPLING, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_grapple_power_damage_multiplier(), grab, "GRAPPLING survived a respec.")

	var/injuries = actor.get_cyberpunk_incoming_damage_multiplier(BRUTE)
	cp13_sk_train(actor, SKILL_FORTITUDE)
	TEST_ASSERT(actor.get_cyberpunk_incoming_damage_multiplier(BRUTE) < injuries, "FORTITUDE failed to change injuries.")
	actor.set_character_skill_level(SKILL_FORTITUDE, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_incoming_damage_multiplier(BRUTE), injuries, "FORTITUDE survived a respec.")

	var/interval = actor.get_cyberpunk_fast_unarmed_attack_cooldown()
	cp13_sk_train(actor, SKILL_FAST_UNARMED)
	TEST_ASSERT(actor.get_cyberpunk_fast_unarmed_attack_cooldown() < interval, "FAST_UNARMED failed to change interval.")
	actor.set_character_skill_level(SKILL_FAST_UNARMED, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_fast_unarmed_attack_cooldown(), interval, "FAST_UNARMED survived a respec.")

	var/delay = actor.get_cyberpunk_weapon_cooldown_multiplier(knife)
	cp13_sk_train(actor, SKILL_LIGHT_WEAPON)
	TEST_ASSERT(actor.get_cyberpunk_weapon_cooldown_multiplier(knife) < delay, "LIGHT_WEAPON failed to change delay.")
	actor.set_character_skill_level(SKILL_LIGHT_WEAPON, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_weapon_cooldown_multiplier(knife), delay, "LIGHT_WEAPON survived a respec.")

	var/climb = actor.get_cyberpunk_acrobatics_climb_duration()
	TEST_ASSERT(actor.get_cyberpunk_acrobatics_climb_duration(changing_floor = TRUE) > 0, "Novice scaled a floor instantly.")
	cp13_sk_train(actor, SKILL_ACROBATICS)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_acrobatics_climb_duration(changing_floor = TRUE), 0, "Acrobatics VI did not remove the vertical delay.")
	TEST_ASSERT(actor.get_cyberpunk_acrobatics_climb_duration() < climb, "ACROBATICS failed to change climb.")
	actor.set_character_skill_level(SKILL_ACROBATICS, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_acrobatics_climb_duration(), climb, "ACROBATICS survived a respec.")

	var/dodge = actor.get_cyberpunk_skill_stamina_cost_multiplier("dodge")
	cp13_sk_train(actor, SKILL_EVASION)
	TEST_ASSERT(actor.get_cyberpunk_skill_stamina_cost_multiplier("dodge") < dodge, "EVASION failed to change dodge.")
	actor.set_character_skill_level(SKILL_EVASION, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_stamina_cost_multiplier("dodge"), dodge, "EVASION survived a respec.")

	var/accuracy = actor.get_cyberpunk_melee_precision_accuracy(null, TRUE)
	cp13_sk_train(actor, SKILL_PRECISE_UNARMED)
	TEST_ASSERT(actor.get_cyberpunk_melee_precision_accuracy(null, TRUE) > accuracy, "PRECISE_UNARMED failed to change accuracy.")
	actor.set_character_skill_level(SKILL_PRECISE_UNARMED, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_melee_precision_accuracy(null, TRUE), accuracy, "PRECISE_UNARMED survived a respec.")
	TEST_ASSERT(!actor.can_cyberpunk_move_while_aiming(gun) && !actor.can_cyberpunk_precise_weapon_disarm(knife, "pierce"), "Novice received precision perks.")

	var/aim = actor.get_cyberpunk_gunpoint_range(gun)
	cp13_sk_train(actor, SKILL_PRECISE_WEAPON)
	TEST_ASSERT(actor.get_cyberpunk_gunpoint_range(gun) > aim, "PRECISE_WEAPON failed to change aim.")
	TEST_ASSERT(actor.can_cyberpunk_move_while_aiming(gun), "Trained aim still locks movement.")
	TEST_ASSERT(actor.can_cyberpunk_precise_weapon_disarm(knife, "pierce") && !actor.can_cyberpunk_precise_weapon_disarm(knife, null), "Disarm requires a charged attack.")
	actor.prime_cyberpunk_precise_followup()
	TEST_ASSERT_EQUAL(actor.consume_cyberpunk_precise_followup(), 100, "Missing follow-up.")
	TEST_ASSERT_EQUAL(actor.consume_cyberpunk_precise_followup(), 0, "One hit boosted multiple attacks.")
	actor.set_character_skill_level(SKILL_PRECISE_WEAPON, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_gunpoint_range(gun), aim, "PRECISE_WEAPON survived a respec.")

	var/pierce = actor.get_cyberpunk_weakness_armor_ignore_chance()
	cp13_sk_train(actor, SKILL_WEAKNESS_ANALYSIS)
	TEST_ASSERT(actor.get_cyberpunk_weakness_armor_ignore_chance() > pierce, "WEAKNESS_ANALYSIS failed to change pierce.")
	actor.set_character_skill_level(SKILL_WEAKNESS_ANALYSIS, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_weakness_armor_ignore_chance(), pierce, "WEAKNESS_ANALYSIS survived a respec.")

	var/parry = actor.get_cyberpunk_skill_stamina_cost_multiplier("parry")
	cp13_sk_train(actor, SKILL_CONCENTRATION)
	TEST_ASSERT(actor.get_cyberpunk_skill_stamina_cost_multiplier("parry") < parry, "CONCENTRATION failed to change parry.")
	actor.set_character_skill_level(SKILL_CONCENTRATION, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_stamina_cost_multiplier("parry"), parry, "CONCENTRATION survived a respec.")

	var/needs = actor.get_cyberpunk_survival_need_drain_multiplier()
	cp13_sk_train(actor, SKILL_SURVIVAL)
	TEST_ASSERT(actor.get_cyberpunk_survival_need_drain_multiplier() < needs, "SURVIVAL failed to change needs.")
	actor.set_character_skill_level(SKILL_SURVIVAL, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_survival_need_drain_multiplier(), needs, "SURVIVAL survived a respec.")

	var/penalty = actor.get_cyberpunk_endurance_stamina_penalty_multiplier()
	cp13_sk_train(actor, SKILL_ENDURANCE)
	TEST_ASSERT(actor.get_cyberpunk_endurance_stamina_penalty_multiplier() < penalty, "ENDURANCE failed to change penalty.")
	actor.set_character_skill_level(SKILL_ENDURANCE, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_endurance_stamina_penalty_multiplier(), penalty, "ENDURANCE survived a respec.")

	var/recovery = actor.get_cyberpunk_stamina_energy_reserve_recovery()
	cp13_sk_train(actor, SKILL_ATHLETICS)
	TEST_ASSERT(actor.get_cyberpunk_stamina_energy_reserve_recovery() > recovery, "ATHLETICS failed to change recovery.")
	actor.set_character_skill_level(SKILL_ATHLETICS, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_stamina_energy_reserve_recovery(), recovery, "ATHLETICS survived a respec.")

	var/pain = actor.get_cyberpunk_chromity_overload_pain(20)
	cp13_sk_train(actor, SKILL_COMPATIBILITY)
	TEST_ASSERT(actor.get_cyberpunk_chromity_overload_pain(20) < pain, "COMPATIBILITY failed to change pain.")
	actor.set_character_skill_level(SKILL_COMPATIBILITY, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_chromity_overload_pain(20), pain, "COMPATIBILITY survived a respec.")

	var/stealth = actor.get_stealth_skill_bonus()
	cp13_sk_train(actor, SKILL_STEALTH)
	TEST_ASSERT(actor.get_stealth_skill_bonus() > stealth, "STEALTH failed to change stealth.")
	actor.set_character_skill_level(SKILL_STEALTH, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_stealth_skill_bonus(), stealth, "STEALTH survived a respec.")

	var/capacity = team.get_capacity()
	var/mob/living/carbon/human/ally = cp13_demon_subject()
	team.add_member(ally)
	TEST_ASSERT(!ally.has_cyberpunk_cohort_unconscious_protection(), "Novice protected cohort members.")
	cp13_sk_train(actor, SKILL_INSPIRATION)
	TEST_ASSERT(ally.has_cyberpunk_cohort_unconscious_protection(), "Inspiration VI did not protect a cohort member.")
	TEST_ASSERT(team.get_capacity() > capacity, "INSPIRATION failed to change capacity.")
	actor.set_character_skill_level(SKILL_INSPIRATION, 0, free = TRUE)
	TEST_ASSERT_EQUAL(team.get_capacity(), capacity, "INSPIRATION survived a respec.")
	TEST_ASSERT(!ally.has_cyberpunk_cohort_unconscious_protection(), "Protection persisted after respec.")

	var/list/observations = list("Start")
	actor.examining(ally, observations)
	TEST_ASSERT(!findtext(jointext(observations, " "), "Настроение"), "Novice could read mood.")
	for(var/rank in 1 to 3)
		actor.set_character_perk_rank(SKILL_STYLE, 2, rank, free = TRUE, allow_sequence_break = TRUE)
		actor.set_character_perk_rank(SKILL_STYLE, 4, rank, free = TRUE, allow_sequence_break = TRUE)
		observations = list("Start")
		actor.examining(ally, observations)
		var/description = jointext(observations, " ")
		TEST_ASSERT(findtext(description, "Настроение"), "Style II lost mood at rank [rank].")
		TEST_ASSERT_EQUAL(!!findtext(description, "Голод"), rank >= 2, "Wrong hunger unlock.")
		TEST_ASSERT_EQUAL(!!findtext(description, "Жажда"), rank >= 2, "Wrong thirst unlock.")
		TEST_ASSERT_EQUAL(!!findtext(description, "Усталость"), rank >= 2, "Wrong fatigue unlock.")
		TEST_ASSERT_EQUAL(!!findtext(description, "Боль "), rank >= 3, "Wrong pain unlock.")
		TEST_ASSERT_EQUAL(!!findtext(description, "Стресс "), rank >= 3, "Wrong stress unlock.")
		TEST_ASSERT_EQUAL(actor.get_cyberpunk_style_shared_experience(50), 5 * (rank + 1), "Wrong experience share at rank [rank].")
	var/obj/item/organ/brain/brain = ally.get_organ_slot(ORGAN_SLOT_BRAIN)
	ally.stamina = ally.max_stamina
	var/list/pain_states = list("0" = "отсутствует", "19" = "слабая", "20" = "умеренная", "100" = "сильная")
	for(var/amount in pain_states)
		brain.set_organ_pain(text2num(amount))
		observations = list("Start")
		actor.examining(ally, observations)
		var/report = jointext(observations, " ")
		TEST_ASSERT(findtext(report, "Боль [pain_states[amount]]"), "Style II misread pain at [amount].")
		TEST_ASSERT_EQUAL(!!findtext(report, "Стресс заметен"), text2num(amount) >= 20, "Wrong stress at [amount] pain.")
		TEST_ASSERT_EQUAL(ally.has_cyberpunk_physical_stress(), text2num(amount) >= 20, "Stress analyzer disagrees at [amount] pain.")
	brain.set_organ_pain(0)
	ally.stamina = ally.max_stamina * 0.39
	observations = list("Start")
	actor.examining(ally, observations)
	TEST_ASSERT(findtext(jointext(observations, " "), "Стресс заметен"), "Style II missed exhaustion without pain.")
	ally.stamina = ally.max_stamina * 0.4
	ally.set_health(ally.maxHealth * 0.5)
	TEST_ASSERT(!ally.has_cyberpunk_physical_stress(), "False positive at the health and stamina thresholds.")
	ally.set_health(ally.maxHealth * 0.49)
	TEST_ASSERT(ally.has_cyberpunk_physical_stress(), "Stress missed low health without pain.")
	actor.set_character_skill_level(SKILL_STYLE, 0, free = TRUE)
	observations = list("Start")
	actor.examining(ally, observations)
	TEST_ASSERT(!findtext(jointext(observations, " "), "Стресс "), "Style II survived a respec.")
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_style_shared_experience(50), 0, "Style XP survived a respec.")

/datum/unit_test/cp13_sk_intelligence/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/mob/living/target = cp13_demon_subject()
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_DAMAGE
	program.effect_power = 100
	program.cast_time = 5 SECONDS
	var/datum/cyberspace_node/node = allocate(__IMPLIED_TYPE__, actor)

	var/power = program.get_effective_power(actor)
	cp13_sk_train(actor, SKILL_ENHANCED_CODE)
	TEST_ASSERT(program.get_effective_power(actor) > power, "ENHANCED_CODE failed to change power.")
	actor.set_character_skill_level(SKILL_ENHANCED_CODE, 0, free = TRUE)
	TEST_ASSERT_EQUAL(program.get_effective_power(actor), power, "ENHANCED_CODE survived a respec.")

	var/preparation = program.get_effective_cast_time(actor)
	cp13_sk_train(actor, SKILL_FAST_CODE)
	TEST_ASSERT(program.get_effective_cast_time(actor) < preparation, "FAST_CODE failed to change preparation.")
	actor.set_character_skill_level(SKILL_FAST_CODE, 0, free = TRUE)
	TEST_ASSERT_EQUAL(program.get_effective_cast_time(actor), preparation, "FAST_CODE survived a respec.")

	var/damage = node.get_cyber_attack_damage(actor)
	var/attack_time = node.get_cyber_attack_time(actor)
	cp13_sk_train(actor, SKILL_HACKING)
	TEST_ASSERT(node.get_cyber_attack_damage(actor) > damage, "HACKING failed to change damage.")
	TEST_ASSERT(node.get_cyber_attack_time(actor) < attack_time, "HACKING failed to change attack_time.")
	actor.set_character_skill_level(SKILL_HACKING, 0, free = TRUE)
	TEST_ASSERT_EQUAL(node.get_cyber_attack_damage(actor), damage, "HACKING survived a respec.")

	var/list/raw = program.apply_neutralization(actor, target, 100, 100)
	TEST_ASSERT(!raw["blocked"] && raw["power"] == 100 && raw["duration"] == 100, "Novice blocked a daemon.")
	cp13_sk_train(target, SKILL_NEUTRALIZATION)
	var/list/first = program.apply_neutralization(actor, target, 100, 100)
	var/list/second = program.apply_neutralization(actor, target, 100, 100)
	TEST_ASSERT(first["blocked"] && !second["blocked"], "One-shot defense did not enter cooldown.")
	TEST_ASSERT(second["power"] < 100 && second["duration"] < 100, "Passive defense failed on cooldown.")

/datum/unit_test/cp13_sk_professions/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/obj/item/wrench/tool = allocate(__IMPLIED_TYPE__, actor)
	tool.set_resource_quality(3)

	var/scan = actor.get_cyberpunk_medical_scan_time_multiplier(actor)
	var/sterile = actor.get_cyberpunk_surgery_sterility_chance()
	var/self_heal = actor.get_cyberpunk_self_surgery_success_chance(null)
	cp13_sk_train(actor, SKILL_SURGERY)
	TEST_ASSERT(actor.get_cyberpunk_medical_scan_time_multiplier(actor) < scan, "SURGERY failed to change scan.")
	TEST_ASSERT(actor.get_cyberpunk_surgery_sterility_chance() > sterile, "SURGERY failed to change sterile.")
	TEST_ASSERT(actor.get_cyberpunk_self_surgery_success_chance(null) > self_heal, "SURGERY failed to change self_heal.")
	actor.set_character_skill_level(SKILL_SURGERY, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_medical_scan_time_multiplier(actor), scan, "SURGERY survived a respec.")

	var/drift = actor.get_cyberpunk_chemistry_ph_drift_multiplier()
	var/heat = actor.get_cyberpunk_chemistry_overheat_bonus()
	var/speed = actor.get_cyberpunk_chemistry_speed_multiplier()
	var/volume = actor.get_cyberpunk_chemistry_yield_multiplier()
	var/purity = actor.get_cyberpunk_chemistry_purity_range_bonus()
	cp13_sk_train(actor, SKILL_CHEMISTRY)
	TEST_ASSERT(actor.get_cyberpunk_chemistry_ph_drift_multiplier() < drift, "CHEMISTRY failed to change drift.")
	TEST_ASSERT(actor.get_cyberpunk_chemistry_overheat_bonus() > heat, "CHEMISTRY failed to change heat.")
	TEST_ASSERT(actor.get_cyberpunk_chemistry_speed_multiplier() > speed, "CHEMISTRY failed to change speed.")
	TEST_ASSERT(actor.get_cyberpunk_chemistry_yield_multiplier() > volume, "CHEMISTRY failed to change volume.")
	TEST_ASSERT(actor.get_cyberpunk_chemistry_purity_range_bonus() > purity, "CHEMISTRY failed to change purity.")
	actor.set_character_skill_level(SKILL_CHEMISTRY, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_chemistry_ph_drift_multiplier(), drift, "CHEMISTRY survived a respec.")

	var/contact = actor.get_cyberpunk_electric_shock_chance(NONE)
	var/arc = actor.get_cyberpunk_electric_shock_chance(SHOCK_CHAIN)
	var/wiring = actor.get_cyberpunk_electrics_time_multiplier()
	cp13_sk_train(actor, SKILL_ELECTRICS)
	TEST_ASSERT(actor.get_cyberpunk_electric_shock_chance(NONE) < contact, "ELECTRICS failed to change contact.")
	TEST_ASSERT(actor.get_cyberpunk_electric_shock_chance(SHOCK_CHAIN) < arc, "ELECTRICS failed to change arc.")
	TEST_ASSERT(actor.get_cyberpunk_electrics_time_multiplier() < wiring, "ELECTRICS failed to change wiring.")
	actor.set_character_skill_level(SKILL_ELECTRICS, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_electric_shock_chance(NONE), contact, "ELECTRICS survived a respec.")

	var/burn = actor.get_cyberpunk_construction_welding_hazard_chance()
	cp13_sk_train(actor, SKILL_CONSTRUCTION)
	TEST_ASSERT(actor.get_cyberpunk_construction_welding_hazard_chance() < burn, "CONSTRUCTION failed to change burn.")
	actor.set_character_skill_level(SKILL_CONSTRUCTION, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_construction_welding_hazard_chance(), burn, "CONSTRUCTION survived a respec.")
	TEST_ASSERT(!actor.apply_cyberpunk_invention_quality_bonus(tool) && tool.resource_quality == 3, "Novice improved quality.")

	var/repair = actor.get_cyberpunk_item_repair_amount(tool)
	cp13_sk_train(actor, SKILL_INVENTION)
	TEST_ASSERT(actor.get_cyberpunk_item_repair_amount(tool) > repair, "INVENTION failed to change repair.")
	TEST_ASSERT(actor.apply_cyberpunk_invention_quality_bonus(tool) && tool.resource_quality == 5, "Quality should cap at five.")
	actor.set_character_skill_level(SKILL_INVENTION, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_item_repair_amount(tool), repair, "INVENTION survived a respec.")

	var/detail = actor.get_cyberpunk_item_analysis_depth(tool)
	var/diagnostics = actor.get_cyberpunk_analysis_time_multiplier()
	cp13_sk_train(actor, SKILL_ANALYSIS)
	TEST_ASSERT(actor.get_cyberpunk_item_analysis_depth(tool) > detail, "ANALYSIS failed to change detail.")
	TEST_ASSERT(actor.get_cyberpunk_analysis_time_multiplier() < diagnostics, "ANALYSIS failed to change diagnostics.")
	actor.set_character_skill_level(SKILL_ANALYSIS, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_item_analysis_depth(tool), detail, "ANALYSIS survived a respec.")

	var/drill = actor.get_cyberpunk_mining_ore_amount(4, TRUE)
	var/hand = actor.get_cyberpunk_mining_ore_amount(4)
	var/mining = actor.get_cyberpunk_mining_time_multiplier()
	cp13_sk_train(actor, SKILL_MINING)
	TEST_ASSERT(actor.get_cyberpunk_mining_ore_amount(4, TRUE) > drill, "MINING failed to change drill.")
	TEST_ASSERT(actor.get_cyberpunk_mining_ore_amount(4) > hand, "MINING failed to change hand.")
	TEST_ASSERT(actor.get_cyberpunk_mining_time_multiplier() < mining, "MINING failed to change mining.")
	actor.set_character_skill_level(SKILL_MINING, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_mining_ore_amount(4, TRUE), drill, "MINING survived a respec.")

	var/fuel = actor.get_cyberpunk_driving_fuel_multiplier()
	var/acceleration = actor.get_cyberpunk_driving_speed_multiplier()
	var/reaction = actor.get_cyberpunk_driving_reaction_multiplier()
	var/handling = actor.get_cyberpunk_driving_maneuver_multiplier()
	var/braking = actor.get_cyberpunk_driving_brake_multiplier()
	cp13_sk_train(actor, SKILL_DRIVING)
	TEST_ASSERT(actor.get_cyberpunk_driving_fuel_multiplier() < fuel, "DRIVING failed to change fuel.")
	TEST_ASSERT(actor.get_cyberpunk_driving_speed_multiplier() > acceleration, "DRIVING failed to change acceleration.")
	TEST_ASSERT(actor.get_cyberpunk_driving_reaction_multiplier() > reaction, "DRIVING failed to change reaction.")
	TEST_ASSERT(actor.get_cyberpunk_driving_maneuver_multiplier() > handling, "DRIVING failed to change handling.")
	TEST_ASSERT(actor.get_cyberpunk_driving_brake_multiplier() > braking, "DRIVING failed to change braking.")
	actor.set_character_skill_level(SKILL_DRIVING, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_driving_fuel_multiplier(), fuel, "DRIVING survived a respec.")

	var/manual = actor.get_cyberpunk_cooking_manual_time_multiplier()
	var/machine = actor.get_cyberpunk_cooking_machine_time_multiplier()
	var/quality = actor.get_cyberpunk_cooking_quality_bonus()
	var/ingredients = actor.get_cyberpunk_cooking_resource_save_chance()
	cp13_sk_train(actor, SKILL_COOKING)
	TEST_ASSERT(actor.get_cyberpunk_cooking_manual_time_multiplier() < manual, "COOKING failed to change manual.")
	TEST_ASSERT(actor.get_cyberpunk_cooking_machine_time_multiplier() < machine, "COOKING failed to change machine.")
	TEST_ASSERT(actor.get_cyberpunk_cooking_quality_bonus() > quality, "COOKING failed to change quality.")
	TEST_ASSERT(actor.get_cyberpunk_cooking_resource_save_chance() > ingredients, "COOKING failed to change ingredients.")
	actor.set_character_skill_level(SKILL_COOKING, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_cooking_manual_time_multiplier(), manual, "COOKING survived a respec.")

	var/seed = actor.get_cyberpunk_gardening_planting_time_multiplier()
	var/growth = actor.get_cyberpunk_gardening_growth_multiplier()
	var/care = actor.get_cyberpunk_gardening_care_multiplier()
	var/harvest = actor.get_cyberpunk_gardening_extra_harvest_chance()
	var/mutation = actor.get_cyberpunk_gardening_safe_mutation_chance()
	cp13_sk_train(actor, SKILL_GARDENING)
	TEST_ASSERT(actor.get_cyberpunk_gardening_planting_time_multiplier() < seed, "GARDENING failed to change seed.")
	TEST_ASSERT(actor.get_cyberpunk_gardening_growth_multiplier() > growth, "GARDENING failed to change growth.")
	TEST_ASSERT(actor.get_cyberpunk_gardening_care_multiplier() > care, "GARDENING failed to change care.")
	TEST_ASSERT(actor.get_cyberpunk_gardening_extra_harvest_chance() > harvest, "GARDENING failed to change harvest.")
	TEST_ASSERT(actor.get_cyberpunk_gardening_safe_mutation_chance() > mutation, "GARDENING failed to change mutation.")
	actor.set_character_skill_level(SKILL_GARDENING, 0, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_gardening_planting_time_multiplier(), seed, "GARDENING survived a respec.")

/datum/unit_test/cp13_sk_music/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/mob/living/friend = cp13_demon_subject()
	var/mob/living/outsider = cp13_demon_subject()
	var/datum/cyberpunk_cohort/team = allocate(__IMPLIED_TYPE__, actor)
	team.add_member(friend)
	var/obj/item/instrument/violin/instrument = allocate(__IMPLIED_TYPE__, actor)
	var/datum/song/song = instrument.song
	song.hearing_mobs = list(actor, friend, outsider)
	song.last_cyberpunk_music_perk_pulse = -1 MINUTES
	TEST_ASSERT(!song.pulse_cyberpunk_music_perks(actor), "Novice affected listeners.")
	cp13_sk_train(actor, SKILL_MUSIC)
	song.last_cyberpunk_music_perk_pulse = -1 MINUTES
	TEST_ASSERT(song.pulse_cyberpunk_music_perks(actor), "Music pulse failed.")
	TEST_ASSERT(friend.has_cyberpunk_status_effect("music_cohort") && !friend.has_cyberpunk_status_effect("music_discord"), "Ally did not receive the cohort buff.")
	TEST_ASSERT(!outsider.has_cyberpunk_status_effect("music_cohort") && outsider.has_cyberpunk_status_effect("music_discord"), "Outsider did not receive discord.")
	TEST_ASSERT(!song.pulse_cyberpunk_music_perks(actor), "Immediate second pulse bypassed cooldown.")

/datum/unit_test/cp13_sk_moving_theft/Run()
	var/mob/living/carbon/human/thief = cp13_demon_subject()
	var/mob/living/carbon/human/victim = cp13_demon_subject()
	var/turf/nearby = get_step(thief, EAST)
	var/turf/second = get_step(nearby, EAST)
	victim.forceMove(nearby)
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__)
	victim.equip_to_slot_if_possible(bag, ITEM_SLOT_SHOULDER_LEFT)
	victim.set_body_position(LYING_DOWN)
	thief.zone_selected = BODY_ZONE_CHEST
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_STEAL)
	thief.set_character_skill_level(SKILL_THEFT, 6, free = TRUE)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Master I could not start.")
	victim.forceMove(get_step(thief, NORTH))
	TEST_ASSERT(!thief.sleight_attempt && bag.loc == victim, "Master I followed a moving victim.")
	thief.set_character_perk_rank(SKILL_THEFT, 6, 2, free = TRUE)
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Master II could not start.")
	victim.forceMove(nearby)
	TEST_ASSERT(thief.sleight_attempt, "Master II lost an adjacent moving victim.")
	victim.forceMove(second)
	TEST_ASSERT(!thief.sleight_attempt, "Master II kept contact two tiles away.")
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Master II could start from range.")
	thief.set_character_perk_rank(SKILL_THEFT, 6, 3, free = TRUE)
	var/obj/structure/window/reinforced/fulltile/window = allocate(__IMPLIED_TYPE__, nearby)
	TEST_ASSERT(!thief.begin_cp13_sleight(victim), "Master III reached through glass.")
	qdel(window)
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Master III could not reach two tiles.")
	victim.forceMove(get_step(second, EAST))
	TEST_ASSERT(!thief.sleight_attempt, "Master III retained a target outside reach.")
	victim.forceMove(nearby)
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Could not start after range cancellation.")
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_SEARCH)
	TEST_ASSERT(!thief.sleight_attempt && bag.loc == victim, "Changed mode still stole the backpack.")
	var/datum/cp13_sleight/check = allocate(__IMPLIED_TYPE__, thief, victim)
	check.base_notice = 50
	victim.mind.set_attribute_value(ATTRIBUTE_PERCEPTION, 12)
	victim.set_combat_mode(FALSE)
	victim.setDir(WEST)
	var/front = check.notice_chance(victim)
	victim.setDir(EAST)
	TEST_ASSERT_EQUAL(check.notice_chance(victim), front - 40, "Facing ignored an adjacent thief.")
	victim.mind.set_attribute_value(ATTRIBUTE_PERCEPTION, 10)
	TEST_ASSERT_EQUAL(check.notice_chance(victim), 5, "Rear detection should be capped at the 5% floor.")
	victim.mind.set_attribute_value(ATTRIBUTE_PERCEPTION, 12)
	victim.set_combat_mode(TRUE)
	TEST_ASSERT_EQUAL(check.notice_chance(victim), front - 25, "FIGHT did not add 5 PER.")
	TEST_ASSERT(!check.can_resist(), "Prone target could block.")
	victim.set_body_position(STANDING_UP)
	TEST_ASSERT(check.can_resist(), "Standing victim could not stop theft.")
	var/mob/living/carbon/human/witness = cp13_demon_subject()
	witness.mind.set_attribute_value(ATTRIBUTE_PERCEPTION, 15)
	witness.set_combat_mode(FALSE)
	TEST_ASSERT_EQUAL(check.notice_chance(witness), 31, "Theft did not offset three PER per level plus perk II.")
	thief.stealth_mode = TRUE
	thief.chameleon = 50
	TEST_ASSERT_EQUAL(check.notice_chance(witness), 13, "Cloak bonus missing from visual detection.")
	thief.chameleon = 100
	TEST_ASSERT_EQUAL(check.notice_chance(witness), 5, "The minimum detection chance was not respected.")
	TEST_ASSERT_EQUAL(check.notice_chance(victim), front - 25, "Cloak suppressed contact.")
	thief.stealth_mode = FALSE
	COOLDOWN_RESET(thief, sleight_cooldown)
	victim.set_body_position(LYING_DOWN)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Search could not start.")
	SEND_SIGNAL(thief, COMSIG_MOB_AFTER_APPLY_DAMAGE, 3)
	TEST_ASSERT(!thief.sleight_attempt, "Damage did not interrupt search.")
	thief.set_cp13_sleight_mode(CP13_SLEIGHT_STEAL)
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Could not prepare careful theft.")
	thief.forceMove(get_step(thief, NORTH))
	TEST_ASSERT(thief.sleight_attempt, "Master could not keep moving.")
	sleep(2 SECONDS)
	TEST_ASSERT(thief.get_active_held_item() == bag, "Holding middle mouse to completion failed.")
	thief.dropItemToGround(bag)
	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(victim.put_in_active_hand(tool), "Failed to place item in victim's hand.")
	thief.zone_selected = BODY_ZONE_R_ARM
	COOLDOWN_RESET(thief, sleight_cooldown)
	TEST_ASSERT(thief.begin_cp13_sleight(victim), "Arm selection missed held item.")
	thief.sleight_attempt.finish()
	TEST_ASSERT(thief.get_active_held_item() == tool && !victim.is_holding(tool), "Held theft did not transfer the tool exactly once.")

/datum/unit_test/cp13_sk_giga/Run()
	var/mob/living/actor = cp13_demon_subject()
	actor.set_character_skill_level(SKILL_SURVIVAL, 6, free = TRUE)
	actor.set_character_skill_level(SKILL_FORTITUDE, 6, free = TRUE)
	var/base_resist = actor.get_cyberpunk_knockdown_resist_chance()
	actor.set_character_skill_level(SKILL_INSPIRATION, 6, free = TRUE)
	var/datum/cyberspace_demon/program = allocate(__IMPLIED_TYPE__)
	program.effect = CYBER_DEMON_EFFECT_DAMAGE
	program.effect_power = 100
	var/base_power = program.get_effective_power(actor)
	actor.stamina = max(actor.max_stamina * 0.1, STAMINA_COST_DODGE) * 0.75
	TEST_ASSERT(!actor.can_dodge() && actor.get_cyberpunk_survival_need_drain_multiplier() > 0, "Novice ignored stamina or needs.")
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_charisma_giga_inspiration_multiplier(), 1, "Novice charisma multiplier.")
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/status_id = actor.get_character_giga_perk_status_id(attribute_id)
		TEST_ASSERT(!actor.has_character_giga_perk(attribute_id), "Unexpected [attribute_id] giga perk.")
		actor.mind.grant_character_giga_perk(attribute_id)
		TEST_ASSERT(actor.has_character_giga_perk(attribute_id) && actor.has_cyberpunk_status_effect(status_id), "Missing [attribute_id] effect.")
		switch(attribute_id)
			if(ATTRIBUTE_STRENGTH)
				TEST_ASSERT(actor.get_cyberpunk_knockdown_resist_chance() > base_resist, "Strength did not improve knockdown resistance.")
			if(ATTRIBUTE_DEXTERITY)
				TEST_ASSERT(actor.can_dodge(), "Dexterity did not lower the dodge threshold.")
			if(ATTRIBUTE_PERCEPTION)
				TEST_ASSERT_EQUAL(actor.get_cyberpunk_weakness_critical_damage_multiplier(), 4, "Perception did not double critical damage.")
			if(ATTRIBUTE_INTELLIGENCE)
				TEST_ASSERT(program.get_effective_power(actor) > base_power, "Intelligence did not amplify daemon power.")
			if(ATTRIBUTE_SPIRIT)
				TEST_ASSERT_EQUAL(actor.get_cyberpunk_survival_need_drain_multiplier(), 0, "Spirit did not suppress needs.")
			if(ATTRIBUTE_CHARISMA)
				TEST_ASSERT(actor.get_cyberpunk_charisma_giga_inspiration_multiplier() > 1, "Charisma did not amplify inspiration.")
		actor.mind.revoke_character_giga_perk(attribute_id)
		TEST_ASSERT(!actor.has_character_giga_perk(attribute_id) && !actor.has_cyberpunk_status_effect(status_id), "Stale [attribute_id] effect.")

/datum/unit_test/cp13_sk_dodge/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/mob/living/opponent = cp13_demon_subject()
	opponent.forceMove(get_step(actor, EAST))
	var/obj/item/wrench/tool = allocate(__IMPLIED_TYPE__, opponent)
	actor.stamina = actor.max_stamina
	actor.cyberpunk_dodge_until = world.time + 2 SECONDS
	actor.set_character_skill_level(SKILL_EVASION, 4, free = TRUE)
	TEST_ASSERT(actor.can_cyberpunk_dodge_attack(opponent, UNARMED_ATTACK), "Lost basic dodge.")
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(tool, THROWN_PROJECTILE_ATTACK), "Dodged a thrown tool before Evasion V.")
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(opponent, PROJECTILE_ATTACK), "Dodged a bullet before Evasion V.")
	actor.become_blind("dodge_test")
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(tool, MELEE_ATTACK), "Blind dodge before Evasion V.")
	actor.set_character_skill_level(SKILL_EVASION, 5, free = TRUE)
	TEST_ASSERT(actor.can_cyberpunk_dodge_attack(tool, MELEE_ATTACK), "Evasion V did not allow blind dodges.")
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(tool, THROWN_PROJECTILE_ATTACK), "Throw dodge unlocked at rank one.")
	TEST_ASSERT(actor.try_cyberpunk_successful_dodge_move(opponent), "Rank one should still sidestep.")
	actor.set_character_perk_rank(SKILL_EVASION, 5, 2, free = TRUE)
	TEST_ASSERT(!actor.try_cyberpunk_successful_dodge_move(opponent), "Rank two should hold position.")
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(tool, THROWN_PROJECTILE_ATTACK), "Throw dodge unlocked at rank two.")
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(opponent, PROJECTILE_ATTACK), "Bullet dodge unlocked at rank two.")
	actor.set_character_perk_rank(SKILL_EVASION, 5, 3, free = TRUE)
	TEST_ASSERT(actor.can_cyberpunk_dodge_attack(tool, THROWN_PROJECTILE_ATTACK), "Cannot dodge a throw with Evasion V.")
	TEST_ASSERT(actor.can_cyberpunk_dodge_attack(opponent, PROJECTILE_ATTACK), "Cannot dodge a bullet with Evasion V.")
	TEST_ASSERT(!actor.try_cyberpunk_successful_dodge_move(opponent), "Evasion V forced a sidestep.")
	actor.cure_blind("dodge_test")
	actor.cyberpunk_dodge_until = 0
	TEST_ASSERT(!actor.can_cyberpunk_dodge_attack(tool, MELEE_ATTACK), "Dodge was still active after expiry.")

/datum/unit_test/cp13_sk_rank_scaling/Run()
	var/mob/living/carbon/human/actor = cp13_demon_subject()
	var/obj/item/gun/ballistic/rifle/cyberpunk/marksman/gun = allocate(__IMPLIED_TYPE__, actor)
	var/base_spread = actor.get_cyberpunk_gun_spread_multiplier(gun, moving = TRUE)
	actor.set_character_skill_level(SKILL_WEAKNESS_ANALYSIS, 1, free = TRUE)
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_critical_cooldown(), 10 SECONDS, "Unexpected critical cooldown.")
	TEST_ASSERT_EQUAL(actor.get_cyberpunk_sprint_bonus(1), 0, "Novice got sprint bonus.")
	var/list/reductions = list(33, 66, 100)
	for(var/rank in 1 to 3)
		actor.set_character_perk_rank(SKILL_WEAKNESS_ANALYSIS, 5, rank, free = TRUE, allow_sequence_break = TRUE)
		TEST_ASSERT_EQUAL(actor.get_cyberpunk_critical_cooldown(), 100 - reductions[rank], "Wrong cooldown at rank [rank].")
		actor.set_character_perk_rank(SKILL_ATHLETICS, 4, rank, free = TRUE, allow_sequence_break = TRUE)
		var/threshold = (100 - 20 * rank) / 100
		TEST_ASSERT(abs(actor.get_cyberpunk_sprint_bonus(threshold) - rank * 0.1) < 0.001, "Sprint bonus or threshold failed at rank [rank].")
		TEST_ASSERT_EQUAL(actor.get_cyberpunk_sprint_bonus(threshold - 0.01), 0, "Sprint bonus below threshold.")
		actor.set_character_perk_rank(SKILL_PRECISE_WEAPON, 6, rank, free = TRUE, allow_sequence_break = TRUE)
		TEST_ASSERT_EQUAL(actor.get_cyberpunk_gun_spread_multiplier(gun, moving = FALSE), base_spread, "Moving aim applied while stationary.")
		TEST_ASSERT(abs(actor.get_cyberpunk_gun_spread_multiplier(gun, moving = TRUE) - base_spread * (1 - rank * 0.2)) < 0.001, "Wrong moving spread at rank [rank].")
		actor.set_character_perk_rank(SKILL_COMPATIBILITY, 5, rank, free = TRUE, allow_sequence_break = TRUE)
		TEST_ASSERT_EQUAL(actor.get_cyberpunk_chromity_overload_pain(60), 60 / rank, "Wrong overload pain at rank [rank].")

/datum/unit_test/cp13_sk_music_ranks/Run()
	var/mob/living/actor = cp13_demon_subject()
	var/obj/item/instrument/violin/instrument = allocate(__IMPLIED_TYPE__, actor)
	instrument.force = 10
	for(var/rank in 0 to 4)
		var/mob/living/listener = cp13_demon_subject()
		var/datum/component/style/meter = listener.AddComponent(/datum/component/style)
		var/before = meter.style_points
		actor.set_character_perk_rank(SKILL_MUSIC, 3, rank, free = TRUE)
		actor.set_character_perk_rank(SKILL_MUSIC, 5, rank, free = TRUE)
		var/list/mods = list()
		instrument.pre_attack(listener, actor, list(), mods)
		TEST_ASSERT_EQUAL(CALCULATE_FORCE(instrument, mods), 10 + rank * 5, "Wrong instrument damage at rank [rank].")
		instrument.song.hearing_mobs = list(listener)
		instrument.song.last_cyberpunk_music_perk_pulse = -1 MINUTES
		instrument.song.pulse_cyberpunk_music_perks(actor)
		var/base_points = rank ? 5 + rank * 5 : 0
		// A fresh style meter starts at STYLE_DULL, which applies a 0.9 gain multiplier.
		TEST_ASSERT_EQUAL(actor.get_cyberpunk_skill_perk_bonus(SKILL_MUSIC, 5), base_points, "Wrong base style at rank [rank].")
		TEST_ASSERT(abs(meter.style_points - before - base_points * 0.9) < 0.001, "Wrong style at rank [rank].")

/datum/unit_test/cyberpunk_zone_visits/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/door/airlock/cyberpunk_corporate/visit/entrance
	for(var/obj/machinery/door/airlock/cyberpunk_corporate/visit/door as anything in SSmachines.get_machines_by_type(/obj/machinery/door/airlock/cyberpunk_corporate/visit))
		if(get_cyberpunk_corporate_zone_company(get_area(door)) == CYBERPUNK_CORP_BENN)
			entrance = door
			break
	TEST_ASSERT_NOTNULL(entrance, "Missing Benn entrance.")
	var/area/room = get_area(entrance)
	var/datum/cyb_zone/zone = room.cyb_zone_at(entrance.z)
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
	var/turf/post = get_step(entrance, NORTH)
	var/mob/living/carbon/human/consistent/issuer = allocate(__IMPLIED_TYPE__, post)
	issuer.mind_initialize()
	issuer.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/corporate/benn_representative))
	TEST_ASSERT(company.register_employee(issuer, give_service_chip = FALSE), "Representative not registered.")
	var/mob/living/carbon/human/consistent/visitor = allocate(__IMPLIED_TYPE__, post)
	visitor.mind_initialize()
	visitor.mind.set_assigned_role(SSjob.get_job_type(/datum/job/cyberpunk/city_worker))
	var/original = zone.policy
	zone.policy = "staff"
	var/authorized = zone.can_manage(issuer) && !zone.can_manage(visitor, TRUE) && !zone.issue(visitor, issuer, 5)
	var/denied = !entrance.allowed(visitor) && cyb_visit_violation(visitor, company.id) == "staff"
	var/valid = !zone.issue(issuer, visitor, 60) && zone.issue(issuer, visitor, 5) && entrance.allowed(visitor) && !cyb_visit_violation(visitor, company.id)
	var/datum/cyb_zone/other = room.cyb_zone_at(entrance.z + 1)
	var/local = !other.passes[REF(visitor)] && !other.can_manage(issuer)
	var/renewed = zone.issue(issuer, visitor, 30)
	zone.expire(REF(visitor), world.time + 5 MINUTES)
	renewed = renewed && zone.admits(visitor)
	var/revoked = !zone.revoke(visitor, REF(visitor)) && zone.revoke(issuer, REF(visitor)) && !entrance.allowed(visitor)
	var/expired = zone.issue(issuer, visitor, 15)
	if(expired)
		zone.passes[REF(visitor)]["until"] = world.time
		expired = !entrance.allowed(visitor)
		zone.expire(REF(visitor), world.time)
	zone.policy = "secure"
	var/restricted = !zone.issue(issuer, visitor, 5) && cyb_visit_violation(visitor, company.id) == "secure"
	zone.policy = "guest"
	var/peaceful = !cyb_visit_violation(visitor, company.id)
	visitor.put_in_hands(allocate(/obj/item/knife, visitor))
	var/armed = cyb_visit_violation(visitor, company.id) == "weapon"
	zone.policy = original
	zone.passes -= REF(visitor)
	company.employees -= company.get_employee_key(issuer)
	TEST_ASSERT(authorized && denied, "Staff-only door or issuer permission failed.")
	TEST_ASSERT(valid && local, "Pass must open exactly one zone and silence its guards.")
	TEST_ASSERT(renewed && revoked && expired, "Renewal, revocation or expiry failed.")
	TEST_ASSERT(restricted && peaceful && armed, "Restricted and visitor policies must have different effects.")

	var/area/personal = get_area(run_loc_floor_bottom_left)
	var/datum/weakref/previous = personal.cyb_zone_owner
	issuer.forceMove(run_loc_floor_bottom_left)
	visitor.forceMove(run_loc_floor_bottom_left)
	personal.cyb_zone_owner = WEAKREF(issuer.mind)
	var/datum/cyb_zone/private_zone = personal.cyb_zone_at(issuer.z)
	var/ownership = private_zone.can_manage(issuer) && !private_zone.can_manage(visitor) && !visitor.can_rezone_room(list(run_loc_floor_bottom_left), personal)
	personal.cyb_zone_owner = previous
	TEST_ASSERT(ownership, "Only the creator may reconfigure a personal room.")

/datum/unit_test/cyberpunk_custody/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/turf/start = run_loc_floor_bottom_left
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "police", null, guard_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/officer = allocate(guard_type, start, null, slot)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	var/datum/cyb_booking/first = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(first.prepare(officer, person, "толчок") && first.duration == 5 MINUTES, "First petty offence.")
	person.cyb_petty_history = TRUE
	var/datum/cyb_booking/second = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(second.prepare(officer, person, "карманная кража") && second.duration == 15 MINUTES, "Repeat petty offence.")
	TEST_ASSERT(first.locker != second.locker && first.cell != second.cell, "Two bookings must not share a cabinet or a cell.")
	var/datum/cyb_booking/third = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(!third.prepare(officer, person, "нападение"), "A full jail cannot accept another inmate.")
	qdel(first)
	TEST_ASSERT(third.prepare(officer, person, "попытка угона") && third.duration == 30 MINUTES, "Car offences use the medium term.")
	var/obj/item/card/id/cyberpunk_access/police/badge = allocate(__IMPLIED_TYPE__, start)
	var/obj/item/card/id/cyberpunk_access/benn/pass = allocate(__IMPLIED_TYPE__, start)
	TEST_ASSERT(cyb_evidence_card(badge, null) && !cyb_evidence_card(pass, null), "Only police may unlock police evidence.")
	TEST_ASSERT(cyb_evidence_card(pass, CYBERPUNK_CORP_BENN) && !cyb_evidence_card(pass, CYBERPUNK_CORP_RYAZNOV), "Corporate evidence keys must be isolated.")
	var/obj/structure/closet/secure_closet/cyb_evidence/box = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	var/obj/item/clothing/under/color/grey/uniform = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/screwdriver/tool = allocate(__IMPLIED_TYPE__, person)
	person.equip_to_slot_or_del(uniform, ITEM_SLOT_ICLOTHING)
	person.equip_to_slot_or_del(tool, ITEM_SLOT_LPOCKET)
	person.set_handcuffed(allocate(/obj/item/restraints/handcuffs, person))
	officer.start_pulling(person, supress_message = TRUE)
	var/obj/item/storage/backpack/pack = allocate(/obj/item/storage/backpack, person)
	var/obj/item/modular_computer/pda/terminal = allocate(__IMPLIED_TYPE__, person)
	TEST_ASSERT(person.equip_to_slot_or_del(pack, ITEM_SLOT_SHOULDER_LEFT), "Equip prisoner backpack.")
	TEST_ASSERT(person.equip_to_slot_or_del(terminal, ITEM_SLOT_BELT), "Equip prisoner PDA.")
	TEST_ASSERT(box.store_outfit(person, officer, "нападение"), "Seizure must succeed in contact.")
	TEST_ASSERT(pack.loc == box && terminal.loc == box && !person.wear_shoulder_l && !person.belt, "Seize the backpack and PDA.")
	TEST_ASSERT(tool.loc == box && uniform.loc == box && istype(person.w_uniform, /obj/item/clothing/under/rank/prisoner), "Empty pockets before changing uniforms.")
	TEST_ASSERT(!box.switch_lock(person, pass) && box.switch_lock(officer, badge) && !box.locked && box.switch_lock(officer, badge) && box.locked, "Badge must both lock and unlock.")
	// Benn and Ryaznov each have a second wing on the four-company map.
	var/list/expected_cabinets = list(
		CYBERPUNK_CORP_BENN = 2,
		CYBERPUNK_CORP_RYAZNOV = 2,
		CYBERPUNK_CORP_STARLIGHT = 1,
		CYBERPUNK_CORP_MEDICAL = 1,
	)
	for(var/company in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/list/cabinet_areas = list()
		for(var/obj/structure/closet/secure_closet/cyb_evidence/cabinet as anything in GLOB.cyb_evidence_lockers)
			if(cabinet.company == company)
				var/area/wing = get_area(cabinet)
				TEST_ASSERT_EQUAL(get_cyberpunk_corporate_zone_company(wing), company, "Evidence cabinet outside [company]'s territory.")
				TEST_ASSERT(!(wing in cabinet_areas), "Duplicate evidence cabinet in [wing].")
				cabinet_areas += wing
		TEST_ASSERT_EQUAL(length(cabinet_areas), expected_cabinets[company], "Wrong number of evidence cabinets for [company].")
		TEST_ASSERT(isturf(GLOB.cyb_custody_stops[company]), "Missing exit for [company].")

/datum/unit_test/cyberpunk_witnessed_death/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/turf/start = run_loc_floor_bottom_left
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "police", null, guard_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/officer = allocate(guard_type, start, null, slot)
	var/mob/living/carbon/human/consistent/attacker = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	var/mob/living/carbon/human/consistent/victim = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	victim.cyb_record_injury(attacker, officer)
	TEST_ASSERT_NULL(victim.cyb_injury, "A healthy bystander must not become a murder case.")
	ADD_TRAIT(victim, TRAIT_CRITICAL_CONDITION, TRAIT_SOURCE_UNIT_TESTS)
	victim.cyb_record_injury(attacker, officer)
	TEST_ASSERT_NOTNULL(victim.cyb_injury, "Missing witnessed critical injury.")
	victim.death()
	victim.cyb_review_death()
	var/datum/cyberpunk_law_case/incident = officer.ai_controller.blackboard[BB_CP_LAW_CASE]
	TEST_ASSERT(attacker.cyb_murder_until > world.time && incident?.reason == "убийство" && incident.suspect.resolve() == attacker, "Delayed death must identify the witnessed assailant.")
	TEST_ASSERT_NULL(victim.cyb_injury, "A death must only be processed once.")
	officer.ai_controller.cyb_clear_law_case()

/datum/unit_test/cyberpunk_ward_warning/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/area/ward = GLOB.areas_by_type[/area/cyberpunk/city/corporate/benn/ward]
	var/turf/start
	for(var/turf/open/floor/floor in cyberpunk_area_turfs(ward))
		if(!floor.is_blocked_turf(exclude_mobs = TRUE))
			start = floor
			break
	TEST_ASSERT_NOTNULL(start, "Missing Benn ward.")
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, start)
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/corporate_guard
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "guard", CYBERPUNK_CORP_BENN, guard_type, list(start))
	var/mob/living/carbon/human/cyberpunk_npc/guard = allocate(guard_type, start, CYBERPUNK_CORP_BENN, slot)
	TEST_ASSERT_NULL(cyb_visit_violation(patient, CYBERPUNK_CORP_BENN), "A peaceful patient must not be expelled.")
	patient.stealth_mode = TRUE
	TEST_ASSERT_EQUAL(cyb_visit_violation(patient, CYBERPUNK_CORP_BENN), "cloak", "A detected cloak needs a warning.")
	TEST_ASSERT(!patient.cyb_ignored_warning(guard, "cloak") && patient.cyb_warning_deadline == world.time + 20 SECONDS, "Allow time to comply.")
	patient.cyb_warning_deadline = world.time
	TEST_ASSERT(patient.cyb_ignored_warning(guard, "cloak"), "Expired warning must escalate.")
	patient.stealth_mode = FALSE
	TEST_ASSERT_NULL(cyb_visit_violation(patient, CYBERPUNK_CORP_BENN), "Compliance must stop escalation.")

/datum/unit_test/cyberpunk_business_zone/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/obj/machinery/door/airlock/entrance
	for(var/obj/machinery/door/airlock/glass/door as anything in SSmachines.get_machines_by_type(/obj/machinery/door/airlock/glass))
		if(istype(get_area(door), /area/cyberpunk/city/business/lot_11))
			entrance = door
			break
	TEST_ASSERT_NOTNULL(entrance, "Missing workshop entrance.")
	var/area/room = get_area(entrance)
	var/turf/start
	for(var/turf/open/floor/tile in range(1, entrance))
		if(get_area(tile) == room && !tile.is_blocked_turf(exclude_mobs = TRUE))
			start = tile
			break
	TEST_ASSERT_NOTNULL(start, "Workshop needs an inside landing.")
	var/datum/cyb_zone/zone = room.cyb_zone_at(entrance.z)
	var/datum/cyberpunk_business/shop = allocate(__IMPLIED_TYPE__)
	shop.id = 9876543
	shop.business_area_type = room.type
	var/mob/living/carbon/human/consistent/owner = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/consistent/guest = allocate(__IMPLIED_TYPE__, start)
	owner.real_name = "Workshop Owner"
	guest.real_name = "Workshop Guest"
	shop.owner_character_key = shop.user_key(owner)
	SScyberpunk_property.cyberpunk_businesses["[shop.id]"] = shop
	var/previous_policy = zone.policy
	zone.policy = "staff"
	var/issued = zone.can_manage(owner) && !zone.can_manage(guest) && zone.issue(owner, guest, 5)
	guest.forceMove(run_loc_floor_bottom_left)
	var/entry = entrance.allowed(guest) && zone.revoke(owner, REF(guest)) && !entrance.allowed(guest)
	owner.forceMove(run_loc_floor_bottom_left)
	var/owner_access = entrance.allowed(owner) && !zone.can_manage(owner)
	zone.passes -= REF(guest)
	zone.policy = previous_policy
	SScyberpunk_property.cyberpunk_businesses -= "[shop.id]"
	TEST_ASSERT(issued && entry && owner_access, "Business management, pass or owner access failed.")

/datum/unit_test/cyberpunk_corporate_seizure/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/guard = allocate(__IMPLIED_TYPE__, start)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	var/obj/structure/closet/secure_closet/cyb_evidence/box = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	box.company = CYBERPUNK_CORP_BENN
	var/obj/item/clothing/under/cyberpunk_shirt/uniform = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/clothing/suit/armor/vest/armor = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/card/id/badge = allocate(/obj/item/card/id/cyberpunk_access/benn, person)
	var/obj/item/clothing/under/pants/jeans/pants = allocate(__IMPLIED_TYPE__, person)
	person.equip_to_slot_or_del(uniform, ITEM_SLOT_ICLOTHING)
	TEST_ASSERT(person.equip_to_slot_or_del(pants, ITEM_SLOT_PANTS), "Equip pants before detention.")
	person.equip_to_slot_or_del(armor, ITEM_SLOT_OCLOTHING)
	var/obj/item/modular_computer/pda/device = allocate(__IMPLIED_TYPE__, person)
	TEST_ASSERT(device.insert_id(badge) && person.equip_to_slot_or_del(device, ITEM_SLOT_BELT), "Test an ID in the belt PDA.")
	TEST_ASSERT(person.wear_pants == pants && person.w_uniform == uniform && person.get_idcard(FALSE) == badge && person.wear_suit == armor, "Incomplete outfit before seizure.")
	person.set_handcuffed(allocate(/obj/item/restraints/handcuffs, person))
	guard.start_pulling(person, supress_message = TRUE)
	TEST_ASSERT(box.store_outfit(person, guard, "кража") && armor.loc == box && box.locked, "Corporate seizure must remove outer armor.")
	TEST_ASSERT(device.loc == box && !device.GetID() && person.wear_neck == badge, "Keep the credential, confiscate the PDA.")
	TEST_ASSERT_EQUAL(person.wear_pants, pants, "Corporate seizure must retain pants.")
	TEST_ASSERT_EQUAL(person.w_uniform, uniform, "Corporate seizure must retain the base uniform.")
	TEST_ASSERT_EQUAL(person.get_idcard(FALSE), badge, "Corporate seizure must retain ID.")

/datum/unit_test/cyberpunk_job_case/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer/specialist/outfit = new
	TEST_ASSERT(outfit.equip(person), "Issue specialist equipment.")
	var/obj/item/storage/briefcase/cyberpunk_kit/kit = person.is_holding_item_of_type(/obj/item/storage/briefcase/cyberpunk_kit)
	TEST_ASSERT(kit && !person.belt, "The issued tool belt should be packed.")
	var/obj/item/storage/belt/utility/toolbelt = locate() in kit
	TEST_ASSERT(toolbelt && length(toolbelt.contents), "Pack the complete tool belt.")
	TEST_ASSERT(locate(/obj/item/construction/rcd) in kit, "Pack the specialist's construction tool.")
	TEST_ASSERT(locate(/obj/item/cyberpunk_corporate_analyzer) in kit, "Pack the specialist's analyzer.")
	TEST_ASSERT(istype(person.l_store, /obj/item/modular_computer/pda/engineering) && person.cp13_outfit_pda(ITEM_SLOT_LPOCKET) == person.l_store, "Use the engineer's left pocket for the job PDA.")
	TEST_ASSERT(person.get_idcard(FALSE), "The employee must retain access.")
	TEST_ASSERT(kit.atom_storage.attempt_remove(toolbelt, get_turf(person)), "Unpack the tool belt.")
	TEST_ASSERT(person.equip_to_slot_if_possible(toolbelt, ITEM_SLOT_BELT), "Wear the belt after arrival.")
	qdel(outfit)

/datum/unit_test/cyberpunk_police_case/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/outfit/job/cyberpunk_police_officer/outfit = new
	TEST_ASSERT(outfit.equip(person), "Issue the city response kit.")
	var/obj/item/storage/briefcase/cyberpunk_kit/kit = person.is_holding_item_of_type(/obj/item/storage/briefcase/cyberpunk_kit)
	TEST_ASSERT(kit && !person.belt && person.get_idcard(FALSE), "Pack the police belt without removing the badge.")
	var/obj/item/storage/belt/security/cyberpunk_police/service_belt = locate() in kit
	TEST_ASSERT(service_belt && (locate(/obj/item/assembly/flash/handheld) in service_belt), "The job flash should travel in the belt.")
	TEST_ASSERT(istype(person.r_store, /obj/item/modular_computer/pda/security), "Keep the security PDA in the right pocket.")
	qdel(outfit)

/datum/unit_test/cyberpunk_representative_case/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/datum/outfit/job/cyberpunk_representative/ryaznov/outfit = new
	TEST_ASSERT(outfit.equip(person), "Issue representative equipment.")
	var/obj/item/storage/briefcase/cyberpunk_representative/ryaznov/kit = person.is_holding_item_of_type(/obj/item/storage/briefcase/cyberpunk_representative/ryaznov)
	TEST_ASSERT(kit && !person.is_holding_item_of_type(/obj/item/storage/briefcase/cyberpunk_kit), "Reuse the representative's own case.")
	TEST_ASSERT(locate(/obj/item/storage/belt/utility/chief) in kit, "Tool belt missing from the representative's case.")
	TEST_ASSERT(locate(/obj/item/construction/rcd/ce) in kit, "Do not lose the original case contents.")
	TEST_ASSERT(!person.belt && istype(person.l_store, /obj/item/modular_computer/pda/heads/ce), "Keep the representative's belt slot free and PDA accessible.")
	qdel(outfit)

/datum/unit_test/cyberpunk_staff_cases/Run()
	for(var/outfit_type in list(
		/datum/outfit/job/doctor/cyberpunk_benn_ripper,
		/datum/outfit/job/doctor/cyberpunk_benn_ripper/field_medical,
		/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer,
		/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer/ho_shi,
		/datum/outfit/job/cargo_tech/cyberpunk_starlight_logist,
	))
		var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
		var/datum/outfit/job/outfit = new outfit_type
		TEST_ASSERT(outfit.equip(person), "Could not issue [outfit_type].")
		var/obj/item/storage/briefcase/cyberpunk_kit/staff/kit = person.is_holding_item_of_type(/obj/item/storage/briefcase/cyberpunk_kit/staff)
		TEST_ASSERT(kit && !person.wear_shoulder_l && !person.wear_shoulder_r && !person.back, "[outfit_type] should carry the service bag by hand.")
		for(var/obj/item/other in person.held_items)
			TEST_ASSERT(other == kit, "Unexpected second case or unpacked tool [other] in [outfit_type].")
		for(var/gear_type in outfit.backpack_contents)
			TEST_ASSERT(locate(gear_type) in kit, "[outfit_type] lost [gear_type] from the service bag.")
		if(istype(outfit, /datum/outfit/job/engineer))
			TEST_ASSERT(locate(/obj/item/storage/belt/utility) in kit, "Engineer tool belt missing.")
		if(istype(outfit, /datum/outfit/job/doctor))
			TEST_ASSERT(locate(/obj/item/storage/medkit/surgery) in kit, "Surgery kit missing.")
		TEST_ASSERT(person.dropItemToGround(kit), "Could not put the service bag down.")
		for(var/slot in list(ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT, ITEM_SLOT_BACK, ITEM_SLOT_BELT, ITEM_SLOT_SUITSTORE))
			TEST_ASSERT(!person.can_equip(kit, slot, TRUE), "Service bag accepted wearable slot [slot].")
		TEST_ASSERT(person.put_in_hands(kit), "Could not pick up the service bag again.")
		qdel(outfit)

/datum/unit_test/cyberpunk_shoulder_gear/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/storage/backpack/pack = allocate(/obj/item/storage/backpack, person)
	var/obj/item/storage/backpack/satchel/first = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/storage/backpack/satchel/second = allocate(__IMPLIED_TYPE__, person)
	TEST_ASSERT(!person.can_equip(pack, ITEM_SLOT_BACK, TRUE), "Backpacks must not use the coat slot")
	TEST_ASSERT(person.equip_to_slot_or_del(pack, ITEM_SLOT_SHOULDER_RIGHT), "Cannot equip a backpack")
	TEST_ASSERT(person.cp13_reserved_slot(ITEM_SLOT_SHOULDER_LEFT), "Second strap not reserved")
	TEST_ASSERT(!person.can_equip(first, ITEM_SLOT_SHOULDER_LEFT, TRUE), "Bag overlaps second strap")
	TEST_ASSERT_EQUAL(person.cp13_pack(), pack, "Backpack not found")
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Two straps should be balanced.")
	TEST_ASSERT(person.base_click_alt_secondary(pack) && !pack.cp13_two_straps(), "Alt-RMB failed on a worn backpack.")
	TEST_ASSERT(!person.cp13_reserved_slot(ITEM_SLOT_SHOULDER_LEFT) && person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "One strap must free the opposite shoulder and slow the wearer.")
	TEST_ASSERT(person.equip_to_slot_if_possible(first, ITEM_SLOT_SHOULDER_LEFT), "Cannot use the freed shoulder.")
	TEST_ASSERT(pack.click_alt_secondary(person) == CLICK_ACTION_BLOCKING && !pack.cp13_two_straps() && person.wear_shoulder_l == first, "Switch displaced another bag.")
	TEST_ASSERT(person.dropItemToGround(first), "Cannot remove the second bag.")
	TEST_ASSERT(person.base_click_alt_secondary(pack) && pack.cp13_two_straps(), "Cannot put both straps back on.")
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Strap penalty persisted.")
	TEST_ASSERT(person.dropItemToGround(pack), "Cannot unequip a backpack")
	TEST_ASSERT(person.equip_to_slot_or_del(first, ITEM_SLOT_SHOULDER_LEFT), "First satchel failed")
	TEST_ASSERT(!person.can_equip(pack, ITEM_SLOT_SHOULDER_RIGHT, TRUE), "Backpack overlaps left satchel")
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Single satchel slows wearer.")
	TEST_ASSERT(person.equip_to_slot_or_del(second, ITEM_SLOT_SHOULDER_RIGHT), "Second satchel failed")
	var/datum/movespeed_modifier/small_pair = person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod)
	TEST_ASSERT(small_pair && small_pair.multiplicative_slowdown > 0, "Missing small bag penalty.")
	var/small_penalty = small_pair.multiplicative_slowdown
	person.dropItemToGround(second)
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Removing the second bag left a speed penalty.")
	TEST_ASSERT(person.put_in_active_hand(pack) && person.base_click_alt_secondary(pack) && !pack.cp13_two_straps(), "Cannot prepare a backpack in hand.")
	TEST_ASSERT(person.equip_to_slot_if_possible(pack, ITEM_SLOT_SHOULDER_RIGHT), "Prepared pack should fit next to a satchel.")
	person.dropItemToGround(pack)
	person.dropItemToGround(first)
	var/obj/item/storage/backpack/duffelbag/zip_left = allocate(__IMPLIED_TYPE__)
	var/obj/item/storage/backpack/duffelbag/zip_right = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(zip_left.atom_storage.get_cyberpunk_grid_capacity() > pack.atom_storage.get_cyberpunk_grid_capacity() && pack.atom_storage.get_cyberpunk_grid_capacity() > first.atom_storage.get_cyberpunk_grid_capacity(), "Unexpected shoulder bag capacities.")
	TEST_ASSERT(person.equip_to_slot_if_possible(zip_left, ITEM_SLOT_SHOULDER_LEFT), "Cannot equip duffel.")
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Closed duffel slows wearer.")
	zip_left.set_zipper(FALSE)
	zip_left.set_zipper(FALSE)
	TEST_ASSERT_EQUAL(zip_left.slowdown, zip_left.zip_slowdown, "Repeated opening stacked the penalty.")
	TEST_ASSERT(person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Unzipped duffel has no movement penalty.")
	zip_left.set_zipper(TRUE)
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Closing the duffel didn't remove the penalty.")
	TEST_ASSERT(person.equip_to_slot_if_possible(zip_right, ITEM_SLOT_SHOULDER_RIGHT), "Cannot equip second duffel.")
	var/datum/movespeed_modifier/zip_pair = person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod)
	TEST_ASSERT(zip_pair && zip_pair.multiplicative_slowdown > small_penalty, "Two duffels must be heavier than two satchels.")
	person.dropItemToGround(zip_left)
	TEST_ASSERT(!person.has_movespeed_modifier(/datum/movespeed_modifier/equipment_speedmod), "Stale duffel penalty.")

/datum/unit_test/cyberpunk_shared_slot_hud/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__)
	person.set_hud_used(new /datum/hud/human(person))
	SEND_SIGNAL(person, COMSIG_MOB_HUD_CREATED)
	var/atom/movable/screen/inventory/chest = person.hud_used.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_ICLOTHING)]
	var/atom/movable/screen/inventory/pants = person.hud_used.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_PANTS)]
	var/atom/movable/screen/inventory/left = person.hud_used.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_SHOULDER_LEFT)]
	var/atom/movable/screen/inventory/right = person.hud_used.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_SHOULDER_RIGHT)]
	var/obj/item/clothing/under/color/grey/coverall = allocate(__IMPLIED_TYPE__)
	var/obj/item/storage/backpack/pack = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(person.equip_to_slot_or_del(coverall, ITEM_SLOT_ICLOTHING), "Cannot equip coverall.")
	TEST_ASSERT((coverall in chest.vis_contents) && (coverall in pants.vis_contents), "Both slots must show the same coverall.")
	TEST_ASSERT(pants.icon_state == "occupied" && pants.get_displayed_item() == coverall && !person.get_item_by_slot(ITEM_SLOT_PANTS), "Pants display must point to the chest item only.")
	TEST_ASSERT(person.equip_to_slot_or_del(pack, ITEM_SLOT_SHOULDER_RIGHT), "Cannot equip backpack.")
	TEST_ASSERT((pack in left.vis_contents) && (pack in right.vis_contents) && !person.wear_shoulder_l, "Backpack must be displayed twice but equipped once.")
	var/datum/element/strippable/element = SSdcs.GetElement(list(/datum/element/strippable, GLOB.strippable_human_items, TYPE_PROC_REF(/mob/living/carbon/human/, should_strip)), FALSE)
	TEST_ASSERT(element, "Missing strip element.")
	var/datum/strip_menu/menu = allocate(__IMPLIED_TYPE__, person, element)
	var/list/items = menu.ui_data(person)["items"]
	var/list/bottom = items[STRIPPABLE_ITEM_PANTS]
	TEST_ASSERT(bottom["icon"] && bottom["icon"] == items[STRIPPABLE_ITEM_JUMPSUIT]["icon"] && !bottom["alternate"], "Strip preview must show the coverall without extra actions.")
	TEST_ASSERT(bottom["obscured"] == STRIPPABLE_OBSCURING_INACCESSIBLE && items[STRIPPABLE_ITEM_SHOULDER_LEFT]["name"] == pack.name, "Incorrect secondary slot preview.")
	person.obscured_slots |= HIDEJUMPSUIT
	items = menu.ui_data(person)["items"]
	TEST_ASSERT(!items[STRIPPABLE_ITEM_PANTS]["icon"] && !items[STRIPPABLE_ITEM_PANTS]["name"], "Secondary slot revealed a hidden uniform.")
	person.obscured_slots &= ~HIDEJUMPSUIT
	TEST_ASSERT(person.dropItemToGround(coverall) && !length(chest.vis_contents) && !length(pants.vis_contents) && pants.icon_state == pants.icon_empty, "Stale coverall after removal.")
	TEST_ASSERT(person.base_click_alt_secondary(pack) && !length(left.vis_contents) && (pack in right.vis_contents), "Removing a strap must clear only the linked slot.")
	TEST_ASSERT(person.base_click_alt_secondary(pack) && left.get_displayed_item() == pack && (pack in left.vis_contents), "Second strap did not restore the backpack icon.")
	TEST_ASSERT(person.dropItemToGround(pack) && !length(left.vis_contents) && !length(right.vis_contents), "Stale backpack after removal.")
	TEST_ASSERT(person.equip_to_slot_or_del(pack, ITEM_SLOT_SHOULDER_LEFT) && (pack in right.vis_contents) && !person.wear_shoulder_r, "Missing right strap display.")

/datum/unit_test/cyberpunk_benn_legwear/Run()
	for(var/build in list(FEMALE, MALE))
		var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
		person.physique = build
		person.set_hud_used(new /datum/hud/human(person))
		SEND_SIGNAL(person, COMSIG_MOB_HUD_CREATED)
		var/datum/outfit/job/doctor/cyberpunk_benn_ripper/outfit = new
		TEST_ASSERT(outfit.equip(person), "Could not issue the Benn agent outfit.")
		qdel(outfit)
		var/obj/item/clothing/under/cyberpunk_formal/shirt/top = person.w_uniform
		var/obj/item/clothing/under/pants/cyberpunk_formal/bottom = person.wear_pants
		TEST_ASSERT(istype(top) && istype(bottom) && !person.cp13_reserved_slot(ITEM_SLOT_PANTS), "Agent uniform must have two independent pieces.")
		TEST_ASSERT_EQUAL(bottom.type, build == FEMALE ? /obj/item/clothing/under/pants/cyberpunk_formal/skirt : /obj/item/clothing/under/pants/cyberpunk_formal, "Unexpected legwear.")
		var/atom/movable/screen/inventory/slot = person.hud_used.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_PANTS)]
		TEST_ASSERT(slot && (bottom in slot.vis_contents), "Issued legwear does not appear on the HUD.")
		for(var/facing in GLOB.cardinals)
			var/icon/shirt_sprite = icon(top.worn_icon, top.icon_state, facing)
			var/icon/bottom_sprite = icon(bottom.worn_icon, bottom.icon_state, facing)
			TEST_ASSERT(shirt_sprite.GetPixel(16, 16) && !shirt_sprite.GetPixel(16, 10), "Shirt has missing or overlapping pixels facing [facing].")
			TEST_ASSERT(bottom_sprite.GetPixel(16, 10) && !bottom_sprite.GetPixel(16, 16), "Legwear has missing or overlapping pixels facing [facing].")
		var/obj/item/pda = person.cp13_outfit_pda()
		TEST_ASSERT(pda && (pda == person.l_store || pda == person.r_store), "Missing pocket PDA.")
		var/obj/item/clothing/under/pants/track/trousers = allocate(__IMPLIED_TYPE__)
		TEST_ASSERT(person.put_in_hands(trousers), "No free hand for track pants.")
		if(person.get_active_held_item() != trousers)
			person.swap_hand()
		TEST_ASSERT_EQUAL(bottom.item_interaction(person, trousers, list()), ITEM_INTERACT_SUCCESS, "Could not exchange the issued bottom.")
		TEST_ASSERT(person.w_uniform == top && person.wear_pants == trousers && person.get_active_held_item() == bottom, "Clothes were lost during the exchange.")
		TEST_ASSERT((trousers in slot.vis_contents) && !(bottom in slot.vis_contents), "Stale legwear HUD after the exchange.")
		TEST_ASSERT(pda == person.l_store || pda == person.r_store, "Swapping legwear emptied the pocket.")
		TEST_ASSERT(person.dropItemToGround(top) && person.wear_pants == trousers, "Taking off the shirt also removed the trousers.")

/datum/unit_test/cyberpunk_track_pants_hud/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	person.set_hud_used(new /datum/hud/human(person))
	SEND_SIGNAL(person, COMSIG_MOB_HUD_CREATED)
	var/datum/hud/human/player_hud = person.hud_used
	var/atom/movable/screen/inventory/pants_slot = player_hud.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_PANTS)]
	var/atom/movable/screen/inventory/belt_slot = player_hud.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_BELT)]
	TEST_ASSERT(pants_slot && belt_slot, "Missing pants or belt target.")
	var/obj/item/clothing/suit/jacket/cyberpunk_formal/benn/jacket = allocate(__IMPLIED_TYPE__)
	var/obj/item/clothing/under/cyberpunk_formal/shirt/benn/uniform = allocate(__IMPLIED_TYPE__)
	var/obj/item/clothing/under/pants/track/trousers = allocate(__IMPLIED_TYPE__)
	var/obj/item/modular_computer/pda/device = allocate(__IMPLIED_TYPE__)
	var/obj/item/card/id/badge = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(person.equip_to_slot_if_possible(jacket, ITEM_SLOT_OCLOTHING), "Cannot wear Benn jacket.")
	TEST_ASSERT(person.equip_to_slot_if_possible(uniform, ITEM_SLOT_ICLOTHING), "Cannot wear Benn uniform.")
	TEST_ASSERT(person.put_in_active_hand(trousers), "Pick up the track pants.")
	TEST_ASSERT(!person.wear_pants && !person.cp13_reserved_slot(ITEM_SLOT_PANTS), "A loose shirt must leave the trouser slot free.")
	TEST_ASSERT(person.attack_ui(pants_slot.slot_id, "left=1"), "Cannot equip track pants from the hand.")
	TEST_ASSERT(person.wear_pants == trousers && person.w_uniform == uniform && person.wear_suit == jacket, "Putting on trousers touched another layer.")
	TEST_ASSERT((trousers in pants_slot.vis_contents) && !person.get_active_held_item(), "Track pants should move from the hand to the HUD.")
	TEST_ASSERT(person.put_in_active_hand(badge) && person.attack_ui(belt_slot.slot_id, "left=1"), "Equip the badge on the belt.")
	TEST_ASSERT(person.put_in_active_hand(device) && !person.can_equip(device, ITEM_SLOT_BELT, TRUE), "A PDA must not share a belt slot with a badge.")
	TEST_ASSERT(person.dropItemToGround(badge) && person.attack_ui(belt_slot.slot_id, "left=1"), "Wear the PDA on the vacant belt slot.")
	TEST_ASSERT((device in belt_slot.vis_contents) && person.belt == device && belt_slot.name == "Пояс" && !belt_slot.maptext, "The belt should show one item and a plain label.")
	TEST_ASSERT(person.dropItemToGround(device) && !length(belt_slot.vis_contents), "Removing the PDA should clear the belt.")
	TEST_ASSERT(person.dropItemToGround(trousers) && !length(pants_slot.vis_contents), "The trouser slot should clear on removal.")
	TEST_ASSERT(person.put_in_active_hand(trousers) && person.equip_to_appropriate_slot(trousers) && person.wear_pants == trousers, "Quick equip should select the pants slot.")

/datum/unit_test/cyberpunk_pda_pockets/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/clothing/under/pants/track/trousers = allocate(__IMPLIED_TYPE__)
	var/obj/item/modular_computer/pda/device = allocate(__IMPLIED_TYPE__)
	var/obj/item/card/id/badge = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(person.equip_to_slot_if_possible(trousers, ITEM_SLOT_PANTS) && device.insert_id(badge), "Prepare a PDA with a credential.")
	for(var/pocket in list(ITEM_SLOT_RPOCKET, ITEM_SLOT_LPOCKET))
		TEST_ASSERT(person.equip_to_slot_if_possible(device, pocket, initial = TRUE), "Initial PDA pocket placement failed.")
		TEST_ASSERT(person.get_item_by_slot(pocket) == device && person.can_equip(device, pocket, TRUE, ignore_equipped = TRUE) && !person.belt && !person.get_idcard(FALSE), "A stowed PDA must not take the belt or provide access.")
		TEST_ASSERT(person.dropItemToGround(device) && !person.can_equip(device, pocket, TRUE), "Normal equip must not bypass the belt restriction.")
	TEST_ASSERT(person.equip_to_slot_if_possible(device, ITEM_SLOT_BELT) && person.get_idcard(FALSE) == badge && !person.cp13_visible_card(), "A belt PDA reads the card without displaying it.")

/datum/unit_test/cyberpunk_waist_gear/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/card/id/card = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/clothing/under/pants/jeans/jeans = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/clothing/under/color/grey/coverall = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/modular_computer/pda/device = allocate(__IMPLIED_TYPE__, person)
	TEST_ASSERT_EQUAL(card.slot_flags, ITEM_SLOT_NECK | ITEM_SLOT_BELT, "ID cards use only the neck or belt.")
	TEST_ASSERT(person.equip_to_slot_or_del(card, ITEM_SLOT_NECK), "Cannot wear ID on neck")
	TEST_ASSERT_EQUAL(person.get_idcard(FALSE), card, "Cannot read neck ID")
	TEST_ASSERT(person.equip_to_slot_or_del(jeans, ITEM_SLOT_PANTS), "Cannot wear jeans")
	TEST_ASSERT(!person.can_equip(coverall, ITEM_SLOT_ICLOTHING, TRUE), "Coverall overlaps jeans")
	TEST_ASSERT(!person.can_equip(device, ITEM_SLOT_LPOCKET, TRUE), "PDA equipped in a pocket")
	TEST_ASSERT(person.equip_to_slot_or_del(device, ITEM_SLOT_BELT), "Cannot equip PDA on the belt")
	TEST_ASSERT(person.dropItemToGround(jeans), "Cannot remove pants")
	TEST_ASSERT_NULL(person.belt, "PDA stayed without support")
	TEST_ASSERT_EQUAL(person.wear_neck, card, "Card lost when taking off pants")
	TEST_ASSERT(person.equip_to_slot_or_del(coverall, ITEM_SLOT_ICLOTHING), "Coverall failed")
	TEST_ASSERT(person.cp13_reserved_slot(ITEM_SLOT_PANTS), "Coverall must reserve pants")

/datum/unit_test/cyberpunk_outerwear/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/obj/item/clothing/suit/jacket/blazer/coat = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/clothing/suit/jacket/blazer/second = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/clothing/under/pants/jeans/pants = allocate(__IMPLIED_TYPE__, person)
	var/obj/item/card/id/card = allocate(__IMPLIED_TYPE__, person)
	TEST_ASSERT(person.equip_to_slot_or_del(coat, ITEM_SLOT_BACK), "Cannot wear a jacket on the back.")
	TEST_ASSERT(!person.can_equip(second, ITEM_SLOT_OCLOTHING, TRUE), "Stacked jackets.")
	TEST_ASSERT(person.equip_to_slot_or_del(card, ITEM_SLOT_BELT), "Jacket should support the belt.")
	TEST_ASSERT(person.equip_to_slot_or_del(pants, ITEM_SLOT_PANTS), "Jacket incorrectly reserved the pants slot.")
	TEST_ASSERT(person.dropItemToGround(coat) && person.belt == card, "Pants must keep the belt when removing outerwear.")
	TEST_ASSERT(person.equip_to_slot_or_del(second, ITEM_SLOT_OCLOTHING), "Cannot wear a jacket as a vest.")
	TEST_ASSERT(person.dropItemToGround(pants) && person.belt == card, "Vest must keep the belt when removing pants.")
	TEST_ASSERT(person.dropItemToGround(second) && !person.belt, "Belt stayed after the last support was removed.")

/datum/unit_test/cyberpunk_tattoo_layers/Run()
	var/list/legacy = list("feature_human_tattoo_chest_4" = "Tribal Tattoo")
	for(var/index in 1 to 6)
		legacy["feature_human_tattoo_head_[index]"] = "Circuit Tattoo"
	cp13_upgrade_tattoo_layers(legacy)
	TEST_ASSERT_EQUAL(legacy["feature_human_tattoo_head_1"], SPRITE_ACCESSORY_NONE, "Unwanted legacy tattoos survived.")
	TEST_ASSERT_EQUAL(legacy["feature_human_tattoo_chest_1"], "Tribal Tattoo", "Lost a tattoo in a higher slot.")
	var/list/backup = legacy["cp13_legacy_tattoos"]
	TEST_ASSERT_EQUAL(backup["feature_human_tattoo_chest_4"], "Tribal Tattoo", "Missing migration backup.")
	legacy["feature_human_tattoo_chest_1"] = SPRITE_ACCESSORY_NONE
	cp13_upgrade_tattoo_layers(legacy)
	TEST_ASSERT_EQUAL(legacy["feature_human_tattoo_chest_1"], SPRITE_ACCESSORY_NONE, "Repeated migration overwrote a later edit.")

	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	for(var/zone in cp13_tattoo_zones())
		for(var/index in 1 to 2)
			var/datum/preference/choiced/species_feature/human_tattoo/choice = GLOB.preference_entries_by_key["feature_human_tattoo_[zone]_[index]"]
			TEST_ASSERT(istype(choice) && (choice.relevant_body_markings in person.dna.species.body_markings), "Missing tattoo layer [index] on [zone].")
			TEST_ASSERT_EQUAL(choice.create_default_value(), SPRITE_ACCESSORY_NONE, "Tattoos must default to off.")
		TEST_ASSERT_NULL(GLOB.preference_entries_by_key["feature_human_tattoo_[zone]_3"], "A third layer is still selectable.")
		for(var/pattern in list("circuit", "tribal", "contour"))
			var/icon/sheet = cp13_tattoo_preset(pattern, zone, "m")
			var/icon/frame = icon(sheet, "ink", SOUTH, 1)
			TEST_ASSERT(length(cyberpunk_icon_to_sparse_pixel_payload(frame)), "Missing [zone] tattoo for [pattern].")

	var/list/ink = cp13_tattoo_pixels(list("south" = "0:#ffffff;399:#123abc"), BODY_ZONE_CHEST, "m")
	TEST_ASSERT_EQUAL(ink["south"], "399:#123abc", "Ink leaked off the skin or a valid pixel vanished.")
	TEST_ASSERT_NULL(cp13_tattoo_pixels(list("north" = "1024:#123456"), BODY_ZONE_CHEST, "m"), "Accepted invalid coordinates.")
	TEST_ASSERT_NULL(cp13_tattoo_pixels(list("east" = "399:bad"), BODY_ZONE_CHEST, "m"), "Accepted invalid ink.")
	var/obj/item/bodypart/chest/chest = person.get_bodypart(BODY_ZONE_CHEST)
	var/datum/bodypart_overlay/simple/body_marking/human_tattoo/chest_1/marking = locate() in chest.bodypart_overlays
	TEST_ASSERT(marking, "Human chest has no tattoo overlay.")
	person.cp13_tattoo_designs = list(FEATURE_HUMAN_TATTOO_CHEST_1 = ink)
	person.dna.features[FEATURE_HUMAN_TATTOO_CHEST_1] = "Custom Tattoo"
	person.update_body(is_creating = TRUE)
	TEST_ASSERT(marking.can_draw_on_bodypart(chest, person) && marking.icon_state == "custom", "Body update ignored custom ink.")
	var/mutable_appearance/art = marking.get_image(EXTERNAL_ADJACENT, chest)
	var/icon/preview = icon(art.icon, art.icon_state, SOUTH, 1)
	TEST_ASSERT_EQUAL(lowertext(preview.GetPixel(16, 20)), "#123abc", "Custom tattoo colour or location changed.")
	person.dna.features[FEATURE_HUMAN_TATTOO_CHEST_1] = SPRITE_ACCESSORY_NONE
	person.update_body(is_creating = TRUE)
	TEST_ASSERT(!marking.can_draw_on_bodypart(chest, person), "Tattoo is still visible after removal.")

/datum/unit_test/cp13_market_catalog/Run()
	TEST_ASSERT_EQUAL(cp13_stock_batch(89 MINUTES), 0, "Early T2 supply.")
	TEST_ASSERT_EQUAL(cp13_stock_batch(90 MINUTES), 1, "First T2 shipment.")
	TEST_ASSERT_EQUAL(cp13_stock_batch(180 MINUTES), 2, "Second T2 shipment.")
	TEST_ASSERT_EQUAL(cp13_resale_price(100, 3), 300, "Wrong T3 price.")
	TEST_ASSERT_EQUAL(cp13_resale_price(100, 4), 500, "Wrong T4 price.")
	var/obj/item/storage/cp13_order_bag/box = allocate(__IMPLIED_TYPE__)
	var/obj/item/storage/backpack/bag = allocate(__IMPLIED_TYPE__, box)
	allocate(/obj/item/cyberpunk_item_module/armor_plate/t3, bag)
	TEST_ASSERT(!cp13_market_package_allowed(box, TRUE), "Rare module imported in nested storage.")
	var/list/products = cyberpunk_city_shop_items(null)
	var/list/seen = list()
	for(var/datum/cyberpunk_npc_shop_item/entry as anything in products)
		TEST_ASSERT(!seen[entry.id], "Duplicate city product [entry.id].")
		seen[entry.id] = TRUE
		if((entry.category in list("armor", "weapons")) && cp13_market_can_supply(entry.item_path))
			var/obj/item/gear = allocate(entry.item_path)
			TEST_ASSERT(cp13_market_package_allowed(gear), "Blocked shop equipment [entry.id].")
		if(entry.category == "tools")
			TEST_ASSERT(cyberpunk_external_export_price(entry.item_path) < entry.buy_price, "Export arbitrage for [entry.id].")
		TEST_ASSERT(entry.market_tier in list(1, 2), "Rare product auto-stocked.")
		TEST_ASSERT(entry.buy_price > entry.sell_price && entry.stock_limit > 0, "Invalid quote for [entry.id].")
		if(entry.category == "parts" && entry.market_tier == 2)
			TEST_ASSERT_EQUAL(entry.buy_price, 210, "Wrong T2 electronics multiplier.")
	TEST_ASSERT(seen["sidearm"] && seen["deck"] && seen["library"] && seen["bin2"], "Missing specialist stock.")
	TEST_ASSERT_EQUAL(cp13_market_tier(/obj/item/cyberpunk_item_module/armor_plate/t3), 3, "T3 part eligible for restock.")
	var/list/items = cp13_counter_products()
	TEST_ASSERT(/obj/item/stack/sheet/iron in items, "Materials missing from express orders.")
	TEST_ASSERT(/obj/item/stock_parts/capacitor in items, "No basic components.")
	TEST_ASSERT(!(/obj/item/stock_parts/capacitor/adv in items), "Counter bypasses T2 restock.")
	for(var/product as anything in items)
		TEST_ASSERT(ispath(product, /obj/item) && cp13_market_tier(product) == 1, "Equipment or rare product in express catalog.")
		TEST_ASSERT(cp13_counter_price(product) > cyberpunk_external_trade_price(product), "Missing delivery premium.")
	TEST_ASSERT_EQUAL(cp13_counter_multiplier(/obj/item/stack/sheet/iron), 1.25, "Material tariff.")
	TEST_ASSERT_EQUAL(cp13_counter_multiplier(/obj/item/stock_parts/capacitor), 1.5, "Part tariff.")
	TEST_ASSERT_EQUAL(cp13_counter_multiplier(/obj/item/food/sandwich), 2, "Finished goods tariff.")
	QDEL_LIST(products)

/datum/unit_test/cp13_market_services/Run()
	var/datum/cyberpunk_npc_service/healing/medic = allocate(__IMPLIED_TYPE__)
	var/obj/item/organ/heart/heart = allocate(__IMPLIED_TYPE__)
	var/obj/item/organ/liver/liver = allocate(__IMPLIED_TYPE__)
	var/obj/item/organ/lungs/lungs = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(medic.organ_rate(heart) > medic.organ_rate(liver) && medic.organ_rate(liver) > medic.organ_rate(lungs), "Organ fees should follow the relative decay rate.")
	var/mob/living/carbon/human/customer = cp13_demon_subject()
	var/datum/bank_account/account = allocate(__IMPLIED_TYPE__, "Market test", null)
	var/obj/item/card/id/advanced/card = allocate(__IMPLIED_TYPE__)
	card.registered_account = account
	customer.equip_to_slot(card, ITEM_SLOT_NECK)
	account.account_balance = 10000
	var/datum/mind/buyer = customer.mind
	var/list/goods = cp13_counter_products()
	var/index = goods.Find(/obj/item/stock_parts/capacitor)
	var/total = 2 * cp13_counter_price(goods[index])
	var/list/request = list("lines" = list(index, index), "total" = 1)
	buyer.cp13_counter_order(customer, request)
	TEST_ASSERT(!buyer.cp13_pending_package && account.account_balance == 10000, "Forged quote was accepted.")
	request["total"] = total
	buyer.cp13_counter_order(customer, request)
	var/obj/item/storage/cp13_order_bag/bag = buyer.cp13_pending_package
	TEST_ASSERT(bag && !bag.slot_flags && bag.atom_storage.max_slots == 20 && length(bag.contents) == 2, "Wrong express delivery.")
	buyer.cp13_counter_order(customer, request)
	buyer.cp13_counter_order(customer, list("collect" = TRUE))
	TEST_ASSERT(buyer.cp13_pending_package == bag && account.account_balance == 10000 - total, "Duplicate or early collection.")
	buyer.cp13_pickup_time = world.time
	buyer.cp13_counter_order(customer, list("collect" = TRUE))
	TEST_ASSERT(!buyer.cp13_pending_package && bag.loc == customer, "Ready package not delivered.")
	qdel(bag)
	var/datum/cyberdemon_commission/order = allocate(__IMPLIED_TYPE__, customer, customer)
	var/list/params = list("effect" = CYBER_DEMON_EFFECT_EMP, "mode" = "physical", "cast_time" = 2)
	var/balance = account.account_balance
	buyer.cyber_net_data = 0
	TEST_ASSERT(!order.complete_order(params) && account.account_balance == balance, "Failed compilation billed.")
	buyer.cyber_net_data = 45
	TEST_ASSERT(order.complete_order(params), "Commission failed.")
	var/obj/item/cyberdemon_disk/shard = locate() in customer.held_items
	TEST_ASSERT(shard && length(shard.demons) == 1, "Commission missing its physical shard.")
	TEST_ASSERT(!order.complete_order(params) && buyer.cyber_net_data == 0 && account.account_balance == balance - 2000, "Repeated commission or wrong debit.")
	qdel(shard)

/datum/unit_test/cp13_market_garage/Run()
	var/list/record = list("dealer_order" = "test_pending_order")
	GLOB.cp13_dealer_deadlines[record["dealer_order"]] = world.time + 1 MINUTES
	TEST_ASSERT_EQUAL(cp13_dealer_eta(record), 1, "Dealer released car early.")
	GLOB.cp13_dealer_deadlines -= record["dealer_order"]
	TEST_ASSERT_EQUAL(cp13_dealer_eta(record), 0, "Dealer blocks garage after round change.")
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/car = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(!car.cp13_needs_service(), "Intact parts billed for repair.")
	var/datum/cyberpunk_vehicle_part/engine = car.get_vehicle_part("engine")
	engine.take_damage(5)
	TEST_ASSERT(car.cp13_needs_service(), "Damage not detected.")
	engine.repair(engine.max_health)
	TEST_ASSERT(!car.cp13_needs_service(), "Repeated repair possible.")

/datum/unit_test/cp13_npc_counter/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/turf/middle = get_step(base, EAST)
	var/turf/far = get_step(middle, EAST)
	var/mob/living/carbon/human/buyer = cp13_demon_subject()
	var/obj/structure/table/counter = allocate(__IMPLIED_TYPE__, middle)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/food/seller = allocate(__IMPLIED_TYPE__, far)
	seller.cyberpunk_vendor_stall_turf = far
	var/mob/living/carbon/human/cyberpunk_npc/vendor/other = allocate(__IMPLIED_TYPE__, get_step(far, NORTH))
	other.cyberpunk_vendor_stall_turf = get_turf(other)
	buyer.set_combat_mode(FALSE)
	TEST_ASSERT_EQUAL(counter.cp13_counter_vendor(buyer), seller, "Picked a neighbouring stall.")
	TEST_ASSERT(seller.cyberpunk_can_talk_to_npc(buyer), "Counter blocked the interaction.")
	seller.cyberpunk_work_point = allocate(/obj/effect/landmark/cyberpunk_npc_trader/food, far)
	seller.cyberpunk_set_vendor_open(TRUE)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, "Customer", null)
	badge.registered_account = wallet
	wallet.account_balance = 100
	buyer.equip_to_slot(badge, ITEM_SLOT_NECK)
	var/datum/cyberpunk_business/shop = seller.cyb_get_stall_business()
	var/datum/bank_account/till = shop.get_account()
	var/balance = till.account_balance
	TEST_ASSERT(seller.cyberpunk_npc_profile.buy_item(buyer, "food_bread"), "Cannot buy across the counter.")
	var/obj/item/food/bread/plain/loaf = locate() in buyer.held_items
	TEST_ASSERT(loaf && wallet.account_balance == 65 && till.account_balance == balance + 35, "No physical goods or incorrect price.")
	TEST_ASSERT(seller.cyberpunk_npc_profile.sell_item(buyer, REF(loaf)) && wallet.account_balance == 75 && till.account_balance == balance + 25, "Cannot sell back across the counter.")
	TEST_ASSERT(!other.cp13_npc_in_reach(buyer), "The nearer counter belongs to the other vendor.")
	buyer.set_combat_mode(TRUE)
	TEST_ASSERT(!seller.cp13_npc_in_reach(buyer), "Remote trade active in combat.")
	buyer.set_combat_mode(FALSE)
	counter.is_flipped = TRUE
	TEST_ASSERT(!seller.cp13_npc_in_reach(buyer), "Flipped table still works.")
	counter.is_flipped = FALSE
	seller.forceMove(get_step(far, NORTH))
	TEST_ASSERT(!seller.cp13_npc_in_reach(buyer), "Vendor left the assigned counter.")
	other.forceMove(get_step(far, NORTHWEST))
	TEST_ASSERT_NULL(counter.cp13_counter_vendor(buyer), "Empty table intercepted a click.")
	seller.forceMove(far)
	qdel(counter)
	TEST_ASSERT(!seller.cp13_npc_in_reach(buyer), "Trade after counter removal.")
	buyer.forceMove(middle)
	TEST_ASSERT(seller.cp13_npc_in_reach(buyer), "Direct trade unavailable.")
	SScyberpunk_property.cyberpunk_businesses -= "[shop.id]"
	qdel(shop)
	qdel(till)

/datum/unit_test/cp13_npc_dining/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/turf/service = get_step(base, EAST)
	var/turf/dining = get_step(service, EAST)
	var/mob/living/carbon/human/owner = cp13_demon_subject()
	owner.real_name = "Cafe owner"
	var/mob/living/carbon/human/worker = cp13_demon_subject()
	worker.real_name = "Cafe waiter"
	var/datum/cyberpunk_business/shop = allocate(__IMPLIED_TYPE__)
	shop.legal = FALSE
	shop.id = -39414
	shop.terminal = allocate(/obj/machinery/computer/business_terminal, base)
	shop.terminal.business_id = shop.id
	shop.owner_character_key = shop.user_key(owner)
	var/datum/bank_account/funds = allocate(__IMPLIED_TYPE__, "Test Cafe", null)
	var/datum/bank_account/staff = allocate(__IMPLIED_TYPE__, worker.real_name, null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = staff
	worker.equip_to_slot(badge, ITEM_SLOT_NECK)
	shop.account_id = funds.account_id
	funds.account_balance = 0
	staff.account_balance = 0
	SScyberpunk_property.cyberpunk_businesses["[shop.id]"] = shop
	TEST_ASSERT(shop.add_employee(owner, worker.real_name, 10) && shop.answer_employee_invite(worker, 10, TRUE), "Hire the waiter.")
	var/key = SSeconomy.get_cyberpunk_contract_participant_key(worker, staff)
	TEST_ASSERT(shop.set_commission_limit(owner, key, 20) && shop.set_commission(worker, 20), "Set cashier commission.")
	var/obj/structure/holopay/cash = allocate(__IMPLIED_TYPE__, service)
	cash.linked_card = badge
	cash.operator_ref = WEAKREF(worker)
	cash.merchant_id = shop.id
	var/obj/structure/table/counter = allocate(__IMPLIED_TYPE__, service)
	var/obj/structure/chair/chair = allocate(__IMPLIED_TYPE__, dining)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/guest = allocate(__IMPLIED_TYPE__, dining)
	var/datum/bank_account/payer = guest.cp13_wallet()
	payer.account_balance = 100
	var/datum/cp13_venue/venue = new(shop)
	shop.venue = venue
	venue.entrance = dining
	venue.register = cash
	var/datum/cp13_service_place/place = new(venue, dining, counter, chair)
	venue.places += place
	var/obj/item/food/sandwich/food = allocate(__IMPLIED_TYPE__, service)
	var/list/offer = venue.describe_sample(food, 100)
	TEST_ASSERT(offer && !venue.describe_sample(food, -20), "Invalid pricing for sandwich.")
	venue.menu["test"] = offer
	TEST_ASSERT(venue.set_open(TRUE), "Cafe failed to open.")
	TEST_ASSERT(guest.cp13_seek_service(), "Idle resident missed a free seat.")
	TEST_ASSERT(!place.reserve(guest, offer), "Double booking.")
	place.tick_visit()
	TEST_ASSERT(guest.buckled == chair && place.phase == "Ждёт", "Guest must sit and order.")
	var/obj/item/food/bread/plain/wrong = allocate(__IMPLIED_TYPE__, service)
	var/list/ticket = place.order
	TEST_ASSERT(!place.serve(WEAKREF(wrong), ticket) && payer.account_balance == 100, "Paid for the wrong meal.")
	offer["price"] = 150
	var/history_before = length(shop.history)
	food.forceMove(base)
	food.forceMove(service)
	sleep(2)
	TEST_ASSERT(place.phase == "Подано" && !payer.account_balance, "Table placement must serve one valid meal.")
	TEST_ASSERT_EQUAL(length(shop.history), history_before + 1, "Duplicate or missing HoloPay receipt.")
	TEST_ASSERT(!place.serve(WEAKREF(food), ticket), "Same order completed twice.")
	TEST_ASSERT(payer.account_balance == 0 && staff.account_balance == 20 && funds.account_balance == 80, "Wrong sale split [payer.account_balance]/[staff.account_balance]/[funds.account_balance].")
	place.expires = world.time
	place.tick_visit()
	TEST_ASSERT(!guest.buckled && !guest.cp13_visit && !place.guest, "Visit did not release its seat.")
	TEST_ASSERT(place.reserve(guest, offer), "Cannot reserve after timeout.")
	place.tick_visit()
	cash.operator_ref = null
	place.tick_visit()
	TEST_ASSERT(!guest.cp13_visit && !guest.buckled && !(place in SScyberpunk_city_ai.cp13_busy_places), "Missing operator did not cancel.")
	cash.operator_ref = WEAKREF(worker)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/second = allocate(__IMPLIED_TYPE__, dining)
	guest.forceMove(base)
	var/datum/cp13_service_place/bar = new(venue, dining, counter)
	venue.places += bar
	var/obj/item/clothing/head/beret/hat = allocate(__IMPLIED_TYPE__, service)
	var/list/garment = venue.describe_sample(hat, 30)
	TEST_ASSERT(garment && bar.reserve(second, garment), "No clothing order.")
	bar.tick_visit()
	TEST_ASSERT(bar.serve(WEAKREF(hat), bar.order) && second.head == hat, "Customer did not wear the purchased hat.")
	bar.release_guest()
	var/obj/item/reagent_containers/cup/soda_cans/sodawater/drink = allocate(__IMPLIED_TYPE__, service)
	var/list/cup = venue.describe_sample(drink, 15)
	TEST_ASSERT(cup && bar.reserve(second, cup), "No drink order.")
	bar.tick_visit()
	drink.reagents.remove_all(drink.reagents.total_volume / 2)
	TEST_ASSERT(!bar.serve(WEAKREF(drink), bar.order) && second.cp13_wallet().account_balance == 70, "Charged for a half-empty drink.")
	second.ai_controller.set_blackboard_key(BB_CP_PANIC_UNTIL, world.time + 5 SECONDS)
	bar.tick_visit()
	TEST_ASSERT(!bar.guest && !second.cp13_visit, "Danger did not cancel the order.")
	second.forceMove(base)
	guest.forceMove(dining)
	var/turf/other_seat = get_step(service, NORTH)
	var/obj/structure/chair/second_chair = allocate(__IMPLIED_TYPE__, other_seat)
	var/datum/cp13_service_place/window = new(venue, other_seat, counter, second_chair)
	venue.places += window
	var/mob/living/carbon/human/cyberpunk_npc/bystander/rich = allocate(__IMPLIED_TYPE__, other_seat)
	rich.cyb_adopt_street_role("wealthy")
	var/datum/bank_account/purse = rich.cp13_wallet()
	venue.menu["cup"] = cup
	venue.places -= bar
	qdel(bar)
	TEST_ASSERT(place.reserve(guest, offer), "Last reservation failed.")
	venue.entrance = other_seat
	TEST_ASSERT(window.reserve(rich, offer) && !second.cp13_seek_service(), "Admitted a third customer to two seats.")
	window.tick_visit()
	window.tick_visit()
	TEST_ASSERT(rich.buckled == second_chair && window.phase == "Ждёт", "Second diner never sat down.")
	cash.allow_tips = FALSE
	var/obj/item/food/sandwich/lunch = allocate(__IMPLIED_TYPE__, service)
	TEST_ASSERT(window.serve(WEAKREF(lunch), window.order), "Second guest could not pay.")
	qdel(lunch)
	window.next_bite = 0
	window.tick_visit()
	TEST_ASSERT(window.phase == "Ждёт" && window.order["drink"] && purse.account_balance == 350, "No separate order after lunch.")
	var/obj/item/reagent_containers/cup/soda_cans/sodawater/full = allocate(__IMPLIED_TYPE__, service)
	TEST_ASSERT(window.serve(WEAKREF(full), window.order) && purse.account_balance == 335, "Bad second receipt.")
	TEST_ASSERT(!window.order_drink(), "Repeated drink loop.")
	venue.set_open(FALSE)
	TEST_ASSERT(!guest.cp13_visit && !rich.cp13_visit && !rich.buckled && !(venue in SScyberpunk_city_ai.cp13_open_venues), "Closed venue retained a customer.")
	SScyberpunk_property.cyberpunk_businesses -= "[shop.id]"

/datum/unit_test/cp13_npc_fixer/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/turf/near = get_step(base, EAST)
	var/mob/living/carbon/human/player = cp13_demon_subject()
	var/mob/living/carbon/human/other = cp13_demon_subject()
	player.real_name = "Courier"
	other.real_name = player.real_name
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, player.real_name, null)
	badge.registered_account = wallet
	wallet.account_balance = 0
	player.equip_to_slot(badge, ITEM_SLOT_NECK)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/broker = allocate(__IMPLIED_TYPE__, near)
	broker.cyberpunk_vendor_stall_turf = near
	broker.cyberpunk_work_point = allocate(/obj/effect/landmark/cyberpunk_npc_trader/fixer, near)
	broker.cyberpunk_set_vendor_open(TRUE)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/recipient = allocate(/mob/living/carbon/human/cyberpunk_npc/vendor/supplies, get_step(base, NORTH))
	recipient.cyberpunk_vendor_stall_turf = get_turf(recipient)
	recipient.cyberpunk_work_point = allocate(/obj/effect/landmark/cyberpunk_npc_trader/supplies, recipient.loc)
	recipient.cyberpunk_set_vendor_open(TRUE)
	var/datum/cyberpunk_business/shop = broker.cyb_get_stall_business()
	var/datum/bank_account/till = shop.get_account()
	var/original = till.account_balance
	TEST_ASSERT(broker.offer_job(player, "tools"), "No job. Vendor [broker.cyberpunk_vendor_is_open()] / talk [broker.cyberpunk_can_talk_to_npc(player)] / bank [!!player.get_bank_account()].")
	var/datum/cyberpunk_contract/fixer/job = player.mind.courier_job
	TEST_ASSERT(!broker.offer_job(player, "food") && till.account_balance == original - job.payment, "Duplicate escrow.")
	TEST_ASSERT(!job.deliver(player, broker) && !job.deliver(other, recipient) && !job.complete(), "Delivery bypass.")
	job.due_time = world.time
	TEST_ASSERT(!job.deliver(player, recipient) && till.account_balance == original && !length(broker.personal_offer(player)["rewards"]), "Expired job did not refund.")
	SSeconomy.cyberpunk_contracts -= "[job.id]"
	qdel(job)
	TEST_ASSERT(broker.offer_job(player, "tools"), "Repeat after timeout failed.")
	job = player.mind.courier_job
	for(var/route in list("food", "clothing"))
		TEST_ASSERT(job.fail("Abandoned") && !length(broker.personal_offer(player)["rewards"]), "Abandoned job issued an offer.")
		SSeconomy.cyberpunk_contracts -= "[job.id]"
		qdel(job)
		TEST_ASSERT(broker.offer_job(player, route), "Failed route [route].")
		job = player.mind.courier_job
		TEST_ASSERT(!job.deliver(player, recipient), "Delivered to wrong vendor.")
	recipient = allocate(/mob/living/carbon/human/cyberpunk_npc/vendor/clothing, get_step(base, NORTH))
	recipient.cyberpunk_vendor_stall_turf = get_turf(recipient)
	recipient.cyberpunk_work_point = allocate(/obj/effect/landmark/cyberpunk_npc_trader/clothing, recipient.loc)
	recipient.cyberpunk_set_vendor_open(TRUE)
	TEST_ASSERT(job.deliver(player, recipient) && wallet.account_balance == job.payment, "Delivery incomplete.")
	TEST_ASSERT(!job.deliver(player, recipient) && !job.complete(), "Repeated payment.")
	TEST_ASSERT(length(broker.personal_offer(player)["rewards"]) && !length(broker.personal_offer(other)["rewards"]), "Namesake saw the private listing.")
	wallet.account_balance = 0
	TEST_ASSERT(!job.purchase(player, broker) && !job.purchased, "Lost reward on insufficient funds.")
	wallet.account_balance = 500
	player.dropItemToGround(badge)
	other.equip_to_slot(badge, ITEM_SLOT_NECK)
	TEST_ASSERT(!job.purchase(other, broker), "Namesake with the same card bought a private reward.")
	other.dropItemToGround(badge)
	player.equip_to_slot(badge, ITEM_SLOT_NECK)
	TEST_ASSERT(job.purchase(player, broker) && !job.purchase(player, broker) && wallet.account_balance == 500 - job.price, "Single-use listing failed.")
	TEST_ASSERT(locate(/obj/item/clothing/neck/scarf/cyan/cp13_express) in player.held_items, "Scarf not issued.")
	var/obj/item/food/bread/plain/bread = allocate(__IMPLIED_TYPE__, base)
	TEST_ASSERT_EQUAL(broker.cyberpunk_npc_profile.get_sell_price(bread), 6, "Fixer quote must be below the specialist.")
	player.put_in_hands(bread)
	var/old_money = wallet.account_balance
	TEST_ASSERT(broker.cyberpunk_npc_profile.sell_item(player, REF(bread)) && wallet.account_balance == old_money + 6, "Fixer purchase failed.")
	SSeconomy.cyberpunk_contracts -= "[job.id]"
	SScyberpunk_property.cyberpunk_businesses -= "[shop.id]"
	qdel(job)
	qdel(shop)
	qdel(till)

/datum/unit_test/cp13_npc_street/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/mob/living/carbon/human/customer = cp13_demon_subject()
	customer.set_combat_mode(FALSE)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, "Pedestrian", null)
	badge.registered_account = wallet
	wallet.account_balance = 100
	customer.equip_to_slot(badge, ITEM_SLOT_NECK)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/npc = allocate(__IMPLIED_TYPE__, get_step(base, EAST))
	TEST_ASSERT(npc.cyb_adopt_street_role("troublemaker"), "No troublemaker.")
	npc.set_combat_mode(FALSE)
	var/budget = npc.cp13_wallet().account_balance
	TEST_ASSERT(npc.cp13_collect_demand(customer, wallet), "An accepted payment failed.")
	TEST_ASSERT(wallet.account_balance == 80 && npc.cp13_wallet().account_balance == budget + 20, "Street payment was not transferred.")
	customer.set_combat_mode(TRUE)
	TEST_ASSERT(npc.cp13_risky_mark(customer) && !npc.cp13_collect_demand(customer, wallet), "Do not charge a threatening target.")
	customer.set_combat_mode(FALSE)
	var/obj/item/knife/knife = allocate(__IMPLIED_TYPE__, base)
	customer.put_in_active_hand(knife)
	TEST_ASSERT(npc.cp13_risky_mark(customer), "No weapon check.")
	customer.dropItemToGround(knife)
	var/guard_type = /mob/living/carbon/human/cyberpunk_npc/security
	var/datum/cyberpunk_city_staff_slot/slot = allocate(__IMPLIED_TYPE__, 1, "police", null, guard_type, list(base))
	allocate(guard_type, get_step(base, NORTH), null, slot)
	TEST_ASSERT(npc.cp13_risky_mark(customer), "Ignoring visible patrol.")
	TEST_ASSERT(SScyberpunk_city_ai.cp13_file_report(base, "вымогательство"), "Report not posted.")
	TEST_ASSERT(!SScyberpunk_city_ai.cp13_file_report(base, "вымогательство") && !SScyberpunk_city_ai.cp13_file_report(base, "secret name"), "Duplicate report or leaked identity.")
	if(!npc.get_neural_interface())
		var/obj/item/organ/cyberimp/brain/neural_interface/bridge = allocate(__IMPLIED_TYPE__)
		bridge.Insert(npc, special = TRUE)
	TEST_ASSERT(npc.start_cyberspace_session(), "NPC did not connect.")
	var/datum/cyberspace_session/session = npc.cyberspace_session
	var/obj/effect/cyberspace_object_trace/trace = allocate(__IMPLIED_TYPE__, session.avatar_origin)
	allocate(/obj/effect/cyberspace_node_shell, session.avatar_origin)
	TEST_ASSERT(istype(npc.cp13_net_landmark(session), /obj/effect/cyberspace_object_trace), "No interest in local traces.")
	npc.cyb_street_role = "informant"
	TEST_ASSERT(istype(npc.cp13_net_landmark(session), /obj/effect/cyberspace_node_shell), "Informant ignored nearby node.")
	npc.cp13_net_target = WEAKREF(trace)
	npc.cp13_net_until = world.time + 10 SECONDS
	TEST_ASSERT(npc.cp13_net_walk() && session.active && npc.cp13_net_until == world.time + 4 SECONDS, "No inspection on arrival.")
	TEST_ASSERT(npc.cp13_net_walk() && get_turf(session.avatar) == session.avatar_origin, "Wandered off during inspection.")
	npc.ai_controller.set_blackboard_key(BB_CP_PANIC_UNTIL, world.time + 2 SECONDS)
	TEST_ASSERT(npc.cp13_net_walk() && !npc.cyberspace_session && !npc.cp13_net_until, "Did not return on danger.")

/datum/unit_test/cp13_npc_taxi/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/stop = run_loc_floor_top_right
	var/obj/vehicle/sealed/car/cyberpunk/car = allocate(__IMPLIED_TYPE__, start)
	STOP_PROCESSING(SSfastprocess, car)
	var/obj/item/cyberpunk_vehicle_part/taximeter/module = allocate(__IMPLIED_TYPE__)
	car.install_vehicle_part(module.build_part_datum())
	var/mob/living/carbon/human/driver = cp13_demon_subject()
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, "Driver", null)
	badge.registered_account = wallet
	wallet.account_balance = 100
	driver.equip_to_slot(badge, ITEM_SLOT_NECK)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.cabin_action(driver, "startTaxi", list()), "Meter unavailable.")
	var/mob/living/carbon/human/cyberpunk_npc/bystander/customer = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	var/datum/bank_account/budget = customer.cp13_wallet()
	TEST_ASSERT(car.cp13_board_customer(customer, stop), "Customer did not board.")
	car.mob_exit(customer, TRUE)
	TEST_ASSERT(budget.account_balance == 100 && wallet.account_balance == 100, "Paid for an incomplete journey.")
	customer.forceMove(get_step(start, NORTH))
	TEST_ASSERT(car.cp13_board_customer(customer, stop), "Customer did not return.")
	car.taxi_trip.pixels += 10 * ICON_SIZE_X
	car.forceMove(stop)
	car.cp13_check_stop(WEAKREF(customer), car.taxi_sequence, world.time + 10 SECONDS)
	TEST_ASSERT(customer.loc != car && budget.account_balance == 88 && wallet.account_balance == 112, "One trip should cost 12. Balances [budget.account_balance] / [wallet.account_balance].")
	TEST_ASSERT(!car.taxi_trip.settle(customer), "Duplicate charge.")

/datum/unit_test/cp13_npc_vend/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/near = get_step(start, NORTH)
	var/datum/cyberpunk_business/shop = allocate(__IMPLIED_TYPE__)
	shop.legal = FALSE
	shop.id = -39415
	shop.terminal = allocate(/obj/machinery/computer/business_terminal, get_step(start, EAST))
	var/datum/bank_account/till = allocate(__IMPLIED_TYPE__, "Vending", null)
	shop.account_id = till.account_id
	till.account_balance = 0
	SScyberpunk_property.cyberpunk_businesses["[shop.id]"] = shop
	var/obj/machinery/vending/snack/machine = allocate(__IMPLIED_TYPE__, near)
	var/obj/item/cyberpunk_machine_module/business_vending_bus/bus = allocate(__IMPLIED_TYPE__, start)
	TEST_ASSERT(machine.apply_cyberpunk_module(bus.create_module_datum()), "Vending module rejected.")
	machine.cyberpunk_business_id = shop.id
	machine.set_machine_stat(0)
	var/mob/living/carbon/human/cyberpunk_npc/bystander/guest = allocate(__IMPLIED_TYPE__, start)
	var/datum/bank_account/wallet = guest.cp13_wallet()
	var/datum/cp13_venue/venue = new(shop)
	shop.venue = venue
	venue.entrance = start
	var/datum/cp13_service_place/place = new(venue, start, machine)
	venue.places += place
	TEST_ASSERT(venue.set_open(TRUE), "No self-service.")
	var/datum/data/vending_product/product
	var/list/offer
	for(var/datum/data/vending_product/candidate as anything in machine.product_records)
		offer = place.machine_offer(candidate)
		if(offer)
			product = candidate
			break
	TEST_ASSERT(product, "No affordable stock.")
	var/stock = product.amount
	wallet.account_balance = offer["price"]
	TEST_ASSERT(place.reserve(guest, offer), "No vending ticket.")
	product.amount = 0
	place.tick_visit()
	TEST_ASSERT(wallet.account_balance == offer["price"] && !place.guest, "Charged after stock disappeared.")
	product.amount = stock
	TEST_ASSERT(place.reserve(guest, offer), "Vending queue stuck.")
	place.tick_visit()
	TEST_ASSERT(wallet.account_balance == 0 && till.account_balance > 0 && product.amount == stock - 1, "Machine sale failed.")
	venue.set_open(FALSE)
	SScyberpunk_property.cyberpunk_businesses -= "[shop.id]"

/datum/unit_test/cp13_npc_market_layout/Run()
	if(SSmapping.current_map.map_name != "Cyberpunk Test")
		return
	var/checked = 0
	var/mob/living/carbon/human/customer = cp13_demon_subject()
	customer.set_combat_mode(FALSE)
	for(var/mob/living/carbon/human/cyberpunk_npc/vendor/seller in SScyberpunk_city_ai.city_scheduled_npcs)
		var/turf/stall = seller.cyberpunk_vendor_stall_turf
		if(!stall)
			continue
		var/direction = WEST
		if(istype(seller, /mob/living/carbon/human/cyberpunk_npc/vendor/implants))
			direction = SOUTH
		else if(istype(seller, /mob/living/carbon/human/cyberpunk_npc/vendor/motor))
			direction = NORTH
		var/obj/structure/table/counter = locate() in get_step(stall, direction)
		TEST_ASSERT(counter, "Missing counter [AREACOORD(stall)].")
		var/turf/approach = get_step(counter, direction)
		TEST_ASSERT(!approach.density && !isspaceturf(approach) && !(locate(/obj/structure/bed) in approach), "Blocked approach [AREACOORD(counter)].")
		for(var/obj/obstacle in approach)
			TEST_ASSERT(!obstacle.density || !obstacle.anchored, "Permanent obstacle [obstacle] at [AREACOORD(approach)].")
		customer.forceMove(approach)
		TEST_ASSERT(customer.Adjacent(counter) && can_see(customer, stall, 2), "Cannot reach counter [AREACOORD(counter)].")
		if(seller.loc == stall)
			TEST_ASSERT_EQUAL(counter.cp13_counter_vendor(customer), seller, "Wrong seller [AREACOORD(counter)].")
		for(var/obj/machinery/computer/business_terminal/terminal in get_area(counter))
			TEST_FAIL("Unexpected business controls at the counter [AREACOORD(terminal)].")
		checked++
	TEST_ASSERT_EQUAL(checked, 11, "Expected ten market counters and a fixer.")
	var/list/cast = list()
	for(var/mob/living/carbon/human/cyberpunk_npc/bystander/npc in GLOB.mob_living_list)
		if(npc.cp13_initial_role)
			cast[npc.cp13_initial_role]++
			if(npc.cp13_initial_role == "netrunner")
				TEST_ASSERT(npc.cp13_net_at && npc.has_neural_implant(), "No civilian netrunner.")
			else if(npc.cp13_initial_role != "ordinary")
				TEST_ASSERT_EQUAL(npc.cyb_street_role, npc.cp13_initial_role, "Role not initialized.")
	TEST_ASSERT(length(cast) == 13 && cast["troublemaker"] == 2 && cast["unstable"] == 1, "Incomplete map cast [json_encode(cast)].")

/datum/unit_test/cp13_npc_professions/Run()
	// Check separate starting budgets, then all six jobs on one mind with accumulated offers.
	// The netrunner stocks blank shards only after Benn has researched T1 media.
	var/datum/cyberpunk_corporation/benn
	var/list/original
	if(cyberpunk_reorganized_corporations())
		benn = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_BENN)
		original = benn.unlocked_technologies
		benn.unlocked_technologies = original.Copy()
		benn.unlocked_technologies["cp13_deck"] = TRUE
	run_jobs(TRUE)
	if(benn)
		benn.unlocked_technologies = original
	run_jobs(FALSE)

/datum/unit_test/cp13_npc_professions/proc/run_jobs(independent)
	var/turf/base = run_loc_floor_bottom_left
	var/turf/near = get_step(base, EAST)
	var/mob/living/carbon/human/player
	var/mob/living/carbon/human/other = cp13_demon_subject()
	var/datum/bank_account/wallet
	var/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/broker = allocate(__IMPLIED_TYPE__, near)
	broker.cyberpunk_vendor_stall_turf = near
	broker.cyberpunk_work_point = allocate(/obj/effect/landmark/cyberpunk_npc_trader/fixer, near)
	broker.cyberpunk_set_vendor_open(TRUE)
	var/datum/cyberpunk_business/shop = broker.cyb_get_stall_business()
	var/datum/bank_account/till = shop.get_account()
	var/list/routes = list("tools" = SKILL_ATHLETICS, "data" = SKILL_HACKING, "cook" = SKILL_COOKING, "repair" = SKILL_ELECTRICS)
	var/list/supplies = list("data" = list("shard"), "cook" = list("burger_bun", "burger_patty"), "repair" = list("screwdriver", "cable_coil"))
	var/list/net_income = list("tools" = 150, "data" = 150, "cook" = 175, "repair" = 195)
	if(!independent)
		routes["food"] = SKILL_ATHLETICS
		routes["clothing"] = SKILL_ATHLETICS
	var/list/jobs = list()
	for(var/route in routes)
		if(independent || !player)
			player = cp13_demon_subject()
			var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
			wallet = allocate(/datum/bank_account, "Freelancer [route]", null)
			badge.registered_account = wallet
			wallet.account_balance = 300
			player.equip_to_slot(badge, ITEM_SLOT_NECK)
		player.mind.set_character_skill_level(routes[route], 3, free = TRUE)
		var/start_balance = wallet.account_balance
		var/total = till.account_balance + start_balance
		TEST_ASSERT(broker.offer_job(player, route), "Cannot accept [route].")
		var/datum/cyberpunk_contract/fixer/job = player.mind.courier_job
		var/mob/living/carbon/human/cyberpunk_npc/vendor/seller = allocate(job.recipient_type, get_step(base, NORTH))
		seller.cyberpunk_vendor_stall_turf = seller.loc
		seller.cyberpunk_work_point = allocate(/obj/effect/landmark/cyberpunk_npc_trader, seller.loc)
		seller.cyberpunk_set_vendor_open(TRUE)
		var/datum/cyberpunk_business/store = seller.cyb_get_stall_business()
		var/datum/bank_account/register = store.get_account()
		var/opening = register.account_balance
		var/list/parts = list()
		if(independent)
			for(var/id in supplies[route])
				TEST_ASSERT(seller.cyberpunk_npc_profile.buy_item(player, id), "Could not buy [id] at [job.target_text].")
				var/datum/cyberpunk_npc_shop_item/entry = seller.cyberpunk_npc_profile.get_shop_item(id)
				var/obj/item/material = locate(entry.item_path) in player.held_items
				TEST_ASSERT(material && player.dropItemToGround(material), "Missing purchase [id].")
				parts[id] = material
		var/before = wallet.account_balance
		TEST_ASSERT(!broker.offer_job(player, "food") && !job.deliver(other, seller), "Two jobs or wrong contractor.")
		TEST_ASSERT_EQUAL(length(broker.personal_offer(player)["rewards"]), (independent ? 0 : length(jobs)), "Lost earlier offer.")
		switch(route)
			if("tools", "food", "clothing")
				var/obj/item/package = job.parcel.resolve()
				player.dropItemToGround(package)
				TEST_ASSERT(!job.deliver(player, seller), "Missing luggage accepted.")
				player.put_in_hands(package)
			if("repair")
				var/obj/item/cp13_service_relay/relay = job.parcel.resolve()
				var/obj/item/screwdriver/driver = independent ? parts["screwdriver"] : allocate(/obj/item/screwdriver, base)
				var/obj/item/stack/cable_coil/cable = independent ? parts["cable_coil"] : allocate(/obj/item/stack/cable_coil, base, 2)
				var/units = cable.amount
				TEST_ASSERT(!job.deliver(player, seller) && relay.item_interaction(player, cable) == ITEM_INTERACT_BLOCKING, "Broken or sealed relay accepted.")
				player.put_in_hands(driver)
				TEST_ASSERT(relay.item_interaction(player, driver) == ITEM_INTERACT_SUCCESS && relay.cover_open, "Could not open relay.")
				player.dropItemToGround(driver)
				player.put_in_hands(cable)
				TEST_ASSERT(relay.item_interaction(player, cable) == ITEM_INTERACT_SUCCESS && (QDELETED(cable) ? units == 1 : cable.amount == units - 1), "Wiring was not replaced.")
				TEST_ASSERT(!job.deliver(player, seller), "Open relay accepted.")
				if(!QDELETED(cable))
					TEST_ASSERT(relay.item_interaction(player, cable) == ITEM_INTERACT_BLOCKING, "Cable charged twice.")
					player.dropItemToGround(cable)
				player.put_in_hands(driver)
				TEST_ASSERT(relay.item_interaction(player, driver) == ITEM_INTERACT_SUCCESS && !relay.cover_open, "Could not close relay.")
				player.dropItemToGround(driver)
			if("cook")
				var/obj/item/food/burger/plain/bought = allocate(__IMPLIED_TYPE__, base)
				player.put_in_hands(bought)
				TEST_ASSERT(!job.deliver(player, seller), "Accepted retail food.")
				player.dropItemToGround(bought)
				if(!independent)
					allocate(/obj/item/food/bun, base)
					allocate(/obj/item/food/patty/plain, base)
				var/datum/component/personal_crafting/unit_test/kitchen = player.AddComponent(__IMPLIED_TYPE__)
				var/datum/crafting_recipe/food/burger/recipe = allocate(__IMPLIED_TYPE__)
				var/obj/item/food/burger/plain/burger = kitchen.construct_item(player, recipe)
				TEST_ASSERT(istype(burger), "Burger recipe failed [burger].")
				player.put_in_hands(burger)
				var/datum/component/edible/meal = burger.GetComponent(/datum/component/edible)
				meal.bitecount = 1
				TEST_ASSERT(!job.deliver(player, seller), "Accepted half a burger.")
				meal.bitecount = 0
			if("data")
				var/obj/item/cyberdemon_disk/chip = independent ? parts["shard"] : allocate(/obj/item/cyberdemon_disk/prebuilt, base)
				player.put_in_active_hand(chip)
				var/programs = length(chip.demons)
				player.mind.cyber_net_data = 7
				TEST_ASSERT(chip.download_net_data(player, 4) && !job.deliver(player, seller) && chip.stored_net_data == 4, "Partial transfer lost data.")
				TEST_ASSERT(chip.download_net_data(player, 3) && job.deliver(player, seller), "Full disk rejected.")
				TEST_ASSERT(player.is_holding(chip) && chip.stored_net_data == 2 && length(chip.demons) == programs && (independent || programs), "Disk, programs or change lost.")
				player.dropItemToGround(chip)
		if(route != "data")
			TEST_ASSERT(job.deliver(player, seller), "Hand-in failed [route].")
		TEST_ASSERT(wallet.account_balance == before + job.payment && !job.deliver(player, seller) && !broker.offer_job(player, route), "Duplicate or missing payout [route].")
		TEST_ASSERT_EQUAL(wallet.account_balance + till.account_balance + register.account_balance - opening, total, "Money lost [route].")
		if(independent)
			TEST_ASSERT_EQUAL(wallet.account_balance - start_balance, net_income[route], "Unexpected profit [route].")
			log_world("CP13 profession [route] paid=[start_balance - before] earned=[job.payment] balance=[wallet.account_balance]")
		jobs[job] = player
		SScyberpunk_property.cyberpunk_businesses -= "[store.id]"
		qdel(store)
		qdel(register)
		seller.moveToNullspace()
	TEST_ASSERT_EQUAL(length(broker.personal_offer(other)["rewards"]), 0, "Other buyer saw private stock.")
	for(var/datum/cyberpunk_contract/fixer/job as anything in jobs)
		player = jobs[job]
		wallet = player.get_bank_account()
		var/combined = wallet.account_balance + till.account_balance
		TEST_ASSERT(!job.purchase(other, broker) && job.purchase(player, broker) && !job.purchase(player, broker), "Personal purchase failed [job.title].")
		var/obj/item/reward = locate(job.paid_item) in player.held_items
		TEST_ASSERT(reward, "Wrong reward.")
		qdel(reward)
		TEST_ASSERT_EQUAL(till.account_balance + wallet.account_balance, combined, "Money lost on buyback.")
		SSeconomy.cyberpunk_contracts -= "[job.id]"
		qdel(job)
	TEST_ASSERT_EQUAL(length(broker.personal_offer(player)["rewards"]), 0, "Sold out items still listed.")
	SScyberpunk_property.cyberpunk_businesses -= "[shop.id]"
	qdel(shop)
	qdel(till)

/datum/unit_test/cp13_npc_spending/Run()
	var/turf/base = run_loc_floor_bottom_left
	for(var/rich in list(FALSE, TRUE))
		var/mob/living/carbon/human/cyberpunk_npc/bystander/customer = allocate(__IMPLIED_TYPE__, base)
		if(rich)
			customer.cyb_adopt_street_role("wealthy")
		var/datum/bank_account/wallet = customer.cp13_wallet()
		var/cap = rich ? 500 : 100
		var/daily = rich ? 250 : 75
		TEST_ASSERT_EQUAL(wallet.account_balance, cap, "Initial allowance.")
		var/initial_time = world.time
		wallet.account_balance = 0
		for(var/period in 1 to 6)
			var/now = initial_time + period * (30 MINUTES)
			customer.cp13_refresh_allowance(now - 1)
			TEST_ASSERT_EQUAL(wallet.account_balance, 0, "Early refill.")
			customer.cp13_refresh_allowance(now)
			customer.cp13_refresh_allowance(now)
			TEST_ASSERT_EQUAL(wallet.account_balance, daily, "Missing or duplicate refill.")
			wallet.account_balance = 0
		customer.cp13_refresh_allowance(initial_time + 9 * (30 MINUTES))
		TEST_ASSERT_EQUAL(wallet.account_balance, daily, "No back pay for missed periods.")
		wallet.account_balance = cap + 20
		customer.cp13_refresh_allowance(initial_time + 10 * (30 MINUTES))
		TEST_ASSERT_EQUAL(wallet.account_balance, cap + 20, "Lost tips or unbounded allowance.")

/datum/unit_test/cp13_passport_rep/Run()
	var/datum/cp13_rep_account/sender = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_rep_account/receiver = allocate(__IMPLIED_TYPE__)
	sender.owner_key = "sender"
	receiver.owner_key = "receiver"
	var/datum/cp13_passport/author = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/alt = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/target = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/other = allocate(__IMPLIED_TYPE__)
	author.account = sender
	alt.account = sender
	target.account = receiver
	other.account = receiver
	author.number = "BC-1"
	author.full_name = "Алина"
	alt.number = "BC-2"
	target.number = "BC-3"
	other.number = "BC-4"
	var/now = 10 DAYS
	var/datum/cp13_passport_registry/registry = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/npc = allocate(__IMPLIED_TYPE__)
	registry.index_record(npc)
	TEST_ASSERT(!registry.register_participant(npc), "An NPC cannot enter the player list.")
	registry.index_record(author)
	registry.register_participant(author)
	TEST_ASSERT(!target.review(author, 2), "A saved but unplayed character must not be a target.")
	for(var/datum/cp13_passport/played as anything in list(alt, target, other))
		registry.index_record(played)
		registry.register_participant(played)
	TEST_ASSERT_EQUAL(length(registry.participants), 2, "A second character does not create another player.")
	TEST_ASSERT_EQUAL(length(registry.player_documents), 4, "Keep every played character available for IC reviews.")
	TEST_ASSERT(!registry.eligible_candidate(target, author, TRUE), "An older character must not duplicate an account in the award list.")
	TEST_ASSERT(registry.eligible_candidate(other, author, TRUE), "Keep the most recent played character for the award.")
	TEST_ASSERT(registry.eligible_candidate(target, author, FALSE), "An IC review may name an earlier character.")
	TEST_ASSERT(!registry.eligible_candidate(alt, author, TRUE) && !registry.eligible_candidate(npc, author, TRUE), "Hide self and NPCs.")
	TEST_ASSERT(!target.commend(author, now), "Account REP is locked during play.")
	TEST_ASSERT(!other.review(author, 3) && !other.review(author, -1) && !other.review(author, null), "Reject malformed ratings.")
	TEST_ASSERT(other.review(author, 0, ""), "Zero stars without a comment must work in the registry.")
	TEST_ASSERT_EQUAL(other.rep, -1, "Negative reviews change character REP.")
	TEST_ASSERT(!other.review(author, 2) && !target.review(alt, 2), "Changing either character cannot bypass the account-pair limit.")
	TEST_ASSERT_EQUAL(receiver.rep, 0, "IC reviews cannot change account REP.")
	registry.seal_participants()
	TEST_ASSERT(!registry.register_participant(target), "The participant list freezes when credits start.")
	TEST_ASSERT(!target.commend(author, now) && !author.review(target, 1), "The credits are not the results window.")
	registry.results_until = world.time + registry.results_duration
	TEST_ASSERT_EQUAL(registry.results_duration, 2 MINUTES, "Give participants two full minutes after credits.")
	TEST_ASSERT(!alt.commend(author, now) && !alt.review(author, 2), "Self-awards across characters must fail.")
	TEST_ASSERT(!npc.commend(author, now) && !target.commend(npc, now), "NPCs cannot give or receive REP.")
	TEST_ASSERT(target.commend(author, now), "First commendation should be accepted.")
	TEST_ASSERT_EQUAL(receiver.rep, 1, "An award must increase account REP once.")
	TEST_ASSERT_EQUAL(target.rep, 0, "A commendation must never affect character REP.")
	TEST_ASSERT(!other.commend(alt, now + 29 DAYS), "Changing either character must not bypass the account cooldown.")
	TEST_ASSERT(!target.review(author, 1), "The registry and end report share the same review limit.")
	TEST_ASSERT(author.review(target, 1) && author.rep == 0, "The reverse pair may leave a neutral review.")
	TEST_ASSERT(other.commend(alt, now + 30 DAYS), "Cooldown expires after 30 days.")
	TEST_ASSERT_EQUAL(receiver.rep, 2, "The next award counts for the account.")
	TEST_ASSERT_EQUAL(other.rep, -1, "Neither award changes the character score.")
	registry.results_until = world.time
	TEST_ASSERT(!author.commend(target, now), "An expired report cannot award REP.")
	other.record_contract(CYBERPUNK_CONTRACT_DELIVERY, TRUE)
	other.record_contract(CYBERPUNK_CONTRACT_GUARD, FALSE)
	other.show_photo = TRUE
	var/datum/cp13_passport/restored = allocate(__IMPLIED_TYPE__)
	restored.load_history(json_decode(json_encode(other.history())))
	var/datum/cp13_rep_account/next_receiver = allocate(__IMPLIED_TYPE__)
	next_receiver.owner_key = receiver.owner_key
	next_receiver.awarded = json_decode(json_encode(receiver.awarded))
	restored.account = next_receiver
	var/datum/cp13_passport_registry/next_round = allocate(__IMPLIED_TYPE__)
	next_round.index_record(restored)
	next_round.register_participant(restored)
	next_round.index_record(author)
	next_round.register_participant(author)
	TEST_ASSERT_EQUAL(restored.number, other.number, "Document identity must survive a save cycle.")
	TEST_ASSERT_EQUAL(restored.rep, other.rep, "Character REP must survive a save cycle.")
	TEST_ASSERT_EQUAL(restored.reviews[1]["author"], author.full_name, "Reviews must retain the IC signature.")
	TEST_ASSERT_EQUAL(restored.stars[1], 1, "Zero-star reviews must remain visible.")
	TEST_ASSERT_EQUAL(restored.completed(), 1, "Only completed contracts contribute to EX.")
	TEST_ASSERT_EQUAL(restored.results[CYBERPUNK_CONTRACT_GUARD][2], 1, "Failures must be counted by contract type.")
	TEST_ASSERT(restored.show_photo && restored.review(author, 2), "Consent persists. Review limits reset with the round.")
	TEST_ASSERT_EQUAL(restored.rep, 0, "A positive review must add one point to character REP.")
	next_round.seal_participants()
	next_round.results_until = world.time + next_round.results_duration
	TEST_ASSERT(!restored.commend(author, now + 31 DAYS), "Changing rounds must not clear the cooldown.")

/datum/unit_test/cp13_rep_cooldown_persistence/Run()
	var/datum/cp13_passport_registry/registry = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/author = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/target = allocate(__IMPLIED_TYPE__)
	author.account = allocate(/datum/cp13_rep_account)
	target.account = allocate(/datum/cp13_rep_account)
	author.account.owner_key = "sender"
	target.account.owner_key = "recipient"
	for(var/datum/cp13_passport/profile as anything in list(author, target))
		registry.index_record(profile)
		registry.register_participant(profile)
	registry.seal_participants()
	registry.results_until = world.time + registry.results_duration
	// A realistic decisecond timestamp that loses precision as a bare JSON number.
	var/now = 8500000000 + 2048
	TEST_ASSERT(target.commend(author, now), "Initial award rejected.")
	target.account.awarded = json_decode(json_encode(target.account.awarded))
	TEST_ASSERT_EQUAL(target.account.remaining(author.account, now), 30 DAYS, "Saving and reloading must not shift the cooldown.")
	TEST_ASSERT(!target.commend(author, now + 30 DAYS - 1024), "Account REP became available early.")
	TEST_ASSERT(target.commend(author, now + 30 DAYS), "Account REP should unlock after exactly 30 days.")
	target.account.awarded[author.account.owner_key] = 10 DAYS
	TEST_ASSERT_EQUAL(target.account.remaining(author.account, 39 DAYS), 1 DAYS, "Numeric timestamps in existing saves still count.")
	TEST_ASSERT_EQUAL(target.account.remaining(author.account, 40 DAYS), 0, "Old cooldowns must expire.")

/datum/unit_test/cp13_rep_transfer_percent/Run()
	var/datum/cp13_rep_account/account = allocate(__IMPLIED_TYPE__)
	var/list/scores = list(0, 19, 20, 39, 40, 59, 60, 79, 80, 200)
	var/list/rates = list(10, 10, 10.25, 10.25, 10.5, 10.5, 10.75, 10.75, 11, 11)
	for(var/index in 1 to length(scores))
		account.rep = scores[index]
		TEST_ASSERT_EQUAL(account.transfer_percent(), rates[index], "Wrong transfer rate for REP [account.rep].")

/datum/unit_test/cp13_passport_registry/Run()
	var/datum/cp13_passport_registry/registry = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/first = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/second = allocate(__IMPLIED_TYPE__)
	first.full_name = "Алекс"
	second.full_name = first.full_name
	registry.index_record(first)
	second.number = first.number
	registry.index_record(second)
	TEST_ASSERT(first.number != second.number && length(registry.records) == 2, "Names and stale IDs must not merge records.")
	var/obj/item/card/id/card = allocate(__IMPLIED_TYPE__)
	card.city_passport = first
	var/mob/living/carbon/human/consistent/holder = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	holder.put_in_hands(card)
	TEST_ASSERT_EQUAL(card.city_passport, first, "Card transfer must keep the original passport.")
	first.prepare()
	var/list/previous = first.reviews
	first.prepare()
	TEST_ASSERT_EQUAL(previous, first.reviews, "NPC records must not reroll when reopened.")
	first.show_photo = FALSE
	first.portrait = "cached"
	TEST_ASSERT(!first.photo(), "Hiding a cached portrait must take effect immediately.")

/datum/unit_test/cp13_examine_profile/Run()
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	person.age = 25
	var/datum/preference/text/profile_image/headshot/portrait = GLOB.preference_entries[/datum/preference/text/profile_image/headshot]
	var/datum/preference/text/profile_image/art/gallery = GLOB.preference_entries[/datum/preference/text/profile_image/art]
	var/datum/preference/text/profile_image/nsfw_art/private_gallery = GLOB.preference_entries[/datum/preference/text/profile_image/nsfw_art]
	var/datum/preference/text/nsfw_flavor_text/private_text = GLOB.preference_entries[/datum/preference/text/nsfw_flavor_text]
	var/datum/preference/text/flavor_text/public_text = GLOB.preference_entries[/datum/preference/text/flavor_text]
	var/link_a = "https://i.postimg.cc/abc/image.png"
	var/link_b = "https://i.ibb.co/abc/image.webp"
	TEST_ASSERT(isnull(portrait.deserialize("[link_a]\n[link_b]")), "A portrait can only contain one image.")
	TEST_ASSERT(isnull(gallery.deserialize("https://i.imgur.com.example.org/a.png")), "Only supported hosts are valid.")
	TEST_ASSERT(isnull(gallery.deserialize("https://i.imgur.com/a.html")), "Reject gallery pages.")
	TEST_ASSERT(isnull(gallery.deserialize("http://i.imgur.com/a.jpg")), "Require HTTPS.")
	var/list/too_many = list()
	for(var/i in 1 to 7)
		too_many += "https://i.imgur.com/[i].png"
	TEST_ASSERT(isnull(gallery.deserialize(jointext(too_many, "\n"))), "Reject more than six images.")
	portrait.apply_to_human(person, portrait.deserialize(link_a))
	gallery.apply_to_human(person, gallery.deserialize("[link_a]\n[link_a]\n"))
	private_gallery.apply_to_human(person, private_gallery.deserialize(link_b))
	public_text.apply_to_human(person, "Public")
	private_text.apply_to_human(person, "Private")
	var/datum/component/examine_panel/panel = person.AddComponent(/datum/component/examine_panel)
	var/list/normal = panel.profile_page()
	TEST_ASSERT_EQUAL(normal["headshot"], link_a, "Public portrait missing.")
	TEST_ASSERT_EQUAL(length(normal["arts"]), 1, "Deduplicate gallery images.")
	TEST_ASSERT_EQUAL(normal["flavor_text"], "Public", "Existing public description lost.")
	TEST_ASSERT(!findtext(json_encode(normal), "Private") && !findtext(json_encode(normal), link_b), "No NSFW fields in public data.")
	var/list/alternate = panel.profile_page(TRUE)
	TEST_ASSERT_EQUAL(alternate["flavor_text"], "Private", "Wrong tab content.")
	TEST_ASSERT_EQUAL(alternate["arts"][1], link_b, "Wrong gallery.")
	TEST_ASSERT(!alternate["headshot"], "No implicit fallback to the other tab.")
	TEST_ASSERT_EQUAL(panel.profile_page()["tab"], "sfw", "Tab choice cannot affect another reader.")
	var/list/chat = list()
	panel.on_examine(person, person, chat)
	TEST_ASSERT(!findtext(jointext(chat, " "), "Private"), "Adult text leaked into chat.")
	person.age = 17
	TEST_ASSERT_EQUAL(panel.profile_page(TRUE)["tab"], "sfw", "Underage characters only have a public profile.")
	portrait.apply_to_human(person, "")
	TEST_ASSERT(!panel.profile_page()["headshot"], "Clearing a portrait must work.")
	var/datum/cp13_passport/document = new
	document.subject = WEAKREF(person)
	document.show_photo = TRUE
	TEST_ASSERT(length(document.photo()) && !findtext(document.photo(), "https://"), "Passport should contain a sprite, not an image URL.")
	qdel(document)

/datum/unit_test/cp13_meta_progression/Run()
	var/list/curve = list(0, 100, 200, 350, 550, 800)
	for(var/level in 1 to 20)
		var/threshold = cp13_level_threshold(level)
		if(level <= length(curve))
			TEST_ASSERT_EQUAL(threshold, curve[level], "Wrong XP curve at level [level].")
		TEST_ASSERT_EQUAL(cp13_meta_level(threshold), level, "Threshold did not unlock the next level.")
		if(level > 1)
			TEST_ASSERT_EQUAL(cp13_meta_level(threshold - 1), level - 1, "Early level.")
	TEST_ASSERT_EQUAL(cp13_meta_level(99999), 20, "Level cap bypassed.")
	var/list/factors = list(10, 8, 6, 4, 2, 1)
	for(var/tier in 0 to 5)
		TEST_ASSERT_EQUAL(cp13_buyback_multiplier(5, tier), factors[tier + 1], "Wrong T5 buyback multiplier.")
		TEST_ASSERT_EQUAL(cp13_catalog_capacity(tier), 1 + FLOOR(tier / 2, 1), "Incorrect garage capacity.")
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.load_history(list("rep" = 5))
	TEST_ASSERT_EQUAL(profile.progress["funds"], 100, "Legacy character lost the initial grant.")
	profile.revived_at = 1 MINUTES
	TEST_ASSERT(!profile.eligible_to_save(TRUE, 16 MINUTES - 1), "Recent revival must freeze progress.")
	TEST_ASSERT(profile.eligible_to_save(TRUE, 16 MINUTES), "Exactly fifteen minutes must allow progression.")
	TEST_ASSERT(!profile.eligible_to_save(FALSE, 30 MINUTES), "Dead character saved.")

/datum/unit_test/cp13_meta_round/Run()
	var/datum/cp13_passport_registry/registry = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_rep_account/account = allocate(__IMPLIED_TYPE__)
	account.owner_key = "metatest"
	account.rep = 80
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	var/datum/cp13_passport/alt = allocate(__IMPLIED_TYPE__)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	profile.subject = WEAKREF(person)
	profile.mark_issued(person)
	for(var/obj/item/organ/cyberimp/issued in person.organs)
		TEST_ASSERT(!issued.cp13_storable(person), "Issued implant offered for buyback.")
	for(var/datum/cp13_passport/document as anything in list(profile, alt))
		document.account = account
		registry.index_record(document)
		registry.register_participant(document)
		document.earn(10000, 1000)
	alt.progress["items"]["kept"] = list("name" = "Jacket")
	alt.deployed["kept"] = WEAKREF(person)
	profile.progress["items"]["lost"] = list("name" = "Missing")
	profile.deployed["lost"] = WEAKREF(person)
	var/obj/item/clothing/under/color/grey/suit = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	person.put_in_hands(suit)
	TEST_ASSERT(profile.locker_action(person, null, TRUE) && length(profile.locker) == 1, "Cannot deposit clothing.")
	registry.seal_participants()
	registry.seal_participants()
	TEST_ASSERT(alt.frozen && alt.progress["items"]["kept"], "Missing body must not lose checked-out items.")
	TEST_ASSERT_EQUAL(alt.progress["funds"], 100, "Another character received the payment.")
	TEST_ASSERT_EQUAL(profile.progress["funds"], 1200, "Incorrect payment or duplicate settlement.")
	TEST_ASSERT_EQUAL(profile.progress["xp"], 110, "Incorrect XP conversion.")
	TEST_ASSERT(!profile.progress["items"]["lost"], "A missing item persisted.")
	TEST_ASSERT_EQUAL(length(profile.offers), 1, "Expected one new item.")
	var/id = profile.offers[1]
	TEST_ASSERT(!profile.buy_offer(id), "Purchased outside the report.")
	registry.results_until = world.time + 1 MINUTES
	var/price = profile.offers[id]["price"]
	profile.progress["funds"] = price - 1
	TEST_ASSERT(!profile.buy_offer(id), "Insufficient balance bypassed.")
	profile.progress["funds"] = price
	TEST_ASSERT(profile.buy_offer(id) && !profile.buy_offer(id), "Buyback must be single-use.")
	var/datum/cp13_passport/reloaded = allocate(__IMPLIED_TYPE__)
	reloaded.load_history(json_decode(json_encode(profile.history())))
	TEST_ASSERT_EQUAL(reloaded.progress["funds"], 0, "Zero balance got another starting grant.")
	reloaded.subject = WEAKREF(person)
	TEST_ASSERT(reloaded.checkout(id, person) && !reloaded.checkout(id, person), "Duplicate checkout.")
	reloaded.settle_equipment(person)
	TEST_ASSERT(reloaded.progress["items"][id] && !reloaded.offers[id], "Unchanged owned item charged twice.")
	reloaded.progress["items"] -= id
	TEST_ASSERT(profile.progress["items"][id], "Saved catalog aliased the live one.")

/datum/unit_test/cp13_meta_gear/Run()
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.character_id = "one"
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	profile.subject = WEAKREF(person)
	var/obj/item/clothing/suit/armor/vest/cyberpunk/anti_energy/vest = allocate(__IMPLIED_TYPE__)
	var/obj/item/stack/sheet/cloth/fabric = allocate(__IMPLIED_TYPE__)
	person.put_in_active_hand(vest)
	person.put_in_inactive_hand(fabric)
	var/result = profile.refit_clothing(person)
	TEST_ASSERT_EQUAL(vest.cyberpunk_equipment_material, "fabric", "Material change failed: [result]")
	TEST_ASSERT(cp13_gear_type(/obj/item/knife/cyberpunk/axe), "Melee weapon missing from wardrobe.")
	var/list/record = profile.gear_record(vest, get_turf(person))
	profile.progress["items"]["vest"] = record
	TEST_ASSERT(length(record["item_modules"]) > 0, "Armor has no captured modules.")
	TEST_ASSERT(!profile.set_starting_item("missing"), "Unknown preset accepted.")
	TEST_ASSERT(profile.set_starting_item("vest"), "Owned clothing not selectable.")
	TEST_ASSERT(!profile.set_starting_item("vest", "left"), "Clothing accepted an implant zone.")
	profile.checkout_presets(person)
	var/datum/weakref/worn_ref = profile.deployed["vest"]
	var/obj/item/worn = worn_ref?.resolve()
	TEST_ASSERT(istype(worn) && worn.loc == person, "Did not dress in selected armor.")
	TEST_ASSERT_EQUAL(worn.cyberpunk_equipment_material, "fabric", "Equipment reverted to the stock material.")
	TEST_ASSERT_EQUAL(length(worn.cyberpunk_modules), length(record["item_modules"]), "Armor modules changed on restore.")
	TEST_ASSERT(!cyberpunk_persistent_capture_movable(worn, get_turf(person), get_turf(person), null), "Owned gear cloned into property.")
	var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2/deck = allocate(__IMPLIED_TYPE__)
	profile.progress["items"]["deck"] = profile.gear_record(deck, get_turf(person))
	TEST_ASSERT(profile.checkout("deck", person, TRUE), "Could not install an owned operating system.")
	var/datum/weakref/deck_ref = profile.deployed["deck"]
	var/obj/item/organ/cyberimp/installed = deck_ref.resolve()
	TEST_ASSERT(installed.cp13_storable(person) && !installed.cp13_storable(), "Only a worn implant may bypass ABSTRACT.")
	profile.progress["items"]["spare"] = profile.progress["items"]["deck"].Copy()
	TEST_ASSERT(!profile.checkout("spare", person, TRUE) && !profile.deployed["spare"], "Conflicting implant replaced the original.")
	profile.settle_equipment(person)
	TEST_ASSERT(profile.progress["items"]["deck"] && profile.progress["items"]["spare"], "Equipped or undeployed implant disappeared.")
	TEST_ASSERT(!profile.offers["vest"], "Unchanged module set charged twice.")
	worn.cyberpunk_equipment_material = "composite"
	worn.recalculate_cyberpunk_equipment_stats()
	profile.settle_equipment(person)
	TEST_ASSERT_EQUAL(profile.offers["vest"]?["price"], 50, "Changed material must be quoted separately.")
	TEST_ASSERT_EQUAL(profile.progress["items"]["vest"]["equipment_material"], "fabric", "Unpaid modification persisted.")

/datum/unit_test/cp13_meta_shop/Run()
	var/list/goods = cyberpunk_city_shop_items(list("clothing", "toys"))
	var/list/paths = list()
	for(var/datum/cyberpunk_npc_shop_item/product as anything in goods)
		paths |= product.item_path
	for(var/path in list(/obj/item/instrument/soundhand_bass_guitar, /obj/item/clothing/suit/soundhand_white_jacket/tag, /obj/item/storage/dice))
		TEST_ASSERT(path in paths, "Missing model from city traders: [path].")
	QDEL_LIST(goods)

/datum/unit_test/cp13_test_catalog/Run()
	if(!cp13_test_catalog_open())
		return
	var/datum/client_interface/player = allocate(__IMPLIED_TYPE__)
	var/datum/preferences/prefs = allocate(/datum/preferences, player)
	prefs.path = null
	var/datum/preference/loadout/loadout = GLOB.preference_entries[/datum/preference/loadout]
	var/datum/loadout_item/dice = GLOB.all_loadout_datums[/obj/item/storage/dice]
	var/list/request = list("/obj/item/storage/dice" = list())
	TEST_ASSERT(dice?.cp13_starter() && length(loadout.deserialize(request, prefs)), "The playtest loadout did not retain the selected dice.")
	var/list/row = dice.to_ui_data()
	TEST_ASSERT_EQUAL(length(row["buyback"]), 6, "Missing a tier price for dice.")
	TEST_ASSERT_EQUAL(row["buyback"][1], max(1, get_cyberpunk_estimated_base_price_for_type(dice.item_path)), "Wrong base dice price.")
	var/datum/preference/body_modifications/mods = GLOB.preference_entries[/datum/preference/body_modifications]
	var/datum/preference_middleware/body_modifications/catalog = allocate(__IMPLIED_TYPE__, prefs)
	var/datum/body_modification/cybernetic_implant/chip
	for(var/list/entry as anything in catalog.get_constant_data())
		var/datum/body_modification/cybernetic_implant/model = GLOB.body_modifications[entry["key"]]
		if(istype(model) && model.implant_type == /obj/item/organ/cyberimp/arm/smart_link)
			chip = model
			TEST_ASSERT_EQUAL(length(entry["buyback"]), 6, "Missing implant tier prices.")
			break
	TEST_ASSERT(chip, "Smart link missing from the biometrics catalog.")
	var/list/raw = list()
	raw[chip.key] = list()
	var/list/chosen = mods.deserialize(raw, prefs)
	TEST_ASSERT(length(chosen) && mods.is_valid(chosen, prefs), "The selected implant did not survive loading.")
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	mods.apply_to_human(person, chosen)
	var/obj/item/organ/cyberimp/fitted = person.organs_slot[chip.get_slot_position()]
	TEST_ASSERT(istype(fitted, chip.implant_type), "The selected implant was not installed.")
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.mark_issued(person)
	TEST_ASSERT(fitted.cp13_issued && !fitted.cp13_storable(person), "Test implants must not become permanent assets.")
	person.cyberpunk_equip_loadout_item_to_named_slot(dice.item_path, "hand_l")
	var/obj/item/storage/dice/bag = locate() in person
	TEST_ASSERT(bag?.cp13_issued, "Mark trial equipment at creation, even when it cannot stay in the player's hands.")

	GLOB.cp13_test_catalog_enabled = FALSE
	var/kept_gear = length(loadout.deserialize(request, prefs))
	var/kept_implant = length(mods.deserialize(raw, prefs)) || mods.is_valid(raw, prefs)
	GLOB.cp13_test_catalog_enabled = TRUE
	TEST_ASSERT(!kept_gear && !kept_implant, "Closing the test catalog must reject previously saved trial choices.")

/datum/unit_test/cp13_meta_setup/Run()
	if(!cyberpunk_uses_city_comms())
		return
	var/datum/client_interface/player = allocate(__IMPLIED_TYPE__)
	var/datum/preferences/prefs = allocate(/datum/preferences, player)
	prefs.path = null
	var/list/budgets = list(3, 4, 5, 7, 8, 10)
	for(var/tier in 0 to 5)
		player.donator_level = tier
		TEST_ASSERT_EQUAL(prefs.get_loadout_max_points(), budgets[tier + 1], "Wrong start budget at T[tier].")
	TEST_ASSERT_EQUAL(prefs.cp13_level(), 1, "New character level.")
	TEST_ASSERT_EQUAL(prefs.get_character_role_attribute_budget(null), 31, "Level one bonus point.")
	var/datum/mind/view = allocate(/datum/mind)
	prefs.character_setup_attributes = list(ATTRIBUTE_STRENGTH = 18)
	prefs.apply_character_setup_to_mind(view)
	TEST_ASSERT_EQUAL(view.get_attribute_base_value(ATTRIBUTE_STRENGTH), 12, "Over-cap legacy attribute loaded.")
	view.set_attribute_value(ATTRIBUTE_STRENGTH, 13)
	TEST_ASSERT_EQUAL(view.get_attribute_base_value(ATTRIBUTE_STRENGTH), 13, "Setup limit leaked into in-round progression.")
	var/datum/preference/text/profile_image/art/gallery = GLOB.preference_entries[/datum/preference/text/profile_image/art]
	var/list/images = list()
	for(var/index in 1 to 16)
		images += "https://i.imgur.com/[index].png"
	TEST_ASSERT(gallery.deserialize(jointext(images, "\n"), prefs), "T5 must fit sixteen images.")
	player.donator_level = 4
	TEST_ASSERT(!gallery.deserialize(jointext(images, "\n"), prefs), "T4 must not fit sixteen images.")

/datum/unit_test/cp13_optional_studies/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	for(var/company_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		var/list/branches = list()
		for(var/key in tree.tiers)
			if(tree.tiers[key] != 1 || length(tree.profiles[key]) != 1 || !tree.available_to(company_id, key))
				continue
			var/direction = tree.directions[key]
			if(direction in branches)
				continue
			company.research_points = TECHWEB_TIER_1_POINTS
			TEST_ASSERT(company.unlock_technology(key), "Cannot start [direction] without playing a minigame.")
			TEST_ASSERT_EQUAL(company.research_points, 0, "A fresh research branch must charge full price.")
			branches += direction
		TEST_ASSERT_EQUAL(length(branches), 4, "Not all four branches could start without a minigame.")
		TEST_ASSERT(!length(company.study_cooldowns) && !length(company.technology_discount_points), "Pure research touched game state.")

/datum/unit_test/cp13_study_payouts/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/turf/floor_tile = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, floor_tile)
	worker.mind_initialize()
	var/obj/machinery/computer/corporate_data_terminal/station = allocate(__IMPLIED_TYPE__, floor_tile)
	station.set_machine_stat(0)
	var/obj/item/modular_computer/laptop/portable = allocate(__IMPLIED_TYPE__, floor_tile)
	var/list/roster = list(
		CYBERPUNK_CORP_BENN = list("triple_town", "finance"),
		CYBERPUNK_CORP_RYAZNOV = list("pipe_mania", "robozzle"),
		CYBERPUNK_CORP_STARLIGHT = list("papers_please", "minesweeper"),
		CYBERPUNK_CORP_MEDICAL = list("sync", "dr_mario"),
	)
	TEST_ASSERT(!length(cp13_research_programs(CYBERPUNK_CORP_GOVERNMENT)), "No commercial games in the council.")
	for(var/company_id in roster)
		var/datum/cyberpunk_corporation/company = allocate(__IMPLIED_TYPE__, company_id)
		var/datum/cyberpunk_corporation/previous = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		station.corporation_id = company_id
		company.employees[company.get_employee_key(worker)] = list("clearance" = CYBERPUNK_CORP_TECHNICAL)
		SScyberpunk_corporations.cyberpunk_corporations[company_id] = company
		check_games(company, worker, portable, station, roster[company_id])
		SScyberpunk_corporations.cyberpunk_corporations[company_id] = previous

/datum/unit_test/cp13_study_payouts/proc/check_games(datum/cyberpunk_corporation/company, mob/living/worker, obj/item/modular_computer/laptop/portable, obj/machinery/computer/corporate_data_terminal/station, list/expected)
	var/list/games = station.get_corporate_minigames()
	TEST_ASSERT_EQUAL(length(games), 3, "Standalone terminal roster size for [company.id].")
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	var/list/seen = list()
	for(var/datum/computer_file/program/corporate_research/program_path as anything in cp13_research_programs(company.id))
		var/datum/computer_file/program/corporate_research/program = allocate(program_path)
		program.bind_research_corporation(company.id)
		program.computer = portable
		var/task = program.game_id
		TEST_ASSERT_EQUAL(games[program.filedesc], task, "Missing [task] on standalone terminal.")
		var/datum/cyberpunk_corporate_minigame/game = allocate(__IMPLIED_TYPE__, program, worker, task)
		program.session = game
		var/datum/cyberpunk_corporate_minigame/other = allocate(__IMPLIED_TYPE__, station, worker, task)
		TEST_ASSERT(game.can_use(worker) && other.can_use(worker), "Active employee must be able to play [task] on both devices.")
		var/before = company.research_points
		var/list/initial_data = game.ui_data(worker)
		TEST_ASSERT_EQUAL(initial_data["game"], task, "Unexpected game on the workstation.")
		TEST_ASSERT(!game.change_difficulty(4) && !game.change_difficulty(0) && !game.change_difficulty(1.5), "Invalid difficulty accepted.")
		if(task == "research")
			TEST_ASSERT(!game.change_difficulty(1) && !game.cooldown_left(), "Common processing is independent of difficulty and cooldown.")
			game.research_click(initial_data["activeCell"])
			game.research_click(initial_data["activeCell"])
			TEST_ASSERT_EQUAL(company.research_points, before + 1, "A shared report should pay exactly once.")
			continue
		TEST_ASSERT(task in expected, "Unexpected game for [company.id].")
		TEST_ASSERT(game.reward_for(1) < game.reward_for(2) && game.reward_for(2) < game.reward_for(3), "Difficulty must affect payout.")
		game.progress = 1
		TEST_ASSERT(game.change_difficulty(3) && !game.progress, "Changing difficulty must reset progress.")
		game.finish_game(FALSE)
		TEST_ASSERT(!game.cooldown_left() && company.research_points == before, "Failure cannot pay or consume the cooldown.")
		game.restart_game()
		company.technology_discount_points = list()
		game.finish_game(TRUE)
		game.finish_game(TRUE)
		TEST_ASSERT_EQUAL(game.awarded, initial_data["rewards"][3], "Wrong hard reward for [task].")
		TEST_ASSERT_EQUAL(company.research_points, before + game.reward_for(3), "Reward paid twice or not at all for [task].")
		var/list/directions = list()
		for(var/node_id in company.technology_discount_points)
			directions |= tree.directions[node_id]
		TEST_ASSERT_EQUAL(length(directions), 2, "Wrong number of discounted directions for [task].")
		TEST_ASSERT((program.primary_direction in directions) && (program.secondary_direction in directions), "Wrong directions for [task].")
		seen |= directions
		TEST_ASSERT(other.cooldown_left() == 5 MINUTES, "Switching terminals bypassed the cooldown.")
		other.finish_game(TRUE)
		TEST_ASSERT(!other.awarded && company.research_points == before + game.awarded, "A replay on another device paid twice.")
		company.study_cooldowns[game.cooldown_key()] = world.time
		other.change_difficulty(1)
		other.finish_game(TRUE)
		TEST_ASSERT_EQUAL(other.awarded, initial_data["rewards"][1], "Standalone terminal reward after expiry.")
	TEST_ASSERT_EQUAL(length(seen), 4, "Need all four directions for [company.id].")
	var/datum/cyberpunk_corporate_minigame/invalid = allocate(__IMPLIED_TYPE__, station, worker, "not_a_game")
	TEST_ASSERT(!invalid.can_use(worker), "A forged game cannot start.")
	var/datum/cyberpunk_corporate_minigame/revoked = allocate(__IMPLIED_TYPE__, station, worker, expected[1])
	company.employees.Cut()
	TEST_ASSERT(!revoked.can_view(worker), "Revoking employee access should invalidate the open session.")

/datum/unit_test/cyberpunk_corporate_minigame_difficulty/Run()
	for(var/tier in 1 to 3)
		var/datum/cyberpunk_corporate_minigame/capsules = allocate(__IMPLIED_TYPE__, null, null, "dr_mario")
		capsules.difficulty = tier
		capsules.restart_game()
		var/virus_count = 0
		for(var/list/row as anything in capsules.dr_board)
			for(var/x in 1 to length(row))
				if(row[x])
					virus_count++
					row[x] = null
		if(virus_count != 4 * (tier + 1) || capsules.legacy_goal() != 10 * tier)
			return Fail("Incorrect capsule board or target on tier [tier].", __FILE__, __LINE__)
		capsules.progress = capsules.legacy_goal() - 1
		capsules.dr_board[12][2] = capsules.dr_cell("red", "virus")
		capsules.dr_board[12][3] = capsules.dr_cell("red", "virus")
		capsules.dr_current_pill["colors"] = list("red", "red")
		capsules.dr_hard_drop()
		if(!capsules.completed || capsules.progress != capsules.legacy_goal())
			return Fail("The last line did not finish tier [tier].", __FILE__, __LINE__)

		var/datum/cyberpunk_corporate_minigame/town = allocate(__IMPLIED_TYPE__, null, null, "triple_town")
		town.difficulty = tier
		town.restart_game()
		town.triple_merges = 2 * tier
		town.triple_place(2, 0)
		if(!town.completed || town.progress != 2 * tier + 1 || town.triple_board[1][3] != 2)
			return Fail("The last merge did not finish tier [tier].", __FILE__, __LINE__)

		var/datum/cyberpunk_corporate_minigame/pipes = allocate(__IMPLIED_TYPE__, null, null, "pipe_mania")
		pipes.difficulty = tier
		pipes.restart_game()
		if(length(pipes.pipe_board) != tier + 2 || pipes.pipe_connected())
			return Fail("Incorrect size or pre-solved pipe board on tier [tier].", __FILE__, __LINE__)
		for(var/y in 1 to length(pipes.pipe_board))
			for(var/x in 1 to length(pipes.pipe_board))
				var/list/part = pipes.pipe_board[y][x]
				var/turns = (part["solution"] - part["rotation"] + 4) % 4
				for(var/i in 1 to turns)
					pipes.pipe_rotate(x - 1, y - 1)
		pipes.pipe_start_flow()
		if(!pipes.completed || pipes.progress != 1)
			return Fail("Pipe route cannot be completed on tier [tier].", __FILE__, __LINE__)

		var/datum/cyberpunk_corporate_minigame/robot = allocate(__IMPLIED_TYPE__, null, null, "robozzle")
		robot.difficulty = tier
		robot.restart_game()
		if(length(robot.robo_stars) != 2 * tier + 2)
			return Fail("Wrong number of stars on tier [tier].", __FILE__, __LINE__)
		var/list/position = list(0, 4)
		var/facing = "north"
		for(var/key in robot.robo_stars)
			var/list/parts = splittext(key, ",")
			var/list/target = list(text2num(parts[1]), text2num(parts[2]))
			var/tile = robot.robo_tiles[position[2] + 1][position[1] + 1]
			var/next_direction = robot.pipe_direction_to(position, target)
			if(facing != next_direction)
				robot.robo_add(robot.robo_turn_from(facing, 1) == next_direction ? "right" : "left", tile)
				facing = next_direction
			robot.robo_add("forward", tile)
			position = target
		robot.robo_run()
		if(!robot.robo_animation_success)
			return Fail("The star route does not fit the program on tier [tier].", __FILE__, __LINE__)
		for(var/i in 1 to length(robot.robo_program))
			robot.robo_animation_next_at = 0
			robot.advance_robo_animation()
		if(!robot.completed || robot.progress != robot.legacy_goal())
			return Fail("Collecting the stars did not finish tier [tier].", __FILE__, __LINE__)

		var/datum/cyberpunk_corporate_minigame/mines = allocate(__IMPLIED_TYPE__, null, null, "minesweeper")
		mines.difficulty = tier
		mines.restart_game()
		var/list/first = splittext(mines.mine_bombs[1], ",")
		mines.mine_open_cell(text2num(first[1]), text2num(first[2]))
		if(!mines.progress || length(mines.mine_bombs) != 3 * tier - 1)
			return Fail("The first mine click must be safe and keep the mine count on tier [tier].", __FILE__, __LINE__)
		for(var/y in 0 to tier + 2)
			for(var/x in 0 to tier + 2)
				if(!mines.mine_bombs["[x],[y]"] && !mines.mine_open["[x],[y]"])
					mines.mine_open_cell(x, y)
		if(!mines.completed || mines.progress != mines.legacy_goal())
			return Fail("Clearing all safe cells did not finish tier [tier].", __FILE__, __LINE__)

		var/datum/cyberpunk_corporate_minigame/trades = allocate(__IMPLIED_TYPE__, null, null, "papers_please")
		trades.difficulty = tier
		trades.restart_game()
		var/list/products = list()
		for(var/list/deal as anything in trades.papers_cases)
			products |= deal["product"]
			var/decision = deal["price"] > deal["budget"] ? "adjust" : "approve"
			if(deal["profile"] == "Нестабильный" || deal["demand"] < 50)
				decision = "reject"
			trades.papers_decide(decision)
		if(!trades.completed || trades.progress != 2 * tier || length(products) != 2 * tier)
			return Fail("Expected [2 * tier] distinct solvable deals on tier [tier].", __FILE__, __LINE__)

/datum/unit_test/cyberpunk_financial_trace/Run()
	var/datum/cyberpunk_corporate_minigame/game = new(null, null, "finance")
	for(var/level in 1 to 3)
		game.difficulty = level
		game.restart_game()
		TEST_ASSERT(!game.finance_act("finance_confirm", list("round" = 0)), "Empty transfer set accepted")
		TEST_ASSERT(!game.finance_act("finance_toggle", list("round" = 1, "index" = 1)), "Future stage accepted")
		TEST_ASSERT(!game.finance_act("finance_toggle", list("index" = 1)), "Missing stage accepted")
		for(var/bad_index in list(-1, 0, 1.5, 999, "1", list(1)))
			TEST_ASSERT(!game.finance_act("finance_toggle", list("round" = 0, "index" = bad_index)), "Bad payment index accepted")
		TEST_ASSERT_EQUAL(game.errors, 0, "Malformed requests caused a penalty")
		TEST_ASSERT_EQUAL(game.progress, 0, "Malformed requests advanced the trace")

		// Submitting the whole ledger always includes unrelated payments.
		for(var/i in 1 to length(game.finance_payments))
			game.finance_act("finance_toggle", list("round" = 0, "index" = i))
		for(var/i in 1 to 3)
			TEST_ASSERT(game.finance_act("finance_confirm", list("round" = 0)), "Wrong selection was not evaluated")
			TEST_ASSERT_EQUAL(game.errors, i, "Wrong selection was not counted")
		TEST_ASSERT(game.completed && !game.progress, "Three wrong selections should end the trace")
		game.restart_game()

		var/goal = length(game.finance_rounds) + 1
		for(var/stage in 0 to (goal - 1))
			// Solve using only the visible payments. Exactly one subset per sender must match.
			var/list/snapshot = game.finance_data()
			var/list/funds = snapshot["funds"]
			var/list/payments = snapshot["payments"]
			TEST_ASSERT_EQUAL(length(funds), stage ? game.finance_rounds[stage] : 1, "Unexpected number of funded accounts")
			TEST_ASSERT_EQUAL(snapshot["payout"], stage == goal - 1, "Incorrect payout stage")
			for(var/sender in funds)
				var/list/options = list()
				for(var/i in 1 to length(payments))
					if(payments[i]["sender"] == sender)
						options += i
				var/solution = 0
				for(var/mask in 1 to ((1 << length(options)) - 1))
					var/total = 0
					for(var/bit in 1 to length(options))
						if(mask & (1 << (bit - 1)))
							total += payments[options[bit]]["amount"]
					if(total == funds[sender])
						TEST_ASSERT(!solution, "Ambiguous trace on difficulty [level], stage [stage]")
						solution = mask
				TEST_ASSERT(solution, "No solution on difficulty [level], stage [stage]")
				for(var/bit in 1 to length(options))
					if(solution & (1 << (bit - 1)))
						TEST_ASSERT(game.finance_act("finance_toggle", list("round" = stage, "index" = options[bit])), "Valid payment rejected")
			TEST_ASSERT(game.finance_act("finance_confirm", list("round" = stage)), "Valid stage rejected")
			TEST_ASSERT_EQUAL(game.progress, stage + 1, "Balanced transfer did not advance")
			TEST_ASSERT(!game.finance_act("finance_confirm", list("round" = stage)), "Replayed confirmation accepted")
		TEST_ASSERT(game.completed && !game.errors, "Could not finish difficulty [level] without mistakes")
	qdel(game)

/datum/unit_test/cyberpunk_research_sync/Run()
	var/datum/cyberpunk_corporate_minigame/game = new(null, null, "sync")
	for(var/level in 1 to 3)
		game.difficulty = level
		game.restart_game()
		TEST_ASSERT_EQUAL(length(game.sync_channels), level + 1, "Wrong biometric channel count.")
		TEST_ASSERT(!game.completed && !game.progress && !game.errors && isnull(game.sync_hold_started), "Restart must clear all lock state.")
		TEST_ASSERT(!game.sync_act("sync_win", list()), "Never accept a client result.")
		TEST_ASSERT(!game.sync_act("sync_tune", list("channel" = 1.5, "knob" = "phase", "delta" = 1)), "Reject fractional channel IDs.")
		TEST_ASSERT(!game.sync_act("sync_tune", list("channel" = 10, "knob" = "phase", "delta" = 1)), "Reject nonexistent channels.")
		TEST_ASSERT(!game.sync_act("sync_tune", list("channel" = 1, "knob" = "target", "delta" = 1)), "Reject unknown controls.")
		TEST_ASSERT(!game.sync_act("sync_tune", list("channel" = 1, "knob" = "phase", "delta" = 2)), "Only allow single steps.")
		var/list/public_data = game.sync_data()
		for(var/index in 1 to length(game.sync_channels))
			var/list/channel = game.sync_channels[index]
			var/list/visible = public_data["channels"][index]
			TEST_ASSERT(!("target" in visible) && !visible["matched"], "Never send the answer or start aligned.")
			TEST_ASSERT(json_encode(visible["signal"]) != json_encode(visible["reference"]), "A mismatch must be visible.")
			var/list/target = channel["target"]
			var/list/settings = channel["settings"]
			for(var/knob in target)
				var/gap = target[knob] - settings[knob]
				for(var/step_index in 1 to abs(gap))
					TEST_ASSERT(game.sync_act("sync_tune", list("channel" = index, "knob" = knob, "delta" = (gap > 0 ? 1 : -1))), "A valid calibration step failed.")
			TEST_ASSERT_EQUAL(game.progress, index, "Each matched channel should count once.")
			TEST_ASSERT_EQUAL(json_encode(channel["signal"]), json_encode(channel["reference"]), "Matched curves should coincide.")
		game.sync_data()
		TEST_ASSERT(!game.completed && !isnull(game.sync_hold_started), "Alignment alone must not award data.")
		game.sync_hold_started -= game.sync_hold_duration - 1
		game.sync_data()
		TEST_ASSERT(!game.completed, "Do not award before the full hold time.")
		TEST_ASSERT(game.sync_act("sync_tune", list("channel" = 1, "knob" = "phase", "delta" = 1)), "Allow changing phase during a lock.")
		TEST_ASSERT(isnull(game.sync_hold_started) && game.errors == 1 && game.progress == level, "Breaking a lock must clear the timer.")
		TEST_ASSERT(game.sync_act("sync_tune", list("channel" = 1, "knob" = "phase", "delta" = -1)), "Restore the last channel.")
		TEST_ASSERT_EQUAL(game.sync_hold_started, world.time, "Restoring lock must start a fresh hold.")
		game.sync_hold_started -= game.sync_hold_duration
		game.sync_data()
		TEST_ASSERT(game.completed, "A full uninterrupted hold should complete synchronization.")
		TEST_ASSERT(!game.sync_act("sync_tune", list("channel" = 1, "knob" = "phase", "delta" = 1)), "A completed session must stay closed.")
	qdel(game)

/datum/unit_test/cp13_barrel_modes/Run()
	var/turf/floor_tile = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/shooter = allocate(__IMPLIED_TYPE__, floor_tile)
	shooter.mind_initialize()
	var/obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/pistol = allocate(__IMPLIED_TYPE__, floor_tile)
	TEST_ASSERT(shooter.put_in_active_hand(pistol), "Cannot equip test gun.")
	TEST_ASSERT_EQUAL(shooter.cp13_mode_click(pistol, list(MIDDLE_CLICK = TRUE)), pistol, "Missing barrel shortcut.")
	TEST_ASSERT(!shooter.cp13_mode_click(pistol, list(ALT_CLICK = TRUE)) && !shooter.cp13_mode_click(shooter, list()), "Hijacked unrelated middle click.")
	TEST_ASSERT((shooter.MiddleMouseDownOn(pistol, "middle=1") & COMSIG_MOB_CANCEL_CLICKON) && !shooter.MiddleMouseUpOn(pistol, "middle=1"), "Deck or autoclick intercepted gun settings.")
	var/datum/cyberpunk_item_module/pistol_barrel/barrel = locate() in pistol.cyberpunk_modules
	TEST_ASSERT_NOTNULL(barrel, "Missing factory barrel.")
	var/list/silent = list("ishikawa" = 100, "benn" = 90, "blackrock_investigate" = 80)
	for(var/brand in silent)
		barrel.manufacturer = brand
		pistol.cp13_active_mode = CYBERPUNK_CORP_BENN
		var/obj/projectile/bullet/shot = allocate(__IMPLIED_TYPE__)
		shot.damage = 100
		pistol.cp13_prepare_projectile(shot, shooter)
		TEST_ASSERT_EQUAL(round(shot.damage), silent[brand], "Wrong suppressed damage for [brand].")
		TEST_ASSERT(pistol.cp13_suppression() && !pistol.suppressed, "Barrel modified the physical suppressor.")
		pistol.cp13_reset_fire_mode()
		TEST_ASSERT(!pistol.cp13_suppression(), "Suppressor stayed on.")
	TEST_ASSERT(pistol.cp13_select_fire_mode(shooter) && pistol.cp13_suppression(), "Blackrock failed to deploy its suppressor.")
	pistol.cp13_reset_fire_mode()
	barrel.manufacturer = "trans_travel"
	pistol.recalculate_cyberpunk_weapon_stats()
	TEST_ASSERT(pistol.cp13_select_fire_mode(shooter), "Could not switch on phase mode.")
	TEST_ASSERT_EQUAL(pistol.cp13_active_mode, CYBERPUNK_CORP_STARLIGHT, "Frame overrode barrel group.")
	TEST_ASSERT_EQUAL(pistol.cp13_delay_factor(), 1, "Phase must not increase post-shot delay.")
	var/obj/projectile/bullet/phase = allocate(__IMPLIED_TYPE__, floor_tile)
	phase.damage = 30
	phase.firer = shooter
	phase.fired_from = pistol
	phase.starting = floor_tile
	var/mob/living/carbon/human/consistent/victim = allocate(__IMPLIED_TYPE__, get_step(floor_tile, NORTH))
	phase.original = victim
	pistol.cp13_prepare_projectile(phase, shooter)
	TEST_ASSERT(phase.cp13_can_phase(victim) && !phase.cp13_can_phase(floor_tile), "Invalid phase filter.")
	phase.impact(victim)
	TEST_ASSERT(phase.pierces == 1 && round(phase.damage) == 18, "Phase hit failed to pierce and attenuate.")
	var/list/record = cyberpunk_persistent_capture_movable(pistol, floor_tile, floor_tile, null, personal = TRUE)
	TEST_ASSERT_NOTNULL(record, "No gun snapshot.")
	var/obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/restored = allocate(__IMPLIED_TYPE__, floor_tile)
	cyberpunk_persistent_restore_item(restored, record)
	TEST_ASSERT(restored.cp13_barrel_brand() == "trans_travel" && !restored.cp13_active_mode, "Mixed-brand save lost its barrel or restored a live trigger.")
	TEST_ASSERT_EQUAL(restored.projectile_damage_multiplier, pistol.projectile_damage_multiplier, "Saved gun profile changed.")
	var/obj/item/ammo_box/magazine/mag = allocate(pistol.accepted_magazine_type, floor_tile)
	TEST_ASSERT(shooter.put_in_hands(mag) && pistol.insert_magazine(shooter, mag, FALSE), "Could not load test magazine.")
	pistol.chamber_round()
	var/start_ammo = pistol.get_ammo()
	// UNIT_TESTS deliberately ignores IGNORE_SLOWDOWNS for accelerated dummies.
	shooter.cached_multiplicative_actions_slowdown = 1
	var/started = world.time
	TEST_ASSERT(pistol.process_fire(run_loc_floor_top_right, shooter, FALSE), "Phase shot failed.")
	TEST_ASSERT(world.time - started >= pistol.cp13_preparation_time(), "Phase shot fired after [world.time - started] ds.")
	TEST_ASSERT_EQUAL(pistol.get_ammo(), start_ammo - 1, "Phase consumed extra rounds.")
	sleep(1 SECONDS)
	pistol.cp13_reset_fire_mode()
	barrel.manufacturer = "ryaznov"
	pistol.recalculate_cyberpunk_weapon_stats()
	TEST_ASSERT(pistol.cp13_select_fire_mode(shooter), "Could not switch on double burst.")
	TEST_ASSERT(pistol.cp13_shot_count() == 2 && pistol.burst_size == 1 && pistol.cp13_delay_factor() > 1, "Single-shot receiver not preserved.")
	TEST_ASSERT(pistol.process_fire(run_loc_floor_top_right, shooter, FALSE), "Double burst failed.")
	TEST_ASSERT(!pistol.process_fire(run_loc_floor_top_right, shooter, FALSE), "Rapid trigger bypassed double burst cooldown.")
	sleep(2 SECONDS)
	TEST_ASSERT_EQUAL(pistol.get_ammo(), start_ammo - 3, "Double burst must consume two actual rounds.")
	TEST_ASSERT(!pistol.firing_burst && !pistol.fire_cd, "Double burst stuck.")
	pistol.cyberpunk_weapon_assembled = FALSE
	pistol.remove_cyberpunk_module(barrel)
	TEST_ASSERT(!pistol.cp13_active_mode && !pistol.cp13_barrel_brand(), "Removed barrel kept its mode.")
	shooter.dropItemToGround(pistol)
	var/obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer/pump = allocate(__IMPLIED_TYPE__, floor_tile)
	TEST_ASSERT(shooter.put_in_active_hand(pump) && pump.cp13_select_fire_mode(shooter), "No double burst on manual shotgun.")
	var/shells = pump.magazine.ammo_count()
	TEST_ASSERT(pump.process_fire(run_loc_floor_top_right, shooter, FALSE), "Could not start pump burst.")
	sleep(2 SECONDS)
	TEST_ASSERT(pump.magazine.ammo_count() == shells - 1 && !pump.chambered?.loaded_projectile && !pump.firing_burst, "Expected two spent shells, manual pump after the last round.")

/datum/unit_test/cp13_smart_aim/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/shooter = allocate(__IMPLIED_TYPE__, start)
	shooter.mind_initialize()
	var/obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/pulse/pulse = allocate(__IMPLIED_TYPE__, start)
	shooter.swap_hand(2)
	TEST_ASSERT(shooter.put_in_active_hand(pulse), "Could not equip Pulse.")
	TEST_ASSERT(!pulse.cp13_select_fire_mode(shooter), "SMART must require a link on the correct arm.")
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = shooter.get_neural_interface()
	if(!interface)
		interface = allocate(__IMPLIED_TYPE__)
		interface.Insert(shooter, special = TRUE)
	var/obj/item/organ/cyberimp/arm/smart_link/t3/link = allocate(__IMPLIED_TYPE__)
	link.Insert(shooter, special = TRUE)
	shooter.energy_pool = 100
	var/mob/living/carbon/human/consistent/first = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	var/mob/living/carbon/human/consistent/second = allocate(__IMPLIED_TYPE__, get_step(start, EAST))
	first.real_name = "CP13 Patient A"
	second.real_name = "CP13 Patient B"
	pulse.cp13_active_mode = CYBERPUNK_CORP_MEDICAL
	var/datum/cp13_smart_aim/aim = new(pulse, shooter, "Распределить очередь")
	pulse.cp13_aim = aim
	TEST_ASSERT_EQUAL(aim.current_link(), link, "Wrong arm link.")
	SEND_SIGNAL(shooter, COMSIG_ATOM_MOUSE_ENTERED, first)
	TEST_ASSERT(!length(aim.locks), "Acquired without a lock delay.")
	sleep(0.8 SECONDS)
	TEST_ASSERT(length(aim.locks) >= 2, "T3 did not acquire both visible targets.")
	var/energy = shooter.energy_pool
	for(var/i in 1 to 2)
		var/obj/projectile/bullet/shot = allocate(__IMPLIED_TYPE__)
		shot.damage = 100
		pulse.cp13_prepare_projectile(shot, shooter)
		TEST_ASSERT(shot.homing && shot.homing_target == (i == 1 ? first : second) && round(shot.damage) == 85, "Wrong SMART target or damage on shot [i].")
	TEST_ASSERT(shooter.energy_pool < energy, "Guidance did not consume implant energy.")
	var/datum/cyberpunk_corporation/medical = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	var/list/original = medical.subscribers
	var/key = SScyberpunk_property.get_cyberpunk_business_key(first, first.get_bank_account())
	medical.subscribers = list()
	medical.subscribers[key] = first.real_name
	var/protected_sub = !aim.eligible(first, medical) && aim.eligible(first, null)
	var/obj/item/gun/syringe/cyberpunk/panacea/injector = allocate(__IMPLIED_TYPE__, start)
	var/datum/cp13_smart_aim/triage = new(injector, shooter, "Раненые подписчики")
	var/healthy = triage.eligible(first, medical)
	first.adjust_brute_loss(10)
	var/injured = triage.eligible(first, medical) && !triage.eligible(second, medical)
	medical.subscribers = original
	qdel(triage)
	TEST_ASSERT(protected_sub && !healthy && injured, "Crimson subscriber filter or medical triage failed.")
	SEND_SIGNAL(shooter, COMSIG_ATOM_MOUSE_ENTERED, start)
	TEST_ASSERT(length(aim.locks), "T3 lost locks instantly when the cursor moved.")
	sleep(2.2 SECONDS)
	TEST_ASSERT(!length(aim.locks) && !length(aim.reticles), "T3 lock survived the retention interval.")
	shooter.swap_hand(1)
	TEST_ASSERT(!pulse.cp13_active_mode && !pulse.cp13_aim && QDELETED(aim), "Hand swap left guidance active.")
	var/obj/item/ammo_casing/c357/heartseeker/seeker = allocate(__IMPLIED_TYPE__, start)
	seeker.ready_proj(first, shooter, FALSE, null, pulse)
	TEST_ASSERT(!seeker.loaded_projectile.homing, "Legacy round bypassed modular guidance.")
	var/obj/item/gun/ballistic/automatic/smartgun/native = allocate(__IMPLIED_TYPE__, start)
	seeker.ready_proj(first, shooter, FALSE, null, native)
	TEST_ASSERT(seeker.loaded_projectile.homing, "Native antagonist guidance stopped working.")

/datum/unit_test/cp13_brands/Run()
	var/list/expected = list(
		"benn" = list("ishikawa", "blackrock_investigate"),
		"ryaznov" = list("tyazhmarsh", "kowalski"),
		"starlight" = list("tesla_science", "trans_travel"),
		"field_medical" = list("sun_yon", "ho_shi"),
	)
	var/list/choices = cyberpunk_player_neural_interface_choices()
	TEST_ASSERT_EQUAL(length(choices), 9, "Eight starting interfaces and an independent one.")
	TEST_ASSERT_EQUAL(length(cyberpunk_neural_interface_choices()), 12, "Four parent lines and eight subsidiaries.")
	TEST_ASSERT_EQUAL(cyberpunk_normalize_manufacturer_id("samanthas_keir"), "ho_shi", "Retired line must migrate.")
	TEST_ASSERT_NULL(cyberpunk_major_corp_for_manufacturer("independent"), "Independent is not a corporation.")
	TEST_ASSERT_EQUAL(cyberpunk_corporate_synergy_multiplier("unknown", "unknown"), 1, "An unknown line must not get a bonus.")
	TEST_ASSERT_EQUAL(cyberpunk_corporate_synergy_multiplier("ho_shi", "benn"), 1, "Cross-company equipment must not get a bonus.")
	for(var/parent_id in expected)
		var/list/family = cyberpunk_manufacturer_family(parent_id)
		TEST_ASSERT_EQUAL(length(family), 3, "Wrong number of brands for [parent_id].")
		TEST_ASSERT_EQUAL(family[1], parent_id, "The parent must be first for [parent_id].")
		TEST_ASSERT(!(parent_id in choices), "Parent interfaces are not starter choices.")
		for(var/brand in expected[parent_id])
			TEST_ASSERT((brand in choices) && (brand in family), "Missing [brand].")
			TEST_ASSERT_EQUAL(cyberpunk_normalize_manufacturer_id(family[brand]), brand, "Display name must round-trip.")
			TEST_ASSERT_EQUAL(cyberpunk_major_corp_for_manufacturer(brand), parent_id, "Wrong parent for [brand].")
			TEST_ASSERT_EQUAL(SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(brand), parent_id, "Wrong owner for [brand].")
			TEST_ASSERT_EQUAL(cyberpunk_corporate_synergy_multiplier(brand, brand), 1.1, "Direct [brand] match.")
			TEST_ASSERT_EQUAL(cyberpunk_corporate_synergy_multiplier(parent_id, brand), 1.05, "Family [brand] match.")
	if(!cyberpunk_reorganized_corporations())
		return
	var/list/fabricators = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/techfab)
	var/obj/item/cyberpunk_item_module/pistol_barrel/part = allocate(__IMPLIED_TYPE__)
	var/obj/item/cyberpunk_item_module/pistol_barrel/smart/licensed = allocate(__IMPLIED_TYPE__)
	var/obj/item/gun/syringe/cyberpunk/panacea/model = allocate(__IMPLIED_TYPE__)
	for(var/parent_id in expected)
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(parent_id)
		TEST_ASSERT_EQUAL(length(company.subsidiaries), 2, "Wrong subsidiary count for [parent_id].")
		var/obj/machinery/rnd/production/techfab/site
		for(var/obj/machinery/rnd/production/techfab/machine as anything in fabricators)
			if(machine.stored_research == company.research_web)
				site = machine
				break
		TEST_ASSERT_NOTNULL(site, "Need a [parent_id] techfab.")
		var/foreign = parent_id == "benn" ? "kowalski" : "ishikawa"
		TEST_ASSERT_NULL(site.cp13_print_brand(part.type, foreign), "Foreign brand must be rejected.")
		site.apply_cyberpunk_fabrication_profile(model, foreign)
		TEST_ASSERT_EQUAL(model.get_cyberpunk_manufacturer(), "ho_shi", "Do not rebrand factory guns.")
		TEST_ASSERT_EQUAL(model.cp13_barrel_brand(), "ho_shi", "Preserve the factory barrel.")
		site.apply_cyberpunk_fabrication_profile(licensed, foreign)
		TEST_ASSERT_EQUAL(licensed.get_cyberpunk_manufacturer(), "field_medical", "Preserve fixed SMART parts.")
		for(var/brand in expected[parent_id])
			var/obj/item/cyberpunk_item_module/armor_plate/armor = allocate(__IMPLIED_TYPE__)
			site.apply_cyberpunk_fabrication_profile(armor, brand)
			var/datum/cyberpunk_item_module/plate = armor.create_module_datum()
			var/plate_brand = plate.manufacturer
			qdel(plate)
			TEST_ASSERT_EQUAL(plate_brand, brand, "The module must inherit [brand] from the physical part.")
		if(parent_id != "field_medical")
			continue
		var/list/old_research = company.unlocked_technologies
		var/list/old_imported = company.stolen_technologies
		company.unlocked_technologies = list()
		company.stolen_technologies = list()
		site.apply_cyberpunk_fabrication_profile(part, "sun_yon")
		var/datum/cyberpunk_item_module/basic = part.create_module_datum()
		var/neutral = basic.manufacturer == "independent" && isnull(basic.cp13_part_modifiers())
		qdel(basic)
		company.unlocked_technologies["cp_guidance"] = TRUE
		site.apply_cyberpunk_fabrication_profile(part, "sun_yon")
		var/pistol = part.get_cyberpunk_manufacturer()
		var/no_rifle = site.cp13_print_brand(/obj/item/cyberpunk_item_module/assault_barrel, "ho_shi")
		company.unlocked_technologies["cp_targeting"] = TRUE
		var/rifle = site.cp13_print_brand(/obj/item/cyberpunk_item_module/assault_barrel, "ho_shi")
		var/no_smg = site.cp13_print_brand(/obj/item/cyberpunk_item_module/smg_barrel, "field_medical")
		company.unlocked_technologies["cp_smart"] = TRUE
		var/smg = site.cp13_print_brand(/obj/item/cyberpunk_item_module/smg_barrel, "field_medical")
		company.unlocked_technologies = old_research
		company.stolen_technologies = old_imported
		TEST_ASSERT(neutral, "An ordinary barrel must not skip the SMART license.")
		TEST_ASSERT(pistol == "sun_yon" && no_rifle == "independent", "Only the SMART pistol is licensed at T2.")
		TEST_ASSERT(rifle == "ho_shi" && no_smg == "independent", "The SMART assault rifle is licensed at T3.")
		TEST_ASSERT_EQUAL(smg, "field_medical", "The SMART SMG needs T4.")

/datum/unit_test/cp13_weapon_parts/Run()
	var/list/brands = list("ryaznov", "tyazhmarsh", "kowalski", "benn", "ishikawa", "blackrock_investigate", "starlight", "tesla_science", "trans_travel", "field_medical", "sun_yon", "ho_shi")
	var/list/part_types = list(
		/datum/cyberpunk_item_module/firearm_core,
		/datum/cyberpunk_item_module/assault_barrel,
		/datum/cyberpunk_item_module/assault_magwell_223,
		/datum/cyberpunk_item_module/precision_receiver,
		/datum/cyberpunk_item_module/speed_trigger,
		/datum/cyberpunk_item_module/reflex_sight,
		/datum/cyberpunk_item_module/tactical_light,
		/datum/cyberpunk_item_module/laser_emitter,
		/datum/cyberpunk_item_module/armor_plate,
	)
	for(var/part_type in part_types)
		var/datum/cyberpunk_item_module/part = allocate(part_type)
		TEST_ASSERT(!length(part.cp13_part_modifiers()), "Independent [part_type] must have no manufacturer bonus.")
		for(var/brand in brands)
			part.manufacturer = brand
			for(var/tier in 1 to 3)
				part.module_tier = tier
				var/changes = part.cp13_part_description()
				TEST_ASSERT(length(changes) && changes == part.cp13_part_description(), "Unstable or empty [brand] T[tier] [part_type] profile.")

	var/obj/item/gun/ballistic/automatic/ar/cyberpunk/streetline/gun = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(gun.cyberpunk_weapon_assembled && !length(gun.get_missing_cyberpunk_weapon_modules()), "Factory weapon missing internal modules.")
	TEST_ASSERT_EQUAL(gun.name, initial(gun.name), "A factory weapon must retain its model name.")
	var/datum/cyberpunk_item_module/assault_barrel/barrel = locate() in gun.cyberpunk_modules
	TEST_ASSERT_NOTNULL(barrel, "Missing factory barrel.")
	TEST_ASSERT(!gun.eject_cyberpunk_module(barrel), "Cannot strip a locked frame with a screwdriver.")
	for(var/datum/cyberpunk_item_module/part as anything in gun.cyberpunk_modules)
		part.manufacturer = "independent"
	gun.recalculate_cyberpunk_weapon_stats()
	var/base_damage = gun.projectile_damage_multiplier
	var/base_guard = gun.get_cyberpunk_guard_value()
	var/base_spread = gun.spread
	var/base_delay = gun.fire_delay
	gun.cyberpunk_modules -= barrel
	gun.cyberpunk_modules += barrel
	gun.recalculate_cyberpunk_weapon_stats()
	TEST_ASSERT(gun.spread == base_spread && gun.fire_delay == base_delay && gun.get_cyberpunk_guard_value() == base_guard, "Reinstalling the same barrel changed frame stats.")
	TEST_ASSERT_NULL(gun.cp13_barrel_brand(), "Frame brand must not unlock an unbranded barrel.")
	for(var/brand in brands)
		barrel.manufacturer = brand
		gun.recalculate_cyberpunk_weapon_stats()
		TEST_ASSERT_EQUAL(gun.cp13_barrel_brand(), brand, "The installed barrel decides the mode.")
		var/old_damage = gun.projectile_damage_multiplier
		var/old_spread = gun.cp13_parts_spread_multiplier
		var/old_delay = gun.fire_delay
		gun.recalculate_cyberpunk_weapon_stats()
		TEST_ASSERT(old_damage == gun.projectile_damage_multiplier && old_spread == gun.cp13_parts_spread_multiplier && old_delay == gun.fire_delay, "Rebuilding [brand] stacked part effects.")
	var/list/damage = list("ryaznov" = 10, "tyazhmarsh" = 20, "kowalski" = 5, "benn" = -5, "ishikawa" = 0, "blackrock_investigate" = -12)
	var/list/spread = list("ryaznov" = 5, "tyazhmarsh" = 12, "kowalski" = 2, "benn" = -10, "ishikawa" = -20, "blackrock_investigate" = -5)
	for(var/brand in damage)
		barrel.manufacturer = brand
		gun.recalculate_cyberpunk_weapon_stats()
		TEST_ASSERT(abs(gun.projectile_damage_multiplier - base_damage * (1 + damage[brand] / 100)) < 0.001, "Wrong [brand] damage.")
		TEST_ASSERT(abs(gun.cp13_parts_spread_multiplier - (1 + spread[brand] / 100)) < 0.001, "Wrong [brand] spread.")
	var/datum/cyberpunk_item_module/reflex_sight/sight = locate() in gun.cyberpunk_modules
	TEST_ASSERT_NOTNULL(sight, "Missing factory sight.")
	sight.manufacturer = "sun_yon"
	gun.recalculate_cyberpunk_weapon_stats()
	TEST_ASSERT_EQUAL(gun.cp13_smart_radius_bonus(), 2, "Sun Yon must extend SMART radius by two tiles.")
	gun.cyberpunk_weapon_assembled = FALSE
	TEST_ASSERT_NULL(gun.cp13_barrel_brand(), "Unlocked frames must disable barrel powers.")
	barrel.manufacturer = "tyazhmarsh"
	barrel.module_tier = 3
	barrel.module_variant = "precision"
	barrel.quality = 85
	TEST_ASSERT(gun.eject_cyberpunk_module(barrel), "Could not eject T3 barrel.")
	var/obj/item/cyberpunk_item_module/assault_barrel/t3/loose = locate() in get_turf(gun)
	TEST_ASSERT_NOTNULL(loose, "Wrong ejected part subtype.")
	var/datum/cyberpunk_item_module/rebuilt = loose.create_module_datum()
	TEST_ASSERT(rebuilt.module_tier == 3 && rebuilt.quality == 85 && rebuilt.manufacturer == "tyazhmarsh" && rebuilt.module_variant == "precision", "Lost metadata during ejection and reinstallation.")
	TEST_ASSERT(gun.install_cyberpunk_module(rebuilt), "Could not reinstall ejected barrel.")
	qdel(loose)
	gun.cyberpunk_weapon_assembled = TRUE
	TEST_ASSERT_EQUAL(gun.cp13_barrel_brand(), "tyazhmarsh", "Could not restore the subsidiary's mode.")
	TEST_ASSERT(abs(gun.cp13_parts_spread_multiplier - 1.156) < 0.001, "T3 part multiplier must be 130% of the T1 value.")

	var/obj/item/clothing/suit/armor/vest/cyberpunk/vest = allocate(__IMPLIED_TYPE__)
	var/old_armor = vest.get_armor_rating(MELEE)
	var/old_slowdown = vest.slowdown
	var/mob/living/carbon/human/consistent/wearer = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(vest, ITEM_SLOT_OCLOTHING), "Could not equip armored vest.")
	var/list/armor = list("ryaznov" = 10, "tyazhmarsh" = 20, "kowalski" = 5)
	var/list/slowdown = list("ryaznov" = 0.02, "tyazhmarsh" = 0.05, "kowalski" = 0.01)
	for(var/brand in armor)
		var/datum/cyberpunk_item_module/armor_plate/plate = allocate(__IMPLIED_TYPE__)
		plate.manufacturer = brand
		TEST_ASSERT(vest.install_cyberpunk_module(plate), "Could not install [brand] plate.")
		vest.recalculate_cyberpunk_equipment_stats()
		TEST_ASSERT_EQUAL(vest.get_armor_rating(MELEE), old_armor + 8, "[brand] blunt rating leaked into slash protection.")
		var/slash = wearer.getarmor(BODY_ZONE_CHEST, MELEE)
		TEST_ASSERT_EQUAL(round(wearer.getarmor(BODY_ZONE_CHEST, MELEE, FALSE, 1) - slash), armor[brand], "Wrong [brand] blunt protection.")
		TEST_ASSERT(abs(wearer.getarmor(BODY_ZONE_CHEST, MELEE, FALSE, 0.5) - slash - armor[brand] * 0.5) < 0.01, "Wrong mixed-damage protection.")
		TEST_ASSERT(abs(vest.slowdown - old_slowdown - slowdown[brand]) < 0.001, "Wrong [brand] plate slowdown.")
		TEST_ASSERT(vest.remove_cyberpunk_module(plate), "Could not remove [brand] plate.")
		TEST_ASSERT(vest.get_armor_rating(MELEE) == old_armor && vest.slowdown == old_slowdown, "Armor did not revert.")

	var/obj/item/gun/energy/laser/cyberpunk/radiant/laser = allocate(__IMPLIED_TYPE__)
	var/obj/item/ammo_casing/energy/shot = laser.ammo_type[laser.select]
	TEST_ASSERT_EQUAL(shot.e_cost, round(initial(shot.e_cost) * 1.1), "Starlight emitter must increase cost per shot.")
	laser.recalculate_cyberpunk_weapon_stats()
	TEST_ASSERT_EQUAL(shot, laser.ammo_type[laser.select], "Repeated recalculation leaked a casing.")
	laser.cyberpunk_weapon_assembled = FALSE
	var/datum/cyberpunk_item_module/plasma_emitter/plasma = allocate(__IMPLIED_TYPE__)
	plasma.manufacturer = "tesla_science"
	TEST_ASSERT(laser.install_cyberpunk_module(plasma), "Could not exchange emitters.")
	var/obj/item/ammo_casing/energy/next = laser.ammo_type[laser.select]
	TEST_ASSERT(istype(next, /obj/item/ammo_casing/energy/plasma) && QDELETED(shot) && next != shot && laser.chambered != shot, "Previous emitter remained in the gun.")
	TEST_ASSERT_EQUAL(next.e_cost, round(initial(next.e_cost) * 1.25), "Wrong Tesla emitter cost.")

/datum/unit_test/cp13_smart_arms_catalog/Run()
	if(!cyberpunk_reorganized_corporations())
		return
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	var/list/brands_seen = list()
	for(var/obj/item/gun/product as anything in tree.preset_parts)
		if(!ispath(product, /obj/item/gun))
			continue
		var/obj/item/gun/weapon = allocate(product, run_loc_floor_bottom_left)
		TEST_ASSERT(weapon.cyberpunk_weapon_assembled && !length(weapon.get_missing_cyberpunk_weapon_modules()), "Incomplete factory weapon [product].")
		TEST_ASSERT(weapon.pinless || weapon.pin?.type == /obj/item/firing_pin, "Unavailable or restricted factory trigger on [product].")
		TEST_ASSERT_EQUAL(weapon.name, initial(weapon.name), "Lost model name [product].")
		var/brand = cyberpunk_normalize_manufacturer_id(initial(weapon.cyberpunk_manufacturer))
		TEST_ASSERT_EQUAL(weapon.cp13_barrel_brand(), brand, "A different barrel family on [product].")
		brands_seen |= brand
		if(cyberpunk_major_corp_for_manufacturer(brand) != "field_medical")
			continue
		TEST_ASSERT(tree.key_for_type(product) in list("cp_guidance", "cp_targeting", "cp_smart"), "Unlicensed SMART preset [product].")
		for(var/datum/cyberpunk_item_module/part as anything in weapon.cyberpunk_modules)
			var/loose = weapon.get_cyberpunk_module_item_type(part)
			TEST_ASSERT(loose in tree.preset_parts[product], "Lost part identity for [part.type] on [product].")
			TEST_ASSERT(tree.tiers[tree.key_for_type(loose)] <= tree.tiers[tree.key_for_type(product)], "Future tech on [product].")
		var/datum/cyberpunk_item_module/barrel
		for(var/datum/cyberpunk_item_module/part as anything in weapon.cyberpunk_modules)
			if(part.module_slot == "barrel")
				barrel = part
				break
		TEST_ASSERT_NOTNULL(barrel, "Missing barrel [product].")
		var/barrel_path = weapon.get_cyberpunk_module_item_type(barrel)
		weapon.cyberpunk_weapon_assembled = FALSE
		TEST_ASSERT(weapon.eject_cyberpunk_module(barrel, null), "Could not remove [barrel_path].")
		TEST_ASSERT_NULL(weapon.cp13_barrel_brand(), "Disassembled weapon retained SMART.")
		var/obj/item/cyberpunk_item_module/removed = locate(barrel_path) in run_loc_floor_bottom_left
		TEST_ASSERT_NOTNULL(removed, "Wrong loose module [barrel_path].")
		var/datum/cyberpunk_item_module/rebuilt = removed.create_module_datum()
		qdel(removed)
		TEST_ASSERT(weapon.install_cyberpunk_module(rebuilt, null), "Could not reinstall [barrel_path].")
		weapon.cyberpunk_weapon_assembled = TRUE
		weapon.recalculate_cyberpunk_weapon_stats()
		TEST_ASSERT_EQUAL(weapon.cp13_barrel_brand(), brand, "Brand lost on reassembly of [product].")
	TEST_ASSERT_EQUAL(length(brands_seen), 12, "Factory catalog does not cover all companies.")
	var/list/magazines = list("cp2_pulse" = "cp2_m9", "cp3_systole" = "cp3_m223", "cp4_asystole" = "cp3_m223", "cp4_abielle" = "cp4_smartmag")
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	for(var/recipe in magazines)
		var/datum/design/gun_design = SSresearch.techweb_designs[recipe]
		var/datum/design/mag_design = SSresearch.techweb_designs[magazines[recipe]]
		var/obj/item/gun/ballistic/gun = allocate(gun_design.build_path, run_loc_floor_bottom_left)
		var/obj/item/ammo_box/magazine/mag = allocate(mag_design.build_path, run_loc_floor_bottom_left)
		TEST_ASSERT(operator.put_in_hands(mag), "Could not hold magazine.")
		TEST_ASSERT(gun.insert_magazine(operator, mag, FALSE), "Factory magazine rejected by [recipe].")
		gun.chamber_round()
		TEST_ASSERT(gun.chambered && istype(gun.chambered, mag.ammo_type), "Failed to chamber [recipe].")
	var/obj/item/gun/ballistic/shotgun/shotgun = allocate(/obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer/embolus, run_loc_floor_bottom_left)
	TEST_ASSERT(istype(shotgun.magazine, shotgun.accepted_magazine_type), "Embolus tube type mismatch.")
	TEST_ASSERT(istype(shotgun.chambered, /obj/item/ammo_casing/shotgun), "Embolus missing slug.")
	var/obj/item/gun/syringe/cyberpunk/panacea/injector = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(!injector.can_shoot(), "Empty injector ready.")
	var/obj/item/reagent_containers/syringe/dose = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(operator.put_in_hands(dose), "Could not hold Panacea dose.")
	TEST_ASSERT_EQUAL(injector.item_interaction(operator, dose, list()), ITEM_INTERACT_SUCCESS, "Panacea rejected ordinary syringe.")
	TEST_ASSERT(injector.can_shoot(), "Loaded injector not ready.")
	injector.cyberpunk_weapon_assembled = FALSE
	TEST_ASSERT(!injector.can_shoot(), "Unlocked injector can fire.")
	var/obj/item/gun/ballistic/automatic/smartgun/native = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(native.magazine && !native.is_cyberpunk_modular_weapon(), "Antagonist Abielle changed.")
	TEST_ASSERT_EQUAL(tree.key_for_type(native.type), "cp_smart", "Native Abielle lost its T4 gate.")

/datum/unit_test/cp13_morgue_room/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/pad = cp13_morgue_intake()
	var/turf/roof = cp13_morgue_roof()
	TEST_ASSERT(istype(get_area(pad), /area/cyberpunk/city/morgue), "Missing municipal intake on the morgue floor.")
	var/turf/above = GET_TURF_ABOVE(pad)
	TEST_ASSERT(roof && above?.z == roof.z, "The evacuation pad must be one connected level above intake.")
	var/free = 0
	var/closest = INFINITY
	for(var/obj/structure/bodycontainer/morgue/cp13/drawer in GLOB.bodycontainers)
		if(drawer.z != pad.z || get_area(drawer) != get_area(pad))
			continue
		var/turf/front = get_step(drawer, drawer.dir)
		TEST_ASSERT(front && !front.density, "Blocked municipal drawer [AREACOORD(drawer)].")
		if(drawer.available())
			free++
			closest = min(closest, get_dist(drawer, pad))
	TEST_ASSERT(free >= 12, "Expected at least twelve free morgue drawers, found [free].")
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	var/obj/structure/closet/body_bag/bag = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	patient.death()
	patient.forceMove(bag)
	passenger.forceMove(bag)
	TEST_ASSERT(!cp13_morgue_store(patient), "Intake must not move bodies from outside the receiving pad.")
	bag.forceMove(pad)
	GLOB.cp13_intake_marker.receive(bag, null)
	var/obj/structure/bodycontainer/morgue/cp13/assigned = patient.loc
	TEST_ASSERT(istype(assigned) && get_dist(assigned, pad) == closest, "The nearest free drawer should receive the patient.")
	TEST_ASSERT(passenger.loc == bag && bag.loc == pad, "Auto intake must never store a live passenger.")
	TEST_ASSERT(assigned.patient_ref?.resolve() == patient && findtext(assigned.name, " — [patient.real_name]"), "Missing patient time/name label.")
	TEST_ASSERT(!cp13_morgue_store(patient), "A second arrival callback cannot transfer a stored patient.")
	assigned.open()
	TEST_ASSERT(patient.loc == get_step(assigned, assigned.dir) && assigned.name == initial(assigned.name), "Opening a drawer must release the patient and remove their name.")
	patient.forceMove(pad)
	TEST_ASSERT(cp13_morgue_store(patient), "Could not return an extracted body to intake.")
	var/obj/structure/bodycontainer/morgue/cp13/second = patient.loc
	TEST_ASSERT(istype(second) && second != assigned, "Auto intake must skip open drawers.")
	patient.revive(full_heal_flags = HEAL_ALL)
	TEST_ASSERT(patient.stat != DEAD && !second.patient_ref && second.name == initial(second.name), "A revived patient must be removed from the morgue register.")

/datum/unit_test/cp13_morgue_avi/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/intake = cp13_morgue_intake()
	var/turf/roof = cp13_morgue_roof()
	TEST_ASSERT(intake && roof && intake.z != roof.z, "The morgue needs separate intake and roof floors.")
	var/turf/street = locate(intake.x + 9, intake.y, intake.z)
	TEST_ASSERT(istype(street, /turf/open/floor/asphalt), "The east road must be accessible for medical pickup.")
	var/mob/living/carbon/human/consistent/body = allocate(__IMPLIED_TYPE__, street)
	var/datum/cp13_morgue_flight/aborted = allocate(__IMPLIED_TYPE__, body)
	TEST_ASSERT(!aborted.start(), "A live subject must not be evacuated.")
	body.death()
	TEST_ASSERT(aborted.start() && !aborted.start(), "Only one dispatch per flight is allowed.")
	TEST_ASSERT(aborted.medic?.loc == aborted.aircraft && aborted.escort?.loc == aborted.aircraft, "Both orderlies must board.")
	var/obj/structure/closet/body_bag/bag = allocate(__IMPLIED_TYPE__, street)
	body.forceMove(bag)
	aborted.bag = bag
	bag.forceMove(aborted.aircraft)
	aborted.aircraft.avi_cargo += bag
	qdel(aborted)
	TEST_ASSERT(!QDELETED(body) && body.loc == bag && bag.loc == roof, "Cancellation must preserve the entire load on solid ground.")
	bag.forceMove(street)
	var/datum/cp13_morgue_flight/flight = allocate(__IMPLIED_TYPE__, body)
	TEST_ASSERT(flight.start(), "Could not dispatch the ambulance.")
	var/until = world.time + 45 SECONDS
	var/boarded = FALSE
	var/descended = FALSE
	while(!QDELETED(flight) && world.time < until)
		if(bag.loc == flight.aircraft)
			boarded = TRUE
		if(boarded && bag.loc == flight.medic && flight.medic.z == intake.z)
			descended = TRUE
		sleep(2)
	TEST_ASSERT(QDELETED(flight), "Ambulance did not finish in time.")
	TEST_ASSERT(boarded && descended, "Missing physical pickup or descent from the roof.")
	sleep(3)
	TEST_ASSERT(istype(body.loc, /obj/structure/bodycontainer/morgue/cp13), "The intake did not refrigerate the patient.")

/datum/unit_test/cp13_morgue_overflow/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/pad = cp13_morgue_intake()
	TEST_ASSERT_NOTNULL(pad, "Missing municipal intake.")
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	patient.death()
	patient.cp13_open_morgue_case()
	patient.forceMove(pad)
	var/list/locked_for_test = list()
	for(var/obj/structure/bodycontainer/morgue/cp13/drawer in GLOB.bodycontainers)
		if(drawer.z == pad.z && get_area(drawer) == get_area(pad) && drawer.available())
			drawer.locked = TRUE
			locked_for_test += drawer
	var/stored = cp13_morgue_store(patient)
	// Restore the whole hall before any assertion can interrupt the test.
	for(var/obj/structure/bodycontainer/morgue/cp13/drawer as anything in locked_for_test)
		drawer.locked = FALSE
	TEST_ASSERT(length(locked_for_test) && !stored && patient.loc == pad, "Unavailable drawers must leave the corpse on intake.")
	TEST_ASSERT(patient.cp13_recovery?.received, "A full morgue still owes the courier credit for delivery.")
	var/obj/structure/bodycontainer/morgue/cp13/first = locked_for_test[1]
	var/turf/front = get_step(first, first.dir)
	first.connected.forceMove(front)
	TEST_ASSERT(first.close(), "Empty tray did not close.")
	TEST_ASSERT(istype(patient.loc, /obj/structure/bodycontainer/morgue/cp13), "Closing an empty tray must retry the waiting intake queue.")

/datum/unit_test/cp13_morgue_contracts/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/pad = cp13_morgue_intake()
	var/turf/street = locate(pad.x + 9, pad.y, pad.z)
	TEST_ASSERT(cyb_staff_dispatch_city_turf(street), "Street fixture must be inside Bright City.")
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, street)
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/other = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, "Municipal contractor", null)
	var/datum/bank_account/client_bank = allocate(__IMPLIED_TYPE__, "Municipal patient", null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = wallet
	worker.equip_to_slot(badge, ITEM_SLOT_NECK)
	wallet.account_balance = 0
	client_bank.account_balance = 80
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.subject = WEAKREF(patient)
	profile.shift_account = WEAKREF(client_bank)
	patient.death()
	profile.mark_death(patient, TRUE)
	TEST_ASSERT(!patient.cp13_recovery, "Gibbing must never issue an order.")
	profile.mark_death(patient, FALSE)
	var/datum/cp13_morgue_case/recovery = patient.cp13_recovery
	TEST_ASSERT_NOTNULL(recovery, "An intact player body needs a recovery timer.")
	recovery.died_at = world.time - 5 MINUTES
	recovery.advance()
	TEST_ASSERT(!recovery.job && recovery.publish_at == world.time + 5 MINUTES, "City check must defer publication to minute ten.")
	recovery.publish_at = world.time
	recovery.advance()
	var/datum/cyberpunk_contract/morgue/first = recovery.job
	TEST_ASSERT(first && first.can_view(worker) && first.can_accept(worker), "Municipal pickup missing from the public board.")
	var/list/ui = first.to_ui_data(worker)
	TEST_ASSERT(ui["canAccept"] && ui["target"] != patient.real_name, "Pickup needs a visible location and action.")
	var/original_expiry = recovery.dispatch_at
	TEST_ASSERT(first.accept(worker) && !first.accept(other), "A pickup is exclusive.")
	TEST_ASSERT(!first.complete("spoof") && !first.settle(other), "Manual completion or substitute courier paid.")
	TEST_ASSERT(first.fail("abandoned"), "Early abandonment failed.")
	var/datum/cyberpunk_contract/morgue/pickup = recovery.job
	TEST_ASSERT(pickup && pickup != first && pickup.due_time == original_expiry, "Abandonment must not extend the public window.")
	TEST_ASSERT(pickup.accept(worker), "Could not take the reissued order.")
	recovery.dispatch_at = world.time - 1
	recovery.advance()
	TEST_ASSERT(!recovery.flight && recovery.job == pickup, "Dispatch sent a crew while the player was still on time.")
	var/datum/bank_account/city = SSeconomy.get_dep_account(ACCOUNT_CIV)
	var/old_city_balance = city.account_balance
	var/old_city_debt = city.account_debt
	city.account_balance = 1000
	city.account_debt = 0
	worker.forceMove(pad)
	patient.forceMove(get_step(pad, SOUTH))
	worker.start_pulling(patient)
	TEST_ASSERT(patient.pulledby == worker, "The fixture must be pulling its patient.")
	worker.Move(get_step(pad, NORTH), NORTH)
	sleep(3)
	TEST_ASSERT(recovery.received && istype(patient.loc, /obj/structure/bodycontainer/morgue/cp13), "A hauled patient must enter cold storage.")
	TEST_ASSERT_EQUAL(pickup.status, CYBERPUNK_CONTRACT_COMPLETED, "Pickup must close on intake.")
	TEST_ASSERT_EQUAL(wallet.account_balance, 285, "Courier should keep 300 less standard tax.")
	TEST_ASSERT_EQUAL(city.account_balance, 715, "City must fund pickup and collect the tax.")
	TEST_ASSERT_EQUAL(client_bank.account_balance, 80, "Intake must be free to the patient.")
	var/datum/cyberpunk_contract/morgue/operation = recovery.job
	TEST_ASSERT(operation?.contract_type == CYBERPUNK_CONTRACT_MORGUE_REVIVAL && operation.accept(worker), "Failed to open a separate medical order.")
	TEST_ASSERT(!recovery.receive_body(worker) && !operation.complete("spoof"), "Repeated intake or manual billing bypassed revival.")
	var/obj/structure/bodycontainer/morgue/cp13/drawer = patient.loc
	drawer.open()
	patient.set_heartattack(FALSE)
	cp13_medical_revive(patient, worker)
	TEST_ASSERT(patient.stat != DEAD && !patient.cp13_recovery, "Successful treatment must close the original case.")
	TEST_ASSERT_EQUAL(operation.status, CYBERPUNK_CONTRACT_COMPLETED, "Revival not credited to its operator.")
	TEST_ASSERT_EQUAL(wallet.account_balance, 570, "Medical payout missing or duplicated.")
	TEST_ASSERT_EQUAL(client_bank.account_balance, 0, "Available balance should be collected first.")
	TEST_ASSERT_EQUAL(client_bank.account_debt, 220, "Only the missing portion of the medical bill becomes debt.")
	TEST_ASSERT_EQUAL(city.account_balance, 730, "Medical tax missing.")
	city.account_balance = old_city_balance
	city.account_debt = old_city_debt
	drawer.close()
	for(var/datum/cyberpunk_contract/morgue/order in list(first, pickup, operation))
		SSeconomy.cyberpunk_contracts -= "[order.id]"
		qdel(order)

/datum/unit_test/cp13_morgue_deadlines/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/pad = cp13_morgue_intake()
	var/turf/street = locate(pad.x + 9, pad.y, pad.z)
	var/turf/remote = run_loc_floor_bottom_left
	TEST_ASSERT(!cyb_staff_dispatch_city_turf(remote), "Remote fixture must be outside city limits.")
	var/mob/living/carbon/human/consistent/patient = allocate(__IMPLIED_TYPE__, remote)
	var/mob/living/carbon/human/consistent/worker = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, "Municipal test worker", null)
	var/datum/bank_account/personal = allocate(__IMPLIED_TYPE__, "Municipal test patient", null)
	var/obj/item/card/id/advanced/badge = allocate(__IMPLIED_TYPE__)
	badge.registered_account = wallet
	worker.equip_to_slot(badge, ITEM_SLOT_NECK)
	wallet.account_balance = 0
	personal.account_balance = 400
	patient.death()
	var/datum/cp13_morgue_case/recovery = patient.cp13_open_morgue_case(WEAKREF(personal))
	recovery.died_at = world.time - 4 MINUTES
	recovery.advance()
	TEST_ASSERT(!recovery.job && !recovery.publish_at, "Early publication.")
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	var/datum/cy_crimson_call/ticket = allocate(__IMPLIED_TYPE__)
	ticket.patient_ref = WEAKREF(patient)
	ticket.due = world.time + 1 MINUTES
	LAZYSET(company.cy_crimson_calls, "morgue_fixture", ticket)
	recovery.died_at = world.time - 5 MINUTES
	recovery.advance()
	company.cy_crimson_calls -= "morgue_fixture"
	TEST_ASSERT(!recovery.job && !recovery.flight, "An active Crimson call must take priority.")
	recovery.advance()
	var/datum/cyberpunk_contract/morgue/order = recovery.job
	TEST_ASSERT(order && order.due_time == world.time + 10 MINUTES, "Remote death must open at five minutes for ten minutes.")
	patient.forceMove(street)
	recovery.dispatch_at = world.time
	recovery.advance()
	var/datum/cp13_morgue_flight/flight = recovery.flight
	TEST_ASSERT(order.status == CYBERPUNK_CONTRACT_CANCELLED && !order.accept(worker) && !QDELETED(flight), "Unclaimed job did not hand off to AVI.")
	recovery.advance()
	TEST_ASSERT_EQUAL(recovery.flight, flight, "Two crews dispatched for one patient.")
	patient.revive(full_heal_flags = HEAL_ALL)
	TEST_ASSERT(QDELETED(flight) && !patient.cp13_recovery, "Revival must recall the flight.")
	SSeconomy.cyberpunk_contracts -= "[order.id]"
	qdel(order)
	patient.death()
	recovery = patient.cp13_open_morgue_case(WEAKREF(personal))
	recovery.died_at = world.time - 10 MINUTES
	recovery.advance()
	order = recovery.job
	TEST_ASSERT(order?.accept(worker), "Could not take the second pickup.")
	recovery.dispatch_at = world.time - 1
	order.due_time = world.time
	recovery.advance()
	TEST_ASSERT(!QDELETED(recovery.flight) && !recovery.job, "Expired contractor blocked backup dispatch.")
	QDEL_NULL(recovery.flight)
	patient.forceMove(pad)
	cp13_morgue_store(patient)
	var/datum/cyberpunk_contract/morgue/medical = recovery.job
	TEST_ASSERT(medical?.accept(worker), "Medical order absent after third-party arrival.")
	patient.revive(full_heal_flags = HEAL_ALL)
	TEST_ASSERT_EQUAL(medical.status, CYBERPUNK_CONTRACT_CANCELLED, "Unrelated revival should cancel, never pay the contractor.")
	TEST_ASSERT(wallet.account_balance == 0 && personal.account_balance == 400 && !personal.account_debt, "A substitute or timeout was billed.")
	for(var/datum/cyberpunk_contract/morgue/closed in list(order, medical))
		SSeconomy.cyberpunk_contracts -= "[closed.id]"
		qdel(closed)

/datum/unit_test/cp13_morgue_remote/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/datum/cyberpunk_world_map/board = GLOB.cyberpunk_world_map
	TEST_ASSERT(board?.ready, "Remote retrieval requires a real overmap.")
	var/turf/destination = board.tile_at(0, 0)
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, destination)
	var/datum/bank_account/wallet = allocate(__IMPLIED_TYPE__, "Remote retrieval", null)
	var/datum/cp13_passport/profile = allocate(__IMPLIED_TYPE__)
	profile.subject = WEAKREF(person)
	profile.shift_account = WEAKREF(wallet)
	profile.RegisterSignal(person, COMSIG_LIVING_DEATH, TYPE_PROC_REF(/datum/cp13_passport, mark_death))
	person.death()
	var/datum/cp13_morgue_case/recovery = person.cp13_recovery
	TEST_ASSERT_NOTNULL(recovery, "Death signal failed to register an overmap patient.")
	recovery.died_at = world.time - 5 MINUTES
	recovery.advance()
	var/datum/cyberpunk_contract/morgue/order = recovery.job
	TEST_ASSERT_NOTNULL(order, "Death outside the city must publish the pickup at five minutes.")
	recovery.dispatch_at = world.time
	recovery.advance()
	var/datum/cp13_morgue_flight/flight = recovery.flight
	TEST_ASSERT(!QDELETED(flight), "Dispatch failed to launch for an overmap location.")
	var/until = world.time + 80 SECONDS
	var/arrived = FALSE
	var/loaded = FALSE
	while(!QDELETED(flight) && world.time < until)
		if(flight.aircraft?.z == destination.z)
			arrived = TRUE
			if(person.loc == flight.bag && flight.bag?.loc == flight.aircraft)
				loaded = TRUE
		sleep(2)
	sleep(3)
	TEST_ASSERT(arrived && loaded && QDELETED(flight), "The two-agent crew must physically load the patient outside the city and return.")
	TEST_ASSERT(istype(person.loc, /obj/structure/bodycontainer/morgue/cp13), "A recovered traveller must reach a real city morgue drawer.")
	var/datum/cyberpunk_contract/morgue/medical = recovery.job
	TEST_ASSERT(medical && medical.contract_type == CYBERPUNK_CONTRACT_MORGUE_REVIVAL, "Automatic retrieval must leave the subsequent medical job available to players.")
	person.revive(full_heal_flags = HEAL_ALL)
	for(var/datum/cyberpunk_contract/morgue/closed in list(order, medical))
		SSeconomy.cyberpunk_contracts -= "[closed.id]"
		qdel(closed)

/datum/unit_test/cp13_morgue_dungeon/Run()
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return
	var/turf/pad = cp13_morgue_intake()
	var/turf/surface = locate(pad.x + 9, pad.y, pad.z)
	var/obj/structure/cyberpunk_dungeon_entrance/entry = allocate(__IMPLIED_TYPE__, surface)
	var/datum/cyberpunk_dungeon_instance/dungeon = allocate(__IMPLIED_TYPE__, entry, "wasteland", 1, 3, 3)
	entry.instance = dungeon
	TEST_ASSERT(dungeon.generate(), "Could not generate the underground pickup site.")
	dungeon.generated = TRUE
	var/mob/living/carbon/human/consistent/person = allocate(__IMPLIED_TYPE__, dungeon.start_turf)
	person.death()
	var/datum/cp13_morgue_flight/flight = allocate(__IMPLIED_TYPE__, person)
	TEST_ASSERT(flight.start(), "Could not launch for a generated dungeon.")
	var/until = world.time + 80 SECONDS
	var/entered = FALSE
	var/loaded = FALSE
	while(!QDELETED(flight) && world.time < until)
		if(dungeon.contains_turf(get_turf(flight.medic)) && dungeon.contains_turf(get_turf(flight.escort)))
			entered = TRUE
		if(entered && flight.bag && flight.bag.loc == flight.aircraft)
			loaded = TRUE
		sleep(2)
	sleep(3)
	TEST_ASSERT(entered, "Both orderlies must be present in the dungeon during pickup.")
	TEST_ASSERT(loaded, "The orderlies must return the patient to the aircraft on the surface.")
	TEST_ASSERT(istype(person.loc, /obj/structure/bodycontainer/morgue/cp13), "A dungeon patient must reach the city morgue.")
	TEST_ASSERT(!(locate(/obj/structure/closet/body_bag/cp13_morgue) in pad), "Empty service bag left on intake.")
	person.forceMove(run_loc_floor_bottom_left)
	qdel(dungeon)

/datum/unit_test/cp13_exotic_organs/Run()
	if(!cyberpunk_genetics_map())
		return
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent)
	body.set_species(/datum/species/skrell)
	TEST_ASSERT(body.cp13_has("cp13_throat", /obj/item/organ/cp13_throat), "Skrell throat pocket is missing.")
	TEST_ASSERT(body.cp13_has(ORGAN_SLOT_SKIN, /obj/item/organ/biogenic_skin/cp13_mucous), "Skrell skin is missing.")
	var/obj/item/organ/cp13_bladder/bladder = body.get_organ_slot("cp13_bladder")
	TEST_ASSERT(istype(bladder) && body.cp13_dry_gills(), "Dry gills must slow recovery on land.")
	bladder.moisture = 5
	TEST_ASSERT(!body.cp13_dry_gills(), "Stored moisture must protect gills on land.")
	body.set_species(/datum/species/cp13_axian/phoronoid)
	TEST_ASSERT(!body.get_organ_slot("cp13_throat") && !body.cp13_dry_gills(), "Skrell traits leaked into a phoronoid.")
	TEST_ASSERT(istype(body.get_bloodtype(), /datum/blood_type/cp13_phoron), "Phoronoid liver did not change the blood.")
	var/obj/item/organ/stomach/gut = body.get_organ_slot(ORGAN_SLOT_STOMACH)
	TEST_ASSERT(gut?.cp13_parent == body.get_organ_slot(ORGAN_SLOT_LIVER) && !(gut in body.organs), "Phoronoid must have one physical digestive organ.")
	var/datum/gas_effect/plasma/gas = new
	var/toxins = body.get_tox_loss()
	gas.on_breathe(body, 10, 1)
	qdel(gas)
	TEST_ASSERT_EQUAL(body.get_tox_loss(), toxins, "Phoronoid gills failed to filter a plasma cloud.")
	var/mob/living/carbon/human/vox = allocate(/mob/living/carbon/human/consistent)
	vox.set_species(/datum/species/vox, pref_load = TRUE)
	var/obj/item/organ/ears/hearing = vox.get_organ_slot(ORGAN_SLOT_EARS)
	TEST_ASSERT(istype(hearing?.cp13_parent, /obj/item/organ/brain/cybernetic/cp13_vox), "Vox hearing must depend on the hive brain.")
	var/obj/item/organ/liver/filter = vox.get_organ_slot(ORGAN_SLOT_LIVER)
	TEST_ASSERT(istype(filter?.cp13_parent, /obj/item/organ/stomach/cybernetic/cp13_vox), "Vox liver must be a microfactory function.")
	var/mob/living/carbon/human/ipc = allocate(/mob/living/carbon/human/consistent)
	ipc.set_species(/datum/species/ipc, pref_load = TRUE)
	TEST_ASSERT(!ipc.get_organ_slot(ORGAN_SLOT_STOMACH), "IPC must not keep a stomach.")
	TEST_ASSERT(ipc.cp13_has(ORGAN_SLOT_HEART, /obj/item/organ/heart/cp13_ipc_battery), "IPC battery is missing.")
	var/obj/item/organ/tongue/speaker = ipc.get_organ_slot(ORGAN_SLOT_TONGUE)
	TEST_ASSERT(istype(speaker?.cp13_parent, /obj/item/organ/ears/cybernetic/cp13_ipc), "IPC speech must depend on its acoustic module.")
	body.set_species(/datum/species/moth)
	TEST_ASSERT_EQUAL(length(body.held_items), 4, "Moth shoulders did not add two hands.")
	TEST_ASSERT(body.cp13_has("cp13_silk", /obj/item/organ/cp13_silk), "Moth silk gland is missing.")
	var/obj/item/organ/nose = body.get_organ_slot("cp13_nose")
	TEST_ASSERT(istype(nose?.cp13_parent, /obj/item/organ/ears/cp13_antennae), "Moth antennae must provide smell.")
	body.set_species(/datum/species/human)
	TEST_ASSERT_EQUAL(length(body.held_items), 2, "Extra hand slots leaked into a human.")
	TEST_ASSERT(body.get_bodypart(BODY_ZONE_L_ARM) && body.get_bodypart(BODY_ZONE_R_ARM), "Shoulder removal damaged ordinary arms.")
	TEST_ASSERT(!body.get_organ_slot("cp13_silk") && !body.get_organ_slot("cp13_shoulders"), "Moth organs leaked into a human.")

/datum/unit_test/cp13_compound_transplants/Run()
	if(!cyberpunk_genetics_map())
		return
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	patient.set_species(/datum/species/skrell)
	var/datum/cp13_passport/passport = allocate(__IMPLIED_TYPE__)
	passport.subject = WEAKREF(patient)
	passport.progress["transplants"] = list(
		ORGAN_SLOT_LIVER = list("type" = "/obj/item/organ/liver/cp13_phoron", "species" = "cp13_phoronoid"),
		ORGAN_SLOT_EARS = list("type" = "/obj/item/organ/ears/cp13_antennae", "species" = "moth"),
		ORGAN_SLOT_SKIN = list("type" = "/obj/item/organ/biogenic_skin/cp13_twilight", "species" = "cp13_twilight"),
	)
	passport.restore_transplants(patient)
	var/obj/item/organ/gut = patient.get_organ_slot(ORGAN_SLOT_STOMACH)
	var/obj/item/organ/nose = patient.get_organ_slot("cp13_nose")
	TEST_ASSERT(istype(gut?.cp13_parent, /obj/item/organ/liver/cp13_phoron), "The native stomach blocked the saved dual liver.")
	TEST_ASSERT(istype(nose?.cp13_parent, /obj/item/organ/ears/cp13_antennae), "The native nose blocked the saved antennae.")
	TEST_ASSERT(patient.cp13_has(ORGAN_SLOT_SKIN, /obj/item/organ/biogenic_skin/cp13_twilight), "The skrell skin blocked a saved native skin.")
	TEST_ASSERT(!(gut in patient.organs) && !(nose in patient.organs), "Functional slots became physical grafts.")
	passport.save_transplants(patient)
	TEST_ASSERT_EQUAL(length(passport.progress["transplants"]), 3, "Saving a compound organ duplicated or lost a graft.")

	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/liver/original = other.get_organ_slot(ORGAN_SLOT_LIVER)
	var/obj/item/organ/stomach/cybernetic/protected = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(protected.Insert(other, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Missing prosthesis for conflict test.")
	var/obj/item/organ/liver/cp13_phoron/compound = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(!passport.restore_transplant(other, compound), "A secondary slot displaced a prosthesis.")
	TEST_ASSERT(other.get_organ_slot(ORGAN_SLOT_STOMACH) == protected && other.get_organ_slot(ORGAN_SLOT_LIVER) == original, "Failed restore disturbed the host's organs.")

	var/datum/surgery_operation/limb/organ_manipulation/surgery = allocate(__IMPLIED_TYPE__)
	var/obj/item/bodypart/chest/detached = allocate(__IMPLIED_TYPE__)
	var/obj/item/organ/stomach/ordinary = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(compound.bodypart_insert(detached), "Failed to prepare a detached chest.")
	TEST_ASSERT(!surgery.is_insert_available(detached, ordinary, BODY_ZONE_CHEST), "Surgery allowed a second stomach in a detached chest.")
	compound.bodypart_remove(detached)
	TEST_ASSERT(ordinary.bodypart_insert(detached), "Failed to install a stomach in a detached chest.")
	TEST_ASSERT(!surgery.is_insert_available(detached, compound, BODY_ZONE_CHEST), "Surgery allowed a dual liver over a physical stomach.")
	ordinary.slot_capacity = 2
	ordinary.slot_index = 2
	TEST_ASSERT(surgery.is_insert_available(detached, compound, BODY_ZONE_CHEST), "An unrelated slot index blocked a compound graft.")

/datum/unit_test/cp13_synthetic_console/Run()
	if(!cyberpunk_genetics_map())
		return
	var/turf/start = run_loc_floor_bottom_left
	var/obj/machinery/computer/dna_console/benn/console = allocate(__IMPLIED_TYPE__, start)
	var/obj/machinery/dna_scannernew/scanner = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	console.machine_stat &= ~NOPOWER
	console.is_operational = TRUE
	scanner.machine_stat &= ~NOPOWER
	scanner.is_operational = TRUE
	console.set_connected_scanner(scanner)
	// A tier-three scanner normally bypasses the standard DNA trait checks.
	scanner.scan_level = 3
	console.can_use_scanner = TRUE
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, start)
	var/obj/item/dnainjector/timed/hulk/dose = allocate(__IMPLIED_TYPE__)
	dose.cy_crimson_prepared = TRUE
	var/obj/item/dnainjector/activator/activator = allocate(__IMPLIED_TYPE__)
	activator.add_mutations = list(/datum/mutation/hulk)
	activator.force_mutate = TRUE
	var/list/buffer = list("name" = "Synthetic overwrite", "UE" = operator.dna.unique_enzymes, "blood_type" = operator.dna.blood_type)
	for(var/form in list(/datum/species/ipc, /datum/species/vox))
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
		patient.set_species(form, pref_load = TRUE)
		TEST_ASSERT_EQUAL(patient.dna.species.type, form, "Failed to prepare a synthetic patient.")
		var/previous_name = patient.real_name
		var/previous_identity = patient.dna.unique_identity
		console.delayed_action = list("type" = "ue", "buffer_slot" = buffer)
		patient.forceMove(scanner)
		scanner.occupant = patient
		scanner.state_open = FALSE
		console.on_scanner_close()
		TEST_ASSERT_NULL(console.delayed_action, "A queued transfer was left armed for a later occupant.")
		TEST_ASSERT(!console.can_modify_occupant() && !console.get_city_scanned_dna(), "The upgraded console accepted [form].")
		TEST_ASSERT(!console.apply_genetic_makeup("ue", buffer), "Direct enzyme transfer bypassed the synthetic lock.")
		TEST_ASSERT(!console.apply_city_appearance(patient.dna, "hairColor", "#FFFF00"), "The appearance editor accepted [form].")
		TEST_ASSERT(!console.start_city_genome(operator, list("patient" = REF(patient), "sourceSpecies" = patient.dna.species.id, "target" = SPECIES_HUMAN)), "The sequencer accepted [form].")
		TEST_ASSERT(!dose.inject(patient, operator) && !activator.inject(patient, operator), "A Crimson dose or forced activator modified [form].")
		patient.apply_city_genetic_attribute(ATTRIBUTE_STRENGTH, 2)
		TEST_ASSERT(!LAZYACCESS(patient.city_genetics_attributes, ATTRIBUTE_STRENGTH), "A synthetic received a genetic attribute boost.")
		// Simulate a stale client and a pulse queued before the occupant changed.
		console.is_viable_occupant = TRUE
		var/list/data = console.ui_data(operator)
		TEST_ASSERT(!data["isViableSubject"] && data["subjectBlockReason"] && !data["subjectEnzymes"], "Missing lock reason or leaked genetic data for [form].")
		console.genetic_damage_pulse_index = 1
		console.genetic_damage_pulse_type = "ui"
		console.genetic_damage_pulse_timer = world.time + 1 SECONDS
		console.process()
		TEST_ASSERT(!console.genetic_damage_pulse_index && !console.genetic_damage_pulse_timer, "An active pulse kept running on [form].")
		TEST_ASSERT_EQUAL(patient.dna.unique_identity, previous_identity, "Irradiation modified [form].")
		TEST_ASSERT_EQUAL(patient.real_name, previous_name, "A synthetic's name was overwritten.")
		scanner.open_machine()

	operator.forceMove(scanner)
	scanner.occupant = operator
	scanner.state_open = FALSE
	console.on_scanner_close()
	TEST_ASSERT(console.can_modify_occupant() && console.get_city_scanned_dna() == operator.dna, "Console remained locked for the next organic patient.")
	scanner.open_machine()
