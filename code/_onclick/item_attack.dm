/**
 * THIS IS THE ROOT OF ALL EVIL (I mean the root of all item-on-atom interactions)
 *
 * Implementation details
 *
 * [obj/item/proc/base_item_interaction] handles all non-combat interactions of an item with an atom.
 * This calls [atom/proc/tool_act], among others.
 *
 * [obj/item/proc/pre_attack] is called before an attack is made, before we even check for block.
 * Use pre attack to cancel attacks early based on conditions ("You cant attack with this unless you're a pacifist!")
 * After pre-attack we go into [atom/proc/attackby] which is where individual atoms handle what happens when being hit
 * Objects use [obj/item/proc/attack_atom], mobs use [obj/item/proc/attack].
 * You GENERALLY should never override attack, like ever. (On-attack effects go in afterattack)
 * Regardless, we go BACK to the atom to call [atom/proc/attacked_by], which is where the damage is actually applied.
 * Finally we call [obj/item/proc/afterattack] after damage is dealt, to handle special item interacts after an attack occurs.
 * Use afterattack for stuff like "My stick stuns when it hits people".
 *
 * Arguments
 * * mob/living/user - The mob using src on something
 * * atom/target - The atom being clicked on with src
 * * list/modifiers - click params such as alt/shift and x/y, etc
 * * list/attack_modifiers - attack modifiers such as force, damage type, etc. Only used in attacks
 */
/obj/item/proc/melee_attack_chain(mob/user, atom/target, list/modifiers, list/attack_modifiers = list())
	//Proxy replaces src cause it returns an atom that will attack the target on our behalf
	var/obj/item/source_atom = get_proxy_attacker_for(target, user)
	if(source_atom != src) //if we are someone else then call that attack chain else we can proceed with the usual stuff
		return source_atom.melee_attack_chain(user, target, modifiers, attack_modifiers)

	var/mob/living/carbon/carbon_user = iscarbon(user) ? user : null
	var/mob/living/living_user = isliving(user) ? user : null
	var/is_right_clicking = LAZYACCESS(modifiers, RIGHT_CLICK) && !(living_user?.combat_mode && LAZYACCESS(modifiers, "cyberpunk_combat_intent"))
	if(carbon_user?.handle_active_hand_medical_pain())
		return TRUE

	var/item_interact_result = target.base_item_interaction(user, src, modifiers)
	if(item_interact_result & ITEM_INTERACT_SUCCESS)
		return TRUE
	if(item_interact_result & ITEM_INTERACT_BLOCKING)
		return FALSE

	// At this point it means we're not doing a non-combat interaction so let's just try to bash it
	if(living_user?.combat_mode)
		apply_cyberpunk_combat_intent(living_user, modifiers, attack_modifiers)
		apply_cyberpunk_charged_intent(living_user, modifiers, attack_modifiers)

	var/pre_attack_result
	if (is_right_clicking)
		switch (pre_attack_secondary(target, user, modifiers, attack_modifiers))
			if (SECONDARY_ATTACK_CALL_NORMAL)
				pre_attack_result = pre_attack(target, user, modifiers, attack_modifiers)
			if (SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
				return TRUE
			if (SECONDARY_ATTACK_CONTINUE_CHAIN)
				EMPTY_BLOCK_GUARD // Normal behavior
			else
				CRASH("pre_attack_secondary must return an SECONDARY_ATTACK_* define, please consult code/__DEFINES/combat.dm")
	else
		pre_attack_result = pre_attack(target, user, modifiers, attack_modifiers)

	if(pre_attack_result)
		return TRUE

	// At this point the attack is really about to happen
	living_user?.spend_stamina(STAMINA_COST_ATTACK, "attack", TRUE)
	if(living_user && LAZYACCESS(modifiers, "cyberpunk_defense_break"))
		living_user.spend_stamina(STAMINA_COST_ATTACK, "attack", TRUE)

	var/attackby_result
	if (is_right_clicking)
		switch (target.attackby_secondary(src, user, modifiers, attack_modifiers))
			if (SECONDARY_ATTACK_CALL_NORMAL)
				attackby_result = target.attackby(src, user, modifiers, attack_modifiers)
			if (SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
				return TRUE
			if (SECONDARY_ATTACK_CONTINUE_CHAIN)
				EMPTY_BLOCK_GUARD // Normal behavior
			else
				CRASH("attackby_secondary must return an SECONDARY_ATTACK_* define, please consult code/__DEFINES/combat.dm")
	else
		attackby_result = target.attackby(src, user, modifiers, attack_modifiers)

	if (attackby_result)
		// This means the attack failed or was handled for whatever reason
		return TRUE

	// At this point it means the attack was "successful", or at least unhandled, in some way
	// This can mean nothing happened, this can mean the target took damage, etc.

	if(user.client && isitem(target))
		if(isnull(user.get_inactive_held_item() && living_user?.num_hands > 1))
			SStutorials.suggest_tutorial(user, /datum/tutorial/switch_hands, modifiers)
		else
			SStutorials.suggest_tutorial(user, /datum/tutorial/drop, modifiers)

	return TRUE

/// Called when the item is in the active hand, and clicked; alternately, there is an 'activate held object' verb or you can hit pagedown.
/obj/item/proc/attack_self(mob/user, modifiers)
	if(SEND_SIGNAL(src, COMSIG_ITEM_ATTACK_SELF, user) & COMPONENT_CANCEL_ATTACK_CHAIN)
		return TRUE
	var/mob/living/living_user = user
	interact(user)
	if(istype(living_user))
		apply_cyberpunk_style_action_status(living_user)

/// Called when the item is in the active hand, and right-clicked. Intended for alternate or opposite functions, such as lowering reagent transfer amount. At the moment, there is no verb or hotkey.
/obj/item/proc/attack_self_secondary(mob/user, modifiers)
	if(SEND_SIGNAL(src, COMSIG_ITEM_ATTACK_SELF_SECONDARY, user) & COMPONENT_CANCEL_ATTACK_CHAIN)
		return TRUE
	if(isliving(user))
		var/mob/living/living_user = user
		apply_cyberpunk_style_action_status(living_user)

/**
 * Called on the item before it hits something
 *
 * Arguments:
 * * atom/target - The atom about to be hit
 * * mob/living/user - The mob doing the htting
 * * list/modifiers - click params such as alt/shift etc
 * * attack_modifiers - attack modifiers such as force, damage type, etc

 * See: [/obj/item/proc/melee_attack_chain]
 */
/obj/item/proc/pre_attack(atom/target, mob/living/user, list/modifiers, list/attack_modifiers) //do stuff before attackby!
	var/signal_result = SEND_SIGNAL(src, COMSIG_ITEM_PRE_ATTACK, target, user, modifiers, attack_modifiers) | SEND_SIGNAL(user, COMSIG_USER_PRE_ITEM_ATTACK, src, target, modifiers, attack_modifiers)
	if(signal_result & COMPONENT_CANCEL_ATTACK_CHAIN)
		return TRUE
	if(!can_use_cyberpunk_weapon(user))
		return TRUE
	return FALSE //return TRUE to avoid calling attackby after this proc does stuff

/**
 * Called on the item before it hits something, when right clicking.
 *
 * Arguments:
 * * atom/target - The atom about to be hit
 * * mob/living/user - The mob doing the htting
 * * list/modifiers - click params such as alt/shift etc
 * * list/attack_modifiers - attack modifiers such as force, damage type, etc
 *
 * See: [/obj/item/proc/melee_attack_chain]
 */
/obj/item/proc/pre_attack_secondary(atom/target, mob/living/user, list/modifiers, list/attack_modifiers)
	var/signal_result = SEND_SIGNAL(src, COMSIG_ITEM_PRE_ATTACK_SECONDARY, target, user, modifiers, attack_modifiers) | SEND_SIGNAL(user, COMSIG_USER_PRE_ITEM_ATTACK_SECONDARY, src, target, modifiers, attack_modifiers)

	if(signal_result & COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN)
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	if(signal_result & COMPONENT_SECONDARY_CONTINUE_ATTACK_CHAIN)
		return SECONDARY_ATTACK_CONTINUE_CHAIN

	return SECONDARY_ATTACK_CALL_NORMAL

/**
 * Called on an object being hit by an item
 *
 * Arguments:
 * * obj/item/attacking_item - The item hitting this atom
 * * mob/user - The wielder of this item
 * * list/modifiers - click params such as alt/shift etc
 * * list/attack_modifiers - attack modifiers such as force, damage type, etc
 *
 * See: [/obj/item/proc/melee_attack_chain]
 */
/atom/proc/attackby(obj/item/attacking_item, mob/user, list/modifiers, list/attack_modifiers)
	if(SEND_SIGNAL(src, COMSIG_ATOM_ATTACKBY, attacking_item, user, modifiers, attack_modifiers) & COMPONENT_NO_AFTERATTACK)
		return TRUE
	return FALSE

/**
 * Called on an object being right-clicked on by an item
 *
 * Arguments:
 * * obj/item/weapon - The item hitting this atom
 * * mob/user - The wielder of this item
 * * list/modifiers - click params such as alt/shift etc
 * * list/attack_modifiers - attack modifiers such as force, damage type, etc
 *
 * See: [/obj/item/proc/melee_attack_chain]
 */
/atom/proc/attackby_secondary(obj/item/weapon, mob/user, list/modifiers, list/attack_modifiers)
	var/signal_result = SEND_SIGNAL(src, COMSIG_ATOM_ATTACKBY_SECONDARY, weapon, user, modifiers, attack_modifiers)

	if(signal_result & COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN)
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	if(signal_result & COMPONENT_SECONDARY_CONTINUE_ATTACK_CHAIN)
		return SECONDARY_ATTACK_CONTINUE_CHAIN

	return SECONDARY_ATTACK_CALL_NORMAL

/obj/attackby(obj/item/attacking_item, mob/user, list/modifiers, list/attack_modifiers)
	if(..())
		return TRUE
	if(!(obj_flags & CAN_BE_HIT))
		return FALSE
	return attacking_item.attack_atom(src, user, modifiers, attack_modifiers)

/mob/living/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(user.combat_mode)
		return NONE

	if(HAS_TRAIT(src, TRAIT_READY_TO_OPERATE))
		var/surgery_ret = user.perform_surgery(src, tool, LAZYACCESS(modifiers, RIGHT_CLICK))
		if(surgery_ret)
			return surgery_ret

	if(src == user)
		var/manual_cauterization = try_manual_cauterize(tool)
		if(manual_cauterization & ITEM_INTERACT_ANY_BLOCKER)
			return manual_cauterization

	return NONE

/mob/living/attackby(obj/item/attacking_item, mob/living/user, list/modifiers, list/attack_modifiers)
	if(..())
		return TRUE
	//CYBERPUNK BUILD - rebuild and delete before release
	user.changeNext_move(attacking_item.attack_speed * user.get_cyberpunk_weapon_cooldown_multiplier(attacking_item))
	//CYBERPUNK BUILD - rebuild and delete before release
	return attacking_item.attack(src, user, modifiers, attack_modifiers)

/mob/living/attackby_secondary(obj/item/weapon, mob/living/user, list/modifiers, list/attack_modifiers)
	var/result = weapon.attack_secondary(src, user, modifiers, attack_modifiers)

	// Normal attackby updates click cooldown, so we have to make up for it
	if (result != SECONDARY_ATTACK_CALL_NORMAL)
		//CYBERPUNK BUILD - rebuild and delete before release
		if(weapon.secondary_attack_speed)
			user.changeNext_move(weapon.secondary_attack_speed * user.get_cyberpunk_weapon_cooldown_multiplier(weapon))
		else
			user.changeNext_move(weapon.attack_speed * user.get_cyberpunk_weapon_cooldown_multiplier(weapon))
		//CYBERPUNK BUILD - rebuild and delete before release

	return result

/**
 * Called from [/mob/living/proc/attackby]
 *
 * Arguments:
 * * mob/living/target_mob - The mob being hit by this item
 * * mob/living/user - The mob hitting with this item
 * * modifiers - click modifiers such as alt/shift or x/y
 * * attack_modifiers - attack modifiers such as force, damage type, etc
 */
/obj/item/proc/attack(mob/living/target_mob, mob/living/user, list/modifiers, list/attack_modifiers)
	var/signal_return = SEND_SIGNAL(src, COMSIG_ITEM_ATTACK, target_mob, user, modifiers, attack_modifiers) || SEND_SIGNAL(user, COMSIG_MOB_ITEM_ATTACK, target_mob, user, modifiers, attack_modifiers)
	if(signal_return & COMPONENT_CANCEL_ATTACK_CHAIN)
		return TRUE
	if(signal_return & COMPONENT_SKIP_ATTACK)
		return FALSE

	if(item_flags & NOBLUDGEON)
		return FALSE

	var/final_force = CALCULATE_FORCE(src, attack_modifiers)
	if(damtype != STAMINA && final_force && HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("Вы не хотите причинять вред другим живым существам!"))
		return FALSE

	if(!LAZYACCESS(attack_modifiers, SILENCE_HITSOUND))
		if(!final_force && !HAS_TRAIT(src, TRAIT_CUSTOM_TAP_SOUND))
			playsound(src, 'sound/items/weapons/tap.ogg', get_clamped_volume(), TRUE, -1)
		else if(hitsound)
			playsound(src, hitsound, get_clamped_volume(), TRUE, extrarange = stealthy_audio ? SILENCED_SOUND_EXTRARANGE : -1, falloff_distance = 0)

	target_mob.lastattacker = user.real_name
	target_mob.lastattackerckey = user.ckey

	if(final_force && target_mob == user && user.client)
		user.client.give_award(/datum/award/achievement/misc/selfouch, user)

	//CYBERPUNK BUILD - rebuild and delete before release
	if(final_force > 0)
		apply_cyberpunk_manufacturer_melee_pre(user, modifiers, attack_modifiers)
		final_force = CALCULATE_FORCE(src, attack_modifiers)
	//CYBERPUNK BUILD - rebuild and delete before release

	if(get(src, /mob/living) == user) // telekinesis.
		user.do_attack_animation(target_mob)
	var/health_before_hit = target_mob.health
	if(target_mob.attacked_by(src, user, modifiers, attack_modifiers) == ATTACK_FAILED)
		return TRUE
	//CYBERPUNK BUILD - rebuild and delete before release
	if(final_force > 0)
		apply_cyberpunk_active_wear(user, target_mob)
		if(target_mob.health < health_before_hit && damtype != STAMINA)
			target_mob.cyb_staff_injured_by(user)
		cyberpunk_city_witness_event("нападение", target_mob, user, target_mob, wounded = target_mob.health < health_before_hit && damtype != STAMINA)
		apply_cyberpunk_style_action_status(user)
		apply_cyberpunk_melee_module_effects(target_mob, user)
		apply_cyberpunk_manufacturer_melee_post(target_mob, user, final_force)
	//CYBERPUNK BUILD - rebuild and delete before release

	SEND_SIGNAL(src, COMSIG_ITEM_AFTERATTACK, target_mob, user, modifiers, attack_modifiers)
	SEND_SIGNAL(target_mob, COMSIG_ATOM_AFTER_ATTACKEDBY, src, user, modifiers, attack_modifiers)
	afterattack(target_mob, user, modifiers, attack_modifiers)
	if(final_force > 0)
		log_combat(user, target_mob, "attacked", src.name, "(COMBAT MODE: [uppertext(user.combat_mode)]) (DAMTYPE: [uppertext(damtype)])")
	add_fingerprint(user)
	return FALSE // unhandled

/// The equivalent of [/obj/item/proc/attack] but for alternate attacks, AKA right clicking
/obj/item/proc/attack_secondary(mob/living/victim, mob/living/user, list/modifiers, list/attack_modifiers)
	var/signal_result = SEND_SIGNAL(src, COMSIG_ITEM_ATTACK_SECONDARY, victim, user, modifiers, attack_modifiers)

	if(signal_result & COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN)
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	if(signal_result & COMPONENT_SECONDARY_CONTINUE_ATTACK_CHAIN)
		return SECONDARY_ATTACK_CONTINUE_CHAIN

	return SECONDARY_ATTACK_CALL_NORMAL

/obj/item/proc/apply_cyberpunk_combat_intent(mob/living/user, list/modifiers, list/attack_modifiers)
	var/combat_intent = LAZYACCESS(modifiers, "cyberpunk_combat_intent")
	if(!combat_intent)
		return FALSE
	switch(combat_intent)
		if("stab")
			MODIFY_ATTACK_FORCE_MULTIPLIER(attack_modifiers, 1.05)
			modifiers["cyberpunk_damage_profile"] = list(BODYPART_DAMAGE_PIERCE = 1)
			modifiers["cyberpunk_attack_verb_continuous"] = "stabs"
			modifiers["cyberpunk_attack_verb_simple"] = "stab"
		if("slash")
			MODIFY_ATTACK_FORCE_MULTIPLIER(attack_modifiers, 1.02)
			modifiers["cyberpunk_damage_profile"] = list(BODYPART_DAMAGE_SLASH = 1)
			modifiers["cyberpunk_attack_verb_continuous"] = "slashes"
			modifiers["cyberpunk_attack_verb_simple"] = "slash"
	return TRUE

/obj/item/proc/apply_cyberpunk_charged_intent(mob/living/user, list/modifiers, list/attack_modifiers)
	var/charged_intent = LAZYACCESS(modifiers, "cyberpunk_charged_intent")
	if(!charged_intent)
		return FALSE
	if(charged_intent == "kick")
		return FALSE
	var/damage_multiplier = 1.15 * user.get_cyberpunk_charged_intent_damage_multiplier(src)
	MODIFY_ATTACK_FORCE_MULTIPLIER(attack_modifiers, damage_multiplier)
	switch(charged_intent)
		if("pierce")
			modifiers["cyberpunk_damage_profile"] = list(BODYPART_DAMAGE_PIERCE = 1)
			modifiers["cyberpunk_attack_verb_continuous"] = "pierces"
			modifiers["cyberpunk_attack_verb_simple"] = "pierce"
		if("chop")
			modifiers["cyberpunk_damage_profile"] = list(BODYPART_DAMAGE_SLASH = 1)
			modifiers["cyberpunk_attack_verb_continuous"] = "chops"
			modifiers["cyberpunk_attack_verb_simple"] = "chop"
	user.spend_stamina(STAMINA_COST_ATTACK, "attack", TRUE)
	user.balloon_alert(user, charged_intent)
	return TRUE

/// The equivalent of the standard version of [/obj/item/proc/attack] but for non mob targets.
/obj/item/proc/attack_atom(atom/attacked_atom, mob/living/user, list/modifiers, list/attack_modifiers)
	var/signal_return = SEND_SIGNAL(src, COMSIG_ITEM_ATTACK_ATOM, attacked_atom, user, modifiers, attack_modifiers) | SEND_SIGNAL(user, COMSIG_LIVING_ATTACK_ATOM, attacked_atom, modifiers, attack_modifiers)
	if(signal_return & COMPONENT_SKIP_ATTACK)
		return TRUE
	if(signal_return & COMPONENT_CANCEL_ATTACK_CHAIN)
		return FALSE
	if(item_flags & NOBLUDGEON)
		return FALSE
	//CYBERPUNK BUILD - rebuild and delete before release
	user.changeNext_move(attack_speed * user.get_cyberpunk_weapon_cooldown_multiplier(src))
	//CYBERPUNK BUILD - rebuild and delete before release
	if(get(src, /mob/living) == user) // telekinesis.
		user.do_attack_animation(attacked_atom)
	if(attacked_atom.attacked_by(src, user, modifiers, attack_modifiers) == ATTACK_FAILED)
		return TRUE
	//CYBERPUNK BUILD - rebuild and delete before release
	if(force > 0)
		apply_cyberpunk_active_wear(user, attacked_atom)
		apply_cyberpunk_style_action_status(user)
	//CYBERPUNK BUILD - rebuild and delete before release
	SEND_SIGNAL(src, COMSIG_ITEM_AFTERATTACK, attacked_atom, user, modifiers, attack_modifiers)
	SEND_SIGNAL(attacked_atom, COMSIG_ATOM_AFTER_ATTACKEDBY, src, user, modifiers, attack_modifiers)
	afterattack(attacked_atom, user, modifiers, attack_modifiers)
	return FALSE // unhandled

/// Called from [/obj/item/proc/attack_atom] and [/obj/item/proc/attack] if the attack succeeds
/atom/proc/attacked_by(obj/item/attacking_item, mob/living/user, list/modifiers, list/attack_modifiers)
	if(!uses_integrity)
		stack_trace("attacked_by() was called on an object that doesn't use integrity!")
		return ATTACK_FAILED

	var/final_force = CALCULATE_FORCE(attacking_item, attack_modifiers)
	//CYBERPUNK BUILD - rebuild and delete before release
	final_force *= user.get_cyberpunk_weapon_damage_multiplier(attacking_item)
	//CYBERPUNK BUILD - rebuild and delete before release
	if(final_force <= 0)
		return 0

	var/damage = take_damage(final_force, attacking_item.damtype, MELEE, 1, get_dir(src, user))
	//only witnesses close by and the victim see a hit message.
	user.visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] ударяет [declent_ru(ACCUSATIVE)] с помощью [attacking_item.declent_ru(GENITIVE)][damage ? "." : ", не оставляя следов!"]"), \
		span_danger("Вы ударяете [declent_ru(ACCUSATIVE)] с помощью [attacking_item.declent_ru(GENITIVE)][damage ? "." : ", не оставляя следов!"]"), null, COMBAT_MESSAGE_RANGE)
	log_combat(user, src, "attacked", attacking_item)
	return damage

/area/attacked_by(obj/item/attacking_item, mob/living/user, list/modifiers, list/attack_modifiers)
	stack_trace("areas are NOT supposed to have attacked_by() called on them!")
	return ATTACK_FAILED

/mob/living/attacked_by(obj/item/attacking_item, mob/living/user, list/modifiers, list/attack_modifiers)

	var/targeting = user.zone_selected
	var/charged_intent = LAZYACCESS(modifiers, "cyberpunk_charged_intent")
	if(user != src)
		var/followup = charged_intent ? 0 : user.consume_cyberpunk_precise_followup()
		targeting = user.resolve_cyberpunk_precise_attack_zone(src, user.zone_selected, user.get_cyberpunk_melee_precision_accuracy(attacking_item))
		if(!targeting && followup && prob(followup))
			targeting = user.zone_selected
	if(!targeting)
		user.visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] misses [declent_ru(ACCUSATIVE)] with [attacking_item.declent_ru(INSTRUMENTAL)]!"), span_warning("You miss [declent_ru(ACCUSATIVE)] with [attacking_item.declent_ru(INSTRUMENTAL)]!"), null, COMBAT_MESSAGE_RANGE)
		log_combat(user, src, "missed", attacking_item)
		return ATTACK_FAILED
	var/targeting_body_zone = check_zone(targeting)
	var/targeting_human_readable = parse_zone_with_bodypart(targeting, declent = ACCUSATIVE)

	if(!LAZYACCESS(attack_modifiers, SILENCE_DEFAULT_MESSAGES))
		send_item_attack_message(attacking_item, user, targeting_human_readable, targeting_body_zone, modifiers)

	var/combat_intent = LAZYACCESS(modifiers, "cyberpunk_combat_intent")
	var/defense_break = LAZYACCESS(modifiers, "cyberpunk_defense_break")
	var/effective_armour_penetration = attacking_item.armour_penetration
	if(combat_intent == "stab")
		effective_armour_penetration += 10
	if(charged_intent == "pierce")
		effective_armour_penetration += 25
	effective_armour_penetration += LAZYACCESS(modifiers, "cyberpunk_manufacturer_armor_penetration") || 0

	// Blunt and cutting components share one melee roll and one implant charge.
	var/list/forced_damage_profile = LAZYACCESS(modifiers, "cyberpunk_damage_profile")
	var/list/cyberpunk_damage_entries = forced_damage_profile || attacking_item.get_cyberpunk_damage_entries()
	var/blunt_weight = cyberpunk_damage_entries[BODYPART_DAMAGE_BLUNT] || 0
	var/melee_weight = blunt_weight + (cyberpunk_damage_entries[BODYPART_DAMAGE_SLASH] || 0)
	var/armor_block = min(run_armor_check(
			def_zone = targeting,
			attack_flag = MELEE,
			blunt_fraction = melee_weight ? blunt_weight / melee_weight : 0,
			absorb_text = span_notice("Ваша броня защитила вашу [targeting_human_readable]!"),
			soften_text = span_warning("Ваша броня смягчила удар, нанесенный в вашу [targeting_human_readable]!"),
			armour_penetration = effective_armour_penetration,
			weak_against_armour = attacking_item.weak_against_armour,
		), ARMOR_MAX_BLOCK)

	var/final_force = CALCULATE_FORCE(attacking_item, attack_modifiers)
	var/weakness_critical = user.roll_cyberpunk_weakness_critical(src)
	if(weakness_critical)
		final_force *= user.get_cyberpunk_weakness_critical_damage_multiplier()
		if(prob(user.get_cyberpunk_weakness_armor_ignore_chance()))
			armor_block = 0
	final_force *= user.get_cyberpunk_weapon_damage_multiplier(attacking_item)
	if(mob_biotypes & (MOB_ROBOTIC|MOB_MINERAL|MOB_SKELETAL)) // this should probably check hit bodypart for humanoids
		final_force *= attacking_item.get_demolition_modifier(src)
	if(user != src)
		final_force *= get_rear_attack_multiplier(user)
		final_force *= user.get_stealth_damage_multiplier()

	var/wounding = attacking_item.wound_bonus
	if(weakness_critical)
		wounding += 20
	if(combat_intent == "slash")
		wounding += 5
	if(charged_intent == "chop")
		wounding += 15
	if((attacking_item.item_flags & SURGICAL_TOOL) && !user.combat_mode && HAS_TRAIT(user, TRAIT_READY_TO_OPERATE))
		wounding = CANT_WOUND

	if(user != src)
		// This doesn't factor in armor, or most damage modifiers (physiology). Your mileage may vary
		if(check_block(attacking_item, final_force, "[attacking_item.declent_ru(ACCUSATIVE)]", MELEE_ATTACK, effective_armour_penetration, attacking_item.damtype, defense_break))
			return ATTACK_FAILED

	SEND_SIGNAL(attacking_item, COMSIG_ITEM_ATTACK_ZONE, src, user, targeting)

	if(final_force <= 0)
		return 0

	if(ishuman(src) || client) // istype(src) is kinda bad, but it's to avoid spamming the blackbox
		SSblackbox.record_feedback("nested tally", "item_used_for_combat", 1, list("[attacking_item.force]", "[attacking_item.type]"))
		SSblackbox.record_feedback("tally", "zone_targeted", 1, user.zone_selected)

	var/damage_done = 0
	var/target_was_alive = stat != DEAD
	//CYBERPUNK BUILD - rebuild and delete before release
	if(length(forced_damage_profile) || length(attacking_item.cyberpunk_damage_profile) || length(cyberpunk_damage_entries) > 1 || LAZYACCESS(cyberpunk_damage_entries, BODYPART_DAMAGE_HEAT) || LAZYACCESS(cyberpunk_damage_entries, BODYPART_DAMAGE_COLD) || LAZYACCESS(cyberpunk_damage_entries, BODYPART_DAMAGE_ACID))
		var/total_weight = 0
		for(var/damage_key in cyberpunk_damage_entries)
			total_weight += cyberpunk_damage_entries[damage_key]
		for(var/damage_key in cyberpunk_damage_entries)
			var/damage_weight = cyberpunk_damage_entries[damage_key]
			if(damage_weight <= 0 || total_weight <= 0)
				continue
			var/partial_force = final_force * (damage_weight / total_weight)
			var/partial_damage_type = attacking_item.get_cyberpunk_damage_type(damage_key)
			var/partial_armor_flag = attacking_item.get_cyberpunk_damage_armor_flag(damage_key)
			var/partial_armor_block = partial_armor_flag == MELEE ? armor_block : min(run_armor_check(def_zone = targeting, attack_flag = partial_armor_flag, armour_penetration = effective_armour_penetration, silent = TRUE), ARMOR_MAX_BLOCK)
			var/partial_damage_done = apply_damage(
				damage = partial_force,
				damagetype = partial_damage_type,
				def_zone = targeting,
				blocked = partial_armor_block,
				wound_bonus = wounding,
				exposed_wound_bonus = attacking_item.exposed_wound_bonus,
				sharpness = attacking_item.get_cyberpunk_damage_sharpness(damage_key),
				attack_direction = get_dir(user, src),
				attacking_item = attacking_item,
				precise_zone = targeting,
				brute_type = attacking_item.get_cyberpunk_damage_brute_type(damage_key),
				burn_type = attacking_item.get_cyberpunk_damage_burn_type(damage_key),
			)
			damage_done += partial_damage_done
			if(partial_damage_done > 0)
				apply_cyberpunk_heavy_weapon_armor_effects(
					user,
					attacking_item,
					targeting_body_zone,
					partial_armor_flag,
					effective_armour_penetration,
					partial_damage_type,
					attacking_item.get_cyberpunk_damage_sharpness(damage_key),
					attacking_item.get_cyberpunk_damage_brute_type(damage_key),
					attacking_item.get_cyberpunk_damage_burn_type(damage_key),
				)
	else
		damage_done = apply_damage(
			damage = final_force,
			damagetype = attacking_item.damtype,
			def_zone = targeting,
			blocked = armor_block,
			wound_bonus = wounding,
			exposed_wound_bonus = attacking_item.exposed_wound_bonus,
			sharpness = attacking_item.get_sharpness(),
			attack_direction = get_dir(user, src),
			attacking_item = attacking_item,
			precise_zone = targeting,
		)
		if(damage_done > 0)
			apply_cyberpunk_heavy_weapon_armor_effects(user, attacking_item, targeting_body_zone, MELEE, effective_armour_penetration, attacking_item.damtype, attacking_item.get_sharpness())
	//CYBERPUNK BUILD - rebuild and delete before release

	attack_effects(damage_done, targeting_body_zone, armor_block, attacking_item, user)
	if(weakness_critical && damage_done > 0)
		user.apply_cyberpunk_weakness_critical_effects(src)
	if(damage_done > 0 && user != src)
		if(target_was_alive)
			user.reward_cyberpunk_weapon_hit_experience(attacking_item, damage_done)
		user.try_cyberpunk_giga_perception_blind(src, SKILL_PRECISE_WEAPON)
		if(user.roll_cyberpunk_weapon_free_repeat(attacking_item))
			user.changeNext_move(0)
		if(target_was_alive && charged_intent)
			user.prime_cyberpunk_precise_followup()
		if(targeting in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND) && user.can_cyberpunk_precise_weapon_disarm(attacking_item, charged_intent))
			var/obj/item/held_item = get_active_held_item()
			if(held_item && dropItemToGround(held_item))
				visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] роняет [held_item.declent_ru(ACCUSATIVE)]!"),
					span_warning("Вы роняете [held_item.declent_ru(ACCUSATIVE)]!"), null, COMBAT_MESSAGE_RANGE)
		remember_cyberpunk_style_attacker(user)
		apply_cyberpunk_style_counterattack_disorient(user)
	if(user != src)
		user.reveal_from_stealth_attack()

	return damage_done

/**
 * Called when we take damage, used to cause effects such as a blood splatter.
 *
 * Return TRUE if an effect was done, FALSE otherwise.
 */
/mob/living/proc/attack_effects(damage_done, hit_zone, armor_block, obj/item/attacking_item, mob/living/attacker)
	if(damage_done <= 0 || attacking_item.damtype != BRUTE || !prob(25 + damage_done * 2))
		return FALSE

	attacking_item.add_mob_blood(src)
	add_splatter_floor(get_turf(src))
	if(get_dist(attacker, src) > 1)
		return TRUE

	if(!ishuman(attacker))
		attacker.add_mob_blood(src)
		return TRUE

	var/bloodied_things = ITEM_SLOT_GLOVES
	if(damage_done >= 20 || (damage_done >= 15 && prob(25)))
		bloodied_things |= ITEM_SLOT_ICLOTHING|ITEM_SLOT_OCLOTHING
		if(prob(33) && damage_done >= 10)
			bloodied_things |= ITEM_SLOT_FEET
		if(prob(33) && damage_done >= 24) // fireaxe damage, because heeeeere's johnny
			bloodied_things |= ITEM_SLOT_MASK
		if(prob(33) && damage_done >= 30) // esword damage
			bloodied_things |= ITEM_SLOT_HEAD

	var/mob/living/carbon/human/human_attacker = attacker
	human_attacker.add_blood_DNA_to_items(get_blood_dna_list(), bloodied_things)
	return TRUE

/mob/living/carbon/attack_effects(damage_done, hit_zone, armor_block, obj/item/attacking_item, mob/living/attacker)
	var/obj/item/bodypart/hit_bodypart = get_bodypart(hit_zone) || get_bodypart()
	if(!hit_bodypart.can_bleed())
		return FALSE

	return ..()

/mob/living/carbon/human/attack_effects(damage_done, hit_zone, armor_block, obj/item/attacking_item, mob/living/attacker)
	. = ..()
	switch(hit_zone)
		if(BODY_ZONE_HEAD)
			if(.)
				var/bloodied_things = ITEM_SLOT_MASK|ITEM_SLOT_HEAD
				if(prob(33))
					bloodied_things |= ITEM_SLOT_EYES
				add_blood_DNA_to_items(get_blood_dna_list(), bloodied_things)

			if(!attacking_item.get_sharpness() && !HAS_TRAIT(src, TRAIT_HEAD_INJURY_BLOCKED) && attacking_item.damtype == BRUTE)
				if(prob(damage_done))
					adjust_organ_loss(ORGAN_SLOT_BRAIN, 20)
					if(stat == CONSCIOUS)
						visible_message(
							span_danger("[capitalize(declent_ru(NOMINATIVE))] лишается чувств!"),
							span_userdanger("Вы лишаетесь чувств!"),
						)
						set_confusion_if_lower(20 SECONDS)
						adjust_eye_blur(20 SECONDS)
					if(prob(10))
						gain_trauma(/datum/brain_trauma/mild/concussion)
				else
					adjust_organ_loss(ORGAN_SLOT_BRAIN, damage_done * 0.2)

				// rev deconversion through blunt trauma.
				// this can be signalized to the rev datum
				if(mind && stat == CONSCIOUS && src != attacker && prob(damage_done + ((100 - health) * 0.5)))
					var/datum/antagonist/rev/rev = mind.has_antag_datum(/datum/antagonist/rev)
					rev?.remove_revolutionary(attacker)

		if(BODY_ZONE_CHEST)
			if(.)
				add_blood_DNA_to_items(get_blood_dna_list(), ITEM_SLOT_ICLOTHING|ITEM_SLOT_OCLOTHING)

			if(stat == CONSCIOUS && !attacking_item.get_sharpness() && !HAS_TRAIT(src, TRAIT_BRAWLING_KNOCKDOWN_BLOCKED) && attacking_item.damtype == BRUTE)
				if(prob(damage_done))
					visible_message(
						span_danger("[capitalize(declent_ru(NOMINATIVE))] сбивается с ног!"),
						span_userdanger("Вас сбивают с ног!"),
					)
					apply_effect(6 SECONDS, EFFECT_KNOCKDOWN, armor_block)

	// Triggers force say events
	if(damage_done > 10 || (damage_done >= 5 && prob(33)))
		force_say()

/**
 * Last proc in the [/obj/item/proc/melee_attack_chain].
 * Returns a bitfield containing AFTERATTACK_PROCESSED_ITEM if the user is likely intending to use this item on another item.
 * Some consumers currently return TRUE to mean "processed". These are not consistent and should be taken with a grain of salt.
 *
 * Arguments:
 * * atom/target - The thing that was hit
 * * mob/user - The mob doing the hitting
 * * proximity_flag - is 1 if this afterattack was called on something adjacent, in your square, or on your person.
 * * click_parameters - is the params string from byond [/atom/proc/Click] code, see that documentation.
 */
/obj/item/proc/afterattack(atom/target, mob/user, list/modifiers, list/attack_modifiers)
	PROTECTED_PROC(TRUE)
	var/mob/living/living_target = target
	var/mob/living/living_user = user
	if(istype(living_target) && istype(living_user))
		inject_cyberpunk_melee_coating(living_target, living_user)
	return

/obj/item/proc/get_clamped_volume()
	if(w_class)
		if(force)
			return clamp((force + w_class) * 4, 30, 100)// Add the item's force to its weight class and multiply by 4, then clamp the value between 30 and 100
		else
			return clamp(w_class * 6, 10, 100) // Multiply the item's weight class by 6, then clamp the value between 10 and 100

/mob/living/proc/send_item_attack_message(obj/item/weapon, mob/living/user, hit_area, def_zone, list/modifiers = null)
	if(SEND_SIGNAL(weapon, COMSIG_SEND_ITEM_ATTACK_MESSAGE_OBJECT, src, user) & SIGNAL_MESSAGE_MODIFIED)
		return TRUE
	if(SEND_SIGNAL(src, COMSIG_SEND_ITEM_ATTACK_MESSAGE_CARBON, weapon, user) & SIGNAL_MESSAGE_MODIFIED)
		return TRUE

	if(!weapon.force && !length(weapon.attack_verb_simple) && !length(weapon.attack_verb_continuous))
		return

	// Sanity in case one is null for some reason
	var/picked_index = rand(max(length(weapon.attack_verb_simple), length(weapon.attack_verb_continuous)))

	var/message_verb_continuous = "атакует"
	var/message_verb_simple = "атакуете"
	var/message_hit_area = get_hit_area_message(hit_area)
	// Sanity in case one is... longer than the other?
	if (picked_index && length(weapon.attack_verb_continuous) >= picked_index)
		message_verb_continuous = weapon.attack_verb_continuous[picked_index]
	if (picked_index && length(weapon.attack_verb_simple) >= picked_index)
		message_verb_simple = weapon.attack_verb_simple[picked_index]
	message_verb_continuous = LAZYACCESS(modifiers, "cyberpunk_attack_verb_continuous") || message_verb_continuous
	message_verb_simple = LAZYACCESS(modifiers, "cyberpunk_attack_verb_simple") || message_verb_simple

	var/attack_message_spectator = "[capitalize(declent_ru(NOMINATIVE))] [ru_attack_verb(message_verb_continuous)][message_hit_area] с помощью [weapon.declent_ru(GENITIVE)]!"
	var/attack_message_victim = "Кто-то [ru_attack_verb(message_verb_continuous)] вас[message_hit_area] с помощью [weapon.declent_ru(GENITIVE)]!"
	var/attack_message_attacker = "Вы [ru_attack_verb(message_verb_simple)] [declent_ru(ACCUSATIVE)][message_hit_area] с помощью [weapon.declent_ru(GENITIVE)]!"
	if(user in viewers(src, null))
		attack_message_spectator = "[capitalize(user.declent_ru(NOMINATIVE))] [ru_attack_verb(message_verb_continuous)] [declent_ru(ACCUSATIVE)][message_hit_area] с помощью [weapon.declent_ru(GENITIVE)]!"
		attack_message_victim = "[capitalize(user.declent_ru(NOMINATIVE))] [ru_attack_verb(message_verb_continuous)] вас[message_hit_area] с помощью [weapon.declent_ru(GENITIVE)]!"
	if(user == src)
		attack_message_victim = "Вы [ru_attack_verb(message_verb_simple)] себя[message_hit_area] с помощью [weapon.declent_ru(GENITIVE)]."
	visible_message(span_danger("[attack_message_spectator]"),\
		span_userdanger("[attack_message_victim]"), null, COMBAT_MESSAGE_RANGE, user)
	if(is_blind())
		to_chat(src, span_danger("Кто-то ударяет вас[message_hit_area]!"))
	to_chat(user, span_danger("[attack_message_attacker]"))
	return 1

/// Overridable proc so subtypes can have unique targetted strike zone messages, return a string.
/mob/living/proc/get_hit_area_message(input_area)
	if(input_area)
		return " в [input_area]"

	return ""
