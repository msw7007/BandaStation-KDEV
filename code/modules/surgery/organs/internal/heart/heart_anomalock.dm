/*!
 * Contains Voltaic Combat Cyberheart
 */
/obj/item/organ/heart/cybernetic/anomalock
	name = "voltaic combat cyberheart"
	desc = "Вручную запускает 30 секунд аварийной поддержки кровообращения. Перезарядка 5 минут."
	icon_state = "anomalock_heart"
	beat_noise = "an astonishing <b>BZZZ</b> of immense electrical power"
	bleed_prevention = TRUE
	toxification_probability = 0
	implant_flags = IMPLANT_REQUIRES_NEURAL
	implant_energy_cost = 6
	actions_types = list(/datum/action/item_action/organ_action/voltaic_overdrive)

	COOLDOWN_DECLARE(survival_cooldown)
	///Cooldown for the activation of the organ
	var/survival_cooldown_time = 5 MINUTES
	///The lightning effect on our mob when the implant is active
	var/mutable_appearance/lightning_overlay
	///how long the lightning lasts
	var/lightning_timer

	//---- Anomaly core variables:
	///The core item the organ runs off.
	var/obj/item/assembly/signaler/anomaly/core


/obj/item/organ/heart/cybernetic/anomalock/Destroy()
	if(lightning_timer)
		deltimer(lightning_timer)
	if(lightning_overlay)
		lightning_overlay = null
	QDEL_NULL(core)
	return ..()

/obj/item/organ/heart/cybernetic/anomalock/examine(mob/user)
	. = ..()
	. += span_info("The voltaic boost will avoid healing toxin damage at all in slime-based humanoids, to prevent harmful side effects.")

/datum/action/item_action/organ_action/voltaic_overdrive
	name = "Форсаж Voltaic"
	desc = "На 30 секунд поддерживает тело в критическом состоянии. Перезарядка 5 минут."

/obj/item/organ/heart/cybernetic/anomalock/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	clear_lightning_overlay(organ_owner)
	organ_owner.remove_status_effect(/datum/status_effect/voltaic_overdrive)
	return ..()

/obj/item/organ/heart/cybernetic/anomalock/ui_action_click(mob/user, datum/action/source)
	if(!owner || user != owner || (organ_flags & (ORGAN_FAILING|ORGAN_EMP)) || owner.stat == DEAD)
		return FALSE
	if(!activate_survival(owner))
		owner.balloon_alert(owner, "сердце перезаряжается")
		return FALSE
	return TRUE

/obj/item/organ/heart/cybernetic/anomalock/proc/add_lightning_overlay(time_to_last = 10 SECONDS)
	if(lightning_overlay)
		lightning_timer = addtimer(CALLBACK(src, PROC_REF(clear_lightning_overlay), owner), time_to_last, (TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_STOPPABLE|TIMER_DELETE_ME))
		return
	lightning_overlay = mutable_appearance(icon = 'icons/effects/effects.dmi', icon_state = "lightning")
	owner.add_overlay(lightning_overlay)
	lightning_timer = addtimer(CALLBACK(src, PROC_REF(clear_lightning_overlay), owner), time_to_last, (TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_STOPPABLE|TIMER_DELETE_ME))

/obj/item/organ/heart/cybernetic/anomalock/proc/clear_lightning_overlay(mob/organ_owner)
	organ_owner?.cut_overlay(lightning_overlay)
	if(lightning_timer)
		deltimer(lightning_timer)
	lightning_overlay = null
	lightning_timer = null

///Does a few things to try to help you live whatever you may be going through. Returns TRUE if it activated successfully.
/obj/item/organ/heart/cybernetic/anomalock/proc/activate_survival(mob/living/carbon/organ_owner)
	if(!COOLDOWN_FINISHED(src, survival_cooldown) || !try_cp13_implant_energy(feedback = TRUE))
		return FALSE

	organ_owner.apply_status_effect(/datum/status_effect/voltaic_overdrive)
	add_lightning_overlay(30 SECONDS)
	COOLDOWN_START(src, survival_cooldown, survival_cooldown_time)
	addtimer(CALLBACK(src, PROC_REF(notify_cooldown), organ_owner), COOLDOWN_TIMELEFT(src, survival_cooldown))
	return TRUE

///Alerts our owner that the organ is ready to do its thing again
/obj/item/organ/heart/cybernetic/anomalock/proc/notify_cooldown(mob/living/carbon/organ_owner)
	if(owner != organ_owner)
		return
	balloon_alert(organ_owner, "ваше сердце крепнет")
	playsound(organ_owner, 'sound/items/eshield_recharge.ogg', 40)

/obj/item/organ/heart/cybernetic/anomalock/screwdriver_act(mob/living/user, obj/item/tool)
	. = ..()
	if(!core)
		balloon_alert(user, "нет ядра!")
		return
	balloon_alert(user, "извлечение ядра...")
	if(!do_after(user, 3 SECONDS, target = src))
		balloon_alert(user, "прервано!")
		return
	balloon_alert(user, "ядро извлечено")
	core.forceMove(drop_location())
	if(Adjacent(user) && !issilicon(user))
		user.put_in_hands(core)
	core = null
	update_icon_state()

/obj/item/organ/heart/cybernetic/anomalock/update_icon_state()
	. = ..()
	icon_state = initial(icon_state) + (core ? "-core" : "")

/obj/item/organ/heart/cybernetic/anomalock/prebuilt/Initialize(mapload)
	. = ..()
	core = new /obj/item/assembly/signaler/anomaly/flux(src)
	update_icon_state()

/datum/status_effect/voltaic_overdrive
	id = "voltaic_overdrive"
	duration = 30 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/anomalock_active
	show_duration = TRUE
	processing_speed = STATUS_EFFECT_PRIORITY

/datum/status_effect/voltaic_overdrive/tick(seconds_between_ticks)
	. = ..()
	if(owner.health > owner.crit_threshold)
		return
	var/needs_update = FALSE
	needs_update += owner.heal_overall_damage(brute = 5, burn = 5, updating_health = FALSE)
	needs_update += owner.adjust_oxy_loss(-5, updating_health = FALSE)
	if(!HAS_TRAIT(owner, TRAIT_TOXINLOVER))
		needs_update += owner.adjust_tox_loss(-5, updating_health = FALSE)
	if(needs_update)
		owner.updatehealth()

/datum/status_effect/voltaic_overdrive/on_apply()
	. = ..()
	RegisterSignal(owner, COMSIG_CARBON_LOSE_ORGAN, PROC_REF(on_organ_lost))
	owner.add_movespeed_mod_immunities(type, /datum/movespeed_modifier/damage_slowdown)
	REMOVE_TRAIT(src, TRAIT_CRITICAL_CONDITION, STAT_TRAIT)
	owner.reagents.add_reagent(/datum/reagent/medicine/coagulant, 5)
	owner.AddElement(/datum/element/empprotection, EMP_PROTECT_SELF|EMP_PROTECT_CONTENTS|EMP_NO_EXAMINE)
	owner.add_filter("emp_shield", 2, outline_filter(1, "#639BFF"))
	to_chat(owner, span_revendanger("Вы чувствуете прилив сил! Со щитом или на щите!"))
	owner.add_traits(list(TRAIT_NOSOFTCRIT, TRAIT_NOHARDCRIT, TRAIT_ANALGESIA), REF(src))

/datum/status_effect/voltaic_overdrive/on_remove()
	. = ..()
	UnregisterSignal(owner, COMSIG_CARBON_LOSE_ORGAN)
	owner.remove_movespeed_mod_immunities(type, /datum/movespeed_modifier/damage_slowdown)
	owner.RemoveElement(/datum/element/empprotection, EMP_PROTECT_SELF|EMP_PROTECT_CONTENTS|EMP_NO_EXAMINE)
	owner.remove_filter("emp_shield")
	owner.balloon_alert(owner, "ваше сердце слабнет")
	owner.remove_traits(list(TRAIT_NOSOFTCRIT, TRAIT_NOHARDCRIT, TRAIT_ANALGESIA), REF(src))

/// Called when an organ is lost in the owner. In the event the owner just lost their voltaic (presumably, the one giving this effect), ends the buff and clears the overlay.
/datum/status_effect/voltaic_overdrive/proc/on_organ_lost(mob/living/carbon/source, obj/item/organ/organ, special)
	SIGNAL_HANDLER
	if(istype(organ, /obj/item/organ/heart/cybernetic/anomalock))
		qdel(src)

/atom/movable/screen/alert/status_effect/anomalock_active
	name = "voltaic overdrive"
	use_user_hud_icon = USER_HUD_STYLE_INHERIT
	overlay_state = "anomalock_heart"
	desc = "Поступление гальванической энергии в кровь, которая будет поддерживать ваше тело на протяжении 30 секунд, прежде чем эффект закончится!"

/obj/item/organ/heart/cybernetic/anomalock/hear_beat_noise(mob/living/hearer)
	if(prob(1))
		to_chat(hearer, span_danger("Посмотрим, что выйдет, если прижать металлический диск к груди живой электрической дуги.")) //the guy is LITERALLY sparking like a tesla coil.
	else
		to_chat(hearer, span_danger("Электрическая дуга попадает в ваш стетоскоп и проникает в вас!"))
	if(hearer.electrocute_act(15, "stethoscope", flags = SHOCK_NOGLOVES)) //the stethoscope is in your ears. (returns true if it does damage so we only scream in that case)
		hearer.emote("scream")
	return span_danger("[owner.p_Their()] heart produces [beat_noise].")
