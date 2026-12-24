/datum/loadout_item
	var/donator_level = BASIC_DONATOR_LEVEL
	var/cost = 1

/datum/loadout_item/to_ui_data()
	. = ..()
	.["cost"] = cp13_slot_cost()
	.["tier"] = donator_level
	if(cp13_test_catalog_open())
		.["buyback"] = cp13_catalog_buyback_prices(item_path)

// Removes item from the preferences menu, period. Use it only to remove stuff for ALL players.
/datum/loadout_item/proc/is_available()
	return TRUE

/// Starter clothing is intentionally plain. Other physical models come from city traders.
/datum/loadout_item/proc/cp13_starter()
	if(!cyberpunk_uses_city_comms())
		return TRUE
	if(ispath(item_path, /obj/item/organ/cyberimp))
		return FALSE
	if(cp13_test_catalog_open() || donator_level > 0)
		return TRUE
	return ispath(item_path, /obj/item/clothing/under/color) || ispath(item_path, /obj/item/clothing/under/pants) || ispath(item_path, /obj/item/clothing/under/cyberpunk_formal) || ispath(item_path, /obj/item/clothing/shoes/sneakers) || ispath(item_path, /obj/item/clothing/glasses/regular) || ispath(item_path, /obj/item/pen) || ispath(item_path, /obj/item/paper)

/datum/loadout_item/proc/cp13_slot_cost()
	return cyberpunk_uses_city_comms() ? 1 : cost
