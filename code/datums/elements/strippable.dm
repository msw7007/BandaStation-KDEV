/// An element for atoms that, when dragged and dropped onto a mob, opens a strip panel.
/datum/element/strippable
	element_flags = ELEMENT_BESPOKE | ELEMENT_DETACH_ON_HOST_DESTROY
	argument_hash_start_idx = 2

	/// An assoc list of keys to /datum/strippable_item
	var/list/items

	/// A proc path that returns TRUE/FALSE if we should show the strip panel for this entity.
	/// If it does not exist, the strip menu will always show.
	/// Will be called with (mob/user).
	var/should_strip_proc_path

	/// An existing strip menus
	var/list/strip_menus

/datum/element/strippable/Attach(datum/target, list/items = list(), should_strip_proc_path)
	. = ..()
	if (!isatom(target))
		return ELEMENT_INCOMPATIBLE

	RegisterSignal(target, COMSIG_MOUSEDROP_ONTO, PROC_REF(mouse_drop_onto))

	src.items = items
	src.should_strip_proc_path = should_strip_proc_path

/datum/element/strippable/Detach(datum/source)
	. = ..()

	UnregisterSignal(source, COMSIG_MOUSEDROP_ONTO)

	if (!isnull(strip_menus))
		qdel(strip_menus[source])
		strip_menus -= source

/datum/element/strippable/proc/mouse_drop_onto(datum/source, atom/over, mob/user)
	SIGNAL_HANDLER

	if (user == source)
		return
	if (over != user)
		return
	if(!user.can_perform_action(source, FORBID_TELEKINESIS_REACH | ALLOW_RESTING))
		return

	// Snowflake for cyborgs and bots buckling people by dragging them onto them, unless in combat mode.
	if(iscyborg(user) || isbot(user))
		var/mob/living/bot_user = user
		if (!bot_user.combat_mode)
			return
	// Snowflake for xeno consumption code
	if (isalienadult(user))
		var/mob/living/carbon/alien/adult/alien = user
		if (alien.grab_state == GRAB_AGGRESSIVE && alien.pulling == source)
			return

	if (!isnull(should_strip_proc_path) && !call(source, should_strip_proc_path)(user))
		return

	// Snowflake for mob scooping
	if (isliving(source))
		var/mob/living/mob = source
		if (mob.can_be_held && (user.grab_state == GRAB_AGGRESSIVE) && (user.pulling == source))
			return

	var/datum/strip_menu/strip_menu = LAZYACCESS(strip_menus, source)

	if (isnull(strip_menu))
		strip_menu = new(source, src)
		LAZYSET(strip_menus, source, strip_menu)

	INVOKE_ASYNC(strip_menu, TYPE_PROC_REF(/datum/, ui_interact), user)
	return COMPONENT_CANCEL_MOUSEDROP_ONTO

/// A representation of an item that can be stripped down
/datum/strippable_item
	/// The STRIPPABLE_ITEM_* key
	var/key

	/// Should we give feedback messages?
	var/show_visible_message = TRUE

/datum/strippable_item/proc/get_inventory_slot()
	return NONE

/// Items that can be removed without using or training Theft.
/proc/is_cyberpunk_theft_exempt(obj/item/item)
	var/static/list/exempt_types = typecacheof(/obj/item/cigarette) - typecacheof(list(/obj/item/cigarette/cigar, /obj/item/cigarette/pipe))
	return is_type_in_typecache(item, exempt_types)

/datum/strippable_item/proc/should_hide_theft_notice(atom/source, mob/user)
	if(!isliving(user) || is_cyberpunk_theft_exempt(get_item(source)))
		return FALSE
	var/mob/living/living_user = user
	var/theft_level = living_user.get_cyberpunk_theft_search_level()
	if(theft_level <= 0)
		return FALSE
	var/slot = get_inventory_slot()
	if(slot & (ITEM_SLOT_LPOCKET|ITEM_SLOT_RPOCKET|ITEM_SLOT_BELT|ITEM_SLOT_EARS|ITEM_SLOT_ID))
		return theft_level >= 1
	if(slot & (ITEM_SLOT_OCLOTHING|ITEM_SLOT_NECK))
		return theft_level >= 2
	if(slot & (ITEM_SLOT_BACK|ITEM_SLOT_MASK|ITEM_SLOT_EYES|ITEM_SLOT_HEAD))
		return theft_level >= 3
	return FALSE

/datum/strippable_item/proc/get_visible_storage_contents(atom/source, mob/user, obj/item/item)
	if(!item?.atom_storage || !isliving(user))
		return null
	var/mob/living/living_user = user
	var/theft_level = living_user.get_cyberpunk_theft_search_level()
	var/slot = get_inventory_slot()
	if(slot & ITEM_SLOT_BELT)
		if(theft_level < 1)
			return null
	else if(slot & (ITEM_SLOT_OCLOTHING|ITEM_SLOT_SUITSTORE))
		if(theft_level < 2)
			return null
	else if(slot & ITEM_SLOT_BACK)
		if(theft_level < 3)
			return null
	else
		return null

	var/list/storage_contents = list()
	for(var/obj/item/stored_item as anything in item.atom_storage.return_inv(recursive = FALSE))
		storage_contents += stored_item.name
	if(!length(storage_contents))
		return list("Empty")
	return storage_contents

/// Gets the item from the given source.
/datum/strippable_item/proc/get_item(atom/source)

/// Tries to equip the item onto the given source.
/// Returns TRUE/FALSE depending on if it is allowed.
/// This should be used for checking if an item CAN be equipped.
/// It should not perform the equipping itself.
/datum/strippable_item/proc/try_equip(atom/source, obj/item/equipping, mob/user)
	if(SEND_SIGNAL(user, COMSIG_TRY_STRIP, source, equipping) & COMPONENT_CANT_STRIP)
		return FALSE
	if(SEND_SIGNAL(source, COMSIG_BEING_STRIPPED, user, equipping) & COMPONENT_CANT_STRIP)
		return FALSE

	if (HAS_TRAIT(equipping, TRAIT_NODROP))
		to_chat(user, span_warning("Вы не можете экипировать [equipping.declent_ru(ACCUSATIVE)] на [source.declent_ru(ACCUSATIVE)], предмет застрял на вашей руке!"))
		return FALSE

	if (equipping.item_flags & ABSTRACT)
		return FALSE //I don't know a sane-sounding feedback message for trying to put a slap into someone's hand

	return TRUE

/// Start the equipping process. This is the proc you should yield in.
/// Returns TRUE/FALSE depending on if it is allowed.
/datum/strippable_item/proc/start_equip(atom/source, obj/item/equipping, mob/user)

	equipping.item_start_equip(source, equipping, user, show_visible_message)
	return TRUE

/// The proc that places the item on the source. This should not yield.
/datum/strippable_item/proc/finish_equip(atom/source, obj/item/equipping, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

/// Tries to unequip the item from the given source.
/// Returns TRUE/FALSE depending on if it is allowed.
/// This should be used for checking if it CAN be unequipped.
/// It should not perform the unequipping itself.
/datum/strippable_item/proc/try_unequip(atom/source, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	var/obj/item/item = get_item(source)
	if (isnull(item))
		return FALSE

	if (ismob(source))
		if(SEND_SIGNAL(user, COMSIG_TRY_STRIP, source, item) & COMPONENT_CANT_STRIP)
			return FALSE
		if(SEND_SIGNAL(source, COMSIG_BEING_STRIPPED, user, item) & COMPONENT_CANT_STRIP)
			return FALSE
		var/mob/mob_source = source
		if (!item.canStrip(user, mob_source))
			return FALSE

	return TRUE

/// Start the unequipping process. This is the proc you should yield in.
/// Returns TRUE/FALSE depending on if it is allowed.
/datum/strippable_item/proc/start_unequip(atom/source, mob/user)
	var/obj/item/item = get_item(source)
	if (isnull(item))
		return FALSE

	if (HAS_TRAIT(item, TRAIT_NO_STRIP))
		return FALSE

	if(!should_hide_theft_notice(source, user)) source.visible_message(
		span_warning("[capitalize(user.declent_ru(NOMINATIVE))] пытается снять [item.declent_ru(ACCUSATIVE)] у [source.declent_ru(GENITIVE)]."),
		span_userdanger("[capitalize(user.declent_ru(NOMINATIVE))] пытается снять [item.ru_p_yours(ACCUSATIVE)] [item.declent_ru(ACCUSATIVE)]."),
		blind_message = span_hear("Вы слышите шорох."),
		ignored_mobs = user,
	)

	to_chat(user, span_danger("Вы пытаетесь снять [item.declent_ru(ACCUSATIVE)] у [source.declent_ru(GENITIVE)]..."))
	user.log_message("is stripping [key_name(source)] of [item].", LOG_ATTACK, color="red")
	source.log_message("is being stripped of [item] by [key_name(user)].", LOG_VICTIM, color="orange", log_globally=FALSE)
	item.add_fingerprint(src)

	if(ishuman(source))
		var/mob/living/carbon/human/victim_human = source
		if(victim_human.key && !victim_human.client && !is_cyberpunk_theft_exempt(item)) // AKA braindead
			if(victim_human.stat <= SOFT_CRIT && LAZYLEN(victim_human.afk_thefts) <= AFK_THEFT_MAX_MESSAGES)
				var/list/new_entry = list(list(user.name, "пытался снять [item.ru_p_yours(ACCUSATIVE)] [item.declent_ru(ACCUSATIVE)]", world.time))
				LAZYADD(victim_human.afk_thefts, new_entry)

		else if(victim_human.is_blind())
			to_chat(source, span_userdanger("Вы чувствуете, как кто-то шарится с вашими вещами."))

	return TRUE

/// The proc that unequips the item from the source. This should not yield.
/datum/strippable_item/proc/finish_unequip(atom/source, mob/user)

/// Returns a STRIPPABLE_OBSCURING_* define to report on whether or not this is obscured.
/datum/strippable_item/proc/get_obscuring(atom/source, mob/user)
	SHOULD_NOT_SLEEP(TRUE)
	return STRIPPABLE_OBSCURING_NONE

/**
 * Returns a list of alternate actions that can be performed on this strippable_item.
 * All string keys in the list must be inside tgui\packages\tgui\interfaces\StripMenu.tsx
 * You can also return null if there are no alternate actions.
 */
/datum/strippable_item/proc/get_alternate_actions(atom/source, mob/user, obj/item/item)
	RETURN_TYPE(/list)
	SHOULD_CALL_PARENT(TRUE)

	var/list/alt_actions = list()
	if(item)
		SEND_SIGNAL(item, COMSIG_ITEM_GET_STRIPPABLE_ALT_ACTIONS, source, user, alt_actions)
	return alt_actions

/**
 * Performs an alternate action on this strippable_item.
 * - source: The source of the action.
 * - user: The user performing the action.
 * - action_key: The key of the alternate action to perform.
 * Returns FALSE if unable to perform the action; whether it be due to the signal or some other factor.
 */
/datum/strippable_item/proc/perform_alternate_action(atom/source, mob/user, action_key, obj/item/item)
	SHOULD_CALL_PARENT(TRUE)
	if(item && SEND_SIGNAL(item, COMSIG_ITEM_STRIPPABLE_ALT_ACTION, source, user, action_key) & COMPONENT_ALT_ACTION_DONE)
		return FALSE
	return TRUE

/// Returns whether or not this item should show.
/datum/strippable_item/proc/should_show(atom/source, mob/user)
	return TRUE

/// A preset for equipping items onto mob slots
/datum/strippable_item/mob_item_slot
	/// The ITEM_SLOT_* to equip to.
	var/item_slot

/datum/strippable_item/mob_item_slot/get_inventory_slot()
	return item_slot

/datum/strippable_item/mob_item_slot/get_item(atom/source)
	if (!ismob(source))
		return null

	var/mob/mob_source = source
	return mob_source.get_item_by_slot(item_slot)

/datum/strippable_item/mob_item_slot/try_equip(atom/source, obj/item/equipping, mob/user)
	. = ..()
	if (!.)
		return

	if (!ismob(source))
		return FALSE

	if (!equipping.mob_can_equip(source, item_slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		to_chat(user, span_warning("[capitalize(equipping.declent_ru(NOMINATIVE))] не подходит сюда!"))
		return FALSE

	return TRUE

/datum/strippable_item/mob_item_slot/try_unequip(atom/source, mob/user)
	. = ..()
	if(!.)
		return
	if(!isliving(source) || !isliving(user) || source == user)
		return TRUE
	var/obj/item/item = get_item(source)
	if(is_cyberpunk_theft_exempt(item))
		return TRUE
	var/mob/living/living_source = source
	if(living_source.stat != CONSCIOUS || living_source.body_position == LYING_DOWN || living_source.IsSleeping() || living_source.IsUnconscious())
		return TRUE

	var/required_level = 0
	if(item_slot & (ITEM_SLOT_GLOVES|ITEM_SLOT_FEET|ITEM_SLOT_BELT))
		required_level = 1
	else if(item_slot & (ITEM_SLOT_OCLOTHING|ITEM_SLOT_BRACERS|ITEM_SLOT_SHOULDER_LEFT|ITEM_SLOT_SHOULDER_RIGHT))
		required_level = 2
	else if(item_slot & (ITEM_SLOT_BACK|ITEM_SLOT_MASK|ITEM_SLOT_EYES|ITEM_SLOT_HEAD))
		required_level = 3
	if(required_level <= 0)
		return TRUE

	var/mob/living/living_user = user
	if(living_user.get_cyberpunk_theft_protected_level() >= required_level)
		return TRUE

	to_chat(user, span_warning("You are not skilled enough to steal [item] from an alert target."))
	return FALSE

/datum/strippable_item/mob_item_slot/start_equip(atom/source, obj/item/equipping, mob/user)
	. = ..()
	if (!.)
		return

	if (!ismob(source))
		return FALSE

	if (!do_after(user, get_equip_delay(equipping), source))
		return FALSE

	if (!equipping.mob_can_equip(source, item_slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		return FALSE

	if (!user.temporarilyRemoveItemFromInventory(equipping))
		return FALSE

	return TRUE

/datum/strippable_item/mob_item_slot/finish_equip(atom/source, obj/item/equipping, mob/user)
	if (!ismob(source))
		return FALSE

	var/mob/mob_source = source
	mob_source.equip_to_slot(equipping, item_slot)

	return finish_equip_mob(equipping, source, user)

/datum/strippable_item/mob_item_slot/get_obscuring(atom/source, mob/user)
	if (!iscarbon(source))
		return STRIPPABLE_OBSCURING_NONE

	var/mob/living/carbon/carbon_source = source
	if (hidden_slots_to_inventory_slots(carbon_source.obscured_slots) & item_slot)
		return STRIPPABLE_OBSCURING_COMPLETELY

	if (hidden_slots_to_inventory_slots(carbon_source.covered_slots) & item_slot)
		return STRIPPABLE_OBSCURING_INACCESSIBLE

	return STRIPPABLE_OBSCURING_NONE

/datum/strippable_item/mob_item_slot/start_unequip(atom/source, mob/user)
	. = ..()
	if (!.)
		return

	var/hidden_strip = should_hide_theft_notice(source, user)
	var/mob/living/living_source = source
	var/obj/item/item = get_item(source)
	if(!is_cyberpunk_theft_exempt(item) && istype(living_source) && !living_source.in_code_fov(user, ignore_self = TRUE))
		hidden_strip = TRUE

	return start_unequip_mob(item, source, user, hidden = hidden_strip)

/datum/strippable_item/mob_item_slot/finish_unequip(atom/source, mob/user)
	var/obj/item/item = get_item(source)
	if (isnull(item))
		return FALSE

	if (!ismob(source))
		return FALSE

	return finish_unequip_mob(item, source, user)

/// Returns the delay of equipping this item to a mob
/datum/strippable_item/mob_item_slot/proc/get_equip_delay(obj/item/equipping)
	return equipping.equip_delay_other

/// A utility function for `/datum/strippable_item`s to finish equipping an item to a mob.
/proc/finish_equip_mob(obj/item/item, mob/source, mob/user)
	user.log_message("has put [item] on [key_name(source)].", LOG_ATTACK, color="red")
	source.log_message("had [item] put on them by [key_name(user)].", LOG_VICTIM, color="orange", log_globally=FALSE)

/// A utility function for `/datum/strippable_item`s to start unequipping an item from a mob.
/proc/start_unequip_mob(obj/item/item, mob/source, mob/user, strip_delay, hidden = FALSE)
	var/final_strip_delay = strip_delay || item.strip_delay
	var/timed_action_flags = istype(item, /obj/item/mod/control) ? DO_AFTER_DEFER_STAMINA_COST : NONE
	if(isliving(user) && !is_cyberpunk_theft_exempt(item))
		var/mob/living/living_user = user
		var/theft_speed_bonus = living_user.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 4)
		if(theft_speed_bonus > 0)
			final_strip_delay *= max(0.1, 1 - theft_speed_bonus * 0.01)
		if(living_user.roll_cyberpunk_theft_moving_success())
			timed_action_flags |= IGNORE_USER_LOC_CHANGE
		var/hidden_chance = living_user.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 2) + living_user.get_cyberpunk_skill_perk_bonus(SKILL_THEFT, 3)
		if(hidden_chance > 0 && prob(min(hidden_chance, 95)))
			hidden = TRUE
	if (!do_after(user, final_strip_delay, source, timed_action_flags = timed_action_flags, interaction_key = REF(item), hidden = hidden))
		return FALSE

	return TRUE

/// A utility function for `/datum/strippable_item`s to finish unequipping an item from a mob.
/proc/finish_unequip_mob(obj/item/item, mob/source, mob/user)
	if (!item.doStrip(user, source))
		return FALSE
	if(isliving(user) && !is_cyberpunk_theft_exempt(item))
		var/mob/living/living_user = user
		living_user.reward_character_check_experience(SKILL_THEFT, max(1, item.w_class || 1), FALSE, 1)
		if(living_user.has_character_giga_perk(ATTRIBUTE_CHARISMA) && prob(living_user.get_character_skill_level(SKILL_THEFT) * 20))
			living_user.apply_cyberpunk_evasion_invisibility(5 SECONDS)
			to_chat(living_user, span_notice("You vanish into the crowd after the theft."))

	user.log_message("has stripped [key_name(source)] of [item].", LOG_ATTACK, color="red")
	source.log_message("has been stripped of [item] by [key_name(user)].", LOG_VICTIM, color="orange", log_globally=FALSE)

/// A representation of the stripping UI
/datum/strip_menu
	/// The owner who has the element /datum/element/strippable
	var/atom/movable/owner

	/// The strippable element itself
	var/datum/element/strippable/strippable

	/// A lazy list of user mobs to a list of strip menu keys that they're interacting with
	var/list/interactions

/datum/strip_menu/New(atom/movable/owner, datum/element/strippable/strippable)
	. = ..()
	src.owner = owner
	src.strippable = strippable

/datum/strip_menu/Destroy()
	owner = null
	strippable = null

	return ..()

/datum/strip_menu/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if (!ui)
		ui = new(user, src, "StripMenu")
		ui.open()

/datum/strip_menu/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/simple/inventory),
	)

/datum/strip_menu/ui_data(mob/user)
	var/list/data = list()

	var/list/items = list()

	for (var/strippable_key in strippable.items)
		var/datum/strippable_item/item_data = strippable.items[strippable_key]

		if (!item_data.should_show(owner, user))
			continue

		var/list/result

		if(strippable_key in LAZYACCESS(interactions, user))
			LAZYSET(result, "interacting", TRUE)

		var/obscuring = item_data.get_obscuring(owner, user)
		LAZYSET(result, "obscured", obscuring)
		if (obscuring != STRIPPABLE_OBSCURING_NONE && obscuring != STRIPPABLE_OBSCURING_INACCESSIBLE)
			items[strippable_key] = result
			continue

		var/obj/item/item = item_data.get_item(owner)
		if (isnull(item) || (HAS_TRAIT(item, TRAIT_NO_STRIP) || HAS_TRAIT(item, TRAIT_EXAMINE_SKIP)))
			items[strippable_key] = result
			continue

		LAZYINITLIST(result)

		result["icon"] = icon2base64(icon(item.icon, item.icon_state, frame = 1))
		result["name"] = item.name
		result["contents"] = item_data.get_visible_storage_contents(owner, user, item)
		result["alternate"] = item_data.get_alternate_actions(owner, user, item)
		list_clear_nulls(result["alternate"])
		var/static/list/already_cried = list()
		if(length(result["alternate"]) > 3 && !(type in already_cried))
			stack_trace("Too many alternate actions for [type]! Only three are supported at the moment! This will look bad!")
			already_cried += type

		items[strippable_key] = result

	data["items"] = items

	// While most `\the`s are implicit, this one is not.
	// In this case, `\The` would otherwise be used.
	// This doesn't match with what it's used for, which is to say "Stripping the alien drone",
	// as opposed to "Stripping The alien drone".
	// Human names will still show without "the", as they are proper nouns.
	data["name"] = "\the [owner]"

	return data

/datum/strip_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if (.)
		return

	. = TRUE

	var/mob/user = usr

	switch (action)
		if ("use")
			var/key = params["key"]
			var/datum/strippable_item/strippable_item = strippable.items[key]

			if (isnull(strippable_item))
				return

			if (!strippable_item.should_show(owner, user))
				return

			var/obscured = strippable_item.get_obscuring(owner, user)
			if (obscured == STRIPPABLE_OBSCURING_COMPLETELY || obscured == STRIPPABLE_OBSCURING_INACCESSIBLE)
				return

			var/item = strippable_item.get_item(owner)
			if (isnull(item))
				var/obj/item/held_item = user.get_active_held_item()
				if (isnull(held_item))
					return

				if (strippable_item.try_equip(owner, held_item, user))
					LAZYORASSOCLIST(interactions, user, key)

					// Yielding call
					var/should_finish = strippable_item.start_equip(owner, held_item, user)

					LAZYREMOVEASSOC(interactions, user, key)

					if (!should_finish)
						return

					if (QDELETED(src) || QDELETED(owner))
						return

					// They equipped an item in the meantime
					if (!isnull(strippable_item.get_item(owner)))
						user.put_in_hands(held_item)
						return

					if (!user.Adjacent(owner))
						user.put_in_hands(held_item)
						return

					strippable_item.finish_equip(owner, held_item, user)
			else if (strippable_item.try_unequip(owner, user))
				LAZYORASSOCLIST(interactions, user, key)

				var/should_unequip = strippable_item.start_unequip(owner, user)

				LAZYREMOVEASSOC(interactions, user, key)

				// Yielding call
				if (!should_unequip)
					return

				if (QDELETED(src) || QDELETED(owner))
					return

				// They changed the item in the meantime
				if (strippable_item.get_item(owner) != item)
					return

				if (!user.Adjacent(owner))
					return

				strippable_item.finish_unequip(owner, user)
		if ("alt")
			var/key = params["key"]
			var/alt_action = params["alternate_action"]
			var/datum/strippable_item/strippable_item = strippable.items[key]

			if (isnull(strippable_item))
				return

			if (!strippable_item.should_show(owner, user))
				return

			var/obscured = strippable_item.get_obscuring(owner, user)
			if (obscured == STRIPPABLE_OBSCURING_COMPLETELY || obscured == STRIPPABLE_OBSCURING_INACCESSIBLE)
				return

			var/item = strippable_item.get_item(owner)

			if (!(alt_action in strippable_item.get_alternate_actions(owner, user, item)))
				return

			LAZYORASSOCLIST(interactions, user, key)

			// Potentially yielding
			strippable_item.perform_alternate_action(owner, user, alt_action, item)

			LAZYREMOVEASSOC(interactions, user, key)

/datum/strip_menu/ui_host(mob/user)
	return owner

/datum/strip_menu/ui_state(mob/user)
	return GLOB.always_state

/datum/strip_menu/ui_status(mob/user, datum/ui_state/state)
	return min(
		ui_status_only_living(user, owner),
		ui_status_user_has_free_hands(user, owner),
		ui_status_user_is_adjacent(user, owner, allow_tk = FALSE),
		HAS_TRAIT(user, TRAIT_CAN_STRIP) ? UI_INTERACTIVE : UI_UPDATE,
		max(
			ui_status_user_is_conscious_and_lying_down(user),
			ui_status_user_is_abled(user, owner),
		),
	)

/// Creates an assoc list of keys to /datum/strippable_item
/proc/create_strippable_list(types)
	var/list/strippable_items = list()

	for (var/strippable_type in types)
		var/datum/strippable_item/strippable_item = new strippable_type
		strippable_items[strippable_item.key] = strippable_item

	return strippable_items
