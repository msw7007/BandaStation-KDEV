//CYBERPUNK BUILD - rebuild and delete before release

#define CYBERPUNK_CONTRACT_STATS_FILE "data/cyberpunk_contract_stats.json"

/datum/controller/subsystem/economy/proc/load_cyberpunk_contract_stats()
	if(!cyberpunk_contract_stats_database)
		cyberpunk_contract_stats_database = new(CYBERPUNK_CONTRACT_STATS_FILE)
	var/list/stored_stats = cyberpunk_contract_stats_database.get()
	if(islist(stored_stats))
		cyberpunk_contract_stats = stored_stats


/datum/controller/subsystem/economy/proc/save_cyberpunk_contract_stats(ckey)
	if(!cyberpunk_contract_stats_database)
		cyberpunk_contract_stats_database = new(CYBERPUNK_CONTRACT_STATS_FILE)
	ckey = normalize_cyberpunk_contract_name(ckey)
	if(!ckey)
		return
	cyberpunk_contract_stats_database.set_key(ckey, cyberpunk_contract_stats[ckey] || get_cyberpunk_contract_stats(ckey))


/datum/controller/subsystem/economy/proc/get_cyberpunk_contract(contract_id)
	return cyberpunk_contracts["[contract_id]"]


/datum/controller/subsystem/economy/proc/get_cyberpunk_contract_character_key(mob/living/person, datum/bank_account/account)
	return ckey(account?.account_holder || person?.real_name || person?.name)


/datum/controller/subsystem/economy/proc/get_cyberpunk_contract_participant_key(mob/living/person, datum/bank_account/account)
	var/name = account?.account_holder || person?.real_name || person?.name
	return normalize_cyberpunk_contract_name(name)


/datum/controller/subsystem/economy/proc/normalize_cyberpunk_contract_name(name)
	if(length(name) != length_char(name))
		return lowertext(trim(name))
	return ckey(name)


/datum/controller/subsystem/economy/proc/get_cyberpunk_contract_stats(ckey)
	ckey = normalize_cyberpunk_contract_name(ckey)
	if(!ckey)
		return list("created" = 0, "accepted" = 0, "completed" = 0, "failed" = 0, "cancelled" = 0, "open" = 0, "success_percent" = 0)
	if(!cyberpunk_contract_stats[ckey])
		cyberpunk_contract_stats[ckey] = list("created" = 0, "accepted" = 0, "completed" = 0, "failed" = 0, "cancelled" = 0)
	var/list/stats = cyberpunk_contract_stats[ckey]
	for(var/stat_key in list("created", "accepted", "completed", "failed", "cancelled"))
		if(isnull(stats[stat_key]))
			stats[stat_key] = 0
	stats["open"] = max(0, (stats["accepted"] || 0) - (stats["completed"] || 0) - (stats["failed"] || 0) - (stats["cancelled"] || 0))
	var/closed = (stats["completed"] || 0) + (stats["failed"] || 0)
	stats["success_percent"] = closed > 0 ? round((stats["completed"] || 0) / closed * 100) : 0
	return stats


/datum/controller/subsystem/economy/proc/adjust_cyberpunk_contract_stat(ckey, stat_key, amount = 1)
	var/list/stats = get_cyberpunk_contract_stats(ckey)
	stats[stat_key] = (stats[stat_key] || 0) + amount
	save_cyberpunk_contract_stats(ckey)


/datum/controller/subsystem/economy/proc/find_cyberpunk_contract_person(character_name)
	var/character_key = normalize_cyberpunk_contract_name(character_name)
	if(!character_key)
		return null
	for(var/mob/living/person as anything in GLOB.mob_living_list)
		if(get_cyberpunk_contract_participant_key(person, person.get_bank_account()) == character_key)
			return person
	return null


/// Return one page from the type catalog, connected map levels, or the actor’s inventory.
/proc/cyberpunk_picker_search(datum/tgui/ui, list/params)
	var/mob/living/user = ui?.user
	if(!istype(user) || user.stat != CONSCIOUS)
		return FALSE
	var/kind = params["kind"]
	if(!(kind in list("item_type", "item_map", "inventory", "mob_map", "mob_type", "mob_role", "machine_map", "machine_type", "area_map")))
		return FALSE

	var/list/results = list()
	var/raw_query = reject_bad_text(params["query"], max_length = 64, ascii_only = FALSE)
	var/query = cyberpunk_picker_normalize(raw_query)
	var/offset = clamp(round(text2num("[params["offset"]]") || 0), 0, 10000)
	var/static/list/item_types = valid_subtypesof(/obj/item) + valid_subtypesof(/obj/structure)
	var/static/list/machine_types = valid_subtypesof(/obj/machinery)
	var/items_only = params["source"] == "contract-mining"
	var/for_item_contract = items_only || params["source"] == "delivery-target"
	var/assignee_search = params["source"] == "contract-assignee"
	var/npc_search = params["source"] == "contract-dropoff-recipient"
	var/terminal_search = params["source"] == "contract-dropoff-terminal"
	var/list/types
	switch(kind)
		if("item_type")
			types = item_types
		if("machine_type")
			types = machine_types

	if(kind == "area_map")
		for(var/area/zone as anything in cyberpunk_contract_map_areas(user))
			if(!cyberpunk_picker_matches(query, zone.name, ""))
				continue
			if(offset > 0)
				offset--
				continue
			results += list(list("id" = REF(zone), "label" = zone.name))
			if(length(results) > 24)
				break
	else if(kind == "mob_type" || kind == "mob_role")
		var/list/catalog = cyberpunk_picker_mob_catalog(kind)
		for(var/list/row as anything in catalog)
			if(!cyberpunk_picker_matches(query, row["label"], row["search"]))
				continue
			if(offset > 0)
				offset--
				continue
			results += list(row)
			if(length(results) > 24)
				break
	else if(types)
		if(length_char(query) >= 2)
			for(var/atom/target as anything in types)
				CHECK_TICK
				if(items_only && !ispath(target, /obj/item))
					continue
				var/base_name = initial(target.name)
				if(!base_name)
					continue
				var/label = declent_ru_initial(base_name, NOMINATIVE, base_name)
				if(kind == "item_type" && label == base_name && base_name == "space beer")
					label = ispath(target, /obj/item/reagent_containers/cup/soda_cans/beer) ? "Космическое пиво (банка)" : "Космическое пиво (бутылка)"
				if(!cyberpunk_picker_matches(query, label, base_name))
					continue
				if(offset > 0)
					offset--
					continue
				var/list/row = list("id" = "[target]", "label" = label, "type" = "[target]", "detail" = "[target]")
				if(for_item_contract && ispath(target, /obj/item))
					row["itemRequirements"] = cyberpunk_contract_item_requirements(target)
				results += list(row)
				if(length(results) > 24)
					break
	else if(kind != "item_map" || length_char(query) >= 2)
		var/list/instances
		var/list/map_levels
		if(kind != "inventory")
			var/list/connected_levels = SSmapping.get_connected_levels(user.z)
			map_levels = list(user.z) | connected_levels
		switch(kind)
			if("inventory")
				instances = user.get_all_gear(INCLUDE_ACCESSORIES)
			if("mob_map")
				instances = GLOB.mob_living_list
			if("machine_map")
				instances = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery)
			if("item_map")
				instances = world.contents
		for(var/atom/movable/target as anything in instances)
			CHECK_TICK
			if(!ismovable(target) || QDELETED(target))
				continue
			if(map_levels && (!isturf(target.loc) || !(target.z in map_levels) || target.invisibility > user.see_invisible))
				continue
			switch(kind)
				if("item_map", "inventory")
					if(!isitem(target) && (items_only || !istype(target, /obj/structure)))
						continue
					var/obj/item/item = target
					if(isitem(item) && ((item.item_flags & ABSTRACT) || (item.flags_1 & HOLOGRAM_1)))
						continue
				if("mob_map")
					var/mob/living/person = target
					if(!istype(person) || person.stat == DEAD)
						continue
					if(assignee_search && (person == user || !person.get_bank_account()))
						continue
					if(npc_search && (!istype(person, /mob/living/carbon/human/cyberpunk_npc) || person.client))
						continue
				if("machine_map")
					if(!ismachinery(target))
						continue
					var/obj/machinery/vending/vendor = target
					if(terminal_search && (!istype(vendor) || !vendor.has_contract_terminal_module()))
						continue
			var/turf/position = get_turf(target)
			var/label = target.declent_ru()
			var/detail = map_levels ? "[get_area_name(position)] · [position.x], [position.y], [position.z]" : ""
			if(!cyberpunk_picker_matches(query, label, "[target.name] [detail]"))
				continue
			if(offset > 0)
				offset--
				continue
			var/list/row = list(
				"id" = REF(target),
				"label" = label,
				"type" = "[target.type]",
				"detail" = detail,
				"x" = position?.x,
				"y" = position?.y,
				"z" = position?.z,
			)
			if(for_item_contract && isitem(target))
				row["itemRequirements"] = cyberpunk_contract_item_requirements(target.type)
			results += list(row)
			if(length(results) > 24)
				break
	cyberpunk_picker_send(ui, params, raw_query, results)
	return TRUE

/proc/cyberpunk_contract_map_areas(mob/living/user)
	var/list/areas = list()
	if(!user.z)
		return areas
	for(var/level in (list(user.z) | SSmapping.get_connected_levels(user.z)))
		for(var/area/zone as anything in SSmapping.areas_in_z["[level]"])
			if(!istype(zone, /area/space))
				areas |= zone
	return areas

/proc/cyberpunk_contract_dropoff(mob/living/user, kind, target_ref)
	if(!istext(target_ref))
		return null
	var/atom/target = locate(target_ref)
	if(!isatom(target) || QDELETED(target))
		return null
	if(kind == "zone")
		return (target in cyberpunk_contract_map_areas(user)) ? target : null
	if(!isturf(target.loc) || target.invisibility > user.see_invisible || (target.z != user.z && !(target.z in SSmapping.get_connected_levels(user.z))))
		return null
	if(kind == "recipient")
		var/mob/living/carbon/human/cyberpunk_npc/npc = target
		return istype(npc) && !npc.client && npc.stat != DEAD ? npc : null
	var/obj/machinery/vending/terminal = target
	return istype(terminal) && terminal.has_contract_terminal_module() ? terminal : null

/// Named contracts use the identity bound to the selected character's account.
/proc/cyberpunk_contract_assignee(mob/living/user, candidate_ref)
	if(!istext(candidate_ref))
		return null
	var/mob/living/candidate = locate(candidate_ref) in GLOB.mob_living_list
	if(!istype(candidate) || QDELETED(candidate) || candidate == user || candidate.stat == DEAD || !isturf(candidate.loc) || candidate.invisibility > user.see_invisible)
		return null
	if(candidate.z != user.z && !(candidate.z in SSmapping.get_connected_levels(user.z)))
		return null
	if(!candidate.get_bank_account())
		return null
	return candidate

/// Catalog entries express a species, a fauna family, or a role without exposing its current holders.
/proc/cyberpunk_picker_mob_catalog(kind)
	var/static/list/species_and_fauna
	var/static/list/roles
	if(kind == "mob_role")
		if(roles)
			return roles
		roles = list()
		for(var/datum/job/job as anything in SSjob.all_occupations)
			if(!istype(job, /datum/job/cyberpunk) || !job.title)
				continue
			var/label = job.type == /datum/job/cyberpunk/mercenary ? "Наёмник" : job_title_ru(job.title)
			roles += list(list("id" = "[job.type]", "label" = label, "role" = "[job.type]", "search" = job.title))
		roles += list(list("id" = "bandit", "label" = "Бандит", "role" = "bandit", "search" = "bandit"))
		return roles
	if(species_and_fauna)
		return species_and_fauna
	var/list/catalog = list()
	var/static/list/species_names = list(
		/datum/species/human = "Человек (хуман)",
		/datum/species/monkey = "Макака (обезьяна)",
		/datum/species/vulpkanin = "Вульпканин",
	)
	for(var/species_id in GLOB.species_list)
		var/datum/species/species_path = GLOB.species_list[species_id]
		var/base_name = initial(species_path.name)
		if(!base_name)
			continue
		var/label = species_names[species_path] || declent_ru_initial(base_name, NOMINATIVE, base_name)
		catalog += list(list("id" = species_id, "label" = label, "species" = species_id, "search" = "[base_name] [species_id]", "detail" = "Раса"))
	var/list/seen = list()
	var/mob/living/basic/basic_type = /mob/living/basic
	for(var/mob/living/basic/fauna as anything in valid_subtypesof(/mob/living/basic))
		CHECK_TICK
		var/base_name = initial(fauna.name)
		if(!base_name || base_name == initial(basic_type.name) || seen[base_name])
			continue
		seen[base_name] = TRUE
		var/label = declent_ru_initial(base_name, NOMINATIVE, base_name)
		catalog += list(list("id" = "[fauna]", "label" = label, "type" = "[fauna]", "search" = base_name, "detail" = "Вид"))
	species_and_fauna = catalog
	return species_and_fauna

/proc/cyberpunk_picker_normalize(value)
	return replacetext(lowertext(trim("[value]")), "ё", "е")

/proc/cyberpunk_picker_matches(query, name, extra)
	return !length(query) || findtext(cyberpunk_picker_normalize(name), query) || findtext(cyberpunk_picker_normalize(extra), query)

/proc/cyberpunk_picker_send(datum/tgui/ui, list/params, query, list/results)
	var/more = length(results) > 24
	if(more)
		results.Cut(25)
	ui.send_update(list("pickerSearch" = list(
		"source" = reject_bad_text(params["source"], max_length = 32, ascii_only = TRUE),
		"kind" = params["kind"],
		"query" = query || "",
		"offset" = clamp(round(text2num("[params["offset"]]") || 0), 0, 10000),
		"more" = more,
		"rows" = results,
	)))

/datum/controller/subsystem/economy/proc/ensure_cyberpunk_corporate_contracts_seeded()
	if(cyberpunk_corporate_contracts_seeded)
		return
	cyberpunk_corporate_contracts_seeded = TRUE
	var/list/corporations = SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()
	for(var/corporation_id in corporations)
		var/contract_count = rand(3, 4)
		for(var/i in 1 to contract_count)
			create_cyberpunk_generated_corporate_contract(corporation_id)


/datum/controller/subsystem/economy/proc/create_cyberpunk_generated_corporate_contract(corporation)
	var/datum/cyberpunk_corporation/corporate_source = SScyberpunk_corporations.get_cyberpunk_corporation(corporation)
	return corporate_source?.create_corporate_contract()


/datum/controller/subsystem/economy/proc/get_cyberpunk_contract_recipient(route)
	if(!route)
		return list("name" = "Открытый контракт")
	if(!istext(route))
		return null
	var/list/parts = splittext(route, ":")
	if(length(parts) > 2)
		return null
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(parts[1])
	if(!corporation)
		return null
	if(length(parts) == 1)
		return list("corporation" = corporation.id, "name" = corporation.name)
	for(var/datum/cyberpunk_corporate_subsidiary/subsidiary as anything in corporation.subsidiaries)
		if(subsidiary.id == parts[2])
			return list("corporation" = corporation.id, "subsidiary" = subsidiary.id, "name" = "[corporation.name] / [subsidiary.name]")
	return null

/datum/controller/subsystem/economy/proc/get_cyberpunk_contract_recipient_options()
	var/list/options = list()
	for(var/id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(id)
		if(!corporation)
			continue
		options += list(list("id" = id, "corporation" = id, "name" = corporation.name))
		for(var/datum/cyberpunk_corporate_subsidiary/subsidiary as anything in corporation.subsidiaries)
			options += list(list("id" = "[id]:[subsidiary.id]", "corporation" = id, "name" = "[corporation.name] / [subsidiary.name]"))
	return options

/datum/controller/subsystem/economy/proc/create_cyberpunk_contract(mob/living/creator, list/params, datum/cyberpunk_corporation/funding_corporation)
	if(funding_corporation && !funding_corporation.can_manage(creator))
		return null
	var/datum/bank_account/creator_account = funding_corporation ? funding_corporation.get_account() : creator?.get_bank_account()
	if(!creator_account)
		return null
	var/datum/cyberpunk_business/funding_business
	var/funding_business_id = text2num(params["funding_business_id"])
	if(funding_business_id && !funding_corporation)
		funding_business = SScyberpunk_property.get_cyberpunk_business(funding_business_id)
		if(!funding_business?.legal || !funding_business.has_access(creator, CYBERPUNK_BUSINESS_ACCESS_CONTRACTS))
			return null
		creator_account = funding_business.get_account()
		if(!creator_account)
			return null

	var/payment = max(0, round(text2num(params["payment"])))
	var/deposit = max(0, round(text2num(params["deposit"])))
	var/penalty = max(0, round(text2num(params["penalty"])))
	var/is_legal = text2num(params["legal"]) ? TRUE : FALSE
	if(payment <= 0 || !creator_account.has_money(payment))
		return null

	var/contract_type = params["contract_type"] || CYBERPUNK_CONTRACT_DELIVERY
	var/static/list/valid_contract_types = list(
		CYBERPUNK_CONTRACT_DELIVERY,
		CYBERPUNK_CONTRACT_REPAIR,
		CYBERPUNK_CONTRACT_BUILD,
		CYBERPUNK_CONTRACT_GUARD,
		CYBERPUNK_CONTRACT_MINING,
		CYBERPUNK_CONTRACT_SABOTAGE,
		CYBERPUNK_CONTRACT_ELIMINATION,
	)
	if(!(contract_type in valid_contract_types))
		contract_type = CYBERPUNK_CONTRACT_DELIVERY
	var/is_delivery = contract_type == CYBERPUNK_CONTRACT_DELIVERY
	var/is_mining = contract_type == CYBERPUNK_CONTRACT_MINING
	var/is_repair = contract_type == CYBERPUNK_CONTRACT_REPAIR
	var/is_build = contract_type == CYBERPUNK_CONTRACT_BUILD
	var/is_guard = contract_type == CYBERPUNK_CONTRACT_GUARD
	var/is_sabotage = contract_type == CYBERPUNK_CONTRACT_SABOTAGE
	var/uses_dropoff = is_delivery || is_mining
	var/destination_kind = uses_dropoff ? (params["destination_kind"] || "creator") : null
	var/atom/destination_target
	if(uses_dropoff)
		switch(destination_kind)
			if("recipient", "terminal", "zone")
				destination_target = cyberpunk_contract_dropoff(creator, destination_kind, params["destination_ref"])
				if(!destination_target)
					return null
				params["destination"] = destination_target.name
			if("corporate_lobby")
				if(!funding_corporation?.get_contract_lobby())
					return null
				params["destination"] = "Вестибюль [funding_corporation.name]"
			if("creator")
				params["destination"] = ""
			else
				return null
		params["destination_kind"] = destination_kind
	var/uses_amount = is_mining || is_guard
	var/uses_threshold = is_repair || is_build || is_sabotage
	var/delivery_target_kind = reject_bad_text(params["delivery_target_kind"], max_length = 32, ascii_only = TRUE)
	if(!(delivery_target_kind in list("item", "object", "mob", "machine", "cargo")))
		delivery_target_kind = "item"
	params["delivery_target_kind"] = delivery_target_kind
	var/selected_type = text2path(params["target_type"] || "")
	if(is_mining && selected_type && !ispath(selected_type, /obj/item))
		return null
	if(is_delivery)
		uses_amount = delivery_target_kind != "mob"
		if(delivery_target_kind == "machine" && !ispath(selected_type, /obj/machinery))
			return null
		if(delivery_target_kind == "object" && selected_type && !(ispath(selected_type, /obj/item) || ispath(selected_type, /obj/structure)))
			return null
		if(delivery_target_kind == "mob")
			var/species = params["target_species"]
			var/role = params["target_role"]
			if(species && (!GLOB.species_list[species] || selected_type || role))
				return null
			if(role && ((role != "bandit" && !SSjob.type_occupations[text2path(role)]) || selected_type))
				return null
			if(selected_type && !ispath(selected_type, /mob/living))
				return null

	var/title = reject_bad_text(params["title"], max_length = 48, ascii_only = FALSE)
	var/target = reject_bad_text(params["target"], max_length = 64, ascii_only = FALSE)
	if(((is_delivery && (delivery_target_kind in list("object", "mob", "machine"))) || is_mining) && !length(target))
		return null
	var/description = reject_bad_text(params["description"], max_length = 240, ascii_only = FALSE)
	var/assigned_contractor = reject_bad_text(params["assigned_contractor"], max_length = 64, ascii_only = FALSE)
	if(params["assigned_contractor_ref"])
		var/mob/living/candidate = cyberpunk_contract_assignee(creator, params["assigned_contractor_ref"])
		if(!candidate)
			return null
		assigned_contractor = candidate.get_bank_account().account_holder || candidate.real_name
	var/list/recipient = get_cyberpunk_contract_recipient(params["recipient_route"])
	if(!recipient || (assigned_contractor && recipient["corporation"]))
		return null
	var/reserve_held = text2num(params["reserve_held"]) ? TRUE : FALSE
	var/obj/item/reserved_item
	if(is_delivery && (delivery_target_kind in list("item", "cargo")))
		reserve_held = TRUE
	if(reserve_held)
		if(!is_delivery)
			return null
		var/reserved_item_ref = params["reserved_item_ref"] || params["item_ref"]
		if(reserved_item_ref)
			var/obj/item/requested_item = locate(reserved_item_ref)
			if(istype(requested_item) && (requested_item in creator.get_all_gear()))
				reserved_item = requested_item
		reserved_item ||= creator.get_active_held_item()
		if(!reserved_item)
			return null
		if(!(reserved_item in creator.get_all_gear()))
			return null
		if((reserved_item.item_flags & ABSTRACT) || reserved_item.cyberpunk_contract_id)
			return null
		if(!target)
			target = reserved_item.name
	var/list/item_requirements
	if(!reserved_item && (is_mining || (is_delivery && delivery_target_kind == "object")))
		item_requirements = cyberpunk_contract_item_requirements(selected_type)
	var/minimum_quality = clamp(round(text2num("[params["minimum_quality"]]")), 0, 100)
	var/minimum_rarity = clamp(round(text2num("[params["minimum_rarity"]]")), 0, 5)
	var/minimum_condition = clamp(round(text2num("[params["minimum_condition"]]")), 0, 100)
	var/list/rarities = item_requirements?["rarities"]
	var/supports_condition = reserved_item ? cyberpunk_contract_item_has_condition(reserved_item) : item_requirements?["condition"]
	if((minimum_quality && !item_requirements?["quality"]) || (minimum_rarity && !(minimum_rarity in rarities)) || (minimum_condition && !supports_condition))
		return null
	params["minimum_quality"] = minimum_quality
	params["minimum_rarity"] = minimum_rarity
	params["minimum_condition"] = minimum_condition
	if(!title)
		title = "Contract #[next_cyberpunk_contract_id]"
	if(!target)
		target = "unspecified target"

	var/escrow_reason = is_legal ? "Legal contract escrow: [title]" : "Off-ledger contract escrow: [title]"
	if(!creator_account.adjust_money(-payment, escrow_reason))
		return null

	var/datum/cyberpunk_contract/contract = new
	contract.id = next_cyberpunk_contract_id++
	contract.title = title
	contract.description = description
	contract.contract_type = contract_type
	contract.target_text = target
	contract.creator_ckey = creator.ckey
	contract.creator_name = funding_corporation?.name || funding_business?.name || creator.real_name || creator.name
	contract.source_corporation = funding_corporation?.id
	contract.creator_account_id = creator_account.account_id
	contract.creator_character_key = funding_corporation ? "corp:[funding_corporation.id]" : (funding_business ? "business:[funding_business.id]" : get_cyberpunk_contract_participant_key(creator, creator_account))
	contract.creator_business_id = funding_business?.id || 0
	contract.assigned_contractor_name = assigned_contractor
	contract.assigned_contractor_key = normalize_cyberpunk_contract_name(assigned_contractor)
	contract.recipient_corporation = recipient["corporation"]
	contract.recipient_subsidiary = recipient["subsidiary"]
	contract.payment = payment
	contract.deposit = deposit
	contract.penalty = penalty
	contract.escrow_payment = payment
	contract.legal = is_legal
	contract.public_contract = text2num(params["public_contract"]) ? TRUE : FALSE
	contract.creator_confirm_required = text2num(params["creator_confirm_required"]) ? TRUE : FALSE
	contract.required_amount = uses_amount ? clamp(round(text2num(params["required_amount"]) || 1), 1, 100) : 1
	contract.required_percent = uses_threshold ? clamp(round(text2num(params["required_percent"]) || 75), 0, 100) : 75
	contract.direct_access_code = uppertext(random_string(8, GLOB.hex_characters))
	contract.due_time = world.time + clamp(round(text2num(params["duration_minutes"]) || 30), 1, 180) MINUTES
	contract.created_at = world.time
	var/uses_location = is_repair || is_build || is_guard || is_sabotage
	if(!uses_location)
		params["target_area"] = ""
		params["target_x"] = 0
		params["target_y"] = 0
		params["target_z"] = 0
		params["target_radius"] = 0
	if(!is_sabotage)
		params["sabotage_mode"] = "damage"
	if(!is_guard)
		params["partial_guard_payment"] = 0
	contract.setup_default_condition(params)
	if(uses_dropoff)
		var/datum/cyberpunk_contract_condition/dropoff/dropoff = locate() in contract.completion_conditions
		if(destination_target)
			dropoff.destination_ref = WEAKREF(destination_target)
		if(is_mining || funding_business || funding_corporation)
			dropoff.orderer_ref = WEAKREF(creator)
	if(reserved_item)
		for(var/datum/cyberpunk_contract_condition/delivery/condition as anything in contract.completion_conditions)
			if(!condition.matches_type(reserved_item) || !condition.item_meets_requirements(reserved_item) || condition.get_item_amount(reserved_item) < condition.required_amount)
				creator_account.adjust_money(payment, "Invalid contract cargo refund")
				qdel(contract)
				return null
	contract.add_history("created by [contract.creator_name]; [payment][MONEY_SYMBOL] reserved from [funding_corporation ? "corporate" : (funding_business ? "business" : "personal")] budget")
	if(contract.recipient_corporation)
		contract.add_history("Адресат → [recipient["name"]]")
	if(assigned_contractor)
		contract.add_history("assigned contractor: [assigned_contractor]")
		contract.status = CYBERPUNK_CONTRACT_OFFERED
	if(reserved_item)
		reserved_item.cyberpunk_contract_id = contract.id
		contract.track_delivery_item(reserved_item)
		contract.add_history("[reserved_item.name] reserved as creator cargo")
	cyberpunk_contracts["[contract.id]"] = contract
	adjust_cyberpunk_contract_stat(contract.creator_character_key, "created")
	addtimer(CALLBACK(contract, TYPE_PROC_REF(/datum/cyberpunk_contract, timeout_check)), contract.due_time - world.time, TIMER_STOPPABLE)
	if(assigned_contractor)
		contract.notify_assigned_contractor()
	return contract

#undef CYBERPUNK_CONTRACT_STATS_FILE

/// City register. Only profiles issued this round are searchable. Wallets, names,
/// cards and the slot currently open in Preferences are never authentication.
/datum/mind/var/datum/cp13_passport/city_passport
/mob/living/carbon/human/cyberpunk_npc/var/datum/cp13_passport/city_record

/proc/cp13_registry()
	RETURN_TYPE(/datum/cp13_passport_registry)
	var/static/datum/cp13_passport_registry/registry = new
	return registry

/datum/cp13_passport_registry
	/// Public document number -> player or NPC. The other indices stay on the server.
	var/list/records = list()
	var/list/participants = list()
	var/list/player_documents = list()
	var/list/accounts = list()
	var/roundend_registered = FALSE
	var/finished = FALSE
	/// Voting opens only after the actual credits, not during a preview or round cleanup.
	var/const/results_duration = 2 MINUTES
	var/results_until = 0

/datum/cp13_passport_registry/proc/seal_participants()
	if(finished)
		return
	finished = TRUE
	for(var/document in player_documents)
		var/datum/cp13_passport/profile = player_documents[document]
		profile.settle()

/datum/cp13_passport_registry/proc/results_open()
	return finished && world.time < results_until

/datum/cp13_passport_registry/proc/register_participant(datum/cp13_passport/profile)
	if(finished || !profile?.account?.owner_key || records[profile.number] != profile)
		return FALSE
	participants[profile.account.owner_key] = profile
	player_documents[profile.number] = profile
	profile.round_registry = src
	return TRUE

/// For account awards show one entry per player. IC reviews may name any played character.
/datum/cp13_passport_registry/proc/eligible_candidate(datum/cp13_passport/profile, datum/cp13_passport/author, account_vote)
	if(!profile?.can_rate(author) || profile.round_registry != src)
		return FALSE
	return !account_vote || participants[profile.account.owner_key] == profile

/datum/cp13_passport_registry/proc/account_for(account_key)
	RETURN_TYPE(/datum/cp13_rep_account)
	if(!account_key || ckey(account_key) != account_key)
		return
	var/datum/cp13_rep_account/account = accounts[account_key]
	if(!account)
		account = new
		account.owner_key = account_key
		account.storage = new("data/cp13_passports/rep_[account_key].json")
		account.rep = account.storage.get_key("rep") || 0
		account.awarded = account.storage.get_key("awarded") || list()
		accounts[account_key] = account
	return account

/datum/cp13_passport_registry/proc/index_record(datum/cp13_passport/profile)
	while(!profile.number || records[profile.number])
		profile.number = "BC-[rand(100, 999)][rand(100, 999)][rand(100, 999)]"
	records[profile.number] = profile

/// Stored inside the character tree so a deleted and re-used slot gets a fresh history.
/datum/preferences/proc/passport_character_id(create = FALSE)
	if(!savefile)
		return
	var/list/slot = savefile.get_entry("character[default_slot]")
	if(!create)
		return slot?["city_passport_id"]
	if(!islist(slot))
		save_character()
		slot = savefile.get_entry("character[default_slot]")
	if(!islist(slot))
		return
	if(!slot["city_passport_id"])
		slot["city_passport_id"] = GUID()
		savefile.save()
	return slot["city_passport_id"]

/datum/cp13_passport_registry/proc/issue(mob/living/carbon/human/person, client/player, datum/job/role)
	if(!player?.prefs || !person.mind || finished)
		return
	var/character_id = player.prefs.passport_character_id(TRUE)
	var/datum/cp13_rep_account/account = account_for(player.ckey)
	if(!character_id || !account)
		return
	var/datum/cp13_passport/profile = account.characters[character_id]
	if(!profile)
		profile = new
		profile.account = account
		profile.character_id = character_id
		account.characters[character_id] = profile
		var/list/saved = account.storage.get_key(character_id)
		if(saved)
			profile.load_history(saved)
		index_record(profile)
		if(profile.number != saved?["number"])
			profile.save_history()
	profile.full_name = person.real_name
	profile.resident = istype(role, /datum/job/cyberpunk/city_worker)
	profile.occupation = job_title_ru(role.title)
	if(profile.resident)
		var/list/setup = player.prefs.character_role_setups[role.title]
		profile.occupation = setup?["custom_title"] || "Житель"
	else if(istype(role, /datum/job/cyberpunk/corporate))
		var/datum/job_department/group = role.get_cyberpunk_role_menu_department()
		if(group)
			var/title = role.get_cyberpunk_role_class() == "representative" ? "Представитель" : "Агент"
			profile.occupation = "[title] [initial(group.department_name)]"
	else if(istype(role, /datum/job/cyberpunk/mercenary))
		profile.occupation = "Наёмник"
	else if(istype(role, /datum/job/cyberpunk/councilor))
		profile.occupation = "Член совета"
	else if(istype(role, /datum/job/cyberpunk/netrunner))
		profile.occupation = "Нетраннер"
	profile.subject = WEAKREF(person)
	profile.portrait = null
	if(profile.show_photo)
		profile.photo()
	person.mind.city_passport = profile
	register_participant(profile)
	profile.begin_shift(person, player)
	var/obj/item/card/id/card = person.get_idcard(FALSE)
	if(card && card.registered_name == person.real_name && !card.city_passport)
		card.city_passport = profile
	if(!roundend_registered)
		roundend_registered = TRUE
		SSticker.OnRoundend(CALLBACK(src, PROC_REF(seal_participants)))

/datum/cp13_passport_registry/proc/issue_npc(mob/living/carbon/human/cyberpunk_npc/person, obj/item/card/id/card)
	var/datum/cp13_passport/profile = new
	profile.subject = WEAKREF(person)
	profile.full_name = person.real_name
	person.city_record = profile
	index_record(profile)
	if(card)
		card.city_passport = profile

/datum/cp13_rep_account
	var/owner_key
	var/datum/json_database/storage
	var/rep = 0
	var/list/awarded = list()
	var/list/characters = list()
	/// Round-local author keys, shared by every character of the recipient. Never serialized.
	var/list/reviewed_by = list()

/datum/cp13_rep_account/proc/transfer_percent()
	return 10 + clamp(FLOOR(rep / 20, 1), 0, 4) * 0.25

/datum/cp13_rep_account/proc/remaining(datum/cp13_rep_account/author, now)
	var/last_award = awarded[author.owner_key]
	// Older saves contain numeric timestamps. Subtract first to avoid rounding a future date.
	if(istext(last_award))
		last_award = text2num(last_award)
	return isnum(last_award) ? clamp(30 DAYS - (now - last_award), 0, 30 DAYS) : 0

/datum/cp13_passport
	var/datum/cp13_rep_account/account
	var/character_id
	var/number
	var/full_name
	var/occupation
	var/resident = FALSE
	var/datum/weakref/subject
	/// Keep the shift account even when the owner has ghosted before death.
	var/datum/weakref/shift_account
	var/show_photo = FALSE
	var/portrait
	var/next_photo = 0
	var/rep = 0
	var/list/reviews = list()
	var/list/stars = list(0, 0, 0)
	var/list/results = list()
	/// Only an actual player spawn registers a passport. Previews and NPCs stay unregistered.
	var/datum/cp13_passport_registry/round_registry

/datum/cp13_passport/proc/load_history(list/saved)
	if(islist(saved["progress"]))
		progress = deep_copy_list(saved["progress"])
	number = saved["number"]
	rep = saved["rep"] || 0
	show_photo = !!saved["show_photo"]
	stars = saved["stars"] || list(0, 0, 0)
	reviews = saved["reviews"] || list()
	results = saved["results"] || list()

/datum/cp13_passport/proc/history()
	return list("number" = number, "rep" = rep, "show_photo" = show_photo, "stars" = stars, "reviews" = reviews, "results" = results, "progress" = deep_copy_list(progress))

/datum/cp13_passport/proc/save_history()
	account?.storage?.set_key(character_id, history())

/datum/cp13_passport/proc/can_rate(datum/cp13_passport/author)
	return round_registry && author?.round_registry == round_registry && author.account.owner_key != account.owner_key

/datum/cp13_passport/proc/can_review(datum/cp13_passport/author)
	return can_rate(author) && !account.reviewed_by[author.account.owner_key] && (!round_registry.finished || round_registry.results_open())

/datum/cp13_passport/proc/commend(datum/cp13_passport/author, now)
	if(!can_rate(author) || !round_registry.results_open() || account.remaining(author.account, now))
		return FALSE
	account.awarded = account.awarded.Copy()
	// BYOND rounds large JSON numbers, which can turn a 30-day cooldown into 31 displayed days.
	account.awarded[author.account.owner_key] = num2text(now, 20)
	account.rep++
	account.storage?.set_key("rep", account.rep)
	account.storage?.set_key("awarded", account.awarded)
	return TRUE

/datum/cp13_passport/proc/review(datum/cp13_passport/author, rating, message)
	if(!can_review(author) || !isnum(rating) || !(rating in list(0, 1, 2)))
		return FALSE
	if(!isnull(message) && !istext(message))
		return FALSE
	var/comment = message ? trim(strip_html(copytext_char(message, 1, 301), 300)) : ""
	if(comment && is_ic_filtered(comment))
		return FALSE
	account.reviewed_by[author.account.owner_key] = TRUE
	rep += rating - 1
	reviews = reviews.Copy()
	stars = stars.Copy()
	add_review(author.full_name, rating, comment, world.realtime)
	save_history()
	return TRUE

/datum/cp13_passport/proc/add_review(signature, rating, comment, timestamp)
	stars[rating + 1]++
	reviews += list(list("author" = signature, "date" = "[time2text(timestamp, "DD.MM.")][text2num(time2text(timestamp, "YYYY")) + STATION_YEAR_OFFSET]", "rating" = rating, "text" = comment))

/datum/cp13_passport/proc/record_contract(kind, success)
	results = results.Copy()
	var/list/totals = results[kind]
	totals = totals ? totals.Copy() : list(0, 0)
	totals[success ? 1 : 2]++
	results[kind] = totals
	save_history()

/datum/cp13_passport/proc/completed()
	var/total = 0
	for(var/kind in results)
		total += results[kind][1]
	return total

/proc/cp13_contract_labels()
	var/static/list/labels = list(
		CYBERPUNK_CONTRACT_DELIVERY = "Доставка",
		CYBERPUNK_CONTRACT_MINING = "Добыча",
		CYBERPUNK_CONTRACT_BUILD = "Строительство",
		CYBERPUNK_CONTRACT_REPAIR = "Ремонт",
		CYBERPUNK_CONTRACT_GUARD = "Охрана",
		CYBERPUNK_CONTRACT_SABOTAGE = "Саботаж",
		CYBERPUNK_CONTRACT_ELIMINATION = "Ликвидация",
		CYBERPUNK_CONTRACT_DUNGEON = "Вылазка",
		CYBERPUNK_CONTRACT_MORGUE_TRANSPORT = "Доставка в морг",
		CYBERPUNK_CONTRACT_MORGUE_REVIVAL = "Реанимация",
	)
	return labels

/// A directory search needs names and numbers only. Roll history once, on inspection.
/datum/cp13_passport/proc/prepare()
	if(account || occupation)
		return
	var/mob/living/carbon/human/cyberpunk_npc/person = subject?.resolve()
	occupation = "Житель"
	var/max_rep = 80
	var/max_jobs = 15
	if(istype(person, /mob/living/carbon/human/cyberpunk_npc/vendor/fixer))
		occupation = "Фиксер"
		max_rep = 350
		max_jobs = 150
	else if(istype(person, /mob/living/carbon/human/cyberpunk_npc/vendor))
		occupation = person.cyberpunk_vendor_profile
		max_rep = 125
		max_jobs = 35
	else if(istype(person, /mob/living/carbon/human/cyberpunk_npc/security) || (person?.cyberpunk_staff_slot?.role in list("guard", "police")))
		occupation = person.cyberpunk_staff_slot?.role == "police" ? "Патрульный" : "Охранник"
		max_rep = 180
		max_jobs = 60
	else if(person?.cyberpunk_corporation_id)
		occupation = "Корпоративный специалист"
		max_rep = 150
		max_jobs = 40
	else if(person?.cyb_street_role == "wealthy")
		occupation = "Предприниматель"
		max_rep = 300
		max_jobs = 50
	else if(person?.cyb_street_role == "beggar")
		max_rep = 100
		max_jobs = 30
	else if(person?.cyb_street_role == "musician")
		occupation = "Музыкант"
	rep = prob(20) ? rand(-4, 4) : rand(0, max_rep)
	show_photo = prob(55)
	var/remaining = rand(0, max_jobs)
	var/list/kinds = list(CYBERPUNK_CONTRACT_DELIVERY, CYBERPUNK_CONTRACT_GUARD, CYBERPUNK_CONTRACT_REPAIR, CYBERPUNK_CONTRACT_BUILD, CYBERPUNK_CONTRACT_MINING)
	while(remaining && length(kinds))
		var/kind = pick_n_take(kinds)
		var/done = length(kinds) ? rand(1, remaining) : remaining
		results[kind] = list(done, rand(0, round(done / 3)))
		remaining -= done
	var/age = rand(0, 4) DAYS
	for(var/i in 1 to rand(0, 7))
		var/rating = pick(0, 1, 2, 2)
		var/comment = ""
		if(prob(55))
			switch(rating)
				if(0)
					comment = pick("Пропал со связи.", "Зря ждал полвечера.", "Договорились об одном, вышло другое.")
				if(1)
					comment = pick("Всё по договору.", "Пришлось напомнить дважды.", "В следующий раз обсудим цену заранее.")
				if(2)
					comment = pick("Выручил в последний момент.", "Быстро и без лишних вопросов.", "Слово держит.", "Точно в срок.")
		var/signature = generate_random_name(pick(MALE, FEMALE), FALSE)
		add_review(signature, rating, comment, world.realtime - age)
		age += rand(1, 12) DAYS
	// Newest first internally for generation only. The UI pages from the tail.
	reverse_range(reviews)

/datum/cp13_passport/proc/photo()
	if(!show_photo)
		return
	if(!portrait)
		var/mob/living/carbon/human/person = subject?.resolve()
		if(!istype(person))
			return
		var/obj/item/bodypart/head/head_part = person.get_bodypart(BODY_ZONE_HEAD)
		if(!istype(head_part) || IS_STUMP(head_part))
			return
		// Compose only the head zone. Equipment, held objects and profile URLs stay out of ID photos.
		var/image/shot = image('icons/blanks/32x32.dmi', icon_state = "nothing", dir = SOUTH)
		shot.overlays = head_part.get_limb_icon()
		shot.overlays += head_part.get_eye_overlays()
		shot.overlays += head_part.get_hair_overlays()
		var/icon/face = getFlatIcon(shot, defdir = SOUTH, no_anim = TRUE)
		face.Crop(8, 16, 25, 33)
		portrait = icon2base64(face)
	return portrait

/proc/cp13_level_threshold(level)
	return level <= 1 ? 0 : 50 + 25 * (level - 1) * level

/proc/cp13_meta_level(total_xp)
	var/level = 1
	while(level < 20 && total_xp >= cp13_level_threshold(level + 1))
		level++
	return level

/proc/cp13_catalog_capacity(tier)
	return 1 + FLOOR(clamp(tier, 0, 5) / 2, 1)

/datum/preferences/proc/cp13_level()
	if(!parent?.ckey || !cyberpunk_uses_city_comms())
		return 0
	var/id = passport_character_id()
	if(!id)
		return 1
	var/datum/cp13_rep_account/account = cp13_registry().account_for(parent.ckey)
	var/list/saved = account?.storage?.get_key(id)
	return cp13_meta_level(saved?["progress"]?["xp"] || 0)

/datum/preferences/proc/cp13_setup_max()
	return cyberpunk_uses_city_comms() ? 12 : ATTRIBUTE_MAXIMUM

/datum/bank_account
	var/datum/cp13_passport/city_earner

/datum/cp13_passport
	/// Only this structure travels with the character. Offers and checked-out objects live for one round.
	var/list/progress = list("xp" = 0, "funds" = 100, "items" = list(), "preset" = list())
	var/donor_tier = 0
	var/round_income = 0
	var/round_xp = 0
	var/settled = FALSE
	var/frozen = FALSE
	var/died = FALSE
	var/revived_at
	var/xp_gain = 0
	var/funds_gain = 0
	var/list/offers = list()
	var/list/deployed = list()
	var/list/locker = list()
	var/grafts_restored = FALSE

/datum/cp13_passport/proc/begin_shift(mob/living/carbon/human/person, client/player)
	donor_tier = clamp(player.get_donator_level(), 0, 5)
	remember_personal_saves(person, player.prefs)
	shift_account = person.mind.cyberpunk_personal_bank_account
	var/datum/bank_account/bank = shift_account?.resolve()
	if(bank)
		bank.city_earner = src
	RegisterSignal(person, COMSIG_LIVING_DEATH, PROC_REF(mark_death), override = TRUE)
	RegisterSignal(person, COMSIG_LIVING_REVIVE, PROC_REF(mark_revival), override = TRUE)
	mark_issued(person)
	checkout_presets(person)
	restore_transplants(person)

/datum/cp13_passport/proc/mark_issued(mob/living/carbon/human/person)
	var/list/issued = person.get_all_contents()
	issued |= person.organs
	for(var/obj/item/item in issued)
		if(!item.cp13_asset_id)
			item.cp13_issued = TRUE

/datum/cp13_passport/proc/mark_death(mob/living/carbon/human/person, gibbed)
	SIGNAL_HANDLER
	if(subject?.resolve() == person)
		died = TRUE
		if(istype(person) && !gibbed && !is_area_virtual(get_area(person)) && cp13_morgue_intake())
			person.cp13_open_morgue_case(shift_account)

/datum/cp13_passport/proc/mark_revival(mob/living/person)
	SIGNAL_HANDLER
	if(died && person.stat != DEAD && subject?.resolve() == person)
		died = FALSE
		revived_at = world.time

/datum/cp13_passport/proc/earn(income = 0, experience = 0)
	if(settled || !round_registry || round_registry.finished)
		return
	round_income += max(0, income)
	round_xp += max(0, experience)

/datum/cp13_passport/proc/eligible_to_save(alive, now)
	return alive && (isnull(revived_at) || now - revived_at >= 15 MINUTES)

/datum/cp13_passport/proc/settle()
	if(settled)
		return
	settled = TRUE
	var/mob/living/carbon/human/person = subject?.resolve()
	frozen = !eligible_to_save(istype(person) && person.stat != DEAD, world.time)
	finish_personal_saves(person)
	if(frozen)
		return
	var/rate = account.transfer_percent() / 100
	xp_gain = min(max(0, cp13_level_threshold(20) - progress["xp"]), FLOOR(round_xp * rate, 1))
	funds_gain = FLOOR(cy_convertible_income() * rate, 1)
	progress["xp"] += xp_gain
	progress["funds"] += funds_gain
	settle_equipment(person)
	save_transplants(person)
	save_history()

/// A transplant belongs to the character, separate from paid assets. Only
/// native donor anatomy and the seven tissue designs can be reconstructed.
/proc/cp13_transplant_type(list/record, slot)
	if(!islist(record) || !istext(record["type"]) || !istext(slot))
		return
	var/obj/item/organ/kind = text2path(record["type"])
	if(!ispath(kind, /obj/item/organ) || initial(kind.slot) != slot || initial(kind.implant_flags) || (initial(kind.organ_flags) & ORGAN_TYPE_FLAGS) != ORGAN_ORGANIC)
		return
	if(ispath(kind, /obj/item/organ/brain) || ispath(kind, /obj/item/organ/cyberimp) || ispath(kind, /obj/item/organ/heart/evolved) || ispath(kind, /obj/item/organ/lungs/evolved) || ispath(kind, /obj/item/organ/liver/evolved) || ispath(kind, /obj/item/organ/stomach/evolved))
		return
	if(record["donor"])
		if(!biogenic_tissue_genes(kind) || !istext(record["donor"]) || !islist(record["alleles"]) || length(record["alleles"]) != 4)
			return
		var/donor = text2path(record["donor"])
		if(!ispath(donor, /mob/living/basic) && !ispath(donor, /mob/living/simple_animal) && !ispath(donor, /mob/living/carbon/human) && !ispath(donor, /obj/item/fish))
			return
		for(var/allele in record["alleles"])
			if(!istext(allele) || length(allele) != 2 || !findtextEx("ABCDEFGHIJKLMNOPQRSTUVWXYZ", copytext(allele, 1, 2)) || !(copytext(allele, 2) in list("+", "-", "0")))
				return
		return kind
	var/species_id = record["species"]
	if(!istext(species_id) || !GLOB.species_list[species_id])
		return
	var/datum/species/origin = GLOB.species_prototypes[GLOB.species_list[species_id]]
	if(biogenic_tissue_genes(kind) && cp13_genome_species()[origin?.type])
		return kind
	if(origin?.get_mutant_organ_type_for_slot(slot) == kind)
		return kind
	// The printer provides these substitutes instead of the native variant.
	if((species_id == SPECIES_LIZARD && kind == /obj/item/organ/tail/lizard/fake) || (species_id == SPECIES_ETHEREAL && kind == /obj/item/organ/stomach/ethereal))
		return kind

/datum/cp13_passport/proc/save_transplants(mob/living/carbon/human/person)
	var/list/records = list()
	for(var/obj/item/organ/graft as anything in person.organs)
		if(QDELETED(graft) || graft.owner != person || (!graft.cp13_donor_species && !graft.biogenic_genome))
			continue
		if(graft.is_implant() || (graft.organ_flags & (ORGAN_FAILING | ORGAN_UNUSABLE)) || (graft.organ_flags & ORGAN_TYPE_FLAGS) != ORGAN_ORGANIC)
			continue
		if(graft.cyberpunk_contract_id || graft.cp13_asset_id || (graft.flags_1 & (ADMIN_SPAWNED_1 | HOLOGRAM_1)))
			continue
		var/list/record = list("type" = "[graft.type]")
		if(graft.biogenic_genome)
			record["donor"] = "[graft.biogenic_genome.donor_type]"
			record["alleles"] = graft.biogenic_genome.alleles.Copy()
		else
			record["species"] = graft.cp13_donor_species
		if(cp13_transplant_type(record, graft.slot))
			records[graft.slot] = record
	progress["transplants"] = records

/// A passport can only displace an ordinary native organ. A graft may share
/// its type with the native one, so also check provenance and ownership.
/datum/cp13_passport/proc/replaceable_native_organ(mob/living/carbon/human/person, obj/item/organ/current)
	if(!current)
		return TRUE
	if(current.cp13_parent || current.cp13_donor_species || current.biogenic_genome || current.cp13_asset_id || current.cyberpunk_contract_id)
		return FALSE
	if(current.is_implant() || !IS_ORGANIC_ORGAN(current) || (current.organ_flags & ORGAN_UNREMOVABLE))
		return FALSE
	return current.type == person.dna.species.get_mutant_organ_type_for_slot(current.slot)

/// Make space for each function before insertion. Keep the originals until
/// insertion succeeds so a rejected graft cannot cost the recipient an organ.
/datum/cp13_passport/proc/restore_transplant(mob/living/carbon/human/person, obj/item/organ/graft)
	var/obj/item/organ/current = person.get_organ_slot(graft.slot)
	if(!replaceable_native_organ(person, current))
		return FALSE
	var/list/displaced = list()
	for(var/channel in graft.cp13_functions)
		var/obj/item/organ/secondary = person.get_organ_slot(channel)
		if(!secondary || (current && secondary.cp13_parent == current))
			continue
		if(!replaceable_native_organ(person, secondary) || length(secondary.cp13_functions))
			return FALSE
		displaced += secondary
	// Skin rejects even a native skin already in the same slot.
	if(current && graft.slot == ORGAN_SLOT_SKIN)
		displaced += current
	for(var/obj/item/organ/native as anything in displaced)
		native.Remove(person, special = TRUE)
	if(!graft.Insert(person, special = TRUE, movement_flags = DELETE_IF_REPLACED))
		for(var/obj/item/organ/native as anything in displaced)
			native.Insert(person, special = TRUE)
		return FALSE
	for(var/obj/item/organ/native as anything in displaced)
		qdel(native)
	return TRUE

/datum/cp13_passport/proc/restore_transplants(mob/living/carbon/human/person)
	var/list/records = progress["transplants"]
	if(grafts_restored || settled || subject?.resolve() != person || !islist(records) || !length(records) || !person.dna || (person.mob_biotypes & MOB_ROBOTIC))
		return
	grafts_restored = TRUE
	var/installed = FALSE
	for(var/slot in records)
		if(!istext(slot))
			continue
		var/list/record = records[slot]
		var/obj/item/organ/kind = cp13_transplant_type(record, slot)
		if(!kind || !person.get_bodypart(deprecise_zone(initial(kind.zone))))
			continue
		if(slot == ORGAN_SLOT_SKIN && istype(person.get_organ_slot(ORGAN_SLOT_NECK_AUG), /obj/item/organ/cyberimp/utility/skull/subdermal_armor))
			continue
		var/obj/item/organ/graft = new kind
		if(record["donor"])
			graft.apply_biogenic_sample(new /datum/biogenic_genome(text2path(record["donor"]), record["alleles"]))
		else
			graft.cp13_donor_species = record["species"]
		if(!restore_transplant(person, graft))
			qdel(graft)
			continue
		graft.cp13_issued = TRUE
		ADD_TRAIT(graft, TRAIT_CLIENT_STARTING_ORGAN, ROUNDSTART_TRAIT)
		installed = TRUE
	if(installed)
		person.apply_cyberpunk_fortitude_starting_organs()
		person.update_body_parts()

/obj/item
	/// Only set by a successful checkout. Service gear never becomes a second paid copy.
	var/cp13_asset_id
	var/cp13_issued = FALSE

/// Temporary playtest. Disable before the next build to close both setup catalogs.
/// Client preferences assets are generated once, so changing this mid-round is unsupported.
GLOBAL_VAR_INIT(cp13_test_catalog_enabled, TRUE)

/proc/cp13_test_catalog_open()
	return GLOB.cp13_test_catalog_enabled && SSmapping?.current_map?.map_name == "Cyberpunk Test"

/proc/cp13_buyback_multiplier(required, tier)
	var/static/list/multipliers = list(1, 2, 4, 6, 8, 10)
	return multipliers[1 + clamp(required - tier, 0, 5)]

/proc/cp13_gear_type(item_type)
	return ispath(item_type, /obj/item/clothing) || ispath(item_type, /obj/item/gun) || ispath(item_type, /obj/item/melee) || ispath(item_type, /obj/item/knife/cyberpunk) || ispath(item_type, /obj/item/organ/cyberimp) || ispath(item_type, /obj/item/instrument) || ispath(item_type, /obj/item/storage/dice) || ispath(item_type, /obj/item/storage/backpack) || ispath(item_type, /obj/item/storage/belt)

/obj/item/proc/cp13_storable(mob/living/carbon/wearer)
	if(cp13_issued || cyberpunk_contract_id || QDELETED(src) || (flags_1 & (ADMIN_SPAWNED_1 | HOLOGRAM_1)))
		return FALSE
	if(item_flags & ABSTRACT)
		// Insertion adds ABSTRACT until the organ is removed. Never accept other virtual items.
		var/obj/item/organ/cyberimp/implant = src
		return wearer && istype(implant) && implant.owner == wearer && (implant in wearer.organs)
	return cp13_gear_type(type)

/datum/cp13_passport/proc/gear_record(obj/item/item, turf/location)
	var/list/snapshot = cyberpunk_persistent_capture_movable(item, location, location, null, 3, personal = TRUE)
	if(!snapshot)
		return
	var/obj/item/clothing/clothing = item
	if(istype(clothing))
		snapshot["clothing_design"] = clothing.cyberpunk_capture_wardrobe_design()
	// Never serialize the inventory, access keys, power cells, ammunition or occupants.
	var/list/entry = list()
	var/obj/item/organ/cyberimp/implant = item
	if(istype(implant) && length(implant.valid_zones) > 1)
		var/list/zones = list()
		for(var/zone in implant.valid_zones)
			zones += list(list("id" = zone, "title" = parse_zone(zone)))
		entry["zones"] = zones
		entry["zone"] = implant.zone
	for(var/field in list("type", "name", "item_quality", "item_manufacturer", "resource_quality", "weapon_assembled", "equipment_material", "weapon_material", "item_modules", "item_materials", "clothing_design", "cyberpunk_weapon_serial", "integrity"))
		entry[field] = snapshot[field]
	return entry

/datum/cp13_passport/proc/checkout(id, mob/living/carbon/human/person, install = FALSE)
	var/list/record = progress["items"][id]
	if(!islist(record) || deployed[id] || settled || subject?.resolve() != person)
		return FALSE
	var/item_type = text2path(record["type"])
	if(!cp13_gear_type(item_type))
		return FALSE
	var/obj/item/item = new item_type(get_turf(person))
	item.cp13_asset_id = id
	deployed[id] = WEAKREF(item)
	// A second round must not refill purchased backpacks or belts.
	if(item.atom_storage && !istype(item, /obj/item/storage/dice))
		for(var/obj/item/packed in item)
			qdel(packed)
	cyberpunk_persistent_restore_item(item, record)
	item.name = record["name"]
	var/obj/item/gun/gun = item
	if(istype(gun) && record["cyberpunk_weapon_serial"])
		gun.cyberpunk_weapon_serial = record["cyberpunk_weapon_serial"]
	var/obj/item/clothing/clothing = item
	if(istype(clothing) && record["clothing_design"])
		clothing.cyberpunk_apply_design(record["clothing_design"])
	if(isnum(record["integrity"]))
		cyberpunk_persistent_write_var(item, "atom_integrity", record["integrity"])
	if(install)
		if(istype(item, /obj/item/organ/cyberimp))
			if(fit_implant(item, person, record["zone"]))
				return TRUE
		else if(person.equip_to_appropriate_slot(item))
			return TRUE
		deployed -= id
		qdel(item)
		return FALSE
	if(!person.put_in_hands(item))
		item.forceMove(get_turf(person))
	return TRUE

/datum/cp13_passport/proc/fit_implant(obj/item/organ/cyberimp/implant, mob/living/carbon/human/person, preferred_zone)
	var/zone = deprecise_zone(implant.zone)
	if(preferred_zone && (preferred_zone in implant.valid_zones))
		zone = preferred_zone
		if(!implant.get_available_slot_for_zone(person, zone))
			return FALSE
	else if(length(implant.valid_zones))
		zone = null
		for(var/possible in implant.valid_zones)
			if(person.get_bodypart(possible) && implant.get_available_slot_for_zone(person, possible))
				zone = possible
				break
	var/obj/item/bodypart/limb = zone && person.get_bodypart(zone)
	if(!limb || (implant.organ_flags & (ORGAN_FAILING | ORGAN_UNUSABLE)) || !implant.biogenic_can_implant(person))
		return FALSE
	implant.pre_surgical_insertion(person, person, zone)
	if(person.organs_slot[implant.get_slot_storage_key()] || !implant.Insert(person))
		return FALSE
	implant.on_surgical_insertion(person, limb)
	return TRUE

/datum/cp13_passport/proc/checkout_presets(mob/living/carbon/human/person)
	for(var/id in progress["preset"])
		if(!checkout(id, person, TRUE))
			to_chat(person, span_warning("[progress["items"][id]?["name"]] — в гардеробе. Проверьте совместимость и свободные слоты."))

/datum/cp13_passport/proc/locker_data()
	var/list/rows = list()
	for(var/id in progress["items"])
		if(!deployed[id])
			rows += list(list("id" = id, "name" = progress["items"][id]["name"]))
	for(var/id in locker)
		var/obj/item/item = locker[id]
		if(!QDELETED(item))
			rows += list(list("id" = id, "name" = item.name))
	return rows

/datum/cp13_passport/proc/refit_clothing(mob/living/carbon/human/person)
	if(settled || !istype(person) || person.stat != CONSCIOUS || subject?.resolve() != person)
		return "Гардероб недоступен."
	var/obj/item/clothing/garment = person.get_active_held_item()
	if(!istype(garment) || !garment.cyberpunk_equipment_form || !garment.cp13_storable() || (garment.cp13_asset_id && !deployed[garment.cp13_asset_id]))
		return "Возьмите в активную руку личную модульную одежду."
	var/obj/item/stack/sheet/sheet = person.get_inactive_held_item()
	var/next_material
	if(istype(sheet, /obj/item/stack/sheet/cloth))
		next_material = "fabric"
	else if(istype(sheet, /obj/item/stack/sheet/mineral/wood))
		next_material = "wood"
	else if(istype(sheet, /obj/item/stack/sheet/glass))
		next_material = "ceramic"
	else if(istype(sheet, /obj/item/stack/sheet/plasteel))
		next_material = "plasteel"
	else if(istype(sheet, /obj/item/stack/sheet/mineral/plastitanium))
		next_material = "composite"
	else
		return "Во второй руке нужен подходящий материал."
	var/old_material = garment.cyberpunk_equipment_material
	if(old_material == next_material)
		return "Этот материал уже установлен."
	// Check the target slot layout before consuming a sheet or changing the garment.
	garment.cyberpunk_equipment_material = next_material
	var/list/delta = garment.get_cyberpunk_equipment_material_slot_delta()
	garment.cyberpunk_equipment_material = old_material
	for(var/slot in garment.cyberpunk_module_slots)
		if(garment.get_cyberpunk_installed_module_count(slot) > (garment.cyberpunk_base_module_slots[slot] || 0) + (delta[slot] || 0))
			return "Не хватает слотов [slot]. Снимите лишние модули."
	if(!sheet.use(1))
		return "Не хватает материала."
	garment.cyberpunk_equipment_material = next_material
	garment.recalculate_cyberpunk_equipment_stats()
	return "Материал заменён. Модули и дизайн сохранены."

/datum/cp13_passport/proc/locker_action(mob/living/carbon/human/person, id, store)
	if(settled || !istype(person) || person.stat != CONSCIOUS || subject?.resolve() != person)
		return "Гардероб недоступен."
	if(store)
		var/obj/item/item = person.get_active_held_item()
		if(!item?.cp13_storable() || (item.cp13_asset_id && !deployed[item.cp13_asset_id]))
			return "Возьмите личную одежду, оружие, сумку, инструмент или имплант."
		if(item.atom_storage && length(item.contents))
			return "Сначала освободите сумку."
		if(!person.temporarilyRemoveItemFromInventory(item))
			return "Предмет невозможно снять."
		item.moveToNullspace()
		locker[item.cp13_asset_id || GUID()] = item
		return "Вещь в гардеробе. Новые вещи можно выкупить в конце раунда."
	if(!istext(id))
		return "Выберите вещь."
	var/obj/item/stored = locker[id]
	if(!QDELETED(stored))
		locker -= id
		person.put_in_hands(stored)
		return "Вещь выдана."
	return checkout(id, person) ? "Вещь выдана." : "Вещь уже выдана."

/datum/cp13_passport/proc/settle_equipment(mob/living/carbon/human/person)
	var/list/gear = person.get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD | INCLUDE_ACCESSORIES)
	// Walk carried storage only, never inventory inside another mob or machine.
	for(var/index = 1, index <= length(gear), index++)
		var/obj/item/bag = gear[index]
		if(istype(bag) && bag.atom_storage)
			for(var/obj/item/inside in bag)
				gear |= inside
	gear |= person.organs
	for(var/key in locker)
		gear |= locker[key]
	var/list/retained = list()
	for(var/obj/item/item in gear)
		if(!item.cp13_storable(person))
			continue
		var/id = item.cp13_asset_id
		if(id)
			var/datum/weakref/checked_out = deployed[id]
			if(checked_out?.resolve() != item)
				continue
			retained |= id
		var/list/record = gear_record(item, get_turf(person))
		if(record)
			quote_gear(item, record, id)
	for(var/id in deployed)
		if(!(id in retained))
			progress["items"] -= id
			progress["preset"] -= id

/// The preferences asset is shared. Quote the unmodified model at each account tier
/// without constructing items or using the first player to open the preferences.
/proc/cp13_catalog_buyback_prices(item_type)
	if(!cp13_gear_type(item_type))
		return null
	var/base = max(1, get_cyberpunk_estimated_base_price_for_type(item_type))
	var/datum/loadout_item/loadout = GLOB.all_loadout_datums[item_type]
	var/list/prices = list()
	for(var/tier in 0 to 5)
		prices += base * cp13_buyback_multiplier(loadout?.donator_level || 0, tier)
	return prices

/datum/cp13_passport/proc/quote_gear(obj/item/item, list/record, id)
	var/list/previous = id ? progress["items"][id] : null
	var/datum/loadout_item/loadout = GLOB.all_loadout_datums[item.type]
	var/factor = cp13_buyback_multiplier(loadout?.donator_level || 0, donor_tier)
	var/base = max(1, get_cyberpunk_estimated_base_price_for_type(item.type))
	var/price = previous ? 0 : base * factor
	var/list/matched = list()
	var/list/paid = previous?["item_modules"]?.Copy() || list()
	for(var/list/part as anything in record["item_modules"])
		var/found = FALSE
		for(var/list/old as anything in paid)
			if(deep_compare_list(part, old))
				paid -= list(old)
				matched += list(part)
				found = TRUE
				break
		if(!found)
			price += 50 * max(1, part["tier"])
	var/material_changed = !previous || !deep_compare_list(previous["item_materials"], record["item_materials"])
	var/frame_changed = previous && (previous["equipment_material"] != record["equipment_material"] || previous["weapon_material"] != record["weapon_material"])
	if(frame_changed)
		price += 50
	if(material_changed)
		price += max(0, round(base * (item.get_cyberpunk_material_value_multiplier() - 1)))
	if(previous)
		// If upgrades are declined, keep only the paid modules still on this exact item.
		var/list/kept = record.Copy()
		kept["item_modules"] = matched
		if(frame_changed)
			kept["equipment_material"] = previous["equipment_material"]
			kept["weapon_material"] = previous["weapon_material"]
		if(material_changed && price > 0)
			kept["item_materials"] = previous["item_materials"]
		progress["items"][id] = kept
	if(price > 0)
		offers[id || GUID()] = list("record" = record, "price" = CEILING(price, 1), "upgrade" = !!previous)

/datum/cp13_passport/proc/buy_offer(id)
	if(!istext(id) || !settled || frozen || !round_registry?.results_open())
		return FALSE
	var/list/offer = offers[id]
	if(!offer || progress["funds"] < offer["price"])
		return FALSE
	if(offer["vehicle"])
		if(!store_purchased_vehicle(offer["record"]))
			return FALSE
	else
		progress["items"][id] = offer["record"]
	offers -= id
	progress["funds"] -= offer["price"]
	save_history()
	return TRUE
