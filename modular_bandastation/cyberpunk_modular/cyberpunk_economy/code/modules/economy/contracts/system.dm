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
	var/list/corporations = list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT)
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
	for(var/id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT))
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
		player_documents += profile.number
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
	participants[player.ckey] = profile
	var/obj/item/card/id/card = person.get_idcard(FALSE)
	if(card && card.registered_name == person.real_name && !card.city_passport)
		card.city_passport = profile
	if(!roundend_registered)
		roundend_registered = TRUE
		SSticker.OnRoundend(CALLBACK(src, PROC_REF(open_results)))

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

/datum/cp13_rep_account/proc/remaining(datum/cp13_rep_account/author, now)
	var/last_award = awarded[author.owner_key]
	return isnull(last_award) ? 0 : max(0, last_award + 30 DAYS - now)

/datum/cp13_passport
	var/datum/cp13_rep_account/account
	var/character_id
	var/number
	var/full_name
	var/occupation
	var/resident = FALSE
	var/datum/weakref/subject
	var/show_photo = FALSE
	var/portrait
	var/next_photo = 0
	var/rep = 0
	var/list/reviews = list()
	var/list/stars = list(0, 0, 0)
	var/list/results = list()
	/// Round-local only. No account identifiers in the public review payload.
	var/list/reviewed_by = list()

/datum/cp13_passport/proc/load_history(list/saved)
	number = saved["number"]
	rep = saved["rep"] || 0
	show_photo = !!saved["show_photo"]
	stars = saved["stars"] || list(0, 0, 0)
	reviews = saved["reviews"] || list()
	results = saved["results"] || list()

/datum/cp13_passport/proc/history()
	return list("number" = number, "rep" = rep, "show_photo" = show_photo, "stars" = stars, "reviews" = reviews, "results" = results)

/datum/cp13_passport/proc/save_history()
	account?.storage?.set_key(character_id, history())

/datum/cp13_passport/proc/can_rate(datum/cp13_passport/author)
	return author?.account && (!account || author.account.owner_key != account.owner_key)

/datum/cp13_passport/proc/commend(datum/cp13_passport/author, now)
	if(!account || !can_rate(author) || account.remaining(author.account, now))
		return FALSE
	account.awarded = account.awarded.Copy()
	account.awarded[author.account.owner_key] = now
	account.rep++
	rep++
	account.storage?.set_key("rep", account.rep)
	account.storage?.set_key("awarded", account.awarded)
	save_history()
	return TRUE

/datum/cp13_passport/proc/review(datum/cp13_passport/author, rating, message)
	if(!can_rate(author) || reviewed_by[author.number] || !isnum(rating) || !(rating in list(0, 1, 2)))
		return FALSE
	if(!isnull(message) && !istext(message))
		return FALSE
	var/comment = message ? trim(strip_html(copytext_char(message, 1, 301), 300)) : ""
	if(comment && is_ic_filtered(comment))
		return FALSE
	reviewed_by[author.number] = TRUE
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
