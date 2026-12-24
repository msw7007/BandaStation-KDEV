// Physical warehouse shipments are credited only when the original crate reaches its unload point.
/datum/cyberpunk_business_delivery
	var/id = 0
	var/business_id = 0
	var/item_label = "goods"
	var/required_type
	var/amount = 1
	var/list/stock_packet
	var/source_label = "external supplier"
	var/source_business_id = 0
	var/destination_label = "business warehouse"
	var/cost = 0
	var/financed = 0
	var/status = "enroute"
	var/created_at = 0
	var/arrival_time = 0
	var/ai_courier_status = "not requested"
	var/datum/weakref/crate_ref
	var/datum/weakref/courier_ref
	var/turf/loading_point
	var/datum/weakref/destination_ref
	var/datum/weakref/vending_product_ref

/obj/effect/cyberpunk_business_delivery_marker
	name = "АВИ грузовой службы"
	desc = "Грузовой АВИ выполняет манёвр на площадке."
	icon = 'icons/obj/exploration.dmi'
	icon_state = "drone"
	layer = ABOVE_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE

/obj/effect/cyberpunk_business_delivery_marker/Initialize(mapload, arriving = FALSE)
	. = ..()
	if(arriving)
		pixel_y = 64
		alpha = 30
	animate(src, pixel_y = arriving ? 0 : 64, alpha = arriving ? 255 : 0, time = 1.5 SECONDS)
	QDEL_IN(src, 2 SECONDS)

/datum/cyberpunk_business_delivery/proc/begin_warehouse_delivery(atom/source, atom/destination, turf/vending_landing)
	var/turf/loading_turf = get_turf(source)
	var/obj/item/cyberpunk_business_delivery_crate/crate = new(loading_turf)
	crate.delivery_id = id
	crate.name = "грузовой ящик #[id]"
	crate.desc = "Опломбированный груз. Содержимое: [amount] × [item_label]. Получатель: [destination_label]."
	crate_ref = WEAKREF(crate)
	destination_ref = WEAKREF(destination)
	arrival_time = world.time + 5 MINUTES
	if(vending_landing && istype(destination, /obj/machinery/vending))
		var/obj/machinery/vending/vendor = destination
		if(vendor.cy_phase_restock())
			crate.forceMove(vending_landing)
			if(complete_delivery(crate))
				ai_courier_status = "доставлено через портал"
				return
			crate.forceMove(loading_turf)
	addtimer(CALLBACK(src, PROC_REF(expire_warehouse_delivery)), 5 MINUTES)
	var/obj/vehicle/ridden/cyberpunk/avi/warehouse/courier
	if(vending_landing)
		courier = new /obj/vehicle/ridden/cyberpunk/avi/warehouse/vending(loading_turf)
	else
		courier = new(loading_turf)
	loading_point = loading_turf
	courier_ref = WEAKREF(courier)
	courier.business_delivery_ref = WEAKREF(src)
	if(!courier.start_cyberpunk_avi_delivery(source, vending_landing || destination, list(crate)))
		qdel(courier)
		return
	ai_courier_status = vending_landing ? "дрон везёт запас" : "АВИ принимает груз"

/obj/vehicle/ridden/cyberpunk/avi/warehouse
	parent_type = /obj/vehicle/ridden/cyberpunk/avi/automated
	name = "грузовой АВИ"
	var/datum/weakref/business_delivery_ref
	var/air_arrival_at
	var/air_departure_at

/// Enclosed premises can have no walkable path between two pads. After a
/// failed local route, use the same timed air service as the external market.
/// Keep the original courier and sealed crate until the receiving pad clears.
/obj/vehicle/ridden/cyberpunk/avi/warehouse/cyberpunk_avi_path_ready(generation, list/path)
	var/failed_leg = avi_route_pending && generation == avi_route_generation && !length(path) && !avi_route_edge
	. = ..()
	if(!failed_leg || QDELETED(src) || avi_state != "dropoff" || avi_route_cruise || avi_dropoff_turf?.z != z)
		return
	var/datum/cyberpunk_business_delivery/delivery = business_delivery_ref?.resolve()
	if(!delivery || delivery.vending_product_ref || delivery.status != "enroute")
		return
	air_departure_at = world.time + 2 SECONDS
	air_arrival_at = world.time + max(10 SECONDS, get_dist(src, avi_dropoff_turf) * 0.5 SECONDS)
	delivery.ai_courier_status = "АВИ следует к маяку по воздушному коридору"
	animate(src, pixel_z = 64, alpha = 0, time = 2 SECONDS)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/advance_avi_route(turf/target)
	if(!air_arrival_at)
		return ..()
	var/datum/cyberpunk_business_delivery/delivery = business_delivery_ref?.resolve()
	var/obj/item/cyberpunk_business_delivery_crate/crate = delivery?.crate_ref?.resolve()
	if(delivery?.status != "enroute" || crate?.loc != src)
		qdel(src)
		return TRUE
	if(air_departure_at && world.time >= air_departure_at)
		air_departure_at = null
		moveToNullspace()
	if(world.time < air_arrival_at)
		return TRUE
	if(!cyberpunk_avi_can_occupy(target) || get_turf(delivery.destination_ref?.resolve()) != target)
		delivery.ai_courier_status = "АВИ ожидает освобождения площадки"
		return TRUE
	if(!forceMove(target))
		return TRUE
	air_arrival_at = null
	animate(src, pixel_z = 12, alpha = initial(alpha), time = 1 SECONDS)
	return TRUE

/obj/vehicle/ridden/cyberpunk/avi/warehouse/restock_drone
	animate_movement = SLIDE_STEPS
	freight_step_delay = 1 SECONDS
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/vehicles/delivery_drone.dmi'
	icon_state = "restock_drone_loaded"
	avi_loaded_icon_state = "restock_drone_loaded"

/obj/vehicle/ridden/cyberpunk/avi/warehouse/vending
	parent_type = /obj/vehicle/ridden/cyberpunk/avi/warehouse/restock_drone
	name = "дрон пополнения автоматов"

/// The indoor courier can sidestep a person blocking the direct line. Validate
/// both legs with the normal flight and movement checks, then fall back to JPS.
/obj/vehicle/ridden/cyberpunk/avi/warehouse/vending/cyberpunk_avi_direct_path(turf/origin, turf/goal, available_ms)
	var/started = TICK_USAGE_REAL
	. = ..()
	if(length(.) || !goal || origin == goal || origin.z != goal.z)
		return
	var/direction = get_dir(origin, goal)
	for(var/side in list(turn(direction, 90), turn(direction, -90)))
		var/turf/detour = get_step(origin, side)
		if(!detour || get_area(detour) != get_area(origin) || !cyberpunk_avi_can_occupy(detour))
			continue
		var/list/first_step = ..(origin, detour, available_ms - TICK_USAGE_TO_MS(started))
		if(!length(first_step))
			continue
		var/list/route = ..(detour, goal, available_ms - TICK_USAGE_TO_MS(started))
		if(length(route) && route[length(route)] == goal)
			return first_step + route

/obj/vehicle/ridden/cyberpunk/avi/warehouse/vending/cyberpunk_avi_find_exit_turf(turf/origin)
	return null

/obj/vehicle/ridden/cyberpunk/avi/warehouse/attack_hand(mob/living/user, list/modifiers)
	balloon_alert(user, "грузовой автопилот")
	return TRUE

/obj/vehicle/ridden/cyberpunk/avi/warehouse/cyberpunk_resolves_impact()
	return !avi_state || !!get_primary_driver()

/obj/vehicle/ridden/cyberpunk/avi/warehouse/wrench_act_secondary(mob/living/user, obj/item/tool)
	balloon_alert(user, "сервисная панель заперта")
	return ITEM_INTERACT_BLOCKING

/obj/vehicle/ridden/cyberpunk/avi/warehouse/screwdriver_act(mob/living/user, obj/item/tool)
	balloon_alert(user, "сервисная панель заперта")
	return ITEM_INTERACT_BLOCKING

/obj/vehicle/ridden/cyberpunk/avi/warehouse/cyberpunk_avi_load_cargo()
	. = ..()
	var/datum/cyberpunk_business_delivery/delivery = business_delivery_ref?.resolve()
	if(delivery && !delivery.vending_product_ref && length(avi_cargo))
		delivery.ai_courier_status = "АВИ везёт груз"
	if(!avi_loaded_icon_state && length(avi_cargo))
		animate(src, pixel_z = 12, time = 0.6 SECONDS)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/cyberpunk_avi_unload_cargo()
	var/datum/cyberpunk_business_delivery/delivery = business_delivery_ref?.resolve()
	var/obj/item/cyberpunk_business_delivery_crate/crate = delivery?.crate_ref?.resolve()
	var/arrived_with_crate = crate?.loc == src
	. = ..()
	if(.)
		if(!avi_loaded_icon_state)
			animate(src, pixel_z = 0, time = 0.6 SECONDS)
		if(arrived_with_crate)
			delivery.complete_delivery(crate)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/Destroy(force)
	var/datum/cyberpunk_business_delivery/delivery = business_delivery_ref?.resolve()
	delivery?.fail_delivery("АВИ потерян или прервал маршрут")
	business_delivery_ref = null
	return ..()

/// Only the snapshot gets this stock back. The in-world crate stays intact.
/datum/cyberpunk_business_delivery/proc/restore_reserved_stock(list/stock, list/types, list/lots)
	if(status != "enroute" || !stock_packet)
		return
	// A refill can combine physical lots and catalog stock with different labels.
	var/list/reservations = stock_packet["reservations"] || list()
	if(!length(reservations))
		reservations[item_label] = stock_packet
	for(var/source_label in reservations)
		var/list/packet = reservations[source_label]
		var/label = source_label
		for(var/key in stock)
			if(lowertext(key) == lowertext(source_label))
				label = key
				break
		stock[label] = (stock[label] || 0) + packet["amount"]
		if(packet["legacy_type"])
			types[label] = packet["legacy_type"]
		if(length(packet["items"]))
			lots[label] = (lots[label] || list()) + packet["items"]

/// A lost or opened in-world shipment is still a sale. Only an unfinished
/// shipment at a save boundary is unwound for both firms.
/datum/cyberpunk_business_delivery/proc/settle_supplier()
	if(!source_business_id || source_business_id == business_id)
		return
	var/datum/cyberpunk_business/supplier = SScyberpunk_property.get_cyberpunk_business(source_business_id)
	if(!supplier || !(src in supplier.pending_exports))
		return
	supplier.pending_exports -= src
	supplier.record_income(cost, "Поставка #[id] — [amount] × [item_label]")

/datum/cyberpunk_business_delivery/proc/expire_warehouse_delivery()
	if(status != "enroute")
		return
	var/obj/item/cyberpunk_business_delivery_crate/crate = crate_ref?.resolve()
	var/obj/vehicle/ridden/cyberpunk/avi/warehouse/courier = courier_ref?.resolve()
	var/datum/cyberpunk_business/supplier = SScyberpunk_property.get_cyberpunk_business(source_business_id)
	// Only return goods still in our custody. A stolen crate remains loot.
	if(crate && crate.delivery_id == id && stock_packet && supplier && (crate.loc == loading_point || (courier && crate.loc == courier)))
		restore_reserved_stock(supplier.warehouse_stock, supplier.warehouse_item_types, supplier.warehouse_items)
		supplier.pending_exports -= src
		crate.delivery_id = 0
		stock_packet = null
		qdel(crate)
		cancel_undelivered_order()
		return
	fail_delivery("груз не прибыл на склад вовремя")

/datum/cyberpunk_business_delivery/proc/cancel_undelivered_order()
	if(status != "enroute")
		return
	status = "failed"
	ai_courier_status = "Рейс отменён. Заказ возвращён поставщику."
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(business_id)
	var/datum/bank_account/account = business?.get_account()
	if(account && cost)
		var/cancelled_debt = min(account.account_debt, financed)
		account.account_debt -= cancelled_debt
		if(cost > cancelled_debt)
			account.adjust_money(cost - cancelled_debt, "Возврат за поставку №[id]")
		business.add_history("Поставка №[id] отменена. Списание аннулировано.")

/datum/cyberpunk_business_delivery/proc/fail_delivery(reason)
	if(status != "enroute")
		return
	status = "failed"
	settle_supplier()
	ai_courier_status = reason
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(business_id)
	business?.add_history("Поставка #[id] сорвана: [reason]. Оплата не возвращена.")

/datum/cyberpunk_business_delivery/proc/complete_delivery(obj/item/cyberpunk_business_delivery_crate/crate)
	if(status != "enroute")
		return FALSE
	if(source_business_id && world.time >= arrival_time)
		expire_warehouse_delivery()
		return FALSE
	if(!source_business_id && world.time < arrival_time)
		return FALSE
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(business_id)
	if(!business)
		return FALSE
	var/atom/arrival_point = business.get_unload_zone()
	if(vending_product_ref)
		arrival_point = destination_ref?.resolve()
	if(!arrival_point || !business.warehouse_enabled || !business.validate_unload_zone())
		if(!source_business_id)
			cancel_undelivered_order()
		return FALSE
	if(source_business_id)
		if(QDELETED(crate) || crate != crate_ref?.resolve() || !stock_packet)
			return FALSE
		if(arrival_point != destination_ref?.resolve() || !get_turf(arrival_point) || !in_range(arrival_point, crate))
			return FALSE
		if(get_area(crate) != business.get_business_area() || get_area(arrival_point) != business.get_business_area())
			return FALSE
	if(vending_product_ref)
		var/obj/machinery/vending/vendor = arrival_point
		var/datum/data/vending_product/product = vending_product_ref.resolve()
		if(!vendor?.receive_cyberpunk_business_refill(business, product, stock_packet))
			return FALSE
	else if(!business.receive_stock(item_label, stock_packet))
		return FALSE
	stock_packet = null
	if(crate)
		crate.delivery_id = 0
	status = "completed"
	settle_supplier()
	business.add_history("Поставка #[id] принята: [amount] × [item_label].")
	var/atom/movable/arrival_speaker = arrival_point
	if(istype(arrival_speaker))
		arrival_speaker.say("Поставка #[id] прибыла. [amount] × [item_label].")
	var/turf/landing_turf = get_turf(arrival_point)
	if(landing_turf && !source_business_id)
		new /obj/effect/cyberpunk_business_delivery_marker(landing_turf, TRUE)
	if(crate)
		qdel(crate)
	ai_courier_status = "доставлено"
	return TRUE

/datum/cyberpunk_business_delivery/proc/spill_cargo(turf/location)
	if(!location || !stock_packet)
		return
	var/list/packet = stock_packet
	stock_packet = null
	var/legacy_units = packet["amount"]
	for(var/list/entry as anything in packet["items"])
		legacy_units -= entry["stack_amount"] || 1
		cyberpunk_persistent_restore_movable(entry, location, null, location, null)
	var/item_type = text2path(packet["legacy_type"])
	if(legacy_units > 0 && ispath(item_type, /obj/item))
		if(cyberpunk_reorganized_corporations() && !cp13_market_can_supply(item_type))
			return
		if(ispath(item_type, /obj/item/stack))
			new item_type(location, legacy_units, FALSE)
		else
			for(var/i in 1 to legacy_units)
				if(cyberpunk_reorganized_corporations())
					var/obj/item/product = cp13_prepare_market_item(item_type)
					product?.forceMove(location)
				else
					new item_type(location)

/datum/cyberpunk_business_delivery/proc/to_ui_data()
	return list(
		"id" = id,
		"item" = item_label,
		"amount" = amount,
		"source" = source_label,
		"destination" = destination_label,
		"cost" = cost,
		"status" = status,
		"aiCourierStatus" = ai_courier_status,
		"eta" = status == "enroute" && arrival_time > world.time ? DisplayTimeText(arrival_time - world.time) : "—",
	)

/obj/item/cyberpunk_business_delivery_crate
	name = "грузовой ящик"
	desc = "Опломбированный складской груз."
	icon = 'icons/obj/storage/crates.dmi'
	icon_state = "crate"
	w_class = WEIGHT_CLASS_BULKY
	uses_integrity = TRUE
	max_integrity = 80
	var/delivery_id = 0

/obj/item/cyberpunk_business_delivery_crate/proc/get_delivery()
	return delivery_id ? SScyberpunk_property?.cyberpunk_business_deliveries?["[delivery_id]"] : null

/obj/item/cyberpunk_business_delivery_crate/attack_self(mob/user, modifiers)
	var/datum/cyberpunk_business_delivery/delivery = get_delivery()
	if(!delivery)
		return
	balloon_alert(user, "вскрываю пломбу…")
	if(!do_after(user, 3 SECONDS, target = src) || QDELETED(src) || !user.is_holding(src))
		return
	delivery.fail_delivery("пломба вскрыта")
	delivery.spill_cargo(get_turf(src))
	delivery_id = 0
	qdel(src)
	return TRUE

/obj/item/cyberpunk_business_delivery_crate/Destroy()
	var/datum/cyberpunk_business_delivery/delivery = get_delivery()
	if(delivery)
		delivery.fail_delivery("ящик повреждён или уничтожен")
		delivery.spill_cargo(get_turf(src))
	return ..()

/obj/item/cyberpunk_business_delivery_crate/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/datum/cyberpunk_business_delivery/delivery = get_delivery()
	if(!delivery || delivery.destination_ref?.resolve() != interacting_with)
		return NONE
	if(!delivery.complete_delivery(src))
		balloon_alert(user, "поставка не принята")
		return ITEM_INTERACT_BLOCKING
	return ITEM_INTERACT_SUCCESS
