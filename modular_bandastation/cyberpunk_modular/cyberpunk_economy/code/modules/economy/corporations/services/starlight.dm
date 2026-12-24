//CYBERPUNK CORPORATIONS - Starlight service completion.
/datum/cyberpunk_corporation
	var/list/starlight_shipments = list()

/datum/cyberpunk_corporation/Destroy()
	for(var/key in starlight_shipments)
		var/list/records = starlight_shipments[key]
		QDEL_LIST(records)
	starlight_shipments = null
	for(var/key in cy_starlight_stores)
		qdel(cy_starlight_stores[key])
	cy_starlight_stores = null
	cy_taxi_eta = null
	return ..()

/// Only queued orders process; live tracking reads weak references when the buyer opens the UI.
/datum/cyberpunk_starlight_shipment
	var/datum/weakref/cargo_ref
	var/datum/weakref/customer_ref
	var/datum/weakref/source_ref
	var/datum/weakref/beacon_ref
	var/datum/weakref/corporation_ref
	var/owner_key
	var/cargo_name
	var/status = "tracking"
	var/turf/destination
	var/turf/pickup_turf
	var/priority_delivery = FALSE
	var/created_at
	var/next_dispatch_at = 0
	var/persistent_tracking = FALSE
	var/datum/weakref/ordered_product_ref
	var/datum/weakref/payer_ref
	var/reserved_payment = 0
	var/market_order = FALSE

/datum/cyberpunk_starlight_shipment/Destroy()
	STOP_PROCESSING(SSobj, src)
	refund_reservation()
	cargo_ref = null
	customer_ref = null
	source_ref = null
	beacon_ref = null
	corporation_ref = null
	destination = null
	pickup_turf = null
	return ..()

/datum/cyberpunk_starlight_shipment/proc/refund_reservation()
	var/datum/bank_account/payer = payer_ref?.resolve()
	if(reserved_payment)
		payer?.adjust_money(reserved_payment, "Возврат за заказ Старлайта")
	reserved_payment = 0
	payer_ref = null

/datum/cyberpunk_starlight_shipment/proc/finish(success)
	if(status == "received" || status == "failed" || status == "delivered")
		return
	status = success ? "delivered" : "failed"
	refund_reservation()
	STOP_PROCESSING(SSobj, src)
	var/mob/customer = customer_ref?.resolve()
	if(customer)
		to_chat(customer, span_notice("Starlight: [cargo_name] - [status]."))

/datum/cyberpunk_starlight_shipment/process(seconds_per_tick)
	if(!(status in list("queued", "awaiting stock")))
		return PROCESS_KILL
	if(world.time < next_dispatch_at)
		return
	next_dispatch_at = world.time + (priority_delivery ? 5 SECONDS : 10 SECONDS)
	var/obj/machinery/source = source_ref?.resolve()
	var/mob/living/customer = customer_ref?.resolve()
	var/obj/item/cyberpunk_delivery_beacon/beacon = beacon_ref?.resolve()
	var/datum/cyberpunk_corporation/corporation = corporation_ref?.resolve()
	var/turf/pickup = pickup_turf || get_turf(source)
	if(!source || !corporation || world.time > created_at + 10 MINUTES)
		finish(FALSE)
		return
	var/atom/movable/cargo = cargo_ref?.resolve()
	// Custody can fail while the source is off or all dispatch agents are busy.
	if(status == "queued" && (!cargo || cargo.loc != pickup || cargo.anchored))
		finish(FALSE)
		return
	if(!source.is_operational)
		return
	var/turf/dropoff = get_turf(customer)
	if(beacon?.active && beacon.owner_key == owner_key && isturf(beacon.loc))
		dropoff = get_turf(beacon)
	if(!dropoff || !is_station_level(dropoff.z) || isspaceturf(dropoff) || is_area_virtual(get_area(dropoff)))
		return
	if(dropoff.is_blocked_turf(exclude_mobs = TRUE))
		for(var/direction in GLOB.cardinals)
			var/turf/nearby = get_step(dropoff, direction)
			if(isopenturf(nearby) && !isspaceturf(nearby) && !nearby.is_blocked_turf(exclude_mobs = TRUE))
				dropoff = nearby
				break
		if(dropoff.is_blocked_turf(exclude_mobs = TRUE))
			return
	if(market_order)
		complete_market_order(source, corporation, dropoff)
		return
	corporation.update_agent_pool()
	if(!corporation.service_auto_enabled || corporation.agents_available <= 0)
		return
	if(status == "awaiting stock")
		var/obj/machinery/vending/vendor = source
		var/datum/data/vending_product/product = ordered_product_ref?.resolve()
		if(!istype(vendor) || !(product in vendor.product_records) || vendor.get_cyberpunk_supply_corporation() != corporation)
			finish(FALSE)
			return
		if(product.amount <= LAZYLEN(product.returned_products))
			vendor.schedule_cyberpunk_preorder_supply(product)
			return
		var/obj/item/ordered_item = vendor.dispense(product, pickup, silent = TRUE)
		if(!ordered_item)
			return
		cargo_ref = WEAKREF(ordered_item)
		cargo = ordered_item
		ordered_product_ref = null
		corporation.add_funds(reserved_payment, "Заказ с доставкой: [product.name]")
		reserved_payment = 0
		payer_ref = null
		status = "queued"
	destination = dropoff
	var/obj/vehicle/ridden/cyberpunk/avi/automated/delivery_drone/courier = new(pickup)
	courier.cyberpunk_route_corporation_id = CYBERPUNK_CORP_STARLIGHT
	courier.cyberpunk_priority_delivery = priority_delivery
	if(!courier.start_cyberpunk_avi_delivery(pickup, destination, list(cargo)))
		qdel(courier)
		finish(FALSE)
		return
	if(!corporation.dispatch_agent("queued beacon delivery", 5 MINUTES))
		qdel(courier)
		return
	courier.track_starlight_shipment(src, dropoff)
	STOP_PROCESSING(SSobj, src)

/obj/vehicle/ridden/cyberpunk
	var/list/cargo_tracking_refs

/obj/vehicle/ridden/cyberpunk/proc/track_starlight_shipment(datum/cyberpunk_starlight_shipment/shipment, turf/dropoff)
	LAZYADD(cargo_tracking_refs, WEAKREF(shipment))
	shipment.status = "in transit"
	shipment.destination = dropoff

/obj/vehicle/ridden/cyberpunk/proc/track_starlight_delivery(mob/living/customer, list/cargo_atoms, turf/dropoff)
	if(!customer)
		return
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(cyberpunk_route_corporation_id || CYBERPUNK_CORP_STARLIGHT)
	if(!corporation?.has_edict("starlight_log_observation"))
		return
	for(var/atom/movable/cargo as anything in cargo_atoms)
		if(QDELETED(cargo))
			continue
		var/datum/cyberpunk_starlight_shipment/shipment = corporation.register_starlight_tracking(customer, cargo)
		if(shipment)
			track_starlight_shipment(shipment, dropoff)

/obj/vehicle/ridden/cyberpunk/proc/finish_starlight_delivery(list/delivered_cargo)
	for(var/datum/weakref/shipment_ref as anything in cargo_tracking_refs)
		var/datum/cyberpunk_starlight_shipment/shipment = shipment_ref.resolve()
		if(shipment?.status == "in transit")
			var/atom/movable/cargo = shipment.cargo_ref?.resolve()
			shipment.finish(cargo && (cargo in delivered_cargo))
	cargo_tracking_refs = null

/datum/cyberpunk_corporation/proc/register_starlight_tracking(mob/living/customer, atom/movable/cargo, order_name)
	if((id != CYBERPUNK_CORP_STARLIGHT && !is_conglomerate) || !customer || (!cargo && !order_name))
		return null
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	if(!key)
		return null
	var/list/records = starlight_shipments[key]
	if(!records)
		records = list()
		starlight_shipments[key] = records
	for(var/datum/cyberpunk_starlight_shipment/existing as anything in records.Copy())
		if(cargo && existing.cargo_ref?.resolve() == cargo && !(existing.status in list("received", "failed")))
			return existing
		if(existing.status in list("received", "failed"))
			records -= existing
			qdel(existing)
	if(length(records) >= 32)
		return null
	var/datum/cyberpunk_starlight_shipment/shipment = new
	if(cargo)
		shipment.cargo_ref = WEAKREF(cargo)
	shipment.customer_ref = WEAKREF(customer)
	shipment.corporation_ref = WEAKREF(src)
	shipment.owner_key = key
	shipment.cargo_name = cargo?.name || order_name
	shipment.created_at = world.time
	records += shipment
	return shipment

/datum/cyberpunk_corporation/proc/get_starlight_tracking_ui(mob/living/customer)
	var/list/result = list()
	if((id != CYBERPUNK_CORP_STARLIGHT && !is_conglomerate) || !istype(customer))
		return result
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	for(var/datum/cyberpunk_starlight_shipment/shipment as anything in starlight_shipments[key])
		var/atom/movable/cargo = shipment.cargo_ref?.resolve()
		if(!cargo && shipment.status != "awaiting stock")
			shipment.finish(FALSE)
		else if(cargo && !shipment.persistent_tracking && customer.contains(cargo))
			shipment.status = "received"
		var/turf/position = shipment.status != "received" && has_edict("starlight_log_observation") ? get_turf(cargo) : null
		result += list(list("ref" = REF(shipment), "name" = shipment.cargo_name, "status" = shipment.status, "position" = position ? "[position.x], [position.y], [position.z]" : "-", "canClear" = !(shipment.status in list("awaiting stock", "queued", "in transit"))))
	return result

/datum/cyberpunk_corporation/proc/clear_starlight_tracking(mob/living/customer, shipment_ref)
	if((id != CYBERPUNK_CORP_STARLIGHT && !is_conglomerate) || !istype(customer))
		return FALSE
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	var/list/records = starlight_shipments[key]
	for(var/datum/cyberpunk_starlight_shipment/shipment as anything in records)
		if(REF(shipment) != shipment_ref || (shipment.status in list("awaiting stock", "queued", "in transit")))
			continue
		records -= shipment
		qdel(shipment)
		return TRUE
	return FALSE

/obj/machinery/vending/proc/attach_starlight_tracking(mob/living/customer)
	var/datum/cyberpunk_corporation/corporation = get_cyberpunk_supply_corporation()
	if(corporation?.id != CYBERPUNK_CORP_STARLIGHT || !corporation.has_edict("starlight_log_observation") || !corporation.is_subscribed(customer) || !is_operational || !Adjacent(customer) || customer.incapacitated)
		return FALSE
	var/list/choices = list()
	for(var/obj/target in range(1, customer))
		if(target != src && !(target.flags_1 & HOLOGRAM_1))
			choices["[target.name] ([REF(target)])"] = target
	var/obj/item/held = customer.get_active_held_item()
	if(held)
		choices["Held: [held.name]"] = held
	var/selection = tgui_input_list(customer, "Attach a cargo tracker.", name, choices)
	var/obj/target = choices[selection]
	if(QDELETED(target) || QDELETED(customer) || !Adjacent(customer) || !is_operational || customer.incapacitated || !corporation.has_edict("starlight_log_observation") || !corporation.is_subscribed(customer))
		return FALSE
	if(target != customer.get_active_held_item() && (!isturf(target.loc) || target.z != customer.z || get_dist(target, customer) > 1 || !target.IsReachableBy(customer)))
		return FALSE
	var/datum/cyberpunk_starlight_shipment/tracker = corporation.register_starlight_tracking(customer, target)
	if(!tracker)
		return FALSE
	tracker.persistent_tracking = TRUE
	to_chat(customer, span_notice("Starlight tracking attached to [target]."))
	return TRUE

/obj/item/flashlight/starlight_beacon
	name = "Starlight Beacon lamp"
	desc = "A compact Starlight courier lamp with route-marker firmware."
	cyberpunk_manufacturer = "Starlight"
	cyberpunk_quality = 116
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 125

/obj/item/radio/starlight_burst
	name = "Starlight Burst radio"
	desc = "A Starlight-branded radio for short logistics confirmations."
	cyberpunk_manufacturer = "Starlight"
	cyberpunk_quality = 115
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 150

/obj/item/multitool/starlight_pathfinder
	name = "Starlight Pathfinder multitool"
	desc = "A Starlight routing multitool used by premium courier crews."
	cyberpunk_manufacturer = "Starlight"
	cyberpunk_quality = 122
	cyberpunk_rarity = "rare"
	cyberpunk_base_price = 260

/obj/item/crowbar/starlight_quickjack
	name = "Starlight Quickjack"
	desc = "A lightweight courier crowbar sold as a route recovery tool."
	cyberpunk_manufacturer = "Starlight"
	cyberpunk_quality = 114
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 120

/proc/cyberpunk_prepare_starlight_package(obj/item/storage/box/package, subscribed = FALSE)
	if(!package)
		return FALSE
	new /obj/item/flashlight/starlight_beacon(package)
	new /obj/item/radio/starlight_burst(package)
	new /obj/item/crowbar/starlight_quickjack(package)
	new /obj/item/stack/sheet/glass(package)
	if(subscribed)
		new /obj/item/multitool/starlight_pathfinder(package)
		new /obj/item/stack/sheet/iron/five(package)
	return TRUE

/proc/cyberpunk_complete_starlight_service(datum/weakref/user_ref, corporation_id, service_id)
	var/mob/living/user = user_ref?.resolve()
	if(!user || QDELETED(user))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	cyberpunk_spawn_service_agent(corporation_id, service_id, user, corporation?.get_service_label(service_id))
	switch(service_id)
		if("delivery")
			return corporation?.request_starlight_route_service(user, service_id)
		if("return")
			var/obj/item/held_item = user.get_active_held_item()
			if(!cyberpunk_starlight_return_eligible(held_item))
				to_chat(user, span_warning("Starlight return program needs an active held item."))
				return FALSE
			var/return_value = max(1, round(held_item.get_cyberpunk_price(user) * (corporation?.is_subscribed(user) ? 0.6 : 0.4)))
			var/datum/bank_account/user_account = user.get_bank_account()
			if(!user_account || !user.temporarilyRemoveItemFromInventory(held_item))
				return FALSE
			user_account.adjust_money(return_value, "Starlight return program")
			qdel(held_item)
			to_chat(user, span_notice("Starlight return program credits [return_value][MONEY_SYMBOL]."))
		if("transport")
			return corporation?.request_starlight_route_service(user, service_id)
		if("influence")
			user.adjust_stamina_loss(-35)
			user.add_mood_event("starlight_influence", /datum/mood_event/starlight_influence)
			to_chat(user, span_notice("Starlight influence pulse stabilizes your tempo."))
	SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "market", 2, 0, "Starlight service completed: [service_id]")
	return TRUE

/proc/cyberpunk_starlight_return_eligible(obj/item/item)
	if(QDELETED(item) || item.cp13_asset_id || item.cp13_issued || item.cyberpunk_contract_id || (item.item_flags & ABSTRACT) || (item.flags_1 & (HOLOGRAM_1 | ADMIN_SPAWNED_1)) || (item.atom_storage && length(item.contents)))
		return FALSE
	var/manufacturer = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(item))
	return manufacturer in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_MEDICAL)

/datum/cyberpunk_corporation/proc/request_starlight_route_service(mob/living/user, service_id)
	if((id != CYBERPUNK_CORP_STARLIGHT && !is_conglomerate) || !can_request_service(service_id) || !user || !service_auto_enabled)
		return FALSE
	if(service_id == "transport" && !has_edict("starlight_log_help") && !is_subscribed(user))
		return FALSE
	var/turf/pickup = get_turf(user)
	var/atom/movable/cargo = service_id == "transport" ? user : user.get_active_held_item()
	if(!pickup || !is_station_level(pickup.z) || !cargo || cargo.anchored || user.buckled)
		return FALSE
	var/list/modes = list("Coordinates")
	if(is_subscribed(user) || has_edict("starlight_trade_analysis"))
		modes += "My beacon"
	if(id == CYBERPUNK_CORP_STARLIGHT && reorganized && service_id == "delivery" && is_subscribed(user) && has_edict("starlight_phase_tuning") && owns_technology(TECHWEB_NODE_UNREGULATED_BLUESPACE))
		modes += "Фазовая доставка"
	var/mode = tgui_input_list(user, "Delivery destination.", name, modes)
	var/turf/destination
	if(mode in list("My beacon", "Фазовая доставка"))
		var/list/beacons = list()
		var/character_key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
		for(var/obj/item/cyberpunk_delivery_beacon/beacon as anything in GLOB.cyberpunk_starlight_beacons)
			if(beacon.owner_key == character_key && beacon.active && isturf(beacon.loc))
				beacons["[beacon.name] ([beacon.x],[beacon.y],[beacon.z])"] = beacon
		var/choice = tgui_input_list(user, "Active destination beacon.", name, beacons)
		var/obj/item/cyberpunk_delivery_beacon/beacon = beacons[choice]
		destination = get_turf(beacon)
	else if(mode == "Coordinates")
		var/target_x = tgui_input_number(user, "Destination X.", name, pickup.x, world.maxx, 1)
		var/target_y = tgui_input_number(user, "Destination Y.", name, pickup.y, world.maxy, 1)
		var/target_z = tgui_input_number(user, "Destination Z.", name, pickup.z, world.maxz, 1)
		if(!target_x || !target_y || !target_z)
			return FALSE
		destination = locate(round(target_x), round(target_y), round(target_z))
	if(!destination || !is_station_level(destination.z) || isspaceturf(destination) || destination.is_blocked_turf(source_atom = user))
		return FALSE
	var/phase_delivery = mode == "Фазовая доставка"
	var/cost = cyberpunk_starlight_delivery_cost("avi", list(cargo), id) * (phase_delivery ? 2 : 1)
	if(tgui_alert(user, "Request transport to [destination.x],[destination.y],[destination.z] for [cost][MONEY_SYMBOL]?", name, list("Yes", "No")) != "Yes")
		return FALSE
	if(QDELETED(user) || QDELETED(cargo) || get_turf(user) != pickup || !can_request_service(service_id) || !service_auto_enabled || user.buckled)
		return FALSE
	if(service_id == "delivery")
		if(user.get_active_held_item() != cargo || !user.transferItemToLoc(cargo, pickup))
			return FALSE
	if(phase_delivery)
		var/datum/bank_account/account = user.get_bank_account()
		if(!destination.is_blocked_turf(source_atom = user) && has_edict("starlight_phase_tuning") && owns_technology(TECHWEB_NODE_UNREGULATED_BLUESPACE) && account?.adjust_money(-cost, "Фазовая доставка Старлайт"))
			cargo.forceMove(destination)
			add_funds(cost, "phase delivery")
			add_data("route", 2, "phase delivery")
			to_chat(user, span_notice("Груз переброшен к вашему маяку."))
			return TRUE
		user.put_in_hands(cargo)
		return FALSE
	if(!cyberpunk_request_starlight_delivery(user, pickup, destination, list(cargo), corporation_id = id))
		if(isitem(cargo))
			user.put_in_hands(cargo)
		return FALSE
	add_history("[user.real_name] requested [service_id] to [destination.x],[destination.y],[destination.z]")
	return TRUE

/datum/mood_event/starlight_influence
	description = "Starlight's feed is keeping my pace tuned."
	mood_change = 2
	timeout = 3 MINUTES

/// Cargo never becomes an item blueprint. The same object stays in escrow until a successful delivery.
/obj/effect/cy_starlight_store
	name = "склад Старлайт"
	var/list/in_transit = list()

/obj/effect/cy_starlight_store/proc/take_order(obj/item/product, mob/living/customer, turf/target, wait_time)
	if(!product || product.loc != src || in_transit[REF(product)] || !target)
		return FALSE
	in_transit[REF(product)] = TRUE
	addtimer(CALLBACK(src, PROC_REF(deliver), WEAKREF(product), WEAKREF(customer), target, REF(product)), wait_time)
	return TRUE

/obj/effect/cy_starlight_store/proc/deliver(datum/weakref/order, datum/weakref/buyer, turf/target, order_key)
	if(!in_transit[order_key])
		return
	in_transit -= order_key
	var/obj/item/product = order.resolve()
	if(!product || product.loc != src)
		return
	var/mob/living/customer = buyer.resolve()
	if(!isopenturf(target) || !is_station_level(target.z) || is_space_or_openspace(target) || is_area_virtual(get_area(target)) || target.is_blocked_turf(exclude_mobs = TRUE) || !product.forceMove(target))
		if(customer)
			to_chat(customer, span_warning("Точка выдачи занята. [product] остаётся на складе."))
		return
	if(customer)
		to_chat(customer, span_notice("Старлайт доставил [product] в [get_area(target)]."))

/datum/cyberpunk_corporation
	var/list/cy_starlight_stores = list()
	var/list/cy_taxi_eta = list()

/datum/cyberpunk_corporation/proc/cy_starlight_delay(mob/living/customer)
	return is_subscribed(customer) ? 1 MINUTES : 3 MINUTES

/datum/cyberpunk_corporation/proc/cy_storage_limit(mob/living/customer)
	return is_subscribed(customer) ? 15 : 10

/obj/machinery/vending/proc/cy_starlight_ready(mob/living/user, datum/cyberpunk_corporation/company, directive)
	return !QDELETED(src) && !QDELETED(user) && company?.id == CYBERPUNK_CORP_STARLIGHT && get_cyberpunk_vendor_service_corporation() == company && (!directive || company.has_edict(directive)) && is_operational && !is_area_virtual(get_area(src)) && user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY)

/obj/machinery/vending/proc/cy_starlight_services(mob/living/user, datum/cyberpunk_corporation/company)
	if(!cy_starlight_ready(user, company))
		return FALSE
	var/sub = company.is_subscribed(user)
	var/list/menu = list()
	if(sub || company.has_edict("starlight_service"))
		menu["Такси · [sub ? 1 : 2] мин."] = "taxi"
	if(sub)
		menu["Гардероб [company.has_edict("starlight_phase") ? "· фазовая связь" : "· доставка за 1 мин."]"] = "wardrobe"
		menu["Вызвать машину из гаража"] = "garage"
	if(company.has_edict("starlight_storage"))
		menu["Сдать предмет из руки на склад"] = "store"
		menu["Заказать со склада · [sub ? 1 : 3] мин."] = "retrieve"
	if(company.has_edict("starlight_ore"))
		menu["Разобрать руду или материал [sub ? "· 25/50 кр." : "на исследования"]"] = "ore"
	if(company.has_edict("starlight_return"))
		menu["Выкуп чужого товара · [sub ? 60 : 40]%"] = "return"
	if(company.has_edict("starlight_dispenser"))
		menu[cy_starlight_dispenser?.resolve() ? "Сложить диспенсер" : "Выдвинуть диспенсер"] = "dispenser"
	if(company.has_edict("starlight_lift"))
		menu["Стопкран · установить деталь из автомата"] = "lift"
	if(company.has_edict("starlight_distribution"))
		menu["Распределение топлива · [cy_starlight_reserve] ед."] = "fuel"
	if(!length(menu))
		balloon_alert(user, "нужна подписка или эдикт")
		return FALSE
	var/choice = menu[tgui_input_list(user, "Услуги Старлайт", name, menu)]
	if(!choice || !cy_starlight_ready(user, company))
		return FALSE
	switch(choice)
		if("taxi")
			return company.cy_starlight_taxi(user, src)
		if("wardrobe")
			if(!company.is_subscribed(user))
				return FALSE
			if(company.has_edict("starlight_phase"))
				return cyberpunk_open_property_wardrobe(user)
			var/list/options = list()
			for(var/list/record as anything in user.cyberpunk_round_wardrobe_items)
				options["[record["name"]] × [record["count"]]"] = record["id"]
			if(!length(options))
				balloon_alert(user, "гардероб пуст")
				return FALSE
			var/order = options[tgui_input_list(user, "Доставка к автомату за минуту", name, options)]
			if(order && cy_starlight_ready(user, company) && company.is_subscribed(user))
				addtimer(CALLBACK(src, PROC_REF(cy_wardrobe_arrival), WEAKREF(user), order), 1 MINUTES)
				to_chat(user, span_notice("Подойдите к этому автомату через минуту за заказом."))
				return TRUE
		if("garage")
			return cy_call_garage(user, company)
		if("store", "retrieve")
			return cy_starlight_storage(user, company, choice == "store")
		if("ore", "return")
			return cy_starlight_scrap(user, company, choice == "ore")
		if("dispenser")
			return cy_toggle_dispenser(user, company)
		if("lift")
			return cy_starlight_lift(user, company)
		if("fuel")
			return cy_supply_fuel(user, company)
	return FALSE

/obj/machinery/vending/proc/cy_wardrobe_arrival(datum/weakref/customer, order)
	var/mob/living/user = customer.resolve()
	var/datum/cyberpunk_corporation/company = get_cyberpunk_vendor_service_corporation()
	if(!user)
		return
	if(!cy_starlight_ready(user, company) || !company.is_subscribed(user))
		to_chat(user, span_warning("Выдача отменена. Заказ остался в гардеробе."))
		return
	to_chat(user, span_notice(user.cyberpunk_extract_round_wardrobe_item(order)))

/obj/machinery/vending/proc/cy_starlight_storage(mob/living/user, datum/cyberpunk_corporation/company, deposit)
	if(!cy_starlight_ready(user, company, "starlight_storage"))
		return FALSE
	var/key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	if(!key)
		return FALSE
	var/obj/effect/cy_starlight_store/locker = company.cy_starlight_stores[key]
	if(!locker)
		locker = new(null)
		company.cy_starlight_stores[key] = locker
	if(deposit)
		var/obj/item/held = user.get_active_held_item()
		if(!held || held.anchored || (held.item_flags & ABSTRACT) || (held.flags_1 & HOLOGRAM_1) || length(locker.contents) >= company.cy_storage_limit(user))
			balloon_alert(user, "нет предмета или склад полон")
			return FALSE
		for(var/atom/movable/part as anything in held.get_all_contents())
			if(isliving(part))
				return FALSE
		if(!user.transferItemToLoc(held, locker))
			return FALSE
		to_chat(user, span_notice("Склад Старлайт · [length(locker.contents)]/[company.cy_storage_limit(user)]. Хранение до конца раунда."))
		return TRUE
	var/list/choices = list()
	for(var/obj/item/product in locker)
		if(!locker.in_transit[REF(product)])
			choices["[length(choices)+1]. [product.name]"] = product
	if(!length(choices))
		balloon_alert(user, "нет свободных заказов")
		return FALSE
	var/obj/item/requested = choices[tgui_input_list(user, "Доставка к своему активному маяку или к точке вызова", name, choices)]
	if(!requested || !cy_starlight_ready(user, company, "starlight_storage") || key != SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account()))
		return FALSE
	var/turf/destination = get_turf(find_cyberpunk_shipment_beacon(SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account()))) || get_turf(user)
	if(!is_station_level(destination.z) || !locker.take_order(requested, user, destination, company.cy_starlight_delay(user)))
		balloon_alert(user, "точка выдачи недоступна")
		return FALSE
	to_chat(user, span_notice("Заказ отправлен в [get_area(destination)], [destination.x], [destination.y]."))
	return TRUE

/obj/machinery/vending/proc/cy_starlight_scrap(mob/living/user, datum/cyberpunk_corporation/company, materials)
	if(!cy_starlight_ready(user, company, materials ? "starlight_ore" : "starlight_return"))
		return FALSE
	var/obj/item/held = user.get_active_held_item()
	if(!held || held.cyberpunk_contract_id || held.cp13_asset_id || held.cp13_issued || (held.flags_1 & (HOLOGRAM_1 | ADMIN_SPAWNED_1)) || (held.item_flags & ABSTRACT))
		return FALSE
	var/units = 1
	var/amount = 0
	var/subscribed = company.is_subscribed(user)
	if(materials)
		var/obj/item/stack/material = held
		if(!(istype(material, /obj/item/stack/ore) || istype(material, /obj/item/stack/sheet)) || material.is_cyborg)
			balloon_alert(user, "нужна руда или листы")
			return FALSE
		units = material.get_amount()
		if(units < 1)
			return FALSE
		amount = subscribed ? units * (istype(material, /obj/item/stack/ore) ? 25 : 50) : 0
	else
		if(!cyberpunk_starlight_return_eligible(held))
			balloon_alert(user, "товар не подходит")
			return FALSE
		amount = max(1, round(held.get_cyberpunk_price(user) * (subscribed ? 0.6 : 0.4)))
	var/datum/bank_account/account = user.get_bank_account()
	if((amount && !account) || !user.temporarilyRemoveItemFromInventory(held))
		return FALSE
	if(amount && !account.adjust_money(amount, "Старлайт · разбор товара"))
		user.put_in_hands(held)
		return FALSE
	qdel(held)
	if(materials)
		company.add_data("engineering", units, "Разбор материалов")
	to_chat(user, span_notice("Принято. Начислено [amount] кр."))
	return TRUE

/// The taxi uses the existing traffic lanes and a real NPC driver. It waits for the caller.
/datum/cyberpunk_corporation/proc/cy_starlight_taxi(mob/living/customer, obj/machinery/vending/vendor)
	if(id != CYBERPUNK_CORP_STARLIGHT || !istype(customer) || customer.incapacitated || !isturf(customer.loc))
		return FALSE
	var/subscriber = is_subscribed(customer)
	if(!has_edict("starlight_service") && !(vendor?.cy_starlight_ready(customer, src) && subscriber))
		return FALSE
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	if(!key || cy_taxi_eta[key] > world.time)
		customer.balloon_alert(customer, "такси уже вызвано")
		return FALSE
	var/turf/pickup = get_turf(vendor || customer)
	var/turf/stop = cy_starlight_stop(pickup)
	if(!stop)
		customer.balloon_alert(customer, "нет дороги поблизости")
		return FALSE
	var/delay = subscriber ? 1 MINUTES : 2 MINUTES
	cy_taxi_eta[key] = world.time + delay + 1 MINUTES
	addtimer(CALLBACK(src, PROC_REF(cy_starlight_arrive), WEAKREF(customer), pickup, subscriber), delay)
	to_chat(customer, span_notice("Такси прибудет через [subscriber ? 1 : 2] мин. Ближайшая остановка — [stop.x], [stop.y]."))
	return TRUE

/datum/cyberpunk_corporation/proc/cy_starlight_stop(turf/pickup)
	for(var/turf/tile as anything in spiral_range_turfs(12, pickup))
		if(SScyberpunk_city_ai.lane_next[tile] && !SScyberpunk_city_ai.crossings[tile] && !tile.is_blocked_turf() && !SScyberpunk_city_ai.lane_blocked(null, tile))
			return tile

/datum/cyberpunk_corporation/proc/cy_starlight_arrive(datum/weakref/customer, turf/pickup, subscriber)
	var/mob/living/user = customer.resolve()
	if(!user)
		return
	var/turf/stop = cy_starlight_stop(pickup)
	if(!stop)
		to_chat(user, span_warning("Такси не может остановиться. Дорога занята."))
		return
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/taxi = new(stop)
	if(!taxi.cyb_start_drive())
		qdel(taxi)
		return
	taxi.registered_owner = "starlight_taxi"
	if(subscriber)
		taxi.max_integrity = round(taxi.max_integrity * 1.5)
		taxi.atom_integrity = taxi.max_integrity
	taxi.cy_taxi_customer = customer
	taxi.cy_taxi_stop()
	addtimer(CALLBACK(taxi, TYPE_PROC_REF(/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi, finish_service)), 1 MINUTES)
	to_chat(user, span_notice("Такси ожидает на дороге [stop.x], [stop.y]. Перетащите себя на машину. После посадки выберите адрес через «Навигацию»."))

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi
	name = "такси Старлайт"
	var/datum/weakref/cy_taxi_customer
	var/turf/cy_taxi_target
	var/cy_taxi_label
	var/cy_taxi_revision = 0
	var/cy_taxi_blocked_at

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/after_add_occupant(mob/passenger)
	. = ..()
	if(cy_taxi_customer?.resolve() == passenger)
		cy_taxi_stop()
		to_chat(passenger, span_notice("Старлайт · Откройте «Навигацию» и выберите адрес. Повторное нажатие позволяет сменить маршрут или выйти раньше."))

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/after_remove_occupant(mob/passenger)
	. = ..()
	if(cy_taxi_customer?.resolve() == passenger && city_driver)
		cy_taxi_stop()

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_stop()
	cy_taxi_revision++
	cy_taxi_target = null
	cy_taxi_label = null
	brake_until = INFINITY
	cy_set_velocity_from_dir(NONE, 0)
	current_speed = 0

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/update_pixel_movement(seconds_per_tick)
	. = ..()
	if(!cy_taxi_target || !city_driver)
		return
	if(lane_position == cy_taxi_target)
		for(var/mob/passenger as anything in occupants)
			to_chat(passenger, span_notice("Старлайт · Прибыли. [cy_taxi_label]. Выход — Alt+E."))
		cy_taxi_stop()
	else if(current_speed)
		cy_taxi_blocked_at = null
	else if(!cy_taxi_blocked_at)
		cy_taxi_blocked_at = world.time + 10 SECONDS
	else if(world.time >= cy_taxi_blocked_at)
		cy_taxi_blocked_at = INFINITY
		var/mob/living/customer = cy_taxi_customer?.resolve()
		if(customer?.loc == src)
			to_chat(customer, span_notice("Старлайт · Проезд занят. Когда путь освободится, мы продолжим поездку. Можно выйти сейчас через Alt+E."))

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_can_direct(mob/living/customer)
	var/mob/living/driver = city_driver?.resolve()
	return !QDELETED(src) && !QDELETED(customer) && cy_taxi_customer?.resolve() == customer && customer.loc == src && !customer.incapacitated && driver && driver.stat == CONSCIOUS && !driver.client && driver == get_primary_driver() && lane_position

/// Only offer stops on this car's directed lane. A crossing or a turn is not a lay-by.
/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_stops()
	var/list/stops = list()
	var/list/lanes = SScyberpunk_city_ai.lane_next
	var/turf/previous = lane_position
	for(var/i in 1 to length(lanes))
		var/turf/stop = lanes[previous]
		var/turf/next = lanes[stop]
		if(!stop || !next || stop == lane_position)
			break
		if(!SScyberpunk_city_ai.crossings[stop] && get_dir(previous, stop) == get_dir(stop, next) && !stop.density && !isgroundlessturf(stop))
			stops += stop
		previous = stop
	return stops

/// A destination on another storey is served by its staircase on the road level.
/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_address(list/options, list/stops, list/edges, atom/address, label)
	var/turf/door = get_turf(address)
	if(!door || !is_station_level(door.z))
		return
	if(door.z != z)
		// Pick the staircase by the address, not by the cab's current location.
		var/turf/projected = locate(door.x, door.y, z)
		var/list/edge = cyberpunk_service_z_next_edge(projected, door, edges, null, walking = TRUE)
		if(!edge)
			return
		label += door.z > z ? " · далее вверх" : " · далее вниз"
		door = cyberpunk_z_edge_approach(edge)
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/stop as anything in stops)
		var/dist = abs(stop.x - door.x) + abs(stop.y - door.y)
		if(dist < best_dist)
			best_dist = dist
			best = stop
	if(best && (cy_taxi_target || get_dist(best, lane_position) > 1))
		options["[label] · [best.x], [best.y]"] = best

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_destinations()
	var/list/options = list()
	var/list/stops = cy_taxi_stops()
	if(!length(stops))
		return options
	if(cy_taxi_target)
		options["Остановиться у ближайшей обочины"] = stops[1]
	var/list/edges = cyberpunk_service_z_edges()
	var/obj/docking_port/mobile/arrivals/cyberpunk_intercity/train = SSshuttle.arrivals
	if(istype(train))
		cy_taxi_address(options, stops, edges, train.city_platform, "Вокзал")
	for(var/obj/effect/landmark/cyberpunk_metro_stop/stop as anything in GLOB.cyberpunk_metro_stops)
		var/static/list/stations = list("metro south" = "Южная", "metro west" = "Западная", "metro east" = "Восточная", "metro north" = "Северная")
		cy_taxi_address(options, stops, edges, stop, "Метро · [stations[stop.stop_id] || stop.stop_id]")
	for(var/obj/effect/landmark/cyberpunk_city_point/clinic as anything in SScyberpunk_city_ai.city_points["staff_clinic"])
		cy_taxi_address(options, stops, edges, clinic, "Клиника · [get_area(clinic)]")
	for(var/obj/effect/landmark/cyberpunk_city_point/police/post in SScyberpunk_city_ai.city_points["role"])
		cy_taxi_address(options, stops, edges, post, "Полиция")
	var/list/offices = list()
	for(var/obj/machinery/modular_computer/preset/corporate_terminal/terminal in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer/preset/corporate_terminal))
		if(terminal.public_market || terminal.research_only)
			continue
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(terminal.corporation_id)
		if(!company || !is_station_level(terminal.z))
			continue
		var/obj/machinery/previous = offices[company]
		if(!previous || abs(terminal.z - z) < abs(previous.z - z))
			offices[company] = terminal
	for(var/datum/cyberpunk_corporation/company as anything in offices)
		cy_taxi_address(options, stops, edges, offices[company], company.name)
	for(var/business_id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/business = SScyberpunk_property.cyberpunk_businesses[business_id]
		if(business?.legal && business.terminal)
			cy_taxi_address(options, stops, edges, business.terminal, "Предприятие · [business.name]")
	return options

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_navigate(mob/living/customer)
	if(!cy_taxi_can_direct(customer))
		customer.balloon_alert(customer, "маршрут выбирает заказчик")
		return
	var/revision = cy_taxi_revision
	var/list/options = cy_taxi_destinations()
	if(!length(options))
		customer.balloon_alert(customer, "нет доступных остановок")
		return
	var/label = tgui_input_list(customer, cy_taxi_target ? "В пути · [cy_taxi_label]" : "Выберите адрес", "Навигация · Старлайт", options)
	if(!label || revision != cy_taxi_revision || !cy_taxi_can_direct(customer))
		return
	// The car keeps moving while the menu is open. Never drive another lap to stop early.
	var/list/stops = cy_taxi_stops()
	var/turf/destination = options[label]
	if(label == "Остановиться у ближайшей обочины" && length(stops))
		destination = stops[1]
	if(!(destination in stops))
		customer.balloon_alert(customer, "остановка недоступна")
		return
	cy_taxi_set_stop(destination, label)
	to_chat(customer, span_notice("Старлайт · Едем. [label]."))

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/cy_taxi_set_stop(turf/destination, label)
	cy_taxi_revision++
	cy_taxi_target = destination
	cy_taxi_label = label
	cy_taxi_blocked_at = null
	brake_until = 0

/obj/vehicle/sealed/car/cyberpunk/standard_car/city/starlight_taxi/proc/finish_service()
	var/mob/living/driver = city_driver?.resolve()
	if(occupant_amount() > (driver ? 1 : 0))
		addtimer(CALLBACK(src, PROC_REF(finish_service)), 1 MINUTES)
		return
	if(driver && !driver.client && driver.loc == src)
		qdel(driver)
	for(var/obj/item/storage/cyberpunk_property_compartment/trunk in contents)
		for(var/obj/item/item in trunk.contents.Copy())
			item.forceMove(drop_location())
	for(var/obj/machinery/machine as anything in installed_mechanisms)
		machine.forceMove(drop_location())
	qdel(src)

/obj/machinery/vending
	var/datum/weakref/cy_starlight_dispenser
	var/cy_starlight_reserve = 0
	var/cy_distribution_enabled = FALSE
	var/datum/weakref/cy_car_on_lift

/obj/machinery/vending/proc/cy_toggle_dispenser(mob/living/user, datum/cyberpunk_corporation/company)
	if(!cy_starlight_ready(user, company, "starlight_dispenser"))
		return FALSE
	var/obj/machinery/chem_dispenser/starlight_foldout/device = cy_starlight_dispenser?.resolve()
	if(device)
		if(device.beaker)
			balloon_alert(user, "сначала извлеките стакан")
			return FALSE
		qdel(device)
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/target = get_step(src, direction)
		if(!isopenturf(target) || is_space_or_openspace(target) || target.is_blocked_turf(exclude_mobs = FALSE))
			continue
		device = new(target)
		cy_starlight_dispenser = WEAKREF(device)
		device.RegisterSignals(src, list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED), TYPE_PROC_REF(/obj/machinery/chem_dispenser/starlight_foldout, retract))
		return TRUE
	balloon_alert(user, "нет места у автомата")
	return FALSE

/obj/machinery/chem_dispenser/starlight_foldout
	name = "выдвижной диспенсер Старлайт"
	resistance_flags = INDESTRUCTIBLE

/obj/machinery/chem_dispenser/starlight_foldout/proc/retract()
	SIGNAL_HANDLER
	if(beaker)
		beaker.forceMove(drop_location())
		beaker = null
	qdel(src)

/obj/machinery/chem_dispenser/starlight_foldout/wrench_act(mob/living/user, obj/item/tool)
	return TRUE

/obj/machinery/chem_dispenser/starlight_foldout/screwdriver_act(mob/living/user, obj/item/tool)
	return TRUE

/obj/machinery/vending/proc/cy_supply_fuel(mob/living/user, datum/cyberpunk_corporation/company)
	var/cost = max(1, cyberpunk_external_trade_price(/obj/item/stack/sheet/mineral/plasma))
	var/list/modes = list("Заказать 35 ед. за [cost] кр. и включить")
	if(cy_starlight_reserve > 0)
		modes += cy_distribution_enabled ? "Отключить" : "Включить"
	var/action = tgui_input_list(user, "Запас [round(cy_starlight_reserve, 0.1)]/350. Автоподача всем машинам и генераторам в радиусе двух клеток.", name, modes)
	if(!action || !cy_starlight_ready(user, company, "starlight_distribution"))
		return FALSE
	if(action == "Отключить")
		cy_distribution_enabled = FALSE
		return TRUE
	if(action == modes[1])
		if(cy_starlight_reserve > 315 || !company.cy_edict_charge(user, cost))
			return FALSE
		cy_starlight_reserve += 35
	cy_distribution_enabled = TRUE
	cy_distribute_stock()
	return TRUE

/// Only funded, explicitly enabled dispensers poll their immediate surroundings.
/obj/machinery/vending/proc/cy_distribute_stock()
	var/datum/cyberpunk_corporation/company = get_cyberpunk_vendor_service_corporation()
	if(!cy_distribution_enabled || cy_starlight_reserve <= 0 || company?.id != CYBERPUNK_CORP_STARLIGHT || !company.has_edict("starlight_distribution"))
		cy_distribution_enabled = FALSE
		return
	if(is_operational)
		for(var/obj/target in view(2, src))
			if(!isturf(target.loc) || get_dist(target, src) > 2)
				continue
			if(istype(target, /obj/vehicle/sealed/car/cyberpunk))
				var/obj/vehicle/sealed/car/cyberpunk/car = target
				var/amount = min(cy_starlight_reserve, max(0, car.max_fuel - car.fuel))
				if(car.refuel_vehicle(amount))
					cy_starlight_reserve -= amount
			else if(istype(target, /obj/machinery/power/cyberpunk_generator))
				var/obj/machinery/power/cyberpunk_generator/generator = target
				cy_starlight_reserve -= generator.cy_receive_resources(cy_starlight_reserve)
			if(cy_starlight_reserve <= 0)
				cy_distribution_enabled = FALSE
				return
	addtimer(CALLBACK(src, PROC_REF(cy_distribute_stock)), 5 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/obj/machinery/power/cyberpunk_generator/proc/cy_receive_resources(units)
	return 0

/obj/machinery/power/cyberpunk_generator/gasoline/cy_receive_resources(units)
	var/added = clamp(max_fuel_units - fuel_units, 0, units)
	fuel_units += added
	return added

/obj/machinery/power/cyberpunk_generator/nuclear_block/cy_receive_resources(units)
	var/added = min(FLOOR(units / 35, 1), max(0, max_fuel_units - fuel_units))
	fuel_units += added
	return added * 35

/obj/machinery/power/cyberpunk_generator/bioreactor/cy_receive_resources(units)
	var/added = clamp(max_biomass - biomass, 0, units)
	biomass += added
	return added

/obj/machinery/power/cyberpunk_generator/chemical_teg/cy_receive_resources(units)
	var/hot = clamp(max_reagent_units - hot_reagent_units, 0, units / 2)
	var/cold = clamp(max_reagent_units - cold_reagent_units, 0, units - hot)
	hot_reagent_units += hot
	cold_reagent_units += cold
	return hot + cold

/obj/machinery/vending/proc/cy_starlight_lift(mob/living/user, datum/cyberpunk_corporation/company)
	var/obj/vehicle/sealed/car/cyberpunk/car = cyberpunk_registered_vehicle(cyberpunk_vehicle_owner_key(user))
	if(!cy_lift_ready(user, company, car))
		balloon_alert(user, "припаркуйте свою машину рядом")
		return FALSE
	var/list/options = list()
	for(var/datum/data/vending_product/product as anything in product_records)
		if(!ispath(product.product_path, /obj/item/cyberpunk_vehicle_part) || product.amount < 1 || (product.cyberpunk_subscription_only && !company.is_subscribed(user)) || product.age_restricted)
			continue
		var/obj/item/cyberpunk_vehicle_part/model = product.product_path
		if(initial(model.part_category) == "taximeter" && car.max_occupants < 2)
			continue
		options["[product.name] · [max(1, get_cyberpunk_business_vending_price(product.price, product.name))] кр."] = product
	if(!length(options))
		balloon_alert(user, "нет деталей на складе")
		return FALSE
	var/datum/data/vending_product/part = options[tgui_input_list(user, "Выберите деталь со склада. Снятая деталь вернётся вам.", name, options)]
	if(!part || !cy_lift_ready(user, company, car))
		return FALSE
	var/cost = max(1, get_cyberpunk_business_vending_price(part.price, part.name))
	if(tgui_alert(user, "Установить [part.name] за [cost] кр.?", name, list("Да", "Нет")) != "Да" || !cy_lift_ready(user, company, car))
		return FALSE
	cy_car_on_lift = WEAKREF(car)
	car.anchored = TRUE
	visible_message(span_notice("[src] выдвигает распорки под [car]."))
	var/done = do_after(user, 3 SECONDS, target = src)
	if(!QDELETED(car))
		car.anchored = FALSE
	cy_car_on_lift = null
	if(!done || QDELETED(part) || !cy_lift_ready(user, company, car) || !(part in product_records) || part.amount < 1 || (part.cyberpunk_subscription_only && !company.is_subscribed(user)) || cost != max(1, get_cyberpunk_business_vending_price(part.price, part.name)))
		return FALSE
	var/datum/bank_account/account = user.get_bank_account()
	if(!account?.adjust_money(-cost, "Стопкран Старлайт"))
		return FALSE
	var/obj/item/cyberpunk_vehicle_part/component = dispense(part, get_turf(src), silent = TRUE)
	if(!istype(component))
		account.adjust_money(cost, "Возврат Стопкран")
		return FALSE
	car.install_vehicle_part(component.build_part_datum(), user)
	qdel(component)
	cyberpunk_corporate_record_sale(cost, part.name)
	update_appearance()
	return TRUE

/obj/machinery/vending/proc/cy_lift_ready(mob/living/user, datum/cyberpunk_corporation/company, obj/vehicle/sealed/car/cyberpunk/car)
	return cy_starlight_ready(user, company, "starlight_lift") && !cy_car_on_lift?.resolve() && !QDELETED(car) && car.Adjacent(src) && !car.anchored && car.registered_owner == cyberpunk_vehicle_owner_key(user) && !car.occupant_amount() && car.cy_get_speed() < 1 && car.garage_is_grounded()

/obj/machinery/vending/proc/cy_call_garage(mob/living/user, datum/cyberpunk_corporation/company)
	var/key = cyberpunk_vehicle_owner_key(user)
	var/datum/preferences/prefs = user.client?.prefs
	if(!prefs || !key || cyberpunk_registered_vehicle(key) || !company.is_subscribed(user))
		balloon_alert(user, "сначала верните машину в гараж")
		return FALSE
	var/list/options = list()
	var/list/slots = prefs.cyberpunk_garage_slots(key, SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account()))
	for(var/list/record as anything in slots)
		if(cyberpunk_garage_vehicle_type(record) && !cp13_dealer_eta(record))
			options["[length(options) + 1]. [record["name"]]"] = record
	if(!length(options))
		balloon_alert(user, "в гараже нет готовых машин")
		return FALSE
	var/list/request = options[tgui_input_list(user, "Выберите машину для подачи", name, options)]
	if(!request || !cy_starlight_ready(user, company) || !company.is_subscribed(user) || key != cyberpunk_vehicle_owner_key(user))
		return FALSE
	if(company.has_edict("starlight_phase"))
		return cy_car_arrival(WEAKREF(user), key, request)
	addtimer(CALLBACK(src, PROC_REF(cy_car_arrival), WEAKREF(user), key, request), 1 MINUTES)
	to_chat(user, span_notice("Старлайт подаст машину к автомату через минуту."))
	return TRUE

/obj/machinery/vending/proc/cy_car_arrival(datum/weakref/customer, key, list/request)
	var/mob/living/user = customer.resolve()
	var/datum/preferences/prefs = user?.client?.prefs
	var/datum/cyberpunk_corporation/company = get_cyberpunk_vendor_service_corporation()
	if(!prefs || key != cyberpunk_vehicle_owner_key(user) || cyberpunk_registered_vehicle(key) || cp13_registry().finished || !is_operational || company?.id != CYBERPUNK_CORP_STARLIGHT || !company.is_subscribed(user))
		return FALSE
	var/list/slots = prefs.cyberpunk_garage_slots(key, SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account()))
	var/index = slots.Find(request)
	if(!index)
		return FALSE
	for(var/turf/tile as anything in spiral_range_turfs(8, src))
		if(!istype(get_area(tile), /area/cyberpunk/city/road) || tile.x <= 1 || tile.y <= 1 || tile.x >= world.maxx || tile.y >= world.maxy)
			continue
		var/clear = TRUE
		for(var/turf/check as anything in RANGE_TURFS(1, tile))
			if(is_space_or_openspace(check) || check.is_blocked_turf(exclude_mobs = FALSE))
				clear = FALSE
				break
		if(clear)
			to_chat(user, span_notice("Площадка выдачи [tile.x], [tile.y]."))
			return cy_dispatch_owned_car(user, tile, slots, index)
	balloon_alert(user, "нет свободной дороги")
	return FALSE

/obj/vehicle/sealed/car/cyberpunk/proc/cy_trade_value(subscribed)
	var/list/models = cp13_dealer_catalog()
	if(!(type in models) || !max_integrity || !atom_integrity || !get_vehicle_part("hull") || !get_vehicle_part("engine") || !get_vehicle_part("drivetrain"))
		return 0
	return FLOOR(models[type] * clamp(atom_integrity / max_integrity, 0, 1) * (subscribed ? 0.75 : 0.5), 1)

/obj/vehicle/sealed/car/cyberpunk/proc/cy_available_exchange(mob/living/user, mob/living/vendor)
	if(registered_owner != cyberpunk_vehicle_owner_key(user) || !registered_owner || !isturf(loc) || z != vendor.z || get_dist(src, vendor) > 8 || !garage_is_grounded() || anchored || cy_get_speed() >= 1 || occupant_amount() || towed_body || length(installed_mechanisms))
		return FALSE
	for(var/obj/item/storage/cyberpunk_property_compartment/trunk in contents)
		if(length(trunk.contents))
			return FALSE
	return TRUE

/// Transfer the selected running gear into the paid order. The chassis itself is surrendered.
/obj/vehicle/sealed/car/cyberpunk/proc/cy_trade_parts(new_model)
	var/list/result = list()
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == "hull" || (new_model == /obj/vehicle/sealed/car/cyberpunk/bike && part.category == "taximeter"))
			continue
		result += list(part.cyberpunk_to_persistent_record())
	return result

/obj/vehicle/sealed/car/cyberpunk/proc/cy_commit_exchange(mob/living/user, list/record)
	var/list/carried = record["starlight_parts"]
	for(var/datum/cyberpunk_vehicle_part/part as anything in vehicle_parts)
		if(part.category == "hull")
			continue
		var/transfer = FALSE
		for(var/list/component as anything in carried)
			if(component["category"] == part.category)
				transfer = TRUE
				break
		if(!transfer)
			user.put_in_hands(part.recover_vehicle_part(drop_location()))
	qdel(src)

/obj/vehicle/sealed/car/cyberpunk/proc/cy_restore_trade_parts(list/carried)
	for(var/list/component as anything in carried)
		var/datum/cyberpunk_vehicle_part/part = cyberpunk_vehicle_part_from_persistent_record(component)
		if(!part || part.category == "hull")
			qdel(part)
			continue
		var/datum/cyberpunk_vehicle_part/old_part = get_vehicle_part(part.category)
		if(old_part)
			vehicle_parts -= old_part
			qdel(old_part)
		vehicle_parts += part
	recalculate_vehicle_body()

/obj/machinery/vending/proc/cy_phase_restock()
	var/datum/cyberpunk_corporation/company = get_cyberpunk_vendor_service_corporation()
	return company?.id == CYBERPUNK_CORP_STARLIGHT && company.has_edict("starlight_portal") && is_operational

/// Teleport the same freight after it has actually been filled. Do not copy stock.
/obj/machinery/vending/proc/cy_phase_crate(obj/structure/closet/crate/freight, turf/landing, datum/data/vending_product/product, depot)
	freight.forceMove(landing)
	accept_cyberpunk_corporate_supply(product, freight, depot)
	update_static_data_for_all_viewers()
	visible_message(span_notice("Из портала Старлайт поступает [product.name]."))

/obj/machinery/cyberpunk_mine_store/proc/cy_phase_mine_cargo(datum/recipient, turf/destination)
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	if(!company?.has_edict("starlight_portal"))
		return FALSE
	var/datum/cyberpunk_business/business = recipient
	var/list/vendors = list()
	if(istype(business))
		for(var/turf/tile as anything in business.get_business_turfs())
			for(var/obj/machinery/vending/vendor in tile)
				if(vendor.cyberpunk_business_id == business.id && vendor.cy_phase_restock())
					vendors += vendor
	else if(recipient == company)
		for(var/key in company.vendor_registry)
			var/datum/weakref/referral = company.vendor_registry[key]
			var/obj/machinery/vending/vendor = referral?.resolve()
			if(vendor?.cy_phase_restock() && vendor.get_cyberpunk_supply_corporation() == company)
				vendors += vendor
	if(!length(vendors))
		return FALSE
	var/transferred = 0
	// A business credits the real lot to its warehouse first, including its quality.
	if(istype(business))
		for(var/obj/item/product in contents.Copy())
			if(ready_to_ship(product))
				transferred += business.store_physical_item(product, destination)
		if(transferred)
			for(var/obj/machinery/vending/vendor as anything in vendors)
				vendor.cyberpunk_business_restock_from_warehouse()
			business.add_history("Портал Старлайт принял с шахты [transferred] ед. груза.")
	else
		for(var/obj/item/product in contents.Copy())
			if(!ready_to_ship(product))
				continue
			for(var/obj/machinery/vending/vendor as anything in vendors)
				var/datum/data/vending_product/record = vendor.find_cyberpunk_assortment_product(product.type)
				if(!record || record.amount >= vendor.get_cyberpunk_supply_capacity(record))
					continue
				var/list/lot = cyberpunk_persistent_capture_movable(product, get_turf(src), get_turf(src), null)
				if(!lot)
					continue
				lot["vending_bundle"] = TRUE
				LAZYADD(record.cyberpunk_warehouse_items, list(lot))
				record.amount++
				record.cyberpunk_sale_available = TRUE
				vendor.update_static_data_for_all_viewers()
				qdel(product)
				transferred++
				break
	return transferred > 0

/obj/machinery/vending/proc/cy_market_import_price(datum/data/vending_product/product, mob/living/customer)
	if(!can_order_cyberpunk_starlight_stock(customer) || QDELETED(product) || !(product in product_records) || product.amount > 0 || !is_operational || !customer.can_perform_action(src, FORBID_TELEKINESIS_REACH) || is_area_virtual(get_area(src)))
		return 0
	if(product.cyberpunk_subscription_only && !get_cyberpunk_vendor_service_corporation()?.is_subscribed(customer))
		return 0
	var/obj/item/card/id/card = customer.get_idcard(TRUE)
	if(age_restrictions && product.age_restricted && (!card?.registered_age || card.registered_age < AGE_MINOR))
		return 0
	var/obj/item/model = product.product_path
	if(!ispath(model, /obj/item) || cyberpunk_external_trade_product(lowertext(initial(model.name)), customer) != model)
		return 0
	return cyberpunk_external_trade_product_price(model)

/datum/cyberpunk_starlight_shipment/proc/complete_market_order(obj/machinery/vending/vendor, datum/cyberpunk_corporation/company, turf/dropoff)
	var/datum/data/vending_product/product = ordered_product_ref?.resolve()
	if(!vendor || !product || !(product in vendor.product_records) || vendor.get_cyberpunk_vendor_service_corporation() != company)
		finish(FALSE)
		return
	var/obj/item/model = product.product_path
	if(!ispath(model, /obj/item) || !cp13_market_can_supply(model) || cyberpunk_business_import_catalog()[lowertext(initial(model.name))] != model)
		finish(FALSE)
		return
	var/obj/item/item = new model(null)
	if(QDELETED(item) || !cp13_market_package_allowed(item) || !item.forceMove(dropoff))
		qdel(item)
		finish(FALSE)
		return
	// The supplier is external. Release escrow only after a real item lands.
	cargo_ref = WEAKREF(item)
	destination = dropoff
	reserved_payment = 0
	payer_ref = null
	ordered_product_ref = null
	finish(TRUE)

/// The network indexes physical, destructible pads. Deleting a pad invalidates open dialogs.
/datum/cyberpunk_corporation
	var/list/cy_sup_beacons = list()

/obj/structure/cy_sup_beacon
	name = "фазовый маяк С.У.П."
	desc = "Приёмник Старлайта. Оставьте пол над маяком свободным для прибытия пассажиров."
	icon = 'icons/obj/machines/beacon.dmi'
	icon_state = "beacon"
	anchored = TRUE
	density = FALSE
	max_integrity = 100
	var/datum/weakref/cy_sup_owner
	var/beacon_title

/obj/structure/cy_sup_beacon/Destroy()
	var/datum/cyberpunk_corporation/company = cy_sup_owner?.resolve()
	if(company?.cy_sup_beacons[beacon_title] == src)
		company.cy_sup_beacons -= beacon_title
	cy_sup_owner = null
	return ..()

/datum/cyberpunk_corporation/proc/cy_sup_floor(turf/tile)
	if(!isfloorturf(tile) || !is_station_level(tile.z) || !is_cyberspace_source_z_level(tile.z) || tile.is_transition_turf() || HAS_TRAIT(tile, TRAIT_NO_TELEPORT))
		return FALSE
	var/area/zone = get_area(tile)
	return zone && !is_area_virtual(zone) && !(zone.area_flags & NOTELEPORT)

/datum/cyberpunk_corporation/proc/cy_sup_place(turf/tile, label, mob/living/installer)
	if(id != CYBERPUNK_CORP_STARLIGHT || !label || !cy_sup_floor(tile) || tile.is_blocked_turf(ignore_atoms = list(installer)) || (locate(/obj/structure/cy_sup_beacon) in tile))
		return FALSE
	for(var/title in cy_sup_beacons)
		if(lowertext(title) == lowertext(label))
			return FALSE
	var/obj/structure/cy_sup_beacon/receiver = new(tile)
	receiver.beacon_title = label
	receiver.name = "маяк С.У.П. · [label]"
	receiver.cy_sup_owner = WEAKREF(src)
	cy_sup_beacons[label] = receiver
	return TRUE

/// Use the same placement rules before accepting materials and at launch.
/datum/cyberpunk_corporation/proc/cy_sup_site(atom/terminal)
	if(!get_turf(terminal))
		return
	for(var/turf/tile as anything in spiral_range_turfs(2, terminal, orange = TRUE))
		if(get_area(tile) == get_area(terminal) && cy_sup_floor(tile) && !tile.is_blocked_turf() && !(locate(/obj/structure/cy_sup_beacon) in tile))
			return tile

/datum/cyberpunk_corporation/proc/cy_sup_launch(atom/terminal)
	var/turf/site = cy_sup_site(terminal)
	return site && cy_sup_place(site, "Старлайт · центральная станция")

/datum/cyberpunk_corporation/proc/cy_sup_builder(mob/living/user, turf/site)
	return id == CYBERPUNK_CORP_STARLIGHT && cy_project_active && !QDELETED(user) && user.loc == site && user.stat == CONSCIOUS && !user.incapacitated && !user.buckled && has_employee_access(user, CYBERPUNK_CORP_ALL_ACCESS) && cy_sup_floor(site)

/datum/cyberpunk_corporation/proc/cy_sup_install(mob/living/user)
	var/turf/site = get_turf(user)
	if(!cy_sup_builder(user, site))
		return FALSE
	var/obj/structure/cy_sup_beacon/existing = locate() in site
	if(existing)
		if(tgui_alert(user, "Снять [existing]?", "С.У.П.", list("Снять", "Отмена")) != "Снять")
			return FALSE
		if(!cy_sup_builder(user, site) || QDELETED(existing) || existing.loc != site || existing.cy_sup_owner?.resolve() != src)
			return FALSE
		qdel(existing)
		return TRUE
	var/label = trim(tgui_input_text(user, "Название пункта назначения. Маяк появится под вами и будет доступен всем подписчикам.", "С.У.П.", max_length = 36) || "")
	if(!label || !cy_sup_builder(user, site))
		return FALSE
	if(!do_after(user, 5 SECONDS, target = site) || !cy_sup_builder(user, site))
		return FALSE
	if(!cy_sup_place(site, label, user))
		user.balloon_alert(user, "место или название занято")
		return FALSE
	to_chat(user, span_notice("С.У.П. · Установлен маяк «[label]». Для демонтажа повторите действие, стоя на маяке."))
	return TRUE

/datum/cyberpunk_corporation/proc/cy_sup_ready(mob/living/user)
	if(id != CYBERPUNK_CORP_STARLIGHT || QDELETED(user) || !cy_project_client(user) || !isturf(user.loc) || !cy_sup_floor(user.loc))
		return FALSE
	if(user.buckled || user.has_buckled_mobs() || user.pulling || user.pulledby || HAS_TRAIT(user, TRAIT_RESTRAINED) || !find_functional_ntnet_relay())
		return FALSE
	return TRUE

/datum/cyberpunk_corporation/proc/cy_sup_clear(mob/living/user, obj/structure/cy_sup_beacon/receiver)
	if(QDELETED(receiver) || !receiver.anchored || cy_sup_beacons[receiver.beacon_title] != receiver || !isturf(receiver.loc))
		return FALSE
	var/turf/target = receiver.loc
	return cy_sup_floor(target) && !target.is_blocked_turf() && !(locate(/mob/living) in target) && check_teleport_valid(user, target, TELEPORT_CHANNEL_QUANTUM)

/datum/cyberpunk_corporation/proc/cy_sup_transfer(mob/living/user, obj/structure/cy_sup_beacon/receiver, turf/origin, turf/target)
	if(!cy_sup_ready(user) || user.loc != origin || !cy_sup_clear(user, receiver) || receiver.loc != target)
		return FALSE
	// A single move preserves the original body, implants, belongings and mind together.
	for(var/obj/item/item as anything in user.get_all_contents_type(/obj/item))
		if(item.item_flags & BLUESPACE_INTERFERENCE)
			user.balloon_alert(user, "пространственные помехи")
			return FALSE
	if(!do_teleport(user, target, channel = TELEPORT_CHANNEL_QUANTUM))
		return FALSE
	to_chat(user, span_notice("С.У.П. · Перенос завершён. [receiver.beacon_title]."))
	return TRUE

/datum/cyberpunk_corporation/proc/cy_sup_service(mob/living/user)
	if(!cy_sup_ready(user))
		to_chat(user, span_warning("С.У.П. · Требуется подписка и сеть. Встаньте на пол, освободитесь от захватов и прекратите тащить груз."))
		return FALSE
	var/list/options = list()
	for(var/title in cy_sup_beacons)
		var/obj/structure/cy_sup_beacon/receiver = cy_sup_beacons[title]
		if(cy_sup_clear(user, receiver))
			options["[title] · [get_area(receiver)]"] = receiver
	if(!length(options))
		user.balloon_alert(user, "нет свободных маяков")
		return FALSE
	var/turf/origin = user.loc
	var/choice = tgui_input_list(user, "Перенос займёт 5 секунд. Не двигайтесь.", "С.У.П. · Пункт назначения", options)
	var/obj/structure/cy_sup_beacon/selected = options[choice]
	if(!choice || !cy_sup_ready(user) || user.loc != origin || !cy_sup_clear(user, selected))
		return FALSE
	var/turf/target = selected.loc
	user.visible_message(span_notice("[user] начинает мерцать."), span_notice("С.У.П. · Идёт оцифровка. Движение прервёт перенос."))
	if(!do_after(user, 5 SECONDS, target = user))
		return FALSE
	if(!cy_sup_transfer(user, selected, origin, target))
		to_chat(user, span_warning("С.У.П. · Перенос отменён. Проверьте сеть и пункт назначения."))
		return FALSE
	return TRUE

#ifdef UNIT_TESTS
/datum/unit_test/cy_starlight_edict_services/Run()
	var/datum/cyberpunk_corporation/company = allocate(/datum/cyberpunk_corporation, CYBERPUNK_CORP_STARLIGHT)
	company.setup_reorganized_profile()
	company.level = 3
	var/mob/living/carbon/human/consistent/customer = allocate(__IMPLIED_TYPE__)
	customer.real_name = "Покупатель Старлайта"
	var/obj/machinery/vending/cyberpunk_corporate/starlight/vendor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	if(!company.choose_edict("starlight_lift"))
		Fail("Free lift directive could not be activated.")
	vendor.cy_sync_workshop_stock(company)
	var/size_after_activation = length(vendor.product_records)
	vendor.cy_sync_workshop_stock(company)
	var/datum/data/vending_product/wanted = vendor.find_cyberpunk_assortment_product(/obj/item/cyberpunk_vehicle_part/engine)
	if(!wanted || wanted.amount || !vendor.cyberpunk_supply_targets[wanted] || length(vendor.product_records) != size_after_activation)
		Fail("Lift should request engine delivery exactly once without conjuring car parts.")
	var/datum/cyberpunk_starlight_shipment/order = company.register_starlight_tracking(customer, null, "Резерв")
	if(!order?.owner_key)
		Fail("A customer with a Cyrillic name could not order a shipment.")
	company.clear_starlight_tracking(customer, REF(order))
	if(company.cy_starlight_delay(customer) != 3 MINUTES || company.cy_storage_limit(customer) != 10)
		Fail("Standard delivery and locker limits changed.")
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	company.subscribers[key] = TRUE
	if(company.cy_starlight_delay(customer) != 1 MINUTES || company.cy_storage_limit(customer) != 15 || vendor.external_import_delay(company, customer) != 1 MINUTES)
		Fail("Starlight subscription did not accelerate imports and expand the store.")
	var/obj/vehicle/sealed/car/cyberpunk/coupe/car = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	car.atom_integrity = car.max_integrity / 2
	if(car.cy_trade_value(FALSE) != 4500 || car.cy_trade_value(TRUE) != 6750)
		Fail("Trade-in did not use remaining vehicle integrity.")
	var/list/carried = car.cy_trade_parts(/obj/vehicle/sealed/car/cyberpunk/standard_car)
	var/obj/vehicle/sealed/car/cyberpunk/standard_car/replacement = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	replacement.cy_restore_trade_parts(carried)
	var/datum/cyberpunk_vehicle_part/engine = replacement.get_vehicle_part("engine")
	var/datum/cyberpunk_vehicle_part/original = car.get_vehicle_part("engine")
	if(engine?.source_item_type != original?.source_item_type || length(replacement.vehicle_parts) != 3)
		Fail("Trade-in should transfer the engine, keeping only one engine in the new car.")
	var/obj/effect/cy_starlight_store/locker = allocate(__IMPLIED_TYPE__)
	var/obj/item/crowbar/tool = allocate(__IMPLIED_TYPE__, locker)
	if(!locker.take_order(tool, customer, run_loc_floor_top_right, 3 MINUTES) || locker.take_order(tool, customer, run_loc_floor_top_right, 3 MINUTES))
		Fail("Duplicate shipment accepted for the same object.")
	locker.deliver(WEAKREF(tool), WEAKREF(customer), null, REF(tool))
	if(tool.loc != locker || length(locker.in_transit))
		Fail("Failed shipment lost the item or retained the reservation.")
	var/obj/machinery/power/cyberpunk_generator/gasoline/generator = allocate(__IMPLIED_TYPE__)
	generator.fuel_units = generator.max_fuel_units - 5
	if(generator.cy_receive_resources(35) != 5 || generator.fuel_units != generator.max_fuel_units || generator.cy_receive_resources(30))
		Fail("Distributor failed to conserve paid fuel.")
#endif
