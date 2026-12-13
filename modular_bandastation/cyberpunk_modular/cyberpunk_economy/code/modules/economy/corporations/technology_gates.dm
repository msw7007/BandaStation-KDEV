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
			return "plasma_control"
		if("ryaznov_robotics")
			return "robotics"
		if("ryaznov_blueprints")
			return "parts_adv"
		if("starlight_market")
			return "office_equip"
		if("starlight_delivery")
			return "material_proc"
		if("starlight_vehicle")
			return "shuttle_eng"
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

/proc/cyberpunk_is_syndicate_research(technology_id)
	return technology_id == TECHWEB_NODE_SYNDICATE_BASIC || technology_id == TECHWEB_NODE_UNREGULATED_BLUESPACE

/// Accept the ID of an existing recipe or its exact output type.
/proc/get_cyberpunk_syndicate_research(design_or_item_type)
	var/static/list/syndicate_research
	if(isnull(syndicate_research))
		if(!SSresearch?.initialized)
			return null
		syndicate_research = list()
		for(var/node_id in list(TECHWEB_NODE_SYNDICATE_BASIC, TECHWEB_NODE_UNREGULATED_BLUESPACE))
			var/datum/techweb_node/node = SSresearch.techweb_nodes[node_id]
			for(var/design_id in node?.design_ids)
				var/datum/design/design = SSresearch.techweb_designs[design_id]
				if(!design)
					continue
				syndicate_research[design_id] = node_id
				if(ispath(design.build_path, /obj/item))
					syndicate_research[design.build_path] = node_id
	return syndicate_research[design_or_item_type]

/datum/cyberpunk_corporation/proc/get_profile_research_cost(datum/techweb_node/node)
	var/initial_cost = get_cyberpunk_techweb_node_cost(node)
	if(is_small_corporation() && cyberpunk_is_syndicate_research(node.id))
		return initial_cost * 5
	return initial_cost

/datum/cyberpunk_corporation/proc/profile_allows_node(datum/techweb_node/node)
	if(node.cyberpunk_standard)
		return TRUE
	if(cyberpunk_is_syndicate_research(node.id))
		return is_small_corporation() && (node.id == TECHWEB_NODE_SYNDICATE_BASIC || id == CYBERPUNK_CORP_STARLIGHT)
	if(is_conglomerate)
		return !node.hidden
	switch(id)
		if(CYBERPUNK_CORP_MEDICAL)
			return node.id in list(TECHWEB_NODE_MEDBAY_EQUIP, TECHWEB_NODE_MEDBAY_EQUIP_ADV, TECHWEB_NODE_CHEM_SYNTHESIS, TECHWEB_NODE_GENE_ENGINEERING, TECHWEB_NODE_CYBER_IMPLANTS, TECHWEB_NODE_CYBER_ORGANS)
		if(CYBERPUNK_CORP_RYAZNOV)
			return (node.id == TECHWEB_NODE_ENERGY_MANIPULATION || get_cyberpunk_techweb_node_corporation_id(node) == id) && !node.hidden
		if(CYBERPUNK_CORP_STARLIGHT)
			return node.id in list(TECHWEB_NODE_SHUTTLE_ENG, TECHWEB_NODE_MATERIAL_PROC, TECHWEB_NODE_BLUESPACE_THEORY, TECHWEB_NODE_APPLIED_BLUESPACE, TECHWEB_NODE_OFFICE_EQUIP, TECHWEB_NODE_TELECOMS, "starlight_kinetic_reactor", "starlight_energy_portal")
		if(CYBERPUNK_CORP_HO_SHI)
			return node.id in list(TECHWEB_NODE_CYBER_IMPLANTS, TECHWEB_NODE_AUGMENTATION, TECHWEB_NODE_CYBERNETICS, TECHWEB_NODE_CYBER_ORGANS, TECHWEB_NODE_CYBER_ORGANS_ADV, TECHWEB_NODE_CYBER_ORGANS_UPGRADED)
		if(CYBERPUNK_CORP_BLACKROCK)
			return node.id in list(TECHWEB_NODE_TELECOMS, TECHWEB_NODE_CYBER_IMPLANTS, TECHWEB_NODE_APPLIED_BLUESPACE)
	return FALSE

/datum/cyberpunk_corporation/proc/profile_allows_special_design(datum/design/design, technology_id)
	if(!cyberpunk_is_syndicate_research(technology_id))
		return TRUE
	if(!is_small_corporation() || !has_technology(TECHWEB_NODE_SYNDICATE_BASIC))
		return FALSE
	if(technology_id == TECHWEB_NODE_UNREGULATED_BLUESPACE)
		return id == CYBERPUNK_CORP_STARLIGHT && design.id == "desynchronizer"
	switch(id)
		if(CYBERPUNK_CORP_MEDICAL)
			return design.id == "rapidsyringe"
		if(CYBERPUNK_CORP_RYAZNOV)
			return design.id in list("borg_syndicate_module", "mag_autorifle", "mag_autorifle_ap", "mag_autorifle_ic")
		if(CYBERPUNK_CORP_STARLIGHT)
			return design.id == "super_pointy_tape"
		if(CYBERPUNK_CORP_HO_SHI)
			return design.id == "suppressor"
		if(CYBERPUNK_CORP_BLACKROCK)
			return design.id in list("advanced_camera", "ai_cam_upgrade")
	return FALSE

/datum/cyberpunk_corporation/proc/can_view_technology_node(datum/techweb_node/node)
	if(!node)
		return FALSE
	if(reorganized)
		return profile_allows_node(node)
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
		return has_technology(technology_id) && profile_allows_special_design(design, technology_id)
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
		// An explicit corporate design may use another corporation's standard node as a gate.
		if(!corporation.has_technology(technology_id))
			continue
		researched_nodes[technology_id] = TRUE
		hidden_nodes -= technology_id
		for(var/datum/design/design as anything in designs_by_technology[technology_id])
			if(corporation.reorganized && !corporation.profile_allows_special_design(design, technology_id))
				continue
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

/datum/design/proc/get_cyberpunk_required_technology_id()
	if(cyberpunk_reorganized_corporations())
		var/syndicate_research = get_cyberpunk_syndicate_research(id)
		if(syndicate_research)
			return syndicate_research
		// Modules use regular NT research even in a company that has Syndicate blueprints.
		switch(id)
			if("starlight_medfoam_injector_t3", "starlight_trauma_mesh_t3")
				return TECHWEB_NODE_MEDBAY_EQUIP_ADV
			if("starlight_armor_plate_t3", "starlight_blast_padding_t3", "starlight_deflection_laminate_t3")
				return TECHWEB_NODE_ENERGY_MANIPULATION
			if("starlight_lightweight_frame_t3", "starlight_mobility_servo_t3")
				return TECHWEB_NODE_APPLIED_BLUESPACE
			if("starlight_speed_trigger_t3", "starlight_reflex_sight_t3")
				return TECHWEB_NODE_CYBER_ORGANS_UPGRADED
			if("starlight_sensor_bus_t3", "starlight_grounding_bus_t3")
				return TECHWEB_NODE_TELECOMS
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
	var/datum/techweb_node/node = SSresearch.techweb_nodes[technology_id]
	return node?.display_name || technology_id

/datum/design/proc/can_build_cyberpunk_corporate_technology(obj/machinery/rnd/production/fabricator, mob/user = null, silent = FALSE)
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
				return TECHWEB_NODE_GENE_ENGINEERING
			if("stealth")
				return TECHWEB_NODE_CYBER_IMPLANTS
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
