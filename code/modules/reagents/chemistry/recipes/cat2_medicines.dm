
/*****BRUTE*****/
//oops no theme - standard reactions with no whistles

/datum/chemical_reaction/medicine/libital
	results = list(/datum/reagent/medicine/c2/libital = 3)
	required_reagents = list(/datum/reagent/phenol = 1, /datum/reagent/oxygen = 1, /datum/reagent/nitrogen = 1)
	required_temp = 225
	optimal_temp = 700
	overheat_temp = 840
	optimal_ph_min = 6
	optimal_ph_max = 10
	determin_ph_range = 4
	temp_exponent_factor = 1.75
	ph_exponent_factor = 1
	thermic_constant = 75
	H_ion_release = -6.5
	rate_up_lim = 40
	purity_min = 0.2
	reaction_flags = REACTION_PH_VOL_CONSTANT
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_BRUTE

/datum/chemical_reaction/medicine/probital
	results = list(/datum/reagent/medicine/c2/probital = 4)
	required_reagents = list(/datum/reagent/copper = 1, /datum/reagent/acetone = 2, /datum/reagent/consumable/nutriment/fat/oil/corn = 1)
	required_temp = 225
	optimal_temp = 700
	overheat_temp = 750
	optimal_ph_min = 4.5
	optimal_ph_max = 12
	determin_ph_range = 2
	temp_exponent_factor = 0.75
	ph_exponent_factor = 4
	thermic_constant = 50
	H_ion_release = -2.5
	rate_up_lim = 30
	purity_min = 0.35//15% window
	reaction_flags = REACTION_CLEAR_INVERSE | REACTION_PH_VOL_CONSTANT
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_BRUTE

/*****BURN*****/
//These are all endothermic!

//This is a relatively simple demonstration have splitting negatives/having purity based negatives

/datum/chemical_reaction/medicine/aiuri
	results = list(/datum/reagent/medicine/c2/aiuri = 4)
	required_reagents = list(/datum/reagent/ammonia = 1, /datum/reagent/toxin/acid = 1, /datum/reagent/hydrogen = 2)
	required_temp = 50
	optimal_temp = 300
	overheat_temp = 315
	optimal_ph_min = 4.8
	optimal_ph_max = 9
	determin_ph_range = 3
	temp_exponent_factor = 5
	ph_exponent_factor = 2
	thermic_constant = -400
	H_ion_release = 3
	rate_up_lim = 35
	purity_min = 0.25
	reaction_flags = REACTION_PH_VOL_CONSTANT
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_BURN

/datum/chemical_reaction/medicine/aiuri/overheated(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	. = ..()
	for(var/mob/living/living_mob in orange(3, get_turf(holder.my_atom)))
		if(living_mob.flash_act(1, length = 5))
			living_mob.set_eye_blur(20 SECONDS)
	holder.my_atom.audible_message(span_notice("[icon2html(holder.my_atom, viewers(DEFAULT_MESSAGE_RANGE, src))] The [holder.my_atom] lets out a loud bang!"))
	playsound(holder.my_atom, 'sound/effects/explosion/explosion1.ogg', 50, 1)

/datum/chemical_reaction/medicine/hercuri
	results = list(/datum/reagent/medicine/c2/hercuri = 4)
	required_reagents = list(/datum/reagent/consumable/aloejuice = 2, /datum/reagent/consumable/ice = 1, /datum/reagent/bromine = 1)
	is_cold_recipe = TRUE
	required_temp = WATER_MATTERSTATE_CHANGE_TEMP
	optimal_temp = 270
	overheat_temp = 235
	optimal_ph_min = 5.5
	optimal_ph_max = 8
	determin_ph_range = 2
	temp_exponent_factor = 1
	thermic_constant = 0
	H_ion_release = 0
	rate_up_lim = 50
	purity_min = 0.15
	reaction_flags = REACTION_PH_VOL_CONSTANT | REACTION_CLEAR_INVERSE
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_BURN

/datum/chemical_reaction/medicine/hercuri/overheated(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	if(off_cooldown(holder, equilibrium, 2, "hercuri_freeze"))
		return
	playsound(holder.my_atom, 'sound/effects/magic/ethereal_exit.ogg', 50, 1)
	holder.my_atom.visible_message("The reaction frosts over, releasing its chilly contents!")
	var/radius = max((equilibrium.step_target_vol/50), 1)
	freeze_radius(holder, equilibrium, 200, radius, 60 SECONDS) //drying agent exists
	explode_shockwave(holder, equilibrium, sound_and_text = FALSE)

/*****OXY*****/
//These react faster with optional oxygen, and have blastback effects! (the oxygen makes their fail states deadlier)

/datum/chemical_reaction/medicine/convermol
	results = list(/datum/reagent/medicine/c2/convermol = 4)
	required_reagents = list(/datum/reagent/consumable/korta_nectar = 2, /datum/reagent/nitrogen = 1, /datum/reagent/oxygen = 1)
	required_temp = 285
	mix_message = "The mixture rapidly turns into a dense pink liquid."
	optimal_temp = 305
	overheat_temp = 480
	optimal_ph_min = 5
	optimal_ph_max = 8.5
	determin_ph_range = 2
	temp_exponent_factor = 0.75
	ph_exponent_factor = 1.25
	thermic_constant = 0
	H_ion_release = 0
	rate_up_lim = 50
	purity_min = 0.25
	reaction_flags = REACTION_PH_VOL_CONSTANT|REACTION_CLEAR_INVERSE
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_OXY

/datum/chemical_reaction/medicine/convermol/overheated(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added, impure = FALSE)
	var/range = impure ? 4 : 3
	if(holder.has_reagent(/datum/reagent/oxygen))
		explode_shockwave(holder, equilibrium, range) //damage 5
	else
		explode_shockwave(holder, equilibrium, range, damage = 2)

/datum/chemical_reaction/medicine/convermol/overly_impure(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	. = ..()
	overheated(holder, equilibrium, step_volume_added, impure = TRUE)
	if(holder.has_reagent(/datum/reagent/oxygen))
		clear_reactants(holder, step_volume_added*2)
	else
		clear_reactants(holder)


/datum/chemical_reaction/medicine/tirimol
	results = list(/datum/reagent/medicine/c2/tirimol = 4)
	required_reagents = list(/datum/reagent/medicine/salbutamol = 3, /datum/reagent/acetone = 1, /datum/reagent/nitrogen = 1)
	mix_message = "The mixture turns into a tired reddish pink liquid."
	optimal_temp = 325
	overheat_temp = 530
	optimal_ph_min = 7.2
	optimal_ph_max = 8
	determin_ph_range = 3
	temp_exponent_factor = 4
	ph_exponent_factor = 1.8
	thermic_constant = 0
	H_ion_release = 0
	rate_up_lim = 50
	purity_min = 0.2
	reaction_flags = REACTION_PH_VOL_CONSTANT
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_OXY
	required_temp = 295

//Sleepytime for chem
/datum/chemical_reaction/medicine/tirimol/overheated(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added, impure = FALSE)
	var/bonus = impure ? 2 : 1
	if(holder.has_reagent(/datum/reagent/oxygen))
		explode_attack_chem(holder, equilibrium, /datum/reagent/inverse/healing/tirimol, 7.5*bonus, 2, ignore_eyes = TRUE) //since we're smoke/air based
		clear_products(holder, 5)//since we attacked
		explode_invert_smoke(holder, equilibrium, 3)
	else
		explode_invert_smoke(holder, equilibrium, 3)

/datum/chemical_reaction/medicine/tirimol/overly_impure(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	. = ..()
	overheated(holder, equilibrium, step_volume_added, impure = TRUE)
	clear_reactants(holder, 2)

/*****TOX*****/
//These all care about purity in their reactions

/datum/chemical_reaction/medicine/seiver
	results = list(/datum/reagent/medicine/c2/seiver = 3)
	required_reagents = list(/datum/reagent/nitrogen = 1, /datum/reagent/potassium = 1, /datum/reagent/aluminium = 1)
	mix_message = "The mixture gives out a goopy slorp."
	is_cold_recipe = TRUE
	required_temp = 320
	optimal_temp = 280
	overheat_temp = NO_OVERHEAT
	optimal_ph_min = 5
	optimal_ph_max = 8
	determin_ph_range = 2
	temp_exponent_factor = 1
	ph_exponent_factor = 0.5
	thermic_constant = -500
	H_ion_release = -2
	rate_up_lim = 15
	purity_min = 0.2
	reaction_flags = REACTION_PH_VOL_CONSTANT | REACTION_CLEAR_INVERSE
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_TOXIN

/datum/chemical_reaction/medicine/phytoiver
	results = list(/datum/reagent/medicine/c2/phytoiver = 4)
	required_reagents = list(/datum/reagent/consumable/soymilk = 2, /datum/reagent/consumable/salt = 1, /datum/reagent/oxygen = 1)
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_TOXIN

/datum/chemical_reaction/medicine/phytoitar
	results = list(/datum/reagent/medicine/c2/phytoitar = 4)
	required_reagents = list(/datum/reagent/consumable/aloejuice = 2, /datum/reagent/medicine/calomel = 1, /datum/reagent/consumable/sugar = 1)
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_OTHER

/datum/chemical_reaction/medicine/multiver
	results = list(/datum/reagent/medicine/c2/multiver = 4)
	required_reagents = list(/datum/reagent/medicine/calomel = 3, /datum/reagent/ash = 1, /datum/reagent/silicon = 1)
	mix_message = "The mixture yields a fine black powder."
	required_temp = 380
	optimal_temp = 400
	overheat_temp = 410
	optimal_ph_min = 6.2
	optimal_ph_max = 7
	determin_ph_range = 4
	temp_exponent_factor = 0.1
	ph_exponent_factor = 1
	thermic_constant = 0
	H_ion_release = 0
	rate_up_lim = 10
	purity_min = 0.1 //Fire is our worry for now
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_PLANT | REACTION_TAG_TOXIN

//You get nothing! I'm serious about staying under the heating requirements!
/datum/chemical_reaction/medicine/multiver/overheated(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	. = ..()
	var/datum/reagent/monover = holder.has_reagent(/datum/reagent/inverse/healing/monover)
	if(monover)
		holder.remove_reagent(/datum/reagent/inverse/healing/monover, monover.volume)
		holder.my_atom.audible_message(span_notice("[icon2html(holder.my_atom, viewers(DEFAULT_MESSAGE_RANGE, src))] The Monover bursts into flames from the heat!"))
		explode_fire_square(holder, equilibrium, 1)
		holder.my_atom.fire_act(holder.chem_temp, monover.volume)//I'm kinda banking on this setting the thing on fire. If you see this, then it didn't!

/datum/chemical_reaction/medicine/multiver/reaction_step(datum/reagents/holder, datum/equilibrium/reaction, delta_t, delta_ph, step_reaction_vol)
	. = ..()
	if(delta_ph < 0.35)
		//normalise delta_ph
		var/norm_d_ph = 1-(delta_ph/0.35)
		holder.chem_temp += norm_d_ph*12 //0 - 48 per second)
	if(delta_ph < 0.1)
		holder.my_atom.visible_message(span_notice("[icon2html(holder.my_atom, viewers(DEFAULT_MESSAGE_RANGE, src))] The Monover begins to glow!"))

/datum/chemical_reaction/medicine/syriniver
	results = list(/datum/reagent/medicine/c2/syriniver = 4)
	required_reagents = list(/datum/reagent/medicine/c2/seiver = 3, /datum/reagent/stable_plasma = 1, /datum/reagent/oxygen = 1)
	required_temp = 275
	optimal_temp = 305
	overheat_temp = NO_OVERHEAT
	optimal_ph_min = 7
	optimal_ph_max = 8
	determin_ph_range = 6
	temp_exponent_factor = 2
	ph_exponent_factor = 0.5
	thermic_constant = -20
	H_ion_release = 0
	rate_up_lim = 20 //affected by pH too
	purity_min = 0.3
	reaction_flags = REACTION_PH_VOL_CONSTANT
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_TOXIN

/datum/chemical_reaction/medicine/syriniver/reaction_step(datum/reagents/holder, datum/equilibrium/reaction, delta_t, delta_ph, step_reaction_vol)
	. = ..()
	reaction.delta_t = delta_t * delta_ph

/datum/chemical_reaction/medicine/penthrite
	results = list(/datum/reagent/medicine/c2/penthrite = 3)
	required_reagents = list(/datum/reagent/pentaerythritol = 1, /datum/reagent/acetone = 1,  /datum/reagent/toxin/acid/nitracid = 1 , /datum/reagent/wittel = 1)
	required_temp = 255
	optimal_temp = 350
	overheat_temp = 450
	optimal_ph_min = 5
	optimal_ph_max = 9
	determin_ph_range = 3
	temp_exponent_factor = 1
	ph_exponent_factor = 1
	thermic_constant = 150
	H_ion_release = -0.5
	rate_up_lim = 15
	purity_min = 0.55
	reaction_flags = REACTION_PH_VOL_CONSTANT
	reaction_tags = REACTION_TAG_EASY | REACTION_TAG_HEALING | REACTION_TAG_TOXIN

//overheat beats like a heart! (or is it overbeat?)
/datum/chemical_reaction/medicine/penthrite/overheated(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	. = ..()
	if(off_cooldown(holder, equilibrium, 1, "lub"))
		explode_shockwave(holder, equilibrium, 3, 2)
		playsound(holder.my_atom, 'sound/effects/health/slowbeat.ogg', 50, 1) // this is 2 mintues long (!) cut it up!
	if(off_cooldown(holder, equilibrium, 1, "dub", 0.5))
		explode_shockwave(holder, equilibrium, 3, 2, implosion = TRUE)
		playsound(holder.my_atom, 'sound/effects/health/slowbeat.ogg', 50, 1)
	explode_fire_vortex(holder, equilibrium, 1, 1)

//enabling hardmode
/datum/chemical_reaction/medicine/penthrite/overly_impure(datum/reagents/holder, datum/equilibrium/equilibrium, step_volume_added)
	holder.chem_temp += 15
