/obj/item/organ
	name = "organ"
	icon = 'icons/obj/medical/organs/organs.dmi'
	abstract_type = /obj/item/organ
	w_class = WEIGHT_CLASS_SMALL
	throwforce = 0
	/// The mob that owns this organ.
	var/mob/living/carbon/owner = null
	/// Reference to the limb we're inside of
	var/obj/item/bodypart/bodypart_owner
	/// The cached info about the blood this organ belongs to
	var/list/blood_dna_info // not every organ spawns inside a person
	/// The body zone this organ is supposed to inhabit.
	var/zone = BODY_ZONE_CHEST
	/**
	 * The organ slot this organ is supposed to inhabit. This should be unique by type. (Lungs, Appendix, Stomach, etc)
	 * Do NOT add slots with matching names to different zones - it will break the organs_slot list!
	 */
	var/slot
	/// How many organs of this slot family can exist in the same owner. Indexed internally, but still one anatomical slot.
	var/slot_capacity = 1
	/// Runtime index inside a multi-capacity anatomical slot.
	var/slot_index = 1
	/// Random flags that describe this organ
	var/organ_flags = ORGAN_ORGANIC | ORGAN_EDIBLE | ORGAN_VIRGIN
	/// Humanoidity cost of this organ's active DNA infusion.
	var/cyberpunk_infusion_humanoidity_cost = 0
	/// Treatable medical condition flags specific to organ function.
	var/organ_condition_flags = NONE
	/// Maximum damage the organ can take, ever.
	var/maxHealth = STANDARD_ORGAN_THRESHOLD
	/// Whether cyberpunk roundstart fortitude already increased this starting organ.
	var/cyberpunk_fortitude_starting_health_applied = FALSE
	/**
	 * Total damage this organ has sustained.
	 * Should only ever be modified by apply_organ_damage!
	 */
	var/damage = 0
	/// Active pain tied to organ damage.
	var/pain = 0
	/// Multiplier applied when organ damage generates pain.
	var/pain_multiplier = 1
	/// Healing factor and decay factor function on % of maxhealth, and do not work by applying a static number per tick
	var/healing_factor = 0 //fraction of maxhealth healed per on_life(), set to 0 for generic organs
	var/decay_factor = 0 //same as above but when without a living owner, set to 0 for generic organs
	var/high_threshold = STANDARD_ORGAN_THRESHOLD * 0.45 //when severe organ damage occurs
	var/low_threshold = STANDARD_ORGAN_THRESHOLD * 0.1 //when minor organ damage occurs
	var/severe_cooldown //cooldown for severe effects, used for synthetic organ emp effects.
	/// Minimum chromity overheat maintained by this organ while it works.
	var/chromity_overheat = 0
	/// Energy per discrete activation, before tier and corporate efficiency.
	var/implant_energy_cost = 0
	/// This organ's electronic effects have been switched off in the neural interface.
	var/implant_power_off = FALSE
	/// ICE overrides are independent of damage and the wearer's power setting.
	var/cp13_signal_mode
	var/datum/cyber_neural_contact/cp13_controller
	/// Temporary minimum overheat maintained by an active organ effect.
	var/chromity_active_overheat_floor = 0
	/// Cyberpunk implant behavior flags. Plain organs keep this empty.
	var/implant_flags = NONE
	/// Until this world.time, implant effects are temporarily disabled by overheat or shock.
	var/implant_disabled_until = 0
	/// Nonzero while EMP-disabled; passing this deadline permits a reboot roll, not automatic recovery.
	var/implant_emp_reboot_at = 0
	var/implant_emp_reboot_timer
	/// Last reason the implant was disabled, used by scanners and diagnostics.
	var/implant_disable_reason = null

	// Organ variables for determining what we alert the owner with when they pass/clear the damage thresholds
	var/prev_damage = 0
	var/low_threshold_passed
	var/high_threshold_passed
	var/now_failing
	var/now_fixed
	var/high_threshold_cleared
	var/low_threshold_cleared

	/// When set to false, this can't be used in surgeries and such - Honestly a terrible variable.
	var/useable = TRUE

	/// Food reagents if the organ is edible
	var/list/food_reagents = list(/datum/reagent/consumable/nutriment = 5)
	/// Foodtypes if the organ is edible
	var/foodtype_flags = RAW | MEAT | GORE
	/// Overrides tastes if the organ is edible
	var/food_tastes
	/// The size of the reagent container if the organ is edible
	var/reagent_vol = 10

	/// Time this organ has failed for
	var/failure_time = 0
	/// Do we affect the appearance of our mob. Used to save time in preference code
	var/visual = TRUE
	/**
	 * Traits that are given to the holder of the organ.
	 * If you want an effect that changes this, don't add directly to this. Use the add_organ_trait() proc.
	 */
	var/list/organ_traits
	/// Status Effects that are given to the holder of the organ.
	var/list/organ_effects
	/// String displayed when the organ has decayed.
	var/failing_desc = "пребывает под влиянием разложения слишком долго, что уже принимает болезненный цвет. Орган уже не заработает, если его не лечить."
	/// Assoc list of alternate zones where this can organ be slotted to organ slot for that zone
	var/list/valid_zones = null
	/// The cell line we can spawn on us
	var/cell_line = null
	/// The minimum cells we can spawn
	var/cells_minimum = 0
	/// The maximum cells we can spawn
	var/cells_maximum = 0

// Players can look at prefs before atoms SS init, and without this
// they would not be able to see external organs, such as moth wings.
// This is also necessary because assets SS is before atoms, and so
// any nonhumans created in that time would experience the same effect.
INITIALIZE_IMMEDIATE(/obj/item/organ)

/obj/item/organ/Initialize(mapload)
	. = ..()
	blood_dna_info = list("Unknown DNA" = get_blood_type(BLOOD_TYPE_O_PLUS))
	if(organ_flags & ORGAN_EDIBLE)
		AddComponentFrom(
			SOURCE_EDIBLE_INNATE, \
			/datum/component/edible, \
			initial_reagents = food_reagents, \
			foodtypes = foodtype_flags, \
			volume = reagent_vol, \
			tastes = food_tastes, \
			after_eat = CALLBACK(src, PROC_REF(OnEatFrom)), \
		)
		RegisterSignal(src, COMSIG_FOOD_ATTEMPT_EAT, PROC_REF(block_nom))

	if(bodypart_overlay)
		setup_bodypart_overlay()

	if(cell_line && (organ_flags & ORGAN_ORGANIC))
		AddElement(/datum/element/swabable, cell_line, cell_line_amount = rand(cells_minimum, cells_maximum))

	START_PROCESSING(SSobj, src)

/obj/item/organ/Destroy()
	deltimer(implant_emp_reboot_timer)
	implant_emp_reboot_timer = null
	if(bodypart_owner && !owner && !QDELETED(bodypart_owner))
		bodypart_remove(bodypart_owner)
	else if(owner && QDESTROYING(owner))
		// The mob is being deleted, don't update the mob
		Remove(owner, special=TRUE)
	else if(owner)
		Remove(owner)
	else
		STOP_PROCESSING(SSobj, src)
	return ..()

/// Add a Trait to an organ that it will give its owner.
/obj/item/organ/proc/add_organ_trait(trait)
	LAZYOR(organ_traits, trait)
	if(isnull(owner))
		return
	ADD_TRAIT(owner, trait, REF(src))

/// Removes a Trait from an organ, and by extension, its owner.
/obj/item/organ/proc/remove_organ_trait(trait)
	LAZYREMOVE(organ_traits, trait)
	if(isnull(owner))
		return
	REMOVE_TRAIT(owner, trait, REF(src))

/// Add a Status Effect to an organ that it will give its owner.
/obj/item/organ/proc/add_organ_status(status)
	LAZYADD(organ_effects, status)
	if(isnull(owner))
		return
	owner.apply_status_effect(status, type)

/// Removes a Status Effect from an organ, and by extension, its owner.
/obj/item/organ/proc/remove_organ_status(status)
	LAZYREMOVE(organ_effects, status)
	if(isnull(owner))
		return
	owner.remove_status_effect(status, type)

/obj/item/organ/proc/on_find(mob/living/finder)
	return

/obj/item/organ/wash(clean_types)
	. = ..()
	if(!.)
		return
	// always add the original dna to the organ after it's washed
	if(!IS_ROBOTIC_ORGAN(src) && (clean_types & CLEAN_TYPE_BLOOD))
		add_blood_DNA(blood_dna_info)

/obj/item/organ/proc/on_death(seconds_per_tick) //runs decay when outside of a person
	if((organ_flags & (ORGAN_ROBOTIC | ORGAN_FROZEN)) || world.time < cy_crimson_preserved_until)
		return

	if(owner)
		if(owner.bodytemperature > T0C)
			var/air_temperature_factor = min((owner.bodytemperature - T0C) / 20, 1)
			apply_organ_damage(decay_factor * maxHealth * seconds_per_tick * air_temperature_factor)
	else
		var/datum/gas_mixture/exposed_air = return_air()
		if(exposed_air && exposed_air.temperature > T0C)
			var/air_temperature_factor = min((exposed_air.temperature - T0C) / 20, 1)
			apply_organ_damage(decay_factor * maxHealth * seconds_per_tick * air_temperature_factor)

/obj/item/organ/proc/on_life(seconds_per_tick) //repair organ damage if the organ is not failing
	SHOULD_CALL_PARENT(TRUE)
	if(cp13_parent)
		return
	handle_organ_pain(seconds_per_tick)

	if(organ_flags & ORGAN_FAILING)
		handle_failing_organs(seconds_per_tick)
		return

	if(failure_time > 0)
		failure_time--

	if(organ_flags & ORGAN_EMP) //Synthetic organ has been emped, is now failing.
		apply_organ_damage(decay_factor * maxHealth * seconds_per_tick)
		return

	if(!damage) // No sense healing if you're not even hurt bro
		return

	if(IS_ROBOTIC_ORGAN(src)) // Robotic organs don't naturally heal
		return

	///Damage decrements by a percent of its maxhealth
	var/healing_amount = healing_factor
	///Damage decrements again by a percent of its maxhealth, up to a total of 4 extra times depending on the owner's health
	healing_amount += (owner.satiety > 0) ? (4 * healing_factor * owner.satiety / MAX_SATIETY) : 0
	apply_organ_damage(-healing_amount * maxHealth * seconds_per_tick, damage) // pass curent damage incase we are over cap

/obj/item/organ/proc/is_implant()
	return implant_flags != NONE

/obj/item/organ/proc/is_neural_interface()
	return !!(implant_flags & IMPLANT_NEURAL_INTERFACE)

/obj/item/organ/proc/requires_neural_implant()
	return (implant_flags & IMPLANT_REQUIRES_NEURAL) && !(implant_flags & IMPLANT_PASSIVE)

/obj/item/organ/proc/is_external_implant()
	return !!(implant_flags & IMPLANT_EXTERNAL)

/obj/item/organ/proc/is_implant_disabled()
	return !!implant_emp_reboot_at || (organ_flags & ORGAN_EMP) || (world.time < implant_disabled_until)

/obj/item/organ/proc/is_implant_broken()
	return (organ_flags & ORGAN_FAILING) || damage >= maxHealth

/obj/item/organ/proc/is_implant_functional()
	if(!is_implant() || isnull(owner))
		return FALSE
	if(owner.stat == DEAD || cp13_signal_mode == "off" || implant_power_off || is_implant_broken() || is_implant_disabled())
		return FALSE
	if(requires_neural_implant() && !owner.has_neural_implant())
		return FALSE
	return TRUE

/// The partner, if this type has a shared action with its counterpart.
/obj/item/organ/proc/get_cp13_implant_partner(mob/living/carbon/receiver = owner)
	return null

/obj/item/organ/proc/can_cp13_switch_power()
	return cp13_signal_mode != "off" && is_implant() && !is_neural_interface() && ((implant_flags & IMPLANT_PASSIVE) || !length(actions))

/obj/item/organ/proc/set_cp13_implant_power(mob/living/user, enabled)
	if(!owner || owner != user || !can_cp13_switch_power() || implant_power_off == !enabled)
		return FALSE
	implant_power_off = !enabled
	apply_cp13_implant_power(enabled)
	return TRUE

/obj/item/organ/proc/apply_cp13_implant_power(enabled)
	for(var/trait in organ_traits)
		if(enabled)
			ADD_TRAIT(owner, trait, REF(src))
		else
			REMOVE_TRAIT(owner, trait, REF(src))
	on_cp13_implant_power_changed(enabled)
	return TRUE

/obj/item/organ/proc/on_cp13_implant_power_changed(enabled)
	return

/obj/item/organ/proc/get_cp13_energy_cost(base_amount = implant_energy_cost)
	var/obj/item/organ/partner = get_cp13_implant_partner()
	var/shared_load = partner?.is_implant_functional() && partner.bodypart_owner && !partner.bodypart_owner.bodypart_disabled
	return max(0, base_amount * (shared_load ? 0.5 : 1) / get_corporate_synergy_multiplier())

/obj/item/organ/proc/try_cp13_implant_energy(base_amount = implant_energy_cost, feedback = FALSE)
	if(!is_implant_functional() || owner.cyberdemon_implants_blocked())
		return FALSE
	var/energy_cost = get_cp13_energy_cost(base_amount)
	if(owner.energy_pool < energy_cost)
		if(feedback)
			owner.balloon_alert(owner, "не хватает энергии")
		return FALSE
	if(energy_cost)
		owner.adjust_energy_pool(-energy_cost)
	return TRUE

/obj/item/organ/proc/disable_implant(duration = IMPLANT_OVERHEAT_SHUTDOWN_TIME, reason = "disabled")
	if(!is_implant())
		return FALSE
	if(reason == "EMP")
		implant_disable_reason = reason
		schedule_implant_emp_reboot()
		return TRUE
	implant_disabled_until = max(implant_disabled_until, world.time + duration)
	implant_disable_reason = reason
	return TRUE

/obj/item/organ/proc/schedule_implant_emp_reboot()
	deltimer(implant_emp_reboot_timer)
	implant_emp_reboot_at = world.time + IMPLANT_EMP_REBOOT_INTERVAL
	implant_emp_reboot_timer = addtimer(CALLBACK(src, PROC_REF(attempt_implant_emp_reboot)), IMPLANT_EMP_REBOOT_INTERVAL, TIMER_STOPPABLE)

/obj/item/organ/proc/attempt_implant_emp_reboot()
	if(!implant_emp_reboot_at || world.time < implant_emp_reboot_at)
		return FALSE
	if(!prob(IMPLANT_EMP_REBOOT_CHANCE))
		schedule_implant_emp_reboot()
		return FALSE
	deltimer(implant_emp_reboot_timer)
	implant_emp_reboot_timer = null
	implant_emp_reboot_at = 0
	organ_flags &= ~ORGAN_EMP
	if(implant_disable_reason == "EMP")
		implant_disable_reason = null
	if(owner)
		to_chat(owner, span_notice("[capitalize(name)] restarts after the EMP."))
	return TRUE

/obj/item/organ/proc/retune_implant()
	if(!is_implant())
		return FALSE
	deltimer(implant_emp_reboot_timer)
	implant_emp_reboot_timer = null
	implant_emp_reboot_at = 0
	organ_flags &= ~ORGAN_EMP
	implant_disabled_until = 0
	implant_disable_reason = null
	return TRUE

/obj/item/organ/proc/repair_implant()
	if(!is_implant())
		return FALSE
	retune_implant()
	set_organ_damage(0)
	return TRUE

/obj/item/organ/proc/apply_external_implant_damage(brute = 0, burn = 0)
	if(!is_implant())
		return FALSE
	var/damage_amount = max(brute, 0) + max(burn, 0)
	if(damage_amount <= 0)
		return FALSE
	apply_organ_damage(damage_amount)
	return TRUE

/obj/item/organ/proc/on_implant_erroneous_activation()
	if(!is_implant_functional())
		return FALSE
	if(hascall(src, "ui_action_click"))
		call(src, "ui_action_click")()
		return TRUE
	disable_implant(5 SECONDS, "misfire")
	return TRUE

/obj/item/organ/proc/can_use_chrome_effects()
	if(isnull(owner) || cp13_signal_mode == "off")
		return FALSE
	if(is_implant())
		return is_implant_functional()
	if(organ_flags & (ORGAN_FAILING|ORGAN_EMP))
		return FALSE
	if(!owner.has_neural_implant())
		return FALSE
	return damage < maxHealth

/obj/item/organ/proc/get_chromity_overheat_floor()
	if(!chromity_overheat && !chromity_active_overheat_floor)
		return 0
	if(!can_use_chrome_effects())
		return 0
	return chromity_overheat + chromity_active_overheat_floor

/obj/item/organ/proc/get_efficiency()
	if(isnull(owner) || owner.stat == DEAD || (organ_flags & ORGAN_FAILING) || damage >= maxHealth)
		return 0
	var/health_efficiency = clamp(1 - (damage / maxHealth), 0, 1)
	var/pain_efficiency = clamp(1 - (pain / max(maxHealth, 1)), 0, 1)
	var/condition_efficiency = 1
	if(organ_condition_flags & (ORGAN_CONDITION_CIRRHOSIS|ORGAN_CONDITION_CARDIAC_ARREST|ORGAN_CONDITION_BLINDNESS|ORGAN_CONDITION_DEAFNESS))
		condition_efficiency = 0
	else if(organ_condition_flags & (ORGAN_CONDITION_POISONING|ORGAN_CONDITION_SPEECH_IMPAIRMENT|ORGAN_CONDITION_BRAIN_CONFUSION))
		condition_efficiency = 0.5
	return clamp(health_efficiency * pain_efficiency * condition_efficiency, 0, 1)

/obj/item/organ/proc/add_organ_condition(condition_flag)
	if(organ_condition_flags & condition_flag)
		return FALSE
	organ_condition_flags |= condition_flag
	on_condition_added(condition_flag)
	return TRUE

/obj/item/organ/proc/remove_organ_condition(condition_flag)
	if(!(organ_condition_flags & condition_flag))
		return FALSE
	organ_condition_flags &= ~condition_flag
	on_condition_removed(condition_flag)
	return TRUE

/obj/item/organ/proc/clear_organ_conditions()
	var/static/list/all_conditions = list(
		ORGAN_CONDITION_CIRRHOSIS,
		ORGAN_CONDITION_POISONING,
		ORGAN_CONDITION_CARDIAC_ARREST,
		ORGAN_CONDITION_LUNG_PUNCTURE,
		ORGAN_CONDITION_INTERNAL_BLOOD,
		ORGAN_CONDITION_BLINDNESS,
		ORGAN_CONDITION_DEAFNESS,
		ORGAN_CONDITION_SPEECH_IMPAIRMENT,
		ORGAN_CONDITION_BRAIN_CONFUSION,
	)
	for(var/condition_flag as anything in all_conditions)
		remove_organ_condition(condition_flag)

/obj/item/organ/proc/on_condition_added(condition_flag)
	return

/obj/item/organ/proc/on_condition_removed(condition_flag)
	return

/obj/item/organ/proc/get_condition_status_text()
	if(!organ_condition_flags)
		return
	var/list/conditions = list()
	if(organ_condition_flags & ORGAN_CONDITION_CIRRHOSIS)
		conditions += "Cirrhosis"
	if(organ_condition_flags & ORGAN_CONDITION_POISONING)
		conditions += "Poisoning"
	if(organ_condition_flags & ORGAN_CONDITION_CARDIAC_ARREST)
		conditions += "Cardiac arrest"
	if(organ_condition_flags & ORGAN_CONDITION_LUNG_PUNCTURE)
		conditions += "Punctured lung"
	if(organ_condition_flags & ORGAN_CONDITION_INTERNAL_BLOOD)
		conditions += "Internal bleeding"
	if(organ_condition_flags & ORGAN_CONDITION_BLINDNESS)
		conditions += "Blindness"
	if(organ_condition_flags & ORGAN_CONDITION_DEAFNESS)
		conditions += "Deafness"
	if(organ_condition_flags & ORGAN_CONDITION_SPEECH_IMPAIRMENT)
		conditions += "Speech impairment"
	if(organ_condition_flags & ORGAN_CONDITION_BRAIN_CONFUSION)
		conditions += "Confusion"
	return english_list(conditions)

/obj/item/organ/proc/add_organ_pain(amount, from_damage = FALSE)
	if(!owner || owner.stat == DEAD || owner.get_medical_painkiller_strength())
		return
	if(from_damage && owner.roll_cyberpunk_endurance_ignore_damage_pain())
		return
	set_organ_pain(round(max(pain + amount * pain_multiplier, 0), DAMAGE_PRECISION))

/obj/item/organ/proc/set_organ_pain(new_pain)
	if(!isnull(owner?.bodypart_life_pain) && (src in owner.organs))
		owner.bodypart_life_pain += new_pain - pain
	pain = new_pain

/obj/item/organ/proc/get_cyberpunk_implant_cooldown_multiplier()
	if(!owner || !is_implant_functional())
		return 1
	var/multiplier = owner.get_cyberpunk_implant_cooldown_multiplier()
	if(multiplier <= 0)
		return 0
	multiplier /= get_corporate_synergy_multiplier()
	return max(0.05, multiplier)

/obj/item/organ/proc/get_cyberpunk_implant_passive_interval_multiplier()
	if(!owner || !is_implant_functional())
		return 1
	var/multiplier = owner.get_cyberpunk_implant_passive_interval_multiplier()
	if(multiplier <= 0)
		return 0
	multiplier /= get_corporate_synergy_multiplier()
	return max(0.05, multiplier)

/obj/item/organ/proc/get_corporate_synergy_multiplier()
	if(!owner || !("corp_manufacturer" in vars))
		return 1
	var/manufacturer = vars["corp_manufacturer"]
	if(!manufacturer || manufacturer == "independent")
		return 1
	return owner.get_corporate_synergy_multiplier(manufacturer)

/obj/item/organ/proc/handle_organ_pain(seconds_per_tick)
	if(!owner)
		return
	var/target_pain = damage * 0.5 * pain_multiplier * owner.biogenic_factor("M")
	var/painkiller_strength = owner.get_medical_painkiller_strength()
	var/new_pain = pain
	if(painkiller_strength >= PAINKILLER_INSTANT)
		new_pain = 0
	else if(painkiller_strength >= PAINKILLER_STRONG)
		new_pain = max(0, pain - 5 * seconds_per_tick)
	else if(painkiller_strength >= PAINKILLER_WEAK)
		new_pain = max(damage * 0.1 * pain_multiplier, pain - 3 * seconds_per_tick)
	else if(pain > target_pain)
		new_pain = max(target_pain, pain - seconds_per_tick * (2 - owner.biogenic_factor("L")))
	else if(pain < target_pain)
		new_pain = min(target_pain, pain + 1 * seconds_per_tick)
	if(new_pain != pain)
		set_organ_pain(new_pain)

/obj/item/organ/proc/apply_surgical_resection(target_damage)
	if(IS_ROBOTIC_ORGAN(src))
		set_organ_damage(target_damage)
		return 0
	var/old_damage = damage
	var/final_damage = max(target_damage, maxHealth * 0.5)
	if(old_damage <= final_damage)
		return 0
	set_organ_damage(final_damage)
	var/healed_damage = old_damage - damage
	maxHealth = max(1, maxHealth - healed_damage * 0.05)
	high_threshold = min(high_threshold, maxHealth * 0.45)
	low_threshold = min(low_threshold, maxHealth * 0.1)
	return healed_damage

/obj/item/organ/proc/add_chromity_overheat(amount)
	if(!can_use_chrome_effects())
		return FALSE
	return owner.adjust_chromity_overheat(amount)

/obj/item/organ/proc/set_chromity_active_overheat_floor(amount)
	var/old_value = chromity_active_overheat_floor
	chromity_active_overheat_floor = max(0, amount)
	if(owner)
		owner.set_chromity_overheat(owner.chromity_overheat)
	return chromity_active_overheat_floor - old_value

/obj/item/organ/examine(mob/user)
	. = ..()

	. += zones_tip()

	if(HAS_MIND_TRAIT(user, TRAIT_ENTRAILS_READER) || isobserver(user))
		if(HAS_TRAIT(src, TRAIT_CLIENT_STARTING_ORGAN))
			. += span_info("Lived in and homely. Proven to work. This should fetch a high price on the market.")

	if(organ_flags & ORGAN_FAILING)
		. += span_warning("[capitalize(declent_ru(NOMINATIVE))] [failing_desc]")
		return

	if(damage > high_threshold)
		if(IS_ROBOTIC_ORGAN(src))
			. += span_warning("[capitalize(declent_ru(NOMINATIVE))], кажется, работает неисправно.")
			return
		. += span_warning("[capitalize(declent_ru(NOMINATIVE))] начинает обесцвечиваться.")

/// Returns a line to be displayed regarding valid insertion zones
/obj/item/organ/proc/zones_tip()
	if (!valid_zones)
		return span_notice("Должно вставляться в [ru_parse_zone(zone, declent = ACCUSATIVE)].")

	var/list/fit_zones = list()
	for (var/valid_zone in valid_zones)
		fit_zones += parse_zone(valid_zone)
	return span_notice("Должно вставляться в [english_list(fit_zones, and_text = " или ")].")

///Used as callbacks by object pooling
/obj/item/organ/proc/exit_wardrobe()
	START_PROCESSING(SSobj, src)
	bodypart_overlay?.imprint_on_next_insertion = TRUE

//See above
/obj/item/organ/proc/enter_wardrobe()
	STOP_PROCESSING(SSobj, src)

/obj/item/organ/process(seconds_per_tick)
	on_death(seconds_per_tick) //Kinda hate doing it like this, but I really don't want to call process directly.

/obj/item/organ/proc/OnEatFrom(eater, feeder)
	// You can't use it anymore after eating it
	organ_flags |= ORGAN_UNUSABLE

/obj/item/organ/item_action_slot_check(slot,mob/user)
	return //so we don't grant the organ's action to mobs who pick up the organ.

/obj/item/organ/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	if(is_implant())
		disable_implant(reason = "EMP")

///Adjusts an organ's damage by the amount "damage_amount", up to a maximum amount, which is by default max damage. Returns the net change in organ damage.
/obj/item/organ/proc/apply_organ_damage(damage_amount, maximum = maxHealth, required_organ_flag = NONE) //use for damaging effects
	if(!damage_amount) //Micro-optimization.
		return FALSE
	maximum = clamp(maximum, 0, maxHealth) // the logical max is, our max
	if(maximum < damage)
		return FALSE
	if(required_organ_flag && !(organ_flags & required_organ_flag))
		return FALSE
	if(cp13_parent)
		var/delta = cp13_parent.cp13_shared_delta(slot, damage_amount)
		if(!delta)
			return FALSE
		cp13_parent.cp13_forwarding = TRUE
		. = cp13_parent.apply_organ_damage(delta, maximum)
		cp13_parent.cp13_forwarding = FALSE
		return
	if(length(cp13_parts) && !cp13_forwarding)
		damage_amount = cp13_shared_delta(slot, damage_amount)
		if(!damage_amount)
			return FALSE
	var/old_damage = damage
	damage = clamp(damage + damage_amount, 0, maximum)
	if(damage > old_damage)
		add_organ_pain(damage - old_damage, TRUE)
	if(owner && slot == ORGAN_SLOT_EYES)
		owner.update_code_fov()
	SEND_SIGNAL(src, COMSIG_ORGAN_ADJUST_DAMAGE, damage_amount, maximum, required_organ_flag)
	. = (prev_damage - damage) // return net damage
	var/message = check_damage_thresholds()
	prev_damage = damage
	if(length(cp13_parts))
		cp13_sync_damage()

	if(message && owner && owner.stat <= SOFT_CRIT)
		to_chat(owner, message)

///SETS an organ's damage to the amount "damage_amount", and in doing so clears or sets the failing flag, good for when you have an effect that should fix an organ if broken
/obj/item/organ/proc/set_organ_damage(damage_amount, required_organ_flag = NONE) //use mostly for admin heals
	return apply_organ_damage(damage_amount - damage, required_organ_flag = required_organ_flag)

/** check_damage_thresholds
 * input: mob/organ_owner (a mob, the owner of the organ we call the proc on)
 * output: returns a message should get displayed.
 * description: By checking our current damage against our previous damage, we can decide whether we've passed an organ threshold.
 *  If we have, send the corresponding threshold message to the owner, if such a message exists.
 */
/obj/item/organ/proc/check_damage_thresholds()
	SHOULD_CALL_PARENT(TRUE)
	if(damage == prev_damage)
		return
	var/delta = damage - prev_damage
	var/message = ""
	if(delta > 0)
		if(damage > low_threshold && prev_damage <= low_threshold)
			on_low_damage_received()
			message = low_threshold_passed
		if(damage > high_threshold && prev_damage <= high_threshold)
			on_high_damage_received()
			message = high_threshold_passed
		if(damage >= maxHealth)
			organ_flags |= ORGAN_FAILING
			on_begin_failure()
			message = now_failing
		return message

	if(prev_damage == maxHealth)
		organ_flags &= ~ORGAN_FAILING
		on_failure_recovery()
		message = now_fixed
	if(prev_damage > high_threshold && damage <= high_threshold)
		on_high_damage_healed()
		message = high_threshold_cleared
	if(prev_damage > low_threshold && damage <= low_threshold)
		on_low_damage_healed()
		message = low_threshold_cleared
	return message

/**
 * Called when the damage surpasses the low damage threshold.
 *
 * This and other procs like this one merely exist to make it easier to keep a standard on
 * damage thresholds for organs. This doesn't mean you cannot make custom thresholds for various stuff,
 * and you're more than welcome to improve or refactor any portion of the code around these mechanics
 */
/obj/item/organ/proc/on_low_damage_received()
	return

///Called when the damage goes below the low damage threshold
/obj/item/organ/proc/on_low_damage_healed()
	return

///Called when the damage surpasses the high damage threshold
/obj/item/organ/proc/on_high_damage_received()
	return

///Called when the damage goes below the high damage threshold
/obj/item/organ/proc/on_high_damage_healed()
	return

///Called when the organ enters failing stage
/obj/item/organ/proc/on_begin_failure()
	return

///Called when the organ recovers from failing stage
/obj/item/organ/proc/on_failure_recovery()
	return

//Looking for brains?
//Try code/modules/mob/living/carbon/brain/brain_item.dm

/**
 * Heals all of the mob's organs, and re-adds any missing ones.
 *
 * * regenerate_existing - if TRUE, existing organs will be deleted and replaced with new ones
 */

/mob/living/carbon/proc/regenerate_organs(remove_hazardous = FALSE)
	// Delegate to species if possible.
	if(dna?.species)
		for(var/obj/item/organ/organ as anything in organs)
			if(organ.organ_flags & ORGAN_EMP)
				organ.organ_flags &= ~ORGAN_EMP
			if(remove_hazardous && (organ.organ_flags & ORGAN_HAZARDOUS))
				qdel(organ)
				continue
			organ.clear_organ_conditions()
			// Species regenerate organs doesn't ALWAYS handle healing the organs because it's dumb
			organ.set_organ_damage(0)

		dna.species.regenerate_organs(src, replace_current = FALSE)
		set_heartattack(FALSE)

		// Ears have aditional var "deaf", need to update it too
		var/obj/item/organ/ears/ears = get_organ_slot(ORGAN_SLOT_EARS)
		ears.adjust_temporary_deafness(-INFINITY)

		return

	// Default organ fixing handling
	// May result in kinda cursed stuff for mobs which don't need these organs
	var/obj/item/organ/lungs/lungs = get_organ_slot(ORGAN_SLOT_LUNGS)
	if(!lungs)
		lungs = new()
		lungs.Insert(src)
	lungs.clear_organ_conditions()
	lungs.set_organ_damage(0)
	lungs.received_pressure_mult = lungs::received_pressure_mult

	var/obj/item/organ/heart/heart = get_organ_slot(ORGAN_SLOT_HEART)
	if(heart)
		set_heartattack(FALSE)
	else
		heart = new()
		heart.Insert(src)
	heart.clear_organ_conditions()
	heart.Restart()
	heart.set_organ_damage(0)

	var/obj/item/organ/tongue/tongue = get_organ_slot(ORGAN_SLOT_TONGUE)
	if(!tongue)
		tongue = new()
		tongue.Insert(src)
	tongue.clear_organ_conditions()
	tongue.set_organ_damage(0)

	var/obj/item/organ/eyes/eyes = get_organ_slot(ORGAN_SLOT_EYES)
	if(!eyes)
		eyes = new()
		eyes.Insert(src)
	eyes.clear_organ_conditions()
	eyes.set_organ_damage(0)

	var/obj/item/organ/ears/ears = get_organ_slot(ORGAN_SLOT_EARS)
	if(!ears)
		ears = new()
		ears.Insert(src)
	ears.clear_organ_conditions()
	ears.set_organ_damage(0)
	ears.adjust_temporary_deafness(-INFINITY)

///Organs don't die instantly, and neither should you when you get fucked up
/obj/item/organ/proc/handle_failing_organs(seconds_per_tick)
	if(owner.stat == DEAD)
		return

	failure_time += seconds_per_tick
	organ_failure(seconds_per_tick)


/** organ_failure
 * generic proc for handling dying organs
 *
 * Arguments:
 * seconds_per_tick - seconds since last tick
 */
/obj/item/organ/proc/organ_failure(seconds_per_tick)
	return

/** get_availability
 * returns whether the species should innately have this organ.
 *
 * regenerate organs works with generic organs, so we need to get whether it can accept certain organs just by what this returns.
 * This is set to return true or false, depending on if a species has a trait that would nulify the purpose of the organ.
 * For example, lungs won't be given if you have NO_BREATH, stomachs check for NO_HUNGER, and livers check for NO_METABOLISM.
 * If you want a carbon to have a trait that normally blocks an organ but still want the organ. Attach the trait to the organ using the organ_traits var
 * Arguments:
 * owner_species - species, needed to return the mutant slot as true or false. stomach set to null means it shouldn't have one.
 * owner_mob - for more specific checks, like nightmares.
 */
/obj/item/organ/proc/get_availability(datum/species/owner_species, mob/living/owner_mob)
	return TRUE

/// Called before organs are replaced in regenerate_organs with new ones
/obj/item/organ/proc/before_organ_replacement(obj/item/organ/replacement)
	SHOULD_CALL_PARENT(TRUE)

	SEND_SIGNAL(src, COMSIG_ORGAN_BEING_REPLACED, replacement)

	// If we're being replace with an identical type we should take organ damage
	if(replacement.type == type)
		replacement.set_organ_damage(damage)

/// Called by medical scanners to get a simple summary of how healthy the organ is. Returns an empty string if things are fine.
/obj/item/organ/proc/get_status_text(advanced, add_tooltips, colored = TRUE)
	if(advanced && (organ_flags & ORGAN_HAZARDOUS))
		return conditional_tooltip("[colored ? "<font color='#cc3333'>" : ""]Вредное инородное тело[colored ? "</font>" : ""]", "Удалить хирургическим путем.", add_tooltips)

	var/condition_text = get_condition_status_text()
	if(condition_text)
		return conditional_tooltip("[colored ? "<font color='#cc3333'>" : ""][condition_text][colored ? "</font>" : ""]", "Treat the organ surgically or replace it.", add_tooltips && owner?.stat != DEAD)

	if(organ_flags & ORGAN_EMP)
		return conditional_tooltip("[colored ? "<font color='#cc3333'>" : ""]Сбой, вызванный ЭМИ[colored ? "</font>" : ""]", "Починить или заменить хирургическим путем.", add_tooltips)

	if(is_implant() && is_implant_disabled())
		return conditional_tooltip("[colored ? "<font color='#ff9933'>" : ""]Implant disabled[implant_disable_reason ? " ([implant_disable_reason])" : ""][colored ? "</font>" : ""]", "Retune surgically or restart with defibrillation/electrical shock.", add_tooltips)

	var/tech_text = ""
	if(owner.has_reagent(/datum/reagent/inverse/technetium))
		tech_text = "[round((damage / maxHealth) * 100, 1)]% повреждено"

	if(organ_flags & ORGAN_FAILING)
		return conditional_tooltip("[colored ? "<font color='#cc3333'>" : ""][tech_text || "Не функционирует"][colored ? "</font>" : ""]", "Проведение операции или замена хирургическим путем.", add_tooltips)

	if(damage > high_threshold)
		return conditional_tooltip("[colored ? "<font color='#ff9933'>" : ""][tech_text || "Сильно поврежден"][colored ? "</font>" : ""]", "[healing_factor ? "Лечение покоем или принятием специальных препаратов." : "Проведение операции или принятие специальных препаратов."]", add_tooltips && owner.stat != DEAD)

	if(damage > low_threshold)
		return conditional_tooltip("[colored ? "<font color='#ffcc33'>" : ""][tech_text || "Слегка поврежден"][colored ? "</font>" : ""]", "[healing_factor ? "Лечение покоем." : "Принятие специальных препаратов."]", add_tooltips && owner.stat != DEAD)

	if(tech_text)
		return "[colored ? "<font color='#33cc33'>" : ""][tech_text][colored ? "</font>" : ""]"

	return ""

/// Determines if this organ is shown when a user has condensed scans enabled
/obj/item/organ/proc/show_on_condensed_scans()
	// We don't need to show *most* damaged organs as they have no effects associated
	return organ_condition_flags || (organ_flags & (ORGAN_PROMINENT|ORGAN_HAZARDOUS|ORGAN_FAILING|ORGAN_VITAL)) || (is_implant() && is_implant_disabled())

/// Similar to get_status_text, but appends the text after the damage report, for additional status info
/obj/item/organ/proc/get_status_appendix(advanced, add_tooltips)
	return

/**
 * Used when a mob is examining themselves / their limbs
 *
 * Reports how they feel based on how the status of this organ
 *
 * It should be formatted as an extension of the limb:
 * Input is something like "Your chest is bruised. It is bleeding.",
 * you would add something like "It hurts a little, and your stomach cramps."
 *
 * * self_aware - if TRUE, the examiner is more aware of themselves and thus may get more detailed information
 *
 * Return a string, to be concatenated with other organ / limb status strings. Include spans and punctuation.
 */
/obj/item/organ/proc/feel_for_damage(self_aware)
	if(organ_flags & ORGAN_EXTERNAL)
		return ""
	if(damage < low_threshold)
		return ""
	if(damage < high_threshold)
		return span_warning("[self_aware ? "[capitalize(slot)]" : "It"] feels a bit off.")
	return span_boldwarning("[self_aware ? "[capitalize(slot)]" : "It"] feels terrible!")

/// Tries to replace the existing organ on the passed mob with this one, with special handling for replacing a brain without ghosting target
/obj/item/organ/proc/replace_into(mob/living/carbon/new_owner)
	Insert(new_owner, special = TRUE, movement_flags = DELETE_IF_REPLACED)

/// Signal proc for [COMSIG_FOOD_ATTEMPT_EAT], block feeding an organ to a mob if they are marked as ready to operate - to prevent mistakenly feeding your patient
/obj/item/organ/proc/block_nom(datum/source, mob/living/carbon/eater, mob/living/carbon/feeder)
	SIGNAL_HANDLER
	if(!HAS_TRAIT(eater, TRAIT_READY_TO_OPERATE))
		return NONE
	if(eater == feeder)
		to_chat(feeder, span_warning("You feel it unwise to eat [source] while you're undergoing surgery."))
	else
		to_chat(feeder, span_warning("The only thing you could think of doing with [source] right now is feeding it to [eater], but that doesn't seem right."))
	return BLOCK_EAT_ATTEMPT

/// Get all possible organ slots by checking every organ, and then store it and give it whenever needed
/proc/get_all_slots()
	var/static/list/all_organ_slots = list()

	if(!all_organ_slots.len)
		for(var/obj/item/organ/an_organ as anything in subtypesof(/obj/item/organ))
			if(!initial(an_organ.slot))
				continue
			all_organ_slots |= initial(an_organ.slot)

	return all_organ_slots
