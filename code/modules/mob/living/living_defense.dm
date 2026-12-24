
/mob/living/proc/run_armor_check(def_zone = null, attack_flag = MELEE, absorb_text = null, soften_text = null, armour_penetration, penetrated_text, silent=FALSE, weak_against_armour = FALSE, blunt_fraction = 0)
	var/our_armor = getarmor(def_zone, attack_flag, TRUE, blunt_fraction)
	our_armor += get_cyberpunk_defense_armor_bonus(attack_flag)

	if(our_armor <= 0)
		return our_armor
	if(weak_against_armour && our_armor >= 0)
		our_armor *= ARMOR_WEAKENED_MULTIPLIER
	if(silent)
		return max(0, PENETRATE_ARMOUR(our_armor, armour_penetration))

	//the if "armor" check is because this is used for everything on /living, including humans
	if(armour_penetration)
		our_armor = max(PENETRATE_ARMOUR(our_armor, armour_penetration), 0)
		if(penetrated_text)
			to_chat(src, span_userdanger("[penetrated_text]"))
		else
			to_chat(src, span_userdanger("Ваша броня была пробита!"))
	else if(our_armor >= 100)
		if(absorb_text)
			to_chat(src, span_notice("[absorb_text]"))
		else
			to_chat(src, span_notice("Ваша броня поглощает удар!"))
	else
		if(soften_text)
			to_chat(src, span_warning("[soften_text]"))
		else
			to_chat(src, span_warning("Ваша броня смягчает удар!"))
	return our_armor

/mob/living/proc/getarmor(def_zone, type, charge_implant = FALSE, blunt_fraction = 0)
	return 0

//this returns the mob's protection against eye damage (number between -1 and 2) from bright lights
/mob/living/proc/get_eye_protection()
	return 0

///A easy to use proc to apply both organ damage and temporary deafness at once, so you don't have to get the ears everytime.
/mob/living/proc/sound_damage(damage, deafen)
	return

//this returns the mob's protection against ear damage (0:no protection; 1: some ear protection; 2: has no ears)
/mob/living/proc/get_ear_protection(ignore_deafness = FALSE)
	if(!ignore_deafness && HAS_TRAIT(src, TRAIT_DEAF))
		return INFINITY //For all my homies that can not hear in the world
	var/list/sig_protection = list(0)
	SEND_SIGNAL(src, COMSIG_LIVING_GET_EAR_PROTECTION, sig_protection)
	var/protection = sig_protection[EAR_PROTECTION_ARG]
	var/turf/current_turf = get_turf(src)
	var/datum/gas_mixture/environment = lightweight_atmos_scan_gasmix(current_turf)
	var/pressure = environment?.return_pressure()
	if(pressure < SOUND_MINIMUM_PRESSURE) //space is empty
		protection += EAR_PROTECTION_VACUUM
	return protection

/**
 * Checks if our mob has their mouth covered.
 *
 * Note that we only care about [ITEM_SLOT_HEAD] and [ITEM_SLOT_MASK].
 *  (so if you check all slots, it'll return head, then mask)
 *That is also the priority order
 * Arguments
 * * check_flags: What item slots should we check?
 *
 * Retuns a truthy value (a ref to what is covering mouth), or a falsy value (null)
 */
/mob/living/proc/is_mouth_covered(check_flags = ALL)
	return null

/**
 * Checks if our mob has their eyes covered.
 *
 * Note that we only care about [ITEM_SLOT_HEAD], [ITEM_SLOT_MASK], and [ITEM_SLOT_GLASSES].
 * That is also the priority order (so if you check all slots, it'll return head, then mask, then glasses)
 *
 * Arguments
 * * check_flags: What item slots should we check?
 *
 * Retuns a truthy value (a ref to what is covering eyes), or a falsy value (null)
 */
/mob/living/proc/is_eyes_covered(check_flags = ALL)
	return null

/**
 * Checks if our mob is protected from pepper spray.
 *
 * Note that we only care about [ITEM_SLOT_HEAD] and [ITEM_SLOT_MASK].
 * That is also the priority order (so if you check all slots, it'll return head, then mask)
 *
 * Arguments
 * * check_flags: What item slots should we check?
 *
 * Retuns a truthy value (a ref to what is protecting us), or a falsy value (null)
 */
/mob/living/proc/is_pepper_proof(check_flags = ALL)
	return null

/// Checks if the mob's ears (BOTH EARS, BOWMANS NEED NOT APPLY) are covered by something.
/// Returns the atom covering the mob's ears, or null if their ears are uncovered.
/mob/living/proc/is_ears_covered()
	return null

/**
 * Check if the passed body zone is covered by some clothes
 *
 * * location: body zone to check
 * ([BODY_ZONE_CHEST], [BODY_ZONE_HEAD], etc)
 * * exluded_equipment_slots: equipment slots to ignore when checking coverage
 * (for example, if you want to ignore helmets, pass [ITEM_SLOT_HEAD])
 *
 * Returns TRUE if the location is accessible (not covered)
 * Returns FALSE if the location is covered by something
 */
/mob/living/proc/is_location_accessible(location, exluded_equipment_slots = NONE)
	return TRUE

/mob/living/bullet_act(obj/projectile/proj, def_zone, piercing_hit = FALSE, blocked = 0)
	. = ..()
	if (. != BULLET_ACT_HIT)
		return .

	if(blocked >= 100)
		//CYBERPUNK BUILD - rebuild and delete before release
		if(proj.is_hostile_projectile() && has_cyberpunk_active_defense_manufacturer("tyazhmarsh"))
			to_chat(src, span_notice("Your Tyazhmarsh protection swallows the stopped projectile's secondary effect."))
			return BULLET_ACT_BLOCK
		//CYBERPUNK BUILD - rebuild and delete before release
		if(proj.is_hostile_projectile())
			apply_projectile_effects(proj, def_zone, blocked)
		return .
	if(proj.is_hostile_projectile() && can_cyberpunk_dodge_attack(proj, PROJECTILE_ATTACK) && prob(get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 1) + cp13_vox_reflex_bonus()) && !prob(proj.cyberpunk_defense_break))
		cyberpunk_dodge_until = 0
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] dodges [proj.declent_ru(ACCUSATIVE)]!"), span_notice("You dodge [proj.declent_ru(ACCUSATIVE)]."))
		reward_character_check_experience(SKILL_EVASION, max(1, proj.damage), FALSE, 1)
		handle_cyberpunk_successful_dodge(proj.firer, proj.declent_ru(ACCUSATIVE), incoming_damage = proj.damage)
		return BULLET_ACT_BLOCK

	var/hit_limb_zone = check_hit_limb_zone_name(def_zone)
	var/organ_hit_text = ""
	if (hit_limb_zone)
		organ_hit_text = " в [parse_zone_with_bodypart(hit_limb_zone, declent = ACCUSATIVE)]"

	switch (proj.suppressed)
		if (SUPPRESSED_QUIET)
			to_chat(src, span_userdanger("[capitalize(proj.declent_ru(NOMINATIVE))] попадает по вам[organ_hit_text]!"))
		if (SUPPRESSED_NONE)
			visible_message(span_danger("[capitalize(proj.declent_ru(NOMINATIVE))] попадает [declent_ru(DATIVE)][organ_hit_text]!"), \
					span_userdanger("[capitalize(proj.declent_ru(NOMINATIVE))] попадает по вам[organ_hit_text]!"), null, COMBAT_MESSAGE_RANGE)
			if(is_blind())
				to_chat(src, span_userdanger("Вы чувствуете, как что-то попадает по вам[organ_hit_text]!"))

	if(proj.is_hostile_projectile())
		apply_projectile_effects(proj, def_zone, blocked)

/mob/living/proc/apply_projectile_effects(obj/projectile/proj, def_zone, armor_check)
	var/projectile_brute_type = null
	if(proj.damage_type == BRUTE)
		if(proj.sharpness & SHARP_EDGED)
			projectile_brute_type = BODYPART_DAMAGE_SLASH
		else if((proj.sharpness & SHARP_POINTY) || proj.armor_flag == BULLET)
			projectile_brute_type = BODYPART_DAMAGE_PIERCE
		else
			projectile_brute_type = BODYPART_DAMAGE_BLUNT
	var/mob/living/cyberpunk_attacker = proj.firer
	var/target_was_alive = stat != DEAD
	var/previous_attacker
	var/previous_attacker_key
	var/credit_cyberpunk_kill = istype(cyberpunk_attacker) && cyberpunk_attacker.ckey && cyberpunk_attacker.mind?.has_antag_datum(/datum/antagonist/cyberpunk, check_subtypes = TRUE)
	if(credit_cyberpunk_kill)
		// Death is signalled within damage application. Set the attacker first and roll it back for a stopped hit.
		previous_attacker = lastattacker
		previous_attacker_key = lastattackerckey
		lastattacker = cyberpunk_attacker.real_name
		lastattackerckey = cyberpunk_attacker.ckey
	var/damage_dealt = apply_damage(
		damage = proj.damage,
		damagetype = proj.damage_type,
		def_zone = def_zone,
		blocked = min(ARMOR_MAX_BLOCK, armor_check),  //cap damage reduction at 90%
		wound_bonus = proj.wound_bonus,
		exposed_wound_bonus = proj.exposed_wound_bonus,
		sharpness = proj.sharpness,
		attack_direction = get_dir(proj.starting, src),
		attacking_item = proj,
		brute_type = projectile_brute_type,
		precise_zone = def_zone,
	)
	if(damage_dealt > 0 && istype(cyberpunk_attacker) && proj.damage_type != STAMINA)
		cyb_staff_injured_by(cyberpunk_attacker)
	if(credit_cyberpunk_kill && damage_dealt <= 0)
		lastattacker = previous_attacker
		lastattackerckey = previous_attacker_key
	if(damage_dealt > 0 && isliving(proj.firer) && isitem(proj.fired_from))
		var/mob/living/living_firer = proj.firer
		var/obj/item/fired_weapon = proj.fired_from
		if(target_was_alive && living_firer != src && armor_check < 100 && istype(fired_weapon, /obj/item/gun))
			living_firer.prime_cyberpunk_precise_followup()
			living_firer.reward_cyberpunk_weapon_hit_experience(fired_weapon, damage_dealt)
		apply_cyberpunk_heavy_weapon_armor_effects(living_firer, fired_weapon, def_zone, proj.armor_flag, proj.armour_penetration, proj.damage_type, proj.sharpness, projectile_brute_type)
		living_firer.try_cyberpunk_giga_perception_blind(src, SKILL_PRECISE_WEAPON)

	if(proj.damage_type == BRUTE && damage_dealt >= 10 && proj.speed >= 1 && prob(0.1))
		var/obj/item/organ/brain/a_brain = locate() in get_bodypart(def_zone)
		a_brain?.cure_trauma_type(resilience = TRAUMA_RESILIENCE_LOBOTOMY)

	if(damage_dealt > 0 && isliving(proj.firer))
		cyberpunk_report_violence_by(proj.firer, 3)

	apply_effects(
		stun = proj.stun,
		knockdown = proj.knockdown,
		unconscious = proj.unconscious,
		slur = (mob_biotypes & MOB_ROBOTIC) ? 0 SECONDS : proj.slur, // Don't want your cyborgs to slur from being ebow'd
		stutter = (mob_biotypes & MOB_ROBOTIC) ? 0 SECONDS : proj.stutter, // Don't want your cyborgs to stutter from being tazed
		eyeblur = proj.eyeblur,
		drowsy = proj.drowsy,
		blocked = armor_check,
		stamina = proj.stamina,
		jitter = (mob_biotypes & MOB_ROBOTIC) ? 0 SECONDS : proj.jitter, // Cyborgs can jitter but not from being shot
		paralyze = proj.paralyze,
		immobilize = proj.immobilize,
	)

	if(proj.dismemberment)
		check_projectile_dismemberment(proj, def_zone)

	if (proj.damage && armor_check < 100)
		create_projectile_hit_effects(proj, def_zone, armor_check)

	if(proj.fired_from)
		SEND_SIGNAL(proj.fired_from, COMSIG_PROJECTILE_POST_HIT_LIVING, src, def_zone, armor_check)
	SEND_SIGNAL(proj, COMSIG_PROJECTILE_SELF_POST_HIT_LIVING, src, def_zone, armor_check)

/mob/living/proc/create_projectile_hit_effects(obj/projectile/proj, def_zone, blocked)
	if (proj.damage_type != BRUTE)
		return

	var/obj/item/bodypart/hit_bodypart = get_bodypart(check_hit_limb_zone_name(def_zone))
	if (get_blood_volume() && (isnull(hit_bodypart) || hit_bodypart.can_bleed()))
		create_splatter(angle2dir(proj.angle))
		if(prob(33))
			add_splatter_floor(get_turf(src))
		return

	if (hit_bodypart?.biological_state & (BIO_METAL|BIO_WIRED))
		var/random_damage_mult = RANDOM_DECIMAL(0.85, 1.15) // SOMETIMES you can get more or less sparks
		var/damage_dealt = ((proj.damage / (1 - (blocked / 100))) * random_damage_mult)

		var/spark_amount = round((damage_dealt / PROJECTILE_DAMAGE_PER_ROBOTIC_SPARK))
		if (spark_amount > 0)
			do_sparks(spark_amount, FALSE, src)

/mob/living/check_projectile_armor(def_zone, obj/projectile/impacting_projectile, is_silent)
	return run_armor_check(def_zone, impacting_projectile.armor_flag, "","",impacting_projectile.armour_penetration, "", is_silent, impacting_projectile.weak_against_armour)

/mob/living/proc/check_projectile_dismemberment(obj/projectile/proj, def_zone)
	return

/obj/item/proc/get_volume_by_throwforce_and_or_w_class()
	if(throwforce && w_class)
		return clamp((throwforce + w_class) * 5, 30, 100)// Add the item's throwforce to its weight class and multiply by 5, then clamp the value between 30 and 100
	if(w_class)
		return clamp(w_class * 8, 20, 100) // Multiply the item's weight class by 8, then clamp the value between 20 and 100
	return 0 // plays no sound

/mob/living/proc/set_combat_mode(new_mode, silent = TRUE)

	if(HAS_TRAIT(src, TRAIT_COMBAT_MODE_LOCK))
		return

	if(combat_mode == new_mode)
		return
	. = combat_mode
	combat_mode = new_mode
	last_combat_time = world.time
	if(!combat_mode)
		tireness_sleep_grace_until = world.time + 15 SECONDS
	SEND_SIGNAL(src, COMSIG_COMBAT_MODE_TOGGLED)
	hud_used?.screen_objects[HUD_MOB_INTENTS]?.update_appearance()
	if(silent || !client?.prefs.read_preference(/datum/preference/toggle/sound_combatmode))
		return
	if(combat_mode)
		SEND_SOUND(src, sound('sound/misc/ui_togglecombat.ogg', volume = 25)) //Sound from interbay!
	else
		SEND_SOUND(src, sound('sound/misc/ui_toggleoffcombat.ogg', volume = 25)) //Slightly modified version of the above

/mob/living/hitby(atom/movable/AM, skipcatch, hitpush = TRUE, blocked = FALSE, datum/thrownthing/throwingdatum)
	if(!isitem(AM))
		// Filled with made up numbers for non-items.
		if(check_block(AM, 30, "[AM.declent_ru(ACCUSATIVE)]", THROWN_PROJECTILE_ATTACK, 0, BRUTE) & SUCCESSFUL_BLOCK)
			hitpush = FALSE
			skipcatch = TRUE
			blocked = TRUE
			return SUCCESSFUL_BLOCK
		else
			playsound(loc, 'sound/items/weapons/genhit.ogg', 50, TRUE, -1) //Item sounds are handled in the item itself
			if(!isvendor(AM) && !iscarbon(AM)) //Vendors have special interactions, while carbon mobs already generate visible messages!
				visible_message(span_danger("[capitalize(AM.declent_ru(NOMINATIVE))] врезается в [(declent_ru(ACCUSATIVE))]!"), \
							span_userdanger("В вас врезается [AM.declent_ru(NOMINATIVE)]!"))
		log_combat(AM, src, "hit ")
		return ..()

	var/obj/item/thrown_item = AM
	if(throwingdatum?.get_thrower() != src) //No throwing stuff at yourself to trigger hit reactions
		if(check_block(AM, thrown_item.throwforce, "[thrown_item.declent_ru(ACCUSATIVE)]", THROWN_PROJECTILE_ATTACK, 0, thrown_item.damtype))
			hitpush = FALSE
			skipcatch = TRUE
			blocked = TRUE

	var/zone = get_random_valid_zone(BODY_ZONE_CHEST, 65)//Hits a random part of the body, geared towards the chest
	var/nosell_hit = (SEND_SIGNAL(thrown_item, COMSIG_MOVABLE_IMPACT_ZONE, src, zone, blocked, throwingdatum) & MOVABLE_IMPACT_ZONE_OVERRIDE) // TODO: find a better way to handle hitpush and skipcatch for humans
	if(nosell_hit)
		skipcatch = TRUE
		hitpush = FALSE

	if(blocked)
		return SUCCESSFUL_BLOCK

	if(nosell_hit)
		log_hit_combat(throwingdatum?.get_thrower(), thrown_item)
		return ..()

	visible_message(span_danger("[capitalize(thrown_item.declent_ru(NOMINATIVE))] врезается в [declent_ru(ACCUSATIVE)]!"),
		span_userdanger("В вас врезается [thrown_item.declent_ru(NOMINATIVE)]!"))
	if(!thrown_item.throwforce)
		log_hit_combat(throwingdatum?.get_thrower(), thrown_item)
		return

	var/armor = run_armor_check(
		zone,
		MELEE,
		"Ваша броня защищает вашу [parse_zone_with_bodypart(zone)].",
		"Ваша броня смягчает удар по вашей [parse_zone_with_bodypart(zone, declent = DATIVE)].",
		thrown_item.armour_penetration,
		"",
		FALSE,
		thrown_item.weak_against_armour,
	)
	var/mob/living/thrower = throwingdatum?.get_thrower()
	var/throw_damage = thrown_item.throwforce
	if(istype(thrower) && thrower != src)
		throw_damage *= 1 + thrower.get_cyberpunk_skill_perk_bonus(SKILL_PRECISE_WEAPON, 2) * 0.01
	var/thrown_damage_done = apply_damage(throw_damage, thrown_item.damtype, zone, armor, sharpness = thrown_item.get_sharpness(), wound_bonus = (nosell_hit * CANT_WOUND), attacking_item = thrown_item, precise_zone = zone)
	if(thrown_damage_done > 0 && thrower)
		apply_cyberpunk_heavy_weapon_armor_effects(thrower, thrown_item, zone, MELEE, thrown_item.armour_penetration, thrown_item.damtype, thrown_item.get_sharpness())
		thrower.try_cyberpunk_giga_perception_blind(src, SKILL_PRECISE_WEAPON)
	log_hit_combat(throwingdatum?.get_thrower(), thrown_item)

	if(QDELETED(src)) //Damage can delete the mob.
		return
	if(body_position == LYING_DOWN) // physics says it's significantly harder to push someone by constantly chucking random furniture at them if they are down on the floor.
		hitpush = FALSE

	return ..()

/mob/living/proc/log_hit_combat(mob/thrown_by, obj/item/thrown_item)
	if(thrown_by)
		return log_combat(thrown_by, src, "threw and hit", thrown_item)
	return log_combat(thrown_item, src, "hit ")

///The core of catching thrown items, which non-carbons cannot without the help of items or abilities yet, as they've no throw mode.
/mob/living/proc/try_catch_item(obj/item/item, skip_throw_mode_check = FALSE, try_offhand = FALSE)
	if(!can_catch_item(skip_throw_mode_check, try_offhand) || !isitem(item) || HAS_TRAIT(item, TRAIT_UNCATCHABLE) || !isturf(item.loc))
		return FALSE
	if(!can_hold_items(item))
		return FALSE
	INVOKE_ASYNC(item, TYPE_PROC_REF(/obj/item, attempt_pickup), src, TRUE)
	if(get_active_held_item() == item) //if our attack_hand() picks up the item...
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] ловит [item.declent_ru(ACCUSATIVE)]!"), \
						span_userdanger("Вы ловите [item.declent_ru(ACCUSATIVE)] в воздухе!"))
		return TRUE

///Checks the requites for catching a throw item.
/mob/living/proc/can_catch_item(skip_throw_mode_check = FALSE, try_offhand = FALSE)
	if(HAS_TRAIT(src, TRAIT_HANDS_BLOCKED))
		return FALSE
	if(get_active_held_item() && (!try_offhand || get_inactive_held_item() || !swap_hand()))
		return FALSE
	return TRUE

/mob/living/fire_act()
	. = ..()
	adjust_fire_stacks(3)
	ignite_mob()

/**
 * Called when a mob is grabbing another mob.
 */
/mob/living/proc/grab(mob/living/target)
	cyberpunk_contested_grab_target = null
	if(!istype(target))
		return GRAB_SKIP
	if(SEND_SIGNAL(src, COMSIG_LIVING_GRAB, target) & (COMPONENT_CANCEL_ATTACK_CHAIN|COMPONENT_SKIP_ATTACK))
		return FALSE
	if(target.check_block(src, 0, "захват [declent_ru(GENITIVE)]", UNARMED_ATTACK, 0, BRUTE, null, TRUE))
		return GRAB_FAILURE
	if(target == src)
		target.grabbedby(src)
		return GRAB_SUCCESS
	if(target.grabbedby(src))
		return GRAB_SUCCESS
	return try_cyberpunk_grapple_contact(target) ? GRAB_SUCCESS : GRAB_FAILURE

/**
 * Called when this mob is grabbed by another mob.
 */
/mob/living/proc/grabbedby(mob/living/user, supress_message = FALSE)
	if(user == src || anchored || !isturf(user.loc))
		return FALSE

	if(!user.pulling || user.pulling != src)
		return user.start_pulling(src, supress_message = supress_message)

	if(!(status_flags & CANPUSH) || HAS_TRAIT(src, TRAIT_PUSHIMMUNE))
		to_chat(user, span_warning("Нельзя схватить [declent_ru(ACCUSATIVE)] ещё агрессивнее!"))
		return FALSE

	if(user.grab_state >= GRAB_AGGRESSIVE && HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("Вы не хотите рисковать причинить боль [declent_ru(DATIVE)]!"))
		return FALSE

	. = grippedby(user)
	update_incapacitated()

//proc to upgrade a simple pull into a more aggressive grab.
/mob/living/proc/grippedby(mob/living/user, instant = FALSE)
	if(user.grab_state >= user.max_grab)
		return
	if(user.grab_state == GRAB_AGGRESSIVE && !user.get_cyberpunk_free_grab_hand())
		to_chat(user, span_warning("Для усиления захвата нужна свободная рука."))
		return FALSE
	user.changeNext_move(CLICK_CD_GRABBING)
	var/sound_to_play = 'sound/items/weapons/thudswoosh.ogg'
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.dna.species.grab_sound)
			sound_to_play = H.dna.species.grab_sound
	playsound(src.loc, sound_to_play, 50, TRUE, -1)

	var/old_grab_state = user.grab_state
	var/grab_upgrade_time = instant ? 0 : 0.5 SECONDS
	if(user.normalize_cyberpunk_grab_zone(user.zone_selected) == BODY_ZONE_PRECISE_NECK && user.combat_mode)
		grab_upgrade_time *= 0.5
	user.set_cyberpunk_grab_zone(user.zone_selected)
	visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] начинает усиливать захват на [declent_ru(PREPOSITIONAL)]!"), \
					span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] начинает усиливать захват на вас!"), span_hear("Вы слышите агрессивное шарканье!"), null, user)
	to_chat(user, span_danger("Вы начинаете усиливать захват на [declent_ru(PREPOSITIONAL)]!"))
	switch(user.grab_state)
		if(GRAB_AGGRESSIVE)
			log_combat(user, src, "attempted two-handed grab", addition="two-handed grab")
		if(GRAB_TWOHANDED)
			log_combat(user, src, "attempted to strangle", addition="kill grab")
	if(!do_after(user, grab_upgrade_time, src))
		return FALSE
	if(!user.pulling || user.pulling != src || user.grab_state != old_grab_state)
		return FALSE
	if(old_grab_state == GRAB_AGGRESSIVE && !user.get_cyberpunk_free_grab_hand())
		to_chat(user, span_warning("Для усиления захвата нужна свободная рука."))
		return FALSE
	user.spend_stamina(user.get_cyberpunk_grab_stamina_cost(), "attack", TRUE)
	if(user.get_cyberpunk_grab_durability_ratio() <= 0.25)
		return user.reinforce_cyberpunk_grab()
	if(!user.can_cyberpunk_grab_succeed(src, TRUE))
		return user.fail_cyberpunk_grab_attempt(src, TRUE)
	user.setGrabState(user.grab_state + 1)
	if(user.grab_state == old_grab_state)
		return FALSE
	if(user.has_character_giga_perk(ATTRIBUTE_STRENGTH) && user.grab_state == GRAB_AGGRESSIVE)
		user.setGrabState(min(user.max_grab, GRAB_TWOHANDED))
	if(!user.update_cyberpunk_grab_hold_items())
		return FALSE
	user.try_cyberpunk_grapple_stagger_on_grab(src)
	switch(user.grab_state)
		if(GRAB_AGGRESSIVE)
			var/add_log = ""
			if(HAS_TRAIT(user, TRAIT_PACIFISM))
				visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] крепко хватает [declent_ru(ACCUSATIVE)]!"),
								span_danger("[capitalize(user.declent_ru(NOMINATIVE))] крепко хватает вас!"), span_hear("Вы слышите агрессивное шарканье!"), null, user)
				to_chat(user, span_danger("Вы крепко хватаете [declent_ru(ACCUSATIVE)]!"))
				add_log = " (pacifist)"
			else
				visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] агрессивно хватает [declent_ru(ACCUSATIVE)]!"), \
								span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] агрессивно хватает вас!"), span_hear("Вы слышите агрессивное шарканье!"), null, user)
				to_chat(user, span_danger("Вы агрессивно хватаете [declent_ru(ACCUSATIVE)]!"))
			log_combat(user, src, "grabbed", addition="aggressive grab[add_log]")
		if(GRAB_TWOHANDED)
			log_combat(user, src, "grabbed", addition="two-handed grab")
			visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] locks [declent_ru(ACCUSATIVE)] in a two-handed grab!"),\
							span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] locks you in a two-handed grab!"), span_hear("You hear an aggressive shuffle!"), null, user)
			to_chat(user, span_danger("You lock [declent_ru(ACCUSATIVE)] in a two-handed grab!"))
		if(GRAB_KILL)
			log_combat(user, src, "strangled", addition="kill grab")
			visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] начинает душить [declent_ru(ACCUSATIVE)]!"), \
							span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] начинает душить вас!"), span_hear("Вы слышите агрессивное шарканье!"), null, user)
			to_chat(user, span_danger("Вы начинаете душить [declent_ru(ACCUSATIVE)]!"))
	user.set_pull_offsets(src, user.grab_state)
	return TRUE

/mob/living/attack_animal(mob/living/simple_animal/user, list/modifiers)
	. = ..()
	if(.)
		return FALSE // looks wrong, but if the attack chain was cancelled we don't propogate it up to children calls. Yeah it's cringe.

	if(user.melee_damage_upper == 0)
		if(user != src)
			visible_message(
				span_notice("[capitalize(user.declent_ru(NOMINATIVE))] [ru_attack_verb(user.friendly_verb_continuous)] [declent_ru(ACCUSATIVE)]!"),
				span_notice("[capitalize(user.declent_ru(NOMINATIVE))] [ru_attack_verb(user.friendly_verb_continuous)] вас!"),
				vision_distance = COMBAT_MESSAGE_RANGE,
				ignored_mobs = user,
			)
			to_chat(user, span_notice("Вы [ru_attack_verb(user.friendly_verb_simple)] [declent_ru(ACCUSATIVE)]!"))
		return FALSE

	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("Вы не хотите никому причинить вред!"))
		return FALSE

	var/damage = rand(user.melee_damage_lower, user.melee_damage_upper)
	if(check_block(user, damage, "атаку [capitalize(user.declent_ru(ACCUSATIVE))]", UNARMED_ATTACK, user.armour_penetration, user.melee_damage_type, LAZYACCESS(modifiers, "cyberpunk_defense_break"))) // TODO220 - translate this somehow using [user.attack_verb_simple]
		return FALSE

	if(user.attack_sound)
		playsound(src, user.attack_sound, 50, TRUE, TRUE)

	if(user != src)
		damage *= get_rear_attack_multiplier(user)
		damage *= user.get_stealth_damage_multiplier()

	user.do_attack_animation(src)
	visible_message(
		span_danger("[capitalize(user.declent_ru(NOMINATIVE))] [ru_attack_verb(user.attack_verb_continuous)] [declent_ru(ACCUSATIVE)]!"),
		span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] [ru_attack_verb(user.attack_verb_continuous)] вас!"),
		null,
		COMBAT_MESSAGE_RANGE,
		user,
	)

	var/dam_zone = dismembering_strike(user, pick(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
	if(!dam_zone) //Dismemberment successful
		return FALSE

	var/armor_block = run_armor_check(user.zone_selected, MELEE, armour_penetration = user.armour_penetration)

	to_chat(user, span_danger("Вы [ru_attack_verb(user.attack_verb_simple)] [declent_ru(ACCUSATIVE)]!"))
	var/damage_done = apply_damage(
		damage = damage,
		damagetype = user.melee_damage_type,
		def_zone = user.zone_selected,
		blocked = armor_block,
		wound_bonus = user.wound_bonus,
		exposed_wound_bonus = user.exposed_wound_bonus,
		sharpness = user.sharpness,
		attack_direction = get_dir(user, src),
	)
	log_combat(user, src, "attacked")
	if(user != src)
		user.reveal_from_stealth_attack()
	return damage_done

/mob/living/attack_hand(mob/living/carbon/human/user, list/modifiers)
	. = ..()
	if(.)
		return TRUE

	if(!user.combat_mode && HAS_TRAIT(src, TRAIT_READY_TO_OPERATE) && user.perform_surgery(src))
		return TRUE

	return FALSE

/mob/living/attack_paw(mob/living/carbon/human/user, list/modifiers)
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		user.disarm(src)
		return TRUE
	if (!user.combat_mode)
		return FALSE
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("Вы не хотите никому причинить вред!"))
		return FALSE

	if(!user.get_bodypart(BODY_ZONE_HEAD))
		return FALSE
	if(user.is_mouth_covered(ITEM_SLOT_MASK))
		to_chat(user, span_warning("Вы не можете кусаться с закрытым ртом!"))
		return FALSE

	if(check_block(user, 1, "укус [capitalize(user.declent_ru(GENITIVE))]", UNARMED_ATTACK, 0, BRUTE))
		return FALSE

	user.do_attack_animation(src, ATTACK_EFFECT_BITE)
	if (HAS_TRAIT(user, TRAIT_PERFECT_ATTACKER) || prob(75))
		log_combat(user, src, "attacked")
		playsound(loc, 'sound/items/weapons/bite.ogg', 50, TRUE, -1)
		visible_message(span_danger("[capitalize(user.declent_ru(NOMINATIVE))] кусает [declent_ru(ACCUSATIVE)]!"), \
						span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] кусает вас!"), span_hear("Вы слышите кусание!"), COMBAT_MESSAGE_RANGE, user)
		to_chat(user, span_danger("Вы кусаете [declent_ru(ACCUSATIVE)]!"))
		return TRUE
	else
		visible_message(span_danger("Укус  [user.declent_ru(GENITIVE)] промахивается по [declent_ru(DATIVE)]!"), \
						span_danger("Вы уворачиваетесь от укуса [user.declent_ru(GENITIVE)]!"), span_hear("Вы слышите звук захлопывающейся пасти!"), COMBAT_MESSAGE_RANGE, user)
		to_chat(user, span_warning("Ваш укус промахивается по [declent_ru(DATIVE)]!"))

	return FALSE

/mob/living/attack_larva(mob/living/carbon/alien/larva/L, list/modifiers)
	if(L.combat_mode)
		if(HAS_TRAIT(L, TRAIT_PACIFISM))
			to_chat(L, span_warning("Вы не хотите никому причинить вред!"))
			return FALSE

		if(check_block(L, 1, "укус [L.declent_ru(GENITIVE)]", UNARMED_ATTACK, 0, BRUTE))
			return FALSE

		L.do_attack_animation(src)
		if(prob(90))
			log_combat(L, src, "attacked")
			visible_message(span_danger("[capitalize(L.declent_ru(NOMINATIVE))] кусает [declent_ru(ACCUSATIVE)]!"), \
							span_userdanger("[capitalize(L.declent_ru(NOMINATIVE))] кусает вас!"), span_hear("Вы слышите кусание!"), COMBAT_MESSAGE_RANGE, L)
			to_chat(L, span_danger("Вы кусаете [declent_ru(ACCUSATIVE)]!"))
			playsound(loc, 'sound/items/weapons/bite.ogg', 50, TRUE, -1)
			return TRUE
		else
			visible_message(span_danger("Укус [L.declent_ru(GENITIVE)] промахивается по [declent_ru(DATIVE)]!"), \
							span_danger("Вы уворачиваетесь от укуса [L.declent_ru(GENITIVE)]!"), span_hear("Вы слышите звук захлопывающейся пасти!"), COMBAT_MESSAGE_RANGE, L)
			to_chat(L, span_warning("Ваш укус промахивается по [declent_ru(DATIVE)]!"))
			return FALSE

	visible_message(span_notice("[capitalize(L.declent_ru(NOMINATIVE))] трется головой об [declent_ru(ACCUSATIVE)]."), \
					span_notice("[capitalize(L.declent_ru(NOMINATIVE))] трется головой об вас."), null, null, L)
	to_chat(L, span_notice("Вы третесь головой об [declent_ru(ACCUSATIVE)]."))
	return FALSE

/mob/living/attack_alien(mob/living/carbon/alien/adult/user, list/modifiers)
	SEND_SIGNAL(src, COMSIG_MOB_ATTACK_ALIEN, user, modifiers)
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		if(check_block(user, 0, "попытку уронить от [capitalize(user.declent_ru(GENITIVE))]", UNARMED_ATTACK, 0, BRUTE))
			return FALSE
		user.do_attack_animation(src, ATTACK_EFFECT_DISARM)
		return TRUE

	if(user.combat_mode)
		if(HAS_TRAIT(user, TRAIT_PACIFISM))
			to_chat(user, span_warning("Вы не хотите никому причинить вред!"))
			return FALSE
		if(check_block(user, user.melee_damage_upper, "разрезающий удар от [capitalize(user.declent_ru(GENITIVE))]", UNARMED_ATTACK, 0, BRUTE))
			return FALSE
		user.do_attack_animation(src)
		return TRUE

	visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] поглаживает [declent_ru(ACCUSATIVE)] своей косоподобной рукой."), \
					span_notice("[capitalize(user.declent_ru(NOMINATIVE))] поглаживает вас своей косоподобной рукой."), null, null, user)
	to_chat(user, span_notice("Вы поглаживаете [declent_ru(ACCUSATIVE)] своей косоподобной рукой."))
	return FALSE

/mob/living/attack_hulk(mob/living/carbon/human/user)
	..()
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("Вы не хотите причинить вред [declent_ru(DATIVE)]!"))
		return FALSE
	return TRUE

/mob/living/ex_act(severity, target, origin)
	if(origin && istype(origin, /datum/spacevine_mutation) && isvineimmune(src))
		return FALSE
	return ..()

/mob/living/acid_act(acidpwr, acid_volume)
	if(iscarbon(src))
		var/mob/living/carbon/carbon_target = src
		carbon_target.adjust_tox_loss(acidpwr * min(1, acid_volume * 0.05), updating_health = FALSE, forced = TRUE)
	take_bodypart_damage(burn = acidpwr * min(1, acid_volume * 0.1), burn_type = BODYPART_DAMAGE_ACID)
	return TRUE

///As the name suggests, this should be called to apply electric shocks.
/mob/living/proc/electrocute_act(shock_damage, source, siemens_coeff = 1, flags = NONE)
	if(SEND_SIGNAL(src, COMSIG_LIVING_ELECTROCUTE_ACT, shock_damage, source, siemens_coeff, flags) & COMPONENT_LIVING_BLOCK_SHOCK)
		return FALSE
	shock_damage *= siemens_coeff
	if((flags & SHOCK_TESLA) && HAS_TRAIT(src, TRAIT_TESLA_SHOCKIMMUNE))
		return FALSE
	if(!(flags & SHOCK_IGNORE_IMMUNITY) && HAS_TRAIT(src, TRAIT_SHOCKIMMUNE))
		return FALSE
	if(shock_damage < 1)
		return FALSE
	if(!(flags & (SHOCK_ILLUSION | SHOCK_IGNORE_IMMUNITY)) && !prob(get_cyberpunk_electric_shock_chance(flags)))
		return FALSE
	reward_character_check_experience(SKILL_ELECTRICS, max(1, shock_damage * 0.1), FALSE, 1)
	if(!(flags & SHOCK_ILLUSION))
		adjust_fire_loss(shock_damage)
		retune_implants_from_electricity(shock_damage)
		if(get_fire_loss() > 100)
			add_shared_particles(/particles/smoke/burning)
			addtimer(CALLBACK(src, TYPE_PROC_REF(/atom/movable, remove_shared_particles), /particles/smoke/burning), 10 SECONDS)
	else
		adjust_stamina_loss(shock_damage)
	//BANDASTATION EDIT START - electrocute message
	var/shock_name = source
	if(isatom(source))
		var/atom/source_as_atom = source
		shock_name = capitalize(source_as_atom.declent_ru(NOMINATIVE))
	//BANDASTATION EDIT END
	if(!(flags & SHOCK_SUPPRESS_MESSAGE))
		visible_message(
			span_danger("[shock_name] ударяет током [capitalize(declent_ru(ACCUSATIVE))]!"), \
			span_userdanger("Вы чувствуете мощный разряд, проходящий через всё ваше тело!"), \
			span_hear("Вы слышите сильный электрический треск.") \
		)
	return shock_damage

/mob/living/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_CONTENTS)
		return
	for(var/obj/inside in contents)
		inside.emp_act(severity)

///Logs, gibs and returns point values of whatever mob is unfortunate enough to get eaten.
/mob/living/singularity_act()
	investigate_log("has been consumed by the singularity.", INVESTIGATE_ENGINE) //Oh that's where the clown ended up!
	investigate_log("has been gibbed by the singularity.", INVESTIGATE_DEATHS)
	gib()
	return 20

/mob/living/narsie_act()
	if(HAS_TRAIT(src, TRAIT_GODMODE) || QDELETED(src))
		return

	if(GLOB.cult_narsie && GLOB.cult_narsie.souls_needed[src])
		GLOB.cult_narsie.souls_needed -= src
		GLOB.cult_narsie.souls += 1
		if((GLOB.cult_narsie.souls == GLOB.cult_narsie.soul_goal) && (GLOB.cult_narsie.resolved == FALSE))
			GLOB.cult_narsie.resolved = TRUE
			sound_to_playing_players('sound/announcer/alarm/nuke_alarm.ogg', 70)
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cult_ending_helper), CULT_VICTORY_MASS_CONVERSION), 12 SECONDS)
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ending_helper)), 27 SECONDS)
	if(client)
		make_new_construct(/mob/living/basic/construct/harvester, src, cultoverride = TRUE)
	else
		switch(rand(1, 4))
			if(1)
				new /mob/living/basic/construct/juggernaut/hostile(get_turf(src))
			if(2)
				new /mob/living/basic/construct/wraith/hostile(get_turf(src))
			if(3)
				new /mob/living/basic/construct/artificer/hostile(get_turf(src))
			if(4)
				new /mob/living/basic/construct/proteon/hostile(get_turf(src))
	spawn_dust()
	investigate_log("has been gibbed by Nar'Sie.", INVESTIGATE_DEATHS)
	gib()
	return TRUE

//called when the mob receives a bright flash
/mob/living/proc/flash_act(intensity = 1, override_blindness_check = 0, affect_silicon = 0, visual = 0, type = /atom/movable/screen/fullscreen/flash, length = 2.5 SECONDS)
	if(HAS_TRAIT(src, TRAIT_NOFLASH))
		return FALSE
	if(get_eye_protection() >= intensity)
		return FALSE
	if(is_blind() && !(override_blindness_check || affect_silicon))
		return FALSE

	// this forces any kind of flash (namely normal and static) to use a black screen for photosensitive players
	// it absolutely isn't an ideal solution since sudden flashes to black can apparently still trigger epilepsy, but byond apparently doesn't let you freeze screens
	// and this is apparently at least less likely to trigger issues than a full white/static flash
	if(client?.prefs?.read_preference(/datum/preference/toggle/darkened_flash))
		type = /atom/movable/screen/fullscreen/flash/black

	overlay_fullscreen("flash", type)
	length *= biogenic_factor("X", 0.35)
	addtimer(CALLBACK(src, PROC_REF(clear_fullscreen), "flash", length), length)
	SEND_SIGNAL(src, COMSIG_MOB_FLASHED, intensity, override_blindness_check, affect_silicon, visual, type, length)
	return TRUE

//called when the mob receives a loud bang
/mob/living/proc/soundbang_act(intensity = SOUNDBANG_NORMAL, stun_pwr = 2 SECONDS, damage_pwr = 5, deafen_pwr = 1.5 SECONDS, ignore_deafness = FALSE, send_sound = TRUE)
	var/protection = get_ear_protection(ignore_deafness)
	var/obj/item/organ/ears/ears = get_organ_slot(ORGAN_SLOT_EARS)
	if(protection < INFINITY && ears?.is_implant() && ears.bang_protect > 0 && !ears.try_cp13_implant_energy())
		protection -= ears.bang_protect
	if(protection >= intensity)
		return FALSE

	///The amplitude of the effect is reduced by sound protection, while weakness only makes it worse.
	var/effect_amount = protection > 0 ? 1 - (protection/intensity) : 1 - protection
	if(stun_pwr)
		Paralyze(stun_pwr * effect_amount * 0.1)
		Knockdown(stun_pwr * effect_amount * biogenic_factor("X", 0.35))

	. = effect_amount //how soundbanged we are
	if(!ears || !(deafen_pwr || damage_pwr))
		return

	var/ear_damage = damage_pwr * effect_amount
	var/deaf = deafen_pwr * effect_amount
	sound_damage(ear_damage, deaf)

	if(send_sound)
		SEND_SOUND(src, sound('sound/items/weapons/flash_ring.ogg',0, 1, 0, 250))

	if(ears.damage >= 15 && prob(ears.damage - 5))
		to_chat(src, span_userdanger("Вы ничего не слышите!"))
		// Makes you deaf, enough that you need a proper source of healing, it won't self heal
		// you need earmuffs, inacusiate, or replacement
		ears.set_organ_damage(ears.maxHealth)
	else if(ears.damage >= 5)
		to_chat(src, span_warning("У вас начинает[ears.damage >= 15 ? " очень сильно":""] звенеть в ушах!"))


//to damage the clothes worn by a mob
/mob/living/proc/damage_clothes(damage_amount, damage_type = BRUTE, damage_flag = 0, def_zone)
	return


/mob/living/do_attack_animation(atom/A, visual_effect_icon, obj/item/used_item, no_effect)
	if(!used_item)
		used_item = get_active_held_item()
	..()

/**
 * Does a slap animation on an atom
 *
 * Uses do_attack_animation to animate the attacker attacking
 * then draws a hand moving across the top half of the target(where a mobs head would usually be) to look like a slap
 * Arguments:
 * * atom/A - atom being slapped
 */
/mob/living/proc/do_slap_animation(atom/slapped)
	do_attack_animation(slapped, no_effect=TRUE)
	var/mutable_appearance/glove_appearance = mutable_appearance('icons/effects/effects.dmi', "slapglove")
	glove_appearance.pixel_z = 10 // should line up with head
	glove_appearance.pixel_w = 10
	var/atom/movable/flick_visual/glove = slapped.flick_overlay_view(glove_appearance, 1 SECONDS)

	// And animate the attack!
	animate(glove, alpha = 175, transform = matrix() * 0.75, pixel_x = 0, pixel_y = 10, pixel_z = 0, time = 3)
	animate(time = 1)
	animate(alpha = 0, time = 3, easing = CIRCULAR_EASING|EASE_OUT)

/** Handles exposing a mob to reagents.
 *
 * If the methods include INGEST or INHALE, the mob tastes the reagents.
 * If the methods include VAPOR or TOUCH it incorporates permiability protection.
 */
/mob/living/expose_reagents(list/reagents, datum/reagents/source, methods=TOUCH, volume_modifier=1, show_message=TRUE)
	. = ..()
	if(. & COMPONENT_NO_EXPOSE_REAGENTS)
		return

	if(show_message && (methods & (INGEST | INHALE)))
		taste_list(reagents)

	var/touch_protection = (methods & (VAPOR | TOUCH)) ? getarmor(null, BIO) * 0.01 : 0
	SEND_SIGNAL(source, COMSIG_REAGENTS_EXPOSE_MOB, src, reagents, methods, volume_modifier, show_message, touch_protection)
	for(var/datum/reagent/reagent as anything in reagents)
		var/reac_volume = reagents[reagent]
		. |= reagent.expose_mob(src, methods, reac_volume, show_message, touch_protection)

/// Simplified ricochet angle calculation for mobs (also the base version doesn't work on mobs)
/mob/living/handle_ricochet(obj/projectile/ricocheting_projectile)
	var/face_angle = get_angle_raw(ricocheting_projectile.x, ricocheting_projectile.pixel_x, ricocheting_projectile.pixel_y, ricocheting_projectile.p_y, x, y, pixel_x, pixel_y)
	var/new_angle_s = SIMPLIFY_DEGREES(face_angle + GET_ANGLE_OF_INCIDENCE(face_angle, (ricocheting_projectile.angle + 180)))
	ricocheting_projectile.set_angle(new_angle_s)
	return TRUE

/**
 * Attempt to disarm the target mob. Some items might let you do it, also carbon can do it with right click.
 * Will shove the target mob back, and drop them if they're in front of something dense
 * or another carbon.
*/
/mob/living/proc/disarm(mob/living/target, obj/item/weapon)
	if(!can_disarm(target))
		return
	var/shove_flags = target.get_shove_flags(src, weapon)
	if(weapon)
		do_attack_animation(target, used_item = weapon)
		playsound(target, 'sound/effects/glass/glassbash.ogg', 50, TRUE, -1)
	else
		do_attack_animation(target, ATTACK_EFFECT_DISARM)
		playsound(target, 'sound/items/weapons/shove.ogg', 50, TRUE, -1)
	if (ishuman(target) && isnull(weapon))
		var/mob/living/carbon/human/human_target = target
		human_target.w_uniform?.add_fingerprint(src)

	SEND_SIGNAL(target, COMSIG_LIVING_DISARM_HIT, src, zone_selected, weapon)
	var/shove_dir = get_dir(loc, target.loc)
	var/turf/target_shove_turf = get_step(target.loc, shove_dir)
	var/turf/target_old_turf = target.loc

	//Are we hitting anything? or
	if(shove_flags & SHOVE_CAN_MOVE)
		if(SEND_SIGNAL(target_shove_turf, COMSIG_LIVING_DISARM_PRESHOVE, src, target, weapon) & COMSIG_LIVING_ACT_SOLID)
			shove_flags |= SHOVE_BLOCKED
		else
			target.Move(target_shove_turf, shove_dir)
			if(get_turf(target) == target_old_turf)
				shove_flags |= SHOVE_BLOCKED

	if(!(shove_flags & SHOVE_BLOCKED))
		target.setGrabState(GRAB_PASSIVE)

	//Directional checks to make sure that we're not shoving through a windoor or something like that
	if((shove_flags & SHOVE_BLOCKED) && (shove_dir in GLOB.cardinals))
		var/target_turf = get_turf(target)
		for(var/obj/obj_content in target_turf)
			if(obj_content.flags_1 & ON_BORDER_1 && obj_content.dir == shove_dir && obj_content.density)
				shove_flags |= SHOVE_DIRECTIONAL_BLOCKED
				break
		if(target_turf != target_shove_turf && !(shove_flags & SHOVE_DIRECTIONAL_BLOCKED)) //Make sure that we don't run the exact same check twice on the same tile
			for(var/obj/obj_content in target_shove_turf)
				if(obj_content.flags_1 & ON_BORDER_1 && obj_content.dir == REVERSE_DIR(shove_dir) && obj_content.density)
					shove_flags |= SHOVE_DIRECTIONAL_BLOCKED
					break

	if((shove_flags & SHOVE_BLOCKED) && target_shove_turf?.density && ishuman(target))
		cyberpunk_city_witness_event("толчок в стену", target, src, target)
	// A direct shove is felt even without damage or a wall. Collision handlers can return early.
	target.cyb_staff_injured_by(src, inflicted_injury = FALSE, reason = "толчок")
	if(shove_flags & SHOVE_CAN_HIT_SOMETHING)
		//Don't hit people through windows, ok?
		if(!(shove_flags & SHOVE_DIRECTIONAL_BLOCKED) && (SEND_SIGNAL(target_shove_turf, COMSIG_LIVING_DISARM_COLLIDE, src, target, shove_flags, weapon) & COMSIG_LIVING_SHOVE_HANDLED))
			return
		if((shove_flags & SHOVE_BLOCKED) && !(shove_flags & (SHOVE_KNOCKDOWN_BLOCKED|SHOVE_CAN_KICK_SIDE)))
			var/knocked_down = target.Knockdown(SHOVE_KNOCKDOWN_SOLID, daze_amount = 3 SECONDS)
			target.visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] толкает [target.declent_ru(ACCUSATIVE)], сбивая [target.ru_p_them()] с ног!"),
				span_userdanger("Вы сбиты с ног от толчка [declent_ru(GENITIVE)]!"), span_hear("Вы слышите агрессивное шарканье с последующим громким стуком!"), COMBAT_MESSAGE_RANGE, src)
			to_chat(src, span_danger("Вы толкаете [target.declent_ru(ACCUSATIVE)], сбивая [target.ru_p_them()] с ног!"))
			log_combat(src, target, "shoved", "[knocked_down ? "knocking them down[weapon ? " with [weapon]" : ""]" : ""]")
			return

	if(shove_flags & SHOVE_CAN_KICK_SIDE) //KICK HIM IN THE NUTS
		if(target.Paralyze(SHOVE_CHAIN_PARALYZE))
			target.apply_status_effect(/datum/status_effect/no_side_kick)
			target.visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] пинает [target.declent_ru(ACCUSATIVE)] в [target.ru_p_them()] бок!"),
							span_userdanger("[capitalize(declent_ru(NOMINATIVE))] пинает вас в ваш бок!"), span_hear("Вы слышите агрессивное шарканье с последующим громким стуком!"), COMBAT_MESSAGE_RANGE, src)
			to_chat(src, span_danger("Вы пинаете [target.declent_ru(ACCUSATIVE)] в [target.ru_p_them()] бок!"))
			addtimer(CALLBACK(target, TYPE_PROC_REF(/mob/living, SetKnockdown), 0), SHOVE_CHAIN_PARALYZE)
			log_combat(src, target, "kicks", "onto their side (paralyzing)")
			return

	target.get_shoving_message(src, weapon, shove_flags)

	//Take their lunch money
	var/datum/target_held_item = target.get_active_held_item()
	var/append_message = weapon ? " with [weapon]" : ""
	// If it's in our typecache, they're staggered and it exists, disarm. If they're knocked down, disarm too.
	if(target_held_item && ((target.get_timed_status_effect_duration(/datum/status_effect/staggered) && is_type_in_typecache(target_held_item, GLOB.shove_disarming_types)) || target.body_position == LYING_DOWN))
		target.dropItemToGround(target_held_item)
		append_message = "causing [target.p_them()] to drop [target_held_item]"
		target.visible_message(span_danger("[capitalize(target.declent_ru(NOMINATIVE))] роняет [target_held_item.declent_ru(ACCUSATIVE)]!"),
			span_warning("Вы роняете [target_held_item.declent_ru(ACCUSATIVE)]!"), null, COMBAT_MESSAGE_RANGE)

	if(shove_flags & SHOVE_CAN_STAGGER)
		target.adjust_staggered_up_to(STAGGERED_SLOWDOWN_LENGTH, 10 SECONDS)

	log_combat(src, target, "shoved", append_message)

///Check if the universal conditions for disarming/shoving are met.
/mob/living/proc/can_disarm(mob/living/target)
	if(body_position != STANDING_UP || src == target || loc == target.loc)
		return FALSE
	return TRUE

///Check if there's anything that could stop the knockdown from being shoved into something or someone.
/mob/living/proc/get_shove_flags(mob/living/shover, obj/item/weapon)
	if(shover.move_force >= move_resist)
		. |= SHOVE_CAN_MOVE
		if(!buckled)
			. |= SHOVE_CAN_HIT_SOMETHING
	if(HAS_TRAIT(src, TRAIT_BRAWLING_KNOCKDOWN_BLOCKED))
		. |= SHOVE_KNOCKDOWN_BLOCKED

///Send the chat feedback message for shoving
/mob/living/proc/get_shoving_message(mob/living/shover, obj/item/weapon, shove_flags)
	visible_message(span_danger("[capitalize(shover.declent_ru(NOMINATIVE))] толкает [declent_ru(ACCUSATIVE)][weapon ? " с помощью [weapon.declent_ru(GENITIVE)]" : ""]!"),
		span_userdanger("[capitalize(shover.declent_ru(NOMINATIVE))] толкает вас[weapon ? " с помощью [weapon.declent_ru(GENITIVE)]" : ""]!"), span_hear("Вы слышите агрессивное шарканье!"), COMBAT_MESSAGE_RANGE, shover)
	to_chat(shover, span_danger("Вы толкаете [declent_ru(ACCUSATIVE)][weapon ? " с помощью [weapon.declent_ru(GENITIVE)]" : ""]!"))

/// Evasion V unlocks blind dodges, thrown objects and shots. It never grants a free dodge.
/mob/living/proc/can_cyberpunk_dodge_attack(atom/hit_by, attack_type)
	if(!has_active_cyberpunk_dodge() || !can_dodge())
		return FALSE
	var/dodge_level = get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 5)
	if(attack_type == PROJECTILE_ATTACK || attack_type == THROWN_PROJECTILE_ATTACK)
		return dodge_level >= 3
	return dodge_level >= 1 || (hit_by && in_code_fov(hit_by))

/mob/living/proc/check_block(atom/hit_by, damage, attack_text = "атаку", attack_type = MELEE_ATTACK, armour_penetration = 0, damage_type = BRUTE, defense_break = null, grab_attempt = FALSE)
	if(SEND_SIGNAL(src, COMSIG_LIVING_CHECK_BLOCK, hit_by, damage, attack_text, attack_type, armour_penetration, damage_type) & SUCCESSFUL_BLOCK)
		return SUCCESSFUL_BLOCK
	if(consume_cyberpunk_defense_breach(hit_by))
		return FAILED_BLOCK
	if(defense_break == "dodge" && has_active_cyberpunk_dodge())
		var/weapon_break_bonus = get_cyberpunk_incoming_weapon_defense_break_bonus(hit_by)
		if(weapon_break_bonus > 0 && prob(weapon_break_bonus))
			cyberpunk_dodge_until = 0
			report_cyberpunk_defense_break(hit_by, "dodge")
			return FAILED_BLOCK
	// Shots use the perk-gated dodge in bullet_act. Thrown items still use this check.
	if(attack_type != PROJECTILE_ATTACK && can_cyberpunk_dodge_attack(hit_by, attack_type))
		var/dodge_chance = clamp(round((20 + get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 1)) * get_cyberpunk_inspiration_guard_multiplier()) + cp13_vox_reflex_bonus(), 5, 95)
		if(prob(dodge_chance))
			cyberpunk_dodge_until = 0
			visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] dodges [attack_text]!"), span_notice("You dodge [attack_text]."))
			reward_character_check_experience(SKILL_EVASION, max(1, damage), FALSE, 1)
			consume_cyberpunk_inspiration_guard("dodge")
			handle_cyberpunk_successful_dodge(hit_by, attack_text, grab_attempt, damage)
			return SUCCESSFUL_BLOCK
		cyberpunk_dodge_until = 0

	return FAILED_BLOCK

/mob/living/proc/get_cyberpunk_incoming_weapon_defense_break_bonus(atom/hit_by)
	var/obj/item/attacking_item = hit_by
	if(!istype(attacking_item))
		return 0
	var/mob/living/attacker = get(attacking_item, /mob/living)
	if(!attacker)
		return 0
	var/weapon_skill = attacking_item.get_cyberpunk_weapon_skill()
	if(!weapon_skill)
		return 0
	return attacker.get_weapon_skill_defense_break_bonus(weapon_skill)

/mob/living/proc/report_cyberpunk_defense_break(atom/hit_by, defense_type)
	var/mob/living/attacker = isliving(hit_by) ? hit_by : null
	if(!attacker && isitem(hit_by))
		var/obj/item/attacking_item = hit_by
		attacker = isliving(attacking_item.loc) ? attacking_item.loc : null

	var/attack_name = defense_type == "parry" ? "хитрый удар" : "быстрый удар"
	var/defense_name = defense_type == "parry" ? "парирование" : "уворот"
	var/attempt_name = defense_type == "parry" ? "парировать" : "уклониться"
	if(attacker && attacker != src)
		visible_message(
			span_warning("[capitalize(attacker.declent_ru(NOMINATIVE))] прерывает [defense_name] [declent_ru(GENITIVE)] через [attack_name]!"),
			span_warning("Вы пытаетесь [attempt_name], но [attacker.declent_ru(NOMINATIVE)] прерывает вашу защиту через [attack_name]."),
			ignored_mobs = attacker,
		)
		to_chat(attacker, span_notice("Ваш [attack_name] прерывает [defense_name] [declent_ru(GENITIVE)]."))
		return
	visible_message(
		span_warning("[capitalize(declent_ru(NOMINATIVE))] пытается [attempt_name], но [attack_name] прерывает защиту!"),
		span_warning("Вы пытаетесь [attempt_name], но [attack_name] прерывает вашу защиту."),
	)

/mob/living/proc/handle_cyberpunk_successful_dodge(atom/hit_by, attack_text = "attack", grab_attempt = FALSE, incoming_damage = 0)
	try_cyberpunk_successful_dodge_move(hit_by)
	var/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/reflex_implant = get_organ_by_type(/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov)
	reflex_implant?.open_aim_window()
	var/mob/living/attacker = isliving(hit_by) ? hit_by : null
	if(attacker)
		if(attacker != src && has_character_giga_perk(ATTRIBUTE_DEXTERITY) && incoming_damage > 0 && prob(get_character_skill_level(SKILL_EVASION) * 15))
			attacker.apply_damage(max(1, incoming_damage), BRUTE)
			visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))]'s dodge turns [attacker.declent_ru(GENITIVE)] attack back on themself!"), span_notice("Your dodge turns [attacker.declent_ru(GENITIVE)] attack back on them."))

		var/stagger_chance = get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 3)
		if(stagger_chance > 0)
			var/list/stagger_check = get_character_perk_check_result(SKILL_EVASION, 3, probability = stagger_chance)
			if(stagger_check?["passed"])
				attacker.adjust_staggered_up_to(2 SECONDS, 6 SECONDS)
				visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))]'s dodge makes [attacker.declent_ru(ACCUSATIVE)] stagger!"), span_notice("Your dodge makes [attacker.declent_ru(ACCUSATIVE)] stagger."))

		if(grab_attempt)
			var/self_grab_chance = get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 4)
			if(self_grab_chance > 0)
				var/list/self_grab_check = get_character_perk_check_result(SKILL_EVASION, 4, probability = self_grab_chance)
				if(self_grab_check?["passed"])
					attacker.stop_pulling()
					attacker.changeNext_move(CLICK_CD_GRABBING)
					attacker.adjust_staggered_up_to(1 SECONDS, 4 SECONDS)
					visible_message(span_warning("[capitalize(attacker.declent_ru(NOMINATIVE))] misses [declent_ru(ACCUSATIVE)] and catches themselves!"), span_notice("You slip away and [attacker.declent_ru(NOMINATIVE)] catches themselves."))

	var/invis_chance = get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 6, "value_1")
	if(invis_chance <= 0)
		return
	var/list/invis_check = get_character_perk_check_result(SKILL_EVASION, 6, probability = invis_chance)
	if(!invis_check?["passed"])
		return
	var/invis_duration = get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 6, "value_2")
	if(apply_cyberpunk_evasion_invisibility(invis_duration SECONDS))
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] vanishes after dodging [attack_text]!"), span_notice("You vanish after dodging [attack_text]."))

/mob/living/proc/try_cyberpunk_successful_dodge_move(atom/hit_by)
	if(get_cyberpunk_skill_perk_bonus(SKILL_EVASION, 5) >= 2)
		return FALSE
	if(!isturf(loc) || buckled)
		return FALSE

	var/list/directions = list()
	var/away_dir = hit_by ? get_dir(hit_by, src) : 0
	if(away_dir)
		if(away_dir in GLOB.cardinals)
			directions += turn(away_dir, 90)
			directions += turn(away_dir, -90)
		else
			for(var/direction in GLOB.cardinals)
				if(away_dir & direction)
					directions += REVERSE_DIR(direction)
		directions += away_dir

	for(var/direction in GLOB.alldirs)
		if(!(direction in directions))
			directions += direction

	var/old_dir = dir
	var/turf/old_turf = get_turf(src)
	for(var/direction in directions)
		var/turf/target_turf = get_step(src, direction)
		if(!target_turf || target_turf == old_turf || target_turf.is_blocked_turf(source_atom = src))
			continue
		if(forceMove(target_turf) && get_turf(src) != old_turf)
			setDir(old_dir)
			return TRUE
	setDir(old_dir)
	return FALSE

/mob/living/proc/apply_cyberpunk_evasion_invisibility(duration)
	if(duration <= 0)
		return FALSE
	var/expire_at = world.time + duration
	cyberpunk_evasion_invisible_until = max(cyberpunk_evasion_invisible_until, expire_at)
	SetInvisibility(INVISIBILITY_MAXIMUM, "cyberpunk_evasion")
	addtimer(CALLBACK(src, PROC_REF(end_cyberpunk_evasion_invisibility), expire_at), duration, TIMER_STOPPABLE)
	return TRUE

/mob/living/proc/end_cyberpunk_evasion_invisibility(expire_at)
	if(QDELETED(src) || world.time < cyberpunk_evasion_invisible_until || expire_at < cyberpunk_evasion_invisible_until)
		return
	cyberpunk_evasion_invisible_until = 0
	RemoveInvisibility("cyberpunk_evasion")

/mob/living/proc/apply_cyberpunk_defense_breach(mob/living/parrier, duration = 5 SECONDS)
	if(!parrier || duration <= 0)
		return FALSE
	cyberpunk_defense_breached_by = parrier
	cyberpunk_defense_breach_until = world.time + duration
	to_chat(src, span_warning("[capitalize(parrier.declent_ru(NOMINATIVE))] opens a breach in your defense."))
	to_chat(parrier, span_notice("You open a breach in [declent_ru(GENITIVE)] defense."))
	return TRUE

/mob/living/proc/consume_cyberpunk_defense_breach(atom/hit_by)
	if(world.time > cyberpunk_defense_breach_until || hit_by != cyberpunk_defense_breached_by)
		return FALSE
	cyberpunk_defense_breached_by = null
	cyberpunk_defense_breach_until = 0
	to_chat(src, span_warning("Your defense breach is exploited."))
	if(isliving(hit_by))
		var/mob/living/attacker = hit_by
		to_chat(attacker, span_notice("You exploit [declent_ru(GENITIVE)] defense breach."))
	return TRUE

/mob/living/proc/hypnosis_vulnerable()
	if(HAS_MIND_TRAIT(src, TRAIT_UNCONVERTABLE))
		return FALSE
	if(has_status_effect(/datum/status_effect/hallucination) || has_status_effect(/datum/status_effect/drugginess))
		return TRUE
	if(IsSleeping() || IsUnconscious())
		return TRUE
	if(HAS_TRAIT(src, TRAIT_DUMB))
		return TRUE
	if(mob_mood && mob_mood.sanity < SANITY_UNSTABLE)
		return TRUE
