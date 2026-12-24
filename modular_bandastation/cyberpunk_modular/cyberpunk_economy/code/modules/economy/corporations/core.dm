//CYBERPUNK CORPORATIONS - corporation datum and core economy/research logic.
#define CYBERPUNK_EDICT_EXTRA_STEP 10000
/datum/cyberpunk_corporation
	var/id = ""
	var/name = "Corporation"
	var/group = ""
	var/direction = ""
	var/combat_doctrine = ""
	var/hidden = FALSE
	var/reorganized = FALSE
	var/is_conglomerate = FALSE
	var/edict_slot_count = 1
	var/account_id
	var/level = 1
	/// Shares still available from the exchange this round.
	var/shares_available = 300
	var/experience = 0
	var/research_points = 0
	var/last_technology_acquired_at = 0
	var/influence = 0
	var/tax_debt = 0
	var/tax_paid = 0
	var/service_auto_enabled = TRUE
	var/last_payroll_at = 0
	var/agent_pool = 2
	var/agents_available = 2
	var/agent_recovery_time = 5 MINUTES
	var/list/employees = list()
	var/list/offer_deadlines = list()
	var/list/former_employees = list()
	var/list/former_employee_accounts = list()
	var/list/access_level_votes = list()
	var/list/contract_passes = list()
	var/payroll_enabled = TRUE
	var/supply_enabled = FALSE
	var/supply_auto_enabled = FALSE
	var/supply_check_at = 0
	var/list/supply_candidates
	var/list/subsidiaries = list()
	var/list/research_data = list()
	var/list/unlocked_technologies = list()
	/// One round-local R&D network for all of this corporation's servers and equipment.
	var/datum/techweb/cyberpunk_corporate/research_web
	var/list/active_edicts = list()
	var/list/subscribers = list()
	var/list/vendor_sales = list()
	var/list/vendor_registry = list()
	var/list/profit_records = list()
	var/list/stolen_technology_progress = list()
	var/list/stolen_technologies = list()
	var/list/technology_discount_points = list()
	var/list/edicts = list()
	var/edict_max_tier = 5
	var/edict_subscription_description
	var/edict_subscription_price
	var/list/cashback_categories = list("retail" = TRUE, "services" = TRUE)
	var/list/history = list()
	var/next_external_import_id = 0
	var/list/datum/cyberpunk_external_import_order/external_import_orders
	var/list/datum/cyberpunk_external_import_order/external_import_history

/datum/cyberpunk_corporation/New(corporation_id)
	. = ..()
	id = corporation_id
	setup_profile()
	if(cyberpunk_reorganized_corporations() && id != CYBERPUNK_CORP_GOVERNMENT)
		setup_reorganized_profile()
	add_history("corporation initialized")

/datum/cyberpunk_corporation/proc/setup_profile()
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			name = "Benn Conglomerate"
			group = "Asian medical and genetic group"
			direction = "Medicine, genetics, chemistry, stealth, precision, speed."
			combat_doctrine = "Hidden and precise strikes, blade damage, poison, acceleration, stealth."
			subsidiaries = list(
				new /datum/cyberpunk_corporate_subsidiary(id, "sun_yon", "Sun Yon Corporation", "Sun Yon", "Precision systems and ranged weapon modules.", "precision"),
				new /datum/cyberpunk_corporate_subsidiary(id, "ishikawa", "Ishikawa Industries", "Ishikawa", "Stealth systems and covert equipment.", "stealth"),
				new /datum/cyberpunk_corporate_subsidiary(id, "ho_shi", "Ho Shi Technologies", "Ho Shi", "Speed, reflex and acceleration modules.", "speed"),
			)
			edicts = cyberpunk_benn_edicts()
		if(CYBERPUNK_CORP_RYAZNOV)
			name = "Ryaznov Union"
			group = "European infrastructure and industry group"
			direction = "Construction, repair, robotics, energy, heavy machinery, industrial production."
			combat_doctrine = "Open force, reliability, armor, area damage, impact and thermal weapons."
			subsidiaries = list(
				new /datum/cyberpunk_corporate_subsidiary(id, "kowalski", "Kowalski & Co", "Kowalski", "Industrial tooling and heavy classic weapons.", "engineering"),
				new /datum/cyberpunk_corporate_subsidiary(id, "tyazhmarsh", "Tyazhmarsh Production", "Tyazhmarsh", "Armor, heavy machinery and reinforced frames.", "defense"),
				new /datum/cyberpunk_corporate_subsidiary(id, "tesla_science", "Tesla Science", "Tesla Science", "Energy, power and shield modules.", "power"),
			)
			edicts = cyberpunk_ryaznov_edicts()
		if(CYBERPUNK_CORP_STARLIGHT)
			name = "Starlight Combine"
			group = "North American logistics and mass production group"
			direction = "Goods, transport, delivery, contracts, vending, teleport nodes, social influence."
			combat_doctrine = "Control, mass pressure, speed, buffs, debuffs, teleportation, positional manipulation."
			subsidiaries = list(
				new /datum/cyberpunk_corporate_subsidiary(id, "blackrock_investigate", "Blackrock Investigate", "Blackrock", "Data collection, investigation and suppression modules.", "intel"),
				new /datum/cyberpunk_corporate_subsidiary(id, "trans_travel", "Trans Travel", "Trans Travel", "Routing, movement and delivery systems.", "route"),
				new /datum/cyberpunk_corporate_subsidiary(id, "samanthas_keir", "Samantha's Keir", "Samantha's Keir", "Social influence, advertising and market pressure.", "social"),
			)
			edicts = cyberpunk_starlight_edicts()
		if(CYBERPUNK_CORP_GOVERNMENT)
			name = "City Government"
			group = "Hidden council corporation"
			direction = "Taxes, city stability, laws, emergency modes, police support."
			combat_doctrine = "Police operations, cameras, emergency armories, council voting keys."
			hidden = TRUE
			agent_pool = 0
			agents_available = 0
			subsidiaries = list(
				new /datum/cyberpunk_corporate_subsidiary(id, "gov_council", "Council", "City Council", "Votes, laws, emergency decrees.", "civic", 1, 1, 1),
				new /datum/cyberpunk_corporate_subsidiary(id, "gov_police", "Police", "City Police", "Public order and emergency enforcement.", "security", 1, 1, 1),
				new /datum/cyberpunk_corporate_subsidiary(id, "gov_treasury", "City Treasury", "City Treasury", "Taxes, debt, registered finance.", "finance", 1, 1, 1),
			)
			edicts = list()

/datum/cyberpunk_corporation/proc/setup_reorganized_profile()
	reorganized = TRUE
	is_conglomerate = id == CYBERPUNK_CORP_BENN
	level = 0
	edict_max_tier = is_conglomerate ? 4 : 3
	edict_slot_count = 4
	subsidiaries = list()
	var/list/family = cyberpunk_manufacturer_family(id)
	for(var/brand in family)
		if(brand == id)
			continue
		var/list/info = cyberpunk_manufacturer_info(brand)
		subsidiaries += new /datum/cyberpunk_corporate_subsidiary(id, brand, family[brand], brand, info["specialization"])
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			name = "Бэнь"
			group = "Финансовый конгломерат"
			direction = "Финансы, сеть, нейрофизиология и корпоративная безопасность."
			edict_subscription_description = "Скидка на кредит и кэшбэк 5% по категориям, которые включил представитель Бэнь."
			edicts = cy_benn_directives()
		if(CYBERPUNK_CORP_RYAZNOV)
			name = "Рязнов"
			group = "Военно-промышленное объединение"
			direction = "Вооружение, робототехника, электроснабжение и охрана."
			edict_subscription_description = "Ремонт вещей в автоматах Рязнова со скидкой 50%. Предприятиям доступен ремонт оборудования дронами."
			edicts = cy_ryaznov_directives()
		if(CYBERPUNK_CORP_STARLIGHT)
			name = "Старлайт"
			group = "Логистический сектор"
			direction = "Машиностроение, логистика, материаловедение и прикладная физика."
			edict_subscription_description = "Склад и глобальный рынок доставляют за 1 минуту вместо 3. Через автомат можно вызвать такси или заказать свою машину и вещи из гардероба."
			edicts = cy_starlight_directives()
		if(CYBERPUNK_CORP_MEDICAL)
			name = "Кримсон Тим"
			group = "Медицинский сектор"
			direction = "Медицина, генетика, фармацевтика и биотехнологии."
			edict_subscription_description = "При смерти бригаде даётся минута на ответ и 5 минут на доставку. За доставку посторонними возвращается пятикратная цена, за каждую минуту просрочки до оживления — ещё одна."
			edicts = cy_crimson_directives()

/// Legacy equipment hooks do not grant passive percentage bonuses on the new trees.
/datum/cyberpunk_corporation/proc/get_minor_edict_bonus(bonus)
	return 0

/datum/cyberpunk_corporation/proc/is_small_corporation()
	return reorganized && !is_conglomerate

/datum/cyberpunk_corporation/proc/can_represent(mob/living/user)
	return has_technical_policy_access(user, "head")

/datum/cyberpunk_corporation/proc/is_subscription_edict(edict_id)
	if(id == CYBERPUNK_CORP_GOVERNMENT)
		return FALSE
	if(edict_id == "corporate_subscription")
		return TRUE
	if(edict_id == "benn_med_insurance")
		return id == CYBERPUNK_CORP_MEDICAL
	if(edict_id == "ryaznov_tech_contract")
		return id == CYBERPUNK_CORP_RYAZNOV
	if(edict_id == "starlight_trade_subscription")
		return id == CYBERPUNK_CORP_STARLIGHT
	return FALSE

/datum/cyberpunk_corporation/proc/ensure_account()
	RETURN_TYPE(/datum/bank_account)
	if(account_id && SSeconomy.get_bank_accounts()["[account_id]"])
		return SSeconomy.get_bank_accounts()["[account_id]"]
	var/datum/bank_account/account = new /datum/bank_account/cyberpunk_corporation("[name] corporate account")
	account.adjust_money(CYBERPUNK_CORP_STARTING_BUDGET, "Corporate starting budget")
	account_id = account.account_id
	return account

/datum/cyberpunk_corporation/proc/get_account()
	RETURN_TYPE(/datum/bank_account)
	return SSeconomy.get_bank_accounts()["[account_id]"]

/datum/cyberpunk_corporation/proc/add_history(message)
	LAZYADD(history, "[round_timestamp()] - [message]")

/// Technical access is a live grant on the personnel record. Nothing is written to exportable memory.
/datum/cyberpunk_corporation/proc/get_employee_key(mob/living/employee)
	return employee?.mind ? REF(employee.mind) : null

/datum/cyberpunk_corporation/proc/get_employee(mob/living/employee)
	var/employee_key = get_employee_key(employee)
	return employee_key ? employees[employee_key] : null

/datum/cyberpunk_corporation/proc/has_employee_access(mob/living/employee, clearance)
	var/list/record = get_employee(employee)
	return !!(record && (record["clearance"] & clearance))

/datum/cyberpunk_corporation/proc/has_contract_visit(mob/living/visitor)
	var/visitor_key = get_employee_key(visitor)
	var/list/passes = visitor_key ? contract_passes[visitor_key] : null
	for(var/contract_id in passes)
		if(passes[contract_id] > world.time)
			return TRUE
	return FALSE

/datum/cyberpunk_corporation/proc/update_contract_visit(visitor_key, contract_id, expires_at)
	var/list/passes = contract_passes[visitor_key]
	if(!passes)
		passes = list()
		contract_passes[visitor_key] = passes
	passes[contract_id] = expires_at
	addtimer(CALLBACK(src, PROC_REF(expire_contract_visit), visitor_key, contract_id, expires_at), max(1, expires_at - world.time))

/datum/cyberpunk_corporation/proc/expire_contract_visit(visitor_key, contract_id, expires_at)
	var/list/passes = contract_passes[visitor_key]
	if(passes?[contract_id] != expires_at)
		return
	passes -= contract_id
	if(!length(passes))
		contract_passes -= visitor_key

/datum/cyberpunk_corporation/proc/has_technical_policy_access(mob/living/employee, policy)
	var/list/record = get_employee(employee)
	if(!record)
		return FALSE
	switch(policy)
		if("head")
			return record["class"] == "representative" && (record["clearance"] & CYBERPUNK_CORP_MANAGEMENT)
		if("management")
			return !!(record["clearance"] & CYBERPUNK_CORP_MANAGEMENT)
		if("agent")
			return record["class"] in list("agent", "representative")
		if("specialist", "technical")
			return !!(record["clearance"] & CYBERPUNK_CORP_TECHNICAL)
		if("basic", "visit")
			return !!(record["clearance"] & CYBERPUNK_CORP_VISIT)
		if("guest")
			return !!(record["clearance"] & CYBERPUNK_CORP_GUEST)
	return FALSE

/datum/cyberpunk_corporation/proc/personnel_clearance(mob/living/manager)
	var/list/record = get_employee(manager)
	if(record?["class"] == "representative" && (record["clearance"] & CYBERPUNK_CORP_MANAGEMENT))
		return CYBERPUNK_CORP_ALL_ACCESS
	if(record?["class"] == "agent" && (record["clearance"] & CYBERPUNK_CORP_TECHNICAL))
		return record["clearance"] & (CYBERPUNK_CORP_VISIT | CYBERPUNK_CORP_GUEST)
	return 0

/datum/cyberpunk_corporation/proc/near_personnel_terminal(mob/living/candidate, atom/origin)
	var/turf/terminal_turf = get_turf(origin)
	var/turf/person_turf = get_turf(candidate)
	return terminal_turf && person_turf && terminal_turf.z == person_turf.z && get_dist(terminal_turf, person_turf) <= 20

/datum/cyberpunk_corporation/proc/get_hire_candidates(mob/living/manager, atom/origin)
	var/list/candidates = list()
	if(!personnel_clearance(manager) || !origin)
		return candidates
	for(var/mob/living/person as anything in GLOB.player_list)
		if(!person.client || person.stat != CONSCIOUS || !person.mind || get_employee(person) || offer_deadlines[get_employee_key(person)] > world.time || !near_personnel_terminal(person, origin))
			continue
		if(!person.get_bank_account())
			continue
		var/turf/location = get_turf(person)
		var/datum/job/job = person.mind.assigned_role
		candidates += list(list(
			"id" = REF(person),
			"label" = person.real_name,
			"detail" = "[job?.title || "Горожанин"] · [get_area_name(location)]",
		))
	return candidates

/datum/cyberpunk_corporation/proc/hire_employee(mob/living/manager, atom/origin, candidate_ref, wage)
	if(!istext(candidate_ref))
		return FALSE
	var/mob/living/person = locate(candidate_ref) in GLOB.player_list
	if(!istype(person) || !person.client)
		return FALSE
	return offer_employment(manager, origin, person, wage)

/datum/cyberpunk_corporation/proc/valid_employee_wage(wage)
	return isnum(wage) && wage >= 0 && wage <= CYBERPUNK_CORP_MAX_WAGE && round(wage) == wage

/datum/cyberpunk_corporation/proc/set_employee_wage(mob/living/manager, atom/origin, employee_key, wage)
	if(id == CYBERPUNK_CORP_GOVERNMENT || !can_represent(manager) || manager.stat != CONSCIOUS || !near_personnel_terminal(manager, origin))
		return FALSE
	if(!istext(employee_key) || employee_key == get_employee_key(manager) || !valid_employee_wage(wage))
		return FALSE
	var/list/employee = employees[employee_key]
	if(!employee || employee["class"] == "representative" || employee["wage"] == wage)
		return FALSE
	var/old_wage = employee["wage"]
	employee["wage"] = wage
	add_history("[manager.real_name] меняет оклад [employee["name"]] с [old_wage] до [wage] кр.")
	to_chat(manager, span_notice("Новый оклад [employee["name"]] — [wage] кр. за [CYBERPUNK_CORP_PAYROLL_INTERVAL / (1 MINUTES)] мин."))
	var/datum/bank_account/recipient = find_employee_account(employee_key)
	recipient?.bank_card_talk("«[name]» меняет твой оклад с [old_wage] до [wage] кр. со следующей выплаты.")
	return TRUE

/datum/cyberpunk_corporation/proc/can_offer_employment(mob/living/manager, atom/origin, mob/living/person, wage)
	if(id == CYBERPUNK_CORP_GOVERNMENT || QDELETED(manager) || QDELETED(person) || QDELETED(origin))
		return FALSE
	if(manager.stat != CONSCIOUS || person.stat != CONSCIOUS || manager == person || !person.mind || !near_personnel_terminal(manager, origin))
		return FALSE
	if(!personnel_clearance(manager) || !valid_employee_wage(wage) || (!can_represent(manager) && wage != PAYCHECK_LOWER))
		return FALSE
	return !get_employee(person) && near_personnel_terminal(person, origin) && person.get_bank_account()

/mob/living/proc/confirm_corporate_hire(prompt)
	return tgui_alert(src, prompt, "Предложение работы", list("Отклонить", "Принять"), timeout = CYBERPUNK_CORP_OFFER_TIMEOUT, autofocus = FALSE) == "Принять"

/// An invitation gives no access or pay until the candidate accepts.
/datum/cyberpunk_corporation/proc/offer_employment(mob/living/manager, atom/origin, mob/living/person, wage)
	if(!can_offer_employment(manager, origin, person, wage))
		return FALSE
	var/key = get_employee_key(person)
	if(offer_deadlines[key] > world.time)
		to_chat(manager, span_warning("У этого кандидата уже есть предложение. Дождись ответа."))
		return TRUE
	var/manager_key = get_employee_key(manager)
	var/datum/bank_account/recipient = person.get_bank_account()
	var/client/recipient_client = person.client
	var/client/manager_client = manager.client
	var/terms = wage ? "Оклад — [wage] кр. каждые [CYBERPUNK_CORP_PAYROLL_INTERVAL / (1 MINUTES)] мин." : "Работа без корпоративного оклада."
	if(!payroll_enabled && wage)
		terms += " Выплаты сейчас приостановлены."
	var/deadline = world.time + CYBERPUNK_CORP_OFFER_TIMEOUT
	offer_deadlines[key] = deadline
	to_chat(manager, span_notice("Предложение отправлено. Ожидаем ответ от [person.real_name]."))
	var/accepted = person.confirm_corporate_hire("[manager.real_name] предлагает работу в «[name]».\n[terms]")
	if(offer_deadlines[key] != deadline)
		return TRUE
	offer_deadlines -= key
	if(!accepted || world.time >= deadline)
		to_chat(manager, span_warning("Предложение не принято."))
		return TRUE
	if(!can_offer_employment(manager, origin, person, wage) \
		|| person.client != recipient_client || manager.client != manager_client \
		|| get_employee_key(person) != key || get_employee_key(manager) != manager_key \
		|| person.get_bank_account() != recipient)
		to_chat(manager, span_warning("Условия изменились. Отправь предложение заново."))
		to_chat(person, span_warning("Предложение больше не действует."))
		return TRUE
	former_employees -= key
	if(!register_employee(person, "Сотрудник", wage, give_service_chip = FALSE, appointment = TRUE))
		return FALSE
	former_employee_accounts -= "[recipient.account_id]"
	add_history("[manager.real_name] принимает [person.real_name] на работу с окладом [wage] кр.")
	to_chat(person, span_notice("Тебя приняли в «[name]». [terms]"))
	to_chat(manager, span_notice("[person.real_name] принимает предложение. [terms]"))
	return TRUE

/datum/cyberpunk_corporation/proc/set_employee_access_level(mob/living/manager, atom/origin, employee_key, level)
	var/manager_key = get_employee_key(manager)
	if(!manager_key || !istext(employee_key) || employee_key == manager_key)
		return FALSE
	var/list/employee = employees[employee_key]
	if(!employee || employee["class"] == "representative")
		return FALSE

	var/static/list/levels = list(
		"none" = 0,
		"guest" = CYBERPUNK_CORP_VISIT | CYBERPUNK_CORP_GUEST,
		"agent" = CYBERPUNK_CORP_VISIT | CYBERPUNK_CORP_GUEST | CYBERPUNK_CORP_TECHNICAL,
		"management" = CYBERPUNK_CORP_ALL_ACCESS,
	)
	var/clearance = istext(level) ? levels[level] : null
	var/allowed = personnel_clearance(manager)
	if(isnull(clearance) || !allowed || clearance == employee["clearance"])
		return FALSE
	if(!(allowed & CYBERPUNK_CORP_MANAGEMENT))
		if(manager.stat != CONSCIOUS || !near_personnel_terminal(manager, origin))
			return FALSE
		var/list/votes = access_level_votes[employee_key]
		if(!votes)
			votes = list()
			access_level_votes[employee_key] = votes
		votes[manager_key] = list("level" = level, "expires" = world.time + 5 MINUTES)
		var/valid_votes = 0
		var/representative_present = FALSE
		for(var/mob/living/person as anything in GLOB.player_list)
			if(!person.client || person.stat == DEAD)
				continue
			var/list/record = get_employee(person)
			var/datum/job/job = person.mind?.assigned_role
			if(record?["class"] == "representative" || (job?.get_cyberpunk_corporation_id() == id && job.get_cyberpunk_role_class() == "representative"))
				representative_present = TRUE
				continue
			if(record?["class"] != "agent" || !(record["clearance"] & CYBERPUNK_CORP_TECHNICAL) || person.stat != CONSCIOUS)
				continue
			var/list/vote = votes[get_employee_key(person)]
			if(vote?["level"] == level && vote["expires"] > world.time && near_personnel_terminal(person, origin))
				valid_votes++
		var/required_votes = representative_present ? 3 : 2
		if(valid_votes < required_votes)
			to_chat(manager, span_notice("Подпись принята. Подписей [valid_votes] из [required_votes]."))
			return TRUE
	access_level_votes -= employee_key
	employee["clearance"] = clearance
	add_history("[manager.real_name] set [employee["name"]]'s access level to [level]")
	to_chat(manager, span_notice("Уровень допуска для [employee["name"]] обновлён."))
	return TRUE

/datum/cyberpunk_corporation/proc/pay_employee_bonus(mob/living/manager, employee_key, amount)
	if(!istext(employee_key) || !has_technical_policy_access(manager, "head") || !isnum(amount) || amount != round(amount) || amount < 1 || amount > 100000)
		return FALSE
	var/datum/bank_account/recipient = find_employee_account(employee_key)
	var/datum/bank_account/account = get_account()
	if(!recipient || !account || !recipient.transfer_money(account, amount, "Премия [name]"))
		return FALSE
	add_history("[manager.real_name] paid a bonus of [amount] to [recipient.account_holder]")
	record_profit_entry("employee bonus", -amount, -amount, 0, "expense")
	recipient.bank_card_talk("Премия от [name]. Зачислено [amount][MONEY_SYMBOL].")
	return TRUE

/datum/cyberpunk_corporation/proc/get_access_id()
	return cyberpunk_corporation_access_id(id)

/datum/cyberpunk_corporation/proc/get_basic_access_id()
	return cyberpunk_corporation_access_id(id, "basic")

/datum/cyberpunk_corporation/proc/get_head_access_id()
	return cyberpunk_corporation_access_id(id, "head")

/datum/cyberpunk_corporation/proc/can_manage(mob/user, obj/machinery/source_terminal)
	var/mob/living/living_user = user
	if(!istype(living_user))
		return FALSE
	if(id == CYBERPUNK_CORP_GOVERNMENT)
		return living_user.has_cyberpunk_crypto_access("government:all") || living_user.has_cyberpunk_crypto_access("city:council")
	return can_represent(living_user) || living_user.has_cyberpunk_crypto_exact_access("government:all")

/datum/cyberpunk_corporation/proc/can_vote_council(mob/user)
	var/mob/living/living_user = user
	if(!istype(living_user) || id != CYBERPUNK_CORP_GOVERNMENT)
		return FALSE
	if(cyberpunk_reorganized_corporations())
		return living_user.get_cyberpunk_city_emergency_vote_eligible()
	if(living_user.has_cyberpunk_crypto_access("government:all") || living_user.has_cyberpunk_crypto_access("city:council") || living_user.has_cyberpunk_crypto_access("corp:heads"))
		return TRUE
	for(var/corporation_id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT))
		if(living_user.has_cyberpunk_crypto_access(cyberpunk_corporation_access_id(corporation_id, "head")))
			return TRUE
	return FALSE

/datum/cyberpunk_corporation/proc/register_employee(mob/living/user, role = null, wage = null, give_service_chip = TRUE, appointment = FALSE)
	if(!user)
		return FALSE
	var/datum/bank_account/account = user.get_bank_account()
	var/character_key = get_employee_key(user)
	if(!character_key || former_employees[character_key])
		return FALSE
	var/datum/job/job = user.mind.assigned_role
	var/role_class = appointment ? "employee" : job?.get_cyberpunk_role_class()
	if(!appointment && job?.get_cyberpunk_corporation_id() != id)
		return FALSE
	var/list/employee = employees[character_key]
	if(!employee)
		employee = list(
			"key" = character_key,
			"name" = user.real_name || user.name,
			"role" = role || user.mind?.assigned_role?.title || "employee",
			"wage" = isnull(wage) ? 0 : max(0, round(wage)),
			"accountId" = account?.account_id,
			"lastSeen" = round_timestamp(),
			"class" = role_class,
			"clearance" = role_class == "representative" ? CYBERPUNK_CORP_ALL_ACCESS : (CYBERPUNK_CORP_VISIT | CYBERPUNK_CORP_GUEST | (appointment ? 0 : CYBERPUNK_CORP_TECHNICAL)),
		)
		employees[character_key] = employee
	else
		employee["name"] = user.real_name || user.name
		employee["role"] = role || employee["role"]
		if(!isnull(wage))
			employee["wage"] = max(0, round(wage))
		employee["accountId"] = account?.account_id || employee["accountId"]
		employee["lastSeen"] = round_timestamp()
	if(give_service_chip && id != CYBERPUNK_CORP_GOVERNMENT && !user.get_cyberpunk_service_chip(id))
		var/obj/item/implant/cyberpunk_service/chip = new
		chip.corporation_id = id
		if(!chip.implant(user, null, silent = TRUE))
			qdel(chip)
	return TRUE

/datum/cyberpunk_corporation/proc/find_employee_account(employee_key)
	var/list/employee = employees[employee_key]
	if(!employee)
		return null
	var/account_id = employee["accountId"]
	if(account_id)
		var/datum/bank_account/stored_account = SSeconomy.get_bank_accounts()["[account_id]"]
		if(stored_account)
			return stored_account
	for(var/mob/living/person as anything in GLOB.player_list)
		var/datum/bank_account/account = person.get_bank_account()
		if(get_employee_key(person) == employee_key)
			employee["accountId"] = account?.account_id
			employee["lastSeen"] = round_timestamp()
			return account
	return null

/datum/cyberpunk_corporation/proc/remove_employee(employee_key, mob/living/manager)
	if(!istext(employee_key) || employee_key == get_employee_key(manager) || !has_technical_policy_access(manager, "head"))
		return FALSE
	var/list/employee = employees[employee_key]
	if(!employee || employee["class"] == "representative")
		return FALSE
	add_history("[manager.real_name] dismissed [employee["name"]]")
	employees -= employee_key
	former_employees[employee_key] = TRUE
	if(employee["accountId"])
		former_employee_accounts["[employee["accountId"]]"] = TRUE
	access_level_votes -= employee_key
	return TRUE

/datum/cyberpunk_corporation/proc/process_payroll()
	if(id == CYBERPUNK_CORP_GOVERNMENT || !payroll_enabled)
		return FALSE
	if(world.time < last_payroll_at + CYBERPUNK_CORP_PAYROLL_INTERVAL)
		return FALSE
	last_payroll_at = world.time
	if(!length(employees))
		return FALSE
	var/datum/bank_account/corporation_account = get_account()
	if(!corporation_account)
		return FALSE
	var/paid_total = 0
	var/paid_count = 0
	for(var/employee_key in employees)
		var/list/employee = employees[employee_key]
		var/wage = max(0, round(employee["wage"] || 0))
		if(wage <= 0)
			continue
		var/datum/bank_account/employee_account = find_employee_account(employee_key)
		if(!employee_account)
			add_history("payroll skipped [employee["name"]]: no bank account")
			continue
		if(!employee_account.transfer_money(corporation_account, wage, "Corporate payroll: [name]"))
			add_history("payroll failed [employee["name"]]: insufficient corporate funds")
			continue
		employee_account.city_earner?.earn(wage)
		paid_total += wage
		paid_count++
		employee_account.bank_card_talk("На счёт поступил оклад от «[name]» — [wage][MONEY_SYMBOL].")
	if(paid_total)
		record_profit_entry("corporate payroll", -paid_total, -paid_total, 0, "expense")
		add_history("payroll paid [paid_total][MONEY_SYMBOL] to [paid_count] employee(s)")
		log_econ("[name] paid corporate payroll [paid_total][MONEY_NAME] to [paid_count] employee(s).")
	return paid_total > 0

/datum/cyberpunk_corporation/proc/get_employee_records_ui()
	var/list/records = list()
	for(var/character_key in employees)
		var/list/record = employees[character_key]
		if(islist(record))
			records += list(record.Copy())
	return records

/datum/cyberpunk_corporation/proc/update_agent_pool()
	if(id == CYBERPUNK_CORP_GOVERNMENT)
		agent_pool = 0
		agents_available = 0
		return
	var/new_pool = is_small_corporation() ? clamp(level, 1, 3) : clamp(2 + level + round(influence / 75), 2, 8)
	var/used_agents = max(0, agent_pool - agents_available)
	agent_pool = new_pool
	agents_available = clamp(new_pool - used_agents, 0, new_pool)

/datum/cyberpunk_corporation/proc/restore_agent(source = "agent returned")
	if(id == CYBERPUNK_CORP_GOVERNMENT)
		return FALSE
	update_agent_pool()
	if(agents_available >= agent_pool)
		return FALSE
	agents_available++
	add_history("[source]: agent resource restored ([agents_available]/[agent_pool])")
	SStgui.update_uis(src)
	return TRUE

/datum/cyberpunk_corporation/proc/dispatch_agent(source = "corporate operation", recovery_time = null)
	if(id == CYBERPUNK_CORP_GOVERNMENT)
		return FALSE
	update_agent_pool()
	if(agents_available <= 0)
		add_history("[source]: no free agents")
		return FALSE
	agents_available--
	add_history("[source]: agent dispatched ([agents_available]/[agent_pool])")
	addtimer(CALLBACK(src, PROC_REF(restore_agent), source), recovery_time || agent_recovery_time, TIMER_STOPPABLE)
	return TRUE

/datum/cyberpunk_corporation/proc/record_profit_entry(source, gross_amount, net_amount, tax_amount = 0, kind = "income")
	gross_amount = round(gross_amount)
	net_amount = round(net_amount)
	tax_amount = max(0, round(tax_amount))
	if(!gross_amount && !net_amount && !tax_amount)
		return FALSE
	source = trim("[source]") || "activity"
	var/record_key = "[kind]:[source]"
	var/list/record = profit_records[record_key]
	if(!record)
		record = list(
			"source" = source,
			"kind" = kind,
			"count" = 0,
			"gross" = 0,
			"net" = 0,
			"tax" = 0,
			"lastAmount" = 0,
			"lastNet" = 0,
			"lastTax" = 0,
			"lastSeen" = null,
		)
		profit_records[record_key] = record
	record["count"] = (record["count"] || 0) + 1
	record["gross"] = (record["gross"] || 0) + gross_amount
	record["net"] = (record["net"] || 0) + net_amount
	record["tax"] = (record["tax"] || 0) + tax_amount
	record["lastAmount"] = gross_amount
	record["lastNet"] = net_amount
	record["lastTax"] = tax_amount
	record["lastSeen"] = round_timestamp()
	return TRUE

/datum/cyberpunk_corporation/proc/get_profit_records_ui()
	var/list/records = list()
	for(var/record_key in profit_records)
		var/list/record = profit_records[record_key]
		if(!islist(record))
			continue
		records += list(record.Copy())
	return records

/datum/cyberpunk_corporation/proc/get_subsidiary_by_manufacturer(manufacturer)
	var/manufacturer_text = lowertext(trim("[manufacturer]"))
	if(!manufacturer_text)
		return null
	for(var/datum/cyberpunk_corporate_subsidiary/subsidiary as anything in subsidiaries)
		if(subsidiary.matches_manufacturer(manufacturer_text))
			return subsidiary
	return null

/datum/cyberpunk_corporation/proc/technology_matches_data_type(list/technology, data_type)
	if(!islist(technology) || !data_type)
		return FALSE
	if(reorganized && findtext(data_type, "исследование · ") == 1)
		return data_type == lowertext("исследование · [technology["dataType"]]")
	var/technology_id = technology["id"]
	var/technology_name = technology["name"]
	var/technology_description = technology["description"]
	var/search_text = lowertext("[technology_id] [technology_name] [technology_description]")
	switch(data_type)
		if("bio", "medical", "genetic", "chemistry", "stealth")
			return findtext(search_text, "benn") || findtext(search_text, "med") || findtext(search_text, "gene") || findtext(search_text, "chem") || findtext(search_text, "bio") || findtext(search_text, "stealth")
		if("engineering", "power", "defense", "repair", "salvage", "robotics")
			return findtext(search_text, "ryaznov") || findtext(search_text, "tool") || findtext(search_text, "fort") || findtext(search_text, "power") || findtext(search_text, "robot") || findtext(search_text, "blueprint")
		if("market", "route", "social", "delivery", "supply")
			return findtext(search_text, "starlight") || findtext(search_text, "market") || findtext(search_text, "delivery") || findtext(search_text, "vehicle") || findtext(search_text, "phase") || findtext(search_text, "route")
		if("security", "civic", "finance")
			return findtext(search_text, "gov") || findtext(search_text, "tax") || findtext(search_text, "camera") || findtext(search_text, "council") || findtext(search_text, "armory") || findtext(search_text, "directive")
	return findtext(search_text, data_type)

/datum/cyberpunk_corporation/proc/get_techweb_node_data_type(datum/techweb_node/node)
	if(!node)
		return get_primary_data_type()
	var/search_text = lowertext("[node.id] [node.display_name] [node.description]")
	if(reorganized)
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		var/datum/computer_file/program/corporate_research/program = cp13_study_by_direction(tree.directions[node.id])
		return initial(program.filedesc)
	var/list/designs = node.design_ids
	for(var/design_id in designs)
		var/datum/design/design = SSresearch.techweb_design_by_id(design_id)
		if(design)
			var/design_text = "[design.id] [design.name] [design.desc]"
			search_text += " [lowertext(design_text)]"
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			if(findtext(search_text, "gene") || findtext(search_text, "dna") || findtext(search_text, "xeno") || findtext(search_text, "slime"))
				return "genetic"
			if(findtext(search_text, "chem") || findtext(search_text, "reagent") || findtext(search_text, "toxin") || findtext(search_text, "acid"))
				return "chemistry"
			if(findtext(search_text, "implant") || findtext(search_text, "stealth"))
				return "stealth"
			return "medical"
		if(CYBERPUNK_CORP_RYAZNOV)
			if(findtext(search_text, "robot") || findtext(search_text, "cyborg") || findtext(search_text, "mech") || findtext(search_text, "drone"))
				return "robotics"
			if(findtext(search_text, "power") || findtext(search_text, "cell") || findtext(search_text, "energy") || findtext(search_text, "shield"))
				return "power"
			if(findtext(search_text, "armor") || findtext(search_text, "plating") || findtext(search_text, "wall") || findtext(search_text, "fort"))
				return "defense"
			return "engineering"
		if(CYBERPUNK_CORP_STARLIGHT)
			if(findtext(search_text, "delivery") || findtext(search_text, "cargo") || findtext(search_text, "mining") || findtext(search_text, "supply"))
				return "delivery"
			if(findtext(search_text, "vehicle") || findtext(search_text, "transport") || findtext(search_text, "teleport") || findtext(search_text, "route"))
				return "route"
			if(findtext(search_text, "social") || findtext(search_text, "service") || findtext(search_text, "mood"))
				return "social"
			return "market"
		if(CYBERPUNK_CORP_GOVERNMENT)
			if(findtext(search_text, "security") || findtext(search_text, "camera") || findtext(search_text, "armory"))
				return "security"
			if(findtext(search_text, "tax") || findtext(search_text, "finance"))
				return "finance"
			return "civic"
	return get_primary_data_type()

/datum/cyberpunk_corporation/proc/get_cyberpunk_technology_node_record(datum/techweb_node/node)
	if(!node)
		return null
	var/base_cost = get_profile_research_cost(node)
	var/current_cost = get_technology_cost(list("id" = node.id, "cost" = base_cost))
	var/list/prereq_ids = list()
	var/list/unlock_ids = list()
	var/standard = node.cyberpunk_standard
	var/shared = node.cyberpunk_open_research
	var/research_tier
	var/label = node.display_name
	var/description = node.description
	var/list/outputs
	var/direction
	if(reorganized)
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		research_tier = tree.tiers[node.id]
		outputs = tree.output_names[node.id]
		standard = research_tier == 0
		shared = !standard && !length(tree.profiles[node.id])
		if(tree.parent[node.id])
			prereq_ids += tree.parent[node.id]
		for(var/child in tree.children[node.id])
			if(tree.available_to(id, child))
				unlock_ids += child
		label = tree.titles[node.id]
		direction = tree.directions[node.id]
		description = "[direction] · [length(outputs)] черт."
	else
		for(var/prereq_id in node.prereq_ids)
			var/datum/techweb_node/prereq_node = SSresearch.techweb_node_by_id(prereq_id)
			if(can_view_technology_node(prereq_node) && (!standard || prereq_node.cyberpunk_standard))
				prereq_ids += prereq_id
		for(var/unlock_id in node.unlock_ids)
			var/datum/techweb_node/unlock_node = SSresearch.techweb_node_by_id(unlock_id)
			if(can_view_technology_node(unlock_node))
				unlock_ids += unlock_id
		research_tier = max(1, length(prereq_ids) + 1)
	var/prereqs_unlocked = TRUE
	for(var/prereq_id in prereq_ids)
		if(!has_technology(prereq_id))
			prereqs_unlocked = FALSE
			break
	var/is_unlocked = has_technology(node.id)
	var/list/record = list(
		"direction" = direction,
		"id" = node.id,
		"name" = label,
		"tier" = research_tier,
		"outputs" = outputs,
		"cost" = current_cost,
		"baseCost" = base_cost,
		"discount" = max(0, base_cost - current_cost),
		"prereq" = length(prereq_ids) ? prereq_ids[1] : null,
		"prereqIds" = prereq_ids,
		"unlockIds" = unlock_ids,
		"dataType" = get_techweb_node_data_type(node),
		"description" = description,
		"unlocked" = is_unlocked,
		"standard" = standard,
		"exportable" = is_unlocked && !standard && owns_technology(node.id),
		"openResearch" = shared,
		"canUnlock" = !is_unlocked && prereqs_unlocked && research_points >= current_cost && cp13_experiment_complete(node.id),
	)
	record += cp13_experiment_ui(node.id)
	return record

/datum/cyberpunk_corporation/proc/get_cyberpunk_technology_nodes_ui()
	var/list/technology_records = list()
	for(var/node_id in SSresearch.techweb_nodes)
		var/datum/techweb_node/node = SSresearch.techweb_node_by_id(node_id)
		if(!can_view_technology_node(node))
			continue
		var/list/node_record = get_cyberpunk_technology_node_record(node)
		if(node_record)
			technology_records += list(node_record)
	return technology_records

/datum/cyberpunk_corporation/proc/apply_technology_discounts(data_type, amount, source = "activity")
	if(!amount)
		return FALSE
	var/applied = FALSE
	for(var/node_id in SSresearch.techweb_nodes)
		var/datum/techweb_node/node = SSresearch.techweb_node_by_id(node_id)
		if(!can_view_technology_node(node))
			continue
		var/list/technology = get_cyberpunk_technology_node_record(node)
		var/technology_id = node.id
		if(technology["unlocked"] || !technology_matches_data_type(technology, data_type))
			continue
		var/max_discount = round((technology["baseCost"] || technology["cost"] || 0) * 0.35)
		if(max_discount <= 0)
			continue
		var/current_discount = technology_discount_points[technology_id] || 0
		var/add_discount = min(max_discount - current_discount, max(1, round(amount / 3)))
		if(add_discount <= 0)
			continue
		technology_discount_points[technology_id] = current_discount + add_discount
		applied = TRUE
	if(applied)
		add_history("[source]: [data_type] activity reduced matching technology costs")
	return applied

/datum/cyberpunk_corporation/proc/add_data(data_type, amount, source = "activity")
	data_type = lowertext(trim("[data_type]")) || "general"
	amount = max(0, round(amount))
	if(!amount)
		return FALSE
	if(has_edict("benn_self_analysis") || has_edict("ryaznov_self_diagnostics") || has_edict("starlight_self_statistics"))
		amount = max(1, round(amount * 1.25))
	var/points = round(amount)
	research_data[data_type] = (research_data[data_type] || 0) + amount
	research_points += points
	experience += amount
	influence += max(1, round(amount / 5))
	apply_technology_discounts(data_type, amount, source)
	update_level()
	add_history("[source]: +[amount] [data_type] data, +[points] RP")
	return TRUE

/datum/cyberpunk_corporation/proc/add_funds(amount, source = "activity")
	amount = round(amount)
	if(!amount)
		return FALSE
	var/datum/bank_account/account = ensure_account()
	var/tax = 0
	if(amount > 0 && id != CYBERPUNK_CORP_GOVERNMENT)
		tax = round(amount * SScyberpunk_corporations.get_cyberpunk_corporation_tax_rate(id))
		if(tax > 0)
			SSeconomy.get_dep_account(ACCOUNT_CIV)?.adjust_money(tax, "Corporate tax: [name]")
			tax_paid += tax
			add_history("[source]: tax withheld [tax][MONEY_SYMBOL]")
	var/net_amount = amount - tax
	if(net_amount)
		account.adjust_money(net_amount, "Corporate funds: [source]")
	if(amount > 0)
		influence += max(1, round(amount / 250))
	record_profit_entry(source, amount, net_amount, tax, "income")
	var/amount_prefix = amount >= 0 ? "+" : ""
	add_history("[source]: [amount_prefix][amount][MONEY_SYMBOL]")
	return TRUE

/datum/cyberpunk_corporation/proc/charge_funds(amount, source = "expense")
	amount = max(0, round(amount))
	if(!amount)
		return TRUE
	var/datum/bank_account/account = ensure_account()
	if(!account || !account.adjust_money(-amount, "Corporate expense: [source]"))
		return FALSE
	record_profit_entry(source, -amount, -amount, 0, "expense")
	add_history("[source]: -[amount][MONEY_SYMBOL]")
	return TRUE

/datum/cyberpunk_corporation/proc/add_tax_debt(amount, source = "tax")
	amount = max(0, round(amount))
	if(!amount)
		return FALSE
	tax_debt += amount
	add_history("[source]: tax debt +[amount][MONEY_SYMBOL]")
	return TRUE

/datum/cyberpunk_corporation/proc/pay_taxes(amount = 0, source = "tax payment")
	amount = round(amount || tax_debt)
	amount = clamp(amount, 0, tax_debt)
	if(amount <= 0)
		return FALSE
	var/datum/bank_account/account = ensure_account()
	if(!account || !account.adjust_money(-amount, "Corporate tax payment: [name]"))
		return FALSE
	SSeconomy.get_dep_account(ACCOUNT_CIV)?.adjust_money(amount, "Corporate tax: [name]")
	tax_debt -= amount
	tax_paid += amount
	add_history("[source]: paid [amount][MONEY_SYMBOL] tax")
	return TRUE

/datum/cyberpunk_corporation/proc/get_level_experience(target_level)
	if(reorganized || target_level < 2 || target_level > 5)
		return null
	return (target_level - 1) * CYBERPUNK_CORP_LEVEL_STEP

/datum/cyberpunk_corporation/proc/get_level_upgrade_cost(target_level)
	if(!reorganized || !isnum(target_level) || target_level < 1 || target_level > edict_max_tier || round(target_level) != target_level)
		return null
	var/static/list/prices = list(30000, 90000, 180000, 300000)
	return prices[target_level] * (is_conglomerate ? 1 : 1.5)

/datum/cyberpunk_corporation/proc/buy_level_upgrade(target_level)
	// A duplicate or stale request must never buy the next level by accident.
	if(target_level != level + 1)
		return FALSE
	var/cost = get_level_upgrade_cost(target_level)
	if(!cost || !charge_funds(cost, "Повышение корпорации до T[target_level]"))
		return FALSE
	level = target_level
	update_agent_pool()
	return TRUE

/datum/cyberpunk_corporation/proc/update_level()
	if(!reorganized)
		level = 1
		for(var/next_level in 2 to 5)
			if(experience < get_level_experience(next_level))
				break
			level = next_level
	update_agent_pool()

/datum/cyberpunk_corporation/proc/exchange_data_to_research(data_type, amount)
	data_type = lowertext(trim("[data_type]")) || "general"
	amount = clamp(round(amount), 0, research_data[data_type] || 0)
	if(!amount)
		return FALSE
	research_data[data_type] -= amount
	if(research_data[data_type] <= 0)
		research_data -= data_type
	research_points += amount
	experience += amount
	update_level()
	add_history("converted [amount] [data_type] data to research")
	return TRUE

/datum/cyberpunk_corporation/proc/exchange_research_to_funds(points)
	points = clamp(round(points), 0, research_points)
	if(!points)
		return FALSE
	research_points -= points
	add_funds(points * CYBERPUNK_CORP_RESEARCH_TO_CREDITS, "research exchange")
	add_history("converted [points] RP to [points * CYBERPUNK_CORP_RESEARCH_TO_CREDITS][MONEY_SYMBOL]")
	return TRUE

/datum/cyberpunk_corporation/proc/get_technology(technology_id)
	technology_id = resolve_cyberpunk_corporate_technology_id(technology_id)
	if(!technology_id)
		return null
	var/datum/techweb_node/node = SSresearch.techweb_nodes[technology_id]
	if(can_view_technology_node(node))
		return get_cyberpunk_technology_node_record(node)
	return null

/datum/cyberpunk_corporation/proc/get_foreign_technology_bonus()
	return min(0.25, length(stolen_technologies) * 0.05)

/datum/cyberpunk_corporation/proc/get_technology_cost(list/technology)
	if(!islist(technology))
		return 0
	var/technology_id = technology["id"]
	var/base_cost = technology["cost"] || 0
	var/activity_discount = min(technology_discount_points[technology_id] || 0, round(base_cost * 0.35))
	return max(0, round((base_cost - activity_discount) * (1 - get_foreign_technology_bonus())))

/datum/cyberpunk_corporation/proc/unlock_technology(technology_id)
	technology_id = resolve_cyberpunk_corporate_technology_id(technology_id)
	var/list/technology = get_technology(technology_id)
	if(!technology)
		return FALSE
	if(technology["unlocked"])
		return TRUE
	if(!technology["canUnlock"])
		return FALSE
	research_points -= technology["cost"]
	unlocked_technologies[technology_id] = TRUE
	last_technology_acquired_at = world.time
	technology_discount_points -= technology_id
	clear_foreign_technology_progress(technology_id)
	var/technology_name = technology["name"]
	add_history("unlocked technology: [technology_name]")
	research_web?.sync_research()
	return TRUE

/// Use the same prerequisites, point balance, and technology effects as the player program.
/datum/cyberpunk_corporation/proc/process_research_and_edicts(round_started_at)
	if(!round_started_at || id == CYBERPUNK_CORP_GOVERNMENT)
		return
	if(research_points > 0 && world.time >= max(round_started_at, last_technology_acquired_at) + 10 MINUTES)
		var/list/selection
		for(var/list/technology as anything in get_cyberpunk_technology_nodes_ui())
			if(technology["canUnlock"] && (!selection || technology["cost"] < selection["cost"]))
				selection = technology
		if(selection && unlock_technology(selection["id"]))
			add_history("NPC specialists chose [selection["name"]]")
	if(world.time < round_started_at + 30 MINUTES)
		return
	var/edict_levels = min(level, edict_max_tier)
	if(!edict_levels)
		return
	// NPCs may fill only the free selection of each open tier.
	var/needs_choice = FALSE
	for(var/tier in 1 to edict_levels)
		if(!active_edicts["[tier]"])
			needs_choice = TRUE
			break
	if(!needs_choice)
		return
	for(var/mob/living/person as anything in GLOB.player_list)
		if(!person.client || person.stat == DEAD)
			continue
		var/datum/job/job = person.mind?.assigned_role
		if(can_represent(person) || (job?.get_cyberpunk_corporation_id() == id && job.get_cyberpunk_role_class() == "representative" && !get_employee(person)))
			return
	for(var/edict_level in 1 to edict_levels)
		var/list/active = get_active_edicts_at_level(edict_level)
		var/list/choices = list()
		for(var/list/edict as anything in edicts)
			if(edict["level"] == edict_level && !(edict["id"] in active))
				choices += edict["id"]
		while(!length(active) && length(choices))
			var/choice = pick(choices)
			choices -= choice
			if(choose_edict(choice, get_corporate_workstation()))
				active += choice

/datum/cyberpunk_corporation/proc/get_edict_slot_key(edict_level, slot)
	return slot == 1 ? "[edict_level]" : "[edict_level]:[slot]"

/datum/cyberpunk_corporation/proc/get_active_edicts_at_level(edict_level)
	var/list/result = list()
	for(var/slot in 1 to edict_slot_count)
		var/current_edict = active_edicts[get_edict_slot_key(edict_level, slot)]
		if(current_edict)
			result += current_edict
	return result

/// One free choice per row. Every extra choice advances a single company-wide price ladder.
/datum/cyberpunk_corporation/proc/edict_price(tier)
	if(!length(get_active_edicts_at_level(tier)))
		return 0
	var/extras = 0
	for(var/row in 1 to edict_max_tier)
		extras += max(0, length(get_active_edicts_at_level(row)) - 1)
	return (2 + extras) * CYBERPUNK_EDICT_EXTRA_STEP

/datum/cyberpunk_corporation/proc/choose_edict(edict_id, atom/announcer, expected_cost = 0)
	if(id == CYBERPUNK_CORP_GOVERNMENT || !istext(edict_id) || has_edict(edict_id))
		return FALSE
	for(var/list/edict as anything in edicts)
		if(edict["id"] != edict_id)
			continue
		var/tier = edict["level"] || 1
		if(tier > level || tier > edict_max_tier)
			return FALSE
		var/cost = edict_price(tier)
		// Reject a stale quote before touching either the account or the row.
		if(expected_cost != cost)
			return FALSE
		for(var/slot in 1 to edict_slot_count)
			var/key = get_edict_slot_key(tier, slot)
			if(active_edicts[key])
				continue
			var/edict_name = edict["name"]
			if(cost && !charge_funds(cost, "Эдикт [edict_name]"))
				return FALSE
			active_edicts[key] = edict_id
			refresh_cyberpunk_edict_vendors()
			add_history("Принят эдикт Т[tier] «[edict_name]» за [cost] кр.")
			if(announcer)
				broadcast_edict(edict_name, announcer)
			return TRUE
		return FALSE
	return FALSE

/datum/cyberpunk_corporation/proc/refresh_cyberpunk_edict_vendors()
	for(var/vendor_key in vendor_registry)
		var/datum/weakref/vendor_ref = vendor_registry[vendor_key]
		var/obj/machinery/vending/vendor = vendor_ref?.resolve()
		if(!vendor)
			continue
		vendor.sync_cyberpunk_energy_stock()
		vendor.sync_cyberpunk_subscription_stock()
		vendor.cyberpunk_next_sale_rotation = min(vendor.cyberpunk_next_sale_rotation, world.time + vendor.get_cyberpunk_corporate_supply_interval())
		vendor.update_static_data_for_all_viewers()

/datum/cyberpunk_corporation/proc/has_edict(edict_id)
	if(reorganized && is_subscription_edict(edict_id))
		return TRUE
	for(var/level_key in active_edicts)
		if(active_edicts[level_key] == edict_id)
			return TRUE
	return FALSE

/datum/cyberpunk_corporation/proc/has_technology(technology_id)
	technology_id = resolve_cyberpunk_corporate_technology_id(technology_id)
	if(!technology_id)
		return FALSE
	return !!stolen_technologies[technology_id] || owns_technology(technology_id)

/datum/cyberpunk_corporation/proc/owns_technology(technology_id)
	technology_id = resolve_cyberpunk_corporate_technology_id(technology_id)
	if(!technology_id)
		return FALSE
	if(reorganized)
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		return tree.available_to(id, technology_id) && (!tree.tiers[technology_id] || unlocked_technologies[technology_id])
	if(unlocked_technologies[technology_id])
		return TRUE
	var/datum/techweb_node/node = SSresearch.techweb_node_by_id(technology_id)
	if(node?.cyberpunk_standard)
		return can_view_technology_node(node)
	return !!node?.starting_node && can_view_technology_node(node)

/datum/cyberpunk_corporation/proc/subscribe(mob/living/user)
	if(!user || !offers_cyberpunk_subscription())
		return FALSE
	var/character_key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	if(!character_key)
		return FALSE
	if(subscribers[character_key])
		return TRUE
	var/cost = get_subscription_cost()
	var/datum/bank_account/user_account = user.get_bank_account()
	if(cost && (!user_account || !user_account.adjust_money(-cost, "[name] subscription")))
		return FALSE
	if(reorganized && id == CYBERPUNK_CORP_MEDICAL)
		cy_crimson_subscribe(user, character_key, cost)
	subscribers[character_key] = user.real_name || user.name
	add_funds(cost, "subscription: [user.real_name || user.name]")
	add_data(get_primary_data_type(), 2, "subscription")
	add_history("[user.real_name || user.name] subscribed")
	return TRUE

/datum/cyberpunk_corporation/proc/is_subscribed(mob/living/user)
	if(!user || !offers_cyberpunk_subscription())
		return FALSE
	var/character_key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	return !!subscribers[character_key]

/datum/cyberpunk_corporation/proc/offers_cyberpunk_subscription()
	if(reorganized)
		return TRUE
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			return has_edict("benn_med_insurance")
		if(CYBERPUNK_CORP_RYAZNOV)
			return has_edict("ryaznov_tech_contract")
		if(CYBERPUNK_CORP_STARLIGHT)
			return has_edict("starlight_trade_subscription")
	return FALSE

/datum/cyberpunk_corporation/proc/get_subscription_cost()
	return edict_subscription_price || get_base_subscription_cost()

/datum/cyberpunk_corporation/proc/cy_edict_charge(mob/living/user, amount)
	if(!istype(user) || !isnum(amount) || amount < 0 || !reorganized)
		return FALSE
	if(!amount)
		return TRUE
	var/datum/bank_account/account = user.get_bank_account()
	amount = CEILING(amount, 1)
	if(!account || !account.adjust_money(-amount, "Услуги [name]"))
		to_chat(user, span_warning("Недостаточно средств. Требуется [amount] кр."))
		return FALSE
	add_funds(amount, "Услуги [name]")
	account.cy_benn_cashback(user, amount, "services")
	return TRUE

/datum/cyberpunk_corporation/proc/set_edict_subscription_price(new_price)
	if(!reorganized || !isnum(new_price) || new_price < 50 || new_price > 150 || new_price != round(new_price))
		return FALSE
	edict_subscription_price = new_price
	add_history("Цена подписки изменена на [new_price] кр.")
	return TRUE

/datum/cyberpunk_corporation/proc/get_base_subscription_cost()
	if(reorganized && is_small_corporation() && !(id in list(CYBERPUNK_CORP_RYAZNOV, CYBERPUNK_CORP_STARLIGHT)))
		return 125
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			return 150
		if(CYBERPUNK_CORP_RYAZNOV)
			return 125
		if(CYBERPUNK_CORP_STARLIGHT)
			return 100
	return 0

/datum/cyberpunk_corporation/proc/get_primary_data_type()
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			return "bio"
		if(CYBERPUNK_CORP_RYAZNOV)
			return "engineering"
		if(CYBERPUNK_CORP_STARLIGHT)
			return "market"
		if(CYBERPUNK_CORP_MEDICAL)
			return "bio"
		if(CYBERPUNK_CORP_HO_SHI)
			return "augmentation"
		if(CYBERPUNK_CORP_BLACKROCK)
			return "network"
		if(CYBERPUNK_CORP_GOVERNMENT)
			return "civic"
	return "general"

/datum/cyberpunk_corporation/proc/get_service_cost(service_id, mob/living/user)
	var/subscribed = is_subscribed(user)
	var/cost = get_base_service_cost(service_id, subscribed)
	return cost

/datum/cyberpunk_corporation/proc/get_base_service_cost(service_id, subscribed)
	switch(service_id)
		if("medical")
			return subscribed ? 75 : 150
		if("body")
			return subscribed ? 90 : 180
		if("stealth")
			return subscribed ? 60 : 130
		if("chemistry")
			return subscribed ? 70 : 140
		if("technical")
			return subscribed ? 60 : 125
		if("salvage")
			return subscribed ? 45 : 95
		if("fortify")
			return subscribed ? 80 : 160
		if("power")
			return subscribed ? 70 : 145
		if("delivery")
			return subscribed ? 40 : 100
		if("return")
			return 0
		if("transport")
			return subscribed ? 85 : 170
		if("influence")
			return subscribed ? 50 : 110
	return 0

/datum/cyberpunk_corporation/proc/can_request_service(service_id)
	if(reorganized)
		switch(id)
			if(CYBERPUNK_CORP_STARLIGHT)
				return service_id == "delivery" || (service_id == "transport" && has_edict("starlight_service")) || (service_id == "return" && has_edict("starlight_return"))
			if(CYBERPUNK_CORP_MEDICAL)
				return service_id == "medical"
			if(CYBERPUNK_CORP_RYAZNOV)
				return service_id == "technical"
		return FALSE
	var/required_technology = get_service_required_technology(service_id)
	if(required_technology && !can_use_technology(id, required_technology))
		return FALSE
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			if(service_id == "medical")
				return has_edict("benn_med_help") || has_edict("benn_med_observation") || has_edict("benn_med_insurance")
			if(service_id == "body")
				return has_edict("benn_gene_combo") || has_edict("benn_dna_storage")
			if(service_id == "stealth")
				return has_edict("benn_chem_recycling")
			if(service_id == "chemistry")
				return has_edict("benn_chem_synthesis") || has_edict("benn_chem_tuning")
		if(CYBERPUNK_CORP_RYAZNOV)
			if(service_id == "technical")
				return has_edict("ryaznov_field_support") || has_edict("ryaznov_tech_observation") || has_edict("ryaznov_tech_contract")
			if(service_id == "salvage")
				return has_edict("ryaznov_salvage_program") || has_edict("ryaznov_blueprint_archive")
			if(service_id == "fortify")
				return has_edict("ryaznov_blueprint_tuning")
			if(service_id == "power")
				return has_edict("ryaznov_power_tuning") || has_edict("ryaznov_field_support")
		if(CYBERPUNK_CORP_STARLIGHT)
			if(service_id == "delivery")
				return has_edict("starlight_trade_analysis") || has_edict("starlight_log_help") || has_edict("starlight_cargo_tracking") || has_edict("starlight_trade_subscription")
			if(service_id == "return")
				return has_edict("starlight_return_program")
			if(service_id == "transport")
				return has_edict("starlight_trade_analysis") || has_edict("starlight_log_help")
			if(service_id == "influence")
				return has_edict("starlight_aggressive_ads")
	return FALSE

/datum/cyberpunk_corporation/proc/get_available_services_ui()
	var/list/services = list()
	if(reorganized)
		for(var/list/service as anything in get_profile_service_catalog())
			if(can_request_service(service["id"]))
				service["enabled"] = TRUE
				services += list(service)
		return services
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			services += cyberpunk_service_ui_entry("medical", "Medical aid", "Remote treatment and medical telemetry.", "truck-medical", can_request_service("medical"))
			services += cyberpunk_service_ui_entry("body", "Body stabilization", has_edict("benn_dna_storage") ? "Humanoidity support and a clinical drone scan near Benn equipment." : "Humanoidity and body retuning support.", "dna", can_request_service("body"))
			services += cyberpunk_service_ui_entry("stealth", "Stealth conditioning", "Short tactical stamina and signature support.", "user-ninja", can_request_service("stealth"))
			services += cyberpunk_service_ui_entry("chemistry", "Chemistry kit", "Combat chemistry starter delivery.", "flask", can_request_service("chemistry"))
		if(CYBERPUNK_CORP_RYAZNOV)
			services += cyberpunk_service_ui_entry("technical", "Technical support", "Nearby machine and structure repair.", "screwdriver-wrench", can_request_service("technical"))
			services += cyberpunk_service_ui_entry("salvage", "Salvage pack", "Industrial material and salvage delivery.", "recycle", can_request_service("salvage"))
			services += cyberpunk_service_ui_entry("fortify", "Field fortify", "Broad nearby integrity patch.", "shield", can_request_service("fortify"))
			services += cyberpunk_service_ui_entry("power", "Power tune", "Nearby machinery wear and power tuning.", "bolt", can_request_service("power"))
		if(CYBERPUNK_CORP_STARLIGHT)
			services += cyberpunk_service_ui_entry("delivery", "Cargo delivery", "Deliver your held cargo to coordinates or your active beacon.", "box", can_request_service("delivery"))
			services += cyberpunk_service_ui_entry("return", "Return program", "Sell a held non-Starlight item back into logistics.", "rotate-left", can_request_service("return"))
			services += cyberpunk_service_ui_entry("transport", "Passenger transport", "Request an AVI ride to coordinates or your active beacon.", "location-arrow", can_request_service("transport"))
			services += cyberpunk_service_ui_entry("influence", "Influence pulse", "Mood and market telemetry pulse.", "bullhorn", can_request_service("influence"))
	return services

/datum/cyberpunk_corporation/proc/get_profile_service_catalog()
	var/list/services = list()
	services += cyberpunk_service_ui_entry("medical", "Medical aid", "Remote treatment and medical telemetry.", "truck-medical", can_request_service("medical"))
	services += cyberpunk_service_ui_entry("body", "Body stabilization", has_edict("benn_dna_storage") ? "Humanoidity support and a clinical drone scan near Benn equipment." : "Humanoidity and body retuning support.", "dna", can_request_service("body"))
	services += cyberpunk_service_ui_entry("stealth", "Stealth conditioning", "Short tactical stamina and signature support.", "user-ninja", can_request_service("stealth"))
	services += cyberpunk_service_ui_entry("chemistry", "Chemistry kit", "Combat chemistry starter delivery.", "flask", can_request_service("chemistry"))
	services += cyberpunk_service_ui_entry("technical", "Technical support", "Nearby machine and structure repair.", "screwdriver-wrench", can_request_service("technical"))
	services += cyberpunk_service_ui_entry("salvage", "Salvage pack", "Industrial material and salvage delivery.", "recycle", can_request_service("salvage"))
	services += cyberpunk_service_ui_entry("fortify", "Field fortify", "Broad nearby integrity patch.", "shield", can_request_service("fortify"))
	services += cyberpunk_service_ui_entry("power", "Power tune", "Nearby machinery wear and power tuning.", "bolt", can_request_service("power"))
	services += cyberpunk_service_ui_entry("delivery", "Cargo delivery", "Deliver your held cargo to coordinates or your active beacon.", "box", can_request_service("delivery"))
	services += cyberpunk_service_ui_entry("return", "Return program", "Sell a held non-Starlight item back into logistics.", "rotate-left", can_request_service("return"))
	services += cyberpunk_service_ui_entry("transport", "Такси Старлайт", "После посадки откройте «Навигацию» и выберите адрес. Подача за 2 минуты, с подпиской за минуту.", "location-arrow", can_request_service("transport"))
	services += cyberpunk_service_ui_entry("influence", "Influence pulse", "Mood and market telemetry pulse.", "bullhorn", can_request_service("influence"))
	return services

/proc/cyberpunk_service_ui_entry(service_id, label, description, icon, enabled = FALSE)
	return list(list(
		"id" = service_id,
		"label" = label,
		"description" = description,
		"icon" = icon,
		"enabled" = enabled,
	))

/datum/cyberpunk_corporation/proc/request_service(mob/living/user, service_id)
	if(!can_request_service(service_id) || !user)
		return FALSE
	if(reorganized && id == CYBERPUNK_CORP_STARLIGHT && service_id == "transport")
		return cy_starlight_taxi(user)
	if((id == CYBERPUNK_CORP_STARLIGHT || is_conglomerate) && (service_id in list("delivery", "transport")))
		return request_starlight_route_service(user, service_id)
	if((id == CYBERPUNK_CORP_STARLIGHT || is_conglomerate) && service_id == "return" && !cyberpunk_starlight_return_eligible(user.get_active_held_item()))
		to_chat(user, span_warning("The return program only accepts non-Starlight, non-contract items."))
		return FALSE
	if(((id in list(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)) && service_id == "medical") || (id == CYBERPUNK_CORP_RYAZNOV && service_id == "technical"))
		if(request_daily_observation_drone(user))
			return TRUE
	var/cost = get_service_cost(service_id, user)
	var/datum/bank_account/user_account = user.get_bank_account()
	if(cost && (!user_account || !user_account.adjust_money(-cost, "[name] service: [service_id]")))
		return FALSE
	add_funds(cost, "service: [service_id]")
	add_data(get_primary_data_type(), is_subscribed(user) ? 4 : 2, "service request")
	add_history("[user.real_name || user.name] requested [service_id] service")
	if(!service_auto_enabled || !dispatch_agent("service: [service_id]", 3 MINUTES))
		var/datum/cyberpunk_corporate_service_request/request = SScyberpunk_corporations.create_cyberpunk_corporate_service_request(src, user, service_id, cost)
		if(request)
			to_chat(user, span_notice("[name] accepted service request #[request.id]. It is queued for corporate handling."))
			return TRUE
		return FALSE
	switch(service_id)
		if("medical")
			to_chat(user, span_notice("Benn medical support has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_benn_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("body")
			to_chat(user, span_notice("Benn body stabilization has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_benn_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("stealth")
			to_chat(user, span_notice("Benn stealth conditioning has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_benn_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("chemistry")
			to_chat(user, span_notice("Benn chemistry kit has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_benn_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("technical")
			to_chat(user, span_notice("Ryaznov technical support has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_ryaznov_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("salvage")
			to_chat(user, span_notice("Ryaznov salvage support has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_ryaznov_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("fortify")
			to_chat(user, span_notice("Ryaznov fortification support has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_ryaznov_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("power")
			to_chat(user, span_notice("Ryaznov power tuning has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_ryaznov_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("delivery")
			to_chat(user, span_notice("Starlight delivery has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_starlight_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("return")
			to_chat(user, span_notice("Starlight return program has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_starlight_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("transport")
			to_chat(user, span_notice("Starlight transport ping has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_starlight_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
		if("influence")
			to_chat(user, span_notice("Starlight influence pulse has accepted your request. ETA 30 seconds."))
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberpunk_complete_starlight_service), WEAKREF(user), id, service_id), 30 SECONDS, TIMER_STOPPABLE)
	return TRUE

/datum/cyberpunk_corporation/proc/to_ui_data(include_hidden = FALSE, mob/user = null, obj/machinery/source_terminal)
	if(hidden && !include_hidden)
		return null
	update_agent_pool()
	var/datum/bank_account/account = ensure_account()
	var/mob/living/living_user = isliving(user) ? user : null
	var/list/data_records = list()
	for(var/data_type in research_data)
		data_records += list(list("type" = data_type, "amount" = research_data[data_type]))
	var/list/edict_records = list()
	if(reorganized)
		edict_records += list(list(
			"id" = "corporate_subscription",
			"name" = "Подписка",
			"description" = edict_subscription_description,
			"level" = 0,
			"active" = TRUE,
			"locked" = FALSE,
			"price" = 0,
		))
	for(var/list/edict as anything in edicts)
		var/edict_level = edict["level"] || 1
		var/edict_id = edict["id"]
		var/active = has_edict(edict_id)
		var/list/row = edict.Copy()
		row["active"] = active
		row["locked"] = level < edict_level
		row["price"] = active ? 0 : edict_price(edict_level)
		edict_records += list(row)
	var/list/subsidiary_records = list()
	for(var/datum/cyberpunk_corporate_subsidiary/subsidiary as anything in subsidiaries)
		subsidiary_records += list(subsidiary.to_ui_data())
	var/is_government = id == CYBERPUNK_CORP_GOVERNMENT
	return list(
		"id" = id,
		"name" = name,
		"group" = group,
		"direction" = direction,
		"combatDoctrine" = combat_doctrine,
		"hidden" = hidden,
		"canManage" = can_manage(user, source_terminal),
		"canCouncilVote" = id == CYBERPUNK_CORP_GOVERNMENT && source_terminal?.get_cyberpunk_market_company() == id && source_terminal.is_operational && can_vote_council(user),
		"subsidiaries" = subsidiary_records,
		"level" = level,
		"experience" = experience,
		"nextLevelAt" = get_level_experience(level + 1),
		"paidLevels" = reorganized,
		"maxTier" = edict_max_tier,
		"cashback" = is_conglomerate ? cashback_categories : null,
		"securityService" = has_edict("benn_guard") || has_edict("ryaznov_guard"),
		"nextLevelCost" = get_level_upgrade_cost(level + 1),
		"researchPoints" = research_points,
		"influence" = influence,
		"accountId" = account.account_id,
		"balance" = account.account_balance,
		"debt" = account.account_debt,
		"taxDebt" = tax_debt,
		"taxPaid" = tax_paid,
		"serviceAutoEnabled" = service_auto_enabled,
		"serviceChip" = !isnull(living_user?.get_cyberpunk_service_chip(id)),
		"agentPool" = agent_pool,
		"agentsAvailable" = agents_available,
		"employees" = personnel_clearance(living_user) ? get_employee_records_ui() : list(),
		"ownEmployeeKey" = get_employee_key(living_user),
		"personnelClearance" = personnel_clearance(living_user),
		"payrollEnabled" = payroll_enabled,
		"defaultWage" = PAYCHECK_LOWER,
		"maxWage" = CYBERPUNK_CORP_MAX_WAGE,
		"payrollMinutes" = CYBERPUNK_CORP_PAYROLL_INTERVAL / (1 MINUTES),
		"supplyEnabled" = supply_enabled,
		"supplyAutoEnabled" = supply_auto_enabled,
		"researchData" = is_government ? list() : data_records,
		"technologies" = is_government ? list() : get_cyberpunk_technology_nodes_ui(),
		"edicts" = is_government ? list() : edict_records,
		"activeEdicts" = active_edicts,
		"subscribers" = length(subscribers),
		"project" = is_government ? null : cy_project_info(living_user),
		"subscriptionCost" = get_subscription_cost(),
		"canSubscribe" = offers_cyberpunk_subscription() && !is_subscribed(living_user),
		"serviceMedical" = can_request_service("medical"),
		"serviceTechnical" = can_request_service("technical"),
		"serviceDelivery" = can_request_service("delivery"),
		"services" = is_government ? list() : get_available_services_ui(),
		"serviceRequests" = is_government ? list() : SScyberpunk_corporations.get_cyberpunk_corporate_service_requests_ui(id),
		"cargoTracking" = get_starlight_tracking_ui(living_user),
		"contracts" = SScyberpunk_corporations.get_cyberpunk_corporate_contracts_ui(id, living_user),
		"vendors" = get_cyberpunk_corporate_vendors_ui(),
		"profitRecords" = get_profit_records_ui(),
		"taxMonitor" = id == CYBERPUNK_CORP_GOVERNMENT ? SScyberpunk_corporations.get_cyberpunk_government_tax_monitor_ui() : null,
		"foreignTechBonus" = round(get_foreign_technology_bonus() * 100),
		"stolenTechnologies" = get_stolen_technologies_ui(),
		"stolenProgress" = get_stolen_progress_ui(),
		"history" = history,
	)

/datum/cyberpunk_corporation/proc/broadcast_edict(edict_name, atom/announcer)
	broadcast_corporate_alert("Вступил в силу эдикт «[edict_name]».", announcer)

/datum/cyberpunk_corporation/proc/broadcast_corporate_alert(message, atom/announcer)
	var/channel
	switch(id)
		if(CYBERPUNK_CORP_BENN, CYBERPUNK_CORP_MEDICAL)
			channel = RADIO_CHANNEL_MEDICAL
		if(CYBERPUNK_CORP_RYAZNOV)
			channel = RADIO_CHANNEL_ENGINEERING
		if(CYBERPUNK_CORP_STARLIGHT)
			channel = RADIO_CHANNEL_SUPPLY
	if(!channel)
		return
	var/obj/item/radio/corporate_announcement/radio = new(get_turf(announcer))
	radio.name = name
	radio.use_command = TRUE
	radio.channels = list()
	radio.channels[channel] = TRUE
	LAZYSET(radio.secure_radio_connections, channel, add_radio(radio, GLOB.default_radio_channels[channel]))
	radio.talk_into(radio, message, channel)
	QDEL_IN(radio, 5 SECONDS)

/obj/item/radio/corporate_announcement
	name = "корпоративная радиостанция"
	subspace_transmission = TRUE

#undef CYBERPUNK_EDICT_EXTRA_STEP

/// One physical project per commercial company. Research and edict tiers are independent.
/datum/cyberpunk_corporation
	var/datum/weakref/cy_project_site
	var/cy_project_active = FALSE

/datum/cyberpunk_corporation/proc/cy_project_title()
	if(!reorganized)
		return
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			return "Гнездо Дракона"
		if(CYBERPUNK_CORP_RYAZNOV)
			return "Стальной дождь"
		if(CYBERPUNK_CORP_STARLIGHT)
			return "С.У.П."
		if(CYBERPUNK_CORP_MEDICAL)
			return "Биоморфизм"

/datum/cyberpunk_corporation/proc/cy_project_materials()
	var/list/resources = list(/obj/item/stack/sheet/iron = 30, /obj/item/stack/sheet/glass = 15)
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			resources[/obj/item/stack/sheet/mineral/gold] = 5
		if(CYBERPUNK_CORP_RYAZNOV)
			resources[/obj/item/stack/sheet/mineral/titanium] = 5
		if(CYBERPUNK_CORP_STARLIGHT)
			resources[/obj/item/stack/sheet/bluespace_crystal] = 5
		if(CYBERPUNK_CORP_MEDICAL)
			resources[/obj/item/stack/sheet/mineral/silver] = 5
	return resources

/proc/cy_project_material_text(list/amounts)
	var/static/list/labels = list(
		/obj/item/stack/sheet/iron = "Железо",
		/obj/item/stack/sheet/glass = "Стекло",
		/obj/item/stack/sheet/mineral/gold = "Золото",
		/obj/item/stack/sheet/mineral/titanium = "Титан",
		/obj/item/stack/sheet/bluespace_crystal = "Рифт-поликристаллы",
		/obj/item/stack/sheet/mineral/silver = "Серебро",
	)
	var/list/parts = list()
	for(var/resource in amounts)
		parts += "[labels[resource]] ×[amounts[resource]]"
	return parts.Join(" · ")

/datum/cyberpunk_corporation/proc/cy_project_researched()
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	for(var/key in unlocked_technologies)
		if(tree.tiers[key] == 4 && length(tree.profiles[key]) == 1 && owns_technology(key))
			return TRUE
	return FALSE

/datum/cyberpunk_corporation/proc/cy_project_ready()
	return cy_project_title() && level >= edict_max_tier && cy_project_researched()

/datum/cyberpunk_corporation/proc/cy_project_client(mob/living/user)
	return cy_project_active && istype(user) && !QDELETED(user) && user.stat == CONSCIOUS && !user.incapacitated && is_subscribed(user)

/datum/cyberpunk_corporation/proc/cy_project_info(mob/living/user)
	var/title = cy_project_title()
	if(!title)
		return
	var/description
	var/service
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			description = "Четыре капсулы. Подписчик может временно управлять клоном или стать энграммой. При цифровизации исходное тело погибает."
			service = "Гнездо Дракона"
		if(CYBERPUNK_CORP_RYAZNOV)
			description = "Ракета выводит на орбиту сборочный цех. Подписчик может вызвать одного андроида для охраны и ремонта."
			service = "Орбитальный цех"
		if(CYBERPUNK_CORP_STARLIGHT)
			description = "Система управления перемещениями. Сотрудники размещают маяки, подписчики выбирают точку для переноса."
			service = "Переместиться к маяку"
		if(CYBERPUNK_CORP_MEDICAL)
			description = "Получите нанитов у установки. Меняйте черты лица, волосы, телосложение и пропорции тела, сохраняйте и возвращайте облики."
			service = "Нанитное управление"
	var/obj/structure/cy_project_core/site = cy_project_site?.resolve()
	var/turf/tile = get_turf(site)
	var/leader = can_represent(user)
	var/list/info = list(
		"name" = title,
		"description" = description,
		"service" = service,
		"active" = cy_project_active,
		"subscribed" = is_subscribed(user),
		"canInstall" = cy_project_active && id == CYBERPUNK_CORP_STARLIGHT && has_employee_access(user, CYBERPUNK_CORP_ALL_ACCESS),
		"location" = tile ? "[get_area(tile)] · [tile.x], [tile.y], [tile.z]" : null,
	)
	if(!cy_project_active)
		info["researched"] = cy_project_researched()
		info["canPlace"] = !site && leader && level >= edict_max_tier && info["researched"]
		info["footprint"] = id == CYBERPUNK_CORP_BENN ? "3×3 · капсулы по углам" : "1×1"
		info["materials"] = cy_project_material_text(site ? site.remaining : cy_project_materials())
		info["assembling"] = site?.assembling
	return info

/datum/cyberpunk_corporation/proc/cy_project_use(mob/living/user)
	if(!cy_project_client(user))
		return FALSE
	switch(id)
		if(CYBERPUNK_CORP_BENN)
			return cy_dragon_service(user)
		if(CYBERPUNK_CORP_RYAZNOV)
			return cy_steel_service(user)
		if(CYBERPUNK_CORP_STARLIGHT)
			return cy_sup_service(user)
		if(CYBERPUNK_CORP_MEDICAL)
			return cy_morph_service(user)
	return FALSE

/datum/cyberpunk_corporation/proc/cy_project_space(turf/location, obj/structure/cy_project_core/existing)
	if(!istype(location, /turf/open/floor) || cyberpunk_corporate_area_id(location) != id)
		return FALSE
	if(!existing && location.is_blocked_turf())
		return FALSE
	if(id == CYBERPUNK_CORP_STARLIGHT)
		return !!cy_sup_site(location)
	if(id == CYBERPUNK_CORP_RYAZNOV)
		return !!cy_steel_site(location)
	if(id == CYBERPUNK_CORP_BENN)
		for(var/heading in GLOB.alldirs)
			var/turf/tile = get_step(location, heading)
			if(!istype(tile, /turf/open/floor) || cyberpunk_corporate_area_id(tile) != id || tile.is_blocked_turf(exclude_mobs = (heading in GLOB.cardinals)))
				return FALSE
	return TRUE

/datum/cyberpunk_corporation/proc/cy_project_place(mob/living/user)
	if(!istype(user) || user.incapacitated || !isturf(user.loc) || !can_represent(user) || !cy_project_ready() || cy_project_active || cy_project_site?.resolve())
		return FALSE
	var/list/sites = list()
	var/list/bearings = list("Север" = NORTH, "Юг" = SOUTH, "Восток" = EAST, "Запад" = WEST)
	for(var/label in bearings)
		var/turf/tile = get_step(user, bearings[label])
		if(cy_project_space(tile) && user.Adjacent(tile))
			sites["[label] · [tile.x], [tile.y]"] = tile
	if(!length(sites))
		to_chat(user, span_warning("Встаньте рядом со свободным местом на территории своей корпорации. [id == CYBERPUNK_CORP_BENN ? "Нужна площадка 3×3 с пустыми углами." : "Нужна свободная клетка."]"))
		return FALSE
	var/turf/target = sites[tgui_input_list(user, "Выберите место рядом с собой. После установки перенести ядро нельзя.", cy_project_title(), sites)]
	if(!target || QDELETED(user) || !isturf(user.loc) || user.incapacitated || !user.Adjacent(target) || !can_represent(user) || !cy_project_ready() || cy_project_active || cy_project_site?.resolve() || !cy_project_space(target))
		return FALSE
	new /obj/structure/cy_project_core(target, src)
	add_history("[user.real_name] начал строительство «[cy_project_title()]» в [get_area(target)]")
	return TRUE

/obj/structure/cy_project_core
	name = "ядро гигапроекта"
	desc = "Загрузите материалы и завершите сборку пустой рукой."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "RD-server-off"
	density = TRUE
	anchored = TRUE
	max_integrity = 600
	var/datum/cyberpunk_corporation/company
	var/list/remaining
	var/assembling = FALSE

/obj/structure/cy_project_core/Initialize(mapload, datum/cyberpunk_corporation/owner)
	. = ..()
	if(!owner?.cy_project_title() || owner.cy_project_site?.resolve())
		return INITIALIZE_HINT_QDEL
	company = owner
	company.cy_project_site = WEAKREF(src)
	name = "[company.name] · [company.cy_project_title()]"
	remaining = company.cy_project_materials()

/obj/structure/cy_project_core/Destroy()
	if(company)
		company.cy_project_active = FALSE
		company.cy_project_site = null
		if(company.id == CYBERPUNK_CORP_STARLIGHT)
			for(var/title in company.cy_sup_beacons.Copy())
				qdel(company.cy_sup_beacons[title])
		if(company.id == CYBERPUNK_CORP_BENN)
			for(var/datum/weakref/pod_ref as anything in company.cy_dragon_pods.Copy())
				var/obj/machinery/cy_dragon_pod/pod = pod_ref.resolve()
				if(pod)
					qdel(pod)
		company = null
	return ..()

/obj/structure/cy_project_core/examine(mob/user)
	. = ..()
	if(!company?.cy_project_active)
		. += span_notice(length(remaining) ? "[cy_project_material_text(remaining)]" : "Готово к запуску. Нажмите пустой рукой.")

/obj/structure/cy_project_core/proc/cy_add_material(obj/item/stack/sheet/bundle)
	if(QDELETED(bundle) || company.cy_project_active || assembling)
		return FALSE
	for(var/material in remaining)
		if(!istype(bundle, material))
			continue
		var/amount = min(remaining[material], bundle.get_amount())
		if(amount <= 0 || !bundle.use(amount))
			return FALSE
		remaining[material] -= amount
		if(!remaining[material])
			remaining -= material
		return TRUE
	return FALSE

/obj/structure/cy_project_core/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/stack/sheet) || company.cy_project_active)
		return ..()
	if(!company.has_employee_access(user, CYBERPUNK_CORP_ALL_ACCESS) || !user.Adjacent(src) || !cy_add_material(tool))
		balloon_alert(user, "материал не принят")
	else
		to_chat(user, span_notice(length(remaining) ? "[cy_project_material_text(remaining)]" : "Все материалы внесены. Завершите сборку пустой рукой."))
	return ITEM_INTERACT_SUCCESS

/obj/structure/cy_project_core/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || !istype(user) || !user.Adjacent(src) || user.incapacitated)
		return
	if(company.cy_project_active)
		if(company.id == CYBERPUNK_CORP_MEDICAL)
			return company.cy_morph_enroll(user, src)
		return company.cy_project_use(user)
	if(length(remaining) || assembling || !company.has_employee_access(user, CYBERPUNK_CORP_TECHNICAL | CYBERPUNK_CORP_MANAGEMENT))
		to_chat(user, span_notice(length(remaining) ? cy_project_material_text(remaining) : "Требуется свободная установка и технический допуск."))
		return TRUE
	assembling = TRUE
	balloon_alert(user, "сборка · 20 сек.")
	var/completed = do_after(user, 20 SECONDS, target = src)
	if(QDELETED(src))
		return TRUE
	assembling = FALSE
	if(completed && !QDELETED(user) && user.Adjacent(src) && company.has_employee_access(user, CYBERPUNK_CORP_TECHNICAL | CYBERPUNK_CORP_MANAGEMENT))
		if(!cy_launch_project())
			to_chat(user, span_warning("Пуск не удался. Проверьте свободное место рядом с ядром. Материалы сохранены."))
	return TRUE

/obj/structure/cy_project_core/proc/cy_launch_project()
	if(length(remaining) || !company?.cy_project_ready() || company.cy_project_active || company.cy_project_site?.resolve() != src || !company.cy_project_space(get_turf(src), src))
		return FALSE
	switch(company.id)
		if(CYBERPUNK_CORP_BENN)
			for(var/heading in GLOB.diagonals)
				new /obj/machinery/cy_dragon_pod(get_step(src, heading), company)
			icon_state = "RD-server-on"
		if(CYBERPUNK_CORP_RYAZNOV)
			if(!company.cy_steel_launch(src))
				return FALSE
			icon = 'icons/obj/machines/robotics.dmi'
			icon_state = "fab-active"
		if(CYBERPUNK_CORP_STARLIGHT)
			if(!company.cy_sup_launch(src))
				return FALSE
			icon = 'icons/obj/machines/teleporter.dmi'
			icon_state = "controller"
		if(CYBERPUNK_CORP_MEDICAL)
			icon = 'icons/obj/machines/medical_kiosk.dmi'
			icon_state = "kiosk_active"
		else
			return FALSE
	company.cy_project_active = TRUE
	desc = "Проект действует. Управление доступно подписчикам в разделе «Услуги» приложения «Корпорации»."
	if(company.id == CYBERPUNK_CORP_MEDICAL)
		desc += " Нажмите на установку пустой рукой для получения нанитов."
	company.add_history("Запущен гигапроект «[company.cy_project_title()]».")
	visible_message(span_notice("[src] запускается. Услуги доступны подписчикам."))
	return TRUE
