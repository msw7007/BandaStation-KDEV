/// how long it takes to infuse
#define INFUSING_TIME 4 SECONDS
/// we throw in a scream along the way.
#define SCREAM_TIME 3 SECONDS

/obj/machinery/dna_infuser
	name = "\improper DNA infuser"
	desc = "A defunct genetics machine for merging foreign DNA with a subject's own."
	icon = 'icons/obj/machines/cloning.dmi'
	icon_state = "infuser"
	base_icon_state = "infuser"
	density = TRUE
	obj_flags = BLOCKS_CONSTRUCTION // Becomes undense when the door is open
	interaction_flags_mouse_drop = NEED_HANDS | NEED_DEXTERITY
	circuit = /obj/item/circuitboard/machine/dna_infuser

	/// maximum tier this will infuse
	var/max_tier_allowed = DNA_MUTANT_TIER_ONE
	///currently infusing a vict- subject
	var/infusing = FALSE
	///what we're infusing with
	var/atom/movable/infusing_from
	///what we're turning into
	var/datum/infuser_entry/infusing_into
	///a message for relaying that the machine is locked if someone tries to leave while it's active
	COOLDOWN_DECLARE(message_cooldown)

/obj/machinery/dna_infuser/Initialize(mapload)
	. = ..()
	occupant_typecache = typecacheof(/mob/living/carbon/human)

/obj/machinery/dna_infuser/Destroy()
	. = ..()
	//dump_inventory_contents called by parent, emptying infusing_from
	infusing_into = null

/obj/machinery/dna_infuser/proc/get_analysis_level(mob/user)
	return user?.mind?.get_effective_character_skill_level(SKILL_ANALYSIS) || CHARACTER_SKILL_LEVEL_NONE

/obj/machinery/dna_infuser/proc/get_analysis_speed_multiplier(mob/user)
	var/level = get_analysis_level(user)
	var/speed_bonus = max(0, level * 5)
	if(isliving(user))
		var/mob/living/living_user = user
		speed_bonus = max(speed_bonus, living_user.get_cyberpunk_skill_perk_bonus(SKILL_ANALYSIS, 1))
	return 1 / max(0.1, 1 + speed_bonus * 0.01)

/obj/machinery/dna_infuser/proc/get_analysis_info_bonus(mob/user)
	var/bonus = max(0, get_analysis_level(user) * 5)
	if(isliving(user))
		var/mob/living/living_user = user
		bonus = max(bonus, living_user.get_cyberpunk_skill_perk_bonus(SKILL_ANALYSIS, 2))
	return bonus

/obj/machinery/dna_infuser/examine(mob/user)
	. = ..()
	var/analysis_info = get_analysis_info_bonus(user)
	if(!occupant)
		. += span_notice("Requires [span_bold("a subject")].")
	else
		. += span_notice("\"[span_bold(occupant.name)]\" is inside the infusion chamber.")
		if(ishuman(occupant))
			var/mob/living/carbon/human/human_occupant = occupant
			if(human_occupant.dna)
				. += span_notice("Стабильность: [round(human_occupant.dna.get_effective_humanoidity(), 0.1)]/[HUMANOIDITY_DEFAULT] (raw [round(human_occupant.dna.humanoidity, 0.1)], boosted +[round(human_occupant.dna.humanoidity_stabilized_bonus, 0.1)]).")
	if(!infusing_from)
		. += span_notice("Missing [span_bold("an infusion source")].")
	else
		. += span_notice("[span_bold(infusing_from.name)] is in the infusion slot.")
		var/datum/infuser_entry/source_entry = infusing_from.get_infusion_entry()
		. += span_notice("Нагрузка инфузии на стабильность: [source_entry.get_humanoidity_cost()].")
	. += span_notice("To operate: Obtain dead creature. Depending on size, drag or drop into the infuser slot.")
	. += span_notice("Subject enters the chamber, someone activates the machine. Voila! One of your organs has... changed!")
	. += span_notice("Alt-click to eject the infusion source, if one is inside.")
	if(infusing_from && (analysis_info >= 20 || get_analysis_level(user) >= CHARACTER_SKILL_LEVEL_SKILLED))
		var/datum/infuser_entry/analyzed_entry = infusing_from.get_infusion_entry()
		. += span_notice("Analysis: [analyzed_entry.infuse_mob_name], tier [analyzed_entry.tier], нагрузка на стабильность [analyzed_entry.get_humanoidity_cost()].")
		if(analysis_info >= 40)
			. += span_notice("Likely adaptation: [analyzed_entry.infusion_desc].")
		if(analysis_info >= 60 && length(analyzed_entry.output_organs))
			var/list/organ_names = list()
			for(var/organ_type in analyzed_entry.output_organs)
				var/obj/item/organ/preview_organ = new organ_type()
				organ_names += preview_organ.name
				qdel(preview_organ)
			. += span_notice("Possible organ changes: [english_list(organ_names)].")
		if(analysis_info >= 80 && analyzed_entry.threshold_desc)
			. += span_notice("Threshold warning: [analyzed_entry.threshold_desc]")
	if(max_tier_allowed < DNA_INFUSER_MAX_TIER)
		. += span_boldnotice("Right now, the DNA Infuser can only infuse Tier [max_tier_allowed] entries.")
	else
		. += span_boldnotice("Maximum tier unlocked. All DNA entries are possible.")
	. += span_notice("Examine further for more information.")

/obj/machinery/dna_infuser/examine_more(mob/user)
	. = ..()
	. += span_notice("If you infuse a Tier [DNA_MUTANT_TIER_ONE] entry until it unlocks the bonus, it will upgrade the maximum tier and allow more complicated infusions.")
	. += span_notice("The maximum level it can reach is Tier [DNA_INFUSER_MAX_TIER].")

/obj/machinery/dna_infuser/interact(mob/user)
	if(user == occupant)
		toggle_open(user)
		return
	if(infusing)
		balloon_alert(user, "not while it's on!")
		return
	if(occupant && infusing_from)
		if(!occupant.can_infuse(user))
			playsound(src, 'sound/machines/scanner/scanbuzz.ogg', 35, vary = TRUE)
			return
		balloon_alert(user, "starting DNA infusion...")
		start_infuse(user)
		return
	toggle_open(user)

/obj/machinery/dna_infuser/proc/start_infuse(mob/user)
	var/mob/living/carbon/human/human_occupant = occupant
	if(!istype(human_occupant) || QDELETED(infusing_from) || cp13_synthetic_subject(human_occupant) || cp13_synthetic_subject(infusing_from))
		return
	infusing = TRUE
	visible_message(span_notice("[src] hums to life, beginning the infusion process!"))

	infusing_into = infusing_from.get_infusion_entry()
	var/fail_title = ""
	var/fail_explanation = ""
	if(istype(infusing_into, /datum/infuser_entry/fly))
		fail_title = "Unknown DNA"
		fail_explanation = "Unknown DNA. Consult the \"DNA infusion book\"."
	if(infusing_into.tier > max_tier_allowed)
		infusing_into = GLOB.infuser_entries[/datum/infuser_entry/fly]
		fail_title = "Overcomplexity"
		fail_explanation = "DNA too complicated to infuse. The machine needs to infuse simpler DNA first."
	playsound(src, 'sound/machines/blender.ogg', 50, vary = TRUE)
	to_chat(human_occupant, span_danger("Little needles repeatedly prick you!"))
	human_occupant.take_overall_damage(10)
	human_occupant.add_mob_memory(/datum/memory/dna_infusion, protagonist = human_occupant, deuteragonist = infusing_from, mutantlike = infusing_into.infusion_desc)
	var/infusing_time = INFUSING_TIME * get_analysis_speed_multiplier(user)
	Shake(duration = infusing_time)
	addtimer(CALLBACK(human_occupant, TYPE_PROC_REF(/mob, emote), "scream"), max(1 SECONDS, infusing_time - 1 SECONDS))
	addtimer(CALLBACK(src, PROC_REF(end_infuse), fail_explanation, fail_title, WEAKREF(user)), infusing_time)
	update_appearance()

/obj/machinery/dna_infuser/proc/end_infuse(fail_explanation, fail_title, datum/weakref/user_ref)
	var/mob/living/carbon/human/human_occupant = occupant
	// Recheck both bodies after the timer, before consuming the source.
	if(!istype(human_occupant) || QDELETED(infusing_from) || cp13_synthetic_subject(human_occupant) || cp13_synthetic_subject(infusing_from))
		infusing = FALSE
		infusing_into = null
		open_machine(drop = FALSE)
		dump_inventory_contents(list(occupant))
		return
	if(human_occupant.infuse_organ(infusing_into, infusing_from))
		check_tier_progression(human_occupant)
		to_chat(occupant, span_danger("You feel yourself becoming more... [infusing_into.infusion_desc]?"))
		var/mob/user = user_ref?.resolve()
		user?.mind?.adjust_experience(SKILL_ANALYSIS, 3, TRUE)
	infusing = FALSE
	infusing_into = null
	QDEL_NULL(infusing_from)
	playsound(src, 'sound/machines/microwave/microwave-end.ogg', 100, vary = FALSE)
	if(fail_explanation)
		playsound(src, 'sound/machines/printer.ogg', 100, TRUE)
		visible_message(span_notice("[src] prints an error report."))
		var/obj/item/paper/printed_paper = new /obj/item/paper(loc)
		printed_paper.name = "error report - '[fail_title]'"
		printed_paper.add_raw_text(fail_explanation)
		printed_paper.update_appearance()
	toggle_open()
	update_appearance()

/// checks to see if the machine should progress a new tier.
/obj/machinery/dna_infuser/proc/check_tier_progression(mob/living/carbon/human/target)
	if(
		max_tier_allowed != DNA_INFUSER_MAX_TIER \
		&& infusing_into.tier == max_tier_allowed \
		&& target.has_status_effect(infusing_into.status_effect_type) \
	)
		max_tier_allowed++
		playsound(src, 'sound/machines/ding.ogg', 50, TRUE)
		visible_message(span_notice("[src] dings as it records the results of the full infusion."))

/obj/machinery/dna_infuser/update_icon_state()
	//out of order
	if(machine_stat & (NOPOWER | BROKEN))
		icon_state = base_icon_state
		return ..()
	//maintenance
	if((machine_stat & MAINT) || panel_open)
		icon_state = "[base_icon_state]_panel"
		return ..()
	//actively running
	if(infusing)
		icon_state = "[base_icon_state]_on"
		return ..()
	//open or not
	icon_state = "[base_icon_state][state_open ? "_open" : null]"
	return ..()

/obj/machinery/dna_infuser/proc/toggle_open(mob/user)
	if(panel_open)
		if(user)
			balloon_alert(user, "close panel first!")
		return
	if(state_open)
		close_machine()
		return
	else if(infusing)
		if(user)
			balloon_alert(user, "not while it's on!")
		return
	open_machine(drop = FALSE)
	//we set drop to false to manually call it with an allowlist
	dump_inventory_contents(list(occupant))

/obj/machinery/dna_infuser/screwdriver_act(mob/living/user, obj/item/tool)
	return infusing ? NONE : default_deconstruction_screwdriver(user, tool)

/obj/machinery/dna_infuser/crowbar_act(mob/living/user, obj/item/tool)
	return infusing ? NONE : default_pry_open(user, tool, deconstruct_on_fail = TRUE)

/obj/machinery/dna_infuser/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(user.combat_mode)
		return NONE
	// if the machine already has a infusion target, or the target is not valid then no adding.
	if(!is_valid_infusion(tool, user))
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(tool, src))
		to_chat(user, span_warning("[tool] is stuck to your hand!"))
		return ITEM_INTERACT_BLOCKING
	infusing_from = tool
	return ITEM_INTERACT_SUCCESS

/obj/machinery/dna_infuser/relaymove(mob/living/user, direction)
	if(user.stat)
		if(COOLDOWN_FINISHED(src, message_cooldown))
			COOLDOWN_START(src, message_cooldown, 4 SECONDS)
			to_chat(user, span_warning("[src]'s door won't budge!"))
		return
	if(infusing)
		if(COOLDOWN_FINISHED(src, message_cooldown))
			COOLDOWN_START(src, message_cooldown, 4 SECONDS)
			to_chat(user, span_danger("[src]'s door won't budge while all the needles are infusing you!"))
		return
	open_machine(drop = FALSE)
	//we set drop to false to manually call it with an allowlist
	dump_inventory_contents(list(occupant))

// mostly good for dead mobs like corpses (drag to add).
/obj/machinery/dna_infuser/mouse_drop_receive(atom/target, mob/user, params)
	// if the machine is closed, already has a infusion target, or the target is not valid then no mouse drop.
	if(!is_valid_infusion(target, user))
		return
	infusing_from = target
	infusing_from.forceMove(src)

/// Verify that the given infusion source/mob is a dead creature.
/obj/machinery/dna_infuser/proc/is_valid_infusion(atom/movable/target, mob/user)
	if(cp13_synthetic_subject(target))
		balloon_alert(user, "нет биологического генома!")
		return FALSE
	if(infusing_from)
		balloon_alert(user, "empty the machine first!")
		return FALSE
	if(isliving(target))
		var/mob/living/living_target = target
		if(living_target.stat != DEAD)
			balloon_alert(user, "only dead creatures!")
			return FALSE
	else if(!HAS_TRAIT(target, TRAIT_VALID_DNA_INFUSION))
		balloon_alert(user, "only creatures!")
		return FALSE
	return TRUE

/obj/machinery/dna_infuser/click_alt(mob/user)
	if(infusing)
		balloon_alert(user, "not while it's on!")
		return CLICK_ACTION_BLOCKING
	if(!infusing_from)
		balloon_alert(user, "no sample to eject!")
		return CLICK_ACTION_BLOCKING
	balloon_alert(user, "ejected sample")
	infusing_from.forceMove(get_turf(src))
	infusing_from = null
	return CLICK_ACTION_SUCCESS

#undef INFUSING_TIME
#undef SCREAM_TIME

/// CP13 animal genetics. The sample holds a snapshot, independent of the donor.
#define BIOGENIC_ALPHABET "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
#define BIOGENIC_BREED_TIME (1 MINUTES)

/atom/movable
	var/datum/biogenic_genome/biogenic_genome

/datum/biogenic_genome
	var/donor_type
	/// The body passed on by cloning and breeding. Cytology can select a new form.
	var/form_type
	/// Donor types that contributed to this line.
	var/list/lineage
	var/list/alleles = list()
	var/list/bonuses

/datum/biogenic_genome/New(donor_type, list/inherited_alleles)
	src.donor_type = donor_type
	form_type = donor_type
	lineage = list(donor_type)
	if(inherited_alleles)
		alleles = inherited_alleles.Copy()
	else
		var/list/span = biogenic_species_span(donor_type)
		for(var/index in 1 to 4)
			var/letter_index = rand(span[1], span[2])
			alleles += copytext(BIOGENIC_ALPHABET, letter_index, letter_index + 1) + pick("+", "-", "0")
	recalculate()

/proc/biogenic_species_span(donor_type)
	if(ispath(donor_type, /mob/living/basic/pet/cat))
		return list(1, 8)
	if(ispath(donor_type, /mob/living/basic/pet/dog))
		return list(5, 12)
	if(ispath(donor_type, /mob/living/basic/slime))
		return list(9, 16)
	if(ispath(donor_type, /mob/living/basic/lizard) || ispath(donor_type, /mob/living/basic/frog))
		return list(13, 20)
	if(ispath(donor_type, /mob/living/basic/cockroach))
		return list(16, 23)
	if(ispath(donor_type, /obj/item/fish))
		return list(19, 26)
	if(ispath(donor_type, /mob/living/carbon/human))
		return list(12, 19)
	var/start = 1 + (hex2num(copytext(md5("[donor_type]"), 1, 5)) % 19)
	return list(start, start + 7)

/atom/movable/proc/can_have_biogenic_genome()
	if(istype(src, /obj/item/fish))
		return TRUE
	if(!istype(src, /mob/living/basic) && !istype(src, /mob/living/simple_animal) && !ismonkey(src))
		return FALSE
	var/mob/living/animal = src
	if(animal.mind || animal.client || !(animal.mob_biotypes & MOB_ORGANIC) || (animal.mob_biotypes & MOB_ROBOTIC))
		return FALSE
	if(animal.compare_sentience_type(SENTIENCE_BOSS) || istype(animal, /mob/living/simple_animal/hostile/megafauna) || istype(animal, /mob/living/simple_animal/hostile/asteroid/elite) || istype(animal, /mob/living/basic/mining/tendril))
		return FALSE
	if(animal.mob_biotypes & MOB_UNDEAD)
		return istype(animal, /mob/living/basic/mining/legion) || istype(animal, /mob/living/basic/mining/legion_brood)
	return TRUE

/atom/movable/proc/get_biogenic_genome()
	RETURN_TYPE(/datum/biogenic_genome)
	if(!can_have_biogenic_genome())
		return null
	if(biogenic_genome)
		return biogenic_genome
	biogenic_genome = new(type)
	biogenic_refresh_genome()
	return biogenic_genome

/datum/biogenic_genome/proc/recalculate()
	bonuses = list()
	for(var/allele in alleles)
		var/letter = copytext(allele, 1, 2)
		var/sign = copytext(allele, 2)
		bonuses[letter] = (bonuses[letter] || 0) + (sign == "+" ? 1 : (sign == "-" ? -1 : 0))
	for(var/letter in bonuses)
		bonuses[letter] = clamp(bonuses[letter], -1, 1)

/datum/biogenic_genome/proc/describe()
	return "[alleles[1]] / [alleles[2]] · [alleles[3]] / [alleles[4]]"

/datum/biogenic_genome/proc/copy_genome()
	var/datum/biogenic_genome/copy = new(donor_type, alleles)
	copy.form_type = form_type
	copy.lineage = lineage.Copy()
	return copy

/// Select the form on completion of cytological growth. Count raw allele signs before bonuses are clamped.
/datum/biogenic_genome/proc/get_cytology_form()
	var/positive = 0
	var/negative = 0
	for(var/allele in alleles)
		switch(copytext(allele, 2))
			if("+")
				positive++
			if("-")
				negative++
	if(positive >= 3 && ispath(donor_type, /mob/living/basic/snail))
		return /mob/living/basic/snail/biogenic_turbo
	if(negative >= 3 && ispath(donor_type, /mob/living/basic/slime))
		return /mob/living/basic/slime/biogenic_unstable
	return form_type

/datum/biogenic_genome/proc/spawn_organism(atom/location)
	var/atom/movable/organism = new form_type(location)
	if(istype(organism, /mob/living/basic/mining/legion))
		var/mob/living/basic/mining/legion/legion = organism
		// Grown specimens have no host whose equipment could be recovered.
		legion.corpse_type = /obj/effect/mob_spawn/corpse/human/legioninfested/skeleton/charred
	organism.biogenic_genome = src
	organism.biogenic_refresh_genome()
	return organism

/datum/biogenic_genome/proc/mutate(max_shift = 1, neutral_only = TRUE)
	var/list/candidates = list()
	for(var/index in 1 to length(alleles))
		if(!neutral_only || copytext(alleles[index], 2) == "0")
			candidates += index
	if(!length(candidates))
		return FALSE
	var/index = pick(candidates)
	var/old_allele = alleles[index]
	var/old_letter = findtextEx(BIOGENIC_ALPHABET, copytext(old_allele, 1, 2))
	var/list/replacements = list()
	for(var/letter_index in max(1, old_letter - max_shift) to min(26, old_letter + max_shift))
		var/letter = copytext(BIOGENIC_ALPHABET, letter_index, letter_index + 1)
		for(var/sign in list("+", "-", "0"))
			var/allele = letter + sign
			if(allele != old_allele && !(neutral_only && sign == "0" && letter_index == old_letter))
				replacements += allele
	alleles[index] = pick(replacements)
	recalculate()
	return TRUE

/datum/biogenic_genome/proc/cross_with(datum/biogenic_genome/partner, offspring_type)
	var/list/inherited = list()
	for(var/first in list(1, 3))
		var/last = first + 1
		var/first_allele = alleles[rand(first, last)]
		var/second_allele = partner.alleles[rand(first, last)]
		var/letter = copytext(first_allele, 1, 2)
		if(letter == copytext(second_allele, 1, 2))
			var/first_sign = copytext(first_allele, 2)
			var/second_sign = copytext(second_allele, 2)
			var/result = "0"
			if(first_sign == second_sign || (first_sign == "0" && second_sign == "+"))
				result = second_sign
			else if(second_sign == "0" && first_sign == "+")
				result = first_sign
			first_allele = letter + result
			second_allele = first_allele
		inherited += first_allele
		inherited += second_allele
	var/datum/biogenic_genome/body_parent = src
	if(!offspring_type)
		body_parent = pick(src, partner)
	else if(offspring_type != donor_type && offspring_type == partner.donor_type)
		body_parent = partner
	var/datum/biogenic_genome/offspring = new(offspring_type || body_parent.donor_type, inherited)
	if(offspring.donor_type == body_parent.donor_type)
		offspring.form_type = body_parent.form_type
	offspring.lineage = lineage | partner.lineage
	return offspring

/atom/movable
	var/biogenic_mutagen_ready = 0

/atom/movable/proc/react_to_biogenic_mutagen()
	if(world.time < biogenic_mutagen_ready || !get_biogenic_genome()?.mutate())
		return FALSE
	biogenic_mutagen_ready = world.time + 30 SECONDS
	biogenic_refresh_genome()
	return TRUE

/mob/living
	var/datum/biogenic_pair/biogenic_pair

/datum/biogenic_pair
	var/datum/weakref/first_parent
	var/datum/weakref/second_parent
	var/birth_timer

/datum/biogenic_pair/New(mob/living/first, mob/living/second)
	first_parent = WEAKREF(first)
	second_parent = WEAKREF(second)
	first.biogenic_pair = src
	second.biogenic_pair = src
	RegisterSignals(first, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(check_pair))
	RegisterSignals(second, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(check_pair))
	birth_timer = addtimer(CALLBACK(src, PROC_REF(hatch)), BIOGENIC_BREED_TIME, TIMER_STOPPABLE)

/datum/biogenic_pair/Destroy()
	if(birth_timer)
		deltimer(birth_timer)
	for(var/datum/weakref/parent_ref as anything in list(first_parent, second_parent))
		var/mob/living/parent = parent_ref.resolve()
		if(parent && parent.biogenic_pair == src)
			parent.biogenic_pair = null
			UnregisterSignal(parent, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING, COMSIG_LIVING_DEATH))
	return ..()

/proc/biogenic_can_pair(mob/living/first, mob/living/second)
	return first && second && first != second && !first.client && !second.client && !first.mind && !second.mind && first.stat != DEAD && second.stat != DEAD && isturf(first.loc) && isturf(second.loc) && first.loc != second.loc && first.z == second.z && first.Adjacent(second)

/datum/biogenic_pair/proc/check_pair()
	SIGNAL_HANDLER
	if(!biogenic_can_pair(first_parent.resolve(), second_parent.resolve()))
		qdel(src)

/datum/biogenic_pair/proc/hatch()
	birth_timer = null
	var/mob/living/first = first_parent.resolve()
	var/mob/living/second = second_parent.resolve()
	if(biogenic_can_pair(first, second))
		var/datum/biogenic_genome/offspring = first.biogenic_genome.cross_with(second.biogenic_genome)
		offspring.spawn_organism(get_turf(first))
		first.visible_message(span_notice("У [first] и [second] появилось потомство."))
	qdel(src)

/obj/item/biogenic_sample
	name = "картридж биологической пробы"
	desc = "Портативная кассета. ЛКМ по существу отбирает пробу, по чашке Петри переносит её в культуру. ПКМ по двум существам назначает пару для разведения."
	icon = 'icons/obj/medical/syringe.dmi'
	icon_state = "syringe_0"
	w_class = WEIGHT_CLASS_TINY
	var/datum/weakref/pair_candidate
	/// A humanoid supplies tissue identity only. Never create a cloneable animal genome.
	var/datum/species/tissue_species

/obj/item/biogenic_sample/examine(mob/user)
	. = ..()
	if(biogenic_genome)
		. += span_notice("Генотип пробы [biogenic_genome.describe()].")

/obj/item/biogenic_sample/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!ismovable(interacting_with) || (!isliving(interacting_with) && !istype(interacting_with, /obj/item/fish)))
		return ..()
	if(biogenic_genome || tissue_species)
		to_chat(user, span_warning("Этот картридж уже заполнен."))
		return ITEM_INTERACT_BLOCKING
	if(ishuman(interacting_with) && !ismonkey(interacting_with) && cyberpunk_genetics_map())
		var/mob/living/carbon/human/person = interacting_with
		var/species_type = person.dna?.species?.type
		if(!cp13_genome_species()[species_type])
			to_chat(user, span_warning("Ткани этого вида не подходят для выращивания."))
			return ITEM_INTERACT_BLOCKING
		if(!do_after(user, 2 SECONDS, target = person) || biogenic_genome || tissue_species || loc != user || !user.Adjacent(person) || person.dna?.species?.type != species_type)
			return ITEM_INTERACT_BLOCKING
		tissue_species = species_type
		name = "проба тканей ([cp13_genome_species()[species_type]])"
		to_chat(user, span_notice("Взята проба для выращивания органов и кожи."))
		return ITEM_INTERACT_SUCCESS
	var/atom/movable/donor = interacting_with
	var/datum/biogenic_genome/genome = donor.get_biogenic_genome()
	if(!genome)
		to_chat(user, span_warning("Этот организм не подходит для отбора пробы."))
		return ITEM_INTERACT_BLOCKING
	if(!do_after(user, 2 SECONDS, target = donor) || biogenic_genome || tissue_species || loc != user || !user.Adjacent(donor))
		return ITEM_INTERACT_BLOCKING
	biogenic_genome = genome.copy_genome()
	name = "проба ([donor.name])"
	to_chat(user, span_notice("Проба получена. Генотип [biogenic_genome.describe()]."))
	return ITEM_INTERACT_SUCCESS

/obj/item/biogenic_sample/interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	if(!isliving(interacting_with))
		return ..()
	var/mob/living/animal = interacting_with
	if(!animal.get_biogenic_genome() || animal.stat == DEAD || animal.biogenic_pair)
		to_chat(user, span_warning("Этот организм сейчас нельзя поставить в пару."))
		return ITEM_INTERACT_BLOCKING
	var/mob/living/first = pair_candidate?.resolve()
	if(!first || first == animal)
		pair_candidate = WEAKREF(animal)
		to_chat(user, span_notice("Отмечено первое существо. Выберите второе на соседней клетке."))
		return ITEM_INTERACT_SUCCESS
	if(first.biogenic_pair || !biogenic_can_pair(first, animal))
		to_chat(user, span_warning("Для разведения нужны два свободных организма на соседних клетках."))
		pair_candidate = null
		return ITEM_INTERACT_BLOCKING
	pair_candidate = null
	new /datum/biogenic_pair(first, animal)
	to_chat(user, span_notice("Пара назначена. Потомство появится через минуту, если существа останутся рядом."))
	return ITEM_INTERACT_SUCCESS

/obj/item/reagent_containers/cup/beaker/biogenics
	name = "реактивы для Биогеники"
	list_reagents = list(
		/datum/reagent/medicine/c2/synthflesh = 30,
		/datum/reagent/consumable/liquidgibs = 15,
		/datum/reagent/toxin/mutagen = 5,
	)

/obj/item/circuitboard/computer/biogenics
	name = "Биогеника"
	build_path = /obj/machinery/computer/biogenics

/obj/machinery/computer/biogenics
	name = "станция биогеники"
	desc = "Анализирует пробы животных, выращивает клонов, органы и кожу. Принимает реагенты из открытой ёмкости."
	icon_screen = "dna"
	circuit = /obj/item/circuitboard/computer/biogenics
	var/obj/item/biogenic_sample/sample
	var/datum/reagents/growth_reagents
	var/growth_timer
	var/ready_at
	var/growth_duration
	var/static/list/tissues = list(
		"Кожа" = /obj/item/organ/biogenic_skin,
		"Лёгкие" = /obj/item/organ/lungs,
		"Сердце" = /obj/item/organ/heart,
		"Печень" = /obj/item/organ/liver,
		"Желудок" = /obj/item/organ/stomach,
		"Уши" = /obj/item/organ/ears,
		"Глаза" = /obj/item/organ/eyes,
	)

/obj/machinery/computer/biogenics/Initialize(mapload)
	. = ..()
	growth_reagents = new(100)
	growth_reagents.my_atom = src

/obj/machinery/computer/biogenics/Destroy()
	if(growth_timer)
		deltimer(growth_timer)
	if(sample)
		sample.forceMove(drop_location())
	QDEL_NULL(growth_reagents)
	return ..()

/obj/machinery/computer/biogenics/power_change()
	. = ..()
	if((machine_stat & NOPOWER) && growth_timer)
		deltimer(growth_timer)
		growth_timer = null

/obj/machinery/computer/biogenics/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/biogenic_sample))
		var/obj/item/biogenic_sample/cartridge = tool
		if(sample || growth_timer || (!tool.biogenic_genome && !cartridge.tissue_species) || cp13_synthetic_species(cartridge.tissue_species) || (machine_stat & (NOPOWER | BROKEN)))
			to_chat(user, span_warning("Станция недоступна, занята или картридж пуст."))
			return ITEM_INTERACT_BLOCKING
		if(!user.transferItemToLoc(tool, src))
			return ITEM_INTERACT_BLOCKING
		sample = tool
		return ITEM_INTERACT_SUCCESS
	if(tool.is_open_container() && tool.reagents?.total_volume)
		for(var/reagent_type in list(/datum/reagent/medicine/c2/synthflesh, /datum/reagent/consumable/liquidgibs, /datum/reagent/toxin/mutagen))
			tool.reagents.trans_to(growth_reagents, tool.reagents.get_reagent_amount(reagent_type), target_id = reagent_type)
		to_chat(user, span_notice("Резервуар станции содержит [round(growth_reagents.total_volume, 0.1)] ед. реагентов."))
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/machinery/computer/biogenics/interact(mob/user)
	ui_interact(user)

/obj/machinery/computer/biogenics/ui_interact(mob/user, datum/tgui/ui)
	if(!operator_ready(user))
		return
	. = ..()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Biogenics", name)
		ui.open()

/obj/machinery/computer/biogenics/ui_data(mob/user)
	var/list/data = list(
		"flesh" = growth_reagents.get_reagent_amount(/datum/reagent/medicine/c2/synthflesh),
		"biomass" = growth_reagents.get_reagent_amount(/datum/reagent/consumable/liquidgibs),
		"mutagen" = growth_reagents.get_reagent_amount(/datum/reagent/toxin/mutagen),
		"growth" = growth_timer ? list("remaining" = CEILING(max(0, ready_at - world.time) / (1 SECONDS), 1), "duration" = growth_duration / (1 SECONDS)) : null,
	)
	var/datum/biogenic_genome/genome = sample?.biogenic_genome
	if(!genome && !sample?.tissue_species)
		return data
	data["sample"] = list("name" = sample.name, "ref" = REF(sample), "genotype" = genome ? genome.describe() : "Только органы и кожа", "tissueOnly" = !!sample.tissue_species)
	for(var/allele as anything in genome?.alleles)
		if(copytext(allele, 2) == "0")
			data["hasNeutralAllele"] = TRUE
			break
	var/list/tissue_options = list()
	for(var/tissue in tissues)
		tissue_options += list(list("name" = tissue, "effects" = genome ? describe_tissue(genome, tissues[tissue]) : cp13_genome_species()[sample.tissue_species]))
	data["tissues"] = tissue_options
	return data

/obj/machinery/computer/biogenics/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if(!operator_ready(user) || growth_timer)
		return FALSE
	if(action == "dispense")
		if(sample)
			return FALSE
		var/obj/item/biogenic_sample/new_sample = new(drop_location())
		user.put_in_hands(new_sample)
		return TRUE
	// Another operator may have replaced the cartridge while this window was open.
	if(!sample || params["sampleRef"] != REF(sample) || (!sample.biogenic_genome && action != "grow" && action != "eject"))
		return FALSE
	if(action != "eject" && cp13_synthetic_species(sample.tissue_species))
		return FALSE
	switch(action)
		if("eject")
			var/obj/item/biogenic_sample/current_sample = sample
			sample = null
			current_sample.forceMove(drop_location())
			user.put_in_hands(current_sample)
			return TRUE
		if("clone")
			var/minutes_saved = text2num("[params["minutesSaved"]]")
			if(isnull(minutes_saved))
				return FALSE
			begin_growth(clamp(round(minutes_saved), 0, 3))
			return TRUE
		if("grow")
			var/tissue = params["tissue"]
			if(!istext(tissue) || !tissues[tissue])
				return FALSE
			if(!growth_reagents.has_reagent(/datum/reagent/medicine/c2/synthflesh, 10) || !growth_reagents.has_reagent(/datum/reagent/consumable/liquidgibs, 5))
				to_chat(user, span_warning("Недостаточно реагентов для выращивания."))
				return TRUE
			begin_growth(0, tissues[tissue])
			return TRUE
		if("mutate")
			if(!growth_reagents.has_reagent(/datum/reagent/toxin/mutagen, 5))
				to_chat(user, span_warning("Требуется 5 ед. нестабильного мутагена."))
			else if(sample.biogenic_genome.mutate())
				growth_reagents.remove_reagent(/datum/reagent/toxin/mutagen, 5)
				to_chat(user, span_notice("Генотип после обработки [sample.biogenic_genome.describe()]."))
			else
				to_chat(user, span_warning("У пробы нет нейтральных аллелей."))
			return TRUE
	return FALSE

/obj/machinery/computer/biogenics/proc/operator_ready(mob/user)
	return !QDELETED(src) && !(machine_stat & (BROKEN | NOPOWER)) && isturf(user?.loc) && user.Adjacent(src) && !user.incapacitated

/obj/machinery/computer/biogenics/proc/describe_tissue(datum/biogenic_genome/genome, tissue_type)
	var/list/profile = biogenic_tissue_profile(genome, tissue_type)
	var/list/effects = list()
	for(var/letter in profile)
		if(letter == BIOGENIC_CHROMITY_GENE)
			effects += "[letter] [biogenic_gene_name(letter)] [profile[letter] > 0 ? "+" : "−"][round(abs(profile[letter]) * BIOGENIC_CHROMITY_BONUS, 0.1)]"
		else if(letter == BIOGENIC_ACTION_TIME_GENE)
			var/strength = profile[letter]
			var/time_change = round(abs(strength) * BIOGENIC_ACTION_TIME_SCALE * 100, 0.1)
			effects += "[letter][strength > 0 ? "+" : "−"] [biogenic_gene_name(letter)] [strength > 0 ? "−" : "+"][time_change]%"
		else
			effects += "[letter] [biogenic_gene_name(letter)] [profile[letter] > 0 ? "+" : "−"][round(abs(profile[letter]) * 100, 0.1)]%"
	return length(effects) ? jointext(effects, ", ") : "Без эффектов"

/obj/machinery/computer/biogenics/proc/begin_growth(minutes_saved, tissue_type)
	if(cp13_synthetic_species(sample?.tissue_species))
		return
	growth_duration = tissue_type ? 2 MINUTES : (4 - minutes_saved) MINUTES
	ready_at = world.time + growth_duration
	growth_timer = addtimer(CALLBACK(src, PROC_REF(finish_growth), minutes_saved, tissue_type), growth_duration, TIMER_STOPPABLE)

/obj/machinery/computer/biogenics/proc/finish_growth(minutes_saved, tissue_type)
	growth_timer = null
	if(QDELETED(sample))
		sample = null
		return
	if(machine_stat & (BROKEN | NOPOWER))
		say("Выращивание прервано. Проверьте питание и запустите цикл повторно.")
		return
	var/datum/biogenic_genome/genome = sample.biogenic_genome
	var/datum/species/origin = sample.tissue_species
	if(cp13_synthetic_species(origin) || (!genome && (!tissue_type || !cp13_genome_species()[origin])))
		return
	if(tissue_type)
		growth_reagents.remove_reagent(/datum/reagent/medicine/c2/synthflesh, 10)
		growth_reagents.remove_reagent(/datum/reagent/consumable/liquidgibs, 5)
		var/obj/item/organ/tissue = new tissue_type(drop_location())
		if(genome)
			tissue.apply_biogenic_sample(genome.copy_genome())
		else
			tissue.cp13_donor_species = initial(origin.id)
			tissue.name = "[tissue.name] ([cp13_genome_species()[origin]])"
	else
		var/datum/biogenic_genome/clone_genome = genome.copy_genome()
		for(var/index in 1 to minutes_saved)
			clone_genome.mutate(max_shift = 2, neutral_only = FALSE)
		clone_genome.spawn_organism(drop_location())
	QDEL_NULL(sample)
	say("Выращивание завершено. Результат у станции.")

/obj/item/organ/biogenic_skin
	name = "биогенная кожа"
	desc = "Полнотелый кожный трансплантат. Его можно пересадить один раз. Подкожная броня отторгается."
	icon_state = "appendix"
	slot = ORGAN_SLOT_SKIN
	zone = BODY_ZONE_CHEST
	organ_flags = ORGAN_ORGANIC | ORGAN_EDIBLE

/obj/item/organ
	var/list/biogenic_tissue_bonuses

/// Both freshly grown and restored tissue derive their stats from the sample.
/obj/item/organ/proc/apply_biogenic_sample(datum/biogenic_genome/genome)
	if(cp13_synthetic_subject(owner))
		return
	name = "биогенная ткань ([initial(name)])"
	biogenic_genome = genome
	biogenic_tissue_bonuses = biogenic_tissue_profile(genome, type)
	biogenic_apply_organ_threshold()

/proc/biogenic_gene_name(letter)
	var/static/list/names = list(
		BIOGENIC_CHROMITY_GENE = "предел хромированности",
		"B" = "сытость",
		"C" = "физический урон",
		"D" = "жажда",
		"E" = "бег",
		"F" = "падение",
		"G" = "дыхание",
		"H" = "пороги травм",
		"I" = "выведение лекарств",
		"J" = "вместимость желудка",
		"K" = "переносимость ядов",
		"L" = "спадание боли",
		"M" = "переносимость боли",
		"N" = "порог отказа органа",
		BIOGENIC_ACTION_TIME_GENE = "время действий",
		"P" = "переносимость кровопотери",
		"Q" = "хромота",
		"R" = "выносливость при лазании",
		"S" = "урон безоружного удара",
		"T" = "инфекция",
		"U" = "плавание",
		"V" = "ожоги",
		"W" = "износ печени",
		"X" = "восстановление после оглушения",
		"Y" = "восстановление выносливости",
		"Z" = "усталость",
	)
	return names[letter]

/proc/biogenic_tissue_genes(tissue_type)
	var/static/list/graft_genes = list(
		/obj/item/organ/biogenic_skin = "ACDEFGHLMPQRSTUVXYZ",
		/obj/item/organ/lungs = "GRU",
		/obj/item/organ/heart = "EPY",
		/obj/item/organ/liver = "AIKNW",
		/obj/item/organ/stomach = "BDJK",
		/obj/item/organ/ears = "NOX",
		/obj/item/organ/eyes = "NX",
	)
	return graft_genes[tissue_type]

/proc/biogenic_tissue_profile(datum/biogenic_genome/genome, tissue_type)
	var/positive_count = 0
	for(var/letter in genome.bonuses)
		if(genome.bonuses[letter] > 0)
			positive_count++
	var/list/result = list()
	var/allowed = biogenic_tissue_genes(tissue_type)
	for(var/letter in genome.bonuses)
		var/strength = genome.bonuses[letter]
		if(strength && findtextEx(allowed, letter))
			result[letter] = strength > 0 ? strength / positive_count : strength
	return result

/obj/item/organ/proc/biogenic_can_implant(mob/living/carbon/receiver)
	if(cp13_donor_species && cp13_synthetic_species(GLOB.species_list[cp13_donor_species]))
		return FALSE
	if((cp13_donor_species || biogenic_genome || cyberpunk_infusion_humanoidity_cost || istype(src, /obj/item/organ/biogenic_skin)) && cp13_synthetic_species(receiver?.dna?.species))
		return FALSE
	if(slot == ORGAN_SLOT_SKIN)
		if(!receiver || receiver.get_organ_slot(ORGAN_SLOT_SKIN))
			return FALSE
		return (type != /obj/item/organ/biogenic_skin && !biogenic_genome) || !receiver.biogenic_skin_used
	if(istype(src, /obj/item/organ/cyberimp/utility/skull/subdermal_armor))
		return !istype(receiver?.get_organ_slot(ORGAN_SLOT_SKIN), /obj/item/organ/biogenic_skin)
	return TRUE

/obj/item/organ/proc/biogenic_apply_organ_threshold()
	if(biogenic_tissue_bonuses?["N"])
		var/threshold_factor = 1 + 0.4 * biogenic_tissue_bonuses["N"]
		maxHealth *= threshold_factor
		low_threshold *= threshold_factor
		high_threshold *= threshold_factor
	if(istype(src, /obj/item/organ/stomach) && biogenic_tissue_bonuses?["J"])
		reagents.maximum_volume *= 1 + biogenic_tissue_bonuses["J"] * 0.5

/mob/living/carbon
	var/list/biogenic_graft_bonuses
	var/biogenic_skin_used = FALSE

/mob/living/carbon/proc/refresh_biogenic_grafts()
	biogenic_graft_bonuses = null
	for(var/obj/item/organ/graft as anything in organs)
		for(var/letter in graft.biogenic_tissue_bonuses)
			LAZYINITLIST(biogenic_graft_bonuses)
			biogenic_graft_bonuses[letter] = (biogenic_graft_bonuses[letter] || 0) + graft.biogenic_tissue_bonuses[letter]
	biogenic_refresh_genome()

/atom/movable/proc/biogenic_refresh_genome()
	return

/mob/living/biogenic_refresh_genome()
	if(biogenic_gene_strength("G") >= 1)
		ADD_TRAIT(src, TRAIT_NOBREATH, "biogenics")
	else
		REMOVE_TRAIT(src, TRAIT_NOBREATH, "biogenics")

/mob/living/proc/biogenic_gene_strength(letter)
	return biogenic_genome?.bonuses?[letter] || 0

/mob/living/carbon/biogenic_gene_strength(letter)
	if((biogenic_genome || biogenic_graft_bonuses) && cp13_synthetic_species(dna?.species))
		return 0
	return ..() + (biogenic_graft_bonuses?[letter] || 0)

/mob/living/proc/biogenic_factor(letter, scale = 0.25)
	return max(0, 1 - biogenic_gene_strength(letter) * scale)

#undef BIOGENIC_BREED_TIME
#undef BIOGENIC_ALPHABET
