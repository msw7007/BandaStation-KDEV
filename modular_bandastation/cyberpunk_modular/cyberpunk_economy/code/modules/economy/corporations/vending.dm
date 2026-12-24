//CYBERPUNK CORPORATIONS - corporate vending network integration.
GLOBAL_LIST_EMPTY(cyberpunk_corporate_supply_depots)

/obj/machinery/vending
	var/cyberpunk_corporate_vendor_id
	var/cyberpunk_corporate_vendor_sales = 0
	var/cyberpunk_corporate_vendor_revenue = 0
	var/corp_manufacturer
	var/cyberpunk_energy_stock_added = FALSE
	var/list/cyberpunk_supply_targets
	var/datum/weakref/cyberpunk_supply_courier
	var/cyberpunk_supply_retry_at = 0

/// A physical stockroom container. Staff can replenish it by putting goods inside.
/obj/structure/closet/crate/cyberpunk_corporate_supply_depot
	name = "склад пополнения автоматов"
	desc = "Положите сюда товары для корпоративных автоматов. Грузы забираются из закрытого ящика."
	anchored = TRUE
	var/corporation_id
	var/list/initial_supply

/obj/structure/closet/crate/cyberpunk_corporate_supply_depot/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_corporate_supply_depots += src
	if(mapload)
		for(var/product_type in initial_supply)
			for(var/index in 1 to initial_supply[product_type])
				if(ispath(product_type, /obj/item/stack))
					var/obj/item/stack/template = product_type
					new product_type(src, initial(template.amount), FALSE)
				else
					new product_type(src)

/obj/structure/closet/crate/cyberpunk_corporate_supply_depot/Destroy()
	GLOB.cyberpunk_corporate_supply_depots -= src
	return ..()

/obj/structure/closet/crate/cyberpunk_corporate_supply_depot/benn
	name = "склад автоматов Бэнь"
	corporation_id = "benn"
	initial_supply = list(/obj/item/reagent_containers/hypospray/medipen/salbutamol/benn = 12, /obj/item/reagent_containers/hypospray/medipen/atropine = 8, /obj/item/reagent_containers/applicator/pill/epinephrine/benn = 8)

/obj/structure/closet/crate/cyberpunk_corporate_supply_depot/ryaznov
	name = "склад автоматов Рязнова"
	corporation_id = "ryaznov"
	initial_supply = list(/obj/item/stock_parts/power_store/cell = 10, /obj/item/stock_parts/power_store/battery = 10, /obj/item/stack/cable_coil = 10, /obj/item/crowbar/ryaznov_prybar = 8, /obj/item/multitool/ryaznov_gridkey = 8)

/obj/structure/closet/crate/cyberpunk_corporate_supply_depot/starlight
	name = "склад автоматов Старлайта"
	corporation_id = "starlight"
	initial_supply = list(/obj/item/flashlight/starlight_beacon = 12, /obj/item/cyberpunk_delivery_beacon = 12)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/corporate_supply
	parent_type = /obj/vehicle/ridden/cyberpunk/avi/warehouse/restock_drone
	name = "дрон пополнения корпоративного автомата"
	var/datum/weakref/vendor_ref
	var/datum/weakref/product_ref
	var/datum/weakref/freight_ref
	var/use_depot_quality = TRUE

/obj/vehicle/ridden/cyberpunk/avi/warehouse/corporate_supply/cyberpunk_avi_unload_cargo()
	var/obj/structure/closet/crate/freight = freight_ref?.resolve()
	var/arrived = freight?.loc == src
	. = ..()
	if(. && arrived)
		var/obj/machinery/vending/vendor = vendor_ref?.resolve()
		vendor?.accept_cyberpunk_corporate_supply(product_ref?.resolve(), freight, use_depot_quality)

/// Restrict synthetic city stock, leaving off-site and free service machines alone.
/obj/machinery/vending/proc/cp13_market_vendor()
	return cyberpunk_reorganized_corporations() && !all_products_free && !istype(src, /obj/machinery/vending/custom) && (cyberpunk_business_id || is_station_level(z))

/obj/machinery/vending/proc/process_cyberpunk_corporate_supply()
	if(is_operational)
		var/datum/cyberpunk_corporation/provider = get_cyberpunk_vendor_service_corporation()
		if(provider?.reorganized)
			if(provider.id == CYBERPUNK_CORP_MEDICAL)
				cy_crimson_process(provider)
			else if(provider.id == CYBERPUNK_CORP_RYAZNOV)
				cy_ry_circuit(provider)
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(!corporation || !length(cyberpunk_supply_targets) || world.time < cyberpunk_supply_retry_at || cyberpunk_supply_courier?.resolve())
		return
	cyberpunk_supply_retry_at = world.time + 30 SECONDS
	var/turf/landing
	for(var/direction in GLOB.cardinals)
		var/turf/candidate = get_step(src, direction)
		if(isopenturf(candidate) && !isspaceturf(candidate) && !candidate.is_blocked_turf(exclude_mobs = TRUE))
			landing = candidate
			break
	if(!landing)
		return
	for(var/datum/data/vending_product/product as anything in cyberpunk_supply_targets.Copy())
		if(!(product in (product_records + coin_records + hidden_records)))
			cyberpunk_supply_targets -= product
			continue
		var/shortage = cyberpunk_supply_targets[product] - max(0, product.amount - LAZYLEN(product.returned_products))
		if(shortage <= 0)
			cyberpunk_supply_targets -= product
			continue
		if(purchase_cyberpunk_corporate_supply(corporation, landing, product, shortage))
			return
		for(var/obj/structure/closet/crate/cyberpunk_corporate_supply_depot/depot as anything in GLOB.cyberpunk_corporate_supply_depots)
			if(depot.corporation_id != corporation.id || depot.opened)
				continue
			var/list/lot = list()
			for(var/obj/item/item in depot.contents)
				if(item.type != product.product_path || (item.item_flags & ABSTRACT))
					continue
				lot += item
				if(length(lot) >= shortage)
					break
			if(length(lot) && dispatch_cyberpunk_corporate_supply(depot, landing, product, lot))
				return

/obj/machinery/vending/proc/dispatch_cyberpunk_corporate_supply(obj/structure/closet/crate/cyberpunk_corporate_supply_depot/depot, turf/landing, datum/data/vending_product/product, list/lot)
	var/turf/loading = get_turf(depot)
	if(!loading)
		return FALSE
	var/obj/structure/closet/crate/freight = new(loading)
	freight.name = "груз автомата: [product.name]"
	freight.anchored = FALSE
	var/phase = cy_phase_restock()
	if(!phase && !launch_cyberpunk_corporate_supply(loading, landing, product, freight))
		qdel(freight)
		return FALSE
	for(var/obj/item/item as anything in lot)
		item.forceMove(freight)
	if(phase)
		cy_phase_crate(freight, landing, product, TRUE)
	return TRUE

/obj/machinery/vending/proc/launch_cyberpunk_corporate_supply(turf/loading, turf/landing, datum/data/vending_product/product, obj/structure/closet/crate/freight, from_depot = TRUE)
	var/obj/vehicle/ridden/cyberpunk/avi/warehouse/corporate_supply/courier = new(loading)
	courier.cyberpunk_route_corporation_id = cyberpunk_corporate_vendor_id
	courier.cyberpunk_priority_delivery = cyberpunk_corporate_vendor_id == CYBERPUNK_CORP_STARLIGHT
	courier.use_depot_quality = from_depot
	if(!courier.start_cyberpunk_avi_delivery(loading, landing, list(freight)))
		qdel(courier)
		return FALSE
	courier.vendor_ref = WEAKREF(src)
	courier.product_ref = WEAKREF(product)
	courier.freight_ref = WEAKREF(freight)
	cyberpunk_supply_courier = WEAKREF(courier)
	return TRUE

/obj/machinery/vending/proc/purchase_cyberpunk_corporate_supply(datum/cyberpunk_corporation/corporation, turf/landing, datum/data/vending_product/product, shortage)
	if(!SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	var/is_stack = ispath(product.product_path, /obj/item/stack)
	var/obj/item/stack/stack_type = is_stack ? product.product_path : null
	var/units_per_product = is_stack ? max(1, initial(stack_type.amount)) : 1
	var/datum/cyberpunk_business/supplier
	var/stock_key
	var/stock_amount
	var/best_price = cyberpunk_external_trade_price(product.product_path)
	for(var/business_id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/candidate = SScyberpunk_property.cyberpunk_businesses[business_id]
		if(!candidate.legal || !candidate.warehouse_enabled || !candidate.warehouse_valid || !candidate.get_account() || !candidate.validate_unload_zone())
			continue
		if(length(candidate.warehouse_sell_links) && !(corporation.id in candidate.warehouse_sell_links))
			continue
		for(var/label in candidate.warehouse_stock)
			var/available = candidate.get_sellable_stock_amount(label, product.product_path, units_per_product)
			if(available < units_per_product)
				continue
			var/price = candidate.get_stock_price(label, null, corporate_buyer_id = corporation.id)
			if(price >= best_price)
				continue
			best_price = price
			supplier = candidate
			stock_key = label
			stock_amount = min(shortage, FLOOR(available / units_per_product, 1))
	if(!supplier)
		return FALSE
	var/turf/loading = get_turf(supplier.get_unload_zone())
	if(!loading)
		return FALSE
	var/units = stock_amount * units_per_product
	var/list/packet = supplier.take_stock(stock_key, units, product.product_path, bundle_size = units_per_product)
	if(!packet)
		return FALSE
	// Materialize only the abstract remainder before payment. Physical lots keep their own payload.
	var/list/prepared = list()
	if(!is_stack && cyberpunk_reorganized_corporations())
		var/missing = units - length(packet["items"])
		for(var/index in 1 to missing)
			var/obj/item/item = cp13_prepare_market_item(product.product_path)
			if(!item)
				QDEL_LIST(prepared)
				supplier.receive_stock(stock_key, packet)
				return FALSE
			prepared += item
	var/cost = units * best_price
	var/reason = "Пополнение автомата [corporation.name]: [product.name]"
	if(packet["amount"] != units || !corporation.charge_funds(cost, reason))
		QDEL_LIST(prepared)
		supplier.receive_stock(stock_key, packet)
		return FALSE
	var/obj/structure/closet/crate/freight = new(loading)
	freight.name = "груз автомата от «[supplier.name]»"
	freight.anchored = FALSE
	var/phase = cy_phase_restock()
	if(!phase && !launch_cyberpunk_corporate_supply(loading, landing, product, freight, from_depot = FALSE))
		QDEL_LIST(prepared)
		qdel(freight)
		supplier.receive_stock(stock_key, packet)
		corporation.get_account()?.adjust_money(cost, "Возврат за несостоявшийся рейс")
		return FALSE
	var/unpacked = units - length(prepared)
	for(var/obj/item/item as anything in prepared)
		item.forceMove(freight)
	for(var/list/record as anything in packet["items"])
		unpacked -= record["stack_amount"] || 1
		if(!is_stack)
			cyberpunk_persistent_restore_movable(record, freight, null, loading, null)
			continue
		var/remaining = record["stack_amount"] || 1
		var/list/bundle = record.Copy()
		while(remaining > 0)
			var/pack_amount = min(remaining, units_per_product)
			bundle["stack_amount"] = pack_amount
			cyberpunk_persistent_restore_movable(bundle, freight, null, loading, null)
			remaining -= pack_amount
	for(var/unit in 1 to CEILING(unpacked / units_per_product, 1))
		if(is_stack)
			new stack_type(freight, min(unpacked, units_per_product), FALSE)
			unpacked -= units_per_product
		else
			new product.product_path(freight)
	if(phase)
		cy_phase_crate(freight, landing, product, FALSE)
	supplier.record_income(cost, reason)
	return TRUE

/obj/machinery/vending/proc/accept_cyberpunk_corporate_supply(datum/data/vending_product/product, obj/structure/closet/crate/freight, use_depot_quality)
	if(!get_cyberpunk_supply_corporation() || !(product in (product_records + coin_records + hidden_records)) || !Adjacent(freight))
		return FALSE
	var/turf/landing = get_turf(freight)
	for(var/obj/item/item in freight.contents.Copy())
		if(item.type != product.product_path)
			continue
		if(use_depot_quality)
			apply_cyberpunk_corporate_supply_quality(item)
		var/list/lot = cyberpunk_persistent_capture_movable(item, landing, landing, null)
		if(!lot)
			continue
		lot["vending_bundle"] = TRUE
		LAZYADD(product.cyberpunk_warehouse_items, list(lot))
		product.amount++
		product.cyberpunk_sale_available = TRUE
		qdel(item)
	if(!length(freight.contents))
		qdel(freight)
	cyberpunk_supply_courier = null
	update_appearance()
	return TRUE

/obj/machinery/vending/proc/get_cyberpunk_supply_corporation()
	RETURN_TYPE(/datum/cyberpunk_corporation)
	if(!has_corporate_vending_module())
		return null
	return SScyberpunk_corporations.get_cyberpunk_corporation(cyberpunk_corporate_vendor_id)

/obj/machinery/vending/proc/get_cyberpunk_vendor_service_corporation()
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(corporation || !cyberpunk_reorganized_corporations() || !cyberpunk_business_id || !has_business_vending_module())
		return corporation
	for(var/datum/cyberpunk_machine_module/corporate_vending_bus/chip as anything in cyberpunk_machine_modules)
		if(istype(chip))
			return SScyberpunk_corporations.get_cyberpunk_corporation(SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(chip.corp_manufacturer))
	return null

/obj/machinery/vending/proc/clear_cyberpunk_corporate_vendor()
	if(!cyberpunk_corporate_vendor_id)
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(cyberpunk_corporate_vendor_id)
	if(corporation)
		corporation.vendor_registry -= REF(src)
		corporation.service_sources -= REF(src)
	cyberpunk_corporate_vendor_id = null
	corp_manufacturer = "independent"
	update_static_data_for_all_viewers()

/obj/machinery/vending/proc/has_cyberpunk_supply_certification()
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_vendor_service_corporation()
	if(corporation?.id == CYBERPUNK_CORP_STARLIGHT)
		return corporation.has_edict("starlight_stock")
	if(corporation?.id == CYBERPUNK_CORP_MEDICAL)
		return corporation.has_edict("crimson_stock")
	var/edict = "[corporation?.id]_supply_cert"
	return corporation?.has_edict(edict)

/obj/machinery/vending/proc/get_cyberpunk_corporate_stock_multiplier()
	return has_cyberpunk_supply_certification() ? 1.15 : 1

/obj/machinery/vending/proc/get_cyberpunk_corporate_supply_interval()
	if(!get_cyberpunk_supply_corporation())
		return cyberpunk_sale_rotation_interval
	var/day_duration = SScyberpunk_round?.cyberpunk_round_real_day || cyberpunk_sale_rotation_interval
	if(!has_cyberpunk_supply_certification())
		return day_duration
	return day_duration / (cyberpunk_corporate_vendor_id == CYBERPUNK_CORP_STARLIGHT ? 3 : 2)

/obj/machinery/vending/proc/apply_cyberpunk_corporate_supply_quality(obj/item/product)
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(!product || !(corporation?.id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)))
		return
	// Returned goods retain their condition; only newly supplied goods use this profile.
	product.cyberpunk_quality = has_cyberpunk_supply_certification() ? 95 : 75
	product.recalculate_cyberpunk_weapon_stats()
	product.recalculate_cyberpunk_equipment_stats()

/obj/machinery/vending/proc/sync_cyberpunk_energy_stock()
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(corporation?.reorganized && (corporation.id in list(CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_RYAZNOV)))
		cy_sync_workshop_stock(corporation)
		return
	if(cyberpunk_energy_stock_added || !corporation)
		return
	var/list/energy_products
	if(corporation.has_edict("ryaznov_energy_supply"))
		energy_products = list(/obj/item/stock_parts/power_store/cell = 4, /obj/item/stock_parts/power_store/battery = 4, /obj/item/stack/cable_coil = 5)
	else if(corporation.id == CYBERPUNK_CORP_STARLIGHT && (corporation.has_edict("starlight_trade_analysis") || corporation.has_edict("starlight_cargo_tracking") || corporation.has_edict("starlight_log_help")))
		energy_products = list(/obj/item/cyberpunk_delivery_beacon = 4)
	else
		return
	cyberpunk_energy_stock_added = TRUE
	for(var/product_type in energy_products)
		var/already_stocked = FALSE
		for(var/datum/data/vending_product/existing as anything in product_records)
			if(existing.product_path == product_type)
				already_stocked = TRUE
				break
		if(already_stocked)
			continue
		var/obj/item/product = product_type
		var/datum/data/vending_product/record = new
		record.product_path = product_type
		record.name = initial(product.name)
		record.cyberpunk_base_amount = energy_products[product_type]
		record.max_amount = record.cyberpunk_base_amount
		record.amount = 0
		record.cyberpunk_sale_source = cyberpunk_sale_source
		record.cyberpunk_sale_entry = get_cyberpunk_sale_entry_for_type(product_type, cyberpunk_sale_source)
		record.price = record.cyberpunk_sale_entry.get_price(default_price, extra_price)
		product_records += record

/// Add purchase requests, not free parts. The supplier or depot must actually provide stock.
/obj/machinery/vending/proc/cy_sync_workshop_stock(datum/cyberpunk_corporation/company)
	var/list/requests = list()
	if(company.has_edict("ryaznov_charge"))
		requests[/obj/item/stock_parts/power_store/battery] = 4
	if(company.has_edict("ryaznov_ramp"))
		requests[/obj/item/mod/module/storage] = 2
		requests[/obj/item/mecha_parts/mecha_equipment/drill] = 2
	if(company.has_edict("ryaznov_evac"))
		requests[/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov] = 2
	if(company.has_edict("starlight_storage") || company.has_edict("starlight_market"))
		requests[/obj/item/cyberpunk_delivery_beacon] = 4
	if(company.has_edict("starlight_lift"))
		requests[/obj/item/cyberpunk_vehicle_part/engine] = 2
		requests[/obj/item/cyberpunk_vehicle_part/drivetrain] = 2
		requests[/obj/item/cyberpunk_vehicle_part/hull] = 2
		requests[/obj/item/cyberpunk_vehicle_part/taximeter] = 2
	for(var/obj/item/model as anything in requests)
		if(find_cyberpunk_assortment_product(model))
			continue
		var/datum/data/vending_product/record = new
		record.product_path = model
		record.name = initial(model.name)
		record.cyberpunk_base_amount = requests[model]
		record.max_amount = record.cyberpunk_base_amount
		record.amount = 0
		record.age_restricted = initial(model.age_restricted)
		record.cyberpunk_sale_source = cyberpunk_sale_source
		record.cyberpunk_sale_entry = get_cyberpunk_sale_entry_for_type(model, cyberpunk_sale_source)
		record.price = max(cyberpunk_external_trade_price(model), record.cyberpunk_sale_entry?.get_price(default_price, extra_price) || default_price)
		product_records += record
		LAZYSET(cyberpunk_supply_targets, record, get_cyberpunk_supply_capacity(record))

/obj/machinery/vending/proc/route_cyberpunk_starlight_purchase(mob/living/customer, obj/item/product)
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(product && corporation?.id == CYBERPUNK_CORP_STARLIGHT && corporation.has_edict("starlight_log_observation"))
		corporation.register_starlight_tracking(customer, product)
	if(!product || corporation?.id != CYBERPUNK_CORP_STARLIGHT || !corporation.service_auto_enabled || !corporation.has_edict("starlight_cargo_tracking"))
		return FALSE
	var/datum/cyberpunk_starlight_shipment/shipment = corporation.register_starlight_tracking(customer, product)
	if(!shipment)
		return FALSE
	queue_cyberpunk_starlight_shipment(corporation, customer, shipment, "queued")
	to_chat(customer, span_notice("Покупка передана в доставку Старлайта."))
	return TRUE

/obj/machinery/vending/proc/sync_cyberpunk_subscription_stock()
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(!corporation?.offers_cyberpunk_subscription())
		return
	var/list/assortment
	switch(corporation.id)
		if(CYBERPUNK_CORP_BENN)
			assortment = list(/obj/item/reagent_containers/hypospray/medipen/atropine, /obj/item/reagent_containers/applicator/pill/epinephrine/benn)
		if(CYBERPUNK_CORP_RYAZNOV)
			assortment = list(/obj/item/crowbar/ryaznov_prybar, /obj/item/multitool/ryaznov_gridkey)
	for(var/obj/item/product_type as anything in assortment)
		var/known = FALSE
		for(var/datum/data/vending_product/record as anything in product_records + coin_records + hidden_records)
			if(record.product_path == product_type)
				known = TRUE
				break
		if(known)
			continue
		var/datum/data/vending_product/record = new
		record.product_path = product_type
		record.name = initial(product_type.name)
		record.cyberpunk_subscription_only = TRUE
		record.cyberpunk_base_amount = 2
		record.max_amount = 2
		record.age_restricted = initial(product_type.age_restricted)
		record.cyberpunk_sale_source = cyberpunk_sale_source
		record.cyberpunk_sale_entry = get_cyberpunk_sale_entry_for_type(product_type, cyberpunk_sale_source)
		record.price = record.cyberpunk_sale_entry?.get_price(default_price, extra_price) || default_price
		product_records += record
		LAZYSET(cyberpunk_supply_targets, record, record.max_amount)

/obj/machinery/vending/proc/can_buy_cyberpunk_subscription_stock(mob/user)
	var/mob/living/customer = user
	return istype(customer) && get_cyberpunk_supply_corporation()?.is_subscribed(customer)

/obj/machinery/vending/proc/can_submit_cyberpunk_starlight_contract(mob/user)
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	return corporation?.id == CYBERPUNK_CORP_STARLIGHT && can_buy_cyberpunk_subscription_stock(user)

/obj/machinery/proc/queue_cyberpunk_starlight_shipment(datum/cyberpunk_corporation/corporation, mob/living/customer, datum/cyberpunk_starlight_shipment/shipment, status, turf/pickup)
	shipment.source_ref = WEAKREF(src)
	shipment.status = status
	shipment.pickup_turf = pickup || get_turf(src)
	if(corporation.is_subscribed(customer))
		shipment.priority_delivery = TRUE
		var/obj/item/cyberpunk_delivery_beacon/beacon = find_cyberpunk_shipment_beacon(shipment.owner_key)
		if(beacon)
			shipment.beacon_ref = WEAKREF(beacon)
	START_PROCESSING(SSobj, shipment)

/obj/machinery/proc/find_cyberpunk_shipment_beacon(character_key)
	for(var/obj/item/cyberpunk_delivery_beacon/beacon as anything in GLOB.cyberpunk_starlight_beacons)
		var/turf/destination = get_turf(beacon)
		if(beacon.owner_key != character_key || !beacon.active || !isturf(beacon.loc) || !destination || !is_station_level(destination.z) || destination.density || isspaceturf(destination))
			continue
		return beacon
	return null

/obj/machinery/vending/proc/can_order_cyberpunk_starlight_stock(mob/living/customer)
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_vendor_service_corporation()
	return istype(customer) && corporation?.id == CYBERPUNK_CORP_STARLIGHT && corporation.has_edict("starlight_market")

/obj/machinery/vending/proc/schedule_cyberpunk_preorder_supply(datum/data/vending_product/product)
	LAZYINITLIST(cyberpunk_supply_targets)
	cyberpunk_supply_targets[product] = max(1, cyberpunk_supply_targets[product], product.cyberpunk_base_amount)

/obj/machinery/vending/proc/order_cyberpunk_starlight_stock(mob/living/customer, datum/data/vending_product/product)
	var/price = cy_market_import_price(product, customer)
	if(price <= 0)
		balloon_alert(customer, "нет предложения на рынке")
		return FALSE
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_vendor_service_corporation()
	var/delay = corporation.cy_starlight_delay(customer)
	if(tgui_alert(customer, "Заказать [product.name] с глобального рынка за [price] кр.? Доставка за [delay / (1 MINUTES)] мин.", name, list("Заказать", "Отмена")) != "Заказать")
		return FALSE
	if(QDELETED(src) || QDELETED(customer) || price != cy_market_import_price(product, customer) || corporation != get_cyberpunk_vendor_service_corporation() || delay != corporation.cy_starlight_delay(customer))
		return FALSE
	var/datum/bank_account/payer = customer.get_bank_account()
	if(!payer)
		return FALSE
	var/datum/cyberpunk_starlight_shipment/shipment = corporation.register_starlight_tracking(customer, null, product.name)
	if(!shipment)
		return FALSE
	if(!payer.adjust_money(-price, "Глобальный рынок Старлайт: [product.name]"))
		shipment.finish(FALSE)
		balloon_alert(customer, "не удалось оплатить")
		return TRUE
	shipment.payer_ref = WEAKREF(payer)
	shipment.reserved_payment = price
	shipment.ordered_product_ref = WEAKREF(product)
	shipment.market_order = TRUE
	shipment.next_dispatch_at = world.time + delay
	queue_cyberpunk_starlight_shipment(corporation, customer, shipment, "awaiting stock")
	to_chat(customer, span_notice("Старлайт доставит [product.name] через [delay / (1 MINUTES)] мин."))
	return TRUE

/obj/machinery/vending/proc/get_cyberpunk_diagnostic_service(datum/cyberpunk_corporation/corporation, requested_service)
	if((!requested_service || requested_service == "medical") && (corporation?.id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)) && corporation.has_edict("benn_med_report"))
		return "medical"
	if((!requested_service || requested_service == "technical") && (corporation?.id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV)) && corporation.has_edict("ryaznov_industrial_analysis"))
		return "technical"
	return null

/obj/machinery/vending/proc/get_cyberpunk_vendor_diagnostic_offer(mob/living/user, requested_service)
	if(!istype(user) || !is_operational)
		return null
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	var/service = get_cyberpunk_diagnostic_service(corporation, requested_service)
	if(!service)
		return null
	var/subscribed = corporation.is_subscribed(user)
	return list(
		"type" = service,
		"canPrint" = subscribed,
		"price" = service == "medical" && !subscribed ? 15 : 0,
	)

/obj/machinery/vending/proc/run_cyberpunk_vendor_diagnostics(mob/living/user, print_report)
	var/list/offer = get_cyberpunk_vendor_diagnostic_offer(user)
	if(!offer || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE
	if(print_report && !offer["canPrint"])
		return FALSE

	var/service = offer["type"]
	if(service == "medical" && get_cyberpunk_vendor_diagnostic_offer(user, "technical"))
		var/selection = tgui_input_list(user, "Что проверить?", "Диагностика", list("Здоровье", "Оборудование"))
		if(!selection || QDELETED(src) || QDELETED(user) || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
			return FALSE
		service = selection == "Здоровье" ? "medical" : "technical"
	var/datum/choice
	if(service == "technical")
		var/list/targets = user.get_equipped_items(INCLUDE_HELD)
		var/mob/living/carbon/carbon_user = user
		if(istype(carbon_user))
			for(var/obj/item/organ/cyberimp/implant in carbon_user.organs)
				targets |= implant
		for(var/atom/nearby in view(1, src))
			if(istype(nearby, /obj/vehicle) || istype(nearby, /obj/machinery) || istype(nearby, /obj/structure) || istype(nearby, /turf/closed/wall))
				targets |= nearby
		for(var/datum/cyberpunk_business/business as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(user))
			if(business.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK))
				targets |= business
		choice = tgui_input_list(user, "Что проверить?", "Диагностика оборудования", targets)
		if(QDELETED(src) || QDELETED(choice) || QDELETED(user) || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
			return FALSE

	var/duration = 6 SECONDS * (service == "medical" ? user.get_cyberpunk_medical_scan_time_multiplier(user) : user.get_cyberpunk_analysis_time_multiplier())
	if(!do_after(user, duration, target = src, stamina_cost_per_second = 0) || QDELETED(src) || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE

	offer = get_cyberpunk_vendor_diagnostic_offer(user, service)
	if(offer?["type"] != service || (print_report && !offer["canPrint"]))
		return FALSE
	var/advanced = offer["canPrint"]
	var/report
	if(service == "medical")
		report = healthscan(null, user, tochat = FALSE, scan_depth = advanced ? 2 : 0)
	else
		report = get_cyberpunk_industrial_report(user, choice, advanced)
	if(!report)
		return FALSE

	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	var/price = offer["price"]
	if(price)
		var/datum/bank_account/account = user.get_bank_account()
		if(!account?.adjust_money(-price, "Диагностика [corporation.name]"))
			to_chat(user, span_warning("На счёте недостаточно средств для диагностики."))
			return FALSE
		corporation.add_funds(price, "Диагностика")
	if(service == "technical" && corporation?.id == CYBERPUNK_CORP_RYAZNOV && isitem(choice))
		var/obj/item/scrap = choice
		if(scrap.cyberpunk_recovered_scrap && !scrap.cyberpunk_scrap_analyzed)
			scrap.cyberpunk_scrap_analyzed = SScyberpunk_corporations.record_ryaznov_scrap(scrap.name, "анализ обломков")

	if(service == "medical" && iscarbon(user))
		cyberpunk_record_benn_biodata(src, "benn_self_analysis", "Benn vending diagnosis", branded_service = TRUE)
		cyberpunk_record_benn_biodata(src, "benn_gene_registry", "Benn vending diagnosis: genetic registry", 1, 1, branded_service = TRUE)
		cyberpunk_collect_benn_dna_sample(user, "Vending diagnosis: DNA storage", corporation_id = corporation.id)
	to_chat(user, custom_boxed_message("blue_box", report), trailing_newline = FALSE, type = MESSAGE_TYPE_INFO)
	if(print_report)
		var/obj/item/paper/printout = new(drop_location())
		printout.name = "отчёт диагностики [corporation.name]"
		printout.add_raw_text(report)
		printout.update_appearance()
		user.put_in_hands(printout)
	return TRUE

/obj/machinery/vending/proc/get_cyberpunk_industrial_report(mob/living/user, datum/choice, advanced)
	if(QDELETED(choice))
		return null
	var/list/lines = list()
	var/datum/cyberpunk_business/business = choice
	if(istype(business))
		if(!business.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK))
			return null
		lines += "Предприятие: [business.name]"
		lines += "Склад: [business.warehouse_enabled ? (business.warehouse_valid ? "готов" : "требует настройки") : "отключён"]"
		if(advanced)
			lines += "Для диагностики склада проверьте привязку зоны разгрузки и подключение оборудования на бизнес-терминале."
	else
		var/atom/target = choice
		if(!istype(target) || (target.loc != user && !(target in view(1, src))))
			return null
		lines += "Объект: [target.name]"
		if(target.uses_integrity)
			lines += "Прочность: [round(target.get_integrity_percentage() * 100)]%"
		var/obj/machinery/machine = target
		if(istype(machine))
			lines += "Питание: [machine.powered() ? "есть" : "отсутствует"]"
			lines += "Состояние: [machine.is_operational ? "работает" : "не работает"]"
		var/obj/item/organ/cyberimp/implant = target
		if(istype(implant))
			lines += "Повреждения: [round(implant.damage)]/[implant.maxHealth]"
		if(advanced)
			lines += user.get_cyberpunk_machine_diagnostic_data(target)
			if(istype(machine))
				for(var/component in machine.get_cyberpunk_wearable_components())
					lines += "[machine.get_cyberpunk_component_name(component)]: износ [round(machine.get_cyberpunk_component_wear(component))]"
				lines += "Для обслуживания откройте панель. Повреждённые компоненты обслуживаются гаечным ключом или сваркой."
			var/obj/vehicle/sealed/car/cyberpunk/car = target
			if(istype(car))
				for(var/datum/cyberpunk_vehicle_part/part as anything in car.vehicle_parts)
					lines += "[part.name]: [round(part.health)]/[part.max_health]"
				lines += "Откройте панель и обслужите повреждённые детали гаечным ключом."
			if(istype(implant))
				lines += "Повреждённый имплант обслуживается хирургической операцией."
			else if(isitem(target))
				lines += "Проверьте ремонт на верстаке и состояние установленных модулей."

	var/list/safe_lines = list()
	for(var/line in lines)
		safe_lines += html_encode(line)
	return safe_lines.Join("<br>")

/obj/machinery/vending/proc/has_corporate_vending_module()
	for(var/datum/cyberpunk_machine_module/module as anything in cyberpunk_machine_modules)
		if(istype(module, /datum/cyberpunk_machine_module/corporate_vending_bus))
			return TRUE
	return FALSE

/obj/machinery/proc/get_cyberpunk_corporate_charging_multiplier()
	var/multiplier = cyberpunk_property_edict_multiplier(src, CYBERPUNK_CORP_RYAZNOV, "ryaznov_energy_supply", 1.25)
	multiplier *= cyberpunk_property_edict_multiplier(src, CYBERPUNK_CORP_RYAZNOV, "ryaznov_power_tuning")
	var/area/location = get_area(src)
	var/owner = cyberpunk_corporate_area_id(src) || location?.cyberpunk_world_owner
	if(owner == CYBERPUNK_CORP_RYAZNOV)
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(owner)
		multiplier *= 1 + (company?.get_minor_edict_bonus("charging") || 0)
	return multiplier

/obj/machinery
	var/list/cyberpunk_energy_sales
	var/cyberpunk_energy_restock_at = 0

/obj/machinery/proc/has_cyberpunk_energy_shop()
	var/area/territory = get_area(src)
	var/owner = get_cyberspace_manufacturer(src)
	if(owner == "independent")
		owner = cyberpunk_corporate_area_id(src) || territory?.cyberpunk_world_owner
	return SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(owner) == CYBERPUNK_CORP_RYAZNOV && SScyberpunk_corporations.cyberpunk_corporation_has_edict(CYBERPUNK_CORP_RYAZNOV, "ryaznov_energy_supply")

/obj/machinery/proc/buy_cyberpunk_energy_supply(mob/living/customer)
	if(!has_cyberpunk_energy_shop())
		return FALSE
	if(!istype(customer) || !is_operational || !Adjacent(customer) || customer.incapacitated || customer.stat != CONSCIOUS)
		return TRUE
	var/list/catalogue = list("Power cell" = /obj/item/stock_parts/power_store/cell, "Battery" = /obj/item/stock_parts/power_store/battery, "Cable coil" = /obj/item/stack/cable_coil)
	var/list/offers = list()
	var/list/prices = list()
	for(var/product_type in catalogue)
		if(!cp13_market_can_supply(catalogue[product_type]))
			continue
		var/datum/cyberpunk_sale_entry/entry = get_cyberpunk_sale_entry_for_type(catalogue[product_type], "vendor")
		var/price = entry.get_price()
		qdel(entry)
		offers["[product_type] ([price] cr)"] = catalogue[product_type]
		prices[catalogue[product_type]] = price
	var/choice = tgui_input_list(customer, "Energy supplies", name, offers)
	var/product_type = offers[choice]
	if(!cp13_market_can_supply(product_type) || QDELETED(src) || !has_cyberpunk_energy_shop() || !is_operational || !Adjacent(customer) || customer.incapacitated || customer.stat != CONSCIOUS)
		return TRUE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_RYAZNOV)
	LAZYINITLIST(cyberpunk_energy_sales)
	if(world.time >= cyberpunk_energy_restock_at)
		cyberpunk_energy_sales.Cut()
		cyberpunk_energy_restock_at = world.time + (SScyberpunk_round?.cyberpunk_round_real_day || 30 MINUTES) / (corporation.has_edict("ryaznov_supply_cert") ? 2 : 1)
	if(cyberpunk_energy_sales[product_type] >= 4)
		to_chat(customer, span_warning("This supply is sold out until the next delivery."))
		return TRUE
	var/datum/bank_account/account = customer.get_bank_account()
	if(!account?.adjust_money(-prices[product_type], "Ryaznov energy supplies"))
		return TRUE
	cyberpunk_energy_sales[product_type] = (cyberpunk_energy_sales[product_type] || 0) + 1
	var/obj/item/product = new product_type(drop_location())
	if(!customer.put_in_hands(product))
		product.forceMove(drop_location())
	corporation.add_funds(prices[product_type], "energy supplies")
	return TRUE

/obj/machinery/cell_charger/attack_hand_secondary(mob/user, list/modifiers)
	if(buy_cyberpunk_energy_supply(user))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	return ..()

/obj/machinery/recharger/attack_hand_secondary(mob/user, list/modifiers)
	if(buy_cyberpunk_energy_supply(user))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	return ..()

/datum/cyberpunk_corporation/proc/service_tracking_edict()
	switch(id)
		if(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)
			return "benn_med_tracking"
		if(CYBERPUNK_CORP_RYAZNOV)
			return "ryaznov_tech_tracking"
		if(CYBERPUNK_CORP_STARLIGHT)
			return "starlight_cargo_tracking"

/datum/cyberpunk_corporation/proc/service_guardian_edict()
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			return "benn_chem_guardians"
		if(CYBERPUNK_CORP_RYAZNOV)
			return "ryaznov_shield_guardians"
		if(CYBERPUNK_CORP_STARLIGHT, CYBERPUNK_CORP_BLACKROCK)
			return "starlight_phase_guardians"

/obj/machinery/vending/proc/get_cyberpunk_service_chip_offer()
	if(!has_corporate_vending_module())
		return null
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(cyberpunk_corporate_vendor_id)
	if(!corporation?.has_edict(corporation.service_tracking_edict()))
		return null
	return list("name" = "[corporation.name] service chip (autoimplant)", "price" = 100)

/obj/machinery/vending/proc/get_cyberpunk_local_aid(mob/living/user)
	if(!istype(user) || !has_corporate_vending_module())
		return null
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	var/edict
	var/service
	var/label
	switch(corporation?.id)
		if(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)
			edict = "benn_med_help"
			service = "medical"
			label = "Автодок"
		if(CYBERPUNK_CORP_RYAZNOV)
			edict = "ryaznov_field_support"
			service = "technical"
			label = "Ремонт снаряжения и лёгкой техники"
	if(!edict || !corporation.has_edict(edict))
		return null
	return list("label" = label, "edict" = edict, "service" = service, "drone" = corporation.is_subscribed(user), "cost" = corporation.get_service_cost(service, user))

/obj/machinery/vending/proc/request_cyberpunk_local_aid(mob/living/user, use_drone)
	var/list/aid = get_cyberpunk_local_aid(user)
	if(!aid || !is_operational || !Adjacent(user) || user.incapacitated || is_area_virtual(get_area(src)))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	var/atom/target = user
	if(aid["service"] == "medical")
		if(user.stat == DEAD || user.health >= user.maxHealth)
			to_chat(user, span_notice("Автодок не обнаружил повреждений для лечения."))
			return TRUE
	else
		target = user.get_active_held_item()
		if(!cyberpunk_needs_technical_service(target))
			for(var/obj/candidate in range(1, user))
				if((use_drone || istype(candidate, /obj/machinery) || istype(candidate, /obj/vehicle/ridden)) && cyberpunk_needs_technical_service(candidate))
					target = candidate
					break
		if(!cyberpunk_needs_technical_service(target))
			to_chat(user, span_warning("Поднеси повреждённый предмет к автомату."))
			return TRUE
	if(use_drone)
		if(!aid["drone"] || !corporation.service_auto_enabled || !corporation.dispatch_observation_drone(src, target, user, TRUE, aid_edict = aid["edict"]))
			to_chat(user, span_warning("Дрон недоступен. Проверь договор и доступность службы."))
		return TRUE
	var/cost = aid["cost"]
	var/datum/bank_account/account = user.get_bank_account()
	if(cost && !account?.adjust_money(-cost, "[corporation.name]: [aid["label"]]"))
		to_chat(user, span_warning("На счёте недостаточно средств."))
		return TRUE
	if(cost)
		corporation.add_funds(cost, "local aid")
	if(aid["service"] == "medical")
		user.heal_ordered_damage(corporation.is_subscribed(user) ? 60 : 35, list(BRUTE, BURN, TOX, OXY))
		cyberpunk_record_benn_biodata(src, "benn_self_analysis", "Benn autodoc treatment", branded_service = TRUE)
		cyberpunk_record_benn_biodata(src, "benn_gene_registry", "Benn autodoc: genetic registry", 1, 1, branded_service = TRUE)
		if(ishuman(user))
			cyberpunk_collect_benn_dna_sample(user, "Vending autodoc: DNA storage", corporation_id = corporation.id)
	else
		var/obj/repair_target = target
		var/repair_amount = corporation.is_subscribed(user) ? 80 : 45
		repair_target.extinguish()
		if(isitem(repair_target))
			var/obj/item/repair_item = repair_target
			repair_item.repair_cyberpunk_item(repair_amount, user)
		else if(repair_target.uses_integrity)
			repair_target.repair_damage(repair_amount)
		var/obj/machinery/machine = repair_target
		if(istype(machine))
			machine.repair_cyberpunk_machine_wear(repair_amount, user)
		SScyberpunk_corporations.record_ryaznov_work(repair_target, "терминальный ремонт")
	to_chat(user, span_notice("[aid["label"]]: обслуживание завершено."))
	return TRUE

/obj/machinery/vending/proc/buy_cyberpunk_service_chip(mob/living/user)
	var/list/offer = get_cyberpunk_service_chip_offer()
	if(!istype(user) || !offer || !is_operational || !Adjacent(user) || user.incapacitated || user.stat != CONSCIOUS)
		return FALSE
	for(var/obj/item/implant/cyberpunk_service/chip as anything in user.implants)
		if(chip.corporation_id == cyberpunk_corporate_vendor_id)
			return FALSE
	var/obj/item/implant/cyberpunk_service/chip = new
	chip.corporation_id = cyberpunk_corporate_vendor_id
	var/datum/bank_account/account = user.get_bank_account()
	if(!chip.can_be_implanted_in(user) || !user.has_neural_implant() || !account?.adjust_money(-offer["price"], "Corporate service chip"))
		qdel(chip)
		return FALSE
	if(!chip.implant(user, user))
		account.adjust_money(offer["price"], "Corporate service chip refund")
		qdel(chip)
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(cyberpunk_corporate_vendor_id)
	corporation?.add_funds(offer["price"], "service chip sale")
	to_chat(user, span_notice("The service chip is implanted and linked to your neural interface."))
	return TRUE

/obj/item/implant/cyberpunk_service
	name = "corporate service chip"
	requires_neural_interface = TRUE
	allow_multiple = TRUE
	var/corporation_id
	var/next_alarm_at = 0
	var/datum/weakref/equipment_ref
	var/emergency_until = 0

/obj/item/implant/cyberpunk_service/implant(mob/living/target, mob/user, silent = FALSE, force = FALSE)
	. = ..()
	if(!.)
		return
	RegisterSignal(target, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_health_update))

/obj/item/implant/cyberpunk_service/removed(mob/living/source, silent = FALSE, special = FALSE)
	UnregisterSignal(source, COMSIG_LIVING_HEALTH_UPDATE)
	release_stasis()
	clear_equipment()
	return ..()

/obj/item/implant/cyberpunk_service/proc/on_health_update()
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(check_alarm)), 0, TIMER_UNIQUE)

/obj/item/implant/cyberpunk_service/proc/release_stasis()
	imp_in?.remove_status_effect(/datum/status_effect/grouped/stasis, REF(src))

/obj/item/implant/cyberpunk_service/proc/check_alarm()
	if(!imp_in || imp_in.stat == DEAD || imp_in.health > imp_in.maxHealth * 0.5 || world.time < next_alarm_at || !can_activate_implant())
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(!corporation?.has_edict(corporation.service_tracking_edict()))
		return
	next_alarm_at = world.time + 3 MINUTES
	corporation.broadcast_service_alarm(imp_in, "critical body condition")
	if(corporation_id == CYBERPUNK_CORP_BENN && corporation.is_subscribed(imp_in))
		imp_in.apply_status_effect(/datum/status_effect/grouped/stasis, REF(src))
		addtimer(CALLBACK(src, PROC_REF(release_stasis)), 3 MINUTES)

/mob/living/carbon/human/var/next_cyberpunk_guardian_check = 0

/// Damage and critical health transitions trigger this locally, without polling the player population.
/mob/living/carbon/human/proc/check_cyberpunk_guardian_response(atom/attacking_item)
	if(stat == DEAD || health > maxHealth * 0.5 || !mind || world.time < next_cyberpunk_guardian_check)
		return
	var/turf/current = get_turf(src)
	if(!current || is_area_virtual(get_area(current)))
		return
	next_cyberpunk_guardian_check = world.time + 2 SECONDS
	var/mob/living/attacker = attacking_item
	if(!istype(attacker))
		attacker = null
		var/obj/projectile/projectile = attacking_item
		if(istype(projectile) && isliving(projectile.firer))
			attacker = projectile.firer
		else if(isitem(attacking_item) && isliving(attacking_item.loc))
			attacker = attacking_item.loc
	if(attacker == src || attacker?.z != z || get_dist(attacker, src) > 7)
		attacker = null

	for(var/id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations?.cyberpunk_corporations[id]
		if(corporation?.has_edict(corporation.service_guardian_edict()))
			corporation.dispatch_guardian_response(src, attacker)

/datum/cyberpunk_corporation/proc/is_service_employee(mob/living/user, character_key)
	return user.mind?.assigned_role?.get_cyberpunk_corporation_id() == id || (character_key && employees[character_key])

/datum/cyberpunk_corporation/var/list/guardian_response_until = list()

/datum/cyberpunk_corporation/proc/dispatch_guardian_response(mob/living/protected, mob/living/attacker)
	var/character_key = SSeconomy.get_cyberpunk_contract_participant_key(protected, protected.get_bank_account())
	if(!character_key || guardian_response_until[character_key] > world.time)
		return FALSE
	if(!is_service_employee(protected, character_key) && !is_subscribed(protected))
		return FALSE
	var/atom/source = get_guardian_infrastructure(protected)
	if(!source)
		return FALSE
	guardian_response_until[character_key] = world.time + 3 MINUTES
	broadcast_service_alarm(protected, "guardians responding to critical condition")
	var/mob/living/basic/cyberpunk_corporate_agent/guardian/drone = new(get_turf(source), id, "guardian", protected.real_name)
	drone.set_faction(list("corporate_guardian_[id]"))
	if(attacker)
		drone.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, attacker)
	if(id == CYBERPUNK_CORP_RYAZNOV)
		protected.apply_status_effect(/datum/status_effect/cyberpunk_guardian_shield)
	else if(id == CYBERPUNK_CORP_STARLIGHT && attacker)
		var/turf/escape = get_step(attacker, REVERSE_DIR(attacker.dir))
		if(escape && escape.z == protected.z && get_dist(escape, protected) <= 7 && !escape.is_blocked_turf(source_atom = protected))
			protected.forceMove(escape)
			attacker.adjust_staggered_up_to(2 SECONDS, 2 SECONDS)
	return TRUE

/datum/cyberpunk_corporation/proc/get_nearby_service_source(atom/target)
	var/obj/machinery/closest
	var/closest_distance = 8
	for(var/source_key in service_sources)
		var/datum/weakref/source_ref = service_sources[source_key]
		var/obj/machinery/machine = source_ref?.resolve()
		if(!machine?.is_operational || machine.z != target.z)
			continue
		var/distance = get_dist(machine, target)
		if(distance >= closest_distance)
			continue
		var/obj/machinery/vending/vendor = machine
		if(istype(vendor) && (!vendor.has_corporate_vending_module() || vendor.cyberpunk_corporate_vendor_id != id))
			continue
		closest = machine
		closest_distance = distance
	return closest

/datum/cyberpunk_corporation/proc/get_guardian_infrastructure(atom/target)
	var/atom/source = get_nearby_service_source(target)
	if(source)
		return source
	if(id == CYBERPUNK_CORP_STARLIGHT)
		for(var/obj/item/cyberpunk_delivery_beacon/beacon in range(7, target))
			if(beacon.active && isturf(beacon.loc))
				return beacon
		for(var/obj/structure/cyberpunk_business_unload_zone/zone in range(7, target))
			var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(zone.business_id)
			if(business?.warehouse_valid && SScyberpunk_corporations.cyberpunk_normalize_corporation_id(business.registered_to) == id)
				return zone
	return null

/datum/status_effect/cyberpunk_guardian_shield
	id = "cyberpunk_guardian_shield"
	duration = 20 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/cyberpunk_guardian_shield/on_apply()
	RegisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE_MODIFIERS, PROC_REF(protect))
	return TRUE

/datum/status_effect/cyberpunk_guardian_shield/on_remove()
	UnregisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE_MODIFIERS)

/datum/status_effect/cyberpunk_guardian_shield/proc/protect(datum/source, list/modifiers)
	SIGNAL_HANDLER
	modifiers += 0.5

/datum/cyberpunk_corporation/proc/broadcast_service_alarm(atom/target, reason)
	add_history("Service beacon: [reason] at [AREACOORD(target)]")
	for(var/mob/living/person in GLOB.player_list)
		if(employees[SSeconomy.get_cyberpunk_contract_participant_key(person, person.get_bank_account())])
			to_chat(person, span_warning("[name] service beacon: [reason], [get_area_name(target, TRUE)] ([target.x], [target.y], [target.z])."))

/obj/item/implant/cyberpunk_service/activate()
	if(!..())
		return FALSE
	if(corporation_id != CYBERPUNK_CORP_RYAZNOV)
		check_alarm()
		return TRUE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(!corporation.has_edict("ryaznov_tech_tracking"))
		return FALSE
	var/atom/movable/equipment = imp_in.get_active_held_item()
	if(!equipment)
		var/list/candidates = list()
		for(var/obj/candidate in view(1, imp_in))
			if(candidate.uses_integrity)
				candidates += candidate
		equipment = tgui_input_list(imp_in, "Choose equipment for the service beacon", "Technical tracking", candidates)
	if(!equipment || !imp_in || !can_activate_implant() || !imp_in.Adjacent(equipment))
		return FALSE
	if(!equipment.uses_integrity)
		return FALSE
	clear_equipment()
	equipment_ref = WEAKREF(equipment)
	RegisterSignal(equipment, COMSIG_ATOM_INTEGRITY_CHANGED, PROC_REF(on_equipment_damage))
	RegisterSignals(equipment, list(COMSIG_ATOM_FIRE_ACT, COMSIG_ATOM_EMAG_ACT, COMSIG_ATOM_EMP_ACT), PROC_REF(on_equipment_alarm))
	to_chat(imp_in, span_notice("Technical service beacon linked to [equipment]."))
	return TRUE

/mob/living/proc/get_cyberpunk_service_chip(corporation_id)
	RETURN_TYPE(/obj/item/implant/cyberpunk_service)
	for(var/obj/item/implant/cyberpunk_service/chip as anything in implants)
		if(chip.corporation_id == corporation_id)
			return chip
	return null

/obj/item/implant/cyberpunk_service/proc/clear_equipment()
	var/atom/movable/equipment = equipment_ref?.resolve()
	if(equipment)
		UnregisterSignal(equipment, list(COMSIG_ATOM_INTEGRITY_CHANGED, COMSIG_ATOM_FIRE_ACT, COMSIG_ATOM_EMAG_ACT, COMSIG_ATOM_EMP_ACT))
	equipment_ref = null
	emergency_until = 0

/obj/item/implant/cyberpunk_service/proc/on_equipment_damage(atom/source, old_integrity, new_integrity)
	SIGNAL_HANDLER
	if(world.time < emergency_until && new_integrity <= source.integrity_failure * source.max_integrity)
		source.update_integrity(max(1, source.integrity_failure * source.max_integrity + 1))
	if(new_integrity <= source.max_integrity * 0.25)
		on_equipment_alarm(source)

/obj/item/implant/cyberpunk_service/proc/on_equipment_alarm(atom/source)
	SIGNAL_HANDLER
	if(!imp_in || world.time < next_alarm_at || is_implant_disabled() || !imp_in.has_neural_implant())
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(!corporation?.has_edict("ryaznov_tech_tracking"))
		return
	next_alarm_at = world.time + 3 MINUTES
	corporation.broadcast_service_alarm(source, "technical emergency")
	if(corporation.is_subscribed(imp_in))
		emergency_until = world.time + 30 SECONDS
		if(source.get_integrity() <= source.integrity_failure * source.max_integrity)
			source.update_integrity(max(1, source.integrity_failure * source.max_integrity + 1))
	addtimer(CALLBACK(src, PROC_REF(dispatch_repair_alarm)), 0)

/obj/item/implant/cyberpunk_service/proc/dispatch_repair_alarm()
	var/atom/equipment = equipment_ref?.resolve()
	if(!equipment || !imp_in)
		return
	var/datum/cyberpunk_ai_task_request/request = new(CP_AI_TASK_REPAIR, equipment, equipment, null, null, 2 MINUTES, get_turf(imp_in), CP_AI_CAP_REPAIR)
	request.dispatch()
	qdel(request)

/datum/ai_controller/basic_controller/simple/cyberpunk_service_guardian
	planning_subtrees = list(/datum/ai_planning_subtree/basic_melee_attack_subtree)
	can_idle = FALSE

/mob/living/basic/cyberpunk_corporate_agent/guardian
	name = "corporate guardian drone"
	agent_title = "guardian drone"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_service_guardian
	melee_damage_lower = 5
	melee_damage_upper = 5

/mob/living/basic/cyberpunk_corporate_agent/guardian/melee_attack(atom/target, list/modifiers, ignore_cooldown = FALSE)
	. = ..()
	if(. && isliving(target))
		var/mob/living/victim = target
		if(corporation_id == CYBERPUNK_CORP_BENN)
			victim.apply_damage(3, BURN, burn_type = BODYPART_DAMAGE_ACID)
		else if(corporation_id == CYBERPUNK_CORP_RYAZNOV)
			do_sparks(2, TRUE, victim)
			victim.adjust_stamina_loss(12)
			victim.adjust_staggered_up_to(2 SECONDS, 2 SECONDS)
		else if(corporation_id == CYBERPUNK_CORP_STARLIGHT)
			victim.adjust_staggered_up_to(2 SECONDS, 2 SECONDS)
			var/turf/flank = get_step(victim, get_dir(src, victim))
			if(isopenturf(flank) && !is_vacuum_turf(flank) && !flank.is_blocked_turf(source_atom = src))
				forceMove(flank)

/obj/machinery/vending/proc/set_cyberpunk_corporate_vendor(manufacturer, mob/living/user = null)
	var/corporation_id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(manufacturer)
	if(!corporation_id)
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(corporation?.is_small_corporation() && cyberpunk_corporate_area_id(src) != corporation_id)
		return FALSE
	if(cyberpunk_corporate_vendor_id && cyberpunk_corporate_vendor_id != corporation_id)
		clear_cyberpunk_corporate_vendor()
	cyberpunk_corporate_vendor_id = corporation_id
	corp_manufacturer = manufacturer
	SScyberpunk_corporations.register_cyberpunk_corporate_vendor(src, corporation_id, user)
	return TRUE

/obj/machinery/vending/proc/cyberpunk_corporate_record_sale(amount, product_label)
	if(!cyberpunk_corporate_vendor_id)
		return FALSE
	amount = max(0, round(amount))
	cyberpunk_corporate_vendor_sales++
	cyberpunk_corporate_vendor_revenue += amount
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(cyberpunk_corporate_vendor_id)
	if(!corporation)
		return FALSE
	corporation.record_vendor_sale(src, amount, product_label)
	return TRUE

/obj/machinery/vending/var/cyberpunk_corporate_markup_percent = 0

/obj/machinery/vending/proc/can_change_cyberpunk_corporate_markup(mob/living/user)
	if(!istype(user) || !is_operational || cyberpunk_business_id || !has_corporate_vending_module())
		return FALSE
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(!corporation || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE
	var/access_id = cyberpunk_corporation_access_id(corporation.id, "specialist")
	return (access_id && user.has_cyberpunk_crypto_access(access_id)) || has_cyberpunk_network_access(user, "settings")

/obj/machinery/vending/proc/get_ryaznov_scrap_offer(mob/living/user)
	if(!istype(user) || !is_operational || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return 0
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(corporation?.id != CYBERPUNK_CORP_RYAZNOV || !corporation.has_edict("ryaznov_route_registry"))
		return 0
	var/obj/item/stack/scrap = user.get_active_held_item()
	if(!istype(scrap) || scrap.is_cyborg || !scrap.cyberpunk_recovered_scrap || istype(scrap, /obj/item/stack/ore))
		return 0
	return cyberpunk_external_export_price(scrap.type)

/obj/machinery/vending/proc/buy_ryaznov_scrap(mob/living/user)
	var/price = get_ryaznov_scrap_offer(user)
	if(!price)
		return FALSE
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	var/datum/bank_account/buyer = corporation.get_account()
	var/datum/bank_account/seller = user.get_bank_account()
	var/obj/item/stack/scrap = user.get_active_held_item()
	if(!buyer || !seller || buyer == seller)
		return FALSE
	var/scrap_name = scrap.name
	if(!buyer.transfer_money(seller, price, "Рязнов: закупка обломков"))
		to_chat(user, span_warning("Не удалось оплатить обломки. Проверь банковский счёт."))
		return TRUE
	if(!scrap.use(1))
		seller.transfer_money(buyer, price, "Рязнов: отмена закупки обломков")
		return FALSE
	SScyberpunk_corporations.record_ryaznov_scrap(scrap_name, "продажа обломков")
	to_chat(user, span_notice("Автомат принял обломки. На ваш счёт зачислено [price] кр."))
	return TRUE

/obj/machinery/vending/proc/get_cyberpunk_corporate_vendor_ui()
	return list(
		"name" = name,
		"type" = "[type]",
		"area" = get_area_name(src, TRUE),
		"x" = x,
		"y" = y,
		"z" = z,
		"sales" = cyberpunk_corporate_vendor_sales,
		"revenue" = cyberpunk_corporate_vendor_revenue,
		"manufacturer" = corp_manufacturer,
	)

/obj/machinery/vending/cyberpunk_corporate
	name = "corporate vending machine"
	desc = "A vending machine preloaded with a corporate routing bus."
	var/preloaded_corporation_id = CYBERPUNK_CORP_STARLIGHT
	var/preloaded_corporate_manufacturer = "Starlight"
	var/preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/starlight

/obj/machinery/vending/cyberpunk_corporate/Initialize(mapload)
	. = ..()
	if(!has_corporate_vending_module())
		var/datum/cyberpunk_machine_module/module = new preloaded_module_type
		if(can_install_cyberpunk_module(module, null))
			LAZYADD(cyberpunk_machine_modules, module)
			module.on_install(src, null)
		else
			qdel(module)
	set_cyberpunk_corporate_vendor(preloaded_corporate_manufacturer)
	if(cyberpunk_fixed_supply)
		rotate_cyberpunk_sale_stock(TRUE)
	// Only the mapped, ordinary assortment is preloaded. Later rotations
	// and all edict products must wait for actual supply deliveries.
	if(mapload && cyberpunk_reorganized_corporations())
		for(var/datum/data/vending_product/product as anything in product_records)
			if(product.cyberpunk_subscription_only || !products[product.product_path])
				continue
			if(!cp13_market_can_supply(product.product_path))
				product.amount = 0
				product.cyberpunk_sale_available = FALSE
				continue
			product.amount = products[product.product_path]
			product.cyberpunk_sale_available = TRUE

/obj/machinery/vending/cyberpunk_corporate/ui_data(mob/user)
	. = ..()
	if(cyberpunk_fixed_supply && SSmapping.current_map?.map_name == "Cyberpunk Test")
		.["corporateSupply"] = list(
			"active" = has_cyberpunk_supply_certification(),
			"interval" = DisplayTimeText(get_cyberpunk_corporate_supply_interval()),
			"next" = DisplayTimeText(max(0, cyberpunk_next_sale_rotation - world.time)),
		)

/obj/machinery/vending/cyberpunk_corporate/benn
	name = "Benn corporate vending machine"
	preloaded_corporation_id = CYBERPUNK_CORP_BENN
	preloaded_corporate_manufacturer = "Benn"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/benn
	icon_state = "med"
	payment_department = NO_FREEBIES
	products = list(/obj/item/reagent_containers/hypospray/medipen/salbutamol/benn = 4, /obj/item/stock_parts/power_store/cell = 4, /obj/item/stack/cable_coil = 4)

/obj/machinery/vending/cyberpunk_corporate/ryaznov
	name = "Ryaznov corporate vending machine"
	preloaded_corporation_id = CYBERPUNK_CORP_RYAZNOV
	preloaded_corporate_manufacturer = "Ryaznov"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/ryaznov
	icon_state = "engi"
	payment_department = NO_FREEBIES
	products = list(/obj/item/stock_parts/power_store/cell = 4, /obj/item/stack/cable_coil = 4)

/obj/machinery/vending/cyberpunk_corporate/starlight
	name = "Starlight corporate vending machine"
	preloaded_corporation_id = CYBERPUNK_CORP_STARLIGHT
	preloaded_corporate_manufacturer = "Starlight"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/starlight
	icon_state = "tool"
	payment_department = NO_FREEBIES
	products = list(/obj/item/flashlight/starlight_beacon = 4)

/obj/machinery/vending/cyberpunk_corporate/benn/cyberpunk_test
	icon_state = "med"
	cyberpunk_fixed_supply = TRUE
	payment_department = NO_FREEBIES
	products = list(/obj/item/reagent_containers/hypospray/medipen/salbutamol/benn = 4)

/obj/machinery/vending/cyberpunk_corporate/ryaznov/cyberpunk_test
	icon_state = "engi"
	cyberpunk_fixed_supply = TRUE
	payment_department = NO_FREEBIES
	products = list(/obj/item/stock_parts/power_store/cell = 4, /obj/item/stack/cable_coil = 4)

// The test stand has no stock parts by default. Keep the chassis wear that
// apply_cyberpunk_machine_wear() records until the drone actually repairs it.
/obj/machinery/vending/cyberpunk_corporate/ryaznov/cyberpunk_test/recalculate_cyberpunk_machine_wear()
	if(!length(component_parts) && !length(cyberpunk_component_wear))
		return cyberpunk_machine_wear
	return ..()

/obj/machinery/vending/cyberpunk_corporate/starlight/cyberpunk_test
	icon_state = "tool"
	cyberpunk_fixed_supply = TRUE
	payment_department = NO_FREEBIES
	products = list(/obj/item/flashlight/starlight_beacon = 4)

/datum/controller/subsystem/cyberpunk_corporations/proc/register_cyberpunk_corporate_vendor(obj/machinery/vending/vendor, corporation_id, mob/living/user = null)
	if(!vendor)
		return FALSE
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_corporation(corporation_id)
	if(!corporation)
		return FALSE
	corporation.register_vendor(vendor, user)
	return TRUE

/datum/cyberpunk_corporation/proc/register_vendor(obj/machinery/vending/vendor, mob/living/user = null)
	if(!vendor)
		return FALSE
	vendor_registry["\ref[vendor]"] = WEAKREF(vendor)
	service_sources[REF(vendor)] = WEAKREF(vendor)
	vendor.sync_cyberpunk_energy_stock()
	add_history("[user ? (user.real_name || user.name) : "system"] registered corporate vendor [vendor.name] at [get_area_name(vendor, TRUE)]")
	return TRUE

/datum/cyberpunk_corporation/proc/record_vendor_sale(obj/machinery/vending/vendor, amount, product_label)
	amount = max(0, round(amount))
	var/vendor_key = "\ref[vendor]"
	LAZYSET(supply_candidates, vendor_key, TRUE)
	var/list/sales = vendor_sales[vendor_key]
	if(!sales)
		sales = list("name" = vendor.name, "sales" = 0, "revenue" = 0, "lastProduct" = null)
		vendor_sales[vendor_key] = sales
	sales["sales"] = (sales["sales"] || 0) + 1
	sales["revenue"] = (sales["revenue"] || 0) + amount
	sales["lastProduct"] = product_label
	add_funds(round(amount * 0.05), "corporate vending fee")
	add_data(get_primary_data_type(), 1, "corporate vending sale")
	return TRUE

/datum/cyberpunk_corporation/proc/get_cyberpunk_corporate_vendors_ui()
	var/list/vendors = list()
	for(var/vendor_ref in vendor_registry)
		var/datum/weakref/vendor_weakref = vendor_registry[vendor_ref]
		var/obj/machinery/vending/vendor = vendor_weakref?.resolve()
		if(!vendor || QDELETED(vendor))
			vendor_registry -= vendor_ref
			continue
		var/list/vendor_data = vendor.get_cyberpunk_corporate_vendor_ui()
		var/list/sales = vendor_sales[vendor_ref]
		if(sales)
			vendor_data["sales"] = max(vendor_data["sales"] || 0, sales["sales"] || 0)
			vendor_data["revenue"] = max(vendor_data["revenue"] || 0, sales["revenue"] || 0)
			vendor_data["lastProduct"] = sales["lastProduct"]
		vendors += list(vendor_data)
	return vendors


/// Only machines marked by a purchase are considered by the five-minute automatic pass.
/datum/cyberpunk_corporation/proc/process_supply_candidates()
	if(!supply_enabled || !supply_auto_enabled || world.time < supply_check_at)
		return
	supply_check_at = world.time + 5 MINUTES
	var/list/candidates = supply_candidates
	supply_candidates = null
	for(var/vendor_key in candidates)
		request_vendor_restock(vendor_key)

/datum/cyberpunk_corporation/proc/request_vendor_restock(vendor_key)
	if(!supply_enabled)
		return FALSE
	var/datum/weakref/vendor_ref = vendor_registry[vendor_key]
	var/obj/machinery/vending/vendor = vendor_ref?.resolve()
	if(!vendor || vendor.get_cyberpunk_supply_corporation() != src)
		return FALSE
	var/queued = FALSE
	for(var/datum/data/vending_product/product as anything in vendor.product_records)
		var/target = vendor.get_cyberpunk_supply_capacity(product)
		if(product.amount >= target)
			continue
		LAZYSET(vendor.cyberpunk_supply_targets, product, target)
		queued = TRUE
	if(queued)
		vendor.process_cyberpunk_corporate_supply()
	return queued

/obj/machinery/vending/proc/get_cyberpunk_supply_capacity(datum/data/vending_product/product)
	if(product.cyberpunk_custom_assortment)
		return product.max_amount
	return CEILING(product.max_amount * get_cyberpunk_corporate_stock_multiplier(), 1)

/obj/machinery/vending/proc/has_cyberpunk_assortment_shortage()
	for(var/datum/data/vending_product/product as anything in product_records)
		if(product.amount < get_cyberpunk_supply_capacity(product))
			return TRUE
	return FALSE

/obj/machinery/vending/proc/can_configure_cyberpunk_assortment(mob/living/user)
	if(!istype(user) || !is_operational || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE
	if(cyberpunk_business_id && has_business_vending_module())
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(cyberpunk_business_id)
		return business?.get_business_area() == get_area(src) && business.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK)
	if(cyberpunk_corporate_vendor_id && has_corporate_vending_module())
		var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
		return corporation?.has_technical_policy_access(user, "head")
	return FALSE

/obj/machinery/vending/proc/find_cyberpunk_assortment_product(item_type)
	for(var/datum/data/vending_product/product as anything in product_records + coin_records + hidden_records)
		if(product.product_path == item_type)
			return product
	return null

/// An item in hand identifies the product; stock still comes from the depot or warehouse.
/obj/machinery/vending/proc/configure_cyberpunk_assortment(mob/living/user)
	if(!can_configure_cyberpunk_assortment(user))
		return FALSE
	var/obj/item/sample = user.get_active_held_item()
	if(QDELETED(sample) || (sample.item_flags & (ABSTRACT|DROPDEL)) || (sample.flags_1 & HOLOGRAM_1) || sample.cyberpunk_contract_id)
		to_chat(user, span_warning("Возьми образец товара в активную руку."))
		return TRUE
	var/item_type = sample.type
	var/datum/data/vending_product/product = find_cyberpunk_assortment_product(item_type)
	if(product && !product.cyberpunk_custom_assortment)
		to_chat(user, span_warning("Эта позиция входит в заводской ассортимент."))
		return TRUE
	var/unit_price = tgui_input_number(user, "Цена единицы товара в кредитах", name, product?.price || default_price || 1, 100000, 1)
	if(isnull(unit_price) || QDELETED(src) || !can_configure_cyberpunk_assortment(user))
		return TRUE
	var/capacity = tgui_input_number(user, "Максимальный запас товара. Ноль убирает пустую позицию.", name, product?.max_amount || 4, 100, 0)
	if(isnull(capacity) || QDELETED(src) || !can_configure_cyberpunk_assortment(user) || QDELETED(sample) || user.get_active_held_item() != sample)
		return TRUE
	product = find_cyberpunk_assortment_product(item_type)
	if(product && !product.cyberpunk_custom_assortment)
		return TRUE
	if(capacity == 0)
		if(!product)
			return TRUE
		if(product.amount || cyberpunk_supply_courier?.resolve() || cyberpunk_refill_in_progress?.resolve())
			to_chat(user, span_warning("Убрать можно пустую позицию, когда автомат закончит принимать поставку."))
			return TRUE
		LAZYREMOVE(cyberpunk_supply_targets, product)
		product_records -= product
		qdel(product)
		update_static_data_for_all_viewers()
		to_chat(user, span_notice("Товар убран из ассортимента."))
		return TRUE
	if(!product)
		var/custom_count = 0
		for(var/datum/data/vending_product/existing as anything in product_records)
			if(existing.cyberpunk_custom_assortment)
				custom_count++
		if(custom_count >= 16)
			to_chat(user, span_warning("Достигнут лимит пользовательских позиций."))
			return TRUE
		product = new
		product.name = capitalize(declent_ru_initial(initial(sample.name), NOMINATIVE, initial(sample.name)))
		product.product_path = item_type
		product.age_restricted = initial(sample.age_restricted)
		product.cyberpunk_custom_assortment = TRUE
		product_records += product
	product.price = clamp(round(unit_price), 1, 100000)
	product.max_amount = max(product.amount, clamp(round(capacity), 1, 100))
	product.cyberpunk_base_amount = product.max_amount
	update_static_data_for_all_viewers()
	to_chat(user, span_notice("Ассортимент обновлён. Пополни запас через снабжение корпорации или склад бизнеса."))
	return TRUE

/datum/cyberpunk_corporation/proc/get_supply_vendors_ui()
	var/list/vendors = list()
	for(var/vendor_key in vendor_registry)
		var/datum/weakref/vendor_ref = vendor_registry[vendor_key]
		var/obj/machinery/vending/vendor = vendor_ref?.resolve()
		if(!vendor || vendor.get_cyberpunk_supply_corporation() != src)
			continue
		var/list/products = list()
		for(var/datum/data/vending_product/product as anything in vendor.product_records)
			products += list(list("id" = REF(product), "name" = product.name, "stock" = product.amount, "capacity" = vendor.get_cyberpunk_supply_capacity(product)))
		vendors += list(list(
			"id" = vendor_key,
			"name" = vendor.name,
			"area" = get_area_name(vendor, TRUE),
			"candidate" = !!LAZYACCESS(supply_candidates, vendor_key),
			"pending" = length(vendor.cyberpunk_supply_targets) > 0,
			"canRefill" = vendor.has_cyberpunk_assortment_shortage(),
			"products" = products,
		))
	return vendors

/obj/machinery/vending/cyberpunk_corporate/field_medical
	name = "Автомат · Кримсон Тим"
	corp_manufacturer = CYBERPUNK_CORP_MEDICAL
	cyberpunk_corporate_vendor_id = CYBERPUNK_CORP_MEDICAL
	preloaded_corporation_id = CYBERPUNK_CORP_MEDICAL
	preloaded_corporate_manufacturer = "field_medical"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/field_medical
	icon_state = "med"
	payment_department = NO_FREEBIES
	products = list(/obj/item/reagent_containers/hypospray/medipen/salbutamol/benn = 4, /obj/item/cp13_ice_reset = 4)

/obj/machinery/vending/cyberpunk_corporate/ho_shi
	name = "Автомат · Ho Shi"
	corp_manufacturer = CYBERPUNK_CORP_HO_SHI
	cyberpunk_corporate_vendor_id = CYBERPUNK_CORP_HO_SHI
	preloaded_corporation_id = CYBERPUNK_CORP_HO_SHI
	preloaded_corporate_manufacturer = "ho_shi"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/ho_shi
	icon_state = "engi"
	payment_department = NO_FREEBIES
	products = list(/obj/item/stock_parts/power_store/cell = 4)

/obj/machinery/vending/cyberpunk_corporate/blackrock
	name = "Автомат · Blackrock"
	corp_manufacturer = CYBERPUNK_CORP_BLACKROCK
	cyberpunk_corporate_vendor_id = CYBERPUNK_CORP_BLACKROCK
	preloaded_corporation_id = CYBERPUNK_CORP_BLACKROCK
	preloaded_corporate_manufacturer = "blackrock_investigate"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/blackrock
	icon_state = "tool"
	payment_department = NO_FREEBIES
	products = list(/obj/item/multitool = 4)

/obj/machinery/vending/cyberpunk_corporate/trans_travel
	name = "Автомат · Старлайт"
	corp_manufacturer = CYBERPUNK_CORP_STARLIGHT
	cyberpunk_corporate_vendor_id = CYBERPUNK_CORP_STARLIGHT
	preloaded_corporation_id = CYBERPUNK_CORP_STARLIGHT
	preloaded_corporate_manufacturer = "starlight"
	preloaded_module_type = /datum/cyberpunk_machine_module/corporate_vending_bus/trans_travel
	icon_state = "tool"
	payment_department = NO_FREEBIES
	products = list(/obj/item/flashlight/starlight_beacon = 4)
