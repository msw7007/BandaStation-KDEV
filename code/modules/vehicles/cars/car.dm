/obj/vehicle/sealed/car
	layer = ABOVE_MOB_LAYER
	move_resist = MOVE_FORCE_VERY_STRONG

	///Bitflags for special behavior such as kidnapping
	var/car_traits = NONE
	///Sound file(s) to play when we drive around
	var/engine_sound = 'sound/vehicles/carrev.ogg'
	///Set this to the length of the engine sound.
	var/engine_sound_length = 2 SECONDS
	///Time it takes to break out of the car.
	var/escape_time = 6 SECONDS
	/// How long it takes to move, cars don't use the riding component similar to mechs so we handle it ourselves
	var/vehicle_move_delay = 1
	/// What sound to play if someone was forced in.
	var/forced_enter_sound
	/// How long it takes to rev (vrrm vrrm!)
	COOLDOWN_DECLARE(enginesound_cooldown)

/obj/vehicle/sealed/car/generate_actions()
	. = ..()
	if(!isnull(key_type))
		initialize_controller_action_type(/datum/action/vehicle/sealed/remove_key, VEHICLE_CONTROL_DRIVE)
	if(car_traits & CAN_KIDNAP)
		initialize_controller_action_type(/datum/action/vehicle/sealed/dump_kidnapped_mobs, VEHICLE_CONTROL_DRIVE)

/obj/vehicle/sealed/car/mouse_drop_receive(atom/dropping, mob/user, params)
	if(!isliving(user) || (HAS_TRAIT(user, TRAIT_HANDS_BLOCKED) && !is_driver(user)))
		return
	if((car_traits & CAN_KIDNAP) && isliving(dropping) && user != dropping)
		var/mob/living/kidnapped = dropping
		kidnapped.visible_message(span_warning("[user] starts forcing [kidnapped] into [src]!"))
		mob_try_forced_enter(user, kidnapped)
	return ..()

/obj/vehicle/sealed/car/mob_try_exit(mob/future_pedestrian, mob/user, silent = FALSE)
	if(future_pedestrian != user || !(LAZYACCESS(occupants, future_pedestrian) & VEHICLE_CONTROL_KIDNAPPED))
		mob_exit(future_pedestrian, silent)
		return TRUE
	if (escape_time > 0)
		to_chat(user, span_notice("You push against the back of \the [src]'s trunk to try and get out."))
		if(!do_after(user, escape_time, target = src))
			return FALSE
	to_chat(user,span_danger("[user] gets out of [src]."))
	mob_exit(future_pedestrian, silent)
	return TRUE

/obj/vehicle/sealed/car/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(!(car_traits & CAN_KIDNAP))
		return
	to_chat(user, span_notice("You start opening [src]'s trunk."))
	if(!do_after(user, 30))
		return
	if(return_amount_of_controllers_with_flag(VEHICLE_CONTROL_KIDNAPPED))
		to_chat(user, span_notice("The people stuck in [src]'s trunk all come tumbling out."))
		dump_specific_mobs(VEHICLE_CONTROL_KIDNAPPED)
		return
	to_chat(user, span_notice("It seems [src]'s trunk was empty."))

///attempts to force a mob into the car
/obj/vehicle/sealed/car/proc/mob_try_forced_enter(mob/forcer, mob/kidnapped, silent = FALSE)
	if(occupant_amount() >= max_occupants)
		return FALSE
	var/atom/old_loc = loc
	var/enter_delay = get_enter_delay(kidnapped)
	if(enter_delay == 0 || do_after(forcer, enter_delay, kidnapped, extra_checks=CALLBACK(src, TYPE_PROC_REF(/obj/vehicle/sealed/car, is_car_stationary), old_loc)))
		mob_forced_enter(kidnapped, silent)
		return TRUE
	return FALSE

///Callback proc to check for
/obj/vehicle/sealed/car/proc/is_car_stationary(atom/old_loc)
	return (old_loc == loc)

///Proc called when someone is forcefully stuffedd into a car
/obj/vehicle/sealed/car/proc/mob_forced_enter(mob/kidnapped, silent = FALSE)
	if(!silent)
		kidnapped.visible_message(span_warning("[kidnapped] is forced into \the [src]!"))
		if(forced_enter_sound)
			playsound(src, forced_enter_sound, 70, TRUE, MEDIUM_RANGE_SOUND_EXTRARANGE)
	kidnapped.forceMove(src)
	add_occupant(kidnapped, VEHICLE_CONTROL_KIDNAPPED, TRUE)

/obj/vehicle/sealed/car/atom_destruction(damage_flag)
	explosion(src, heavy_impact_range = 1, light_impact_range = 2, flash_range = 3, adminlog = FALSE)
	log_message("[src] exploded due to destruction", LOG_ATTACK)
	return ..()

/obj/vehicle/sealed/car/relaymove(mob/living/user, direction)
	if(is_driver(user) && canmove && (!key_type || istype(inserted_key, key_type)))
		if(!cyberpunk_overmap_try_map_edge(user, direction))
			vehicle_move(direction)
	return TRUE

/obj/vehicle/sealed/car/vehicle_move(direction)
	if(!COOLDOWN_FINISHED(src, cooldown_vehicle_move))
		return FALSE
	COOLDOWN_START(src, cooldown_vehicle_move, modified_move_delay(vehicle_move_delay)) // BANDASTATION EDIT - Vehicle speed

	if(COOLDOWN_FINISHED(src, enginesound_cooldown))
		COOLDOWN_START(src, enginesound_cooldown, engine_sound_length)
		playsound(get_turf(src), engine_sound, 100, TRUE)

	if(trailer)
		var/dir_to_move = get_dir(trailer.loc, loc)
		var/did_move = try_step_multiz(direction)
		if(did_move)
			step(trailer, dir_to_move)
		return did_move
	after_move(direction)
	return try_step_multiz(direction)

/datum/cyberpunk_vehicle_part
	/// Only the tariff and the business binding travel with the hardware.
	var/list/taxi_settings
	var/source_item_type
	var/variant = "standard"
	var/name = "vehicle part"
	var/category = "part"
	var/manufacturer = "Starlight"
	var/tier = 1
	var/max_health = 100
	var/health = 100
	var/effect_desc = "Provides baseline vehicle function."
	var/speed_multiplier = 1
	var/acceleration_multiplier = 1
	var/maneuver_multiplier = 1
	var/traction_multiplier = 1
	var/grip_switch_multiplier = 1
	var/brake_multiplier = 1
	var/fuel_multiplier = 1
	var/resource_type = "energy"
	var/max_fuel_multiplier = 1
	var/passenger_capacity = 0
	var/mechanism_capacity = 0
	var/running_gear_slots = 4
	var/floor_grip = 1
	var/rough_grip = 0.75
	var/bad_grip = 0.45
	var/space_grip = 0.1

/datum/cyberpunk_vehicle_part/New(part_name, part_category, part_health = 100, part_effect = null)
	. = ..()
	if(part_name)
		name = part_name
	if(part_category)
		category = part_category
	max_health = part_health
	health = max_health
	if(part_effect)
		effect_desc = part_effect

/datum/cyberpunk_vehicle_part/proc/health_fraction()
	return clamp(health / max(max_health, 1), 0, 1)

/datum/cyberpunk_vehicle_part/proc/take_damage(amount)
	health = clamp(health - amount, 0, max_health)

/datum/cyberpunk_vehicle_part/proc/repair(amount)
	var/old_health = health
	health = clamp(health + amount, 0, max_health)
	return health - old_health

/datum/cyberpunk_vehicle_part/proc/get_vehicle_part_ui_data()
	return list(
		"name" = name,
		"category" = category,
		"manufacturer" = manufacturer,
		"tier" = tier,
		"health" = round(health, 0.1),
		"maxHealth" = max_health,
		"integrity" = health_fraction(),
		"effect" = effect_desc,
		"speedMultiplier" = speed_multiplier,
		"accelerationMultiplier" = acceleration_multiplier,
		"maneuverMultiplier" = maneuver_multiplier,
		"tractionMultiplier" = traction_multiplier,
		"gripSwitchMultiplier" = grip_switch_multiplier,
		"brakeMultiplier" = brake_multiplier,
		"fuelMultiplier" = fuel_multiplier,
		"maxFuelMultiplier" = max_fuel_multiplier,
		"resourceType" = resource_type,
		"passengerCapacity" = passenger_capacity,
		"mechanismCapacity" = mechanism_capacity,
		"runningGearSlots" = running_gear_slots,
	)

/datum/cyberpunk_vehicle_part/proc/cyberpunk_to_persistent_record()
	return list(
		"name" = name,
		"category" = category,
		"manufacturer" = manufacturer,
		"tier" = tier,
		"source_item_type" = source_item_type ? "[source_item_type]" : null,
		"taxi" = taxi_settings?.Copy(),
		"variant" = variant,
		"max_health" = max_health,
		"health" = health,
		"effect_desc" = effect_desc,
		"speed_multiplier" = speed_multiplier,
		"acceleration_multiplier" = acceleration_multiplier,
		"maneuver_multiplier" = maneuver_multiplier,
		"traction_multiplier" = traction_multiplier,
		"grip_switch_multiplier" = grip_switch_multiplier,
		"brake_multiplier" = brake_multiplier,
		"fuel_multiplier" = fuel_multiplier,
		"resource_type" = resource_type,
		"max_fuel_multiplier" = max_fuel_multiplier,
		"passenger_capacity" = passenger_capacity,
		"mechanism_capacity" = mechanism_capacity,
		"running_gear_slots" = running_gear_slots,
		"floor_grip" = floor_grip,
		"rough_grip" = rough_grip,
		"bad_grip" = bad_grip,
		"space_grip" = space_grip,
	)

/proc/cyberpunk_vehicle_part_from_persistent_record(list/record)
	if(!islist(record))
		return null
	var/datum/cyberpunk_vehicle_part/part = new(
		copytext_char("[record["name"] || "vehicle part"]", 1, MAX_NAME_LEN),
		copytext_char("[record["category"] || "part"]", 1, MAX_NAME_LEN),
		max(1, isnum(record["max_health"]) ? record["max_health"] : 100),
		copytext_char("[record["effect_desc"] || "Provides baseline vehicle function."]", 1, 512),
	)
	var/source_item_type = istext(record["source_item_type"]) ? text2path(record["source_item_type"]) : null
	if(ispath(source_item_type, /obj/item/cyberpunk_vehicle_part))
		part.source_item_type = source_item_type
	var/list/saved_taxi_settings = record["taxi"]
	if(part.category == "taximeter" && islist(saved_taxi_settings))
		part.taxi_settings = saved_taxi_settings.Copy()
	if(record["variant"] in list("standard", "performance", "reinforced", "economy"))
		part.variant = record["variant"]
	part.manufacturer = copytext_char("[record["manufacturer"] || "Starlight"]", 1, MAX_NAME_LEN)
	part.tier = clamp(isnum(record["tier"]) ? record["tier"] : 1, 1, 10)
	part.health = clamp(isnum(record["health"]) ? record["health"] : part.max_health, 0, part.max_health)
	part.speed_multiplier = max(0, isnum(record["speed_multiplier"]) ? record["speed_multiplier"] : 1)
	part.acceleration_multiplier = max(0, isnum(record["acceleration_multiplier"]) ? record["acceleration_multiplier"] : 1)
	part.maneuver_multiplier = max(0, isnum(record["maneuver_multiplier"]) ? record["maneuver_multiplier"] : 1)
	part.traction_multiplier = max(0, isnum(record["traction_multiplier"]) ? record["traction_multiplier"] : 1)
	part.grip_switch_multiplier = max(0, isnum(record["grip_switch_multiplier"]) ? record["grip_switch_multiplier"] : 1)
	part.brake_multiplier = max(0, isnum(record["brake_multiplier"]) ? record["brake_multiplier"] : 1)
	part.fuel_multiplier = max(0, isnum(record["fuel_multiplier"]) ? record["fuel_multiplier"] : 1)
	part.resource_type = copytext_char("[record["resource_type"] || "energy"]", 1, MAX_NAME_LEN)
	part.max_fuel_multiplier = max(0, isnum(record["max_fuel_multiplier"]) ? record["max_fuel_multiplier"] : 1)
	part.passenger_capacity = max(0, isnum(record["passenger_capacity"]) ? record["passenger_capacity"] : 0)
	part.mechanism_capacity = max(0, isnum(record["mechanism_capacity"]) ? record["mechanism_capacity"] : 0)
	part.running_gear_slots = max(0, isnum(record["running_gear_slots"]) ? record["running_gear_slots"] : 0)
	part.floor_grip = max(0, isnum(record["floor_grip"]) ? record["floor_grip"] : 1)
	part.rough_grip = max(0, isnum(record["rough_grip"]) ? record["rough_grip"] : 0.75)
	part.bad_grip = max(0, isnum(record["bad_grip"]) ? record["bad_grip"] : 0.45)
	part.space_grip = max(0, isnum(record["space_grip"]) ? record["space_grip"] : 0.1)
	return part

/// Keep the installed specification on the physical part, including wear and applied tuning.
/datum/cyberpunk_vehicle_part/proc/recover_vehicle_part(atom/location)
	var/item_type = source_item_type
	if(!item_type)
		switch(category)
			if("hull")
				item_type = /obj/item/cyberpunk_vehicle_part/hull
			if("drivetrain")
				item_type = /obj/item/cyberpunk_vehicle_part/drivetrain
			if("engine")
				item_type = /obj/item/cyberpunk_vehicle_part/engine
			else
				item_type = /obj/item/cyberpunk_vehicle_part
	var/obj/item/cyberpunk_vehicle_part/item = new item_type(location)
	item.name = name
	item.desc = effect_desc
	item.part_category = category
	item.manufacturer = manufacturer
	item.part_tier = tier
	item.part_variant = variant
	item.recovered_part_record = cyberpunk_to_persistent_record()
	return item

/obj/item/cyberpunk_vehicle_part
	name = "Starlight vehicle part"
	desc = "A standardized Starlight vehicle component."
	icon = 'icons/obj/tools.dmi'
	icon_state = "rtd"
	w_class = WEIGHT_CLASS_BULKY
	var/part_name = "Starlight vehicle part"
	var/part_category = "part"
	var/part_health = 100
	var/part_effect = "Provides baseline vehicle function."
	var/speed_multiplier = 1
	var/acceleration_multiplier = 1
	var/maneuver_multiplier = 1
	var/traction_multiplier = 1
	var/grip_switch_multiplier = 1
	var/brake_multiplier = 1
	var/fuel_multiplier = 1
	var/resource_type = "energy"
	var/max_fuel_multiplier = 1
	var/passenger_capacity = 0
	var/mechanism_capacity = 0
	var/running_gear_slots = 4
	var/floor_grip = 1
	var/rough_grip = 0.75
	var/bad_grip = 0.45
	var/space_grip = 0.1
	var/manufacturer = "Starlight"
	var/part_variant = "standard"
	var/part_tier = 1
	var/list/recovered_part_record

/obj/item/cyberpunk_vehicle_part/proc/get_part_variant_name()
	switch(part_variant)
		if("performance")
			return "Performance"
		if("reinforced")
			return "Reinforced"
		if("economy")
			return "Economy"
	return "Standard"

/obj/item/cyberpunk_vehicle_part/proc/cycle_part_variant(mob/user)
	if(recovered_part_record && !recovered_part_record["source_item_type"])
		to_chat(user, span_notice("У снятой детали сохранилась только текущая настройка."))
		return
	switch(part_variant)
		if("standard")
			part_variant = "performance"
		if("performance")
			part_variant = "reinforced"
		if("reinforced")
			part_variant = "economy"
		else
			part_variant = "standard"
	to_chat(user, span_notice("[src] variant set to [get_part_variant_name()]."))

/obj/item/cyberpunk_vehicle_part/attack_self(mob/user, modifiers)
	cycle_part_variant(user)
	return TRUE

/obj/item/cyberpunk_vehicle_part/examine(mob/user)
	. = ..()
	. += span_notice("Tier: T[part_tier].")
	if(recovered_part_record)
		. += span_notice("Condition: [round(recovered_part_record["health"], 0.1)]/[recovered_part_record["max_health"]].")
	if(!recovered_part_record || recovered_part_record["source_item_type"])
		. += span_notice("Variant: [get_part_variant_name()]. Use in hand before installation to cycle Standard, Performance, Reinforced and Economy variants.")

/obj/item/cyberpunk_vehicle_part/proc/build_part_datum()
	if(recovered_part_record && (!recovered_part_record["source_item_type"] || recovered_part_record["variant"] == part_variant))
		return cyberpunk_vehicle_part_from_persistent_record(recovered_part_record)
	var/datum/cyberpunk_vehicle_part/part = new(part_name, part_category, part_health, part_effect)
	part.source_item_type = type
	part.variant = part_variant
	part.manufacturer = manufacturer
	part.tier = part_tier
	part.speed_multiplier = speed_multiplier
	part.acceleration_multiplier = acceleration_multiplier
	part.maneuver_multiplier = maneuver_multiplier
	part.traction_multiplier = traction_multiplier
	part.grip_switch_multiplier = grip_switch_multiplier
	part.brake_multiplier = brake_multiplier
	part.fuel_multiplier = fuel_multiplier
	part.max_fuel_multiplier = max_fuel_multiplier
	part.resource_type = resource_type
	part.passenger_capacity = passenger_capacity
	part.mechanism_capacity = mechanism_capacity
	part.running_gear_slots = running_gear_slots
	part.floor_grip = floor_grip
	part.rough_grip = rough_grip
	part.bad_grip = bad_grip
	part.space_grip = space_grip
	apply_part_tier_to(part)
	apply_part_variant_to(part)
	if(recovered_part_record)
		var/old_health_fraction = recovered_part_record["health"] / max(1, recovered_part_record["max_health"])
		part.health = part.max_health * old_health_fraction
	return part

/obj/item/cyberpunk_vehicle_part/proc/apply_part_tier_to(datum/cyberpunk_vehicle_part/part)
	if(!part || part_tier <= 1)
		return
	var/tier_power = clamp(part_tier, 1, 3)
	var/power_bonus = 1 + (0.15 * (tier_power - 1))
	var/durability_bonus = 1 + (0.2 * (tier_power - 1))
	var/fuel_bonus = max(0.65, 1 - (0.1 * (tier_power - 1)))
	part.name = "[part.name] T[tier_power]"
	part.effect_desc = "[part.effect_desc] Higher-tier construction improves output, durability and efficiency."
	part.max_health = max(1, round(part.max_health * durability_bonus))
	part.health = part.max_health
	part.speed_multiplier *= power_bonus
	part.acceleration_multiplier *= power_bonus
	part.maneuver_multiplier *= power_bonus
	part.traction_multiplier *= power_bonus
	part.grip_switch_multiplier *= power_bonus
	part.brake_multiplier *= power_bonus
	part.max_fuel_multiplier *= power_bonus
	part.fuel_multiplier *= fuel_bonus
	part.floor_grip *= power_bonus
	part.rough_grip *= power_bonus
	part.bad_grip *= power_bonus
	part.space_grip *= power_bonus

/obj/item/cyberpunk_vehicle_part/proc/apply_part_variant_to(datum/cyberpunk_vehicle_part/part)
	if(!part)
		return
	switch(part_variant)
		if("performance")
			part.name = "[part.name] (performance)"
			part.effect_desc = "[part.effect_desc] Tuned for speed and response at the cost of wear and fuel."
			part.max_health = max(1, round(part.max_health * 0.9))
			part.health = min(part.health, part.max_health)
			part.speed_multiplier *= 1.1
			part.acceleration_multiplier *= 1.12
			part.maneuver_multiplier *= 1.08
			part.fuel_multiplier *= 1.12
			part.floor_grip *= 1.03
			part.rough_grip *= 0.96
		if("reinforced")
			part.name = "[part.name] (reinforced)"
			part.effect_desc = "[part.effect_desc] Reinforced for impact tolerance at the cost of speed."
			part.max_health = max(1, round(part.max_health * 1.25))
			part.health = part.max_health
			part.speed_multiplier *= 0.92
			part.acceleration_multiplier *= 0.95
			part.brake_multiplier *= 1.05
			part.fuel_multiplier *= 1.08
			part.traction_multiplier *= 1.04
		if("economy")
			part.name = "[part.name] (economy)"
			part.effect_desc = "[part.effect_desc] Tuned for lower resource use and longer operating range."
			part.max_health = max(1, round(part.max_health * 0.95))
			part.health = min(part.health, part.max_health)
			part.speed_multiplier *= 0.96
			part.acceleration_multiplier *= 0.94
			part.fuel_multiplier *= 0.82
			part.max_fuel_multiplier *= 1.15
			part.grip_switch_multiplier *= 0.96
	apply_category_variant_to(part)

/obj/item/cyberpunk_vehicle_part/proc/apply_category_variant_to(datum/cyberpunk_vehicle_part/part)
	if(!part || part_variant == "standard")
		return
	switch(part.category)
		if("hull")
			apply_hull_variant_to(part)
		if("drivetrain")
			apply_drivetrain_variant_to(part)
		if("engine")
			apply_engine_variant_to(part)

/obj/item/cyberpunk_vehicle_part/proc/apply_hull_variant_to(datum/cyberpunk_vehicle_part/part)
	switch(part_variant)
		if("performance")
			part.effect_desc = "[part.effect_desc] Hull weight is stripped down for a quicker chassis."
			part.speed_multiplier *= 1.04
			part.acceleration_multiplier *= 1.08
			part.brake_multiplier *= 0.96
			part.passenger_capacity = max(1, part.passenger_capacity - 1)
		if("reinforced")
			part.effect_desc = "[part.effect_desc] Hull bracing improves crash tolerance and payload stability."
			part.max_health = max(part.max_health, round(part.max_health * 1.15))
			part.health = part.max_health
			part.speed_multiplier *= 0.96
			part.brake_multiplier *= 1.08
			part.mechanism_capacity += 1
		if("economy")
			part.effect_desc = "[part.effect_desc] Interior volume and service access are prioritized over response."
			part.max_fuel_multiplier *= 1.08
			part.fuel_multiplier *= 0.95
			part.maneuver_multiplier *= 0.96

/obj/item/cyberpunk_vehicle_part/proc/apply_drivetrain_variant_to(datum/cyberpunk_vehicle_part/part)
	var/is_street = findtext(lowertext(part.name), "street")
	var/is_offroad = findtext(lowertext(part.name), "off-road") || findtext(lowertext(part.name), "offroad")
	var/is_tracks = findtext(lowertext(part.name), "track")
	var/is_grav = findtext(lowertext(part.name), "gravitic") || findtext(lowertext(part.name), "grav")
	var/is_flight = findtext(lowertext(part.name), "flight") || findtext(lowertext(part.name), "nozzle")
	switch(part_variant)
		if("performance")
			part.effect_desc = "[part.effect_desc] Drive tuning sharpens the intended terrain profile."
			part.maneuver_multiplier *= 1.08
			if(is_street)
				part.floor_grip *= 1.12
				part.rough_grip *= 0.9
			else if(is_offroad)
				part.rough_grip *= 1.14
				part.floor_grip *= 0.98
			else if(is_tracks)
				part.rough_grip *= 1.08
				part.bad_grip *= 1.08
				part.speed_multiplier *= 0.96
			else if(is_grav)
				part.speed_multiplier *= 1.08
				part.maneuver_multiplier *= 1.08
				part.traction_multiplier *= 0.88
			else if(is_flight)
				part.space_grip *= 1.18
				part.acceleration_multiplier *= 1.08
		if("reinforced")
			part.effect_desc = "[part.effect_desc] Running gear is overbuilt for controlled recovery."
			part.traction_multiplier *= 1.1
			part.brake_multiplier *= 1.08
			part.grip_switch_multiplier *= 1.08
			if(is_grav)
				part.traction_multiplier *= 0.95
			if(is_flight)
				part.space_grip *= 1.1
		if("economy")
			part.effect_desc = "[part.effect_desc] Running gear uses low-loss bearings and conservative servos."
			part.fuel_multiplier *= 0.92
			part.brake_multiplier *= 0.96
			part.grip_switch_multiplier *= 0.94
			if(is_tracks)
				part.speed_multiplier *= 0.98

/obj/item/cyberpunk_vehicle_part/proc/apply_engine_variant_to(datum/cyberpunk_vehicle_part/part)
	switch(part_variant)
		if("performance")
			part.effect_desc = "[part.effect_desc] Engine output curve favors burst acceleration."
			part.acceleration_multiplier *= 1.16
			part.speed_multiplier *= 1.06
			part.fuel_multiplier *= 1.08
			part.max_fuel_multiplier *= 0.96
		if("reinforced")
			part.effect_desc = "[part.effect_desc] Engine block is overbuilt against dirty fuel and impact shock."
			part.max_health = max(part.max_health, round(part.max_health * 1.18))
			part.health = part.max_health
			part.acceleration_multiplier *= 0.96
			part.max_fuel_multiplier *= 1.08
		if("economy")
			part.effect_desc = "[part.effect_desc] Engine timing favors range and heat stability."
			part.fuel_multiplier *= 0.78
			part.max_fuel_multiplier *= 1.18
			part.speed_multiplier *= 0.97
			part.acceleration_multiplier *= 0.92

/obj/item/cyberpunk_vehicle_part/hull
	name = "Starlight compact chassis"
	part_name = "Starlight compact chassis"
	part_category = "hull"
	part_health = 140
	part_effect = "Four-seat body with one mechanism slot."
	passenger_capacity = 4
	mechanism_capacity = 1
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/microbike
	name = "Starlight microbike frame"
	part_name = "Starlight microbike frame"
	part_health = 80
	part_effect = "One-seat frame with one compact mechanism slot."
	speed_multiplier = 1.2
	maneuver_multiplier = 1.25
	passenger_capacity = 1
	mechanism_capacity = 1
	running_gear_slots = 2

/obj/item/cyberpunk_vehicle_part/hull/bike
	name = "Starlight bike frame"
	part_name = "Starlight bike frame"
	part_health = 95
	part_effect = "Two-seat bike frame without mechanism capacity."
	speed_multiplier = 1.15
	maneuver_multiplier = 1.15
	passenger_capacity = 2
	mechanism_capacity = 0
	running_gear_slots = 2

/obj/item/cyberpunk_vehicle_part/hull/large_car
	name = "Starlight large car chassis"
	part_name = "Starlight large car chassis"
	part_health = 180
	part_effect = "Four-seat body with two mechanism slots."
	speed_multiplier = 0.9
	maneuver_multiplier = 0.9
	passenger_capacity = 4
	mechanism_capacity = 2
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/minivan
	name = "Starlight minivan chassis"
	part_name = "Starlight minivan chassis"
	part_health = 200
	part_effect = "Six-seat body."
	speed_multiplier = 0.8
	maneuver_multiplier = 0.75
	passenger_capacity = 6
	mechanism_capacity = 0
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/cargo_minivan
	name = "Starlight cargo minivan chassis"
	part_name = "Starlight cargo minivan chassis"
	part_health = 210
	part_effect = "Two-seat cargo body with four mechanism slots."
	speed_multiplier = 0.75
	maneuver_multiplier = 0.7
	passenger_capacity = 2
	mechanism_capacity = 4
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/bus
	name = "Starlight bus chassis"
	part_name = "Starlight bus chassis"
	part_health = 260
	part_effect = "Eight-seat passenger body."
	speed_multiplier = 0.65
	maneuver_multiplier = 0.55
	passenger_capacity = 8
	mechanism_capacity = 0
	running_gear_slots = 6

/obj/item/cyberpunk_vehicle_part/hull/cargo_truck
	name = "Starlight cargo truck chassis"
	part_name = "Starlight cargo truck chassis"
	part_health = 280
	part_effect = "Two-seat heavy cargo body with six mechanism slots."
	speed_multiplier = 0.55
	maneuver_multiplier = 0.45
	passenger_capacity = 2
	mechanism_capacity = 6
	running_gear_slots = 8

/obj/item/cyberpunk_vehicle_part/hull/apc
	name = "Starlight APC hull"
	part_name = "Starlight APC hull"
	part_health = 360
	part_effect = "Twelve-seat armored carrier hull."
	speed_multiplier = 0.5
	maneuver_multiplier = 0.4
	passenger_capacity = 12
	mechanism_capacity = 0
	running_gear_slots = 8

/obj/item/cyberpunk_vehicle_part/hull/tank
	name = "Starlight tank hull"
	part_name = "Starlight tank hull"
	part_health = 420
	part_effect = "Four-seat armored hull with heavy protection."
	speed_multiplier = 0.45
	maneuver_multiplier = 0.35
	passenger_capacity = 4
	mechanism_capacity = 1
	running_gear_slots = 8

/obj/item/cyberpunk_vehicle_part/hull/sport_compact
	name = "Starlight sport compact chassis"
	part_name = "Starlight sport compact chassis"
	part_health = 120
	part_effect = "Two-seat compact body tuned for acceleration and corner entry."
	speed_multiplier = 1.12
	acceleration_multiplier = 1.18
	maneuver_multiplier = 1.14
	brake_multiplier = 0.95
	passenger_capacity = 2
	mechanism_capacity = 1
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/utility_compact
	name = "Starlight utility compact chassis"
	part_name = "Starlight utility compact chassis"
	part_health = 165
	part_effect = "Four-seat utility body with more mechanism space and modest response."
	speed_multiplier = 0.92
	acceleration_multiplier = 0.95
	maneuver_multiplier = 0.9
	brake_multiplier = 1.05
	passenger_capacity = 4
	mechanism_capacity = 3
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/armored_compact
	name = "Starlight armored compact chassis"
	part_name = "Starlight armored compact chassis"
	part_health = 230
	part_effect = "Four-seat compact body with reinforced cabin and slower handling."
	speed_multiplier = 0.82
	acceleration_multiplier = 0.88
	maneuver_multiplier = 0.78
	brake_multiplier = 1.12
	passenger_capacity = 4
	mechanism_capacity = 1
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/bike/pursuit
	name = "Starlight pursuit bike frame"
	part_name = "Starlight pursuit bike frame"
	part_health = 100
	part_effect = "Lean two-seat bike frame tuned for pursuit acceleration."
	speed_multiplier = 1.28
	acceleration_multiplier = 1.22
	maneuver_multiplier = 1.18
	passenger_capacity = 2
	mechanism_capacity = 0
	running_gear_slots = 2

/obj/item/cyberpunk_vehicle_part/hull/bike/courier
	name = "Starlight courier bike frame"
	part_name = "Starlight courier bike frame"
	part_health = 115
	part_effect = "Delivery bike frame with a compact mechanism bay."
	speed_multiplier = 1.12
	acceleration_multiplier = 1.08
	maneuver_multiplier = 1.08
	passenger_capacity = 1
	mechanism_capacity = 1
	running_gear_slots = 2

/obj/item/cyberpunk_vehicle_part/hull/large_car/executive
	name = "Starlight executive sedan chassis"
	part_name = "Starlight executive sedan chassis"
	part_health = 210
	part_effect = "Stable four-seat sedan body with reinforced passenger space."
	speed_multiplier = 0.86
	acceleration_multiplier = 0.92
	maneuver_multiplier = 0.88
	brake_multiplier = 1.15
	passenger_capacity = 4
	mechanism_capacity = 2
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/hull/large_car/interceptor
	name = "Starlight interceptor chassis"
	part_name = "Starlight interceptor chassis"
	part_health = 170
	part_effect = "Four-seat patrol body with higher top speed and lower cargo tolerance."
	speed_multiplier = 1.08
	acceleration_multiplier = 1.08
	maneuver_multiplier = 0.96
	brake_multiplier = 1.08
	passenger_capacity = 4
	mechanism_capacity = 1
	running_gear_slots = 4

/obj/item/cyberpunk_vehicle_part/drivetrain
	name = "Starlight street suspension"
	part_name = "Starlight street suspension"
	part_category = "drivetrain"
	part_health = 100
	part_effect = "Fast street suspension. Strong on floors and roads, weak on natural terrain."
	running_gear_slots = 4
	speed_multiplier = 1.08
	floor_grip = 1.1
	rough_grip = 0.55
	bad_grip = 0.4
	space_grip = 0.05

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad
	name = "Starlight off-road suspension"
	part_name = "Starlight off-road suspension"
	part_effect = "Lower top speed, stronger grip on rough and natural terrain."
	speed_multiplier = 0.92
	traction_multiplier = 1.15
	floor_grip = 0.9
	rough_grip = 1.15
	bad_grip = 0.8
	space_grip = 0.1

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks
	name = "Starlight tracked running gear"
	part_name = "Starlight tracked running gear"
	part_health = 160
	part_effect = "Slow tracks with steady grip across most terrain."
	running_gear_slots = 8
	speed_multiplier = 0.7
	maneuver_multiplier = 0.65
	traction_multiplier = 1.35
	floor_grip = 0.95
	rough_grip = 0.95
	bad_grip = 0.95
	space_grip = 0.15

/obj/item/cyberpunk_vehicle_part/drivetrain/legs
	name = "Starlight walker legs"
	part_name = "Starlight walker legs"
	part_health = 130
	part_effect = "Mechanical legs with stable bad-terrain movement."
	running_gear_slots = 4
	speed_multiplier = 0.75
	maneuver_multiplier = 0.9
	traction_multiplier = 1.2
	bad_grip = 0.95

/obj/item/cyberpunk_vehicle_part/drivetrain/grav
	name = "Starlight gravitic drive"
	part_name = "Starlight gravitic drive"
	part_health = 120
	part_effect = "Terrain-agnostic grav drive with weak grip and heavy drift."
	running_gear_slots = 4
	speed_multiplier = 1.05
	maneuver_multiplier = 1.05
	traction_multiplier = 0.55
	floor_grip = 0.55
	rough_grip = 0.55
	bad_grip = 0.55
	space_grip = 0.55

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles
	name = "Starlight flight nozzles"
	part_name = "Starlight flight nozzles"
	part_health = 90
	part_effect = "Flight nozzles. Enables altitude changes and handles open space."
	running_gear_slots = 2
	speed_multiplier = 1.35
	maneuver_multiplier = 0.85
	traction_multiplier = 0.75
	floor_grip = 0.65
	rough_grip = 0.65
	bad_grip = 0.65
	space_grip = 0.9

/obj/item/cyberpunk_vehicle_part/drivetrain/race_street
	name = "Starlight race street suspension"
	part_name = "Starlight race street suspension"
	part_health = 85
	part_effect = "High-speed street suspension with weak rough-terrain stability."
	speed_multiplier = 1.18
	acceleration_multiplier = 1.1
	maneuver_multiplier = 1.08
	traction_multiplier = 0.96
	floor_grip = 1.22
	rough_grip = 0.42
	bad_grip = 0.32
	space_grip = 0.05

/obj/item/cyberpunk_vehicle_part/drivetrain/comfort_street
	name = "Starlight comfort street suspension"
	part_name = "Starlight comfort street suspension"
	part_health = 115
	part_effect = "Stable city suspension with better braking and slower response."
	speed_multiplier = 0.98
	acceleration_multiplier = 0.95
	maneuver_multiplier = 0.96
	brake_multiplier = 1.18
	floor_grip = 1.18
	rough_grip = 0.62
	bad_grip = 0.48
	space_grip = 0.05

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad/rally
	name = "Starlight rally suspension"
	part_name = "Starlight rally suspension"
	part_health = 105
	part_effect = "Fast rough-terrain suspension that keeps some street speed."
	speed_multiplier = 1
	acceleration_multiplier = 1.05
	maneuver_multiplier = 1.08
	traction_multiplier = 1.08
	floor_grip = 0.95
	rough_grip = 1.18
	bad_grip = 0.72
	space_grip = 0.1

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad/crawler
	name = "Starlight crawler suspension"
	part_name = "Starlight crawler suspension"
	part_health = 145
	part_effect = "Slow off-road suspension with strong grip on broken terrain."
	speed_multiplier = 0.78
	acceleration_multiplier = 0.9
	maneuver_multiplier = 0.92
	traction_multiplier = 1.35
	floor_grip = 0.85
	rough_grip = 1.25
	bad_grip = 1.05
	space_grip = 0.12

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks/light
	name = "Starlight light tracks"
	part_name = "Starlight light tracks"
	part_health = 140
	part_effect = "Lighter tracks with better turn-in and less armor tolerance."
	running_gear_slots = 6
	speed_multiplier = 0.82
	acceleration_multiplier = 0.95
	maneuver_multiplier = 0.82
	traction_multiplier = 1.22
	floor_grip = 0.98
	rough_grip = 0.98
	bad_grip = 0.9
	space_grip = 0.15

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks/industrial
	name = "Starlight industrial tracks"
	part_name = "Starlight industrial tracks"
	part_health = 210
	part_effect = "Heavy tracks that trade speed for consistent pull and braking."
	running_gear_slots = 8
	speed_multiplier = 0.58
	acceleration_multiplier = 0.82
	maneuver_multiplier = 0.55
	traction_multiplier = 1.55
	brake_multiplier = 1.25
	floor_grip = 0.9
	rough_grip = 1.02
	bad_grip = 1.08
	space_grip = 0.15

/obj/item/cyberpunk_vehicle_part/drivetrain/grav/sport
	name = "Starlight sport gravitic drive"
	part_name = "Starlight sport gravitic drive"
	part_health = 95
	part_effect = "Fast gravitic drive with extreme drift."
	speed_multiplier = 1.24
	acceleration_multiplier = 1.12
	maneuver_multiplier = 1.12
	traction_multiplier = 0.42
	grip_switch_multiplier = 0.82
	floor_grip = 0.45
	rough_grip = 0.45
	bad_grip = 0.45
	space_grip = 0.62

/obj/item/cyberpunk_vehicle_part/drivetrain/grav/stable
	name = "Starlight stabilized gravitic drive"
	part_name = "Starlight stabilized gravitic drive"
	part_health = 135
	part_effect = "Controlled gravitic drive with lower top speed and safer drift."
	speed_multiplier = 0.92
	acceleration_multiplier = 0.95
	maneuver_multiplier = 0.98
	traction_multiplier = 0.78
	grip_switch_multiplier = 1.18
	floor_grip = 0.7
	rough_grip = 0.7
	bad_grip = 0.7
	space_grip = 0.72

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/lift
	name = "Starlight lift nozzles"
	part_name = "Starlight lift nozzles"
	part_health = 120
	part_effect = "Stable lift nozzles with safer altitude changes and lower speed."
	speed_multiplier = 1.08
	acceleration_multiplier = 0.95
	maneuver_multiplier = 0.95
	traction_multiplier = 0.85
	grip_switch_multiplier = 1.12
	floor_grip = 0.75
	rough_grip = 0.75
	bad_grip = 0.75
	space_grip = 0.95

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/vector
	name = "Starlight vector nozzles"
	part_name = "Starlight vector nozzles"
	part_health = 80
	part_effect = "Aggressive flight nozzles with high speed and touchy control."
	speed_multiplier = 1.55
	acceleration_multiplier = 1.18
	maneuver_multiplier = 1.08
	traction_multiplier = 0.62
	grip_switch_multiplier = 0.9
	floor_grip = 0.55
	rough_grip = 0.55
	bad_grip = 0.55
	space_grip = 1.05

/obj/item/cyberpunk_vehicle_part/engine
	name = "Starlight electric engine"
	part_name = "Starlight electric engine"
	part_category = "engine"
	part_health = 100
	part_effect = "Internal rechargeable electric engine with a compact charge buffer."
	fuel_multiplier = 0.85
	max_fuel_multiplier = 0.75

/obj/item/cyberpunk_vehicle_part/engine/battery
	name = "Starlight removable-cell engine"
	part_name = "Starlight removable-cell engine"
	part_effect = "Electric engine powered by a removable power cell."
	resource_type = "battery"
	fuel_multiplier = 1.05
	max_fuel_multiplier = 0

/obj/item/cyberpunk_vehicle_part/engine/combustion
	name = "Starlight combustion engine"
	part_name = "Starlight combustion engine"
	part_effect = "High acceleration and higher fuel demand."
	acceleration_multiplier = 1.25
	fuel_multiplier = 1.25
	max_fuel_multiplier = 1.35
	resource_type = "fuel"

/obj/item/cyberpunk_vehicle_part/engine/performance
	name = "Starlight performance engine"
	part_name = "Starlight performance engine"
	part_health = 90
	part_effect = "High top speed, high consumption."
	speed_multiplier = 1.3
	acceleration_multiplier = 1.15
	fuel_multiplier = 1.35
	max_fuel_multiplier = 1.15
	resource_type = "fuel"

/obj/item/cyberpunk_vehicle_part/engine/heavy
	name = "Starlight heavy engine"
	part_name = "Starlight heavy engine"
	part_health = 150
	part_effect = "Heavy-duty engine for armored hulls."
	speed_multiplier = 0.9
	acceleration_multiplier = 0.85
	fuel_multiplier = 1.15
	max_fuel_multiplier = 1.8
	resource_type = "fuel"

/obj/item/cyberpunk_vehicle_part/engine/electric_efficiency
	name = "Starlight efficient electric engine"
	part_name = "Starlight efficient electric engine"
	part_health = 105
	part_effect = "Low-consumption internal electric engine with a small charge buffer."
	speed_multiplier = 0.92
	acceleration_multiplier = 0.9
	fuel_multiplier = 0.62
	max_fuel_multiplier = 0.8

/obj/item/cyberpunk_vehicle_part/engine/electric_torque
	name = "Starlight torque electric engine"
	part_name = "Starlight torque electric engine"
	part_health = 95
	part_effect = "Responsive internal electric engine with higher draw."
	speed_multiplier = 1.02
	acceleration_multiplier = 1.25
	fuel_multiplier = 1.08
	max_fuel_multiplier = 0.7

/obj/item/cyberpunk_vehicle_part/engine/battery/high_output
	name = "Starlight high-output cell engine"
	part_name = "Starlight high-output cell engine"
	part_health = 85
	part_effect = "Removable-cell engine with stronger acceleration and faster drain."
	resource_type = "battery"
	speed_multiplier = 1.08
	acceleration_multiplier = 1.18
	fuel_multiplier = 1.28
	max_fuel_multiplier = 0

/obj/item/cyberpunk_vehicle_part/engine/battery/long_range
	name = "Starlight long-range cell engine"
	part_name = "Starlight long-range cell engine"
	part_health = 115
	part_effect = "Removable-cell engine tuned for longer battery endurance."
	resource_type = "battery"
	speed_multiplier = 0.9
	acceleration_multiplier = 0.88
	fuel_multiplier = 0.72
	max_fuel_multiplier = 0

/obj/item/cyberpunk_vehicle_part/engine/combustion/diesel
	name = "Starlight diesel combustion engine"
	part_name = "Starlight diesel combustion engine"
	part_health = 140
	part_effect = "Fuel engine with strong pull and a larger tank profile."
	resource_type = "fuel"
	speed_multiplier = 0.94
	acceleration_multiplier = 1.08
	fuel_multiplier = 0.95
	max_fuel_multiplier = 1.65

/obj/item/cyberpunk_vehicle_part/engine/combustion/gasoline
	name = "Starlight gasoline combustion engine"
	part_name = "Starlight gasoline combustion engine"
	part_health = 105
	part_effect = "Fuel engine with quick acceleration and higher consumption."
	resource_type = "fuel"
	speed_multiplier = 1.08
	acceleration_multiplier = 1.28
	fuel_multiplier = 1.22
	max_fuel_multiplier = 1.15

/obj/item/cyberpunk_vehicle_part/engine/performance/turbo
	name = "Starlight turbo performance engine"
	part_name = "Starlight turbo performance engine"
	part_health = 75
	part_effect = "Fragile performance engine with high speed and fuel demand."
	resource_type = "fuel"
	speed_multiplier = 1.45
	acceleration_multiplier = 1.25
	fuel_multiplier = 1.55
	max_fuel_multiplier = 1.05

/obj/item/cyberpunk_vehicle_part/engine/performance/overdrive
	name = "Starlight overdrive performance engine"
	part_name = "Starlight overdrive performance engine"
	part_health = 80
	part_effect = "Performance engine tuned for top speed over launch power."
	resource_type = "fuel"
	speed_multiplier = 1.58
	acceleration_multiplier = 1.05
	fuel_multiplier = 1.48
	max_fuel_multiplier = 1.1

/obj/item/cyberpunk_vehicle_part/engine/heavy/industrial
	name = "Starlight industrial heavy engine"
	part_name = "Starlight industrial heavy engine"
	part_health = 190
	part_effect = "Durable heavy engine for cargo and tracked vehicles."
	resource_type = "fuel"
	speed_multiplier = 0.82
	acceleration_multiplier = 0.78
	fuel_multiplier = 1.05
	max_fuel_multiplier = 2.05

/obj/item/cyberpunk_vehicle_part/engine/heavy/armored
	name = "Starlight armored heavy engine"
	part_name = "Starlight armored heavy engine"
	part_health = 240
	part_effect = "Protected heavy engine with low speed and excellent endurance."
	resource_type = "fuel"
	speed_multiplier = 0.72
	acceleration_multiplier = 0.72
	fuel_multiplier = 0.92
	max_fuel_multiplier = 2.25

/obj/item/cyberpunk_vehicle_part/hull/sport_compact/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/sport_compact/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/hull/utility_compact/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/utility_compact/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/hull/armored_compact/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/armored_compact/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/hull/bike/pursuit/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/bike/pursuit/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/hull/bike/courier/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/bike/courier/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/hull/large_car/executive/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/large_car/executive/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/hull/large_car/interceptor/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/hull/large_car/interceptor/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/race_street/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/race_street/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/comfort_street/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/comfort_street/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad/rally/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad/rally/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad/crawler/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/offroad/crawler/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks/light/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks/light/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks/industrial/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/tracks/industrial/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/grav/sport/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/grav/sport/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/grav/stable/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/grav/stable/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/lift/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/lift/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/vector/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/vector/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/electric_efficiency/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/electric_efficiency/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/electric_torque/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/electric_torque/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/battery/high_output/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/battery/high_output/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/battery/long_range/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/battery/long_range/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/combustion/diesel/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/combustion/diesel/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/combustion/gasoline/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/combustion/gasoline/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/performance/turbo/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/performance/turbo/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/performance/overdrive/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/performance/overdrive/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/heavy/industrial/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/heavy/industrial/tier3
	part_tier = 3

/obj/item/cyberpunk_vehicle_part/engine/heavy/armored/tier2
	part_tier = 2

/obj/item/cyberpunk_vehicle_part/engine/heavy/armored/tier3
	part_tier = 3

/obj/vehicle/ridden/cyberpunk
	name = "abstract Starlight rideable vehicle"
	desc = "A technical base for non-player Starlight vehicle platforms."
	icon_state = "atv"
	abstract_type = /obj/vehicle/ridden/cyberpunk
	max_integrity = 160
	max_occupants = 1
	key_type = null
	var/panel_open = FALSE
	var/fuel = 160
	var/max_fuel = 160
	var/base_move_delay = 1.4
	var/base_step_cost = 1
	var/base_z_cost = 8
	var/base_collision_damage = 8
	var/base_crash_resistance = 0
	var/cyberpunk_vehicle_can_fly = FALSE
	var/obj/item/stock_parts/power_store/cyberpunk_power_cell
	var/cyberpunk_base_max_fuel = 160
	var/cyberpunk_last_slip = 0
	var/list/datum/cyberpunk_vehicle_part/vehicle_parts
	var/hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/microbike
	var/drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain
	var/engine_part_type = /obj/item/cyberpunk_vehicle_part/engine

/obj/vehicle/ridden/cyberpunk/Initialize(mapload)
	. = ..()
	vehicle_parts = list()
	install_default_cyberpunk_vehicle_part(hull_part_type)
	install_default_cyberpunk_vehicle_part(drivetrain_part_type)
	install_default_cyberpunk_vehicle_part(engine_part_type)
	recalculate_cyberpunk_vehicle()
	create_reagents(max(1, max_fuel), OPENCONTAINER)
	AddElement(/datum/element/ridable, /datum/component/riding/vehicle/cyberpunk)

/obj/vehicle/ridden/cyberpunk/Destroy(force)
	QDEL_NULL(freight_move_loop)
	QDEL_NULL(cyberpunk_power_cell)
	QDEL_LIST(vehicle_parts)
	return ..()

/obj/vehicle/ridden/cyberpunk/examine(mob/user)
	. = ..()
	. += span_notice("Charge/fuel: [get_cyberpunk_power_text()]. Dirty fuel: [round(get_cyberpunk_dirty_fuel_amount(), 0.1)]. Surface grip: [round(get_current_turf_grip_multiplier(), 0.01)]. Panel: [panel_open ? "open" : "closed"].")
	if(cyberpunk_vehicle_can_fly)
		. += span_notice("Flight drive is online. It can move between Z-levels while ridden.")
	if(length(vehicle_parts))
		. += span_notice("Installed parts:")
		for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
			. += span_notice("- [part.name] ([part.category], [part.manufacturer], [round(part.health_fraction() * 100)]%).")

/obj/vehicle/ridden/cyberpunk/proc/install_default_cyberpunk_vehicle_part(part_type)
	var/obj/item/cyberpunk_vehicle_part/part_item = new part_type(src)
	vehicle_parts += part_item.build_part_datum()
	qdel(part_item)

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_part(category)
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == category)
			return part
	return null

/obj/vehicle/ridden/cyberpunk/proc/install_cyberpunk_vehicle_part(datum/cyberpunk_vehicle_part/new_part)
	if(!new_part)
		return FALSE
	for(var/i in 1 to length(vehicle_parts))
		var/datum/cyberpunk_vehicle_part/old_part = vehicle_parts[i]
		if(old_part.category != new_part.category)
			continue
		vehicle_parts[i] = new_part
		qdel(old_part)
		recalculate_cyberpunk_vehicle()
		return TRUE
	vehicle_parts += new_part
	recalculate_cyberpunk_vehicle()
	return TRUE

/obj/vehicle/ridden/cyberpunk/proc/remove_cyberpunk_vehicle_part(category)
	for(var/i in 1 to length(vehicle_parts))
		var/datum/cyberpunk_vehicle_part/part = vehicle_parts[i]
		if(part.category != category)
			continue
		vehicle_parts.Cut(i, i + 1)
		var/obj/item/cyberpunk_vehicle_part/removed = part.recover_vehicle_part(drop_location())
		qdel(part)
		recalculate_cyberpunk_vehicle()
		return removed
	return null

/obj/vehicle/ridden/cyberpunk/proc/recalculate_cyberpunk_vehicle()
	var/datum/cyberpunk_vehicle_part/hull = get_cyberpunk_part("hull")
	var/datum/cyberpunk_vehicle_part/drivetrain = get_cyberpunk_part("drivetrain")
	var/datum/cyberpunk_vehicle_part/engine = get_cyberpunk_part("engine")
	var/old_integrity = uses_integrity ? get_integrity() : 0
	var/old_max_integrity = max_integrity
	var/old_fuel_ratio = (max_fuel > 0) ? (fuel / max_fuel) : 1
	max_occupants = max(1, hull?.passenger_capacity || 1)
	max_integrity = max(60, (hull?.max_health || 80) + (drivetrain?.max_health || 0) * 0.35 + (engine?.max_health || 0) * 0.25)
	max_fuel = max(1, round(cyberpunk_base_max_fuel * (engine?.max_fuel_multiplier || 1)))
	if(get_engine_resource_type() == "battery")
		max_fuel = cyberpunk_power_cell?.maxcharge || 0
		fuel = cyberpunk_power_cell?.charge || 0
	else
		if(cyberpunk_power_cell)
			cyberpunk_power_cell.forceMove(drop_location())
			cyberpunk_power_cell = null
		fuel = clamp(round(max_fuel * old_fuel_ratio), 0, max_fuel)
	if(reagents)
		reagents.maximum_volume = max(1, max_fuel)
	if(uses_integrity)
		var/integrity_ratio = (old_integrity > 0 && old_max_integrity > 0) ? (old_integrity / old_max_integrity) : 1
		update_integrity(clamp(round(max_integrity * integrity_ratio), 1, max_integrity))
	cyberpunk_vehicle_can_fly = FALSE
	if(drivetrain)
		cyberpunk_vehicle_can_fly = (findtext(drivetrain.name, "flight") || findtext(drivetrain.name, "gravitic") || drivetrain.space_grip >= 0.5)
	if(cyberpunk_vehicle_can_fly)
		movement_type |= FLYING
	else
		movement_type &= ~FLYING

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_vehicle_stat(stat_key)
	var/result = 1
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		var/health_factor = 0.35 + part.health_fraction() * 0.65
		switch(stat_key)
			if("speed")
				result *= part.speed_multiplier * health_factor
			if("acceleration")
				result *= part.acceleration_multiplier * health_factor
			if("fuel")
				result *= part.fuel_multiplier
			if("brake")
				result *= part.brake_multiplier * health_factor
			if("maneuver")
				result *= part.maneuver_multiplier * health_factor
			if("traction")
				result *= part.traction_multiplier * health_factor
			if("grip_switch")
				result *= part.grip_switch_multiplier * health_factor
	return max(0.1, result)

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_vehicle_synergy(mob/living/driver)
	if(!driver)
		return 1
	var/total = 0
	var/count = 0
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(!part.manufacturer)
			continue
		total += driver.get_corporate_synergy_multiplier(part.manufacturer)
		count++
	return count ? total / count : 1

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_move_delay(mob/living/driver, direction)
	var/grip = max(0.2, get_current_turf_grip_multiplier())
	var/delay = base_move_delay / get_cyberpunk_vehicle_stat("speed")
	delay /= sqrt(max(0.1, get_cyberpunk_vehicle_stat("acceleration")))
	delay /= max(0.35, grip)
	if(driver)
		delay /= driver.get_cyberpunk_driving_speed_multiplier()
		delay /= sqrt(max(0.1, driver.get_cyberpunk_driving_reaction_multiplier()))
		delay /= get_cyberpunk_vehicle_synergy(driver)
	return max(world.tick_lag, round(delay, world.tick_lag))

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_impact_speed(mob/living/driver)
	var/impact_speed = base_collision_damage * get_cyberpunk_vehicle_stat("speed")
	impact_speed *= sqrt(max(0.1, get_cyberpunk_vehicle_stat("acceleration")))
	impact_speed *= max(0.25, get_current_turf_grip_multiplier())
	impact_speed /= max(0.25, get_cyberpunk_vehicle_stat("brake"))
	if(driver)
		impact_speed *= driver.get_cyberpunk_driving_speed_multiplier()
		impact_speed /= driver.get_cyberpunk_driving_brake_multiplier()
		impact_speed *= get_cyberpunk_vehicle_synergy(driver)
	return max(1, impact_speed - base_crash_resistance)

/obj/vehicle/ridden/cyberpunk/proc/eject_occupants_from_hard_crash(impact_speed)
	if(impact_speed <= 50 || !length(buckled_mobs))
		return
	var/eject_range = clamp(round(impact_speed / 16), 4, 10)
	var/eject_speed = clamp(round(impact_speed / 24), 2, 6)
	var/list/mob/living/ejected = list()
	for(var/mob/living/passenger as anything in buckled_mobs.Copy())
		if(!unbuckle_mob(passenger, force = TRUE, can_fall = FALSE))
			continue
		ejected += passenger
		var/eject_dir = pick(GLOB.alldirs)
		passenger.throw_at(get_edge_target_turf(passenger, eject_dir), eject_range, eject_speed)
		passenger.Knockdown(1 SECONDS)
	if(length(ejected))
		visible_message(span_danger("[src]'s crash throws [english_list(ejected)] out!"))

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_step_cost(mob/living/driver, direction)
	var/cost = base_step_cost * get_cyberpunk_vehicle_stat("fuel")
	cost *= 1 + max(0, 1 - get_current_turf_grip_multiplier()) * 0.5
	if(driver)
		cost *= driver.get_cyberpunk_driving_fuel_multiplier()
	return max(0.05, cost)

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_z_cost(mob/living/driver)
	return max(1, base_z_cost * get_cyberpunk_step_cost(driver, UP))

/obj/vehicle/ridden/cyberpunk/proc/can_operate_cyberpunk_vehicle(mob/living/user, altitude_change = FALSE)
	if(!length(vehicle_parts) || !get_cyberpunk_part("hull") || !get_cyberpunk_part("drivetrain") || !get_cyberpunk_part("engine"))
		if(user)
			to_chat(user, span_warning("[src] is missing required vehicle parts."))
		return FALSE
	if(get_integrity() <= 0)
		if(user)
			to_chat(user, span_warning("[src] is wrecked."))
		return FALSE
	if(get_cyberpunk_power_available() <= 0)
		if(user)
			to_chat(user, span_warning("[src] has no charge or fuel."))
		return FALSE
	if(altitude_change && !cyberpunk_vehicle_can_fly)
		if(user)
			to_chat(user, span_warning("[src] is not fitted for flight."))
		return FALSE
	return TRUE

/obj/vehicle/ridden/cyberpunk/proc/consume_cyberpunk_vehicle_charge(mob/living/user, amount)
	if(amount <= 0)
		return TRUE
	var/resource_type = get_engine_resource_type()
	if(resource_type == "battery")
		if(!cyberpunk_power_cell)
			if(user)
				to_chat(user, span_warning("[src] has no power cell installed."))
			return FALSE
		var/power_amount = amount * 40
		var/power_used = cyberpunk_power_cell.use(power_amount, TRUE)
		fuel = cyberpunk_power_cell.charge
		if(power_used >= power_amount)
			return TRUE
		if(user)
			to_chat(user, span_warning("[src]'s power cell is empty."))
		return FALSE
	if(resource_type == "fuel")
		var/available_fuel = get_cyberpunk_clean_fuel_amount()
		if(available_fuel < amount)
			if(user)
				to_chat(user, span_warning("[src]'s fuel tank sputters."))
			damage_cyberpunk_engine_from_dirty_fuel(amount)
			return FALSE
		remove_cyberpunk_clean_fuel(amount)
		fuel = get_cyberpunk_clean_fuel_amount()
		damage_cyberpunk_engine_from_dirty_fuel(amount)
		return TRUE
	if(fuel < amount)
		if(user)
			to_chat(user, span_warning("[src]'s drive sputters; it needs more charge or fuel."))
		return FALSE
	fuel = max(0, fuel - amount)
	return TRUE

/obj/vehicle/ridden/cyberpunk/proc/refuel_cyberpunk_vehicle(amount)
	if(amount <= 0 || fuel >= max_fuel)
		return FALSE
	fuel = min(max_fuel, fuel + amount)
	return TRUE

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_power_available()
	if(get_engine_resource_type() == "battery")
		return cyberpunk_power_cell?.charge || 0
	if(get_engine_resource_type() == "fuel")
		return get_cyberpunk_clean_fuel_amount()
	return fuel

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_power_max()
	if(get_engine_resource_type() == "battery")
		return cyberpunk_power_cell?.maxcharge || 0
	return max_fuel

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_power_text()
	var/resource_type = get_engine_resource_type()
	if(resource_type == "battery")
		return cyberpunk_power_cell ? "[round(cyberpunk_power_cell.charge)]/[cyberpunk_power_cell.maxcharge] cell" : "no power cell"
	if(resource_type == "fuel")
		return "[round(get_cyberpunk_clean_fuel_amount(), 0.1)]/[max_fuel] fuel mix"
	return "[round(fuel, 0.1)]/[max_fuel] [resource_type]"

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_clean_fuel_amount()
	if(!reagents)
		return 0
	var/total = 0
	for(var/datum/reagent/reagent as anything in reagents.reagent_list)
		if(is_cyberpunk_valid_fuel_reagent(reagent.type))
			total += reagent.volume
	return total

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_dirty_fuel_amount()
	if(!reagents)
		return 0
	return max(0, reagents.total_volume - get_cyberpunk_clean_fuel_amount())

/obj/vehicle/ridden/cyberpunk/proc/get_cyberpunk_valid_fuel_reagents()
	return list(
		/datum/reagent/fuel,
		/datum/reagent/fuel/gasoline,
		/datum/reagent/fuel/diesel,
		/datum/reagent/nitrogen,
		/datum/reagent/hydrogen,
		/datum/reagent/carbondioxide,
	)

/obj/vehicle/ridden/cyberpunk/proc/is_cyberpunk_valid_fuel_reagent(reagent_type)
	if(ispath(reagent_type, /datum/reagent/fuel))
		return TRUE
	return reagent_type in list(
		/datum/reagent/nitrogen,
		/datum/reagent/hydrogen,
		/datum/reagent/carbondioxide,
	)

/obj/vehicle/ridden/cyberpunk/proc/remove_cyberpunk_clean_fuel(amount)
	if(!reagents || amount <= 0)
		return 0
	var/removed = 0
	var/list/fuel_priority = list(
		/datum/reagent/fuel/gasoline,
		/datum/reagent/fuel/diesel,
		/datum/reagent/fuel,
		/datum/reagent/hydrogen,
		/datum/reagent/nitrogen,
		/datum/reagent/carbondioxide,
	)
	for(var/reagent_type in fuel_priority)
		var/to_remove = min(amount - removed, reagents.get_reagent_amount(reagent_type, REAGENT_PARENT_TYPE))
		if(to_remove <= 0)
			continue
		reagents.remove_reagent(reagent_type, to_remove, TRUE)
		removed += to_remove
		if(removed >= amount)
			break
	return removed

/obj/vehicle/ridden/cyberpunk/proc/damage_cyberpunk_engine_from_dirty_fuel(amount)
	var/dirty = get_cyberpunk_dirty_fuel_amount()
	if(dirty <= 0 || amount <= 0)
		return
	var/burned_dirty = min(dirty, max(0.1, amount * 0.5))
	var/list/dirty_reagents = reagents.reagent_list.Copy()
	for(var/datum/reagent/reagent as anything in dirty_reagents)
		if(is_cyberpunk_valid_fuel_reagent(reagent.type))
			continue
		var/to_remove = min(burned_dirty, reagent.volume)
		if(to_remove <= 0)
			continue
		reagents.remove_reagent(reagent.type, to_remove)
		burned_dirty -= to_remove
		if(burned_dirty <= 0)
			break
	var/damage = max(1, amount * 2)
	var/datum/cyberpunk_vehicle_part/engine = get_cyberpunk_part("engine")
	engine?.take_damage(damage)
	if(uses_integrity && get_integrity() > 0)
		take_damage(max(1, damage * 0.25), BRUTE, MELEE, FALSE)
	if(world.time > cyberpunk_last_slip + 1 SECONDS)
		cyberpunk_last_slip = world.time
		visible_message(span_warning("[src]'s engine coughs on dirty fuel!"))

/obj/vehicle/ridden/cyberpunk/proc/get_current_turf_grip_multiplier()
	var/turf/current_turf = get_turf(src)
	var/datum/cyberpunk_vehicle_part/drivetrain = get_cyberpunk_part("drivetrain")
	if(!current_turf || !drivetrain)
		return 1
	var/grip = drivetrain.bad_grip
	if(isspaceturf(current_turf) || is_space_or_openspace(current_turf))
		grip = drivetrain.space_grip
	else if(istype(current_turf, /turf/open/indestructible/cyberpunk_trail/road/track) || istype(current_turf, /turf/open/misc/dirt/jungle/cyberpunk_track))
		grip = (drivetrain.floor_grip + drivetrain.rough_grip) * 0.5
	else if(istype(current_turf, /turf/open/floor) || istype(current_turf, /turf/open/indestructible/cyberpunk_trail/road))
		grip = drivetrain.floor_grip
	else if(istype(current_turf, /turf/open/lava))
		grip = drivetrain.bad_grip
	else if(istype(current_turf, /turf/open/misc/snow) || istype(current_turf, /turf/open/misc/ice) || istype(current_turf, /turf/open/misc/asteroid))
		grip = drivetrain.rough_grip
	return max(0.05, grip * drivetrain.traction_multiplier * get_cyberpunk_vehicle_stat("traction"))

/obj/vehicle/ridden/cyberpunk/proc/resolve_cyberpunk_vehicle_direction(mob/living/driver, direction)
	var/grip = get_current_turf_grip_multiplier()
	if(grip >= 1 || !direction)
		return direction
	var/slip_chance = clamp((1 - grip) * 55, 0, 70)
	slip_chance /= max(0.25, get_cyberpunk_vehicle_stat("maneuver"))
	slip_chance /= max(0.25, get_cyberpunk_vehicle_stat("grip_switch"))
	if(driver)
		slip_chance /= driver.get_cyberpunk_driving_maneuver_multiplier()
	if(!prob(slip_chance))
		return direction
	var/slip_direction = pick(turn(direction, 45), turn(direction, -45), direction)
	if(world.time > cyberpunk_last_slip + 1 SECONDS)
		cyberpunk_last_slip = world.time
		visible_message(span_warning("[src] loses traction and drifts!"))
		new /obj/effect/temp_visual/cyberpunk_vehicle_skid(get_turf(src))
	return slip_direction

/obj/vehicle/ridden/cyberpunk/proc/get_engine_resource_type()
	var/datum/cyberpunk_vehicle_part/engine = get_cyberpunk_part("engine")
	return engine?.resource_type || "energy"

/obj/vehicle/ridden/cyberpunk/proc/get_primary_driver()
	var/list/drivers = return_drivers()
	if(!length(drivers))
		return null
	return drivers[1]

/obj/vehicle/ridden/cyberpunk/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/cyberpunk_vehicle_part))
		var/obj/item/cyberpunk_vehicle_part/part_item = tool
		if(!user.transferItemToLoc(part_item, src))
			return ITEM_INTERACT_BLOCKING
		var/replaced_category = part_item.part_category
		var/obj/item/removed_part = get_cyberpunk_part(replaced_category) ? remove_cyberpunk_vehicle_part(replaced_category) : null
		install_cyberpunk_vehicle_part(part_item.build_part_datum())
		qdel(part_item)
		if(removed_part)
			removed_part.forceMove(drop_location())
			balloon_alert(user, "part replaced")
		else
			balloon_alert(user, "part installed")
		return ITEM_INTERACT_SUCCESS
	if(get_engine_resource_type() == "fuel" && tool?.reagents?.total_volume)
		if(!tool.is_open_container())
			balloon_alert(user, "open container")
			return ITEM_INTERACT_BLOCKING
		if(!reagents)
			create_reagents(max_fuel, OPENCONTAINER)
		var/free_volume = max(0, reagents.maximum_volume - reagents.total_volume)
		if(free_volume <= 0)
			balloon_alert(user, "tank full")
			return ITEM_INTERACT_BLOCKING
		var/transferred = tool.reagents.trans_to(src, min(free_volume, tool.reagents.total_volume), transferred_by = user)
		if(transferred <= 0)
			return ITEM_INTERACT_BLOCKING
		fuel = get_cyberpunk_clean_fuel_amount()
		balloon_alert(user, "fuel transferred")
		return ITEM_INTERACT_SUCCESS
	if(istype(tool, /obj/item/stack/sheet/mineral/plasma))
		if(get_engine_resource_type() != "fuel")
			balloon_alert(user, "wrong resource")
			return ITEM_INTERACT_BLOCKING
		balloon_alert(user, "use liquid fuel")
		return ITEM_INTERACT_BLOCKING
	if(istype(tool, /obj/item/stock_parts/power_store))
		if(get_engine_resource_type() == "battery")
			if(!panel_open)
				balloon_alert(user, "open panel first")
				return ITEM_INTERACT_BLOCKING
			if(cyberpunk_power_cell)
				balloon_alert(user, "cell installed")
				return ITEM_INTERACT_BLOCKING
			if(!user.transferItemToLoc(tool, src))
				return ITEM_INTERACT_BLOCKING
			cyberpunk_power_cell = tool
			fuel = cyberpunk_power_cell.charge
			max_fuel = cyberpunk_power_cell.maxcharge
			balloon_alert(user, "cell installed")
			return ITEM_INTERACT_SUCCESS
		if(get_engine_resource_type() == "fuel")
			balloon_alert(user, "wrong resource")
			return ITEM_INTERACT_BLOCKING
		var/obj/item/stock_parts/power_store/cell = tool
		var/power_used = cell.use(1000, TRUE)
		if(power_used <= 0)
			balloon_alert(user, "cell empty")
			return ITEM_INTERACT_BLOCKING
		refuel_cyberpunk_vehicle(power_used / 40)
		balloon_alert(user, "charged")
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/vehicle/ridden/cyberpunk/attack_hand(mob/living/user, list/modifiers)
	if(panel_open && get_engine_resource_type() == "battery" && cyberpunk_power_cell)
		var/obj/item/stock_parts/power_store/cell_to_remove = cyberpunk_power_cell
		cyberpunk_power_cell = null
		fuel = 0
		max_fuel = 0
		if(user.put_in_hands(cell_to_remove))
			balloon_alert(user, "cell removed")
			return TRUE
		cell_to_remove.forceMove(drop_location())
		balloon_alert(user, "cell removed")
		return TRUE
	return ..()

/obj/vehicle/ridden/cyberpunk/screwdriver_act(mob/living/user, obj/item/tool)
	panel_open = !panel_open
	balloon_alert(user, panel_open ? "panel open" : "panel closed")
	playsound(src, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
	return ITEM_INTERACT_SUCCESS

/obj/vehicle/ridden/cyberpunk/wrench_act(mob/living/user, obj/item/tool)
	balloon_alert(user, "RMB: remove part")
	return ITEM_INTERACT_SUCCESS

/obj/vehicle/ridden/cyberpunk/wrench_act_secondary(mob/living/user, obj/item/tool)
	var/list/options = list()
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == "drivetrain")
			options["drivetrain"] = image(icon = 'icons/obj/tools.dmi', icon_state = "rtd")
		if(part.category == "engine")
			options["engine"] = image(icon = 'icons/obj/tools.dmi', icon_state = "wrench")
	if(!length(options))
		return ITEM_INTERACT_BLOCKING
	var/category = show_radial_menu(user, src, options, require_near = TRUE, tooltips = TRUE)
	if(!category)
		return ITEM_INTERACT_BLOCKING
	var/obj/item/removed = remove_cyberpunk_vehicle_part(category)
	if(removed)
		user.put_in_hands(removed)
		balloon_alert(user, "part removed")
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/obj/vehicle/ridden/cyberpunk/welder_act(mob/living/user, obj/item/tool)
	if(get_integrity() >= max_integrity)
		balloon_alert(user, "intact")
		return ITEM_INTERACT_BLOCKING
	user.visible_message(span_notice("[user] starts repairing [src]."), span_notice("You start repairing [src]."))
	var/repair_time = 4 SECONDS * user.get_cyberpunk_vehicle_repair_time_multiplier(src)
	if(!do_after(user, repair_time, target = src))
		return ITEM_INTERACT_BLOCKING
	var/repaired = repair_damage(user.get_cyberpunk_vehicle_repair_amount(src, 25))
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		part.repair(repaired * 0.25)
	balloon_alert(user, "repaired")
	return ITEM_INTERACT_SUCCESS

/obj/vehicle/ridden/cyberpunk/click_alt_secondary(mob/user)
	show_cyberpunk_vehicle_radial(user)
	return CLICK_ACTION_SUCCESS

/obj/vehicle/ridden/cyberpunk/proc/show_cyberpunk_vehicle_radial(mob/user)
	if(!user || !Adjacent(user))
		return
	var/list/options = list(
		"Inspect parts" = image(icon = 'icons/obj/tools.dmi', icon_state = "rtd"),
		"Status" = image(icon = 'icons/obj/tools.dmi', icon_state = "analyzer"),
		"Toggle panel" = image(icon = 'icons/obj/tools.dmi', icon_state = "screwdriver_map"),
	)
	var/choice = show_radial_menu(user, src, options, require_near = TRUE, tooltips = TRUE)
	switch(choice)
		if("Inspect parts")
			for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
				to_chat(user, span_notice("[part.name]: [part.effect_desc] Health [round(part.health_fraction() * 100)]%."))
		if("Status")
			to_chat(user, span_notice("[src]: [round(get_integrity())]/[max_integrity] integrity, [get_cyberpunk_power_text()], grip [round(get_current_turf_grip_multiplier(), 0.01)], move delay [get_cyberpunk_move_delay(user, NORTH)]."))
		if("Toggle panel")
			panel_open = !panel_open
			balloon_alert(user, panel_open ? "panel open" : "panel closed")

/obj/vehicle/ridden/cyberpunk/can_z_move(direction, turf/start, turf/destination, z_move_flags = ZMOVE_FLIGHT_FLAGS, mob/living/rider)
	. = ..()
	if(!.)
		return
	if(!can_operate_cyberpunk_vehicle(rider, TRUE))
		return FALSE
	if(!rider || fuel >= get_cyberpunk_z_cost(rider))
		return .
	if(z_move_flags & ZMOVE_FEEDBACK)
		to_chat(rider, span_warning("[src] lacks charge for altitude change."))
	return FALSE

/obj/vehicle/ridden/cyberpunk/zMove(dir, turf/target, z_move_flags)
	var/mob/living/driver = get_primary_driver()
	if(!consume_cyberpunk_vehicle_charge(driver, get_cyberpunk_z_cost(driver)))
		return FALSE
	return ..()

/obj/vehicle/ridden/cyberpunk/Bump(atom/bumped)
	. = ..()
	if(!cyberpunk_resolves_impact())
		return
	var/mob/living/driver = get_primary_driver()
	var/impact_speed = get_cyberpunk_impact_speed(driver)
	eject_occupants_from_hard_crash(impact_speed)
	var/impact = max(2, impact_speed)
	var/impact_dir = dir || get_dir(src, bumped)
	if(!impact_dir)
		impact_dir = SOUTH
	if(isliving(bumped))
		var/mob/living/victim = bumped
		if(driver && driver != victim && ishuman(victim))
			cyb_report_witnessed_offense(driver, src, "наезд на пешехода", cyb_offense_corporation(victim), severity = 3)
		victim.apply_damage(impact, BRUTE)
		victim.Knockdown(1 SECONDS)
		var/throw_range = clamp(round(impact_speed / 3), 2, 10)
		var/throw_speed = clamp(round(impact_speed / 4), 2, 6)
		victim.throw_at(get_edge_target_turf(victim, impact_dir), throw_range, throw_speed)
	else if(bumped?.uses_integrity && impact > 0)
		bumped.take_damage(impact, BRUTE, MELEE, TRUE)
	if(!isliving(bumped) && impact_speed > 0)
		var/bounce_range = clamp(round(impact_speed / 2), 1, 8)
		var/bounce_speed = clamp(round(impact_speed / 4), 1, 5)
		throw_at(get_edge_target_turf(src, REVERSE_DIR(impact_dir)), bounce_range, bounce_speed)
	if(impact_speed >= 5 && impact > 0 && uses_integrity && get_integrity() > 0)
		take_damage(max(1, impact * 0.4), BRUTE, MELEE, TRUE)
	var/datum/cyberpunk_vehicle_part/part = length(vehicle_parts) ? pick(vehicle_parts) : null
	if(impact_speed >= 5)
		part?.take_damage(impact * 0.35)
	visible_message(span_warning("[src] slams into [bumped]!"))

/obj/vehicle/ridden/cyberpunk/proc/cyberpunk_resolves_impact()
	return TRUE

/obj/vehicle/ridden/cyberpunk/avi
	name = "Starlight AVI courier"
	desc = "A light automated-flight vehicle platform. It can climb and descend between Z-levels."
	icon_state = "hoverboard_nt"
	max_fuel = 360
	fuel = 360
	base_move_delay = 0.9
	base_z_cost = 10
	base_collision_damage = 14
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/cargo_minivan
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/performance
	var/avi_state = null
	var/turf/avi_pickup_turf
	var/turf/avi_dropoff_turf
	var/turf/avi_exit_turf
	var/list/avi_cargo = list()
	var/cyberpunk_staff_flight = FALSE
	var/cyberpunk_staff_unload_ore = FALSE
	var/avi_started_at = 0
	var/avi_timeout = 5 MINUTES
	var/list/avi_route_path
	var/list/avi_route_edge
	/// Candidate transitions for the current altitude leg, reused across horizontal path retries.
	var/list/avi_route_flight_edges
	var/list/avi_route_rejected
	var/turf/avi_route_destination
	var/turf/avi_route_cruise
	var/turf/avi_route_leg
	var/avi_route_pending = FALSE
	var/avi_route_generation = 0
	var/datum/pathfind/jps/cyberpunk_avi/avi_route_request
	var/avi_route_climb_attempted = FALSE
	/// The origin of the last unsuccessful search for a vertical route.
	var/turf/avi_failed_z_route_origin
	COOLDOWN_DECLARE(avi_z_route_retry)
	COOLDOWN_DECLARE(avi_blocked_route_retry)

/// Physical AI aircraft leave the depot with half a tank of usable fuel.
/obj/vehicle/ridden/cyberpunk/avi/automated
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/cargo_avi.dmi'
	icon_state = "cargo_avi"
	cyberpunk_base_max_fuel = 360
	animate_movement = NO_STEPS
	pixel_x = 0
	pixel_y = 0
	pixel_z = 0
	/// The compact cargo sprite displayed by delivery drones while freight is inside.
	var/avi_loaded_icon_state

/obj/vehicle/ridden/cyberpunk/avi/automated/Initialize(mapload)
	. = ..()
	reagents.add_reagent(/datum/reagent/fuel/diesel, max_fuel * 0.5)
	fuel = get_cyberpunk_clean_fuel_amount()

/obj/vehicle/ridden/cyberpunk/avi/automated/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(avi_loaded_icon_state && (arrived in avi_cargo))
		icon_state = avi_loaded_icon_state

/obj/vehicle/ridden/cyberpunk/avi/automated/Exited(atom/movable/gone, direction)
	. = ..()
	if(!avi_loaded_icon_state || !(gone in avi_cargo))
		return
	for(var/atom/movable/cargo as anything in avi_cargo)
		if(cargo != gone && !QDELETED(cargo) && cargo.loc == src)
			return
	icon_state = "delivery_drone"

/obj/vehicle/ridden/cyberpunk/avi/automated/delivery_drone
	name = "дрон-доставщик"
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/delivery_drone.dmi'
	icon_state = "delivery_drone"
	avi_loaded_icon_state = "delivery_drone_loaded"

/obj/vehicle/ridden/cyberpunk/avi/Destroy(force)
	STOP_PROCESSING(SSobj, src)
	finish_starlight_delivery()
	cyberpunk_avi_cancel_path()
	avi_route_path = null
	avi_route_edge = null
	avi_route_flight_edges = null
	avi_route_rejected = null
	avi_route_destination = null
	avi_route_cruise = null
	avi_route_leg = null
	avi_failed_z_route_origin = null
	for(var/atom/movable/cargo as anything in avi_cargo)
		if(cargo.loc == src)
			cargo.forceMove(get_turf(src))
	avi_pickup_turf = null
	avi_dropoff_turf = null
	avi_exit_turf = null
	avi_cargo = null
	return ..()

/obj/vehicle/ridden/cyberpunk/avi/process(seconds_per_tick)
	if(!avi_state)
		if(avi_route_request)
			cyberpunk_avi_cancel_path()
		QDEL_NULL(freight_move_loop)
		STOP_PROCESSING(SSobj, src)
		return
	if(world.time > avi_started_at + avi_timeout)
		visible_message(span_warning("[src] aborts its route and leaves the area."))
		qdel(src)
		return
	switch(avi_state)
		if("pickup")
			if(advance_avi_route(avi_pickup_turf))
				return
			if(get_turf(src) != avi_pickup_turf)
				return
			cyberpunk_avi_load_cargo()
			if(!length(avi_cargo))
				qdel(src)
				return
			avi_state = "dropoff"
			if(cyberpunk_route_corporation_id == CYBERPUNK_CORP_STARLIGHT)
				SScyberpunk_corporations.record_starlight_vehicle_use(src)
		if("dropoff")
			if(advance_avi_route(avi_dropoff_turf))
				return
			if(get_turf(src) != avi_dropoff_turf)
				return
			cyberpunk_avi_unload_cargo()
			avi_exit_turf = cyberpunk_avi_find_exit_turf(avi_dropoff_turf)
			avi_state = avi_exit_turf ? "exit" : "despawn"
		if("exit")
			if(advance_avi_route(avi_exit_turf))
				return
			qdel(src)
		if("despawn")
			qdel(src)

/obj/vehicle/ridden/cyberpunk/avi/proc/start_cyberpunk_avi_delivery(atom/pickup, atom/dropoff, list/cargo_atoms)
	avi_pickup_turf = get_turf(pickup)
	avi_dropoff_turf = get_turf(dropoff)
	if(!avi_pickup_turf || !avi_dropoff_turf)
		return FALSE
	avi_cargo = list()
	for(var/atom/movable/cargo as anything in cargo_atoms)
		if(cargo && !QDELETED(cargo))
			avi_cargo += cargo
	if(!length(avi_cargo))
		return FALSE
	avi_started_at = world.time
	avi_state = "pickup"
	if(freight_step_delay)
		if(start_cyberpunk_freight_loop())
			return TRUE
		avi_state = null
		avi_cargo.Cut()
		return FALSE
	START_PROCESSING(SSobj, src)
	return TRUE

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_load_cargo()
	for(var/atom/movable/cargo as anything in avi_cargo.Copy())
		if(QDELETED(cargo))
			avi_cargo -= cargo
			continue
		if(cargo.z != z || get_dist(cargo, src) > 1 || !isturf(cargo.loc) || cargo.anchored)
			avi_cargo -= cargo
			continue
		cargo.forceMove(src)
	var/loading_message = cyberpunk_staff_flight ? "[src] принимает пассажира." : "[src] secures its cargo."
	visible_message(span_notice(loading_message))

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_unload_cargo()
	if(get_turf(src) != avi_dropoff_turf)
		return FALSE
	var/list/delivered_cargo = list()
	for(var/atom/movable/cargo as anything in avi_cargo.Copy())
		if(QDELETED(cargo))
			avi_cargo -= cargo
			continue
		if(cargo.loc == src)
			cargo.forceMove(avi_dropoff_turf)
			if(cyberpunk_staff_unload_ore && isliving(cargo))
				var/mob/living/miner = cargo
				for(var/obj/item/stack/ore/batch in miner.held_items.Copy())
					miner.dropItemToGround(batch)
			if(cyberpunk_route_corporation_id == CYBERPUNK_CORP_STARLIGHT)
				SScyberpunk_corporations.record_starlight_delivered_cargo(cargo)
			delivered_cargo += cargo
	avi_cargo.Cut()
	finish_starlight_delivery(delivered_cargo)
	var/unloading_message = cyberpunk_staff_flight ? "[src] высаживает пассажира." : "[src] unloads its cargo."
	visible_message(span_notice(unloading_message))
	return TRUE

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_cancel_path()
	avi_route_generation++
	avi_route_request?.cancel()
	avi_route_request = null
	avi_route_pending = FALSE

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_step_towards(turf/target)
	var/turf/current = get_turf(src)
	if(!current || !target || current == target)
		if(avi_route_request)
			cyberpunk_avi_cancel_path()
		return FALSE
	if(avi_route_destination != target)
		cyberpunk_avi_cancel_path()
		avi_route_destination = target
		avi_route_cruise = null
		avi_route_climb_attempted = FALSE
		avi_route_path = null
		avi_route_edge = null
		avi_route_flight_edges = null
		avi_route_rejected = null
		avi_route_leg = null
		avi_failed_z_route_origin = null
		COOLDOWN_RESET(src, avi_blocked_route_retry)
	if(current == avi_route_cruise)
		avi_route_cruise = null
		avi_route_edge = null
		avi_route_flight_edges = null
		avi_route_rejected = null
		avi_route_leg = null
	var/turf/path_target = avi_route_cruise || target
	if(avi_route_pending)
		var/datum/pathfind/jps/cyberpunk_avi/request = avi_route_request
		if(request)
			if(current != request.start)
				cyberpunk_avi_cancel_path()
				return TRUE
			var/result = request.search_step()
			if(result == PATHFIND_STEP_PAUSED)
				return TRUE
			var/finish_started = TICK_USAGE_REAL
			if(result)
				request.finished()
			else
				request.early_exit()
			cyberpunk_avi_horizontal_budget(TICK_USAGE_TO_MS(finish_started))
		return TRUE
	if(length(avi_route_path))
		var/turf/next = avi_route_path[1]
		if(next?.z == current.z && get_dist(current, next) <= 1 && cyberpunk_avi_can_occupy(next))
			Move(next, get_dir(src, next))
			if(get_turf(src) == next)
				avi_route_path.Cut(1, 2)
			else
				avi_route_path = null
				avi_route_leg = null
				COOLDOWN_START(src, avi_blocked_route_retry, 1 SECONDS)
		else
			avi_route_path = null
			avi_route_leg = null
			COOLDOWN_START(src, avi_blocked_route_retry, 1 SECONDS)
		return TRUE
	if(!COOLDOWN_FINISHED(src, avi_blocked_route_retry))
		return TRUE
	if(avi_route_edge && current == avi_route_leg)
		var/turf/exit = avi_route_edge["exit"]
		var/direction = avi_route_edge["up"] ? UP : DOWN
		if(!cyberpunk_avi_can_occupy(exit) || !can_z_move(direction, current, exit, z_move_flags = ZMOVE_FLIGHT_FLAGS) || !zMove(direction, exit, z_move_flags = ZMOVE_FLIGHT_FLAGS))
			LAZYSET(avi_route_rejected, cyberpunk_service_z_edge_key(avi_route_edge), TRUE)
			COOLDOWN_START(src, avi_blocked_route_retry, 1 SECONDS)
		else
			avi_route_flight_edges = null
			avi_route_rejected = null
		avi_route_edge = null
		avi_route_leg = null
		return TRUE
	var/available_ms = cyberpunk_avi_horizontal_budget()
	if(available_ms <= 0)
		return TRUE
	avi_route_leg = path_target
	if(current.z != path_target.z)
		if(current == avi_failed_z_route_origin && !COOLDOWN_FINISHED(src, avi_z_route_retry))
			return TRUE
		if(isnull(avi_route_flight_edges))
			avi_route_flight_edges = list()
			var/list/scanned = list()
			cyberpunk_service_flight_edges(src, current, avi_route_flight_edges, scanned)
			cyberpunk_service_flight_edges(src, path_target, avi_route_flight_edges, scanned)
		avi_route_edge ||= cyberpunk_service_z_next_edge(current, path_target, avi_route_flight_edges, avi_route_rejected)
		if(!avi_route_edge)
			// Give the passages time to reopen before retrying the full search.
			avi_route_flight_edges = null
			avi_route_rejected = null
			avi_failed_z_route_origin = current
			COOLDOWN_START(src, avi_z_route_retry, 5 SECONDS)
			return TRUE
		avi_failed_z_route_origin = null
		avi_route_leg = avi_route_edge["entry"]
		if(current == avi_route_leg)
			return TRUE
	var/lookup_started = TICK_USAGE_REAL
	var/turf/segment = cyberpunk_avi_segment_target(current, avi_route_leg)
	var/list/direct = cyberpunk_avi_direct_path(current, segment, available_ms - TICK_USAGE_TO_MS(lookup_started))
	var/lookup_ms = TICK_USAGE_TO_MS(lookup_started)
	cyberpunk_avi_horizontal_budget(lookup_ms)
	var/list/sample = cyberpunk_avi_record_route(current, segment, lookup_ms)
	if(length(direct))
		avi_route_path = direct
		if(sample)
			sample["result"] = "direct"
			sample["length"] = length(direct)
		return TRUE
	if(cyberpunk_avi_horizontal_budget() <= 0)
		if(sample)
			sample["result"] = "deferred"
		return TRUE

	var/setup_started = TICK_USAGE_REAL
	avi_route_pending = TRUE
	var/datum/pathfind/jps/cyberpunk_avi/request = new
	request.sample = sample
	request.samples = sample ? SSprofiler.cyberpunk_avi_route_samples : null
	avi_route_request = request
	var/list/datum/callback/on_path = list(CALLBACK(src, PROC_REF(cyberpunk_avi_path_ready), ++avi_route_generation))
	request.setup(src, null, 28, FALSE, null, on_path, segment, 0, TRUE, DIAGONAL_REMOVE_CLUNKY)
	if(!cyberpunk_avi_can_occupy(segment) || !request.start())
		if(sample)
			sample["result"] = "rejected"
		request.cancel()
		cyberpunk_avi_path_ready(avi_route_generation, null)
	var/setup_ms = TICK_USAGE_TO_MS(setup_started)
	cyberpunk_avi_horizontal_budget(setup_ms)
	if(sample)
		sample["lookup_ms"] += setup_ms
	return TRUE

/// Use short horizontal segments even when the delivery destination is across the city.
/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_segment_target(turf/origin, turf/goal)
	var/distance = get_dist(origin, goal)
	if(distance <= 16)
		return goal
	var/turf/first_candidate
	for(var/step in 16 to 9 step -1)
		var/x = round(origin.x + (goal.x - origin.x) * step / distance + 0.5)
		var/y = round(origin.y + (goal.y - origin.y) * step / distance + 0.5)
		var/turf/candidate = locate(x, y, origin.z)
		first_candidate ||= candidate
		if(cyberpunk_avi_can_occupy(candidate))
			return candidate
	return first_candidate

/// A straight flight takes real, validated movement steps. Keep the usable prefix if a tile is blocked.
/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_direct_path(turf/origin, turf/goal, available_ms)
	if(!goal || origin == goal || origin.z != goal.z)
		return null
	var/list/route = list()
	var/distance = get_dist(origin, goal)
	var/datum/can_pass_info/pass_info = new(src)
	var/turf/from = origin
	var/started = TICK_USAGE_REAL
	for(var/step in 1 to min(distance, 16))
		if(TICK_USAGE_TO_MS(started) >= available_ms)
			break
		var/x = round(origin.x + (goal.x - origin.x) * step / distance + 0.5)
		var/y = round(origin.y + (goal.y - origin.y) * step / distance + 0.5)
		var/turf/next = locate(x, y, origin.z)
		if(!cyberpunk_avi_can_occupy(next) || !CAN_STEP(from, next, FALSE, pass_info, null))
			break
		var/direction = get_dir(from, next)
		if(ISDIAGONALDIR(direction))
			var/turf/vertical_step = get_step(from, direction & (NORTH | SOUTH))
			if(!cyberpunk_avi_can_occupy(vertical_step) || !CAN_STEP(from, vertical_step, FALSE, pass_info, null) || !CAN_STEP(vertical_step, next, FALSE, pass_info, null))
				break
		route += next
		from = next
	qdel(pass_info)
	return route

/// Share a cooperative time budget across the horizontal navigation of all automated aircraft.
/proc/cyberpunk_avi_horizontal_budget(used_ms = 0)
	var/static/budget_tick
	var/static/spent_ms = 0
	if(budget_tick != world.time)
		budget_tick = world.time
		spent_ms = 0
	if(used_ms > 0)
		spent_ms += used_ms
		var/list/ticks = SSprofiler.cyberpunk_avi_route_ticks
		if(islist(ticks))
			ticks["[budget_tick]"] = spent_ms
	return 1.5 - spent_ms

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_record_route(turf/origin, turf/segment, lookup_ms)
	var/list/samples = SSprofiler.cyberpunk_avi_route_samples
	if(!islist(samples) || !segment || length(samples) >= 512)
		return null
	var/list/sample = list(
		"aircraft" = "[type]",
		"stage" = avi_state,
		"from" = list(origin.x, origin.y, origin.z),
		"to" = list(segment.x, segment.y, segment.z),
		"submitted_at_ds" = world.time,
		"lookup_ms" = lookup_ms,
		"search_ms" = 0,
		"scan_steps" = 0,
		"result" = "queued",
	)
	samples += list(sample)
	return sample

/// An aircraft advances this search on its movement updates, with no global JPS queue entry.
/datum/pathfind/jps/cyberpunk_avi
	var/scan_steps_total = 0
	var/slice_started
	var/slice_budget_ms
	var/list/sample
	var/list/samples

/datum/pathfind/jps/cyberpunk_avi/search_step()
	if(scan_steps_total >= 192)
		return TRUE
	slice_budget_ms = cyberpunk_avi_horizontal_budget()
	if(slice_budget_ms <= 0 || TICK_CHECK)
		return PATHFIND_STEP_PAUSED
	slice_started = TICK_USAGE_REAL
	. = ..()
	var/used_ms = TICK_USAGE_TO_MS(slice_started)
	cyberpunk_avi_horizontal_budget(used_ms)
	scan_steps_total += scanned_tiles
	if(sample && samples == SSprofiler.cyberpunk_avi_route_samples)
		sample["search_ms"] += used_ms
		sample["scan_steps"] = scan_steps_total
	if(. == PATHFIND_STEP_PAUSED && scan_steps_total >= 192)
		return TRUE

/datum/pathfind/jps/cyberpunk_avi/scan_should_pause()
	return ..() || scan_steps_total + scanned_tiles >= 192 || TICK_USAGE_TO_MS(slice_started) >= slice_budget_ms

/datum/pathfind/jps/cyberpunk_avi/cancel()
	if(sample && samples == SSprofiler.cyberpunk_avi_route_samples && sample["result"] == "queued")
		sample["result"] = "cancelled"
	return ..()

/datum/pathfind/jps/cyberpunk_avi/hand_back(list/value)
	if(sample && samples == SSprofiler.cyberpunk_avi_route_samples)
		if(sample["result"] == "queued")
			if(length(value))
				sample["result"] = "found"
			else
				sample["result"] = scan_steps_total >= 192 ? "scan_limit" : "no_path"
		sample["length"] = length(value)
		sample["latency_ms"] = (world.time - sample["submitted_at_ds"]) * 100
	sample = null
	samples = null
	return ..()

/obj/vehicle/ridden/cyberpunk/avi/proc/advance_avi_route(turf/target)
	if(throwing)
		return TRUE
	var/turf/before = get_turf(src)
	var/advanced = cyberpunk_avi_step_towards(target)
	if(advanced && !freight_step_delay && animate_movement != NO_STEPS && get_turf(src) != before && spend_starlight_extra_route_step())
		cyberpunk_avi_step_towards(target)
	return advanced

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_path_ready(generation, list/path)
	if(QDELETED(src) || generation != avi_route_generation || !avi_route_pending)
		return
	avi_route_request = null
	avi_route_pending = FALSE
	avi_route_path = path
	if(length(path))
		return
	if(avi_route_edge)
		LAZYSET(avi_route_rejected, cyberpunk_service_z_edge_key(avi_route_edge), TRUE)
		avi_route_edge = null
		COOLDOWN_START(src, avi_blocked_route_retry, 1 SECONDS)
		return
	if(!avi_route_cruise && !avi_route_climb_attempted && avi_route_destination?.z == z)
		avi_route_climb_attempted = TRUE
		var/turf/cruise_target = get_step_multiz(avi_route_destination, UP)
		if(cyberpunk_avi_can_occupy(cruise_target))
			avi_route_cruise = cruise_target
			avi_route_leg = null
			return
	// Before retrying the same search, give the obstruction time to clear.
	COOLDOWN_START(src, avi_blocked_route_retry, 5 SECONDS)

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_try_move_or_climb(turf/target)
	if(target?.z == z && get_dist(src, target) <= 1 && cyberpunk_avi_can_occupy(target))
		return Move(target, get_dir(src, target))
	if(!target)
		return FALSE
	var/turf/current = get_turf(src)
	var/turf/above = get_step_multiz(current, UP)
	if(cyberpunk_avi_can_occupy(above) && can_z_move(UP, current, above, z_move_flags = ZMOVE_FLIGHT_FLAGS))
		return zMove(UP, above, z_move_flags = ZMOVE_FLIGHT_FLAGS)
	return FALSE

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_can_occupy(turf/target)
	if(!target || target.density || isclosedturf(target))
		return FALSE
	for(var/atom/movable/content as anything in target)
		if(content == src || content.loc == src)
			continue
		if(content.density)
			return FALSE
	return TRUE

/obj/vehicle/ridden/cyberpunk/avi/proc/cyberpunk_avi_find_exit_turf(turf/origin)
	if(!origin)
		return null
	var/target_z = origin.z
	for(var/connected_z in SSmapping.get_connected_levels(origin.z))
		target_z = max(target_z, connected_z)
	var/list/candidates = list()
	for(var/turf/candidate in range(20, locate(origin.x, origin.y, target_z)))
		if(get_dist(candidate, locate(origin.x, origin.y, target_z)) < 18)
			continue
		if(cyberpunk_avi_can_occupy(candidate))
			candidates += candidate
	return length(candidates) ? pick(candidates) : locate(origin.x, origin.y, target_z)

/obj/vehicle/ridden/cyberpunk/cargo
	name = "Starlight cargo mule"
	desc = "A slow modular cargo rideable with stronger body parts."
	icon = 'icons/mob/silicon/aibots.dmi'
	icon_state = "mulebot1"
	freight_step_delay = 1.5 SECONDS
	max_fuel = 240
	fuel = 240
	base_move_delay = 1.8
	base_collision_damage = 12
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/cargo_truck
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/heavy
	var/mule_state = null
	var/turf/mule_pickup_turf
	var/turf/mule_dropoff_turf
	var/turf/mule_exit_turf
	var/list/mule_cargo = list()
	var/mule_started_at = 0
	var/mule_timeout = 5 MINUTES

/obj/vehicle/ridden/cyberpunk/cargo/Destroy(force)
	STOP_PROCESSING(SSobj, src)
	finish_starlight_delivery()
	for(var/atom/movable/cargo as anything in mule_cargo)
		if(cargo.loc == src)
			cargo.forceMove(get_turf(src))
	mule_pickup_turf = null
	mule_dropoff_turf = null
	mule_exit_turf = null
	mule_cargo = null
	return ..()

/obj/vehicle/ridden/cyberpunk/cargo/process(seconds_per_tick)
	if(!mule_state)
		QDEL_NULL(freight_move_loop)
		STOP_PROCESSING(SSobj, src)
		return
	if(world.time > mule_started_at + mule_timeout)
		visible_message(span_warning("[src] aborts its route and leaves."))
		qdel(src)
		return
	if(throwing)
		return
	switch(mule_state)
		if("pickup")
			if(advance_mule_route(mule_pickup_turf))
				return
			if(get_turf(src) != mule_pickup_turf)
				return
			cyberpunk_mule_load_cargo()
			if(!length(mule_cargo))
				qdel(src)
				return
			mule_state = "dropoff"
			if(cyberpunk_route_corporation_id == CYBERPUNK_CORP_STARLIGHT)
				SScyberpunk_corporations.record_starlight_vehicle_use(src)
		if("dropoff")
			if(advance_mule_route(mule_dropoff_turf))
				return
			if(get_turf(src) != mule_dropoff_turf)
				return
			cyberpunk_mule_unload_cargo()
			mule_exit_turf = cyberpunk_mule_find_exit_turf(mule_dropoff_turf)
			mule_state = mule_exit_turf ? "exit" : "despawn"
		if("exit")
			if(advance_mule_route(mule_exit_turf))
				return
			qdel(src)
		if("despawn")
			qdel(src)

/obj/vehicle/ridden/cyberpunk/cargo/proc/start_cyberpunk_mule_delivery(atom/pickup, atom/dropoff, list/cargo_atoms)
	mule_pickup_turf = get_turf(pickup)
	mule_dropoff_turf = get_turf(dropoff)
	if(!mule_pickup_turf || !mule_dropoff_turf)
		return FALSE
	mule_cargo = list()
	for(var/atom/movable/cargo_atom as anything in cargo_atoms)
		if(cargo_atom && !QDELETED(cargo_atom))
			mule_cargo += cargo_atom
	if(!length(mule_cargo))
		return FALSE
	mule_started_at = world.time
	mule_state = "pickup"
	if(start_cyberpunk_freight_loop())
		return TRUE
	mule_state = null
	mule_cargo.Cut()
	return FALSE

/obj/vehicle/ridden/cyberpunk/cargo/proc/cyberpunk_mule_load_cargo()
	for(var/atom/movable/cargo_atom as anything in mule_cargo.Copy())
		if(QDELETED(cargo_atom))
			mule_cargo -= cargo_atom
			continue
		if(cargo_atom.z != z || get_dist(cargo_atom, src) > 1 || !isturf(cargo_atom.loc) || cargo_atom.anchored)
			mule_cargo -= cargo_atom
			continue
		cargo_atom.forceMove(src)
	visible_message(span_notice("[src] secures its cargo."))

/obj/vehicle/ridden/cyberpunk/cargo/proc/cyberpunk_mule_unload_cargo()
	if(get_turf(src) != mule_dropoff_turf)
		return FALSE
	var/list/delivered_cargo = list()
	for(var/atom/movable/cargo_atom as anything in mule_cargo.Copy())
		if(QDELETED(cargo_atom))
			mule_cargo -= cargo_atom
			continue
		if(cargo_atom.loc == src)
			cargo_atom.forceMove(mule_dropoff_turf)
			if(cyberpunk_route_corporation_id == CYBERPUNK_CORP_STARLIGHT)
				SScyberpunk_corporations.record_starlight_delivered_cargo(cargo_atom)
			delivered_cargo += cargo_atom
	mule_cargo.Cut()
	finish_starlight_delivery(delivered_cargo)
	visible_message(span_notice("[src] unloads its cargo."))

/obj/vehicle/ridden/cyberpunk/cargo/proc/cyberpunk_mule_step_towards(turf/target)
	if(!target || get_turf(src) == target)
		return FALSE
	if(z != target.z)
		return FALSE
	var/step_dir = get_dir(src, target)
	if(cyberpunk_mule_try_move(get_step(src, step_dir)))
		return TRUE
	for(var/side_dir as anything in list(turn(step_dir, 45), turn(step_dir, -45), turn(step_dir, 90), turn(step_dir, -90)))
		if(cyberpunk_mule_try_move(get_step(src, side_dir)))
			return TRUE
	return FALSE

/obj/vehicle/ridden/cyberpunk/cargo/proc/advance_mule_route(turf/target)
	return cyberpunk_mule_step_towards(target)

/obj/vehicle/ridden/cyberpunk/var/starlight_route_step_credit = 0
/obj/vehicle/ridden/cyberpunk/var/cyberpunk_route_corporation_id
/obj/vehicle/ridden/cyberpunk/var/cyberpunk_priority_delivery = FALSE

/// Opted-in freight vehicles only run this loop during an active delivery.
/obj/vehicle/ridden/cyberpunk/var/freight_step_delay = 0
/obj/vehicle/ridden/cyberpunk/var/datum/move_loop/cyberpunk_freight/freight_move_loop

/obj/vehicle/ridden/cyberpunk/proc/get_starlight_route_speed_multiplier()
	if(cyberpunk_route_corporation_id != CYBERPUNK_CORP_STARLIGHT)
		return 1
	return get_starlight_archive_speed_multiplier() + (cyberpunk_priority_delivery ? 0.25 : 0)

/obj/vehicle/ridden/cyberpunk/proc/start_cyberpunk_freight_loop()
	freight_move_loop = GLOB.move_manager.add_to_loop(src, SSmovement, /datum/move_loop/cyberpunk_freight, MOVEMENT_DEFAULT_PRIORITY, MOVEMENT_LOOP_START_FAST | MOVEMENT_LOOP_IGNORE_GLIDE, null, freight_step_delay)
	return !isnull(freight_move_loop)

/datum/move_loop/cyberpunk_freight
	/// Carry fractional ticks forward so small route bonuses still change the average speed.
	var/step_rounding_credit = 0

/datum/move_loop/cyberpunk_freight/move()
	var/obj/vehicle/ridden/cyberpunk/vehicle = moving
	var/atom/old_loc = vehicle.loc
	var/step_delay = max(world.tick_lag, vehicle.freight_step_delay / vehicle.get_starlight_route_speed_multiplier())
	set_delay(CEILING(step_delay - step_rounding_credit, world.tick_lag))
	step_rounding_credit = clamp(step_rounding_credit + delay - step_delay, 0, world.tick_lag)
	vehicle.set_glide_size(DELAY_TO_GLIDE_SIZE(delay))
	vehicle.process(delay * 0.1)
	return !QDELETED(vehicle) && vehicle.loc != old_loc ? MOVELOOP_SUCCESS : MOVELOOP_FAILURE

/obj/vehicle/ridden/cyberpunk/proc/spend_starlight_extra_route_step()
	var/bonus = get_starlight_route_speed_multiplier() - 1
	if(bonus <= 0)
		starlight_route_step_credit = 0
		return FALSE
	starlight_route_step_credit += bonus
	if(starlight_route_step_credit < 1)
		return FALSE
	starlight_route_step_credit -= 1
	return TRUE

/obj/vehicle/ridden/cyberpunk/cargo/proc/cyberpunk_mule_try_move(turf/target)
	if(target?.z != z || get_dist(src, target) > 1 || !cyberpunk_mule_can_occupy(target))
		return FALSE
	return Move(target, get_dir(src, target))

/obj/vehicle/ridden/cyberpunk/cargo/proc/cyberpunk_mule_can_occupy(turf/target)
	if(!target || target.density || isclosedturf(target) || isspaceturf(target))
		return FALSE
	for(var/atom/movable/content as anything in target)
		if(content == src || content.loc == src)
			continue
		if(content.density)
			return FALSE
	return TRUE

/obj/vehicle/ridden/cyberpunk/cargo/proc/cyberpunk_mule_find_exit_turf(turf/origin)
	if(!origin)
		return null
	var/list/candidates = list()
	for(var/turf/candidate in range(20, origin))
		if(get_dist(candidate, origin) < 18)
			continue
		if(cyberpunk_mule_can_occupy(candidate))
			candidates += candidate
	return length(candidates) ? pick(candidates) : null

/obj/effect/temp_visual/cyberpunk_vehicle_skid
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	layer = BELOW_MOB_LAYER
	duration = 1.2 SECONDS
	randomdir = TRUE
	color = "#202020"
	alpha = 130

/obj/effect/temp_visual/cyberpunk_vehicle_dust
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	layer = BELOW_MOB_LAYER
	duration = 0.8 SECONDS
	randomdir = TRUE
	color = "#b7a47a"
	alpha = 90

/datum/design/cyberpunk_vehicle_part
	name = "Starlight Vehicle Part"
	id = "starlight_vehicle_part"
	build_type = AUTOLATHE | PROTOLATHE | MECHFAB | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part
	category = list(
		RND_CATEGORY_INITIAL,
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_MOUNTS,
		RND_CATEGORY_MECHFAB_EQUIPMENT + RND_SUBCATEGORY_MECHFAB_EQUIPMENT_MISC,
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/cyberpunk_vehicle_part/hull
	name = "Starlight Compact Chassis"
	id = "starlight_hull_compact"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull

/datum/design/cyberpunk_vehicle_part/hull/microbike
	name = "Starlight Microbike Frame"
	id = "starlight_hull_microbike"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/microbike

/datum/design/cyberpunk_vehicle_part/hull/bike
	name = "Starlight Bike Frame"
	id = "starlight_hull_bike"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike

/datum/design/cyberpunk_vehicle_part/hull/large_car
	name = "Starlight Large Car Chassis"
	id = "starlight_hull_large_car"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 1.5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car

/datum/design/cyberpunk_vehicle_part/hull/minivan
	name = "Starlight Minivan Chassis"
	id = "starlight_hull_minivan"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/minivan

/datum/design/cyberpunk_vehicle_part/hull/cargo_minivan
	name = "Starlight Cargo Minivan Chassis"
	id = "starlight_hull_cargo_minivan"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 11, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 1.5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/cargo_minivan

/datum/design/cyberpunk_vehicle_part/hull/bus
	name = "Starlight Bus Chassis"
	id = "starlight_hull_bus"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 14, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bus

/datum/design/cyberpunk_vehicle_part/hull/cargo_truck
	name = "Starlight Cargo Truck Chassis"
	id = "starlight_hull_cargo_truck"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 16, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/cargo_truck

/datum/design/cyberpunk_vehicle_part/hull/apc
	name = "Starlight APC Hull"
	id = "starlight_hull_apc"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 18, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/apc

/datum/design/cyberpunk_vehicle_part/hull/tank
	name = "Starlight Tank Hull"
	id = "starlight_hull_tank"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 20, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 6, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/tank

/datum/design/cyberpunk_vehicle_part/hull/sport_compact
	name = "Starlight Sport Compact Chassis"
	id = "starlight_hull_sport_compact"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/sport_compact

/datum/design/cyberpunk_vehicle_part/hull/utility_compact
	name = "Starlight Utility Compact Chassis"
	id = "starlight_hull_utility_compact"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/utility_compact

/datum/design/cyberpunk_vehicle_part/hull/armored_compact
	name = "Starlight Armored Compact Chassis"
	id = "starlight_hull_armored_compact"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/armored_compact

/datum/design/cyberpunk_vehicle_part/hull/pursuit_bike
	name = "Starlight Pursuit Bike Frame"
	id = "starlight_hull_pursuit_bike"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike/pursuit

/datum/design/cyberpunk_vehicle_part/hull/courier_bike
	name = "Starlight Courier Bike Frame"
	id = "starlight_hull_courier_bike"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike/courier

/datum/design/cyberpunk_vehicle_part/hull/executive
	name = "Starlight Executive Sedan Chassis"
	id = "starlight_hull_executive"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car/executive

/datum/design/cyberpunk_vehicle_part/hull/interceptor
	name = "Starlight Interceptor Chassis"
	id = "starlight_hull_interceptor"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 1.5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car/interceptor

/datum/design/cyberpunk_vehicle_part/drivetrain
	name = "Starlight Street Suspension"
	id = "starlight_drivetrain_street"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain

/datum/design/cyberpunk_vehicle_part/drivetrain/offroad
	name = "Starlight Off-Road Suspension"
	id = "starlight_drivetrain_offroad"
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad

/datum/design/cyberpunk_vehicle_part/drivetrain/tracks
	name = "Starlight Tracked Running Gear"
	id = "starlight_drivetrain_tracks"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks

/datum/design/cyberpunk_vehicle_part/drivetrain/legs
	name = "Starlight Walker Legs"
	id = "starlight_drivetrain_legs"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/legs

/datum/design/cyberpunk_vehicle_part/drivetrain/grav
	name = "Starlight Gravitic Drive"
	id = "starlight_drivetrain_grav"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav

/datum/design/cyberpunk_vehicle_part/drivetrain/flight_nozzles
	name = "Starlight Flight Nozzles"
	id = "starlight_drivetrain_flight_nozzles"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles

/datum/design/cyberpunk_vehicle_part/drivetrain/race_street
	name = "Starlight Race Street Suspension"
	id = "starlight_drivetrain_race_street"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/race_street

/datum/design/cyberpunk_vehicle_part/drivetrain/comfort_street
	name = "Starlight Comfort Street Suspension"
	id = "starlight_drivetrain_comfort_street"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/comfort_street

/datum/design/cyberpunk_vehicle_part/drivetrain/rally
	name = "Starlight Rally Suspension"
	id = "starlight_drivetrain_rally"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad/rally

/datum/design/cyberpunk_vehicle_part/drivetrain/crawler
	name = "Starlight Crawler Suspension"
	id = "starlight_drivetrain_crawler"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad/crawler

/datum/design/cyberpunk_vehicle_part/drivetrain/light_tracks
	name = "Starlight Light Tracks"
	id = "starlight_drivetrain_light_tracks"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks/light

/datum/design/cyberpunk_vehicle_part/drivetrain/industrial_tracks
	name = "Starlight Industrial Tracks"
	id = "starlight_drivetrain_industrial_tracks"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks/industrial

/datum/design/cyberpunk_vehicle_part/drivetrain/sport_grav
	name = "Starlight Sport Gravitic Drive"
	id = "starlight_drivetrain_sport_grav"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav/sport

/datum/design/cyberpunk_vehicle_part/drivetrain/stable_grav
	name = "Starlight Stabilized Gravitic Drive"
	id = "starlight_drivetrain_stable_grav"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav/stable

/datum/design/cyberpunk_vehicle_part/drivetrain/lift_nozzles
	name = "Starlight Lift Nozzles"
	id = "starlight_drivetrain_lift_nozzles"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/lift

/datum/design/cyberpunk_vehicle_part/drivetrain/vector_nozzles
	name = "Starlight Vector Nozzles"
	id = "starlight_drivetrain_vector_nozzles"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/vector

/datum/design/cyberpunk_vehicle_part/engine
	name = "Starlight Electric Engine"
	id = "starlight_engine_electric"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine

/datum/design/cyberpunk_vehicle_part/engine/battery
	name = "Starlight Removable-Cell Engine"
	id = "starlight_engine_battery"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery

/datum/design/cyberpunk_vehicle_part/engine/combustion
	name = "Starlight Combustion Engine"
	id = "starlight_engine_combustion"
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion

/datum/design/cyberpunk_vehicle_part/engine/performance
	name = "Starlight Performance Engine"
	id = "starlight_engine_performance"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance

/datum/design/cyberpunk_vehicle_part/engine/heavy
	name = "Starlight Heavy Engine"
	id = "starlight_engine_heavy"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy

/datum/design/cyberpunk_vehicle_part/engine/electric_efficiency
	name = "Starlight Efficient Electric Engine"
	id = "starlight_engine_electric_efficiency"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/electric_efficiency

/datum/design/cyberpunk_vehicle_part/engine/electric_torque
	name = "Starlight Torque Electric Engine"
	id = "starlight_engine_electric_torque"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/electric_torque

/datum/design/cyberpunk_vehicle_part/engine/battery_high_output
	name = "Starlight High-Output Cell Engine"
	id = "starlight_engine_battery_high_output"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery/high_output

/datum/design/cyberpunk_vehicle_part/engine/battery_long_range
	name = "Starlight Long-Range Cell Engine"
	id = "starlight_engine_battery_long_range"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery/long_range

/datum/design/cyberpunk_vehicle_part/engine/combustion_diesel
	name = "Starlight Diesel Combustion Engine"
	id = "starlight_engine_combustion_diesel"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion/diesel

/datum/design/cyberpunk_vehicle_part/engine/combustion_gasoline
	name = "Starlight Gasoline Combustion Engine"
	id = "starlight_engine_combustion_gasoline"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion/gasoline

/datum/design/cyberpunk_vehicle_part/engine/turbo
	name = "Starlight Turbo Performance Engine"
	id = "starlight_engine_turbo"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance/turbo

/datum/design/cyberpunk_vehicle_part/engine/overdrive
	name = "Starlight Overdrive Performance Engine"
	id = "starlight_engine_overdrive"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance/overdrive

/datum/design/cyberpunk_vehicle_part/engine/industrial_heavy
	name = "Starlight Industrial Heavy Engine"
	id = "starlight_engine_industrial_heavy"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy/industrial

/datum/design/cyberpunk_vehicle_part/engine/armored_heavy
	name = "Starlight Armored Heavy Engine"
	id = "starlight_engine_armored_heavy"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy/armored

/datum/design/cyberpunk_vehicle_part/hull/sport_compact/tier2
	name = "Starlight Sport Compact Chassis T2"
	id = "starlight_hull_sport_compact_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/sport_compact/tier2

/datum/design/cyberpunk_vehicle_part/hull/sport_compact/tier3
	name = "Starlight Sport Compact Chassis T3"
	id = "starlight_hull_sport_compact_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/sport_compact/tier3

/datum/design/cyberpunk_vehicle_part/hull/utility_compact/tier2
	name = "Starlight Utility Compact Chassis T2"
	id = "starlight_hull_utility_compact_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/utility_compact/tier2

/datum/design/cyberpunk_vehicle_part/hull/utility_compact/tier3
	name = "Starlight Utility Compact Chassis T3"
	id = "starlight_hull_utility_compact_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 11, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/utility_compact/tier3

/datum/design/cyberpunk_vehicle_part/hull/armored_compact/tier2
	name = "Starlight Armored Compact Chassis T2"
	id = "starlight_hull_armored_compact_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 11, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/armored_compact/tier2

/datum/design/cyberpunk_vehicle_part/hull/armored_compact/tier3
	name = "Starlight Armored Compact Chassis T3"
	id = "starlight_hull_armored_compact_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 13, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 4, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/armored_compact/tier3

/datum/design/cyberpunk_vehicle_part/hull/pursuit_bike/tier2
	name = "Starlight Pursuit Bike Frame T2"
	id = "starlight_hull_pursuit_bike_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike/pursuit/tier2

/datum/design/cyberpunk_vehicle_part/hull/pursuit_bike/tier3
	name = "Starlight Pursuit Bike Frame T3"
	id = "starlight_hull_pursuit_bike_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike/pursuit/tier3

/datum/design/cyberpunk_vehicle_part/hull/courier_bike/tier2
	name = "Starlight Courier Bike Frame T2"
	id = "starlight_hull_courier_bike_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike/courier/tier2

/datum/design/cyberpunk_vehicle_part/hull/courier_bike/tier3
	name = "Starlight Courier Bike Frame T3"
	id = "starlight_hull_courier_bike_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/bike/courier/tier3

/datum/design/cyberpunk_vehicle_part/hull/executive/tier2
	name = "Starlight Executive Sedan Chassis T2"
	id = "starlight_hull_executive_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 11, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car/executive/tier2

/datum/design/cyberpunk_vehicle_part/hull/executive/tier3
	name = "Starlight Executive Sedan Chassis T3"
	id = "starlight_hull_executive_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 13, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car/executive/tier3

/datum/design/cyberpunk_vehicle_part/hull/interceptor/tier2
	name = "Starlight Interceptor Chassis T2"
	id = "starlight_hull_interceptor_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 1.5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car/interceptor/tier2

/datum/design/cyberpunk_vehicle_part/hull/interceptor/tier3
	name = "Starlight Interceptor Chassis T3"
	id = "starlight_hull_interceptor_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 12, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 1.5)
	build_path = /obj/item/cyberpunk_vehicle_part/hull/large_car/interceptor/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/race_street/tier2
	name = "Starlight Race Street Suspension T2"
	id = "starlight_drivetrain_race_street_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/race_street/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/race_street/tier3
	name = "Starlight Race Street Suspension T3"
	id = "starlight_drivetrain_race_street_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/race_street/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/comfort_street/tier2
	name = "Starlight Comfort Street Suspension T2"
	id = "starlight_drivetrain_comfort_street_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/comfort_street/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/comfort_street/tier3
	name = "Starlight Comfort Street Suspension T3"
	id = "starlight_drivetrain_comfort_street_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/comfort_street/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/rally/tier2
	name = "Starlight Rally Suspension T2"
	id = "starlight_drivetrain_rally_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad/rally/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/rally/tier3
	name = "Starlight Rally Suspension T3"
	id = "starlight_drivetrain_rally_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad/rally/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/crawler/tier2
	name = "Starlight Crawler Suspension T2"
	id = "starlight_drivetrain_crawler_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad/crawler/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/crawler/tier3
	name = "Starlight Crawler Suspension T3"
	id = "starlight_drivetrain_crawler_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad/crawler/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/light_tracks/tier2
	name = "Starlight Light Tracks T2"
	id = "starlight_drivetrain_light_tracks_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks/light/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/light_tracks/tier3
	name = "Starlight Light Tracks T3"
	id = "starlight_drivetrain_light_tracks_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks/light/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/industrial_tracks/tier2
	name = "Starlight Industrial Tracks T2"
	id = "starlight_drivetrain_industrial_tracks_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks/industrial/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/industrial_tracks/tier3
	name = "Starlight Industrial Tracks T3"
	id = "starlight_drivetrain_industrial_tracks_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 11, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks/industrial/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/sport_grav/tier2
	name = "Starlight Sport Gravitic Drive T2"
	id = "starlight_drivetrain_sport_grav_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav/sport/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/sport_grav/tier3
	name = "Starlight Sport Gravitic Drive T3"
	id = "starlight_drivetrain_sport_grav_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav/sport/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/stable_grav/tier2
	name = "Starlight Stabilized Gravitic Drive T2"
	id = "starlight_drivetrain_stable_grav_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav/stable/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/stable_grav/tier3
	name = "Starlight Stabilized Gravitic Drive T3"
	id = "starlight_drivetrain_stable_grav_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/grav/stable/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/lift_nozzles/tier2
	name = "Starlight Lift Nozzles T2"
	id = "starlight_drivetrain_lift_nozzles_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/lift/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/lift_nozzles/tier3
	name = "Starlight Lift Nozzles T3"
	id = "starlight_drivetrain_lift_nozzles_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 9, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 3, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/lift/tier3

/datum/design/cyberpunk_vehicle_part/drivetrain/vector_nozzles/tier2
	name = "Starlight Vector Nozzles T2"
	id = "starlight_drivetrain_vector_nozzles_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/vector/tier2

/datum/design/cyberpunk_vehicle_part/drivetrain/vector_nozzles/tier3
	name = "Starlight Vector Nozzles T3"
	id = "starlight_drivetrain_vector_nozzles_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 3, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles/vector/tier3

/datum/design/cyberpunk_vehicle_part/engine/electric_efficiency/tier2
	name = "Starlight Efficient Electric Engine T2"
	id = "starlight_engine_electric_efficiency_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/electric_efficiency/tier2

/datum/design/cyberpunk_vehicle_part/engine/electric_efficiency/tier3
	name = "Starlight Efficient Electric Engine T3"
	id = "starlight_engine_electric_efficiency_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/electric_efficiency/tier3

/datum/design/cyberpunk_vehicle_part/engine/electric_torque/tier2
	name = "Starlight Torque Electric Engine T2"
	id = "starlight_engine_electric_torque_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/electric_torque/tier2

/datum/design/cyberpunk_vehicle_part/engine/electric_torque/tier3
	name = "Starlight Torque Electric Engine T3"
	id = "starlight_engine_electric_torque_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/electric_torque/tier3

/datum/design/cyberpunk_vehicle_part/engine/battery_high_output/tier2
	name = "Starlight High-Output Cell Engine T2"
	id = "starlight_engine_battery_high_output_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery/high_output/tier2

/datum/design/cyberpunk_vehicle_part/engine/battery_high_output/tier3
	name = "Starlight High-Output Cell Engine T3"
	id = "starlight_engine_battery_high_output_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery/high_output/tier3

/datum/design/cyberpunk_vehicle_part/engine/battery_long_range/tier2
	name = "Starlight Long-Range Cell Engine T2"
	id = "starlight_engine_battery_long_range_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery/long_range/tier2

/datum/design/cyberpunk_vehicle_part/engine/battery_long_range/tier3
	name = "Starlight Long-Range Cell Engine T3"
	id = "starlight_engine_battery_long_range_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/battery/long_range/tier3

/datum/design/cyberpunk_vehicle_part/engine/combustion_diesel/tier2
	name = "Starlight Diesel Combustion Engine T2"
	id = "starlight_engine_combustion_diesel_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion/diesel/tier2

/datum/design/cyberpunk_vehicle_part/engine/combustion_diesel/tier3
	name = "Starlight Diesel Combustion Engine T3"
	id = "starlight_engine_combustion_diesel_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion/diesel/tier3

/datum/design/cyberpunk_vehicle_part/engine/combustion_gasoline/tier2
	name = "Starlight Gasoline Combustion Engine T2"
	id = "starlight_engine_combustion_gasoline_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion/gasoline/tier2

/datum/design/cyberpunk_vehicle_part/engine/combustion_gasoline/tier3
	name = "Starlight Gasoline Combustion Engine T3"
	id = "starlight_engine_combustion_gasoline_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/combustion/gasoline/tier3

/datum/design/cyberpunk_vehicle_part/engine/turbo/tier2
	name = "Starlight Turbo Performance Engine T2"
	id = "starlight_engine_turbo_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance/turbo/tier2

/datum/design/cyberpunk_vehicle_part/engine/turbo/tier3
	name = "Starlight Turbo Performance Engine T3"
	id = "starlight_engine_turbo_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/gold = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance/turbo/tier3

/datum/design/cyberpunk_vehicle_part/engine/overdrive/tier2
	name = "Starlight Overdrive Performance Engine T2"
	id = "starlight_engine_overdrive_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance/overdrive/tier2

/datum/design/cyberpunk_vehicle_part/engine/overdrive/tier3
	name = "Starlight Overdrive Performance Engine T3"
	id = "starlight_engine_overdrive_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/gold = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/performance/overdrive/tier3

/datum/design/cyberpunk_vehicle_part/engine/industrial_heavy/tier2
	name = "Starlight Industrial Heavy Engine T2"
	id = "starlight_engine_industrial_heavy_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy/industrial/tier2

/datum/design/cyberpunk_vehicle_part/engine/industrial_heavy/tier3
	name = "Starlight Industrial Heavy Engine T3"
	id = "starlight_engine_industrial_heavy_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy/industrial/tier3

/datum/design/cyberpunk_vehicle_part/engine/armored_heavy/tier2
	name = "Starlight Armored Heavy Engine T2"
	id = "starlight_engine_armored_heavy_t2"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy/armored/tier2

/datum/design/cyberpunk_vehicle_part/engine/armored_heavy/tier3
	name = "Starlight Armored Heavy Engine T3"
	id = "starlight_engine_armored_heavy_t3"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 4, /datum/material/silver = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/engine/heavy/armored/tier3

/datum/design/cyberpunk_vehicle
	name = "Starlight Vehicle Platform"
	id = "starlight_vehicle_platform"
	build_type = MECHFAB | PROTOLATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 12, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/vehicle/sealed/car/cyberpunk
	construction_time = 30 SECONDS
	category = list(
		RND_CATEGORY_MECHFAB_EQUIPMENT + RND_SUBCATEGORY_MECHFAB_EQUIPMENT_MISC,
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_MOUNTS,
	)

/datum/design/cyberpunk_vehicle/ridden
	name = "Starlight Tech Bike"
	id = "starlight_vehicle_tech_bike"
	build_type = NONE
	category = list()
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/vehicle/ridden/cyberpunk

/datum/design/cyberpunk_vehicle/ridden/avi
	name = "Starlight AVI Courier"
	id = "starlight_vehicle_avi_courier"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 14, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2, /datum/material/titanium = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/vehicle/ridden/cyberpunk/avi

/obj/vehicle/ridden/cyberpunk/avi/automated/prison
	name = "тюремный АВИ"
	desc = "Полицейский рейс в колонию строгого режима."
	var/datum/weakref/reservation
	var/mob/living/carbon/human/prisoner
	var/turf/hangar
	var/turf/pad
	var/turf/permanent_cell
	var/in_flight = FALSE
	var/returning = FALSE
	var/obstructions = 0
	can_buckle = FALSE

/obj/vehicle/ridden/cyberpunk/avi/automated/prison/Initialize(mapload)
	. = ..()
	hangar = get_turf(src)
	ADD_TRAIT(src, TRAIT_MOVE_FLYING, INNATE_TRAIT)

/obj/vehicle/ridden/cyberpunk/avi/automated/prison/proc/available()
	return !in_flight && !reservation?.resolve() && loc == hangar && GLOB.cyb_custody_stops["pad"] && GLOB.cyb_custody_stops["perma"]

/obj/vehicle/ridden/cyberpunk/avi/automated/prison/proc/board_prisoner(mob/living/carbon/human/person, mob/living/officer)
	pad = GLOB.cyb_custody_stops["pad"]
	permanent_cell = GLOB.cyb_custody_stops["perma"]
	if(!pad || !permanent_cell || in_flight || loc != hangar || !person.handcuffed || !officer.Adjacent(src) || officer.pulling != person)
		return FALSE
	officer.stop_pulling()
	person.forceMove(src)
	prisoner = person
	avi_cargo += person
	in_flight = TRUE
	returning = FALSE
	obstructions = 0
	visible_message(span_warning("[officer] сажает [person] в тюремный АВИ. Взлёт через пять секунд."))
	to_chat(person, span_userdanger("Приговор за убийство — бессрочное заключение. Рейс в колонию."))
	addtimer(CALLBACK(src, PROC_REF(fly_leg)), 5 SECONDS)
	return TRUE

/// One open flight corridor between the exterior police pad and the test prison.
/obj/vehicle/ridden/cyberpunk/avi/automated/prison/proc/fly_leg()
	if(!in_flight)
		return
	if(!returning && (!prisoner || prisoner.loc != src))
		returning = TRUE
		avi_cargo.Cut()
		prisoner = null
	var/turf/here = get_turf(src)
	var/turf/goal = returning ? hangar : pad
	if(here == goal)
		if(returning)
			in_flight = FALSE
			return
		prisoner.forceMove(pad)
		avi_cargo.Cut()
		prisoner.overlay_fullscreen("cyb_transfer", /atom/movable/screen/fullscreen/flash/black)
		addtimer(CALLBACK(src, PROC_REF(unload)), 1 SECONDS)
		return
	var/moved
	if(!returning && here.z != goal.z)
		moved = zMove(UP, GET_TURF_ABOVE(here), z_move_flags = ZMOVE_FLIGHT_FLAGS)
	else if(returning && here.x == goal.x && here.y == goal.y)
		moved = zMove(DOWN, hangar, z_move_flags = ZMOVE_FLIGHT_FLAGS)
	else
		var/turf/next = get_step(here, get_dir(here, locate(goal.x, goal.y, here.z)))
		if(next && cyberpunk_avi_can_occupy(next))
			moved = Move(next, get_dir(here, next))
	obstructions = moved ? 0 : obstructions + 1
	if(obstructions >= 25)
		if(prisoner && prisoner.loc == src)
			prisoner.forceMove(hangar)
			prisoner.uncuff()
			to_chat(prisoner, span_warning("Рейс прерван. Аварийная высадка."))
		prisoner = null
		avi_cargo.Cut()
		forceMove(hangar)
		in_flight = FALSE
		return
	addtimer(CALLBACK(src, PROC_REF(fly_leg)), 3)

/obj/vehicle/ridden/cyberpunk/avi/automated/prison/proc/unload()
	if(!QDELETED(prisoner))
		prisoner.clear_fullscreen("cyb_transfer", 5)
		if(prisoner.loc == pad)
			prisoner.forceMove(permanent_cell)
			prisoner.uncuff()
			var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(prisoner)
			if(record)
				record.wanted_status = WANTED_PRISONER
				update_matching_security_huds(record.name)
	prisoner = null
	returning = TRUE
	addtimer(CALLBACK(src, PROC_REF(fly_leg)), 2 SECONDS)

/obj/vehicle/ridden/cyberpunk/avi/automated/prison/Destroy(force)
	if(!QDELETED(prisoner))
		prisoner.clear_fullscreen("cyb_transfer")
		if(prisoner.loc == src)
			prisoner.forceMove(get_turf(src))
	prisoner = null
	return ..()


/datum/design/cyberpunk_vehicle/ridden/cargo
	name = "Starlight Cargo Mule"
	id = "starlight_vehicle_cargo_mule"
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 16, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/vehicle/ridden/cyberpunk/cargo
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/cyberpunk_vehicle/microbike
	name = "Starlight Microbike"
	id = "starlight_vehicle_microbike"
	build_path = /obj/vehicle/sealed/car/cyberpunk/microbike

/datum/design/cyberpunk_vehicle/bike
	name = "Starlight Bike"
	id = "starlight_vehicle_bike"
	build_path = /obj/vehicle/sealed/car/cyberpunk/bike

/datum/design/cyberpunk_vehicle/standard_car
	name = "Starlight Standard Car"
	id = "starlight_vehicle_standard_car"
	build_path = /obj/vehicle/sealed/car/cyberpunk/standard_car

/datum/design/cyberpunk_vehicle/large_car
	name = "Starlight Large Car"
	id = "starlight_vehicle_large_car"
	build_path = /obj/vehicle/sealed/car/cyberpunk/large_car

/datum/design/cyberpunk_vehicle/minivan
	name = "Starlight Minivan"
	id = "starlight_vehicle_minivan"
	build_path = /obj/vehicle/sealed/car/cyberpunk/minivan

/datum/design/cyberpunk_vehicle/cargo_minivan
	name = "Starlight Cargo Minivan"
	id = "starlight_vehicle_cargo_minivan"
	build_path = /obj/vehicle/sealed/car/cyberpunk/cargo_minivan

/datum/design/cyberpunk_vehicle/bus
	name = "Starlight Bus"
	id = "starlight_vehicle_bus"
	build_path = /obj/vehicle/sealed/car/cyberpunk/bus

/datum/design/cyberpunk_vehicle/cargo_truck
	name = "Starlight Cargo Truck"
	id = "starlight_vehicle_cargo_truck"
	build_path = /obj/vehicle/sealed/car/cyberpunk/cargo_truck

/datum/design/cyberpunk_vehicle/apc
	name = "Starlight APC"
	id = "starlight_vehicle_apc"
	build_path = /obj/vehicle/sealed/car/cyberpunk/apc

/datum/design/cyberpunk_vehicle/tank
	name = "Starlight Tank"
	id = "starlight_vehicle_tank"
	build_path = /obj/vehicle/sealed/car/cyberpunk/tank

/datum/techweb_node/cyberpunk_vehicle
	id = "starlight_vehicle"
	starting_node = TRUE
	display_name = "Starlight Vehicle Platforms"
	description = "Vehicle hulls, running gear and engines produced by Starlight."
	design_ids = list(
		"starlight_hull_compact",
		"starlight_hull_microbike",
		"starlight_hull_bike",
		"starlight_hull_large_car",
		"starlight_hull_minivan",
		"starlight_hull_cargo_minivan",
		"starlight_hull_bus",
		"starlight_hull_cargo_truck",
		"starlight_hull_apc",
		"starlight_hull_tank",
		"starlight_drivetrain_street",
		"starlight_drivetrain_offroad",
		"starlight_drivetrain_tracks",
		"starlight_drivetrain_legs",
		"starlight_drivetrain_grav",
		"starlight_drivetrain_flight_nozzles",
		"starlight_engine_electric",
		"starlight_engine_combustion",
		"starlight_engine_performance",
		"starlight_engine_heavy",
		"starlight_vehicle_platform",
		"starlight_vehicle_microbike",
		"starlight_vehicle_bike",
		"starlight_vehicle_large_car",
		"starlight_vehicle_minivan",
		"starlight_vehicle_cargo_minivan",
		"starlight_vehicle_bus",
		"starlight_vehicle_cargo_truck",
		"starlight_vehicle_apc",
		"starlight_vehicle_tank",
	)

//CYBERPUNK BUILD - rebuild and delete before release
GLOBAL_LIST_EMPTY(cyberpunk_vehicle_ignition_codes)

/obj/vehicle/sealed/car/cyberpunk
	name = "Starlight Vehicle Platform"
	desc = "A Starlight test platform using a city vehicle body shell."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/car.dmi'
	icon_state = "car_test"
	max_integrity = 220
	max_occupants = 4
	max_drivers = 1
	enter_delay = 1 SECONDS
	escape_time = 0 SECONDS
	key_type = null
	car_traits = NONE
	vehicle_move_delay = 0
	engine_sound = 'sound/vehicles/carrev.ogg'
	engine_sound_length = 2 SECONDS
	light_system = OVERLAY_LIGHT_DIRECTIONAL
	light_range = 6
	light_power = 2
	light_on = FALSE
	var/panel_open = FALSE
	var/list/datum/cyberpunk_vehicle_part/vehicle_parts
	var/fuel = 2000
	var/max_fuel = 2000
	var/max_mechanism_slots = 1
	var/list/installed_mechanisms
	var/list/cyberpunk_exposed_passengers
	var/subpixel_x = 0
	var/subpixel_y = 0
	var/obj/structure/cyberpunk_nomad_body/towed_body
	var/cy_world_px = 0
	var/cy_world_py = 0
	var/cy_velocity_x = 0
	var/cy_velocity_y = 0
	var/cy_accel_x = 0
	var/cy_accel_y = 1
	var/cy_grip_world_x = 0
	var/cy_grip_world_y = 1
	var/cy_forward_x = 0
	var/cy_forward_y = 1
	var/control_x = 0
	var/relative_control = FALSE
	var/relative_control_direction = NONE
	var/control_y = 0
	var/directed_x = 0
	var/directed_y = 0
	var/movement_x = 0
	var/movement_y = 0
	var/grip_x = 0
	var/grip_y = 0
	var/current_speed = 0
	var/last_input_time = 0
	var/base_maneuver = 7
	var/base_acceleration = 120
	var/base_traction = 4
	var/base_grip_switch = 2.5
	var/base_max_speed = 180
	var/base_brake = 70
	var/base_fuel_use = 0.05
	var/parking_speed_threshold = 45
	var/parking_acceleration_multiplier = 0.35
	var/parking_maneuver_multiplier = 0.45
	var/parking_brake_bonus = 0.45
	var/max_pixel_motion_per_tick = 8
	var/max_tile_steps_per_tick = 1
	var/pixel_animation_time = 0.2 SECONDS
	var/cy_smooth_camera_follow = TRUE
	// The opaque body of car_test measures 36x62 pixels around its center.
	var/cy_collision_half_width = 18
	var/cy_collision_half_height = 31
	var/cy_overmap_scale = 1
	/// Speed ceiling in units of terrain grip, so damage, gear and tow limits still apply.
	var/cy_surface_ceiling = 0
	/// Grip units shed per second during a transition to slower terrain.
	var/cy_surface_drag = 0
	/// Internal turf registration must not reset the continuous world position.
	var/cy_applying_pixel_position = FALSE
	var/cy_drift_amount = 0
	var/cy_visual_fixed_dir = NORTH
	var/cy_visual_current_rotation = 0
	var/cy_visual_turn_rate = 360
	var/cy_visual_snap_threshold = 0.5
	/// Gear stays engaged through a skid or braking, until the car comes to rest.
	var/cy_reverse_drive = FALSE
	var/cy_reverse_max_speed_multiplier = 0.45
	var/cy_opposite_brake_multiplier = 1.75
	var/cy_crash_eject_threshold = 160
	var/cy_crash_damage_threshold = 5
	var/cy_crash_rebound_multiplier = 0.125
	var/cy_driving_xp_interval = 10 SECONDS
	var/cy_driving_xp_next_time = 0
	var/cy_throttle_grip_charge = 0
	var/cy_throttle_grip_gain = 0.22
	var/cy_throttle_grip_decay = 1.25
	var/cy_throttle_grip_window = 4
	var/last_control_direction = 0
	var/drift_active = FALSE
	var/last_drift_visual = FALSE
	var/last_skid_time = 0
	var/hull_part_type = /obj/item/cyberpunk_vehicle_part/hull
	var/drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain
	var/engine_part_type = /obj/item/cyberpunk_vehicle_part/engine
	/// Personal storage access is scoped to the player and their character.
	var/registered_owner
	var/garage_owner_ckey
	var/garage_character_key
	var/datum/weakref/garage_owner_body
	var/garage_saved_at_round_end = FALSE
	/// An unpaired ignition can be used by anyone until its first key is issued.
	var/public_ignition = FALSE
	var/datum/cyberpunk_crypto_key/vehicle_cryptokey
	var/tmp/ignition_hack_running = FALSE
	var/doors_locked = FALSE
	var/window_broken = FALSE
	var/list/belted
	/// Occupant -> rescuer/attacker. A resisting occupant can contest a pull once.
	var/list/cabin_pulls
	var/list/cabin_resistance
	var/datum/cyberpunk_taxi_trip/taxi_trip
	/// Never accept an approval from the previous fare dialog, even if a ref is reused.
	var/taxi_sequence = 0

/obj/vehicle/sealed/car/cyberpunk/generate_actions()
	. = ..()
	if(max_drivers > 0)
		initialize_passenger_action_type(/datum/action/vehicle/sealed/cyberpunk_cabin)
	initialize_passenger_action_type(/datum/action/vehicle/sealed/cyberpunk_lean_out)
	initialize_controller_action_type(/datum/action/vehicle/sealed/headlights/cyberpunk, VEHICLE_CONTROL_DRIVE)

/datum/action/vehicle/sealed/headlights/cyberpunk
	name = "Фары"
	desc = "Включает и выключает фары машины."

/datum/action/vehicle/sealed/headlights/cyberpunk/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(.)
		var/obj/vehicle/sealed/car/cyberpunk/car = vehicle_entered_target
		car.update_headlight_direction()

/obj/vehicle/sealed/car/cyberpunk/proc/update_headlight_direction()
	if(!light_on)
		return
	// The chassis rotates independently of dir, which is fixed for the body sprite.
	var/heading = dir2angle(cy_visual_fixed_dir) + cy_visual_current_rotation
	var/datum/component/overlay_lighting/headlights = GetComponent(/datum/component/overlay_lighting)
	headlights?.set_directional_heading(SIMPLIFY_DEGREES(heading), max(0, cy_collision_half_height - 8))

/obj/vehicle/sealed/car/cyberpunk/Initialize(mapload, start_unpaired = TRUE)
	. = ..()
	if(max_drivers > 0)
		if(!mapload && start_unpaired)
			public_ignition = TRUE
		if(!public_ignition)
			activate_vehicle_ignition()
	var/obj/item/cyberpunk_vehicle_part/default_hull = new hull_part_type(src)
	var/obj/item/cyberpunk_vehicle_part/default_drivetrain = new drivetrain_part_type(src)
	var/obj/item/cyberpunk_vehicle_part/default_engine = new engine_part_type(src)
	vehicle_parts = list(default_hull.build_part_datum(), default_drivetrain.build_part_datum(), default_engine.build_part_datum())
	qdel(default_hull)
	qdel(default_drivetrain)
	qdel(default_engine)
	installed_mechanisms = list()
	recalculate_vehicle_body()
	set_glide_size(MAX_GLIDE_SIZE)
	animate_movement = NO_STEPS
	cy_world_px = (x - 1) * ICON_SIZE_X + pixel_x
	cy_world_py = (y - 1) * ICON_SIZE_Y + pixel_y
	cy_set_forward_from_dir(dir || NORTH)
	cy_accel_x = cy_forward_x
	cy_accel_y = cy_forward_y
	cy_grip_world_x = cy_forward_x
	cy_grip_world_y = cy_forward_y
	setDir(cy_visual_fixed_dir)
	cy_visual_current_rotation = get_vehicle_target_visual_rotation()
	transform = get_vehicle_visual_transform()
	START_PROCESSING(SSfastprocess, src)

/obj/vehicle/sealed/car/cyberpunk/microbike
	name = "Starlight microbike"
	desc = "A small Starlight one-seat vehicle with a compact mechanism slot."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/microbike

/obj/vehicle/sealed/car/cyberpunk/bike
	name = "Starlight bike"
	desc = "A two-seat Starlight bike frame."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/bike

/obj/vehicle/sealed/car/cyberpunk/standard_car
	name = "Starlight standard car"
	desc = "A four-seat Starlight city car with standard chassis, suspension and engine."

/// A fixed number of real cars per round. Pulling out the driver immediately hands
/// control back to the standard vehicle code and never spawns a replacement.
/obj/vehicle/sealed/car/cyberpunk/standard_car/city
	name = "городской автомобиль"
	public_ignition = TRUE
	var/datum/weakref/city_driver
	var/turf/lane_position
	var/brake_until = 0

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/proc/cyb_start_drive()
	var/turf/next = SScyberpunk_city_ai.lane_next[loc]
	if(!next)
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/bystander/driver = new(loc)
	if(!mob_enter(driver, TRUE))
		qdel(driver)
		return FALSE
	city_driver = WEAKREF(driver)
	lane_position = loc
	cy_set_forward_from_dir(get_dir(src, next))
	cy_visual_current_rotation = get_vehicle_target_visual_rotation()
	transform = get_vehicle_visual_transform()
	SScyberpunk_city_ai.traffic_vehicles += src
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/Destroy()
	SScyberpunk_city_ai?.traffic_vehicles -= src
	return ..()

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/update_pixel_movement(seconds_per_tick)
	if(!city_driver)
		return ..()
	var/mob/living/driver = city_driver.resolve()
	var/turf/next = SScyberpunk_city_ai.lane_next[lane_position]
	if(!driver || driver.client || driver.stat != CONSCIOUS || driver != get_primary_driver() || !next || (loc != next && loc != lane_position) || !can_start_ignition(driver) || !get_vehicle_part("engine") || !get_vehicle_part("drivetrain") || !get_vehicle_part("hull"))
		city_driver = null
		lane_position = null
		SScyberpunk_city_ai.traffic_vehicles -= src
		cy_set_velocity_from_dir(NONE, 0)
		current_speed = 0
		return ..()
	if(world.time < brake_until)
		return
	if(SScyberpunk_city_ai.lane_blocked(src, lane_position))
		cy_set_velocity_from_dir(NONE, 0)
		current_speed = 0
		brake_until = world.time + 0.4 SECONDS
		return
	var/heading = get_dir(lane_position, next)
	var/remaining_x = (next.x - 1) * ICON_SIZE_X - cy_world_px
	var/remaining_y = (next.y - 1) * ICON_SIZE_Y - cy_world_py
	var/turn_delta = closer_angle_difference(cy_visual_current_rotation, dir2angle(heading))
	var/max_turn = seconds_per_tick * 180
	var/rotation = cy_visual_current_rotation + clamp(turn_delta, -max_turn, max_turn)
	current_speed = min(72, current_speed + 80 * seconds_per_tick)
	if(abs(turn_delta) > 20)
		current_speed = min(current_speed, 26)
	cy_set_forward_from_dir(heading)
	cy_set_velocity_from_dir(heading, current_speed)
	var/distance = seconds_per_tick * current_speed
	var/move_x = clamp(remaining_x, -distance, distance)
	var/move_y = clamp(remaining_y, -distance, distance)
	// Keep the full stride across lane centres. Stop exactly at a turn or a blocked segment.
	if(max(abs(remaining_x), abs(remaining_y)) < distance)
		var/turf/beyond = SScyberpunk_city_ai.lane_next[next]
		if(beyond && get_dir(next, beyond) == heading && !SScyberpunk_city_ai.lane_blocked(src, next))
			move_x = sign(remaining_x) * distance
			move_y = sign(remaining_y) * distance
	var/start_px = cy_world_px
	var/start_py = cy_world_py
	if(cy_move_pixels(move_x, move_y, rotation, parking_maneuver = abs(turn_delta) > 0.01))
		cy_set_velocity_from_dir(NONE, 0)
		current_speed = 0
		brake_until = world.time + 0.5 SECONDS
	cy_apply_world_pixel_position()
	if(abs(cy_world_px - start_px) + 0.01 >= abs(remaining_x) && abs(cy_world_py - start_py) + 0.01 >= abs(remaining_y))
		lane_position = next

/obj/vehicle/sealed/car/cyberpunk/grav_car
	name = "Гравимашина Старлайт"
	desc = "Городская машина на гравитационном приводе. Держится над землёй и проезжает над разрывами на своём уровне."
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/grav

/obj/vehicle/sealed/car/cyberpunk/grav_car/recalculate_vehicle_body()
	. = ..()
	var/datum/cyberpunk_vehicle_part/drive = get_vehicle_part("drivetrain")
	if(ispath(drive?.source_item_type, /obj/item/cyberpunk_vehicle_part/drivetrain/grav))
		movement_type |= FLYING
		pixel_z = 4
	else
		movement_type &= ~FLYING
		pixel_z = 0

/obj/vehicle/sealed/car/cyberpunk/coupe
	name = "Старлайт Купе"
	desc = "A two-seat Starlight coupe tuned for fast city driving."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/sport_compact
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/race_street
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/performance

/obj/vehicle/sealed/car/cyberpunk/large_car
	name = "Starlight large car"
	desc = "A larger Starlight car body with two mechanism slots."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/large_car

/obj/vehicle/sealed/car/cyberpunk/minivan
	name = "Starlight minivan"
	desc = "A six-seat Starlight minivan."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/minivan

/obj/vehicle/sealed/car/cyberpunk/cargo_minivan
	name = "Starlight cargo minivan"
	desc = "A compact cargo vehicle with four mechanism slots."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/cargo_minivan

/obj/vehicle/sealed/car/cyberpunk/bus
	name = "Starlight bus"
	desc = "A slow eight-seat Starlight bus."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/bus
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/offroad
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/heavy

/area/cyberpunk/nomad_body
	name = "Жилой кузов"
	requires_power = FALSE
	static_lighting = FALSE
	default_gravity = STANDARD_GRAVITY

/// Only the shell moves. The cabin belongs to this trailer, never to its current tractor.
/obj/structure/cyberpunk_nomad_body
	name = "кузов кочевников"
	desc = "Съёмный жилой кузов. На стоянке войдите пустой рукой. Для сцепки или отцепки перетащите кузов на машину."
	icon = 'icons/obj/fluff/containers.dmi'
	icon_state = "blank_reefer"
	anchored = TRUE
	density = TRUE
	max_integrity = 280
	layer = ABOVE_MOB_LAYER
	resistance_flags = FIRE_PROOF
	var/obj/vehicle/sealed/car/cyberpunk/tractor
	var/datum/turf_reservation/cabin
	var/turf/threshold
	var/obj/structure/nomad_hatch/hatch
	var/preparing = FALSE
	var/disposing = FALSE
	var/aligning = FALSE
	var/heading = 0
	var/body_scale = 1
	var/registered_owner
	var/garage_saved_at_round_end = FALSE

/obj/structure/cyberpunk_nomad_body/Initialize(mapload, from_garage = FALSE)
	. = ..()
	animate_movement = NO_STEPS
	if(isturf(loc))
		set_pose((x - 1) * ICON_SIZE_X, (y - 1) * ICON_SIZE_Y, 0, istype(get_area(src), /area/cyberpunk/world_map) ? 0.45 : 1)
	if(!from_garage)
		addtimer(CALLBACK(src, PROC_REF(prepare_cabin)), 1 TICKS)

/obj/structure/cyberpunk_nomad_body/proc/prepare_cabin(list/fittings, saved_hatch_dir = WEST)
	if(cabin || preparing || QDELETED(src))
		return !!cabin
	preparing = TRUE
	// Six floor tiles from the west hatch to the far end, three across the aisle.
	var/datum/turf_reservation/room = SSmapping.request_turf_block_reservation(8, 5)
	if(QDELETED(src) || !room)
		qdel(room)
		preparing = FALSE
		return FALSE
	cabin = room
	var/area/inside = GLOB.areas_by_type[/area/cyberpunk/nomad_body] || new /area/cyberpunk/nomad_body
	var/turf/base = room.bottom_left_turfs[1]
	for(var/turf/tile as anything in room.reserved_turfs)
		var/column = tile.x - base.x
		var/row = tile.y - base.y
		var/wall = !column || column == 7 || !row || row == 4
		var/surface = wall ? /turf/closed/indestructible/oldshuttle : /turf/open/floor/iron
		tile.change_area(get_area(tile), inside)
		tile.ChangeTurf(surface, surface)
	threshold = locate(base.x + 1, base.y + 2, base.z)
	hatch = new(get_step(threshold, WEST), src)
	if(isnull(fittings))
		new /obj/structure/bed(locate(base.x + 6, base.y + 3, base.z))
		new /obj/structure/table(locate(base.x + 6, base.y + 1, base.z))
		new /obj/structure/closet/crate(locate(base.x + 4, base.y + 1, base.z))
	else if(!restore_fittings(fittings, saved_hatch_dir))
		preparing = FALSE
		return FALSE
	preparing = FALSE
	return TRUE

/obj/structure/nomad_hatch
	name = "выход из кузова"
	desc = "Откройте на стоянке, чтобы выйти к прицепу."
	icon = 'icons/obj/doors/airlocks/station/public.dmi'
	icon_state = "closed"
	layer = ABOVE_MOB_LAYER
	anchored = TRUE
	resistance_flags = INDESTRUCTIBLE
	var/obj/structure/cyberpunk_nomad_body/body

/obj/structure/nomad_hatch/Initialize(mapload, obj/structure/cyberpunk_nomad_body/owner)
	. = ..()
	body = owner

/obj/structure/nomad_hatch/Destroy()
	body = null
	return ..()

/obj/structure/nomad_hatch/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(!. && body)
		body.cross_hatch(user, TRUE)
		return TRUE

/obj/structure/cyberpunk_nomad_body/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(!.)
		cross_hatch(user, FALSE)
		return TRUE

/obj/structure/cyberpunk_nomad_body/proc/stationary(leaving = FALSE)
	return isturf(loc) && !preparing && !disposing && (leaving || !garage_saved_at_round_end) && (!tractor || tractor.cy_get_speed() < 1)

/obj/structure/cyberpunk_nomad_body/proc/free_spot(inside, turf/skip)
	var/turf/center = inside ? threshold : get_turf(src)
	if(!center)
		return
	var/datum/turf_reservation/zone = SSmapping.used_turfs[center]
	for(var/turf/open/tile as anything in RANGE_TURFS(1, center))
		if(tile == skip || tile.density || is_space_or_openspace(tile) || istype(tile, /turf/open/water) || SSmapping.used_turfs[tile] != zone)
			continue
		if(tile.is_blocked_turf(exclude_mobs = FALSE) || (locate(/obj/structure/cyberpunk_scarp) in tile))
			continue
		if(!inside && (!tile.Adjacent(center) || (tractor && get_dist(tile, tractor) < 1)))
			continue
		return tile

/// A pulled crate travels through the same hatch. Choose both spaces before moving either object.
/obj/structure/cyberpunk_nomad_body/proc/cross_hatch(mob/living/user, leaving)
	var/atom/door = leaving ? hatch : src
	if(!door || !user || user.buckled || !isturf(user.loc) || !user.can_perform_action(door, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY))
		return FALSE
	if(!cabin || !stationary(leaving))
		balloon_alert(user, preparing || !cabin ? "кузов готовится" : "сначала остановитесь")
		return FALSE
	var/turf/destination = free_spot(!leaving)
	var/atom/movable/load = user.pulling
	var/turf/unload
	if(load)
		if(load.anchored || !isobj(load) || istype(load, /obj/vehicle) || !isturf(load.loc) || !user.Adjacent(load))
			balloon_alert(user, "отпустите груз")
			return FALSE
		unload = free_spot(!leaving, destination)
	if(!destination || (load && !unload))
		balloon_alert(user, "проход занят")
		return FALSE
	var/turf/from = get_turf(user)
	if(!user.forceMove(destination))
		return FALSE
	if(load && !load.forceMove(unload))
		user.forceMove(from)
		return FALSE
	return TRUE

/obj/structure/cyberpunk_nomad_body/Destroy()
	uncouple()
	if(!disposing && cabin && get_turf(src))
		evacuate_cabin(get_turf(src))
	QDEL_NULL(hatch)
	threshold = null
	QDEL_NULL(cabin)
	return ..()

/// Destruction at a stop or on the road must not strand passengers in a released reservation.
/obj/structure/cyberpunk_nomad_body/proc/evacuate_cabin(turf/outside)
	for(var/turf/place as anything in cabin.reserved_turfs)
		for(var/atom/movable/thing in place)
			if(thing == hatch || QDELETED(thing) || !(ismob(thing) || isobj(thing)) || istype(thing, /obj/effect))
				continue
			if(isliving(thing))
				var/mob/living/rider = thing
				rider.buckled?.unbuckle_mob(rider, force = TRUE)
			// Leave room for passengers instead of piling furniture on their tile.
			var/turf/destination = (ismob(thing) || thing.density) ? free_spot(FALSE) : null
			thing.forceMove(destination || outside)

/// Dragging the same shell onto its tractor toggles a rigid hitch. Keep it separate
/// from /obj/vehicle.trailer, which steps by tile and is deleted with the vehicle.
/obj/structure/cyberpunk_nomad_body/proc/toggle_hitch(obj/vehicle/sealed/car/cyberpunk/car, mob/living/user)
	if(!isliving(user) || !isturf(user.loc) || !isturf(loc) || !isturf(car.loc) || user.z != z || car.z != z)
		return FALSE
	if(!user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY) || !user.Adjacent(car) || !user.Adjacent(src))
		return FALSE
	if(!stationary() || car.cy_get_speed() >= 1 || car.garage_saved_at_round_end)
		balloon_alert(user, "нужна полная остановка")
		return FALSE
	if(tractor == car)
		uncouple()
		balloon_alert(user, "кузов отцеплен")
		return TRUE
	if(tractor || car.trailer || car.towed_body || car.max_drivers <= 0 || istype(car, /obj/vehicle/sealed/car/cyberpunk/avi) || !car.get_vehicle_part("hull"))
		balloon_alert(user, "сцепка недоступна")
		return FALSE
	var/offset = 64 * car.cy_overmap_scale
	var/target_x = car.cy_world_px - sin(car.cy_visual_current_rotation) * offset
	var/target_y = car.cy_world_py - cos(car.cy_visual_current_rotation) * offset
	var/shift_x = target_x - ((x - 1) * ICON_SIZE_X + pixel_x)
	var/shift_y = target_y - ((y - 1) * ICON_SIZE_Y + pixel_y)
	if(shift_x ** 2 + shift_y ** 2 > (36 * car.cy_overmap_scale) ** 2)
		balloon_alert(user, "подгоните машину задом")
		return FALSE
	var/list/obstacles = car.cy_collect_collision_obstacles(target_x - car.cy_world_px, target_y - car.cy_world_py)
	obstacles -= src
	obstacles -= user
	if(car.cy_find_pixel_collision(target_x, target_y, car.cy_visual_current_rotation, obstacles))
		balloon_alert(user, "освободите место за машиной")
		return FALSE
	car.towed_body = src
	tractor = car
	car.sync_nomad_body()
	balloon_alert(user, car.towing_multiplier() == 1 ? "кузов прицеплен" : "кузов прицеплен, скорость −60%")
	return TRUE

/obj/structure/cyberpunk_nomad_body/proc/uncouple()
	if(tractor?.towed_body == src)
		tractor.towed_body = null
	tractor = null

/obj/structure/cyberpunk_nomad_body/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!aligning && tractor)
		uncouple()

/obj/structure/cyberpunk_nomad_body/proc/set_pose(px, py, angle, scale, duration = 0)
	var/new_x = round((px + ICON_SIZE_X / 2) / ICON_SIZE_X) + 1
	var/new_y = round((py + ICON_SIZE_Y / 2) / ICON_SIZE_Y) + 1
	var/turf/destination = locate(new_x, new_y, tractor ? tractor.z : z)
	if(!destination)
		uncouple()
		return
	if(destination != loc)
		var/delta_x = (new_x - x) * ICON_SIZE_X
		var/delta_y = (new_y - y) * ICON_SIZE_Y
		aligning = TRUE
		forceMove(destination)
		aligning = FALSE
		if(duration)
			pixel_x -= delta_x
			pixel_y -= delta_y
	heading = angle
	body_scale = scale
	var/matrix/pose = matrix()
	pose.Scale(scale * 64 / 96, scale * 36 / 64)
	pose.Turn(90 + angle)
	pose.Translate(-32, -16)
	animate(src, pixel_x = round(px - (new_x - 1) * ICON_SIZE_X), pixel_y = round(py - (new_y - 1) * ICON_SIZE_Y), transform = pose, time = duration, flags = ANIMATION_END_NOW)

/obj/vehicle/sealed/car/cyberpunk/proc/sync_nomad_body(duration = 0)
	if(!towed_body)
		return
	var/distance = 64 * cy_overmap_scale
	towed_body.set_pose(cy_world_px - sin(cy_visual_current_rotation) * distance, cy_world_py - cos(cy_visual_current_rotation) * distance, cy_visual_current_rotation, cy_overmap_scale, duration)

/obj/vehicle/sealed/car/cyberpunk/proc/towing_multiplier()
	if(!towed_body)
		return 1
	var/datum/cyberpunk_vehicle_part/hull = get_vehicle_part("hull")
	return ispath(hull?.source_item_type, /obj/item/cyberpunk_vehicle_part/hull/cargo_truck) ? 1 : 0.4

/obj/vehicle/sealed/car/cyberpunk/cargo_truck/get_vehicle_visual_transform()
	var/matrix/pose = matrix()
	pose.Scale(cy_overmap_scale)
	pose.Turn(cy_visual_current_rotation)
	pose.Translate(-24, -24)
	return pose

/obj/vehicle/sealed/car/cyberpunk/cargo_truck
	name = "Starlight cargo truck"
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/parked_cars.dmi'
	icon_state = "Car-1"
	desc = "A heavy Starlight cargo carrier with six mechanism slots."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/cargo_truck
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/heavy

/obj/vehicle/sealed/car/cyberpunk/apc
	name = "Starlight APC"
	desc = "A heavy armored Starlight carrier."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/apc
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/heavy

/obj/vehicle/sealed/car/cyberpunk/tank
	name = "Starlight tank"
	desc = "A heavy armored Starlight combat hull."
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/tank
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/tracks
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/heavy

/obj/vehicle/sealed/car/cyberpunk/examine(mob/user)
	. = ..()
	if(max_drivers > 0)
		. += span_notice("Для посадки перетащите себя на транспорт. ПКМ с ключом открывает багажник и гардероб.")
	if(max_drivers > 0 && has_cabin_doors())
		. += span_notice(window_broken ? "Боковое стекло разбито. Для замены нужен лист стекла." : (doors_locked ? "Двери заперты." : "Двери открыты."))
	if(get_vehicle_part("taximeter"))
		. += span_notice("Установлен таксометр. Тариф доступен в салоне.")
	var/mob/living/driver_to_be = user
	if(max_drivers > 0 && public_ignition)
		. += span_notice("Доступ «Всеобщая». Машину можно вести без ключа. Переподключать пока нечего. Чтобы закрыть зажигание, приложите пустой цифровой ключ к машине без водителя.")
	else if(max_drivers > 0 && istype(driver_to_be) && !has_vehicle_ignition_key(driver_to_be))
		. += span_notice("Откройте капот отвёрткой. Короткий ПКМ пустой рукой по машине — переподключение систем. ЛКМ мультитулом — подбор криптоключа. Время переподключения зависит от навыка воровства.")
	if(!registered_owner && !anchored)
		. += span_notice("Свободную машину можно зарегистрировать на терминале гаража.")
	var/mob/living/driver = get_primary_driver()
	var/hull_health = get_part_health_fraction("hull")
	var/drivetrain_health = get_part_health_fraction("drivetrain")
	var/engine_health = get_part_health_fraction("engine")
	var/turf_grip = get_current_turf_grip_multiplier()
	var/speed_multiplier = driver?.get_cyberpunk_driving_speed_multiplier() || 1
	var/reaction_multiplier = driver?.get_cyberpunk_driving_reaction_multiplier() || 1
	var/corporate_vehicle_multiplier = get_vehicle_corporate_synergy_multiplier(driver)
	var/effective_max_speed = base_max_speed * speed_multiplier * corporate_vehicle_multiplier * get_starlight_archive_speed_multiplier() * get_vehicle_stat_multiplier("speed") * turf_grip * (0.35 + engine_health * 0.65) * (0.55 + hull_health * 0.45)
	if(towed_body)
		effective_max_speed *= towing_multiplier()
		. += span_notice(towing_multiplier() == 1 ? "Кузов прицеплен. Грузовое шасси." : "Кузов прицеплен. Максимальная скорость снижена на 60%.")
	. += span_notice("Drive status: driver [driver ? driver : "none"], skill speed x[round(speed_multiplier, 0.01)], reaction x[round(reaction_multiplier, 0.01)], surface grip x[round(turf_grip, 0.01)], max speed [round(effective_max_speed, 0.1)].")
	. += span_notice("Part health: hull [round(hull_health * 100)]%, drivetrain [round(drivetrain_health * 100)]%, engine [round(engine_health * 100)]%.")

/obj/vehicle/sealed/car/cyberpunk/avi
	name = "АВИ"
	desc = "Закрытый аэромобиль. Управляется как машина. Пилот может набирать и сбрасывать высоту через кнопки транспорта."
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/cargo_avi.dmi'
	icon_state = "cargo_avi"
	hull_part_type = /obj/item/cyberpunk_vehicle_part/hull/bus
	drivetrain_part_type = /obj/item/cyberpunk_vehicle_part/drivetrain/flight_nozzles
	engine_part_type = /obj/item/cyberpunk_vehicle_part/engine/heavy
	cy_collision_half_width = 8
	cy_collision_half_height = 15
	var/avi_airborne = FALSE
	var/avi_falling = FALSE
	var/avi_fall_levels = 0

/obj/vehicle/sealed/car/cyberpunk/avi/generate_actions()
	. = ..()
	autogrant_actions_passenger -= /datum/action/vehicle/sealed/cyberpunk_lean_out
	if(max_drivers)
		initialize_controller_action_type(/datum/action/vehicle/sealed/avi_altitude, VEHICLE_CONTROL_DRIVE)
		initialize_controller_action_type(/datum/action/vehicle/sealed/avi_altitude/descend, VEHICLE_CONTROL_DRIVE)

/obj/vehicle/sealed/car/cyberpunk/avi/relaymove(mob/living/user, direction)
	if(avi_falling)
		return TRUE
	if(direction == UP || direction == DOWN)
		return change_avi_altitude(user, direction)
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/get_vehicle_visual_transform()
	var/matrix/visual_transform = matrix()
	visual_transform.Scale(cy_overmap_scale)
	visual_transform.Turn(cy_visual_current_rotation)
	return visual_transform

/obj/vehicle/sealed/car/cyberpunk/avi/enter_checks(mob/passenger)
	return !avi_airborne && ..()

/obj/vehicle/sealed/car/cyberpunk/avi/mob_try_exit(mob/passenger, mob/user, silent = FALSE)
	if(passenger?.loc != src || !is_occupant(passenger))
		return FALSE
	if(avi_airborne)
		balloon_alert(user, "дождитесь посадки")
		return FALSE
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/container_resist_act(mob/living/user)
	return mob_try_exit(user, user)

/obj/vehicle/sealed/car/cyberpunk/avi/proc/set_avi_airborne(airborne)
	avi_airborne = airborne
	if(airborne)
		movement_type |= FLYING
		pixel_z = 8
	else
		movement_type &= ~FLYING
		pixel_z = 0

/obj/vehicle/sealed/car/cyberpunk/avi/proc/avi_can_land_at(turf/landing)
	return landing && !isopenspaceturf(landing) && !isspaceturf(landing) && !landing.is_blocked_turf(exclude_mobs = TRUE, source_atom = src)

/obj/vehicle/sealed/car/cyberpunk/avi/proc/avi_altitude_destination(direction, z_move_flags)
	var/turf/destination = can_z_move(direction, get_turf(src), null, z_move_flags)
	if(destination && !destination.is_blocked_turf(source_atom = src))
		return destination

/// Open levels count from the nearest supporting floor, even when flying across a ledge.
/obj/vehicle/sealed/car/cyberpunk/avi/proc/avi_height(turf/position)
	var/height = 0
	while(is_space_or_openspace(position))
		height++
		position = get_step_multiz(position, DOWN)
	return height

/obj/vehicle/sealed/car/cyberpunk/avi/proc/avi_altitude_limit()
	var/datum/cyberpunk_vehicle_part/engine = get_vehicle_part("engine")
	var/datum/cyberpunk_vehicle_part/nozzles = get_vehicle_part("drivetrain")
	if(!engine || !nozzles || nozzles.space_grip < 0.5)
		return 0
	var/thrust = min(engine.health_fraction(), nozzles.health_fraction())
	if(thrust <= 0.25)
		return 0
	return thrust < 0.5 ? 1 : INFINITY

/obj/vehicle/sealed/car/cyberpunk/avi/process(seconds_per_tick)
	if(avi_falling)
		return
	. = ..()
	if(avi_airborne && !avi_falling)
		var/altitude_limit = avi_altitude_limit()
		if(altitude_limit < INFINITY && avi_height(get_turf(src)) > altitude_limit)
			start_avi_fall()

/obj/vehicle/sealed/car/cyberpunk/avi/handle_vehicle_collision(atom/collided, collision_dir, impact_speed)
	var/crash_in_flight = avi_airborne && !isliving(collided)
	. = ..()
	if(crash_in_flight && !QDELETED(src))
		start_avi_fall()

/obj/vehicle/sealed/car/cyberpunk/avi/eject_occupants_from_hard_crash(impact_speed, collision_dir)
	if(!avi_airborne)
		return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/proc/start_avi_fall()
	if(avi_falling)
		return
	avi_falling = TRUE
	avi_fall_levels = 0
	cy_reset_driver_input()
	cy_set_velocity_from_dir(NONE, 0)
	current_speed = 0
	visible_message(span_danger("[src] теряет управление и падает!"))
	addtimer(CALLBACK(src, PROC_REF(advance_avi_fall)), VERTICAL_FALL_RECOVERY_TIME)

/obj/vehicle/sealed/car/cyberpunk/avi/proc/advance_avi_fall()
	var/turf/position = get_turf(src)
	// Retain FLYING during the controlled step so openspace cannot run its instant fall.
	var/turf/destination = can_z_move(DOWN, position, null, ZMOVE_ALLOW_BUCKLED)
	if(destination)
		set_currently_z_moving(CURRENTLY_Z_FALLING)
		if(zMove(DOWN, destination, ZMOVE_CHECK_PULLEDBY))
			avi_fall_levels++
			if(is_space_or_openspace(destination))
				addtimer(CALLBACK(src, PROC_REF(advance_avi_fall)), VERTICAL_FALL_RECOVERY_TIME)
				return

	avi_falling = FALSE
	set_avi_airborne(FALSE)
	var/impact = 20 + avi_fall_levels * 25
	visible_message(span_danger("[src] с грохотом ударяется при падении!"))
	take_damage(impact, BRUTE, MELEE, TRUE)
	for(var/mob/living/occupant as anything in occupants)
		occupant.adjust_brute_loss(impact * 0.3)
		occupant.Knockdown(2 SECONDS)

/obj/vehicle/sealed/car/cyberpunk/avi/proc/change_avi_altitude(mob/living/pilot, direction)
	if(!pilot || avi_falling || !is_driver(pilot) || pilot.loc != src || pilot.stat != CONSCIOUS || HAS_TRAIT(pilot, TRAIT_IMMOBILIZED) || !canmove || (direction == DOWN && !avi_airborne))
		return FALSE
	if(cy_get_speed() >= 1)
		balloon_alert(pilot, "сначала остановитесь")
		return FALSE
	var/altitude_limit = avi_altitude_limit()
	if(direction == UP && (!altitude_limit || fuel < 10))
		balloon_alert(pilot, "нет тяги для подъёма")
		return FALSE
	var/turf/destination = avi_altitude_destination(direction, ZMOVE_CHECK_PULLS)
	if(!destination)
		if(direction == DOWN && avi_can_land_at(get_turf(src)))
			set_avi_airborne(FALSE)
			return TRUE
		balloon_alert(pilot, "путь закрыт")
		return FALSE
	if(direction == UP && avi_height(destination) > altitude_limit)
		balloon_alert(pilot, "предел высоты")
		return FALSE
	var/was_airborne = avi_airborne
	set_avi_airborne(TRUE)
	if(!zMove(direction, destination, ZMOVE_CHECK_PULLS))
		set_avi_airborne(was_airborne)
		return FALSE
	if(direction == UP)
		fuel -= 10
	else if(avi_can_land_at(destination))
		set_avi_airborne(FALSE)
	return TRUE

/datum/action/vehicle/sealed/avi_altitude
	name = "Набрать высоту"
	desc = "Поднимает АВИ на уровень выше, если путь открыт."
	button_icon = 'icons/mob/actions/actions_silicon.dmi'
	button_icon_state = "move_up"
	var/altitude_direction = UP

/datum/action/vehicle/sealed/avi_altitude/descend
	name = "Снизиться"
	desc = "Снижает АВИ на уровень или сажает его на поверхность."
	button_icon_state = "move_down"
	altitude_direction = DOWN

/datum/action/vehicle/sealed/avi_altitude/Trigger(mob/clicker, trigger_flags)
	if(!..())
		return FALSE
	var/obj/vehicle/sealed/car/cyberpunk/avi/aircraft = vehicle_entered_target
	return aircraft.change_avi_altitude(owner, altitude_direction)

/obj/vehicle/sealed/car/cyberpunk/Destroy()
	towed_body?.uncouple()
	finish_taxi_trip()
	belted = null
	cabin_pulls = null
	cabin_resistance = null
	clear_vehicle_ignition_key()
	if(registered_owner && garage_owner_ckey)
		GLOB.cyberpunk_registered_vehicles -= registered_owner
	STOP_PROCESSING(SSfastprocess, src)
	for(var/mob/occupant as anything in occupants)
		cy_reset_occupant_camera(occupant)
	QDEL_LIST(vehicle_parts)
	installed_mechanisms = null
	cyberpunk_exposed_passengers = null
	return ..()

/obj/vehicle/sealed/car/cyberpunk/after_add_occupant(mob/M)
	. = ..()
	if(taxi_trip)
		to_chat(M, span_notice("Таксометр включён. Откройте «Салон», чтобы принять тариф."))
	M.throw_alert("cyberpunk_car_exit", /atom/movable/screen/alert/cyberpunk_car_exit, no_anim = TRUE)

/obj/vehicle/sealed/car/cyberpunk/remove_occupant(mob/M)
	if(M && is_driver(M))
		finish_taxi_trip()
		doors_locked = FALSE
		cy_reset_driver_input()
		relative_control = FALSE
	else
		taxi_trip?.settle(M)
	LAZYREMOVE(belted, M)
	LAZYREMOVE(cabin_pulls, M)
	LAZYREMOVE(cabin_resistance, M)
	return ..()

/obj/vehicle/sealed/car/cyberpunk/after_remove_occupant(mob/M)
	. = ..()
	M.clear_alert("cyberpunk_car_exit")
	LAZYREMOVE(cyberpunk_exposed_passengers, M)
	cy_reset_occupant_camera(M)

/// Use the seat's regular exit action from the HUD or a hotkey.
/obj/vehicle/sealed/car/cyberpunk/proc/cyberpunk_use_exit_action(mob/passenger)
	if(!passenger || passenger.loc != src)
		return FALSE
	var/datum/action/vehicle/sealed/climb_out/exit_action = LAZYACCESSASSOC(occupant_actions, passenger, /datum/action/vehicle/sealed/climb_out)
	if(!exit_action)
		return FALSE
	exit_action.Trigger(passenger)
	return TRUE

/atom/movable/screen/alert/cyberpunk_car_exit
	name = "Выйти из машины"
	desc = "Нажмите, чтобы выйти из машины. Хоткей по умолчанию — Alt+E."
	icon = 'icons/mob/actions/actions_vehicle.dmi'
	icon_state = "car_eject"
	clickable_glow = TRUE
	click_master = FALSE

/atom/movable/screen/alert/cyberpunk_car_exit/Click(location, control, params)
	if(!..())
		return FALSE
	var/obj/vehicle/sealed/car/cyberpunk/car = owner.loc
	return istype(car) && car.cyberpunk_use_exit_action(owner)

/// Scale collision and artwork together. Keep the driver's normal steering model.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_set_overmap_scale(entering)
	cy_surface_ceiling = 0
	cy_surface_drag = 0
	cy_overmap_scale = entering ? 0.45 : 1
	cy_collision_half_width = initial(cy_collision_half_width) * cy_overmap_scale
	cy_collision_half_height = initial(cy_collision_half_height) * cy_overmap_scale
	animate(src, transform = get_vehicle_visual_transform(), time = 0, flags = ANIMATION_END_NOW)

/obj/vehicle/sealed/car/cyberpunk/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!cy_applying_pixel_position && isturf(loc))
		cy_world_px = (x - 1) * ICON_SIZE_X + pixel_x
		cy_world_py = (y - 1) * ICON_SIZE_Y + pixel_y
		if(towed_body)
			sync_nomad_body()

/obj/vehicle/sealed/car/cyberpunk/relaymove(mob/living/user, direction)
	if(!is_driver(user) || !canmove)
		return TRUE
	var/uses_relative_control = user.client?.prefs?.read_preference(/datum/preference/choiced/cyberpunk_car_controls) == "Газ и руль (W/S + A/D)"
	if(relative_control != uses_relative_control)
		cy_reset_driver_input()
		relative_control = uses_relative_control
	if(fuel <= 0)
		if(COOLDOWN_FINISHED(src, enginesound_cooldown))
			COOLDOWN_START(src, enginesound_cooldown, 1 SECONDS)
			to_chat(user, span_warning("[src]'s engine has no charge."))
		clear_control_vector()
		return TRUE
	if(direction == last_control_direction && world.time <= last_input_time + cy_throttle_grip_window)
		cy_throttle_grip_charge = min(1, cy_throttle_grip_charge + cy_throttle_grip_gain)
	else
		cy_throttle_grip_charge *= 0.5
	last_control_direction = direction
	if(relative_control)
		relative_control_direction = direction
	else
		set_control_from_dir(direction)
	last_input_time = world.time
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/set_control_from_dir(direction)
	control_x = 0
	control_y = 0
	if(direction & EAST)
		control_x += 1
	if(direction & WEST)
		control_x -= 1
	if(direction & NORTH)
		control_y += 1
	if(direction & SOUTH)
		control_y -= 1
	normalize_pair("control")

/obj/vehicle/sealed/car/cyberpunk/proc/clear_control_vector()
	control_x = 0
	control_y = 0
	relative_control_direction = NONE

/obj/vehicle/sealed/car/cyberpunk/proc/cy_reset_driver_input()
	clear_control_vector()
	last_control_direction = NONE
	last_input_time = 0
	cy_accel_x = 0
	cy_accel_y = 0
	cy_throttle_grip_charge = 0

/obj/vehicle/sealed/car/cyberpunk/proc/cy_apply_relative_controls(maneuver, seconds_per_tick, speed)
	var/throttle = !!(relative_control_direction & NORTH) - !!(relative_control_direction & SOUTH)
	var/steering = !!(relative_control_direction & EAST) - !!(relative_control_direction & WEST)
	if(steering && speed > 0.05)
		var/turn_angle = steering * maneuver * seconds_per_tick * 20 * (cy_reverse_drive ? -1 : 1)
		var/forward_x = cy_forward_x
		cy_forward_x = forward_x * cos(turn_angle) + cy_forward_y * sin(turn_angle)
		cy_forward_y = cy_forward_y * cos(turn_angle) - forward_x * sin(turn_angle)
	control_x = cy_forward_x * throttle
	control_y = cy_forward_y * throttle

/obj/vehicle/sealed/car/cyberpunk/process(seconds_per_tick)
	if(!seconds_per_tick)
		seconds_per_tick = world.tick_lag * 0.1
	seconds_per_tick = clamp(seconds_per_tick, 0, 0.2)
	cy_throttle_grip_charge = max(0, cy_throttle_grip_charge - cy_throttle_grip_decay * seconds_per_tick)
	update_pixel_movement(seconds_per_tick)
	taxi_trip?.update_wait()

/// Full speed to full speed takes three seconds. Carry only existing momentum;
/// braking, impacts and partial throttle can shorten the slide. Crossing another
/// boundary mid-slide must never restart the timer or restore lost speed.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_update_surface_limit(turf_grip, speed_per_grip, speed, seconds_per_tick)
	if(cy_surface_ceiling > turf_grip && speed_per_grip > 0 && speed > speed_per_grip * turf_grip)
		cy_surface_drag = max(cy_surface_drag, (cy_surface_ceiling - turf_grip) / 3)
		cy_surface_ceiling = min(cy_surface_ceiling, speed / speed_per_grip) - cy_surface_drag * seconds_per_tick
		if(cy_surface_ceiling > turf_grip)
			return max(0.35, turf_grip / cy_surface_ceiling)
	cy_surface_ceiling = turf_grip
	cy_surface_drag = 0
	return 1

/obj/vehicle/sealed/car/cyberpunk/proc/update_pixel_movement(seconds_per_tick)
	if(world.time > last_input_time + 3)
		clear_control_vector()

	var/mob/living/driver = get_primary_driver()
	var/datum/cyberpunk_vehicle_part/hull = get_vehicle_part("hull")
	var/datum/cyberpunk_vehicle_part/drivetrain = get_vehicle_part("drivetrain")
	var/datum/cyberpunk_vehicle_part/engine = get_vehicle_part("engine")
	if(!driver || !hull || !drivetrain || !engine)
		cy_reset_driver_input()
	var/speed_multiplier = driver?.get_cyberpunk_driving_speed_multiplier() || 1
	var/reaction_multiplier = driver?.get_cyberpunk_driving_reaction_multiplier() || 1
	var/maneuver_multiplier = driver?.get_cyberpunk_driving_maneuver_multiplier() || 1
	var/brake_multiplier = driver?.get_cyberpunk_driving_brake_multiplier() || 1
	var/fuel_multiplier = driver?.get_cyberpunk_driving_fuel_multiplier() || 1
	var/corporate_vehicle_multiplier = get_vehicle_corporate_synergy_multiplier(driver)

	var/hull_health = hull ? hull.health_fraction() : 1
	var/drivetrain_health = drivetrain ? drivetrain.health_fraction() : 1
	var/engine_health = engine ? engine.health_fraction() : 1
	var/turf_grip = get_current_turf_grip_multiplier()
	var/speed_per_grip = base_max_speed * speed_multiplier * corporate_vehicle_multiplier * get_starlight_archive_speed_multiplier() * get_vehicle_stat_multiplier("speed") * (0.35 + engine_health * 0.65) * (0.55 + hull_health * 0.45)
	speed_per_grip *= cy_overmap_scale * towing_multiplier()
	var/pedestrian_yield_speed = base_max_speed * speed_multiplier * corporate_vehicle_multiplier * get_starlight_archive_speed_multiplier() * get_vehicle_stat_multiplier("speed", ignore_damage = TRUE) * turf_grip * 0.1
	var/acceleration = base_acceleration * corporate_vehicle_multiplier * get_vehicle_stat_multiplier("acceleration") * (0.25 + engine_health * 0.75)
	var/maneuver = base_maneuver * maneuver_multiplier * corporate_vehicle_multiplier * get_vehicle_stat_multiplier("maneuver") * (0.35 + drivetrain_health * 0.65)
	var/traction = base_traction * reaction_multiplier * corporate_vehicle_multiplier * get_vehicle_stat_multiplier("traction") * turf_grip * (0.3 + drivetrain_health * 0.7)
	var/grip_switch = base_grip_switch * corporate_vehicle_multiplier * get_vehicle_stat_multiplier("grip_switch") * (0.35 + drivetrain_health * 0.65)
	var/brake = base_brake * brake_multiplier * corporate_vehicle_multiplier * get_vehicle_stat_multiplier("brake") * (0.3 + drivetrain_health * 0.7)
	var/pre_input_velocity_x = cy_velocity_x
	var/pre_input_velocity_y = cy_velocity_y
	var/pre_input_speed = cy_get_speed()
	// Gear can only change at rest, where there is no momentum to carry over.
	var/handling = cy_update_surface_limit(turf_grip, speed_per_grip * (cy_reverse_drive ? cy_reverse_max_speed_multiplier : 1), pre_input_speed, seconds_per_tick)
	traction *= handling
	grip_switch *= handling
	var/parking_factor = clamp(pre_input_speed / max(parking_speed_threshold, 1), 0, 1)
	var/low_speed_acceleration_factor = parking_acceleration_multiplier + (1 - parking_acceleration_multiplier) * parking_factor
	var/low_speed_maneuver_factor = parking_maneuver_multiplier + (1 - parking_maneuver_multiplier) * parking_factor
	acceleration *= low_speed_acceleration_factor
	maneuver *= low_speed_maneuver_factor * handling
	brake *= 1 + (1 - parking_factor) * parking_brake_bonus
	if(relative_control)
		cy_apply_relative_controls(maneuver, seconds_per_tick, pre_input_speed)

	var/has_input = abs(control_x) + abs(control_y) > 0.01
	var/reverse_request = has_input && vector_dot(control_x, control_y, cy_forward_x, cy_forward_y) < -0.35
	if(!pre_input_speed)
		cy_reverse_drive = reverse_request
	var/opposite_brake_request = has_input && reverse_request != cy_reverse_drive
	var/has_accel = has_input && !opposite_brake_request
	var/steering = relative_control && (relative_control_direction & (EAST|WEST))
	if(cy_reverse_drive)
		speed_per_grip *= cy_reverse_max_speed_multiplier
	var/max_speed = speed_per_grip * cy_surface_ceiling

	if(has_accel)
		if(!relative_control && !cy_reverse_drive)
			cy_approach_forward_vector(control_x, control_y, clamp(maneuver * seconds_per_tick * 0.35, 0, 1))
		cy_accel_x = cy_reverse_drive ? -cy_forward_x : cy_forward_x
		cy_accel_y = cy_reverse_drive ? -cy_forward_y : cy_forward_y
		cy_velocity_x += cy_accel_x * acceleration * seconds_per_tick
		cy_velocity_y += cy_accel_y * acceleration * seconds_per_tick
	else
		// Braking scales the existing velocity. A previous turn must not keep steering the car.
		cy_accel_x = 0
		cy_accel_y = 0
		if(pre_input_speed)
			if(!steering)
				cy_align_steering_to_body()
			var/brake_factor = opposite_brake_request ? cy_opposite_brake_multiplier : (relative_control ? 0.2 : 1)
			var/brake_scale = max(0, 1 - brake * seconds_per_tick * brake_factor / pre_input_speed)
			cy_velocity_x *= brake_scale
			cy_velocity_y *= brake_scale

	directed_x = cy_accel_x
	directed_y = cy_accel_y

	current_speed = cy_get_speed()
	if(current_speed > max_speed)
		var/speed_scale = max_speed / current_speed
		cy_velocity_x *= speed_scale
		cy_velocity_y *= speed_scale
		current_speed = max_speed

	if(current_speed > 0.05)
		var/vel_x = cy_velocity_x / current_speed
		var/vel_y = cy_velocity_y / current_speed
		if(!pre_input_speed || (!cy_grip_world_x && !cy_grip_world_y))
			cy_grip_world_x = vel_x
			cy_grip_world_y = vel_y
		if(has_accel)
			var/grip_follow = clamp(grip_switch * turf_grip * seconds_per_tick * (0.25 + cy_throttle_grip_charge * 0.65), 0, 1)
			cy_approach_grip_vector(cy_accel_x, cy_accel_y, grip_follow)
		else
			cy_approach_grip_vector(vel_x, vel_y, clamp(grip_switch * turf_grip * seconds_per_tick * 0.1, 0, 1))

		var/grip_alignment = clamp(vector_dot(vel_x, vel_y, cy_grip_world_x, cy_grip_world_y), -1, 1)
		var/grip_slip = 1 - grip_alignment
		var/stable_limit = clamp((0.28 + drivetrain_health * 0.18) * max(turf_grip, 0.25), 0.08, 0.55)
		drift_active = grip_slip > stable_limit && current_speed > 18
		cy_drift_amount = grip_slip * current_speed

		if(has_accel)
			var/accel_alignment = clamp(vector_dot(vel_x, vel_y, cy_accel_x, cy_accel_y), -1, 1)
			var/accel_slip = 1 - accel_alignment
			var/follow = traction * seconds_per_tick * (drift_active ? 0.08 : 0.25)
			cy_approach_velocity_direction(cy_accel_x, cy_accel_y, follow)
			var/speed_loss = clamp(accel_slip * (drift_active ? 0.08 : 0.32) * seconds_per_tick, 0, 0.55)
			cy_velocity_x *= (1 - speed_loss)
			cy_velocity_y *= (1 - speed_loss)
		else if(steering)
			var/travel_sign = cy_reverse_drive ? -1 : 1
			cy_approach_velocity_direction(travel_sign * cy_forward_x, travel_sign * cy_forward_y, traction * seconds_per_tick * 0.15)
	else
		drift_active = FALSE
		cy_drift_amount = 0

	current_speed = cy_get_speed()
	if(current_speed > max_speed)
		var/final_speed_scale = max_speed / current_speed
		cy_velocity_x *= final_speed_scale
		cy_velocity_y *= final_speed_scale
		current_speed = max_speed

	if(abs(cy_velocity_x) < 0.05)
		cy_velocity_x = 0
	if(abs(cy_velocity_y) < 0.05)
		cy_velocity_y = 0

	current_speed = cy_get_speed()
	if(!current_speed)
		cy_reverse_drive = FALSE
		// A buffered brake tap must not turn into throttle. Held keys will send a fresh input.
		if(opposite_brake_request)
			clear_control_vector()
	var/old_rotation = cy_visual_current_rotation
	update_vehicle_visual_rotation(seconds_per_tick)
	var/target_rotation = cy_visual_current_rotation
	cy_visual_current_rotation = old_rotation
	if(current_speed > 0)
		movement_x = cy_velocity_x / current_speed
		movement_y = cy_velocity_y / current_speed
	else
		movement_x = 0
		movement_y = 0
	grip_x = cy_grip_world_x
	grip_y = cy_grip_world_y

	var/grip_speed_limit = speed_per_grip * turf_grip * (0.45 + drivetrain_health * 0.45)
	if(current_speed > grip_speed_limit)
		drift_active = TRUE
	if(last_drift_visual != drift_active)
		last_drift_visual = drift_active
		update_appearance(UPDATE_OVERLAYS)

	if(!isturf(loc))
		current_speed = 0
		return
	if(current_speed <= 0.01 && abs(closer_angle_difference(old_rotation, target_rotation)) <= 0.01)
		current_speed = 0
		return

	var/old_px = cy_world_px
	var/old_py = cy_world_py
	var/parking_maneuver = current_speed <= parking_speed_threshold && !drift_active
	var/yield_to_pedestrians = current_speed < pedestrian_yield_speed
	var/atom/collided = cy_move_pixels(cy_velocity_x * seconds_per_tick, cy_velocity_y * seconds_per_tick, target_rotation, parking_maneuver, yield_to_pedestrians)
	var/move_x = cy_world_px - old_px
	var/move_y = cy_world_py - old_py

	if(cy_overmap_scale < 1)
		fuel_multiplier *= 5
	consume_vehicle_fuel((abs(move_x) + abs(move_y)) * base_fuel_use * fuel_multiplier * get_vehicle_stat_multiplier("fuel"))
	if(move_x || move_y)
		reward_driver_movement_experience(driver)
		handle_vehicle_movement_visuals()
	cy_apply_world_pixel_position()
	if(collided)
		var/closing_speed = current_speed > 0 ? vector_dot(pre_input_velocity_x, pre_input_velocity_y, cy_velocity_x, cy_velocity_y) / current_speed : 0
		cy_on_pixel_collision(collided, cy_velocity_to_dir(), closing_speed, yield_to_pedestrians)

/obj/vehicle/sealed/car/cyberpunk/proc/handle_vehicle_movement_visuals()
	if(current_speed < 16 || world.time < last_skid_time + 4)
		return
	last_skid_time = world.time
	var/turf/skid_turf = get_turf(src)
	if(!skid_turf)
		return
	if(drift_active)
		new /obj/effect/temp_visual/cyberpunk_vehicle_skid(skid_turf)
	else if(prob(15))
		new /obj/effect/temp_visual/cyberpunk_vehicle_dust(skid_turf)

/obj/vehicle/sealed/car/cyberpunk/proc/reward_driver_movement_experience(mob/living/driver)
	if(!driver || world.time < cy_driving_xp_next_time)
		return
	cy_driving_xp_next_time = world.time + cy_driving_xp_interval
	driver.reward_cyberpunk_driving_movement_experience(src)
	SScyberpunk_corporations.record_starlight_vehicle_use(src)

/obj/vehicle/sealed/car/cyberpunk/proc/approach_value(current, target, amount)
	if(current < target)
		return min(target, current + amount)
	if(current > target)
		return max(target, current - amount)
	return current

/obj/vehicle/sealed/car/cyberpunk/proc/normalize_pair(kind)
	var/x_value
	var/y_value
	switch(kind)
		if("control")
			x_value = control_x
			y_value = control_y
		if("directed")
			x_value = directed_x
			y_value = directed_y
		if("movement")
			x_value = movement_x
			y_value = movement_y
		if("grip")
			x_value = grip_x
			y_value = grip_y
	var/magnitude = sqrt(x_value * x_value + y_value * y_value)
	if(magnitude <= 1)
		return
	x_value /= magnitude
	y_value /= magnitude
	switch(kind)
		if("control")
			control_x = x_value
			control_y = y_value
		if("directed")
			directed_x = x_value
			directed_y = y_value
		if("movement")
			movement_x = x_value
			movement_y = y_value
		if("grip")
			grip_x = x_value
			grip_y = y_value

/obj/vehicle/sealed/car/cyberpunk/proc/vector_dot(ax, ay, bx, by)
	return ax * bx + ay * by

/obj/vehicle/sealed/car/cyberpunk/proc/cy_get_speed()
	return sqrt(cy_velocity_x * cy_velocity_x + cy_velocity_y * cy_velocity_y)

/obj/vehicle/sealed/car/cyberpunk/proc/cy_approach_accel_vector(target_x, target_y, amount)
	amount = clamp(amount, 0, 1)
	cy_accel_x += (target_x - cy_accel_x) * amount
	cy_accel_y += (target_y - cy_accel_y) * amount
	var/length = sqrt(cy_accel_x * cy_accel_x + cy_accel_y * cy_accel_y)
	if(length <= 0)
		cy_accel_x = 0
		cy_accel_y = 0
		return
	cy_accel_x /= length
	cy_accel_y /= length

/obj/vehicle/sealed/car/cyberpunk/proc/cy_approach_forward_vector(target_x, target_y, amount)
	amount = clamp(amount, 0, 1)
	cy_forward_x += (target_x - cy_forward_x) * amount
	cy_forward_y += (target_y - cy_forward_y) * amount
	cy_normalize_forward_vector()

/obj/vehicle/sealed/car/cyberpunk/proc/cy_approach_grip_vector(target_x, target_y, amount)
	amount = clamp(amount, 0, 1)
	cy_grip_world_x += (target_x - cy_grip_world_x) * amount
	cy_grip_world_y += (target_y - cy_grip_world_y) * amount
	var/length = sqrt(cy_grip_world_x * cy_grip_world_x + cy_grip_world_y * cy_grip_world_y)
	if(length <= 0)
		return
	cy_grip_world_x /= length
	cy_grip_world_y /= length

/obj/vehicle/sealed/car/cyberpunk/proc/cy_approach_velocity_direction(target_x, target_y, amount)
	amount = clamp(amount, 0, 1)
	var/speed = cy_get_speed()
	if(speed <= 0)
		return
	var/current_x = cy_velocity_x / speed
	var/current_y = cy_velocity_y / speed
	current_x += (target_x - current_x) * amount
	current_y += (target_y - current_y) * amount
	var/length = sqrt(current_x * current_x + current_y * current_y)
	if(length <= 0)
		return
	current_x /= length
	current_y /= length
	cy_velocity_x = current_x * speed
	cy_velocity_y = current_y * speed

/obj/vehicle/sealed/car/cyberpunk/proc/cy_apply_world_pixel_position()
	var/tile = 32
	var/new_x = FLOOR(cy_world_px / tile, 1) + 1
	var/new_y = FLOOR(cy_world_py / tile, 1) + 1
	var/new_pixel_x = round(cy_world_px - ((new_x - 1) * tile))
	var/new_pixel_y = round(cy_world_py - ((new_y - 1) * tile))

	if(new_pixel_x > tile * 0.5)
		new_pixel_x -= tile
		new_x++
	else if(new_pixel_x < -tile * 0.5)
		new_pixel_x += tile
		new_x--

	if(new_pixel_y > tile * 0.5)
		new_pixel_y -= tile
		new_y++
	else if(new_pixel_y < -tile * 0.5)
		new_pixel_y += tile
		new_y--

	var/turf/new_turf = locate(new_x, new_y, z)
	var/animation_time = max(1, round(pixel_animation_time))
	var/did_register_to_new_turf = FALSE

	if(new_turf && loc != new_turf)
		var/turf/old_turf = loc
		var/old_x = x
		var/old_y = y
		var/old_pixel_x = pixel_x
		var/old_pixel_y = pixel_y
		var/move_dir = get_dir(src, new_turf)
		cy_applying_pixel_position = TRUE
		forceMove(new_turf)
		cy_applying_pixel_position = FALSE
		did_register_to_new_turf = TRUE

		var/tile_shift_x = (x - old_x) * tile
		var/tile_shift_y = (y - old_y) * tile
		pixel_x = old_pixel_x - tile_shift_x
		pixel_y = old_pixel_y - tile_shift_y
		cy_sync_occupant_cameras(pixel_x, pixel_y, 0)

		if(trailer && old_turf)
			var/dir_to_move = get_dir(trailer.loc, old_turf)
			step(trailer, dir_to_move)
		if(move_dir)
			after_move(move_dir)

	update_headlight_direction()
	animate(src, pixel_x = new_pixel_x, pixel_y = new_pixel_y, transform = get_vehicle_visual_transform(), time = animation_time, flags = ANIMATION_END_NOW)
	if(towed_body)
		sync_nomad_body(animation_time)
	cy_sync_occupant_cameras(new_pixel_x, new_pixel_y, animation_time)
	if(!did_register_to_new_turf)
		return

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_target_visual_rotation()
	var/base_angle = dir2angle(cy_visual_fixed_dir) || 0
	var/forward_angle = delta_to_angle(cy_forward_x, cy_forward_y)
	// Slip changes the trajectory and skid marks. Keep the chassis and its hitbox on the steering angle.
	return closer_angle_difference(base_angle, forward_angle) || 0

/obj/vehicle/sealed/car/cyberpunk/proc/update_vehicle_visual_rotation(seconds_per_tick)
	var/target_rotation = get_vehicle_target_visual_rotation()
	var/rotation_delta = closer_angle_difference(cy_visual_current_rotation, target_rotation) || 0
	if(abs(rotation_delta) <= cy_visual_snap_threshold)
		cy_visual_current_rotation = target_rotation
		return
	var/max_rotation_step = cy_visual_turn_rate * seconds_per_tick
	cy_visual_current_rotation = SIMPLIFY_DEGREES(cy_visual_current_rotation + clamp(rotation_delta, -max_rotation_step, max_rotation_step))

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_visual_transform()
	var/matrix/visual_transform = matrix()
	visual_transform.Scale(cy_overmap_scale)
	var/visual_rotation_clockwise = cy_visual_current_rotation
	if(visual_rotation_clockwise)
		visual_transform.Turn(visual_rotation_clockwise)
	// Center the 48x64 canvas on the 32x32 turf and rotate around the center of the body.
	visual_transform.Translate((ICON_SIZE_X - 48) * 0.5, (ICON_SIZE_Y - 64) * 0.5)
	return visual_transform

/obj/vehicle/sealed/car/cyberpunk/handle_internal_lifeform(mob/lifeform_inside_me, breath_request)
	if(breath_request <= 0)
		return null
	var/datum/gas_mixture/breath = new(BREATH_VOLUME)
	breath.set_gas(/datum/gas/oxygen, MOLES_O2STANDARD * BREATH_PERCENTAGE)
	breath.set_gas(/datum/gas/nitrogen, MOLES_N2STANDARD * BREATH_PERCENTAGE)
	breath.temperature = T20C
	return breath

/obj/vehicle/sealed/car/cyberpunk/proc/cy_sync_occupant_cameras(target_pixel_x = pixel_x, target_pixel_y = pixel_y, animation_time = 0)
	if(!cy_smooth_camera_follow)
		return
	for(var/mob/occupant as anything in occupants)
		cy_sync_occupant_camera(occupant, target_pixel_x, target_pixel_y, animation_time)

/obj/vehicle/sealed/car/cyberpunk/proc/cy_sync_occupant_camera(mob/occupant, target_pixel_x = pixel_x, target_pixel_y = pixel_y, animation_time = 0)
	if(!cy_smooth_camera_follow || !occupant?.client)
		return
	var/client/occupant_client = occupant.client
	if(animation_time > 0)
		animate(occupant_client, pixel_x = target_pixel_x, pixel_y = target_pixel_y, time = animation_time, flags = ANIMATION_END_NOW)
	else
		occupant_client.pixel_x = target_pixel_x
		occupant_client.pixel_y = target_pixel_y

/obj/vehicle/sealed/car/cyberpunk/proc/cy_reset_occupant_camera(mob/occupant)
	if(!occupant?.client)
		return
	animate(occupant.client, pixel_x = 0, pixel_y = 0, time = 1, flags = ANIMATION_END_NOW)

/// Sweep both translation and rotation. At parking speed, keep a clear part of a blocked maneuver.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_move_pixels(move_x, move_y, target_rotation, parking_maneuver = FALSE, yield_to_pedestrians = FALSE)
	var/start_px = cy_world_px
	var/start_py = cy_world_py
	var/start_rotation = cy_visual_current_rotation
	var/rotation_delta = closer_angle_difference(start_rotation, target_rotation)
	// At most four pixels of travel or five degrees of rotation per collision check.
	var/steps = max(1, CEILING(max(sqrt(move_x * move_x + move_y * move_y) / 4, abs(rotation_delta) / 5), 1))
	// Bound work even if an admin or a modifier supplies an extreme velocity.
	var/processed_steps = min(steps, 32)
	var/list/obstacles = cy_collect_collision_obstacles(move_x * processed_steps / steps, move_y * processed_steps / steps)
	var/list/mob/living/soft_contacts = yield_to_pedestrians ? list() : null
	var/list/map_bounds = cyberpunk_overmap_get_map_bounds(get_turf(src))
	for(var/step_index in 1 to processed_steps)
		var/fraction = step_index / steps
		var/next_px = start_px + move_x * fraction
		var/next_py = start_py + move_y * fraction
		var/next_rotation = SIMPLIFY_DEGREES(start_rotation + rotation_delta * fraction)
		var/exit_direction = map_bounds ? cy_get_map_exit_direction(map_bounds, next_px, next_py, next_rotation, move_x, move_y) : NONE
		soft_contacts?.Cut()
		var/atom/collided = cy_find_pixel_collision(next_px, next_py, next_rotation, obstacles, parking_maneuver && !exit_direction, soft_contacts, ignore_world_edge = !!exit_direction)
		if(exit_direction)
			if(collided || length(soft_contacts))
				return collided || soft_contacts[1]
			cy_apply_world_pixel_position()
			cyberpunk_overmap_try_map_edge(get_primary_driver(), exit_direction, towed_body ? 3 : 1, check_next_turf = FALSE)
			cy_align_steering_to_body()
			cy_reset_driver_input()
			cy_set_velocity_from_dir(NONE, 0)
			current_speed = 0
			return null

		var/translated_only = FALSE
		// A corner sweeping past the world limit can still slide parallel to the edge.
		if(collided && (parking_maneuver || (map_bounds && collided == loc)) && abs(rotation_delta) > 0.01)
			soft_contacts?.Cut()
			var/atom/translation_blocker = cy_find_pixel_collision(next_px, next_py, cy_visual_current_rotation, obstacles, TRUE, soft_contacts)
			if(!translation_blocker && (next_px != cy_world_px || next_py != cy_world_py))
				// Back out with the existing heading if the turning bumper catches a corner.
				next_rotation = cy_visual_current_rotation
				translated_only = TRUE
				collided = null
			else
				if(!cy_find_pixel_collision(cy_world_px, cy_world_py, next_rotation, obstacles))
					cy_visual_current_rotation = next_rotation
				return translation_blocker || collided
		if(collided)
			return collided
		for(var/mob/living/pedestrian as anything in soft_contacts)
			if(!cy_nudge_pedestrian(pedestrian, next_px, next_py, next_rotation))
				return pedestrian
		if(taxi_trip)
			taxi_trip.pixels += sqrt((next_px - cy_world_px) ** 2 + (next_py - cy_world_py) ** 2)
		cy_world_px = next_px
		cy_world_py = next_py
		cy_visual_current_rotation = next_rotation
		if(translated_only)
			cy_align_steering_to_body()
			return null
	return null

/// Check the swept chassis against the actual edge, including the front bumper.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_get_map_exit_direction(list/bounds, test_px, test_py, rotation, move_x, move_y)
	var/rotation_cos = abs(cos(rotation))
	var/rotation_sin = abs(sin(rotation))
	var/extent_x = rotation_cos * cy_collision_half_width + rotation_sin * cy_collision_half_height
	var/extent_y = rotation_sin * cy_collision_half_width + rotation_cos * cy_collision_half_height
	var/center_x = test_px + ICON_SIZE_X * 0.5
	var/center_y = test_py + ICON_SIZE_Y * 0.5
	if(towed_body)
		var/rear = 32 * cy_overmap_scale
		center_x -= sin(rotation) * rear
		center_y -= cos(rotation) * rear
		extent_x += rotation_sin * rear
		extent_y += rotation_cos * rear
	var/exit_direction = NONE
	if(move_x < 0 && center_x - extent_x < (bounds[MAP_MINX] - 1) * ICON_SIZE_X)
		exit_direction |= WEST
	else if(move_x > 0 && center_x + extent_x > bounds[MAP_MAXX] * ICON_SIZE_X)
		exit_direction |= EAST
	if(move_y < 0 && center_y - extent_y < (bounds[MAP_MINY] - 1) * ICON_SIZE_Y)
		exit_direction |= SOUTH
	else if(move_y > 0 && center_y + extent_y > bounds[MAP_MAXY] * ICON_SIZE_Y)
		exit_direction |= NORTH
	return exit_direction

/// Take a single safe step outside the space the car is about to occupy.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_nudge_pedestrian(mob/living/pedestrian, test_px, test_py, rotation)
	if(pedestrian.anchored || pedestrian.buckled)
		return FALSE
	var/center_x = test_px + ICON_SIZE_X * 0.5
	var/center_y = test_py + ICON_SIZE_Y * 0.5
	var/half_width = pedestrian.bound_width * 0.5
	var/half_height = pedestrian.bound_height * 0.5
	var/pedestrian_offset_x = pedestrian.bound_x + half_width
	var/pedestrian_offset_y = pedestrian.bound_y + half_height
	var/away = angle2dir_cardinal(delta_to_angle((pedestrian.x - 1) * ICON_SIZE_X + pedestrian_offset_x - center_x, (pedestrian.y - 1) * ICON_SIZE_Y + pedestrian_offset_y - center_y))
	var/rotation_cos = cos(rotation)
	var/rotation_sin = sin(rotation)
	for(var/step_direction in list(away, turn(away, 90), turn(away, -90)))
		var/turf/destination = get_step(pedestrian, step_direction)
		if(!destination || destination.density || destination == loc)
			continue
		var/destination_x = (destination.x - 1) * ICON_SIZE_X + pedestrian_offset_x
		var/destination_y = (destination.y - 1) * ICON_SIZE_Y + pedestrian_offset_y
		if(cy_overlaps_rectangle(center_x, center_y, rotation_cos, rotation_sin, destination_x, destination_y, half_width, half_height))
			continue
		if(step(pedestrian, step_direction))
			return TRUE
	return FALSE

/// Gather nearby obstacles once per sweep, not once per corner or substep.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_collect_collision_obstacles(move_x = 0, move_y = 0)
	var/center_x = cy_world_px + ICON_SIZE_X * 0.5
	var/center_y = cy_world_py + ICON_SIZE_Y * 0.5
	var/radius = sqrt(cy_collision_half_width ** 2 + cy_collision_half_height ** 2)
	if(towed_body)
		radius += 64 * cy_overmap_scale
	var/min_x = FLOOR((min(center_x, center_x + move_x) - radius) / ICON_SIZE_X, 1) + 1
	var/max_x = FLOOR((max(center_x, center_x + move_x) + radius) / ICON_SIZE_X, 1) + 1
	var/min_y = FLOOR((min(center_y, center_y + move_y) - radius) / ICON_SIZE_Y, 1) + 1
	var/max_y = FLOOR((max(center_y, center_y + move_y) + radius) / ICON_SIZE_Y, 1) + 1
	// Another car's origin can be outside the tiles covered by its rotated body.
	var/turf/bottom_left = locate(clamp(min_x - 3, 1, world.maxx), clamp(min_y - 3, 1, world.maxy), z)
	var/turf/top_right = locate(clamp(max_x + 3, 1, world.maxx), clamp(max_y + 3, 1, world.maxy), z)
	var/list/obstacles = list()
	for(var/turf/check_turf as anything in block(bottom_left, top_right))
		if((check_turf.density || istype(check_turf, /turf/open/water/deep_beach/cyberpunk_overmap) || istype(check_turf, /turf/open/water/beach/cyberpunk_overmap)) && check_turf.x >= min_x && check_turf.x <= max_x && check_turf.y >= min_y && check_turf.y <= max_y)
			obstacles += check_turf
		for(var/atom/movable/obstacle as anything in check_turf)
			if(obstacle == src || obstacle == towed_body || !obstacle.density || istype(obstacle, /obj/machinery/camera))
				continue
			obstacles += obstacle
	return obstacles

/// Returns the actual obstacle, so impact effects use the contacted object.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_find_pixel_collision(test_px, test_py, rotation, list/obstacles, allow_retreat = FALSE, list/mob/living/soft_contacts, ignore_world_edge = FALSE)
	var/rotation_cos = cos(rotation)
	var/rotation_sin = sin(rotation)
	var/extent_x = abs(rotation_cos) * cy_collision_half_width + abs(rotation_sin) * cy_collision_half_height
	var/extent_y = abs(rotation_sin) * cy_collision_half_width + abs(rotation_cos) * cy_collision_half_height
	var/center_x = test_px + ICON_SIZE_X * 0.5
	var/center_y = test_py + ICON_SIZE_Y * 0.5
	var/extra_length = towed_body ? 32 * cy_overmap_scale : 0
	if(extra_length)
		center_x -= rotation_sin * extra_length
		center_y -= rotation_cos * extra_length
		extent_x += abs(rotation_sin) * extra_length
		extent_y += abs(rotation_cos) * extra_length
	var/can_retreat = allow_retreat && rotation == cy_visual_current_rotation && (test_px != cy_world_px || test_py != cy_world_py)
	if(!ignore_world_edge && (center_x - extent_x < 0 || center_y - extent_y < 0 || center_x + extent_x > world.maxx * ICON_SIZE_X || center_y + extent_y > world.maxy * ICON_SIZE_Y))
		return get_turf(src)
	for(var/atom/obstacle as anything in obstacles)
		if(QDELETED(obstacle) || obstacle == towed_body || (!obstacle.density && !istype(obstacle, /turf/open/water)) || obstacle.z != z)
			continue
		if(ignore_world_edge && istype(obstacle, /turf/cordon))
			continue
		var/half_width = ICON_SIZE_X * 0.5
		var/half_height = ICON_SIZE_Y * 0.5
		var/obstacle_x = (obstacle.x - 1) * ICON_SIZE_X + half_width
		var/obstacle_y = (obstacle.y - 1) * ICON_SIZE_Y + half_height
		var/obstacle_cos = 1
		var/obstacle_sin = 0
		var/obj/vehicle/sealed/car/cyberpunk/other_car = obstacle
		var/is_scarp = istype(obstacle, /obj/structure/cyberpunk_scarp)
		if(istype(other_car))
			obstacle_x = other_car.cy_world_px + ICON_SIZE_X * 0.5
			obstacle_y = other_car.cy_world_py + ICON_SIZE_Y * 0.5
			half_width = other_car.cy_collision_half_width
			half_height = other_car.cy_collision_half_height
			obstacle_cos = cos(other_car.cy_visual_current_rotation)
			obstacle_sin = sin(other_car.cy_visual_current_rotation)
		else if(istype(obstacle, /obj/structure/cyberpunk_nomad_body))
			var/obj/structure/cyberpunk_nomad_body/body = obstacle
			obstacle_x += body.pixel_x
			obstacle_y += body.pixel_y
			half_width = 18 * body.body_scale
			half_height = 31 * body.body_scale
			obstacle_cos = cos(body.heading)
			obstacle_sin = sin(body.heading)
		else if(is_scarp)
			// A two-pixel strip just inside the upper tile, in vehicle coordinates only.
			if(obstacle.dir & (NORTH|SOUTH))
				obstacle_y += (obstacle.dir == NORTH ? 1 : -1) * (half_height - 1)
				half_height = 1
			else
				obstacle_x += (obstacle.dir == EAST ? 1 : -1) * (half_width - 1)
				half_width = 1
		else if(ismovable(obstacle))
			var/atom/movable/movable_obstacle = obstacle
			half_width = movable_obstacle.bound_width * 0.5
			half_height = movable_obstacle.bound_height * 0.5
			obstacle_x = (obstacle.x - 1) * ICON_SIZE_X + movable_obstacle.bound_x + half_width
			obstacle_y = (obstacle.y - 1) * ICON_SIZE_Y + movable_obstacle.bound_y + half_height
		var/penetration = cy_rectangle_penetration(center_x, center_y, rotation_cos, rotation_sin, obstacle_x, obstacle_y, half_width, half_height, obstacle_cos, obstacle_sin)
		if(penetration <= 0.001 || (!istype(obstacle, /turf/open/water) && !is_scarp && obstacle.CanPass(src, get_dir(obstacle, src))))
			continue
		if(soft_contacts && isliving(obstacle))
			soft_contacts += obstacle
			continue
		if(can_retreat)
			var/previous_x = cy_world_px + ICON_SIZE_X * 0.5 - rotation_sin * extra_length
			var/previous_y = cy_world_py + ICON_SIZE_Y * 0.5 - rotation_cos * extra_length
			var/previous_penetration = cy_rectangle_penetration(previous_x, previous_y, rotation_cos, rotation_sin, obstacle_x, obstacle_y, half_width, half_height, obstacle_cos, obstacle_sin)
			if(previous_penetration > 0.001 && penetration <= previous_penetration && (center_x - obstacle_x) ** 2 + (center_y - obstacle_y) ** 2 > (previous_x - obstacle_x) ** 2 + (previous_y - obstacle_y) ** 2)
				continue
		return obstacle
	return null

/// Touching edges are allowed; a small tolerance avoids cardinal-angle jitter.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_overlaps_rectangle(center_x, center_y, rotation_cos, rotation_sin, other_x, other_y, other_half_width, other_half_height, other_cos = 1, other_sin = 0)
	var/rear = towed_body ? 32 * cy_overmap_scale : 0
	return cy_rectangle_penetration(center_x - rotation_sin * rear, center_y - rotation_cos * rear, rotation_cos, rotation_sin, other_x, other_y, other_half_width, other_half_height, other_cos, other_sin) > 0.001

/// Separating-axis test for the car's rotated body and a second rectangle.
/// Positive visual rotations in BYOND are clockwise: local X is (cos, -sin).
/obj/vehicle/sealed/car/cyberpunk/proc/cy_rectangle_penetration(center_x, center_y, rotation_cos, rotation_sin, other_x, other_y, other_half_width, other_half_height, other_cos, other_sin)
	// One swept rectangle covers the tractor and its rigidly coupled body.
	var/half_length = cy_collision_half_height + (towed_body ? 32 * cy_overmap_scale : 0)
	var/delta_x = other_x - center_x
	var/delta_y = other_y - center_y
	var/alignment = abs(rotation_cos * other_cos + rotation_sin * other_sin)
	var/cross_alignment = abs(rotation_sin * other_cos - rotation_cos * other_sin)
	var/overlap = cy_collision_half_width + other_half_width * alignment + other_half_height * cross_alignment - abs(delta_x * rotation_cos - delta_y * rotation_sin)
	if(overlap <= 0.001)
		return 0
	overlap = min(overlap, half_length + other_half_width * cross_alignment + other_half_height * alignment - abs(delta_x * rotation_sin + delta_y * rotation_cos))
	if(overlap <= 0.001)
		return 0
	overlap = min(overlap, other_half_width + cy_collision_half_width * alignment + half_length * cross_alignment - abs(delta_x * other_cos - delta_y * other_sin))
	if(overlap <= 0.001)
		return 0
	return min(overlap, other_half_height + cy_collision_half_width * cross_alignment + half_length * alignment - abs(delta_x * other_sin + delta_y * other_cos))

/// A blocked sweep can leave the requested heading ahead of the actual chassis.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_align_steering_to_body()
	var/heading = dir2angle(cy_visual_fixed_dir) + cy_visual_current_rotation
	cy_forward_x = sin(heading)
	cy_forward_y = cos(heading)

/obj/vehicle/sealed/car/cyberpunk/proc/cy_on_pixel_collision(atom/collided, direction, closing_speed, yield_to_pedestrians = FALSE)
	var/speed = cy_get_speed()
	// The world limit reports our own floor when the hull would rotate outside the map.
	var/world_limit = collided == loc && isopenturf(collided) && !istype(collided, /turf/open/water)
	if(world_limit || speed <= parking_speed_threshold)
		cy_align_steering_to_body()
	// Throttle applied while blocked must not create another impact.
	if(world_limit || speed < cy_crash_damage_threshold || closing_speed < cy_crash_damage_threshold || (yield_to_pedestrians && isliving(collided)))
		cy_set_velocity_from_dir(NONE, 0)
		current_speed = 0
		return
	current_speed = speed
	clear_control_vector()
	handle_vehicle_collision(collided, direction, speed)

#ifdef UNIT_TESTS
/datum/unit_test/cyberpunk_car_collision/Run()
	var/start_x = round((run_loc_floor_bottom_left.x + run_loc_floor_top_right.x) / 2)
	var/start_y = round((run_loc_floor_bottom_left.y + run_loc_floor_top_right.y) / 2)
	var/turf/start = locate(start_x, start_y, run_loc_floor_bottom_left.z)
	var/turf/obstacle_turf = locate(start_x, start_y + 2, start.z)
	if(!isfloorturf(obstacle_turf))
		return Fail("The collision crate needs a free floor tile.", __FILE__, __LINE__)
	var/obj/vehicle/sealed/car/cyberpunk/car = allocate(/obj/vehicle/sealed/car/cyberpunk, start)
	STOP_PROCESSING(SSfastprocess, car)
	car.cy_visual_current_rotation = 0
	var/start_px = car.cy_world_px
	var/start_py = car.cy_world_py
	var/obj/structure/closet/crate/obstacle = allocate(/obj/structure/closet/crate, obstacle_turf)
	if(car.cy_find_pixel_collision(start_px, start_py, 0, list(obstacle)))
		return Fail("The unrotated car must fit just below an obstacle at its bumper", __FILE__, __LINE__)
	if(car.cy_find_pixel_collision(start_px, start_py + 18, 0, list(obstacle)) != obstacle)
		return Fail("The front bumper must collide before the old 16x16 origin box reaches the obstacle", __FILE__, __LINE__)
	if(car.cy_find_pixel_collision(start_px, start_py + 120, 0, list(obstacle)))
		return Fail("The sweep endpoint should be clear for the tunnelling regression", __FILE__, __LINE__)
	if(car.cy_move_pixels(0, 120, 0) != obstacle || car.cy_world_py > start_py + 17)
		return Fail("Fast movement must stop at the first obstacle and return that exact object", __FILE__, __LINE__)
	car.cy_world_py = start_py + 17
	if(car.cy_find_pixel_collision(start_px, start_py + 16.75, 5, list(obstacle)) != obstacle)
		return Fail("The retreat test must have a blocked turn at the bumper", __FILE__, __LINE__)
	if(car.cy_move_pixels(0, -0.25, 5, TRUE) || car.cy_world_py >= start_py + 17 || car.cy_visual_current_rotation != 0)
		return Fail("A car near a wall must be able to back out with its current heading", __FILE__, __LINE__)
	car.cy_world_py = start_py + 20
	if(car.cy_move_pixels(0, 1, 0, TRUE) != obstacle || car.cy_world_py != start_py + 20)
		return Fail("The parking sweep must not drive deeper into an obstacle", __FILE__, __LINE__)
	if(car.cy_move_pixels(0, -1, 0, TRUE) || car.cy_world_py != start_py + 19)
		return Fail("A car already overlapping an obstacle must be able to retreat before the overlap clears", __FILE__, __LINE__)
	car.cy_forward_x = 1
	car.cy_forward_y = 0
	var/integrity = car.atom_integrity
	for(var/attempt in 1 to 3)
		car.cy_set_velocity_from_dir(NORTH, 8)
		car.cy_on_pixel_collision(obstacle, NORTH, 0)
	if(car.cy_get_speed() || car.cy_forward_x || car.cy_forward_y != 1)
		return Fail("Parking contact must stop the car and restore the chassis heading", __FILE__, __LINE__)
	if(car.atom_integrity != integrity)
		return Fail("Repeated throttle while blocked must not damage the car", __FILE__, __LINE__)
	car.cy_world_py = start_py
	car.cy_world_px = start_px + 3
	obstacle.forceMove(locate(start.x - 1, start.y, start.z))
	if(car.cy_find_pixel_collision(car.cy_world_px, start_py, 0, list(obstacle)))
		return Fail("An obstacle beside the upright body must not block clear space", __FILE__, __LINE__)
	if(car.cy_find_pixel_collision(car.cy_world_px, start_py, 90, list(obstacle)) != obstacle)
		return Fail("The collision rectangle must rotate with the car", __FILE__, __LINE__)
	if(car.cy_move_pixels(0, 0, 90) != obstacle || car.cy_visual_current_rotation >= 90)
		return Fail("Turning in place must retain the last pose that clears the obstacle", __FILE__, __LINE__)
	if(!car.cy_overlaps_rectangle(0, 0, cos(45), sin(45), 20, 20, 1, 1) || car.cy_overlaps_rectangle(0, 0, cos(45), sin(45), -20, 20, 1, 1))
		return Fail("Collision rotation must follow BYOND's clockwise visual transform", __FILE__, __LINE__)
	if(car.cy_overlaps_rectangle(0, 0, cos(45), sin(45), 30, 30, 1, 1))
		return Fail("Empty corners of a rotated body's axis-aligned bounds must remain passable", __FILE__, __LINE__)
	qdel(obstacle)
	car.cy_world_px = start_px
	car.cy_visual_current_rotation = 0
	var/list/map_bounds = list(start.x - 2, start.y - 2, start.z, start.x + 2, start.y + 2, start.z)
	if(car.cy_get_map_exit_direction(map_bounds, start_px, start_py + 49, 0, 0, 1))
		return Fail("An exit must not open while the bumper is still inside the map", __FILE__, __LINE__)
	if(car.cy_get_map_exit_direction(map_bounds, start_px, start_py + 49.25, 0, 0, 1) != NORTH)
		return Fail("The bumper crossing the physical map boundary must open the correct exit", __FILE__, __LINE__)
	var/obj/vehicle/sealed/car/cyberpunk/other_car = allocate(/obj/vehicle/sealed/car/cyberpunk, locate(start.x + 2, start.y, start.z))
	STOP_PROCESSING(SSfastprocess, other_car)
	other_car.cy_world_px = start_px + 44
	other_car.cy_visual_current_rotation = 90
	other_car.cy_apply_world_pixel_position()
	if(car.cy_find_pixel_collision(start_px, start_py, 0, car.cy_collect_collision_obstacles()) != other_car)
		return Fail("Car-to-car impacts must use both bodies, including pixel offsets and rotation", __FILE__, __LINE__)
	car.forceMove(locate(start.x, start.y - 1, start.z))
	if(car.cy_world_py != (car.y - 1) * ICON_SIZE_Y + car.pixel_y)
		return Fail("External relocation must synchronize the car's collision position", __FILE__, __LINE__)
	qdel(other_car)
	var/turf/pedestrian_start = locate(car.x, car.y + 2, car.z)
	var/mob/living/carbon/human/pedestrian = allocate(/mob/living/carbon/human, pedestrian_start)
	start_py = car.cy_world_py
	if(car.cy_move_pixels(0, 20, 0) != pedestrian || get_turf(pedestrian) != pedestrian_start)
		return Fail("A pedestrian in the path must be a collision at driving speed", __FILE__, __LINE__)
	car.cy_world_py = start_py
	if(car.cy_move_pixels(0, 20, 0, TRUE, TRUE) || get_turf(pedestrian) == pedestrian_start || pedestrian.throwing)
		return Fail("A slowly moving car must nudge a pedestrian aside without throwing them", __FILE__, __LINE__)
#endif

/obj/vehicle/sealed/car/cyberpunk/proc/cy_set_forward_from_dir(direction)
	switch(direction)
		if(EAST)
			cy_forward_x = 1
			cy_forward_y = 0
		if(WEST)
			cy_forward_x = -1
			cy_forward_y = 0
		if(SOUTH)
			cy_forward_x = 0
			cy_forward_y = -1
		else
			cy_forward_x = 0
			cy_forward_y = 1
	cy_normalize_forward_vector()

/obj/vehicle/sealed/car/cyberpunk/proc/cy_normalize_forward_vector()
	var/length = sqrt(cy_forward_x * cy_forward_x + cy_forward_y * cy_forward_y)
	if(length <= 0)
		cy_forward_x = 0
		cy_forward_y = 1
		return
	cy_forward_x /= length
	cy_forward_y /= length

/obj/vehicle/sealed/car/cyberpunk/proc/cy_forward_to_dir()
	var/x_value = cy_forward_x
	var/y_value = cy_forward_y
	if(y_value >= 0.45)
		if(x_value >= 0.45)
			return NORTHEAST
		if(x_value <= -0.45)
			return NORTHWEST
		return NORTH
	if(y_value <= -0.45)
		if(x_value >= 0.45)
			return SOUTHEAST
		if(x_value <= -0.45)
			return SOUTHWEST
		return SOUTH
	if(x_value >= 0)
		return EAST
	return WEST

/obj/vehicle/sealed/car/cyberpunk/proc/cy_velocity_to_dir()
	if(abs(cy_velocity_x) < 0.01 && abs(cy_velocity_y) < 0.01)
		return dir
	if(abs(cy_velocity_x) > abs(cy_velocity_y))
		return cy_velocity_x > 0 ? EAST : WEST
	return cy_velocity_y > 0 ? NORTH : SOUTH

/obj/vehicle/sealed/car/cyberpunk/proc/apply_pixel_motion(move_x, move_y)
	subpixel_x += move_x
	subpixel_y += move_y
	var/tile_steps = 0
	var/stepped_tile = FALSE
	while(subpixel_x > 16 && tile_steps < max_tile_steps_per_tick)
		if(!try_vehicle_pixel_step(EAST))
			subpixel_x = 16
			update_vehicle_pixel_visuals(FALSE)
			update_visual_dir()
			return
		subpixel_x -= 32
		tile_steps++
		stepped_tile = TRUE
	while(subpixel_x < -16 && tile_steps < max_tile_steps_per_tick)
		if(!try_vehicle_pixel_step(WEST))
			subpixel_x = -16
			update_vehicle_pixel_visuals(FALSE)
			update_visual_dir()
			return
		subpixel_x += 32
		tile_steps++
		stepped_tile = TRUE
	while(subpixel_y > 16 && tile_steps < max_tile_steps_per_tick)
		if(!try_vehicle_pixel_step(NORTH))
			subpixel_y = 16
			update_vehicle_pixel_visuals(FALSE)
			update_visual_dir()
			return
		subpixel_y -= 32
		tile_steps++
		stepped_tile = TRUE
	while(subpixel_y < -16 && tile_steps < max_tile_steps_per_tick)
		if(!try_vehicle_pixel_step(SOUTH))
			subpixel_y = -16
			update_vehicle_pixel_visuals(FALSE)
			update_visual_dir()
			return
		subpixel_y += 32
		tile_steps++
		stepped_tile = TRUE
	subpixel_x = clamp(subpixel_x, -16, 16)
	subpixel_y = clamp(subpixel_y, -16, 16)
	update_vehicle_pixel_visuals(!stepped_tile)
	update_visual_dir()

/obj/vehicle/sealed/car/cyberpunk/proc/update_vehicle_pixel_visuals(animate_shift = TRUE)
	update_headlight_direction()
	var/target_pixel_x = round(subpixel_x)
	var/target_pixel_y = round(subpixel_y)
	if(!animate_shift || pixel_animation_time <= 0)
		animate(src)
		pixel_x = target_pixel_x
		pixel_y = target_pixel_y
		transform = get_vehicle_visual_transform()
		return
	var/matrix/visual_transform = get_vehicle_visual_transform()
	if(pixel_x == target_pixel_x && pixel_y == target_pixel_y && transform == visual_transform)
		return
	animate(src, pixel_x = target_pixel_x, pixel_y = target_pixel_y, transform = visual_transform, time = pixel_animation_time, flags = ANIMATION_PARALLEL)

/obj/vehicle/sealed/car/cyberpunk/proc/try_vehicle_pixel_step(step_dir)
	var/turf/next = get_step(src, step_dir)
	if(!istype(next))
		current_speed = 0
		return FALSE
	var/did_move = Move(next, step_dir)
	if(!did_move)
		handle_vehicle_collision(next)
		return FALSE
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/update_visual_dir()
	setDir(cy_visual_fixed_dir)
	transform = get_vehicle_visual_transform()

/obj/vehicle/sealed/car/cyberpunk/proc/consume_vehicle_fuel(amount)
	if(amount <= 0)
		return
	fuel = max(0, fuel - amount)
	if(fuel <= 0)
		current_speed = min(current_speed, base_brake * 0.2)

/// Return true if the impact cleared the contacted obstacle.
/obj/vehicle/sealed/car/cyberpunk/proc/ram_vehicle_obstacle(atom/obstacle, impact_speed)
	var/datum/cyberpunk_vehicle_part/hull = get_vehicle_part("hull")
	if(!hull)
		return FALSE
	var/ram_damage = impact_speed * hull.max_health / 140 * (0.5 + hull.health_fraction() * 0.5)
	if(ispath(hull.source_item_type, /obj/item/cyberpunk_vehicle_part/hull/tank))
		ram_damage *= 2.5
	var/turf/closed/wall/wall = obstacle
	if(istype(wall))
		return wall.take_vehicle_impact(ram_damage, ispath(hull.source_item_type, /obj/item/cyberpunk_vehicle_part/hull/tank))
	var/obj/structure/window/window = obstacle
	if(istype(window))
		window.take_damage(ram_damage, BRUTE, MELEE, TRUE)
		return QDELETED(window) || !window.density
	return FALSE

/obj/vehicle/sealed/car/cyberpunk/proc/handle_vehicle_collision(atom/collided, collision_dir, impact_speed = null)
	if(isnull(impact_speed))
		impact_speed = current_speed || cy_get_speed()
	if(!collision_dir)
		collision_dir = cy_velocity_to_dir()
	var/mob/living/living_collision = get_living_vehicle_collision_target(collided)
	if(living_collision)
		knock_living_from_vehicle_collision(living_collision, collision_dir, impact_speed)
	var/hard_obstacle = !living_collision && collided?.density
	var/obstacle_broke = FALSE
	if(impact_speed >= cy_crash_damage_threshold)
		if(hard_obstacle)
			obstacle_broke = ram_vehicle_obstacle(collided, impact_speed)
		var/impact = max(2, impact_speed * (obstacle_broke ? 0.06 : 0.18))
		damage_random_vehicle_part(impact)
		take_damage(impact, BRUTE, MELEE, TRUE)
		if(QDELETED(src))
			return
	if(hard_obstacle && !obstacle_broke)
		eject_occupants_from_hard_crash(impact_speed, collision_dir)
	var/rebound_dir = REVERSE_DIR(collision_dir)
	var/rebound_speed = impact_speed * cy_crash_rebound_multiplier
	if(hard_obstacle && !obstacle_broke)
		rebound_speed = max(10, impact_speed * 0.325)
		var/rebound_distance = clamp(impact_speed * 0.125, 4, 12)
		cy_set_velocity_from_dir(rebound_dir, rebound_distance)
		cy_move_pixels(cy_velocity_x, cy_velocity_y, cy_visual_current_rotation, TRUE)
		cy_apply_world_pixel_position()
	if(obstacle_broke)
		rebound_dir = collision_dir
		rebound_speed = impact_speed * 0.75
	cy_set_velocity_from_dir(rebound_dir, rebound_speed)
	cy_accel_x = cy_velocity_x ? cy_velocity_x / max(rebound_speed, 1) : 0
	cy_accel_y = cy_velocity_y ? cy_velocity_y / max(rebound_speed, 1) : 0
	cy_grip_world_x = cy_accel_x
	cy_grip_world_y = cy_accel_y
	current_speed = cy_get_speed()
	cy_drift_amount = 0
	drift_active = current_speed > 1
	playsound(src, 'sound/vehicles/car_crash.ogg', 65, TRUE)
	visible_message(span_warning("[src] slams into [collided]!"))

/obj/vehicle/sealed/car/cyberpunk/Bump(atom/bumped)
	. = ..()
	if(current_speed > 12)
		handle_vehicle_collision(bumped, get_dir(src, bumped), current_speed)

/obj/vehicle/sealed/car/cyberpunk/proc/get_living_vehicle_collision_target(atom/collided)
	if(isliving(collided))
		return collided
	// Pixel collisions already supply the exact obstacle. Do not hit a bystander
	// merely because they share a tile with a car, crate, or other solid object.
	if(!isturf(collided))
		return null
	var/turf/collision_turf = get_turf(collided)
	if(!collision_turf)
		return null
	for(var/mob/living/living_target in collision_turf)
		if(living_target == src || living_target.loc == src)
			continue
		if(living_target.density)
			return living_target
	return null

/obj/vehicle/sealed/car/cyberpunk/proc/cy_set_velocity_from_dir(direction, speed)
	var/vector_x = 0
	var/vector_y = 0
	if(direction & EAST)
		vector_x += 1
	if(direction & WEST)
		vector_x -= 1
	if(direction & NORTH)
		vector_y += 1
	if(direction & SOUTH)
		vector_y -= 1
	var/length = sqrt(vector_x * vector_x + vector_y * vector_y)
	if(length <= 0 || speed <= 0)
		cy_velocity_x = 0
		cy_velocity_y = 0
		cy_reverse_drive = FALSE
		return
	cy_velocity_x = (vector_x / length) * speed
	cy_velocity_y = (vector_y / length) * speed
	cy_reverse_drive = vector_dot(cy_velocity_x, cy_velocity_y, cy_forward_x, cy_forward_y) < 0

/obj/vehicle/sealed/car/cyberpunk/proc/knock_living_from_vehicle_collision(mob/living/victim, collision_dir, impact_speed)
	if(!istype(victim) || impact_speed < 4)
		return
	if(ishuman(victim))
		var/mob/living/driver = get_primary_driver()
		if(driver && driver != victim)
			cyb_report_witnessed_offense(driver, src, "наезд на пешехода", cyb_offense_corporation(victim), severity = 3)
	var/throw_dir = collision_dir || cy_velocity_to_dir()
	if(!throw_dir)
		throw_dir = dir || NORTH
	var/throw_range = clamp(round(impact_speed / 18), 1, 7)
	var/throw_speed = clamp(round(impact_speed / 22), 1, 6)
	victim.safe_throw_at(get_edge_target_turf(victim, throw_dir), throw_range, throw_speed, src, force = MOVE_FORCE_STRONG)
	if(impact_speed >= 12)
		victim.Knockdown(clamp(round(impact_speed / 20), 1, 4) SECONDS)

/obj/vehicle/sealed/car/cyberpunk/proc/eject_occupants_from_hard_crash(impact_speed, collision_dir)
	if(impact_speed <= cy_crash_eject_threshold || !length(occupants))
		return
	var/eject_range = clamp(round(impact_speed / 12), 3, 10)
	var/eject_speed = clamp(round(impact_speed / 18), 2, 7)
	var/list/mob/living/ejected = list()
	for(var/mob/living/passenger as anything in occupants.Copy())
		if(passenger in belted)
			continue
		remove_occupant(passenger)
		passenger.forceMove(get_turf(src))
		ejected += passenger
		var/eject_dir = pick(GLOB.alldirs)
		if(!eject_dir)
			eject_dir = collision_dir || pick(GLOB.cardinals)
		passenger.safe_throw_at(get_edge_target_turf(passenger, eject_dir), eject_range, eject_speed, src, force = MOVE_FORCE_STRONG)
		passenger.Knockdown(1 SECONDS)
	if(length(ejected))
		visible_message(span_danger("[src]'s crash throws [english_list(ejected)] out!"))

/obj/vehicle/sealed/car/cyberpunk/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir)
	var/mob/living/exposed_passenger = pick_cyberpunk_exposed_passenger()
	if(exposed_passenger)
		exposed_passenger.apply_damage(damage_amount, damage_type, BODY_ZONE_CHEST, wound_bonus = CANT_WOUND)
		visible_message(span_danger("[exposed_passenger] takes the hit meant for [src]!"))
		return damage_amount
	. = ..()
	damage_random_vehicle_part(damage_amount * 0.35)

/obj/vehicle/sealed/car/cyberpunk/proc/pick_cyberpunk_exposed_passenger()
	if(!length(cyberpunk_exposed_passengers))
		return null
	var/list/valid_passengers = list()
	for(var/mob/living/passenger as anything in cyberpunk_exposed_passengers.Copy())
		if(QDELETED(passenger) || isnull(LAZYACCESS(occupants, passenger)))
			LAZYREMOVE(cyberpunk_exposed_passengers, passenger)
			continue
		if(passenger.stat == DEAD)
			continue
		valid_passengers += passenger
	if(!length(valid_passengers))
		return null
	return pick(valid_passengers)

/obj/vehicle/sealed/car/cyberpunk/proc/toggle_cyberpunk_lean_out(mob/living/passenger)
	if(!istype(passenger) || isnull(LAZYACCESS(occupants, passenger)))
		return FALSE
	if(is_driver(passenger))
		to_chat(passenger, span_warning("You cannot lean out while driving [src]."))
		return FALSE
	LAZYINITLIST(cyberpunk_exposed_passengers)
	if(passenger in cyberpunk_exposed_passengers)
		LAZYREMOVE(cyberpunk_exposed_passengers, passenger)
		ADD_TRAIT(passenger, TRAIT_HANDS_BLOCKED, VEHICLE_TRAIT)
		to_chat(passenger, span_notice("You duck back inside [src]."))
		return TRUE
	cyberpunk_exposed_passengers |= passenger
	REMOVE_TRAIT(passenger, TRAIT_HANDS_BLOCKED, VEHICLE_TRAIT)
	to_chat(passenger, span_warning("You lean out of [src]. Incoming hits against the vehicle may hit you."))
	return TRUE

/datum/action/vehicle/sealed/cyberpunk_lean_out
	name = "Lean Out"
	desc = "Lean out of the vehicle."
	button_icon_state = "car_cannon"

/datum/action/vehicle/sealed/cyberpunk_lean_out/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return
	var/obj/vehicle/sealed/car/cyberpunk/cyberpunk_vehicle = vehicle_entered_target
	if(!istype(cyberpunk_vehicle))
		return
	cyberpunk_vehicle.toggle_cyberpunk_lean_out(owner)

/obj/vehicle/sealed/car/cyberpunk/proc/damage_random_vehicle_part(amount)
	if(!length(vehicle_parts) || amount <= 0)
		return
	var/datum/cyberpunk_vehicle_part/part = pick(vehicle_parts)
	part.take_damage(amount)
	if(part.category == "taximeter" && part.health <= 0)
		finish_taxi_trip()
	if(part.category == "engine" && part.health_fraction() <= 0.05 && prob(amount * 2))
		visible_message(span_danger("[src]'s engine coughs and dies!"))
		fuel = min(fuel, 5)
		current_speed = 0

/obj/vehicle/sealed/car/cyberpunk/proc/get_part_health_fraction(category)
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == category)
			return part.health_fraction()
	return 1

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_part(category)
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == category)
			return part

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_stat_multiplier(stat_key, ignore_damage = FALSE)
	var/result = 1
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == "taximeter")
			continue
		var/health_factor = ignore_damage ? 1 : 0.35 + part.health_fraction() * 0.65
		switch(stat_key)
			if("speed")
				result *= part.speed_multiplier * health_factor
			if("acceleration")
				result *= part.acceleration_multiplier * health_factor
			if("maneuver")
				result *= part.maneuver_multiplier * health_factor
			if("traction")
				result *= part.traction_multiplier * health_factor
			if("grip_switch")
				result *= part.grip_switch_multiplier * health_factor
			if("brake")
				result *= part.brake_multiplier * health_factor
			if("fuel")
				result *= part.fuel_multiplier
	return max(0.05, result)

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_corporate_synergy_multiplier(mob/living/driver)
	if(!driver)
		return 1
	var/base_manufacturer = "Starlight"
	var/total_multiplier = driver.get_corporate_synergy_multiplier(base_manufacturer)
	var/counted_parts = 1
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(!part?.manufacturer || part.category == "taximeter")
			continue
		var/part_multiplier = driver.get_corporate_synergy_multiplier(part.manufacturer)
		total_multiplier += part_multiplier
		counted_parts++
	return total_multiplier / max(1, counted_parts)

/proc/get_starlight_archive_speed_multiplier()
	return SScyberpunk_corporations.cyberpunk_corporation_has_edict("starlight", "starlight_route_archive") ? 1.05 : 1

/obj/vehicle/sealed/car/cyberpunk/proc/get_current_turf_grip_multiplier()
	var/turf/current_turf = get_turf(src)
	var/datum/cyberpunk_vehicle_part/drivetrain = get_vehicle_part("drivetrain")
	if(!current_turf || !drivetrain)
		return 1
	if(isspaceturf(current_turf) || is_space_or_openspace(current_turf))
		return drivetrain.space_grip
	if(istype(current_turf, /turf/open/indestructible/cyberpunk_trail/road/track) || istype(current_turf, /turf/open/misc/dirt/jungle/cyberpunk_track))
		return (drivetrain.floor_grip + drivetrain.rough_grip) * 0.5
	if(istype(current_turf, /turf/open/floor) || istype(current_turf, /turf/open/indestructible/cyberpunk_trail/road))
		return drivetrain.floor_grip
	if(istype(current_turf, /turf/open/indestructible/cyberpunk_trail))
		return drivetrain.rough_grip
	if(istype(current_turf, /turf/open/lava))
		return drivetrain.bad_grip
	if(istype(current_turf, /turf/open/misc/snow) || istype(current_turf, /turf/open/misc/ice) || istype(current_turf, /turf/open/misc/asteroid))
		return drivetrain.rough_grip
	return drivetrain.bad_grip

/obj/vehicle/sealed/car/cyberpunk/proc/install_vehicle_part(datum/cyberpunk_vehicle_part/new_part, mob/living/user)
	if(!new_part)
		return FALSE
	for(var/i in 1 to length(vehicle_parts))
		var/datum/cyberpunk_vehicle_part/old_part = vehicle_parts[i]
		if(old_part.category != new_part.category)
			continue
		vehicle_parts[i] = new_part
		var/obj/item/cyberpunk_vehicle_part/removed = old_part.recover_vehicle_part(drop_location())
		if(user)
			user.put_in_hands(removed)
		qdel(old_part)
		recalculate_vehicle_body()
		return TRUE
	vehicle_parts += new_part
	recalculate_vehicle_body()
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/recalculate_vehicle_body()
	var/datum/cyberpunk_vehicle_part/hull = get_vehicle_part("hull")
	if(!hull)
		return
	if(!has_cabin_doors())
		doors_locked = FALSE
		window_broken = FALSE
	var/datum/cyberpunk_vehicle_part/drivetrain = get_vehicle_part("drivetrain")
	max_occupants = max(1, hull.passenger_capacity)
	max_mechanism_slots = min(max(0, hull.mechanism_capacity), max(0, drivetrain?.running_gear_slots || hull.running_gear_slots))
	max_integrity = max(50, hull.max_health + 80)
	if(atom_integrity <= 0)
		atom_integrity = max_integrity
	else
		atom_integrity = min(atom_integrity, max_integrity)
	color = get_vehicle_body_color(hull.category, hull.name)
	update_appearance(UPDATE_OVERLAYS)

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_body_color(category, hull_name)
	if(findtext(hull_name, "bike"))
		return "#d0ecff"
	if(findtext(hull_name, "minivan"))
		return "#d8ffd6"
	if(findtext(hull_name, "bus"))
		return "#ffe8a3"
	if(findtext(hull_name, "truck"))
		return "#d7d7d7"
	if(findtext(hull_name, "APC") || findtext(hull_name, "tank"))
		return "#b8c2b0"
	return "#ffffff"

/obj/vehicle/sealed/car/cyberpunk/update_overlays()
	. = ..()
	if(panel_open)
		var/mutable_appearance/panel_overlay = mutable_appearance(icon, icon_state, ABOVE_MOB_LAYER)
		panel_overlay.color = "#66ccff"
		panel_overlay.alpha = 70
		. += panel_overlay
	if(drift_active)
		var/mutable_appearance/drift_overlay = mutable_appearance(icon, icon_state, ABOVE_MOB_LAYER)
		drift_overlay.color = "#ffcc66"
		drift_overlay.alpha = 80
		. += drift_overlay
	if(atom_integrity < max_integrity * 0.35)
		var/mutable_appearance/damage_overlay = mutable_appearance(icon, icon_state, ABOVE_MOB_LAYER)
		damage_overlay.color = "#ff3333"
		damage_overlay.alpha = 65
		. += damage_overlay

/obj/vehicle/sealed/car/cyberpunk/proc/refuel_vehicle(amount)
	if(amount <= 0 || fuel >= max_fuel)
		return FALSE
	fuel = min(max_fuel, fuel + amount)
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/get_engine_resource_type()
	var/datum/cyberpunk_vehicle_part/engine = get_vehicle_part("engine")
	return engine?.resource_type || "energy"

/obj/vehicle/sealed/car/cyberpunk/proc/get_primary_driver()
	var/list/drivers = return_drivers()
	if(!length(drivers))
		return null
	return drivers[1]

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_mechanism_slot_cost(obj/machinery/machine)
	if(!istype(machine))
		return 1
	if(machine.bound_width > 32 || machine.bound_height > 32)
		return 3
	if(machine.density || machine.max_integrity >= 300)
		return 2
	return 1

/obj/vehicle/sealed/car/cyberpunk/proc/get_installed_vehicle_mechanism_slot_usage()
	var/slot_usage = 0
	for(var/obj/machinery/machine as anything in installed_mechanisms)
		if(QDELETED(machine))
			continue
		slot_usage += get_vehicle_mechanism_slot_cost(machine)
	return slot_usage

/obj/vehicle/sealed/car/cyberpunk/proc/can_install_vehicle_mechanism(obj/machinery/machine)
	return get_installed_vehicle_mechanism_slot_usage() + get_vehicle_mechanism_slot_cost(machine) <= max_mechanism_slots

/obj/vehicle/sealed/car/cyberpunk/attack_hand(mob/living/user, list/modifiers)
	if(panel_open)
		ui_interact(user)
		return TRUE
	if(max_drivers > 0 && !user.combat_mode)
		balloon_alert(user, "перетащите себя на машину")
		return TRUE
	return ..()

/obj/vehicle/sealed/car/cyberpunk/enter_checks(mob/rider)
	if(max_drivers > 0 && (!isturf(rider.loc) || rider.buckled || !rider.Adjacent(src) || (doors_locked && !window_broken && !has_vehicle_ignition_key(rider))))
		return FALSE
	return ..()

/obj/vehicle/sealed/car/cyberpunk/proc/has_cabin_doors()
	var/datum/cyberpunk_vehicle_part/body = get_vehicle_part("hull")
	return body && !ispath(body.source_item_type, /obj/item/cyberpunk_vehicle_part/hull/bike) && !ispath(body.source_item_type, /obj/item/cyberpunk_vehicle_part/hull/microbike)

/obj/vehicle/sealed/car/cyberpunk/proc/cabin_accessible(mob/living/user)
	if(max_drivers < 1 || QDELETED(user) || !isturf(user.loc) || !isturf(loc) || cy_get_speed() >= 1 || !user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY))
		return FALSE
	var/obj/vehicle/sealed/car/cyberpunk/avi/aircraft = src
	return !istype(aircraft) || !aircraft.avi_airborne

/obj/vehicle/sealed/car/cyberpunk/proc/try_pull_driver(mob/living/user)
	var/mob/living/driver = get_primary_driver()
	if(!driver || !user.combat_mode || max_drivers < 1)
		return FALSE
	pull_from_cabin(user, driver, get_turf(user))
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	var/list/modifiers = params2list(params)
	if(!isturf(over) || !isliving(user) || !modifiers[RIGHT_CLICK] || max_drivers < 1)
		return ..()
	var/mob/living/puller = user
	if(!cabin_accessible(puller))
		return
	var/list/choices = list()
	for(var/mob/living/rider as anything in occupants)
		if(puller.combat_mode || rider.stat != CONSCIOUS)
			choices["[length(choices) + 1] · [is_driver(rider) ? "Водитель" : "Пассажир"] · [rider]"] = rider
	if(!length(choices))
		balloon_alert(user, "нет раненых без сознания")
		return
	var/selection = length(choices) == 1 ? choices[1] : tgui_input_list(user, "Кого вытащить?", "Салон", choices)
	if(selection)
		pull_from_cabin(puller, choices[selection], over)

/obj/vehicle/sealed/car/cyberpunk/proc/can_pull_rider(mob/living/user, mob/living/rider, turf/destination)
	return !QDELETED(rider) && rider.loc == src && is_occupant(rider) && cabin_accessible(user) && (user.combat_mode || rider.stat != CONSCIOUS) && isopenturf(destination) && destination.z == z && get_dist(src, destination) == 1 && user.Adjacent(destination) && Adjacent(destination) && !destination.is_blocked_turf(exclude_mobs = TRUE)

/obj/vehicle/sealed/car/cyberpunk/proc/pull_from_cabin(mob/living/user, mob/living/rider, turf/destination)
	if(!can_pull_rider(user, rider, destination))
		balloon_alert(user, "остановите машину и освободите место")
		return
	if(doors_locked && !window_broken && !has_vehicle_ignition_key(user))
		if(!user.combat_mode || tgui_alert(user, "Двери заперты. Разбить боковое стекло?", "Салон", list("Разбить", "Отмена")) != "Разбить")
			return
		if(!can_pull_rider(user, rider, destination) || !doors_locked)
			return
		visible_message(span_danger("[user] пытается разбить стекло [src]!"))
		cyb_report_witnessed_offense(user, src, "повреждение транспорта", severity = 2)
		if(do_after(user, 3 SECONDS, target = src, extra_checks = CALLBACK(src, PROC_REF(can_pull_rider), user, rider, destination)) && doors_locked && can_pull_rider(user, rider, destination))
			window_broken = TRUE
			doors_locked = FALSE
			playsound(src, 'sound/effects/glass/glassbr1.ogg', 60, TRUE)
			visible_message(span_danger("[user] разбивает боковое стекло [src]!"))
		return
	if(LAZYACCESS(cabin_pulls, rider))
		return
	LAZYSET(cabin_pulls, rider, user)
	if(rider.stat == CONSCIOUS)
		cyb_report_witnessed_offense(user, src, "насильственное извлечение из машины", severity = 3)
		to_chat(rider, span_userdanger("[user] вытаскивает вас! Откройте «Салон» и нажмите «Сопротивляться»."))
	visible_message(span_warning("[user] пытается вытащить [rider] из [src]."))
	var/strength = user.get_attribute_value(ATTRIBUTE_STRENGTH)
	var/duration = clamp(4 SECONDS - (strength - ATTRIBUTE_DEFAULT) * 4, 2 SECONDS, 7 SECONDS)
	if(rider in belted)
		duration += 2 SECONDS
	SStgui.update_uis(src)
	var/completed = do_after(user, duration, target = src, extra_checks = CALLBACK(src, PROC_REF(can_pull_rider), user, rider, destination))
	if(QDELETED(src) || LAZYACCESS(cabin_pulls, rider) != user)
		return
	var/resisted = (rider in cabin_resistance)
	LAZYREMOVE(cabin_pulls, rider)
	LAZYREMOVE(cabin_resistance, rider)
	if(!completed || !can_pull_rider(user, rider, destination) || (doors_locked && !has_vehicle_ignition_key(user)))
		return
	if(resisted && rider.stat == CONSCIOUS && prob(clamp(50 + 10 * (rider.get_attribute_value(ATTRIBUTE_STRENGTH) - strength), 10, 90)))
		visible_message(span_notice("[rider] отбивается и остаётся в салоне."))
		return
	if(mob_exit(rider, silent = TRUE))
		rider.forceMove(destination)
		visible_message(span_warning("[user] вытаскивает [rider] из [src]."))

/obj/vehicle/sealed/car/cyberpunk/proc/registration_key(mob/living/user)
	return cyberpunk_vehicle_owner_key(user)

/obj/vehicle/sealed/car/cyberpunk/can_use_cyberpunk_wardrobe(mob/living/user)
	return !anchored && ..() && has_vehicle_ignition_key(user)

/obj/vehicle/sealed/car/cyberpunk/proc/clear_vehicle_ignition_key()
	if(vehicle_cryptokey)
		GLOB.cyberpunk_vehicle_ignition_codes -= vehicle_cryptokey.code
		vehicle_cryptokey = null

/obj/vehicle/sealed/car/cyberpunk/proc/activate_vehicle_ignition(saved_code)
	if(max_drivers <= 0)
		return null
	public_ignition = FALSE
	if(vehicle_cryptokey && (!saved_code || saved_code == vehicle_cryptokey.code))
		return vehicle_cryptokey
	clear_vehicle_ignition_key()
	var/key_code = istext(saved_code) ? saved_code : null
	var/datum/weakref/existing_vehicle = key_code ? GLOB.cyberpunk_vehicle_ignition_codes[key_code] : null
	while(!key_code || existing_vehicle?.resolve())
		key_code = generate_cyberpunk_crypto_code()
		existing_vehicle = GLOB.cyberpunk_vehicle_ignition_codes[key_code]
	GLOB.cyberpunk_vehicle_ignition_codes[key_code] = WEAKREF(src)
	vehicle_cryptokey = new("Ключ зажигания · [name]", "Транспорт", key_code)
	return vehicle_cryptokey

/obj/vehicle/sealed/car/cyberpunk/proc/get_vehicle_cryptokey()
	return vehicle_cryptokey

/obj/vehicle/sealed/car/cyberpunk/proc/has_vehicle_ignition_key(mob/living/user)
	return user && vehicle_cryptokey && (user.has_cyberpunk_crypto_key(vehicle_cryptokey, "use") || user.held_or_neck_card_has_cyberpunk_crypto_key(vehicle_cryptokey, "use"))

/obj/vehicle/sealed/car/cyberpunk/proc/can_start_ignition(mob/living/user)
	return max_drivers > 0 && (public_ignition || has_vehicle_ignition_key(user))

/obj/vehicle/sealed/car/cyberpunk/auto_assign_occupant_flags(mob/rider)
	var/mob/living/driver = rider
	if(!istype(driver) || (occupants[rider] & VEHICLE_CONTROL_KIDNAPPED))
		return
	if(driver_amount() < max_drivers && !can_start_ignition(driver))
		balloon_alert(driver, "вы пассажир: для управления нужен криптоключ")
		return
	return ..()

/obj/vehicle/sealed/car/cyberpunk/mob_enter(mob/rider, silent = FALSE)
	if(max_drivers > 0 && (occupant_amount() >= max_occupants || (doors_locked && !window_broken && !has_vehicle_ignition_key(rider))))
		return FALSE
	var/turf/boarding_position = get_turf(rider)
	var/mob/living/driver = rider
	// The cabin can make a driver drop a held ID card once seated.
	var/authorized = istype(driver) && can_start_ignition(driver)
	. = ..()
	if(. && boarding_position && istype(driver) && is_driver(driver) && !authorized)
		cyb_report_witnessed_offense(driver, src, "угон транспорта", actor_position = boarding_position, severity = 3)

/obj/vehicle/sealed/car/cyberpunk/proc/can_work_on_ignition(mob/living/user)
	return !QDELETED(src) && !QDELETED(user) && max_drivers > 0 && vehicle_cryptokey && cy_get_speed() < 1 && user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY)

/obj/item/cyberpunk_vehicle_digital_key
	name = "цифровой ключ машины"
	desc = "Одноразовый носитель. Приложите к машине, чтобы выпустить ключ зажигания или скопировать уже доступный. Используйте заполненный ключ в руке для записи в нейроинтерфейс или приложите его к ID."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "datadisk1"
	inhand_icon_state = "electronic"
	w_class = WEIGHT_CLASS_TINY
	var/datum/cyberpunk_crypto_key/recorded_key

/obj/item/cyberpunk_vehicle_digital_key/examine(mob/user)
	. = ..()
	. += span_notice(recorded_key ? "Записан [recorded_key.name]." : "Носитель пуст.")

/obj/item/cyberpunk_vehicle_digital_key/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/obj/vehicle/sealed/car/cyberpunk/car = interacting_with
	if(istype(car))
		if(QDELETED(src) || QDELETED(car) || !user.is_holding(src))
			return ITEM_INTERACT_BLOCKING
		if(recorded_key)
			balloon_alert(user, "носитель уже записан")
			return ITEM_INTERACT_BLOCKING
		if(car.public_ignition && car.driver_amount())
			balloon_alert(user, "для первого ключа место водителя должно быть свободно")
			return ITEM_INTERACT_BLOCKING
		if(car.max_drivers <= 0 || car.cy_get_speed() >= 1 || (!car.public_ignition && !car.has_vehicle_ignition_key(user)))
			balloon_alert(user, "запись ключа недоступна")
			return ITEM_INTERACT_BLOCKING
		recorded_key = car.activate_vehicle_ignition()
		balloon_alert(user, "ключ зажигания записан")
		return ITEM_INTERACT_SUCCESS

	var/obj/item/card/id/card = interacting_with
	if(istype(card))
		if(QDELETED(src) || !user.is_holding(src) || !recorded_key || !card.store_cyberpunk_crypto_key(recorded_key))
			balloon_alert(user, "не удалось записать ключ на карту")
			return ITEM_INTERACT_BLOCKING
		balloon_alert(user, "ключ записан на карту")
		qdel(src)
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/item/cyberpunk_vehicle_digital_key/attack_self(mob/user, list/modifiers)
	var/mob/living/operator = user
	if(QDELETED(src) || !istype(operator) || !operator.is_holding(src))
		return
	if(!recorded_key)
		balloon_alert(operator, "сначала приложите ключ к машине")
		return TRUE
	if(!operator.can_use_cyberpunk_crypto_memory() || !operator.remember_cyberpunk_crypto_key(recorded_key))
		balloon_alert(operator, "нужен рабочий нейроинтерфейс")
		return TRUE
	balloon_alert(operator, "ключ зажигания сохранён")
	qdel(src)
	return TRUE

/datum/design/cyberpunk_vehicle_digital_key
	name = "Цифровой ключ машины"
	desc = "Одноразовый носитель автомобильного криптоключа."
	id = "cyberpunk_vehicle_digital_key"
	build_type = AUTOLATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_digital_key
	category = list(RND_CATEGORY_INITIAL, RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_ENGINEERING)

/obj/vehicle/sealed/car/cyberpunk/proc/ignition_reconnection_time(mob/living/user)
	var/theft_level = user.get_character_skill_level(SKILL_THEFT)
	var/delay = 60 SECONDS - (8 SECONDS * theft_level)
	var/expert_speed_bonus = user.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 4)
	return delay / (1 + expert_speed_bonus * 0.01)

/obj/vehicle/sealed/car/cyberpunk/proc/reconnect_ignition(mob/living/user)
	if(!panel_open || ignition_hack_running || !can_work_on_ignition(user) || has_vehicle_ignition_key(user))
		balloon_alert(user, "переподключение недоступно")
		return
	ignition_hack_running = TRUE
	var/datum/cyberpunk_vehicle_intrusion_watch/watch = new
	balloon_alert(user, "переподключение систем началось")
	watch.check(user, src, "переподключение систем чужой машины")
	var/finished = do_after(user, ignition_reconnection_time(user), target = src, timed_action_flags = IGNORE_SLOWDOWNS, extra_checks = CALLBACK(src, PROC_REF(check_ignition_reconnection), user, watch), interaction_key = "cyberpunk_ignition_hack", stamina_cost_per_second = 1)
	qdel(watch)
	if(QDELETED(src))
		return
	ignition_hack_running = FALSE
	if(!finished || !panel_open || !can_work_on_ignition(user) || has_vehicle_ignition_key(user))
		balloon_alert(user, "переподключение прервано")
		return
	user.remember_cyberpunk_crypto_key(vehicle_cryptokey)
	balloon_alert(user, "криптоключ зажигания сохранён")

/obj/vehicle/sealed/car/cyberpunk/proc/check_ignition_reconnection(mob/living/user, datum/cyberpunk_vehicle_intrusion_watch/watch)
	if(!panel_open || !can_work_on_ignition(user) || has_vehicle_ignition_key(user))
		return FALSE
	watch.check(user, src, "переподключение систем чужой машины")
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/try_reconnect_ignition(mob/living/user)
	return try_ignition_interaction(user)

/obj/vehicle/sealed/car/cyberpunk/multitool_act(mob/living/user, obj/item/tool)
	if(try_ignition_interaction(user, tool))
		return TRUE
	return ..()

/// An open hood takes priority over the trunk unless the user already has the key.
/obj/vehicle/sealed/car/cyberpunk/proc/try_ignition_interaction(mob/living/user, obj/item/multitool)
	if(!istype(user) || max_drivers <= 0 || has_vehicle_ignition_key(user))
		return FALSE
	if(!can_work_on_ignition(user))
		if(!panel_open)
			return FALSE
		if(public_ignition)
			balloon_alert(user, "сначала привяжите пустой цифровой ключ")
		else if(!vehicle_cryptokey)
			balloon_alert(user, "зажигание не настроено")
		else if(cy_get_speed() >= 1)
			balloon_alert(user, "сначала остановите машину")
		else
			balloon_alert(user, "нет доступа к капоту")
		return TRUE
	if(!panel_open)
		balloon_alert(user, "откройте капот отвёрткой")
		return TRUE
	if(ignition_hack_running)
		balloon_alert(user, "системы уже переподключают")
		return TRUE
	if(multitool)
		multitool.play_tool_sound(src)
		var/datum/cyberpunk_crypto_hack_session/vehicle/session = new(user, src, vehicle_cryptokey, multitool)
		session.ui_interact(user)
	else
		INVOKE_ASYNC(src, PROC_REF(reconnect_ignition), user)
	return TRUE

/datum/cyberpunk_crypto_hack_session/vehicle
	var/datum/cyberpunk_vehicle_intrusion_watch/watch = new

/datum/cyberpunk_crypto_hack_session/vehicle/New(mob/living/new_user, obj/vehicle/sealed/car/cyberpunk/car, datum/cyberpunk_crypto_key/vehicle_key, obj/item/tool)
	. = ..(new_user, car, vehicle_key, tool)

/datum/cyberpunk_crypto_hack_session/vehicle/Destroy(force)
	QDEL_NULL(watch)
	return ..()

/datum/cyberpunk_crypto_hack_session/vehicle/can_pick_key(mob/living/operator)
	var/obj/vehicle/sealed/car/cyberpunk/car = target
	var/obj/item/tool = multitool_ref?.resolve()
	return operator == user && !closed && !QDELETED(car) && car.panel_open && !car.ignition_hack_running \
		&& tool?.tool_behaviour == TOOL_MULTITOOL && operator?.is_holding(tool) \
		&& key_datum == car.vehicle_cryptokey && car.can_work_on_ignition(operator) && !car.has_vehicle_ignition_key(operator)

/datum/cyberpunk_crypto_hack_session/vehicle/ui_interact(mob/user, datum/tgui/ui)
	if(!can_pick_key(user) || !user.client)
		if(ui)
			ui.close()
		else
			qdel(src)
		return
	check_for_witnesses()
	if(SStgui.try_update_ui(user, src, ui))
		return
	if(QDELETED(src))
		return
	ui = new(user, src, "CyberpunkCryptoHack", "Подбор криптоключа")
	ui.set_autoupdate(TRUE)
	if(!ui.open())
		qdel(ui)
		qdel(src)

/datum/cyberpunk_crypto_hack_session/vehicle/check_for_witnesses()
	if(can_pick_key(user))
		watch.check(user, target, "подбор криптоключа чужой машины")

/datum/cyberpunk_crypto_hack_session/vehicle/finish_breach(remember_key)
	// A valid ignition code always pairs this vehicle with the driver.
	return ..(TRUE)

/obj/vehicle/sealed/car/cyberpunk/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	if(istype(contained, /obj/item/storage/cyberpunk_property_compartment))
		return can_use_cyberpunk_wardrobe(user)
	return ..()

/obj/vehicle/sealed/car/cyberpunk/cyberpunk_wardrobe_menu(mob/living/user)
	if(!can_use_cyberpunk_wardrobe(user))
		return FALSE
	var/list/options = list(
		"Багажник" = image(icon = 'icons/obj/storage/backpack.dmi', icon_state = "backpack"),
		"Гардероб" = image(icon = 'icons/hud/screen_midnight.dmi', icon_state = "uniform"),
	)
	var/choice = show_radial_menu(user, src, options, require_near = TRUE, tooltips = TRUE)
	switch(choice)
		if("Багажник")
			cyberpunk_open_property_storage(user)
		if("Гардероб")
			cyberpunk_open_property_wardrobe(user)
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/attack_hand_secondary(mob/living/user, list/modifiers)
	if(try_reconnect_ignition(user) || cyberpunk_wardrobe_menu(user))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(max_drivers > 0 && !user.combat_mode)
		balloon_alert(user, "для багажника нужен ключ")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	return ..()

/obj/vehicle/sealed/car/cyberpunk/item_interaction_secondary(mob/living/user, obj/item/tool, list/modifiers)
	if(try_reconnect_ignition(user) || cyberpunk_wardrobe_menu(user))
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/vehicle/sealed/car/cyberpunk/click_alt(mob/user)
	if(cyberpunk_open_property_storage(user))
		return CLICK_ACTION_SUCCESS
	return ..()

/obj/vehicle/sealed/car/cyberpunk/click_alt_secondary(mob/user)
	if(cyberpunk_open_property_wardrobe(user, deposit = TRUE))
		return CLICK_ACTION_SUCCESS
	return ..()

/obj/vehicle/sealed/car/cyberpunk/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(window_broken && istype(tool, /obj/item/stack/sheet/glass) && cabin_accessible(user))
		var/obj/item/stack/sheet/glass/sheet = tool
		if(sheet.use(1))
			window_broken = FALSE
			balloon_alert(user, "стекло заменено")
		return ITEM_INTERACT_SUCCESS
	if(panel_open && istype(tool, /obj/item/cyberpunk_machine_module/business_vending_bus))
		toggle_taxi_business(user)
		return ITEM_INTERACT_SUCCESS
	if(panel_open && istype(tool, /obj/item/cyberpunk_vehicle_part))
		var/obj/item/cyberpunk_vehicle_part/part_item = tool
		if(part_item.part_category == "taximeter" && (taxi_trip || max_drivers < 1 || max_occupants < 2 || !cabin_accessible(user)))
			balloon_alert(user, "установка таксометра недоступна")
			return ITEM_INTERACT_BLOCKING
		if(!user.transferItemToLoc(part_item, src))
			return ITEM_INTERACT_BLOCKING
		var/datum/cyberpunk_vehicle_part/new_part = part_item.build_part_datum()
		install_vehicle_part(new_part, user)
		qdel(part_item)
		balloon_alert(user, "part installed")
		return ITEM_INTERACT_SUCCESS

	if(istype(tool, /obj/item/stack/sheet/mineral/plasma))
		if(get_engine_resource_type() != "fuel")
			balloon_alert(user, "wrong resource")
			return ITEM_INTERACT_BLOCKING
		var/obj/item/stack/plasma_stack = tool
		if(fuel >= max_fuel)
			balloon_alert(user, "tank full")
			return ITEM_INTERACT_BLOCKING
		if(!plasma_stack.use(1))
			return ITEM_INTERACT_BLOCKING
		refuel_vehicle(35)
		balloon_alert(user, "refueled")
		return ITEM_INTERACT_SUCCESS

	if(istype(tool, /obj/item/stock_parts/power_store))
		if(get_engine_resource_type() == "fuel")
			balloon_alert(user, "wrong resource")
			return ITEM_INTERACT_BLOCKING
		var/obj/item/stock_parts/power_store/cell = tool
		if(fuel >= max_fuel)
			balloon_alert(user, "battery full")
			return ITEM_INTERACT_BLOCKING
		var/power_used = cell.use(1000, TRUE)
		if(power_used <= 0)
			balloon_alert(user, "cell empty")
			return ITEM_INTERACT_BLOCKING
		refuel_vehicle(power_used / 40)
		balloon_alert(user, "charged")
		return ITEM_INTERACT_SUCCESS

	return ..()

/obj/vehicle/sealed/car/cyberpunk/mouse_drop_receive(atom/dropping, mob/M, params)
	if(dropping == M && max_drivers > 0 && doors_locked && !window_broken && !has_vehicle_ignition_key(M))
		balloon_alert(M, "двери заперты")
		return FALSE
	if(istype(dropping, /obj/structure/cyberpunk_nomad_body))
		var/obj/structure/cyberpunk_nomad_body/body = dropping
		return body.toggle_hitch(src, M)
	if(panel_open && istype(dropping, /obj/machinery) && istype(M))
		var/obj/machinery/machine = dropping
		if(!can_install_vehicle_mechanism(machine))
			balloon_alert(M, "no slots")
			return
		if(machine.anchored)
			balloon_alert(M, "unanchor first")
			return
		if(!Adjacent(machine) || !Adjacent(M))
			return
		M.visible_message(span_notice("[M] starts mounting [machine] into [src]."), span_notice("You start mounting [machine]."))
		if(!do_after(M, 5 SECONDS, target = src))
			return
		installed_mechanisms += machine
		machine.forceMove(src)
		balloon_alert(M, "mechanism installed")
		return
	return ..()

/obj/vehicle/sealed/car/cyberpunk/screwdriver_act(mob/living/user, obj/item/tool)
	panel_open = !panel_open
	balloon_alert(user, panel_open ? "капот открыт" : "капот закрыт")
	playsound(src, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
	update_appearance(UPDATE_OVERLAYS)
	if(panel_open && has_part_removal_tools(user))
		ui_interact(user)
	return ITEM_INTERACT_SUCCESS

/obj/vehicle/sealed/car/cyberpunk/wrench_act(mob/living/user, obj/item/tool)
	if(!panel_open)
		balloon_alert(user, "open panel first")
		return ITEM_INTERACT_BLOCKING
	var/datum/cyberpunk_vehicle_part/part = get_most_damaged_part()
	if(!part || part.health >= part.max_health)
		balloon_alert(user, "parts intact")
		return ITEM_INTERACT_BLOCKING
	var/repair_time = 4 SECONDS * user.get_cyberpunk_vehicle_repair_time_multiplier(src)
	user.visible_message(span_notice("[user] starts tuning [src]'s [part.name]."), span_notice("You start repairing [part.name]."))
	if(!do_after(user, repair_time, target = src))
		return ITEM_INTERACT_BLOCKING
	var/repaired = part.repair(user.get_cyberpunk_vehicle_repair_amount(src, 18))
	repair_damage(repaired * 0.5)
	balloon_alert(user, "part repaired")
	return ITEM_INTERACT_SUCCESS

/obj/vehicle/sealed/car/cyberpunk/proc/get_most_damaged_part()
	var/datum/cyberpunk_vehicle_part/worst_part
	var/worst_fraction = 2
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.health_fraction() < worst_fraction)
			worst_fraction = part.health_fraction()
			worst_part = part
	return worst_part

/obj/vehicle/sealed/car/cyberpunk/proc/has_part_removal_tools(mob/living/user)
	if(!istype(user))
		return FALSE
	var/has_wrench = FALSE
	var/has_screwdriver = FALSE
	for(var/obj/item/tool in user.held_items)
		switch(tool.tool_behaviour)
			if(TOOL_WRENCH)
				has_wrench = TRUE
			if(TOOL_SCREWDRIVER)
				has_screwdriver = TRUE
	return has_wrench && has_screwdriver

/obj/vehicle/sealed/car/cyberpunk/proc/remove_vehicle_part(mob/living/user, datum/cyberpunk_vehicle_part/part)
	if(!panel_open || !part || !(part in vehicle_parts) || !has_part_removal_tools(user) || (part.category == "taximeter" && taxi_trip))
		return FALSE
	var/turf/player_turf = get_turf(user)
	if(!player_turf || !user.can_perform_action(src, NEED_HANDS | SILENT_ADJACENCY))
		return FALSE
	part.recover_vehicle_part(player_turf)
	vehicle_parts.Remove(part)
	qdel(part)
	cy_reset_driver_input()
	recalculate_vehicle_body()
	balloon_alert(user, "деталь снята")
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/ui_state(mob/user)
	if(is_occupant(user))
		var/static/datum/ui_state/vehicle_cabin/cabin_state = new
		return cabin_state
	return GLOB.physical_state

/obj/vehicle/sealed/car/cyberpunk/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkVehicle", name)
		ui.open()

/obj/vehicle/sealed/car/cyberpunk/ui_data(mob/user)
	if(is_occupant(user))
		return cabin_data(user)
	var/list/data = list()
	var/list/part_data = list()
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		var/list/part_info = part.get_vehicle_part_ui_data()
		part_info["ref"] = REF(part)
		part_data += list(part_info)
	var/list/mechanism_data = list()
	for(var/i in 1 to length(installed_mechanisms))
		var/obj/machinery/machine = installed_mechanisms[i]
		if(QDELETED(machine))
			continue
		mechanism_data += list(list(
			"name" = machine.name,
			"index" = i,
			"slotCost" = get_vehicle_mechanism_slot_cost(machine),
			"integrity" = machine.get_integrity(),
			"maxIntegrity" = machine.max_integrity,
		))
	data["name"] = name
	data["panelOpen"] = panel_open
	data["canRemovePart"] = panel_open && has_part_removal_tools(user)
	data["integrity"] = atom_integrity
	data["maxIntegrity"] = max_integrity
	data["fuel"] = round(fuel, 0.1)
	data["maxFuel"] = max_fuel
	data["resourceType"] = get_engine_resource_type()
	data["speed"] = round(current_speed, 0.1)
	data["maxSpeed"] = round(base_max_speed, 0.1)
	data["surfaceGrip"] = round(get_current_turf_grip_multiplier(), 0.01)
	data["drift"] = drift_active
	data["occupants"] = occupant_amount()
	data["maxOccupants"] = max_occupants
	data["mechanisms"] = get_installed_vehicle_mechanism_slot_usage()
	data["mechanismCount"] = length(installed_mechanisms)
	data["mechanismSlots"] = max_mechanism_slots
	data["parts"] = part_data
	data["mechanismData"] = mechanism_data
	data["vectors"] = list(
		"control" = list("x" = round(control_x, 0.01), "y" = round(control_y, 0.01)),
		"directed" = list("x" = round(directed_x, 0.01), "y" = round(directed_y, 0.01)),
		"movement" = list("x" = round(movement_x, 0.01), "y" = round(movement_y, 0.01)),
		"grip" = list("x" = round(grip_x, 0.01), "y" = round(grip_y, 0.01)),
	)
	return data

/obj/vehicle/sealed/car/cyberpunk/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(is_occupant(ui.user))
		return cabin_action(ui.user, action, params)
	if(!panel_open)
		return FALSE
	if(action == "removePart")
		var/part_ref = params["ref"]
		if(!istext(part_ref))
			return FALSE
		var/datum/cyberpunk_vehicle_part/part = locate(part_ref)
		return remove_vehicle_part(ui.user, part)
	if(action == "ejectMechanism")
		var/index = text2num(params["index"])
		if(index < 1 || index > length(installed_mechanisms))
			return
		var/obj/machinery/machine = installed_mechanisms[index]
		installed_mechanisms.Cut(index, index + 1)
		if(!QDELETED(machine))
			machine.forceMove(drop_location())
		return TRUE

/obj/vehicle/sealed/car/cyberpunk/proc/cyberpunk_to_persistent_record()
	var/list/part_records = list()
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		part_records += list(part.cyberpunk_to_persistent_record())
	return list(
		"panel_open" = panel_open,
		"registered_owner" = registered_owner,
		"public_ignition" = public_ignition,
		"window_broken" = window_broken,
		"ignition_code" = vehicle_cryptokey?.code,
		"fuel" = fuel,
		"max_fuel" = max_fuel,
		"max_mechanism_slots" = max_mechanism_slots,
		"integrity" = atom_integrity,
		"max_integrity" = max_integrity,
		"parts" = part_records,
	)

/obj/vehicle/sealed/car/cyberpunk/proc/cyberpunk_apply_persistent_record(list/record)
	if(!islist(record))
		return
	var/list/part_records = record["parts"]
	if(islist(part_records))
		QDEL_LIST(vehicle_parts)
		vehicle_parts = list()
		for(var/list/part_record as anything in part_records)
			var/datum/cyberpunk_vehicle_part/part = cyberpunk_vehicle_part_from_persistent_record(part_record)
			if(part)
				vehicle_parts += part
	panel_open = !!record["panel_open"]
	registered_owner = record["registered_owner"]
	window_broken = !!record["window_broken"]
	public_ignition = max_drivers > 0 && !!record["public_ignition"] && !registered_owner
	if(public_ignition)
		clear_vehicle_ignition_key()
	else
		activate_vehicle_ignition(record["ignition_code"])
	recalculate_vehicle_body()
	max_fuel = max(0, isnum(record["max_fuel"]) ? record["max_fuel"] : max_fuel)
	fuel = clamp(isnum(record["fuel"]) ? record["fuel"] : 0, 0, max_fuel)
	max_integrity = max(max_integrity, isnum(record["max_integrity"]) ? record["max_integrity"] : max_integrity)
	atom_integrity = clamp(isnum(record["integrity"]) ? record["integrity"] : max_integrity, 1, max_integrity)
	current_speed = 0
	cy_velocity_x = 0
	cy_velocity_y = 0
	clear_control_vector()
	update_appearance(UPDATE_OVERLAYS)

/obj/vehicle/sealed/car/cyberpunk/proc/cyberpunk_after_persistent_restore(list/record)
	installed_mechanisms = list()
	for(var/obj/machinery/machine as anything in contents)
		if(!can_install_vehicle_mechanism(machine))
			break
		installed_mechanisms += machine
//CYBERPUNK BUILD - rebuild and delete before release

//CYBERPUNK BUILD - rebuild and delete before release
/client/proc/spawn_cyberpunk_vehicle()
	set name = "Create Cyberpunk Vehicle"
	set category = "Debug"
	if(!check_rights(R_SPAWN))
		return
	var/turf/spawn_turf = get_turf(mob)
	if(!spawn_turf)
		return
	var/list/options = list(
		"prototype car" = /obj/vehicle/sealed/car/cyberpunk,
		"АВИ" = /obj/vehicle/sealed/car/cyberpunk/avi,
		"Гравимашина" = /obj/vehicle/sealed/car/cyberpunk/grav_car,
		"microbike" = /obj/vehicle/sealed/car/cyberpunk/microbike,
		"bike" = /obj/vehicle/sealed/car/cyberpunk/bike,
		"standard car" = /obj/vehicle/sealed/car/cyberpunk/standard_car,
		"coupe" = /obj/vehicle/sealed/car/cyberpunk/coupe,
		"large car" = /obj/vehicle/sealed/car/cyberpunk/large_car,
		"minivan" = /obj/vehicle/sealed/car/cyberpunk/minivan,
		"cargo minivan" = /obj/vehicle/sealed/car/cyberpunk/cargo_minivan,
		"bus" = /obj/vehicle/sealed/car/cyberpunk/bus,
		"cargo truck" = /obj/vehicle/sealed/car/cyberpunk/cargo_truck,
		"Кузов кочевников" = /obj/structure/cyberpunk_nomad_body,
		"APC" = /obj/vehicle/sealed/car/cyberpunk/apc,
		"tank" = /obj/vehicle/sealed/car/cyberpunk/tank,
	)
	var/choice = tgui_input_list(mob, "Choose temporary vehicle type.", "Starlight vehicle", options)
	var/vehicle_type = options[choice] || /obj/vehicle/sealed/car/cyberpunk
	new vehicle_type(spawn_turf)
//CYBERPUNK BUILD - rebuild and delete before release


/obj/item/cyberpunk_vehicle_part/taximeter
	name = "модуль таксометра HoloPay"
	part_name = "Таксометр HoloPay"
	part_category = "taximeter"
	icon = 'icons/obj/economy.dmi'
	icon_state = "card_scanner"
	desc = "Устанавливается под открытый капот. В салоне водитель задаёт тариф и запускает счётчик."
	part_effect = "Ведёт отдельный счёт для каждого пассажира."

/obj/item/cyberpunk_vehicle_part/taximeter/attack_self(mob/user, modifiers)
	to_chat(user, span_notice(desc))
	return TRUE

/obj/item/cyberpunk_vehicle_part/taximeter/build_part_datum()
	var/datum/cyberpunk_vehicle_part/meter = ..()
	if(!meter.taxi_settings)
		meter.taxi_settings = list("base" = 10, "distance" = 2, "wait" = 5)
	return meter

/datum/design/cyberpunk_taximeter
	name = "Модуль таксометра HoloPay"
	desc = "Бортовой таксометр для городских перевозок."
	id = "cyberpunk_taximeter"
	build_type = AUTOLATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_vehicle_part/taximeter
	category = list(RND_CATEGORY_INITIAL, RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_ENGINEERING)

/datum/action/vehicle/sealed/cyberpunk_cabin
	name = "Салон"
	desc = "Ремень, блокировка дверей и расчёт за поездку."
	button_icon_state = "car_removekey"

/datum/action/vehicle/sealed/cyberpunk_cabin/Trigger(mob/clicker, trigger_flags)
	if(!..() || !vehicle_entered_target?.is_occupant(owner))
		return FALSE
	var/obj/vehicle/sealed/car/cyberpunk/car = vehicle_entered_target
	return car.open_cabin_menu(owner)

/obj/vehicle/sealed/car/cyberpunk/proc/can_use_cabin_menu(mob/living/person)
	return !QDELETED(src) && istype(person) && person.loc == src && is_occupant(person) && !person.stat && !person.incapacitated && max_drivers > 0

/obj/vehicle/sealed/car/cyberpunk/proc/cabin_options(mob/living/person)
	var/list/options = list()
	if(!can_use_cabin_menu(person))
		return options
	if(LAZYACCESS(cabin_pulls, person) && !(person in cabin_resistance))
		options["Сопротивляться"] = image(icon = 'icons/hud/screen_midnight.dmi', icon_state = "act_resist")
	options[(person in belted) ? "Отстегнуть ремень" : "Пристегнуться"] = image(icon = 'icons/hud/screen_alert.dmi', icon_state = "buckled")
	if(is_driver(person) && has_cabin_doors() && !window_broken)
		options[doors_locked ? "Открыть замки" : "Запереть двери"] = image(icon = 'icons/hud/screen_alert.dmi', icon_state = "locked")
	var/datum/cyberpunk_vehicle_part/meter = get_vehicle_part("taximeter")
	if(meter?.taxi_settings && meter.health > 0)
		options["Таксометр"] = image(icon = 'icons/obj/economy.dmi', icon_state = "card_scanner")
	return options

/obj/vehicle/sealed/car/cyberpunk/proc/open_cabin_menu(mob/living/person)
	// Passengers often have just the belt. Opening the menu must never toggle it.
	var/choice = show_radial_menu(person, src, cabin_options(person), tooltips = TRUE, autopick_single_option = FALSE, custom_check = CALLBACK(src, PROC_REF(can_use_cabin_menu), person))
	if(!choice || !(choice in cabin_options(person)))
		return FALSE
	switch(choice)
		if("Пристегнуться", "Отстегнуть ремень")
			if(cabin_action(person, "belt"))
				balloon_alert(person, (person in belted) ? "ремень пристёгнут" : "ремень отстёгнут")
				return TRUE
		if("Открыть замки", "Запереть двери")
			if(cabin_action(person, "lock"))
				balloon_alert(person, doors_locked ? "двери заперты" : "замки открыты")
				return TRUE
		if("Сопротивляться")
			return cabin_action(person, "resist")
		if("Таксометр")
			ui_interact(person)
			return TRUE
	return FALSE

/// Seated occupants have TRAIT_HANDS_BLOCKED. Only expose the cabin controls.
/datum/ui_state/vehicle_cabin/can_use_topic(obj/vehicle/sealed/car/cyberpunk/car, mob/user)
	if(user.loc != car || !car.is_occupant(user))
		return UI_CLOSE
	return user.stat || user.incapacitated ? UI_DISABLED : UI_INTERACTIVE

/obj/vehicle/sealed/car/cyberpunk/proc/toggle_taxi_business(mob/living/user)
	var/datum/cyberpunk_vehicle_part/meter = get_vehicle_part("taximeter")
	if(!meter?.taxi_settings || taxi_trip || !cabin_accessible(user) || !can_start_ignition(user))
		balloon_alert(user, "проверьте таксометр и ключ")
		return
	for(var/datum/cyberpunk_business/company as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(user))
		if(!company.contains_atom(src) || !company.is_owner(user) || !company.access_id)
			continue
		if(meter.taxi_settings["company"] && meter.taxi_settings["company"] != company.access_id)
			break
		var/linking = !meter.taxi_settings["company"]
		meter.taxi_settings["company"] = linking ? company.access_id : null
		company.add_history("[user.real_name] [linking ? "подключает" : "отключает"] таксометр [src].")
		balloon_alert(user, linking ? "таксометр привязан" : "привязка снята")
		return
	balloon_alert(user, "нужен владелец и территория предприятия")

/datum/cyberpunk_vehicle_part/proc/taxi_business()
	if(!taxi_settings?["company"])
		return null
	for(var/id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/company = SScyberpunk_property.cyberpunk_businesses[id]
		if(company.access_id == taxi_settings["company"])
			return company

/// One odometer per trip. Each consenting passenger starts at their own offsets.
/datum/cyberpunk_taxi_trip
	var/list/prices
	var/mob/living/driver
	var/datum/bank_account/recipient
	var/datum/cyberpunk_business/business
	var/list/riders = list()
	var/pixels = 0
	var/last_pixels = 0
	var/wait_time = 0
	var/last_sample

/datum/cyberpunk_taxi_trip/New(mob/living/operator, list/tariff, datum/cyberpunk_business/company)
	. = ..()
	driver = operator
	recipient = driver.get_bank_account()
	business = company
	prices = tariff.Copy()
	last_sample = world.time

/datum/cyberpunk_taxi_trip/Destroy()
	driver = null
	recipient = null
	business = null
	riders = null
	return ..()

/datum/cyberpunk_taxi_trip/proc/update_wait()
	if(pixels == last_pixels)
		wait_time += world.time - last_sample
	last_pixels = pixels
	last_sample = world.time

/datum/cyberpunk_taxi_trip/proc/accept(mob/living/passenger)
	var/datum/bank_account/account = passenger.get_bank_account()
	if(passenger == driver || riders[passenger] || !account || account == recipient || !account.has_money(prices["base"]) || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	riders[passenger] = list("payer" = account, "start" = pixels, "wait" = wait_time)
	return TRUE

/datum/cyberpunk_taxi_trip/proc/fare(mob/living/passenger)
	var/list/entry = riders[passenger]
	if(!entry)
		return 0
	var/total = prices["base"] + round((pixels - entry["start"]) / (10 * ICON_SIZE_X)) * prices["distance"] + round((wait_time - entry["wait"]) / (1 MINUTES)) * prices["wait"]
	return entry["stop"] ? min(total, entry["limit"]) : total

/datum/cyberpunk_taxi_trip/proc/settle(mob/living/passenger)
	var/list/entry = riders[passenger]
	if(!entry)
		return FALSE
	var/amount = fare(passenger)
	// Exited and mob_exit can both release the same seat. Close it before posting.
	riders -= passenger
	var/turf/stop = entry["stop"]
	if(stop)
		var/turf/arrival = get_turf(passenger)
		if(!arrival || arrival.z != stop.z || get_dist(arrival, stop) > 3 || pixels <= entry["start"] || !driver || get_turf(driver) != arrival)
			to_chat(driver, span_notice("Поездка не завершена. Пассажир не у места назначения."))
			return FALSE
	var/paid = !amount || ((!prices["company"] || business) && holopay_transaction(entry["payer"], recipient, amount, "Такси", business, driver))
	var/message = "Такси · [passenger] · [amount] кр. · [paid ? "оплачено" : "платёж не прошёл"]"
	to_chat(driver, span_notice(message))
	to_chat(passenger, span_notice(message))
	return paid

/obj/vehicle/sealed/car/cyberpunk/proc/finish_taxi_trip()
	if(!taxi_trip)
		return
	var/datum/cyberpunk_taxi_trip/trip = taxi_trip
	taxi_trip = null
	for(var/mob/living/rider as anything in trip.riders.Copy())
		trip.settle(rider)
	qdel(trip)

/obj/vehicle/sealed/car/cyberpunk/proc/cabin_data(mob/living/person)
	var/list/data = list(
		"cabin" = TRUE,
		"driver" = is_driver(person),
	)
	var/datum/cyberpunk_vehicle_part/meter = get_vehicle_part("taximeter")
	if(!meter?.taxi_settings || meter.health <= 0)
		return data
	var/list/settings = meter.taxi_settings
	var/datum/cyberpunk_business/company = meter.taxi_business()
	data["tariff"] = list("base" = settings["base"], "distance" = settings["distance"], "wait" = settings["wait"])
	data["merchant"] = settings["company"] ? (company?.name || "Предприятие недоступно") : "Частный водитель"
	data["editable"] = is_driver(person) && (!settings["company"] || company?.is_owner(person))
	if(company && is_driver(person) && company.can_sell(person))
		data["share"] = company.commission(person)
		data["limit"] = company.commission_limit(person)
	if(taxi_trip)
		data["trip"] = taxi_sequence
		var/list/fares = list()
		for(var/mob/living/rider as anything in taxi_trip.riders)
			if(rider == person || is_driver(person))
				fares += list(list("name" = rider.name, "due" = taxi_trip.fare(rider)))
		data["fares"] = fares
	return data

/obj/vehicle/sealed/car/cyberpunk/proc/cabin_action(mob/living/person, action, list/params)
	if(!can_use_cabin_menu(person))
		return FALSE
	switch(action)
		if("belt")
			if(person in belted)
				LAZYREMOVE(belted, person)
			else
				LAZYADD(belted, person)
			return TRUE
		if("lock")
			if(!is_driver(person) || !has_cabin_doors() || window_broken)
				return FALSE
			doors_locked = !doors_locked
			return TRUE
		if("resist")
			if(!LAZYACCESS(cabin_pulls, person))
				return FALSE
			LAZYOR(cabin_resistance, person)
			return TRUE
		if("acceptFare")
			if(!taxi_trip || params["trip"] != taxi_sequence || is_driver(person))
				return FALSE
			if(!taxi_trip.accept(person))
				balloon_alert(person, "проверьте счёт и баланс")
			return TRUE
	if(!is_driver(person))
		return FALSE
	if(action == "stopTaxi" && taxi_trip && params["trip"] == taxi_sequence)
		finish_taxi_trip()
		return TRUE
	var/datum/cyberpunk_vehicle_part/meter = get_vehicle_part("taximeter")
	if(taxi_trip || !meter?.taxi_settings || meter.health <= 0)
		return FALSE
	var/list/settings = meter.taxi_settings
	var/datum/cyberpunk_business/company = meter.taxi_business()
	if(settings["company"] && !company?.can_sell(person))
		balloon_alert(person, "нет доступа к кассе таксопарка")
		return FALSE
	if(action == "taxiShare")
		return company?.set_commission(person, params["share"])
	if(action == "setTariff" && (!company || company.is_owner(person)))
		for(var/field in list("base", "distance", "wait"))
			var/value = params[field]
			if(!isnum(value) || value != round(value) || value < 0 || value > 5000)
				return FALSE
		for(var/field in list("base", "distance", "wait"))
			settings[field] = params[field]
		return TRUE
	if(action != "startTaxi")
		return FALSE
	if(!person.get_bank_account() || !SSeconomy.is_cyberpunk_bank_online())
		balloon_alert(person, "проверьте счёт и банковскую сеть")
		return FALSE
	taxi_sequence++
	taxi_trip = new(person, settings, company)
	for(var/mob/living/rider as anything in occupants)
		if(!is_driver(rider))
			to_chat(rider, span_notice("Таксометр включён. Откройте «Салон», чтобы принять тариф."))
	return TRUE

/// A dispatch owns the aircraft and its two medics, never the patient or their belongings.
/obj/vehicle/ridden/cyberpunk/avi/automated/cp13_morgue
	name = "санитарный АВИ Хо Ши"
	desc = "Эвакуационный борт службы Хо Ши, дочернего предприятия Кримсон Тим."
	can_buckle = FALSE
	animate_movement = SLIDE_STEPS
	cyberpunk_route_corporation_id = CYBERPUNK_CORP_MEDICAL
	var/turf/evacuation_site

/obj/vehicle/ridden/cyberpunk/avi/automated/cp13_morgue/Destroy(force)
	// A destroyed aircraft normally drops its cargo on the current (possibly
	// open air) turf. Keep the patient at the last successful landing instead.
	if(evacuation_site)
		for(var/obj/structure/closet/body_bag/cargo in avi_cargo)
			if(cargo.loc == src)
				cargo.forceMove(evacuation_site)
	evacuation_site = null
	return ..()

/obj/vehicle/ridden/cyberpunk/avi/automated/cp13_morgue/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_MOVE_FLYING, INNATE_TRAIT)

/mob/living/basic/cyberpunk_corporate_agent/cp13_orderly
	agent_title = "санитар Хо Ши"
	service_lifetime = 5 MINUTES
	var/obj/structure/closet/body_bag/patient_bag

/mob/living/basic/cyberpunk_corporate_agent/cp13_orderly/Destroy(force)
	if(patient_bag?.loc == src)
		patient_bag.forceMove(get_turf(src))
	patient_bag = null
	return ..()

/datum/cp13_morgue_flight
	var/mob/living/carbon/human/patient
	var/obj/vehicle/ridden/cyberpunk/avi/automated/cp13_morgue/aircraft
	var/mob/living/basic/cyberpunk_corporate_agent/cp13_orderly/medic
	var/mob/living/basic/cyberpunk_corporate_agent/cp13_orderly/escort
	var/obj/structure/closet/body_bag/bag
	var/turf/roof
	var/turf/intake
	var/turf/landing
	var/turf/last_landing
	var/deadline

/datum/cp13_morgue_flight/New(mob/living/carbon/human/body)
	. = ..()
	patient = body

/datum/cp13_morgue_flight/Destroy(force)
	// Never drop a patient into open air or delete them along with a temporary NPC.
	if(!QDELETED(bag))
		if(bag.loc == medic && medic)
			bag.forceMove(get_turf(medic) || last_landing)
		else if(bag.loc == aircraft && aircraft)
			bag.forceMove(last_landing || get_turf(aircraft))
	bag = null
	patient = null
	QDEL_NULL(medic)
	QDEL_NULL(escort)
	QDEL_NULL(aircraft)
	roof = null
	intake = null
	landing = null
	last_landing = null
	return ..()

/datum/cp13_morgue_flight/proc/can_collect()
	if(QDELETED(patient) || patient.stat != DEAD || patient.buckled || patient.anchored)
		return FALSE
	if(isturf(patient.loc))
		return TRUE
	var/obj/structure/closet/body_bag/container = patient.loc
	if(!istype(container) || !isturf(container.loc) || container.anchored)
		return FALSE
	for(var/mob/living/other in container)
		if(other != patient)
			return FALSE
	return TRUE

/datum/cp13_morgue_flight/proc/start()
	if(deadline || !can_collect())
		return FALSE
	roof = cp13_morgue_roof()
	intake = cp13_morgue_intake()
	if(!roof || !intake || get_turf(patient) == intake || (locate(/obj/vehicle) in roof))
		return FALSE
	deadline = world.time + 4 MINUTES
	last_landing = roof
	aircraft = new(roof)
	aircraft.evacuation_site = roof
	medic = new(aircraft, CYBERPUNK_CORP_MEDICAL, "эвакуация")
	escort = new(aircraft, CYBERPUNK_CORP_MEDICAL, "эвакуация")
	medic.pixel_x -= 7
	escort.pixel_x += 7
	aircraft.visible_message(span_notice("[aircraft] отправляется за телом."))
	addtimer(CALLBACK(src, PROC_REF(run_flight)), 1 SECONDS)
	return TRUE

/datum/cp13_morgue_flight/proc/active()
	if(QDELETED(src) || world.time >= deadline || QDELETED(patient) || patient.stat != DEAD || QDELETED(aircraft))
		return FALSE
	if(QDELETED(medic) || QDELETED(escort) || medic.stat != CONSCIOUS || escort.stat != CONSCIOUS)
		return FALSE
	if(bag)
		return !QDELETED(bag) && patient.loc == bag && (bag.loc == aircraft || bag.loc == medic)
	return can_collect() && get_turf(patient) != intake

/// Keep aircraft out of enclosed buildings. For the metro and upper stories, approach
/// the nearest outdoor street tile and let the two orderlies take the stairs.
/datum/cp13_morgue_flight/proc/pick_landing(turf/target, remote)
	var/turf/center = target
	if(!remote)
		center = locate(target.x, target.y, intake.z)
	if(!center)
		return null
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/open/site in RANGE_TURFS(remote ? 6 : 12, center))
		var/distance = get_dist(site, center)
		if(distance < 1 || distance >= best_dist || isspaceturf(site) || isopenspaceturf(site))
			continue
		if(SSmapping.used_turfs[site] != SSmapping.used_turfs[center] || !aircraft.cyberpunk_avi_can_occupy(site))
			continue
		if(!remote && !cyberpunk_external_import_cruise_turf(site))
			continue
		if(locate(/obj/structure/stairs) in site)
			continue
		best = site
		best_dist = distance
		if(best_dist == 1)
			break
	return best

/// Navigation uses the regular AVI movement and shared pathfinding budget.
/datum/cp13_morgue_flight/proc/fly(turf/destination)
	if(!destination)
		return FALSE
	var/blocked_until = world.time + 15 SECONDS
	while(active() && aircraft.loc != destination && world.time < blocked_until)
		var/turf/before = get_turf(aircraft)
		aircraft.advance_avi_route(destination)
		if(!QDELETED(aircraft) && aircraft.loc != before)
			blocked_until = world.time + 15 SECONDS
		sleep(3)
	return active() && aircraft.loc == destination

/// The sector and the city have separate coordinate spaces. Transfer the whole
/// vehicle, with its crew and cargo aboard, only on the off-map cruise leg.
/datum/cp13_morgue_flight/proc/travel(turf/destination, remote)
	var/turf/cruise = cyberpunk_external_import_cruise_turf(roof)
	if(!cruise)
		return FALSE
	var/turf/approach = remote ? landing : cyberpunk_external_import_cruise_turf(landing)
	if(!approach)
		return FALSE
	var/homeward = destination == roof
	if(!fly(homeward ? approach : cruise))
		return FALSE
	if(remote)
		var/list/bounds = GLOB.cyberpunk_city_map_bounds["[cruise.z]"]
		var/turf/gateway = locate(bounds[MAP_MAXX], cruise.y, cruise.z)
		var/turf/entry = remote_entry()
		if(!gateway || !entry || !fly(homeward ? entry : gateway))
			return FALSE
		var/turf/arrival = homeward ? gateway : entry
		if(!aircraft.cyberpunk_avi_can_occupy(arrival) || !cyberpunk_overmap_transfer(aircraft, arrival))
			return FALSE
	if(!fly(homeward ? cruise : approach) || !fly(destination))
		return FALSE
	last_landing = destination
	aircraft.evacuation_site = destination
	return TRUE

/// Choose a local approach vector inside the reservation. Adjacent reservations
/// may share a Z level and must never be treated as part of this mission.
/datum/cp13_morgue_flight/proc/remote_entry()
	var/turf/best
	var/best_distance = 0
	for(var/direction in GLOB.cardinals)
		var/turf/site = landing
		for(var/i in 1 to 12)
			site = get_step(site, direction)
			if(!site || SSmapping.used_turfs[site] != SSmapping.used_turfs[landing] || !aircraft.cyberpunk_avi_can_occupy(site))
				break
			if(i > best_distance)
				best = site
				best_distance = i
	return best

/datum/cp13_morgue_flight/proc/disembark()
	medic.forceMove(last_landing)
	escort.forceMove(last_landing)
	aircraft.visible_message(span_notice("Два санитара Хо Ши выходят из [aircraft]."))

/// The two non-dense agents walk side by side, including on the roof stairs.
/datum/cp13_morgue_flight/proc/walk_crew_to(turf/goal, reach = 0)
	if(!goal || !active())
		return FALSE
	var/list/edges
	var/list/rejected = list()
	for(var/attempt in 1 to 12)
		if(!active() || !isturf(medic.loc) || escort.loc != medic.loc)
			return FALSE
		var/turf/origin = get_turf(medic)
		var/turf/waypoint = goal
		var/list/edge
		if(origin.z != goal.z)
			edges ||= cyberpunk_service_z_edges()
			edge = cyberpunk_service_z_next_edge(origin, goal, edges, rejected, walking = TRUE)
			if(!edge)
				return FALSE
			waypoint = cyberpunk_z_edge_approach(edge)
		var/distance = edge ? 0 : reach
		if(get_dist(origin, waypoint) > distance)
			var/path_limit = istype(SSmapping.used_turfs[origin], /datum/turf_reservation/cyberpunk_dungeon) ? 160 : 70
			var/list/path = get_path_to(medic, waypoint, max_distance = path_limit, mintargetdist = distance)
			if(!active())
				return FALSE
			if(!length(path))
				if(!edge)
					return FALSE
				rejected[cyberpunk_service_z_edge_key(edge)] = TRUE
				continue
			for(var/turf/next as anything in path)
				if(!active() || medic.loc != escort.loc || get_dist(medic, next) > 1)
					return FALSE
				var/direction = get_dir(medic, next)
				step(medic, direction)
				step(escort, direction)
				sleep(4)
				if(!active())
					return FALSE
				if(medic.loc != next || escort.loc != next)
					break
		if(!edge && medic.z == goal.z && get_dist(medic, goal) <= reach && (medic.loc == goal || medic.Adjacent(goal)))
			return TRUE
		if(edge && medic.loc == waypoint)
			if(!cyberpunk_walk_z_edge(medic, edge) || !cyberpunk_walk_z_edge(escort, edge))
				return FALSE
			sleep(4)
	return FALSE

/obj/structure/closet/body_bag/cp13_morgue
	name = "эвакуационный мешок Хо Ши"

/datum/cp13_morgue_flight/proc/load_patient()
	if(!active())
		return FALSE
	var/turf/pickup = get_turf(patient)
	if(!medic.Adjacent(pickup) || !escort.Adjacent(pickup))
		return FALSE
	// Even a patient lying directly on a dungeon exit needs to be picked up.
	// Show the crew working, then recheck for revival or a player moving them.
	medic.visible_message(span_notice("[medic] и [escort] готовят тело к эвакуации."))
	sleep(1 SECONDS)
	if(!active() || get_turf(patient) != pickup || !medic.Adjacent(pickup) || !escort.Adjacent(pickup))
		return FALSE
	if(isturf(patient.loc))
		bag = new /obj/structure/closet/body_bag/cp13_morgue(get_turf(patient))
		if(!patient.forceMove(bag))
			QDEL_NULL(bag)
			return FALSE
	else
		bag = patient.loc
	medic.patient_bag = bag
	if(!bag.forceMove(medic))
		return FALSE
	medic.visible_message(span_notice("[medic] и [escort] поднимают мешок с телом."))
	return TRUE

/proc/cp13_morgue_dungeon_at(turf/location)
	if(!location || !istype(SSmapping.used_turfs[location], /datum/turf_reservation/cyberpunk_dungeon))
		return null
	for(var/datum/cyberpunk_dungeon_instance/site as anything in GLOB.cyberpunk_dungeon_instances)
		if(site.contains_turf(location))
			return site
	return null

/datum/cp13_morgue_flight/proc/mission()
	if(!active())
		return FALSE
	var/turf/target = get_turf(patient)
	// Fly to the surface entrance, never directly into a dungeon reservation.
	var/datum/cyberpunk_dungeon_instance/dungeon = cp13_morgue_dungeon_at(target)
	var/obj/structure/cyberpunk_dungeon_entrance/entry
	if(dungeon)
		entry = dungeon.entry_ref?.resolve()
		if(!entry || entry.closed || !dungeon.generated || dungeon.closing || !dungeon.start_turf)
			return FALSE
		target = get_turf(entry)
	else if(istype(SSmapping.used_turfs[target], /datum/turf_reservation/cyberpunk_dungeon))
		return FALSE
	var/remote = !(target.z in SSmapping.get_connected_levels(roof.z))
	landing = pick_landing(target, remote)
	if(!landing || !travel(landing, remote))
		return FALSE
	disembark()
	if(dungeon)
		if(!walk_crew_to(target, 1) || QDELETED(entry) || !entry.enter_dungeon(medic))
			return FALSE
		if(!active() || QDELETED(entry) || !entry.enter_dungeon(escort))
			return FALSE
	if(!walk_crew_to(get_turf(patient), 1) || !load_patient())
		return FALSE
	if(dungeon)
		if(QDELETED(dungeon) || !walk_crew_to(dungeon.start_turf, 1) || QDELETED(dungeon))
			return FALSE
		if(!(locate(/obj/structure/cyberpunk_dungeon_exit) in dungeon.start_turf) || !dungeon.leave(medic) || !dungeon.leave(escort))
			return FALSE
	if(!walk_crew_to(landing, 1))
		return FALSE
	if(!medic.Adjacent(aircraft) || !bag.forceMove(aircraft))
		return FALSE
	medic.patient_bag = null
	aircraft.avi_cargo += bag
	medic.forceMove(aircraft)
	escort.forceMove(aircraft)
	aircraft.visible_message(span_notice("Санитары загружают тело в [aircraft]."))
	if(!travel(roof, remote))
		return FALSE
	disembark()
	medic.patient_bag = bag
	if(!bag.forceMove(medic))
		return FALSE
	aircraft.avi_cargo.Cut()
	if(!walk_crew_to(intake, 1))
		// A temporary obstruction on the stairs should not cost another flight.
		if(!active() || medic.z != roof.z)
			return FALSE
		sleep(2 SECONDS)
		if(!active() || !walk_crew_to(intake, 1))
			return FALSE
	medic.visible_message(span_notice("Бригада Хо Ши передаёт тело в городской морг."))
	medic.patient_bag = null
	// The intake handles registration and refrigeration on entry.
	return bag.forceMove(intake)

/datum/cp13_morgue_flight/proc/run_flight()
	if(!mission() && !QDELETED(src))
		log_game("CP13 morgue: retrieval interrupted, last landing [AREACOORD(last_landing)].")
	if(!QDELETED(src))
		qdel(src)
