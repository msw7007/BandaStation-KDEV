/// Dedicated chemical ammunition, incompatible with ordinary revolver rounds.
#define HRSH12_CALIBER "12.7x55mm chemical"
/// Maximum chemical payload injected on impact.
#define HRSH12_PAYLOAD_VOLUME 15

/** Six-shot chemical revolver using the existing RSH-12 body and inhand sprites. */
/obj/item/gun/ballistic/revolver/hrsh12
	name = "HRSH-12 chemical revolver"
	desc = "Химический револьвер ХРШ-12. Перерабатывает шприцы в патроны объёмом до 15 единиц. Весь заряд вводится в кровь при попадании, независимо от брони."
	icon = 'modular_bandastation/weapon/icons/ranged/ballistic.dmi'
	icon_state = "rsh12"
	base_icon_state = "rsh12"
	inhand_icon_state = "rsh12"
	lefthand_file = 'modular_bandastation/weapon/icons/ranged/inhands/ballistic/lefthand.dmi'
	righthand_file = 'modular_bandastation/weapon/icons/ranged/inhands/ballistic/righthand.dmi'
	accepted_magazine_type = /obj/item/ammo_box/magazine/internal/cylinder/hrsh12

/** Convert a held syringe into one round without consuming it when the cylinder is full. */
/obj/item/gun/ballistic/revolver/hrsh12/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/reagent_containers/syringe))
		return ..()
	var/obj/item/reagent_containers/syringe/syringe = tool
	if(must_hold_to_load && !check_if_held(user))
		return ITEM_INTERACT_BLOCKING
	if(!magazine || magazine.ammo_count(FALSE) >= magazine.max_ammo)
		balloon_alert(user, "барабан полон!")
		return ITEM_INTERACT_BLOCKING
	if(!syringe.reagents?.total_volume)
		balloon_alert(user, "шприц пуст!")
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(syringe, src))
		return ITEM_INTERACT_BLOCKING
	// Unequip signals may change or remove the weapon, cylinder, or syringe.
	if(QDELETED(src) || QDELETED(syringe) || syringe.loc != src || !user.Adjacent(src) || !magazine || magazine.ammo_count(FALSE) >= magazine.max_ammo || !syringe.reagents?.total_volume)
		if(!QDELETED(syringe))
			user.put_in_hands(syringe)
		return ITEM_INTERACT_BLOCKING
	var/obj/item/ammo_casing/hrsh12/round = new(src, FALSE)
	var/source_volume = min(syringe.reagents.total_volume, HRSH12_PAYLOAD_VOLUME)
	var/multiplier = min(2, HRSH12_PAYLOAD_VOLUME / source_volume)
	if(!syringe.reagents.trans_to(round, source_volume, multiplier = multiplier, transferred_by = user))
		qdel(round)
		user.put_in_hands(syringe)
		return ITEM_INTERACT_BLOCKING
	qdel(syringe)
	if(!load_gun(round, user))
		user.put_in_hands(round)
	return ITEM_INTERACT_SUCCESS

/** The native fixed-length cylinder handles spent cases and rotation. */
/obj/item/ammo_box/magazine/internal/cylinder/hrsh12
	name = "HRSH-12 cylinder"
	ammo_type = /obj/item/ammo_casing/hrsh12
	caliber = HRSH12_CALIBER
	max_ammo = 6

/** Sealed payload; the native ready_proj() transfers it to the projectile once. */
/obj/item/ammo_casing/hrsh12
	name = "HRSH-12 chemical cartridge"
	desc = "Химический патрон для ХРШ-12. Вмещает до 15 единиц смеси."
	caliber = HRSH12_CALIBER
	projectile_type = /obj/projectile/bullet/hrsh12

/obj/item/ammo_casing/hrsh12/Initialize(mapload, prefilled = TRUE)
	. = ..()
	create_reagents(HRSH12_PAYLOAD_VOLUME, NO_REACT)
	if(prefilled)
		reagents.add_reagent(/datum/reagent/phlogiston, 1)
		reagents.add_reagent(/datum/reagent/medicine/pyroxadone, HRSH12_PAYLOAD_VOLUME - 1)

/** Delivers chemicals through armor without impact damage, wounds, or embedded shrapnel. */
/obj/projectile/bullet/hrsh12
	name = "HRSH-12 chemical bullet"
	damage = 0
	armour_penetration = 100
	sharpness = NONE
	wound_bonus = CANT_WOUND
	exposed_wound_bonus = 0
	wound_falloff_tile = 0
	embed_type = null
	shrapnel_type = null

/obj/projectile/bullet/hrsh12/Initialize(mapload)
	. = ..()
	create_reagents(HRSH12_PAYLOAD_VOLUME, NO_REACT)

/obj/projectile/bullet/hrsh12/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	if(. != BULLET_ACT_HIT || QDELETED(src) || !isliving(target) || !reagents?.total_volume)
		return
	var/mob/living/patient = target
	var/mob/operator = ismob(firer) ? firer : null
	reagents.trans_to(patient, reagents.total_volume, methods = INJECT, transferred_by = operator)

#undef HRSH12_CALIBER
#undef HRSH12_PAYLOAD_VOLUME
