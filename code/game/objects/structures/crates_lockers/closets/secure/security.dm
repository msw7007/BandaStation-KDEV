/obj/structure/closet/secure_closet/captains
	name = "captain's locker"
	icon_state = "cap"
	req_access = list(ACCESS_CAPTAIN)

/obj/structure/closet/secure_closet/captains/PopulateContents()
	..()
	new /obj/item/clothing/neck/petcollar(src)
	new /obj/item/pet_carrier(src)
	new /obj/item/storage/bag/garment/captain(src)
	new /obj/item/disk/computer/command/captain(src)
	new /obj/item/radio/headset/heads/captain/alt(src)
	new /obj/item/radio/headset/heads/captain(src)
	new /obj/item/door_remote/captain(src)
	new /obj/item/storage/photo_album/captain(src)
	new /obj/item/megaphone/command(src)

/obj/structure/closet/secure_closet/captains/populate_contents_immediate()
	new /obj/item/gun/energy/e_gun(src)
	new /obj/item/storage/belt/sheath/sabre(src)

/obj/structure/closet/secure_closet/hop
	name = "head of personnel's locker"
	icon_state = "hop"
	req_access = list(ACCESS_HOP)

/obj/structure/closet/secure_closet/hop/PopulateContents()
	..()
	new /obj/item/dog_bone(src)
	new /obj/item/storage/bag/garment/hop(src)
	new /obj/item/storage/lockbox/medal/service(src)
	new /obj/item/disk/computer/command/hop(src)
	new /obj/item/radio/headset/heads/hop(src)
	new /obj/item/storage/box/ids(src)
	new /obj/item/storage/box/silver_ids(src)
	new /obj/item/megaphone/command(src)
	new /obj/item/assembly/flash/handheld(src)
	new /obj/item/clothing/neck/petcollar(src)
	new /obj/item/pet_carrier(src)
	new /obj/item/door_remote/head_of_personnel(src)
	new /obj/item/circuitboard/machine/techfab/department/service(src)
	new /obj/item/storage/photo_album/hop(src)
	new /obj/item/storage/lockbox/medal/hop(src)
	new /obj/item/storage/box/stamps(src)

/obj/structure/closet/secure_closet/hop/populate_contents_immediate()
	new /obj/item/gun/energy/e_gun(src)

/obj/structure/closet/secure_closet/hos
	name = "head of security's locker"
	icon_state = "hos"
	req_access = list(ACCESS_HOS)

/obj/structure/closet/secure_closet/hos/PopulateContents()
	..()

	new /obj/item/disk/computer/command/hos(src)
	new /obj/item/radio/headset/heads/hos(src)
	new /obj/item/radio/headset/heads/hos/alt(src)
	new /obj/item/storage/bag/garment/hos(src)
	new /obj/item/storage/lockbox/medal/sec(src)
	new /obj/item/megaphone/sec(src)
	new /obj/item/holosign_creator/security(src)
	new /obj/item/storage/lockbox/loyalty(src)
	new /obj/item/storage/box/flashbangs(src)
	new /obj/item/shield/riot/tele(src)
	new /obj/item/storage/belt/security/full(src)
	new /obj/item/circuitboard/machine/techfab/department/security(src)
	new /obj/item/storage/photo_album/hos(src)

/obj/structure/closet/secure_closet/hos/populate_contents_immediate()
	. = ..()

	// Traitor steal objectives
	new /obj/item/gun/energy/e_gun/hos(src)
	new /obj/item/pinpointer/nuke(src)

/obj/structure/closet/secure_closet/warden
	name = "warden's locker"
	icon_state = "warden"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/warden/PopulateContents()
	..()
	new /obj/item/dog_bone(src)
	new /obj/item/radio/headset/headset_sec(src)
	new /obj/item/holosign_creator/security(src)
	new /obj/item/storage/bag/garment/warden(src)
	new /obj/item/storage/box/zipties(src)
	new /obj/item/storage/box/flashbangs(src)
	new /obj/item/storage/belt/security/full(src)
	new /obj/item/flashlight/seclite(src)
	new /obj/item/door_remote/head_of_security(src)
	new /obj/item/storage/belt/bandolier(src)


/obj/structure/closet/secure_closet/warden/populate_contents_immediate()
	. = ..()

	// Traitor steal objective
	new /obj/item/gun/ballistic/shotgun/automatic/combat/compact(src)

/obj/structure/closet/secure_closet/security
	name = "security officer's locker"
	icon_state = "sec"
	req_access = list(ACCESS_BRIG)

/obj/structure/closet/secure_closet/security/PopulateContents()
	..()
	new /obj/item/clothing/suit/armor/vest/alt/sec(src)
	new /obj/item/clothing/head/helmet/sec(src)
	new /obj/item/radio/headset/headset_sec(src)
	new /obj/item/radio/headset/headset_sec/alt(src)
	new /obj/item/clothing/glasses/hud/security/sunglasses(src)
	new /obj/item/flashlight/seclite(src)
	new /obj/item/clothing/gloves/tackler(src)

/obj/structure/closet/secure_closet/security/sec

/obj/structure/closet/secure_closet/security/sec/PopulateContents()
	..()
	new /obj/item/storage/belt/security/full(src)

// BANDASTATION EDIT START - Track amount of security closets
GLOBAL_VAR_INIT(security_closets_count, 0)

/obj/structure/closet/secure_closet/security/sec/Initialize(mapload)
	. = ..()
	GLOB.security_closets_count++

/obj/structure/closet/secure_closet/security/sec/Destroy()
	GLOB.security_closets_count--
	. = ..()
// BANDASTATION EDIT END

/obj/structure/closet/secure_closet/security/cargo/PopulateContents()
	..()
	new /obj/item/clothing/accessory/armband/cargo(src)
	new /obj/item/encryptionkey/headset_cargo(src)

/obj/structure/closet/secure_closet/security/engine

/obj/structure/closet/secure_closet/security/engine/PopulateContents()
	..()
	new /obj/item/clothing/accessory/armband/engine(src)
	new /obj/item/encryptionkey/headset_eng(src)

/obj/structure/closet/secure_closet/security/science

/obj/structure/closet/secure_closet/security/science/PopulateContents()
	..()
	new /obj/item/clothing/accessory/armband/science(src)
	new /obj/item/encryptionkey/headset_sci(src)

/obj/structure/closet/secure_closet/security/med

/obj/structure/closet/secure_closet/security/med/PopulateContents()
	..()
	new /obj/item/clothing/accessory/armband/medblue(src)
	new /obj/item/encryptionkey/headset_med(src)

/obj/structure/closet/secure_closet/detective
	name = "\improper detective's cabinet"
	icon_state = "cabinet"
	resistance_flags = FLAMMABLE
	max_integrity = 70
	door_anim_time = 0 // no animation
	open_sound = 'sound/machines/closet/wooden_closet_open.ogg'
	close_sound = 'sound/machines/closet/wooden_closet_close.ogg'
	req_access = list(ACCESS_DETECTIVE)

/obj/structure/closet/secure_closet/detective/PopulateContents()
	..()
	new /obj/item/storage/box/evidence(src)
	new /obj/item/radio/headset/headset_sec(src)
	new /obj/item/detective_scanner(src)
	new /obj/item/flashlight/seclite(src)
	new /obj/item/holosign_creator/security(src)
	new /obj/item/reagent_containers/spray/pepper(src)
	new /obj/item/clothing/suit/armor/vest/det_suit(src)
	new /obj/item/clothing/accessory/holster/detective/full(src) //BANDASTATION EDIT: Accessory holsters
	new /obj/item/pinpointer/crew(src)
	new /obj/item/binoculars(src)
	new /obj/item/storage/box/rxglasses/spyglasskit(src)
	new /obj/item/clothing/head/fedora/inspector_hat(src)

/obj/structure/closet/secure_closet/injection
	name = "lethal injections locker"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/injection/PopulateContents()
	..()
	for(var/i in 1 to 5)
		new /obj/item/reagent_containers/syringe/lethal/execution(src)

/obj/structure/closet/secure_closet/brig
	name = "brig locker"
	anchored = TRUE
	req_one_access = list(ACCESS_BRIG)
	var/id = null

/obj/structure/closet/secure_closet/brig/holodeck
	req_one_access = COMMON_ACCESS

/obj/structure/closet/secure_closet/brig/genpop
	name = "genpop storage locker"
	desc = "Used for storing the belongings of genpop's tourists visiting the locals."
	access_choices = FALSE
	paint_jobs = null

/obj/structure/closet/secure_closet/brig/genpop/examine(mob/user)
	. = ..()
	. += span_notice("<b>Right-click</b> with a Security-level ID to reset [src]'s registered ID.")

/obj/structure/closet/secure_closet/brig/genpop/attackby(obj/item/card/id/advanced/prisoner/user_id, mob/user, list/modifiers, list/attack_modifiers)
	if(!secure || !istype(user_id))
		return ..()

	if(isnull(id_card))
		say("Prisoner ID linked to locker.")
		id_card = WEAKREF(user_id)
		name = "genpop storage locker - [user_id.registered_name]"

/obj/structure/closet/secure_closet/brig/genpop/proc/clear_access()
	say("Authorized ID detected. Unlocking locker and resetting ID.")
	locked = FALSE
	id_card = null
	name = initial(name)
	update_appearance()

/obj/structure/closet/secure_closet/brig/genpop/attackby_secondary(obj/item/card/id/advanced/used_id, mob/user, list/modifiers, list/attack_modifiers)
	if(!secure || !istype(used_id))
		return ..()

	var/list/id_access = used_id.GetAccess()
	if(!isnull(id_card) && (ACCESS_BRIG in id_access))
		clear_access()

	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/structure/closet/secure_closet/evidence
	anchored = TRUE
	name = "secure evidence closet"
	req_one_access = list(ACCESS_ARMORY, ACCESS_DETECTIVE)

/obj/structure/closet/secure_closet/brig/PopulateContents()
	..()

	new /obj/item/clothing/under/rank/prisoner( src )
	new /obj/item/clothing/under/rank/prisoner/skirt( src )
	new /obj/item/clothing/shoes/sneakers/orange( src )
	// BANDASTATION MOD START: Brig closet extra items
	new /obj/item/radio/headset( src )
	new /obj/item/card/id/advanced/prisoner/temp( src )
	// BANDASTATION MOD END: Brig closet extra items

/obj/structure/closet/secure_closet/courtroom
	name = "courtroom locker"
	req_access = list(ACCESS_COURT)

/obj/structure/closet/secure_closet/courtroom/PopulateContents()
	..()
	new /obj/item/clothing/shoes/laceup(src)
	for(var/i in 1 to 3)
		new /obj/item/paper/fluff/jobs/security/court_judgement (src)
	new /obj/item/pen (src)
	new /obj/item/clothing/suit/costume/judgerobe (src)
	new /obj/item/clothing/head/costume/powdered_wig (src)
	new /obj/item/storage/briefcase(src)
	new /obj/item/clothing/under/suit/black_really(src)
	new /obj/item/clothing/neck/tie/red(src)

/obj/structure/closet/secure_closet/contraband/armory
	anchored = TRUE
	name = "contraband locker"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/contraband/heads
	name = "contraband locker"
	req_access = list(ACCESS_COMMAND)
	anchored = TRUE

/obj/structure/closet/secure_closet/armory1
	name = "armory armor locker"
	icon_state = "armory"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/armory1/PopulateContents()
	..()
	for(var/i in 1 to 3)
		new /obj/item/clothing/suit/armor/riot(src)
	for(var/i in 1 to 3)
		new /obj/item/clothing/head/helmet/toggleable/riot(src)
	for(var/i in 1 to 3)
		new /obj/item/shield/riot(src)

/obj/structure/closet/secure_closet/armory1/populate_contents_immediate()
	. = ..()

	// Traitor steal objective
	new /obj/item/clothing/suit/hooded/ablative(src)

/obj/structure/closet/secure_closet/armory2
	name = "armory ballistics locker"
	icon_state = "tac"
	icon_door = "armory_shotgun"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/armory2/PopulateContents()
	..()
	new /obj/item/storage/box/firingpins(src)
	for(var/i in 1 to 3)
		new /obj/item/storage/box/rubbershot(src)

/obj/structure/closet/secure_closet/armory2/populate_contents_immediate()
	for(var/i in 1 to 3)
		new /obj/item/gun/ballistic/shotgun/riot(src)

/obj/structure/closet/secure_closet/armory3
	name = "armory energy gun locker"
	icon_state = "tac"
	icon_door = "armory_energy"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/armory3/PopulateContents()
	..()
	new /obj/item/storage/box/firingpins(src)
	new /obj/item/gun/energy/ionrifle(src)
	for(var/i in 1 to 3)
		new /obj/item/gun/energy/laser/pistol(src)

/obj/structure/closet/secure_closet/armory3/populate_contents_immediate()
	for(var/i in 1 to 3)
		new /obj/item/gun/energy/e_gun(src)
	for(var/i in 1 to 3)
		new /obj/item/gun/energy/laser(src)

/obj/structure/closet/secure_closet/tac
	name = "armory tac locker"
	icon_state = "tac"
	req_access = list(ACCESS_ARMORY)

/obj/structure/closet/secure_closet/tac/PopulateContents()
	..()
	new /obj/item/gun/ballistic/automatic/wt550(src)
	new /obj/item/clothing/head/helmet/alt(src)
	new /obj/item/clothing/mask/gas/sechailer(src)
	new /obj/item/clothing/suit/armor/bulletproof(src)

/obj/structure/closet/secure_closet/labor_camp_security
	name = "labor camp security locker"
	icon_state = "sec"
	req_access = list(ACCESS_SECURITY)

/obj/structure/closet/secure_closet/labor_camp_security/PopulateContents()
	..()
	new /obj/item/clothing/suit/armor/vest(src)
	new /obj/item/clothing/head/helmet/sec(src)
	new /obj/item/clothing/under/rank/security/officer(src)
	new /obj/item/clothing/under/rank/security/officer/skirt(src)
	new /obj/item/clothing/glasses/hud/security/sunglasses(src)
	new /obj/item/flashlight/seclite(src)

GLOBAL_LIST_EMPTY(cyb_evidence_lockers)

/// A seized bag stays intact. It is never mixed with the next person's possessions.
/obj/item/cyb_evidence_bag
	name = "опечатанный конфискат"
	icon = 'icons/obj/storage/box.dmi'
	icon_state = "box"
	w_class = WEIGHT_CLASS_HUGE
	var/company

/obj/item/cyb_evidence_bag/attackby(obj/item/card/id/card, mob/user, list/modifiers, list/attack_modifiers)
	if(!istype(card))
		return ..()
	if(!cyb_evidence_card(card, company))
		balloon_alert(user, "чужой пропуск")
		return TRUE
	for(var/obj/item/item in contents)
		item.forceMove(drop_location())
	user.log_message("вскрывает [name]", LOG_GAME)
	qdel(src)
	return TRUE

/proc/cyb_evidence_card(obj/item/card/id/card, company)
	if(!istype(card))
		return FALSE
	if(!company)
		return card.has_cyberpunk_crypto_exact_access("city:police")
	if(card.has_cyberpunk_crypto_exact_access("corp:[company]"))
		return TRUE
	for(var/role in list("specialist", "agent", "head"))
		if(card.has_cyberpunk_crypto_exact_access(cyberpunk_corporation_access_id(company, role)))
			return TRUE
	return FALSE

/obj/structure/closet/secure_closet/cyb_evidence
	name = "шкаф конфиската"
	desc = "Приложите служебную карту к закрытому шкафу, чтобы переключить замок."
	icon_state = "sec"
	anchored = TRUE
	var/company
	var/datum/weakref/reservation
	var/sealed_at
	var/receipt

/obj/structure/closet/secure_closet/cyb_evidence/Initialize(mapload)
	. = ..()
	company = get_cyberpunk_corporate_zone_company(get_area(src))
	GLOB.cyb_evidence_lockers += src

/obj/structure/closet/secure_closet/cyb_evidence/Destroy()
	GLOB.cyb_evidence_lockers -= src
	return ..()

/obj/structure/closet/secure_closet/cyb_evidence/examine(mob/user)
	. = ..()
	if(receipt)
		. += span_notice(receipt)

/obj/structure/closet/secure_closet/cyb_evidence/attackby(obj/item/card/id/card, mob/user, list/modifiers, list/attack_modifiers)
	if(!istype(card))
		return ..()
	switch_lock(user, card)
	return TRUE

/obj/structure/closet/secure_closet/cyb_evidence/togglelock(mob/living/user, silent)
	switch_lock(user, user?.get_idcard())
	return TRUE

/obj/structure/closet/secure_closet/cyb_evidence/proc/switch_lock(mob/living/user, obj/item/card/id/card)
	if(!user || opened || broken || reserved() || !cyb_evidence_card(card, company))
		if(user)
			balloon_alert(user, "замок недоступен")
		return FALSE
	add_fingerprint(user)
	locked = !locked
	play_closet_lock_sound()
	update_appearance()
	user.log_message("[locked ? "запирает" : "отпирает"] [name]", LOG_GAME)
	balloon_alert(user, locked ? "заперто" : "отперто")
	return TRUE

/obj/structure/closet/secure_closet/cyb_evidence/proc/reserved()
	return !!reservation?.resolve()

/obj/structure/closet/secure_closet/cyb_evidence/proc/available()
	if(opened || broken || !locked || reserved())
		return FALSE
	for(var/atom/movable/thing in contents)
		if(!isitem(thing))
			return FALSE
	return !length(contents) || !!receipt

/obj/structure/closet/secure_closet/cyb_evidence/proc/store_outfit(mob/living/carbon/human/person, mob/living/officer, reason)
	if(!person.handcuffed || !locked || opened || broken || !officer.Adjacent(src) || officer.pulling != person || !officer.Adjacent(person))
		return FALSE
	if(length(contents))
		var/obj/item/cyb_evidence_bag/archive = new(drop_location())
		archive.company = company
		archive.name = "конфискат · [receipt]"
		for(var/obj/item/item in contents)
			item.forceMove(archive)
	var/list/gear = person.get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD)
	// Keep restraints until handoff. Dependent slots are emptied before their parent clothing.
	gear -= list(person.handcuffed, person.legcuffed)
	var/list/supports = list(person.wear_suit, person.back, person.wear_pants, person.w_uniform)
	gear -= supports
	var/list/retained_cards = list()
	if(company)
		supports -= list(person.wear_pants, person.w_uniform)
		for(var/obj/item/holder in list(person.wear_neck, person.belt, person.l_store, person.r_store))
			if(HAS_TRAIT(holder, TRAIT_NODROP))
				continue
			if(istype(holder, /obj/item/card/id))
				gear -= holder
				retained_cards |= holder
			else if(istype(holder, /obj/item/storage/wallet) || istype(holder, /obj/item/modular_computer/pda))
				var/obj/item/card/id/badge = holder.GetID()
				if(badge && badge.loc == holder && !HAS_TRAIT(badge, TRAIT_NODROP))
					holder.remove_id()
					retained_cards |= badge
	for(var/obj/item/support in supports)
		gear |= support
	for(var/obj/item/item as anything in gear)
		if(!item || HAS_TRAIT(item, TRAIT_NODROP))
			continue
		if(item.loc == person)
			person.transferItemToLoc(item, src)
		else if(item.loc == person.loc)
			item.forceMove(src)
	// Return the badge even if removing the last outer garment released its belt.
	for(var/obj/item/card/id/badge as anything in retained_cards)
		if(badge.loc == person || !isturf(badge.loc))
			continue
		person.equip_in_one_of_slots(badge, list(LOCATION_NECK, LOCATION_LPOCKET, LOCATION_RPOCKET), qdel_on_fail = FALSE)
	if(!company && !person.w_uniform)
		person.equip_to_slot_or_del(new /obj/item/clothing/under/rank/prisoner(person), ITEM_SLOT_ICLOTHING)
	sealed_at = world.time
	receipt = "[person.real_name] · [reason] · [round_timestamp()] · [officer.real_name]"
	name = "[initial(name)] · [person.real_name]"
	reservation = null
	update_appearance()
	officer.visible_message(span_warning("[officer] опечатывает вещи [person] в шкафу конфиската."))
	log_game("Конфискация [AREACOORD(src)] · [receipt]")
	return TRUE
