/datum/strippable_item/mob_item_slot/pocket/finish_unequip(atom/source, mob/user)
	var/obj/item/item = get_item(source)
	if (isnull(item))
		return FALSE

	if (!ismob(source))
		return FALSE

	return finish_unequip_mob_pocket(item, source, user)

/datum/strippable_item/mob_item_slot/pocket/proc/finish_unequip_mob_pocket(obj/item/item, mob/source, mob/user)
	if(!finish_unequip_mob(item, source, user))
		return FALSE
	if(ishuman(user))
		user.put_in_hands(item)
	source.update_equipment_speed_mods()
	return TRUE
