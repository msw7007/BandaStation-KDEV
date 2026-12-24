
#define DUALWIELD_PENALTY_EXTRA_MULTIPLIER 1.4
#define FIRING_PIN_REMOVAL_DELAY 50

/obj/item/gun
	name = "gun"
	desc = "Это пушка. Пушка-фигнюшка."
	icon = 'icons/obj/weapons/guns/ballistic.dmi'
	icon_state = "revolver"
	inhand_icon_state = "gun"
	worn_icon_state = "gun"
	abstract_type = /obj/item/gun
	obj_flags = CONDUCTS_ELECTRICITY
	appearance_flags = TILE_BOUND|PIXEL_SCALE|LONG_GLIDE|KEEP_TOGETHER
	slot_flags = ITEM_SLOT_BELT
	custom_materials = list(/datum/material/iron=SHEET_MATERIAL_AMOUNT)
	w_class = WEIGHT_CLASS_NORMAL
	throwforce = 5
	throw_speed = 3
	throw_range = 5
	force = 5
	item_flags = NEEDS_PERMIT
	attack_verb_continuous = list("strikes", "hits", "bashes")
	attack_verb_simple = list("strike", "hit", "bash")
	action_slots = ALL

	// Muzzle Flash
	light_on = FALSE
	light_system = OVERLAY_LIGHT_DIRECTIONAL
	light_range = 3
	light_color = LIGHT_COLOR_ORANGE
	light_power = 0.5
	var/can_muzzle_flash = TRUE
	/// Muzzle Flash Duration
	var/light_time = 0.1 SECONDS

	var/gun_flags = NONE

	var/fire_sound = 'sound/items/weapons/gun/pistol/shot.ogg'
	var/vary_fire_sound = TRUE
	var/fire_sound_volume = 50
	var/dry_fire_sound = 'sound/items/weapons/gun/general/dry_fire.ogg'
	var/dry_fire_sound_volume = 30
	/// Whether or not a message is displayed when fired
	var/suppressed = SUPPRESSED_NONE
	var/can_suppress = FALSE
	var/suppressed_sound = 'sound/items/weapons/gun/general/heavy_shot_suppressed.ogg'
	var/suppressed_volume = 60
	/// Whether a gun can be unsuppressed. for ballistics, also determines if it generates a suppressor overlay
	var/can_unsuppress = TRUE

	var/clumsy_check = TRUE
	var/obj/item/ammo_casing/chambered = null
	trigger_guard = TRIGGER_GUARD_NORMAL //trigger guard on the weapon, hulks can't fire them with their big meaty fingers
	var/sawn_desc = null //description change if weapon is sawn-off
	var/sawn_off = FALSE
	var/burst_size = 1 //how large a burst is
	/// The receiver's ordinary selector stays intact when the barrel mode changes.
	var/cp13_active_mode
	var/cp13_preparing = FALSE
	var/cp13_salvo_size
	var/datum/cp13_smart_aim/cp13_aim
	/// Delay between shots in a burst.
	var/burst_delay = 2
	/// Delay between bursts (if burst-firing) or individual shots (if weapon is single-fire).
	var/fire_delay = 0 SECONDS
	var/firing_burst = 0 //Prevent the weapon from firing again while already firing
	/// firing cooldown, true if this gun shouldn't be allowed to manually fire
	var/fire_cd = 0
	var/weapon_weight = WEAPON_LIGHT
	///Can we hold up our target with this? Default to yes
	var/can_hold_up = TRUE
	/// If TRUE, and we aim at ourselves, it will initiate a do after to fire at ourselves.
	/// If FALSE it will just try to fire at ourselves straight up.
	var/doafter_self_shoot = TRUE

	/// If TRUE, will fire ITEM_INTERACT_BLOCKING (melee, etc) if the gun has a round already in the chamber, and is waiting to be fired (but cant, usually due to waiting on fire_delay).
	/// If FALSE, nothing changed.
	var/chambered_attack_block = FALSE

	/// Just 'slightly' snowflakey way to modify projectile damage for projectiles fired from this gun.
	var/projectile_damage_multiplier = 1

	/// Even snowflakier way to modify projectile wounding bonus/potential for projectiles fired from this gun.
	var/projectile_wound_bonus = 0

	/// The most reasonable way to modify projectile speed values for projectile fired from this gun. Honest.
	/// Lower values are worse, higher values are better.
	var/projectile_speed_multiplier = 1

	var/spread = 0 //Spread induced by the gun itself.
	var/randomspread = 1 //Set to 0 for shotguns. This is used for weapons that don't fire all their bullets at once.
	var/dual_wield_spread = 24 //additional spread when dual wielding

	///Screen shake when the weapon is fired
	var/recoil = 0
	///a multiplier of the duration the recoil takes to go back to normal view, this is (recoil*recoil_backtime_multiplier)+1
	var/recoil_backtime_multiplier = 1.5
	///this is how much deviation the gun recoil can have, recoil pushes the screen towards the reverse angle you shot + some deviation which this is the max.
	var/recoil_deviation = 20
	/// Used as the min value when calculating recoil
	/// Affected by a player's min_recoil_multiplier preference, so keep in mind it can ultimately be 0 regardless
	/// Often utilized as a "purely visual" form of recoil (as it can be disabled)
	var/min_recoil = 0

	lefthand_file = 'icons/mob/inhands/weapons/guns_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/guns_righthand.dmi'

	var/obj/item/firing_pin/pin = /obj/item/firing_pin //standard firing pin for most guns
	/// True if a gun dosen't need a pin, mostly used for abstract guns like tentacles and meathooks
	var/pinless = FALSE

	var/ammo_x_offset = 0 //used for positioning ammo count overlay on sprite
	var/ammo_y_offset = 0

	var/pb_knockback = 0

	/// What this gun says when it's gonna shoot inside mail.
	var/about_to_shoot_inside_mail_text = "Its trigger is already pulled!"

	/// Cooldown for the visible message sent from gun flipping.
	COOLDOWN_DECLARE(flip_cooldown)

/obj/item/gun/Initialize(mapload)
	if((slot_flags & ITEM_SLOT_BACK) || istype(src, /obj/item/gun/ballistic/rifle) || istype(src, /obj/item/gun/ballistic/shotgun))
		slot_flags = (slot_flags & ~ITEM_SLOT_BACK) | ITEM_SLOT_SHOULDERS
		slowdown += w_class >= WEIGHT_CLASS_HUGE ? 0.07 : 0.03
	. = ..()
	if(ispath(pin))
		pin = new pin
		pin.gun_insert(new_gun = src, starting = TRUE)

	add_seclight_point()
	add_bayonet_point()
	add_deep_lore()
	RegisterSignal(src, COMSIG_ITEM_IN_UNWRAPPED_TRAITOR_MAIL, PROC_REF(on_mail_unwrap))

/obj/item/gun/Destroy()
	cp13_reset_fire_mode()
	if(isobj(pin)) //Can still be the initial path, then we skip
		QDEL_NULL(pin)
	QDEL_NULL(chambered)
	return ..()

/obj/item/gun/apply_fantasy_bonuses(bonus)
	. = ..()
	fire_delay = modify_fantasy_variable("fire_delay", fire_delay, -bonus, 0)
	burst_delay = modify_fantasy_variable("burst_delay", burst_delay, -bonus, 0)
	projectile_damage_multiplier = modify_fantasy_variable("projectile_damage_multiplier", projectile_damage_multiplier, bonus/10, 0.1)

/obj/item/gun/remove_fantasy_bonuses(bonus)
	fire_delay = reset_fantasy_variable("fire_delay", fire_delay)
	burst_delay = reset_fantasy_variable("burst_delay", burst_delay)
	projectile_damage_multiplier = reset_fantasy_variable("projectile_damage_multiplier", projectile_damage_multiplier)
	return ..()

/// Handles adding [the seclite mount component][/datum/component/seclite_attachable] to the gun.
/// If the gun shouldn't have a seclight mount, override this with a return.
/// Or, if a child of a gun with a seclite mount has slightly different behavior or icons, extend this.
/obj/item/gun/proc/add_seclight_point()
	return

/// Similarly to add_seclight_point(), handles [the bayonet attachment component][/datum/component/bayonet_attachable]
/obj/item/gun/proc/add_bayonet_point()
	return

/// For when you want to add the lore element to a gun, this is the proc to use.
/obj/item/gun/proc/add_deep_lore()
	return

/obj/item/gun/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == pin)
		pin = null
	if(gone == chambered)
		chambered = null
		// Energy guns tear down their lens list before the last casing exits.
		if(!QDELETED(src))
			update_appearance()

/// Clears var and updates icon.
/obj/item/gun/proc/clear_suppressor()
	if(!can_unsuppress)
		return
	suppressed = SUPPRESSED_NONE
	update_appearance()

/obj/item/gun/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	. = ..()
	if(isliving(hit_atom))
		var/mob/living/thrower = throwingdatum?.get_thrower()
		if(!isliving(thrower))
			return
		toss_gun_hard(thrower, hit_atom)

/obj/item/gun/proc/toss_gun_hard(mob/living/thrower, mob/living/target) //throw a gun at them. They don't expect it.
	if(isnull(thrower))
		return FALSE
	if(!HAS_TRAIT(thrower, TRAIT_TOSS_GUN_HARD))
		return FALSE
	target.Knockdown(0.5 SECONDS)
	target.apply_damage(damage = max(w_class * 5 - throwforce, 10), damagetype = BRUTE, def_zone = thrower.zone_selected, wound_bonus = CANT_WOUND, attacking_item = src)
	return TRUE

/obj/item/gun/examine(mob/user)
	. = ..()
	if(cyberpunk_weapon_assembled && is_cyberpunk_modular_weapon())
		. += span_notice(cp13_passive_profile())
	var/mode_info = cp13_mode_description()
	if(mode_info)
		. += span_info("<b>СКМ по оружию в активной руке</b> — [mode_info] Сейчас [cp13_active_mode ? "включено" : "выключено"].")
	if(!pinless)
		if(pin)
			. += "Установлен [pin.declent_ru(NOMINATIVE)]."
			if(pin.pin_removable)
				. += span_info("[capitalize(pin.declent_ru(NOMINATIVE))] снимается с помощью <b>инструментов</b>.")
			else
				. += span_info("Кажется, что крепление [capitalize(pin.declent_ru(GENITIVE))] слишком крепко, [pin.ru_p_them()] невозможно снять.")
		else
			. += "It doesn't have a <b>firing pin</b> installed, and won't fire."

	var/healthpercent = (atom_integrity/max_integrity) * 100
	switch(healthpercent)
		if(60 to 95)
			. += span_info("Имеет незначительные повреждения.")
		if(25 to 60)
			. += span_warning("Имеет значительные повреждения.")
		if(0 to 25)
			. += span_boldwarning("Разваливается на части!")

//called after the gun has successfully fired its chambered ammo.
/obj/item/gun/proc/process_chamber(empty_chamber = TRUE, from_firing = TRUE, chamber_next_round = TRUE)
	handle_chamber(empty_chamber, from_firing, chamber_next_round)
	SEND_SIGNAL(src, COMSIG_GUN_CHAMBER_PROCESSED)

/obj/item/gun/proc/handle_chamber(empty_chamber = TRUE, from_firing = TRUE, chamber_next_round = TRUE)
	return

//check if there's enough ammo/energy/whatever to shoot one time
//i.e if clicking would make it shoot
/obj/item/gun/proc/can_shoot()
	return TRUE

/obj/item/gun/proc/tk_firing(mob/living/user)
	return !user.contains(src)

/obj/item/gun/proc/shoot_with_empty_chamber(mob/living/user as mob|obj)
	balloon_alert_to_hearers("*щёлк*")
	playsound(src, dry_fire_sound, dry_fire_sound_volume, TRUE)

/obj/item/gun/proc/fire_sounds()
	if(cp13_suppression())
		playsound(src, suppressed_sound, suppressed_volume, vary_fire_sound, ignore_walls = FALSE, extrarange = SILENCED_SOUND_EXTRARANGE, falloff_distance = 0)
	else
		playsound(src, fire_sound, fire_sound_volume, vary_fire_sound)

/obj/item/gun/proc/muzzle_flash_on()
	if (can_muzzle_flash)
		set_light_on(TRUE)
		addtimer(CALLBACK(src, PROC_REF(muzzle_flash_off)), light_time, TIMER_UNIQUE | TIMER_OVERRIDE)
	else
		muzzle_flash_off()

/obj/item/gun/proc/muzzle_flash_off()
	set_light_on(FALSE)

/obj/item/gun/proc/shoot_live_shot(mob/living/user, pointblank = FALSE, atom/pbtarget = null, message = TRUE)
	if(user && !tk_firing(user))
		var/mob/living/shot_target = isliving(pbtarget) ? pbtarget : null
		cyberpunk_city_witness_event("выстрел", user, user, shot_target, cp13_suppression() ? 0 : 7, 3)
	if(!tk_firing(user))
		var/actual_angle = get_angle((user || get_turf(src)), pbtarget)
		simulate_recoil(user, recoil, actual_angle)
	if(cp13_active_mode == CYBERPUNK_CORP_BENN)
		// Subtypes can override fire_sounds without honouring a suppressor.
		playsound(src, suppressed_sound, suppressed_volume, vary_fire_sound, ignore_walls = FALSE, extrarange = SILENCED_SOUND_EXTRARANGE, falloff_distance = 0)
	else
		fire_sounds()
	if(cyberpunk_weapon_form)
		apply_cyberpunk_active_wear(user, pbtarget)
	if(cp13_active_mode != CYBERPUNK_CORP_BENN)
		muzzle_flash_on()
	if(cp13_suppression() || !message)
		return FALSE
	if(tk_firing(user))
		visible_message(
			span_danger("[capitalize(declent_ru(NOMINATIVE))] стреляет [user.ru_p_themselves()] по себе [pointblank ? " в упор по [pbtarget.declent_ru(DATIVE)]!" : "!"]"),
			blind_message = span_hear("Вы слышите выстрел!"),
			vision_distance = COMBAT_MESSAGE_RANGE
		)
	else if(pointblank)
		if(user == pbtarget)
			user.visible_message(
				span_danger("[capitalize(user.declent_ru(NOMINATIVE))] стреляет [declent_ru(GENITIVE)] в упор [user.ru_p_themselves()] по себе!"),
				span_userdanger("Вы стреляете из [declent_ru(GENITIVE)] в упор по себе!"),
				span_hear("Вы слышите выстрел!"),
				vision_distance = COMBAT_MESSAGE_RANGE,
				visible_message_flags = ALWAYS_SHOW_SELF_MESSAGE,
			)
		else
			user.visible_message(
				span_danger("[capitalize(user.declent_ru(NOMINATIVE))] стреляет из [declent_ru(GENITIVE)] в упор по [pbtarget.declent_ru(DATIVE)]!"),
				span_danger("Вы стреляете из [declent_ru(GENITIVE)] в упор по [pbtarget.declent_ru(DATIVE)]!"),
				span_hear("Вы слышите выстрел!"),
				vision_distance = COMBAT_MESSAGE_RANGE,
				ignored_mobs = pbtarget,
				visible_message_flags = ALWAYS_SHOW_SELF_MESSAGE,
			)
			to_chat(pbtarget, span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] стреляет из [declent_ru(GENITIVE)] в упор по вам!"))
		if(pb_knockback > 0 && ismob(pbtarget))
			var/mob/PBT = pbtarget
			var/atom/throw_target = get_edge_target_turf(PBT, user.dir)
			PBT.throw_at(throw_target, pb_knockback, 2)
	else if(!tk_firing(user))
		user.visible_message(
			span_danger("[capitalize(user.declent_ru(NOMINATIVE))] стреляет из [declent_ru(GENITIVE)]!"),
			span_userdanger("Вы стреляете из [declent_ru(GENITIVE)]!"),
			span_hear("Вы слышите выстрел!"),
			vision_distance = COMBAT_MESSAGE_RANGE,
			ignored_mobs = user,
			visible_message_flags = ALWAYS_SHOW_SELF_MESSAGE,
		)

	if(chambered?.integrity_damage)
		take_damage(chambered.integrity_damage, sound_effect = FALSE)
	return TRUE

/obj/item/gun/atom_destruction(damage_flag)
	if(!isliving(loc))
		return ..()
	var/mob/living/holder = loc
	if(holder.is_holding(src) && holder.stat < UNCONSCIOUS)
		to_chat(holder, span_boldwarning("[capitalize(declent_ru(NOMINATIVE))] ломается!"))
		holder.playsound_local(get_turf(src), 'sound/items/weapons/smash.ogg', 50, TRUE)
	return ..()

/obj/item/gun/emp_act(severity)
	. = ..()
	if(!(. & EMP_PROTECT_CONTENTS))
		for(var/obj/inside in contents)
			inside.emp_act(severity)

/obj/item/gun/attack_self_secondary(mob/user, modifiers)
	. = ..()
	if(.)
		return

	if(pinless)
		return

	if(!HAS_TRAIT(user, TRAIT_GUNFLIP))
		return

	SpinAnimation(4, 2) // The spin happens regardless of the cooldown

	if(!COOLDOWN_FINISHED(src, flip_cooldown))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	COOLDOWN_START(src, flip_cooldown, 3 SECONDS)
	if(HAS_TRAIT(user, TRAIT_CLUMSY) && prob(40))
		// yes this will sound silly for bows and wands, but that's a "gun" moment for you
		user.visible_message(
			span_danger("While trying to flip [src] [user] pulls the trigger accidentally!"),
			span_userdanger("While trying to flip [src] you pull the trigger accidentally!"),
		)
		process_fire(user, user, FALSE, user.get_random_valid_zone(even_weights = TRUE))
		user.dropItemToGround(src, TRUE)
	else
		user.visible_message(
			span_notice("[capitalize(user.declent_ru(NOMINATIVE))] крутит [declent_ru(ACCUSATIVE)] вокруг пальца. Это довольно круто."),
			span_notice("Вы крутите [declent_ru(ACCUSATIVE)] вокруг пальца. Это довольно круто."),
		)
		playsound(src, 'sound/items/handling/ammobox_pickup.ogg', 20, FALSE)

	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/item/gun/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/fired = try_fire_gun(interacting_with, user, list2params(modifiers))
	if(!fired && chambered_attack_block == TRUE && can_shoot() && isliving(interacting_with))
		return ITEM_INTERACT_BLOCKING
	return fired

/obj/item/gun/interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	if(user.combat_mode && isliving(interacting_with))
		return ITEM_INTERACT_SKIP_TO_ATTACK // Gun bash / bayonet attack

	if(!can_hold_up || !isliving(interacting_with))
		return interact_with_atom(interacting_with, user, modifiers)

	var/datum/component/gunpoint/gunpoint_component = user.GetComponent(/datum/component/gunpoint)
	if (gunpoint_component)
		balloon_alert(user, "вы уже держите [gunpoint_component.target == interacting_with ? "[gunpoint_component.target.ru_p_them()]" : "кого-то"] на прицеле!")
		return ITEM_INTERACT_BLOCKING
	if (user == interacting_with)
		balloon_alert(user, "вы не можете держать себя на прицеле!")
		return ITEM_INTERACT_BLOCKING

	var/aim_flags = user.can_cyberpunk_move_while_aiming(src) ? IGNORE_USER_LOC_CHANGE : NONE
	if(do_after(user, 0.5 SECONDS * user.get_cyberpunk_gunpoint_time_multiplier(src), interacting_with, timed_action_flags = aim_flags))
		user.AddComponent(/datum/component/gunpoint, interacting_with, src)
		user.reward_character_check_experience(SKILL_PRECISE_WEAPON, 3, FALSE, 1)
	return ITEM_INTERACT_SUCCESS

/obj/item/gun/ranged_interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	return try_fire_gun(interacting_with, user, list2params(modifiers))

/obj/item/gun/ranged_interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	if(IN_GIVEN_RANGE(user, interacting_with, user.get_cyberpunk_gunpoint_range(src)))
		return interact_with_atom_secondary(interacting_with, user, modifiers)
	return ..()

/obj/item/gun/proc/try_fire_gun(atom/target, mob/living/user, params)
	return fire_gun(target, user, user.Adjacent(target), params)

/obj/item/gun/proc/fire_gun(atom/target, mob/living/user, flag, params)
	if(QDELETED(target) || cp13_preparing || (cp13_active_mode && fire_cd))
		return NONE
	if(firing_burst)
		return NONE
	if(!can_use_cyberpunk_weapon(user))
		return ITEM_INTERACT_BLOCKING

	if(SEND_SIGNAL(user, COMSIG_MOB_TRYING_TO_FIRE_GUN, src, target, flag, params) & COMPONENT_CANCEL_GUN_FIRE)
		return NONE

	if(SEND_SIGNAL(src, COMSIG_GUN_TRY_FIRE, user, target, flag, params) & COMPONENT_CANCEL_GUN_FIRE)
		return NONE
	if(flag) //It's adjacent, is the user, or is on the user's person
		if(target in user.contents) //can't shoot stuff inside us.
			return NONE
		if(!ismob(target)) //melee attack
			return NONE
		if(target == user && (user.zone_selected != BODY_ZONE_PRECISE_MOUTH && doafter_self_shoot)) //so we can't shoot ourselves (unless mouth selected)
			return NONE

	if(istype(user))//Check if the user can use the gun, if the user isn't alive(turrets) assume it can.
		var/mob/living/L = user
		if(!can_trigger_gun(L))
			return NONE

	if(flag && doafter_self_shoot && user.zone_selected == BODY_ZONE_PRECISE_MOUTH)
		return handle_suicide(user, target, params)

	if(!can_shoot()) //Just because you can pull the trigger doesn't mean it can shoot.
		shoot_with_empty_chamber(user)
		return user.combat_mode ? ITEM_INTERACT_SKIP_TO_ATTACK : ITEM_INTERACT_BLOCKING

	if(check_botched(user, target))
		return NONE

	var/obj/item/bodypart/other_hand = user.has_hand_for_held_index(user.get_inactive_hand_index()) //returns non-disabled inactive hands
	if(weapon_weight == WEAPON_HEAVY && (user.get_inactive_held_item() || !other_hand))
		balloon_alert(user, "нужно обе руки!")
		return ITEM_INTERACT_BLOCKING
	//DUAL (or more!) WIELDING
	var/bonus_spread = 0
	var/loop_counter = 0
	if(user.combat_mode && !HAS_TRAIT(user, TRAIT_NO_GUN_AKIMBO))
		for(var/obj/item/gun/gun in user.held_items)
			if(gun == src || gun.weapon_weight >= WEAPON_MEDIUM)
				continue
			else if(gun.can_trigger_gun(user, akimbo_usage = TRUE))
				bonus_spread += dual_wield_spread
				loop_counter++
				addtimer(CALLBACK(gun, TYPE_PROC_REF(/obj/item/gun, process_fire), target, user, TRUE, params, null, bonus_spread), loop_counter)

	return process_fire(target, user, TRUE, params, null, bonus_spread)

/obj/item/gun/proc/check_botched(mob/living/user, atom/target)
	if(clumsy_check)
		if(istype(user))
			if(HAS_TRAIT(user, TRAIT_CLUMSY) && prob(40))
				var/target_zone = user.get_random_valid_zone(blacklisted_parts = list(BODY_ZONE_CHEST, BODY_ZONE_HEAD, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM), even_weights = TRUE, bypass_warning = TRUE)
				if(!target_zone)
					return
				to_chat(user, span_userdanger("Вы стреляете себе в ногу из [declent_ru(GENITIVE)]!"))
				process_fire(user, user, FALSE, null, target_zone)
				SEND_SIGNAL(user, COMSIG_MOB_CLUMSY_SHOOT_FOOT)
				if(!tk_firing(user) && !HAS_TRAIT(src, TRAIT_NODROP))
					user.dropItemToGround(src, TRUE)
				return TRUE

/obj/item/gun/can_trigger_gun(mob/living/user, akimbo_usage)
	. = ..()
	if(!handle_pins(user))
		return FALSE

/obj/item/gun/proc/handle_pins(mob/living/user)
	if(pinless)
		return TRUE
	if(pin)
		if(pin.pin_auth(user) || (pin.obj_flags & EMAGGED))
			return TRUE
		else
			pin.auth_fail(user)
			return FALSE
	else
		to_chat(user, span_warning("Спусковой крючок [declent_ru(GENITIVE)] заблокирован. Это оружие не имеет установленный ударник!"))
		balloon_alert(user, "спуск не работает, нужен ударник!")
	return FALSE

/// Called to put ammo back in a gun which recharges itself, should call super if successful
/obj/item/gun/proc/recharge_newshot()
	SEND_SIGNAL(src, COMSIG_GUN_REPLENISHED_CHARGE)

/obj/item/gun/proc/process_burst(mob/living/user, atom/target, message = TRUE, params=null, zone_override = "", random_spread = 0, burst_spread_mult = 0, iteration = 0)
	if(!user || !firing_burst || QDELETED(target) || (cp13_active_mode && (!user.is_holding(src) || user.incapacitated || cyberpunk_broken)))
		firing_burst = FALSE
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/npc = user
	var/mob/living/living_target = target
	if(istype(npc) && !npc.client && (npc.cyberpunk_staff_slot?.role in list("guard", "police")) && istype(living_target) && (living_target.stat == DEAD || HAS_TRAIT(living_target, TRAIT_CRITICAL_CONDITION)))
		firing_burst = FALSE
		return FALSE
	if(!issilicon(user))
		if(iteration > 1 && !(user.is_holding(src))) //for burst firing
			firing_burst = FALSE
			return FALSE
	if(!chambered?.loaded_projectile)
		shoot_with_empty_chamber(user)
		firing_burst = FALSE
		return FALSE

	if(HAS_TRAIT(user, TRAIT_PACIFISM) && chambered.harmful) // Is the bullet chambered harmful?
		to_chat(user, span_warning("Летальный снаряд заряжен в [declent_ru(PREPOSITIONAL)]! Вы не хотите рисковать причинить кому-то вред..."))
		firing_burst = FALSE
		return FALSE

	var/sprd = 0
	if(randomspread)
		sprd = round((rand(0, 1) - 0.5) * DUALWIELD_PENALTY_EXTRA_MULTIPLIER * (random_spread))
	else //Smart spread
		sprd = round((((burst_spread_mult/(cp13_salvo_size || burst_size)) * iteration) - (0.5 + (burst_spread_mult * 0.25))) * (random_spread))
	before_firing(target,user)
	if(!chambered.fire_casing(target, user, params, 0, cp13_suppression(), zone_override, sprd, src))
		shoot_with_empty_chamber(user)
		firing_burst = FALSE
		return FALSE
	shoot_live_shot(user, get_dist(user, target) <= 1, target, message)
	if (iteration >= (cp13_salvo_size || burst_size))
		firing_burst = FALSE

	// A pump or bolt cycles only between the rounds of a doubled volley.
	// After its last round the shooter must rack the weapon normally.
	var/obj/item/gun/ballistic/manual = src
	var/auto_cycle = cp13_active_mode == CYBERPUNK_CORP_RYAZNOV && firing_burst && istype(manual) && !manual.semi_auto
	process_chamber(from_firing = !auto_cycle)
	update_appearance()
	return TRUE

/**
 * Calculates the final recoil value applied when firing a gun.
 *
 * Arguments:
 * * user - The living mob attempting to fire the gun. Used for preference lookups.
 * * recoil_amount - The raw recoil value to be processed before clamping.
 *
 * Returns:
 * The clamped recoil value after applying all modifiers.
 */
/obj/item/gun/proc/calculate_recoil(mob/living/user, recoil_amount = 0)
	var/used_min_recoil = min_recoil
	if(user.client)
		used_min_recoil *= (user.client.prefs.read_preference(/datum/preference/numeric/min_recoil_multiplier) / 100)
	var/final_recoil = clamp(recoil_amount, used_min_recoil, INFINITY)
	var/obj/item/organ/cyberimp/arm/shock_absorber/damper = get_cp13_arm_implant_for_item(user, src, /obj/item/organ/cyberimp/arm/shock_absorber)
	if(damper?.try_cp13_implant_energy(0.5))
		final_recoil *= damper.recoil_multiplier
	return final_recoil

/**
 * Simulates firearm recoil and applies camera feedback when firing.
 *
 * Arguments:
 * * user - The mob firing the gun. Used for recoil calculation and camera shake.
 * * recoil_amount - The base recoil value before modifiers.
 * * firing_angle - The firing direction used to determine camera kick direction.
 */
/obj/item/gun/proc/simulate_recoil(mob/living/user, recoil_amount = 0, firing_angle)
	var/total_recoil = calculate_recoil(user, recoil_amount)

	var/actual_angle = firing_angle + rand(-recoil_deviation, recoil_deviation) + 180
	if(actual_angle > 360)
		actual_angle -= 360
	if(total_recoil > 0)
		recoil_camera(user, total_recoil + 1, (total_recoil * recoil_backtime_multiplier)+1, total_recoil, actual_angle)

///returns true if the gun successfully fires
/obj/item/gun/proc/process_fire(atom/target, mob/living/user, message = TRUE, params = null, zone_override = "", bonus_spread = 0)
	if(cp13_preparing || (cp13_active_mode && (fire_cd || firing_burst || !cp13_prepare_trigger(user, target))))
		return NONE
	var/base_bonus_spread = 0
	if(user)
		var/list/bonus_spread_values = list(base_bonus_spread, bonus_spread)
		SEND_SIGNAL(user, COMSIG_MOB_FIRED_GUN, src, target, params, zone_override, bonus_spread_values)
		base_bonus_spread = bonus_spread_values[MIN_BONUS_SPREAD_INDEX]
		bonus_spread = bonus_spread_values[MAX_BONUS_SPREAD_INDEX]

	SEND_SIGNAL(src, COMSIG_GUN_FIRED, user, target, params, zone_override)

	add_fingerprint(user)

	if(fire_cd)
		return NONE

	//Vary by at least this much
	var/randomized_bonus_spread = rand(base_bonus_spread, bonus_spread)
	var/randomized_gun_spread = spread ? rand(0, spread) : 0
	var/total_random_spread = max(0, randomized_bonus_spread + randomized_gun_spread) * cp13_parts_spread_multiplier
	if(chambered?.loaded_projectile && user && !(HAS_TRAIT(user, TRAIT_PACIFISM) && chambered.harmful))
		var/followup = user.consume_cyberpunk_precise_followup()
		if(total_random_spread)
			total_random_spread = round(total_random_spread * user.get_cyberpunk_gun_spread_multiplier(src) * (1 - followup * 0.01))
	var/burst_spread_mult = rand()

	var/modified_burst_delay = burst_delay
	var/modified_fire_delay = fire_delay
	if(user && HAS_TRAIT(user, TRAIT_DOUBLE_TAP))
		modified_burst_delay = ROUND_UP(burst_delay * 0.5)
		modified_fire_delay = ROUND_UP(fire_delay * 0.5)
	if(user)
		modified_burst_delay = ROUND_UP(modified_burst_delay * user.get_cyberpunk_gun_fire_delay_multiplier(src))
		modified_fire_delay = ROUND_UP(modified_fire_delay * user.get_cyberpunk_gun_fire_delay_multiplier(src))
		if(user.roll_cyberpunk_weapon_free_repeat(src))
			modified_fire_delay = 0

	var/delay_factor = cp13_delay_factor()
	if(delay_factor > 1)
		modified_burst_delay = ROUND_UP(max(1, modified_burst_delay) * delay_factor)
		modified_fire_delay = ROUND_UP(max(CLICK_CD_RANGE, modified_fire_delay) * delay_factor)
	cp13_salvo_size = cp13_shot_count()
	if(cp13_salvo_size > 1)
		firing_burst = TRUE
		fire_cd = TRUE
		for(var/i = 1 to cp13_salvo_size)
			addtimer(CALLBACK(src, PROC_REF(process_burst), user, target, message, params, zone_override, total_random_spread, burst_spread_mult, i), modified_burst_delay * (i - 1))
		if(delay_factor > 1)
			modified_fire_delay += modified_burst_delay * (cp13_salvo_size - 1)
		addtimer(CALLBACK(src, PROC_REF(reset_fire_cd)), modified_fire_delay)

	else
		if(!chambered)
			shoot_with_empty_chamber(user)
			return user.combat_mode ? ITEM_INTERACT_SKIP_TO_ATTACK : NONE
		if(HAS_TRAIT(user, TRAIT_PACIFISM) && chambered.harmful) // If the user has the pacifist trait, then they won't be able to fire [src] if the round chambered inside of [src] is lethal.
			to_chat(user, span_warning("Летальный снаряд заряжен в [declent_ru(PREPOSITIONAL)]! Вы не хотите рисковать причинить кому-то вред..."))
			return NONE
		var/sprd = round((rand(0, 1) - 0.5) * DUALWIELD_PENALTY_EXTRA_MULTIPLIER * total_random_spread)
		before_firing(target,user)
		if(!chambered.fire_casing(target, user, params, 0, cp13_suppression(), zone_override, sprd, src))
			shoot_with_empty_chamber(user)
			return user.combat_mode ? ITEM_INTERACT_SKIP_TO_ATTACK : NONE

		shoot_live_shot(user, get_dist(user, target) <= 1, target, message)
		// If gun gets destroyed as a result of firing
		if (!QDELETED(src))
			process_chamber()
			update_appearance()
			fire_cd = TRUE
			addtimer(CALLBACK(src, PROC_REF(reset_fire_cd)), modified_fire_delay)

	user?.update_held_items()
	SSblackbox.record_feedback("tally", "gun_fired", 1, type)
	return TRUE

/// Barrel modes never rewrite the receiver's firing pin, physical suppressor or native burst.
/obj/item/gun/proc/cp13_reset_fire_mode()
	if(cp13_active_mode)
		firing_burst = FALSE
	cp13_active_mode = null
	QDEL_NULL(cp13_aim)

/obj/item/gun/proc/cp13_suppression()
	return cp13_active_mode == CYBERPUNK_CORP_BENN ? max(suppressed, SUPPRESSED_QUIET) : suppressed

/obj/item/gun/proc/cp13_shot_count()
	return cp13_active_mode == CYBERPUNK_CORP_RYAZNOV ? max(1, burst_size) * 2 : burst_size

/obj/item/gun/proc/cp13_delay_factor(mode = cp13_active_mode)
	switch(mode)
		if(CYBERPUNK_CORP_RYAZNOV)
			switch(cp13_barrel_brand())
				if("tyazhmarsh")
					return 3
				if("kowalski")
					return 2
			return 2.5
		if(CYBERPUNK_CORP_MEDICAL)
			switch(cp13_barrel_brand())
				if("sun_yon")
					return 1.9
				if("ho_shi")
					return 1.6
			return 1.75
	return 1

/obj/item/gun/proc/cp13_preparation_time(mode = cp13_active_mode)
	switch(mode)
		if(CYBERPUNK_CORP_BENN)
			switch(cp13_barrel_brand())
				if("ishikawa")
					return 2 SECONDS
				if("blackrock_investigate")
					return 0.3 SECONDS
			return 1 SECONDS
		if(CYBERPUNK_CORP_STARLIGHT)
			switch(cp13_barrel_brand())
				if("tesla_science")
					return 2.5 SECONDS
				if("trans_travel")
					return 0.8 SECONDS
			return 1.5 SECONDS
		if(CYBERPUNK_CORP_MEDICAL)
			switch(cp13_barrel_brand())
				if("sun_yon")
					return 0.5 SECONDS
				if("ho_shi")
					return 0.3 SECONDS
			return 0.4 SECONDS
	return 0

/obj/item/gun/proc/cp13_silent_damage()
	switch(cp13_barrel_brand())
		if("ishikawa")
			return 1
		if("blackrock_investigate")
			return 0.8
	return 0.9

/obj/item/gun/proc/cp13_retention()
	switch(cp13_barrel_brand())
		if("tesla_science")
			return 0.9
		if("trans_travel")
			return 0.6
	return 0.75

/obj/item/gun/proc/cp13_mode_description()
	var/brand = cp13_barrel_brand()
	if(!brand)
		return
	var/mode = cyberpunk_major_corp_for_manufacturer(brand)
	switch(mode)
		if(CYBERPUNK_CORP_BENN)
			return "встроенный глушитель. Переключение [cp13_preparation_time(mode) / 10] с, урон [cp13_silent_damage() * 100]%."
		if(CYBERPUNK_CORP_RYAZNOV)
			return "двойная очередь. Расход патронов ×2, интервал ×[cp13_delay_factor(mode)]."
		if(CYBERPUNK_CORP_STARLIGHT)
			return "фазовый выстрел. Заряд [cp13_preparation_time(mode) / 10] с, после пробития остаётся [cp13_retention() * 100]% урона. До трёх пробитий."
		if(CYBERPUNK_CORP_MEDICAL)
			return "настройка SMART. Нужен Smart Link в той же руке. Наведите курсор до захвата. Подготовка [cp13_preparation_time(mode) / 10] с, интервал ×[cp13_delay_factor(mode)], урон при наведении 85%.[cp13_aim ? " Режим «[cp13_aim.profile]»." : ""]"

/obj/item/gun/proc/cp13_select_fire_mode(mob/living/user)
	if(!user || user.get_active_held_item() != src || user.incapacitated || fire_cd || firing_burst || cp13_preparing)
		return FALSE
	var/brand = cp13_barrel_brand()
	var/mode = cyberpunk_major_corp_for_manufacturer(brand)
	if(!mode || !can_use_cyberpunk_weapon(user))
		return FALSE
	var/profile
	var/label
	switch(mode)
		if(CYBERPUNK_CORP_BENN)
			label = "глушитель"
			cp13_preparing = TRUE
			var/completed = do_after(user, cp13_preparation_time(mode), src, IGNORE_SLOWDOWNS, stamina_cost_per_second = 0)
			cp13_preparing = FALSE
			if(!completed)
				return FALSE
		if(CYBERPUNK_CORP_RYAZNOV)
			label = "двойная очередь"
		if(CYBERPUNK_CORP_STARLIGHT)
			label = "фазовый выстрел"
		if(CYBERPUNK_CORP_MEDICAL)
			label = "SMART"
			if(!get_cp13_arm_implant_for_item(user, src, /obj/item/organ/cyberimp/arm/smart_link))
				cp13_reset_fire_mode()
				balloon_alert(user, "нужен Smart Link в этой руке!")
				return FALSE
			cp13_preparing = TRUE
			profile = cp13_choose_profile(user)
			cp13_preparing = FALSE
			if(!profile)
				return FALSE
	if(QDELETED(src) || QDELETED(user) || user.get_active_held_item() != src || user.incapacitated || cp13_barrel_brand() != brand || fire_cd || firing_burst)
		return FALSE
	var/enable = mode == CYBERPUNK_CORP_MEDICAL ? profile != "Без наведения" : !cp13_active_mode
	cp13_reset_fire_mode()
	if(enable)
		cp13_active_mode = mode
		if(mode == CYBERPUNK_CORP_MEDICAL)
			cp13_aim = new(src, user, profile)
			label = "SMART · [profile]"
	balloon_alert(user, "[label] — [enable ? "вкл." : "выкл."]")
	return TRUE

/// Commit ammo only after the charging action. A swapped barrel or chamber cancels the shot.
/obj/item/gun/proc/cp13_prepare_trigger(mob/living/user, atom/target)
	var/mode = cp13_active_mode
	var/brand = cp13_barrel_brand()
	if(!user || !user.is_holding(src) || user.incapacitated || cyberpunk_major_corp_for_manufacturer(brand) != mode)
		return FALSE
	if(mode != CYBERPUNK_CORP_STARLIGHT && mode != CYBERPUNK_CORP_MEDICAL)
		return TRUE
	var/obj/item/ammo_casing/round_in_chamber = chambered
	if(!round_in_chamber)
		return FALSE
	if(mode == CYBERPUNK_CORP_STARLIGHT)
		user.visible_message(span_warning("[user] заряжает фазовый выстрел!"), span_notice("Заряд фазового выстрела…"))
	cp13_preparing = TRUE
	var/charged = do_after(user, cp13_preparation_time(mode), src, IGNORE_USER_LOC_CHANGE | IGNORE_SLOWDOWNS, stamina_cost_per_second = 0)
	cp13_preparing = FALSE
	if(!charged || QDELETED(src) || QDELETED(target) || QDELETED(user) || QDELETED(round_in_chamber) || user.incapacitated || !user.is_holding(src))
		return FALSE
	var/turf/destination = get_turf(target)
	var/turf/origin = get_turf(user)
	if(!destination || !origin || mode != cp13_active_mode || brand != cp13_barrel_brand() || chambered != round_in_chamber || destination.z != origin.z)
		return FALSE
	if(weapon_weight == WEAPON_HEAVY && (user.get_inactive_held_item() || !user.has_hand_for_held_index(user.get_inactive_hand_index())))
		return FALSE
	return can_use_cyberpunk_weapon(user) && can_trigger_gun(user) && can_shoot()

/obj/item/gun/proc/cp13_prepare_projectile(obj/projectile/shot, mob/living/user)
	var/multiplier = 1
	switch(cp13_active_mode)
		if(CYBERPUNK_CORP_BENN)
			multiplier = cp13_silent_damage()
		if(CYBERPUNK_CORP_STARLIGHT)
			shot.cp13_phase_retention = cp13_retention()
			shot.max_pierces = 4
		if(CYBERPUNK_CORP_MEDICAL)
			if(shot.original == user || !cp13_aim?.guide(shot, user))
				return
			multiplier = 0.85
		else
			return
	shot.damage *= multiplier
	shot.stamina *= multiplier

#define CP13_SMART_SINGLE "Приоритет цели"
#define CP13_SMART_MULTI "Распределить очередь"
#define CP13_SMART_LEGS "По ногам"
#define CP13_SMART_MEDICAL "Раненые подписчики"

/obj/item/gun/proc/cp13_choose_profile(mob/living/user)
	var/list/choices = list(
		CP13_SMART_SINGLE = image(icon = 'icons/hud/screen_alert.dmi', icon_state = "aimed"),
		CP13_SMART_MULTI = image(icon = 'icons/hud/radial.dmi', icon_state = "attack"),
		CP13_SMART_LEGS = image(icon = 'icons/hud/screen_gen.dmi', icon_state = "disarm"),
		"Без наведения" = image(icon = 'icons/hud/radial_taperecorder.dmi', icon_state = "stop"),
	)
	if(istype(src, /obj/item/gun/syringe/cyberpunk/panacea))
		choices[CP13_SMART_MEDICAL] = image(icon = 'icons/hud/screen_cyborg.dmi', icon_state = "medical")
	return show_radial_menu(user, user, choices, radius = 42, require_near = TRUE, tooltips = TRUE)

/// Short-lived, private to the wielder. No subsystem polling and no globally visible target markers.
/datum/cp13_smart_aim
	var/obj/item/gun/weapon
	var/mob/living/shooter
	var/profile
	var/turf/center
	var/list/locks = list()
	var/list/reticles = list()
	var/next_shot = 1
	var/lock_timer
	var/expiry_timer

/datum/cp13_smart_aim/New(obj/item/gun/gun, mob/living/user, selection)
	. = ..()
	weapon = gun
	shooter = user
	profile = selection
	RegisterSignal(user, COMSIG_ATOM_MOUSE_ENTERED, PROC_REF(hover))
	RegisterSignals(user, list(COMSIG_MOB_SWAP_HANDS, COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(stop))
	RegisterSignal(gun, COMSIG_ITEM_DROPPED, PROC_REF(stop))

/datum/cp13_smart_aim/Destroy()
	clear_locks()
	if(lock_timer)
		deltimer(lock_timer)
	weapon = null
	shooter = null
	center = null
	return ..()

/datum/cp13_smart_aim/proc/stop()
	SIGNAL_HANDLER
	weapon?.cp13_reset_fire_mode()

/datum/cp13_smart_aim/proc/clear_locks()
	if(expiry_timer)
		deltimer(expiry_timer)
		expiry_timer = null
	for(var/datum/weakref/lock as anything in locks)
		var/mob/living/tracked = lock.resolve()
		if(tracked)
			UnregisterSignal(tracked, COMSIG_MOVABLE_MOVED)
	if(shooter?.client)
		shooter.client.images -= reticles
	reticles.Cut()
	locks.Cut()
	next_shot = 1

/datum/cp13_smart_aim/proc/current_link()
	RETURN_TYPE(/obj/item/organ/cyberimp/arm/smart_link)
	if(!shooter || shooter.incapacitated || !weapon || shooter.get_active_held_item() != weapon || shooter.cyberdemon_implants_blocked())
		return null
	return get_cp13_arm_implant_for_item(shooter, weapon, /obj/item/organ/cyberimp/arm/smart_link)

/datum/cp13_smart_aim/proc/hover(mob/living/user, atom/hovered)
	SIGNAL_HANDLER
	var/turf/focus = istype(hovered, /atom/movable/screen) ? null : get_turf(hovered)
	if(focus == center && (lock_timer || length(locks)))
		return
	center = focus
	if(lock_timer)
		deltimer(lock_timer)
		lock_timer = null
	var/obj/item/organ/cyberimp/arm/smart_link/link = current_link()
	if(!link)
		clear_locks()
		return
	var/tier = clamp(link.implant_tier, 1, 3)
	if(length(locks) && !expiry_timer)
		expire_after(tier)
	if(!focus || focus == get_turf(user))
		return
	lock_timer = addtimer(CALLBACK(src, PROC_REF(acquire)), (4 - tier) * 0.5 SECONDS, TIMER_STOPPABLE)

/datum/cp13_smart_aim/proc/expire_after(tier)
	expiry_timer = addtimer(CALLBACK(src, PROC_REF(expire)), (2 ** (tier - 1)) * 0.5 SECONDS, TIMER_STOPPABLE)

/datum/cp13_smart_aim/proc/expire()
	expiry_timer = null
	clear_locks()

/// A stationary mouse must not pin a runner indefinitely after they leave the lock area.
/datum/cp13_smart_aim/proc/target_moved(mob/living/tracked)
	SIGNAL_HANDLER
	if(expiry_timer)
		return
	var/obj/item/organ/cyberimp/arm/smart_link/link = current_link()
	if(!link || !center || tracked.z != center.z || get_dist(tracked, center) > link.implant_tier + weapon.cp13_smart_radius_bonus())
		expire_after(clamp(link?.implant_tier || 1, 1, 3))

/datum/cp13_smart_aim/proc/online_registry()
	RETURN_TYPE(/datum/cyberpunk_corporation)
	var/datum/cyberpunk_corporation/medical = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_MEDICAL)
	for(var/obj/machinery/rnd/server/server as anything in medical?.research_web?.techweb_servers)
		if(server.working)
			return medical
	return null

/// Subscription and ally checks only affect automatic acquisition. They cannot stop a physical projectile.
/datum/cp13_smart_aim/proc/eligible(mob/living/candidate, datum/cyberpunk_corporation/registry)
	if(!candidate || candidate == shooter || candidate.stat == DEAD || !isturf(candidate.loc) || candidate.invisibility > shooter.see_invisible || !candidate.alpha)
		return FALSE
	if(profile == CP13_SMART_MEDICAL)
		return istype(weapon, /obj/item/gun/syringe/cyberpunk/panacea) && candidate.health < candidate.maxHealth && registry?.is_subscribed(candidate)
	if(registry?.is_subscribed(candidate) || shooter.has_ally(REF(candidate)))
		return FALSE
	for(var/id in SScyberpunk_corporations.get_cyberpunk_commercial_corporation_ids())
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(id)
		if(company?.get_employee(shooter) && company.get_employee(candidate))
			return FALSE
	return TRUE

/datum/cp13_smart_aim/proc/acquire()
	lock_timer = null
	var/obj/item/organ/cyberimp/arm/smart_link/link = current_link()
	if(!link || !center)
		return
	var/list/visible = view(shooter)
	if(!(center in visible))
		return
	var/tier = clamp(link.implant_tier, 1, 3)
	var/limit = profile == CP13_SMART_MULTI ? 2 ** (tier - 1) : 1
	var/radius = tier + weapon.cp13_smart_radius_bonus()
	var/datum/cyberpunk_corporation/registry = online_registry()
	var/list/candidates = list()
	for(var/mob/living/possible in visible)
		if(get_dist(possible, center) <= radius && eligible(possible, registry))
			candidates[possible] = get_dist(possible, center)
	if(!length(candidates))
		return
	clear_locks()
	while(length(candidates) && length(locks) < limit)
		var/mob/living/nearest = candidates[1]
		for(var/mob/living/possible as anything in candidates)
			if(candidates[possible] < candidates[nearest])
				nearest = possible
		candidates -= nearest
		locks += WEAKREF(nearest)
		RegisterSignal(nearest, COMSIG_MOVABLE_MOVED, PROC_REF(target_moved))
		if(shooter.client)
			var/image/reticle = image(icon = /obj/effect/temp_visual/smartgun_target::icon, loc = nearest, icon_state = "launchpad_pull", layer = ABOVE_MOB_LAYER)
			reticle.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			reticle.color = profile == CP13_SMART_MEDICAL ? "#50ffc0" : "#ff5858"
			reticles += reticle
			shooter.client.images += reticle

/datum/cp13_smart_aim/proc/guide(obj/projectile/shot, mob/living/user)
	if(user != shooter || !length(locks))
		return FALSE
	var/obj/item/organ/cyberimp/arm/smart_link/link = current_link()
	if(!link)
		clear_locks()
		return FALSE
	var/datum/cyberpunk_corporation/registry = online_registry()
	for(var/i in 1 to length(locks))
		var/datum/weakref/lock = locks[next_shot]
		next_shot = (next_shot % length(locks)) + 1
		var/mob/living/target = lock.resolve()
		if(!eligible(target, registry) || !(target in view(shooter)))
			continue
		if(!link.try_cp13_implant_energy(0.5))
			return FALSE
		if(profile == CP13_SMART_LEGS)
			shot.def_zone = pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
		shot.speed *= 0.65
		shot.homing_turn_speed = 15 + link.implant_tier * 5
		switch(weapon.cp13_barrel_brand())
			if("sun_yon")
				shot.homing_turn_speed += 10
			if("ho_shi")
				shot.homing_turn_speed -= 5
		shot.set_homing_target(target)
		return TRUE
	clear_locks()
	return FALSE

#undef CP13_SMART_SINGLE
#undef CP13_SMART_MULTI
#undef CP13_SMART_LEGS
#undef CP13_SMART_MEDICAL

/obj/item/gun/proc/reset_fire_cd()
	fire_cd = FALSE

/obj/item/gun/screwdriver_act(mob/living/user, obj/item/I)
	. = ..()
	if(.)
		return
	if(!user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return
	if(pin?.pin_removable && user.is_holding(src))
		user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] пытается снять [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)] с помощью [I.declent_ru(GENITIVE)]."),
		span_notice("Вы пытаетесь снять [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)]. (Займет примерно [DisplayTimeText(FIRING_PIN_REMOVAL_DELAY)].)"), null, 3)
		if(I.use_tool(src, user, FIRING_PIN_REMOVAL_DELAY, volume = 50))
			if(!pin) //check to see if the pin is still there, or we can spam messages by clicking multiple times during the tool delay
				return
			user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] снимает [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)], уничтожая ударник в процессе."),
								span_warning("Вы снимаете [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)], уничтожая ударник в процессе."), null, 3)
			QDEL_NULL(pin)
			return ITEM_INTERACT_SUCCESS

/obj/item/gun/welder_act(mob/living/user, obj/item/I)
	. = ..()
	if(.)
		return
	if(!user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return
	if(pin?.pin_removable && user.is_holding(src))
		user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] пытается снять [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)] с помощью [I.declent_ru(GENITIVE)]."),
		span_notice("Вы пытаетесь снять [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)]. (Займет примерно [DisplayTimeText(FIRING_PIN_REMOVAL_DELAY)].)"), null, 3)
		if(I.use_tool(src, user, FIRING_PIN_REMOVAL_DELAY, 5, volume = 50))
			if(!pin) //check to see if the pin is still there, or we can spam messages by clicking multiple times during the tool delay
				return
			user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] отваривает [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)], расплавляя ударник в процессе."),
								span_warning("Вы отвариваете [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)], расплавляя ударник в процессе часть."), null, 3)
			QDEL_NULL(pin)
			return TRUE

/obj/item/gun/wirecutter_act(mob/living/user, obj/item/I)
	. = ..()
	if(.)
		return
	if(!user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return
	if(pin?.pin_removable && user.is_holding(src))
		user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] пытается снять [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)] с помощью [I.declent_ru(GENITIVE)]."),
		span_notice("Вы пытаетесь снять [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)]. (Займет примерно [DisplayTimeText(FIRING_PIN_REMOVAL_DELAY)].)"), null, 3)
		if(I.use_tool(src, user, FIRING_PIN_REMOVAL_DELAY, volume = 50))
			if(!pin) //check to see if the pin is still there, or we can spam messages by clicking multiple times during the tool delay
				return
			user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] вырывает [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)], повреждая ударник в процессе."),
								span_warning("Вы вырываете [pin.declent_ru(ACCUSATIVE)] с [declent_ru(GENITIVE)], повреждая ударник в процессе."), null, 3)
			QDEL_NULL(pin)
			return TRUE

/obj/item/gun/animate_atom_living(mob/living/owner)
	return new /mob/living/basic/mimic/copy/ranged(drop_location(), src, owner)

/obj/item/gun/proc/handle_suicide(mob/living/carbon/human/user, mob/living/carbon/human/target, params, bypass_timer)
	if(!ishuman(user) || !ishuman(target))
		return NONE

	if(fire_cd)
		return NONE

	if(user == target)
		target.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] вставляет [declent_ru(ACCUSATIVE)] себе в рот, готовясь спустить курок..."), \
			span_userdanger("Вы вставляете [declent_ru(ACCUSATIVE)] себе в рот, готовясь спустить курок..."))
	else
		target.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] направляет [declent_ru(ACCUSATIVE)] на голову [target.declent_ru(GENITIVE)], готовясь спустить курок..."), \
			span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] направляет [declent_ru(ACCUSATIVE)] на вашу голову, готовясь спустить курок..."))

	fire_cd = TRUE

	if(!bypass_timer && (!do_after(user, 12 SECONDS, target) || user.zone_selected != BODY_ZONE_PRECISE_MOUTH))
		if(user)
			if(user == target)
				user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] решает не стрелять."))
			else if(target?.Adjacent(user))
				target.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] решает пощадить [target.declent_ru(ACCUSATIVE)]"), span_notice("[capitalize(user.declent_ru(NOMINATIVE))] решает пощадить вашу жизнь!"))
		fire_cd = FALSE
		return ITEM_INTERACT_BLOCKING

	fire_cd = FALSE

	target.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] спускает курок!"), span_userdanger("[(user == target) ? "Вы спускаете" : "[capitalize(user.declent_ru(NOMINATIVE))] спускает"] курок!"))

	if(!chambered?.loaded_projectile)
		shoot_with_empty_chamber(user)
		return ITEM_INTERACT_BLOCKING

	chambered.loaded_projectile.damage *= 5
	if(chambered.loaded_projectile.wound_bonus != CANT_WOUND)
		chambered.loaded_projectile.wound_bonus += 5 // much more dramatic on multiple pellet'd projectiles really

	var/fired = process_fire(target, user, TRUE, params, BODY_ZONE_HEAD)
	if(!fired && chambered?.loaded_projectile)
		chambered.loaded_projectile.damage /= 5
		if(chambered.loaded_projectile.wound_bonus != CANT_WOUND)
			chambered.loaded_projectile.wound_bonus -= 5
		return NONE
	return ITEM_INTERACT_SUCCESS

/obj/item/gun/proc/unlock() //used in summon guns and as a convience for admins
	if(pin)
		qdel(pin)
	var/obj/item/firing_pin/new_pin = new
	new_pin.gun_insert(new_gun = src, starting = TRUE)

//Happens before the actual projectile creation
/obj/item/gun/proc/before_firing(atom/target,mob/user)
	return

/obj/item/gun/proc/on_mail_unwrap(atom/source, mob/user, obj/item/mail/traitor/letter)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(fire_at_opener), user, letter)
	return COMPONENT_TRAITOR_MAIL_HANDLED

/obj/item/gun/proc/fire_at_opener(mob/user, obj/item/mail/traitor/letter)
	if(!user.put_in_hands(src)) //this won't ever fail under normal circumstances, but will happen with the admin versions
		forceMove(user.loc)
	to_chat(user, span_danger("As you open [letter], you see [src] inside! [about_to_shoot_inside_mail_text]"))
	if(!can_shoot())
		shoot_with_empty_chamber(user)
		return
	if(process_fire(user, user, FALSE, zone_override = BODY_ZONE_HEAD))
		forceMove(user.loc)
		throw_at(pick(get_step(user, user.dir)), 1, 3)

#undef FIRING_PIN_REMOVAL_DELAY
#undef DUALWIELD_PENALTY_EXTRA_MULTIPLIER
