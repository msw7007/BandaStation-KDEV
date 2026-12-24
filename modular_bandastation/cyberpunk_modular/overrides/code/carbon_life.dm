// Cyberpunk carbon life overrides kept outside core to reduce upstream merge conflicts.

/mob/living/carbon
	COOLDOWN_DECLARE(cyberpunk_pain_collapse_cd)
	/// Unrounded pain sum for the current bodypart Life pass. Null means the sum must be recalculated.
	var/tmp/bodypart_life_pain
	/// The limbs included in bodypart_life_pain, including stumps.
	var/tmp/list/bodypart_life_limbs

///////////////

/mob/living/carbon/get_chromity_overheat_floor()
	if(!has_neural_implant())
		return 0

	. = 0
	for(var/obj/item/organ/organ as anything in organs)
		. += organ.get_chromity_overheat_floor()
// BREATHING //
///////////////

// Start of a breath chain, calls [carbon/proc/breathe()]
/mob/living/carbon/proc/get_cyberpunk_breath_tick_interval()
	var/next_breath = 4
	var/obj/item/organ/lungs/L = get_organ_slot(ORGAN_SLOT_LUNGS)
	var/obj/item/organ/heart/H = get_organ_slot(ORGAN_SLOT_HEART)
	if(L)
		if(L.damage > L.high_threshold)
			next_breath--
	if(H)
		if(H.damage > H.high_threshold)
			next_breath--
	return next_breath

/mob/living/carbon/handle_breathing(seconds_per_tick)
	var/next_breath = get_cyberpunk_breath_tick_interval()

	if((SSmobs.times_fired % next_breath) == 0 || failed_last_breath)
		breathe(seconds_per_tick) //Breathe per 4 ticks if healthy, down to 2 if our lungs or heart are damaged, unless suffocating
		if(failed_last_breath)
			add_mood_event("suffocation", /datum/mood_event/suffocation)
		else
			clear_mood_event("suffocation")
	else
		if(isobj(loc))
			var/obj/location_as_object = loc
			location_as_object.handle_internal_lifeform(src,0)

// Second link in a breath chain, calls [carbon/proc/check_breath()]
/mob/living/carbon/breathe(seconds_per_tick)
	var/obj/item/organ/lungs = get_organ_slot(ORGAN_SLOT_LUNGS)
	var/is_on_internals = FALSE

	if(SEND_SIGNAL(src, COMSIG_CARBON_ATTEMPT_BREATHE, seconds_per_tick) & COMSIG_CARBON_BLOCK_BREATH)
		return

	SEND_SIGNAL(src, COMSIG_CARBON_PRE_BREATHE, seconds_per_tick)

	// LIGHTWEIGHT ATMOS: water environment short-circuits normal breathing.
	// On a water turf without underwater gear, run the breath-hold timer
	// instead of pulling air from the environment.
	var/breathing_water = is_water_turf(get_turf(src))
	if(breathing_water)
		handle_water_breath(seconds_per_tick)
		if(!has_underwater_breathing())
			return
	else
		end_water_breath()

	var/area_breath_success = (breathing_water && HAS_TRAIT(src, TRAIT_NODROWN) && !internal && !external) || breathe_from_area(seconds_per_tick)

	var/datum/gas_mixture/breath

	if((lungs?.organ_flags & ORGAN_FAILING) || lungs?.cp13_controller?.controls(lungs, "breath"))
		losebreath++
	else if(!can_breathe_tube())
		if(pulledby?.grab_state >= GRAB_KILL)
			adjust_oxy_loss(CARBON_KILL_GRAB_OXYLOSS_RATE * seconds_per_tick, forced = TRUE)
			var/obj/item/bodypart/head = get_bodypart(BODY_ZONE_HEAD)
			head?.add_bodypart_pain(seconds_per_tick)
			adjust_brute_loss(0.5 * seconds_per_tick, required_bodytype = BODYTYPE_ORGANIC, brute_type = BODYPART_DAMAGE_BLUNT)
			losebreath++
		else if(stat == HARD_CRIT && undergoing_cardiac_arrest())
			adjust_oxy_loss(CARBON_HARDCRIT_OXYLOSS_RATE * seconds_per_tick, forced = TRUE)
			losebreath++

	// LIGHTWEIGHT ATMOS: external turf breathing uses Area oxygen only.
	// Internals, tanks and object-contained atmos keep the old gas mixture path.
	if((isturf(loc) || istype(loc, /obj/effect/cyberpunk_phantom_body)) && !internal && !external)
		if(!lungs)
			failed_last_breath = TRUE
			adjust_oxy_loss(CARBON_NO_LUNGS_OXYLOSS_RATE * seconds_per_tick, forced = TRUE)
			throw_alert(ALERT_NOT_ENOUGH_OXYGEN, /atom/movable/screen/alert/not_enough_oxy)
			return
		if(losebreath >= 1)
			losebreath--
			failed_last_breath = TRUE
			adjust_oxy_loss(CARBON_MISSED_BREATH_OXYLOSS_RATE * seconds_per_tick, forced = TRUE)
			if(prob(10))
				INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
			return
		failed_last_breath = !area_breath_success
		if(area_breath_success && get_oxy_loss())
			adjust_oxy_loss(-5 * seconds_per_tick, forced = TRUE)
		return

	//Suffocate
	if(losebreath >= 1) //You've missed a breath, take oxy damage
		losebreath--
		adjust_oxy_loss(CARBON_MISSED_BREATH_OXYLOSS_RATE * seconds_per_tick, forced = TRUE)
		if(prob(10))
			INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
		if(isobj(loc))
			var/obj/loc_as_obj = loc
			loc_as_obj.handle_internal_lifeform(src,0)
	else
		//Breathe from internal
		breath = get_breath_from_internal(BREATH_VOLUME)

		if(isnull(breath)) //in case of 0 pressure internals

			if(isobj(loc)) //Breathe from loc as object
				var/obj/loc_as_obj = loc
				breath = loc_as_obj.handle_internal_lifeform(src, BREATH_VOLUME)
		else //Breathe from loc as obj again
			is_on_internals = TRUE

			if(isobj(loc))
				var/obj/loc_as_obj = loc
				loc_as_obj.handle_internal_lifeform(src,0)

	if(check_breath(breath) && is_on_internals)
		// successful breath from internals, try to play the breathing sound
		if(!HAS_TRAIT(src, TRAIT_DEAF) && client?.prefs?.read_preference(/datum/preference/toggle/sound_breathing))
			breathing_loop.start()

	if(breath)
		if(isturf(loc))
			dump_gas_mixture_as_cloud(loc, breath)
		else
			loc.assume_air(breath)

/mob/living/carbon/has_smoke_protection()
	if(HAS_TRAIT(src, TRAIT_NOBREATH))
		return TRUE
	var/obj/item/organ/cyberimp/mouth/nasal_filter/filter = get_organ_slot(ORGAN_SLOT_NECK_AUG)
	if(istype(filter) && filter.try_cp13_implant_energy(0.25))
		return TRUE
	return FALSE

/**
 * This proc tests if the lungs can breathe, if the mob can breathe a given gas mixture, and throws/clears gas alerts.
 * If there are moles of gas in the given gas mixture, side-effects may be applied/removed on the mob.
 * This proc expects a lungs organ in order to breathe successfully, but does not defer any work to it.
 *
 * Returns TRUE if the breath was successful, or FALSE if otherwise.
 *
 * Arguments:
 * * breath: A gas mixture to test, or null.
 */
/mob/living/carbon/check_breath(datum/gas_mixture/breath)
	. = TRUE

	if(HAS_TRAIT(src, TRAIT_GODMODE))
		failed_last_breath = FALSE
		clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
		return

	if(HAS_TRAIT(src, TRAIT_NOBREATH))
		return

	// Breath may be null, so use a fallback "empty breath" for convenience.
	if(!breath)
		/// Fallback "empty breath" for convenience.
		var/static/datum/gas_mixture/immutable/empty_breath = new(BREATH_VOLUME)
		breath = empty_breath

	// Ensure gas volumes are present.
	breath.assert_gases(/datum/gas/bz, /datum/gas/carbon_dioxide, /datum/gas/freon, /datum/gas/plasma, /datum/gas/pluoxium, /datum/gas/miasma, /datum/gas/nitrous_oxide, /datum/gas/nitrium, /datum/gas/oxygen)

	/// The list of gases in the breath.
	var/list/breath_gases = breath.gases
	/// Indicates if there are moles of gas in the breath.
	var/has_moles = breath.total_moles() != 0

	var/obj/item/organ/lungs = get_organ_slot(ORGAN_SLOT_LUNGS)
	// Indicates if lungs can breathe without gas.
	if(!lungs)
		// Lungs are missing! Can't breathe.
		// Simulates breathing zero moles of gas.
		has_moles = FALSE
		// Extra damage, let God sort ’em out!
		adjust_oxy_loss(CARBON_NO_LUNGS_OXYLOSS_RATE * SSMOBS_DT, forced = TRUE)

	/// Minimum O2 before suffocation.
	var/safe_oxygen_min = 16
	/// Maximum CO2 before side-effects.
	var/safe_co2_max = 10
	/// Maximum Plasma before side-effects.
	var/safe_plas_max = 0.05
	/// Maximum Pluoxum before side-effects.
	var/gas_stimulation_min = 0.002 // For Pluoxium
	// Vars for N2O induced euphoria, stun, and sleep.
	var/n2o_euphoria = EUPHORIA_LAST_FLAG
	var/n2o_para_min = 1
	var/n2o_sleep_min = 5

	// Partial pressures in our breath
	// Main gases.
	var/pluoxium_pp = 0
	var/o2_pp = 0
	var/plasma_pp = 0
	var/co2_pp = 0
	// Trace gases ordered alphabetically.
	var/bz_pp = 0
	var/freon_pp = 0
	var/n2o_pp = 0
	var/nitrium_pp = 0
	var/miasma_pp = 0

	var/can_breathe_vacuum = HAS_TRAIT(src, TRAIT_NO_BREATHLESS_DAMAGE)

	// Check for moles of gas and handle partial pressures / special conditions.
	if(has_moles)
		// Breath has more than 0 moles of gas.
		// Partial pressures of "main gases".
		pluoxium_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/pluoxium][MOLES])
		o2_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/oxygen][MOLES] + (PLUOXIUM_PROPORTION * pluoxium_pp))
		plasma_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/plasma][MOLES])
		co2_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/carbon_dioxide][MOLES])
		// Partial pressures of "trace" gases.
		bz_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/bz][MOLES])
		freon_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/freon][MOLES])
		miasma_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/miasma][MOLES])
		n2o_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/nitrous_oxide][MOLES])
		nitrium_pp = breath.get_breath_partial_pressure(breath_gases[/datum/gas/nitrium][MOLES])

	// Breath has 0 moles of gas.
	else if(can_breathe_vacuum)
		// The mob can breathe anyways. What are you? Some bottom-feeding, scum-sucking algae eater?
		failed_last_breath = FALSE
		// Vacuum-adapted lungs regenerate oxyloss even when breathing nothing.
		if(health >= crit_threshold)
			adjust_oxy_loss(-5)
	else
		// Can't breathe! Lungs are missing, and/or breath is empty.
		. = FALSE
		failed_last_breath = TRUE

	//-- PLUOXIUM --//
	// Behaves like Oxygen with 8X efficacy, but metabolizes into a reagent.
	if(pluoxium_pp)
		// Inhale Pluoxium. Exhale nothing.
		breath_gases[/datum/gas/pluoxium][MOLES] = 0
		// Metabolize to reagent.
		if(pluoxium_pp > gas_stimulation_min)
			var/existing = reagents.get_reagent_amount(/datum/reagent/pluoxium)
			reagents.add_reagent(/datum/reagent/pluoxium, max(0, 1 - existing))

	//-- OXYGEN --//
	// Carbons need only Oxygen to breathe properly.
	var/oxygen_used = 0
	// Minimum Oxygen effects. "Too little oxygen!"
	if(!can_breathe_vacuum && (o2_pp < safe_oxygen_min))
		// Breathe insufficient amount of O2.
		oxygen_used = handle_suffocation(o2_pp, safe_oxygen_min, breath_gases[/datum/gas/oxygen][MOLES])
		if(!HAS_TRAIT(src, TRAIT_ANOSMIA))
			throw_alert(ALERT_NOT_ENOUGH_OXYGEN, /atom/movable/screen/alert/not_enough_oxy)
	else
		// Enough oxygen to breathe.
		failed_last_breath = FALSE
		clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
		if(o2_pp)
			// Inhale O2.
			oxygen_used = breath_gases[/datum/gas/oxygen][MOLES]
			// Heal mob if not in crit.
			if(health >= crit_threshold)
				adjust_oxy_loss(-5)
	// Exhale equivalent amount of CO2.
	if(o2_pp)
		breath_gases[/datum/gas/oxygen][MOLES] -= oxygen_used
		breath_gases[/datum/gas/carbon_dioxide][MOLES] += oxygen_used

	//-- CARBON DIOXIDE --//
	// Maximum CO2 effects. "Too much CO2!"
	if(co2_pp > safe_co2_max)
		// CO2 side-effects.
		// Give the mob a chance to notice.
		if(prob(20))
			INVOKE_ASYNC(src, PROC_REF(emote), "cough")
		// If it's the first breath with too much CO2 in it, lets start a counter, then have them pass out after 12s or so.
		if(!co2overloadtime)
			co2overloadtime = world.time
		else if((world.time - co2overloadtime) > 12 SECONDS)
			if(!HAS_TRAIT(src, TRAIT_ANOSMIA))
				throw_alert(ALERT_TOO_MUCH_CO2, /atom/movable/screen/alert/too_much_co2)
			Unconscious(6 SECONDS)
			// Lets hurt em a little, let them know we mean business.
			adjust_oxy_loss(3)
			// They've been in here 30s now, start to kill them for their own good!
			if((world.time - co2overloadtime) > 30 SECONDS)
				adjust_oxy_loss(8)
	else
		// Reset side-effects.
		co2overloadtime = 0
		clear_alert(ALERT_TOO_MUCH_CO2)

	//-- PLASMA --//
	// Maximum Plasma effects. "Too much Plasma!"
	if(plasma_pp > safe_plas_max)
		// Plasma side-effects.
		var/ratio = (breath_gases[/datum/gas/plasma][MOLES] / safe_plas_max) * 10
		adjust_tox_loss(clamp(ratio, MIN_TOXIC_GAS_DAMAGE, MAX_TOXIC_GAS_DAMAGE))
		if(!HAS_TRAIT(src, TRAIT_ANOSMIA))
			throw_alert(ALERT_TOO_MUCH_PLASMA, /atom/movable/screen/alert/too_much_plas)
	else
		// Reset side-effects.
		clear_alert(ALERT_TOO_MUCH_PLASMA)

	//-- TRACES --//
	// If there's some other funk in the air lets deal with it here.

	//-- BZ --//
	// (Facepunch port of their Agent B)
	if(bz_pp)
		if(bz_pp > 1)
			adjust_hallucinations(20 SECONDS)
		else if(bz_pp > 0.01)
			adjust_hallucinations(10 SECONDS)

	//-- FREON --//
	if(freon_pp)
		adjust_fire_loss(freon_pp * 0.25, burn_type = BODYPART_DAMAGE_COLD)

	//-- MIASMA --//
	if(!miasma_pp)
	// Clear moodlet if no miasma at all.
		clear_mood_event("smell")
	else
		// Miasma side-effects.
		if (HAS_TRAIT(src, TRAIT_ANOSMIA)) //We can't feel miasma without sense of smell
			return
		switch(miasma_pp)
			if(0.25 to 5)
				// At lower pp, give out a little warning
				clear_mood_event("smell")
				if(prob(5))
					to_chat(src, span_notice("Вы ловите в воздухе неприятный запах."))
			if(5 to 20)
				//At somewhat higher pp, warning becomes more obvious
				if(prob(15))
					to_chat(src, span_warning("Вы ловите в комнате запах чего-то ужасно разложившегося."))
					add_mood_event("smell", /datum/mood_event/disgust/bad_smell)
			if(15 to 30)
				//Small chance to vomit. By now, people have internals on anyway
				if(prob(5))
					to_chat(src, span_warning("Вонь от гниющих туш невыносима!"))
					add_mood_event("smell", /datum/mood_event/disgust/nauseating_stench)
					vomit(VOMIT_CATEGORY_DEFAULT)
			if(30 to INFINITY)
				//Higher chance to vomit. Let the horror start
				if(prob(25))
					to_chat(src, span_warning("Вонь от гниющих туш невыносима!"))
					add_mood_event("smell", /datum/mood_event/disgust/nauseating_stench)
					vomit(VOMIT_CATEGORY_DEFAULT)
			else
				clear_mood_event("smell")

	//-- NITROUS OXIDE --//
	if(n2o_pp > n2o_para_min)
		// More N2O, more severe side-effects. Causes stun/sleep.
		n2o_euphoria = EUPHORIA_ACTIVE
		if(!HAS_TRAIT(src, TRAIT_ANOSMIA))
			throw_alert(ALERT_TOO_MUCH_N2O, /atom/movable/screen/alert/too_much_n2o)
		// give them one second of grace to wake up and run away a bit!
		if(!HAS_TRAIT(src, TRAIT_SLEEPIMMUNE))
			Unconscious(6 SECONDS)
		// Enough to make the mob sleep.
		if(n2o_pp > n2o_sleep_min)
			Sleeping(max(AmountSleeping() + 40, 200))
	else if(n2o_pp > 0.01)
		// No alert for small amounts, but the mob randomly feels euphoric.
		if(prob(20))
			n2o_euphoria = EUPHORIA_ACTIVE
			INVOKE_ASYNC(src, PROC_REF(emote), pick("giggle", "laugh"))
		else
			n2o_euphoria = EUPHORIA_INACTIVE
	else
	// Reset side-effects, for zero or extremely small amounts of N2O.
		n2o_euphoria = EUPHORIA_INACTIVE
		clear_alert(ALERT_TOO_MUCH_N2O)

	//-- NITRIUM --//
	if(nitrium_pp)
		var/need_mob_update = FALSE
		if(nitrium_pp > 0.5)
			need_mob_update += adjust_fire_loss(nitrium_pp * 0.15, updating_health = FALSE)
		if(nitrium_pp > 5)
			need_mob_update += adjust_tox_loss(nitrium_pp * 0.05, updating_health = FALSE)
		if(need_mob_update)
			updatehealth()

	// Handle chemical euphoria mood event, caused by N2O.
	if (n2o_euphoria == EUPHORIA_ACTIVE)
		add_mood_event("chemical_euphoria", /datum/mood_event/chemical_euphoria)
	else if (n2o_euphoria == EUPHORIA_INACTIVE)
		clear_mood_event("chemical_euphoria")
	// Activate mood on first flag, remove on second, do nothing on third.

	if(has_moles)
		handle_breath_temperature(breath)

	breath.garbage_collect()

/// Applies suffocation side-effects to a given Human, scaling based on ratio of required pressure VS "true" pressure.
/// If pressure is greater than 0, the return value will represent the amount of gas successfully breathed.
/mob/living/carbon/handle_suffocation(breath_pp = 0, safe_breath_min = 0, true_pp = 0)
	. = 0
	// Can't suffocate without minimum breath pressure.
	if(!safe_breath_min)
		return
	// Mob is suffocating.
	failed_last_breath = TRUE
	// Give them a chance to notice something is wrong.
	if(prob(20))
		INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
	// Mob is at critical health, check if they can be damaged further.
	if(health < crit_threshold)
		// Mob is immune to damage at critical health.
		if(HAS_TRAIT(src, TRAIT_NOCRITDAMAGE))
			return
		// Reagents like Epinephrine stop suffocation at critical health.
		if(reagents.has_reagent(/datum/reagent/medicine/epinephrine, needs_metabolizing = TRUE))
			return
	// Low pressure.
	if(breath_pp)
		var/ratio = safe_breath_min / breath_pp
		adjust_oxy_loss(min(5 * ratio, 3))
		return true_pp * ratio / 6
	// Zero pressure.
	if(health >= crit_threshold)
		adjust_oxy_loss(3)
	else
		adjust_oxy_loss(1)

/// Fourth and final link in a breath chain
/mob/living/carbon/handle_breath_temperature(datum/gas_mixture/breath)
	// The air you breathe out should match your body temperature
	breath.temperature = bodytemperature

/// Attempts to take a breath from the external or internal air tank.
/mob/living/carbon/get_breath_from_internal(volume_needed)
	if(invalid_internals())
		// Unexpectely lost breathing apparatus and ability to breathe from the internal air tank.
		cutoff_internals()
		return
	if (external)
		. = external.remove_air_volume(volume_needed)
	else if (internal)
		. = internal.remove_air_volume(volume_needed)
	else
		// Return without taking a breath if there is no air tank.
		return
	// To differentiate between no internals and active, but empty internals.
	return . || FALSE

/mob/living/carbon/handle_blood(seconds_per_tick)
	return

/mob/living/carbon/reagent_tick(datum/reagent/chem, seconds_per_tick)
	. = ..()
	if(. & COMSIG_MOB_STOP_REAGENT_TICK)
		return

	var/datum/blood_type/blood_type = get_bloodtype()
	if(!blood_type)
		return

	if(chem.type == blood_type?.restoration_chem && get_blood_volume() < BLOOD_VOLUME_NORMAL)
		// Don't clamp this to BLOOD_VOLUME_NORMAL. Reagents have quantization, making an clamped threshold janky.
		adjust_blood_volume(BLOOD_REGEN_FACTOR * seconds_per_tick)
		reagents.remove_reagent(chem.type, chem.metabolization_rate * seconds_per_tick)
		return COMSIG_MOB_STOP_REAGENT_TICK

/mob/living/carbon/proc/get_bloodstream_reagent_multiplier(methods, list/cached_reagents)
	if(methods & INHALE)
		return get_organ_efficiency(ORGAN_SLOT_LUNGS)
	if(methods & (INJECT|PATCH|TOUCH))
		if(reagents_bypass_bloodstream_multiplier(cached_reagents))
			return 1
		return BLOOD_VOLUME_NORMAL ? clamp(get_blood_volume(apply_modifiers = TRUE) / BLOOD_VOLUME_NORMAL, 0, 1) : 1
	return 1

/mob/living/carbon/proc/get_reagent_metabolism_organ_multiplier()
	if(isnull(has_dna()))
		return 1

	var/heart_efficiency = needs_heart() ? get_organ_efficiency(ORGAN_SLOT_HEART) : 1
	var/obj/item/organ/liver/liver = get_organ_slot(ORGAN_SLOT_LIVER)
	var/liver_efficiency = liver?.get_efficiency() || 0
	if(!liver && (HAS_TRAIT(src, TRAIT_STABLELIVER) || HAS_TRAIT(src, TRAIT_LIVERLESS_METABOLISM)))
		liver_efficiency = 1

	return clamp(heart_efficiency * liver_efficiency, 0, 1.25)

/mob/living/carbon/proc/reagents_bypass_bloodstream_multiplier(list/cached_reagents)
	if(!length(cached_reagents))
		return FALSE

	var/datum/blood_type/blood_type = get_bloodtype()
	var/datum/reagent/blood_reagent = get_blood_reagent()
	for(var/datum/reagent/reagent as anything in cached_reagents)
		if(reagent.type == blood_reagent)
			continue
		if(reagent.type == /datum/reagent/medicine/salglu_solution)
			continue
		if(blood_type?.restoration_chem && reagent.type == blood_type.restoration_chem)
			continue
		return FALSE
	return TRUE

/mob/living/carbon/proc/convert_liverless_reagents_to_toxin(seconds_per_tick)
	if(!reagents?.total_volume)
		return 0

	var/converted_toxin = 0
	var/datum/blood_type/blood_type = get_bloodtype()
	var/datum/reagent/blood_reagent = get_blood_reagent()
	var/list/cached_reagents = reagents.reagent_list.Copy()
	for(var/datum/reagent/reagent as anything in cached_reagents)
		if(QDELETED(reagent) || reagent.self_consuming)
			continue
		if(reagent.type == blood_reagent)
			continue
		if(reagent.type == /datum/reagent/medicine/salglu_solution)
			continue
		if(blood_type?.restoration_chem && reagent.type == blood_type.restoration_chem)
			continue
		var/converted_amount = min(reagent.volume, reagent.compute_metabolization(src, seconds_per_tick))
		if(converted_amount <= 0)
			continue
		reagents.remove_reagent(reagent.type, converted_amount)
		converted_toxin += converted_amount
	return converted_toxin

/mob/living/carbon/reagent_expose(datum/reagent/chem, methods = TOUCH, reac_volume, show_message = TRUE, touch_protection = 0)
	. = ..()

	if(. & COMPONENT_NO_EXPOSE_REAGENTS)
		return

	if(!(methods & INJECT) && !((methods & INGEST) && HAS_TRAIT(src, TRAIT_DRINKS_BLOOD)))
		return

	var/datum/blood_type/blood_type = get_bloodtype()
	if(blood_type.reagent_type != chem.type)
		return

	var/cached_blood_volume = get_blood_volume()

	var/blood_added = adjust_blood_volume(round(reac_volume, CHEMICAL_VOLUME_ROUNDING))
	reagents.remove_reagent(chem.type, blood_added)

	if(chem.data?[BLOOD_DATA_SYNTH_CONTENT] && !IS_BLOOD_ALWAYS_SYNTHETIC(src))
		var/added_synth_volume = blood_added * chem.data[BLOOD_DATA_SYNTH_CONTENT]
		var/existing_synth_volume = cached_blood_volume * get_blood_synth_content()

		if (added_synth_volume != 0 || existing_synth_volume != 0)
			// A simple weighted average that simplifies down to "total synth volume / total blood volume" i.e. "how much of our blood is synthetic"
			AddComponent(/datum/component/synth_blood, (added_synth_volume + existing_synth_volume) / (blood_added + cached_blood_volume))

	if(chem.data?["blood_type"])
		var/datum/blood_type/donor_type = chem.data["blood_type"]
		if(!(donor_type.type_key() in blood_type.compatible_types))
			reagents.add_reagent(/datum/reagent/toxin, reac_volume * 0.5)
			return COMPONENT_NO_EXPOSE_REAGENTS

	return COMPONENT_NO_EXPOSE_REAGENTS

/mob/living/carbon/proc/handle_bodyparts(seconds_per_tick)
	var/list/limbs = get_bodyparts(include_stumps = TRUE)
	if(bodypart_life_limbs)
		bodypart_life_pain = null
	else
		bodypart_life_limbs = limbs
		bodypart_life_pain = sum_pain(limbs)
	for(var/obj/item/bodypart/limb as anything in limbs)
		. |= limb.on_life(seconds_per_tick)
	if(bodypart_life_limbs == limbs)
		bodypart_life_pain = null
		bodypart_life_limbs = null

/mob/living/carbon/proc/get_organ_efficiency(slot)
	var/obj/item/organ/organ = get_organ_slot(slot)
	var/efficiency = organ?.get_efficiency() || 0
	if(slot == ORGAN_SLOT_LUNGS && reagents?.has_reagent(/datum/reagent/inverse/cp13_medicine/bronchostazine, needs_metabolizing = TRUE))
		return efficiency * 0.65
	if(slot == ORGAN_SLOT_LIVER && reagents?.has_reagent(/datum/reagent/inverse/cp13_medicine/higatox, needs_metabolizing = TRUE))
		return efficiency * 0.75
	return efficiency

/mob/living/carbon/proc/get_lung_puncture_count()
	var/obj/item/organ/lungs/lungs = get_organ_slot(ORGAN_SLOT_LUNGS)
	return lungs?.lung_punctures || 0

/mob/living/carbon/proc/get_blood_oxygen_transport_ratio()
	return BLOOD_VOLUME_NORMAL ? clamp(get_blood_volume(apply_modifiers = TRUE) / BLOOD_VOLUME_NORMAL, 0, 1) : 1

/mob/living/carbon/proc/get_lung_oxygen_uptake_multiplier(lung_efficiency)
	if(HAS_TRAIT(src, TRAIT_NOBREATH))
		lung_efficiency = max(lung_efficiency, 1)
	return lung_efficiency * 2

/mob/living/carbon/proc/get_heart_oxygen_delivery_multiplier(heart_efficiency)
	if(undergoing_cardiac_arrest())
		heart_efficiency = 0
	var/datum/reagent/medicine/c2/penthrite/penthrite = reagents?.has_reagent(/datum/reagent/medicine/c2/penthrite, needs_metabolizing = TRUE)
	if(health <= HEALTH_THRESHOLD_CRIT && penthrite && !penthrite.overdosed && HAS_TRAIT_FROM(src, TRAIT_STABLEHEART, penthrite.type))
		heart_efficiency = max(heart_efficiency, 0.55)
	if(reagents?.has_reagent(/datum/reagent/inverse/cp13_penthrite, needs_metabolizing = TRUE))
		heart_efficiency *= 0.65
	if(health <= HEALTH_THRESHOLD_CRIT && reagents?.has_reagent(/datum/reagent/inverse/cp13_medicine/adrenolysin, needs_metabolizing = TRUE))
		heart_efficiency *= 0.75
	return heart_efficiency * 3

/mob/living/carbon/proc/get_oxygenation_target(blood_transport, heart_delivery, lung_uptake, pressure)
	return clamp(blood_transport * heart_delivery * pressure * lung_uptake * 16.7, 0, 100)

/mob/living/carbon/proc/should_lower_blood_pressure(blood_transport)
	return (IsSleeping() || body_position == LYING_DOWN) && CAN_HAVE_BLOOD(src) && blood_transport < (BLOOD_VOLUME_SAFE / BLOOD_VOLUME_NORMAL)

/mob/living/carbon/proc/handle_oxygenation(seconds_per_tick)
	var/blood_transport = get_blood_oxygen_transport_ratio()
	var/heart_efficiency = get_organ_efficiency(ORGAN_SLOT_HEART)
	var/lung_efficiency = get_organ_efficiency(ORGAN_SLOT_LUNGS)
	if(cp13_has(ORGAN_SLOT_LIVER, /obj/item/organ/liver/cp13_crop))
		blood_pressure = 0.9
	else if(should_lower_blood_pressure(blood_transport))
		blood_pressure = max(0.9, blood_pressure - 0.01 * seconds_per_tick)
	else
		blood_pressure = initial(blood_pressure)
	var/new_oxygenation = get_oxygenation_target(
		blood_transport,
		get_heart_oxygen_delivery_multiplier(heart_efficiency),
		get_lung_oxygen_uptake_multiplier(lung_efficiency),
		blood_pressure,
	)
	if(new_oxygenation < oxygenation)
		oxygenation = max(new_oxygenation, oxygenation - 2 * seconds_per_tick)
	else
		oxygenation = min(new_oxygenation, oxygenation + 5 * seconds_per_tick)
	oxyloss = max(oxyloss, 100 - oxygenation)
	handle_low_oxygen_organ_damage(seconds_per_tick)

/mob/living/carbon/proc/handle_low_oxygen_organ_damage(seconds_per_tick)
	var/blood_percent = (BLOOD_VOLUME_NORMAL && CAN_HAVE_BLOOD(src)) ? clamp((get_blood_volume(apply_modifiers = TRUE) / BLOOD_VOLUME_NORMAL) * 100, 0, 100) : 100
	var/heart_supply_deficit = max(40 - oxygenation, 40 - blood_percent)
	if(heart_supply_deficit > 0)
		adjust_organ_loss(ORGAN_SLOT_HEART, (heart_supply_deficit / 40) * 0.5 * seconds_per_tick, required_organ_flag = ORGAN_ORGANIC)
	if(oxygenation < 70)
		adjust_organ_loss(ORGAN_SLOT_BRAIN, ((70 - oxygenation) / 70) * seconds_per_tick, required_organ_flag = ORGAN_ORGANIC)
	if(oxygenation < 10)
		adjust_organ_loss(ORGAN_SLOT_LIVER, ((10 - oxygenation) / 10) * seconds_per_tick, required_organ_flag = ORGAN_ORGANIC)
	if(oxygenation < 5)
		var/damage = ((5 - oxygenation) / 5) * seconds_per_tick
		adjust_organ_loss(ORGAN_SLOT_STOMACH, damage, required_organ_flag = ORGAN_ORGANIC)
		adjust_organ_loss(ORGAN_SLOT_EYES, damage, required_organ_flag = ORGAN_ORGANIC)
		adjust_organ_loss(ORGAN_SLOT_EARS, damage, required_organ_flag = ORGAN_ORGANIC)
	if(oxygenation <= 0)
		adjust_organ_loss(ORGAN_SLOT_TONGUE, 1 * seconds_per_tick, required_organ_flag = ORGAN_ORGANIC)

/mob/living/carbon/handle_organs(seconds_per_tick)
	if(stat == DEAD)
		if(reagents && (reagents.has_reagent(/datum/reagent/toxin/formaldehyde, 1) || reagents.has_reagent(/datum/reagent/cryostylane))) // No organ decay if the body contains formaldehyde.
			return
		for(var/obj/item/organ/organ in organs)
			// On-death is where organ decay is handled
			if(organ?.owner) // organ + owner can be null due to reagent metabolization causing organ shuffling
				organ.on_death(seconds_per_tick)
			// We need to re-check the stat every organ, as one of our others may have revived us
			if(stat != DEAD)
				break
		return

	// NOTE: organs_slot is sorted by GLOB.organ_process_order on insertion
	for(var/slot in organs_slot)
		// We don't use get_organ_slot here because we know we have the organ we want, since we're iterating the list containing em already
		// This code is hot enough that it's just not worth the time
		var/obj/item/organ/organ = organs_slot[slot]
		if(organ?.owner) // This exist mostly because reagent metabolization can cause organ reshuffling
			organ.on_life(seconds_per_tick)

	if(undergoing_cardiac_arrest())
		for(var/obj/item/organ/organ as anything in organs)
			if(organ?.owner)
				organ.on_death(seconds_per_tick)

/mob/living/carbon/proc/handle_diseases(seconds_per_tick)
	for(var/datum/disease/disease as anything in diseases)
		if(QDELETED(disease)) //Got cured/deleted while the loop was still going.
			continue
		if(stat != DEAD || disease.process_dead)
			disease.stage_act(seconds_per_tick)

/mob/living/carbon/proc/handle_mutations(time_since_irradiated, seconds_per_tick)
	if(!LAZYLEN(dna?.temporary_mutations))
		return

	for(var/mut, mut_data in dna.temporary_mutations)
		if(mut_data < world.time)
			if(!LAZYLEN(dna.previous))
				continue
			if(mut == UI_CHANGED)
				if(dna.previous["UI"])
					dna.unique_identity = merge_text(dna.unique_identity,dna.previous["UI"])
					updateappearance(mutations_overlay_update=1)
					dna.previous.Remove("UI")
				LAZYREMOVE(dna.temporary_mutations, mut)
				continue
			if(mut == UF_CHANGED)
				if(dna.previous["UF"])
					dna.unique_features = merge_text(dna.unique_features,dna.previous["UF"])
					updateappearance(mutcolor_update=1, mutations_overlay_update=1)
					dna.previous.Remove("UF")
				LAZYREMOVE(dna.temporary_mutations, mut)
				continue
			if(mut == UE_CHANGED)
				if(dna.previous["name"])
					real_name = dna.previous["name"]
					name = real_name
					dna.previous.Remove("name")
				if(dna.previous["UE"])
					dna.unique_enzymes = dna.previous["UE"]
					dna.previous.Remove("UE")
				if(dna.previous["blood_type"])
					set_blood_type(dna.previous["blood_type"])
					dna.previous.Remove("blood_type")
				LAZYREMOVE(dna.temporary_mutations, mut)
				continue

/**
 * Handles calling metabolization for dead people.
 * Due to how reagent metabolization code works this couldn't be done anywhere else.
 *
 * Arguments:
 * - seconds_per_tick: The amount of time that has elapsed since the last tick.
 * - times_fired: The number of times SSmobs has ticked.
 */
/mob/living/carbon/handle_dead_metabolization(seconds_per_tick)
	if(stat != DEAD)
		return
	reagents?.metabolize(src, seconds_per_tick, can_overdose = TRUE, liverless = TRUE, dead = TRUE) // Your liver doesn't work while you're dead.

/// Base carbon environment handler, adds natural stabilization
/mob/living/carbon/handle_environment(datum/gas_mixture/environment, seconds_per_tick)
	var/areatemp = get_temperature(environment)

	if(stat != DEAD) // If you are dead your body does not stabilize naturally
		natural_bodytemperature_stabilization(environment, seconds_per_tick)

	else if(!on_fire && areatemp < bodytemperature) // lowers your dead body temperature to room temperature over time
		adjust_bodytemperature((areatemp - bodytemperature), use_insulation=FALSE, use_steps=TRUE)

	if(!on_fire || areatemp > bodytemperature) // If we are not on fire or the area is hotter
		adjust_bodytemperature((areatemp - bodytemperature), use_insulation=TRUE, use_steps=TRUE)

/**
 * Used to stabilize the body temperature back to normal on living mobs
 *
 * Arguments:
 * - [environemnt][/datum/gas_mixture]: The environment gas mix
 * - seconds_per_tick: The amount of time that has elapsed since the last tick
 * - times_fired: The number of times SSmobs has ticked
 */
/mob/living/carbon/natural_bodytemperature_stabilization(datum/gas_mixture/environment, seconds_per_tick)
	var/areatemp = get_temperature(environment)
	var/body_temperature_difference = get_body_temp_normal() - bodytemperature
	var/natural_change = 0

	// We are very cold, increase body temperature
	if(bodytemperature <= BODYTEMP_COLD_DAMAGE_LIMIT)
		natural_change = max((body_temperature_difference * metabolism_efficiency / BODYTEMP_AUTORECOVERY_DIVISOR), \
			BODYTEMP_AUTORECOVERY_MINIMUM)

	// we are cold, reduce the minimum increment and do not jump over the difference
	else if(bodytemperature > BODYTEMP_COLD_DAMAGE_LIMIT && bodytemperature < get_body_temp_normal())
		natural_change = max(body_temperature_difference * metabolism_efficiency / BODYTEMP_AUTORECOVERY_DIVISOR, \
			min(body_temperature_difference, BODYTEMP_AUTORECOVERY_MINIMUM / 4))

	// We are hot, reduce the minimum increment and do not jump below the difference
	else if(bodytemperature > get_body_temp_normal() && bodytemperature <= BODYTEMP_HEAT_DAMAGE_LIMIT)
		natural_change = min(body_temperature_difference * metabolism_efficiency / BODYTEMP_AUTORECOVERY_DIVISOR, \
			max(body_temperature_difference, -(BODYTEMP_AUTORECOVERY_MINIMUM / 4)))

	// We are very hot, reduce the body temperature
	else if(bodytemperature >= BODYTEMP_HEAT_DAMAGE_LIMIT)
		natural_change = min((body_temperature_difference / BODYTEMP_AUTORECOVERY_DIVISOR), -BODYTEMP_AUTORECOVERY_MINIMUM)

	var/thermal_protection = 1 - get_insulation_protection(areatemp) // invert the protection
	if(areatemp > bodytemperature) // It is hot here
		if(bodytemperature < get_body_temp_normal())
			// Our bodytemp is below normal we are cold, insulation helps us retain body heat
			// and will reduce the heat we lose to the environment
			natural_change = (thermal_protection + 1) * natural_change
		else
			// Our bodytemp is above normal and sweating, insulation hinders out ability to reduce heat
			// but will reduce the amount of heat we get from the environment
			natural_change = (1 / (thermal_protection + 1)) * natural_change
	else // It is cold here
		if(!on_fire) // If on fire ignore ignore local temperature in cold areas
			if(bodytemperature < get_body_temp_normal())
				// Our bodytemp is below normal, insulation helps us retain body heat
				// and will reduce the heat we lose to the environment
				natural_change = (thermal_protection + 1) * natural_change
			else
				// Our bodytemp is above normal and sweating, insulation hinders out ability to reduce heat
				// but will reduce the amount of heat we get from the environment
				natural_change = (1 / (thermal_protection + 1)) * natural_change

	// Apply the natural stabilization changes
	adjust_bodytemperature(natural_change * seconds_per_tick)

/**
 * Get the insulation that is appropriate to the temperature you're being exposed to.
 * All clothing, natural insulation, and traits are combined returning a single value.
 *
 * required temperature The Temperature that you're being exposed to
 *
 * return the percentage of protection as a value from 0 - 1
**/
/mob/living/carbon/get_insulation_protection(temperature)
	return (temperature > bodytemperature) ? get_heat_protection(temperature) : get_cold_protection(temperature)

/// This returns the percentage of protection from heat as a value from 0 - 1
/// temperature is the temperature you're being exposed to
/mob/living/carbon/get_heat_protection(temperature)
	return heat_protection

/// This returns the percentage of protection from cold as a value from 0 - 1
/// temperature is the temperature you're being exposed to
/mob/living/carbon/get_cold_protection(temperature)
	return cold_protection

/**
 * Have two mobs share body heat between each other.
 * Account for the insulation and max temperature change range for the mob
 *
 * vars:
 * * M The mob/living/carbon that is sharing body heat
 */
/mob/living/carbon/share_bodytemperature(mob/living/carbon/M)
	var/temp_diff = bodytemperature - M.bodytemperature
	if(temp_diff > 0) // you are warm share the heat of life
		M.adjust_bodytemperature((temp_diff * 0.5), use_insulation=TRUE, use_steps=TRUE) // warm up the giver
		adjust_bodytemperature((temp_diff * -0.5), use_insulation=TRUE, use_steps=TRUE) // cool down the reciver

	else // they are warmer leech from them
		adjust_bodytemperature((temp_diff * -0.5) , use_insulation=TRUE, use_steps=TRUE) // warm up the reciver
		M.adjust_bodytemperature((temp_diff * 0.5), use_insulation=TRUE, use_steps=TRUE) // cool down the giver

/**
 * Adjust the body temperature of a mob
 * expanded for carbon mobs allowing the use of insulation and change steps
 *
 * vars:
 * * amount The amount of degrees to change body temperature by
 * * min_temp (optional) The minimum body temperature after adjustment
 * * max_temp (optional) The maximum body temperature after adjustment
 * * use_insulation (optional) modifies the amount based on the amount of insulation the mob has
 * * use_steps (optional) Use the body temp divisors and max change rates
 * * capped (optional) default True used to cap step mode
 */
/mob/living/carbon/adjust_bodytemperature(amount, min_temp=0, max_temp=INFINITY, use_insulation=FALSE, use_steps=FALSE, capped=TRUE)
	if(HAS_TRAIT(src, TRAIT_HYPOTHERMIC) && amount > 0) //Prevent warming up
		return
	// apply insulation to the amount of change
	if(use_insulation)
		amount *= (1 - get_insulation_protection(bodytemperature + amount))

	// Use the bodytemp divisors to get the change step, with max step size
	if(use_steps)
		amount = (amount > 0) ? (amount / BODYTEMP_HEAT_DIVISOR) : (amount / BODYTEMP_COLD_DIVISOR)
		// Clamp the results to the min and max step size
		if(capped)
			amount = (amount > 0) ? min(amount, BODYTEMP_HEATING_MAX) : max(amount, BODYTEMP_COOLING_MAX)

	if(bodytemperature >= min_temp && bodytemperature <= max_temp)
		bodytemperature = clamp(bodytemperature + amount, min_temp, max_temp)


///////////
//Stomach//
///////////

/mob/living/carbon/get_fullness(only_consumable)
	. = ..()

	var/obj/item/organ/stomach/belly = get_organ_slot(ORGAN_SLOT_STOMACH)
	if(!belly) //nothing to see here if we do not have a stomach
		return .

	for(var/datum/reagent/bits as anything in belly.reagents.reagent_list)
		// hack to get around stomachs having 5u stomach lining reagent ugugugu
		var/effective_volume = bits.volume
		if(belly.food_reagents[bits.type])
			effective_volume -= belly.food_reagents[bits.type]
		if(effective_volume <= 0)
			continue
		if(istype(bits, /datum/reagent/consumable))
			var/datum/reagent/consumable/goodbit = bits
			. += goodbit.get_nutriment_factor(src) * effective_volume / goodbit.metabolization_rate
			continue
		if(!only_consumable)
			continue
		. += 0.6 * effective_volume / bits.metabolization_rate //not food takes up space

	return .

/mob/living/carbon/has_reagent(reagent, amount = -1, needs_metabolizing = FALSE)
	. = ..()
	if(.)
		return
	var/obj/item/organ/stomach/belly = get_organ_slot(ORGAN_SLOT_STOMACH)
	if(!belly)
		return FALSE
	return belly.reagents.has_reagent(reagent, amount, needs_metabolizing)

/////////
//LIVER//
/////////

///Check to see if we have the liver, if not automatically gives you last-stage effects of lacking a liver.

/mob/living/carbon/handle_liver(seconds_per_tick)
	if(isnull(has_dna()))
		return

	var/obj/item/organ/liver/liver = get_organ_slot(ORGAN_SLOT_LIVER)
	if(liver)
		return

	reagents.end_metabolization(src, keep_liverless = TRUE) //Stops trait-based effects on reagents, to prevent permanent buffs
	reagents.metabolize(src, seconds_per_tick, can_overdose = TRUE, liverless = TRUE)
	var/liverless_toxin = convert_liverless_reagents_to_toxin(seconds_per_tick)
	if(liverless_toxin)
		adjust_tox_loss(liverless_toxin, updating_health = FALSE, forced = TRUE)

	if(HAS_TRAIT(src, TRAIT_STABLELIVER) || HAS_TRAIT(src, TRAIT_LIVERLESS_METABOLISM))
		return

	adjust_tox_loss(0.6 * seconds_per_tick, forced = TRUE)
	adjust_organ_loss(pick(ORGAN_SLOT_HEART, ORGAN_SLOT_LUNGS, ORGAN_SLOT_STOMACH, ORGAN_SLOT_EYES, ORGAN_SLOT_EARS), 0.5* seconds_per_tick)

/mob/living/carbon/undergoing_liver_failure()
	var/obj/item/organ/liver/liver = get_organ_slot(ORGAN_SLOT_LIVER)
	if(liver?.organ_flags & ORGAN_FAILING)
		return TRUE

////////////////
//BRAIN DAMAGE//
////////////////

/mob/living/carbon/handle_brain_damage(seconds_per_tick)
	for(var/T in get_traumas())
		var/datum/brain_trauma/BT = T
		BT.on_life(seconds_per_tick)

/////////////////////////////////////
//MONKEYS WITH TOO MUCH CHOLOESTROL//
/////////////////////////////////////

/mob/living/carbon/can_heartattack()
	if(!needs_heart())
		return FALSE
	var/obj/item/organ/heart/heart = get_organ_slot(ORGAN_SLOT_HEART)
	if(!heart || IS_ROBOTIC_ORGAN(heart))
		return FALSE
	return TRUE

/mob/living/carbon/needs_heart()
	if(HAS_TRAIT(src, TRAIT_STABLEHEART))
		return FALSE
	if(dna && dna.species && (!CAN_HAVE_BLOOD(src) || isnull(dna.species.mutantheart))) //not all carbons have species!
		return FALSE
	return TRUE

/*
 * The mob is having a heart attack
 *
 * NOTE: this is true if the mob has no heart and needs one, which can be surprising,
 * you are meant to use it in combination with can_heartattack for heart attack
 * related situations (i.e not just cardiac arrest)
 */
/mob/living/carbon/undergoing_cardiac_arrest()
	var/obj/item/organ/heart/heart = get_organ_slot(ORGAN_SLOT_HEART)
	if(istype(heart) && heart.is_beating())
		return FALSE
	else if(!needs_heart())
		return FALSE
	return TRUE

/**
 * Causes the mob to either start or stop having a heart attack.
 *
 * status - Pass TRUE to start a heart attack, or FALSE to stop one.
 *
 * Returns TRUE if heart status was changed (heart attack -> no heart attack, or visa versa)
 */
/mob/living/carbon/set_heartattack(status)
	if(status && !can_heartattack())
		return FALSE

	var/obj/item/organ/heart/heart = get_organ_slot(ORGAN_SLOT_HEART)
	if(!istype(heart))
		return FALSE

	if(status)
		return heart.Stop()

	return heart.Restart()
