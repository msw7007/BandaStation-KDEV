/*
	Click code cleanup
	~Sayu
*/

// 1 decisecond click delay (above and beyond mob/next_move)
//This is mainly modified by click code, to modify click delays elsewhere, use next_move and changeNext_move()
/mob/var/next_click = 0

// THESE DO NOT EFFECT THE BASE 1 DECISECOND DELAY OF NEXT_CLICK
/mob/var/next_move_adjust = 0 //Amount to adjust action/click delays by, + or -
/mob/var/next_move_modifier = 1 //Value to multiply action/click delays by


//Delays the mob's next click/action by num deciseconds
// eg: 10-3 = 7 deciseconds of delay
// eg: 10*0.5 = 5 deciseconds of delay
// DOES NOT EFFECT THE BASE 1 DECISECOND DELAY OF NEXT_CLICK

/mob/proc/changeNext_move(num)
	num *= get_cyberpunk_do_after_action_cooldown_multiplier()
	next_move = world.time + ((num+next_move_adjust)*next_move_modifier)

/mob/living/changeNext_move(num)
	num *= get_cyberpunk_do_after_action_cooldown_multiplier()
	var/mod = next_move_modifier
	var/adj = next_move_adjust
	for(var/datum/status_effect/effect as anything in status_effects)
		mod *= effect.nextmove_modifier()
		adj += effect.nextmove_adjust()
	next_move = world.time + ((num + adj)*mod)

/**
 * Before anything else, defer these calls to a per-mobtype handler.  This allows us to
 * remove istype() spaghetti code, but requires the addition of other handler procs to simplify it.
 *
 * Alternately, you could hardcode every mob's variation in a flat [/mob/proc/ClickOn] proc; however,
 * that's a lot of code duplication and is hard to maintain.
 *
 * Note that this proc can be overridden, and is in the case of screen objects.
 */
/atom/Click(location, control, params)
	if(flags_1 & INITIALIZED_1)
		SEND_SIGNAL(src, COMSIG_CLICK, location, control, params, usr)

		usr.ClickOn(src, params)

/atom/DblClick(location,control,params)
	if(flags_1 & INITIALIZED_1)
		usr.DblClickOn(src,params)

/atom/MouseWheel(delta_x,delta_y,location,control,params)
	if(flags_1 & INITIALIZED_1)
		usr.MouseWheelOn(src, delta_x, delta_y, params)

/**
 * Standard mob ClickOn()
 *
 * After that, mostly just check your state, check whether you're holding an item,
 * check whether you're adjacent to the target, then pass off the click to whoever is receiving it.
 *
 * The most common are:
 * * [mob/proc/UnarmedAttack] (atom,adjacent) - used here only when adjacent, with no item in hand; in the case of humans, checks gloves
 * * [atom/proc/attackby] (item,user) - used only when adjacent
 * * [obj/item/proc/afterattack] (atom,user,adjacent,params) - used both ranged and adjacent
 * * [mob/proc/RangedAttack] (atom,modifiers) - used only ranged, only used for tk and laser eyes but could be changed
 */
/mob/proc/ClickOn( atom/A, params )
	if(world.time <= next_click)
		return
	next_click = world.time + 1

	if(isliving(src))
		var/mob/living/living_user = src
		if(living_user.focused_look)
			living_user.focus_look_at(A)
			return

	if(check_click_intercept(params,A) || HAS_TRAIT(src, TRAIT_NO_TRANSFORM))
		return

	var/list/modifiers = params2list(params)
	if(client)
		var/charged_intent = client.consume_cyberpunk_charged_intent(A, modifiers)
		if(charged_intent)
			modifiers["cyberpunk_charged_intent"] = charged_intent
	if(isliving(src))
		var/mob/living/living_user = src
		// Shift+RMB belongs to the client menu. Let the usual Alt+RMB item handler run even in Fight.
		var/obj/item/inspected_item = A
		var/item_alt_action = LAZYACCESS(modifiers, ALT_CLICK) && LAZYACCESS(modifiers, RIGHT_CLICK) && istype(inspected_item) && (inspected_item.has_cyberpunk_technical_report() || (inspected_item.loc == src && istype(inspected_item, /obj/item/storage/backpack)))
		if(!item_alt_action && living_user.combat_mode && LAZYACCESS(modifiers, ALT_CLICK) && !LAZYACCESS(modifiers, SHIFT_CLICK) && !LAZYACCESS(modifiers, CTRL_CLICK) && !LAZYACCESS(modifiers, MIDDLE_CLICK))
			var/click_button = LAZYACCESS(modifiers, BUTTON)
			var/is_secondary_alt_attack = click_button ? (click_button == RIGHT_CLICK) : LAZYACCESS(modifiers, RIGHT_CLICK)
			modifiers[ALT_CLICK] = null
			modifiers["cyberpunk_combat_intent"] = is_secondary_alt_attack ? "stab" : living_user.cyberpunk_combat_intent
			modifiers["cyberpunk_defense_break"] = is_secondary_alt_attack ? "parry" : "dodge"
			var/defense_break_notice = is_secondary_alt_attack ? "Вы готовите хитрый удар, чтобы обойти парирование." : "Вы готовите быстрый удар, чтобы обойти уклонение."
			to_chat(living_user, span_notice(defense_break_notice))
		if(living_user.combat_mode && !LAZYACCESS(modifiers, SHIFT_CLICK) && !LAZYACCESS(modifiers, CTRL_CLICK) && !LAZYACCESS(modifiers, MIDDLE_CLICK) && !LAZYACCESS(modifiers, ALT_CLICK))
			modifiers["cyberpunk_combat_intent"] = LAZYACCESS(modifiers, RIGHT_CLICK) ? "stab" : living_user.cyberpunk_combat_intent
			if(LAZYACCESS(modifiers, "cyberpunk_charged_intent") == "kick" && isliving(A) && Adjacent(A))
				UnarmedAttack(A, TRUE, modifiers)
				return

	if(SEND_SIGNAL(src, COMSIG_MOB_CLICKON, A, modifiers) & COMSIG_MOB_CANCEL_CLICKON)
		return

	if(LAZYACCESS(modifiers, BUTTON4) || LAZYACCESS(modifiers, BUTTON5))
		return

	if(isliving(src) && LAZYACCESS(modifiers, MIDDLE_CLICK))
		var/mob/living/wielder = src
		var/obj/item/gun/held_gun = wielder.cp13_mode_click(A, modifiers)
		if(held_gun)
			INVOKE_ASYNC(held_gun, TYPE_PROC_REF(/obj/item/gun, cp13_select_fire_mode), src)
			return

	// Shift may be held for sprinting while the jump button is armed.
	if(ishuman(src) && LAZYACCESS(modifiers, MIDDLE_CLICK) && !LAZYACCESS(modifiers, CTRL_CLICK) && !LAZYACCESS(modifiers, ALT_CLICK))
		var/atom/movable/screen/cp13_jump/jump_button = hud_used?.screen_objects[HUD_MOB_CP13_JUMP]
		if(jump_button?.try_aimed_jump(A, modifiers))
			return

	// MouseDown/MouseUp already own the action. Do not also grapple or bite on Click.
	if(ishuman(src) && LAZYACCESS(modifiers, MIDDLE_CLICK) && !LAZYACCESS(modifiers, CTRL_CLICK) && !LAZYACCESS(modifiers, ALT_CLICK))
		var/mob/living/carbon/human/user = src
		if(user.cp13_sleight_mode && A != src)
			return

	if(isliving(src) && !(LAZYACCESS(modifiers, SHIFT_CLICK) && LAZYACCESS(modifiers, MIDDLE_CLICK)))
		var/mob/living/living_user = src
		living_user.stop_held_intent_listen()

	if(LAZYACCESS(modifiers, SHIFT_CLICK))
		if(LAZYACCESS(modifiers, MIDDLE_CLICK))
			ShiftMiddleClickOn(A, params)
			return
		if(LAZYACCESS(modifiers, CTRL_CLICK))
			CtrlShiftClickOn(A)
			return
		if (LAZYACCESS(modifiers, ALT_CLICK))
			alt_shift_click_on(A)
			return
		ShiftClickOn(A)
		return
	if(LAZYACCESS(modifiers, ALT_CLICK) && LAZYACCESS(modifiers, MIDDLE_CLICK))
		AltMiddleClickOn(A)
		return
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		if(isliving(src) && isliving(A))
			var/mob/living/living_user = src
			var/mob/living/living_target = A
			if(living_user.try_cyberpunk_grapple_attack(living_target, modifiers))
				return
		if(LAZYACCESS(modifiers, CTRL_CLICK))
			CtrlMiddleClickOn(A)
		else
			MiddleClickOn(A, params)
		return
	if(LAZYACCESS(modifiers, ALT_CLICK)) // alt and alt-gr (rightalt)
		if(LAZYACCESS(modifiers, RIGHT_CLICK))
			AltClickSecondaryOn(A)
		else
			AltClickOn(A)
		return
	if(LAZYACCESS(modifiers, CTRL_CLICK))
		if(LAZYACCESS(modifiers, RIGHT_CLICK))
			CtrlRightClickOn(A)
			return
		CtrlClickOn(A)
		return

	if(INCAPACITATED_IGNORING(src, INCAPABLE_RESTRAINTS|INCAPABLE_STASIS))
		return

	if(isliving(src))
		var/mob/living/living_user = src
		if(living_user.cyberpunk_defensive_action_held)
			living_user.cyberpunk_defensive_action_clicked = TRUE
			living_user.perform_cyberpunk_defensive_action(LAZYACCESS(modifiers, RIGHT_CLICK) ? "parry" : "dodge")
			return

	face_atom(A)

	if(next_move > world.time) // in the year 2000...
		return

	if(!LAZYACCESS(modifiers, "catcher") && A.IsObscured())
		return

	if(HAS_TRAIT(src, TRAIT_HANDS_BLOCKED))
		changeNext_move(CLICK_CD_HANDCUFFED)   //Doing shit in cuffs shall be vey slow
		UnarmedAttack(A, Adjacent(A), modifiers)
		return

	if(throw_mode)
		if(throw_item(A))
			changeNext_move(CLICK_CD_THROW)
		return

	if(isliving(src) && isturf(A) && LAZYACCESS(modifiers, RIGHT_CLICK))
		var/mob/living/living_user = src
		if(living_user.try_cyberpunk_wrestling_launch_click(A))
			return

	if(isliving(src) && LAZYACCESS(modifiers, RIGHT_CLICK))
		var/mob/living/living_user = src
		if(living_user.try_cyberpunk_grapple_furniture_click(A))
			return

	if(isliving(src) && isliving(A) && (LAZYACCESS(modifiers, RIGHT_CLICK) || LAZYACCESS(modifiers, MIDDLE_CLICK) || LAZYACCESS(modifiers, CTRL_CLICK) || (!LAZYACCESS(modifiers, SHIFT_CLICK) && !LAZYACCESS(modifiers, ALT_CLICK))))
		var/mob/living/living_user = src
		var/mob/living/living_target = A
		if(living_user.try_cyberpunk_grapple_attack(living_target, modifiers))
			return

	var/obj/item/W = get_active_held_item()

	if(W == A)
		if(LAZYACCESS(modifiers, RIGHT_CLICK))
			W.attack_self_secondary(src, modifiers)
			update_held_items()
			return
		else
			W.attack_self(src, modifiers)
			update_held_items()
			return

	//These are always reachable.
	//User itself, current loc, and user inventory
	if(A in DirectAccess())
		if(W)
			W.melee_attack_chain(src, A, modifiers)
		else
			if(ismob(A))
				changeNext_move(CLICK_CD_MELEE)

			UnarmedAttack(A, TRUE, modifiers)
		return

	//Can't reach anything else in lockers or other weirdness
	if(!loc.AllowClick())
		return

	// In a storage item with a disassociated storage parent
	var/obj/item/item_atom = A
	if(istype(item_atom))
		if((item_atom.item_flags & IN_STORAGE) && (item_atom.loc.flags_1 & HAS_DISASSOCIATED_STORAGE_1))
			UnarmedAttack(item_atom, TRUE, modifiers)

	//Standard reach turf to turf or reaching inside storage
	if(A.IsReachableBy(src, W?.reach))
		if(W)
			W.melee_attack_chain(src, A, modifiers)
		else
			if(ismob(A))
				changeNext_move(CLICK_CD_MELEE)
			UnarmedAttack(A, TRUE, modifiers)
	else
		if(W)
			A.base_ranged_item_interaction(src, W, modifiers)
		else
			if(LAZYACCESS(modifiers, RIGHT_CLICK))
				ranged_secondary_attack(A, modifiers)
			else
				RangedAttack(A, modifiers)

/// Is the atom obscured by a PREVENT_CLICK_UNDER_1 object above it
/atom/proc/IsObscured()
	SHOULD_BE_PURE(TRUE)
	if(!isturf(loc)) //This only makes sense for things directly on turfs for now
		return FALSE
	var/turf/T = get_turf_pixel(src)
	if(!T)
		return FALSE
	for(var/atom/movable/AM in T)
		if(AM.flags_1 & PREVENT_CLICK_UNDER_1 && AM.density && AM.layer > layer)
			return TRUE
	return FALSE

/turf/IsObscured()
	for(var/item in src)
		var/atom/movable/AM = item
		if(AM.flags_1 & PREVENT_CLICK_UNDER_1)
			return TRUE
	return FALSE

/**
 * Returns TRUE if a movable can "Reach" this atom. This is defined as adjacency
 *
 * Args:
 * * user: The movable trying to reach us.
 * * reacher_range: How far the reacher can reach.
 * * depth: How deep nested inside of an atom contents stack an object can be.
 * * direct_access: Do not override. Used for recursion.
 */
/atom/proc/IsReachableBy(atom/movable/user, reacher_range = 1, depth = INFINITY, direct_access = user.DirectAccess())
	SHOULD_NOT_OVERRIDE(TRUE)

	if(isnull(user))
		return FALSE

	if(src in direct_access)
		return TRUE

	// This is a micro-opt, if any turf ever returns false from IsContainedAtomAccessible, change this.
	if(isturf(loc) || isturf(src))
		if(CheckReachableAdjacency(user, reacher_range))
			return TRUE

	depth--

	if(depth <= 0)
		return FALSE

	if(isnull(loc) || isarea(loc))
		return FALSE
	if(!HAS_TRAIT(src, TRAIT_SKIP_BASIC_REACH_CHECK) && !loc.IsContainedAtomAccessible(src, user))
		return FALSE

	return loc.IsReachableBy(user, reacher_range, depth, direct_access)

/atom/proc/CheckReachableAdjacency(atom/movable/reacher, reacher_range)
	if(reacher.Adjacent(src))
		return TRUE

	if(isliving(reacher))
		var/mob/living/living_reacher = reacher
		if(living_reacher.reach_length > reacher_range)
			reacher_range = living_reacher.reach_length

	return (reacher_range > 1) && RangedReachCheck(reacher, src, reacher_range)

/// Called by IsReachableBy() to check for ranged reaches.
/proc/RangedReachCheck(atom/movable/here, atom/movable/there, reach)
	if(!here || !there)
		return FALSE

	if(reach <= 1)
		return FALSE

	// Prevent infinite loop.
	if(istype(here, /obj/effect/abstract/reach_checker))
		return FALSE

	var/obj/effect/abstract/reach_checker/dummy = new(get_turf(here))
	for(var/i in 1 to reach) //Limit it to that many tries
		var/turf/T = get_step(dummy, get_dir(dummy, there))
		if(there.IsReachableBy(dummy))
			. = TRUE
			break

		if(!dummy.Move(T)) //we're blocked!
			break

	qdel(dummy)

/// Returns TRUE if an atom contained within our contents is reachable.
/atom/proc/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	return TRUE

/atom/movable/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	return !!atom_storage

/atom/proc/DirectAccess()
	return list(src, loc)

/mob/DirectAccess(atom/target)
	return ..() + contents

/mob/living/DirectAccess(atom/target)
	return ..() + get_all_contents()

/atom/proc/AllowClick()
	return FALSE

/turf/AllowClick()
	return TRUE

/proc/CheckToolReach(atom/movable/here, atom/movable/there, reach)
	if(!here || !there)
		return
	var/turf/turf = get_turf(here)
	if(turf.z != there.z)
		return FALSE
	switch(reach)
		if(0)
			return FALSE
		if(1)
			return FALSE //here.Adjacent(there)
		if(2 to INFINITY)
			var/obj/dummy = new(turf)
			dummy.pass_flags |= PASSTABLE
			dummy.SetInvisibility(INVISIBILITY_ABSTRACT)
			for(var/i in 1 to reach) //Limit it to that many tries
				var/turf/T = get_step(dummy, get_dir(dummy, there))
				if(there.IsReachableBy(dummy))
					qdel(dummy)
					return TRUE
				if(!dummy.Move(T)) //we're blocked!
					qdel(dummy)
					return
			qdel(dummy)

/// Default behavior: ignore double clicks (the second click that makes the doubleclick call already calls for a normal click)
/mob/proc/DblClickOn(atom/A, params)
	return


/**
 * UnarmedAttack: The higest level of mob click chain discounting click itself.
 *
 * This handles, just "clicking on something" without an item. It translates
 * into [atom/proc/attack_hand], [atom/proc/attack_animal] etc.
 *
 * Note: proximity_flag here is used to distinguish between normal usage (flag=1),
 * and usage when clicking on things telekinetically (flag=0).  This proc will
 * not be called at ranged except with telekinesis.
 *
 * proximity_flag is not currently passed to attack_hand, and is instead used
 * in human click code to allow glove touches only at melee range.
 *
 * modifiers is a lazy list of click modifiers this attack had,
 * used for figuring out different properties of the click, mostly right vs left and such.
 */

/mob/proc/UnarmedAttack(atom/A, proximity_flag, list/modifiers)
	if(ismob(A))
		changeNext_move(CLICK_CD_MELEE)
	return

/**
 * Ranged unarmed attack:
 *
 * This currently is just a default for all mobs, involving
 * laser eyes and telekinesis.  You could easily add exceptions
 * for things like ranged glove touches, spitting alien acid/neurotoxin,
 * animals lunging, etc.
 */
/mob/proc/RangedAttack(atom/A, modifiers)
	if(SEND_SIGNAL(src, COMSIG_MOB_ATTACK_RANGED, A, modifiers) & COMPONENT_CANCEL_ATTACK_CHAIN)
		return TRUE
	A.RangedAttackOn(src, modifiers)

/**
 * Atom's version of RangedAttack, for when you want to do something when a mob clicks on this with more sanity than just Click()
 */
/atom/proc/RangedAttackOn(mob/attacker, list/modifiers)
	return null

/**
 * Ranged secondary attack
 *
 * If the same conditions are met to trigger RangedAttack but it is
 * instead initialized via a right click, this will trigger instead.
 * Useful for mobs that have their abilities mapped to right click.
 */
/mob/proc/ranged_secondary_attack(atom/target, modifiers)
	if(isliving(src) && isliving(target))
		var/mob/living/living_user = src
		var/mob/living/living_target = target
		if(living_user.try_cyberpunk_grapple_attack(living_target, modifiers))
			return TRUE
	if(isliving(src) && isturf(target))
		var/mob/living/living_user = src
		if(living_user.try_cyberpunk_wrestling_launch_click(target))
			return TRUE
	if(SEND_SIGNAL(src, COMSIG_MOB_ATTACK_RANGED_SECONDARY, target, modifiers) & COMPONENT_CANCEL_ATTACK_CHAIN)
		return TRUE

/**
 * Middle click
 * Mainly used for swapping hands
 */
/mob/proc/MiddleClickOn(atom/A, params)
	. = SEND_SIGNAL(src, COMSIG_MOB_MIDDLECLICKON, A, params)
	if(. & COMSIG_MOB_CANCEL_CLICKON)
		return
	if(iscarbon(src))
		var/mob/living/carbon/biter = src
		if(A == biter.pulling && biter.grab_state >= GRAB_AGGRESSIVE && !biter.incapacitated && !biter.cyberdemon_implants_blocked())
			var/obj/item/organ/cyberimp/mouth/fangs/fangs = biter.get_organ_slot(ORGAN_SLOT_TONGUE, 2)
			if(istype(fangs) && fangs.bite_held_target())
				. |= COMSIG_MOB_CANCEL_CLICKON

/mob/proc/MiddleMouseDownOn(atom/A, params, atom/location = null)
	return SEND_SIGNAL(src, COMSIG_MOB_MIDDLEMOUSEDOWNON, A, params, location)

/// Press and release must not prepare a deck program when the click belongs to the gun.
/mob/living/proc/cp13_mode_click(atom/target, list/modifiers)
	if(LAZYACCESS(modifiers, CTRL_CLICK) || LAZYACCESS(modifiers, ALT_CLICK) || LAZYACCESS(modifiers, SHIFT_CLICK))
		return null
	var/obj/item/gun/weapon = get_active_held_item()
	if(!istype(weapon))
		return null
	if(target != weapon)
		var/atom/movable/screen/inventory/hand/hand = target
		if(!istype(hand) || hand.held_index != active_hand_index)
			return null
	return weapon.cp13_barrel_brand() ? weapon : null

/mob/living/MiddleMouseDownOn(atom/A, params, atom/location = null)
	var/list/modifiers = params2list(params)
	if(cp13_mode_click(A, modifiers))
		return COMSIG_MOB_CANCEL_CLICKON
	if(LAZYACCESS(modifiers, SHIFT_CLICK) && A == src)
		var/atom/movable/screen/cp13_jump/jump_button = hud_used?.screen_objects[HUD_MOB_CP13_JUMP]
		if(!jump_button?.armed)
			prepare_held_intent_listen(A)
			return COMSIG_MOB_CANCEL_CLICKON
	return ..()

/mob/proc/MiddleMouseUpOn(atom/A, params, atom/location = null)
	return SEND_SIGNAL(src, COMSIG_MOB_MIDDLEMOUSEUPON, A, params, location)

/mob/living/MiddleMouseUpOn(atom/A, params, atom/location = null)
	if(!cyberpunk_shift_middle_listen_started && cp13_mode_click(A, params2list(params)))
		return NONE
	if(cyberpunk_shift_middle_listen_started)
		var/turf/current_turf = get_turf(src)
		var/turf/clicked_turf = get_turf(location || A)
		if(current_turf && clicked_turf && clicked_turf != current_turf && get_dist(current_turf, clicked_turf) <= 1)
			clear_held_intent_listen_pending()
			var/look_dir = get_dir(current_turf, clicked_turf)
			if(look_dir)
				setDir(look_dir)
			look_down()
			return COMSIG_MOB_CANCEL_CLICKON
		if(!complete_held_intent_listen())
			if((A == src || clicked_turf == current_turf) && (!clicked_turf || clicked_turf == current_turf))
				look_up()
		return COMSIG_MOB_CANCEL_CLICKON
	return ..()

/**
 * Shift click
 * For most mobs, examine.
 * This is overridden in ai.dm
 */
/mob/proc/ShiftClickOn(atom/A)
	if(mind && client && ishuman(src))
		mind.cp13_mark_subject(A)
	A.ShiftClick(src)
	return

/atom/proc/ShiftClick(mob/user)
	SEND_SIGNAL(src, COMSIG_SHIFT_CLICKED_ON, user)
	var/shiftclick_flags = SEND_SIGNAL(user, COMSIG_CLICK_SHIFT, src)
	if(shiftclick_flags & COMSIG_MOB_CANCEL_CLICKON)
		return
	if(user.client)
		user.examinate(src)

/mob/proc/TurfAdjacent(turf/tile)
	return tile.Adjacent(src)

/mob/proc/ShiftMiddleClickOn(atom/A, params)
	if(isliving(src))
		var/mob/living/living_user = src
		living_user.handle_cyberpunk_shift_secondary_click(A, params)
		return
	src.pointed(A)
	return

/*
	Misc helpers
	face_atom: turns the mob towards what you clicked on
*/

/// Simple helper to face what you clicked on, in case it should be needed in more than one place
/mob/proc/face_atom(atom/atom_to_face)
	if( buckled || stat != CONSCIOUS || !atom_to_face || !x || !y || !atom_to_face.x || !atom_to_face.y )
		return
	var/dx = atom_to_face.x - x
	var/dy = atom_to_face.y - y
	if(!dx && !dy) // Wall items are graphically shifted but on the floor
		if(atom_to_face.pixel_y > 16)
			setDir(NORTH)
		else if(atom_to_face.pixel_y < -16)
			setDir(SOUTH)
		else if(atom_to_face.pixel_x > 16)
			setDir(EAST)
		else if(atom_to_face.pixel_x < -16)
			setDir(WEST)
		return

	if(abs(dx) < abs(dy))
		if(dy > 0)
			setDir(NORTH)
		else
			setDir(SOUTH)
	else
		if(dx > 0)
			setDir(EAST)
		else
			setDir(WEST)

//debug
/atom/movable/screen/proc/scale_to(x1,y1)
	if(!y1)
		y1 = x1
	var/matrix/M = new
	M.Scale(x1,y1)
	transform = M

/atom/movable/screen/click_catcher
	icon = 'icons/hud/screen_gen.dmi'
	icon_state = "catcher"
	plane = CLICKCATCHER_PLANE
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	screen_loc = "CENTER"

#define MAX_SAFE_BYOND_ICON_SCALE_TILES (MAX_SAFE_BYOND_ICON_SCALE_PX / ICON_SIZE_ALL)
#define MAX_SAFE_BYOND_ICON_SCALE_PX (33 * 32) //Not using world.icon_size on purpose. //Ok well I trust you

/atom/movable/screen/click_catcher/proc/UpdateGreed(view_size_x = 15, view_size_y = 15)
	var/icon/newicon = icon('icons/hud/screen_gen.dmi', "catcher")
	var/ox = min(MAX_SAFE_BYOND_ICON_SCALE_TILES, view_size_x)
	var/oy = min(MAX_SAFE_BYOND_ICON_SCALE_TILES, view_size_y)
	var/px = view_size_x * ICON_SIZE_X
	var/py = view_size_y * ICON_SIZE_Y
	var/sx = min(MAX_SAFE_BYOND_ICON_SCALE_PX, px)
	var/sy = min(MAX_SAFE_BYOND_ICON_SCALE_PX, py)
	newicon.Scale(sx, sy)
	icon = newicon
	screen_loc = "CENTER-[(ox-1)*0.5],CENTER-[(oy-1)*0.5]"
	var/matrix/M = new
	M.Scale(px/sx, py/sy)
	transform = M

/atom/movable/screen/click_catcher/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	RegisterSignal(SSmapping, COMSIG_PLANE_OFFSET_INCREASE, PROC_REF(offset_increased))
	offset_increased(SSmapping, 0, SSmapping.max_plane_offset)

// Draw to the lowest plane level offered
/atom/movable/screen/click_catcher/proc/offset_increased(datum/source, old_offset, new_offset)
	SIGNAL_HANDLER
	SET_PLANE_W_SCALAR(src, initial(plane), new_offset)

/atom/movable/screen/click_catcher/Click(location, control, params)
	var/list/modifiers = params2list(params)
	var/turf/click_turf = parse_caught_click_modifiers(modifiers, get_turf(usr.client ? usr.client.eye : usr), usr.client)
	if (click_turf)
		modifiers["catcher"] = TRUE
		click_turf.Click(click_turf, control, list2params(modifiers))
	. = 1

/// MouseWheelOn
/mob/proc/MouseWheelOn(atom/A, delta_x, delta_y, params)
	if(isliving(src))
		var/mob/living/living_user = src
		if(living_user.combat_mode)
			living_user.cycle_cyberpunk_combat_intent()
			return
	SEND_SIGNAL(src, COMSIG_MOUSE_SCROLL_ON, A, delta_x, delta_y, params)

/mob/dead/observer/MouseWheelOn(atom/A, delta_x, delta_y, params)
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, SHIFT_CLICK))
		var/view = 0
		if(delta_y > 0)
			view = -1
		else
			view = 1
		add_view_range(view)

/mob/proc/check_click_intercept(params,A)
	//Client level intercept
	if(client?.click_intercept)
		if(call(client.click_intercept, "InterceptClickOn")(src, params, A))
			return TRUE

	//Mob level intercept
	if(click_intercept)
		if(call(click_intercept, "InterceptClickOn")(src, params, A))
			return TRUE

	return FALSE

#undef MAX_SAFE_BYOND_ICON_SCALE_TILES
#undef MAX_SAFE_BYOND_ICON_SCALE_PX
