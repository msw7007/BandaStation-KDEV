//CYBERPUNK CORPORATIONS - Ryaznov edicts.
/proc/cyberpunk_ryaznov_edicts()
	return list(
		list("id" = "ryaznov_tech_contract", "name" = "Tech Contract", "level" = 1, "description" = "Citizens and businesses may sign Ryaznov service contracts."),
		list("id" = "ryaznov_self_diagnostics", "name" = "Self-Diagnostics", "level" = 1, "description" = "Repairs, construction, and Ryaznov purchases generate engineering data."),
		list("id" = "ryaznov_supply_cert", "name" = "Supply Certification", "level" = 1, "description" = "Ryaznov vending and service terminals use larger industrial stocks."),
		list("id" = "ryaznov_industrial_analysis", "name" = "Industrial Analysis", "level" = 2, "description" = "Ryaznov terminals can report structural, machine, and power state."),
		list("id" = "ryaznov_route_registry", "name" = "Реестр обломков", "level" = 2, "description" = "Продажа, анализ и переработка обломков дают инженерные данные."),
		list("id" = "ryaznov_energy_supply", "name" = "Energy Supply", "level" = 2, "description" = "Ryaznov vendors stock cells and charging supplies; chargers on Ryaznov property work faster."),
		list("id" = "ryaznov_tech_tracking", "name" = "Tech Tracking", "level" = 3, "description" = "Ryaznov infrastructure can track damaged structures and machines."),
		list("id" = "ryaznov_salvage_program", "name" = "Salvage Program", "level" = 3, "description" = "Recycling and heavy wreck analysis yield research data. A Ryaznov recycler fitted with a salvage routing matrix can convert reclaimed glass into diamond."),
		list("id" = "ryaznov_overload_loop", "name" = "Overload Loop", "level" = 3, "description" = "Ryaznov offensive demons can add heat, impact, or shield pressure."),
		list("id" = "ryaznov_field_support", "name" = "Field Support", "level" = 4, "description" = "Ryaznov terminals may provide paid field repair support."),
		list("id" = "ryaznov_blueprint_tuning", "name" = "Blueprint Tuning", "level" = 4, "description" = "Construction and reinforcement work faster on Ryaznov property."),
		list("id" = "ryaznov_power_tuning", "name" = "Power Tuning", "level" = 4, "description" = "Power and shield infrastructure works better on Ryaznov property."),
		list("id" = "ryaznov_tech_observation", "name" = "Tech Observation", "level" = 5, "description" = "Ryaznov terminals can dispatch paid repair drones."),
		list("id" = "ryaznov_blueprint_archive", "name" = "Blueprint Archive", "level" = 5, "description" = "Repair, recycling, and heavy tech work scan foreign technologies."),
		list("id" = "ryaznov_shield_guardians", "name" = "Shield Guardians", "level" = 5, "description" = "Threats near Ryaznov infrastructure can trigger shield and turret drones.")
	)

/proc/cy_ryaznov_directives()
	return list(
		list("id" = "ryaznov_arsenal", "level" = 1, "branch" = "Вооружение", "name" = "Арсенал", "description" = "Подписчики могут разложить рабочий стол. На нём установка и снятие модулей занимают вдвое меньше времени."),
		list("id" = "ryaznov_scrap", "level" = 1, "branch" = "Робототехника", "name" = "Мусорщики", "description" = "Сдавайте остатки мехов, синтов, дронов и роботизированные конечности по экспортной цене. Подписчику доплачивают 25%, корпорация получает очки исследований."),
		list("id" = "ryaznov_charge", "level" = 1, "branch" = "Электроснабжение", "name" = "Энергостанции", "description" = "Зарядка батарей, МОДов, КПБ и боргов стоит 15 кр., с подпиской — 5 кр."),
		list("id" = "ryaznov_guard", "level" = 1, "branch" = "Охрана", "name" = "Защита", "description" = "При тревоге в подключённом предприятии терминал выпускает одного дрона, который оглушает посторонних. Кнопка тревоги общая с Бэнь."),
		list("id" = "ryaznov_reload", "level" = 2, "branch" = "Вооружение", "name" = "Автопополнение", "description" = "Подписчик может перезарядить оружие в автомате и получить три запасных магазина по цене ×1,1."),
		list("id" = "ryaznov_ramp", "level" = 2, "branch" = "Робототехника", "name" = "Сетевая автономия", "description" = "Выдвижная рампа обслуживает МОДы, риги и мехи. На ней можно ремонтировать технику и менять модули."),
		list("id" = "ryaznov_backup", "level" = 2, "branch" = "Электроснабжение", "name" = "Резервное питание", "description" = "В автомат можно купить 1 000 кДж для временного питания сети."),
		list("id" = "ryaznov_turrets", "level" = 2, "branch" = "Охрана", "name" = "Частная собственность", "description" = "По тревоге автоматы предприятия разворачивают турели на 50 выстрелов, с подпиской ещё и на 8 ракет. Перезарядка занимает минуту."),
		list("id" = "ryaznov_repair", "level" = 3, "branch" = "Вооружение", "name" = "Автоинженер", "description" = "Автомат восстанавливает по 10 ед. прочности в секунду за 5 кр."),
		list("id" = "ryaznov_evac", "level" = 3, "branch" = "Робототехника", "name" = "Эвакуация", "description" = "При нулевой прочности модуль Рязнова эвакуирует мех или костюм вместе с пилотом к ремонтному депо."),
		list("id" = "ryaznov_circuit", "level" = 3, "branch" = "Электроснабжение", "name" = "Защитный контур", "description" = "Раз в минуту автомат проверяет подключённые линии и отправляет ремонтного дрона к повреждению."),
		list("id" = "ryaznov_coils", "level" = 3, "branch" = "Охрана", "name" = "Катушки", "description" = "Во время тревоги автоматы Рязнова на территории предприятия бьют током при касании."),
	)

/// Both providers share a single alarm. Contracts belong to the current owner, not to the terminal.
/datum/cyberpunk_business
	var/list/cy_guard_contracts = list()
	var/datum/cy_business_alarm/cy_alarm

/datum/cyberpunk_corporation/proc/cy_security_services(mob/living/user)
	if(!cy_guard_enabled() || QDELETED(user))
		return FALSE
	var/list/options = list()
	for(var/business_id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/shop = SScyberpunk_property.cyberpunk_businesses[business_id]
		if(shop?.is_owner(user) && !QDELETED(shop.terminal))
			options["[shop.name] №[shop.id]"] = shop
	if(!length(options))
		to_chat(user, span_notice("Для подключения охраны нужно владеть предприятием с терминалом."))
		return FALSE
	var/selected = length(options) == 1 ? options[1] : tgui_input_list(user, "Выберите предприятие", "Охрана", options)
	var/datum/cyberpunk_business/shop = options[selected]
	if(QDELETED(shop) || !shop.is_owner(user))
		return FALSE
	var/joined = shop.cy_guard_contracts[id] == shop.owner_character_key
	var/list/choices = list()
	if(shop.cy_alarm)
		choices += "Снять тревогу"
	else
		choices += joined ? "Отключить охрану" : "Подключить охрану"
		if(shop.cy_guard_provider(CYBERPUNK_CORP_BENN) || shop.cy_guard_provider(CYBERPUNK_CORP_RYAZNOV))
			choices += "Объявить тревогу"
	var/choice = tgui_input_list(user, "[shop.name] · [name]. Тревога общая для обеих служб. Под огонь попадут все посторонние, включая гостей.", "Охрана предприятия", choices)
	if(!choice || QDELETED(user) || HAS_TRAIT(user, TRAIT_INCAPACITATED) || QDELETED(shop) || !shop.is_owner(user) || QDELETED(shop.terminal) || !cy_guard_enabled())
		return FALSE
	if(choice == "Снять тревогу")
		if(shop.cy_alarm)
			qdel(shop.cy_alarm)
			shop.add_history("Владелец снял тревогу.")
		return TRUE
	if(shop.cy_alarm)
		return FALSE
	switch(choice)
		if("Подключить охрану")
			shop.cy_guard_contracts[id] = shop.owner_character_key
			shop.add_history("Подключена охрана [name].")
		if("Отключить охрану")
			shop.cy_guard_contracts -= id
			shop.add_history("Отключена охрана [name].")
		if("Объявить тревогу")
			if(!shop.cy_raise_alarm(user))
				to_chat(user, span_warning("Охрана недоступна. Проверьте подключение и питание терминала."))
				return FALSE
	to_chat(user, span_notice("[shop.name] — [shop.history[length(shop.history)]]"))
	return TRUE

/datum/cyberpunk_corporation/proc/cy_guard_enabled()
	return (id == CYBERPUNK_CORP_BENN && has_edict("benn_guard")) || (id == CYBERPUNK_CORP_RYAZNOV && has_edict("ryaznov_guard"))

/datum/cyberpunk_business/proc/cy_guard_provider(company_id)
	if(!owner_character_key || cy_guard_contracts[company_id] != owner_character_key)
		return null
	var/datum/cyberpunk_corporation/provider = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
	return provider?.cy_guard_enabled() ? provider : null

/datum/cyberpunk_business/proc/cy_raise_alarm(mob/living/user)
	if(cy_alarm || !is_owner(user) || !terminal?.is_operational || !get_business_area())
		return FALSE
	var/datum/cyberpunk_corporation/benn = cy_guard_provider(CYBERPUNK_CORP_BENN)
	var/datum/cyberpunk_corporation/ryaznov = cy_guard_provider(CYBERPUNK_CORP_RYAZNOV)
	if(!benn && !ryaznov)
		return FALSE
	cy_alarm = new(src, benn, ryaznov, user.get_bank_account())
	add_history("Объявлена тревога.")
	cy_alarm.activate()
	return TRUE

/datum/cyberpunk_business/proc/cy_guard_member(mob/living/person)
	if(is_owner(person))
		return TRUE
	var/key = SSeconomy.get_cyberpunk_contract_participant_key(person, person.get_bank_account())
	return !!(key && employees[key])

/// Only active alarms have a timer. No polling of idle businesses or city-wide mob scans.
/datum/cy_business_alarm
	var/datum/cyberpunk_business/shop
	var/datum/cyberpunk_corporation/benn
	var/datum/cyberpunk_corporation/ryaznov
	var/datum/bank_account/recipient
	var/owner_key
	var/area/premises
	var/obj/structure/cy_guard_drone/drone
	var/list/devices = list()
	var/list/sheltered = list()
	var/list/tiles
	var/compensation_at
	var/response_closed = FALSE
	var/next_stun = 0

/datum/cy_business_alarm/New(datum/cyberpunk_business/business, datum/cyberpunk_corporation/network, datum/cyberpunk_corporation/industry, datum/bank_account/account)
	. = ..()
	shop = business
	benn = network
	ryaznov = industry
	recipient = account
	owner_key = business.owner_character_key
	premises = business.get_business_area()
	// Unzoned businesses can occupy part of a city street. Never arm the whole street.
	if(cyberpunk_is_business_area(premises))
		tiles = business.get_business_turfs()
	else
		tiles = list()
		for(var/turf/tile in range(8, business.terminal))
			if(get_area(tile) == premises)
				tiles += tile
	compensation_at = world.time + 3 MINUTES
	RegisterSignal(business, COMSIG_QDELETING, PROC_REF(disarm))
	RegisterSignal(business.terminal, COMSIG_QDELETING, PROC_REF(disarm))

/datum/cy_business_alarm/proc/activate()
	if(benn)
		benn.broadcast_corporate_alert("ТРЕВОГА! [shop.name], [premises.name] ([shop.terminal.x], [shop.terminal.y]). Группа реагирования, прибудьте за 3 минуты.", shop.terminal)
	if(ryaznov)
		drone = new(get_turf(shop.terminal))
		shop.terminal.visible_message(span_warning("[shop.terminal] выпускает охранного дрона!"))
	pulse()

/datum/cy_business_alarm/proc/disarm()
	SIGNAL_HANDLER
	qdel(src)

/datum/cy_business_alarm/Destroy()
	if(shop?.cy_alarm == src)
		shop.cy_alarm = null
	for(var/obj/machinery/device as anything in devices.Copy())
		disengage(device)
	QDEL_NULL(drone)
	shop = null
	benn = null
	ryaznov = null
	recipient = null
	tiles = null
	premises = null
	return ..()

/datum/cy_business_alarm/proc/settle_response(arrived)
	if(!benn || response_closed)
		return
	if(arrived)
		response_closed = TRUE
		shop.add_history("Сотрудник Бэнь прибыл на объект.")
		return
	if(world.time < compensation_at || QDELETED(recipient))
		return
	var/datum/bank_account/payer = benn.get_account()
	var/subscribed = !!benn.subscribers[owner_key]
	var/amount = benn.get_subscription_cost() * (subscribed ? 1 : 2)
	if(!payer || payer.account_balance < amount)
		response_closed = TRUE
		return
	if(!recipient.transfer_money(payer, amount, "Бэнь — просрочка вызова [shop.name]"))
		return
	shop.add_history("Бэнь выплатила владельцу [amount] кр. за просрочку.")
	compensation_at = world.time + 1 MINUTES
	response_closed = !subscribed

/obj/structure/cy_guard_drone
	name = "охранный дрон Рязнова"
	icon = 'icons/mob/silicon/aibots.dmi'
	icon_state = "mining_drone"
	density = FALSE
	anchored = TRUE
	max_integrity = 50
	move_resist = INFINITY

/datum/cy_business_alarm/proc/drone_patrol(list/intruders)
	if(QDELETED(drone) || !length(intruders) || !shop.terminal.is_operational)
		return
	var/mob/living/nearest
	for(var/mob/living/target as anything in intruders)
		if(!nearest || get_dist(drone, target) < get_dist(drone, nearest))
			nearest = target
	var/turf/destination = get_step_towards(drone, nearest)
	if(destination && get_area(destination) == premises && get_dist(drone, nearest) > 1)
		drone.Move(destination, get_dir(drone, destination))
	if(world.time < next_stun)
		return
	for(var/mob/living/target in view(3, drone))
		if(target in intruders)
			target.Stun(2 SECONDS)
			drone.Beam(target, icon_state = "lightning", time = 3)
			next_stun = world.time + 5 SECONDS

/datum/cy_business_alarm/proc/source_company(obj/machinery/device)
	if(!device.is_operational || !device.anchored || get_area(device) != premises)
		return null
	if(istype(device, /obj/machinery/vending))
		var/obj/machinery/vending/vendor = device
		if(vendor.cyberpunk_business_id && vendor.cyberpunk_business_id != shop.id)
			return null
	for(var/datum/cyberpunk_machine_module/module as anything in device.cyberpunk_machine_modules)
		// Business stock buses inherit Ryaznov as manufacturer. Only a provider chip arms a vendor.
		if(istype(device, /obj/machinery/vending) && !istype(module, /datum/cyberpunk_machine_module/corporate_vending_bus))
			continue
		if(!module.corp_manufacturer)
			continue
		var/company_id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(module.corp_manufacturer)
		if(benn && company_id == CYBERPUNK_CORP_BENN)
			return benn
		if(ryaznov && company_id == CYBERPUNK_CORP_RYAZNOV && istype(device, /obj/machinery/vending))
			return ryaznov
	return null

/datum/cy_business_alarm/proc/engage(obj/machinery/device, datum/cyberpunk_corporation/provider)
	devices[device] = provider
	RegisterSignal(device, COMSIG_QDELETING, PROC_REF(disengage))
	if(!istype(device, /obj/machinery/vending))
		return
	if(provider == benn)
		RegisterSignal(device, COMSIG_MOUSEDROPPED_ONTO, PROC_REF(take_cover))
	else
		RegisterSignals(device, list(COMSIG_ATOM_ATTACK_HAND, COMSIG_ATOM_ATTACK_HAND_SECONDARY, COMSIG_ATOM_BUMPED), PROC_REF(shock))
		if(ryaznov.has_edict("ryaznov_turrets"))
			var/mutable_appearance/turret = mutable_appearance('icons/obj/weapons/turrets.dmi', "standard_lethal")
			turret.pixel_y = 16
			device.add_overlay(turret)
			turret_overlays[device] = turret

/datum/cy_business_alarm/var/list/turret_overlays = list()

/datum/cy_business_alarm/proc/disengage(obj/machinery/device)
	SIGNAL_HANDLER
	release(device)
	if(turret_overlays[device])
		device.cut_overlay(turret_overlays[device])
		turret_overlays -= device
	UnregisterSignal(device, list(COMSIG_QDELETING, COMSIG_MOUSEDROPPED_ONTO, COMSIG_ATOM_ATTACK_HAND, COMSIG_ATOM_ATTACK_HAND_SECONDARY, COMSIG_ATOM_BUMPED))
	devices -= device

/datum/cy_business_alarm/proc/shock(obj/machinery/device, mob/living/user)
	SIGNAL_HANDLER
	if(!istype(user) || !user.Adjacent(device) || !ryaznov?.has_edict("ryaznov_coils") || source_company(device) != ryaznov)
		return
	user.electrocute_act(12, device)
	// A secondary hand attack otherwise falls through to a second, primary contact.
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/cy_business_alarm/proc/take_cover(obj/machinery/device, atom/movable/dragged, mob/living/user)
	SIGNAL_HANDLER
	if(!istype(user) || user != dragged || !isturf(user.loc) || HAS_TRAIT(user, TRAIT_INCAPACITATED) || user.buckled || !user.Adjacent(device))
		return
	if(!benn?.has_edict("benn_shelter") || source_company(device) != benn || !shop.cy_guard_member(user))
		return
	if(sheltered[device])
		to_chat(user, span_warning("Убежище уже занято."))
		return COMPONENT_CANCEL_MOUSEDROPPED_ONTO
	if(user.forceMove(device))
		sheltered[device] = user
		RegisterSignal(user, COMSIG_LIVING_RESIST, PROC_REF(leave_shelter))
		RegisterSignals(user, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(clear_shelter))
		to_chat(user, span_notice("Вы укрылись в автомате. Чтобы выйти, нажмите «Сопротивляться»."))
	return COMPONENT_CANCEL_MOUSEDROPPED_ONTO

/datum/cy_business_alarm/proc/leave_shelter(mob/living/user)
	SIGNAL_HANDLER
	release(user.loc)
	return COMPONENT_BLOCK_RESIST

/datum/cy_business_alarm/proc/clear_shelter(mob/living/user)
	SIGNAL_HANDLER
	for(var/obj/machinery/device as anything in sheltered)
		if(sheltered[device] == user)
			sheltered -= device
			break
	UnregisterSignal(user, list(COMSIG_LIVING_RESIST, COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))

/datum/cy_business_alarm/proc/release(obj/machinery/device)
	var/mob/living/person = sheltered[device]
	if(!person)
		return
	clear_shelter(person)
	if(!QDELETED(person) && person.loc == device)
		var/turf/destination = get_turf(device) || get_turf(shop.terminal)
		if(destination)
			person.forceMove(destination)

/datum/cy_business_alarm/proc/operate_shelter(obj/machinery/device, subscribed)
	var/mob/living/person = sheltered[device]
	if(!person)
		return
	if(person.stat == DEAD || !benn.has_edict("benn_shelter") || !shop.cy_guard_member(person))
		release(device)
	else if(subscribed && person.health < 0)
		person.heal_ordered_damage(min(5, -person.health), list(OXY, TOX, BRUTE, BURN))

/// The magazine and reload deadline travel with the machine. Switching the alarm off cannot refill it.
/obj/machinery/vending
	var/cy_guard_rounds = 50
	var/cy_guard_rockets = 8
	var/cy_guard_reload_at = 0
	var/cy_guard_next_missile = 0
	var/cy_guard_next_shot = 0

/obj/machinery/vending/proc/cy_guard_fire(list/intruders, list/staff, rockets_enabled)
	if(cy_guard_reload_at)
		if(world.time < cy_guard_reload_at)
			return
		cy_guard_rounds = 50
		cy_guard_rockets = 8
		cy_guard_reload_at = 0
	if(world.time < cy_guard_next_shot || !length(intruders))
		return
	for(var/mob/living/target in view(6, src))
		if(!(target in intruders))
			continue
		fire_projectile(/obj/projectile/bullet/c9mm, target, 'sound/items/weapons/gun/pistol/shot.ogg', src, staff)
		cy_guard_rounds--
		cy_guard_next_shot = world.time + 1 SECONDS
		if(rockets_enabled && cy_guard_rockets && world.time >= cy_guard_next_missile)
			fire_projectile(/obj/projectile/bullet/rocket/weak, target, null, src, staff)
			cy_guard_rockets--
			cy_guard_next_missile = world.time + 6 SECONDS
		if(!cy_guard_rounds)
			cy_guard_reload_at = world.time + 1 MINUTES
		break

/datum/cy_business_alarm/proc/breach(mob/living/target, subscribed)
	var/obj/item/organ/cyberimp/brain/neural_interface/implant = target.get_neural_interface()
	var/datum/cyber_ice/defense = implant?.get_ice()
	if(!defense)
		return
	if(!defense.is_breached())
		defense.apply_reserve_damage(1)
	else
		target.adjust_chromity_overheat(subscribed ? 3 : 2)

/datum/cy_business_alarm/proc/pulse()
	if(QDELETED(shop) || QDELETED(shop.terminal) || shop.owner_character_key != owner_key || shop.get_business_area() != premises)
		qdel(src)
		return
	if(!benn?.cy_guard_enabled())
		benn = null
	if(!ryaznov?.cy_guard_enabled())
		ryaznov = null
		QDEL_NULL(drone)
	if(!ryaznov && !benn)
		qdel(src)
		return
	var/list/intruders = list()
	var/list/staff = list()
	var/list/obsolete = devices.Copy()
	var/responded = FALSE
	var/network_online = FALSE
	for(var/turf/tile as anything in tiles)
		if(get_area(tile) != premises || tile.z != shop.terminal.z)
			continue
		for(var/mob/living/person in tile)
			if(person.stat == DEAD)
				continue
			if(benn && !response_closed && (benn.get_employee(person) || person.mind?.assigned_role?.get_cyberpunk_corporation_id() == benn.id))
				responded = TRUE
			if(shop.cy_guard_member(person))
				staff += person
			else
				intruders += person
		for(var/obj/machinery/device in tile)
			var/datum/cyberpunk_corporation/provider = source_company(device)
			if(!provider)
				continue
			if(provider == benn)
				network_online = TRUE
			obsolete -= device
			if(devices[device] == provider)
				continue
			if(devices[device])
				disengage(device)
			engage(device, provider)
	for(var/obj/machinery/device as anything in obsolete)
		disengage(device)
	settle_response(responded)
	drone_patrol(intruders)
	var/premium = benn && !!benn.subscribers[owner_key]
	if(network_online && benn.has_edict("benn_breach"))
		for(var/mob/living/target as anything in intruders)
			breach(target, premium)
	for(var/obj/machinery/device as anything in devices)
		if(devices[device] == benn)
			operate_shelter(device, premium)
			if(benn.has_edict("benn_whips") && length(intruders))
				for(var/mob/living/target in view(premium ? 3 : 2, device))
					if(target in intruders)
						device.Beam(target, icon_state = "lightning", time = 3)
						target.apply_damage(8, BURN)
		else if(ryaznov.has_edict("ryaznov_turrets"))
			var/obj/machinery/vending/vendor = device
			vendor.cy_guard_fire(intruders, staff, !!ryaznov.subscribers[owner_key])
	addtimer(CALLBACK(src, PROC_REF(pulse)), 1 SECONDS)

#ifdef UNIT_TESTS
/datum/unit_test/cyberpunk_business_security/Run()
	var/datum/cyberpunk_corporation/benn = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_BENN)
	var/datum/cyberpunk_corporation/ryaznov = allocate(__IMPLIED_TYPE__, CYBERPUNK_CORP_RYAZNOV)
	benn.setup_reorganized_profile()
	ryaznov.setup_reorganized_profile()
	if(benn.cy_guard_enabled() || ryaznov.cy_guard_enabled())
		return Fail("T0 must not arm a business.", __FILE__, __LINE__)
	benn.level = 4
	ryaznov.level = 3
	for(var/edict in list("benn_guard", "benn_whips", "benn_breach", "benn_shelter"))
		if(!benn.choose_edict(edict))
			return Fail("Failed to activate [edict].", __FILE__, __LINE__)
	for(var/edict in list("ryaznov_guard", "ryaznov_turrets", "ryaznov_coils"))
		if(!ryaznov.choose_edict(edict))
			return Fail("Failed to activate [edict].", __FILE__, __LINE__)
	var/turf/site = run_loc_floor_bottom_left
	var/datum/cyberpunk_business/shop = allocate(__IMPLIED_TYPE__)
	shop.legal = FALSE
	shop.terminal = allocate(/obj/machinery/computer/business_terminal, site)
	var/mob/living/carbon/human/consistent/owner = allocate(__IMPLIED_TYPE__, site)
	var/mob/living/carbon/human/consistent/guest = allocate(__IMPLIED_TYPE__, site)
	owner.real_name = "Guard Owner"
	guest.real_name = "Guard Visitor"
	shop.owner_character_key = shop.user_key(owner)
	if(!shop.cy_guard_member(owner) || shop.cy_guard_member(guest))
		return Fail("Only business staff get protection.", __FILE__, __LINE__)
	if(shop.cy_raise_alarm(guest))
		return Fail("A visitor must not raise an alarm.", __FILE__, __LINE__)
	var/datum/bank_account/wallet = benn.ensure_account()
	var/datum/bank_account/payee = allocate(__IMPLIED_TYPE__, "Guard Owner")
	var/fee = benn.get_subscription_cost()
	wallet.account_balance = fee * 5
	var/initial_balance = payee.account_balance
	var/datum/cy_business_alarm/alarm = allocate(__IMPLIED_TYPE__, shop, benn, ryaznov, payee)
	shop.cy_alarm = alarm
	alarm.settle_response(FALSE)
	if(payee.account_balance != initial_balance)
		return Fail("No compensation during the response window.", __FILE__, __LINE__)
	alarm.compensation_at = world.time
	alarm.settle_response(FALSE)
	alarm.compensation_at = world.time
	alarm.settle_response(FALSE)
	if(payee.account_balance != initial_balance + 2 * fee)
		return Fail("Non-subscribers receive double compensation once.", __FILE__, __LINE__)
	benn.subscribers[shop.owner_character_key] = owner.real_name
	alarm.response_closed = FALSE
	alarm.settle_response(FALSE)
	alarm.settle_response(FALSE)
	if(payee.account_balance != initial_balance + 3 * fee)
		return Fail("Subscribers receive one payment per minute.", __FILE__, __LINE__)
	alarm.compensation_at = world.time
	alarm.settle_response(TRUE)
	alarm.settle_response(FALSE)
	if(wallet.account_balance != 2 * fee)
		return Fail("Arrival must stop further payouts.", __FILE__, __LINE__)
	var/obj/machinery/vending/cyberpunk_corporate/ryaznov/defender = allocate(__IMPLIED_TYPE__, get_step(site, EAST))
	defender.set_is_operational(TRUE)
	if(alarm.source_company(defender) != ryaznov)
		return Fail("The industrial module must identify Ryaznov.", __FILE__, __LINE__)
	defender.cy_guard_rounds = 0
	defender.cy_guard_rockets = 0
	defender.cy_guard_reload_at = world.time + 1 MINUTES
	defender.cy_guard_fire(list(), list(), TRUE)
	if(defender.cy_guard_rounds || defender.cy_guard_rockets)
		return Fail("Do not refill a turret early.", __FILE__, __LINE__)
	defender.cy_guard_reload_at = world.time
	defender.cy_guard_fire(list(), list(), TRUE)
	if(defender.cy_guard_rounds != 50 || defender.cy_guard_rockets != 8)
		return Fail("Reload both turret magazines after one minute.", __FILE__, __LINE__)
	var/obj/machinery/vending/tool/shelter = allocate(__IMPLIED_TYPE__, get_step(site, NORTH))
	shelter.set_is_operational(TRUE)
	var/datum/cyberpunk_machine_module/business_vending_bus/stock_bus = allocate(__IMPLIED_TYPE__)
	var/datum/cyberpunk_machine_module/corporate_vending_bus/benn/chip = allocate(__IMPLIED_TYPE__)
	if(!shelter.install_cyberpunk_module(stock_bus) || alarm.source_company(shelter))
		return Fail("A stock bus alone must not grant the vendor Ryaznov defenses.", __FILE__, __LINE__)
	if(!shelter.install_cyberpunk_module(chip))
		return Fail("Failed to install a Benn partner chip.", __FILE__, __LINE__)
	if(alarm.source_company(shelter) != benn)
		return Fail("The vending module must identify the provider.", __FILE__, __LINE__)
	alarm.engage(shelter, benn)
	SEND_SIGNAL(shelter, COMSIG_MOUSEDROPPED_ONTO, guest, guest)
	if(guest.loc != site)
		return Fail("A visitor must not use a staff shelter.", __FILE__, __LINE__)
	SEND_SIGNAL(shelter, COMSIG_MOUSEDROPPED_ONTO, owner, owner)
	if(owner.loc != shelter)
		return Fail("The owner must be able to shelter by dragging.", __FILE__, __LINE__)
	SEND_SIGNAL(owner, COMSIG_LIVING_RESIST)
	if(!isturf(owner.loc))
		return Fail("Resist must release the occupant.", __FILE__, __LINE__)
	owner.forceMove(site)
	SEND_SIGNAL(shelter, COMSIG_MOUSEDROPPED_ONTO, owner, owner)
	qdel(alarm)
	if(!isturf(owner.loc) || shop.cy_alarm)
		return Fail("Disarming must release the occupant and clear the alarm.", __FILE__, __LINE__)
	qdel(wallet)
#endif
