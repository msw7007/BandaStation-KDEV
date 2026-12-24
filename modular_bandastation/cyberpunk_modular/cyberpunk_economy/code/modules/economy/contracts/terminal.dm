//CYBERPUNK BUILD - rebuild and delete before release

/obj/machinery/vending/proc/has_contract_terminal_module()
	for(var/datum/cyberpunk_machine_module/module as anything in cyberpunk_machine_modules)
		if(istype(module, /datum/cyberpunk_machine_module/vending_contract_terminal))
			return TRUE
	return FALSE


/obj/machinery/vending/proc/get_cyberpunk_contract_terminal_label()
	var/area/current_area = get_area(src)
	return "[name] ([current_area?.name || "unknown"], [x],[y],[z])"


/obj/machinery/vending/proc/matches_cyberpunk_contract_terminal(destination_text)
	if(!destination_text)
		return TRUE
	var/normalized = lowertext(destination_text)
	if(findtext(lowertext(name), normalized) || findtext(lowertext("[type]"), normalized))
		return TRUE
	var/area/current_area = get_area(src)
	if(current_area && findtext(lowertext(current_area.name), normalized))
		return TRUE
	return findtext(lowertext(get_cyberpunk_contract_terminal_label()), normalized)


/obj/machinery/vending/proc/open_cyberpunk_contract_terminal(mob/living/user)
	if(!istype(user))
		return FALSE
	if(!has_contract_terminal_module())
		return FALSE
	if(machine_stat & (BROKEN|NOPOWER))
		to_chat(user, span_warning("[src]'s contract terminal is offline."))
		return TRUE
	if(!cyberpunk_contract_terminal_ui)
		cyberpunk_contract_terminal_ui = new(src)
	cyberpunk_contract_terminal_ui.ui_interact(user)
	return TRUE


/obj/machinery/vending/var/datum/cyberpunk_contract_terminal_ui/cyberpunk_contract_terminal_ui


/datum/cyberpunk_contract_terminal_ui
	var/obj/machinery/vending/terminal


/datum/cyberpunk_contract_terminal_ui/New(obj/machinery/vending/new_terminal)
	terminal = new_terminal


/datum/cyberpunk_contract_terminal_ui/Destroy(force)
	terminal = null
	return ..()


/datum/cyberpunk_contract_terminal_ui/ui_state(mob/user)
	return GLOB.physical_state


/datum/cyberpunk_contract_terminal_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkContractTerminal", terminal?.name || "Contract terminal")
		ui.open()


/datum/cyberpunk_contract_terminal_ui/ui_data(mob/user)
	return SSeconomy.cyberpunk_contract_terminal_ui_data(user, terminal)


/datum/cyberpunk_contract_terminal_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !terminal)
		return
	return SSeconomy.cyberpunk_contract_terminal_ui_act(action, params, ui.user, terminal)

/datum/computer_file/program/cyberpunk_contract_phone
	filename = "contract_work"
	filedesc = "Contract Work"
	extended_desc = "Personal contract board for independent workers."
	program_icon = "briefcase"
	downloader_category = PROGRAM_CATEGORY_EQUIPMENT
	size = 4
	can_run_on_flags = PROGRAM_PDA
	tgui_id = "CyberpunkContractPhone"

/datum/computer_file/program/cyberpunk_contract_phone/ui_data(mob/user)
	return SSeconomy.cyberpunk_contract_phone_ui_data(user)

/datum/computer_file/program/cyberpunk_contract_phone/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	return SSeconomy.cyberpunk_contract_phone_ui_act(action, params, ui.user)


/datum/cyberpunk_contract_condition/dropoff/proc/terminal_matches(obj/machinery/vending/terminal)
	if(destination_kind != "terminal" || !terminal)
		return FALSE
	if(destination_ref)
		return terminal == destination_ref.resolve()
	return terminal.matches_cyberpunk_contract_terminal(destination_text)


/datum/cyberpunk_contract_condition/delivery/proc/can_record_terminal_item(datum/cyberpunk_contract/contract, mob/living/user, obj/item/item, obj/machinery/vending/terminal, corporate_receiver)
	var/routed_to_corporation = corporate_receiver && contract?.source_corporation == corporate_receiver && destination_kind == "creator"
	if(!contract || !user || !item || (!routed_to_corporation && !terminal_matches(terminal)))
		return FALSE
	if(!contract.can_act_as_contractor(user) || delivered_amount >= required_amount)
		return FALSE
	return matches_deliverable_item(contract, user, item)


/datum/cyberpunk_contract_condition/delivery/proc/record_terminal_item(datum/cyberpunk_contract/contract, mob/living/user, obj/item/item, obj/machinery/vending/terminal, corporate_receiver)
	if(!can_record_terminal_item(contract, user, item, terminal, corporate_receiver))
		return FALSE
	delivered_amount = max(delivered_amount, required_amount)
	contract.delivered_amount = max(contract.delivered_amount, delivered_amount)
	contract.add_history("[user.real_name || user.name] submitted [item.name] through terminal [terminal.get_cyberpunk_contract_terminal_label()]")
	if(!contract.creator_confirm_required)
		contract.complete("cargo delivered through terminal")
	return TRUE


/datum/controller/subsystem/economy/proc/submit_cyberpunk_contract_terminal_item(mob/living/user, obj/machinery/vending/terminal, obj/item/item, corporate_receiver)
	if(!user || !terminal || !item)
		to_chat(user, span_warning("You need to hold the cargo you want to submit."))
		return TRUE
	if(!user.Adjacent(terminal) || !terminal.is_operational || item.loc != user)
		return TRUE
	for(var/contract_id in cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = cyberpunk_contracts[contract_id]
		if(!contract?.can_act_as_contractor(user) || contract.status != CYBERPUNK_CONTRACT_ACCEPTED)
			continue
		if(corporate_receiver && contract.source_corporation != corporate_receiver)
			continue
		if(contract.contract_type == CYBERPUNK_CONTRACT_MINING)
			if(contract.try_record_item_condition(CYBERPUNK_CONTRACT_MINING, user, item, terminal))
				to_chat(user, span_notice("You submit [item] for contract #[contract.id]."))
				return TRUE
			continue
		if(contract.contract_type != CYBERPUNK_CONTRACT_DELIVERY)
			continue
		for(var/datum/cyberpunk_contract_condition/delivery/condition as anything in contract.completion_conditions)
			if(!istype(condition) || !condition.can_record_terminal_item(contract, user, item, terminal, corporate_receiver))
				continue
			if(!user.transferItemToLoc(item, terminal))
				to_chat(user, span_warning("[item] is stuck in your hand."))
				return TRUE
			if(condition.record_terminal_item(contract, user, item, terminal, corporate_receiver))
				create_cyberpunk_contract_mail(user, terminal, item, contract.creator_name, contract.id, TRUE)
				to_chat(user, span_notice("You submit [item] for contract #[contract.id]. It is now waiting for [contract.creator_name]."))
				return TRUE
	to_chat(user, span_warning("[terminal] finds no accepted contract that can take [item]."))
	return TRUE


/datum/controller/subsystem/economy/proc/open_cyberpunk_contract_mail_send(mob/living/user, obj/machinery/vending/terminal)
	var/obj/item/item = user?.get_active_held_item()
	if(!item)
		to_chat(user, span_warning("You need to hold the item you want to send."))
		return TRUE
	var/recipient = tgui_input_text(user, "Recipient character name.", "Send contract mail", max_length = 64)
	if(!recipient || QDELETED(item) || !user.Adjacent(terminal))
		return TRUE
	var/datum/cyberpunk_contract_mail/mail = create_cyberpunk_contract_mail(user, terminal, item, recipient)
	if(!mail)
		to_chat(user, span_warning("[terminal] fails to route [item]."))
		return TRUE
	to_chat(user, span_notice("You send [item] to [mail.recipient_name] as terminal mail #[mail.id]."))
	return TRUE


/datum/controller/subsystem/economy/proc/open_cyberpunk_contract_mail_claim(mob/living/user, obj/machinery/vending/terminal)
	var/list/mails = get_cyberpunk_contract_mail_for(user)
	if(!length(mails))
		to_chat(user, span_notice("[terminal] has no mail for you."))
		return TRUE
	var/list/labels = list()
	var/list/by_label = list()
	for(var/datum/cyberpunk_contract_mail/mail as anything in mails)
		var/label = mail.to_label()
		labels += label
		by_label[label] = mail
	var/choice = tgui_input_list(user, "Select mail to claim.", "Contract mail", labels)
	if(!choice || !user.Adjacent(terminal))
		return TRUE
	return claim_cyberpunk_contract_mail(user, by_label[choice])


/datum/controller/subsystem/economy/proc/show_cyberpunk_contract_terminal_contracts(mob/living/user, obj/machinery/vending/terminal)
	var/list/lines = list()
	for(var/contract_id in cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = cyberpunk_contracts[contract_id]
		if(!contract?.can_view(user) || contract.status != CYBERPUNK_CONTRACT_ACCEPTED)
			continue
		if(contract.contract_type == CYBERPUNK_CONTRACT_MINING)
			var/datum/cyberpunk_contract_condition/mining/mining = locate() in contract.completion_conditions
			if(!mining?.at_turn_in_point(contract, terminal, user))
				continue
			lines += "#[contract.id] [contract.title]: resource turn-in [contract.delivered_amount]/[contract.required_amount]"
			continue
		if(contract.contract_type != CYBERPUNK_CONTRACT_DELIVERY)
			continue
		for(var/datum/cyberpunk_contract_condition/delivery/condition as anything in contract.completion_conditions)
			if(istype(condition) && condition.terminal_matches(terminal))
				lines += "#[contract.id] [contract.title]: delivery terminal target, cargo [contract.target_text]"
	if(!length(lines))
		to_chat(user, span_notice("[terminal] has no compatible visible contracts."))
		return TRUE
	to_chat(user, span_notice("Compatible contracts at [terminal.get_cyberpunk_contract_terminal_label()]:<br>[jointext(lines, "<br>")]"))
	return TRUE


/datum/controller/subsystem/economy/proc/cyberpunk_contract_terminal_ui_data(mob/user, obj/machinery/vending/terminal)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/obj/item/held = living_user?.get_active_held_item()
	data["terminal"] = terminal?.get_cyberpunk_contract_terminal_label()
	data["online"] = terminal && !(terminal.machine_stat & (BROKEN|NOPOWER))
	data["hasRelay"] = terminal?.has_cyberspace_relay_module() || FALSE
	data["heldItem"] = held ? held.name : null
	data["mail"] = list()
	for(var/datum/cyberpunk_contract_mail/mail as anything in get_cyberpunk_contract_mail_for(living_user))
		data["mail"] += list(list(
			"id" = mail.id,
			"label" = mail.to_label(),
			"sender" = mail.sender_name,
			"item" = mail.item?.name,
			"contractId" = mail.contract_id,
			"source" = mail.source_terminal,
		))
	data["contracts"] = list()
	for(var/contract_id in cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = cyberpunk_contracts[contract_id]
		if(!contract?.can_view(living_user) || contract.status != CYBERPUNK_CONTRACT_ACCEPTED)
			continue
		if(contract.contract_type == CYBERPUNK_CONTRACT_MINING)
			var/datum/cyberpunk_contract_condition/mining/mining = locate() in contract.completion_conditions
			if(!mining?.at_turn_in_point(contract, terminal, living_user))
				continue
			data["contracts"] += list(list(
				"id" = contract.id,
				"title" = contract.title,
				"type" = contract.contract_type,
				"target" = contract.target_text,
				"progress" = "[contract.delivered_amount]/[contract.required_amount]",
				"compatible" = TRUE,
				"canDispatchCourier" = FALSE,
			))
			continue
		if(contract.contract_type != CYBERPUNK_CONTRACT_DELIVERY)
			continue
		var/compatible = FALSE
		for(var/datum/cyberpunk_contract_condition/delivery/condition as anything in contract.completion_conditions)
			if(istype(condition) && condition.terminal_matches(terminal))
				compatible = TRUE
				break
		if(!compatible)
			continue
		data["contracts"] += list(list(
			"id" = contract.id,
			"title" = contract.title,
			"type" = contract.contract_type,
			"target" = contract.target_text,
			"progress" = "[contract.delivered_amount]/[contract.required_amount]",
			"compatible" = TRUE,
			"canDispatchCourier" = !!held,
		))
	return data


/datum/controller/subsystem/economy/proc/cyberpunk_contract_terminal_ui_act(action, list/params, mob/user, obj/machinery/vending/terminal)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user || !terminal?.has_contract_terminal_module())
		return FALSE
	if(terminal.machine_stat & (BROKEN|NOPOWER))
		to_chat(living_user, span_warning("[terminal]'s contract terminal is offline."))
		return TRUE
	switch(action)
		if("submit_held")
			return submit_cyberpunk_contract_terminal_item(living_user, terminal, living_user.get_active_held_item())
		if("send_mail")
			var/obj/item/held = living_user.get_active_held_item()
			var/datum/cyberpunk_contract_mail/mail = create_cyberpunk_contract_mail(living_user, terminal, held, params["recipient"])
			if(mail)
				to_chat(living_user, span_notice("You send [held] to [mail.recipient_name] as terminal mail #[mail.id]."))
				return TRUE
			to_chat(living_user, span_warning("[terminal] fails to route your held item."))
			return TRUE
		if("claim_mail")
			var/datum/cyberpunk_contract_mail/mail = cyberpunk_contract_mail["[params["id"]]"]
			return claim_cyberpunk_contract_mail(living_user, mail)
		if("dispatch_ai_courier")
			var/datum/cyberpunk_contract/contract = get_cyberpunk_contract(params["id"])
			return dispatch_cyberpunk_contract_ai_courier(living_user, terminal, contract, living_user.get_active_held_item())
		if("relay")
			return terminal.toggle_cyberspace_relay(living_user)
	return FALSE


/datum/controller/subsystem/economy/proc/dispatch_cyberpunk_contract_ai_courier(mob/living/user, obj/machinery/vending/terminal, datum/cyberpunk_contract/contract, obj/item/item)
	if(!user || !terminal || !contract || !item)
		return FALSE
	if(contract.status != CYBERPUNK_CONTRACT_ACCEPTED || contract.contract_type != CYBERPUNK_CONTRACT_DELIVERY || !contract.can_act_as_contractor(user))
		to_chat(user, span_warning("This contract cannot use your courier request."))
		return TRUE
	var/datum/cyberpunk_contract_condition/delivery/delivery_condition
	for(var/datum/cyberpunk_contract_condition/delivery/condition as anything in contract.completion_conditions)
		if(!istype(condition))
			continue
		delivery_condition = condition
		break
	if(!delivery_condition)
		to_chat(user, span_warning("This contract has no delivery route."))
		return TRUE
	if(item.cyberpunk_contract_id && item.cyberpunk_contract_id != contract.id)
		to_chat(user, span_warning("[item] is marked for another contract."))
		return TRUE
	if(item.cyberpunk_contract_id != contract.id && !contract.matches_target(item))
		to_chat(user, span_warning("[item] does not match contract target."))
		return TRUE
	var/atom/destination = delivery_condition.get_ai_destination(contract, terminal)
	if(!destination)
		to_chat(user, span_warning("No valid courier destination was found."))
		return TRUE
	if(!user.transferItemToLoc(item, get_turf(terminal)))
		to_chat(user, span_warning("[terminal] fails to hand off your cargo."))
		return TRUE
	item.cyberpunk_contract_id = contract.id
	contract.track_delivery_item(item)
	if(!cyberpunk_request_ai_delivery(terminal, destination, item, contract.id, terminal, CP_AI_CAP_HANDS))
		item.forceMove(get_turf(user))
		user.put_in_hands(item)
		to_chat(user, span_warning("No available courier accepted the task."))
		contract.add_history("[user.real_name || user.name] requested AI courier; no courier available")
		return TRUE
	contract.add_history("[user.real_name || user.name] dispatched AI courier from [terminal.get_cyberpunk_contract_terminal_label()]")
	to_chat(user, span_notice("Courier task dispatched for contract #[contract.id]."))
	return TRUE

/datum/controller/subsystem/economy/proc/cyberpunk_contract_phone_ui_data(mob/user)
	var/list/data = list(
		"contracts" = list(),
		"stats" = null,
	)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return data
	var/character_key = get_cyberpunk_contract_participant_key(living_user, living_user.get_bank_account())
	data["stats"] = get_cyberpunk_contract_stats(character_key)
	for(var/contract_id in cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = cyberpunk_contracts[contract_id]
		if(!contract?.can_view(living_user))
			continue
		if(contract.status in list(CYBERPUNK_CONTRACT_COMPLETED, CYBERPUNK_CONTRACT_FAILED, CYBERPUNK_CONTRACT_CANCELLED))
			continue
		data["contracts"] += list(contract.to_ui_data(living_user, FALSE))
	return data

/datum/controller/subsystem/economy/proc/cyberpunk_contract_phone_ui_act(action, list/params, mob/user)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return FALSE
	var/datum/cyberpunk_contract/contract = get_cyberpunk_contract(params["id"])
	if(!contract)
		return FALSE
	switch(action)
		if("accept")
			if(contract.accept(living_user))
				to_chat(living_user, span_notice("Contract #[contract.id] accepted."))
			else
				to_chat(living_user, span_warning("Unable to accept contract #[contract.id]."))
			return TRUE
		if("refuse")
			if(contract.refuse_offer(living_user))
				to_chat(living_user, span_notice("Contract #[contract.id] refused."))
			else
				to_chat(living_user, span_warning("Unable to refuse contract #[contract.id]."))
			return TRUE
		if("check")
			if(contract.check_nearby_target(living_user))
				to_chat(living_user, span_notice("Contract #[contract.id] progress updated."))
			else
				to_chat(living_user, span_warning("No matching contract target nearby."))
			return TRUE
		if("disclose")
			if(contract.disclose_evidence(living_user))
				to_chat(living_user, span_notice("Contract #[contract.id] evidence disclosed."))
			return TRUE
	return FALSE

/// City passports can be inspected from an ID, Citylink, a PDA or the round report.
/datum/cp13_passport_registry/proc/open_results()
	if(!finished || results_until || !length(participants))
		return
	results_until = world.time + results_duration
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_LOGGED_IN, PROC_REF(on_results_login))
	addtimer(CALLBACK(src, PROC_REF(end_results)), results_duration)
	for(var/client/player as anything in GLOB.clients)
		invite_participant(player.mob)

/datum/cp13_passport_registry/proc/on_results_login(datum/source, mob/user)
	SIGNAL_HANDLER
	if(user?.client && participants[user.client.ckey])
		addtimer(CALLBACK(src, PROC_REF(invite_participant), user), 1 SECONDS)

/datum/cp13_passport_registry/proc/end_results()
	UnregisterSignal(SSdcs, COMSIG_GLOB_MOB_LOGGED_IN)

/datum/cp13_passport_registry/proc/invite_participant(mob/user)
	if(!user?.client || !participants[user.client.ckey] || !results_open())
		return
	to_chat(user, span_boldnotice("<a href='?src=[REF(src)];results=1'>Итоги Брайт-Сити · Выдать REP и оставить отзывы</a>"))
	show_results(user)

/datum/cp13_passport_registry/Topic(href, list/href_list)
	if(href_list["results"])
		show_results(usr)

/datum/cp13_passport_registry/proc/show_results(mob/user)
	if(!results_open() || !user?.client || !participants[user.client.ckey])
		return
	var/datum/cp13_passport_view/browser = new(user)
	browser.final_report = TRUE
	browser.ui_interact(user)

/// Keep the selection on the viewer. A shared PDA must never act as the previous user.
/client/var/datum/cp13_passport_view/passport_app

/datum/computer_file/program/crew_manifest/ui_data(mob/user)
	if(!cyberpunk_uses_city_comms())
		return ..()
	if(!user.client)
		return list("pda" = TRUE)
	var/datum/cp13_passport_view/browser = user.client.passport_app
	if(!browser || browser.viewer?.resolve() != user)
		browser = new(user)
		user.client.passport_app = browser
		browser.on_pda = TRUE
	return browser.ui_data(user)

/datum/cp13_passport_view
	var/datum/weakref/viewer
	var/datum/weakref/card_ref
	var/datum/cp13_passport/selected
	var/on_pda = FALSE
	var/final_report = FALSE
	var/results_step = "ask_rep"
	var/list/matches
	var/query = ""
	var/page = 1
	var/review_page = 1
	var/message

/datum/cp13_passport_view/New(mob/user)
	viewer = WEAKREF(user)

/datum/cp13_passport_view/proc/author(mob/user)
	RETURN_TYPE(/datum/cp13_passport)
	if(!user?.client || viewer?.resolve() != user)
		return
	var/datum/cp13_passport_registry/registry = cp13_registry()
	if(final_report)
		return registry.results_open() ? registry.participants[user.client.ckey] : null
	var/datum/cp13_passport/profile = user.mind?.city_passport
	if(profile?.account?.owner_key == user.client.ckey)
		return profile

/datum/cp13_passport_view/proc/allowed(mob/user)
	if(!user?.client || viewer?.resolve() != user)
		return FALSE
	if(final_report)
		return !!author(user)
	if(!isliving(user) || user.stat != CONSCIOUS)
		return FALSE
	if(card_ref)
		var/obj/item/card/id/card = card_ref.resolve()
		return card && card.city_passport == selected && card.passport_readable(user)
	if(on_pda)
		return TRUE // The computer enforces access to its active program.
	var/mob/living/carbon/subscriber = user
	return istype(subscriber) && !!subscriber.get_citylink_interface()

/datum/cp13_passport_view/ui_state(mob/user)
	return final_report ? GLOB.always_state : GLOB.conscious_state

/datum/cp13_passport_view/ui_status(mob/user, datum/ui_state/state)
	return allowed(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/cp13_passport_view/ui_interact(mob/user, datum/tgui/ui)
	if(!allowed(user))
		qdel(src)
		return
	ui = new(user, src, "CyberpunkPassport", final_report ? "Итоги Брайт-Сити" : "Паспорт")
	if(!ui.open())
		qdel(ui)
		qdel(src)
		return
	ui.set_autoupdate(FALSE)

/datum/cp13_passport_view/ui_close(mob/user)
	qdel(src)

/datum/cp13_passport_view/proc/search(value)
	var/datum/cp13_passport_registry/registry = cp13_registry()
	query = trim(copytext_char(value, 1, 65))
	matches = list()
	page = 1
	selected = null
	var/datum/cp13_passport/own = final_report ? author(viewer?.resolve()) : null
	var/list/documents = final_report ? registry.player_documents : registry.records
	for(var/document in documents)
		var/datum/cp13_passport/profile = registry.records[document]
		if(final_report && !registry.eligible_candidate(profile, own, results_step == "rep"))
			continue
		if(!query || findtext(profile.full_name, query) || findtext(document, query) || (final_report && findtext(profile.occupation, query)))
			matches += document
	if(!final_report)
		shuffle_inplace(matches)

/datum/cp13_passport_view/ui_data(mob/user)
	if(!allowed(user))
		return list("pda" = on_pda)
	var/datum/cp13_passport_registry/registry = cp13_registry()
	var/datum/cp13_passport/own = author(user)
	var/list/data = list("pda" = on_pda, "final" = final_report, "card" = !!card_ref, "query" = query, "own" = own?.number, "message" = message)
	if(final_report)
		var/list/reports = list()
		for(var/number in registry.player_documents)
			var/datum/cp13_passport/profile = registry.player_documents[number]
			if(profile.account == own.account)
				reports += list(profile.personal_summary(TRUE))
		data["reports"] = reports
		data["step"] = results_step
		data["seconds"] = CEILING(max(0, registry.results_until - world.time) / (1 SECONDS), 1)
		data["transferPercent"] = own.account.transfer_percent()
		if(results_step != "rep" && results_step != "review")
			return data
	if(selected && !card_ref && !registry.records[selected.number])
		selected = null
	if(!selected)
		if(isnull(matches))
			search("")
		var/list/rows = list()
		for(var/index in ((page - 1) * 16 + 1) to min(page * 16, length(matches)))
			var/datum/cp13_passport/profile = registry.records[matches[index]]
			if(profile)
				var/list/row = list("id" = profile.number, "name" = profile.full_name)
				if(final_report)
					row["job"] = profile.occupation
					if(results_step == "rep")
						row["waitDays"] = CEILING(profile.account.remaining(own.account, world.realtime) / (1 DAYS), 1)
					else
						row["reviewed"] = !profile.can_review(own)
				rows += list(row)
		data["entries"] = rows
		data["page"] = page
		data["pages"] = max(1, CEILING(length(matches) / 16, 1))
		return data

	data["profile"] = profile_data()
	if(!final_report && !card_ref && own == selected && selected.subject?.resolve() == user)
		data["edit"] = selected.resident
	data["canReview"] = selected.can_review(own) && (!registry.finished || final_report)
	return data

/datum/cp13_passport_view/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	return handle(ui.user, action, params)

/datum/cp13_passport_view/proc/handle(mob/user, action, list/params)
	if(!allowed(user))
		return FALSE
	var/datum/cp13_passport_registry/registry = cp13_registry()
	var/datum/cp13_passport/own = author(user)
	message = null
	if(final_report)
		if(action == "buy_asset")
			if(!istext(params["document"]) || !own)
				return FALSE
			var/datum/cp13_passport/recipient = registry.player_documents[params["document"]]
			if(!recipient || recipient.account != own.account)
				return FALSE
			message = recipient.buy_offer(params["asset"]) ? "Выкуплено." : "Проверьте баланс и свободные места."
			return TRUE
		if(action == "step")
			var/next_step = params["step"]
			switch(results_step)
				if("ask_rep")
					if(!(next_step in list("rep", "ask_review")))
						return FALSE
				if("rep")
					if(next_step != "ask_review")
						return FALSE
				if("ask_review")
					if(!(next_step in list("review", "done")))
						return FALSE
				if("done")
					if(!(next_step in list("review", "rep")))
						return FALSE
				if("review")
					if(next_step != "done")
						return FALSE
			set_results_step(next_step)
			return TRUE
		if(results_step != "rep" && results_step != "review")
			return FALSE
		if(action == "commend" && results_step == "rep")
			var/document = params["id"]
			if(!istext(document) || !(document in matches))
				return FALSE
			var/datum/cp13_passport/target = registry.player_documents[document]
			if(!registry.eligible_candidate(target, own, TRUE) || !target.commend(own, world.realtime))
				message = "Благодарность недоступна."
				return TRUE
			message = "REP аккаунта повышена."
			set_results_step("ask_review")
			return TRUE
	if(!card_ref)
		switch(action)
			if("lookup")
				if(!istext(params["query"]))
					return FALSE
				search(params["query"])
				return TRUE
			if("directory")
				selected = null
				return TRUE
			if("browse")
				if(!isnum(params["page"]))
					return FALSE
				page = clamp(round(params["page"]), 1, max(1, CEILING(length(matches) / 16, 1)))
				return TRUE
			if("inspect")
				var/doc = params["id"]
				if(!istext(doc) || (doc != own?.number && !(doc in matches)))
					return FALSE
				var/datum/cp13_passport/profile = registry.records[doc]
				if(!profile || (final_report && (results_step != "review" || !profile.can_review(own))))
					return FALSE
				selected = profile
				review_page = 1
				return TRUE
	if(!selected || params["id"] != selected.number)
		return FALSE
	if(action == "comments" && isnum(params["page"]))
		review_page = clamp(round(params["page"]), 1, max(1, CEILING(length(selected.reviews) / 8, 1)))
		return TRUE
	if(!own)
		return FALSE
	if(action == "review")
		if(registry.finished && !final_report)
			return FALSE
		if(selected.review(own, params["rating"], params["text"]))
			message = "Отзыв опубликован."
			review_page = 1
			if(final_report)
				set_results_step("done")
		else
			message = "Отзыв отклонён."
		return TRUE
	if(final_report || card_ref || selected != own || selected.subject?.resolve() != user)
		return FALSE
	if(action != "occupation" || !selected.resident || !istext(params["job"]))
		return FALSE
	var/datum/preferences/prefs = user.client.prefs
	var/title = prefs.sanitize_role_custom_title(params["job"])
	if(title && is_ic_filtered(title))
		message = "Недопустимое название."
		return TRUE
	if(prefs.passport_character_id() != selected.character_id)
		message = "Выберите своего персонажа в настройках."
		return TRUE
	var/datum/job/cyberpunk/city_worker/role = SSjob.get_job_type(/datum/job/cyberpunk/city_worker)
	var/list/setup = prefs.character_role_setups[role.title] || list()
	if(title)
		setup["custom_title"] = title
	else
		setup -= "custom_title"
	prefs.character_role_setups[role.title] = setup
	prefs.save_character()
	selected.occupation = title || "Житель"
	message = "Должность в реестре обновлена."
	return TRUE

/datum/cp13_passport_view/proc/set_results_step(next_step)
	results_step = next_step
	selected = null
	matches = null
	query = ""
	page = 1
	review_page = 1

/datum/cp13_passport_view/proc/profile_data()
	selected.prepare()
	var/list/labels = cp13_contract_labels()
	var/list/ex = list()
	for(var/kind in labels)
		var/list/counters = selected.results[kind]
		ex += list(list("label" = labels[kind], "done" = counters?[1] || 0, "failed" = counters?[2] || 0))
	var/list/comments = list()
	for(var/index in (length(selected.reviews) - (review_page - 1) * 8) to max(1, length(selected.reviews) - review_page * 8 + 1) step -1)
		comments += list(selected.reviews[index])
	return list(
		"id" = selected.number, "name" = selected.full_name, "job" = selected.occupation,
		"rep" = selected.rep, "ex" = selected.completed(), "results" = ex,
		"photo" = selected.photo(), "visible" = selected.show_photo,
		"counts" = selected.stars, "reviews" = comments, "page" = review_page,
		"pages" = max(1, CEILING(length(selected.reviews) / 8, 1)),
	)

/// Character setup can inspect the selected slot even before the first spawn.
/// Keep this view out of the city register and never resolve it from a client-supplied ID.
/datum/cp13_passport_view/preview
	var/slot

/datum/cp13_passport_view/preview/New(mob/user)
	..()
	var/datum/preferences/prefs = user.client.prefs
	slot = prefs.default_slot
	var/datum/cp13_rep_account/account = cp13_registry().account_for(user.client.ckey)
	var/character_id = prefs.passport_character_id()
	if(character_id)
		selected = account.characters[character_id]
		if(selected)
			return
	selected = new
	selected.account = account
	selected.character_id = character_id
	var/list/saved = character_id ? account.storage.get_key(character_id) : null
	if(saved)
		selected.load_history(saved)
	selected.full_name = prefs.read_preference(/datum/preference/name/real_name)
	var/list/setup = prefs.character_role_setups["City Worker"]
	selected.occupation = setup?["custom_title"] || "Должность не назначена"
	if(prefs.character_preview_view?.body)
		selected.subject = WEAKREF(prefs.character_preview_view.body)

/datum/cp13_passport_view/preview/allowed(mob/user)
	if(!user?.client || viewer?.resolve() != user || user.client.ckey != selected.account.owner_key)
		return FALSE
	var/datum/preferences/prefs = user.client.prefs
	return prefs?.default_slot == slot && prefs.passport_character_id() == selected.character_id

/datum/cp13_passport_view/preview/ui_state(mob/user)
	return GLOB.always_state

/datum/cp13_passport_view/preview/ui_data(mob/user)
	if(!allowed(user))
		return list()
	refresh_preview()
	return list("preview" = TRUE, "reports" = list(selected.personal_summary(FALSE)), "profile" = profile_data(), "message" = message, "transferPercent" = selected.account.transfer_percent())

/datum/cp13_passport_view/preview/handle(mob/user, action, list/params)
	if(action == "comments")
		return ..()
	if(!allowed(user) || params["id"] != selected.number)
		return FALSE
	message = null
	refresh_preview()
	if(action == "preset")
		return selected.set_starting_item(params["asset"])
	if(action == "portrait")
		if(!selected.show_photo || world.time < selected.next_photo || !selected.subject?.resolve())
			return FALSE
		selected.next_photo = world.time + 5 SECONDS
		selected.portrait = null
		message = "Фото обновлено."
		return TRUE
	if(action != "visibility")
		return FALSE
	// A new slot needs a private history key, not a public document number.
	if(!selected.character_id)
		selected.character_id = user.client.prefs.passport_character_id(TRUE)
		if(!selected.character_id)
			return FALSE
	// A passport may have been issued since this preview was opened.
	var/datum/cp13_passport/issued = selected.account.characters[selected.character_id]
	if(issued)
		selected = issued
	selected.show_photo = !selected.show_photo
	selected.save_history()
	return TRUE

/datum/cp13_passport_view/preview/proc/refresh_preview()
	if(!selected.character_id)
		return
	var/datum/cp13_passport/issued = selected.account.characters[selected.character_id]
	if(issued)
		selected = issued
	else
		var/list/current = selected.account.storage.get_key(selected.character_id)
		if(current)
			selected.load_history(current)

/datum/cp13_passport/proc/personal_summary(final_report)
	var/list/rows = cp13_gear_rows(progress)
	var/list/quotes = list()
	if(final_report)
		for(var/id in offers)
			var/list/offer = offers[id]
			quotes += list(list("id" = id, "name" = offer["record"]["name"], "price" = offer["price"], "upgrade" = offer["upgrade"], "vehicle" = offer["vehicle"]))
	var/level = cp13_meta_level(progress["xp"])
	return list(
		"document" = number, "name" = full_name, "frozen" = frozen, "level" = level,
		"xp" = progress["xp"], "next" = level < 20 ? cp13_level_threshold(level + 1) : null,
		"funds" = progress["funds"], "gain" = funds_gain, "xpGain" = xp_gain,
		"items" = rows, "offers" = quotes,
	)

/proc/cp13_gear_rows(list/progress)
	var/list/rows = list()
	var/list/items = progress?["items"]
	for(var/id in items)
		var/list/record = items[id]
		rows += list(list(
			"id" = id, "name" = record["name"], "modules" = length(record["item_modules"]),
			"implant" = ispath(text2path(record["type"]), /obj/item/organ/cyberimp),
			"preset" = (id in progress["preset"]), "zones" = record["zones"], "zone" = record["zone"],
		))
	return rows

/datum/cp13_passport/proc/set_starting_item(id, zone)
	if(!istext(id) || !character_id)
		return FALSE
	var/list/record = progress["items"][id]
	if(!record || !cp13_gear_type(text2path(record["type"])))
		return FALSE
	var/list/preset = progress["preset"]
	if(!isnull(zone))
		if(!(id in preset) || !istext(zone))
			return FALSE
		for(var/list/choice as anything in record["zones"])
			if(choice["id"] == zone)
				record["zone"] = zone
				save_history()
				return TRUE
		return FALSE
	if(id in preset)
		preset -= id
	else
		preset += id
	save_history()
	return TRUE
