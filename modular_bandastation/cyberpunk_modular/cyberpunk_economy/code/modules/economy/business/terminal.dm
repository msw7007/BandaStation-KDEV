//CYBERPUNK BUSINESS - business terminal program, machine and UI bridge.
/datum/computer_file/program/business_terminal
	filename = "business"
	filedesc = "Бизнес-терминал"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	program_open_overlay = "generic"
	extended_desc = "Регистрация предприятий, управление складом, персоналом, финансами и доставками."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 6
	program_icon = "building"
	tgui_id = "NtosBusinessTerminal"
	var/business_id

/datum/computer_file/program/business_terminal/ui_data(mob/user)
	return cyberpunk_business_terminal_ui_data(user, business_id)

/datum/computer_file/program/business_terminal/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		business_id = params["id"]
		return TRUE
	return cyberpunk_business_terminal_ui_act(action, params, ui.user, null, business_id)

/datum/computer_file/program/business_registry
	filename = "businessregistry"
	filedesc = "City Business Registry"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	program_open_overlay = "generic"
	extended_desc = "Public city registry of legal businesses, their directions, locations, and tax standing."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 4
	program_icon = "building"
	tgui_id = "NtosBusinessRegistry"

/datum/computer_file/program/business_registry/ui_data(mob/user)
	return cyberpunk_business_registry_ui_data(user)
/obj/machinery/computer/business_terminal
	name = "бизнес-терминал"
	desc = "Регистрация предприятия, управление счетами, складом и персоналом."
	icon_screen = "supply"
	icon_keyboard = "tech_key"
	light_color = LIGHT_COLOR_BLUE
	circuit = null
	var/business_id
	var/size_class = "small"
	cyberpunk_public_access = TRUE

/obj/machinery/computer/business_terminal/Destroy()
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(business_id)
	if(business?.terminal == src)
		business.terminal = null
	return ..()

/obj/machinery/computer/business_terminal/attack_hand(mob/user, list/modifiers)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/business_terminal/ui_interact(mob/user, datum/tgui/ui)
	. = ..()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosBusinessTerminal", name)
		ui.open()

/obj/machinery/computer/business_terminal/ui_data(mob/user)
	return cyberpunk_business_terminal_ui_data(user, business_id, src)

/obj/machinery/computer/business_terminal/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		business_id = params["id"]
		return TRUE
	return cyberpunk_business_terminal_ui_act(action, params, ui.user, src, business_id)

/// A city-owned venue supplied by the map. Its layout is loaded with the map.
/obj/machinery/computer/business_terminal/mapped
	var/mapped_business_name
	var/mapped_business_direction = "general trade"
	var/mapped_manager_access = "government:all"

/obj/machinery/computer/business_terminal/mapped/Initialize(mapload)
	. = ..()
	if(mapload)
		return INITIALIZE_HINT_LATELOAD

/obj/machinery/computer/business_terminal/mapped/post_machine_initialize()
	. = ..()
	var/area/premises = get_area(src)
	if(!mapped_business_name || !cyberpunk_is_business_area(premises) || business_id)
		return
	var/datum/cyberpunk_business/business = new
	var/datum/bank_account/business_account = new /datum/bank_account("[mapped_business_name] account", null, 1, TRUE)
	business.id = SScyberpunk_property.next_cyberpunk_business_id++
	business.name = mapped_business_name
	business.direction = mapped_business_direction
	business.legal = TRUE
	business.size_class = "mapped"
	business.registered_to = "city"
	business.owner_name = "Город"
	business.account_id = business_account.account_id
	business.access_id = mapped_manager_access
	business.terminal = src
	business.business_area_type = premises.type
	business.premises_valid = TRUE
	business.premises_validation = "Городское помещение · [premises.name]"
	SScyberpunk_property.cyberpunk_businesses["[business.id]"] = business
	business_id = business.id
	add_cyberpunk_crypto_key(create_cyberpunk_crypto_access_key(mapped_manager_access))

/obj/machinery/computer/business_terminal/mapped/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(action == "select" || action == "create")
		return FALSE
	return ..()

/obj/machinery/computer/business_terminal/mapped/afterlife
	name = "терминал бара «Посмертие»"
	mapped_business_name = "Посмертие"
	mapped_business_direction = "bar"

/proc/cyberpunk_business_terminal_ui_data(mob/user, selected_business_id = null, obj/machinery/computer/business_terminal/terminal = null)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/bank_account/account = living_user?.get_bank_account()
	data["accountName"] = account?.account_holder
	data["accountBalance"] = account?.account_balance || 0
	data["hasNeural"] = living_user?.has_neural_implant() || FALSE
	data["terminalSize"] = terminal?.size_class || "program"
	data["fixedBusiness"] = istype(terminal, /obj/machinery/computer/business_terminal/mapped)
	data["terminalAnchored"] = terminal?.anchored || FALSE
	data["terminalArea"] = terminal ? get_area_name(terminal) : "program"
	data["terminalBusinessArea"] = terminal ? cyberpunk_is_business_area(get_area(terminal)) : FALSE
	data["canTransferHere"] = FALSE
	data["businesses"] = list()
	// A mapped terminal cannot select another business, even as a fallback.
	if(!data["fixedBusiness"])
		for(var/datum/cyberpunk_business/business as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(living_user))
			data["businesses"] += list(list("id" = business.id, "name" = business.name))
	var/datum/cyberpunk_business/selected = SScyberpunk_property.get_cyberpunk_business(selected_business_id)
	if(!selected?.can_view(living_user))
		selected = null
	if(!selected && length(data["businesses"]))
		var/list/first_business = data["businesses"][1]
		selected = SScyberpunk_property.get_cyberpunk_business(first_business["id"])
	data["business"] = selected?.to_ui_data(living_user, TRUE)
	if(selected?.can_sell(living_user))
		data["visitors"] = selected.venue?.guest_data() || list("places" = list(), "menu" = list())
	data["canRegisterHere"] = terminal && !data["fixedBusiness"] && !SScyberpunk_property.is_property_address_in_use(get_area(terminal))
	if(data["canRegisterHere"] && data["hasNeural"])
		var/area/address = get_area(terminal)
		var/owner_key = SScyberpunk_property.get_cyberpunk_business_key(living_user, account)
		var/list/existing = living_user.cyberpunk_find_persistent_area_record(/datum/preference/cyberpunk_business_records, "[owner_key]:[address.type]")
		if(existing)
			data["registeredHere"] = existing["name"]
			data["archiveVersion"] = "[existing["saved_at"]]"
		else if(owner_key && data["terminalBusinessArea"] && SScyberpunk_property.can_receive_property_record(living_user, terminal, address))
			// Check the detailed floor plan only when opening the archive, not on every UI tick.
			for(var/list/record as anything in living_user.cyberpunk_read_persistent_area_records(/datum/preference/cyberpunk_business_records))
				if(record["owner_key"] == owner_key && record["snapshot"])
					data["canTransferHere"] = TRUE
					break
	if(!selected)
		return data
	var/can_stock = selected.has_access(living_user, CYBERPUNK_BUSINESS_ACCESS_STOCK)
	if(can_stock || selected.has_access(living_user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		data["warehouseOptions"] = SScyberpunk_property.get_cyberpunk_business_warehouse_options(selected, can_stock)
	if(selected.has_access(living_user, CYBERPUNK_BUSINESS_ACCESS_FINANCE))
		// Expose prices by the current public ID. Persistent keys stay server-side.
		var/list/adjustments = list()
		for(var/group in list("civilian", CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT))
			adjustments[group] = selected.warehouse_buyer_adjustments[group] || 0
		for(var/list/option as anything in data["warehouseOptions"])
			var/datum/cyberpunk_business/partner = SScyberpunk_property.get_cyberpunk_business(option["id"])
			if(partner)
				var/partner_key = partner.warehouse_trade_id || partner.persistent_record_id()
				adjustments["[partner.id]"] = selected.warehouse_buyer_adjustments[partner_key] || 0
		data["adjustments"] = adjustments
	if(can_stock)
		data["equipment"] = selected.get_warehouse_equipment()
		data["canCollectEquipment"] = selected.can_collect_equipment(living_user, terminal)
	if(selected.has_access(living_user, CYBERPUNK_BUSINESS_ACCESS_STAFF))
		var/list/candidates = list()
		for(var/mob/living/carbon/human/person in view(7, living_user))
			if(person == living_user || person.stat == DEAD)
				continue
			var/datum/bank_account/candidate_account = person.get_bank_account()
			if(!candidate_account)
				continue
			var/candidate_key = SSeconomy.get_cyberpunk_contract_participant_key(person, candidate_account)
			if(!selected.employees[candidate_key] && !selected.pending_employees[candidate_key] && !selected.is_owner(person))
				candidates |= candidate_account.account_holder
		data["candidates"] = candidates
	return data

/proc/cyberpunk_business_terminal_ui_act(action, list/params, mob/user, obj/machinery/computer/business_terminal/terminal = null, selected_business_id = null)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return FALSE
	var/requested_business_id = params && params["id"] ? params["id"] : selected_business_id
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(requested_business_id)
	switch(action)
		if("visitors")
			if(!business?.can_sell(living_user) || !business.contains_atom(living_user) || (terminal && terminal.business_id != business.id))
				to_chat(living_user, span_warning("Настройки доступны сотруднику в помещении предприятия."))
				return TRUE
			if(!business.venue)
				business.venue = new(business)
			var/message = business.venue.configure(living_user, params)
			if(message)
				to_chat(living_user, span_notice(message))
			return TRUE
		if("move_property")
			return terminal && SScyberpunk_property.transfer_property_record(living_user, terminal)
		if("create", "resume")
			if(!terminal || istype(terminal, /obj/machinery/computer/business_terminal/mapped) || !terminal.anchored || !terminal.is_operational || !terminal.Adjacent(living_user))
				to_chat(living_user, span_warning("Для регистрации подойди к бизнес-терминалу в помещении."))
				return TRUE
			var/area/address = get_area(terminal)
			if(!address || SScyberpunk_property.is_property_address_in_use(address))
				to_chat(living_user, span_warning("Это помещение уже занято."))
				return TRUE
			var/owner_key = SScyberpunk_property.get_cyberpunk_business_key(living_user, living_user.get_bank_account())
			var/list/record = living_user.cyberpunk_find_persistent_area_record(/datum/preference/cyberpunk_business_records, "[owner_key]:[address.type]")
			var/resuming = action == "resume"
			if(record ? params["archiveVersion"] != "[record["saved_at"]]" : (resuming || params["archiveVersion"]))
				to_chat(living_user, span_warning("Запись в реестре изменилась. Проверь данные предприятия."))
				return TRUE
			if(resuming && length(record["snapshot"]?["turfs"]) && !cyberpunk_property_snapshot_fits(address, get_turf(terminal), record["snapshot"]))
				to_chat(living_user, span_warning("Планировка помещения не совпадает с описью."))
				return TRUE
			var/datum/cyberpunk_business/new_business = SScyberpunk_property.create_cyberpunk_business(living_user, terminal, params, resuming ? record : null)
			if(!new_business)
				to_chat(living_user, span_warning("Для регистрации нужен нейроинтерфейс и свободное торговое помещение."))
			else if(!resuming)
				to_chat(living_user, span_notice("Предприятие «[new_business.name]» зарегистрировано."))
			else if(new_business.restore_snapshot && !new_business.load_business(living_user))
				to_chat(living_user, span_warning("Права подтверждены. Не удалось загрузить опись. Повтори загрузку в разделе «Архив»."))
			else
				to_chat(living_user, span_notice("Предприятие «[new_business.name]» восстановлено."))
			return TRUE
		if("set_settings")
			if(business?.set_settings(living_user, params))
				to_chat(living_user, span_notice("Настройки предприятия сохранены."))
			else
				to_chat(living_user, span_warning("Не удалось изменить настройки предприятия."))
			return TRUE
		if("deposit")
			if(business?.deposit(living_user, text2num(params["amount"])))
				to_chat(living_user, span_notice("Счёт предприятия пополнен."))
			else
				to_chat(living_user, span_warning("Не удалось пополнить счёт."))
			return TRUE
		if("withdraw")
			if(business?.withdraw(living_user, text2num(params["amount"])))
				to_chat(living_user, span_notice("Средства сняты со счёта предприятия."))
			else
				to_chat(living_user, span_warning("Не удалось снять средства."))
			return TRUE
		if("set_auto_pay_taxes")
			return business?.set_auto_pay_taxes(living_user, text2num(params["enabled"]) == 1)
		if("pay_taxes")
			if(business?.pay_taxes(living_user, text2num(params["amount"])))
				to_chat(living_user, span_notice("Налог оплачен."))
			else
				to_chat(living_user, span_warning("Не удалось оплатить налог."))
			return TRUE
		if("collect_beacon")
			if(business?.collect_beacon(living_user, terminal))
				to_chat(living_user, span_notice("Маяк выдан. Активируй его в центре свободного участка 3×3 в помещении предприятия."))
			return TRUE
		if("collect_vendor_module")
			business?.collect_vendor_module(living_user, terminal)
			return TRUE
		if("set_warehouse")
			if(business?.set_warehouse(living_user, params))
				to_chat(living_user, span_notice("Настройки склада сохранены. [business.warehouse_validation]"))
			else
				to_chat(living_user, span_warning("Не удалось изменить настройки склада."))
			return TRUE
		if("set_trade_price")
			return business?.set_trade_price(living_user, params["item"], text2num(params["price"]))
		if("set_buyer_adjustment")
			if(business?.set_buyer_adjustment(living_user, params["buyer"], text2num(params["adjustment"])))
				to_chat(living_user, span_notice("Поправка к цене для покупателя сохранена."))
			else
				to_chat(living_user, span_warning("Выбери покупателя из списка."))
			return TRUE
		if("request_delivery")
			if(!params["source"] || params["source"] == "auto")
				to_chat(living_user, span_warning("Выбери поставщика."))
				return TRUE
			if(business?.request_delivery(living_user, params["item"], text2num(params["amount"]), params["source"]))
				to_chat(living_user, span_notice("Заказ принят. Состояние поставки доступно в списке заказов."))
			else
				to_chat(living_user, span_warning("Заказ не принят. Проверь настройку склада, наличие товара у поставщика и баланс."))
			return TRUE
		if("export_stock")
			if(business?.export_stock(living_user, params["item"], text2num(params["amount"])))
				to_chat(living_user, span_notice("Товар продан за город. Деньги зачислены на счёт бизнеса."))
			else
				to_chat(living_user, span_warning("Продажа не прошла. Проверь количество подходящих товаров и доступ к финансам."))
			return TRUE
		if("deposit_warehouse_item")
			if(business?.deposit_warehouse_item(living_user, living_user.get_active_held_item()))
				to_chat(living_user, span_notice("Предмет из руки сдан на склад."))
			else
				to_chat(living_user, span_warning("Для сдачи предмета встань рядом с площадкой разгрузки."))
			return TRUE
		if("absorb_warehouse_items")
			if(business?.absorb_unload_zone_items(living_user))
				to_chat(living_user, span_notice("Предметы с пола площадки приняты на склад."))
			else
				to_chat(living_user, span_warning("Склад закрыт или на площадке нет товаров для приёмки."))
			return TRUE
		if("withdraw_warehouse_item")
			if(business?.withdraw_warehouse_item(living_user, params["item"], text2num(params["amount"])))
				to_chat(living_user, span_notice("Товар ждёт на грузовой площадке."))
			else
				to_chat(living_user, span_warning("Подойди к маяку разгрузки и проверь остаток на складе."))
			return TRUE
		if("add_employee")
			if(business?.add_employee(living_user, params["name"], params["wage"]))
				to_chat(living_user, span_notice("Приглашение отправлено."))
			else
				to_chat(living_user, span_warning("Не удалось отправить приглашение. Проверь имя и права на управление персоналом."))
			return TRUE
		if("accept_employee_invite", "decline_employee_invite")
			var/accepted = action == "accept_employee_invite"
			if(business?.answer_employee_invite(living_user, params["wage"], accepted))
				to_chat(living_user, span_notice((accepted ? "Предложение о работе принято." : "Приглашение отклонено.")))
			else
				to_chat(living_user, span_warning("Приглашение изменилось или отозвано."))
			return TRUE
		if("remove_employee")
			if(business?.remove_employee(living_user, params["employee"]))
				to_chat(living_user, span_notice("Запись сотрудника удалена."))
			else
				to_chat(living_user, span_warning("Не удалось удалить запись сотрудника."))
			return TRUE
		if("set_commission_limit")
			if(!business?.set_commission_limit(living_user, params["employee"], params["percent"]))
				to_chat(living_user, span_warning("Изменить долю сотрудника может только владелец."))
			return TRUE
		if("set_employee_wage")
			if(business?.set_employee_wage(living_user, params["employee"], params["wage"]))
				to_chat(living_user, span_notice("Зарплата изменена."))
			else
				to_chat(living_user, span_warning("Не удалось изменить зарплату."))
			return TRUE
		if("toggle_employee_access")
			if(business?.toggle_employee_access(living_user, params["employee"], params["access"]))
				to_chat(living_user, span_notice("Права сотрудника изменены."))
			else
				to_chat(living_user, span_warning("Не удалось изменить права сотрудника."))
			return TRUE
		if("save")
			if(business?.save_business(living_user))
				to_chat(living_user, span_notice("Планировка и имущество внесены в архив."))
			else
				to_chat(living_user, span_warning("Архив закрыт. Владелец должен подтвердить права через нейроинтерфейс и завершить восстановление."))
			return TRUE
		if("load")
			if(business?.load_business(living_user))
				to_chat(living_user, span_notice("Предприятие восстановлено."))
			else
				to_chat(living_user, span_warning("В архиве нет доступного проекта для восстановления."))
			return TRUE
		if("link_vendors")
			if(business?.link_nearby_vendors(living_user))
				to_chat(living_user, span_notice("Автоматы помещения привязаны."))
			else
				to_chat(living_user, span_warning("В помещении нет доступных автоматов."))
			return TRUE
		if("link_production")
			if(business?.link_nearby_production_machines(living_user))
				to_chat(living_user, span_notice("Автолаты и фабрикаторы теперь получают недостающее сырьё со склада."))
			else
				to_chat(living_user, span_warning("В помещении нет доступных автолатов или фабрикаторов."))
			return TRUE
		if("restock_vendors")
			if(business?.restock_linked_vendors(living_user))
				to_chat(living_user, span_notice("Дрон отправлен со склада. Автомат примет товар, когда груз прибудет."))
			else
				to_chat(living_user, span_warning("Дрон не отправлен. Проверь товары на складе, остаток в автомате и открытый проход к нему."))
			return TRUE
	return FALSE

/proc/cyberpunk_business_registry_ui_data(mob/user)
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/bank_account/account = living_user?.get_bank_account()
	return list(
		"accountName" = account?.account_holder,
		"businesses" = SScyberpunk_property.get_cyberpunk_public_business_registry(),
	)

/// A venue belongs to this physical business for the current round only.
/datum/cyberpunk_business
	var/datum/cp13_venue/venue

/datum/cyberpunk_business/Destroy()
	QDEL_NULL(venue)
	return ..()

/datum/controller/subsystem/cyberpunk_city_ai
	/// Only open venues are indexed. Scanning furniture is a user action, never a city tick.
	var/list/cp13_open_venues = list()
	var/list/cp13_busy_places = list()

/datum/cp13_venue
	var/datum/cyberpunk_business/shop
	var/turf/entrance
	var/obj/structure/holopay/register
	var/list/menu = list()
	var/list/places = list()
	var/opened = FALSE
	var/serial = 0

/datum/cp13_venue/New(datum/cyberpunk_business/owner)
	shop = owner

/datum/cp13_venue/Destroy()
	set_open(FALSE)
	QDEL_LIST(places)
	menu = null
	shop = null
	register = null
	entrance = null
	return ..()

/datum/cp13_venue/proc/has_cashier()
	if(QDELETED(register) || register.merchant_id != shop.id || !shop.contains_atom(register))
		return FALSE
	var/mob/living/operator = register.operator_ref?.resolve()
	return !QDELETED(operator) && operator.stat == CONSCIOUS && shop.contains_atom(operator) && register.can_receive_payment()

/datum/cp13_venue/proc/set_open(enabled)
	if(enabled)
		if(!entrance || !shop.contains_atom(entrance) || !length(places))
			return FALSE
		var/usable = FALSE
		for(var/datum/cp13_service_place/place as anything in places)
			if(place.valid() && (place.machine || (length(menu) && has_cashier())))
				usable = TRUE
				break
		if(!usable)
			return FALSE
		SScyberpunk_city_ai.cp13_open_venues |= src
	else
		SScyberpunk_city_ai.cp13_open_venues -= src
		for(var/datum/cp13_service_place/place as anything in places)
			place.release_guest()
	opened = enabled
	return TRUE

/// The sample stays with the operator. Store only its visible identity and portion size.
/datum/cp13_venue/proc/describe_sample(obj/item/sample, amount)
	if(!istype(sample) || QDELETED(sample) || !isnum(amount) || amount != round(amount) || amount < 1 || amount > 10000)
		return null
	var/list/offer = list("type" = sample.type, "name" = sample.name, "price" = amount)
	if(istype(sample, /obj/item/food))
		var/datum/component/edible/meal = sample.GetComponent(/datum/component/edible)
		if(!meal || meal.bitecount)
			return null
	else if(istype(sample, /obj/item/reagent_containers/cup))
		var/datum/reagent/main = sample.reagents?.get_master_reagent()
		if(!main || sample.reagents.total_volume < 5)
			return null
		offer["drink"] = main.type
		offer["volume"] = sample.reagents.total_volume
		offer["name"] = "[sample.name] · [main.name] ([sample.reagents.total_volume] ед.)"
	else if(istype(sample, /obj/item/clothing) && !sample.atom_storage && !length(sample.contents))
		var/slot = cp13_garment_slot(sample)
		if(!slot)
			return null
		offer["clothes"] = slot
	else
		return null
	return offer

/proc/cp13_garment_slot(obj/item/clothing/garment)
	for(var/slot in list(ITEM_SLOT_PANTS, ITEM_SLOT_ICLOTHING, ITEM_SLOT_OCLOTHING, ITEM_SLOT_HEAD, ITEM_SLOT_MASK, ITEM_SLOT_FEET, ITEM_SLOT_GLOVES, ITEM_SLOT_EARS, ITEM_SLOT_EYES, ITEM_SLOT_NECK, ITEM_SLOT_BACK))
		if(garment.slot_flags & slot)
			return slot
	return null

/datum/cp13_venue/proc/guest_data()
	var/list/rows = list()
	for(var/key in menu)
		var/list/offer = menu[key]
		rows += list(list("id" = key, "name" = offer["name"], "price" = offer["price"]))
	var/list/desks = list()
	for(var/datum/cp13_service_place/place as anything in places)
		var/location = place.machine ? "Автомат" : (place.seat ? "Столик" : "Стойка")
		var/status = place.valid() ? "Свободно" : "Место недоступно"
		if(place.guest)
			status = "[place.guest.name] · [place.phase] · [place.order["name"]] · [place.order["price"]] кр."
		desks += list(list("id" = REF(place), "name" = "[location] ([place.spot.x], [place.spot.y])", "status" = status))
	return list("opened" = opened, "entry" = entrance ? "[entrance.x], [entrance.y]" : null, "cashier" = has_cashier() ? register.name : null, "menu" = rows, "places" = desks)

/datum/cp13_venue/proc/can_edit(mob/living/user)
	return !QDELETED(shop) && !QDELETED(user) && !user.incapacitated && shop.can_sell(user) && shop.contains_atom(user) && isturf(user.loc)

/datum/cp13_venue/proc/configure(mob/living/user, list/params)
	if(!can_edit(user))
		return "Нужен доступ к продажам. Войдите в помещение предприятия."
	var/command = params["command"]
	if(command == "toggle")
		if(!set_open(!opened))
			return "Выберите вход, место и кассу с меню либо торговый автомат."
		return opened ? "Обслуживание открыто." : "Обслуживание завершено."
	if(command == "sample")
		var/obj/item/sample = user.get_active_held_item()
		var/list/offer = describe_sample(sample, params["price"])
		if(!offer || length(menu) >= 24)
			return "Возьмите целое блюдо, напиток или одежду. В меню до 24 позиций."
		menu["offer_[serial++]"] = offer
		return "Добавлено · [offer["name"]]."
	if(command == "remove")
		menu -= params["key"]
		return "Меню обновлено. Принятые заказы сохраняют цену."
	if(opened)
		return "Сначала закройте обслуживание."
	if(command == "clear")
		for(var/datum/cp13_service_place/place as anything in places)
			if(REF(place) == params["key"])
				places -= place
				qdel(place)
				return "Место удалено."
		return
	if(command == "entry")
		entrance = get_turf(user)
		return "Вход отмечен под вами."
	var/list/options = list()
	for(var/turf/tile as anything in shop.get_business_turfs())
		if(tile.z != user.z)
			continue
		if(command == "register")
			for(var/obj/structure/holopay/device in tile)
				if(device.merchant_id == shop.id && device.can_receive_payment())
					options["[device.name] ([tile.x], [tile.y])"] = device
			continue
		if(command == "seat")
			for(var/obj/structure/chair/chair in tile)
				if(!chair.anchored)
					continue
				for(var/obj/structure/table/desk in orange(1, chair))
					if(shop.contains_atom(desk) && chair.Adjacent(desk) && !desk.is_flipped)
						options["Стул [tile.x], [tile.y] · стол [desk.x], [desk.y]"] = list(tile, desk, chair)
		else if(command == "counter" || command == "machine")
			for(var/obj/fixture in tile)
				if(command == "counter")
					if(!istype(fixture, /obj/structure/table))
						continue
				else
					var/obj/machinery/vending/dispenser = fixture
					if(!istype(dispenser) || dispenser.cyberpunk_business_id != shop.id)
						continue
				for(var/direction in GLOB.cardinals)
					var/turf/queue = get_step(tile, direction)
					if(isopenturf(queue) && shop.contains_atom(queue) && queue.Adjacent(fixture) && !queue.is_blocked_turf(exclude_mobs = TRUE))
						options["[fixture.name] [tile.x], [tile.y] · гость [queue.x], [queue.y]"] = list(queue, fixture)
	if(!length(options))
		return "Подходящее оборудование в помещении не найдено."
	var/choice = tgui_input_list(user, "Выберите точку обслуживания", shop.name, options)
	if(!choice || QDELETED(src) || !can_edit(user) || opened)
		return
	if(command == "register")
		var/obj/structure/holopay/device = options[choice]
		if(!QDELETED(device) && device.merchant_id == shop.id && shop.contains_atom(device))
			register = device
			return "Касса выбрана."
		return
	var/list/selection = options[choice]
	for(var/datum/cp13_service_place/other as anything in places)
		if(other.spot == selection[1])
			return "Это место уже добавлено."
	var/datum/cp13_service_place/place = new(src, selection[1], selection[2], selection.len > 2 ? selection[3] : null)
	if(!place.valid() || length(places) >= 16)
		qdel(place)
		return "Проверьте место. Лимит — 16 мест."
	places += place
	return "Место добавлено."

/datum/cp13_service_place
	var/datum/cp13_venue/venue
	var/turf/spot
	var/obj/structure/table/desk
	var/obj/structure/chair/seat
	var/obj/machinery/vending/machine
	var/mob/living/carbon/human/cyberpunk_npc/guest
	var/list/order
	var/phase
	var/expires
	var/turf/route
	var/turf/origin
	var/turf/serving_tile
	var/obj/item/purchase
	var/next_bite = 0
	var/last_complaint = 0

/datum/cp13_service_place/New(datum/cp13_venue/host, turf/station, obj/fixture, obj/structure/chair/chair)
	venue = host
	spot = station
	seat = chair
	if(istype(fixture, /obj/structure/table))
		desk = fixture
	else if(istype(fixture, /obj/machinery/vending))
		machine = fixture

/datum/cp13_service_place/Destroy()
	release_guest()
	venue = null
	spot = null
	desk = null
	seat = null
	machine = null
	return ..()

/datum/cp13_service_place/proc/valid()
	var/obj/fixture = machine || desk
	if(!spot || QDELETED(fixture) || QDELETED(venue?.shop) || !venue.shop.contains_atom(spot) || !venue.shop.contains_atom(fixture) || !spot.Adjacent(fixture))
		return FALSE
	if(machine)
		return venue.shop.get_account() && !venue.shop.restoring && !venue.shop.restore_snapshot && machine.is_operational && !machine.panel_open && machine.cyberpunk_business_id == venue.shop.id && machine.has_business_vending_module()
	return !desk.is_flipped && desk.anchored && (!seat || (!QDELETED(seat) && seat.anchored && seat.loc == spot))

/datum/cp13_service_place/proc/release_guest()
	SScyberpunk_city_ai.cp13_busy_places -= src
	if(!guest)
		return
	if(serving_tile)
		UnregisterSignal(serving_tile, COMSIG_ATOM_ENTERED)
		serving_tile = null
	if(guest.cp13_visit == src)
		guest.cp13_visit = null
		if(seat && guest.buckled == seat)
			seat.unbuckle_mob(guest, force = TRUE)
		var/datum/ai_controller/ai = guest.ai_controller
		if(route && ai?.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_PATROL && ai.blackboard[BB_CP_ROUTE_TARGET] == route)
			ai.cyberpunk_complete_city_task("Визит завершён")
		if(origin && guest.z != origin.z && !QDELETED(guest) && !guest.client && !guest.mind?.key && !guest.pulledby && !guest.buckled && guest.stat == CONSCIOUS && ai && !ai.blackboard[BB_CP_CITY_TASK] && ai.blackboard[BB_CP_PANIC_UNTIL] <= world.time && !guest.cyberpunk_has_active_threat())
			ai.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, origin, null, null, 2 SECONDS)
	origin = null
	guest = null
	phase = null
	order = null
	purchase = null
	route = null

/datum/cp13_service_place/proc/reserve(mob/living/carbon/human/cyberpunk_npc/person, list/offer)
	if(!venue.opened || guest || person.cp13_visit || !venue.entrance || !valid() || length(seat?.buckled_mobs) || !offer)
		return FALSE
	for(var/mob/living/occupant in spot)
		if(occupant != person)
			return FALSE
	guest = person
	origin = get_turf(person)
	SScyberpunk_city_ai.cp13_busy_places |= src
	guest.cp13_visit = src
	order = offer.Copy()
	phase = "В пути"
	expires = world.time + (1 MINUTES) + abs(guest.z - spot.z) * (30 SECONDS)
	go_to(venue.entrance)
	return TRUE

/datum/cp13_service_place/proc/go_to(turf/target)
	route = target
	if(guest.loc != route)
		guest.ai_controller.cyberpunk_assign_city_task(CP_AI_TASK_PATROL, null, route, null, null, 1 SECONDS)

/datum/cp13_service_place/proc/tick_visit()
	if(!guest)
		return
	var/datum/ai_controller/ai = guest.ai_controller
	if(world.time >= expires || QDELETED(guest) || !ai || !venue.opened || !valid() || guest.client || guest.mind?.key || guest.stat != CONSCIOUS || guest.pulledby || guest.handcuffed || guest.cyberpunk_has_active_threat() || ai.blackboard[BB_CP_PANIC_UNTIL] > world.time)
		release_guest()
		return
	if(phase == "В пути")
		if(guest.loc != route)
			if(ai.blackboard[BB_CP_ROUTE_TARGET] != route)
				release_guest()
			return
		if(ai.blackboard[BB_CP_CITY_TASK] == CP_AI_TASK_PATROL && ai.blackboard[BB_CP_ROUTE_TARGET] == route)
			ai.cyberpunk_complete_city_task("Гость прибыл")
		if(route != spot)
			go_to(spot)
			return
		route = null
		if(machine)
			if(!vend())
				release_guest()
			return
		if(!venue.has_cashier() || (seat && (length(seat.buckled_mobs) || !seat.buckle_mob(guest))))
			release_guest()
			return
		request_order()
		return
	if(guest.loc != spot || (seat && guest.buckled != seat))
		release_guest()
		return
	if(phase == "Ждёт")
		if(!venue.has_cashier())
			release_guest()
		return
	if(phase == "Подано")
		take_bite()

/datum/cp13_service_place/proc/request_order()
	phase = "Ждёт"
	expires = world.time + (guest.cp13_patient ? 90 SECONDS : 45 SECONDS)
	guest.face_atom(desk)
	guest.say("Мне [order["name"]] за [order["price"]] кр., пожалуйста.")
	serving_tile = get_turf(desk)
	RegisterSignal(serving_tile, COMSIG_ATOM_ENTERED, PROC_REF(offered))

/// A second order needs a new serving event and a separate receipt. Never chain a third.
/datum/cp13_service_place/proc/order_drink()
	if(!seat || guest.cyb_street_role != "wealthy" || !ispath(order["type"], /obj/item/food) || !venue.has_cashier() || !length(guest.get_empty_held_indexes()))
		return FALSE
	var/datum/bank_account/wallet = guest.cp13_wallet()
	var/list/choice
	for(var/key in venue.menu)
		var/list/offer = venue.menu[key]
		if(offer["drink"] && wallet.has_money(offer["price"]) && (!choice || offer["price"] > choice["price"]))
			choice = offer
	if(!choice)
		return FALSE
	purchase = null
	order = choice.Copy()
	request_order()
	return TRUE

/datum/cp13_service_place/proc/offered(turf/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(phase == "Ждёт" && isitem(arrived))
		addtimer(CALLBACK(src, PROC_REF(serve), WEAKREF(arrived), order), 1)

/datum/cp13_service_place/proc/serve(datum/weakref/ref, list/expected)
	var/obj/item/product = ref?.resolve()
	if(phase != "Ждёт" || order != expected || QDELETED(product) || QDELETED(guest) || !valid() || product.loc != desk.loc || guest.loc != spot || (seat && guest.buckled != seat) || guest.stat != CONSCIOUS || guest.client || guest.mind?.key || guest.pulledby || guest.handcuffed || guest.ai_controller?.blackboard[BB_CP_PANIC_UNTIL] > world.time || guest.cyberpunk_has_active_threat() || !venue.opened || world.time >= expires)
		return FALSE
	var/list/sample = venue.describe_sample(product, order["price"])
	if(!sample || order["type"] != product.type || sample["drink"] != order["drink"] || sample["volume"] < order["volume"])
		if(sample && world.time >= last_complaint)
			last_complaint = world.time + 10 SECONDS
			guest.say("Я заказывал [order["name"]].")
		return FALSE
	if(order["clothes"] && !product.mob_can_equip(guest, order["clothes"], disable_warning = TRUE))
		release_guest()
		return FALSE
	var/datum/bank_account/wallet = guest.cp13_wallet()
	if(!venue.has_cashier() || !wallet?.has_money(order["price"]) || !length(guest.get_empty_held_indexes()) || !guest.put_in_hands(product) || !guest.is_holding(product))
		release_guest()
		return FALSE
	phase = "Расчёт"
	if(!venue.register.receive_payment(guest, order["price"], wallet, sale_label = "[order["name"]] · [guest.real_name]"))
		guest.dropItemToGround(product)
		product.forceMove(get_turf(desk))
		release_guest()
		return FALSE
	if(guest.cyb_street_role == "wealthy" && venue.register.allow_tips && prob(35))
		var/tip = max(1, round(order["price"] / 10))
		if(wallet.has_money(tip))
			venue.register.receive_payment(guest, tip, wallet, tip = TRUE)
	finish_sale(product)
	return TRUE

/datum/cp13_service_place/proc/finish_sale(obj/item/product)
	if(serving_tile)
		UnregisterSignal(serving_tile, COMSIG_ATOM_ENTERED)
		serving_tile = null
	phase = "Подано"
	purchase = product
	expires = world.time + 40 SECONDS
	if(istype(product, /obj/item/food))
		guest.ai_controller.set_blackboard_key(BB_CP_SCHEDULE_LUNCH_DAY, SScyberpunk_round.cyberpunk_round_day)
	if(istype(product, /obj/item/clothing))
		guest.equip_to_slot_if_possible(product, order["clothes"], disable_warning = TRUE)
		expires = world.time + 4 SECONDS
		return
	take_bite()

/datum/cp13_service_place/proc/take_bite()
	if(world.time < next_bite)
		return
	next_bite = world.time + 2 SECONDS
	if(QDELETED(purchase) && order_drink())
		return
	if(QDELETED(purchase) || !guest.is_holding(purchase))
		release_guest()
		return
	if(istype(purchase, /obj/item/food))
		var/datum/component/edible/meal = purchase.GetComponent(/datum/component/edible)
		if(meal)
			INVOKE_ASYNC(meal, TYPE_PROC_REF(/datum/component/edible, TryToEat), guest, guest)
	else if(istype(purchase, /obj/item/reagent_containers/cup))
		var/obj/item/reagent_containers/cup/drink = purchase
		if(!drink.reagents?.total_volume)
			guest.dropItemToGround(drink)
			release_guest()
			return
		if(istype(drink, /obj/item/reagent_containers/cup/soda_cans) && !drink.is_open_container())
			var/obj/item/reagent_containers/cup/soda_cans/can = drink
			can.open_soda(guest)
		INVOKE_ASYNC(drink, TYPE_PROC_REF(/obj/item/reagent_containers/cup, try_drink), guest, guest)

/// Only ordinary, priced stock. No hidden, returned, restricted or free products.
/datum/cp13_service_place/proc/machine_offer(datum/data/vending_product/product)
	if(!product || !product.cyberpunk_sale_available || product.cyberpunk_subscription_only || product.age_restricted || machine.all_products_free || product.amount < 1 || length(product.returned_products) || !(product in machine.product_records))
		return null
	if(!ispath(product.product_path, /obj/item/food) && !ispath(product.product_path, /obj/item/reagent_containers/cup))
		return null
	var/price = machine.get_cyberpunk_business_vending_price(product.price, product.name, product)
	if(price <= 0)
		return null
	return list("record" = product, "name" = machine.business_product_name(product), "price" = price, "drink" = ispath(product.product_path, /obj/item/reagent_containers/cup))

/datum/cp13_service_place/proc/vend()
	var/datum/data/vending_product/product = order["record"]
	var/list/live = machine_offer(product)
	if(!live || live["price"] != order["price"] || live["name"] != order["name"] || !SSeconomy.is_cyberpunk_bank_online() || !guest.Adjacent(machine) || !machine.allowed(guest))
		return FALSE
	var/datum/bank_account/payer = guest.cp13_wallet()
	var/price = live["price"]
	if(!length(guest.get_empty_held_indexes()) || !payer.has_money(price) || !payer.adjust_money(-price, "Автомат · [live["name"]]"))
		return FALSE
	var/obj/item/bought = machine.dispense(product, get_turf(machine))
	if(QDELETED(bought))
		payer.adjust_money(price, "Возврат · автомат")
		return FALSE
	if(!machine.cyberpunk_business_record_sale(price, live["name"]))
		payer.adjust_money(price, "Возврат · автомат")
		return FALSE
	venue.shop.add_history("Автомат · [live["name"]] · [price] кр.")
	guest.put_in_hands(bought)
	finish_sale(bought)
	return TRUE

/mob/living/carbon/human/cyberpunk_npc
	var/datum/cp13_service_place/cp13_visit
	var/cp13_desire_at = 0
	var/cp13_patient = FALSE
	var/cp13_interest
	/// Only for unbanked city pedestrians. A new menu, venue or visit never resets this clock.
	var/tmp/cp13_allowance_at

/mob/living/carbon/human/cyberpunk_npc/proc/cp13_wallet()
	RETURN_TYPE(/datum/bank_account)
	var/datum/bank_account/wallet = get_bank_account()
	if(wallet)
		return wallet
	if(!cyberpunk_city_meal_account)
		cyberpunk_city_meal_account = new("[real_name] · личный бюджет", null, 1, FALSE)
		cyberpunk_city_meal_account.adjust_money(cyb_street_role == "wealthy" ? 500 : 100, "Личные средства")
	if(istype(src, /mob/living/carbon/human/cyberpunk_npc/bystander) && !client && !mind?.key)
		cp13_refresh_allowance(world.time)
	return cyberpunk_city_meal_account

/// Credit only the latest period. Do not accumulate missed days or cut tips and other earnings.
/mob/living/carbon/human/cyberpunk_npc/proc/cp13_refresh_allowance(now)
	if(!cp13_allowance_at)
		cp13_allowance_at = now + 30 MINUTES
		return
	if(now < cp13_allowance_at)
		return
	cp13_allowance_at += (1 + FLOOR((now - cp13_allowance_at) / (30 MINUTES), 1)) * (30 MINUTES)
	var/wealthy = cyb_street_role == "wealthy"
	var/amount = min(wealthy ? 250 : 75, (wealthy ? 500 : 100) - cyberpunk_city_meal_account.account_balance)
	if(amount > 0)
		cyberpunk_city_meal_account.adjust_money(amount, "Дневной бюджет горожанина")

/mob/living/carbon/human/cyberpunk_npc/proc/cp13_seek_service()
	if(world.time < cp13_desire_at || !length(SScyberpunk_city_ai.cp13_open_venues) || !istype(src, /mob/living/carbon/human/cyberpunk_npc/bystander) || !length(get_empty_held_indexes()) || cyb_train || cyb_station || cyberpunk_has_active_threat())
		return FALSE
	cp13_desire_at = world.time + rand(3 MINUTES, 10 MINUTES)
	if(!SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	var/had_lunch = ai_controller.blackboard[BB_CP_SCHEDULE_LUNCH_DAY] == SScyberpunk_round.cyberpunk_round_day
	var/datum/bank_account/wallet = cp13_wallet()
	if(wallet.account_balance < 1)
		return FALSE
	var/datum/cp13_service_place/best
	var/list/chosen
	var/best_score = -INFINITY
	for(var/datum/cp13_venue/venue as anything in SScyberpunk_city_ai.cp13_open_venues)
		if(!venue.opened || !venue.entrance || !venue.shop.contains_atom(venue.entrance))
			continue
		var/floors = abs(z - venue.entrance.z)
		if(floors && (floors > 2 || !istype(get_area(src), /area/cyberpunk/city) || !istype(get_area(venue.entrance), /area/cyberpunk/city)))
			continue
		var/distance = max(abs(x - venue.entrance.x), abs(y - venue.entrance.y))
		if(distance > max(22, cyb_walk_radius))
			continue
		var/cashier = venue.has_cashier()
		for(var/datum/cp13_service_place/place as anything in venue.places)
			if(place.guest || length(place.seat?.buckled_mobs) || (!place.machine && !cashier) || !place.valid())
				continue
			var/list/choices = place.machine ? place.machine.product_records : venue.menu
			for(var/key in choices)
				var/list/offer = place.machine ? place.machine_offer(key) : choices[key]
				if(!offer || offer["price"] > wallet.account_balance || (offer["clothes"] && get_item_by_slot(offer["clothes"])))
					continue
				var/kind = offer["clothes"] ? "clothes" : (offer["drink"] ? "drink" : "food")
				if(had_lunch && kind == "food")
					continue
				var/score = rand(1, 15) - distance - floors * 5 + (kind == cp13_interest ? 12 : 0)
				score += (cyb_street_role == "wealthy" ? 1 : -1) * min(25, round(offer["price"] / 5))
				if(score > best_score)
					best_score = score
					best = place
					chosen = offer
	return best?.reserve(src, chosen)
