//Reagents produced by metabolising/reacting fermichems suboptimally these specifically are for medicines
//Inverse = Splitting
//Invert = Whole conversion
//Failed = End reaction below purity_min

//START SUBTYPES

//We don't want these to hide - they're helpful!
/datum/reagent/impurity/healing
	name = "Healing Impure Reagent"
	description = "Not all impure reagents are bad! Sometimes you might want to specifically make these!"
	chemical_flags = NONE
	addiction_types = list(/datum/addiction/medicine = 350)
	liver_damage = 0

/datum/reagent/inverse/healing
	name = "Healing Inverse Reagent"
	description = "Not all impure reagents are bad! Sometimes you might want to specifically make these!"
	chemical_flags = NONE
	addiction_types = list(/datum/addiction/medicine = 400)
	tox_damage = 0

// END SUBTYPES

/datum/reagent/inverse/cp13_phytoiver
	name = "Фитоксивер"
	description = "Causes intoxication and fatigue."
	color = "#787C42"
	tox_damage = 2
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_phytoiver/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.adjust_stamina_loss((overdosed ? 4 : 1) * seconds_per_tick * metabolization_ratio, updating_stamina = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_phytoiver/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.adjust_tox_loss(2 * seconds_per_tick * metabolization_ratio, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_anticalomitar
	name = "Антикаломитар"
	description = "Interferes with the removal of toxic reagents and causes intoxication."
	color = "#98592D"
	tox_damage = 1.5
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_anticalomitar/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.adjust_tox_loss(2 * seconds_per_tick * metabolization_ratio, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_phytoitar
	name = "Антифитоитар"
	description = "Interferes with chemical clearance and causes nausea and weakness."
	color = "#72935E"
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_phytoitar/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.adjust_disgust(2 * seconds_per_tick * metabolization_ratio)

/datum/reagent/inverse/cp13_phytoitar/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(SPT_PROB(12, seconds_per_tick))
		affected_mob.vomit(VOMIT_CATEGORY_KNOCKDOWN)
	if(affected_mob.adjust_stamina_loss(3 * seconds_per_tick * metabolization_ratio, updating_stamina = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_hallucidol
	name = "Галлюцидол"
	description = "Causes agitation and hallucinations."
	color = "#9E6769"
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_hallucidol/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	affected_mob.adjust_hallucinations(4 SECONDS * dose)
	affected_mob.adjust_jitter(2 SECONDS * dose)

/datum/reagent/inverse/cp13_hallucidol/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.adjust_confusion(4 SECONDS * seconds_per_tick * metabolization_ratio)
	if(affected_mob.adjust_organ_loss(ORGAN_SLOT_BRAIN, seconds_per_tick * metabolization_ratio))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_cannabidol
	name = "Дисфоридол"
	description = "Worsens mood and psychological stability."
	color = "#897C53"
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_cannabidol/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.mob_mood?.adjust_sanity(-3 * seconds_per_tick * metabolization_ratio)

/datum/reagent/inverse/cp13_cannabidol/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	affected_mob.adjust_confusion(3 SECONDS * dose)
	affected_mob.adjust_jitter(3 SECONDS * dose)

/datum/reagent/inverse/cp13_immunosuppressant
	name = "Дестабилизатор гуманоидности"
	description = "Temporarily lowers humanoidity and chromity tolerance. Excessive doses heat up implanted hardware."
	color = "#8C7979"
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_immunosuppressant/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.get_chromity_overheat_floor())
		affected_mob.adjust_chromity_overheat(2 * seconds_per_tick * metabolization_ratio)

/datum/reagent/inverse/cp13_penthrite
	name = "Пентритин"
	description = "Suppresses circulation and damages the heart."
	color = "#BF876D"
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_penthrite/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.adjust_organ_loss(ORGAN_SLOT_HEART, 0.4 * seconds_per_tick * metabolization_ratio)

/datum/reagent/inverse/cp13_penthrite/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	affected_mob.adjust_organ_loss(ORGAN_SLOT_HEART, dose)
	if(affected_mob.adjust_oxy_loss(2 * dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

////////////////////MEDICINES///////////////////////////

//Catch all failed reaction for medicines - supposed to be non punishing
/datum/reagent/impurity/healing/medicine_failure
	name = "Insolvent Medicinal Precipitate"
	description = "A viscous mess of various medicines. Will heal a damage type at random"
	metabolization_rate = 2.5 * REAGENTS_METABOLISM
	addiction_types = list(/datum/addiction/medicine = 400)
	ph = 11
	affected_biotype = MOB_ORGANIC | MOB_MINERAL | MOB_PLANT // no healing ghosts
	affected_respiration_type = ALL

//Random healing of the 4 main groups
/datum/reagent/impurity/healing/medicine_failure/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/need_mob_update
	var/pick = pick("brute", "burn", "tox", "oxy")
	switch(pick)
		if("brute")
			need_mob_update = affected_mob.adjust_brute_loss(-0.2 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, required_bodytype = affected_bodytype)
		if("burn")
			need_mob_update = affected_mob.adjust_fire_loss(-0.2 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, required_bodytype = affected_bodytype)
		if("tox")
			need_mob_update = affected_mob.adjust_tox_loss(-0.2 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, required_biotype = affected_biotype)
		if("oxy")
			need_mob_update = affected_mob.adjust_oxy_loss(-0.2 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, required_biotype = affected_biotype, required_respiration_type = affected_respiration_type)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

// C2 medications
// Helbital
//Inverse:
/datum/reagent/inverse/helgrasp
	name = "Helgrasp"
	description = "This rare and forbidden concoction is thought to bring you closer to the grasp of the Norse goddess Hel."
	metabolization_rate = 2.5 * REAGENTS_METABOLISM
	tox_damage = 0.25
	ph = 14
	//Compensates for seconds_per_tick lag by spawning multiple hands at the end
	var/lag_remainder = 0
	//Keeps track of the hand timer so we can cleanup on removal
	var/list/timer_ids

//Warns you about the impenting hands
/datum/reagent/inverse/helgrasp/on_mob_add(mob/living/affected_mob, amount)
	. = ..()
	to_chat(affected_mob, span_hierophant("You hear laughter as malevolent hands apparate before you, eager to drag you down to hell...! Look out!"))
	playsound(affected_mob.loc, 'sound/effects/chemistry/ahaha.ogg', 80, TRUE, -1) //Very obvious tell so people can be ready

//Sends hands after you for your hubris
/*
How it works:
Standard seconds_per_tick for a reagent is 2s - and volume consumption is equal to the volume * seconds_per_tick.
In this chem, I want to consume 0.5u for 1 hand created (since 1*REM is 0.5) so on a single tick I create a hand and set up a callback for another one in 1s from now. But since delta time can vary, I want to be able to create more hands for when the delay is longer.

Initally I round seconds_per_tick to the nearest whole number, and take the part that I am rounding down from (i.e. the decimal numbers) and keep track of them. If the decimilised numbers go over 1, then the number is reduced down and an extra hand is created that tick.

Then I attempt to calculate the how many hands to created based off the current seconds_per_tick, since I can't know the delay to the next one it assumes the next will be in 2s.
I take the 2s interval period and divide it by the number of hands I want to make (i.e. the current seconds_per_tick) and I keep track of how many hands I'm creating (since I always create one on a tick, then I start at 1 hand). For each hand I then use this time value multiplied by the number of hands. Since we're spawning one now, and it checks to see if hands is less than, but not less than or equal to, seconds_per_tick, no hands will be created on the next expected tick.
Basically, we fill the time between now and 2s from now with hands based off the current lag.
*/
/datum/reagent/inverse/helgrasp/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	spawn_hands(affected_mob)
	lag_remainder += seconds_per_tick - floor(seconds_per_tick)
	seconds_per_tick = floor(seconds_per_tick)
	if(lag_remainder >= 1)
		seconds_per_tick += 1
		lag_remainder -= 1
	var/hands = 1
	var/time = 2 / seconds_per_tick
	while(hands < seconds_per_tick) //we already made a hand now so start from 1
		LAZYADD(timer_ids, addtimer(CALLBACK(src, PROC_REF(spawn_hands), affected_mob), (time*hands) SECONDS, TIMER_STOPPABLE)) //keep track of all the timers we set up
		hands += time

/datum/reagent/inverse/helgrasp/proc/spawn_hands(mob/living/carbon/affected_mob)
	if(!affected_mob && iscarbon(holder.my_atom))//Catch timer
		affected_mob = holder.my_atom
	fire_curse_hand(affected_mob)

//At the end, we clear up any loose hanging timers just in case and spawn any remaining lag_remaining hands all at once.
/datum/reagent/inverse/helgrasp/on_mob_delete(mob/living/affected_mob)
	. = ..()
	var/hands = 0
	while(lag_remainder > hands)
		spawn_hands(affected_mob)
		hands++
	for(var/id in timer_ids) // So that we can be certain that all timers are deleted at the end.
		deltimer(id)
	timer_ids?.Cut()

/datum/reagent/inverse/helgrasp/heretic
	name = "Grasp of the Mansus"
	description = "The Hand of the Mansus is at your neck."
	metabolization_rate = 2.5 * REAGENTS_METABOLISM
	tox_damage = 0

//libital
//Inverse:
//Simply reduces your alcohol tolerance, kinda simular to prohol
/datum/reagent/inverse/libitoil
	name = "Libitoil"
	description = "Damages the lungs and interferes with breathing."
	chemical_flags = NONE
	ph = 13.5
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/libitoil/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = metabolization_ratio * seconds_per_tick
	affected_mob.adjust_organ_loss(ORGAN_SLOT_LUNGS, (overdosed ? 1.2 : 0.5) * dose)
	if(affected_mob.adjust_oxy_loss((overdosed ? 2 : 0.5) * dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH


//probital
/datum/reagent/impurity/probital_failed//Basically crashed out failed metafactor
	name = "Metabolic Inhibition Factor"
	description = "This enzyme catalyzes crashes the conversion of nutritious food into healing peptides."
	metabolization_rate = 0.0625  * REAGENTS_METABOLISM //slow metabolism rate so the patient can self heal with food even after the troph has metabolized away for amazing reagent efficency.
	color = "#b3ff00"
	overdose_threshold = 10
	ph = 1
	// this one is rather misleading due to it changing metabolism rate in overdose
	addiction_types = list(/datum/addiction/medicine = 15)
	liver_damage = 0

/datum/reagent/impurity/probital_failed/overdose_start(mob/living/carbon/M, metabolization_ratio)
	. = ..()
	metabolization_rate = 4  * REAGENTS_METABOLISM

/datum/reagent/peptides_failed
	name = "Prion Peptides"
	taste_description = "spearmint frosting"
	description = "These inhibitory peptides drains nutrition and causes brain damage in the patient!"
	ph = 2.1

/datum/reagent/peptides_failed/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.adjust_organ_loss(ORGAN_SLOT_BRAIN, 0.125 * metabolization_ratio * seconds_per_tick, 170))
		. = UPDATE_MOB_HEALTH
	affected_mob.adjust_nutrition(-2.5 * metabolization_ratio * seconds_per_tick)

//Lenturi
//inverse
/datum/reagent/inverse/lentslurri //Okay maybe I should outsource names for these
	name = "Lentslurri"//This is a really bad name please replace
	description = "A highly addictive muscle relaxant that is made when Lenturi reactions go wrong, this will cause the patient to move slowly."
	addiction_types = list(/datum/addiction/medicine = 150)
	tox_damage = 0

/datum/reagent/inverse/lentslurri/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.add_movespeed_modifier(/datum/movespeed_modifier/reagent/lenturi)

/datum/reagent/inverse/lentslurri/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.remove_movespeed_modifier(/datum/movespeed_modifier/reagent/lenturi)

//Aiuri
//inverse
/datum/reagent/inverse/aiuri
	name = "Aivime"
	description = "Irritates the eyes and causes acid burns."
	ph = 3.1
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/aiuri/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = metabolization_ratio * seconds_per_tick
	affected_mob.adjust_organ_loss(ORGAN_SLOT_EYES, (overdosed ? 0.45 : 0.15) * dose)
	affected_mob.adjust_eye_blur((overdosed ? 3 SECONDS : 1 SECONDS) * dose)
	if(affected_mob.adjust_fire_loss((overdosed ? 2 : 0.75) * dose, updating_health = FALSE, burn_type = BODYPART_DAMAGE_ACID))
		return UPDATE_MOB_HEALTH

//Hercuri
//inverse
/datum/reagent/inverse/hercuri
	name = "Herignis"
	description = "Raises body temperature and causes thermal burns. An overdose worsens both effects."
	ph = 0.8
	tox_damage = 0
	color = "#ff1818"
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE
	reagent_weight = 0.6
	taste_description = "heat! Ouch!"
	addiction_types = list(/datum/addiction/medicine = 480)

/datum/reagent/inverse/hercuri/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.adjust_fire_loss(0.75 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, burn_type = BODYPART_DAMAGE_HEAT))
		. = UPDATE_MOB_HEALTH
	var/heating = 0.5 * rand(5, 25) * creation_purity * metabolization_ratio * seconds_per_tick
	var/datum/reagents/mob_reagents = affected_mob.reagents
	if(mob_reagents)
		mob_reagents.expose_temperature(mob_reagents.chem_temp + heating, 1)
	affected_mob.adjust_bodytemperature(heating * TEMPERATURE_DAMAGE_COEFFICIENT)
	if(!ishuman(affected_mob))
		return
	var/mob/living/carbon/human/human = affected_mob
	human.adjust_coretemperature(heating * TEMPERATURE_DAMAGE_COEFFICIENT)

/datum/reagent/inverse/hercuri/expose_mob(mob/living/carbon/exposed_mob, methods=VAPOR, reac_volume)
	. = ..()
	if(!(methods & VAPOR))
		return

	exposed_mob.adjust_bodytemperature(reac_volume * TEMPERATURE_DAMAGE_COEFFICIENT)
	exposed_mob.adjust_fire_stacks(reac_volume / 2)

/datum/reagent/inverse/hercuri/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.adjust_fire_loss(2 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, burn_type = BODYPART_DAMAGE_HEAT))
		. = UPDATE_MOB_HEALTH
	var/heating = 5 * creation_purity * metabolization_ratio * seconds_per_tick * TEMPERATURE_DAMAGE_COEFFICIENT
	affected_mob.adjust_bodytemperature(heating) //hot hot
	if(ishuman(affected_mob))
		var/mob/living/carbon/human/human = affected_mob
		human.adjust_coretemperature(heating)

/datum/reagent/inverse/healing/tirimol
	name = "Super Melatonin"
	description = "Causes severe drowsiness. An overdose can put the patient to sleep."
	ph = 12.5
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/healing/tirimol/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.adjust_drowsiness(6 SECONDS * metabolization_ratio * seconds_per_tick)

/datum/reagent/inverse/healing/tirimol/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.Sleeping(4 SECONDS)
	if(affected_mob.adjust_stamina_loss(3 * metabolization_ratio * seconds_per_tick, updating_stamina = FALSE))
		return UPDATE_MOB_HEALTH

//convermol
//inverse
/datum/reagent/inverse/healing/convermol
	name = "Coveroli"
	description = "Causes toxin buildup and oxygen deprivation."
	ph = 3.82
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/healing/convermol/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = (overdosed ? 2 : 1) * metabolization_ratio * seconds_per_tick
	var/need_mob_update = affected_mob.adjust_tox_loss(dose, updating_health = FALSE)
	need_mob_update += affected_mob.adjust_oxy_loss(dose, updating_health = FALSE)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

//seiver
//Inverse
//Allows the scanner to detect organ health to the nearest 1% (similar use to irl) and upgrates the scan to advanced
/datum/reagent/inverse/technetium
	name = "Technetium 99"
	description = "A radioactive tracer agent that can improve a scanner's ability to detect internal organ damage. Will poison the patient when present very slowly, purging or using a low dose is recommended after use."
	metabolization_rate = 0.75 * REAGENTS_METABOLISM
	chemical_flags = NONE //Do show this on scanner
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE
	var/time_until_next_poison = 0
	var/poison_interval = (9 SECONDS)

/datum/reagent/inverse/technetium/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	time_until_next_poison -= seconds_per_tick * (1 SECONDS)
	if (time_until_next_poison <= 0)
		time_until_next_poison = poison_interval
		if(!HAS_TRAIT(affected_mob, TRAIT_IRRADIATED) && CAN_IRRADIATE(affected_mob))
			affected_mob.AddComponent(/datum/component/irradiated)
		if(affected_mob.adjust_tox_loss(1.34 * creation_purity * metabolization_ratio * seconds_per_tick, updating_health = FALSE, required_biotype = affected_biotype))
			return UPDATE_MOB_HEALTH

/datum/reagent/inverse/technetium/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	time_until_next_poison -= seconds_per_tick * (1 SECONDS)
	if(affected_mob.adjust_tox_loss(1.5 * metabolization_ratio * seconds_per_tick, updating_health = FALSE, required_biotype = affected_biotype))
		return UPDATE_MOB_HEALTH

//Kind of a healing effect, Presumably you're using syrinver to purge so this helps that
/datum/reagent/inverse/healing/syriniver
	name = "Syrinifergus"
	description = "Damages the liver and increases toxicity."
	ph = 5.8
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/healing/syriniver/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = (overdosed ? 2.5 : 1) * metabolization_ratio * seconds_per_tick
	affected_mob.adjust_organ_loss(ORGAN_SLOT_LIVER, 0.7 * dose)
	if(affected_mob.adjust_tox_loss(1.5 * dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

//Multiver
//Inverse
//Reaction product when between 0.2 and 0.35 purity.
/datum/reagent/inverse/healing/monover
	name = "Monover"
	description = "Damages the lungs and slows chemical clearance."
	ph = 0.5
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/healing/monover/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = metabolization_ratio * seconds_per_tick
	affected_mob.adjust_organ_loss(ORGAN_SLOT_LUNGS, (overdosed ? 1 : 0.5) * dose)
	if(overdosed && affected_mob.adjust_oxy_loss(1.5 * dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

///Can bring a corpse back to life temporarily (if heart is intact)
///Makes wounds bleed more, if it brought someone back, they take additional brute and heart damage
///They can't die during this, but if they're past crit then take increasing stamina damage
///If they're past fullcrit, their movement is slowed by half
///If they OD, their heart explodes (if they were brought back from the dead)
/datum/reagent/inverse/penthrite
	name = "Nooartrium"
	description = "A reagent that is known to stimulate the heart in a dead patient, temporarily bringing back recently dead patients at great cost to their heart."
	ph = 14
	metabolization_rate = 0.125 * REAGENTS_METABOLISM
	// this one is also slightly misleading due to changing metabolism rate
	addiction_types = list(/datum/addiction/medicine = 12.5)
	overdose_threshold = 20
	self_consuming = TRUE //No pesky liver shenanigans
	chemical_flags = REAGENT_DEAD_PROCESS
	affected_organ_flags = NONE
	///If we brought someone back from the dead
	var/back_from_the_dead = FALSE
	/// List of trait buffs to give to the affected mob, and remove as needed.
	var/static/list/trait_buffs = list(
		TRAIT_NOCRITDAMAGE,
		TRAIT_NOCRITOVERLAY,
		TRAIT_NODEATH,
		TRAIT_NOHARDCRIT,
		TRAIT_NOSOFTCRIT,
		TRAIT_STABLEHEART,
		TRAIT_NO_OXYLOSS_PASSOUT,
	)

/datum/reagent/inverse/penthrite/on_mob_dead(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if (HAS_TRAIT(affected_mob, TRAIT_SUICIDED))
		return
	var/obj/item/organ/heart/heart = affected_mob.get_organ_slot(ORGAN_SLOT_HEART)
	if(!heart || heart.organ_flags & ORGAN_FAILING)
		return
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	affected_mob.add_traits(trait_buffs, type)
	affected_mob.set_stat(CONSCIOUS) //This doesn't touch knocked out
	affected_mob.updatehealth()
	affected_mob.update_sight()
	REMOVE_TRAIT(affected_mob, TRAIT_KNOCKEDOUT, STAT_TRAIT)
	REMOVE_TRAIT(affected_mob, TRAIT_KNOCKEDOUT, CRIT_HEALTH_TRAIT) //Because these are normally updated using set_health() - but we don't want to adjust health, and the addition of NOHARDCRIT blocks it being added after, but doesn't remove it if it was added before
	REMOVE_TRAIT(affected_mob, TRAIT_KNOCKEDOUT, OXYLOSS_TRAIT) //As above, removes unconsciousness if it was added before the reagent was administered
	affected_mob.set_resting(FALSE) //Please get up, no one wants a deaththrows juggernaught that lies on the floor all the time
	affected_mob.SetAllImmobility(0)
	affected_mob.grab_ghost(force = FALSE) //Shoves them back into their freshly reanimated corpse.
	back_from_the_dead = TRUE
	affected_mob.emote("gasp")
	affected_mob.playsound_local(affected_mob, 'sound/effects/health/fastbeat.ogg', 65)

/datum/reagent/inverse/penthrite/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(!back_from_the_dead)
		return
	//Following is for those brought back from the dead only
	var/creation_impurity = 1 - creation_purity
	REMOVE_TRAIT(affected_mob, TRAIT_KNOCKEDOUT, CRIT_HEALTH_TRAIT)
	REMOVE_TRAIT(affected_mob, TRAIT_KNOCKEDOUT, OXYLOSS_TRAIT)
	for(var/datum/wound/iter_wound as anything in affected_mob.all_wounds)
		iter_wound.adjust_blood_flow(4 * creation_impurity * metabolization_ratio * seconds_per_tick)
	var/need_mob_update
	need_mob_update = affected_mob.adjust_brute_loss(20 * creation_impurity * metabolization_ratio * seconds_per_tick, required_bodytype = affected_bodytype)
	need_mob_update += affected_mob.adjust_organ_loss(ORGAN_SLOT_HEART, 4 * ((1 + creation_impurity) * metabolization_ratio * seconds_per_tick), required_organ_flag = affected_organ_flags)
	if(affected_mob.health < HEALTH_THRESHOLD_CRIT)
		affected_mob.add_movespeed_modifier(/datum/movespeed_modifier/reagent/nooartrium)
	if(affected_mob.health < HEALTH_THRESHOLD_FULLCRIT)
		affected_mob.add_actionspeed_modifier(/datum/actionspeed_modifier/nooartrium)
	var/obj/item/organ/heart/heart = affected_mob.get_organ_slot(ORGAN_SLOT_HEART)
	if(!heart || heart.organ_flags & ORGAN_FAILING)
		remove_buffs(affected_mob)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/penthrite/on_mob_delete(mob/living/carbon/affected_mob)
	. = ..()
	remove_buffs(affected_mob)
	var/obj/item/organ/heart/heart = affected_mob.get_organ_slot(ORGAN_SLOT_HEART)
	if(affected_mob.health < -500 || heart.organ_flags & ORGAN_FAILING)//Honestly commendable if you get -500
		explosion(affected_mob, light_impact_range = 1, explosion_cause = src)
		qdel(heart)
		affected_mob.visible_message(span_boldwarning("[affected_mob]'s heart explodes!"))

/datum/reagent/inverse/penthrite/overdose_start(mob/living/carbon/affected_mob, metabolization_ratio)
	. = ..()
	if(!back_from_the_dead)
		return ..()
	var/obj/item/organ/heart/heart = affected_mob.get_organ_slot(ORGAN_SLOT_HEART)
	if(!heart) //No heart? No life!
		REMOVE_TRAIT(affected_mob, TRAIT_NODEATH, type)
		affected_mob.stat = DEAD
		return ..()
	explosion(affected_mob, light_impact_range = 1, explosion_cause = src)
	qdel(heart)
	affected_mob.visible_message(span_boldwarning("[affected_mob]'s heart explodes!"))
	return..()

/datum/reagent/inverse/penthrite/proc/remove_buffs(mob/living/carbon/affected_mob)
	affected_mob.remove_traits(trait_buffs, type)
	affected_mob.remove_movespeed_modifier(/datum/movespeed_modifier/reagent/nooartrium)
	affected_mob.remove_actionspeed_modifier(/datum/actionspeed_modifier/nooartrium)
	affected_mob.update_sight()

/*				Non c2 medicines 				*/

/datum/reagent/impurity/mannitol
	name = "Mannitoil"
	description = "Gives the patient a temporary speech impediment."
	color = "#CDCDFF"
	addiction_types = list(/datum/addiction/medicine = 240)
	ph = 12.4
	liver_damage = 0
	///The speech we're forcing on the affected mob
	var/speech_option

/datum/reagent/impurity/mannitol/on_mob_add(mob/living/affected_mob, amount)
	. = ..()
	if(!iscarbon(affected_mob))
		return
	var/mob/living/carbon/affected_carbon = affected_mob
	if(!affected_carbon.dna)
		return
	var/list/speech_options = list(
		/datum/mutation/swedish,
		/datum/mutation/unintelligible,
		/datum/mutation/stoner,
		/datum/mutation/medieval,
		/datum/mutation/wacky,
		/datum/mutation/piglatin,
		/datum/mutation/nervousness,
		/datum/mutation/mute,
		)
	speech_options = shuffle(speech_options)
	for(var/option in speech_options)
		if(affected_carbon.dna.get_mutation(option, MUTATION_SOURCE_MANNITOIL))
			continue
		affected_carbon.dna.add_mutation(option, MUTATION_SOURCE_MANNITOIL)
		speech_option = option
		return

/datum/reagent/impurity/mannitol/on_mob_delete(mob/living/affected_mob)
	. = ..()
	if(!iscarbon(affected_mob))
		return
	var/mob/living/carbon/carbon = affected_mob
	carbon.dna?.remove_mutation(speech_option, MUTATION_SOURCE_MANNITOIL)

/datum/reagent/inverse/neurine
	name = "Neruwhine"
	description = "Induces a temporary brain trauma in the patient by redirecting neuron activity."
	color = "#DCDCAA"
	ph = 13.4
	addiction_types = list(/datum/addiction/medicine = 10)
	metabolization_rate = 0.0625 * REAGENTS_METABOLISM
	tox_damage = 0
	//The temporary trauma passed to the affected mob
	var/datum/brain_trauma/temp_trauma

/datum/reagent/inverse/neurine/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(temp_trauma)
		return
	if(!(SPT_PROB(creation_purity * 10, seconds_per_tick)))
		return
	var/static/list/traumalist
	if (!traumalist)
		traumalist = subtypesof(/datum/brain_trauma)

		// Don't add these to the list because they're abstract category types
		var/list/abstracttraumas = list(
			/datum/brain_trauma/magic,
			/datum/brain_trauma/mild,
			/datum/brain_trauma/severe,
			/datum/brain_trauma/special,
		)

		// Don't give out these traumas or any of their descendants
		var/list/forbiddentraumas = list(
			/datum/brain_trauma/severe/split_personality, // Uses a ghost, I don't want to use a ghost for a temp thing
			/datum/brain_trauma/special/imaginary_friend, // Same as above
			/datum/brain_trauma/special/obsessed, // Obsessed sets the affected_mob as an antag - I presume this will lead to problems, so we'll remove it
			/datum/brain_trauma/hypnosis, // Hypnosis, same reason as obsessed, plus a bug makes it remain even after the neruwhine purges and then turn into "nothing" on the med reading upon a second application
			/datum/brain_trauma/severe/hypnotic_stupor, // These apply the above blacklisted trauma
			/datum/brain_trauma/severe/hypnotic_trigger,
			/datum/brain_trauma/special/honorbound, // Designed to be chaplain exclusive
			/datum/brain_trauma/voided, // Voidwalker exclusive and more of a magical status effect than a trauma
		)

		// Do give out these traumas but not any of their subtypes, usually because the trauma replaces itself with a subtype
		var/list/forbiddensubtypes = list(
			/datum/brain_trauma/mild/phobia,
			/datum/brain_trauma/severe/paralysis,
			/datum/brain_trauma/special/psychotic_brawling,
		)

		traumalist -= abstracttraumas
		for (var/type in forbiddentraumas)
			traumalist -= typesof(type)
		for (var/type in forbiddensubtypes)
			traumalist -= subtypesof(type)

	traumalist = shuffle(traumalist)
	var/obj/item/organ/brain/brain = affected_mob.get_organ_slot(ORGAN_SLOT_BRAIN)
	for(var/trauma in traumalist)
		temp_trauma = brain.brain_gain_trauma(trauma, TRAUMA_RESILIENCE_MAGIC)
		if(temp_trauma)
			return

/datum/reagent/inverse/neurine/on_mob_delete(mob/living/carbon/affected_mob)
	. = ..()
	if(!temp_trauma)
		return
	if(istype(temp_trauma, /datum/brain_trauma/special/imaginary_friend))//Good friends stay by you, no matter what
		return
	qdel(temp_trauma)
	temp_trauma = null

/datum/reagent/inverse/corazargh
	name = "Corazargh" //It's what you yell! Though, if you've a better name feel free. Also an homage to an older chem
	description = "Interferes with the body's natural pacemaker, forcing the patient to manually beat their heart."
	color = "#5F5F5F"
	self_consuming = TRUE
	ph = 13.5
	addiction_types = list(/datum/addiction/medicine = 1200)
	metabolization_rate = 2.5 * REAGENTS_METABOLISM
	chemical_flags = REAGENT_DEAD_PROCESS
	tox_damage = 0

///Give the victim the manual heart beating component.
/datum/reagent/inverse/corazargh/on_mob_metabolize(mob/living/affected_mob)
	. = ..()
	if(!iscarbon(affected_mob))
		return
	var/mob/living/carbon/carbon_mob = affected_mob
	var/obj/item/organ/heart/affected_heart = carbon_mob.get_organ_slot(ORGAN_SLOT_HEART)
	if(isnull(affected_heart))
		return
	carbon_mob.AddComponent(/datum/component/manual_heart)
	return ..()

///We're done - remove the curse
/datum/reagent/inverse/corazargh/on_mob_end_metabolize(mob/living/affected_mob)
	qdel(affected_mob.GetComponent(/datum/component/manual_heart))
	..()

/datum/reagent/inverse/antihol
	name = "Prohol"
	description = "Promotes alcoholic substances within the patients body, making their effects more potent."
	taste_description = "alcohol" //mostly for sneaky slips
	chemical_flags = REAGENT_INVISIBLE
	metabolization_rate = 0.125 * REAGENTS_METABOLISM
	addiction_types = list(/datum/addiction/medicine = 30)
	color = "#4C8000"
	tox_damage = 0

/datum/reagent/inverse/antihol/on_mob_life(mob/living/carbon/C, seconds_per_tick, metabolization_ratio)
	. = ..()
	for(var/datum/reagent/consumable/ethanol/alcohol in C.reagents.reagent_list)
		alcohol.boozepwr += 8 * metabolization_ratio * seconds_per_tick

/datum/reagent/inverse/oculine
	name = "Oculater"
	description = "Temporarily blinds the patient."
	color = "#DDDDDD"
	addiction_types = list(/datum/addiction/medicine = 400)
	taste_description = "funky toxin"
	ph = 13
	tox_damage = 0
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	///Did we get a headache?
	var/headache = FALSE

/datum/reagent/inverse/oculine/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(headache)
		return ..()
	if(SPT_PROB(100 * creation_purity, seconds_per_tick))
		affected_mob.become_blind(IMPURE_OCULINE)
		to_chat(affected_mob, span_danger("You suddenly develop a pounding headache as your vision fluxuates."))
		headache = TRUE

/datum/reagent/inverse/oculine/on_mob_end_metabolize(mob/living/affected_mob)
	. = ..()
	affected_mob.cure_blind(IMPURE_OCULINE)
	if(headache)
		to_chat(affected_mob, span_notice("Your headache clears up!"))

/datum/reagent/impurity/inacusiate
	name = "Tinacusiate"
	description = "Makes the patient's hearing temporarily funky."
	addiction_types = list(/datum/addiction/medicine = 20)
	color = "#DDDDFF"
	taste_description = "the heat evaporating from your mouth."
	ph = 1
	liver_damage = 0.1
	metabolization_rate = 0.1 * REAGENTS_METABOLISM
	///The random span we start hearing in
	var/random_span

/datum/reagent/impurity/inacusiate/on_mob_metabolize(mob/living/affected_mob, seconds_per_tick)
	. = ..()
	random_span = pick("clown", "small", "big", "hypnophrase", "alien", "cult", "alert", "danger", "emote", "yell", "brass", "sans", "papyrus", "robot", "his_grace", "phobia")
	RegisterSignal(affected_mob, COMSIG_MOVABLE_HEAR, PROC_REF(owner_hear))
	to_chat(affected_mob, span_warning("Your hearing seems to be a bit off[!HAS_TRAIT(affected_mob, TRAIT_DEAF) ? "!" : " - wait, that's normal."]"))

/datum/reagent/impurity/inacusiate/on_mob_end_metabolize(mob/living/affected_mob)
	. = ..()
	UnregisterSignal(affected_mob, COMSIG_MOVABLE_HEAR)
	to_chat(affected_mob, span_notice("You start hearing things normally again[!HAS_TRAIT(affected_mob, TRAIT_DEAF) ? "" : " - no, wait, no you don't"]."))

/datum/reagent/impurity/inacusiate/proc/owner_hear(mob/living/owner, list/hearing_args)
	SIGNAL_HANDLER

	// don't skip messages that the owner says or can't understand (since they still make sounds)
	if(HAS_TRAIT(owner, TRAIT_DEAF))
		return
	// not technically hearing
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	if(!isnull(speaker) && HAS_TRAIT(speaker, TRAIT_SIGN_LANG))
		return

	var/list/spans = hearing_args[HEARING_SPANS]
	var/list/copied_spans = spans.Copy()
	copied_spans |= random_span
	hearing_args[HEARING_SPANS] = copied_spans

/datum/reagent/inverse/sal_acid
	name = "Benzoic Acid"
	description = "Robust fertilizer that provides a decent range of benefits for plant life."
	taste_description = "flowers"
	color = "#e6c843"
	ph = 3.4
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/sal_acid/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = (overdosed ? 2 : 0.6) * metabolization_ratio * seconds_per_tick
	if(affected_mob.adjust_brute_loss(dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/sal_acid/on_hydroponics_apply(obj/machinery/hydroponics/mytray, mob/user)
	mytray.adjust_plant_health(round(volume * 0.5))
	mytray.myseed?.adjust_production(-round(volume * 0.2))
	mytray.myseed?.adjust_potency(round(volume * 0.25))
	mytray.myseed?.adjust_yield(round(volume * 0.2))

/datum/reagent/inverse/oxandrolone
	name = "Oxymetholone"
	description = "Damages burned tissue."
	color = "#520c23"
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE
	ph = 12.2
	tox_damage = 0

/datum/reagent/inverse/oxandrolone/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = (overdosed ? 2.5 : 1) * metabolization_ratio * seconds_per_tick
	if(affected_mob.adjust_fire_loss(dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/salbutamol
	name = "Bamethan"
	description = "Depresses breathing and causes oxygen deprivation."
	color = "#ecd4d6"
	ph = 4.5
	metabolization_rate = 0.2 * REAGENTS_METABOLISM
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/salbutamol/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = (overdosed ? 2 : 1) * metabolization_ratio * seconds_per_tick
	affected_mob.losebreath = min(affected_mob.losebreath + dose, 10)
	if(affected_mob.adjust_oxy_loss(dose, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/pen_acid
	name = "Pendetide"
	description = "Purges basic toxin healing medications and increases the severity of radiation poisoning."
	color = "#09ff00"
	ph = 3.7
	taste_description = "venom"
	metabolization_rate = 0.0625 * REAGENTS_METABOLISM
	tox_damage = 0

/datum/reagent/inverse/pen_acid/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	holder.remove_reagent(/datum/reagent/medicine/c2/seiver, 40 * metabolization_ratio * seconds_per_tick)
	holder.remove_reagent(/datum/reagent/medicine/potass_iodide, 40 * metabolization_ratio * seconds_per_tick)
	holder.remove_reagent(/datum/reagent/medicine/c2/multiver, 40 * metabolization_ratio * seconds_per_tick)

	. = ..()
	if(HAS_TRAIT(affected_mob, TRAIT_IRRADIATED))
		affected_mob.set_jitter_if_lower(10 SECONDS)
		affected_mob.adjust_disgust(2.4 * metabolization_ratio * seconds_per_tick)
		if(SPT_PROB(2.5, seconds_per_tick))
			to_chat(affected_mob, span_warning("A horrible ache spreads in your insides!"))
			affected_mob.adjust_confusion_up_to(10 SECONDS, 15 SECONDS)

/datum/reagent/inverse/atropine
	name = "Hyoscyamine"
	description = "Slowly regenerates all damaged organs, but cannot restore non-functional organs."
	color = "#273333"
	ph = 13.6
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	tox_damage = 0
	overdose_threshold = 40

/datum/reagent/inverse/atropine/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/need_mob_update
	need_mob_update = affected_mob.adjust_organ_loss(ORGAN_SLOT_STOMACH, -1 * metabolization_ratio * seconds_per_tick)
	need_mob_update += affected_mob.adjust_organ_loss(ORGAN_SLOT_HEART, -1 * metabolization_ratio * seconds_per_tick)
	if(affected_mob.get_tox_loss() <= 25)
		need_mob_update = affected_mob.adjust_tox_loss(-0.5, updating_health = FALSE, required_biotype = affected_biotype)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/atropine/overdose_process(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/static/list/possible_organs = list(
		ORGAN_SLOT_HEART,
		ORGAN_SLOT_LIVER,
		ORGAN_SLOT_LUNGS,
		ORGAN_SLOT_STOMACH,
		ORGAN_SLOT_EYES,
		ORGAN_SLOT_EARS,
		ORGAN_SLOT_BRAIN,
		ORGAN_SLOT_APPENDIX,
		ORGAN_SLOT_TONGUE,
	)
	affected_mob.adjust_organ_loss(pick(possible_organs) ,2 * seconds_per_tick)
	affected_mob.reagents.remove_reagent(type, 1 * metabolization_ratio * seconds_per_tick)

/datum/reagent/inverse/ammoniated_mercury
	name = "Ammoniated Sludge"
	description = "A ghastly looking mess of mercury by-product. Causes bursts of manic hysteria."
	color = "#353535"
	ph = 10.2
	tox_damage = 0

/datum/reagent/inverse/ammoniated_mercury/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(SPT_PROB(7.5, seconds_per_tick))
		affected_mob.emote("scream")
		affected_mob.say(pick("AAAAAAAHHHHH!!","OOOOH NOOOOOO!!","GGGUUUUHHHHH!!","AIIIIIEEEEEE!!","HAHAHAHAHAAAAAA!!","OORRRGGGHHH!!","AAAAAAAJJJJJJJJJ!!"), forced = type)

/datum/reagent/inverse/rezadone
	name = "Inreziniver"
	description = "Makes the user horribly afraid of all things related to fish."
	color = "#c92eb4"
	ph = 13.9
	metabolization_rate = 0.125 * REAGENTS_METABOLISM
	tox_damage = 0

/datum/reagent/inverse/rezadone/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.gain_trauma(/datum/brain_trauma/mild/phobia/fish, TRAUMA_RESILIENCE_ABSOLUTE)

/datum/reagent/inverse/rezadone/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.cure_trauma_type(/datum/brain_trauma/mild/phobia/fish, resilience = TRAUMA_RESILIENCE_ABSOLUTE)

/datum/reagent/inverse/spaceacillin
	name = "Sepsisillin"
	description = "Weakens the immune system, acclerating the effects of bacteria, viruses, and parasites while negating the effects of immunity boosters." //it's like spacacillin but evil muahaha
	color = "#002f06" //Gross green-black. Seemed fitting.
	ph = 8.1
	metabolization_rate = 0.25 * REAGENTS_METABOLISM
	tox_damage = 0
	metabolized_traits = list(TRAIT_IMMUNODEFICIENCY)

/datum/reagent/inverse/krokodil
	name = "Permonid"
	description = "Highly potent sedative that provides the best benefits for pain management and surgery. Extremely addictive."
	color = "#15b5dd55"
	metabolization_rate = 0.25 * REAGENTS_METABOLISM
	overdose_threshold = 20
	ph = 2.5
	addiction_types = list(/datum/addiction/opioids = 10)
	metabolized_traits = list(TRAIT_ANALGESIA)
	tox_damage = 0

/datum/reagent/inverse/krokodil/expose_mob(mob/living/exposed_mob, methods=TOUCH, reac_volume)
	. = ..()
	if(!(methods & (TOUCH|VAPOR|PATCH)))
		return

	exposed_mob.add_surgery_speed_mod(type, 0.7, min(reac_volume * 1 MINUTES, 5 MINUTES))

/datum/reagent/inverse/krokodil/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.add_mood_event("smacked out", /datum/mood_event/narcotic_heavy)

/datum/reagent/inverse/krokodil/overdose_process(mob/living/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	affected_mob.set_jitter_if_lower(10 SECONDS)
	affected_mob.set_dizzy_if_lower(5 SECONDS)
	if(SPT_PROB(10, seconds_per_tick))
		affected_mob.emote("drool")
	if(SPT_PROB(5, seconds_per_tick))
		to_chat(affected_mob, span_warning("You briefly lose control of your legs!"))
		affected_mob.Knockdown(5 SECONDS)
	if(SPT_PROB(5, seconds_per_tick))
		to_chat(affected_mob, span_warning("The muscles in your arms give out!"))
		affected_mob.drop_all_held_items()

/datum/reagent/inverse/bath_salts
	name = "Monkey Dust"
	description = "Oop aak chee aak eek chee. Eek aak oop chee oop aak aak!!"
	color = "#7e3900"
	ph = 14
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	tox_damage = 0
	/// The martial art we teach (to monkies)
	var/datum/martial_art/jungle_arts/jungle_arts

/datum/reagent/inverse/bath_salts/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	if(is_simian(affected_mob))
		affected_mob.gain_trauma(/datum/brain_trauma/special/primal_instincts, TRAUMA_RESILIENCE_ABSOLUTE)
		affected_mob.add_traits(list(TRAIT_STUNIMMUNE, TRAIT_SLEEPIMMUNE, TRAIT_ANALGESIA, TRAIT_STIMULATED), type)
		if(jungle_arts)
			return
		jungle_arts = new(src)
		jungle_arts.locked_to_use = TRUE
		jungle_arts.teach(affected_mob)

/datum/reagent/inverse/bath_salts/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	QDEL_NULL(jungle_arts)
	affected_mob.remove_traits(list(TRAIT_STUNIMMUNE, TRAIT_SLEEPIMMUNE, TRAIT_ANALGESIA, TRAIT_STIMULATED), type)
	affected_mob.Sleeping(30 SECONDS)
	if(is_simian(affected_mob))
		affected_mob.cure_trauma_type(/datum/brain_trauma/special/primal_instincts, resilience = TRAUMA_RESILIENCE_ABSOLUTE)


/datum/reagent/inverse/bath_salts/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(holder.has_reagent(/datum/reagent/drug/bath_salts))
		holder.remove_reagent(type, volume)
		return

	if(is_simian(affected_mob))
		var/need_mob_update
		need_mob_update = affected_mob.adjust_organ_loss(ORGAN_SLOT_BRAIN, 5 * metabolization_ratio * seconds_per_tick, required_organ_flag = affected_organ_flags)

		if(holder.has_reagent(/datum/reagent/consumable/monkey_energy))
			need_mob_update += affected_mob.adjust_organ_loss(ORGAN_SLOT_BRAIN, 5 * metabolization_ratio * seconds_per_tick, required_organ_flag = affected_organ_flags)

		if(need_mob_update)
			. = UPDATE_MOB_HEALTH
		return

	if(SPT_PROB(10, seconds_per_tick))
		affected_mob.emote(pick("screech","scratch","jump","look"))

	QDEL_NULL(jungle_arts)
	affected_mob.remove_traits(list(TRAIT_STUNIMMUNE, TRAIT_SLEEPIMMUNE, TRAIT_ANALGESIA, TRAIT_STIMULATED), type)

/datum/reagent/inverse/aranesp
	name = "Epoetin Alfa"
	description = "Synthetic medication that induces blood regeneration and wound clotting in patients. \
		Causes adverse side effects, including arterial damage and migraines when excessively used over time."
	color = "#dee4ff"
	metabolization_rate = 0.625 * REAGENTS_METABOLISM
	overdose_threshold = 20
	ph = 6.1
	tox_damage = 0

/datum/reagent/inverse/aranesp/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(overdosed)
		return

	affected_mob.coagulant_effect(0.08 * metabolization_ratio * seconds_per_tick)
	affected_mob.adjust_blood_volume(1.6 * metabolization_ratio * seconds_per_tick, maximum = BLOOD_VOLUME_NORMAL)
	affected_mob.adjust_organ_loss(ORGAN_SLOT_HEART, 0.16 * metabolization_ratio * seconds_per_tick)

	switch(current_cycle)
		if(10)
			to_chat(affected_mob, span_warning("You feel a migraine coming on..."))
			affected_mob.adjust_eye_blur(0.16 SECONDS * metabolization_ratio * seconds_per_tick)

		if(15 to 30)
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("Your head aches as your vision blurs."))
				affected_mob.adjust_eye_blur(4 SECONDS * metabolization_ratio)
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("Your face contorts as a sudden pain forms in your head."))
				affected_mob.Stun(1 SECONDS)

		if(31 to 45)
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("Intense pressure forms in your head, you can barely see!"))
				affected_mob.adjust_eye_blur(8 SECONDS * metabolization_ratio)
				affected_mob.adjust_confusion_up_to(5 SECONDS, 20 SECONDS)
				affected_mob.adjust_hallucinations(10 SECONDS)
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("You lose focus and stare ahead."))
				affected_mob.Stun(3 SECONDS)
				affected_mob.emote(pick("stare","drool","moan","look"))
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("Your inhaling becomes more stressed, it's getting harder to breathe!"))
				holder.add_reagent(/datum/reagent/toxin/histamine, 3.2 * metabolization_ratio)

		if(46 to INFINITY)
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("It feels like your head is going to implode!"))
				affected_mob.adjust_eye_blur(8 SECONDS * metabolization_ratio)
				affected_mob.adjust_confusion_up_to(10 SECONDS, 20 SECONDS)
				affected_mob.adjust_hallucinations(30 SECONDS)
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("You can't bring yourself to focus at all!"))
				affected_mob.Stun(5 SECONDS)
				affected_mob.emote(pick("stare","drool","tremble","shake"))
			if(SPT_PROB(5, seconds_per_tick))
				to_chat(affected_mob, span_warning("Your breathing becomes weak and raspy, you can barely stay conscious!"))
				holder.add_reagent(/datum/reagent/toxin/histamine, 4.8 * metabolization_ratio)
				affected_mob.losebreath += 3

/datum/reagent/inverse/aranesp/overdose_process(mob/living/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/need_mob_update
	if(SPT_PROB(10, seconds_per_tick))
		to_chat(affected_mob, span_warning("It feels like your head is going to implode!"))
		affected_mob.adjust_eye_blur(8 SECONDS * metabolization_ratio)
		affected_mob.adjust_confusion_up_to(10 SECONDS, 20 SECONDS)
		affected_mob.adjust_hallucinations(30 SECONDS)
	if(SPT_PROB(10, seconds_per_tick))
		to_chat(affected_mob, span_warning("You can't bring yourself to focus at all!"))
		affected_mob.Stun(50)
		affected_mob.emote(pick("stare","drool","tremble","shake"))
	if(SPT_PROB(10, seconds_per_tick))
		to_chat(affected_mob, span_warning("Your breathing becomes weak and raspy, you can barely stay conscious!"))
		holder.add_reagent(/datum/reagent/toxin/histamine, 4.8 * metabolization_ratio)
		affected_mob.losebreath += 3
		need_mob_update = TRUE

	if(need_mob_update)
		return UPDATE_MOB_HEALTH

/datum/reagent/inverse/happiness
	name = "Sadness"
	description = "Causes severe depressive behavior in users, and actively purges other antidepressants."
	color = "#0004ff"
	ph = 12
	metabolization_rate = 0.25 * REAGENTS_METABOLISM
	tox_damage = 0
	penetrates_skin = TOUCH|VAPOR

/datum/reagent/inverse/happiness/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.add_mood_event("sadness_inverse", /datum/mood_event/sadness_inverse)
	switch(volume)
		if(1 to INFINITY) // prevents microdosing from repeating this line
			affected_mob.say("What?? No... NO...", forced = type)

/datum/reagent/inverse/happiness/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.clear_mood_event("sadness_inverse")

/datum/reagent/inverse/happiness/expose_mob(mob/living/exposed_mob, methods=TOUCH, reac_volume)
	. = ..()
	if(methods & (TOUCH|VAPOR))
		exposed_mob.emote("cry")
		return

/datum/reagent/inverse/happiness/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(affected_mob.mob_mood?.has_mood_of_category("friendly_hug") && !HAS_TRAIT(affected_mob, TRAIT_BADTOUCH))
		holder.remove_reagent(type, volume)
		return

	holder.remove_reagent(/datum/reagent/drug/happiness, 10 * metabolization_ratio * seconds_per_tick)
	holder.remove_reagent(/datum/reagent/medicine/psicodine, 10 * metabolization_ratio * seconds_per_tick)

	affected_mob.mob_mood.adjust_sanity(-13 * metabolization_ratio * seconds_per_tick, minimum = SANITY_INSANE)
	if(affected_mob.mob_mood != null && affected_mob.mob_mood.sanity < (SANITY_CRAZY))
		affected_mob.adjust_drowsiness_up_to(5 SECONDS, 30 SECONDS)
		if(SPT_PROB(25, seconds_per_tick))
			affected_mob.emote(pick("cry","frown","pout","whimper","sigh"))
		if(SPT_PROB(3, seconds_per_tick))
			affected_mob.say(pick("Why are we still here? Just to suffer?","To live is to suffer!","Life is suffering. It is the nature of existence!","Each day we wake up is another day closer to death.","Sometimes I can hear my bones straining under the weight of all the lives I'm not living.","There are no beautiful surfaces without a terrible depth."), forced = type)

/datum/reagent/inverse/baldium
	name = "Maldium"
	description = "Potent psychotropic that causes intense anger within users."
	color = "#ff0000"
	ph = 1
	tox_damage = 0
	var/delayed_burn_damage = 0

/datum/reagent/inverse/baldium/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.add_shared_particles(/particles/smoke/steam/mald)
	affected_mob.manual_emote("inhales sharply.")
	to_chat(affected_mob, span_warning("You can't help but find everything more irritating."))

/datum/reagent/inverse/baldium/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.remove_atom_colour(TEMPORARY_COLOUR_PRIORITY, "#fe0000")
	affected_mob.remove_shared_particles(/particles/smoke/steam/mald)
	affected_mob.manual_emote("exhales sharply.")
	to_chat(affected_mob, span_warning("You feel an intense burning sensation as your anger subsides!"))

/datum/reagent/inverse/baldium/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	delayed_burn_damage += (seconds_per_tick * 1)
	if(holder.has_reagent(/datum/reagent/consumable/salt))
		holder.remove_reagent(/datum/reagent/inverse/baldium, 1.5 * metabolization_ratio * seconds_per_tick)
		holder.remove_reagent(/datum/reagent/consumable/salt, 0.5 * metabolization_ratio * seconds_per_tick)

	switch(current_cycle)
		if(5)
			affected_mob.add_atom_colour("#fe0000", TEMPORARY_COLOUR_PRIORITY)
			if(!HAS_TRAIT(affected_mob, TRAIT_PACIFISM))
				var/turf/angery_blast = get_turf(affected_mob)
				goonchem_vortex(angery_blast, 1, 4)
				to_chat(affected_mob, span_warning("You can't control yourself as you yell out ANGRILY!!"))
				affected_mob.emote("scream")
				affected_mob.say(pick("RAGE!! UNLEASH THE RAGE!!","I'M SO ANGRY!!","WHY I OUGHTA...","AAARRRGGHH!!"), forced = type)
			else
				to_chat(affected_mob, span_warning("You calmly yet firmly state your discontent."))
				affected_mob.say(pick("Aaahhhh...","Rage, woo yeah...","I'm slightly upset...",), forced = type)

		if(6 to INFINITY)
			if(SPT_PROB(10, seconds_per_tick))
				affected_mob.manual_emote(pick("breathes rapidly!","huffs, and puffs...","stares MENACINGLY!","sighs AGGRESSIVELY!","sheds a tear ANGRILY!"))

/datum/reagent/inverse/baldium/on_mob_delete(mob/living/affected_mob)
	. = ..()
	affected_mob.log_message("has taken [delayed_burn_damage] burn damage from maldium's aftereffects", LOG_ATTACK)
	affected_mob.adjust_fire_loss(delayed_burn_damage, updating_health = TRUE, required_bodytype = affected_bodytype)

/datum/reagent/inverse/colorful_reagent
	name = "Dulling Reagent"
	description = "Extremely drab coloring pigment that is favored by corporations who wish to maximize suffering."
	color = COLOR_GRAY
	ph = 10
	metabolization_rate = REAGENTS_METABOLISM
	tox_damage = 0
	/// Whenever this reagent can color mob limbs and organs upon exposure
	var/can_color_mobs = TRUE
	/// Whenever this reagent can color mob equipment when they're exposed to it externally
	var/can_color_clothing = TRUE
	/// Whenever this reagent can color mob organs when taken internally, false by default as this would cause chaotic flickering of victim's eyes
	var/can_color_organs = FALSE
	/// Stores the original color after reagent wears off
	var/datum/callback/color_callback
	/// Used when applying colors on valid things
	var/list/random_color_list = list("#1a1a1a","#2e2e2e","#424242","#565656","#6a6a6a","#7e7e7e","#929292","#a6a6a6","#bababa","#cecece")

/datum/reagent/inverse/colorful_reagent/New()
	color_callback = CALLBACK(src, PROC_REF(UpdateColor))
	SSticker.OnRoundstart(color_callback)
	return ..()

/datum/reagent/inverse/colorful_reagent/Destroy()
	LAZYREMOVE(SSticker.round_end_events, color_callback)
	color_callback = null
	return ..()

/datum/reagent/inverse/colorful_reagent/overdose_start(mob/living/affected_mob)
	. = ..()
	metabolization_rate = 0.1 * REAGENTS_METABOLISM

/datum/reagent/inverse/colorful_reagent/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.gain_trauma(/datum/brain_trauma/mild/color_blindness, TRAUMA_RESILIENCE_ABSOLUTE)

/datum/reagent/inverse/colorful_reagent/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.cure_trauma_type(/datum/brain_trauma/mild/color_blindness, resilience = TRAUMA_RESILIENCE_ABSOLUTE)

/datum/reagent/inverse/colorful_reagent/proc/UpdateColor()
	color_callback = null
	color = pick(random_color_list)

/datum/reagent/inverse/colorful_reagent/expose_mob(mob/living/exposed_mob, methods, reac_volume, show_message, touch_protection)
	. = ..()
	var/picked_color = pick(random_color_list)
	var/color_filter = color_transition_filter(picked_color, SATURATION_OVERRIDE)
	if (can_color_clothing && (methods & (TOUCH|VAPOR|INHALE)))
		var/include_flags = INCLUDE_HELD|INCLUDE_ACCESSORIES|INCLUDE_PROSTHETICS|INCLUDE_ABSTRACT
		if (methods & (VAPOR|INHALE) || touch_protection >= 1)
			include_flags |= INCLUDE_POCKETS
		for (var/obj/item/to_color in exposed_mob.get_equipped_items(include_flags))
			to_color.add_atom_colour(color_filter, WASHABLE_COLOUR_PRIORITY)

	if (ishuman(exposed_mob))
		var/mob/living/carbon/human/exposed_human = exposed_mob
		exposed_human.set_facial_haircolor(picked_color, update = FALSE)
		exposed_human.set_haircolor(picked_color)

	if (!can_color_mobs)
		return

	if (!iscarbon(exposed_mob))
		exposed_mob.add_atom_colour(color_filter, WASHABLE_COLOUR_PRIORITY)
		return

	var/mob/living/carbon/exposed_carbon = exposed_mob

	for (var/obj/item/organ/organ as anything in exposed_carbon.organs)
		organ.add_atom_colour(color_filter, WASHABLE_COLOUR_PRIORITY)

	for (var/obj/item/bodypart/part as anything in exposed_carbon.get_bodyparts())
		part.add_atom_colour(color_filter, WASHABLE_COLOUR_PRIORITY)

/datum/reagent/inverse/colorful_reagent/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()

	if (!iscarbon(affected_mob))
		if (can_color_mobs)
			affected_mob.add_atom_colour(color_transition_filter(pick(random_color_list), SATURATION_OVERRIDE), WASHABLE_COLOUR_PRIORITY)
		return

	if(!can_color_organs)
		return

	var/mob/living/carbon/carbon_mob = affected_mob
	var/color_priority = WASHABLE_COLOUR_PRIORITY
	if (current_cycle >= 30)
		color_priority = FIXED_COLOUR_PRIORITY

	for (var/obj/item/organ/organ as anything in carbon_mob.organs)
		organ.add_atom_colour(color_transition_filter(pick(random_color_list), SATURATION_OVERRIDE), color_priority)

/datum/reagent/inverse/colorful_reagent/expose_atom(atom/exposed_atom, reac_volume)
	. = ..()
	if(!isliving(exposed_atom))
		exposed_atom.add_atom_colour(color_transition_filter(pick(random_color_list), SATURATION_OVERRIDE), WASHABLE_COLOUR_PRIORITY)

/datum/reagent/inverse/gravitum
	name = "Newtonium"
	description = "Experimental reagent that induces heavy gravokinetic effects on users."
	color = "#4b0082"
	ph = 2.3
	metabolization_rate = 2.5 * REAGENTS_METABOLISM
	overdose_threshold = 30
	tox_damage = 0

/datum/reagent/inverse/gravitum/on_mob_metabolize(mob/living/affected_mob)
	. = ..()
	affected_mob.AddElement(/datum/element/forced_gravity, gravity = 5, ignore_turf_gravity = TRUE, can_override = FALSE)

/datum/reagent/inverse/gravitum/on_mob_end_metabolize(mob/living/affected_mob)
	. = ..()
	affected_mob.RemoveElement(/datum/element/forced_gravity, gravity = 5, ignore_turf_gravity = TRUE, can_override = FALSE)

/datum/reagent/inverse/gravitum/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()

	switch(current_cycle)
		if(10)
			for(var/obj/item/bodypart/leg/leg in affected_mob.get_bodyparts())
				affected_mob.cause_wound_of_type_and_severity(WOUND_BLUNT, leg, WOUND_SEVERITY_MODERATE)
			to_chat(affected_mob, span_warning("Your legs start to cave in to your overwhelming gravity!"))

		if(20)
			for(var/obj/item/bodypart/leg/leg in affected_mob.get_bodyparts())
				affected_mob.cause_wound_of_type_and_severity(WOUND_BLUNT, leg, WOUND_SEVERITY_SEVERE)
			to_chat(affected_mob, span_warning("Your bones fragment horribly as the gravity pounds on you!"))

		if(30)
			for(var/obj/item/bodypart/leg/leg in affected_mob.get_bodyparts())
				affected_mob.cause_wound_of_type_and_severity(WOUND_BLUNT, leg, WOUND_SEVERITY_CRITICAL)
			to_chat(affected_mob, span_warning("The gravity of this situation makes your bones snap like popsicle sticks!"))

/datum/reagent/inverse/gravitum/overdose_start(mob/living/carbon/affected_mob, metabolization_ratio)
	. = ..()
	affected_mob.AddElement(/datum/element/squish, 120 SECONDS)
	for(var/obj/item/bodypart/leg/leg in affected_mob.get_bodyparts())
		affected_mob.cause_wound_of_type_and_severity(WOUND_SLASH, leg, WOUND_SEVERITY_SEVERE)

// Specialized drug inversions use the same purity and overdose rules.
/datum/reagent/inverse/cp13_medicine
	abstract_type = /datum/reagent/inverse/cp13_medicine
	name = "Specialized Medicine Inverse"
	chemical_flags = NONE
	tox_damage = 0
	overdose_threshold = 10
	fixed_overdose_threshold = TRUE

/datum/reagent/inverse/cp13_medicine/proc/medical_damage(mob/living/carbon/patient, amount, damage_type, burn_type = BODYPART_DAMAGE_HEAT)
	switch(damage_type)
		if(BRUTE)
			return patient.adjust_brute_loss(amount, updating_health = FALSE) ? UPDATE_MOB_HEALTH : 0
		if(BURN)
			return patient.adjust_fire_loss(amount, updating_health = FALSE, burn_type = burn_type) ? UPDATE_MOB_HEALTH : 0
		if(OXY)
			return patient.adjust_oxy_loss(amount, updating_health = FALSE) ? UPDATE_MOB_HEALTH : 0
		if(TOX)
			return patient.adjust_tox_loss(amount, updating_health = FALSE) ? UPDATE_MOB_HEALTH : 0
	return 0

/datum/reagent/inverse/cp13_medicine/proc/change_temperature(mob/living/carbon/patient, amount)
	patient.adjust_bodytemperature(amount)
	if(ishuman(patient))
		var/mob/living/carbon/human/human_patient = patient
		human_patient.adjust_coretemperature(amount)

/datum/reagent/inverse/cp13_medicine/proc/amplify_pain(mob/living/carbon/patient, amount)
	for(var/obj/item/bodypart/part as anything in patient.get_bodyparts(include_stumps = TRUE))
		if(part.pain > 0)
			part.add_bodypart_pain(amount)

/datum/reagent/inverse/cp13_medicine/granitox
	name = "Гранитокс"
	description = "Amplifies pain from existing wounds."

/datum/reagent/inverse/cp13_medicine/granitox/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	for(var/datum/wound/injury as anything in patient.all_wounds)
		injury.limb?.add_bodypart_pain(0.6 * dose)
	if(overdosed)
		. |= medical_damage(patient, 0.6 * dose, BRUTE)
		. |= medical_damage(patient, 0.4 * dose, BURN)

/datum/reagent/inverse/cp13_medicine/disflesh
	name = "Дисфлеш"
	description = "Damages tissue on contact and aggravates open wounds."

/datum/reagent/inverse/cp13_medicine/degenerative_jelly
	name = "Дегенеративное желе"
	description = "Blocks recovery in the two most damaged health categories."
	var/list/tracked_damage

/datum/reagent/inverse/cp13_medicine/cryogelidia
	name = "Криогелидия"
	description = "Cools the body and aggravates cold injury."

/datum/reagent/inverse/cp13_medicine/cryogelidia/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	change_temperature(patient, -2 * dose)
	if(patient.bodytemperature >= BODYTEMP_COLD_DAMAGE_LIMIT)
		return
	. |= medical_damage(patient, dose, BURN, BODYPART_DAMAGE_COLD)
	if(overdosed)
		patient.apply_status_effect(/datum/status_effect/cp13_chemical_slow)

/datum/reagent/inverse/cp13_medicine/thermolysadone
	name = "Термолизадон"
	description = "Aggravates heat injury when the body is overheated."

/datum/reagent/inverse/cp13_medicine/thermolysadone/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(patient.bodytemperature <= BODYTEMP_HEAT_DAMAGE_LIMIT)
		return
	var/dose = seconds_per_tick * metabolization_ratio
	. |= medical_damage(patient, 1.5 * dose, BURN, BODYPART_DAMAGE_HEAT)
	if(overdosed)
		change_temperature(patient, 3 * dose)

/datum/reagent/inverse/cp13_medicine/bronchostazine
	name = "Бронхостазин"
	description = "Restricts breathing and triggers bronchospasm in large inhaled doses."
	var/inhaled = FALSE

/datum/reagent/inverse/cp13_medicine/bronchostazine/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(!overdosed || !inhaled)
		return
	patient.losebreath = max(patient.losebreath, 2)

/datum/reagent/inverse/cp13_medicine/neuroheater
	name = "Нейроперегреватель"
	description = "Raises implant heat and aggravates overheating."

/datum/reagent/inverse/cp13_medicine/neuroheater/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(!patient.has_neural_implant() && patient.get_chromity_overheat_floor() <= 0)
		return
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_chromity_overheat((overdosed ? 3 : 1.5) * dose)
	if(overdosed && SPT_PROB(15, seconds_per_tick))
		patient.apply_chromity_overheat_damage(dose)

/datum/reagent/inverse/cp13_medicine/tramalgin
	name = "Трамалгин"
	description = "Aggravates existing pain."

/datum/reagent/inverse/cp13_medicine/tramalgin/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	amplify_pain(patient, dose)
	if(overdosed && patient.get_total_pain() >= 25)
		patient.adjust_jitter_up_to(3 SECONDS, 15 SECONDS)
		if(SPT_PROB(12, seconds_per_tick))
			patient.Immobilize(2 SECONDS)

/datum/reagent/inverse/cp13_medicine/sansofentox
	name = "Сансофентокс"
	description = "Causes drowsiness and respiratory depression."

/datum/reagent/inverse/cp13_medicine/sansofentox/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_drowsiness(3 SECONDS * dose)
	patient.losebreath = min(patient.losebreath + dose, 10)
	if(overdosed)
		. |= medical_damage(patient, 2 * dose, OXY)
		if(SPT_PROB(15, seconds_per_tick))
			patient.Unconscious(3 SECONDS)

/datum/reagent/inverse/cp13_medicine/inaprodelin
	name = "Инапроделин"
	description = "Depresses breathing and worsens fatigue in excess."

/datum/reagent/inverse/cp13_medicine/inaprodelin/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.losebreath = min(patient.losebreath + 0.5 * dose, 10)
	if(overdosed)
		. |= medical_damage(patient, dose, OXY)
		if(patient.adjust_stamina_loss(2 * dose, updating_stamina = FALSE))
			. = UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_medicine/dismutadone
	name = "Дисмутадон"
	description = "Adds a temporary genetic defect, plus another during overdose."

/datum/reagent/inverse/cp13_medicine/antiradium
	name = "Антирадий"
	description = "Aggravates the symptoms of irradiation."

/datum/reagent/inverse/cp13_medicine/antiradium/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(!HAS_TRAIT(patient, TRAIT_IRRADIATED))
		return
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_dizzy_up_to(3 SECONDS * dose, 25 SECONDS)
	if(overdosed)
		patient.adjust_disgust(4 * dose)
		. |= medical_damage(patient, 1.5 * dose, TOX)

/datum/reagent/inverse/cp13_medicine/hemodysbalance
	name = "Гемодисбаланс"
	description = "Reduces the effective circulating blood volume."

/datum/reagent/inverse/cp13_medicine/hemodysbalance/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(overdosed && patient.get_blood_volume() < BLOOD_VOLUME_SAFE && CAN_HAVE_BLOOD(patient))
		. |= medical_damage(patient, seconds_per_tick * metabolization_ratio, OXY)

/datum/reagent/inverse/cp13_medicine/histamider
	name = "Гистамидер"
	description = "Raises histamine and worsens allergic respiratory symptoms."

/datum/reagent/inverse/cp13_medicine/histamider/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	var/allergy_active = holder.has_reagent(/datum/reagent/toxin/histamine)
	holder.add_reagent(/datum/reagent/toxin/histamine, 0.3 * dose, no_react = TRUE)
	if(overdosed && allergy_active)
		patient.losebreath = min(patient.losebreath + dose, 10)

/datum/reagent/inverse/cp13_medicine/adrenolysin
	name = "Адренолизин"
	description = "Worsens critical circulation and drains stamina."

/datum/reagent/inverse/cp13_medicine/adrenolysin/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	if(patient.adjust_stamina_loss(1.5 * dose, updating_stamina = FALSE))
		. = UPDATE_MOB_HEALTH
	if(overdosed && patient.oxygenation < 70)
		patient.adjust_organ_loss(ORGAN_SLOT_HEART, 0.8 * dose)

/datum/reagent/inverse/cp13_medicine/glucostazine
	name = "Глюкостазин"
	description = "Inhibits the removal of sugar from the blood."

/datum/reagent/inverse/cp13_medicine/glucostazine/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(!overdosed || holder.get_reagent_amount(/datum/reagent/consumable/sugar) < 10)
		return
	var/dose = seconds_per_tick * metabolization_ratio
	if(patient.adjust_stamina_loss(2 * dose, updating_stamina = FALSE))
		. = UPDATE_MOB_HEALTH
	. |= medical_damage(patient, dose, TOX)

/datum/reagent/inverse/cp13_medicine/inert_reagent
	name = "Инертный реагент"
	description = "Damages dead tissue and interferes with resuscitation."
	chemical_flags = REAGENT_DEAD_PROCESS

/datum/reagent/inverse/cp13_medicine/dissynaptizine
	name = "Диссинаптизин"
	description = "Causes tremors and impairs coordination."

/datum/reagent/inverse/cp13_medicine/dissynaptizine/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_confusion_up_to(3 SECONDS * dose, 20 SECONDS)
	patient.adjust_jitter_up_to(2 SECONDS * dose, 20 SECONDS)
	if(overdosed && SPT_PROB(15, seconds_per_tick))
		patient.dropItemToGround(patient.get_active_held_item())

/datum/reagent/inverse/cp13_medicine/irritant_salve
	name = "Раздражающая мазь"
	description = "Irritates treated tissue and burns it on heavy exposure."

/datum/reagent/inverse/cp13_medicine/somnifin
	name = "Сомнифин"
	description = "Causes drowsiness and coordination problems."

/datum/reagent/inverse/cp13_medicine/somnifin/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_drowsiness(3 SECONDS * dose)
	patient.adjust_confusion_up_to(2 SECONDS * dose, 20 SECONDS)
	var/datum/status_effect/drowsiness/drowsy = patient.has_status_effect(/datum/status_effect/drowsiness)
	if(overdosed && drowsy && drowsy.duration - world.time >= 8 SECONDS)
		patient.Sleeping(4 SECONDS)

/datum/reagent/inverse/cp13_medicine/morphalgin
	name = "Морфалгин"
	description = "Aggravates pain and makes movement difficult."

/datum/reagent/inverse/cp13_medicine/morphalgin/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	amplify_pain(patient, seconds_per_tick * metabolization_ratio)
	if(patient.get_total_pain() >= 25)
		patient.apply_status_effect(/datum/status_effect/cp13_chemical_slow)
		if(overdosed && SPT_PROB(12, seconds_per_tick))
			patient.Immobilize(2 SECONDS)

/datum/reagent/inverse/cp13_medicine/thermodestabilizer
	name = "Термодестабилизин"
	description = "Pushes body temperature away from its normal value."

/datum/reagent/inverse/cp13_medicine/thermodestabilizer/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/offset = patient.bodytemperature - patient.get_body_temp_normal()
	if(!offset)
		return
	var/dose = seconds_per_tick * metabolization_ratio
	var/amount = clamp(offset * 0.08, -4, 4) * dose
	change_temperature(patient, overdosed ? 2 * amount : amount)

/datum/reagent/inverse/cp13_medicine/higatox
	name = "Гигатокс"
	description = "Temporarily reduces liver efficiency."

/datum/reagent/inverse/cp13_medicine/higatox/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(overdosed)
		patient.adjust_organ_loss(ORGAN_SLOT_LIVER, seconds_per_tick * metabolization_ratio)

/datum/reagent/inverse/cp13_medicine/dyspsicodol
	name = "Диспсикидол"
	description = "Causes anxiety, tremor and disorientation."

/datum/reagent/inverse/cp13_medicine/dyspsicodol/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_confusion_up_to(3 SECONDS * dose, 20 SECONDS)
	patient.adjust_jitter_up_to((overdosed ? 4 SECONDS : 1 SECONDS) * dose, 25 SECONDS)
	patient.mob_mood?.adjust_sanity(-dose)
	if(overdosed)
		patient.adjust_hallucinations(3 SECONDS * dose)

/datum/reagent/inverse/cp13_medicine/discharged_jelly
	name = "Разряженное желе"
	description = "Drains slime reserves and causes fatigue."

/datum/reagent/inverse/cp13_medicine/discharged_jelly/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	if(isjellyperson(patient))
		if(is_species(patient, /datum/species/jelly/luminescent))
			var/datum/species/jelly/luminescent/species = patient.dna?.species
			if(species)
				species.extract_cooldown += 2 SECONDS * dose
		if(overdosed)
			patient.apply_status_effect(/datum/status_effect/cp13_chemical_slow)
		else if(patient.adjust_stamina_loss(dose, updating_stamina = FALSE))
			. = UPDATE_MOB_HEALTH
	else if(patient.adjust_stamina_loss((overdosed ? 4 : 1.5) * dose, updating_stamina = FALSE))
		. = UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_medicine/antisagrin
	name = "Антисагрин"
	description = "Increases bleeding from open wounds without reopening healed wounds."

/datum/reagent/inverse/cp13_medicine/antisagrin/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	for(var/datum/wound/injury as anything in patient.all_wounds)
		if(injury.blood_flow > 0)
			injury.adjust_blood_flow((overdosed ? 0.35 : 0.15) * dose)

/datum/reagent/inverse/cp13_medicine/emetron
	name = "Эметрон"
	description = "Aggravates nausea and vomiting."

/datum/reagent/inverse/cp13_medicine/emetron/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_disgust((overdosed ? 9 : 5) * dose)
	if(patient.disgust >= DISGUST_LEVEL_DISGUSTED && SPT_PROB(overdosed ? 25 : 12, seconds_per_tick))
		patient.vomit(VOMIT_CATEGORY_KNOCKDOWN)
	if(overdosed && patient.adjust_stamina_loss(2 * dose, updating_stamina = FALSE))
		. = UPDATE_MOB_HEALTH

/datum/reagent/inverse/cp13_medicine/opiostazine
	name = "Опиостазин"
	description = "Potentiates opioid-induced drowsiness and respiratory depression."

/datum/reagent/inverse/cp13_medicine/opiostazine/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/has_opioid = FALSE
	for(var/datum/reagent/reagent as anything in holder.reagent_list)
		if(reagent.addiction_types?[/datum/addiction/opioids] || istype(reagent, /datum/reagent/medicine/sansufentanyl) || istype(reagent, /datum/reagent/medicine/tramadol))
			has_opioid = TRUE
			break
	if(!has_opioid)
		return
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_drowsiness(3 SECONDS * dose)
	patient.losebreath = min(patient.losebreath + dose, 10)
	if(overdosed)
		. |= medical_damage(patient, 1.5 * dose, OXY)

/datum/reagent/inverse/cp13_medicine/silibio_tox
	name = "Силибиотокс"
	description = "Damages the liver and aggravates toxicity in liver failure."

/datum/reagent/inverse/cp13_medicine/silibio_tox/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_organ_loss(ORGAN_SLOT_LIVER, 0.8 * dose)
	if(overdosed && patient.get_organ_efficiency(ORGAN_SLOT_LIVER) < 0.75)
		. |= medical_damage(patient, 1.75 * dose, TOX)

/datum/reagent/inverse/cp13_medicine/polypyrox
	name = "Полипирокс"
	description = "Damages the lungs and worsens breathing."

/datum/reagent/inverse/cp13_medicine/polypyrox/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/dose = seconds_per_tick * metabolization_ratio
	patient.adjust_organ_loss(ORGAN_SLOT_LUNGS, 0.8 * dose)
	if(overdosed && patient.get_organ_efficiency(ORGAN_SLOT_LUNGS) < 0.75)
		patient.losebreath = min(patient.losebreath + dose, 10)
		. |= medical_damage(patient, 1.75 * dose, OXY)

/datum/reagent/inverse/cp13_medicine/septozine
	name = "Септозин"
	description = "Irritates treated tissue and aggravates wound infection."
	chemical_flags = REAGENT_AFFECTS_WOUNDS

/datum/status_effect/cp13_chemical_slow
	id = "cp13_chemical_slow"
	alert_type = null
	duration = 3 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	remove_on_fullheal = TRUE

/datum/status_effect/cp13_chemical_slow/on_apply()
	owner.add_movespeed_modifier(/datum/movespeed_modifier/reagent/cp13_chemical_slow)
	return TRUE

/datum/status_effect/cp13_chemical_slow/on_remove()
	owner.remove_movespeed_modifier(/datum/movespeed_modifier/reagent/cp13_chemical_slow)

/datum/movespeed_modifier/reagent/cp13_chemical_slow
	multiplicative_slowdown = 1

/datum/reagent/inverse/cp13_medicine/bronchostazine/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	. = ..()
	if(!(methods & INHALE) || !iscarbon(patient) || holder != patient.reagents)
		return
	inhaled = TRUE
	if(volume >= overdose_threshold)
		var/mob/living/carbon/breather = patient
		breather.losebreath = max(breather.losebreath, 3)
		var/datum/quirk/item_quirk/asthma/asthma = patient.get_quirk(/datum/quirk/item_quirk/asthma)
		if(asthma)
			asthma.adjust_inflammation(15)

/datum/reagent/inverse/cp13_medicine/hemodysbalance/on_mob_metabolize(mob/living/patient)
	. = ..()
	patient.set_blood_volume_modifier(type, 0.85)

/datum/reagent/inverse/cp13_medicine/hemodysbalance/on_mob_end_metabolize(mob/living/patient)
	patient.remove_blood_volume_modifier(type)
	return ..()

/datum/reagent/inverse/cp13_medicine/dismutadone/on_mob_metabolize(mob/living/patient)
	. = ..()
	apply_temporary_defect(patient, "[REF(src)]-defect")

/datum/reagent/inverse/cp13_medicine/dismutadone/overdose_start(mob/living/patient, metabolization_ratio)
	. = ..()
	apply_temporary_defect(patient, "[REF(src)]-overdose")

/datum/reagent/inverse/cp13_medicine/dismutadone/proc/apply_temporary_defect(mob/living/patient, source)
	if(!ishuman(patient))
		return
	var/mob/living/carbon/human/subject = patient
	var/datum/dna/genome = subject.dna
	if(!genome || !subject.can_mutate())
		return
	var/list/candidates = list(/datum/mutation/cough, /datum/mutation/clumsy, /datum/mutation/mute, /datum/mutation/epilepsy)
	for(var/mutation_type in candidates.Copy())
		if(genome.get_mutation(mutation_type))
			candidates -= mutation_type
	if(!length(candidates))
		return
	var/mutation_type = pick(candidates)
	var/list/sources = list(source)
	genome.add_mutation(mutation_type, sources)
	var/datum/mutation/added_mutation = genome.get_mutation(mutation_type)
	if(added_mutation && (source in added_mutation.sources))
		addtimer(CALLBACK(genome, TYPE_PROC_REF(/datum/dna, remove_mutation), mutation_type, sources), 90 SECONDS)

/datum/reagent/inverse/cp13_medicine/discharged_jelly/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	. = ..()
	var/mob/living/basic/slime/slime = patient
	if(!istype(slime) || !((methods & (TOUCH | VAPOR | PATCH | INJECT | INGEST)) && touch_protection < 1))
		return
	var/contact = reac_volume * (1 - touch_protection)
	slime.powerlevel = max(SLIME_MIN_POWER, slime.powerlevel - ceil(0.5 * contact))
	if(contact >= initial(overdose_threshold))
		slime.apply_status_effect(/datum/status_effect/cp13_chemical_slow)

/// Dispatches an inverse for medicines with immediate effects from direct contact.
/datum/reagent/proc/expose_cp13_medicine_inverse(mob/living/patient, methods, amount, show_message, touch_protection = 0)
	if(!inverse_chem || purity >= inverse_chem_val)
		return FALSE
	var/datum/reagent/inverse/cp13_medicine/reaction = GLOB.chemical_reagents_list[inverse_chem]
	if(!istype(reaction))
		return FALSE
	reaction.expose_mob(patient, methods, amount, show_message, touch_protection)
	return TRUE

/datum/reagent/inverse/cp13_medicine/proc/treated_limb(mob/living/carbon/patient)
	if(isliving(usr))
		var/mob/living/operator = usr
		var/obj/item/bodypart/selected = patient.get_bodypart(check_zone(operator.zone_selected))
		if(selected)
			return selected
	for(var/datum/wound/injury as anything in patient.all_wounds)
		if(injury.limb)
			return injury.limb
	return patient.get_bodypart(BODY_ZONE_CHEST)

/datum/reagent/inverse/cp13_medicine/disflesh/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	. = ..()
	if(!iscarbon(patient) || !(methods & (TOUCH | VAPOR | PATCH)) || touch_protection >= 1)
		return
	var/mob/living/carbon/subject = patient
	var/obj/item/bodypart/limb = treated_limb(subject)
	if(!limb)
		return
	var/contact = reac_volume * (1 - touch_protection)
	limb.receive_damage(brute = 0.65 * contact, burn = 0.35 * contact)
	if(contact >= initial(overdose_threshold) || volume >= overdose_threshold)
		for(var/datum/wound/injury as anything in limb.wounds)
			if(injury.blood_flow > 0)
				injury.adjust_blood_flow(0.4)

/datum/reagent/inverse/cp13_medicine/irritant_salve/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	. = ..()
	if(!iscarbon(patient) || !(methods & (TOUCH | VAPOR | PATCH)) || touch_protection >= 1)
		return
	var/mob/living/carbon/subject = patient
	var/obj/item/bodypart/limb = treated_limb(subject)
	if(!limb)
		return
	var/contact = reac_volume * (1 - touch_protection)
	limb.add_bodypart_pain(2 * contact)
	if(contact >= initial(overdose_threshold) || volume >= overdose_threshold)
		limb.receive_damage(burn = 0.7 * contact)
	else
		limb.receive_damage(burn = 0.15 * contact, wound_bonus = CANT_WOUND)

/datum/reagent/inverse/cp13_medicine/septozine/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	if(holder)
		. = ..()
	else if(methods & VAPOR)
		var/absorbed = reac_volume * clamp(1 - touch_protection, 0, 1)
		if(absorbed >= 0.5)
			patient.reagents?.add_reagent(type, absorbed)
	if(!iscarbon(patient) || !(methods & (TOUCH | VAPOR | PATCH)) || touch_protection >= 1)
		return
	var/mob/living/carbon/subject = patient
	var/obj/item/bodypart/limb = treated_limb(subject)
	if(!limb)
		return
	var/contact = reac_volume * (1 - touch_protection)
	limb.add_bodypart_pain(contact)
	if(length(limb.wounds))
		limb.infection = min(100, limb.infection + 1.5 * contact)
		limb.report_infection_stage()
	if(contact >= initial(overdose_threshold) || volume >= overdose_threshold)
		limb.receive_damage(burn = 1.5 * contact)

/datum/reagent/inverse/cp13_medicine/septozine/on_burn_wound_processing(datum/wound/burn/flesh/injury)
	injury.sanitization = max(0, injury.sanitization - 0.75)
	injury.infection += overdosed ? 1.4 : 0.7

/datum/reagent/inverse/cp13_medicine/inert_reagent/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	. = ..()
	if(patient.stat != DEAD || !(patient.mob_biotypes & MOB_ORGANIC))
		return
	var/contact = reac_volume * (1 - touch_protection)
	patient.adjust_brute_loss(0.75 * contact)
	if(contact >= initial(overdose_threshold))
		patient.adjust_fire_loss(0.6 * contact)
	if(iscarbon(patient) && holder != patient.reagents)
		patient.reagents?.add_reagent(type, contact, no_react = TRUE)

/datum/reagent/inverse/cp13_medicine/inert_reagent/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(patient.stat != DEAD)
		return
	if(overdosed)
		. |= medical_damage(patient, seconds_per_tick * metabolization_ratio, BURN)

/datum/reagent/inverse/cp13_medicine/degenerative_jelly/expose_mob(mob/living/patient, methods, reac_volume, show_message, touch_protection)
	. = ..()
	if(!ishuman(patient) || reac_volume < 0.5)
		return
	var/mob/living/carbon/human/subject = patient
	subject.set_facial_haircolor("#CC23FF", update = FALSE)
	subject.set_haircolor("#CC23FF", update = TRUE)

/datum/reagent/inverse/cp13_medicine/degenerative_jelly/on_mob_life(mob/living/carbon/patient, seconds_per_tick, metabolization_ratio)
	. = ..()
	var/list/damage = list(BRUTE = patient.get_brute_loss(), BURN = patient.get_fire_loss(), TOX = patient.get_tox_loss(), OXY = patient.get_oxy_loss())
	var/list/selected = list()
	for(var/channel in tracked_damage)
		var/recovered = tracked_damage[channel] - damage[channel]
		if(recovered > 0)
			. |= medical_damage(patient, recovered, channel)
			damage[channel] = tracked_damage[channel]
	for(var/repeat in 1 to 2)
		var/most_damaged
		for(var/channel in damage)
			if(!most_damaged || damage[channel] > damage[most_damaged])
				most_damaged = channel
		selected[most_damaged] = damage[most_damaged]
		damage -= most_damaged
	if(overdosed)
		var/amount = seconds_per_tick * metabolization_ratio
		for(var/channel in selected)
			. |= medical_damage(patient, amount, channel)
			selected[channel] += amount
	tracked_damage = selected

/datum/reagent/consumable/sugar/get_metabolization_amount(mob/living/carbon/patient, seconds_per_tick)
	. = ..()
	if(holder == patient.reagents && holder.has_reagent(/datum/reagent/inverse/cp13_medicine/glucostazine, needs_metabolizing = TRUE))
		. *= 0.5
