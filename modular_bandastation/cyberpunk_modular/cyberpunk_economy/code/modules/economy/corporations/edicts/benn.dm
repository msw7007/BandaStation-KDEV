//CYBERPUNK CORPORATIONS - Benn edicts.
/obj/structure/sign/departments/science/cyberpunk_test_gene_edict
	name = "Переключатель тестового эдикта Кримсон Тим"
	desc = "Нажми рукой, чтобы включить или выключить «Генную комбинаторику». Сравни стоимость одного и того же гена на двух свежих пачках пшеницы."

/obj/structure/sign/departments/science/cyberpunk_test_gene_edict/examine(mob/user)
	. = ..()
	var/active = SScyberpunk_corporations.cyberpunk_corporation_has_edict(CYBERPUNK_CORP_MEDICAL, "crimson_genome")
	. += span_notice("Генная комбинаторика: [active ? "включена" : "выключена"].")

/obj/structure/sign/departments/science/cyberpunk_test_gene_edict/attack_hand(mob/user, list/modifiers)
	if(SSmapping.current_map?.map_name != "Cyberpunk Test" || !isliving(user) || !Adjacent(user))
		return ..()
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	if(!corporation)
		return TRUE
	var/active = corporation.active_edicts["2"]
	if(active && active != "crimson_genome")
		to_chat(user, span_warning("У Кримсон Тим уже выбран другой эдикт 2-го уровня."))
		return TRUE
	if(active)
		corporation.active_edicts -= "2"
	else
		corporation.active_edicts["2"] = "crimson_genome"
	balloon_alert(user, active ? "эдикт выключен" : "эдикт включён")
	return TRUE

/proc/cyberpunk_benn_edicts()
	return list(
		list("id" = "benn_med_insurance", "name" = "Med-Insurance", "level" = 1, "description" = "Citizens may buy Benn medical insurance; insured users get broader medical vending access."),
		list("id" = "benn_self_analysis", "name" = "Self-Analysis", "level" = 1, "description" = "Analysis, treatment, surgery, and Benn medical purchases generate bio-data."),
		list("id" = "benn_supply_cert", "name" = "Supply Certification", "level" = 1, "description" = "Benn medical vendors use larger and higher-quality stock profiles."),
		list("id" = "benn_med_report", "name" = "Medical Analysis", "level" = 2, "description" = "Benn vendors may provide health summaries; insured users get full reports."),
		list("id" = "benn_gene_registry", "name" = "Gene Registry", "level" = 2, "description" = "Benn services collect genetic data for research and profit."),
		list("id" = "benn_chem_synthesis", "name" = "Chem Synthesis", "level" = 2, "description" = "Benn vendors may sell compound reagent components."),
		list("id" = "benn_med_tracking", "name" = "Medical Tracking", "level" = 3, "description" = "Severe body damage can trigger Benn response tracking and insured stasis support."),
		list("id" = "benn_donor_program", "name" = "Donor Program", "level" = 3, "description" = "Organ and bodypart recycling yields research data."),
		list("id" = "benn_chem_recycling", "name" = "Chemical Recycling", "level" = 3, "description" = "Benn offensive demons may add toxin or acid pressure; hostile medical network protection is reduced."),
		list("id" = "benn_med_help", "name" = "Medical Help", "level" = 4, "description" = "Benn vendors may provide direct paid autodoctor and drone aid."),
		list("id" = "benn_gene_combo", "name" = "Gene Combinatorics", "level" = 4, "description" = "On Benn property, DNA console delays and plant gene mixing time and point costs are reduced."),
		list("id" = "benn_chem_tuning", "name" = "Chemical Tuning", "level" = 4, "description" = "Benn chemical plants work faster on Benn property."),
		list("id" = "benn_med_observation", "name" = "Medical Observation", "level" = 5, "description" = "Benn vendors can dispatch paid treatment drones to wounded citizens."),
		list("id" = "benn_dna_storage", "name" = "DNA Storage", "level" = 5, "description" = "Benn vendors, drones, and clinical revivals add research and copy recognizable foreign technology. Recovering nonemployees yields more data."),
		list("id" = "benn_chem_guardians", "name" = "Chemical Guardians", "level" = 5, "description" = "Threats near Benn infrastructure can trigger acidic defensive drones.")
	)

/proc/cy_benn_directives()
	return list(
		list("id" = "benn_installment", "level" = 1, "branch" = "Финансы", "name" = "Рассрочка", "description" = "В автоматах Бэнь можно внести от 10% цены. Долг за остаток составит ×1,2 для подписчика и ×1,5 для остальных. Погашение при поступлении денег."),
		list("id" = "benn_demonology", "level" = 1, "branch" = "Сеть", "name" = "Демонология", "description" = "Сборка демона требует на 10% меньше нетданных. Минимальная стоимость составляет 1."),
		list("id" = "benn_experience", "level" = 1, "branch" = "Нейрофизиология", "name" = "Сохранение опыта", "description" = "Продайте последний уровень за его номер × 50 кр. Подписчик получает ещё 150 кр. Опыт этого уровня исключается из метаопыта."),
		list("id" = "benn_guard", "level" = 1, "branch" = "Безопасность", "name" = "Охрана", "description" = "Подключите предприятие в приложении. После тревоги у агентов есть 3 минуты на прибытие. При просрочке владелец получает две цены подписки или регулярные выплаты при наличии подписки."),
		list("id" = "benn_credit", "level" = 2, "branch" = "Финансы", "name" = "Кредитная база", "description" = "Рассрочка работает и в чужих автоматах. Минимальный взнос 10%. Остаток ×1,5 для подписчика или ×2 без подписки."),
		list("id" = "benn_cloud", "level" = 2, "branch" = "Сеть", "name" = "Облачная память", "description" = "Ручная дека получает две дополнительные единицы памяти, встроенная — одну."),
		list("id" = "benn_chip", "level" = 2, "branch" = "Нейрофизиология", "name" = "Прокат квалификации", "description" = "Скиллчип поднимает выбранный профессиональный перк до 4. Аренда за игровые сутки стоит 300 кр., с подпиской — 150 кр."),
		list("id" = "benn_whips", "level" = 2, "branch" = "Безопасность", "name" = "Хлысты", "description" = "Во время тревоги модули обжигают посторонних в радиусе 2 клеток. С подпиской радиус увеличивается до 3."),
		list("id" = "benn_pyramid", "level" = 3, "branch" = "Финансы", "name" = "Финансовая пирамида", "description" = "Товары автоматов Бэнь дешевле на 10%. Кэшбэк по выбранным категориям вырастает до 15% и поступает через игровые сутки."),
		list("id" = "benn_firewall", "level" = 3, "branch" = "Сеть", "name" = "Фаерволл", "description" = "Обнаруженная атака на сервер или оборудование Бэнь вызывает 5 ед. перегрева у взломщика. При срабатывании ЛЬДа подписчика — 10 ед."),
		list("id" = "benn_body", "level" = 3, "branch" = "Нейрофизиология", "name" = "Новое тело", "description" = "За 3 000 кр. автомат создаёт копию тела подписчика без мозга, имплантов и роботизированных частей."),
		list("id" = "benn_breach", "level" = 3, "branch" = "Безопасность", "name" = "Сетевзлом", "description" = "Во время тревоги модули взламывают ЛЁД посторонних, включая гостей. После взлома перегрев растёт на 2 ед. в секунду, с подпиской — на 3."),
		list("id" = "benn_investment", "level" = 4, "branch" = "Финансы", "name" = "Инвестиционный счёт", "description" = "Откройте вклад до конца раунда. Каждые игровые сутки он приносит 15%. Баланс учитывается при конвертации в метасредства."),
		list("id" = "benn_analysis", "level" = 4, "branch" = "Сеть", "name" = "Сетевой анализ", "description" = "Повышает скрытность сетевых атак. Подписчики дополнительно наносят ЛЬДу на 1 ед. урона больше."),
		list("id" = "benn_memory", "level" = 4, "branch" = "Нейрофизиология", "name" = "Резервирование памяти", "description" = "При чтении или правке памяти подписчик узнаёт место физического доступа или сетевой ник. ЛЁД восстанавливается быстрее."),
		list("id" = "benn_shelter", "level" = 4, "branch" = "Безопасность", "name" = "Убежище", "description" = "При тревоге перетащите себя на автомат. Он укроет одного сотрудника, а при наличии подписки стабилизирует его до 0 здоровья."),
	)

/proc/cy_crimson_directives()
	return list(
		list("id" = "crimson_scan", "level" = 1, "branch" = "Медицина", "name" = "Автоскан", "description" = "Сканирование здоровья в автомате стоит 20 кр., с подпиской — 10 кр."),
		list("id" = "crimson_registration", "level" = 1, "branch" = "Генетика", "name" = "Регистрация", "description" = "За первую регистрацию каждой мутации Кримсон получает 5 очков исследований. Носитель получает 50 кр., подписчик — 100 кр."),
		list("id" = "crimson_stock", "level" = 1, "branch" = "Фармацевтика", "name" = "Сертификация препаратов", "description" = "Расширяет ассортимент и увеличивает обычный запас лекарств на 15%. Пополнение дважды в игровые сутки."),
		list("id" = "crimson_farm", "level" = 1, "branch" = "Биотехнологии", "name" = "Автоферма", "description" = "Автомат поливает и удобряет лотки в радиусе 2 клеток, отправляет урожай в смарт-холодильник. Расходники оплачивает предприятие."),
		list("id" = "crimson_doctor", "level" = 2, "branch" = "Медицина", "name" = "Полевой док", "description" = "Восстановление занимает 5 секунд на каждые 10 ед. урона. Цена от тарифа врача ×1,2 или ×0,95 с подпиской."),
		list("id" = "crimson_genome", "level" = 2, "branch" = "Генетика", "name" = "Генная комбинаторика", "description" = "Генные процедуры на 25% быстрее и дешевле. Автомат проводит заранее подготовленное изменение генома."),
		list("id" = "crimson_kit", "level" = 2, "branch" = "Фармацевтика", "name" = "Медпомощь", "description" = "Обычная аптечка стоит 500 кр. Подписчику доступна расширенная за 300 кр."),
		list("id" = "crimson_genebank", "level" = 2, "branch" = "Биотехнологии", "name" = "Горевгеника", "description" = "Сдавайте животных за 50 кр. или 100 кр. с подпиской, плоды — за 20% награды. Образцы пополняют подсказки генного секвенсора."),
		list("id" = "crimson_formal", "level" = 3, "branch" = "Медицина", "name" = "Формальприн", "description" = "Одноразовый имплант продлевает решимость. При смерти он сохраняет биологические органы на 5 минут."),
		list("id" = "crimson_regen", "level" = 3, "branch" = "Генетика", "name" = "Регенерация", "description" = "За минуту автомат восстанавливает утраченную биологическую конечность. Стойте рядом неподвижно. Цена 500 кр., с подпиской — 400 кр."),
		list("id" = "crimson_injection", "level" = 3, "branch" = "Фармацевтика", "name" = "Укол счастья", "description" = "На 3 минуты повышает настроение на 2 и утраивает скорость восстановления выносливости. Цена 150 кр., с подпиской — 50 кр."),
		list("id" = "crimson_slimes", "level" = 3, "branch" = "Биотехнологии", "name" = "Слизетомник", "description" = "Живой слайм при наличии корма периодически даёт экстракт своего цвета. Подписчику доступны две камеры."),
	)

/// Corporate decisions are scoped to this round. The registry may still be starting.
/proc/cy_benn()
	RETURN_TYPE(/datum/cyberpunk_corporation)
	return SScyberpunk_corporations?.cyberpunk_corporations?[CYBERPUNK_CORP_BENN]

/datum/bank_account
	var/cy_benn_debt = 0

/datum/mind
	/// Explicit opt-in before a purchase can generate a loan.
	var/cy_benn_credit_enabled = FALSE
	var/datum/skill_perk/cy_rented_perk
	var/cy_rent_until = 0

/datum/cp13_passport
	var/cy_deposit = 0
	var/cy_principal = 0

/datum/cp13_passport/proc/cy_pay_interest(tranche)
	if(settled || round_registry?.finished || tranche <= 0)
		return
	var/interest = FLOOR(tranche * 15 / 100, 1)
	cy_deposit += interest
	if(interest)
		addtimer(CALLBACK(src, PROC_REF(cy_pay_interest), tranche + interest), SScyberpunk_round.cyberpunk_round_real_day)

/datum/cp13_passport/proc/cy_invest(mob/living/customer, amount)
	if(!isnum(amount) || amount < 1 || amount != round(amount) || settled || round_registry?.finished || customer.mind?.city_passport != src || !cy_benn()?.has_edict("benn_investment"))
		return FALSE
	var/datum/bank_account/account = customer.get_bank_account()
	if(!account || !account.adjust_money(-amount, "Вклад Бэнь"))
		return FALSE
	cy_deposit += amount
	cy_principal += amount
	addtimer(CALLBACK(src, PROC_REF(cy_pay_interest), amount), SScyberpunk_round.cyberpunk_round_real_day)
	return TRUE

/datum/cp13_passport/proc/cy_convertible_income()
	// Depositing earned money must not count the same principal twice.
	return max(0, round_income - cy_principal) + cy_deposit

/datum/bank_account/proc/cy_pay_benn_cashback(amount)
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(amount > 0 && company?.charge_funds(amount, "Кэшбэк"))
		adjust_money(amount, "Кэшбэк Бэнь")

/datum/bank_account/proc/cy_benn_cashback(mob/living/customer, amount, category)
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(amount <= 0 || !company?.is_conglomerate || !company.cashback_categories[category] || customer?.get_bank_account() != src || !company.is_subscribed(customer))
		return
	if(company.has_edict("benn_pyramid"))
		addtimer(CALLBACK(src, PROC_REF(cy_pay_benn_cashback), FLOOR(amount * 15 / 100, 1)), SScyberpunk_round.cyberpunk_round_real_day)
	else
		cy_pay_benn_cashback(FLOOR(amount * 5 / 100, 1))

/datum/cyberpunk_corporation/proc/cy_collect_installment(datum/bank_account/account, amount, reason)
	SIGNAL_HANDLER
	var/repaid = min(amount, account.cy_benn_debt, account.account_balance)
	if(repaid <= 0 || !account.adjust_money(-repaid, "Погашение рассрочки Бэнь"))
		return
	account.cy_benn_debt -= repaid
	if(!account.cy_benn_debt)
		UnregisterSignal(account, COMSIG_BANK_ACCOUNT_CREDIT_POSTED)
	add_funds(repaid, "Возврат рассрочки")

/datum/cyberpunk_corporation/proc/cy_grant_installment(datum/bank_account/account, price, local, subscribed)
	if(!is_conglomerate || !account || !has_edict(local ? "benn_installment" : "benn_credit"))
		return FALSE
	var/down = account.account_balance
	var/advance = price - down
	if(advance <= 0 || down < CEILING(price / 10, 1) || !charge_funds(advance, "Рассрочка"))
		return FALSE
	if(!account.adjust_money(-down, "Первый взнос Бэнь"))
		ensure_account().adjust_money(advance, "Отмена рассрочки")
		return FALSE
	// Multiply before dividing. In DM, CEILING(90 * 1.2, 1) can charge 109 instead of 108.
	var/rate_percent = local ? (subscribed ? 120 : 150) : (subscribed ? 150 : 200)
	if(!account.cy_benn_debt)
		RegisterSignal(account, COMSIG_BANK_ACCOUNT_CREDIT_POSTED, PROC_REF(cy_collect_installment))
	account.cy_benn_debt += CEILING(advance * rate_percent / 100, 1)
	return TRUE

/obj/machinery/vending/proc/cy_finance_purchase(mob/living/customer, datum/bank_account/account, price)
	if(!customer?.mind?.cy_benn_credit_enabled || !account || account != customer.get_bank_account() || account.account_balance >= price || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(!company?.cy_grant_installment(account, price, get_cyberpunk_vendor_service_corporation() == company, company.is_subscribed(customer)))
		return FALSE
	to_chat(customer, span_notice("Покупка в рассрочку. Осталось вернуть Бэнь [account.cy_benn_debt] кр."))
	return TRUE

/datum/mind/proc/cy_sell_level(mob/living/customer, datum/cyberpunk_corporation/company)
	if(customer.mind != src || !company.has_edict("benn_experience") || character_level <= 1 || level_points < 1 || !city_passport || city_passport.settled || city_passport.round_registry?.finished || city_passport.round_xp < ATTRIBUTE_LEVEL_POINT_EXPERIENCE)
		return FALSE
	var/price = character_level * 50 + (company.is_subscribed(customer) ? 150 : 0)
	var/datum/bank_account/account = customer.get_bank_account()
	if(!account || !company.charge_funds(price, "Сохранение опыта"))
		return FALSE
	character_level--
	level_points--
	city_passport.round_xp -= ATTRIBUTE_LEVEL_POINT_EXPERIENCE
	QDEL_NULL(cyberpunk_allocation_preview)
	account.adjust_money(price, "Сохранение опыта Бэнь")
	return TRUE

/datum/mind/proc/cy_renew_perk(datum/skill_perk/perk)
	if(cy_rented_perk != perk || cy_rent_until > world.time)
		return
	var/mob/living/customer = current
	cy_rented_perk = null
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(!istype(customer) || customer.stat == DEAD || !company?.has_edict("benn_chip") || !company.cy_edict_charge(customer, company.is_subscribed(customer) ? 150 : 300))
		return
	cy_rented_perk = perk
	cy_rent_until = world.time + SScyberpunk_round.cyberpunk_round_real_day
	addtimer(CALLBACK(src, PROC_REF(cy_renew_perk), perk), SScyberpunk_round.cyberpunk_round_real_day)

/obj/machinery/vending/proc/cy_benn_ready(mob/living/customer, datum/cyberpunk_corporation/company, directive)
	return !QDELETED(src) && !QDELETED(customer) && is_operational && customer.can_perform_action(src, FORBID_TELEKINESIS_REACH) && company == get_cyberpunk_vendor_service_corporation() && company.has_edict(directive)

/obj/machinery/vending/proc/cy_benn_services(mob/living/customer, datum/cyberpunk_corporation/company)
	var/datum/mind/person = customer.mind
	var/datum/bank_account/payer = customer.get_bank_account()
	if(!person || !payer)
		return FALSE
	var/member = company.is_subscribed(customer)
	var/list/options = list()
	if(company.has_edict("benn_installment") || company.has_edict("benn_credit"))
		options["[person.cy_benn_credit_enabled ? "Выключить" : "Включить"] рассрочку · долг [payer.cy_benn_debt] кр."] = "credit"
	if(company.has_edict("benn_investment") && person.city_passport)
		options["Пополнить вклад · [person.city_passport.cy_deposit] кр."] = "invest"
	if(company.has_edict("benn_experience"))
		options["Продать уровень · [person.character_level * 50 + (member ? 150 : 0)] кр."] = "experience"
	if(company.has_edict("benn_chip"))
		options[person.cy_rented_perk ? "Прекратить прокат" : "Прокат квалификации · [member ? 150 : 300] кр. в сутки"] = "chip"
	if(company.has_edict("benn_body") && member && ishuman(customer))
		options["Новое тело · 3 000 кр."] = "body"
	if(!length(options))
		to_chat(customer, span_notice("Активные эдикты Бэнь не требуют ручного запуска."))
		return TRUE
	var/choice = tgui_input_list(customer, "Доступно [payer.account_balance] кр.", "Бэнь", options)
	if(!choice || customer.mind != person || !cy_benn_ready(customer, company, "corporate_subscription"))
		return FALSE
	switch(options[choice])
		if("credit")
			if(!person.cy_benn_credit_enabled)
				var/terms = "При нехватке средств спишется весь доступный остаток, минимум 10% цены. Долг погашается из следующих поступлений."
				if(company.has_edict("benn_installment"))
					terms += " Бэнь ×[member ? 1.2 : 1.5]."
				if(company.has_edict("benn_credit"))
					terms += " Другие автоматы ×[member ? 1.5 : 2]."
				if(tgui_alert(customer, terms, "Рассрочка", list("Включить", "Отмена")) != "Включить" || !cy_benn_ready(customer, company, "corporate_subscription") || customer.mind != person)
					return FALSE
			person.cy_benn_credit_enabled = !person.cy_benn_credit_enabled
			return TRUE
		if("invest")
			var/amount = tgui_input_number(customer, "15% за игровые сутки. Вклад заблокирован до конвертации в метасредства.", "Бэнь", 1, payer.account_balance, 1)
			if(cy_benn_ready(customer, company, "benn_investment") && person.city_passport?.cy_invest(customer, amount))
				to_chat(customer, span_notice("На вкладе [person.city_passport.cy_deposit] кр."))
				return TRUE
		if("experience")
			if(person.cy_sell_level(customer, company))
				return TRUE
			to_chat(customer, span_warning("Нужны заработанный в раунде уровень, его опыт и свободное очко характеристики."))
		if("chip")
			if(person.cy_rented_perk)
				person.cy_rented_perk = null
				person.cy_rent_until = 0
				return TRUE
			var/list/perks = list()
			for(var/path in GLOB.skill_types)
				var/datum/skill/skill = SSskills.all_skills[path]
				if(skill?.skill_kind != CHARACTER_SKILL_KIND_PROFESSIONAL)
					continue
				for(var/index in 1 to length(skill.perks))
					var/datum/skill_perk/perk = skill.get_perk(index)
					if(perk?.max_rank == 4 && perk.get_rank(person) < 4)
						perks["[skill.name] · [perk.name]"] = perk
			var/selection = tgui_input_list(customer, "Ранг 4. Автопродление раз в игровые сутки до отмены или нехватки денег.", "Прокат", perks)
			if(!selection || person.cy_rented_perk || customer.mind != person || !cy_benn_ready(customer, company, "benn_chip"))
				return FALSE
			person.cy_rented_perk = perks[selection]
			person.cy_renew_perk(person.cy_rented_perk)
			return !!person.cy_rented_perk
		if("body")
			return !!company.cy_benn_body(customer)
	return FALSE

/datum/cyberpunk_corporation/proc/cy_benn_body(mob/living/carbon/human/original)
	if(!istype(original) || !original.dna || !is_subscribed(original) || !has_edict("benn_body") || !cy_edict_charge(original, 3000))
		return null
	var/mob/living/carbon/human/shell = cy_benn_copy(original, get_turf(original))
	// No mind, equipment or installed cyberware is copied to the empty carrier.
	var/obj/item/organ/brain/brain = shell.get_organ_slot(ORGAN_SLOT_BRAIN)
	if(brain)
		brain.Remove(shell, special = TRUE, movement_flags = NO_ID_TRANSFER)
		qdel(brain)
	shell.death()
	return shell

/proc/cy_benn_memory_notice(mob/living/hacker, mob/living/carbon/patient, network)
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(!company?.has_edict("benn_memory") || !company.is_subscribed(patient))
		return
	to_chat(patient, span_userdanger("Бэнь · попытка доступа к памяти. [cp13_intrusion_origin(hacker, network)]"))

/proc/cy_benn_firewall(mob/living/attacker, atom/endpoint)
	var/datum/cyberpunk_corporation/company = cy_benn()
	if(!attacker || !endpoint || !company?.has_edict("benn_firewall"))
		return
	var/mob/living/victim = endpoint
	if(istype(endpoint, /obj/item/organ))
		var/obj/item/organ/implant = endpoint
		victim = implant.owner
	if(istype(victim) && victim != attacker && company.is_subscribed(victim))
		attacker.adjust_chromity_overheat(10)
		return
	if(ismachinery(endpoint))
		var/obj/machinery/device = endpoint
		if(SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(get_cyberspace_manufacturer(device)) == CYBERPUNK_CORP_BENN)
			attacker.adjust_chromity_overheat(5)
			return
		for(var/datum/cyberpunk_machine_module/module as anything in device.cyberpunk_machine_modules)
			if(SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(module.corp_manufacturer) == CYBERPUNK_CORP_BENN)
				attacker.adjust_chromity_overheat(5)
				return

/proc/cy_benn_copy(mob/living/carbon/human/original, atom/destination)
	var/mob/living/carbon/human/shell = new(destination)
	// Some bodies have reserved but unpopulated gene slots. Keep the new
	// body's natural set in that case, as domutcheck expects mutation paths.
	var/list/genes = original.dna.mutation_index
	for(var/gene in genes)
		if(!ispath(gene, /datum/mutation))
			genes = null
			break
	shell.hardset_dna(original.dna.unique_identity, genes, original.dna.default_mutation_genes, original.real_name, original.dna.blood_type, original.dna.species, original.dna.features.Copy())
	shell.real_name = original.real_name
	shell.update_name()
	return shell

/// Four separate capsules belong to the same Nest. The project core owns their lifetime.
/datum/cyberpunk_corporation
	var/list/cy_dragon_pods = list()

/datum/cyberpunk_corporation/proc/cy_dragon_service(mob/living/user)
	if(id != CYBERPUNK_CORP_BENN || !cy_project_client(user))
		return FALSE
	var/obj/machinery/cy_dragon_pod/nearest
	for(var/datum/weakref/pod_ref as anything in cy_dragon_pods)
		var/obj/machinery/cy_dragon_pod/pod = pod_ref.resolve()
		if(!pod)
			continue
		if(pod.projection == user)
			return pod.recall(user)
		if(pod.is_operational && pod.state_open && (!nearest || pod.Adjacent(user)))
			nearest = pod
	if(!nearest)
		to_chat(user, span_warning("В Гнезде Дракона нет свободных работающих капсул."))
		return FALSE
	if(nearest.Adjacent(user))
		return nearest.offer(user)
	to_chat(user, span_notice("Свободная капсула — [get_area(nearest)], [nearest.x], [nearest.y], ярус [nearest.z]. Подойдите и перетащите себя на неё."))
	return TRUE

/obj/machinery/cy_dragon_pod
	name = "капсула «Гнездо Дракона»"
	desc = "Погружение в Сеть или временный перенос в клона. Перетащите себя на свободную капсулу. Нажмите на занятую, чтобы извлечь оригинал."
	icon = 'icons/obj/machines/sleeper.dmi'
	icon_state = "sleeper-open"
	density = FALSE
	anchored = TRUE
	state_open = TRUE
	obj_flags = BLOCKS_CONSTRUCTION
	interaction_flags_mouse_drop = NEED_DEXTERITY
	active_power_usage = BASE_MACHINE_ACTIVE_CONSUMPTION * 3
	var/datum/weakref/company_ref
	/// In clone mode the original stays inside. In digital mode the original is dead
	/// and the session uses an unequipped, contained carrier for the single mind.
	var/mob/living/carbon/human/projection
	var/datum/weakref/pilot
	var/datum/weakref/transferred_chip
	var/datum/action/cy_dragon_return/recall_action
	var/digital = FALSE
	var/transition = FALSE
	var/generation = 0

/obj/machinery/cy_dragon_pod/Initialize(mapload, datum/cyberpunk_corporation/company)
	. = ..()
	if(company)
		company_ref = WEAKREF(company)
		company.cy_dragon_pods |= WEAKREF(src)

/obj/machinery/cy_dragon_pod/Destroy(force)
	var/datum/cyberpunk_corporation/company = company_ref?.resolve()
	if(company)
		company.cy_dragon_pods -= weak_reference
	disengage()
	company_ref = null
	return ..()

/obj/machinery/cy_dragon_pod/update_icon_state()
	icon_state = state_open ? "sleeper-open" : "sleeper"
	return ..()

/obj/machinery/cy_dragon_pod/on_set_is_operational(old_value)
	. = ..()
	if(!is_operational)
		disengage()

/obj/machinery/cy_dragon_pod/Exited(atom/movable/gone, direction)
	if(gone == occupant && !transition)
		disengage()
	return ..()

/obj/machinery/cy_dragon_pod/container_resist_act(mob/living/user)
	if(user == occupant)
		if(digital)
			return recall(user)
		return disengage()

/obj/machinery/cy_dragon_pod/mouse_drop_receive(atom/target, mob/user, params)
	if(target == user && ishuman(user))
		return offer(user)

/obj/machinery/cy_dragon_pod/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || transition || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return
	if(state_open)
		return offer(user)
	if(digital)
		balloon_alert(user, "активен якорь энграммы")
		return TRUE
	var/ticket = generation
	if(tgui_alert(user, "Извлечь оригинал? Сознание вернётся в него, а временный клон исчезнет.", name, list("Извлечь", "Отмена")) == "Извлечь" && !QDELETED(src) && !QDELETED(user) && user.can_perform_action(src, FORBID_TELEKINESIS_REACH) && ticket == generation && !digital)
		disengage()
	return TRUE

/obj/machinery/cy_dragon_pod/proc/eligible(mob/living/carbon/human/person)
	var/datum/cyberpunk_corporation/company = company_ref?.resolve()
	if(!istype(person) || QDELETED(person) || !is_operational || !person.dna || !person.mind || !company?.cy_project_client(person))
		return FALSE
	if(person.remote_control || person.cyberspace_session || person.engram_link || person.get_neural_interface()?.engram_chip || world.time < person.cyberspace_transition_blocked_until)
		return FALSE
	for(var/datum/weakref/pod_ref as anything in company.cy_dragon_pods)
		var/obj/machinery/cy_dragon_pod/pod = pod_ref.resolve()
		if(pod?.pilot?.resolve() == person.mind)
			return FALSE
	return TRUE

/obj/machinery/cy_dragon_pod/proc/board(mob/living/carbon/human/person)
	if(transition || !state_open || occupant || !istype(person) || !isturf(person.loc) || !Adjacent(person) || !person.can_perform_action(src, FORBID_TELEKINESIS_REACH) || person.buckled || person.has_buckled_mobs() || !eligible(person))
		return FALSE
	generation++
	close_machine(person)
	if(occupant != person || person.loc != src)
		disengage()
		return FALSE
	update_use_power(ACTIVE_POWER_USE)
	return TRUE

/obj/machinery/cy_dragon_pod/proc/offer(mob/living/user)
	if(!board(user))
		balloon_alert(user, "проверьте подписку и нейроканал")
		return FALSE
	var/ticket = generation
	var/choice = tgui_alert(user, "При цифровизации исходное тело погибнет, а вы станете энграммой. При временном погружении оригинал останется в стазисе, пока вы управляете клоном.", name, list("Цифровизация", "Временный клон", "Выйти"))
	if(QDELETED(src) || ticket != generation || occupant != user)
		return FALSE
	if(choice == "Цифровизация")
		if(tgui_alert(user, "Необратимо умертвить оригинал и перенести сознание в Сеть?", name, list("Отмена", "Подтвердить смерть")) != "Подтвердить смерть")
			choice = null
	if(QDELETED(src) || ticket != generation || occupant != user)
		return FALSE
	if(choice in list("Цифровизация", "Временный клон"))
		if(immerse(user, choice == "Цифровизация"))
			return TRUE
	disengage()
	return FALSE

/// Every transfer moves the existing mind. Never copy a key, inventory or bank balance.
/obj/machinery/cy_dragon_pod/proc/move_pilot(datum/mind/identity, mob/living/destination)
	var/datum/weakref/original = identity.original_character
	identity.transfer_to(destination)
	identity.original_character = original

/obj/machinery/cy_dragon_pod/proc/immerse(mob/living/carbon/human/person, digitize)
	if(transition || projection || occupant != person || person.loc != src || !eligible(person))
		return FALSE
	transition = TRUE
	var/datum/mind/identity = person.mind
	projection = cy_benn_copy(person, digitize ? src : get_turf(src))
	if(QDELETED(projection) || projection.stat != CONSCIOUS || projection.mind)
		QDEL_NULL(projection)
		transition = FALSE
		return FALSE
	pilot = WEAKREF(identity)
	digital = digitize
	move_pilot(identity, projection)
	if(digital)
		// Commit the death only after the network actually accepts the engram.
		if(!projection.start_cyberspace_session(CYBERSPACE_MODE_ENGRAM, src))
			move_pilot(identity, person)
			QDEL_NULL(projection)
			digital = FALSE
			pilot = null
			transition = FALSE
			return FALSE
		set_occupant(projection)
		RegisterSignal(projection.cyberspace_session, COMSIG_QDELETING, PROC_REF(on_projection_ended))
		ADD_TRAIT(projection, TRAIT_NOBREATH, REF(src))
		ADD_TRAIT(projection, TRAIT_NOHUNGER, REF(src))
		person.forceMove(get_turf(src))
		person.death()
		to_chat(projection, span_notice("Оригинал погиб. Для создания тела вернитесь к капсуле в Сети и нажмите «Создать тело»."))
	else
		person.apply_status_effect(/datum/status_effect/grouped/stasis, REF(src))
		RegisterSignals(person, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(on_body_lost))
		to_chat(projection, span_notice("Вы во временном клоне. Извлечение оригинала из стазиса вернёт сознание. Вещи клона останутся на месте."))
	RegisterSignals(projection, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED), PROC_REF(on_body_lost))
	recall_action = new(src)
	if(digital)
		recall_action.name = "Создать тело"
		recall_action.desc = "Завершить цифровизацию в капсуле и обрести новое тело."
	recall_action.Grant(projection)
	transition = FALSE
	return TRUE

/obj/machinery/cy_dragon_pod/proc/on_projection_ended(datum/cyberspace_session/session)
	SIGNAL_HANDLER
	var/obj/item/cyberspace_engram_chip/chip = session.get_engram_anchor()
	if(istype(chip))
		transferred_chip = WEAKREF(chip)

/obj/machinery/cy_dragon_pod/proc/on_body_lost()
	SIGNAL_HANDLER
	disengage()

/obj/machinery/cy_dragon_pod/proc/recall(mob/living/user)
	if(transition || !user || user != projection || user.mind != pilot?.resolve() || user.engram_link)
		return FALSE
	if(!digital)
		return disengage()
	var/datum/cyberspace_session/session = user.cyberspace_session
	var/obj/item/cyberspace_engram_chip/chip = transferred_chip?.resolve()
	if((chip && chip.bound_mind_ref == pilot) || (session && (session.uplink_shell || (!session.free_engram && session.get_engram_anchor() != src) || !session.can_return_to_body())))
		to_chat(user, span_warning("Вернитесь к капсуле в Сети. Освободитесь от чужого якоря, если энграмма перенесена."))
		return FALSE
	return disengage(TRUE)

/obj/machinery/cy_dragon_pod/proc/disengage(materialize = FALSE)
	if(transition || (state_open && !projection && !occupant))
		return FALSE
	transition = TRUE
	generation++
	var/mob/living/carbon/human/body = occupant
	var/datum/mind/identity = pilot?.resolve()
	QDEL_NULL(recall_action)
	if(projection)
		UnregisterSignal(projection, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED))
		var/datum/cyberspace_session/session = projection.cyberspace_session
		if(digital)
			REMOVE_TRAIT(projection, TRAIT_NOBREATH, REF(src))
			REMOVE_TRAIT(projection, TRAIT_NOHUNGER, REF(src))
			if(session)
				UnregisterSignal(session, COMSIG_QDELETING)
			if(session && (QDELETED(projection) || projection.stat == DEAD))
				session.end_session(FALSE)
			else if(!materialize && session && session.engram_anchor_ref == weak_reference)
				session.on_engram_anchor_destroyed(src, power_loss = !is_operational)
			else if(materialize)
				session?.end_session(FALSE)
				identity?.set_original_character(projection)
				identity?.city_passport?.cy_dragon_rebind(projection)
				to_chat(projection, span_notice("Новое тело готово. Подписки и обязательства сохраняются."))
		else
			if(body)
				UnregisterSignal(body, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
				body.remove_status_effect(/datum/status_effect/grouped/stasis, REF(src))
			if(!QDELETED(body) && body.stat != DEAD && !body.mind && identity)
				projection.engram_link?.disconnect_host()
				session?.end_session(FALSE)
				if(identity.current == projection)
					move_pilot(identity, body)
					to_chat(body, span_notice("Сознание вернулось в оригинал."))
			if(identity && identity.current == projection && (QDELETED(body) || body.stat == DEAD))
				identity.set_original_character(projection)
				identity.city_passport?.cy_dragon_rebind(projection)
			if(!projection.mind && !QDELETED(projection))
				projection.drop_everything(force = TRUE)
				QDEL_IN(projection, 1)
	projection = null
	transferred_chip = null
	pilot = null
	digital = FALSE
	set_occupant(null)
	if(body && !QDELETED(body) && body.loc == src)
		body.forceMove(get_turf(src))
	if(!QDELETED(src))
		open_machine(drop = FALSE)
		update_use_power(IDLE_POWER_USE)
	transition = FALSE
	return TRUE

/datum/action/cy_dragon_return
	name = "Вернуться в оригинал"
	desc = "Извлечь оригинал из капсулы. Клон исчезнет, а его вещи останутся на месте."
	button_icon = 'icons/obj/devices/circuitry_n_data.dmi'
	button_icon_state = "datadisk1"
	check_flags = AB_CHECK_CONSCIOUS

/datum/action/cy_dragon_return/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return FALSE
	var/obj/machinery/cy_dragon_pod/pod = target
	return pod?.recall(owner)

/// Retain the same profile and bank. A newly embodied player still has the
/// ordinary round-end grace period after death, with no second starter grant.
/datum/cp13_passport/proc/cy_dragon_rebind(mob/living/carbon/human/carrier)
	if(settled || QDELETED(carrier) || carrier.mind?.city_passport != src || carrier.stat == DEAD)
		return
	var/mob/living/previous = subject?.resolve()
	if(previous)
		UnregisterSignal(previous, list(COMSIG_LIVING_DEATH, COMSIG_LIVING_REVIVE))
		if(previous != carrier && ishuman(previous))
			var/mob/living/carbon/human/old_body = previous
			QDEL_NULL(old_body.cp13_recovery)
	subject = WEAKREF(carrier)
	RegisterSignal(carrier, COMSIG_LIVING_DEATH, PROC_REF(mark_death))
	RegisterSignal(carrier, COMSIG_LIVING_REVIVE, PROC_REF(mark_revival))
	died = FALSE
	revived_at = world.time
