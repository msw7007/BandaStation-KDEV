/datum/job/donor/musician
	title = "Музыкант"
	alternate_titles = list("Музыкант")
	description = "Играйте музыку и устраивайте концерты для экипажа."
	config_tag = "MUSICIAN"
	display_order = JOB_DISPLAY_ORDER_DONOR_NAVY_JUNIOR_OFFICER + 1
	total_positions = 2
	spawn_positions = 2
	required_donator_level = DONATOR_TIER_5
	donor_spawn_landmark = JOB_CURATOR
	outfit = /datum/outfit/job/donor/musician
	plasmaman_outfit = /datum/outfit/plasmaman/curator
	tgui_icon = FA_ICON_MUSIC

/// Issue the personal stage revolver only on the owner's eligible job spawn.
/datum/job/donor/musician/after_spawn(mob/living/spawned, client/player_client)
	. = ..()
	if(!ishuman(spawned) || player_client?.ckey != "mrix" || spawned.mind?.assigned_role != src)
		return
	if(player_client.get_donator_level() < DONATOR_TIER_5)
		return
	var/mob/living/carbon/human/musician = spawned
	var/obj/item/gun/ballistic/revolver/hrsh12/revolver = new(musician)
	if(!musician.equip_to_storage(revolver, ITEM_SLOT_BACK, indirect_action = TRUE))
		musician.put_in_hands(revolver)

/datum/outfit/job/donor/musician
	name = "Musician"
	jobtype = /datum/job/donor/musician
	id_trim = /datum/id_trim/job/donor/musician
	uniform = /obj/item/clothing/under/suit/black
	shoes = /obj/item/clothing/shoes/laceup
	ear_right = /obj/item/radio/headset/headset_srv
	backpack_contents = list(/obj/item/instrument/piano_synth = 1)

/datum/id_trim/job/donor/musician
	assignment = "Музыкант"
	job = /datum/job/donor/musician
	parent_type = /datum/id_trim/job/curator
	minimal_access = list(ACCESS_SERVICE, ACCESS_THEATRE, ACCESS_LIBRARY)
