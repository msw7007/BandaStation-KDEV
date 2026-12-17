// Cyberpunk 13 cyberspace: living mob session helpers.
// Split from cyberimp internals; keep cyberspace session state out of organ item definitions.

/mob/living
	var/obj/item/cyberspace_engram_chip/engram_link
	var/datum/cyberspace_session/cyberspace_session
	var/tmp/cyberspace_transition_blocked_until = 0
	var/tmp/datum/action/cyberspace_return/cyberspace_return_action

/mob/living/proc/start_cyberspace_session(mode = CYBERSPACE_MODE_AVATAR, atom/movable/engram_anchor = null)
	if(engram_link && (engram_anchor != engram_link || mode != CYBERSPACE_MODE_ENGRAM || engram_link.echo))
		return FALSE
	if(get_neural_interface()?.engram_chip?.passenger)
		return FALSE
	if(cyberspace_session)
		return stop_cyberspace_session()
	if(!engram_link && world.time < cyberspace_transition_blocked_until)
		to_chat(src, span_warning("Your neural pattern is transition-locked for [DisplayTimeText(cyberspace_transition_blocked_until - world.time)]."))
		return FALSE
	var/datum/cyberspace_session/session = new(src, mode, engram_anchor)
	if(!session.begin())
		qdel(session)
		return FALSE
	return TRUE

/mob/living/proc/stop_cyberspace_session()
	if(!cyberspace_session)
		return FALSE
	if(engram_link)
		return engram_link.switch_plane()
	if(cyberspace_session.mode == CYBERSPACE_MODE_ENGRAM && !cyberspace_session.free_engram)
		var/atom/movable/anchor = cyberspace_session.get_engram_anchor()
		if(istype(anchor, /obj/item/cyberspace_engram_chip))
			var/obj/item/cyberspace_engram_chip/chip = anchor
			return chip.receive_engram(src)
		if(istype(anchor, /obj/machinery/engrammator))
			var/obj/machinery/engrammator/server = anchor
			return server.receive_stored_engram(src)
	if(!cyberspace_session.can_return_to_body())
		to_chat(src, span_warning("Your avatar is too far from your body to safely collapse the projection. Return within [CYBERSPACE_RETURN_TO_BODY_RANGE] tiles."))
		return FALSE
	cyberspace_session.end_session()
	return TRUE

/mob/living/proc/grant_cyberspace_return_action()
	if(cyberspace_return_action)
		return cyberspace_return_action
	cyberspace_return_action = new(src)
	cyberspace_return_action.Grant(src)
	update_action_buttons(TRUE)
	return cyberspace_return_action

/mob/living/proc/remove_cyberspace_return_action()
	if(!cyberspace_return_action)
		return
	cyberspace_return_action.Remove(src)
	QDEL_NULL(cyberspace_return_action)
	update_action_buttons(TRUE)

/mob/living/proc/is_projected_into_cyberspace()
	return !isnull(cyberspace_session) && cyberspace_session.active

/mob/living/proc/get_cyberspace_speech_source()
	return cyberspace_session?.avatar || src

/mob/living/proc/get_cyber_hacking_skill()
	var/hacking_skill = get_character_skill_level(SKILL_HACKING)
	hacking_skill *= cyberspace_session?.get_free_engram_check_multiplier() || 1
	return round(hacking_skill)

/mob/living/proc/get_cyberspace_avatar_name(mode = CYBERSPACE_MODE_AVATAR)
	var/avatar_name = real_name || name
	if(client?.prefs)
		avatar_name = client.prefs.read_preference(/datum/preference/name/hacker_alias) || avatar_name
	return "[avatar_name]'s [mode]"

/datum/action/cyberspace_return
	name = "Return From Net"
	desc = "Collapse the active cyberspace avatar back into the body."
	button_icon = 'icons/obj/devices/circuitry_n_data.dmi'
	button_icon_state = "datadisk1"
	check_flags = AB_CHECK_CONSCIOUS

/datum/action/cyberspace_return/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return
	var/mob/living/living_owner = owner
	if(!istype(living_owner))
		return FALSE
	return living_owner.stop_cyberspace_session()

/// Antagonist forms can project directly through an anchor.
/mob/living/proc/cyberpunk_antag_project(atom/movable/anchor)
	return start_cyberspace_session(CYBERSPACE_MODE_ENGRAM, anchor)

/mob/living/proc/cyberpunk_anchor_demons(mob/living/victim)
	var/static/datum/cyberspace_demon/burn
	if(!burn)
		burn = new()
		burn.effect = CYBER_DEMON_EFFECT_BURN
		burn.demon_name = "Якорная атака"
	if(!burn.apply_primary_effect(src, victim, 12, TRUE))
		return FALSE
	victim.Paralyze(2 SECONDS)
	return TRUE

// An installed chip has one host and one existing engram. Never copy a mind or its keys.
#define CP13_ENGRAM_RESISTANCE (3 MINUTES)
#define CP13_ENGRAM_WARNING (10 SECONDS)
#define CP13_ENGRAM_CONTROL (1 MINUTES)

/obj/item/cyberspace_engram_chip
	var/mob/living/carbon/host
	var/mob/living/guest
	var/datum/mind/resident
	var/datum/mind/visitor
	var/mob/living/brain/cp13_passenger/passenger
	var/mob/eye/cp13_echo/echo
	var/image/apparition
	var/datum/action/cp13_engram/host_menu
	var/datum/action/cp13_engram/guest_menu
	var/resistance_until = 0
	var/takeover_at = 0
	var/release_at = 0
	var/silenced_until = 0
	var/next_shift = 0
	var/link_timer
	var/transferring = FALSE
	var/ready_notified = FALSE

/mob/living/brain/cp13_passenger
	name = "сознание носителя"
	stat = CONSCIOUS

/mob/eye/cp13_echo
	name = "проекция энграммы"
	var/obj/item/cyberspace_engram_chip/chip

/mob/eye/cp13_echo/relaymove(mob/living/user, direction)
	if(chip?.guest != user || !chip.host || chip.silenced_until > world.time)
		return TRUE
	var/turf/destination = get_step(src, direction)
	var/turf/here = get_turf(chip.host)
	if(destination && here && destination.z == here.z && get_dist(destination, here) <= 4 && (destination in view(4, here)) && !destination.density)
		forceMove(destination)
		chip.apparition.loc = destination
		chip.apparition.dir = direction
	return TRUE

/obj/item/cyberspace_engram_chip/proc/connect_host(mob/living/carbon/wearer)
	var/mob/living/original = get_bound_body()
	if(host || !istype(wearer) || !wearer.mind || !wearer.has_neural_implant() || wearer.is_projected_into_cyberspace() || wearer.engram_link || !wearer.is_holding(src))
		return FALSE
	var/obj/item/organ/cyberimp/brain/neural_interface/port = wearer.get_neural_interface()
	if(port.engram_chip || !original || original == wearer || !original.mind || original.mind != bound_mind_ref?.resolve() || original.stat != CONSCIOUS || original.engram_link || original.get_neural_interface()?.engram_chip)
		return FALSE
	var/datum/cyberspace_session/session = original.cyberspace_session
	if(session && (session.mode != CYBERSPACE_MODE_ENGRAM || session.get_engram_anchor() != src || session.uplink_shell))
		return FALSE
	if(!session && original.remote_control)
		return FALSE
	if(!wearer.transferItemToLoc(src, port))
		return FALSE
	port.engram_chip = src
	host = wearer
	guest = original
	guest.engram_link = src
	resident = host.mind
	visitor = guest.mind
	RegisterSignals(host, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED), PROC_REF(on_link_lost))
	RegisterSignals(guest, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED), PROC_REF(on_link_lost))
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(follow_host))
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(check_slot))
	RegisterSignal(host, COMSIG_MOB_LOGIN, PROC_REF(refresh_echo))
	RegisterSignal(guest, COMSIG_MOB_LOGIN, PROC_REF(refresh_echo))
	RegisterSignal(host, COMSIG_MOB_LOGOUT, PROC_REF(remove_echo_image))
	RegisterSignal(guest, COMSIG_MOB_LOGOUT, PROC_REF(remove_echo_image))
	host_menu = new(src)
	guest_menu = new(src)
	host_menu.Grant(host)
	guest_menu.Grant(guest)
	suppress_takeover()
	if(!session)
		show_echo()
	to_chat(host, span_notice("С вами [visitor.name]. Действие «Энграмма» открывает внутренний диалог и позволяет извлечь чип."))
	to_chat(guest, span_notice("Ваш носитель — [resident.name]. Через действие «Энграмма» можно говорить, перейти в Сеть или попытаться занять тело."))
	link_timer = addtimer(CALLBACK(src, PROC_REF(check_link)), 1 SECONDS, TIMER_LOOP | TIMER_STOPPABLE | TIMER_DELETE_ME)
	return TRUE

/obj/item/cyberspace_engram_chip/proc/on_link_lost()
	SIGNAL_HANDLER
	disconnect_host()

/obj/item/cyberspace_engram_chip/proc/check_slot()
	SIGNAL_HANDLER
	if(host && loc != host.get_neural_interface())
		disconnect_host(FALSE)

/obj/item/cyberspace_engram_chip/proc/disconnect_host(drop_chip = TRUE)
	if(!host)
		return
	if(link_timer)
		deltimer(link_timer)
		link_timer = null
	UnregisterSignal(src, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(host, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED, COMSIG_MOVABLE_MOVED, COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT))
	UnregisterSignal(guest, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_PRE_WABBAJACKED, COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT))
	release_control()
	hide_echo()
	QDEL_NULL(host_menu)
	QDEL_NULL(guest_menu)
	var/obj/item/organ/cyberimp/brain/neural_interface/port = loc
	if(!istype(port))
		port = host.get_neural_interface()
	if(port?.engram_chip == src)
		port.engram_chip = null
	guest.engram_link = null
	var/turf/drop_location = get_turf(host)
	to_chat(host, span_notice("Связь с энграммой разорвана."))
	to_chat(guest, span_notice("Связь с носителем разорвана."))
	host = null
	guest = null
	resident = null
	visitor = null
	takeover_at = 0
	if(drop_chip && !QDELETED(src) && drop_location)
		forceMove(drop_location)

/obj/item/cyberspace_engram_chip/proc/follow_host()
	SIGNAL_HANDLER
	var/turf/here = get_turf(host)
	if(echo && here && (here.z != echo.z || get_dist(here, echo) > 4 || !(get_turf(echo) in view(4, here))))
		echo.forceMove(here)
		apparition.loc = here

/obj/item/cyberspace_engram_chip/proc/remove_echo_image(mob/source)
	SIGNAL_HANDLER
	if(apparition && source.client)
		source.client.images -= apparition

/obj/item/cyberspace_engram_chip/proc/refresh_echo()
	SIGNAL_HANDLER
	if(!echo || transferring)
		return
	if(host.client)
		host.client.images |= apparition
	if(guest.client)
		guest.client.images |= apparition
		guest.reset_perspective(echo)
		guest.update_sight()

/obj/item/cyberspace_engram_chip/proc/show_echo()
	if(QDELETED(host) || QDELETED(guest) || echo || passenger || guest.cyberspace_session || guest.mind != visitor)
		return FALSE
	echo = new(get_turf(host))
	echo.chip = src
	guest.remote_control = echo
	apparition = image(cyberspace_body_appearance(guest), get_turf(echo))
	apparition.alpha = 170
	apparition.color = "#7de9ff"
	apparition.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	apparition.invisibility = 0
	RegisterSignal(guest, COMSIG_MOB_CLICKON, PROC_REF(block_interaction))
	refresh_echo()
	to_chat(guest, span_notice("Вы рядом с носителем. Теперь только он видит и слышит вас."))
	return TRUE

/obj/item/cyberspace_engram_chip/proc/block_interaction(mob/source, atom/target)
	SIGNAL_HANDLER
	if(!istype(target, /atom/movable/screen))
		return COMSIG_MOB_CANCEL_CLICKON

/obj/item/cyberspace_engram_chip/proc/hide_echo()
	if(!echo)
		return
	UnregisterSignal(guest, COMSIG_MOB_CLICKON)
	if(host.client)
		host.client.images -= apparition
	if(guest.client)
		guest.client.images -= apparition
	if(guest.remote_control == echo)
		guest.remote_control = null
		guest.reset_perspective(null)
		guest.update_sight()
	apparition = null
	echo.chip = null
	QDEL_NULL(echo)

/obj/item/cyberspace_engram_chip/proc/inner_voice(mob/living/speaker, message)
	if(!host || !speaker?.mind || !length(message) || silenced_until > world.time || (speaker != visitor.current && speaker != resident.current))
		return FALSE
	var/line = span_notice("✧ [html_encode(speaker.mind.name)] · [html_encode(message)]")
	to_chat(visitor.current, line)
	to_chat(resident.current, line)
	return TRUE

/obj/item/cyberspace_engram_chip/proc/switch_plane()
	if(!host || passenger || guest.mind != visitor || silenced_until > world.time || takeover_at || world.time < next_shift || guest.stat != CONSCIOUS)
		return FALSE
	var/datum/cyberspace_session/session = guest.cyberspace_session
	if(session)
		if(session.get_engram_anchor() != src || session.avatar?.cyberdemon_stunned_until > world.time)
			return FALSE
		session.end_session(FALSE)
	else
		hide_echo()
		if(!guest.start_cyberspace_session(CYBERSPACE_MODE_ENGRAM, src))
			show_echo()
			return FALSE
	next_shift = world.time + 3 SECONDS
	return TRUE

/obj/item/cyberspace_engram_chip/proc/has_blocker()
	return !!host?.reagents?.has_reagent(/datum/reagent/medicine/cp13_alpha_blocker)

/obj/item/cyberspace_engram_chip/proc/suppress_takeover()
	if(!host)
		return
	if(takeover_at)
		to_chat(host, span_notice("Попытка захвата прервана."))
		to_chat(guest, span_warning("Перехват управления сорвался."))
	takeover_at = 0
	resistance_until = world.time + CP13_ENGRAM_RESISTANCE
	ready_notified = FALSE
	release_control()

/obj/item/cyberspace_engram_chip/proc/can_take_over()
	return host && echo && host.mind == resident && guest.mind == visitor && host.stat == CONSCIOUS && guest.stat == CONSCIOUS && !host.is_projected_into_cyberspace() && !host.remote_control && !has_blocker() && world.time >= resistance_until && silenced_until <= world.time && host.has_neural_implant()

/obj/item/cyberspace_engram_chip/proc/start_takeover()
	if(!can_take_over() || takeover_at)
		return FALSE
	takeover_at = world.time + CP13_ENGRAM_WARNING
	to_chat(host, span_userdanger("Энграмма перехватывает тело! У вас 10 секунд. Извлеките чип или примите альфа-блокатор!"))
	to_chat(guest, span_warning("Вы перехватываете моторику носителя. Удерживайте связь 10 секунд."))
	return TRUE

/obj/item/cyberspace_engram_chip/proc/check_link()
	if(!host || transferring)
		return
	if(!host.has_neural_implant() || host.get_neural_interface()?.engram_chip != src || resident?.current != (passenger || host) || visitor?.current != (passenger ? host : guest))
		disconnect_host()
		return
	if(has_blocker() || silenced_until > world.time)
		suppress_takeover()
		return
	if(passenger)
		if(world.time >= release_at || !host.client)
			release_control()
		return
	if(!ready_notified && world.time >= resistance_until)
		ready_notified = TRUE
		to_chat(host, span_warning("Сопротивление ослабло. Энграмма может перехватить управление."))
		to_chat(guest, span_notice("Можно перехватить тело через действие «Энграмма» рядом с носителем."))
	if(!takeover_at)
		return
	if(!can_take_over() || !guest.client)
		suppress_takeover()
	else if(world.time >= takeover_at)
		take_control()

/// A temporary handover must not clear either player's original character for the round.
/obj/item/cyberspace_engram_chip/proc/move_consciousness(datum/mind/identity, mob/living/destination)
	var/datum/weakref/original = identity.original_character
	identity.transfer_to(destination)
	identity.original_character = original

/obj/item/cyberspace_engram_chip/proc/take_control()
	if(!takeover_at || world.time < takeover_at || !can_take_over())
		return FALSE
	takeover_at = 0
	hide_echo()
	transferring = TRUE
	passenger = new(host)
	passenger.real_name = resident.name
	move_consciousness(resident, passenger)
	move_consciousness(visitor, host)
	host_menu.Grant(passenger)
	guest_menu.Grant(host)
	transferring = FALSE
	release_at = world.time + CP13_ENGRAM_CONTROL
	passenger.reset_perspective(host)
	to_chat(passenger, span_userdanger("Тело занято энграммой. Вы видите происходящее и можете говорить с ней. Альфа-блокатор вернёт вам управление."))
	to_chat(host, span_notice("Вы управляете телом одну минуту. Его можно вернуть раньше через действие «Энграмма»."))
	return TRUE

/obj/item/cyberspace_engram_chip/proc/release_control()
	if(!passenger || transferring)
		return FALSE
	transferring = TRUE
	if(visitor?.current == host && guest && !guest.mind)
		move_consciousness(visitor, guest)
	if(resident?.current == passenger && !host.mind)
		move_consciousness(resident, host)
	if(!passenger.mind)
		QDEL_NULL(passenger)
	else
		passenger.forceMove(get_turf(host))
		passenger = null
	host_menu.Grant(host)
	guest_menu.Grant(guest)
	resistance_until = world.time + CP13_ENGRAM_RESISTANCE
	ready_notified = FALSE
	transferring = FALSE
	to_chat(host, span_notice("Вы вновь управляете телом."))
	show_echo()
	return TRUE

/datum/action/cp13_engram
	name = "Энграмма"
	desc = "Внутренний диалог и управление чипом."
	button_icon = 'icons/obj/devices/circuitry_n_data.dmi'
	button_icon_state = "datadisk1"

/datum/action/cp13_engram/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return FALSE
	var/obj/item/cyberspace_engram_chip/chip = target
	var/mob/living/user = owner
	if(!chip?.host || !user?.mind || chip.transferring || (user.mind != chip.visitor && user.mind != chip.resident))
		return FALSE
	var/is_guest = user.mind == chip.visitor
	var/list/options = list("Внутренний диалог")
	var/status = world.time >= chip.resistance_until ? "Энграмма может перехватить управление" : "Сопротивление ещё [DisplayTimeText(chip.resistance_until - world.time)]"
	if(chip.has_blocker())
		status = "Альфа-блокатор активен"
	if(chip.takeover_at)
		status = "Идёт перехват управления"
	if(chip.silenced_until > world.time)
		status = "Связь подавлена Душеловом"
	if(chip.passenger)
		status = "До возврата тела [DisplayTimeText(max(0, chip.release_at - world.time))]"
		if(is_guest)
			options += "Вернуть тело"
	else if(is_guest)
		options += chip.echo ? "В Сеть" : "К носителю"
		if(chip.can_take_over() && !chip.takeover_at)
			options += "Перехватить тело"
	else
		options += "Извлечь чип"
	var/choice = tgui_input_list(user, status, name, options)
	if(!choice || QDELETED(chip) || !chip.host || owner != user || user.mind != (is_guest ? chip.visitor : chip.resident))
		return FALSE
	switch(choice)
		if("Внутренний диалог")
			var/message = tgui_input_text(user, "Только между вами", name, max_length = MAX_MESSAGE_LEN)
			if(!message || QDELETED(chip) || owner != user || !user.try_speak(message))
				return FALSE
			user.log_talk(message, LOG_SAY, tag = "Энграмма")
			return chip.inner_voice(user, message)
		if("В Сеть", "К носителю")
			if(!is_guest || (choice == "В Сеть") != !!chip.echo)
				return FALSE
			return chip.switch_plane()
		if("Перехватить тело")
			return is_guest && chip.start_takeover()
		if("Вернуть тело")
			return is_guest && chip.release_control()
		if("Извлечь чип")
			if(chip.passenger || user != chip.host || user.incapacitated)
				return FALSE
			chip.disconnect_host()
			user.put_in_hands(chip)
			return TRUE

#undef CP13_ENGRAM_RESISTANCE
#undef CP13_ENGRAM_WARNING
#undef CP13_ENGRAM_CONTROL
