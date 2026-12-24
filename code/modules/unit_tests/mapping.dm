/// Conveys all log_mapping messages as unit test failures, as they all indicate mapping problems.
/datum/unit_test/maptest_log_mapping
	test_flags = UNIT_TEST_MAP_TEST
	// Happen before all other tests, to make sure we only capture normal mapping logs.
	priority = TEST_PRE

/datum/unit_test/maptest_log_mapping/Run()
	var/static/regex/test_areacoord_regex = regex(@"\(-?\d+,-?\d+,(-?\d+)\)")

	for(var/log_entry in GLOB.unit_test_mapping_logs)
		// Only fail if AREACOORD was conveyed, and it's a station or mining z-level.
		// This is due to mapping errors don't have coords being impossible to diagnose as a unit test,
		// and various ruins frequently intentionally doing non-standard things.
		if(!test_areacoord_regex.Find(log_entry))
			continue
		var/z = text2num(test_areacoord_regex.group[1])
		if(!is_station_level(z) && !is_mining_level(z))
			continue

		TEST_FAIL(log_entry)

/// Minor Mapping skips initialization during map tests. Compare its indexes with the actual station floors.
/datum/unit_test/maptest_minor_mapping
	test_flags = UNIT_TEST_MAP_TEST
	priority = TEST_PRE

/datum/unit_test/maptest_minor_mapping/Run()
	var/list/hidden_floors = list()
	var/list/wired_plating = list()
	for(var/station_z in SSmapping.levels_by_trait(ZTRAIT_STATION))
		if(!is_station_level(station_z))
			continue
		// Bound the reference scan even on maps with large, mostly empty levels.
		for(var/y_start = 1; y_start <= world.maxy; y_start += 16)
			CHECK_TICK
			for(var/turf/open/floor/tile in block(1, y_start, station_z, world.maxx, min(y_start + 15, world.maxy), station_z))
				if(tile.underfloor_accessibility == UNDERFLOOR_HIDDEN)
					hidden_floors[tile] = TRUE
				if(!isplatingturf(tile) || tile.is_blocked_turf())
					continue
				var/obj/structure/cable/wire = locate() in tile
				if(wire && !istype(wire, /obj/structure/cable/multilayer/multiz))
					wired_plating[tile] = TRUE

	var/list/suitable = find_satchel_suitable_turfs()
	var/list/exposed = find_exposed_wires()
	TEST_ASSERT_EQUAL(length(suitable), length(hidden_floors), "Incorrect number of underfloor hiding places.")
	TEST_ASSERT_EQUAL(length(exposed), length(wired_plating), "Incorrect number of exposed cable tiles.")
	for(var/turf/tile as anything in suitable)
		CHECK_TICK
		TEST_ASSERT(hidden_floors[tile], "Invalid or duplicate hiding place at [AREACOORD(tile)].")
		hidden_floors[tile] = FALSE
	for(var/turf/tile as anything in exposed)
		CHECK_TICK
		TEST_ASSERT(wired_plating[tile], "Invalid or duplicate exposed cable at [AREACOORD(tile)].")
		wired_plating[tile] = FALSE
