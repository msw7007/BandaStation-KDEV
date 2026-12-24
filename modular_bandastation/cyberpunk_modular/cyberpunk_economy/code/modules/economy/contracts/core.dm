//CYBERPUNK BUILD - rebuild and delete before release

/datum/cyberpunk_contract
	var/id = 0
	var/title = "Contract"
	var/description = ""
	var/contract_type = CYBERPUNK_CONTRACT_DELIVERY
	var/target_text = ""
	var/status = CYBERPUNK_CONTRACT_CREATED
	var/creator_ckey
	var/creator_name
	var/creator_character_key
	var/creator_account_id
	var/creator_business_id = 0
	var/contractor_ckey
	/// Freeze the actual issuer of the acceptance, even if they go offline.
	var/datum/cp13_passport/contractor_passport
	var/contractor_name
	var/contractor_character_key
	var/contractor_account_id
	var/assigned_contractor_name
	var/assigned_contractor_key
	var/payment = 0
	var/deposit = 0
	var/penalty = 0
	var/penalty_outstanding = 0
	var/penalty_creditor_account_id
	var/penalty_assessed = FALSE
	var/escrow_payment = 0
	var/escrow_deposit = 0
	var/legal = TRUE
	var/public_contract = TRUE
	var/source_corporation
	var/contract_visit_key
	var/recipient_corporation
	var/recipient_subsidiary
	var/datum/weakref/organization_contractor
	var/creator_confirm_required = FALSE
	var/created_at = 0
	var/accepted_at = 0
	var/due_time = 0
	var/required_amount = 1
	var/delivered_amount = 0
	var/required_percent = 75
	var/tax_paid = 0
	var/direct_access_code
	var/evidence_disclosed = FALSE
	var/evidence_summary = ""
	var/list/history = list()
	var/list/datum/cyberpunk_contract_condition/completion_conditions = list()
	var/list/obj/item/delivery_items = list()
	var/list/obj/item/submitted_resources
	var/mob/living/tracked_creator


/datum/cyberpunk_contract/proc/get_creator_account()
	return SSeconomy.get_bank_accounts()["[creator_account_id]"]


/datum/cyberpunk_contract/proc/get_contractor_account()
	return SSeconomy.get_bank_accounts()["[contractor_account_id]"]


/datum/cyberpunk_contract/proc/find_security_record(character_name)
	if(!character_name)
		return null
	var/normalized_name = ckey(character_name)
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		if(ckey(record.name) == normalized_name)
			return record
	return null


/datum/cyberpunk_contract/proc/add_security_incident(character_name, incident_name, details, fine = 0, civil_breach = FALSE)
	var/datum/record/crew/record = find_security_record(character_name)
	if(!record)
		add_history("security incident could not be filed for [character_name]: no crew record")
		return FALSE
	if(fine > 0 && !civil_breach)
		var/datum/crime/citation/new_citation = new(name = incident_name, details = details, author = "Contract Registry", fine = fine)
		record.citations += new_citation
		INVOKE_ASYNC(SSblackbox, TYPE_PROC_REF(/datum/controller/subsystem/blackbox, ReportCitation), REF(new_citation), "contract_registry", "Contract Registry", record.name, incident_name, details, fine)
	else
		var/datum/crime/new_crime = new(name = incident_name, details = details, author = "Contract Registry")
		record.crimes += new_crime
		if(!civil_breach)
			record.wanted_status = WANTED_SUSPECT
			update_matching_security_huds(record.name)
		INVOKE_ASYNC(SSblackbox, TYPE_PROC_REF(/datum/controller/subsystem/blackbox, ReportCitation), REF(new_crime), "contract_registry", "Contract Registry", record.name, incident_name, details)
	add_history("security incident filed for [record.name]: [incident_name]")
	return TRUE


/datum/cyberpunk_contract/proc/apply_legal_breach(actor_name, incident_name, details, fine = 0)
	if(!legal || !actor_name)
		return FALSE
	// The contractual penalty is collected separately; do not also issue a payable police fine.
	return add_security_incident(actor_name, incident_name, "[details] Penalty: [fine]; outstanding: [penalty_outstanding].", fine, civil_breach = TRUE)


/datum/bank_account/var/list/cyberpunk_contract_debts

/datum/cyberpunk_contract/proc/charge_penalty(datum/bank_account/debtor, datum/bank_account/creditor, reason)
	if(penalty_assessed)
		return
	penalty_assessed = TRUE
	penalty_creditor_account_id = creditor?.account_id
	penalty_outstanding = penalty
	var/paid = min(penalty, max(0, debtor?.account_balance || 0))
	if(paid > 0 && creditor && debtor.adjust_money(-paid, reason))
		creditor.adjust_money(paid, reason)
		penalty_outstanding -= paid
	if(penalty_outstanding > 0 && debtor)
		debtor.account_debt += penalty_outstanding
		LAZYSET(debtor.cyberpunk_contract_debts, src, penalty_outstanding)
		debtor.add_log_to_history(-penalty_outstanding, "[reason]; debt")
	add_history("penalty [penalty]: paid [penalty - penalty_outstanding], debt [penalty_outstanding]")

/// Called by the existing bank debt collection, not a polling loop.
/datum/bank_account/proc/settle_cyberpunk_contract_debts(amount, previous_debt)
	if(!length(cyberpunk_contract_debts) || amount <= 0)
		return
	var/contract_debt = 0
	for(var/datum/cyberpunk_contract/contract as anything in cyberpunk_contract_debts)
		contract_debt += cyberpunk_contract_debts[contract]
	var/remaining = max(0, amount - max(0, previous_debt - contract_debt))
	for(var/datum/cyberpunk_contract/contract as anything in cyberpunk_contract_debts.Copy())
		var/collected = min(remaining, cyberpunk_contract_debts[contract])
		if(collected <= 0)
			break
		var/datum/bank_account/creditor = SSeconomy.get_bank_accounts()["[contract.penalty_creditor_account_id]"]
		contract.penalty_outstanding -= collected
		cyberpunk_contract_debts[contract] -= collected
		remaining -= collected
		contract.add_history("penalty debt paid [collected]; outstanding [contract.penalty_outstanding]")
		if(cyberpunk_contract_debts[contract] <= 0)
			cyberpunk_contract_debts -= contract
		creditor?.adjust_money(collected, "Contract #[contract.id] penalty debt collected")


/datum/cyberpunk_contract/proc/disclose_evidence(mob/living/user)
	if(!can_view(user))
		return FALSE
	if(evidence_disclosed)
		return TRUE
	evidence_disclosed = TRUE
	evidence_summary = legal ? "Legal contract #[id] disclosed as civil evidence." : "Illegal contract #[id] disclosed as criminal evidence."
	add_history("[user.real_name || user.name] disclosed contract evidence")
	if(!legal)
		var/details = "Illegal contract #[id]: [title]. Type: [contract_type]. Target: [target_text]. Payment: [payment][MONEY_SYMBOL]."
		add_security_incident(creator_name, "Illegal contract", details)
		if(contractor_name)
			add_security_incident(contractor_name, "Illegal contract", details)
		else if(assigned_contractor_name)
			add_security_incident(assigned_contractor_name, "Illegal contract offer", details)
	return TRUE


/datum/cyberpunk_contract/proc/add_history(message)
	LAZYADD(history, "[round_timestamp()] - [message]")


/datum/cyberpunk_contract/proc/user_character_key(mob/living/user)
	return SSeconomy.get_cyberpunk_contract_participant_key(user, user?.get_bank_account())


/datum/cyberpunk_contract/proc/can_view(mob/living/user)
	if(recipient_corporation && is_recipient_member(user))
		return TRUE
	if(public_contract && legal)
		return TRUE
	if(creator_business_id)
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(creator_business_id)
		if(business?.can_view(user))
			return TRUE
	var/character_key = user_character_key(user)
	if(is_personal_creator(user) || is_contractor(user) || (character_key && character_key == assigned_contractor_key))
		return TRUE
	return FALSE


/datum/cyberpunk_contract/proc/can_direct_lookup(mob/living/user, lookup_token)
	if(can_view(user))
		return TRUE
	if(!lookup_token || !direct_access_code)
		return FALSE
	return lowertext("[lookup_token]") == lowertext(direct_access_code)


/mob/living/proc/remember_cyberpunk_contract(datum/cyberpunk_contract/contract)
	if(!contract)
		return FALSE
	return remember_data("contract:[contract.id]", list(
		"cyberpunk_kind" = "contract",
		"id" = contract.id,
		"title" = contract.title,
		"type" = contract.contract_type,
		"target" = contract.target_text,
		"creator" = contract.creator_name,
		"contractor" = contract.contractor_name,
		"payment" = contract.payment,
		"deposit" = contract.deposit,
		"penalty" = contract.penalty,
		"legal" = contract.legal,
		"public" = contract.public_contract,
		"direct_access_code" = contract.direct_access_code,
		"accepted_at" = round_timestamp(),
	))


/datum/cyberpunk_contract/proc/is_personal_creator(mob/living/user)
	return user && !creator_business_id && creator_character_key && (!creator_ckey || user.ckey == creator_ckey) && user_character_key(user) == creator_character_key


/datum/cyberpunk_contract/proc/can_manage(mob/living/user)
	if(source_corporation)
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(source_corporation)
		return corporation?.can_manage(user)
	if(creator_business_id)
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(creator_business_id)
		return business?.has_access(user, CYBERPUNK_BUSINESS_ACCESS_CONTRACTS)
	return is_personal_creator(user)


/datum/cyberpunk_contract/proc/can_confirm_completion(mob/living/user)
	if(status != CYBERPUNK_CONTRACT_ACCEPTED || !can_manage(user))
		return FALSE
	if(contract_type == CYBERPUNK_CONTRACT_MINING)
		return creator_confirm_required && delivered_amount >= required_amount
	if(contract_type == CYBERPUNK_CONTRACT_DELIVERY || organization_contractor)
		return delivered_amount >= required_amount
	return TRUE

/datum/cyberpunk_contract/proc/is_contractor(mob/living/user)
	if(organization_contractor)
		return organization_contractor.resolve() == user && !!user
	return user && contractor_character_key && (!contractor_ckey || user.ckey == contractor_ckey) && user_character_key(user) == contractor_character_key


/datum/cyberpunk_contract/proc/can_act_as_contractor(mob/living/user)
	return status == CYBERPUNK_CONTRACT_ACCEPTED && is_contractor(user)


/datum/cyberpunk_contract/proc/can_accept(mob/living/user)
	if(!(status in list(CYBERPUNK_CONTRACT_CREATED, CYBERPUNK_CONTRACT_OFFERED)) || !user || can_manage(user))
		return FALSE
	if(recipient_corporation && (world.time >= due_time || !is_recipient_member(user)))
		return FALSE
	if(!assigned_contractor_key)
		return TRUE
	return user_character_key(user) == assigned_contractor_key

/datum/cyberpunk_contract/proc/is_recipient_member(mob/living/user)
	if(!user || !recipient_corporation)
		return FALSE
	return user.mind?.assigned_role?.get_cyberpunk_corporation_id() == recipient_corporation || user.has_cyberpunk_crypto_access("corp:[recipient_corporation]:basic")

/datum/cyberpunk_contract/proc/can_route(mob/living/user)
	return user && !assigned_contractor_key && status == CYBERPUNK_CONTRACT_CREATED && world.time < due_time && (can_manage(user) || (recipient_corporation && user.has_cyberpunk_crypto_access("corp:[recipient_corporation]:head")))

/datum/cyberpunk_contract/proc/route_to(mob/living/user, route)
	if(!can_route(user))
		return FALSE
	var/list/recipient = SSeconomy.get_cyberpunk_contract_recipient(route)
	if(!recipient || (!can_manage(user) && recipient["corporation"] != recipient_corporation))
		return FALSE
	if(recipient_corporation == recipient["corporation"] && recipient_subsidiary == recipient["subsidiary"])
		return FALSE
	recipient_corporation = recipient["corporation"]
	recipient_subsidiary = recipient["subsidiary"]
	add_history("Адресат → [recipient["name"]] · [user.real_name]")
	return TRUE

/datum/cyberpunk_contract/proc/accept_for_organization(mob/living/carbon/human/cyberpunk_npc/npc)
	if(!npc || npc.client || npc.stat != CONSCIOUS || !recipient_corporation || npc.cyberpunk_corporation_id != recipient_corporation)
		return FALSE
	if(status != CYBERPUNK_CONTRACT_CREATED || world.time >= due_time || world.time < created_at + 10 MINUTES)
		return FALSE
	var/datum/cyberpunk_corporation/organization = SScyberpunk_corporations.get_cyberpunk_corporation(recipient_corporation)
	var/datum/bank_account/account = organization?.get_account()
	if(!account || account.account_id == creator_account_id || (deposit > 0 && !account.adjust_money(-deposit, "Contract deposit: [title]")))
		return FALSE
	organization_contractor = WEAKREF(npc)
	contractor_name = "[npc.real_name] ([organization.name])"
	contractor_account_id = account.account_id
	escrow_deposit = deposit
	status = CYBERPUNK_CONTRACT_ACCEPTED
	accepted_at = world.time
	add_history("Принял [contractor_name]")
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		condition.on_accept(src, npc)
	return TRUE

/datum/cyberpunk_contract/proc/schedule_organization_job(mob/living/carbon/human/cyberpunk_npc/npc, claim = FALSE)
	var/datum/ai_controller/controller = npc.ai_controller
	var/datum/cyberpunk_city_staff_slot/staff = npc.cyberpunk_staff_slot
	if(!controller || !staff || npc.cyberpunk_corporation_id != recipient_corporation || world.time >= due_time)
		return FALSE
	if(!claim && (status != CYBERPUNK_CONTRACT_ACCEPTED || !is_contractor(npc)))
		return FALSE
	var/task
	var/atom/source
	var/atom/target
	var/obj/item/cargo
	switch(contract_type)
		if(CYBERPUNK_CONTRACT_DELIVERY)
			var/datum/cyberpunk_contract_condition/delivery/condition = locate() in completion_conditions
			target = condition?.get_ai_destination(src)
			if(!target || !(condition.target_kind in list("item", "cargo")))
				return FALSE
			for(var/obj/item/item as anything in delivery_items)
				if(!QDELETED(item) && !item.anchored && (isturf(item.loc) || item.loc == npc))
					cargo = item
					break
			if(!cargo)
				return FALSE
			source = cargo
			task = CP_AI_TASK_DELIVERY
		if(CYBERPUNK_CONTRACT_MINING)
			if(staff.role != "specialist" || recipient_corporation != CYBERPUNK_CORP_STARLIGHT)
				return FALSE
			var/datum/cyberpunk_contract_condition/mining/condition = locate() in completion_conditions
			var/obj/effect/landmark/cyberpunk_city_point/pad = cyberpunk_staff_mining_departure()
			if(!condition || !pad)
				return FALSE
			for(var/obj/item/stack/ore/batch in range(1, pad))
				if(isturf(batch.loc) && (condition.target_type || condition.matches_target_text(batch)) && condition.matches_type(batch) && condition.item_meets_requirements(batch) && condition.get_item_amount(batch) >= required_amount - delivered_amount)
					target = batch
					break
			task = CP_AI_TASK_WORK
			if(target && condition.destination_kind != "anywhere")
				source = target
				cargo = target
				target = condition.get_ai_destination(src)
				task = CP_AI_TASK_DELIVERY
		if(CYBERPUNK_CONTRACT_REPAIR)
			if(staff.role != "specialist" || recipient_corporation != CYBERPUNK_CORP_RYAZNOV)
				return FALSE
			var/datum/cyberpunk_contract_condition/repair/condition = locate() in completion_conditions
			if(!condition)
				return FALSE
			var/best_distance = INFINITY
			for(var/obj/machinery/machine as anything in SSmachines.get_all_machines())
				if(QDELETED(machine) || !machine.uses_integrity || !condition.matches_atom(machine) || condition.target_repaired(machine))
					continue
				var/distance = max(abs(npc.x - machine.x), abs(npc.y - machine.y)) + 30 * abs(npc.z - machine.z)
				if(distance < best_distance)
					target = machine
					best_distance = distance
			task = CP_AI_TASK_REPAIR
		if(CYBERPUNK_CONTRACT_GUARD)
			if(staff.role != "guard")
				return FALSE
			var/datum/cyberpunk_contract_condition/guard/condition = locate() in completion_conditions
			if(!condition || due_time - world.time < 1 MINUTES)
				return FALSE
			if(condition.target_x && condition.target_y && condition.target_z)
				target = locate(condition.target_x, condition.target_y, condition.target_z)
			else if(condition.guard_kind == "area")
				for(var/area/candidate as anything in GLOB.areas)
					if(lowertext(candidate.name) != lowertext(condition.target_area_text))
						continue
					for(var/turf/tile as anything in candidate.get_turfs_from_all_zlevels())
						if(cyberpunk_turf_is_clear_for_city_spawn(tile))
							target = tile
							break
					break
			else if(condition.guard_kind != "cargo" || condition.protected_ref)
				target = condition.find_protected_target()
			task = CP_AI_TASK_WORK
	if(!task || !target || !get_turf(target))
		return FALSE
	if(claim && !accept_for_organization(npc))
		return FALSE
	if(status != CYBERPUNK_CONTRACT_ACCEPTED)
		return FALSE
	controller.cyberpunk_staff_activity("contract", "Заявка принята. Иду выполнять.")
	controller.cyberpunk_assign_city_task(task, source, target, cargo, id, max(1 SECONDS, due_time - world.time))
	controller.set_blackboard_key(BB_CP_CITY_TASK_FINISH_AT, due_time)
	return TRUE


/datum/cyberpunk_contract/proc/can_refuse(mob/living/user)
	return assigned_contractor_key && status == CYBERPUNK_CONTRACT_OFFERED && user_character_key(user) == assigned_contractor_key


/datum/cyberpunk_contract/proc/refuse_offer(mob/living/user)
	if(!can_refuse(user))
		return FALSE
	add_history("[user.real_name || user.name] refused assigned offer")
	assigned_contractor_name = null
	assigned_contractor_key = null
	status = CYBERPUNK_CONTRACT_CREATED
	return TRUE


/datum/cyberpunk_contract/proc/notify_assigned_contractor()
	var/mob/living/target = SSeconomy.find_cyberpunk_contract_person(assigned_contractor_name)
	if(!target)
		return FALSE
	to_chat(target, span_notice("You received contract offer #[id]: [title]."))
	var/datum/cyberpunk_contract_offer_verb_ui/interface = new(id)
	interface.ui_interact(target)
	return TRUE


/datum/cyberpunk_contract/proc/matches_target(atom/target)
	if(!target)
		return FALSE
	if(!target_text)
		return TRUE
	var/normalized_target = lowertext(target_text)
	return findtext(lowertext(target.name), normalized_target) || findtext(lowertext("[target.type]"), normalized_target)


/datum/cyberpunk_contract/proc/setup_default_condition(list/params)
	if(LAZYLEN(completion_conditions))
		return
	var/datum/cyberpunk_contract_condition/condition
	switch(contract_type)
		if(CYBERPUNK_CONTRACT_DELIVERY)
			condition = new /datum/cyberpunk_contract_condition/delivery
		if(CYBERPUNK_CONTRACT_MINING)
			condition = new /datum/cyberpunk_contract_condition/mining
		if(CYBERPUNK_CONTRACT_REPAIR)
			condition = new /datum/cyberpunk_contract_condition/repair
		if(CYBERPUNK_CONTRACT_BUILD)
			condition = new /datum/cyberpunk_contract_condition/build
		if(CYBERPUNK_CONTRACT_SABOTAGE)
			condition = new /datum/cyberpunk_contract_condition/sabotage
		if(CYBERPUNK_CONTRACT_ELIMINATION)
			condition = new /datum/cyberpunk_contract_condition/elimination
		if(CYBERPUNK_CONTRACT_GUARD)
			condition = new /datum/cyberpunk_contract_condition/guard
		if(CYBERPUNK_CONTRACT_DUNGEON)
			condition = new /datum/cyberpunk_contract_condition/dungeon
	if(!condition)
		return
	condition.configure_from_contract(src, params)
	completion_conditions += condition


/datum/cyberpunk_contract/proc/get_conditions_ui_data()
	var/list/conditions = list()
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		conditions += list(condition.to_ui_data())
	return conditions


/datum/cyberpunk_contract/proc/get_failure_conditions_ui_data()
	var/list/conditions = list()
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		conditions += list(condition.to_failure_ui_data(src))
	return conditions


/datum/cyberpunk_contract/proc/try_record_atom_condition(condition_id, mob/living/user, atom/target)
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		if(condition.id != condition_id)
			continue
		if(condition.record_atom(src, user, target))
			delivered_amount = max(delivered_amount, condition.delivered_amount)
			return TRUE
	return FALSE


/datum/cyberpunk_contract/proc/record_organization_job_result(mob/living/actor, succeeded, reason)
	if(!can_act_as_contractor(actor))
		return FALSE
	if(!succeeded)
		return fail("Маршрут или работа сорваны: [reason]")
	return check_nearby_target(actor)

/datum/cyberpunk_contract/proc/is_organization_pending(mob/living/actor)
	return can_act_as_contractor(actor) && world.time < due_time && (contract_type == CYBERPUNK_CONTRACT_GUARD || delivered_amount < required_amount)

/datum/cyberpunk_contract/proc/is_organization_resource_job()
	return organization_contractor && contract_type == CYBERPUNK_CONTRACT_MINING

/datum/cyberpunk_contract/proc/collect_organization_resource(mob/living/actor, atom/target)
	var/obj/item/stack/ore/batch = target
	if(!can_act_as_contractor(actor) || !istype(batch) || !isturf(batch.loc) || !actor.Adjacent(batch) || !batch.IsReachableBy(actor))
		return FALSE
	return record_organization_resource(actor, batch)

/datum/cyberpunk_contract/proc/record_organization_resource(mob/living/actor, obj/item/item, atom/turn_in_at)
	return try_record_item_condition(CYBERPUNK_CONTRACT_MINING, actor, item, turn_in_at)

/datum/cyberpunk_contract/proc/record_organization_delivery(mob/living/actor, obj/item/item)
	return can_act_as_contractor(actor) && try_record_item_condition(CYBERPUNK_CONTRACT_DELIVERY, actor, item)

/datum/cyberpunk_contract/proc/try_record_item_condition(condition_id, mob/living/user, obj/item/item, atom/turn_in_at)
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		if(condition.id != condition_id)
			continue
		if(condition.record_item(src, user, item, turn_in_at))
			delivered_amount = max(delivered_amount, condition.delivered_amount)
			return TRUE
	return FALSE


/datum/cyberpunk_contract/proc/accept(mob/living/user)
	if(!can_accept(user))
		return FALSE
	var/datum/bank_account/account = user.get_bank_account()
	if(!account)
		return FALSE
	if(deposit > 0 && !account.adjust_money(-deposit, "Contract deposit: [title]"))
		return FALSE
	contractor_ckey = user.ckey
	contractor_passport = user.mind?.city_passport
	contractor_name = user.real_name || user.name
	contractor_character_key = SSeconomy.get_cyberpunk_contract_participant_key(user, account)
	contractor_account_id = account.account_id
	escrow_deposit = deposit
	status = CYBERPUNK_CONTRACT_ACCEPTED
	accepted_at = world.time
	if(source_corporation)
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(source_corporation)
		contract_visit_key = corporation?.get_employee_key(user)
		if(contract_visit_key)
			corporation.update_contract_visit(contract_visit_key, "[id]", due_time + 5 MINUTES)
	add_history("accepted by [contractor_name]; deposit [deposit][MONEY_SYMBOL]")
	user.remember_cyberpunk_contract(src)
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		condition.on_accept(src, user)
	SSeconomy.adjust_cyberpunk_contract_stat(contractor_character_key, "accepted")
	return TRUE


/datum/cyberpunk_contract/proc/cancel(mob/living/user)
	if(!can_manage(user) || !(status in list(CYBERPUNK_CONTRACT_CREATED, CYBERPUNK_CONTRACT_OFFERED, CYBERPUNK_CONTRACT_ACCEPTED)))
		return FALSE
	var/datum/bank_account/creator_account = get_creator_account()
	var/datum/bank_account/contractor_account = get_contractor_account()
	if(escrow_payment > 0)
		creator_account?.adjust_money(escrow_payment, "Contract cancelled: [title]")
		escrow_payment = 0
	if(escrow_deposit > 0)
		contractor_account?.adjust_money(escrow_deposit, "Contract deposit returned: [title]")
		escrow_deposit = 0
	if(status == CYBERPUNK_CONTRACT_ACCEPTED && penalty > 0)
		charge_penalty(creator_account, contractor_account, "Contract cancellation penalty: [title]")
		apply_legal_breach(creator_name, "Contract cancellation breach", "Cancelled accepted legal contract #[id]: [title].", penalty)
	status = CYBERPUNK_CONTRACT_CANCELLED
	finish_corporate_visit()
	add_history("cancelled by [user.real_name || user.name]")
	clear_delivery_tracking()
	SSeconomy.adjust_cyberpunk_contract_stat(creator_character_key, "cancelled")
	return TRUE


/datum/cyberpunk_contract/proc/fail(reason = "failure", partial_payout_multiplier = 0)
	if(!(status in list(CYBERPUNK_CONTRACT_CREATED, CYBERPUNK_CONTRACT_OFFERED, CYBERPUNK_CONTRACT_ACCEPTED)))
		return FALSE
	var/datum/bank_account/creator_account = get_creator_account()
	var/datum/bank_account/contractor_account = get_contractor_account()
	if(partial_payout_multiplier > 0 && escrow_payment > 0 && contractor_account)
		var/partial_payout = clamp(round(escrow_payment * partial_payout_multiplier), 0, escrow_payment)
		if(partial_payout > 0)
			var/credited = contractor_account.adjust_money(partial_payout, "Partial contract payout #[id]: [title]")
			if(credited && (source_corporation || !creator_ckey))
				contractor_passport?.earn(partial_payout)
			escrow_payment -= partial_payout
			add_history("partial payout [partial_payout][MONEY_SYMBOL] issued before failure")
	if(escrow_payment > 0)
		creator_account?.adjust_money(escrow_payment, "Contract failed: [title]")
		escrow_payment = 0
	if(escrow_deposit > 0)
		creator_account?.adjust_money(escrow_deposit, "Contract failed deposit: [title]")
		escrow_deposit = 0
	if(status == CYBERPUNK_CONTRACT_ACCEPTED && penalty > 0)
		charge_penalty(contractor_account, creator_account, "Contract failure penalty: [title]")
		apply_legal_breach(contractor_name, "Contract failure breach", "Failed legal contract #[id]: [title]. Reason: [reason].", penalty)
	status = CYBERPUNK_CONTRACT_FAILED
	finish_corporate_visit()
	add_history("failed: [reason]")
	clear_delivery_tracking()
	SSeconomy.adjust_cyberpunk_contract_stat(contractor_character_key, "failed")
	contractor_passport?.record_contract(contract_type, FALSE)
	return TRUE


/datum/cyberpunk_contract/proc/complete(reason = "completion")
	if(status != CYBERPUNK_CONTRACT_ACCEPTED)
		return FALSE
	var/datum/bank_account/contractor_account = get_contractor_account()
	if(!contractor_account)
		return FALSE
	var/payout = escrow_payment
	if(legal)
		var/tax = round(payout * CYBERPUNK_CONTRACT_TAX_RATE)
		if(tax > 0)
			SSeconomy.get_dep_account(ACCOUNT_CIV)?.adjust_money(tax, "Contract tax: [title]")
			tax_paid += tax
			payout -= tax
	var/payout_reason = legal ? "Legal contract payout #[id]: [title]; tax [tax_paid][MONEY_SYMBOL]" : "Off-ledger contract payout #[id]: [title]; no tax"
	var/credited = contractor_account.adjust_money(payout, payout_reason)
	log_econ("Contract #[id] [legal ? "legal" : "off-ledger"] payout [payout][MONEY_NAME] to [contractor_account.account_holder]; tax [tax_paid][MONEY_NAME].")
	escrow_payment = 0
	if(escrow_deposit > 0)
		contractor_account.adjust_money(escrow_deposit, "Contract deposit returned: [title]")
		escrow_deposit = 0
	status = CYBERPUNK_CONTRACT_COMPLETED
	finish_corporate_visit()
	add_history("completed: [reason]")
	if(source_corporation)
		var/data_type = contract_type == CYBERPUNK_CONTRACT_DELIVERY ? "market" : contract_type
		SScyberpunk_corporations.record_cyberpunk_corporate_activity(source_corporation, data_type, max(1, round(payment / 100)), max(1, round(payment * 0.02)), "contract completed #[id]")
	clear_delivery_tracking()
	SSeconomy.adjust_cyberpunk_contract_stat(contractor_character_key, "completed")
	if(credited && (source_corporation || !creator_ckey))
		contractor_passport?.earn(payout)
	contractor_passport?.record_contract(contract_type, TRUE)
	return TRUE


/datum/cyberpunk_contract/proc/timeout_check()
	if(status in list(CYBERPUNK_CONTRACT_CREATED, CYBERPUNK_CONTRACT_OFFERED, CYBERPUNK_CONTRACT_ACCEPTED))
		for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
			if(condition.on_timeout(src))
				return
		fail("deadline expired")


/datum/cyberpunk_contract/proc/find_creator_mob()
	for(var/mob/living/person as anything in GLOB.mob_living_list)
		if(is_personal_creator(person))
			return person
	return null


/datum/cyberpunk_contract/proc/check_nearby_target(mob/living/user)
	if(!can_act_as_contractor(user))
		return FALSE
	for(var/datum/cyberpunk_contract_condition/condition as anything in completion_conditions)
		if(condition.check_nearby(src, user))
			delivered_amount = max(delivered_amount, condition.delivered_amount)
			return TRUE
	if(LAZYLEN(completion_conditions))
		return FALSE
	switch(contract_type)
		if(CYBERPUNK_CONTRACT_REPAIR)
			return check_nearby_repair_target(user)
		if(CYBERPUNK_CONTRACT_SABOTAGE)
			return check_nearby_sabotage_target(user)
		if(CYBERPUNK_CONTRACT_BUILD)
			return check_nearby_build_target(user)
		if(CYBERPUNK_CONTRACT_ELIMINATION)
			return check_nearby_elimination_target(user)
		if(CYBERPUNK_CONTRACT_GUARD)
			return check_guard_status(user)
	return FALSE


/datum/cyberpunk_contract/proc/to_ui_data(mob/living/user, include_history = FALSE)
	var/list/stats = contractor_character_key ? SSeconomy.get_cyberpunk_contract_stats(contractor_character_key) : null
	var/route = recipient_corporation && (recipient_subsidiary ? "[recipient_corporation]:[recipient_subsidiary]" : recipient_corporation)
	var/list/recipient = SSeconomy.get_cyberpunk_contract_recipient(route)
	return list(
		"id" = id,
		"title" = title,
		"description" = description,
		"type" = contract_type,
		"target" = target_text,
		"status" = status,
		"creator" = creator_name,
		"creatorBusinessId" = creator_business_id,
		"contractor" = contractor_name,
		"assignedContractor" = assigned_contractor_name,
		"corporation" = source_corporation,
		"recipient" = route ? recipient?["name"] : null,
		"recipientRoute" = route,
		"recipientCorporation" = recipient_corporation,
		"canRoute" = can_route(user),
		"payment" = payment,
		"deposit" = deposit,
		"penalty" = penalty,
		"penaltyOutstanding" = penalty_outstanding,
		"legal" = legal,
		"public" = public_contract,
		"taxPaid" = tax_paid,
		"creatorConfirmRequired" = creator_confirm_required,
		"directAccessCode" = can_manage(user) ? direct_access_code : null,
		"requiredAmount" = required_amount,
		"deliveredAmount" = delivered_amount,
		"requiredPercent" = required_percent,
		"conditions" = get_conditions_ui_data(),
		"failureConditions" = get_failure_conditions_ui_data(),
		"evidenceDisclosed" = evidence_disclosed,
		"evidenceSummary" = evidence_summary,
		"deadline" = due_time > world.time ? DisplayTimeText(due_time - world.time) : "expired",
		"canAccept" = can_accept(user),
		"canRefuse" = can_refuse(user),
		"canManage" = can_manage(user),
		"canConfirm" = can_confirm_completion(user),
		"canCollectResources" = can_collect_submitted_resources(user),
		"canAct" = can_act_as_contractor(user),
		"contractorStats" = stats,
		"history" = include_history ? history : null,
	)
//CYBERPUNK BUILD - rebuild and delete before release


/datum/cyberpunk_contract/proc/finish_corporate_visit()
	if(!contract_visit_key)
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(source_corporation)
	corporation?.update_contract_visit(contract_visit_key, "[id]", world.time + 5 MINUTES)
	contract_visit_key = null

/// A city case follows one physical body through one death. The passport
/// opens it, so map corpses, preview dolls and NPCs never generate contracts.
#define CP13_MORGUE_PICKUP_FEE 300
#define CP13_MORGUE_REVIVAL_FEE 300
#define CP13_MORGUE_CLAIM_WINDOW (10 MINUTES)
#define CP13_MORGUE_JOB_DURATION (10 MINUTES)

/mob/living/carbon/human
	var/datum/cp13_morgue_case/cp13_recovery

/mob/living/carbon/human/proc/cp13_open_morgue_case(datum/weakref/shift_account)
	if(stat != DEAD || !get_turf(src) || istype(src, /mob/living/carbon/human/cyberpunk_npc))
		return
	if(QDELETED(cp13_recovery))
		cp13_recovery = new(src)
		if(shift_account)
			cp13_recovery.patient_bank = shift_account
	return cp13_recovery

/// The revive signal itself has no actor and fires for failed attempts too.
/// Bind only the operator of an actual medical procedure for this call.
/proc/cp13_medical_revive(mob/living/patient, mob/living/operator)
	var/mob/living/carbon/human/person = patient
	var/datum/cp13_morgue_case/recovery = istype(person) ? person.cp13_recovery : null
	if(!recovery)
		return patient.revive()
	recovery.medic = operator
	. = patient.revive()
	if(!QDELETED(recovery))
		recovery.medic = null

/proc/cp13_morgue_delivered(mob/living/carbon/human/body, mob/living/deliverer)
	if(!istype(body) || body.stat != DEAD || !istype(get_area(body), /area/cyberpunk/city/morgue))
		return FALSE
	return body.cp13_recovery?.receive_body(deliverer)

/datum/cp13_morgue_case
	var/datum/weakref/body_ref
	var/datum/weakref/patient_bank
	var/datum/cyberpunk_contract/morgue/job
	var/datum/cp13_morgue_flight/flight
	var/mob/living/medic
	var/died_at
	var/publish_at
	var/dispatch_at
	var/received = FALSE
	var/wakeup

/datum/cp13_morgue_case/New(mob/living/carbon/human/body)
	. = ..()
	body_ref = WEAKREF(body)
	// Never charge an ID looted from somebody else or placed on the cadaver.
	patient_bank = body.mind?.cyberpunk_personal_bank_account
	died_at = world.time
	RegisterSignal(body, COMSIG_QDELETING, PROC_REF(body_removed))
	RegisterSignal(body, COMSIG_LIVING_REVIVE, PROC_REF(on_revival))
	schedule(died_at + 5 MINUTES)

/datum/cp13_morgue_case/Destroy()
	if(wakeup)
		deltimer(wakeup)
		wakeup = null
	var/mob/living/carbon/human/body = body_ref?.resolve()
	if(body?.cp13_recovery == src)
		body.cp13_recovery = null
	job?.withdraw("Заявка закрыта.")
	job = null
	QDEL_NULL(flight)
	medic = null
	return ..()

/datum/cp13_morgue_case/proc/body_removed()
	SIGNAL_HANDLER
	qdel(src)

/datum/cp13_morgue_case/proc/on_revival(mob/living/carbon/human/body)
	SIGNAL_HANDLER
	if(body.stat == DEAD)
		return
	if(received && medic && job?.can_act_as_contractor(medic))
		job.settle(medic)
	qdel(src)

/datum/cp13_morgue_case/proc/schedule(at_time)
	if(wakeup)
		deltimer(wakeup)
	wakeup = addtimer(CALLBACK(src, PROC_REF(wake)), max(1, at_time - world.time), TIMER_STOPPABLE)

/datum/cp13_morgue_case/proc/wake()
	wakeup = null
	advance()

/// Crimson dispatch has priority. If the private service never reached
/// the body, rescue remains available after its deadline and drone flight.
/datum/cp13_morgue_case/proc/insurance_call()
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	for(var/key in company?.cy_crimson_calls)
		var/datum/cy_crimson_call/ticket = company.cy_crimson_calls[key]
		if(ticket?.patient_ref == body_ref)
			return ticket
	return null

/datum/cp13_morgue_case/proc/advance()
	var/mob/living/carbon/human/body = body_ref.resolve()
	if(!body || body.stat != DEAD)
		qdel(src)
		return
	if(job?.status == CYBERPUNK_CONTRACT_ACCEPTED)
		if(world.time < job.due_time)
			schedule(job.due_time)
			return
		job.fail("Истекли 10 минут на выполнение заказа.")
		return
	if(received)
		if(!job && patient_bank?.resolve())
			publish(body, TRUE)
		return
	var/turf/site = get_turf(body)
	if(!site)
		schedule(world.time + 30 SECONDS)
		return
	if(site == cp13_morgue_intake())
		cp13_morgue_store(body)
		if(!received)
			schedule(world.time + 5 SECONDS)
		return
	// Make the city check once at minute five. Moving across the border
	// afterwards cannot restart either the public or the accepted timer.
	if(world.time < died_at + 5 MINUTES)
		schedule(died_at + 5 MINUTES)
		return
	if(!publish_at)
		publish_at = died_at + (cyb_staff_dispatch_city_turf(site) ? 10 MINUTES : 5 MINUTES)
	if(world.time < publish_at)
		schedule(publish_at)
		return
	var/datum/cy_crimson_call/ticket = insurance_call()
	if(ticket?.delivered)
		qdel(src)
		return
	if(ticket && (!ticket.due || world.time < ticket.due || ticket.drone_ref?.resolve()))
		schedule(world.time + 10 SECONDS)
		return
	if(istype(get_area(site), /area/cyberpunk/city/morgue))
		job?.withdraw("Тело уже на территории морга.")
		job = null
		schedule(world.time + 15 SECONDS)
		return
	if(!dispatch_at)
		dispatch_at = world.time + CP13_MORGUE_CLAIM_WINDOW
	if(world.time < dispatch_at)
		if(!job)
			publish(body, FALSE)
		schedule(dispatch_at)
		return
	job?.withdraw("Передано экипажу АВИ.")
	job = null
	if(QDELETED(flight))
		flight = new(body)
		if(!flight.start())
			QDEL_NULL(flight)
	// Retry a lost flight or a temporarily blocked pad, never duplicate one.
	if(!QDELETED(src) && !received)
		schedule(world.time + 30 SECONDS)

/datum/cp13_morgue_case/proc/publish(mob/living/carbon/human/body, revival)
	var/datum/cyberpunk_contract/morgue/order = new
	job = order
	order.recovery = src
	order.id = SSeconomy.next_cyberpunk_contract_id++
	order.created_at = world.time
	order.creator_name = "Распределительный центр · городской морг"
	order.title = "[revival ? "Реанимация" : "Доставка в морг"] · [body.real_name]"
	order.contract_type = revival ? CYBERPUNK_CONTRACT_MORGUE_REVIVAL : CYBERPUNK_CONTRACT_MORGUE_TRANSPORT
	order.payment = revival ? CP13_MORGUE_REVIVAL_FEE : CP13_MORGUE_PICKUP_FEE
	order.due_time = revival ? 0 : dispatch_at
	order.target_text = "[body.real_name]"
	if(revival)
		order.description = "Возьмите заказ и лично оживите пациента операцией или дефибриллятором за 10 минут. Оплата со счёта пациента, недостающая сумма записывается в долг."
	else
		order.description = "Доставьте тело на площадку приёмки городского морга между Кримсон Тим и Старлайт. Перетащите его сами или в мешке. Город оплачивает подтверждённую доставку. После принятия есть 10 минут."
	order.add_history("Заказ зарегистрирован городским моргом.")
	SSeconomy.cyberpunk_contracts["[order.id]"] = order

/datum/cp13_morgue_case/proc/receive_body(mob/living/deliverer)
	if(received)
		return FALSE
	received = TRUE
	if(wakeup)
		deltimer(wakeup)
		wakeup = null
	if(job)
		if(!deliverer || !job.settle(deliverer))
			job.withdraw("Тело доставлено другим лицом.")
		job = null
	// The flight owns its crew's return and may still be unloading here.
	flight = null
	advance()
	return TRUE

/// A public job with no manual completion, routing, item or creator approval.
/// Only the physical intake and medical hooks can authorize settlement.
/datum/cyberpunk_contract/morgue
	var/datum/cp13_morgue_case/recovery
	var/datum/weakref/worker_ref
	var/settling = FALSE

/datum/cyberpunk_contract/morgue/can_accept(mob/living/user)
	if(!..() || !ishuman(user) || user.stat == DEAD || istype(user, /mob/living/carbon/human/cyberpunk_npc))
		return FALSE
	if(QDELETED(recovery) || recovery.job != src || (due_time && world.time >= due_time) || !user.get_bank_account())
		return FALSE
	var/mob/living/body = recovery.body_ref.resolve()
	return body?.stat == DEAD && body != user && user.get_bank_account() != recovery.patient_bank?.resolve()

/datum/cyberpunk_contract/morgue/accept(mob/living/user)
	if(!..())
		return FALSE
	worker_ref = WEAKREF(user)
	due_time = world.time + CP13_MORGUE_JOB_DURATION
	recovery.schedule(due_time)
	return TRUE

/datum/cyberpunk_contract/morgue/is_contractor(mob/living/user)
	return user && worker_ref?.resolve() == user

/datum/cyberpunk_contract/morgue/to_ui_data(mob/living/user, include_history = FALSE)
	. = ..()
	if(!due_time)
		.["deadline"] = "10 мин. после принятия"
	var/mob/living/body = recovery?.body_ref?.resolve()
	var/turf/site = get_turf(body)
	if(!site)
		return
	var/datum/cyberpunk_dungeon_instance/dungeon = cp13_morgue_dungeon_at(site)
	var/turf/entrance = get_turf(dungeon?.entry_ref?.resolve())
	var/list/location = cyberpunk_overmap_location(entrance || site)
	.["target"] = "[target_text] · [entrance ? "вход в подземелье · " : ""][location["label"]] · [location["x"]], [location["y"]]"

/datum/cyberpunk_contract/morgue/proc/withdraw(reason)
	if(status != CYBERPUNK_CONTRACT_CREATED && status != CYBERPUNK_CONTRACT_ACCEPTED)
		return
	if(status == CYBERPUNK_CONTRACT_ACCEPTED)
		SSeconomy.adjust_cyberpunk_contract_stat(contractor_character_key, "cancelled")
	status = CYBERPUNK_CONTRACT_CANCELLED
	recovery = null
	add_history(reason)

/datum/cyberpunk_contract/morgue/fail(reason, partial_payout_multiplier = 0)
	if(settling || status != CYBERPUNK_CONTRACT_ACCEPTED || !..(reason, 0))
		return FALSE
	var/datum/cp13_morgue_case/current = recovery
	recovery = null
	if(current?.job == src)
		current.job = null
		current.advance()
	return TRUE

/datum/cyberpunk_contract/morgue/complete(reason)
	if(!settling)
		return FALSE
	return ..()

/datum/cyberpunk_contract/morgue/proc/settle(mob/living/actor)
	if(settling || !can_act_as_contractor(actor) || world.time >= due_time || !get_contractor_account())
		return FALSE
	var/revival = contract_type == CYBERPUNK_CONTRACT_MORGUE_REVIVAL
	var/datum/bank_account/payer = revival ? recovery.patient_bank?.resolve() : SSeconomy.get_dep_account(ACCOUNT_CIV)
	if(!payer || payer == get_contractor_account())
		return FALSE
	settling = TRUE
	var/reason = "[title] · №[id]"
	// Use the same shortfall/debt collection as Crimson compensation.
	// Only a confirmed service is billed. A bank outage queues the credit.
	var/paid = clamp(payer.account_balance, 0, payment)
	if(paid && !payer.adjust_money(-paid, reason))
		paid = 0
	if(paid < payment)
		var/debt = payment - paid
		payer.account_debt += debt
		payer.add_log_to_history(-debt, "[reason] · долг")
		add_history("В долг [debt] кр.")
	escrow_payment = payment
	delivered_amount = 1
	. = complete(revival ? "Пациент реанимирован." : "Тело принято моргом.")
	recovery = null
	settling = FALSE

#undef CP13_MORGUE_PICKUP_FEE
#undef CP13_MORGUE_REVIVAL_FEE
#undef CP13_MORGUE_CLAIM_WINDOW
#undef CP13_MORGUE_JOB_DURATION
