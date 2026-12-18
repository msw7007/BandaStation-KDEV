// Update PDA name
/datum/outfit/job/post_equip(mob/living/carbon/human/equipped, visualsOnly)
	. = ..()
	var/obj/item/modular_computer/pda/pda = equipped.cp13_outfit_pda(pda_slot)
	if(!istype(pda))
		return
	var/obj/item/card/id/card = equipped.get_idcard(FALSE)
	if(!istype(card))
		return
	pda.imprint_id(equipped.real_name, card.get_trim_assignment())
