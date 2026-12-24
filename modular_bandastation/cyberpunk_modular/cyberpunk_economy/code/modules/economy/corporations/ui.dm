//CYBERPUNK CORPORATIONS - corporations UI bridge.
/proc/cyberpunk_corporations_ui_data(mob/user, selected_corporation_id = null, locked_corporation_id = null, obj/machinery/source_terminal)
	SScyberpunk_corporations.ensure_cyberpunk_corporations_seeded()
	var/mob/living/living_user = isliving(user) ? user : null
	var/list/corporations = list()
	var/locked_id = SScyberpunk_corporations.cyberpunk_normalize_corporation_id(locked_corporation_id)
	var/selected_id = SScyberpunk_corporations.cyberpunk_normalize_corporation_id(selected_corporation_id)
	var/include_hidden = !!locked_id
	if(locked_id && selected_id != locked_id)
		selected_id = locked_id
	var/datum/cyberpunk_corporation/selected_corporation
	for(var/corporation_id in SScyberpunk_corporations.cyberpunk_corporations)
		if(locked_id && corporation_id != locked_id)
			continue
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[corporation_id]
		if(corporation.hidden && !include_hidden && !corporation.can_manage(user) && !corporation.can_vote_council(user))
			continue
		var/list/corporation_data = corporation.to_ui_data(include_hidden || corporation.can_manage(user) || corporation.can_vote_council(user), user, source_terminal)
		if(!corporation_data)
			continue
		corporations += list(corporation_data)
		if(corporation.id == selected_id)
			selected_corporation = corporation
	if(!selected_corporation && length(corporations))
		var/list/first_corporation = corporations[1]
		selected_corporation = SScyberpunk_corporations.cyberpunk_corporations[first_corporation["id"]]
	var/datum/bank_account/user_account = living_user?.get_bank_account()
	return list(
		"accountName" = user_account?.account_holder,
		"accountBalance" = user_account?.account_balance || 0,
		"corporations" = corporations,
		"dungeonContracts" = SSmapping.current_map?.map_name == "Cyberpunk Test",
		"selected" = selected_corporation?.to_ui_data(include_hidden || selected_corporation.can_manage(user) || selected_corporation.can_vote_council(user), user, source_terminal),
	)

/proc/cyberpunk_corporations_ui_act(action, list/params, mob/user, obj/machinery/source_terminal, atom/personnel_origin)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(params?["corporation_id"])
	if(!corporation)
		return FALSE
	var/mob/living/employee = user
	if(action in list("hire_employee", "set_employee_wage", "set_employee_access", "remove_employee", "employee_bonus", "toggle_payroll", "supply_toggle", "supply_auto_toggle", "supply_order"))
		if(!istype(employee) || !personnel_origin)
			return FALSE
		var/success = FALSE
		switch(action)
			if("hire_employee")
				success = corporation.hire_employee(employee, personnel_origin, params["candidate"], params["wage"])
			if("set_employee_wage")
				success = corporation.set_employee_wage(employee, personnel_origin, params["employee_key"], params["wage"])
			if("set_employee_access")
				success = corporation.set_employee_access_level(employee, personnel_origin, params["employee_key"], params["level"])
			if("remove_employee")
				success = corporation.remove_employee(params["employee_key"], employee)
			if("employee_bonus")
				success = corporation.pay_employee_bonus(employee, params["employee_key"], text2num("[params["amount"]]"))
			if("toggle_payroll")
				if(corporation.can_represent(employee))
					corporation.payroll_enabled = !corporation.payroll_enabled
					corporation.add_history("[employee.real_name] changed automatic payroll")
					success = TRUE
			if("supply_toggle")
				if(corporation.can_represent(employee))
					corporation.supply_enabled = !corporation.supply_enabled
					success = TRUE
			if("supply_auto_toggle")
				if(corporation.can_represent(employee) && corporation.supply_enabled)
					corporation.supply_auto_enabled = !corporation.supply_auto_enabled
					success = TRUE
			if("supply_order")
				if(corporation.can_represent(employee))
					success = corporation.request_vendor_restock(params["vendor"])
		if(!success)
			to_chat(user, span_warning("Действие недоступно. Проверьте полномочия и условия операции."))
		return TRUE
	var/manage_action = (action in list(
		"unlock_technology",
		"submit_experiment",
		"buy_level_upgrade",
		"choose_edict",
		"subscription_price",
		"cashback_toggle",
		"convert_data",
		"exchange_research",
		"toggle_service_auto",
		"complete_service_request",
		"cancel_service_request",
		"create_corporate_contract",
		"pay_corporate_taxes",
		"government_transfer",
		"set_tax_setting",
		"charge_housing_rent",
		"invest_foreign_tech",
		"test_activity",
		"government_emergency_vote",
		"government_end_emergency",
		"government_directive",
		"outsource_service_request",
		"collect_tax_debts",
		"government_sanction",
	))
	if((action in list("government_emergency_vote", "government_sign_directive")) && !corporation.can_vote_council(user))
		to_chat(user, span_warning("Council access denied."))
		return TRUE
	if(manage_action && action != "government_emergency_vote" && !corporation.can_manage(user, source_terminal))
		to_chat(user, span_warning("Corporate access denied."))
		return TRUE
	switch(action)
		if("project_place")
			if(istype(employee))
				corporation.cy_project_place(employee)
			return TRUE
		if("project_use")
			if(istype(employee))
				corporation.cy_project_use(employee)
			return TRUE
		if("project_beacon")
			if(istype(employee) && corporation.id == CYBERPUNK_CORP_STARLIGHT && corporation.cy_project_active && corporation.has_employee_access(employee, CYBERPUNK_CORP_ALL_ACCESS))
				corporation.cy_sup_install(employee)
			return TRUE
		if("clear_cargo_tracking")
			return corporation.clear_starlight_tracking(user, params["shipment_ref"])
		if("use_service_chip")
			var/mob/living/living_user = user
			if(!istype(living_user))
				return FALSE
			var/obj/item/implant/cyberpunk_service/chip = living_user.get_cyberpunk_service_chip(corporation.id)
			return chip?.activate()
		if("select")
			return TRUE
		if("subscribe")
			if(corporation.reorganized && params["price"] != corporation.get_subscription_cost())
				to_chat(user, span_warning("Цена подписки изменилась. Проверьте сумму."))
				return TRUE
			var/mob/living/living_user = user
			if(istype(living_user) && corporation.subscribe(living_user))
				to_chat(user, span_notice("Подписка оформлена."))
			else
				to_chat(user, span_warning("Не удалось оформить подписку."))
			return TRUE
		if("request_service")
			var/mob/living/living_user = user
			if(istype(living_user) && corporation.request_service(living_user, params["service_id"]))
				to_chat(user, span_notice("Service request sent."))
			else
				to_chat(user, span_warning("Unable to request this service."))
			return TRUE
		if("submit_experiment")
			return corporation.cp13_submit_experiment(params["technology_id"], user)
		if("unlock_technology")
			if(corporation.unlock_technology(params["technology_id"]))
				to_chat(user, span_notice("[corporation.name] unlocked a technology."))
			else
				to_chat(user, span_warning("Unable to unlock this technology."))
			return TRUE
		if("buy_level_upgrade")
			var/target_level = text2num("[params["target_level"]]")
			if(corporation.buy_level_upgrade(target_level))
				to_chat(user, span_notice("[corporation.name] повышает уровень до T[target_level]."))
			else
				to_chat(user, span_warning("Повышение не куплено. Проверьте текущий уровень и средства на счёте корпорации."))
			return TRUE
		if("security_services")
			if(!istype(employee) || !(corporation.has_edict("benn_guard") || corporation.has_edict("ryaznov_guard")))
				return FALSE
			corporation.cy_security_services(employee)
			return TRUE
		if("subscription_price")
			return corporation.set_edict_subscription_price(params["price"])
		if("cashback_toggle")
			var/category = params["category"]
			if(!corporation.is_conglomerate || !(category in list("retail", "services")))
				return FALSE
			corporation.cashback_categories[category] = !corporation.cashback_categories[category]
			return TRUE
		if("choose_edict")
			if(!params["confirmed"])
				return FALSE
			if(corporation.choose_edict(params["edict_id"], user, params["price"]))
				to_chat(user, span_notice("Эдикт [corporation.name] вступил в силу."))
			else
				to_chat(user, span_warning("Эдикт не выбран. Проверьте уровень, баланс и текущий выбор."))
			return TRUE
		if("convert_data")
			if(corporation.exchange_data_to_research(params["data_type"], text2num(params["amount"])))
				to_chat(user, span_notice("[corporation.name] converted data to research."))
			else
				to_chat(user, span_warning("Unable to convert this data."))
			return TRUE
		if("exchange_research")
			if(corporation.exchange_research_to_funds(text2num(params["amount"])))
				to_chat(user, span_notice("[corporation.name] exchanged research for funds."))
			else
				to_chat(user, span_warning("Unable to exchange research."))
			return TRUE
		if("toggle_service_auto")
			corporation.service_auto_enabled = !corporation.service_auto_enabled
			corporation.add_history("[user?.name || "system"] toggled automatic services [corporation.service_auto_enabled ? "on" : "off"]")
			return TRUE
		if("complete_service_request")
			var/datum/cyberpunk_corporate_service_request/request = SScyberpunk_corporations.get_cyberpunk_corporate_service_request(text2num(params["request_id"]))
			if(request?.corporation_id == corporation.id && request.complete())
				to_chat(user, span_notice("Service request completed."))
			else
				to_chat(user, span_warning("Unable to complete this service request."))
			return TRUE
		if("cancel_service_request")
			var/datum/cyberpunk_corporate_service_request/request = SScyberpunk_corporations.get_cyberpunk_corporate_service_request(text2num(params["request_id"]))
			if(request?.corporation_id == corporation.id && request.cancel("cancelled from corporate terminal"))
				to_chat(user, span_notice("Service request cancelled."))
			else
				to_chat(user, span_warning("Unable to cancel this service request."))
			return TRUE
		if("outsource_service_request")
			var/datum/cyberpunk_corporate_service_request/request = SScyberpunk_corporations.get_cyberpunk_corporate_service_request(text2num(params["request_id"]))
			if(request?.corporation_id == corporation.id && request.outsource())
				to_chat(user, span_notice("Service request outsourced as a public contract."))
			else
				to_chat(user, span_warning("Unable to outsource this service request."))
			return TRUE
		if("create_corporate_contract")
			var/datum/cyberpunk_contract/contract = corporation.create_corporate_contract(params["contract_type"])
			if(contract)
				to_chat(user, span_notice("Corporate contract #[contract.id] created."))
			else
				to_chat(user, span_warning("Unable to fund a corporate contract."))
			return TRUE
		if("pay_corporate_taxes")
			if(corporation.pay_taxes(text2num(params["amount"]), user?.name || "corporate terminal"))
				to_chat(user, span_notice("[corporation.name] paid corporate taxes."))
			else
				to_chat(user, span_warning("Unable to pay corporate taxes."))
			return TRUE
		if("government_transfer")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			var/amount = clamp(round(text2num(params["amount"]) || 0), 1, 1000000)
			if(SScyberpunk_corporations.force_cyberpunk_government_transfer(params["source_kind"], params["source_id"], params["target_kind"], params["target_id"], amount, user?.name || "government terminal"))
				to_chat(user, span_notice("Government transfer completed."))
			else
				to_chat(user, span_warning("Unable to complete government transfer."))
			return TRUE
		if("set_tax_setting")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			if(SScyberpunk_corporations.set_cyberpunk_tax_setting(params["kind"], params["target"], text2num(params["value"])))
				to_chat(user, span_notice("Government tax setting updated."))
			else
				to_chat(user, span_warning("Unable to update this tax setting."))
			return TRUE
		if("charge_housing_rent")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			var/list/result = SScyberpunk_corporations.charge_cyberpunk_housing_rent(params["area_key"], user?.name || "government terminal")
			if(result && result["charged"])
				to_chat(user, span_notice("Housing rent charged: [result["charged"]] account(s), [result["total"]][MONEY_SYMBOL]."))
			else
				to_chat(user, span_warning("No housing rent was charged."))
			return TRUE
		if("collect_tax_debts")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			var/list/result = SScyberpunk_corporations.collect_cyberpunk_tax_debts(params["kind"], params["target"], user?.name || "government terminal")
			if(result && result["total"])
				to_chat(user, span_notice("Collected [result["total"]][MONEY_SYMBOL] from [result["count"]] tax debtor(s)."))
			else
				to_chat(user, span_warning("No tax debt was collected."))
			return TRUE
		if("government_sanction")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			if(SScyberpunk_corporations.apply_cyberpunk_government_sanction(params["kind"], params["target"], params["sanction"], user?.name || "government terminal"))
				to_chat(user, span_notice("Government sanction applied."))
			else
				to_chat(user, span_warning("Unable to apply this sanction."))
			return TRUE
		if("government_emergency_vote", "government_sign_directive")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT || source_terminal?.get_cyberpunk_market_company() != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			var/signing = action == "government_sign_directive"
			if(!SScyberpunk_corporations.cast_cyberpunk_government_emergency_vote(user, signing || params["vote"], source_terminal, signing))
				to_chat(user, span_warning("Возьми свой чип совета в активную руку и проверь, что голосование открыто."))
			return TRUE
		if("government_end_emergency")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			SScyberpunk_corporations.end_cyberpunk_government_emergency(user?.name || "government terminal")
			to_chat(user, span_notice("Emergency mode ended."))
			return TRUE
		if("government_directive")
			if(corporation.id != CYBERPUNK_CORP_GOVERNMENT)
				return FALSE
			if(SScyberpunk_corporations.set_cyberpunk_government_directive(params["text"], user?.name || "government terminal"))
				to_chat(user, span_notice("Директива вынесена на голосование. Для утверждения подпишите её чипами совета."))
			else
				to_chat(user, span_warning("Unable to update directive."))
			return TRUE
		if("invest_foreign_tech")
			var/points = max(CYBERPUNK_CORP_RESEARCH_TO_FOREIGN_PROGRESS_COST, round(text2num(params["points"]) || CYBERPUNK_CORP_RESEARCH_TO_FOREIGN_PROGRESS_COST))
			if(corporation.invest_research_into_foreign_technology(params["source"], params["technology_id"], points))
				to_chat(user, span_notice("[corporation.name] assimilated foreign technology data."))
			else
				to_chat(user, span_warning("Unable to assimilate this foreign technology."))
			return TRUE
		if("test_activity")
			var/data_type = reject_bad_text(params["data_type"], max_length = 32, ascii_only = TRUE) || "general"
			var/amount = clamp(round(text2num(params["amount"]) || 10), 1, 1000)
			var/test_source_name = user?.name || "system"
			corporation.add_data(data_type, amount, "[test_source_name] test activity")
			return TRUE
	return FALSE
