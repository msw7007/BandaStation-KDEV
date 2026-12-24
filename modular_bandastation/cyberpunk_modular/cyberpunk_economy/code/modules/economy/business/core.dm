//CYBERPUNK BUSINESS - business datum and warehouse logic.
/obj/structure/cyberpunk_business_unload_zone
	name = "грузовая площадка"
	desc = "Маяк для разгрузки курьерских дронов и грузовых АВИ."
	icon = 'icons/obj/structures.dmi'
	icon_state = "rack"
	anchored = TRUE
	density = FALSE
	var/business_id = 0
	var/business_name

/obj/structure/cyberpunk_business_unload_zone/proc/bind_business(datum/cyberpunk_business/business)
	if(!business)
		return FALSE
	business_id = business.id
	business_name = business.name
	name = "грузовая площадка «[business.name]»"
	business.warehouse_unload_zone_ref = REF(src)
	return TRUE

/obj/structure/cyberpunk_business_unload_zone/examine(mob/user)
	. = ..()
	. += span_notice((business_id ? "Грузы принимает склад «[business_name]». Чтобы перенести площадку, нажми на маяк пустой рукой." : "Маяк свободен. При открытии предприятия он подключится к складу."))

/obj/structure/cyberpunk_business_unload_zone/attack_hand(mob/living/user, list/modifiers)
	if(..())
		return TRUE
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(business_id)
	if(!business || !business.fold_beacon(user, src))
		return TRUE
	to_chat(user, span_notice("Маяк сложен. Разверни его на свободном полу или верни в терминал предприятия."))
	return TRUE

/obj/structure/cyberpunk_business_unload_zone/Destroy()
	var/datum/cyberpunk_business/business = business_id ? SScyberpunk_property?.get_cyberpunk_business(business_id) : null
	if(business && business.warehouse_unload_zone_ref == REF(src))
		business.warehouse_unload_zone_ref = null
		business.warehouse_valid = FALSE
		business.warehouse_validation = "Грузовая площадка свёрнута"
	return ..()

/// The portable beacon is issued against the business, never against a badge or a player.
/obj/item/cyberpunk_business_beacon
	name = "складной грузовой маяк"
	desc = "Активируй в руке в центре свободного участка 3×3 или укажи центр на полу. Для возврата приложи к терминалу предприятия."
	icon = 'icons/obj/devices/tracker.dmi'
	icon_state = "beacon"
	inhand_icon_state = "beacon"
	lefthand_file = 'icons/mob/inhands/items/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items/devices_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	var/datum/weakref/business_ref

/obj/item/cyberpunk_business_beacon/attack_self(mob/living/user)
	var/datum/cyberpunk_business/business = business_ref?.resolve()
	if(business && isturf(user.loc))
		business.deploy_beacon(user, src, user.loc)

/obj/item/cyberpunk_business_beacon/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/datum/cyberpunk_business/business = business_ref?.resolve()
	if(!business)
		return ITEM_INTERACT_BLOCKING
	if(istype(interacting_with, /obj/machinery/computer/business_terminal))
		if(!business.return_beacon(user, src, interacting_with))
			to_chat(user, span_warning("Этот маяк принимает только свой терминал. Нужен доступ к складу."))
			return ITEM_INTERACT_BLOCKING
		return ITEM_INTERACT_SUCCESS
	if(isturf(interacting_with))
		return business.deploy_beacon(user, src, interacting_with) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING
	return NONE

/datum/cyberpunk_business
	var/id = 0
	var/name = "Business"
	var/direction = "general trade"
	var/legal = TRUE
	var/registered_to = "city"
	var/size_class = "small"
	var/owner_ckey
	var/owner_slot
	var/owner_name
	var/owner_character_key
	var/account_id
	var/access_id
	var/obj/machinery/computer/business_terminal/terminal
	var/business_area_type
	var/list/employees = list()
	/// The proprietor has no employee record. Keep their register preset alongside staff presets.
	var/list/owner_holopay = list()
	var/list/pending_employees = list()
	var/list/warehouse_stock = list()
	var/list/warehouse_item_types = list()
	/// Serialized physical lots, kept separately from legacy fungible stock.
	var/list/warehouse_items = list()
	var/list/warehouse_prices = list()
	var/list/warehouse_buyer_adjustments = list()
	var/warehouse_enabled = FALSE
	var/warehouse_auto_restock = FALSE
	var/warehouse_auto_buy = FALSE
	var/warehouse_surplus_percent = 0
	var/warehouse_markup_percent = 0
	var/warehouse_unload_zone_ref
	var/datum/weakref/portable_beacon
	var/list/inbound_freight
	var/list/warehouse_buy_links = list()
	var/list/warehouse_sell_links = list()
	var/last_auto_restock_at = 0
	var/premises_valid = FALSE
	var/premises_validation = "Проверка ещё не проводилась"
	var/warehouse_valid = FALSE
	var/warehouse_validation = "Проверка ещё не проводилась"
	var/tax_debt = 0
	var/tax_paid = 0
	var/auto_pay_taxes = FALSE
	/// Goods reserved by a buyer, credited only once the shipment is resolved.
	var/list/pending_exports = list()
	var/list/datum/cyberpunk_business_delivery/deliveries = list()
	var/list/saved_snapshot = list()
	/// Snapshot brought in from an earlier round, available for one restore.
	var/list/restore_snapshot
	var/saved_at = 0
	var/loaded_this_round = FALSE
	var/restoring = FALSE
	var/warehouse_trade_id
	var/last_payroll_at = 0
	var/list/history = list()

/datum/cyberpunk_business/proc/get_account()
	RETURN_TYPE(/datum/bank_account)
	return SSeconomy.get_bank_accounts()["[account_id]"]

/datum/cyberpunk_business/proc/find_employee_account(employee_key)
	RETURN_TYPE(/datum/bank_account)
	employee_key = SSeconomy.normalize_cyberpunk_contract_name(employee_key)
	if(!employee_key)
		return null
	for(var/account_id in SSeconomy.get_bank_accounts())
		var/datum/bank_account/account = SSeconomy.get_bank_accounts()[account_id]
		if(account && SSeconomy.normalize_cyberpunk_contract_name(account.account_holder) == employee_key)
			return account
	return null

/datum/cyberpunk_business/proc/user_key(mob/living/user)
	return SScyberpunk_property.get_cyberpunk_business_key(user, user?.get_bank_account())

/datum/cyberpunk_business/proc/add_history(message)
	LAZYADD(history, "[round_timestamp()] - [message]")

/datum/cyberpunk_business/proc/get_business_area()
	RETURN_TYPE(/area)
	var/area/current_area = terminal ? get_area(terminal) : null
	if(cyberpunk_is_business_area(current_area))
		return current_area
	if(!legal && current_area)
		return current_area
	if(business_area_type)
		var/area/stored_area = GLOB.areas_by_type[business_area_type]
		if(stored_area && (!legal || cyberpunk_is_business_area(stored_area)))
			return stored_area
	return null

/datum/cyberpunk_business/proc/get_business_turfs()
	var/area/business_area = get_business_area()
	if(!business_area)
		return list()
	return cyberpunk_area_turfs(business_area)

/datum/cyberpunk_business/proc/persistent_record_id()
	return "[owner_character_key]:[business_area_type]"

/datum/cyberpunk_business/proc/get_access_id()
	if(!access_id)
		access_id = cyberpunk_persistent_access_id("business", owner_character_key, business_area_type)
	return access_id

/datum/cyberpunk_business/proc/get_access_key()
	if(!SSid_access)
		return null
	return SSid_access.register_cyberpunk_crypto_access_key(get_access_id(), "[name] business access", name)

/datum/cyberpunk_business/proc/apply_generated_access(mob/living/owner)
	var/datum/cyberpunk_crypto_key/access_key = get_access_key()
	if(!access_key)
		return FALSE
	terminal?.add_cyberpunk_crypto_key(access_key)
	if(istype(get_business_area(), /area/cyberpunk/city/business/lot_12/property_test))
		var/datum/cyberpunk_crypto_key/entry_key = SSid_access.register_cyberpunk_crypto_access_key("[get_access_id()]:entry", "[name] · вход", name)
		for(var/turf/tile as anything in get_business_turfs())
			for(var/obj/machinery/door/door in tile.contents)
				// Older snapshots used the management credential on both the terminal and the doors.
				door.remove_cyberpunk_crypto_key(access_key)
				door.add_cyberpunk_crypto_key(entry_key)
				door.cyberpunk_requires_device_key = FALSE
		cyberpunk_grant_persistent_access(owner, entry_key)
	cyberpunk_grant_persistent_access(owner, access_key)
	add_history("Ключ предприятия обновлён.")
	return TRUE

/// Save a projection, never change the live order or credit the active account on manual save.
/datum/cyberpunk_business/proc/to_persistent_record(clear_bank_debt = FALSE)
	var/datum/bank_account/account = get_account()
	var/balance = account?.account_balance || 0
	var/debt = account?.account_debt || 0
	var/list/stock = warehouse_stock.Copy()
	var/list/types = warehouse_item_types.Copy()
	var/list/lots = warehouse_items.Copy()
	for(var/datum/cyberpunk_business_delivery/job as anything in deliveries)
		if(job.status != "enroute")
			continue
		if(job.source_business_id == id && job.vending_product_ref)
			job.restore_reserved_stock(stock, types, lots)
			continue
		// Cancel the unpaid portion first. The rest is a refund, not taxable income.
		var/cancelled_debt = min(debt, job.financed)
		debt -= cancelled_debt
		balance += job.cost - cancelled_debt
	for(var/datum/cyberpunk_business_delivery/job as anything in pending_exports)
		job.restore_reserved_stock(stock, types, lots)
	return list(
		"id" = persistent_record_id(),
		"name" = name,
		"owner_key" = owner_character_key,
		"area_type" = "[business_area_type]",
		"saved_at" = world.realtime,
		"snapshot" = saved_snapshot,
		"meta" = list(
			"direction" = direction,
			"legal" = legal,
			"registered_to" = registered_to,
			"account_balance" = balance,
			"account_debt" = clear_bank_debt ? 0 : debt,
			"auto_pay_taxes" = auto_pay_taxes,
			"holopay" = owner_holopay.Copy(),
			"tax_debt" = tax_debt,
			"tax_paid" = tax_paid,
			"access_id" = get_access_id(),
			"warehouse_trade_id" = warehouse_trade_id || persistent_record_id(),
			"warehouse_stock" = stock,
			"warehouse_item_types" = types,
			"warehouse_items" = lots,
			"warehouse_prices" = warehouse_prices.Copy(),
			"warehouse_buyer_adjustments" = warehouse_buyer_adjustments.Copy(),
			"warehouse_enabled" = warehouse_enabled,
			"warehouse_auto_restock" = warehouse_auto_restock,
			"warehouse_auto_buy" = warehouse_auto_buy,
			"warehouse_surplus_percent" = warehouse_surplus_percent,
			"warehouse_markup_percent" = warehouse_markup_percent,
			"warehouse_buy_links" = warehouse_buy_links.Copy(),
			"warehouse_sell_links" = warehouse_sell_links.Copy(),
			"employees" = employees.Copy(),
			"pending_employees" = pending_employees.Copy(),
		),
	)

/datum/cyberpunk_business/proc/hydrate_from_persistent(list/record)
	var/list/meta = record["meta"]
	name = record["name"] || name
	if(islist(meta))
		direction = meta["direction"] || direction
		warehouse_trade_id = meta["warehouse_trade_id"] || persistent_record_id()
		legal = !!meta["legal"]
		registered_to = meta["registered_to"] || registered_to
		access_id = meta["access_id"] || access_id
		tax_debt = max(0, round(meta["tax_debt"] || tax_debt))
		tax_paid = max(0, round(meta["tax_paid"] || tax_paid))
		auto_pay_taxes = !!meta["auto_pay_taxes"]
		var/list/saved_holopay = meta["holopay"]
		if(islist(saved_holopay))
			owner_holopay = saved_holopay.Copy()
		var/list/persistent_stock = meta["warehouse_stock"]
		if(islist(persistent_stock))
			warehouse_stock = persistent_stock.Copy()
		var/list/persistent_item_types = meta["warehouse_item_types"]
		if(islist(persistent_item_types))
			warehouse_item_types = persistent_item_types.Copy()
		var/list/persistent_items = meta["warehouse_items"]
		if(islist(persistent_items))
			warehouse_items = persistent_items.Copy()
		var/list/persistent_prices = meta["warehouse_prices"]
		if(islist(persistent_prices))
			warehouse_prices = persistent_prices.Copy()
		var/list/persistent_buyer_adjustments = meta["warehouse_buyer_adjustments"]
		if(islist(persistent_buyer_adjustments))
			warehouse_buyer_adjustments = persistent_buyer_adjustments.Copy()
		warehouse_enabled = !!meta["warehouse_enabled"]
		warehouse_auto_restock = !!meta["warehouse_auto_restock"]
		warehouse_auto_buy = !!meta["warehouse_auto_buy"]
		warehouse_surplus_percent = clamp(round(meta["warehouse_surplus_percent"] || 0), 0, 100)
		warehouse_markup_percent = clamp(round(meta["warehouse_markup_percent"] || 0), -100, 500)
		var/list/persistent_buy_links = meta["warehouse_buy_links"]
		if(islist(persistent_buy_links))
			warehouse_buy_links = persistent_buy_links.Copy()
		var/list/persistent_sell_links = meta["warehouse_sell_links"]
		if(islist(persistent_sell_links))
			warehouse_sell_links = persistent_sell_links.Copy()
		var/list/persistent_employees = meta["employees"]
		if(islist(persistent_employees))
			employees = persistent_employees.Copy()
		var/list/persistent_pending_employees = meta["pending_employees"]
		if(islist(persistent_pending_employees))
			pending_employees = persistent_pending_employees.Copy()
		var/datum/bank_account/account = get_account()
		if(account && isnum(meta["account_balance"]))
			account.account_balance = max(0, round(meta["account_balance"]))
			account.account_debt = isnum(meta["account_debt"]) ? max(0, round(meta["account_debt"])) : 0
	if(islist(record["snapshot"]))
		saved_snapshot = record["snapshot"]
		if(length(saved_snapshot["turfs"]))
			restore_snapshot = saved_snapshot
		saved_at = world.time
	add_history("Документы предприятия получены из архива.")
	return TRUE

/datum/cyberpunk_business/proc/can_accept_holopay(mob/living/operator, atom/stand)
	return contains_atom(stand) && can_sell(operator)

/// A copied terminal key alone must not entitle its bearer to a commission.
/datum/cyberpunk_business/proc/holopay_employee(mob/living/operator)
	return employees[SSeconomy.get_cyberpunk_contract_participant_key(operator, operator?.get_bank_account())]

/datum/cyberpunk_business/proc/can_sell(mob/living/operator)
	if(!operator || restoring || restore_snapshot || !get_account())
		return FALSE
	var/list/employee = holopay_employee(operator)
	return is_owner(operator) || !!employee?["access"]?[CYBERPUNK_BUSINESS_ACCESS_TERMINAL]

/datum/cyberpunk_business/proc/register_settings(mob/living/operator)
	if(is_owner(operator))
		return owner_holopay
	var/list/employee = holopay_employee(operator)
	if(employee)
		if(!islist(employee["holopay"]))
			employee["holopay"] = list()
		return employee["holopay"]

/datum/cyberpunk_business/proc/can_pay_invoice(mob/living/buyer)
	return !restoring && !restore_snapshot && has_access(buyer, CYBERPUNK_BUSINESS_ACCESS_FINANCE) && get_account()

/datum/cyberpunk_business/proc/commission_limit(mob/living/operator)
	if(is_owner(operator))
		return 100
	var/list/employee = holopay_employee(operator)
	return employee?["commission_limit"] || 0

/datum/cyberpunk_business/proc/set_commission_limit(mob/living/user, employee_key, percent)
	if(!istext(employee_key))
		return FALSE
	var/list/employee = employees[employee_key]
	if(!is_owner(user) || !employee || !isnum(percent) || percent != round(percent) || percent < 0 || percent > 100)
		return FALSE
	employee["commission_limit"] = percent
	var/list/preset = employee["holopay"]
	if(!preset)
		preset = list()
		employee["holopay"] = preset
	preset["share"] = percent
	add_history("[user.real_name] устанавливает долю [employee["name"]] до [percent]%.")
	return TRUE

/datum/cyberpunk_business/proc/set_commission(mob/living/operator, percent)
	if(!can_sell(operator) || !isnum(percent) || percent != round(percent) || percent < 0 || percent > commission_limit(operator))
		return FALSE
	var/list/preset = register_settings(operator)
	preset["share"] = percent
	add_history("[operator.real_name] выбирает долю [percent]% от своих продаж.")
	return TRUE

/datum/cyberpunk_business/proc/commission(mob/living/operator)
	var/list/preset = register_settings(operator)
	return clamp(preset?["share"] || 0, 0, commission_limit(operator))

/datum/cyberpunk_business/proc/contains_atom(atom/checked)
	var/area/business_area = get_business_area()
	return !!(business_area && checked && get_area(checked) == business_area)

/datum/cyberpunk_business/proc/can_view(mob/living/user)
	var/key = SSeconomy.get_cyberpunk_contract_participant_key(user, user?.get_bank_account())
	return is_owner(user) || !!(key && (employees[key] || pending_employees[key])) || has_terminal_key(user)

/datum/cyberpunk_business/proc/is_owner(mob/living/user)
	return user && owner_character_key && (!owner_ckey || user.ckey == owner_ckey) && user_key(user) == owner_character_key

/datum/cyberpunk_business/proc/has_terminal_key(mob/living/user)
	// Public interaction opens the terminal. Only the company's actual key grants management.
	return user && terminal && access_id && user.has_cyberpunk_crypto_exact_access(access_id)

/datum/cyberpunk_business/proc/has_access(mob/living/user, access_key)
	if(is_owner(user))
		return TRUE
	if(has_terminal_key(user))
		return TRUE
	var/key = SSeconomy.get_cyberpunk_contract_participant_key(user, user?.get_bank_account())
	var/list/employee = employees[key]
	if(!employee)
		return FALSE
	var/list/access = employee["access"]
	return !!(access && access[access_key])

/datum/cyberpunk_business/proc/can_save_load(mob/living/user)
	return is_owner(user) && user.has_neural_implant()

/datum/cyberpunk_business/proc/get_stock_key(item_label)
	var/needle = lowertext("[item_label]")
	for(var/stock_name in warehouse_stock)
		if(lowertext("[stock_name]") == needle)
			return stock_name
	return null

/datum/cyberpunk_business/proc/get_stock_amount(item_label)
	var/stock_key = get_stock_key(item_label)
	return stock_key ? (warehouse_stock[stock_key] || 0) : 0

/datum/cyberpunk_business/proc/get_sellable_stock_amount(item_label, required_type, bundle_size = 1)
	var/stock_key = get_stock_key(item_label)
	if(!stock_key)
		return 0
	var/physical_amount = 0
	var/matching_amount = 0
	for(var/list/record as anything in warehouse_items[stock_key])
		var/units = record["stack_amount"] || 1
		physical_amount += units
		if(!required_type || record["type"] == "[required_type]")
			matching_amount += units - (units % bundle_size)
	var/legacy_type = text2path(warehouse_item_types[stock_key])
	if(ispath(legacy_type, /obj/item) && (!required_type || legacy_type == required_type) && (!cyberpunk_reorganized_corporations() || cp13_market_can_supply(legacy_type)))
		var/legacy_amount = max(0, warehouse_stock[stock_key] - physical_amount)
		matching_amount += legacy_amount - (legacy_amount % bundle_size)
	return FLOOR(matching_amount * warehouse_surplus_percent / 100, 1)

/datum/cyberpunk_business/proc/add_stock(item_label, amount)
	item_label = reject_bad_text(item_label, max_length = 64, ascii_only = FALSE)
	if(!item_label)
		return 0
	amount = max(0, round(amount))
	if(!amount)
		return 0
	var/stock_key = get_stock_key(item_label) || item_label
	warehouse_stock[stock_key] = (warehouse_stock[stock_key] || 0) + amount
	return amount

/datum/cyberpunk_business/proc/set_stock_item_type(item_label, item_type)
	var/stock_key = get_stock_key(item_label) || item_label
	if(!stock_key || !ispath(item_type, /obj/item))
		return FALSE
	warehouse_item_types[stock_key] = "[item_type]"
	return TRUE

/datum/cyberpunk_business/proc/consume_stock(item_label, amount)
	var/list/packet = take_stock(item_label, amount)
	return packet?["amount"] || 0

/// Move whole warehouse lots into a machine's material store and retain each lot's quality.
/datum/cyberpunk_business/proc/supply_material(datum/material_container/container, datum/material/material, item_label, missing_amount)
	var/stock_key = get_stock_key(item_label)
	if(!stock_key || missing_amount <= 0)
		return 0
	var/supplied = 0
	var/physical_units = 0
	var/list/lots = warehouse_items[stock_key]
	for(var/list/lot as anything in lots?.Copy())
		var/units = lot["stack_amount"] || 1
		physical_units += units
		if(supplied >= missing_amount)
			continue
		var/list/composition = lot["item_materials"]
		var/unit_material = composition?["[material.type]"]
		if(!unit_material && lot["type"] == "[material.sheet_type]")
			unit_material = SHEET_MATERIAL_AMOUNT
		if(unit_material <= 0)
			continue
		var/take = min(units, CEILING((missing_amount - supplied) / unit_material, 1))
		var/inserted = container.insert_amount_mat(take * unit_material, material, lot["resource_quality"])
		if(!inserted)
			continue
		supplied += inserted
		warehouse_stock[stock_key] -= take
		physical_units -= take
		if(take == units)
			lots -= list(lot)
		else
			lot["stack_amount"] = units - take
	var/abstract_units = warehouse_stock[stock_key] - physical_units
	if(supplied < missing_amount && abstract_units > 0)
		var/stock_type = warehouse_item_types[stock_key]
		if(!stock_type || stock_type == "[material.sheet_type]")
			var/unit_material = stock_type ? SHEET_MATERIAL_AMOUNT : 1
			var/take = min(abstract_units, CEILING((missing_amount - supplied) / unit_material, 1))
			var/inserted = container.insert_amount_mat(take * unit_material, material)
			if(inserted)
				supplied += inserted
				warehouse_stock[stock_key] -= take
	if(!length(lots))
		warehouse_items -= stock_key
	if(warehouse_stock[stock_key] <= 0)
		warehouse_stock -= stock_key
	return supplied

/// Legacy and external supply can refill a standard vend, without consuming any physical lots.
/datum/cyberpunk_business/proc/consume_fungible_stock(item_label, amount, expected_type, list/reservations)
	var/stock_key = get_stock_key(item_label)
	if(!stock_key || amount <= 0 || (cyberpunk_reorganized_corporations() && !cp13_market_can_supply(expected_type)))
		return 0
	var/stored_type = warehouse_item_types[stock_key]
	if(stored_type && stored_type != "[expected_type]")
		return 0
	var/fungible = warehouse_stock[stock_key]
	for(var/list/lot as anything in warehouse_items[stock_key])
		fungible -= lot["stack_amount"] || 1
	var/taken = clamp(fungible, 0, amount)
	if(taken && reservations)
		var/list/packet = reservations[stock_key] || list("amount" = 0, "legacy_type" = stored_type)
		packet["amount"] += taken
		reservations[stock_key] = packet
	warehouse_stock[stock_key] -= taken
	if(warehouse_stock[stock_key] <= 0)
		warehouse_stock -= stock_key
	return taken

/datum/cyberpunk_business/proc/take_stock(item_label, amount, required_type, allow_abstract = TRUE, bundle_size = 1)
	amount = max(0, round(amount))
	var/stock_key = get_stock_key(item_label)
	if(!stock_key || !amount)
		return null
	var/list/lots = warehouse_items[stock_key]
	var/list/taken_items = list()
	var/list/remaining_items = list()
	var/physical_stock = 0
	var/taken = 0
	for(var/list/lot as anything in lots)
		var/units = lot["stack_amount"] || 1
		physical_stock += units
		if(taken >= amount || (required_type && lot["type"] != "[required_type]"))
			remaining_items += list(lot)
			continue
		var/count = min(amount - taken, units)
		count -= count % bundle_size
		if(!count)
			remaining_items += list(lot)
			continue
		var/list/selected = lot.Copy()
		if(lot["stack_amount"])
			selected["stack_amount"] = count
			if(count < units)
				var/list/remainder = lot.Copy()
				remainder["stack_amount"] = units - count
				remaining_items += list(remainder)
		taken_items += list(selected)
		taken += count
	var/legacy_type = warehouse_item_types[stock_key]
	// Physical lots above are already paid for. Only a generic count would create a new item.
	if(allow_abstract && (!required_type || legacy_type == "[required_type]") && (!legacy_type || !cyberpunk_reorganized_corporations() || cp13_market_can_supply(text2path(legacy_type))))
		var/legacy_count = min(max(0, warehouse_stock[stock_key] - physical_stock), amount - taken)
		taken += legacy_count - (legacy_count % bundle_size)
	if(!taken)
		return null
	warehouse_stock[stock_key] -= taken
	if(warehouse_stock[stock_key] <= 0)
		warehouse_stock -= stock_key
	if(length(remaining_items))
		warehouse_items[stock_key] = remaining_items
	else
		warehouse_items -= stock_key
	return list("amount" = taken, "items" = taken_items, "legacy_type" = legacy_type)

/datum/cyberpunk_business/proc/receive_stock(item_label, list/packet)
	var/amount = add_stock(item_label, packet["amount"])
	if(!amount)
		return 0
	var/stock_key = get_stock_key(item_label)
	var/list/incoming = packet["items"]
	if(length(incoming))
		var/list/lots = warehouse_items[stock_key] || list()
		warehouse_items[stock_key] = lots + incoming
	var/legacy_type = text2path("[packet["legacy_type"]]")
	if(ispath(legacy_type, /obj/item))
		set_stock_item_type(stock_key, legacy_type)
	return amount

/datum/cyberpunk_business/proc/store_physical_item(obj/item/item, turf/location)
	var/list/entry = cyberpunk_persistent_capture_movable(item, location, location, null)
	if(!entry)
		return 0
	var/amount = entry["stack_amount"] || 1
	if(!receive_stock(item.name, list("amount" = amount, "items" = list(entry))))
		return 0
	qdel(item)
	return amount

/datum/cyberpunk_business/proc/deposit_warehouse_item(mob/living/user, obj/item/item)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !warehouse_enabled || !warehouse_valid || !item)
		return FALSE
	var/obj/structure/cyberpunk_business_unload_zone/zone = get_unload_zone()
	if(!zone || !user.Adjacent(zone))
		return FALSE
	if(item.item_flags & ABSTRACT || !reject_bad_text(item.name, max_length = 64, ascii_only = FALSE))
		return FALSE
	var/item_label = item.name
	if(!user.transferItemToLoc(item, zone))
		return FALSE
	var/amount = store_physical_item(item, get_turf(zone))
	if(!amount)
		item.forceMove(get_turf(zone))
		return FALSE
	add_history("[user.real_name || user.name] передаёт на склад [amount] × [item_label].")
	return TRUE

/datum/cyberpunk_business/proc/absorb_unload_zone_items(mob/living/user)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !warehouse_enabled || !warehouse_valid)
		return FALSE
	var/obj/structure/cyberpunk_business_unload_zone/zone = get_unload_zone()
	if(!zone)
		return FALSE
	var/area/business_area = get_business_area()
	var/absorbed = 0
	for(var/turf/nearby_turf as anything in RANGE_TURFS(1, zone))
		if(get_area(nearby_turf) != business_area)
			continue
		for(var/obj/item/item in nearby_turf.contents)
			if(QDELETED(item) || item.loc != nearby_turf || (item.item_flags & ABSTRACT))
				continue
			absorbed += store_physical_item(item, nearby_turf)
	if(absorbed)
		add_history("[user.real_name || user.name] принимает груз с площадки ([absorbed] шт.).")
	return absorbed > 0

/datum/cyberpunk_business/proc/withdraw_warehouse_item(mob/living/user, item_label, amount = 1)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !warehouse_enabled || !warehouse_valid)
		return FALSE
	var/obj/structure/cyberpunk_business_unload_zone/zone = get_unload_zone()
	if(!zone || !user.Adjacent(zone))
		return FALSE
	amount = clamp(round(amount), 1, 100)
	var/stock_key = get_stock_key(item_label)
	if(!stock_key)
		return FALSE
	var/item_type = text2path("[warehouse_item_types[stock_key]]")
	var/list/packet = take_stock(stock_key, amount, allow_abstract = ispath(item_type, /obj/item))
	if(!packet)
		return FALSE
	var/turf/drop_turf = get_turf(zone)
	var/legacy_units = packet["amount"]
	var/taken = 0
	for(var/list/entry as anything in packet["items"])
		var/units = entry["stack_amount"] || 1
		legacy_units -= units
		if(cyberpunk_persistent_restore_movable(entry, drop_turf, null, drop_turf, null))
			taken += units
		else
			receive_stock(stock_key, list("amount" = units, "items" = list(entry)))
	if(legacy_units && ispath(item_type, /obj/item))
		if(ispath(item_type, /obj/item/stack))
			new item_type(drop_turf, legacy_units, FALSE)
			taken += legacy_units
		else
			for(var/i in 1 to legacy_units)
				var/obj/item/product = new item_type(null)
				if(QDELETED(product) || (cyberpunk_reorganized_corporations() && !cp13_market_package_allowed(product)))
					qdel(product)
					add_stock(stock_key, 1)
					continue
				product.forceMove(drop_turf)
				taken++
	add_history("[user.real_name || user.name] получает со склада [taken] × [stock_key].")
	return taken > 0

/datum/cyberpunk_business/proc/get_stock_price(item_label, datum/cyberpunk_business/buyer, default_price = CYBERPUNK_BUSINESS_EXTERNAL_UNIT_COST, corporate_buyer_id)
	var/key = lowertext("[item_label]")
	var/base_price = warehouse_prices[key]
	if(!isnum(base_price))
		base_price = round(default_price * (100 + warehouse_markup_percent) / 100)
	var/buyer_key = buyer?.warehouse_trade_id || buyer?.persistent_record_id()
	var/adjustment = buyer_key ? warehouse_buyer_adjustments[buyer_key] : null
	if(!isnum(adjustment))
		var/registration = corporate_buyer_id || SScyberpunk_corporations.cyberpunk_normalize_corporation_id(buyer?.registered_to)
		var/buyer_group = (registration in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()) ? registration : "civilian"
		adjustment = warehouse_buyer_adjustments[buyer_group] || 0
	return max(1, round(base_price * (100 + adjustment) / 100))

/datum/cyberpunk_business/proc/set_trade_price(mob/living/user, item_label, price)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE) || !isnum(price))
		return FALSE
	var/stock_key = get_stock_key(item_label)
	if(!stock_key)
		return FALSE
	if(price <= 0)
		warehouse_prices -= lowertext(stock_key)
	else
		warehouse_prices[lowertext(stock_key)] = clamp(round(price), 1, 1000000)
	refresh_vendor_prices()
	return TRUE

/datum/cyberpunk_business/proc/refresh_vendor_prices()
	for(var/turf/tile as anything in get_business_turfs())
		for(var/obj/machinery/vending/vendor in tile)
			if(vendor.cyberpunk_business_id == id)
				vendor.update_static_data_for_all_viewers()

/datum/cyberpunk_business/proc/set_buyer_adjustment(mob/living/user, buyer, adjustment)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE) || !isnum(adjustment))
		return FALSE
	var/buyer_key = lowertext(trim("[buyer]"))
	if(buyer_key != "civilian" && !(buyer_key in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()))
		var/datum/cyberpunk_business/partner = SScyberpunk_property.get_cyberpunk_business(buyer_key)
		if(!partner || partner == src)
			return FALSE
		buyer_key = partner.warehouse_trade_id || partner.persistent_record_id()
	warehouse_buyer_adjustments[buyer_key] = clamp(round(adjustment), -99, 500)
	if(buyer_key == "civilian")
		refresh_vendor_prices()
	return TRUE

/datum/cyberpunk_business/proc/allows_warehouse_partner(datum/cyberpunk_business/partner, buy_side = TRUE)
	if(!partner)
		return FALSE
	var/list/links = buy_side ? warehouse_buy_links : warehouse_sell_links
	if(!length(links))
		return TRUE
	for(var/link in links)
		var/link_key = lowertext("[link]")
		if(link_key == lowertext("[partner.id]") || link_key == lowertext(partner.name))
			return TRUE
	return FALSE

/datum/cyberpunk_business/proc/charge(amount, reason, allow_debt = TRUE)
	amount = max(0, round(amount))
	if(!amount)
		return TRUE
	var/datum/bank_account/account = get_account()
	if(!account || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	if(account.adjust_money(-amount, reason))
		return TRUE
	if(!allow_debt)
		return FALSE
	var/available = max(0, account.account_balance)
	if(available)
		account.adjust_money(-available, reason)
	var/debt = amount - available
	account.account_debt += debt
	account.add_log_to_history(-debt, "[reason]; debt")
	add_history("Долг увеличился на [debt][MONEY_SYMBOL].")
	log_econ("Business #[id] [name] debt increased by [debt][MONEY_NAME]: [reason]")
	return TRUE

/datum/cyberpunk_business/proc/record_income(amount, reason, taxable = TRUE)
	amount = max(0, round(amount))
	var/datum/bank_account/account = get_account()
	if(!account || !amount)
		return FALSE
	var/tax = 0
	if(legal && taxable)
		tax = round(amount * SScyberpunk_corporations.get_cyberpunk_business_tax_rate(id))
	if(!account.adjust_money(amount, reason))
		return FALSE
	if(tax > 0)
		tax_debt += tax
		add_history("Начислен налог в размере [tax][MONEY_SYMBOL].")
	log_econ("Business #[id] [legal ? "legal" : "off-ledger"] income [amount][MONEY_NAME]: [reason]; tax accrued [tax][MONEY_NAME].")
	return TRUE

/datum/cyberpunk_business/proc/pay_taxes(mob/living/user, amount = 0)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		return FALSE
	amount = round(amount || tax_debt)
	amount = clamp(amount, 0, tax_debt)
	if(amount <= 0)
		return FALSE
	return settle_tax_debt(amount, user.real_name || user.name)

/datum/cyberpunk_business/proc/set_auto_pay_taxes(mob/living/user, enabled)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE) || restoring || restore_snapshot)
		return FALSE
	auto_pay_taxes = !!enabled
	add_history("[user.real_name] [auto_pay_taxes ? "включает" : "отключает"] автооплату налогов.")
	return TRUE

/datum/cyberpunk_business/proc/process_auto_taxes()
	if(!auto_pay_taxes || !legal || tax_debt <= 0 || restoring || restore_snapshot)
		return FALSE
	var/datum/bank_account/account = get_account()
	var/amount = min(tax_debt, max(0, round(account?.account_balance || 0)))
	return settle_tax_debt(amount, "Автооплата")

/datum/cyberpunk_business/proc/settle_tax_debt(amount, payer)
	if(amount <= 0 || amount > tax_debt)
		return FALSE
	var/datum/bank_account/account = get_account()
	var/datum/cyberpunk_corporation/sponsor = SScyberpunk_corporations.get_cyberpunk_corporation(registered_to)
	var/datum/bank_account/recipient = sponsor?.get_account() || SSeconomy.get_dep_account(ACCOUNT_CIV)
	if(!recipient || !account?.adjust_money(-amount, "Business tax payment: [name]"))
		return FALSE
	recipient.adjust_money(amount, "Business tax: [name]")
	tax_debt -= amount
	tax_paid += amount
	add_history("[payer] перечисляет налог [amount][MONEY_SYMBOL] на счёт «[recipient.account_holder]».")
	log_econ("Business #[id] [name] paid [amount][MONEY_NAME] tax.")
	return TRUE

/datum/cyberpunk_business/proc/process_payroll()
	if(world.time < last_payroll_at + CYBERPUNK_BUSINESS_PAYROLL_INTERVAL)
		return FALSE
	last_payroll_at = world.time
	if(!length(employees))
		return FALSE
	var/datum/bank_account/business_account = get_account()
	if(!business_account)
		return FALSE
	var/paid_count = 0
	var/paid_total = 0
	for(var/employee_key in employees)
		var/list/employee = employees[employee_key]
		var/wage = max(0, round(employee["wage"] || 0))
		if(wage <= 0)
			continue
		var/datum/bank_account/employee_account = find_employee_account(employee_key)
		if(!employee_account)
			add_history("Нет счёта для выплаты зарплаты сотруднику [employee["name"]].")
			continue
		if(!employee_account.transfer_money(business_account, wage, "Business payroll: [name]"))
			add_history("Не хватает средств на зарплату сотруднику [employee["name"]].")
			continue
		employee_account.city_earner?.earn(wage)
		paid_count++
		paid_total += wage
		employee_account.bank_card_talk("На счёт поступил оклад от «[name]» — [wage][MONEY_SYMBOL].")
	if(paid_total)
		add_history("На зарплаты перечислено [paid_total][MONEY_SYMBOL] ([paid_count] чел.).")
		log_econ("Business #[id] [name] paid payroll [paid_total][MONEY_NAME] to [paid_count] employee(s).")
	return paid_total > 0

/datum/cyberpunk_business/proc/get_unload_zone()
	RETURN_TYPE(/obj/structure/cyberpunk_business_unload_zone)
	if(warehouse_unload_zone_ref)
		var/obj/structure/cyberpunk_business_unload_zone/stored_zone = locate(warehouse_unload_zone_ref)
		if(istype(stored_zone) && !QDELETED(stored_zone) && stored_zone.business_id == id && contains_atom(stored_zone))
			return stored_zone
	var/area/business_area = get_business_area()
	if(!business_area)
		return null
	for(var/turf/business_turf as anything in get_business_turfs())
		for(var/obj/structure/cyberpunk_business_unload_zone/zone in business_turf.contents)
			if(!QDELETED(zone) && zone.business_id == id)
				warehouse_unload_zone_ref = REF(zone)
				return zone
	return null

/datum/cyberpunk_business/proc/validate_premises(mob/living/user)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_TERMINAL) || !terminal)
		return FALSE
	var/area/business_area = get_business_area()
	if(legal && !cyberpunk_is_business_area(business_area))
		premises_valid = FALSE
		premises_validation = "Терминал находится вне торговой зоны"
	else if(!business_area)
		premises_valid = FALSE
		premises_validation = "Помещение не найдено"
	else
		var/turf_count = length(get_business_turfs())
		premises_valid = turf_count <= 17 * 17
		premises_validation = premises_valid ? "Помещение зарегистрировано" : "Помещение слишком велико для одного предприятия"
	return premises_valid

/datum/cyberpunk_business/proc/validate_unload_zone()
	return fits_unload_zone(get_turf(get_unload_zone()))

/// A landing beacon uses nine contiguous floor tiles. Loose cargo can stay on the pad.
/datum/cyberpunk_business/proc/fits_unload_zone(turf/center, installing = FALSE)
	var/area/business_area = get_business_area()
	if(!center || !business_area)
		return FALSE
	for(var/dx in -1 to 1)
		for(var/dy in -1 to 1)
			var/turf/check = locate(center.x + dx, center.y + dy, center.z)
			if(!check || get_area(check) != business_area || isclosedturf(check) || isspaceturf(check) || isopenspaceturf(check))
				return FALSE
			if(installing)
				for(var/obj/obstacle in check.contents)
					if(QDELETED(obstacle))
						continue
					if((obstacle.density && obstacle.anchored) || istype(obstacle, /obj/structure/cyberpunk_business_unload_zone))
						return FALSE
	return TRUE

/// Use a mapped pad when present. In empty premises the beacon stays at the terminal.
/datum/cyberpunk_business/proc/ensure_unload_zone()
	var/obj/structure/cyberpunk_business_unload_zone/current = get_unload_zone()
	if(current)
		return fits_unload_zone(get_turf(current))
	if(portable_beacon?.resolve())
		return FALSE
	for(var/turf/tile as anything in get_business_turfs())
		var/obj/structure/cyberpunk_business_unload_zone/marker = locate() in tile
		if(marker && !QDELETED(marker) && !marker.business_id && fits_unload_zone(tile))
			return marker.bind_business(src)
	return FALSE

/datum/cyberpunk_business/proc/can_collect_equipment(mob/living/user, obj/machinery/computer/business_terminal/source)
	return source && source == terminal && !QDELETED(source) && source.is_operational && source.anchored && !restoring && !restore_snapshot && has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) && user.Adjacent(source)

/datum/cyberpunk_business/proc/bay_in_use()
	if(length(inbound_freight) || length(pending_exports))
		return TRUE
	for(var/datum/cyberpunk_business_delivery/job as anything in deliveries)
		if(job.status == "enroute")
			return TRUE
	return FALSE

/datum/cyberpunk_business/proc/hand_out_beacon(mob/living/user)
	if(portable_beacon?.resolve())
		return FALSE
	var/obj/item/cyberpunk_business_beacon/beacon = new(null)
	beacon.business_ref = WEAKREF(src)
	beacon.name = "грузовой маяк «[name]»"
	portable_beacon = WEAKREF(beacon)
	if(!user.put_in_hands(beacon, del_on_fail = TRUE))
		portable_beacon = null
		to_chat(user, span_warning("Освободи руку для маяка."))
		return FALSE
	return TRUE

/datum/cyberpunk_business/proc/collect_beacon(mob/living/user, obj/machinery/computer/business_terminal/source)
	if(!can_collect_equipment(user, source) || !user.can_perform_action(source) || get_unload_zone())
		return FALSE
	return hand_out_beacon(user)

/datum/cyberpunk_business/proc/fold_beacon(mob/living/user, obj/structure/cyberpunk_business_unload_zone/zone)
	if(!zone || zone != get_unload_zone() || restore_snapshot || restoring || !has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !user.Adjacent(zone) || !user.can_perform_action(zone))
		to_chat(user, span_warning("Для переноса маяка нужен доступ к складу."))
		return FALSE
	if(bay_in_use())
		to_chat(user, span_warning("Груз уже в пути. Дождись завершения рейса."))
		return FALSE
	if(!hand_out_beacon(user))
		return FALSE
	warehouse_unload_zone_ref = null
	warehouse_valid = FALSE
	warehouse_validation = "Грузовая площадка свёрнута"
	qdel(zone)
	return TRUE

/datum/cyberpunk_business/proc/return_beacon(mob/living/user, obj/item/cyberpunk_business_beacon/beacon, obj/machinery/computer/business_terminal/source)
	if(!can_collect_equipment(user, source) || !user.can_perform_action(source) || !beacon || portable_beacon?.resolve() != beacon || !user.is_holding(beacon))
		return FALSE
	if(!user.temporarilyRemoveItemFromInventory(beacon))
		return FALSE
	portable_beacon = null
	qdel(beacon)
	to_chat(user, span_notice("Маяк сдан в терминал «[name]»."))
	return TRUE

/datum/cyberpunk_business/proc/deploy_beacon(mob/living/user, obj/item/cyberpunk_business_beacon/beacon, turf/center)
	if(!center || !beacon || portable_beacon?.resolve() != beacon || !user.is_holding(beacon) || !user.Adjacent(center) || !user.can_perform_action(center))
		return FALSE
	if(!terminal || restoring || restore_snapshot || !has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || get_unload_zone())
		to_chat(user, span_warning("Развёртывание недоступно. Проверь доступ к складу и его состояние."))
		return FALSE
	if(!fits_unload_zone(center, TRUE))
		to_chat(user, span_warning("Выбери центр свободного участка 3×3 внутри «[name]»."))
		return FALSE
	if(!user.temporarilyRemoveItemFromInventory(beacon))
		return FALSE
	var/obj/structure/cyberpunk_business_unload_zone/zone = new(center)
	zone.bind_business(src)
	portable_beacon = null
	qdel(beacon)
	validate_warehouse(user)
	to_chat(user, span_notice("Грузовая площадка развёрнута. [warehouse_validation]."))
	return TRUE

/datum/cyberpunk_business/proc/validate_warehouse(mob/living/user)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !terminal)
		return FALSE
	warehouse_valid = warehouse_enabled && premises_valid && !restore_snapshot && ensure_unload_zone()
	if(restore_snapshot)
		warehouse_validation = "Загрузи опись предприятия в разделе «Архив»"
	else if(!warehouse_enabled)
		warehouse_validation = "Склад закрыт"
	else if(!premises_valid)
		warehouse_validation = premises_validation
	else if(!warehouse_valid)
		warehouse_validation = get_unload_zone() ? "Перенеси маяк на свободный участок 3×3" : "Для приёмки грузов разверни маяк предприятия"
	else
		warehouse_validation = "Маяк включён, склад принимает грузы"
	return warehouse_valid

/datum/cyberpunk_business/proc/can_edit_registration(mob/living/user)
	return is_owner(user) || has_terminal_key(user)

/datum/cyberpunk_business/proc/set_settings(mob/living/user, list/params)
	if(!can_edit_registration(user))
		return FALSE
	if(is_owner(user))
		var/wants_legal = text2num(params["legal"]) ? TRUE : FALSE
		if(wants_legal && !cyberpunk_is_business_area(get_area(terminal)))
			return FALSE
		if(wants_legal && !legal)
			for(var/business_id in SScyberpunk_property.cyberpunk_businesses)
				var/datum/cyberpunk_business/existing_business = SScyberpunk_property.cyberpunk_businesses[business_id]
				if(existing_business && existing_business != src && existing_business.legal && existing_business.get_business_area() == get_area(terminal))
					return FALSE
		if(wants_legal != legal && !SScyberpunk_corporations.get_cyberpunk_corporation(registered_to))
			registered_to = wants_legal ? "city" : "off-ledger"
		legal = wants_legal
		size_class = legal ? "17x17" : "off-ledger"
	name = reject_bad_text(params["name"], max_length = 48, ascii_only = FALSE) || name
	direction = reject_bad_text(params["direction"], max_length = 64, ascii_only = FALSE) || direction
	var/obj/structure/cyberpunk_business_unload_zone/zone = get_unload_zone()
	zone?.bind_business(src)
	add_history("[user.real_name || user.name] изменил данные предприятия")
	return TRUE

/datum/cyberpunk_business/proc/set_warehouse(mob/living/user, list/params)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK))
		return FALSE
	warehouse_enabled = text2num(params["enabled"]) ? TRUE : FALSE
	warehouse_auto_restock = text2num(params["auto_restock"]) ? TRUE : FALSE
	if(!isnull(params["auto_buy"]) && has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		warehouse_auto_buy = text2num(params["auto_buy"]) == 1
	warehouse_surplus_percent = clamp(round(text2num(params["surplus_percent"]) || 0), 0, 100)
	warehouse_markup_percent = clamp(round(text2num(params["markup_percent"]) || 0), -100, 500)
	warehouse_buy_links = cyberpunk_business_link_list_from_text(params["buy_links"])
	warehouse_sell_links = cyberpunk_business_link_list_from_text(params["sell_links"])
	validate_warehouse(user)
	for(var/turf/tile as anything in get_business_turfs())
		for(var/obj/machinery/vending/vendor in tile.contents)
			if(vendor.cyberpunk_business_id == id)
				vendor.cyberpunk_business_auto_restock = warehouse_auto_restock
				vendor.cyberpunk_business_markup_percent = warehouse_markup_percent
				vendor.update_static_data_for_all_viewers()
	add_history("[user.real_name || user.name] изменил настройки склада")
	return TRUE

/datum/cyberpunk_business/proc/valid_employee_wage(wage)
	return isnum(wage) && wage >= 0 && wage <= 100000 && round(wage) == wage

/datum/cyberpunk_business/proc/add_employee(mob/living/user, employee_name, wage = 0)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STAFF) || !valid_employee_wage(wage))
		return FALSE
	employee_name = reject_bad_text(employee_name, max_length = 64, ascii_only = FALSE)
	var/key = SSeconomy.normalize_cyberpunk_contract_name(employee_name)
	if(!key || key == owner_character_key || key == SSeconomy.normalize_cyberpunk_contract_name(owner_name))
		return FALSE
	if(employees[key] || pending_employees[key])
		return FALSE
	pending_employees[key] = list(
		"name" = employee_name,
		"wage" = wage,
		"access" = list(
			CYBERPUNK_BUSINESS_ACCESS_TERMINAL = TRUE,
			CYBERPUNK_BUSINESS_ACCESS_FINANCE = FALSE,
			CYBERPUNK_BUSINESS_ACCESS_STOCK = FALSE,
			CYBERPUNK_BUSINESS_ACCESS_STAFF = FALSE,
			CYBERPUNK_BUSINESS_ACCESS_CONTRACTS = TRUE,
		),
	)
	add_history("[user.real_name || user.name] приглашает на работу [employee_name].")
	return TRUE

/datum/cyberpunk_business/proc/answer_employee_invite(mob/living/user, offered_wage, accepted)
	var/key = SSeconomy.get_cyberpunk_contract_participant_key(user, user?.get_bank_account())
	var/list/invitation = pending_employees[key]
	if(!invitation || employees[key] || !isnum(offered_wage) || invitation["wage"] != offered_wage)
		return FALSE
	pending_employees -= key
	if(accepted)
		employees[key] = invitation
		add_history("[user.real_name || user.name] принимает приглашение.")
	else
		add_history("[user.real_name || user.name] отклоняет приглашение.")
	return TRUE

/datum/cyberpunk_business/proc/remove_employee(mob/living/user, employee_key)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STAFF))
		return FALSE
	employee_key = SSeconomy.normalize_cyberpunk_contract_name(employee_key)
	if(pending_employees[employee_key])
		var/list/pending_employee = pending_employees[employee_key]
		add_history("[user.real_name || user.name] отзывает приглашение для [pending_employee["name"]].")
		pending_employees -= employee_key
		return TRUE
	if(!is_owner(user) || !employees[employee_key])
		return FALSE
	var/list/employee = employees[employee_key]
	add_history("[user.real_name || user.name] увольняет [employee["name"]].")
	employees -= employee_key
	return TRUE

/datum/cyberpunk_business/proc/set_employee_wage(mob/living/user, employee_key, wage)
	if(!is_owner(user) || !istext(employee_key) || !valid_employee_wage(wage))
		return FALSE
	employee_key = SSeconomy.normalize_cyberpunk_contract_name(employee_key)
	var/list/employee = employees[employee_key]
	if(!employee || employee["wage"] == wage)
		return FALSE
	var/old_wage = employee["wage"]
	employee["wage"] = wage
	add_history("[user.real_name || user.name] меняет оклад [employee["name"]] с [old_wage] до [wage] кр.")
	var/datum/bank_account/recipient = find_employee_account(employee_key)
	recipient?.bank_card_talk("«[name]» меняет твой оклад с [old_wage] до [wage] кр. со следующей выплаты.")
	return TRUE

/datum/cyberpunk_business/proc/toggle_employee_access(mob/living/user, employee_key, access_key)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STAFF) || !has_access(user, access_key))
		return FALSE
	employee_key = SSeconomy.normalize_cyberpunk_contract_name(employee_key)
	var/list/employee = employees[employee_key]
	if(!employee)
		return FALSE
	if(!(access_key in list(CYBERPUNK_BUSINESS_ACCESS_TERMINAL, CYBERPUNK_BUSINESS_ACCESS_FINANCE, CYBERPUNK_BUSINESS_ACCESS_STOCK, CYBERPUNK_BUSINESS_ACCESS_STAFF, CYBERPUNK_BUSINESS_ACCESS_CONTRACTS)))
		return FALSE
	var/list/access = employee["access"]
	access[access_key] = !access[access_key]
	add_history("[user.real_name || user.name] меняет права сотрудника [employee["name"]].")
	return TRUE

/datum/cyberpunk_business/proc/deposit(mob/living/user, amount)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		return FALSE
	amount = max(0, round(amount))
	var/datum/bank_account/user_account = user.get_bank_account()
	var/datum/bank_account/business_account = get_account()
	if(!user_account || !business_account || amount <= 0)
		return FALSE
	if(!business_account.transfer_money(user_account, amount, "Business deposit: [name]"))
		return FALSE
	add_history("[user.real_name || user.name] пополняет счёт на [amount][MONEY_SYMBOL].")
	return TRUE

/datum/cyberpunk_business/proc/withdraw(mob/living/user, amount)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		return FALSE
	amount = max(0, round(amount))
	var/datum/bank_account/user_account = user.get_bank_account()
	var/datum/bank_account/business_account = get_account()
	if(!user_account || !business_account || amount <= 0)
		return FALSE
	if(!user_account.transfer_money(business_account, amount, "Business withdrawal: [name]"))
		return FALSE
	add_history("[user.real_name || user.name] снимает со счёта [amount][MONEY_SYMBOL].")
	return TRUE

/datum/cyberpunk_business/proc/save_business(mob/living/user)
	if(!can_save_load(user) || !terminal || restoring || restore_snapshot)
		return FALSE
	if(!premises_valid && !validate_premises(user))
		return FALSE
	var/area/business_area = get_business_area()
	if(!business_area)
		return FALSE
	saved_snapshot = cyberpunk_persistent_area_capture(business_area, terminal)
	if(!user.cyberpunk_store_persistent_area_record(/datum/preference/cyberpunk_business_records, to_persistent_record()))
		return FALSE
	saved_at = world.time
	add_history("[user.real_name || user.name] передаёт в архив планировку и опись имущества.")
	return TRUE

/datum/cyberpunk_business/proc/load_business(mob/living/user)
	if(!can_save_load(user) || !terminal || restoring || loaded_this_round || !length(restore_snapshot))
		return FALSE
	if(!premises_valid && !validate_premises(user))
		return FALSE
	var/area/business_area = get_business_area()
	if(!business_area)
		return FALSE
	restoring = TRUE
	var/restored = cyberpunk_persistent_area_restore(business_area, terminal, restore_snapshot, user)
	for(var/turf/business_turf as anything in get_business_turfs())
		for(var/obj/structure/cyberpunk_business_unload_zone/zone in business_turf.contents)
			if(!zone.business_id)
				continue
			zone.bind_business(src)
		for(var/obj/machinery/machine in business_turf.contents)
			if(machine.cyberpunk_business_warehouse_linked || (istype(machine, /obj/machinery/vending) && machine.cyberpunk_business_id))
				machine.cyberpunk_business_id = id
	restoring = FALSE
	loaded_this_round = TRUE
	restore_snapshot = null
	validate_warehouse(user)
	apply_generated_access(user)
	add_history("[user.real_name || user.name] восстанавливает обстановку по описи ([restored] шт.).")
	return TRUE

/datum/cyberpunk_business/proc/request_delivery(mob/living/user, item_label, amount, source_label)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !warehouse_enabled || !warehouse_valid)
		return FALSE
	return !!SScyberpunk_property.create_cyberpunk_business_delivery(src, item_label, amount, source_label, allow_debt = has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE), requester = user)

/datum/cyberpunk_business/proc/export_stock(mob/living/user, item_label, amount)
	if(!legal || !warehouse_enabled || !warehouse_valid || !has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		return FALSE
	if(!isnum(amount) || amount < 1 || amount > 1000 || amount != round(amount))
		return FALSE
	var/stock_key = get_stock_key(item_label)
	var/item_type = stock_key ? cyberpunk_business_export_type(stock_key) : null
	if(!item_type)
		return FALSE
	var/typed_abstract = warehouse_item_types[stock_key] == "[item_type]"
	var/list/packet = take_stock(stock_key, amount, item_type, allow_abstract = typed_abstract)
	if(!packet)
		return FALSE
	var/unit_price = cyberpunk_external_export_price(item_type)
	var/proceeds = unit_price * amount
	if(packet["amount"] != amount || !record_income(proceeds, "Внешняя продажа: [amount] × [stock_key]"))
		receive_stock(stock_key, packet)
		return FALSE
	add_history("Продано за город: [amount] × [stock_key] за [proceeds][MONEY_SYMBOL].")
	return TRUE

/datum/cyberpunk_business/proc/get_warehouse_equipment()
	var/vendors = 0
	var/unlinked_vendors = 0
	var/missing_modules = 0
	var/available_modules = 0
	var/fabricators = 0
	var/unlinked_fabricators = 0
	for(var/turf/tile as anything in get_business_turfs())
		for(var/obj/machinery/machine in tile.contents)
			if(machine.cyberpunk_business_id && machine.cyberpunk_business_id != id)
				continue
			if(istype(machine, /obj/machinery/vending))
				var/obj/machinery/vending/vendor = machine
				if(!vendor.has_business_vending_module())
					if(vendor.can_receive_business_bus())
						missing_modules++
						if(!vendor.business_bus_issued)
							available_modules++
					continue
				vendors++
				if(!vendor.cyberpunk_business_id)
					unlinked_vendors++
			else if(istype(machine, /obj/machinery/autolathe) || istype(machine, /obj/machinery/rnd/production))
				fabricators++
				if(!machine.cyberpunk_business_warehouse_linked || !machine.cyberpunk_business_id)
					unlinked_fabricators++
	return list(
		"vendors" = vendors,
		"unlinkedVendors" = unlinked_vendors,
		"fabricators" = fabricators,
		"unlinkedFabricators" = unlinked_fabricators,
		"missingModules" = missing_modules,
		"availableModules" = available_modules,
		"beacon" = get_unload_zone() ? "deployed" : (portable_beacon?.resolve() ? "issued" : "stored"),
	)

/datum/cyberpunk_business/proc/collect_vendor_module(mob/living/user, obj/machinery/computer/business_terminal/source)
	if(!can_collect_equipment(user, source) || !user.can_perform_action(source))
		return FALSE
	for(var/turf/tile as anything in get_business_turfs())
		for(var/obj/machinery/vending/vendor in tile.contents)
			if(vendor.business_bus_issued || (vendor.cyberpunk_business_id && vendor.cyberpunk_business_id != id) || !vendor.can_receive_business_bus())
				continue
			var/obj/item/cyberpunk_machine_module/business_vending_bus/bus = new(null)
			vendor.business_bus_issued = TRUE
			if(!user.put_in_hands(bus, del_on_fail = TRUE))
				vendor.business_bus_issued = FALSE
				to_chat(user, span_warning("Освободи руку для модуля."))
				return FALSE
			to_chat(user, span_notice("Установи модуль под сервисную панель автомата, затем подключи автомат к складу через терминал."))
			return TRUE
	return FALSE

/datum/cyberpunk_business/proc/link_nearby_vendors(mob/living/user)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !terminal)
		return FALSE
	var/linked = 0
	for(var/turf/business_turf as anything in get_business_turfs())
		for(var/obj/machinery/vending/vendor in business_turf.contents)
			if(!vendor.has_business_vending_module() || (vendor.cyberpunk_business_id && vendor.cyberpunk_business_id != id))
				continue
			vendor.cyberpunk_business_id = id
			vendor.cyberpunk_business_auto_restock = warehouse_auto_restock
			vendor.cyberpunk_business_markup_percent = warehouse_markup_percent
			vendor.update_static_data_for_all_viewers()
			linked++
	if(linked)
		add_history("[user.real_name || user.name] подключает торговые автоматы ([linked] шт.).")
	return linked > 0

/datum/cyberpunk_business/proc/link_nearby_production_machines(mob/living/user)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !terminal)
		return FALSE
	var/linked = 0
	for(var/turf/business_turf as anything in get_business_turfs())
		for(var/obj/machinery/machine in business_turf.contents)
			if(!(istype(machine, /obj/machinery/autolathe) || istype(machine, /obj/machinery/rnd/production)) || (machine.cyberpunk_business_id && machine.cyberpunk_business_id != id))
				continue
			machine.cyberpunk_business_id = id
			machine.cyberpunk_business_warehouse_linked = TRUE
			linked++
	if(linked)
		add_history("[user.real_name || user.name] подключает станки к складу ([linked] шт.).")
	return linked > 0

/datum/cyberpunk_business/proc/restock_linked_vendors(mob/living/user)
	if(!has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || !terminal || !warehouse_enabled || !warehouse_valid)
		return FALSE
	var/restocked = 0
	for(var/turf/business_turf as anything in get_business_turfs())
		for(var/obj/machinery/vending/vendor in business_turf.contents)
			if(vendor.cyberpunk_business_id != id)
				continue
			restocked += vendor.cyberpunk_business_restock_from_warehouse()
	if(restocked)
		add_history("[user.real_name || user.name] отправляет товар к автоматам ([restocked] шт.).")
	return restocked > 0

/datum/cyberpunk_business/proc/auto_restock_linked_vendors()
	if(!warehouse_auto_restock || !warehouse_enabled || !warehouse_valid || world.time < last_auto_restock_at + CYBERPUNK_BUSINESS_AUTO_RESTOCK_INTERVAL)
		return FALSE
	last_auto_restock_at = world.time
	var/restocked = 0
	var/list/shortages = list()
	for(var/turf/business_turf as anything in get_business_turfs())
		for(var/obj/machinery/vending/vendor in business_turf.contents)
			if(vendor.cyberpunk_business_id != id || !vendor.cyberpunk_business_auto_restock)
				continue
			restocked += vendor.cyberpunk_business_restock_from_warehouse(shortages)
	if(restocked)
		add_history("Дроны везут товар к автоматам ([restocked] шт.).")
	if(!warehouse_auto_buy)
		return restocked > 0
	var/ordered = FALSE
	for(var/obj/item/product as anything in shortages)
		var/item_label = initial(product.name)
		var/needed = shortages[product]
		for(var/datum/cyberpunk_business_delivery/delivery as anything in deliveries)
			if(delivery.status == "enroute" && !delivery.vending_product_ref && delivery.required_type == product)
				needed -= delivery.amount
		if(needed <= 0)
			continue
		if(SScyberpunk_property.create_cyberpunk_business_delivery(src, item_label, min(needed, 1000), "auto", required_type = product))
			ordered = TRUE
	return restocked > 0 || ordered

/datum/cyberpunk_business/proc/to_ui_data(mob/living/user, include_history = FALSE)
	var/datum/bank_account/account = get_account()
	var/list/invitation = pending_employees[SSeconomy.get_cyberpunk_contract_participant_key(user, user?.get_bank_account())]
	if(invitation && !can_edit_registration(user))
		return list(
			"id" = id, "name" = name, "canAcceptEmployment" = TRUE,
			"offeredWage" = invitation["wage"],
			"payrollMinutes" = CYBERPUNK_BUSINESS_PAYROLL_INTERVAL / (1 MINUTES),
		)
	var/list/employee_records = list()
	for(var/employee_key in employees)
		var/list/employee = employees[employee_key]
		var/list/access = employee["access"]
		employee_records += list(list(
			"key" = employee_key,
			"name" = employee["name"],
			"wage" = employee["wage"],
			"commissionLimit" = employee["commission_limit"] || 0,
			"commission" = employee["holopay"]?["share"] || 0,
			"access" = access,
		))
	var/list/pending_employee_records = list()
	for(var/pending_key in pending_employees)
		var/list/pending_employee = pending_employees[pending_key]
		pending_employee_records += list(list(
			"key" = pending_key,
			"name" = pending_employee["name"],
			"wage" = pending_employee["wage"],
			"access" = pending_employee["access"],
		))
	var/list/external_catalog = list()
	if(legal && include_history && has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK))
		var/list/catalog = cyberpunk_business_import_catalog()
		for(var/catalog_name in catalog)
			var/obj/item/product = catalog[catalog_name]
			if(!cp13_market_can_supply(product))
				continue
			var/import_price = cyberpunk_external_trade_price(product)
			external_catalog += list(list("name" = initial(product.name), "price" = import_price, "category" = cyberpunk_external_trade_category(product)))
	var/list/stock_records = list()
	for(var/stock_name in warehouse_stock)
		var/export_type = legal ? cyberpunk_business_export_type(stock_name) : null
		stock_records += list(list(
			"name" = stock_name,
			"amount" = warehouse_stock[stock_name],
			"exportPrice" = export_type ? cyberpunk_external_export_price(export_type) : 0,
			"itemType" = warehouse_item_types[stock_name],
			"canWithdraw" = !!warehouse_item_types[stock_name] || length(warehouse_items[stock_name]) > 0,
			"price" = get_stock_price(stock_name),
			"basePrice" = warehouse_prices[lowertext(stock_name)],
		))
	var/list/delivery_records = list()
	for(var/datum/cyberpunk_business_delivery/delivery as anything in deliveries)
		delivery_records += list(delivery.to_ui_data())
	return list(
		"id" = id,
		"name" = name,
		"direction" = direction,
		"legal" = legal,
		"owner" = owner_name,
		"accountId" = account_id,
		"balance" = account?.account_balance || 0,
		"businessArea" = get_business_area()?.name || "Помещение не найдено",
		"warehouse" = list(
			"enabled" = warehouse_enabled,
			"autoRestock" = warehouse_auto_restock,
			"autoBuy" = warehouse_auto_buy,
			"surplusPercent" = warehouse_surplus_percent,
			"markupPercent" = warehouse_markup_percent,
			"buyLinks" = warehouse_buy_links.Copy(),
			"sellLinks" = warehouse_sell_links.Copy(),
			"valid" = warehouse_valid,
			"validation" = warehouse_validation,
		),
		"premises" = list(
			"valid" = premises_valid,
			"validation" = premises_validation,
		),
		"debt" = account?.account_debt || 0,
		"taxDebt" = tax_debt,
		"autoPayTaxes" = auto_pay_taxes,
		"taxPaid" = tax_paid,
		"taxRate" = round(SScyberpunk_corporations.get_cyberpunk_business_tax_rate(id) * 100),
		"employees" = employee_records,
		"pendingEmployees" = pending_employee_records,
		"canAcceptEmployment" = FALSE,
		"offeredWage" = invitation?["wage"],
		"payrollMinutes" = CYBERPUNK_BUSINESS_PAYROLL_INTERVAL / (1 MINUTES),
		"stock" = stock_records,
		"externalCatalog" = external_catalog,
		"deliveries" = delivery_records,
		"savedObjects" = islist(saved_snapshot) && islist(saved_snapshot["movables"]) ? length(saved_snapshot["movables"]) : 0,
		"savedAt" = saved_at ? DisplayTimeText(world.time - saved_at) : null,
		"loadedThisRound" = loaded_this_round,
		"canRestore" = can_save_load(user) && !restoring && !loaded_this_round && length(restore_snapshot) > 0,
		"canSaveLoad" = can_save_load(user) && !restoring && !restore_snapshot,
		"canEdit" = can_edit_registration(user),
		"canTerminal" = has_access(user, CYBERPUNK_BUSINESS_ACCESS_TERMINAL),
		"isOwner" = is_owner(user),
		"canFinance" = has_access(user, CYBERPUNK_BUSINESS_ACCESS_FINANCE),
		"canStock" = has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK),
		"canStaff" = has_access(user, CYBERPUNK_BUSINESS_ACCESS_STAFF),
		"canContracts" = has_access(user, CYBERPUNK_BUSINESS_ACCESS_CONTRACTS),
		"history" = include_history ? history : null,
	)
