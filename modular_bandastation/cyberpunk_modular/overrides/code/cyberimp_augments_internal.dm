// Cyberpunk modular override for code/modules/surgery/organs/internal/cyberimp/augments_internal.dm.
// Core file stays upstream-clean; this file loads late and replaces modified cyberware procs/types.


/obj/item/organ/cyberimp
	name = "cybernetic implant"
	desc = "A state-of-the-art implant that improves a baseline's functionality."
	abstract_type = /obj/item/organ/cyberimp
	organ_flags = ORGAN_ROBOTIC
	implant_flags = IMPLANT_REQUIRES_NEURAL
	failing_desc = "seems to be broken."
	chromity_overheat = 10
	implant_energy_cost = 2
	/// Both versions use one shared activation when installed on opposite limbs.
	var/cp13_linked_action = FALSE
	/// Cyberpunk content tier. Most old implants stay tier 1 unless a subtype overrides this.
	var/implant_tier = 1
	/// Cyberpunk implant manufacturer used for neural-interface corporate synergy.
	var/corp_manufacturer = "independent"
	/// Original slot used in saved character modification keys before a slot move.
	var/character_setup_legacy_slot

/obj/item/organ/cyberimp/Initialize(mapload)
	. = ..()
	if (aug_overlay)
		bodypart_aug = new(src)

/obj/item/organ/cyberimp/Destroy()
	. = ..()
	QDEL_NULL(bodypart_aug)

/obj/item/organ/cyberimp/get_overlay_state()
	return aug_overlay

/obj/item/organ/cyberimp/get_overlay(image_layer, obj/item/bodypart/limb)
	. = list()
	. += image(icon = aug_icon, icon_state = get_overlay_state(), layer = image_layer)
	if (emissive_overlay)
		. += emissive_appearance(aug_icon, "[get_overlay_state()]_e", limb.owner || limb, image_layer)

/obj/item/organ/cyberimp/on_bodypart_insert(obj/item/bodypart/limb)
	. = ..()
	if (bodypart_aug)
		limb.add_bodypart_overlay(bodypart_aug)

/obj/item/organ/cyberimp/on_bodypart_remove(obj/item/bodypart/limb)
	. = ..()
	if (bodypart_aug)
		limb.remove_bodypart_overlay(bodypart_aug)

/datum/bodypart_overlay/augment
	layers = EXTERNAL_ADJACENT
	draw_on_husks = HUSK_OVERLAY_NORMAL

/datum/bodypart_overlay/augment/New(obj/item/organ/cyberimp/implant)
	. = ..()
	src.implant = implant

/datum/bodypart_overlay/augment/Destroy(force)
	implant = null
	return ..()

/datum/bodypart_overlay/augment/icon_render_key(obj/item/bodypart/limb)
	. = ..()
	if(!implant)
		return
	. += implant.get_overlay_state()

/datum/bodypart_overlay/augment/get_overlay(layer, obj/item/bodypart/limb)
	if(!implant)
		return list()
	var/list/imageset = implant.get_overlay(layer, limb)
	if(blocks_emissive == EMISSIVE_BLOCK_NONE || !limb)
		return imageset

	var/list/all_images = list()
	for(var/image/overlay as anything in imageset)
		all_images += overlay
		all_images += emissive_blocker(overlay.icon, overlay.icon_state, limb, layer = overlay.layer, alpha = overlay.alpha)

	return all_images

/obj/item/organ/cyberimp/feel_for_damage(self_aware)
	// No feeling in implants (yet?)
	return ""

/obj/item/organ/cyberimp/proc/tier_value(list/values, use_synergy = FALSE)
	if(!length(values))
		return null
	var/value = values[clamp(implant_tier, 1, length(values))]
	if(use_synergy && isnum(value))
		return value * get_corporate_synergy_multiplier()
	return value

/obj/item/organ/cyberimp/get_cp13_implant_partner(mob/living/carbon/receiver = owner)
	if(!cp13_linked_action || !receiver)
		return null
	var/opposite_slot
	switch(slot)
		if(ORGAN_SLOT_LEFT_ARM_AUG)
			opposite_slot = ORGAN_SLOT_RIGHT_ARM_AUG
		if(ORGAN_SLOT_RIGHT_ARM_AUG)
			opposite_slot = ORGAN_SLOT_LEFT_ARM_AUG
		if(ORGAN_SLOT_LEFT_LEG_AUG)
			opposite_slot = ORGAN_SLOT_RIGHT_LEG_AUG
		if(ORGAN_SLOT_RIGHT_LEG_AUG)
			opposite_slot = ORGAN_SLOT_LEFT_LEG_AUG
	if(!opposite_slot)
		return null
	var/obj/item/organ/cyberimp/partner = receiver.get_organ_slot(opposite_slot)
	return partner?.type == type ? partner : null

/obj/item/organ/cyberimp/proc/get_cp13_linked_action_source()
	if(is_implant_functional() && (!cp13_linked_action || (bodypart_owner && !bodypart_owner.bodypart_disabled)))
		return src
	var/obj/item/organ/cyberimp/partner = get_cp13_implant_partner()
	if(partner?.is_implant_functional() && partner.bodypart_owner && !partner.bodypart_owner.bodypart_disabled)
		return partner
	return null

/obj/item/organ/cyberimp/proc/is_cp13_pair_secondary()
	return (slot == ORGAN_SLOT_RIGHT_ARM_AUG || slot == ORGAN_SLOT_RIGHT_LEG_AUG) && get_cp13_implant_partner()

/obj/item/organ/cyberimp/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	var/obj/item/organ/cyberimp/partner = get_cp13_implant_partner()
	if(!partner)
		return
	var/obj/item/organ/cyberimp/secondary = is_cp13_pair_secondary() ? src : partner
	for(var/datum/action/action as anything in secondary.actions)
		action.Remove(receiver)

/obj/item/organ/cyberimp/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	var/obj/item/organ/cyberimp/partner = get_cp13_implant_partner(organ_owner)
	if(!partner)
		return
	for(var/datum/action/action as anything in partner.actions)
		action.Grant(organ_owner)

/obj/item/organ/cyberimp/proc/can_skill_interface_toggle()
	if(istype(src, /obj/item/organ/cyberimp/brain/neural_interface))
		return FALSE
	return length(actions_types) > 0

/obj/item/organ/cyberimp/proc/get_skill_interface_action_label()
	return null

/obj/item/organ/cyberimp/proc/get_skill_interface_active()
	if("active" in vars)
		return !!vars["active"]
	return FALSE

/obj/item/organ/cyberimp/proc/cyberpsychosis_ignores_cooldown()
	return owner?.cyberpsychosis_active || owner?.has_cyberpunk_status_effect("cyberpsychosis")

/obj/item/organ/cyberimp/proc/skill_interface_toggle(mob/living/user)
	if(!can_skill_interface_toggle())
		return FALSE
	if(owner != user)
		return FALSE
	var/obj/item/organ/cyberimp/actual_implant = get_cp13_linked_action_source()
	if(!actual_implant || user.cyberdemon_implants_blocked())
		to_chat(user, span_warning("[capitalize(src)] doesn't respond."))
		return FALSE
	actual_implant.ui_action_click(user, null)
	return TRUE

/datum/movespeed_modifier/cyberimp_sandevistan
	variable = TRUE

/datum/movespeed_modifier/cyberimp_adrenaline
	variable = TRUE

/datum/movespeed_modifier/cyberimp_subdermal_armor
	variable = TRUE

/datum/movespeed_modifier/cyberimp_leg_speed
	variable = TRUE

//[[[[BRAIN]]]]

/obj/item/organ/cyberimp/brain
	name = "cybernetic brain implant"
	desc = "Injectors of extra sub-routines for the brain."
	zone = BODY_ZONE_HEAD
	w_class = WEIGHT_CLASS_TINY

/obj/item/organ/cyberimp/brain/emp_act(severity)
	. = ..()
	if(isnull(owner) || (. & EMP_PROTECT_SELF))
		return
	if(emp_immobilize_duration > 0)
		owner.Immobilize(emp_immobilize_duration / severity)
	if(emp_stun_duration > 0)
		owner.Stun(emp_stun_duration / severity)
		to_chat(owner, span_warning("Your body seizes up!"))

/obj/item/organ/cyberimp/brain/neural_interface
	name = "neural interface implant"
	desc = "The central neural bridge between the brain, chrome, memories and the Net."
	icon_state = "brain_implant"
	slot = ORGAN_SLOT_NEURAL_IMPLANT
	implant_flags = IMPLANT_NEURAL_INTERFACE
	emp_stun_duration = 0
	chromity_overheat = 0
	actions_types = list(/datum/action/item_action/organ_action/use, /datum/action/item_action/organ_action/citylink)
	/// Legal key used by direct interfaces to bypass this neural implant's ice.
	var/cryptographic_key
	/// Configurable digital ice bound to this neural interface.
	var/datum/cyber_ice/neural_ice
	/// One-use Veil reward keys remembered by this neural interface.
	var/list/veil_reward_keys = list()
	/// Whether the user-facing skill interface is currently enabled.
	var/skill_interface_enabled = TRUE
	/// The MODlink endpoint, created on the first accepted Citylink call.
	var/datum/mod_link/citylink_modlink
	var/obj/item/cyberspace_engram_chip/engram_chip
	/// Shared by data shards in this interface and skillchips in the brain.
	var/chip_capacity = 4

/obj/item/organ/cyberimp/brain/neural_interface/Initialize(mapload)
	. = ..()
	if(!cryptographic_key)
		cryptographic_key = generate_neural_cryptokey()
	neural_ice = new()
	refresh_ice_model()

/obj/item/organ/cyberimp/brain/neural_interface/Destroy()
	engram_chip?.disconnect_host()
	GLOB.cyberspace_neural_interfaces -= src
	QDEL_NULL(citylink_modlink)
	QDEL_NULL(neural_ice)
	veil_reward_keys = null
	return ..()

/obj/item/organ/cyberimp/brain/neural_interface/requires_neural_implant()
	return FALSE

/obj/item/organ/cyberimp/brain/neural_interface/is_implant_functional()
	if(!..())
		return FALSE
	return has_living_brain()

/obj/item/organ/cyberimp/brain/neural_interface/on_life(seconds_per_tick)
	. = ..()
	if(!owner || owner.stat == DEAD || damage <= 0)
		return
	var/repaired_amount = min(damage, NEURAL_INTERFACE_SELF_REPAIR_PER_SECOND * seconds_per_tick)
	if(repaired_amount <= 0)
		return
	apply_organ_damage(-repaired_amount)
	add_organ_pain(repaired_amount * NEURAL_INTERFACE_SELF_REPAIR_PAIN_MULTIPLIER)

/obj/item/organ/cyberimp/brain/neural_interface/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	if(!cryptographic_key)
		cryptographic_key = generate_neural_cryptokey()
	receiver.corp_align = corp_manufacturer == "independent" ? null : corp_manufacturer
	RegisterSignal(receiver, COMSIG_ATOM_EXAMINE, PROC_REF(citylink_examine))
	GLOB.cyberspace_neural_interfaces |= src

/obj/item/organ/cyberimp/brain/neural_interface/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	for(var/obj/item/cyberdemon_disk/shard as anything in get_memory_shards())
		shard.forceMove(organ_owner.drop_location())
	engram_chip?.disconnect_host()
	GLOB.cyberspace_neural_interfaces -= src
	neural_ice?.clear_interference()
	citylink_modlink?.end_call()
	organ_owner?.mind?.end_citylink_ringing()
	. = ..()
	if(organ_owner)
		UnregisterSignal(organ_owner, COMSIG_ATOM_EXAMINE)
	if(organ_owner?.corp_align == corp_manufacturer)
		organ_owner.corp_align = null

/obj/item/organ/cyberimp/brain/neural_interface/proc/has_living_brain()
	var/obj/item/organ/brain = owner?.get_organ_slot(ORGAN_SLOT_BRAIN)
	return !isnull(brain) && !(brain.organ_flags & ORGAN_FAILING) && brain.damage < brain.maxHealth

/obj/item/organ/cyberimp/brain/neural_interface/proc/generate_neural_cryptokey()
	return uppertext(copytext(md5("[REF(src)]-[world.realtime]-[rand(1, 999999)]"), 1, 17))

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice() as /datum/cyber_ice
	if(!neural_ice)
		neural_ice = new()
	return neural_ice

/obj/item/organ/cyberimp/brain/neural_interface/proc/refresh_ice_model()
	var/datum/cyber_ice/ice = get_ice()
	return ice.configure_model(get_starting_neural_ice_model(corp_manufacturer))

/obj/item/organ/cyberimp/brain/neural_interface/proc/set_ice_model(model)
	return get_ice().configure_model(model)

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice_chromity_penalty()
	var/penalty = get_ice().get_chromity_penalty()
	return round(penalty)

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice_timer_duration(hacking_skill = 0)
	var/timer_duration = get_ice().get_timer_duration(hacking_skill)
	return max(1, round(timer_duration))

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice_grid_size(hacking_skill = 0)
	return get_ice().get_grid_size(hacking_skill)

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice_sequence_length(hacking_skill = 0)
	return get_ice().get_sequence_length(hacking_skill, get_ice_grid_size(hacking_skill))

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice_reserve()
	return get_ice().current_reserve

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_ice_max_reserve()
	return get_ice().get_max_reserve()

/obj/item/organ/cyberimp/brain/neural_interface/proc/set_ice_distribution(timer, size, sequence, reserve)
	return get_ice().set_distribution(timer, size, sequence, reserve)

/obj/item/organ/cyberimp/brain/neural_interface/proc/open_ice_configuration(mob/living/user)
	if(!user)
		return FALSE
	var/datum/cyber_ice_configurator/configurator = new(src, owner)
	configurator.ui_interact(user)
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/has_cryptographic_key(key)
	return !isnull(key) && key == cryptographic_key

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_cryptographic_key()
	if(!cryptographic_key)
		cryptographic_key = generate_neural_cryptokey()
	return cryptographic_key

/obj/item/organ/cyberimp/brain/neural_interface/proc/remember_veil_reward_key(key, level = 1)
	if(!key || is_veil_reward_key_redeemed(key))
		return FALSE
	if(!veil_reward_keys)
		veil_reward_keys = list()
	veil_reward_keys[key] = max(1, round(level))
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/remove_veil_reward_key(key)
	if(!veil_reward_keys || !key)
		return FALSE
	if(!(key in veil_reward_keys))
		return FALSE
	veil_reward_keys -= key
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/choose_veil_reward_key(mob/user)
	if(!length(veil_reward_keys))
		to_chat(user, span_warning("[src] has no remembered Veil reward keys."))
		return null
	var/list/options = list()
	for(var/key in veil_reward_keys)
		if(is_veil_reward_key_redeemed(key))
			veil_reward_keys -= key
			continue
		options["[key] (L[veil_reward_keys[key]])"] = key
	if(!length(options))
		to_chat(user, span_warning("[src] has no usable Veil reward keys."))
		return null
	var/choice = tgui_input_list(user, "Choose a Veil reward key.", "Veil reward memory", options)
	return choice ? options[choice] : null

/obj/item/organ/cyberimp/brain/neural_interface/proc/restart_neural_ice()
	get_ice().restart()
	to_chat(owner, span_notice("ЛЁД перезапущен. Посторонние подключения сброшены."))

/obj/item/organ/cyberimp/brain/neural_interface/proc/start_ice_hack(mob/living/hacker, provided_key = null, atom/projection)
	if(!hacker || !is_implant_functional())
		return null
	if(has_cryptographic_key(provided_key))
		to_chat(hacker, span_notice("Cryptographic key accepted. ICE bypassed."))
		return TRUE
	var/datum/cyber_ice_hack_session/session = new(hacker, get_ice(), owner, hacker.get_cyber_hacking_skill())
	if(projection)
		session.neural_projection = projection
		session.connection = hacker.cyberspace_session
	session.ui_interact(hacker)
	return session

/obj/item/organ/cyberimp/brain/neural_interface/ui_action_click()
	var/mob/living/carbon/user = owner
	if(!is_implant_functional())
		if(user)
			to_chat(user, span_warning("Нейроинтерфейс не отвечает."))
		return
	var/obj/item/held = user.get_active_held_item()
	if(istype(held, /obj/item/cp13_ice_reset))
		var/obj/item/cp13_ice_reset/chip = held
		chip.activate(user)
		return
	playsound(user, 'sound/items/taperecorder/tape_flip.ogg', 20, vary = TRUE)
	if(!do_after(user, 1.5 SECONDS, user) || owner != user || !is_implant_functional() || held != user.get_active_held_item())
		return
	if(held)
		return install_neural_chip(user)
	var/list/choices = list()
	for(var/list/chip as anything in chip_data())
		choices["[length(choices) + 1] · [chip["name"]]"] = chip["ref"]
	if(!length(choices))
		user.balloon_alert(user, "разъёмы пусты")
		return
	var/choice = length(choices) == 1 ? choices[1] : tgui_input_list(user, "Что извлечь?", "Нейроинтерфейс", choices)
	if(choice && owner == user)
		return eject_neural_chip(user, choices[choice])

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_memory_shards()
	var/list/shards = list()
	for(var/obj/item/cyberdemon_disk/shard in contents)
		shards += shard
	return shards

/obj/item/organ/cyberimp/brain/neural_interface/proc/get_memory_shard()
	RETURN_TYPE(/obj/item/cyberdemon_disk)
	var/obj/item/cyberdemon_disk/selected = owner?.mind?.cyberpunk_memory_disk_ref?.resolve()
	if(selected && selected.loc == src)
		return selected
	return locate(/obj/item/cyberdemon_disk) in contents

/obj/item/organ/cyberimp/brain/neural_interface/proc/chip_data()
	var/list/chips = list()
	var/obj/item/cyberdemon_disk/selected = get_memory_shard()
	for(var/obj/item/cyberdemon_disk/shard in contents)
		chips += list(list(
			"name" = shard.port_label(),
			"ref" = REF(shard),
			"shard" = TRUE,
			"selected" = shard == selected,
		))
	var/obj/item/organ/brain/brain = owner?.get_organ_slot(ORGAN_SLOT_BRAIN)
	for(var/obj/item/skillchip/chip as anything in brain?.skillchips)
		chips += list(list("name" = chip.name, "ref" = REF(chip)))
	return chips

/obj/item/organ/cyberimp/brain/neural_interface/proc/install_neural_chip(mob/living/user)
	if(!user || user != owner || user.incapacitated || !is_implant_functional())
		return FALSE
	var/obj/item/held = user.get_active_held_item()
	if(!istype(held, /obj/item/skillchip) && !istype(held, /obj/item/cyberdemon_disk))
		to_chat(user, span_warning("Возьмите в активную руку щепку или чип навыка."))
		return FALSE
	var/obj/item/organ/brain/brain = user.get_organ_slot(ORGAN_SLOT_BRAIN)
	if(!brain || brain.get_used_skillchip_slots() >= chip_capacity)
		to_chat(user, span_warning("Все разъёмы заняты. Извлеките чип или щепку."))
		return FALSE
	if(istype(held, /obj/item/skillchip))
		return insert_skillchip(held)
	var/obj/item/cyberdemon_disk/shard = held
	if(!user.transferItemToLoc(shard, src))
		return FALSE
	if(user.mind)
		user.mind.cyberpunk_memory_disk_ref = WEAKREF(shard)
		shard.load_memory_archive(user)
	to_chat(user, span_notice("Щепка подключена к нейроинтерфейсу."))
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/eject_neural_chip(mob/living/carbon/user, chip_ref)
	if(!user || user != owner || user.incapacitated || !is_implant_functional() || !chip_ref)
		return FALSE
	var/obj/item/chip = locate(chip_ref)
	if(!istype(chip) || QDELETED(chip))
		return FALSE
	if(istype(chip, /obj/item/cyberdemon_disk))
		if(chip.loc != src)
			return FALSE
	else
		var/obj/item/organ/brain/brain = user.get_organ_slot(ORGAN_SLOT_BRAIN)
		var/obj/item/skillchip/skill = chip
		if(!istype(skill) || !(skill in brain?.skillchips) || !user.remove_skillchip(skill, silent = FALSE))
			return FALSE
		if(!skill.removable)
			qdel(skill)
			return TRUE
	chip.forceMove(user.drop_location())
	user.put_in_hands(chip)
	playsound(user, 'sound/machines/click.ogg', 10, vary = TRUE)
	to_chat(user, span_notice("Извлечено из нейроинтерфейса: [chip]."))
	return TRUE

/obj/item/organ/cyberimp/brain/neural_interface/proc/insert_skillchip(obj/item/skillchip/skillchip)
	var/fail_string = owner.implant_skillchip(skillchip, force = FALSE)
	if(fail_string)
		to_chat(owner, span_warning(fail_string))
		playsound(owner, 'sound/machines/buzz/buzz-sigh.ogg', 10, vary = TRUE)
		return FALSE

	var/refail_string = skillchip.try_activate_skillchip(silent = FALSE, force = FALSE)
	if(refail_string)
		to_chat(owner, span_warning(refail_string))
		playsound(owner, 'sound/machines/buzz/buzz-two.ogg', 10, vary = TRUE)
		return TRUE

	playsound(owner, 'sound/machines/chime.ogg', 10, vary = TRUE)
	return TRUE

/obj/item/organ/cyberimp/brain/operating_system
	name = "neural operating system"
	desc = "A brain-grade combat operating system. Only one such system should be installed into the active CNS hardpoint."
	icon_state = "brain_implant"
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	emp_stun_duration = 0
	actions_types = list(/datum/action/item_action/organ_action/toggle)
	var/active = FALSE
	var/active_duration = 8 SECONDS
	var/active_overheat_floor = 0
	COOLDOWN_DECLARE(os_cooldown)

/obj/item/organ/cyberimp/brain/operating_system/ui_action_click()
	if(active)
		deactivate_os()
		return
	activate_os()

/obj/item/organ/cyberimp/brain/operating_system/proc/activate_os()
	if(!is_implant_functional())
		if(owner)
			to_chat(owner, span_warning("[capitalize(src)] doesn't respond."))
		return FALSE
	if(!cyberpsychosis_ignores_cooldown() && !COOLDOWN_FINISHED(src, os_cooldown))
		to_chat(owner, span_warning("[capitalize(src)] is still cooling down."))
		return FALSE
	if(!try_cp13_implant_energy(feedback = TRUE))
		return FALSE
	active = TRUE
	COOLDOWN_START(src, os_cooldown, 45 SECONDS * get_cyberpunk_implant_cooldown_multiplier())
	add_chromity_overheat(active_overheat_floor)
	set_chromity_active_overheat_floor(active_overheat_floor)
	addtimer(CALLBACK(src, PROC_REF(deactivate_os)), active_duration, TIMER_UNIQUE | TIMER_OVERRIDE)
	to_chat(owner, span_notice("[capitalize(src)] comes online."))
	return TRUE

/obj/item/organ/cyberimp/brain/operating_system/proc/deactivate_os()
	if(!active)
		return
	active = FALSE
	set_chromity_active_overheat_floor(0)
	if(owner)
		to_chat(owner, span_notice("[capitalize(src)] disengages."))

/obj/item/organ/cyberimp/brain/operating_system/Remove(mob/living/carbon/implant_owner, special, movement_flags)
	deactivate_os()
	return ..()

/obj/item/organ/cyberimp/brain/operating_system/sandevistan
	name = "\improper Sandevistan reflex OS"
	desc = "An active neural OS that accelerates the user and leaves visual afterimages. High-tier models are brutally hot."
	corp_manufacturer = "Benn"
	implant_energy_cost = 8
	active_duration = 6 SECONDS
	active_overheat_floor = 35
	var/active_speed_mod = -0.25
	COOLDOWN_DECLARE(afterimage_cooldown)

/obj/item/organ/cyberimp/brain/operating_system/sandevistan/activate_os()
	active_speed_mod = tier_value(list(-0.25, -0.6, -1), TRUE)
	active_overheat_floor = tier_value(list(35, 55, 80))
	. = ..()
	if(.)
		owner.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/cyberimp_sandevistan, multiplicative_slowdown = active_speed_mod)
		owner.add_actionspeed_modifier(/datum/actionspeed_modifier/cp13_sandevistan)
		RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_sandevistan_move))

/obj/item/organ/cyberimp/brain/operating_system/sandevistan/proc/on_sandevistan_move(mob/living/carbon/wearer, atom/old_loc)
	SIGNAL_HANDLER
	if(!active || !isturf(old_loc) || !isturf(wearer.loc) || old_loc == wearer.loc || get_dist(old_loc, wearer) != 1)
		return
	if(!COOLDOWN_FINISHED(src, afterimage_cooldown))
		return
	COOLDOWN_START(src, afterimage_cooldown, 0.2 SECONDS)
	new /obj/effect/temp_visual/decoy/fading(old_loc, wearer, 150)

/datum/actionspeed_modifier/cp13_sandevistan
	multiplicative_slowdown = -0.2

/obj/item/organ/cyberimp/brain/operating_system/sandevistan/deactivate_os()
	if(owner)
		UnregisterSignal(owner, COMSIG_MOVABLE_MOVED)
		owner.remove_movespeed_modifier(/datum/movespeed_modifier/cyberimp_sandevistan)
		owner.remove_actionspeed_modifier(/datum/actionspeed_modifier/cp13_sandevistan)
	return ..()

/obj/item/organ/cyberimp/brain/operating_system/sandevistan/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_MOVABLE_MOVED)
	organ_owner.remove_movespeed_modifier(/datum/movespeed_modifier/cyberimp_sandevistan)
	organ_owner.remove_actionspeed_modifier(/datum/actionspeed_modifier/cp13_sandevistan)
	deactivate_os()
	return ..()

/obj/item/organ/cyberimp/brain/operating_system/sandevistan/t2
	name = "\improper Sandevistan reflex OS T2"
	implant_tier = 2

/obj/item/organ/cyberimp/brain/operating_system/sandevistan/t3
	name = "\improper Sandevistan reflex OS T3"
	implant_tier = 3

/obj/item/organ/cyberimp/brain/operating_system/berserk
	name = "\improper Berserk motor OS"
	desc = "An active neural OS that overdrives unarmed and strength-based combat formulas. It runs cooler than reflex acceleration."
	corp_manufacturer = "Ryaznov"
	implant_energy_cost = 6
	active_duration = 10 SECONDS
	active_overheat_floor = 12
	var/unarmed_damage_multiplier = 1.5

/obj/item/organ/cyberimp/brain/operating_system/berserk/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignal(organ_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK, PROC_REF(on_berserk_unarmed))

/obj/item/organ/cyberimp/brain/operating_system/berserk/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	UnregisterSignal(organ_owner, COMSIG_LIVING_EARLY_UNARMED_ATTACK)

/obj/item/organ/cyberimp/brain/operating_system/berserk/activate_os()
	unarmed_damage_multiplier = tier_value(list(1.5, 2, 2.5), TRUE)
	active_overheat_floor = tier_value(list(12, 18, 24))
	return ..()

/obj/item/organ/cyberimp/brain/operating_system/berserk/proc/on_berserk_unarmed(mob/living/carbon/human/source, atom/target, proximity, modifiers)
	if(!active || !proximity || !isliving(target) || LAZYACCESS(modifiers, RIGHT_CLICK))
		return NONE
	var/mob/living/living_target = target
	var/bonus_damage = max(1, round(source.get_attribute_value(ATTRIBUTE_STRENGTH) * (unarmed_damage_multiplier - 1)))
	living_target.apply_damage(bonus_damage, BRUTE, living_target.get_random_valid_zone(source.zone_selected))
	to_chat(source, span_danger("Berserk overdrive adds [bonus_damage] force to your hit."))
	return NONE

/obj/item/organ/cyberimp/brain/operating_system/berserk/t2
	name = "\improper Berserk motor OS T2"
	implant_tier = 2

/obj/item/organ/cyberimp/brain/operating_system/berserk/t3
	name = "\improper Berserk motor OS T3"
	implant_tier = 3

/obj/item/organ/cyberimp/brain/operating_system/eagle
	name = "\improper Kowalski Eagle targeting OS"
	desc = "An active targeting OS that stabilizes ranged fire. Weapon hooks read its spread reduction from the user's brain implant."
	corp_manufacturer = "Ryaznov"
	active_duration = 12 SECONDS
	active_overheat_floor = 30
	var/spread_reduction = 0.33

/obj/item/organ/cyberimp/brain/operating_system/eagle/activate_os()
	spread_reduction = min(1, tier_value(list(0.33, 0.66, 1), TRUE))
	active_overheat_floor = tier_value(list(30, 45, 60))
	. = ..()
	if(.)
		to_chat(owner, span_notice("Targeting solution stabilized by [round(spread_reduction * 100)]%."))

/obj/item/organ/cyberimp/brain/operating_system/eagle/t2
	name = "\improper Kowalski Eagle targeting OS T2"
	implant_tier = 2

/obj/item/organ/cyberimp/brain/operating_system/eagle/t3
	name = "\improper Kowalski Eagle targeting OS T3"
	implant_tier = 3

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck
	name = "Сетевая ОС с кибердеком"
	desc = "Сетевая ОС с кибердеком на 6 единиц памяти. Запускает демонов без ручной деки."
	slot = ORGAN_SLOT_NETWORK_OS
	character_setup_legacy_slot = ORGAN_SLOT_OS
	var/deck_memory_capacity = CYBER_DECK_DEFAULT_MEMORY
	corp_manufacturer = "Benn"
	icon_state = "brain_implant"
	// Open from the neural interface. Do not inherit the combat OS toggle.
	actions_types = null
	var/obj/item/clothing/gloves/cyberdeck/implant_proxy/internal_deck

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/Initialize(mapload)
	. = ..()
	ensure_internal_deck()

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/Destroy()
	QDEL_NULL(internal_deck)
	return ..()

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	ensure_internal_deck()
	internal_deck.forceMove(receiver)
	internal_deck.register_middleclick_owner(receiver)
	internal_deck.sync_demon_actions(receiver)

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	if(internal_deck)
		internal_deck.unregister_middleclick_owner(organ_owner)
		internal_deck.clear_demon_actions(organ_owner)
		internal_deck.forceMove(src)

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/ui_action_click()
	if(!is_implant_functional() || owner.cyberdemon_implants_blocked())
		if(owner)
			to_chat(owner, span_warning("Встроенная дека не отвечает."))
		return FALSE
	ensure_internal_deck()
	internal_deck.ui_interact(owner)
	return TRUE

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/proc/ensure_internal_deck()
	if(internal_deck)
		return internal_deck
	internal_deck = new(src)
	internal_deck.memory_capacity = deck_memory_capacity
	return internal_deck

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2
	name = "Сетевая ОС с кибердеком T2"
	desc = "Встроенный кибердек на 9 единиц памяти. Память расширяется Ex-Disk."
	implant_tier = 2
	deck_memory_capacity = 9

/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t3
	name = "Сетевая ОС с кибердеком T3"
	desc = "Встроенный кибердек на 12 единиц памяти. Память расширяется Ex-Disk."
	implant_tier = 3
	deck_memory_capacity = CYBER_DECK_MAX_MEMORY

/obj/item/organ/cyberimp/utility
	name = "utility implant"
	desc = "A simple chrome frame reserved for a future specialized implant."
	abstract_type = /obj/item/organ/cyberimp/utility
	icon_state = "implant-toolkit"
	chromity_overheat = 2

/obj/item/organ/cyberimp/utility/jaw
	name = "iron jaw"
	desc = "A reinforced jaw assembly. Its current model is mostly structural chrome with limited active function."
	slot = ORGAN_SLOT_NECK_AUG
	zone = BODY_ZONE_PRECISE_NECK

/obj/item/organ/cyberimp/utility/skull
	name = "reinforced skull"
	desc = "Шанс ослабить травму головы 15%. Уменьшает тряску камеры на 20% и длительность головокружения на 15%."
	slot = ORGAN_SLOT_NECK_AUG
	zone = BODY_ZONE_PRECISE_NECK
	implant_flags = IMPLANT_PASSIVE
	var/wound_resistance_chance = 15
	var/wound_damage_multiplier = 0.75
	var/camera_shake_multiplier = 0.8
	var/vertigo_duration_multiplier = 0.85

/obj/item/organ/cyberimp/utility/skull/t2
	name = "Укреплённый череп T2"
	desc = "Шанс ослабить травму головы 25%. Уменьшает тряску камеры на 35% и длительность головокружения на 30%."
	implant_tier = 2
	wound_resistance_chance = 25
	wound_damage_multiplier = 0.65
	camera_shake_multiplier = 0.65
	vertigo_duration_multiplier = 0.7

/obj/item/organ/cyberimp/utility/skull/t3
	name = "Укреплённый череп T3"
	desc = "Шанс ослабить травму головы 35%. Уменьшает тряску камеры на 50% и длительность головокружения на 45%."
	implant_tier = 3
	wound_resistance_chance = 35
	wound_damage_multiplier = 0.55
	camera_shake_multiplier = 0.5
	vertigo_duration_multiplier = 0.55

/mob/living/proc/get_cp13_skull_reinforcement()
	RETURN_TYPE(/obj/item/organ/cyberimp/utility/skull)
	var/obj/item/organ/cyberimp/utility/skull/skull = get_organ_slot(ORGAN_SLOT_NECK_AUG)
	if(istype(skull) && !istype(skull, /obj/item/organ/cyberimp/utility/skull/subdermal_armor) && iscarbon(src) && skull.is_implant_functional())
		return skull
	return null

/obj/item/organ/cyberimp/utility/eyelids
	name = "eyelid HUD mount"
	desc = "A low-power eyelid mount for future optics and HUD modules."
	slot = ORGAN_SLOT_EYELID_AUG
	zone = BODY_ZONE_HEAD

/obj/item/organ/cyberimp/utility/neck
	name = "Шейное реле"
	desc = "Напрямую подключается к соседней консоли или серверу и открывает интерфейс ICE без погружения в Сеть."
	slot = ORGAN_SLOT_NECK_AUG
	zone = BODY_ZONE_PRECISE_NECK
	actions_types = list(/datum/action/item_action/organ_action/cp13_neck_relay)

/datum/action/item_action/organ_action/cp13_neck_relay
	name = "Подключить шейное реле"
	desc = "Выбрать соседнее устройство с защитой ICE."

/obj/item/organ/cyberimp/utility/neck/get_skill_interface_action_label()
	return "Подключиться"

/obj/item/organ/cyberimp/utility/neck/ui_action_click()
	if(!is_implant_functional())
		return
	var/mob/living/carbon/wearer = owner
	var/list/devices = list()
	for(var/obj/device in view(1, wearer))
		if(is_cyberspace_ice_hack_target(device))
			devices[device] = image(device.icon, icon_state = device.icon_state)
	if(!length(devices))
		wearer.balloon_alert(wearer, "рядом нет устройства с ICE")
		return
	var/obj/selected = show_radial_menu(wearer, wearer, devices)
	if(!selected || QDELETED(selected) || owner != wearer || !is_implant_functional() || !(selected in view(1, wearer)))
		return
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	for(var/datum/cyberspace_node/local_node as anything in layer?.nodes)
		if(local_node.source_z == selected.z && (selected in local_node.get_live_objects()))
			if(try_cp13_implant_energy(feedback = TRUE))
				local_node.start_object_ice_hack(wearer, selected, src)
			return
	wearer.balloon_alert(wearer, "у устройства нет доступного порта")

/obj/item/organ/cyberimp/utility/chest
	name = "chest hardpoint"
	desc = "A reinforced chest hardpoint for future torso modules."
	slot = ORGAN_SLOT_CHEST_AUG
	zone = BODY_ZONE_CHEST

/obj/item/organ/cyberimp/utility/belly
	name = "abdominal hardpoint"
	desc = "A reinforced abdominal hardpoint for future metabolism and storage modules."
	slot = ORGAN_SLOT_BELLY_AUG
	zone = BODY_ZONE_PRECISE_GROIN

/obj/item/organ/cyberimp/brain/neural_interface/retune_implant()
	. = ..()
	if(. && !cryptographic_key)
		cryptographic_key = generate_neural_cryptokey()

/obj/item/organ/cyberimp/brain/anti_drop
	name = "anti-drop implant"
	desc = "This cybernetic motor implant reinforces grip strength. Twitch ear to lock held items."
	corp_manufacturer = "Ryaznov"
	icon_state = "brain_implant_antidrop"
	var/grip_strength_multiplier = 1.25
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	actions_types = list(/datum/action/item_action/organ_action/toggle)

/obj/item/organ/cyberimp/brain/anti_drop/Initialize(mapload)
	. = ..()
	grip_strength_multiplier = tier_value(list(1.25, 1.6, 2))

/obj/item/organ/cyberimp/brain/anti_drop/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	grip_strength_multiplier = tier_value(list(1.25, 1.6, 2), TRUE)

/obj/item/organ/cyberimp/brain/anti_drop/ui_action_click()
	if(!is_implant_functional())
		if(owner)
			to_chat(owner, span_warning("[capitalize(src)] doesn't respond."))
		return
	active = !active
	if(active)
		var/list/hold_list = owner.get_empty_held_indexes()
		if(LAZYLEN(hold_list) == owner.held_items.len)
			to_chat(owner, span_notice("You are not holding any items, your hands relax..."))
			active = FALSE
			return
		if(!try_cp13_implant_energy(feedback = TRUE))
			active = FALSE
			return
		for(var/obj/item/held_item as anything in owner.held_items)
			if(!held_item)
				continue
			stored_items += held_item
			to_chat(owner, span_notice("Your [owner.get_held_index_name(owner.get_held_index_of_item(held_item))]'s grip tightens."))
			ADD_TRAIT(held_item, TRAIT_NODROP, IMPLANT_TRAIT)
			RegisterSignal(held_item, COMSIG_ITEM_DROPPED, PROC_REF(on_held_item_dropped))
	else
		release_items()
		to_chat(owner, span_notice("Your hands relax..."))


/obj/item/organ/cyberimp/brain/anti_drop/emp_act(severity)
	. = ..()
	if(!owner || . & EMP_PROTECT_SELF)
		return
	var/range = severity ? 10 : 5
	var/atom/throw_target
	if(active)
		release_items()
	for(var/obj/item/stored_item as anything in stored_items)
		throw_target = pick(oview(range))
		stored_item.throw_at(throw_target, range, 2)
		to_chat(owner, span_warning("Your [owner.get_held_index_name(owner.get_held_index_of_item(stored_item))] spasms and throws \the [stored_item]!"))
	stored_items = list()


/obj/item/organ/cyberimp/brain/anti_drop/release_items()
	for(var/obj/item/stored_item as anything in stored_items)
		REMOVE_TRAIT(stored_item, TRAIT_NODROP, IMPLANT_TRAIT)
		UnregisterSignal(stored_item, COMSIG_ITEM_DROPPED)
	stored_items = list()


/obj/item/organ/cyberimp/brain/anti_drop/Remove(mob/living/carbon/implant_owner, special, movement_flags)
	if(active)
		ui_action_click()
	..()

/obj/item/organ/cyberimp/brain/anti_drop/on_held_item_dropped(obj/item/source, mob/user)
	REMOVE_TRAIT(source, TRAIT_NODROP, IMPLANT_TRAIT)
	UnregisterSignal(source, COMSIG_ITEM_DROPPED)
	stored_items -= source

/obj/item/organ/cyberimp/brain/anti_drop/t2
	name = "anti-drop implant T2"
	implant_tier = 2

/obj/item/organ/cyberimp/brain/anti_drop/t3
	name = "anti-drop implant T3"
	implant_tier = 3

/obj/item/organ/cyberimp/brain/anti_stun
	name = "CNS rebooter implant"
	desc = "This implant will automatically give you back control over your central nervous system, reducing downtime when stunned."
	corp_manufacturer = "Ryaznov"
	icon_state = "brain_implant_rebooter"
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	var/reboot_cooldown = 60 SECONDS


/obj/item/organ/cyberimp/brain/anti_stun/t2
	name = "CNS Rebooter T2"
	desc = "Сбрасывает оглушение и даёт 8 секунд защиты. Базовая перезарядка 50 секунд."
	implant_tier = 2
	stun_cap_amount = 0.75 SECONDS
	stun_resistance_time = 8 SECONDS
	reboot_cooldown = 50 SECONDS


/obj/item/organ/cyberimp/brain/anti_stun/t3
	name = "CNS Rebooter T3"
	desc = "Сбрасывает оглушение и даёт 10 секунд защиты. Базовая перезарядка 40 секунд."
	implant_tier = 3
	stun_cap_amount = 0.5 SECONDS
	stun_resistance_time = 10 SECONDS
	reboot_cooldown = 40 SECONDS

/obj/item/organ/cyberimp/brain/anti_stun/on_signal(datum/source, amount)
	if(is_implant_functional() && amount > 0)
		addtimer(CALLBACK(src, PROC_REF(clear_stuns)), stun_cap_amount, TIMER_UNIQUE|TIMER_OVERRIDE)

/obj/item/organ/cyberimp/brain/anti_stun/on_stamcrit(datum/source)
	if(is_implant_functional())
		addtimer(CALLBACK(src, PROC_REF(clear_stuns)), stun_cap_amount, TIMER_UNIQUE|TIMER_OVERRIDE)

/obj/item/organ/cyberimp/brain/anti_stun/clear_stuns()
	if(!is_implant_functional() || (!cyberpsychosis_ignores_cooldown() && !COOLDOWN_FINISHED(src, implant_cooldown)))
		return

	if(!try_cp13_implant_energy())
		return
	owner.SetStun(0)
	owner.SetKnockdown(0)
	owner.SetImmobilized(0)
	owner.SetParalyzed(0)
	owner.set_stamina_loss(0)
	addtimer(CALLBACK(owner, TYPE_PROC_REF(/mob/living, set_stamina_loss), 0), stun_resistance_time)

	do_sparks(5, TRUE, src)

	give_stun_buffs(owner)
	addtimer(CALLBACK(src, PROC_REF(remove_stun_buffs), owner), stun_resistance_time)

	var/reboot_interval = reboot_cooldown * get_cyberpunk_implant_passive_interval_multiplier()
	COOLDOWN_START(src, implant_cooldown, reboot_interval)
	addtimer(CALLBACK(src, PROC_REF(implant_ready)), reboot_interval)

/obj/item/organ/cyberimp/brain/anti_stun/implant_ready()
	if(owner)
		to_chat(owner, span_purple("Your rebooter implant is ready."))

/obj/item/organ/cyberimp/brain/anti_stun/give_stun_buffs(mob/living/give_to = owner)
	give_to.add_traits(list(TRAIT_STUNIMMUNE, TRAIT_BATON_RESISTANCE), REF(src))
	give_to.add_movespeed_mod_immunities(REF(src), /datum/movespeed_modifier/damage_slowdown)

/obj/item/organ/cyberimp/brain/anti_stun/remove_stun_buffs(mob/living/remove_from = owner)
	remove_from.remove_traits(list(TRAIT_STUNIMMUNE, TRAIT_BATON_RESISTANCE), REF(src))
	remove_from.remove_movespeed_mod_immunities(REF(src), /datum/movespeed_modifier/damage_slowdown)

/obj/item/organ/cyberimp/brain/anti_stun/emp_act(severity)
	. = ..()
	if((organ_flags & ORGAN_FAILING) || . & EMP_PROTECT_SELF)
		return
	organ_flags |= ORGAN_FAILING
	addtimer(CALLBACK(src, PROC_REF(reboot)), 90 / severity)

/obj/item/organ/cyberimp/brain/anti_stun/reboot()
	organ_flags &= ~ORGAN_FAILING
	implant_ready()

/obj/item/organ/cyberimp/brain/surgical_processor
	name = "surgical processor implant"
	desc = "A cybernetic brain implant that assists surgical motion, timing, and procedure recall."
	corp_manufacturer = "Ryaznov"
	icon_state = "brain_implant_antidrop"
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	emp_stun_duration = 0 SECONDS
	emp_immobilize_duration = 4 SECONDS
	var/surgery_speed_multiplier = 1.15
	var/surgery_failure_reduction = 5

/obj/item/organ/cyberimp/brain/surgical_processor/examine(mob/user)
	. = ..()
	. += span_info("Уменьшает время операций и шанс ошибки. Стандартный набор продвинутых процедур загружен на всех моделях.")

/obj/item/organ/cyberimp/brain/surgical_processor/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(istype(interacting_with, /obj/item/disk/surgery) || istype(interacting_with, /obj/machinery/computer/operating))
		return load_surgeries(user, interacting_with)
	return NONE

/obj/item/organ/cyberimp/brain/surgical_processor/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/disk/surgery))
		return load_surgeries(user, tool)
	return NONE

/obj/item/organ/cyberimp/brain/surgical_processor/check_surgery(datum/source, atom/movable/operating_on, list/operations)
	if(is_implant_functional())
		if(cp13_signal_mode == "invert")
			to_chat(owner, span_warning("Хирургический процессор • Нет совместимых процедур для выбранной зоны."))
			return
		operations |= loaded_surgeries

/obj/item/organ/cyberimp/brain/surgical_processor/emp_act(severity)
	. = ..()
	if(isnull(owner) || (. & EMP_PROTECT_SELF))
		return

	var/obj/item/organ/surgeon_brain = owner.get_organ_by_type(/obj/item/organ/brain)
	surgeon_brain.apply_organ_damage(20 / severity, maximum = 120)


	var/duration = (30 SECONDS) / severity
	if(owner.mob_mood?.mood_modifier > 0)
		// forced insanity - reset to "only a little crazy" after
		owner.mob_mood.set_sanity(SANITY_INSANE)
		addtimer(CALLBACK(owner.mob_mood, TYPE_PROC_REF(/datum/mood, reset_sanity), SANITY_UNSTABLE + 10), duration, TIMER_DELETE_ME)
		// and some moodlets to sell the sanity loss
		owner.add_mood_event("surgery_emp", /datum/mood_event/surgery_emp_active)
		addtimer(CALLBACK(owner, TYPE_PROC_REF(/mob/living, add_mood_event), "surgery_emp", /datum/mood_event/surgery_emp_expired), duration, TIMER_DELETE_ME)

	// causes the surgeon to go crazy and start stabbing people
	owner.apply_status_effect(/datum/status_effect/forced_combat, duration, (rand(8, 16) / severity))
	to_chat(owner, span_boldwarning("Your surgical processor malfunctions, giving you an overwhelming urge to incise, saw, and stitch!"))

/datum/mood_event/surgery_emp_active
	description = "THE PATIENT WILL NOT SURVIVE UNLESS THE OPERATION IS COMPLETE!"
	mood_change = -90
	timeout = 1 MINUTES
	special_screen_obj = "mood_despair"

/datum/mood_event/surgery_emp_expired
	description = "I lost control - Thankfully it's over now."
	timeout = 5 MINUTES

/obj/item/organ/cyberimp/brain/surgical_processor
	loaded_surgeries = list(
		/datum/surgery_operation/basic/tend_wounds/combo/upgraded/master,
		/datum/surgery_operation/limb/bioware/cortex_folding,
		/datum/surgery_operation/limb/bioware/cortex_folding/mechanic,
		/datum/surgery_operation/limb/bioware/cortex_imprint,
		/datum/surgery_operation/limb/bioware/cortex_imprint/mechanic,
		/datum/surgery_operation/limb/bioware/ligament_hook,
		/datum/surgery_operation/limb/bioware/ligament_hook/mechanic,
		/datum/surgery_operation/limb/bioware/ligament_reinforcement,
		/datum/surgery_operation/limb/bioware/ligament_reinforcement/mechanic,
		/datum/surgery_operation/limb/bioware/muscled_veins,
		/datum/surgery_operation/limb/bioware/muscled_veins/mechanic,
		/datum/surgery_operation/limb/bioware/nerve_grounding,
		/datum/surgery_operation/limb/bioware/nerve_grounding/mechanic,
		/datum/surgery_operation/limb/bioware/nerve_splicing,
		/datum/surgery_operation/limb/bioware/nerve_splicing/mechanic,
		/datum/surgery_operation/limb/bioware/vein_threading,
		/datum/surgery_operation/limb/bioware/vein_threading/mechanic,
		/datum/surgery_operation/organ/brainwash,
		/datum/surgery_operation/organ/brainwash/mechanic,
		/datum/surgery_operation/organ/pacify,
		/datum/surgery_operation/organ/pacify/mechanic,
	)

/obj/item/organ/cyberimp/brain/surgical_processor/t2
	name = "surgical processor implant T2"
	implant_tier = 2
	surgery_speed_multiplier = 1.3
	surgery_failure_reduction = 10

/obj/item/organ/cyberimp/brain/surgical_processor/t3
	name = "surgical processor implant T3"
	implant_tier = 3
	surgery_speed_multiplier = 1.5
	surgery_failure_reduction = 15

/obj/item/organ/cyberimp/brain/neurostabilizer
	name = "\improper Samantas neurostabilizer"
	desc = "A psychosomatic regulator that reduces the practical force of negative mood effects."
	corp_manufacturer = "Starlight"
	icon_state = "brain_implant"
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	chromity_overheat = 2
	var/negative_mood_multiplier = 0.85
	COOLDOWN_DECLARE(mood_filter_window)

/obj/item/organ/cyberimp/brain/neurostabilizer/proc/get_powered_mood_multiplier()
	if(!is_implant_functional())
		return 1
	if(COOLDOWN_FINISHED(src, mood_filter_window))
		if(!try_cp13_implant_energy(0.5))
			return 1
		COOLDOWN_START(src, mood_filter_window, 3 SECONDS)
	return cp13_signal_mode == "invert" ? 2 - negative_mood_multiplier : negative_mood_multiplier

/obj/item/organ/cyberimp/brain/neurostabilizer/Initialize(mapload)
	. = ..()
	negative_mood_multiplier = tier_value(list(0.85, 0.7, 0.5))

/obj/item/organ/cyberimp/brain/neurostabilizer/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()
	negative_mood_multiplier = max(0.1, 1 - ((1 - tier_value(list(0.85, 0.7, 0.5))) * get_corporate_synergy_multiplier()))

/obj/item/organ/cyberimp/brain/neurostabilizer/t2
	name = "\improper Samantas neurostabilizer T2"
	implant_tier = 2

/obj/item/organ/cyberimp/brain/neurostabilizer/t3
	name = "\improper Samantas neurostabilizer T3"
	implant_tier = 3

/obj/item/organ/cyberimp/brain/pain_editor
	name = "Редактор боли"
	desc = "Подавляет непроизвольные реакции на боль, болевое падение и отключение конечности. Травмы, сама боль и риск остановки сердца сохраняются."
	icon_state = "brain_implant"
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 3
	implant_energy_cost = 2
	COOLDOWN_DECLARE(pain_filter_window)

/mob/living/proc/cp13_pain_editor_blocks_reaction()
	var/obj/item/organ/cyberimp/brain/pain_editor/editor = get_organ_slot(ORGAN_SLOT_OS)
	if(!istype(editor) || !editor.is_implant_functional())
		return FALSE
	if(!COOLDOWN_FINISHED(editor, pain_filter_window))
		return TRUE
	if(!editor.try_cp13_implant_energy())
		return FALSE
	COOLDOWN_START(editor, pain_filter_window, 1 SECONDS)
	return TRUE

/obj/item/organ/cyberimp/utility/skull/subdermal_armor
	name = "subdermal armor lattice"
	desc = "Подкожная броня головы, торса и биологических конечностей. Защищает от ближних ударов, пуль и лазеров. Модуль ставится в шею."
	corp_manufacturer = "Ryaznov"
	implant_flags = IMPLANT_REQUIRES_NEURAL | IMPLANT_PASSIVE | IMPLANT_EXTERNAL
	chromity_overheat = 2
	var/armor_value = 8
	var/speed_penalty = 0.05
	var/style_penalty = 2

/obj/item/organ/cyberimp/utility/skull/subdermal_armor/Initialize(mapload)
	. = ..()
	armor_value = tier_value(list(8, 14, 22))
	speed_penalty = tier_value(list(0.05, 0.1, 0.18))

/obj/item/organ/cyberimp/utility/skull/subdermal_armor/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	armor_value = tier_value(list(8, 14, 22), TRUE)
	on_cp13_implant_power_changed(!implant_power_off)

/obj/item/organ/cyberimp/utility/skull/subdermal_armor/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	organ_owner.remove_movespeed_modifier(/datum/movespeed_modifier/cyberimp_subdermal_armor)

/obj/item/organ/cyberimp/utility/skull/subdermal_armor/on_cp13_implant_power_changed(enabled)
	if(enabled)
		owner.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/cyberimp_subdermal_armor, multiplicative_slowdown = speed_penalty)
	else
		owner.remove_movespeed_modifier(/datum/movespeed_modifier/cyberimp_subdermal_armor)

/obj/item/organ/cyberimp/utility/skull/subdermal_armor/t2
	name = "subdermal armor lattice T2"
	implant_tier = 2

/obj/item/organ/cyberimp/utility/skull/subdermal_armor/t3
	name = "subdermal armor lattice T3"
	implant_tier = 3

/obj/item/organ/cyberimp/utility/skull/opticamo_surface
	name = "opticamo surface"
	desc = "Оптическая маскировка кожи на 20 секунд. После выключения требуется 25 секунд на перезарядку."
	slot = ORGAN_SLOT_SKIN
	zone = BODY_ZONE_CHEST
	corp_manufacturer = "Benn"
	chromity_overheat = 6
	var/invisibility_strength = 0.35
	var/camo_duration = 20 SECONDS
	actions_types = list(/datum/action/item_action/organ_action/cp13_optical_camo)
	var/active_camo = FALSE
	COOLDOWN_DECLARE(camo_cooldown)

/datum/action/item_action/organ_action/cp13_optical_camo
	name = "Оптическая маскировка"
	desc = "Включить или выключить маскировку кожи."

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/get_skill_interface_active()
	return active_camo

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/ui_action_click()
	if(active_camo)
		end_opticamo(owner)
		return
	if(!is_implant_functional() || !COOLDOWN_FINISHED(src, camo_cooldown))
		return
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	active_camo = TRUE
	add_chromity_overheat(7)
	owner.add_filter("cp13_optical_camo", 2, list("type" = "color", "color" = list(
		1, 0, 0, 0,
		0, 1, 0, 0,
		0, 0, 1, 0,
		0, 0, 0, 1 - invisibility_strength,
		0, 0, 0, 0,
	)))
	addtimer(CALLBACK(src, PROC_REF(end_opticamo), owner), camo_duration, TIMER_UNIQUE | TIMER_OVERRIDE)

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/proc/end_opticamo(mob/living/carbon/wearer)
	if(!active_camo)
		return
	active_camo = FALSE
	COOLDOWN_START(src, camo_cooldown, 25 SECONDS)
	wearer?.remove_filter("cp13_optical_camo")

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	end_opticamo(organ_owner)
	return ..()

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/emp_act(severity)
	. = ..()
	if(!(. & EMP_PROTECT_SELF))
		end_opticamo(owner)

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/Initialize(mapload)
	. = ..()
	invisibility_strength = min(1, tier_value(list(0.35, 0.6, 0.85)))

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	invisibility_strength = min(1, tier_value(list(0.35, 0.6, 0.85), TRUE))

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/t2
	name = "opticamo surface T2"
	desc = "Оптическая маскировка кожи на 40 секунд. После выключения требуется 25 секунд на перезарядку."
	implant_tier = 2
	camo_duration = 40 SECONDS

/obj/item/organ/cyberimp/utility/skull/opticamo_surface/t3
	name = "opticamo surface T3"
	desc = "Оптическая маскировка кожи на 60 секунд. После выключения требуется 25 секунд на перезарядку."
	implant_tier = 3
	camo_duration = 60 SECONDS

/obj/item/organ/cyberimp/leg
	name = "leg-mounted implant"
	desc = "A cybernetic implant installed into a leg hardpoint."
	abstract_type = /obj/item/organ/cyberimp/leg
	zone = BODY_ZONE_R_LEG
	slot = ORGAN_SLOT_RIGHT_LEG_AUG
	w_class = WEIGHT_CLASS_SMALL
	character_setup_mirror_limb = TRUE
	cp13_linked_action = TRUE
	valid_zones = list(
		BODY_ZONE_R_LEG = ORGAN_SLOT_RIGHT_LEG_AUG,
		BODY_ZONE_L_LEG = ORGAN_SLOT_LEFT_LEG_AUG,
	)

/obj/item/organ/cyberimp/leg/speed
	name = "leg speed actuator"
	desc = "A leg actuator package that improves sprint and running response."
	corp_manufacturer = "Benn"
	icon_state = "implant-toolkit"
	chromity_overheat = 3
	var/speed_bonus = -0.08

/obj/item/organ/cyberimp/leg/speed/Initialize(mapload)
	. = ..()
	speed_bonus = tier_value(list(-0.08, -0.14, -0.22))

/obj/item/organ/cyberimp/leg/speed/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	speed_bonus = tier_value(list(-0.08, -0.14, -0.22), TRUE)

/obj/item/organ/cyberimp/leg/speed/on_bodypart_insert(obj/item/bodypart/limb)
	. = ..()
	owner?.refresh_cp13_leg_speed()

/obj/item/organ/cyberimp/leg/speed/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	organ_owner.refresh_cp13_leg_speed()

/obj/item/organ/cyberimp/leg/speed/on_life(seconds_per_tick)
	. = ..()
	if(!owner || get_cp13_leg_implant(owner, /obj/item/organ/cyberimp/leg/speed) != src)
		return
	if(owner.move_intent == MOVE_INTENT_RUN && try_cp13_implant_energy(0.25 * seconds_per_tick))
		owner.refresh_cp13_leg_speed()
	else
		owner.remove_movespeed_modifier(/datum/movespeed_modifier/cyberimp_leg_speed)

/obj/item/organ/cyberimp/leg/speed/on_cp13_implant_power_changed(enabled)
	owner.refresh_cp13_leg_speed()

/mob/living/proc/refresh_cp13_leg_speed()
	var/obj/item/organ/cyberimp/leg/speed/drive = get_cp13_leg_implant(src, /obj/item/organ/cyberimp/leg/speed)
	if(drive && move_intent == MOVE_INTENT_RUN)
		add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/cyberimp_leg_speed, multiplicative_slowdown = drive.speed_bonus)
	else
		remove_movespeed_modifier(/datum/movespeed_modifier/cyberimp_leg_speed)

/obj/item/organ/cyberimp/leg/speed/t2
	name = "leg speed actuator T2"
	implant_tier = 2

/obj/item/organ/cyberimp/leg/speed/t3
	name = "leg speed actuator T3"
	implant_tier = 3

/obj/item/organ/cyberimp/leg/silent_step
	name = "silent step implant"
	desc = "A passive gait suppressor that silences all footsteps made by the body."
	corp_manufacturer = "Benn"
	icon_state = "implant-toolkit"
	chromity_overheat = 1

/obj/item/organ/cyberimp/leg/silent_step/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	if(!implant_power_off)
		ADD_TRAIT(organ_owner, TRAIT_CP13_GAIT_SUPPRESSOR, REF(src))

/obj/item/organ/cyberimp/leg/silent_step/on_cp13_implant_power_changed(enabled)
	if(enabled)
		ADD_TRAIT(owner, TRAIT_CP13_GAIT_SUPPRESSOR, REF(src))
	else
		REMOVE_TRAIT(owner, TRAIT_CP13_GAIT_SUPPRESSOR, REF(src))

/obj/item/organ/cyberimp/leg/silent_step/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	REMOVE_TRAIT(organ_owner, TRAIT_CP13_GAIT_SUPPRESSOR, REF(src))

/mob/living/proc/cp13_suppress_footstep()
	if(!HAS_TRAIT(src, TRAIT_CP13_GAIT_SUPPRESSOR))
		return FALSE
	var/obj/item/organ/cyberimp/leg/silent_step/suppressor = get_cp13_leg_implant(src, /obj/item/organ/cyberimp/leg/silent_step)
	return suppressor?.try_cp13_implant_energy(0.25)

/obj/item/organ/cyberimp/leg/grip_foot
	name = "Grip Foot"
	desc = "Цепкие опоры сокращают время подъёма по стенам, лестницам и тросам на 30%."
	icon_state = "implant-toolkit"
	chromity_overheat = 2
	implant_flags = IMPLANT_PASSIVE
	var/climb_time_multiplier = 0.7

/obj/item/organ/cyberimp/leg/grip_foot/t2
	name = "Grip Foot T2"
	desc = "Сокращает время подъёма по стенам, лестницам и тросам на 40%."
	implant_tier = 2
	climb_time_multiplier = 0.6

/obj/item/organ/cyberimp/leg/grip_foot/t3
	name = "Grip Foot T3"
	desc = "Сокращает время подъёма по стенам, лестницам и тросам на 50%."
	implant_tier = 3
	climb_time_multiplier = 0.5

/proc/get_cp13_leg_implant(mob/user, implant_type)
	RETURN_TYPE(/obj/item/organ/cyberimp/leg)
	if(!iscarbon(user))
		return null
	var/mob/living/carbon/carbon_user = user
	var/obj/item/organ/cyberimp/leg/best_implant
	for(var/slot_id in list(ORGAN_SLOT_LEFT_LEG_AUG, ORGAN_SLOT_RIGHT_LEG_AUG))
		var/obj/item/organ/cyberimp/leg/implant = carbon_user.get_organ_slot(slot_id)
		if(istype(implant, implant_type) && implant.bodypart_owner && !implant.bodypart_owner.bodypart_disabled && implant.is_implant_functional())
			if(!best_implant || implant.implant_tier > best_implant.implant_tier)
				best_implant = implant
	return best_implant

/proc/get_cp13_grip_climb_multiplier(mob/user)
	var/obj/item/organ/cyberimp/leg/grip_foot/grip = get_cp13_leg_implant(user, /obj/item/organ/cyberimp/leg/grip_foot)
	return grip?.try_cp13_implant_energy(1) ? grip.climb_time_multiplier : 1

/obj/item/organ/cyberimp/leg/vertical_booster
	name = "Прыжковый привод"
	desc = "Увеличивает дальность обычного прыжка на одну клетку. Пара одинаковых приводов делит расход энергии пополам."
	icon_state = "implant-toolkit"
	chromity_overheat = 4
	implant_energy_cost = 10
	var/landing_distance = 1
	COOLDOWN_DECLARE(boost_cooldown)

/obj/item/organ/cyberimp/leg/vertical_booster/reinforced
	name = "Прыжковый привод T2"
	desc = "Увеличивает дальность прыжка на одну клетку и позволяет прыгнуть на площадку этажом выше."
	implant_tier = 2
	chromity_overheat = 6
	actions_types = list(/datum/action/item_action/organ_action/cp13_vertical_jump)

/obj/item/organ/cyberimp/leg/vertical_booster/reinforced/wall_rebound
	name = "Прыжковый привод T3"
	desc = "При прыжке в стену отталкивается вверх, если пролёт свободен. Без площадки держится в воздухе две секунды."
	implant_tier = 3
	chromity_overheat = 8
	landing_distance = 2

/datum/action/item_action/organ_action/cp13_vertical_jump
	name = "Прыжок этажом выше"
	desc = "Прыгнуть на площадку этажом выше по направлению взгляда."

/obj/item/organ/cyberimp/leg/vertical_booster/proc/get_boost_landing(mob/living/carbon/jumper, turf/start, direction, allow_airborne = FALSE)
	RETURN_TYPE(/turf)
	if(!start || start.density || isgroundlessturf(start) || !(direction in GLOB.cardinals))
		return null
	var/turf/opening = get_step_multiz(start, UP)
	if(!opening || !isgroundlessturf(opening) || opening.is_blocked_turf() || !jumper.can_z_move(UP, start, opening, ZMOVE_INCAPACITATED_CHECKS))
		return null
	var/turf/landing = opening
	for(var/step_number in 1 to landing_distance)
		landing = get_step(landing, direction)
		if(!landing || landing.is_blocked_turf())
			break
		if(!isgroundlessturf(landing))
			return landing
	return allow_airborne ? opening : null

/obj/item/organ/cyberimp/leg/vertical_booster/ui_action_click()
	var/mob/living/carbon/jumper = owner
	if(!is_implant_functional() || !COOLDOWN_FINISHED(jumper, cp13_vertical_boost) || !COOLDOWN_FINISHED(src, boost_cooldown))
		return
	if(!bodypart_owner || bodypart_owner.bodypart_disabled || !isturf(jumper.loc) || jumper.currently_jumping || jumper.buckled || jumper.incapacitated || jumper.anchored || !(jumper.mobility_flags & MOBILITY_MOVE) || jumper.body_position != STANDING_UP || jumper.is_cyberpunk_jump_blocked_by_cold_trauma())
		return
	var/turf/start = jumper.loc
	var/direction = jumper.dir
	var/turf/landing = get_boost_landing(jumper, start, direction)
	if(!landing)
		jumper.balloon_alert(jumper, "нет площадки этажом выше")
		return
	if(!jumper.can_jump())
		jumper.balloon_alert(jumper, "не хватает выносливости")
		return
	var/energy_cost = get_cp13_energy_cost()
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	if(!jumper.spend_stamina(STAMINA_COST_JUMP, "jump"))
		jumper.adjust_energy_pool(energy_cost)
		jumper.balloon_alert(jumper, "не хватает выносливости")
		return
	if(!perform_boost(jumper, landing, charge_energy = FALSE))
		jumper.adjust_energy_pool(energy_cost)

/obj/item/organ/cyberimp/leg/vertical_booster/proc/perform_boost(mob/living/carbon/jumper, turf/landing, airborne = FALSE, charge_energy = TRUE)
	if(!COOLDOWN_FINISHED(jumper, cp13_vertical_boost) || !COOLDOWN_FINISHED(src, boost_cooldown))
		return FALSE
	var/energy_cost = charge_energy ? get_cp13_energy_cost() : 0
	if(charge_energy && !try_cp13_implant_energy(feedback = TRUE))
		return FALSE
	if(airborne)
		jumper.set_vertical_state(VERTICAL_STATE_AIRBORNE, 2 SECONDS)
	if(!jumper.zMove(UP, landing, ZMOVE_CHECK_PULLS | ZMOVE_INCAPACITATED_CHECKS))
		if(airborne)
			jumper.set_vertical_state(VERTICAL_STATE_NONE)
		if(energy_cost)
			jumper.adjust_energy_pool(energy_cost)
		return FALSE
	COOLDOWN_START(src, boost_cooldown, 12 SECONDS)
	COOLDOWN_START(jumper, cp13_vertical_boost, 12 SECONDS)
	jumper.adjust_chromity_overheat(landing_distance + 1)
	jumper.animate_jump_arc(2, jumper.pixel_x, jumper.pixel_y, jumper.pixel_z, 0.2 SECONDS)
	jumper.visible_message(span_notice("[jumper] запрыгивает этажом выше."), span_notice("Вы запрыгиваете этажом выше."))
	return TRUE

/obj/item/organ/cyberimp/leg/vertical_booster/reinforced/wall_rebound/proc/try_wall_rebound(turf/takeoff, turf/obstacle, direction)
	if(!isclosedturf(obstacle) || owner.vertical_state != VERTICAL_STATE_NONE || !COOLDOWN_FINISHED(owner, cp13_vertical_boost) || !COOLDOWN_FINISHED(src, boost_cooldown))
		return FALSE
	var/turf/landing = get_boost_landing(owner, takeoff, direction, allow_airborne = TRUE)
	if(!landing)
		return FALSE
	return perform_boost(owner, landing, airborne = isgroundlessturf(landing))

/mob/living/carbon
	COOLDOWN_DECLARE(cp13_vertical_boost)

//[[[[MOUTH]]]]
/obj/item/organ/cyberimp/mouth
	zone = BODY_ZONE_PRECISE_MOUTH

/obj/item/organ/cyberimp/mouth/breathing_tube
	name = "breathing tube implant"
	desc = "This simple implant adds an internals connector to your back, allowing you to use internals without a mask and protecting you from being choked."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_NECK_AUG
	zone = BODY_ZONE_PRECISE_NECK
	w_class = WEIGHT_CLASS_TINY
	aug_overlay = "breathing_tube"

/obj/item/organ/cyberimp/mouth/breathing_tube/emp_act(severity)
	. = ..()
	if(!owner || . & EMP_PROTECT_SELF)
		return
	if(prob(60/severity))
		to_chat(owner, span_warning("Your breathing tube suddenly closes!"))
		owner.losebreath += 2

/obj/item/organ/cyberimp/mouth/fangs
	name = "киберклыки"
	desc = "Позволяют укусить удерживаемую крепким захватом цель, если рот открыт."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_TONGUE
	slot_index = 2
	character_setup_legacy_slot = "fangs"
	chromity_overheat = 3
	actions_types = list(/datum/action/item_action/organ_action/cp13_fang_bite)
	COOLDOWN_DECLARE(bite_cooldown)
	var/minimum_bite_damage = 9
	var/maximum_bite_damage = 15

/obj/item/organ/cyberimp/mouth/fangs/t2
	name = "Киберклыки T2"
	desc = "Укус по цели в крепком захвате наносит 11–18 физического урона до защиты."
	implant_tier = 2
	minimum_bite_damage = 11
	maximum_bite_damage = 18


/obj/item/organ/cyberimp/mouth/fangs/t3
	name = "Киберклыки T3"
	desc = "Укус по цели в крепком захвате наносит 13–21 физического урона до защиты."
	implant_tier = 3
	minimum_bite_damage = 13
	maximum_bite_damage = 21

/datum/action/item_action/organ_action/cp13_fang_bite
	name = "Укусить"
	desc = "Укусить цель в крепком захвате. Можно также нажать по удерживаемой цели средней кнопкой мыши."
	button_icon = 'icons/mob/actions/actions_items.dmi'
	button_icon_state = "feral_mode_off"

/obj/item/organ/cyberimp/mouth/fangs/get_skill_interface_action_label()
	return "Укусить"

/obj/item/organ/cyberimp/mouth/fangs/ui_action_click()
	return bite_held_target()

/obj/item/organ/cyberimp/mouth/fangs/proc/bite_held_target()
	if(!is_implant_functional())
		return
	if(!COOLDOWN_FINISHED(src, bite_cooldown))
		return
	if(owner.is_mouth_covered())
		to_chat(owner, span_warning("Откройте рот, чтобы воспользоваться клыками."))
		return
	var/mob/living/victim = owner.pulling
	if(!isliving(victim) || owner.grab_state < GRAB_AGGRESSIVE || !owner.Adjacent(victim))
		to_chat(owner, span_warning("Для укуса нужен крепкий захват."))
		return
	var/target_zone = deprecise_zone(owner.zone_selected)
	if(iscarbon(victim))
		var/mob/living/carbon/carbon_victim = victim
		if(!carbon_victim.get_bodypart(target_zone))
			target_zone = BODY_ZONE_CHEST
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	var/armor = victim.run_armor_check(target_zone, MELEE)
	COOLDOWN_START(src, bite_cooldown, 2 SECONDS)
	var/bite_damage = rand(minimum_bite_damage, maximum_bite_damage)
	victim.apply_damage(bite_damage, BRUTE, target_zone, armor, sharpness = SHARP_POINTY)
	owner.visible_message(span_danger("[owner] кусает [victim]!"), span_danger("Вы кусаете [victim.declent_ru(ACCUSATIVE)]!"))
	log_combat(owner, victim, "bit with cybernetic jaws")
	return TRUE

/obj/item/organ/cyberimp/mouth/fangs/powerjaw
	name = "PowerJaw"
	desc = "Киберпривод челюсти. Позволяет кусать цель в крепком захвате."
	character_setup_legacy_slot = "jaw"
	minimum_bite_damage = 6
	maximum_bite_damage = 10

/obj/item/organ/cyberimp/mouth/fangs/powerjaw/t2
	name = "PowerJaw T2"
	desc = "Укус по цели в крепком захвате наносит 8–13 физического урона до защиты."
	implant_tier = 2
	minimum_bite_damage = 8
	maximum_bite_damage = 13


/obj/item/organ/cyberimp/mouth/fangs/powerjaw/t3
	name = "PowerJaw T3"
	desc = "Укус по цели в крепком захвате наносит 10–16 физического урона до защиты."
	implant_tier = 3
	minimum_bite_damage = 10
	maximum_bite_damage = 16

/obj/item/organ/cyberimp/mouth/fangs/ceramic
	name = "NewTeeth"
	desc = "Усиленные керамические зубы для укуса в захвате с низкой нагрузкой хрома."
	minimum_bite_damage = 7
	maximum_bite_damage = 11
	chromity_overheat = 1

/obj/item/organ/cyberimp/mouth/fangs/ceramic/t2
	name = "Керамическая челюсть T2"
	desc = "Укус по цели в крепком захвате наносит 9–14 физического урона до защиты."
	implant_tier = 2
	minimum_bite_damage = 9
	maximum_bite_damage = 14


/obj/item/organ/cyberimp/mouth/fangs/ceramic/t3
	name = "Керамическая челюсть T3"
	desc = "Укус по цели в крепком захвате наносит 11–17 физического урона до защиты."
	implant_tier = 3
	minimum_bite_damage = 11
	maximum_bite_damage = 17

/obj/item/organ/cyberimp/mouth/fangs/feline
	name = "кошачьи киберклыки"
	desc = "Киберклыки кошачьего профиля. ЭМИ может свести челюсти и повредить язык."

/obj/item/organ/cyberimp/mouth/fangs/feline/t2
	name = "Кошачьи киберклыки T2"
	desc = "Укус по цели в крепком захвате наносит 11–18 физического урона до защиты."
	implant_tier = 2
	minimum_bite_damage = 11
	maximum_bite_damage = 18


/obj/item/organ/cyberimp/mouth/fangs/feline/t3
	name = "Кошачьи киберклыки T3"
	desc = "Укус по цели в крепком захвате наносит 13–21 физического урона до защиты."
	implant_tier = 3
	minimum_bite_damage = 13
	maximum_bite_damage = 21

/obj/item/organ/cyberimp/mouth/fangs/feline/emp_act(severity)
	. = ..()
	if(!owner || (. & EMP_PROTECT_SELF))
		return
	var/obj/item/organ/tongue/tongue = owner.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(tongue)
		to_chat(owner, span_userdanger("Челюсти сводит, и вы прикусываете язык!"))
		tongue.apply_organ_damage(15)

/obj/item/organ/cyberimp/chest/ipc_upgrade
	abstract_type = /obj/item/organ/cyberimp/chest/ipc_upgrade
	name = "модуль роботизированного шасси"
	implant_flags = IMPLANT_PASSIVE
	icon_state = "herculean_implant"
	slot = ORGAN_SLOT_SPINE
	corp_manufacturer = "ho_shi"
	chromity_overheat = 3
	var/requires_robotic_torso = TRUE

/obj/item/organ/cyberimp/chest/ipc_upgrade/biogenic_can_implant(mob/living/carbon/receiver)
	if(!..())
		return FALSE
	if(!requires_robotic_torso)
		return TRUE
	var/obj/item/bodypart/torso = receiver?.get_bodypart(BODY_ZONE_CHEST)
	return torso && IS_ROBOTIC_LIMB(torso)

/obj/item/organ/cyberimp/chest/ipc_upgrade/magnetic
	name = "магнитные суставы"
	desc = "Позволяют установить руку или ногу вручную. ЭМИ может отстегнуть роботизированные конечности."
	organ_traits = list(TRAIT_LIMBATTACHMENT)
	requires_robotic_torso = FALSE

/obj/item/organ/cyberimp/chest/ipc_upgrade/magnetic/emp_act(severity)
	var/was_functional = is_implant_functional()
	. = ..()
	if(!was_functional || !owner || (. & EMP_PROTECT_SELF))
		return
	var/list/limbs = owner.get_bodyparts()
	for(var/obj/item/bodypart/limb as anything in limbs)
		if(limb.body_zone != BODY_ZONE_HEAD && limb.body_zone != BODY_ZONE_CHEST && IS_ROBOTIC_LIMB(limb))
			limb.drop_limb()
	to_chat(owner, span_warning("ЭМИ вывел из строя магнитные крепления."))

/obj/item/organ/cyberimp/chest/ipc_upgrade/sealed
	name = "герметичные суставы"
	desc = "Защищают от отсечения. Получаемый урон по выносливости увеличивается на 15%. ЭМИ заклинивает суставы."
	organ_traits = list(TRAIT_NODISMEMBER)

/obj/item/organ/cyberimp/chest/ipc_upgrade/sealed/on_mob_insert(mob/living/carbon/human/organ_owner, special, movement_flags)
	. = ..()
	if(ishuman(organ_owner))
		organ_owner.physiology.stamina_mod *= 1.15

/obj/item/organ/cyberimp/chest/ipc_upgrade/sealed/on_mob_remove(mob/living/carbon/human/organ_owner, special, movement_flags)
	if(ishuman(organ_owner))
		organ_owner.physiology.stamina_mod /= 1.15
	return ..()

/obj/item/organ/cyberimp/chest/ipc_upgrade/sealed/emp_act(severity)
	var/was_functional = is_implant_functional()
	. = ..()
	if(was_functional && owner && !(. & EMP_PROTECT_SELF))
		owner.Paralyze(severity == EMP_HEAVY ? 4 SECONDS : 2 SECONDS)

/obj/item/organ/cyberimp/chest/ipc_upgrade/shield
	name = "электромагнитный экран шасси"
	desc = "Экранирует роботизированные части, импланты и снаряжение носителя от слабого ЭМИ."

/obj/item/organ/cyberimp/chest/ipc_upgrade/shield/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignal(organ_owner, COMSIG_ATOM_PRE_EMP_ACT, PROC_REF(screen_emp))

/obj/item/organ/cyberimp/chest/ipc_upgrade/shield/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_ATOM_PRE_EMP_ACT)
	return ..()

/obj/item/organ/cyberimp/chest/ipc_upgrade/shield/proc/screen_emp(datum/source, severity)
	SIGNAL_HANDLER
	if(severity == EMP_LIGHT && is_implant_functional())
		return EMP_PROTECT_CONTENTS
	return NONE

/obj/item/organ/cyberimp/chest/ipc_upgrade/repair
	name = "реактивный ремонтный модуль КПБ"
	desc = "Тратит заряд батареи КПБ на устранение механических повреждений и ожогов роботизированных частей."
	icon_state = "reviver_implant"
	character_setup_legacy_slot = ORGAN_SLOT_STOMACH_AID

/obj/item/organ/cyberimp/chest/ipc_upgrade/repair/biogenic_can_implant(mob/living/carbon/receiver)
	return ..() && is_species(receiver, /datum/species/ipc)

/obj/item/organ/cyberimp/chest/ipc_upgrade/repair/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignal(organ_owner, COMSIG_SPECIES_LOSS, PROC_REF(on_species_loss))

/obj/item/organ/cyberimp/chest/ipc_upgrade/repair/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, COMSIG_SPECIES_LOSS)
	return ..()

/obj/item/organ/cyberimp/chest/ipc_upgrade/repair/proc/on_species_loss(mob/living/carbon/source)
	SIGNAL_HANDLER
	Remove(source, special = TRUE)
	forceMove(source.drop_location())

/obj/item/organ/cyberimp/chest/ipc_upgrade/repair/on_life(seconds_per_tick)
	. = ..()
	if(!is_implant_functional() || !ishuman(owner))
		return
	var/mob/living/carbon/human/ipc = owner
	var/datum/species/ipc/ipc_species = ipc.dna.species
	if(!istype(ipc_species) || ipc_species.cyberpunk_ipc_shutdown)
		return
	var/obj/item/bodypart/damaged_limb
	for(var/obj/item/bodypart/limb as anything in ipc.get_bodyparts())
		if(IS_ROBOTIC_LIMB(limb) && !limb.cyberpunk_augmentation_bonus && !limb.cyberpunk_augmentation_damaged && limb.get_damage() > (damaged_limb?.get_damage() || 0))
			damaged_limb = limb
	if(!damaged_limb)
		return
	var/power_cost = get_cp13_energy_cost(0.1 * seconds_per_tick)
	if(ipc_species.cyberpunk_ipc_charge < power_cost)
		return
	ipc_species.cyberpunk_ipc_charge -= power_cost
	damaged_limb.heal_damage(0.25 * seconds_per_tick, 0.25 * seconds_per_tick)

/obj/item/organ/cyberimp/chest/bioconditioner
	name = "Биокондиционер"
	desc = "Медленно восстанавливает раны и ожоги органических частей тела за счёт сытости."
	icon_state = "herculean_implant"
	slot = ORGAN_SLOT_SPINE
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 2

/obj/item/organ/cyberimp/chest/bioconditioner/on_life(seconds_per_tick)
	. = ..()
	if(!is_implant_functional() || owner.nutrition <= NUTRITION_LEVEL_HUNGRY)
		return
	var/obj/item/bodypart/damaged_limb
	for(var/obj/item/bodypart/limb as anything in owner.get_bodyparts())
		if(IS_ORGANIC_LIMB(limb) && limb.get_damage() > (damaged_limb?.get_damage() || 0))
			damaged_limb = limb
	if(damaged_limb && try_cp13_implant_energy(0.25 * seconds_per_tick))
		owner.adjust_nutrition(-0.1 * seconds_per_tick)
		damaged_limb.heal_damage(0.25 * seconds_per_tick, 0.25 * seconds_per_tick)

/obj/item/organ/stomach/cybernetic/ipc_culinary
	name = "вкусовой процессор КПБ"
	desc = "Позволяет КПБ пробовать пищу. Поглощённые вещества утилизируются внутри процессора."
	food_reagents = null
	chromity_overheat = 2
	var/obj/item/organ/tongue/connected_tongue
	var/original_taste
	var/original_ageusia

/obj/item/organ/stomach/cybernetic/ipc_culinary/biogenic_can_implant(mob/living/carbon/receiver)
	return ..() && is_species(receiver, /datum/species/ipc)

/obj/item/organ/stomach/cybernetic/ipc_culinary/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignals(organ_owner, list(COMSIG_CARBON_GAIN_ORGAN, COMSIG_CARBON_LOSE_ORGAN), PROC_REF(on_tongue_change))
	RegisterSignal(organ_owner, COMSIG_SPECIES_LOSS, PROC_REF(on_species_loss))
	update_taste()

/obj/item/organ/stomach/cybernetic/ipc_culinary/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	UnregisterSignal(organ_owner, list(COMSIG_CARBON_GAIN_ORGAN, COMSIG_CARBON_LOSE_ORGAN, COMSIG_SPECIES_LOSS))
	restore_taste()
	return ..()

/obj/item/organ/stomach/cybernetic/ipc_culinary/proc/on_species_loss(mob/living/carbon/source)
	SIGNAL_HANDLER
	Remove(source, special = TRUE)
	forceMove(source.drop_location())

/obj/item/organ/stomach/cybernetic/ipc_culinary/proc/on_tongue_change(mob/living/carbon/source, obj/item/organ/changed_organ)
	SIGNAL_HANDLER
	if(changed_organ.slot == ORGAN_SLOT_TONGUE)
		update_taste()

/obj/item/organ/stomach/cybernetic/ipc_culinary/proc/update_taste()
	var/obj/item/organ/tongue/current_tongue = owner?.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(!owner || (organ_flags & (ORGAN_FAILING | ORGAN_EMP)))
		restore_taste()
		return
	if(current_tongue == connected_tongue)
		return
	restore_taste()
	if(!current_tongue)
		return
	connected_tongue = current_tongue
	original_taste = current_tongue.sense_of_taste
	original_ageusia = (TRAIT_AGEUSIA in current_tongue.organ_traits)
	current_tongue.sense_of_taste = TRUE
	if(!(current_tongue.organ_flags & ORGAN_FAILING))
		current_tongue.remove_organ_trait(TRAIT_AGEUSIA)

/obj/item/organ/stomach/cybernetic/ipc_culinary/proc/restore_taste()
	if(!QDELETED(connected_tongue))
		connected_tongue.sense_of_taste = original_taste
		if(original_ageusia || (connected_tongue.organ_flags & ORGAN_FAILING))
			connected_tongue.add_organ_trait(TRAIT_AGEUSIA)
	connected_tongue = null

/obj/item/organ/stomach/cybernetic/ipc_culinary/handle_reagent_digestion(seconds_per_tick)
	reagents.clear_reagents()
	update_taste()

/obj/item/organ/cyberimp/eyes/sentry
	name = "Kiroshi Sentry"
	desc = "Импульс оптики отмечает ближайшие камеры и турели на текущем этаже."
	slot = ORGAN_SLOT_EYELID_AUG
	zone = BODY_ZONE_HEAD
	chromity_overheat = 2
	actions_types = list(/datum/action/item_action/organ_action/cp13_security_scan)
	var/list/scan_markers
	var/datum/weakref/scan_client
	var/scan_timer
	COOLDOWN_DECLARE(scan_cooldown)

/datum/action/item_action/organ_action/cp13_security_scan
	name = "Сканировать камеры и турели"
	desc = "Отметить ближайшие устройства наблюдения и обороны."

/obj/item/organ/cyberimp/eyes/sentry/Destroy()
	clear_scan_markers()
	return ..()

/obj/item/organ/cyberimp/eyes/sentry/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	clear_scan_markers()
	return ..()

/obj/item/organ/cyberimp/eyes/sentry/ui_action_click()
	if(!is_implant_functional() || !owner.client || !COOLDOWN_FINISHED(src, scan_cooldown))
		return
	var/list/detected = list()
	for(var/obj/machinery/device in range(7, owner))
		if(istype(device, /obj/machinery/camera) || istype(device, /obj/machinery/porta_turret))
			detected += device
	show_scan_markers(detected)

/obj/item/organ/cyberimp/eyes/sentry/proc/show_scan_markers(list/detected)
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	clear_scan_markers()
	COOLDOWN_START(src, scan_cooldown, 15 SECONDS)
	owner.adjust_chromity_overheat(1)
	if(!length(detected))
		to_chat(owner, span_notice("Оптика не обнаружила целей поблизости."))
		return
	var/client/wearer = owner.client
	scan_client = WEAKREF(wearer)
	scan_markers = list()
	for(var/atom/movable/detected_target as anything in detected)
		var/image/marker = image('icons/obj/supplypods_32x32.dmi', detected_target, "LZ", FLY_LAYER)
		marker.color = istype(detected_target, /obj/machinery/camera) ? "#25d9ed" : "#ff6348"
		scan_markers += marker
	wearer.images += scan_markers
	scan_timer = addtimer(CALLBACK(src, PROC_REF(clear_scan_markers)), 6 SECONDS, TIMER_STOPPABLE)
	to_chat(owner, span_notice("Оптика отметила цели: [length(scan_markers)]."))

/obj/item/organ/cyberimp/eyes/sentry/proc/clear_scan_markers()
	if(scan_timer)
		deltimer(scan_timer)
		scan_timer = null
	var/client/wearer = scan_client?.resolve()
	if(wearer && length(scan_markers))
		wearer.images -= scan_markers
	scan_markers = null
	scan_client = null

/obj/item/organ/cyberimp/ears
	abstract_type = /obj/item/organ/cyberimp/ears
	zone = BODY_ZONE_PRECISE_EARS
	slot = ORGAN_SLOT_EARS
	slot_index = 2
	character_setup_legacy_slot = "ear_module"
	icon_state = "implant-toolkit"

/obj/item/organ/cyberimp/ears/radio_scanner
	name = "радиомодуль"
	desc = "Личный приёмник общего эфира городских раций. Включается действием импланта."
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 1
	actions_types = list(/datum/action/item_action/organ_action/cp13_radio_receiver)
	var/obj/item/radio/cp13_ear_receiver/receiver

/datum/action/item_action/organ_action/cp13_radio_receiver
	name = "Приём раций"
	desc = "Включить или выключить приём общего эфира раций."

/obj/item/organ/cyberimp/ears/radio_scanner/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	receiver = new(organ_owner, src)
	receiver.set_listening(FALSE)

/obj/item/organ/cyberimp/ears/radio_scanner/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	QDEL_NULL(receiver)
	return ..()

/obj/item/organ/cyberimp/ears/radio_scanner/Destroy()
	QDEL_NULL(receiver)
	return ..()

/obj/item/organ/cyberimp/ears/radio_scanner/get_skill_interface_active()
	return !!receiver?.get_listening()

/obj/item/organ/cyberimp/ears/radio_scanner/ui_action_click()
	if(!is_implant_functional() || QDELETED(receiver))
		return
	var/enabled = !receiver.get_listening()
	if(enabled && !try_cp13_implant_energy(feedback = TRUE))
		return
	receiver.set_listening(enabled)
	var/message = enabled ? "Приём общего эфира раций включён." : "Приёмник выключен."
	to_chat(owner, span_notice(message))

/obj/item/radio/cp13_ear_receiver
	name = "внутренний радиоприёмник"
	item_flags = ABSTRACT
	canhear_range = 0
	radio_noise = FALSE
	var/datum/weakref/implant_ref

/obj/item/radio/cp13_ear_receiver/Initialize(mapload, obj/item/organ/cyberimp/ears/radio_scanner/implant)
	implant_ref = WEAKREF(implant)
	return ..()

/obj/item/radio/cp13_ear_receiver/is_cyberpunk_handheld_radio()
	return TRUE

/obj/item/radio/cp13_ear_receiver/can_receive(input_frequency, list/levels)
	var/obj/item/organ/cyberimp/ears/radio_scanner/implant = implant_ref?.resolve()
	return input_frequency == FREQ_COMMON && implant?.owner && loc == implant.owner && implant.is_implant_functional() && get_listening() && ..()

/obj/item/organ/cyberimp/eyes/sentry/stalker
	name = "Kiroshi Stalker"
	desc = "С энергетическим оружием в руках отмечает силуэты в соседних помещениях на текущем этаже."
	chromity_overheat = 4
	actions_types = list(/datum/action/item_action/organ_action/cp13_stalker_scan)

/datum/action/item_action/organ_action/cp13_stalker_scan
	name = "Сканировать силуэты"
	desc = "Импульс оптики при активном энергетическом оружии."

/obj/item/organ/cyberimp/eyes/sentry/stalker/ui_action_click()
	if(!is_implant_functional() || !owner.client || !COOLDOWN_FINISHED(src, scan_cooldown))
		return
	if(!istype(owner.get_active_held_item(), /obj/item/gun/energy))
		to_chat(owner, span_warning("Для этого режима нужно энергетическое оружие в активной руке."))
		return
	var/list/detected = list()
	for(var/mob/living/candidate in range(4, owner))
		if(candidate != owner && candidate.stat != DEAD)
			detected += candidate
	show_scan_markers(detected)

/obj/item/organ/cyberimp/arm/smart_link
	name = "Smart Link"
	desc = "SMART в этой руке — захват одной цели за 1,5 с в поле 3×3. Разброс энергетического оружия снижен на 25%."
	icon_state = "implant-toolkit"
	chromity_overheat = 3
	var/spread_multiplier = 0.75

/obj/item/organ/cyberimp/arm/smart_link/t2
	name = "Smart Link T2"
	desc = "SMART в этой руке — захват до двух целей за 1 с в поле 5×5. Разброс энергетического оружия снижен на 35%."
	implant_tier = 2
	spread_multiplier = 0.65


/obj/item/organ/cyberimp/arm/smart_link/t3
	name = "Smart Link T3"
	desc = "SMART в этой руке — захват до четырёх целей за 0,5 с в поле 7×7. Разброс энергетического оружия снижен на 45%."
	implant_tier = 3
	spread_multiplier = 0.55

/obj/item/organ/cyberimp/arm/shock_absorber
	name = "Демпфер отдачи"
	desc = "Гасит тряску от выстрела на 45% для оружия в этой руке."
	icon_state = "implant-toolkit"
	chromity_overheat = 2
	implant_flags = IMPLANT_PASSIVE
	var/recoil_multiplier = 0.55

/obj/item/organ/cyberimp/arm/shock_absorber/t2
	name = "Демпфер отдачи T2"
	desc = "Гасит тряску от выстрела на 60% для оружия в этой руке."
	implant_tier = 2
	recoil_multiplier = 0.4


/obj/item/organ/cyberimp/arm/shock_absorber/t3
	name = "Демпфер отдачи T3"
	desc = "Гасит тряску от выстрела на 75% для оружия в этой руке."
	implant_tier = 3
	recoil_multiplier = 0.25

/proc/get_cp13_arm_implant_for_item(mob/user, obj/item/held_item, implant_type)
	RETURN_TYPE(/obj/item/organ/cyberimp/arm)
	if(!iscarbon(user))
		return null
	var/mob/living/carbon/carbon_user = user
	var/hand_index = user.get_held_index_of_item(held_item)
	if(!hand_index)
		return null
	var/slot_id = IS_RIGHT_INDEX(hand_index) ? ORGAN_SLOT_RIGHT_ARM_AUG : ORGAN_SLOT_LEFT_ARM_AUG
	var/obj/item/organ/cyberimp/arm/implant = carbon_user.get_organ_slot(slot_id)
	if(istype(implant, implant_type) && implant.bodypart_owner && !implant.bodypart_owner.bodypart_disabled && implant.is_implant_functional())
		return implant
	return null

/obj/item/organ/cyberimp/arm/toolkit/grapple_hand
	name = "Grapple Hand"
	desc = "Выдвигает крюк для подъёма по открытым пролётам."
	icon_state = "toolkit_engineering"
	chromity_overheat = 3
	items_to_create = list(/obj/item/climbing_hook/cp13_grapple)

/obj/item/climbing_hook/cp13_grapple
	name = "крюк кисти"
	desc = "Выдвижной крюк для подъёма на соседний этаж через открытый пролёт."
	climb_time = 1.5 SECONDS

/obj/item/climbing_hook/cp13_grapple/attack_self(mob/living/user, modifiers)
	if(user.looking_vertically != UP)
		return ..()
	var/turf/opening = get_step_multiz(get_turf(user), UP)
	if(istype(opening, /turf/open/chasm/starlight_mine))
		return ..()
	if(!opening || opening.density || !opening.zPassOut(DOWN))
		return ITEM_INTERACT_BLOCKING
	var/turf/landing = get_step(opening, user.dir)
	if(!landing || target_blocked(landing, opening))
		user.balloon_alert(user, "нет площадки для крюка")
		return ITEM_INTERACT_BLOCKING
	return ranged_interact_with_atom(landing, user, modifiers)

/obj/item/climbing_hook/cp13_grapple/ranged_interact_with_atom(turf/open/interacting_with, mob/living/user, list/modifiers)
	var/turf/landing = get_turf(interacting_with)
	var/turf/above_user = get_step_multiz(get_turf(user), UP)
	if(!above_user || landing?.z != above_user.z)
		return NONE
	return ..()

/obj/item/organ/cyberimp/arm/toolkit/popup_shield
	name = "Выдвижной щит"
	desc = "Разворачивает щит прочностью 75."
	icon_state = "toolkit_engineering"
	chromity_overheat = 3
	items_to_create = list(/obj/item/shield/riot)

/obj/item/organ/cyberimp/arm/toolkit/popup_shield/t2
	name = "Выдвижной щит T2"
	desc = "Разворачивает щит прочностью 100."
	implant_tier = 2
	items_to_create = list(/obj/item/shield/riot/cp13_t2)


/obj/item/organ/cyberimp/arm/toolkit/popup_shield/t3
	name = "Выдвижной щит T3"
	desc = "Разворачивает щит прочностью 125."
	implant_tier = 3
	items_to_create = list(/obj/item/shield/riot/cp13_t3)

/obj/item/shield/riot/cp13_t2
	max_integrity = 100

/obj/item/shield/riot/cp13_t3
	max_integrity = 125

/obj/item/organ/cyberimp/arm/toolkit/modular_hand
	name = "Модульная кисть"
	desc = "Меняет встроенные рабочие насадки через меню руки. В комплекте щипцы, сканер среды и фонарь."
	icon_state = "toolkit_engineering"
	chromity_overheat = 2
	actions_types = list(/datum/action/item_action/organ_action/toggle/toolkit)
	items_to_create = list(/obj/item/wirecutters, /obj/item/analyzer, /obj/item/flashlight/pen)

/obj/item/organ/cyberimp/leg/lynx_paws
	name = "Lynx Paws"
	desc = "Амортизирует падение с одного этажа и гасит шум приземления."
	icon_state = "implant-toolkit"
	chromity_overheat = 2
	implant_flags = IMPLANT_PASSIVE

/obj/item/organ/cyberimp/leg/skate_foot
	name = "Skate Foot"
	desc = "Выпускает ролики для короткого разгона. Ролики убираются по окончании рывка."
	icon_state = "implant-toolkit"
	chromity_overheat = 3
	actions_types = list(/datum/action/item_action/organ_action/cp13_skate)
	var/skating = FALSE
	COOLDOWN_DECLARE(skate_cooldown)

/datum/action/item_action/organ_action/cp13_skate
	name = "Выпустить ролики"
	desc = "Короткое ускорение, повышающее перегрев хрома."

/datum/movespeed_modifier/cp13_skate
	multiplicative_slowdown = -0.25

/obj/item/organ/cyberimp/leg/skate_foot/ui_action_click()
	if(skating)
		stop_skating(owner)
		return
	if(!is_implant_functional() || !bodypart_owner || bodypart_owner.bodypart_disabled || owner.body_position != STANDING_UP || owner.buckled || !COOLDOWN_FINISHED(src, skate_cooldown))
		return
	if(owner.has_movespeed_modifier(/datum/movespeed_modifier/cp13_skate))
		return
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	skating = TRUE
	COOLDOWN_START(src, skate_cooldown, 18 SECONDS)
	owner.adjust_chromity_overheat(3)
	owner.add_movespeed_modifier(/datum/movespeed_modifier/cp13_skate)
	addtimer(CALLBACK(src, PROC_REF(stop_skating), owner), 4 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/obj/item/organ/cyberimp/leg/skate_foot/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	stop_skating(organ_owner)
	return ..()

/obj/item/organ/cyberimp/leg/skate_foot/proc/stop_skating(mob/living/carbon/wearer)
	if(!skating)
		return
	skating = FALSE
	wearer?.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_skate)

/obj/item/organ/cyberimp/brain/cp13_coprocessor
	abstract_type = /obj/item/organ/cyberimp/brain/cp13_coprocessor
	slot = ORGAN_SLOT_OS
	slot_capacity = CYBERPUNK_OS_SLOT_CAPACITY
	icon_state = "brain_implant"

/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice
	name = "Self-ICE"
	desc = "Перехватывает один враждебный киберэффект по носителю с перезарядкой в 45 секунд."
	chromity_overheat = 3
	var/shield_cooldown = 45 SECONDS
	COOLDOWN_DECLARE(shield_recharge)

/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t2
	name = "Self-ICE T2"
	desc = "Перехватывает враждебный киберэффект с перезарядкой 35 секунд."
	implant_tier = 2
	shield_cooldown = 35 SECONDS

/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/t3
	name = "Self-ICE T3"
	desc = "Перехватывает враждебный киберэффект с перезарядкой 25 секунд."
	implant_tier = 3
	shield_cooldown = 25 SECONDS

/obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice/proc/absorb_intrusion()
	if(!is_implant_functional() || !COOLDOWN_FINISHED(src, shield_recharge))
		return FALSE
	if(!try_cp13_implant_energy())
		return FALSE
	COOLDOWN_START(src, shield_recharge, shield_cooldown)
	owner.adjust_chromity_overheat(3)
	to_chat(owner, span_notice("Self-ICE перехватил враждебный киберэффект."))
	return TRUE

/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk
	name = "Ex-Disk"
	desc = "Добавляет 4 единицы памяти встроенному кибердеку."
	slot = ORGAN_SLOT_OS_MEMORY
	character_setup_legacy_slot = ORGAN_SLOT_OS
	chromity_overheat = 2
	var/extra_memory = 4

/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t2
	name = "Ex-Disk T2"
	desc = "Добавляет 8 единиц памяти встроенному кибердеку."
	implant_tier = 2
	extra_memory = 8


/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t3
	name = "Ex-Disk T3"
	desc = "Добавляет 12 единиц памяти встроенному кибердеку."
	implant_tier = 3
	extra_memory = 12

/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov
	name = "Kerenzikov"
	desc = "После удачного уклонения на 2,5 секунды уменьшает разброс выстрелов на 35%."
	chromity_overheat = 3
	var/aim_window_until = 0
	var/aim_window_duration = 2.5 SECONDS
	var/spread_multiplier = 0.65
	COOLDOWN_DECLARE(reflex_cooldown)

/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t2
	name = "Kerenzikov T2"
	desc = "После удачного уклонения на 3 секунды уменьшает разброс выстрелов на 45%."
	implant_tier = 2
	aim_window_duration = 3 SECONDS
	spread_multiplier = 0.55


/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/t3
	name = "Kerenzikov T3"
	desc = "После удачного уклонения на 3,5 секунды уменьшает разброс выстрелов на 55%."
	implant_tier = 3
	aim_window_duration = 3.5 SECONDS
	spread_multiplier = 0.45

/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/proc/open_aim_window()
	if(!is_implant_functional() || !COOLDOWN_FINISHED(src, reflex_cooldown))
		return
	if(!try_cp13_implant_energy())
		return
	COOLDOWN_START(src, reflex_cooldown, 8 SECONDS)
	aim_window_until = world.time + aim_window_duration
	owner.adjust_chromity_overheat(2)

/obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	aim_window_until = 0
	return ..()

/obj/item/organ/cyberimp/utility/skull/chitin
	name = "Хитиновый покров"
	desc = "Киберкожа медленно восстанавливает поверхностные повреждения, пока уровень здоровья выше 60%."
	slot = ORGAN_SLOT_SKIN
	zone = BODY_ZONE_CHEST
	chromity_overheat = 3
	implant_flags = IMPLANT_PASSIVE

/obj/item/organ/cyberimp/utility/skull/chitin/on_life(seconds_per_tick)
	. = ..()
	if(is_implant_functional() && owner.health > owner.maxHealth * 0.6 && (owner.get_brute_loss() || owner.get_fire_loss()) && try_cp13_implant_energy(0.25 * seconds_per_tick))
		owner.heal_overall_damage(brute = 0.25 * seconds_per_tick, burn = 0.15 * seconds_per_tick, required_bodytype = BODYTYPE_ORGANIC)

/obj/item/organ/cyberimp/mouth/nasal_filter
	name = "носовые фильтры"
	desc = "Задерживают аэрозоли из дымовых облаков."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_NECK_AUG
	zone = BODY_ZONE_PRECISE_NECK
	character_setup_legacy_slot = "nasal_filter"
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 1

/obj/item/organ/cyberimp/mouth/air_reserve
	name = "аварийный запас воздуха"
	desc = "Подаёт воздух на 20 секунд. Резервуар заполняется после минуты обычного дыхания."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_NECK_AUG
	zone = BODY_ZONE_PRECISE_NECK
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 2
	actions_types = list(/datum/action/item_action/organ_action/cp13_air_reserve)
	var/supplying_air = FALSE
	var/air_supply_duration = 20 SECONDS
	var/refill_remaining = 0

/obj/item/organ/cyberimp/mouth/air_reserve/t2
	name = "Аварийный запас воздуха T2"
	desc = "Подаёт воздух на 30 секунд. Заполняется после минуты обычного дыхания."
	implant_tier = 2
	air_supply_duration = 30 SECONDS


/obj/item/organ/cyberimp/mouth/air_reserve/t3
	name = "Аварийный запас воздуха T3"
	desc = "Подаёт воздух на 40 секунд. Заполняется после минуты обычного дыхания."
	implant_tier = 3
	air_supply_duration = 40 SECONDS

/datum/action/item_action/organ_action/cp13_air_reserve
	name = "Аварийное дыхание"
	desc = "Переключить подачу воздуха из внутреннего резервуара."

/obj/item/organ/cyberimp/mouth/air_reserve/ui_action_click()
	if(supplying_air)
		stop_air_supply(owner)
		return
	if(!is_implant_functional() || refill_remaining > 0)
		if(owner)
			owner.balloon_alert(owner, "резервуар пополняется")
		return
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	supplying_air = TRUE
	refill_remaining = 60
	ADD_TRAIT(owner, TRAIT_NOBREATH, REF(src))
	addtimer(CALLBACK(src, PROC_REF(stop_air_supply), owner), air_supply_duration, TIMER_UNIQUE | TIMER_OVERRIDE)

/obj/item/organ/cyberimp/mouth/air_reserve/on_life(seconds_per_tick)
	. = ..()
	if(!supplying_air && is_implant_functional() && !owner.failed_last_breath)
		refill_remaining = max(0, refill_remaining - seconds_per_tick)

/obj/item/organ/cyberimp/mouth/air_reserve/proc/stop_air_supply(mob/living/carbon/wearer)
	if(!supplying_air)
		return
	supplying_air = FALSE
	if(wearer)
		REMOVE_TRAIT(wearer, TRAIT_NOBREATH, REF(src))

/obj/item/organ/cyberimp/mouth/air_reserve/on_cp13_implant_power_changed(enabled)
	if(!enabled)
		stop_air_supply(owner)

/obj/item/organ/cyberimp/mouth/air_reserve/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	stop_air_supply(organ_owner)
	return ..()

/obj/item/organ/cyberimp/mouth/air_reserve/emp_act(severity)
	. = ..()
	if(!(. & EMP_PROTECT_SELF))
		stop_air_supply(owner)

/obj/item/organ/cyberimp/chest/subdermal_pocket
	name = "подкожный карман"
	desc = "Хранит один крошечный предмет. Нажмите с предметом в руке, чтобы убрать его, или с пустой рукой, чтобы достать."
	icon_state = "implant-toolkit"
	slot = ORGAN_SLOT_BELLY_AUG
	zone = BODY_ZONE_PRECISE_GROIN
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 1
	actions_types = list(/datum/action/item_action/organ_action/cp13_subdermal_pocket)
	var/pocket_capacity = 1

/obj/item/organ/cyberimp/chest/subdermal_pocket/t2
	name = "подкожный карман T2"
	desc = "Хранит два крошечных предмета. Пустая рука достаёт последний убранный предмет."
	implant_tier = 2
	pocket_capacity = 2

/obj/item/organ/cyberimp/chest/subdermal_pocket/t3
	name = "подкожный карман T3"
	desc = "Хранит три крошечных предмета. Пустая рука достаёт последний убранный предмет."
	implant_tier = 3
	pocket_capacity = 3

/datum/action/item_action/organ_action/cp13_subdermal_pocket
	name = "Подкожный карман"
	desc = "Убрать предмет из активной руки или достать последний убранный пустой рукой."

/obj/item/organ/cyberimp/chest/subdermal_pocket/ui_action_click()
	if(!is_implant_functional())
		return
	var/obj/item/held_item = owner.get_active_held_item()
	if(!held_item)
		if(!length(contents))
			return
		var/obj/item/stored_item = contents[length(contents)]
		if(stored_item && !owner.put_in_active_hand(stored_item))
			owner.balloon_alert(owner, "нужна свободная рука")
		return
	if(length(contents) >= pocket_capacity)
		owner.balloon_alert(owner, "карман полон")
		return
	if(held_item.w_class > WEIGHT_CLASS_TINY || (held_item.item_flags & (ABSTRACT | DROPDEL | HAND_ITEM)))
		owner.balloon_alert(owner, "нужен крошечный предмет")
		return
	owner.transferItemToLoc(held_item, src)

/obj/item/organ/cyberimp/chest/subdermal_pocket/attack_self(mob/user, modifiers)
	if(owner || !length(contents))
		return ..()
	var/obj/item/stored_item = contents[length(contents)]
	if(!user.put_in_inactive_hand(stored_item))
		stored_item.forceMove(user.drop_location())
	return ITEM_INTERACT_SUCCESS

/obj/item/organ/cyberimp/chest/subdermal_pocket/Destroy()
	for(var/obj/item/stored_item as anything in contents.Copy())
		stored_item.forceMove(drop_location())
	return ..()

/obj/item/organ/cyberimp/ears/stress_analyzer
	name = "анализатор речевого стресса"
	desc = "Считывает признаки напряжения у собеседника на соседней клетке по направлению взгляда."
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 2
	actions_types = list(/datum/action/item_action/organ_action/cp13_stress_scan)
	COOLDOWN_DECLARE(stress_scan_cooldown)

/datum/action/item_action/organ_action/cp13_stress_scan
	name = "Оценить напряжение"
	desc = "Проверить признаки напряжения у находящегося перед вами собеседника."

/obj/item/organ/cyberimp/ears/stress_analyzer/ui_action_click()
	if(!is_implant_functional() || !COOLDOWN_FINISHED(src, stress_scan_cooldown))
		return
	var/mob/living/carbon/subject = locate(/mob/living/carbon) in get_step(owner, owner.dir)
	if(!subject || subject.stat != CONSCIOUS || !owner.Adjacent(subject))
		owner.balloon_alert(owner, "нет собеседника перед вами")
		return
	if(!try_cp13_implant_energy(feedback = TRUE))
		return
	COOLDOWN_START(src, stress_scan_cooldown, 10 SECONDS)
	var/under_stress = subject.has_cyberpunk_physical_stress()
	if(cp13_signal_mode == "invert")
		under_stress = !under_stress
	to_chat(owner, span_notice("[subject]: [under_stress ? "заметны признаки физического напряжения" : "сигнал ровный"]."))

/obj/item/organ/cyberimp/ears/recorder
	name = "регистратор речи"
	desc = "Запоминает до 16 последних услышанных реплик. Повторное нажатие останавливает запись и показывает журнал."
	implant_flags = IMPLANT_PASSIVE
	chromity_overheat = 1
	actions_types = list(/datum/action/item_action/organ_action/cp13_recorder)
	var/recording = FALSE
	var/list/transcript = list()

/datum/action/item_action/organ_action/cp13_recorder
	name = "Запись речи"
	desc = "Начать запись или прочитать журнал."

/obj/item/organ/cyberimp/ears/recorder/get_skill_interface_active()
	return recording

/obj/item/organ/cyberimp/ears/recorder/ui_action_click()
	if(!is_implant_functional())
		return
	if(recording)
		recording = FALSE
		UnregisterSignal(owner, COMSIG_MOVABLE_HEAR)
		var/message = length(transcript) ? transcript.Join("<br>") : "Записей нет."
		to_chat(owner, span_notice(message))
		return
	transcript.Cut()
	recording = TRUE
	RegisterSignal(owner, COMSIG_MOVABLE_HEAR, PROC_REF(record_speech))
	to_chat(owner, span_notice("Запись речи началась."))

/obj/item/organ/cyberimp/ears/recorder/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	recording = FALSE
	UnregisterSignal(organ_owner, COMSIG_MOVABLE_HEAR)
	return ..()

/obj/item/organ/cyberimp/ears/recorder/proc/record_speech(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	if(!recording || !is_implant_functional() || HAS_TRAIT(owner, TRAIT_DEAF) || !owner.has_language(hearing_args[HEARING_LANGUAGE]))
		return
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	var/message = hearing_args[HEARING_RAW_MESSAGE]
	if(!speaker || !length(message) || !try_cp13_implant_energy(0.2))
		return
	if(length(transcript) >= 16)
		transcript.Cut(1, 2)
	transcript += "[html_encode(speaker.name)]: [html_encode(copytext(message, 1, 181))]"

/obj/item/organ/cyberimp/arm/tactile_boost
	name = "тактильный усилитель"
	desc = "На 20% сокращает перезарядку лёгкого оружия в этой руке."
	icon_state = "implant-toolkit"
	chromity_overheat = 1
	implant_flags = IMPLANT_PASSIVE
	var/reload_multiplier = 0.8

/obj/item/organ/cyberimp/arm/tactile_boost/t2
	name = "Тактильный усилитель T2"
	desc = "На 30% сокращает время перезарядки лёгкого оружия в этой руке."
	implant_tier = 2
	reload_multiplier = 0.7


/obj/item/organ/cyberimp/arm/tactile_boost/t3
	name = "Тактильный усилитель T3"
	desc = "На 40% сокращает время перезарядки лёгкого оружия в этой руке."
	implant_tier = 3
	reload_multiplier = 0.6

/obj/item/organ/cyberimp/arm/toolkit/quick_change
	name = "Quick Change Mount"
	desc = "Сменное крепление кисти. В снятый модуль можно зарядить до трёх ручных инструментов. Альт-клик достаёт последний загруженный инструмент."
	icon_state = "toolkit_engineering"
	chromity_overheat = 2
	actions_types = list(/datum/action/item_action/organ_action/toggle/toolkit)
	configure_integrated_tool = FALSE

/obj/item/organ/cyberimp/arm/toolkit/quick_change/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/static/list/accepted_tools = list(/obj/item/screwdriver, /obj/item/wrench, /obj/item/crowbar, /obj/item/wirecutters, /obj/item/multitool, /obj/item/analyzer, /obj/item/flashlight)
	if(owner || !is_type_in_list(tool, accepted_tools) || tool.w_class > WEIGHT_CLASS_NORMAL || (tool.item_flags & (ABSTRACT | HAND_ITEM | DROPDEL)))
		return ..()
	if(length(items_list) >= 3)
		user.balloon_alert(user, "крепление заполнено")
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(tool, src))
		return ITEM_INTERACT_BLOCKING
	items_list += WEAKREF(tool)
	return ITEM_INTERACT_SUCCESS

/obj/item/organ/cyberimp/arm/toolkit/quick_change/click_alt(mob/user)
	if(owner || !user.Adjacent(src))
		return ..()
	while(length(items_list))
		var/datum/weakref/reference = items_list[length(items_list)]
		items_list -= reference
		var/obj/item/unloaded = reference.resolve()
		if(unloaded?.loc != src)
			continue
		user.put_in_hands(unloaded)
		return CLICK_ACTION_SUCCESS
	return ..()

/obj/item/organ/cyberimp/arm/toolkit/quick_change/Retract()
	var/obj/item/tool = active_item
	. = ..()
	if(.)
		REMOVE_TRAIT(tool, TRAIT_NODROP, HAND_REPLACEMENT_TRAIT)

/obj/item/organ/cyberimp/arm/toolkit/quick_change/Destroy()
	Retract()
	for(var/datum/weakref/reference as anything in items_list)
		var/obj/item/tool = reference.resolve()
		if(tool?.loc == src)
			tool.forceMove(drop_location())
	items_list.Cut()
	return ..()

/obj/item/organ/cyberimp/mouth/cybersnake
	name = "Cybersnake"
	desc = "Выдвижной челюстной манипулятор. Достаёт цель строго перед владельцем через одну свободную клетку."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_TONGUE
	slot_index = 2
	character_setup_legacy_slot = "fangs"
	chromity_overheat = 4
	actions_types = list(/datum/action/item_action/organ_action/cp13_cybersnake)
	var/strike_range = 2
	COOLDOWN_DECLARE(strike_cooldown)

/obj/item/organ/cyberimp/mouth/cybersnake/t2
	name = "Cybersnake T2"
	desc = "Атакует ближайшую цель перед владельцем на расстоянии до трёх клеток."
	implant_tier = 2
	strike_range = 3


/obj/item/organ/cyberimp/mouth/cybersnake/t3
	name = "Cybersnake T3"
	desc = "Атакует ближайшую цель перед владельцем на расстоянии до четырёх клеток."
	implant_tier = 3
	strike_range = 4

/datum/action/item_action/organ_action/cp13_cybersnake
	name = "Выдвинуть Cybersnake"
	desc = "Атаковать ближайшую цель по направлению взгляда."

/obj/item/organ/cyberimp/mouth/cybersnake/ui_action_click()
	if(!is_implant_functional() || owner.is_mouth_covered() || !COOLDOWN_FINISHED(src, strike_cooldown))
		return
	var/turf/path_tile = get_turf(owner)
	for(var/distance in 1 to strike_range)
		path_tile = get_step(path_tile, owner.dir)
		if(!path_tile || path_tile.is_blocked_turf(exclude_mobs = TRUE))
			return
		var/mob/living/victim = locate(/mob/living) in path_tile
		if(!victim)
			continue
		if(!try_cp13_implant_energy(feedback = TRUE))
			return
		COOLDOWN_START(src, strike_cooldown, 6 SECONDS)
		owner.adjust_chromity_overheat(2)
		var/armor = victim.run_armor_check(BODY_ZONE_CHEST, MELEE)
		victim.apply_damage(10, BRUTE, BODY_ZONE_CHEST, armor, sharpness = SHARP_POINTY)
		owner.visible_message(span_warning("[owner] поражает [victim] челюстным манипулятором."))
		log_combat(owner, victim, "struck with a cybersnake")
		return

/obj/item/organ/cyberimp/mouth/dart_injector
	name = "Челюстной инъектор"
	desc = "Заправляется из открытой ёмкости в любой руке. Вводит до 3 ед. ближайшей цели прямо перед носителем на расстоянии до 3 клеток."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_TONGUE
	slot_index = 2
	chromity_overheat = 4
	actions_types = list(/datum/action/item_action/organ_action/cp13_dart_injector)
	var/injection_volume = 3
	COOLDOWN_DECLARE(injection_cooldown)

/obj/item/organ/cyberimp/mouth/dart_injector/t2
	name = "Челюстной инъектор T2"
	desc = "Вводит до 5 ед. ближайшей цели перед носителем на расстоянии до 3 клеток."
	implant_tier = 2
	injection_volume = 5

/obj/item/organ/cyberimp/mouth/dart_injector/t3
	name = "Челюстной инъектор T3"
	desc = "Вводит до 8 ед. ближайшей цели перед носителем на расстоянии до 3 клеток."
	implant_tier = 3
	injection_volume = 8

/datum/action/item_action/organ_action/cp13_dart_injector
	name = "Челюстной инъектор"
	desc = "Если заряд пуст, впитать раствор из активной или другой руки. Если заряжен, сделать инъекцию по направлению взгляда."

/obj/item/organ/cyberimp/mouth/dart_injector/Initialize(mapload)
	. = ..()
	create_reagents(injection_volume)

/obj/item/organ/cyberimp/mouth/dart_injector/get_skill_interface_action_label()
	return reagents.total_volume ? "Ввести дозу" : "Впитать"

/obj/item/organ/cyberimp/mouth/dart_injector/ui_action_click()
	if(!is_implant_functional())
		return
	if(!reagents.total_volume)
		var/obj/item/container = owner.get_active_held_item()
		if(!container?.is_open_container() || !container.reagents?.total_volume)
			container = owner.get_inactive_held_item()
		if(!container?.is_open_container() || !container.reagents?.total_volume)
			owner.balloon_alert(owner, "нужна открытая ёмкость")
			return
		container.reagents.trans_to(src, injection_volume, transferred_by = owner)
		owner.balloon_alert(owner, "инъектор заправлен")
		return
	if(owner.is_mouth_covered() || !COOLDOWN_FINISHED(src, injection_cooldown))
		return
	var/turf/path_tile = get_turf(owner)
	for(var/distance in 1 to 3)
		path_tile = get_step(path_tile, owner.dir)
		if(!path_tile || path_tile.is_blocked_turf(exclude_mobs = TRUE))
			break
		var/mob/living/carbon/target = locate(/mob/living/carbon) in path_tile
		if(!target)
			continue
		var/target_zone = deprecise_zone(owner.zone_selected)
		if(!target.reagents || !target.get_bodypart(target_zone) || !target.try_inject(owner, target_zone, INJECT_TRY_SHOW_ERROR_MESSAGE))
			return
		if(!try_cp13_implant_energy(feedback = TRUE))
			return
		if(!reagents.trans_to(target, injection_volume, transferred_by = owner, methods = INJECT))
			return
		COOLDOWN_START(src, injection_cooldown, 6 SECONDS)
		owner.adjust_chromity_overheat(2)
		owner.visible_message(span_warning("[owner] поражает [target] дротиком из челюстного инъектора."))
		log_combat(owner, target, "injected with a jaw implant")
		return
	owner.balloon_alert(owner, "нет цели перед вами")
