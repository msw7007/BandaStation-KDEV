/obj/machinery/power/cyberpunk_corporate_energy_uplink
	name = "corporate energy uplink"
	desc = "Stores surplus local grid power in a corporation's remote energy reserve."
	icon = 'modular_bandastation/energy/icons/power_machines.dmi'
	icon_state = "corporate_uplink"
	base_icon_state = "corporate_uplink"
	density = TRUE
	anchored = TRUE
	use_power = NO_POWER_USE
	circuit = /obj/item/circuitboard/machine/cyberpunk_corporate_energy_uplink
	var/active = TRUE
	var/corporation_id = CYBERPUNK_CORP_RYAZNOV
	var/input_level = 50 KILO WATTS
	var/supplier_account_id

/obj/machinery/power/cyberpunk_corporate_energy_uplink/Initialize(mapload)
	. = ..()
	connect_to_network()
	START_PROCESSING(SSmachines, src)

/obj/machinery/power/cyberpunk_corporate_energy_uplink/Destroy()
	STOP_PROCESSING(SSmachines, src)
	return ..()

/obj/machinery/power/cyberpunk_corporate_energy_uplink/process()
	if(!active || !anchored || !powernet)
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(!corporation)
		return
	var/free_capacity = corporation.cyberpunk_energy_reserve_limit - corporation.cyberpunk_energy_reserve
	var/energy = FLOOR(min(surplus(), power_to_energy(input_level), free_capacity), 1)
	if(energy <= 0)
		return
	if(supplier_account_id && !corporation.pay_cyberpunk_energy_supplier(supplier_account_id, energy))
		return
	add_load(corporation.add_cyberpunk_energy(energy, "corporate energy uplink"))

/obj/machinery/power/cyberpunk_corporate_energy_uplink/proc/can_manage_supplier_account(mob/user)
	var/mob/living/supplier = user
	return istype(supplier) && supplier.get_bank_account()?.account_id == supplier_account_id

/obj/machinery/power/cyberpunk_corporate_energy_uplink/attackby(obj/item/item, mob/user, list/modifiers, list/attack_modifiers)
	if(!istype(item, /obj/item/card/id))
		return ..()
	var/obj/item/card/id/card = item
	var/account_id = card.registered_account?.account_id
	if(!account_id)
		balloon_alert(user, "на карте нет счёта")
		return
	if(supplier_account_id && supplier_account_id != account_id && !can_manage_supplier_account(user))
		balloon_alert(user, "счёт уже привязан")
		return
	supplier_account_id = account_id
	balloon_alert(user, "счёт для выплат привязан")

/obj/machinery/power/cyberpunk_corporate_energy_uplink/examine(mob/user)
	. = ..()
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(in_range(user, src) || isobserver(user))
		. += span_notice("Linked corporation: [corporation?.name || corporation_id].")
		. += span_notice("Reserve: [round((corporation?.cyberpunk_energy_reserve || 0) / (1 KILO JOULES))] kJ.")

/obj/machinery/power/cyberpunk_corporate_energy_uplink/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	ui_interact(user)
	return TRUE

/obj/machinery/power/cyberpunk_corporate_energy_uplink/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkPowerSource", name)
		ui.open()

/obj/machinery/power/cyberpunk_corporate_energy_uplink/ui_data(mob/user)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	return list(
		"name" = name,
		"kind" = "corporate_uplink",
		"active" = active,
		"anchored" = anchored,
		"connected" = !isnull(powernet),
		"can_generate" = anchored && !isnull(powernet),
		"output" = display_power(input_level, convert = FALSE),
		"base_output" = display_power(input_level, convert = FALSE),
		"power_output" = 1,
		"heat" = 20,
		"heat_ratio" = 0,
		"safe_heat" = 0,
		"critical_heat" = 0,
		"wear" = 0,
		"wear_ratio" = 0,
		"max_wear" = 0,
		"integrity" = round(atom_integrity || 0, 0.1),
		"max_integrity" = max_integrity,
		"integrity_ratio" = clamp((atom_integrity || 0) / max(max_integrity, 1), 0, 1),
		"corp" = corporation_id,
		"technology" = null,
		"special" = list(
			"kind" = "corporate_uplink",
			"corporation" = corporation?.name || corporation_id,
			"corporation_id" = corporation_id,
			"reserve_kj" = round((corporation?.cyberpunk_energy_reserve || 0) / (1 KILO JOULES)),
			"reserve_limit_kj" = round((corporation?.cyberpunk_energy_reserve_limit || 0) / (1 KILO JOULES)),
			"input_level" = display_power(input_level, convert = FALSE),
			"supplier_account_id" = supplier_account_id,
			"purchase_price_per_kj" = corporation?.cyberpunk_energy_purchase_price_per_kj || 0,
			"can_clear_supplier" = supplier_account_id && can_manage_supplier_account(user),
		),
	)

/obj/machinery/power/cyberpunk_corporate_energy_uplink/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	switch(action)
		if("toggle")
			active = !active
			. = TRUE
		if("clear_supplier")
			if(supplier_account_id && can_manage_supplier_account(ui.user))
				supplier_account_id = null
				. = TRUE
		if("set_corporation")
			if(supplier_account_id && !can_manage_supplier_account(ui.user))
				return FALSE
			var/new_corp = params["corporation"]
			if(new_corp in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_GOVERNMENT))
				corporation_id = new_corp
				. = TRUE
		if("adjust_input")
			var/delta = text2num(params["delta"])
			if(isnum(delta))
				input_level = clamp(input_level + delta, 5 KILO WATTS, 500 KILO WATTS)
				. = TRUE

/obj/machinery/power/cyberpunk_generator/corporate_collector
	name = "corporate energy collector"
	desc = "Buys remote corporate energy and injects it into the local powernet."
	icon = 'modular_bandastation/energy/icons/power_machines.dmi'
	icon_state = "corporate_collector"
	base_icon_state = "corporate_collector"
	base_power_gen = 50 KILO WATTS
	corp_manufacturer = CYBERPUNK_CORP_RYAZNOV
	circuit = /obj/item/circuitboard/machine/cyberpunk_corporate_collector
	var/provider_corporation_id = CYBERPUNK_CORP_RYAZNOV
	var/customer_account_id = null
	var/customer_business_id
	var/subscription_enabled = FALSE
	var/subscription_until = 0
	var/subscription_price = 750
	var/subscription_duration = 5 MINUTES

/obj/machinery/power/cyberpunk_generator/corporate_collector/get_effective_power_gen()
	. = ..()
	if(subscription_enabled)
		return min(base_power_gen, .)

/obj/machinery/power/cyberpunk_generator/corporate_collector/process_generator(seconds_per_tick)
	if(!customer_account_id)
		return FALSE
	if(customer_business_id)
		var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(customer_business_id)
		if(!company?.contains_atom(src) || company.account_id != customer_account_id || company.restoring || company.restore_snapshot)
			return FALSE
	var/energy = power_to_energy(get_effective_power_gen())
	var/datum/cyberpunk_corporation/provider = SScyberpunk_corporations.get_cyberpunk_corporation(provider_corporation_id)
	if(!provider || energy <= 0 || provider.cyberpunk_energy_reserve < energy)
		return FALSE
	if(subscription_enabled)
		if(world.time >= subscription_until && !renew_energy_subscription(provider))
			return FALSE
	else if(!provider.charge_cyberpunk_energy_customer(customer_account_id, energy, "energy collector sale"))
		return FALSE
	provider.use_cyberpunk_energy(energy, "energy collector")
	return TRUE

/obj/machinery/power/cyberpunk_generator/corporate_collector/proc/renew_energy_subscription(datum/cyberpunk_corporation/provider)
	var/datum/bank_account/customer = SSeconomy.get_bank_accounts()["[customer_account_id]"]
	if(!customer?.adjust_money(-subscription_price, "[provider.name]: energy subscription"))
		return FALSE
	provider.add_funds(subscription_price, "energy subscription")
	subscription_until = world.time + subscription_duration
	return TRUE

/obj/machinery/power/cyberpunk_generator/corporate_collector/proc/can_manage_energy_account(mob/user)
	var/mob/living/customer = user
	if(!customer_account_id || !istype(customer))
		return FALSE
	if(customer_business_id)
		var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(customer_business_id)
		return company?.account_id == customer_account_id && company.has_access(customer, CYBERPUNK_BUSINESS_ACCESS_FINANCE)
	return customer.get_bank_account()?.account_id == customer_account_id

/obj/machinery/power/cyberpunk_generator/corporate_collector/proc/local_business(mob/user)
	RETURN_TYPE(/datum/cyberpunk_business)
	if(!isliving(user))
		return null
	for(var/id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(id)
		if(company?.contains_atom(src) && company.has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
			return company
	return null

/obj/machinery/power/cyberpunk_generator/corporate_collector/proc/link_payer(mob/living/user, datum/bank_account/account)
	if(!istype(user) || !account || (customer_account_id && !can_manage_energy_account(user)))
		return FALSE
	// Resolve business cards on the server, including cards used as the active ID.
	var/datum/cyberpunk_business/payer
	for(var/id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(id)
		if(company?.account_id == account.account_id)
			if(!company.contains_atom(src) || !company.has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
				return FALSE
			payer = company
			break
	if(!payer && user.get_bank_account() != account)
		return FALSE
	if(customer_account_id == account.account_id)
		return TRUE
	set_active(FALSE)
	customer_account_id = account.account_id
	customer_business_id = payer?.id
	subscription_enabled = FALSE
	subscription_until = 0
	return TRUE

/obj/machinery/power/cyberpunk_generator/corporate_collector/proc/capture_billing()
	var/list/settings = list("provider" = provider_corporation_id, "subscription" = subscription_enabled)
	if(customer_business_id)
		var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(customer_business_id)
		if(company?.contains_atom(src))
			settings["business"] = company.get_access_id()
	else if(customer_account_id)
		var/datum/bank_account/account = SSeconomy.get_bank_accounts()["[customer_account_id]"]
		if(account)
			settings["personal"] = SSeconomy.get_cyberpunk_contract_participant_key(null, account)
	return settings

/obj/machinery/power/cyberpunk_generator/corporate_collector/proc/restore_billing(list/settings, mob/living/user, obj/machinery/computer/business_terminal/terminal)
	if(!islist(settings))
		return
	set_active(FALSE)
	if(SScyberpunk_corporations.get_cyberpunk_corporation(settings["provider"]))
		provider_corporation_id = settings["provider"]
	if(!user)
		return
	// Account IDs and paid intervals expire at round end. Rebind only the verified payer.
	var/datum/bank_account/account
	if(settings["business"] && istype(terminal))
		var/datum/cyberpunk_business/company = SScyberpunk_property.get_cyberpunk_business(terminal.business_id)
		if(company && company.terminal == terminal && company.get_access_id() == settings["business"])
			account = company.get_account()
	else if(settings["personal"] && settings["personal"] == SSeconomy.get_cyberpunk_contract_participant_key(user, user.get_bank_account()))
		account = user.get_bank_account()
	if(link_payer(user, account))
		subscription_enabled = !!settings["subscription"]

/obj/machinery/power/cyberpunk_generator/corporate_collector/attackby(obj/item/item, mob/user, list/modifiers, list/attack_modifiers)
	if(istype(item, /obj/item/card/id))
		var/obj/item/card/id/card = item
		balloon_alert(user, link_payer(user, card.registered_account) ? "счёт привязан" : "нет доступа к счёту")
		return
	return ..()

/obj/machinery/power/cyberpunk_generator/corporate_collector/examine(mob/user)
	. = ..()
	var/datum/cyberpunk_corporation/provider = SScyberpunk_corporations.get_cyberpunk_corporation(provider_corporation_id)
	if(in_range(user, src) || isobserver(user))
		. += span_notice("Provider: [provider?.name || provider_corporation_id]. Reserve: [round((provider?.cyberpunk_energy_reserve || 0) / (1 KILO JOULES))] kJ.")
		. += span_notice("Customer account: [customer_account_id || "not linked"].")

/obj/machinery/power/cyberpunk_generator/corporate_collector/get_cyberpunk_power_ui_data(mob/user)
	var/datum/cyberpunk_corporation/provider = SScyberpunk_corporations.get_cyberpunk_corporation(provider_corporation_id)
	return list(
		"kind" = "corporate_collector",
		"provider" = provider?.name || provider_corporation_id,
		"provider_id" = provider_corporation_id,
		"reserve_kj" = round((provider?.cyberpunk_energy_reserve || 0) / (1 KILO JOULES)),
		"reserve_limit_kj" = round((provider?.cyberpunk_energy_reserve_limit || 0) / (1 KILO JOULES)),
		"customer_account_id" = customer_account_id,
		"available_business" = local_business(user)?.name,
		"payer_business" = customer_business_id ? SScyberpunk_property.get_cyberpunk_business(customer_business_id)?.name : null,
		"estimated_price" = provider ? round(provider.get_cyberpunk_energy_price(power_to_energy(get_effective_power_gen())), 0.01) : 0,
		"subscription_enabled" = subscription_enabled,
		"subscription_price" = subscription_price,
		"subscription_minutes" = subscription_duration / (1 MINUTES),
		"subscription_remaining" = CEILING(max(0, subscription_until - world.time) / (1 SECONDS), 1),
		"can_manage_account" = can_manage_energy_account(user),
	)

/obj/machinery/power/cyberpunk_generator/corporate_collector/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(action == "toggle" && !can_manage_energy_account(ui.user))
		return FALSE
	return ..()

/obj/machinery/power/cyberpunk_generator/corporate_collector/handle_cyberpunk_power_ui_act(action, list/params, mob/user)
	if(customer_account_id && !can_manage_energy_account(user))
		return FALSE
	switch(action)
		if("link_business")
			var/datum/cyberpunk_business/company = local_business(user)
			return link_payer(user, company?.get_account())
		if("link_personal")
			var/mob/living/customer = user
			return istype(customer) && link_payer(customer, customer.get_bank_account())
		if("set_provider")
			if(subscription_enabled || subscription_until > world.time)
				return FALSE
			var/new_provider = params["provider"]
			if(new_provider in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_GOVERNMENT))
				provider_corporation_id = new_provider
				return TRUE
		if("clear_account")
			customer_business_id = null
			customer_account_id = null
			subscription_enabled = FALSE
			subscription_until = 0
			set_active(FALSE)
			return TRUE
		if("toggle_subscription")
			if(!can_manage_energy_account(user))
				return FALSE
			subscription_enabled = !subscription_enabled
			// Require an explicit restart before charging under a different tariff.
			set_active(FALSE)
			return TRUE
	return FALSE

/obj/machinery/power/cyberpunk_generator/corporate_collector/apartment
	name = "apartment energy collector"
	desc = "A compact grid meter for residential power."
	icon = 'modular_bandastation/energy/icons/apartment_collector.dmi'
	icon_state = "collector_off"
	base_icon_state = "collector"
	base_power_gen = 5 KILO WATTS
	max_integrity = 180
	circuit = /obj/item/circuitboard/machine/cyberpunk_corporate_collector/apartment
	subscription_price = 75

/obj/machinery/power/cyberpunk_generator/corporate_collector/apartment/get_effective_power_gen()
	return min(base_power_gen, ..())

/obj/machinery/power/cyberpunk_generator/corporate_collector/apartment/update_icon_state()
	. = ..()
	icon_state = active ? "collector_on" : "collector_off"
