/obj/item/organ/cyberimp/arm
	name = "arm-mounted implant"
	desc = "An implant that goes in your arm to improve it."
	abstract_type = /obj/item/organ/cyberimp/arm
	zone = BODY_ZONE_R_ARM
	slot = ORGAN_SLOT_RIGHT_ARM_AUG
	w_class = WEIGHT_CLASS_SMALL
	character_setup_mirror_limb = TRUE
	cp13_linked_action = TRUE
	valid_zones = list(
		BODY_ZONE_R_ARM = ORGAN_SLOT_RIGHT_ARM_AUG,
		BODY_ZONE_L_ARM = ORGAN_SLOT_LEFT_ARM_AUG,
	)
	///A ref for the arm we're taking up. Mostly for the unregister signal upon removal
	var/obj/hand

/obj/item/organ/cyberimp/arm/get_overlay_state(image_layer, obj/item/bodypart/limb)
	return "[aug_overlay][zone == BODY_ZONE_L_ARM ? "_left" : "_right"]"

/obj/item/organ/cyberimp/arm/on_mob_insert(mob/living/carbon/arm_owner)
	. = ..()
	RegisterSignal(arm_owner, COMSIG_CARBON_POST_ATTACH_LIMB, PROC_REF(on_limb_attached))
	on_limb_attached(arm_owner, arm_owner.hand_bodyparts[zone == BODY_ZONE_R_ARM ? RIGHT_HANDS : LEFT_HANDS])

/obj/item/organ/cyberimp/arm/on_mob_remove(mob/living/carbon/arm_owner)
	. = ..()
	UnregisterSignal(arm_owner, COMSIG_CARBON_POST_ATTACH_LIMB)
	on_limb_detached(hand)

/obj/item/organ/cyberimp/arm/proc/on_limb_attached(mob/living/carbon/source, obj/item/bodypart/limb)
	SIGNAL_HANDLER
	if(!limb || QDELETED(limb) || limb.body_zone != zone)
		return
	handle_attachment(limb)

/obj/item/organ/cyberimp/arm/proc/handle_attachment(obj/item/bodypart/limb)
	if(hand)
		on_limb_detached(hand)
	RegisterSignal(limb, COMSIG_BODYPART_REMOVED, PROC_REF(on_limb_detached))
	hand = limb

/obj/item/organ/cyberimp/arm/proc/on_limb_detached(obj/item/bodypart/source)
	SIGNAL_HANDLER
	if(source != hand || QDELETED(hand))
		return
	UnregisterSignal(hand, COMSIG_BODYPART_REMOVED)
	hand = null

/obj/item/organ/cyberimp/arm/toolkit
	name = "arm-mounted toolkit"
	desc = "You shouldn't see this! Adminhelp and report this as an issue on github!"
	icon_state = "toolkit_generic"
	actions_types = list(/datum/action/item_action/organ_action/toggle)
	//A list of typepaths to create and insert into ourself on init
	var/list/items_to_create = list()
	/// Used to store a list of all items inside, for multi-item implants.
	var/list/items_list = list()// I would use contents, but they shuffle on every activation/deactivation leading to interface inconsistencies.
	/// You can use this var for item path, it would be converted into an item on New().
	var/obj/item/active_item
	/// Sound played when extending
	var/extend_sound = 'sound/vehicles/mecha/mechmove03.ogg'
	/// Sound played when retracting
	var/retract_sound = 'sound/vehicles/mecha/mechmove03.ogg'
	/// Do we have a separate icon_state for the hand overlay?
	var/hand_state = TRUE
	/// Built-in tools do not retain the item traits of their portable counterparts.
	var/configure_integrated_tool = TRUE

/obj/item/organ/cyberimp/arm/toolkit/Initialize(mapload)
	. = ..()
	if(ispath(active_item))
		active_item = new active_item(src)
		items_list += WEAKREF(active_item)

	for(var/typepath in items_to_create)
		var/atom/new_item = new typepath(src)
		items_list += WEAKREF(new_item)

/obj/item/organ/cyberimp/arm/toolkit/Destroy()
	hand = null
	active_item = null
	for(var/datum/weakref/ref in items_list)
		var/obj/item/to_del = ref.resolve()
		if(!to_del)
			continue
		qdel(to_del)
	items_list.Cut()
	return ..()

/datum/action/item_action/organ_action/toggle/toolkit
	desc = "You can also activate your empty hand or the tool in your hand to open the tools radial menu."

/obj/item/organ/cyberimp/arm/toolkit/on_mob_insert(mob/living/carbon/arm_owner)
	. = ..()
	RegisterSignal(arm_owner, COMSIG_KB_MOB_DROPITEM_DOWN, PROC_REF(dropkey)) //We're nodrop, but we'll watch for the drop hotkey anyway and then stow if possible.

/obj/item/organ/cyberimp/arm/toolkit/on_mob_remove(mob/living/carbon/arm_owner)
	. = ..()
	UnregisterSignal(arm_owner, COMSIG_KB_MOB_DROPITEM_DOWN)
	Retract()

/obj/item/organ/cyberimp/arm/toolkit/handle_attachment(obj/item/bodypart/limb)
	. = ..()
	RegisterSignal(limb, COMSIG_ITEM_ATTACK_SELF, PROC_REF(on_item_attack_self))

/obj/item/organ/cyberimp/arm/toolkit/on_limb_detached(obj/item/bodypart/source)
	if(source != hand || QDELETED(hand))
		return
	UnregisterSignal(hand, list(COMSIG_BODYPART_REMOVED, COMSIG_ITEM_ATTACK_SELF))
	hand = null

/obj/item/organ/cyberimp/arm/toolkit/proc/on_item_attack_self()
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(ui_action_click))

/obj/item/organ/cyberimp/arm/toolkit/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF || !IS_ROBOTIC_ORGAN(src))
		return
	if(prob(15/severity) && owner)
		to_chat(owner, span_warning("The electromagnetic pulse causes [src] to malfunction!"))
		// give the owner an idea about why his implant is glitching
		Retract()

/obj/item/organ/cyberimp/arm/toolkit/get_overlay(image_layer, obj/item/bodypart/limb)
	if (!hand_state)
		return ..()

	var/mutable_appearance/arm_overlay = mutable_appearance(
		icon = aug_icon,
		icon_state = get_overlay_state(),
		layer = image_layer,
	)
	var/mutable_appearance/hand_overlay = mutable_appearance(
		icon = aug_icon,
		icon_state = "[get_overlay_state()]_hand",
		layer = -BODYPARTS_HIGH_LAYER,
	)
	return list(arm_overlay, hand_overlay)

/**
 * Called when the mob uses the "drop item" hotkey
 *
 * Items inside toolset implants have TRAIT_NODROP, but we can still use the drop item hotkey as a
 * quick way to store implant items. In this case, we check to make sure the user has the correct arm
 * selected, and that the item is actually owned by us, and then we'll hand off the rest to Retract()
**/
/obj/item/organ/cyberimp/arm/toolkit/proc/dropkey(mob/living/carbon/host)
	SIGNAL_HANDLER
	if(!host)
		return //How did we even get here
	if(hand != host.hand_bodyparts[host.active_hand_index])
		return //wrong hand
	if(Retract())
		return COMSIG_KB_ACTIVATED

/obj/item/organ/cyberimp/arm/toolkit/proc/Retract()
	if(!active_item || (active_item in src))
		return FALSE
	active_item.resistance_flags = active_item::resistance_flags
	if(owner)
		owner.visible_message(
			span_notice("[owner] retracts [active_item] back into [owner.p_their()] [parse_zone(zone)]."),
			span_notice("[active_item] snaps back into your [parse_zone(zone)]."),
			span_hear("You hear a short mechanical noise."),
		)

		owner.transferItemToLoc(active_item, src, TRUE)
	else
		active_item.forceMove(src)

	UnregisterSignal(active_item, COMSIG_ITEM_ATTACK_SELF)
	UnregisterSignal(active_item, COMSIG_ITEM_ATTACK_SELF_SECONDARY)
	active_item = null
	playsound(get_turf(owner), retract_sound, 50, TRUE)
	return TRUE

/obj/item/organ/cyberimp/arm/toolkit/proc/Extend(obj/item/augment)
	if(!is_implant_functional())
		if(owner)
			to_chat(owner, span_warning("The implant doesn't respond."))
		return FALSE
	var/obj/item/organ/cyberimp/arm/toolkit/partner = get_cp13_implant_partner()
	if(!(augment in src) || (partner?.active_item && partner.active_item.loc == owner))
		return FALSE
	var/mob/living/carbon/user = owner
	var/energy_cost = get_cp13_energy_cost()
	if(!try_cp13_implant_energy(feedback = TRUE))
		return FALSE

	var/side = zone == BODY_ZONE_R_ARM ? RIGHT_HANDS : LEFT_HANDS
	var/hand_index = user.get_empty_held_index_for_side(side)
	if(!hand_index)
		for(var/obj/item/held_item as anything in user.get_held_items_for_side(side, all = TRUE))
			if(!user.dropItemToGround(held_item))
				to_chat(user, span_warning("Your [held_item] interferes with [src]!"))
				continue
			to_chat(user, span_notice("You drop [held_item] to activate [src]!"))
			hand_index = user.get_empty_held_index_for_side(side)
			break
	if(!user.put_in_hand(augment, hand_index))
		user.adjust_energy_pool(energy_cost)
		return FALSE

	active_item = augment
	active_item.resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	ADD_TRAIT(active_item, TRAIT_NODROP, HAND_REPLACEMENT_TRAIT)
	if(configure_integrated_tool)
		active_item.slot_flags = null
		active_item.set_custom_materials(null)
	user.visible_message(span_notice("[user] extends [active_item] from [user.p_their()] [parse_zone(zone)]."),
		span_notice("You extend [active_item] from your [parse_zone(zone)]."),
		span_hear("You hear a short mechanical noise."))
	playsound(get_turf(user), extend_sound, 50, TRUE)

	if(length(items_list) > 1)
		RegisterSignals(active_item, list(COMSIG_ITEM_ATTACK_SELF, COMSIG_ITEM_ATTACK_SELF_SECONDARY), PROC_REF(swap_tools))
	return TRUE

/obj/item/organ/cyberimp/arm/toolkit/proc/swap_tools(active_item)
	SIGNAL_HANDLER
	Retract(active_item)
	INVOKE_ASYNC(src, PROC_REF(ui_action_click))

/obj/item/organ/cyberimp/arm/toolkit/ui_action_click()
	if(active_item)
		Retract()
		return
	var/obj/item/organ/cyberimp/arm/toolkit/partner = get_cp13_implant_partner()
	if(partner?.active_item && partner.active_item.loc == owner)
		return partner.Retract()
	if(!is_implant_functional())
		if(owner)
			to_chat(owner, span_warning("The implant doesn't respond."))
		return
	if((organ_flags & ORGAN_FAILING) || (!active_item && !contents.len))
		to_chat(owner, span_warning("The implant doesn't respond. It seems to be broken..."))
		return

	active_item = null
	if(contents.len == 1)
		Extend(contents[1])
	else
		var/list/choice_list = list()
		for(var/datum/weakref/augment_ref in items_list)
			var/obj/item/augment_item = augment_ref.resolve()
			if(!augment_item)
				items_list -= augment_ref
				continue
			choice_list[augment_item] = image(augment_item)
		var/obj/item/choice = show_radial_menu(owner, owner, choice_list)
		if(owner && owner == usr && owner.stat != DEAD && (src in owner.organs) && !active_item && (choice in contents))
			// This monster sanity check is a nice example of how bad input is.
			Extend(choice)
/obj/item/organ/cyberimp/arm/toolkit/gun/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	if(prob(30/severity) && owner && !(organ_flags & ORGAN_FAILING))
		Retract()
		owner.visible_message(span_danger("A loud bang comes from [owner]\'s [parse_zone(zone)]!"))
		playsound(get_turf(owner), 'sound/items/weapons/flashbang.ogg', 100, TRUE)
		to_chat(owner, span_userdanger("You feel an explosion erupt inside your [parse_zone(zone)] as your implant breaks!"))
		owner.adjust_fire_stacks(20)
		owner.ignite_mob()
		owner.adjust_fire_loss(25)
		organ_flags |= ORGAN_FAILING

/obj/item/organ/cyberimp/arm/toolkit/gun/laser
	name = "arm-mounted laser implant"
	desc = "A variant of the arm cannon implant that fires lethal laser beams. The cannon emerges from the subject's arm and remains inside when not in use."
	corp_manufacturer = "Benn"
	icon_state = "arm_laser"
	items_to_create = list(/obj/item/gun/energy/laser/mounted/augment)

/obj/item/organ/cyberimp/arm/toolkit/gun/laser/t2
	name = "Наручный лазер T2"
	desc = "Выдвижной лазер с усиленным лучом. Базовый урон 30."
	implant_tier = 2
	items_to_create = list(/obj/item/gun/energy/laser/mounted/augment/t2)

/obj/item/organ/cyberimp/arm/toolkit/gun/laser/t3
	name = "Наручный лазер T3"
	desc = "Выдвижной лазер с усиленным лучом. Базовый урон 35."
	implant_tier = 3
	items_to_create = list(/obj/item/gun/energy/laser/mounted/augment/t3)

/obj/item/gun/energy/laser/mounted/augment/t2
	ammo_type = list(/obj/item/ammo_casing/energy/lasergun/cp13_arm_t2)

/obj/item/gun/energy/laser/mounted/augment/t3
	ammo_type = list(/obj/item/ammo_casing/energy/lasergun/cp13_arm_t3)

/obj/item/ammo_casing/energy/lasergun/cp13_arm_t2
	projectile_type = /obj/projectile/beam/laser/cp13_arm_t2

/obj/item/ammo_casing/energy/lasergun/cp13_arm_t3
	projectile_type = /obj/projectile/beam/laser/cp13_arm_t3

/obj/projectile/beam/laser/cp13_arm_t2
	damage = 30

/obj/projectile/beam/laser/cp13_arm_t3
	damage = 35

/obj/item/organ/cyberimp/arm/toolkit/gun/taser
	name = "arm-mounted taser implant"
	desc = "A variant of the arm cannon implant that fires electrodes and disabler shots. The cannon emerges from the subject's arm and remains inside when not in use."
	corp_manufacturer = "Starlight"
	icon_state = "arm_taser"
	items_to_create = list(/obj/item/gun/energy/e_gun/advtaser/mounted)

/obj/item/organ/cyberimp/arm/toolkit/toolset
	name = "integrated toolset implant"
	desc = "A stripped-down version of the engineering cyborg toolset, designed to be installed on subject's arm. Contain advanced versions of every tool."
	corp_manufacturer = "Ryaznov"
	icon_state = "toolkit_engineering"
	aug_overlay = "toolkit_engi"
	actions_types = list(/datum/action/item_action/organ_action/toggle/toolkit)
	items_to_create = list(
		/obj/item/screwdriver/cyborg,
		/obj/item/wrench/cyborg,
		/obj/item/weldingtool/largetank/cyborg,
		/obj/item/crowbar/cyborg,
		/obj/item/wirecutters/cyborg,
		/obj/item/multitool/cyborg,
	)

//The order of the item list for this implant is not alphabetized due to it actually affecting how it shows up playerside when opening the implant
/obj/item/organ/cyberimp/arm/toolkit/paperwork
	name = "integrated paperwork implant"
	desc = "A highly sought out implant among heads of personnel, and other high up command staff in Nanotrasen. This implant allows the user to always have the tools necessary for paperwork handy"
	icon_state = "toolkit_engineering"
	aug_overlay = "toolkit_engi"
	actions_types = list(/datum/action/item_action/organ_action/toggle/toolkit)
	items_to_create = list(
		/obj/item/pen/fountain,
		/obj/item/clipboard,
		/obj/item/taperecorder,
		/obj/item/lighter,
		/obj/item/laser_pointer,
		/obj/item/stamp/mod/toolkit,
	)

/obj/item/stamp/mod/toolkit
	name = "integrated electronic stamp"

/obj/item/organ/cyberimp/arm/toolkit/paperwork/emag_act(mob/user, obj/item/card/emag/emag_card)
	for(var/datum/weakref/created_item in items_list)
		var/obj/potential_tool = created_item.resolve()
		if(istype(potential_tool, /obj/item/stamp/chameleon))
			return FALSE

	balloon_alert(user, "experimental stamp unlocked")
	items_list += WEAKREF(new /obj/item/stamp/chameleon(src))
	return TRUE

/obj/item/organ/cyberimp/arm/toolkit/toolset/emag_act(mob/user, obj/item/card/emag/emag_card)
	for(var/datum/weakref/created_item in items_list)
		var/obj/potential_knife = created_item.resolve()
		if(istype(potential_knife, /obj/item/knife/combat/cyborg))
			return FALSE

	balloon_alert(user, "integrated knife unlocked")
	items_list += WEAKREF(new /obj/item/knife/combat/cyborg(src))
	return TRUE

/obj/item/organ/cyberimp/arm/toolkit/esword
	name = "Руки богомола"
	desc = "Выдвижной клинок наносит 30 физического урона до защиты."
	corp_manufacturer = "Ryaznov"
	items_to_create = list(/obj/item/melee/energy/blade/hardlight)

/obj/item/organ/cyberimp/arm/toolkit/esword/t2
	name = "Руки богомола T2"
	desc = "Выдвижной клинок наносит 35 физического урона до защиты."
	implant_tier = 2
	items_to_create = list(/obj/item/melee/energy/blade/hardlight/mantis_t2)

/obj/item/organ/cyberimp/arm/toolkit/esword/t3
	name = "Руки богомола T3"
	desc = "Выдвижной клинок наносит 40 физического урона до защиты."
	implant_tier = 3
	items_to_create = list(/obj/item/melee/energy/blade/hardlight/mantis_t3)

/obj/item/melee/energy/blade/hardlight/mantis_t2
	force = 35

/obj/item/melee/energy/blade/hardlight/mantis_t3
	force = 40

/obj/item/organ/cyberimp/arm/toolkit/medibeam
	name = "integrated medical beamgun"
	desc = "A cybernetic implant that allows the user to project a healing beam from their hand."
	icon_state = "toolkit_surgical"
	aug_overlay = "toolkit_med"
	items_to_create = list(/obj/item/gun/medbeam)

/obj/item/organ/cyberimp/arm/toolkit/medibeam/t2
	name = "Наручный медлуч T2"
	desc = "Исцеляющий луч с дальностью до 10 клеток."
	implant_tier = 2
	items_to_create = list(/obj/item/gun/medbeam/cp13_arm_t2)

/obj/item/organ/cyberimp/arm/toolkit/medibeam/t3
	name = "Наручный медлуч T3"
	desc = "Исцеляющий луч с дальностью до 12 клеток."
	implant_tier = 3
	items_to_create = list(/obj/item/gun/medbeam/cp13_arm_t3)

/obj/item/gun/medbeam/cp13_arm_t2
	max_range = 10

/obj/item/gun/medbeam/cp13_arm_t3
	max_range = 12

/obj/item/organ/cyberimp/arm/toolkit/flash
	name = "integrated high-intensity photon projector" //Why not
	desc = "An integrated projector mounted onto a user's arm that is able to be used as a powerful flash."
	aug_overlay = "toolkit"
	items_to_create = list(/obj/item/assembly/flash/armimplant)

/obj/item/organ/cyberimp/arm/toolkit/flash/Initialize(mapload)
	. = ..()
	for(var/datum/weakref/created_item in items_list)
		var/obj/potential_flash = created_item.resolve()
		if(!istype(potential_flash, /obj/item/assembly/flash/armimplant))
			continue
		var/obj/item/assembly/flash/armimplant/flash = potential_flash
		flash.arm = WEAKREF(src)

/obj/item/organ/cyberimp/arm/toolkit/flash/Extend(obj/item/augment)
	. = ..()
	if(!.)
		return
	active_item.set_light_range(7)
	active_item.set_light_on(TRUE)

/obj/item/organ/cyberimp/arm/toolkit/flash/Retract()
	if(active_item)
		active_item.set_light_on(FALSE)
	return ..()

/obj/item/organ/cyberimp/arm/toolkit/baton
	name = "arm electrification implant"
	desc = "An illegal combat implant that allows the user to administer disabling shocks from their arm."
	corp_manufacturer = "Starlight"
	aug_overlay = "toolkit"
	items_to_create = list(/obj/item/borg/stun)

/obj/item/organ/cyberimp/arm/toolkit/combat
	name = "combat cybernetics implant"
	desc = "A powerful cybernetic implant that contains combat modules built into the user's arm."
	corp_manufacturer = "Ryaznov"
	aug_overlay = "toolkit"
	items_to_create = list(
		/obj/item/melee/energy/blade/hardlight,
		/obj/item/gun/medbeam,
		/obj/item/borg/stun,
		/obj/item/assembly/flash/armimplant,
	)

/obj/item/organ/cyberimp/arm/toolkit/combat/Initialize(mapload)
	. = ..()
	for(var/datum/weakref/created_item in items_list)
		var/obj/potential_flash = created_item.resolve()
		if(!istype(potential_flash, /obj/item/assembly/flash/armimplant))
			continue
		var/obj/item/assembly/flash/armimplant/flash = potential_flash
		flash.arm = WEAKREF(src)

/obj/item/organ/cyberimp/arm/toolkit/surgery
	name = "surgical toolset implant"
	desc = "A set of surgical tools hidden behind a concealed panel on the user's arm."
	icon_state = "toolkit_surgical"
	aug_overlay = "toolkit_med"
	actions_types = list(/datum/action/item_action/organ_action/toggle/toolkit)
	items_to_create = list(
		/obj/item/retractor/augment,
		/obj/item/hemostat/augment,
		/obj/item/cautery/augment,
		/obj/item/surgicaldrill/augment,
		/obj/item/scalpel/augment,
		/obj/item/circular_saw/augment,
		/obj/item/surgical_drapes,
	)

/obj/item/organ/cyberimp/arm/toolkit/surgery/emagged
	name = "Боевой хирургический набор"
	desc = "Скрытый наручный хирургический набор со встроенным боевым ножом."
	aug_overlay = "toolkit_med"
	items_to_create = list(
		/obj/item/retractor/augment,
		/obj/item/hemostat/augment,
		/obj/item/cautery/augment,
		/obj/item/surgicaldrill/augment,
		/obj/item/scalpel/augment,
		/obj/item/circular_saw/augment,
		/obj/item/surgical_drapes,
		/obj/item/knife/combat/cyborg,
	)

/obj/item/organ/cyberimp/arm/toolkit/surgery/cruel
	name = "Болевой хирургический набор"
	desc = "Выдвижные инструменты для болезненных операций. Ими хирург работает на 20% быстрее."
	icon_state = "toolkit_surgical_cruel"
	aug_overlay = "toolkit_med"
	actions_types = list(/datum/action/item_action/organ_action/toggle/toolkit)
	items_to_create = list(
		/obj/item/retractor/cruel/augment,
		/obj/item/hemostat/cruel/augment,
		/obj/item/cautery/cruel/augment,
		/obj/item/surgicaldrill/cruel/augment,
		/obj/item/scalpel/cruel/augment,
		/obj/item/circular_saw/cruel/augment,
		/obj/item/surgical_drapes,
	)

/obj/item/organ/cyberimp/arm/toolkit/surgery/cruel/Initialize(mapload)
	. = ..()
	for(var/datum/weakref/tool_ref as anything in items_list)
		var/obj/item/surgical_tool = tool_ref.resolve()
		if(surgical_tool)
			surgical_tool.toolspeed *= 0.8

#define DOAFTER_SOURCE_STRONGARM_INTERACTION "strongarm interaction"

// Strong-Arm Implant //

/obj/item/organ/cyberimp/arm/strongarm
	name = "Руки гориллы"
	implant_energy_cost = 4
	desc = "When implanted, this cybernetic implant will enhance the muscles of the arm to deliver more power-per-action. Install one in each arm \
		to pry open doors with your bare hands!"
	corp_manufacturer = "Ryaznov"
	icon_state = "muscle_implant"
	zone = BODY_ZONE_R_ARM
	slot = ORGAN_SLOT_RIGHT_ARM_AUG
	valid_zones = list(
		BODY_ZONE_R_ARM = ORGAN_SLOT_RIGHT_ARM_AUG,
		BODY_ZONE_L_ARM = ORGAN_SLOT_LEFT_ARM_AUG,
	)
	aug_overlay = "strongarm"

	/// The amount of damage the implant adds to the lower punching force of our arm.
	var/lower_punch_damage = 0
	/// The amount of damage the implant adds to the upper punching force of our arm.
	var/upper_punch_damage = 2
	/// The amount of punch effectiveness (AKA accuracy and crit potential) the implant adds to our arm
	var/punch_effectiveness_added = 4 // BANDASTATION MOD: Remove strong-arm lavaland fauna bane
	/// How much extra damage does our implant allow the implanted while grabbing someone and they are unable to break the grapple?
	var/bonus_grab_damage = 20
	/// Biotypes we apply an additional amount of damage too
	var/biotype_bonus_targets = MOB_SPECIAL | MOB_MINING
	/// Extra damage dealt to our targeted mobs
	var/biotype_bonus_damage = 0 // BANDASTATION MOD: Remove strong-arm lavaland fauna bane
	/// IF true, the throw attack will not smash people into walls
	var/non_harmful_throw = TRUE
	/// How far away your attack will throw your oponent
	var/attack_throw_range = 1
	/// Minimum throw power of the attack
	var/throw_power_min = 1
	/// Maximum throw power of the attack
	var/throw_power_max = 4
	/// How long will the implant malfunction if it is EMP'd
	var/emp_base_duration = 9 SECONDS
	/// How long before we get another slam punch against a human; consider that these usually come in pairs
	var/slam_cooldown_duration = 5 SECONDS
	/// Tracks how soon we can perform another slam attack
	COOLDOWN_DECLARE(slam_cooldown)
	var/applied_lower_punch_damage = 0
	var/applied_upper_punch_damage = 0
	var/applied_punch_effectiveness = 0
	var/applied_grab_damage = 0

/obj/item/organ/cyberimp/arm/strongarm/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/strongarm)

/obj/item/organ/cyberimp/arm/strongarm/on_mob_insert(mob/living/carbon/arm_owner)
	. = ..()
	if(ishuman(arm_owner)) //Sorry, only humans
		RegisterSignal(arm_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK, PROC_REF(on_attack_hand))

/obj/item/organ/cyberimp/arm/strongarm/on_mob_remove(mob/living/carbon/arm_owner)
	. = ..()
	UnregisterSignal(arm_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK)

/obj/item/organ/cyberimp/arm/strongarm/on_bodypart_insert(obj/item/bodypart/arm)
	. = ..()
	if(!implant_power_off)
		apply_arm_power(arm)

/obj/item/organ/cyberimp/arm/strongarm/on_bodypart_remove(obj/item/bodypart/arm)
	. = ..()
	clear_arm_power(arm)

/obj/item/organ/cyberimp/arm/strongarm/on_cp13_implant_power_changed(enabled)
	if(!bodypart_owner)
		return
	if(enabled)
		apply_arm_power(bodypart_owner)
	else
		clear_arm_power(bodypart_owner)

/obj/item/organ/cyberimp/arm/strongarm/proc/apply_arm_power(obj/item/bodypart/arm)
	var/synergy = get_corporate_synergy_multiplier()
	applied_lower_punch_damage = lower_punch_damage * synergy
	applied_upper_punch_damage = upper_punch_damage * synergy
	applied_punch_effectiveness = punch_effectiveness_added * synergy
	applied_grab_damage = bonus_grab_damage * synergy
	arm.unarmed_damage_low += applied_lower_punch_damage
	arm.unarmed_damage_high += applied_upper_punch_damage
	arm.unarmed_effectiveness += applied_punch_effectiveness
	arm.unarmed_grab_damage_bonus += applied_grab_damage

/obj/item/organ/cyberimp/arm/strongarm/proc/clear_arm_power(obj/item/bodypart/arm)
	arm.unarmed_damage_low -= applied_lower_punch_damage
	arm.unarmed_damage_high -= applied_upper_punch_damage
	arm.unarmed_effectiveness -= applied_punch_effectiveness
	arm.unarmed_grab_damage_bonus -= applied_grab_damage
	applied_lower_punch_damage = 0
	applied_upper_punch_damage = 0
	applied_punch_effectiveness = 0
	applied_grab_damage = 0

/obj/item/organ/cyberimp/arm/strongarm/emp_act(severity)
	. = ..()
	if((organ_flags & ORGAN_FAILING) || . & EMP_PROTECT_SELF)
		return
	owner.balloon_alert(owner, "your arm spasms wildly!")
	organ_flags |= ORGAN_FAILING
	addtimer(CALLBACK(src, PROC_REF(reboot)), 90 / severity)

/obj/item/organ/cyberimp/arm/strongarm/proc/reboot()
	organ_flags &= ~ORGAN_FAILING
	owner.balloon_alert(owner, "your arm stops spasming!")

/obj/item/organ/cyberimp/arm/strongarm/proc/on_attack_hand(mob/living/carbon/human/source, atom/target, proximity, modifiers)
	SIGNAL_HANDLER

	if(implant_power_off || source.get_active_hand() != hand || !proximity)
		return NONE
	if(!source.combat_mode || LAZYACCESS(modifiers, RIGHT_CLICK))
		return NONE
	if(!isliving(target))
		return NONE
	if(HAS_TRAIT(source, TRAIT_HULK)) //NO HULK
		return NONE
	if(!cyberpsychosis_ignores_cooldown() && !COOLDOWN_FINISHED(src, slam_cooldown) && ishuman(target))
		return NONE
	if(!source.can_unarmed_attack())
		return COMPONENT_SKIP_ATTACK

	var/mob/living/living_target = target
	var/picked_hit_type = pick("punch", "smash", "pummel", "bash", "slam")

	if(organ_flags & ORGAN_FAILING)
		if(source.body_position != LYING_DOWN && living_target != source && prob(50))
			to_chat(source, span_danger("You try to [picked_hit_type] [living_target], but lose your balance and fall!"))
			source.Knockdown(3 SECONDS)
			source.forceMove(get_turf(living_target))
		else
			to_chat(source, span_danger("Your muscles spasm!"))
			source.Paralyze(1 SECONDS)
		return COMPONENT_CANCEL_ATTACK_CHAIN

	if(!try_cp13_implant_energy())
		return NONE

	var/ground_bounce = FALSE // funny flavor. if you hit someone who's floored you slam them into the ground, breaking tiles
	var/turf/target_turf = get_turf(living_target)

	/* Damage calculations operate on the same math used in /datum/species/proc/harm():
	* Unarmed damage is randomized between an upper and lower value.
	* The lower value is determined by taking the damage value from the limb, and then increasing that value based on athletics level (min upper value)
	* The upper value is determiend by taking the damage value from the limb, and then seeing if we have the strength trait, providing extra damage.
	* The end result is that the more investment into athletics, the more precise the damage is, without necessarily increasing the potential damage.
	*/

	// Our attacking limb
	var/obj/item/bodypart/attacking_bodypart = hand
	// The upper damage, calculated first as it will be used to cap our potential lower damage.
	var/potential_upper_damage = attacking_bodypart.unarmed_damage_high + (HAS_TRAIT(source, TRAIT_STRENGTH) ? 2 : 0)
	// The lower damage, which is capped by potential_upper_damage
	var/potential_lower_damage = min(attacking_bodypart.unarmed_damage_low + (source.mind?.get_skill_level(/datum/skill/athletics) || 0), potential_upper_damage)
	// Finally, we determine the actual damage roll.
	var/potential_damage = rand(potential_lower_damage, potential_upper_damage)
	// This value is used to determine armour penetration.
	var/potential_effectiveness = attacking_bodypart.unarmed_effectiveness
	// This is a damage and penetration multiplier if our target is grabbed when we deliver our punch.
	var/potential_pummel_bonus = attacking_bodypart.unarmed_pummeling_bonus

	if(living_target.pulledby && living_target.pulledby.grab_state >= GRAB_AGGRESSIVE) // get pummeled idiot
		potential_damage *= potential_pummel_bonus
		potential_effectiveness *= potential_pummel_bonus
		if(living_target.body_position == LYING_DOWN)
			ground_bounce = TRUE

	var/is_correct_biotype = living_target.mob_biotypes & biotype_bonus_targets
	if(biotype_bonus_targets && is_correct_biotype) //If we are punching one of our special biotype targets, increase the damage floor by a factor of two.
		potential_damage += biotype_bonus_damage

	if(ishuman(target))
		var/mob/living/carbon/human/human_target = target
		if(human_target.check_block(source, potential_damage, "[source]'s' [picked_hit_type]"))
			source.do_attack_animation(target)
			playsound(living_target.loc, 'sound/items/weapons/punchmiss.ogg', 25, TRUE, -1)
			log_combat(source, target, "attempted to [picked_hit_type]", "muscle implant")
			return COMPONENT_CANCEL_ATTACK_CHAIN

	source.do_attack_animation(target, ATTACK_EFFECT_SMASH)
	playsound(living_target.loc, 'sound/items/weapons/punch1.ogg', 25, TRUE, -1)

	// Some mobs gib when killed, so we're logging early. At this point, we're definitely hitting, so...
	living_target.visible_message(
		span_danger("[source] [picked_hit_type]ed [living_target][ground_bounce ? " into [target_turf]" : ""]!"),
		span_userdanger("You're [picked_hit_type]ed by [source][ground_bounce ? " into [target_turf]" : ""]!"),
		span_hear("Вы слышите противный звук удара плоти о плоть!"),
		COMBAT_MESSAGE_RANGE,
		source,
	)

	to_chat(source, span_danger("You [picked_hit_type] [target][ground_bounce ? " into [target_turf]" : ""]!"))

	log_combat(source, target, "[picked_hit_type]ed", "muscle implant")

	if(ishuman(target))
		COOLDOWN_START(src, slam_cooldown, slam_cooldown_duration * get_cyberpunk_implant_cooldown_multiplier())

	var/target_zone = living_target.get_random_valid_zone(source.zone_selected)
	var/armor_block = living_target.run_armor_check(target_zone, MELEE, armour_penetration = potential_effectiveness)
	living_target.apply_damage(potential_damage * 2, attacking_bodypart.attack_type, target_zone, armor_block)

	if(source.body_position != LYING_DOWN && !QDELETED(living_target)) //Throw them if we are standing and we didn't somehow just completely obliterate the target
		var/atom/throw_target = get_edge_target_turf(living_target, source.dir)
		living_target.throw_at(throw_target, attack_throw_range, rand(throw_power_min,throw_power_max), source, gentle = non_harmful_throw)
		if(ground_bounce)
			if(isfloorturf(target_turf))
				var/turf/open/floor/crunched = target_turf
				crunched.crush() // crunch
	else if (ground_bounce) // Just in case our target mob somehow evaporated during this process, we still leave an obliterated tile in their wake
		if(isfloorturf(target_turf))
			var/turf/open/floor/crunched = target_turf
			crunched.crush() // again, crunch

	return COMPONENT_CANCEL_ATTACK_CHAIN

/obj/item/organ/cyberimp/arm/strike_effect
	name = "strike-effect arm implant"
	desc = "An arm implant that adds a secondary effect to unarmed strikes."
	icon_state = "muscle_implant"
	aug_overlay = "strongarm"
	chromity_overheat = 3

/obj/item/organ/cyberimp/arm/strike_effect/on_mob_insert(mob/living/carbon/arm_owner)
	. = ..()
	RegisterSignal(arm_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK, PROC_REF(on_strike))

/obj/item/organ/cyberimp/arm/strike_effect/on_mob_remove(mob/living/carbon/arm_owner)
	. = ..()
	UnregisterSignal(arm_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK)

/obj/item/organ/cyberimp/arm/strike_effect/proc/on_strike(mob/living/carbon/human/source, atom/target, proximity, modifiers)
	SIGNAL_HANDLER
	if(source.get_active_hand() != hand || !proximity || !source.combat_mode || LAZYACCESS(modifiers, RIGHT_CLICK) || !isliving(target))
		return NONE
	var/mob/living/living_target = target
	if(try_cp13_implant_energy())
		apply_strike_effect(source, living_target)
	return NONE

/obj/item/organ/cyberimp/arm/strike_effect/proc/apply_strike_effect(mob/living/carbon/human/source, mob/living/target)
	return

/obj/item/organ/cyberimp/arm/strike_effect/shock
	name = "shock arm implant"
	desc = "A contact discharge implant. Punches deal stamina shock and can stagger."
	corp_manufacturer = "Starlight"
	chromity_overheat = 5
	var/stamina_damage = 20

/obj/item/organ/cyberimp/arm/strike_effect/shock/Initialize(mapload)
	. = ..()
	stamina_damage = tier_value(list(20, 30, 45))

/obj/item/organ/cyberimp/arm/strike_effect/shock/apply_strike_effect(mob/living/carbon/human/source, mob/living/target)
	target.apply_damage(stamina_damage * get_corporate_synergy_multiplier(), STAMINA)
	target.adjust_staggered_up_to(1 SECONDS * implant_tier, 4 SECONDS)
	to_chat(source, span_danger("[capitalize(src)] discharges into [target]."))

/obj/item/organ/cyberimp/arm/strike_effect/shock/t2
	name = "shock arm implant T2"
	implant_tier = 2

/obj/item/organ/cyberimp/arm/strike_effect/shock/t3
	name = "shock arm implant T3"
	implant_tier = 3

/obj/item/organ/cyberimp/arm/strike_effect/fire
	name = "firefingers implant"
	desc = "Thermal fingertip emitters that ignite targets hit by unarmed attacks."
	corp_manufacturer = "Ryaznov"
	chromity_overheat = 4
	var/fire_stacks = 1

/obj/item/organ/cyberimp/arm/strike_effect/fire/Initialize(mapload)
	. = ..()
	fire_stacks = tier_value(list(1, 2, 3))

/obj/item/organ/cyberimp/arm/strike_effect/fire/apply_strike_effect(mob/living/carbon/human/source, mob/living/target)
	target.adjust_fire_stacks(fire_stacks * get_corporate_synergy_multiplier())
	target.ignite_mob()
	to_chat(source, span_danger("[capitalize(src)] ignites [target]."))

/obj/item/organ/cyberimp/arm/strike_effect/fire/t2
	name = "firefingers implant T2"
	implant_tier = 2

/obj/item/organ/cyberimp/arm/strike_effect/fire/t3
	name = "firefingers implant T3"
	implant_tier = 3

/obj/item/organ/cyberimp/arm/strike_effect/cold
	name = "coldfingers implant"
	desc = "Cryogenic fingertip emitters that drain stamina and body heat on unarmed hits."
	corp_manufacturer = "Ryaznov"
	chromity_overheat = 4
	var/cold_amount = 25

/obj/item/organ/cyberimp/arm/strike_effect/cold/Initialize(mapload)
	. = ..()
	cold_amount = tier_value(list(25, 45, 70))

/obj/item/organ/cyberimp/arm/strike_effect/cold/apply_strike_effect(mob/living/carbon/human/source, mob/living/target)
	var/synergy = get_corporate_synergy_multiplier()
	target.adjust_bodytemperature(-cold_amount * synergy)
	target.apply_damage(round(cold_amount * 0.4 * synergy), STAMINA)
	to_chat(source, span_danger("[capitalize(src)] chills [target]."))

/obj/item/organ/cyberimp/arm/strike_effect/cold/t2
	name = "coldfingers implant T2"
	implant_tier = 2

/obj/item/organ/cyberimp/arm/strike_effect/cold/t3
	name = "coldfingers implant T3"
	implant_tier = 3

/obj/item/organ/cyberimp/arm/strike_effect/soundstrike
	name = "\improper Soundstrike implant"
	desc = "A rare Soundhand arm implant that blasts a target backward after an unarmed strike."
	corp_manufacturer = "Starlight"
	chromity_overheat = 8

/obj/item/organ/cyberimp/arm/strike_effect/soundstrike/apply_strike_effect(mob/living/carbon/human/source, mob/living/target)
	var/synergy = get_corporate_synergy_multiplier()
	target.apply_damage((8 + 4 * implant_tier) * synergy, BRUTE)
	target.throw_at(get_edge_target_turf(target, source.dir), (3 + implant_tier) * synergy, 1, source, gentle = TRUE)
	to_chat(source, span_danger("[capitalize(src)] throws [target] with a pressure wave."))

/obj/item/organ/cyberimp/arm/soundhand
	name = "\improper Soundhand injector blade"
	desc = "A right-hand Soundhand implant with a hidden piercing blade and a sensory-disrupting injector."
	corp_manufacturer = "Starlight"
	icon_state = "arm_blade"
	zone = BODY_ZONE_R_ARM
	slot = ORGAN_SLOT_RIGHT_ARM_AUG
	character_setup_mirror_limb = FALSE
	valid_zones = list(BODY_ZONE_R_ARM = ORGAN_SLOT_RIGHT_ARM_AUG)
	aug_overlay = "toolkit"
	chromity_overheat = 10

/obj/item/organ/cyberimp/arm/soundhand/on_mob_insert(mob/living/carbon/arm_owner)
	. = ..()
	RegisterSignal(arm_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK, PROC_REF(on_soundhand_strike))

/obj/item/organ/cyberimp/arm/soundhand/on_mob_remove(mob/living/carbon/arm_owner)
	. = ..()
	UnregisterSignal(arm_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK)

/obj/item/organ/cyberimp/arm/soundhand/proc/on_soundhand_strike(mob/living/carbon/human/source, atom/target, proximity, modifiers)
	SIGNAL_HANDLER
	if(source.get_active_hand() != hand || !proximity || !source.combat_mode || LAZYACCESS(modifiers, RIGHT_CLICK) || !ishuman(target))
		return NONE
	if(!try_cp13_implant_energy())
		return NONE
	var/mob/living/carbon/human/human_target = target
	var/synergy = get_corporate_synergy_multiplier()
	human_target.apply_damage(10 * synergy, BRUTE, BODY_ZONE_CHEST, wound_bonus = 10 * synergy)
	human_target.adjust_temp_blindness_up_to(3 SECONDS, 6 SECONDS)
	var/obj/item/organ/ears/ears = human_target.get_organ_slot(ORGAN_SLOT_EARS)
	ears?.adjust_temporary_deafness(6 SECONDS)
	to_chat(source, span_danger("[capitalize(src)] pierces [human_target] and injects a sensory disruptor."))
	return NONE

/obj/item/organ/cyberimp/arm/soundray
	implant_energy_cost = 6
	name = "\improper Soundray projector"
	desc = "A rare Soundhand emitter that fires a long piercing sonic line."
	corp_manufacturer = "Starlight"
	icon_state = "arm_laser"
	aug_overlay = "toolkit"
	chromity_overheat = 8
	actions_types = list(/datum/action/item_action/organ_action/use)
	COOLDOWN_DECLARE(soundray_cooldown)

/obj/item/organ/cyberimp/arm/soundray/ui_action_click(mob/user, datum/action/source)
	if(!is_implant_functional() || (!cyberpsychosis_ignores_cooldown() && !COOLDOWN_FINISHED(src, soundray_cooldown)))
		return
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	add_chromity_overheat(20)
	var/cooldown = 12 SECONDS * get_cyberpunk_implant_cooldown_multiplier()
	COOLDOWN_START(src, soundray_cooldown, cooldown)
	var/obj/item/organ/cyberimp/arm/soundray/partner = get_cp13_implant_partner()
	if(partner)
		COOLDOWN_START(partner, soundray_cooldown, cooldown)
	var/turf/current = get_turf(owner)
	for(var/i in 1 to 20)
		current = get_step(current, owner.dir)
		if(!current)
			break
		for(var/mob/living/victim in current)
			if(victim == owner)
				continue
			victim.apply_damage(max(4, 24 - i) * get_corporate_synergy_multiplier(), BRUTE)
			victim.adjust_staggered_up_to(1 SECONDS, 4 SECONDS)
	to_chat(owner, span_danger("[capitalize(src)] releases a piercing sonic ray."))

/obj/item/organ/cyberimp/arm/soundwave
	implant_energy_cost = 8
	name = "\improper Soundwave projector"
	desc = "A rare Soundhand emitter that fires a short, wide sonic cone."
	corp_manufacturer = "Starlight"
	icon_state = "arm_laser"
	aug_overlay = "toolkit"
	chromity_overheat = 9
	actions_types = list(/datum/action/item_action/organ_action/use)
	COOLDOWN_DECLARE(soundwave_cooldown)

/obj/item/organ/cyberimp/arm/soundwave/ui_action_click(mob/user, datum/action/source)
	if(!is_implant_functional() || (!cyberpsychosis_ignores_cooldown() && !COOLDOWN_FINISHED(src, soundwave_cooldown)))
		return
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	add_chromity_overheat(25)
	var/cooldown = 15 SECONDS * get_cyberpunk_implant_cooldown_multiplier()
	COOLDOWN_START(src, soundwave_cooldown, cooldown)
	var/obj/item/organ/cyberimp/arm/soundwave/partner = get_cp13_implant_partner()
	if(partner)
		COOLDOWN_START(partner, soundwave_cooldown, cooldown)
	for(var/turf/checked_turf in view(7, owner))
		if(get_dir(owner, checked_turf) != owner.dir && get_dist(owner, checked_turf) > 1)
			continue
		var/distance = max(1, get_dist(owner, checked_turf))
		for(var/mob/living/victim in checked_turf)
			if(victim == owner)
				continue
			victim.apply_damage(max(6, 28 - distance * 3) * get_corporate_synergy_multiplier(), BRUTE)
			victim.adjust_staggered_up_to(2 SECONDS, 5 SECONDS)
	to_chat(owner, span_danger("[capitalize(src)] releases a crushing sonic cone."))

/datum/status_effect/organ_set_bonus/strongarm
	id = "organ_set_bonus_strongarm"
	organs_needed = 2
	bonus_activate_text = span_notice("Your improved arms allow you to open airlocks by force with your bare hands!")
	bonus_deactivate_text = span_notice("You can no longer force open airlocks with your bare hands.")
	required_biotype = NONE

/datum/status_effect/organ_set_bonus/strongarm/enable_bonus(obj/item/organ/inserted_organ)
	. = ..()
	if(!.)
		return
	owner.AddElement(/datum/element/door_pryer, pry_time = 6 SECONDS, interaction_key = DOAFTER_SOURCE_STRONGARM_INTERACTION)

/datum/status_effect/organ_set_bonus/strongarm/disable_bonus(obj/item/organ/removed_organ)
	. = ..()
	owner.RemoveElement(/datum/element/door_pryer, pry_time = 6 SECONDS, interaction_key = DOAFTER_SOURCE_STRONGARM_INTERACTION)

#undef DOAFTER_SOURCE_STRONGARM_INTERACTION

/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher
	name = "Наручный гранатомёт"
	desc = "Выдвижной однозарядный гранатомёт. Максимальная дальность 5 клеток."
	icon_state = "arm_laser"
	chromity_overheat = 5
	items_to_create = list(/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm)

/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher/t2
	name = "Наручный гранатомёт T2"
	desc = "Выдвижной однозарядный гранатомёт. Максимальная дальность 7 клеток."
	implant_tier = 2
	items_to_create = list(/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm/t2)

/obj/item/organ/cyberimp/arm/toolkit/grenade_launcher/t3
	name = "Наручный гранатомёт T3"
	desc = "Выдвижной однозарядный гранатомёт. Максимальная дальность 9 клеток."
	implant_tier = 3
	items_to_create = list(/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm/t3)

/obj/item/ammo_box/magazine/internal/grenadelauncher/cp13_empty
	start_empty = TRUE

/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm
	name = "наручный гранатомёт"
	spawn_magazine_type = /obj/item/ammo_box/magazine/internal/grenadelauncher/cp13_empty
	var/shooting_range = 5

/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm/t2
	shooting_range = 7

/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm/t3
	shooting_range = 9

/obj/item/gun/ballistic/revolver/grenadelauncher/unrestricted/cp13_arm/process_fire(atom/target, mob/living/user, message = TRUE, params = null, zone_override = "", bonus_spread = 0)
	if(!target || target.z != user.z || get_dist(target, user) > shooting_range)
		user.balloon_alert(user, "цель вне дальности")
		return FALSE
	return ..()

/mob/living
	/// Set while a garrote is secured in this mob's two-handed grip.
	var/obj/item/cp13_garrote/cp13_garrote

/obj/item/cp13_garrote
	name = "удавка"
	desc = "Позволяет сразу взять цель двумя руками за шею и заглушить её голос, пока удерживается захват."
	icon = 'icons/obj/stack_objects.dmi'
	icon_state = "coil"
	inhand_icon_state = "coil_yellow"
	w_class = WEIGHT_CLASS_TINY
	var/datum/weakref/grabber_ref
	var/datum/weakref/victim_ref

/obj/item/cp13_garrote/Destroy()
	release_wire(return_item = FALSE)
	return ..()

/obj/item/cp13_garrote/proc/stow_for_grab(mob/living/grabber)
	return grabber.temporarilyRemoveItemFromInventory(src)

/obj/item/cp13_garrote/proc/return_to_grabber(mob/living/grabber)
	if(!QDELETED(grabber) && loc == grabber && !grabber.put_in_hands(src))
		forceMove(grabber.drop_location())

/obj/item/cp13_garrote/proc/can_start_wire_grab(mob/living/victim, mob/living/user)
	if(!istype(victim) || victim == user || victim.stat == DEAD || !user.Adjacent(victim) || user.incapacitated || user.pulling || user.cp13_garrote)
		return FALSE
	var/hand_index = user.get_held_index_of_item(src)
	if(!hand_index || !user.has_hand_for_held_index(hand_index))
		return FALSE
	for(var/free_index in user.get_empty_held_indexes())
		if(user.has_hand_for_held_index(free_index))
			return TRUE
	user.balloon_alert(user, "нужна вторая свободная рука")
	return FALSE

/obj/item/cp13_garrote/attack(mob/living/victim, mob/living/user, list/modifiers, list/attack_modifiers)
	if(!can_start_wire_grab(victim, user) || !stow_for_grab(user))
		return TRUE
	if(!user.start_pulling(victim, supress_message = TRUE))
		return_to_grabber(user)
		return TRUE
	user.set_cyberpunk_grab_zone(BODY_ZONE_PRECISE_NECK)
	user.setGrabState(GRAB_TWOHANDED)
	if(user.pulling != victim || user.grab_state < GRAB_TWOHANDED)
		user.stop_pulling()
		return_to_grabber(user)
		return TRUE
	grabber_ref = WEAKREF(user)
	victim_ref = WEAKREF(victim)
	user.cp13_garrote = src
	ADD_TRAIT(victim, TRAIT_MUTE, REF(src))
	RegisterSignal(user, COMSIG_ATOM_NO_LONGER_PULLING, PROC_REF(on_release_wire))
	RegisterSignal(victim, COMSIG_QDELETING, PROC_REF(on_release_wire))
	user.visible_message(span_warning("[user] затягивает удавку на шее [victim]."))
	log_combat(user, victim, "restrained with", src)
	return TRUE

/obj/item/cp13_garrote/proc/on_release_wire()
	SIGNAL_HANDLER
	release_wire()

/obj/item/cp13_garrote/proc/release_wire(return_item = TRUE)
	var/mob/living/grabber = grabber_ref?.resolve()
	var/mob/living/victim = victim_ref?.resolve()
	victim_ref = null
	grabber_ref = null
	if(victim)
		UnregisterSignal(victim, COMSIG_QDELETING)
		REMOVE_TRAIT(victim, TRAIT_MUTE, REF(src))
	if(grabber)
		UnregisterSignal(grabber, COMSIG_ATOM_NO_LONGER_PULLING)
		if(grabber.cp13_garrote == src)
			grabber.cp13_garrote = null
		if(return_item)
			addtimer(CALLBACK(src, PROC_REF(return_to_grabber), grabber), 0, TIMER_DELETE_ME)

/obj/item/cp13_garrote/monowire
	name = "моноструна"
	desc = "Захватывает цель вплотную. ПКМ по цели на расстоянии наносит удар струной."
	var/strike_damage = 12
	var/datum/weakref/implant_ref

/obj/item/cp13_garrote/monowire/t2
	strike_damage = 16

/obj/item/cp13_garrote/monowire/t3
	strike_damage = 20

/obj/item/cp13_garrote/monowire/stow_for_grab(mob/living/grabber)
	var/obj/item/organ/cyberimp/arm/toolkit/monowire/implant = implant_ref?.resolve()
	if(implant?.owner != grabber || !implant.try_cp13_implant_energy(feedback = TRUE))
		return FALSE
	return implant.Retract()

/obj/item/cp13_garrote/monowire/ranged_interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	var/mob/living/victim = interacting_with
	if(!istype(victim) || victim == user || victim.stat == DEAD || victim.z != user.z || get_dist(user, victim) > 3 || user.incapacitated || !can_see(user, victim, 3))
		return ITEM_INTERACT_BLOCKING
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		return ITEM_INTERACT_BLOCKING
	var/obj/item/organ/cyberimp/arm/toolkit/monowire/implant = implant_ref?.resolve()
	if(implant?.owner != user || !implant.try_cp13_implant_energy(feedback = TRUE))
		return ITEM_INTERACT_BLOCKING
	var/zone = deprecise_zone(user.zone_selected)
	var/armor = victim.run_armor_check(zone, MELEE)
	victim.apply_damage(strike_damage, BRUTE, zone, armor, sharpness = SHARP_EDGED)
	user.changeNext_move(CLICK_CD_MELEE)
	user.do_attack_animation(victim)
	log_combat(user, victim, "lashed with", src)
	return ITEM_INTERACT_SUCCESS

/obj/item/organ/cyberimp/arm/toolkit/monowire
	name = "Моноструна"
	desc = "Вблизи действует как удавка. ПКМ наносит 12 физического урона на расстоянии до трёх клеток."
	items_to_create = list(/obj/item/cp13_garrote/monowire)
	implant_energy_cost = 4
	chromity_overheat = 4

/obj/item/organ/cyberimp/arm/toolkit/monowire/t2
	name = "Моноструна T2"
	desc = "Вблизи действует как удавка. ПКМ наносит 16 физического урона на расстоянии до трёх клеток."
	items_to_create = list(/obj/item/cp13_garrote/monowire/t2)
	implant_tier = 2

/obj/item/organ/cyberimp/arm/toolkit/monowire/t3
	name = "Моноструна T3"
	desc = "Вблизи действует как удавка. ПКМ наносит 20 физического урона на расстоянии до трёх клеток."
	items_to_create = list(/obj/item/cp13_garrote/monowire/t3)
	implant_tier = 3

/obj/item/organ/cyberimp/arm/toolkit/monowire/Initialize(mapload)
	. = ..()
	for(var/obj/item/cp13_garrote/monowire/wire as anything in contents)
		wire.implant_ref = WEAKREF(src)

/obj/item/organ/cyberimp/arm/toolkit/monowire/on_mob_remove(mob/living/carbon/arm_owner, special, movement_flags)
	if(arm_owner.cp13_garrote in contents)
		arm_owner.stop_pulling()
	return ..()
