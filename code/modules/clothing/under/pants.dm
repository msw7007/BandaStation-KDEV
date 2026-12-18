/obj/item/clothing/under/pants
	slot_flags = ITEM_SLOT_PANTS
	gender = PLURAL
	body_parts_covered = GROIN|LEGS
	female_sprite_flags = NO_FEMALE_UNIFORM
	can_adjust = TRUE
	custom_price = PAYCHECK_CREW
	icon = 'icons/obj/clothing/under/shorts_pants_shirts.dmi'
	worn_icon = 'icons/mob/clothing/under/shorts_pants_shirts.dmi'
	abstract_type = /obj/item/clothing/under/pants
	species_exception = list(/datum/species/golem)

/// Swap legwear on the wearer without briefly dropping the belt and both pockets.
/obj/item/clothing/under/pants/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/mob/living/carbon/human/wearer = user
	if(!istype(wearer) || wearer.wear_pants != src || !istype(tool, /obj/item/clothing/under/pants) || wearer.get_active_held_item() != tool)
		return ..()
	if((wearer.obscured_slots & HIDEJUMPSUIT) || !wearer.canUnEquip(src))
		balloon_alert(wearer, "не получается снять")
		return ITEM_INTERACT_BLOCKING
	if(!tool.mob_can_equip(wearer, ITEM_SLOT_PANTS, ignore_equipped = TRUE))
		return ITEM_INTERACT_BLOCKING
	// Equip delays can yield. Never exchange a different item or remove gear from another person.
	if(QDELETED(tool) || wearer.wear_pants != src || wearer.get_active_held_item() != tool || (wearer.obscured_slots & HIDEJUMPSUIT))
		return ITEM_INTERACT_BLOCKING
	if(!wearer.temporarilyRemoveItemFromInventory(src, idrop = FALSE))
		return ITEM_INTERACT_BLOCKING
	if(!wearer.equip_to_slot_if_possible(tool, ITEM_SLOT_PANTS, bypass_equip_delay_self = TRUE))
		wearer.equip_to_slot(src, ITEM_SLOT_PANTS)
		return ITEM_INTERACT_BLOCKING
	wearer.put_in_hands(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/clothing/under/pants/slacks
	name = "slacks"
	desc = "A pair of comfy slacks."
	icon = 'icons/map_icons/clothing/under/_under.dmi'
	icon_state = "/obj/item/clothing/under/pants/slacks"
	post_init_icon_state = "slacks"
	greyscale_config = /datum/greyscale_config/slacks
	greyscale_config_worn = /datum/greyscale_config/slacks/worn
	greyscale_colors = "#575757#3E3E3E#75634F"
	flags_1 = IS_PLAYER_COLORABLE_1
	clothing_flags = parent_type::clothing_flags | CARP_STYLE_FACTOR

/obj/item/clothing/under/pants/jeans
	name = "jeans"
	desc = "A nondescript pair of tough jeans."
	icon = 'icons/map_icons/clothing/under/_under.dmi'
	icon_state = "/obj/item/clothing/under/pants/jeans"
	post_init_icon_state = "jeans"
	greyscale_config = /datum/greyscale_config/jeans
	greyscale_config_worn = /datum/greyscale_config/jeans/worn
	greyscale_colors = "#787878#723E0E#4D7EAC"
	flags_1 = IS_PLAYER_COLORABLE_1

/obj/item/clothing/under/pants/track
	name = "track pants"
	desc = "A pair of track pants, for the athletic."
	icon_state = "trackpants"

/obj/item/clothing/under/pants/camo
	name = "camo pants"
	desc = "A pair of woodland camouflage pants. Probably not the best choice for a space station."
	icon_state = "camopants"
