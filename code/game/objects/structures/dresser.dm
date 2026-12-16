/obj/structure/dresser
	name = "dresser"
	desc = "A nicely-crafted wooden dresser. It's filled with lots of undies."
	icon = 'icons/obj/fluff/general.dmi'
	icon_state = "dresser"
	resistance_flags = FLAMMABLE
	density = TRUE
	anchored = TRUE
	custom_materials = list(/datum/material/wood = SHEET_MATERIAL_AMOUNT * 10)

/obj/structure/dresser/attackby(obj/item/I, mob/user, list/modifiers, list/attack_modifiers)
	if(I.tool_behaviour == TOOL_WRENCH)
		to_chat(user, span_notice("You begin to [anchored ? "unwrench" : "wrench"] [src]."))
		if(I.use_tool(src, user, 20, volume=50))
			to_chat(user, span_notice("You successfully [anchored ? "unwrench" : "wrench"] [src]."))
			set_anchored(!anchored)
	else
		return ..()

/obj/structure/dresser/atom_deconstruct(disassembled = TRUE)
	var/obj/item/storage/cyberpunk_property_compartment/compartment = locate() in contents
	compartment?.atom_storage?.remove_all(drop_location())
	spawn_cyberpunk_salvage_stack(/obj/item/stack/sheet/mineral/wood, drop_location(), 10)

/obj/structure/dresser/can_use_cyberpunk_wardrobe(mob/living/user)
	if(!..())
		return FALSE
	var/datum/cyberpunk_apartment/apartment = cyberpunk_service_apartment(src)
	return !!apartment?.owner_character_key && apartment.can_view(user) && (!apartment.owner_ckey || apartment.owner_ckey == user.ckey)

/obj/structure/dresser/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	if(istype(contained, /obj/item/storage/cyberpunk_property_compartment))
		return can_use_cyberpunk_wardrobe(user)
	return ..()

/obj/structure/dresser/attack_hand_secondary(mob/user, list/modifiers)
	if(cyberpunk_wardrobe_menu(user))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	return ..()

/obj/structure/dresser/attackby_secondary(obj/item/weapon, mob/user, list/modifiers, list/attack_modifiers)
	if(cyberpunk_wardrobe_menu(user))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	return ..()

/obj/structure/dresser/click_alt(mob/user)
	if(cyberpunk_open_property_storage(user))
		return CLICK_ACTION_SUCCESS
	return ..()

/obj/structure/dresser/click_alt_secondary(mob/user)
	if(cyberpunk_open_property_wardrobe(user, deposit = TRUE))
		return CLICK_ACTION_SUCCESS
	return ..()

/obj/structure/dresser/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!Adjacent(user))//no tele-grooming
		return
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/dressing_human = user
	if(HAS_TRAIT(dressing_human, TRAIT_NO_UNDERWEAR))
		to_chat(dressing_human, span_warning("You are not capable of wearing underwear."))
		return

	var/choice = tgui_input_list(user, "Underwear, Undershirt, or Socks?", "Changing", list("Underwear","Underwear Color","Undershirt","Socks"))
	if(isnull(choice))
		return

	if(!Adjacent(user))
		return
	switch(choice)
		if("Underwear")
			var/new_undies = tgui_input_list(user, "Select your underwear", "Changing", SSaccessories.underwear_list)
			if(new_undies)
				dressing_human.underwear = new_undies
		if("Underwear Color")
			var/new_underwear_color = tgui_color_picker(dressing_human, "Choose your underwear color", "Underwear Color", dressing_human.underwear_color)
			if(new_underwear_color)
				dressing_human.underwear_color = sanitize_hexcolor(new_underwear_color)
		if("Undershirt")
			var/new_undershirt = tgui_input_list(user, "Select your undershirt", "Changing", SSaccessories.undershirt_list)
			if(new_undershirt)
				dressing_human.undershirt = new_undershirt
		if("Socks")
			var/new_socks = tgui_input_list(user, "Select your socks", "Changing", SSaccessories.socks_list)
			if(new_socks)
				dressing_human.socks = new_socks

	add_fingerprint(dressing_human)
	dressing_human.update_body()
