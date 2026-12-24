/datum/skill/physical/charisma
	abstract_type = /datum/skill/physical/charisma
	attribute_id = ATTRIBUTE_CHARISMA
	giga_perk_name = "Холщенность"
	giga_perk_desc = "Скрытность может не сбрасываться на свету; воровство может дать невидимость; вдохновение и стиль усиливаются от соответствующих навыков."

/datum/skill/physical/charisma/stealth
	name = "Скрытность"
	title = "Скрытный"
	desc = "Хамелеон, движение в тени и атаки из скрытности."
	perk_types = list(
		/datum/skill_perk/physical/charisma/stealth/perk_1,
		/datum/skill_perk/physical/charisma/stealth/perk_2,
		/datum/skill_perk/physical/charisma/stealth/perk_3,
		/datum/skill_perk/physical/charisma/stealth/perk_4,
		/datum/skill_perk/physical/charisma/stealth/perk_5,
		/datum/skill_perk/physical/charisma/stealth/perk_6,
	)

/datum/skill/physical/charisma/theft
	name = "Воровство"
	title = "Вор"
	desc = "Обыск, кража и угон. Каждый уровень компенсирует 3 единицы Восприятия цели и свидетелей и сокращает переподключение зажигания на 8 секунд."
	perk_types = list(
		/datum/skill_perk/physical/charisma/theft/perk_1,
		/datum/skill_perk/physical/charisma/theft/perk_2,
		/datum/skill_perk/physical/charisma/theft/perk_3,
		/datum/skill_perk/physical/charisma/theft/perk_4,
		/datum/skill_perk/physical/charisma/theft/perk_5,
		/datum/skill_perk/physical/charisma/theft/perk_6,
	)

/datum/skill/physical/charisma/inspiration
	name = "Воодушевление"
	title = "Лидер когорты"
	desc = "Когорта, общий опыт, настроение и защита союзников."
	perk_types = list(
		/datum/skill_perk/physical/charisma/inspiration/perk_1,
		/datum/skill_perk/physical/charisma/inspiration/perk_2,
		/datum/skill_perk/physical/charisma/inspiration/perk_3,
		/datum/skill_perk/physical/charisma/inspiration/perk_4,
		/datum/skill_perk/physical/charisma/inspiration/perk_5,
		/datum/skill_perk/physical/charisma/inspiration/perk_6,
	)

/datum/skill/physical/charisma/style
	name = "Стиль"
	title = "Икона стиля"
	desc = "Стиль, осмотр, опыт и реакция окружающих."
	perk_types = list(
		/datum/skill_perk/physical/charisma/style/perk_1,
		/datum/skill_perk/physical/charisma/style/perk_2,
		/datum/skill_perk/physical/charisma/style/perk_3,
		/datum/skill_perk/physical/charisma/style/perk_4,
		/datum/skill_perk/physical/charisma/style/perk_5,
		/datum/skill_perk/physical/charisma/style/perk_6,
	)

/// CLOAK has two mutually exclusive targeting modes. Neither changes camouflage.
/mob/living/carbon/human
	var/cp13_sleight_mode = NONE
	var/datum/cp13_sleight/sleight_attempt
	var/sleight_pressed = FALSE
	COOLDOWN_DECLARE(sleight_cooldown)

/mob/living/carbon/human/proc/set_cp13_sleight_mode(mode)
	if(mode == cp13_sleight_mode)
		return
	QDEL_NULL(sleight_attempt)
	cp13_sleight_mode = mode
	if(mode)
		var/atom/movable/screen/cp13_jump/jump = hud_used?.screen_objects[HUD_MOB_CP13_JUMP]
		jump?.set_armed(FALSE)
		disarm_cp13_demons()
		to_chat(src, span_notice("[mode == CP13_SLEIGHT_SEARCH ? "Обыск" : "Кража"]. Выберите зону на кукле и нажмите СКМ по человеку."))
	else
		balloon_alert(src, "ловкость рук отключена")
	hud_used?.screen_objects[HUD_MOB_CP13_STEALTH]?.update_appearance(UPDATE_ICON_STATE)

/mob/living/carbon/human/proc/disarm_cp13_demons()
	for(var/obj/item/clothing/gloves/cyberdeck/deck in contents)
		if(deck.selected_demon || deck.preparing_demon || deck.ready_demon)
			deck.selected_demon = null
			deck.clear_prepared_demon()

/mob/living/carbon/human/MiddleMouseDownOn(atom/A, params, atom/location = null)
	// CLOAK and FIGHT handle middle clicks themselves, outside the cyberdeck signals.
	if(istype(A, /atom/movable/screen/cp13_stealth) || istype(A, /atom/movable/screen/combattoggle/cp13))
		return COMSIG_MOB_CANCEL_CLICKON
	if(!cp13_sleight_mode || istype(A, /atom/movable/screen))
		return ..()
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, CTRL_CLICK) || LAZYACCESS(modifiers, ALT_CLICK) || (LAZYACCESS(modifiers, SHIFT_CLICK) && A == src))
		return ..()
	sleight_pressed = TRUE
	if(ishuman(A) && A != src)
		begin_cp13_sleight(A)
	else
		balloon_alert(src, "нужен другой человек")
	return COMSIG_MOB_CANCEL_CLICKON

/mob/living/carbon/human/MiddleMouseUpOn(atom/A, params, atom/location = null)
	if(sleight_pressed)
		sleight_pressed = FALSE
		sleight_attempt?.release()
		return COMSIG_MOB_CANCEL_CLICKON
	if(istype(A, /atom/movable/screen/cp13_stealth) || istype(A, /atom/movable/screen/combattoggle/cp13))
		return NONE
	return ..()

/mob/living/carbon/human/proc/begin_cp13_sleight(mob/living/carbon/human/target)
	if(!cp13_sleight_mode || sleight_attempt || QDELETED(target) || target == src)
		return FALSE
	if(!COOLDOWN_FINISHED(src, sleight_cooldown))
		balloon_alert(src, "слишком быстро")
		return FALSE
	if(get_active_held_item() || !has_hand_for_held_index(active_hand_index))
		balloon_alert(src, "освободите активную руку")
		return FALSE
	if(!can_perform_action(target, NEED_HANDS | BYPASS_ADJACENCY | FORBID_TELEKINESIS_REACH))
		return FALSE
	if(!HAS_TRAIT(src, TRAIT_CAN_STRIP))
		balloon_alert(src, "не получается обыскать")
		return FALSE
	sleight_attempt = new(src, target)
	if(!sleight_attempt.can_continue())
		balloon_alert(src, sleight_attempt.must_stop() ? "сначала остановитесь" : "не дотянуться")
		QDEL_NULL(sleight_attempt)
		return FALSE
	if(!sleight_attempt.start())
		QDEL_NULL(sleight_attempt)
		return FALSE
	return TRUE

/mob/living/carbon/human/proc/cp13_sleight_time(searching)
	var/speed = 1 + get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 5) / 100
	var/base_time = searching ? 0.8 SECONDS : (2 SECONDS - get_attribute_value(ATTRIBUTE_DEXTERITY) * 0.1 SECONDS)
	return max(0.3 SECONDS, base_time / speed)

/mob/living/carbon/human/proc/cp13_quick_theft_chance()
	return clamp(get_attribute_value(ATTRIBUTE_DEXTERITY) * 8 + cp13_vox_reflex_bonus(), 0, 100)

/// One short-lived attempt owns a single target, zone and (for theft) item.
/datum/cp13_sleight
	var/mob/living/carbon/human/thief
	var/mob/living/carbon/human/victim
	var/zone
	var/hand
	var/searching
	var/master
	var/search_rank
	var/obj/item/loot
	var/obj/item/container
	var/loot_slot
	var/ready_at
	var/base_notice

/datum/cp13_sleight/New(mob/living/carbon/human/user, mob/living/carbon/human/target)
	thief = user
	victim = target
	zone = user.zone_selected
	hand = user.active_hand_index
	searching = user.cp13_sleight_mode == CP13_SLEIGHT_SEARCH
	master = user.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 6)
	search_rank = user.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 1)
	..()

/datum/cp13_sleight/Destroy()
	if(thief?.sleight_attempt == src)
		thief.sleight_attempt = null
	thief = null
	victim = null
	loot = null
	container = null
	return ..()

/datum/cp13_sleight/proc/must_stop()
	return master < 2 && thief.last_move && thief.client && thief.client.move_delay >= world.time

/datum/cp13_sleight/proc/can_continue()
	if(QDELETED(thief) || QDELETED(victim) || !isturf(thief.loc) || !isturf(victim.loc) || thief.z != victim.z)
		return FALSE
	if(thief.active_hand_index != hand || thief.get_active_held_item() || !thief.has_hand_for_held_index(hand) || thief.incapacitated || HAS_TRAIT(thief, TRAIT_HANDS_BLOCKED) || !HAS_TRAIT(thief, TRAIT_CAN_STRIP))
		return FALSE
	if(must_stop())
		return FALSE
	var/distance = get_dist(thief, victim)
	if(distance <= 1)
		return thief.Adjacent(victim)
	return master >= 3 && distance == 2 && RangedReachCheck(thief, victim, 2)

/datum/cp13_sleight/proc/on_move()
	SIGNAL_HANDLER
	if(master < 2 || !can_continue())
		cancel()

/datum/cp13_sleight/proc/on_damage(mob/living/source, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		cancel()

/datum/cp13_sleight/proc/cancel()
	SIGNAL_HANDLER
	if(!QDELETED(thief))
		thief.balloon_alert(thief, "действие прервано")
	qdel(src)

/datum/cp13_sleight/proc/start()
	if(searching && !search_rank)
		thief.balloon_alert(thief, "нужен навык обыска")
		return FALSE
	if(!searching)
		scan_zone()
	base_notice = searching ? 15 : 50
	if(!searching && !container && loot && !(loot_slot & (ITEM_SLOT_LPOCKET | ITEM_SLOT_RPOCKET)))
		base_notice = loot_slot == ITEM_SLOT_HANDS ? 90 : 80
	var/speed = 1 + thief.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 5) / 100
	COOLDOWN_START(thief, sleight_cooldown, (searching ? 1 SECONDS : 4 SECONDS) / speed)
	thief.log_message("attempted [searching ? "search" : "theft"] on [key_name(victim)] ([zone])", LOG_ATTACK, color="red")
	victim.log_message("targeted by [key_name(thief)] for [searching ? "search" : "theft"] ([zone])", LOG_VICTIM, color="orange", log_globally=FALSE)
	if(victim.key && !victim.client && victim.stat <= SOFT_CRIT && LAZYLEN(victim.afk_thefts) < AFK_THEFT_MAX_MESSAGES)
		LAZYADD(victim.afk_thefts, list(list(thief.name, searching ? "пытался обыскать вас" : "пытался вас обокрасть", world.time)))
	if(check_observers())
		thief.balloon_alert(thief, "вас остановили")
		return FALSE
	if(!searching && !loot)
		thief.balloon_alert(thief, "не за что ухватиться")
		return FALSE
	RegisterSignals(thief, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MOB_SWAP_HANDS), PROC_REF(cancel))
	RegisterSignal(victim, COMSIG_QDELETING, PROC_REF(cancel))
	RegisterSignal(thief, COMSIG_MOB_AFTER_APPLY_DAMAGE, PROC_REF(on_damage))
	RegisterSignal(thief, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	RegisterSignal(victim, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	var/duration = thief.cp13_sleight_time(searching)
	ready_at = world.time + duration
	addtimer(CALLBACK(src, PROC_REF(finish)), duration)
	return TRUE

/datum/cp13_sleight/proc/release()
	if(!searching && master >= 1)
		finish(world.time < ready_at)

/datum/cp13_sleight/proc/finish(quick = FALSE)
	if(QDELETED(src))
		return
	if(!can_continue() || !thief.can_perform_action(victim, NEED_HANDS | BYPASS_ADJACENCY | FORBID_TELEKINESIS_REACH))
		cancel()
		return
	if(searching)
		scan_zone()
	else if(quick && !prob(thief.cp13_quick_theft_chance()))
		thief.balloon_alert(thief, "вещь выскользнула")
	else if(!take_loot())
		thief.balloon_alert(thief, "не удалось забрать")
	qdel(src)

/// Street thieves use the same timed action and witness checks as players, with
/// no fallback to footwear, nested storage, equipped cards or implant ports.
/datum/cp13_sleight/street/can_continue()
	if(!..())
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/npc = thief
	return istype(npc) && !npc.client && (npc.cyb_street_role == "looter" ? victim.stat == DEAD : (npc.cyb_street_role == "pickpocket" && victim.stat == CONSCIOUS))

/datum/cp13_sleight/street/zone_slots()
	return list(ITEM_SLOT_LPOCKET, ITEM_SLOT_RPOCKET)

/datum/cp13_sleight/street/eligible(obj/item/item)
	return ..() && !item.atom_storage && !istype(item, /obj/item/card/id)

/datum/cp13_sleight/street/Destroy()
	var/mob/living/carbon/human/cyberpunk_npc/npc = thief
	var/mob/living/carbon/human/target = victim
	. = ..()
	if(!QDELETED(npc) && !QDELETED(target) && (npc.cyb_street_role == "pickpocket" || npc.get_active_held_item()))
		addtimer(CALLBACK(npc, TYPE_PROC_REF(/mob/living/carbon/human/cyberpunk_npc, cyb_leave_scene), target), 1)

/// Sides share a pool. The same mapping drives the private search report and theft.
/datum/cp13_sleight/proc/zone_slots()
	switch(zone)
		if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND)
			return list(ITEM_SLOT_HANDS, ITEM_SLOT_GLOVES)
		if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
			return list(ITEM_SLOT_LPOCKET, ITEM_SLOT_RPOCKET, ITEM_SLOT_FEET)
		if(BODY_ZONE_HEAD)
			return list(ITEM_SLOT_HEAD)
		if(BODY_ZONE_PRECISE_EYES)
			return list(ITEM_SLOT_EYES)
		if(BODY_ZONE_PRECISE_EARS)
			return list(ITEM_SLOT_EARS)
		if(BODY_ZONE_PRECISE_MOUTH, BODY_ZONE_PRECISE_NOSE)
			return list(ITEM_SLOT_MASK)
		if(BODY_ZONE_PRECISE_NECK)
			return list(ITEM_SLOT_NECK)
		if(BODY_ZONE_CHEST)
			return list(ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT, ITEM_SLOT_BACK)
		if(BODY_ZONE_PRECISE_ABDOMEN)
			return list(ITEM_SLOT_OCLOTHING, ITEM_SLOT_SUITSTORE, ITEM_SLOT_ICLOTHING, ITEM_SLOT_PANTS)
		if(BODY_ZONE_PRECISE_GROIN)
			return list(ITEM_SLOT_BELT)
	return list()

/datum/cp13_sleight/proc/slot_label(slot)
	switch(slot)
		if(ITEM_SLOT_HANDS)
			return "В руках"
		if(ITEM_SLOT_LPOCKET)
			return "Левый карман"
		if(ITEM_SLOT_RPOCKET)
			return "Правый карман"
		if(ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT)
			return "На плече"
		if(ITEM_SLOT_BACK)
			return "За спиной"
		if(ITEM_SLOT_BELT)
			return "На поясе"
	return "Надето"

/datum/cp13_sleight/proc/required_search(slot)
	switch(slot)
		if(ITEM_SLOT_BELT)
			return 1
		if(ITEM_SLOT_OCLOTHING, ITEM_SLOT_SUITSTORE, ITEM_SLOT_ICLOTHING, ITEM_SLOT_PANTS)
			return 2
		if(ITEM_SLOT_BACK, ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT)
			return 3
	return 0

/datum/cp13_sleight/proc/eligible(obj/item/item)
	return !QDELETED(item) && !(item.item_flags & ABSTRACT) && !HAS_TRAIT(item, TRAIT_NO_STRIP) && !HAS_TRAIT(item, TRAIT_EXAMINE_SKIP) && !HAS_TRAIT(item, TRAIT_NODROP)

/datum/cp13_sleight/proc/covered_slots()
	return hidden_slots_to_inventory_slots(victim.obscured_slots | victim.covered_slots)

/// Only the physical media accessible at this neck port, never the implants themselves.
/datum/cp13_sleight/proc/neck_chips()
	var/list/chips = list()
	var/obj/item/organ/cyberimp/brain/neural_interface/port = victim.get_neural_interface()
	if(QDELETED(port) || port.owner != victim)
		return chips
	for(var/obj/item/cyberdemon_disk/shard in port)
		if(eligible(shard))
			chips += shard
	var/obj/item/organ/brain/brain = victim.get_organ_slot(ORGAN_SLOT_BRAIN)
	for(var/obj/item/skillchip/skill as anything in brain?.skillchips)
		if(eligible(skill) && skill.removable && skill.loc == brain)
			chips += skill
	var/obj/item/cyberspace_engram_chip/engram = port.engram_chip
	if(eligible(engram) && engram.loc == port && engram.host == victim && !engram.passenger && !engram.transferring)
		chips += engram
	return chips

/datum/cp13_sleight/proc/scan_zone()
	var/list/lines = list()
	var/list/loose = list()
	var/list/worn = list()
	var/covered = covered_slots()
	for(var/slot in zone_slots())
		if(covered & cp13_coverage_slot(slot))
			continue
		if(slot == ITEM_SLOT_NECK)
			for(var/obj/item/chip as anything in neck_chips())
				if(searching)
					lines += "В нейроинтерфейсе — [html_encode(chip.name)]"
				else
					loose[chip] = slot
		var/list/items = slot == ITEM_SLOT_HANDS ? victim.held_items : list(victim.get_item_by_slot(slot))
		for(var/obj/item/item in items)
			if(!eligible(item) || item.loc != victim)
				continue
			var/required = required_search(slot)
			var/datum/storage/storage = item.atom_storage
			if(searching)
				lines += "[slot_label(slot)] — [html_encode(item.name)]"
			if(required && storage)
				if(storage.locked || storage.real_location != item || (length(item.contents) && search_rank < required))
					continue
				for(var/obj/item/stored in item)
					if(!eligible(stored))
						continue
					if(searching)
						lines += "Внутри [item.declent_ru(GENITIVE)] — [html_encode(stored.name)]"
					else
						loose[stored] = slot
				// Never fall back to stealing a loaded container if its contents are protected.
				if(length(item.contents))
					continue
			if(slot & (ITEM_SLOT_POCKETS | ITEM_SLOT_HANDS | ITEM_SLOT_SUITSTORE))
				loose[item] = slot
			else
				worn[item] = slot
	if(searching)
		var/report = length(lines) ? jointext(lines, "<br>") : "Ничего не нащупали."
		to_chat(thief, span_notice("<b>Обыск — [html_encode(victim.name)]</b><br>[report]"))
		return
	var/list/pool = length(loose) ? loose : worn
	if(length(pool))
		loot = pick(pool)
		loot_slot = pool[loot]
		if(loot.loc != victim)
			// Skillchips live in the brain, but all neck media require the original port.
			container = loot_slot == ITEM_SLOT_NECK ? victim.get_neural_interface() : loot.loc

/datum/cp13_sleight/proc/take_loot()
	if(!eligible(loot) || (covered_slots() & cp13_coverage_slot(loot_slot)) || !thief.can_put_in_hand(loot, hand))
		return FALSE
	var/obj/item/equipped = container || loot
	var/from_port = loot_slot == ITEM_SLOT_NECK && container
	if(from_port)
		if(victim.get_neural_interface() != container || !(loot in neck_chips()))
			return FALSE
	else if(loot_slot == ITEM_SLOT_HANDS)
		if(!victim.is_holding(equipped))
			return FALSE
	else if(victim.get_item_by_slot(loot_slot) != equipped)
		return FALSE
	if(!loot.canStrip(thief, victim) || (SEND_SIGNAL(thief, COMSIG_TRY_STRIP, victim, loot) & COMPONENT_CANT_STRIP) || (SEND_SIGNAL(victim, COMSIG_BEING_STRIPPED, thief, loot) & COMPONENT_CANT_STRIP))
		return FALSE
	if(from_port)
		if(istype(loot, /obj/item/skillchip) && !victim.remove_skillchip(loot, silent = TRUE))
			return FALSE
		if(istype(loot, /obj/item/cyberspace_engram_chip))
			var/obj/item/cyberspace_engram_chip/engram = loot
			engram.disconnect_host(FALSE)
		loot.forceMove(get_turf(victim))
	else if(container)
		var/datum/storage/storage = container.atom_storage
		if(!eligible(container) || !storage || storage.locked || storage.real_location != container || loot.loc != container || search_rank < required_search(loot_slot))
			return FALSE
		// The sleight action already provided the removal delay and reach checks.
		if(!storage.attempt_remove(loot, get_turf(victim), silent = TRUE))
			return FALSE
	else
		if(loot.loc != victim)
			return FALSE
		if(required_search(loot_slot) && loot.atom_storage && (loot.atom_storage.locked || length(loot.contents)))
			return FALSE
		if(!loot.doStrip(thief, victim))
			return FALSE
	if(QDELETED(loot) || !thief.put_in_active_hand(loot))
		return FALSE
	loot.add_fingerprint(thief)
	victim.update_equipment_speed_mods()
	thief.log_message("stole [loot] from [key_name(victim)]", LOG_ATTACK, color="red")
	victim.log_message("lost [loot] to [key_name(thief)]", LOG_VICTIM, color="orange", log_globally=FALSE)
	to_chat(thief, span_notice("Вы стащили [loot.declent_ru(ACCUSATIVE)]."))
	if(!istype(loot, /obj/item/cigarette) || istype(loot, /obj/item/cigarette/cigar) || istype(loot, /obj/item/cigarette/pipe))
		thief.reward_character_check_experience(SKILL_THEFT, max(1, loot.w_class), FALSE, 1)
		if(thief.has_character_giga_perk(ATTRIBUTE_CHARISMA) && prob(thief.get_character_skill_level(SKILL_THEFT) * 20))
			thief.apply_cyberpunk_evasion_invisibility(5 SECONDS)
			to_chat(thief, span_notice("После кражи вы растворяетесь в толпе."))
	return TRUE

/// A nearby victim can feel contact even without sight. Only visual checks use the cloak.
/datum/cp13_sleight/proc/notice_chance(mob/living/carbon/human/observer)
	var/perception = observer.get_attribute_value(ATTRIBUTE_PERCEPTION) + (observer.combat_mode ? 5 : 0)
	var/chance = base_notice + 3 * (perception - 3 * thief.get_character_skill_level(SKILL_THEFT))
	chance -= thief.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 2)
	chance -= thief.cp13_vox_reflex_bonus()
	if(observer == victim)
		// in_code_fov treats every adjacent tile as visible. Use facing for near contact.
		var/bearing = get_dir(victim, thief)
		if(victim.is_blind() || victim.see_invisible < thief.invisibility)
			chance -= 15
		else if(bearing)
			if(bearing == victim.dir)
				chance += 25
			else if(bearing == turn(victim.dir, 180))
				chance -= 15
			else
				chance += 10
	else if(thief.stealth_mode)
		var/bonus = thief.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 3)
		chance -= round(30 * thief.chameleon / STEALTH_CHAMELEON_MAX * (1 + bonus / 100))
	return clamp(chance, 5, 95)

/datum/cp13_sleight/proc/can_resist()
	return victim.stat == CONSCIOUS && !victim.IsSleeping() && victim.body_position != LYING_DOWN && !victim.handcuffed && !victim.incapacitated

/datum/cp13_sleight/proc/check_observers()
	var/detected = FALSE
	if(victim.stat == CONSCIOUS && !victim.IsSleeping() && !victim.IsUnconscious() && prob(notice_chance(victim)))
		detected = can_resist()
		var/recognised = !victim.is_blind() && victim.see_invisible >= thief.invisibility && can_see(victim, thief, 2)
		var/who = recognised ? capitalize(thief.name) : "Кто-то"
		to_chat(victim, span_warning("[who] [searching ? "ощупывает ваши вещи" : "пытается у вас что-то украсть"]!"))
		if(recognised)
			alert_npc(victim)
	for(var/mob/living/carbon/human/witness in view(7, victim))
		if(witness == thief || witness == victim || witness.stat != CONSCIOUS || witness.IsSleeping())
			continue
		if(!witness.in_code_fov(thief) || witness.see_invisible < thief.invisibility || !can_see(witness, thief, 7) || !can_see(witness, victim, 7))
			continue
		if(!prob(notice_chance(witness)))
			continue
		to_chat(witness, span_warning("Вы замечаете, как [thief.name] [searching ? "ощупывает вещи" : "пытается стащить что-то у"] [victim.declent_ru(GENITIVE)]."))
		alert_npc(witness)
	return detected

/datum/cp13_sleight/proc/alert_npc(mob/living/carbon/human/cyberpunk_npc/npc)
	if(!istype(npc) || npc.client || !npc.ai_controller || !cyberpunk_city_staff_enabled())
		return
	var/datum/cyberpunk_city_staff_slot/staff = npc.cyberpunk_staff_slot
	var/reason = searching ? "тайный обыск" : "карманная кража"
	if(staff?.role == "police" || (staff?.role == "guard" && staff.corporation_id == cyberpunk_faction_of(victim)))
		if(cyb_staff_can_detain(npc, thief))
			npc.ai_controller.cyb_report_law_case(get_turf(victim), thief, reason, 2)
	else
		npc.ai_controller.cyberpunk_report_threat(thief, 1, reason)
