//CYBERPUNK CORPORATIONS - computer app, terminals and verb UI.
/obj/machinery/proc/has_cyberpunk_employee_device_access(mob/living/user, right)
	var/company
	var/clearance = right == "settings" ? CYBERPUNK_CORP_MANAGEMENT : CYBERPUNK_CORP_TECHNICAL
	var/obj/machinery/computer/corporate_terminal/legacy = src
	var/obj/machinery/modular_computer/preset/corporate_terminal/terminal = src
	var/obj/machinery/door/airlock/cyberpunk_corporate/door = src
	if(istype(legacy))
		company = legacy.corporation_id
		clearance = CYBERPUNK_CORP_MANAGEMENT
	else if(istype(terminal))
		company = terminal.corporation_id
		if(right == "use")
			clearance = CYBERPUNK_CORP_ALL_ACCESS
	else if(istype(door))
		company = get_cyberpunk_corporate_zone_company(get_area(door))
		clearance = door.clearance
	else if(cyberpunk_requires_device_key)
		company = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(src))
	if(!company)
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[company]
	if(istype(door) && clearance == CYBERPUNK_CORP_VISIT && corporation?.has_contract_visit(user))
		var/area/room = get_area(door)
		var/datum/cyb_zone/zone = room.cyb_zone_at(door.z)
		if(zone.policy != "secure")
			return TRUE
	return corporation?.has_employee_access(user, clearance) || (clearance == CYBERPUNK_CORP_MANAGEMENT && corporation?.can_represent(user))

/proc/get_cyberpunk_corporate_zone_company(area/cyberpunk/city/corporate/zone)
	return istype(zone) ? zone.cyberpunk_corporation_id : null

/obj/machinery/door/airlock/cyberpunk_corporate
	parent_type = /obj/machinery/door/airlock/glass
	cyberpunk_requires_device_key = TRUE
	var/clearance = CYBERPUNK_CORP_TECHNICAL

/obj/machinery/door/airlock/cyberpunk_corporate/visit
	clearance = CYBERPUNK_CORP_VISIT

/obj/machinery/door/airlock/cyberpunk_corporate/guest
	clearance = CYBERPUNK_CORP_GUEST

/obj/machinery/door/airlock/cyberpunk_corporate/management
	clearance = CYBERPUNK_CORP_MANAGEMENT

/obj/machinery/door/airlock/cyberpunk_corporate/allowed(mob/accessor)
	if(emergency)
		return TRUE
	if(!accessor)
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/npc = accessor
	var/company = get_cyberpunk_corporate_zone_company(get_area(src))
	if(istype(npc) && company && (npc.cyberpunk_corporation_id == company || istype(npc, /mob/living/carbon/human/cyberpunk_npc/security)))
		return TRUE
	var/mob/living/person = accessor
	return istype(person) && (person.has_cyberpunk_crypto_exact_access("government:all") || check_cyberpunk_crypto_access(person) || cyb_zone_allows_entry(person))

/obj/machinery/door/airlock/cyberpunk_corporate/requiresID()
	return TRUE

/datum/computer_file/program/corporations
	filename = "corporations"
	filedesc = "Корпорации"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	program_open_overlay = "generic"
	extended_desc = "Корпоративный реестр исследований, средств, технологий и решений."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 6
	program_icon = "building-columns"
	tgui_id = "NtosCorporations"
	var/selected_corporation_id

/// Software accepts the operator’s credentials or the workstation’s company credentials.
/obj/item/modular_computer/proc/can_install_cyberpunk_corporate_software(company, mob/user)
	if(!company)
		return FALSE
	var/obj/machinery/modular_computer/preset/corporate_terminal/workstation = loc
	if(istype(workstation) && workstation.corporation_id == company && !workstation.public_market)
		return TRUE
	var/mob/living/operator = user
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(company)
	for(var/access in list("agent", "specialist", "head"))
		var/access_id = cyberpunk_corporation_access_id(company, access)
		if(access_id && (stored_id?.has_cyberpunk_crypto_exact_access(access_id) || inserted_disk?.has_cyberpunk_crypto_exact_access(access_id)))
			return TRUE
		if(istype(operator) && access_id && (operator.has_cyberpunk_crypto_exact_access(access_id) || (operator.can_use_cyberpunk_crypto_memory() && corporation?.has_technical_policy_access(operator, access))))
			return TRUE
	return FALSE

/datum/computer_file/program/corporations/ui_data(mob/user)
	var/list/data = cyberpunk_corporations_ui_data(user, selected_corporation_id)
	var/mob/living/employee = user
	var/list/available = list()
	if(istype(employee))
		for(var/company in SScyberpunk_corporations.cyberpunk_corporations)
			var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[company]
			if(corporation.has_employee_access(employee, CYBERPUNK_CORP_ALL_ACCESS))
				available += list(list("id" = company, "name" = corporation.name, "installed" = !!computer.find_file_by_name("corp_catalog_[company]"), "canInstall" = !corporation.reorganized || computer.can_install_cyberpunk_corporate_software(company, employee)))
	data["availableCatalogs"] = available
	return data

/obj/item/modular_computer/proc/desktop_corporate_store(mob/living/employee)
	var/list/entries = list()
	if(!isliving(employee))
		return entries
	for(var/company in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(company)
		if(!corporation?.has_employee_access(employee, CYBERPUNK_CORP_ALL_ACCESS))
			continue
		var/authorized = !corporation.reorganized || can_install_cyberpunk_corporate_software(company, employee)
		for(var/datum/computer_file/program/app as anything in cyberpunk_corporate_app_types(company))
			entries += list(list(
				"id" = "[app]",
				"company" = company,
				"publisher" = corporation.name,
				"name" = initial(app.filedesc),
				"category" = initial(app.downloader_category),
				"icon" = initial(app.program_icon),
				"description" = initial(app.extended_desc),
				"size" = initial(app.size),
				"installed" = !!find_file_by_name(cyberpunk_corporate_app_filename(app, company)),
				"authorized" = authorized,
			))
	return entries

/obj/item/modular_computer/proc/desktop_install_corporate_app(mob/living/employee, company, app)
	if(!isliving(employee) || !istext(company) || !istext(app))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(company)
	if(!corporation?.has_employee_access(employee, CYBERPUNK_CORP_ALL_ACCESS) || (corporation.reorganized && !can_install_cyberpunk_corporate_software(company, employee)))
		return FALSE
	return install_cyberpunk_corporate_app(employee, company, text2path(app))

/obj/item/modular_computer/proc/install_cyberpunk_corporate_app(mob/living/employee, company, program_type)
	if(!(program_type in cyberpunk_corporate_app_types(company)))
		return FALSE
	var/datum/computer_file/program/program = new program_type
	var/datum/computer_file/program/corporate_suite/suite_app = program
	var/datum/computer_file/program/corporate_research/research_app = program
	if(istype(suite_app))
		suite_app.bind_corporation(company)
	else if(istype(research_app) && cyberpunk_reorganized_corporations())
		research_app.bind_research_corporation(company)
	if(program.can_run(employee, downloading = TRUE) && store_file(program, employee))
		return TRUE
	qdel(program)
	to_chat(employee, span_warning("Установка недоступна. Проверьте допуск, свободное место и установленные программы."))
	return TRUE

/datum/computer_file/program/corporations/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		selected_corporation_id = params["corporation_id"]
		return TRUE
	if(action == "install_corporate_catalog")
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(params["corporation_id"])
		var/mob/living/employee = ui.user
		if(!corporation?.has_employee_access(employee, CYBERPUNK_CORP_ALL_ACCESS))
			return FALSE
		if(corporation.reorganized && !computer.can_install_cyberpunk_corporate_software(corporation.id, employee))
			to_chat(employee, span_warning("Для скачивания нужен допуск этой корпорации."))
			return TRUE
		var/datum/computer_file/program/corporate_suite/catalog/catalog = new
		catalog.bind_corporation(corporation.id)
		if(!computer.store_file(catalog, employee))
			qdel(catalog)
			to_chat(employee, span_warning("Каталог уже установлен или на диске мало места."))
		return TRUE
	return cyberpunk_corporations_ui_act(action, params, ui.user)

/datum/computer_file/program/corporate_suite
	filename = "corp_management"
	filedesc = "Управление"
	downloader_category = "Управление"
	extended_desc = "Состояние корпорации, услуги, эдикты и обеспечение."
	program_flags = NONE
	can_run_on_flags = PROGRAM_ALL
	program_icon = "building-columns"
	size = 2
	tgui_id = "NtosCorporations"
	var/corporation_id
	var/section = "management"
	var/clearance = CYBERPUNK_CORP_TECHNICAL | CYBERPUNK_CORP_MANAGEMENT

/datum/computer_file/program/corporate_suite/proc/bind_corporation(company)
	corporation_id = company
	filename = "[initial(filename)]_[company]"

/datum/computer_file/program/corporate_suite/clone()
	var/datum/computer_file/program/corporate_suite/copy = ..()
	copy.corporation_id = corporation_id
	return copy

/datum/computer_file/program/corporate_suite/can_store_file(obj/item/modular_computer/potential_host, mob/user)
	return ..() && (!cyberpunk_reorganized_corporations() || potential_host.can_install_cyberpunk_corporate_software(corporation_id, user))

/datum/computer_file/program/corporate_suite/can_run(mob/user, loud = FALSE, access_to_check, downloading = FALSE, list/access)
	var/mob/living/employee = user
	if(!istype(employee) || !corporation_id)
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(section == "personnel")
		return !!corporation?.personnel_clearance(employee)
	var/obj/machinery/modular_computer/preset/corporate_terminal/workstation = computer?.loc
	if(istype(workstation) && workstation.corporation_id == corporation_id && !corporation?.payroll_enabled)
		return FALSE
	return corporation?.has_employee_access(employee, clearance)

/datum/computer_file/program/corporate_suite/ui_assets(mob/user)
	. = ..()
	if(section == "management" && cyberpunk_city_staff_enabled())
		. = (. || list()) + get_asset_datum(/datum/asset/simple/cyberpunk_dispatch_maps)

/datum/computer_file/program/corporate_suite/ui_data(mob/user)
	var/list/data = list("programSection" = section, "corporations" = list(), "accessDenied" = TRUE)
	if(!can_run(user))
		return data
	var/mob/living/employee = user
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	data = cyberpunk_corporations_ui_data(user, corporation_id, corporation_id)
	data["programSection"] = section
	if((section == "personnel" || section == "management") && corporation.personnel_clearance(employee))
		data["hireCandidates"] = corporation.get_hire_candidates(employee, computer)
	switch(section)
		if("management")
			data["supplyVendors"] = corporation.get_supply_vendors_ui()
			data["canManageSupply"] = corporation.can_represent(employee)
			data["staffDispatch"] = cyb_staff_dispatch_ui_data(user, corporation_id)
			var/obj/machinery/workstation = computer?.loc
			data["miningFlight"] = workstation?.get_cyberpunk_mining_flight_ui(employee)
		if("contracts")
			data["recipientOptions"] = SSeconomy.get_cyberpunk_contract_recipient_options()
			var/list/gear = list()
			for(var/obj/item/item as anything in employee.get_all_gear())
				if((item.item_flags & ABSTRACT) || item.cyberpunk_contract_id)
					continue
				var/obj/item/stack/stack = item
				gear += list(list("ref" = REF(item), "name" = item.declent_ru(), "type" = "[item.type]", "amount" = istype(stack) ? stack.get_amount() : 1, "tier" = item.get_cyberpunk_item_tier(), "supportsCondition" = cyberpunk_contract_item_has_condition(item)))
			data["reservableItems"] = gear
		if("orders")
			var/obj/machinery/market = corporation.get_corporate_workstation()
			if(market?.cyberpunk_corporate_trade_terminal_ready(corporation))
				data["externalTrade"] = market.get_external_trade_offer(employee)
				data["canManageTrade"] = market.can_access_external_trade(employee, corporation)
		if("catalog")
			var/list/apps = list()
			for(var/datum/computer_file/program/program as anything in cyberpunk_corporate_app_types(corporation_id))
				var/filename_to_check = cyberpunk_corporate_app_filename(program, corporation_id)
				var/datum/computer_file/installed = computer.find_file_by_name(filename_to_check)
				apps += list(list("id" = "[program]", "name" = initial(program.filedesc), "installed" = !!installed))
			data["corporateApps"] = apps
			data["corporateSoftwareKey"] = !corporation.reorganized || computer.can_install_cyberpunk_corporate_software(corporation_id, employee)
	return data

/datum/computer_file/program/corporate_suite/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/employee = ui.user
	if(!can_run(employee))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	params["corporation_id"] = corporation_id
	if(action in list("hire_employee", "set_employee_wage", "set_employee_access", "remove_employee", "employee_bonus", "toggle_payroll"))
		if((section != "personnel" && section != "management") || !corporation.personnel_clearance(employee))
			return FALSE
		return cyberpunk_corporations_ui_act(action, params, employee, null, computer)
	switch(section)
		if("personnel")
			return FALSE
		if("management")
			if(action == "staff_dispatch")
				return cyb_staff_dispatch_ui_act(employee, corporation_id, params)
			if(action == "call_mining_flight")
				var/obj/machinery/workstation = computer?.loc
				return workstation?.call_cyberpunk_mining_flight(employee)
			if(!(action in list("project_place", "project_use", "project_beacon", "buy_level_upgrade", "choose_edict", "subscription_price", "cashback_toggle", "security_services", "subscribe", "request_service", "toggle_service_auto", "complete_service_request", "cancel_service_request", "outsource_service_request", "use_service_chip", "supply_toggle", "supply_auto_toggle", "supply_order", "clear_cargo_tracking")))
				return FALSE
		if("technology")
			if(!(action in list("unlock_technology", "submit_experiment", "convert_data", "exchange_research", "invest_foreign_tech")))
				return FALSE
		if("contracts")
			if(action == "picker_search")
				return cyberpunk_picker_search(ui, params)
			if(action == "create")
				var/datum/cyberpunk_contract/contract = SSeconomy.create_cyberpunk_contract(employee, params, corporation)
				to_chat(employee, contract ? span_notice("Контракт №[contract.id] опубликован.") : span_warning("Контракт не опубликован. Проверьте поля и баланс корпорации."))
				return TRUE
			if(action in list("cancel_corporate_contract", "confirm_corporate_contract", "collect_submitted_resources"))
				var/datum/cyberpunk_contract/contract = SSeconomy.cyberpunk_contracts["[params["contract_id"]]"]
				if(!contract || contract.source_corporation != corporation_id)
					return FALSE
				if(action == "cancel_corporate_contract")
					return contract.cancel(employee)
				if(action == "collect_submitted_resources")
					return contract.collect_submitted_resources(employee)
				if(contract.creator_confirm_required && contract.can_confirm_completion(employee))
					return contract.complete_with_resource_delivery("corporate representative confirmed completion")
				return FALSE
			if(action != "pay_corporate_taxes")
				return FALSE
		if("orders")
			var/obj/machinery/market = corporation.get_corporate_workstation()
			if(!market?.can_access_external_trade(employee, corporation))
				return FALSE
			if(action == "picker_search")
				return market.search_external_trade(ui, params)
			if(action in list("external_import", "external_export"))
				return market.handle_external_trade(action, params, employee)
			return FALSE
		if("catalog")
			return action == "install_corporate_app" && istext(params["app"]) && computer.install_cyberpunk_corporate_app(employee, corporation_id, text2path(params["app"]))
	return cyberpunk_corporations_ui_act(action, params, employee, null, computer)

/datum/computer_file/program/corporate_suite/personnel
	filename = "corp_personnel"
	filedesc = "Управление доступами"
	program_icon = "id-card"
	section = "personnel"

/datum/computer_file/program/corporate_suite/technology
	filename = "corp_technology"
	filedesc = "Технологии"
	downloader_category = PROGRAM_CATEGORY_SCIENCE
	program_icon = "flask"
	section = "technology"

/datum/computer_file/program/corporate_suite/orders
	filename = "corp_orders"
	filedesc = "Корпоративная доставка"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	extended_desc = "Отслеживание корпоративных поставок. Закупки и продажи доступны представителю."
	program_icon = "truck"
	section = "orders"
	clearance = CYBERPUNK_CORP_TECHNICAL | CYBERPUNK_CORP_MANAGEMENT

/datum/computer_file/program/corporate_market
	filename = "public_market"
	filedesc = "Внешний рынок"
	program_icon = "truck"
	tgui_id = "NtosCorporations"
	program_flags = NONE
	can_run_on_flags = PROGRAM_ALL

/datum/computer_file/program/corporate_market/can_store_file(obj/item/modular_computer/potential_host)
	var/obj/machinery/modular_computer/preset/corporate_terminal/market = potential_host.loc
	return istype(market) && market.public_market

/datum/computer_file/program/corporate_market/ui_data(mob/user)
	var/obj/machinery/modular_computer/preset/corporate_terminal/market = computer?.loc
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(market?.corporation_id)
	if(!market?.can_access_external_trade(user, company))
		return list("accessDenied" = TRUE)
	return list("externalTrade" = market.get_external_trade_offer(user))

/datum/computer_file/program/corporate_market/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/obj/machinery/modular_computer/preset/corporate_terminal/market = computer?.loc
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(market?.corporation_id)
	if(!market?.can_access_external_trade(ui.user, company))
		return FALSE
	if(action == "picker_search")
		return market.search_external_trade(ui, params)
	if(action in list("external_import", "external_export"))
		return market.handle_external_trade(action, params, ui.user)
	return FALSE

/datum/computer_file/program/corporate_suite/contracts
	filename = "corp_contracts"
	filedesc = "Корпоративные контракты"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	program_icon = "file-contract"
	section = "contracts"

/datum/computer_file/program/corporate_suite/catalog
	filename = "corp_catalog"
	filedesc = "Корпоративное ПО"
	program_icon = "download"
	section = "catalog"
	clearance = CYBERPUNK_CORP_ALL_ACCESS

/proc/cyberpunk_corporate_app_filename(datum/computer_file/program/app, company)
	var/filename = initial(app.filename)
	if(ispath(app, /datum/computer_file/program/corporate_suite) || (cyberpunk_reorganized_corporations() && ispath(app, /datum/computer_file/program/corporate_research)))
		return "[filename]_[company]"
	return filename

/proc/cyberpunk_corporate_app_types(company)
	var/list/apps = list(
		/datum/computer_file/program/corporate_suite,
		/datum/computer_file/program/corporate_suite/personnel,
		/datum/computer_file/program/corporate_suite/technology,
		/datum/computer_file/program/corporate_suite/orders,
		/datum/computer_file/program/corporate_suite/contracts,
	)
	if(cyberpunk_reorganized_corporations())
		apps += cp13_research_programs(company)
		return apps
	switch(company)
		if(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)
			apps += list(/datum/computer_file/program/corporate_research/benn_dr_mario, /datum/computer_file/program/corporate_research/benn_triple_town, /datum/computer_file/program/corporate_research/benn_research)
		if(CYBERPUNK_CORP_RYAZNOV)
			apps += list(/datum/computer_file/program/corporate_research/ryaznov_pipe_mania, /datum/computer_file/program/corporate_research/ryaznov_robozzle, /datum/computer_file/program/corporate_research/ryaznov_research)
		if(CYBERPUNK_CORP_STARLIGHT)
			apps += list(/datum/computer_file/program/corporate_research/starlight_minesweeper, /datum/computer_file/program/corporate_research/starlight_papers, /datum/computer_file/program/corporate_research/starlight_research)
		if(CYBERPUNK_CORP_HO_SHI, CYBERPUNK_CORP_BLACKROCK)
			apps += /datum/computer_file/program/corporate_research
	return apps

/// Both the modular software store and standalone terminals use this roster.
/proc/cp13_research_programs(company)
	switch(company)
		if(CYBERPUNK_CORP_BENN)
			return list(/datum/computer_file/program/corporate_research/benn_triple_town, /datum/computer_file/program/corporate_research/benn_finance, /datum/computer_file/program/corporate_research)
		if(CYBERPUNK_CORP_RYAZNOV)
			return list(/datum/computer_file/program/corporate_research/ryaznov_pipe_mania, /datum/computer_file/program/corporate_research/ryaznov_robozzle, /datum/computer_file/program/corporate_research)
		if(CYBERPUNK_CORP_STARLIGHT)
			return list(/datum/computer_file/program/corporate_research/starlight_papers, /datum/computer_file/program/corporate_research/starlight_minesweeper, /datum/computer_file/program/corporate_research)
		if(CYBERPUNK_CORP_MEDICAL)
			return list(/datum/computer_file/program/corporate_research/medical_sync, /datum/computer_file/program/corporate_research/benn_dr_mario, /datum/computer_file/program/corporate_research)
	return list()

/// Derive the direction index from the apps. Unknown / joint directions use general processing.
/proc/cp13_study_by_direction(direction)
	var/static/list/by_direction
	if(!by_direction)
		by_direction = list()
		for(var/datum/computer_file/program/corporate_research/program as anything in subtypesof(/datum/computer_file/program/corporate_research))
			if(!initial(program.primary_direction))
				continue
			by_direction[initial(program.primary_direction)] = program
			by_direction[initial(program.secondary_direction)] = program
	return by_direction[direction] || /datum/computer_file/program/corporate_research

/datum/cyberpunk_corporation
	var/datum/weakref/workstation_ref
	/// Shared by installations, keyed by employee mind and game, never by device or difficulty.
	var/list/study_cooldowns = list()

/datum/cyberpunk_corporation/proc/get_corporate_workstation()
	return workstation_ref?.resolve()

/datum/computer_file/program/corporate_research
	filename = "corp_research"
	filedesc = "Обработка исследований"
	downloader_category = PROGRAM_CATEGORY_SCIENCE
	extended_desc = "Находите ошибки в отчётах. Каждое попадание приносит одно очко исследования."
	program_flags = NONE
	can_run_on_flags = PROGRAM_ALL
	program_open_overlay = "generic"
	program_icon = "flask"
	tgui_id = "CyberpunkCorporateMinigame"
	always_update_ui = TRUE
	var/corporation_id = CYBERPUNK_CORP_BENN
	var/data_type
	var/game_id = "research"
	var/primary_direction
	var/secondary_direction
	/// Short tasks award 20/30/40, longer tasks 36/54/72.
	var/base_reward = 1
	var/datum/cyberpunk_corporate_minigame/session

/datum/computer_file/program/corporate_research/New()
	. = ..()
	var/access_id = cyberpunk_corporation_access_id(corporation_id, "specialist")
	if(access_id)
		run_access = list(access_id)

/datum/computer_file/program/corporate_research/proc/bind_research_corporation(company)
	corporation_id = company
	run_access = list(cyberpunk_corporation_access_id(corporation_id, "specialist"))
	if(cyberpunk_reorganized_corporations())
		filename = "[initial(filename)]_[company]"
		data_type = null

/datum/computer_file/program/corporate_research/clone(rename = FALSE)
	var/datum/computer_file/program/corporate_research/copy = ..()
	copy.corporation_id = corporation_id
	copy.data_type = data_type
	copy.run_access = run_access?.Copy()
	return copy

/datum/computer_file/program/corporate_research/can_store_file(obj/item/modular_computer/potential_host, mob/user)
	return ..() && (!cyberpunk_reorganized_corporations() || potential_host.can_install_cyberpunk_corporate_software(corporation_id, user))

/datum/computer_file/program/corporate_research/can_run(mob/user, loud = FALSE, access_to_check, downloading = FALSE, list/access)
	var/mob/living/living_user = user
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	var/obj/machinery/modular_computer/preset/corporate_terminal/research_host = computer?.loc
	if(istype(research_host) && research_host.corporation_id == corporation_id && !corporation?.payroll_enabled)
		return FALSE
	if(corporation?.has_employee_access(living_user, CYBERPUNK_CORP_TECHNICAL | CYBERPUNK_CORP_MANAGEMENT))
		return TRUE
	if(corporation?.reorganized)
		return FALSE
	var/obj/machinery/modular_computer/preset/corporate_terminal/terminal = computer?.loc
	if(istype(terminal) && istype(living_user) && terminal.corporation_id == corporation_id && terminal.cyberpunk_requires_device_key)
		return terminal.check_cyberpunk_crypto_access(living_user)
	var/access_id = cyberpunk_corporation_access_id(corporation_id, "specialist")
	if(istype(living_user) && living_user.has_cyberpunk_crypto_access(access_id))
		return TRUE
	return ..()

/datum/computer_file/program/corporate_research/on_start(mob/living/user)
	. = ..()
	if(!.)
		return FALSE
	QDEL_NULL(session)
	session = new(src, user, game_id)
	return TRUE

/datum/computer_file/program/corporate_research/kill_program(mob/user)
	QDEL_NULL(session)
	return ..()

/datum/computer_file/program/corporate_research/proc/can_use_minigame(mob/living/user)
	if(!istype(user) || QDELETED(computer) || !computer.Adjacent(user))
		return FALSE
	return can_run(user, FALSE)

/datum/computer_file/program/corporate_research/ui_data(mob/user)
	if(!session || session.owner != user)
		QDEL_NULL(session)
		session = new(src, user, game_id)
	return session.ui_data(user)

/datum/computer_file/program/corporate_research/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!session || session.owner != ui.user)
		return FALSE
	return session.ui_act(action, params, ui, state)

/datum/computer_file/program/corporate_research/benn_finance
	filename = "benn_finance"
	filedesc = "Финансовый след"
	downloader_category = PROGRAM_CATEGORY_GAMES
	program_icon = "money-bill-transfer"
	corporation_id = CYBERPUNK_CORP_BENN
	game_id = "finance"
	primary_direction = "Защита информации"
	secondary_direction = "Разведка и маскировка"
	base_reward = 36
	extended_desc = "Проследите переводы и найдите конечного получателя."

/datum/computer_file/program/corporate_research/medical_sync
	filename = "medical_sync"
	filedesc = "Синхронизация"
	downloader_category = PROGRAM_CATEGORY_GAMES
	program_icon = "heart-pulse"
	corporation_id = CYBERPUNK_CORP_MEDICAL
	game_id = "sync"
	primary_direction = "Генетика"
	secondary_direction = "Биотехнологии"
	base_reward = 20
	extended_desc = "Настройте сигналы по эталону и удержите совпадение."

/datum/computer_file/program/corporate_research/benn_dr_mario
	filename = "benn_dr_mario"
	filedesc = "Dr. Mario"
	downloader_category = PROGRAM_CATEGORY_GAMES
	corporation_id = CYBERPUNK_CORP_BENN
	data_type = "bio"
	game_id = "dr_mario"
	primary_direction = "Медицина"
	secondary_direction = "Фармацевтика"
	base_reward = 36
	extended_desc = "Собирайте одноцветные линии из капсул."

/datum/computer_file/program/corporate_research/benn_triple_town
	filename = "benn_triple_town"
	filedesc = "Triple Town"
	downloader_category = PROGRAM_CATEGORY_GAMES
	corporation_id = CYBERPUNK_CORP_BENN
	data_type = "bio"
	game_id = "triple_town"
	primary_direction = "Сеть"
	secondary_direction = "Нейротехнологии"
	base_reward = 20
	extended_desc = "Объединяйте группы одинаковых объектов."

/datum/computer_file/program/corporate_research/benn_research
	filename = "benn_research"
	filedesc = "Benn: Research"
	corporation_id = CYBERPUNK_CORP_BENN
	data_type = "bio"
	game_id = "research"

/datum/computer_file/program/corporate_research/ryaznov_pipe_mania
	filename = "ryaznov_pipe_mania"
	filedesc = "Pipe Mania"
	downloader_category = PROGRAM_CATEGORY_GAMES
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	data_type = "engineering"
	game_id = "pipe_mania"
	primary_direction = "Энергетика"
	secondary_direction = "Вооружение"
	base_reward = 20
	extended_desc = "Замкните линию питания поворотом секций."

/datum/computer_file/program/corporate_research/ryaznov_robozzle
	filename = "ryaznov_robozzle"
	filedesc = "RoboZZle"
	downloader_category = PROGRAM_CATEGORY_GAMES
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	data_type = "engineering"
	game_id = "robozzle"
	primary_direction = "Робототехника"
	secondary_direction = "Защитные системы"
	base_reward = 36
	extended_desc = "Составьте программу для сбора всех звёзд."

/datum/computer_file/program/corporate_research/ryaznov_research
	filename = "ryaznov_research"
	filedesc = "Ryaznov: Research"
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	data_type = "engineering"
	game_id = "research"

/datum/computer_file/program/corporate_research/starlight_minesweeper
	filename = "starlight_minesweeper"
	filedesc = "Сапёр"
	downloader_category = PROGRAM_CATEGORY_GAMES
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	data_type = "market"
	game_id = "minesweeper"
	primary_direction = "Материаловедение"
	secondary_direction = "Прикладная физика"
	base_reward = 36
	extended_desc = "Откройте безопасные участки поля."

/datum/computer_file/program/corporate_research/starlight_papers
	filename = "starlight_papers"
	filedesc = "Papers, Please"
	downloader_category = PROGRAM_CATEGORY_GAMES
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	data_type = "market"
	game_id = "papers_please"
	primary_direction = "Логистика и добыча"
	secondary_direction = "Машиностроение"
	base_reward = 20
	extended_desc = "Проверьте заявки на поставку и условия сделки."

/datum/computer_file/program/corporate_research/starlight_research
	filename = "starlight_research"
	filedesc = "Starlight: Research"
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	data_type = "market"
	game_id = "research"

/obj/machinery/modular_computer/preset/corporate_terminal
	name = "corporate research terminal"
	desc = "A restricted corporate computer with preloaded management and research software."
	starting_programs = list()
	var/corporation_id = CYBERPUNK_CORP_BENN
	var/corp_manufacturer = "Benn"
	var/public_market = FALSE
	var/research_only = FALSE

/obj/machinery/modular_computer/preset/corporate_terminal/Initialize(mapload)
	if(!public_market && !length(req_access) && !length(req_one_access))
		req_access = list(cyberpunk_corporation_access_id(corporation_id, "specialist"))
	. = ..()
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(corporation && !public_market && !research_only && corporation_id != CYBERPUNK_CORP_GOVERNMENT && !corporation.get_corporate_workstation())
		corporation.workstation_ref = WEAKREF(src)
	register_cyberpunk_service_source()
	if(public_market && corporation)
		name = "терминал внешних заказов [corporation.name]"
	if(public_market || corporation_id == CYBERPUNK_CORP_GOVERNMENT)
		return
	for(var/program_path in cyberpunk_corporate_app_types(corporation_id) + list(/datum/computer_file/program/corporate_suite/catalog))
		if(research_only && !ispath(program_path, /datum/computer_file/program/corporate_research))
			continue
		var/datum/computer_file/program/program = new program_path
		var/datum/computer_file/program/corporate_suite/suite_app = program
		if(istype(suite_app))
			suite_app.bind_corporation(corporation_id)
		var/datum/computer_file/program/corporate_research/research_app = program
		if(istype(research_app))
			research_app.bind_research_corporation(corporation_id)
		if(!cpu.store_file(program))
			qdel(program)

/obj/machinery/modular_computer/preset/corporate_terminal/benn
	name = "корпоративный компьютер Бэнь"
	circuit = /obj/item/circuitboard/computer/corporate_terminal/benn

/obj/machinery/modular_computer/preset/corporate_terminal/research
	name = "корпоративный компьютер исследований Бэнь"
	research_only = TRUE
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/benn

/obj/machinery/modular_computer/preset/corporate_terminal/research/ryaznov
	name = "корпоративный компьютер исследований Рязнова"
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	corp_manufacturer = "Ryaznov"
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/ryaznov

/obj/machinery/modular_computer/preset/corporate_terminal/research/field_medical
	name = "Терминал исследований Кримсон Тим"
	corporation_id = CYBERPUNK_CORP_MEDICAL
	corp_manufacturer = CYBERPUNK_CORP_MEDICAL
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/field_medical

/obj/machinery/modular_computer/preset/corporate_terminal/research/starlight
	name = "корпоративный компьютер исследований Старлайт"
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	corp_manufacturer = "Starlight"
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/starlight

/obj/machinery/modular_computer/preset/corporate_terminal/external_market
	name = "терминал внешних заказов Бэнь"
	desc = "Заказы с внешнего рынка за счёт покупателя."
	public_market = TRUE
	cyberpunk_public_access = TRUE
	starting_programs = list(/datum/computer_file/program/corporate_market)

/obj/machinery/modular_computer/preset/corporate_terminal/external_market/starlight
	name = "терминал внешних заказов Старлайт"
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	corp_manufacturer = "Starlight"

/obj/machinery/modular_computer/preset/corporate_terminal/external_market/ryaznov
	name = "терминал внешних заказов Рязнова"
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	corp_manufacturer = "Ryaznov"

/obj/machinery/modular_computer/preset/corporate_terminal/ryaznov
	name = "корпоративный компьютер Рязнова"
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	corp_manufacturer = "Ryaznov"
	circuit = /obj/item/circuitboard/computer/corporate_terminal/ryaznov

/obj/machinery/modular_computer/preset/corporate_terminal/starlight
	name = "корпоративный компьютер Старлайт"
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	corp_manufacturer = "Starlight"
	circuit = /obj/item/circuitboard/computer/corporate_terminal/starlight

/obj/machinery/modular_computer/preset/corporate_terminal/government
	name = "компьютер городского совета"
	desc = "Терминал для управления городскими сборами и голосования."
	corporation_id = CYBERPUNK_CORP_GOVERNMENT
	corp_manufacturer = "Government"
	light_color = COLOR_RED
	req_one_access = list("city:council", "government:all")
	circuit = /obj/item/circuitboard/computer/corporate_terminal/government
	starting_programs = list(/datum/computer_file/program/cyberpunk_council)

/datum/computer_file/program/cyberpunk_council
	filename = "city_council"
	filedesc = "Городской совет"
	program_icon = "landmark"
	tgui_id = "NtosCorporations"
	program_flags = NONE
	can_run_on_flags = PROGRAM_ALL

/datum/computer_file/program/cyberpunk_council/can_store_file(obj/item/modular_computer/potential_host)
	return istype(potential_host.loc, /obj/machinery/modular_computer/preset/corporate_terminal/government)

/datum/computer_file/program/cyberpunk_council/can_run(mob/user, loud = FALSE, access_to_check, downloading = FALSE, list/access)
	var/obj/machinery/modular_computer/preset/corporate_terminal/government/terminal = computer?.loc
	return isliving(user) && istype(terminal) && terminal.is_operational

/datum/computer_file/program/cyberpunk_council/proc/has_council_access(mob/user)
	var/datum/cyberpunk_corporation/city = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_GOVERNMENT)
	return city && (city.can_manage(user) || city.can_vote_council(user))

/datum/computer_file/program/cyberpunk_council/ui_assets(mob/user)
	. = ..()
	if(cyb_can_dispatch_staff(user, null))
		. = (. || list()) + get_asset_datum(/datum/asset/simple/cyberpunk_dispatch_maps)

/datum/computer_file/program/cyberpunk_council/ui_data(mob/user)
	if(!can_run(user) || !has_council_access(user))
		return list(
			"accessDenied" = TRUE,
			"accessDeniedReason" = "Для работы в городском совете нужен допуск совета или право голоса.",
		)
	var/list/data = cyberpunk_corporations_ui_data(user, CYBERPUNK_CORP_GOVERNMENT, CYBERPUNK_CORP_GOVERNMENT, computer.loc)
	data["staffDispatch"] = cyb_staff_dispatch_ui_data(user, null)
	return data

/datum/computer_file/program/cyberpunk_council/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!can_run(ui.user) || !has_council_access(ui.user))
		return FALSE
	if(action == "staff_dispatch")
		return cyb_staff_dispatch_ui_act(ui.user, null, params)
	params["corporation_id"] = CYBERPUNK_CORP_GOVERNMENT
	return cyberpunk_corporations_ui_act(action, params, ui.user, computer.loc)

/// Field dispatch grants no access to the council's accounts, votes or other commands.
/datum/computer_file/program/cyberpunk_patrol
	filename = "city_patrol"
	filedesc = "Городской патруль"
	program_icon = "shield-halved"
	tgui_id = "NtosCorporations"
	program_flags = NONE
	can_run_on_flags = PROGRAM_ALL

/datum/computer_file/program/cyberpunk_patrol/can_run(mob/user, loud = FALSE, access_to_check, downloading = FALSE, list/access)
	return cyb_can_dispatch_staff(user, null)

/datum/computer_file/program/cyberpunk_patrol/ui_assets(mob/user)
	. = ..()
	if(can_run(user))
		. = (. || list()) + get_asset_datum(/datum/asset/simple/cyberpunk_dispatch_maps)

/datum/computer_file/program/cyberpunk_patrol/ui_data(mob/user)
	if(!can_run(user))
		return list("accessDenied" = TRUE, "accessDeniedReason" = "Нет допуска к городской диспетчерской.")
	return list("programSection" = "patrol", "staffDispatch" = cyb_staff_dispatch_ui_data(user, null))

/datum/computer_file/program/cyberpunk_patrol/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action != "staff_dispatch" || !can_run(ui.user))
		return
	return cyb_staff_dispatch_ui_act(ui.user, null, params)

/obj/machinery/computer/corporate_terminal
	name = "корпоративный терминал"
	desc = "Закрытый корпоративный терминал исследований и решений."
	icon_screen = "rdcomp"
	icon_keyboard = "tech_key"
	light_color = LIGHT_COLOR_BLUE
	circuit = /obj/item/circuitboard/computer/corporate_terminal
	var/corporation_id = "benn"
	var/corp_manufacturer = "Benn"

/obj/machinery/computer/corporate_terminal/Initialize(mapload)
	. = ..()
	register_cyberpunk_service_source()
	var/access_id = corporation_id == "government" ? cyberpunk_corporation_access_id(corporation_id) : cyberpunk_corporation_access_id(corporation_id, "head")
	if(access_id)
		req_one_access = list(access_id, "government:all")
		if(corporation_id != CYBERPUNK_CORP_GOVERNMENT)
			req_one_access += "corp:heads"

/obj/machinery/computer/corporate_terminal/attack_hand(mob/user, list/modifiers)
	var/mob/living/living_user = user
	if(!istype(living_user) || !has_cyberpunk_crypto_access(living_user))
		to_chat(user, span_warning("[src] rejects your cryptokey handshake."))
		return TRUE
	ui_interact(user)
	return TRUE

/obj/machinery/computer/corporate_terminal/ui_assets(mob/user)
	. = ..()
	if(cyberpunk_city_staff_enabled())
		. = (. || list()) + get_asset_datum(/datum/asset/simple/cyberpunk_dispatch_maps)

/obj/machinery/computer/corporate_terminal/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/employee = user
	if(!istype(employee) || !has_cyberpunk_crypto_access(employee))
		return
	. = ..()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosCorporations", name)
		ui.open()

/obj/machinery/computer/corporate_terminal/ui_data(mob/user)
	var/list/data = cyberpunk_corporations_ui_data(user, corporation_id, corporation_id, src)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	var/mob/living/trader = user
	if(can_access_external_trade(trader, corporation))
		data["externalTrade"] = get_external_trade_offer(trader)
	if(corporation_id && corporation_id != CYBERPUNK_CORP_GOVERNMENT)
		data["staffDispatch"] = cyb_staff_dispatch_ui_data(user, corporation_id)
		data["miningFlight"] = get_cyberpunk_mining_flight_ui(trader)
		data["hireCandidates"] = corporation?.get_hire_candidates(trader, src)
		if(corporation?.has_technical_policy_access(trader, "head"))
			data["supplyVendors"] = corporation.get_supply_vendors_ui()
			data["canManageSupply"] = TRUE
	return data

/obj/machinery/computer/corporate_terminal/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	params["corporation_id"] = corporation_id
	if(action == "call_mining_flight")
		return call_cyberpunk_mining_flight(ui.user)
	if(action == "staff_dispatch" && corporation_id && corporation_id != CYBERPUNK_CORP_GOVERNMENT)
		if(is_operational && ui.user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
			cyb_staff_dispatch_ui_act(ui.user, corporation_id, params)
		return TRUE
	if(action == "select")
		return TRUE
	if(action in list("picker_search", "external_import", "external_export") && !ui.user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE
	if(action == "picker_search")
		var/datum/cyberpunk_corporation/market = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		if(can_access_external_trade(ui.user, market))
			return search_external_trade(ui, params)
		return FALSE
	if(action == "external_import" || action == "external_export")
		return handle_external_trade(action, params, ui.user)
	return cyberpunk_corporations_ui_act(action, params, ui.user, src, src)

/obj/machinery/proc/handle_external_trade(action, list/params, mob/living/trader)
	if(is_cyberpunk_public_market())
		return handle_personal_external_trade(action, params, trader)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(get_cyberpunk_market_company())
	if(!can_access_external_trade(trader, corporation))
		return FALSE
	var/quantity = text2num("[params["quantity"]]")
	var/price = text2num("[params["price"]]")
	var/success = action == "external_import" ? order_external_import(corporation, params["item"], quantity, price, trader) : sell_external_export(corporation, trader, params["item"], quantity, price)
	if(action == "external_import")
		to_chat(trader, success ? span_notice("Заказ оплачен со счёта корпорации. Ящик доставит грузовой АВИ.") : span_warning("Заказ не принят. Проверь котировку, бюджет и посадочную площадку АВИ."))
	else
		to_chat(trader, success ? span_notice("Товар отправлен за город. Выручка зачислена корпорации.") : span_warning("Продажа не прошла. Проверь котировку и количество товара в инвентаре."))
	return TRUE

/obj/machinery/proc/can_access_external_trade(mob/living/user, datum/cyberpunk_corporation/corporation)
	if(is_cyberpunk_public_market())
		return istype(user) && corporation && is_operational && anchored && isturf(loc) && !is_area_virtual(get_area(src)) && user.can_perform_action(src, FORBID_TELEKINESIS_REACH)
	return istype(user) && cyberpunk_corporate_trade_terminal_ready(corporation) && corporation.can_manage(user)

/obj/machinery/proc/cyberpunk_corporate_trade_terminal_ready(datum/cyberpunk_corporation/corporation)
	return corporation && !corporation.hidden && is_operational && anchored && isturf(loc) && !is_area_virtual(get_area(src)) && get_cyberpunk_market_company() == corporation.id

/obj/machinery/proc/is_cyberpunk_public_market()
	var/obj/machinery/modular_computer/preset/corporate_terminal/workstation = src
	return (istype(workstation) && workstation.public_market) || istype(src, /obj/machinery/computer/corporate_terminal/external_market)

/obj/machinery/proc/get_cyberpunk_market_company()
	return null

/obj/machinery/computer/corporate_terminal/get_cyberpunk_market_company()
	return corporation_id

/obj/machinery/modular_computer/preset/corporate_terminal/get_cyberpunk_market_company()
	return corporation_id

/obj/machinery/proc/can_call_cyberpunk_mining_flight(mob/living/user)
	if(!istype(user) || get_cyberpunk_market_company() != CYBERPUNK_CORP_STARLIGHT || is_cyberpunk_public_market() || !is_operational || !anchored || !isturf(loc) || is_area_virtual(get_area(src)))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	return !!(corporation?.get_employee(user) || corporation?.can_represent(user))

/obj/machinery/proc/get_cyberpunk_mining_flight_ui(mob/living/user)
	if(!can_call_cyberpunk_mining_flight(user))
		return null
	var/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad/pad = cyberpunk_staff_mining_departure()
	if(!pad)
		return null
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/shuttle = cyberpunk_get_staff_mining_shuttle()
	var/status = "Борт доступен для вызова"
	var/seconds = 0
	if(shuttle)
		switch(shuttle.avi_state)
			if("city_boarding")
				status = shuttle.manual_dispatch ? "Посадка в городе" : "Посадка в городе · сбор отряда"
				if(shuttle.manual_dispatch)
					seconds = shuttle.depart_at - world.time
			if("outbound")
				status = "Летит на шахту"
				seconds = shuttle.depart_at - world.time
			if("mining")
				status = "Стоит на шахте"
				seconds = shuttle.mining_ends_at - world.time
			if("mine_boarding")
				status = "Посадка на шахте"
				seconds = shuttle.depart_at - world.time
			if("returning")
				status = "Возвращается в город"
				seconds = shuttle.depart_at - world.time
	var/area/departure_area = get_area(pad)
	return list(
		"status" = status,
		"stop" = departure_area?.name,
		"seconds" = max(0, CEILING(seconds / (1 SECONDS), 1)),
		"canCall" = !shuttle || (shuttle.avi_state == "city_boarding" && !shuttle.manual_dispatch),
	)

/obj/machinery/proc/call_cyberpunk_mining_flight(mob/living/user)
	if(!can_call_cyberpunk_mining_flight(user) || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE
	var/obj/effect/landmark/cyberpunk_city_point/staff_mining_pad/pad = cyberpunk_staff_mining_departure()
	var/obj/vehicle/sealed/car/cyberpunk/avi/mining_shuttle/staff_mining/shuttle = pad?.get_or_start_flight()
	if(!shuttle)
		balloon_alert(user, "площадка недоступна")
	else if(shuttle.request_departure())
		var/area/departure_area = get_area(pad)
		to_chat(user, span_notice("Шахтный АВИ вызван. Посадка: [departure_area.name]."))
	return TRUE

/// Use the same cargo visibility and access restrictions for quotes and purchases.
/proc/cyberpunk_external_trade_pack_available(datum/supply_pack/pack, list/access)
	if(!pack)
		return FALSE
	for(var/product in pack.contains)
		if(ispath(product) && !cp13_market_can_supply(product))
			return FALSE
	return !(pack.order_flags & (ORDER_INVISIBLE | ORDER_EMAG_ONLY | ORDER_CONTRABAND | ORDER_POD_ONLY | ORDER_ADMIN_SPAWNED)) && (!(pack.order_flags & ORDER_SPECIAL) || (pack.order_flags & ORDER_SPECIAL_ENABLED)) && (!pack.access_view || (pack.access_view in access))

/proc/cyberpunk_external_trade_product(item_key, mob/living/user)
	if(!istext(item_key))
		return null
	if(copytext(item_key, 1, 7) == "cargo:")
		var/datum/supply_pack/pack = SSshuttle.supply_packs[text2path(copytext(item_key, 7))]
		return cyberpunk_external_trade_pack_available(pack, user.get_access()) ? pack : null
	var/list/catalog = cyberpunk_business_import_catalog()
	var/product = catalog[item_key]
	return cp13_market_can_supply(product) ? product : null

/proc/cyberpunk_external_trade_product_name(product)
	var/datum/supply_pack/pack = product
	if(istype(pack))
		return pack.name
	var/datum/cyberpunk_npc_shop_item/entry = cp13_import_goods()[product]
	if(entry)
		return entry.name
	var/obj/item/item_type = product
	return declent_ru_initial(initial(item_type.name), NOMINATIVE, initial(item_type.name))

/proc/cyberpunk_external_trade_product_price(product)
	var/datum/supply_pack/pack = product
	return istype(pack) ? round(pack.get_cost()) : cyberpunk_external_trade_price(product)

/proc/cyberpunk_external_trade_export_amount(obj/item/item)
	if(QDELETED(item) || item.cyberpunk_contract_id || (item.item_flags & ABSTRACT) || (item.flags_1 & (HOLOGRAM_1 | ADMIN_SPAWNED_1)))
		return 0
	var/list/catalog = cyberpunk_external_trade_catalog()
	if(catalog[lowertext(initial(item.name))] != item.type)
		return 0
	var/obj/item/disk/computer/advanced/demon_compiler/installer = item
	if(istype(installer) && !(locate(/datum/computer_file/program/demon_compiler) in installer.stored_files))
		return 0
	var/obj/item/stack/stack = item
	return istype(stack) ? (stack.is_cyborg ? 0 : stack.get_amount()) : 1

/obj/machinery/proc/search_external_trade(datum/tgui/ui, list/params)
	var/mob/living/user = ui.user
	var/list/results = list()
	var/raw_query = reject_bad_text(params["query"], max_length = 64, ascii_only = FALSE)
	var/query = cyberpunk_picker_normalize(raw_query)
	var/offset = clamp(round(text2num("[params["offset"]]") || 0), 0, 10000)
	switch(params["kind"])
		if("market_import")
			var/list/access = user.get_access()
			var/list/catalog = cyberpunk_business_import_catalog().Copy()
			for(var/pack_id in SSshuttle.supply_packs)
				var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_id]
				if(cyberpunk_external_trade_pack_available(pack, access))
					catalog["cargo:[pack.id]"] = pack
			for(var/key in catalog)
				var/product = catalog[key]
				var/datum/supply_pack/pack = product
				if(!istype(pack) && !cp13_market_can_supply(product))
					continue
				var/label = cyberpunk_external_trade_product_name(product)
				var/detail = istype(pack) ? "Набор · [pack.group]" : "Внешний рынок · [cyberpunk_external_trade_category(product)]"
				if(!cyberpunk_picker_matches(query, label, detail))
					continue
				if(offset > 0)
					offset--
					continue
				var/price = cyberpunk_external_trade_product_price(product)
				if(price > 0)
					results += list(list("id" = key, "label" = label, "price" = price, "detail" = "[detail] · [price] кр"))
				if(length(results) > 24)
					break
		if("market_export")
			for(var/obj/item/item in user.get_all_gear(INCLUDE_ACCESSORIES))
				var/amount = cyberpunk_external_trade_export_amount(item)
				var/label = item.declent_ru()
				if(!amount || !cyberpunk_picker_matches(query, label, item.name))
					continue
				if(offset > 0)
					offset--
					continue
				var/price = cyberpunk_external_export_price(item.type)
				results += list(list("id" = REF(item), "label" = label, "price" = price, "amount" = amount, "detail" = "[amount] шт. · [price] кр за шт."))
				if(length(results) > 24)
					break
		else
			return FALSE
	cyberpunk_picker_send(ui, params, raw_query, results)
	return TRUE

/datum/cyberpunk_external_import_order
	var/id
	var/personal = FALSE
	var/account_id
	var/product_name
	var/quantity
	var/landing
	var/due_at
	var/status = "scheduled"
	var/progress = 0
	var/delay_reason

/datum/cyberpunk_external_import_order/proc/get_order_ui_data()
	var/eta_day
	var/eta_minutes
	if(world.time <= due_at && status != "delivered" && status != "refunded" && status != "cancelled")
		var/datum/controller/subsystem/cyberpunk_round/round_clock = SScyberpunk_round
		var/day_length = max(round_clock.cyberpunk_round_real_day, 1)
		var/arrival = round_clock.cyberpunk_round_elapsed() + due_at - world.time
		eta_day = 1 + FLOOR(arrival / day_length, 1)
		eta_minutes = FLOOR((arrival % day_length) * 1440 / day_length, 1)
	return list(
		"id" = id,
		"product" = product_name,
		"quantity" = quantity,
		"landing" = landing,
		"status" = status,
		"progress" = progress,
		"etaDay" = eta_day,
		"etaMinutes" = eta_minutes,
		"delayReason" = delay_reason,
	)

/datum/cyberpunk_corporation/proc/finish_external_import(datum/cyberpunk_external_import_order/order, status)
	if(!order)
		return
	order.status = status
	LAZYREMOVE(external_import_orders, order)
	LAZYINITLIST(external_import_history)
	external_import_history.Insert(1, order)
	if(length(external_import_history) > 20)
		external_import_history.len = 20

/obj/machinery
	var/external_import_pad_checked_until
	var/turf/external_import_cached_landing

/// Describe a delivery point in map coordinates. Routing and diagnostic logs use world turfs.
/proc/cyberpunk_external_delivery_location(turf/position)
	var/list/bounds = GLOB.cyberpunk_city_map_bounds["[position.z]"]
	if(!bounds)
		return "[get_area(position)] ([position.x], [position.y], [position.z])"
	var/local_x = position.x - bounds[MAP_MINX] + 1
	var/local_y = position.y - bounds[MAP_MINY] + 1
	var/local_z = position.z - bounds[MAP_MINZ] + 1
	return "[get_area(position)] ([local_x], [local_y], Z[local_z] по карте)"

/obj/machinery/proc/get_external_trade_offer(mob/living/user)
	if(!external_import_pad_checked_until || world.time >= external_import_pad_checked_until)
		external_import_pad_checked_until = world.time + 3 SECONDS
		external_import_cached_landing = get_external_import_landing()
	var/turf/landing = external_import_cached_landing
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(get_cyberpunk_market_company())
	var/personal = is_cyberpunk_public_market()
	var/datum/bank_account/viewer_account = personal ? user.get_bank_account() : null
	var/list/orders = list()
	for(var/datum/cyberpunk_external_import_order/order as anything in corporation.external_import_orders)
		if(order.personal == personal && (!personal || order.account_id == viewer_account?.account_id))
			orders += list(order.get_order_ui_data())
	for(var/datum/cyberpunk_external_import_order/order as anything in corporation.external_import_history)
		if(order.personal == personal && (!personal || order.account_id == viewer_account?.account_id))
			orders += list(order.get_order_ui_data())
	return list(
		"personal" = personal,
		"hasDropSpace" = !!landing,
		"landing" = landing && cyberpunk_external_delivery_location(landing),
		"deliveryMinutes" = external_import_delay(corporation, user) / (1 MINUTES),
		"orders" = orders,
	)

/obj/machinery/computer/cyberpunk_mine_dispatch
	name = "терминал отгрузки шахты"
	desc = "Перетащите рудный ящик или закрытый ящик с пробами на терминал. Выберите склад корпорации или предприятия. Валуны сначала расколите киркой."
	icon_screen = "supply"
	icon_keyboard = "tech_key"
	var/datum/weakref/active_freight

/obj/machinery/computer/cyberpunk_mine_dispatch/attack_hand(mob/living/user, list/modifiers)
	var/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/freight = active_freight?.resolve()
	var/message = freight ? "Грузовой АВИ доставляет партию. Получатель — [freight.recipient_name]." : desc
	to_chat(user, span_notice(message))
	var/obj/effect/landmark/cyberpunk_mine_ecology/ecology = GLOB.cyberpunk_mine_ecology
	if(ecology)
		var/progress = min(ecology.kills, 50)
		to_chat(user, span_notice("Фауна шахты · [progress]/50 до следующего босса."))
		var/mob/living/active_boss = ecology.boss_ref?.resolve()
		if(active_boss)
			to_chat(user, span_warning("В дальних штреках появился босс — [active_boss.name]."))
	return TRUE

/obj/machinery/computer/cyberpunk_mine_dispatch/mouse_drop_receive(atom/dropping, mob/user, params)
	var/obj/structure/box = dropping
	if((!istype(box, /obj/structure/ore_box) && !istype(box, /obj/structure/closet/crate/starlight_chemical)) || !isliving(user))
		return ..()
	var/mob/living/miner = user
	if(!can_accept_box(miner, box))
		to_chat(miner, span_warning("Подведите ящик с рудой или закрытый ящик с заполненными пробами. Проверьте, что грузовой АВИ свободен."))
		return FALSE
	var/list/recipients = list()
	for(var/corporation_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		if(can_ship_to_corporation(miner, corporation) && corporation.get_corporate_workstation())
			recipients["Корпорация · [corporation.name]"] = corporation
	for(var/business_id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(business_id)
		if(can_ship_to_business(miner, business) && business.get_unload_zone())
			recipients["Предприятие · [business.name] №[business.id]"] = business
	if(!length(recipients))
		to_chat(miner, span_warning("Нет доступного склада. Нужны полномочия корпорации или доступ к складу предприятия."))
		return FALSE
	var/selection = tgui_input_list(miner, "Куда отправить груз?", name, recipients, timeout = 30 SECONDS)
	if(!selection)
		return FALSE
	if(!dispatch_box(miner, box, recipients[selection]))
		to_chat(miner, span_warning("Отгрузка недоступна. Проверьте площадку, получателя и ящик."))
		return FALSE
	balloon_alert(miner, "партия отправлена")
	return TRUE

/obj/machinery/computer/cyberpunk_mine_dispatch/proc/can_ship_to_corporation(mob/living/user, datum/cyberpunk_corporation/corporation)
	if(!corporation || !(corporation.id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids()))
		return FALSE
	return corporation.can_manage(user) || user.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(corporation.id, "agent")) || user.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(corporation.id, "specialist"))

/obj/machinery/computer/cyberpunk_mine_dispatch/proc/can_ship_to_business(mob/living/user, datum/cyberpunk_business/business)
	return business?.legal && business.warehouse_enabled && business.warehouse_valid && business.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK)

/obj/machinery/computer/cyberpunk_mine_dispatch/proc/can_accept_box(mob/living/user, obj/structure/box)
	if(!is_operational || active_freight?.resolve() || QDELETED(box) || !isturf(box.loc) || box.anchored || !length(box.contents) || !Adjacent(box) || !user.Adjacent(box) || !user.can_perform_action(src, NEED_HANDS))
		return FALSE
	var/obj/structure/closet/crate/starlight_chemical/chemical_crate = box
	if(istype(chemical_crate))
		if(chemical_crate.opened)
			return FALSE
		for(var/atom/movable/item as anything in box.contents)
			var/obj/item/reagent_containers/cup/bottle/starlight_sample/sample = item
			if(!istype(sample) || !sample.reagents?.total_volume)
				return FALSE
		return TRUE
	if(!istype(box, /obj/structure/ore_box))
		return FALSE
	for(var/atom/movable/item as anything in box.contents)
		if(!istype(item, /obj/item/stack/ore))
			return FALSE
	return TRUE

/obj/machinery/computer/cyberpunk_mine_dispatch/proc/dispatch_box(mob/living/user, obj/structure/box, datum/recipient)
	if(!can_accept_box(user, box) || QDELETED(recipient))
		return FALSE
	var/obj/effect/landmark/cyberpunk_mine_freight_pad/pad = locate() in GLOB.landmarks_list
	var/turf/launch = get_turf(pad)
	if(!launch || launch.z != z || launch.is_blocked_turf())
		return FALSE
	var/datum/cyberpunk_corporation/corporation = recipient
	var/datum/cyberpunk_business/business = recipient
	var/turf/destination
	if(istype(corporation) && can_ship_to_corporation(user, corporation))
		var/obj/machinery/workstation = corporation.get_corporate_workstation()
		destination = workstation?.get_external_import_landing()
	else if(istype(business) && can_ship_to_business(user, business))
		destination = get_turf(business.get_unload_zone())
	if(!destination || destination.z == z || !cyberpunk_overmap_get_map_bounds(destination))
		return FALSE
	var/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/freight = new(launch)
	if(!box.forceMove(freight))
		qdel(freight)
		return FALSE
	freight.cargo = box
	freight.launch = launch
	freight.destination = destination
	freight.sender = WEAKREF(user)
	if(istype(corporation))
		freight.corporation_id = corporation.id
		freight.recipient_name = corporation.name
	else
		freight.business_id = business.id
		LAZYADD(business.inbound_freight, freight)
		freight.recipient_name = business.name
	active_freight = WEAKREF(freight)
	freight.begin_delivery()
	return TRUE

/obj/effect/landmark/cyberpunk_mine_freight_pad
	name = "грузовая площадка шахты Старлайт"

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight
	name = "грузовой АВИ шахты"
	desc = "Автоматический грузовой рейс между шахтой Старлайт и городом."
	anchored = TRUE
	max_drivers = 0
	var/obj/structure/cargo
	var/turf/launch
	var/turf/destination
	var/datum/weakref/sender
	var/recipient_name
	var/corporation_id
	var/business_id
	var/arrival_timer
	var/arrival_deadline
	var/datum/weakref/freight_store
	var/managed_freight_finished = FALSE

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/Initialize(mapload)
	. = ..()
	STOP_PROCESSING(SSfastprocess, src)

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/Destroy()
	if(business_id)
		var/datum/cyberpunk_business/business = SScyberpunk_property?.get_cyberpunk_business(business_id)
		if(business)
			LAZYREMOVE(business.inbound_freight, src)
	if(arrival_timer)
		deltimer(arrival_timer)
	var/obj/machinery/cyberpunk_mine_store/store = freight_store?.resolve()
	if(store && !managed_freight_finished)
		store.pause_on_lost_freight()
	if(cargo?.loc == src)
		var/turf/current = get_turf(src)
		var/turf/dropoff = freight_store && current ? current : (launch && cyberpunk_external_import_crate_turf(launch))
		cargo.forceMove(dropoff || launch || drop_location())
		if(!freight_store)
			notify_sender("Рейс прерван. Ящик вернулся на грузовую площадку шахты.")
	cargo = null
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/enter_checks(mob/passenger)
	return FALSE

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/proc/begin_delivery()
	set_avi_airborne(TRUE)
	arrival_deadline = world.time + 45 SECONDS
	arrival_timer = addtimer(CALLBACK(src, PROC_REF(try_deliver)), 15 SECONDS, TIMER_STOPPABLE)

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/proc/try_deliver()
	arrival_timer = null
	if(cargo?.loc != src)
		qdel(src)
		return FALSE
	var/datum/cyberpunk_business/business
	if(business_id)
		business = SScyberpunk_property.get_cyberpunk_business(business_id)
		if(!business?.legal || !business.warehouse_enabled || !business.warehouse_valid || get_turf(business.get_unload_zone()) != destination)
			qdel(src)
			return FALSE
	else
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		if(!corporation?.get_corporate_workstation())
			qdel(src)
			return FALSE
	var/turf/dropoff = cyberpunk_external_import_crate_turf(destination)
	if(!dropoff || !avi_can_land_at(destination))
		if(world.time >= arrival_deadline)
			qdel(src)
		else
			arrival_timer = addtimer(CALLBACK(src, PROC_REF(try_deliver)), 5 SECONDS, TIMER_STOPPABLE)
		return FALSE
	if(loc != destination)
		forceMove(destination)
	set_avi_airborne(FALSE)
	managed_freight_finished = TRUE
	var/obj/structure/delivered = cargo
	cargo = null
	delivered.forceMove(dropoff)
	if(business)
		var/stored = 0
		for(var/obj/item/item in delivered.contents.Copy())
			stored += business.store_physical_item(item, destination)
		business.add_history("Рейс с шахты Старлайт зачислил [stored] ед. груза на склад.")
		notify_sender("Партия доставлена в «[recipient_name]». На склад принято [stored] ед. груза. Ящик оставлен в зоне разгрузки.")
	else
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		corporation.add_history("Грузовой АВИ доставил на корпоративную площадку ящик с шахты Старлайт. Мест в ящике: [length(delivered.contents)].")
		notify_sender("Партия доставлена на грузовую площадку «[recipient_name]».")
	qdel(src)
	return TRUE

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/proc/notify_sender(message)
	var/mob/living/user = sender?.resolve()
	if(user)
		to_chat(user, span_notice(message))

/obj/machinery/proc/get_external_import_pad()
	var/list/levels = SSmapping.get_connected_levels(z)
	for(var/obj/effect/landmark/cyberpunk_import_pad/pad in GLOB.landmarks_list)
		if(pad.corporation_id == get_cyberpunk_market_company() && (pad.z == z || (pad.z in levels)))
			return pad
	return null

/obj/machinery/proc/get_external_import_landing(obj/effect/landmark/cyberpunk_import_pad/pad = get_external_import_pad())
	RETURN_TYPE(/turf)
	if(pad)
		for(var/turf/open/floor/landing in spiral_range_turfs(3, pad))
			if(get_area(landing) == get_area(pad) && cyberpunk_external_import_landing_clear(landing))
				return landing
		return null

	// Maps without marked pads can use a nearby street or an open roof on the terminal's level.
	if(!GLOB.cyberpunk_overmap_city_bounds["[z]"])
		return null
	for(var/turf/open/floor/candidate in spiral_range_turfs(16, src))
		var/area/location = get_area(candidate)
		if(!istype(location, /area/cyberpunk/city/road) && !istype(location, /area/cyberpunk/city/roof))
			continue
		if(cyberpunk_external_import_landing_clear(candidate))
			return candidate
	return null

/proc/cyberpunk_external_import_landing_clear(turf/open/floor/landing)
	return !landing.is_blocked_turf(exclude_mobs = TRUE) && cyberpunk_external_import_cruise_turf(landing) && cyberpunk_external_import_crate_turf(landing, exclude_mobs = TRUE)

/obj/machinery/proc/external_import_delay(datum/cyberpunk_corporation/corporation, mob/living/customer)
	var/datum/cyberpunk_corporation/provider = corporation?.id == CYBERPUNK_CORP_STARLIGHT ? corporation : SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	return customer && provider?.is_subscribed(customer) ? 1 MINUTES : 3 MINUTES

/obj/machinery/proc/order_external_import(datum/cyberpunk_corporation/corporation, item_key, quantity, expected_price, mob/living/customer)
	if(!istext(item_key) || !isnum(quantity) || quantity < 1 || quantity > 100 || quantity != round(quantity))
		return FALSE
	var/product = cyberpunk_external_trade_product(item_key, customer)
	if(!product || expected_price <= 0 || expected_price != cyberpunk_external_trade_product_price(product))
		return FALSE
	var/turf/landing = get_external_import_landing()
	if(!landing)
		return FALSE
	var/cost = quantity * expected_price
	if(!corporation.charge_funds(cost, "Внешняя закупка: [quantity] × [cyberpunk_external_trade_product_name(product)]"))
		return FALSE
	schedule_external_import(corporation, landing, product, quantity, cost, customer)
	return TRUE

/obj/machinery/proc/schedule_external_import(datum/cyberpunk_corporation/corporation, turf/landing, product, quantity, cost, mob/living/customer, datum/bank_account/payer)
	var/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/courier = new(null)
	courier.name = "грузовой АВИ [corporation.name]"
	courier.cyberpunk_route_corporation_id = corporation.id
	courier.import_terminal_ref = WEAKREF(src)
	courier.import_corporation_ref = WEAKREF(corporation)
	courier.import_payer_ref = WEAKREF(payer || corporation.get_account())
	courier.import_personal_payment = !!payer
	courier.import_customer_ref = WEAKREF(customer)
	courier.import_item_type = product
	courier.import_quantity = quantity
	courier.import_payment = cost
	courier.avi_dropoff_turf = landing
	courier.import_due_at = world.time + external_import_delay(corporation, customer)
	courier.import_abort_at = courier.import_due_at + 1 MINUTES
	var/datum/cyberpunk_external_import_order/order = new
	order.id = ++corporation.next_external_import_id
	order.personal = !!payer
	order.account_id = payer?.account_id
	order.product_name = cyberpunk_external_trade_product_name(product)
	order.quantity = quantity
	order.landing = cyberpunk_external_delivery_location(landing)
	order.due_at = courier.import_due_at
	LAZYINITLIST(corporation.external_import_orders)
	corporation.external_import_orders.Insert(1, order)
	courier.import_order = order
	INVOKE_ASYNC(courier, TYPE_PROC_REF(/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import, prepare_external_import))

/// A public counter where customers use the corporation as their importer.
/obj/machinery/computer/corporate_terminal/external_market
	name = "терминал внешних заказов Бэнь"
	desc = "Заказы с внешнего рынка за счёт покупателя."
	circuit = null
	cyberpunk_public_access = TRUE

/obj/machinery/computer/corporate_terminal/external_market/starlight
	name = "терминал внешних заказов Старлайт"
	corporation_id = "starlight"
	corp_manufacturer = "StarLight"

/obj/machinery/computer/corporate_terminal/external_market/ryaznov
	name = "терминал внешних заказов Рязнов"
	corporation_id = "ryaznov"
	corp_manufacturer = "Ryaznov"

/obj/machinery/computer/corporate_terminal/external_market/attack_hand(mob/user, list/modifiers)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/corporate_terminal/external_market/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(!(action in list("external_import", "external_export", "picker_search")))
		return FALSE
	return ..()

/obj/machinery/proc/handle_personal_external_trade(action, list/params, mob/living/customer)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(get_cyberpunk_market_company())
	if(!can_access_external_trade(customer, corporation))
		return FALSE
	var/quantity = text2num("[params["quantity"]]")
	var/expected_price = text2num("[params["price"]]")
	if(action == "external_export")
		var/sold = sell_external_export(corporation, customer, params["item"], quantity, expected_price, personal = TRUE)
		to_chat(customer, sold ? span_notice("Товар отправлен за город. Деньги зачислены на твой счёт.") : span_warning("Продажа не прошла. Проверь счёт, котировку и количество товара в инвентаре."))
		return TRUE
	var/turf/landing = get_external_import_landing()
	if(!landing)
		to_chat(customer, span_warning("Посадочная площадка АВИ недоступна."))
		return TRUE
	var/datum/bank_account/payer = customer.get_bank_account()
	var/product = cyberpunk_external_trade_product(params["item"], customer)
	if(!payer || !product || quantity < 1 || quantity > 100 || quantity != round(quantity) || expected_price <= 0 || expected_price != cyberpunk_external_trade_product_price(product))
		to_chat(customer, span_warning("Заказ не принят. Проверь банковский счёт и котировку."))
		return TRUE
	var/cost = quantity * expected_price
	if(!payer.adjust_money(-cost, "Внешняя закупка через [corporation.name]"))
		to_chat(customer, span_warning("На счёте недостаточно средств."))
		return TRUE
	schedule_external_import(corporation, landing, product, quantity, cost, customer, payer)
	to_chat(customer, span_notice("Заказ оплачен. Ящик доставит грузовой АВИ."))
	return TRUE

/obj/effect/landmark/cyberpunk_import_pad
	name = "Посадочная площадка АВИ"
	desc = "Здесь садятся грузовые АВИ внешнего рынка. Оставьте свободным место для ящика рядом."
	icon = 'icons/turf/decals.dmi'
	icon_state = "loadingarea"
	plane = FLOOR_PLANE
	layer = TURF_DECAL_LAYER
	invisibility = 0
	var/corporation_id

/obj/effect/landmark/cyberpunk_import_pad/benn
	name = "Посадочная площадка Бэнь"
	icon_state = "loadingarea_red"
	corporation_id = CYBERPUNK_CORP_BENN

/obj/effect/landmark/cyberpunk_import_pad/starlight
	name = "Посадочная площадка Старлайт"
	corporation_id = CYBERPUNK_CORP_STARLIGHT

/obj/effect/landmark/cyberpunk_import_pad/starlight/Initialize(mapload)
	. = ..()
	if(cyberpunk_reorganized_corporations())
		name = "Посадочная площадка Старлайт"

/obj/effect/landmark/cyberpunk_import_pad/ryaznov
	name = "Посадочная площадка Рязнов"
	icon_state = "loadingarea_white"
	corporation_id = CYBERPUNK_CORP_RYAZNOV

/obj/effect/landmark/cyberpunk_import_pad/field_medical
	name = "Посадочная площадка Кримсон Тим"
	corporation_id = CYBERPUNK_CORP_MEDICAL

/obj/effect/landmark/cyberpunk_import_pad/ho_shi
	name = "Посадочная площадка Хо Ши"
	corporation_id = CYBERPUNK_CORP_HO_SHI

/obj/effect/landmark/cyberpunk_import_pad/blackrock
	name = "Посадочная площадка Блэкрок"
	corporation_id = CYBERPUNK_CORP_BLACKROCK

/proc/cyberpunk_external_import_crate_turf(turf/landing, exclude_mobs = FALSE)
	RETURN_TYPE(/turf)
	for(var/direction in GLOB.cardinals)
		var/turf/candidate = get_step(landing, direction)
		if(istype(candidate, /turf/open/floor) && !candidate.is_blocked_turf(exclude_mobs = exclude_mobs))
			return candidate
	return null

/// Finds the top of the open flight column above the pad, within the linked city floors.
/proc/cyberpunk_external_import_cruise_turf(turf/landing)
	RETURN_TYPE(/turf)
	if(!landing || !GLOB.cyberpunk_city_map_bounds["[landing.z]"])
		return null
	var/turf/column = landing
	var/turf/above = get_step_multiz(column, UP)
	while(above && GLOB.cyberpunk_city_map_bounds["[above.z]"])
		if((!isopenspaceturf(above) && !isspaceturf(above)) || !above.zPassOut(DOWN) || !column.zPassIn(DOWN) || !column.zPassOut(UP) || !above.zPassIn(UP))
			return null
		column = above
		above = get_step_multiz(column, UP)
	return column

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import
	desc = "Грузовой АВИ внешнего рынка на автопилоте."
	can_buckle = FALSE
	avi_state = "scheduled"
	var/datum/cyberpunk_external_import_order/import_order
	var/import_route_length
	var/import_approach_retries = 0
	COOLDOWN_DECLARE(import_next_landing_attempt)
	var/datum/weakref/import_terminal_ref
	var/datum/weakref/import_corporation_ref
	var/datum/weakref/import_payer_ref
	var/datum/weakref/import_customer_ref
	var/import_personal_payment = FALSE
	var/import_item_type
	var/import_quantity
	var/import_payment
	var/import_due_at
	var/import_abort_at
	var/import_landing_complete_at
	var/import_depart_at
	var/import_failure
	var/turf/import_cruise_turf
	var/turf/import_last_approach_turf
	var/import_approach_stalled_at

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/Destroy(force)
	STOP_PROCESSING(SSfastprocess, src)
	if(import_payment)
		var/datum/bank_account/payer = import_payer_ref?.resolve()
		var/datum/cyberpunk_corporation/corporation = import_corporation_ref?.resolve()
		var/mob/living/customer = import_customer_ref?.resolve()
		var/refunded = payer?.adjust_money(import_payment, "Возврат за внешнюю поставку")
		corporation?.finish_external_import(import_order, refunded ? "refunded" : "cancelled")
		if(!import_personal_payment && refunded)
			corporation?.record_profit_entry("Возврат за внешнюю поставку", import_payment, import_payment, 0, "refund")
		corporation?.add_history("Внешняя поставка отменена. АВИ не смог доставить груз.")
		log_econ("External import cancelled during [avi_state]: [import_failure || "timeout or destruction"].", list(
			"corporation" = corporation?.id,
			"product" = cyberpunk_external_trade_product_name(import_item_type),
			"landing" = avi_dropoff_turf ? AREACOORD(avi_dropoff_turf) : null,
			"position" = get_turf(src) ? AREACOORD(src) : null,
			"cruise" = import_cruise_turf ? AREACOORD(import_cruise_turf) : null,
			"entry" = avi_exit_turf ? AREACOORD(avi_exit_turf) : null,
		))
		if(customer)
			to_chat(customer, span_warning(refunded ? "АВИ не смог доставить внешний заказ. Оплата возвращена." : "АВИ не смог доставить внешний заказ. Счёт для возврата оплаты недоступен."))
	import_order = null
	import_terminal_ref = null
	import_corporation_ref = null
	import_payer_ref = null
	import_customer_ref = null
	return ..()

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/proc/prepare_external_import()
	if(QDELETED(src))
		return
	if(world.time >= import_abort_at)
		qdel(src)
		return
	var/turf/landing = avi_dropoff_turf
	if(!istype(landing, /turf/open/floor))
		qdel(src)
		return
	import_cruise_turf = cyberpunk_external_import_cruise_turf(landing)
	var/list/bounds = import_cruise_turf ? GLOB.cyberpunk_city_map_bounds["[import_cruise_turf.z]"] : null
	if(!bounds)
		import_failure = "no open flight column"
		qdel(src)
		return
	var/cruise_z = import_cruise_turf.z
	var/turf/sw = locate(bounds[MAP_MINX], bounds[MAP_MINY], cruise_z)
	var/turf/se = locate(bounds[MAP_MAXX], bounds[MAP_MINY], cruise_z)
	var/turf/nw = locate(bounds[MAP_MINX], bounds[MAP_MAXY], cruise_z)
	var/turf/ne = locate(bounds[MAP_MAXX], bounds[MAP_MAXY], cruise_z)
	var/list/perimeter = block(sw, se)
	perimeter |= block(nw, ne)
	perimeter |= block(sw, nw)
	perimeter |= block(se, ne)
	var/list/entry_distances = list()
	for(var/turf/entry as anything in perimeter)
		if(entry != import_cruise_turf && cyberpunk_avi_can_occupy(entry))
			entry_distances[entry] = get_dist_euclidean(entry, import_cruise_turf)
	sortTim(entry_distances, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)

	// The pathfinder needs a requester on the departure turf while it prepares the flight.
	density = FALSE
	invisibility = INVISIBILITY_ABSTRACT
	for(var/turf/entry as anything in entry_distances)
		if(world.time >= import_abort_at)
			break
		if(!cyberpunk_avi_can_occupy(entry))
			continue
		forceMove(entry)
		var/list/route = get_path_to(src, import_cruise_turf, max_distance = max(world.maxx, world.maxy) * 2, simulated_only = FALSE)
		if(QDELETED(src))
			return
		moveToNullspace()
		if(!length(route))
			continue
		avi_exit_turf = entry
		avi_route_destination = import_cruise_turf
		avi_route_path = route
		import_route_length = length(route)
		var/flight_time = (length(route) + cruise_z - landing.z) * SSfastprocess.wait + 2 SECONDS
		addtimer(CALLBACK(src, PROC_REF(launch_external_import)), max(world.tick_lag, import_due_at - world.time - flight_time))
		return
	import_failure = "no route from the map perimeter"
	qdel(src)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/proc/launch_external_import()
	if(world.time >= import_abort_at)
		qdel(src)
		return
	if(!cyberpunk_avi_can_occupy(avi_exit_turf))
		import_failure = "departure point blocked"
		import_order.delay_reason = "Точка вылета занята"
		addtimer(CALLBACK(src, PROC_REF(launch_external_import)), 1 SECONDS)
		return
	forceMove(avi_exit_turf)
	density = TRUE
	invisibility = 0
	avi_state = "approach"
	import_order.status = "approach"
	import_order.progress = 10
	import_order.delay_reason = null
	import_failure = null
	import_last_approach_turf = null
	if(cyberpunk_route_corporation_id == CYBERPUNK_CORP_STARLIGHT)
		SScyberpunk_corporations.record_starlight_vehicle_use(src)
	START_PROCESSING(SSfastprocess, src)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/process(seconds_per_tick)
	if(world.time >= import_abort_at)
		qdel(src)
		return
	var/turf/current = get_turf(src)
	if(!current)
		qdel(src)
		return
	switch(avi_state)
		if("approach")
			if(current != import_cruise_turf)
				if(current != import_last_approach_turf)
					import_last_approach_turf = current
					import_approach_stalled_at = world.time + 8 SECONDS
					import_order.delay_reason = null
					import_failure = null
				else if(world.time >= import_approach_stalled_at)
					retry_external_import_approach()
					return
				advance_avi_route(import_cruise_turf)
				if(import_route_length && length(avi_route_path))
					import_order.progress = max(import_order.progress, clamp(70 - round(60 * length(avi_route_path) / import_route_length), 10, 70))
				return
			import_order.status = "descend"
			import_order.progress = max(import_order.progress, 75)
			import_order.delay_reason = null
			import_failure = null
			import_landing_complete_at = world.time + 0.6 SECONDS
			avi_state = "hover"
		if("hover")
			if(world.time < import_landing_complete_at)
				return
			avi_state = "descend"
		if("descend")
			if(current.x != avi_dropoff_turf.x || current.y != avi_dropoff_turf.y)
				avi_state = "approach"
				return
			if(current != avi_dropoff_turf)
				if(!COOLDOWN_FINISHED(src, import_next_landing_attempt))
					return
				if(step_external_import_vertically(current, DOWN))
					import_order.progress = max(import_order.progress, 80 + round(10 * (import_cruise_turf.z - z) / max(1, import_cruise_turf.z - avi_dropoff_turf.z)))
					import_order.delay_reason = null
					import_failure = null
				else
					import_failure = get_cyberpunk_power_available() < get_cyberpunk_z_cost(null) ? "insufficient fuel for descent" : "flight column blocked"
					import_order.delay_reason = import_failure == "flight column blocked" ? "Посадочный коридор занят" : "Недостаточно топлива для снижения"
					COOLDOWN_START(src, import_next_landing_attempt, 1 SECONDS)
				return
			import_order.status = "landing"
			import_order.progress = 95
			import_landing_complete_at = world.time + 0.6 SECONDS
			avi_state = "landing"
		if("landing")
			if(world.time < max(import_due_at, import_landing_complete_at) || !COOLDOWN_FINISHED(src, import_next_landing_attempt))
				return
			if(current != avi_dropoff_turf)
				avi_state = "approach"
				import_order.status = "approach"
				return
			var/turf/crate_turf = cyberpunk_external_import_crate_turf(avi_dropoff_turf)
			if(!crate_turf)
				import_failure = "unloading area blocked"
				import_order.delay_reason = "Место выгрузки занято"
				COOLDOWN_START(src, import_next_landing_attempt, 1 SECONDS)
				return
			if(!deliver_external_import(crate_turf))
				return
			import_depart_at = world.time + 1 SECONDS
			import_abort_at = world.time + avi_timeout
			avi_state = "depart"
		if("depart")
			if(world.time < import_depart_at)
				return
			import_depart_at = world.time + 0.6 SECONDS
			avi_state = "ascend"
		if("ascend")
			if(world.time < import_depart_at)
				return
			if(current.z < import_cruise_turf.z)
				if(COOLDOWN_FINISHED(src, import_next_landing_attempt) && !step_external_import_vertically(current, UP))
					COOLDOWN_START(src, import_next_landing_attempt, 1 SECONDS)
				return
			avi_state = "exit"
		if("exit")
			if(!advance_avi_route(avi_exit_turf) && get_turf(src) == avi_exit_turf)
				qdel(src)

/// Replan in place when the approach is blocked. A launched courier stays on the map.
/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/proc/retry_external_import_approach()
	import_failure = "approach blocked"
	import_order.delay_reason = "Маршрут перекрыт, АВИ ищет обход"
	if(import_approach_retries >= 2)
		qdel(src)
		return
	import_approach_retries++
	import_approach_stalled_at = world.time + 8 SECONDS
	avi_route_destination = null
	advance_avi_route(import_cruise_turf)

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/proc/step_external_import_vertically(turf/current, direction)
	var/turf/next = get_step_multiz(current, direction)
	if(cyberpunk_avi_can_occupy(next) && can_z_move(direction, current, next, z_move_flags = ZMOVE_FLIGHT_FLAGS))
		return zMove(direction, next, z_move_flags = ZMOVE_FLIGHT_FLAGS)
	return FALSE

/obj/vehicle/ridden/cyberpunk/avi/warehouse/external_import/proc/deliver_external_import(turf/drop_turf)
	var/datum/cyberpunk_corporation/corporation = import_corporation_ref?.resolve()
	if(!corporation)
		qdel(src)
		return FALSE
	var/obj/structure/closet/crate/freight = new(drop_turf)
	freight.name = "ящик внешней поставки [corporation.name]"
	if(import_personal_payment)
		var/datum/bank_account/payer = import_payer_ref?.resolve()
		if(payer)
			freight.name += " — [payer.account_holder]"
	var/datum/supply_pack/pack = import_item_type
	if(istype(pack))
		for(var/index in 1 to import_quantity)
			if(pack.crate_type)
				pack.generate(freight)
			else
				pack.fill(freight)
	else if(ispath(import_item_type, /obj/item/stack))
		new import_item_type(freight, import_quantity, FALSE)
	else
		for(var/index in 1 to import_quantity)
			new import_item_type(freight)
	if(!cp13_market_package_allowed(freight))
		// Destroy() refunds the entire order while import_payment is still set.
		var/list/rejected = freight.get_all_contents()
		for(var/index in length(rejected) to 1 step -1)
			qdel(rejected[index])
		qdel(src)
		return FALSE
	import_payment = 0
	import_order.progress = 100
	import_order.delay_reason = null
	import_order.landing = cyberpunk_external_delivery_location(drop_turf)
	corporation.finish_external_import(import_order, "delivered")

	var/mob/living/customer = import_customer_ref?.resolve()
	if(corporation.id == CYBERPUNK_CORP_STARLIGHT && corporation.has_edict("starlight_cargo_tracking"))
		var/datum/cyberpunk_starlight_shipment/shipment = corporation.register_starlight_tracking(customer, freight)
		if(shipment)
			shipment.destination = drop_turf
			shipment.finish(TRUE)
		SScyberpunk_corporations.record_starlight_delivered_cargo(freight)

	corporation.add_history("Внешняя поставка прибыла: [import_quantity] × [cyberpunk_external_trade_product_name(import_item_type)].")
	var/obj/machinery/terminal = import_terminal_ref?.resolve()
	if(terminal?.is_operational)
		terminal.say("АВИ доставил внешний заказ на посадочную площадку.")
	if(customer)
		to_chat(customer, span_notice("Внешний заказ прибыл. Место выгрузки — [import_order.landing]."))
	visible_message(span_notice("[src] выгружает ящик."))
	return TRUE

/obj/machinery/proc/sell_external_export(datum/cyberpunk_corporation/corporation, mob/living/user, item_key, quantity, expected_price, personal = FALSE)
	if(!isnum(quantity) || quantity < 1 || quantity > 100 || quantity != round(quantity))
		return FALSE
	var/obj/item/item = locate(item_key)
	if(!isitem(item) || !(item in user.get_all_gear(INCLUDE_ACCESSORIES)) || cyberpunk_external_trade_export_amount(item) < quantity)
		return FALSE
	var/price = cyberpunk_external_export_price(item.type)
	var/datum/bank_account/payee = personal ? user.get_bank_account() : corporation.get_account()
	if(!price || expected_price != price || !payee || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	var/item_label = item.name
	var/is_ryaznov_scrap = corporation.id == CYBERPUNK_CORP_RYAZNOV && item.cyberpunk_recovered_scrap
	var/obj/item/stack/stack = item
	if(istype(stack))
		if(stack.is_cyborg || !stack.use(quantity))
			return FALSE
	else
		var/atom/holder = item.loc
		if(holder == user)
			if(!user.transferItemToLoc(item, src))
				return FALSE
		else if(!holder?.atom_storage?.attempt_remove(item, src, silent = TRUE))
			return FALSE
		qdel(item)
	var/description = "Внешняя продажа: [quantity] × [item_label]"
	if(!personal)
		if(!corporation.add_funds(quantity * price, description))
			return FALSE
	else
		if(!payee.adjust_money(quantity * price, "Через [corporation.name]. [description]"))
			return FALSE
		corporation.add_history("[user.real_name || user.name]: [description]")
	if(is_ryaznov_scrap)
		SScyberpunk_corporations.record_ryaznov_scrap(item_label, "продажа обломков", quantity)
	return TRUE

/obj/machinery/computer/corporate_terminal/benn
	name = "корпоративный терминал Benn"
	corporation_id = "benn"
	corp_manufacturer = "Benn"
	light_color = COLOR_GREEN
	circuit = /obj/item/circuitboard/computer/corporate_terminal/benn

/obj/machinery/computer/corporate_terminal/ryaznov
	name = "корпоративный терминал Ryaznov"
	corporation_id = "ryaznov"
	corp_manufacturer = "Ryaznov"
	light_color = COLOR_ORANGE
	circuit = /obj/item/circuitboard/computer/corporate_terminal/ryaznov

/obj/machinery/computer/corporate_terminal/starlight
	name = "корпоративный терминал Starlight"
	corporation_id = "starlight"
	corp_manufacturer = "Starlight"
	light_color = COLOR_CYAN
	circuit = /obj/item/circuitboard/computer/corporate_terminal/starlight

/obj/machinery/computer/corporate_data_terminal
	name = "corporate data terminal"
	desc = "A restricted corporate workstation for collecting field research data."
	icon_screen = "rdcomp"
	icon_keyboard = "tech_key"
	light_color = LIGHT_COLOR_BLUE
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal
	var/corporation_id = "benn"
	var/data_type
	var/data_amount = 5

/obj/machinery/computer/corporate_data_terminal/Initialize(mapload)
	. = ..()
	var/access_id = cyberpunk_corporation_access_id(corporation_id, "specialist")
	if(access_id)
		req_access = list(access_id)

/obj/machinery/computer/corporate_data_terminal/attack_hand(mob/user, list/modifiers)
	var/mob/living/living_user = user
	if(!can_use_minigame(living_user))
		to_chat(user, span_warning("Для работы с терминалом нужен допуск исследователя."))
		return TRUE
	var/list/games = get_corporate_minigames()
	var/choice = tgui_input_list(user, "Выберите исследование", name, games)
	if(!choice || !can_use_minigame(living_user))
		return TRUE
	var/datum/cyberpunk_corporate_minigame/session = new(src, living_user, games[choice])
	session.ui_interact(living_user)
	return TRUE

/obj/machinery/computer/corporate_data_terminal/proc/can_use_minigame(mob/living/user)
	if(!isliving(user) || !user.Adjacent(src) || !is_operational)
		return FALSE
	if(!cyberpunk_reorganized_corporations())
		return allowed(user)
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	return company?.has_employee_access(user, CYBERPUNK_CORP_TECHNICAL | CYBERPUNK_CORP_MANAGEMENT)

/obj/machinery/computer/corporate_data_terminal/proc/get_corporate_minigames()
	if(cyberpunk_reorganized_corporations())
		var/list/games = list()
		for(var/datum/computer_file/program/corporate_research/program as anything in cp13_research_programs(corporation_id))
			games[initial(program.filedesc)] = initial(program.game_id)
		return games
	switch(corporation_id)
		if(CYBERPUNK_CORP_BENN)
			return list("Dr. Mario" = "dr_mario", "Triple Town" = "triple_town", "Research" = "research")
		if(CYBERPUNK_CORP_RYAZNOV)
			return list("Pipe Mania" = "pipe_mania", "RoboZZle" = "robozzle", "Research" = "research")
		if(CYBERPUNK_CORP_STARLIGHT)
			return list("Minesweeper" = "minesweeper", "Papers, Please" = "papers_please", "Research" = "research")
	return list()

/obj/machinery

/obj/machinery/proc/get_cyberpunk_staff_research_company()
	return null

/obj/machinery/computer/corporate_data_terminal/get_cyberpunk_staff_research_company()
	return corporation_id

/obj/machinery/modular_computer/preset/corporate_terminal/get_cyberpunk_staff_research_company()
	return corporation_id

/obj/machinery/computer/rdconsole/get_cyberpunk_staff_research_company()
	return SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(src))

/datum/cyberpunk_corporation/proc/get_staff_research_data_type(terminal_type)
	if(reorganized && id == CYBERPUNK_CORP_BENN)
		return "network"
	return terminal_type || get_primary_data_type()

/obj/machinery/proc/record_ai_theory_tick(mob/living/worker)
	var/nearby = worker?.ai_controller?.phantom_body ? worker.ai_controller.cyberpunk_city_adjacent(src) : worker?.Adjacent(src)
	if(!nearby || !is_operational)
		return FALSE
	var/obj/machinery/modular_computer/preset/corporate_terminal/research_terminal = src
	if(istype(research_terminal))
		var/datum/cyberpunk_corporation/employer = SScyberpunk_corporations.cyberpunk_corporations[research_terminal.corporation_id]
		if(!employer?.payroll_enabled || !research_terminal.cpu)
			return FALSE
		var/installed = FALSE
		for(var/datum/computer_file/program/corporate_research/program in research_terminal.cpu.stored_files)
			if(program.corporation_id == research_terminal.corporation_id)
				installed = TRUE
				break
		if(!installed)
			return FALSE
	if(istype(research_terminal) && !research_terminal.cpu?.enabled)
		if(worker.ai_controller?.phantom_body)
			worker.ai_controller.cyberpunk_materialize_phantom("powering the research terminal")
		research_terminal.cpu?.turn_on(worker, open_ui = FALSE)
		if(!research_terminal.cpu?.enabled)
			return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(get_cyberpunk_staff_research_company())
	if(!corporation)
		return FALSE
	var/obj/machinery/computer/corporate_data_terminal/data_terminal = src
	var/collected_data_type = corporation.get_staff_research_data_type(istype(data_terminal) ? data_terminal.data_type : null)
	if(!SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation.id, collected_data_type, 1, 0, "AI theory work by [worker.real_name || worker.name]"))
		return FALSE
	var/datum/techweb/cyberpunk_corporate/web = get_cyberpunk_corporate_research_web(src, corporation.id)
	for(var/obj/machinery/rnd/server/server as anything in web?.techweb_servers)
		if(server.working)
			web.add_point_type(TECHWEB_POINT_TYPE_GENERIC, 1)
			break
	return TRUE

// Per-player game sessions keep board state out of terminals and the shared economy subsystem.
/datum/cyberpunk_corporate_minigame
	var/datum/terminal
	var/mob/living/owner
	var/game_id
	var/difficulty = 2
	var/datum/computer_file/program/corporate_research/task_type
	var/datum/cyberpunk_corporation/company
	var/completed = FALSE
	var/awarded = 0
	var/result = ""
	var/progress = 0
	var/errors = 0
	var/list/dr_board
	var/list/dr_current_pill
	var/list/dr_next_pill
	var/list/triple_board
	var/triple_next_level = 1
	var/triple_merges = 0
	var/list/pipe_board
	var/pipe_flow_started = FALSE
	var/list/robo_program = list()
	var/robo_x = 0
	var/robo_y = 4
	var/robo_direction = "north"
	var/list/robo_stars
	var/list/robo_tiles
	var/list/robo_animation_steps = list()
	var/robo_animation_index = 0
	var/robo_animation_next_at = 0
	var/robo_animation_success = FALSE
	var/list/mine_bombs
	var/list/mine_open = list()
	var/list/mine_flags = list()
	var/list/papers_cases
	var/papers_index = 1
	var/research_active_cell = -1
	var/research_active_until = 0
	var/research_next_at = 0

/datum/cyberpunk_corporate_minigame/New(new_terminal, mob/living/new_owner, new_game_id)
	. = ..()
	terminal = new_terminal
	owner = new_owner
	game_id = new_game_id
	var/datum/computer_file/program/corporate_research/program = terminal
	var/obj/machinery/computer/corporate_data_terminal/station = terminal
	var/company_id
	if(istype(program))
		company_id = program.corporation_id
	else if(istype(station))
		company_id = station.corporation_id
	if(company_id)
		company = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		for(var/datum/computer_file/program/corporate_research/task as anything in cyberpunk_corporate_app_types(company_id))
			if(ispath(task, /datum/computer_file/program/corporate_research) && initial(task.game_id) == game_id)
				task_type = task
				break
	initialize_game()

/datum/cyberpunk_corporate_minigame/proc/terminal_available(mob/living/user)
	if(!task_type || QDELETED(company) || QDELETED(terminal) || QDELETED(user))
		return FALSE
	var/datum/computer_file/program/corporate_research/program = terminal
	if(istype(program))
		return program.session == src && program.game_id == game_id && program.corporation_id == company.id && program.can_use_minigame(user)
	var/obj/machinery/computer/corporate_data_terminal/station = terminal
	return istype(station) && station.corporation_id == company.id && station.can_use_minigame(user)

/datum/cyberpunk_corporate_minigame/proc/can_view(mob/living/user)
	return user == owner && terminal_available(user)

/datum/cyberpunk_corporate_minigame/proc/can_use(mob/living/user)
	return !completed && can_view(user)

/datum/cyberpunk_corporate_minigame/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_corporate_minigame/ui_status(mob/user, datum/ui_state/state)
	if(!can_view(user))
		return UI_CLOSE
	return UI_INTERACTIVE

/datum/cyberpunk_corporate_minigame/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkCorporateMinigame", get_game_name())
		ui.open()

/datum/cyberpunk_corporate_minigame/proc/get_game_name()
	return task_type ? initial(task_type.filedesc) : "Исследования"

/datum/cyberpunk_corporate_minigame/proc/reward_for(level)
	if(!task_type || !(level in list(1, 2, 3)))
		return 0
	if(game_id == "research")
		return 1
	return round(initial(task_type.base_reward) * (level + 1) / 2)

/datum/cyberpunk_corporate_minigame/proc/cooldown_key()
	return "[company.get_employee_key(owner) || REF(owner)]/[game_id]"

/datum/cyberpunk_corporate_minigame/proc/cooldown_left()
	if(!company || !owner || game_id == "research")
		return 0
	return max(0, (company.study_cooldowns[cooldown_key()] || 0) - world.time)

/// One activity, one RP credit. Both profile directions receive the normal discount.
/datum/cyberpunk_corporate_minigame/proc/upload_research()
	if(!can_view(owner) || cooldown_left())
		return 0
	var/task_name = get_game_name()
	var/data_type = company.reorganized ? "исследование · [task_name]" : company.get_primary_data_type()
	var/reward = reward_for(difficulty)
	if(!reward || !SScyberpunk_corporations.record_cyberpunk_corporate_activity(company.id, data_type, reward, 0, "[task_name] — [owner.real_name || owner.name]"))
		return 0
	if(game_id != "research")
		company.study_cooldowns[cooldown_key()] = world.time + 5 MINUTES
	return reward

/datum/cyberpunk_corporate_minigame/proc/initialize_game()
	switch(game_id)
		if("dr_mario")
			initialize_dr_mario()
		if("triple_town")
			initialize_triple_town()
		if("finance")
			initialize_finance()
		if("sync")
			initialize_sync()
		if("pipe_mania")
			initialize_pipe_board()
		if("robozzle")
			initialize_robozzle()
		if("minesweeper")
			initialize_minesweeper()
		if("papers_please")
			initialize_papers()
		if("research")
			research_next_at = world.time

/datum/cyberpunk_corporate_minigame/proc/initialize_pipe_board()
	var/side = difficulty + 2
	var/list/patterns = list(
		list(list(0, 0), list(1, 0), list(2, 0), list(3, 0), list(3, 1), list(2, 1), list(1, 1), list(0, 1), list(0, 2), list(0, 3)),
		list(list(0, 0), list(0, 1), list(1, 1), list(2, 1), list(2, 2), list(1, 2), list(1, 3), list(0, 3)),
		list(list(0, 0), list(1, 0), list(1, 1), list(2, 1), list(3, 1), list(3, 2), list(2, 2), list(2, 3), list(1, 3), list(0, 3)),
		list(list(0, 0), list(0, 1), list(0, 2), list(1, 2), list(2, 2), list(3, 2), list(3, 3), list(2, 3), list(1, 3), list(0, 3)),
	)
	if(difficulty == 1)
		patterns = list(
			list(list(0, 0), list(1, 0), list(1, 1), list(1, 2), list(0, 2)),
			list(list(0, 0), list(1, 0), list(2, 0), list(2, 1), list(2, 2), list(1, 2), list(0, 2)),
		)
	else if(difficulty == 3)
		patterns = list(
			list(list(0, 0), list(1, 0), list(2, 0), list(2, 1), list(1, 1), list(1, 2), list(2, 2), list(3, 2), list(4, 2), list(4, 3), list(3, 3), list(3, 4), list(2, 4), list(1, 4), list(0, 4)),
			list(list(0, 0), list(1, 0), list(1, 1), list(2, 1), list(3, 1), list(3, 0), list(4, 0), list(4, 1), list(4, 2), list(3, 2), list(2, 2), list(2, 3), list(1, 3), list(1, 4), list(0, 4)),
		)
	var/list/path = pick(patterns)
	var/list/solution = list()
	for(var/i in 1 to length(path))
		var/list/point = path[i]
		var/list/directions = list()
		if(i > 1)
			directions += pipe_direction_to(point, path[i - 1])
		if(i < length(path))
			directions += pipe_direction_to(point, path[i + 1])
		solution["[point[1]],[point[2]]"] = pipe_part_for_directions(directions)
	pipe_board = list()
	for(var/y in 0 to side - 1)
		var/list/row = list()
		for(var/x in 0 to side - 1)
			var/list/part = solution["[x],[y]"]
			if(!part)
				part = list(pick("straight", "corner"), rand(0, 3))
			row += list(list("type" = part[1], "rotation" = rand(0, 3), "solution" = part[2]))
		pipe_board += list(row)
	// Either type of pipe in these orientations closes the two routes out of the inlet.
	if(pipe_connected())
		pipe_board[1][2]["rotation"] = 0
		pipe_board[2][1]["rotation"] = 1

/datum/cyberpunk_corporate_minigame/proc/finish_game(success)
	if(completed)
		return
	completed = TRUE
	if(!success)
		result = "Задание провалено. Данные не отправлены."
		return
	awarded = upload_research()
	if(awarded)
		result = "[company.name] получает [awarded] ОИ. Данные переданы по обоим направлениям."
	else if(cooldown_left())
		result = "Задание выполнено. До следующей награды ещё [DisplayTimeText(cooldown_left())]."
	else
		result = "Не удалось передать данные. Проверьте подключение и допуск."

/datum/cyberpunk_corporate_minigame/ui_data(mob/user)
	var/list/data = list(
		"game" = game_id,
		"title" = get_game_name(),
		"difficulty" = difficulty,
	)
	if(game_id != "research" && task_type)
		data["rewards"] = list(reward_for(1), reward_for(2), reward_for(3))
		if(company.reorganized)
			data["directions"] = list(initial(task_type.primary_direction), initial(task_type.secondary_direction))
	switch(game_id)
		if("dr_mario")
			data["drBoard"] = get_dr_mario_board()
			data["currentPill"] = dr_current_pill
			data["nextPill"] = dr_next_pill
		if("triple_town")
			data["tripleBoard"] = triple_board
			data["nextLevel"] = triple_next_level
		if("pipe_mania")
			data["pipeBoard"] = get_pipe_board()
			data["flowStarted"] = pipe_flow_started
		if("robozzle")
			advance_robo_animation()
			data["program"] = robo_program
			data["robot"] = list("x" = robo_x, "y" = robo_y, "direction" = robo_direction)
			data["stars"] = robo_stars
			data["tiles"] = robo_tiles
		if("minesweeper")
			data["mineBoard"] = get_mine_board()
			data["bombs"] = length(mine_bombs)
		if("papers_please")
			var/list/current = papers_index <= length(papers_cases) ? papers_cases[papers_index] : null
			if(current)
				data["paper"] = list("product" = current["product"], "price" = current["price"], "budget" = current["budget"], "demand" = current["demand"], "profile" = current["profile"])
		if("finance")
			data["finance"] = finance_data()
			data["goal"] = length(finance_rounds) + 1
		if("sync")
			data["sync"] = sync_data()
			data["goal"] = length(sync_channels)
		if("research")
			update_research_target()
			data["activeCell"] = research_active_cell
			data["activeUntil"] = max(0, research_active_until - world.time)
			data["goal"] = "-"
	if(isnull(data["goal"]))
		data["goal"] = legacy_goal()
	data["progress"] = progress
	data["errors"] = errors
	data["completed"] = completed
	data["awarded"] = awarded
	data["result"] = result
	data["cooldown"] = CEILING(cooldown_left() / 10, 1)
	return data

/datum/cyberpunk_corporate_minigame/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!can_view(user))
		return FALSE
	if(action == "PC_exit" && istype(terminal, /obj/machinery/computer/corporate_data_terminal))
		ui.close()
		return TRUE
	if(action == "set_difficulty")
		return change_difficulty(params["difficulty"])
	if(action == "restart_game")
		restart_game()
		return TRUE
	if(completed)
		return FALSE
	if(game_id == "finance")
		return finance_act(action, params)
	if(game_id == "sync")
		return sync_act(action, params)
	if(action in list("mine_open", "mine_flag", "triple_place", "pipe_rotate"))
		var/x = params["x"]
		var/y = params["y"]
		if(!IS_FINITE(x) || !IS_FINITE(y) || !ISINTEGER(x) || !ISINTEGER(y))
			return FALSE
	switch(action)
		if("dr_move")
			return dr_move(params["direction"])
		if("dr_rotate")
			return dr_rotate()
		if("dr_soft_drop")
			return dr_soft_drop()
		if("dr_hard_drop")
			return dr_hard_drop()
		if("triple_place")
			return triple_place(params["x"], params["y"])
		if("pipe_rotate")
			return pipe_rotate(params["x"], params["y"])
		if("pipe_flow")
			return pipe_start_flow()
		if("robo_add")
			return robo_add(params["command"], params["condition"])
		if("robo_clear")
			if(game_id != "robozzle" || length(robo_animation_steps))
				return FALSE
			robo_program.Cut()
			return TRUE
		if("robo_run")
			return robo_run()
		if("mine_open")
			return mine_open_cell(params["x"], params["y"])
		if("mine_flag")
			return mine_flag_cell(params["x"], params["y"])
		if("paper_decide")
			return papers_decide(params["decision"])
		if("research_click")
			return research_click(params["cell"])
	return FALSE

/datum/cyberpunk_corporate_minigame/proc/change_difficulty(level)
	if(game_id == "research" || !(level in list(1, 2, 3)) || level == difficulty)
		return FALSE
	difficulty = level
	restart_game()
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/restart_game()
	completed = FALSE
	awarded = 0
	result = ""
	progress = 0
	errors = 0
	dr_board = null
	dr_current_pill = null
	dr_next_pill = null
	triple_board = null
	triple_next_level = 1
	triple_merges = 0
	pipe_board = null
	pipe_flow_started = FALSE
	robo_program = list()
	robo_x = 0
	robo_y = 4
	robo_direction = "north"
	robo_stars = null
	robo_tiles = null
	robo_animation_steps = list()
	robo_animation_index = 0
	robo_animation_next_at = 0
	robo_animation_success = FALSE
	mine_bombs = null
	mine_open = list()
	mine_flags = list()
	papers_cases = null
	papers_index = 1
	research_active_cell = -1
	research_active_until = 0
	research_next_at = 0
	initialize_game()

/datum/cyberpunk_corporate_minigame
	/// Number of accounts receiving tracked funds at each hop, before the final payout.
	var/list/finance_rounds
	var/list/finance_funds
	var/list/finance_payments
	var/list/finance_trail
	var/finance_mismatch = FALSE

/datum/cyberpunk_corporate_minigame/proc/initialize_finance()
	switch(difficulty)
		if(1)
			finance_rounds = list(1, 1)
		if(3)
			finance_rounds = list(2, 3, 2, 1)
		else
			finance_rounds = list(2, 2, 1)
	finance_funds = list()
	finance_funds["A-[rand(100, 999)]"] = rand(80, 160) * 10
	finance_trail = list()
	finance_prepare_round()

/datum/cyberpunk_corporate_minigame/proc/finance_prepare_round()
	finance_mismatch = FALSE
	finance_payments = list()
	var/final_payout = progress == length(finance_rounds)
	var/width = final_payout ? 1 : finance_rounds[progress + 1]
	var/list/targets = list()
	var/prefix = ascii2text(66 + progress)
	for(var/i in 1 to 7)
		targets += "[prefix]-[i][rand(10, 99)]"
	shuffle_inplace(targets)

	// Each layer adds or removes at most one account. Shuffle which branch splits or merges.
	var/list/senders = shuffle(finance_funds)
	var/target_index = 1
	for(var/sender in senders)
		var/balance = finance_funds[sender]
		var/list/amounts = list(balance)
		var/list/reachable = list(0, balance)
		if(width > length(senders) && target_index == 1)
			var/part = round(balance * rand(32, 48) / 100)
			amounts = list(part, balance - part)
			reachable += amounts
		var/list/unused = targets.Copy()
		for(var/amount in amounts)
			var/recipient = targets[min(width, target_index)]
			target_index++
			unused -= recipient
			finance_add_payment(sender, recipient, amount)

		// A new decoy may never complete an existing subset to exactly the tracked balance.
		// There are at most four payments per sender, so this set stays small.
		for(var/i in 1 to 2)
			var/decoy = rand(round(balance / 5), balance - 1)
			while(((balance - decoy) in reachable) || (decoy in amounts))
				decoy++
			for(var/subtotal in reachable.Copy())
				if(subtotal + decoy < balance)
					reachable |= (subtotal + decoy)
			amounts += decoy
			finance_add_payment(sender, pick_n_take(unused), decoy)

		// Unrelated senders can transfer the correct amount, even in the final payout.
		if(length(senders) == 1)
			for(var/i in 1 to difficulty)
				var/other = "[ascii2text(65 + progress)]-[rand(100, 999)]"
				if(other == sender)
					other = "[ascii2text(65 + progress)]-0[i]0"
				finance_add_payment(other, pick_n_take(unused), balance)
	shuffle_inplace(finance_payments)

/datum/cyberpunk_corporate_minigame/proc/finance_add_payment(sender, recipient, amount)
	finance_payments += list(list("sender" = sender, "recipient" = recipient, "amount" = amount, "marked" = FALSE))

/datum/cyberpunk_corporate_minigame/proc/finance_data()
	return list(
		"funds" = finance_funds,
		"payments" = finance_payments,
		"trail" = finance_trail,
		"payout" = progress == length(finance_rounds),
		"mismatch" = finance_mismatch,
	)

/datum/cyberpunk_corporate_minigame/proc/finance_act(action, list/params)
	if(game_id != "finance" || completed || !islist(params) || !IS_FINITE(params["round"]) || params["round"] != progress)
		return FALSE
	if(action == "finance_toggle")
		var/index = params["index"]
		if(!IS_FINITE(index) || index < 1 || index > length(finance_payments) || index != round(index))
			return FALSE
		var/list/selected = finance_payments[index]
		var/mark = !selected["marked"]
		if(progress == length(finance_rounds))
			for(var/list/payment as anything in finance_payments)
				payment["marked"] = FALSE
		selected["marked"] = mark
		finance_mismatch = FALSE
		return TRUE
	if(action != "finance_confirm")
		return FALSE

	var/list/remaining = finance_funds.Copy()
	var/list/received = list()
	for(var/list/payment as anything in finance_payments)
		if(!payment["marked"])
			continue
		remaining[payment["sender"]] -= payment["amount"]
		received[payment["recipient"]] += payment["amount"]
	if(!length(received))
		return FALSE
	for(var/sender in remaining)
		if(remaining[sender] != 0)
			finance_mismatch = TRUE
			errors++
			if(errors >= 3)
				finish_game(FALSE)
			return TRUE
	finance_trail += jointext(finance_funds, " + ")
	finance_funds = received
	progress++
	if(progress > length(finance_rounds))
		finish_game(TRUE)
	else
		finance_prepare_round()
	return TRUE

/datum/cyberpunk_corporate_minigame
	var/list/sync_channels
	var/sync_hold_started
	var/sync_hold_duration

/datum/cyberpunk_corporate_minigame/proc/initialize_sync()
	sync_channels = list()
	sync_hold_started = null
	sync_hold_duration = (difficulty + 2) SECONDS
	for(var/index in 1 to (difficulty + 1))
		var/list/target = list("frequency" = rand(2, 6), "amplitude" = rand(2, 6), "phase" = rand(0, 7))
		var/list/settings = target.Copy()
		// Start with two controls out of tune on easy, all three otherwise.
		var/unchanged = difficulty == 1 ? pick("frequency", "amplitude", "phase") : null
		for(var/knob in settings)
			if(knob == unchanged)
				continue
			if(knob == "phase")
				settings[knob] = (target[knob] + rand(1, 7)) % 8
			else
				settings[knob] = 2 + ((target[knob] - 2 + rand(1, 4)) % 5)
		sync_channels += list(list(
			"target" = target,
			"settings" = settings,
			"reference" = sync_trace(index, target),
			"signal" = sync_trace(index, settings),
			"matched" = FALSE,
		))

/// One seamless sweep. Only the sampled heights of the reference leave the server.
/datum/cyberpunk_corporate_minigame/proc/sync_trace(index, list/settings)
	var/list/samples = list()
	for(var/point in 0 to 119)
		var/angle = point * 3 * settings["frequency"] + 45 * settings["phase"]
		var/height = sin(angle)
		switch(index)
			if(1)
				height += 0.3 * sin(2 * angle) - 0.2 * cos(3 * angle)
			if(2)
				height -= 0.15 * cos(2 * angle)
			if(3)
				height += 0.35 * sin(3 * angle)
			if(4)
				height -= 0.3 * sin(2 * angle) + 0.15 * cos(4 * angle)
		samples += round(4 * settings["amplitude"] * height, 1)
	return samples

/datum/cyberpunk_corporate_minigame/proc/sync_act(action, list/params)
	if(game_id != "sync" || completed || action != "sync_tune" || !islist(params))
		return FALSE
	var/index = params["channel"]
	var/knob = params["knob"]
	var/delta = params["delta"]
	if(!IS_FINITE(index) || !ISINTEGER(index) || index < 1 || index > length(sync_channels))
		return FALSE
	if(!(knob in list("frequency", "amplitude", "phase")) || !(delta in list(-1, 1)))
		return FALSE
	var/list/channel = sync_channels[index]
	var/list/settings = channel["settings"]
	var/value = settings[knob] + delta
	if(knob == "phase")
		value = (value + 8) % 8
	else if(value < 2 || value > 6)
		return FALSE
	if(channel["matched"])
		progress--
	settings[knob] = value
	channel["signal"] = sync_trace(index, settings)
	var/list/target = channel["target"]
	channel["matched"] = settings["frequency"] == target["frequency"] && settings["amplitude"] == target["amplitude"] && settings["phase"] == target["phase"]
	if(channel["matched"])
		progress++
	if(progress == length(sync_channels))
		sync_hold_started = world.time
	else if(!isnull(sync_hold_started))
		errors++
		sync_hold_started = null
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/sync_data()
	var/held = isnull(sync_hold_started) ? 0 : min(sync_hold_duration, world.time - sync_hold_started)
	if(!completed && held >= sync_hold_duration && progress == length(sync_channels))
		finish_game(TRUE)
	var/list/channels = list()
	for(var/list/channel as anything in sync_channels)
		channels += list(list(
			"settings" = channel["settings"],
			"signal" = channel["signal"],
			"reference" = channel["reference"],
			"matched" = channel["matched"],
		))
	return list("channels" = channels, "held" = held, "duration" = sync_hold_duration)

/datum/cyberpunk_corporate_minigame/proc/initialize_dr_mario()
	dr_board = list()
	for(var/y in 1 to 12)
		var/list/row = list()
		for(var/x in 1 to 8)
			row += list(null)
		dr_board += list(row)
	for(var/i in 1 to 4 * (difficulty + 1))
		var/x = rand(1, 8)
		var/y = rand(6, 12)
		while(dr_board[y][x])
			x = rand(1, 8)
			y = rand(6, 12)
		dr_board[y][x] = dr_cell(pick("red", "blue", "yellow"), "virus")
	dr_next_pill = make_dr_pill()
	spawn_dr_pill()

/datum/cyberpunk_corporate_minigame/proc/legacy_goal()
	switch(game_id)
		if("dr_mario")
			return 10 * difficulty
		if("triple_town")
			return 2 * difficulty + 1
		if("pipe_mania")
			return 1
		if("robozzle")
			return 2 * difficulty + 2
		if("minesweeper")
			return (difficulty + 3) ** 2 - length(mine_bombs)
		if("papers_please")
			return length(papers_cases)

/datum/cyberpunk_corporate_minigame/proc/dr_cell(color, kind)
	return list("color" = color, "kind" = kind)

/datum/cyberpunk_corporate_minigame/proc/make_dr_pill()
	return list("colors" = list(pick("red", "blue", "yellow"), pick("red", "blue", "yellow")))

/datum/cyberpunk_corporate_minigame/proc/spawn_dr_pill()
	dr_current_pill = dr_next_pill || make_dr_pill()
	dr_current_pill["x"] = 4
	dr_current_pill["y"] = 1
	dr_current_pill["rotation"] = 0
	dr_next_pill = make_dr_pill()
	if(!dr_pill_can_fit(dr_current_pill))
		finish_game(FALSE)

/datum/cyberpunk_corporate_minigame/proc/get_dr_pill_cells(list/pill)
	if(!pill)
		return list()
	var/x = pill["x"]
	var/y = pill["y"]
	var/rotation = pill["rotation"] % 4
	var/list/colors = pill["colors"]
	switch(rotation)
		if(0)
			return list(list("x" = x, "y" = y, "color" = colors[1]), list("x" = x + 1, "y" = y, "color" = colors[2]))
		if(1)
			return list(list("x" = x, "y" = y, "color" = colors[1]), list("x" = x, "y" = y + 1, "color" = colors[2]))
		if(2)
			return list(list("x" = x, "y" = y, "color" = colors[1]), list("x" = x - 1, "y" = y, "color" = colors[2]))
	return list(list("x" = x, "y" = y, "color" = colors[1]), list("x" = x, "y" = y - 1, "color" = colors[2]))

/datum/cyberpunk_corporate_minigame/proc/dr_pill_can_fit(list/pill)
	for(var/list/cell as anything in get_dr_pill_cells(pill))
		var/x = cell["x"]
		var/y = cell["y"]
		if(x < 1 || x > 8 || y < 1 || y > 12)
			return FALSE
		if(dr_board[y][x])
			return FALSE
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/dr_move(direction)
	if(game_id != "dr_mario" || completed || !dr_current_pill || !(direction in list("left", "right")))
		return FALSE
	var/list/moved = dr_current_pill.Copy()
	moved["x"] += direction == "left" ? -1 : 1
	if(dr_pill_can_fit(moved))
		dr_current_pill = moved
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/dr_rotate()
	if(game_id != "dr_mario" || completed || !dr_current_pill)
		return FALSE
	var/list/rotated = dr_current_pill.Copy()
	rotated["rotation"] = (rotated["rotation"] + 1) % 4
	if(dr_pill_can_fit(rotated))
		dr_current_pill = rotated
		return TRUE
	for(var/offset in list(-1, 1))
		var/list/kicked = rotated.Copy()
		kicked["x"] += offset
		if(dr_pill_can_fit(kicked))
			dr_current_pill = kicked
			return TRUE
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/dr_soft_drop()
	if(game_id != "dr_mario" || completed || !dr_current_pill)
		return FALSE
	var/list/moved = dr_current_pill.Copy()
	moved["y"] += 1
	if(dr_pill_can_fit(moved))
		dr_current_pill = moved
	else
		lock_dr_pill()
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/dr_hard_drop()
	if(game_id != "dr_mario" || completed || !dr_current_pill)
		return FALSE
	var/list/moved = dr_current_pill.Copy()
	moved["y"] += 1
	while(dr_pill_can_fit(moved))
		dr_current_pill = moved
		moved = dr_current_pill.Copy()
		moved["y"] += 1
	lock_dr_pill()
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/lock_dr_pill()
	for(var/list/cell as anything in get_dr_pill_cells(dr_current_pill))
		dr_board[cell["y"]][cell["x"]] = dr_cell(cell["color"], "pill")
	dr_current_pill = null
	resolve_dr_mario_board()
	if(progress >= legacy_goal())
		finish_game(TRUE)
		return
	spawn_dr_pill()

/datum/cyberpunk_corporate_minigame/proc/resolve_dr_mario_board()
	var/resolved_any = TRUE
	while(resolved_any)
		resolved_any = FALSE
		var/list/remove = list()
		for(var/y in 1 to 12)
			var/run_color
			var/list/run = list()
			for(var/x in 1 to 9)
				var/list/cell = x <= 8 ? dr_board[y][x] : null
				if(cell && cell["color"] == run_color)
					run += "[x],[y]"
				else
					if(length(run) >= 4)
						for(var/key in run)
							remove[key] = TRUE
					run_color = cell ? cell["color"] : null
					run = cell ? list("[x],[y]") : list()
		for(var/x in 1 to 8)
			var/run_color
			var/list/run = list()
			for(var/y in 1 to 13)
				var/list/cell = y <= 12 ? dr_board[y][x] : null
				if(cell && cell["color"] == run_color)
					run += "[x],[y]"
				else
					if(length(run) >= 4)
						for(var/key in run)
							remove[key] = TRUE
					run_color = cell ? cell["color"] : null
					run = cell ? list("[x],[y]") : list()
		if(length(remove))
			resolved_any = TRUE
			progress += 1
			for(var/key in remove)
				var/list/point = splittext(key, ",")
				dr_board[text2num(point[2])][text2num(point[1])] = null
			apply_dr_gravity()

/datum/cyberpunk_corporate_minigame/proc/apply_dr_gravity()
	var/moved = TRUE
	while(moved)
		moved = FALSE
		for(var/y in 11 to 1 step -1)
			for(var/x in 1 to 8)
				var/list/cell = dr_board[y][x]
				if(!cell || cell["kind"] == "virus" || dr_board[y + 1][x])
					continue
				dr_board[y + 1][x] = cell
				dr_board[y][x] = null
				moved = TRUE

/datum/cyberpunk_corporate_minigame/proc/get_dr_mario_board()
	var/list/board = list()
	for(var/y in 1 to 12)
		var/list/row = list()
		for(var/x in 1 to 8)
			var/list/cell = dr_board[y][x]
			row += list(cell ? cell.Copy() : null)
		board += list(row)
	for(var/list/active as anything in get_dr_pill_cells(dr_current_pill))
		var/x = active["x"]
		var/y = active["y"]
		if(x >= 1 && x <= 8 && y >= 1 && y <= 12)
			board[y][x] = dr_cell(active["color"], "active")
	return board

/datum/cyberpunk_corporate_minigame/proc/initialize_triple_town()
	triple_board = list(
		list(1, 1, 0, 0, 0, 0),
		list(0, 0, 0, -1, 0, 0),
		list(0, 0, 2, 0, 0, 0),
		list(0, 0, 2, 0, 0, 0),
		list(0, 0, 0, 0, 0, 0),
		list(0, 0, 0, 0, 0, 0),
	)
	if(difficulty >= 2)
		triple_board[4][5] = -2
		triple_board[6][1] = -1
	if(difficulty == 3)
		triple_board[1][5] = -1
		triple_board[5][2] = -2
	triple_next_level = 1

/datum/cyberpunk_corporate_minigame/proc/triple_place(x, y)
	if(game_id != "triple_town" || x < 0 || x > 5 || y < 0 || y > 5 || triple_board[y + 1][x + 1])
		return FALSE
	var/level = triple_next_level
	triple_board[y + 1][x + 1] = level
	if(level > 0)
		var/list/group = triple_connected_group(x, y, level)
		if(length(group) >= 3)
			for(var/key in group)
				var/list/point = splittext(key, ",")
				triple_board[text2num(point[2]) + 1][text2num(point[1]) + 1] = 0
			triple_board[y + 1][x + 1] = level + 1
			triple_merges++
			progress = triple_merges
			if(triple_merges >= legacy_goal())
				finish_game(TRUE)
	if(!triple_has_empty_cells())
		finish_game(FALSE)
	triple_next_level = pick(1, 1, 1, 2, -1, -2)
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/triple_has_empty_cells()
	for(var/list/row as anything in triple_board)
		for(var/value in row)
			if(!value)
				return TRUE
	return FALSE

/datum/cyberpunk_corporate_minigame/proc/triple_connected_group(start_x, start_y, level)
	var/list/found = list()
	var/list/queue = list("[start_x],[start_y]")
	while(length(queue))
		var/key = queue[1]
		queue.Cut(1, 2)
		if(found[key])
			continue
		var/list/point = splittext(key, ",")
		var/x = text2num(point[1])
		var/y = text2num(point[2])
		if(x < 0 || x > 5 || y < 0 || y > 5 || triple_board[y + 1][x + 1] != level)
			continue
		found[key] = TRUE
		for(var/list/delta in list(list(1, 0), list(-1, 0), list(0, 1), list(0, -1)))
			queue += "[x + delta[1]],[y + delta[2]]"
	return found

/datum/cyberpunk_corporate_minigame/proc/pipe_rotate(x, y)
	var/side = length(pipe_board)
	if(game_id != "pipe_mania" || pipe_flow_started || x < 0 || x >= side || y < 0 || y >= side)
		return FALSE
	var/list/part = pipe_board[y + 1][x + 1]
	part["rotation"] = (part["rotation"] + 1) % 4
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/pipe_start_flow()
	if(game_id != "pipe_mania" || pipe_flow_started)
		return FALSE
	pipe_flow_started = TRUE
	if(pipe_connected())
		progress = 1
		finish_game(TRUE)
	else
		finish_game(FALSE)
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/pipe_connections(type, rotation)
	if(type == "straight")
		return rotation % 2 ? list("east", "west") : list("north", "south")
	switch(rotation % 4)
		if(0) return list("north", "east")
		if(1) return list("east", "south")
		if(2) return list("south", "west")
	return list("west", "north")

/datum/cyberpunk_corporate_minigame/proc/pipe_connected()
	var/side = length(pipe_board)
	var/list/seen = list()
	var/list/queue = list("0,0")
	while(length(queue))
		var/key = queue[1]
		queue.Cut(1, 2)
		if(seen[key])
			continue
		seen[key] = TRUE
		var/list/point = splittext(key, ",")
		var/x = text2num(point[1])
		var/y = text2num(point[2])
		var/list/part = pipe_board[y + 1][x + 1]
		for(var/direction in pipe_connections(part["type"], part["rotation"]))
			var/list/delta = pipe_delta(direction)
			var/next_x = x + delta[1]
			var/next_y = y + delta[2]
			if(next_x < 0 || next_x >= side || next_y < 0 || next_y >= side)
				continue
			var/list/next_part = pipe_board[next_y + 1][next_x + 1]
			if(pipe_opposite(direction) in pipe_connections(next_part["type"], next_part["rotation"]))
				queue += "[next_x],[next_y]"
	return !!seen["0,[side - 1]"]

/datum/cyberpunk_corporate_minigame/proc/get_pipe_board()
	var/list/board = list()
	for(var/list/row as anything in pipe_board)
		var/list/data_row = list()
		for(var/list/part as anything in row)
			data_row += list(list("type" = part["type"], "rotation" = part["rotation"]))
		board += list(data_row)
	return board

/datum/cyberpunk_corporate_minigame/proc/pipe_delta(direction)
	switch(direction)
		if("north") return list(0, -1)
		if("south") return list(0, 1)
		if("east") return list(1, 0)
	return list(-1, 0)

/datum/cyberpunk_corporate_minigame/proc/pipe_opposite(direction)
	switch(direction)
		if("north") return "south"
		if("south") return "north"
		if("east") return "west"
	return "east"

/datum/cyberpunk_corporate_minigame/proc/pipe_direction_to(list/from_point, list/to_point)
	if(to_point[1] > from_point[1])
		return "east"
	if(to_point[1] < from_point[1])
		return "west"
	if(to_point[2] > from_point[2])
		return "south"
	return "north"

/datum/cyberpunk_corporate_minigame/proc/pipe_part_for_directions(list/directions)
	if(("north" in directions) && ("south" in directions))
		return list("straight", 0)
	if(("east" in directions) && ("west" in directions))
		return list("straight", 1)
	if(("north" in directions) && ("east" in directions))
		return list("corner", 0)
	if(("east" in directions) && ("south" in directions))
		return list("corner", 1)
	if(("south" in directions) && ("west" in directions))
		return list("corner", 2)
	if(("west" in directions) && ("north" in directions))
		return list("corner", 3)
	if(("east" in directions) || ("west" in directions))
		return list("straight", 1)
	return list("straight", 0)

/datum/cyberpunk_corporate_minigame/proc/initialize_robozzle()
	// Each prefix can be collected in one program, with at most four turns.
	var/list/star_patterns = list(
		list("0,3", "0,2", "1,2", "2,2", "2,1", "2,0", "3,0", "4,0"),
		list("0,3", "1,3", "2,3", "2,2", "2,1", "2,0", "3,0", "4,0"),
		list("0,3", "0,2", "0,1", "1,1", "2,1", "2,2", "2,3", "3,3"),
		list("0,3", "1,3", "2,3", "3,3", "3,2", "2,2", "2,1", "2,0"),
	)
	var/list/path = pick(star_patterns)
	robo_stars = list()
	for(var/i in 1 to legacy_goal())
		robo_stars[path[i]] = TRUE
	var/list/colors = list("red", "blue", "green")
	robo_tiles = list()
	for(var/y in 0 to 4)
		var/list/row = list()
		for(var/x in 0 to 4)
			row += pick(colors)
		robo_tiles += list(row)
	robo_x = 0
	robo_y = 4
	robo_direction = "north"

/datum/cyberpunk_corporate_minigame/proc/robo_add(command, condition)
	if(game_id != "robozzle" || length(robo_animation_steps) || !(command in list("forward", "left", "right")) || !(condition in list("red", "green", "blue")) || length(robo_program) >= 12)
		return FALSE
	robo_program += "[condition]:[command]"
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/robo_run()
	if(game_id != "robozzle" || !length(robo_program) || length(robo_animation_steps))
		return FALSE
	var/sim_x = 0
	var/sim_y = 4
	var/sim_direction = "north"
	var/list/sim_stars = robo_stars.Copy()
	robo_animation_steps = list()
	robo_animation_index = 0
	robo_animation_success = FALSE
	for(var/entry in robo_program)
		var/list/parts = splittext(entry, ":")
		var/condition = parts[1]
		var/command = parts[2]
		var/tile_color = robo_tiles[sim_y + 1][sim_x + 1]
		if(condition != tile_color)
			continue
		if(command == "left")
			sim_direction = robo_turn_from(sim_direction, -1)
		else if(command == "right")
			sim_direction = robo_turn_from(sim_direction, 1)
		else
			var/list/delta = pipe_delta(sim_direction)
			sim_x += delta[1]
			sim_y += delta[2]
			if(sim_x < 0 || sim_x > 4 || sim_y < 0 || sim_y > 4)
				return TRUE
		var/key = "[sim_x],[sim_y]"
		var/collected_key = null
		if(sim_stars[key])
			sim_stars -= key
			collected_key = key
		robo_animation_steps += list(list("x" = sim_x, "y" = sim_y, "direction" = sim_direction, "collected" = collected_key))
	robo_animation_success = !length(sim_stars)
	robo_x = 0
	robo_y = 4
	robo_direction = "north"
	robo_animation_next_at = world.time
	if(!length(robo_animation_steps) && robo_animation_success)
		finish_game(TRUE)
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/robo_turn_from(direction, amount)
	var/list/directions = list("north", "east", "south", "west")
	var/index = directions.Find(direction)
	return directions[((index - 1 + amount + 4) % 4) + 1]

/datum/cyberpunk_corporate_minigame/proc/advance_robo_animation()
	if(game_id != "robozzle" || !length(robo_animation_steps) || world.time < robo_animation_next_at)
		return
	robo_animation_index++
	var/list/step = robo_animation_steps[robo_animation_index]
	robo_x = step["x"]
	robo_y = step["y"]
	robo_direction = step["direction"]
	var/collected_key = step["collected"]
	if(collected_key && robo_stars[collected_key])
		robo_stars -= collected_key
		progress++
	if(robo_animation_index >= length(robo_animation_steps))
		robo_animation_steps = list()
		robo_animation_index = 0
		if(robo_animation_success)
			finish_game(TRUE)
		return
	robo_animation_next_at = world.time + 3

/datum/cyberpunk_corporate_minigame/proc/initialize_minesweeper(exclude)
	var/side = difficulty + 3
	var/list/available = list()
	for(var/y in 0 to side - 1)
		for(var/x in 0 to side - 1)
			var/key = "[x],[y]"
			if(key != exclude)
				available += key
	mine_bombs = list()
	for(var/i in 1 to 3 * difficulty - 1)
		mine_bombs[pick_n_take(available)] = TRUE

/datum/cyberpunk_corporate_minigame/proc/initialize_papers()
	var/list/pool = list(
		list("product" = "Партия аптечек", "price" = 40, "budget" = 60, "demand" = 80, "profile" = "Стабильный", "expected" = "approve"),
		list("product" = "Нейростимулятор", "price" = 75, "budget" = 60, "demand" = 85, "profile" = "Стабильный", "expected" = "adjust"),
		list("product" = "Неизвестный сплав", "price" = 35, "budget" = 70, "demand" = 20, "profile" = "Стабильный", "expected" = "reject"),
		list("product" = "Перевозка органов", "price" = 55, "budget" = 55, "demand" = 75, "profile" = "Стабильный", "expected" = "approve"),
		list("product" = "Пустой контракт", "price" = 15, "budget" = 80, "demand" = 85, "profile" = "Нестабильный", "expected" = "reject"),
		list("product" = "Шасси дрона", "price" = 90, "budget" = 70, "demand" = 90, "profile" = "Стабильный", "expected" = "adjust"),
	)
	papers_cases = list()
	for(var/i in 1 to 2 * difficulty)
		papers_cases += list(pick_n_take(pool))

/datum/cyberpunk_corporate_minigame/proc/robo_turn(amount)
	var/list/directions = list("north", "east", "south", "west")
	var/index = directions.Find(robo_direction)
	return directions[((index - 1 + amount + 4) % 4) + 1]

/datum/cyberpunk_corporate_minigame/proc/mine_open_cell(x, y)
	var/side = difficulty + 3
	if(game_id != "minesweeper" || x < 0 || x >= side || y < 0 || y >= side)
		return FALSE
	var/key = "[x],[y]"
	if(mine_flags[key] || mine_open[key])
		return FALSE
	if(!length(mine_open) && mine_bombs[key])
		initialize_minesweeper(key)
	if(mine_bombs[key])
		mine_open[key] = TRUE
		finish_game(FALSE)
		return TRUE
	mine_reveal_safe(x, y)
	progress = length(mine_open)
	if(progress >= legacy_goal())
		finish_game(TRUE)
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/mine_flag_cell(x, y)
	var/side = difficulty + 3
	if(game_id != "minesweeper" || x < 0 || x >= side || y < 0 || y >= side)
		return FALSE
	var/key = "[x],[y]"
	if(mine_open[key])
		return FALSE
	if(mine_flags[key])
		mine_flags -= key
	else
		mine_flags[key] = TRUE
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/mine_reveal_safe(start_x, start_y)
	var/side = difficulty + 3
	var/list/queue = list("[start_x],[start_y]")
	while(length(queue))
		var/key = queue[1]
		queue.Cut(1, 2)
		if(mine_open[key] || mine_bombs[key] || mine_flags[key])
			continue
		mine_open[key] = TRUE
		var/list/point = splittext(key, ",")
		var/x = text2num(point[1])
		var/y = text2num(point[2])
		if(mine_count_neighbors(x, y))
			continue
		for(var/offset_x in -1 to 1)
			for(var/offset_y in -1 to 1)
				if(offset_x || offset_y)
					var/next_x = x + offset_x
					var/next_y = y + offset_y
					if(next_x >= 0 && next_x < side && next_y >= 0 && next_y < side)
						queue += "[next_x],[next_y]"

/datum/cyberpunk_corporate_minigame/proc/mine_count_neighbors(x, y)
	var/count = 0
	for(var/offset_x in -1 to 1)
		for(var/offset_y in -1 to 1)
			if(offset_x || offset_y)
				count += !!mine_bombs["[x + offset_x],[y + offset_y]"]
	return count

/datum/cyberpunk_corporate_minigame/proc/get_mine_board()
	var/side = difficulty + 3
	var/list/board = list()
	for(var/y in 0 to side - 1)
		var/list/row = list()
		for(var/x in 0 to side - 1)
			var/key = "[x],[y]"
			row += list(list("open" = !!mine_open[key], "flag" = !!mine_flags[key], "bomb" = !!mine_bombs[key] && (mine_open[key] || completed), "around" = mine_open[key] ? mine_count_neighbors(x, y) : 0))
		board += list(row)
	return board

/datum/cyberpunk_corporate_minigame/proc/papers_decide(decision)
	if(game_id != "papers_please" || !(decision in list("approve", "reject", "adjust")))
		return FALSE
	var/list/current = papers_index <= length(papers_cases) ? papers_cases[papers_index] : null
	if(!current || decision != current["expected"])
		finish_game(FALSE)
		return TRUE
	progress++
	papers_index++
	if(papers_index > length(papers_cases))
		finish_game(TRUE)
	return TRUE

/datum/cyberpunk_corporate_minigame/proc/update_research_target()
	if(game_id != "research")
		return
	if(research_active_cell > 0 && world.time <= research_active_until)
		return
	if(research_active_cell > 0)
		research_active_cell = -1
		research_next_at = world.time + rand(6, 14)
	if(world.time < research_next_at)
		return
	research_active_cell = rand(1, 9)
	research_active_until = world.time + rand(12, 20)

/datum/cyberpunk_corporate_minigame/proc/research_click(cell)
	if(game_id != "research" || !IS_FINITE(cell) || !ISINTEGER(cell) || cell < 1 || cell > 9)
		return FALSE
	update_research_target()
	if(cell != research_active_cell)
		return TRUE
	if(upload_research())
		progress++
	research_active_cell = -1
	research_active_until = 0
	research_next_at = world.time + rand(4, 10)
	return TRUE

/obj/machinery/computer/corporate_data_terminal/benn
	name = "Benn data terminal"
	corporation_id = "benn"
	data_type = "bio"
	light_color = COLOR_GREEN
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/benn

/obj/machinery/computer/corporate_data_terminal/ryaznov
	name = "Ryaznov data terminal"
	corporation_id = "ryaznov"
	data_type = "engineering"
	light_color = COLOR_ORANGE
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/ryaznov

/obj/machinery/computer/corporate_data_terminal/starlight
	name = "Starlight data terminal"
	corporation_id = "starlight"
	data_type = "market"
	light_color = COLOR_CYAN
	circuit = /obj/item/circuitboard/computer/corporate_data_terminal/starlight

// Hand-held field analyzers feed the same corporate data store as data terminals.
/obj/item/cyberpunk_corporate_analyzer
	parent_type = /obj/item/analyzer
	name = "corporate field analyzer"
	desc = "A corporate field analyzer for turning approved scans into research data."
	tool_behaviour = null
	var/corporation_id
	var/data_type = "general"
	var/scan_time = 15 SECONDS
	var/data_amount = 1

/obj/item/cyberpunk_corporate_analyzer/proc/can_scan_target(atom/target)
	return FALSE

/obj/item/cyberpunk_corporate_analyzer/proc/get_scan_time(mob/living/user)
	return round(scan_time * user.get_cyberpunk_analysis_time_multiplier())

/obj/item/cyberpunk_corporate_analyzer/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!can_scan_target(interacting_with))
		to_chat(user, span_warning("[src] cannot process [interacting_with]."))
		return ITEM_INTERACT_BLOCKING
	var/actual_scan_time = get_scan_time(user)
	user.visible_message(span_notice("[user] starts scanning [interacting_with] with [src]."), span_notice("You start scanning [interacting_with]."))
	if(!do_after(user, actual_scan_time, target = interacting_with, stamina_cost_per_second = 0))
		return ITEM_INTERACT_BLOCKING
	if(QDELETED(src) || QDELETED(interacting_with) || !user.is_holding(src) || !can_scan_target(interacting_with))
		to_chat(user, span_warning("The sample is no longer available for analysis."))
		return ITEM_INTERACT_BLOCKING
	if(!SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, data_type, data_amount, 0, "[src] scan of [interacting_with] by [user.real_name || user.name]"))
		to_chat(user, span_warning("[src] cannot upload its scan result."))
		return ITEM_INTERACT_BLOCKING
	user.visible_message(span_notice("[user] completes a scan with [src]."), span_notice("The scan uploads [data_amount] [data_type] data to the corporate network."))
	return ITEM_INTERACT_SUCCESS

/obj/item/cyberpunk_corporate_analyzer/benn
	name = "Benn biomedical scanner"
	desc = "A Benn biomedical scanner for analyzing living organisms."
	corporation_id = CYBERPUNK_CORP_BENN
	data_type = "bio"
	icon_state = "health_adv"
	inhand_icon_state = "analyzer"

/obj/item/cyberpunk_corporate_analyzer/benn/can_scan_target(atom/target)
	return isliving(target)

/obj/item/cyberpunk_corporate_analyzer/ryaznov
	name = "Ryaznov machine reader"
	desc = "A Ryaznov reader for wreckage, vehicle parts, robotics, mechs, rigs and cybernetic implants."
	corporation_id = CYBERPUNK_CORP_RYAZNOV
	data_type = "engineering"
	icon_state = "analyzer"
	inhand_icon_state = "analyzer"

/obj/item/cyberpunk_corporate_analyzer/ryaznov/can_scan_target(atom/target)
	return istype(target, /obj/structure/mecha_wreckage) || istype(target, /obj/item/cyberpunk_vehicle_part) || issilicon(target) || isdrone(target) || istype(target, /obj/vehicle/sealed/mecha) || istype(target, /obj/item/mod/control) || istype(target, /obj/item/organ/cyberimp)

/obj/item/cyberpunk_corporate_analyzer/starlight
	name = "Starlight spectral analyzer"
	desc = "A Starlight spectral analyzer for characterizing ore, alloys and transport equipment."
	corporation_id = CYBERPUNK_CORP_STARLIGHT
	data_type = "market"
	icon_state = "analyzer"
	inhand_icon_state = "analyzer"

/obj/item/cyberpunk_corporate_analyzer/starlight/can_scan_target(atom/target)
	return istype(target, /obj/item/stack/ore) || istype(target, /obj/item/stack/sheet) || istype(target, /obj/machinery) || istype(target, /obj/vehicle)

/datum/outfit/job/doctor/cyberpunk_benn_ripper
	back = null
	r_hand = /obj/item/storage/briefcase/cyberpunk_kit/staff
	name = "Benn Agent"
	jobtype = /datum/job/cyberpunk/corporate/benn_agent
	uniform = /obj/item/clothing/under/cyberpunk_formal/shirt/benn
	suit = /obj/item/clothing/suit/jacket/cyberpunk_formal/benn
	suit_store = null
	r_pocket = /obj/item/flashlight/pen
	shoes = /obj/item/clothing/shoes/workboots/black
	backpack_contents = list(/obj/item/cyberpunk_corporate_analyzer/benn = 1)

/datum/outfit/job/doctor/cyberpunk_benn_ripper/pre_equip(mob/living/carbon/human/person, visuals_only)
	. = ..()
	uniform = cyberpunk_staff_uniform(CYBERPUNK_CORP_BENN, "agent", person.physique == FEMALE)

/datum/outfit/job/doctor/cyberpunk_benn_ripper/specialist
	r_hand = null
	name = "Benn Specialist"
	jobtype = /datum/job/cyberpunk/corporate/benn_ripper
	uniform = /obj/item/clothing/under/cyberpunk_formal/three_piece/benn
	suit = null
	back = null
	backpack_contents = null
	box = null
	l_pocket = /obj/item/cyberpunk_corporate_analyzer/benn

/datum/outfit/job/doctor/cyberpunk_benn_ripper/specialist/pre_equip(mob/living/carbon/human/person, visuals_only)
	. = ..()
	uniform = cyberpunk_staff_uniform(CYBERPUNK_CORP_BENN, "specialist", person.physique == FEMALE)
	back = null

/datum/outfit/job/doctor/cyberpunk_benn_ripper/specialist/get_types_to_preload()
	return ..() + /obj/item/clothing/under/cyberpunk_formal/dress/benn

/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer
	back = null
	r_hand = /obj/item/storage/briefcase/cyberpunk_kit/staff
	name = "Ryaznov Agent"
	jobtype = /datum/job/cyberpunk/corporate/ryaznov_agent
	uniform = /obj/item/clothing/under/cyberpunk_formal/shirt/ryaznov
	suit = /obj/item/clothing/suit/jacket/cyberpunk_formal/ryaznov
	head = null
	shoes = /obj/item/clothing/shoes/workboots/black
	backpack_contents = list(
		/obj/item/construction/rcd/loaded = 1,
		/obj/item/cyberpunk_corporate_analyzer/ryaznov = 1,
		/obj/item/clothing/head/utility/hardhat/welding/up = 1,
	)

/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer/pre_equip(mob/living/carbon/human/person, visuals_only)
	. = ..()
	var/feminine = person.physique == FEMALE
	uniform = cyberpunk_staff_uniform(CYBERPUNK_CORP_RYAZNOV, "agent", feminine)
	suit = feminine ? null : /obj/item/clothing/suit/jacket/cyberpunk_formal/ryaznov

/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer/specialist
	name = "Ryaznov Specialist"
	jobtype = /datum/job/cyberpunk/corporate/ryaznov_engineer
	suit = null
	back = null
	backpack_contents = null
	box = null
	l_hand = /obj/item/construction/rcd/loaded
	r_hand = /obj/item/cyberpunk_corporate_analyzer/ryaznov

/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer/specialist/pre_equip(mob/living/carbon/human/person, visuals_only)
	. = ..()
	uniform = /obj/item/clothing/under/cyberpunk_formal/shirt/ryaznov
	suit = null
	back = null

/datum/outfit/job/cargo_tech/cyberpunk_starlight_logist
	back = null
	r_hand = /obj/item/storage/briefcase/cyberpunk_kit/staff
	name = "Starlight Agent"
	jobtype = /datum/job/cyberpunk/corporate/starlight_agent
	uniform = /obj/item/clothing/under/cyberpunk_formal/shirt/starlight
	suit = /obj/item/clothing/suit/jacket/cyberpunk_formal/starlight
	shoes = /obj/item/clothing/shoes/workboots/black
	backpack_contents = list(
		/obj/item/boxcutter = 1,
		/obj/item/cyberpunk_corporate_analyzer/starlight = 1,
	)

/datum/outfit/job/cargo_tech/cyberpunk_starlight_logist/pre_equip(mob/living/carbon/human/person, visuals_only)
	. = ..()
	uniform = cyberpunk_staff_uniform(CYBERPUNK_CORP_STARLIGHT, "agent", person.physique == FEMALE)

/datum/outfit/job/cargo_tech/cyberpunk_starlight_logist/specialist
	r_hand = null
	name = "Starlight Specialist"
	jobtype = /datum/job/cyberpunk/corporate/starlight_logist
	suit = null
	back = null
	backpack_contents = null
	box = null
	l_pocket = /obj/item/boxcutter
	r_pocket = /obj/item/cyberpunk_corporate_analyzer/starlight

/obj/item/cyberpunk_corporate_analyzer/benn/field_medical
	name = "медицинский анализатор полевой бригады"
	desc = "Анализатор полевой медицины. Отправляет данные обследований в сеть бригады."
	corporation_id = CYBERPUNK_CORP_MEDICAL

/obj/item/cyberpunk_corporate_analyzer/ho_shi
	name = "анализатор аугментики Ho Shi"
	desc = "Анализатор киберимплантов и компонентов экипировки."
	corporation_id = CYBERPUNK_CORP_HO_SHI
	data_type = "augmentation"

/obj/item/cyberpunk_corporate_analyzer/ho_shi/can_scan_target(atom/target)
	return istype(target, /obj/item/organ/cyberimp) || istype(target, /obj/item/cyberpunk_item_module)

/obj/item/cyberpunk_corporate_analyzer/blackrock
	name = "сетевой анализатор Blackrock"
	desc = "Анализатор исследовательских серверов и камер наблюдения."
	corporation_id = CYBERPUNK_CORP_BLACKROCK
	data_type = "network"

/obj/item/cyberpunk_corporate_analyzer/blackrock/can_scan_target(atom/target)
	return istype(target, /obj/machinery/rnd/server) || istype(target, /obj/machinery/camera)

/datum/outfit/job/doctor/cyberpunk_benn_ripper/field_medical
	name = "Агент Кримсон Тим"
	jobtype = /datum/job/cyberpunk/corporate/field_medical_agent
	backpack_contents = list(/obj/item/cyberpunk_corporate_analyzer/benn/field_medical = 1)

/datum/outfit/job/engineer/cyberpunk_ryaznov_engineer/ho_shi
	name = "Ho Shi Agent"
	jobtype = /datum/job/cyberpunk/corporate/ho_shi_agent
	backpack_contents = list(/obj/item/cyberpunk_corporate_analyzer/ho_shi = 1)

/datum/outfit/job/security/cyberpunk_blackrock
	name = "Blackrock Agent"
	jobtype = /datum/job/cyberpunk/corporate/blackrock_agent
	backpack_contents = list(
		/obj/item/evidencebag = 1,
		/obj/item/cyberpunk_corporate_analyzer/blackrock = 1,
	)

/datum/outfit/job/cyberpunk_representative
	name = "Corporate Representative"
	id = /obj/item/card/id/advanced/silver
	back = null
	box = null
	uniform = /obj/item/clothing/under/cyberpunk_formal/three_piece
	gloves = /obj/item/clothing/gloves/color/white
	shoes = /obj/item/clothing/shoes/laceup
	glasses = /obj/item/clothing/glasses/sunglasses
	l_hand = /obj/item/storage/briefcase/cyberpunk_representative

/datum/outfit/job/cyberpunk_representative/benn
	name = "Benn Representative"
	jobtype = /datum/job/cyberpunk/corporate/benn_representative
	id_trim = /datum/id_trim/job/chief_medical_officer
	uniform = /obj/item/clothing/under/cyberpunk_formal/three_piece/representative/benn
	belt = /obj/item/modular_computer/pda/heads/cmo
	ears = /obj/item/radio/headset/heads/cmo
	l_pocket = /obj/item/laser_pointer/blue
	r_pocket = /obj/item/pinpointer/crew
	l_hand = /obj/item/storage/briefcase/cyberpunk_representative/benn
	skillchips = list(/obj/item/skillchip/entrails_reader)

/datum/outfit/job/cyberpunk_representative/ryaznov
	name = "Ryaznov Representative"
	jobtype = /datum/job/cyberpunk/corporate/ryaznov_representative
	id_trim = /datum/id_trim/job/chief_engineer
	uniform = /obj/item/clothing/under/cyberpunk_formal/three_piece/representative/ryaznov
	belt = /obj/item/storage/belt/utility/chief/full
	ears = /obj/item/radio/headset/heads/ce
	l_pocket = /obj/item/modular_computer/pda/heads/ce
	pda_slot = ITEM_SLOT_LPOCKET
	l_hand = /obj/item/storage/briefcase/cyberpunk_representative/ryaznov
	skillchips = list(/obj/item/skillchip/job/engineer)

/datum/outfit/job/cyberpunk_representative/starlight
	name = "Starlight Representative"
	jobtype = /datum/job/cyberpunk/corporate/starlight_representative
	id_trim = /datum/id_trim/job/quartermaster
	uniform = /obj/item/clothing/under/cyberpunk_formal/three_piece/representative/starlight
	belt = /obj/item/modular_computer/pda/heads/quartermaster
	ears = /obj/item/radio/headset/heads/qm
	l_hand = /obj/item/storage/briefcase/cyberpunk_representative/starlight

/datum/outfit/job/cyberpunk_representative/field_medical
	name = "Представитель Кримсон Тим"
	jobtype = /datum/job/cyberpunk/corporate/field_medical_representative
	belt = /obj/item/modular_computer/pda/medical
	ears = /obj/item/radio/headset/headset_med

/datum/outfit/job/cyberpunk_representative/ho_shi
	name = "Ho Shi Representative"
	jobtype = /datum/job/cyberpunk/corporate/ho_shi_representative
	belt = /obj/item/modular_computer/pda/science
	ears = /obj/item/radio/headset/headset_sci

/datum/outfit/job/cyberpunk_representative/blackrock
	name = "Blackrock Representative"
	jobtype = /datum/job/cyberpunk/corporate/blackrock_representative
	belt = /obj/item/modular_computer/pda/security
	ears = /obj/item/radio/headset/headset_sec

/mob/living/verb/create_cyberpunk_corporate_terminal()
	set name = "(TEMP) Create Corporate Terminal"
	set desc = "Temporarily create a restricted corporate terminal for test maps and pre-release setup."
	set category = null

	var/list/choices = list(
		"Benn" = /obj/machinery/computer/corporate_terminal/benn,
		"Ryaznov" = /obj/machinery/computer/corporate_terminal/ryaznov,
		"Starlight" = /obj/machinery/computer/corporate_terminal/starlight,
		"Government" = /obj/machinery/computer/corporate_terminal/government,
		"Council Emergency" = /obj/machinery/computer/security/cyberpunk_council_emergency,
	)
	var/choice = tgui_input_list(src, "Choose a corporate terminal.", "Corporate Terminal", choices)
	if(!choice)
		return
	var/terminal_type = choices[choice]
	new terminal_type(get_turf(src))

/datum/cyberpunk_corporations_verb_ui
	var/selected_corporation_id

/datum/cyberpunk_corporations_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_corporations_verb_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosCorporations", "Корпорации")
		ui.open()

/datum/cyberpunk_corporations_verb_ui/ui_data(mob/user)
	return cyberpunk_corporations_ui_data(user, selected_corporation_id)

/datum/cyberpunk_corporations_verb_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		selected_corporation_id = params["corporation_id"]
		return TRUE
	return cyberpunk_corporations_ui_act(action, params, ui.user)

/obj/machinery/computer/corporate_terminal/government
	name = "government corporate terminal"
	desc = "A restricted city government terminal for taxes, council votes and emergency directives."
	corporation_id = "government"
	corp_manufacturer = "Government"
	light_color = COLOR_RED
	circuit = /obj/item/circuitboard/computer/corporate_terminal/government

/obj/machinery/computer/security/cyberpunk_council_emergency
	name = "council emergency monitor"
	desc = "Терминал совета для голосований, подтверждения директив и вызова полиции."
	icon_screen = "security"
	icon_keyboard = "security_key"
	light_color = COLOR_RED
	circuit = /obj/item/circuitboard/computer/cyberpunk_council_emergency
	network = list(CAMERANET_NETWORK_SS13)
	resistance_flags = FIRE_PROOF | ACID_PROOF
	req_one_access = list("city:council", "government:all", "corp:benn:head", "corp:ryaznov:head", "corp:starlight:head")

/obj/machinery/computer/security/cyberpunk_council_emergency/proc/authorized(mob/user)
	return isliving(user) && check_cyberpunk_crypto_access(user)

/obj/machinery/computer/security/cyberpunk_council_emergency/ui_interact(mob/user, datum/tgui/ui)
	if(!authorized(user))
		to_chat(user, span_warning("Council emergency access denied."))
		return
	return ..()

/obj/machinery/computer/security/cyberpunk_council_emergency/ui_assets(mob/user)
	. = ..()
	if(cyberpunk_city_staff_enabled())
		. = (. || list()) + get_asset_datum(/datum/asset/simple/cyberpunk_dispatch_maps)

/obj/machinery/computer/security/cyberpunk_council_emergency/ui_data(mob/user)
	. = ..()
	.["staffDispatch"] = cyb_staff_dispatch_ui_data(user, null)
	var/list/council = SScyberpunk_corporations.get_cyberpunk_government_council_ui()
	var/list/last_dispatch = length(SScyberpunk_corporations.cyberpunk_government_dispatch_history) ? SScyberpunk_corporations.cyberpunk_government_dispatch_history[length(SScyberpunk_corporations.cyberpunk_government_dispatch_history)] : null
	.["councilEmergency"] = list(
		"active" = council["emergencyActive"],
		"inserted" = council["yesVotes"],
		"required" = council["requiredVotes"],
		"pendingDirective" = council["pendingDirective"],
		"directiveVotes" = council["directiveVotes"],
		"requiredDirectiveVotes" = council["requiredDirectiveVotes"],
		"lastDispatch" = islist(last_dispatch) ? last_dispatch["target"] : null,
	)

/obj/machinery/computer/security/cyberpunk_council_emergency/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(action == "staff_dispatch")
		if(authorized(ui.user) && ui.user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
			cyb_staff_dispatch_ui_act(ui.user, null, params)
		return TRUE
	if(action in list("council_insert_chip", "council_sign_directive", "council_dispatch_camera", "council_dispatch_area", "council_dispatch_visible"))
		var/mob/living/user = ui.user
		if(!istype(user))
			return TRUE
		switch(action)
			if("council_insert_chip", "council_sign_directive")
				var/obj/item/cyberpunk_council_emergency_chip/chip = user.get_active_held_item()
				if(!istype(chip))
					to_chat(user, span_warning("Hold a council emergency chip in your active hand."))
					return TRUE
				insert_council_emergency_chip(user, chip, action == "council_sign_directive")
			if("council_dispatch_camera")
				dispatch_council_emergency_to_camera(user)
			if("council_dispatch_area")
				dispatch_council_emergency_to_area(user)
			if("council_dispatch_visible")
				dispatch_council_emergency_to_visible_target(user)
		SStgui.update_uis(src)
		return TRUE
	return ..()

/obj/machinery/computer/security/cyberpunk_council_emergency/attackby(obj/item/attacking_item, mob/user, list/modifiers, list/attack_modifiers)
	var/obj/item/cyberpunk_council_emergency_chip/chip = attacking_item
	if(!istype(chip))
		return ..()
	var/mob/living/living_user = user
	if(!istype(living_user))
		return
	insert_council_emergency_chip(living_user, chip)

/obj/machinery/computer/security/cyberpunk_council_emergency/proc/insert_council_emergency_chip(mob/living/living_user, obj/item/cyberpunk_council_emergency_chip/chip, directive_ballot = FALSE)
	if(!authorized(living_user) || !SScyberpunk_corporations.insert_cyberpunk_government_emergency_chip(living_user, chip, src, directive_ballot = directive_ballot))
		to_chat(living_user, span_warning("Чип не принят. Проверь, что он твой и голосование открыто."))
		return
	playsound(src, 'sound/machines/terminal/terminal_insert_disc.ogg', 25, FALSE)
	SStgui.update_uis(src)

/obj/machinery/computer/security/cyberpunk_council_emergency/examine(mob/user)
	. = ..()
	var/list/council = SScyberpunk_corporations.get_cyberpunk_government_council_ui()
	. += span_notice("Emergency chips: [council["yesVotes"]]/[council["requiredVotes"]].")
	if(council["emergencyActive"])
		. += span_warning("Emergency dispatch mode is active.")

/obj/machinery/computer/security/cyberpunk_council_emergency/proc/can_dispatch(mob/user)
	if(!authorized(user))
		to_chat(user, span_warning("Council emergency access denied."))
		return FALSE
	if(!SScyberpunk_corporations.cyberpunk_government_emergency_active)
		to_chat(user, span_warning("Emergency mode is not active. Insert enough council chips first."))
		return FALSE
	return TRUE

/obj/machinery/computer/security/cyberpunk_council_emergency/proc/dispatch_council_emergency_to_camera(mob/living/user)
	if(!can_dispatch(user))
		return
	if(!active_camera?.can_use())
		to_chat(user, span_warning("No active camera selected."))
		return
	SScyberpunk_corporations.dispatch_cyberpunk_government_police(active_camera, user, "camera: [active_camera.c_tag || active_camera.name]")

/obj/machinery/computer/security/cyberpunk_council_emergency/proc/dispatch_council_emergency_to_area(mob/living/user)
	if(!can_dispatch(user))
		return
	var/list/area_choices = list()
	for(var/area/area_instance as anything in GLOB.areas)
		if(!istype(area_instance, /area/cyberpunk/city))
			continue
		var/turf/target_turf = cyberpunk_council_emergency_area_turf(area_instance)
		if(!target_turf)
			continue
		area_choices["[area_instance.name] ([area_instance.type])"] = target_turf
	var/choice = tgui_input_list(user, "Choose a city area.", name, area_choices)
	if(!choice)
		return
	var/turf/target_turf = area_choices[choice]
	SScyberpunk_corporations.dispatch_cyberpunk_government_police(target_turf, user, "[choice]")

/obj/machinery/computer/security/cyberpunk_council_emergency/proc/dispatch_council_emergency_to_visible_target(mob/living/user)
	if(!can_dispatch(user))
		return
	var/list/target_choices = list()
	for(var/atom/movable/target in view(12, user))
		if(target == user || target == src)
			continue
		target_choices["[target.name] ([get_area_name(target, TRUE)])"] = target
	var/choice = tgui_input_list(user, "Choose a visible target.", name, target_choices)
	if(!choice)
		return
	var/atom/target = target_choices[choice]
	SScyberpunk_corporations.dispatch_cyberpunk_government_police(target, user, "[choice]")

/obj/machinery/computer/security/cyberpunk_council_emergency/verb/dispatch_police_to_camera()
	set name = "Dispatch police to active camera"
	set category = "Object"
	set src in oview(1)

	dispatch_council_emergency_to_camera(usr)

/obj/machinery/computer/security/cyberpunk_council_emergency/verb/dispatch_police_to_area()
	set name = "Dispatch police to city area"
	set category = "Object"
	set src in oview(1)

	dispatch_council_emergency_to_area(usr)

/obj/machinery/computer/security/cyberpunk_council_emergency/verb/dispatch_police_to_visible_target()
	set name = "Dispatch police to visible target"
	set category = "Object"
	set src in oview(1)

	dispatch_council_emergency_to_visible_target(usr)

/proc/cyberpunk_council_emergency_area_turf(area/area_instance)
	if(!area_instance)
		return null
	var/list/turfs = area_instance.get_turfs_from_all_zlevels()
	for(var/turf/checked_turf as anything in shuffle(turfs))
		if(isclosedturf(checked_turf) || isspaceturf(checked_turf))
			continue
		return checked_turf
	return null

/obj/item/circuitboard/computer/corporate_terminal
	name = "Corporate Terminal"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/benn

/obj/item/circuitboard/computer/corporate_terminal/benn
	name = "Benn Corporate Terminal"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/benn

/obj/item/circuitboard/computer/corporate_terminal/ryaznov
	name = "Ryaznov Corporate Terminal"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/ryaznov

/obj/item/circuitboard/computer/corporate_terminal/starlight
	name = "Starlight Corporate Terminal"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/starlight

/obj/item/circuitboard/computer/corporate_terminal/government
	name = "Government Corporate Terminal"
	greyscale_colors = CIRCUIT_COLOR_COMMAND
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/government

/obj/item/circuitboard/computer/cyberpunk_council_emergency
	name = "Council Emergency Monitor"
	greyscale_colors = CIRCUIT_COLOR_COMMAND
	build_path = /obj/machinery/computer/security/cyberpunk_council_emergency

/obj/item/circuitboard/computer/corporate_data_terminal
	name = "Corporate Data Terminal"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/research

/obj/item/circuitboard/computer/corporate_data_terminal/benn
	name = "Benn Data Terminal"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/research

/obj/item/circuitboard/computer/corporate_data_terminal/ryaznov
	name = "Ryaznov Data Terminal"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/research/ryaznov

/obj/item/circuitboard/computer/corporate_data_terminal/starlight
	name = "Starlight Data Terminal"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/research/starlight

/obj/item/circuitboard/computer/corporate_terminal/field_medical
	name = "Терминал Кримсон Тим"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/field_medical

/obj/item/circuitboard/computer/corporate_data_terminal/field_medical
	name = "Терминал исследований Кримсон Тим"
	build_path = /obj/machinery/modular_computer/preset/corporate_terminal/research/field_medical

/datum/design/cyberpunk_corporate_terminal_board/field_medical
	name = "Плата терминала Кримсон Тим"
	id = "cyberpunk_medical_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_terminal/field_medical

/datum/design/cyberpunk_corporate_data_terminal_board/field_medical
	name = "Плата терминала исследований Кримсон Тим"
	id = "cyberpunk_medical_data_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_data_terminal/field_medical

/datum/design/cyberpunk_corporate_terminal_board
	name = "Corporate Terminal Board"
	id = "cyberpunk_corporate_terminal_board"
	build_type = AUTOLATHE | PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/circuitboard/computer/corporate_terminal
	category = list(
		RND_CATEGORY_INITIAL,
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_ELECTRONICS,
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE | DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/cyberpunk_corporate_terminal_board/benn
	name = "Benn Corporate Terminal Board"
	id = "cyberpunk_benn_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_terminal/benn

/datum/design/cyberpunk_corporate_terminal_board/ryaznov
	name = "Ryaznov Corporate Terminal Board"
	id = "cyberpunk_ryaznov_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_terminal/ryaznov

/datum/design/cyberpunk_corporate_terminal_board/starlight
	name = "Starlight Corporate Terminal Board"
	id = "cyberpunk_starlight_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_terminal/starlight

/datum/design/cyberpunk_corporate_terminal_board/government
	name = "Government Corporate Terminal Board"
	id = "cyberpunk_government_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_terminal/government
	departmental_flags = DEPARTMENT_BITFLAG_COMMAND | DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/cyberpunk_corporate_terminal_board/council_emergency
	name = "Council Emergency Monitor Board"
	id = "cyberpunk_council_emergency_monitor_board"
	build_path = /obj/item/circuitboard/computer/cyberpunk_council_emergency
	departmental_flags = DEPARTMENT_BITFLAG_COMMAND | DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/cyberpunk_corporate_data_terminal_board
	name = "Corporate Data Terminal Board"
	id = "cyberpunk_corporate_data_terminal_board"
	build_type = AUTOLATHE | PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/circuitboard/computer/corporate_data_terminal
	category = list(
		RND_CATEGORY_INITIAL,
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_ELECTRONICS,
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE | DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/cyberpunk_corporate_data_terminal_board/benn
	name = "Benn Data Terminal Board"
	id = "cyberpunk_benn_data_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_data_terminal/benn

/datum/design/cyberpunk_corporate_data_terminal_board/ryaznov
	name = "Ryaznov Data Terminal Board"
	id = "cyberpunk_ryaznov_data_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_data_terminal/ryaznov

/datum/design/cyberpunk_corporate_data_terminal_board/starlight
	name = "Starlight Data Terminal Board"
	id = "cyberpunk_starlight_data_terminal_board"
	build_path = /obj/item/circuitboard/computer/corporate_data_terminal/starlight

// The debug map has no permanent corporate leadership, so this terminal exposes the real round edict state.
/obj/machinery/computer/cyberpunk_logistics_test
	name = "стенд логистики и эдиктов"
	desc = "Состояние автоматических маршрутов, эдикты корпораций и заявки на испытания. Работает на тестовой карте."
	icon_screen = "cargo"
	icon_keyboard = "tech_key"
	use_power = NO_POWER_USE

/obj/machinery/computer/cyberpunk_logistics_test/proc/can_run_test(mob/living/user)
	return !QDELETED(src) && istype(user) && !user.incapacitated && Adjacent(user) && SSmapping.current_map?.map_name == "Cyberpunk Test"

/obj/machinery/computer/cyberpunk_logistics_test/attack_hand(mob/living/user, list/modifiers)
	if(!can_run_test(user))
		return
	var/choice = tgui_input_list(user, "Выберите проверку", name, list(
		"Состояние маршрутов",
		"Корпоративные эдикты",
		"Запросить пополнение автомата",
		"Создать износ автомата Рязнова",
		"Опубликовать контракт на подземелье",
	))
	if(!can_run_test(user))
		return TRUE
	switch(choice)
		if("Состояние маршрутов")
			show_routes(user)
		if("Корпоративные эдикты")
			edit_test_edicts(user)
		if("Запросить пополнение автомата")
			test_vending_task(user, repair = FALSE)
		if("Создать износ автомата Рязнова")
			test_vending_task(user, repair = TRUE)
		if("Опубликовать контракт на подземелье")
			var/datum/cyberpunk_corporation/starlight = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
			var/datum/cyberpunk_contract/contract = starlight?.create_corporate_contract(CYBERPUNK_CONTRACT_DUNGEON)
			if(contract)
				to_chat(user, span_notice("Экспедиция №[contract.id] опубликована. Вход готовится в районе [contract.target_text]. Контракт можно принять в приложении «Контракты»."))
			else
				to_chat(user, span_warning("Не удалось опубликовать экспедицию. Проверьте бюджет Старлайта и наличие свободной точки входа."))
	return TRUE

/obj/machinery/computer/cyberpunk_logistics_test/proc/show_routes(mob/living/user)
	var/list/messages = list()
	for(var/obj/effect/landmark/cyberpunk_test_logistics/route in GLOB.landmarks_list)
		if(route.stop_index)
			continue
		var/turf/position = get_turf(route.courier_ref?.resolve())
		var/location_text = position ? " · [position.x], [position.y], Z[position.z]" : ""
		messages += "[route.name][location_text] — [route.last_result]"
		if(route.last_failure)
			messages += "Последний сбой — [route.last_failure]"
	if(!length(messages))
		messages += "Маршрутные точки не обнаружены."
	tgui_alert(user, jointext(messages, "\n"), name, list("Закрыть"))

/obj/machinery/computer/cyberpunk_logistics_test/proc/edit_test_edicts(mob/living/user)
	SScyberpunk_corporations.ensure_cyberpunk_corporations_seeded()
	var/list/corporations = list()
	for(var/id in SScyberpunk_corporations.cyberpunk_corporations)
		var/datum/cyberpunk_corporation/candidate = SScyberpunk_corporations.get_cyberpunk_corporation(id)
		if(length(candidate?.edicts))
			corporations[candidate.name] = candidate
	var/corporation_choice = tgui_input_list(user, "Выберите корпорацию", name, corporations)
	var/datum/cyberpunk_corporation/corporation = corporations[corporation_choice]
	if(!corporation || !can_run_test(user))
		return
	var/list/edicts = list()
	for(var/list/edict as anything in corporation.edicts)
		var/edict_id = edict["id"]
		var/level = edict["level"] || 1
		var/state = corporation.has_edict(edict_id) ? "активен" : corporation.active_edicts["[level]"] ? "заменит текущий" : "выключен"
		edicts["Ур. [level] · [edict["name"]] · [state]"] = edict
	var/edict_choice = tgui_input_list(user, "Выберите эдикт. Повторный выбор отключает активный эдикт. На уровне действует один эдикт.", corporation.name, edicts)
	var/list/selected = edicts[edict_choice]
	if(!selected || !can_run_test(user))
		return
	var/level_key = "[selected["level"] || 1]"
	var/was_active = corporation.active_edicts[level_key] == selected["id"]
	if(was_active)
		corporation.active_edicts -= level_key
	else
		corporation.active_edicts[level_key] = selected["id"]
	corporation.refresh_cyberpunk_edict_vendors()
	var/change = was_active ? "выключен" : "включён"
	corporation.add_history("Тестовый стенд: [selected["name"]] [change].")
	log_game("CP13 logistics test: [key_name(user)] [change] [corporation.id] edict [selected["id"]].")
	to_chat(user, span_notice("[selected["name"]] [change]. [selected["description"]]"))

/obj/machinery/computer/cyberpunk_logistics_test/proc/test_vending_task(mob/living/user, repair)
	var/list/vendors = list()
	for(var/obj/effect/landmark/cyberpunk_test_logistics/drone/stop in GLOB.landmarks_list)
		if(!stop.stop_index || stop.z != z)
			continue
		var/obj/machinery/vending/vendor = locate(/obj/machinery/vending) in get_turf(stop)
		if(!vendor)
			continue
		if(repair)
			if(vendor.cyberpunk_corporate_vendor_id == CYBERPUNK_CORP_RYAZNOV)
				if(vendor.cyberpunk_machine_wear < 5)
					vendor.apply_cyberpunk_machine_wear(100, "logistics test")
				to_chat(user, span_notice("Текущий износ [round(vendor.cyberpunk_machine_wear, 0.1)]. Дрон проверит автомат на ближайшем плановом обходе."))
				return
			continue
		vendors[vendor.name] = vendor
	if(!length(vendors))
		to_chat(user, span_warning("Автоматы маршрута недоступны."))
		return
	var/vendor_choice = tgui_input_list(user, "Автомат для заявки на одну дополнительную единицу", name, vendors)
	var/obj/machinery/vending/vendor = vendors[vendor_choice]
	if(QDELETED(vendor) || !can_run_test(user))
		return
	var/datum/data/vending_product/product = cyberpunk_queue_logistics_test_refill(vendor)
	if(!product)
		to_chat(user, span_warning("У автомата нет подходящей товарной позиции."))
		return
	to_chat(user, span_notice("Заявка поставлена в очередь на товар «[product.name]». Отгрузка пойдёт через штатный канал пополнения."))

/proc/cyberpunk_queue_logistics_test_refill(obj/machinery/vending/vendor)
	if(!vendor || !length(vendor.product_records) || !vendor.get_cyberpunk_supply_corporation())
		return null
	var/datum/data/vending_product/product = vendor.product_records[1]
	var/desired_stock = max(1, product.amount - LAZYLEN(product.returned_products) + 1, LAZYACCESS(vendor.cyberpunk_supply_targets, product))
	LAZYSET(vendor.cyberpunk_supply_targets, product, desired_stock)
	return product

/obj/machinery/modular_computer/preset/corporate_terminal/field_medical
	name = "Терминал · Кримсон Тим"
	circuit = /obj/item/circuitboard/computer/corporate_terminal/field_medical
	corp_manufacturer = CYBERPUNK_CORP_MEDICAL
	corporation_id = CYBERPUNK_CORP_MEDICAL

/obj/machinery/modular_computer/preset/corporate_terminal/ho_shi
	name = "Терминал · Хо Ши"
	corp_manufacturer = CYBERPUNK_CORP_HO_SHI
	corporation_id = CYBERPUNK_CORP_HO_SHI

/obj/machinery/modular_computer/preset/corporate_terminal/blackrock
	name = "Терминал · Блэкрок"
	corp_manufacturer = CYBERPUNK_CORP_BLACKROCK
	corporation_id = CYBERPUNK_CORP_BLACKROCK

/obj/machinery/modular_computer/preset/corporate_terminal/trans_travel
	name = "Терминал · Старлайт"
	corp_manufacturer = CYBERPUNK_CORP_STARLIGHT
	corporation_id = CYBERPUNK_CORP_STARLIGHT

/proc/cyberpunk_mine_surface(turf/tile)
	var/area/area = get_area(tile)
	return area?.type == /area/cyberpunk/city/corporate/starlight/staff_mine || istype(area, /area/cyberpunk/city/corporate/starlight/staff_mine/foothills)

/obj/item/circuitboard/machine/cyberpunk_mine_store
	name = "Хранитель руды"
	greyscale_colors = CIRCUIT_COLOR_SUPPLY
	build_path = /obj/machinery/cyberpunk_mine_store
	req_components = list(/obj/item/stack/cable_coil = 3)

/obj/item/circuitboard/machine/cyberpunk_mine_store/completion_requirements(obj/structure/frame/install_frame, mob/living/user)
	if(!cyberpunk_mine_surface(get_turf(install_frame)))
		install_frame.balloon_alert(user, "только на поверхности шахты!")
		return FALSE
	return ..()

/obj/machinery/cyberpunk_mine_store
	name = "хранитель руды"
	desc = "Принимает добычу с соседней БРМ и её переработчиков. Проведите картой или приложите щепку, чтобы зарегистрировать устройство."
	icon = 'icons/obj/machines/mining_machines.dmi'
	icon_state = "unloader"
	anchored = TRUE
	density = TRUE
	circuit = /obj/item/circuitboard/machine/cyberpunk_mine_store
	processing_flags = START_PROCESSING_MANUALLY
	var/datum/cyberpunk_crypto_key/owner_key
	/// Hacking the controller must never reveal its owner’s reusable credential.
	var/datum/cyberspace_cryptokey/local_store_key
	var/subscriber_key
	var/datum/weakref/recipient_ref
	var/datum/weakref/freight_ref
	var/next_pickup = 0
	var/paused = TRUE
	var/pause_reason = "Маршрут не настроен."
	/// Reserved places for one boulder and all of the material stacks that it can yield.
	var/reserved_slots = 0

/obj/machinery/cyberpunk_mine_store/Destroy(force)
	for(var/obj/item/item in contents)
		if(accepts_resource(item))
			item.forceMove(drop_location())
	return ..()

/obj/machinery/cyberpunk_mine_store/proc/cargo_count()
	var/count = 0
	for(var/obj/item/item in contents)
		if(accepts_resource(item))
			count++
	return count

/obj/machinery/cyberpunk_mine_store/proc/can_manage(mob/living/user)
	if(!owner_key || !user)
		return FALSE
	if(has_cyberpunk_crypto_bypass(user) || has_cyberpunk_network_access(user, "settings"))
		return TRUE
	if(user.has_cyberpunk_crypto_key(owner_key, "settings") || user.held_or_neck_card_has_cyberpunk_crypto_key(owner_key, "settings"))
		return TRUE
	for(var/obj/item/cyberdemon_disk/chip in user.held_items)
		var/datum/cyberpunk_crypto_key/key = chip.stored_cryptokeys?[owner_key.code]
		if(key?.authorizes("settings"))
			return TRUE
	return FALSE

/obj/machinery/cyberpunk_mine_store/proc/uses_processor(obj/machinery/bouldertech/processor)
	return istype(processor, /obj/machinery/bouldertech/refinery) && Adjacent(processor) && processor.anchored && !processor.panel_open && processor.is_operational

/obj/machinery/cyberpunk_mine_store/proc/queue_processing(obj/item/boulder/boulder)
	var/required_slots = length(boulder.custom_materials) + (boulder.loc == src ? 0 : 1)
	if(cargo_count() + reserved_slots + required_slots > 60)
		return FALSE
	for(var/obj/machinery/bouldertech/refinery/processor in range(1, src))
		if(!uses_processor(processor) || !processor.accept_mine_delivery(boulder))
			continue
		boulder.mine_export_store = WEAKREF(src)
		boulder.mine_reserved_slots = length(boulder.custom_materials) + 1
		reserved_slots += boulder.mine_reserved_slots
		return TRUE
	return FALSE

/obj/machinery/cyberpunk_mine_store/proc/ready_to_ship(obj/item/resource)
	if(!accepts_resource(resource))
		return FALSE
	var/obj/item/boulder/boulder = resource
	if(istype(boulder))
		for(var/obj/machinery/bouldertech/refinery/processor in range(1, src))
			if(uses_processor(processor) && processor.can_refine_mine_material(boulder))
				return FALSE
	return TRUE

/obj/machinery/cyberpunk_mine_store/proc/ready()
	return !!owner_key && anchored && !panel_open && is_operational && cyberpunk_mine_surface(get_turf(src))

/obj/machinery/cyberpunk_mine_store/proc/receive_resource(obj/item/resource)
	if(!ready() || cargo_count() + reserved_slots >= 60 || QDELETED(resource) || !resource.forceMove(src))
		return FALSE
	START_PROCESSING(SSmachines, src)
	return TRUE

/obj/machinery/cyberpunk_mine_store/proc/accepts_resource(obj/item/resource)
	return istype(resource, /obj/item/boulder) || istype(resource, /obj/item/stack/ore) || istype(resource, /obj/item/stack/sheet)

/obj/machinery/cyberpunk_mine_store/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/card/id) || istype(tool, /obj/item/cyberdemon_disk))
		return enroll(user, tool)
	if(accepts_resource(tool))
		if(!can_manage(user) || !ready() || cargo_count() + reserved_slots >= 60 || !user.transferItemToLoc(tool, src))
			return ITEM_INTERACT_BLOCKING
		START_PROCESSING(SSmachines, src)
		consume_cyberpunk_crypto_bypass(user)
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/machinery/cyberpunk_mine_store/proc/enroll(mob/living/user, obj/item/credential)
	if(owner_key)
		if(can_manage(user))
			open_settings(user)
		else
			to_chat(user, span_warning("Хранитель уже закреплён за другим ключом."))
		return ITEM_INTERACT_SUCCESS
	if(!is_operational || !anchored || !cyberpunk_mine_surface(get_turf(src)))
		to_chat(user, span_warning("Хранителю нужна исправная установка на поверхности шахты."))
		return ITEM_INTERACT_BLOCKING
	var/datum/cyberpunk_crypto_key/key
	var/obj/item/cyberdemon_disk/chip = credential
	if(istype(chip))
		var/list/options = list()
		for(var/code in chip.stored_cryptokeys)
			var/datum/cyberpunk_crypto_key/choice = chip.stored_cryptokeys[code]
			if(choice?.authorizes("settings"))
				options["[length(options) + 1]. [choice.name]"] = choice
		var/citylink_number = user.mind?.citylink_key
		var/own_number_recorded = FALSE
		for(var/datum/cyberpunk_data_payload/record as anything in chip.get_data_payloads("memory_archive"))
			var/list/contact = record.payload_data?["value"]
			if(citylink_number && record.payload_data?["kind"] == "citylink" && islist(contact) && contact["address"] == citylink_number)
				own_number_recorded = TRUE
				break
		if(own_number_recorded)
			options["Создать ключ для моего номера Ситилинка"] = TRUE
		if(!length(options))
			to_chat(user, span_warning("Запишите на щепку свой номер Ситилинка или ключ с правом настройки."))
			return ITEM_INTERACT_BLOCKING
		var/selected = tgui_input_list(user, "Какой ключ закрепить за хранителем?", name, options, timeout = 30 SECONDS)
		if(!selected || QDELETED(src) || QDELETED(chip) || owner_key || !Adjacent(user) || !(chip in user.held_items) || !is_operational || !anchored || !cyberpunk_mine_surface(get_turf(src)))
			return ITEM_INTERACT_BLOCKING
		var/choice = options[selected]
		if(choice == TRUE)
			key = new("Ключ хранителя руды", user.real_name || user.name)
			if(!chip.store_cryptokey(key))
				qdel(key)
				return ITEM_INTERACT_BLOCKING
		else
			key = choice
			if(!key || chip.stored_cryptokeys[key.code] != key)
				return ITEM_INTERACT_BLOCKING
	else
		key = new("Ключ хранителя руды", user.real_name || user.name)
		if(!credential.store_cyberpunk_crypto_key(key))
			qdel(key)
			return ITEM_INTERACT_BLOCKING
	owner_key = key
	add_cyberpunk_crypto_key(key)
	user.remember_cyberpunk_crypto_key(key)
	to_chat(user, span_notice("Хранитель закреплён за ключом. Нажмите на него для настройки рейсов."))
	return ITEM_INTERACT_SUCCESS

/obj/machinery/cyberpunk_mine_store/attack_hand(mob/living/user, list/modifiers)
	open_settings(user)
	return TRUE

/obj/machinery/cyberpunk_mine_store/proc/open_settings(mob/living/user)
	if(!can_manage(user))
		to_chat(user, span_warning(owner_key ? "Для настройки нужен ключ этого хранителя." : "Проведите картой или приложите щепку с ключом."))
		return
	var/datum/recipient = recipient_ref?.resolve()
	var/recipient_name = freight_recipient_name(recipient) || "склад не выбран"
	var/status = paused ? pause_reason : (freight_ref?.resolve() ? "АВИ в рейсе." : "Следующий вылет через [max(0, CEILING((next_pickup - world.time) / (1 SECONDS), 1))] сек.")
	var/list/actions = list("Выбрать склад", "Поставить рейсы на паузу", "Возобновить поставки", "Выгрузить содержимое")
	var/action = tgui_input_list(user, "[recipient_name]. В буфере [cargo_count()] из 60 мест. [status]", name, actions, timeout = 30 SECONDS)
	if(!action || QDELETED(src) || !Adjacent(user) || !can_manage(user) || !ready())
		return
	switch(action)
		if("Выбрать склад")
			if(!configure_recipient(user))
				return
		if("Поставить рейсы на паузу")
			paused = TRUE
			pause_reason = "Пауза по команде владельца."
		if("Возобновить поставки")
			if(!freight_destination(recipient_ref?.resolve()))
				to_chat(user, span_warning("Сначала выберите действующую площадку разгрузки."))
				return
			paused = FALSE
			next_pickup = world.time
			START_PROCESSING(SSmachines, src)
		if("Выгрузить содержимое")
			for(var/obj/item/item in contents)
				if(accepts_resource(item))
					item.forceMove(drop_location())
	consume_cyberpunk_crypto_bypass(user)

/obj/machinery/cyberpunk_mine_store/proc/configure_recipient(mob/living/user)
	var/list/options = list()
	for(var/corporation_id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/corp = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
		if(can_assign_freight(user, corp))
			options["Корпорация · [corp.name]"] = corp
	for(var/id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/business = SScyberpunk_property.cyberpunk_businesses[id]
		if(can_assign_freight(user, business))
			options["Предприятие · [business.name] №[business.id]"] = business
	if(!length(options))
		to_chat(user, span_warning("Нет доступной площадки корпорации или предприятия."))
		return
	var/choice = tgui_input_list(user, "Куда грузовой АВИ будет отвозить добычу?", name, options, timeout = 30 SECONDS)
	if(!choice || QDELETED(src) || !Adjacent(user) || !ready() || !can_manage(user))
		return
	var/datum/recipient = options[choice]
	if(!can_assign_freight(user, recipient))
		return
	recipient_ref = WEAKREF(recipient)
	subscriber_key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	paused = FALSE
	next_pickup = world.time
	START_PROCESSING(SSmachines, src)
	return TRUE

/obj/machinery/cyberpunk_mine_store/proc/can_assign_freight(mob/living/user, datum/recipient)
	if(!freight_destination(recipient))
		return FALSE
	var/datum/cyberpunk_business/business = recipient
	if(istype(business))
		return business.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK)
	var/datum/cyberpunk_corporation/corp = recipient
	return corp.can_manage(user) || user.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(corp.id, "agent")) || user.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(corp.id, "specialist"))

/obj/machinery/cyberpunk_mine_store/proc/freight_recipient_name(datum/recipient)
	var/datum/cyberpunk_business/business = recipient
	if(istype(business))
		return business.name
	var/datum/cyberpunk_corporation/corp = recipient
	return istype(corp) ? corp.name : null

/obj/machinery/cyberpunk_mine_store/proc/freight_destination(datum/recipient)
	if(QDELETED(recipient))
		return null
	var/datum/cyberpunk_business/business = recipient
	var/turf/destination
	if(istype(business))
		if(!business.legal || !business.warehouse_enabled || !business.warehouse_valid)
			return null
		destination = get_turf(business.get_unload_zone())
	else
		var/datum/cyberpunk_corporation/corp = recipient
		if(istype(corp))
			var/obj/machinery/workstation = corp.get_corporate_workstation()
			destination = workstation?.get_external_import_landing()
	return destination?.z != z && cyberpunk_overmap_get_map_bounds(destination) ? destination : null

/obj/machinery/cyberpunk_mine_store/proc/cycle_duration()
	var/datum/cyberpunk_corporation/starlight = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	if(subscriber_key && starlight?.offers_cyberpunk_subscription() && starlight.subscribers[subscriber_key])
		return 1 MINUTES
	return 3 MINUTES

/obj/machinery/cyberpunk_mine_store/process(seconds_per_tick)
	if(!ready())
		return
	var/has_queued_boulders = FALSE
	for(var/obj/item/boulder/boulder in contents)
		has_queued_boulders = TRUE
		if(queue_processing(boulder))
			break
	if(paused)
		return has_queued_boulders ? null : PROCESS_KILL
	if(world.time < next_pickup || freight_ref?.resolve())
		return
	var/has_cargo = FALSE
	for(var/obj/item/item in contents)
		if(ready_to_ship(item))
			has_cargo = TRUE
			break
	if(!has_cargo)
		return
	var/obj/effect/landmark/cyberpunk_mine_freight_pad/pad = locate() in GLOB.landmarks_list
	var/turf/launch = get_turf(pad)
	if(!launch || launch.z != z || launch.is_blocked_turf())
		return
	var/datum/recipient = recipient_ref?.resolve()
	var/turf/destination = freight_destination(recipient)
	if(!destination)
		paused = TRUE
		pause_reason = "Площадка получателя недоступна."
		return PROCESS_KILL
	if(cy_phase_mine_cargo(recipient, destination))
		return
	var/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/freight = new(launch)
	var/datum/cyberpunk_business/business = recipient
	var/datum/cyberpunk_corporation/corp = recipient
	freight.launch = launch
	freight.destination = destination
	freight.recipient_name = freight_recipient_name(recipient)
	if(istype(business))
		freight.business_id = business.id
		LAZYADD(business.inbound_freight, freight)
	freight.corporation_id = istype(corp) ? corp.id : null
	freight_ref = WEAKREF(freight)
	var/duration = cycle_duration()
	next_pickup = world.time + duration
	freight.begin_store_delivery(src, duration)

/obj/machinery/cyberpunk_mine_store/proc/pause_on_lost_freight()
	paused = TRUE
	pause_reason = "Рейс потерян. Возобновите поставки после проверки площадки."

/obj/machinery/cyberpunk_mine_store/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/cyberpunk_mine_store/crowbar_act(mob/living/user, obj/item/tool)
	if(owner_key && !can_manage(user))
		return ITEM_INTERACT_BLOCKING
	return default_deconstruction_crowbar(user, tool)

/obj/structure/closet/crate/cyberpunk_mine_freight
	name = "грузовой ящик Старлайт"
	desc = "Груз, собранный хранителем шахты для отправки в город."

/obj/structure/ore_vent/starlight_mine
	var/mine_export_stage = 0
	var/datum/weakref/mine_receiver
	var/datum/weakref/mine_link_store

/obj/structure/ore_vent/starlight_mine/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!tapped || istype(src, /obj/structure/ore_vent/starlight_mine/chemical))
		return ..()
	var/obj/item/stack/material = tool
	if(mine_export_stage == 0 && istype(material, /obj/item/stack/sheet/iron))
		if(!material.use(5))
			to_chat(user, span_warning("Для каркаса нужно 5 листов железа."))
			return ITEM_INTERACT_BLOCKING
		mine_export_stage = 1
		to_chat(user, span_notice("Каркас установлен. Нужно проложить 3 кабеля."))
		return ITEM_INTERACT_SUCCESS
	if(mine_export_stage == 1 && istype(material, /obj/item/stack/cable_coil))
		if(!material.use(3))
			to_chat(user, span_warning("Для подключения нужны 3 отрезка кабеля."))
			return ITEM_INTERACT_BLOCKING
		mine_export_stage = 2
		to_chat(user, span_notice("Кабели проложены. Соберите узел гаечным ключом."))
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/structure/ore_vent/starlight_mine/wrench_act(mob/living/user, obj/item/tool)
	if(mine_export_stage != 2)
		return ..()
	return assemble_mine_export(user, tool, 2, "Узел собран. Настройте его отвёрткой.")

/obj/structure/ore_vent/starlight_mine/screwdriver_act(mob/living/user, obj/item/tool)
	if(mine_export_stage != 3)
		return ..()
	return assemble_mine_export(user, tool, 3, "Узел настроен. Запустите его мультитулом.")

/obj/structure/ore_vent/starlight_mine/multitool_act(mob/living/user, obj/item/tool)
	if(mine_export_stage != 4)
		return ..()
	return assemble_mine_export(user, tool, 4, "Передатчик запущен. Свяжите его с БРМ шахтным сканером.")

/obj/structure/ore_vent/starlight_mine/proc/assemble_mine_export(mob/living/user, obj/item/tool, stage, message)
	if(!tool.use_tool(src, user, 2 SECONDS, volume = 50) || mine_export_stage != stage)
		return ITEM_INTERACT_BLOCKING
	mine_export_stage++
	to_chat(user, span_notice(message))
	return ITEM_INTERACT_SUCCESS

/obj/item/var/tmp/datum/weakref/cyberpunk_mine_scan_target

/obj/item/mining_scanner/interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	. = link_cyberpunk_mine_route(interacting_with, user)
	if(!.)
		return ..()

/obj/item/t_scanner/adv_mining_scanner/interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	. = link_cyberpunk_mine_route(interacting_with, user)
	if(!.)
		return ..()

/obj/item/proc/link_cyberpunk_mine_route(atom/target, mob/living/user)
	var/obj/structure/ore_vent/starlight_mine/vent = target
	var/obj/machinery/brm/receiver = target
	var/obj/machinery/cyberpunk_mine_store/store = target
	if(istype(vent) && !istype(vent, /obj/structure/ore_vent/starlight_mine/chemical))
		if(vent.mine_export_stage < 5)
			to_chat(user, span_warning("Сначала смонтируйте и запустите передатчик на вскрытом венте."))
			return ITEM_INTERACT_BLOCKING
		cyberpunk_mine_scan_target = WEAKREF(vent)
		to_chat(user, span_notice("Вент выбран. Нажмите ПКМ по БРМ."))
		return ITEM_INTERACT_SUCCESS
	if(istype(receiver))
		var/obj/structure/ore_vent/starlight_mine/selected_vent = cyberpunk_mine_scan_target?.resolve()
		if(istype(selected_vent))
			var/obj/machinery/cyberpunk_mine_store/receiver_store = receiver.mine_store?.resolve()
			if(!receiver_store?.can_manage(user) || !receiver_store.Adjacent(receiver))
				to_chat(user, span_warning("Сначала свяжите БРМ с вашим соседним хранителем."))
				return ITEM_INTERACT_BLOCKING
			var/obj/machinery/brm/previous = selected_vent.mine_receiver?.resolve()
			var/obj/machinery/cyberpunk_mine_store/previous_store = selected_vent.mine_link_store?.resolve()
			if(!previous_store || previous?.mine_store?.resolve() != previous_store)
				previous = null
			if(previous && previous != receiver)
				to_chat(user, span_warning("Вент уже привязан к другой БРМ."))
				return ITEM_INTERACT_BLOCKING
			selected_vent.mine_receiver = previous ? null : WEAKREF(receiver)
			selected_vent.mine_link_store = previous ? null : WEAKREF(receiver_store)
			cyberpunk_mine_scan_target = null
			to_chat(user, span_notice((previous ? "Вент отвязан от БРМ." : "Вент привязан к БРМ.")))
		else
			cyberpunk_mine_scan_target = WEAKREF(receiver)
			to_chat(user, span_notice("БРМ выбрана. Нажмите ПКМ по соседнему хранителю."))
		return ITEM_INTERACT_SUCCESS
	if(istype(store))
		var/obj/machinery/brm/selected_receiver = cyberpunk_mine_scan_target?.resolve()
		if(!istype(selected_receiver) || !store.Adjacent(selected_receiver) || !store.can_manage(user) || !store.ready())
			to_chat(user, span_warning("Выберите соседнюю БРМ. Нужен ключ работающего хранителя."))
			return ITEM_INTERACT_BLOCKING
		var/obj/machinery/cyberpunk_mine_store/previous = selected_receiver.mine_store?.resolve()
		if(previous && previous != store)
			to_chat(user, span_warning("БРМ уже подключена к другому хранителю."))
			return ITEM_INTERACT_BLOCKING
		selected_receiver.mine_store = previous ? null : WEAKREF(store)
		cyberpunk_mine_scan_target = null
		to_chat(user, span_notice((previous ? "БРМ отключена от хранителя." : "БРМ подключена к хранителю.")))
		return ITEM_INTERACT_SUCCESS
	return NONE

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/proc/begin_store_delivery(obj/machinery/cyberpunk_mine_store/store, duration)
	freight_store = WEAKREF(store)
	set_avi_airborne(TRUE)
	arrival_deadline = world.time + duration + 30 SECONDS
	arrival_timer = addtimer(CALLBACK(src, PROC_REF(load_store_delivery), duration - 10 SECONDS), 10 SECONDS, TIMER_STOPPABLE)

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/proc/load_store_delivery(travel_time)
	arrival_timer = null
	if(avi_falling || avi_altitude_limit() <= 0)
		start_avi_fall()
		return
	var/obj/machinery/cyberpunk_mine_store/store = freight_store?.resolve()
	if(!store?.ready() || store.paused || !store.cargo_count())
		managed_freight_finished = TRUE
		qdel(src)
		return
	cargo = new /obj/structure/closet/crate/cyberpunk_mine_freight(src)
	var/loaded = 0
	for(var/obj/item/item in store.contents)
		if(store.ready_to_ship(item) && item.forceMove(cargo))
			loaded++
			if(loaded >= 30)
				break
	if(!loaded)
		managed_freight_finished = TRUE
		QDEL_NULL(cargo)
		qdel(src)
		return
	moveToNullspace()
	arrival_timer = addtimer(CALLBACK(src, PROC_REF(approach_store_destination)), travel_time, TIMER_STOPPABLE)

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/proc/approach_store_destination()
	arrival_timer = null
	if(world.time >= arrival_deadline)
		// A blocked landing leaves the same cargo waiting on the launch pad for recovery.
		qdel(src)
		return
	var/turf/current = get_turf(src)
	if(current && (avi_falling || avi_altitude_limit() <= 0 || avi_height(current) > avi_altitude_limit()))
		start_avi_fall()
		return
	if(!current)
		var/turf/arrival = cyberpunk_external_import_cruise_turf(destination)
		if(!arrival || arrival == destination)
			for(var/direction in GLOB.cardinals)
				var/turf/staging_tile = get_step(destination, direction)
				if(staging_tile && !staging_tile.is_blocked_turf(exclude_mobs = TRUE))
					arrival = staging_tile
					break
		if(arrival && !arrival.is_blocked_turf(exclude_mobs = TRUE))
			forceMove(arrival)
	else if(current == destination)
		try_deliver()
		return
	else
		var/direction = current.z > destination.z ? DOWN : get_dir(current, destination)
		var/turf/step = get_step_multiz(current, direction)
		if(step && !step.is_blocked_turf(exclude_mobs = TRUE))
			if(direction != DOWN)
				setDir(direction)
			forceMove(step)
	arrival_timer = addtimer(CALLBACK(src, PROC_REF(approach_store_destination)), 1.5 SECONDS, TIMER_STOPPABLE)

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/start_avi_fall()
	if(freight_store && arrival_timer)
		deltimer(arrival_timer)
		arrival_timer = null
	return ..()

/obj/vehicle/sealed/car/cyberpunk/avi/mine_freight/advance_avi_fall()
	. = ..()
	if(QDELETED(src) || avi_falling || !freight_store)
		return
	var/obj/machinery/cyberpunk_mine_store/store = freight_store.resolve()
	store?.pause_on_lost_freight()
	freight_store = null
	if(cargo?.loc == src)
		cargo.forceMove(drop_location())
	cargo = null
	name = "подбитый грузовой АВИ шахты"
