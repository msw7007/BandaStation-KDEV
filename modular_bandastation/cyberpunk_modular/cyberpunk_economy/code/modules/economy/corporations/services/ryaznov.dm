//CYBERPUNK CORPORATIONS - Ryaznov service completion.
/obj/item/weldingtool/ryaznov_rivet
	name = "Ryaznov Rivet welder"
	desc = "A reinforced Ryaznov field welder built for rough salvage work."
	cyberpunk_manufacturer = "Ryaznov"
	cyberpunk_quality = 118
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 170

/obj/item/wrench/ryaznov_torque
	name = "Ryaznov Torque wrench"
	desc = "A heavy Ryaznov wrench with a stamped load rating."
	cyberpunk_manufacturer = "Ryaznov"
	cyberpunk_quality = 115
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 130

/obj/item/multitool/ryaznov_gridkey
	name = "Ryaznov Gridkey multitool"
	desc = "A Ryaznov diagnostic multitool intended for power grid tuning."
	cyberpunk_manufacturer = "Ryaznov"
	cyberpunk_quality = 122
	cyberpunk_rarity = "rare"
	cyberpunk_base_price = 260

/obj/item/crowbar/ryaznov_prybar
	name = "Ryaznov Prybar"
	desc = "A rugged Ryaznov crowbar with a reinforced industrial grip."
	cyberpunk_manufacturer = "Ryaznov"
	cyberpunk_quality = 116
	cyberpunk_rarity = "uncommon"
	cyberpunk_base_price = 125

/proc/cyberpunk_prepare_ryaznov_package(obj/item/storage/box/package, subscribed = FALSE)
	if(!package)
		return FALSE
	new /obj/item/weldingtool/ryaznov_rivet(package)
	new /obj/item/wrench/ryaznov_torque(package)
	new /obj/item/screwdriver(package)
	new /obj/item/stack/sheet/iron/five(package)
	if(subscribed)
		new /obj/item/crowbar/ryaznov_prybar(package)
		new /obj/item/multitool/ryaznov_gridkey(package)
		new /obj/item/stack/sheet/plasteel(package)
	return TRUE

/proc/cyberpunk_complete_ryaznov_service(datum/weakref/user_ref, corporation_id, service_id)
	var/mob/living/user = user_ref?.resolve()
	if(!user || QDELETED(user))
		return FALSE
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	cyberpunk_spawn_service_agent(corporation_id, service_id, user, corporation?.get_service_label(service_id))
	var/repair_amount = corporation?.is_subscribed(user) ? 80 : 45
	if(service_id == "fortify")
		repair_amount *= 0.5
	var/atom/repair_target
	for(var/atom/candidate as anything in range(1, user))
		if(candidate == user || candidate.max_integrity <= 0 || candidate.get_integrity() >= candidate.max_integrity)
			continue
		repair_target = candidate
		break
	if(service_id == "salvage")
		var/obj/item/storage/box/package = new(get_turf(user))
		package.name = "Ryaznov salvage pack"
		cyberpunk_prepare_ryaznov_package(package, corporation?.is_subscribed(user))
		if(hascall(package, "set_cyberpunk_manufacturer"))
			call(package, "set_cyberpunk_manufacturer")("Ryaznov")
		if(!user.put_in_hands(package))
			package.forceMove(get_turf(user))
		SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "engineering", 2, 0, "Ryaznov salvage service completed")
		to_chat(user, span_notice("Ryaznov salvage service delivers an industrial pack."))
		return TRUE
	if(service_id == "power")
		for(var/obj/machinery/nearby_machine in range(1, user))
			nearby_machine.repair_cyberpunk_machine_wear(repair_amount, user)
		SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "engineering", 2, 0, "Ryaznov power service completed")
		to_chat(user, span_notice("Ryaznov power tuning refreshes nearby machinery components."))
		return TRUE
	if(!repair_target)
		to_chat(user, span_warning("Ryaznov field service finds no damaged nearby object."))
		return FALSE
	var/applied_repair = repair_target.repair_damage(repair_amount)
	var/obj/machinery/repaired_machine = repair_target
	if(istype(repaired_machine))
		repaired_machine.repair_cyberpunk_machine_wear(repair_amount, user)
	SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "engineering", max(1, round(applied_repair / 10)), 0, "Ryaznov service completed: [service_id]")
	to_chat(user, span_notice("Ryaznov field service repairs [repair_target] by [applied_repair] integrity."))
	return TRUE

/// A business is covered by the owner's subscription for as long as it retains the service module.
/obj/machinery/vending/proc/cy_ryaznov_business(datum/cyberpunk_corporation/company)
	if(!cyberpunk_business_id || company?.id != CYBERPUNK_CORP_RYAZNOV || !is_operational || get_cyberpunk_vendor_service_corporation() != company)
		return
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(cyberpunk_business_id)
	if(business?.owner_character_key && company.subscribers[business.owner_character_key] && business.contains_atom(src))
		return business

/obj/machinery/vending/proc/cy_ryaznov_ready(mob/living/user, datum/cyberpunk_corporation/company, directive)
	return !QDELETED(src) && !QDELETED(user) && company?.id == CYBERPUNK_CORP_RYAZNOV && company.reorganized && get_cyberpunk_vendor_service_corporation() == company && (!directive || company.has_edict(directive)) && is_operational && !is_area_virtual(get_area(src)) && user.can_perform_action(src, FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY)

/obj/machinery/vending/proc/cy_ryaznov_services(mob/living/user, datum/cyberpunk_corporation/company)
	if(!cy_ryaznov_ready(user, company))
		return FALSE
	var/sub = company.is_subscribed(user)
	var/list/menu = list("Ремонт в руке · [sub ? 5 : 10] кр. за 10 ед." = "repair")
	if(cy_ryaznov_business(company))
		menu["Вызвать дрона для ремонта техники предприятия"] = "drone"
	if(sub && company.has_edict("ryaznov_arsenal"))
		menu["[cy_ry_table?.resolve() ? "Сложить" : "Разложить"] стол · модули ×2"] = "table"
	if(sub && company.has_edict("ryaznov_reload"))
		menu["Зарядить оружие и выдать 3 магазина"] = "reload"
	if(company.has_edict("ryaznov_repair"))
		menu["Автоинженер · 10 ед./с за [sub ? "2,5" : "5"] кр."] = "automatic"
	if(company.has_edict("ryaznov_scrap"))
		menu["Сдать обломки, роботизированную конечность [sub ? "· +25%" : ""]"] = "scrap"
	if(company.has_edict("ryaznov_ramp"))
		menu["[cy_ry_ramp?.resolve() ? "Сложить" : "Разложить"] рампу"] = "ramp"
		if(cy_ry_ramp?.resolve())
			menu["Обслужить МОД или мех на рампе"] = "service"
	if(company.has_edict("ryaznov_evac"))
		menu["Установить модуль эвакуации Рязнова из руки"] = "evac"
	if(company.has_edict("ryaznov_charge"))
		menu["Зарядить батарею, МОД, КПБ или борга · [sub ? 5 : 15] кр."] = "charge"
	if(company.has_edict("ryaznov_backup"))
		menu["Резерв 1000 кДж · 100 кр. (осталось [round(cy_ry_reserve / 1000)] кДж)"] = "backup"
	var/choice = menu[tgui_input_list(user, "Услуги автомата", company.name, menu)]
	if(!choice || !cy_ryaznov_ready(user, company) || sub != company.is_subscribed(user))
		return FALSE
	switch(choice)
		if("repair", "automatic")
			return cy_ry_repair(user, company, user.get_active_held_item(), choice == "automatic")
		if("table", "ramp")
			return cy_ry_deploy(user, choice == "table")
		if("service")
			return cy_ry_workshop(user, company)
		if("evac")
			return cy_ry_install_evac(user, company)
		if("drone")
			var/datum/cyberpunk_business/business = cy_ryaznov_business(company)
			if(business?.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK))
				for(var/obj/machinery/target in range(7, src))
					if(business.contains_atom(target) && cyberpunk_needs_technical_service(target) && company.dispatch_observation_drone(src, target, user, TRUE, business, aid_edict = "ryaznov_business"))
						balloon_alert(user, "дрон отправлен")
						return TRUE
			balloon_alert(user, "нет подходящих целей или свободных дронов")
		if("reload")
			return cy_ry_reload(user, company)
		if("charge")
			return cy_ry_charge(user, company)
		if("scrap")
			return cy_ry_scrap(user, company)
		if("backup")
			var/turf/floor = get_turf(src)
			var/obj/structure/cable/cable = floor.get_cable_node()
			if(!cable?.powernet || cy_ry_reserve)
				balloon_alert(user, "нужна кабельная сеть и пустой резерв")
				return FALSE
			if(company.has_edict("ryaznov_backup") && company.cy_edict_charge(user, 100))
				cy_ry_reserve = 1000 KILO JOULES
				cy_ry_power()
				return TRUE
	return FALSE

/datum/cyberpunk_corporation/proc/cy_ry_repair_price(mob/living/user, damage, automatic)
	return CEILING(CEILING(damage / 10, 1) * (automatic ? 5 : 10) * (is_subscribed(user) ? 0.5 : 1), 1)

/obj/machinery/vending/proc/cy_ry_repair(mob/living/user, datum/cyberpunk_corporation/company, obj/target, automatic = FALSE, turf/ramp)
	var/directive = ramp ? "ryaznov_ramp" : (automatic ? "ryaznov_repair" : null)
	if(!istype(target) || !target.uses_integrity || target.get_integrity() >= target.max_integrity || !cy_ryaznov_ready(user, company, directive))
		balloon_alert(user, "нет повреждённой вещи")
		return FALSE
	var/budget = company.cy_ry_repair_price(user, target.max_integrity - target.get_integrity(), automatic)
	if(tgui_alert(user, "Ремонт [target] до [budget] кр. Каждый этап оплачивается отдельно.", company.name, list("Начать", "Отмена")) != "Начать")
		return FALSE
	var/repaired = 0
	var/paid = 0
	while(!QDELETED(target) && target.get_integrity() < target.max_integrity)
		if(!cy_ryaznov_ready(user, company, directive) || !do_after(user, automatic ? 1 SECONDS : 3 SECONDS, target = src))
			break
		if(!cy_ryaznov_ready(user, company, directive) || QDELETED(target) || target.get_integrity() >= target.max_integrity)
			break
		if(ramp ? (target.loc != ramp || get_turf(cy_ry_ramp?.resolve()) != ramp) : user.get_active_held_item() != target)
			break
		var/amount = min(10, target.max_integrity - target.get_integrity())
		var/price = company.cy_ry_repair_price(user, repaired + amount, automatic)
		if(price > budget || price < paid || !company.cy_edict_charge(user, price - paid))
			break
		if(isitem(target))
			var/obj/item/tool = target
			tool.repair_cyberpunk_item(amount, user)
		else
			target.repair_damage(amount)
		paid = price
		repaired += amount
	if(repaired)
		to_chat(user, span_notice("Отремонтировано [repaired] ед. Списано [paid] кр."))
	return !!repaired

/obj/item/gun/ballistic/proc/cy_ry_magazine()
	if(internal_magazine || !ispath(accepted_magazine_type, /obj/item/ammo_box/magazine) || cp13_market_tier(accepted_magazine_type) >= 3)
		return null
	return accepted_magazine_type

/obj/machinery/vending/proc/cy_ry_reload(mob/living/user, datum/cyberpunk_corporation/company)
	var/obj/item/gun/ballistic/gun = user.get_active_held_item()
	var/model = istype(gun) ? gun.cy_ry_magazine() : null
	if(!model)
		balloon_alert(user, "нужно оружие со сменным магазином")
		return FALSE
	var/price = CEILING(4 * cyberpunk_external_trade_price(model) * 1.1, 1)
	if(tgui_alert(user, "Один магазин в оружие и три запасных за [price] кр. Старый магазин вернётся.", company.name, list("Заказать", "Отмена")) != "Заказать")
		return FALSE
	if(!do_after(user, 3 SECONDS, target = src) || !cy_ryaznov_ready(user, company, "ryaznov_reload") || !company.is_subscribed(user) || QDELETED(gun) || gun != user.get_active_held_item() || model != gun.cy_ry_magazine())
		return FALSE
	var/obj/item/ammo_box/magazine/fresh = new model(src)
	if(!fresh.ammo_count() || !cp13_market_package_allowed(fresh) || !company.cy_edict_charge(user, price))
		qdel(fresh)
		return FALSE
	if(gun.magazine)
		gun.eject_magazine(user, FALSE)
	fresh.forceMove(gun)
	gun.magazine = fresh
	if(!gun.chambered)
		gun.chamber_round()
	gun.update_appearance()
	for(var/index in 1 to 3)
		new model(drop_location())
	return TRUE

/obj/machinery/vending/proc/cy_ry_charge(mob/living/user, datum/cyberpunk_corporation/company)
	if(!cy_ryaznov_ready(user, company, "ryaznov_charge"))
		return FALSE
	var/cost = company.is_subscribed(user) ? 5 : 15
	var/obj/item/held = user.get_active_held_item()
	var/obj/item/stock_parts/power_store/cell = held
	if(iscyborg(user))
		cell = user.get_cell()
	if(istype(cell) && cell.charge < cell.maxcharge)
		if(!company.cy_edict_charge(user, cost))
			return FALSE
		cell.give(cell.maxcharge - cell.charge)
	else
		var/mob/living/carbon/human/human = user
		var/obj/item/mod/control/suit = held
		if(istype(human) && !istype(suit))
			suit = human.back
		if(istype(suit) && suit.get_max_charge() > suit.get_charge())
			if(!company.cy_edict_charge(user, cost))
				return FALSE
			suit.add_charge(suit.get_max_charge() - suit.get_charge())
		else
			var/datum/species/ipc/species = istype(human) ? human.dna?.species : null
			var/mob/living/carbon/human/species/ipc_chassis/chassis = human
			if(!istype(species) || species.cyberpunk_ipc_charge >= 100 || (istype(chassis) && !chassis.has_ipc_battery()))
				balloon_alert(user, "нет разряженного устройства")
				return FALSE
			if(!company.cy_edict_charge(user, cost))
				return FALSE
			species.cyberpunk_ipc_charge = 100
	balloon_alert(user, "зарядка завершена")
	return TRUE

/proc/cy_ry_drone_wreck(mob/living/unit)
	if(!istype(unit) || unit.stat != DEAD || unit.mind || unit.client)
		return FALSE
	return istype(unit, /mob/living/basic/drone) || istype(unit, /mob/living/basic/mining_drone) || istype(unit, /mob/living/basic/node_drone) || istype(unit, /mob/living/circuit_drone)

/obj/machinery/vending/proc/cy_ry_scrap(mob/living/user, datum/cyberpunk_corporation/company)
	if(!cy_ryaznov_ready(user, company, "ryaznov_scrap"))
		return FALSE
	var/obj/item/held = user.get_active_held_item()
	var/obj/item/bodypart/limb = held
	var/atom/movable/scrap
	if((istype(limb) && !limb.owner && (limb.bodytype & BODYTYPE_ROBOTIC)) || istype(held, /obj/item/shell/drone))
		scrap = held
	else if(!held)
		for(var/atom/movable/debris in range(1, src))
			if((istype(debris, /obj/structure/mecha_wreckage) || istype(debris, /obj/effect/decal/remains/robot) || cy_ry_drone_wreck(debris)) && user.Adjacent(debris))
				scrap = debris
				break
	if(!scrap)
		to_chat(user, span_notice("Держите роботизированную конечность или оболочку дрона. Для сдачи обломков меха, дрона или синта встаньте рядом с ними с пустой рукой."))
		return FALSE
	var/value = cyberpunk_external_export_price(isitem(scrap) ? scrap.type : /obj/item/stack/sheet/iron)
	if(istype(scrap, /obj/structure/mecha_wreckage))
		var/obj/structure/mecha_wreckage/debris = scrap
		value *= max(1, debris.salvage_num)
	else if(ismob(scrap))
		value = cyberpunk_external_export_price(/obj/item/shell/drone)
	var/price = max(1, round(value * (company.is_subscribed(user) ? 1.25 : 1)))
	if(tgui_alert(user, "Сдать [scrap] за [price] кр.?", company.name, list("Сдать", "Назад")) != "Сдать")
		return FALSE
	if(held && (held.cyberpunk_contract_id || held.cp13_asset_id || held.cp13_issued || (held.flags_1 & (HOLOGRAM_1 | ADMIN_SPAWNED_1)) || (held.item_flags & ABSTRACT)))
		return FALSE
	if(!cy_ryaznov_ready(user, company, "ryaznov_scrap") || QDELETED(scrap) || (held ? (held != user.get_active_held_item() || held != scrap) : (!isturf(scrap.loc) || !scrap.Adjacent(src) || !user.Adjacent(scrap))))
		return FALSE
	var/obj/structure/mecha_wreckage/wreck = scrap
	if((istype(wreck) && wreck.AI) || (locate(/mob) in scrap) || (ismob(scrap) && !cy_ry_drone_wreck(scrap)))
		return FALSE
	var/datum/bank_account/seller = user.get_bank_account()
	if(!seller || (held && !user.transferItemToLoc(held, src)))
		return FALSE
	if(!seller.adjust_money(price, "Рязнов · сдача обломков"))
		if(held)
			user.put_in_hands(held)
		return FALSE
	qdel(scrap)
	company.add_data("engineering", 1, "Мусорщики")
	to_chat(user, span_notice("Зачислено [price] кр."))
	return TRUE

/obj/machinery/vending
	var/datum/weakref/cy_ry_table
	var/datum/weakref/cy_ry_ramp
	var/cy_ry_reserve = 0
	var/cy_ry_next_check = 0
	var/list/cy_ry_wiring

/obj/structure/table/cy_ryaznov
	name = "рабочий стол Рязнова"
	desc = "Установка и извлечение модулей у лежащих на столе предметов занимают вдвое меньше времени."
	deconstruction_ready = FALSE
	resistance_flags = INDESTRUCTIBLE
	var/datum/weakref/vendor_ref

/obj/structure/table/cy_ryaznov/proc/enabled()
	var/obj/machinery/vending/vendor = vendor_ref?.resolve()
	return vendor?.is_operational && vendor.Adjacent(src) && vendor.get_cyberpunk_vendor_service_corporation()?.has_edict("ryaznov_arsenal")

/obj/structure/table/cy_ryaznov/proc/retract()
	SIGNAL_HANDLER
	qdel(src)

/obj/structure/table/cy_ryaznov/ramp
	name = "ремонтная рампа Рязнова"
	desc = "Поставьте на рампу пустой мех или положите сюда отключённый МОД. Обслуживание доступно через автомат."
	density = FALSE
	color = "#ffab42"

/obj/machinery/vending/proc/cy_ry_deploy(mob/living/user, workbench)
	var/obj/structure/table/cy_ryaznov/fixture = workbench ? cy_ry_table?.resolve() : cy_ry_ramp?.resolve()
	if(fixture)
		qdel(fixture)
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/destination = get_step(src, direction)
		if(!isopenturf(destination) || is_space_or_openspace(destination) || destination.is_blocked_turf(exclude_mobs = FALSE) || (locate(/obj/structure/table) in destination))
			continue
		if(workbench)
			fixture = new(destination)
			cy_ry_table = WEAKREF(fixture)
		else
			fixture = new /obj/structure/table/cy_ryaznov/ramp(destination)
			cy_ry_ramp = WEAKREF(fixture)
		fixture.vendor_ref = WEAKREF(src)
		fixture.RegisterSignals(src, list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED), TYPE_PROC_REF(/obj/structure/table/cy_ryaznov, retract))
		return TRUE
	balloon_alert(user, "нет места у автомата")
	return FALSE

/obj/machinery/vending/proc/cy_ry_machine_ready(mob/living/user, datum/cyberpunk_corporation/company, obj/machine)
	if(!cy_ryaznov_ready(user, company, "ryaznov_ramp") || QDELETED(machine) || !isturf(machine.loc) || machine.loc != get_turf(cy_ry_ramp?.resolve()) || !Adjacent(machine))
		return FALSE
	return cy_ry_can_work(user, machine)

/obj/machinery/vending/proc/cy_ry_can_work(mob/living/user, obj/machine)
	if(QDELETED(machine) || !isturf(machine.loc) || !Adjacent(machine))
		return FALSE
	var/obj/item/mod/control/suit = machine
	if(istype(suit))
		return !suit.active && !suit.wearer && suit.allowed(user)
	var/obj/vehicle/sealed/mecha/mech = machine
	return istype(mech) && !length(mech.occupants) && (!(mech.mecha_flags & ID_LOCK_ON) || mech.allowed(user))

/// T3 evacuation also works when the representative chose a different T2 directive.
/obj/machinery/vending/proc/cy_ry_install_evac(mob/living/user, datum/cyberpunk_corporation/company)
	var/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov/chip = user.get_active_held_item()
	if(!istype(chip))
		balloon_alert(user, "возьмите модуль Рязнова")
		return FALSE
	var/list/machines = list()
	for(var/obj/machine in range(1, src))
		if(cy_ry_can_work(user, machine))
			machines += machine
	if(!length(machines))
		balloon_alert(user, "рядом нужен пустой мех или отключённый МОД")
		return FALSE
	var/obj/selected = tgui_input_list(user, "Установить одноразовый модуль эвакуации", company.name, machines)
	if(!selected || !cy_ryaznov_ready(user, company, "ryaznov_evac") || !cy_ry_can_work(user, selected) || QDELETED(chip) || chip != user.get_active_held_item())
		return FALSE
	if(locate(/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov) in selected)
		balloon_alert(user, "модуль уже установлен")
		return FALSE
	if(!user.transferItemToLoc(chip, selected))
		return FALSE
	chip.cy_ry_depot = WEAKREF(src)
	balloon_alert(user, "модуль эвакуации установлен")
	return TRUE

/obj/machinery/vending/proc/cy_ry_workshop(mob/living/user, datum/cyberpunk_corporation/company)
	var/turf/ramp = get_turf(cy_ry_ramp?.resolve())
	if(!ramp)
		return FALSE
	var/obj/item/mod/control/suit = locate() in ramp
	var/obj/vehicle/sealed/mecha/mech = locate() in ramp
	if(suit && mech)
		balloon_alert(user, "оставьте на рампе одну машину")
		return FALSE
	var/obj/machine = suit || mech
	if(!cy_ry_machine_ready(user, company, machine))
		to_chat(user, span_notice("Нужен доступ к технике. Поставьте пустой мех или отключённый МОД на рампу."))
		return FALSE
	var/list/options = list("Восстановить прочность" = "repair", "Установить модуль из руки" = "install", "Снять модуль" = "remove")
	var/list/stock = list()
	for(var/datum/data/vending_product/product as anything in product_records)
		if(product.amount < 1 || (product.cyberpunk_subscription_only && !company.is_subscribed(user)) || !ispath(product.product_path, suit ? /obj/item/mod/module : /obj/item/mecha_parts/mecha_equipment))
			continue
		var/cost = max(1, get_cyberpunk_business_vending_price(product.price, product.name))
		stock["[product.name] · [cost] кр."] = product
	if(length(stock))
		options["Купить модуль с установкой"] = "buy"
	var/choice = options[tgui_input_list(user, "Обслужить [machine]", company.name, options)]
	if(!choice || !cy_ry_machine_ready(user, company, machine))
		return FALSE
	if(choice == "repair")
		return cy_ry_repair(user, company, machine, ramp = ramp)
	if(choice == "remove")
		var/list/available = list()
		if(suit)
			for(var/obj/item/mod/module/module as anything in suit.modules)
				if(module.removable)
					available += module
		else
			for(var/obj/item/mecha_parts/mecha_equipment/equipment as anything in mech.flat_equipment)
				if(equipment.detachable)
					available += equipment
		if(!length(available))
			balloon_alert(user, "нет съёмных модулей")
			return FALSE
		var/obj/item/part = tgui_input_list(user, "Снять модуль", company.name, available)
		if(!part || !cy_ry_machine_ready(user, company, machine) || part.loc != machine)
			return FALSE
		if(suit)
			var/obj/item/mod/module/module = part
			if(!module.removable || module.mod != suit || (SEND_SIGNAL(suit, COMSIG_MOD_MODULE_REMOVAL, user) & MOD_CANCEL_REMOVAL))
				return FALSE
			suit.uninstall(module)
			module.forceMove(ramp)
			SEND_SIGNAL(suit, COMSIG_MOD_MODULE_REMOVED, user)
		else
			var/obj/item/mecha_parts/mecha_equipment/equipment = part
			if(!equipment.detachable || equipment.chassis != mech)
				return FALSE
			equipment.detach(ramp)
		return TRUE
	var/obj/item/attachment = user.get_active_held_item()
	if(choice == "buy")
		var/datum/data/vending_product/product = stock[tgui_input_list(user, "Выберите модуль", company.name, stock)]
		if(!cy_ry_machine_ready(user, company, machine) || QDELETED(product) || !(product in product_records) || product.amount < 1 || (product.cyberpunk_subscription_only && !company.is_subscribed(user)))
			return FALSE
		var/cost = max(1, get_cyberpunk_business_vending_price(product.price, product.name))
		if(stock["[product.name] · [cost] кр."] != product)
			return FALSE
		var/datum/bank_account/account = user.get_bank_account()
		if(!account?.adjust_money(-cost, "Рампа Рязнова"))
			return FALSE
		attachment = dispense(product, ramp, silent = TRUE)
		if(!attachment)
			account.adjust_money(cost, "Возврат · рампа Рязнова")
			return FALSE
		cyberpunk_corporate_record_sale(cost, product.name)
		if(!user.put_in_hands(attachment))
			attachment.forceMove(ramp)
			return TRUE
	if(suit && istype(attachment, /obj/item/mod/module))
		if(!user.transferItemToLoc(attachment, ramp))
			return FALSE
		suit.install(attachment, user)
		if(attachment.loc != suit)
			user.put_in_hands(attachment)
		return attachment.loc == suit
	if(mech && istype(attachment, /obj/item/mecha_parts/mecha_equipment))
		var/obj/item/mecha_parts/mecha_equipment/equipment = attachment
		return equipment.try_attach_part(user, mech, !!mech.equip_by_category[MECHA_L_ARM])
	balloon_alert(user, "нужен совместимый модуль")
	return FALSE

/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov
	var/datum/weakref/cy_ry_depot

/// Abort destruction only after moving the intact vehicle (including occupants) or the worn suit.
/proc/cy_ryaznov_evacuate(obj/machine, mob/wearer)
	if(!machine.uses_integrity || machine.get_integrity() > 0)
		return FALSE
	var/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov/chip = locate() in machine
	if(!chip?.cy_ry_depot)
		return FALSE
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_RYAZNOV)
	return chip.cy_ry_launch(machine, wearer, company)

/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov/proc/cy_ry_launch(obj/machine, mob/wearer, datum/cyberpunk_corporation/company)
	if(!company?.has_edict("ryaznov_evac") || loc != machine || machine.get_integrity() > 0)
		return FALSE
	var/atom/depot = company.get_corporate_workstation() || cy_ry_depot?.resolve()
	if(!get_turf(depot))
		return FALSE
	var/atom/movable/passenger = wearer || machine
	for(var/turf/landing as anything in spiral_range_turfs(3, depot))
		if(!isopenturf(landing) || is_space_or_openspace(landing) || landing.is_blocked_turf(exclude_mobs = FALSE))
			continue
		if(!passenger.forceMove(landing))
			return FALSE
		machine.update_integrity(1)
		qdel(src)
		passenger.visible_message(span_notice("Ракетный модуль Рязнова доставляет [passenger] в ремонтное депо."))
		return TRUE
	return FALSE

/obj/machinery/vending/proc/cy_ry_power()
	if(!cy_ry_reserve)
		return
	var/datum/cyberpunk_corporation/company = get_cyberpunk_vendor_service_corporation()
	if(company?.id != CYBERPUNK_CORP_RYAZNOV || !company.has_edict("ryaznov_backup") || !anchored)
		return
	var/turf/floor = get_turf(src)
	var/obj/structure/cable/cable = floor?.get_cable_node()
	if(cable?.powernet)
		var/pulse = min(cy_ry_reserve, 10 KILO JOULES)
		cable.add_avail(pulse)
		cy_ry_reserve -= pulse
	if(cy_ry_reserve)
		addtimer(CALLBACK(src, PROC_REF(cy_ry_power)), 1 SECONDS, TIMER_UNIQUE)

/obj/effect/temp_visual/cy_ry_drone
	name = "ремонтный дрон Рязнова"
	icon = 'icons/mob/silicon/aibots.dmi'
	icon_state = "medbot_generic_idle"
	duration = 3 SECONDS

/// Remember connected cable routes, including isolation cuts that existed before activation.
/obj/machinery/vending/proc/cy_ry_circuit(datum/cyberpunk_corporation/company)
	if(world.time < cy_ry_next_check || !company.has_edict("ryaznov_circuit"))
		return
	cy_ry_next_check = world.time + 1 MINUTES
	var/turf/floor = get_turf(src)
	var/obj/structure/cable/feed = floor.get_cable_node()
	if(!cy_ry_wiring)
		cy_ry_wiring = list()
	if(feed?.powernet)
		for(var/obj/structure/cable/cable in range(10, src))
			if(cable.powernet != feed.powernet || !isturf(cable.loc) || cable.loc in cy_ry_wiring)
				continue
			cy_ry_wiring[cable.loc] = list("type" = cable.type, "cable_layer" = cable.cable_layer, "banned_links" = cable.banned_links)
	for(var/turf/tile as anything in cy_ry_wiring)
		if(!tile || tile.z != z || get_dist(tile, src) > 10 || !isopenturf(tile) || is_space_or_openspace(tile))
			continue
		var/list/record = cy_ry_wiring[tile]
		var/obj/structure/cable/wire = tile.get_cable_node(record["cable_layer"])
		if(wire && wire.banned_links == record["banned_links"] && wire.get_integrity() >= wire.max_integrity)
			continue
		var/obj/effect/temp_visual/cy_ry_drone/drone = new(floor)
		animate(drone, pixel_x = (tile.x - x) * world.icon_size, pixel_y = (tile.y - y) * world.icon_size, time = 2 SECONDS)
		addtimer(CALLBACK(src, PROC_REF(cy_ry_fix_cable), tile, record, company), 2 SECONDS)
		break

/obj/machinery/vending/proc/cy_ry_fix_cable(turf/tile, list/record, datum/cyberpunk_corporation/company)
	if(!tile || tile.z != z || get_dist(tile, src) > 10 || !isopenturf(tile) || is_space_or_openspace(tile) || !is_operational || get_cyberpunk_vendor_service_corporation() != company || !company.has_edict("ryaznov_circuit"))
		return
	var/obj/structure/cable/wire = tile.get_cable_node(record["cable_layer"])
	if(!wire)
		var/model = record["type"]
		wire = new model(tile)
	if(wire.uses_integrity)
		wire.repair_damage(wire.max_integrity)
	if(wire.banned_links != record["banned_links"])
		wire.disconnect_cable()
		wire.banned_links = record["banned_links"]
	cyberpunk_connect_restored_cables(list(wire))
	wire.update_appearance()

/// One assembly line per subscriber. A pod in flight occupies the same slot as a deployed unit.
/datum/cyberpunk_corporation
	var/list/cy_steel_units = list()
	var/list/cy_steel_ready_at = list()

/obj/effect/temp_visual/cy_steel_rocket
	name = "Ракета-носитель «Стальной дождь»"
	desc = "Выводит на орбиту спутник со сборочным цехом Рязнова."
	icon = 'icons/obj/supplypods.dmi'
	icon_state = "missile"
	pixel_x = SUPPLYPOD_X_OFFSET
	randomdir = FALSE
	duration = 3 SECONDS

/obj/effect/temp_visual/cy_steel_rocket/drop
	name = "Спускаемый модуль Рязнова"
	icon_state = "darkpod"
	pixel_z = 240

/obj/effect/temp_visual/cy_steel_rocket/drop/Initialize(mapload)
	. = ..()
	add_overlay("darkpod_door")
	animate(src, pixel_z = 0, time = 2 SECONDS, easing = SINE_EASING | EASE_OUT)

/datum/cyberpunk_corporation/proc/cy_steel_site(atom/source)
	var/turf/origin = get_turf(source)
	if(!origin)
		return
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(isopenturf(tile) && !isgroundlessturf(tile) && !tile.is_blocked_turf(exclude_mobs = FALSE) && origin.Adjacent(tile))
			return tile

/datum/cyberpunk_corporation/proc/cy_steel_launch(atom/terminal)
	if(id != CYBERPUNK_CORP_RYAZNOV || QDELETED(terminal))
		return FALSE
	var/turf/site = cy_steel_site(terminal)
	if(!site)
		return FALSE
	var/obj/effect/temp_visual/cy_steel_rocket/rocket = new(site)
	terminal.visible_message(span_notice("Рязнов запускает ракету со сборочным цехом «Стальной дождь»."))
	playsound(site, 'sound/vehicles/rocketlaunch.ogg', 60, TRUE)
	animate(rocket, pixel_z = 320, time = 3 SECONDS, easing = QUAD_EASING | EASE_IN)
	return TRUE

/datum/cyberpunk_corporation/proc/cy_steel_service(mob/living/user)
	if(id != CYBERPUNK_CORP_RYAZNOV || !cy_project_client(user))
		return FALSE
	var/key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	var/datum/weakref/order = cy_steel_units[key]
	var/mob/living/basic/cy_steel_guard/guard = order?.resolve()
	if(!guard)
		if(world.time < cy_steel_ready_at[key])
			to_chat(user, span_notice("Сборка следующего андроида займёт ещё [DisplayTimeText(cy_steel_ready_at[key] - world.time)]."))
			return FALSE
		if(tgui_alert(user, "Сбросить андроида рядом с вами? Повторный запуск доступен через минуту.", "Стальной дождь", list("Запустить", "Отмена")) != "Запустить")
			return FALSE
		return cy_steel_dispatch(user)
	if(!istype(guard))
		user.balloon_alert(user, "капсула в пути")
		return FALSE
	if(guard.customer?.resolve() != user)
		return FALSE
	var/list/options = list("Отозвать андроида" = "recall")
	for(var/obj/target in view(6, user))
		if(guard.can_service(target, user))
			options["Ремонт · [target.name] ([target.x], [target.y]) №[length(options)]"] = target
	var/choice = options[tgui_input_list(user, "Андроид [guard.x], [guard.y] · прочность [guard.health]/[guard.maxHealth]. При нападении охрана важнее ремонта.", "Стальной дождь", options)]
	if(!choice || !cy_project_client(user) || QDELETED(guard) || guard.customer?.resolve() != user || cy_steel_units[key] != order)
		return FALSE
	if(choice == "recall")
		qdel(guard)
		user.balloon_alert(user, "андроид отозван")
		return TRUE
	return guard.request_repair(choice, user)

/datum/cyberpunk_corporation/proc/cy_steel_dispatch(mob/living/user)
	if(id != CYBERPUNK_CORP_RYAZNOV || !cy_project_client(user) || !isturf(user.loc))
		return FALSE
	var/key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	var/datum/weakref/current = cy_steel_units[key]
	if(!key || current?.resolve() || world.time < cy_steel_ready_at[key])
		return FALSE
	var/turf/site = cy_steel_site(user)
	if(!site)
		user.balloon_alert(user, "нет места для капсулы")
		return FALSE
	var/obj/effect/temp_visual/cy_steel_rocket/drop/pod = new(site)
	cy_steel_units[key] = WEAKREF(pod)
	addtimer(CALLBACK(src, PROC_REF(cy_steel_unpack), WEAKREF(user), key, WEAKREF(pod), cy_project_site), 2 SECONDS)
	return TRUE

/datum/cyberpunk_corporation/proc/cy_steel_unpack(datum/weakref/customer_ref, key, datum/weakref/pod_ref, datum/weakref/factory_ref)
	var/mob/living/user = customer_ref.resolve()
	var/obj/effect/temp_visual/cy_steel_rocket/drop/pod = pod_ref.resolve()
	if(!pod || cy_steel_units[key] != pod_ref)
		return
	var/turf/site = get_turf(pod)
	cy_steel_units -= key
	qdel(pod)
	if(!user || !cy_project_client(user) || !factory_ref?.resolve() || factory_ref != cy_project_site || key != SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account()))
		return
	if(!isopenturf(site) || isgroundlessturf(site) || site.is_blocked_turf(exclude_mobs = FALSE) || site.z != user.z || get_dist(site, user) > 6)
		user.balloon_alert(user, "высадка отменена")
		return
	var/mob/living/basic/cy_steel_guard/guard = new(site, src, user, key)
	cy_steel_units[key] = WEAKREF(guard)
	cy_steel_ready_at[key] = world.time + 1 MINUTES
	playsound(site, 'sound/effects/sparks/sparks1.ogg', 40, TRUE)
	to_chat(user, span_notice("Стальной дождь · охрана активна. Для ремонта техники или отзыва откройте приложение."))
	return guard

/mob/living/basic/cy_steel_guard
	name = "охранный андроид Рязнова"
	desc = "Орбитальная сборка «Стальной дождь». Защищает подписчика и обслуживает технику по его запросу."
	icon = 'icons/mob/silicon/robots.dmi'
	icon_state = "sec"
	icon_living = "sec"
	mob_biotypes = MOB_ROBOTIC
	basic_mob_flags = DEL_ON_DEATH
	faction = list(FACTION_STATION)
	habitable_atmos = null
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	unsuitable_heat_damage = 0
	health = 150
	maxHealth = 150
	speed = 0
	combat_mode = TRUE
	melee_damage_lower = 12
	melee_damage_upper = 16
	melee_attack_cooldown = 1 SECONDS
	attack_sound = SFX_PUNCH
	ai_controller = /datum/ai_controller/basic_controller/simple/cy_steel_guard
	var/datum/weakref/customer
	var/datum/weakref/supplier
	var/datum/weakref/factory
	var/subscriber_key
	var/datum/weakref/threat
	var/threat_until = 0
	var/datum/weakref/repair_order
	var/repair_until = 0

/mob/living/basic/cy_steel_guard/Initialize(mapload, datum/cyberpunk_corporation/company, mob/living/user, key)
	. = ..()
	if(!company || !user || !key)
		return INITIALIZE_HINT_QDEL
	customer = WEAKREF(user)
	supplier = WEAKREF(company)
	factory = company.cy_project_site
	subscriber_key = key
	if(!HAS_TRAIT(user, TRAIT_RELAYING_ATTACKER))
		user.AddElement(/datum/element/relay_attackers)
	AddElement(/datum/element/relay_attackers)
	RegisterSignal(user, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(cy_steel_attack_signal))
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(cy_steel_attack_signal))
	RegisterSignals(user, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(retire))
	RegisterSignal(company, COMSIG_QDELETING, PROC_REF(retire))
	RegisterSignal(factory.resolve(), COMSIG_QDELETING, PROC_REF(retire))
	add_overlay("sec_e")

/mob/living/basic/cy_steel_guard/proc/retire(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/mob/living/basic/cy_steel_guard/Destroy()
	var/datum/cyberpunk_corporation/company = supplier?.resolve()
	if(company && company.cy_steel_units[subscriber_key] == weak_reference)
		company.cy_steel_units -= subscriber_key
	var/atom/site = factory?.resolve()
	if(site)
		UnregisterSignal(site, COMSIG_QDELETING)
	var/mob/living/user = customer?.resolve()
	if(user)
		UnregisterSignal(user, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	if(company)
		UnregisterSignal(company, COMSIG_QDELETING)
	return ..()

/mob/living/basic/cy_steel_guard/proc/cy_steel_attack_signal(atom/source, mob/living/attacker, flags)
	SIGNAL_HANDLER
	var/mob/living/user = customer?.resolve()
	if(!istype(attacker) || !user || attacker == user || attacker == src || !(flags & (ATTACKER_DAMAGING_ATTACK | ATTACKER_STAMINA_ATTACK)))
		return
	if(attacker.stat != CONSCIOUS || attacker.z != user.z || get_dist(attacker, user) > 8)
		return
	threat = WEAKREF(attacker)
	threat_until = world.time + 10 SECONDS

/mob/living/basic/cy_steel_guard/proc/can_service(obj/target, mob/living/user)
	return (istype(target, /obj/machinery) || istype(target, /obj/vehicle)) && isturf(target.loc) && target.z == user.z && get_dist(target, user) <= 6 && cyberpunk_needs_technical_service(target)

/mob/living/basic/cy_steel_guard/proc/request_repair(obj/target, mob/living/user)
	if(user != customer?.resolve() || !can_service(target, user) || !(target in view(6, user)))
		return FALSE
	repair_order = WEAKREF(target)
	repair_until = world.time + 30 SECONDS
	balloon_alert(user, "ремонт запрошен")
	return TRUE

/// React to attacks reported by the protected pair, never to an unrelated passer-by.
/mob/living/basic/cy_steel_guard/proc/select_order()
	var/mob/living/user = customer?.resolve()
	if(!user || !isturf(user.loc) || user.z != z)
		return
	var/mob/living/attacker = threat?.resolve()
	if(attacker && world.time < threat_until && attacker.stat == CONSCIOUS && attacker.z == z && isturf(attacker.loc) && get_dist(attacker, user) <= 8)
		return attacker
	threat = null
	var/obj/target = repair_order?.resolve()
	if(target && world.time < repair_until && can_service(target, user))
		return target
	repair_order = null
	return user

/mob/living/basic/cy_steel_guard/proc/execute_order(atom/target)
	if(!target || target != select_order() || !Adjacent(target))
		return FALSE
	if(target == customer.resolve())
		return TRUE
	if(isliving(target))
		melee_attack(target, list())
		return TRUE
	var/obj/equipment = target
	equipment.extinguish()
	if(equipment.uses_integrity)
		equipment.repair_damage(40)
	var/obj/machinery/machine = equipment
	if(istype(machine))
		machine.repair_cyberpunk_machine_wear(40, customer.resolve())
	var/obj/machinery/modular_shield_generator/shield = equipment
	if(istype(shield))
		shield.stored_strength = min(shield.max_strength, shield.stored_strength + 40)
	if(!cyberpunk_needs_technical_service(equipment))
		repair_order = null
		to_chat(customer.resolve(), span_notice("Стальной дождь · ремонт [equipment] завершён."))
	return TRUE

/datum/ai_controller/basic_controller/simple/cy_steel_guard
	idle_behavior = null
	can_idle = FALSE
	ai_movement = /datum/ai_movement/jps/cyberpunk_service
	max_target_distance = 64
	planning_subtrees = list(/datum/ai_planning_subtree/cy_steel_guard)

/datum/ai_planning_subtree/cy_steel_guard/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/basic/cy_steel_guard/guard = controller.pawn
	var/atom/target = guard.select_order()
	if(controller.current_movement_target && controller.current_movement_target != target)
		controller.CancelActions()
	if(target && !(target == guard.customer?.resolve() && guard.Adjacent(target)))
		controller.queue_behavior(/datum/ai_behavior/cy_steel_guard, target)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_behavior/cy_steel_guard
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	required_distance = 1
	action_cooldown = 1 SECONDS

/datum/ai_behavior/cy_steel_guard/setup(datum/ai_controller/controller, atom/target)
	. = ..()
	set_movement_target(controller, target)

/datum/ai_behavior/cy_steel_guard/perform(seconds_per_tick, datum/ai_controller/controller, atom/target)
	var/mob/living/basic/cy_steel_guard/guard = controller.pawn
	return AI_BEHAVIOR_DELAY | (guard.execute_order(target) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

#ifdef UNIT_TESTS
/datum/unit_test/cy_ryaznov_edict_services/Run()
	var/datum/cyberpunk_corporation/company = allocate(/datum/cyberpunk_corporation, CYBERPUNK_CORP_RYAZNOV)
	company.setup_reorganized_profile()
	company.level = 3
	var/mob/living/carbon/human/consistent/customer = allocate(__IMPLIED_TYPE__)
	customer.real_name = "Ryaznov Subscriber"
	if(company.cy_ry_repair_price(customer, 25, FALSE) != 30 || company.cy_ry_repair_price(customer, 25, TRUE) != 15)
		Fail("Ryaznov repair bills should count three steps for 25 damage.")
	var/key = SScyberpunk_property.get_cyberpunk_business_key(customer, customer.get_bank_account())
	company.subscribers[key] = TRUE
	if(company.cy_ry_repair_price(customer, 25, FALSE) != 15 || company.cy_ry_repair_price(customer, 20, TRUE) != 5)
		Fail("Subscriber discount must also apply to automatic repair, rounded only on the cumulative bill.")
	var/obj/machinery/vending/cyberpunk_corporate/ryaznov/vendor = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	if(!company.choose_edict("ryaznov_charge") || !company.choose_edict("ryaznov_ramp") || !company.choose_edict("ryaznov_evac"))
		Fail("Ryaznov could not activate the three free workshop directives.")
	vendor.cy_sync_workshop_stock(company)
	if(!vendor.find_cyberpunk_assortment_product(/obj/item/mod/module/storage) || !vendor.find_cyberpunk_assortment_product(/obj/item/mecha_parts/mecha_equipment/drill) || !vendor.find_cyberpunk_assortment_product(/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov))
		Fail("Ramp and evacuation did not request parts.")
	if(!vendor.cy_ry_deploy(customer, TRUE) || !vendor.cy_ry_table?.resolve())
		Fail("Could not deploy Ryaznov workbench.")
	if(!vendor.cy_ry_deploy(customer, TRUE) || vendor.cy_ry_table?.resolve())
		Fail("Workbench was not retracted.")
	var/obj/item/mod/control/pre_equipped/standard/suit = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov/chip = allocate(__IMPLIED_TYPE__, suit)
	chip.cy_ry_depot = WEAKREF(vendor)
	if(chip.cy_ry_launch(suit, null, company))
		Fail("Evacuation must not trigger for an intact suit.")
	suit.update_integrity(0)
	if(!chip.cy_ry_launch(suit, null, company) || !QDELETED(chip) || suit.get_integrity() != 1 || get_dist(suit, vendor) > 3)
		Fail("Destroyed MOD suit was not evacuated to depot with a spent module.")
	var/obj/item/gun/ballistic/gun = allocate(__IMPLIED_TYPE__)
	gun.internal_magazine = TRUE
	if(gun.cy_ry_magazine())
		Fail("Ryaznov should not print an internal magazine as detachable equipment.")
#endif
