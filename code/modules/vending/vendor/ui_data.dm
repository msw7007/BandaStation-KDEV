///Helper to create a typepath to be used in the UI
#define SANITIZED_PATH(path)(replacetext(replacetext("[path]", "/obj/item/", ""), "/", "-"))

/obj/machinery/vending/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet_batched/vending),
	)

/obj/machinery/vending/ui_interact(mob/user, datum/tgui/ui)
	if(SEND_SIGNAL(src, COMSIG_VENDING_UI_INTERACT, user, ui) & VENDING_DENIED)
		if(icon_deny)
			flick(icon_deny, src)
		return

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Vending", name)
		ui.open()

/**
 * Returns a list of given product records of the vendor to be used in UI.
 * arguments:
 * records - list of records available
 * categories - list of categories available
 * premium - bool of whether a record should be priced by a custom/premium price or not
 */
/obj/machinery/vending/proc/collect_records_for_static_data(list/records, list/categories, premium)
	PROTECTED_PROC(TRUE)

	var/static/list/default_category = list(
		"name" = "Products",
		"icon" = "cart-shopping",
	)

	var/list/out_records = list()

	for (var/datum/data/vending_product/record as anything in records)
		var/list/static_record = list(
			path = SANITIZED_PATH(record.product_path),
			name = business_product_name(record),
			price = get_cyberpunk_business_vending_price(record.price, record.name, record),
			ref = REF(record),
			colorable = record.colorable,
			subscriptionOnly = record.cyberpunk_subscription_only,
		)
		if(record.cyberpunk_sale_entry)
			static_record["tier"] = record.cyberpunk_sale_entry.tier
			static_record["rarity"] = record.cyberpunk_sale_entry.rarity
			static_record["sale_source"] = record.cyberpunk_sale_source

		var/atom/printed = record.product_path
		// If it's not GAGS and has no innate colors we have to care about, we use DMIcon
		if(ispath(printed, /atom) \
			&& (!initial(printed.greyscale_config) || !initial(printed.greyscale_colors)) \
			&& !initial(printed.color) \
		)
			static_record["icon"] = initial(printed.icon)
			static_record["icon_state"] = initial(printed.icon_state)

		var/list/category = record.category || default_category
		if (!isnull(category))
			if (!(category["name"] in categories))
				categories[category["name"]] = list("icon" = category["icon"])

			static_record["category"] = category["name"]

		if (premium)
			static_record["premium"] = TRUE

		out_records += list(static_record)

	return out_records

/obj/machinery/vending/ui_static_data(mob/user)
	maybe_rotate_cyberpunk_sale_stock()
	var/list/data = list()
	if(ad_list.len)
		data["ad"] = ad_list[rand(1, ad_list.len)]
	data["all_products_free"] = all_products_free
	data["department"] = payment_department
	data["jobDiscount"] = DEPARTMENT_DISCOUNT
	data["product_records"] = list()
	data["displayed_currency_icon"] = displayed_currency_icon
	data["displayed_currency_name"] = " [displayed_currency_name]"

	var/list/categories = list()

	data["product_records"] = collect_records_for_static_data(product_records, categories)
	data["coin_records"] = collect_records_for_static_data(coin_records, categories, premium = TRUE)
	data["hidden_records"] = collect_records_for_static_data(hidden_records, categories, premium = TRUE)

	data["categories"] = categories

	return data


/**
 * Returns the balance that the vendor will use for proceeding payment. Most vendors would want to use the user's
 * card's account credits balance.
 * arguments:
 * passed_id - the id card that will be billed for the product
 */
/obj/machinery/vending/proc/fetch_balance_to_use(obj/item/card/id/passed_id)
	PROTECTED_PROC(TRUE)

	return passed_id.registered_account.account_balance

/obj/machinery/vending/ui_data(mob/user)
	maybe_rotate_cyberpunk_sale_stock()
	. = list()
	if(can_change_cyberpunk_corporate_markup(user))
		.["corporateMarkup"] = cyberpunk_corporate_markup_percent
	.["ryaznovScrapPrice"] = get_ryaznov_scrap_offer(user)
	.["corporateChip"] = get_cyberpunk_service_chip_offer()
	.["corporateAid"] = get_cyberpunk_local_aid(user)
	.["canOrderStock"] = can_order_cyberpunk_starlight_stock(user)
	if(cyberpunk_business_id || cyberpunk_corporate_vendor_id)
		.["canConfigureAssortment"] = can_configure_cyberpunk_assortment(user)
	.["subscriptionStock"] = can_buy_cyberpunk_subscription_stock(user)
	.["starlightContractTurnIn"] = can_submit_cyberpunk_starlight_contract(user)
	.["diagnostics"] = get_cyberpunk_vendor_diagnostic_offer(user)
	var/datum/cyberpunk_corporation/supply_corporation = get_cyberpunk_supply_corporation()
	.["cargoTracking"] = supply_corporation?.has_edict("starlight_log_observation") && supply_corporation.is_subscribed(user)
	var/mob/living/customer = user
	var/datum/cyberpunk_corporation/provider = get_cyberpunk_vendor_service_corporation()
	if(istype(customer) && is_operational && provider?.reorganized)
		.["corporateSubscription"] = list(
			"name" = provider.name,
			"benefits" = provider.edict_subscription_description,
			"edictServices" = length(provider.active_edicts) || provider.is_subscribed(customer) || provider.id == CYBERPUNK_CORP_RYAZNOV,
			"price" = provider.get_subscription_cost(),
			"subscribed" = provider.is_subscribed(customer),
			"services" = provider.get_available_services_ui(),
		)

	var/obj/item/card/id/card_used
	var/held_cash = 0
	if(isliving(user))
		var/mob/living/living_user = user
		card_used = living_user.get_idcard(TRUE)
		held_cash = living_user.tally_physical_credits()

	var/list/user_data = null
	if(card_used?.registered_account)
		user_data = list()
		user_data["name"] = card_used.registered_account.account_holder
		user_data["cash"] = fetch_balance_to_use(card_used) + held_cash
		if(card_used.registered_account.account_job)
			user_data["job"] = card_used.registered_account.account_job.title
			user_data["department"] = card_used.registered_account.account_job.paycheck_department
		else
			user_data["job"] = "No Job"
			user_data["department"] = DEPARTMENT_UNASSIGNED
	.["user"] = user_data

	.["stock"] = list()
	for (var/datum/data/vending_product/product_record as anything in product_records + coin_records + hidden_records)
		.["stock"][SANITIZED_PATH(product_record.product_path)] = list(
			amount = product_record.amount,
			free = length(product_record.returned_products)
		)

	if(prob(10) && ad_list.len)
		.["ad"] = ad_list[rand(1, ad_list.len)]

	.["extended_inventory"] = extended_inventory

/obj/machinery/vending/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("buy_corporate_subscription", "request_corporate_service", "edict_services")
			var/mob/living/customer = ui.user
			var/datum/cyberpunk_corporation/provider = get_cyberpunk_vendor_service_corporation()
			if(!istype(customer) || !is_operational || !provider?.reorganized || !customer.can_perform_action(src, FORBID_TELEKINESIS_REACH))
				return FALSE
			if(action == "edict_services")
				switch(provider.id)
					if(CYBERPUNK_CORP_BENN)
						cy_benn_services(customer, provider)
					if(CYBERPUNK_CORP_RYAZNOV)
						cy_ryaznov_services(customer, provider)
					if(CYBERPUNK_CORP_STARLIGHT)
						cy_starlight_services(customer, provider)
					if(CYBERPUNK_CORP_MEDICAL)
						cy_crimson_services(customer, provider)
				return TRUE
			if(action == "buy_corporate_subscription")
				if(params["price"] != provider.get_subscription_cost())
					to_chat(customer, span_warning("Цена подписки изменилась. Проверьте сумму."))
					return TRUE
				return provider.subscribe(customer)
			var/service_id = params["service"]
			if(!(service_id in list("medical", "body", "stealth", "chemistry", "technical", "salvage", "fortify", "power", "delivery", "return", "transport", "influence")))
				return FALSE
			return provider.request_service(customer, service_id)
		if("configure_assortment")
			return configure_cyberpunk_assortment(ui.user)
		if("set_corporate_markup")
			var/mob/living/customer = ui.user
			if(!can_change_cyberpunk_corporate_markup(customer))
				return FALSE
			var/markup = tgui_input_number(customer, "Наценка в процентах. Введите отрицательное число для скидки.", name, cyberpunk_corporate_markup_percent, 500, -100)
			if(isnull(markup) || !can_change_cyberpunk_corporate_markup(customer))
				return FALSE
			cyberpunk_corporate_markup_percent = round(clamp(markup, -100, 500))
			update_static_data_for_all_viewers()
			return TRUE
		if("sell_ryaznov_scrap")
			return buy_ryaznov_scrap(ui.user)
		if("corporate_diagnostics", "print_corporate_diagnostics")
			return run_cyberpunk_vendor_diagnostics(ui.user, action == "print_corporate_diagnostics")
		if("attach_cargo_tracker")
			return attach_starlight_tracking(ui.user)
		if("submit_starlight_contract")
			var/mob/living/customer = ui.user
			if(!istype(customer) || !can_submit_cyberpunk_starlight_contract(customer) || !is_operational || !customer.can_perform_action(src, FORBID_TELEKINESIS_REACH))
				return FALSE
			return SSeconomy.submit_cyberpunk_contract_terminal_item(customer, src, customer.get_active_held_item(), CYBERPUNK_CORP_STARLIGHT)
		if("buy_corporate_chip")
			return buy_cyberpunk_service_chip(ui.user)
		if("corporate_local_aid", "corporate_aid_drone")
			return request_cyberpunk_local_aid(ui.user, action == "corporate_aid_drone")
		if("order_missing_stock")
			var/datum/data/vending_product/product = locate(params["ref"])
			if(!istype(product))
				return FALSE
			return order_cyberpunk_starlight_stock(ui.user, product)
		if("vend")
			. = vend(params, ui.user)
		if("select_colors")
			var/datum/data/vending_product/product = locate(params["ref"])
			if(!istype(product))
				return FALSE
			var/atom/fake_atom = product.product_path
			var/config = initial(fake_atom.greyscale_config)
			if(!config)
				return FALSE

			var/list/allowed_configs = list("[config]")
			if(ispath(fake_atom, /obj/item))
				var/obj/item/item = fake_atom
				if(initial(item.greyscale_config_worn))
					allowed_configs += "[initial(item.greyscale_config_worn)]"
				if(initial(item.greyscale_config_inhand_left))
					allowed_configs += "[initial(item.greyscale_config_inhand_left)]"
				if(initial(item.greyscale_config_inhand_right))
					allowed_configs += "[initial(item.greyscale_config_inhand_right)]"
			var/datum/greyscale_modify_menu/menu = new(
				src, ui.user, allowed_configs, CALLBACK(src, PROC_REF(_vend_greyscale), params, ui.user),
				starting_icon_state=initial(fake_atom.icon_state),
				starting_config = initial(fake_atom.greyscale_config),
				starting_colors = initial(fake_atom.greyscale_colors)
			)
			menu.ui_interact(ui.user)
			return TRUE

/**
 * Vends a greyscale modified item.
 * arguments:
 * menu - greyscale config menu that has been used to vend the item
 */
/obj/machinery/vending/proc/_vend_greyscale(list/params, mob/user, datum/greyscale_modify_menu/menu)
	PRIVATE_PROC(TRUE)

	if(user != menu.user)
		return
	vend(params, user, menu.split_colors)

#undef SANITIZED_PATH
