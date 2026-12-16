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
