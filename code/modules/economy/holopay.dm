/datum/mind
	/// Personal register settings follow the operator when they replace their badge.
	var/list/holopay_preset
	COOLDOWN_DECLARE(holopay_request)

/obj/structure/holopay
	name = "holographic pay stand"
	desc = "an unregistered pay stand"
	icon = 'icons/obj/economy.dmi'
	icon_state = "card_scanner"
	alpha = 150
	anchored = TRUE
	armor_type = /datum/armor/structure_holopay
	max_integrity = 15
	layer = FLY_LAYER
	/// ID linked to the holopay
	var/obj/item/card/id/linked_card
	var/datum/weakref/operator_ref
	var/merchant_id
	var/allow_tips = FALSE
	/// Max range at which the hologram can be projected before it deletes
	var/max_holo_range = 4
	/// The holopay shop icon displayed in the UI
	var/shop_logo = "donate"
	/// Replaces the "pay whatever" functionality with a set amount when non-zero.
	var/force_fee = 0

/datum/armor/structure_holopay
	bullet = 50
	laser = 50
	energy = 50
	fire = 20
	acid = 20

/obj/structure/holopay/examine(mob/user)
	. = ..()
	if(isliving(user) && can_configure(user))
		. += span_notice("Вне боя нажмите ЛКМ пустой рукой или привязанной картой для настройки. ПКМ этой картой сворачивает кассу.")
	if(merchant_id)
		. += span_notice("Получатель — [payment_recipient()].")
	if(force_fee)
		. += span_boldnotice("Фиксированная цена — <b>[force_fee]</b> кр.")

/obj/structure/holopay/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/holographic_nature)
	register_context()

/obj/structure/holopay/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	. = ..()

	if(isidcard(held_item))
		context[SCREENTIP_CONTEXT_LMB] = "Оплатить"
		if(held_item == linked_card)
			context[SCREENTIP_CONTEXT_LMB] = "Открыть кассу"
			context[SCREENTIP_CONTEXT_RMB] = "Свернуть кассу"
		return CONTEXTUAL_SCREENTIP_SET

	if(istype(held_item, /obj/item/holochip))
		context[SCREENTIP_CONTEXT_LMB] = "Оплатить"
		return CONTEXTUAL_SCREENTIP_SET
	if(!held_item && isliving(user))
		context[SCREENTIP_CONTEXT_LMB] = can_configure(user) ? "Настроить кассу" : "Открыть кассу"
		return CONTEXTUAL_SCREENTIP_SET

/obj/structure/holopay/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!user.combat_mode)
		ui_interact(user)
		return TRUE
	user.do_attack_animation(src, ATTACK_EFFECT_PUNCH)
	user.changeNext_move(CLICK_CD_MELEE)
	take_damage(5, BRUTE, MELEE, 1)

/obj/structure/holopay/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	switch(damage_type)
		if(BRUTE)
			playsound(loc, 'sound/items/weapons/egloves.ogg', 80, TRUE)
		if(BURN)
			playsound(loc, 'sound/items/weapons/egloves.ogg', 80, TRUE)

/obj/structure/holopay/atom_deconstruct(dissambled = TRUE)
	dissipate()

/obj/structure/holopay/Destroy()
	linked_card?.my_store = null
	linked_card = null
	return ..()

/obj/structure/holopay/attackby(obj/item/held_item, mob/item_holder, list/modifiers, list/attack_modifiers)
	var/mob/living/user = item_holder
	if(!isliving(user))
		return ..()
	if(held_item == linked_card)
		if(user.combat_mode)
			balloon_alert(user, "выйдите из боевого режима")
		else
			ui_interact(user)
		return TRUE
	var/quoted_fee = force_fee
	/// Users can pay with an ID to skip the UI
	if(isidcard(held_item))
		if(istype(held_item, /obj/item/card/id/departmental_budget))
			balloon_alert(user, "invalid payment card")
			to_chat(user, span_warning("Для оплаты картой нужен личный счёт."))
			return FALSE
		if(force_fee && tgui_alert(item_holder, "Перевести [force_fee] [MONEY_SYMBOL]? Получатель — [payment_recipient()].", "HoloPay", list("Оплатить", "Отмена")) != "Оплатить")
			return TRUE
		if(!QDELETED(src) && quoted_fee == force_fee)
			process_payment(user, held_item)
		return TRUE
	/// Users can also pay by holochip
	if(istype(held_item, /obj/item/holochip))
		/// Account checks
		var/obj/item/holochip/chip = held_item
		if(!chip.credits)
			balloon_alert(user, "holochip is empty")
			to_chat(user, span_warning("There doesn't seem to be any credits here."))
			return FALSE
		/// Charges force fee or uses pay what you want
		var/cash_deposit = force_fee || tgui_input_number(user, "Получатель — [payment_recipient()]. Сколько перевести? Доступно [chip.credits] [MONEY_SYMBOL].", "HoloPay", max_value = chip.credits)
		/// Exit sanity checks
		if(!cash_deposit)
			return TRUE
		if(QDELETED(held_item) || QDELETED(user) || QDELETED(src) || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
			return FALSE
		if(cash_deposit <= 0 || round(cash_deposit) != cash_deposit || quoted_fee != force_fee || !user.is_holding(chip) || !can_receive_payment())
			return FALSE
		if(!receive_payment(user, cash_deposit, null, chip))
			balloon_alert(user, "insufficient credits")
			to_chat(user, span_warning("You don't have enough credits to pay with this chip."))
			return FALSE
		/// Success: Alert buyer
		return TRUE
	/// Throws errors if they try to use space cash
	if(istype(held_item, /obj/item/stack/spacecash))
		to_chat(user, "What is this, the 2000s? We only take card here.")
		return TRUE
	if(istype(held_item, /obj/item/coin))
		to_chat(user, "What is this, the 1800s? We only take card here.")
		return TRUE
	return ..()

/obj/structure/holopay/attackby_secondary(obj/item/weapon, mob/user, list/modifiers, list/attack_modifiers)
	/// Can kill it by right-clicking with ID because it seems useful and intuitive, to me, at least
	if(!isidcard(weapon))
		return ..()
	var/obj/item/card/id/attacking_id = weapon
	if(!attacking_id.my_store || attacking_id.my_store != src)
		return ..()
	dissipate()
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/structure/holopay/ui_interact(mob/user, datum/tgui/ui)
	. = ..()
	if(.)
		return FALSE
	var/mob/living/interactor = user
	if(isliving(interactor) && interactor.combat_mode)
		return FALSE
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HoloPay")
		ui.open()

/obj/structure/holopay/ui_status(mob/user, datum/ui_state/state)
	. = ..()
	if(!in_range(user, src) && !isobserver(user))
		return UI_CLOSE

/obj/structure/holopay/ui_static_data(mob/user)
	. = list()
	.["available_logos"] = linked_card.available_logos
	.["description"] = desc
	.["max_fee"] = linked_card.holopay_max_fee
	.["owner"] = linked_card.registered_account?.account_holder || null


/obj/structure/holopay/ui_data(mob/user)
	. = list()
	.["force_fee"] = force_fee
	.["name"] = name
	.["shop_logo"] = shop_logo
	if(!isliving(user))
		return .
	var/mob/living/card_holder = user
	.["canEdit"] = can_configure(card_holder)
	if(merchant_id)
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(merchant_id)
		.["merchant"] = payment_recipient()
		.["tips"] = allow_tips
		if(.["canEdit"] && business)
			.["limit"] = business.commission_limit(card_holder)
			.["share"] = business.commission(card_holder)
	var/obj/item/card/id/id_card = card_holder.get_idcard(TRUE)
	var/datum/bank_account/account = id_card?.registered_account || null
	if(account)
		.["user"] = list()
		.["user"]["name"] = account.account_holder
		.["user"]["balance"] = account.account_balance

/obj/structure/holopay/proc/can_configure(mob/living/actor)
	return actor && linked_card && (linked_card in actor.get_all_contents()) && (!merchant_id || (actor == operator_ref?.resolve() && can_receive_payment()))

/obj/structure/holopay/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/living/actor = ui.user
	if(!istype(actor))
		return FALSE
	if(action == "pay" || action == "tip")
		if(params["fee"] != force_fee || (action == "tip" && !allow_tips))
			balloon_alert(actor, "условия оплаты изменились")
			return TRUE
		ui.close()
		process_payment(actor, tip = action == "tip")
		return TRUE
	if(action != "configure" || !can_configure(actor))
		return FALSE
	var/amount = params["fee"]
	var/title = reject_bad_text(params["name"], max_length = MAX_NAME_LEN, ascii_only = FALSE)
	if(!title || length_char(title) < 3 || !(params["logo"] in linked_card.available_logos) || !isnum(amount) || round(amount) != amount || amount < 0 || amount > linked_card.holopay_max_fee)
		balloon_alert(actor, "проверьте название и сумму")
		return TRUE
	if(merchant_id)
		var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(merchant_id)
		if(!business?.set_commission(actor, params["share"]))
			return FALSE
		var/list/preset = business.register_settings(actor)
		allow_tips = !!params["tips"]
		name = html_encode(title)
		shop_logo = params["logo"]
		force_fee = amount
		preset["tips"] = allow_tips
		preset["name"] = name
		preset["logo"] = shop_logo
		preset["fee"] = force_fee
	else
		linked_card.set_holopay_name(title)
		linked_card.set_holopay_logo(params["logo"])
		linked_card.set_holopay_fee(amount)
		name = linked_card.holopay_name
		shop_logo = linked_card.holopay_logo
		force_fee = linked_card.holopay_fee
		if(actor.mind && actor.get_bank_account() == linked_card.registered_account)
			actor.mind.holopay_preset = list("name" = name, "logo" = shop_logo, "fee" = force_fee)
	return TRUE

/**
 * Links the source card to the holopay. Begins checking if its in range.
 *
 * Parameters:
 * * turf/target - The tile to project the holopay onto
 * * obj/item/card/id/card - The card to link to the holopay
 * Returns:
 * * TRUE - the card was linked
 */
/obj/structure/holopay/proc/assign_card(turf/target, obj/item/card/id/card, mob/living/operator)
	linked_card = card
	desc = "Личная касса. Получатель — [card.registered_account.account_holder]."
	if(!operator && isliving(card.loc))
		operator = card.loc
	name = card.holopay_name
	shop_logo = card.holopay_logo
	force_fee = card.holopay_fee
	if(isliving(operator) && operator.get_bank_account() == card.registered_account)
		var/list/personal = operator.mind?.holopay_preset
		if(personal)
			name = personal["name"]
			shop_logo = personal["logo"]
			force_fee = personal["fee"]
		for(var/datum/cyberpunk_business/business as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(operator))
			if(business.can_accept_holopay(operator, target))
				merchant_id = business.id
				var/list/preset = business.register_settings(operator)
				name = preset["name"] || business.name
				shop_logo = preset["logo"] || "coins"
				force_fee = preset["fee"] || 0
				allow_tips = !!preset["tips"]
				operator_ref = WEAKREF(operator)
				desc = "Касса «[business.name]». Перед оплатой проверьте получателя."
				break
	add_atom_colour("#77abff", FIXED_COLOUR_PRIORITY)
	set_light(2)
	visible_message(span_notice("Появляется голографическая касса."))
	/// Start checking if the source projection is in range
	track(linked_card)
	return TRUE

/obj/structure/holopay/proc/track(atom/movable/thing)
	RegisterSignal(thing, COMSIG_MOVABLE_MOVED, PROC_REF(handle_move))
	var/list/locations = get_nested_locs(thing, include_turf = FALSE)
	for(var/atom/movable/location in locations)
		RegisterSignal(location, COMSIG_MOVABLE_MOVED, PROC_REF(handle_move))

/obj/structure/holopay/proc/untrack(atom/movable/thing)
	UnregisterSignal(thing, COMSIG_MOVABLE_MOVED)
	var/list/locations = get_nested_locs(thing, include_turf = FALSE)
	for(var/atom/movable/location in locations)
		UnregisterSignal(location, COMSIG_MOVABLE_MOVED)

/**
 * A periodic check to see if the projecting card is nearby.
 * Deletes the holopay if not.
 */
/obj/structure/holopay/proc/handle_move(atom/movable/source, atom/old_loc, dir, forced, list/old_locs)
	if(ismovable(old_loc))
		untrack(old_loc)
	if(!IN_GIVEN_RANGE(src, linked_card, max_holo_range))
		dissipate()
		return
	if(ismovable(source.loc))
		track(source.loc)

/**
 * Creates holopay vanishing effects.
 * Deletes the holopay thereafter.
 */
/obj/structure/holopay/proc/dissipate()
	playsound(loc, 'sound/effects/empulse.ogg', 40, TRUE)
	visible_message(span_notice("Голографическая касса сворачивается."))
	qdel(src)

/obj/structure/holopay/proc/payment_recipient()
	if(!merchant_id)
		return linked_card?.registered_account?.account_holder
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(merchant_id)
	return business?.name || "Предприятие недоступно"

/obj/structure/holopay/proc/can_receive_payment()
	if(!linked_card?.registered_account || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	if(!merchant_id)
		return TRUE
	var/mob/living/operator = operator_ref?.resolve()
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(merchant_id)
	return operator?.get_bank_account() == linked_card.registered_account && business?.get_account() && business.can_accept_holopay(operator, src)

/obj/structure/holopay/proc/process_payment(mob/living/user, obj/item/card/id/id_card, tip = FALSE)
	/// Account checks
	id_card ||= user.get_idcard(TRUE)
	if(!id_card?.can_be_used_in_payment(user) || !can_receive_payment())
		balloon_alert(user, "invalid account")
		to_chat(user, span_warning("Нужны действующая карта и доступ к банковской сети."))
		return FALSE
	var/datum/bank_account/payee = id_card.registered_account
	if(payee == linked_card?.registered_account)
		balloon_alert(user, "invalid transaction")
		to_chat(user, span_warning("Нельзя платить самому себе."))
		return FALSE
	if(istype(id_card, /obj/item/card/id/departmental_budget))
		balloon_alert(user, "invalid payment card")
		to_chat(user, span_warning("Для оплаты картой нужен личный счёт."))
		return FALSE
	/// If the user has enough money, ask them the amount or charge the force fee
	var/quoted_fee = force_fee
	var/amount = tip ? 0 : force_fee
	if(!amount)
		var/destination = tip ? "Чаевые для [linked_card.registered_account.account_holder]" : payment_recipient()
		amount = tgui_input_number(user, "[destination]. Сколько перевести? Доступно [payee.account_balance] [MONEY_SYMBOL].", "HoloPay", max_value = payee.account_balance)
	/// Exit checks in case the user cancelled or entered an invalid amount
	if(!amount || QDELETED(user) || QDELETED(src) || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return FALSE
	if(amount <= 0 || round(amount) != amount || quoted_fee != force_fee || id_card?.registered_account != payee || !(id_card in user.get_all_contents()) || !can_receive_payment())
		return FALSE
	if(!id_card.can_be_used_in_payment(user) || !receive_payment(user, amount, payee, tip = tip))
		balloon_alert(user, "insufficient credits")
		to_chat(user, span_warning("Проверьте баланс и доступ к кассе."))
		return FALSE
	return TRUE

/obj/structure/holopay/proc/receive_payment(mob/living/buyer, amount, datum/bank_account/payer, obj/item/holochip/chip, tip = FALSE, sale_label)
	if(!can_receive_payment() || (tip && !allow_tips))
		return FALSE
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(merchant_id)
	if(!holopay_transaction(payer, linked_card.registered_account, amount, sale_label || name, business, operator_ref?.resolve(), tip, chip))
		return FALSE
	to_chat(buyer, span_notice("HoloPay · Оплачено [amount] кр."))
	playsound(src, 'sound/effects/cashregister.ogg', 20, TRUE)
	return TRUE

/// All checks and postings run together without waiting for input. Only the business share is taxable.
/proc/holopay_transaction(datum/bank_account/payer, datum/bank_account/recipient, amount, label, datum/cyberpunk_business/business, mob/living/seller, tip = FALSE, obj/item/holochip/chip)
	if(!isnum(amount) || amount <= 0 || round(amount) != amount || QDELETED(recipient) || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	if((!chip && QDELETED(payer)) || payer == recipient || (chip && payer))
		return FALSE
	var/personal = amount
	if(business)
		if(QDELETED(business) || !business.can_sell(seller) || seller.get_bank_account() != recipient || business.get_account() == payer || business.get_account() == recipient)
			return FALSE
		if(!tip)
			personal = round(amount * business.commission(seller) / 100)
	var/revenue = amount - personal
	var/reason = "HoloPay · [label] · [business ? business.name : recipient.account_holder]"
	if(chip)
		if(!chip.spend(amount, FALSE))
			return FALSE
	else if(!payer.adjust_money(-amount, reason))
		return FALSE
	if(revenue)
		business.record_income(revenue, reason)
	if(personal)
		recipient.adjust_money(personal, reason)
	if(business)
		business.add_history("[tip ? "Чаевые" : "HoloPay"] · [label] · [amount] кр. · предприятию [revenue], [seller.real_name] — [personal] кр.")
	recipient.bank_card_talk("[reason] · получено [amount] кр. · лично [personal] кр.")
	log_econ("[reason] | [payer?.account_holder || "chip"] paid [amount], employee [personal], merchant [revenue]")
	SSblackbox.record_feedback("amount", "credits_transferred", amount)
	return TRUE

/// Rebuild the eligible funding list after the confirmation dialog, including revoked rights.
/mob/living/proc/holopay_sources()
	var/list/accounts = list()
	if(get_bank_account())
		accounts["Личный счёт"] = get_bank_account()
	for(var/datum/cyberpunk_business/business as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(src))
		if(business.can_pay_invoice(src))
			accounts["№[business.id] · [business.name]"] = business.get_account()
	for(var/id in SScyberpunk_corporations.cyberpunk_corporations)
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.cyberpunk_corporations[id]
		if(company.can_manage(src) && company.get_account())
			accounts["Корпорация · [company.name]"] = company.get_account()
	return accounts

/mob/living/proc/can_invoice(mob/living/customer, contact_key)
	if(QDELETED(customer) || customer == src || incapacitated || customer.incapacitated || !has_neural_implant() || !customer.has_neural_implant())
		return FALSE
	if(contact_key)
		var/mob/living/carbon/sender = src
		var/mob/living/carbon/contact = customer
		if(!istype(sender) || !istype(contact) || !contact.get_citylink_interface() || contact.mind.citylink_key != contact_key)
			return FALSE
		var/obj/item/organ/cyberimp/brain/neural_interface/link = sender.get_citylink_interface()
		return link && (mind.citylink_contacts?[contact_key] || link.citylink_directory_group(mind.assigned_role, contact.mind.assigned_role))
	if(istype(loc, /obj/vehicle/sealed/car/cyberpunk))
		return customer.loc == loc
	return isturf(loc) && isturf(customer.loc) && Adjacent(customer)

/mob/living/carbon/human/proc/holopay_contact_error(mob/living/carbon/human/issuer)
	if(!client && (istype(src, /mob/living/carbon/human/cyberpunk_npc) || cyberpunk_npc_profile))
		return "Этот житель не принимает счета HoloPay."
	if(!issuer.Adjacent(src) && !(istype(loc, /obj/vehicle/sealed/car/cyberpunk) && issuer.loc == loc))
		return "Подойдите вплотную к клиенту, чтобы выставить счёт HoloPay."
	if(!client || !mind || !has_neural_implant() || incapacitated)
		return "Клиент не может подтвердить платёж HoloPay."

/mob/living/carbon/human/click_alt(mob/user)
	var/mob/living/carbon/human/issuer = user
	if(!istype(issuer) || issuer == src || issuer.combat_mode)
		return ..()
	var/contact_error = holopay_contact_error(issuer)
	if(contact_error)
		to_chat(issuer, span_warning(contact_error))
		return CLICK_ACTION_BLOCKING
	if(!issuer.mind || !issuer.has_neural_implant() || !issuer.get_bank_account())
		to_chat(issuer, span_warning("Для выставления счёта нужны нейроинтерфейс и личный счёт."))
		return CLICK_ACTION_BLOCKING
	if(!issuer.can_invoice(src))
		balloon_alert(issuer, "подойдите ближе")
		return CLICK_ACTION_BLOCKING
	if(!COOLDOWN_FINISHED(issuer.mind, holopay_request))
		balloon_alert(issuer, "счёт уже отправлен")
		return CLICK_ACTION_BLOCKING
	INVOKE_ASYNC(issuer, TYPE_PROC_REF(/mob/living, compose_holopay_invoice), src)
	return CLICK_ACTION_SUCCESS

/mob/living/verb/send_holopay_invoice()
	set name = "HoloPay — выставить счёт"
	set category = "IC"
	if(incapacitated || !has_neural_implant() || !get_bank_account())
		to_chat(src, span_warning("Для выставления счёта нужны нейроинтерфейс и личный счёт."))
		return
	var/list/customers = list()
	var/list/nearby = istype(loc, /obj/vehicle/sealed/car/cyberpunk) ? loc.contents : view(1, src)
	for(var/mob/living/customer in nearby)
		if(customer.client && can_invoice(customer))
			customers += customer
	if(!length(customers))
		balloon_alert(src, "нет клиентов рядом")
		return
	var/mob/living/customer = tgui_input_list(src, "Кому выставить счёт?", "HoloPay", customers)
	if(customer)
		compose_holopay_invoice(customer)

/mob/living/proc/compose_holopay_invoice(mob/living/customer, contact_key)
	if(!mind || !get_bank_account() || !can_invoice(customer, contact_key))
		return
	var/datum/mind/issuer = mind
	var/datum/mind/client_identity = customer.mind
	var/list/shops = list("Частная услуга" = null)
	for(var/datum/cyberpunk_business/shop as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(src))
		if(shop.can_sell(src))
			shops["№[shop.id] · [shop.name]"] = shop
	var/choice = length(shops) > 1 ? tgui_input_list(src, "Кому направить оплату?", "HoloPay", shops) : "Частная услуга"
	if(!choice)
		return
	var/datum/cyberpunk_business/business = shops[choice]
	var/is_business = !!business
	var/label = reject_bad_text(tgui_input_text(src, "За что платит клиент?", "HoloPay", max_length = 60), max_length = 60, ascii_only = FALSE)
	if(!label)
		return
	var/amount = tgui_input_number(src, "Стоимость услуги, кр.", "HoloPay", max_value = 100000, min_value = 1, round_value = TRUE)
	if(!amount || !can_invoice(customer, contact_key) || issuer != mind || client_identity != customer.mind || (is_business && !business?.can_sell(src)))
		return
	if(!COOLDOWN_FINISHED(issuer, holopay_request))
		balloon_alert(src, "счёт уже отправлен")
		return
	COOLDOWN_START(issuer, holopay_request, 10 SECONDS)
	var/datum/bank_account/recipient = get_bank_account()
	var/list/accounts = customer.holopay_sources()
	var/quote = "[real_name] · [choice]\n[label] · [amount] кр."
	var/source = tgui_input_list(customer, "[quote]\nВыберите счёт для оплаты или отмените запрос.", "HoloPay", accounts, timeout = 30 SECONDS)
	var/datum/bank_account/payer = source ? accounts[source] : null
	if(!source || !payer || !can_invoice(customer, contact_key) || tgui_alert(customer, "[quote]\nСписать со счёта «[source]»?", "HoloPay", list("Оплатить", "Отказаться"), timeout = 20 SECONDS) != "Оплатить")
		to_chat(src, span_warning("HoloPay · Счёт не принят."))
		return
	if(!can_invoice(customer, contact_key) || issuer != mind || client_identity != customer.mind || customer.holopay_sources()[source] != payer || get_bank_account() != recipient \
		|| (is_business && !business?.can_sell(src)) || !holopay_transaction(payer, recipient, amount, label, business, src))
		to_chat(src, span_warning("HoloPay · Платёж не прошёл."))
		to_chat(customer, span_warning("HoloPay · Платёж не прошёл."))
		return
	to_chat(customer, span_notice("HoloPay · [label] · оплачено [amount] кр."))
