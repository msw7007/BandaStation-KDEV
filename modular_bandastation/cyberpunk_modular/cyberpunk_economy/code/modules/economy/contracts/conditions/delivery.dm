//CYBERPUNK BUILD - rebuild and delete before release

/datum/cyberpunk_contract_condition/dropoff
	var/destination_kind = "creator"
	var/destination_text = ""
	var/datum/weakref/destination_ref
	var/datum/weakref/orderer_ref

/datum/cyberpunk_contract_condition/dropoff/configure_from_contract(datum/cyberpunk_contract/contract, list/params)
	. = ..()
	var/new_kind = params?["destination_kind"]
	if(new_kind in list("creator", "recipient", "terminal", "coordinates", "zone", "corporate_lobby"))
		destination_kind = new_kind
	destination_text = reject_bad_text(params?["destination"], max_length = 64, ascii_only = FALSE) || ""

/datum/cyberpunk_contract_condition/dropoff/to_ui_data()
	. = ..()
	.["destinationKind"] = destination_kind
	.["destination"] = destination_text

/datum/cyberpunk_contract_condition/delivery
	parent_type = /datum/cyberpunk_contract_condition/dropoff
	id = CYBERPUNK_CONTRACT_DELIVERY
	name = "Delivery"
	var/target_kind = "item"
	var/target_species
	var/target_role
	var/datum/weakref/person_contract_ref
	var/datum/weakref/person_deliverable_ref
	var/datum/weakref/person_contractor_ref
	var/datum/weakref/person_recipient_ref
	var/next_person_search = 0


/datum/cyberpunk_contract_condition/delivery/configure_from_contract(datum/cyberpunk_contract/contract, list/params)
	. = ..()
	if(params)
		var/new_target_kind = reject_bad_text(params["delivery_target_kind"], max_length = 32, ascii_only = TRUE)
		if(new_target_kind in list("item", "object", "mob", "machine", "cargo"))
			target_kind = new_target_kind
		if(target_kind == "mob")
			target_species = params["target_species"]
			target_role = params["target_role"]


/datum/cyberpunk_contract_condition/delivery/to_ui_data()
	. = ..()
	.["targetKind"] = target_kind


/datum/cyberpunk_contract_condition/delivery/to_failure_ui_data(datum/cyberpunk_contract/contract)
	return list(
		"id" = "delivery_failure",
		"name" = "Cargo lost or late",
		"description" = "Fails if the marked cargo is destroyed, deleted, or not delivered before the deadline.",
	)


/datum/cyberpunk_contract_condition/dropoff/proc/item_at_destination(datum/cyberpunk_contract/contract, atom/deliverable, mob/living/holder, mob/living/known_recipient)
	if(!contract || !deliverable)
		return FALSE
	if(destination_kind == "anywhere")
		return TRUE
	if(destination_kind == "zone")
		var/area/zone = destination_ref?.resolve()
		var/turf/position = get_turf(deliverable)
		return zone && position && get_area(position) == zone
	if(destination_kind == "corporate_lobby")
		var/area/cyberpunk/city/corporate/zone = get_area(deliverable)
		return istype(zone) && zone.cyberpunk_corporation_id == contract.source_corporation && zone.cyberpunk_corporate_clearance == CYBERPUNK_CORP_VISIT
	if(destination_kind == "coordinates")
		return matches_location(deliverable)
	if(destination_kind == "terminal")
		for(var/obj/machinery/vending/nearby in view(1, get_turf(deliverable)))
			if(nearby.is_operational && nearby.has_contract_terminal_module() && terminal_matches(nearby))
				return TRUE
		return FALSE
	var/mob/living/recipient = known_recipient || get_person_recipient(contract, holder)
	var/turf/recipient_turf = get_turf(recipient)
	var/turf/cargo_turf = get_turf(deliverable)
	return recipient_turf && cargo_turf && recipient_turf.z == cargo_turf.z && get_dist(recipient_turf, cargo_turf) <= 1


/datum/cyberpunk_contract_condition/dropoff/proc/get_ai_destination(datum/cyberpunk_contract/contract, obj/machinery/vending/source_terminal)
	if(destination_kind == "zone")
		var/area/zone = destination_ref?.resolve()
		for(var/turf/tile as anything in zone?.get_turfs_from_all_zlevels())
			if(cyberpunk_turf_is_clear_for_city_spawn(tile))
				return tile
		return null
	if(destination_kind == "corporate_lobby")
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(contract.source_corporation)
		return corporation?.get_contract_lobby()
	if(destination_kind == "coordinates")
		if(!target_x || !target_y || !target_z)
			return null
		return locate(target_x, target_y, target_z)
	if(destination_kind == "terminal")
		if(destination_ref)
			var/obj/machinery/vending/selected = destination_ref.resolve()
			return selected && selected != source_terminal && selected.has_contract_terminal_module() && selected.is_operational ? selected : null
		for(var/obj/machinery/vending/vendor as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/vending))
			if(!vendor.has_contract_terminal_module())
				continue
			if(source_terminal && vendor == source_terminal)
				continue
			if(terminal_matches(vendor))
				return vendor
		return null
	return contract ? get_person_recipient(contract) : null


/datum/cyberpunk_contract_condition/delivery/proc/matches_deliverable_item(datum/cyberpunk_contract/contract, mob/living/user, obj/item/item)
	if(!contract || contract.status != CYBERPUNK_CONTRACT_ACCEPTED || QDELETED(item) || (item.item_flags & ABSTRACT))
		return FALSE
	if(!(target_kind in list("item", "cargo")) || item.cyberpunk_contract_id != contract.id || !(item in contract.delivery_items))
		return FALSE
	return matches_type(item) && item_meets_requirements(item) && get_item_amount(item) >= required_amount

/datum/cyberpunk_contract_condition/delivery/record_item(datum/cyberpunk_contract/contract, mob/living/user, obj/item/item)
	if(target_kind == "object")
		if(!describe_deliverable(item))
			return FALSE
		return check_nearby(contract, user)
	if(!matches_deliverable_item(contract, user, item))
		return FALSE
	if(delivered_amount >= required_amount)
		return TRUE
	if(!item_at_destination(contract, item, user))
		return FALSE
	delivered_amount = max(delivered_amount, required_amount)
	contract.delivered_amount = max(contract.delivered_amount, delivered_amount)
	contract.add_history("[item.name] delivered to [destination_text || destination_kind]")
	if(!contract.creator_confirm_required)
		contract.complete("cargo delivered")
	return TRUE


/// Return the number of matching units this physical object represents.
/datum/cyberpunk_contract_condition/delivery/proc/describe_deliverable(obj/target)
	if(QDELETED(target) || !matches_type(target) || (!target_type && !matches_target_text(target)))
		return 0
	if(target_kind == "machine")
		return ismachinery(target)
	if(istype(target, /obj/structure))
		return 1
	var/obj/item/item = target
	if(!istype(item) || item.cyberpunk_contract_id || (item.item_flags & ABSTRACT) || (item.flags_1 & HOLOGRAM_1) || !item_meets_requirements(item))
		return 0
	return get_item_amount(item)

/datum/cyberpunk_contract_condition/delivery/check_nearby(datum/cyberpunk_contract/contract, mob/living/user)
	if(!contract?.can_act_as_contractor(user))
		return FALSE
	var/mob/living/recipient = get_person_recipient(contract, user)
	if(destination_kind in list("creator", "recipient") && !recipient)
		return FALSE
	if(target_kind == "mob")
		return check_person_nearby(contract, user, recipient)
	if(target_kind == "object" || target_kind == "machine")
		// Count the current delivery at the destination once. Moving or splitting a stack cannot duplicate it.
		var/at_recipient = recipient?.Adjacent(user)
		var/atom/scan_center = at_recipient ? recipient : user
		var/list/candidates = list()
		for(var/obj/target in view(1, scan_center))
			candidates += target
		candidates |= user.held_items
		if(at_recipient)
			candidates |= recipient.held_items
		var/amount = 0
		for(var/obj/target as anything in candidates)
			if(!target)
				continue
			var/units = describe_deliverable(target)
			if(units && item_at_destination(contract, target, user, recipient))
				amount += units
		var/previous_amount = delivered_amount
		delivered_amount = min(amount, required_amount)
		contract.delivered_amount = delivered_amount
		if(delivered_amount > previous_amount)
			contract.add_history("[delivered_amount]/[required_amount] delivered to [destination_text || destination_kind]")
		if(delivered_amount >= required_amount && !contract.creator_confirm_required)
			contract.complete("cargo delivered")
		return delivered_amount > 0 || previous_amount > 0
	for(var/obj/item/delivered_item in view(1, user))
		if(record_item(contract, user, delivered_item))
			return TRUE
	return FALSE

/datum/cyberpunk_contract_condition/dropoff/proc/get_person_recipient(datum/cyberpunk_contract/contract, mob/living/holder)
	if(destination_kind == "recipient")
		if(destination_ref)
			var/mob/living/carbon/human/cyberpunk_npc/npc = destination_ref.resolve()
			return npc && !npc.client && npc.stat != DEAD && isturf(npc.loc) ? npc : null
		return SSeconomy.find_cyberpunk_contract_person(destination_text)
	if(destination_kind == "creator")
		if(contract.creator_business_id)
			return orderer_ref?.resolve()
		return contract.is_personal_creator(holder) ? holder : contract.find_creator_mob()
	return null

/datum/cyberpunk_contract_condition/delivery/proc/check_person_nearby(datum/cyberpunk_contract/contract, mob/living/user, mob/living/recipient)
	if(target_species || target_role || target_type)
		for(var/mob/living/person in view(1, user))
			if(record_person_delivery(contract, person, user, recipient))
				return TRUE
		return FALSE
	var/mob/living/person = person_deliverable_ref?.resolve() || SSeconomy.find_cyberpunk_contract_person(target_text)
	return record_person_delivery(contract, person, user, recipient)

/datum/cyberpunk_contract_condition/delivery/proc/matches_delivery_person(mob/living/person)
	if(QDELETED(person) || person.stat == DEAD || !matches_type(person))
		return FALSE
	if(target_species)
		var/mob/living/carbon/human/humanoid = person
		return istype(humanoid) && humanoid.dna?.species?.id == target_species
	if(target_role == "bandit")
		return !!person.mind?.has_antag_datum(/datum/antagonist/cyberpunk/bandit)
	if(target_role)
		return person.mind?.assigned_role?.type == text2path(target_role)
	return TRUE


/datum/cyberpunk_contract_condition/delivery/on_accept(datum/cyberpunk_contract/contract, mob/living/user)
	if(target_kind != "mob")
		return
	person_contract_ref = WEAKREF(contract)
	person_contractor_ref = WEAKREF(user)
	START_PROCESSING(SSobj, src)

/datum/cyberpunk_contract_condition/delivery/Destroy()
	stop_person_delivery()
	return ..()

/datum/cyberpunk_contract_condition/delivery/proc/stop_person_delivery()
	STOP_PROCESSING(SSobj, src)
	person_contract_ref = null
	person_deliverable_ref = null
	person_contractor_ref = null
	person_recipient_ref = null

/datum/cyberpunk_contract_condition/delivery/process(seconds_per_tick)
	var/datum/cyberpunk_contract/contract = person_contract_ref?.resolve()
	if(!contract || contract.status != CYBERPUNK_CONTRACT_ACCEPTED || delivered_amount >= required_amount)
		stop_person_delivery()
		return PROCESS_KILL
	var/mob/living/person = person_deliverable_ref?.resolve()
	var/mob/living/contractor = person_contractor_ref?.resolve()
	var/mob/living/recipient = person_recipient_ref?.resolve()
	var/needs_recipient = destination_kind in list("creator", "recipient")
	var/use_category = target_species || target_role || target_type
	var/rescan = world.time >= next_person_search
	if(rescan && (use_category || !person || !contractor || (needs_recipient && !recipient)))
		next_person_search = world.time + 5 SECONDS
		if(!person && !use_category)
			person = SSeconomy.find_cyberpunk_contract_person(target_text)
			if(person)
				person_deliverable_ref = WEAKREF(person)
		if(!contractor)
			contractor = SSeconomy.find_cyberpunk_contract_person(contract.contractor_character_key)
			if(contractor)
				person_contractor_ref = WEAKREF(contractor)
		if(needs_recipient && !recipient)
			recipient = get_person_recipient(contract)
			if(recipient)
				person_recipient_ref = WEAKREF(recipient)
	if(contractor && (!needs_recipient || recipient))
		if(use_category)
			if(rescan)
				check_person_nearby(contract, contractor, recipient)
		else
			record_person_delivery(contract, person, contractor, recipient)

/datum/cyberpunk_contract_condition/delivery/proc/record_person_delivery(datum/cyberpunk_contract/contract, mob/living/person, mob/living/contractor, mob/living/recipient)
	if(!contractor || person == contractor || !contract.can_act_as_contractor(contractor) || !matches_delivery_person(person))
		return FALSE
	if(delivered_amount >= required_amount)
		return TRUE
	var/turf/person_turf = get_turf(person)
	var/turf/contractor_turf = get_turf(contractor)
	if(!person_turf || !contractor_turf || person_turf.z != contractor_turf.z || get_dist(person_turf, contractor_turf) > 1)
		return FALSE
	if(!item_at_destination(contract, person, contractor, recipient))
		return FALSE
	delivered_amount = max(delivered_amount, required_amount)
	contract.delivered_amount = max(contract.delivered_amount, delivered_amount)
	contract.add_history("[person.real_name || person.name] delivered to [destination_text || destination_kind]")
	stop_person_delivery()
	if(!contract.creator_confirm_required)
		contract.complete("person delivered")
	return TRUE


/datum/controller/subsystem/economy/proc/record_cyberpunk_contract_item_in_hands(mob/living/holder, obj/item/item)
	if(!holder || !item?.cyberpunk_contract_id)
		return FALSE
	var/datum/cyberpunk_contract/contract = get_cyberpunk_contract(item.cyberpunk_contract_id)
	return contract?.record_delivery_contact(item, holder)


/datum/cyberpunk_contract/proc/submit_held_item(mob/living/user)
	if(!can_act_as_contractor(user) || !(contract_type in list(CYBERPUNK_CONTRACT_DELIVERY, CYBERPUNK_CONTRACT_MINING)))
		return FALSE
	var/obj/item/held = user.get_active_held_item()
	if(!held)
		return FALSE
	if(contract_type == CYBERPUNK_CONTRACT_DELIVERY)
		if(try_record_item_condition(CYBERPUNK_CONTRACT_DELIVERY, user, held))
			return TRUE
		return record_delivery_contact(held, user)
	if(try_record_item_condition(CYBERPUNK_CONTRACT_MINING, user, held))
		return TRUE
	if(length(completion_conditions) || (target_text && !findtext(lowertext(held.name), lowertext(target_text)) && !findtext(lowertext("[held.type]"), lowertext(target_text))))
		return FALSE
	var/submitted_name = held.name
	var/amount = 1
	if(isstack(held))
		var/obj/item/stack/stack = held
		amount = stack.amount
	amount = min(amount, required_amount - delivered_amount)
	if(!store_submitted_resource(user, held, amount))
		return FALSE
	delivered_amount += amount
	add_history("[user.real_name || user.name] submitted [amount]x [submitted_name]")
	if(delivered_amount >= required_amount && !creator_confirm_required)
		return complete("submitted required cargo")
	return TRUE


/datum/cyberpunk_contract/proc/mark_held_item(mob/living/user)
	if(!can_act_as_contractor(user) || !(contract_type in list(CYBERPUNK_CONTRACT_DELIVERY, CYBERPUNK_CONTRACT_MINING, CYBERPUNK_CONTRACT_GUARD)))
		return FALSE
	var/obj/item/held = user.get_active_held_item()
	if(!held || (held.cyberpunk_contract_id && held.cyberpunk_contract_id != id))
		return FALSE
	if(contract_type == CYBERPUNK_CONTRACT_GUARD)
		for(var/datum/cyberpunk_contract_condition/guard/condition as anything in completion_conditions)
			if(condition.guard_kind == "cargo" && condition.protected_ref == REF(held))
				held.cyberpunk_contract_id = id
				return TRUE
		return FALSE
	if(contract_type == CYBERPUNK_CONTRACT_DELIVERY && !(held in delivery_items))
		return FALSE
	if(contract_type == CYBERPUNK_CONTRACT_MINING)
		var/valid_resource = FALSE
		for(var/datum/cyberpunk_contract_condition/mining/condition as anything in completion_conditions)
			if(condition.matches_target_text(held) && condition.matches_type(held) && condition.item_meets_requirements(held))
				valid_resource = TRUE
		if(!valid_resource)
			return FALSE
		return TRUE
	held.cyberpunk_contract_id = id
	add_history("[user.real_name || user.name] marked [held.name] as contract cargo")
	return TRUE


/datum/cyberpunk_contract/proc/track_delivery_item(obj/item/item)
	if(!item || !(contract_type in list(CYBERPUNK_CONTRACT_DELIVERY)))
		return
	if(!(item in delivery_items))
		delivery_items += item
		RegisterSignal(item, COMSIG_MOVABLE_MOVED, PROC_REF(on_delivery_item_moved))
		RegisterSignal(item, COMSIG_QDELETING, PROC_REF(on_delivery_item_deleted))
	var/mob/living/creator = find_creator_mob()
	if(creator && creator != tracked_creator)
		if(tracked_creator)
			UnregisterSignal(tracked_creator, COMSIG_MOVABLE_MOVED)
		tracked_creator = creator
		RegisterSignal(tracked_creator, COMSIG_MOVABLE_MOVED, PROC_REF(on_delivery_creator_moved))


/datum/cyberpunk_contract/proc/clear_delivery_tracking()
	for(var/obj/item/item as anything in delivery_items)
		UnregisterSignal(item, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
		if(item.cyberpunk_contract_id == id)
			item.cyberpunk_contract_id = 0
	delivery_items.Cut()
	for(var/datum/cyberpunk_contract_condition/delivery/delivery in completion_conditions)
		delivery.stop_person_delivery()
	for(var/datum/cyberpunk_contract_condition/guard/condition in completion_conditions)
		var/obj/item/guarded_item = locate(condition.protected_ref)
		if(istype(guarded_item) && guarded_item.cyberpunk_contract_id == id)
			guarded_item.cyberpunk_contract_id = 0
	if(tracked_creator)
		UnregisterSignal(tracked_creator, COMSIG_MOVABLE_MOVED)
		tracked_creator = null


/datum/cyberpunk_contract/proc/record_delivery_contact(obj/item/item, mob/living/holder)
	if(status != CYBERPUNK_CONTRACT_ACCEPTED || contract_type != CYBERPUNK_CONTRACT_DELIVERY || !item || item.cyberpunk_contract_id != id)
		return FALSE
	if(try_record_item_condition(CYBERPUNK_CONTRACT_DELIVERY, holder, item))
		return TRUE
	if(length(completion_conditions))
		return FALSE
	var/mob/living/creator = is_personal_creator(holder) ? holder : find_creator_mob()
	if(!creator)
		return FALSE
	var/turf/item_turf = get_turf(item)
	if(!(item in delivery_items) || creator.z != item_turf?.z || get_dist(get_turf(creator), item_turf) > 1)
		return FALSE
	delivered_amount = max(delivered_amount, required_amount)
	add_history("[item.name] reached creator [creator.real_name || creator.name]")
	if(!creator_confirm_required)
		return complete("cargo delivered to creator")
	return TRUE


/datum/cyberpunk_contract/proc/on_delivery_item_moved(obj/item/source, atom/old_loc, dir, forced, list/old_locs)
	SIGNAL_HANDLER
	record_delivery_contact(source)


/datum/cyberpunk_contract/proc/on_delivery_creator_moved(mob/living/source, atom/old_loc, dir, forced, list/old_locs)
	SIGNAL_HANDLER
	for(var/obj/item/item as anything in delivery_items)
		record_delivery_contact(item, source)


/datum/cyberpunk_contract/proc/on_delivery_item_deleted(obj/item/source)
	SIGNAL_HANDLER
	delivery_items -= source
	if(status == CYBERPUNK_CONTRACT_ACCEPTED)
		addtimer(CALLBACK(src, PROC_REF(fail), "marked cargo was destroyed or lost"), 0)
