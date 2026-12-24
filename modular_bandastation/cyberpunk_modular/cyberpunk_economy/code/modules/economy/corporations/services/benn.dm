//CYBERPUNK CORPORATIONS - Benn service completion.
/obj/item/healthanalyzer/benn_lifeline
	name = "Benn Lifeline analyzer"
	desc = "A Benn-branded medical analyzer tuned for fast field triage."
	cyberpunk_manufacturer = "Benn"
	cyberpunk_quality = 118
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 180

/obj/item/reagent_containers/hypospray/medipen/salbutamol/benn
	name = "Benn ClearBreath medipen"
	desc = "A Benn-branded emergency respiratory medipen."
	cyberpunk_manufacturer = "Benn"
	cyberpunk_quality = 115
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 140

/obj/item/reagent_containers/cup/beaker/large/epinephrine/benn
	name = "Benn PulseGuard vial"
	desc = "A sealed Benn emergency vial for premium medical support kits."
	cyberpunk_manufacturer = "Benn"
	cyberpunk_quality = 120
	cyberpunk_rarity = "rare"
	cyberpunk_base_price = 240

/obj/item/reagent_containers/applicator/pill/epinephrine/benn
	name = "Benn PulseTab"
	desc = "A Benn emergency stabilizer pill sealed for field responders."
	cyberpunk_manufacturer = "Benn"
	cyberpunk_quality = 112
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 95

/obj/item/reagent_containers/applicator/pill/salbutamol/benn
	name = "Benn ClearTab"
	desc = "A Benn respiratory support pill for compact response kits."
	cyberpunk_manufacturer = "Benn"
	cyberpunk_quality = 112
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 90

/proc/cyberpunk_prepare_benn_package(obj/item/storage/box/package, subscribed = FALSE)
	if(!package)
		return FALSE
	new /obj/item/stack/medical/wrap/gauze(package)
	new /obj/item/stack/medical/bruise_pack(package)
	new /obj/item/healthanalyzer/benn_lifeline(package)
	new /obj/item/reagent_containers/hypospray/medipen/salbutamol/benn(package)
	new /obj/item/reagent_containers/applicator/pill/salbutamol/benn(package)
	if(subscribed)
		new /obj/item/reagent_containers/hypospray/medipen/atropine(package)
		new /obj/item/reagent_containers/cup/beaker/large/epinephrine/benn(package)
		new /obj/item/reagent_containers/applicator/pill/epinephrine/benn(package)
	return TRUE

/// Records medical or genetic data for the provider of the service.
/proc/cyberpunk_record_benn_biodata(atom/source, edict_id, activity, amount = 1, credits = 0, branded_service = FALSE, corporation_id)
	if(!source || !SScyberpunk_corporations)
		return FALSE
	var/manufacturer = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(source))
	if(!corporation_id)
		var/company_at_source = cyberpunk_corporate_area_id(source)
		corporation_id = (company_at_source == CYBERPUNK_CORP_MEDICAL || manufacturer == CYBERPUNK_CORP_MEDICAL) ? CYBERPUNK_CORP_MEDICAL : CYBERPUNK_CORP_BENN
	if(!SScyberpunk_corporations?.cyberpunk_corporation_has_edict(corporation_id, edict_id))
		return FALSE
	if(!branded_service && manufacturer != corporation_id && cyberpunk_property_edict_multiplier(source, corporation_id, edict_id, 2) == 1)
		return FALSE
	return SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "bio", amount, credits, activity)

/mob/living/carbon/var/cyberpunk_benn_scan_available_at = 0

/datum/cyberpunk_corporation/var/list/benn_dna_sample_after = list()

/// Benn services collect game research data and recognizable foreign implant or equipment signatures.
/proc/cyberpunk_collect_benn_dna_sample(mob/living/carbon/human/patient, activity, revived = FALSE, corporation_id)
	if(!istype(patient) || !patient.dna || patient.stat == DEAD)
		return FALSE
	corporation_id ||= cyberpunk_corporate_area_id(patient) == CYBERPUNK_CORP_MEDICAL ? CYBERPUNK_CORP_MEDICAL : CYBERPUNK_CORP_BENN
	var/datum/cyberpunk_corporation/benn = SScyberpunk_corporations?.cyberpunk_corporations[corporation_id]
	if(!benn?.has_edict("benn_dna_storage"))
		return FALSE
	var/area/patient_area = get_area(patient)
	if(!patient_area || is_area_virtual(patient_area))
		return FALSE
	var/character_key = SSeconomy.get_cyberpunk_contract_character_key(patient, patient.get_bank_account())
	if(!character_key)
		return FALSE
	if(revived && benn.is_service_employee(patient, SSeconomy.get_cyberpunk_contract_participant_key(patient, patient.get_bank_account())))
		return FALSE
	var/sample_key = revived ? "revival:[character_key]" : character_key
	if(benn.benn_dna_sample_after[sample_key] > world.time)
		return FALSE
	benn.benn_dna_sample_after[sample_key] = world.time + (revived ? (5 MINUTES) : (1 MINUTES))

	benn.add_data("bio", revived ? 6 : 2, activity)
	var/list/foreign_ids = list()
	var/job_corporation = patient.mind?.assigned_role?.get_cyberpunk_corporation_id()
	if(job_corporation in list(CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT))
		foreign_ids += job_corporation
	var/list/equipment = patient.get_equipped_items(INCLUDE_HELD) + patient.organs
	for(var/obj/item/item as anything in equipment)
		var/id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(item))
		if(id in list(CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT))
			foreign_ids |= id
	for(var/id in foreign_ids)
		var/datum/cyberpunk_corporation/foreign = SScyberpunk_corporations.get_cyberpunk_corporation(id)
		benn.steal_technology_from(foreign, revived ? 8 : 2, activity)
	return TRUE

/mob/living/basic/cyberpunk_corporate_agent/service_drone/dna_sampler
	agent_title = "clinical sampling drone"

/mob/living/basic/cyberpunk_corporate_agent/service_drone/dna_sampler/complete_treatment()
	var/mob/living/carbon/human/patient = target_ref?.resolve()
	if(!istype(patient) || !patient.IsReachableBy(src))
		return FALSE
	if(cyberpunk_collect_benn_dna_sample(patient, "Clinical sampling drone: DNA storage", corporation_id = corporation_id))
		visible_message(span_notice("[src] confirms the clinical scan of [patient]."))
	QDEL_IN(src, 1 SECONDS)
	return TRUE

/proc/cyberpunk_complete_benn_service(datum/weakref/user_ref, corporation_id, service_id)
	var/mob/living/user = user_ref?.resolve()
	if(!user || QDELETED(user))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	cyberpunk_spawn_service_agent(corporation_id, service_id, user, corporation?.get_service_label(service_id))
	switch(service_id)
		if("medical")
			var/heal_amount = corporation?.is_subscribed(user) ? 60 : 35
			user.heal_ordered_damage(heal_amount, list(BRUTE, BURN, TOX, OXY))
			to_chat(user, span_notice("Benn remote medical service completes treatment protocol."))
		if("body")
			var/mob/living/carbon/carbon_user = user
			if(istype(carbon_user) && carbon_user.dna)
				carbon_user.dna.adjust_humanoidity_stabilized_bonus(corporation?.is_subscribed(user) ? 12 : 7)
			user.adjust_stamina_loss(-25)
			to_chat(user, span_notice("Benn body stabilization raises your humanoidity buffer."))
		if("stealth")
			user.adjust_stamina_loss(-45)
			to_chat(user, span_notice("Benn stealth conditioning clears fatigue and dampens your network profile."))
		if("chemistry")
			var/obj/item/storage/box/package = new(get_turf(user))
			package.name = "Benn chemistry kit"
			cyberpunk_prepare_benn_package(package, corporation?.is_subscribed(user))
			if(hascall(package, "set_cyberpunk_manufacturer"))
				call(package, "set_cyberpunk_manufacturer")("Benn")
			if(!user.put_in_hands(package))
				package.forceMove(get_turf(user))
			to_chat(user, span_notice("Benn chemical support delivers a compact chemistry kit."))
	SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "bio", 2, 0, "Benn service completed: [service_id]")
	if(ishuman(user) && corporation?.has_edict("benn_dna_storage") && (service_id in list("medical", "body")))
		var/atom/source = corporation.get_nearby_service_source(user)
		if(source && user.stat != DEAD)
			var/mob/living/basic/cyberpunk_corporate_agent/service_drone/dna_sampler/drone = new(get_turf(source), corporation_id, "dna storage", user.real_name)
			drone.target_ref = WEAKREF(user)
			drone.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, user)
			to_chat(user, span_notice("Бэнь направила клинический дрон для анализа. Оставайся рядом."))
	if(iscarbon(user))
		cyberpunk_record_benn_biodata(user, "benn_gene_registry", "Medical service: genetic registry", 2, 1, branded_service = TRUE, corporation_id = corporation_id)
		if(service_id == "medical")
			cyberpunk_record_benn_biodata(user, "benn_self_analysis", "Remote treatment", branded_service = TRUE, corporation_id = corporation_id)
	return TRUE

// Crimson Team. A paid policy follows the character. Each death creates a
// separate ticket, so old radio links and timers cannot claim a later call.
/datum/cyberpunk_corporation
	var/list/cy_crimson_policies
	var/list/cy_crimson_calls
	var/list/cy_crimson_registered

/datum/cyberpunk_corporation/proc/cy_crimson_subscribe(mob/living/user, character_key, cost)
	if(!cy_crimson_policies)
		RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(cy_crimson_on_death))
		cy_crimson_policies = list()
		cy_crimson_calls = list()
	cy_crimson_policies[character_key] = list("price" = cost, "account" = WEAKREF(user.get_bank_account()))

/datum/cyberpunk_corporation/proc/cy_crimson_on_death(datum/source, mob/living/carbon/human/patient, gibbed)
	SIGNAL_HANDLER
	if(!istype(patient) || gibbed || !get_turf(patient) || is_area_virtual(get_area(patient)))
		return
	var/key = SScyberpunk_property.get_cyberpunk_business_key(patient, patient.get_bank_account())
	var/list/policy = cy_crimson_policies[key]
	if(!policy || !subscribers[key] || cy_crimson_calls[key])
		return
	var/datum/cy_crimson_call/ticket = new
	cy_crimson_calls[key] = ticket
	ticket.open(src, patient, key, policy)

/datum/cyberpunk_corporation/proc/cy_crimson_staff(mob/living/person)
	if(!istype(person))
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/npc = person
	if(istype(npc) && npc.cyberpunk_corporation_id == id)
		return TRUE
	var/mob/living/basic/cyberpunk_corporate_agent/agent = person
	if(istype(agent) && agent.corporation_id == id)
		return TRUE
	return is_service_employee(person, SSeconomy.get_cyberpunk_contract_participant_key(person, person.get_bank_account()))

/datum/cy_crimson_call
	var/datum/cyberpunk_corporation/company
	var/datum/weakref/patient_ref
	var/datum/weakref/account_ref
	var/policy_key
	var/price
	var/claim_until
	var/due
	var/delivered = FALSE
	var/by_drone = FALSE
	var/datum/weakref/drone_ref

/datum/cy_crimson_call/proc/open(datum/cyberpunk_corporation/provider, mob/living/patient, key, list/policy)
	company = provider
	patient_ref = WEAKREF(patient)
	policy_key = key
	account_ref = policy["account"]
	price = policy["price"]
	claim_until = world.time + 1 MINUTES
	patient.become_area_sensitive(REF(src))
	RegisterSignal(patient, COMSIG_ENTER_AREA, PROC_REF(on_arrival))
	RegisterSignal(patient, COMSIG_LIVING_REVIVE, PROC_REF(on_revival))
	RegisterSignal(patient, COMSIG_QDELETING, PROC_REF(close))
	if(istype(get_area(patient), /area/cyberpunk/city/corporate/field_medical))
		delivered = TRUE
	var/report = "Вызов Кримсон Тим. [patient.real_name], [get_area_name(patient, TRUE)] [COORD(patient)]."
	company.broadcast_corporate_alert(report, patient)
	for(var/mob/living/employee in GLOB.player_list)
		if(employee.stat == CONSCIOUS && company.cy_crimson_staff(employee))
			to_chat(employee, span_warning("[report] <a href='?src=[REF(src)];take=1'>Беру</a> (60 сек.)"))
	addtimer(CALLBACK(src, PROC_REF(dispatch)), 1 MINUTES)

/datum/cy_crimson_call/Topic(href, list/href_list)
	. = ..()
	var/mob/living/operator = usr
	if(. || !href_list["take"] || !istype(operator) || operator.incapacitated || !company?.cy_crimson_staff(operator))
		return
	if(!claim())
		to_chat(operator, span_warning("Этот вызов уже принят или закрыт."))
		return
	company.broadcast_corporate_alert("[operator.real_name] принял вызов. На эвакуацию 5 минут.", operator)

/datum/cy_crimson_call/proc/claim()
	if(due || world.time >= claim_until)
		return FALSE
	start_countdown(world.time)
	return TRUE

/datum/cy_crimson_call/proc/start_countdown(start_time)
	due = start_time + 5 MINUTES
	addtimer(CALLBACK(src, PROC_REF(check_overdue)), max(1, due + 1 MINUTES - world.time))

/datum/cy_crimson_call/proc/dispatch()
	if(due)
		return
	start_countdown(claim_until)
	var/mob/living/patient = patient_ref?.resolve()
	if(delivered || !patient || patient.stat != DEAD)
		return
	var/turf/launch = hospital()
	if(!launch)
		return
	var/mob/living/basic/cyberpunk_corporate_agent/service_drone/crimson/drone = new(launch, company.id, "эвакуация", patient.real_name)
	drone.ticket_ref = WEAKREF(src)
	drone_ref = WEAKREF(drone)
	drone.target_ref = patient_ref
	drone.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, patient)
	company.broadcast_corporate_alert("Медицинский дрон вылетел за [patient.real_name].", drone)

/datum/cy_crimson_call/proc/hospital()
	for(var/path in list(/area/cyberpunk/city/corporate/field_medical/ward, /area/cyberpunk/city/corporate/field_medical/lobby, /area/cyberpunk/city/corporate/field_medical))
		var/area/ward = GLOB.areas_by_type[path]
		if(!ward)
			continue
		for(var/list/zlevel as anything in ward.get_zlevel_turf_lists())
			for(var/turf/open/floor/tile in zlevel)
				if(!tile.is_blocked_turf())
					return tile
	var/turf/site = get_turf(company.get_corporate_workstation())
	if(!site)
		return
	for(var/turf/open/floor/tile in RANGE_TURFS(3, site))
		if(istype(get_area(tile), /area/cyberpunk/city/corporate/field_medical) && !tile.is_blocked_turf())
			return tile

/datum/cy_crimson_call/proc/on_arrival(mob/living/patient, area/destination)
	SIGNAL_HANDLER
	if(delivered || !istype(destination, /area/cyberpunk/city/corporate/field_medical) || patient.stat != DEAD)
		return
	delivered = TRUE
	var/atom/movable/carrier = patient
	var/authorized = by_drone
	while(!authorized && ismovable(carrier))
		var/mob/living/puller = carrier.pulledby
		if(istype(puller))
			authorized = company.cy_crimson_staff(puller)
			break
		if(isliving(carrier) && carrier != patient)
			authorized = company.cy_crimson_staff(carrier)
		else if(isobj(carrier))
			authorized = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(carrier)) == company.id
		carrier = carrier.loc
	if(!authorized)
		compensate(5)
	company.broadcast_corporate_alert("[patient.real_name] доставлен. Требуется реанимация.", patient)
	if(!by_drone)
		var/mob/living/responder = drone_ref?.resolve()
		if(responder)
			qdel(responder)

/datum/cy_crimson_call/proc/compensate(multiplier)
	var/datum/bank_account/account = account_ref?.resolve()
	var/amount = price * multiplier
	if(!account || amount <= 0)
		return FALSE
	// The bank collects outstanding corporate debt from future receipts. If
	// banking is offline, adjust_money queues exactly one positive credit.
	var/datum/bank_account/funds = company.ensure_account()
	var/reason = "Компенсация Кримсон Тим ×[multiplier]"
	var/available = clamp(funds.account_balance, 0, amount)
	if(available && !company.charge_funds(available, reason))
		available = 0
	var/debt = amount - available
	if(debt > 0)
		funds.account_debt += debt
		funds.add_log_to_history(-debt, "[reason] · долг")
		company.record_profit_entry(reason, -debt, -debt, 0, "expense")
		company.add_history("[reason] · в долг [debt] кр.")
	return account.adjust_money(amount, reason)

/// Compensation continues even after arrival if the patient is still dead.
/datum/cy_crimson_call/proc/check_overdue()
	var/mob/living/patient = patient_ref?.resolve()
	if(!patient || patient.stat != DEAD)
		qdel(src)
		return
	var/late_minutes = FLOOR((world.time - due) / (1 MINUTES), 1)
	if(late_minutes > 0)
		due += late_minutes * (1 MINUTES)
		compensate(late_minutes)
	addtimer(CALLBACK(src, PROC_REF(check_overdue)), max(1, due + 1 MINUTES - world.time))

/datum/cy_crimson_call/proc/on_revival(mob/living/patient)
	SIGNAL_HANDLER
	// revive() also fires the signal on an unsuccessful attempt.
	if(patient.stat != DEAD)
		qdel(src)

/datum/cy_crimson_call/proc/close()
	SIGNAL_HANDLER
	qdel(src)

/datum/cy_crimson_call/Destroy()
	var/mob/living/patient = patient_ref?.resolve()
	patient?.lose_area_sensitivity(REF(src))
	if(company?.cy_crimson_calls?[policy_key] == src)
		company.cy_crimson_calls -= policy_key
	company = null
	var/mob/living/responder = drone_ref?.resolve()
	if(responder)
		qdel(responder)
	return ..()

/mob/living/basic/cyberpunk_corporate_agent/service_drone/crimson
	agent_title = "эвакуационный дрон"
	service_lifetime = 5 MINUTES
	var/datum/weakref/ticket_ref

/mob/living/basic/cyberpunk_corporate_agent/service_drone/crimson/complete_treatment()
	var/datum/cy_crimson_call/ticket = ticket_ref?.resolve()
	var/mob/living/patient = target_ref?.resolve()
	if(!ticket || ticket.delivered || !patient || patient.stat != DEAD || !isturf(patient.loc) || patient.buckled || !patient.IsReachableBy(src))
		return FALSE
	var/turf/destination = ticket.hospital()
	if(!destination)
		return FALSE
	ticket.by_drone = TRUE
	patient.forceMove(destination)
	ticket.delivered = get_turf(patient) == destination
	if(!ticket.delivered)
		ticket.by_drone = FALSE
		return FALSE
	QDEL_IN(src, 1 SECONDS)
	return TRUE

// Services use the same price quote as the local doctor. No charge until the
// procedure completes, and no new injuries can be added to an accepted bill.
/datum/cyberpunk_npc_service/healing/proc/cy_crimson_quote(mob/living/patient, subscribed, list/limits)
	var/list/fees = quote(patient)
	var/total = 0
	var/units = 0
	var/list/injuries = list()
	for(var/kind in fees)
		var/damage = amount(patient, kind)
		if(limits)
			damage = min(damage, limits[kind] || 0)
		if(!damage)
			continue
		total += fees[kind] * damage
		units += damage
		injuries[kind] = damage
	// Oxygen treatment also repairs organic lungs. Keep NPC prices but count that time once.
	for(var/obj/item/organ/part in injuries)
		if(part.slot == ORGAN_SLOT_LUNGS)
			units -= min(injuries[part], injuries[OXY] || 0)
			break
	return list("amount" = CEILING(total * (subscribed ? 95 : 120) / 100, 1), "time" = CEILING(units / 10, 1) * 5 SECONDS, "injuries" = injuries)

/obj/machinery/vending/proc/cy_crimson_ready(mob/living/operator, datum/cyberpunk_corporation/company, edict)
	return !QDELETED(src) && !QDELETED(operator) && is_operational && !operator.incapacitated && Adjacent(operator) && !is_area_virtual(get_area(src)) && company?.id == CYBERPUNK_CORP_MEDICAL && get_cyberpunk_vendor_service_corporation() == company && company.has_edict(edict)

/obj/machinery/vending/proc/cy_crimson_services(mob/living/user, datum/cyberpunk_corporation/company)
	if(!ishuman(user) || company?.id != CYBERPUNK_CORP_MEDICAL || get_cyberpunk_vendor_service_corporation() != company)
		return FALSE
	var/mob/living/carbon/human/patient = user
	var/sub = company.is_subscribed(user)
	var/list/options = list()
	if(company.has_edict("crimson_scan"))
		options["Автоскан · [sub ? 10 : 20] кр."] = "crimson_scan"
	if(company.has_edict("crimson_doctor"))
		options["Полевой док · рассчитать стоимость"] = "crimson_doctor"
	if(company.has_edict("crimson_formal"))
		options["Установить формальприн · однократный"] = "crimson_formal"
	if(company.has_edict("crimson_genome") && !cp13_genemod_block_reason(patient))
		options["Геном · готовая доза в руке"] = "crimson_genome"
	if(company.has_edict("crimson_regen"))
		options["Регенерация конечности · [sub ? 400 : 500] кр."] = "crimson_regen"
	if(company.has_edict("crimson_kit"))
		options["[sub ? "Расширенная" : "Базовая"] аптечка · [sub ? 300 : 500] кр."] = "crimson_kit"
	if(company.has_edict("crimson_injection"))
		options["Укол счастья · [sub ? 50 : 150] кр."] = "crimson_injection"
	if(company.has_edict("crimson_farm"))
		options["Автоферма · подключить холодильник"] = "crimson_farm"
	if(company.has_edict("crimson_genebank"))
		options["Горевгеника · передать образец"] = "crimson_genebank"
	if(company.has_edict("crimson_slimes") || length(cy_slime_chambers))
		options["Слизетомник · обслуживание"] = "crimson_slimes"
	if(!length(options))
		to_chat(user, span_notice("Кримсон Тим пока не открыла дополнительные услуги."))
		return FALSE
	var/choice = tgui_input_list(user, "Выберите процедуру.", "Кримсон Тим", options)
	var/edict = options[choice]
	if(!edict || !cy_crimson_ready(user, company, edict) || sub != company.is_subscribed(user))
		return FALSE
	switch(edict)
		if("crimson_scan")
			if(!company.cy_edict_charge(patient, sub ? 10 : 20))
				return FALSE
			healthscan(user, patient, advanced = TRUE)
		if("crimson_doctor")
			var/datum/cyberpunk_npc_service/healing/doctor = new
			var/list/bill = doctor.cy_crimson_quote(patient, sub)
			qdel(doctor)
			if(!bill["amount"])
				to_chat(patient, span_notice("Повреждений нет."))
				return FALSE
			if(tgui_alert(user, "Восстановление за [bill["amount"]] кр. Займёт [bill["time"] / 10] сек. Не отходите от автомата.", "Полевой док", list("Начать", "Отмена")) != "Начать")
				return FALSE
			if(!cy_crimson_ready(user, company, edict) || !do_after(user, bill["time"], target = src) || !cy_crimson_ready(user, company, edict))
				return FALSE
			var/datum/cyberpunk_npc_service/healing/recheck = new
			var/list/current = recheck.cy_crimson_quote(patient, sub, bill["injuries"])
			qdel(recheck)
			var/list/injuries = current["injuries"]
			if(!length(injuries))
				to_chat(user, span_notice("Повреждения уже зажили. Деньги не списаны."))
				return FALSE
			if(!company.cy_edict_charge(user, min(current["amount"], bill["amount"])))
				return FALSE
			for(var/kind in injuries)
				var/obj/item/organ/part = kind
				if(istype(part))
					part.apply_organ_damage(-injuries[kind])
				else
					user.heal_damage_type(injuries[kind], kind)
			user.updatehealth()
		if("crimson_formal")
			if(locate(/obj/item/implant/cy_crimson_formal) in patient.implants)
				to_chat(user, span_warning("Уже установлен."))
				return FALSE
			var/obj/item/implant/cy_crimson_formal/injector = new
			if(!injector.implant(patient, user))
				qdel(injector)
				return FALSE
			to_chat(user, span_notice("Формальприн установлен."))
		if("crimson_genome")
			var/block_reason = cp13_genemod_block_reason(patient)
			if(block_reason)
				to_chat(user, span_warning(block_reason))
				return FALSE
			var/obj/item/dnainjector/dose = user.get_active_held_item()
			if(!istype(dose) || dose.used || !dose.cy_crimson_prepared || !patient.can_mutate() || patient.buckled || !isturf(patient.loc))
				to_chat(user, span_warning("Держите в руке неиспользованную дозу из городского секвенсора."))
				return FALSE
			if(!patient.forceMove(src))
				return FALSE
			var/finished = do_after(user, 15 SECONDS, target = user)
			if(QDELETED(patient) || patient.loc != src)
				return FALSE
			patient.forceMove(drop_location())
			if(!finished || !cy_crimson_ready(user, company, edict) || QDELETED(dose) || dose.used || user.get_active_held_item() != dose || !dose.inject(patient, user))
				return FALSE
			dose.used = TRUE
			qdel(dose)
		if("crimson_regen")
			var/list/zones = list("Левая рука" = BODY_ZONE_L_ARM, "Правая рука" = BODY_ZONE_R_ARM, "Левая нога" = BODY_ZONE_L_LEG, "Правая нога" = BODY_ZONE_R_LEG)
			for(var/label in zones.Copy())
				if(patient.get_bodypart(zones[label]))
					zones -= label
			if(!length(zones) || !(patient.mob_biotypes & MOB_ORGANIC))
				to_chat(patient, span_warning("Нет утраченных биологических конечностей для восстановления."))
				return FALSE
			var/zone = zones[tgui_input_list(patient, "Стойте рядом одну минуту.", "Восстановление", zones)]
			if(!zone || !cy_crimson_ready(user, company, edict) || !do_after(patient, 1 MINUTES, target = src) || !cy_crimson_ready(user, company, edict) || patient.get_bodypart(zone))
				return FALSE
			var/amount = sub ? 400 : 500
			var/datum/bank_account/account = user.get_bank_account()
			if(!account || !account.adjust_money(-amount, "Регенерация"))
				to_chat(patient, span_warning("Недостаточно средств."))
				return FALSE
			if(!patient.regenerate_limb(zone))
				account.adjust_money(amount, "Возврат за регенерацию")
				return FALSE
			company.add_funds(amount, "Регенерация")
		if("crimson_kit")
			if(!company.cy_edict_charge(user, sub ? 300 : 500))
				return FALSE
			var/kit = sub ? /obj/item/storage/medkit/advanced : /obj/item/storage/medkit/regular
			user.put_in_hands(new kit(drop_location()))
		if("crimson_injection")
			if(user.cy_crimson_vigor_until > world.time)
				to_chat(user, span_warning("Препарат ещё действует."))
				return FALSE
			if(!company.cy_edict_charge(user, sub ? 50 : 150))
				return FALSE
			user.cy_crimson_vigor_until = world.time + 3 MINUTES
			user.add_mood_event("cy_crimson_happy", /datum/mood_event/cy_crimson_happy)
		if("crimson_farm")
			return cy_crimson_link_fridge(user, company)
		if("crimson_genebank")
			return cy_crimson_sample(user, company)
		if("crimson_slimes")
			return cy_crimson_chamber(user, company)
	return TRUE

/mob/living/var/cy_crimson_vigor_until = 0

/datum/mood_event/cy_crimson_happy
	description = "В этот раз я могу всё!"
	mood_change = 2
	timeout = 3 MINUTES

/obj/item/organ/var/cy_crimson_preserved_until = 0

/obj/item/implant/cy_crimson_formal
	name = "формальприн"
	desc = "Одна доза продлевает решимость. При смерти капсула останавливает распад органов на пять минут."
	actions_types = null
	var/dose_ready = TRUE

/obj/item/implant/cy_crimson_formal/implant(mob/living/target, mob/user, silent, force)
	. = ..()
	if(. && imp_in == target)
		RegisterSignal(target, COMSIG_LIVING_STATUS_APPLIED, PROC_REF(on_status))
		RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(on_death))

/obj/item/implant/cy_crimson_formal/removed(mob/living/source, silent, special)
	UnregisterSignal(source, list(COMSIG_LIVING_STATUS_APPLIED, COMSIG_LIVING_DEATH))
	return ..()

/obj/item/implant/cy_crimson_formal/proc/on_status(mob/living/patient, datum/status_effect/effect)
	SIGNAL_HANDLER
	if(dose_ready && istype(effect, /datum/status_effect/determined))
		dose_ready = FALSE
		patient.reagents.add_reagent(/datum/reagent/determination, WOUND_DETERMINATION_SEVERE)
		to_chat(patient, span_notice("Формальприн продлевает решимость."))

/obj/item/implant/cy_crimson_formal/proc/on_death(mob/living/carbon/patient, gibbed)
	SIGNAL_HANDLER
	if(!gibbed && istype(patient))
		for(var/obj/item/organ/organ as anything in patient.organs)
			if(organ.organ_flags & ORGAN_ORGANIC)
				organ.cy_crimson_preserved_until = world.time + 5 MINUTES
	qdel(src)

// Genetics. Only real discoveries from a living carrier count. A fabricated
// control sample, a printout and a second research web grant no duplicate bounty.
/obj/item/dnainjector/var/cy_crimson_prepared = FALSE

/datum/cyberpunk_corporation/var/cy_crimson_jokers = 0

/datum/cyberpunk_corporation/proc/cy_crimson_discover(mob/living/carbon/patient, mutation_path)
	if(!istype(patient) || patient.stat == DEAD || !ispath(mutation_path, /datum/mutation) || !patient.dna?.get_mutation(mutation_path))
		return FALSE
	if(!has_edict("crimson_registration") || cy_crimson_registered?[mutation_path] || is_area_virtual(get_area(patient)))
		return FALSE
	LAZYSET(cy_crimson_registered, mutation_path, TRUE)
	add_data("bio", 5, "Регистрация мутации")
	var/datum/bank_account/account = patient.get_bank_account()
	account?.adjust_money(is_subscribed(patient) ? 100 : 50, "Первая регистрация мутации")
	return TRUE

/obj/machinery/proc/cy_crimson_station()
	if(!cyberpunk_reorganized_corporations())
		return FALSE
	if(istype(src, /obj/machinery/computer/dna_console/benn) || istype(get_area(src), /area/cyberpunk/city/corporate/field_medical))
		return TRUE
	for(var/datum/cyberpunk_machine_module/module as anything in cyberpunk_machine_modules)
		if(SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(module.corp_manufacturer) == CYBERPUNK_CORP_MEDICAL)
			return TRUE
	return FALSE

/obj/machinery/proc/cy_genome_multiplier()
	if(!cyberpunk_reorganized_corporations())
		return cyberpunk_property_edict_multiplier(src, CYBERPUNK_CORP_BENN, "benn_gene_combo", 0.75)
	return cy_crimson_station() && SScyberpunk_corporations.cyberpunk_corporation_has_edict(CYBERPUNK_CORP_MEDICAL, "crimson_genome") ? 0.75 : 1

/obj/machinery/computer/dna_console/proc/cy_crimson_hints()
	if(!cy_crimson_station())
		return 0
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	return company?.cy_crimson_jokers || 0

/obj/machinery/computer/dna_console/proc/cy_use_crimson_hint()
	if(!cy_crimson_hints())
		return FALSE
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	company.cy_crimson_jokers--
	return TRUE

/obj/machinery/vending
	var/cy_crimson_maintenance_at = 0
	var/cy_crimson_expanded = FALSE
	var/cy_crimson_farm_owner
	var/datum/weakref/cy_crimson_fridge
	var/list/cy_slime_chambers
	var/cy_slime_feed = 0

/obj/machinery/vending/proc/cy_crimson_process(datum/cyberpunk_corporation/company)
	if(!is_operational || world.time < cy_crimson_maintenance_at || company?.id != CYBERPUNK_CORP_MEDICAL)
		return
	cy_crimson_maintenance_at = world.time + 30 SECONDS
	if(!cy_crimson_expanded && company.has_edict("crimson_stock"))
		cy_crimson_expand_stock()
	if(cy_crimson_fridge && company.has_edict("crimson_farm"))
		cy_crimson_garden()

/obj/machinery/vending/proc/cy_crimson_expand_stock()
	cy_crimson_expanded = TRUE
	var/list/medicines = list(/obj/item/reagent_containers/hypospray/medipen/atropine, /obj/item/reagent_containers/applicator/pill/epinephrine/benn, /obj/item/reagent_containers/applicator/pill/salbutamol/benn)
	for(var/obj/item/product_type as anything in medicines)
		var/known = FALSE
		for(var/datum/data/vending_product/product as anything in product_records)
			if(product.product_path == product_type)
				known = TRUE
				break
		if(known)
			continue
		var/datum/data/vending_product/record = new
		record.product_path = product_type
		record.name = initial(product_type.name)
		record.cyberpunk_base_amount = 3
		record.max_amount = 3
		record.amount = 0
		record.age_restricted = initial(product_type.age_restricted)
		record.cyberpunk_sale_source = cyberpunk_sale_source
		record.cyberpunk_sale_entry = get_cyberpunk_sale_entry_for_type(product_type, cyberpunk_sale_source)
		record.price = record.cyberpunk_sale_entry?.get_price(default_price, extra_price) || default_price
		product_records += record
		LAZYSET(cyberpunk_supply_targets, record, get_cyberpunk_supply_capacity(record))
	update_static_data_for_all_viewers()

/obj/machinery/vending/proc/cy_crimson_link_fridge(mob/living/user, datum/cyberpunk_corporation/company)
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(cyberpunk_business_id) || cyberpunk_service_business(src)
	if(!business?.is_owner(user) || !business.contains_atom(src))
		to_chat(user, span_warning("Подключить автоферму может владелец предприятия на своей территории."))
		return FALSE
	var/list/choices = list("Отключить")
	for(var/obj/machinery/smartfridge/fridge in range(2, src))
		if(business.contains_atom(fridge))
			choices += fridge
	var/obj/machinery/smartfridge/chosen = tgui_input_list(user, "Лотки и холодильник в радиусе двух клеток. Вода — 1 кр., удобрение — 2 кр. за пополнение со счёта предприятия.", "Автоферма", choices)
	if(!chosen || !cy_crimson_ready(user, company, "crimson_farm") || !business.is_owner(user))
		return FALSE
	if(chosen == "Отключить")
		cy_crimson_fridge = null
		return TRUE
	if(QDELETED(chosen) || !business.contains_atom(chosen) || !(chosen in range(2, src)))
		return FALSE
	cy_crimson_farm_owner = business.owner_character_key
	cy_crimson_fridge = WEAKREF(chosen)
	return TRUE

/obj/machinery/vending/proc/cy_crimson_garden()
	var/obj/machinery/smartfridge/fridge = cy_crimson_fridge?.resolve()
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(cyberpunk_business_id) || cyberpunk_service_business(src)
	if(!fridge || !business || business.owner_character_key != cy_crimson_farm_owner || !business.contains_atom(src) || !business.contains_atom(fridge) || !(fridge in range(2, src)))
		cy_crimson_fridge = null
		return
	for(var/obj/machinery/hydroponics/tray in range(2, src))
		if(!tray.myseed || tray.plant_status == HYDROTRAY_PLANT_DEAD || !business.contains_atom(tray))
			continue
		if(tray.waterlevel <= tray.maxwater * 0.25 && business.charge(1, "Автоферма · вода", FALSE))
			tray.adjust_waterlevel(tray.maxwater)
		if(tray.reagents && tray.reagents.total_volume < 2 && business.charge(2, "Автоферма · удобрения", FALSE))
			tray.reagents.add_reagent(/datum/reagent/plantnutriment/eznutriment, 5)
		if(tray.plant_status != HYDROTRAY_PLANT_HARVESTABLE || !fridge.is_operational || length(fridge.contents) >= fridge.max_n_of_items)
			continue
		if(!ispath(tray.myseed.product, /obj/item/food/grown) || istype(tray.myseed, /obj/item/seeds/replicapod))
			continue
		var/list/crop = tray.myseed.harvest(null)
		for(var/obj/item/fruit in crop)
			if(!QDELETED(fruit) && length(fridge.contents) < fridge.max_n_of_items && fridge.accept_check(fruit))
				fridge.load(fruit)
		fridge.update_appearance()
		SStgui.update_uis(fridge)

/obj/machinery/vending/proc/cy_crimson_sample(mob/living/user, datum/cyberpunk_corporation/company)
	var/obj/item/food/grown/fruit = user.get_active_held_item()
	var/mob/living/animal = user.pulling
	if(!istype(fruit))
		fruit = null
	if(!fruit && (!istype(animal) || !isanimal_or_basicmob(animal) || animal.mind || animal.client || animal.stat == DEAD || !(animal.mob_biotypes & (MOB_ORGANIC|MOB_BEAST)) || !Adjacent(animal)))
		to_chat(user, span_warning("Держите плод в руке или подведите живое животное без игрока к автомату."))
		return FALSE
	var/amount = company.is_subscribed(user) ? 100 : 50
	if(fruit)
		amount *= 0.2
	var/atom/sample = fruit || animal
	if(tgui_alert(user, "Образец [sample] будет израсходован. Вознаграждение [amount] кр.", "Генный разбор", list("Сдать", "Отмена")) != "Сдать")
		return FALSE
	var/datum/bank_account/account = user.get_bank_account()
	if(!account || !cy_crimson_ready(user, company, "crimson_genebank") || QDELETED(sample))
		return FALSE
	if(fruit)
		if(user.get_active_held_item() != fruit || !user.transferItemToLoc(fruit, src))
			return FALSE
		company.cy_crimson_jokers = 3
	else
		if(user.pulling != animal || !Adjacent(animal) || animal.mind || animal.client || animal.stat == DEAD || (locate(/mob) in animal) || (locate(/obj/item) in animal))
			return FALSE
		company.cy_crimson_jokers = min(3, company.cy_crimson_jokers + 1)
	qdel(sample)
	account.adjust_money(amount, "Кримсон Тим · генный разбор")
	to_chat(user, span_notice("Сиквенсоры Кримсон Тим · подсказок [company.cy_crimson_jokers]/3."))
	return TRUE

/obj/machinery/vending/proc/cy_crimson_chamber(mob/living/user, datum/cyberpunk_corporation/company)
	var/limit = company.is_subscribed(user) ? 2 : 1
	var/list/options = list("Поместить слайма", "Загрузить мясо")
	for(var/mob/living/basic/slime/occupant as anything in cy_slime_chambers)
		options += occupant
	var/choice = tgui_input_list(user, "Камеры [length(cy_slime_chambers)]/[limit]. Корм [cy_slime_feed]/10. Минута и одна порция мяса на экстракт каждого слайма. Выберите слайма, чтобы выпустить.", "Слизетомник", options)
	if(!choice || !cy_crimson_ready(user, company, "crimson_slimes"))
		return FALSE
	if(choice == "Загрузить мясо")
		var/obj/item/food/meat/slab/feed = user.get_active_held_item()
		if(!istype(feed) || cy_slime_feed >= 10 || !user.transferItemToLoc(feed, src))
			to_chat(user, span_warning("Нужен кусок мяса и свободное место в кормушке."))
			return FALSE
		qdel(feed)
		cy_slime_feed++
		return TRUE
	if(choice == "Поместить слайма")
		var/mob/living/basic/slime/animal = user.pulling
		if(!istype(animal) || animal.stat == DEAD || animal.mind || animal.client || !Adjacent(animal) || length(cy_slime_chambers) >= limit)
			to_chat(user, span_warning("Подведите живого слайма без игрока к свободной камере."))
			return FALSE
		user.stop_pulling()
		if(!animal.forceMove(src))
			return FALSE
		if(!length(cy_slime_chambers))
			RegisterSignal(src, COMSIG_QDELETING, PROC_REF(cy_crimson_release_all))
			addtimer(CALLBACK(src, PROC_REF(cy_crimson_extract)), 1 MINUTES, TIMER_UNIQUE)
		LAZYADD(cy_slime_chambers, animal)
		ADD_TRAIT(animal, TRAIT_STASIS, REF(src))
		return TRUE
	var/mob/living/basic/slime/selected = choice
	if(!istype(selected) || !(selected in cy_slime_chambers))
		return FALSE
	cy_crimson_release(selected)
	return TRUE

/obj/machinery/vending/proc/cy_crimson_release(mob/living/basic/slime/animal)
	cy_slime_chambers -= animal
	if(!length(cy_slime_chambers))
		UnregisterSignal(src, COMSIG_QDELETING)
	if(!QDELETED(animal))
		REMOVE_TRAIT(animal, TRAIT_STASIS, REF(src))
		if(animal.loc == src)
			animal.forceMove(drop_location())

/obj/machinery/vending/proc/cy_crimson_release_all()
	SIGNAL_HANDLER
	for(var/mob/living/basic/slime/animal as anything in cy_slime_chambers.Copy())
		cy_crimson_release(animal)

/obj/machinery/vending/proc/cy_crimson_extract()
	if(!length(cy_slime_chambers))
		return
	var/datum/cyberpunk_corporation/company = get_cyberpunk_vendor_service_corporation()
	for(var/mob/living/basic/slime/animal as anything in cy_slime_chambers.Copy())
		if(company?.id != CYBERPUNK_CORP_MEDICAL || !company.has_edict("crimson_slimes") || !is_operational || QDELETED(animal) || animal.loc != src || animal.stat == DEAD || animal.client)
			cy_crimson_release(animal)
			continue
		if(cy_slime_feed > 0 && animal.slime_type?.core_type)
			cy_slime_feed--
			animal.adjust_nutrition(25)
			new animal.slime_type.core_type(drop_location())
	if(length(cy_slime_chambers))
		addtimer(CALLBACK(src, PROC_REF(cy_crimson_extract)), 1 MINUTES, TIMER_UNIQUE)

/// The swarm stays with this body. Templates carry only appearance, never gear, genes or account data.
/mob/living/carbon/human
	var/list/cy_morph_slots

/mob/living/carbon/human/proc/cy_capture_form()
	return list(
		"species" = dna.species.type,
		"identity" = dna.unique_identity,
		"physique" = physique,
		"shape" = body_shape,
		"width" = preference_sprite_width,
		"height" = preference_sprite_height,
	)

/mob/living/carbon/human/proc/cy_restore_form(list/form)
	if(!form || form["species"] != dna?.species?.type)
		return FALSE
	dna.unique_identity = form["identity"]
	updateappearance(icon_update = FALSE)
	physique = form["physique"]
	body_shape = form["shape"]
	preference_sprite_width = form["width"]
	preference_sprite_height = form["height"]
	apply_preference_sprite_scale()
	update_body(is_creating = TRUE)
	update_hair()
	update_clothing(ITEM_SLOT_ICLOTHING)
	return TRUE

/datum/cyberpunk_corporation/proc/cy_morph_enroll(mob/living/carbon/human/person, obj/structure/cy_project_core/site)
	if(id != CYBERPUNK_CORP_MEDICAL || !ishuman(person) || !person.dna || !cy_project_client(person) || !site || cy_project_site?.resolve() != site || !person.Adjacent(site))
		return FALSE
	if(person.cy_morph_slots)
		return cy_morph_service(person)
	if(tgui_alert(person, "Ввести нанитов? Исходный облик сохранится в памяти роя этого тела.", "Биоморфизм", list("Ввести", "Отмена")) != "Ввести")
		return FALSE
	if(QDELETED(site) || !cy_project_client(person) || !person.Adjacent(site) || !do_after(person, 5 SECONDS, target = site))
		return FALSE
	if(QDELETED(site) || !cy_project_client(person) || !person.Adjacent(site) || cy_project_site?.resolve() != site || !person.dna || person.cy_morph_slots)
		return FALSE
	person.cy_morph_slots = list("original" = person.cy_capture_form())
	to_chat(person, span_notice("Наниты активны. Используйте приложение «Нанитное управление» или услуги Кримсон Тим."))
	return TRUE

/datum/cyberpunk_corporation/proc/cy_morph_ready(mob/living/carbon/human/person)
	return id == CYBERPUNK_CORP_MEDICAL && ishuman(person) && cy_project_client(person) && person.cy_morph_slots && person.dna && !person.transformation_timer && !HAS_TRAIT(person, TRAIT_NO_TRANSFORM)

/datum/cyberpunk_corporation/proc/cy_morph_service(mob/living/carbon/human/person, action_id)
	if(!cy_morph_ready(person))
		if(ishuman(person))
			to_chat(person, span_warning("Для изменения облика нужны подписка и инъекция у ядра «Биоморфизм»."))
		return FALSE
	var/static/list/commands = list(
		"Телосложение" = "shape", "Тип тела" = "physique", "Рост" = "height", "Ширина" = "width",
		"Оттенок кожи" = "skin", "Цвет глаз" = "eyes", "Причёска" = "hair", "Цвет волос" = "color",
		"Сохранить облик 1" = "save1", "Принять облик 1" = "use1", "Сохранить облик 2" = "save2", "Принять облик 2" = "use2",
		"Вернуть изначальный облик" = "original",
	)
	if(!action_id)
		action_id = commands[tgui_input_list(person, "Выберите изменение", "Нанитное управление", commands)]
	if(!istext(action_id) || !cy_morph_ready(person))
		return FALSE
	var/list/options
	var/setting_type
	var/value
	switch(action_id)
		if("save1", "save2")
			person.cy_morph_slots[action_id == "save1" ? "use1" : "use2"] = person.cy_capture_form()
			person.balloon_alert(person, "облик сохранён")
			return TRUE
		if("use1", "use2", "original")
			if(!person.cy_restore_form(person.cy_morph_slots[action_id]))
				person.balloon_alert(person, "нет подходящего облика")
				return FALSE
			return TRUE
		if("physique")
			options = list("Мужской" = MALE, "Женский" = FEMALE)
		if("shape")
			options = list("Среднее" = "average", "Худое" = "lean", "Плотное" = "stocky", "Мягкое" = "soft", "Угловатое" = "angular")
		if("skin")
			if(!HAS_TRAIT(person, TRAIT_USES_SKINTONES))
				return FALSE
			options = GLOB.skin_tones.Copy()
		if("hair")
			if(HAS_TRAIT(person, TRAIT_BALD))
				return FALSE
			options = assoc_to_keys(SSaccessories.hairstyles_list)
		if("color", "eyes")
			value = tgui_color_picker(person, "Выберите цвет", "Нанитное управление", sanitize_hexcolor(action_id == "eyes" ? person.eye_color_left : person.hair_color))
		if("width", "height")
			setting_type = action_id == "width" ? /datum/preference/numeric/sprite_width : /datum/preference/numeric/sprite_height
			var/datum/preference/numeric/setting = GLOB.preference_entries[setting_type]
			var/size = action_id == "width" ? person.preference_sprite_width : person.preference_sprite_height
			value = tgui_input_number(person, "Размер в процентах", "Нанитное управление", round(size * 100), round(setting.maximum * 100), round(setting.minimum * 100))
		else
			return FALSE
	if(options)
		var/selection = tgui_input_list(person, "Выберите вариант", "Нанитное управление", options)
		if(!(selection in options))
			return FALSE
		value = (action_id in list("skin", "hair")) ? selection : options[selection]
	if(isnull(value) || !cy_morph_ready(person))
		return FALSE
	switch(action_id)
		if("physique")
			person.physique = value
			person.update_clothing(ITEM_SLOT_ICLOTHING)
		if("shape")
			person.body_shape = value
		if("skin")
			if(!HAS_TRAIT(person, TRAIT_USES_SKINTONES))
				return FALSE
			person.skin_tone = value
			person.dna.update_ui_block(/datum/dna_block/identity/skin_tone)
		if("hair")
			if(HAS_TRAIT(person, TRAIT_BALD))
				return FALSE
			person.set_hairstyle(value, update = FALSE)
			person.dna.update_ui_block(/datum/dna_block/identity/hair_style)
		if("color", "eyes")
			if(!istext(value) || !findtext(value, GLOB.is_color))
				return FALSE
			if(action_id == "eyes")
				person.set_eye_color(sanitize_hexcolor(value))
				person.dna.update_ui_block(/datum/dna_block/identity/eye_colors)
			else
				if(HAS_TRAIT(person, TRAIT_BALD))
					return FALSE
				person.set_haircolor(sanitize_hexcolor(value), update = FALSE)
				person.dna.update_ui_block(/datum/dna_block/identity/hair_color)
		if("width", "height")
			var/datum/preference/numeric/setting = GLOB.preference_entries[setting_type]
			if(!isnum(value))
				return FALSE
			setting.apply_to_human(person, clamp(round(value / 100, setting.step), setting.minimum, setting.maximum))
			return TRUE
	person.update_body(is_creating = TRUE)
	person.update_hair()
	return TRUE

/datum/computer_file/program/cy_nanites
	filename = "cy_nanites"
	filedesc = "Нанитное управление"
	downloader_category = PROGRAM_CATEGORY_SCIENCE
	extended_desc = "Управление обликом подписчика Кримсон Тим после введения нанитов у установки «Биоморфизм»."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	program_icon = "dna"
	size = 2
	tgui_id = "NtosCorporations"

/datum/computer_file/program/cy_nanites/ui_data(mob/user)
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	var/mob/living/carbon/human/person = user
	var/list/data = list("programSection" = "nanites", "corporations" = list())
	if(!company?.cy_morph_ready(person))
		return data
	data["nanites"] = list(
		"name" = person.real_name,
		"hair" = person.hairstyle,
		"height" = round(person.preference_sprite_height * 100),
		"width" = round(person.preference_sprite_width * 100),
		"first" = !!person.cy_morph_slots["use1"],
		"second" = !!person.cy_morph_slots["use2"],
	)
	return data

/datum/computer_file/program/cy_nanites/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action != "morph" || !istext(params["command"]))
		return
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	return company?.cy_morph_service(ui.user, params["command"])
