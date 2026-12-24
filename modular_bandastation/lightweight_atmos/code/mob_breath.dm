/mob/living/carbon/proc/get_breath_filter_tags()
	var/list/tags = list()

	if(HAS_TRAIT(src, TRAIT_NOBREATH))
		tags |= GAS_FILTER_ANY
		return tags

	if(internal || external)
		tags |= GAS_FILTER_ANY
		return tags

	var/obj/item/clothing/mask/M = wear_mask
	if(istype(M))
		var/list/mask_tags = M.get_filter_tags()
		if(length(mask_tags))
			tags |= mask_tags

	return tags

/mob/living/proc/get_cyberpunk_environment_hazard_multiplier()
	return get_cyberpunk_survival_penalty_multiplier()

/mob/living/carbon/proc/apply_active_gas_clouds(seconds_per_tick)
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/has_clouds = FALSE
	for(var/obj/effect/gas_cloud/cloud in T)
		has_clouds = TRUE
		break
	if(!has_clouds)
		return
	var/list/blocked = get_breath_filter_tags()
	for(var/obj/effect/gas_cloud/cloud in T)
		if(QDELETED(cloud) || !cloud.effect)
			continue
		if(cloud.effect.is_filtered_by(blocked))
			continue
		var/effective_amount = cloud.effect.beneficial ? cloud.amount : cloud.amount * get_cyberpunk_environment_hazard_multiplier()
		cloud.effect.on_breathe(src, effective_amount, seconds_per_tick)

/mob/living/carbon/proc/breathe_from_area(seconds_per_tick)
	if(HAS_TRAIT(src, TRAIT_NOBREATH) || HAS_TRAIT(src, TRAIT_GODMODE))
		return TRUE
	if(internal || external)
		return TRUE
	if(HAS_TRAIT(src, TRAIT_PLASMA_LOVER_METABOLISM) && cp13_has(ORGAN_SLOT_LUNGS, /obj/item/organ/lungs/cp13_phoron) && cp13_phoron_cloud(get_turf(src)))
		clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
		return TRUE
	var/area/A = get_area(src)
	if(!A)
		return TRUE
	if(is_vacuum_turf(get_turf(src)))
		return FALSE
	var/oxygen_factor = biogenic_factor("G", 1)
	if(A.is_outdoor_air())
		A.consume_oxygen(AREA_AIR_O2_PER_BREATH * seconds_per_tick * oxygen_factor)
		return TRUE
	var/needed = AREA_AIR_O2_PER_BREATH * seconds_per_tick * oxygen_factor
	A.consume_oxygen(needed)
	A.release_co2(AREA_AIR_CO2_PER_BREATH * seconds_per_tick * oxygen_factor)
	var/quality = A.get_air_quality()
	switch(quality)
		if(AREA_AIR_QUALITY_GOOD)
			clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
			return TRUE
		if(AREA_AIR_QUALITY_TIGHT)
			if(prob(2 * seconds_per_tick))
				INVOKE_ASYNC(src, PROC_REF(emote), "cough")
			return TRUE
		if(AREA_AIR_QUALITY_SUFFOCATING)
			adjust_oxy_loss(1 * get_cyberpunk_environment_hazard_multiplier() * seconds_per_tick)
			throw_alert(ALERT_NOT_ENOUGH_OXYGEN, /atom/movable/screen/alert/not_enough_oxy)
			if(prob(20 * seconds_per_tick))
				INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
			return FALSE
		if(AREA_AIR_QUALITY_LETHAL)
			adjust_oxy_loss(3 * get_cyberpunk_environment_hazard_multiplier() * seconds_per_tick)
			losebreath += 0.5 * seconds_per_tick
			throw_alert(ALERT_NOT_ENOUGH_OXYGEN, /atom/movable/screen/alert/not_enough_oxy)
			if(prob(40 * seconds_per_tick))
				INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
			return FALSE
		if(AREA_AIR_QUALITY_TOXIC)
			var/hazard_multiplier = get_cyberpunk_environment_hazard_multiplier()
			adjust_tox_loss(0.5 * hazard_multiplier * seconds_per_tick)
			adjust_oxy_loss(0.5 * hazard_multiplier * seconds_per_tick)
			if(prob(20 * seconds_per_tick))
				INVOKE_ASYNC(src, PROC_REF(emote), "cough")
			return FALSE
	return TRUE
