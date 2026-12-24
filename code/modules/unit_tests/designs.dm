/datum/unit_test/designs

/datum/unit_test/designs/Run()
//Can't use allocate because of bug with certain datums
	var/datum/design/default_design = new /datum/design()

	for(var/path in subtypesof(/datum/design) - typesof(/datum/design/surgery)) //We are checking surgery design separatly later since they work differently
		var/datum/design/current_design = new path //Create an instance of each design
		if (current_design.id == DESIGN_ID_IGNORE) //Don't check designs with ignore ID
			continue
		if (isnull(current_design.name) || current_design.name == default_design.name) //Designs with ID must have non default/null Name
			TEST_FAIL("Design [current_design.type] has default or null name var but has an ID")
		if ((!isnull(current_design.materials) && LAZYLEN(current_design.materials)) || (!isnull(current_design.reagents_list) && LAZYLEN(current_design.reagents_list))) //Design requires materials
			if ((isnull(current_design.build_path) || current_design.build_path == default_design.build_path) && (isnull(current_design.make_reagent) || current_design.make_reagent == default_design.make_reagent)) //Check if design gives any output
				TEST_FAIL("Design [current_design.type] requires materials but does not have either build_path or make_reagent set")
		else if (!isnull(current_design.build_path) || !isnull(current_design.build_path)) // //Design requires no materials but creates stuff
			TEST_FAIL("Design [current_design.type] requires NO materials but has build_path or make_reagent set")
		if (length(current_design.reagents_list) && !(current_design.build_type & LIMBGROWER))
			TEST_FAIL("Design [current_design.type] requires reagents but isn't a limb grower design. Reagent costs are only supported by limb grower designs")

	for(var/datum/design/surgery/path as anything in subtypesof(/datum/design/surgery))
		if (path::id == DESIGN_ID_IGNORE)
			TEST_FAIL("Surgery Design [path] has no ID set")
		if (isnull(path::surgery))
			TEST_FAIL("Surgery Design [path] has null surgery var")
			continue
		if (isnull(path::name) && isnull(path::surgery::rnd_name) && isnull(path::surgery::name))
			TEST_FAIL("Surgery Design [path] has no name set or inferable from surgery type")
		if (isnull(path::desc) && isnull(path::surgery::rnd_desc) && isnull(path::surgery::desc))
			TEST_FAIL("Surgery Design [path] has no desc set or inferable from surgery type")

/datum/unit_test/design_source

/datum/unit_test/design_source/Run()
	var/list/all_designs = list()

	for (var/datum/design/design as anything in subtypesof(/datum/design))
		design = new design()
		if (design.id == DESIGN_ID_IGNORE)
			continue
		if (design.id in all_designs)
			TEST_FAIL("Design [design.type] shares an ID \"[design.id]\" with another design")
			continue
		if (cp13_slime_farm_only(design.build_path))
			TEST_ASSERT(!SSresearch.techweb_designs[design.id] && !length(SSresearch.item_to_design[design.build_path]), "Farm-only product [design.build_path] was registered for research.")
			continue
		all_designs[design.id] = design.type

	// A recipe may be shared by multiple nodes. Keep the ID registry intact when marking it sourced.
	var/list/unsourced = all_designs.Copy()
	// Deleting a temporary node unregisters its live counterpart by ID. Inspect
	// the running web directly so subsequent research tests retain their nodes.
	for (var/node_id in SSresearch.techweb_nodes)
		var/datum/techweb_node/node = SSresearch.techweb_nodes[node_id]
		var/list/seen = list()
		for (var/design_id in node.design_ids)
			if (!all_designs[design_id])
				TEST_FAIL("Techweb node [node.display_name] ([node.id]) has a design_id \"[design_id]\" which doesn't correspond to any existing design!")
				continue
			if (seen[design_id])
				TEST_FAIL("Techweb node [node.id] lists design [design_id] more than once!")
			seen[design_id] = TRUE
			unsourced -= design_id

	// CP13 assigns recipes independently of the station's node.design_ids. Check all
	// four profiles even when this test runs on a map without the corporate web.
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	var/list/companies = list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_MEDICAL)
	var/list/available_nodes = list()
	for (var/key in tree.tiers)
		if (!SSresearch.techweb_nodes[key])
			TEST_FAIL("Corporate catalog references missing node [key]!")
			continue
		for (var/company_id in companies)
			if (tree.available_to(company_id, key))
				available_nodes[key] = TRUE
				break
		if (!available_nodes[key])
			TEST_FAIL("No corporation can research node [key]!")
	for (var/design_id in tree.by_design)
		var/key = tree.by_design[design_id]
		var/datum/design/design = SSresearch.techweb_designs[design_id]
		if (!design || design.type != all_designs[design_id] || !available_nodes[key] || !(design_id in tree.recipes[key]))
			TEST_FAIL("Corporate node [key] has an invalid recipe [design_id]!")
			continue
		if (cyberpunk_reorganized_corporations() && design.get_cyberpunk_required_technology_id() != key)
			TEST_FAIL("Corporate recipe [design_id] does not unlock at node [key]!")
			continue
		unsourced -= design_id

	// Designs can also be disk-exclusive
	for (var/obj/item/disk/design_disk/design_disk as anything in subtypesof(/obj/item/disk/design_disk))
		design_disk = new design_disk()
		for (var/datum/design/design as anything in design_disk.blueprints)
			unsourced -= design.id
		qdel(design_disk)

	for (var/obj/item/disk/surgery/design_disk as anything in subtypesof(/obj/item/disk/surgery))
		design_disk = new design_disk()
		for (var/surgery_type in design_disk.surgeries)
			for (var/design_id in unsourced)
				var/datum/design/surgery/design = all_designs[design_id]
				if (ispath(design, /datum/design/surgery) && design::surgery == surgery_type)
					unsourced -= design::id
		qdel(design_disk)

	// Or machine-exclusive
	for (var/datum/techweb/autounlocking/techweb as anything in subtypesof(/datum/techweb/autounlocking))
		techweb = new techweb()
		for (var/design_id in techweb.researched_designs + techweb.hacked_designs)
			var/datum/design/design = SSresearch.techweb_design_by_id(design_id)
			// If we have a design thats supposed to be printable from a protolathe and an autolathe, but only autolathes can print it
			// then we still should error because then we either have a missing design_id or redundant build flags
			if (!(design.build_type & (~techweb.allowed_buildtypes)))
				unsourced -= design_id
		qdel(techweb)

	for (var/missing_id in unsourced)
		TEST_FAIL("Design [all_designs[missing_id]] has an ID \"[missing_id]\" which is not in any of the techweb nodes or tech disks, or it is possibly misconfigured!")
