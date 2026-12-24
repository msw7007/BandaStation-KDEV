// Cyberpunk living overrides kept outside core to reduce upstream merge conflicts.

/mob/living/Destroy()
	clear_partial_wall_occlusion()
	clear_cyberpunk_choke_timer()
	clear_cyberpunk_grab_hold_items()
	QDEL_NULL(cyberpunk_npc_profile)
	if(vertical_state_timer != TIMER_ID_NULL)
		deltimer(vertical_state_timer)
		vertical_state_timer = TIMER_ID_NULL
	if(vertical_stamina_timer != TIMER_ID_NULL)
		deltimer(vertical_stamina_timer)
		vertical_stamina_timer = TIMER_ID_NULL
	clear_vertical_anchor()
	return ..()

/mob/living/onZImpact(turf/impacted_turf, levels, impact_flags = NONE)
	if(!isgroundlessturf(impacted_turf))
		impact_flags |= ZImpactDamage(impacted_turf, levels)

	return ..()

/**
 * Called when this mob is receiving damage from falling
 *
 * * impacted_turf - the turf we are falling onto
 * * levels - the number of levels we are falling
 */
/mob/living/ZImpactDamage(turf/impacted_turf, levels)
	. = SEND_SIGNAL(src, COMSIG_LIVING_Z_IMPACT, levels, impacted_turf)
	if(. & ZIMPACT_CANCEL_DAMAGE)
		return .
	// multiplier for the damage taken from falling
	var/biogenic_impact_multiplier = biogenic_factor("F", 0.35)
	var/damage_softening_multiplier = biogenic_impact_multiplier

	var/obj/item/organ/cyberimp/chest/spine/potential_spine = get_cyberpunk_spine_implant(1)
	if(istype(potential_spine))
		damage_softening_multiplier *= potential_spine.athletics_boost_multiplier

	// If you are incapped, you probably can't brace yourself
	var/can_help_themselves = !INCAPACITATED_IGNORING(src, INCAPABLE_RESTRAINTS)
	if(levels == 1 && can_help_themselves && body_position == STANDING_UP && get_cp13_leg_implant(src, /obj/item/organ/cyberimp/leg/lynx_paws)?.try_cp13_implant_energy())
		damage_softening_multiplier *= 0.55
		. |= ZIMPACT_NO_MESSAGE
	if(levels == 1 && can_cyberpunk_break_fall())
		visible_message(
			span_notice("[capitalize(declent_ru(NOMINATIVE))] группируется при приземлении."),
			span_notice("Вы группируетесь и приземляетесь без травм."),
		)
		return . | ZIMPACT_NO_MESSAGE
	var/mob/living/carbon/falling_carbon = src
	var/has_balance = istype(falling_carbon) && cyberpunk_genetics_map() && (\
		falling_carbon.cp13_has(ORGAN_SLOT_EARS, /obj/item/organ/ears/cat/cp13_feline) || \
		falling_carbon.cp13_has(ORGAN_SLOT_EARS, /obj/item/organ/ears/tajaran) || \
		falling_carbon.cp13_has(ORGAN_SLOT_EXTERNAL_TAIL, /obj/item/organ/tail/vulpkanin/cp13_kitsune))
	if(levels <= 1 && can_help_themselves)
		var/obj/item/organ/wings/gliders = get_organ_by_type(/obj/item/organ/wings)
		if(HAS_TRAIT(src, TRAIT_FREERUNNING) || gliders?.can_soften_fall()) // the power of parkour or wings allows falling short distances unscathed
			var/graceful_landing = has_balance || HAS_TRAIT(src, TRAIT_CATLIKE_GRACE)

			if(graceful_landing)
				add_movespeed_modifier(/datum/movespeed_modifier/landed_on_feet)
				addtimer(CALLBACK(src, TYPE_PROC_REF(/mob, remove_movespeed_modifier), /datum/movespeed_modifier/landed_on_feet), levels * 3 SECONDS)
			else
				Knockdown(levels * 4 SECONDS)
				emote("spin")

			visible_message(
				span_notice("[capitalize(declent_ru(NOMINATIVE))] жестко падает на [impacted_turf.declent_ru(ACCUSATIVE)] и не получает урона,[graceful_landing ? " оставаясь на своих ногах" : " группируясь и делая перекат"]."),
				span_notice("Вы готовитесь к падению. Вы жестко падаете на [impacted_turf.declent_ru(ACCUSATIVE)] и не получаете урона,[graceful_landing ? " оставаясь на своих ногах" : " группируясь и делая перекат"]."),
			)
			return . | ZIMPACT_NO_MESSAGE

	var/incoming_damage = (levels * 5) ** 1.5
	// Smaller mobs with catlike grace can ignore damage (EG: cats)
	var/small_surface_area = mob_size <= MOB_SIZE_SMALL
	var/skip_knockdown = FALSE
	if((has_balance || HAS_TRAIT(src, TRAIT_CATLIKE_GRACE)) && (small_surface_area || usable_legs >= 2) && body_position == STANDING_UP && can_help_themselves)
		. |= ZIMPACT_NO_MESSAGE|ZIMPACT_NO_SPIN
		skip_knockdown = TRUE
		if(small_surface_area)
			visible_message(
				span_notice("[capitalize(declent_ru(NOMINATIVE))] жестко падает на [impacted_turf.declent_ru(ACCUSATIVE)], но благополучно приземляется своими ногами!"),
				span_notice("Вы жестко падаете на [impacted_turf.declent_ru(ACCUSATIVE)], но благополучно приземляетесь своими ногами!"),
			)
			new /obj/effect/temp_visual/mook_dust/small(impacted_turf)
			return .

		incoming_damage *= has_balance ? 0.5 : 1.66
		add_movespeed_modifier(/datum/movespeed_modifier/landed_on_feet)
		addtimer(CALLBACK(src, TYPE_PROC_REF(/mob, remove_movespeed_modifier), /datum/movespeed_modifier/landed_on_feet), levels * 2 SECONDS)
		visible_message(
			span_danger("[capitalize(declent_ru(NOMINATIVE))] жестко падает на [impacted_turf.declent_ru(ACCUSATIVE)] и болезненно приземляется на свои ноги!"),
			span_userdanger("Вы жестко падаете на [impacted_turf.declent_ru(ACCUSATIVE)] и инстиктивно приземляетесь на ноги - болезненно!"),
		)
		new /obj/effect/temp_visual/mook_dust(impacted_turf)

	if(body_position == STANDING_UP)
		var/damage_for_each_leg = round((incoming_damage / 2) * damage_softening_multiplier)
		apply_damage(damage_for_each_leg, BRUTE, BODY_ZONE_L_LEG, wound_bonus = -2.5 * levels)
		apply_damage(damage_for_each_leg, BRUTE, BODY_ZONE_R_LEG, wound_bonus = -2.5 * levels)
	else
		apply_damage(incoming_damage * biogenic_impact_multiplier, BRUTE, spread_damage = TRUE)

	if(!skip_knockdown)
		Knockdown(levels * 5 SECONDS)
	return .

/// Modifier for mobs landing on their feet after a fall
/datum/movespeed_modifier/landed_on_feet
	movetypes = GROUND|UPSIDE_DOWN
	multiplicative_slowdown = CRAWLING_ADD_SLOWDOWN / 2

//Generic Bump(). Override MobBump() and ObjBump() instead of this.
/mob/living/Bump(atom/A)
	if(..()) //we are thrown onto something
		return
	if(buckled || now_pushing)
		return
	if(ismob(A))
		var/mob/M = A
		var/bump_result = MobBump(M)
		if(bump_result)
			return bump_result
	if(isobj(A))
		var/obj/O = A
		if(ObjBump(O))
			return
	if(ismovable(A))
		var/atom/movable/AM = A
		if(PushAM(AM, move_force))
			return

/mob/living/Bumped(atom/movable/AM)
	..()
	last_bumped = world.time

/mob/living/carbon/human
	/// The partner that just displaced this NPC; don't immediately undo that swap.
	var/tmp/datum/weakref/cyberpunk_displaced_by
	COOLDOWN_DECLARE(cyberpunk_swap_back_cd)

/mob/living/carbon/human/proc/cyberpunk_passage_blocked_by_combat()
	return combat_mode

//Called when we bump onto a mob
/mob/living/MobBump(mob/M)
	var/city_pedestrians = ishuman(src) && ishuman(M) && cyberpunk_uses_city_comms()
	// City pedestrians can also swap at walking speed.
	if(move_intent == MOVE_INTENT_WALK && !city_pedestrians)
		return TRUE

	if(SEND_SIGNAL(M, COMSIG_LIVING_PRE_MOB_BUMP, src) & COMPONENT_LIVING_BLOCK_PRE_MOB_BUMP)
		return TRUE

	SEND_SIGNAL(src, COMSIG_LIVING_MOB_BUMP, M)
	SEND_SIGNAL(M, COMSIG_LIVING_MOB_BUMPED, src)
	//Even if we don't push/swap places, we "touched" them, so spread fire
	spreadFire(M)

	if(now_pushing)
		return TRUE

	if(isliving(M))
		var/mob/living/L = M
		//Also spread diseases
		for(var/thing in diseases)
			var/datum/disease/D = thing
			if(D.spread_flags & DISEASE_SPREAD_CONTACT_SKIN)
				L.ContactContractDisease(D)

		for(var/thing in L.diseases)
			var/datum/disease/D = thing
			if(D.spread_flags & DISEASE_SPREAD_CONTACT_SKIN)
				ContactContractDisease(D)

		//Should stop you pushing a restrained person out of the way
		if(L.pulledby && L.pulledby != src && HAS_TRAIT(L, TRAIT_RESTRAINED))
			if(!(world.time % 5))
				to_chat(src, span_warning("[capitalize(L.declent_ru(NOMINATIVE))] сдерживается, вы не можете протолкнуться сквозь."))
			return TRUE

		if(L.pulling)
			if(ismob(L.pulling))
				var/mob/P = L.pulling
				if(HAS_TRAIT(P, TRAIT_RESTRAINED))
					if(!(world.time % 5))
						to_chat(src, span_warning("[capitalize(L.declent_ru(NOMINATIVE))] сдерживает [P.declent_ru(ACCUSATIVE)], вы не можете протолкнуться сквозь."))
					return TRUE

	// Let the original Move finish the city step once the other person yields.
	if(city_pedestrians)
		var/mob/living/carbon/human/occupant = M
		if(!client && ai_controller && occupant.cyb_occupies_terminal_position())
			var/datum/move_loop/has_target/jps/route = move_packet?.running_loop
			if(istype(route) && route.controller == SSai_movement)
				route.cyb_workplace_blocker = WEAKREF(occupant)
			return TRUE
		if(!M.buckled && !M.has_buckled_mobs() && can_mobswap_with(M))
			return M
		return TRUE

	if(moving_diagonally)
		return TRUE

	if(!M.buckled && !M.has_buckled_mobs() && can_mobswap_with(M))
		if(loc && !loc.Adjacent(M.loc))
			return TRUE
		var/oldloc = loc
		var/oldMloc = M.loc
		now_pushing = TRUE
		var/M_passmob = M.pass_flags & PASSMOB
		var/src_passmob = pass_flags & PASSMOB
		M.pass_flags |= PASSMOB
		pass_flags |= PASSMOB
		var/swapped = M.Move(oldloc) && Move(oldMloc)
		if(!swapped)
			M.forceMove(oldMloc)
			forceMove(oldloc)
		if(!src_passmob)
			pass_flags &= ~PASSMOB
		if(!M_passmob)
			M.pass_flags &= ~PASSMOB
		now_pushing = FALSE
		if(swapped)
			return TRUE

	//okay, so we didn't switch. but should we push?
	//not if he's not CANPUSH of course
	if(!(M.status_flags & CANPUSH))
		return TRUE
	if(isliving(M))
		var/mob/living/L = M
		if(HAS_TRAIT(L, TRAIT_PUSHIMMUNE))
			return TRUE
	//If they're a human, and they're not in help intent, block pushing
	if(ishuman(M))
		var/mob/living/carbon/human/human = M
		if(human.combat_mode)
			return TRUE
	//if they are a cyborg, and they're alive and in combat mode, block pushing
	if(iscyborg(M))
		var/mob/living/silicon/robot/borg = M
		if(borg.combat_mode && borg.stat != DEAD)
			return TRUE
	//anti-riot equipment is also anti-push
	for(var/obj/item/I in M.held_items)
		if(!isclothing(M))
			if(prob(I.block_chance*2))
				return

/// Moves the blocker back one tile so the original Move can commit the forward step.
/mob/living/carbon/human/proc/cyberpunk_yield_for_step(mob/living/carbon/human/partner, turf/start, turf/destination, direction)
	if(QDELETED(src) || QDELETED(partner) || loc != start || partner.loc != destination)
		return FALSE
	if(!isturf(start) || !isturf(destination) || start.z != destination.z || !(direction in GLOB.cardinals) || get_step(start, direction) != destination)
		return FALSE
	if(now_pushing || partner.now_pushing || partner.anchored || buckled || partner.buckled || has_buckled_mobs() || partner.has_buckled_mobs())
		return FALSE
	if(start.is_blocked_turf(source_atom = partner, ignore_atoms = list(src)))
		return FALSE

	var/partner_direction = partner.dir
	var/partner_passmob = partner.pass_flags & PASSMOB
	partner.now_pushing = TRUE
	partner.pass_flags |= PASSMOB
	var/yielded = partner.Move(start, REVERSE_DIR(direction))
	if(QDELETED(partner))
		return FALSE
	if(!partner_passmob)
		partner.pass_flags &= ~PASSMOB
	partner.now_pushing = FALSE
	partner.setDir(partner_direction)
	if(!yielded || partner.loc != start || QDELETED(src) || loc != start)
		if(partner.loc == start)
			partner.forceMove(destination)
		return FALSE
	if(!partner.client && istype(partner, /mob/living/carbon/human/cyberpunk_npc))
		partner.cyberpunk_displaced_by = WEAKREF(src)
		COOLDOWN_START(partner, cyberpunk_swap_back_cd, 1 SECONDS)
	return TRUE

/mob/living/can_mobswap_with(mob/other)
	if (HAS_TRAIT(other, TRAIT_NOMOBSWAP) || HAS_TRAIT(src, TRAIT_NOMOBSWAP))
		return FALSE

	if(ishuman(src) && ishuman(other) && cyberpunk_uses_city_comms())
		var/mob/living/carbon/human/city_mover = src
		var/mob/living/carbon/human/city_partner = other
		if(city_mover.cyberpunk_passage_blocked_by_combat() || city_partner.cyberpunk_passage_blocked_by_combat())
			return FALSE
		if(!client && !COOLDOWN_FINISHED(city_mover, cyberpunk_swap_back_cd) && city_mover.cyberpunk_displaced_by?.resolve() == other)
			return FALSE
		// The vanilla faster-mob rule is only for swaps outside the city.
		return (city_partner.mobility_flags & MOBILITY_MOVE) || city_partner.move_resist <= move_force

	var/they_can_move = TRUE
	var/their_combat_mode = FALSE

	if(isliving(other))
		var/mob/living/other_living = other
		their_combat_mode = other_living.combat_mode
		they_can_move = other_living.mobility_flags & MOBILITY_MOVE

	var/too_strong = other.move_resist > move_force

	// They cannot move, see if we can push through them
	if (!they_can_move)
		return !too_strong

	// We are pulling them and can move through
	if (other.pulledby == src && !too_strong)
		return TRUE

	// If we're in combat mode and not restrained we don't try to pass through people
	if (combat_mode && !HAS_TRAIT(src, TRAIT_RESTRAINED))
		return FALSE

	// Nor can we pass through non-restrained people in combat mode (or if they're restrained but still too strong for us)
	if (their_combat_mode && (!HAS_TRAIT(other, TRAIT_RESTRAINED) || too_strong))
		return FALSE

	if (isnull(other.client) || isnull(client))
		return TRUE

	// If both of us are trying to move in the same direction, let the fastest one through first
	if (client.intended_direction == other.client.intended_direction)
		return cached_multiplicative_slowdown < other.cached_multiplicative_slowdown

	// Else, sure, let us pass
	return TRUE

/mob/living/get_photo_description(obj/item/camera/camera)
	var/list/holding = list()
	var/len = length(held_items)
	if(len)
		for(var/obj/item/held_item in held_items)
			if(!holding.len)
				holding += "[ru_p_they(TRUE)] держит [held_item.declent_ru(ACCUSATIVE)]"
			else if(held_items.Find(held_item) == len)
				holding += ", и [held_item.declent_ru(ACCUSATIVE)]"
			else
				holding += ", [held_item.declent_ru(ACCUSATIVE)]"
	return "На фотографии также имеется [declent_ru(NOMINATIVE)][health < (maxHealth * 0.75) ? " и выглядит немного ранено":""][holding.len ? ". [holding.Join("")].":"."]"

//Called when we bump onto an obj
/mob/living/ObjBump(obj/O)
	return

//Called when we want to push an atom/movable
/mob/living/PushAM(atom/movable/AM, force = move_force)
	if(now_pushing)
		return TRUE
	if(moving_diagonally)// no pushing during diagonal moves.
		return TRUE
	if(!client && (mob_size < MOB_SIZE_SMALL))
		return
	if(SEND_SIGNAL(AM, COMSIG_MOVABLE_BUMP_PUSHED, src, force) & COMPONENT_NO_PUSH)
		return
	now_pushing = TRUE
	SEND_SIGNAL(src, COMSIG_LIVING_PUSHING_MOVABLE, AM)
	var/dir_to_target = get_dir(src, AM)

	// If there's no dir_to_target then the player is on the same turf as the atom they're trying to push.
	// This can happen when a player is stood on the same turf as a directional window. All attempts to push
	// the window will fail as get_dir will return 0 and the player will be unable to move the window when
	// it should be pushable.
	// In this scenario, we will use the facing direction of the /mob/living attempting to push the atom as
	// a fallback.
	if(!dir_to_target)
		dir_to_target = dir

	var/push_anchored = FALSE
	if((AM.move_resist * MOVE_FORCE_CRUSH_RATIO) <= force)
		if(move_crush(AM, move_force, dir_to_target))
			push_anchored = TRUE
	if((AM.move_resist * MOVE_FORCE_FORCEPUSH_RATIO) <= force) //trigger move_crush and/or force_push regardless of if we can push it normally
		if(force_push(AM, move_force, dir_to_target, push_anchored))
			push_anchored = TRUE
	if(ismob(AM))
		var/mob/mob_to_push = AM
		var/atom/movable/mob_buckle = mob_to_push.buckled
		// If we can't pull them because of what they're buckled to, make sure we can push the thing they're buckled to instead.
		// If neither are true, we're not pushing anymore.
		if(mob_buckle && (mob_buckle.buckle_prevents_pull || (force < (mob_buckle.move_resist * MOVE_FORCE_PUSH_RATIO))))
			now_pushing = FALSE
			return
	if((AM.anchored && !push_anchored) || (force < (AM.move_resist * MOVE_FORCE_PUSH_RATIO)))
		now_pushing = FALSE
		return
	if(istype(AM, /obj/structure/window))
		var/obj/structure/window/W = AM
		if(W.fulltile)
			for(var/obj/structure/window/win in get_step(W, dir_to_target))
				now_pushing = FALSE
				return
	if(pulling == AM)
		stop_pulling()
	var/current_dir
	if(isliving(AM))
		current_dir = AM.dir
	if(AM.Move(get_step(AM.loc, dir_to_target), dir_to_target, glide_size))
		AM.add_fingerprint(src)
		Move(get_step(loc, dir_to_target), dir_to_target)
	if(current_dir)
		AM.setDir(current_dir)
	now_pushing = FALSE

/mob/living/proc/normalize_cyberpunk_grab_zone(zone)
	if(!zone)
		return BODY_ZONE_CHEST
	if(zone in GLOB.all_body_zones)
		return zone
	if(zone in GLOB.all_precise_body_zones)
		return zone
	return check_zone(zone) || zone

/mob/living/proc/set_cyberpunk_grab_zone(zone)
	cyberpunk_grab_zone = normalize_cyberpunk_grab_zone(zone)

/mob/living/proc/is_cyberpunk_grab_zone_arm(zone = cyberpunk_grab_zone)
	var/checked_zone = normalize_cyberpunk_grab_zone(zone)
	return (checked_zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND))

/mob/living/proc/is_cyberpunk_grab_zone_leg(zone = cyberpunk_grab_zone)
	var/checked_zone = normalize_cyberpunk_grab_zone(zone)
	return (checked_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT))

/mob/living/proc/is_cyberpunk_grab_zone_head(zone = cyberpunk_grab_zone)
	var/checked_zone = normalize_cyberpunk_grab_zone(zone)
	return (checked_zone in list(BODY_ZONE_HEAD, BODY_ZONE_PRECISE_EYES, BODY_ZONE_PRECISE_MOUTH, BODY_ZONE_PRECISE_NOSE, BODY_ZONE_PRECISE_EARS, BODY_ZONE_PRECISE_NECK))

/mob/living/proc/is_cyberpunk_grab_zone_torso(zone = cyberpunk_grab_zone)
	var/checked_zone = normalize_cyberpunk_grab_zone(zone)
	return (checked_zone in list(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_ABDOMEN))

/mob/living/proc/is_cyberpunk_grab_zone_mouth(zone = cyberpunk_grab_zone)
	return normalize_cyberpunk_grab_zone(zone) == BODY_ZONE_PRECISE_MOUTH

/mob/living/proc/is_cyberpunk_grab_zone_eyes(zone = cyberpunk_grab_zone)
	return normalize_cyberpunk_grab_zone(zone) == BODY_ZONE_PRECISE_EYES

/mob/living/proc/is_cyberpunk_grabbing_living()
	return isliving(pulling)

/mob/living/proc/is_cyberpunk_grabbed_by_arm()
	var/mob/living/grabber = pulledby
	return istype(grabber) && grabber.pulling == src && grabber.is_cyberpunk_grab_zone_arm()

/mob/living/proc/is_cyberpunk_grabbed_by_leg()
	var/mob/living/grabber = pulledby
	return istype(grabber) && grabber.pulling == src && grabber.is_cyberpunk_grab_zone_leg()

/mob/living/proc/is_active_hand_cyberpunk_grabbed()
	var/mob/living/grabber = pulledby
	if(!istype(grabber) || grabber.pulling != src || !grabber.is_cyberpunk_grab_zone_arm())
		return FALSE
	var/obj/item/bodypart/active_arm = get_active_hand()
	if(!active_arm)
		return TRUE
	var/grabbed_zone = normalize_cyberpunk_grab_zone(grabber.cyberpunk_grab_zone)
	return active_arm.body_zone == check_zone(grabbed_zone)

/mob/living/proc/is_cyberpunk_neck_choked()
	var/mob/living/grabber = pulledby
	return istype(grabber) && grabber.grab_state == GRAB_KILL && grabber.pulling == src && grabber.cyberpunk_grab_zone == BODY_ZONE_PRECISE_NECK

/mob/living/proc/is_cyberpunk_mouth_grabbed(grab_level = GRAB_PASSIVE)
	var/mob/living/grabber = pulledby
	return istype(grabber) && grabber.pulling == src && grabber.grab_state >= grab_level && grabber.is_cyberpunk_grab_zone_mouth()

/mob/living/proc/apply_cyberpunk_grab_zone_effects(mob/living/target)
	if(!istype(target) || pulling != target)
		return FALSE
	if(is_cyberpunk_grab_zone_eyes())
		if(grab_state >= GRAB_AGGRESSIVE)
			target.adjust_temp_blindness(2 SECONDS)
		else
			target.set_eye_blur_if_lower(4 SECONDS)
	return TRUE

/mob/living/proc/get_cyberpunk_grab_power(mob/living/target, upgrade = FALSE)
	var/grab_power = get_character_skill_level(SKILL_GRAPPLING)
	var/obj/item/organ/cyberimp/brain/anti_drop/grip_implant
	if(iscarbon(src))
		var/mob/living/carbon/carbon_owner = src
		grip_implant = locate(/obj/item/organ/cyberimp/brain/anti_drop) in carbon_owner.organs
	if(istype(grip_implant) && grip_implant.is_implant_functional())
		grab_power *= grip_implant.grip_strength_multiplier
	return round(grab_power)

/mob/living/proc/get_cyberpunk_grab_resistance(mob/living/grabber)
	return get_character_skill_level(SKILL_ATHLETICS)

/mob/living/proc/get_cyberpunk_grab_stamina_cost(base_cost = STAMINA_COST_ATTACK)
	var/reduction = get_cyberpunk_skill_perk_bonus(SKILL_GRAPPLING, 4)
	return base_cost * max(0.1, 1 - reduction * 0.01)

/mob/living/proc/get_cyberpunk_grab_max_durability(grab_level = grab_state)
	switch(grab_level)
		if(GRAB_PASSIVE)
			return combat_mode ? 15 : 5
		if(GRAB_AGGRESSIVE)
			return 25
		if(GRAB_TWOHANDED, GRAB_KILL)
			var/strength_bonus = round(get_attribute_value(ATTRIBUTE_STRENGTH) * get_cyberpunk_skill_perk_bonus(SKILL_GRAPPLING, 3) * 0.01)
			return 50 + strength_bonus
	return 0

/mob/living/proc/reset_cyberpunk_grab_durability()
	cyberpunk_grab_max_durability = get_cyberpunk_grab_max_durability()
	var/mob/living/grabbed = pulling
	if(istype(grabbed))
		cyberpunk_grab_max_durability = round(cyberpunk_grab_max_durability * grabbed.get_cyberpunk_fortitude_incoming_grab_durability_multiplier())
	cyberpunk_grab_durability = cyberpunk_grab_max_durability

/mob/living/proc/get_cyberpunk_grab_durability_ratio()
	if(cyberpunk_grab_max_durability <= 0)
		return 0
	return cyberpunk_grab_durability / cyberpunk_grab_max_durability

/mob/living/proc/reinforce_cyberpunk_grab()
	reset_cyberpunk_grab_durability()
	var/mob/living/grabbed = pulling
	if(istype(grabbed))
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] tightens the grip on [grabbed.declent_ru(ACCUSATIVE)]!"), span_warning("You tighten your grip on [grabbed.declent_ru(ACCUSATIVE)]."))
	return TRUE

/mob/living/proc/reduce_cyberpunk_grab_durability(amount, mob/living/source = null)
	if(amount <= 0 || !isliving(pulling))
		return FALSE
	if(cyberpunk_grab_max_durability <= 0)
		reset_cyberpunk_grab_durability()
	cyberpunk_grab_durability = max(0, cyberpunk_grab_durability - amount)
	if(cyberpunk_grab_durability > 0)
		return TRUE
	var/mob/living/grabbed = pulling
	var/old_grab_state = grab_state
	if(grab_state > GRAB_PASSIVE)
		setGrabState(max(GRAB_PASSIVE, grab_state - 1))
	else
		reset_cyberpunk_grab_durability()
	reset_cyberpunk_grab_durability()
	if(istype(grabbed))
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))]'s grip on [grabbed.declent_ru(ACCUSATIVE)] weakens!"), span_warning("Your grip weakens."))
	log_combat(src, grabbed, "weakened grab", addition = "from [old_grab_state] to [grab_state]")
	return TRUE

/mob/living/proc/get_cyberpunk_grab_resist_amount()
	return 5 + get_attribute_value(ATTRIBUTE_STRENGTH)

/mob/living/proc/get_cyberpunk_grab_resist_cooldown()
	return max(0, 2 SECONDS - (get_attribute_value(ATTRIBUTE_DEXTERITY) * 0.2 SECONDS))

/mob/living/proc/can_cyberpunk_grab_succeed(mob/living/target, upgrade = FALSE)
	if(!istype(target) || !target.combat_mode)
		return TRUE
	var/grabber_power = get_cyberpunk_grab_power(target, upgrade)
	var/target_resistance = target.get_cyberpunk_grab_resistance(src)
	if(upgrade)
		if(grabber_power > target_resistance)
			return TRUE
		return prob(get_cyberpunk_skill_perk_bonus(SKILL_GRAPPLING, 1))
	return grabber_power >= target_resistance

/mob/living/proc/try_cyberpunk_grapple_stagger_on_grab(mob/living/target)
	if(!istype(target))
		return FALSE
	var/stagger_chance = get_cyberpunk_skill_perk_bonus(SKILL_GRAPPLING, 6, "value_1")
	if(stagger_chance <= 0 || !prob(stagger_chance))
		return FALSE
	target.adjust_staggered_up_to(2 SECONDS, 6 SECONDS)
	visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))]'s grab makes [target.declent_ru(ACCUSATIVE)] stagger!"), span_warning("Your grab makes [target.declent_ru(ACCUSATIVE)] stagger."))
	return TRUE

/mob/living/proc/get_cyberpunk_failed_grab_cooldown()
	return max(0, 1 SECONDS - get_character_skill_level(SKILL_GRAPPLING))

/mob/living/proc/fail_cyberpunk_grab_attempt(mob/living/target, upgrade = FALSE)
	cyberpunk_grab_next_attempt = world.time + get_cyberpunk_failed_grab_cooldown()
	if(upgrade)
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] fails to strengthen the grab on [target.declent_ru(ACCUSATIVE)]."), span_warning("You fail to strengthen the grab."))
	else
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] fails to grab [target.declent_ru(ACCUSATIVE)]."), span_warning("You fail to grab [target.declent_ru(ACCUSATIVE)]."))
	return FALSE

/mob/living/proc/cyberpunk_grab_action_delay(mob/living/target, upgrade = FALSE)
	if(!client || !istype(target))
		return TRUE
	if(world.time < cyberpunk_grab_next_attempt)
		balloon_alert(src, "recovering")
		return FALSE
	visible_message(span_notice("[capitalize(declent_ru(NOMINATIVE))] reaches for [target.declent_ru(ACCUSATIVE)]."), span_notice("You reach for [target.declent_ru(ACCUSATIVE)]."))
	if(!cp13_using_tail && !do_after(src, 0.5 SECONDS, target))
		return FALSE
	if(!Adjacent(target) || QDELETED(target) || stat > SOFT_CRIT)
		return FALSE
	if(!cp13_using_tail && !get_cyberpunk_free_grab_hand())
		to_chat(src, span_warning("Нужна свободная рука для захвата."))
		return FALSE
	spend_stamina(get_cyberpunk_grab_stamina_cost(), "attack", TRUE)
	if(!can_cyberpunk_grab_succeed(target, upgrade))
		if(!upgrade)
			cyberpunk_contested_grab_target = WEAKREF(target)
		return fail_cyberpunk_grab_attempt(target, upgrade)
	return TRUE

/mob/living/proc/create_cyberpunk_grab_hold_item(atom/movable/target, power_hold = FALSE)
	var/obj/item/cyberpunk_grab_hold/hold_item = new(src)
	hold_item.holder = src
	hold_item.grabbed = target
	hold_item.power_hold = power_hold
	hold_item.name = power_hold ? "two-handed grab" : "grab hold"
	hold_item.desc = power_hold ? "This hand reinforces a two-handed grab." : "This hand is occupied by an active grab."
	if(isobj(target))
		hold_item.name = "Удержание ([target.name])"
		hold_item.desc = "Эта рука занята, пока вы тащите [target.declent_ru(ACCUSATIVE)]."
	return hold_item

/mob/living/proc/equip_cyberpunk_grab_hold_item(atom/movable/target, power_hold = FALSE)
	var/hand_index = get_cyberpunk_free_grab_hand()
	if(!hand_index)
		return null
	var/obj/item/cyberpunk_grab_hold/hold_item = create_cyberpunk_grab_hold_item(target, power_hold)
	if(!put_in_hand(hold_item, hand_index))
		qdel(hold_item)
		return null
	return hold_item

/mob/living/proc/get_cyberpunk_free_grab_hand()
	if(has_hand_for_held_index(active_hand_index) && !get_active_held_item())
		return active_hand_index
	for(var/hand_index in get_empty_held_indexes())
		if(has_hand_for_held_index(hand_index))
			return hand_index
	return null

/mob/living/proc/update_cyberpunk_grab_hold_items()
	var/mob/living/grabbed = pulling
	if(!istype(grabbed))
		clear_cyberpunk_grab_hold_items()
		return FALSE
	if(cp13_using_tail)
		return TRUE
	if(!cyberpunk_grab_hold_item || QDELETED(cyberpunk_grab_hold_item))
		cyberpunk_grab_hold_item = equip_cyberpunk_grab_hold_item(grabbed)
	if(!cyberpunk_grab_hold_item)
		stop_pulling()
		return FALSE
	cyberpunk_grab_hold_item.grabbed = grabbed
	if(grab_state >= GRAB_TWOHANDED)
		if(!cyberpunk_grab_power_hold_item || QDELETED(cyberpunk_grab_power_hold_item))
			cyberpunk_grab_power_hold_item = equip_cyberpunk_grab_hold_item(grabbed, TRUE)
		if(!cyberpunk_grab_power_hold_item)
			to_chat(src, span_warning("You need a second hand for a two-handed grab."))
			setGrabState(GRAB_AGGRESSIVE)
			return FALSE
		cyberpunk_grab_power_hold_item.grabbed = grabbed
	else
		QDEL_NULL(cyberpunk_grab_power_hold_item)
	return TRUE

/mob/living/proc/clear_cyberpunk_grab_hold_items()
	QDEL_NULL(cyberpunk_grab_power_hold_item)
	QDEL_NULL(cyberpunk_grab_hold_item)

/mob/living/start_pulling(atom/movable/AM, state, force = pull_force, supress_message = FALSE)
	if(!AM || !src)
		return FALSE
	if(!(AM.can_be_pulled(src, force)))
		return FALSE
	if(throwing || !(mobility_flags & MOBILITY_PULL))
		return FALSE
	if(SEND_SIGNAL(src, COMSIG_LIVING_TRY_PULL, AM, force) & COMSIG_LIVING_CANCEL_PULL)
		return FALSE
	if(SEND_SIGNAL(AM, COMSIG_LIVING_TRYING_TO_PULL, src, force) & COMSIG_LIVING_CANCEL_PULL)
		return FALSE
	if(isliving(AM))
		var/mob/living/living_target = AM
		if(!cp13_using_tail && !get_cyberpunk_free_grab_hand())
			to_chat(src, span_warning("Нужна свободная рука для захвата."))
			return FALSE
		if(combat_mode && living_target.combat_mode && world.time < living_target.cyberpunk_grab_protected_until)
			to_chat(src, span_warning("Цель только что вырвалась из захвата."))
			return FALSE
		if(!cyberpunk_grab_action_delay(living_target))
			return FALSE

	AM.add_fingerprint(src)

	// If we're pulling something then drop what we're currently pulling and pull this instead.
	if(pulling)
		// Are we trying to pull something we are already pulling? Then just stop here, no need to continue.
		if(AM == pulling)
			return FALSE
		stop_pulling()

	changeNext_move(CLICK_CD_GRABBING)

	if(AM.pulledby)
		if(!supress_message)
			AM.visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] оттаскивает [AM.declent_ru(ACCUSATIVE)] из захвата [AM.pulledby.declent_ru(GENITIVE)]."), \
							span_danger("[capitalize(declent_ru(NOMINATIVE))] оттаскивает вас из захвата [AM.pulledby.declent_ru(GENITIVE)]"), null, null, src)
			to_chat(src, span_notice("Вы оттаскиваете [AM.declent_ru(ACCUSATIVE)] из захвата [AM.pulledby.declent_ru(GENITIVE)]"))
		log_combat(AM, AM.pulledby, "pulled from", src)
		AM.pulledby.stop_pulling() //an object can't be pulled by two mobs at once.

	pulling = AM
	AM.set_pulledby(src)
	if(isliving(AM))
		set_cyberpunk_grab_zone(zone_selected)

	SEND_SIGNAL(src, COMSIG_LIVING_START_PULL, AM, state, force)

	if(!supress_message)
		var/sound_to_play = 'sound/items/weapons/thudswoosh.ogg'
		if(ishuman(src))
			var/mob/living/carbon/human/H = src
			if(H.dna.species.grab_sound)
				sound_to_play = H.dna.species.grab_sound
			if(HAS_TRAIT(H, TRAIT_STRONG_GRABBER))
				sound_to_play = null
		playsound(src.loc, sound_to_play, 50, TRUE, -1)
	update_pull_hud_icon()

	if(ismob(AM))
		var/mob/M = AM

		log_combat(src, M, "grabbed", addition="passive grab")
		if(!supress_message && !(iscarbon(AM) && HAS_TRAIT(src, TRAIT_STRONG_GRABBER)))
			if(ishuman(M))
				var/mob/living/carbon/human/grabbed_human = M
				var/grabbed_by_hands = (zone_selected == "l_arm" || zone_selected == "r_arm") && grabbed_human.usable_hands > 0
				M.visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))][grabbed_by_hands ? "":" пассивно"] хватает[grabbed_by_hands ? " за руки":""] [M.declent_ru(ACCUSATIVE)]!"), \
								span_warning("[capitalize(declent_ru(NOMINATIVE))][grabbed_by_hands ? "":" пассивно"] хватает вас[grabbed_by_hands ? " за руки":""]!"), null, null, src)
				to_chat(src, span_notice("Вы[grabbed_by_hands ? "":" пассивно"] хватаете [M.declent_ru(ACCUSATIVE)][grabbed_by_hands ? " за руки":""]!"))
				grabbed_human.share_blood_on_touch(src, grabbed_by_hands ? ITEM_SLOT_GLOVES : ITEM_SLOT_ICLOTHING|ITEM_SLOT_OCLOTHING)
			else
				M.visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] пассивно хватает [M.declent_ru(ACCUSATIVE)]!"), \
								span_warning("[capitalize(declent_ru(NOMINATIVE))] пассивно хватает вас!"), null, null, src)
				to_chat(src, span_notice("Вы пассивно хватаете [M.declent_ru(ACCUSATIVE)]!"))

		if(isliving(M))
			var/mob/living/L = M

			SEND_SIGNAL(M, COMSIG_LIVING_GET_PULLED, src)
			//Share diseases that are spread by touch
			for(var/thing in diseases)
				var/datum/disease/D = thing
				if(D.spread_flags & DISEASE_SPREAD_CONTACT_SKIN)
					L.ContactContractDisease(D)

			for(var/thing in L.diseases)
				var/datum/disease/D = thing
				if(D.spread_flags & DISEASE_SPREAD_CONTACT_SKIN)
					ContactContractDisease(D)

			if(iscarbon(L))
				var/mob/living/carbon/C = L
				if(HAS_TRAIT(src, TRAIT_STRONG_GRABBER))
					C.grabbedby(src)

			update_pull_movespeed()
			try_cyberpunk_grapple_stagger_on_grab(L)
			apply_cyberpunk_grab_zone_effects(L)

		set_pull_offsets(M, state)
		if(!update_cyberpunk_grab_hold_items())
			return FALSE
		reset_cyberpunk_grab_durability()
		return TRUE

/**
 * Updates the offsets of the passed mob according to the passed grab state and the direction between them and us
 *
 * * M - the mob to update the offsets of
 * * grab_state - the state of the grab
 * * animate - whether or not to animate the offsets
 */
/mob/living/set_pull_offsets(mob/living/mob_to_set, grab_state = GRAB_PASSIVE, animate = TRUE)
	if(mob_to_set.buckled)
		return //don't make them change direction or offset them if they're buckled into something.
	var/offset = 0
	switch(grab_state)
		if(GRAB_PASSIVE)
			offset = GRAB_PIXEL_SHIFT_PASSIVE
		if(GRAB_AGGRESSIVE)
			offset = GRAB_PIXEL_SHIFT_AGGRESSIVE
		if(GRAB_TWOHANDED)
			offset = GRAB_PIXEL_SHIFT_AGGRESSIVE
		if(GRAB_KILL)
			offset = GRAB_PIXEL_SHIFT_AGGRESSIVE
	mob_to_set.setDir(get_dir(mob_to_set, src))
	var/dir_filter = mob_to_set.dir
	if(ISDIAGONALDIR(dir_filter))
		dir_filter = EWCOMPONENT(dir_filter)
	switch(dir_filter)
		if(NORTH)
			mob_to_set.add_offsets(GRABBING_TRAIT, x_add = 0, y_add = offset, animate = animate)
		if(SOUTH)
			mob_to_set.add_offsets(GRABBING_TRAIT, x_add = 0, y_add = -offset, animate = animate)
		if(EAST)
			if(mob_to_set.lying_angle == LYING_ANGLE_WEST) //update the dragged dude's direction if we've turned
				mob_to_set.set_lying_angle(LYING_ANGLE_EAST)
			mob_to_set.add_offsets(GRABBING_TRAIT, x_add = offset, y_add = 0, animate = animate)
		if(WEST)
			if(mob_to_set.lying_angle == LYING_ANGLE_EAST)
				mob_to_set.set_lying_angle(LYING_ANGLE_WEST)
			mob_to_set.add_offsets(GRABBING_TRAIT, x_add = -offset, y_add = 0, animate = animate)

/**
 * Removes any offsets from the passed mob that are related to being grabbed
 *
 * * M - the mob to remove the offsets from
 * * override - if TRUE, the offsets will be removed regardless of the mob's buckled state
 * otherwise we won't remove the offsets if the mob is buckled
 */
/mob/living/reset_pull_offsets(mob/living/M, override)
	if(!override && M.buckled)
		return
	M.remove_offsets(GRABBING_TRAIT)

//mob verbs are a lot faster than object verbs
//for more info on why this is not atom/pull, see examinate() in mob.dm
/mob/living/pulled(atom/movable/AM as mob|obj in oview(1))
	set name = "Pull"
	set category = null // BANDASTATION REPLACEMENT: Original: "Object"

	if(istype(AM) && Adjacent(AM))
		if(ishuman(src) && isobj(AM) && cyberpunk_uses_city_comms())
			pull_cyberpunk_object_by_hand(AM)
		else
			start_pulling(AM)
	else if(!combat_mode) // Don't cancel pulls if misclicking in combat mode.
		stop_pulling()

/// The explicit object-pull action occupies a hand, just like a passive grab.
/mob/living/proc/pull_cyberpunk_object_by_hand(obj/target)
	var/has_grip = !QDELETED(cyberpunk_grab_hold_item) && is_holding(cyberpunk_grab_hold_item)
	if(has_grip && cyberpunk_grab_hold_item.grabbed == target && pulling == target)
		return TRUE
	if(!has_grip && !get_cyberpunk_free_grab_hand())
		to_chat(src, span_warning("Нужна свободная рука, чтобы тащить предмет."))
		return FALSE
	if(pulling != target)
		start_pulling(target)
	if(pulling != target)
		return FALSE
	cyberpunk_grab_hold_item = equip_cyberpunk_grab_hold_item(target)
	if(!cyberpunk_grab_hold_item)
		stop_pulling()
		return FALSE
	return TRUE

/mob/living/stop_pulling()
	cp13_using_tail = FALSE
	if(ismob(pulling))
		reset_pull_offsets(pulling)
	var/mob/living/target = pulling
	if(istype(target) && combat_mode && target.combat_mode)
		target.cyberpunk_grab_protected_until = world.time + 1.5 SECONDS
	. = ..()
	cyberpunk_grab_durability = 0
	cyberpunk_grab_max_durability = 0
	clear_cyberpunk_grab_hold_items()
	update_pull_movespeed()
	update_pull_hud_icon()

/mob/living/verb/stop_pulling1()
	set name = "Stop Pulling"
	set category = null // BANDASTATION REPLACEMENT: Original: "IC"
	stop_pulling()

//same as above
/mob/living/pointed(atom/A)
	if(INCAPACITATED_IGNORING(src, INCAPABLE_RESTRAINTS))
		return FALSE

	return ..()

/mob/living/_pointed(atom/pointing_at)
	if(!..())
		return FALSE
	log_message("points at [pointing_at]", LOG_EMOTE)
	visible_message(span_infoplain("[span_name("[capitalize(declent_ru(NOMINATIVE))]")] указывает на [pointing_at.declent_ru(ACCUSATIVE)]."), span_notice("Вы указываете на [pointing_at.declent_ru(ACCUSATIVE)]."))

/mob/living/succumb(whispered as num|null)
	set hidden = TRUE
	if (!CAN_SUCCUMB(src))
		if(HAS_TRAIT(src, TRAIT_SUCCUMB_OVERRIDE))
			if(whispered)
				to_chat(src, span_notice("Ваше бессмертное тело не даёт вам умереть! Пока вы не нажмёте кнопку на экране."), type=MESSAGE_TYPE_INFO)
				return
		else
			to_chat(src, span_warning("Вы не можете сдаться смерти! Эта жизнь продолжается."), type=MESSAGE_TYPE_INFO)
			return
	log_message("Has [whispered ? "whispered his final words" : "succumbed to death"] with [round(health, 0.1)] points of health!", LOG_ATTACK)
	adjust_oxy_loss(health - HEALTH_THRESHOLD_DEAD)
	updatehealth()
	if(!whispered)
		to_chat(src, span_notice("Вы сдались и отдались смерти."))
	investigate_log("has succumbed to death.", INVESTIGATE_DEATHS)
	death()

// Remember, anything that influences this needs to call update_incapacitated somehow when it changes
// Most often best done in [code/modules/mob/living/init_signals.dm]
/mob/living/build_incapacitated(flags)
	// Holds a set of flags that describe how we are currently incapacitated
	var/incap_status = NONE
	if(HAS_TRAIT(src, TRAIT_INCAPACITATED))
		incap_status |= TRADITIONAL_INCAPACITATED
	if(HAS_TRAIT(src, TRAIT_RESTRAINED))
		incap_status |= INCAPABLE_RESTRAINTS
	if(pulledby && pulledby.grab_state >= GRAB_AGGRESSIVE)
		incap_status |= INCAPABLE_GRAB
	if(HAS_TRAIT(src, TRAIT_STASIS))
		incap_status |= INCAPABLE_STASIS

	return incap_status

/mob/living/canUseStorage()
	if (usable_hands <= 0)
		return FALSE
	return TRUE


//This proc is used for mobs which are affected by pressure to calculate the amount of pressure that actually
//affects them once clothing is factored in. ~Errorage
/mob/living/calculate_affecting_pressure(pressure)
	return pressure

/mob/living/getMaxHealth()
	return maxHealth

/mob/living/setMaxHealth(newMaxHealth)
	maxHealth = newMaxHealth

/// Returns the health of the mob while ignoring damage of non-organic (prosthetic) limbs
/// Used by cryo cells to not permanently imprison those with damage from prosthetics,
/// as they cannot be healed through chemicals.
/mob/living/get_organic_health()
	return health

// MOB PROCS //END

/mob/living/mob_sleep()
	set name = "Sleep"
	set category = "IC"
	set hidden = FALSE

	if(IsSleeping() || HAS_TRAIT(src, TRAIT_KNOCKEDOUT))
		return
	if(HAS_TRAIT(src, TRAIT_SLEEPIMMUNE))
		to_chat(src, span_warning("Вам не удаётся уснуть."))
		return
	if(cyberpunk_sleep_preparing)
		to_chat(src, span_notice("Вы уже пытаетесь уснуть."))
		return

	cyberpunk_sleep_preparing = TRUE
	if(!confirm_cyberpunk_sleep() || HAS_TRAIT(src, TRAIT_INCAPACITATED) || HAS_TRAIT(src, TRAIT_SLEEPIMMUNE))
		cyberpunk_sleep_preparing = FALSE
		return

	to_chat(src, span_notice("Вы закрываете глаза и пытаетесь уснуть."))
	var/finished = do_after(src, get_cyberpunk_sleep_prepare_time(), target = src, stamina_cost_per_second = 0)
	cyberpunk_sleep_preparing = FALSE
	if(IsSleeping())
		return
	if(!finished || HAS_TRAIT(src, TRAIT_SLEEPIMMUNE) || !SetSleeping(40 SECONDS))
		to_chat(src, span_warning("Вам не удалось уснуть."))
		return
	to_chat(src, span_notice("Вы засыпаете."))

/mob/living/proc/confirm_cyberpunk_sleep()
	return tgui_alert(src, "Немного поспать?", "Сон", list("Уснуть", "Отмена")) == "Уснуть"

/mob/get_contents()


/**
 * Gets ID card from a mob.
 * Argument:
 * * hand_firsts - boolean that checks the hands of the mob first if TRUE.
 */
/mob/living/get_idcard(hand_first)
	if(!length(held_items)) //Early return for mobs without hands.
		return
	//Check hands
	var/obj/item/held_item = get_active_held_item()
	if(held_item) //Check active hand
		. = held_item.GetID()
	if(!.) //If there is no id, check the other hand
		held_item = get_inactive_held_item()
		if(held_item)
			. = held_item.GetID()

/**
 * Returns the access list for this mob
 */
/mob/living/get_access()
	var/list/access_list = list()
	SEND_SIGNAL(src, COMSIG_MOB_RETRIEVE_ACCESS, access_list)
	return access_list

/mob/living/get_id_in_hand()
	var/obj/item/held_item = get_active_held_item()
	if(!held_item)
		return
	return held_item.GetID()

/datum/mind/var/datum/weakref/cyberpunk_personal_bank_account

/mob/living/get_bank_account()
	RETURN_TYPE(/datum/bank_account)
	var/datum/bank_account/account = mind?.cyberpunk_personal_bank_account?.resolve()
	if(account && can_use_cyberpunk_crypto_memory())
		return account
	var/obj/item/card/id/I = get_idcard()

	if(I?.registered_account)
		account = I.registered_account
		remember_data("bank_account", account.account_id)
		return account

// CYBERPUNK BUILD - rebuild and delete before release
/// Assigns a reusable Cyberpunk NPC interaction profile to this mob.
/mob/living/proc/cyberpunk_setup_npc_profile(
	greeting = "Need something?",
	title = "street contact",
	faction = "independent",
	list/dialog_options,
	list/shop_items,
	list/services,
)
	QDEL_NULL(cyberpunk_npc_profile)
	cyberpunk_npc_profile = new(src, greeting, title, faction)
	if(dialog_options)
		for(var/datum/cyberpunk_npc_dialog_option/option as anything in dialog_options)
			cyberpunk_npc_profile.dialog_options += option
	if(shop_items)
		for(var/datum/cyberpunk_npc_shop_item/item as anything in shop_items)
			cyberpunk_npc_profile.shop_items += item
	if(services)
		for(var/datum/cyberpunk_npc_service/service as anything in services)
			cyberpunk_npc_profile.services += service
	return cyberpunk_npc_profile

/mob/living/proc/cyberpunk_vendor_is_open()
	return TRUE

/// Minimal test setup for temporary city NPCs until map roles bind real profiles.
/mob/living/proc/cyberpunk_setup_default_npc_vendor()
	var/list/dialog = list(
		new /datum/cyberpunk_npc_dialog_option("rumors", "Что слышно в городе?", "У корпораций долги, у нас контракты. Город крутится, пока платят."),
		new /datum/cyberpunk_npc_dialog_option("services", "Чем можешь помочь?", "Покупаю и продаю вещи, лечу и чиню снаряжение. Можно сменить причёску, переделать одежду или набить тату."),
	)
	var/list/shop = list(
		new /datum/cyberpunk_npc_shop_item("food_bread", "Хлеб", "Буханка простого хлеба.", /obj/item/food/bread/plain, "food", 35, 10, 8),
		new /datum/cyberpunk_npc_shop_item("water", "Газированная вода", "Банка содовой.", /obj/item/reagent_containers/cup/soda_cans/sodawater, "water", 20, 5, 12),
		new /datum/cyberpunk_npc_shop_item("cigarettes", "Сигареты", "Пачка сигарет.", /obj/item/storage/fancy/cigarettes, "cigarettes", 45, 8, 6),
		new /datum/cyberpunk_npc_shop_item("toy_ball", "Баскетбольный мяч", "Мяч для уличной игры.", /obj/item/toy/basketball, "toys", 70, 15, 2),
		new /datum/cyberpunk_npc_shop_item("jumpsuit", "Серый комбинезон", "Занимает слоты груди и штанов.", /obj/item/clothing/under/color/grey, "equipment", 90, 20, 3),
		new /datum/cyberpunk_npc_shop_item("parts", "Модуль сканирования", "Деталь для сборки оборудования.", /obj/item/stock_parts/scanning_module, "parts", 120, 25, 4),
	)
	var/list/services = list(
		new /datum/cyberpunk_npc_service/healing,
		new /datum/cyberpunk_npc_service/repair,
		new /datum/cyberpunk_npc_service/designer,
		new /datum/cyberpunk_npc_service/stylist,
	)
	return cyberpunk_setup_npc_profile("Что ищешь?", "Универсальная лавка", "independent", dialog, shop, services)

/// The customer tile determines the far side. Prefer the tile directly opposite.
/obj/structure/table/proc/cp13_counter_vendor(mob/living/user)
	if(is_flipped || !isturf(loc) || !isturf(user?.loc) || user.z != z || get_dist(user, src) != 1 || !user.Adjacent(src))
		return null
	var/facing = get_dir(user, src)
	for(var/angle in list(0, 45, -45))
		var/turf/spot = get_step(src, turn(facing, angle))
		for(var/mob/living/carbon/human/cyberpunk_npc/vendor/seller in spot)
			if(!QDELETED(seller) && seller.cyberpunk_vendor_stall_turf == spot && seller.Adjacent(src) && can_see(user, seller, 2))
				return seller
	return null

/// Recheck the intervening table on every action, including after modal prompts.
/mob/living/proc/cp13_npc_in_reach(mob/living/user)
	if(Adjacent(user))
		return TRUE
	if(!istype(src, /mob/living/carbon/human/cyberpunk_npc/vendor) || user.z != z || get_dist(user, src) != 2 || user.combat_mode || !isturf(user.loc))
		return FALSE
	var/facing = get_dir(user, src)
	for(var/angle in list(0, 45, -45))
		var/obj/structure/table/counter = locate() in get_step(user, turn(facing, angle))
		if(counter?.cp13_counter_vendor(user) == src)
			return TRUE
	return FALSE

/mob/living/proc/cyberpunk_can_talk_to_npc(mob/living/user)
	if(!cyberpunk_npc_profile || QDELETED(cyberpunk_npc_profile))
		return FALSE
	if(stat != CONSCIOUS)
		return FALSE
	if(!istype(user) || user.stat != CONSCIOUS)
		return FALSE
	if(!cp13_npc_in_reach(user))
		to_chat(user, span_warning("Подойдите к собеседнику или к прилавку."))
		return FALSE
	return TRUE

/mob/living/proc/cyberpunk_open_npc_dialog(mob/living/user)
	if(!cyberpunk_can_talk_to_npc(user))
		return FALSE
	cyberpunk_npc_profile.open_dialog(user)
	return TRUE

/mob/living/proc/cyberpunk_open_npc_trade(mob/living/user)
	if(!cyberpunk_can_talk_to_npc(user))
		return FALSE
	cyberpunk_npc_profile.open_trade(user)
	return TRUE

/mob/living/verb/cyberpunk_talk_to_npc()
	set name = "Talk to NPC"
	set category = null
	set src in oview(1)

	var/mob/living/user = usr
	cyberpunk_open_npc_dialog(user)

/mob/living/verb/cyberpunk_trade_with_npc()
	set name = "Trade with NPC"
	set category = null
	set src in oview(1)

	var/mob/living/user = usr
	cyberpunk_open_npc_trade(user)

ADMIN_VERB(cyberpunk_make_test_vendor, R_DEBUG, "Make Test NPC Vendor", "Spawn an experimental vendor on the adjacent tile.", ADMIN_CATEGORY_DEBUG)
	var/mob/living/admin_mob = user.mob
	if(!istype(admin_mob) || !get_turf(admin_mob))
		return
	var/turf/spawn_turf = get_step(admin_mob, admin_mob.dir) || get_turf(admin_mob)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/npc = new(spawn_turf)
	npc.cyberpunk_vendor_stall_turf = spawn_turf
	to_chat(user, span_notice("Spawned [npc] with temporary vendor services."))
	npc.cyberpunk_open_npc_dialog(admin_mob)

ADMIN_VERB(cyberpunk_apply_test_vendor_profile, R_DEBUG, "Apply Test Vendor Profile", "Give a nearby NPC the experimental vendor profile.", ADMIN_CATEGORY_DEBUG, mob/living/target in oview(1))
	if(QDELETED(target) || !user.mob?.Adjacent(target))
		return
	target.cyberpunk_setup_default_npc_vendor()
	to_chat(user, span_notice("[target] now has a temporary NPC vendor profile."))

ADMIN_VERB(cyberpunk_spawn_test_npc, R_DEBUG, "Spawn Test Cyberpunk NPC", "Spawn a test city NPC from its role.", ADMIN_CATEGORY_DEBUG)
	var/mob/admin_mob = user.mob
	if(!get_turf(admin_mob))
		return
	var/list/choices = list(
		"general vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor,
		"food vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/food,
		"water vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/water,
		"smokes vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/smokes,
		"gear vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/gear,
		"misc vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/misc,
		"toy vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/toys,
		"clothing vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/clothing,
		"stylist" = /mob/living/carbon/human/cyberpunk_npc/vendor/stylist,
		"designer" = /mob/living/carbon/human/cyberpunk_npc/vendor/designer,
		"implant vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/implants,
		"parts vendor" = /mob/living/carbon/human/cyberpunk_npc/vendor/parts,
		"supplies and equipment" = /mob/living/carbon/human/cyberpunk_npc/vendor/supplies,
		"garage and dealership" = /mob/living/carbon/human/cyberpunk_npc/vendor/motor,
		"bystander" = /mob/living/carbon/human/cyberpunk_npc/bystander,
		"runner" = /mob/living/carbon/human/cyberpunk_npc/runner,
		"worker" = /mob/living/carbon/human/cyberpunk_npc/worker,
		"Benn specialist" = /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/benn,
		"Crimson Team specialist" = /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/field_medical,
		"Ryaznov specialist" = /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov,
		"Starlight specialist" = /mob/living/carbon/human/cyberpunk_npc/corporate_specialist/starlight,
		"security test heavy" = /mob/living/carbon/human/cyberpunk_npc/security,
	)
	var/picked = tgui_input_list(user, "Spawn which temporary NPC?", "Cyberpunk NPC", choices)
	if(!picked || !get_turf(admin_mob))
		return
	var/turf/spawn_turf = get_step(admin_mob, admin_mob.dir) || get_turf(admin_mob)
	var/npc_type = choices[picked]
	var/mob/living/carbon/human/cyberpunk_npc/npc = new npc_type(spawn_turf)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = npc
	if(istype(vendor))
		vendor.cyberpunk_vendor_stall_turf = spawn_turf
	to_chat(user, span_notice("Spawned [npc] ([picked])."))

/mob/living/verb/cyberpunk_create_test_wardrobe()
	set name = "Create Test Wardrobe"
	set category = "IC"

	var/turf/spawn_turf = get_step(src, dir) || get_turf(src)
	var/obj/machinery/cyberpunk_wardrobe/wardrobe = new(spawn_turf)
	to_chat(src, span_notice("Created [wardrobe]."))

/mob/living/carbon/human/cyberpunk_npc
	real_name = "city local"
	name = "city local"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_city
	var/cyberpunk_stationary_npc = FALSE
	var/cyberpunk_issue_city_passport = TRUE
	var/cyberpunk_vendor_profile = "Горожанин"
	var/list/cyberpunk_vendor_categories
	var/list/cyberpunk_vendor_services
	var/cyberpunk_vendor_active = TRUE
	var/cyberpunk_vendor_night_cycle = FALSE
	var/turf/cyberpunk_vendor_stall_turf
	var/turf/cyberpunk_vendor_home_turf
	var/cyberpunk_vendor_last_restock_day = 1
	var/last_tier_two_batch = 0
	var/cyberpunk_ambient_phrase_key = "bystander"
	var/cyberpunk_ambient_speech_interval = 1 MINUTES
	var/cyberpunk_next_ambient_speech = 0
	var/cyberpunk_corporation_id
	var/datum/cyberpunk_city_staff_slot/cyberpunk_staff_slot
	var/cyberpunk_staff_channel
	var/cyberpunk_staff_report_at = 0
	var/cyberpunk_staff_last_health = 0

/// Selects the tool or an empty hand, putting down a spare item if necessary.
/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_select_work_hand(obj/item/tool)
	var/hand_index = tool ? get_held_index_of_item(tool) : null
	if(!hand_index)
		hand_index = get_cyberpunk_free_grab_hand()
	if(!hand_index)
		for(var/occupied_hand in 1 to length(held_items))
			var/obj/item/held_item = held_items[occupied_hand]
			if(!held_item || !has_hand_for_held_index(occupied_hand) || istype(held_item, /obj/item/storage/briefcase))
				continue
			if((held_item.item_flags & (ABSTRACT | DROPDEL)) || HAS_TRAIT(held_item, TRAIT_NODROP))
				continue
			if(dropItemToGround(held_item))
				hand_index = get_cyberpunk_free_grab_hand()
				break
	if(!hand_index || !has_hand_for_held_index(hand_index))
		return FALSE
	if(active_hand_index != hand_index && !swap_hand(hand_index, silent = TRUE))
		return FALSE
	var/obj/item/held = get_active_held_item()
	return active_hand_index == hand_index && (!held || held == tool)

/mob/living/carbon/human/cyberpunk_npc/Initialize(mapload, staff_corporation, datum/cyberpunk_city_staff_slot/staff)
	cyberpunk_staff_slot = staff
	cyberpunk_corporation_id = staff_corporation || cyberpunk_corporation_id
	. = ..()
	if(dna?.species?.type != /datum/species/human)
		set_species(/datum/species/human, icon_update = FALSE)
	cyberpunk_equip_staff_clothing()
	var/list/access_ids
	if(cyberpunk_corporation_id)
		access_ids = cyberpunk_corporation_role_accesses(cyberpunk_corporation_id, staff?.role == "guard" ? "agent" : "specialist")
	if(istype(src, /mob/living/carbon/human/cyberpunk_npc/security))
		access_ids = list("city:police")
		if(staff?.role == "police")
			// NPC training belongs to the patrol, without registering a player in SSticker.
			if(!mind)
				mind = new /datum/mind
				mind.name = real_name
				mind.set_current(src)
			mind.set_attribute_value(ATTRIBUTE_SPIRIT, 9)
			mind.set_attribute_value(ATTRIBUTE_DEXTERITY, 8)
			mind.set_attribute_value(ATTRIBUTE_PERCEPTION, 9)
			for(var/skill in list(SKILL_LIGHT_RANGED, SKILL_LIGHT_BLUNT, SKILL_POWER_UNARMED, SKILL_GRAPPLING, SKILL_EVASION))
				mind.set_character_skill_level(skill, 4, free = TRUE)
			mind.set_character_skill_level(SKILL_HEAVY_RANGED, 3, free = TRUE)
		ai_controller?.set_blackboard_key(BB_CP_AI_ROLE_PROFILE, CP_AI_ROLE_POLICE)
	if(length(access_ids))
		var/obj/item/card/id/cyberpunk_access/id_card = new(src)
		id_card.registered_name = real_name
		id_card.assignment = "Служебный пропуск"
		id_card.update_label()
		if(equip_to_slot_or_del(id_card, ITEM_SLOT_NECK, initial = TRUE))
			grant_cyberpunk_role_keys(access_ids, card_only = TRUE)
	if(staff)
		cyberpunk_equip_staff()
	if(cyberpunk_stationary_npc)
		ADD_TRAIT(src, TRAIT_IMMOBILIZED, "cyberpunk_stationary_npc")
		QDEL_NULL(ai_controller)
	cyberpunk_setup_city_npc_profile()
	if(cyberpunk_issue_city_passport && cyberpunk_uses_city_comms())
		cp13_registry().issue_npc(src, get_idcard(FALSE))
	if(mapload && cp13_initial_role && istype(src, /mob/living/carbon/human/cyberpunk_npc/bystander))
		cyb_pick_habits()
		SScyberpunk_city_ai.cyb_assign_street_role(src)
	update_body()

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_equip_staff_clothing()
	var/role = cyberpunk_staff_slot?.role
	if(!role)
		if(istype(src, /mob/living/carbon/human/cyberpunk_npc/security))
			role = "police"
		else if(istype(src, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist))
			role = "specialist"
		else if(istype(src, /mob/living/carbon/human/cyberpunk_npc/corporate_guard))
			role = "guard"
		else
			equip_to_slot_or_del(new /obj/item/clothing/under/color/grey(src), ITEM_SLOT_ICLOTHING, initial = TRUE)
			equip_to_slot_or_del(new /obj/item/clothing/shoes/sneakers/black(src), ITEM_SLOT_FEET, initial = TRUE)
			return

	var/uniform_type = cyberpunk_staff_uniform(cyberpunk_corporation_id, role, physique == FEMALE)
	var/obj/item/uniform = new uniform_type(src)
	if(equip_to_slot_or_del(uniform, ITEM_SLOT_ICLOTHING, initial = TRUE))
		uniform.on_outfit_equip(src, FALSE, ITEM_SLOT_ICLOTHING)
	switch(role)
		if("guard", "police")
			equip_to_slot_or_del(new /obj/item/clothing/gloves/color/black(src), ITEM_SLOT_GLOVES, initial = TRUE)
			equip_to_slot_or_del(new /obj/item/clothing/shoes/jackboots(src), ITEM_SLOT_FEET, initial = TRUE)
			equip_to_slot_or_del(new /obj/item/storage/backpack/satchel/leather(src), ITEM_SLOT_SHOULDER_LEFT, initial = TRUE)
			var/vest_type = /obj/item/clothing/suit/armor/vest/cyberpunk
			if(role == "police")
				vest_type = /obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/police
				equip_to_slot_or_del(new /obj/item/clothing/glasses/hud/security/cyberpunk_police(src), ITEM_SLOT_EYES, initial = TRUE)
				equip_to_slot_or_del(new /obj/item/storage/belt/security/cyberpunk_police(src), ITEM_SLOT_BELT, initial = TRUE)
				var/obj/item/clothing/under/police_uniform = w_uniform
				if(istype(police_uniform))
					var/obj/item/clothing/accessory/holster/holster = new /obj/item/clothing/accessory/holster/tacticool/cyberpunk_police(src)
					if(!police_uniform.attach_accessory(holster))
						qdel(holster)
			else
				switch(cyberpunk_corporation_id)
					if(CYBERPUNK_CORP_BENN)
						vest_type = /obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/benn
					if(CYBERPUNK_CORP_RYAZNOV)
						vest_type = /obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/ryaznov
					if(CYBERPUNK_CORP_STARLIGHT)
						vest_type = /obj/item/clothing/suit/armor/vest/cyberpunk/city_issue/starlight
			equip_to_slot_or_del(new vest_type(src), ITEM_SLOT_OCLOTHING, initial = TRUE)
		if("acting", "representative")
			equip_to_slot_or_del(new /obj/item/clothing/gloves/color/white(src), ITEM_SLOT_GLOVES, initial = TRUE)
			equip_to_slot_or_del(new /obj/item/clothing/shoes/laceup(src), ITEM_SLOT_FEET, initial = TRUE)
			equip_to_slot_or_del(new /obj/item/clothing/glasses/sunglasses(src), ITEM_SLOT_EYES, initial = TRUE)
			put_in_l_hand(new /obj/item/storage/briefcase/cyberpunk_representative(src))
		else
			equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/black(src), ITEM_SLOT_FEET, initial = TRUE)

/mob/living/carbon/human/cyberpunk_npc/Destroy()
	if(city_record)
		var/datum/cp13_passport_registry/registry = cp13_registry()
		registry.records -= city_record.number
		city_record = null
	if(SScyberpunk_round?.cyberpunk_round_started_at && !SScyberpunk_round.cyberpunk_round_end_credits_started && !mind?.key)
		var/list/credit = SScyberpunk_round.cyberpunk_extra_credit(src)
		if(credit)
			SScyberpunk_round.cyberpunk_round_departed_extras += list(credit)
	if(istype(src, /mob/living/carbon/human/cyberpunk_npc/security) && mind && !mind.key && mind.current == src && !client)
		QDEL_NULL(mind)
	cp13_visit?.release_guest()
	QDEL_NULL(cyberpunk_city_meal_account)
	cyberpunk_staff_slot = null
	return ..()

/mob/living/carbon/human/cyberpunk_npc/attack_hand(mob/user, list/modifiers)
	if(body_position == LYING_DOWN && !LAZYACCESS(modifiers, RIGHT_CLICK) && length(get_exposed_cp13_surgery_parts()))
		return ..()
	var/mob/living/living_user = user
	if(!cyberpunk_stationary_npc && istype(living_user) && !living_user.combat_mode && !LAZYACCESS(modifiers, RIGHT_CLICK))
		if(cyb_street_role && cyb_offer_street_service(living_user))
			return TRUE
		cyberpunk_try_prompted_ambient_speech(living_user, modifiers)
		return TRUE
	return ..()

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_has_active_threat()
	return ai_controller?.blackboard_key_exists(BB_CP_THREAT_TARGET)

/mob/living/carbon/human/cyberpunk_npc/cyberpunk_passage_blocked_by_combat()
	. = ..()
	if(. || client || !ai_controller)
		return
	var/datum/cyberpunk_law_case/incident = ai_controller.blackboard[BB_CP_LAW_CASE]
	if(incident && world.time < incident.expires_at)
		var/mob/living/suspect = incident.suspect?.resolve()
		return incident.severity >= 2 && (incident.officer_injured || (istype(suspect) && suspect.stat != DEAD && suspect.z == z))
	var/mob/living/threat = ai_controller.blackboard[BB_CP_THREAT_TARGET]
	return istype(threat) && !QDELETED(threat) && threat.stat != DEAD && threat.z == z

/// Click responses use ordinary speech. Unprompted chatter is shown only above the NPC.
/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_say_ambient_phrase(list/mob/living/listeners)
	if(world.time < cyberpunk_next_ambient_speech)
		return FALSE
	var/message = pick_list(CYBERPUNK_NPC_AMBIENT_FILE, cyberpunk_ambient_phrase_key)
	if(!message)
		return FALSE
	if(isnull(listeners))
		say(message, forced = "city ambient")
	else
		var/datum/language/language = get_selected_language()
		for(var/mob/living/listener as anything in listeners)
			listener.create_chat_message(src, language, message)
	cyberpunk_next_ambient_speech = world.time + cyberpunk_ambient_speech_interval
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_try_prompted_ambient_speech(mob/user, list/modifiers)
	if(cyberpunk_stationary_npc || LAZYACCESS(modifiers, RIGHT_CLICK))
		return FALSE
	var/mob/living/living_user = user
	if(!istype(living_user) || living_user.stat != CONSCIOUS || living_user.combat_mode)
		return FALSE
	if(stat != CONSCIOUS || client || combat_mode || !ai_controller || cyberpunk_has_active_threat())
		return FALSE
	if(ai_controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return FALSE
	if(!Adjacent(living_user))
		to_chat(living_user, span_warning("You need to be closer."))
		return TRUE
	return cyberpunk_say_ambient_phrase()

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_try_ambient_speech(list/active_players, list/listener_cooldowns)
	if(world.time < cyberpunk_next_ambient_speech)
		return 0
	if(cyberpunk_stationary_npc || stat != CONSCIOUS || client || !ai_controller)
		return 0
	if(cyberpunk_has_active_threat())
		return 0
	if(ai_controller.blackboard[BB_CP_PHANTOM_STATE] != CP_AI_PHANTOM_INACTIVE)
		return 0
	if(!cyberpunk_next_ambient_speech)
		cyberpunk_next_ambient_speech = world.time + rand(0, cyberpunk_ambient_speech_interval)
		return 0
	var/turf/current_turf = get_turf(src)
	if(!current_turf)
		return 0
	var/list/mob/living/listeners = list()
	for(var/mob/living/listener as anything in active_players)
		if(!listener.ckey || world.time < listener_cooldowns[listener.ckey])
			continue
		if(listener.z != current_turf.z || get_dist(listener, src) > 7)
			continue
		if(listener.is_blind() || HAS_TRAIT(listener, TRAIT_DEAF) || !can_see(listener, src, 7))
			continue
		if(listener.client?.prefs?.read_preference(/datum/preference/toggle/enable_runechat))
			listeners += listener
	if(!length(listeners) || !cyberpunk_say_ambient_phrase(listeners))
		return 0
	var/next_listener_speech = world.time + 1 MINUTES
	for(var/mob/living/listener as anything in listeners)
		listener_cooldowns[listener.ckey] = next_listener_speech
	return length(listeners)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_setup_city_npc_profile()
	var/list/dialog = list(
		new /datum/cyberpunk_npc_dialog_option("street", "Что слышно в городе?", "Город не спит. Только счёт за свет каждый раз приходит кому-то другому."),
		new /datum/cyberpunk_npc_dialog_option("work", "Как здесь с работой?", "Лучше подписать контракт. За одолжения здесь платят с процентами."),
	)
	var/list/services = list()
	var/static/list/service_pool = list(
		"healing" = /datum/cyberpunk_npc_service/healing,
		"repair" = /datum/cyberpunk_npc_service/repair,
		"designer" = /datum/cyberpunk_npc_service/designer,
		"stylist" = /datum/cyberpunk_npc_service/stylist,
	)
	var/list/products = list()
	if(istype(src, /mob/living/carbon/human/cyberpunk_npc/vendor) || cyberpunk_stationary_npc)
		for(var/service_id in cyberpunk_vendor_services)
			var/service_type = service_pool[service_id]
			if(service_type)
				services += new service_type
			else
				services += new /datum/cyberpunk_npc_service/city(service_id)
		if(length(cyberpunk_vendor_categories))
			products = cyberpunk_city_shop_items(cyberpunk_vendor_categories)
	var/title = cyberpunk_vendor_profile
	var/faction_id = "independent"
	if(cyberpunk_corporation_id && (istype(src, /mob/living/carbon/human/cyberpunk_npc/corporate_specialist) || istype(src, /mob/living/carbon/human/cyberpunk_npc/corporate_guard)))
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.cyberpunk_corporations[cyberpunk_corporation_id]
		if(company?.reorganized)
			faction_id = company.id
			if(istype(src, /mob/living/carbon/human/cyberpunk_npc/corporate_guard))
				title = "Охрана"
			else if(cyberpunk_staff_slot?.role == "acting")
				title = "Дежурный представитель"
			else
				switch(company.id)
					if(CYBERPUNK_CORP_BENN)
						title = "Сетевой инженер"
					if(CYBERPUNK_CORP_RYAZNOV)
						title = "Робототехник"
					if(CYBERPUNK_CORP_STARLIGHT)
						title = "Шахтёр"
					if(CYBERPUNK_CORP_MEDICAL)
						title = "Медик"
			title = "[title] · [company.name]"
	cyberpunk_setup_npc_profile("Чем могу помочь?", title, faction_id, dialog, products, services)

/mob/living/carbon/human/cyberpunk_npc/cyberpunk_vendor_is_open()
	return TRUE

/proc/cp13_stock_batch(elapsed)
	return FLOOR(max(0, elapsed) / (90 MINUTES), 1)

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_vendor_restock(day = 0)
	var/batch = cp13_stock_batch(world.time - SScyberpunk_round.cyberpunk_round_started_at)
	var/refill_common = day > cyberpunk_vendor_last_restock_day
	var/refill_advanced = batch > last_tier_two_batch
	if(!refill_common && !refill_advanced)
		return FALSE
	cyberpunk_vendor_last_restock_day = day
	last_tier_two_batch = batch
	var/mob/living/carbon/human/cyberpunk_npc/vendor/seller = src
	if(!istype(seller) || !cyberpunk_npc_profile)
		return FALSE
	var/datum/cyberpunk_business/business = seller.cyb_get_stall_business(FALSE)
	if(cyberpunk_work_point && !istype(business, /datum/cyberpunk_business/city_stall))
		return FALSE
	for(var/datum/cyberpunk_npc_shop_item/entry as anything in cyberpunk_npc_profile.shop_items)
		if(entry.market_tier > 2 || !(entry.market_tier == 2 ? refill_advanced : refill_common) || !cp13_market_can_supply(entry.item_path))
			continue
		if(!business)
			entry.stock = entry.stock_limit
			continue
		var/item_label = entry.stock_label(business)
		var/missing = entry.stock_limit - business.get_stock_amount(item_label)
		if(missing > 0)
			business.set_stock_item_type(item_label, entry.item_path)
			business.add_stock(item_label, missing)
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/proc/cyberpunk_set_vendor_open(open)
	cyberpunk_vendor_active = !!open
	return TRUE

/proc/cyberpunk_city_shop_items(list/categories)
	var/list/items = list(
		new /datum/cyberpunk_npc_shop_item("food_bread", "Хлеб", "Буханка простого хлеба.", /obj/item/food/bread/plain, "food", 35, 10, 8),
		new /datum/cyberpunk_npc_shop_item("water", "Газированная вода", "Банка содовой.", /obj/item/reagent_containers/cup/soda_cans/sodawater, "water", 20, 5, 12),
		new /datum/cyberpunk_npc_shop_item("cigarettes", "Сигареты", "Пачка сигарет.", /obj/item/storage/fancy/cigarettes, "cigarettes", 45, 8, 6),
		new /datum/cyberpunk_npc_shop_item("toy_ball", "Баскетбольный мяч", "Мяч для уличной игры.", /obj/item/toy/basketball, "toys", 70, 15, 2),
		new /datum/cyberpunk_npc_shop_item("plush", "Мягкая игрушка", "Плюшевая игрушка.", /obj/item/toy/plush, "toys", 80, 15, 3),
		new /datum/cyberpunk_npc_shop_item("grey_clothes", "Серый комбинезон", "Занимает слоты груди и штанов.", /obj/item/clothing/under/color/grey, "clothing", 90, 20, 5),
		new /datum/cyberpunk_npc_shop_item("separate_shirt", "Матроска", "Рубашка без брюк.", /obj/item/clothing/under/cyberpunk_shirt, "clothing", 45, 20, 5),
		new /datum/cyberpunk_npc_shop_item("separate_jeans", "Джинсы", "Брюки с карманами и креплением для пояса.", /obj/item/clothing/under/pants/jeans, "clothing", 45, 20, 5),
		new /datum/cyberpunk_npc_shop_item("formal_shirt", "Белая рубашка", "Форменная рубашка, которую можно перекрасить.", /obj/item/clothing/under/cyberpunk_formal/shirt, "clothing", 45, 20, 5),
		new /datum/cyberpunk_npc_shop_item("formal_pants", "Форменные брюки", "Тёмные брюки прямого кроя.", /obj/item/clothing/under/pants/cyberpunk_formal, "clothing", 45, 20, 5),
		new /datum/cyberpunk_npc_shop_item("formal_skirt", "Форменная юбка", "Тёмная юбка с карманами.", /obj/item/clothing/under/pants/cyberpunk_formal/skirt, "clothing", 45, 20, 5),
		new /datum/cyberpunk_npc_shop_item("black_sneakers", "Чёрные кроссовки", "Повседневная обувь.", /obj/item/clothing/shoes/sneakers/black, "clothing", 60, 15, 5),
		new /datum/cyberpunk_npc_shop_item("paper", "Бумага", "Чистый лист для записей.", /obj/item/paper, "misc", 5, 1, 20),
		new /datum/cyberpunk_npc_shop_item("pen", "Ручка", "Обычная шариковая ручка.", /obj/item/pen, "misc", 10, 2, 12),
		new /datum/cyberpunk_npc_shop_item("flashlight", "Фонарик", "Переносной источник света.", /obj/item/flashlight, "misc", 45, 10, 6),
		new /datum/cyberpunk_npc_shop_item("parts", "Модуль сканирования", "Деталь для сборки оборудования.", /obj/item/stock_parts/scanning_module, "parts", 120, 25, 4),
		new /datum/cyberpunk_npc_shop_item("medkit", "Аптечка", "Набор для оказания первой помощи.", /obj/item/storage/medkit/regular, "supplies", 240, 40, 2),
		new /datum/cyberpunk_npc_shop_item("toolbox", "Ящик инструментов", "Механические инструменты для ремонта.", /obj/item/storage/toolbox/mechanical, "supplies", 180, 25, 3),
		new /datum/cyberpunk_npc_shop_item("cable_coil", "Кабель", "Проводка для электросети.", /obj/item/stack/cable_coil, "supplies", 50, 8, 8),
		new /datum/cyberpunk_npc_shop_item("sandwich", "Бутерброд", "", /obj/item/food/sandwich, "food", 48, 9, 4, 1),
		new /datum/cyberpunk_npc_shop_item("burger_bun", "Булочка", "Для сборки бургера.", /obj/item/food/bun, "food", 15, 3, 8, 1),
		new /datum/cyberpunk_npc_shop_item("burger_patty", "Котлета", "Для сборки бургера.", /obj/item/food/patty/plain, "food", 30, 6, 8, 1),
		new /datum/cyberpunk_npc_shop_item("burger", "Бургер", "", /obj/item/food/burger/plain, "food", 65, 13, 4, 1),
		new /datum/cyberpunk_npc_shop_item("chips", "Чипсы", "", /obj/item/food/chips, "food", 25, 5, 4, 1),
		new /datum/cyberpunk_npc_shop_item("cola", "Кола", "", /obj/item/reagent_containers/cup/soda_cans/cola, "water", 30, 6, 4, 1),
		new /datum/cyberpunk_npc_shop_item("briefs", "Бельё", "", /obj/item/clothing/cyberpunk_underwear/underwear/city, "clothing", 25, 5, 4, 1),
		new /datum/cyberpunk_npc_shop_item("undershirt", "Майка", "", /obj/item/clothing/cyberpunk_underwear/undershirt/city, "clothing", 30, 6, 4, 1),
		new /datum/cyberpunk_npc_shop_item("tights", "Чулки", "", /obj/item/clothing/cyberpunk_underwear/tights/city, "clothing", 30, 6, 4, 1),
		new /datum/cyberpunk_npc_shop_item("cap", "Кепка", "", /obj/item/clothing/head/soft, "clothing", 85, 17, 4, 1),
		new /datum/cyberpunk_npc_shop_item("gloves", "Перчатки", "", /obj/item/clothing/gloves/color/black, "clothing", 60, 12, 4, 1),
		new /datum/cyberpunk_npc_shop_item("glasses", "Солнечные очки", "", /obj/item/clothing/glasses/sunglasses, "clothing", 130, 26, 4, 1),
		new /datum/cyberpunk_npc_shop_item("scarf", "Шарф", "", /obj/item/clothing/neck/scarf, "clothing", 65, 13, 4, 1),
		new /datum/cyberpunk_npc_shop_item("mask", "Маска", "", /obj/item/clothing/mask/bandana, "clothing", 40, 8, 4, 1),
		new /datum/cyberpunk_npc_shop_item("earpiece", "Гарнитура", "", /obj/item/radio/headset, "clothing", 120, 24, 4, 1),
		new /datum/cyberpunk_npc_shop_item("jacket", "Куртка", "", /obj/item/clothing/suit/jacket, "clothing", 180, 36, 4, 1),
		new /datum/cyberpunk_npc_shop_item("vest", "Модульный жилет", "Тканевая основа под модули.", /obj/item/clothing/suit/armor/vest/cyberpunk, "armor", 420, 84, 4, 1),
		new /datum/cyberpunk_npc_shop_item("guard_vest", "Бронежилет Street Guard", "Керамика, бронепластина, сетка и датчики.", /obj/item/clothing/suit/armor/vest/cyberpunk/street_guard, "armor", 850, 170, 2, 2),
		new /datum/cyberpunk_npc_shop_item("helmet", "Модульный шлем", "Тканевая основа под модули.", /obj/item/clothing/head/helmet/cyberpunk, "armor", 250, 50, 4, 1),
		new /datum/cyberpunk_npc_shop_item("patrol_helmet", "Шлем Patrol", "Керамика, баллистическая ткань, сетка и датчики.", /obj/item/clothing/head/helmet/cyberpunk/patrol, "armor", 450, 90, 2, 2),
		new /datum/cyberpunk_npc_shop_item("plate", "Бронепластина", "", /obj/item/cyberpunk_item_module/armor_plate, "armor", 280, 56, 4, 1),
		new /datum/cyberpunk_npc_shop_item("lining", "Защитная подкладка", "", /obj/item/cyberpunk_item_module/armor_lining, "armor", 250, 50, 4, 1),
		new /datum/cyberpunk_npc_shop_item("gel", "Амортизатор", "", /obj/item/cyberpunk_item_module/impact_gel, "armor", 240, 48, 4, 1),
		new /datum/cyberpunk_npc_shop_item("plate2", "Бронепластина Т2", "Пополнение раз в 90 минут.", /obj/item/cyberpunk_item_module/armor_plate/t2, "armor", 600, 120, 2, 2),
		new /datum/cyberpunk_npc_shop_item("sidearm", "Пистолет Sidearm", "Пополнение раз в 90 минут.", /obj/item/gun/ballistic/automatic/pistol/cyberpunk/sidearm, "weapons", 2400, 480, 2, 2),
		new /datum/cyberpunk_npc_shop_item("magazine", "Магазин 9 мм", "", /obj/item/ammo_box/magazine/m9mm, "weapons", 180, 36, 4, 1),
		new /datum/cyberpunk_npc_shop_item("frame", "Рамка пистолета", "", /obj/item/gun/ballistic/automatic/pistol/cyberpunk, "weapons", 480, 96, 4, 1),
		new /datum/cyberpunk_npc_shop_item("core", "Оружейное ядро", "", /obj/item/cyberpunk_item_module/firearm_core, "weapons", 290, 58, 4, 1),
		new /datum/cyberpunk_npc_shop_item("barrel", "Ствол пистолета", "", /obj/item/cyberpunk_item_module/pistol_barrel, "weapons", 230, 46, 4, 1),
		new /datum/cyberpunk_npc_shop_item("magwell", "Шахта магазина 9 мм", "", /obj/item/cyberpunk_item_module/pistol_magwell_9mm, "weapons", 190, 38, 4, 1),
		new /datum/cyberpunk_npc_shop_item("receiver", "Точный ресивер", "", /obj/item/cyberpunk_item_module/precision_receiver, "weapons", 270, 54, 4, 1),
		new /datum/cyberpunk_npc_shop_item("trigger", "Спусковой механизм", "", /obj/item/cyberpunk_item_module/speed_trigger, "weapons", 190, 38, 4, 1),
		new /datum/cyberpunk_npc_shop_item("barrel2", "Ствол пистолета Т2", "Пополнение раз в 90 минут.", /obj/item/cyberpunk_item_module/pistol_barrel/t2, "weapons", 480, 96, 2, 2),
		new /datum/cyberpunk_npc_shop_item("neural", "Нейроинтерфейс", "", /obj/item/organ/cyberimp/brain/neural_interface, "implants", 1500, 300, 4, 1),
		new /datum/cyberpunk_npc_shop_item("deck", "Сетевая ОС с декой", "", /obj/item/organ/cyberimp/brain/operating_system/cyberdeck, "implants", 2300, 460, 4, 1),
		new /datum/cyberpunk_npc_shop_item("deck2", "Сетевая ОС с декой Т2", "Пополнение раз в 90 минут.", /obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2, "implants", 4600, 920, 2, 2),
		new /datum/cyberpunk_npc_shop_item("exdisk", "Расширение памяти", "", /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk, "implants", 1000, 200, 4, 1),
		new /datum/cyberpunk_npc_shop_item("shield", "Дополнительный ЛЁД", "", /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice, "implants", 1200, 240, 4, 1),
		new /datum/cyberpunk_npc_shop_item("epi", "Эпинефрин · шприц", "", /obj/item/reagent_containers/syringe/epinephrine, "pharma", 120, 24, 4, 1),
		new /datum/cyberpunk_npc_shop_item("oxygen", "Сальбутамол · таблетка", "", /obj/item/reagent_containers/applicator/pill/salbutamol, "pharma", 75, 15, 4, 1),
		new /datum/cyberpunk_npc_shop_item("iron", "Железо · таблетка", "", /obj/item/reagent_containers/applicator/pill/iron, "pharma", 55, 11, 4, 1),
		new /datum/cyberpunk_npc_shop_item("blocker", "Альфа-блокатор", "", /obj/item/reagent_containers/applicator/pill/cp13_alpha_blocker, "pharma", 200, 40, 4, 1),
		new /datum/cyberpunk_npc_shop_item("shard", "Чистая щепка", "", /obj/item/cyberdemon_disk, "net", 200, 40, 4, 1),
		new /datum/cyberpunk_npc_shop_item("reset", "Щепка перезапуска ЛЬДа", "", /obj/item/cp13_ice_reset, "net", 600, 120, 4, 1),
		new /datum/cyberpunk_npc_shop_item("library", "Библиотека демонов", "Пополнение раз в 90 минут.", /obj/item/cyberdemon_disk/prebuilt, "net", 2400, 480, 2, 2),
		new /datum/cyberpunk_npc_shop_item("honk", "Демон КПК · Гудок", "Меняет звук чужого КПК на гудок.", /obj/item/disk/computer/virus/clown, "toys", 180, 30, 4),
		new /datum/cyberpunk_npc_shop_item("mute", "Демон КПК · Тишина", "Отключает оповещения мессенджера.", /obj/item/disk/computer/virus/mime, "toys", 220, 40, 4),
		new /datum/cyberpunk_npc_shop_item("pet", "Карманный демон · КПК", "", /obj/item/disk/computer/advanced/cp13_pet, "toys", 150, 30, 4, 1),
		new /datum/cyberpunk_npc_shop_item("satchel", "Малая сумка", "", /obj/item/storage/backpack/satchel, "bags", 180, 36, 4, 1),
		new /datum/cyberpunk_npc_shop_item("duffel", "Зип-сумка", "", /obj/item/storage/backpack/duffelbag, "bags", 420, 84, 4, 1),
		new /datum/cyberpunk_npc_shop_item("pack", "Рюкзак", "", /obj/item/storage/backpack, "bags", 350, 70, 4, 1),
		new /datum/cyberpunk_npc_shop_item("medical", "Медицинский пояс", "", /obj/item/storage/belt/medical, "bags", 200, 40, 4, 1),
		new /datum/cyberpunk_npc_shop_item("utility", "Пояс инструментов", "", /obj/item/storage/belt/utility, "bags", 200, 40, 4, 1),
		new /datum/cyberpunk_npc_shop_item("screwdriver", "Отвёртка", "", /obj/item/screwdriver, "tools", 55, 11, 4, 1),
		new /datum/cyberpunk_npc_shop_item("wrench", "Гаечный ключ", "", /obj/item/wrench, "tools", 65, 13, 4, 1),
		new /datum/cyberpunk_npc_shop_item("crowbar", "Лом", "", /obj/item/crowbar, "tools", 75, 15, 4, 1),
		new /datum/cyberpunk_npc_shop_item("wirecutters", "Кусачки", "", /obj/item/wirecutters, "tools", 55, 11, 4, 1),
		new /datum/cyberpunk_npc_shop_item("multitool", "Мультитул", "", /obj/item/multitool, "tools", 160, 32, 4, 1),
		new /datum/cyberpunk_npc_shop_item("welder", "Сварочный аппарат", "", /obj/item/weldingtool, "tools", 140, 28, 4, 1),
		new /datum/cyberpunk_npc_shop_item("scalpel", "Скальпель", "", /obj/item/scalpel, "medicine", 105, 21, 4, 1),
		new /datum/cyberpunk_npc_shop_item("hemostat", "Кровоостанавливающий зажим", "", /obj/item/hemostat, "medicine", 90, 18, 4, 1),
		new /datum/cyberpunk_npc_shop_item("retractor", "Ретрактор", "", /obj/item/retractor, "medicine", 85, 17, 4, 1),
		new /datum/cyberpunk_npc_shop_item("bonesetter", "Костоправ", "", /obj/item/bonesetter, "medicine", 90, 18, 4, 1),
		new /datum/cyberpunk_npc_shop_item("drapes", "Хирургическая простыня", "", /obj/item/surgical_drapes, "medicine", 60, 12, 4, 1),
		new /datum/cyberpunk_npc_shop_item("vendor_board", "Плата торгового автомата", "", /obj/item/circuitboard/machine/vendor, "parts", 320, 64, 4, 1),
		new /datum/cyberpunk_npc_shop_item("lathe_board", "Плата автолата", "", /obj/item/circuitboard/machine/autolathe, "parts", 480, 96, 4, 1),
		new /datum/cyberpunk_npc_shop_item("capacitor", "Конденсатор", "", /obj/item/stock_parts/capacitor, "parts", 120, 24, 4, 1),
		new /datum/cyberpunk_npc_shop_item("bin", "Контейнер материи", "", /obj/item/stock_parts/matter_bin, "parts", 120, 24, 4, 1),
		new /datum/cyberpunk_npc_shop_item("laser", "Микролазер", "", /obj/item/stock_parts/micro_laser, "parts", 120, 24, 4, 1),
		new /datum/cyberpunk_npc_shop_item("scan2", "Модуль сканирования Т2", "Пополнение раз в 90 минут.", /obj/item/stock_parts/scanning_module/adv, "parts", 120, 24, 2, 2),
		new /datum/cyberpunk_npc_shop_item("capacitor2", "Конденсатор Т2", "Пополнение раз в 90 минут.", /obj/item/stock_parts/capacitor/adv, "parts", 120, 24, 2, 2),
		new /datum/cyberpunk_npc_shop_item("bin2", "Контейнер материи Т2", "Пополнение раз в 90 минут.", /obj/item/stock_parts/matter_bin/adv, "parts", 120, 24, 2, 2),
		new /datum/cyberpunk_npc_shop_item("laser2", "Микролазер Т2", "Пополнение раз в 90 минут.", /obj/item/stock_parts/micro_laser/high, "parts", 120, 24, 2, 2),
		new /datum/cyberpunk_npc_shop_item("engine", "Двигатель", "", /obj/item/cyberpunk_vehicle_part/engine, "cars", 950, 190, 4, 1),
		new /datum/cyberpunk_npc_shop_item("drive", "Привод", "", /obj/item/cyberpunk_vehicle_part/drivetrain, "cars", 650, 130, 4, 1),
		new /datum/cyberpunk_npc_shop_item("hull", "Корпус", "", /obj/item/cyberpunk_vehicle_part/hull, "cars", 1200, 240, 4, 1),
		new /datum/cyberpunk_npc_shop_item("taxi", "Таксометр", "", /obj/item/cyberpunk_vehicle_part/taximeter, "cars", 350, 70, 4, 1),
	)
	var/list/filtered = list()
	for(var/datum/cyberpunk_npc_shop_item/item as anything in items)
		if(item.market_tier < 3 && (isnull(categories) || (item.category in categories)))
			filtered += item
		else
			qdel(item)
	if(isnull(categories) || ("clothing" in categories) || ("toys" in categories))
		cp13_add_catalog_goods(filtered, categories)
	return filtered

/// Donor tiers affect personal buyback only. These are normal city goods, subject to stock and market tier.
/proc/cp13_add_catalog_goods(list/filtered, list/categories)
	var/list/listed = list()
	for(var/datum/cyberpunk_npc_shop_item/product as anything in filtered)
		listed[product.item_path] = TRUE
	for(var/path in GLOB.all_loadout_datums)
		var/datum/loadout_item/choice = GLOB.all_loadout_datums[path]
		if(!choice || listed[path] || choice.is_disabled() || !choice.is_available())
			continue
		var/category
		if(ispath(path, /obj/item/clothing))
			category = "clothing"
		else if(ispath(path, /obj/item/instrument) || ispath(path, /obj/item/storage/dice))
			category = "toys"
		if(!category || (categories && !(category in categories)) || cp13_market_tier(path) > 2)
			continue
		var/price = max(50, get_cyberpunk_estimated_base_price_for_type(path))
		filtered += new /datum/cyberpunk_npc_shop_item("catalog_[path]", choice.name, "", path, category, price, round(price / 5), 2)

/mob/living/carbon/human/cyberpunk_npc/vendor
	real_name = "street vendor"
	name = "street vendor"
	cyberpunk_vendor_night_cycle = TRUE
	cyberpunk_ambient_phrase_key = "vendor"
	cyberpunk_vendor_profile = "Оружейная · защита и оружие"
	cyberpunk_vendor_categories = list("armor", "weapons")
	cyberpunk_vendor_services = list()

/mob/living/carbon/human/cyberpunk_npc/vendor/cyberpunk_vendor_is_open()
	return cyberpunk_vendor_active && SScyberpunk_city_ai.city_vendors_enabled && stat == CONSCIOUS && !IsSleeping() && !QDELETED(src) && isturf(loc) && !pulledby && !buckled && !HAS_TRAIT(src, TRAIT_RESTRAINED) && loc == cyberpunk_vendor_stall_turf && !ai_controller?.blackboard_key_exists(BB_CP_THREAT_TARGET) && !SScyberpunk_city_ai.cyberpunk_district_outage(cyberpunk_work_point)

/mob/living/carbon/human/cyberpunk_npc/vendor/cyberpunk_set_vendor_open(open)
	cyberpunk_vendor_active = !!open
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/vendor/attack_hand(mob/user, list/modifiers)
	var/mob/living/living_user = user
	if(!istype(living_user) || living_user.combat_mode || LAZYACCESS(modifiers, RIGHT_CLICK) || LAZYACCESS(modifiers, CTRL_CLICK))
		return ..()
	if(!cyberpunk_vendor_is_open())
		to_chat(user, span_notice("[src] сейчас не торгует."))
		return TRUE
	return cyberpunk_open_npc_dialog(living_user)

/mob/living/carbon/human/cyberpunk_npc/vendor/food
	real_name = "food vendor"
	name = "food vendor"
	cyberpunk_vendor_profile = "Продукты и табак"
	cyberpunk_vendor_categories = list("food", "water", "cigarettes")
	cyberpunk_vendor_services = list()

/mob/living/carbon/human/cyberpunk_npc/vendor/water
	real_name = "water vendor"
	name = "water vendor"
	cyberpunk_vendor_profile = "Напитки"
	cyberpunk_vendor_categories = list("water")

/mob/living/carbon/human/cyberpunk_npc/vendor/smokes
	real_name = "smoke vendor"
	name = "smoke vendor"
	cyberpunk_vendor_profile = "Табак"
	cyberpunk_vendor_categories = list("cigarettes")

/mob/living/carbon/human/cyberpunk_npc/vendor/gear
	real_name = "gear vendor"
	name = "gear vendor"
	cyberpunk_vendor_profile = "Снаряжение"
	cyberpunk_vendor_categories = list("armor", "weapons", "bags")
	cyberpunk_vendor_services = list()

/mob/living/carbon/human/cyberpunk_npc/vendor/misc
	real_name = "city goods vendor"
	name = "city goods vendor"
	cyberpunk_vendor_profile = "Городское бюро · выдача заказов"
	cyberpunk_vendor_categories = list("misc")
	cyberpunk_vendor_services = list("pickup", "informant", "directions")

/mob/living/carbon/human/cyberpunk_npc/vendor/toys
	real_name = "toy vendor"
	name = "toy vendor"
	cyberpunk_vendor_profile = "Нетраннер · демоны и игрушки"
	cyberpunk_vendor_categories = list("toys", "net")
	cyberpunk_vendor_services = list("commission", "data")

/mob/living/carbon/human/cyberpunk_npc/vendor/clothing
	real_name = "clothing vendor"
	name = "clothing vendor"
	cyberpunk_vendor_profile = "Ателье · одежда и бельё"
	cyberpunk_vendor_categories = list("clothing")
	cyberpunk_vendor_services = list("designer")

/mob/living/carbon/human/cyberpunk_npc/vendor/stylist
	real_name = "stylist"
	name = "stylist"
	cyberpunk_vendor_profile = "Парикмахерская"
	cyberpunk_vendor_categories = list()
	cyberpunk_vendor_services = list("hair", "stylist")

/mob/living/carbon/human/cyberpunk_npc/vendor/designer
	real_name = "designer"
	name = "designer"
	cyberpunk_vendor_profile = "Дизайнер · тату-салон"
	cyberpunk_vendor_categories = list()
	cyberpunk_vendor_services = list("tattoo", "ink", "designer")

/mob/living/carbon/human/cyberpunk_npc/vendor/implants
	real_name = "implant vendor"
	name = "implant vendor"
	cyberpunk_vendor_profile = "Клиника · импланты и лекарства"
	cyberpunk_vendor_categories = list("implants", "pharma")
	cyberpunk_vendor_services = list("install", "healing")

/mob/living/carbon/human/cyberpunk_npc/vendor/parts
	real_name = "parts vendor"
	name = "parts vendor"
	cyberpunk_vendor_profile = "Детали"
	cyberpunk_vendor_categories = list("parts", "supplies")

/mob/living/carbon/human/cyberpunk_npc/vendor/supplies
	real_name = "supply vendor"
	name = "supply vendor"
	cyberpunk_vendor_profile = "Мастерская · электроника и инструменты"
	cyberpunk_vendor_categories = list("parts", "supplies", "bags", "tools", "medicine")
	cyberpunk_vendor_services = list("repair")

/mob/living/carbon/human/cyberpunk_npc/bystander
	real_name = "bystander"
	name = "bystander"
	cyberpunk_vendor_profile = "Прохожий"
	cyberpunk_vendor_categories = list()

/mob/living/carbon/human/cyberpunk_npc/runner
	real_name = "runner"
	name = "runner"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_city/runner
	cyberpunk_vendor_profile = "Бегун"
	cyberpunk_vendor_categories = list()
	cyberpunk_ambient_phrase_key = "runner"

/mob/living/carbon/human/cyberpunk_npc/worker
	real_name = "worker"
	name = "worker"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_city/worker
	cyberpunk_vendor_profile = "Рабочий"
	cyberpunk_vendor_categories = list("parts", "water")
	cyberpunk_ambient_phrase_key = "worker"

/mob/living/carbon/human/cyberpunk_npc/corporate_specialist
	real_name = "corporate specialist"
	name = "corporate specialist"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_city/corporate/staff
	cyberpunk_vendor_profile = "Специалист корпорации"
	cyberpunk_vendor_categories = list("parts", "water")
	cyberpunk_ambient_phrase_key = "worker"

/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/benn
	real_name = "Benn specialist"
	name = "Benn specialist"
	cyberpunk_corporation_id = CYBERPUNK_CORP_BENN

/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/field_medical
	real_name = "Медик Кримсон Тим"
	name = "Медик Кримсон Тим"
	cyberpunk_corporation_id = CYBERPUNK_CORP_MEDICAL
	cyberpunk_vendor_profile = "Медик Кримсон Тим"

/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/ryaznov
	real_name = "Ryaznov specialist"
	name = "Ryaznov specialist"
	cyberpunk_corporation_id = CYBERPUNK_CORP_RYAZNOV

/mob/living/carbon/human/cyberpunk_npc/corporate_specialist/starlight
	real_name = "Starlight specialist"
	name = "Starlight specialist"
	cyberpunk_corporation_id = CYBERPUNK_CORP_STARLIGHT

/mob/living/carbon/human/cyberpunk_npc/security
	real_name = "security contractor"
	name = "security contractor"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_city/security
	cyberpunk_vendor_profile = "Охрана"
	cyberpunk_vendor_categories = list("equipment")
	cyberpunk_ambient_phrase_key = "security"

/mob/living/carbon/human/cyberpunk_npc/corporate_guard
	real_name = "корпоративный охранник"
	name = "корпоративный охранник"
	ai_controller = /datum/ai_controller/basic_controller/simple/cyberpunk_city/security
	cyberpunk_ambient_phrase_key = "security"

/obj/effect/landmark/cyberpunk_npc_trader
	parent_type = /obj/effect/landmark/cyberpunk_city_point
	purpose = "counter"
	name = "cyberpunk npc trader"
	icon_state = "generic_event"
	color = "#00d9ff"
	var/trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor

/obj/effect/landmark/cyberpunk_npc_trader/Initialize(mapload)
	. = ..()
	if(!mapload)
		return
	var/turf/spawn_turf = get_turf(src)
	if(!cyberpunk_turf_is_clear_for_city_spawn(spawn_turf))
		stack_trace("Cyberpunk NPC trader landmark [src.type] has no valid ground turf at [AREACOORD(src)].")
		return INITIALIZE_HINT_QDEL
	var/mob/living/carbon/human/cyberpunk_npc/trader = new trader_type(spawn_turf)
	trader.setDir(dir)
	trader.cyberpunk_vendor_stall_turf = spawn_turf
	trader.cyberpunk_work_point = src
	trader.cyberpunk_register_city_schedule()
	trader.cyberpunk_set_vendor_open(FALSE)

/obj/effect/landmark/cyberpunk_npc_trader/food
	name = "cyberpunk food trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/food

/obj/effect/landmark/cyberpunk_npc_trader/stylist
	name = "cyberpunk stylist trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/stylist

/obj/effect/landmark/cyberpunk_npc_trader/designer
	name = "cyberpunk designer trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/designer

/obj/effect/landmark/cyberpunk_npc_trader/misc
	name = "cyberpunk misc trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/misc

/obj/effect/landmark/cyberpunk_npc_trader/toys
	name = "cyberpunk toy trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/toys

/obj/effect/landmark/cyberpunk_npc_trader/clothing
	name = "cyberpunk clothing trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/clothing

/obj/effect/landmark/cyberpunk_npc_trader/supplies
	name = "cyberpunk supply trader"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/supplies

/obj/effect/landmark/cyberpunk_npc_trader_home
	parent_type = /obj/effect/landmark/cyberpunk_city_point
	purpose = "home"
	name = "cyberpunk trader home"
	icon_state = "generic_event"
	color = "#8f8fff"
	invisibility = INVISIBILITY_ABSTRACT

/datum/cyberpunk_npc_profile
	var/mob/living/owner
	var/greeting = "Чем могу помочь?"
	var/title = "contact"
	var/faction = "independent"
	var/list/dialog_options = list()
	var/list/shop_items = list()
	var/buys_items = TRUE
	/// Actual consigned items are local to this round and never auto-restocked.
	var/obj/effect/cp13_resale_shelf/shelf
	var/list/resale = list()
	var/next_lot = 0
	var/list/services = list()
	var/selected_dialog
	var/last_message

/datum/cyberpunk_npc_profile/New(mob/living/new_owner, new_greeting, new_title, new_faction)
	owner = new_owner
	if(!isnull(new_greeting))
		greeting = new_greeting
	if(!isnull(new_title))
		title = new_title
	if(!isnull(new_faction))
		faction = new_faction

/datum/cyberpunk_npc_profile/Destroy()
	owner = null
	QDEL_LIST(dialog_options)
	QDEL_LIST(shop_items)
	QDEL_NULL(shelf)
	resale = null
	QDEL_LIST(services)
	return ..()

/datum/cyberpunk_npc_profile/proc/open_dialog(mob/living/user)
	var/datum/cyberpunk_npc_dialog_ui/ui_datum = new(src)
	ui_datum.ui_interact(user)

/datum/cyberpunk_npc_profile/proc/open_trade(mob/living/user)
	var/datum/cyberpunk_npc_trade_ui/ui_datum = new(src)
	ui_datum.ui_interact(user)

/datum/cyberpunk_npc_profile/proc/base_ui_data(mob/living/user)
	var/datum/bank_account/account = user?.get_bank_account()
	return list(
		"npcName" = owner?.name || "unknown",
		"title" = title,
		"faction" = faction,
		"greeting" = greeting,
		"lastMessage" = last_message,
		"balance" = account?.account_balance || 0,
	)

/datum/cyberpunk_npc_profile/proc/dialog_ui_data(mob/living/user)
	var/list/data = base_ui_data(user)
	var/list/options = list()
	for(var/datum/cyberpunk_npc_dialog_option/option as anything in dialog_options)
		options += list(option.to_ui_data())
	var/list/service_data = list()
	for(var/datum/cyberpunk_npc_service/service as anything in services)
		service_data += list(service.to_ui_data(user, owner))
	data["dialogOptions"] = options
	data["services"] = service_data
	data["canTrade"] = length(shop_items) > 0
	var/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/fixer = owner
	if(istype(fixer))
		data["fixer"] = fixer.personal_offer(user)
	else
		var/datum/cyberpunk_contract/fixer/job = user.mind?.courier_job
		if(job && job.status == CYBERPUNK_CONTRACT_ACCEPTED && job.is_contractor(user) && istype(owner, job.recipient_type))
			data["delivery"] = job.id
	var/datum/cyberpunk_npc_dialog_option/selected = get_dialog_option(selected_dialog)
	data["selectedText"] = selected?.text || greeting
	return data

/datum/cyberpunk_npc_profile/proc/trade_ui_data(mob/living/user)
	var/list/data = base_ui_data(user)
	var/list/items = list()
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = owner
	var/datum/cyberpunk_business/business = istype(vendor) ? vendor.cyb_get_stall_business() : null
	for(var/datum/cyberpunk_npc_shop_item/item as anything in shop_items)
		var/list/entry = item.to_ui_data()
		if(business)
			var/obj/item/product = item.item_path
			entry["stock"] = business.get_sellable_stock_amount(item.stock_label(business), product)
		if(!cp13_market_can_supply(item.item_path) && (!business || !entry["stock"]))
			continue
		items += list(entry)
	for(var/key in resale)
		var/list/lot = resale[key]
		var/obj/item/product = lot["item"]
		if(!QDELETED(product) && product.loc == shelf)
			items += list(list("id" = key, "name" = product.name, "category" = "resale", "description" = "Единственный экземпляр · от игрока", "tier" = lot["tier"], "stock" = 1, "buyPrice" = lot["price"], "sellPrice" = 0))
	data["items"] = items
	data["sellable"] = get_sellable_items(user)
	return data

/datum/cyberpunk_npc_profile/proc/get_dialog_option(option_id)
	for(var/datum/cyberpunk_npc_dialog_option/option as anything in dialog_options)
		if(option.id == option_id)
			return option

/datum/cyberpunk_npc_profile/proc/get_shop_item(item_id)
	for(var/datum/cyberpunk_npc_shop_item/item as anything in shop_items)
		if(item.id == item_id)
			return item

/datum/cyberpunk_npc_profile/proc/get_service(service_id)
	for(var/datum/cyberpunk_npc_service/service as anything in services)
		if(service.id == service_id)
			return service

/datum/cyberpunk_npc_profile/proc/get_sellable_items(mob/living/user)
	var/list/sellable = list()
	if(!istype(user))
		return sellable
	for(var/obj/item/held as anything in user.held_items)
		if(!held)
			continue
		var/price = get_sell_price(held)
		if(price <= 0)
			continue
		sellable += list(list(
			"ref" = REF(held),
			"name" = held.name,
			"price" = price,
		))
	return sellable

/obj/effect/cp13_resale_shelf
	invisibility = INVISIBILITY_ABSTRACT

/obj/effect/cp13_resale_shelf/Destroy()
	for(var/obj/item/product in contents)
		qdel(product)
	return ..()

/proc/cp13_resale_price(cost, tier)
	return cost * (tier == 3 ? 3 : 5)

/proc/cp13_resale_tier(obj/item/product)
	var/tier = max(cp13_market_tier(product.type), product.get_cyberpunk_item_tier(), product.cyberpunk_item_tier)
	for(var/datum/cyberpunk_item_module/upgrade as anything in product.cyberpunk_modules)
		tier = max(tier, upgrade.module_tier)
	return clamp(tier, 1, 4)

/proc/cp13_market_tier(item_type)
	var/obj/item/product = item_type
	var/tier = max(get_cyberpunk_item_tier_for_type(item_type), initial(product.cyberpunk_item_tier))
	if(ispath(item_type, /obj/item/stock_parts))
		var/obj/item/stock_parts/part = item_type
		tier = max(tier, initial(part.rating))
	else if(ispath(item_type, /obj/item/organ/cyberimp))
		var/obj/item/organ/cyberimp/implant = item_type
		tier = max(tier, initial(implant.implant_tier))
	else if(ispath(item_type, /obj/item/cyberpunk_item_module))
		var/obj/item/cyberpunk_item_module/component = item_type
		tier = max(tier, initial(component.module_tier))
	else if(ispath(item_type, /obj/item/cyberpunk_vehicle_part))
		var/obj/item/cyberpunk_vehicle_part/spare = item_type
		tier = max(tier, initial(spare.part_tier))
	if(cyberpunk_reorganized_corporations())
		var/datum/cp13_research_tree/tree = cp13_research_tree()
		var/key = tree.key_for_type(item_type)
		if(key)
			tier = max(tier, tree.tiers[key])
	return clamp(tier, 1, 4)

/// Only for newly generated goods. The buyer's research never gates a physical warehouse lot.
/proc/cp13_market_can_supply(product_type)
	if(!ispath(product_type) || cp13_slime_farm_only(product_type))
		return FALSE
	if(ispath(product_type, /obj/item) && cp13_market_tier(product_type) >= 3)
		return FALSE
	if(!cyberpunk_reorganized_corporations())
		return TRUE
	var/datum/cp13_research_tree/tree = cp13_research_tree()
	if(tree.conditional_types[product_type])
		return FALSE
	for(var/part in tree.preset_parts[product_type])
		if(!cp13_market_can_supply(part))
			return FALSE
	// A dealer orders a complete chassis, including all three removable components.
	if(ispath(product_type, /obj/vehicle/sealed/car/cyberpunk))
		var/obj/vehicle/sealed/car/cyberpunk/model = product_type
		if(!cp13_market_can_supply(initial(model.hull_part_type)) || !cp13_market_can_supply(initial(model.drivetrain_part_type)) || !cp13_market_can_supply(initial(model.engine_part_type)))
			return FALSE
	var/key = tree.key_for_type(product_type)
	if(!key || tree.repair_stock[product_type])
		return TRUE
	if(tree.tiers[key] >= 3)
		return FALSE
	var/list/providers = tree.profiles[key]
	if(!length(providers))
		return TRUE
	for(var/provider_id in providers)
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations?.get_cyberpunk_corporation(provider_id)
		if(company?.has_technology(key))
			return TRUE
	return FALSE

/// Installed components are datums outside atom.contents. Index the matching loose parts without spawning them.
/proc/cp13_module_product_type(module_datum_type, module_tier)
	var/static/list/components
	if(!components)
		components = list()
		for(var/obj/item/cyberpunk_item_module/component as anything in subtypesof(/obj/item/cyberpunk_item_module))
			components["[initial(component.module_datum_type)]#[initial(component.module_tier)]"] = component
	var/result = components["[module_datum_type]#[module_tier]"]
	if(result || !ispath(module_datum_type, /datum/cyberpunk_item_module))
		return result
	// Presets refer to /datum/.../armor_plate/t2, loose parts use /datum/.../armor_plate plus tier 2.
	var/datum/cyberpunk_item_module/component = module_datum_type
	return components["[initial(component.parent_type)]#[module_tier]"]

/// Generate off-map and validate the instance before moving it into play or charging for it.
/proc/cp13_prepare_market_item(product_type)
	RETURN_TYPE(/obj/item)
	if(!ispath(product_type, /obj/item) || !cp13_market_can_supply(product_type))
		return null
	var/obj/item/product = new product_type(null)
	if(QDELETED(product) || !cp13_market_package_allowed(product))
		qdel(product)
		return null
	return product

/// Check generated contents too. Cargo bundles can build nested goods in PopulateContents().
/proc/cp13_market_package_allowed(atom/delivery, counter = FALSE)
	for(var/atom/movable/thing as anything in delivery.get_all_contents())
		if(counter && (ismachinery(thing) || isstructure(thing) || istype(thing, /obj/vehicle)))
			return FALSE
		if(!cp13_market_can_supply(thing.type))
			return FALSE
		// Modules and stock parts can be stored on the machine as datums, outside contents.
		if(ismachinery(thing) && cyberpunk_reorganized_corporations())
			var/obj/machinery/machine = thing
			for(var/datum/cyberpunk_machine_module/upgrade as anything in machine.cyberpunk_machine_modules)
				if(!cp13_market_can_supply(upgrade.module_item_type))
					return FALSE
			for(var/datum/stock_part/part in machine.component_parts)
				if(!cp13_market_can_supply(part.physical_object_type))
					return FALSE
		if(cyberpunk_reorganized_corporations() && (istype(thing, /obj/vehicle/sealed/car/cyberpunk) || istype(thing, /obj/vehicle/ridden/cyberpunk)))
			var/list/parts
			if(istype(thing, /obj/vehicle/ridden/cyberpunk))
				var/obj/vehicle/ridden/cyberpunk/ridden = thing
				parts = ridden.vehicle_parts
			else
				var/obj/vehicle/sealed/car/cyberpunk/car = thing
				parts = car.vehicle_parts
			for(var/datum/cyberpunk_vehicle_part/spare as anything in parts)
				if(spare.tier >= 3 || (spare.source_item_type && !cp13_market_can_supply(spare.source_item_type)))
					return FALSE
		if(!isitem(thing))
			continue
		var/obj/item/product = thing
		if(cp13_resale_tier(product) >= 3)
			return FALSE
		if(cyberpunk_reorganized_corporations())
			for(var/datum/cyberpunk_item_module/component as anything in product.cyberpunk_modules)
				var/part = cp13_module_product_type(component.type, component.module_tier)
				if(!cp13_market_can_supply(part))
					return FALSE
	return TRUE

/datum/cyberpunk_npc_profile/proc/get_sell_price(obj/item/sold_item)
	if(!buys_items)
		return 0
	var/broker = istype(owner, /mob/living/carbon/human/cyberpunk_npc/vendor/fixer)
	if((!broker && !length(shop_items)) || QDELETED(sold_item) || sold_item.cp13_issued || sold_item.cp13_asset_id || (broker && HAS_TRAIT(sold_item, TRAIT_CONTRABAND)) || sold_item.cyberpunk_contract_id || (sold_item.item_flags & ABSTRACT) || (sold_item.flags_1 & (HOLOGRAM_1 | ADMIN_SPAWNED_1)) || (sold_item.atom_storage && length(sold_item.contents)))
		return 0
	if(cp13_resale_tier(sold_item) >= 3)
		var/mob/living/carbon/human/cyberpunk_npc/vendor/seller = owner
		if(istype(seller) && seller.cyberpunk_work_point)
			return max(1, round(sold_item.get_cyberpunk_price() / 4))
		return 0
	if(broker)
		var/static/list/quotes
		if(!quotes)
			quotes = list()
			for(var/datum/cyberpunk_npc_shop_item/stock as anything in cyberpunk_city_shop_items(null))
				if(stock.sell_price > 0)
					quotes[stock.item_path] = FLOOR(stock.sell_price * 0.6, 1)
				qdel(stock)
		return quotes[sold_item.type] || 0
	for(var/datum/cyberpunk_npc_shop_item/item as anything in shop_items)
		if(sold_item.type == item.item_path && item.sell_price > 0)
			return item.sell_price
	return 0

/datum/cyberpunk_npc_profile/proc/buy_item(mob/living/user, item_id)
	if(owner && !owner.cyberpunk_vendor_is_open())
		last_message = "Прилавок закрыт."
		return FALSE
	if(!istext(item_id) || !owner?.cyberpunk_can_talk_to_npc(user))
		return FALSE
	if(resale[item_id])
		return buy_resale(user, item_id)
	var/datum/cyberpunk_npc_shop_item/item = get_shop_item(item_id)
	if(!item)
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = owner
	if(!istype(vendor) || !vendor.cyberpunk_work_point)
		last_message = item.buy(user, owner)
		return TRUE
	var/datum/cyberpunk_business/business = vendor.cyb_get_stall_business()
	var/obj/item/bought = item.buy_from_business(business, user.get_bank_account(), get_turf(user))
	if(!bought)
		last_message = "Нет товара или покупку не удалось оплатить."
		return FALSE
	user.put_in_hands(bought)
	last_message = "Куплено: [bought.name] за [item.buy_price] кр."
	return TRUE

/datum/cyberpunk_npc_profile/proc/sell_item(mob/living/user, item_ref)
	if(owner && !owner.cyberpunk_vendor_is_open())
		last_message = "Прилавок закрыт."
		return FALSE
	if(!owner?.cyberpunk_can_talk_to_npc(user))
		return FALSE
	var/obj/item/sold_item = locate(item_ref)
	if(!sold_item || !(sold_item in user.held_items))
		last_message = "Возьмите товар в руку."
		return FALSE
	var/price = get_sell_price(sold_item)
	if(price <= 0)
		last_message = "Здесь такое не покупают."
		return FALSE
	var/datum/bank_account/account = user.get_bank_account()
	if(!account)
		last_message = "Не удалось найти ваш счёт."
		return FALSE
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = owner
	if(istype(vendor) && vendor.cyberpunk_work_point)
		if(sold_item.item_flags & ABSTRACT)
			return FALSE
		var/datum/cyberpunk_business/business = vendor.cyb_get_stall_business()
		var/datum/bank_account/cash_register = business?.get_account()
		var/turf/location = get_turf(vendor)
		if(!cash_register || cash_register == account || !cash_register.has_money(price) || !SSeconomy.is_cyberpunk_bank_online())
			last_message = "В кассе недостаточно денег."
			return FALSE
		var/tier = cp13_resale_tier(sold_item)
		if(tier >= 3)
			if(!shelf)
				shelf = new(null)
			if(!user.transferItemToLoc(sold_item, shelf))
				return FALSE
			if(QDELETED(sold_item) || sold_item.loc != shelf || !account.transfer_money(cash_register, price, "Скупка Т[tier]"))
				if(!QDELETED(sold_item))
					user.put_in_hands(sold_item)
				return FALSE
			next_lot++
			resale["lot_[next_lot]"] = list("item" = sold_item, "tier" = tier, "price" = cp13_resale_price(price, tier))
			account.city_earner?.earn(price)
			business.add_history("Скупка Т[tier] за [price] кр.")
			last_message = "Получено [price] кр."
			return TRUE
		var/item_name = reject_bad_text(sold_item.name, max_length = 64, ascii_only = FALSE)
		if(!item_name || !user.transferItemToLoc(sold_item, location))
			return FALSE
		var/list/entry = cyberpunk_persistent_capture_movable(sold_item, location, location, null)
		if(!entry || !account.transfer_money(cash_register, price, "Скупка: [item_name]"))
			user.put_in_hands(sold_item)
			return FALSE
		var/datum/cyberpunk_npc_shop_item/matching
		for(var/datum/cyberpunk_npc_shop_item/product as anything in shop_items)
			if(sold_item.type == product.item_path)
				matching = product
				break
		if(matching)
			business.receive_stock(matching.stock_label(business), list("amount" = entry["stack_amount"] || 1, "items" = list(entry)))
		qdel(sold_item)
		business.add_history("Скупка: [item_name] за [price] кр.")
	else
		if(cp13_resale_tier(sold_item) >= 3 || !account.adjust_money(price, "NPC trade: [sold_item.name]"))
			return FALSE
		qdel(sold_item)
	account.city_earner?.earn(price)
	last_message = "Получено [price] кр."
	return TRUE

/datum/cyberpunk_npc_profile/proc/use_service(mob/living/user, service_id, list/params)
	if(owner && !owner.cyberpunk_vendor_is_open())
		last_message = "Прилавок закрыт."
		return FALSE
	var/datum/cyberpunk_npc_service/service = get_service(service_id)
	if(!service)
		return FALSE
	var/datum/cyberpunk_npc_service/city/city_service = service
	var/result = istype(city_service) ? city_service.request(user, owner, params) : service.perform(user, owner)
	if(result)
		to_chat(user, span_notice(result))
	return TRUE

/datum/cyberpunk_npc_dialog_option
	var/id
	var/label
	var/text

/datum/cyberpunk_npc_dialog_option/New(new_id, new_label, new_text)
	id = new_id
	label = new_label
	text = new_text

/datum/cyberpunk_npc_dialog_option/proc/to_ui_data()
	return list(
		"id" = id,
		"label" = label,
		"text" = text,
	)

/datum/cyberpunk_npc_shop_item
	var/id
	var/name
	var/description
	var/item_path
	var/category = "misc"
	var/buy_price = 100
	var/sell_price = 10
	var/stock = -1
	var/stock_limit
	var/market_tier

/datum/cyberpunk_npc_shop_item/proc/stock_label(datum/cyberpunk_business/business)
	// City shelves may contain two generations with the same base item name.
	if(istype(business, /datum/cyberpunk_business/city_stall) && market_tier == 2)
		return name
	var/obj/item/product = item_path
	return initial(product.name)

/datum/cyberpunk_npc_shop_item/New(new_id, new_name, new_description, new_item_path, new_category, new_buy_price, new_sell_price, new_stock = -1, tier = 1)
	id = new_id
	name = new_name
	description = new_description
	item_path = new_item_path
	category = new_category
	buy_price = new_buy_price
	sell_price = new_sell_price
	market_tier = max(tier, cp13_market_tier(item_path))
	if(category == "parts" && market_tier == 2)
		buy_price = round(buy_price * 1.75)
	stock = market_tier == 2 ? min(2, new_stock) : new_stock
	stock_limit = stock

/datum/cyberpunk_npc_shop_item/proc/to_ui_data()
	return list(
		"id" = id,
		"name" = name,
		"description" = description,
		"category" = category,
		"buyPrice" = buy_price,
		"sellPrice" = sell_price,
		"stock" = stock,
		"tier" = market_tier,
	)

/datum/cyberpunk_npc_shop_item/proc/buy(mob/living/user, mob/living/vendor)
	if(stock == 0)
		return "Товар закончился."
	var/datum/bank_account/account = user.get_bank_account()
	if(!account)
		return "Не удалось найти ваш счёт."
	if(!account.has_money(buy_price))
		return "Недостаточно средств."
	var/obj/item/bought = cp13_prepare_market_item(item_path)
	if(!bought)
		return "Комплект недоступен для поставки."
	if(!account.adjust_money(-buy_price, "NPC trade: [name]"))
		qdel(bought)
		return "Недостаточно средств."
	if(!user.put_in_hands(bought))
		bought.forceMove(get_turf(user))
	if(stock > 0)
		stock--
	return "Куплено [bought.name] за [buy_price] кр."

/datum/cyberpunk_npc_shop_item/proc/buy_from_business(datum/cyberpunk_business/business, datum/bank_account/account, turf/destination)
	var/datum/bank_account/cash_register = business?.get_account()
	if(!cash_register || !account || cash_register == account || !destination || !account.has_money(buy_price) || !SSeconomy.is_cyberpunk_bank_online())
		return null
	var/item_label = stock_label(business)
	if(!business.get_sellable_stock_amount(item_label, item_path))
		return null
	var/list/packet = business.take_stock(item_label, 1, item_path)
	if(!packet)
		return null
	var/list/lots = packet["items"]
	var/obj/item/bought
	if(length(lots))
		bought = cyberpunk_persistent_restore_movable(lots[1], destination, null, destination, null)
	else
		bought = cp13_prepare_market_item(item_path)
	if(QDELETED(bought) || !cash_register.transfer_money(account, buy_price, "Прилавок: [name]"))
		qdel(bought)
		business.receive_stock(item_label, packet)
		return null
	if(!length(lots))
		bought.forceMove(destination)
	business.add_history("Прилавок: [name] за [buy_price] кр.")
	return bought

/datum/cyberpunk_npc_service
	var/id = "service"
	var/name = "Service"
	var/description = "A city service."
	var/base_price = 0

/datum/cyberpunk_npc_service/proc/to_ui_data(mob/living/user, mob/living/vendor)
	var/price = get_price(user, vendor)
	var/datum/bank_account/account = user.get_bank_account()
	return list(
		"id" = id,
		"name" = name,
		"description" = description,
		"price" = price,
		"available" = price > 0 && account?.has_money(minimum_payment(user, price)),
	)

/// Treatment and repairs allow partial payment. Salon visits have a fixed price.
/datum/cyberpunk_npc_service/proc/minimum_payment(mob/living/user, price)
	return price

/datum/cyberpunk_npc_service/proc/get_price(mob/living/user, mob/living/vendor)
	return base_price

/datum/cyberpunk_npc_service/proc/perform(mob/living/user, mob/living/vendor)
	var/datum/bank_account/account = user.get_bank_account()
	var/price = get_price(user, vendor)
	if(price > 0 && (!account || !account.adjust_money(-price, "NPC service: [name]")))
		return "Недостаточно средств."
	return "Service queued."

/datum/cyberpunk_npc_service/healing
	id = "healing"
	name = "Лечение"
	description = "За ед. · удушье 3, травма 5, ожог 6, токсины 8, органы 10–30 кр. При нехватке средств лечение частичное."

/datum/cyberpunk_npc_service/healing/proc/quote(mob/living/user)
	var/list/fees = list()
	for(var/kind in list(OXY, BRUTE, BURN, TOX))
		if(user.get_current_damage_of_type(kind) <= 0)
			continue
		switch(kind)
			if(OXY)
				fees[kind] = 3
			if(BRUTE)
				fees[kind] = 5
			if(BURN)
				fees[kind] = 6
			if(TOX)
				fees[kind] = 8
	var/mob/living/carbon/patient = user
	if(!istype(patient))
		return fees
	for(var/obj/item/organ/part as anything in patient.organs)
		if(!(part.organ_flags & ORGAN_ORGANIC) || (part.organ_flags & ORGAN_EXTERNAL) || part.damage <= 0)
			continue
		fees[part] = organ_rate(part)
	return fees

/datum/cyberpunk_npc_service/healing/proc/organ_rate(obj/item/organ/part)
	// Decay is a fraction of max health per second. Price the time until failure.
	return clamp(10 + round(8 * part.decay_factor / STANDARD_ORGAN_DECAY), 10, 30)

/datum/cyberpunk_npc_service/healing/proc/amount(mob/living/user, kind)
	var/obj/item/organ/part = kind
	return CEILING(istype(part) ? part.damage : user.get_current_damage_of_type(kind), 1)

/datum/cyberpunk_npc_service/healing/get_price(mob/living/user, mob/living/vendor)
	var/list/fees = quote(user)
	var/total = 0
	for(var/kind in fees)
		total += fees[kind] * amount(user, kind)
	return total

/datum/cyberpunk_npc_service/healing/to_ui_data(mob/living/user, mob/living/vendor)
	var/list/data = ..()
	var/list/fees = quote(user)
	var/list/bill = list()
	for(var/obj/item/organ/part in fees)
		bill += "[part.name] · [amount(user, part)] × [fees[part]] кр."
	if(length(bill))
		data["description"] = "[description] [jointext(bill, ", ")]"
	return data

/datum/cyberpunk_npc_service/healing/minimum_payment(mob/living/user, price)
	var/list/fees = quote(user)
	for(var/kind in fees)
		price = min(price, fees[kind])
	return price

/datum/cyberpunk_npc_service/healing/perform(mob/living/user, mob/living/vendor)
	var/datum/bank_account/account = user.get_bank_account()
	if(!account)
		return "Не удалось найти ваш счёт."
	var/list/fees = quote(user)
	var/spent = 0
	for(var/kind in fees)
		var/before_damage = amount(user, kind)
		var/units = min(before_damage, FLOOR(account.account_balance / fees[kind], 1))
		if(units <= 0 || !account.adjust_money(-units * fees[kind], "Лечение"))
			continue
		var/obj/item/organ/part = kind
		if(istype(part))
			part.apply_organ_damage(-units)
		else
			user.heal_damage_type(units, kind)
		var/refund = min(units, max(0, units - (before_damage - amount(user, kind))))
		if(refund)
			account.adjust_money(refund * fees[kind], "Возврат за лечение")
		spent += (units - refund) * fees[kind]
	user.updatehealth()
	return spent ? "Лечение обошлось в [spent] кр." : "Лечение не требуется или не хватает средств."

/datum/cyberpunk_npc_service/repair
	id = "repair"
	name = "Ремонт снаряжения"
	description = "Экипировка, протезы и вещи в руках и карманах. За единицу прочности — 5 кр."

/datum/cyberpunk_npc_service/repair/proc/get_repairable_items(mob/living/user)
	var/list/items = list()
	for(var/obj/item/item as anything in user.get_equipped_items(INCLUDE_HELD|INCLUDE_POCKETS|INCLUDE_PROSTHETICS))
		if(item.max_integrity > 0 && item.get_integrity() < item.max_integrity)
			items |= item
	return items

/datum/cyberpunk_npc_service/repair/get_price(mob/living/user, mob/living/vendor)
	var/total = 0
	for(var/obj/item/item as anything in get_repairable_items(user))
		total += max(0, item.max_integrity - item.get_integrity()) * 5
	return round(total)

/datum/cyberpunk_npc_service/repair/minimum_payment(mob/living/user, price)
	return 5

/datum/cyberpunk_npc_service/repair/to_ui_data(mob/living/user, mob/living/vendor)
	var/list/data = ..()
	var/list/items = list()
	for(var/obj/item/item as anything in get_repairable_items(user))
		items += list(list(
			"name" = item.name,
			"integrity" = round(item.get_integrity()),
			"maxIntegrity" = item.max_integrity,
		))
	data["items"] = items
	return data

/datum/cyberpunk_npc_service/repair/perform(mob/living/user, mob/living/vendor)
	var/datum/bank_account/account = user.get_bank_account()
	if(!account)
		return "Не удалось найти ваш счёт."
	var/credits = account.account_balance
	var/repaired = 0
	for(var/obj/item/item as anything in get_repairable_items(user))
		var/missing = max(0, item.max_integrity - item.get_integrity())
		var/can_repair = min(missing, FLOOR(credits / 5, 1))
		if(can_repair <= 0)
			continue
		if(!account.adjust_money(-(can_repair * 5), "NPC repair: [item.name]"))
			break
		item.repair_damage(can_repair)
		credits -= can_repair * 5
		repaired += can_repair
	if(!repaired)
		return "Ремонт не требуется или не хватает средств."
	return "Восстановлено [repaired] ед. прочности."

/datum/cyberpunk_npc_service/designer
	id = "designer"
	name = "Дизайнер"
	description = "Дизайн модульной одежды. Оплата за сеанс."
	base_price = 700

/datum/cyberpunk_npc_service/designer/perform(mob/living/user, mob/living/vendor)
	. = ..()
	if(. != "Service queued.")
		return .
	var/datum/cyberpunk_style_designer_ui/designer = new("clothing")
	designer.ui_interact(user)
	return "Сеанс у дизайнера оплачен."

/datum/cyberpunk_npc_service/stylist
	id = "stylist"
	name = "Стилист"
	description = "Модельная стрижка по вашему эскизу. Оплата за сеанс."
	base_price = 1000

/datum/cyberpunk_npc_service/stylist/perform(mob/living/user, mob/living/vendor)
	. = ..()
	if(. != "Service queued.")
		return .
	var/datum/cyberpunk_style_designer_ui/stylist = new("hair")
	stylist.ui_interact(user)
	return "Сеанс у стилиста оплачен."

#define CYBERPUNK_STYLE_DESIGNER_HAIR "hair"
#define CYBERPUNK_STYLE_DESIGNER_CLOTHING "clothing"
#define CYBERPUNK_STYLE_DESIGNER_WARDROBE "wardrobe"
#define CYBERPUNK_CUSTOM_HAIR_NAME "Custom Hair"
#define CYBERPUNK_CUSTOM_HAIR_ICON_STATE "custom_cyberpunk_hair"
#define CYBERPUNK_ACTIVE_HAIR_DESIGN_ID "active_custom_hair"
#define CYBERPUNK_STYLE_DESIGNER_MAX_PAYLOAD 65535
#define CYBERPUNK_CUSTOM_HAIR_RAW_SAVE_KEY "cyberpunk_custom_hair_designs_raw"

/mob/living/proc/cyberpunk_prefs()
	RETURN_TYPE(/datum/preferences)
	return client?.prefs

/datum/preferences/proc/cyberpunk_read_custom_hair_designs()
	var/list/designs = read_preference(/datum/preference/cyberpunk_custom_hair_designs)
	if(LAZYLEN(designs))
		return designs
	var/list/save_data = get_save_data_for_savefile_identifier(PREFERENCE_CHARACTER)
	var/raw_designs = save_data?[CYBERPUNK_CUSTOM_HAIR_RAW_SAVE_KEY]
	if(istext(raw_designs))
		raw_designs = safe_json_decode(raw_designs)
	var/list/sanitized_raw_designs = cyberpunk_sanitize_visual_design_records(raw_designs)
	if(LAZYLEN(sanitized_raw_designs))
		write_preference(GLOB.preference_entries[/datum/preference/cyberpunk_custom_hair_designs], sanitized_raw_designs)
	return sanitized_raw_designs

/mob/living/proc/cyberpunk_read_visual_designs(preference_type)
	var/datum/preferences/preferences = cyberpunk_prefs()
	if(!preferences)
		return list()
	if(preference_type == /datum/preference/cyberpunk_custom_hair_designs)
		return preferences.cyberpunk_read_custom_hair_designs()
	return preferences.read_preference(preference_type) || list()

/mob/living/proc/cyberpunk_write_visual_designs(preference_type, list/designs)
	var/datum/preferences/preferences = cyberpunk_prefs()
	if(!preferences)
		return FALSE
	if(!preferences.write_preference(GLOB.preference_entries[preference_type], designs))
		return FALSE
	preferences.recently_updated_keys |= preference_type
	preferences.save_character()
	preferences.save_preferences()
	return TRUE

/mob/living/proc/cyberpunk_write_hair_design_and_selection(list/design, custom_hair_name)
	var/datum/preferences/preferences = cyberpunk_prefs()
	if(!preferences)
		return FALSE
	design = cyberpunk_sanitize_visual_design_record(design)
	if(!design || !custom_hair_name)
		return FALSE
	var/list/designs = cyberpunk_read_visual_designs(/datum/preference/cyberpunk_custom_hair_designs)
	var/list/result = list()
	for(var/list/existing as anything in designs)
		if(existing["id"] == design["id"])
			continue
		result += list(existing)
	result = list(design) + result
	if(!preferences.write_preference(GLOB.preference_entries[/datum/preference/cyberpunk_custom_hair_designs], result))
		return FALSE
	var/list/save_data = preferences.get_save_data_for_savefile_identifier(PREFERENCE_CHARACTER)
	if(save_data)
		save_data[CYBERPUNK_CUSTOM_HAIR_RAW_SAVE_KEY] = json_encode(result)
	if(!preferences.write_preference(GLOB.preference_entries[/datum/preference/choiced/hairstyle], custom_hair_name))
		return FALSE
	if(!preferences.write_preference(GLOB.preference_entries[/datum/preference/color/hair_color], COLOR_WHITE))
		return FALSE
	preferences.recently_updated_keys |= /datum/preference/cyberpunk_custom_hair_designs
	preferences.recently_updated_keys |= /datum/preference/choiced/hairstyle
	preferences.recently_updated_keys |= /datum/preference/color/hair_color
	preferences.character_preview_view?.update_body()
	preferences.save_character()
	preferences.save_preferences()
	return TRUE

/mob/living/proc/cyberpunk_store_visual_design(preference_type, list/design)
	design = cyberpunk_sanitize_visual_design_record(design)
	if(!design)
		return FALSE
	var/list/designs = cyberpunk_read_visual_designs(preference_type)
	var/list/result = list()
	for(var/list/existing as anything in designs)
		if(existing["id"] == design["id"])
			continue
		result += list(existing)
	result = list(design) + result
	return cyberpunk_write_visual_designs(preference_type, result)

/mob/living/proc/cyberpunk_remove_visual_design(preference_type, design_id)
	if(!design_id)
		return FALSE
	var/list/designs = cyberpunk_read_visual_designs(preference_type)
	var/list/result = list()
	var/removed = FALSE
	for(var/list/existing as anything in designs)
		if(existing["id"] == design_id)
			removed = TRUE
			continue
		result += list(existing)
	if(!removed)
		return FALSE
	return cyberpunk_write_visual_designs(preference_type, result)

/mob/living/proc/cyberpunk_wardrobe_limit()
	var/donator_level = client?.get_donator_level() || BASIC_DONATOR_LEVEL
	return 1 + max(0, donator_level)

/datum/sprite_accessory/hair/cyberpunk_custom
	name = CYBERPUNK_CUSTOM_HAIR_NAME
	icon_state = CYBERPUNK_CUSTOM_HAIR_ICON_STATE
	color_src = null
	natural_spawn = FALSE
	locked = FALSE
	var/icon/runtime_icon

/proc/cyberpunk_blank_custom_hair_icon()
	RETURN_TYPE(/icon)
	var/icon/result_icon = icon('icons/effects/effects.dmi', "nothing")
	for(var/direction in list(NORTH, SOUTH, EAST, WEST))
		result_icon.Insert(icon('icons/effects/effects.dmi', "nothing"), CYBERPUNK_CUSTOM_HAIR_ICON_STATE, direction, 1)
	return icon(result_icon, CYBERPUNK_CUSTOM_HAIR_ICON_STATE)

/datum/sprite_accessory/hair/cyberpunk_custom/getCachedIcon(list/hair_masks)
	var/icon/cached_icon = runtime_icon ? icon(runtime_icon) : cyberpunk_blank_custom_hair_icon()
	if(LAZYLEN(hair_masks))
		for(var/datum/hair_mask/mask as anything in hair_masks)
			var/icon/mask_icon = icon(mask.icon, mask.icon_state)
			mask_icon.Shift(SOUTH, y_offset)
			cached_icon.Blend(mask_icon, ICON_ADD)
	return cached_icon

/proc/cyberpunk_visual_design_has_pixel_payload(list/design)
	if(!islist(design))
		return FALSE
	var/list/directions = design["directions"]
	if(islist(directions))
		for(var/key in list("north", "south", "east", "west"))
			if(length("[directions[key] || ""]"))
				return TRUE
	return length("[design["item_icon"] || ""]")

/proc/cyberpunk_bake_sparse_pixel_layer(payload)
	RETURN_TYPE(/icon)
	if(!istext(payload) || !length(payload))
		return null
	var/icon/layer_icon = icon('icons/effects/effects.dmi', "nothing")
	var/drew_pixel = FALSE
	for(var/pixel_entry in splittext(payload, ";"))
		var/colon_position = findtext(pixel_entry, ":")
		if(!colon_position)
			continue
		var/pixel_index = text2num(copytext(pixel_entry, 1, colon_position))
		if(isnull(pixel_index) || pixel_index < 0 || pixel_index >= 1024)
			continue
		var/color = sanitize_hexcolor(copytext(pixel_entry, colon_position + 1), include_crunch = TRUE)
		if(!color)
			continue
		var/draw_x = (pixel_index % 32) + 1
		var/draw_y = 32 - round(pixel_index / 32)
		DrawPixel(layer_icon, color, draw_x, draw_y)
		drew_pixel = TRUE
	return drew_pixel ? layer_icon : null

/proc/cyberpunk_icon_to_sparse_pixel_payload(icon/source_icon)
	if(!source_icon)
		return ""
	var/list/pixels = list()
	var/width = min(source_icon.Width(), 32)
	var/height = min(source_icon.Height(), 32)
	for(var/y in 1 to height)
		for(var/x in 1 to width)
			var/color = source_icon.GetPixel(x, 33 - y)
			if(!color || color == "#00000000")
				continue
			var/alpha = length(color) >= 9 ? copytext(color, 8, 10) : "ff"
			if(alpha == "00")
				continue
			var/pixel_index = ((y - 1) * 32) + (x - 1)
			pixels += "[pixel_index]:[copytext(color, 1, 8)]"
	return pixels.Join(";")

/proc/cyberpunk_bake_directional_pixel_icon(list/directions, base_icon, target_icon_state = CYBERPUNK_CUSTOM_HAIR_ICON_STATE, base_icon_state = target_icon_state, replace_base = FALSE)
	RETURN_TYPE(/icon)
	if(!islist(directions) && !base_icon)
		return null
	var/icon/result_icon = icon('icons/effects/effects.dmi', "nothing")
	var/has_content = FALSE
	var/static/list/direction_map = list(
		"north" = NORTH,
		"south" = SOUTH,
		"east" = EAST,
		"west" = WEST,
	)
	for(var/key in direction_map)
		var/icon/direction_icon = icon('icons/effects/effects.dmi', "nothing")
		var/icon/layer_icon = cyberpunk_bake_sparse_pixel_layer(islist(directions) ? directions[key] : null)
		if(base_icon && !(replace_base && layer_icon))
			var/icon/base_direction_icon = icon(base_icon, base_icon_state, direction_map[key], 1)
			if(base_direction_icon)
				direction_icon.Blend(base_direction_icon, ICON_OVERLAY)
				has_content = TRUE
		if(layer_icon)
			direction_icon.Blend(layer_icon, ICON_OVERLAY)
			has_content = TRUE
		result_icon.Insert(direction_icon, target_icon_state, direction_map[key], 1)
	return has_content ? result_icon : null

/proc/cyberpunk_bake_item_pixel_icon(payload, icon/base_icon, target_state)
	RETURN_TYPE(/icon)
	var/icon/layer_icon = cyberpunk_bake_sparse_pixel_layer(payload)
	if(!base_icon && !layer_icon)
		return null
	var/icon/combined_icon = base_icon ? icon(base_icon) : layer_icon
	if(base_icon && layer_icon)
		combined_icon.Blend(layer_icon, ICON_OVERLAY)
	var/icon/result_icon = icon()
	result_icon.Insert(combined_icon, target_state, SOUTH, 1)
	return result_icon

/proc/cyberpunk_base_hair_icon(base_hair_name)
	RETURN_TYPE(/icon)
	if(!(base_hair_name in SSaccessories.hairstyles_list))
		return null
	var/datum/sprite_accessory/hair/base_hair = SSaccessories.hairstyles_list[base_hair_name]
	if(!istype(base_hair))
		return null
	var/icon/base_icon = icon('icons/effects/effects.dmi', "nothing")
	var/icon/raw_hair_icon
	if(base_hair.icon_state != SPRITE_ACCESSORY_NONE)
		raw_hair_icon = icon(base_hair.getCachedIcon(null))
	for(var/direction in list(NORTH, SOUTH, EAST, WEST))
		var/icon/base_direction_icon = icon('icons/effects/effects.dmi', "nothing")
		if(raw_hair_icon)
			base_direction_icon.Blend(icon(raw_hair_icon, "", direction, 1), ICON_OVERLAY)
		base_icon.Insert(base_direction_icon, CYBERPUNK_CUSTOM_HAIR_ICON_STATE, direction, 1)
	return base_icon

/proc/cyberpunk_resolve_hair_base(base_hair_name, list/designs)
	if(!(base_hair_name in SSaccessories.hairstyles_list) || !islist(designs))
		return base_hair_name
	for(var/list/design as anything in cyberpunk_sanitize_visual_design_records(designs))
		if(design["id"] != CYBERPUNK_ACTIVE_HAIR_DESIGN_ID)
			continue
		var/record_base = design["base"]
		if(record_base && record_base != base_hair_name)
			return cyberpunk_resolve_hair_base(record_base, designs)
	if(base_hair_name == CYBERPUNK_CUSTOM_HAIR_NAME)
		return /datum/sprite_accessory/hair/bald::name
	return base_hair_name

/proc/cyberpunk_ensure_custom_hair_accessory()
	RETURN_TYPE(/datum/sprite_accessory/hair/cyberpunk_custom)
	var/datum/sprite_accessory/hair/cyberpunk_custom/accessory = SSaccessories.hairstyles_list[CYBERPUNK_CUSTOM_HAIR_NAME]
	if(!istype(accessory))
		accessory = new
		accessory.name = CYBERPUNK_CUSTOM_HAIR_NAME
		SSaccessories.hairstyles_list[CYBERPUNK_CUSTOM_HAIR_NAME] = accessory
	accessory.locked = FALSE
	accessory.natural_spawn = FALSE
	if(!accessory.runtime_icon)
		accessory.runtime_icon = cyberpunk_blank_custom_hair_icon()
	return accessory

/proc/cyberpunk_register_custom_hair_design(list/design)
	design = cyberpunk_sanitize_visual_design_record(design)
	if(!design)
		return null
	if(design["id"] != CYBERPUNK_ACTIVE_HAIR_DESIGN_ID)
		return null
	var/icon/base_hair_icon = cyberpunk_base_hair_icon(design["base"])
	if(base_hair_icon && design["greyscale_colors"])
		var/base_hair_color = sanitize_hexcolor(design["greyscale_colors"])
		if(base_hair_color)
			base_hair_icon.Blend(base_hair_color, ICON_MULTIPLY)
	var/icon/hair_icon = cyberpunk_bake_directional_pixel_icon(design["directions"], base_hair_icon)
	if(!hair_icon)
		return null
	var/datum/sprite_accessory/hair/cyberpunk_custom/accessory = cyberpunk_ensure_custom_hair_accessory()
	accessory.runtime_icon = icon(hair_icon, CYBERPUNK_CUSTOM_HAIR_ICON_STATE)
	return CYBERPUNK_CUSTOM_HAIR_NAME

/datum/preference/choiced/hairstyle/proc/cyberpunk_add_runtime_hairstyle(hairstyle_name)
	if(!hairstyle_name)
		return
	var/list/choices = get_choices()
	if(!(hairstyle_name in choices))
		choices += hairstyle_name

/proc/cyberpunk_register_custom_hair_designs(list/designs)
	var/last_hair_name
	var/list/sanitized_designs = cyberpunk_sanitize_visual_design_records(designs)
	for(var/list/design as anything in sanitized_designs)
		design["base"] = cyberpunk_resolve_hair_base(design["base"], sanitized_designs)
		last_hair_name = cyberpunk_register_custom_hair_design(design) || last_hair_name
	return last_hair_name

/mob/living/proc/cyberpunk_apply_hair_design(list/design)
	var/mob/living/carbon/human/human = src
	if(!istype(human))
		return FALSE
	design = cyberpunk_sanitize_visual_design_record(design)
	if(!design)
		return FALSE
	var/custom_hair_name = cyberpunk_register_custom_hair_design(design)
	if(custom_hair_name)
		human.set_haircolor(COLOR_WHITE, update = FALSE)
		human.set_hairstyle(custom_hair_name, update = FALSE)
		human.update_hair()
		human.update_body()
		human.cyberpunk_write_hair_design_and_selection(design, custom_hair_name)
		return TRUE
	var/base = design["base"]
	if(base && (base in SSaccessories.hairstyles_list))
		human.set_hairstyle(base, update = FALSE)
	if(design["greyscale_colors"])
		human.set_haircolor(sanitize_hexcolor(design["greyscale_colors"]))
	human.update_hair()
	return TRUE

/mob/living/proc/cyberpunk_apply_clothing_design(list/design)
	var/obj/item/clothing/clothing = cyberpunk_find_designable_clothing(design?["target_ref"])
	if(!istype(clothing))
		return FALSE
	return clothing.cyberpunk_apply_design(design)

/mob/living/proc/cyberpunk_find_designable_clothing(item_ref)
	RETURN_TYPE(/obj/item/clothing)
	var/obj/item/clothing/fallback
	for(var/obj/item/item as anything in get_equipped_items(INCLUDE_HELD|INCLUDE_POCKETS))
		var/obj/item/clothing/clothing = item
		if(!istype(clothing))
			continue
		if(!fallback || clothing == get_active_held_item())
			fallback = clothing
		if(item_ref && REF(clothing) == item_ref)
			return clothing
	return fallback

/mob/living/proc/cyberpunk_get_designable_clothing_ui()
	var/list/items = list()
	for(var/obj/item/item as anything in get_equipped_items(INCLUDE_HELD|INCLUDE_POCKETS))
		var/obj/item/clothing/clothing = item
		if(!istype(clothing))
			continue
		var/icon/item_preview_icon = icon(clothing.icon, clothing.icon_state, frame = 1)
		var/worn_file = clothing.cyberpunk_get_design_worn_file()
		var/worn_state = clothing.worn_icon_state || clothing.icon_state
		var/list/worn_previews = list()
		var/list/worn_payloads = list()
		var/static/list/direction_map = list(
			"north" = NORTH,
			"south" = SOUTH,
			"east" = EAST,
			"west" = WEST,
		)
		for(var/key in direction_map)
			var/icon/worn_preview_icon = icon(worn_file, worn_state, direction_map[key], 1)
			worn_previews[key] = icon2base64(worn_preview_icon)
			worn_payloads[key] = cyberpunk_icon_to_sparse_pixel_payload(worn_preview_icon)
		items += list(list(
			"ref" = REF(clothing),
			"name" = clothing.name,
			"active" = clothing == get_active_held_item(),
			"modular" = clothing.cyberpunk_is_modular_clothing(),
			"greyscaleColors" = clothing.greyscale_colors || "",
			"itemPreview" = icon2base64(item_preview_icon),
			"wornPreviews" = worn_previews,
			"itemPayload" = cyberpunk_icon_to_sparse_pixel_payload(item_preview_icon),
			"wornPayloads" = worn_payloads,
		))
	return items

/mob/living/proc/cyberpunk_create_clothing_design_from_active(list/params)
	var/obj/item/clothing/clothing = cyberpunk_find_designable_clothing(params["targetRef"])
	if(!istype(clothing))
		return null
	var/list/design = clothing.cyberpunk_capture_wardrobe_design()
	design["target_ref"] = REF(clothing)
	design["id"] = params["id"] || design["id"]
	design["name"] = copytext_char(trim("[params["name"] || clothing.name]"), 1, MAX_NAME_LEN)
	design["kind"] = "clothing"
	design["greyscale_colors"] = copytext_char(trim("[params["greyscaleColors"] || clothing.greyscale_colors || ""]"), 1, 256)
	design["item_icon"] = copytext_char("[params["itemIcon"] || ""]", 1, CYBERPUNK_STYLE_DESIGNER_MAX_PAYLOAD)
	design["directions"] = cyberpunk_style_designer_directions_from_params(params)
	return cyberpunk_sanitize_visual_design_record(design)

/mob/living/proc/cyberpunk_store_active_clothing_in_wardrobe()
	var/obj/item/clothing/clothing = get_active_held_item()
	if(!istype(clothing))
		return "Hold modular clothing in your active hand."
	if(!clothing.cyberpunk_is_modular_clothing())
		return "This clothing is not modular enough for wardrobe storage."
	var/list/designs = cyberpunk_read_visual_designs(/datum/preference/cyberpunk_wardrobe_designs)
	var/limit = cyberpunk_wardrobe_limit()
	if(length(designs) >= limit)
		return "Wardrobe capacity reached ([length(designs)]/[limit]). Remove a saved item first."
	var/list/design = clothing.cyberpunk_capture_wardrobe_design()
	if(!cyberpunk_store_visual_design(/datum/preference/cyberpunk_wardrobe_designs, design))
		return "Не удалось записать дизайн."
	return "Дизайн сохранён. Одежда осталась в руке."

/mob/living/proc/cyberpunk_extract_wardrobe_design(design_id)
	var/list/design = cyberpunk_find_design_by_id(cyberpunk_read_visual_designs(/datum/preference/cyberpunk_wardrobe_designs), design_id)
	var/obj/item/clothing/clothing = get_active_held_item()
	if(!design || !istype(clothing) || "[clothing.type]" != design["type_path"])
		return "Возьмите в активную руку одежду этой модели."
	return clothing.cyberpunk_apply_design(design) ? "Дизайн применён." : "Не удалось применить дизайн."

/mob/living/proc/cyberpunk_store_loadout_item_type_in_round_wardrobe(item_type, amount = 1)
	if(!ispath(item_type, /obj/item))
		return FALSE
	var/amount_number = text2num("[amount]")
	if(isnull(amount_number) || amount_number < 1)
		amount_number = 1
	amount_number = FLOOR(amount_number, 1)
	if(isnull(cyberpunk_round_wardrobe_items))
		cyberpunk_round_wardrobe_items = list()
	var/type_text = "[item_type]"
	for(var/list/existing as anything in cyberpunk_round_wardrobe_items)
		if(existing["type_path"] != type_text)
			continue
		existing["count"] = (text2num("[existing["count"]]") || 0) + amount_number
		return TRUE
	var/obj/item/preview_item = new item_type(null)
	var/item_name = preview_item?.name || type_text
	qdel(preview_item)
	cyberpunk_round_wardrobe_items += list(list(
		"id" = "loadout_[length(cyberpunk_round_wardrobe_items) + 1]_[world.time]_[rand(1000, 9999)]",
		"name" = item_name,
		"kind" = "loadout",
		"type_path" = type_text,
		"count" = amount_number,
	))
	return TRUE

/mob/living/proc/cyberpunk_extract_round_wardrobe_item(record_id)
	if(!record_id || !length(cyberpunk_round_wardrobe_items))
		return "Loadout wardrobe record not found."
	for(var/list/record as anything in cyberpunk_round_wardrobe_items)
		if(record["id"] != record_id)
			continue
		var/item_type = text2path(record["type_path"])
		if(!ispath(item_type, /obj/item))
			return "Loadout wardrobe record has no valid item type."
		var/obj/item/extracted = new item_type(get_turf(src))
		extracted.cp13_issued = TRUE
		if(!put_in_hands(extracted))
			extracted.forceMove(get_turf(src))
		var/count = text2num("[record["count"]]")
		if(isnull(count) || count <= 1)
			cyberpunk_round_wardrobe_items -= record
		else
			record["count"] = count - 1
		return "Extracted [extracted.name]."
	return "Loadout wardrobe record not found."

/proc/cyberpunk_style_designer_directions_from_params(list/params)
	var/list/directions = list()
	for(var/key in list("north", "south", "east", "west"))
		directions[key] = copytext_char("[params[key] || ""]", 1, CYBERPUNK_STYLE_DESIGNER_MAX_PAYLOAD)
	return directions

/obj/proc/can_use_cyberpunk_wardrobe(mob/living/user)
	return isliving(user) && user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY)

/obj/proc/cyberpunk_wardrobe_menu(mob/living/user)
	if(!can_use_cyberpunk_wardrobe(user))
		return FALSE
	var/choice = tgui_input_list(user, "Выберите действие", name, list("Хранилище предметов", "Гардероб"))
	switch(choice)
		if("Хранилище предметов")
			cyberpunk_open_property_storage(user)
		if("Гардероб")
			cyberpunk_open_property_wardrobe(user)
	return TRUE

/obj/proc/cyberpunk_open_property_storage(mob/living/user)
	if(!can_use_cyberpunk_wardrobe(user))
		return FALSE
	var/obj/item/storage/cyberpunk_property_compartment/compartment = locate() in contents
	compartment ||= new(src)
	compartment.atom_storage.open_storage(user)
	return TRUE

/obj/proc/cyberpunk_open_property_wardrobe(mob/living/user, deposit = FALSE)
	if(!can_use_cyberpunk_wardrobe(user))
		return FALSE
	var/datum/cyberpunk_style_designer_ui/interface = new(CYBERPUNK_STYLE_DESIGNER_WARDROBE, src)
	if(deposit && istype(user.get_active_held_item(), /obj/item/clothing))
		interface.last_message = user.cyberpunk_store_active_clothing_in_wardrobe()
	interface.ui_interact(user)
	return TRUE

/// Separate from occupants and installed machines, and saved through normal container persistence.
/obj/item/storage/cyberpunk_property_compartment
	name = "хранилище предметов"
	storage_type = /datum/storage/duffel/cyberpunk_property
	item_flags = ABSTRACT

/datum/storage/duffel/cyberpunk_property
	// Match the grid used by a zip duffel as well as its size and weight limits.
	cyberpunk_grid_width = 4
	cyberpunk_grid_height = 8

/datum/storage/duffel/cyberpunk_property/open_storage(mob/living/to_show)
	return can_be_reached_by(to_show) && ..()

/datum/storage/duffel/cyberpunk_property/can_insert(obj/item/to_insert, mob/user, messages, force)
	return (!user || can_be_reached_by(user)) && ..()

/datum/storage/duffel/cyberpunk_property/remove_single(mob/removing, obj/item/thing, atom/remove_to_loc, silent)
	return (!removing || can_be_reached_by(removing)) && ..()

/datum/cyberpunk_style_designer_ui
	var/tattoo_open = FALSE
	var/tattoo_slot
	var/mode = CYBERPUNK_STYLE_DESIGNER_HAIR
	var/last_message
	var/datum/weakref/property_fixture

/datum/cyberpunk_style_designer_ui/New(new_mode, obj/fixture)
	mode = new_mode || CYBERPUNK_STYLE_DESIGNER_HAIR
	property_fixture = WEAKREF(fixture)

/datum/cyberpunk_style_designer_ui/ui_state(mob/user)
	return property_fixture ? GLOB.cyberpunk_property_wardrobe_state : GLOB.always_state

GLOBAL_DATUM_INIT(cyberpunk_property_wardrobe_state, /datum/ui_state/cyberpunk_property_wardrobe, new)

/datum/ui_state/cyberpunk_property_wardrobe/can_use_topic(datum/cyberpunk_style_designer_ui/designer, mob/user)
	var/obj/fixture = designer.property_fixture?.resolve()
	return fixture?.can_use_cyberpunk_wardrobe(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/cyberpunk_style_designer_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkStyleDesigner")
		if(tattoo_open)
			ui.set_autoupdate(FALSE)
		ui.open()

/datum/cyberpunk_style_designer_ui/ui_close(mob/user)
	qdel(src)

/// Build each skin stencil once, then reuse the sparse grid for the editor.
/proc/cp13_tattoo_masks(build)
	var/static/list/cached = list()
	if(!cached[build])
		var/list/zones = list()
		var/list/facings = cp13_tattoo_directions()
		for(var/zone in cp13_tattoo_zones())
			var/list/frames = list()
			for(var/side in facings)
				frames[side] = cyberpunk_icon_to_sparse_pixel_payload(cp13_tattoo_mask(zone, build, facings[side]))
			zones[zone] = frames
		cached[build] = zones
	return cached[build]

/datum/cyberpunk_style_designer_ui/proc/tattoo_data(mob/living/carbon/human/person)
	var/list/choices = list()
	var/list/designs = person.cp13_tattoo_designs?.Copy() || list()
	var/build = person.physique == FEMALE ? "f" : "m"
	var/list/facings = cp13_tattoo_directions()
	var/tint = sanitize_hexcolor(person.dna.features[FEATURE_HUMAN_TATTOO_COLOR], default = COLOR_ALMOST_BLACK)
	for(var/zone in cp13_tattoo_zones())
		var/obj/item/bodypart/limb = person.get_bodypart(zone)
		if(!limb || !IS_ORGANIC_LIMB(limb))
			continue
		for(var/index in 1 to 2)
			var/key = "human_tattoo_[zone]_[index]"
			choices[key] = person.dna.features[key] || SPRITE_ACCESSORY_NONE
			// Edit a copy of the worn preset, never the shared cached sprite.
			var/datum/sprite_accessory/accessory = SSaccessories.feature_list[key]?[choices[key]]
			if(!accessory?.icon_state || choices[key] == SPRITE_ACCESSORY_NONE)
				continue
			var/icon/sheet = cp13_tattoo_preset(accessory.icon_state, zone, build)
			var/list/frames = list()
			for(var/side in facings)
				var/icon/frame = icon(sheet, "ink", facings[side], 1)
				frame.Blend(tint, ICON_MULTIPLY)
				frames[side] = cyberpunk_icon_to_sparse_pixel_payload(frame)
			designs[key] = frames
	return list(
		"mode" = "tattoo",
		"lastMessage" = last_message,
		"masks" = cp13_tattoo_masks(build),
		"choices" = choices,
		"designs" = designs,
	)

/datum/cyberpunk_style_designer_ui/proc/save_tattoo(mob/living/carbon/human/person, list/params, erase)
	var/datum/preferences/preferences = person.cyberpunk_prefs()
	if(!preferences || tattoo_slot != preferences.default_slot || person.stat != CONSCIOUS)
		return "Профиль недоступен. Откройте редактор заново."
	var/zone = params["zone"]
	var/index = params["layer"]
	if(!istext(zone) || !(zone in cp13_tattoo_zones()) || !(index in list(1, 2)))
		return "Выберите зону и слой."
	var/obj/item/bodypart/limb = person.get_bodypart(zone)
	var/key = "human_tattoo_[zone]_[index]"
	var/datum/preference/choice = GLOB.preference_entries_by_key["feature_[key]"]
	if(!limb || !IS_ORGANIC_LIMB(limb) || !choice || !(choice.relevant_body_markings in person.dna.species.body_markings))
		return "Татуировка на этом участке недоступна."
	var/datum/preference/store = GLOB.preference_entries[/datum/preference/cyberpunk_tattoo_designs]
	var/list/existing = preferences.read_preference(store.type)
	var/list/designs = existing.Copy()
	if(erase)
		designs -= key
	else
		var/list/ink = cp13_tattoo_pixels(params["directions"], zone, person.physique == FEMALE ? "f" : "m")
		if(!length(ink))
			return "Нанесите рисунок внутри контура кожи."
		designs[key] = ink
	if(!preferences.write_preference(store, designs))
		return "Не удалось сохранить рисунок."
	if(!preferences.write_preference(choice, erase ? SPRITE_ACCESSORY_NONE : "Custom Tattoo"))
		preferences.write_preference(store, existing)
		return "Не удалось сохранить выбор слоя."
	preferences.recently_updated_keys |= list(store.type, choice.type)
	store.apply_to_human(person, preferences.read_preference(store.type))
	choice.apply_to_human(person, preferences.read_preference(choice.type))
	person.update_body(is_creating = TRUE)
	preferences.character_preview_view?.update_body()
	preferences.save_character()
	preferences.save_preferences()
	return erase ? "Слой удалён." : "Рисунок нанесён и сохранён."

/datum/cyberpunk_style_designer_ui/ui_data(mob/user)
	if(tattoo_open && ishuman(user))
		return tattoo_data(user)
	var/mob/living/living_user = user
	var/hair_mode = mode == CYBERPUNK_STYLE_DESIGNER_HAIR
	var/wardrobe_mode = mode == CYBERPUNK_STYLE_DESIGNER_WARDROBE
	var/list/hair_designs = hair_mode && istype(living_user) ? living_user.cyberpunk_read_visual_designs(/datum/preference/cyberpunk_custom_hair_designs) : list()
	var/list/wardrobe_designs = !hair_mode && istype(living_user) ? living_user.cyberpunk_read_visual_designs(/datum/preference/cyberpunk_wardrobe_designs) : list()
	var/list/round_wardrobe_items = wardrobe_mode && istype(living_user) ? (living_user.cyberpunk_round_wardrobe_items || list()) : list()
	if(wardrobe_mode)
		var/list/records = list()
		for(var/list/design as anything in wardrobe_designs)
			records += list(list(
				"id" = design["id"],
				"name" = design["name"],
				"kind" = design["kind"],
				"material_signature" = design["material_signature"],
			))
		wardrobe_designs = records
	var/mob/living/carbon/human/human = user
	var/list/current_hair_previews = list()
	var/list/current_hair_payloads = list()
	if(hair_mode && istype(human))
		var/datum/sprite_accessory/hair/hair_accessory = SSaccessories.hairstyles_list[human.hairstyle]
		if(istype(hair_accessory))
			if(istype(hair_accessory, /datum/sprite_accessory/hair/cyberpunk_custom))
				cyberpunk_register_custom_hair_designs(hair_designs)
			var/icon/full_hair_icon = icon(hair_accessory.getCachedIcon(null))
			var/static/list/direction_map = list(
				"north" = NORTH,
				"south" = SOUTH,
				"east" = EAST,
				"west" = WEST,
			)
			for(var/key in direction_map)
				var/icon/hair_icon = icon(full_hair_icon, "", direction_map[key], 1)
				if(human.hair_color)
					hair_icon.Blend(human.hair_color, ICON_MULTIPLY)
				current_hair_previews[key] = icon2base64(hair_icon)
				current_hair_payloads[key] = cyberpunk_icon_to_sparse_pixel_payload(hair_icon)
	return list(
		"mode" = mode,
		"lastMessage" = last_message,
		"hairDesigns" = hair_designs,
		"wardrobeDesigns" = wardrobe_designs,
		"roundWardrobeItems" = round_wardrobe_items,
		"assets" = wardrobe_mode && istype(living_user) ? living_user.mind?.city_passport?.locker_data() : list(),
		"wardrobeLimit" = wardrobe_mode && istype(living_user) ? living_user.cyberpunk_wardrobe_limit() : 1,
		"wardrobeCount" = length(wardrobe_designs),
		"clothingItems" = mode == CYBERPUNK_STYLE_DESIGNER_CLOTHING && istype(living_user) ? living_user.cyberpunk_get_designable_clothing_ui() : list(),
		"currentHair" = istype(human) ? human.hairstyle : "",
		"currentHairColor" = istype(human) ? human.hair_color : "",
		"currentHairPreviews" = current_hair_previews,
		"currentHairPayloads" = current_hair_payloads,
		"editableHairBase" = /datum/sprite_accessory/hair/bald::name,
	)

/datum/cyberpunk_style_designer_ui/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!istype(user))
		return TRUE
	if(action == "refit_clothing")
		if(mode == CYBERPUNK_STYLE_DESIGNER_WARDROBE && ishuman(user))
			last_message = user.mind?.city_passport?.refit_clothing(user)
		return TRUE
	if(action == "deposit_asset" || action == "withdraw_asset")
		if(mode == CYBERPUNK_STYLE_DESIGNER_WARDROBE && ishuman(user))
			last_message = user.mind?.city_passport?.locker_action(user, params["id"], action == "deposit_asset")
		return TRUE
	if(action == "close_salon")
		ui.close()
		return FALSE
	if((action in list("save_hair", "apply_hair")) && mode != CYBERPUNK_STYLE_DESIGNER_HAIR)
		return TRUE
	if(mode == CYBERPUNK_STYLE_DESIGNER_HAIR && (action in list("save_clothing", "apply_clothing")))
		return TRUE
	if(tattoo_open)
		if(ishuman(user) && (action == "save_tattoo" || action == "erase_tattoo"))
			last_message = save_tattoo(user, params, action == "erase_tattoo")
		return TRUE
	switch(action)
		if("save_hair")
			var/list/existing_hair_designs = user.cyberpunk_read_visual_designs(/datum/preference/cyberpunk_custom_hair_designs)
			var/list/design = list(
				"id" = params["id"] || CYBERPUNK_ACTIVE_HAIR_DESIGN_ID,
				"name" = copytext_char(trim("[params["name"] || "custom hair"]"), 1, MAX_NAME_LEN),
				"kind" = "hair",
				"base" = copytext_char(trim("[cyberpunk_resolve_hair_base(params["base"], existing_hair_designs) || ""]"), 1, MAX_NAME_LEN),
				"greyscale_colors" = copytext_char(trim("[params["greyscaleColors"] || ""]"), 1, 256),
				"directions" = cyberpunk_style_designer_directions_from_params(params),
				"item_icon" = copytext_char("[params["itemIcon"] || ""]", 1, CYBERPUNK_STYLE_DESIGNER_MAX_PAYLOAD),
			)
			if(user.cyberpunk_store_visual_design(/datum/preference/cyberpunk_custom_hair_designs, design))
				user.cyberpunk_apply_hair_design(design)
				last_message = "Hair design saved and applied."
			else
				last_message = "Unable to save hair design."
		if("apply_hair")
			var/list/design = cyberpunk_find_design_by_id(user.cyberpunk_read_visual_designs(/datum/preference/cyberpunk_custom_hair_designs), params["id"])
			if(design && user.cyberpunk_apply_hair_design(design))
				last_message = "Hair design applied."
			else
				last_message = "Unable to apply hair design."
		if("save_clothing")
			var/list/design = user.cyberpunk_create_clothing_design_from_active(params)
			if(design && user.cyberpunk_apply_clothing_design(design))
				last_message = "Clothing design applied to active item. Use a wardrobe terminal to persist it."
			else
				last_message = "Hold a clothing item in your active hand."
		if("apply_clothing")
			var/list/design = cyberpunk_find_design_by_id(user.cyberpunk_read_visual_designs(/datum/preference/cyberpunk_wardrobe_designs), params["id"])
			if(design && user.cyberpunk_apply_clothing_design(design))
				last_message = "Clothing design applied to active item."
			else
				last_message = "Hold clothing in your active hand."
		if("store_wardrobe")
			last_message = user.cyberpunk_store_active_clothing_in_wardrobe()
		if("extract_wardrobe")
			last_message = user.cyberpunk_extract_wardrobe_design(params["id"])
		if("extract_round_wardrobe")
			last_message = user.cyberpunk_extract_round_wardrobe_item(params["id"])
		if("remove_wardrobe")
			if(user.cyberpunk_remove_visual_design(/datum/preference/cyberpunk_wardrobe_designs, params["id"]))
				last_message = "Wardrobe record removed."
			else
				last_message = "Wardrobe record not found."
	return TRUE

/proc/cyberpunk_find_design_by_id(list/designs, id)
	for(var/list/design as anything in designs)
		if(design["id"] == id)
			return design
	return null

#undef CYBERPUNK_STYLE_DESIGNER_HAIR
#undef CYBERPUNK_STYLE_DESIGNER_CLOTHING
#undef CYBERPUNK_STYLE_DESIGNER_WARDROBE
#undef CYBERPUNK_CUSTOM_HAIR_NAME
#undef CYBERPUNK_CUSTOM_HAIR_ICON_STATE
#undef CYBERPUNK_ACTIVE_HAIR_DESIGN_ID
#undef CYBERPUNK_STYLE_DESIGNER_MAX_PAYLOAD
#undef CYBERPUNK_CUSTOM_HAIR_RAW_SAVE_KEY

/datum/cyberpunk_npc_dialog_ui
	var/datum/cyberpunk_npc_profile/profile

/datum/cyberpunk_npc_dialog_ui/New(datum/cyberpunk_npc_profile/new_profile)
	profile = new_profile

/datum/cyberpunk_npc_dialog_ui/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/customer = user
	if(!istype(customer) || customer.stat != CONSCIOUS || !profile?.owner?.cyberpunk_vendor_is_open() || !profile.owner.cp13_npc_in_reach(customer))
		return UI_CLOSE
	return ..()

/datum/cyberpunk_npc_dialog_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_npc_dialog_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkNpcDialog")
		ui.open()

/datum/cyberpunk_npc_dialog_ui/ui_close(mob/user)
	qdel(src)

/datum/cyberpunk_npc_dialog_ui/ui_data(mob/user)
	return profile?.dialog_ui_data(user) || list()

/datum/cyberpunk_npc_dialog_ui/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!profile?.owner?.cyberpunk_can_talk_to_npc(user))
		return TRUE
	switch(action)
		if("select_dialog")
			profile.selected_dialog = params["id"]
		if("service")
			profile.use_service(user, params["id"], params)
		if("deliver")
			var/datum/cyberpunk_contract/fixer/job = user.mind?.courier_job
			if(!job || job.id != params["id"] || !job.deliver(user, profile.owner))
				to_chat(user, span_warning("Проверьте срок, прилавок, банк и предмет в руке. [job?.description]"))
		if("fixer")
			var/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/seller = profile.owner
			if(!istype(seller) || !seller.cyberpunk_vendor_is_open())
				return TRUE
			var/datum/cyberpunk_contract/fixer/job = user.mind?.courier_job
			var/success = FALSE
			if(params["command"] == "accept")
				success = seller.offer_job(user, params["route"])
			else if(params["command"] == "buy" && isnum(params["id"]))
				var/datum/cyberpunk_contract/fixer/listing = SSeconomy.cyberpunk_contracts["[params["id"]]"]
				if(istype(listing))
					success = listing.purchase(user, seller)
			else if(params["command"] == "refuse" && job && job.id == params["id"] && job.is_contractor(user) && job.at_counter(seller) && job.status == CYBERPUNK_CONTRACT_ACCEPTED)
				success = job.fail("Отказ исполнителя")
			if(!success)
				to_chat(user, span_warning("Сделка не состоялась. Проверьте заказ, оплату и свободную руку."))
		if("trade")
			if(length(profile.shop_items) || istype(profile.owner, /mob/living/carbon/human/cyberpunk_npc/vendor/fixer))
				profile.open_trade(user)
				ui.close()
				return FALSE
	return TRUE

/datum/cyberpunk_npc_trade_ui
	var/datum/cyberpunk_npc_profile/profile

/datum/cyberpunk_npc_trade_ui/New(datum/cyberpunk_npc_profile/new_profile)
	profile = new_profile

/datum/cyberpunk_npc_trade_ui/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/customer = user
	if(!istype(customer) || customer.stat != CONSCIOUS || !profile?.owner?.cyberpunk_vendor_is_open() || !profile.owner.cp13_npc_in_reach(customer))
		return UI_CLOSE
	return ..()

/datum/cyberpunk_npc_trade_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_npc_trade_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkNpcTrade")
		ui.open()

/datum/cyberpunk_npc_trade_ui/ui_close(mob/user)
	qdel(src)

/datum/cyberpunk_npc_trade_ui/ui_data(mob/user)
	return profile?.trade_ui_data(user) || list()

/datum/cyberpunk_npc_trade_ui/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!profile?.owner?.cyberpunk_can_talk_to_npc(user))
		return TRUE
	switch(action)
		if("buy")
			profile.buy_item(user, params["id"])
		if("sell")
			profile.sell_item(user, params["ref"])
		if("dialog")
			profile.open_dialog(user)
			ui.close()
			return FALSE
	return TRUE
// CYBERPUNK BUILD - rebuild and delete before release

/mob/living/toggle_resting()
	set_resting(!resting, FALSE)


///Proc to hook behavior to the change of value in the resting variable.
/mob/living/set_resting(new_resting, silent = TRUE, instant = FALSE)
	if(!(mobility_flags & MOBILITY_REST))
		return
	if(new_resting == resting)
		return

	. = resting
	resting = new_resting
	if(new_resting)
		if(body_position == LYING_DOWN)
			if(!silent)
				to_chat(src, span_notice("Вы будете пытаться лежать на полу."))
		else if(HAS_TRAIT(src, TRAIT_FORCED_STANDING) || (buckled && buckled.buckle_lying != NO_BUCKLE_LYING))
			if(!silent)
				to_chat(src, span_notice("Вы ляжете на пол как только это станет возможным."))
		else
			if(!silent)
				to_chat(src, span_notice("Вы ложитесь."))
			set_lying_down()
	else
		if(body_position == STANDING_UP)
			if(!silent)
				to_chat(src, span_notice("Вы будете пытаться встать с пола."))
		else if(HAS_TRAIT(src, TRAIT_FLOORED) || (buckled && buckled.buckle_lying != NO_BUCKLE_LYING))
			if(!silent)
				to_chat(src, span_notice("Вы встанете с пола как только это станет возможным."))
		else
			if(!silent)
				to_chat(src, span_notice("Вы встаете."))
			get_up(instant)

	SEND_SIGNAL(src, COMSIG_LIVING_RESTING, new_resting, silent, instant)
	update_resting()


/// Proc to append and redefine behavior to the change of the [/mob/living/var/resting] variable.
/mob/living/update_resting()
	update_rest_hud_icon()


/mob/living/get_up(instant = FALSE)
	set waitfor = FALSE

	var/get_up_time = 1 SECONDS

	var/obj/item/organ/cyberimp/chest/spine/potential_spine = instant ? null : get_cyberpunk_spine_implant(0.5)
	if(istype(potential_spine))
		get_up_time *= potential_spine.athletics_boost_multiplier
	get_up_time = get_cyberpunk_acrobatics_get_up_duration(get_up_time)

	if(!instant && !do_after(src, get_up_time, src, timed_action_flags = (IGNORE_USER_LOC_CHANGE|IGNORE_TARGET_LOC_CHANGE|IGNORE_HELD_ITEM), extra_checks = CALLBACK(src, TYPE_PROC_REF(/mob/living, rest_checks_callback)), interaction_key = DOAFTER_SOURCE_GETTING_UP, hidden = TRUE))
		return
	if(resting || body_position == STANDING_UP || HAS_TRAIT(src, TRAIT_FLOORED))
		return
	set_body_position(STANDING_UP)
	set_lying_angle(0)


/mob/living/rest_checks_callback()
	if(resting || body_position == STANDING_UP || HAS_TRAIT(src, TRAIT_FLOORED))
		return FALSE
	return TRUE


/// Change the [body_position] to [LYING_DOWN] and update associated behavior.
/mob/living/set_lying_down(new_lying_angle)
	set_body_position(LYING_DOWN)
	if(body_position != LYING_DOWN)
		return
	if(new_lying_angle)
		set_lying_angle(new_lying_angle)
	else if(!lying_angle && rotate_on_lying)
		if(buckled && buckled.buckle_lying != NO_BUCKLE_LYING)
			set_lying_angle(buckled.buckle_lying)
		else
			set_lying_angle(pick(LYING_ANGLE_EAST, LYING_ANGLE_WEST))

/// Proc to append behavior related to lying down.
/mob/living/on_lying_down(new_lying_angle)
	if(layer == initial(layer)) //to avoid things like hiding larvas.
		layer = LYING_MOB_LAYER //so mob lying always appear behind standing mobs
	add_traits(list(TRAIT_UI_BLOCKED, TRAIT_PULL_BLOCKED, TRAIT_UNDENSE), LYING_DOWN_TRAIT)
	if(HAS_TRAIT(src, TRAIT_FLOORED) && !(dir & (NORTH|SOUTH)))
		setDir(pick(NORTH, SOUTH)) // We are and look helpless.
	if(rotate_on_lying)
		add_offsets(LYING_DOWN_TRAIT, y_add = PIXEL_Y_OFFSET_LYING)

/// Proc to append behavior related to lying down.
/mob/living/on_standing_up()
	if(stealth_cover)
		stealth_cover = null
		chameleon_cap = STEALTH_CHAMELEON_MAX
		restore_stealth_cover_layer()
		update_stealth_chameleon()
	if(layer == LYING_MOB_LAYER)
		layer = initial(layer)
	remove_traits(list(TRAIT_UI_BLOCKED, TRAIT_PULL_BLOCKED, TRAIT_UNDENSE), LYING_DOWN_TRAIT)
	remove_offsets(LYING_DOWN_TRAIT)

/mob/living/update_density()
	if(HAS_TRAIT(src, TRAIT_UNDENSE))
		set_density(FALSE)
	else
		set_density(TRUE)

/mob/living/update_rest_hud_icon()
	. = ..()
	if(!. || !hud_used)
		return FALSE

	var/atom/movable/screen/sleep/sleep_icon = hud_used.screen_objects[HUD_MOB_SLEEP]
	if(!sleep_icon)
		return TRUE

	if(!HAS_TRAIT(src, TRAIT_SLEEPIMMUNE) && (resting || body_position == LYING_DOWN || HAS_TRAIT(src, TRAIT_FLOORED)))
		sleep_icon.RemoveInvisibility(INVISIBILITY_SOURCE_SLEEP_HUD_BUTTON)
	else
		sleep_icon.SetInvisibility(INVISIBILITY_ABSTRACT, INVISIBILITY_SOURCE_SLEEP_HUD_BUTTON)
	if(sleep_icon.cp13_frame)
		sleep_icon.cp13_frame.invisibility = sleep_icon.invisibility
	return TRUE

//Recursive function to find everything a mob is holding. Really shitty proc tbh.
/mob/living/get_contents()
	var/list/ret = list()
	ret |= contents //add our contents
	for(var/atom/iter_atom as anything in ret) //iterate storage objects
		ret |= iter_atom.atom_storage?.return_inv()
	for(var/obj/item/folder/folder in ret) //very snowflakey-ly iterate folders
		ret |= folder.contents
	return ret

/**
 * Returns whether or not the mob can be injected. Should not perform any side effects.
 *
 * Arguments:
 * * user - The user trying to inject the mob.
 * * target_zone - The zone being targeted.
 * * injection_flags - A bitflag for extra properties to check.
 *   Check __DEFINES/injection.dm for more details, specifically the ones prefixed INJECT_CHECK_*.
 */
/mob/living/can_inject(mob/user, target_zone, injection_flags)
	return TRUE

/**
 * Like can_inject, but it can perform side effects.
 *
 * Arguments:
 * * user - The user trying to inject the mob.
 * * target_zone - The zone being targeted.
 * * injection_flags - A bitflag for extra properties to check. Check __DEFINES/injection.dm for more details.
 *   Check __DEFINES/injection.dm for more details. Unlike can_inject, the INJECT_TRY_* defines will behave differently.
 */
/mob/living/try_inject(mob/user, target_zone, injection_flags)
	return can_inject(user, target_zone, injection_flags)

/mob/living/is_injectable(mob/user, allowmobs = TRUE)
	return (allowmobs && reagents && can_inject(user))

/mob/living/is_drawable(mob/user, allowmobs = TRUE)
	return (allowmobs && reagents && can_inject(user))


///Sets the current mob's health value. Do not call directly if you don't know what you are doing, use the damage procs, instead.
/mob/living/set_health(new_value)
	. = health
	health = new_value


/mob/living/updatehealth()
	if(HAS_TRAIT(src, TRAIT_GODMODE))
		return
	set_health(maxHealth - get_oxy_loss() - get_tox_loss() - get_fire_loss() - get_brute_loss())
	update_stat()
	med_hud_set_health()
	med_hud_set_status()
	update_health_hud()
	update_stamina()
	SEND_SIGNAL(src, COMSIG_LIVING_HEALTH_UPDATE)

/mob/living/update_health_hud()
	var/severity = 0
	var/healthpercent = (health/maxHealth) * 100
	var/atom/movable/screen/healthdoll/living/livingdoll = hud_used?.screen_objects[HUD_MOB_HEALTHDOLL]
	if(istype(livingdoll)) //to really put you in the boots of a simplemob
		switch(healthpercent)
			if(100 to INFINITY)
				severity = 0
			if(80 to 100)
				severity = 1
			if(60 to 80)
				severity = 2
			if(40 to 60)
				severity = 3
			if(20 to 40)
				severity = 4
			if(1 to 20)
				severity = 5
			else
				severity = 6
		livingdoll.icon_state = "living[severity]"
		if(!livingdoll.filtered)
			livingdoll.filtered = TRUE
			var/icon/mob_mask = icon(icon, icon_state)
			if(get_cached_height() > ICON_SIZE_Y || get_cached_width() > ICON_SIZE_X)
				var/health_doll_icon_state = health_doll_icon ? health_doll_icon : "megasprite"
				mob_mask = icon('icons/hud/screen_gen.dmi', health_doll_icon_state) //swap to something generic if they have no special doll
			livingdoll.add_filter("mob_shape_mask", 1, alpha_mask_filter(icon = mob_mask))
			livingdoll.add_filter("inset_drop_shadow", 2, drop_shadow_filter(size = -1))
		livingdoll.health_overlay.maptext = MAPTEXT("<div align='center' valign='middle' style='position:relative'>[round(healthpercent, 1)]%</div>")

	if(severity > 0)
		overlay_fullscreen("brute", /atom/movable/screen/fullscreen/brute, severity)
	else
		clear_fullscreen("brute")

/**
 * Proc used to resuscitate a mob, bringing them back to life.
 *
 * Note that, even if a mob cannot be revived, the healing from this proc will still be applied.
 *
 * Arguments
 * * full_heal_flags - Optional. If supplied, [/mob/living/fully_heal] will be called with these flags before revival.
 * * excess_healing - Optional. If supplied, this number will be used to apply a bit of healing to the mob. Currently, 1 "excess healing" translates to -1 oxyloss, -1 toxloss, +2 blood, -5 to all organ damage.
 * * force_grab_ghost - We grab the ghost of the mob on revive. If TRUE, we force grab the ghost (includes suiciders). If FALSE, we do not. See [/mob/grab_ghost].
 *
 */
/mob/living/revive(full_heal_flags = NONE, excess_healing = 0, force_grab_ghost = FALSE)
	if(QDELETED(src))
		// Bro just like, don't ok
		return FALSE
	if(excess_healing)
		adjust_oxy_loss(-excess_healing, updating_health = FALSE)
		adjust_tox_loss(-excess_healing, updating_health = FALSE, forced = TRUE) //slime friendly
		updatehealth()

	grab_ghost(force_grab_ghost)
	if(full_heal_flags)
		fully_heal(full_heal_flags)

	if(stat == DEAD && can_be_revived()) //in some cases you can't revive (e.g. no brain)
		set_suicide(FALSE)
		set_stat(UNCONSCIOUS) //the mob starts unconscious,
		updatehealth() //then we check if the mob should wake up.
		if(full_heal_flags & HEAL_ADMIN)
			get_up(TRUE)
		update_sight()
		clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
		reload_fullscreen()
		. = TRUE
		if(excess_healing)
			INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
			log_combat(src, src, "revived")

	else if(full_heal_flags & HEAL_ADMIN)
		updatehealth()
		get_up(TRUE)

	if(. && stat != DEAD && !(full_heal_flags & HEAL_ADMIN) && ishuman(src))
		cyberpunk_collect_benn_dna_sample(src, "Benn revival: DNA storage", revived = TRUE)
	// The signal is called after everything else so components can properly check the updated values
	SEND_SIGNAL(src, COMSIG_LIVING_REVIVE, full_heal_flags)

/**
 * Heals up the mob up to [heal_to] of the main damage types.
 * EX: If heal_to is 50, and they have 150 brute damage, they will heal 100 brute (up to 50 brute damage)
 *
 * If the target is dead, also revives them and heals their organs / restores blood.
 * If we have a [revive_message], play a visible message if the revive was successful.
 *
 * Arguments
 * * heal_to - the health threshold to heal the mob up to for each of the main damage types.
 * * revive_message - if provided, a visible message to show on a successful revive.
 *
 * Returns TRUE if the mob is alive afterwards, or FALSE if they're still dead (revive failed).
 */
/mob/living/heal_and_revive(heal_to = 50, revive_message)

	// Heal their brute and burn up to the threshold we're looking for
	var/brute_to_heal = heal_to - get_brute_loss()
	var/burn_to_heal = heal_to - get_fire_loss()
	var/oxy_to_heal = heal_to - get_oxy_loss()
	var/tox_to_heal = heal_to - get_tox_loss()
	if(brute_to_heal < 0)
		adjust_brute_loss(brute_to_heal, updating_health = FALSE)
	if(burn_to_heal < 0)
		adjust_fire_loss(burn_to_heal, updating_health = FALSE)
	if(oxy_to_heal < 0)
		adjust_oxy_loss(oxy_to_heal, updating_health = FALSE)
	if(tox_to_heal < 0)
		adjust_tox_loss(tox_to_heal, updating_health = FALSE, forced = TRUE)

	// Run updatehealth once to set health for the revival check
	updatehealth()

	// We've given them a decent heal.
	// If they happen to be dead too, try to revive them - if possible.
	if(stat == DEAD && can_be_revived())
		// If the revive is successful, show our revival message (if present).
		if(revive(excess_healing = 10) && revive_message)
			visible_message(revive_message)

	// Finally update health again after we're all done
	updatehealth()

	return stat != DEAD

/**
 * A grand proc used whenever this mob is, quote, "fully healed".
 * Fully healed could mean a number of things, such as "healing all the main damage types", "healing all the organs", etc
 * So, you can pass flags to specify
 *
 * See [mobs.dm] for more information on the flags
 *
 * If you ever think "hey I'm adding something and want it to be reverted on full heal",
 * consider handling it via signal instead of implementing it in this proc
 */
/mob/living/fully_heal(heal_flags = HEAL_ALL)

	if(heal_flags & HEAL_TOX)
		set_tox_loss(0, updating_health = FALSE, forced = TRUE)
	if(heal_flags & HEAL_OXY)
		set_oxy_loss(0, updating_health = FALSE, forced = TRUE)
	if(heal_flags & HEAL_BRUTE)
		set_brute_loss(0, updating_health = FALSE, forced = TRUE)
	if(heal_flags & HEAL_BURN)
		set_fire_loss(0, updating_health = FALSE, forced = TRUE)
	if(heal_flags & HEAL_STAM)
		set_stamina_loss(0, updating_stamina = FALSE, forced = TRUE)

	// I don't really care to keep this under a flag
	set_nutrition(NUTRITION_LEVEL_FED + 50)
	overeatduration = 0
	satiety = NEED_LEVEL_DEFAULT

	// These should be tracked by status effects
	losebreath = 0
	set_disgust(0)
	cure_husk()

	if(heal_flags & HEAL_TEMP)
		bodytemperature = get_body_temp_normal(apply_change = FALSE)
	if(heal_flags & HEAL_BLOOD)
		restore_blood()
	if(reagents && (heal_flags & HEAL_ALL_REAGENTS))
		reagents.clear_reagents()

	if(heal_flags & HEAL_ADMIN)
		REMOVE_TRAIT(src, TRAIT_SUICIDED, REF(src))

	updatehealth()
	stop_sound_channel(CHANNEL_HEARTBEAT)
	SEND_SIGNAL(src, COMSIG_LIVING_POST_FULLY_HEAL, heal_flags)

/**
 * Called by strange_reagent, with the amount of healing the strange reagent is doing
 * It uses the healing amount on brute/fire damage, and then uses the excess healing for revive
 */
/mob/living/do_strange_reagent_revival(healing_amount)
	var/brute_loss = get_brute_loss()
	if(brute_loss)
		var/brute_healing = min(healing_amount * 0.5, brute_loss) // 50% of the healing goes to brute
		set_brute_loss(round(brute_loss - brute_healing, DAMAGE_PRECISION), updating_health=FALSE, forced=TRUE)
		healing_amount = max(0, healing_amount - brute_healing)

	var/fire_loss = get_fire_loss()
	if(fire_loss && healing_amount)
		var/fire_healing = min(healing_amount, fire_loss) // rest of the healing goes to fire
		set_fire_loss(round(fire_loss - fire_healing, DAMAGE_PRECISION), updating_health=TRUE, forced=TRUE)
		healing_amount = max(0, healing_amount - fire_healing)

	revive(NONE, excess_healing=max(healing_amount, 0), force_grab_ghost=FALSE) // and any excess healing is passed along

/// Checks if we are actually able to ressuscitate this mob.
/// (We don't want to revive then to have them instantly die again)
/mob/living/can_be_revived()
	if(health <= HEALTH_THRESHOLD_DEAD)
		return FALSE
	return TRUE

/mob/living/update_damage_overlays()
	return

/mob/living/Move(atom/newloc, direct, glide_size_override)
	if(lying_angle != 0)
		lying_angle_on_movement(direct)
	if (buckled && buckled.loc != newloc) //not updating position
		if (!buckled.anchored)
			buckled.moving_from_pull = moving_from_pull
			. = buckled.Move(newloc, direct, glide_size)
			buckled.moving_from_pull = null
		return

	var/old_direction = dir
	var/turf/old_loc = loc
	var/old_wall_hug_dir = wall_hugging ? REVERSE_DIR(old_direction) : NONE

	if(pulling)
		update_pull_movespeed()

	if(wall_hugging && move_intent == MOVE_INTENT_RUN)
		stop_sprinting(silent = TRUE)

	if(move_intent == MOVE_INTENT_RUN && !(movement_type & FLOATING) && !can_run())
		stop_sprinting(silent = TRUE)

	if(move_intent == MOVE_INTENT_RUN && !(movement_type & FLOATING) && last_sprint_dir && direct == REVERSE_DIR(last_sprint_dir))
		stop_sprinting("momentum lost")

	. = ..()

	if(!.)
		if(wall_hugging)
			validate_wall_hug(direct, old_wall_hug_dir, TRUE)
		else if(move_intent == MOVE_INTENT_RUN && !(movement_type & FLOATING))
			handle_sprint_collision(newloc)
	else if(. && wall_hugging)
		validate_wall_hug(direct, old_wall_hug_dir)

	if(moving_diagonally != FIRST_DIAG_STEP && isliving(pulledby))
		var/mob/living/puller = pulledby
		puller.set_pull_offsets(src, puller.grab_state)

	if(active_storage)
		var/storage_is_important_recurisve = (active_storage.parent in important_recursive_contents?[RECURSIVE_CONTENTS_ACTIVE_STORAGE])
		var/can_reach_active_storage = active_storage.parent.IsReachableBy(src)
		if(!storage_is_important_recurisve && !can_reach_active_storage)
			active_storage.hide_contents(src)

	if(!buckled && !moving_diagonally && loc != old_loc)
		if(move_intent == MOVE_INTENT_RUN && !(movement_type & FLOATING))
			if(spend_stamina(STAMINA_COST_RUN_TILE, "run"))
				handle_sprint_step(direct)
			else
				stop_sprinting("too tired")
		if(has_starvation_exhaustion() && prob(2))
			Knockdown(2 SECONDS)
			visible_message(span_warning("[src] stumbles from hunger."), span_userdanger("Hunger makes your legs buckle."))
		var/blood_flow = get_bleed_rate()
		var/health_check = body_position == LYING_DOWN && prob(get_brute_loss() * 200 / maxHealth)
		var/bleeding_check = blood_flow > 3 && prob(blood_flow * 16)
		if(health_check || bleeding_check)
			make_blood_trail(newloc, old_loc, old_direction, direct)

///Called by mob Move() when the lying_angle is different than zero, to better visually simulate crawling.
/mob/living/lying_angle_on_movement(direct)
	if(buckled && buckled.buckle_lying != NO_BUCKLE_LYING)
		set_lying_angle(buckled.buckle_lying)
		return

	if(direct & EAST)
		set_lying_angle(LYING_ANGLE_EAST)
	else if(direct & WEST)
		set_lying_angle(LYING_ANGLE_WEST)

/mob/living/carbon/alien/adult/lying_angle_on_movement(direct)
	return

/// Print a message about an annoying sensation you are feeling. Returns TRUE if successful.
/mob/living/itch(obj/item/bodypart/target_part = null, damage = 0.5, can_scratch = TRUE, silent = FALSE)
	if ((mob_biotypes & (MOB_ROBOTIC | MOB_SPIRIT)))
		return FALSE
	var/will_scratch = can_scratch && !incapacitated
	var/applied_damage = 0
	if (will_scratch && damage)
		applied_damage = apply_damage(damage, damagetype = BRUTE, def_zone = target_part)
	if (silent)
		return applied_damage > 0
	var/visible_part = isnull(target_part) ? "бок" : (target_part.ru_plaintext_zone[ACCUSATIVE] || target_part.plaintext_zone)
	visible_message("[can_scratch ? span_warning("[capitalize(declent_ru(NOMINATIVE))] чешет у себя [visible_part].") : ""]", span_warning("Вы хотите почесать [visible_part]. [can_scratch ? "И успешно чешетесь." : ""]"))
	return TRUE

/mob/living/experience_pressure_difference(pressure_difference, direction, pressure_resistance_prob_delta = 0)
	playsound(src, 'sound/effects/space_wind.ogg', 50, TRUE)
	if(buckled || mob_negates_gravity())
		return

	if(client && client.move_delay >= world.time + world.tick_lag*2)
		pressure_resistance_prob_delta -= 30

	var/list/turfs_to_check = list()

	if(!has_limbs)
		var/turf/T = get_step(src, angle2dir(dir2angle(direction)+90))
		if (T)
			turfs_to_check += T

		T = get_step(src, angle2dir(dir2angle(direction)-90))
		if(T)
			turfs_to_check += T

		for(var/t in turfs_to_check)
			T = t
			if(T.density)
				pressure_resistance_prob_delta -= 20
				continue
			for (var/atom/movable/AM in T)
				if (AM.density && AM.anchored)
					pressure_resistance_prob_delta -= 20
					break
	..(pressure_difference, direction, pressure_resistance_prob_delta)

/mob/living/can_resist()
	if(next_move > world.time)
		return FALSE
	if(HAS_TRAIT(src, TRAIT_INCAPACITATED))
		return FALSE
	return TRUE

/mob/living/resist()
	DEFAULT_QUEUE_OR_CALL_VERB(VERB_CALLBACK(src, PROC_REF(execute_resist)))

///proc extender of [/mob/living/verb/resist] meant to make the process queable if the server is overloaded when the verb is called
/mob/living/execute_resist()
	if(!can_resist())
		return
	changeNext_move(CLICK_CD_RESIST)

	SEND_SIGNAL(src, COMSIG_LIVING_RESIST, src)
	if(cyberpunk_grapple_contact_from && world.time < cyberpunk_grab_protected_until)
		cyberpunk_grapple_contact_from = null
		cyberpunk_grab_protected_until = world.time + 1.5 SECONDS
		to_chat(src, span_notice("Вы разрываете контакт."))
		return
	//resisting grabs (as if it helps anyone...)
	if(!HAS_TRAIT(src, TRAIT_RESTRAINED) && pulledby)
		log_combat(src, pulledby, "resisted grab")
		resist_grab()
		return

	//unbuckling yourself
	if(buckled && last_special <= world.time)
		resist_buckle()

	//Breaking out of a container (Locker, sleeper, cryo...)
	else if(loc != get_turf(src))
		loc.container_resist_act(src)

	else if(mobility_flags & MOBILITY_MOVE)
		if(on_fire)
			resist_fire() //stop, drop, and roll
		else if(last_special <= world.time)
			resist_restraints() //trying to remove cuffs.

/mob/resist_grab(moving_resist)
	return 1 //returning 0 means we successfully broke free

/mob/living/resist_grab(moving_resist)
	. = TRUE
	if(isliving(pulledby))
		if(world.time < cyberpunk_next_grab_resist)
			return TRUE
		var/mob/living/grabber = pulledby
		cyberpunk_next_grab_resist = world.time + get_cyberpunk_grab_resist_cooldown()
		var/resist_amount = get_cyberpunk_grab_resist_amount()
		visible_message(span_warning("[capitalize(declent_ru(NOMINATIVE))] struggles against [grabber.declent_ru(GENITIVE)] grip!"), span_warning("You struggle against [grabber.declent_ru(GENITIVE)] grip."))
		grabber.reduce_cyberpunk_grab_durability(resist_amount, src)
		return TRUE

	//Our effective grab state. GRAB_PASSIVE is equal to 0, so if we have no other altering factors to our grab state, we can break free immediately on resist.
	var/effective_grab_state = pulledby.grab_state
	//The amount of damage inflicted on a failed resist attempt.
	var/damage_on_resist_fail = rand(7, 13)
	// Base chance to escape a grab. Divided by effective grab state
	var/escape_chance = BASE_GRAB_RESIST_CHANCE

	if(body_position == LYING_DOWN) //If prone, treat the grab state as one higher
		effective_grab_state++

	if(HAS_TRAIT(src, TRAIT_GRABWEAKNESS)) //If we have grab weakness from some source, treat the grab state as one higher
		effective_grab_state++

	if(get_timed_status_effect_duration(/datum/status_effect/staggered) && (get_fire_loss() + get_brute_loss()) >= 40) //If we are staggered, and we have at least 40 damage, treat the grab state as one higher.
		effective_grab_state++

	if(HAS_TRAIT(src, TRAIT_GRABRESISTANCE)) //If we have grab resistance from some source, treat the grab state as one lower.
		effective_grab_state--

	//If our puller is a human, and they have an active hand they're grabbing with (please don't ask how people grab without hands), then apply their unarmed values to the grab values
	if(pulledby && ishuman(pulledby))
		var/mob/living/carbon/human/human_puller = pulledby
		var/obj/item/bodypart/grabbing_bodypart = human_puller.get_active_hand()
		if(grabbing_bodypart)
			damage_on_resist_fail += (rand(grabbing_bodypart.unarmed_damage_low, grabbing_bodypart.unarmed_damage_high)) + grabbing_bodypart.unarmed_grab_damage_bonus
			effective_grab_state += grabbing_bodypart.unarmed_grab_state_bonus
			escape_chance += grabbing_bodypart.unarmed_grab_escape_chance_bonus
			//CYBERPUNK BUILD - rebuild and delete before release
			damage_on_resist_fail *= human_puller.get_cyberpunk_unarmed_damage_multiplier()
			escape_chance -= human_puller.get_cyberpunk_grapple_control_bonus()
			//CYBERPUNK BUILD - rebuild and delete before release

		//If our puller is a drunken brawler, they add more damage based on their own damage taken so long as they're drunk and treat the grab state as one higher
		var/puller_drunkenness = human_puller.get_drunk_amount()
		if(puller_drunkenness && HAS_TRAIT(human_puller, TRAIT_DRUNKEN_BRAWLER))
			damage_on_resist_fail += clamp((human_puller.get_fire_loss() + human_puller.get_brute_loss()) / 10, 3, 20)
			effective_grab_state++

		var/datum/martial_art/puller_art = GET_ACTIVE_MARTIAL_ART(human_puller)
		if(puller_art?.can_use(human_puller))
			damage_on_resist_fail += puller_art.grab_damage_modifier
			effective_grab_state += puller_art.grab_state_modifier
			escape_chance += puller_art.grab_escape_chance_modifier

	//We only resist our grab state if we are currently in a grab equal to or greater than GRAB_AGGRESSIVE (1). Otherwise, break out immediately!
	if(effective_grab_state >= GRAB_AGGRESSIVE)
		// see defines/combat.dm, this should be baseline 60%
		// Resist chance divided by the value imparted by your grab state. It isn't until you reach a two-handed grab that you gain a penalty to escaping a grab.
		var/resist_chance = clamp(escape_chance / effective_grab_state, 0, 100)
		if(prob(resist_chance))
			visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] вырывается из хватки [pulledby.declent_ru(GENITIVE)]!"), \
							span_danger("Вы вырываетесь из хватки [pulledby.declent_ru(GENITIVE)]!"), null, null, pulledby)
			to_chat(pulledby, span_warning("[capitalize(declent_ru(NOMINATIVE))] вырывается из вашей хватки!"))
			log_combat(pulledby, src, "broke grab")
			pulledby.stop_pulling()
			return FALSE
		else
			adjust_stamina_loss(damage_on_resist_fail) //Do some stamina damage if we fail to resist
			visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] неуспешно пытается вырваться из хватки [pulledby.declent_ru(GENITIVE)]!"), \
							span_warning("Вы неуспешно пытаетесь вырваться из хватки [pulledby.declent_ru(GENITIVE)]!"), null, null, pulledby)
			to_chat(pulledby, span_danger("[capitalize(declent_ru(NOMINATIVE))] неуспешно пытается вырваться из вашей хватки!"))
		if(moving_resist && client) //we resisted by trying to move
			client.move_delay = world.time + 4 SECONDS
	else
		pulledby.stop_pulling()
		return FALSE

/mob/living/resist_buckle()
	buckled.user_unbuckle_mob(src,src)

/mob/living/resist_fire()
	return FALSE

/mob/living/resist_restraints()
	return

/mob/living/update_gravity(gravity)
	// Handle movespeed stuff
	var/speed_change = max(0, gravity - STANDARD_GRAVITY)
	if(speed_change)
		add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/gravity, multiplicative_slowdown=speed_change)
	else
		remove_movespeed_modifier(/datum/movespeed_modifier/gravity)

	// Time to add/remove gravity alerts. sorry for the mess it's gotta be fast
	var/atom/movable/screen/alert/gravity_alert = alerts[ALERT_GRAVITY]
	switch(gravity)
		if(-INFINITY to NEGATIVE_GRAVITY)
			if(!istype(gravity_alert, /atom/movable/screen/alert/negative))
				throw_alert(ALERT_GRAVITY, /atom/movable/screen/alert/negative)
				ADD_TRAIT(src, TRAIT_MOVE_UPSIDE_DOWN, NEGATIVE_GRAVITY_TRAIT)
				var/matrix/flipped_matrix = transform
				flipped_matrix.b = -flipped_matrix.b
				flipped_matrix.e = -flipped_matrix.e
				animate(src, transform = flipped_matrix, time = 0.5 SECONDS, easing = SINE_EASING|EASE_OUT, flags = ANIMATION_PARALLEL)
				add_offsets(NEGATIVE_GRAVITY_TRAIT, y_add = 4)
		if(NEGATIVE_GRAVITY + 0.01 to 0)
			if(!istype(gravity_alert, /atom/movable/screen/alert/weightless))
				throw_alert(ALERT_GRAVITY, /atom/movable/screen/alert/weightless)
				ADD_TRAIT(src, TRAIT_MOVE_FLOATING, NO_GRAVITY_TRAIT)
		if(0.01 to STANDARD_GRAVITY)
			if(gravity_alert)
				clear_alert(ALERT_GRAVITY)
		if(STANDARD_GRAVITY + 0.01 to GRAVITY_DAMAGE_THRESHOLD - 0.01)
			throw_alert(ALERT_GRAVITY, /atom/movable/screen/alert/highgravity)
		if(GRAVITY_DAMAGE_THRESHOLD to INFINITY)
			throw_alert(ALERT_GRAVITY, /atom/movable/screen/alert/veryhighgravity)

	// If we had no gravity alert, or the same alert as before, go home
	if(!gravity_alert || alerts[ALERT_GRAVITY] == gravity_alert)
		return
	// By this point we know that we do not have the same alert as we used to
	if(istype(gravity_alert, /atom/movable/screen/alert/weightless))
		REMOVE_TRAIT(src, TRAIT_MOVE_FLOATING, NO_GRAVITY_TRAIT)
	if(istype(gravity_alert, /atom/movable/screen/alert/negative))
		REMOVE_TRAIT(src, TRAIT_MOVE_UPSIDE_DOWN, NEGATIVE_GRAVITY_TRAIT)
		var/matrix/flipped_matrix = transform
		flipped_matrix.b = -flipped_matrix.b
		flipped_matrix.e = -flipped_matrix.e
		animate(src, transform = flipped_matrix, time = 0.5 SECONDS, easing = SINE_EASING|EASE_OUT, flags = ANIMATION_PARALLEL)
		remove_offsets(NEGATIVE_GRAVITY_TRAIT)

/mob/living/singularity_pull(atom/singularity, current_size)
	..()
	if(move_resist == INFINITY)
		return
	if(current_size >= STAGE_SIX) //your puny magboots/wings/whatever will not save you against supermatter singularity
		throw_at(singularity, 14, 3, src, TRUE)
	else if(!src.mob_negates_gravity())
		step_towards(src, singularity)

/// Checks if this mob can be actively tracked by cameras / AI.
/// Can optionally be passed a user, which is the mob who is tracking src.
/mob/living/can_track(mob/living/user)
	//basic fast checks go first. When overriding this proc, I recommend calling ..() at the end.
	if(SEND_SIGNAL(src, COMSIG_LIVING_CAN_TRACK, user) & COMPONENT_CANT_TRACK)
		return FALSE
	if(!isnull(user) && src == user)
		return FALSE
	if(stealth_mode && chameleon >= STEALTH_SOUND_MUTE_THRESHOLD)
		create_stealth_camera_trace()
		return FALSE
	if(invisibility || alpha <= 50)//cloaked
		return FALSE
	if(!isturf(loc)) //The reason why we don't just use get_turf is because they could be in a closet, disposals, or a vehicle.
		return FALSE
	var/turf/T = loc
	if(is_centcom_level(T.z)) //dont detect mobs on centcom
		return FALSE
	if(is_away_level(T.z))
		return FALSE
	if(onSyndieBase() && !(ROLE_SYNDICATE in user?.faction))
		return FALSE
	// Now, are they viewable by a camera? (This is last because it's the most intensive check)
	if(!SScameras.is_visible_by_cameras(src))
		return FALSE
	return TRUE

/mob/living/proc/create_stealth_camera_trace()
	var/turf/current_turf = get_turf(src)
	if(!current_turf)
		return
	new /obj/effect/temp_visual/dir_setting/ninja/shadow(current_turf, dir)

/mob/living/harvest(mob/living/user) //used for extra objects etc. in butchering
	return

/mob/living/can_hold_items(obj/item/I)
	return ..() && HAS_TRAIT(src, TRAIT_CAN_HOLD_ITEMS) && usable_hands

/mob/living/can_perform_action(atom/target, action_bitflags)
	if(!istype(target))
		CRASH("Missing target arg for can_perform_action")

	if(stat != CONSCIOUS && stat != SOFT_CRIT)
		to_chat(src, span_warning("Вы должны быть в сознании!"))
		return FALSE

	if(!(interaction_flags_atom & INTERACT_ATOM_IGNORE_INCAPACITATED))
		var/ignore_flags = NONE
		if(interaction_flags_atom & INTERACT_ATOM_IGNORE_RESTRAINED)
			ignore_flags |= INCAPABLE_RESTRAINTS
		if(!(interaction_flags_atom & INTERACT_ATOM_CHECK_GRAB))
			ignore_flags |= INCAPABLE_GRAB

		if(INCAPACITATED_IGNORING(src, ignore_flags))
			to_chat(src, span_warning("Вы сейчас недееспособны!"))
			return FALSE

	// If the MOBILITY_UI bitflag is not set it indicates the mob's hands are cutoff, blocked, or handcuffed
	// Note - AI's and borgs have the MOBILITY_UI bitflag set even though they don't have hands
	// Also if it is not set, the mob could be incapcitated, knocked out, unconscious, asleep, EMP'd, etc.
	if(!(mobility_flags & MOBILITY_UI) && !(action_bitflags & ALLOW_RESTING))
		to_chat(src, span_warning("Вы сейчас недостаточно мобильны!"))
		return FALSE

	// NEED_HANDS is already checked by MOBILITY_UI for humans so this is for silicons
	if((action_bitflags & NEED_HANDS))
		if(HAS_TRAIT(src, TRAIT_HANDS_BLOCKED))
			to_chat(src, span_warning("Ваши руки сейчас недоступны!"))
			return FALSE
		if(is_active_hand_cyberpunk_grabbed())
			to_chat(src, span_warning("Your active hand is locked in a grab."))
			return FALSE
		if(!can_hold_items(isitem(target) ? target : null)) // almost redundant if it weren't for mobs
			to_chat(src, span_warning("У вас нет рук!"))
			return FALSE

	if(!(action_bitflags & BYPASS_ADJACENCY) && ((action_bitflags & NOT_INSIDE_TARGET) || !recursive_loc_check(src, target)) && !target.IsReachableBy(src))
		if(HAS_SILICON_ACCESS(src) && !ispAI(src))
			if(!(action_bitflags & ALLOW_SILICON_REACH)) // silicons can ignore range checks (except pAIs)
				if(!(action_bitflags & SILENT_ADJACENCY))
					to_chat(src, span_warning("Вы слишком далеко!"))
				return FALSE
		else // just a normal carbon mob
			if((action_bitflags & FORBID_TELEKINESIS_REACH))
				if(!(action_bitflags & SILENT_ADJACENCY))
					to_chat(src, span_warning("Вы слишком далеко!"))
				return FALSE

			var/datum/dna/mob_DNA = has_dna()
			if(!mob_DNA || !mob_DNA.check_mutation(/datum/mutation/telekinesis) || !tkMaxRangeCheck(src, target))
				if(!(action_bitflags & SILENT_ADJACENCY))
					to_chat(src, span_warning("Вы слишком далеко!"))
				return FALSE

	if((action_bitflags & NEED_VENTCRAWL) && !HAS_TRAIT(src, TRAIT_VENTCRAWLER_NUDE) && !HAS_TRAIT(src, TRAIT_VENTCRAWLER_ALWAYS))
		to_chat(src, span_warning("Вы не влезаете!"))
		return FALSE

	if((action_bitflags & NEED_DEXTERITY) && !ISADVANCEDTOOLUSER(src))
		to_chat(src, span_warning("Вам не хватает ловкости!"))
		return FALSE

	if((action_bitflags & NEED_LITERACY) && !is_literate())
		to_chat(src, span_warning("Вы ничего здесь не понимаете!"))
		return FALSE

	if((action_bitflags & NEED_LIGHT) && !has_light_nearby() && !has_nightvision())
		to_chat(src, span_warning("Вам нужно больше света!"))
		return FALSE

	if((action_bitflags & NEED_GRAVITY) && !has_gravity())
		to_chat(src, span_warning("Вам нужна гравитация!"))
		return FALSE

	return TRUE

/mob/living/can_use_guns(obj/item/G)//actually used for more than guns!
	if(G.trigger_guard == TRIGGER_GUARD_NONE)
		to_chat(src, span_warning("Вы не можете стрелять из этого!"))
		return FALSE
	if(G.trigger_guard != TRIGGER_GUARD_ALLOW_ALL && (!ISADVANCEDTOOLUSER(src) && !HAS_TRAIT(src, TRAIT_GUN_NATURAL)))
		to_chat(src, span_warning("Вы пытаетесь выстрелить из [G.declent_ru(GENITIVE)], но не можете нажать на курок!"))
		return FALSE
	return TRUE

/mob/living/update_stamina()
	SEND_SIGNAL(src, COMSIG_LIVING_STAMINA_UPDATE)
	update_stamina_hud()

/mob/living/update_stamina_hud(shown_stamina_loss)
	if(!client || !hud_used)
		return

	var/atom/movable/screen/stamina/stamina_hud = hud_used.screen_objects[HUD_MOB_STAMINA]
	if (!stamina_hud)
		return

	if(stat == DEAD)
		stamina_hud.icon_state = "stamina_dead"
		stamina_hud.maptext = null
		return

	var/shown_stamina = clamp(stamina, 0, max_stamina)
	if(!max_stamina)
		stamina_hud.icon_state = "stamina_crit"
		stamina_hud.maptext = null
		return

	var/stamina_ratio = shown_stamina / max_stamina
	if(shown_stamina <= 0)
		stamina_hud.icon_state = "stamina_crit"
	else if(stamina_ratio >= 1)
		stamina_hud.icon_state = "stamina_full"
	else
		stamina_hud.icon_state = "stamina_[clamp(ceil((1 - stamina_ratio) * 5), 1, 5)]"
	stamina_hud.maptext = MAPTEXT("<div align='center' valign='middle' style='position:relative; top:7px; font-size:6px'>[round(shown_stamina)]/[round(max_stamina)]</div>")

/mob/living/carbon/alien/update_stamina()
	return

/mob/living/throw_at(atom/target, range, speed, mob/thrower, spin=1, diagonals_first = 0, datum/callback/callback, force, gentle = FALSE, quickstart = TRUE, throw_type_path = /datum/thrownthing)
	stop_pulling()
	. = ..()

// Used in polymorph code to shapeshift mobs into other creatures
/**
 * Polymorphs our mob into another mob.
 * If successful, our current mob is qdeleted!
 *
 * what_to_randomize - what are we randomizing the mob into? See the defines for valid options.
 * change_flags - only used for humanoid randomization (currently), what pool of changeflags should we draw from?
 *
 * Returns a mob (what our mob turned into) or null (if we failed).
 */
/mob/living/wabbajack(what_to_randomize, change_flags = WABBAJACK)
	if(stat == DEAD || HAS_TRAIT(src, TRAIT_GODMODE) || HAS_TRAIT(src, TRAIT_NO_TRANSFORM))
		return

	if(SEND_SIGNAL(src, COMSIG_LIVING_PRE_WABBAJACKED, what_to_randomize) & STOP_WABBAJACK)
		return

	add_traits(list(TRAIT_IMMOBILIZED, TRAIT_HANDS_BLOCKED, TRAIT_NO_TRANSFORM), MAGIC_TRAIT)
	icon = null
	cut_overlays()
	SetInvisibility(INVISIBILITY_ABSTRACT)

	var/list/item_contents = list()

	if(iscyborg(src))
		var/mob/living/silicon/robot/Robot = src
		// Disconnect AI's in shells
		if(Robot.connected_ai)
			Robot.connected_ai.disconnect_shell()
		QDEL_NULL(Robot.mmi)
		Robot.notify_ai(AI_NOTIFICATION_NEW_BORG)
	else
		for(var/obj/item/item in src)
			if(!dropItemToGround(item))
				if(!(item.item_flags & ABSTRACT))
					qdel(item)
				continue
			item_contents += item

	var/mob/living/new_mob

	var/static/list/possible_results = list(
		WABBAJACK_MONKEY,
		WABBAJACK_CLOWN,
		WABBAJACK_ROBOT,
		WABBAJACK_SLIME,
		WABBAJACK_XENO,
		WABBAJACK_HUMAN,
		WABBAJACK_ANIMAL,
	)

	// If we weren't passed one, pick a default one
	what_to_randomize ||= pick(possible_results)

	switch(what_to_randomize)
		if(WABBAJACK_MONKEY)
			new_mob = new /mob/living/carbon/human/species/monkey(loc)

		if(WABBAJACK_CLOWN)
			var/picked_clown = pick(typesof(/mob/living/basic/clown))
			new_mob = new picked_clown(loc)

		if(WABBAJACK_ROBOT)
			var/static/list/robot_options = list(
				/mob/living/silicon/robot = 200,
				/mob/living/basic/drone/polymorphed = 200,
				/mob/living/silicon/robot/model/syndicate = 100,
				/mob/living/silicon/robot/model/syndicate/medical = 100,
				/mob/living/silicon/robot/model/syndicate/saboteur = 100,
				/mob/living/basic/hivebot/strong = 50,
				/mob/living/basic/hivebot/mechanic = 50,
				/mob/living/basic/bot/dedbot = 25,
				/mob/living/basic/bot/cleanbot = 25,
				/mob/living/basic/bot/firebot = 25,
				/mob/living/basic/bot/secbot/honkbot = 25,
				/mob/living/basic/bot/hygienebot = 25,
				/mob/living/basic/bot/vibebot = 25,
				/mob/living/basic/bot/medbot = 13,
				/mob/living/basic/bot/medbot/mysterious = 12,
				/mob/living/basic/netguardian = 1,
			)

			var/picked_robot = pick_weight(robot_options)
			new_mob = new picked_robot(loc)
			if(issilicon(new_mob))
				var/mob/living/silicon/robot/created_robot = new_mob
				new_mob.gender = gender
				new_mob.SetInvisibility(INVISIBILITY_NONE)
				new_mob.job = JOB_CYBORG
				created_robot.lawupdate = FALSE
				created_robot.connected_ai = null
				created_robot.mmi.transfer_identity(src) //Does not transfer key/client.
				created_robot.clear_inherent_laws(announce = FALSE)
				created_robot.clear_zeroth_law(announce = FALSE)

		if(WABBAJACK_SLIME)
			new_mob = new /mob/living/basic/slime/random(loc)

		if(WABBAJACK_XENO)
			var/picked_xeno_type

			if(ckey)
				picked_xeno_type = pick(
					/mob/living/carbon/alien/adult/hunter,
					/mob/living/carbon/alien/adult/sentinel,
					/mob/living/basic/alien/maid,
				)
			else
				picked_xeno_type = pick(
					/mob/living/carbon/alien/adult/hunter,
					/mob/living/basic/alien/sentinel,
					/mob/living/basic/alien/maid,
				)
			new_mob = new picked_xeno_type(loc)

		if(WABBAJACK_ANIMAL)
			var/picked_animal = pick(
				/mob/living/basic/ant,
				/mob/living/basic/axolotl,
				/mob/living/basic/bat,
				/mob/living/basic/bear,
				/mob/living/basic/bear/butter,
				/mob/living/basic/bear/snow,
				/mob/living/basic/bear/russian,
				/mob/living/basic/blob_minion/blobbernaut,
				/mob/living/basic/blob_minion/spore,
				/mob/living/basic/blood_worm/hatchling/polymorph,
				/mob/living/basic/butterfly,
				/mob/living/basic/carp,
				/mob/living/basic/carp/mega,
				/mob/living/basic/carp/magic,
				/mob/living/basic/carp/magic/chaos,
				/mob/living/basic/chick,
				/mob/living/basic/chick/permanent,
				/mob/living/basic/chicken,
				/mob/living/basic/cow,
				/mob/living/basic/cow/moonicorn,
				/mob/living/basic/crab,
				/mob/living/basic/crab/evil,
				/mob/living/basic/crab/kreb,
				/mob/living/basic/crab/evil/kreb,
				/mob/living/basic/flesh_spider,
				/mob/living/basic/frog, // finally we can turn people into the most iconic polymorph form.
				/mob/living/basic/deer,
				/mob/living/basic/eyeball,
				/mob/living/basic/goat,
				/mob/living/basic/gorilla,
				/mob/living/basic/gorilla/lesser,
				/mob/living/basic/headslug,
				/mob/living/basic/killer_tomato,
				/mob/living/basic/lizard,
				/mob/living/basic/lizard/space,
				/mob/living/basic/lightgeist,
				/mob/living/basic/migo,
				/mob/living/basic/migo/hatsune,
				/mob/living/basic/mining/basilisk,
				/mob/living/basic/mining/brimdemon,
				/mob/living/basic/mining/goldgrub,
				/mob/living/basic/mining/goldgrub/baby,
				/mob/living/basic/mining/goliath,
				/mob/living/basic/mining/goliath/ancient/immortal,
				/mob/living/basic/mining/gutlunch/warrior,
				/mob/living/basic/mining/mook,
				/mob/living/basic/mining/mook/worker,
				/mob/living/basic/mining/mook/worker/bard,
				/mob/living/basic/mining/mook/worker/tribal_chief,
				/mob/living/basic/mining/legion/monkey,
				/mob/living/basic/mining/legion/monkey/snow,
				/mob/living/basic/mining/lobstrosity,
				/mob/living/basic/mining/lobstrosity/lava,
				/mob/living/basic/mining/ice_demon,
				/mob/living/basic/mining/ice_whelp,
				/mob/living/basic/mining/watcher,
				/mob/living/basic/mining/watcher/icewing,
				/mob/living/basic/mining/watcher/magmawing,
				/mob/living/basic/mining/wolf,
				/mob/living/basic/morph,
				/mob/living/basic/mothroach,
				/mob/living/basic/mothroach/bar,
				/mob/living/basic/mouse,
				/mob/living/basic/mushroom,
				/mob/living/basic/parrot,
				/mob/living/basic/pet/cat,
				/mob/living/basic/pet/cat/cak,
				/mob/living/basic/pet/dog/breaddog,
				/mob/living/basic/pet/dog/bullterrier,
				/mob/living/basic/pet/dog/corgi,
				/mob/living/basic/pet/dog/corgi/exoticcorgi,
				/mob/living/basic/pet/dog/corgi/narsie,
				/mob/living/basic/pet/dog/pug,
				/mob/living/basic/pet/gondola,
				/mob/living/basic/pet/fox,
				/mob/living/basic/pet/penguin/baby,
				/mob/living/basic/pet/penguin/baby/permanent,
				/mob/living/basic/pet/penguin/emperor,
				/mob/living/basic/pet/penguin/emperor/shamebrero,
				/mob/living/basic/pony,
				/mob/living/basic/pony/syndicate,
				/mob/living/basic/rabbit,
				/mob/living/basic/rabbit/easter,
				/mob/living/basic/rabbit/easter/space,
				/mob/living/basic/regal_rat,
				/mob/living/basic/seedling,
				/mob/living/basic/seedling/meanie,
				/mob/living/basic/sheep,
				/mob/living/basic/snake,
				/mob/living/basic/snake/banded,
				/mob/living/basic/snake/banded/harmless,
				/mob/living/basic/spider/giant/tangle, // curated for the most 'interesting' ones
				/mob/living/basic/spider/giant/breacher,
				/mob/living/basic/spider/giant/tank,
				/mob/living/basic/spider/giant/ambush,
				/mob/living/basic/spider/maintenance,
				/mob/living/basic/statue,
				/mob/living/basic/statue/frosty,
				/mob/living/basic/statue/mannequin/suspicious,
				/mob/living/basic/stickman,
				/mob/living/basic/stickman/dog,
				/mob/living/basic/stickman/ranged,
				/mob/living/basic/living_limb_flesh,
				/mob/living/simple_animal/hostile/megafauna/dragon/lesser,
			)
			new_mob = new picked_animal(loc)
		if(WABBAJACK_HUMAN)
			var/mob/living/carbon/human/new_human = new(loc)

			// 50% chance that we'll also randomize race
			if(prob(50))
				var/list/chooseable_races = list()
				for(var/datum/species/species_type as anything in subtypesof(/datum/species))
					if((initial(species_type.changesource_flags) & change_flags) && cp13_species_transform_allowed(species_type))
						chooseable_races += species_type

				if(length(chooseable_races))
					new_human.set_species(pick(chooseable_races))

			// Randomize everything but the species, which was already handled above.
			new_human.randomize_human_appearance(~RANDOMIZE_SPECIES)
			new_human.update_body(is_creating = TRUE)
			new_human.dna.update_dna_identity()
			new_mob = new_human

		else
			stack_trace("wabbajack() was called without an invalid randomization choice. ([what_to_randomize])")

	if(!new_mob)
		return

	to_chat(src, span_hypnophrase(span_big("Ваше тело изменяется, принимая форму [what_to_randomize]!")))

	// And of course, make sure they get policy for being transformed
	var/poly_msg = get_policy(POLICY_POLYMORPH)
	if(poly_msg)
		to_chat(src, poly_msg)

	// Some forms can still wear some items
	for(var/obj/item/item as anything in item_contents)
		new_mob.equip_to_appropriate_slot(item)

	// I don't actually know why we do this
	new_mob.set_combat_mode(TRUE)

	// on_wabbajack is where we handle setting up the name,
	// transfering the mind and observerse, and other miscellaneous
	// actions that should be done before we delete the original mob.
	on_wabbajacked(new_mob)

	// Valid polymorph types unlock the Lepton.
	if((change_flags & (WABBAJACK|MIRROR_MAGIC|MIRROR_PRIDE|RACE_SWAP)) && (SSshuttle.shuttle_purchase_requirements_met[SHUTTLE_UNLOCK_WABBAJACK] != TRUE))
		to_chat(new_mob, span_revennotice("Вы ощущаете самое странное ощущение, но лишь на мгновение. Хрупкая, головокружительная память проносится по вашему разуму... всё, что вы можете понять, это-"))
		to_chat(new_mob, span_hypnophrase("Вы спите, чтобы оно пробудилось. Вы пробуждаетесь, чтобы оно уснуло. Оно пробудилось. Не усните."))
		SSshuttle.shuttle_purchase_requirements_met[SHUTTLE_UNLOCK_WABBAJACK] = TRUE

	qdel(src)
	return new_mob

// Called when we are hit by a bolt of polymorph and changed
// Generally the mob we are currently in is about to be deleted
/mob/living/on_wabbajacked(mob/living/new_mob)
	log_message("became [new_mob.name] ([new_mob.type])", LOG_ATTACK, color = "orange")
	SEND_SIGNAL(src, COMSIG_LIVING_ON_WABBAJACKED, new_mob)
	new_mob.name = real_name
	new_mob.real_name = real_name

	// Transfer mind to the new mob (also handles actions and observers and stuff)
	if(mind)
		mind.transfer_to(new_mob)

	// Well, no mmind, guess we should try to move a key over
	else if(key)
		new_mob.PossessByPlayer(key)

/mob/living/unfry_mob() //Callback proc to tone down spam from multiple sizzling frying oil dipping.
	REMOVE_TRAIT(src, TRAIT_OIL_FRIED, "cooking_oil_react")

//Mobs on Fire

/// Global list that containes cached fire overlays for mobs

/mob/living/ignite_mob(silent)
	if(fire_stacks <= 0)
		return FALSE

	var/datum/status_effect/fire_handler/fire_stacks/fire_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
	if(!fire_status || fire_status.on_fire)
		return FALSE

	return fire_status.ignite(silent)

/**
 * Extinguish all fire on the mob
 *
 * This removes all fire stacks, fire effects, alerts, and moods
 * Signals the extinguishing.
 */
/mob/living/extinguish_mob()
	if(HAS_TRAIT(src, TRAIT_NO_EXTINGUISH)) //The everlasting flames will not be extinguished
		return
	var/datum/status_effect/fire_handler/fire_stacks/fire_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
	if(!fire_status || !fire_status.on_fire)
		return
	remove_status_effect(/datum/status_effect/fire_handler/fire_stacks)

/**
 * Adjust the amount of fire stacks on a mob
 *
 * This modifies the fire stacks on a mob.
 *
 * Vars:
 * * stacks: int The amount to modify the fire stacks
 * * fire_type: type Type of fire status effect that we apply, should be subtype of /datum/status_effect/fire_handler/fire_stacks
 */

/mob/living/adjust_fire_stacks(stacks, fire_type = /datum/status_effect/fire_handler/fire_stacks)
	if(stacks < 0)
		if(HAS_TRAIT(src, TRAIT_NO_EXTINGUISH)) //You can't reduce fire stacks of the everlasting flames
			return
		stacks = max(-fire_stacks, stacks)
	apply_status_effect(fire_type, stacks)

/mob/living/adjust_wet_stacks(stacks, wet_type = /datum/status_effect/fire_handler/wet_stacks)
	if(HAS_TRAIT(src, TRAIT_NO_EXTINGUISH)) //The everlasting flames will not be extinguished
		return
	if(stacks < 0)
		stacks = max(fire_stacks, stacks)
	apply_status_effect(wet_type, stacks)

/**
 * Set the fire stacks on a mob
 *
 * This sets the fire stacks on a mob, stacks are clamped between -20 and 20.
 * If the fire stacks are reduced to 0 then we will extinguish the mob.
 *
 * Vars:
 * * stacks: int The amount to set fire_stacks to
 * * fire_type: type Type of fire status effect that we apply, should be subtype of /datum/status_effect/fire_handler/fire_stacks
 * * remove_wet_stacks: bool If we remove all wet stacks upon doing this
 */

/mob/living/set_fire_stacks(stacks, fire_type = /datum/status_effect/fire_handler/fire_stacks, remove_wet_stacks = TRUE)
	if(stacks < 0) //Shouldn't happen, ever
		CRASH("set_fire_stacks received negative [stacks] fire stacks")

	if(remove_wet_stacks)
		remove_status_effect(/datum/status_effect/fire_handler/wet_stacks)

	if(stacks == 0)
		remove_status_effect(fire_type)
		return

	apply_status_effect(fire_type, stacks, TRUE)

/mob/living/set_wet_stacks(stacks, wet_type = /datum/status_effect/fire_handler/wet_stacks, remove_fire_stacks = TRUE)
	if(stacks < 0)
		CRASH("set_wet_stacks received negative [stacks] wet stacks")

	if(remove_fire_stacks)
		remove_status_effect(/datum/status_effect/fire_handler/fire_stacks)

	if(stacks == 0)
		remove_status_effect(wet_type)
		return

	apply_status_effect(wet_type, stacks, TRUE)

//Share fire evenly between the two mobs
//Called in MobBump() and Crossed()
/mob/living/spreadFire(mob/living/spread_to)
	if(!istype(spread_to))
		return

	// can't spread fire to mobs that don't catch on fire
	if(HAS_TRAIT(spread_to, TRAIT_NOFIRE_SPREAD) || HAS_TRAIT(src, TRAIT_NOFIRE_SPREAD))
		return

	var/datum/status_effect/fire_handler/fire_stacks/fire_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
	var/datum/status_effect/fire_handler/fire_stacks/their_fire_status = spread_to.has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
	if(fire_status && fire_status.on_fire)
		if(their_fire_status && their_fire_status.on_fire)
			var/firesplit = (fire_stacks + spread_to.fire_stacks) / 2
			var/fire_type = (spread_to.fire_stacks > fire_stacks) ? their_fire_status.type : fire_status.type
			set_fire_stacks(firesplit, fire_type)
			spread_to.set_fire_stacks(firesplit, fire_type)
			return

		adjust_fire_stacks(-fire_stacks / 2, fire_status.type)
		spread_to.adjust_fire_stacks(fire_stacks, fire_status.type)
		if(spread_to.ignite_mob())
			log_message("bumped into [key_name(spread_to)] and set them on fire.", LOG_ATTACK)
		return

	if(!their_fire_status || !their_fire_status.on_fire)
		return

	spread_to.adjust_fire_stacks(-spread_to.fire_stacks / 2, their_fire_status.type)
	adjust_fire_stacks(spread_to.fire_stacks, their_fire_status.type)
	ignite_mob()

/**
 * Gets the fire overlay to use for this mob
 *
 * Args:
 * * stacks: Current amount of fire_stacks
 * * on_fire: If we're lit on fire
 *
 * Return a mutable appearance, the overlay that will be applied.
 */

/mob/living/get_fire_overlay(stacks, on_fire)
	RETURN_TYPE(/mutable_appearance)
	return null

/// Create a fire overlay using the generic fire sprites
/mob/living/make_generic_fire_overlay()
	var/fire_key = "[base_pixel_x]_[base_pixel_y]_fire"
	if(!GLOB.fire_appearances[fire_key])
		var/mutable_appearance/fire = mutable_appearance(
			'icons/mob/effects/onfire.dmi',
			"generic_fire",
			ABOVE_ALL_MOB_LAYER,
			appearance_flags = RESET_COLOR|KEEP_APART,
		)
		fire.pixel_x = -1 * base_pixel_x
		fire.pixel_y = -1 * base_pixel_y
		GLOB.fire_appearances[fire_key] = fire

	return GLOB.fire_appearances[fire_key]

/// Takes a fire overlay and generates an emissive appearance for it
/mob/living/make_fire_emissive(mutable_appearance/fire_overlay)
	return emissive_appearance(fire_overlay.icon, fire_overlay.icon_state, src, fire_overlay.layer)

/**
 * Handles effects happening when mob is on normal fire
 *
 * Vars:
 * * seconds_per_tick
 * * times_fired
 * * fire_handler: Current fire status effect that called the proc
 */

/mob/living/on_fire_stack(seconds_per_tick, datum/status_effect/fire_handler/fire_stacks/fire_handler)
	return

//Mobs on Fire end

// used by secbot and monkeys Crossed
/mob/living/knockOver(mob/living/carbon/C)
	if(C.key) //save us from monkey hordes
		C.visible_message(span_warning(pick( \
						"[capitalize(C.declent_ru(NOMINATIVE))] выпрыгивает с пути [declent_ru(GENITIVE)]!", \
						"[capitalize(C.declent_ru(NOMINATIVE))] оступается об [declent_ru(ACCUSATIVE)]!", \
						"[capitalize(C.declent_ru(NOMINATIVE))] отпрыгивает с пути [declent_ru(GENITIVE)]!", \
						"[capitalize(C.declent_ru(NOMINATIVE))] спотыкается об [declent_ru(ACCUSATIVE)] и падает!", \
						"[capitalize(C.declent_ru(NOMINATIVE))] опрокидывается об [declent_ru(ACCUSATIVE)]!", \
						"[capitalize(C.declent_ru(NOMINATIVE))] выпрыгивает с пути [declent_ru(GENITIVE)]!")))
	C.Paralyze(40)

/mob/living/can_be_pulled(user, force)
	return ..() && !(buckled?.buckle_prevents_pull)


/// Called when mob changes from a standing position into a prone while lacking the ability to stand up at the moment.
/mob/living/on_fall()
	SEND_SIGNAL(src, COMSIG_LIVING_THUD)
	return

/mob/living/forceMove(atom/destination)
	if(!currently_z_moving)
		stop_pulling()
		if(buckled && !HAS_TRAIT(src, TRAIT_CANNOT_BE_UNBUCKLED))
			buckled.unbuckle_mob(src, force = TRUE)
		if(has_buckled_mobs())
			unbuckle_all_mobs(force = TRUE)
	refresh_gravity()
	. = ..()
	if(. && client && !is_projected_into_cyberspace())
		reset_perspective()


/mob/living/update_z(new_z) // 1+ to register, null to unregister
	if(registered_z == new_z)
		return
	if(registered_z)
		SSmobs.clients_by_zlevel[registered_z] -= src
	if(isnull(client))
		registered_z = null
		return

	//Check the amount of clients exists on the Z level we're leaving from,
	//this excludes us because at this point we are not registered to any z level.
	var/old_level_new_clients = (registered_z ? SSmobs.clients_by_zlevel[registered_z].len : null)
	//No one is left after we're gone, shut off inactive ones
	if(registered_z && old_level_new_clients == 0)
		for(var/datum/ai_controller/controller as anything in GLOB.ai_controllers_by_zlevel[registered_z])
			controller.on_last_client_left_z()

	if(new_z)
		//Check the amount of clients exists on the Z level we're moving towards, excluding ourselves.
		var/new_level_old_clients = SSmobs.clients_by_zlevel[new_z].len

		//We'll add ourselves to the list now so get_expected_ai_status() will know we're on the z level.
		SSmobs.clients_by_zlevel[new_z] += src

		if(new_level_old_clients == 0) //No one was here before, wake up all the AIs.
			for (var/datum/ai_controller/controller as anything in GLOB.ai_controllers_by_zlevel[new_z])
				//We don't set them directly on, for instances like AIs acting while dead and other cases that may exist in the future.
				//This isn't a problem for AIs with a client since the client will prevent this from being called anyway.
				controller.set_ai_status(controller.get_expected_ai_status())

	registered_z = new_z

/mob/living/on_changed_z_level(turf/old_turf, turf/new_turf, same_z_layer, notify_contents)
	..()
	update_z(new_turf?.z)

/mob/living/mouse_drop_receive(atom/dropping, atom/user, params)
	var/mob/living/U = user
	if(isliving(dropping))
		var/mob/living/M = dropping
		var/list/modifiers = params2list(params)
		if(U == src && LAZYACCESS(modifiers, RIGHT_CLICK) && U.pulling == M && U.perform_cyberpunk_grapple_self_drag(M, TRUE))
			return
		if(M.can_be_held && U.pulling == M)
			M.mob_try_pickup(U)//blame kevinz
			return//dont open the mobs inventory if you are picking them up
	return ..()

/mob/living/mob_pickup(mob/living/user)
	var/obj/item/mob_holder/holder = new inhand_holder_type(get_turf(src), src, held_state, head_icon, held_lh, held_rh, worn_slot_flags)
	SEND_SIGNAL(src, COMSIG_LIVING_SCOOPED_UP, user, holder)
	user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] подбирает [declent_ru(ACCUSATIVE)]!"))
	user.put_in_hands(holder)

/mob/living/set_name()
	if(identifier == 0)
		identifier = rand(1, 999)
	ru_names_rename(ru_names_toml(name, suffix = " ([identifier])", override_base = "[name] ([identifier])"))
	name = "[name] ([identifier])"
	real_name = declent_ru(NOMINATIVE)

/mob/living/mob_try_pickup(mob/living/user, instant=FALSE)
	if(!ishuman(user) && (user.mob_size <= mob_size || user.num_hands == 0))
		if (!user.num_hands)
			return
		if (user.mob_size <= mob_size)
			to_chat(user, span_warning("[src] is too big to pick up!"))
			return
	if(!user.get_empty_held_indexes())
		to_chat(user, span_warning("Ваши руки заняты!"))
		return FALSE
	if(buckled)
		to_chat(user, span_warning("Нужно отстегнуть [declent_ru(ACCUSATIVE)]!"))
		return FALSE
	if(!instant)
		user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] начинает подбирать [declent_ru(ACCUSATIVE)]!"), \
						span_danger("Вы начинаете подбирать [declent_ru(ACCUSATIVE)]..."), null, null, src)
		to_chat(src, span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] начинает подбирать вас!"))
		if(!do_after(user, 2 SECONDS, target = src))
			return FALSE
	mob_pickup(user)
	return TRUE

/mob/living/get_static_viruses() //used when creating blood and other infective objects
	if(!LAZYLEN(diseases))
		return
	var/list/datum/disease/result = list()
	for(var/datum/disease/D in diseases)
		var/static_virus = D.Copy()
		result += static_virus
	return result

/mob/living/reset_perspective(atom/A)
	if(!..())
		return
	update_sight()
	update_fullscreen()
	update_pipe_vision()

/// Proc used to handle the fullscreen overlay updates, realistically meant for the reset_perspective() proc.
/mob/living/update_fullscreen()
	if(client.eye && client.eye != src)
		var/atom/client_eye = client.eye
		client_eye.get_remote_view_fullscreens(src)
	else
		clear_fullscreen("remote_view", 0)

/mob/living/vv_edit_var(var_name, var_value)
	switch(var_name)
		if (NAMEOF(src, maxHealth))
			if (!isnum(var_value) || var_value <= 0)
				return FALSE
		if(NAMEOF(src, health)) //this doesn't work. gotta use procs instead.
			return FALSE
		if(NAMEOF(src, resting))
			set_resting(var_value)
			. = TRUE
		if(NAMEOF(src, lying_angle))
			set_lying_angle(var_value)
			. = TRUE
		if(NAMEOF(src, buckled))
			set_buckled(var_value)
			. = TRUE
		if(NAMEOF(src, num_legs))
			set_num_legs(var_value)
			. = TRUE
		if(NAMEOF(src, usable_legs))
			set_usable_legs(var_value)
			. = TRUE
		if(NAMEOF(src, num_hands))
			set_num_hands(var_value)
			. = TRUE
		if(NAMEOF(src, usable_hands))
			set_usable_hands(var_value)
			. = TRUE
		if(NAMEOF(src, body_position))
			set_body_position(var_value)
			. = TRUE
		if(NAMEOF(src, current_size))
			if(var_value == 0) //prevents divisions of and by zero.
				return FALSE
			update_transform(var_value/current_size)
			. = TRUE

	if(!isnull(.))
		datum_flags |= DF_VAR_EDITED
		return

	. = ..()

	switch(var_name)
		if(NAMEOF(src, maxHealth))
			updatehealth()
		if(NAMEOF(src, lighting_cutoff))
			sync_lighting_plane_cutoff()


/mob/living/proc/get_vv_brute_damage_tooltip()
	return "Total brute damage: [get_brute_loss()]"

/mob/living/proc/get_vv_burn_damage_tooltip()
	return "Total fire damage: [get_fire_loss()]"

/mob/living/proc/get_vv_oxy_damage_tooltip()
	return "OXY loss: [get_oxy_loss()]"

/mob/living/carbon/get_vv_brute_damage_tooltip()
	var/blunt = 0
	var/pierce = 0
	var/slash = 0
	for(var/obj/item/bodypart/limb as anything in get_bodyparts())
		blunt += limb.blunt_dam
		pierce += limb.pierce_dam
		slash += limb.slash_dam
	return "Total brute: [get_brute_loss()]&#10;Blunt: [round(blunt, DAMAGE_PRECISION)]&#10;Pierce: [round(pierce, DAMAGE_PRECISION)]&#10;Slash: [round(slash, DAMAGE_PRECISION)]"

/mob/living/carbon/get_vv_burn_damage_tooltip()
	var/heat = 0
	var/cold = 0
	var/acid = 0
	for(var/obj/item/bodypart/limb as anything in get_bodyparts())
		heat += limb.heat_dam
		cold += limb.cold_dam
		acid += limb.acid_dam
	return "Total fire: [get_fire_loss()]&#10;Heat: [round(heat, DAMAGE_PRECISION)]&#10;Cold: [round(cold, DAMAGE_PRECISION)]&#10;Acid: [round(acid, DAMAGE_PRECISION)]"

/mob/living/carbon/get_vv_oxy_damage_tooltip()
	return "OXY loss: [get_oxy_loss()]&#10;Oxygenation: [round(oxygenation, DAMAGE_PRECISION)]"

/mob/living/vv_get_header()
	. = ..()
	var/refid = REF(src)
	var/brute_tooltip = get_vv_brute_damage_tooltip()
	var/fire_tooltip = get_vv_burn_damage_tooltip()
	var/oxy_tooltip = get_vv_oxy_damage_tooltip()
	. += {"
		<br><font size='1'>[VV_HREF_TARGETREF(refid, VV_HK_GIVE_DIRECT_CONTROL, "[ckey || "no ckey"]")] / [VV_HREF_TARGETREF_1V(refid, VV_HK_BASIC_EDIT, "[real_name || "no real name"]", NAMEOF(src, real_name))]</font>
		<br><font size='1'>
			BRUTE:<font size='1'><a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[refid];adjustDamage=brute' id='brute' title='[brute_tooltip]'>[get_brute_loss()]</a>
			FIRE:<font size='1'><a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[refid];adjustDamage=fire' id='fire' title='[fire_tooltip]'>[get_fire_loss()]</a>
			TOXIN:<font size='1'><a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[refid];adjustDamage=toxin' id='toxin'>[get_tox_loss()]</a>
			OXY:<font size='1'><a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[refid];adjustDamage=oxygen' id='oxygen' title='[oxy_tooltip]'>[get_oxy_loss()]</a>
			BRAIN:<font size='1'><a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[refid];adjustDamage=brain' id='brain'>[get_organ_loss(ORGAN_SLOT_BRAIN)]</a>
			STAMINA:<font size='1'><a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[refid];adjustDamage=stamina' id='stamina'>[get_stamina_loss()]</a>
		</font>
	"}

/mob/living/vv_get_dropdown()
	. = ..()
	VV_DROPDOWN_OPTION("", "--- /living ---")
	VV_DROPDOWN_OPTION(VV_HK_GIVE_SPEECH_IMPEDIMENT, "Impede Speech (Slurring, stuttering, etc)")
	VV_DROPDOWN_OPTION(VV_HK_ADD_MOOD, "Add Mood Event")
	VV_DROPDOWN_OPTION(VV_HK_REMOVE_MOOD, "Remove Mood Event")
	VV_DROPDOWN_OPTION(VV_HK_GIVE_HALLUCINATION, "Give Hallucination")
	VV_DROPDOWN_OPTION(VV_HK_GIVE_DELUSION_HALLUCINATION, "Give Delusion Hallucination")
	VV_DROPDOWN_OPTION(VV_HK_GIVE_GUARDIAN_SPIRIT, "Give Guardian Spirit")
	VV_DROPDOWN_OPTION(VV_HK_ADMIN_RENAME, "Force Change Name")

/mob/living/vv_do_topic(list/href_list)
	. = ..()

	if(!.)
		return

	if(href_list[VV_HK_GIVE_SPEECH_IMPEDIMENT])
		admin_give_speech_impediment(usr)

	if(href_list[VV_HK_ADD_MOOD])
		admin_add_mood_event(usr)

	if(href_list[VV_HK_REMOVE_MOOD])
		admin_remove_mood_event(usr)

	if(href_list[VV_HK_GIVE_HALLUCINATION])
		admin_give_hallucination(usr)

	if(href_list[VV_HK_GIVE_DELUSION_HALLUCINATION])
		admin_give_delusion(usr)

	if(href_list[VV_HK_GIVE_GUARDIAN_SPIRIT])
		admin_give_guardian(usr)

	if(href_list[VV_HK_ADMIN_RENAME])
		if(!check_rights(R_ADMIN))
			return

		var/old_name = real_name
		var/new_name = sanitize_name(tgui_input_text(usr, "Enter the new name.", "Admin Rename", real_name))
		if(!new_name || new_name == real_name)
			return

		fully_replace_character_name(real_name, new_name)
		var/replace_preferences = !isnull(client) && (tgui_alert(usr, "Would you like to update the client's preference with the new name?", "Pref Overwrite", list("Yes", "No")) == "Yes")
		if(replace_preferences)
			client.prefs.write_preference(GLOB.preference_entries[/datum/preference/name/real_name], new_name)

		log_admin("forced rename", list(
			"admin" = key_name(usr),
			"player" = key_name(src),
			"old_name" = old_name,
			"new_name" = new_name,
			"updated_prefs" = replace_preferences,
		))
		message_admins("[key_name_admin(usr)] has forcibly changed the real name of [key_name(src)] from '[old_name]' to '[real_name]'[(replace_preferences ? " and their preferences" : "")]")

/mob/living/move_to_error_room()
	var/obj/effect/landmark/error/error_landmark = locate(/obj/effect/landmark/error) in GLOB.landmarks_list
	if(error_landmark)
		forceMove(error_landmark.loc)
	else
		forceMove(locate(4,4,1)) //Even if the landmark is missing, this should put them in the error room.
		//If you're here from seeing this error, I'm sorry. I'm so very sorry. The error landmark should be a sacred object that nobody has any business messing with, and someone did!
		//Consider seeing a therapist.
		var/ERROR_ERROR_LANDMARK_ERROR = "ERROR-ERROR: ERROR landmark missing!"
		log_mapping(ERROR_ERROR_LANDMARK_ERROR)
		CRASH(ERROR_ERROR_LANDMARK_ERROR)

/**
 * Changes the inclination angle of a mob, used by humans and others to differentiate between standing up and prone positions.
 *
 * In BYOND-angles 0 is NORTH, 90 is EAST, 180 is SOUTH and 270 is WEST.
 * This usually means that 0 is standing up, 90 and 270 are horizontal positions to right and left respectively, and 180 is upside-down.
 * Mobs that do now follow these conventions due to unusual sprites should require a special handling or redefinition of this proc, due to the density and layer changes.
 * The return of this proc is the previous value of the modified lying_angle if a change was successful (might include zero), or null if no change was made.
 */
/mob/living/set_lying_angle(new_lying)
	if(new_lying == lying_angle)
		return
	. = lying_angle
	lying_angle = new_lying
	if(lying_angle != lying_prev)
		update_transform()
		lying_prev = lying_angle


/**
 * add_body_temperature_change Adds modifications to the body temperature
 *
 * This collects all body temperature changes that the mob is experiencing to the list body_temp_changes
 * the aggrogate result is used to derive the new body temperature for the mob
 *
 * arguments:
 * * key_name (str) The unique key for this change, if it already exist it will be overridden
 * * amount (int) The amount of change from the base body temperature
 */
/mob/living/add_body_temperature_change(key_name, amount)
	body_temp_changes["[key_name]"] = amount

/**
 * remove_body_temperature_change Removes the modifications to the body temperature
 *
 * This removes the recorded change to body temperature from the body_temp_changes list
 *
 * arguments:
 * * key_name (str) The unique key for this change that will be removed
 */
/mob/living/remove_body_temperature_change(key_name)
	body_temp_changes -= key_name

/**
 * get_body_temp_normal_change Returns the aggregate change to body temperature
 *
 * This aggregates all the changes in the body_temp_changes list and returns the result
 */
/mob/living/get_body_temp_normal_change()
	var/total_change = 0
	if(body_temp_changes.len)
		for(var/change in body_temp_changes)
			total_change += body_temp_changes["[change]"]
	return total_change

/**
 * get_body_temp_normal Returns the mobs normal body temperature with any modifications applied
 *
 * This applies the result from proc/get_body_temp_normal_change() against the BODYTEMP_NORMAL and returns the result
 *
 * arguments:
 * * apply_change (optional) Default True This applies the changes to body temperature normal
 */
/mob/living/get_body_temp_normal(apply_change=TRUE)
	if(!apply_change)
		return BODYTEMP_NORMAL
	return BODYTEMP_NORMAL + get_body_temp_normal_change()

///Returns the body temperature at which this mob will start taking heat damage.
/mob/living/get_body_temp_heat_damage_limit()
	return BODYTEMP_HEAT_DAMAGE_LIMIT

///Returns the body temperature at which this mob will start taking cold damage.
/mob/living/get_body_temp_cold_damage_limit()
	return BODYTEMP_COLD_DAMAGE_LIMIT

///Checks if the user is incapacitated or on cooldown.
/mob/living/can_look_up()
	if(next_move > world.time)
		return FALSE
	if(INCAPACITATED_IGNORING(src, INCAPABLE_RESTRAINTS))
		return FALSE
	return TRUE

/mob/living/end_look()
	reset_perspective()
	looking_vertically = NONE
	if(!looking_holder)
		return
	on_looking_z_level_change(looking_holder.loc, get_turf(src))
	QDEL_NULL(looking_holder)

/mob/living/on_looking_z_level_change(turf/old_loc, turf/new_loc)
	SEND_SIGNAL(src, COMSIG_LIVING_LOOK_Z_CHANGE, old_loc, new_loc)

/**
 * look_up Changes the perspective of the mob to any openspace turf above the mob
 *
 * This also checks if an openspace turf is above the mob before looking up or resets the perspective if already looking up
 *
 */
/mob/living/look_up()
	if(looking_vertically == UP)
		return
	if(looking_vertically == DOWN)
		end_look()
		return
	if(!can_look_up())
		if(stat == CONSCIOUS && IsParalyzed() && isturf(loc) && istype(get_step_multiz(src, UP), /turf/open/chasm/starlight_mine))
			balloon_alert(src, "сначала придите в себя")
		return
	changeNext_move(CLICK_CD_LOOK_UP)
	var/turf/above_turf = get_looking_turf(UP)
	if(!above_turf)
		return
	looking_vertically = UP
	looking_holder = new(above_turf, src, UP)
	reset_perspective(looking_holder)
	on_looking_z_level_change(get_turf(src), above_turf)

/// Manual observation only. Mine shafts must stay dense for pathfinding and keep their own fall handling.
/proc/cp13_can_look_through_floor(turf/tile)
	if(!tile)
		return FALSE
	if(istype(tile, /turf/open/chasm/starlight_mine))
		return !HAS_TRAIT(tile, TRAIT_CHASM_STOPPED) && GET_TURF_BELOW(tile)
	return istransparentturf(tile)

/mob/living/get_looking_turf(direction)
	//down needs to check this floor
	var/turf/check_turf = get_step_multiz(src, direction == DOWN ? NONE : direction)
	if(!get_step_multiz(src, direction)) //We are at the edge z-level.
		to_chat(src, span_warning("[direction == DOWN ? "Снизу" : "Сверху"] нет ничего интересного."))
		return
	else if(!cp13_can_look_through_floor(check_turf)) //There is no turf we can look through above us
		var/turf/front_hole = get_step(check_turf, dir)
		if(cp13_can_look_through_floor(front_hole))
			check_turf = front_hole
		else
			for(var/turf/checkhole in TURF_NEIGHBORS(check_turf))
				if(cp13_can_look_through_floor(checkhole))
					check_turf = checkhole
					break
		if(!cp13_can_look_through_floor(check_turf))
			to_chat(src, span_warning("Вы не можете смотреть через пол [direction == DOWN ? "под" : "над"] вами."))
			return
	return direction == DOWN ? get_step_multiz(check_turf, DOWN) : check_turf

/**
 * look_down Changes the perspective of the mob to any openspace turf below the mob
 *
 * This also checks if an openspace turf is below the mob before looking down or resets the perspective if already looking up
 *
 */
/mob/living/look_down()
	if(looking_vertically == UP)
		end_look()
		return
	if(looking_vertically == DOWN)
		return
	if(!can_look_up()) //if we cant look up, we cant look down.
		return
	changeNext_move(CLICK_CD_LOOK_UP)
	var/turf/below_turf = get_looking_turf(DOWN)
	if(!below_turf)
		return
	looking_vertically = DOWN
	looking_holder = new(below_turf, src, DOWN)
	reset_perspective(looking_holder)

/mob/living/set_stat(new_stat)
	. = ..()
	if(isnull(.))
		return
	if(. == SOFT_CRIT && stat >= UNCONSCIOUS)
		add_traits(list(TRAIT_HANDS_BLOCKED, TRAIT_INCAPACITATED, TRAIT_FLOORED), STAT_TRAIT)
	if(stat == SOFT_CRIT || stat == HARD_CRIT || stat == UNCONSCIOUS || stat == DEAD)
		SSeconomy.record_cyberpunk_contract_elimination(src)

///Reports the event of the change in value of the buckled variable.
/mob/living/set_buckled(new_buckled)
	if(new_buckled == buckled)
		return
	SEND_SIGNAL(src, COMSIG_LIVING_SET_BUCKLED, new_buckled)
	. = buckled
	buckled = new_buckled
	if(buckled)
		if(!HAS_TRAIT(buckled, TRAIT_NO_IMMOBILIZE))
			ADD_TRAIT(src, TRAIT_IMMOBILIZED, BUCKLED_TRAIT)
		switch(buckled.buckle_lying)
			if(NO_BUCKLE_LYING) // The buckle doesn't force a lying angle.
				REMOVE_TRAIT(src, TRAIT_FLOORED, BUCKLED_TRAIT)
			if(0) // Forcing to a standing position.
				REMOVE_TRAIT(src, TRAIT_FLOORED, BUCKLED_TRAIT)
				set_body_position(STANDING_UP)
				set_lying_angle(0)
			else // Forcing to a lying position.
				ADD_TRAIT(src, TRAIT_FLOORED, BUCKLED_TRAIT)
				set_body_position(LYING_DOWN)
				set_lying_angle(buckled.buckle_lying)
	else
		remove_traits(list(TRAIT_IMMOBILIZED, TRAIT_FLOORED), BUCKLED_TRAIT)
		if(.) // We unbuckled from something.
			var/atom/movable/old_buckled = .
			if(old_buckled.buckle_lying == 0 && (resting || HAS_TRAIT(src, TRAIT_FLOORED))) // The buckle forced us to stay up (like a chair)
				set_lying_down() // We want to rest or are otherwise floored, so let's drop on the ground.

/mob/living/set_pulledby(new_pulledby)
	. = ..()
	update_incapacitated()
	if(. == FALSE) //null is a valid value here, we only want to return if FALSE is explicitly passed.
		return
	if(pulledby)
		if(!. && stat == SOFT_CRIT)
			ADD_TRAIT(src, TRAIT_IMMOBILIZED, PULLED_WHILE_SOFTCRIT_TRAIT)
	else if(. && stat == SOFT_CRIT)
		REMOVE_TRAIT(src, TRAIT_IMMOBILIZED, PULLED_WHILE_SOFTCRIT_TRAIT)


/// Updates the grab state of the mob and updates movespeed
/mob/living/setGrabState(newstate)
	if(cp13_using_tail && newstate > GRAB_AGGRESSIVE)
		return
	if(newstate == GRAB_KILL && grab_state != GRAB_KILL)
		var/mob/living/target = pulling
		if(!istype(target) || target.stat == DEAD || stat != CONSCIOUS || HAS_TRAIT(src, TRAIT_INCAPACITATED))
			return
		if(cyberpunk_grab_zone != BODY_ZONE_PRECISE_NECK)
			to_chat(src, span_warning("Чтобы душить, нужно держать цель за шею."))
			return
		if(!pay_cyberpunk_choke_upkeep())
			to_chat(src, span_warning("Вам не хватает выносливости, чтобы начать удушение."))
			return
	. = ..()
	if(grab_state < GRAB_TWOHANDED)
		cp13_garrote?.release_wire()
	if(grab_state != GRAB_KILL)
		clear_cyberpunk_choke_timer()
	switch(grab_state)
		if(GRAB_PASSIVE)
			remove_movespeed_modifier(MOVESPEED_ID_MOB_GRAB_STATE)
		if(GRAB_AGGRESSIVE)
			add_movespeed_modifier(/datum/movespeed_modifier/grab_slowdown/aggressive)
		if(GRAB_TWOHANDED)
			add_movespeed_modifier(/datum/movespeed_modifier/grab_slowdown/neck)
		if(GRAB_KILL)
			add_movespeed_modifier(/datum/movespeed_modifier/grab_slowdown/kill)
	if(grab_state == GRAB_PASSIVE)
		cyberpunk_grab_durability = 0
		cyberpunk_grab_max_durability = 0
		clear_cyberpunk_grab_hold_items()
	else if(update_cyberpunk_grab_hold_items())
		reset_cyberpunk_grab_durability()
		var/mob/living/grabbed = pulling
		if(istype(grabbed))
			apply_cyberpunk_grab_zone_effects(grabbed)

/// Sprite to show for photocopying mob butts
/mob/living/get_butt_sprite()
	return null

///Proc to modify the value of num_legs and hook behavior associated to this event.
/mob/living/set_num_legs(new_value)
	if(num_legs == new_value)
		return
	. = num_legs
	num_legs = new_value
	hud_used?.update_locked_slots()

///Proc to modify the value of usable_legs and hook behavior associated to this event.
/mob/living/set_usable_legs(new_value)
	if(usable_legs == new_value)
		return
	if(new_value < 0) // Sanity check
		stack_trace("[src] had set_usable_legs() called on them with a negative value!")
		new_value = 0

	. = usable_legs
	usable_legs = new_value
	update_usable_leg_status()

/**
 * Proc that updates the status of the mob's legs without setting its leg value to something else.
 */
/mob/living/update_usable_leg_status()

	if(usable_legs > 0) // Gained leg usage.
		REMOVE_TRAIT(src, TRAIT_FLOORED, LACKING_LOCOMOTION_APPENDAGES_TRAIT)
		REMOVE_TRAIT(src, TRAIT_IMMOBILIZED, LACKING_LOCOMOTION_APPENDAGES_TRAIT)
	else if(!(movement_type & (FLYING | FLOATING))) //Lost leg usage, not flying.
		if(!usable_legs)
			ADD_TRAIT(src, TRAIT_FLOORED, LACKING_LOCOMOTION_APPENDAGES_TRAIT)
			if(!usable_hands)
				ADD_TRAIT(src, TRAIT_IMMOBILIZED, LACKING_LOCOMOTION_APPENDAGES_TRAIT)

	if(usable_legs < default_num_legs)
		var/limbless_slowdown = (default_num_legs - usable_legs) * 3
		if(!usable_legs && usable_hands < default_num_hands)
			limbless_slowdown += (default_num_hands - usable_hands) * 3
		var/list/slowdown_mods = list()
		SEND_SIGNAL(src, COMSIG_LIVING_LIMBLESS_SLOWDOWN, limbless_slowdown, slowdown_mods)
		for(var/num in slowdown_mods)
			limbless_slowdown *= num
		if(limbless_slowdown == 0)
			remove_movespeed_modifier(/datum/movespeed_modifier/limbless)
			return
		add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/limbless, multiplicative_slowdown = limbless_slowdown)
	else
		remove_movespeed_modifier(/datum/movespeed_modifier/limbless)


///Proc to modify the value of num_hands and hook behavior associated to this event.
/mob/living/set_num_hands(new_value)
	if(num_hands == new_value)
		return
	. = num_hands
	num_hands = new_value
	hud_used?.update_locked_slots()

///Proc to modify the value of usable_hands and hook behavior associated to this event.
/mob/living/set_usable_hands(new_value)
	if(usable_hands == new_value)
		return
	if(new_value < 0) // Sanity check
		stack_trace("[src] had set_usable_hands() called on them with a negative value!")
		new_value = 0
	. = usable_hands
	usable_hands = new_value

	if(new_value > .) // Gained hand usage.
		REMOVE_TRAIT(src, TRAIT_IMMOBILIZED, LACKING_LOCOMOTION_APPENDAGES_TRAIT)
	else if(!(movement_type & (FLYING | FLOATING)) && !usable_hands && !usable_legs) //Lost a hand, not flying, no hands left, no legs.
		ADD_TRAIT(src, TRAIT_IMMOBILIZED, LACKING_LOCOMOTION_APPENDAGES_TRAIT)


/// Whether or not this mob will escape from storages while being picked up/held.
/mob/living/will_escape_storage()
	return FALSE

//Used specifically for the clown box suicide act
/mob/living/carbon/human/will_escape_storage()
	return TRUE

/// Changes the value of the [living/body_position] variable. Call this before set_lying_angle()
/mob/living/set_body_position(new_value)
	if(body_position == new_value)
		return
	if((new_value == LYING_DOWN) && !(mobility_flags & MOBILITY_LIEDOWN))
		return
	. = body_position
	body_position = new_value
	SEND_SIGNAL(src, COMSIG_LIVING_SET_BODY_POSITION, new_value, .)
	if(new_value == LYING_DOWN) // From standing to lying down.
		on_lying_down()
	else // From lying down to standing up.
		on_standing_up()
	update_rest_hud_icon()


/// Proc to append behavior to the condition of being floored. Called when the condition starts.
/mob/living/on_floored_start()
	on_fall()
	if(body_position == STANDING_UP) //force them on the ground
		set_body_position(LYING_DOWN)
		set_lying_angle(pick(LYING_ANGLE_EAST, LYING_ANGLE_WEST))

/// Proc to append behavior to the condition of being floored. Called when the condition ends.
/mob/living/on_floored_end()
	if(!resting)
		get_up()


/// Proc to append behavior to the condition of being handsblocked. Called when the condition starts.
/mob/living/on_handsblocked_start()
	if(active_storage)
		active_storage.hide_contents(src)
	drop_all_held_items()
	add_traits(list(TRAIT_UI_BLOCKED, TRAIT_PULL_BLOCKED), TRAIT_HANDS_BLOCKED)


/// Proc to append behavior to the condition of being handsblocked. Called when the condition ends.
/mob/living/on_handsblocked_end()
	remove_traits(list(TRAIT_UI_BLOCKED, TRAIT_PULL_BLOCKED), TRAIT_HANDS_BLOCKED)


/// Returns the attack damage type of a living mob such as [BRUTE].
/mob/living/get_attack_type()
	return BRUTE

/**
 * Returns an assoc list of assignments and minutes for updating a client's exp time in the databse.
 *
 * Arguments:
 * * minutes - The number of minutes to allocate to each valid role.
 */
/mob/living/get_exp_list(minutes)
	var/list/exp_list = list()

	if(!(mind.datum_flags & DF_VAR_EDITED))
		for(var/datum/antagonist/antag as anything in mind?.antag_datums)
			var/flag_to_check = antag.jobban_flag || antag.pref_flag
			if(flag_to_check)
				exp_list[flag_to_check] = minutes

	if(mind.assigned_role.title in GLOB.exp_specialmap[EXP_TYPE_SPECIAL])
		exp_list[mind.assigned_role.title] = minutes

	return exp_list

/**
 * A proc triggered by callback when someone gets slammed by the tram and lands somewhere.
 *
 * This proc is used to force people to fall through things like lattice and unplated flooring at the expense of some
 * extra damage, so jokers can't use half a stack of iron rods to make getting hit by the tram immediately lethal.
 */
/mob/living/tram_slam_land()
	if(!istype(loc, /turf/open/openspace)) // BANDASTATION EDIT - Cyberiad: First day of fixes for "Ghetto rework" (Removes plating checks)
		return

	// // BANDASTATION REMOVAL START - Cyberiad: First day of fixes for "Ghetto rework"
	// if(isplatingturf(loc))
	// 	var/turf/open/floor/smashed_plating = loc
	// 	visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] с силой отбрасывается в [smashed_plating.declent_ru(ACCUSATIVE)], пробиваясь насквозь!"),
	// 			span_userdanger("Вас с силой отбрасывает в [smashed_plating.declent_ru(ACCUSATIVE)], пробиваясь насквозь!"))
	// 	apply_damage(rand(5,20), BRUTE, BODY_ZONE_CHEST)
	// 	smashed_plating.ScrapeAway(1, CHANGETURF_INHERIT_AIR)
	// // BANDASTATION REMOVAL END - Cyberiad: First day of fixes for "Ghetto rework"

	for(var/obj/structure/lattice/lattice in loc)
		visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] с силой отбрасывается в [lattice.declent_ru(ACCUSATIVE)], пробиваясь насквозь!"),
			span_userdanger("Вас с силой отбрасывает в [lattice.declent_ru(ACCUSATIVE)], пробиваясь насквозь!"))
		apply_damage(rand(5,10), BRUTE, BODY_ZONE_CHEST)
		lattice.deconstruct(FALSE)

/// Prints an ominous message if something bad is going to happen to you
/mob/living/ominous_nosebleed()
	to_chat(src, span_warning("Вы на мгновение чувствуете легкую тошноту."))

/**
 * Proc used by different station pets such as Ian and Poly so that some of their data can persist between rounds.
 * This base definition only contains a trait and comsig to stop memory from being (over)written.
 * Specific behavior is defined on subtypes that use it.
 */
/mob/living/Write_Memory(dead, gibbed)
	if(HAS_TRAIT(src, TRAIT_DONT_WRITE_MEMORY)) //always prevent data from being written.
		return FALSE
	// for selective behaviors that may or may not prevent data from being written.
	if(SEND_SIGNAL(src, COMSIG_LIVING_WRITE_MEMORY, dead, gibbed) & COMPONENT_DONT_WRITE_MEMORY)
		return FALSE
	return TRUE

/// Admin only proc for giving a certain speech impediment to this mob
/mob/living/admin_give_speech_impediment(mob/admin)
	if(!admin || !check_rights(NONE))
		return

	var/list/impediments = list()
	for(var/datum/status_effect/possible as anything in typesof(/datum/status_effect/speech))
		if(!initial(possible.id))
			continue

		impediments[initial(possible.id)] = possible

	var/chosen = tgui_input_list(admin, "What speech impediment?", "Impede Speech", impediments)
	if(!chosen || !ispath(impediments[chosen], /datum/status_effect/speech) || QDELETED(src) || !check_rights(NONE))
		return

	var/duration = tgui_input_number(admin, "How long should it last (in seconds)? Max is infinite duration.", "Duration", 0, INFINITY, 0 SECONDS)
	if(!isnum(duration) || duration <= 0 || QDELETED(src) || !check_rights(NONE))
		return

	adjust_timed_status_effect(duration * 1 SECONDS, impediments[chosen])

/mob/living/admin_add_mood_event(mob/admin)
	if (!admin || !check_rights(NONE))
		return

	var/list/mood_events = typesof(/datum/mood_event)

	var/chosen = tgui_input_list(admin, "What mood event?", "Add Mood Event", mood_events)
	if (!chosen || QDELETED(src) || !check_rights(NONE))
		return

	mob_mood.add_mood_event("[rand(1, 50)]", chosen)

/mob/living/admin_remove_mood_event(mob/admin)
	if (!admin || !check_rights(NONE))
		return

	var/list/mood_events = list()
	for (var/category in mob_mood.mood_events)
		var/datum/mood_event/event = mob_mood.mood_events[category]
		mood_events[event] = category


	var/datum/mood_event/chosen = tgui_input_list(admin, "What mood event?", "Remove Mood Event", mood_events)
	if (!chosen || QDELETED(src) || !check_rights(NONE))
		return

	mob_mood.clear_mood_event(mood_events[chosen])

/// Adds a mood event to the mob
/mob/living/add_mood_event(category, type, ...)
	if(QDELETED(mob_mood))
		return

	if(ispath(type, /datum/mood_event/conditional))
		mob_mood.add_conditional_mood_event(arglist(args))
	else
		mob_mood.add_mood_event(arglist(args))

/// Clears a mood event from the mob
/mob/living/clear_mood_event(category)
	if(QDELETED(mob_mood))
		return
	mob_mood.clear_mood_event(category)

/// This should be called by games when the gamer reaches a winning state, just sends a signal
/mob/living/won_game()
	SEND_SIGNAL(src, COMSIG_MOB_WON_VIDEOGAME)

/// This should be called by games when the gamer reaches a losing state, just sends a signal
/mob/living/lost_game()
	SEND_SIGNAL(src, COMSIG_MOB_LOST_VIDEOGAME)

/// This should be called by games whenever the gamer interacts with the device, sends a signal and grants us a moodlet
/mob/living/played_game()
	SEND_SIGNAL(src, COMSIG_MOB_PLAYED_VIDEOGAME)
	add_mood_event("gaming", /datum/mood_event/gaming)

/**
 * Helper proc for basic and simple animals to return true if the passed sentience type matches theirs
 * Living doesn't have a sentience type though so it always returns false if not a basic or simple mob
 */
/mob/living/compare_sentience_type(compare_type)
	return FALSE

/// Proc called when TARGETED by a lazarus injector
/mob/living/lazarus_revive(mob/living/reviver, malfunctioning)
	revive(HEAL_ALL)
	add_faction(FACTION_NEUTRAL)
	if (!malfunctioning)
		befriend(reviver)
	var/lazarus_policy = get_policy(ROLE_LAZARUS_GOOD) || "Вы вернулись к жизни благодаря инъектору лазаруса! Вы теперь дружественны ко всем."
	if (malfunctioning)
		reviver.log_message("has revived mob [key_name(src)] with a malfunctioning lazarus injector.", LOG_GAME)
		if(!isnull(src.mind))
			src.mind.enslave_mind_to_creator(reviver)
		to_chat(src, span_userdanger("[capitalize(reviver.real_name)] - ваш хозяин. Помогайте хозяину во всем любой ценой."))
		lazarus_policy = get_policy(ROLE_LAZARUS_BAD) || "Вы вернулись к жизни благодаря неисправному инъектору лазаруса! Вы теперь слуга того, кто вас вернул к жизни."
	to_chat(src, span_boldnotice(lazarus_policy))

/// Proc for giving a mob a new 'friend', generally used for AI control and targeting. Returns false if already friends or null if qdeleted.
/mob/living/befriend(mob/living/new_friend)
	SEND_SIGNAL(new_friend, COMSIG_LIVING_MADE_NEW_FRIEND, src)
	if(QDELETED(new_friend))
		return
	var/friend_ref = REF(new_friend)
	if (has_ally(friend_ref))
		return FALSE
	add_ally(friend_ref)
	ai_controller?.insert_blackboard_key_lazylist(BB_FRIENDS_LIST, new_friend)

	SEND_SIGNAL(src, COMSIG_LIVING_BEFRIENDED, new_friend)
	return TRUE

/// Proc for removing a friend you added with the proc 'befriend'. Returns true if you removed a friend.
/mob/living/unfriend(mob/living/old_friend)
	var/friend_ref = REF(old_friend)
	if (!has_ally(friend_ref))
		return FALSE
	remove_ally(friend_ref)
	ai_controller?.remove_thing_from_blackboard_key(BB_FRIENDS_LIST, old_friend)

	SEND_SIGNAL(src, COMSIG_LIVING_UNFRIENDED, old_friend)
	return TRUE

/**
 * Common proc used to deduct money from cargo, announce the kidnapping and add src to the black market.
 * Returns the black market item, for extra stuff like signals that need to be registered.
 */
/mob/living/process_capture(ransom_price, black_market_price)
	if(ransom_price > 0)
		var/datum/bank_account/cargo_account = SSeconomy.get_dep_account(ACCOUNT_CAR)

		if(cargo_account) //Just in case
			cargo_account.adjust_money(-min(ransom_price, cargo_account.account_balance)) //Not so much, especially for competent cargo. Plus this can't be mass-triggered like it has been done with contractors
		priority_announce("Один из членов экипажа был захвачен конкурирущей организацией - нам пришлось заплатить выкуп, чтобы вернуть его назад. В соответствии с политикой компании, часть средств станции была изъята для компенсации.", "Защита активов Нанотрейзен", has_important_message = TRUE)

	///The price should be high enough that the contractor can't just buy 'em back with their cut alone.
	var/datum/market_item/hostage/market_item = new(src, black_market_price || ransom_price)
	SSmarket.markets[/datum/market/blackmarket].add_item(market_item)

	if(mind)
		ADD_TRAIT(mind, TRAIT_HAS_BEEN_KIDNAPPED, TRAIT_GENERIC)
	return market_item

/// Admin only proc for making the mob hallucinate a certain thing
/mob/living/admin_give_hallucination(mob/admin)
	if(!admin || !check_rights(NONE))
		return

	var/chosen = select_hallucination_type(admin, "What hallucination do you want to give to [src]?", "Give Hallucination")
	if(!chosen || QDELETED(src) || !check_rights(NONE))
		return

	if(!cause_hallucination(chosen, "admin forced by [key_name_admin(admin)]"))
		to_chat(admin, "That hallucination ([chosen]) could not be run - it may be invalid with this type of mob or has no effects.")
		return

	message_admins("[key_name_admin(admin)] gave [ADMIN_LOOKUPFLW(src)] a hallucination. (Type: [chosen])")
	log_admin("[key_name(admin)] gave [src] a hallucination. (Type: [chosen])")

/// Admin only proc for giving the mob a delusion hallucination with specific arguments
/mob/living/admin_give_delusion(mob/admin)
	if(!admin || !check_rights(NONE))
		return

	var/list/delusion_args = create_delusion(admin)
	if(QDELETED(src) || !check_rights(NONE) || !length(delusion_args))
		return

	delusion_args[2] = "admin forced"
	message_admins("[key_name_admin(admin)] gave [ADMIN_LOOKUPFLW(src)] a delusion hallucination. (Type: [delusion_args[1]])")
	log_admin("[key_name(admin)] gave [src] a delusion hallucination. (Type: [delusion_args[1]])")
	// Not using the wrapper here because we already have a list / arglist
	_cause_hallucination(delusion_args)

/mob/living/admin_give_guardian(mob/admin)
	if(!admin || !check_rights(NONE))
		return
	var/del_mob = FALSE
	var/mob/old_mob
	var/list/possible_players = list("Poll Ghosts") + sort_list(GLOB.clients)
	var/client/guardian_client = tgui_input_list(admin, "Pick the player to put in control.", "Guardian Controller", possible_players)
	if(isnull(guardian_client))
		return
	else if(guardian_client == "Poll Ghosts")
		var/mob/chosen_one = SSpolling.poll_ghost_candidates("Do you want to play as an admin created [span_notice("Guardian Spirit")] of [span_danger(real_name)]?", check_jobban = ROLE_PAI, poll_time = 10 SECONDS, ignore_category = POLL_IGNORE_HOLOPARASITE, alert_pic = mutable_appearance('icons/mob/nonhuman-player/guardian.dmi', "magicexample"), jump_target = src, role_name_text = "guardian spirit", amount_to_pick = 1)
		if(chosen_one)
			guardian_client = chosen_one.client
		else
			tgui_alert(admin, "No ghost candidates.", "Guardian Controller")
			return
	else
		old_mob = guardian_client.mob
		if(isobserver(old_mob) || tgui_alert(admin, "Do you want to delete [guardian_client]'s old mob?", "Guardian Controller", list("Yes"," No")) == "Yes")
			del_mob = TRUE
	var/picked_type = tgui_input_list(admin, "Pick the guardian type.", "Guardian Controller", subtypesof(/mob/living/basic/guardian))
	var/picked_theme = tgui_input_list(admin, "Pick the guardian theme.", "Guardian Controller", list(GUARDIAN_THEME_TECH, GUARDIAN_THEME_MAGIC, GUARDIAN_THEME_CARP, GUARDIAN_THEME_MINER, "Random"))
	if(picked_theme == "Random")
		picked_theme = null //holopara code handles not having a theme by giving a random one
	var/picked_name = tgui_input_text(admin, "Name the guardian, leave empty to let player name it.", "Guardian Controller", max_length = MAX_NAME_LEN)
	var/picked_color = tgui_color_picker(admin, "Set the guardian's color, cancel to let player set it.", "Guardian Controller", COLOR_WHITE)
	if(tgui_alert(admin, "Confirm creation.", "Guardian Controller", list("Yes", "No")) != "Yes")
		return
	var/mob/living/basic/guardian/summoned_guardian = new picked_type(src, picked_theme)
	summoned_guardian.set_summoner(src, different_person = TRUE)
	if(picked_name)
		summoned_guardian.fully_replace_character_name(null, picked_name)
	if(picked_color)
		summoned_guardian.set_guardian_colour(picked_color)
	summoned_guardian.PossessByPlayer(guardian_client?.key)
	guardian_client?.init_verbs()
	if(del_mob)
		qdel(old_mob)
	message_admins(span_adminnotice("[key_name_admin(admin)] gave a guardian spirit controlled by [guardian_client || "AI"] to [src]."))
	log_admin("[key_name(admin)] gave a guardian spirit controlled by [guardian_client] to [src].")
	BLACKBOX_LOG_ADMIN_VERB("Give Guardian Spirit")

/mob/living/lookup()
	if(looking_vertically)
		to_chat(src, "Вы снова смотрите вперед.")
		end_look()
		return

	var/turf/current_turf = get_turf(src)
	var/turf/above_turf = GET_TURF_ABOVE(current_turf)

	//Check if turf above exists
	if(!above_turf)
		to_chat(src, span_warning("Сверху нет ничего интересного. Лучше смотрите вперед."))
		return

	to_chat(src, "Вы наклоняете голову вверх.")
	look_up()

/mob/living/lookdown()
	if(looking_vertically)
		to_chat(src, "Вы снова смотрите вперёд.")
		end_look()
		return

	var/turf/current_turf = get_turf(src)
	var/turf/below_turf = GET_TURF_BELOW(current_turf)

	//Check if turf below exists
	if(!below_turf)
		to_chat(src, span_warning("Снизу нет ничего интересного. Лучше смотрите вперед."))
		return

	to_chat(src, "Вы наклоняете голову вниз.")
	look_down()

/mob/living/verb/toggle_stealth()
	set name = "Toggle Stealth"
	set category = null

	if(stat > SOFT_CRIT || INCAPACITATED_IGNORING(src, INCAPABLE_RESTRAINTS))
		return
	toggle_stealth_mode()

/mob/living/verb/toggle_listening()
	set name = "Listen Carefully"
	set category = null

	if(stat > SOFT_CRIT || HAS_TRAIT(src, TRAIT_DEAF))
		return
	toggle_intent_listen()

/mob/living/verb/toggle_focused_look_verb()
	set name = "Focus Look"
	set category = null

	if(stat > SOFT_CRIT || is_blind())
		return
	toggle_focused_look()

/**
 * Totals the physical cash on the mob and returns the total.
 */
/mob/living/tally_physical_credits()
	//Here is all the possible non-ID payment methods.
	var/list/counted_money = list()
	var/physical_cash_total = 0
	for(var/obj/item/credit as anything in typecache_filter_list(get_all_contents(), GLOB.allowed_money)) //Coins, cash, and credits.
		physical_cash_total += credit.get_item_credit_value()
		counted_money += credit

	if(is_type_in_typecache(pulling, GLOB.allowed_money)) //Coins(Pulled).
		var/obj/item/counted_credit = pulling
		physical_cash_total += counted_credit.get_item_credit_value()
		counted_money += counted_credit
	return round(physical_cash_total)

/// Returns an arbitrary number which very roughly correlates with how buff you look
/mob/living/calculate_fitness()
	var/athletics_level = mind?.get_skill_level(/datum/skill/athletics) || 1
	var/damage = (melee_damage_lower + melee_damage_upper) / 2

	return ceil(damage * (ceil(athletics_level / 2)) * maxHealth)

/// Create a report string about how strong this person looks, generated in a somewhat arbitrary fashion
/mob/living/compare_fitness(mob/living/scouter)
	if (HAS_TRAIT(src, TRAIT_UNKNOWN_APPEARANCE))
		return span_warning("Невозможно сказать, качается ли эта личность.")

	var/our_fitness_level = calculate_fitness()
	var/their_fitness_level = scouter.calculate_fitness()

	var/comparative_fitness = their_fitness_level ? our_fitness_level / their_fitness_level : 1

	if (comparative_fitness > 2)
		scouter.set_jitter_if_lower(comparative_fitness SECONDS)
		return "[span_notice("Вы оцениваете, что [ru_p_them()] примерный уровень фитнеса равен...")] [span_boldwarning("Что?!? [our_fitness_level]???")]"

	return span_notice("Вы оцениваете, что [ru_p_them()] примерный уровень фитнеса равен [our_fitness_level]. [comparative_fitness <= 0.33 ? "Жалость." : ""]")

///Performs the aftereffects of blocking a projectile.
/mob/living/block_projectile_effects()
	var/static/list/icon/blocking_overlay
	if(isnull(blocking_overlay))
		blocking_overlay = list(
			mutable_appearance('icons/mob/effects/blocking.dmi', "wow"),
			mutable_appearance('icons/mob/effects/blocking.dmi', "nice"),
			mutable_appearance('icons/mob/effects/blocking.dmi', "good"),
		)
	ADD_TRAIT(src, TRAIT_BLOCKING_PROJECTILES, BLOCKING_TRAIT)
	var/icon/selected_overlay = pick(blocking_overlay)
	add_overlay(selected_overlay)
	playsound(src, 'sound/items/weapons/fwoosh.ogg', 90, FALSE, frequency = 0.7)
	update_transform(1.25)
	addtimer(CALLBACK(src, PROC_REF(end_block_effects), selected_overlay), 0.6 SECONDS)

///Remoevs the effects of blocking a projectile and allows the user to block another.
/mob/living/end_block_effects(selected_overlay)
	REMOVE_TRAIT(src, TRAIT_BLOCKING_PROJECTILES, BLOCKING_TRAIT)
	cut_overlay(selected_overlay)
	update_transform(0.8)

/// Returns the string form of the def_zone we have hit.
/mob/living/check_hit_limb_zone_name(hit_zone)
	if(has_limbs)
		return hit_zone

/mob/living/painful_scream(force = FALSE)
	if(HAS_TRAIT(src, TRAIT_ANALGESIA) && !force)
		return
	INVOKE_ASYNC(src, PROC_REF(emote), "scream")

/mob/living/carbon/human/cyberpunk_npc/vendor/motor
	name = "автомеханик"
	real_name = "автомеханик"
	cyberpunk_vendor_profile = "Пит-стоп · автосалон"
	cyberpunk_vendor_categories = list("cars")
	cyberpunk_vendor_services = list("motor", "tune", "dealer")

/obj/effect/landmark/cyberpunk_npc_trader/implants
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/implants

/obj/effect/landmark/cyberpunk_npc_trader/motor
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/motor

/obj/item/disk/computer/advanced/cp13_pet
	name = "диск «Карманный демон»"
	starting_programs = list(/datum/computer_file/program/arcade/cp13_pet)

/datum/computer_file/program/arcade/cp13_pet
	filename = "pocketdemon"
	filedesc = "Карманный демон"
	extended_desc = "Учебные поединки с карманным демоном на КПК."
	program_flags = PROGRAM_UNIQUE_COPY
	boss_name = "Глитч"
	heads_up = "Глитч готов к поединку."

/obj/item/clothing/cyberpunk_underwear/underwear/city/Initialize(mapload)
	. = ..()
	for(var/choice in SSaccessories.underwear_list)
		if(choice != "Nude" && choice != "None")
			set_accessory(choice, COLOR_WHITE)
			break

/obj/item/clothing/cyberpunk_underwear/undershirt/city/Initialize(mapload)
	. = ..()
	for(var/choice in SSaccessories.undershirt_list)
		if(choice != "Nude" && choice != "None")
			set_accessory(choice, COLOR_WHITE)
			break

/obj/item/clothing/cyberpunk_underwear/tights/city/Initialize(mapload)
	. = ..()
	for(var/choice in SSaccessories.socks_list)
		if(choice != "Nude" && choice != "None")
			set_accessory(choice, COLOR_WHITE)
			break

/datum/cyberpunk_npc_profile/proc/buy_resale(mob/living/user, key)
	var/mob/living/carbon/human/cyberpunk_npc/vendor/vendor = owner
	var/datum/cyberpunk_business/business = vendor.cyb_get_stall_business()
	var/datum/bank_account/cash_register = business?.get_account()
	var/datum/bank_account/account = user.get_bank_account()
	var/list/lot = resale[key]
	var/obj/item/product = lot["item"]
	if(QDELETED(product) || product.loc != shelf)
		resale -= key
		last_message = "Лот недоступен."
		return FALSE
	var/price = lot["price"]
	if(!account || account == cash_register || !SSeconomy.is_cyberpunk_bank_online() || !cash_register?.transfer_money(account, price, "Лот Т[lot["tier"]]"))
		last_message = "Не удалось оплатить лот."
		return FALSE
	resale -= key
	product.forceMove(get_turf(user))
	user.put_in_hands(product)
	last_message = "Лот куплен за [price] кр."
	business.add_history(last_message)
	return TRUE

/datum/cyberpunk_npc_service/city/New(kind)
	id = kind
	switch(id)
		if("data")
			name = "50 нетданных"
			description = "Зачисление в личную память."
			base_price = 5000
		if("commission")
			name = "Собрать демона"
			description = "Одна щепка. Платите при записи, нетданные ваши."
			base_price = 2000
		if("hair")
			name = "Базовая стрижка"
			description = "Выбор причёски по каталогу."
			base_price = 500
		if("tattoo")
			name = "Тату по каталогу"
			description = "Стандартный рисунок на один слой."
			base_price = 500
		if("ink")
			name = "Авторская татуировка"
			description = "Нарисуйте эскиз на теле. По два слоя на участок."
			base_price = 1000
		if("directions")
			name = "Куда идти?"
			description = "Направление к району города."
		if("install")
			name = "Установка импланта"
			description = "Положите имплант в смартфридж клиники. Установка 500 кр. × тир. Забрать можно бесплатно."
		if("pickup")
			name = "Глобальный рынок"
			description = "Выдача через минуту. Материалы +25%, модули +50%, товары +100%. До 20 вещей."
		if("informant")
			name = "Информатор"
			description = "Shift + ЛКМ по человеку или аватару. Внешность, одежда и работа. Отчёт в мессенджер КПК через 5 минут."
			base_price = 200
		if("motor")
			name = "Починить машину"
			description = "Все установленные детали за 10 секунд. Оставьте свою машину на пит-стопе."
			base_price = 500
		if("tune")
			name = "Перенастройка"
			description = "Установка детали из руки на вашу машину. Снятая деталь возвращается."
			base_price = 1000
		if("dealer")
			name = "Автосалон"
			description = "Доставка в личный гараж через игровые сутки или при завершении раунда."

/datum/cyberpunk_npc_service/city/to_ui_data(mob/living/user, mob/living/vendor)
	var/list/data = ..()
	if(!base_price)
		data["available"] = TRUE
	if(id == "informant")
		user.mind?.cp13_informant_data(data)
	if(id == "pickup" && user.mind?.cp13_pending_package)
		data["eta"] = max(0, CEILING((user.mind.cp13_pickup_time - world.time) / 10, 1))
	return data

/datum/cyberpunk_npc_service/city/proc/request(mob/living/carbon/human/user, mob/living/vendor, list/params)
	if(!istype(user) || !user.mind || !vendor.cyberpunk_can_talk_to_npc(user) || !vendor.cyberpunk_vendor_is_open())
		return "Услуга недоступна."
	switch(id)
		if("commission")
			var/datum/cyberdemon_commission/order = new(user, vendor)
			order.ui_interact(user)
			return
		if("data")
			var/datum/bank_account/account = user.get_bank_account()
			if(!account?.adjust_money(-base_price, name))
				return "Не удалось оплатить нетданные."
			user.mind.add_cyber_net_data(50)
			return "Баланс нетданных · [user.mind.cyber_net_data]."
		if("hair", "tattoo", "ink")
			return salon(user, vendor)
		if("install")
			return fit_implant(user, vendor)
		if("informant")
			return user.mind.cp13_request_report(user, params)
		if("pickup")
			return user.mind.cp13_counter_order(user, params)
		if("motor", "tune", "dealer")
			return garage_service(user, vendor)
		if("directions")
			var/list/districts = SScyberpunk_city_ai.cyb_patrol_districts()
			var/list/options = list()
			for(var/key in districts)
				var/area/sector = districts[key]
				options[sector.cyberpunk_district_name || sector.name] = key
			var/choice = tgui_input_list(user, "Какой район ищешь?", name, options)
			if(!choice || !vendor.cyberpunk_can_talk_to_npc(user))
				return
			var/turf/destination = SScyberpunk_city_ai.cyb_district_destination(options[choice])
			if(!destination)
				return "Маршрут пока недоступен."
			if(user.z != destination.z)
				return "[choice] · уровень [destination.z], координаты [destination.x], [destination.y]."
			var/static/list/compass = list("north" = "север", "south" = "юг", "east" = "восток", "west" = "запад", "northeast" = "северо-восток", "northwest" = "северо-запад", "southeast" = "юго-восток", "southwest" = "юго-запад")
			var/heading = compass[dir2text(get_dir(user, destination))]
			return "[choice] · [heading || "рядом"], примерно [get_dist(user, destination)] м."

/datum/cyberpunk_npc_service/city/proc/salon(mob/living/carbon/human/user, mob/living/vendor)
	var/datum/preferences/prefs = user.cyberpunk_prefs()
	if(!prefs || (id != "hair" && !(/datum/bodypart_overlay/simple/body_marking/human_tattoo/head_1 in user.dna.species.body_markings)))
		return "Профиль недоступен."
	var/slot = prefs.default_slot
	var/datum/preference/choiced/choice
	var/selected
	if(id == "hair")
		choice = GLOB.preference_entries[/datum/preference/choiced/hairstyle]
		selected = tgui_input_list(user, "Выберите причёску", name, choice.get_choices() - "Custom Hair")
	else if(id == "tattoo")
		var/list/areas = list("Голова" = BODY_ZONE_HEAD, "Торс" = BODY_ZONE_CHEST, "Левая рука" = BODY_ZONE_L_ARM, "Правая рука" = BODY_ZONE_R_ARM, "Левая нога" = BODY_ZONE_L_LEG, "Правая нога" = BODY_ZONE_R_LEG)
		var/zone = areas[tgui_input_list(user, "Участок тела", name, areas)]
		if(!zone)
			return
		var/layer = tgui_input_list(user, "Слой", name, list("1", "2"))
		if(!layer)
			return
		choice = GLOB.preference_entries_by_key["feature_human_tattoo_[zone]_[layer]"]
		var/obj/item/bodypart/limb = user.get_bodypart(zone)
		if(!limb || !IS_ORGANIC_LIMB(limb) || !choice)
			return "Участок недоступен."
		selected = tgui_input_list(user, "Рисунок", name, choice.get_choices() - "Custom Tattoo")
	if((!selected && id != "ink") || prefs.default_slot != slot || !vendor.cyberpunk_can_talk_to_npc(user) || !vendor.cyberpunk_vendor_is_open())
		return
	if(choice && prefs.read_preference(choice.type) == selected)
		return "Этот вариант уже выбран."
	var/datum/bank_account/account = user.get_bank_account()
	if(!account?.adjust_money(-base_price, name))
		return "Не удалось оплатить услугу."
	if(id == "ink")
		var/datum/cyberpunk_style_designer_ui/editor = new("tattoo")
		editor.tattoo_open = TRUE
		editor.tattoo_slot = slot
		editor.ui_interact(user)
		return
	if(!prefs.write_preference(choice, selected))
		account.adjust_money(base_price, "Возврат за услугу")
		return "Не удалось сохранить выбор."
	prefs.recently_updated_keys |= choice.type
	choice.apply_to_human(user, selected)
	user.update_body(is_creating = TRUE)
	prefs.character_preview_view?.update_body()
	prefs.save_character()
	prefs.save_preferences()
	return "Готово. Выбор сохранён."

/obj/machinery/smartfridge/organ/ripper
	name = "смартфридж клиники"
	desc = "Сдайте имплант перед установкой. Возврат через рипера."
	var/list/depositors = list()

/obj/machinery/smartfridge/organ/ripper/accept_check(obj/item/weapon)
	return istype(weapon, /obj/item/organ/cyberimp)

/obj/machinery/smartfridge/organ/ripper/load(obj/item/item, mob/user)
	if(!user?.mind || !istype(item, /obj/item/organ/cyberimp))
		return FALSE
	. = ..()
	if(.)
		depositors[item] = WEAKREF(user.mind)

/obj/machinery/smartfridge/organ/ripper/Exited(atom/movable/gone, direction)
	. = ..()
	depositors -= gone

/obj/machinery/smartfridge/organ/ripper/ui_interact(mob/user, datum/tgui/ui)
	balloon_alert(user, "обратитесь к риперу")

/datum/cyberpunk_npc_service/city/proc/fit_implant(mob/living/carbon/human/user, mob/living/vendor)
	var/obj/machinery/smartfridge/organ/ripper/fridge = locate() in range(1, vendor)
	if(!fridge || fridge.machine_stat)
		return "Смартфридж недоступен."
	var/list/options = list()
	for(var/obj/item/organ/cyberimp/part in fridge)
		var/datum/weakref/depositor = fridge.depositors[part]
		if(depositor?.resolve() == user.mind)
			options["[length(options) + 1] · [part.name]"] = part
	if(!length(options))
		return "Сдайте свой имплант в смартфридж рядом с рипером."
	var/obj/item/organ/cyberimp/implant = options[tgui_input_list(user, "Выберите имплант", name, options)]
	if(!implant)
		return
	var/fee = 500 * cp13_resale_tier(implant)
	var/decision = tgui_alert(user, "[implant.name] · [fee] кр.", name, list("Установить", "Забрать", "Отмена"))
	if(QDELETED(fridge) || QDELETED(implant) || implant.loc != fridge || fridge.machine_stat || !fridge.Adjacent(vendor) || !vendor.cyberpunk_can_talk_to_npc(user) || !vendor.cyberpunk_vendor_is_open())
		return
	var/datum/weakref/depositor = fridge.depositors[implant]
	if(depositor?.resolve() != user.mind)
		return
	if(decision == "Забрать")
		implant.forceMove(get_turf(user))
		user.put_in_hands(implant)
		return "Имплант возвращён."
	if(decision != "Установить")
		return
	var/zone = deprecise_zone(implant.zone)
	if(length(implant.valid_zones))
		zone = null
		for(var/possible_zone in implant.valid_zones)
			if(user.get_bodypart(possible_zone) && implant.get_available_slot_for_zone(user, possible_zone))
				zone = possible_zone
				break
	var/obj/item/bodypart/limb = zone && user.get_bodypart(zone)
	if(!limb || (implant.organ_flags & (ORGAN_FAILING | ORGAN_UNUSABLE)) || !implant.biogenic_can_implant(user))
		return "Слот занят или имплант несовместим."
	implant.pre_surgical_insertion(vendor, user, zone)
	if(user.organs_slot[implant.get_slot_storage_key()])
		return "Слот занят или имплант несовместим."
	var/datum/bank_account/account = user.get_bank_account()
	if(!account?.adjust_money(-fee, name))
		return "Недостаточно средств."
	if(!implant.Insert(user))
		account.adjust_money(fee, "Возврат за установку")
		return "Установка не удалась."
	implant.on_surgical_insertion(vendor, limb)
	return "Имплант установлен за [fee] кр."

/mob/living/var/list/cp13_witnessed_offenses

/datum/mind
	var/datum/weakref/cp13_subject
	var/cp13_subject_label
	var/cp13_avatar_subject = FALSE
	var/list/cp13_reports

/datum/mind/proc/cp13_mark_subject(atom/target)
	var/mob/eye/cyberspace_avatar/avatar = target
	var/obj/effect/cyberspace_avatar_shell/shell = target
	if(istype(shell))
		avatar = shell.avatar_ref?.resolve()
	var/mob/living/carbon/human/person = istype(avatar) ? avatar.body_ref?.resolve() : target
	if(!istype(person) || person == current || !current?.client || !(target in view(current.client.view, current.client.eye || current)))
		return
	cp13_subject = WEAKREF(person)
	cp13_avatar_subject = istype(avatar)
	cp13_subject_label = cp13_avatar_subject ? avatar.name : person.name

/proc/cp13_report_fees()
	var/static/list/fees = list("Медицина" = 2000, "Имущество" = 1000, "Полиция" = 500, "Сеть" = 2500, "Слежка" = 50)
	return fees

/datum/mind/proc/cp13_informant_data(list/data)
	if(cp13_subject?.resolve())
		data["subject"] = cp13_subject_label
		data["subjectId"] = REF(cp13_subject)
	data["fees"] = cp13_report_fees()

/datum/mind/proc/cp13_report_device()
	for(var/obj/item/modular_computer/pda/device in current?.contents)
		if(!device.enabled)
			continue
		var/datum/computer_file/program/messenger/app = locate() in device.stored_files
		if(app?.sending_and_receiving)
			return app

/datum/mind/proc/cp13_request_report(mob/living/buyer, list/params)
	if(!cp13_subject?.resolve() || params["subjectId"] != REF(cp13_subject))
		return "Сначала осмотрите цель через Shift + ЛКМ."
	if(!cp13_report_device())
		return "Держите включённый КПК с доступным мессенджером при себе."
	var/list/extras = params["extras"]
	var/list/fees = cp13_report_fees()
	if(!islist(extras) || length(extras) > length(fees))
		return
	var/price = 200
	for(var/key in fees)
		if(key in extras)
			price += fees[key]
	var/datum/bank_account/account = buyer.get_bank_account()
	if(price != params["total"] || !account?.adjust_money(-price, "Информатор"))
		return "Оплата не прошла."
	addtimer(CALLBACK(src, PROC_REF(cp13_complete_report), cp13_subject, cp13_subject_label, cp13_avatar_subject, extras.Copy(), account, price), 5 MINUTES)
	return "Заказ принят. Отчёт придёт на КПК через пять минут."

/proc/cp13_location_name(atom/target)
	var/area/location = get_area(target)
	return location?.cyberpunk_district_name || location?.name || "нет сигнала"

/mob/living/carbon/human/proc/cp13_property_report()
	var/list/owned = list()
	var/key = SScyberpunk_property.get_cyberpunk_business_key(src, get_bank_account())
	if(!key)
		return "нет записей"
	for(var/number in SScyberpunk_property.cyberpunk_apartments)
		var/datum/cyberpunk_apartment/home = SScyberpunk_property.cyberpunk_apartments[number]
		if(home.terminal && !home.restore_pending && !home.restoring && home.owner_character_key == key && (!home.owner_ckey || home.owner_ckey == ckey))
			owned += "[home.name] · [cp13_location_name(home.terminal)]"
	for(var/number in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/shop = SScyberpunk_property.cyberpunk_businesses[number]
		if(shop.terminal && shop.is_owner(src) && !shop.restoring && (!length(shop.restore_snapshot) || shop.loaded_this_round))
			owned += "[shop.name] · [cp13_location_name(shop.terminal)]"
	return length(owned) ? jointext(owned, ", ") : "нет записей"

/mob/living/carbon/human/proc/cp13_employment_report()
	var/list/roles = list()
	for(var/company_id in SScyberpunk_corporations.cyberpunk_corporations)
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.get_cyberpunk_corporation(company_id)
		var/list/record = company?.get_employee(src)
		if(record)
			roles += "[company.name] · [record["role"]]"
	for(var/number in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/shop = SScyberpunk_property.cyberpunk_businesses[number]
		if(shop.terminal && shop.holopay_employee(src))
			roles += "[shop.name] · сотрудник"
	if(!length(roles))
		roles += mind?.assigned_role?.title || job || "нет записи"
	return jointext(roles, ", ")

/datum/mind/proc/cp13_complete_report(datum/weakref/subject, label, from_avatar, list/extras, datum/bank_account/account, price)
	var/mob/living/carbon/human/person = subject?.resolve()
	if(!person)
		account?.adjust_money(price, "Возврат за недоступное досье")
		if(current)
			to_chat(current, span_notice("Информатор · цель недоступна, оплата возвращена."))
		return
	var/list/clothes = list()
	for(var/obj/item/item as anything in person.get_equipped_items())
		if(!istype(item, /obj/item/card/id) && !istype(item, /obj/item/clothing/cyberpunk_underwear))
			clothes += from_avatar ? initial(item.name) : item.name
	var/list/lines = list("Досье · [label] · [round_timestamp("hh:mm")]", "Внешность · [person.hairstyle], волосы [person.hair_color], глаза [person.eye_color_left]", "Одежда · [length(clothes) ? jointext(clothes, ", ") : "нет"]", "Работа · [person.cp13_employment_report()]")
	if("Медицина" in extras)
		var/list/medical = list()
		for(var/obj/item/organ/part as anything in person.organs)
			var/obj/item/organ/cyberimp/implant = part
			var/model = istype(implant) ? " · [implant.corp_manufacturer] T[implant.implant_tier]" : ""
			medical += "[initial(part.name)][model] [round(part.damage)]/[part.maxHealth]"
		for(var/datum/mutation/mutation in person.dna?.mutations)
			medical += mutation.name
		lines += "Органы, модели имплантов и мутации · [jointext(medical, ", ")]"
	if("Имущество" in extras)
		lines += "Имущество · [person.cp13_property_report()]"
	if("Полиция" in extras)
		var/datum/record/crew/record = cyberpunk_find_security_record_for_mob(person)
		var/list/violations = person.cp13_witnessed_offenses?.Copy() || list()
		for(var/datum/crime/crime in record?.crimes)
			if(crime.valid)
				violations |= crime.name
		lines += "Розыск · [record?.wanted_status || "нет записи"]. Нарушения · [length(violations) ? jointext(violations, ", ") : "нет"]"
	if("Сеть" in extras)
		lines += "Сеть · [from_avatar ? label : person.get_cyberspace_avatar_name()] / [person.real_name]"
	if("Слежка" in extras)
		var/atom/locator = from_avatar && !("Сеть" in extras) ? person.cyberspace_session?.avatar : person
		var/turf/spot = get_turf(locator)
		if(spot)
			lines += "На момент отправки · [cp13_location_name(locator)] ([spot.x], [spot.y], Z[spot.z])"
		else
			lines += "Слежка · цель вне Сети"
	var/report = jointext(lines, " · ")
	if(from_avatar && !("Сеть" in extras) && person.real_name && person.real_name != label)
		report = replacetext(report, person.real_name, "скрыто")
	LAZYADD(cp13_reports, html_encode(report))
	cp13_send_reports()

/datum/mind/proc/cp13_send_reports()
	if(!length(cp13_reports))
		return
	var/datum/computer_file/program/messenger/app = cp13_report_device()
	if(!app)
		return
	var/list/ready = cp13_reports
	cp13_reports = null
	for(var/report in ready)
		var/datum/signal/subspace/messaging/tablet_message/signal = new(app.computer, list("message" = report, "automated" = TRUE, "fakename" = "Информатор", "fakejob" = "Городское бюро"))
		app.receive_message(signal)

// A delivery and the right to buy its reward belong to a round's mind, never to an ID.
/datum/mind
	var/datum/cyberpunk_contract/fixer/courier_job
	var/list/fixer_completed

/obj/item/cp13_sealed_parcel
	name = "опечатанный чемодан"
	desc = "Пломба курьерской службы. Номер сверяют при передаче."
	icon = 'icons/obj/storage/case.dmi'
	icon_state = "briefcase"
	inhand_icon_state = "briefcase"
	lefthand_file = 'icons/mob/inhands/equipment/briefcase_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/briefcase_righthand.dmi'
	w_class = WEIGHT_CLASS_BULKY

/obj/item/storage/backpack/satchel/cp13_express
	name = "курьерская сумка «Ночная линия»"
	desc = "Ограниченная серия для курьеров Брайт-Сити. На клапане вышита схема ночного маршрута."
	color = "#69E8FF"

/obj/effect/landmark/cyberpunk_npc_trader/fixer
	name = "Фиксер"
	trader_type = /mob/living/carbon/human/cyberpunk_npc/vendor/fixer

/mob/living/carbon/human/cyberpunk_npc/vendor/fixer
	name = "фиксер"
	real_name = "фиксер"
	cyberpunk_vendor_profile = "Фиксер · заказы и скупка"
	cyberpunk_vendor_categories = list()

/obj/item/clothing/neck/scarf/cyan/cp13_express
	name = "шарф «Полярная смена»"
	desc = "Шарф из закрытой коллекции городского ателье."
	color = "#8EACFF"

/obj/item/clothing/head/soft/cp13_express
	name = "кепка «Горячая доставка»"
	desc = "Фирменная кепка ночных курьеров."
	color = "#FF946E"

/obj/item/clothing/head/utility/chefhat/cp13_express
	name = "колпак «После полуночи»"
	color = "#83DFFF"

/obj/item/storage/toolbox/electrical/cp13_express
	name = "чемодан электрика «Пятая линия»"
	desc = "Жёлтый ремонтный комплект с бирюзовой полосой городской службы."
	color = "#6EE5DA"

/obj/item/cyberdemon_disk/prebuilt/cp13_express
	name = "щепка «Тихий ход»"
	desc = "Персональная серия для сетевых связных. Содержит программу исчезновения."
	color = "#A98CFF"
	prebuilt_demon_types = list(/datum/cyberspace_demon/vanish)

/obj/item/cp13_service_relay
	name = "неисправное реле"
	desc = "Открой крышку отвёрткой, замени проводку одной единицей кабеля и закрой крышку."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "mcontroller"
	w_class = WEIGHT_CLASS_SMALL
	var/cover_open = FALSE
	var/rewired = FALSE

/obj/item/cp13_service_relay/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(tool.tool_behaviour == TOOL_SCREWDRIVER)
		var/was_open = cover_open
		if(!tool.use_tool(src, user, 2 SECONDS * user.get_cyberpunk_electrics_time_multiplier(), volume = 30) || cover_open != was_open)
			return ITEM_INTERACT_BLOCKING
		cover_open = !cover_open
		name = cover_open ? "вскрытое реле" : (rewired ? "исправное реле" : initial(name))
		to_chat(user, span_notice((cover_open ? "Крышка открыта." : "Крышка закрыта.")))
		return ITEM_INTERACT_SUCCESS
	if(!istype(tool, /obj/item/stack/cable_coil))
		return ..()
	var/obj/item/stack/cable_coil/cable = tool
	if(!cover_open || rewired || !cable.use(1))
		to_chat(user, span_warning((rewired ? "Проводка уже заменена." : "Сначала откройте крышку отвёрткой.")))
		return ITEM_INTERACT_BLOCKING
	rewired = TRUE
	to_chat(user, span_notice("Проводка заменена. Закройте крышку отвёрткой."))
	return ITEM_INTERACT_SUCCESS

/datum/cyberpunk_contract/fixer
	title = "Ночная линия"
	description = "Передай опечатанный чемодан продавцу. Держи груз в руке и нажми «Передать груз» в разговоре."
	legal = FALSE
	public_contract = FALSE
	payment = 150
	var/datum/weakref/courier
	var/datum/weakref/counter
	var/datum/weakref/parcel
	var/recipient_type = /mob/living/carbon/human/cyberpunk_npc/vendor/supplies
	var/issue_type = /obj/item/cp13_sealed_parcel
	var/paid_item = /obj/item/storage/backpack/satchel/cp13_express
	var/price = 180
	var/purchased = FALSE
	var/handing_over = FALSE

/datum/cyberpunk_contract/fixer/atelier
	title = "Срочная примерка"
	recipient_type = /mob/living/carbon/human/cyberpunk_npc/vendor/clothing
	paid_item = /obj/item/clothing/neck/scarf/cyan/cp13_express
	price = 100

/datum/cyberpunk_contract/fixer/grocer
	title = "До открытия"
	recipient_type = /mob/living/carbon/human/cyberpunk_npc/vendor/food
	paid_item = /obj/item/clothing/head/soft/cp13_express
	price = 90

/datum/cyberpunk_contract/fixer/electrician
	title = "Пятая линия"
	description = "Вскрой выданное реле отвёрткой, замени проводку одной единицей кабеля и закрой крышку. Передай реле в мастерскую."
	payment = 300
	issue_type = /obj/item/cp13_service_relay
	paid_item = /obj/item/storage/toolbox/electrical/cp13_express
	price = 280

/datum/cyberpunk_contract/fixer/cook
	title = "Обед для смены"
	description = "Собери обычный бургер из булочки и котлеты. Передай целый бургер в продуктовый. Покупной не примут."
	recipient_type = /mob/living/carbon/human/cyberpunk_npc/vendor/food
	issue_type = null
	payment = 220
	paid_item = /obj/item/clothing/head/utility/chefhat/cp13_express
	price = 140

/datum/cyberpunk_contract/fixer/netrunner
	title = "Тихий ход"
	description = "Запиши на свою щепку 5 нетданных. Передай данные нетраннеру. Если щепок в руках две, выбери активную. Щепка, программы и остаток данных останутся у тебя."
	recipient_type = /mob/living/carbon/human/cyberpunk_npc/vendor/toys
	issue_type = null
	payment = 350
	paid_item = /obj/item/cyberdemon_disk/prebuilt/cp13_express
	price = 400

/datum/cyberpunk_contract/fixer/can_manage(mob/living/user)
	return FALSE

/datum/cyberpunk_contract/fixer/can_confirm_completion(mob/living/user)
	return FALSE

/datum/cyberpunk_contract/fixer/can_accept(mob/living/user)
	return user?.mind && user.mind.current == user && courier?.resolve() == user.mind && world.time < due_time && ..()

/datum/cyberpunk_contract/fixer/is_contractor(mob/living/user)
	return user?.mind && user.mind.current == user && courier?.resolve() == user.mind && (user.mind.courier_job == src || LAZYACCESS(user.mind.fixer_completed, type) == src)

/datum/cyberpunk_contract/fixer/complete(reason)
	if(!handing_over)
		return FALSE
	return ..()

/datum/cyberpunk_contract/fixer/fail(reason, partial_payout_multiplier = 0)
	. = ..()
	if(.)
		var/obj/item/package = parcel?.resolve()
		if(package)
			qdel(package)

/datum/cyberpunk_contract/fixer/proc/at_counter(mob/living/carbon/human/cyberpunk_npc/vendor/seller)
	return seller.cyberpunk_work_point && seller.cyberpunk_work_point == counter?.resolve()

/datum/cyberpunk_contract/fixer/proc/accepts_item(obj/item/product, mob/living/user)
	return product == parcel?.resolve() && product.cyberpunk_contract_id == id

/datum/cyberpunk_contract/fixer/electrician/accepts_item(obj/item/cp13_service_relay/product, mob/living/user)
	return istype(product) && ..() && product.rewired && !product.cover_open

/datum/cyberpunk_contract/fixer/cook/accepts_item(obj/item/product, mob/living/user)
	if(product.type != /obj/item/food/burger/plain || product.cyberpunk_contract_id || !HAS_TRAIT_FROM(product, TRAIT_HANDMADE, REF(user.mind)))
		return FALSE
	var/datum/component/edible/meal = product.GetComponent(/datum/component/edible)
	return meal && !meal.bitecount && product.reagents?.total_volume > 0

/datum/cyberpunk_contract/fixer/netrunner/accepts_item(obj/item/cyberdemon_disk/product, mob/living/user)
	return istype(product) && !product.cyberpunk_contract_id && (product == user.get_active_held_item() || !istype(user.get_active_held_item(), /obj/item/cyberdemon_disk)) && product.stored_net_data >= 5

/datum/cyberpunk_contract/fixer/proc/hand_in(obj/item/product, mob/living/user, mob/living/carbon/human/cyberpunk_npc/vendor/seller)
	if(!user.transferItemToLoc(product, seller) || QDELETED(product) || product.loc != seller)
		return FALSE
	if(!complete("Передача · [seller.cyberpunk_vendor_profile]"))
		user.put_in_hands(product)
		return FALSE
	qdel(product)
	return TRUE

/datum/cyberpunk_contract/fixer/netrunner/hand_in(obj/item/cyberdemon_disk/product, mob/living/user, mob/living/carbon/human/cyberpunk_npc/vendor/seller)
	product.stored_net_data -= 5
	if(!complete("Передано 5 нетданных"))
		product.stored_net_data += 5
		return FALSE
	return TRUE

/datum/cyberpunk_contract/fixer/proc/deliver(mob/living/user, mob/living/carbon/human/cyberpunk_npc/vendor/seller)
	if(!is_contractor(user) || status != CYBERPUNK_CONTRACT_ACCEPTED || handing_over || !istype(seller, recipient_type) || !seller.cyberpunk_vendor_is_open() || !seller.cyberpunk_can_talk_to_npc(user))
		return FALSE
	if(world.time >= due_time)
		timeout_check()
		return FALSE
	if(!get_contractor_account() || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	for(var/obj/item/product in user.held_items)
		if(QDELETED(product) || !accepts_item(product, user))
			continue
		handing_over = TRUE
		. = hand_in(product, user, seller)
		handing_over = FALSE
		if(.)
			LAZYSET(user.mind.fixer_completed, type, src)
			to_chat(user, span_notice("Заказ №[id] сдан. Получено [payment] кр. Фиксер открыл личное предложение."))
		return
	return FALSE

/datum/cyberpunk_contract/fixer/proc/purchase(mob/living/user, mob/living/carbon/human/cyberpunk_npc/vendor/fixer/seller)
	if(!istype(seller) || !is_contractor(user) || status != CYBERPUNK_CONTRACT_COMPLETED || purchased || !at_counter(seller) || !seller.cyberpunk_vendor_is_open() || !seller.cyberpunk_can_talk_to_npc(user))
		return FALSE
	var/datum/bank_account/buyer = user.get_bank_account()
	var/datum/bank_account/till = seller.cyb_get_stall_business()?.get_account()
	if(!buyer || !till || buyer == till || !buyer.has_money(price) || !SSeconomy.is_cyberpunk_bank_online() || !length(user.get_empty_held_indexes()))
		return FALSE
	purchased = TRUE
	var/obj/item/product = new paid_item(get_turf(user))
	if(QDELETED(product) || !user.put_in_hands(product) || !user.is_holding(product) || !till.transfer_money(buyer, price, "Витрина фиксера №[id]"))
		purchased = FALSE
		qdel(product)
		return FALSE
	add_history("Курьер выкупил товар за [price] кр.")
	return TRUE

/// One completion per assignment and mind. The active order never overwrites old listings.
/mob/living/carbon/human/cyberpunk_npc/vendor/fixer
	var/static/list/assignments = list(
		"tools" = /datum/cyberpunk_contract/fixer,
		"clothing" = /datum/cyberpunk_contract/fixer/atelier,
		"food" = /datum/cyberpunk_contract/fixer/grocer,
		"repair" = /datum/cyberpunk_contract/fixer/electrician,
		"cook" = /datum/cyberpunk_contract/fixer/cook,
		"data" = /datum/cyberpunk_contract/fixer/netrunner,
	)

/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/proc/offer_job(mob/living/user, route)
	if(!user?.mind || user.mind.current != user || !cyberpunk_vendor_is_open() || !cyberpunk_can_talk_to_npc(user) || !cyberpunk_work_point || !istext(route))
		return FALSE
	var/datum/cyberpunk_contract/fixer/old = user.mind.courier_job
	var/datum/cyberpunk_contract/fixer/assignment = assignments[route]
	if(!assignment || old?.status == CYBERPUNK_CONTRACT_ACCEPTED || LAZYACCESS(user.mind.fixer_completed, assignment))
		return FALSE
	if(initial(assignment.issue_type) && !length(user.get_empty_held_indexes()))
		return FALSE
	var/datum/bank_account/bank = user.get_bank_account()
	var/datum/bank_account/till = cyb_get_stall_business()?.get_account()
	if(!bank || !till || bank == till || !SSeconomy.is_cyberpunk_bank_online())
		return FALSE
	var/datum/cyberpunk_contract/fixer/job = new assignment
	if(!till.has_money(job.payment) || !till.adjust_money(-job.payment, job.title))
		qdel(job)
		return FALSE
	job.id = SSeconomy.next_cyberpunk_contract_id++
	job.counter = WEAKREF(cyberpunk_work_point)
	job.courier = WEAKREF(user.mind)
	job.creator_name = name
	job.creator_account_id = till.account_id
	job.creator_character_key = "fixer_[till.account_id]"
	job.created_at = world.time
	job.due_time = world.time + 15 MINUTES
	job.escrow_payment = job.payment
	var/mob/living/carbon/human/cyberpunk_npc/vendor/destination = job.recipient_type
	job.target_text = initial(destination.cyberpunk_vendor_profile)
	if(job.issue_type)
		var/obj/item/package = new job.issue_type(get_turf(user))
		package.cyberpunk_contract_id = job.id
		package.name += " №[job.id] · [job.target_text]"
		job.parcel = WEAKREF(package)
		if(!user.put_in_hands(package) || !user.is_holding(package))
			job.fail("Не удалось выдать груз")
			qdel(job)
			return FALSE
	if(!job.accept(user))
		job.fail("Не удалось принять заказ")
		qdel(job)
		return FALSE
	user.mind.courier_job = job
	SSeconomy.cyberpunk_contracts["[job.id]"] = job
	addtimer(CALLBACK(job, TYPE_PROC_REF(/datum/cyberpunk_contract, timeout_check)), job.due_time - world.time)
	to_chat(user, span_notice("Заказ №[job.id] · [job.target_text] · 15 мин. [job.description]"))
	return TRUE

/mob/living/carbon/human/cyberpunk_npc/vendor/fixer/proc/personal_offer(mob/living/user)
	var/list/jobs = list()
	var/list/rewards = list()
	var/list/info = list("jobs" = jobs, "rewards" = rewards)
	if(!user.mind || user.mind.current != user)
		return info
	var/datum/cyberpunk_contract/fixer/job = user.mind.courier_job
	if(job?.status == CYBERPUNK_CONTRACT_ACCEPTED && job.is_contractor(user))
		info["id"] = job.id
		info["title"] = job.title
		info["description"] = job.description
		info["payment"] = job.payment
		info["destination"] = job.target_text
		info["remaining"] = max(0, CEILING((job.due_time - world.time) / (1 MINUTES), 1))
		info["local"] = job.at_counter(src)
	for(var/route in assignments)
		var/datum/cyberpunk_contract/fixer/assignment = assignments[route]
		var/datum/cyberpunk_contract/fixer/done = LAZYACCESS(user.mind.fixer_completed, assignment)
		var/obj/item/product = initial(assignment.paid_item)
		if(done)
			if(!done.purchased && done.is_contractor(user) && done.at_counter(src))
				rewards += list(list("id" = done.id, "reward" = initial(product.name), "price" = done.price))
		else if(!info["id"])
			var/mob/living/carbon/human/cyberpunk_npc/vendor/destination = initial(assignment.recipient_type)
			jobs += list(list("route" = route, "title" = initial(assignment.title), "description" = initial(assignment.description), "payment" = initial(assignment.payment), "destination" = initial(destination.cyberpunk_vendor_profile), "reward" = initial(product.name), "price" = initial(assignment.price)))
	return info
