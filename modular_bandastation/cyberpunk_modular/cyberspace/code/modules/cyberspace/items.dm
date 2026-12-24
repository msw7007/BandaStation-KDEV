// Cyberpunk 13 cyberspace: network storage and dedigitizer.
// Split from cyberimp internals; keep gameplay logic out of organ item definitions.

/obj/item/cyberspace_storage
	name = "network storage"
	desc = "A compressed piece of network storage. It needs a dedigitizer to become physical loot."
	icon = 'icons/obj/economy.dmi'
	icon_state = "holochip"
	w_class = WEIGHT_CLASS_SMALL
	var/list/reward_types = list(
		/obj/item/holochip = 500,
		/obj/item/stack/ore/iron = 2,
		/obj/item/stack/ore/glass = 2,
	)

/obj/item/cyberspace_storage/proc/dedigitize(atom/output_location, mob/user)
	if(!output_location)
		output_location = drop_location()
	if(!output_location)
		return FALSE

	for(var/reward_type in reward_types)
		var/reward_amount = reward_types[reward_type]
		new reward_type(output_location, reward_amount)

	if(user)
		to_chat(user, span_notice("[src] unfolds into physical resources."))
	qdel(src)
	return TRUE

/obj/item/cyberspace_storage/reward
	name = "dense network storage"
	desc = "A denser piece of network storage taken from an aggressive Veil program."
	reward_types = list(
		/obj/item/holochip = 750,
		/obj/item/stack/ore/iron = 3,
		/obj/item/stack/ore/titanium = 1,
	)

/obj/machinery/dedigitizer
	name = "dedigitizer"
	desc = "A machine that unfolds network storage into physical items."
	icon = 'icons/obj/machines/bitrunning.dmi'
	icon_state = "byteforge"
	base_icon_state = "byteforge"
	density = TRUE
	anchored = TRUE
	circuit = /obj/item/circuitboard/machine/dedigitizer

/obj/machinery/dedigitizer/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/dedigitizer/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(user, tool)

/obj/machinery/dedigitizer/attackby(obj/item/attacking_item, mob/user, list/modifiers, list/attack_modifiers)
	if(istype(attacking_item, /obj/item/cyberspace_storage))
		var/obj/item/cyberspace_storage/storage = attacking_item
		flash()
		storage.dedigitize(drop_location(), user)
		return TRUE
	return ..()

/obj/machinery/dedigitizer/proc/flash()
	flick("byteforge_prespawn", src)
	playsound(src, 'sound/effects/magic/blink.ogg', 50, TRUE)
	do_sparks(3, TRUE, loc, spark_type = /datum/effect_system/basic/spark_spread/quantum)

/obj/structure/cyberspace_ice_bath
	name = "ванна"
	desc = "Ванна на двоих. Перетащите на неё персонажа, чтобы погрузиться. Альт-клик переключает режим."
	icon = 'icons/obj/cp13_bath.dmi'
	icon_state = "bath"
	density = FALSE
	anchored = TRUE
	can_buckle = TRUE
	buckle_lying = 90
	buckle_prevents_pull = TRUE
	max_buckled_mobs = 2
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5)
	var/capacity = 120
	var/absorbing = FALSE
	var/has_liquid = FALSE
	/// One cooling timer per occupant so cooling starts after five full seconds in ice.
	var/list/cooling_timers

/obj/structure/cyberspace_ice_bath/jacuzzi
	name = "джакузи"
	desc = "Джакузи на троих. Перетащите на него персонажа, чтобы погрузиться. Альт-клик переключает режим."
	icon_state = "jacuzzi"
	capacity = 180
	max_buckled_mobs = 3
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 8)

/obj/structure/cyberspace_ice_bath/Initialize(mapload)
	. = ..()
	// Preserve the poured mixture so warm water does not consume the cooling ice immediately.
	create_reagents(capacity, REFILLABLE | DRAINABLE | AMOUNT_VISIBLE | NO_REACT)
	RegisterSignal(reagents, COMSIG_REAGENTS_HOLDER_UPDATED, PROC_REF(on_contents_changed))

/obj/structure/cyberspace_ice_bath/Destroy()
	UnregisterSignal(reagents, COMSIG_REAGENTS_HOLDER_UPDATED)
	if(datum_flags & DF_ISPROCESSING)
		STOP_PROCESSING(SSobj, src)
	for(var/mob/living/bather as anything in cooling_timers)
		deltimer(cooling_timers[bather])
	cooling_timers = null
	return ..()

/obj/structure/cyberspace_ice_bath/examine(mob/user)
	. = ..()
	var/ice_amount = reagents.get_reagent_amount(/datum/reagent/consumable/ice)
	. += span_notice("Места [length(buckled_mobs)]/[max_buckled_mobs]. Жидкость [round(reagents.total_volume, 0.1)]/[capacity] ед. Лёд [round(ice_amount, 0.1)] ед.")
	. += span_notice(absorbing ? "Режим «Впитывание». Кожа впитывает жидкость по 0,1 ед. за тик." : "Режим «Набор». Жидкость плещется в ванне.")
	if(ice_amount > 0)
		. += span_notice("Лёд снимает 1 ед. перегрева каждые 5 секунд у погружённых, даже при подключении к Сети.")

/obj/structure/cyberspace_ice_bath/click_alt(mob/user)
	absorbing = !absorbing
	balloon_alert(user, absorbing ? "впитывание" : "набор")
	update_immersion_processing()
	return CLICK_ACTION_SUCCESS

/obj/structure/cyberspace_ice_bath/update_overlays()
	. = ..()
	if(has_liquid)
		. += "[icon_state]_liquid"

/obj/structure/cyberspace_ice_bath/is_buckle_possible(mob/living/target, force, check_loc)
	return iscarbon(target) && ..()

/obj/structure/cyberspace_ice_bath/post_buckle_mob(mob/living/buckled_mob)
	. = ..()
	if(has_liquid)
		playsound(src, 'sound/effects/splash.ogg', 35, TRUE)
	update_immersion_processing()

/obj/structure/cyberspace_ice_bath/post_unbuckle_mob(mob/living/unbuckled_mob)
	. = ..()
	cancel_ice_cooling(unbuckled_mob)
	update_immersion_processing()

/obj/structure/cyberspace_ice_bath/buckle_feedback(mob/living/being_buckled, mob/buckler)
	if(being_buckled == buckler)
		being_buckled.visible_message(span_notice("[buckler] погружается в [src]."), span_notice("Вы погружаетесь в [src]."))
	else
		being_buckled.visible_message(span_notice("[buckler] помогает [being_buckled] погрузиться в [src]."), span_notice("[buckler] погружает вас в [src]."))

/obj/structure/cyberspace_ice_bath/unbuckle_feedback(mob/living/unbuckled_mob, mob/unbuckler)
	if(unbuckled_mob == unbuckler)
		unbuckled_mob.visible_message(span_notice("[unbuckler] выбирается из [src]."), span_notice("Вы выбираетесь из [src]."))
	else
		unbuckled_mob.visible_message(span_notice("[unbuckler] поднимает [unbuckled_mob] из [src]."), span_notice("[unbuckler] поднимает вас из [src]."))

/obj/structure/cyberspace_ice_bath/proc/on_contents_changed()
	SIGNAL_HANDLER
	var/is_filled = reagents.total_volume > 0
	if(has_liquid != is_filled)
		has_liquid = is_filled
		update_appearance(UPDATE_OVERLAYS)
	update_immersion_processing()

/obj/structure/cyberspace_ice_bath/proc/update_immersion_processing()
	if(QDELETED(src))
		return
	if(absorbing && has_liquid && has_buckled_mobs())
		START_PROCESSING(SSobj, src)
	else if(datum_flags & DF_ISPROCESSING)
		STOP_PROCESSING(SSobj, src)

	var/has_ice = reagents.has_reagent(/datum/reagent/consumable/ice)
	for(var/mob/living/bather as anything in buckled_mobs)
		if(!has_ice)
			cancel_ice_cooling(bather)
		else if(!cooling_timers?[bather])
			LAZYSET(cooling_timers, bather, addtimer(CALLBACK(src, PROC_REF(cool_occupant), bather), 5 SECONDS, TIMER_STOPPABLE))

/obj/structure/cyberspace_ice_bath/proc/cancel_ice_cooling(mob/living/bather)
	var/timer_id = cooling_timers?[bather]
	if(timer_id)
		deltimer(timer_id)
		LAZYREMOVE(cooling_timers, bather)

/obj/structure/cyberspace_ice_bath/proc/cool_occupant(mob/living/bather)
	LAZYREMOVE(cooling_timers, bather)
	if(QDELETED(bather) || bather.buckled != src || !reagents.has_reagent(/datum/reagent/consumable/ice))
		return
	if(bather.stat != DEAD && bather.chromity_overheat > 0)
		bather.adjust_chromity_overheat(-1, respect_floor = TRUE)
	LAZYSET(cooling_timers, bather, addtimer(CALLBACK(src, PROC_REF(cool_occupant), bather), 5 SECONDS, TIMER_STOPPABLE))

/obj/structure/cyberspace_ice_bath/process(seconds_per_tick)
	if(!absorbing || !has_liquid || !has_buckled_mobs())
		return PROCESS_KILL
	for(var/mob/living/carbon/bather in buckled_mobs.Copy())
		if(bather.buckled == src && bather.stat != DEAD)
			reagents.trans_to(bather, 0.1, methods = PATCH, show_message = FALSE)

/proc/get_redeemed_veil_reward_keys()
	var/static/list/redeemed_keys = list()
	return redeemed_keys

/proc/is_veil_reward_key_redeemed(key)
	if(!key)
		return TRUE
	return !!get_redeemed_veil_reward_keys()[key]

/proc/redeem_veil_reward_key(key)
	if(!key || is_veil_reward_key_redeemed(key))
		return FALSE
	get_redeemed_veil_reward_keys()[key] = TRUE
	for(var/mob/living/living_mob as anything in GLOB.mob_living_list)
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = living_mob.get_neural_interface()
		interface?.remove_veil_reward_key(key)
	return TRUE

/proc/generate_veil_reward_key()
	return uppertext(copytext(md5("[world.time]-[world.realtime]-[rand(1, 999999)]-[rand(1, 999999)]"), 1, CYBERSPACE_VEIL_REWARD_KEY_LENGTH + 1))

/proc/get_veil_reward_key_seed(key)
	var/seed = 0
	for(var/i in 1 to length(key))
		seed += text2ascii(key, i)
	return seed

/proc/create_veil_reward_from_key(key, level, atom/output_location, mob/user)
	if(!output_location)
		return null
	level = clamp(round(level), 1, CYBERSPACE_VEIL_DATA_VAULT_MAX_LEVEL)
	var/seed = get_veil_reward_key_seed(key)
	if(level >= 3 || (seed % 2))
		var/obj/item/cyberdemon_disk/veil/disk = new(output_location)
		disk.build_from_veil_key(key, level)
		if(level == CYBERSPACE_VEIL_DATA_VAULT_MAX_LEVEL)
			disk.add_file(new /datum/computer_file/program/demon_compiler)
		if(user)
			to_chat(user, span_notice("[disk] materializes from the decoded Veil key."))
		return disk

	var/list/reward_types = list(
		/obj/item/holochip,
		/obj/item/stack/ore/gold,
		/obj/item/stack/ore/titanium,
		/obj/item/stock_parts/power_store/cell/high,
	)
	var/reward_type = reward_types[(seed % length(reward_types)) + 1]
	var/reward_amount = max(1, level * 2)
	if(ispath(reward_type, /obj/item/holochip))
		reward_amount = 500 * level
	var/obj/item/reward = new reward_type(output_location, reward_amount)
	if(user)
		to_chat(user, span_notice("[reward] materializes from the decoded Veil key."))
	return reward

/obj/item/cyberspace_old_data_chip
	name = "old data chip"
	desc = "A brittle chip torn out of an ancient Veil data vault. Use it to burn its reward key into your neural interface."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "datadisk1"
	w_class = WEIGHT_CLASS_SMALL
	var/reward_key
	var/reward_level = 1

/obj/item/cyberspace_old_data_chip/Initialize(mapload)
	. = ..()
	if(!reward_key)
		reward_key = generate_veil_reward_key()
	reward_level = clamp(round(reward_level), 1, CYBERSPACE_VEIL_DATA_VAULT_MAX_LEVEL)

/obj/item/cyberspace_old_data_chip/proc/record_key(mob/living/user)
	if(!istype(user))
		return FALSE
	if(is_veil_reward_key_redeemed(reward_key))
		to_chat(user, span_warning("[src]'s key has already been spent."))
		return FALSE
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = user.get_neural_interface()
	if(!interface || !interface.is_implant_functional())
		to_chat(user, span_warning("You need a functional neural interface to remember [src]'s key."))
		return FALSE
	if(!interface.remember_veil_reward_key(reward_key, reward_level))
		to_chat(user, span_warning("[src]'s key cannot be recorded."))
		return FALSE
	to_chat(user, span_notice("You burn Veil reward key <b>[reward_key]</b> into your neural memory."))
	return TRUE

/obj/item/cyberspace_old_data_chip/pickup(mob/user)
	. = ..()
	if(record_key(user))
		qdel(src)

/obj/item/cyberspace_old_data_chip/attack_self(mob/living/user, modifiers)
	if(!istype(user))
		return ..()
	if(record_key(user))
		qdel(src)
	return TRUE

/obj/machinery/veil_decipherizer
	name = "Veil decipherizer"
	desc = "A hardline decoder that consumes one remembered Veil reward key and prints a physical reward."
	icon = 'icons/obj/machines/bitrunning.dmi'
	icon_state = "byteforge"
	base_icon_state = "byteforge"
	density = TRUE
	anchored = TRUE
	circuit = null

/obj/machinery/veil_decipherizer/attack_hand(mob/living/user, list/modifiers)
	if(!istype(user))
		return ..()
	if(machine_stat & (BROKEN|NOPOWER))
		to_chat(user, span_warning("[src] is offline."))
		return TRUE
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = user.get_neural_interface()
	if(!interface || !interface.is_implant_functional())
		to_chat(user, span_warning("You need a functional neural interface to feed [src] a remembered Veil key."))
		return TRUE
	var/key = interface.choose_veil_reward_key(user)
	if(!key)
		return TRUE
	var/level = interface.veil_reward_keys?[key] || 1
	if(!redeem_veil_reward_key(key))
		to_chat(user, span_warning("The key is already spent."))
		return TRUE
	flash()
	create_veil_reward_from_key(key, level, drop_location(), user)
	return TRUE

/obj/machinery/veil_decipherizer/proc/flash()
	flick("byteforge_prespawn", src)
	playsound(src, 'sound/effects/magic/blink.ogg', 50, TRUE)
	do_sparks(5, TRUE, loc, spark_type = /datum/effect_system/basic/spark_spread/quantum)

/obj/machinery/cyberspace_terminal
	name = "cyberspace access terminal"
	desc = "A hardline terminal that lets a neural-interface user project into the local network layer."
	icon = 'icons/obj/machines/telecomms.dmi'
	icon_state = "comm_server"
	base_icon_state = "comm_server"
	density = TRUE
	anchored = TRUE
	circuit = /obj/item/circuitboard/machine/cyberspace_terminal

/obj/machinery/cyberspace_terminal/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/cyberspace_terminal/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(user, tool)

/obj/machinery/cyberspace_terminal/proc/toggle_cyberspace_access(mob/living/user)
	if(!istype(user))
		return FALSE
	if(machine_stat & (BROKEN|NOPOWER))
		to_chat(user, span_warning("[src] is offline."))
		return TRUE
	if(user.cyberspace_session)
		return user.stop_cyberspace_session()
	return user.start_cyberspace_session(CYBERSPACE_MODE_AVATAR, src)

/obj/machinery/cyberspace_terminal/attack_hand(mob/living/user, list/modifiers)
	if(!istype(user))
		return ..()
	toggle_cyberspace_access(user)
	return TRUE

/obj/machinery/cyberspace_terminal/attack_hand_secondary(mob/living/user, list/modifiers)
	if(!istype(user))
		return ..()
	toggle_cyberspace_access(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/proc/get_cyberspace_engram_host(datum/weakref/mind_ref, datum/weakref/original_body_ref)
	var/datum/mind/identity = mind_ref?.resolve()
	if(!identity)
		return null
	var/mob/living/original_body = original_body_ref?.resolve()
	var/datum/cyberspace_session/session = original_body?.cyberspace_session
	if(session?.active && session.engram_mind_ref?.resolve() == identity)
		return original_body
	return identity.current

/obj/item/cyberspace_engram_chip
	name = "чип энграммы"
	desc = "Носитель цифрового сознания. Активируйте в руке, чтобы установить в нейроинтерфейс. Альфа-блокатор подавляет захват тела."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "datadisk1"
	w_class = WEIGHT_CLASS_SMALL
	var/datum/weakref/bound_body_ref
	var/datum/weakref/bound_mind_ref
	var/transition_blocked_until = 0

/obj/item/cyberspace_engram_chip/proc/get_bound_body()
	return get_cyberspace_engram_host(bound_mind_ref, bound_body_ref)

/obj/item/cyberspace_engram_chip/Destroy(force)
	disconnect_host()
	var/mob/living/bound_body = get_bound_body()
	bound_body?.cyberspace_session?.on_engram_anchor_destroyed(src)
	bound_body_ref = null
	bound_mind_ref = null
	return ..()

/obj/item/cyberspace_engram_chip/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	disconnect_host()
	var/mob/living/bound_body = get_bound_body()
	bound_body?.cyberspace_session?.on_engram_anchor_destroyed(src, power_loss = TRUE)

/obj/item/cyberspace_engram_chip/proc/bind_body(mob/living/target, mob/user)
	if(host || !istype(target) || !target.mind || target.engram_link)
		return FALSE
	if(bound_mind_ref?.resolve() && bound_mind_ref != WEAKREF(target.mind))
		to_chat(user || target, span_warning("На носителе уже записана другая энграмма."))
		return FALSE
	bound_body_ref = WEAKREF(target)
	bound_mind_ref = WEAKREF(target.mind)
	to_chat(user || target, span_notice("Сигнатура [target] записана."))
	return TRUE

/obj/item/cyberspace_engram_chip/proc/eject_bound_engram(mob/living/user)
	if(host)
		return FALSE
	var/mob/living/bound_body = get_bound_body()
	if(!bound_body)
		to_chat(user, span_warning("На чипе нет энграммы."))
		return FALSE
	if(world.time < transition_blocked_until || world.time < bound_body.cyberspace_transition_blocked_until)
		to_chat(user, span_warning("Канал переноса энграммы пока занят."))
		return FALSE
	if(bound_body.is_projected_into_cyberspace())
		to_chat(user, span_warning("[bound_body] уже в Сети."))
		return FALSE
	if(!bound_body.start_cyberspace_session(CYBERSPACE_MODE_ENGRAM, src))
		return FALSE
	to_chat(user || bound_body, span_notice("Энграмма [bound_body] вышла в Сеть."))
	return TRUE

/obj/item/cyberspace_engram_chip/proc/receive_engram(mob/living/user)
	if(host)
		return FALSE
	var/mob/living/bound_body = get_bound_body()
	if(!bound_body || !bound_body.cyberspace_session || bound_body.cyberspace_session.mode != CYBERSPACE_MODE_ENGRAM)
		to_chat(user, span_warning("Нет активной энграммы для приёма."))
		return FALSE
	if(bound_body.cyberspace_session.get_engram_anchor() != src)
		to_chat(user, span_warning("Энграмма связана с другим носителем."))
		return FALSE
	if(!bound_body.cyberspace_session.can_return_to_body())
		to_chat(user, span_warning("Сигнал слишком слабый. Энграмме нужно подойти ближе к якорю."))
		return FALSE
	bound_body.cyberspace_session.end_session()
	transition_blocked_until = world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK
	bound_body.cyberspace_transition_blocked_until = max(bound_body.cyberspace_transition_blocked_until, transition_blocked_until)
	to_chat(user || bound_body, span_notice("Энграмма [bound_body] вернулась. Канал переноса занят на [DisplayTimeText(CYBERSPACE_ENGRAM_TRANSFER_BLOCK)]."))
	return TRUE

/obj/item/cyberspace_engram_chip/attack_self(mob/living/user, modifiers)
	if(!istype(user) || host)
		return ..()
	var/mob/living/bound_body = get_bound_body()
	if(bound_body && bound_body != user && user.has_neural_implant())
		var/choice = tgui_alert(user, "В чипе [bound_body.real_name]. Без альфа-блокатора энграмма со временем сможет перехватить управление телом.", "Нейроинтерфейс", list("Установить", "Передача", "Отмена"))
		if(QDELETED(src) || !user.is_holding(src) || user.incapacitated || get_bound_body() != bound_body)
			return TRUE
		if(choice == "Установить")
			if(!connect_host(user))
				to_chat(user, span_warning("Подключение невозможно. Проверьте нейроинтерфейс и связь энграммы с чипом."))
			return TRUE
		if(choice != "Передача")
			return TRUE
	if(bound_body && bound_body.cyberspace_session && bound_body.cyberspace_session.mode == CYBERSPACE_MODE_ENGRAM)
		receive_engram(user)
	else
		eject_bound_engram(user)
	return TRUE

/obj/machinery/engrammator
	name = "энграмматор"
	desc = "Сервер для переноса сознания в Сеть и записи энграмм на чипы."
	icon = 'icons/obj/machines/telecomms.dmi'
	icon_state = "comm_server"
	base_icon_state = "comm_server"
	density = TRUE
	anchored = TRUE
	circuit = /obj/item/circuitboard/machine/engrammator
	var/datum/weakref/bound_body_ref
	var/datum/weakref/bound_mind_ref
	var/obj/item/cyberspace_engram_chip/inserted_chip

/obj/machinery/engrammator/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/engrammator/crowbar_act(mob/living/user, obj/item/tool)
	if(!can_crowbar_deconstruct() || !tool.use_tool(src, user, 2 SECONDS, volume = 50) || !can_crowbar_deconstruct())
		return ITEM_INTERACT_BLOCKING
	// A chip or an engram can connect while the crowbar action is in progress.
	var/mob/living/bound_body = get_bound_body()
	if(inserted_chip || bound_body?.cyberspace_session?.get_engram_anchor() == src)
		balloon_alert(user, "сначала отключите чип и энграмму!")
		return ITEM_INTERACT_BLOCKING
	deconstruct(TRUE)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/engrammator/Destroy(force)
	var/mob/living/bound_body = get_bound_body()
	bound_body?.cyberspace_session?.on_engram_anchor_destroyed(src)
	bound_body_ref = null
	bound_mind_ref = null
	QDEL_NULL(inserted_chip)
	return ..()

/obj/machinery/engrammator/proc/get_bound_body()
	return get_cyberspace_engram_host(bound_mind_ref, bound_body_ref)

/obj/machinery/engrammator/proc/bind_body(mob/living/target, mob/user)
	if(!istype(target) || !target.mind)
		return FALSE
	if(bound_mind_ref?.resolve() && bound_mind_ref != WEAKREF(target.mind))
		to_chat(user || target, span_warning("На носителе уже записана другая энграмма."))
		return FALSE
	bound_body_ref = WEAKREF(target)
	bound_mind_ref = WEAKREF(target.mind)
	to_chat(user || target, span_notice("Сигнатура [target] записана."))
	return TRUE

/obj/machinery/engrammator/proc/insert_engram_chip(obj/item/cyberspace_engram_chip/chip, mob/user)
	if(QDELETED(chip) || inserted_chip == chip || chip.host)
		return FALSE
	if(inserted_chip)
		eject_engram_chip(user)
	if(user)
		if(!user.transferItemToLoc(chip, src))
			return FALSE
	else
		chip.forceMove(src)
	inserted_chip = chip
	to_chat(user, span_notice("Чип подключён к энграмматору."))
	return TRUE

/obj/machinery/engrammator/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == inserted_chip)
		inserted_chip = null

/obj/machinery/engrammator/proc/eject_engram_chip(mob/user)
	if(!inserted_chip)
		to_chat(user, span_warning("В энграмматоре нет чипа."))
		return FALSE
	var/obj/item/cyberspace_engram_chip/chip = inserted_chip
	inserted_chip = null
	chip.forceMove(drop_location())
	if(user)
		user.put_in_hands(chip)
		to_chat(user, span_notice("Чип извлечён из энграмматора."))
	return TRUE

/obj/machinery/engrammator/proc/receive_stored_engram(mob/living/user)
	var/mob/living/bound_body = get_bound_body()
	if(!bound_body || !bound_body.cyberspace_session || bound_body.cyberspace_session.mode != CYBERSPACE_MODE_ENGRAM)
		to_chat(user, span_warning("Нет активной энграммы для приёма."))
		return FALSE
	if(bound_body.cyberspace_session.get_engram_anchor() != src)
		to_chat(user, span_warning("Энграмма связана с другим носителем."))
		return FALSE
	if(!bound_body.cyberspace_session.can_return_to_body())
		to_chat(user, span_warning("Сигнал слишком слабый. Энграмме нужно подойти ближе к якорю."))
		return FALSE
	bound_body.cyberspace_session.end_session()
	bound_body.cyberspace_transition_blocked_until = max(bound_body.cyberspace_transition_blocked_until, world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK)
	to_chat(user || bound_body, span_notice("Энграмма [bound_body] вернулась. Канал переноса занят на [DisplayTimeText(CYBERSPACE_ENGRAM_TRANSFER_BLOCK)]."))
	return TRUE

/obj/machinery/engrammator/proc/eject_stored_engram(mob/living/user)
	var/mob/living/bound_body = get_bound_body()
	if(!bound_body)
		if(!user || user.engram_link || user.is_projected_into_cyberspace() || world.time < user.cyberspace_transition_blocked_until)
			to_chat(user, span_warning("Нейроканал занят. Запись недоступна."))
			return FALSE
		if(!bind_body(user, user))
			return FALSE
		bound_body = user
	if(world.time < bound_body.cyberspace_transition_blocked_until)
		to_chat(user, span_warning("Канал переноса энграммы пока занят."))
		return FALSE
	if(bound_body.is_projected_into_cyberspace())
		to_chat(user, span_warning("[bound_body] уже в Сети."))
		return FALSE
	if(!bound_body.start_cyberspace_session(CYBERSPACE_MODE_ENGRAM, src))
		return FALSE
	to_chat(user || bound_body, span_notice("Энграмма [bound_body] вышла в Сеть."))
	return TRUE

/obj/machinery/engrammator/proc/write_active_engram_to_chip(mob/living/user)
	if(QDELETED(inserted_chip) || inserted_chip.loc != src)
		return FALSE
	var/mob/living/bound_body = get_bound_body()
	if(!bound_body || !bound_body.cyberspace_session || bound_body.cyberspace_session.mode != CYBERSPACE_MODE_ENGRAM)
		return FALSE
	if(bound_body.cyberspace_session.get_engram_anchor() != src)
		return FALSE
	if(!bound_body.cyberspace_session.can_transfer_engram(inserted_chip, user) || !inserted_chip.bind_body(bound_body, user))
		return FALSE
	bound_body.cyberspace_session.set_engram_anchor(inserted_chip)
	bound_body.cyberspace_transition_blocked_until = max(bound_body.cyberspace_transition_blocked_until, world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK)
	inserted_chip.transition_blocked_until = max(inserted_chip.transition_blocked_until, world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK)
	to_chat(user, span_notice("Энграмма [bound_body] перенесена на чип."))
	return TRUE

/obj/machinery/engrammator/proc/operate(mob/living/user)
	if(!istype(user))
		return FALSE
	if(machine_stat & (BROKEN|NOPOWER))
		to_chat(user, span_warning("Энграмматор отключён."))
		return FALSE
	var/mob/living/bound_body = get_bound_body()
	if(inserted_chip)
		if(bound_body?.cyberspace_session?.get_engram_anchor() == src && bound_body.cyberspace_session.mode == CYBERSPACE_MODE_ENGRAM)
			return write_active_engram_to_chip(user)
		var/mob/living/chip_body = inserted_chip.get_bound_body()
		if(chip_body && chip_body.cyberspace_session && chip_body.cyberspace_session.mode == CYBERSPACE_MODE_ENGRAM)
			return inserted_chip.receive_engram(user)
		return inserted_chip.eject_bound_engram(user)
	if(bound_body && bound_body.cyberspace_session && bound_body.cyberspace_session.mode == CYBERSPACE_MODE_ENGRAM)
		return receive_stored_engram(user)
	return eject_stored_engram(user)

/obj/machinery/engrammator/attack_hand(mob/living/user, list/modifiers)
	if(!istype(user))
		return ..()
	operate(user)
	return TRUE

/obj/machinery/engrammator/attackby(obj/item/attacking_item, mob/user, list/modifiers, list/attack_modifiers)
	if(istype(attacking_item, /obj/item/cyberspace_engram_chip))
		return insert_engram_chip(attacking_item, user)
	return ..()

/obj/machinery/engrammator/click_alt(mob/user)
	if(eject_engram_chip(user))
		return CLICK_ACTION_SUCCESS
	return ..()

/datum/cyberspace_demon
	var/memory_archive_id
	var/demon_name = "blank demon"
	var/description = "An unfinished network ability."
	var/effect = CYBER_DEMON_EFFECT_BURN
	var/effect_power = 1
	var/cast_time = 2 SECONDS
	/// Distance before physical application slows down.
	var/physical_range = 6
	/// Distance beyond which a direct deployment cannot affect its target.
	var/network_range = 12
	var/list/datum/cyberpunk_crypto_key/blocking_keys = list()
	var/duration = 0
	var/list/special_effects = list()
	var/memory_cost = 1
	var/manufacturer = "Independent"
	var/prebuilt = FALSE
	var/net_data_cost = 0
	var/psychic_damage = CYBER_DEMON_DEFAULT_PSYCHIC_DAMAGE
	var/stamina_cost = CYBER_DEMON_BASE_STAMINA_COST
	var/activation_delay = CYBER_DEMON_DEFAULT_ACTIVATION_DELAY
	var/effect_frequency = CYBER_DEMON_DEFAULT_FREQUENCY
	var/target_attribute = ATTRIBUTE_STRENGTH
	var/target_skill = SKILL_HACKING
	/// Combined buffs can route their temporary bonus to either stat family.
	var/affects_attribute = FALSE
	var/cooldown = 0
	var/tmp/next_use = 0
	/// Single-mode builds carry one profile. Dual builds store their physical profile alongside the network one.
	var/deployment_mode = "both"
	var/datum/cyberspace_demon/physical_profile
	var/datum/weakref/parent_program
	var/tmp/integrity = 100

/datum/cyberspace_demon/New()
	. = ..()
	if(!islist(special_effects))
		special_effects = list()

/datum/cyberspace_demon/Destroy(force)
	QDEL_NULL(physical_profile)
	parent_program = null
	return ..()

/datum/cyberspace_demon/proc/profile_for(physical_world) as /datum/cyberspace_demon
	if(deployment_mode != "both" && deployment_mode != (physical_world ? "physical" : "network"))
		return null
	return (physical_world && physical_profile) ? physical_profile : src

/datum/cyberspace_demon/proc/get_memory_archive_id()
	return memory_archive_id || "demon:[REF(src)]"

/datum/cyberspace_demon/proc/copy(development_copy = FALSE)
	var/datum/cyberspace_demon/new_demon = new type
	new_demon.demon_name = development_copy ? "[demon_name] copy" : demon_name
	new_demon.description = development_copy ? "Editable development copy of [demon_name]." : description
	new_demon.effect = effect
	new_demon.effect_power = effect_power
	new_demon.cast_time = cast_time
	new_demon.physical_range = physical_range
	new_demon.network_range = network_range
	new_demon.blocking_keys = blocking_keys.Copy()
	new_demon.duration = duration
	new_demon.special_effects = special_effects.Copy()
	new_demon.memory_cost = memory_cost
	new_demon.manufacturer = manufacturer
	new_demon.prebuilt = development_copy ? FALSE : prebuilt
	new_demon.net_data_cost = net_data_cost
	new_demon.psychic_damage = psychic_damage
	new_demon.stamina_cost = stamina_cost
	new_demon.activation_delay = activation_delay
	new_demon.effect_frequency = effect_frequency
	new_demon.target_attribute = target_attribute
	new_demon.target_skill = target_skill
	new_demon.affects_attribute = affects_attribute
	new_demon.cooldown = cooldown
	new_demon.deployment_mode = deployment_mode
	if(physical_profile)
		new_demon.physical_profile = physical_profile.copy()
		new_demon.physical_profile.parent_program = WEAKREF(new_demon)
	return new_demon

/datum/cyberspace_demon/proc/get_effective_power(mob/living/caster, physical_world = FALSE)
	var/power = effect_power
	if(caster?.cyberdemon_has_botanist())
		power *= 1.25
	var/power_bonus = caster?.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 1) || 0
	if(power_bonus > 0)
		power *= 1 + (power_bonus / 100)
	power *= caster ? caster.cyberdemon_next_power_multiplier : 1
	var/synergy = caster?.get_corporate_synergy_multiplier(manufacturer) || 1
	power *= synergy
	if(is_hostile_negative_effect(power))
		power *= SScyberpunk_corporations.cyberpunk_corporate_edict_multiplier(manufacturer, list("benn_chem_recycling", "ryaznov_overload_loop", "starlight_suppression_loop"), 1, 1.1)
	power *= caster?.cyberspace_session?.get_free_engram_power_multiplier() || 1
	if(physical_world)
		power *= CYBER_DEMON_PHYSICAL_WORLD_MULTIPLIER
	var/master_chance = caster?.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 6, "value_1") || 0
	var/master_multiplier = caster?.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 6, "value_2") || 0
	if(master_chance > 0 && master_multiplier > 0 && prob(master_chance))
		power *= master_multiplier
	return power ? sign(power) * max(1, round(abs(power), 1)) : 0

/datum/cyberspace_demon/proc/get_effective_cast_time(mob/living/caster)
	var/effective_cast_time = cast_time * (caster?.cyberspace_session?.demon_multiplier(CYBER_DEMON_EFFECT_INTERACTION_SPEED) || 1)
	if(caster?.cp13_light_brain())
		effective_cast_time *= 0.8
	if(caster?.cyberdemon_has_botanist())
		effective_cast_time *= 0.75
	var/prepare_bonus = caster?.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 1) || 0
	if(prepare_bonus > 0)
		effective_cast_time *= max(0, 1 - (prepare_bonus / 100))
	effective_cast_time *= caster ? caster.cyberdemon_next_prepare_multiplier : 1
	if(effect == CYBER_DEMON_EFFECT_MOVEMENT && SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(manufacturer) == CYBERPUNK_CORP_STARLIGHT)
		effective_cast_time /= cyberpunk_property_edict_multiplier(caster, CYBERPUNK_CORP_STARLIGHT, "starlight_phase_tuning")
	return max(0, round(effective_cast_time))

/datum/cyberspace_demon/proc/get_effective_cooldown(mob/living/caster)
	var/effective_cooldown = cooldown
	if(effective_cooldown <= 0)
		return 0
	if(caster?.cp13_light_brain())
		effective_cooldown *= 0.8
	if(caster?.cyberdemon_has_botanist())
		effective_cooldown *= 0.5
	var/synergy = caster?.get_corporate_synergy_multiplier(manufacturer) || 1
	effective_cooldown /= synergy
	return max(0, round(effective_cooldown))

/datum/cyberspace_demon/proc/get_effective_activation_delay(mob/living/caster)
	var/effective_delay = activation_delay
	if(caster?.cyberdemon_consume_next_instant_activation())
		return 0
	if(caster?.cp13_light_brain())
		effective_delay *= 0.8
	if(caster?.cyberdemon_has_botanist())
		effective_delay *= 0.75
	var/activation_bonus = caster?.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 2) || 0
	if(activation_bonus > 0)
		effective_delay *= max(0, 1 - (activation_bonus / 100))
	var/instant_chance = caster?.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 5) || 0
	if(instant_chance > 0 && prob(instant_chance))
		return 0
	return max(0, round(effective_delay))

/datum/cyberspace_demon/proc/get_effective_stamina_cost(mob/living/caster)
	var/effective_cost = stamina_cost * (caster?.cyberspace_session?.demon_multiplier(CYBER_DEMON_EFFECT_STAMINA) || 1)
	var/stamina_modifier = caster?.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 2) || 0
	if(stamina_modifier)
		effective_cost *= 1 + (stamina_modifier / 100)
	return max(0, round(effective_cost))

/// Whole percentages keep the compiler preview and the actual charge in sync.
/proc/cyberdemon_compile_discount(mob/living/user)
	if(!user?.cyberdemon_has_botanist())
		return 0
	return 10 * (user.mind?.get_effective_character_skill_level(SKILL_HACKING) || 0)

/datum/cyberspace_demon/proc/compile_price(mob/living/user)
	var/price = get_net_data_cost() * (100 - cyberdemon_compile_discount(user)) / 100
	if(cy_benn()?.has_edict("benn_demonology"))
		price *= 0.9
	return max(1, round(price))

/datum/cyberspace_demon/proc/get_net_data_cost()
	if(net_data_cost)
		return net_data_cost
	return max(0, round(memory_cost + (effect_power / 5) + length(special_effects)))

/datum/cyberspace_demon/proc/get_target_node(atom/target)
	var/obj/effect/cyberspace_node_shell/node_shell = target
	if(istype(node_shell))
		return node_shell.node
	var/obj/effect/cyberspace_object_trace/trace = target
	if(istype(trace))
		return trace.node
	return null

/datum/cyberspace_demon/proc/get_target_node_object(atom/target)
	var/obj/effect/cyberspace_object_trace/trace = target
	if(istype(trace))
		return trace.linked_object_ref?.resolve()
	return null

/datum/cyberspace_demon/proc/get_deployment_distance(mob/living/caster, atom/target, physical_world)
	var/turf/origin = get_turf(physical_world ? caster : caster?.cyberspace_session?.avatar)
	var/turf/target_turf = get_turf(target)
	if(!origin || !target_turf || origin.z != target_turf.z)
		return INFINITY
	return get_dist(origin, target_turf)

/datum/cyberspace_demon/proc/trace_open_deployment(mob/living/caster, atom/target, physical_world)
	if((CYBER_DEMON_SPECIAL_STEALTH in special_effects) || QDELETED(target))
		return
	var/atom/endpoint = cp13_alarm_physical_endpoint(target)
	var/list/context = get_cyberspace_detection_context(caster, endpoint || target)
	if(!context["witnesses"])
		return
	to_chat(caster, span_warning("Датчики засекли открытый сигнал «[html_encode(demon_name)]»."))
	if(!physical_world && endpoint == target)
		endpoint = null
	start_cyberspace_intrusion_trace(caster, physical_world ? null : target, endpoint, context["signal"])

/datum/cyberspace_demon/proc/is_blocked_by_key(atom/target)
	if(!length(blocking_keys))
		return FALSE
	var/mob/living/living_target = get_cyberspace_body_target(target)
	if(!istype(living_target))
		return FALSE
	for(var/datum/cyberpunk_crypto_key/blocking_key as anything in blocking_keys)
		if(living_target.has_cyberpunk_crypto_key(blocking_key) || living_target.held_or_neck_card_has_cyberpunk_crypto_key(blocking_key))
			return TRUE
	return FALSE

/datum/cyberspace_demon/proc/apply(mob/living/caster, atom/target, obj/item/clothing/gloves/cyberdeck/deck)
	if(!caster || !target || !deck)
		return FALSE
	var/datum/cyberspace_demon/profile = profile_for(!caster.is_projected_into_cyberspace())
	if(!profile)
		return FALSE
	if(profile != src)
		return profile.apply(caster, target, deck)
	if(!deck.can_run_demons(caster))
		return FALSE
	if(world.time < next_use)
		to_chat(caster, span_warning("[demon_name] is cooling down for [DisplayTimeText(next_use - world.time)]."))
		return FALSE
	var/physical_world = !caster.is_projected_into_cyberspace()
	var/datum/weakref/original_session = physical_world ? null : WEAKREF(caster.cyberspace_session)
	if(get_deployment_distance(caster, target, physical_world) > network_range)
		to_chat(caster, span_warning("The target is beyond [demon_name]'s network range."))
		return FALSE
	var/list/bonuses = caster.cyberdemon_pending_bonuses()
	var/current_power = get_effective_power(caster, physical_world)
	var/effective_cast_time = get_effective_cast_time(caster)
	if(CYBER_DEMON_SPECIAL_STEALTH in special_effects)
		to_chat(caster, span_notice("[demon_name] suppresses its network signature."))
	to_chat(caster, span_notice("You start preparing [demon_name]."))
	if(effective_cast_time > 0 && !do_after(caster, effective_cast_time, target = target, timed_action_flags = IGNORE_USER_LOC_CHANGE|IGNORE_TARGET_LOC_CHANGE|IGNORE_HELD_ITEM, hidden = TRUE))
		to_chat(caster, span_warning("[demon_name] fizzles before activation."))
		return FALSE
	if(!same_deployment_world(caster, physical_world, original_session))
		return FALSE
	return release_prepared(caster, target, deck, current_power, physical_world, bonuses = bonuses)

/datum/cyberspace_demon/proc/same_deployment_world(mob/living/caster, physical_world, datum/weakref/original_session)
	if(QDELETED(caster))
		return FALSE
	if(physical_world)
		return !caster.is_projected_into_cyberspace()
	return caster.is_projected_into_cyberspace() && original_session?.resolve() == caster.cyberspace_session && !QDELETED(caster.cyberspace_session.avatar)


/datum/cyberspace_demon/proc/release_prepared(mob/living/caster, atom/target, obj/item/clothing/gloves/cyberdeck/deck, current_power, physical_world, activation_delay_multiplier = 1, list/bonuses)
	if(!caster || !target || !deck || world.time < next_use || physical_world == caster.is_projected_into_cyberspace())
		return FALSE
	var/datum/cyberspace_demon/profile = profile_for(physical_world)
	if(!profile)
		return FALSE
	if(profile != src)
		return profile.release_prepared(caster, target, deck, current_power, physical_world, activation_delay_multiplier, bonuses)
	if(!deck.can_run_demons(caster))
		return FALSE
	if(is_memory_editor())
		var/mob/living/carbon/patient = physical_world ? target : get_neural_scan_target(target)
		var/atom/projection = istype(target, /obj/effect/cyberspace_avatar_shell) ? get_cyberspace_avatar_target(target) : target
		var/datum/cyber_ice/defense = physical_world ? cp13_contact_memory_ice(caster, patient) : cp13_neural_target_ice(caster, patient, projection)
		if(!istype(patient) || !patient.mind || !defense?.is_breached())
			to_chat(caster, span_warning("Нужен пробитый ЛЁД и контакт с целью или её проекцией."))
			return FALSE
	if(effect == CYBER_DEMON_EFFECT_SCAN && !physical_world && !get_neural_scan_target(target))
		to_chat(caster, span_warning("Для сканирования выбери слепок или аватар в Киберсети."))
		return FALSE
	var/distance = get_deployment_distance(caster, target, physical_world)
	if(distance > network_range)
		to_chat(caster, span_warning("The target is beyond [demon_name]'s network range."))
		return FALSE
	if(!can_target(caster, target, current_power, physical_world))
		to_chat(caster, span_warning("Цель недоступна для [demon_name]. Проверь тип цели, ключи и ЛЁД."))
		return FALSE
	if(bonuses)
		if((bonuses["power"] != 1 && bonuses["power"] != caster.cyberdemon_next_power_multiplier) || (bonuses["prepare"] != 1 && bonuses["prepare"] != caster.cyberdemon_next_prepare_multiplier))
			to_chat(caster, span_warning("Усиление изменилось. Подготовьте демона заново."))
			return FALSE
	if(!deck.pay_cp13_deployment_energy(caster))
		return FALSE
	if(bonuses)
		if(bonuses["power"] != 1)
			caster.cyberdemon_next_power_multiplier = 1
		if(bonuses["prepare"] != 1)
			caster.cyberdemon_next_prepare_multiplier = 1
	trace_open_deployment(caster, target, physical_world)
	var/mob/living/original_target = is_hostile_negative_effect(current_power) ? get_cyberspace_body_target(target) : null
	if(original_target?.cyberdemon_should_reflect_directed_demon(caster, src))
		to_chat(original_target, span_notice("You reflect [demon_name] back through the connection."))
		to_chat(caster, span_warning("[demon_name] reflects back through [original_target]'s neural defense."))
		target = physical_world ? caster : caster.cyberspace_session.avatar
	var/effective_activation_delay = round(get_effective_activation_delay(caster) * max(0, activation_delay_multiplier))
	if(physical_world && prebuilt && effect == CYBER_DEMON_EFFECT_WALL)
		effective_activation_delay = 0
	if(physical_world && distance > physical_range)
		effective_activation_delay = max(2 SECONDS, effective_activation_delay * 2)
	var/effective_stamina_cost = get_effective_stamina_cost(caster)
	if(caster.cyberdemon_has_botanist())
		var/free_chance = (caster.mind?.get_effective_character_skill_level(SKILL_FAST_CODE) || 0) * 15
		if(free_chance > 0 && prob(free_chance))
			effective_stamina_cost = 0
	if(effective_stamina_cost > 0)
		caster.adjust_stamina_loss(effective_stamina_cost)
	apply_psychic_damage(caster)
	var/effective_cooldown = get_effective_cooldown(caster)
	if(effective_cooldown > 0)
		if((caster?.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 5) || 0) > 0 && prob(caster.mind.get_character_perk_effectiveness(SKILL_FAST_CODE, 5)))
			next_use = 0
		else
			next_use = world.time + effective_cooldown
		var/datum/cyberspace_demon/root = parent_program?.resolve() || src
		root.next_use = next_use
		if(root.physical_profile)
			root.physical_profile.next_use = next_use
	var/datum/weakref/original_session = physical_world ? null : WEAKREF(caster.cyberspace_session)
	if(effective_activation_delay > 0)
		to_chat(caster, span_notice("[demon_name] is unpacking and will activate in [DisplayTimeText(effective_activation_delay)]."))
		addtimer(CALLBACK(src, PROC_REF(activate_deployment), WEAKREF(caster), WEAKREF(target), current_power, physical_world, original_session), effective_activation_delay)
		return TRUE
	return activate_deployment(WEAKREF(caster), WEAKREF(target), current_power, physical_world, original_session)

/datum/cyberspace_demon/proc/activate_deployment(datum/weakref/caster_ref, datum/weakref/target_ref, current_power, physical_world, datum/weakref/original_session)
	var/mob/living/caster = caster_ref?.resolve()
	var/atom/target = target_ref?.resolve()
	if(!target || QDELETED(target))
		if(caster)
			to_chat(caster, span_warning("[demon_name] loses its target before activation."))
		return FALSE
	if(!same_deployment_world(caster, physical_world, original_session))
		return FALSE
	if(get_deployment_distance(caster, target, physical_world) > network_range)
		to_chat(caster, span_warning("[demon_name] loses its target outside the network range."))
		return FALSE
	to_chat(caster, span_notice("[demon_name] activates."))
	if(effect == CYBER_DEMON_EFFECT_SCAN)
		to_chat(caster, span_notice("Сканирование началось и займёт [DisplayTimeText(CYBER_DEMON_SCAN_DURATION)]."))
		addtimer(CALLBACK(src, PROC_REF(finish_neural_scan), caster_ref, target_ref, current_power, original_session), CYBER_DEMON_SCAN_DURATION, TIMER_DELETE_ME)
		return TRUE
	return apply_activated_deployment(caster, target, current_power, physical_world)

/datum/cyberspace_demon/proc/finish_neural_scan(datum/weakref/caster_ref, datum/weakref/target_ref, current_power, datum/weakref/original_session)
	var/mob/living/caster = caster_ref?.resolve()
	if(!caster)
		return FALSE
	var/atom/target = target_ref?.resolve()
	var/physical_world = isnull(original_session)
	if(!same_deployment_world(caster, physical_world, original_session) || !target || get_deployment_distance(caster, target, physical_world) > network_range)
		to_chat(caster, span_warning("Связь с целью потеряна. Сканирование прервано."))
		return FALSE
	return apply_activated_deployment(caster, target, current_power, physical_world)

/datum/cyberspace_demon/proc/apply_activated_deployment(mob/living/caster, atom/target, current_power, physical_world)
	var/success = apply_effect(caster, target, current_power, physical_world)
	if(success)
		apply_botanist_followups(caster, target, current_power, physical_world)
	return success

/datum/cyberspace_demon/proc/apply_botanist_followups(mob/living/caster, atom/target, current_power, physical_world)
	if(!caster)
		return
	var/power_roll = caster.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 3, "value_1") || 0
	var/power_bonus = caster.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 3, "value_2") || 0
	if(power_roll > 0 && power_bonus > 0 && prob(power_roll))
		caster.cyberdemon_next_power_multiplier = max(caster.cyberdemon_next_power_multiplier, 1 + (power_bonus / 100))
	var/prepare_roll = caster.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 3, "value_1") || 0
	var/prepare_bonus = caster.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 3, "value_2") || 0
	if(prepare_roll > 0 && prepare_bonus > 0 && prob(prepare_roll))
		caster.cyberdemon_next_prepare_multiplier = min(caster.cyberdemon_next_prepare_multiplier, max(0, 1 - (prepare_bonus / 100)))
	var/next_instant_chance = caster.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 6) || 0
	if(next_instant_chance > 0 && prob(next_instant_chance))
		caster.cyberdemon_next_instant_activation = TRUE
	if(!caster.cyberdemon_has_botanist())
		return
	var/repeat_chance = (caster.mind?.get_effective_character_skill_level(SKILL_ENHANCED_CODE) || 0) * 15
	if(repeat_chance > 0 && prob(repeat_chance))
		to_chat(caster, span_notice("[demon_name] self-activates again on the same target."))
		apply_effect(caster, target, current_power, physical_world)

/datum/cyberspace_demon/proc/apply_psychic_damage(mob/living/caster)
	var/damage = psychic_damage
	if(CYBER_DEMON_SPECIAL_STEALTH in special_effects)
		damage = max(0, damage - 1)
	if(damage <= 0 || !caster)
		return
	caster.adjust_organ_loss(ORGAN_SLOT_BRAIN, damage)

/proc/cyberdemon_remove_trait(datum/weakref/living_ref, trait, source)
	var/mob/living/living_target = living_ref?.resolve()
	if(!living_target)
		return
	REMOVE_TRAIT(living_target, trait, source)

/datum/movespeed_modifier/cyberdemon
	variable = TRUE
	id = "cyberdemon"

/datum/actionspeed_modifier/cyberdemon
	variable = TRUE
	id = "cyberdemon"

/mob/living/var/tmp/cyberdemon_block_demons_until = 0
/mob/living/var/tmp/cyberdemon_block_implants_until = 0
/mob/living/var/tmp/cyberdemon_neutralization_block_until = 0
/mob/living/var/tmp/cyberdemon_next_power_multiplier = 1
/mob/living/var/tmp/cyberdemon_next_prepare_multiplier = 1
/mob/living/var/tmp/cyberdemon_next_instant_activation = FALSE

/mob/living/proc/cyberdemon_block_demons(block_duration)
	cyberdemon_block_demons_until = max(cyberdemon_block_demons_until, world.time + block_duration)

/mob/living/proc/cyberdemon_demons_blocked()
	return world.time < cyberdemon_block_demons_until

/mob/living/proc/cyberdemon_block_implants(block_duration)
	cyberdemon_block_implants_until = max(cyberdemon_block_implants_until, world.time + block_duration)

/mob/living/proc/cyberdemon_implants_blocked()
	return world.time < cyberdemon_block_implants_until

/mob/living/proc/cyberdemon_is_hostile_target(mob/living/caster)
	return caster && caster != src

/mob/living/proc/cyberdemon_has_botanist()
	return has_character_giga_perk(ATTRIBUTE_INTELLIGENCE)

/mob/living/proc/cyberdemon_should_reflect_directed_demon(mob/living/caster, datum/cyberspace_demon/demon)
	if(!cyberdemon_is_hostile_target(caster) || !cyberdemon_has_botanist())
		return FALSE
	var/reflect_chance = (mind?.get_effective_character_skill_level(SKILL_NEUTRALIZATION) || 0) * 15
	return reflect_chance > 0 && prob(reflect_chance)

/// A cancelled or rejected preparation keeps its one-shot perks. Two decks cannot spend the same boost.
/mob/living/proc/cyberdemon_pending_bonuses()
	if(cyberdemon_next_power_multiplier == 1 && cyberdemon_next_prepare_multiplier == 1)
		return null
	return list("power" = cyberdemon_next_power_multiplier, "prepare" = cyberdemon_next_prepare_multiplier)

/mob/living/proc/cyberdemon_consume_next_instant_activation()
	var/instant = cyberdemon_next_instant_activation
	cyberdemon_next_instant_activation = FALSE
	return instant

/mob/living/var/tmp/cyberdemon_movement_timer
/mob/living/var/tmp/cyberdemon_action_timer
/mob/living/var/tmp/datum/cyberdemon_concealment/cyberdemon_concealment
/mob/eye/cyberspace_avatar/var/tmp/datum/cyberdemon_concealment/cyberdemon_concealment

/mob/living/proc/cyberdemon_change_speed(slowdown, lifetime, interaction = FALSE)
	if(interaction)
		if(cyberdemon_action_timer)
			deltimer(cyberdemon_action_timer)
		add_or_update_variable_actionspeed_modifier(/datum/actionspeed_modifier/cyberdemon, multiplicative_slowdown = slowdown)
		cyberdemon_action_timer = addtimer(CALLBACK(src, PROC_REF(cyberdemon_clear_speed), TRUE), lifetime, TIMER_STOPPABLE)
		return
	if(cyberdemon_movement_timer)
		deltimer(cyberdemon_movement_timer)
	add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/cyberdemon, multiplicative_slowdown = slowdown)
	cyberdemon_movement_timer = addtimer(CALLBACK(src, PROC_REF(cyberdemon_clear_speed), FALSE), lifetime, TIMER_STOPPABLE)

/mob/living/proc/cyberdemon_clear_speed(interaction)
	if(interaction)
		cyberdemon_action_timer = null
		remove_actionspeed_modifier(/datum/actionspeed_modifier/cyberdemon)
	else
		cyberdemon_movement_timer = null
		remove_movespeed_modifier(/datum/movespeed_modifier/cyberdemon)

/// Keep the original alpha until the last overlapping cloak or vanish expires.
/datum/cyberdemon_concealment
	var/initial_alpha
	var/applied_alpha
	var/cloak_until = 0
	var/vanish_until = 0

/datum/cyberdemon_concealment/proc/refresh(datum/weakref/recipient)
	var/mob/target = recipient.resolve()
	if(!target)
		return
	if(isnull(applied_alpha) || target.alpha != applied_alpha)
		initial_alpha = target.alpha
	var/active = world.time < max(cloak_until, vanish_until)
	applied_alpha = active ? min(initial_alpha, world.time < vanish_until ? CYBER_DEMON_VANISH_ALPHA : CYBER_DEMON_CLOAK_ALPHA) : initial_alpha
	target.alpha = applied_alpha
	if(!active)
		applied_alpha = null
	var/mob/eye/cyberspace_avatar/avatar = target
	if(istype(avatar))
		avatar.update_avatar_shell()

/datum/cyberspace_demon/proc/get_cyberspace_avatar_target(atom/target)
	var/obj/effect/cyberspace_avatar_shell/shell = target
	if(istype(shell))
		return shell.avatar_ref?.resolve()
	var/mob/eye/cyberspace_avatar/avatar_target = target
	if(istype(avatar_target))
		return avatar_target
	var/mob/living/living_target = target
	if(istype(living_target))
		return living_target.cyberspace_session?.avatar
	return null

/datum/cyberspace_demon/proc/get_cyberspace_body_target(atom/target)
	var/mob/living/living_target = target
	if(istype(living_target))
		return living_target
	var/mob/eye/cyberspace_avatar/avatar_target = target
	if(istype(avatar_target))
		return avatar_target.body_ref?.resolve()
	return get_neural_scan_target(target)

/datum/cyberspace_demon/proc/apply_visibility_alpha(mob/target, new_alpha, visibility_duration)
	if(!target || visibility_duration <= 0)
		return FALSE
	var/datum/cyberdemon_concealment/state
	if(isliving(target))
		var/mob/living/person = target
		if(!person.cyberdemon_concealment)
			person.cyberdemon_concealment = new
		state = person.cyberdemon_concealment
	else
		var/mob/eye/cyberspace_avatar/avatar = target
		if(!istype(avatar))
			return FALSE
		if(!avatar.cyberdemon_concealment)
			avatar.cyberdemon_concealment = new
		state = avatar.cyberdemon_concealment
	if(new_alpha == CYBER_DEMON_VANISH_ALPHA)
		state.vanish_until = max(state.vanish_until, world.time + visibility_duration)
	else
		state.cloak_until = max(state.cloak_until, world.time + visibility_duration)
	state.refresh(WEAKREF(target))
	addtimer(CALLBACK(state, TYPE_PROC_REF(/datum/cyberdemon_concealment, refresh), WEAKREF(target)), visibility_duration)
	return TRUE

/datum/cyberspace_demon/proc/glitch_nearby_cameras(atom/center)
	var/turf/center_turf = get_turf(center)
	if(!center_turf)
		return
	for(var/obj/machinery/camera/camera in range(CYBER_DEMON_CAMERA_GLITCH_RANGE, center_turf))
		camera.emp_act(EMP_LIGHT, CYBER_DEMON_CAMERA_GLITCH_DURATION)

/datum/cyberspace_demon/proc/can_move_projection(mob/living/caster, turf/destination, physical_world)
	if(!caster || !destination || caster.is_projected_into_cyberspace() == physical_world)
		return FALSE
	if(physical_world)
		return isturf(caster.loc) && caster.z == destination.z && !caster.anchored && !caster.buckled && !caster.incapacitated && get_dist(caster, destination) > 0 && get_dist(caster, destination) <= (prebuilt ? 6 : 4) && !destination.is_blocked_turf(source_atom = caster)
	var/datum/cyberspace_session/link = caster.cyberspace_session
	return link?.avatar && link.avatar.z == destination.z && link.can_avatar_move_to(destination)

/datum/cyberspace_demon/proc/move_caster_projection(mob/living/caster, atom/target, physical_world, announce = TRUE)
	var/turf/destination = get_turf(target)
	if(!can_move_projection(caster, destination, physical_world))
		if(announce && caster)
			to_chat(caster, span_warning("Точка для скачка недоступна."))
		return FALSE
	if(physical_world)
		// Traverse every turf so collision, doors and crossing hooks apply to the dash.
		var/turf/start = get_turf(caster)
		for(var/step_index in 1 to get_dist(start, destination))
			if(!caster || !isturf(caster.loc) || caster.z != start.z || caster.incapacitated || caster.buckled || caster.anchored)
				break
			var/direction = get_dir(caster, destination)
			var/turf/next = get_step(caster, direction)
			if(!next || next.is_blocked_turf(source_atom = caster) || !caster.Move(next, direction) || caster.loc != next || caster.loc == destination)
				break
		return get_turf(caster) != start
	return caster.cyberspace_session.avatar.setLoc(destination)

/datum/cyberspace_demon/proc/copy_contact_key(mob/living/caster, atom/movable/device, check_only)
	if(!istype(device) || isliving(device) || !caster?.Adjacent(device) || caster.is_projected_into_cyberspace())
		return FALSE
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	for(var/datum/cyberspace_node/node as anything in layer?.nodes)
		if(node.has_object(device) && node.copy_breached_keys(caster, device, check_only))
			if(!check_only)
				to_chat(caster, span_notice("Слепок ключа записан в память."))
			return TRUE
	return FALSE

// Cancel our unlock if someone took the bolts off manually and locked the door again.
/obj/machinery/door/airlock/var/tmp/demon_bolt_timer

/obj/machinery/door/airlock/proc/engage_demon_lock(lifetime)
	if(!density)
		close()
	if(QDELETED(src) || !density || locked || welded || !is_operational)
		return FALSE
	bolt()
	if(!locked)
		return FALSE
	RegisterSignal(src, COMSIG_AIRLOCK_SET_BOLT, PROC_REF(cancel_demon_lock))
	demon_bolt_timer = addtimer(CALLBACK(src, PROC_REF(end_demon_lock)), lifetime, TIMER_STOPPABLE | TIMER_DELETE_ME)
	return TRUE

/obj/machinery/door/airlock/proc/cancel_demon_lock()
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_AIRLOCK_SET_BOLT)
	if(demon_bolt_timer)
		deltimer(demon_bolt_timer)
	demon_bolt_timer = null

/obj/machinery/door/airlock/proc/end_demon_lock()
	demon_bolt_timer = null
	UnregisterSignal(src, COMSIG_AIRLOCK_SET_BOLT)
	unbolt()

/obj/machinery/proc/cp13_signal_interference(lifetime)
	if(machine_stat & EMPED)
		return FALSE
	set_machine_stat(machine_stat | EMPED)
	addtimer(CALLBACK(src, PROC_REF(cp13_end_interference)), lifetime, TIMER_DELETE_ME)
	return TRUE

/obj/machinery/proc/cp13_end_interference()
	set_machine_stat(machine_stat & ~EMPED)

/datum/cyberspace_demon/proc/is_memory_editor()
	return effect == CYBER_DEMON_EFFECT_PLANT_MEMORY || effect == CYBER_DEMON_EFFECT_ERASE_MEMORY

/datum/cyberspace_demon/proc/is_hostile_negative_effect(current_power)
	if(is_memory_editor())
		return TRUE
	switch(effect)
		if(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN, CYBER_DEMON_EFFECT_ACID, CYBER_DEMON_EFFECT_TOX, CYBER_DEMON_EFFECT_EMP)
			return TRUE
		if(CYBER_DEMON_EFFECT_BLIND, CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE, CYBER_DEMON_EFFECT_BLOCK_IMPLANTS, CYBER_DEMON_EFFECT_BLOCK_DEMONS, CYBER_DEMON_EFFECT_ENGRAM_STUN, CYBER_DEMON_EFFECT_DEBUFF)
			return TRUE
		if(CYBER_DEMON_EFFECT_OVERHEAT, CYBER_DEMON_EFFECT_OVERHEAT_DELTA, CYBER_DEMON_EFFECT_STAMINA)
			return current_power > 0
		if(CYBER_DEMON_EFFECT_PROTECTION, CYBER_DEMON_EFFECT_ATTRIBUTE, CYBER_DEMON_EFFECT_SKILL, CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED)
			return current_power < 0
	return FALSE

/datum/cyberspace_demon/proc/requires_neural_living_target()
	return !(effect in list(
		CYBER_DEMON_EFFECT_PROTECTION,
		CYBER_DEMON_EFFECT_WALL,
		CYBER_DEMON_EFFECT_CRYPTOKEY,
		CYBER_DEMON_EFFECT_MOVEMENT,
		CYBER_DEMON_EFFECT_CLOAK,
		CYBER_DEMON_EFFECT_VANISH,
		CYBER_DEMON_EFFECT_ENGRAM_STUN,
	))

/datum/cyberspace_demon/proc/apply_neutralization(mob/living/caster, mob/living/target, current_power, effect_duration)
	var/list/result = list(
		"blocked" = FALSE,
		"power" = current_power,
		"duration" = effect_duration,
	)
	if(!target?.cyberdemon_is_hostile_target(caster) || !is_hostile_negative_effect(current_power))
		return result
	var/block_cooldown_minutes = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 6) || 0
	if(block_cooldown_minutes > 0 && world.time >= target.cyberdemon_neutralization_block_until)
		target.cyberdemon_neutralization_block_until = world.time + (block_cooldown_minutes MINUTES)
		result["blocked"] = TRUE
		to_chat(target, span_notice("Your neuralization fully blocks [demon_name]."))
		return result
	var/pre_reduction = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 5) || 0
	if(pre_reduction > 0)
		current_power = round(current_power * max(0, 1 - (pre_reduction / 100)))
	var/half_chance = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 1) || 0
	if(half_chance > 0 && prob(half_chance))
		current_power = round(current_power * 0.5)
	var/duration_modifier = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 2) || 0
	if(duration_modifier)
		effect_duration = round(effect_duration * max(0, 1 + (duration_modifier / 100)))
	var/post_power_reduction = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 3, "value_1") || 0
	var/power_slow = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 3, "value_2") || 0
	if(post_power_reduction > 0)
		current_power = round(current_power * max(0, 1 - (post_power_reduction / 100)))
		if(power_slow > 0 && effect_duration > 0)
			target.cyberdemon_change_speed(power_slow / 100, effect_duration)
	var/post_duration_reduction = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 4, "value_1") || 0
	var/duration_slow = target.mind?.get_character_perk_effectiveness(SKILL_NEUTRALIZATION, 4, "value_2") || 0
	if(post_duration_reduction > 0)
		effect_duration = round(effect_duration * max(0, 1 - (post_duration_reduction / 100)))
		if(duration_slow > 0 && effect_duration > 0)
			target.cyberdemon_change_speed(duration_slow / 100, effect_duration)
	result["power"] = current_power
	result["duration"] = effect_duration
	return result

/datum/cyberspace_demon/proc/apply_effect(mob/living/caster, atom/target, current_power, physical_world)
	var/list/application = list("power" = current_power)
	if(!apply_primary_effect(caster, target, current_power, physical_world, application = application))
		return FALSE
	if(is_memory_editor() || QDELETED(target))
		return TRUE
	apply_corporate_edict_effects(caster, get_cyberspace_body_target(target) || target, application["power"], physical_world)
	schedule_periodic_effects(caster, target, application, physical_world)
	apply_special_effects(caster, target, current_power, physical_world)
	return TRUE

/datum/cyberspace_demon/proc/apply_corporate_edict_effects(mob/living/caster, atom/target, current_power, physical_world)
	if(!target || !SSeconomy || !current_power || !is_hostile_negative_effect(current_power))
		return FALSE
	var/corporation_id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(manufacturer)
	if(!corporation_id)
		return FALSE
	var/bonus_power = max(1, round(abs(current_power) * 0.25))
	var/datum/cyberspace_node/target_node = get_target_node(target)
	var/atom/movable/device = get_target_node_object(target)
	if(corporation_id == "benn" && SScyberpunk_corporations.cyberpunk_corporation_has_edict(corporation_id, "benn_chem_recycling"))
		if(target_node)
			var/datum/cyber_ice/benn_ice = device ? target_node.get_object_ice(device) : target_node.get_ice()
			if(benn_ice)
				benn_ice.apply_reserve_damage(bonus_power)
				SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "bio", 1, 0, "chemical demon pressure")
				return TRUE
		var/mob/living/benn_living_target = target
		if(istype(benn_living_target) && physical_world && !benn_living_target.is_projected_into_cyberspace())
			benn_living_target.apply_damage(bonus_power, TOX)
			SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "bio", 1, 0, "chemical demon pressure")
			return TRUE
	if(corporation_id == "ryaznov" && SScyberpunk_corporations.cyberpunk_corporation_has_edict(corporation_id, "ryaznov_overload_loop"))
		if(target_node)
			var/datum/cyber_ice/ryaznov_ice = device ? target_node.get_object_ice(device) : target_node.get_ice()
			if(ryaznov_ice)
				ryaznov_ice.apply_reserve_damage(bonus_power)
				SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "engineering", 1, 0, "overload demon loop")
				return TRUE
		var/mob/living/ryaznov_living_target = target
		if(istype(ryaznov_living_target) && physical_world && !ryaznov_living_target.is_projected_into_cyberspace())
			ryaznov_living_target.apply_damage(bonus_power, BURN)
			SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "engineering", 1, 0, "overload demon loop")
			return TRUE
	if(corporation_id == "starlight" && SScyberpunk_corporations.cyberpunk_corporation_has_edict(corporation_id, "starlight_suppression_loop"))
		if(target_node)
			var/datum/cyber_ice/starlight_ice = device ? target_node.get_object_ice(device) : target_node.get_ice()
			if(starlight_ice)
				starlight_ice.apply_reserve_damage(bonus_power)
				SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "market", 1, 0, "suppression demon loop")
				return TRUE
		var/mob/living/starlight_living_target = target
		if(istype(starlight_living_target))
			starlight_living_target.adjust_stamina_loss(bonus_power * 2)
			SScyberpunk_corporations.record_cyberpunk_corporate_activity(corporation_id, "market", 1, 0, "suppression demon loop")
			return TRUE
	return FALSE

/proc/cyberdemon_periodic(effect)
	return effect in list(CYBER_DEMON_EFFECT_BURN, CYBER_DEMON_EFFECT_ACID, CYBER_DEMON_EFFECT_TOX, CYBER_DEMON_EFFECT_OVERHEAT, CYBER_DEMON_EFFECT_OVERHEAT_DELTA, CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM, CYBER_DEMON_EFFECT_PROTECTION)

/// Server and compiler share the same list of meaningful controls and compatible modifiers.
/proc/cyberdemon_design_rules(effect, physical_world = FALSE)
	var/power_mode = "positive"
	var/time_mode = cyberdemon_periodic(effect) ? "periodic" : "none"
	var/list/allowed = list(CYBER_DEMON_SPECIAL_STEALTH)
	switch(effect)
		if(CYBER_DEMON_EFFECT_ATTRIBUTE, CYBER_DEMON_EFFECT_SKILL, CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED)
			power_mode = "stat"
			time_mode = "required"
		if(CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF)
			time_mode = "required"
		if(CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM)
			if(!physical_world)
				time_mode = "required"
		if(CYBER_DEMON_EFFECT_WALL)
			if(physical_world)
				power_mode = "none"
				time_mode = "required"
		if(CYBER_DEMON_EFFECT_BLIND, CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE, CYBER_DEMON_EFFECT_BLOCK_IMPLANTS, CYBER_DEMON_EFFECT_BLOCK_DEMONS, CYBER_DEMON_EFFECT_ENGRAM_STUN, CYBER_DEMON_EFFECT_CLOAK, CYBER_DEMON_EFFECT_VANISH)
			power_mode = "none"
			time_mode = "required"
		if(CYBER_DEMON_EFFECT_EMP, CYBER_DEMON_EFFECT_SCAN, CYBER_DEMON_EFFECT_CRYPTOKEY, CYBER_DEMON_EFFECT_PLANT_MEMORY, CYBER_DEMON_EFFECT_ERASE_MEMORY, CYBER_DEMON_EFFECT_MOVEMENT)
			power_mode = "none"
	if(!(effect in list(CYBER_DEMON_EFFECT_PLANT_MEMORY, CYBER_DEMON_EFFECT_ERASE_MEMORY, CYBER_DEMON_EFFECT_MOVEMENT, CYBER_DEMON_EFFECT_WALL)))
		allowed += list(CYBER_DEMON_SPECIAL_EMP_LIGHT, CYBER_DEMON_SPECIAL_EMP_HEAVY)
		if(effect != CYBER_DEMON_EFFECT_SCAN)
			allowed += list(CYBER_DEMON_SPECIAL_MASS, CYBER_DEMON_SPECIAL_SPREAD, CYBER_DEMON_SPECIAL_JUMP)
		if(effect != CYBER_DEMON_EFFECT_CRYPTOKEY)
			allowed += CYBER_DEMON_SPECIAL_REPEAT
	var/cooldown = 0
	switch(effect)
		if(CYBER_DEMON_EFFECT_WALL)
			cooldown = CYBER_DEMON_WALL_COOLDOWN
		if(CYBER_DEMON_EFFECT_CLOAK)
			cooldown = CYBER_DEMON_CLOAK_COOLDOWN
		if(CYBER_DEMON_EFFECT_VANISH)
			cooldown = CYBER_DEMON_VANISH_COOLDOWN
		if(CYBER_DEMON_EFFECT_ENGRAM_STUN)
			cooldown = CYBER_DEMON_SOULCATCHER_COOLDOWN
	var/list/rules = cyberdemon_base_price(effect)
	rules["power_mode"] = power_mode
	rules["time_mode"] = time_mode
	rules["allowed"] = allowed
	rules["cooldown"] = cooldown / 10
	rules["network_only"] = !physical_world || (effect in list(CYBER_DEMON_EFFECT_PLANT_MEMORY, CYBER_DEMON_EFFECT_ERASE_MEMORY, CYBER_DEMON_EFFECT_CRYPTOKEY))
	rules["dash"] = physical_world && effect == CYBER_DEMON_EFFECT_MOVEMENT
	rules["contact"] = physical_world && (effect in list(CYBER_DEMON_EFFECT_PLANT_MEMORY, CYBER_DEMON_EFFECT_ERASE_MEMORY, CYBER_DEMON_EFFECT_CRYPTOKEY))
	return rules

/proc/cyberdemon_conflicting_specials(list/specials)
	return ((CYBER_DEMON_SPECIAL_EMP_LIGHT in specials) && (CYBER_DEMON_SPECIAL_EMP_HEAVY in specials)) || ((CYBER_DEMON_SPECIAL_SPREAD in specials) && (CYBER_DEMON_SPECIAL_JUMP in specials))

/datum/cyberspace_demon/proc/periodic_hit_count(lifetime)
	if(!cyberdemon_periodic(effect) || lifetime <= 0 || (deployment_mode != "physical" && (effect in list(CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM))))
		return 1
	return clamp(round(lifetime * effect_frequency / 10), 1, CYBER_DEMON_MAX_PERIODIC_TICKS)

/datum/cyberspace_demon/proc/schedule_periodic_effects(mob/living/caster, atom/target, list/application, physical_world)
	var/total_ticks = periodic_hit_count(isnull(application["duration"]) ? duration : application["duration"])
	if(total_ticks <= 1)
		return
	// Round each absolute deadline, not the interval. Defense was resolved once at impact.
	for(var/tick_number in 1 to (total_ticks - 1))
		var/delay = max(1, round(tick_number * 10 / effect_frequency, 1))
		addtimer(CALLBACK(src, PROC_REF(apply_periodic_effect_tick), WEAKREF(caster), WEAKREF(target), application["power"], physical_world), delay)

/datum/cyberspace_demon/proc/apply_periodic_effect_tick(datum/weakref/caster_ref, datum/weakref/target_ref, current_power, physical_world)
	var/atom/target = target_ref?.resolve()
	if(!target)
		return FALSE
	return apply_primary_effect(caster_ref?.resolve(), target, current_power, physical_world, FALSE, list("continuation" = TRUE))

/datum/cyberspace_demon/proc/get_neural_scan_target(atom/target)
	var/obj/effect/cyberspace_imprint_shell/imprint = target
	if(istype(imprint))
		return imprint.body_ref?.resolve()
	var/obj/effect/cyberspace_avatar_shell/avatar_shell = target
	if(istype(avatar_shell))
		target = avatar_shell.avatar_ref?.resolve()
	var/mob/eye/cyberspace_avatar/avatar = target
	return istype(avatar) && avatar.session?.active ? avatar.body_ref?.resolve() : null

/datum/cyberspace_demon/proc/scan_neural_profile(mob/living/caster, mob/living/target_body, announce)
	if(!target_body?.has_neural_implant() || target_body.stat == DEAD)
		if(announce)
			to_chat(caster, span_warning("Нейроинтерфейс цели не отвечает на сканирование."))
		return FALSE
	if(is_blocked_by_key(target_body))
		if(announce)
			to_chat(caster, span_warning("Ключ цели блокирует сканирование."))
		return FALSE

	var/list/implants = list()
	var/mob/living/carbon/carbon_body = target_body
	if(istype(carbon_body))
		for(var/obj/item/organ/organ as anything in carbon_body.organs)
			if(!(organ.organ_flags & ORGAN_HIDDEN) && (istype(organ, /obj/item/organ/cyberimp) || IS_ROBOTIC_ORGAN(organ)))
				implants += html_encode(organ.name)
		var/obj/item/organ/brain/brain = carbon_body.get_organ_slot(ORGAN_SLOT_BRAIN)
		if(brain && !(brain.organ_flags & ORGAN_HIDDEN))
			for(var/obj/item/skillchip/chip as anything in brain.skillchips)
				implants += html_encode(chip.name)

	var/identity = html_encode(target_body.real_name || target_body.name)
	var/installed = length(implants) ? jointext(implants, ", ") : "не обнаружены"
	var/overheat = round(target_body.chromity_overheat, 0.1)
	var/limit = round(target_body.get_effective_chromity(), 0.1)
	var/remaining = max(0, round(limit - overheat, 0.1))
	if(caster.is_projected_into_cyberspace())
		var/datum/cyber_ice/defense = target_body.get_neural_interface()?.get_ice()
		if(defense)
			to_chat(caster, span_notice("ЛЁД [identity] · [defense.is_breached() ? "пробит" : "[defense.current_reserve]/[defense.get_max_reserve()]"]"))
	to_chat(caster, span_notice("<b>Сканирование профиля</b><br>Имя: [identity]<br>Импланты и чипы: [installed]<br>Перегрев: [overheat]/[limit]. Запас: [remaining]."))
	return TRUE

/datum/cyberspace_demon/proc/apply_stat_change(mob/living/recipient, amount, lifetime)
	if(!recipient?.mind || !amount || lifetime <= 0)
		return FALSE
	var/stat_name
	if(effect == CYBER_DEMON_EFFECT_ATTRIBUTE || (effect != CYBER_DEMON_EFFECT_SKILL && affects_attribute))
		var/datum/attribute/attribute = recipient.mind.get_attribute(target_attribute)
		if(!attribute || !recipient.mind.add_cyberdemon_attribute_modifier(target_attribute, amount, lifetime, demon_name))
			return FALSE
		stat_name = attribute.name
	else
		var/datum/skill/skill = GetSkillRef(target_skill)
		if(!skill?.is_character_skill() || !recipient.mind.add_cyberdemon_skill_modifier(target_skill, amount, lifetime, demon_name))
			return FALSE
		stat_name = skill.name
	to_chat(recipient, span_notice("Нейроинтерфейс. [stat_name] [amount > 0 ? "+" : ""][amount] на [DisplayTimeText(lifetime)]."))
	return TRUE

/datum/cyberspace_demon/proc/apply_primary_effect(mob/living/caster, atom/target, current_power, physical_world, announce = TRUE, list/application)
	if(effect == CYBER_DEMON_EFFECT_SCAN)
		if(physical_world)
			return iscarbon(target) && scan_neural_profile(caster, target, announce)
		if(!caster?.is_projected_into_cyberspace())
			return FALSE
		return scan_neural_profile(caster, get_neural_scan_target(target), announce)
	var/atom/memory_projection
	if(is_memory_editor())
		// Editing needs a direct, live link. No periodic applications or secondary targets.
		if(!announce || (!physical_world && !get_neural_scan_target(target)))
			return FALSE
		memory_projection = istype(target, /obj/effect/cyberspace_avatar_shell) ? get_cyberspace_avatar_target(target) : target
	if(!can_target(caster, target, current_power, physical_world))
		if(announce && caster)
			to_chat(caster, span_warning("Связь потеряна или цель защищена от [demon_name]."))
		return FALSE
	if(istype(target, /mob/living/basic/cyberspace_alternative) && (effect in list(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN)))
		var/mob/living/basic/cyberspace_alternative/hunter = target
		if(announce && caster)
			to_chat(caster, span_notice("«[html_encode(demon_name)]» повреждает программу [hunter] на [current_power] ед."))
		hunter.adjust_brute_loss(current_power)
		return TRUE
	var/continuation = !!application?["continuation"]
	var/mob/living/wearer = get_cyberspace_body_target(target)
	if(!continuation && wearer && wearer != caster && is_hostile_negative_effect(current_power))
		var/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/shield = wearer.get_organ_by_type(/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice)
		if(shield?.absorb_intrusion())
			if(caster)
				to_chat(caster, span_warning("Сигнал заблокирован Self-ICE цели."))
			return FALSE
		var/obj/item/organ/heart/evolved/sacred/warded_heart = wearer.get_organ_slot(ORGAN_SLOT_HEART)
		if(istype(warded_heart) && warded_heart.block_cyberdemon())
			return FALSE
	if(wearer && !physical_world && !(effect in list(CYBER_DEMON_EFFECT_ENGRAM_STUN, CYBER_DEMON_EFFECT_WALL, CYBER_DEMON_EFFECT_MOVEMENT, CYBER_DEMON_EFFECT_CLOAK, CYBER_DEMON_EFFECT_VANISH)))
		target = wearer
	var/absolute_power = abs(current_power)
	var/effect_duration = duration
	var/datum/cyberspace_node/target_node = get_target_node(target)
	var/atom/movable/target_node_object = get_target_node_object(target)
	var/target_node_name = target_node?.physical_area?.name || "node"
	if(target_node && effect == CYBER_DEMON_EFFECT_PROTECTION)
		var/datum/cyber_ice/protection_ice = target_node_object ? target_node.get_object_ice(target_node_object) : target_node.get_ice()
		if(!protection_ice || protection_ice.is_breached())
			return FALSE
		var/old_reserve = protection_ice.current_reserve
		protection_ice.current_reserve = clamp(protection_ice.current_reserve + current_power, 0, protection_ice.get_max_reserve())
		if(announce)
			to_chat(caster, span_notice("[demon_name] changes [target_node_name] protection by [protection_ice.current_reserve - old_reserve]. Reserve: [protection_ice.current_reserve]/[protection_ice.get_max_reserve()]."))
		return TRUE
	if(target_node && (effect in list(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN, CYBER_DEMON_EFFECT_ACID, CYBER_DEMON_EFFECT_TOX)))
		var/datum/cyber_ice/ice = target_node_object ? target_node.get_object_ice(target_node_object) : target_node.get_ice()
		if(!ice)
			return FALSE
		ice.apply_reserve_damage(max(1, absolute_power))
		if(announce)
			to_chat(caster, span_notice("[demon_name] converts into network damage and lowers [target_node_name] protection by [max(1, absolute_power)]."))
		return TRUE
	if(target_node && (effect in list(CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF)))
		var/datum/cyber_ice/network_ice = target_node_object ? target_node.get_object_ice(target_node_object) : target_node.get_ice()
		if(!network_ice)
			return FALSE
		var/network_delta = max(1, absolute_power * 2)
		if(effect == CYBER_DEMON_EFFECT_DEBUFF)
			network_ice.apply_reserve_damage(network_delta)
			if(announce)
				to_chat(caster, span_notice("[demon_name] converts a debuff into [network_delta] network damage against [target_node_name]."))
			return TRUE
		if(network_ice.is_breached())
			return FALSE
		var/restored = network_ice.restore_reserve(network_delta)
		if(announce)
			to_chat(caster, span_notice("[demon_name] converts a buff into [restored] restored network protection on [target_node_name]."))
		return TRUE
	var/mob/living/neutralized_target = istype(target, /mob/living) ? target : null
	if(effect == CYBER_DEMON_EFFECT_ENGRAM_STUN && !physical_world)
		var/mob/eye/cyberspace_avatar/engram_target = get_cyberspace_avatar_target(target)
		if(engram_target?.session?.mode == CYBERSPACE_MODE_ENGRAM)
			neutralized_target = get_cyberspace_body_target(engram_target)
	if(neutralized_target && !continuation)
		if(requires_neural_living_target() && !neutralized_target.has_neural_implant())
			if(announce && caster)
				to_chat(caster, span_warning("[target] has no neural interface for [demon_name] to bind to."))
			return FALSE
		// Scale one dimension per application, including periodic ticks, before the victim's defenses.
		var/obj/item/organ/cyberimp/brain/neural_interface/interface = neutralized_target.get_neural_interface()
		if(interface?.neural_ice?.neural_exposed && interface.neural_ice.is_breached() && is_hostile_negative_effect(current_power))
			if(effect_duration > 0 && (effect in list(CYBER_DEMON_EFFECT_BLIND, CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE, CYBER_DEMON_EFFECT_BLOCK_IMPLANTS, CYBER_DEMON_EFFECT_BLOCK_DEMONS, CYBER_DEMON_EFFECT_ENGRAM_STUN)))
				effect_duration *= 2
			else
				current_power *= 2
		var/list/neutralized = apply_neutralization(caster, neutralized_target, current_power, effect_duration)
		if(neutralized["blocked"])
			if(announce && caster)
				to_chat(caster, span_warning("[target] neutralizes [demon_name]."))
			return FALSE
		current_power = neutralized["power"]
		effect_duration = neutralized["duration"]
		absolute_power = abs(current_power)
		if(application)
			application["power"] = current_power
			application["duration"] = effect_duration
		if(is_memory_editor())
			if(!iscarbon(neutralized_target) || !neutralized_target.mind)
				return FALSE
			return cp13_open_neural_target(caster, neutralized_target, memory_projection, effect)
	if(!physical_world && neutralized_target)
		var/datum/cyberspace_session/link = neutralized_target.cyberspace_session
		switch(effect)
			if(CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM)
				return link?.set_demon_modifier(CYBER_DEMON_EFFECT_STAMINA, effect == CYBER_DEMON_EFFECT_STIM ? -absolute_power : current_power, effect_duration)
			if(CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED)
				return link?.set_demon_modifier(effect, -current_power, effect_duration)
			if(CYBER_DEMON_EFFECT_BLIND, CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE)
				return link?.set_demon_modifier(effect, 1, effect_duration)
	switch(effect)
		if(CYBER_DEMON_EFFECT_DAMAGE)
			var/mob/living/living_target = target
			if(istype(living_target))
				if(!physical_world)
					var/datum/cyber_ice/defense = living_target.get_neural_interface()?.get_ice()
					if(!defense || defense.is_breached())
						return FALSE
					defense.apply_reserve_damage(absolute_power)
				else
					living_target.adjust_organ_loss(ORGAN_SLOT_BRAIN, absolute_power)
				if(announce)
					to_chat(caster, span_notice("[demon_name] damages [target]'s neural pattern for [absolute_power]."))
				return TRUE
			var/obj/effect/cyberspace_wall_shell/wall = target
			if(istype(wall))
				if(absolute_power <= 0 || !wall.wall_data)
					return FALSE
				wall.take_wall_damage(absolute_power)
				return TRUE
		if(CYBER_DEMON_EFFECT_BURN, CYBER_DEMON_EFFECT_ACID, CYBER_DEMON_EFFECT_TOX)
			// Old disks with retired damage types follow the thermal profile.
			var/mob/living/living_target = target
			if(!istype(living_target))
				return FALSE
			if(physical_world)
				living_target.apply_damage(absolute_power, BURN, burn_type = BODYPART_DAMAGE_HEAT)
			else
				living_target.adjust_chromity_overheat(absolute_power)
			return TRUE
		if(CYBER_DEMON_EFFECT_OVERHEAT, CYBER_DEMON_EFFECT_OVERHEAT_DELTA)
			var/mob/living/living_target = target
			if(istype(living_target))
				living_target.adjust_chromity_overheat(current_power)
				if(!physical_world && current_power < 0 && !continuation)
					living_target.cyberspace_session?.set_demon_modifier(CYBER_DEMON_EFFECT_OVERHEAT_DELTA, max(-75, current_power), 5 SECONDS)
				if(announce)
					to_chat(caster, span_notice("[demon_name] changes [target]'s implant overheat by [current_power]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_PROTECTION)
			if(physical_world && neutralized_target)
				return !!neutralized_target.get_neural_interface()?.get_ice()?.restore_reserve(absolute_power)
			if(announce)
				to_chat(caster, span_warning("[demon_name] needs a cyberspace node or trace to change protection."))
			return FALSE
		if(CYBER_DEMON_EFFECT_WALL)
			if(physical_world)
				var/obj/machinery/door/airlock/door = target
				return door.engage_demon_lock(effect_duration || 30 SECONDS)
			var/turf/target_turf = get_turf(target)
			if(physical_world || !target_turf || current_power <= 0)
				return FALSE
			var/obj/effect/cyberspace_wall_shell/wall = locate(/obj/effect/cyberspace_wall_shell) in target_turf
			if(!wall)
				wall = new(target_turf, new /datum/cyberspace_wall())
			wall.build_wall(current_power)
			if(announce)
				to_chat(caster, span_notice("[demon_name] raises a cyberspace wall to [wall.wall_data?.build_progress || 0]%."))
			return TRUE
		if(CYBER_DEMON_EFFECT_CRYPTOKEY)
			if(istype(target, /obj/effect/cyberspace_object_trace) && !target_node_object)
				return FALSE
			if(physical_world)
				return copy_contact_key(caster, target, FALSE)
			if(!target_node || !caster?.cyberspace_session?.active || !caster.cyberspace_session.is_connected_to_node(target_node))
				if(announce && caster)
					to_chat(caster, span_warning("Сначала подключитесь к узлу."))
				return FALSE
			var/key_count = target_node.copy_breached_keys(caster, target_node_object)
			if(announce)
				if(key_count)
					to_chat(caster, span_notice("[demon_name] загружает криптоключи в память ([key_count])."))
				else
					to_chat(caster, span_warning("Нет доступных ключей. Снимите ЛЁД устройства или узла."))
			return key_count > 0
		if(CYBER_DEMON_EFFECT_EMP)
			var/atom/receiver = target_node_object || target_node?.anchor || target
			if(!physical_world && ismachinery(receiver))
				var/obj/machinery/machine = receiver
				return machine.cp13_signal_interference(10 SECONDS)
			receiver.emp_act(EMP_HEAVY)
			if(announce)
				to_chat(caster, span_notice("[demon_name] shorts [target]."))
			return TRUE
		if(CYBER_DEMON_EFFECT_ATTRIBUTE, CYBER_DEMON_EFFECT_SKILL)
			if(!isliving(target) || !apply_stat_change(target, current_power, effect_duration))
				return FALSE
			if(announce && caster != target)
				to_chat(caster, span_notice("[demon_name] меняет показатель [target] на [current_power] на [DisplayTimeText(effect_duration)]."))
			return TRUE
		if(CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM)
			var/mob/living/living_target = target
			if(istype(living_target))
				current_power = effect == CYBER_DEMON_EFFECT_STIM ? -absolute_power : current_power
				living_target.adjust_stamina_loss(current_power)
				if(announce)
					to_chat(caster, span_notice("[demon_name] changes [target]'s stamina load by [current_power]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_BLIND)
			var/mob/living/living_target = target
			if(istype(living_target))
				living_target.set_temp_blindness_if_lower(max(1 SECONDS, effect_duration))
				if(announce)
					to_chat(caster, span_notice("[demon_name] blinds [target]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_DEAF)
			var/mob/living/living_target = target
			if(istype(living_target))
				var/static/deaf_id = 0
				var/trait_source = "cyberdemon_deaf_[++deaf_id]"
				ADD_TRAIT(living_target, TRAIT_DEAF, trait_source)
				addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberdemon_remove_trait), WEAKREF(living_target), TRAIT_DEAF, trait_source), max(1 SECONDS, effect_duration))
				if(announce)
					to_chat(caster, span_notice("[demon_name] suppresses [target]'s hearing."))
				return TRUE
		if(CYBER_DEMON_EFFECT_SILENCE, CYBER_DEMON_EFFECT_BLOCK_DEMONS)
			var/mob/living/living_target = target
			if(istype(living_target))
				var/block_duration = max(1 SECONDS, effect_duration)
				if(effect == CYBER_DEMON_EFFECT_SILENCE)
					var/static/mute_id = 0
					var/trait_source = "cyberdemon_mute_[++mute_id]"
					ADD_TRAIT(living_target, TRAIT_MUTE, trait_source)
					addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cyberdemon_remove_trait), WEAKREF(living_target), TRAIT_MUTE, trait_source), block_duration)
					if(announce)
						to_chat(caster, span_notice("[demon_name] blocks [target]'s output channel."))
				else
					if(physical_world)
						living_target.cyberdemon_block_implants(block_duration)
					else
						living_target.cyberdemon_block_demons(block_duration)
					if(announce)
						to_chat(caster, span_notice("[demon_name] блокирует [physical_world ? "импланты" : "запуск демонов"] у [target] на [DisplayTimeText(block_duration)]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_MOVEMENT)
			return move_caster_projection(caster, target, physical_world, announce)
		if(CYBER_DEMON_EFFECT_CLOAK, CYBER_DEMON_EFFECT_VANISH)
			if(physical_world)
				if(!apply_visibility_alpha(target, CYBER_DEMON_CLOAK_ALPHA, prebuilt ? CYBER_DEMON_CLOAK_DURATION : effect_duration))
					return FALSE
				glitch_nearby_cameras(target)
				return TRUE
			var/mob/eye/cyberspace_avatar/projection = get_cyberspace_avatar_target(target)
			return projection && apply_visibility_alpha(projection, CYBER_DEMON_VANISH_ALPHA, effect_duration)
		if(CYBER_DEMON_EFFECT_ENGRAM_STUN)
			if(physical_world)
				var/mob/living/carbon/carrier = target
				var/obj/item/cyberspace_engram_chip/chip = carrier.get_neural_interface()?.engram_chip
				if(!chip)
					return FALSE
				chip.silenced_until = max(chip.silenced_until, world.time + effect_duration)
				chip.suppress_takeover()
				chip.guest?.cyberspace_session?.avatar?.stun_from_cyberdemon(effect_duration)
				return TRUE
			var/mob/eye/cyberspace_avatar/engram_target = get_cyberspace_avatar_target(target)
			if(!engram_target || engram_target.session?.mode != CYBERSPACE_MODE_ENGRAM)
				if(announce && caster)
					to_chat(caster, span_warning("[demon_name] needs an active engram target."))
				return FALSE
			var/stun_duration = max(1 SECONDS, effect_duration)
			engram_target.stun_from_cyberdemon(stun_duration)
			if(announce)
				to_chat(caster, span_notice("[demon_name] stuns [engram_target] for [DisplayTimeText(stun_duration)]."))
			return TRUE
		if(CYBER_DEMON_EFFECT_MOVE_SPEED)
			var/mob/living/living_target = target
			if(istype(living_target) && effect_duration > 0)
				living_target.cyberdemon_change_speed(-(current_power / 100), effect_duration)
				if(announce)
					to_chat(caster, span_notice("[demon_name] changes [target]'s movement speed by [current_power]% for [DisplayTimeText(effect_duration)]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_INTERACTION_SPEED)
			var/mob/living/living_target = target
			if(istype(living_target) && effect_duration > 0)
				living_target.cyberdemon_change_speed(-(current_power / 100), effect_duration, TRUE)
				if(announce)
					to_chat(caster, span_notice("[demon_name] changes [target]'s interaction speed by [current_power]% for [DisplayTimeText(effect_duration)]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_BLOCK_IMPLANTS)
			var/mob/living/living_target = target
			if(istype(living_target))
				var/block_duration = max(1 SECONDS, effect_duration)
				living_target.cyberdemon_block_implants(block_duration)
				if(announce)
					to_chat(caster, span_notice("[demon_name] blocks [target]'s active implant channels for [DisplayTimeText(block_duration)]."))
				return TRUE
		if(CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF)
			var/mob/living/living_target = target
			if(!istype(living_target) || !absolute_power)
				return FALSE
			var/sign = effect == CYBER_DEMON_EFFECT_DEBUFF ? -1 : 1
			if(effect_duration > 0 && !apply_stat_change(living_target, sign * max(1, round(absolute_power / 10)), effect_duration))
				return FALSE
			if(physical_world)
				living_target.adjust_stamina_loss(-sign * absolute_power * 2)
			else
				living_target.adjust_chromity_overheat(-sign * absolute_power * 2)
			if(announce && caster != target)
				to_chat(caster, span_notice("[demon_name] [sign > 0 ? "усиливает" : "ослабляет"] [target]."))
			return TRUE
	return FALSE

/datum/cyberspace_demon/proc/apply_special_effects(mob/living/caster, atom/target, current_power, physical_world)
	if(!length(special_effects) || is_memory_editor() || effect == CYBER_DEMON_EFFECT_MOVEMENT || effect == CYBER_DEMON_EFFECT_WALL)
		return
	var/secondary_power = current_power ? sign(current_power) * max(1, round(abs(current_power) * CYBER_DEMON_SPECIAL_SECONDARY_MULTIPLIER, 1)) : 0
	var/end_delay = max(1 SECONDS, duration || CYBER_DEMON_SPECIAL_SPREAD_DELAY)
	if((CYBER_DEMON_SPECIAL_EMP in special_effects) || (CYBER_DEMON_SPECIAL_EMP_LIGHT in special_effects))
		addtimer(CALLBACK(src, PROC_REF(apply_emp_aftershock), WEAKREF(caster), WEAKREF(target), EMP_LIGHT, physical_world), end_delay)
	if(CYBER_DEMON_SPECIAL_EMP_HEAVY in special_effects)
		addtimer(CALLBACK(src, PROC_REF(apply_emp_aftershock), WEAKREF(caster), WEAKREF(target), EMP_HEAVY, physical_world), end_delay)
	if(CYBER_DEMON_SPECIAL_MASS in special_effects)
		apply_mass_effect(caster, target, secondary_power, physical_world)
	if(CYBER_DEMON_SPECIAL_JUMP in special_effects)
		addtimer(CALLBACK(src, PROC_REF(apply_jump_effect_delayed), WEAKREF(caster), WEAKREF(target), secondary_power, physical_world), end_delay)
	if(CYBER_DEMON_SPECIAL_SPREAD in special_effects)
		var/spread_delay = duration || CYBER_DEMON_SPECIAL_SPREAD_DELAY
		addtimer(CALLBACK(src, PROC_REF(apply_spread_effect), WEAKREF(caster), WEAKREF(target), secondary_power, physical_world), spread_delay)
	if(CYBER_DEMON_SPECIAL_REPEAT in special_effects)
		addtimer(CALLBACK(src, PROC_REF(apply_repeat_effect), WEAKREF(caster), WEAKREF(target), secondary_power, physical_world, CYBER_DEMON_SPECIAL_REPEAT_LIMIT), end_delay)

/datum/cyberspace_demon/proc/apply_emp_aftershock(datum/weakref/caster_ref, datum/weakref/target_ref, emp_severity, physical_world)
	var/mob/living/caster = caster_ref?.resolve()
	var/atom/target = target_ref?.resolve()
	var/datum/cyberspace_node/target_node = get_target_node(target)
	var/turf/epicenter = get_turf(get_target_node_object(target) || target_node?.anchor || get_cyberspace_body_target(target) || target)
	if(!epicenter || !target)
		return FALSE
	var/heavy = emp_severity == EMP_HEAVY
	if(!physical_world)
		var/list/affected = list()
		for(var/obj/effect/cyberspace_object_trace/trace in range(heavy ? 3 : 2, target))
			var/obj/machinery/machine = trace.linked_object_ref?.resolve()
			if(istype(machine) && !(machine in affected))
				affected += machine
				machine.cp13_signal_interference(heavy ? 8 SECONDS : 3 SECONDS)
		return !!length(affected)
	empulse(epicenter, heavy ? 2 : -1, heavy ? 3 : 2, emp_source = caster)
	if(caster)
		to_chat(caster, span_notice("[demon_name] releases [heavy ? "a heavy" : "a weak"] EMP around [target]."))
	return TRUE

/datum/cyberspace_demon/proc/apply_jump_effect_delayed(datum/weakref/caster_ref, datum/weakref/origin_ref, current_power, physical_world, list/excluded, jumps_left = CYBER_DEMON_SPECIAL_JUMP_LIMIT)
	var/mob/living/caster = caster_ref?.resolve()
	var/atom/origin = origin_ref?.resolve()
	if(!origin || jumps_left <= 0)
		return FALSE
	if(!excluded)
		excluded = list(target_identity(origin), caster)
	var/atom/next_target = find_secondary_effect_target(caster, origin, excluded, current_power, physical_world, CYBER_DEMON_SPECIAL_JUMP_RANGE)
	if(!next_target || !apply_secondary_hit(caster, next_target, current_power, physical_world))
		return FALSE
	excluded += target_identity(next_target)
	if(caster)
		to_chat(caster, span_notice("[demon_name] jumps to [next_target]."))
	if(jumps_left > 1)
		addtimer(CALLBACK(src, PROC_REF(apply_jump_effect_delayed), caster_ref, WEAKREF(next_target), current_power, physical_world, excluded, jumps_left - 1), max(1 SECONDS, duration))
	return TRUE

/datum/cyberspace_demon/proc/apply_mass_effect(mob/living/caster, atom/origin, current_power, physical_world)
	var/applied = 0
	var/list/excluded = list(target_identity(origin), caster)
	for(var/atom/candidate as anything in range(CYBER_DEMON_SPECIAL_MASS_RANGE, origin))
		if(applied >= CYBER_DEMON_SPECIAL_MASS_LIMIT)
			break
		if(!can_apply_secondary_effect(caster, candidate, excluded, current_power, physical_world))
			continue
		excluded += target_identity(candidate)
		if(apply_secondary_hit(caster, candidate, current_power, physical_world))
			applied++
	if(applied && caster)
		to_chat(caster, span_notice("[demon_name] поражает соседние цели ([applied])."))
	return applied

/datum/cyberspace_demon/proc/apply_spread_effect(datum/weakref/caster_ref, datum/weakref/origin_ref, current_power, physical_world)
	var/mob/living/caster = caster_ref?.resolve()
	var/atom/origin = origin_ref?.resolve()
	if(!origin)
		return FALSE
	var/list/excluded = list(target_identity(origin), caster)
	var/atom/next_target = find_secondary_effect_target(caster, origin, excluded, current_power, physical_world, CYBER_DEMON_SPECIAL_SPREAD_RANGE)
	if(!next_target)
		return FALSE
	if(apply_secondary_hit(caster, next_target, current_power, physical_world))
		if(caster)
			to_chat(caster, span_notice("[demon_name] spreads from [origin] to [next_target]."))
		return TRUE
	return FALSE

/datum/cyberspace_demon/proc/apply_repeat_effect(datum/weakref/caster_ref, datum/weakref/origin_ref, current_power, physical_world, repeats_left)
	var/mob/living/caster = caster_ref?.resolve()
	var/atom/origin = origin_ref?.resolve()
	if(!origin || repeats_left <= 0)
		return FALSE
	if(!apply_secondary_hit(caster, origin, current_power, physical_world))
		return FALSE
	to_chat(caster, span_notice("[demon_name] повторно действует на [origin]."))
	if(repeats_left > 1)
		addtimer(CALLBACK(src, PROC_REF(apply_repeat_effect), caster_ref, origin_ref, current_power, physical_world, repeats_left - 1), max(1 SECONDS, duration))
	return TRUE

/// Resolve defenses once per hit and start its own pulse train, never another chain.
/datum/cyberspace_demon/proc/apply_secondary_hit(mob/living/caster, atom/target, power, physical_world)
	if(!caster || !target || effect == CYBER_DEMON_EFFECT_MOVEMENT || is_memory_editor())
		return FALSE
	var/list/application = list("power" = power)
	if(!apply_primary_effect(caster, target, power, physical_world, FALSE, application))
		return FALSE
	schedule_periodic_effects(caster, target, application, physical_world)
	return TRUE

/datum/cyberspace_demon/proc/find_secondary_effect_target(mob/living/caster, atom/origin, list/excluded, power, physical_world, radius)
	var/list/candidates = list()
	var/list/seen = excluded.Copy()
	for(var/atom/candidate as anything in range(radius, origin))
		if(can_apply_secondary_effect(caster, candidate, seen, power, physical_world))
			candidates += candidate
			seen += target_identity(candidate)
	return length(candidates) ? pick(candidates) : null

/datum/cyberspace_demon/proc/can_apply_secondary_effect(mob/living/caster, atom/candidate, list/excluded, power, physical_world)
	if(QDELETED(candidate) || isturf(candidate))
		return FALSE
	if(physical_world)
		if(!isliving(candidate) && effect != CYBER_DEMON_EFFECT_EMP)
			return FALSE
	else if(!istype(candidate, /mob/eye/cyberspace_avatar) && !istype(candidate, /mob/living/basic/cyberspace_alternative) && !istype(candidate, /obj/effect/cyberspace_avatar_shell) && !istype(candidate, /obj/effect/cyberspace_imprint_shell) && !istype(candidate, /obj/effect/cyberspace_node_shell) && !istype(candidate, /obj/effect/cyberspace_object_trace) && !istype(candidate, /obj/effect/cyberspace_wall_shell))
		return FALSE
	return !(target_identity(candidate) in excluded) && can_target(caster, candidate, power, physical_world)

/// Validate the clicked representation before paying, and again when delayed hits arrive.
/datum/cyberspace_demon/proc/can_target(mob/living/caster, atom/target, power, physical_world)
	if(QDELETED(target) || is_blocked_by_key(target))
		return FALSE
	switch(effect)
		if(CYBER_DEMON_EFFECT_MOVEMENT)
			return can_move_projection(caster, get_turf(target), physical_world)
		if(CYBER_DEMON_EFFECT_WALL)
			if(physical_world)
				var/obj/machinery/door/airlock/door = target
				return istype(door) && !door.locked && !door.operating && !door.welded && door.is_operational
			return power > 0 && !isnull(get_turf(target))
		if(CYBER_DEMON_EFFECT_CRYPTOKEY)
			if(physical_world)
				return copy_contact_key(caster, target, TRUE)
		if(CYBER_DEMON_EFFECT_PROTECTION)
			if(physical_world)
				var/mob/living/person = target
				return istype(person) && person.has_neural_implant() && !person.get_neural_interface().get_ice().is_breached()
		if(CYBER_DEMON_EFFECT_PREBUILT)
			return FALSE
		if(CYBER_DEMON_EFFECT_ENGRAM_STUN)
			if(physical_world)
				var/mob/living/carbon/carrier = target
				return istype(carrier) && !!carrier.get_neural_interface()?.engram_chip
			var/mob/eye/cyberspace_avatar/engram = get_cyberspace_avatar_target(target)
			return engram?.session?.active && engram.session.mode == CYBERSPACE_MODE_ENGRAM
	if(istype(target, /mob/living/basic/cyberspace_alternative))
		var/mob/living/basic/cyberspace_alternative/hunter = target
		return !physical_world && hunter.stat != DEAD && power > 0 && (effect in list(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN))
	if(istype(target, /obj/effect/cyberspace_wall_shell))
		return effect == CYBER_DEMON_EFFECT_DAMAGE
	var/datum/cyberspace_node/node = get_target_node(target)
	if(node)
		if(physical_world)
			return FALSE
		var/atom/movable/device = get_target_node_object(target)
		if(istype(target, /obj/effect/cyberspace_object_trace) && (!device || !node.has_object(device)))
			return FALSE
		switch(effect)
			if(CYBER_DEMON_EFFECT_CRYPTOKEY)
				return caster?.cyberspace_session?.active && caster.cyberspace_session.is_connected_to_node(node) && node.copy_breached_keys(caster, device, check_only = TRUE)
			if(CYBER_DEMON_EFFECT_EMP)
				return !isnull(device || node.anchor)
			if(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN, CYBER_DEMON_EFFECT_ACID, CYBER_DEMON_EFFECT_TOX, CYBER_DEMON_EFFECT_PROTECTION, CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF)
				var/datum/cyber_ice/defense = device ? node.get_object_ice(device) : node.get_ice()
				return defense && !defense.is_breached()
		return FALSE
	if(effect == CYBER_DEMON_EFFECT_PROTECTION || effect == CYBER_DEMON_EFFECT_CRYPTOKEY)
		return FALSE
	if(effect == CYBER_DEMON_EFFECT_EMP && physical_world && !isliving(target))
		return ismachinery(target) || isitem(target) || istype(target, /obj/vehicle)
	var/mob/living/person = get_cyberspace_body_target(target)
	if(!person)
		return FALSE
	if(effect == CYBER_DEMON_EFFECT_CLOAK || effect == CYBER_DEMON_EFFECT_VANISH)
		return duration > 0 && (physical_world ? isliving(target) : !!get_cyberspace_avatar_target(target))
	if(requires_neural_living_target() && !person.has_neural_implant())
		return FALSE
	if(effect == CYBER_DEMON_EFFECT_SCAN || is_memory_editor())
		if(physical_world)
			return iscarbon(target) && person.stat != DEAD && (!is_memory_editor() || cp13_contact_memory_ice(caster, person)?.is_breached())
		if(!get_neural_scan_target(target) || person.stat == DEAD)
			return FALSE
	if(!physical_world && (effect in list(CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM, CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED, CYBER_DEMON_EFFECT_BLIND, CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE)) && !person.is_projected_into_cyberspace())
		return FALSE
	if(!physical_world && !isliving(target))
		if(person.stat == DEAD || !get_neural_scan_target(target))
			return FALSE
		if(effect == CYBER_DEMON_EFFECT_DAMAGE)
			var/datum/cyber_ice/defense = person.get_neural_interface()?.get_ice()
			return defense && !defense.is_breached()
		if(is_hostile_negative_effect(power) && !person.get_neural_interface()?.neural_ice?.is_breached())
			return FALSE
	if(effect in list(CYBER_DEMON_EFFECT_ATTRIBUTE, CYBER_DEMON_EFFECT_SKILL, CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF))
		return person.mind && duration > 0
	if(effect in list(CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED))
		return duration > 0
	return TRUE

/// The shell and eye of the same avatar count as one person in a chain.
/datum/cyberspace_demon/proc/target_identity(atom/target)
	return get_cyberspace_body_target(target) || get_target_node_object(target) || target

/datum/cyberspace_demon/proc/get_summary()
	return "[demon_name] ([memory_cost] memory, [get_net_data_cost()] net-data): [description]"

/datum/cyberspace_demon/custom
	demon_name = "Custom demon"
	description = "A custom compiled demon."

/datum/cyberspace_demon/wall
	demon_name = "Стена"
	description = "Возводит сетевую стену или запирает электронную дверь на 30 секунд."
	effect = CYBER_DEMON_EFFECT_WALL
	effect_power = 100
	cast_time = 1 SECONDS
	activation_delay = CYBER_DEMON_WALL_BUILD_TIME
	cooldown = CYBER_DEMON_WALL_COOLDOWN
	memory_cost = CYBER_DEMON_PREBUILT_MEMORY
	net_data_cost = 2
	prebuilt = TRUE

/datum/cyberspace_demon/cloak
	demon_name = "Сокрытие"
	description = "Прячет проекцию или маскирует тело. Камеры рядом с телом ловят помехи."
	effect = CYBER_DEMON_EFFECT_CLOAK
	effect_power = 90
	cast_time = 2 SECONDS
	duration = CYBER_DEMON_CLOAK_DURATION
	cooldown = CYBER_DEMON_CLOAK_COOLDOWN
	memory_cost = CYBER_DEMON_PREBUILT_MEMORY
	net_data_cost = 3
	special_effects = list(CYBER_DEMON_SPECIAL_STEALTH)
	prebuilt = TRUE

/datum/cyberspace_demon/vanish
	demon_name = "Маскировка"
	description = "Прячет проекцию на 30 секунд или маскирует тело на 120 секунд."
	effect = CYBER_DEMON_EFFECT_VANISH
	effect_power = 100
	cast_time = 3 SECONDS
	duration = CYBER_DEMON_VANISH_DURATION
	cooldown = CYBER_DEMON_VANISH_COOLDOWN
	memory_cost = CYBER_DEMON_PREBUILT_MEMORY
	net_data_cost = 4
	special_effects = list(CYBER_DEMON_SPECIAL_STEALTH)
	prebuilt = TRUE

/datum/cyberspace_demon/soulcatcher
	demon_name = "Душелов"
	description = "На 120 секунд останавливает энграмму в Сети или подавляет её в чипе носителя."
	effect = CYBER_DEMON_EFFECT_ENGRAM_STUN
	effect_power = 1
	cast_time = 3 SECONDS
	duration = CYBER_DEMON_SOULCATCHER_DURATION
	cooldown = CYBER_DEMON_SOULCATCHER_COOLDOWN
	memory_cost = CYBER_DEMON_PREBUILT_MEMORY
	net_data_cost = 4
	prebuilt = TRUE

/datum/cyberspace_demon/soulconduit
	demon_name = "Душепроводчик"
	description = "Переносит энграмму в носитель или выбрасывает ее с чипа в сетевой мир."
	effect = CYBER_DEMON_EFFECT_PREBUILT
	effect_power = 1
	cast_time = 10 SECONDS
	duration = CYBER_DEMON_SOULCONDUIT_DURATION
	cooldown = CYBER_DEMON_SOULCONDUIT_COOLDOWN
	memory_cost = CYBER_DEMON_PREBUILT_MEMORY
	net_data_cost = 5
	prebuilt = TRUE

/datum/cyberspace_demon/soulconduit/can_target(mob/living/caster, atom/target, power, physical_world)
	if(!caster || QDELETED(target) || is_blocked_by_key(target))
		return FALSE
	var/obj/item/cyberspace_engram_chip/chip = target
	if(istype(chip))
		return !!chip.get_bound_body()
	if(!find_held_engram_chip(caster))
		return FALSE
	if(isliving(target))
		var/mob/living/person = target
		return person.mind && person.has_neural_implant()
	var/mob/eye/cyberspace_avatar/engram = get_cyberspace_avatar_target(target)
	return !physical_world && engram?.session?.active && engram.session.mode == CYBERSPACE_MODE_ENGRAM

/datum/cyberspace_demon/soulconduit/apply_primary_effect(mob/living/caster, atom/target, current_power, physical_world, announce = TRUE, list/application)
	if(is_blocked_by_key(target))
		return FALSE
	var/obj/item/cyberspace_engram_chip/chip = target
	if(istype(chip))
		var/mob/living/chip_body = chip.get_bound_body()
		if(chip_body && chip_body.cyberspace_session && chip_body.cyberspace_session.mode == CYBERSPACE_MODE_ENGRAM)
			return chip.receive_engram(caster)
		return chip.eject_bound_engram(caster)

	var/mob/eye/cyberspace_avatar/engram_avatar = istype(target, /obj/effect/cyberspace_avatar_shell) ? get_cyberspace_avatar_target(target) : target
	if(istype(engram_avatar) && engram_avatar.session?.mode == CYBERSPACE_MODE_ENGRAM)
		return bind_engram_avatar_to_chip(caster, engram_avatar)

	var/mob/living/living_target = target
	if(istype(living_target))
		if(!living_target.has_neural_implant())
			to_chat(caster, span_warning("[living_target] has no neural interface for [demon_name] to bind to."))
			return FALSE
		var/obj/item/cyberspace_engram_chip/held_chip = find_held_engram_chip(caster)
		if(!held_chip)
			to_chat(caster, span_warning("[demon_name] needs an engram chip in hand to bind a physical target."))
			return FALSE
		return held_chip.bind_body(living_target, caster)

	to_chat(caster, span_warning("[demon_name] needs an engram chip, physical body, or active engram target."))
	return FALSE

/datum/cyberspace_demon/soulconduit/proc/bind_engram_avatar_to_chip(mob/living/caster, mob/eye/cyberspace_avatar/engram_avatar)
	var/obj/item/cyberspace_engram_chip/chip = find_held_engram_chip(caster)
	if(!chip)
		to_chat(caster, span_warning("[demon_name] needs an engram chip in hand."))
		return FALSE
	if(!caster?.is_projected_into_cyberspace())
		return FALSE
	var/datum/weakref/original_session = WEAKREF(caster.cyberspace_session)
	var/turf/original_turf = get_turf(engram_avatar)
	to_chat(caster, span_notice("[demon_name] starts synchronizing [engram_avatar] with [chip]."))
	if(!do_after(caster, duration, target = engram_avatar, timed_action_flags = IGNORE_USER_LOC_CHANGE|IGNORE_HELD_ITEM, hidden = TRUE))
		to_chat(caster, span_warning("[demon_name] loses the engram synchronization window."))
		return FALSE
	if(!same_deployment_world(caster, FALSE, original_session) || QDELETED(engram_avatar) || is_blocked_by_key(engram_avatar))
		return FALSE
	if(get_turf(engram_avatar) != original_turf)
		to_chat(caster, span_warning("[engram_avatar] moved before synchronization completed."))
		return FALSE
	if(!engram_avatar.session || engram_avatar.session.mode != CYBERSPACE_MODE_ENGRAM)
		to_chat(caster, span_warning("[engram_avatar] is no longer an active engram."))
		return FALSE
	if(find_held_engram_chip(caster) != chip)
		to_chat(caster, span_warning("[demon_name] needs the same engram chip in hand when synchronization completes."))
		return FALSE
	var/mob/living/bound_body = engram_avatar.body_ref?.resolve()
	if(!bound_body)
		return FALSE
	if(!engram_avatar.session.can_transfer_engram(chip, caster) || !chip.bind_body(bound_body, caster))
		return FALSE
	engram_avatar.session.set_engram_anchor(chip)
	bound_body.cyberspace_transition_blocked_until = max(bound_body.cyberspace_transition_blocked_until, world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK)
	chip.transition_blocked_until = max(chip.transition_blocked_until, world.time + CYBERSPACE_ENGRAM_TRANSFER_BLOCK)
	to_chat(caster, span_notice("[demon_name] binds [bound_body]'s active engram to [chip]."))
	return TRUE

/datum/cyberspace_demon/blink
	demon_name = "Скачок"
	description = "Скачок аватара в Сети или рывок до 6 клеток в физическом мире."
	effect = CYBER_DEMON_EFFECT_MOVEMENT
	effect_power = 1
	cast_time = 1.5 SECONDS
	memory_cost = CYBER_DEMON_PREBUILT_MEMORY
	net_data_cost = 2
	prebuilt = TRUE

/proc/get_cyberdemon_catalog()
	return list(
		"Стена" = /datum/cyberspace_demon/wall,
		"Маскировка" = /datum/cyberspace_demon/vanish,
		"Душелов" = /datum/cyberspace_demon/soulcatcher,
		"Душепроводчик" = /datum/cyberspace_demon/soulconduit,
		"Скачок" = /datum/cyberspace_demon/blink,
	)

/proc/get_cyberdemon_effect_choices()
	return list(
		"Пробой" = CYBER_DEMON_EFFECT_DAMAGE,
		"Перегрев" = CYBER_DEMON_EFFECT_BURN,
		"Истощение" = CYBER_DEMON_EFFECT_STAMINA,
		"Помехи" = CYBER_DEMON_EFFECT_BLIND,
		"Белый шум" = CYBER_DEMON_EFFECT_DEAF,
		"Молчание" = CYBER_DEMON_EFFECT_SILENCE,
		"Блокировка" = CYBER_DEMON_EFFECT_BLOCK_DEMONS,
		"ЭМИ" = CYBER_DEMON_EFFECT_EMP,
		"Душелов" = CYBER_DEMON_EFFECT_ENGRAM_STUN,
		"Стена" = CYBER_DEMON_EFFECT_WALL,
		"Скачок" = CYBER_DEMON_EFFECT_MOVEMENT,
		"Маскировка" = CYBER_DEMON_EFFECT_VANISH,
		"Защита" = CYBER_DEMON_EFFECT_PROTECTION,
		"Охлаждение" = CYBER_DEMON_EFFECT_OVERHEAT_DELTA,
		"Стимуляция" = CYBER_DEMON_EFFECT_STIM,
		"Характеристика" = CYBER_DEMON_EFFECT_ATTRIBUTE,
		"Навык" = CYBER_DEMON_EFFECT_SKILL,
		"Ускорение" = CYBER_DEMON_EFFECT_MOVE_SPEED,
		"Реакция" = CYBER_DEMON_EFFECT_INTERACTION_SPEED,
		"Оптимизация" = CYBER_DEMON_EFFECT_BUFF,
		"Деградация" = CYBER_DEMON_EFFECT_DEBUFF,
		"Сканирование" = CYBER_DEMON_EFFECT_SCAN,
		"Слепок ключа" = CYBER_DEMON_EFFECT_CRYPTOKEY,
		"Внушение" = CYBER_DEMON_EFFECT_PLANT_MEMORY,
		"Забвение" = CYBER_DEMON_EFFECT_ERASE_MEMORY,
	)

/proc/get_cyberdemon_special_choices()
	return list(
		"Массовость" = CYBER_DEMON_SPECIAL_MASS,
		"Распространяемость" = CYBER_DEMON_SPECIAL_SPREAD,
		"Прыжок" = CYBER_DEMON_SPECIAL_JUMP,
		"Повтор" = CYBER_DEMON_SPECIAL_REPEAT,
		"Стелс" = CYBER_DEMON_SPECIAL_STEALTH,
		"Слабый ЗЭМИ (ZEMP)" = CYBER_DEMON_SPECIAL_EMP_LIGHT,
		"Сильный ЗЭМИ (ZEMP)" = CYBER_DEMON_SPECIAL_EMP_HEAVY,
	)

/proc/get_cyberdemon_manufacturer_choices()
	var/list/choices = list("Independent")
	var/list/brands = cyberpunk_neural_interface_choices()
	for(var/brand in brands)
		choices += brands[brand]
	return choices

/proc/is_valid_cyberdemon_effect(effect_id)
	var/list/effects = get_cyberdemon_effect_choices()
	for(var/name in effects)
		if(effects[name] == effect_id)
			return TRUE
	return FALSE

/proc/is_valid_cyberdemon_special(special_id)
	var/list/specials = get_cyberdemon_special_choices()
	for(var/name in specials)
		if(specials[name] == special_id)
			return TRUE
	return FALSE

/proc/is_valid_cyberdemon_manufacturer(manufacturer)
	return manufacturer == "Independent" || !isnull(cyberpunk_major_corp_for_manufacturer(manufacturer))

/proc/get_cyberdemon_skill_from_id(skill_id)
	for(var/skill_type in GLOB.skill_types)
		if("[skill_type]" == "[skill_id]")
			return skill_type
	return SKILL_HACKING

/proc/cyberdemon_attributes_ui_data()
	var/list/attributes_data = list()
	for(var/attribute_type in GLOB.attribute_types)
		var/datum/attribute/attribute = new attribute_type()
		attributes_data += list(list(
			"id" = attribute.id,
			"name" = attribute.name,
		))
		qdel(attribute)
	return attributes_data

/proc/cyberdemon_skills_ui_data()
	var/list/skills_data = list()
	for(var/skill_type in GLOB.skill_types)
		var/datum/skill/skill_datum = GetSkillRef(skill_type)
		if(!skill_datum || !skill_datum.is_character_skill())
			continue
		skills_data += list(list(
			"id" = "[skill_type]",
			"name" = skill_datum.name,
		))
	return skills_data

/proc/get_cyberdemon_compiler_keys(mob/living/user)
	var/list/datum/cyberpunk_crypto_key/keys = list()
	keys |= user.get_cyberpunk_crypto_memory() || list()
	var/obj/item/card/id/card = user.get_cyberpunk_access_card()
	if(card?.cyberpunk_crypto_keys)
		keys |= card.cyberpunk_crypto_keys
	return keys

/proc/create_custom_cyberdemon_from_params(list/params, mob/living/user)
	var/mode = params["mode"] || "network"
	if(!(mode in list("network", "physical", "both")))
		return null
	var/datum/cyberspace_demon/program = cp13_build_demon_profile(params, user, mode == "physical")
	if(!program)
		return null
	program.deployment_mode = mode
	if(mode != "both")
		return program
	var/list/settings = params["physical_profile"]
	if(!islist(settings))
		qdel(program)
		return null
	// The two modes share identity, protection keys and modifiers. Never trust a second effect or price.
	var/list/physical = params.Copy()
	for(var/field in list("power", "cast_time", "duration", "frequency", "stamina_cost", "activation_delay", "physical_range", "network_range", "target_skill", "target_attribute", "affects_attribute"))
		physical[field] = settings[field]
	var/datum/cyberspace_demon/other = cp13_build_demon_profile(physical, user, TRUE)
	if(!other)
		qdel(program)
		return null
	program.physical_profile = other
	other.parent_program = WEAKREF(program)
	program.memory_cost = max(program.memory_cost, other.memory_cost) + 1
	program.net_data_cost = CEILING(max(program.net_data_cost, other.net_data_cost) * 1.25, 1)
	program.psychic_damage = CYBER_DEMON_DEFAULT_PSYCHIC_DAMAGE + round(program.memory_cost / 3)
	other.psychic_damage = program.psychic_damage
	return program

/proc/cp13_build_demon_profile(list/params, mob/living/user, physical_world)
	if(user?.mind?.has_antag_datum(/datum/antagonist/cyberpunk/major/data_cult))
		to_chat(user, span_warning("Культисты используют способности Контрл и не разрабатывают демонов."))
		return null
	var/effect_id = params["effect"]
	if(!is_valid_cyberdemon_effect(effect_id))
		return null

	var/raw_name = params["name"]
	var/demon_name = trim("[raw_name]")
	if(!length(demon_name))
		demon_name = "Custom demon"
	demon_name = copytext_char(demon_name, 1, 33)

	var/raw_power = params["power"]
	var/raw_cast_time = params["cast_time"]
	var/raw_duration = params["duration"]
	var/raw_activation_delay = params["activation_delay"]
	var/raw_frequency = params["frequency"]
	var/raw_stamina_cost = params["stamina_cost"]
	var/raw_manufacturer = params["manufacturer"]
	var/list/rules = cyberdemon_design_rules(effect_id, physical_world)
	var/power = clamp(round(text2num("[raw_power]") || 0, 1), -100, 100)
	if(rules["power_mode"] == "none")
		power = 0
	else if(!power || (rules["power_mode"] == "positive" && power < 0))
		return null
	var/cast_seconds = clamp(round(text2num("[raw_cast_time]") || 0), 0, 60)
	var/duration_seconds = clamp(round(text2num("[raw_duration]") || 0), 0, 300)
	if(rules["time_mode"] == "none")
		duration_seconds = 0
	else if(!duration_seconds && rules["time_mode"] == "required")
		return null
	var/activation_seconds = clamp(round(text2num("[raw_activation_delay]") || 0), 0, 120)
	var/frequency = CYBER_DEMON_DEFAULT_FREQUENCY
	if(duration_seconds && rules["time_mode"] == "periodic")
		frequency = clamp(round(text2num("[raw_frequency]") || CYBER_DEMON_DEFAULT_FREQUENCY), 1, CYBER_DEMON_MAX_FREQUENCY)
	var/stamina_cost = isnull(raw_stamina_cost) ? CYBER_DEMON_BASE_STAMINA_COST : clamp(round(text2num("[raw_stamina_cost]") || 0), 0, 100)
	var/manufacturer = copytext_char(trim("[raw_manufacturer]"), 1, 33)
	if(!length(manufacturer) || !is_valid_cyberdemon_manufacturer(manufacturer))
		manufacturer = "Independent"
	var/target_attribute = params["target_attribute"]
	if(!(target_attribute in ATTRIBUTE_ALL))
		target_attribute = ATTRIBUTE_STRENGTH
	var/target_skill = get_cyberdemon_skill_from_id(params["target_skill"])
	var/combined = (effect_id in list(CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF))
	if(effect_id == CYBER_DEMON_EFFECT_ATTRIBUTE || (combined && params["affects_attribute"]))
		if(!(params["target_attribute"] in ATTRIBUTE_ALL))
			return null
	if(effect_id == CYBER_DEMON_EFFECT_SKILL || (combined && !params["affects_attribute"]))
		var/datum/skill/skill = GetSkillRef(target_skill)
		if("[target_skill]" != params["target_skill"] || !skill?.is_character_skill())
			return null

	var/list/specials = list()
	var/list/raw_specials = params["specials"]
	if(!islist(raw_specials))
		raw_specials = list()
	for(var/special in raw_specials)
		if(length(specials) >= CYBER_DEMON_MAX_SPECIAL_EFFECTS || !(special in rules["allowed"]) || (special in specials))
			return null
		specials += special
	if(cyberdemon_conflicting_specials(specials))
		return null

	var/datum/cyberspace_demon/custom/new_demon = new()
	new_demon.demon_name = demon_name
	new_demon.description = "Custom [effect_id] demon."
	new_demon.effect = effect_id
	new_demon.deployment_mode = physical_world ? "physical" : "network"
	new_demon.effect_power = effect_id == CYBER_DEMON_EFFECT_OVERHEAT_DELTA ? -power : power
	new_demon.cooldown = rules["cooldown"] SECONDS
	new_demon.cast_time = round(cast_seconds) SECONDS
	new_demon.physical_range = rules["network_only"] ? 1 : clamp(cyberdemon_parse_ui_index(params["physical_range"]) || 6, 1, 20)
	new_demon.network_range = rules["contact"] ? 1 : clamp(cyberdemon_parse_ui_index(params["network_range"]) || 12, new_demon.physical_range, 30)
	if(rules["dash"])
		new_demon.physical_range = 4
		new_demon.network_range = 4
	var/list/requested_keys = params["blocking_keys"]
	if(islist(requested_keys) && length(requested_keys))
		for(var/datum/cyberpunk_crypto_key/key as anything in get_cyberdemon_compiler_keys(user))
			if(key.code in requested_keys)
				new_demon.blocking_keys += key
			if(length(new_demon.blocking_keys) >= 3)
				break
	new_demon.duration = round(duration_seconds) SECONDS
	new_demon.activation_delay = round(activation_seconds) SECONDS
	new_demon.effect_frequency = frequency
	new_demon.stamina_cost = stamina_cost
	new_demon.target_attribute = target_attribute
	new_demon.target_skill = target_skill
	new_demon.affects_attribute = !!params["affects_attribute"]
	new_demon.special_effects = specials
	new_demon.manufacturer = manufacturer
	new_demon.calculate_price(rules)
	return new_demon

/// The same tariffs are sent to the editor. Stock firmware keeps its authored footprint.
/proc/cyberdemon_base_price(effect)
	switch(effect)
		if(CYBER_DEMON_EFFECT_SCAN)
			return list("base_memory" = 1, "base_data" = 5)
		if(CYBER_DEMON_EFFECT_OVERHEAT, CYBER_DEMON_EFFECT_OVERHEAT_DELTA)
			return list("base_memory" = 1, "base_data" = 8)
		if(CYBER_DEMON_EFFECT_DAMAGE, CYBER_DEMON_EFFECT_BURN, CYBER_DEMON_EFFECT_STAMINA, CYBER_DEMON_EFFECT_STIM)
			return list("base_memory" = 2, "base_data" = 15)
		if(CYBER_DEMON_EFFECT_ATTRIBUTE, CYBER_DEMON_EFFECT_SKILL, CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED)
			return list("base_memory" = 2, "base_data" = 20)
		if(CYBER_DEMON_EFFECT_DEAF, CYBER_DEMON_EFFECT_SILENCE)
			return list("base_memory" = 2, "base_data" = 20)
		if(CYBER_DEMON_EFFECT_BLIND)
			return list("base_memory" = 2, "base_data" = 30)
		if(CYBER_DEMON_EFFECT_CRYPTOKEY)
			return list("base_memory" = 3, "base_data" = 35)
		if(CYBER_DEMON_EFFECT_PROTECTION, CYBER_DEMON_EFFECT_WALL)
			return list("base_memory" = 3, "base_data" = 25)
		if(CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF)
			return list("base_memory" = 3, "base_data" = 40)
		if(CYBER_DEMON_EFFECT_EMP)
			return list("base_memory" = 3, "base_data" = 45)
		if(CYBER_DEMON_EFFECT_BLOCK_IMPLANTS)
			return list("base_memory" = 4, "base_data" = 60)
		if(CYBER_DEMON_EFFECT_BLOCK_DEMONS)
			return list("base_memory" = 4, "base_data" = 50)
		if(CYBER_DEMON_EFFECT_MOVEMENT, CYBER_DEMON_EFFECT_CLOAK)
			return list("base_memory" = 4, "base_data" = 45)
		if(CYBER_DEMON_EFFECT_VANISH, CYBER_DEMON_EFFECT_ENGRAM_STUN)
			return list("base_memory" = 5, "base_data" = 70)
		if(CYBER_DEMON_EFFECT_PLANT_MEMORY)
			return list("base_memory" = 5, "base_data" = 80)
		if(CYBER_DEMON_EFFECT_ERASE_MEMORY)
			return list("base_memory" = 6, "base_data" = 100)

/proc/cyberdemon_special_price(special)
	switch(special)
		if(CYBER_DEMON_SPECIAL_STEALTH)
			return list("memory" = 1, "percent" = 125)
		if(CYBER_DEMON_SPECIAL_SPREAD)
			return list("memory" = 1, "percent" = 135)
		if(CYBER_DEMON_SPECIAL_JUMP)
			return list("memory" = 2, "percent" = 175)
		if(CYBER_DEMON_SPECIAL_REPEAT)
			return list("memory" = 2, "percent" = 200)
		if(CYBER_DEMON_SPECIAL_MASS)
			return list("memory" = 2, "percent" = 250)
		if(CYBER_DEMON_SPECIAL_EMP_LIGHT)
			return list("memory" = 1, "percent" = 150)
		if(CYBER_DEMON_SPECIAL_EMP_HEAVY)
			return list("memory" = 2, "percent" = 200)

/// Price the normalized design, never any cost fields sent by a client.
/// The personal discount applies only when compiling, not when trading or copying.
/datum/cyberspace_demon/custom/proc/calculate_price(list/rules)
	memory_cost = rules["base_memory"]
	var/data_cost = rules["base_data"]
	var/strength = abs(effect_power)
	var/points = 0
	switch(effect)
		if(CYBER_DEMON_EFFECT_ATTRIBUTE, CYBER_DEMON_EFFECT_SKILL)
			points = strength
		if(CYBER_DEMON_EFFECT_BUFF, CYBER_DEMON_EFFECT_DEBUFF)
			points = max(1, round(strength / 10))
			data_cost += round((strength - 1) / 20)
		if(CYBER_DEMON_EFFECT_MOVE_SPEED, CYBER_DEMON_EFFECT_INTERACTION_SPEED)
			points = CEILING(strength / 10, 1)
		if(CYBER_DEMON_EFFECT_WALL)
			// A full wall needs 100 build points. It does not deal 100 damage.
			var/sections = round(max(0, strength - 1) / 25)
			memory_cost += sections
			data_cost += sections
		else
			if(strength)
				var/total = strength * (rules["time_mode"] == "periodic" ? periodic_hit_count(duration) : 1)
				memory_cost += round((strength - 1) / 20) + CEILING((total - strength) / 100, 1)
				data_cost += CEILING(max(0, total - 10) / 20, 1) + round(total / 500)
	if(points)
		memory_cost += round(points / 2)
		data_cost += round((points * points - 1) * 2 / 5)
	if(rules["time_mode"] == "required")
		var/extra_time = max(0, duration / 10 - 5)
		memory_cost += CEILING(extra_time / 30, 1)
		data_cost += CEILING(extra_time / 3, 1)
	var/extra_range = max(0, physical_range - 6) + max(0, network_range - 12)
	memory_cost += CEILING(extra_range / 10, 1)
	data_cost += CEILING(extra_range / 3, 1)

	// Apply the product once so selection order cannot change the price.
	var/multiplier = 1
	var/divisor = 1
	for(var/special in special_effects)
		var/list/tariff = cyberdemon_special_price(special)
		memory_cost += tariff["memory"]
		multiplier *= tariff["percent"]
		divisor *= 100
	data_cost = CEILING(data_cost * multiplier / divisor, 1)
	var/stamina_saved = max(0, CYBER_DEMON_BASE_STAMINA_COST - stamina_cost)
	data_cost = CEILING(data_cost * (100 + 5 * stamina_saved) / 100, 1)
	// Two seconds is standard. Waiting saves data but never compresses a program.
	var/seconds = (cast_time + activation_delay) / 10
	var/time_percent = seconds < 2 ? 100 + (2 - seconds) * 10 : max(60, 100 - 5 * (seconds - 2))
	net_data_cost = CEILING(data_cost * time_percent / 100, 1)
	psychic_damage = CYBER_DEMON_DEFAULT_PSYCHIC_DAMAGE + round(memory_cost / 3)

/proc/get_cyberdemon_type_from_id(demon_id)
	var/list/catalog = get_cyberdemon_catalog()
	for(var/name in catalog)
		var/demon_type = catalog[name]
		if("[demon_type]" == "[demon_id]")
			return demon_type
	return null

/proc/cyberdemon_to_ui_data(datum/cyberspace_demon/demon, index = 0, list/available_keys)
	var/list/selected_keys = list()
	for(var/list/choice as anything in available_keys)
		for(var/datum/cyberpunk_crypto_key/key as anything in demon.blocking_keys)
			if(choice["id"] == key.code)
				selected_keys += key.code
	return list(
		"blocking_keys" = selected_keys,
		"missing_keys" = length(demon.blocking_keys) - length(selected_keys),
		"index" = index,
		"name" = demon.demon_name,
		"description" = demon.description,
		"effect" = demon.effect,
		"mode" = demon.deployment_mode,
		"physical_profile" = demon.physical_profile ? cyberdemon_to_ui_data(demon.physical_profile, 0, available_keys) : null,
		"power" = demon.effect_power,
		"cast_time" = round(demon.cast_time / 10),
		"physical_range" = demon.physical_range,
		"network_range" = demon.network_range,
		"duration" = round(demon.duration / 10),
		"specials" = demon.special_effects.Copy(),
		"memory" = demon.memory_cost,
		"manufacturer" = demon.manufacturer,
		"net_data_cost" = demon.get_net_data_cost(),
		"psychic_damage" = demon.psychic_damage,
		"stamina_cost" = demon.stamina_cost,
		"activation_delay" = round(demon.activation_delay / 10),
		"frequency" = demon.effect_frequency,
		"target_attribute" = demon.target_attribute,
		"target_skill" = "[demon.target_skill]",
		"affects_attribute" = demon.affects_attribute,
		"cooldown" = round(demon.cooldown / 10),
		"prebuilt" = demon.prebuilt,
	)

/proc/cyberdemon_catalog_ui_data()
	var/list/catalog_data = list()
	var/list/catalog = get_cyberdemon_catalog()
	for(var/name in catalog)
		var/demon_type = catalog[name]
		var/datum/cyberspace_demon/demon = new demon_type
		var/list/demon_data = cyberdemon_to_ui_data(demon)
		demon_data["id"] = "[demon_type]"
		catalog_data += list(demon_data)
		qdel(demon)
	return catalog_data

/proc/cyberdemon_effects_ui_data()
	var/list/effects_data = list()
	var/list/effects = get_cyberdemon_effect_choices()
	for(var/name in effects)
		if(effects[name] == CYBER_DEMON_EFFECT_OVERHEAT)
			continue
		var/list/choice = cyberdemon_design_rules(effects[name])
		choice["physical"] = cyberdemon_design_rules(effects[name], TRUE)
		choice["name"] = name
		choice["id"] = effects[name]
		effects_data += list(choice)
	return effects_data

/proc/cyberdemon_specials_ui_data()
	var/list/specials_data = list()
	var/list/specials = get_cyberdemon_special_choices()
	for(var/name in specials)
		var/list/choice = cyberdemon_special_price(specials[name])
		choice["name"] = name
		choice["id"] = specials[name]
		specials_data += list(choice)
	return specials_data

/proc/find_held_cyberdeck(mob/user)
	if(!user)
		return null
	var/obj/item/clothing/gloves/cyberdeck/deck = locate(/obj/item/clothing/gloves/cyberdeck) in user.held_items
	if(!deck)
		deck = locate(/obj/item/clothing/gloves/cyberdeck) in user.contents
	return deck

#define CYBERPUNK_DATA_PAYLOAD_DEMON "demon"
#define CYBERPUNK_DATA_PAYLOAD_CRYPTOKEY "cryptokey"
#define CYBERPUNK_DATA_PAYLOAD_MUTATION "mutation"
#define CYBERPUNK_DATA_PAYLOAD_GENE_SEQUENCE "gene_sequence"
#define CYBERPUNK_DATA_PAYLOAD_REWARD_KEY "reward_key"

/proc/find_held_cyberdemon_disk(mob/user)
	if(!user)
		return null
	var/obj/item/cyberdemon_disk/disk = locate(/obj/item/cyberdemon_disk) in user.held_items
	if(!disk)
		disk = locate(/obj/item/cyberdemon_disk) in user.contents
	return disk

/proc/find_accessible_cyberdemon_disk(mob/user, obj/item/clothing/gloves/cyberdeck/deck)
	if(deck?.inserted_disk)
		return deck.inserted_disk
	if(istype(deck, /obj/item/clothing/gloves/cyberdeck/implant_proxy) && isliving(user))
		var/mob/living/runner = user
		var/obj/item/cyberdemon_disk/shard = runner.get_neural_interface()?.get_memory_shard()
		if(shard?.is_connected_to_memory(runner))
			return shard
	return find_held_cyberdemon_disk(user)

/proc/find_held_engram_chip(mob/user)
	if(!user)
		return null
	var/obj/item/cyberspace_engram_chip/chip = locate(/obj/item/cyberspace_engram_chip) in user.held_items
	if(!chip)
		chip = locate(/obj/item/cyberspace_engram_chip) in user.contents
	return chip

/proc/cyberdemon_compiler_key_choices(mob/user)
	var/list/available_keys = list()
	var/mob/living/living_user = user
	if(istype(living_user))
		for(var/datum/cyberpunk_crypto_key/key as anything in get_cyberdemon_compiler_keys(living_user))
			available_keys += list(list("id" = key.code, "name" = "[key.name] ([copytext(key.code, 1, 6)])"))
	return available_keys

/proc/cyberdemon_storage_ui_data(obj/item/clothing/gloves/cyberdeck/deck, obj/item/cyberdemon_disk/disk, datum/computer_file/program/demon_compiler/terminal, mob/user, virtual_terminal_present = FALSE, virtual_terminal_name = "temporary demon compiler", virtual_terminal_cooldown = 0)
	var/list/available_keys = cyberdemon_compiler_key_choices(user)
	var/mob/living/living_user = user

	var/list/deck_demons = list()
	if(deck)
		var/deck_index = 1
		for(var/datum/cyberspace_demon/demon as anything in deck.demons)
			deck_demons += list(cyberdemon_to_ui_data(demon, deck_index++, available_keys))

	var/list/terminal_demons = list()
	var/terminal_index = 1
	for(var/datum/cyberspace_demon/demon as anything in terminal?.demons)
		terminal_demons += list(cyberdemon_to_ui_data(demon, terminal_index++, available_keys))

	var/list/disk_demons = list()
	if(disk)
		disk.rebuild_demon_index()
		var/disk_index = 1
		for(var/datum/cyberspace_demon/demon as anything in disk.demons)
			disk_demons += list(cyberdemon_to_ui_data(demon, disk_index++, available_keys))

	return list(
		"net_data" = user?.mind?.cyber_net_data || 0,
		"blocking_key_choices" = available_keys,
		"compile_discount" = cyberdemon_compile_discount(user),
		"deck" = list(
			"present" = !!deck,
			"name" = deck?.name,
			"used_memory" = deck?.get_used_memory() || 0,
			"memory_capacity" = deck?.get_memory_capacity() || 0,
			"free_memory" = deck?.get_free_memory() || 0,
			"demons" = deck_demons,
		),
		"disk" = list(
			"present" = !!disk,
			"name" = disk?.port_label(),
			"ref" = disk ? REF(disk) : null,
			"used_memory" = disk?.get_used_memory() || 0,
			"memory_capacity" = disk?.memory_capacity || 0,
			"free_memory" = disk?.get_free_memory() || 0,
			"net_data" = disk?.stored_net_data || 0,
			"cryptokeys" = disk?.get_stored_cryptokey_count() || 0,
			"protected_library" = istype(disk, /obj/item/cyberdemon_disk/prebuilt),
			"memory_writer" = istype(living_user) && disk?.is_connected_to_memory(living_user),
			"demons" = disk_demons,
		),
		"terminal" = list(
			"present" = !!terminal || virtual_terminal_present,
			"name" = terminal?.filedesc || virtual_terminal_name,
			"cooldown" = terminal ? max(0, round((terminal.compile_cooldown_until - world.time) / 10)) : virtual_terminal_cooldown,
			"used_memory" = terminal?.get_used_memory() || 0,
			"memory_capacity" = terminal?.memory_capacity || 0,
			"free_memory" = terminal ? terminal.memory_capacity - terminal.get_used_memory() : 0,
			"demons" = terminal_demons,
		),
		"limits" = list(
			"max_specials" = CYBER_DEMON_MAX_SPECIAL_EFFECTS,
			"max_custom_memory" = CYBER_DEMON_MAX_COMPILED_MEMORY,
			"disk_memory" = CYBER_DEMON_DISK_MEMORY,
		),
	)

/proc/cyberdemon_compiler_static_data()
	return list(
		"effects" = cyberdemon_effects_ui_data(),
		"specials" = cyberdemon_specials_ui_data(),
		"manufacturers" = get_cyberdemon_manufacturer_choices(),
		"attributes" = cyberdemon_attributes_ui_data(),
		"skills" = cyberdemon_skills_ui_data(),
	)

/proc/cyberdemon_parse_ui_index(value)
	if(isnum(value))
		return round(value)
	return round(text2num("[value]"))

/proc/delete_cyberdemon_from_list(list/demons, index, mob/user, source_name)
	index = cyberdemon_parse_ui_index(index)
	if(index < 1 || index > length(demons))
		to_chat(user, span_warning("Invalid demon index for [source_name]."))
		return FALSE
	var/datum/cyberspace_demon/demon = demons[index]
	if(!demon)
		to_chat(user, span_warning("No demon exists in that [source_name] slot."))
		return FALSE
	if(demon.prebuilt && !istype(source_name, /obj/item/clothing/gloves/cyberdeck))
		to_chat(user, span_warning("Эта прошивка защищена от удаления."))
		return FALSE
	demons.Cut(index, index + 1)
	to_chat(user, span_notice("You delete [demon.demon_name] from [source_name]."))
	qdel(demon)
	return TRUE

/obj/item/cyberdemon_disk/proc/delete_demon_by_index(index, mob/user)
	rebuild_demon_index()
	index = cyberdemon_parse_ui_index(index)
	if(index < 1 || index > length(demons))
		to_chat(user, span_warning("Invalid demon index for [src]."))
		return FALSE
	var/datum/cyberspace_demon/demon = demons[index]
	if(!demon)
		to_chat(user, span_warning("No demon exists in that [src] slot."))
		return FALSE
	if(demon.prebuilt && istype(src, /obj/item/cyberdemon_disk/prebuilt))
		to_chat(user, span_warning("Эта щепка защищена от удаления прошивки."))
		return FALSE
	for(var/datum/cyberpunk_data_payload/demon/payload as anything in get_data_payloads(CYBERPUNK_DATA_PAYLOAD_DEMON))
		if(payload.contained_datum != demon)
			continue
		data_payloads -= payload
		qdel(payload)
		rebuild_demon_index()
		to_chat(user, span_notice("You delete [demon.demon_name] from [src]."))
		return TRUE
	to_chat(user, span_warning("[demon.demon_name] has no matching data payload on [src]."))
	return FALSE

/proc/handle_cyberdemon_storage_action(action, list/params, mob/living/user, obj/item/clothing/gloves/cyberdeck/deck, obj/item/cyberdemon_disk/disk)
	if(!istype(user) || !islist(params))
		return FALSE
	if(!(action in list("delete_deck", "delete_disk_keys", "delete_disk", "copy_to_disk", "load_from_disk", "download_net_data", "upload_net_data", "open_memory_writer", "upload_cryptokeys")))
		return FALSE
	if(action != "delete_deck" && (!disk || params["disk_ref"] != REF(disk)))
		to_chat(user, span_warning("Щепка извлечена или заменена. Проверьте носитель."))
		return FALSE
	switch(action)
		if("delete_disk_keys")
			if(disk)
				for(var/datum/cyberpunk_data_payload/cryptokey/payload as anything in disk.get_data_payloads(CYBERPUNK_DATA_PAYLOAD_CRYPTOKEY))
					disk.data_payloads -= payload
					qdel(payload)
				disk.stored_cryptokeys?.Cut()
			return TRUE
		if("delete_deck")
			if(deck)
				var/delete_index = cyberdemon_parse_ui_index(params["index"])
				var/datum/cyberspace_demon/deleted_demon = (delete_index >= 1 && delete_index <= length(deck.demons)) ? deck.demons[delete_index] : null
				if(delete_cyberdemon_from_list(deck.demons, delete_index, user, deck))
					deck.forget_demon(deleted_demon)
					deck.sync_demon_actions(user)
			return TRUE
		if("delete_disk")
			if(disk)
				disk.delete_demon_by_index(params["index"], user)
			return TRUE
		if("copy_to_disk")
			if(!deck)
				to_chat(user, span_warning("No cyberdeck is available."))
				return TRUE
			if(!disk)
				to_chat(user, span_warning("No demon disk is available."))
				return TRUE
			var/index = cyberdemon_parse_ui_index(params["index"])
			if(index < 1 || index > length(deck.demons))
				to_chat(user, span_warning("Invalid cyberdeck demon slot."))
				return TRUE
			var/datum/cyberspace_demon/demon = deck.demons[index]
			var/datum/cyberspace_demon/copy = demon.copy(demon.prebuilt)
			if(!disk.store_demon(copy, user))
				qdel(copy)
				return FALSE
			to_chat(user, span_notice("«[html_encode(demon.demon_name)]» скопирован на щепку."))
			return TRUE
		if("load_from_disk")
			if(!deck)
				to_chat(user, span_warning("No cyberdeck is available."))
				return TRUE
			if(!disk)
				to_chat(user, span_warning("No demon disk is available."))
				return TRUE
			disk.rebuild_demon_index()
			var/index = cyberdemon_parse_ui_index(params["index"])
			if(index < 1 || index > length(disk.demons))
				to_chat(user, span_warning("Invalid demon disk slot."))
				return TRUE
			var/datum/cyberspace_demon/demon = disk.demons[index]
			if(!demon)
				to_chat(user, span_warning("No demon exists in that disk slot."))
				return TRUE
			var/datum/cyberspace_demon/demon_copy = demon.copy()
			if(deck.store_demon(demon_copy, user))
				to_chat(user, span_notice("«[html_encode(demon.demon_name)]» загружен на деку."))
				SStgui.update_uis(deck)
				SStgui.update_uis(disk)
			else
				qdel(demon_copy)
			return TRUE
		if("download_net_data")
			if(!disk)
				to_chat(user, span_warning("No demon disk is available."))
				return TRUE
			var/amount = cyberdemon_parse_ui_index(params["amount"])
			if(amount <= 0)
				amount = user.mind?.cyber_net_data || 0
			disk.download_net_data(user, amount)
			return TRUE
		if("upload_net_data")
			if(!disk)
				to_chat(user, span_warning("No demon disk is available."))
				return TRUE
			disk.upload_net_data(user)
			return TRUE
		if("open_memory_writer")
			return user.open_cyberpunk_memory_writer(disk)
		if("upload_cryptokeys")
			if(!disk)
				to_chat(user, span_warning("No demon disk is available."))
				return TRUE
			disk.upload_cryptokeys(user)
			return TRUE
	return FALSE

/datum/action/cooldown/cyberdemon
	name = "Cyberdemon"
	desc = "Runs a compiled demon from a cyberdeck."
	background_icon_state = "bg_spell"
	button_icon = 'icons/obj/devices/circuitry_n_data.dmi'
	button_icon_state = "skillchip"
	overlay_icon_state = "bg_spell_border"
	click_to_activate = FALSE
	unset_after_click = TRUE
	check_flags = AB_CHECK_CONSCIOUS
	var/obj/item/clothing/gloves/cyberdeck/deck
	var/datum/cyberspace_demon/demon

/datum/action/cooldown/cyberdemon/New(datum/cyberspace_demon/new_demon, obj/item/clothing/gloves/cyberdeck/new_deck)
	. = ..(new_demon)
	demon = new_demon
	deck = new_deck
	if(demon)
		name = demon.demon_name
		desc = demon.description
		cooldown_time = demon.cooldown

/datum/action/cooldown/cyberdemon/Destroy()
	deck = null
	demon = null
	return ..()

/datum/action/cooldown/cyberdemon/IsAvailable(feedback = FALSE)
	. = ..()
	if(!.)
		return FALSE
	if(QDELETED(deck) || QDELETED(demon))
		return FALSE
	var/mob/living/living_owner = owner
	if(!istype(living_owner) || !(deck in living_owner.contents))
		if(feedback && owner)
			owner.balloon_alert(owner, "no cyberdeck")
		return FALSE
	if(living_owner.cyberdemon_demons_blocked())
		if(feedback)
			living_owner.balloon_alert(living_owner, "demons blocked")
		return FALSE
	if(world.time < demon.next_use)
		if(feedback)
			living_owner.balloon_alert(living_owner, "cooling")
		return FALSE
	return TRUE

/datum/action/cooldown/cyberdemon/Activate(atom/target)
	var/mob/living/user = owner
	if(!istype(user) || QDELETED(deck) || QDELETED(demon))
		return FALSE
	if(target && target != user && target != deck)
		return deck.release_or_prepare_demon(user, target, demon)
	return deck.select_demon(demon, user)

/datum/action/cooldown/cyberspace_deck_entry
	name = "Enter/Exit Net"
	desc = "Project into or collapse out of the local cyberspace layer through this cyberdeck."
	background_icon_state = "bg_spell"
	button_icon = 'icons/obj/devices/circuitry_n_data.dmi'
	button_icon_state = "datadisk1"
	overlay_icon_state = "bg_spell_border"
	click_to_activate = FALSE
	unset_after_click = FALSE
	check_flags = AB_CHECK_CONSCIOUS
	var/obj/item/clothing/gloves/cyberdeck/deck

/datum/action/cooldown/cyberspace_deck_entry/New(obj/item/clothing/gloves/cyberdeck/new_deck)
	. = ..(new_deck)
	deck = new_deck

/datum/action/cooldown/cyberspace_deck_entry/Destroy()
	deck = null
	return ..()

/datum/action/cooldown/cyberspace_deck_entry/IsAvailable(feedback = FALSE)
	. = ..()
	if(!.)
		return FALSE
	var/mob/living/living_owner = owner
	if(!istype(living_owner) || QDELETED(deck) || !(deck in living_owner.contents))
		if(feedback && owner)
			owner.balloon_alert(owner, "no cyberdeck")
		return FALSE
	return TRUE

/datum/action/cooldown/cyberspace_deck_entry/Activate(atom/target)
	var/mob/living/user = owner
	if(!istype(user) || QDELETED(deck))
		return FALSE
	return deck.toggle_cyberspace_access(user)

/obj/item/clothing/gloves/cyberdeck
	name = "cyberdeck gloves"
	desc = "A glove-mounted cyberdeck that stores and runs compiled demons without a neural interface."
	icon_state = "black"
	var/memory_capacity = CYBER_DECK_DEFAULT_MEMORY
	var/list/demons = list()
	var/obj/item/cyberdemon_disk/inserted_disk
	var/list/demon_actions = list()
	var/datum/cyberspace_demon/selected_demon
	var/datum/cyberspace_demon/preparing_demon
	var/datum/cyberspace_demon/ready_demon
	var/prepared_power = 0
	var/prepared_physical_world = FALSE
	var/datum/weakref/prepared_session
	var/datum/weakref/prepared_by
	var/list/prepared_bonuses
	var/prepared_ready_time = 0
	var/prepare_token = 0
	var/datum/weakref/middleclick_owner_ref
	var/datum/action/cooldown/cyberspace_deck_entry/cyberspace_entry_action

/obj/item/clothing/gloves/cyberdeck/Destroy(force)
	clear_demon_actions()
	unregister_middleclick_owner()
	QDEL_LIST(demons)
	QDEL_NULL(inserted_disk)
	return ..()

/obj/item/clothing/gloves/cyberdeck/equipped(mob/living/user, slot)
	. = ..()
	if(istype(user))
		register_middleclick_owner(user)
		sync_demon_actions(user)

/obj/item/clothing/gloves/cyberdeck/dropped(mob/living/user)
	. = ..()
	unregister_middleclick_owner(user)
	clear_demon_actions(user)

/obj/item/clothing/gloves/cyberdeck/proc/register_middleclick_owner(mob/living/user)
	if(!istype(user))
		return
	unregister_middleclick_owner()
	middleclick_owner_ref = WEAKREF(user)
	RegisterSignal(user, COMSIG_MOB_MIDDLECLICKON, PROC_REF(on_owner_middleclick))
	RegisterSignal(user, COMSIG_MOB_MIDDLEMOUSEDOWNON, PROC_REF(on_owner_middle_mouse_down))
	RegisterSignal(user, COMSIG_MOB_MIDDLEMOUSEUPON, PROC_REF(on_owner_middle_mouse_up))

/obj/item/clothing/gloves/cyberdeck/proc/unregister_middleclick_owner(mob/living/user)
	var/mob/living/old_owner = user || middleclick_owner_ref?.resolve()
	if(old_owner)
		UnregisterSignal(old_owner, list(COMSIG_MOB_MIDDLECLICKON, COMSIG_MOB_MIDDLEMOUSEDOWNON, COMSIG_MOB_MIDDLEMOUSEUPON))
	middleclick_owner_ref = null
	selected_demon = null
	clear_prepared_demon()

/obj/item/clothing/gloves/cyberdeck/proc/on_owner_middleclick(mob/living/user, atom/target, params)
	SIGNAL_HANDLER
	if(!istype(user) || !(src in user.contents))
		return
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, ALT_CLICK))
		return
	if(!selected_demon && !ready_demon && !preparing_demon)
		return
	return COMSIG_MOB_CANCEL_CLICKON

/obj/item/clothing/gloves/cyberdeck/proc/on_owner_middle_mouse_down(mob/living/user, atom/target, params)
	SIGNAL_HANDLER
	if(!istype(user) || !(src in user.contents) || !selected_demon || ready_demon || preparing_demon)
		return
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, ALT_CLICK))
		return
	prepare_selected_demon(user, selected_demon)
	return COMSIG_MOB_CANCEL_CLICKON

/obj/item/clothing/gloves/cyberdeck/proc/on_owner_middle_mouse_up(mob/living/user, atom/target, params)
	SIGNAL_HANDLER
	if(!istype(user) || !(src in user.contents))
		return
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, ALT_CLICK))
		return
	if(ready_demon)
		INVOKE_ASYNC(src, PROC_REF(release_ready_demon), user, target)
		return COMSIG_MOB_CANCEL_CLICKON
	if(preparing_demon)
		to_chat(user, span_warning("[preparing_demon.demon_name] preparation is released before completion."))
		clear_prepared_demon()
		return COMSIG_MOB_CANCEL_CLICKON

/obj/item/clothing/gloves/cyberdeck/proc/select_demon(datum/cyberspace_demon/demon, mob/living/user)
	if(!istype(user) || !(src in user.contents) || !demon || !(demon in demons) || !can_run_demons(user))
		return FALSE
	if(ishuman(user))
		var/mob/living/carbon/human/operator = user
		operator.set_cp13_sleight_mode(NONE)
		var/atom/movable/screen/cp13_jump/jump = operator.hud_used?.screen_objects[HUD_MOB_CP13_JUMP]
		jump?.set_armed(FALSE)
	// Every equipped deck listens to the same middle mouse events.
	for(var/obj/item/clothing/gloves/cyberdeck/other in user.contents)
		if(other == src && selected_demon == demon)
			continue
		other.selected_demon = null
		other.clear_prepared_demon()
	selected_demon = demon
	to_chat(user, span_notice("Выбран демон «[html_encode(demon.demon_name)]». Удерживайте СКМ для подготовки и отпустите её на цели."))
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/release_or_prepare_demon(mob/living/user, atom/target, datum/cyberspace_demon/demon)
	if(ready_demon)
		return release_ready_demon(user, target)
	if(preparing_demon)
		to_chat(user, span_warning("[preparing_demon.demon_name] is still preparing."))
		return TRUE
	return prepare_selected_demon(user, demon || selected_demon)

/obj/item/clothing/gloves/cyberdeck/proc/prepare_selected_demon(mob/living/user, datum/cyberspace_demon/demon)
	if(!istype(user) || !demon || !(demon in demons))
		return FALSE
	if(!can_run_demons(user))
		return FALSE
	if(world.time < demon.next_use)
		to_chat(user, span_warning("[demon.demon_name] is cooling down for [DisplayTimeText(demon.next_use - world.time)]."))
		return TRUE
	var/datum/cyberspace_demon/profile = demon.profile_for(!user.is_projected_into_cyberspace())
	if(!profile)
		to_chat(user, span_warning("Этот демон предназначен только для [demon.deployment_mode == "network" ? "Сети" : "физического мира"]."))
		return FALSE
	preparing_demon = demon
	ready_demon = null
	prepare_token++
	var/current_token = prepare_token
	prepared_physical_world = !user.is_projected_into_cyberspace()
	prepared_session = prepared_physical_world ? null : WEAKREF(user.cyberspace_session)
	prepared_by = WEAKREF(user)
	prepared_bonuses = user.cyberdemon_pending_bonuses()
	prepared_power = profile.get_effective_power(user, prepared_physical_world)
	prepared_ready_time = 0
	var/prepare_time = profile.get_effective_cast_time(user)
	to_chat(user, span_notice("You start preparing [demon.demon_name]."))
	INVOKE_ASYNC(src, PROC_REF(finish_demon_preparation), WEAKREF(user), WEAKREF(demon), current_token, prepare_time)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/finish_demon_preparation(datum/weakref/user_ref, datum/weakref/demon_ref, current_token, prepare_time)
	var/mob/living/user = user_ref?.resolve()
	var/datum/cyberspace_demon/demon = demon_ref?.resolve()
	if(prepare_time > 0 && (!user || !do_after(user, prepare_time, target = src, timed_action_flags = IGNORE_USER_LOC_CHANGE|IGNORE_HELD_ITEM, hidden = TRUE)))
		if(prepare_token == current_token)
			clear_prepared_demon()
		if(user && demon)
			to_chat(user, span_warning("[demon.demon_name] preparation collapses."))
		return TRUE
	if(prepare_token != current_token || preparing_demon != demon)
		return TRUE
	if(!demon || !demon.same_deployment_world(user, prepared_physical_world, prepared_session))
		clear_prepared_demon()
		return FALSE
	preparing_demon = null
	ready_demon = demon
	prepared_ready_time = world.time
	to_chat(user, span_notice("Демон «[html_encode(demon.demon_name)]» готов. Отпустите СКМ на цели."))
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/release_ready_demon(mob/living/user, atom/target)
	if(!istype(user) || !target || !ready_demon || prepared_by?.resolve() != user)
		clear_prepared_demon()
		return FALSE
	var/datum/cyberspace_demon/demon = ready_demon
	var/current_power = prepared_power
	var/physical_world = prepared_physical_world
	if(!demon.same_deployment_world(user, physical_world, prepared_session))
		clear_prepared_demon()
		return FALSE
	var/list/overcharge = get_prepared_demon_overcharge(user)
	var/power_bonus = overcharge["power"]
	var/activation_bonus = overcharge["activation"]
	if(power_bonus > 0)
		current_power = sign(current_power) * round(abs(current_power) * (1 + (power_bonus / 100)))
	var/activation_delay_multiplier = max(0, 1 - (activation_bonus / 100))
	if(power_bonus > 0 || activation_bonus > 0)
		to_chat(user, span_notice("[demon.demon_name] releases overcharged: power +[round(power_bonus, 0.1)]%, activation delay -[round(activation_bonus, 0.1)]%."))
	var/list/bonuses = prepared_bonuses
	clear_prepared_demon()
	return demon.release_prepared(user, target, src, current_power, physical_world, activation_delay_multiplier, bonuses)

/obj/item/clothing/gloves/cyberdeck/proc/get_prepared_demon_overcharge(mob/living/user)
	var/list/overcharge = list(
		"power" = 0,
		"activation" = 0,
	)
	if(!istype(user) || !prepared_ready_time || world.time <= prepared_ready_time)
		return overcharge
	var/held_seconds = FLOOR((world.time - prepared_ready_time) / (1 SECONDS), 1)
	if(held_seconds <= 0)
		return overcharge
	var/power_cap = user.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 4, "value_1") || 0
	var/power_step = user.mind?.get_character_perk_effectiveness(SKILL_ENHANCED_CODE, 4, "value_2") || 0
	if(power_cap > 0 && power_step > 0)
		overcharge["power"] = min(power_cap, held_seconds * power_step)
	var/activation_cap = user.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 4, "value_1") || 0
	var/activation_step = user.mind?.get_character_perk_effectiveness(SKILL_FAST_CODE, 4, "value_2") || 0
	if(activation_cap > 0 && activation_step > 0)
		overcharge["activation"] = min(activation_cap, held_seconds * activation_step)
	return overcharge

/obj/item/clothing/gloves/cyberdeck/proc/clear_prepared_demon()
	preparing_demon = null
	ready_demon = null
	prepared_power = 0
	prepared_physical_world = FALSE
	prepared_session = null
	prepared_by = null
	prepared_bonuses = null
	prepared_ready_time = 0
	prepare_token++

/obj/item/clothing/gloves/cyberdeck/proc/clear_demon_actions(mob/living/user)
	var/mob/action_owner = user
	if(cyberspace_entry_action)
		if(!action_owner)
			action_owner = cyberspace_entry_action.owner
		QDEL_NULL(cyberspace_entry_action)
	for(var/datum/action/action in demon_actions)
		if(!action_owner)
			action_owner = action.owner
		qdel(action)
	demon_actions = list()
	action_owner?.update_action_buttons(TRUE)

/obj/item/clothing/gloves/cyberdeck/proc/sync_demon_actions(mob/living/user)
	clear_demon_actions(user)
	if(!istype(user) || !(src in user.contents))
		return
	cyberspace_entry_action = new(src)
	cyberspace_entry_action.Grant(user)
	for(var/datum/cyberspace_demon/demon as anything in demons)
		if(QDELETED(demon))
			continue
		var/datum/action/cooldown/cyberdemon/demon_action = new(demon, src)
		demon_actions += demon_action
		demon_action.Grant(user)
	user.update_action_buttons(TRUE)

/obj/item/clothing/gloves/cyberdeck/proc/toggle_cyberspace_access(mob/living/user)
	if(!istype(user))
		return FALSE
	if(user.cyberspace_session)
		return user.stop_cyberspace_session()
	return user.start_cyberspace_session(CYBERSPACE_MODE_AVATAR, src)

/obj/item/clothing/gloves/cyberdeck/proc/get_used_memory()
	var/used_memory = 0
	for(var/datum/cyberspace_demon/demon as anything in demons)
		used_memory += demon.memory_cost
	return used_memory

/obj/item/clothing/gloves/cyberdeck/proc/get_free_memory()
	return max(0, get_memory_capacity() - get_used_memory())

/obj/item/clothing/gloves/cyberdeck/proc/get_memory_capacity()
	if(cy_benn()?.has_edict("benn_cloud"))
		return memory_capacity + (istype(src, /obj/item/clothing/gloves/cyberdeck/implant_proxy) ? 1 : 2)
	return memory_capacity

/obj/item/clothing/gloves/cyberdeck/proc/can_store_demon(datum/cyberspace_demon/demon, mob/user)
	if(!demon)
		return FALSE
	if(!demon.prebuilt && demon.memory_cost > CYBER_DEMON_MAX_COMPILED_MEMORY)
		to_chat(user, span_warning("Компоновка превышает лимит памяти одной программы."))
		return FALSE
	if(demon.memory_cost > get_memory_capacity())
		to_chat(user, span_warning("[demon.demon_name] is too large for [src]."))
		return FALSE
	if(demon.memory_cost > get_free_memory())
		to_chat(user, span_warning("[src] has only [get_free_memory()] free memory."))
		return FALSE
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/store_demon(datum/cyberspace_demon/demon, mob/user)
	if(!can_store_demon(demon, user))
		return FALSE
	demons += demon
	var/mob/living/living_user = user
	if(istype(living_user))
		sync_demon_actions(living_user)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/forget_demon(datum/cyberspace_demon/demon)
	if(selected_demon == demon)
		selected_demon = null
	if(preparing_demon == demon || ready_demon == demon)
		clear_prepared_demon()

/obj/item/clothing/gloves/cyberdeck/proc/can_run_demons(mob/user)
	if(get_used_memory() > get_memory_capacity())
		to_chat(user, span_warning("Память кибердека переполнена. Выгрузите лишние программы."))
		return FALSE
	var/mob/living/living_user = user
	if(istype(living_user) && (living_user.cyberdemon_demons_blocked() || living_user.engram_link?.echo || living_user.cyberspace_session?.avatar?.cyberdemon_stunned_until > world.time))
		to_chat(user, span_warning("Your demon runtime is blocked by hostile code."))
		return FALSE
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/choose_demon(mob/user)
	if(!length(demons))
		to_chat(user, span_warning("[src] has no compiled demons."))
		return null
	var/list/options = list()
	for(var/datum/cyberspace_demon/demon as anything in demons)
		options["[demon.demon_name] ([demon.memory_cost])"] = demon
	var/choice = tgui_input_list(user, "Choose a compiled demon.", name, options)
	if(!choice)
		return null
	return options[choice]

/obj/item/clothing/gloves/cyberdeck/proc/delete_demon(mob/user)
	var/datum/cyberspace_demon/demon = choose_demon(user)
	if(!demon)
		return FALSE
	demons -= demon
	forget_demon(demon)
	to_chat(user, span_notice("You delete [demon.demon_name] from [src]."))
	qdel(demon)
	var/mob/living/living_user = user
	if(istype(living_user))
		sync_demon_actions(living_user)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/find_held_demon_disk(mob/user)
	if(inserted_disk)
		return inserted_disk
	var/obj/item/cyberdemon_disk/disk = locate(/obj/item/cyberdemon_disk) in user.held_items
	if(!disk)
		disk = locate(/obj/item/cyberdemon_disk) in user.contents
	return disk

/obj/item/clothing/gloves/cyberdeck/Exited(atom/movable/gone, direction)
	if(gone == inserted_disk)
		inserted_disk = null
	return ..()

/obj/item/clothing/gloves/cyberdeck/proc/insert_demon_disk(obj/item/cyberdemon_disk/disk, mob/user)
	if(!disk || inserted_disk == disk || !user?.transferItemToLoc(disk, src))
		return FALSE
	if(inserted_disk)
		eject_demon_disk(user)
	inserted_disk = disk
	to_chat(user, span_notice("Щепка подключена к деке."))
	var/mob/living/operator = user
	if(istype(operator) && operator.mind)
		operator.mind.cyberpunk_memory_disk_ref = WEAKREF(disk)
		disk.load_memory_archive(operator)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/eject_demon_disk(mob/user)
	if(!inserted_disk)
		to_chat(user, span_warning("[src] has no demon disk inserted."))
		return FALSE
	var/obj/item/cyberdemon_disk/disk = inserted_disk
	inserted_disk = null
	disk.forceMove(drop_location())
	if(user)
		user.put_in_hands(disk)
		to_chat(user, span_notice("Щепка извлечена из деки."))
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/copy_demon_to_disk(mob/user)
	var/obj/item/cyberdemon_disk/disk = find_held_demon_disk(user)
	if(!disk)
		to_chat(user, span_warning("You need a demon disk."))
		return FALSE
	var/datum/cyberspace_demon/demon = choose_demon(user)
	if(!demon)
		return FALSE
	if(demon.prebuilt)
		to_chat(user, span_warning("Prebuilt demons cannot be copied from [src]."))
		return FALSE
	if(!disk.store_demon(demon.copy(), user))
		return FALSE
	to_chat(user, span_notice("You copy [demon.demon_name] to [disk]."))
	return TRUE

/obj/item/clothing/gloves/cyberdeck/proc/load_demon_from_disk(mob/user)
	var/obj/item/cyberdemon_disk/disk = find_held_demon_disk(user)
	if(!disk)
		to_chat(user, span_warning("You need a demon disk."))
		return FALSE
	var/datum/cyberspace_demon/demon = disk.choose_demon(user)
	if(!demon)
		return FALSE
	if(!store_demon(demon.copy(), user))
		return FALSE
	to_chat(user, span_notice("You load [demon.demon_name] from [disk] to [src]."))
	return TRUE

/obj/item/clothing/gloves/cyberdeck/ui_state(mob/user)
	return GLOB.inventory_state

/obj/item/clothing/gloves/cyberdeck/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberDemonCompiler", name)
		ui.open()

/obj/item/clothing/gloves/cyberdeck/ui_static_data(mob/user)
	return cyberdemon_compiler_static_data()

/obj/item/clothing/gloves/cyberdeck/ui_data(mob/user)
	return cyberdemon_storage_ui_data(src, find_accessible_cyberdemon_disk(user, src), null, user)

/obj/item/clothing/gloves/cyberdeck/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action == "change_ui_state")
		return .
	return handle_cyberdemon_storage_action(action, params, ui.user, src, find_accessible_cyberdemon_disk(ui.user, src))

/obj/item/clothing/gloves/cyberdeck/attack_self(mob/living/user, modifiers)
	if(!istype(user))
		return ..()
	ui_interact(user)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/attackby(obj/item/attacking_item, mob/user, list/modifiers, list/attack_modifiers)
	if(istype(attacking_item, /obj/item/cyberdemon_disk))
		return insert_demon_disk(attacking_item, user)
	return ..()

/obj/item/clothing/gloves/cyberdeck/click_alt(mob/user)
	if(eject_demon_disk(user))
		return CLICK_ACTION_SUCCESS
	return ..()

/obj/item/clothing/gloves/cyberdeck/afterattack(atom/target, mob/living/user, proximity_flag, click_parameters)
	. = ..()
	if(!istype(user) || !target || target == src)
		return
	var/datum/cyberspace_demon/demon = choose_demon(user)
	if(!demon)
		return
	demon.apply(user, target, src)

/obj/item/clothing/gloves/cyberdeck/cheap
	name = "sulfur cyberdeck gloves"
	desc = "A stripped glove-mounted cyberdeck with minimal demon memory. It works from the hands, without a neural interface."
	memory_capacity = CYBER_DECK_MIN_MEMORY

/obj/item/clothing/gloves/cyberdeck/advanced
	name = "advanced cyberdeck gloves"
	desc = "A high-grade glove-mounted cyberdeck with expanded demon memory. It works from the hands, without a neural interface."
	memory_capacity = CYBER_DECK_MAX_MEMORY

/obj/item/clothing/gloves/cyberdeck/implant_proxy
	name = "Встроенная дека"
	desc = "Кибердека сетевой ОС."
	item_flags = ABSTRACT
	invisibility = INVISIBILITY_ABSTRACT
	memory_capacity = CYBER_DECK_DEFAULT_MEMORY

/obj/item/clothing/gloves/cyberdeck/implant_proxy/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/runner = user
	if(!istype(runner) || runner.get_cyberpunk_memory_deck() != src || runner.cyberdemon_implants_blocked())
		return UI_CLOSE
	return ..()

/obj/item/clothing/gloves/cyberdeck/implant_proxy/equipped(mob/living/user, slot)
	. = ..()
	return

/obj/item/clothing/gloves/cyberdeck/implant_proxy/dropped(mob/living/user)
	. = ..()
	return

/obj/item/clothing/gloves/cyberdeck/proc/pay_cp13_deployment_energy(mob/living/caster)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/implant_proxy/can_run_demons(mob/user)
	var/mob/living/runner = user
	if(!istype(runner) || runner.get_cyberpunk_memory_deck() != src || runner.cyberdemon_implants_blocked())
		if(istype(runner))
			to_chat(runner, span_warning("Встроенная дека не отвечает."))
		return FALSE
	var/obj/item/organ/deck_os = runner.get_organ_slot(ORGAN_SLOT_NETWORK_OS)
	if(deck_os.cp13_signal_mode == "block")
		to_chat(user, span_warning("Запуск демонов на встроенной деке заблокирован. Перезапусти ЛЁД."))
		return FALSE
	return ..()

/obj/item/clothing/gloves/cyberdeck/implant_proxy/pay_cp13_deployment_energy(mob/living/caster)
	var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/deck_os = caster.get_organ_slot(ORGAN_SLOT_NETWORK_OS)
	if(!istype(deck_os) || deck_os.internal_deck != src || !deck_os.is_implant_functional() || caster.cyberdemon_implants_blocked())
		return FALSE
	var/energy_cost = deck_os.get_cp13_energy_cost()
	if(get_used_memory() > memory_capacity)
		var/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/disk = caster.get_organ_slot(ORGAN_SLOT_OS_MEMORY)
		if(!istype(disk) || !disk.is_implant_functional() || get_used_memory() > get_memory_capacity())
			caster.balloon_alert(caster, "не хватает памяти деки")
			return FALSE
		energy_cost += disk.get_cp13_energy_cost(0.5)
	if(caster.energy_pool < energy_cost)
		caster.balloon_alert(caster, "не хватает энергии")
		return FALSE
	caster.adjust_energy_pool(-energy_cost)
	return TRUE

/obj/item/clothing/gloves/cyberdeck/implant_proxy/get_memory_capacity()
	. = ..()
	var/mob/living/wearer = loc
	if(!istype(wearer))
		return
	var/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/disk = wearer.get_organ_by_type(/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk)
	if(disk?.is_implant_functional())
		. += disk.extra_memory

/datum/cyberpunk_data_payload
	/// Generic payload type. Demons use CYBERPUNK_DATA_PAYLOAD_DEMON now; genetics will reuse this datum later.
	var/payload_type = "generic"
	var/payload_id
	var/payload_name = "data payload"
	var/list/payload_data = list()
	var/integrity = 100
	var/encrypted = FALSE
	var/datum/contained_datum

/datum/cyberpunk_data_payload/Destroy(force)
	QDEL_NULL(contained_datum)
	payload_data = null
	return ..()

/datum/cyberpunk_data_payload/proc/copy()
	var/datum/cyberpunk_data_payload/new_payload = new type
	new_payload.payload_type = payload_type
	new_payload.payload_id = payload_id
	new_payload.payload_name = payload_name
	new_payload.payload_data = payload_data?.Copy() || list()
	new_payload.integrity = integrity
	new_payload.encrypted = encrypted
	if(contained_datum)
		var/datum/cyberspace_demon/demon = contained_datum
		if(istype(demon))
			new_payload.contained_datum = demon.copy()
	return new_payload

/datum/cyberpunk_data_payload/demon
	payload_type = CYBERPUNK_DATA_PAYLOAD_DEMON

/datum/cyberpunk_data_payload/demon/New(datum/cyberspace_demon/demon)
	. = ..()
	if(!demon)
		return
	contained_datum = demon
	payload_id = replacetext("[demon.type]", "/", "_")
	payload_name = demon.demon_name
	payload_data = list(
		"description" = demon.description,
		"manufacturer" = demon.manufacturer,
		"memory_cost" = demon.memory_cost,
		"effect" = demon.effect,
		"mode" = demon.deployment_mode,
		"effect_power" = demon.effect_power,
		"prebuilt" = demon.prebuilt,
	)

/datum/cyberpunk_data_payload/cryptokey
	payload_type = CYBERPUNK_DATA_PAYLOAD_CRYPTOKEY

/datum/cyberpunk_data_payload/cryptokey/New(datum/cyberpunk_crypto_key/cryptokey)
	. = ..()
	if(!cryptokey)
		return
	payload_id = cryptokey.code
	payload_name = cryptokey.name
	payload_data = list(
		"key" = cryptokey.code,
		"name" = cryptokey.name,
		"owner" = cryptokey.owner,
	)
	var/datum/cyberspace_cryptokey/network_key = cryptokey
	if(istype(network_key))
		payload_data["manufacturer"] = network_key.manufacturer
		payload_data["object_type"] = network_key.object_type
		payload_data["area_type"] = network_key.area_type
		payload_data["rights"] = network_key.rights?.Copy()

/// NtOS files and neural payloads use distinct storage on the same removable medium.
/obj/item/cyberdemon_disk
	parent_type = /obj/item/disk/computer/advanced
	name = "щепка"
	desc = "Носитель для программ, демонов и записей нейроинтерфейса."
	sticker_icon_state = null
	lefthand_file = /obj/item::lefthand_file
	righthand_file = /obj/item::righthand_file
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "skillchip"
	inhand_icon_state = "electronic"
	w_class = WEIGHT_CLASS_SMALL
	var/memory_capacity = CYBER_DEMON_DISK_MEMORY
	var/list/datum/cyberpunk_data_payload/data_payloads = list()
	/// Runtime index for old demon UI/deck code. The authoritative storage is data_payloads.
	var/list/demons = list()
	var/stored_net_data = 0
	var/list/stored_cryptokeys = list()

/obj/item/cyberdemon_disk/setup_reskins()
	return

/obj/item/cyberdemon_disk/proc/port_label()
	var/obj/item/organ/cyberimp/brain/neural_interface/port = loc
	if(!istype(port))
		return name
	var/list/shards = port.get_memory_shards()
	var/index = shards.Find(src)
	var/datum/cyberspace_demon/first = length(demons) ? demons[1] : null
	return "[name] №[index][first ? " · [first.demon_name]" : ""]"

/obj/item/cyberdemon_disk/Destroy(force)
	QDEL_LIST(data_payloads)
	demons = null
	stored_cryptokeys = null
	return ..()

/obj/item/cyberdemon_disk/proc/add_data_payload(datum/cyberpunk_data_payload/payload)
	if(!payload)
		return FALSE
	if(!data_payloads)
		data_payloads = list()
	data_payloads += payload
	var/datum/cyberpunk_data_payload/demon/demon_payload = payload
	if(istype(demon_payload))
		var/datum/cyberspace_demon/demon = demon_payload.contained_datum
		if(istype(demon))
			if(!demons)
				demons = list()
			demons += demon
	return TRUE

/obj/item/cyberdemon_disk/proc/get_data_payloads(payload_type)
	var/list/found_payloads = list()
	for(var/datum/cyberpunk_data_payload/payload as anything in data_payloads)
		if(payload.payload_type == payload_type)
			found_payloads += payload
	return found_payloads

/obj/item/cyberdemon_disk/proc/rebuild_demon_index()
	if(!demons)
		demons = list()
	demons.Cut()
	for(var/datum/cyberpunk_data_payload/demon/payload as anything in get_data_payloads(CYBERPUNK_DATA_PAYLOAD_DEMON))
		var/datum/cyberspace_demon/demon = payload.contained_datum
		if(istype(demon))
			demons += demon

/obj/item/cyberdemon_disk/proc/get_used_memory()
	rebuild_demon_index()
	var/used_memory = 0
	for(var/datum/cyberspace_demon/demon as anything in demons)
		used_memory += demon.memory_cost
	return used_memory

/obj/item/cyberdemon_disk/proc/get_free_memory()
	return max(0, memory_capacity - get_used_memory())

/obj/item/cyberdemon_disk/proc/can_store_demon(datum/cyberspace_demon/demon, mob/user)
	if(!demon)
		return FALSE
	if(get_used_memory() + demon.memory_cost > memory_capacity)
		to_chat(user, span_warning("На щепке не хватает памяти."))
		return FALSE
	return TRUE

/obj/item/cyberdemon_disk/proc/store_demon(datum/cyberspace_demon/demon, mob/user)
	if(!can_store_demon(demon, user))
		return FALSE
	return add_data_payload(new /datum/cyberpunk_data_payload/demon(demon))

/obj/item/cyberdemon_disk/proc/get_stored_cryptokey_count()
	return length(stored_cryptokeys)

/obj/item/cyberdemon_disk/proc/cryptokey_from_memory(memory_entry)
	if(istype(memory_entry, /datum/cyberpunk_crypto_key))
		return memory_entry
	if(!islist(memory_entry))
		return null
	var/key = memory_entry["key"]
	if(!key)
		return null
	var/datum/cyberspace_cryptokey/cryptokey = new()
	cryptokey.key = key
	cryptokey.code = key
	cryptokey.object_type = memory_entry["object_type"]
	cryptokey.area_type = memory_entry["area_type"]
	cryptokey.manufacturer = memory_entry["manufacturer"] || "independent"
	var/list/rights = memory_entry["rights"]
	cryptokey.rights = islist(rights) ? rights.Copy() : list("view", "use", "control", "settings")
	return cryptokey

/obj/item/cyberdemon_disk/proc/download_net_data(mob/living/user, amount)
	if(!user?.mind)
		return FALSE
	amount = min(max(0, round(amount)), user.mind.cyber_net_data)
	if(amount <= 0)
		to_chat(user, span_warning("No net-data is available to write."))
		return FALSE
	user.mind.cyber_net_data -= amount
	stored_net_data += amount
	to_chat(user, span_notice("You write [amount] net-data to [src]. Disk net-data: [stored_net_data]."))
	return TRUE

/obj/item/cyberdemon_disk/proc/upload_net_data(mob/living/user)
	if(!user?.mind)
		return FALSE
	if(stored_net_data <= 0)
		to_chat(user, span_warning("[src] has no stored net-data."))
		return FALSE
	var/amount = stored_net_data
	stored_net_data = 0
	user.mind.add_cyber_net_data(amount)
	to_chat(user, span_notice("You load [amount] net-data from [src]. Total net-data: [user.mind.cyber_net_data]."))
	return TRUE

/obj/item/cyberdemon_disk/proc/is_connected_to_memory(mob/living/user)
	if(!user?.can_use_cyberpunk_crypto_memory() || QDELETED(src))
		return FALSE
	if(istype(loc, /obj/item/organ/cyberimp/brain/neural_interface))
		return user.get_neural_interface() == loc && user.has_neural_implant()
	var/obj/item/clothing/gloves/cyberdeck/deck = loc
	if(istype(deck))
		return deck.loc == user && deck.inserted_disk == src
	var/obj/item/modular_computer/host = loc
	return istype(host) && host.enabled && host.inserted_disk == src && istype(host.active_program, /datum/computer_file/program/demon_compiler) && user.Adjacent(host.physical)

/obj/item/cyberdemon_disk/proc/store_memory_archive_entry(id, list/entry, mob/living/user)
	var/kind = entry["kind"]
	var/value = entry["value"]
	if(kind == "cryptokey")
		return store_cryptokey(value)
	if(kind == "demon")
		var/datum/cyberspace_demon/demon = value
		if(!istype(demon))
			return FALSE
		for(var/datum/cyberpunk_data_payload/payload as anything in get_data_payloads(CYBERPUNK_DATA_PAYLOAD_DEMON))
			if(payload.payload_id == id)
				return FALSE
		var/datum/cyberspace_demon/copy = demon.copy()
		if(!can_store_demon(copy, user))
			qdel(copy)
			return FALSE
		var/datum/cyberpunk_data_payload/demon/payload = new(copy)
		payload.payload_id = id
		return add_data_payload(payload)

	for(var/datum/cyberpunk_data_payload/existing as anything in get_data_payloads("memory_archive"))
		if(existing.payload_id == id)
			return FALSE
	var/datum/cyberpunk_data_payload/record = new
	record.payload_type = "memory_archive"
	record.payload_id = id
	record.payload_name = entry["label"]
	if(islist(value))
		var/list/record_data = value
		value = record_data.Copy()
	record.payload_data = list("kind" = kind, "value" = value)
	return add_data_payload(record)

/obj/item/cyberdemon_disk/proc/load_memory_archive(mob/living/user)
	if(!is_connected_to_memory(user))
		return FALSE
	if(get_stored_cryptokey_count())
		upload_cryptokeys(user)
	var/copied = 0
	for(var/datum/cyberpunk_data_payload/record as anything in get_data_payloads("memory_archive"))
		if(user.import_cyberpunk_memory_record(record.payload_id, record.payload_data))
			copied++
	if(copied)
		to_chat(user, span_notice("В память загружено записей: [copied]."))
	var/obj/item/clothing/gloves/cyberdeck/deck = user.get_cyberpunk_memory_deck()
	if(deck)
		var/list/installed_ids = list()
		for(var/datum/cyberspace_demon/installed as anything in deck.demons)
			installed_ids += installed.get_memory_archive_id()
		for(var/datum/cyberpunk_data_payload/demon/payload as anything in get_data_payloads(CYBERPUNK_DATA_PAYLOAD_DEMON))
			if(findtext(payload.payload_id, "demon:") != 1 || (payload.payload_id in installed_ids))
				continue
			var/datum/cyberspace_demon/demon = payload.contained_datum
			if(!istype(demon))
				continue
			var/datum/cyberspace_demon/copy = demon.copy()
			copy.memory_archive_id = payload.payload_id
			if(deck.store_demon(copy, user))
				installed_ids += payload.payload_id
			else
				qdel(copy)
	return TRUE

/obj/item/cyberdemon_disk/store_cyberpunk_crypto_key(datum/cyberpunk_crypto_key/key_datum)
	return store_cryptokey(key_datum)

/obj/item/cyberdemon_disk/proc/store_cryptokey(datum/cyberpunk_crypto_key/cryptokey)
	if(!cryptokey?.code || stored_cryptokeys?[cryptokey.code])
		return FALSE
	if(!add_data_payload(new /datum/cyberpunk_data_payload/cryptokey(cryptokey)))
		return FALSE
	LAZYSET(stored_cryptokeys, cryptokey.code, cryptokey)
	return TRUE

/obj/item/cyberdemon_disk/proc/download_cryptokeys(mob/living/user)
	if(!user)
		return FALSE
	if(!user.can_use_cyberpunk_crypto_memory())
		to_chat(user, span_warning("Для записи ключей нужен доступ к памяти."))
		return FALSE
	var/list/known_keys = user.get_cyberpunk_crypto_memory()
	if(!length(known_keys) && !length(user.memory_holder))
		to_chat(user, span_warning("В памяти нет криптоключей."))
		return FALSE
	var/copied = 0
	for(var/datum/cyberpunk_crypto_key/cryptokey in known_keys)
		if(store_cryptokey(cryptokey))
			copied++
	for(var/memory_title in user.memory_holder)
		if(findtext(memory_title, "cryptokey:") && store_cryptokey(cryptokey_from_memory(user.memory_holder[memory_title])))
			copied++
	to_chat(user, span_notice("Записано криптоключей: [copied]."))
	return TRUE

/obj/item/cyberdemon_disk/proc/upload_cryptokeys(mob/living/user)
	if(!user)
		return FALSE
	if(!user.can_use_cyberpunk_crypto_memory())
		to_chat(user, span_warning("Для загрузки ключей нужен доступ к памяти."))
		return FALSE
	if(!length(stored_cryptokeys))
		to_chat(user, span_warning("На диске нет криптоключей."))
		return FALSE
	var/loaded = 0
	for(var/code in stored_cryptokeys)
		var/datum/cyberpunk_crypto_key/cryptokey = stored_cryptokeys[code]
		if(user.mind.knows_cyberpunk_crypto_key(cryptokey))
			continue
		if(user.mind.remember_cyberpunk_crypto_key(cryptokey))
			loaded++
	to_chat(user, span_notice("Загружено криптоключей: [loaded]."))
	return TRUE

/obj/item/cyberdemon_disk/prebuilt
	name = "прошитая щепка"
	desc = "A library disk with locked prebuilt demons. The demons can be loaded or copied into a custom design, but not deleted."
	var/list/prebuilt_demon_types = list(
		/datum/cyberspace_demon/wall,
		/datum/cyberspace_demon/blink,
		/datum/cyberspace_demon/vanish,
	)

/obj/item/cyberdemon_disk/prebuilt/Initialize(mapload)
	. = ..()
	for(var/demon_type in prebuilt_demon_types)
		store_demon(new demon_type)

/obj/item/cyberdemon_disk/primary
	name = "щепка с базовыми демонами"
	desc = "A general-purpose CP13 data disk carrying the primary demon payloads. Later the same storage format can carry genetic data."
	var/list/primary_demon_types = list(
		/datum/cyberspace_demon/wall,
		/datum/cyberspace_demon/blink,
		/datum/cyberspace_demon/vanish,
	)

/obj/item/cyberdemon_disk/primary/Initialize(mapload)
	. = ..()
	for(var/demon_type in primary_demon_types)
		store_demon(new demon_type)

/obj/item/cyberdemon_disk/prebuilt/soul
	name = "щепка демонов души"
	prebuilt_demon_types = list(
		/datum/cyberspace_demon/soulcatcher,
		/datum/cyberspace_demon/soulconduit,
		/datum/cyberspace_demon/wall,
		/datum/cyberspace_demon/blink,
	)

/obj/item/cyberdemon_disk/prebuilt/debug_all
	name = "отладочная щепка"
	desc = "A temporary debug disk with every currently defined prebuilt demon."
	memory_capacity = 24

/obj/item/cyberdemon_disk/prebuilt/debug_all/Initialize(mapload)
	. = ..()
	QDEL_LIST(data_payloads)
	demons.Cut()
	var/list/catalog = get_cyberdemon_catalog()
	for(var/demon_name in catalog)
		var/demon_type = catalog[demon_name]
		store_demon(new demon_type)

/obj/item/cyberdemon_disk/veil
	name = "старая щепка «Завеса»"
	desc = "A decoded fragment of ancient Veil combat logic. Its contents are fixed by the spent reward key."
	memory_capacity = CYBER_DEMON_DISK_MEMORY

/obj/item/cyberdemon_disk/veil/proc/build_from_veil_key(key, level)
	QDEL_LIST(data_payloads)
	demons.Cut()
	level = clamp(round(level), 1, CYBERSPACE_VEIL_DATA_VAULT_MAX_LEVEL)
	memory_capacity = CYBER_DEMON_DISK_MEMORY + max(0, level - 2) * 2
	name = "старая щепка «Завеса» [level]-го уровня"
	var/seed = get_veil_reward_key_seed(key)
	var/list/demon_types = list(
		/datum/cyberspace_demon/wall,
		/datum/cyberspace_demon/blink,
		/datum/cyberspace_demon/vanish,
		/datum/cyberspace_demon/soulcatcher,
		/datum/cyberspace_demon/soulconduit,
	)
	var/list/added_types = list()
	var/demon_count = clamp(level + 1, 2, length(demon_types))
	for(var/i in 1 to demon_count)
		var/demon_type = demon_types[((seed + i - 1) % length(demon_types)) + 1]
		if(added_types[demon_type])
			continue
		added_types[demon_type] = TRUE
		store_demon(new demon_type)
	if(!length(demons))
		store_demon(new /datum/cyberspace_demon/wall)

/obj/item/cyberdemon_disk/proc/choose_demon(mob/user)
	rebuild_demon_index()
	if(!length(demons))
		to_chat(user, span_warning("[src] has no stored demons."))
		return null
	var/list/options = list()
	for(var/datum/cyberspace_demon/demon as anything in demons)
		options["[demon.demon_name] ([demon.memory_cost])"] = demon
	var/choice = tgui_input_list(user, "Choose a stored demon.", name, options)
	if(!choice)
		return null
	return options[choice]

/obj/item/cyberdemon_disk/attack_self(mob/user, modifiers)
	ui_interact(user)
	return TRUE

/obj/item/cyberdemon_disk/ui_state(mob/user)
	return GLOB.inventory_state

/obj/item/cyberdemon_disk/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberDemonCompiler", name)
		ui.open()

/obj/item/cyberdemon_disk/ui_static_data(mob/user)
	return cyberdemon_compiler_static_data()

/obj/item/cyberdemon_disk/ui_data(mob/user)
	return cyberdemon_storage_ui_data(find_held_cyberdeck(user), src, null, user)

/obj/item/cyberdemon_disk/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action == "change_ui_state")
		return .
	return handle_cyberdemon_storage_action(action, params, ui.user, find_held_cyberdeck(ui.user), src)

/// Keep the map path for existing workshops. All operations go through the installed NtOS program.
/obj/machinery/cyberdemon_terminal
	parent_type = /obj/machinery/modular_computer/preset
	name = "станция сборки демонов"
	desc = "Рабочая станция с установленным компилятором демонов."
	circuit = /obj/item/circuitboard/machine/cyberdemon_terminal
	starting_programs = list(/datum/computer_file/program/demon_compiler)

/obj/machinery/cyberdemon_terminal/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/cyberdemon_terminal/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(user, tool)

// The portable processor's wrench path dismantles it for iron and deletes its host, including the board.
/obj/machinery/cyberdemon_terminal/wrench_act_secondary(mob/living/user, obj/item/tool)
	balloon_alert(user, "нужны отвёртка и лом!")
	return ITEM_INTERACT_BLOCKING

/obj/machinery/cyberdemon_terminal/on_deconstruction(disassembled)
	. = ..()
	if(!cpu)
		return
	var/atom/drop = drop_location()
	cpu.remove_pai()
	cpu.eject_aicard()
	cpu.stored_id?.forceMove(drop)
	cpu.alt_stored_id?.forceMove(drop)
	cpu.inserted_disk?.forceMove(drop)
	// Every console starts with a free backup cell. Only return replacement batteries.
	if(cpu.internal_cell && cpu.internal_cell.type != /obj/item/stock_parts/power_store/cell/crap)
		cpu.internal_cell.forceMove(drop)

/obj/item/disk/computer/advanced/demon_compiler
	name = "установочный диск «Компилятор демонов»"
	desc = "Установите компилятор на ноутбук или консоль через файловый менеджер."
	starting_programs = list(/datum/computer_file/program/demon_compiler)

/datum/computer_file/program/demon_compiler
	filename = "demonforge"
	filedesc = "Компилятор демонов"
	extended_desc = "Сборка демонов и запись готовых программ на щепку."
	program_flags = NONE
	can_run_on_flags = PROGRAM_CONSOLE | PROGRAM_LAPTOP
	size = 48
	program_icon = "microchip"
	program_open_overlay = "generic"
	tgui_id = "CyberDemonCompiler"
	var/compile_cooldown_until = 0
	var/memory_capacity = CYBER_DEMON_MAX_COMPILED_MEMORY
	/// Only the application is cloned by NtOS. The local library stays on its original machine.
	var/list/datum/cyberspace_demon/demons = list()

/datum/computer_file/program/demon_compiler/Destroy()
	QDEL_LIST(demons)
	return ..()

/datum/computer_file/program/demon_compiler/can_store_file(obj/item/modular_computer/potential_host, mob/user)
	return potential_host.is_workstation() && is_supported_by_hardware(potential_host.hardware_flag) && ..()

/datum/computer_file/program/demon_compiler/proc/is_running()
	return computer?.enabled && computer.screen_on && computer.active_program == src && (src in computer.stored_files) && computer.is_workstation()

/datum/computer_file/program/demon_compiler/proc/get_shard()
	RETURN_TYPE(/obj/item/cyberdemon_disk)
	var/obj/item/cyberdemon_disk/shard = computer?.inserted_disk
	if(istype(shard) && shard.loc == computer)
		return shard

/datum/computer_file/program/demon_compiler/proc/get_used_memory()
	. = 0
	for(var/datum/cyberspace_demon/demon as anything in demons)
		. += demon.memory_cost

/datum/computer_file/program/demon_compiler/proc/store_compiled_demon(datum/cyberspace_demon/demon, mob/living/user, obj/item/cyberdemon_disk/shard)
	if(!is_running() || !user?.mind || !demon || (shard && shard != get_shard()))
		return FALSE
	if(world.time < compile_cooldown_until)
		to_chat(user, span_warning("Компилятор занят ещё [DisplayTimeText(compile_cooldown_until - world.time)]."))
		return FALSE
	if(length(demon.special_effects) > CYBER_DEMON_MAX_SPECIAL_EFFECTS || demon.memory_cost > CYBER_DEMON_MAX_COMPILED_MEMORY)
		to_chat(user, span_warning("Программа превышает пределы деки."))
		return FALSE
	var/cost = demon.compile_price(user)
	if(cost > user.mind.cyber_net_data)
		to_chat(user, span_warning("Для сборки нужно [cost] ед. сетевых данных."))
		return FALSE
	if(shard)
		var/datum/cyberspace_demon/compiled = demon.copy()
		if(!shard.store_demon(compiled, user))
			qdel(compiled)
			return FALSE
	else
		if(get_used_memory() + demon.memory_cost > memory_capacity)
			to_chat(user, span_warning("В библиотеке компилятора не хватает памяти."))
			return FALSE
		demons += demon.copy()
	user.mind.cyber_net_data -= cost
	compile_cooldown_until = world.time + CYBER_TERMINAL_COMPILE_COOLDOWN
	to_chat(user, span_notice("«[html_encode(demon.demon_name)]» записан [shard ? "на щепку" : "в библиотеку"]."))
	return TRUE

/datum/computer_file/program/demon_compiler/ui_static_data(mob/user)
	return cyberdemon_compiler_static_data()

/datum/computer_file/program/demon_compiler/ui_data(mob/user)
	return cyberdemon_storage_ui_data(null, get_shard(), src, user)

/datum/computer_file/program/demon_compiler/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action == "change_ui_state")
		return .
	return handle_action(action, params, ui.user)

/datum/computer_file/program/demon_compiler/proc/handle_action(action, list/params, mob/living/user)
	if(!istype(user) || !is_running())
		return FALSE
	var/obj/item/cyberdemon_disk/shard = get_shard()
	if(action == "copy_terminal_disk" || (action == "compile_custom" && params["target"] == "disk"))
		if(!shard || params["disk_ref"] != REF(shard))
			to_chat(user, span_warning("Вставьте щепку в компьютер и повторите запись."))
			return FALSE
	switch(action)
		if("compile_custom")
			if(!(params["target"] in list("disk", "terminal")))
				return FALSE
			var/datum/cyberspace_demon/demon = create_custom_cyberdemon_from_params(params, user)
			if(!demon)
				return FALSE
			. = store_compiled_demon(demon, user, params["target"] == "disk" ? shard : null)
			qdel(demon)
			return .
		if("delete_terminal")
			return delete_cyberdemon_from_list(demons, params["index"], user, filedesc)
		if("copy_terminal_disk")
			var/index = cyberdemon_parse_ui_index(params["index"])
			if(index < 1 || index > length(demons))
				return FALSE
			var/datum/cyberspace_demon/demon = demons[index]
			var/datum/cyberspace_demon/copy = demon.copy()
			if(!shard.store_demon(copy, user))
				qdel(copy)
				return FALSE
			to_chat(user, span_notice("«[html_encode(demon.demon_name)]» скопирован на щепку."))
			return TRUE
	return handle_cyberdemon_storage_action(action, params, user, null, shard)

/datum/cyberdemon_debug_compiler
	var/mob/living/owner
	var/list/last_build

/datum/cyberdemon_debug_compiler/New(mob/living/new_owner)
	. = ..()
	owner = new_owner

/datum/cyberdemon_debug_compiler/Destroy(force)
	owner = null
	return ..()

/datum/cyberdemon_debug_compiler/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberdemon_debug_compiler/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberDemonCompiler", "Тестовая сборка демона")
		ui.open()

/datum/cyberdemon_debug_compiler/ui_static_data(mob/user)
	return cyberdemon_compiler_static_data()

/datum/cyberdemon_debug_compiler/proc/current_disk()
	return find_accessible_cyberdemon_disk(owner, find_held_cyberdeck(owner))

/datum/cyberdemon_debug_compiler/ui_data(mob/user)
	var/obj/item/cyberdemon_disk/disk = current_disk()
	var/list/data = cyberdemon_storage_ui_data(null, disk, null, user, TRUE, "Тренажёр")
	data["practice"] = TRUE
	data["last_build"] = last_build
	return data

/datum/cyberdemon_debug_compiler/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui.user != owner || action != "compile_custom" || !owner?.can_run_cyber_tests())
		return .
	compile_practice(params)
	return TRUE

/datum/cyberdemon_debug_compiler/proc/compile_practice(list/params)
	var/obj/item/cyberdemon_disk/disk
	if(params["target"] == "disk")
		disk = current_disk()
		if(!disk || REF(disk) != params["disk_ref"])
			to_chat(owner, span_warning("Щепка извлечена или заменена. Проверьте носитель."))
			return FALSE
	else if(params["target"] != "terminal")
		return FALSE
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params, owner)
	if(!program)
		return FALSE
	if(program.memory_cost > CYBER_DEMON_MAX_COMPILED_MEMORY)
		to_chat(owner, span_warning("Программа превышает предел памяти деки."))
		qdel(program)
		return FALSE
	if(disk)
		if(!disk.store_demon(program, owner))
			qdel(program)
			return FALSE
		to_chat(owner, span_notice("«[html_encode(program.demon_name)]» записан на щепку."))
		SStgui.update_uis(disk)
		return TRUE
	last_build = cyberdemon_to_ui_data(program, 1, cyberdemon_compiler_key_choices(owner))
	to_chat(owner, span_notice("Тестовая сборка «[html_encode(program.demon_name)]» прошла успешно. Память — [program.memory_cost], стоимость — [program.compile_price(owner)] сетевых данных."))
	qdel(program)
	return TRUE

/obj/item/cp13_ice_reset
	name = "щепка перезапуска ЛЬДА"
	desc = "Одноразовая. Активируйте в руке для перезапуска своего нейроинтерфейса или вставьте в сервер для восстановления его защиты."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "skillchip"
	w_class = WEIGHT_CLASS_SMALL

/obj/item/cp13_ice_reset/attack_self(mob/user)
	activate(user)
	return TRUE

/obj/item/cp13_ice_reset/proc/activate(mob/living/user)
	if(!istype(user) || user.get_active_held_item() != src || user.incapacitated || user.is_projected_into_cyberspace())
		return FALSE
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = user.get_neural_interface()
	if(!interface?.is_implant_functional())
		user.balloon_alert(user, "нет связи с нейроинтерфейсом")
		return FALSE
	var/datum/cyber_ice/ice = interface.get_ice()
	if(!ice.alarm_triggered && ice.current_reserve >= ice.get_max_reserve())
		user.balloon_alert(user, "ЛЁД в норме")
		return FALSE
	var/datum/cyberpunk_corporation/company = cy_benn()
	var/delay = company?.has_edict("benn_memory") && company.is_subscribed(user) ? 0.75 SECONDS : 1.5 SECONDS
	if(!do_after(user, delay, user) || QDELETED(src) || user.get_active_held_item() != src)
		return FALSE
	if(user.get_neural_interface() != interface || !interface.is_implant_functional() || user.is_projected_into_cyberspace())
		return FALSE
	if(!user.temporarilyRemoveItemFromInventory(src))
		return FALSE
	interface.restart_neural_ice()
	qdel(src)
	return TRUE

/obj/item/cp13_ice_reset/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(interacting_with == user)
		activate(user)
		return ITEM_INTERACT_BLOCKING
	var/obj/server = interacting_with
	if(!istype(server) || !is_cyberspace_ice_hack_target(server))
		return ..()
	if(user.incapacitated || !user.Adjacent(server) || user.is_projected_into_cyberspace() || user.get_active_held_item() != src)
		return ITEM_INTERACT_BLOCKING
	var/obj/machinery/rnd/server/archive = server
	var/authorized = istype(archive) ? archive.can_reset_archive_ice(user) : server.check_cyberpunk_crypto_access(user, "settings", for_role_grant = TRUE)
	if(!authorized)
		user.balloon_alert(user, "нужен доступ к настройкам")
		return ITEM_INTERACT_BLOCKING
	if(!cp13_restart_server_ice(server))
		user.balloon_alert(user, "нет связи с узлом")
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("ЛЁД сервера и его узла перезапущен. Криптоключ сохранён."))
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/// Paid construction uses the regular server-side compiler, with no virtual library or test permissions.
/datum/cyberdemon_commission
	var/mob/living/customer
	var/mob/living/vendor
	var/finished = FALSE
	var/fee = 2000

/datum/cyberdemon_commission/New(mob/living/buyer, mob/living/seller)
	customer = buyer
	vendor = seller

/datum/cyberdemon_commission/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberdemon_commission/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberDemonCompiler", "Нетраннер")
		ui.open()

/datum/cyberdemon_commission/ui_close(mob/user)
	qdel(src)

/datum/cyberdemon_commission/ui_static_data(mob/user)
	return cyberdemon_compiler_static_data()

/datum/cyberdemon_commission/ui_data(mob/user)
	var/list/data = cyberdemon_storage_ui_data(null, null, null, user, TRUE, "Нетраннер")
	data["commission"] = fee
	data["balance"] = customer.get_bank_account()?.account_balance || 0
	data["terminal"]["free_memory"] = CYBER_DEMON_DISK_MEMORY
	data["terminal"]["memory_capacity"] = CYBER_DEMON_DISK_MEMORY
	return data

/datum/cyberdemon_commission/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(. || finished || action != "compile_custom" || ui.user != customer || params["target"] != "terminal")
		return
	if(QDELETED(vendor) || !vendor.cyberpunk_can_talk_to_npc(customer) || !vendor.cyberpunk_vendor_is_open())
		to_chat(customer, span_warning("Вернитесь к нетраннеру."))
		return TRUE
	if(complete_order(params))
		ui.close()
		return FALSE
	return TRUE

/datum/cyberdemon_commission/proc/complete_order(list/params)
	if(finished || !customer?.mind || !isturf(customer.loc))
		return FALSE
	var/datum/cyberspace_demon/program = create_custom_cyberdemon_from_params(params, customer)
	if(!program)
		return FALSE
	var/cost = program.compile_price(customer)
	var/datum/bank_account/account = customer.get_bank_account()
	if(program.memory_cost > min(CYBER_DEMON_DISK_MEMORY, CYBER_DEMON_MAX_COMPILED_MEMORY) || customer.mind.cyber_net_data < cost || !account?.has_money(fee))
		to_chat(customer, span_warning("Проверьте размер программы, баланс и запас сетевых данных."))
		qdel(program)
		return FALSE
	finished = TRUE
	var/obj/item/cyberdemon_disk/shard = new(null)
	if(!shard.store_demon(program, customer))
		qdel(program)
		qdel(shard)
		finished = FALSE
		return FALSE
	if(!account.adjust_money(-fee, "Сборка демона"))
		qdel(shard)
		finished = FALSE
		return FALSE
	customer.mind.cyber_net_data -= cost
	shard.forceMove(get_turf(vendor))
	customer.put_in_hands(shard)
	to_chat(customer, span_notice("Демон записан на новую щепку. Списано [fee] кр. и [cost] ед. данных."))
	return TRUE

// Benn network equipment. Machines are built from boards, storage media use their empty base types.
/obj/item/circuitboard/machine/cyberspace_terminal
	name = "терминал киберпространства"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/cyberspace_terminal
	req_components = list(
		/obj/item/stack/cable_coil = 5,
		/datum/stock_part/scanning_module = 1,
		/datum/stock_part/capacitor = 1,
	)

/obj/item/circuitboard/machine/cyberdemon_terminal
	name = "станция сборки демонов"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/cyberdemon_terminal
	req_components = list(
		/obj/item/stack/cable_coil = 5,
		/datum/stock_part/scanning_module = 2,
		/datum/stock_part/capacitor = 1,
	)

/obj/item/circuitboard/machine/dedigitizer
	name = "дедигитизатор"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/dedigitizer
	req_components = list(
		/obj/item/stack/cable_coil = 5,
		/datum/stock_part/matter_bin = 1,
		/datum/stock_part/micro_laser = 2,
		/datum/stock_part/capacitor = 2,
	)

/obj/item/circuitboard/machine/engrammator
	name = "энграмматор"
	greyscale_colors = CIRCUIT_COLOR_SCIENCE
	build_path = /obj/machinery/engrammator
	req_components = list(
		/obj/item/stack/cable_coil = 10,
		/datum/stock_part/scanning_module = 2,
		/datum/stock_part/micro_laser = 2,
		/datum/stock_part/capacitor = 2,
	)

/datum/design/board/cp13_benn_access_board
	name = "Плата терминала киберпространства"
	desc = /obj/machinery/cyberspace_terminal::desc
	id = "cp13_benn_access_board"
	build_path = /obj/item/circuitboard/machine/cyberspace_terminal
	category = list(RND_CATEGORY_MACHINE + RND_SUBCATEGORY_MACHINE_RESEARCH)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/board/cp13_benn_compiler_board
	name = "Плата терминала сборки демонов"
	desc = /obj/machinery/cyberdemon_terminal::desc
	id = "cp13_benn_compiler_board"
	build_path = /obj/item/circuitboard/machine/cyberdemon_terminal
	category = list(RND_CATEGORY_MACHINE + RND_SUBCATEGORY_MACHINE_RESEARCH)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/board/cp13_benn_dedigitizer_board
	name = "Плата вывода грузов из сетевого хранилища"
	desc = /obj/machinery/dedigitizer::desc
	id = "cp13_benn_dedigitizer_board"
	build_path = /obj/item/circuitboard/machine/dedigitizer
	category = list(RND_CATEGORY_MACHINE + RND_SUBCATEGORY_MACHINE_RESEARCH)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/board/cp13_benn_engrammator_board
	name = "Плата энграмматора"
	desc = /obj/machinery/engrammator::desc
	id = "cp13_benn_engrammator_board"
	build_path = /obj/item/circuitboard/machine/engrammator
	category = list(RND_CATEGORY_MACHINE + RND_SUBCATEGORY_MACHINE_RESEARCH)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/cp13_benn_equipment
	abstract_type = /datum/design/cp13_benn_equipment
	id = DESIGN_ID_IGNORE
	build_type = PROTOLATHE | AWAY_LATHE
	category = list(RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_SCIENCE)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/cp13_benn_equipment/cp13_benn_ice_reset
	name = "Устройство сброса ЛЬДа"
	desc = /obj/item/cp13_ice_reset::desc
	id = "cp13_benn_ice_reset"
	build_path = /obj/item/cp13_ice_reset
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 3)

/datum/design/cp13_benn_equipment/cp13_benn_gloves_cheap
	name = "Бюджетная ручная дека"
	desc = /obj/item/clothing/gloves/cyberdeck/cheap::desc
	id = "cp13_benn_gloves_cheap"
	build_path = /obj/item/clothing/gloves/cyberdeck/cheap
	materials = list(/datum/material/iron = HALF_SHEET_MATERIAL_AMOUNT, /datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_benn_equipment/cp13_benn_blank_disk
	name = "Чистая щепка"
	desc = /obj/item/cyberdemon_disk::desc
	id = "cp13_benn_blank_disk"
	build_path = /obj/item/cyberdemon_disk
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)

/datum/design/cp13_benn_equipment/cp13_benn_gloves_cyberdeck
	name = "Стандартная ручная дека"
	desc = /obj/item/clothing/gloves/cyberdeck::desc
	id = "cp13_benn_gloves_cyberdeck"
	build_path = /obj/item/clothing/gloves/cyberdeck
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2)

/datum/design/cp13_benn_equipment/cp13_benn_demon_compiler
	name = "Установочный диск компилятора демонов"
	desc = /obj/item/disk/computer/advanced/demon_compiler::desc
	id = "cp13_benn_demon_compiler"
	build_path = /obj/item/disk/computer/advanced/demon_compiler
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT)

/datum/design/cp13_benn_equipment/cp13_benn_engram_chip
	name = "Чистый чип энграммы"
	desc = /obj/item/cyberspace_engram_chip::desc
	id = "cp13_benn_engram_chip"
	build_path = /obj/item/cyberspace_engram_chip
	materials = list(/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 2)

/datum/design/cp13_benn_equipment/cp13_benn_gloves_advanced
	name = "Продвинутая ручная дека"
	desc = /obj/item/clothing/gloves/cyberdeck/advanced::desc
	id = "cp13_benn_gloves_advanced"
	build_path = /obj/item/clothing/gloves/cyberdeck/advanced
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT, /datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT * 2)

/datum/design/cp13_cyberimplant_combat/cp13_benn_cyberdeck
	name = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck::desc
	id = "cp13_benn_cyberdeck"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck

/datum/design/cp13_cyberimplant_combat/cp13_benn_self_ice_t2
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t2::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t2::desc
	id = "cp13_benn_self_ice_t2"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_berserk
	name = /obj/item/organ/cyberimp/brain/operating_system/berserk::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/berserk::desc
	id = "cp13_benn_berserk"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/berserk

/datum/design/cp13_cyberimplant_combat/cp13_benn_eagle
	name = /obj/item/organ/cyberimp/brain/operating_system/eagle::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/eagle::desc
	id = "cp13_benn_eagle"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/eagle

/datum/design/cp13_cyberimplant_combat/cp13_benn_cyberdeck_t2
	name = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2::desc
	id = "cp13_benn_cyberdeck_t2"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_ex_disk_t2
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t2::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t2::desc
	id = "cp13_benn_ex_disk_t2"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_self_ice_t3
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t3::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t3::desc
	id = "cp13_benn_self_ice_t3"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t3

/datum/design/cp13_cyberimplant_combat/cp13_benn_berserk_t2
	name = /obj/item/organ/cyberimp/brain/operating_system/berserk/t2::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/berserk/t2::desc
	id = "cp13_benn_berserk_t2"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/berserk/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_kerenzikov_t2
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t2::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t2::desc
	id = "cp13_benn_kerenzikov_t2"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_eagle_t2
	name = /obj/item/organ/cyberimp/brain/operating_system/eagle/t2::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/eagle/t2::desc
	id = "cp13_benn_eagle_t2"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/eagle/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_sandevistan_t2
	name = /obj/item/organ/cyberimp/brain/operating_system/sandevistan/t2::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/sandevistan/t2::desc
	id = "cp13_benn_sandevistan_t2"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/sandevistan/t2

/datum/design/cp13_cyberimplant_combat/cp13_benn_cyberdeck_t3
	name = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t3::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t3::desc
	id = "cp13_benn_cyberdeck_t3"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t3

/datum/design/cp13_cyberimplant_combat/cp13_benn_ex_disk_t3
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t3::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t3::desc
	id = "cp13_benn_ex_disk_t3"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t3

/datum/design/cp13_cyberimplant_combat/cp13_benn_berserk_t3
	name = /obj/item/organ/cyberimp/brain/operating_system/berserk/t3::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/berserk/t3::desc
	id = "cp13_benn_berserk_t3"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/berserk/t3

/datum/design/cp13_cyberimplant_combat/cp13_benn_kerenzikov_t3
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t3::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t3::desc
	id = "cp13_benn_kerenzikov_t3"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t3

/datum/design/cp13_cyberimplant_combat/cp13_benn_eagle_t3
	name = /obj/item/organ/cyberimp/brain/operating_system/eagle/t3::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/eagle/t3::desc
	id = "cp13_benn_eagle_t3"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/eagle/t3

/datum/design/cp13_cyberimplant_combat/cp13_benn_sandevistan_t3
	name = /obj/item/organ/cyberimp/brain/operating_system/sandevistan/t3::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/sandevistan/t3::desc
	id = "cp13_benn_sandevistan_t3"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/sandevistan/t3
