//CYBERPUNK BUILD - rebuild and delete before release

/datum/cyberpunk_contract_condition/mining
	parent_type = /datum/cyberpunk_contract_condition/dropoff
	id = CYBERPUNK_CONTRACT_MINING
	name = "Resource turn-in"
	destination_kind = "anywhere"


/datum/cyberpunk_contract_condition/mining/to_failure_ui_data(datum/cyberpunk_contract/contract)
	return list(
		"id" = "mining_failure",
		"name" = "Resources not submitted",
		"description" = "Fails if the required resource amount, quality, and rarity are not submitted before the deadline.",
	)


/datum/cyberpunk_contract_condition/mining/record_item(datum/cyberpunk_contract/contract, mob/living/user, obj/item/item, atom/turn_in_at)
	if(!contract || !user || !item)
		return FALSE
	if(contract.status != CYBERPUNK_CONTRACT_ACCEPTED || !contract.can_act_as_contractor(user) || !matches_type(item) || (!target_type && !matches_target_text(item)))
		return FALSE
	if(!item_meets_requirements(item) || !at_turn_in_point(contract, turn_in_at || item, user))
		return FALSE
	var/submitted_name = item.name
	var/submitted_quality = get_item_quality(item)
	var/submitted_rarity = get_item_rarity(item)
	var/amount = min(get_item_amount(item), required_amount - delivered_amount)
	if(!contract.store_submitted_resource(user, item, amount))
		return FALSE
	delivered_amount += amount
	contract.delivered_amount = delivered_amount
	contract.add_history("[user.real_name || user.name] submitted [amount]x [submitted_name] (quality [submitted_quality], rarity [submitted_rarity])")
	if(delivered_amount >= required_amount && !contract.creator_confirm_required)
		contract.complete_with_resource_delivery("submitted required resources")
	return TRUE

/datum/cyberpunk_contract/proc/complete_with_resource_delivery(reason)
	if(!complete(reason))
		return FALSE
	if(LAZYLEN(submitted_resources))
		var/datum/cyberpunk_contract_condition/mining/mining = locate() in completion_conditions
		if(mining?.destination_kind in list("creator", "recipient"))
			var/mob/living/recipient = mining.get_person_recipient(src)
			if(recipient && recipient.stat != DEAD && isturf(recipient.loc))
				give_submitted_resources(recipient)
	return TRUE

/datum/cyberpunk_contract_condition/mining/get_person_recipient(datum/cyberpunk_contract/contract, mob/living/holder)
	if(destination_kind == "creator" && orderer_ref)
		return orderer_ref.resolve()
	return ..()

/datum/cyberpunk_contract_condition/mining/proc/at_turn_in_point(datum/cyberpunk_contract/contract, atom/position, mob/living/user)
	if(destination_kind in list("creator", "recipient"))
		var/mob/living/recipient = get_person_recipient(contract, user)
		var/turf/submission_turf = get_turf(position)
		return recipient && recipient != user && recipient.stat != DEAD && isturf(recipient.loc) && user.Adjacent(recipient) && recipient.Adjacent(submission_turf)
	if(destination_kind == "terminal")
		var/obj/machinery/vending/terminal = position
		if(istype(terminal))
			return user.Adjacent(terminal) && terminal.is_operational && terminal.has_contract_terminal_module() && terminal_matches(terminal)
		for(var/obj/machinery/vending/nearby in view(1, get_turf(position)))
			if(user.Adjacent(nearby) && nearby.is_operational && nearby.has_contract_terminal_module() && terminal_matches(nearby))
				return TRUE
		return FALSE
	return item_at_destination(contract, position, user)


/datum/cyberpunk_contract/proc/store_submitted_resource(mob/living/user, obj/item/item, amount)
	if(amount <= 0 || QDELETED(item) || (item.item_flags & (ABSTRACT | DROPDEL)) || HAS_TRAIT(item, TRAIT_NODROP))
		return FALSE
	if(item.cyberpunk_contract_id && item.cyberpunk_contract_id != id)
		return FALSE
	var/held = item.loc == user
	if(!held && !(organization_contractor && isturf(item.loc)))
		return FALSE

	var/obj/item/submission = item
	var/obj/item/stack/stack = item
	if(istype(stack) && stack.amount > amount)
		submission = stack.split_stack(amount)
		if(!submission)
			return FALSE
		submission.cyberpunk_quality = stack.cyberpunk_quality
		submission.cyberpunk_rarity = stack.cyberpunk_rarity
	else if(held)
		if(!user.transferItemToLoc(item, null, animated = FALSE) || QDELETED(item))
			return FALSE
	else
		item.moveToNullspace()
	submission.cyberpunk_contract_id = null
	LAZYADD(submitted_resources, submission)
	return TRUE


/datum/cyberpunk_contract/proc/can_collect_submitted_resources(mob/living/user)
	if(!user || !LAZYLEN(submitted_resources))
		return FALSE
	if(status == CYBERPUNK_CONTRACT_COMPLETED)
		return can_manage(user)
	if(status == CYBERPUNK_CONTRACT_CANCELLED || status == CYBERPUNK_CONTRACT_FAILED)
		if(organization_contractor)
			var/datum/cyberpunk_corporation/organization = SScyberpunk_corporations.get_cyberpunk_corporation(recipient_corporation)
			return organization?.can_manage(user)
		return is_contractor(user)
	return FALSE


/datum/cyberpunk_contract/proc/collect_submitted_resources(mob/living/user)
	if(!can_collect_submitted_resources(user) || !get_turf(user))
		return FALSE
	return give_submitted_resources(user)

/datum/cyberpunk_contract/proc/give_submitted_resources(mob/living/recipient)
	var/list/obj/item/resources = submitted_resources
	submitted_resources = null
	for(var/obj/item/item as anything in resources)
		if(!QDELETED(item))
			recipient.put_in_hands(item, merge_stacks = FALSE)
	add_history("[recipient.real_name || recipient.name] collected submitted resources")
	to_chat(recipient, span_notice("Вы получили предметы по запросу №[id]."))
	return TRUE
