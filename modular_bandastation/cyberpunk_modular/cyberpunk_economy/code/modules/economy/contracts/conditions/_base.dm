//CYBERPUNK BUILD - rebuild and delete before release

/datum/cyberpunk_contract_condition
	var/id = "generic"
	var/name = "Condition"
	var/description = ""
	var/target_text = ""
	var/target_area_text = ""
	var/target_type_text = ""
	var/target_type
	var/target_x = 0
	var/target_y = 0
	var/target_z = 0
	var/coordinate_radius = 0
	var/required_amount = 1
	var/delivered_amount = 0
	var/required_percent = 75
	var/minimum_quality = 0
	var/minimum_rarity = 0
	var/minimum_condition = 0


/datum/cyberpunk_contract_condition/proc/configure_from_contract(datum/cyberpunk_contract/contract, list/params)
	if(!contract)
		return
	target_text = contract.target_text
	required_amount = contract.required_amount
	delivered_amount = contract.delivered_amount
	required_percent = contract.required_percent
	if(params)
		var/new_area = reject_bad_text(params["target_area"], max_length = 64, ascii_only = FALSE)
		if(new_area)
			target_area_text = new_area
		var/new_type = reject_bad_text(params["target_type"], max_length = 256, ascii_only = TRUE)
		if(new_type)
			var/type_path = text2path(new_type)
			if(ispath(type_path, /atom))
				target_type_text = new_type
				target_type = type_path
		target_x = round(text2num(params["target_x"]))
		target_y = round(text2num(params["target_y"]))
		target_z = round(text2num(params["target_z"]))
		coordinate_radius = max(0, round(text2num(params["target_radius"])))
		minimum_quality = max(0, round(text2num("[params["minimum_quality"]]")))
		minimum_rarity = max(0, round(text2num("[params["minimum_rarity"]]")))
		minimum_condition = clamp(round(text2num("[params["minimum_condition"]]")), 0, 100)


/datum/cyberpunk_contract_condition/proc/to_ui_data()
	return list(
		"id" = id,
		"name" = name,
		"description" = description,
		"target" = target_text,
		"targetArea" = target_area_text,
		"targetType" = target_type_text,
		"targetX" = target_x,
		"targetY" = target_y,
		"targetZ" = target_z,
		"targetRadius" = coordinate_radius,
		"requiredAmount" = required_amount,
		"deliveredAmount" = delivered_amount,
		"requiredPercent" = required_percent,
		"minimumQuality" = minimum_quality,
		"minimumRarity" = minimum_rarity,
		"minimumCondition" = minimum_condition,
	)


/datum/cyberpunk_contract_condition/proc/to_failure_ui_data(datum/cyberpunk_contract/contract)
	return list(
		"id" = "[id]_deadline",
		"name" = "Deadline",
		"description" = "Fails if the contract is not completed before its deadline.",
	)


/datum/cyberpunk_contract_condition/proc/matches_target_text(atom/target)
	if(!target)
		return FALSE
	if(!target_text)
		return TRUE
	return findtext(target.name, target_text) || findtext("[target.type]", target_text) || findtext(target.declent_ru(NOMINATIVE), target_text)


/datum/cyberpunk_contract_condition/proc/matches_area(atom/target)
	if(!target_area_text)
		return TRUE
	var/area/target_area = get_area(target)
	return target_area && findtext(lowertext(target_area.name), lowertext(target_area_text))


/datum/cyberpunk_contract_condition/proc/matches_coordinates(atom/target)
	if(!target_x && !target_y && !target_z)
		return TRUE
	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return FALSE
	if(target_z && target_turf.z != target_z)
		return FALSE
	if(target_x && abs(target_turf.x - target_x) > coordinate_radius)
		return FALSE
	if(target_y && abs(target_turf.y - target_y) > coordinate_radius)
		return FALSE
	return TRUE


/datum/cyberpunk_contract_condition/proc/matches_type(atom/target)
	if(!target_type)
		return TRUE
	return istype(target, target_type)


/datum/cyberpunk_contract_condition/proc/matches_location(atom/target)
	return matches_area(target) && matches_coordinates(target)


/datum/cyberpunk_contract_condition/proc/matches_atom(atom/target)
	return matches_target_text(target) && matches_type(target) && matches_location(target)


/datum/cyberpunk_contract_condition/proc/record_atom(datum/cyberpunk_contract/contract, mob/living/user, atom/target)
	return FALSE


/datum/cyberpunk_contract_condition/proc/record_item(datum/cyberpunk_contract/contract, mob/living/user, obj/item/item, atom/turn_in_at)
	return FALSE


/datum/cyberpunk_contract_condition/proc/check_nearby(datum/cyberpunk_contract/contract, mob/living/user)
	return FALSE


/datum/cyberpunk_contract_condition/proc/on_accept(datum/cyberpunk_contract/contract, mob/living/user)
	return


/datum/cyberpunk_contract_condition/proc/on_timeout(datum/cyberpunk_contract/contract)
	return FALSE

/datum/cyberpunk_contract_condition/dungeon
	id = CYBERPUNK_CONTRACT_DUNGEON
	name = "Тайник подземелья"
	description = "Откройте финальный тайник в подземелье, указанном в контракте."

/datum/cyberpunk_contract_condition/proc/get_item_amount(obj/item/item)
	if(isstack(item))
		var/obj/item/stack/stack = item
		return stack.amount
	return 1


/datum/cyberpunk_contract_condition/proc/get_item_quality(obj/item/item)
	if(!item)
		return 0
	if(item.resource_quality)
		return round(100 * item.resource_quality / RESOURCE_QUALITY_EXCELLENT)
	return item.cyberpunk_quality


/datum/cyberpunk_contract_condition/proc/get_item_rarity(obj/item/item)
	if(!item)
		return 0
	if(("rarity" in item.vars) && isnum(item.vars["rarity"]))
		return item.vars["rarity"]
	if(("resource_rarity" in item.vars) && isnum(item.vars["resource_rarity"]))
		return item.vars["resource_rarity"]
	return cyberpunk_contract_rarity_rank(item.cyberpunk_rarity)


/proc/cyberpunk_contract_rarity_rank(rarity)
	var/static/list/rarities = list("trash" = 0, "common" = 1, "uncommon" = 2, "rare" = 3, "epic" = 4, "legendary" = 5)
	return rarities[rarity] || 0


/// Filled drinks are ordered for their contents, while empty containers can be ordered for their durability.
/proc/cyberpunk_contract_type_has_condition(obj/item/item_type)
	if(!ispath(item_type, /obj/item) || ispath(item_type, /obj/item/stack) || ispath(item_type, /obj/item/food))
		return FALSE
	if(ispath(item_type, /obj/item/reagent_containers/cup))
		var/obj/item/reagent_containers/cup/cup_type = item_type
		if(initial(cup_type.drink_type))
			return FALSE
	if(ispath(item_type, /obj/item/reagent_containers))
		var/obj/item/reagent_containers/container_type = item_type
		if(length(initial(container_type.list_reagents)))
			return FALSE
	return initial(item_type.uses_integrity) && initial(item_type.max_integrity) > 0


/proc/cyberpunk_contract_item_has_condition(obj/item/item)
	return item?.uses_integrity && item.max_integrity > 0 && cyberpunk_contract_type_has_condition(item.type)


/// Type requirements are shared by the picker and contract creation. Matching can include subtypes.
/proc/cyberpunk_contract_item_requirements(item_type)
	if(!ispath(item_type, /obj/item))
		return null
	var/static/list/cache = list()
	if(cache[item_type])
		return cache[item_type]

	var/static/list/crafted_types
	if(isnull(crafted_types))
		crafted_types = list()
		for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes + GLOB.cooking_recipes)
			if(ispath(recipe.result, /obj/item))
				crafted_types[recipe.result] = TRUE
		for(var/design_id in SSresearch.techweb_designs)
			var/datum/design/design = SSresearch.techweb_designs[design_id]
			if(ispath(design?.build_path, /obj/item))
				crafted_types[design.build_path] = TRUE

	var/supports_quality = FALSE
	var/supports_condition = FALSE
	var/default_quality
	var/list/rarities = list()
	for(var/obj/item/candidate as anything in valid_typesof(item_type))
		var/quality = initial(candidate.cyberpunk_quality)
		if(isnull(default_quality))
			default_quality = quality
		supports_quality ||= (quality != default_quality || initial(candidate.resource_quality) || crafted_types[candidate] \
			|| ispath(candidate, /obj/item/stack/ore) || ispath(candidate, /obj/item/stack/sheet) || length(initial(candidate.cyberpunk_module_slots)))
		supports_condition ||= cyberpunk_contract_type_has_condition(candidate)
		rarities |= cyberpunk_contract_rarity_rank(get_cyberpunk_effective_rarity_for_type(candidate))
	var/list/requirements = list(
		"quality" = supports_quality,
		"condition" = supports_condition,
		"rarities" = length(rarities) > 1 ? rarities : list(),
	)
	cache[item_type] = requirements
	return requirements


/datum/cyberpunk_contract_condition/proc/item_meets_requirements(obj/item/item)
	if(minimum_condition && (!cyberpunk_contract_item_has_condition(item) || item.get_cyberpunk_item_condition_percent() < minimum_condition))
		return FALSE
	return get_item_quality(item) >= minimum_quality && get_item_rarity(item) >= minimum_rarity
