
/**
 * Used to return a list of equipped items on a human mob; does not by default include held items, see include_flags
 *
 * Argument(s):
 * * Optional - include_flags, (see obj.flags.dm) describes which optional things to include or not (pockets, accessories, held items)
 */

/mob/living/carbon/human/get_equipped_items(include_flags = NONE)
	var/list/items = ..()
	if(!(include_flags & INCLUDE_POCKETS))
		items -= list(l_store, r_store, s_store)
	if((include_flags & INCLUDE_ACCESSORIES) && w_uniform)
		var/obj/item/clothing/under/worn_under = w_uniform
		items += worn_under.attached_accessories
	if((include_flags & (INCLUDE_ACCESSORIES|INCLUDE_ABSTRACT)) && istype(gloves, /obj/item/clothing/gloves))
		var/obj/item/clothing/gloves/worn_gloves = gloves
		items += worn_gloves.attached_accessories
	return items

/mob/living/carbon/human/can_equip(obj/item/equip_target, slot, disable_warning = FALSE, bypass_equip_delay_self = FALSE, ignore_equipped = FALSE, indirect_action = FALSE, initial = FALSE)
	if(SEND_SIGNAL(src, COMSIG_HUMAN_EQUIPPING_ITEM, equip_target, slot) == COMPONENT_BLOCK_EQUIP)
		return FALSE
	if(HAS_TRAIT(equip_target, TRAIT_NODROP) && (equip_target in held_items))
		if(!disable_warning)
			to_chat(src, span_warning("[equip_target] won't budge, it's impossible to put it on!"))
		return FALSE
	return dna.species.can_equip(equip_target, slot, disable_warning, src, bypass_equip_delay_self, ignore_equipped, indirect_action, initial)

/mob/living/carbon/human/get_item_by_slot(slot_id)
	switch(slot_id)
		if(ITEM_SLOT_BELT)
			return belt
		if(ITEM_SLOT_EARS)
			return ears
		if(ITEM_SLOT_EYES)
			return glasses
		if(ITEM_SLOT_GLOVES)
			return gloves
		if(ITEM_SLOT_FEET)
			return shoes
		if(ITEM_SLOT_OCLOTHING)
			return wear_suit
		if(ITEM_SLOT_ICLOTHING)
			return w_uniform
		if(ITEM_SLOT_UNDERSHIRT)
			return wear_undershirt
		if(ITEM_SLOT_UNDERWEAR)
			return wear_underwear
		if(ITEM_SLOT_TIGHTS)
			return wear_tights
		if(ITEM_SLOT_SHOULDER_LEFT)
			return wear_shoulder_l
		if(ITEM_SLOT_SHOULDER_RIGHT)
			return wear_shoulder_r
		if(ITEM_SLOT_PANTS)
			return wear_pants
		if(ITEM_SLOT_LPOCKET)
			return l_store
		if(ITEM_SLOT_RPOCKET)
			return r_store
		if(ITEM_SLOT_SUITSTORE)
			return s_store

	return ..()

/mob/living/carbon/human/get_slot_by_item(obj/item/looking_for)
	if(looking_for == belt)
		return ITEM_SLOT_BELT

	if(looking_for == ears)
		return ITEM_SLOT_EARS

	if(looking_for == glasses)
		return ITEM_SLOT_EYES

	if(looking_for == gloves)
		return ITEM_SLOT_GLOVES

	if(looking_for == head)
		return ITEM_SLOT_HEAD

	if(looking_for == shoes)
		return ITEM_SLOT_FEET

	if(looking_for == wear_suit)
		return ITEM_SLOT_OCLOTHING

	if(looking_for == w_uniform)
		return ITEM_SLOT_ICLOTHING

	if(looking_for == wear_undershirt)
		return ITEM_SLOT_UNDERSHIRT

	if(looking_for == wear_underwear)
		return ITEM_SLOT_UNDERWEAR

	if(looking_for == wear_tights)
		return ITEM_SLOT_TIGHTS

	if(looking_for == wear_shoulder_l)
		return ITEM_SLOT_SHOULDER_LEFT

	if(looking_for == wear_shoulder_r)
		return ITEM_SLOT_SHOULDER_RIGHT

	if(looking_for == wear_pants)
		return ITEM_SLOT_PANTS

	if(looking_for == r_store)
		return ITEM_SLOT_RPOCKET

	if(looking_for == l_store)
		return ITEM_SLOT_LPOCKET

	if(looking_for == s_store)
		return ITEM_SLOT_SUITSTORE

	return ..()

/mob/living/carbon/human/proc/get_body_slots()
	return list(
		back,
		s_store,
		handcuffed,
		legcuffed,
		wear_suit,
		gloves,
		shoes,
		wear_undershirt,
		wear_underwear,
		wear_tights,
		wear_shoulder_l,
		wear_shoulder_r,
		wear_pants,
		belt,
		l_store,
		r_store,
		w_uniform
		)

/mob/living/carbon/human/proc/get_head_slots()
	return list(
		head,
		wear_mask,
		wear_neck,
		glasses,
		ears,
		)

/mob/living/carbon/human/proc/get_storage_slots()
	return list(
		back,
		wear_shoulder_l,
		wear_shoulder_r,
		belt,
		l_store,
		r_store,
		s_store,
		)

/mob/living/carbon/human/get_visible_items()
	var/list/visible_items = ..()
	var/obj/item/clothing/under/under = w_uniform
	if(istype(under) && length(under.attached_accessories) && (under in visible_items))
		visible_items += under.attached_accessories
	var/obj/item/clothing/gloves/worn_gloves = gloves
	if(istype(worn_gloves) && length(worn_gloves.attached_accessories) && (worn_gloves in visible_items))
		visible_items += worn_gloves.attached_accessories
	return visible_items

//This is an UNSAFE proc. Use mob_can_equip() before calling this one! Or rather use equip_to_slot_if_possible() or advanced_equip_to_slot_if_possible()
// Initial is used to indicate whether or not this is the initial equipment (job datums etc) or just a player doing it
/mob/living/carbon/human/equip_to_slot(obj/item/equipping, slot, initial = FALSE, redraw_mob = FALSE, indirect_action = FALSE)
	if(!..()) //a check failed or the item has already found its slot
		return

	var/not_handled = FALSE //Added in case we make this type path deeper one day
	switch(slot)
		if(ITEM_SLOT_BELT)
			if(belt)
				return
			belt = equipping
			update_worn_belt()
			if(istype(belt, /obj/item/modular_computer/pda))
				update_ID_card()
		if(ITEM_SLOT_EARS)
			if(ears)
				return
			ears = equipping
			update_worn_ears()
		if(ITEM_SLOT_EYES)
			if(glasses)
				return
			glasses = equipping
			if(glasses.vision_flags || glasses.invis_override || glasses.invis_view || !isnull(glasses.lighting_cutoff))
				update_sight()
			update_worn_glasses()
		if(ITEM_SLOT_GLOVES)
			if(gloves)
				return
			gloves = equipping
			update_worn_gloves()
		if(ITEM_SLOT_FEET)
			if(shoes)
				return
			shoes = equipping
			update_worn_shoes()
		if(ITEM_SLOT_OCLOTHING)
			if(wear_suit)
				return
			wear_suit = equipping
			if(wear_suit.breakouttime) //when equipping a straightjacket
				ADD_TRAIT(src, TRAIT_RESTRAINED, SUIT_TRAIT)
				stop_pulling() //can't pull if restrained
				update_mob_action_buttons() //certain action buttons will no longer be usable.
			update_worn_oversuit()
		if(ITEM_SLOT_ICLOTHING)
			if(w_uniform)
				return
			w_uniform = equipping
			update_worn_undersuit()
		if(ITEM_SLOT_UNDERSHIRT)
			if(wear_undershirt)
				return
			var/obj/item/clothing/cyberpunk_underwear/undershirt_item = equipping
			wear_undershirt = undershirt_item
			update_body()
		if(ITEM_SLOT_UNDERWEAR)
			if(wear_underwear)
				return
			var/obj/item/clothing/cyberpunk_underwear/underwear_item = equipping
			wear_underwear = underwear_item
			update_body()
		if(ITEM_SLOT_TIGHTS)
			if(wear_tights)
				return
			var/obj/item/clothing/cyberpunk_underwear/tights_item = equipping
			wear_tights = tights_item
			update_body()
		if(ITEM_SLOT_SHOULDER_LEFT)
			wear_shoulder_l = equipping
			update_worn_back()
		if(ITEM_SLOT_SHOULDER_RIGHT)
			wear_shoulder_r = equipping
			update_worn_back()
		if(ITEM_SLOT_PANTS)
			wear_pants = equipping
			update_worn_undersuit()
		if(ITEM_SLOT_LPOCKET)
			l_store = equipping
			update_pockets()
		if(ITEM_SLOT_RPOCKET)
			r_store = equipping
			update_pockets()
		if(ITEM_SLOT_SUITSTORE)
			if(s_store)
				return
			s_store = equipping
			update_suit_storage()
		else
			to_chat(src, span_danger("Вы пытаетесь экипировать предмет в слот, который не поддерживется кодом игры. Сообщите кодерам!"))
			not_handled = TRUE

	//Item is handled and in slot, valid to call callback, for this proc should always be true
	if(!not_handled)
		has_equipped(equipping, slot, initial)

	return not_handled //For future deeper overrides

/mob/living/carbon/human/doUnEquip(obj/item/item_dropping, force, newloc, no_move, invdrop = TRUE, silent = FALSE)
	var/removed_slot = get_slot_by_item(item_dropping)
	. = ..() //See mob.dm for an explanation on this and some rage about people copypasting instead of calling ..() like they should.
	if(!. || !item_dropping)
		return
	if(item_dropping == wear_suit)
		if(s_store && invdrop)
			dropItemToGround(s_store, TRUE) //It makes no sense for your suit storage to stay on you if you drop your suit.
		if(wear_suit.breakouttime) //when unequipping a straightjacket
			REMOVE_TRAIT(src, TRAIT_RESTRAINED, SUIT_TRAIT)
			drop_all_held_items() //suit is restraining
			update_mob_action_buttons() //certain action buttons may be usable again.
		wear_suit = null
		if(!QDELETED(src)) //no need to update we're getting deleted anyway
			update_worn_oversuit()
	else if(item_dropping == w_uniform)
		w_uniform = null
		if(!QDELETED(src))
			update_worn_undersuit()
	else if(item_dropping == wear_undershirt)
		wear_undershirt = null
		if(!QDELETED(src))
			update_body()
	else if(item_dropping == wear_underwear)
		wear_underwear = null
		if(!QDELETED(src))
			update_body()
	else if(item_dropping == wear_tights)
		wear_tights = null
		if(!QDELETED(src))
			update_body()
	else if(item_dropping == wear_shoulder_l || item_dropping == wear_shoulder_r)
		if(item_dropping == wear_shoulder_l)
			wear_shoulder_l = null
		else
			wear_shoulder_r = null
		if(!QDELETED(src))
			update_worn_back()
	else if(item_dropping == wear_pants)
		wear_pants = null
		if(!QDELETED(src))
			update_worn_undersuit()
	else if(item_dropping == gloves)
		gloves = null
		if(!QDELETED(src))
			update_worn_gloves()
	else if(item_dropping == glasses)
		glasses = null
		var/obj/item/clothing/glasses/old_glasses = item_dropping
		if(old_glasses.vision_flags || old_glasses.invis_override || old_glasses.invis_view || !isnull(old_glasses.lighting_cutoff))
			update_sight()
		if(!QDELETED(src))
			update_worn_glasses()
	else if(item_dropping == ears)
		ears = null
		if(!QDELETED(src))
			update_worn_ears()
	else if(item_dropping == shoes)
		shoes = null
		if(!QDELETED(src))
			update_worn_shoes()
	else if(item_dropping == belt)
		belt = null
		if(!QDELETED(src))
			update_worn_belt()
	else if(item_dropping == r_store)
		r_store = null
		if(!QDELETED(src))
			update_pockets()
	else if(item_dropping == l_store)
		l_store = null
		if(!QDELETED(src))
			update_pockets()
	else if(item_dropping == s_store)
		s_store = null
		if(!QDELETED(src))
			update_suit_storage()

	if(QDELETED(src))
		return
	if(removed_slot in list(ITEM_SLOT_BELT, ITEM_SLOT_NECK))
		update_ID_card()
		update_visible_name()
	if(invdrop && (removed_slot in list(ITEM_SLOT_PANTS, ITEM_SLOT_ICLOTHING, ITEM_SLOT_OCLOTHING, ITEM_SLOT_BACK)))
		cp13_check_waist_support()
	if(removed_slot != ITEM_SLOT_HANDS)
		hud_used?.update_locked_slots()

/mob/living/carbon/human/item_coverage_changed(added_slots, removed_slots)
	. = ..()
	if((added_slots|removed_slots) & HIDEFACE)
		sec_hud_set_security_status()
		update_visible_name()

/mob/living/carbon/human/toggle_internals(obj/item/tank, is_external = FALSE)
	// Just close the tank if it's the one the mob already has open.
	var/obj/item/existing_tank = is_external ? external : internal
	if(tank == existing_tank)
		return toggle_close_internals(is_external)

	// Use breathing tube regardless of mask.
	if(can_breathe_tube())
		return toggle_open_internals(tank, is_external)

	// Use mask in absence of tube.
	if(can_breathe_mask())
		return toggle_open_internals(tank, is_external)
	// We have a valid mask but it's pulled down
	else if(isclothing(wear_mask))
		var/obj/item/clothing/mask = wear_mask
		if (mask.up && (mask.visor_flags & MASKINTERNALS) && !(mask.clothing_flags & INTERNALS_ADJUST_EXEMPT) && mask.adjust_visor(src))
			return toggle_open_internals(tank, is_external)

	// Use helmet in absence of tube or valid mask.
	if(can_breathe_helmet())
		return toggle_open_internals(tank, is_external)
	// We have a valid helmet but its visor is up
	else if(isclothing(head))
		var/obj/item/clothing/helmet = head
		if (helmet.up && (helmet.visor_flags & HEADINTERNALS) && !(helmet.clothing_flags & INTERNALS_ADJUST_EXEMPT) && helmet.adjust_visor(src))
			return toggle_open_internals(tank, is_external)

	// Notify user of missing valid breathing apparatus.
	if (wear_mask)
		// Invalid mask
		to_chat(src, span_warning("[capitalize(wear_mask.declent_ru(NOMINATIVE))] не может использовать [tank.declent_ru(ACCUSATIVE)]!"))
	else if (head)
		// Invalid headgear
		to_chat(src, span_warning("[capitalize(head.declent_ru(NOMINATIVE))] не герметична! Вам нужна маска!"))
	else
		// Not wearing any breathing apparatus.
		to_chat(src, span_warning("Вам нужна маска!"))

/// Returns TRUE if the tank successfully toggles open/closed. Opens the tank only if a breathing apparatus is found.
/mob/living/carbon/human/toggle_externals(obj/item/tank)
	return toggle_internals(tank, TRUE)

/mob/living/carbon/human/proc/equipOutfit(outfit, visuals_only = FALSE)
	var/datum/outfit/O = null

	if(ispath(outfit))
		O = new outfit
	else
		O = outfit
		if(!istype(O))
			return 0
	if(!O)
		return 0

	return O.equip(src, visuals_only)


///A version of equipOutfit that overrides passed in outfits with their entry on the species' outfit override registry
/mob/living/carbon/human/proc/equip_species_outfit(outfit, visuals_only = FALSE)
	var/datum/outfit/outfit_to_equip

	var/override_outfit_path = dna?.species.outfit_override_registry[outfit]
	if(override_outfit_path)
		outfit_to_equip = new override_outfit_path
	else
		outfit_to_equip = new outfit

	if(isnull(outfit_to_equip))
		return FALSE

	return outfit_to_equip.equip(src, visuals_only)


//delete all equipment without dropping anything
/mob/living/carbon/human/proc/delete_equipment()
	for(var/slot in get_equipped_items(INCLUDE_POCKETS|INCLUDE_HELD))//order matters, dependant slots go first
		qdel(slot)
	for(var/obj/item/held_item in held_items)
		qdel(held_item)

/// take the most recent item out of a slot or place held item in a slot

/mob/living/carbon/human/proc/smart_equip_targeted(slot_type = ITEM_SLOT_BELT, slot_item_name = "пояса")
	if(incapacitated)
		return
	var/obj/item/thing = get_active_held_item()
	var/obj/item/equipped_item = get_item_by_slot(slot_type)
	var/thing_reject = NONE
	if(thing)
		thing_reject = SEND_SIGNAL(thing, COMSIG_HUMAN_NON_STORAGE_HOTKEY, src, equipped_item)
	if(!equipped_item) // We also let you equip an item like this
		if(!thing)
			to_chat(src, span_warning("У вас нет [slot_item_name], чтобы брать что-то оттуда!"))
			return
		if(equip_to_slot_if_possible(thing, slot_type))
			update_held_items()
		return
	var/datum/storage/storage = equipped_item.atom_storage
	if(!storage)
		if(!thing)
			equipped_item.attack_hand(src)
		else
			if(thing_reject & COMPONENT_STORAGE_HOTKEY_HANDLED)
				return
			to_chat(src, span_warning("Вы не можете поместить [thing.declent_ru(ACCUSATIVE)] в [equipped_item.ru_p_own(ACCUSATIVE)] [equipped_item.declent_ru(ACCUSATIVE)]!"))
		return
	if(!storage.supports_smart_equip)
		return
	if (equipped_item.atom_storage.locked) // Determines if container is locked before trying to put something in or take something out so we dont give out information on contents (or lack of)
		to_chat(src, span_warning("Замок на [equipped_item.declent_ru(PREPOSITIONAL)] закрыт!"))
		return
	if(thing) // put thing in storage item
		if(!equipped_item.atom_storage?.attempt_insert(thing, src))
			to_chat(src, span_warning("Вы не можете поместить [thing.declent_ru(ACCUSATIVE)] в [equipped_item.ru_p_own(ACCUSATIVE)] [equipped_item.declent_ru(ACCUSATIVE)]!"))
		return
	if(!storage.real_location.contents.len) // nothing to take out
		to_chat(src, span_warning("Нечего вытаскивать из [equipped_item.declent_ru(GENITIVE)]!"))
		return
	var/obj/item/stored = storage.real_location.contents[storage.real_location.contents.len]
	if(!stored || stored.on_found(src))
		return
	stored.attack_hand(src) // take out thing from item in storage slot
	return

/mob/living/carbon/human/change_number_of_hands(amt)
	var/old_limbs = held_items.len
	if(amt < old_limbs)
		for(var/i in hand_bodyparts.len to amt step -1)
			var/obj/item/bodypart/BP = hand_bodyparts[i]
			BP.dismember()
			hand_bodyparts[i] = null
		hand_bodyparts.len = amt
	else if(amt > old_limbs)
		hand_bodyparts.len = amt
		for(var/i in old_limbs + 1 to amt)
			var/obj/item/bodypart/new_bodypart
			if(IS_RIGHT_INDEX(i))
				new_bodypart = newBodyPart(BODY_ZONE_R_ARM)
			else
				new_bodypart = newBodyPart(BODY_ZONE_L_ARM)

			new_bodypart.held_index = i
			if(i >= 3) // start indexing them as right_arm2 and so on
				new_bodypart.body_zone = "[new_bodypart.body_zone]_[ceil(i / 2)]"
			new_bodypart.try_attach_limb(src, TRUE)
			hand_bodyparts[i] = new_bodypart
	..() //Don't redraw hands until we have organs for them

/// Only the physical item occupies a slot. Its second strap / built-in trousers
/// block the other slot without creating another reference for strip or damage.
/obj/item/proc/cp13_two_straps()
	return FALSE

/// Called during equipment changes. A removed item loses IN_INVENTORY before its slot is cleared.
/mob/living/carbon/human/proc/cp13_shoulder_slowdown()
	var/obj/item/storage/backpack/left = wear_shoulder_l
	var/obj/item/storage/backpack/right = wear_shoulder_r
	if(!istype(left) || !(left.item_flags & IN_INVENTORY))
		left = null
	if(!istype(right) || !(right.item_flags & IN_INVENTORY))
		right = null
	if(left && right)
		if(istype(left, /obj/item/storage/backpack/duffelbag) && istype(right, /obj/item/storage/backpack/duffelbag))
			return 0.30
		if(left.cp13_small_bag() && right.cp13_small_bag())
			return 0.08
	return (left?.cp13_one_shoulder ? 0.10 : 0) + (right?.cp13_one_shoulder ? 0.10 : 0)

/obj/item/proc/cp13_covers_waist()
	return istype(src, /obj/item/clothing/under) && (body_parts_covered & (LEGS|GROIN))

/mob/living/carbon/human/proc/cp13_has_waist_support()
	return wear_pants || w_uniform?.cp13_covers_waist() || wear_suit || istype(back, /obj/item/clothing/suit) || HAS_TRAIT(src, TRAIT_NO_JUMPSUIT) || istype(dna?.species, /datum/species/android)

/mob/living/carbon/human/proc/cp13_check_waist_support()
	if(cp13_has_waist_support())
		return
	for(var/obj/item/dependent in list(l_store, r_store, belt))
		dropItemToGround(dependent, TRUE)

/// One item can occupy a second HUD slot without being equipped or counted twice.
/mob/living/carbon/human/proc/cp13_reserving_item(slot)
	switch(slot)
		if(ITEM_SLOT_SHOULDER_LEFT)
			return wear_shoulder_r?.cp13_two_straps() ? wear_shoulder_r : null
		if(ITEM_SLOT_SHOULDER_RIGHT)
			return wear_shoulder_l?.cp13_two_straps() ? wear_shoulder_l : null
		if(ITEM_SLOT_PANTS)
			return w_uniform?.cp13_covers_waist() ? w_uniform : null
	return null

/mob/living/carbon/human/proc/cp13_reserved_slot(slot)
	return !isnull(cp13_reserving_item(slot))

/obj/item/proc/cp13_is_jacket()
	return (slot_flags & ITEM_SLOT_BACK) && (slot_flags & ITEM_SLOT_OCLOTHING) && istype(src, /obj/item/clothing/suit)

/mob/living/carbon/human/proc/cp13_slot_compatible(obj/item/candidate, slot, silent)
	var/reason
	if(istype(candidate, /obj/item/storage/briefcase) && slot != ITEM_SLOT_HANDS)
		reason = "Портфель можно носить только в руках."
	else if(cp13_reserved_slot(slot))
		reason = slot == ITEM_SLOT_PANTS ? "Сначала снимите цельный наряд «[w_uniform.name]»." : "Место уже занято частью экипировки."
	else
		switch(slot)
			if(ITEM_SLOT_BELT, ITEM_SLOT_RPOCKET, ITEM_SLOT_LPOCKET)
				if(!cp13_has_waist_support())
					reason = "Нужны штаны, цельный костюм, жилет или верхняя одежда."
			if(ITEM_SLOT_ICLOTHING)
				if(wear_pants && candidate.cp13_covers_waist())
					reason = "Сначала снимите штаны."
			if(ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT)
				if(candidate.cp13_two_straps() && (slot == ITEM_SLOT_SHOULDER_LEFT ? wear_shoulder_r : wear_shoulder_l))
					reason = "Для рюкзака нужны оба плеча."
			if(ITEM_SLOT_BACK, ITEM_SLOT_OCLOTHING)
				var/obj/item/outer = slot == ITEM_SLOT_BACK ? candidate : back
				var/obj/item/vest = slot == ITEM_SLOT_OCLOTHING ? candidate : wear_suit
				if(outer?.cp13_is_jacket() && (vest?.cp13_is_jacket() || istype(vest, /obj/item/clothing/suit/armor/cyberpunk)))
					reason = "Куртка не помещается поверх этой одежды."
	if(!reason)
		return TRUE
	if(!silent)
		to_chat(src, span_warning(reason))
	return FALSE

/// Outfit and quick-store code should prefer an actual bag over a rifle or coat.
/mob/living/carbon/human/proc/cp13_pack()
	RETURN_TYPE(/obj/item)
	if(wear_shoulder_l?.atom_storage)
		return wear_shoulder_l
	if(wear_shoulder_r?.atom_storage)
		return wear_shoulder_r
	return back

/mob/living/carbon/human/proc/cp13_outfit_slot(obj/item/item, slot)
	if(istype(item, /obj/item/modular_computer/pda) && !(slot & ITEM_SLOT_POCKETS))
		return ITEM_SLOT_BELT
	if(slot == ITEM_SLOT_BACK && (item.slot_flags & ITEM_SLOT_SHOULDERS))
		return wear_shoulder_l ? ITEM_SLOT_SHOULDER_RIGHT : ITEM_SLOT_SHOULDER_LEFT
	if(slot == ITEM_SLOT_ICLOTHING && (item.slot_flags & ITEM_SLOT_PANTS))
		return ITEM_SLOT_PANTS
	if(slot == ITEM_SLOT_OCLOTHING && !(item.slot_flags & ITEM_SLOT_OCLOTHING) && (item.slot_flags & ITEM_SLOT_BACK))
		return ITEM_SLOT_BACK
	return slot

/// Trousers share concealment with the uniform.
/proc/cp13_coverage_slot(slot)
	return slot == ITEM_SLOT_PANTS ? ITEM_SLOT_ICLOTHING : slot
