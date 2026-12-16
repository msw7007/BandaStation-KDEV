/obj/item/climbing_hook
	name = "climbing hook"
	desc = "Standard hook with rope to scale up holes. The rope is of average quality, but due to your weight amongst other factors, may not withstand extreme use."
	icon = 'icons/obj/mining.dmi'
	icon_state = "climbingrope"
	inhand_icon_state = "crowbar_brass"
	lefthand_file = 'icons/mob/inhands/equipment/tools_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/tools_righthand.dmi'
	force = 5
	throwforce = 10
	reach = 2
	throw_range = 4
	w_class = WEIGHT_CLASS_NORMAL
	attack_verb_continuous = list("whacks", "flails", "bludgeons")
	attack_verb_simple = list("whack", "flail", "bludgeon")
	resistance_flags = FLAMMABLE
	w_class = WEIGHT_CLASS_SMALL
	///climb time
	var/climb_time = 2.5 SECONDS

/obj/item/climbing_hook/examine(mob/user)
	. = ..()
	var/list/look_binds = user.client?.prefs.key_bindings["look up"]
	var/key_hint = length(look_binds) ? " или удерживайте <b>[look_binds.Join(" / ")]</b>" : ""
	. += span_notice("Чтобы посмотреть вверх, нажмите ПКМ по стрелке вверх[key_hint]. Кликните крюком по твёрдой поверхности у края проёма.")
	. += span_notice("В шахте Старлайт можно просто встать под краем провала и активировать крюк в руке.")

/obj/item/climbing_hook/attack_self(mob/living/user, modifiers)
	var/turf/open/chasm/starlight_mine/opening = get_step_multiz(user, UP)
	if(!istype(opening))
		return ..()
	var/turf/landing = get_step(opening, user.dir)
	if(!target_blocked(landing, opening))
		return ranged_interact_with_atom(landing, user, modifiers)
	for(var/direction in GLOB.cardinals)
		landing = get_step(opening, direction)
		if(!target_blocked(landing, opening))
			return ranged_interact_with_atom(landing, user, modifiers)
	balloon_alert(user, HAS_TRAIT(opening, TRAIT_CHASM_STOPPED) ? "провал перекрыт" : "встаньте под краем провала")
	return ITEM_INTERACT_BLOCKING

/obj/item/climbing_hook/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(HAS_TRAIT(interacting_with, TRAIT_COMBAT_MODE_SKIP_INTERACTION))
		return NONE
	return ranged_interact_with_atom(interacting_with, user, modifiers)

/obj/item/climbing_hook/ranged_interact_with_atom(turf/open/interacting_with, mob/living/user, list/modifiers)
	interacting_with = get_turf(interacting_with)
	if(interacting_with.z == user.z)
		return NONE
	if(!istype(interacting_with) || !isturf(user.loc)) //better safe than sorry
		return ITEM_INTERACT_BLOCKING

	var/turf/user_turf = get_turf(user)
	var/turf/trans_vertical = interacting_with.z > user.z ? GET_TURF_ABOVE(user_turf) : GET_TURF_ABOVE(interacting_with)
	if(target_blocked(interacting_with, trans_vertical))
		balloon_alert(user, "cant get there!")
		return ITEM_INTERACT_BLOCKING
	if(get_dist(interacting_with, trans_vertical) > reach - 1) //is our rope long enough?
		balloon_alert(user, "too far!")
		return ITEM_INTERACT_BLOCKING

	var/away_dir = get_dir(trans_vertical, interacting_with)
	user.visible_message(span_notice("[user] begins climbing [interacting_with.z > user.z ? "up" : "down"] with [src]."), span_notice("You get to work on properly hooking [src] and going [interacting_with.z > user.z ? "up" : "down"]."))
	playsound(interacting_with, 'sound/effects/pickaxe/picaxe1.ogg', 50) //plays twice so people above and below can hear
	playsound(user_turf, 'sound/effects/pickaxe/picaxe1.ogg', 50)
	var/list/effects = list(new /obj/effect/temp_visual/climbing_hook(interacting_with, away_dir), new /obj/effect/temp_visual/climbing_hook(user_turf, away_dir))

	// Our climbers athletics ability
	var/fitness_level = user.mind?.get_skill_level(/datum/skill/athletics)

	// Misc bonuses to the climb speed.
	var/misc_multiplier = get_cp13_grip_climb_multiplier(user)

	var/obj/item/organ/cyberimp/chest/spine/potential_spine = user.get_cyberpunk_spine_implant(1)
	if(istype(potential_spine))
		misc_multiplier *= potential_spine.athletics_boost_multiplier

	var/final_climb_time = (climb_time - fitness_level) * misc_multiplier

	if(do_after(user, final_climb_time, interacting_with) && !target_blocked(interacting_with, trans_vertical))
		if(user.looking_vertically)
			user.end_look()
		user.forceMove(interacting_with)
		user.mind?.adjust_experience(/datum/skill/athletics, round((ATHLETICS_SKILL_MISC_EXP)/(fitness_level || 1), 1)) //get some experience for our trouble, especially since this costs us a climbing rope use

	QDEL_LIST(effects)
	return ITEM_INTERACT_SUCCESS

// didnt want to mess up is_blocked_turf_ignore_climbable
/// checks if our target is blocked, also checks for border objects facing the above turf and climbable stuff
/obj/item/climbing_hook/proc/target_blocked(turf/target, turf/trans_vertical)
	if(!target || !trans_vertical || target.density || (isopenspaceturf(target) && target.zPassOut(DOWN)))
		return TRUE
	// These chasms remain dense to keep pathfinding out. The chasm component handles the actual fall.
	if(istype(trans_vertical, /turf/open/chasm/starlight_mine))
		if(HAS_TRAIT(trans_vertical, TRAIT_CHASM_STOPPED))
			return TRUE
	else if(!trans_vertical.zPassOut(DOWN) || trans_vertical.density)
		return TRUE

	for(var/atom/movable/atom_content as anything in target.contents)
		if(isliving(atom_content))
			continue
		if(HAS_TRAIT(atom_content, TRAIT_CLIMBABLE))
			continue
		if((atom_content.flags_1 & ON_BORDER_1) && atom_content.dir != get_dir(target, trans_vertical)) //if the border object is facing the hole then it is blocking us, likely
			continue
		if(atom_content.density)
			return TRUE
	return FALSE

/obj/item/climbing_hook/emergency
	name = "emergency climbing hook"
	desc = "An emergency climbing hook to scale up holes."
	climb_time = 4 SECONDS

/obj/item/climbing_hook/syndicate
	name = "suspicious climbing hook"
	desc = "REALLY suspicious climbing hook to scale up holes. The hook has a syndicate logo engraved on it, and the rope has sinister mechanical mechanisms to assist with climbing away from nefarious activities."
	icon_state = "climbingrope_s"
	climb_time = 0.75 SECONDS

/obj/item/climbing_hook/infinite //debug stuff
	name = "infinite climbing hook"
	desc = "A plasteel hook, with rope. Upon closer inspection, the rope appears to be made out of plasteel woven into regular rope, amongst many other reinforcements."
	climb_time = 0.1 SECONDS

/obj/effect/temp_visual/climbing_hook
	icon = 'icons/mob/silicon/aibots.dmi'
	icon_state = "path_indicator"
	layer = BELOW_MOB_LAYER
	plane = GAME_PLANE
	duration = 4 SECONDS

/obj/effect/temp_visual/climbing_hook/Initialize(mapload, direction)
	. = ..()
	dir = direction
