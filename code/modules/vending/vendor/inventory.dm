//================================STOCKING IN ITEMS=================================

/**
 * Build the inventory of the vending machine from its product and record lists
 *
 * This builds up a full set of /datum/data/vending_products from the product list of the vending machine type
 * Arguments:
 * * productlist - the list of products that need to be converted
 * * recordlist - the list containing /datum/data/vending_product datums
 * * categories - A list in the format of product_categories to source category from
 * * startempty - should we set vending_product record amount from the product list (so it's prefilled at roundstart)
 * * premium - Whether the ending products shall have premium or default prices
 * * sale_source - Sale source profile used for Cyberpunk sale datums
 */
/obj/machinery/vending/proc/build_inventory(list/productlist, list/recordlist, list/categories, start_empty = FALSE, premium = FALSE, sale_source = null)
	PRIVATE_PROC(TRUE)

	var/inflation_value = HAS_TRAIT(SSeconomy, TRAIT_MARKET_CRASHING) ? SSeconomy.inflation_value() : 1
	default_price = round(initial(default_price) * inflation_value)
	extra_price = round(initial(extra_price) * inflation_value)

	QDEL_LIST(recordlist)

	var/list/product_to_category = list()
	for (var/list/category as anything in categories)
		for (var/product_key in category["products"])
			product_to_category[product_key] = category

	for(var/typepath in productlist)
		var/amount = productlist[typepath]

		var/obj/item/temp = typepath
		var/datum/data/vending_product/new_record = new
		new_record.name = capitalize(declent_ru_initial(temp::name, NOMINATIVE, temp::name))
		new_record.product_path = typepath
		if(!start_empty)
			new_record.amount = amount
		new_record.max_amount = amount
		new_record.cyberpunk_base_amount = amount
		new_record.cyberpunk_sale_source = sale_source || cyberpunk_sale_source
		new_record.cyberpunk_sale_entry = get_cyberpunk_sale_entry_for_type(typepath, new_record.cyberpunk_sale_source, premium)

		///Prices of vending machines are all increased uniformly.
		if(new_record.cyberpunk_sale_entry)
			new_record.price = new_record.cyberpunk_sale_entry.get_price(default_price, extra_price, inflation_value, premium)
		else
			var/custom_price = round(initial(temp.custom_price) * inflation_value)
			if(!premium)
				new_record.price = custom_price || default_price
			else
				var/premium_custom_price = round(initial(temp.custom_premium_price) * inflation_value)
				if(!premium_custom_price && custom_price) //For some ungodly reason, some premium only items only have a custom_price
					new_record.price = extra_price + custom_price
				else
					new_record.price = premium_custom_price || extra_price

		new_record.age_restricted = initial(temp.age_restricted)
		new_record.colorable = !!(initial(temp.greyscale_config) && initial(temp.greyscale_colors) && (initial(temp.flags_1) & IS_PLAYER_COLORABLE_1))
		new_record.category = product_to_category[typepath]
		recordlist += new_record

/**
 * Builds all available inventories for the vendor - standard, contraband and premium
 *
 * Arguments
 * start_empty - bool to pass into build_inventory that determines whether a product entry starts with available stock or not
*/
/obj/machinery/vending/proc/build_inventories(start_empty = FALSE)
	var/list/custom_products = list()
	for(var/datum/data/vending_product/custom_product as anything in product_records)
		if(custom_product.cyberpunk_custom_assortment)
			custom_products += custom_product
	product_records -= custom_products
	build_inventory(products, product_records, product_categories, start_empty, FALSE, cyberpunk_sale_source)
	product_records += custom_products
	build_inventory(contraband, hidden_records, list(list("name" = "Contraband", "icon" = "mask", "products" = contraband)), start_empty, TRUE, cyberpunk_hidden_sale_source)
	build_inventory(premium, coin_records, list(list("name" = "Premium", "icon" = "coins", "products" = premium)), start_empty, TRUE, cyberpunk_sale_source)
	cyberpunk_energy_stock_added = FALSE
	rotate_cyberpunk_sale_stock(TRUE)

/obj/machinery/vending/proc/should_use_cyberpunk_sale_rotation()
	return cyberpunk_sale_rotation_enabled && !cyberpunk_business_id && !istype(src, /obj/machinery/vending/custom)

/obj/machinery/vending/proc/maybe_rotate_cyberpunk_sale_stock()
	if(!should_use_cyberpunk_sale_rotation())
		return FALSE
	if(world.time < cyberpunk_next_sale_rotation)
		return FALSE
	return rotate_cyberpunk_sale_stock(FALSE)

/obj/machinery/vending/proc/rotate_cyberpunk_sale_stock(force = FALSE)
	if(!should_use_cyberpunk_sale_rotation())
		return FALSE
	if(!force && world.time < cyberpunk_next_sale_rotation)
		return FALSE
	sync_cyberpunk_energy_stock()
	sync_cyberpunk_subscription_stock()
	cyberpunk_next_sale_rotation = world.time + get_cyberpunk_corporate_supply_interval()
	var/corporate_supply = !!get_cyberpunk_supply_corporation()
	var/market_supply = cp13_market_vendor()
	for(var/datum/data/vending_product/record as anything in product_records + coin_records + hidden_records)
		if(!record.cyberpunk_sale_entry && !(corporate_supply && record.cyberpunk_subscription_only))
			record.cyberpunk_sale_available = TRUE
			continue
		var/returned_count = LAZYLEN(record.returned_products)
		var/base_amount = record.cyberpunk_base_amount || record.max_amount
		var/rotated_amount = (cyberpunk_fixed_supply || !record.cyberpunk_sale_entry) ? base_amount : record.cyberpunk_sale_entry.get_rotated_stock_amount(base_amount)
		rotated_amount = CEILING(rotated_amount * get_cyberpunk_corporate_stock_multiplier(), 1)
		if(corporate_supply)
			LAZYSET(cyberpunk_supply_targets, record, rotated_amount)
			record.cyberpunk_sale_available = rotated_amount > 0 || record.amount > 0
			continue
		if(market_supply && !cp13_market_can_supply(record.product_path))
			rotated_amount = length(record.cyberpunk_warehouse_items)
		record.cyberpunk_sale_available = rotated_amount > 0 || returned_count > 0
		record.amount = rotated_amount + returned_count
	return TRUE

//Better would be to make constructable child
/obj/machinery/vending/RefreshParts()
	SHOULD_CALL_PARENT(FALSE)
	eject_cyberpunk_warehouse_stock()

	//compress all product categories into an linear list
	if(product_categories)
		products.Cut()
		for(var/list/category as anything in product_categories)
			products |= category["products"]

	//locate canister
	var/obj/item/vending_refill/canister = refill_canister ? locate(refill_canister) in component_parts : null

	//build the records, if we have a canister make the records empty so we can refill it from the canister else make it max amount
	build_inventories(start_empty = !isnull(canister))

	//fill the records if we have an canister
	if(canister)
		restock(canister)

/**
 * Refill a vending machine from a refill canister
 *
 * This takes the products from the refill canister and then fills the products, contraband and premium product categories
 *
 * Arguments:
 * * canister - the vending canister we are refilling from
 */
/obj/machinery/vending/proc/restock(obj/item/vending_refill/canister)
	. = 0

	//to initialize product category & cargo ordered canisters for the 1st time
	if(!canister.products)
		canister.products = products?.Copy() || list()
		canister.contraband = contraband?.Copy() || list()
		canister.premium = premium?.Copy() || list()

	var/list/datum/data/vending_product/record_list
	var/list/canister_list
	var/market_supply = cp13_market_vendor()

	for(var/i in 1 to 3)
		switch(i)
			if (1)
				record_list = product_records
				canister_list = canister.products
			if (2)
				record_list = hidden_records
				canister_list = canister.contraband
			else
				record_list = coin_records
				canister_list = canister.premium
		if(!record_list.len || !canister_list.len)
			continue

		for(var/datum/data/vending_product/record as anything in record_list)
			if(market_supply && !cp13_market_can_supply(record.product_path))
				continue
			var/diff = min(record.max_amount - record.amount, canister_list[record.product_path] || 0)
			if (diff > 0)
				canister_list[record.product_path] -= diff
				if(!canister_list[record.product_path])
					canister_list -= record.product_path
				record.amount += diff
				. += diff

//===========================VENDING OUT ITEMS================================
/obj/machinery/vending/Exited(atom/movable/gone, direction)
	. = ..()
	for(var/datum/data/vending_product/record in product_records + coin_records + hidden_records)
		if(gone in record.returned_products)
			record.returned_products -= gone
			record.amount -= 1
			break

/**
 * The entire shebang of vending the picked item. Processes the vending and initiates the payment for the item.
 * arguments:
 * greyscale_colors - greyscale config for the item we're about to vend, if any
 */
/obj/machinery/vending/proc/vend(list/params, mob/user, list/greyscale_colors)
	PROTECTED_PROC(TRUE)

	. = TRUE
	maybe_rotate_cyberpunk_sale_stock()
	var/datum/data/vending_product/item_record = locate(params["ref"])
	var/list/record_to_check = product_records + coin_records
	if(extended_inventory)
		record_to_check = product_records + coin_records + hidden_records
	if(!item_record || !istype(item_record) || !item_record.product_path)
		return
	if(!item_record.cyberpunk_sale_available)
		speak("Sold out of [item_record.name].")
		flick(icon_deny, src)
		return
	var/price_to_use = get_cyberpunk_business_vending_price(item_record.price, item_record.name, item_record)
	if(item_record in hidden_records)
		if(!extended_inventory)
			return
	else if (!(item_record in record_to_check))
		message_admins("Vending machine exploit attempted by [ADMIN_LOOKUPFLW(user)]!")
		return
	if(item_record.cyberpunk_subscription_only && !can_buy_cyberpunk_subscription_stock(user))
		speak("Этот товар доступен по корпоративной подписке.")
		return
	if (item_record.amount <= 0)
		speak("Sold out of [item_record.name].")
		flick(icon_deny, src)
		return
	var/obj/item/prepared
	if(!all_products_free)
		// Here we do additional handing ahead of the payment component's logic, such as age restrictions and additional logging
		var/obj/item/card/id/card_used
		var/mob/living/living_user
		if(isliving(user))
			living_user = user
			card_used = living_user.get_idcard(TRUE)
		if(QDELETED(card_used))
			speak("You do not possess an ID to purchase [item_record.name].")
			return

		if(age_restrictions && item_record.age_restricted && (!card_used.registered_age || card_used.registered_age < AGE_MINOR))
			speak("You are not of legal age to purchase [item_record.name].")
			if(!(user in GLOB.narcd_underages))
				aas_config_announce(/datum/aas_config_entry/vendomat_age_control, list(
					"PERSON" = usr.name,
					"LOCATION" = get_area_name(src),
					"VENDOR" = name,
					"PRODUCT" = item_record.name
				), src, list(RADIO_CHANNEL_SECURITY))
				GLOB.narcd_underages += user
			flick(icon_deny, src)
			return

		// Check the actual bundle before charging. A return or a warehouse lot already exists.
		if(cp13_market_vendor() && !length(item_record.returned_products) && !length(item_record.cyberpunk_warehouse_items))
			prepared = cp13_prepare_market_item(item_record.product_path)
			if(!prepared)
				speak("Поставка [item_record.name] недоступна.")
				return
		if(!proceed_payment(card_used, living_user, item_record, price_to_use, params["discountless"]))
			qdel(prepared)
			return

	if(last_shopper != REF(user) || purchase_message_cooldown < world.time)
		var/vend_response = vend_reply || "Благодарим за использование [replacetext(src.name, "\improper ", "")]!"
		speak(vend_response)
		purchase_message_cooldown = world.time + 5 SECONDS
		//This is not the best practice, but it's safe enough here since the chances of two people using a machine with the same ref in 5 seconds is fuck low
		last_shopper = REF(user)
	if(icon_vend) //Show the vending animation if needed
		flick(icon_vend, src)

	// Always give out free returned stuff first, e.g. to avoid walling a traitor objective in a bag behind paid items
	var/sold_name = business_product_name(item_record)
	var/obj/item/vended_item = dispense(item_record, get_turf(src), dispense_returned = LAZYLEN(item_record.returned_products), prepared = prepared)
	if(prepared && prepared != vended_item)
		qdel(prepared)
	if(!vended_item)
		return
	if(cyberpunk_business_id && sold_name != business_product_name(item_record))
		update_static_data_for_all_viewers()

	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(iscarbon(user) && (corporation?.id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)))
		cyberpunk_record_benn_biodata(src, "benn_self_analysis", "Benn vending order", branded_service = TRUE)
		cyberpunk_record_benn_biodata(src, "benn_gene_registry", "Benn vending order: genetic registry", 1, 1, branded_service = TRUE)
		cyberpunk_collect_benn_dna_sample(user, "Medical vending order: DNA storage", corporation_id = corporation.id)
	if(greyscale_colors)
		vended_item.set_greyscale(colors=greyscale_colors)
	if(isliving(user) && route_cyberpunk_starlight_purchase(user, vended_item))
		SSblackbox.record_feedback("nested tally", "vending_machine_usage", 1, list("[type]", "[item_record.product_path]"))
		return
	if(IsReachableBy(user) && user.put_in_hands(vended_item))
		to_chat(user, span_notice("You take [sold_name] out of the slot."))
		vended_item.do_pickup_animation(user, src)
	else
		to_chat(user, span_warning("[capitalize(format_text(item_record.name))] falls onto the floor!"))
	SSblackbox.record_feedback("nested tally", "vending_machine_usage", 1, list("[type]", "[item_record.product_path]"))

/**
 * Common proc that dispenses an item. Called when the item is vended, or gotten some other way.
 *
 * Arguments
 * * datum/data/vending_product/item_record - the vending record which contains the information of the item to dispense
 * * atom/spawn_location - location to dispense the item to
 * * silent - should we play the vending sound
 * * dispense_returned - are we vending out an returned item
*/
/obj/machinery/vending/proc/dispense(datum/data/vending_product/item_record, atom/spawn_location, silent = FALSE, dispense_returned = FALSE, obj/item/prepared)
	SHOULD_NOT_OVERRIDE(TRUE)

	if(!silent)
		playsound(src, 'sound/machines/machine_vend.ogg', 50, TRUE, extrarange = -3)

	var/obj/item/vended_item = null
	var/from_warehouse = FALSE
	if(dispense_returned)
		vended_item = LAZYACCESS(item_record.returned_products, LAZYLEN(item_record.returned_products)) //first in, last out
		vended_item.forceMove(spawn_location)
	else if(item_record.amount)
		from_warehouse = length(item_record.cyberpunk_warehouse_items) > 0
		if(from_warehouse)
			vended_item = dispense_cyberpunk_warehouse_item(item_record, spawn_location)
			if(!vended_item)
				return null
		else if(prepared || cp13_market_vendor())
			vended_item = prepared || cp13_prepare_market_item(item_record.product_path)
			if(QDELETED(vended_item) || !vended_item.forceMove(spawn_location))
				qdel(vended_item)
				return null
		else
			vended_item = new item_record.product_path(spawn_location)
		if(vended_item.type in contraband)
			ADD_TRAIT(vended_item, TRAIT_CONTRABAND, INNATE_TRAIT)
		item_record.amount--

	on_dispense(vended_item, dispense_returned)
	if(!dispense_returned && !from_warehouse)
		apply_cyberpunk_corporate_supply_quality(vended_item)
	use_energy(active_power_usage)

	SEND_SIGNAL(src, COMSIG_VENDING_DISPENSED, vended_item)

	return vended_item

/**
 * A proc meant to perform custom behavior on newly dispensed items.
 *
 * Arguments
 * * obj/item/vended_item - the item that has just been dispensed
 * * dispense_returned - is this item an returned product
*/
/obj/machinery/vending/proc/on_dispense(obj/item/vended_item, dispense_returned = FALSE)
	PROTECTED_PROC(TRUE)

	return

/**
 * Handles payment processing: discounts, logging, balance change etc.
 * arguments:
 * paying_id_card - the id card that will be billed for the product.
 * mob_paying - the mob that is trying to purchase the item.
 * product_to_vend - the product record of the item we're trying to vend.
 * price_to_use - price of the item we're trying to vend.
 * discountless - whether or not to apply discounts
 */
/obj/machinery/vending/proc/proceed_payment(obj/item/card/id/paying_id_card, mob/living/mob_paying, datum/data/vending_product/product_to_vend, price_to_use, discountless)
	PROTECTED_PROC(TRUE)

	//returned items are free
	if(LAZYLEN(product_to_vend.returned_products))
		return TRUE

	//account to use. optional cause we handle cash on hand transfers as well
	var/datum/bank_account/account = paying_id_card.registered_account
	if(cyberpunk_business_id)
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(cyberpunk_business_id)
		if(!business?.get_account() || !has_business_vending_module() || !SSeconomy.is_cyberpunk_bank_online())
			return FALSE
		if(HAS_SILICON_ACCESS(mob_paying) || isdrone(mob_paying))
			return TRUE

	//deduct money from person
	if(!discountless && account?.account_job?.paycheck_department == payment_department)
		price_to_use = max(round(price_to_use * DEPARTMENT_DISCOUNT), 1) //No longer free, but signifigantly cheaper.
	var/financed = cy_finance_purchase(mob_paying, account, price_to_use)
	if(!financed && (attempt_charge(src, mob_paying, price_to_use) & COMPONENT_OBJ_CANCEL_CHARGE))
		speak("You do not possess the funds to purchase [product_to_vend.name].")
		flick(icon_deny,src)
		return FALSE

	if(!financed)
		account?.cy_benn_cashback(mob_paying, price_to_use, "retail")
	//transfer money to machine
	SSblackbox.record_feedback("amount", "vending_spent", price_to_use)
	log_econ("[price_to_use][MONEY_NAME] were inserted into [src] by [account?.account_holder || mob_paying.name] to buy [product_to_vend].")
	credits_contained += round(price_to_use * VENDING_CREDITS_COLLECTION_AMOUNT)
	//CYBERPUNK BUILD - rebuild and delete before release
	cyberpunk_business_record_sale(price_to_use, business_product_name(product_to_vend))
	cyberpunk_corporate_record_sale(price_to_use, product_to_vend.name)
	SScyberpunk_corporations.record_cyberpunk_corporate_activity("starlight", "market", 1, max(0, round(price_to_use * 0.02)), "vending purchase: [product_to_vend.name]")
	var/vendor_corporation_id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(src))
	if(vendor_corporation_id && vendor_corporation_id != "starlight")
		SScyberpunk_corporations.record_cyberpunk_corporate_activity(vendor_corporation_id, "sales", 1, max(0, round(price_to_use * 0.01)), "corporate vending purchase: [product_to_vend.name]")
	if(SScyberpunk_corporations.cyberpunk_corporation_has_edict("starlight", "starlight_self_statistics"))
		SScyberpunk_corporations.record_cyberpunk_corporate_activity("starlight", "market", 1, 0, "purchase telemetry: [product_to_vend.name]")
	if(vendor_corporation_id && SScyberpunk_corporations.cyberpunk_corporation_has_edict(vendor_corporation_id, "[vendor_corporation_id]_supply_cert"))
		SScyberpunk_corporations.record_cyberpunk_corporate_activity(vendor_corporation_id, "supply", 1, max(0, round(price_to_use * 0.01)), "certified vending supply: [product_to_vend.name]")
	//CYBERPUNK BUILD - rebuild and delete before release
	return TRUE
