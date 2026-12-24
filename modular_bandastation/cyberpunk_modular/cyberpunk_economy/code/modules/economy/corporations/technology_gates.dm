//CYBERPUNK CORPORATIONS - technology access gates for production and services.

/datum/techweb_node
	/// Standard technology is preinstalled in every major corporate network.
	var/cyberpunk_standard = FALSE
	/// Each major corporation can research or import this node independently.
	var/cyberpunk_open_research = FALSE

/datum/techweb_node/fundamental_sci
	cyberpunk_standard = TRUE

/datum/techweb_node/parts
	cyberpunk_standard = TRUE

/datum/techweb_node/programming
	cyberpunk_standard = TRUE

/datum/techweb_node/office_equip
	cyberpunk_standard = TRUE

/datum/techweb_node/cyberpunk_basic_tools
	id = "cyberpunk_basic_tools"
	display_name = "Базовые инструменты"
	description = "Общедоступные инструменты, кабели и сменные лампы."
	hidden = TRUE
	cyberpunk_standard = TRUE
	design_ids = list(
		"cable_coil", "welding_tool", "mini_welding_tool", "welding_helmet", "tscanner", "multitool",
		"wrench", "crowbar", "screwdriver", "wirecutters", "light_bulb", "light_tube",
		"cyberpunk_research_link", "business_vending_bus", "benn_corporate_vending_bus", "ryaznov_corporate_vending_bus",
		"cyberpunk_supplier_medical", "cyberpunk_supplier_trans_travel", "cyberpunk_supplier_ho_shi", "cyberpunk_supplier_blackrock",
	)

/datum/techweb_node/cyberpunk_first_aid
	id = "cyberpunk_first_aid"
	display_name = "Первая помощь"
	description = "Основы первой помощи, доврачебная диагностика и расходники."
	hidden = TRUE
	cyberpunk_standard = TRUE
	design_ids = list("blood_scanner", "blood_pack", "penlight", "stethoscope", "syringe", "dropper", "surgical_tape")

/datum/techweb_node/tackle_advanced
	cyberpunk_open_research = TRUE

/datum/techweb_node/sticky_advanced
	cyberpunk_open_research = TRUE

/datum/techweb_node/extreme_office
	cyberpunk_open_research = TRUE

/proc/resolve_cyberpunk_corporate_technology_id(technology_id)
	if(!istext(technology_id))
		return null
	if(cyberpunk_reorganized_corporations())
		switch(technology_id)
			if("benn_bioreactor")
				return "xenobiology"
			if("starlight_energy_portal", "unregulated_bluespace")
				return "cp_phase"
	switch(technology_id)
		if("benn_medtech")
			return "medbay_equip"
		if("benn_genetics")
			return "gene_engineering"
		if("benn_chemistry")
			return "chem_synthesis"
		if("benn_chemical_teg")
			return "chem_synthesis"
		if("benn_stealthware")
			return "cyber_implants"
		if("benn_bioarchive")
			return "bio_scan"
		if("ryaznov_tools")
			return "construction"
		if("ryaznov_fortification")
			return "construction"
		if("ryaznov_power")
			return "energy_manipulation"
		if("ryaznov_nuclear_block")
			return cyberpunk_reorganized_corporations() ? "fusion" : "plasma_control"
		if("ryaznov_robotics")
			return "robotics"
		if("ryaznov_blueprints")
			return "parts_adv"
		if("starlight_market")
			return "office_equip"
		if("starlight_delivery")
			return "material_proc"
		if("starlight_vehicle")
			return cyberpunk_reorganized_corporations() ? technology_id : "shuttle_eng"
		if("starlight_phase")
			return "applied_bluespace"
		if("starlight_route_archive")
			return "telecoms"
		if("gov_tax")
			return "consoles"
		if("gov_cameras")
			return "hud"
		if("gov_council")
			return "consoles"
		if("gov_armory")
			return "sec_equip"
		if("gov_city_directive")
			return "ai"
	return technology_id

/proc/get_cyberpunk_techweb_node_cost(datum/techweb_node/node)
	if(!node)
		return 0
	var/total_cost = 0
	for(var/cost_type in node.research_costs)
		total_cost += node.research_costs[cost_type]
	return total_cost

/proc/get_cyberpunk_techweb_node_corporation_id(datum/techweb_node/node)
	if(!istype(node))
		node = SSresearch.techweb_node_by_id(node)
	if(!node)
		return null
	if(cyberpunk_reorganized_corporations())
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		var/list/companies = tree.profiles[node.id]
		return length(companies) ? companies[1] : null
	if(node.cyberpunk_standard || node.cyberpunk_open_research)
		return null
	switch(node.id)
		if(TECHWEB_NODE_POSITRONIC_SPHERE)
			return CYBERPUNK_CORP_RYAZNOV
		if(TECHWEB_NODE_DONK_PRODUCTS)
			return CYBERPUNK_CORP_STARLIGHT
	if(node.id in SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache)
		var/cached_corporation_id = SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id]
		return cached_corporation_id == CYBERPUNK_CORP_GOVERNMENT ? CYBERPUNK_CORP_STARLIGHT : cached_corporation_id
	var/list/corporation_scores = list()
	for(var/design_id in node.design_ids)
		var/datum/design/design = SSresearch.techweb_design_by_id(design_id)
		var/corporation_id = design?.get_cyberpunk_technology_corporation_id()
		if(!corporation_id)
			continue
		corporation_scores[corporation_id] = (corporation_scores[corporation_id] || 0) + 1
	var/best_corporation
	var/best_score = 0
	for(var/corporation_id in corporation_scores)
		var/score = corporation_scores[corporation_id]
		if(score > best_score)
			best_score = score
			best_corporation = corporation_id
	if(best_corporation)
		if(best_corporation == CYBERPUNK_CORP_GOVERNMENT)
			best_corporation = CYBERPUNK_CORP_STARLIGHT
		SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id] = best_corporation
		return best_corporation
	var/search_text = lowertext("[node.id] [node.display_name] [node.description] [node.category]")
	if(findtext(search_text, "medical") || findtext(search_text, "chem") || findtext(search_text, "bio") || findtext(search_text, "gene") || findtext(search_text, "surgery") || findtext(search_text, "cyber"))
		SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id] = CYBERPUNK_CORP_BENN
		return CYBERPUNK_CORP_BENN
	if(findtext(search_text, "engineering") || findtext(search_text, "atmos") || findtext(search_text, "power") || findtext(search_text, "robot") || findtext(search_text, "mech") || findtext(search_text, "parts"))
		SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id] = CYBERPUNK_CORP_RYAZNOV
		return CYBERPUNK_CORP_RYAZNOV
	if(findtext(search_text, "service") || findtext(search_text, "cargo") || findtext(search_text, "mining") || findtext(search_text, "office") || findtext(search_text, "food") || findtext(search_text, "shuttle") || findtext(search_text, "bluespace"))
		SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id] = CYBERPUNK_CORP_STARLIGHT
		return CYBERPUNK_CORP_STARLIGHT
	if(findtext(search_text, "security") || findtext(search_text, "weapon") || findtext(search_text, "hud"))
		SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id] = CYBERPUNK_CORP_STARLIGHT
		return CYBERPUNK_CORP_STARLIGHT
	SScyberpunk_corporations.cyberpunk_techweb_node_corporation_cache[node.id] = null
	return null

/// Accept the ID of an existing recipe or its exact output type.
/proc/get_cyberpunk_syndicate_research(design_or_item_type)
	if(!SSresearch?.initialized || !cyberpunk_reorganized_corporations())
		return null
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	return tree.tier_four[design_or_item_type]

/datum/cyberpunk_corporation/proc/get_profile_research_cost(datum/techweb_node/node)
	if(!reorganized)
		return get_cyberpunk_techweb_node_cost(node)
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	switch(tree.tiers[node.id])
		if(0)
			return 0
		if(1)
			return TECHWEB_TIER_1_POINTS
		if(2)
			return TECHWEB_TIER_2_POINTS
		if(3)
			return TECHWEB_TIER_3_POINTS
		if(4)
			return TECHWEB_TIER_4_POINTS * (is_small_corporation() ? 1.5 : 1)
	return get_cyberpunk_techweb_node_cost(node)

/datum/cyberpunk_corporation/proc/profile_allows_node(datum/techweb_node/node)
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	return tree.available_to(id, node.id)

/datum/cyberpunk_corporation/proc/can_view_technology_node(datum/techweb_node/node)
	if(!node)
		return FALSE
	if(reorganized)
		return profile_allows_node(node)
	if(findtext(node.id, "cp_") == 1)
		return FALSE
	if(node.cyberpunk_standard || node.cyberpunk_open_research)
		return id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT)
	return get_cyberpunk_techweb_node_corporation_id(node) == id

/datum/cyberpunk_corporation/proc/can_operate_research_console(mob/user)
	var/mob/living/researcher = user
	return can_manage(user) || (istype(researcher) && researcher.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(id, "specialist")))

/datum/cyberpunk_corporation/proc/can_produce_technology_design(datum/design/design)
	var/technology_id = design.get_cyberpunk_required_technology_id()
	if(!technology_id)
		return FALSE
	var/datum/techweb_node/node = SSresearch.techweb_node_by_id(technology_id)
	if(reorganized)
		if(!has_technology(technology_id))
			return FALSE
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		for(var/part_key in tree.module_keys[design.id])
			if(!has_technology(part_key))
				return FALSE
		return TRUE
	if((node?.cyberpunk_standard || node?.cyberpunk_open_research) && (design.id in node.design_ids))
		return has_technology(technology_id)
	var/source_id = design.get_cyberpunk_design_source(technology_id)
	return source_id && can_use_technology(source_id, technology_id)

/datum/cyberpunk_corporation/proc/can_use_technology(source_corporation_id, technology_id)
	if(!technology_id)
		return TRUE
	technology_id = resolve_cyberpunk_corporate_technology_id(technology_id)
	source_corporation_id = SScyberpunk_corporations.cyberpunk_normalize_corporation_id(source_corporation_id || id)
	if(source_corporation_id == id)
		return owns_technology(technology_id)
	return stolen_technologies[technology_id] == source_corporation_id

/proc/get_cyberpunk_corporate_research_web(atom/movable/device, corporation_id)
	corporation_id ||= SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(device))
	if(!(corporation_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()))
		return null
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(!corporation)
		corporation = SScyberpunk_corporations.create_cyberpunk_corporation(corporation_id)
	if(!corporation.research_web)
		corporation.research_web = new(corporation, capitalize(corporation_id))
	return corporation.research_web

/datum/techweb/cyberpunk_corporate
	var/datum/cyberpunk_corporation/corporation
	/// Design catalog indexed by the technology that unlocks each design.
	var/static/list/designs_by_technology

/datum/techweb/cyberpunk_corporate/New(datum/cyberpunk_corporation/owner, manufacturer)
	corporation = owner
	id = "[owner.name] R&D"
	organization = manufacturer
	. = ..()
	if(!designs_by_technology)
		designs_by_technology = list()
		for(var/design_id in SSresearch.techweb_designs)
			var/datum/design/design = SSresearch.techweb_designs[design_id]
			var/technology_id = design.get_cyberpunk_required_technology_id()
			if(technology_id)
				LAZYADD(designs_by_technology[technology_id], design)
	sync_research()

/datum/techweb/cyberpunk_corporate/proc/sync_research()
	for(var/technology_id in SSresearch.techweb_nodes)
		// Imported nodes use the same recipe index as the company's own research.
		if(!corporation.has_technology(technology_id))
			continue
		researched_nodes[technology_id] = TRUE
		hidden_nodes -= technology_id
		for(var/datum/design/design as anything in designs_by_technology[technology_id])
			if(!researched_designs[design.id])
				add_design(design)

// Corporate research and imports are validated by the corporation before being mirrored here.
/datum/techweb/cyberpunk_corporate/research_node(datum/techweb_node/node, force, auto_adjust_cost, get_that_dosh, atom/research_source)
	return FALSE

/datum/techweb/cyberpunk_corporate/add_design(datum/design/design, custom, list/add_to)
	if(custom || !design || !corporation.can_produce_technology_design(design))
		return FALSE
	return ..()

/datum/techweb/cyberpunk_corporate/update_node_status(datum/techweb_node/node)
	return

/datum/techweb/cyberpunk_corporate/boost_techweb_node(datum/techweb_node/node, list/pointlist)
	return FALSE

/datum/techweb/cyberpunk_corporate/copy_research_to(datum/techweb/receiver)
	return FALSE

/datum/design/proc/get_cyberpunk_technology_search_text()
	var/search_text = lowertext("[id] [name] [desc] [build_path]")
	for(var/category_entry in category)
		search_text += " [lowertext("[category_entry]")]"
	return search_text

/datum/design/proc/cyberpunk_technology_text_has(list/needles)
	var/search_text = get_cyberpunk_technology_search_text()
	for(var/needle in needles)
		if(findtext(search_text, lowertext("[needle]")))
			return TRUE
	return FALSE

/datum/design/proc/get_cyberpunk_technology_corporation_id()
	if(cyberpunk_technology_corporation_id)
		return SScyberpunk_corporations.cyberpunk_normalize_corporation_id(cyberpunk_technology_corporation_id)
	if(cyberpunk_technology_text_has(list("robot", "robotic", "robotics", "cyborg", "borg", "mech", "mecha", "mechfab", "exosuit", "ai core", "ai upgrade")))
		return CYBERPUNK_CORP_RYAZNOV
	if(cyberpunk_technology_text_has(list("xeno", "xenobio", "xenobiology", "slime", "dna", "gene", "genetic", "mutation", "mutat", "limb", "organ", "medical", "surgery", "surgical", "chem", "pharma", "health", "cryo")))
		return CYBERPUNK_CORP_BENN
	if(cyberpunk_technology_text_has(list("cargo", "supply", "mining", "miner", "ore", "delivery", "market", "vendor", "vending", "service", "kitchen", "bar", "botany", "hydroponic", "janitor", "entertainment", "tourism")))
		return CYBERPUNK_CORP_STARLIGHT
	if(cyberpunk_technology_text_has(list("engineering", "engineer", "atmos", "power", "apc", "construction", "machine", "machinery", "stock part", "stock_parts", "capacitor", "matter bin", "servo", "scanning module", "telecomms", "tools")))
		return CYBERPUNK_CORP_RYAZNOV
	if(departmental_flags & DEPARTMENT_BITFLAG_MEDICAL)
		return CYBERPUNK_CORP_BENN
	if(departmental_flags & DEPARTMENT_BITFLAG_ENGINEERING)
		return CYBERPUNK_CORP_RYAZNOV
	if(departmental_flags & (DEPARTMENT_BITFLAG_CARGO | DEPARTMENT_BITFLAG_SERVICE))
		return CYBERPUNK_CORP_STARLIGHT
	return null

/// Field equipment may be used, salvaged and resold, but must never be generated by
/// city supply or copied from an analyzer. Both CP13 maps share these restrictions.
/proc/cp13_slime_farm_only(product_type)
	var/static/list/field_stock = typecacheof(list(
		/obj/item/slime_scanner,
		/obj/item/circuitboard/computer/xenobiology,
		/obj/machinery/computer/camera_advanced/xenobio,
		/obj/machinery/camera/cp13_slime_farm,
		/obj/item/circuitboard/machine/processor/slime,
		/obj/machinery/processor/slime,
		/obj/item/circuitboard/machine/monkey_recycler,
		/obj/machinery/monkey_recycler,
		/obj/machinery/cp13_mutatoxin_station,
		/obj/machinery/smartfridge/extract/preloaded,
		/obj/item/slime_extract,
		/mob/living/basic/slime,
	))
	return ispath(product_type) && field_stock[product_type] && cyberpunk_genetics_map()

/datum/design/proc/get_cyberpunk_required_technology_id()
	if(cp13_slime_farm_only(build_path))
		return null
	if(cyberpunk_reorganized_corporations())
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		return tree.tier_four[build_path] || tree.by_design[id]
	if(istype(src, /datum/design/cp13_restricted))
		return null
	if(cyberpunk_required_technology_id)
		return resolve_cyberpunk_corporate_technology_id(cyberpunk_required_technology_id)
	var/source_id = get_cyberpunk_technology_corporation_id()
	var/fallback_node_id
	var/matching_node_id
	for(var/node_entry as anything in unlocked_by)
		var/datum/techweb_node/node
		if(istype(node_entry, /datum/techweb_node))
			node = node_entry
		else
			node = SSresearch.techweb_node_by_id(node_entry)
		if(!node)
			continue
		if(node.cyberpunk_standard || node.cyberpunk_open_research)
			return node.id
		var/node_owner = get_cyberpunk_techweb_node_corporation_id(node)
		if(!node_owner)
			continue
		fallback_node_id ||= node.id
		if(node_owner == source_id)
			matching_node_id ||= node.id
	if(matching_node_id || fallback_node_id)
		return matching_node_id || fallback_node_id
	switch(source_id)
		if(CYBERPUNK_CORP_BENN)
			if(cyberpunk_technology_text_has(list("dna", "gene", "genetic", "mutation", "mutat", "xeno", "xenobio", "xenobiology", "slime", "limb", "organ")))
				return "gene_engineering"
			if(cyberpunk_technology_text_has(list("chem", "pharma", "reagent", "toxin", "acid")))
				return "chem_synthesis"
			if(cyberpunk_technology_text_has(list("implant", "cybernetic", "augment", "stealth")))
				return "cyber_implants"
			return "medbay_equip"
		if(CYBERPUNK_CORP_RYAZNOV)
			if(cyberpunk_technology_text_has(list("robot", "robotic", "robotics", "cyborg", "borg", "mech", "mecha", "mechfab", "exosuit", "ai core", "ai upgrade")))
				return "robotics"
			if(cyberpunk_technology_text_has(list("power", "apc", "cell", "battery", "charger", "shield", "energy")))
				return "energy_manipulation"
			if(cyberpunk_technology_text_has(list("armor", "plating", "reinforced", "barricade", "wall", "structure", "fort")))
				return "construction"
			if(cyberpunk_technology_text_has(list("archive", "blueprint", "production", "fabricator", "optimizer", "overclock")))
				return "parts_adv"
			return "construction"
		if(CYBERPUNK_CORP_STARLIGHT)
			if(cyberpunk_technology_text_has(list("vehicle", "shuttle", "transit", "transport", "bluespace", "teleport")))
				return "shuttle_eng"
			if(cyberpunk_technology_text_has(list("phase", "blink", "relay", "cyberspace")))
				return "applied_bluespace"
			if(cyberpunk_technology_text_has(list("delivery", "cargo", "supply", "mining", "miner", "ore", "route", "beacon")))
				return "material_proc"
			if(cyberpunk_technology_text_has(list("archive", "statistics", "tracking", "camera", "network")))
				return "telecoms"
			return "office_equip"
	return null

/datum/design/proc/get_cyberpunk_design_source(technology_id, manufacturer_corporation_id)
	if(!technology_id)
		return null
	if(cyberpunk_reorganized_corporations())
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		if(!tree.tiers[technology_id])
			return null
		if(manufacturer_corporation_id && tree.available_to(manufacturer_corporation_id, technology_id))
			return manufacturer_corporation_id
		var/list/companies = tree.profiles[technology_id]
		return length(companies) ? companies[1] : null
	var/datum/techweb_node/node = SSresearch.techweb_node_by_id(technology_id)
	if(node?.cyberpunk_standard && (id in node.design_ids))
		return null
	if(node?.cyberpunk_open_research && (id in node.design_ids))
		return manufacturer_corporation_id
	if(cyberpunk_required_technology_id || node?.cyberpunk_standard)
		return get_cyberpunk_technology_corporation_id() || get_cyberpunk_techweb_node_corporation_id(node)
	return get_cyberpunk_techweb_node_corporation_id(node) || get_cyberpunk_technology_corporation_id()

/datum/design/proc/get_cyberpunk_required_technology_name()
	var/technology_id = get_cyberpunk_required_technology_id()
	if(!technology_id)
		return null
	if(cyberpunk_reorganized_corporations())
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		return tree.titles[technology_id] || technology_id
	var/datum/techweb_node/node = SSresearch.techweb_nodes[technology_id]
	return node?.display_name || technology_id

/datum/design/proc/can_build_cyberpunk_corporate_technology(obj/machinery/rnd/production/fabricator, mob/user = null, silent = FALSE)
	if(cyberpunk_reorganized_corporations())
		return cp13_can_fabricate(fabricator.stored_research)
	if(istype(src, /datum/design/cp13_restricted) || cp13_slime_farm_only(build_path))
		return FALSE
	var/technology_id = get_cyberpunk_required_technology_id()
	if(!technology_id)
		return TRUE
	var/fabricator_corporation_id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(fabricator))
	if(!fabricator_corporation_id)
		return TRUE
	var/datum/cyberpunk_corporation/fabricator_corporation = SScyberpunk_corporations.get_cyberpunk_corporation(fabricator_corporation_id)
	if(fabricator_corporation?.can_produce_technology_design(src))
		return TRUE
	if(!silent)
		var/source_id = get_cyberpunk_design_source(technology_id)
		var/datum/cyberpunk_corporation/source_corporation = SScyberpunk_corporations.get_cyberpunk_corporation(source_id)
		var/technology_name = get_cyberpunk_required_technology_name()
		to_chat(user, span_warning("[fabricator] lacks [source_corporation?.name || source_id] technology: [technology_name]."))
	return FALSE

/datum/cyberpunk_corporation/proc/get_service_required_technology(service_id)
	if(reorganized)
		switch(service_id)
			if("medical", "technical", "delivery")
				return null
			if("body")
				return id == CYBERPUNK_CORP_MEDICAL ? TECHWEB_NODE_GENE_ENGINEERING : "cp_stasis"
			if("stealth")
				return "cp_infiltration"
			if("chemistry")
				return TECHWEB_NODE_CHEM_SYNTHESIS
			if("transport")
				return TECHWEB_NODE_SHUTTLE_ENG
			if("influence")
				return TECHWEB_NODE_TELECOMS
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			switch(service_id)
				if("medical")
					return "medbay_equip"
				if("body")
					return "gene_engineering"
				if("stealth")
					return "cyber_implants"
				if("chemistry")
					return "chem_synthesis"
		if(CYBERPUNK_CORP_RYAZNOV)
			switch(service_id)
				if("technical")
					return "construction"
				if("salvage")
					return "parts_adv"
				if("fortify")
					return "construction"
				if("power")
					return "energy_manipulation"
		if(CYBERPUNK_CORP_STARLIGHT)
			switch(service_id)
				if("delivery")
					return "material_proc"
				if("return")
					return "office_equip"
				if("transport")
					return "shuttle_eng"
				if("influence")
					return "telecoms"
	return null

/// A personal print signature is not a research license. Standalone lathes have only
/// the starter catalog and their own machine-exclusive recipes.
/datum/design/proc/cp13_can_fabricate(datum/techweb/web)
	// The base autolathe includes the scanner even without research.
	if(cp13_slime_farm_only(build_path))
		return FALSE
	if(!cyberpunk_reorganized_corporations())
		return TRUE
	var/technology_id = get_cyberpunk_required_technology_id()
	if(!technology_id)
		var/datum/cp13_research_tree/catalog = cp13_research_tree()
		return !catalog.conditional_types[build_path] && !istype(src, /datum/design/cp13_restricted) && !(id in list("cyberpunk_supplier_ho_shi", "cyberpunk_supplier_blackrock"))
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	if(tree.tiers[technology_id] == 0)
		return TRUE
	var/datum/techweb/cyberpunk_corporate/company_web = web
	return istype(company_web) && company_web.corporation.can_produce_technology_design(src)

/// CP13 keeps its own progression. The station techweb is shared by other maps and must stay intact.
/proc/cp13_research_tree()
	RETURN_TYPE(/datum/cp13_research_tree)
	// A static initializer runs before SSresearch has indexed the live recipes.
	var/static/datum/cp13_research_tree/tree
	if(!tree || (!length(tree.recipes) && length(SSresearch?.techweb_nodes)))
		tree = new
	return tree

/datum/cp13_research_tree
	var/list/tiers = list()
	var/list/profiles = list()
	var/list/parent = list()
	var/list/children = list()
	var/list/by_design = list()
	var/list/tier_four = list()
	var/list/recipes = list()
	var/list/output_names = list()

	var/list/titles = list()
	var/list/directions = list()
	var/list/by_type = list()
	/// Additional licenses consumed by a factory preset. Installing a physical module is unrestricted.
	var/list/module_keys = list()
	/// Lists initialized per object are not exposed by initial(type.var). Check preset bills
	/// of materials without creating 64 live guns and suits during SSresearch initialization.
	var/list/preset_parts = list()
	/// Unique or conditional variants do not become catalog products by inheriting a base type.
	var/list/conditional_types = list()
	var/list/repair_stock = list()
	var/list/experiments = list()
	var/list/samples = list()

/datum/cp13_research_tree/proc/key_for_type(product_type)
	return by_type[product_type]

/datum/cp13_research_tree/proc/register_node(key, list/companies, tier, previous, title, direction, list/ids)
	tiers[key] = tier
	profiles[key] = companies
	titles[key] = title
	directions[key] = direction
	if(previous)
		parent[key] = previous
		LAZYADD(children[previous], key)
	for(var/design_id in ids)
		by_design[design_id] = key

/datum/cp13_research_tree/proc/experiment(key, title, list/required)
	experiments[key] = title
	samples[key] = required

/datum/cp13_research_tree/proc/index_product(product_type, key)
	if(!ispath(product_type, /obj))
		return
	var/old_key = by_type[product_type]
	if(!old_key || tiers[key] > tiers[old_key])
		by_type[product_type] = key
	if(tiers[key] == 4)
		tier_four[product_type] = by_type[product_type]

/datum/cp13_research_tree/proc/available_to(company_id, key)
	if(isnull(tiers[key]) || !(company_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_MEDICAL)))
		return FALSE
	var/list/companies = profiles[key]
	return !length(companies) || (company_id in companies)

/datum/cp13_research_tree/New()
	. = ..()
	register_catalog()
	register_experiments()
	for(var/design_id in by_design)
		var/datum/design/design = SSresearch?.techweb_designs?[design_id]
		if(!design)
			continue
		var/key = by_design[design_id]
		index_product(design.build_path, key)
		if(ispath(design.build_path, /obj/item/circuitboard))
			var/obj/item/circuitboard/board = design.build_path
			index_product(initial(board.build_path), key)

	register_variants()
	register_presets()
	// A second recipe for the exact same item cannot lower the requirement.
	for(var/design_id in SSresearch?.techweb_designs)
		var/datum/design/design = SSresearch.techweb_designs[design_id]
		var/key = by_design[design_id]
		var/physical_key = by_type[design.build_path]
		if(physical_key && !conditional_types[design.build_path] && (!key || tiers[physical_key] > tiers[key]))
			key = physical_key
			by_design[design_id] = key
		if(!key)
			continue
		LAZYADD(recipes[key], design_id)
		var/label = design.name
		if(ispath(design.build_path, /obj/item))
			var/obj/item/product = design.build_path
			var/list/additional
			for(var/part in preset_parts[product])
				var/part_key = by_type[part]
				if(part_key && part_key != key)
					LAZYOR(module_keys[design_id], part_key)
					LAZYOR(additional, titles[part_key])
			if(length(additional))
				label += " · также [additional.Join(", ")]"
		LAZYADD(output_names[key], label)
		if(tiers[key] == 4)
			tier_four[design_id] = key

/datum/cp13_research_tree/proc/register_catalog()

	// Старт
	register_node("cyberpunk_basic_tools", list(), 0, null, "Базовые инструменты", "Старт", list(
		"cable_coil", "welding_tool", "mini_welding_tool", "welding_helmet", "tscanner",
		"multitool", "wrench", "crowbar", "screwdriver", "wirecutters",
		"light_bulb", "light_tube", "cyberpunk_research_link", "micro_servo", "basic_battery",
		"basic_capacitor", "basic_cell", "basic_matter_bin", "basic_micro_laser", "basic_scanning",
		"rdserver", "rdservercontrol", "rdconsole", "tech_disk", "circuit_imprinter",
		"pickaxe", "shovel", "autolathe",
	))
	register_node("cyberpunk_first_aid", list(), 0, null, "Первая помощь", "Старт", list(
		"blood_scanner", "blood_pack", "penlight", "stethoscope", "syringe",
		"dropper", "surgical_tape",
	))

	// Мастерская
	register_node("parts", list(), 1, "cyberpunk_basic_tools", "Детали и датчики", "Мастерская", list(
		"high_battery", "high_cell", "miniature_power_cell", "condenser", "igniter",
		"infrared_emitter", "prox_sensor", "signaler", "timer", "voice_analyzer",
		"health_sensor", "sflash", "apc_control", "powermonitor", "power_connector",
		"cell_charger", "cyberpunk_corporate_energy_uplink_board", "cyberpunk_corporate_collector_board", "cyberpunk_apartment_collector_board",
	))
	register_node("fundimental_sci", list(), 1, "cyberpunk_basic_tools", "Лабораторные приборы", "Мастерская", list(
		"doppler_array", "experimentor", "destructive_analyzer", "destructive_scanner", "experi_scanner",
		"laptop", "portadrive_basic", "portadrive_advanced", "portadrive_super", "rdd",
	))
	register_node("construction", list(), 1, "cyberpunk_basic_tools", "Стройка и сборка", "Мастерская", list(
		"circuit_imprinter_offstation", "solarcontrol", "solar_panel", "solar_tracker", "power_control",
		"airalarm_electronics", "airlock_board", "firealarm_electronics", "firelock_board", "trapdoor_electronics",
		"blast", "ignition", "big_manipulator", "airlock_painter", "decal_painter",
		"rwd", "crossing_signal", "guideway_sensor", "manuunloader", "manusmelter",
		"manucrusher", "manucrafter", "manulathe", "manusorter", "manurouter",
		"mailsorter", "mechfab", "rods", "tool_box",
	))
	register_node("atmos", list(), 1, "cyberpunk_basic_tools", "Воздух и климат", "Мастерская", list(
		"atmos_control", "atmosalerts", "thermomachine", "space_heater", "scrubber",
		"generic_tank", "oxygen_tank", "plasma_tank", "plasmaman_tank_belt", "plasmarefiller",
		"extinguisher", "pocketfireextinguisher", "gas_filter", "plasmaman_gas_filter", "analyzer",
		"pipe_painter",
	))
	register_node("parts_upg", list(), 2, "parts", "Улучшенные детали", "Мастерская", list(
		"rped", "high_micro_laser", "adv_capacitor", "nano_servo", "adv_matter_bin",
		"adv_scanning", "super_battery", "super_cell", "ryaznov_wear_buffer", "ryaznov_service_bus",
		"manipulator_task_disk",
	))
	register_node("exp_tools", list(), 2, "construction", "Монтажные инструменты", "Мастерская", list(
		"flatpacker", "handdrill", "exwelder", "jawsoflife", "rangedanalyzer",
		"rtd_loaded", "mech_rcd", "rcd_loaded", "rcd_ammo", "weldingmask",
		"magboots", "bright_helmet", "rld_mini", "photon_cannon", "adv_fire_extinguisher",
		"bolter_wrench", "rpd_loaded", "engine_goggles",
	))
	register_node("parts_adv", list(), 3, "parts_upg", "Точные детали", "Мастерская", list(
		"ultra_micro_laser", "super_capacitor", "pico_servo", "super_matter_bin", "phasic_scanning",
		"hyper_battery", "hyper_cell",
	))
	register_node("rcd_upgrade", list(), 3, "exp_tools", "Модули РСУ", "Мастерская", list(
		"rcd_upgrade_silo_link", "rcd_upgrade_anti_interrupt", "rcd_upgrade_cooling", "rcd_upgrade_frames", "rcd_upgrade_furnishing",
		"rcd_upgrade_simple_circuits", "rpd_upgrade_unwrench",
	))
	register_node("parts_bluespace", list(), 4, "parts_adv", "Блюспейс-детали и БС РПЕД", "Мастерская", list(
		"bs_rped", "quadultra_micro_laser", "quadratic_capacitor", "femto_servo", "bluespace_matter_bin",
		"triphasic_scanning", "bluespace_battery", "bluespace_cell",
	))

	// Город и быт
	register_node("office_equip", list(), 1, "cyberpunk_basic_tools", "Рабочее место", "Город и быт", list(
		"fax", "sec_pen", "roll", "universal_scanner", "sticky_tape",
		"toner_large", "toner", "boxcutter", "bounced_radio", "radio_headset",
		"earmuffs", "chisel", "spraycan", "radio_entertainment", "photocopier",
		"biscuit", "confidential_biscuit",
	))
	register_node("cp13_retail", list(), 1, "cyberpunk_basic_tools", "Магазин и договоры", "Город и быт", list(
		"business_vending_bus", "handlabel", "desttagger", "packagewrap", "ticket_machine",
		"cyberpunk_corporate_data_terminal_board", "cyberpunk_corporate_terminal_board", "generic_corporate_vending_bus", "barcode_scanner", "vendor",
		"custom_vendor_refill",
	))
	register_node("sanitation", list(), 1, "cyberpunk_basic_tools", "Городской быт", "Город и быт", list(
		"toy_balloon", "pet_carrier", "camera_film", "camera", "razor",
		"bucket", "mop", "wet_floor_sign", "pushbroom", "normtrash",
		"wirebrush", "flashlight", "flare", "water_balloon", "advmop",
		"light_replacer", "spraybottle", "paint_remover", "beartrap", "buffer",
		"vacuum", "washing_machine", "plastic_trees", "plastic_necklace", "ring_holder",
		"plastic_box", "tinfoil_hat",
	))
	register_node("cafeteria_equip", list(), 1, "cyberpunk_first_aid", "Кухня и продукты", "Город и быт", list(
		"griddle", "microwave", "bowl", "plate", "oven_tray",
		"servingtray", "tongs", "spoon", "fork", "kitchen_knife",
		"plastic_spoon", "plastic_fork", "plastic_knife", "shaker", "drinking_glass",
		"shot_glass", "coffee_cartridge", "coffeemaker", "coffeepot", "syrup_bottle",
		"foodtray", "restaurant_portal", "deepfryer", "oven", "stove",
		"range", "processor", "gibber", "reagentgrinder",
		"microwave_engineering", "smartfridge", "dehydrator", "sheetifier", "fat_sucker",
		"dish_drive", "roastingstick", "teapot", "cleaver",
	))
	register_node("consoles", list(), 2, "office_equip", "Городские терминалы", "Город и быт", list(
		"cyberpunk_government_import_board", "cyberpunk_government_terminal_board", "cyberpunk_council_emergency_monitor_board",
		"comconsole", "automated_announcement", "cargo", "cargorequest", "med_data",
		"crewconsole", "bankmachine", "account_console", "idcard", "c-reader",
		"libraryconsole", "libraryscanner", "bookbinder", "bounty_pad_control", "bounty_pad",
		"digital_clock_frame", "telescreen_research", "telescreen_ordnance", "telescreen_interrogation", "telescreen_prison",
		"telescreen_bar", "telescreen_entertainment",
	))
	register_node("gaming", list(), 2, "sanitation", "Досуг и интерьер", "Город и быт", list(
		"arcade_battle", "arcade_orion", "slotmachine", "mauna_mug", "rolling_table",
		"plasticducky", "toy_armblade", "toygun", "capbox", "foam_dart",
	))
	register_node("cp13_pub", list(), 2, "cafeteria_equip", "Бар и розлив", "Город и быт", list("soda_dispenser", "beer_dispenser", "plumbing_rcd_service"))

	// Автоматика
	register_node("programming", list(), 1, "cyberpunk_basic_tools", "Электроника и логика", "Автоматика", list(
		"component_printer", "module_duplicator", "circuit_multitool", "compact_remote_shell", "usb_cable",
		"integrated_circuit", "comp_arctan2", "comp_arithmetic", "comp_assoc_list_pick", "comp_assoc_list_remove",
		"comp_assoc_list_set", "comp_binary_convert", "comp_clock", "comp_comparison", "comp_concat",
		"comp_concat_list", "comp_decimal_convert", "comp_delay", "comp_direction", "comp_element_find",
		"comp_filter_list", "comp_foreach", "comp_format", "comp_format_assoc", "comp_get_column",
		"comp_health", "comp_health_state", "comp_index", "comp_index_assoc", "comp_index_table",
		"comp_laserpointer", "comp_length", "comp_light", "comp_list_add", "comp_list_assoc_literal",
		"comp_list_clear", "comp_list_literal", "comp_list_pick", "comp_list_remove", "comp_logic",
		"comp_matscanner", "comp_multiplexer", "comp_not", "comp_pinpointer", "comp_pressuresensor",
		"comp_random", "comp_reagents", "comp_select_query", "comp_self", "comp_set_variable_trigger",
		"comp_soundemitter", "comp_species", "comp_split", "comp_string_contains", "comp_tempsensor",
		"comp_textcase", "comp_timepiece", "comp_toggle", "comp_tonumber", "comp_tostring",
		"comp_trigonometry", "comp_typecast", "comp_typecheck", "comp_wire_bundle", "comp_concert_listener",
		"comp_concert_master",
	))
	register_node("cp13_comps", list(), 2, "programming", "Сеть и контроллеры", "Автоматика", list(
		"comp_access_checker", "comp_gps", "comp_hear", "comp_id_access_reader", "comp_id_getter",
		"comp_id_info_reader", "comp_mmi", "comp_module", "comp_ntnet_receive", "comp_ntnet_send",
		"comp_ntnet_send_list_literal", "comp_nfc_send", "comp_nfc_receive", "comp_radio", "comp_router",
		"comp_speech", "comp_view_sensor", "comp_wirenet_receive", "comp_wirenet_send", "comp_wirenet_send_literal",
	))

	// Сеть
	register_node("telecoms", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Связь и ретрансляция", "Сеть", list(
		"comm_server", "ntnet_relay", "s_hub", "s_messaging", "s_server",
		"s_processor", "s_relay", "s_bus", "s_broadcaster", "s_receiver",
		"s_amplifier", "s_analyzer", "s_ansible", "s_crystal", "s_filter",
		"s_transmitter", "s_treatment", "cp13_benn_access_board",
	))
	register_node("cp13_deck", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Ручные деки и носители", "Сеть", list("cp13_benn_gloves_cheap", "cp13_benn_blank_disk"))
	register_node("cp13_netparts", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Расширение памяти и шины", "Сеть", list("starlight_grounding_bus", "starlight_sensor_bus", "ci-ex-disk"))
	register_node("bitrunning", list(CYBERPUNK_CORP_BENN), 2, "cp13_deck", "Деки и капсулы подключения", "Сеть", list("quantum_console", "netpod", "cp13_benn_gloves_cyberdeck"))
	register_node("programmed_server", list(CYBERPUNK_CORP_BENN), 2, "cp13_netparts", "Серверы и сетевые шины", "Сеть", list("server_shell", "starlight_grounding_bus_t2", "starlight_sensor_bus_t2", "cp13_benn_ex_disk_t2"))
	register_node("circuit_shells", list(CYBERPUNK_CORP_BENN), 2, "telecoms", "Программируемые оболочки", "Сеть", list(
		"assembly_shell", "bot_shell", "controller_shell", "dispenser_shell", "door_shell",
		"gun_shell", "implant_shell", "keyboard_shell", "module_shell", "money_bot_shell",
		"scanner_gate_shell", "scanner_shell", "undertile_shell", "wallmount_shell", "comp_equip_action",
	))
	register_node("cp13_cyber", list(CYBERPUNK_CORP_BENN), 2, "telecoms", "Терминалы и компиляция", "Сеть", list("cp13_benn_compiler_board", "cp13_benn_demon_compiler"))
	register_node("cp_network", list(CYBERPUNK_CORP_BENN), 3, "programmed_server", "Сетевое оборудование", "Сеть", list("ryaznov_vending_cyberspace_relay", "starlight_grounding_bus_t3", "starlight_sensor_bus_t3", "cp13_benn_ex_disk_t3"))
	register_node("cp13_topdeck", list(CYBERPUNK_CORP_BENN), 3, "bitrunning", "Профессиональные деки", "Сеть", list("cp13-ai-uplink", "cp13_benn_gloves_advanced"))
	register_node("cp13_loot", list(CYBERPUNK_CORP_BENN), 3, "cp13_cyber", "Извлечение сетевых грузов", "Сеть", list("byteforge", "cp13_benn_dedigitizer_board"))
	register_node("cp_intrusion", list(CYBERPUNK_CORP_BENN), 4, "cp_network", "Подавление связи", "Сеть", list("cp4_flash", "cp4_jammer", "cp4_emp_implant", "cp4_pulse_emp"))
	register_node("cp13_jack", list(CYBERPUNK_CORP_BENN), 4, "cp13_topdeck", "Электронный доступ", "Сеть", list("cp4_doorjack", "cp4_emag", "cp4_hacker"))

	// Нейротехнологии
	register_node("augmentation", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_first_aid", "Нейромодули", "Нейротехнологии", list("cp13-skull", "ci-stress-analyzer", "cp13_benn_cyberdeck"))
	register_node("cp13_reflex", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_first_aid", "Мониторинг и настройка навыков", "Нейротехнологии", list("skill_station", "ci-biomonitor"))
	register_node("bci", list(CYBERPUNK_CORP_BENN), 2, "augmentation", "Мозговой интерфейс", "Нейротехнологии", list(
		"bci_implanter", "bci_shell", "comp_bar_overlay", "comp_camera_bci", "comp_counter_overlay",
		"comp_install_detector", "comp_object_overlay", "comp_reagent_injector", "comp_target_intercept", "comp_thought_listener",
		"comp_vox", "cp13-skull-t2",
	))
	register_node("cp13_os", list(CYBERPUNK_CORP_BENN), 2, "augmentation", "Встроенные деки", "Нейротехнологии", list("cp13_benn_cyberdeck_t2"))
	register_node("cp13_reflex2", list(CYBERPUNK_CORP_BENN), 2, "cp13_reflex", "Боевые ОС и ускорители", "Нейротехнологии", list("ci-kerenzikov", "ci-sandevistan", "cp13_benn_berserk", "cp13_benn_eagle"))
	register_node("combat_implants", list(CYBERPUNK_CORP_BENN), 3, "bci", "Нейроускорители", "Нейротехнологии", list(
		"cp13-skull-t3", "cp13-pain-editor", "ci-antidrop", "ci-antistun", "ci-shock-absorber",
	))
	register_node("cp13_mind", list(CYBERPUNK_CORP_BENN), 3, "cp13_os", "Запись сознания и встроенные деки Т3", "Нейротехнологии", list("surgery_cortex_imprint", "surgery_cortex_imprint_mechanic", "cp13_benn_cyberdeck_t3", "cp13_benn_engram_chip"))
	register_node("cp13_reflex3", list(CYBERPUNK_CORP_BENN), 3, "cp13_reflex2", "Боевые ОС второго поколения", "Нейротехнологии", list("cp13_benn_berserk_t2", "cp13_benn_kerenzikov_t2", "cp13_benn_eagle_t2", "cp13_benn_sandevistan_t2"))
	register_node("cp_neural", list(CYBERPUNK_CORP_BENN), 4, "combat_implants", "Нейропрограммирование", "Нейротехнологии", list("cp4_hypnosis", "cp4_hypnogrenade", "cp4_memory", "cp4_freedom"))
	register_node("cp13_soul", list(CYBERPUNK_CORP_BENN), 4, "cp13_mind", "Энграммирование", "Нейротехнологии", list("cp13_benn_engrammator_board"))
	register_node("cp13_peak", list(CYBERPUNK_CORP_BENN), 4, "cp13_reflex3", "Предельные рефлексы", "Нейротехнологии", list("cp13_benn_berserk_t3", "cp13_benn_kerenzikov_t3", "cp13_benn_eagle_t3", "cp13_benn_sandevistan_t3"))

	// Разведка и маскировка
	register_node("hud", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Оптика и визоры", "Разведка и маскировка", list(
		"health_hud", "diagnostic_hud", "security_hud", "mod_visor_medhud", "mod_visor_diaghud",
		"mod_visor_sechud", "ci-medhud", "ci-diaghud", "ci-sechud",
	))
	register_node("cp13_covert1", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Скрытое снаряжение", "Разведка и маскировка", list("cp13-monowire", "ci-subdermal-pocket"))
	register_node("night_vision", list(CYBERPUNK_CORP_BENN), 2, "hud", "Ночное наблюдение", "Разведка и маскировка", list(
		"diagnostic_hud_night", "health_hud_night", "night_visision_goggles", "nvgmesons", "nv_scigoggles",
		"security_hud_night", "cyberpunk_preset_benn_grip_gloves", "cyberpunk_preset_benn_light_vest", "cyberpunk_preset_benn_optic",
	))
	register_node("cp13_covert2", list(CYBERPUNK_CORP_BENN), 2, "cp13_covert1", "Скрытое снаряжение Т2", "Разведка и маскировка", list("cp13-monowire-t2"))
	register_node("cp_infiltration", list(CYBERPUNK_CORP_BENN), 3, "night_vision", "Оптическая маскировка", "Разведка и маскировка", list("ci-opticamo", "cyberpunk_preset_benn_mirage", "mod_mirage_grenade", "mod_stealth"))
	register_node("cp_covert", list(CYBERPUNK_CORP_BENN), 3, "cp13_covert2", "Встроенное оружие", "Разведка и маскировка", list("cp13-garrote", "cp13-monowire-t3", "ci-cybersnake", "armblade"))
	register_node("mech_infiltrator", list(CYBERPUNK_CORP_BENN), 3, "night_vision", "Фазовый мех", "Разведка и маскировка", list(
		"phazon_armor", "phazon_chassis", "phazon_torso", "phazon_head", "phazon_left_arm",
		"phazon_right_arm", "phazon_left_leg", "phazon_right_leg", "phazon_main", "phazon_peri",
		"phazon_targ",
	))
	register_node("cp_shadow", list(CYBERPUNK_CORP_BENN), 4, "cp_covert", "Скрытое оружие", "Разведка и маскировка", list(
		"cp4_dagger", "cp4_sleepy", "cp4_lipstick", "cp4_penbang", "cp4_ebow",
		"cp4_baton", "cp4_noslip", "cp4_holster", "suppressor",
	))
	register_node("cp_ninja", list(CYBERPUNK_CORP_BENN), 4, "cp_infiltration", "Комплект ниндзя", "Разведка и маскировка", list(
		"cp4_katana", "cp4_star", "cp4_ninja_under", "cp4_ninja_mask", "cp4_ninja_sheath",
		"cp4_ninja_cell", "cp4_ninja", "cp4_monitor", "cp4_ninja_stealth", "cp4_dispenser",
		"cp4_dna", "cp4_recall", "cp4_adrenaline", "cp4_net",
	))

	// Защита информации
	register_node("cp13_check", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Идентификация и защита", "Защита информации", list(
		"benn_corporate_vending_bus", "cyberpunk_benn_data_terminal_board", "cyberpunk_benn_terminal_board", "ci-self-ice", "implantcase",
		"implanter", "locator", "cp13_benn_ice_reset",
	))
	register_node("cp13_records", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Контроль связи", "Защита информации", list("recorder", "tape", "comm_monitor", "message_monitor"))
	register_node("cp13_guard", list(CYBERPUNK_CORP_BENN), 1, "cyberpunk_basic_tools", "Контроль помещений", "Защита информации", list(
		"rdcamera", "seccamera", "scanner_gate", "cyberpunk_alarm_trigger", "ryaznov_camera_signal_booster",
	))
	register_node("passive_implants", list(CYBERPUNK_CORP_BENN), 2, "cp13_records", "Метки и телеметрия", "Защита информации", list(
		"implant_trombone", "implant_chem", "implant_deathrattle", "implant_beacon", "implant_bluespace",
		"ci-radio-scanner",
	))
	register_node("holographics", list(CYBERPUNK_CORP_BENN), 2, "cp13_guard", "Голография и проходные", "Защита информации", list(
		"atmosshieldgen", "forcefield_projector", "holosign", "holosignsec", "holosignengi",
		"holosignatmos", "holosignrestaurant", "holosignbar", "holobarrier_jani", "holobarrier_med",
		"holopad", "holodisk", "diode_disk_magnetic",
	))
	register_node("interrogation", list(CYBERPUNK_CORP_BENN), 2, "cp13_check", "Контроль перемещений", "Защита информации", list("implant_tracking", "implant_tacmap", "implant_exile"))
	register_node("cp13_ice2", list(CYBERPUNK_CORP_BENN), 2, "cp13_check", "Защита нейроинтерфейса", "Защита информации", list("cp13_benn_self_ice_t2"))
	register_node("cp13_intel", list(CYBERPUNK_CORP_BENN), 3, "passive_implants", "Перехват и наблюдение", "Защита информации", list("ci-stalker-optics", "ci-ear-recorder"))
	register_node("cp13_ice", list(CYBERPUNK_CORP_BENN), 3, "cp13_ice2", "Сетевые фильтры и личный ЛЁД", "Защита информации", list("ryaznov_network_filter", "cp13_benn_self_ice_t3"))
	register_node("cp13_signals", list(CYBERPUNK_CORP_BENN), 3, "interrogation", "Контроль сознания", "Защита информации", list("hypnochair"))
	register_node("cp13_counter", list(CYBERPUNK_CORP_BENN), 4, "cp13_intel", "Контрнаблюдение", "Защита информации", list("cp4_camera", "advanced_camera", "ai_cam_upgrade", "cp4_goggles"))
	register_node("cp13_mask", list(CYBERPUNK_CORP_BENN), 4, "cp13_ice", "Подмена идентичности", "Защита информации", list(
		"cp4_projector", "cp4_disguise", "cp4_wraith", "cp4_spoofer", "cp4_storage",
		"cp4_stealth", "cp4_infiltrator",
	))

	// Медицина
	register_node("medbay_equip", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Медоборудование", "Медицина", list(
		"cyberpunk_supplier_medical", "cyberpunk_medical_terminal_board", "cyberpunk_medical_data_terminal_board", "blood_filter", "defibmountdefault",
		"jerrycan", "medicalbed", "penlight_paramedic", "reflex_hammer", "suit_sensor",
		"vitals_monitor", "starlight_medfoam_injector", "starlight_trauma_mesh", "healthanalyzer",
	))
	register_node("surgery", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Хирургия", "Медицина", list(
		"bonesetter", "cautery", "circular_saw", "hemostat", "operating",
		"retractor", "scalpel", "surgical_drapes", "surgicaldrill", "surgery_heal_upgrade",
		"medibot_upgrade",
	))
	register_node("cryostasis", list(CYBERPUNK_CORP_MEDICAL), 2, "medbay_equip", "Стазис и восстановление", "Медицина", list(
		"cryo_grenade", "cryotube", "mech_sleeper", "starlight_medfoam_injector_t2", "starlight_trauma_mesh_t2",
		"stasis", "stasis_bodybag",
	))
	register_node("mod_medical", list(CYBERPUNK_CORP_MEDICAL), 2, "medbay_equip", "Спасательные МОДы", "Медицина", list(
		"mod_plating_medical", "mod_quick_carry", "mod_injector", "mod_organizer", "mod_patienttransport",
	))
	register_node("surgery_adv", list(CYBERPUNK_CORP_MEDICAL), 2, "surgery", "Операционные и инструменты", "Медицина", list(
		"harvester", "medibot_upgrade_two", "surgery_heal_combo", "surgery_heal_upgrade_femto", "surgery_lobotomy",
		"surgery_lobotomy_mechanic", "surgery_wing_reconstruction", "laserscalpel", "searingtool", "mechanicalpinches",
		"surgery_oldstation_dissection",
	))
	register_node("medbay_equip_adv", list(CYBERPUNK_CORP_MEDICAL), 3, "cryostasis", "Интенсивная терапия", "Медицина", list(
		"ryaznov_medical_sterile_bus", "crewpinpointer", "defibmount", "diode_disk_sanity", "healthanalyzer_advanced",
		"medicalbed_emergency", "mod_health_analyzer", "vitals_monitor_advanced", "starlight_medfoam_injector_t3", "starlight_trauma_mesh_t3",
	))
	register_node("mech_medical", list(CYBERPUNK_CORP_MEDICAL), 3, "cryostasis", "Медицинские мехи и борги", "Медицина", list(
		"odysseus_chassis", "odysseus_torso", "odysseus_head", "odysseus_left_arm", "odysseus_right_arm",
		"odysseus_left_leg", "odysseus_right_leg", "odysseus_main", "odysseus_peri", "mech_medi_beam",
		"mech_syringe_gun", "borg_upgrade_pinpointer", "borg_upgrade_beakerapp", "borg_upgrade_defibrillator", "borg_upgrade_expandedsynthesiser",
		"borg_upgrade_piercinghypospray", "borg_upgrade_surgicalprocessor", "borg_upgrade_surgicalomnitool", "borg_upgrade_syringe",
	))
	register_node("mod_medical_adv", list(CYBERPUNK_CORP_MEDICAL), 3, "mod_medical", "Полевая хирургия", "Медицина", list("mod_defib", "mod_threadripper", "mod_surgicalprocessor", "mod_statusreadout"))
	register_node("surgery_exp", list(CYBERPUNK_CORP_MEDICAL), 3, "surgery_adv", "Специализированная хирургия", "Медицина", list(
		"ci-surgery", "ci-surgery-brain", "medibot_upgrade_three", "surgery_cortex_folding", "surgery_cortex_folding_mechanic",
		"surgery_heal_combo_upgrade", "surgery_ligament_hook", "surgery_ligament_hook_mechanic", "surgery_ligament_reinforcement", "surgery_ligament_reinforcement_mechanic",
		"surgery_muscled_veins", "surgery_muscled_veins_mechanic", "surgery_nerve_ground", "surgery_nerve_ground_mechanic", "surgery_nerve_splice",
		"surgery_nerve_splice_mechanic", "surgery_pacify", "surgery_pacify_mechanic", "surgery_vein_thread", "surgery_vein_thread_mechanic",
		"surgery_viral_bond", "alien_cautery", "alien_drill", "alien_hemostat", "alien_retractor",
		"alien_saw", "alien_scalpel", "medibot_upgrade_four", "surgery_brainwashing", "surgery_brainwashing_mechanic",
		"surgery_heal_combo_upgrade_femto", "surgery_zombie",
	))
	register_node("cp_resuscitation", list(CYBERPUNK_CORP_MEDICAL), 4, "medbay_equip_adv", "Полевая реанимация", "Медицина", list("cp4_beam", "cp4_mod_beam", "cp4_defib", "cp4_compact_defib"))
	register_node("cp_biotech", list(CYBERPUNK_CORP_MEDICAL), 4, "surgery_exp", "Автохирургия", "Медицина", list(
		"cp4_arm", "cp4_surgery", "cp4_revive", "cp4_thermal", "cp4_xray",
		"cp4_resist", "cp4_analyzer",
	))

	// Генетика
	register_node("bio_scan", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Диагностика", "Генетика", list("autopsyscanner", "genescanner", "medical_kiosk", "mod_monitor"))
	register_node("botany_equip", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Ботаника", "Генетика", list(
		"seed_extractor", "plant_analyzer", "watering_can", "spade", "cultivator",
		"secateurs", "hatchet",
	))
	register_node("gene_engineering", list(CYBERPUNK_CORP_MEDICAL), 2, "bio_scan", "Генная диагностика", "Генетика", list(
		"dnascanner", "scan_console", "dna_disk", "mod_dna_lock", "scan_console_benn",
	))
	register_node("hydroponics", list(CYBERPUNK_CORP_MEDICAL), 2, "botany_equip", "Гидропоника", "Генетика", list("biogenerator", "hydro_tray", "portaseeder", "donkshell"))
	register_node("selection", list(CYBERPUNK_CORP_MEDICAL), 3, "hydroponics", "Селекция", "Генетика", list("flora_gun", "gene_shears"))
	register_node("cp13_edit", list(CYBERPUNK_CORP_MEDICAL), 3, "gene_engineering", "Изменение признаков", "Генетика", list("dnainfuser", "fleshreshaper", "fleshreshapermed"))
	register_node("cp13_morph", list(CYBERPUNK_CORP_MEDICAL), 4, "cp13_edit", "Смена фенотипа", "Генетика", list("cp4_mulligan", "cp4_dna_gun"))

	// Фармацевтика
	register_node("cp13_lab", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Лабораторная посуда", "Фармацевтика", list(
		"beaker", "chem_pack", "large_beaker", "pillbottle", "xlarge_beaker",
		"chem_master", "ph_meter", "scigoggles", "mod_reagent_scanner",
	))
	register_node("cp13_doses", list(CYBERPUNK_CORP_MEDICAL), 2, "cp13_lab", "Дозаторы и инъекторы", "Фармацевтика", list(
		"splitbeaker", "ryaznov_chem_reaction_accelerator", "med_spray_bottle", "inhaler", "inhaler_canister",
		"medigel", "medipen_refiller",
	))
	register_node("cp13_kits", list(CYBERPUNK_CORP_MEDICAL), 3, "cp13_doses", "Средства доставки препаратов", "Фармацевтика", list("chem_mass_spec", "piercesyringe", "smoke_machine", "ryaznov_chem_yield_regulator"))
	register_node("cp13_pharm", list(CYBERPUNK_CORP_MEDICAL), 4, "cp13_kits", "Экстренная фармацевтика", "Фармацевтика", list(
		"cp4_hypo", "cp4_stim", "cp4_medkit", "cp4_medkit_plus", "rapidsyringe",
		"cp4_chem", "cp4_syringe",
	))

	// Биотехнологии
	register_node("cyber_organs", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Базовые киберорганы", "Биотехнологии", list(
		"cybernetic_eyes", "cybernetic_eyes_moth", "cybernetic_ears", "cybernetic_ears_cat", "cybernetic_lungs",
		"cybernetic_stomach", "cybernetic_liver", "cybernetic_heart", "organ_jar",
	))
	register_node("fishing_equip", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Аквакультура", "Биотехнологии", list(
		"fishing_portal_generator", "fishing_rod", "fish_case", "aquarium_kit", "fishing_rod_material",
	))
	register_node("cyber_organs_upgraded", list(CYBERPUNK_CORP_MEDICAL), 2, "cyber_organs", "Замещение органов", "Биотехнологии", list(
		"cp13-lungs-endurance", "cp13-liver-selective", "cp13-stomach-recycler", "cybernetic_eyes_improved", "cybernetic_eyes_improved_moth",
		"cybernetic_ears_u", "cybernetic_ears_u_cat", "cybernetic_lungs_tier2", "cybernetic_stomach_tier2", "cybernetic_liver_tier2",
		"cybernetic_heart_tier2", "ci-gloweyes", "ci-welding", "ci-gloweyes-moth", "ci-welding-moth",
		"cybernetic_ears_whisper", "cybernetic_ears_whisper_cat", "cybernetic_ears_volume", "cybernetic_ears_volume_cat",
	))
	register_node("cyber_implants", list(CYBERPUNK_CORP_MEDICAL), 2, "cyber_organs", "Киберимпланты и приводы Т2", "Биотехнологии", list(
		"ci-breather", "ci-nutriment", "ci-herculean", "ci-fangs", "ci-fangs-feline",
		"ci-grip-foot", "ci-vertical-booster", "ci-lynx-paws", "ci-skate-foot", "ci-sentry-optics",
		"ci-tactile-boost", "ci-newteeth", "ci-nasal-filter", "ci-air-reserve",
	))
	register_node("cytology", list(CYBERPUNK_CORP_MEDICAL), 2, "cyber_organs", "Биогеника", "Биотехнологии", list(
		"limbgrower", "pandemic", "vatgrower", "petri_dish", "swab",
		"biopsy_tool", "biogenics",
	))
	register_node("fishing_equip_adv", list(CYBERPUNK_CORP_MEDICAL), 2, "fishing_equip", "Морские биоресурсы", "Биотехнологии", list(
		"fishing_rod_tech", "fishing_gloves", "mod_fishing", "stabilized_hook", "auto_reel",
		"fish_analyzer", "bluespace_fish_case", "bluespace_fish_tank_kit", "bioelec_gen", "bluespace_reel",
		"fish_genegun",
	))
	register_node("cyber_organs_adv", list(CYBERPUNK_CORP_MEDICAL), 3, "cyber_organs_upgraded", "Органы и приводы Т3", "Биотехнологии", list(
		"ci-vertical-booster-reinforced", "ci-powerjaw", "ci-nutrimentplus", "ci-reviver", "ci-chitin",
		"cp13-lungs-critical-oxygenation", "cp13-liver-overdose-buffer", "cp13-liver-emergency-purge", "cp13-stomach-nutrition-reserve", "cybernetic_lungs_tier3",
		"cybernetic_stomach_tier3", "cybernetic_liver_tier3", "cybernetic_heart_tier3", "cybernetic_ears_xray", "cybernetic_ears_xray_cat",
		"ci-thermals", "ci-xray", "ci-thermals-moth", "ci-xray-moth",
	))
	register_node("cp_biometry", list(CYBERPUNK_CORP_MEDICAL), 1, "cyberpunk_first_aid", "Биометрическая телеметрия", "Биотехнологии", list("ci-smart-link", "cp_sight"))
	register_node("cp_guidance", list(CYBERPUNK_CORP_MEDICAL), 2, "cp_biometry", "Управляемый выстрел", "Биотехнологии", list(
		"cp2_pulse", "cp2_panacea", "cp2_m9", "cp_s_core", "cp_s_pistol",
		"cp_s_m9", "cp_s_injector", "cp_s_receiver", "cp_s_trigger",
	))
	register_node("cp_targeting", list(CYBERPUNK_CORP_MEDICAL), 3, "cp_guidance", "Наведение по биосигналам", "Биотехнологии", list(
		"cp3_systole", "ci-tacvisor", "ci-smart-link-t2", "cp3_m223", "cp_s_assault",
		"cp_s_m223",
	))
	register_node("xenobiology", list(CYBERPUNK_CORP_MEDICAL), 3, "cytology", "Биопечать и биореакторы", "Биотехнологии", list(
		"limbdesign_ethereal", "limbdesign_felinid", "limbdesign_lizard",
		"limbdesign_plasmaman", "cyberpunk_bioreactor_board",
	))
	register_node("cp_smart", list(CYBERPUNK_CORP_MEDICAL), 4, "cp_targeting", "Биометрическое оружие", "Биотехнологии", list(
		"cp4_abielle", "cp4_embolus", "cp4_asystole", "ci-smart-link-t3", "cp4_smartmag",
		"cp4_seeker", "cp4_smartslug", "cp_s_smg", "cp_s_m160", "cp_s_shotgun", "cp_s_tube", "cp_s_sniper", "cp_s_chamber",
	))

	// Химия
	register_node("chem_synthesis", list(CYBERPUNK_CORP_MEDICAL, CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_first_aid", "Химическое оборудование", "Химия", list(
		"chem_dispenser", "portable_chem_mixer", "chem_heater", "w-recycler", "meta_beaker",
		"plumbing_rcd", "plunger", "fluid_ducts",
	))

	// Вооружение
	register_node("basic_arms", list(CYBERPUNK_CORP_RYAZNOV), 1, "cyberpunk_basic_tools", "Личное оружие", "Вооружение", list(
		"c38_rubber", "c38_rubber_mag", "c38_sec", "c38_mag", "sec_beanbag_slug",
		"sec_dart", "sec_Islug", "sec_rshot", "starlight_item_module", "starlight_melee_core",
		"starlight_blade_element", "starlight_spike_element", "starlight_weighted_head", "starlight_weapon_guard", "starlight_weapon_balancer",
		"cyberpunk_breaker_club", "cyberpunk_bruiser_revolver", "cyberpunk_crowdline_staff", "cyberpunk_gatecrack_axe", "cyberpunk_knife_frame",
		"cyberpunk_knife_frame_polymer", "cyberpunk_linebreaker_sword", "cyberpunk_needlepoint_rapier", "cyberpunk_pistol_frame", "cyberpunk_pistol_frame_polymer",
		"cyberpunk_puncture_knife", "cyberpunk_razor_knife", "cyberpunk_revolver_frame", "cyberpunk_revolver_frame_polymer", "cyberpunk_sentinel_revolver",
		"cyberpunk_sidearm_pistol", "cyberpunk_streetcutter_axe", "cyberpunk_weapon", "starlight_axe_attacking_element", "starlight_club_attacking_element",
		"starlight_cylinder_357", "starlight_cylinder_50", "starlight_damage_trigger", "starlight_firearm_core", "starlight_knife_attacking_element",
		"starlight_long_barrel", "starlight_pistol_barrel", "starlight_pistol_magwell_10mm", "starlight_pistol_magwell_9mm", "starlight_precision_receiver",
		"starlight_rapier_attacking_element", "starlight_reflex_sight", "starlight_revolver_barrel", "starlight_serrated_weapon_coating", "starlight_spear_attacking_element",
		"starlight_speed_trigger", "starlight_staff_attacking_element", "starlight_tactical_light", "beanbag_slug", "rubber_shot",
		"c38", "shotgun_dart", "incendiary_slug",
	))
	register_node("cp_ballistic", list(CYBERPUNK_CORP_RYAZNOV), 2, "basic_arms", "Оружейные платформы Т2", "Вооружение", list(
		"breaching_slug", "c9x25mm", "c9x25mm_rubber", "c9x25mm_rubber_sec", "c9x25mm_sec",
		"cyberpunk_breacher_smg", "cyberpunk_handcannon_pistol", "cyberpunk_knife_frame_ceramic", "cyberpunk_longreach_spear", "cyberpunk_marksman_rifle",
		"cyberpunk_patrol_rifle", "cyberpunk_piledriver_hammer", "cyberpunk_pistol_frame_ceramic", "cyberpunk_revolver_frame_ceramic", "cyberpunk_rifle_frame",
		"cyberpunk_rifle_frame_ceramic", "cyberpunk_rifle_frame_polymer", "cyberpunk_room_clearer_shotgun", "cyberpunk_shotgun_frame", "cyberpunk_smg_frame",
		"cyberpunk_smg_frame_ceramic", "cyberpunk_smg_frame_polymer", "cyberpunk_sprinter_smg", "rubber_puck_shell", "starlight_cylinder_357_t2",
		"starlight_cylinder_50_t2", "starlight_damage_trigger_t2", "starlight_firearm_core_t2", "starlight_heavy_barrel", "starlight_heavy_barrel_t2",
		"starlight_long_barrel_t2", "starlight_pistol_barrel_t2", "starlight_pistol_magwell_10mm_t2", "starlight_pistol_magwell_9mm_t2", "starlight_precision_receiver_t2",
		"starlight_reflex_sight_t2", "starlight_revolver_barrel_t2", "starlight_rifle_barrel", "starlight_rifle_barrel_t2", "starlight_rifle_magwell_223",
		"starlight_rifle_magwell_223_t2", "starlight_shotgun_barrel", "starlight_shotgun_barrel_t2", "starlight_shotgun_tube", "starlight_shotgun_tube_t2",
		"starlight_smg_barrel", "starlight_smg_barrel_t2", "starlight_smg_magwell_9mm", "starlight_smg_magwell_9mm_t2", "starlight_speed_trigger_t2",
		"starlight_tactical_light_t2", "starlight_twohand_axe_attacking_element", "starlight_twohand_hammer_attacking_element", "starlight_twohand_sword_attacking_element", "tear_gas_shell",
		"a357", "strilka310_surplus", "c10mm", "c45", "c9mm",
		"receiver",
	))
	register_node("explosives", list(CYBERPUNK_CORP_RYAZNOV), 2, "basic_arms", "Специальные заряды", "Вооружение", list("large_grenade", "adv_grenade", "pyro_grenade", "flamethrower"))
	register_node("exotic_ammo", list(CYBERPUNK_CORP_RYAZNOV), 3, "cp_ballistic", "Тяжёлые платформы и модули Т3", "Вооружение", list(
		"starlight_assault_barrel_t2", "starlight_assault_magwell_223_t2", "starlight_lmg_barrel_t2", "starlight_lmg_feed_223_t2", "starlight_sniper_barrel_t2",
		"starlight_sniper_chamber_t2", "cyberpunk_assault_frame", "cyberpunk_knife_frame_plasteel", "cyberpunk_lmg_frame", "cyberpunk_longwatch_sniper",
		"cyberpunk_pistol_frame_plasteel", "cyberpunk_punchline_launcher", "cyberpunk_revolver_frame_plasteel", "cyberpunk_rifle_frame_plasteel", "cyberpunk_smg_frame_plasteel",
		"cyberpunk_sniper_frame", "cyberpunk_streetline_assault", "cyberpunk_suppressor_lmg", "starlight_assault_barrel", "starlight_assault_barrel_t3",
		"starlight_assault_magwell_223", "starlight_assault_magwell_223_t3", "starlight_cylinder_357_t3", "starlight_cylinder_50_t3", "starlight_damage_trigger_t3",
		"starlight_firearm_core_t3", "starlight_heavy_barrel_t3", "starlight_lmg_barrel", "starlight_lmg_barrel_t3", "starlight_lmg_feed_223",
		"starlight_lmg_feed_223_t3", "starlight_long_barrel_t3", "starlight_pistol_barrel_t3", "starlight_pistol_magwell_10mm_t3", "starlight_pistol_magwell_9mm_t3",
		"starlight_precision_receiver_t3", "starlight_reflex_sight_t3", "starlight_revolver_barrel_t3", "starlight_rifle_barrel_t3", "starlight_rifle_magwell_223_t3",
		"starlight_shotgun_barrel_t3", "starlight_shotgun_tube_t3", "starlight_smg_barrel_t3", "starlight_smg_magwell_9mm_t3", "starlight_sniper_barrel",
		"starlight_sniper_barrel_t3", "starlight_sniper_chamber", "starlight_sniper_chamber_t3", "starlight_speed_trigger_t3", "starlight_tactical_light_t3",
	))
	register_node("cp13_ammunition", list(CYBERPUNK_CORP_RYAZNOV), 3, "cp_ballistic", "Специализированные патроны", "Вооружение", list(
		"c38_hotshot", "c38_hotshot_mag", "c38_iceblox", "c38_iceblox_mag", "c38_trac",
		"c38_trac_mag", "c38_true_strike", "c38_true_strike_mag", "techshotshell", "flechetteshell",
		"c9x25mm_ap", "c9x25mm_hp",
	))
	register_node("mech_heavy_arms", list(CYBERPUNK_CORP_RYAZNOV), 3, "explosives", "Орудия мехов", "Вооружение", list(
		"starlight_launcher_tube_t2", "starlight_rocket_tube_t2", "cyberpunk_rocket_frame", "starlight_launcher_tube", "starlight_launcher_tube_t3",
		"starlight_rocket_tube", "starlight_rocket_tube_t3", "clusterbang_launcher", "clusterbang_launcher_ammo", "mech_grenade_launcher",
		"mech_grenade_launcher_ammo", "mech_missile_rack", "mech_missile_rack_ammo",
	))
	register_node("cp_arsenal", list(CYBERPUNK_CORP_RYAZNOV), 4, "exotic_ammo", "Оружие оперативников", "Вооружение", list(
		"cp4_makarov", "cp4_clandestine", "cp4_revolver", "cp4_mateba", "cp4_bulldog",
		"cp4_combat", "cp4_c20", "cp4_m90", "cp4_drum", "cp4_drum_slug",
		"cp4_drum_flechette", "cp4_drum_fire", "cp4_drum_meteor", "cp4_pistol_mag", "cp4_pistol_ap",
		"cp4_pistol_hp", "cp4_pistol_fire", "cp4_c20_mag", "cp4_c20_ap", "cp4_c20_hp",
		"cp4_c20_fire", "cp4_speedloader", "cp4_m90_mag", "donksoft_refill", "largecrossbow",
	))
	register_node("syndicate_basic", list(CYBERPUNK_CORP_RYAZNOV), 4, "cp13_ammunition", "Поддержка и спецбоеприпасы", "Вооружение", list(
		"cp4_l6", "cp4_sniper", "cp4_belt", "cp4_belt_ap", "cp4_belt_hp",
		"cp4_belt_fire", "cp4_belt_match", "cp4_sniper_mag", "cp4_sniper_ap", "cp4_sniper_fire",
		"cp4_sniper_dis", "cp4_sniper_match", "mag_autorifle", "mag_autorifle_ap", "mag_autorifle_ic",
	))
	register_node("cp_ordnance", list(CYBERPUNK_CORP_RYAZNOV), 4, "mech_heavy_arms", "Осадное вооружение", "Вооружение", list(
		"cp4_launcher", "cp4_rocket", "cp4_heap", "cp4_gl", "cp4_grenades",
		"cp4_rubber", "cp4_charge", "cp4_breach", "cp4_frag", "cp4_bomb",
		"cp4_micro", "cp4_macro",
	))

	// Робототехника
	register_node("robotics", list(CYBERPUNK_CORP_RYAZNOV), 1, "cyberpunk_basic_tools", "Робототехника и КПБ", "Робототехника", list(
		"borg_chest", "borg_head", "morpheus_chest", "morpheus_head", "cp13_ipc_chassis",
		"cp13_ipc_head", "cp13_ipc_l_arm", "cp13_ipc_r_arm", "cp13_ipc_l_leg", "cp13_ipc_r_leg",
		"cp13_ipc_battery", "borg_l_arm", "borg_l_leg", "borg_r_arm", "borg_r_leg",
		"borg_suit", "botnavbeacon", "paicard", "ci-chassis-magnetic", "ci-chassis-sealed",
		"ci-ipc-culinary",
	))
	register_node("positronic_sphere", list(CYBERPUNK_CORP_RYAZNOV), 2, "robotics", "Позитронные системы", "Робототехника", list("posisphere", "drone_shell", "comp_pathfind", "comp_pull"))
	register_node("mech_assembly", list(CYBERPUNK_CORP_RYAZNOV), 2, "robotics", "Базовое шасси меха", "Робототехника", list(
		"mechapower", "mech_recharger", "ripley_chassis", "ripley_torso", "ripley_left_arm",
		"ripley_right_arm", "ripley_left_leg", "ripley_right_leg", "ripley_main", "ripley_peri",
		"mech_hydraulic_clamp",
	))
	register_node("borg_services", list(CYBERPUNK_CORP_RYAZNOV), 2, "robotics", "Гражданские и ремонтные борги", "Робототехника", list(
		"borg_upgrade_rolling_table", "borg_upgrade_condiment_synthesizer", "borg_upgrade_silicon_knife", "borg_upgrade_service_apparatus", "borg_upgrade_drink_apparatus",
		"borg_upgrade_service_cookbook", "borg_upgrade_botany", "borg_upgrade_advancedmop", "borg_upgrade_broomer", "borg_upgrade_expand",
		"borg_upgrade_prt", "borg_upgrade_plunger", "borg_upgrade_high_capacity_replacer", "borg_upgrade_selfrepair", "borg_upgrade_thrusters",
		"borg_upgrade_trashofholding", "borg_upgrade_disablercooler", "borg_upgrade_rped", "borg_upgrade_engineeringomnitool", "borg_upgrade_engineeringapp",
		"borg_upgrade_inducer",
	))
	register_node("cybernetics", list(CYBERPUNK_CORP_RYAZNOV), 2, "robotics", "Модули синтетиков", "Робототехника", list(
		"ci-chassis-shield", "ci-ipc-repair", "robocontrol", "borgupload", "cyborgrecharger",
		"mmi_posi", "mmi", "mmi_m", "advanced_l_arm", "advanced_r_arm",
		"advanced_l_leg", "advanced_r_leg", "borg_upgrade_rename", "borg_upgrade_restart",
	))
	register_node("intergrated_toolsets", list(CYBERPUNK_CORP_RYAZNOV), 3, "cybernetics", "Встроенные инструменты", "Робототехника", list("ci-toolset", "ci-grapple-hand", "ci-modular-hand", "ci-quick-change"))
	register_node("ai", list(CYBERPUNK_CORP_RYAZNOV), 3, "positronic_sphere", "Ядра и законы ИИ", "Робототехника", list(
		"aicore", "aifixer", "aiupload", "asimov_module", "borg_ai_control",
		"corporate_module", "default_module", "drone_module", "freeform_module", "intellicard",
		"mecha_tracking_ai_control", "nutimov_module", "oxygen_module", "paladin_module", "protectstation_module",
		"quarantine_module", "remove_module", "reset_module", "robocop_module", "safeguard_module",
		"ai_power_upgrade", "antimov_module", "asimovpp_module", "balance_module", "damaged_module",
		"dungeon_master_module", "freeformcore_module", "hippocratic_module", "hulkamania_module", "liveandletlive_module",
		"maintain_module", "onehuman_module", "overlord_module", "painter_module", "paladin_devotion_module",
		"peacekeeper_module", "purge_module", "reporter_module", "ten_commandments_module", "thermurderdynamic_module",
		"thinkermov_module", "tyrant_module", "yesman_module", "chapai_module", "clown_module",
		"cowboy_module", "crewsimov_module", "crewsimovpp_module", "detective_module", "druid_module",
		"educator_module", "fitnesscoach_module", "friendbot_module", "mediator_module", "metaexperiment_module",
		"mother_module", "nt_default_module", "onecrew_module", "partybot_module", "petrovich_module",
		"plantfriend_module", "renter_module", "researcher_module", "siliconcollective_module", "spotless_module",
		"travelguide_module", "wafflehouse_module",
	))
	register_node("mech_equipment", list(CYBERPUNK_CORP_RYAZNOV), 3, "mech_assembly", "Оснастка мехов", "Робототехника", list(
		"mechacontrol", "botpad", "botpad_remote", "ripleyupgrade", "mech_air_tank",
		"mech_thrusters", "mech_extinguisher", "mecha_camera", "mecha_tracking", "mech_radio",
		"mech_ccw_armor", "mech_proj_armor", "mech_emp_armor", "paddyupgrade", "mech_hydraulic_claw",
		"mech_disabler", "mech_repair_droid",
	))
	register_node("mech_light", list(CYBERPUNK_CORP_RYAZNOV), 3, "mech_assembly", "Лёгкие и сервисные мехи", "Робототехника", list(
		"gygax_armor", "gygax_chassis", "gygax_torso", "gygax_head", "gygax_left_arm",
		"gygax_right_arm", "gygax_left_leg", "gygax_right_leg", "gygax_main", "gygax_peri",
		"gygax_targ", "honk_chassis", "honk_torso", "honk_head", "honk_left_arm",
		"honk_right_arm", "honk_left_leg", "honk_right_leg", "honker_main", "honker_peri",
		"honker_targ", "mech_banana_mortar", "mech_honker", "mech_mousetrap_mortar", "mech_punching_face",
		"borg_transform_clown",
	))
	register_node("mech_heavy", list(CYBERPUNK_CORP_RYAZNOV), 3, "mech_assembly", "Тяжёлые и штурмовые мехи", "Робототехника", list(
		"savannah_ivanov_armor", "savannah_ivanov_chassis", "savannah_ivanov_torso", "savannah_ivanov_head", "savannah_ivanov_left_arm",
		"savannah_ivanov_right_arm", "savannah_ivanov_left_leg", "savannah_ivanov_right_leg", "savannah_ivanov_main", "savannah_ivanov_peri",
		"savannah_ivanov_targ", "durand_armor", "durand_chassis", "durand_torso", "durand_head",
		"durand_left_arm", "durand_right_arm", "durand_left_leg", "durand_right_leg", "durand_main",
		"durand_peri", "durand_targ",
	))
	register_node("mech_firearms", list(CYBERPUNK_CORP_RYAZNOV), 3, "mech_assembly", "Стрелковые модули мехов", "Робототехника", list(
		"mech_lmg", "mech_lmg_ammo", "mech_scattershot", "mech_scattershot_ammo", "mech_carbine",
		"mech_carbine_ammo",
	))
	register_node("cp_defense", list(CYBERPUNK_CORP_RYAZNOV), 4, "ai", "Турели и подавление техники", "Робототехника", list(
		"borg_syndicate_module", "cp4_turret", "cp4_sink", "cp4_emp", "cp4_bola",
	))

	// Энергетика
	register_node("energy_manipulation", list(CYBERPUNK_CORP_RYAZNOV), 1, "cyberpunk_basic_tools", "Генераторы и зарядка", "Энергетика", list(
		"recharger", "inducer", "inducerengi", "welding_goggles", "tray_goggles",
		"geigercounter", "diode_disk_stamina", "cyberpunk_gasoline_generator_board", "cyberpunk_dynamo_board", "ryaznov_charger_regulator",
	))
	register_node("starlight_kinetic_reactor", list(CYBERPUNK_CORP_RYAZNOV), 2, "energy_manipulation", "Кинетика, турбины и ТЭГ", "Энергетика", list(
		"cyberpunk_kinetic_reactor_board", "cyberpunk_kinetic_wheel", "cyberpunk_kinetic_shaft", "cyberpunk_kinetic_motor", "cyberpunk_chemical_teg_board",
		"power_turbine_console", "turbine_part_compressor", "turbine_part_rotor", "turbine_part_stator", "turbine_compressor",
		"turbine_rotor", "turbine_stator",
	))
	register_node("plasma_control", list(CYBERPUNK_CORP_RYAZNOV), 2, "energy_manipulation", "Промышленное питание", "Энергетика", list(
		"ryaznov_power_governor", "smes", "portable_smes", "emitter", "grounding_rod",
		"tesla_coil", "ryaznov_generator_fuel_controller", "electrolyzer", "pipe_scrubber", "pacman",
		"mech_generator", "plasmacutter", "diode_disk_incendiary", "eng_gloves", "lava_rods",
	))
	register_node("fusion", list(CYBERPUNK_CORP_RYAZNOV), 3, "plasma_control", "Ядерный блок и обслуживание", "Энергетика", list("cyberpunk_nuclear_block_board", "cyberpunk_coolant_rod"))
	register_node("cp13_res", list(CYBERPUNK_CORP_RYAZNOV), 3, "starlight_kinetic_reactor", "Усиленная механика и резервное питание", "Энергетика", list("ryaznov_apc_efficiency_core", "ryaznov_emergency_battery", "ryaznov_arc_suppressor"))
	register_node("ryaznov_cold_fusion", list(CYBERPUNK_CORP_RYAZNOV), 4, "fusion", "Термоядерная энергетика", "Энергетика", list(
		"HFR_core", "HFR_corner", "HFR_fuel_input", "HFR_interface", "HFR_moderator_input",
		"HFR_waste_output", "cyberpunk_cold_fusion_board",
	))

	// Защитные системы
	register_node("sec_equip", list(CYBERPUNK_CORP_RYAZNOV), 1, "cyberpunk_basic_tools", "Броня и охрана", "Защитные системы", list(
		"ryaznov_door_servo_matrix", "ryaznov_machine_module", "ryaznov_corporate_vending_bus", "cyberpunk_ryaznov_data_terminal_board", "cyberpunk_ryaznov_terminal_board",
		"starlight_armor_plate", "starlight_protective_lining", "secdata", "mining", "prisonmanage",
		"security_photobooth", "photobooth", "pepperspray", "dragnet_beacon", "inspector",
		"evidencebag", "zipties", "seclite", "electropack", "cyberpunk_boots_fabric",
		"cyberpunk_boots_shell", "cyberpunk_boots_wood", "cyberpunk_bracers_fabric", "cyberpunk_bracers_shell", "cyberpunk_bracers_wood",
		"cyberpunk_collar_fabric", "cyberpunk_collar_shell", "cyberpunk_gloves_fabric", "cyberpunk_gloves_shell", "cyberpunk_gloves_wood",
		"cyberpunk_helmet_fabric", "cyberpunk_helmet_shell", "cyberpunk_helmet_wood", "cyberpunk_mask_fabric", "cyberpunk_mask_shell",
		"cyberpunk_mask_wood", "cyberpunk_modular_equipment", "cyberpunk_suit_fabric", "cyberpunk_suit_shell", "cyberpunk_suit_wood",
		"cyberpunk_vest_fabric", "cyberpunk_vest_shell", "cyberpunk_vest_wood", "cyberpunk_visor_fabric", "cyberpunk_visor_shell",
		"starlight_ballistic_weave", "starlight_blast_padding", "starlight_chemseal_lining", "starlight_impact_gel", "starlight_insulation_lining",
		"starlight_reactive_hardener", "riot_dart", "riot_darts",
	))
	register_node("mod_suit", list(CYBERPUNK_CORP_RYAZNOV), 1, "cyberpunk_basic_tools", "Модульные костюмы", "Защитные системы", list(
		"suit_storage_unit", "mod_shell", "mod_chestplate", "mod_helmet", "mod_gauntlets",
		"mod_boots", "mod_plating_standard", "mod_plating_civilian", "mod_paint_kit", "mod_storage",
		"mod_plasma", "mod_flashlight",
	))
	register_node("riot_supression", list(CYBERPUNK_CORP_RYAZNOV), 2, "sec_equip", "Служебное снаряжение", "Защитные системы", list(
		"ryaznov_reinforced_frame", "ci-popup-shield", "clown_firing_pin", "pin_testing", "pin_loyalty",
		"tele_shield", "ballistic_shield", "handcuffs_s", "bola_energy", "cyberpunk_boots_ceramic",
		"cyberpunk_bracers_ceramic", "cyberpunk_collar_ceramic", "cyberpunk_gloves_ceramic", "cyberpunk_helmet_ceramic", "cyberpunk_mask_ceramic",
		"cyberpunk_preset_blast_vest", "cyberpunk_preset_firebreak_suit", "cyberpunk_preset_guard_bracers", "cyberpunk_preset_industrial_visor", "cyberpunk_preset_patrol_boots",
		"cyberpunk_preset_patrol_collar", "cyberpunk_preset_patrol_gloves", "cyberpunk_preset_patrol_helmet", "cyberpunk_preset_patrol_suit", "cyberpunk_preset_ryaznov_guard_collar",
		"cyberpunk_preset_ryaznov_knuckle_gloves", "cyberpunk_preset_sealed_boots", "cyberpunk_preset_sealed_collar", "cyberpunk_preset_sealed_mask", "cyberpunk_preset_street_guard_vest",
		"cyberpunk_preset_street_mask", "cyberpunk_preset_tech_gloves", "cyberpunk_preset_threat_visor", "cyberpunk_suit_ceramic", "cyberpunk_vest_ceramic",
		"cyberpunk_visor_ceramic", "starlight_armor_plate_t2", "starlight_ballistic_weave_t2", "starlight_blast_padding_t2", "starlight_chemseal_lining_t2",
		"starlight_impact_gel_t2", "starlight_insulation_lining_t2", "starlight_protective_lining_t2", "starlight_reactive_hardener_t2", "tackle_dolphin",
		"tackle_rocket", "pointy_tape", "super_sticky_tape", "handcuffs",
	))
	register_node("mod_equip", list(CYBERPUNK_CORP_RYAZNOV), 2, "mod_suit", "Оснащение МОДов", "Защитные системы", list(
		"modlink_scryer", "mod_tether", "mod_welding", "mod_longfall", "mod_thermal_regulator",
		"mod_sign_radio", "mod_storage_expanded", "mod_clamp", "mod_safety", "mod_mouthhole",
		"mod_mister_janitor", "mod_plating_portable_suit", "mod_plating_cosmohonk", "mod_bikehorn", "mod_microwave_beam",
		"mod_waddle",
	))
	register_node("mod_engi", list(CYBERPUNK_CORP_RYAZNOV), 2, "mod_suit", "Инженерные МОДы", "Защитные системы", list(
		"mod_plating_engineering", "mod_t_ray", "mod_magboot", "mod_constructor", "mod_mister_atmos",
	))
	register_node("mod_security", list(CYBERPUNK_CORP_RYAZNOV), 2, "mod_suit", "Защитные МОДы", "Защитные системы", list(
		"mod_mag_harness", "mod_pathfinder", "mod_holster", "mod_sonar", "mod_projectile_dampener",
		"mod_criminalcapture",
	))
	register_node("aus_security", list(CYBERPUNK_CORP_RYAZNOV), 3, "riot_supression", "Тяжёлая броня", "Защитные системы", list(
		"ryaznov_vendor_security_cage", "ryaznov_security_response_core", "ryaznov_turret_targeting_limiter", "pin_explorer", "stun_boomerang",
		"cyberpunk_boots_plasteel", "cyberpunk_bracers_plasteel", "cyberpunk_collar_plasteel", "cyberpunk_gloves_plasteel", "cyberpunk_helmet_plasteel",
		"cyberpunk_mask_plasteel", "cyberpunk_preset_breacher_helmet", "cyberpunk_preset_breacher_suit", "cyberpunk_preset_bulwark_bracers", "cyberpunk_preset_ryaznov_assault_vest",
		"cyberpunk_preset_ryaznov_bulwark", "cyberpunk_suit_plasteel", "cyberpunk_vest_plasteel", "cyberpunk_visor_plasteel", "starlight_armor_plate_t3",
		"starlight_ballistic_weave_t3", "starlight_blast_padding_t3", "starlight_chemseal_lining_t3", "starlight_impact_gel_t3", "starlight_insulation_lining_t3",
		"starlight_protective_lining_t3", "starlight_reactive_hardener_t3",
	))
	register_node("mod_experimental", list(CYBERPUNK_CORP_RYAZNOV), 3, "mod_security", "Экспериментальные МОДы", "Защитные системы", list("mod_disposal", "mod_joint_torsion", "mod_recycler", "mod_shooting"))
	register_node("mod_engi_adv", list(CYBERPUNK_CORP_RYAZNOV), 3, "mod_engi", "МОДы особых условий", "Защитные системы", list("mod_plating_atmospheric", "mod_jetpack", "mod_rad_protection", "mod_emp_shield"))
	register_node("cp_siege", list(CYBERPUNK_CORP_RYAZNOV), 4, "mod_experimental", "Штурмовые комплекты", "Защитные системы", list(
		"cp4_elite", "cp4_syndicate", "cp4_fist", "cp4_gloves", "cp4_hammer",
		"cp4_jaws", "cp4_axe", "cp4_bay", "cp4_emp_shield", "cp4_compress",
		"cp4_absorber", "cp4_fire", "cp4_backpack",
	))

	// Шахтные машины
	register_node("mech_mining", list(CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT), 3, "parts_upg", "Шахтные мехи и борги", "Шахтные машины", list(
		"clarke_chassis", "clarke_torso", "clarke_head", "clarke_left_arm", "clarke_right_arm",
		"clarke_main", "clarke_peri", "mecha_kineticgun", "borg_upgrade_lavaproof", "borg_upgrade_holding",
		"borg_upgrade_diamonddrill",
	))

	// Машиностроение
	register_node("starlight_vehicle", list(CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_basic_tools", "Наземный транспорт", "Машиностроение", list(
		"starlight_hull_compact", "starlight_hull_microbike", "starlight_hull_bike", "starlight_hull_minivan", "starlight_drivetrain_street",
		"starlight_engine_electric", "starlight_engine_combustion", "starlight_vehicle_platform", "starlight_vehicle_microbike", "starlight_vehicle_bike",
		"starlight_vehicle_minivan", "cyberpunk_taximeter", "cyberpunk_vehicle_digital_key", "starlight_drivetrain_comfort_street", "starlight_engine_battery",
		"starlight_engine_combustion_diesel", "starlight_engine_combustion_gasoline", "starlight_engine_electric_efficiency", "starlight_engine_electric_torque", "starlight_hull_courier_bike",
		"starlight_hull_utility_compact", "starlight_vehicle_part", "starlight_vehicle_standard_car", "starlight_vehicle_tech_bike",
	))
	register_node("cp_fleet", list(CYBERPUNK_CORP_STARLIGHT), 2, "starlight_vehicle", "Грузовые и пассажирские машины", "Машиностроение", list(
		"starlight_hull_large_car", "starlight_hull_cargo_minivan", "starlight_hull_bus", "starlight_hull_cargo_truck", "starlight_drivetrain_tracks",
		"starlight_drivetrain_legs", "starlight_engine_heavy", "starlight_vehicle_large_car", "starlight_vehicle_cargo_minivan", "starlight_vehicle_bus",
		"starlight_vehicle_cargo_truck", "starlight_drivetrain_industrial_tracks", "starlight_drivetrain_industrial_tracks_t2", "starlight_drivetrain_light_tracks", "starlight_drivetrain_light_tracks_t2",
		"starlight_engine_battery_high_output", "starlight_engine_battery_high_output_t2", "starlight_engine_battery_long_range", "starlight_engine_battery_long_range_t2", "starlight_engine_combustion_diesel_t2",
		"starlight_engine_combustion_gasoline_t2", "starlight_engine_electric_efficiency_t2", "starlight_engine_electric_torque_t2", "starlight_engine_industrial_heavy", "starlight_engine_industrial_heavy_t2",
		"starlight_vehicle_cargo_mule",
	))
	register_node("cp13_road", list(CYBERPUNK_CORP_STARLIGHT), 2, "starlight_vehicle", "Спорт и бездорожье", "Машиностроение", list(
		"starlight_drivetrain_offroad", "starlight_engine_performance", "starlight_drivetrain_comfort_street_t2", "starlight_drivetrain_crawler", "starlight_drivetrain_crawler_t2",
		"starlight_drivetrain_race_street", "starlight_drivetrain_race_street_t2", "starlight_drivetrain_rally", "starlight_drivetrain_rally_t2", "starlight_engine_turbo",
		"starlight_engine_turbo_t2", "starlight_hull_courier_bike_t2", "starlight_hull_executive", "starlight_hull_executive_t2", "starlight_hull_pursuit_bike",
		"starlight_hull_pursuit_bike_t2", "starlight_hull_sport_compact", "starlight_hull_sport_compact_t2", "starlight_hull_utility_compact_t2",
	))
	register_node("shuttle_eng", list(CYBERPUNK_CORP_STARLIGHT), 2, "starlight_vehicle", "Тяга и шаттлы", "Машиностроение", list(
		"borg_upgrade_engineering_shuttle_blueprints", "propulsion_engine", "shuttle_blueprints", "shuttle_control", "shuttle_docker",
		"shuttlerods", "shuttle_remote", "ci-thrusters",
	))
	register_node("cp_aviation", list(CYBERPUNK_CORP_STARLIGHT), 3, "shuttle_eng", "Воздушный транспорт", "Машиностроение", list(
		"starlight_drivetrain_lift_nozzles_t2", "starlight_drivetrain_sport_grav_t2", "starlight_drivetrain_stable_grav_t2", "starlight_drivetrain_vector_nozzles_t2", "starlight_drivetrain_flight_nozzles",
		"starlight_drivetrain_lift_nozzles", "starlight_drivetrain_lift_nozzles_t3", "starlight_drivetrain_sport_grav", "starlight_drivetrain_stable_grav", "starlight_drivetrain_vector_nozzles",
		"starlight_vehicle_avi_courier",
	))
	register_node("cp13_truck", list(CYBERPUNK_CORP_STARLIGHT), 3, "cp_fleet", "Тяжёлое шасси и бронетехника", "Машиностроение", list(
		"starlight_engine_armored_heavy_t2", "starlight_hull_armored_compact_t2", "starlight_hull_interceptor_t2", "starlight_hull_apc", "starlight_hull_tank",
		"starlight_vehicle_apc", "starlight_vehicle_tank", "starlight_drivetrain_industrial_tracks_t3", "starlight_drivetrain_light_tracks_t3", "starlight_engine_armored_heavy",
		"starlight_engine_armored_heavy_t3", "starlight_engine_industrial_heavy_t3", "starlight_hull_armored_compact", "starlight_hull_armored_compact_t3", "starlight_hull_interceptor",
		"starlight_hull_interceptor_t3",
	))
	register_node("cp13_rally", list(CYBERPUNK_CORP_STARLIGHT), 3, "cp13_road", "Наземные приводы Т3", "Машиностроение", list(
		"starlight_engine_overdrive_t2", "starlight_drivetrain_comfort_street_t3", "starlight_drivetrain_crawler_t3", "starlight_drivetrain_race_street_t3", "starlight_drivetrain_rally_t3",
		"starlight_engine_battery_high_output_t3", "starlight_engine_battery_long_range_t3", "starlight_engine_combustion_diesel_t3", "starlight_engine_combustion_gasoline_t3", "starlight_engine_electric_efficiency_t3",
		"starlight_engine_electric_torque_t3", "starlight_engine_overdrive", "starlight_engine_overdrive_t3", "starlight_engine_turbo_t3", "starlight_hull_courier_bike_t3",
		"starlight_hull_executive_t3", "starlight_hull_pursuit_bike_t3", "starlight_hull_sport_compact_t3", "starlight_hull_utility_compact_t3",
	))
	register_node("cp13_grav", list(CYBERPUNK_CORP_STARLIGHT), 4, "cp_aviation", "Гравитационные платформы", "Машиностроение", list("starlight_drivetrain_grav", "starlight_drivetrain_sport_grav_t3", "starlight_drivetrain_stable_grav_t3", "starlight_drivetrain_vector_nozzles_t3"))

	// Логистика и добыча
	register_node("mining", list(CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_basic_tools", "Рудное дело", "Логистика и добыча", list(
		"brm", "b_smelter", "b_refinery", "ore_redemption", "mining_equipment_vendor",
		"mining_scanner", "mech_mscanner", "superresonator", "mech_drill", "mod_drill",
		"drill", "mod_orebag", "beacon", "telesci_gps", "mod_gps",
		"mod_visor_meson", "mesons", "b_cyberpunk_mine_store",
	))
	register_node("cp13_belt", list(CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_basic_tools", "Склады и сортировка", "Логистика и добыча", list(
		"cyberpunk_supplier_trans_travel", "starlight_corporate_vending_bus", "cyberpunk_starlight_data_terminal_board", "cyberpunk_starlight_terminal_board", "cargoexpress",
		"conveyor_switch", "conveyor_belt", "mass_driver", "recycler", "stack_machine",
		"stack_console",
	))
	register_node("low_pressure_excavation", list(CYBERPUNK_CORP_STARLIGHT), 2, "mining", "Бурение и плазменная резка", "Логистика и добыча", list(
		"ryaznov_salvage_router", "damagemod", "rangemod", "cooldownmod", "triggermod",
		"hypermod", "borg_upgrade_damagemod", "borg_upgrade_rangemod", "borg_upgrade_cooldownmod", "borg_upgrade_hypermod",
		"mech_plasma_cutter", "plasmacutter_adv",
	))
	register_node("exodrone", list(CYBERPUNK_CORP_STARLIGHT), 2, "cp13_belt", "Разведка и снабжение", "Логистика и добыча", list(
		"exodrone_console", "exodrone_launcher", "exoscanner", "exoscanner_console", "ore_silo",
		"minerbag_holding",
	))
	register_node("mining_adv", list(CYBERPUNK_CORP_STARLIGHT), 3, "low_pressure_excavation", "Глубинная добыча", "Логистика и добыча", list(
		"jackhammer", "drill_diamond", "mech_diamond_drill", "bountymod", "hyperaoemod",
		"repeatermod", "resonatormod",
	))
	register_node("cp13_movers", list(CYBERPUNK_CORP_STARLIGHT), 3, "exodrone", "Грузовые системы", "Логистика и добыча", list("ryaznov_vendor_stock_router", "ryaznov_vending_contract_terminal", "gigabeacon"))
	register_node("cp_expedition", list(CYBERPUNK_CORP_STARLIGHT), 4, "mining_adv", "Экспедиционное снаряжение", "Логистика и добыча", list(
		"super_pointy_tape", "cp4_hook", "cp4_fulton", "cp4_rcd", "cp4_jet",
		"cp4_indoors",
	))

	// Материаловедение
	register_node("material_proc", list(CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_basic_tools", "Материалы и сплавы", "Материаловедение", list(
		"rglass", "plasmaglass", "plasmareinforcedglass", "plasteel", "titaniumglass",
		"plastitanium", "plastitaniumglass", "starlight_ablative_mesh", "starlight_deflection_laminate", "starlight_lightweight_frame",
		"starlight_mobility_servo",
	))
	register_node("cp13_alloy", list(CYBERPUNK_CORP_STARLIGHT), 2, "material_proc", "Армирование и ламинаты", "Материаловедение", list(
		"modular_shield_gate", "modular_shield_generator", "modular_shield_node", "modular_shield_cable", "modular_shield_relay",
		"modular_shield_charger", "modular_shield_well", "modular_shield_console", "cyberpunk_preset_anti_energy_helmet", "cyberpunk_preset_anti_energy_vest",
		"cyberpunk_preset_runner_boots", "cyberpunk_preset_runner_vest", "cyberpunk_preset_starlight_filter_mask", "cyberpunk_preset_starlight_response", "cyberpunk_preset_starlight_skirmisher_vest",
		"starlight_ablative_mesh_t2", "starlight_deflection_laminate_t2", "starlight_lightweight_frame_t2", "starlight_mobility_servo_t2", "reactive_armour",
	))
	register_node("gas_compression", list(CYBERPUNK_CORP_STARLIGHT), 2, "material_proc", "Газовые установки", "Материаловедение", list(
		"tank_compressor", "pump", "emergency_oxygen", "emergency_oxygen_engi", "atmos_thermal",
		"pneumatic_seal", "large_welding_tool",
	))
	register_node("cp_composites", list(CYBERPUNK_CORP_STARLIGHT), 3, "cp13_alloy", "Промышленные композиты", "Материаловедение", list(
		"cyberpunk_boots_composite", "cyberpunk_bracers_composite", "cyberpunk_collar_composite", "cyberpunk_gloves_composite", "cyberpunk_helmet_composite",
		"cyberpunk_knife_frame_composite", "cyberpunk_mask_composite", "cyberpunk_pistol_frame_composite", "cyberpunk_revolver_frame_composite", "cyberpunk_rifle_frame_composite",
		"cyberpunk_smg_frame_composite", "cyberpunk_suit_composite", "cyberpunk_vest_composite", "cyberpunk_visor_composite", "starlight_ablative_mesh_t3",
		"starlight_deflection_laminate_t3", "starlight_lightweight_frame_t3", "starlight_mobility_servo_t3",
	))
	register_node("alientech", list(CYBERPUNK_CORP_STARLIGHT), 3, "cp13_alloy", "Редкие сплавы и инструменты", "Материаловедение", list(
		"ryaznov_production_overclocker", "ryaznov_material_optimizer", "crystallizer", "alienalloy", "alien_crowbar",
		"alien_multitool", "alien_screwdriver", "alien_welder", "alien_wirecutters", "alien_wrench",
	))
	register_node("cp13_shell", list(CYBERPUNK_CORP_STARLIGHT), 4, "cp_composites", "Силовые щиты", "Материаловедение", list("cp4_shield", "cp4_field"))

	// Прикладная физика
	register_node("bluespace_theory", list(CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_basic_tools", "Пространственная физика", "Прикладная физика", list("bluespace_crystal"))
	register_node("electric_weapons", list(CYBERPUNK_CORP_STARLIGHT), 1, "cyberpunk_basic_tools", "Электрооружие", "Прикладная физика", list(
		"stunrevolver", "ioncarbine", "temp_gun", "lasershell", "cyberpunk_crowdline_shock_staff",
		"cyberpunk_energy_frame", "cyberpunk_energy_melee_base", "starlight_laser_emitter", "starlight_plasma_emitter", "starlight_shock_weapon_coating",
		"starlight_thermal_weapon_coating",
	))
	register_node("applied_bluespace", list(CYBERPUNK_CORP_STARLIGHT), 2, "bluespace_theory", "Прикладной блюспейс", "Прикладная физика", list(
		"plumbing_receiver", "bluespacebeaker", "adv_watering_can", "bluespace_coffeepot", "bluespacesyringe",
		"blutrash", "light_replacer_blue", "bluespacebodybag",
	))
	register_node("anomaly_research", list(CYBERPUNK_CORP_STARLIGHT), 2, "bluespace_theory", "Аномальные материалы", "Прикладная физика", list("anomaly_refinery", "anomaly_neutralizer", "space_furnace"))
	register_node("beam_weapons", list(CYBERPUNK_CORP_STARLIGHT), 2, "electric_weapons", "Лучевое оружие", "Прикладная физика", list(
		"xray_laser", "nuclear_gun", "c38_flare", "c38_flare_mag", "starlight_laser_emitter_t2",
		"starlight_plasma_emitter_t2",
	))
	register_node("bluespace_travel", list(CYBERPUNK_CORP_STARLIGHT), 3, "applied_bluespace", "Портальные системы", "Прикладная физика", list(
		"teleconsole", "tele_station", "tele_hub", "launchpad_console", "quantumpad",
		"launchpad", "bluespace_pod", "quantum_keycard", "swapper", "mech_gravcatapult",
		"mech_teleporter", "mech_wormhole_gen",
	))
	register_node("anomaly_shells", list(CYBERPUNK_CORP_STARLIGHT), 3, "anomaly_research", "Аномальные модули", "Прикладная физика", list(
		"bag_holding", "cybernetic_heart_anomalock", "mod_storage_holding", "wormholeprojector", "gravitygun",
		"polymorph_belt", "perceptomatrix", "mod_antigrav", "mod_teleporter", "mod_kinesis",
	))
	register_node("mech_energy_guns", list(CYBERPUNK_CORP_STARLIGHT), 3, "beam_weapons", "Лучевые установки", "Прикладная физика", list(
		"mech_laser", "mech_laser_heavy", "mech_ion", "mech_tesla", "cyberpunk_hotline_energy_blade",
		"cyberpunk_plasma_arc", "cyberpunk_radiant_laser", "starlight_laser_emitter_t3", "starlight_plasma_emitter_t3",
	))
	register_node("cp_phase", list(CYBERPUNK_CORP_STARLIGHT), 4, "bluespace_travel", "Фазовый перенос", "Прикладная физика", list(
		"cyberpunk_energy_portal_board", "desynchronizer", "cp4_pad", "cp4_teleporter", "cp4_phase_rev",
		"cp4_phase_mag",
	))
	register_node("cp_pulse", list(CYBERPUNK_CORP_STARLIGHT), 4, "mech_energy_guns", "Импульсное вооружение", "Прикладная физика", list(
		"beamrifle", "cp4_saber", "cp4_dual", "cp4_pulse", "cp4_pulse_sidearm",
	))

/datum/cp13_research_tree/proc/register_experiments()
	experiment("parts_bluespace", "Калибровка точной оснастки", list("phasic_scanning", "super_capacitor"))
	experiment("fusion", "Разбор промышленного контура", list("ryaznov_power_governor"))
	experiment("mech_heavy", "Разбор несущего каркаса", list("ripley_torso"))
	experiment("xenobiology", "Вскрытие биопринтера", list("limbgrower"))
	experiment("cp13_edit", "Калибровка сканера", list("dnascanner"))
	experiment("cp13_mind", "Архитектура встроенной памяти", list("cp13_benn_cyberdeck_t2"))
	experiment("cp_infiltration", "Спектр ночного зрения", list("night_visision_goggles"))
	experiment("bluespace_travel", "Стабильность блюспейс-ёмкости", list("bluespacebeaker"))
	experiment("mech_energy_guns", "Оптика излучателя", list("starlight_laser_emitter_t2"))
	experiment("cp_intrusion", "Разбор канала связи", list("ryaznov_vending_cyberspace_relay", "cp13_benn_ex_disk_t3"))
	experiment("cp13_jack", "Вскрытие профессиональной деки", list("cp13_benn_gloves_advanced"))
	experiment("cp_neural", "Нейронная обратная связь", list("ci-antidrop"))
	experiment("cp13_soul", "Перенос памяти на носитель", list("cp13_benn_engram_chip", "cp13_benn_cyberdeck_t3"))
	experiment("cp_shadow", "Вскрытие встроенного привода", list("cp13-monowire-t3"))
	experiment("cp_ninja", "Сравнение двух систем маскировки", list("ci-opticamo", "mod_stealth"))
	experiment("cp13_counter", "Разбор скрытого регистратора", list("ci-ear-recorder"))
	experiment("cp13_mask", "Сравнение фильтра и личного ЛЬДа", list("ryaznov_network_filter", "cp13_benn_self_ice_t3"))
	experiment("cp13_peak", "Сравнение ускорителей рефлексов", list("cp13_benn_kerenzikov_t2", "cp13_benn_sandevistan_t2"))
	experiment("cp_arsenal", "Сверка узлов тяжёлого оружия", list("starlight_assault_barrel_t2", "starlight_lmg_feed_223_t2"))
	experiment("syndicate_basic", "Износ магазина после разрядки", list("c38_hotshot_mag"))
	experiment("cp_ordnance", "Разбор пусковых установок", list("starlight_launcher_tube_t2", "starlight_rocket_tube_t2"))
	experiment("cp_defense", "Аудит управляющего ядра", list("asimov_module"))
	experiment("ryaznov_cold_fusion", "Износ охладителя в рабочем реакторе", list("cyberpunk_nuclear_block_board", "cyberpunk_coolant_rod"))
	experiment("cp_siege", "Кинематика штурмового МОДа", list("mod_joint_torsion", "mod_shooting"))
	experiment("cp13_grav", "Сопоставление силовых установок", list("starlight_drivetrain_lift_nozzles_t2", "starlight_drivetrain_flight_nozzles"))
	experiment("cp_expedition", "Полевая проба из шахтного вента", list("drill_diamond", "vent_sample"))
	experiment("cp13_shell", "Разбор композитной брони", list("cyberpunk_bracers_composite"))
	experiment("cp_phase", "Синхронизация телепортов", list("tele_station", "quantumpad"))
	experiment("cp_pulse", "Сравнение двух излучателей", list("mech_laser", "mech_ion"))
	experiment("cp_resuscitation", "Полевая диагностика пациента", list("healthanalyzer_advanced"))
	experiment("cp_biotech", "Проверка хирургического импланта по отчёту о вскрытии", list("ci-surgery", "autopsy_report"))
	experiment("cp13_morph", "Сверка двух систем коррекции тела", list("dnainfuser", "fleshreshaper"))
	experiment("cp13_pharm", "Настройка дозирования", list("chem_mass_spec", "ryaznov_chem_yield_regulator"))
	experiment("cp_targeting", "Сравнение стволов Pulse и Panacea", list("cp_s_pistol", "cp_s_injector"))
	experiment("cp_smart", "Сопряжение визора со смартлинком T2", list("ci-tacvisor", "ci-smart-link-t2"))

/datum/cp13_research_tree/proc/register_presets()
	preset_parts[/obj/item/clothing/accessory/gloves_accessory/bracer/bulwark] = list(/obj/item/cyberpunk_item_module/armor_plate/t2, /obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/accessory/gloves_accessory/bracer/guard] = list(/obj/item/cyberpunk_item_module/armor_plate, /obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/glasses/cyberpunk/benn_optic] = list(/obj/item/cyberpunk_item_module/sensor_bus/t2, /obj/item/cyberpunk_item_module/weight_reducer)
	preset_parts[/obj/item/clothing/glasses/cyberpunk/industrial] = list(/obj/item/cyberpunk_item_module/deflection_laminate, /obj/item/cyberpunk_item_module/insulation_lining)
	preset_parts[/obj/item/clothing/glasses/cyberpunk/threat] = list(/obj/item/cyberpunk_item_module/sensor_bus/t2, /obj/item/cyberpunk_item_module/grounding_bus)
	preset_parts[/obj/item/clothing/gloves/bracer/cyberpunk/bulwark] = list(/obj/item/cyberpunk_item_module/armor_plate/t2, /obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/gloves/bracer/cyberpunk/guard] = list(/obj/item/cyberpunk_item_module/armor_plate, /obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/gloves/cyberpunk/benn_grip] = list(/obj/item/cyberpunk_item_module/mobility_servo, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/gloves/cyberpunk/patrol] = list(/obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/impact_gel)
	preset_parts[/obj/item/clothing/gloves/cyberpunk/ryaznov_knuckle] = list(/obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/armor_plate)
	preset_parts[/obj/item/clothing/gloves/cyberpunk/tech] = list(/obj/item/cyberpunk_item_module/grounding_bus, /obj/item/cyberpunk_item_module/sensor_bus, /obj/item/cyberpunk_item_module/mobility_servo)
	preset_parts[/obj/item/clothing/head/helmet/cyberpunk/anti_energy] = list(/obj/item/cyberpunk_item_module/deflection_laminate, /obj/item/cyberpunk_item_module/grounding_bus, /obj/item/cyberpunk_item_module/insulation_lining)
	preset_parts[/obj/item/clothing/head/helmet/cyberpunk/breacher] = list(/obj/item/cyberpunk_item_module/armor_plate/t2, /obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/head/helmet/cyberpunk/patrol] = list(/obj/item/cyberpunk_item_module/ballistic_weave, /obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/mask/cyberpunk/sealed] = list(/obj/item/cyberpunk_item_module/chemseal_lining/t2, /obj/item/cyberpunk_item_module/insulation_lining, /obj/item/cyberpunk_item_module/medfoam_injector)
	preset_parts[/obj/item/clothing/mask/cyberpunk/starlight_filter] = list(/obj/item/cyberpunk_item_module/chemseal_lining, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/mask/cyberpunk/street] = list(/obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/neck/cyberpunk/patrol] = list(/obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/neck/cyberpunk/ryaznov_guard] = list(/obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/neck/cyberpunk/sealed] = list(/obj/item/cyberpunk_item_module/chemseal_lining, /obj/item/cyberpunk_item_module/insulation_lining, /obj/item/cyberpunk_item_module/medfoam_injector)
	preset_parts[/obj/item/clothing/shoes/cyberpunk/patrol] = list(/obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/mobility_servo)
	preset_parts[/obj/item/clothing/shoes/cyberpunk/runner] = list(/obj/item/cyberpunk_item_module/weight_reducer, /obj/item/cyberpunk_item_module/mobility_servo)
	preset_parts[/obj/item/clothing/shoes/cyberpunk/sealed] = list(/obj/item/cyberpunk_item_module/chemseal_lining, /obj/item/cyberpunk_item_module/insulation_lining, /obj/item/cyberpunk_item_module/grounding_bus)
	preset_parts[/obj/item/clothing/suit/armor/cyberpunk/benn_mirage] = list(/obj/item/cyberpunk_item_module/weight_reducer/t2, /obj/item/cyberpunk_item_module/mobility_servo/t2, /obj/item/cyberpunk_item_module/sensor_bus/t2, /obj/item/cyberpunk_item_module/ablative_mesh)
	preset_parts[/obj/item/clothing/suit/armor/cyberpunk/breacher] = list(/obj/item/cyberpunk_item_module/armor_plate/t2, /obj/item/cyberpunk_item_module/blast_padding/t2, /obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/suit/armor/cyberpunk/firebreak] = list(/obj/item/cyberpunk_item_module/insulation_lining/t2, /obj/item/cyberpunk_item_module/chemseal_lining, /obj/item/cyberpunk_item_module/medfoam_injector, /obj/item/cyberpunk_item_module/grounding_bus)
	preset_parts[/obj/item/clothing/suit/armor/cyberpunk/patrol] = list(/obj/item/cyberpunk_item_module/ballistic_weave, /obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus, /obj/item/cyberpunk_item_module/medfoam_injector)
	preset_parts[/obj/item/clothing/suit/armor/cyberpunk/ryaznov_bulwark] = list(/obj/item/cyberpunk_item_module/armor_plate/t2, /obj/item/cyberpunk_item_module/impact_gel/t2, /obj/item/cyberpunk_item_module/ballistic_weave, /obj/item/cyberpunk_item_module/reactive_hardener/t2)
	preset_parts[/obj/item/clothing/suit/armor/cyberpunk/starlight_response] = list(/obj/item/cyberpunk_item_module/mobility_servo/t2, /obj/item/cyberpunk_item_module/insulation_lining, /obj/item/cyberpunk_item_module/chemseal_lining, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/anti_energy] = list(/obj/item/cyberpunk_item_module/ablative_mesh, /obj/item/cyberpunk_item_module/grounding_bus, /obj/item/cyberpunk_item_module/insulation_lining)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/benn_light] = list(/obj/item/cyberpunk_item_module/ballistic_weave, /obj/item/cyberpunk_item_module/weight_reducer/t2, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/blast] = list(/obj/item/cyberpunk_item_module/blast_padding, /obj/item/cyberpunk_item_module/impact_gel, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/police] = list(/obj/item/cyberpunk_item_module/armor_lining, /obj/item/cyberpunk_item_module/armor_plate)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/runner] = list(/obj/item/cyberpunk_item_module/weight_reducer, /obj/item/cyberpunk_item_module/mobility_servo, /obj/item/cyberpunk_item_module/medfoam_injector)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/ryaznov_heavy] = list(/obj/item/cyberpunk_item_module/armor_plate/t2, /obj/item/cyberpunk_item_module/impact_gel/t2, /obj/item/cyberpunk_item_module/reactive_hardener)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/starlight_skirmisher] = list(/obj/item/cyberpunk_item_module/ballistic_weave, /obj/item/cyberpunk_item_module/mobility_servo/t2, /obj/item/cyberpunk_item_module/insulation_lining)
	preset_parts[/obj/item/clothing/suit/armor/vest/cyberpunk/street_guard] = list(/obj/item/cyberpunk_item_module/armor_plate, /obj/item/cyberpunk_item_module/trauma_mesh, /obj/item/cyberpunk_item_module/sensor_bus)
	preset_parts[/obj/item/gun/ballistic/automatic/ar/cyberpunk/streetline] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/assault_barrel, /obj/item/cyberpunk_item_module/assault_magwell_223, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/pulse] = list(/obj/item/cyberpunk_item_module/firearm_core/smart, /obj/item/cyberpunk_item_module/pistol_barrel/smart, /obj/item/cyberpunk_item_module/pistol_magwell_9mm/smart, /obj/item/cyberpunk_item_module/precision_receiver/smart, /obj/item/cyberpunk_item_module/speed_trigger/smart, /obj/item/cyberpunk_item_module/reflex_sight/smart)
	preset_parts[/obj/item/gun/syringe/cyberpunk/panacea] = list(/obj/item/cyberpunk_item_module/firearm_core/smart, /obj/item/cyberpunk_item_module/pistol_barrel/smart/injector, /obj/item/cyberpunk_item_module/precision_receiver/smart, /obj/item/cyberpunk_item_module/speed_trigger/smart, /obj/item/cyberpunk_item_module/reflex_sight/smart)
	preset_parts[/obj/item/gun/ballistic/automatic/ar/cyberpunk/streetline/systole] = list(/obj/item/cyberpunk_item_module/firearm_core/smart, /obj/item/cyberpunk_item_module/assault_barrel/smart, /obj/item/cyberpunk_item_module/assault_magwell_223/smart, /obj/item/cyberpunk_item_module/precision_receiver/smart, /obj/item/cyberpunk_item_module/speed_trigger/smart, /obj/item/cyberpunk_item_module/reflex_sight/smart)
	preset_parts[/obj/item/gun/ballistic/automatic/smartgun/cyberpunk] = list(/obj/item/cyberpunk_item_module/firearm_core/smart, /obj/item/cyberpunk_item_module/smg_barrel/smart, /obj/item/cyberpunk_item_module/smg_magwell_9mm/smart, /obj/item/cyberpunk_item_module/precision_receiver/smart, /obj/item/cyberpunk_item_module/speed_trigger/smart, /obj/item/cyberpunk_item_module/reflex_sight/smart)
	preset_parts[/obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer/embolus] = list(/obj/item/cyberpunk_item_module/firearm_core/smart, /obj/item/cyberpunk_item_module/shotgun_barrel/smart, /obj/item/cyberpunk_item_module/shotgun_tube/smart, /obj/item/cyberpunk_item_module/precision_receiver/smart, /obj/item/cyberpunk_item_module/speed_trigger/smart, /obj/item/cyberpunk_item_module/reflex_sight/smart)
	preset_parts[/obj/item/gun/ballistic/rifle/boltaction/cyberpunk/longwatch/asystole] = list(/obj/item/cyberpunk_item_module/firearm_core/smart, /obj/item/cyberpunk_item_module/sniper_barrel/smart, /obj/item/cyberpunk_item_module/sniper_chamber/smart, /obj/item/cyberpunk_item_module/precision_receiver/smart, /obj/item/cyberpunk_item_module/speed_trigger/smart, /obj/item/cyberpunk_item_module/reflex_sight/smart)
	preset_parts[/obj/item/gun/ballistic/automatic/l6_saw/cyberpunk/suppressor] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/lmg_barrel, /obj/item/cyberpunk_item_module/lmg_feed_223, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger)
	preset_parts[/obj/item/gun/ballistic/automatic/pistol/cyberpunk/handcannon] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/pistol_barrel, /obj/item/cyberpunk_item_module/pistol_magwell_10mm, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/tactical_light)
	preset_parts[/obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/pistol_barrel, /obj/item/cyberpunk_item_module/pistol_magwell_9mm, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/gun/ballistic/automatic/proto/cyberpunk/breacher] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/smg_barrel, /obj/item/cyberpunk_item_module/smg_magwell_9mm, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/tactical_light)
	preset_parts[/obj/item/gun/ballistic/automatic/proto/cyberpunk/sprinter] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/smg_barrel, /obj/item/cyberpunk_item_module/smg_magwell_9mm, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/gun/ballistic/revolver/cyberpunk/bruiser] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/revolver_barrel, /obj/item/cyberpunk_item_module/cylinder_50, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/tactical_light)
	preset_parts[/obj/item/gun/ballistic/revolver/cyberpunk/sentinel] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/revolver_barrel, /obj/item/cyberpunk_item_module/cylinder_357, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/gun/ballistic/rifle/boltaction/cyberpunk/longwatch] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/sniper_barrel/t2, /obj/item/cyberpunk_item_module/sniper_chamber, /obj/item/cyberpunk_item_module/precision_receiver/t2, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/reflex_sight/t2)
	preset_parts[/obj/item/gun/ballistic/rifle/cyberpunk/marksman] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/rifle_barrel, /obj/item/cyberpunk_item_module/rifle_magwell_223, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/gun/ballistic/rifle/cyberpunk/patrol] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/rifle_barrel, /obj/item/cyberpunk_item_module/rifle_magwell_223, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger, /obj/item/cyberpunk_item_module/tactical_light)
	preset_parts[/obj/item/gun/ballistic/rocketlauncher/cyberpunk/punchline] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/rocket_barrel, /obj/item/cyberpunk_item_module/rocket_tube, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/shotgun_barrel, /obj/item/cyberpunk_item_module/shotgun_tube, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/tactical_light)
	preset_parts[/obj/item/gun/energy/laser/cyberpunk/plasma] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/plasma_emitter, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/damage_trigger, /obj/item/cyberpunk_item_module/tactical_light)
	preset_parts[/obj/item/gun/energy/laser/cyberpunk/radiant] = list(/obj/item/cyberpunk_item_module/firearm_core, /obj/item/cyberpunk_item_module/laser_emitter, /obj/item/cyberpunk_item_module/precision_receiver, /obj/item/cyberpunk_item_module/speed_trigger, /obj/item/cyberpunk_item_module/reflex_sight)
	preset_parts[/obj/item/knife/cyberpunk/axe] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_axe_element, /obj/item/cyberpunk_item_module/balancer)
	preset_parts[/obj/item/knife/cyberpunk/club] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_club_element, /obj/item/cyberpunk_item_module/guard)
	preset_parts[/obj/item/knife/cyberpunk/energy_blade] = list(/obj/item/cyberpunk_item_module/melee_core/t2, /obj/item/cyberpunk_item_module/melee_knife_element/t2, /obj/item/cyberpunk_item_module/thermal_coating, /obj/item/cyberpunk_item_module/balancer)
	preset_parts[/obj/item/knife/cyberpunk/puncture] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_rapier_element, /obj/item/cyberpunk_item_module/guard)
	preset_parts[/obj/item/knife/cyberpunk/rapier] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_rapier_element, /obj/item/cyberpunk_item_module/guard, /obj/item/cyberpunk_item_module/balancer/t2)
	preset_parts[/obj/item/knife/cyberpunk/razor] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_knife_element, /obj/item/cyberpunk_item_module/balancer)
	preset_parts[/obj/item/knife/cyberpunk/shock_staff] = list(/obj/item/cyberpunk_item_module/melee_core/t2, /obj/item/cyberpunk_item_module/melee_staff_element, /obj/item/cyberpunk_item_module/shock_coating/t2, /obj/item/cyberpunk_item_module/guard/t2)
	preset_parts[/obj/item/knife/cyberpunk/spear] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_spear_element, /obj/item/cyberpunk_item_module/guard)
	preset_parts[/obj/item/knife/cyberpunk/staff] = list(/obj/item/cyberpunk_item_module/melee_core, /obj/item/cyberpunk_item_module/melee_staff_element, /obj/item/cyberpunk_item_module/guard/t2, /obj/item/cyberpunk_item_module/balancer)
	preset_parts[/obj/item/knife/cyberpunk/twohand_axe] = list(/obj/item/cyberpunk_item_module/melee_core/t2, /obj/item/cyberpunk_item_module/melee_twohand_axe_element, /obj/item/cyberpunk_item_module/guard)
	preset_parts[/obj/item/knife/cyberpunk/twohand_hammer] = list(/obj/item/cyberpunk_item_module/melee_core/t2, /obj/item/cyberpunk_item_module/melee_twohand_hammer_element, /obj/item/cyberpunk_item_module/guard)
	preset_parts[/obj/item/knife/cyberpunk/twohand_sword] = list(/obj/item/cyberpunk_item_module/melee_core/t2, /obj/item/cyberpunk_item_module/melee_twohand_sword_element, /obj/item/cyberpunk_item_module/guard/t2, /obj/item/cyberpunk_item_module/balancer)

/datum/cp13_research_tree/proc/register_variants()
	conditional_types[/obj/item/paper/cp13_postmortem] = TRUE
	conditional_types[/obj/item/reagent_containers/cup/bottle/starlight_sample] = TRUE
	repair_stock[/obj/item/stock_parts/servo/nano] = TRUE
	repair_stock[/obj/item/stock_parts/scanning_module/adv] = TRUE
	repair_stock[/obj/item/stock_parts/capacitor/adv] = TRUE
	repair_stock[/obj/item/stock_parts/matter_bin/adv] = TRUE
	repair_stock[/obj/item/stock_parts/micro_laser/high] = TRUE

	// Future variants carry their minimum tier without creating a design or generating stock.
	conditional_types[/obj/item/circuitboard/machine/chem_master/condi] = TRUE
	index_product(/obj/item/circuitboard/machine/chem_master/condi, "cafeteria_equip")
	conditional_types[/obj/item/circuitboard/machine/circulator] = TRUE
	index_product(/obj/item/circuitboard/machine/circulator, "starlight_kinetic_reactor")
	conditional_types[/obj/item/circuitboard/machine/coffeemaker/impressa] = TRUE
	index_product(/obj/item/circuitboard/machine/coffeemaker/impressa, "cafeteria_equip")
	conditional_types[/obj/item/circuitboard/machine/cyberpunk_gasoline_generator/foldable] = TRUE
	index_product(/obj/item/circuitboard/machine/cyberpunk_gasoline_generator/foldable, "energy_manipulation")
	conditional_types[/obj/item/circuitboard/machine/engine] = TRUE
	index_product(/obj/item/circuitboard/machine/engine, "shuttle_eng")
	conditional_types[/obj/item/circuitboard/machine/engine/heater] = TRUE
	index_product(/obj/item/circuitboard/machine/engine/heater, "shuttle_eng")
	conditional_types[/obj/item/circuitboard/machine/mechpad] = TRUE
	index_product(/obj/item/circuitboard/machine/mechpad, "mech_heavy")
	conditional_types[/obj/item/circuitboard/machine/ore_redemption/offstation] = TRUE
	index_product(/obj/item/circuitboard/machine/ore_redemption/offstation, "mining")
	conditional_types[/obj/item/circuitboard/machine/portagrav] = TRUE
	index_product(/obj/item/circuitboard/machine/portagrav, "anomaly_shells")
	conditional_types[/obj/item/circuitboard/machine/protolathe] = TRUE
	index_product(/obj/item/circuitboard/machine/protolathe, "construction")
	conditional_types[/obj/item/circuitboard/machine/protolathe/offstation] = TRUE
	index_product(/obj/item/circuitboard/machine/protolathe/offstation, "construction")
	conditional_types[/obj/item/circuitboard/machine/rtg] = TRUE
	index_product(/obj/item/circuitboard/machine/rtg, "fusion")
	conditional_types[/obj/item/circuitboard/machine/rtg/advanced] = TRUE
	index_product(/obj/item/circuitboard/machine/rtg/advanced, "ryaznov_cold_fusion")
	conditional_types[/obj/item/circuitboard/machine/shieldwallgen] = TRUE
	index_product(/obj/item/circuitboard/machine/shieldwallgen, "cp_composites")
	conditional_types[/obj/item/circuitboard/machine/sleeper] = TRUE
	index_product(/obj/item/circuitboard/machine/sleeper, "cryostasis")
	conditional_types[/obj/item/circuitboard/machine/smes/super] = TRUE
	index_product(/obj/item/circuitboard/machine/smes/super, "cp13_res")
	conditional_types[/obj/item/circuitboard/machine/smesbank/super] = TRUE
	index_product(/obj/item/circuitboard/machine/smesbank/super, "cp13_res")
	conditional_types[/obj/item/circuitboard/machine/techfab] = TRUE
	index_product(/obj/item/circuitboard/machine/techfab, "construction")
	conditional_types[/obj/item/circuitboard/machine/thermoelectric_generator] = TRUE
	index_product(/obj/item/circuitboard/machine/thermoelectric_generator, "starlight_kinetic_reactor")
	conditional_types[/obj/item/cyberpunk_item_module/balancer/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/balancer/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/balancer/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/balancer/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/guard/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/guard/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/guard/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/guard/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_axe_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_axe_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_axe_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_axe_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_blade/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_blade/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_blade/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_blade/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_club_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_club_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_club_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_club_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_core/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_core/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_core/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_core/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_head/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_head/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_head/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_head/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_knife_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_knife_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_knife_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_knife_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_rapier_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_rapier_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_rapier_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_rapier_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_spear_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_spear_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_spear_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_spear_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_spike/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_spike/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_spike/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_spike/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_staff_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_staff_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_staff_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_staff_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_twohand_axe_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_twohand_axe_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_twohand_axe_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_twohand_axe_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_twohand_hammer_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_twohand_hammer_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_twohand_hammer_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_twohand_hammer_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/melee_twohand_sword_element/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_twohand_sword_element/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/melee_twohand_sword_element/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/melee_twohand_sword_element/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/serrated_coating/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/serrated_coating/t2, "cp_ballistic")
	conditional_types[/obj/item/cyberpunk_item_module/serrated_coating/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/serrated_coating/t3, "exotic_ammo")
	conditional_types[/obj/item/cyberpunk_item_module/shock_coating/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/shock_coating/t2, "beam_weapons")
	conditional_types[/obj/item/cyberpunk_item_module/shock_coating/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/shock_coating/t3, "mech_energy_guns")
	conditional_types[/obj/item/cyberpunk_item_module/thermal_coating/t2] = TRUE
	index_product(/obj/item/cyberpunk_item_module/thermal_coating/t2, "beam_weapons")
	conditional_types[/obj/item/cyberpunk_item_module/thermal_coating/t3] = TRUE
	index_product(/obj/item/cyberpunk_item_module/thermal_coating/t3, "mech_energy_guns")
	conditional_types[/obj/item/cyberpunk_power_part/coolant_rod/advanced] = TRUE
	index_product(/obj/item/cyberpunk_power_part/coolant_rod/advanced, "ryaznov_cold_fusion")
	conditional_types[/obj/item/cyberpunk_power_part/kinetic_motor/advanced] = TRUE
	index_product(/obj/item/cyberpunk_power_part/kinetic_motor/advanced, "cp13_res")
	conditional_types[/obj/item/cyberpunk_power_part/kinetic_shaft/advanced] = TRUE
	index_product(/obj/item/cyberpunk_power_part/kinetic_shaft/advanced, "cp13_res")
	conditional_types[/obj/item/folded_cp13_structure_kit/bioscanner] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/bioscanner, "medbay_equip")
	conditional_types[/obj/item/folded_cp13_structure_kit/chem_dispenser] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/chem_dispenser, "chem_synthesis")
	conditional_types[/obj/item/folded_cp13_structure_kit/concert_speaker] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/concert_speaker, "gaming")
	conditional_types[/obj/item/folded_cp13_structure_kit/floodlight] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/floodlight, "construction")
	conditional_types[/obj/item/folded_cp13_structure_kit/fridge] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/fridge, "sanitation")
	conditional_types[/obj/item/folded_cp13_structure_kit/fuel_generator] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/fuel_generator, "energy_manipulation")
	conditional_types[/obj/item/folded_cp13_structure_kit/mech_station] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/mech_station, "mech_assembly")
	conditional_types[/obj/item/folded_cp13_structure_kit/microwave] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/microwave, "cafeteria_equip")
	conditional_types[/obj/item/folded_cp13_structure_kit/operating_table] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/operating_table, "surgery")
	conditional_types[/obj/item/folded_cp13_structure_kit/security_barrier] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/security_barrier, "sec_equip")
	conditional_types[/obj/item/folded_cp13_structure_kit/stasis_bed] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/stasis_bed, "cryostasis")
	conditional_types[/obj/item/folded_cp13_structure_kit/stove] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/stove, "cafeteria_equip")
	conditional_types[/obj/item/folded_cp13_structure_kit/table] = TRUE
	index_product(/obj/item/folded_cp13_structure_kit/table, "sanitation")
	conditional_types[/obj/item/mod/module/anomaly_locked/kinesis/plus] = TRUE
	index_product(/obj/item/mod/module/anomaly_locked/kinesis/plus, "cp_phase")
	conditional_types[/obj/item/mod/module/clamp/loader] = TRUE
	index_product(/obj/item/mod/module/clamp/loader, "cp_fleet")
	conditional_types[/obj/item/mod/module/dispenser] = TRUE
	index_product(/obj/item/mod/module/dispenser, "mod_equip")
	conditional_types[/obj/item/mod/module/hat_stabilizer] = TRUE
	index_product(/obj/item/mod/module/hat_stabilizer, "mod_equip")
	conditional_types[/obj/item/mod/module/hydraulic] = TRUE
	index_product(/obj/item/mod/module/hydraulic, "mod_engi")
	conditional_types[/obj/item/mod/module/jump_jet] = TRUE
	index_product(/obj/item/mod/module/jump_jet, "cp_aviation")
	conditional_types[/obj/item/mod/module/magboot/advanced] = TRUE
	index_product(/obj/item/mod/module/magboot/advanced, "mod_engi_adv")
	conditional_types[/obj/item/mod/module/magnet] = TRUE
	index_product(/obj/item/mod/module/magnet, "mod_engi")
	conditional_types[/obj/item/mod/module/megaphone] = TRUE
	index_product(/obj/item/mod/module/megaphone, "sec_equip")
	conditional_types[/obj/item/mod/module/noslip] = TRUE
	index_product(/obj/item/mod/module/noslip, "riot_supression")
	conditional_types[/obj/item/mod/module/pepper_shoulders] = TRUE
	index_product(/obj/item/mod/module/pepper_shoulders, "riot_supression")
	conditional_types[/obj/item/mod/module/power_kick] = TRUE
	index_product(/obj/item/mod/module/power_kick, "mod_experimental")
	conditional_types[/obj/item/mod/module/quick_carry/advanced] = TRUE
	index_product(/obj/item/mod/module/quick_carry/advanced, "mod_medical_adv")
	conditional_types[/obj/item/mod/module/quick_cuff] = TRUE
	index_product(/obj/item/mod/module/quick_cuff, "riot_supression")
	conditional_types[/obj/item/mod/module/reagent_scanner/advanced] = TRUE
	index_product(/obj/item/mod/module/reagent_scanner/advanced, "cp13_kits")
	conditional_types[/obj/item/mod/module/selfcleaner] = TRUE
	index_product(/obj/item/mod/module/selfcleaner, "mod_equip")
	conditional_types[/obj/item/mod/module/shove_blocker] = TRUE
	index_product(/obj/item/mod/module/shove_blocker, "mod_security")
	conditional_types[/obj/item/mod/module/storage/belt] = TRUE
	index_product(/obj/item/mod/module/storage/belt, "mod_equip")
	conditional_types[/obj/item/mod/module/storage/bluespace] = TRUE
	index_product(/obj/item/mod/module/storage/bluespace, "anomaly_shells")
	conditional_types[/obj/item/mod/module/surgical_processor/emergency] = TRUE
	index_product(/obj/item/mod/module/surgical_processor/emergency, "mod_medical_adv")
	conditional_types[/obj/item/mod/module/visor/night] = TRUE
	index_product(/obj/item/mod/module/visor/night, "night_vision")
	conditional_types[/obj/item/mod/module/visor/thermal] = TRUE
	index_product(/obj/item/mod/module/visor/thermal, "cp13_intel")
	conditional_types[/obj/item/organ/cyberimp/arm/shock_absorber/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/shock_absorber/t2, "combat_implants")
	conditional_types[/obj/item/organ/cyberimp/arm/shock_absorber/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/shock_absorber/t3, "cp13_reflex3")
	// The native antagonist gun is still issued by the uplink. Only the modular variant is printed.
	conditional_types[/obj/item/gun/ballistic/automatic/smartgun] = TRUE
	index_product(/obj/item/gun/ballistic/automatic/smartgun, "cp_smart")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/cold] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/cold, "beam_weapons")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/cold/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/cold/t2, "mech_energy_guns")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/cold/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/cold/t3, "cp_pulse")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/fire] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/fire, "beam_weapons")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/fire/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/fire/t2, "mech_energy_guns")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/fire/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/fire/t3, "cp_pulse")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/shock] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/shock, "beam_weapons")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/shock/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/shock/t2, "mech_energy_guns")
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/shock/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strike_effect/shock/t3, "cp_pulse")
	conditional_types[/obj/item/organ/cyberimp/arm/strongarm] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/strongarm, "aus_security")
	conditional_types[/obj/item/organ/cyberimp/arm/tactile_boost/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/tactile_boost/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/arm/tactile_boost/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/tactile_boost/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/baton] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/baton, "riot_supression")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/esword] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/esword, "cp13_covert2")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/esword/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/esword/t2, "cp_covert")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/esword/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/esword/t3, "cp_shadow")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/flash] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/flash, "riot_supression")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher, "explosives")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher/t2, "mech_heavy_arms")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher/t3, "cp_ordnance")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/gun/laser] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/gun/laser, "beam_weapons")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/gun/laser/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/gun/laser/t2, "mech_energy_guns")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/gun/laser/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/gun/laser/t3, "cp_pulse")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/gun/taser] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/gun/taser, "riot_supression")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/medibeam] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/medibeam, "cryostasis")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/medibeam/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/medibeam/t2, "medbay_equip_adv")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/medibeam/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/medibeam/t3, "cp_resuscitation")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/paperwork] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/paperwork, "office_equip")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/popup_shield/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/popup_shield/t2, "aus_security")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/popup_shield/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/popup_shield/t3, "cp_siege")
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/shard] = TRUE
	index_product(/obj/item/organ/cyberimp/arm/toolkit/shard, "cafeteria_equip")
	conditional_types[/obj/item/organ/cyberimp/brain/anti_drop/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/anti_drop/t2, "combat_implants")
	conditional_types[/obj/item/organ/cyberimp/brain/anti_drop/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/anti_drop/t3, "cp13_reflex3")
	conditional_types[/obj/item/organ/cyberimp/brain/anti_stun/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/anti_stun/t2, "combat_implants")
	conditional_types[/obj/item/organ/cyberimp/brain/anti_stun/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/anti_stun/t3, "cp_neural")
	conditional_types[/obj/item/organ/cyberimp/brain/connector] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/connector, "augmentation")
	conditional_types[/obj/item/organ/cyberimp/brain/neurostabilizer] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/neurostabilizer, "bci")
	conditional_types[/obj/item/organ/cyberimp/brain/neurostabilizer/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/neurostabilizer/t2, "combat_implants")
	conditional_types[/obj/item/organ/cyberimp/brain/neurostabilizer/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/neurostabilizer/t3, "cp_neural")
	conditional_types[/obj/item/organ/cyberimp/brain/surgical_processor/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/surgical_processor/t2, "surgery_exp")
	conditional_types[/obj/item/organ/cyberimp/brain/surgical_processor/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/brain/surgical_processor/t3, "cp_biotech")
	conditional_types[/obj/item/organ/cyberimp/chest/adrenaline_booster] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/adrenaline_booster, "cp13_doses")
	conditional_types[/obj/item/organ/cyberimp/chest/adrenaline_booster/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/adrenaline_booster/t2, "cp13_kits")
	conditional_types[/obj/item/organ/cyberimp/chest/adrenaline_booster/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/adrenaline_booster/t3, "cp13_pharm")
	conditional_types[/obj/item/organ/cyberimp/chest/bioconditioner] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/bioconditioner, "medbay_equip_adv")
	conditional_types[/obj/item/organ/cyberimp/chest/blood_pump] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/blood_pump, "medbay_equip_adv")
	conditional_types[/obj/item/organ/cyberimp/chest/metabolism_booster] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/metabolism_booster, "cp13_lab")
	conditional_types[/obj/item/organ/cyberimp/chest/metabolism_booster/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/metabolism_booster/t2, "cp13_doses")
	conditional_types[/obj/item/organ/cyberimp/chest/metabolism_booster/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/metabolism_booster/t3, "cp13_kits")
	conditional_types[/obj/item/organ/cyberimp/chest/spine/atlas] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/spine/atlas, "cp13_grav")
	conditional_types[/obj/item/organ/cyberimp/chest/subdermal_pocket/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/subdermal_pocket/t2, "cp13_covert2")
	conditional_types[/obj/item/organ/cyberimp/chest/subdermal_pocket/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/subdermal_pocket/t3, "cp_covert")
	conditional_types[/obj/item/organ/cyberimp/chest/thrusters/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/thrusters/t2, "cp_aviation")
	conditional_types[/obj/item/organ/cyberimp/chest/thrusters/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/chest/thrusters/t3, "cp13_grav")
	conditional_types[/obj/item/organ/cyberimp/eyes/hud/security/shielded] = TRUE
	index_product(/obj/item/organ/cyberimp/eyes/hud/security/shielded, "cp13_intel")
	conditional_types[/obj/item/organ/cyberimp/eyes/laser] = TRUE
	index_product(/obj/item/organ/cyberimp/eyes/laser, "beam_weapons")
	conditional_types[/obj/item/organ/cyberimp/eyes/laser/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/eyes/laser/t2, "mech_energy_guns")
	conditional_types[/obj/item/organ/cyberimp/eyes/laser/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/eyes/laser/t3, "cp_pulse")
	conditional_types[/obj/item/organ/cyberimp/leg/grip_foot/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/grip_foot/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/leg/grip_foot/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/grip_foot/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/leg/silent_step] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/silent_step, "cp_infiltration")
	conditional_types[/obj/item/organ/cyberimp/leg/speed] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/speed, "cyber_organs")
	conditional_types[/obj/item/organ/cyberimp/leg/speed/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/speed/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/leg/speed/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/speed/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/leg/vertical_booster/reinforced/wall_rebound] = TRUE
	index_product(/obj/item/organ/cyberimp/leg/vertical_booster/reinforced/wall_rebound, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/mouth/air_reserve/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/air_reserve/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/mouth/air_reserve/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/air_reserve/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/mouth/cybersnake/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/cybersnake/t2, "cp_covert")
	conditional_types[/obj/item/organ/cyberimp/mouth/cybersnake/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/cybersnake/t3, "cp_shadow")
	conditional_types[/obj/item/organ/cyberimp/mouth/dart_injector] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/dart_injector, "cp13_covert2")
	conditional_types[/obj/item/organ/cyberimp/mouth/dart_injector/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/dart_injector/t2, "cp_covert")
	conditional_types[/obj/item/organ/cyberimp/mouth/dart_injector/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/dart_injector/t3, "cp_shadow")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/ceramic/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/ceramic/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/ceramic/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/ceramic/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/feline/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/feline/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/feline/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/feline/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/powerjaw/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/powerjaw/t2, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/powerjaw/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/powerjaw/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/t2, "cyber_implants")
	conditional_types[/obj/item/organ/cyberimp/mouth/fangs/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/mouth/fangs/t3, "cyber_organs_adv")
	conditional_types[/obj/item/organ/cyberimp/utility/neck] = TRUE
	index_product(/obj/item/organ/cyberimp/utility/neck, "augmentation")
	conditional_types[/obj/item/organ/cyberimp/utility/skull/opticamo_surface/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/utility/skull/opticamo_surface/t2, "cp_infiltration")
	conditional_types[/obj/item/organ/cyberimp/utility/skull/opticamo_surface/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/utility/skull/opticamo_surface/t3, "cp_ninja")
	conditional_types[/obj/item/organ/cyberimp/utility/skull/subdermal_armor] = TRUE
	index_product(/obj/item/organ/cyberimp/utility/skull/subdermal_armor, "riot_supression")
	conditional_types[/obj/item/organ/cyberimp/utility/skull/subdermal_armor/t2] = TRUE
	index_product(/obj/item/organ/cyberimp/utility/skull/subdermal_armor/t2, "aus_security")
	conditional_types[/obj/item/organ/cyberimp/utility/skull/subdermal_armor/t3] = TRUE
	index_product(/obj/item/organ/cyberimp/utility/skull/subdermal_armor/t3, "cp_siege")

	// Unique kits and equipment with their own sources stay out of ordinary trade.
	conditional_types[/obj/item/circuitboard/computer/aiupload/no_lock] = TRUE
	conditional_types[/obj/item/circuitboard/computer/arcade/amputation] = TRUE
	conditional_types[/obj/item/circuitboard/computer/argos] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_alert/station_only] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/air_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/antinoblium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/bz_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/carbon_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/fixed] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/freon_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/halon_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/healium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/helium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/hydrogen_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/hypernoblium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/miasma_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/mix_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/nitrium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/nitrogen_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/nitrous_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/nocontrol] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/nocontrol/incinerator] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/nocontrol/master] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/noreconnect] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/ordnancemix] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/oxygen_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/plasma_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/pluoxium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/proto_nitrate_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/tritium_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/water_vapor] = TRUE
	conditional_types[/obj/item/circuitboard/computer/atmos_control/zauker_tank] = TRUE
	conditional_types[/obj/item/circuitboard/computer/auxiliary_base] = TRUE
	conditional_types[/obj/item/circuitboard/computer/base_construction] = TRUE
	conditional_types[/obj/item/circuitboard/computer/base_construction/aux] = TRUE
	conditional_types[/obj/item/circuitboard/computer/base_construction/centcom] = TRUE
	conditional_types[/obj/item/circuitboard/computer/borgupload/no_lock] = TRUE
	conditional_types[/obj/item/circuitboard/computer/bsa_control] = TRUE
	conditional_types[/obj/item/circuitboard/computer/caravan] = TRUE
	conditional_types[/obj/item/circuitboard/computer/caravan/pirate] = TRUE
	conditional_types[/obj/item/circuitboard/computer/caravan/syndicate1] = TRUE
	conditional_types[/obj/item/circuitboard/computer/caravan/syndicate2] = TRUE
	conditional_types[/obj/item/circuitboard/computer/caravan/syndicate3] = TRUE
	conditional_types[/obj/item/circuitboard/computer/caravan/trade1] = TRUE
	conditional_types[/obj/item/circuitboard/computer/communications/syndicate] = TRUE
	conditional_types[/obj/item/circuitboard/computer/cyborg_mothership] = TRUE
	conditional_types[/obj/item/circuitboard/computer/cyborg_mothership/bridge] = TRUE
	conditional_types[/obj/item/circuitboard/computer/emergency_pod] = TRUE
	conditional_types[/obj/item/circuitboard/computer/experimental_cloner] = TRUE
	conditional_types[/obj/item/circuitboard/computer/ferry] = TRUE
	conditional_types[/obj/item/circuitboard/computer/ferry/request] = TRUE
	conditional_types[/obj/item/circuitboard/computer/gulag_teleporter_console] = TRUE
	conditional_types[/obj/item/circuitboard/computer/labor_shuttle] = TRUE
	conditional_types[/obj/item/circuitboard/computer/labor_shuttle/one_way] = TRUE
	conditional_types[/obj/item/circuitboard/computer/libraryconsole/bookconsole] = TRUE
	conditional_types[/obj/item/circuitboard/computer/mechpad] = TRUE
	conditional_types[/obj/item/circuitboard/computer/mining_shuttle] = TRUE
	conditional_types[/obj/item/circuitboard/computer/mining_shuttle/common] = TRUE
	conditional_types[/obj/item/circuitboard/computer/monastery_shuttle] = TRUE
	conditional_types[/obj/item/circuitboard/computer/olddoor] = TRUE
	conditional_types[/obj/item/circuitboard/computer/order_console] = TRUE
	conditional_types[/obj/item/circuitboard/computer/order_console/bitrunning] = TRUE
	conditional_types[/obj/item/circuitboard/computer/order_console/mining/golem] = TRUE
	conditional_types[/obj/item/circuitboard/computer/overwatch] = TRUE
	conditional_types[/obj/item/circuitboard/computer/pod] = TRUE
	conditional_types[/obj/item/circuitboard/computer/rdconsole/unlocked] = TRUE
	conditional_types[/obj/item/circuitboard/computer/sat_control] = TRUE
	conditional_types[/obj/item/circuitboard/computer/shuttle] = TRUE
	conditional_types[/obj/item/circuitboard/computer/specops] = TRUE
	conditional_types[/obj/item/circuitboard/computer/station_alert] = TRUE
	conditional_types[/obj/item/circuitboard/computer/swfdoor] = TRUE
	conditional_types[/obj/item/circuitboard/computer/syndicate_shuttle] = TRUE
	conditional_types[/obj/item/circuitboard/computer/syndicate_shuttle_docker] = TRUE
	conditional_types[/obj/item/circuitboard/computer/syndicatedoor] = TRUE
	conditional_types[/obj/item/circuitboard/computer/terminal] = TRUE
	conditional_types[/obj/item/circuitboard/computer/tram_controls] = TRUE
	conditional_types[/obj/item/circuitboard/computer/tram_controls/split] = TRUE
	conditional_types[/obj/item/circuitboard/computer/warrant] = TRUE
	conditional_types[/obj/item/circuitboard/computer/white_ship] = TRUE
	conditional_types[/obj/item/circuitboard/computer/white_ship/bridge] = TRUE
	conditional_types[/obj/item/circuitboard/computer/white_ship/ruin] = TRUE
	conditional_types[/obj/item/circuitboard/machine/abductor] = TRUE
	conditional_types[/obj/item/circuitboard/machine/abductor/core] = TRUE
	conditional_types[/obj/item/circuitboard/machine/bsa/back] = TRUE
	conditional_types[/obj/item/circuitboard/machine/bsa/front] = TRUE
	conditional_types[/obj/item/circuitboard/machine/bsa/middle] = TRUE
	conditional_types[/obj/item/circuitboard/machine/chem_dispenser/abductor] = TRUE
	conditional_types[/obj/item/circuitboard/machine/chem_dispenser/drinks/beer/fullupgrade] = TRUE
	conditional_types[/obj/item/circuitboard/machine/chem_dispenser/drinks/fullupgrade] = TRUE
	conditional_types[/obj/item/circuitboard/machine/chem_dispenser/fullupgrade] = TRUE
	conditional_types[/obj/item/circuitboard/machine/chem_dispenser/mutagensaltpeter] = TRUE
	conditional_types[/obj/item/circuitboard/machine/circuit_imprinter/department] = TRUE
	conditional_types[/obj/item/circuitboard/machine/circuit_imprinter/department/science] = TRUE
	conditional_types[/obj/item/circuitboard/machine/cyberpunk_bank_server] = TRUE
	conditional_types[/obj/item/circuitboard/machine/dna_vault] = TRUE
	conditional_types[/obj/item/circuitboard/machine/ecto_sniffer] = TRUE
	conditional_types[/obj/item/circuitboard/machine/experimental_cloner] = TRUE
	conditional_types[/obj/item/circuitboard/machine/experimental_cloner_scanner] = TRUE
	conditional_types[/obj/item/circuitboard/machine/fishing_portal_generator/emagged] = TRUE
	conditional_types[/obj/item/circuitboard/machine/gulag_teleporter] = TRUE
	conditional_types[/obj/item/circuitboard/machine/hydroponics/fullupgrade] = TRUE
	conditional_types[/obj/item/circuitboard/machine/limbgrower/fullupgrade] = TRUE
	conditional_types[/obj/item/circuitboard/machine/ltsrbt] = TRUE
	conditional_types[/obj/item/circuitboard/machine/materials_market] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department/cargo] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department/engineering] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department/medical] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department/science] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department/security] = TRUE
	conditional_types[/obj/item/circuitboard/machine/protolathe/department/service] = TRUE
	conditional_types[/obj/item/circuitboard/machine/quantum_server] = TRUE
	conditional_types[/obj/item/circuitboard/machine/radioactive_nebula_shielding] = TRUE
	conditional_types[/obj/item/circuitboard/machine/rdserver/oldstation] = TRUE
	conditional_types[/obj/item/circuitboard/machine/sleeper/fullupgrade] = TRUE
	conditional_types[/obj/item/circuitboard/machine/sleeper/party] = TRUE
	conditional_types[/obj/item/circuitboard/machine/sleeper/syndie] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department/cargo] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department/engineering] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department/medical] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department/science] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department/security] = TRUE
	conditional_types[/obj/item/circuitboard/machine/techfab/department/service] = TRUE
	conditional_types[/obj/item/circuitboard/machine/wall_healer] = TRUE
	conditional_types[/obj/item/circuitboard/machine/wall_healer/free] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/antigrav/prebuilt] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/antigrav/prebuilt/locked] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/kinesis/admin] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/kinesis/prebuilt] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/kinesis/prebuilt/locked] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/kinesis/prototype] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/teleporter/prebuilt] = TRUE
	conditional_types[/obj/item/mod/module/anomaly_locked/teleporter/prebuilt/locked] = TRUE
	conditional_types[/obj/item/mod/module/ash_accretion] = TRUE
	conditional_types[/obj/item/mod/module/atrocinator] = TRUE
	conditional_types[/obj/item/mod/module/balloon] = TRUE
	conditional_types[/obj/item/mod/module/balloon/advanced] = TRUE
	conditional_types[/obj/item/mod/module/demoralizer] = TRUE
	conditional_types[/obj/item/mod/module/energy_shield/prototype] = TRUE
	conditional_types[/obj/item/mod/module/eradication_lock] = TRUE
	conditional_types[/obj/item/mod/module/flashlight/darkness] = TRUE
	conditional_types[/obj/item/mod/module/hat_stabilizer/syndicate] = TRUE
	conditional_types[/obj/item/mod/module/infiltrator] = TRUE
	conditional_types[/obj/item/mod/module/insignia] = TRUE
	conditional_types[/obj/item/mod/module/insignia/clown] = TRUE
	conditional_types[/obj/item/mod/module/insignia/commander] = TRUE
	conditional_types[/obj/item/mod/module/insignia/engineer] = TRUE
	conditional_types[/obj/item/mod/module/insignia/janitor] = TRUE
	conditional_types[/obj/item/mod/module/insignia/medic] = TRUE
	conditional_types[/obj/item/mod/module/insignia/security] = TRUE
	conditional_types[/obj/item/mod/module/insignia/syndie] = TRUE
	conditional_types[/obj/item/mod/module/paper_dispenser] = TRUE
	conditional_types[/obj/item/mod/module/recycler/donk] = TRUE
	conditional_types[/obj/item/mod/module/recycler/donk/safe] = TRUE
	conditional_types[/obj/item/mod/module/rewinder] = TRUE
	conditional_types[/obj/item/mod/module/shove_blocker/locked] = TRUE
	conditional_types[/obj/item/mod/module/sphere_transform] = TRUE
	conditional_types[/obj/item/mod/module/springlock] = TRUE
	conditional_types[/obj/item/mod/module/springlock/bite_of_87] = TRUE
	conditional_types[/obj/item/mod/module/stamp] = TRUE
	conditional_types[/obj/item/mod/module/storage/holding/prebuilt] = TRUE
	conditional_types[/obj/item/mod/module/storage/holding/prebuilt/locked] = TRUE
	conditional_types[/obj/item/mod/module/surgical_processor/preloaded] = TRUE
	conditional_types[/obj/item/mod/module/tanner] = TRUE
	conditional_types[/obj/item/mod/module/tem] = TRUE
	conditional_types[/obj/item/mod/module/timeline_jumper] = TRUE
	conditional_types[/obj/item/mod/module/timestopper] = TRUE
	conditional_types[/obj/item/mod/module/visor/rave] = TRUE
	conditional_types[/obj/item/mod/module/welding/syndicate] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/soundhand] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/soundray] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/soundwave] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/strike_effect/soundstrike] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/centcom] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/combat] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/custom] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/shard/katana] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/shard/scythe] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/surgery/cruel] = TRUE
	conditional_types[/obj/item/organ/cyberimp/arm/toolkit/surgery/emagged] = TRUE
	conditional_types[/obj/item/organ/cyberimp/bci] = TRUE
	conditional_types[/obj/item/organ/cyberimp/brain/neural_interface] = TRUE
	conditional_types[/obj/item/organ/cyberimp/chest/blackrock_reverse_cordial] = TRUE
	conditional_types[/obj/item/organ/cyberimp/chest/blackrock_reverse_cordial/t2] = TRUE
	conditional_types[/obj/item/organ/cyberimp/chest/blackrock_reverse_cordial/t3] = TRUE
	conditional_types[/obj/item/organ/cyberimp/chest/kebab_generator] = TRUE
	conditional_types[/obj/item/organ/cyberimp/chest/pump/centcom] = TRUE
	conditional_types[/obj/item/organ/cyberimp/chest/pump/sansufentanyl] = TRUE
	conditional_types[/obj/item/organ/cyberimp/eyes/psi] = TRUE

	// Packed and deployed goods use the same technology. Real hardware can still be unpacked.
	if(!by_type[/obj/machinery/computer/upload/ai/no_lock])
		conditional_types[/obj/machinery/computer/upload/ai/no_lock] = TRUE
	if(!by_type[/obj/machinery/computer/arcade/amputation])
		conditional_types[/obj/machinery/computer/arcade/amputation] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/argos])
		conditional_types[/obj/machinery/computer/shuttle/argos] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/air_tank])
		conditional_types[/obj/machinery/computer/atmos_control/air_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/antinoblium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/antinoblium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/bz_tank])
		conditional_types[/obj/machinery/computer/atmos_control/bz_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/carbon_tank])
		conditional_types[/obj/machinery/computer/atmos_control/carbon_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/fixed])
		conditional_types[/obj/machinery/computer/atmos_control/fixed] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/freon_tank])
		conditional_types[/obj/machinery/computer/atmos_control/freon_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/halon_tank])
		conditional_types[/obj/machinery/computer/atmos_control/halon_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/healium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/healium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/helium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/helium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/hydrogen_tank])
		conditional_types[/obj/machinery/computer/atmos_control/hydrogen_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/hypernoblium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/hypernoblium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/miasma_tank])
		conditional_types[/obj/machinery/computer/atmos_control/miasma_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/mix_tank])
		conditional_types[/obj/machinery/computer/atmos_control/mix_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/nitrium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/nitrium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/nitrogen_tank])
		conditional_types[/obj/machinery/computer/atmos_control/nitrogen_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/nitrous_tank])
		conditional_types[/obj/machinery/computer/atmos_control/nitrous_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/nocontrol])
		conditional_types[/obj/machinery/computer/atmos_control/nocontrol] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/nocontrol/incinerator])
		conditional_types[/obj/machinery/computer/atmos_control/nocontrol/incinerator] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/nocontrol/master])
		conditional_types[/obj/machinery/computer/atmos_control/nocontrol/master] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/noreconnect])
		conditional_types[/obj/machinery/computer/atmos_control/noreconnect] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/ordnancemix])
		conditional_types[/obj/machinery/computer/atmos_control/ordnancemix] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/oxygen_tank])
		conditional_types[/obj/machinery/computer/atmos_control/oxygen_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/plasma_tank])
		conditional_types[/obj/machinery/computer/atmos_control/plasma_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/pluoxium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/pluoxium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/proto_nitrate_tank])
		conditional_types[/obj/machinery/computer/atmos_control/proto_nitrate_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/tritium_tank])
		conditional_types[/obj/machinery/computer/atmos_control/tritium_tank] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/water_vapor])
		conditional_types[/obj/machinery/computer/atmos_control/water_vapor] = TRUE
	if(!by_type[/obj/machinery/computer/atmos_control/zauker_tank])
		conditional_types[/obj/machinery/computer/atmos_control/zauker_tank] = TRUE
	if(!by_type[/obj/machinery/computer/auxiliary_base])
		conditional_types[/obj/machinery/computer/auxiliary_base] = TRUE
	if(!by_type[/obj/machinery/computer/camera_advanced/base_construction])
		conditional_types[/obj/machinery/computer/camera_advanced/base_construction] = TRUE
	if(!by_type[/obj/machinery/computer/camera_advanced/base_construction/aux])
		conditional_types[/obj/machinery/computer/camera_advanced/base_construction/aux] = TRUE
	if(!by_type[/obj/machinery/computer/camera_advanced/base_construction/centcom])
		conditional_types[/obj/machinery/computer/camera_advanced/base_construction/centcom] = TRUE
	if(!by_type[/obj/machinery/computer/upload/borg/no_lock])
		conditional_types[/obj/machinery/computer/upload/borg/no_lock] = TRUE
	if(!by_type[/obj/machinery/computer/bsa_control])
		conditional_types[/obj/machinery/computer/bsa_control] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/caravan])
		conditional_types[/obj/machinery/computer/shuttle/caravan] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/caravan/pirate])
		conditional_types[/obj/machinery/computer/shuttle/caravan/pirate] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/caravan/syndicate1])
		conditional_types[/obj/machinery/computer/shuttle/caravan/syndicate1] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/caravan/syndicate2])
		conditional_types[/obj/machinery/computer/shuttle/caravan/syndicate2] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/caravan/syndicate3])
		conditional_types[/obj/machinery/computer/shuttle/caravan/syndicate3] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/caravan/trade1])
		conditional_types[/obj/machinery/computer/shuttle/caravan/trade1] = TRUE
	if(!by_type[/obj/machinery/computer/communications/syndicate])
		conditional_types[/obj/machinery/computer/communications/syndicate] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/cyborg_mothership])
		conditional_types[/obj/machinery/computer/shuttle/cyborg_mothership] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/cyborg_mothership/bridge])
		conditional_types[/obj/machinery/computer/shuttle/cyborg_mothership/bridge] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/pod])
		conditional_types[/obj/machinery/computer/shuttle/pod] = TRUE
	if(!by_type[/obj/machinery/computer/experimental_cloner])
		conditional_types[/obj/machinery/computer/experimental_cloner] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/ferry])
		conditional_types[/obj/machinery/computer/shuttle/ferry] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/ferry/request])
		conditional_types[/obj/machinery/computer/shuttle/ferry/request] = TRUE
	if(!by_type[/obj/machinery/computer/prisoner/gulag_teleporter_computer])
		conditional_types[/obj/machinery/computer/prisoner/gulag_teleporter_computer] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/labor])
		conditional_types[/obj/machinery/computer/shuttle/labor] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/labor/one_way])
		conditional_types[/obj/machinery/computer/shuttle/labor/one_way] = TRUE
	if(!by_type[/obj/machinery/computer/libraryconsole/bookmanagement])
		conditional_types[/obj/machinery/computer/libraryconsole/bookmanagement] = TRUE
	if(!by_type[/obj/machinery/computer/mechpad])
		conditional_types[/obj/machinery/computer/mechpad] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/mining])
		conditional_types[/obj/machinery/computer/shuttle/mining] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/mining/common])
		conditional_types[/obj/machinery/computer/shuttle/mining/common] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/monastery_shuttle])
		conditional_types[/obj/machinery/computer/shuttle/monastery_shuttle] = TRUE
	if(!by_type[/obj/machinery/computer/pod/old])
		conditional_types[/obj/machinery/computer/pod/old] = TRUE
	if(!by_type[/obj/machinery/computer/order_console/cook])
		conditional_types[/obj/machinery/computer/order_console/cook] = TRUE
	if(!by_type[/obj/machinery/computer/order_console/bitrunning])
		conditional_types[/obj/machinery/computer/order_console/bitrunning] = TRUE
	if(!by_type[/obj/machinery/computer/order_console/mining/golem])
		conditional_types[/obj/machinery/computer/order_console/mining/golem] = TRUE
	if(!by_type[/obj/machinery/computer/security/overwatch])
		conditional_types[/obj/machinery/computer/security/overwatch] = TRUE
	if(!by_type[/obj/machinery/computer/pod])
		conditional_types[/obj/machinery/computer/pod] = TRUE
	if(!by_type[/obj/machinery/computer/sat_control])
		conditional_types[/obj/machinery/computer/sat_control] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/specops])
		conditional_types[/obj/machinery/computer/shuttle/specops] = TRUE
	if(!by_type[/obj/machinery/computer/station_alert])
		conditional_types[/obj/machinery/computer/station_alert] = TRUE
	if(!by_type[/obj/machinery/computer/pod/old/swf])
		conditional_types[/obj/machinery/computer/pod/old/swf] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/syndicate])
		conditional_types[/obj/machinery/computer/shuttle/syndicate] = TRUE
	if(!by_type[/obj/machinery/computer/camera_advanced/shuttle_docker/syndicate])
		conditional_types[/obj/machinery/computer/camera_advanced/shuttle_docker/syndicate] = TRUE
	if(!by_type[/obj/machinery/computer/pod/old/syndicate])
		conditional_types[/obj/machinery/computer/pod/old/syndicate] = TRUE
	if(!by_type[/obj/machinery/computer/terminal])
		conditional_types[/obj/machinery/computer/terminal] = TRUE
	if(!by_type[/obj/machinery/computer/tram_controls])
		conditional_types[/obj/machinery/computer/tram_controls] = TRUE
	if(!by_type[/obj/machinery/computer/warrant])
		conditional_types[/obj/machinery/computer/warrant] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/white_ship])
		conditional_types[/obj/machinery/computer/shuttle/white_ship] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/white_ship/bridge])
		conditional_types[/obj/machinery/computer/shuttle/white_ship/bridge] = TRUE
	if(!by_type[/obj/machinery/computer/shuttle/white_ship/ruin])
		conditional_types[/obj/machinery/computer/shuttle/white_ship/ruin] = TRUE
	if(!by_type[/obj/machinery/power/rtg/abductor])
		conditional_types[/obj/machinery/power/rtg/abductor] = TRUE
	if(!by_type[/obj/machinery/bsa/back])
		conditional_types[/obj/machinery/bsa/back] = TRUE
	if(!by_type[/obj/machinery/bsa/front])
		conditional_types[/obj/machinery/bsa/front] = TRUE
	if(!by_type[/obj/machinery/bsa/middle])
		conditional_types[/obj/machinery/bsa/middle] = TRUE
	if(!by_type[/obj/machinery/chem_dispenser/abductor])
		conditional_types[/obj/machinery/chem_dispenser/abductor] = TRUE
	if(!by_type[/obj/machinery/chem_dispenser/drinks/beer/fullupgrade])
		conditional_types[/obj/machinery/chem_dispenser/drinks/beer/fullupgrade] = TRUE
	if(!by_type[/obj/machinery/chem_dispenser/drinks/fullupgrade])
		conditional_types[/obj/machinery/chem_dispenser/drinks/fullupgrade] = TRUE
	if(!by_type[/obj/machinery/chem_dispenser/fullupgrade])
		conditional_types[/obj/machinery/chem_dispenser/fullupgrade] = TRUE
	if(!by_type[/obj/machinery/chem_dispenser/mutagensaltpeter])
		conditional_types[/obj/machinery/chem_dispenser/mutagensaltpeter] = TRUE
	if(!by_type[/obj/machinery/chem_master/condimaster])
		conditional_types[/obj/machinery/chem_master/condimaster] = TRUE
		index_product(/obj/machinery/chem_master/condimaster, "cafeteria_equip")
	if(!by_type[/obj/machinery/rnd/production/circuit_imprinter/department])
		conditional_types[/obj/machinery/rnd/production/circuit_imprinter/department] = TRUE
	if(!by_type[/obj/machinery/rnd/production/circuit_imprinter/department/science])
		conditional_types[/obj/machinery/rnd/production/circuit_imprinter/department/science] = TRUE
	if(!by_type[/obj/machinery/atmospherics/components/binary/circulator])
		conditional_types[/obj/machinery/atmospherics/components/binary/circulator] = TRUE
		index_product(/obj/machinery/atmospherics/components/binary/circulator, "starlight_kinetic_reactor")
	if(!by_type[/obj/machinery/coffeemaker/impressa])
		conditional_types[/obj/machinery/coffeemaker/impressa] = TRUE
		index_product(/obj/machinery/coffeemaker/impressa, "cafeteria_equip")
	if(!by_type[/obj/machinery/cyberpunk_bank_server])
		conditional_types[/obj/machinery/cyberpunk_bank_server] = TRUE
	if(!by_type[/obj/machinery/power/cyberpunk_generator/gasoline/foldable])
		conditional_types[/obj/machinery/power/cyberpunk_generator/gasoline/foldable] = TRUE
		index_product(/obj/machinery/power/cyberpunk_generator/gasoline/foldable, "energy_manipulation")
	if(!by_type[/obj/machinery/dna_vault])
		conditional_types[/obj/machinery/dna_vault] = TRUE
	if(!by_type[/obj/machinery/ecto_sniffer])
		conditional_types[/obj/machinery/ecto_sniffer] = TRUE
	if(!by_type[/obj/machinery/power/shuttle_engine])
		conditional_types[/obj/machinery/power/shuttle_engine] = TRUE
		index_product(/obj/machinery/power/shuttle_engine, "shuttle_eng")
	if(!by_type[/obj/machinery/power/shuttle_engine/heater])
		conditional_types[/obj/machinery/power/shuttle_engine/heater] = TRUE
		index_product(/obj/machinery/power/shuttle_engine/heater, "shuttle_eng")
	if(!by_type[/obj/machinery/experimental_cloner])
		conditional_types[/obj/machinery/experimental_cloner] = TRUE
	if(!by_type[/obj/machinery/experimental_cloner_scanner])
		conditional_types[/obj/machinery/experimental_cloner_scanner] = TRUE
	if(!by_type[/obj/machinery/fishing_portal_generator/emagged])
		conditional_types[/obj/machinery/fishing_portal_generator/emagged] = TRUE
	if(!by_type[/obj/machinery/gulag_teleporter])
		conditional_types[/obj/machinery/gulag_teleporter] = TRUE
	if(!by_type[/obj/machinery/hydroponics/constructable/fullupgrade])
		conditional_types[/obj/machinery/hydroponics/constructable/fullupgrade] = TRUE
	if(!by_type[/obj/machinery/limbgrower])
		conditional_types[/obj/machinery/limbgrower] = TRUE
	if(!by_type[/obj/machinery/ltsrbt])
		conditional_types[/obj/machinery/ltsrbt] = TRUE
	if(!by_type[/obj/machinery/materials_market])
		conditional_types[/obj/machinery/materials_market] = TRUE
	if(!by_type[/obj/machinery/mechpad])
		conditional_types[/obj/machinery/mechpad] = TRUE
		index_product(/obj/machinery/mechpad, "mech_heavy")
	if(!by_type[/obj/machinery/mineral/ore_redemption/offstation])
		conditional_types[/obj/machinery/mineral/ore_redemption/offstation] = TRUE
		index_product(/obj/machinery/mineral/ore_redemption/offstation, "mining")
	if(!by_type[/obj/machinery/power/portagrav])
		conditional_types[/obj/machinery/power/portagrav] = TRUE
		index_product(/obj/machinery/power/portagrav, "anomaly_shells")
	if(!by_type[/obj/machinery/rnd/production/protolathe])
		conditional_types[/obj/machinery/rnd/production/protolathe] = TRUE
		index_product(/obj/machinery/rnd/production/protolathe, "construction")
	if(!by_type[/obj/machinery/rnd/production/protolathe/department])
		conditional_types[/obj/machinery/rnd/production/protolathe/department] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/department/cargo])
		conditional_types[/obj/machinery/rnd/production/protolathe/department/cargo] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/department/engineering])
		conditional_types[/obj/machinery/rnd/production/protolathe/department/engineering] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/department/medical])
		conditional_types[/obj/machinery/rnd/production/protolathe/department/medical] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/department/science])
		conditional_types[/obj/machinery/rnd/production/protolathe/department/science] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/department/security])
		conditional_types[/obj/machinery/rnd/production/protolathe/department/security] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/department/service])
		conditional_types[/obj/machinery/rnd/production/protolathe/department/service] = TRUE
	if(!by_type[/obj/machinery/rnd/production/protolathe/offstation])
		conditional_types[/obj/machinery/rnd/production/protolathe/offstation] = TRUE
		index_product(/obj/machinery/rnd/production/protolathe/offstation, "construction")
	if(!by_type[/obj/machinery/quantum_server])
		conditional_types[/obj/machinery/quantum_server] = TRUE
	if(!by_type[/obj/machinery/nebula_shielding/radiation])
		conditional_types[/obj/machinery/nebula_shielding/radiation] = TRUE
	if(!by_type[/obj/machinery/rnd/server/oldstation])
		conditional_types[/obj/machinery/rnd/server/oldstation] = TRUE
	if(!by_type[/obj/machinery/power/rtg])
		conditional_types[/obj/machinery/power/rtg] = TRUE
		index_product(/obj/machinery/power/rtg, "fusion")
	if(!by_type[/obj/machinery/power/rtg/advanced])
		conditional_types[/obj/machinery/power/rtg/advanced] = TRUE
		index_product(/obj/machinery/power/rtg/advanced, "ryaznov_cold_fusion")
	if(!by_type[/obj/machinery/power/shieldwallgen])
		conditional_types[/obj/machinery/power/shieldwallgen] = TRUE
		index_product(/obj/machinery/power/shieldwallgen, "cp_composites")
	if(!by_type[/obj/machinery/sleeper])
		conditional_types[/obj/machinery/sleeper] = TRUE
		index_product(/obj/machinery/sleeper, "cryostasis")
	if(!by_type[/obj/machinery/sleeper/syndie/fullupgrade])
		conditional_types[/obj/machinery/sleeper/syndie/fullupgrade] = TRUE
	if(!by_type[/obj/machinery/sleeper/party])
		conditional_types[/obj/machinery/sleeper/party] = TRUE
	if(!by_type[/obj/machinery/sleeper/syndie])
		conditional_types[/obj/machinery/sleeper/syndie] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab])
		conditional_types[/obj/machinery/rnd/production/techfab] = TRUE
		index_product(/obj/machinery/rnd/production/techfab, "construction")
	if(!by_type[/obj/machinery/rnd/production/techfab/department])
		conditional_types[/obj/machinery/rnd/production/techfab/department] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab/department/cargo])
		conditional_types[/obj/machinery/rnd/production/techfab/department/cargo] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab/department/engineering])
		conditional_types[/obj/machinery/rnd/production/techfab/department/engineering] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab/department/medical])
		conditional_types[/obj/machinery/rnd/production/techfab/department/medical] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab/department/science])
		conditional_types[/obj/machinery/rnd/production/techfab/department/science] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab/department/security])
		conditional_types[/obj/machinery/rnd/production/techfab/department/security] = TRUE
	if(!by_type[/obj/machinery/rnd/production/techfab/department/service])
		conditional_types[/obj/machinery/rnd/production/techfab/department/service] = TRUE
	if(!by_type[/obj/machinery/power/thermoelectric_generator])
		conditional_types[/obj/machinery/power/thermoelectric_generator] = TRUE
		index_product(/obj/machinery/power/thermoelectric_generator, "starlight_kinetic_reactor")
	if(!by_type[/obj/machinery/wall_healer])
		conditional_types[/obj/machinery/wall_healer] = TRUE
	if(!by_type[/obj/machinery/wall_healer/free])
		conditional_types[/obj/machinery/wall_healer/free] = TRUE
	if(!by_type[/obj/machinery/sleeper/bioscanner/foldable])
		conditional_types[/obj/machinery/sleeper/bioscanner/foldable] = TRUE
		index_product(/obj/machinery/sleeper/bioscanner/foldable, "medbay_equip")
	if(!by_type[/obj/machinery/chem_dispenser/foldable])
		conditional_types[/obj/machinery/chem_dispenser/foldable] = TRUE
		index_product(/obj/machinery/chem_dispenser/foldable, "chem_synthesis")
	if(!by_type[/obj/structure/concertspeaker/foldable])
		conditional_types[/obj/structure/concertspeaker/foldable] = TRUE
		index_product(/obj/structure/concertspeaker/foldable, "gaming")
	if(!by_type[/obj/machinery/power/floodlight/foldable])
		conditional_types[/obj/machinery/power/floodlight/foldable] = TRUE
		index_product(/obj/machinery/power/floodlight/foldable, "construction")
	if(!by_type[/obj/machinery/smartfridge/foldable])
		conditional_types[/obj/machinery/smartfridge/foldable] = TRUE
		index_product(/obj/machinery/smartfridge/foldable, "sanitation")
	if(!by_type[/obj/machinery/power/cyberpunk_generator/gasoline/foldable])
		conditional_types[/obj/machinery/power/cyberpunk_generator/gasoline/foldable] = TRUE
		index_product(/obj/machinery/power/cyberpunk_generator/gasoline/foldable, "energy_manipulation")
	if(!by_type[/obj/machinery/mech_bay_recharge_port/foldable])
		conditional_types[/obj/machinery/mech_bay_recharge_port/foldable] = TRUE
		index_product(/obj/machinery/mech_bay_recharge_port/foldable, "mech_assembly")
	if(!by_type[/obj/machinery/microwave/foldable])
		conditional_types[/obj/machinery/microwave/foldable] = TRUE
		index_product(/obj/machinery/microwave/foldable, "cafeteria_equip")
	if(!by_type[/obj/structure/table/optable/foldable])
		conditional_types[/obj/structure/table/optable/foldable] = TRUE
		index_product(/obj/structure/table/optable/foldable, "surgery")
	if(!by_type[/obj/structure/barricade/security/foldable])
		conditional_types[/obj/structure/barricade/security/foldable] = TRUE
		index_product(/obj/structure/barricade/security/foldable, "sec_equip")
	if(!by_type[/obj/machinery/stasis/foldable])
		conditional_types[/obj/machinery/stasis/foldable] = TRUE
		index_product(/obj/machinery/stasis/foldable, "cryostasis")
	if(!by_type[/obj/machinery/stove/foldable])
		conditional_types[/obj/machinery/stove/foldable] = TRUE
		index_product(/obj/machinery/stove/foldable, "cafeteria_equip")
	if(!by_type[/obj/structure/table/foldable])
		conditional_types[/obj/structure/table/foldable] = TRUE
		index_product(/obj/structure/table/foldable, "sanitation")

/// Corporate-only branches. No station starting tech, deconstruction rewards or edict checks.

/datum/techweb_node/cp_arsenal
	id = "cp_arsenal"
	display_name = "Арсенал оперативников"
	description = "Серийное оружие оперативников и специализированные магазины."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_makarov", "cp4_clandestine", "cp4_revolver", "cp4_mateba", "cp4_bulldog", "cp4_combat", "cp4_c20",
		"cp4_m90", "cp4_l6", "cp4_sniper", "cp4_drum", "cp4_drum_slug", "cp4_drum_flechette", "cp4_drum_fire",
		"cp4_drum_meteor", "cp4_pistol_mag", "cp4_pistol_ap", "cp4_pistol_hp", "cp4_pistol_fire", "cp4_c20_mag",
		"cp4_c20_ap", "cp4_c20_hp", "cp4_c20_fire", "cp4_speedloader", "cp4_belt", "cp4_belt_ap", "cp4_belt_hp",
		"cp4_belt_fire", "cp4_belt_match", "cp4_m90_mag", "cp4_sniper_mag", "cp4_sniper_ap", "cp4_sniper_fire",
		"cp4_sniper_dis", "cp4_sniper_match",
	)

/datum/techweb_node/cp_phase
	id = "cp_phase"
	display_name = "Фазовый перенос"
	description = "Портативная телепортация и фазовые боеприпасы."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_pad", "cp4_teleporter", "cp4_phase_rev", "cp4_phase_mag")

/datum/techweb_node/cp_network
	id = "cp_network"
	display_name = "Защищённые сети"
	description = "Автономные защитные модули, шины данных и сетевые импланты."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp_infiltration
	id = "cp_infiltration"
	display_name = "Оптическая маскировка"
	description = "Адаптивные покрытия, скрытое наблюдение и оптические импланты."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp_stasis
	id = "cp_stasis"
	display_name = "Стазис"
	description = "Остановка биологических процессов в камере и при транспортировке."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp_covert
	id = "cp_covert"
	display_name = "Скрытое вооружение"
	description = "Мононить, гаррота и встраиваемые клинки."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp_shadow
	id = "cp_shadow"
	display_name = "Скрытое ношение"
	description = "Замаскированное оружие, глушители и снаряжение контрактников."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_dagger", "cp4_sleepy", "cp4_lipstick", "cp4_penbang", "cp4_ebow", "cp4_baton", "cp4_noslip",
		"cp4_projector", "cp4_holster", "cp4_disguise", "cp4_wraith", "cp4_goggles", "cp4_spoofer",
		"cp4_storage", "cp4_stealth", "cp4_infiltrator",
	)

/datum/techweb_node/cp_intrusion
	id = "cp_intrusion"
	display_name = "Перехват сигналов"
	description = "Подмена сигналов, глушение связи и скрытое наблюдение."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_doorjack", "cp4_emag", "cp4_flash", "cp4_jammer", "cp4_emp_implant", "cp4_hacker", "cp4_pulse_emp",
		"cp4_camera",
	)

/datum/techweb_node/cp_ninja
	id = "cp_ninja"
	display_name = "Снаряжение ниндзя"
	description = "Энергокатана, сюрикены и модули инфильтрации для МОД."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_katana", "cp4_star", "cp4_ninja_under", "cp4_ninja_mask", "cp4_ninja_sheath", "cp4_ninja_cell",
		"cp4_ninja", "cp4_monitor", "cp4_ninja_stealth", "cp4_dispenser", "cp4_dna", "cp4_recall",
		"cp4_adrenaline", "cp4_net",
	)

/datum/techweb_node/cp_neural
	id = "cp_neural"
	display_name = "Нейропрограммирование"
	description = "Гипнотические устройства и вмешательство в память."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_hypnosis", "cp4_hypnogrenade", "cp4_memory", "cp4_freedom")

/datum/techweb_node/cp_ballistic
	id = "cp_ballistic"
	display_name = "Длинноствольное оружие"
	description = "Винтовки, дробовики и улучшенные модули оружия."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp_ordnance
	id = "cp_ordnance"
	display_name = "Осадное вооружение"
	description = "Гранатомёты, ракетные установки и специальные боеприпасы."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_launcher", "cp4_rocket", "cp4_heap", "cp4_gl", "cp4_grenades", "cp4_rubber", "cp4_charge",
		"cp4_breach", "cp4_frag", "cp4_bomb", "cp4_micro", "cp4_macro",
	)

/datum/techweb_node/cp_siege
	id = "cp_siege"
	display_name = "Штурмовые комплекты"
	description = "Тяжёлое снаряжение, силовые инструменты и штурмовые модули МОД."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_elite", "cp4_syndicate", "cp4_fist", "cp4_gloves", "cp4_hammer", "cp4_jaws", "cp4_axe", "cp4_bay",
		"cp4_emp_shield", "cp4_compress", "cp4_absorber", "cp4_fire", "cp4_backpack",
	)

/datum/techweb_node/cp_defense
	id = "cp_defense"
	display_name = "Автономная оборона"
	description = "Развёртываемые турели, модификации боргов и средства подавления."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_turret", "cp4_sink", "cp4_emp", "cp4_bola")

/datum/techweb_node/cp_fleet
	id = "cp_fleet"
	display_name = "Грузовой транспорт"
	description = "Грузовики, автобусы и транспортные модули второго поколения."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp_aviation
	id = "cp_aviation"
	display_name = "Спецтранспорт"
	description = "Бронетехника, гравитационные платформы, ави и модули третьего поколения."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp_composites
	id = "cp_composites"
	display_name = "Промышленные композиты"
	description = "Композитные каркасы и облегчённая экипировка."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp_pulse
	id = "cp_pulse"
	display_name = "Импульсные системы"
	description = "Импульсные излучатели, энергетические клинки и защитные поля."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_saber", "cp4_dual", "cp4_pulse", "cp4_pulse_sidearm", "cp4_shield", "cp4_field", "cp4_arm")

/datum/techweb_node/cp_expedition
	id = "cp_expedition"
	display_name = "Экспедиционное снаряжение"
	description = "Мобильное строительство, добыча и автономные приводы."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_hook", "cp4_fulton", "cp4_rcd", "cp4_jet", "cp4_indoors")

/datum/techweb_node/cp_biometry
	id = "cp_biometry"
	display_name = "Биометрическая телеметрия"
	description = "Смартлинк и биометрический прицел для настройки канала наведения."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)
	design_ids = list("cp_sight")

/datum/techweb_node/cp_guidance
	id = "cp_guidance"
	display_name = "Управляемый выстрел"
	description = "Модульный пистолет Pulse и медицинский инъектор Panacea с управляемым выстрелом."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)
	design_ids = list("cp2_pulse", "cp2_panacea", "cp2_m9", "cp_s_core", "cp_s_pistol", "cp_s_m9", "cp_s_injector", "cp_s_receiver", "cp_s_trigger")

/datum/techweb_node/cp_targeting
	id = "cp_targeting"
	display_name = "Наведение по биосигналам"
	description = "Автомат Systole, тактический визор и смартлинк второго поколения."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)
	design_ids = list("cp3_systole", "ci-smart-link-t2", "cp3_m223", "cp_s_assault", "cp_s_m223")

/datum/techweb_node/cp_smart
	id = "cp_smart"
	display_name = "Биометрическое оружие"
	description = "Пистолет-пулемёт Abielle, дробовик Embolus, винтовка Asystole и самонаводящиеся боеприпасы Heartseeker."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_abielle", "cp4_embolus", "cp4_asystole", "ci-smart-link-t3", "cp4_smartmag", "cp4_seeker", "cp4_smartslug", "cp_s_smg", "cp_s_m160", "cp_s_shotgun", "cp_s_tube", "cp_s_sniper", "cp_s_chamber", "cp4_chem", "cp4_syringe", "cp4_dna_gun")

/datum/techweb_node/cp_resuscitation
	id = "cp_resuscitation"
	display_name = "Полевая реанимация"
	description = "Медицинские лучи и компактная аппаратура для реанимации."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list(
		"cp4_beam", "cp4_mod_beam", "cp4_defib", "cp4_compact_defib", "cp4_hypo", "cp4_stim", "cp4_medkit",
		"cp4_medkit_plus",
	)

/datum/techweb_node/cp_biotech
	id = "cp_biotech"
	display_name = "Экспериментальная хирургия"
	description = "Специализированные автохирурги и хирургические протоколы."
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
	design_ids = list("cp4_surgery", "cp4_revive", "cp4_thermal", "cp4_xray", "cp4_resist", "cp4_analyzer", "cp4_mulligan")

// Plate a player-built MOD instead of handing out an equipped role loadout.
/obj/item/mod/construction/plating/cp_ninja
	theme = /datum/mod_theme/ninja

/obj/item/mod/construction/plating/cp_syndicate
	theme = /datum/mod_theme/syndicate

/obj/item/mod/construction/plating/cp_infiltrator
	theme = /datum/mod_theme/infiltrator

/obj/item/mod/construction/plating/cp_elite
	theme = /datum/mod_theme/elite

/datum/design/cp13_restricted
	id = DESIGN_ID_IGNORE
	build_type = PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецснаряжение")

/datum/design/cp13_restricted/accessory
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)

/datum/design/cp13_restricted/device
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/gold = SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_restricted/advanced
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/gold = SHEET_MATERIAL_AMOUNT * 2, /datum/material/diamond = SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_restricted/prototype
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10, /datum/material/diamond = SHEET_MATERIAL_AMOUNT * 2, /datum/material/bluespace = SHEET_MATERIAL_AMOUNT * 2)

/datum/design/cp13_restricted/device/dagger
	id = "cp4_dagger"
	name = "Энергокинжал в ручке"
	build_path = /obj/item/pen/edagger

/datum/design/cp13_restricted/accessory/sleepy
	id = "cp4_sleepy"
	name = "Ручка-инъектор"
	build_path = /obj/item/pen/sleepy

/datum/design/cp13_restricted/accessory/lipstick
	id = "cp4_lipstick"
	name = "Замаскированный аппликатор"
	build_path = /obj/item/lipstick/syndie

/datum/design/cp13_restricted/device/penbang
	id = "cp4_penbang"
	name = "Взрывная ручка"
	build_path = /obj/item/pen/penbang

/datum/design/cp13_restricted/advanced/ebow
	id = "cp4_ebow"
	name = "Карманный энергоарбалет"
	build_path = /obj/item/gun/energy/recharge/ebow
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/device/baton
	id = "cp4_baton"
	name = "Дубинка контрактника"
	build_path = /obj/item/melee/baton/telescopic/contractor_baton

/datum/design/cp13_restricted/device/noslip
	id = "cp4_noslip"
	name = "Нескользящая обувь «Хамелеон»"
	build_path = /obj/item/clothing/shoes/chameleon/noslip

/datum/design/cp13_restricted/advanced/projector
	id = "cp4_projector"
	name = "Голографический проектор «Хамелеон»"
	build_path = /obj/item/chameleon

/datum/design/cp13_restricted/accessory/holster
	id = "cp4_holster"
	name = "Кобура «Хамелеон»"
	build_path = /obj/item/clothing/accessory/holster/chameleon

/datum/design/cp13_restricted/device/disguise
	id = "cp4_disguise"
	name = "МОД • Хамелеон"
	build_path = /obj/item/mod/module/chameleon
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/wraith
	id = "cp4_wraith"
	name = "МОД • Призрак"
	build_path = /obj/item/mod/module/stealth/wraith
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/goggles
	id = "cp4_goggles"
	name = "Тепловизор Синдиката"
	build_path = /obj/item/clothing/glasses/thermal/syndi

/datum/design/cp13_restricted/device/spoofer
	id = "cp4_spoofer"
	name = "Имитатор отпечатков"
	build_path = /obj/item/forensics_spoofer

/datum/design/cp13_restricted/device/storage
	id = "cp4_storage"
	name = "Имплант-тайник"
	build_path = /obj/item/implant/storage

/datum/design/cp13_restricted/advanced/stealth
	id = "cp4_stealth"
	name = "Маскировочный имплант"
	build_path = /obj/item/implant/stealth

/datum/design/cp13_restricted/prototype/infiltrator
	id = "cp4_infiltrator"
	name = "Обшивка МОД «Инфильтратор»"
	build_path = /obj/item/mod/construction/plating/cp_infiltrator
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/doorjack
	id = "cp4_doorjack"
	name = "Электронная отмычка"
	build_path = /obj/item/card/emag/doorjack

/datum/design/cp13_restricted/prototype/emag
	id = "cp4_emag"
	name = "Карта взлома"
	build_path = /obj/item/card/emag

/datum/design/cp13_restricted/device/flash
	id = "cp4_flash"
	name = "ЭМИ-фонарь"
	build_path = /obj/item/flashlight/emp

/datum/design/cp13_restricted/device/jammer
	id = "cp4_jammer"
	name = "Глушитель сигналов"
	build_path = /obj/item/jammer

/datum/design/cp13_restricted/device/emp_implant
	id = "cp4_emp_implant"
	name = "Имплантер ЭМИ"
	build_path = /obj/item/implanter/emp

/datum/design/cp13_restricted/advanced/hacker
	id = "cp4_hacker"
	name = "МОД • Перехват питания"
	build_path = /obj/item/mod/module/hacker
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/pulse_emp
	id = "cp4_pulse_emp"
	name = "МОД • Импульсный подавитель"
	build_path = /obj/item/mod/module/emp_shield/pulse
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/camera
	id = "cp4_camera"
	name = "МОД • Машинное зрение"
	build_path = /obj/item/mod/module/welding/camera_vision
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/prototype/katana
	id = "cp4_katana"
	name = "Энергокатана"
	build_path = /obj/item/energy_katana

/datum/design/cp13_restricted/accessory/star
	id = "cp4_star"
	name = "Сюрикен ниндзя"
	build_path = /obj/item/throwing_star/stamina/ninja

/datum/design/cp13_restricted/accessory/ninja_under
	id = "cp4_ninja_under"
	name = "Поддоспешник ниндзя"
	build_path = /obj/item/clothing/under/syndicate/ninja

/datum/design/cp13_restricted/device/ninja_mask
	id = "cp4_ninja_mask"
	name = "Маска ниндзя"
	build_path = /obj/item/clothing/mask/gas/ninja

/datum/design/cp13_restricted/device/ninja_sheath
	id = "cp4_ninja_sheath"
	name = "Ножны ниндзя"
	build_path = /obj/item/storage/belt/sheath/ninja

/datum/design/cp13_restricted/advanced/ninja_cell
	id = "cp4_ninja_cell"
	name = "Батарея костюма ниндзя"
	build_path = /obj/item/stock_parts/power_store/cell/ninja

/datum/design/cp13_restricted/prototype/ninja
	id = "cp4_ninja"
	name = "Обшивка МОД «Ниндзя»"
	build_path = /obj/item/mod/construction/plating/cp_ninja
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/monitor
	id = "cp4_monitor"
	name = "МОД • Монитор ниндзя"
	build_path = /obj/item/mod/module/status_readout/ninja
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/prototype/ninja_stealth
	id = "cp4_ninja_stealth"
	name = "МОД • Маскировка ниндзя"
	build_path = /obj/item/mod/module/stealth/ninja
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/dispenser
	id = "cp4_dispenser"
	name = "МОД • Диспенсер ниндзя"
	build_path = /obj/item/mod/module/dispenser/ninja
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/dna
	id = "cp4_dna"
	name = "МОД • Усиленная ДНК-блокировка"
	build_path = /obj/item/mod/module/dna_lock/reinforced
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/recall
	id = "cp4_recall"
	name = "МОД • Возврат оружия"
	build_path = /obj/item/mod/module/weapon_recall
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/adrenaline
	id = "cp4_adrenaline"
	name = "МОД • Адреналиновый стимулятор"
	build_path = /obj/item/mod/module/adrenaline_boost
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/net
	id = "cp4_net"
	name = "МОД • Энергосеть"
	build_path = /obj/item/mod/module/energy_net
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/hypnosis
	id = "cp4_hypnosis"
	name = "Гипнотическая вспышка"
	build_path = /obj/item/assembly/flash/hypnotic

/datum/design/cp13_restricted/advanced/hypnogrenade
	id = "cp4_hypnogrenade"
	name = "Гипнотическая граната"
	build_path = /obj/item/grenade/hypnotic

/datum/design/cp13_restricted/prototype/memory
	id = "cp4_memory"
	name = "Протокол перепрограммирования памяти"
	build_path = /obj/item/disk/surgery/brainwashing

/datum/design/cp13_restricted/device/freedom
	id = "cp4_freedom"
	name = "Имплант освобождения"
	build_path = /obj/item/implant/freedom

/datum/design/cp13_restricted/device/makarov
	id = "cp4_makarov"
	name = "Пистолет Макарова"
	build_path = /obj/item/gun/ballistic/automatic/pistol
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/device/clandestine
	id = "cp4_clandestine"
	name = "Скрытый пистолет"
	build_path = /obj/item/gun/ballistic/automatic/pistol/clandestine
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/device/revolver
	id = "cp4_revolver"
	name = "Револьвер .357"
	build_path = /obj/item/gun/ballistic/revolver
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/advanced/mateba
	id = "cp4_mateba"
	name = "Револьвер Mateba"
	build_path = /obj/item/gun/ballistic/revolver/mateba
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/advanced/bulldog
	id = "cp4_bulldog"
	name = "Автоматический дробовик Bulldog"
	build_path = /obj/item/gun/ballistic/shotgun/bulldog/unrestricted
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/advanced/combat
	id = "cp4_combat"
	name = "Компактный боевой дробовик"
	build_path = /obj/item/gun/ballistic/shotgun/automatic/combat/compact
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/advanced/c20
	id = "cp4_c20"
	name = "Пистолет-пулемёт C-20r"
	build_path = /obj/item/gun/ballistic/automatic/c20r/unrestricted
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/prototype/m90
	id = "cp4_m90"
	name = "Карабин M-90"
	build_path = /obj/item/gun/ballistic/automatic/m90/unrestricted
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/prototype/l6
	id = "cp4_l6"
	name = "Пулемёт L6 SAW"
	build_path = /obj/item/gun/ballistic/automatic/l6_saw/unrestricted
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/prototype/sniper
	id = "cp4_sniper"
	name = "Снайперская винтовка"
	build_path = /obj/item/gun/ballistic/rifle/sniper_rifle
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/accessory/drum
	id = "cp4_drum"
	name = "Барабан Bulldog"
	build_path = /obj/item/ammo_box/magazine/m12g
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/drum_slug
	id = "cp4_drum_slug"
	name = "Барабан Bulldog • Пуля"
	build_path = /obj/item/ammo_box/magazine/m12g/slug
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/drum_flechette
	id = "cp4_drum_flechette"
	name = "Барабан Bulldog • Флешетты"
	build_path = /obj/item/ammo_box/magazine/m12g/flechette
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/drum_fire
	id = "cp4_drum_fire"
	name = "Барабан Bulldog • Зажигательный"
	build_path = /obj/item/ammo_box/magazine/m12g/dragon
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/drum_meteor
	id = "cp4_drum_meteor"
	name = "Барабан Bulldog • Метеор"
	build_path = /obj/item/ammo_box/magazine/m12g/meteor
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/pistol_mag
	id = "cp4_pistol_mag"
	name = "Магазин 10 мм"
	build_path = /obj/item/ammo_box/magazine/m10mm
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/pistol_ap
	id = "cp4_pistol_ap"
	name = "Магазин 10 мм • Бронебойный"
	build_path = /obj/item/ammo_box/magazine/m10mm/ap
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/pistol_hp
	id = "cp4_pistol_hp"
	name = "Магазин 10 мм • Экспансивный"
	build_path = /obj/item/ammo_box/magazine/m10mm/hp
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/pistol_fire
	id = "cp4_pistol_fire"
	name = "Магазин 10 мм • Зажигательный"
	build_path = /obj/item/ammo_box/magazine/m10mm/fire
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/c20_mag
	id = "cp4_c20_mag"
	name = "Магазин C-20r"
	build_path = /obj/item/ammo_box/magazine/smgm45
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/c20_ap
	id = "cp4_c20_ap"
	name = "Магазин C-20r • Бронебойный"
	build_path = /obj/item/ammo_box/magazine/smgm45/ap
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/c20_hp
	id = "cp4_c20_hp"
	name = "Магазин C-20r • Экспансивный"
	build_path = /obj/item/ammo_box/magazine/smgm45/hp
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/c20_fire
	id = "cp4_c20_fire"
	name = "Магазин C-20r • Зажигательный"
	build_path = /obj/item/ammo_box/magazine/smgm45/incen
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/speedloader
	id = "cp4_speedloader"
	name = "Обойма .357"
	build_path = /obj/item/ammo_box/speedloader/c357
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/belt
	id = "cp4_belt"
	name = "Короб L6 SAW"
	build_path = /obj/item/ammo_box/magazine/m7mm
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/belt_ap
	id = "cp4_belt_ap"
	name = "Короб L6 SAW • Бронебойный"
	build_path = /obj/item/ammo_box/magazine/m7mm/ap
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/belt_hp
	id = "cp4_belt_hp"
	name = "Короб L6 SAW • Экспансивный"
	build_path = /obj/item/ammo_box/magazine/m7mm/hollow
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/belt_fire
	id = "cp4_belt_fire"
	name = "Короб L6 SAW • Зажигательный"
	build_path = /obj/item/ammo_box/magazine/m7mm/incen
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/belt_match
	id = "cp4_belt_match"
	name = "Короб L6 SAW • Матчевый"
	build_path = /obj/item/ammo_box/magazine/m7mm/match
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/m90_mag
	id = "cp4_m90_mag"
	name = "Магазин M-90"
	build_path = /obj/item/ammo_box/magazine/m223
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/sniper_mag
	id = "cp4_sniper_mag"
	name = "Снайперский магазин"
	build_path = /obj/item/ammo_box/magazine/sniper_rounds
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/sniper_ap
	id = "cp4_sniper_ap"
	name = "Снайперский магазин • Бронебойный"
	build_path = /obj/item/ammo_box/magazine/sniper_rounds/penetrator
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/sniper_fire
	id = "cp4_sniper_fire"
	name = "Снайперский магазин • Зажигательный"
	build_path = /obj/item/ammo_box/magazine/sniper_rounds/incendiary
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/sniper_dis
	id = "cp4_sniper_dis"
	name = "Снайперский магазин • Подавление"
	build_path = /obj/item/ammo_box/magazine/sniper_rounds/disruptor
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/sniper_match
	id = "cp4_sniper_match"
	name = "Снайперский магазин • Матчевый"
	build_path = /obj/item/ammo_box/magazine/sniper_rounds/marksman
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/prototype/launcher
	id = "cp4_launcher"
	name = "Ракетная установка"
	build_path = /obj/item/gun/ballistic/rocketlauncher/unrestricted
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/device/rocket
	id = "cp4_rocket"
	name = "Боекомплект ракетной установки"
	build_path = /obj/item/ammo_box/rocket
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/heap
	id = "cp4_heap"
	name = "Кумулятивная ракета"
	build_path = /obj/item/ammo_casing/rocket/heap
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/prototype/gl
	id = "cp4_gl"
	name = "Гранатомёт"
	build_path = /obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/device/grenades
	id = "cp4_grenades"
	name = "Гранаты 40 мм"
	build_path = /obj/item/ammo_box/a40mm
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/rubber
	id = "cp4_rubber"
	name = "Резиновые гранаты 40 мм"
	build_path = /obj/item/ammo_box/a40mm/rubber
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/charge
	id = "cp4_charge"
	name = "Заряд C-4"
	build_path = /obj/item/grenade/c4

/datum/design/cp13_restricted/advanced/breach
	id = "cp4_breach"
	name = "Заряд X-4"
	build_path = /obj/item/grenade/c4/x4

/datum/design/cp13_restricted/accessory/frag
	id = "cp4_frag"
	name = "Осколочная граната"
	build_path = /obj/item/grenade/frag

/datum/design/cp13_restricted/advanced/bomb
	id = "cp4_bomb"
	name = "Мини-бомба Синдиката"
	build_path = /obj/item/grenade/syndieminibomb

/datum/design/cp13_restricted/device/micro
	id = "cp4_micro"
	name = "Имплант микробомбы"
	build_path = /obj/item/implant/explosive

/datum/design/cp13_restricted/advanced/macro
	id = "cp4_macro"
	name = "Имплант макробомбы"
	build_path = /obj/item/implant/explosive/macro

/datum/design/cp13_restricted/prototype/elite
	id = "cp4_elite"
	name = "Обшивка МОД «Элита»"
	build_path = /obj/item/mod/construction/plating/cp_elite
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/prototype/syndicate
	id = "cp4_syndicate"
	name = "Обшивка МОД Синдиката"
	build_path = /obj/item/mod/construction/plating/cp_syndicate
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/fist
	id = "cp4_fist"
	name = "Силовой кулак"
	build_path = /obj/item/melee/powerfist

/datum/design/cp13_restricted/device/gloves
	id = "cp4_gloves"
	name = "Скоростные перчатки"
	build_path = /obj/item/clothing/gloves/rapid

/datum/design/cp13_restricted/advanced/hammer
	id = "cp4_hammer"
	name = "Штурмовая кувалда"
	build_path = /obj/item/sledgehammer/syndie

/datum/design/cp13_restricted/device/jaws
	id = "cp4_jaws"
	name = "Силовой лом Синдиката"
	build_path = /obj/item/crowbar/power/syndicate

/datum/design/cp13_restricted/device/axe
	id = "cp4_axe"
	name = "Абордажный топор"
	build_path = /obj/item/fireaxe/boardingaxe

/datum/design/cp13_restricted/advanced/bay
	id = "cp4_bay"
	name = "Скрытый оружейный отсек меха"
	build_path = /obj/item/mecha_parts/mecha_equipment/concealed_weapon_bay

/datum/design/cp13_restricted/advanced/emp_shield
	id = "cp4_emp_shield"
	name = "МОД • Усиленная защита от ЭМИ"
	build_path = /obj/item/mod/module/emp_shield/advanced
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/compress
	id = "cp4_compress"
	name = "МОД • Компрессия пластин"
	build_path = /obj/item/mod/module/plate_compression
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/absorber
	id = "cp4_absorber"
	name = "МОД • Амортизаторы"
	build_path = /obj/item/mod/module/shock_absorber
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/fire
	id = "cp4_fire"
	name = "МОД • Огнемёт"
	build_path = /obj/item/mod/module/flamethrower
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/backpack
	id = "cp4_backpack"
	name = "МОД • Грузовой отсек Синдиката"
	build_path = /obj/item/mod/module/storage/syndicate
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/prototype/turret
	id = "cp4_turret"
	name = "Складная турель"
	build_path = /obj/item/deployable_turret_folded

/datum/design/cp13_restricted/prototype/sink
	id = "cp4_sink"
	name = "Поглотитель энергии"
	build_path = /obj/item/powersink

/datum/design/cp13_restricted/device/emp
	id = "cp4_emp"
	name = "Электромагнитная граната"
	build_path = /obj/item/grenade/empgrenade

/datum/design/cp13_restricted/accessory/bola
	id = "cp4_bola"
	name = "Тактическая бола"
	build_path = /obj/item/restraints/legcuffs/bola/tactical

/datum/design/cp13_restricted/advanced/pad
	id = "cp4_pad"
	name = "Портативная стартовая площадка"
	build_path = /obj/item/storage/briefcase/launchpad

/datum/design/cp13_restricted/prototype/teleporter
	id = "cp4_teleporter"
	name = "Телепорт Синдиката"
	build_path = /obj/item/syndicate_teleporter

/datum/design/cp13_restricted/device/phase_rev
	id = "cp4_phase_rev"
	name = "Фазовая обойма .357"
	build_path = /obj/item/ammo_box/speedloader/c357/phasic
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/device/phase_mag
	id = "cp4_phase_mag"
	name = "Фазовый магазин M-90"
	build_path = /obj/item/ammo_box/magazine/m223/phasic
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/advanced/saber
	id = "cp4_saber"
	name = "Энергомеч"
	build_path = /obj/item/melee/energy/sword/saber

/datum/design/cp13_restricted/prototype/dual
	id = "cp4_dual"
	name = "Двойной энергомеч"
	build_path = /obj/item/dualsaber

/datum/design/cp13_restricted/prototype/pulse
	id = "cp4_pulse"
	name = "Импульсная винтовка"
	build_path = /obj/item/gun/energy/pulse
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/advanced/pulse_sidearm
	id = "cp4_pulse_sidearm"
	name = "Импульсный пистолет"
	build_path = /obj/item/gun/energy/pulse/pistol
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)

/datum/design/cp13_restricted/prototype/shield
	id = "cp4_shield"
	name = "Усиленный энергощит"
	build_path = /obj/item/shield/energy/advanced

/datum/design/cp13_restricted/prototype/field
	id = "cp4_field"
	name = "МОД • Энергетическое поле"
	build_path = /obj/item/mod/module/energy_shield
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/advanced/arm
	id = "cp4_arm"
	name = "Автохирург • Лазерная рука"
	build_path = /obj/item/autosurgeon/syndicate/laser_arm

/datum/design/cp13_restricted/device/hook
	id = "cp4_hook"
	name = "Альпинистский крюк"
	build_path = /obj/item/climbing_hook/syndicate

/datum/design/cp13_restricted/advanced/fulton
	id = "cp4_fulton"
	name = "Эвакуационный комплект «Фултон»"
	build_path = /obj/item/extraction_pack/syndicate

/datum/design/cp13_restricted/prototype/rcd
	id = "cp4_rcd"
	name = "Боевой РСУ"
	build_path = /obj/item/construction/rcd/combat

/datum/design/cp13_restricted/advanced/jet
	id = "cp4_jet"
	name = "МОД • Продвинутый реактивный ранец"
	build_path = /obj/item/mod/module/jetpack/advanced
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")

/datum/design/cp13_restricted/device/indoors
	id = "cp4_indoors"
	name = "Модификатор кинетического ускорителя для помещений"
	build_path = /obj/item/borg/upgrade/modkit/indoors

/datum/design/cp13_cyberimplant_combat/smart_link/t2
	id = "ci-smart-link-t2"
	name = /obj/item/organ/cyberimp/arm/smart_link/t2::name
	desc = /obj/item/organ/cyberimp/arm/smart_link/t2::desc
	build_path = /obj/item/organ/cyberimp/arm/smart_link/t2
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/titanium = SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_cyberimplant_combat/smart_link/t3
	id = "ci-smart-link-t3"
	name = /obj/item/organ/cyberimp/arm/smart_link/t3::name
	desc = /obj/item/organ/cyberimp/arm/smart_link/t3::desc
	build_path = /obj/item/organ/cyberimp/arm/smart_link/t3
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/diamond = SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_smart
	id = DESIGN_ID_IGNORE
	build_type = PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/gold = SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_smart/part
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT)

/datum/design/cp13_smart/part/sight
	id = "cp_sight"
	name = /obj/item/cyberpunk_item_module/reflex_sight/smart::name
	build_path = /obj/item/cyberpunk_item_module/reflex_sight/smart

/datum/design/cp13_smart/part/s_core
	id = "cp_s_core"
	name = /obj/item/cyberpunk_item_module/firearm_core/smart::name
	build_path = /obj/item/cyberpunk_item_module/firearm_core/smart

/datum/design/cp13_smart/part/s_pistol
	id = "cp_s_pistol"
	name = /obj/item/cyberpunk_item_module/pistol_barrel/smart::name
	build_path = /obj/item/cyberpunk_item_module/pistol_barrel/smart

/datum/design/cp13_smart/part/s_m9
	id = "cp_s_m9"
	name = /obj/item/cyberpunk_item_module/pistol_magwell_9mm/smart::name
	build_path = /obj/item/cyberpunk_item_module/pistol_magwell_9mm/smart

/datum/design/cp13_smart/part/s_injector
	id = "cp_s_injector"
	name = /obj/item/cyberpunk_item_module/pistol_barrel/smart/injector::name
	build_path = /obj/item/cyberpunk_item_module/pistol_barrel/smart/injector

/datum/design/cp13_smart/part/s_receiver
	id = "cp_s_receiver"
	name = /obj/item/cyberpunk_item_module/precision_receiver/smart::name
	build_path = /obj/item/cyberpunk_item_module/precision_receiver/smart

/datum/design/cp13_smart/part/s_trigger
	id = "cp_s_trigger"
	name = /obj/item/cyberpunk_item_module/speed_trigger/smart::name
	build_path = /obj/item/cyberpunk_item_module/speed_trigger/smart

/datum/design/cp13_smart/part/s_assault
	id = "cp_s_assault"
	name = /obj/item/cyberpunk_item_module/assault_barrel/smart::name
	build_path = /obj/item/cyberpunk_item_module/assault_barrel/smart

/datum/design/cp13_smart/part/s_m223
	id = "cp_s_m223"
	name = /obj/item/cyberpunk_item_module/assault_magwell_223/smart::name
	build_path = /obj/item/cyberpunk_item_module/assault_magwell_223/smart

/datum/design/cp13_smart/part/s_smg
	id = "cp_s_smg"
	name = /obj/item/cyberpunk_item_module/smg_barrel/smart::name
	build_path = /obj/item/cyberpunk_item_module/smg_barrel/smart

/datum/design/cp13_smart/part/s_m160
	id = "cp_s_m160"
	name = /obj/item/cyberpunk_item_module/smg_magwell_9mm/smart::name
	build_path = /obj/item/cyberpunk_item_module/smg_magwell_9mm/smart

/datum/design/cp13_smart/part/s_shotgun
	id = "cp_s_shotgun"
	name = /obj/item/cyberpunk_item_module/shotgun_barrel/smart::name
	build_path = /obj/item/cyberpunk_item_module/shotgun_barrel/smart

/datum/design/cp13_smart/part/s_tube
	id = "cp_s_tube"
	name = /obj/item/cyberpunk_item_module/shotgun_tube/smart::name
	build_path = /obj/item/cyberpunk_item_module/shotgun_tube/smart

/datum/design/cp13_smart/part/s_sniper
	id = "cp_s_sniper"
	name = /obj/item/cyberpunk_item_module/sniper_barrel/smart::name
	build_path = /obj/item/cyberpunk_item_module/sniper_barrel/smart

/datum/design/cp13_smart/part/s_chamber
	id = "cp_s_chamber"
	name = /obj/item/cyberpunk_item_module/sniper_chamber/smart::name
	build_path = /obj/item/cyberpunk_item_module/sniper_chamber/smart

/datum/design/cp13_smart/pulse
	id = "cp2_pulse"
	name = /obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/pulse::name
	desc = /obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/pulse::desc
	build_path = /obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm/pulse

/datum/design/cp13_smart/panacea
	id = "cp2_panacea"
	name = /obj/item/gun/syringe/cyberpunk/panacea::name
	desc = /obj/item/gun/syringe/cyberpunk/panacea::desc
	build_path = /obj/item/gun/syringe/cyberpunk/panacea

/datum/design/cp13_smart/systole
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/gold = SHEET_MATERIAL_AMOUNT * 2, /datum/material/diamond = SHEET_MATERIAL_AMOUNT)
	id = "cp3_systole"
	name = /obj/item/gun/ballistic/automatic/ar/cyberpunk/streetline/systole::name
	desc = /obj/item/gun/ballistic/automatic/ar/cyberpunk/streetline/systole::desc
	build_path = /obj/item/gun/ballistic/automatic/ar/cyberpunk/streetline/systole

/datum/design/cp13_restricted/prototype/abielle
	id = "cp4_abielle"
	name = /obj/item/gun/ballistic/automatic/smartgun/cyberpunk::name
	desc = /obj/item/gun/ballistic/automatic/smartgun/cyberpunk::desc
	build_path = /obj/item/gun/ballistic/automatic/smartgun/cyberpunk
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/prototype/embolus
	id = "cp4_embolus"
	name = /obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer/embolus::name
	desc = /obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer/embolus::desc
	build_path = /obj/item/gun/ballistic/shotgun/cyberpunk/room_clearer/embolus
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/prototype/asystole
	id = "cp4_asystole"
	name = /obj/item/gun/ballistic/rifle/boltaction/cyberpunk/longwatch/asystole::name
	desc = /obj/item/gun/ballistic/rifle/boltaction/cyberpunk/longwatch/asystole::desc
	build_path = /obj/item/gun/ballistic/rifle/boltaction/cyberpunk/longwatch/asystole
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_smart/pulse_mag
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	id = "cp2_m9"
	name = "Магазин Pulse, 9 мм"
	build_path = /obj/item/ammo_box/magazine/m9mm
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_smart/systole_mag
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	id = "cp3_m223"
	name = "Укороченный магазин Systole, .223"
	build_path = /obj/item/ammo_box/magazine/m223/systole
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)

/datum/design/cp13_restricted/accessory/embolus_slug
	id = "cp4_smartslug"
	name = "Пулевой патрон Embolus"
	build_path = /obj/item/ammo_casing/shotgun
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/device/smartmag
	id = "cp4_smartmag"
	name = "Магазин самонаводящихся пуль Abielle"
	build_path = /obj/item/ammo_box/magazine/smartgun
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/device/seeker
	id = "cp4_seeker"
	name = "Самонаводящаяся обойма Heartseeker, .357"
	build_path = /obj/item/ammo_box/speedloader/c357/heartseeker
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/advanced/chem
	id = "cp4_chem"
	name = "Химический дротикомёт"
	build_path = /obj/item/gun/chem
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/advanced/syringe
	id = "cp4_syringe"
	name = "Шприцемёт Синдиката"
	build_path = /obj/item/gun/syringe/syndicate
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/advanced/dna_gun
	id = "cp4_dna_gun"
	name = "Генетический инъектор"
	build_path = /obj/item/gun/syringe/dna
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_restricted/prototype/beam
	id = "cp4_beam"
	name = "Медицинский лучевой излучатель"
	build_path = /obj/item/gun/medbeam
	category = list(RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_RANGED)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/prototype/mod_beam
	id = "cp4_mod_beam"
	name = "МОД • Медицинский излучатель"
	build_path = /obj/item/mod/module/medbeam
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/defib
	id = "cp4_defib"
	name = "МОД • Боевой дефибриллятор"
	build_path = /obj/item/mod/module/defibrillator/combat
	category = list(RND_CATEGORY_MODSUITS + "/Спецснаряжение")
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/compact_defib
	id = "cp4_compact_defib"
	name = "Боевой дефибриллятор"
	build_path = /obj/item/defibrillator/compact/combat/loaded
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/hypo
	id = "cp4_hypo"
	name = "Боевой гипоспрей"
	build_path = /obj/item/reagent_containers/hypospray/combat
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/device/stim
	id = "cp4_stim"
	name = "Автоинъектор стимуляторов"
	build_path = /obj/item/reagent_containers/hypospray/medipen/stimulants
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/medkit
	id = "cp4_medkit"
	name = "Тактическая аптечка"
	build_path = /obj/item/storage/medkit/tactical
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/prototype/medkit_plus
	id = "cp4_medkit_plus"
	name = "Усиленная тактическая аптечка"
	build_path = /obj/item/storage/medkit/tactical/premium
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/surgery
	id = "cp4_surgery"
	name = "Протокол пластической хирургии"
	build_path = /obj/item/disk/surgery/advanced_plastic_surgery
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/prototype/revive
	id = "cp4_revive"
	name = "Автохирург • Реаниматор"
	build_path = /obj/item/autosurgeon/syndicate/reviver
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/thermal
	id = "cp4_thermal"
	name = "Автохирург • Тепловизор"
	build_path = /obj/item/autosurgeon/syndicate/thermal_eyes
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/prototype/xray
	id = "cp4_xray"
	name = "Автохирург • Рентген"
	build_path = /obj/item/autosurgeon/syndicate/xray_eyes
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/prototype/resist
	id = "cp4_resist"
	name = "Автохирург • Нейростабилизатор"
	build_path = /obj/item/autosurgeon/syndicate/anti_stun
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/analyzer
	id = "cp4_analyzer"
	name = "Сканер со скрытым излучателем"
	build_path = /obj/item/healthanalyzer/rad_laser
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/design/cp13_restricted/advanced/mulligan
	id = "cp4_mulligan"
	name = "Сыворотка смены внешности"
	build_path = /obj/item/reagent_containers/syringe/mulligan
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	category = list(RND_CATEGORY_EQUIPMENT + "/Спецмедицина")

/datum/techweb_node/cp13_retail
	id = "cp13_retail"
	display_name = "Магазин и договоры"
	description = "Город и быт · Магазин и договоры"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_pub
	id = "cp13_pub"
	display_name = "Бар и розлив"
	description = "Город и быт · Бар и розлив"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_comps
	id = "cp13_comps"
	display_name = "Сеть и контроллеры"
	description = "Автоматика · Сеть и контроллеры"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_deck
	id = "cp13_deck"
	display_name = "Ручные деки и носители"
	description = "Сеть · Ручные деки и носители"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_topdeck
	id = "cp13_topdeck"
	display_name = "Профессиональные деки"
	description = "Сеть · Профессиональные деки"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_jack
	id = "cp13_jack"
	display_name = "Электронный доступ"
	description = "Электронная отмычка и карта взлома"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_os
	id = "cp13_os"
	display_name = "Встроенные деки"
	description = "Нейротехнологии · Встроенные деки"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_mind
	id = "cp13_mind"
	display_name = "Запись сознания и встроенные деки Т3"
	description = "Нейротехнологии · Запись сознания и встроенные деки Т3"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_soul
	id = "cp13_soul"
	display_name = "Энграммирование"
	description = "Плата энграмматора¹"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_covert1
	id = "cp13_covert1"
	display_name = "Скрытое снаряжение"
	description = "Разведка и маскировка · Скрытое снаряжение"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_covert2
	id = "cp13_covert2"
	display_name = "Скрытое снаряжение Т2"
	description = "Разведка и маскировка · Скрытое снаряжение Т2"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_check
	id = "cp13_check"
	display_name = "Идентификация и защита"
	description = "Защита информации · Идентификация и защита"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_records
	id = "cp13_records"
	display_name = "Контроль связи"
	description = "Защита информации · Контроль связи"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_intel
	id = "cp13_intel"
	display_name = "Перехват и наблюдение"
	description = "Защита информации · Перехват и наблюдение"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_ice
	id = "cp13_ice"
	display_name = "Сетевые фильтры и личный ЛЁД"
	description = "Защита информации · Сетевые фильтры и личный ЛЁД"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_counter
	id = "cp13_counter"
	display_name = "Контрнаблюдение"
	description = "Тепловизор и машинное зрение"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_mask
	id = "cp13_mask"
	display_name = "Подмена идентичности"
	description = "Проектор «Хамелеон» и обшивка «Инфильтратор»"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_ammunition
	id = "cp13_ammunition"
	display_name = "Специализированные патроны"
	description = "Вооружение · Специализированные патроны"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_res
	id = "cp13_res"
	display_name = "Усиленная механика и резервное питание"
	description = "Энергетика · Усиленная механика и резервное питание"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_road
	id = "cp13_road"
	display_name = "Спорт и бездорожье"
	description = "Машиностроение · Спорт и бездорожье"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_truck
	id = "cp13_truck"
	display_name = "Тяжёлое шасси и бронетехника"
	description = "Машиностроение · Тяжёлое шасси и бронетехника"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_rally
	id = "cp13_rally"
	display_name = "Наземные приводы Т3"
	description = "Машиностроение · Наземные приводы Т3"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_grav
	id = "cp13_grav"
	display_name = "Гравитационные платформы"
	description = "Гравиприводы и векторные сопла Т3"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_belt
	id = "cp13_belt"
	display_name = "Склады и сортировка"
	description = "Логистика и добыча · Склады и сортировка"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_movers
	id = "cp13_movers"
	display_name = "Грузовые системы"
	description = "Логистика и добыча · Грузовые системы"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_alloy
	id = "cp13_alloy"
	display_name = "Армирование и ламинаты"
	description = "Материаловедение · Армирование и ламинаты"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_shell
	id = "cp13_shell"
	display_name = "Силовые щиты"
	description = "Усиленный энергощит и силовое поле"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_edit
	id = "cp13_edit"
	display_name = "Изменение признаков"
	description = "Генетика · Изменение признаков"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_morph
	id = "cp13_morph"
	display_name = "Смена фенотипа"
	description = "Сыворотка и генетический инъектор"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_lab
	id = "cp13_lab"
	display_name = "Лабораторная посуда"
	description = "Фармацевтика · Лабораторная посуда"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_doses
	id = "cp13_doses"
	display_name = "Дозаторы и инъекторы"
	description = "Фармацевтика · Дозаторы и инъекторы"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_kits
	id = "cp13_kits"
	display_name = "Средства доставки препаратов"
	description = "Фармацевтика · Средства доставки препаратов"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_pharm
	id = "cp13_pharm"
	display_name = "Экстренная фармацевтика"
	description = "Стимуляторы, аптечки и дротикомёт"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)

/datum/techweb_node/cp13_netparts
	id = "cp13_netparts"
	display_name = "Расширение памяти и шины"
	description = "Сеть · Расширение памяти и шины"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_cyber
	id = "cp13_cyber"
	display_name = "Терминалы и компиляция"
	description = "Сеть · Терминалы и компиляция"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_loot
	id = "cp13_loot"
	display_name = "Извлечение сетевых грузов"
	description = "Сеть · Извлечение сетевых грузов"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_ice2
	id = "cp13_ice2"
	display_name = "Защита нейроинтерфейса"
	description = "Защита информации · Защита нейроинтерфейса"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_reflex
	id = "cp13_reflex"
	display_name = "Мониторинг и настройка навыков"
	description = "Нейротехнологии · Мониторинг и настройка навыков"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_reflex2
	id = "cp13_reflex2"
	display_name = "Боевые ОС и ускорители"
	description = "Нейротехнологии · Боевые ОС и ускорители"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)

/datum/techweb_node/cp13_reflex3
	id = "cp13_reflex3"
	display_name = "Боевые ОС второго поколения"
	description = "Нейротехнологии · Боевые ОС второго поколения"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_guard
	id = "cp13_guard"
	display_name = "Контроль помещений"
	description = "Защита информации · Контроль помещений"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

/datum/techweb_node/cp13_signals
	id = "cp13_signals"
	display_name = "Контроль сознания"
	description = "Защита информации · Контроль сознания"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)

/datum/techweb_node/cp13_peak
	id = "cp13_peak"
	display_name = "Предельные рефлексы"
	description = "Сандевистан, Берсерк, Eagle и Керезников третьего поколения"
	hidden = TRUE
	show_on_wiki = FALSE
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_4_POINTS)
