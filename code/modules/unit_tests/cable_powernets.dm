/datum/unit_test/cyberpunk_automatic_cabling/Run()
	var/turf/tile = run_loc_floor_bottom_left
	var/original_type = tile.type
	tile.ChangeTurf(/turf/open/floor/plating)
	var/mob/living/carbon/human/consistent/user = allocate(__IMPLIED_TYPE__, tile)
	var/obj/item/rwd/loaded/device = allocate(__IMPLIED_TYPE__, tile)
	device.active = TRUE
	var/stock = device.current_amount
	device.on_move(user)
	var/obj/structure/cable/placed = locate() in tile
	var/after_placement = device.current_amount
	device.on_move(user)
	var/after_repeat = device.current_amount
	var/placed_cable = !isnull(placed)
	qdel(placed)
	tile.ChangeTurf(original_type)
	TEST_ASSERT(placed_cable, "The RWD did not lay cable during the movement signal")
	TEST_ASSERT_EQUAL(after_placement, stock - 1, "The RWD should consume one piece of cable")
	TEST_ASSERT_EQUAL(after_repeat, after_placement, "A duplicate layer consumed extra cable")

///Checking all powernets to see if they are properly connected and powered.
/datum/unit_test/cable_powernets
	test_flags = UNIT_TEST_MAP_TEST

/datum/unit_test/cable_powernets/Run()
	for(var/datum/powernet/powernets as anything in SSmachines.powernets)

		//nodes (machines, which includes APCs and SMES)
		if(!length(powernets.nodes))
			TEST_ASSERT(length(powernets.cables), "[powernets] found with no nodes OR cables connected, something has gone horribly wrong.")

			var/obj/structure/cable/found_cable = powernets.cables[1]
			//Check if they're a station area
			var/area/cable_area = get_area(found_cable)
			if(!(cable_area.type in GLOB.the_station_areas) || !cable_area.requires_power)
				continue
			TEST_FAIL("[powernets] found with no nodes connected ([found_cable.x], [found_cable.y], [found_cable.z])).")

		//cables
		if(!length(powernets.cables))
			TEST_ASSERT(length(powernets.nodes), "[powernets] found with no cables OR nodes connected, something has gone horribly wrong.")

			var/obj/machinery/power/found_machine = powernets.nodes[1]
			//Check if they're a station area
			var/area/machine_area = get_area(found_machine)
			if(!(machine_area.type in GLOB.the_station_areas) || !machine_area.requires_power)
				continue
			TEST_FAIL("[powernets] found with no cables connected ([found_machine.x], [found_machine.y], [found_machine.z]).")

		if(!powernets.avail && !(locate(/obj/machinery/power/terminal) in powernets.nodes)) //No power roundstart, so check for an SMES connection (Solars, Turbine).
			var/obj/structure/cable/random_cable = powernets.cables[1]
			//Check if they're a station area
			var/area/cable_area = get_area(random_cable)
			if(!(cable_area.type in GLOB.the_station_areas) || !cable_area.requires_power)
				continue
			TEST_FAIL("[powernets] found with no power roundstart, connected to a cable at ([random_cable.x], [random_cable.y], [random_cable.z]).")
