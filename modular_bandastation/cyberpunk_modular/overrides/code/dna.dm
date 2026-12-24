// Cyberpunk modular override for code/datums/dna/dna.dm.
// Core file stays upstream-clean; this file loads late.

/**
 * A list of numbers that keeps track of where ui blocks start in the unique_identity string variable of the dna datum.
 * Commonly used by the datum/dna/set_uni_identity_block and datum/dna/get_uni_identity_block procs.
 */
/////////////////////////// DNA DATUM
/datum/dna
	///Temporary changes to the UE
	var/list/temporary_mutations
	///For temporary name/ui/ue/blood_type modifications
	var/list/previous
	/// CP13 body compatibility with chrome and neural interfaces.
	var/humanoidity = HUMANOIDITY_DEFAULT
	/// Permanent penalty from DNA infusions, genetic segments and non-cosmetic bio-modification.
	var/humanoidity_genetic_penalty = 0
	/// Temporary bonus from stabilizers. Does not remove the underlying genetic changes.
	var/humanoidity_stabilized_bonus = 0
	/// Prevents immediate repeated collapse until a forced genetic tumor relapse fires.
	var/humanoidity_collapsed = FALSE
	/// A saved paid form can be restored to the body it came from after a temporary transformation.
	var/datum/weakref/cp13_original_body

/datum/dna/New(mob/living/new_holder)
	if(istype(new_holder))
		holder = new_holder

/datum/dna/Destroy()
	if (iscarbon(holder))
		var/mob/living/carbon/as_carbon = holder
		for(var/datum/mutation/mutation as anything in mutations)
			remove_mutation(mutation, mutation.sources) // mutations hold a reference to the dna, we need to delete them.
		if(as_carbon.dna == src)
			as_carbon.dna = null
	holder = null
	cp13_original_body = null

	QDEL_NULL(species)

	LAZYNULL(mutations) //This only references mutations, just dereference.
	LAZYNULL(temporary_mutations) //^
	LAZYNULL(previous) //^

	return ..()

/// Synthetic shells have cosmetic DNA for rendering and character setup only.
/proc/cp13_synthetic_species(datum/species/form)
	return (ispath(form, /datum/species/ipc) || ispath(form, /datum/species/vox) || istype(form, /datum/species/ipc) || istype(form, /datum/species/vox)) && cyberpunk_genetics_map()

/// Only gameplay transformations use this gate. Character setup and spawning a body have their own rules.
/proc/cp13_species_transform_allowed(datum/species/species_type)
	return !cyberpunk_genetics_map() || (species_type && !cp13_synthetic_species(species_type) && cp13_species_access(initial(species_type.id)) != "paid")

/// Reject foreign paid forms before changing the recipient's name, appearance or genes.
/datum/dna/proc/cp13_can_copy_species_to(datum/dna/recipient)
	if(recipient.holder && !istype(recipient.holder, /mob/living/carbon/human/dummy) && (cp13_synthetic_species(species) || cp13_synthetic_species(recipient.species)))
		return FALSE
	if(!recipient.holder || recipient.species?.type == species?.type || cp13_species_transform_allowed(species))
		return TRUE
	return istype(recipient.holder, /mob/living/carbon/human/dummy) || recipient.holder == cp13_original_body?.resolve()

///Copies the variables of a dna datum onto another.
/datum/dna/copy_dna(datum/dna/new_dna, transfer_flags = COPY_DNA_SE|COPY_DNA_SPECIES)
	if(!(transfer_flags & COPY_DNA_SPECIES) && new_dna.holder && !istype(new_dna.holder, /mob/living/carbon/human/dummy) && (cp13_synthetic_species(species) || cp13_synthetic_species(new_dna.species)))
		return FALSE
	if(transfer_flags & COPY_DNA_SPECIES)
		if(!cp13_can_copy_species_to(new_dna))
			return FALSE
		if(!new_dna.holder)
			new_dna.cp13_original_body = null
			if(!cp13_species_transform_allowed(species))
				new_dna.cp13_original_body = holder ? WEAKREF(holder) : cp13_original_body
	new_dna.unique_enzymes = unique_enzymes
	new_dna.unique_identity = unique_identity
	new_dna.unique_features = unique_features
	new_dna.features = features.Copy()
	new_dna.real_name = real_name
	new_dna.temporary_mutations = LAZYLISTDUPLICATE(temporary_mutations)
	new_dna.mutation_index = mutation_index
	new_dna.default_mutation_genes = default_mutation_genes
	new_dna.humanoidity = humanoidity
	new_dna.humanoidity_genetic_penalty = humanoidity_genetic_penalty
	new_dna.humanoidity_stabilized_bonus = humanoidity_stabilized_bonus
	new_dna.humanoidity_collapsed = humanoidity_collapsed
	//if the new DNA has a holder, transform them immediately, otherwise save it
	if(new_dna.holder)
		if (iscarbon(new_dna.holder))
			var/mob/living/carbon/as_carbon = new_dna.holder
			as_carbon.set_blood_type(blood_type)
		if(transfer_flags & COPY_DNA_SPECIES)
			new_dna.holder.set_species(species.type, icon_update = FALSE)
	else
		new_dna.blood_type = blood_type
		if(transfer_flags & COPY_DNA_SPECIES)
			new_dna.species = new species.type
	if(transfer_flags & COPY_DNA_MUTATIONS && holder?.can_mutate())
		// Mutations aren't gc managed, but they still aren't templates
		// Let's do a proper copy
		for(var/datum/mutation/mutation in mutations)
			var/list/valid_sources = mutation.sources & GLOB.standard_mutation_sources
			if(!length(valid_sources))
				continue
			new_dna.add_mutation(mutation, valid_sources)

///Adds a mutation to the dna if possible. See defines/dna.dm for all sources.
/datum/dna/add_mutation(mutation_to_add, list/sources)
	if(cp13_synthetic_species(species))
		return
	if(!islist(sources))
		if(!sources)
			CRASH("add_mutation() called without set source(s)")
		sources = list(sources)

	var/datum/mutation/actual_mutation = get_mutation(mutation_to_add)
	var/list/sources_to_add = sources.Copy() //make sure not to modify the original if it's stored in a variable outside this proc
	if(!actual_mutation)
		if(istype(mutation_to_add, /datum/mutation))
			var/datum/mutation/mutation_instance = mutation_to_add
			actual_mutation = mutation_instance.make_copy()
		else
			actual_mutation = new mutation_to_add
		SEND_SIGNAL(holder, COMSIG_CARBON_GAIN_MUTATION, actual_mutation.type, sources_to_add)
	else
		sources_to_add -= actual_mutation.sources
		if(!length(sources_to_add)) //no new sources to add, don't do anything.
			return

	if(!length(actual_mutation.sources))
		if(!actual_mutation.on_acquiring(holder))
			qdel(actual_mutation)
			return
		actual_mutation.setup()

	actual_mutation.sources |= sources

	if(MUTATION_SOURCE_ACTIVATED in sources)
		set_se(1, actual_mutation)

	update_humanoidity()

/datum/dna/remove_mutation(mutation_to_remove, list/sources)
	if(!islist(sources))
		if(!sources)
			CRASH("remove_mutation() called without set source(s)")
		sources = list(sources)

	var/datum/mutation/actual_mutation = get_mutation(mutation_to_remove)

	if(!actual_mutation || !(sources & actual_mutation.sources))
		return

	actual_mutation.sources -= sources

	if(MUTATION_SOURCE_ACTIVATED in sources)
		set_se(0, actual_mutation)

	// Check that it exists first before trying to remove it with mutadone
	if(!length(actual_mutation.sources))
		SEND_SIGNAL(holder, COMSIG_CARBON_LOSE_MUTATION, actual_mutation.type)
		actual_mutation.on_losing(holder)
		qdel(actual_mutation)

	update_humanoidity(FALSE)

/datum/dna/check_mutation(mutation_type)
	return get_mutation(mutation_type)

/datum/dna/remove_all_mutations(sources = GLOB.standard_mutation_sources)
	remove_mutation_group(mutations, sources)
	scrambled = FALSE

/datum/dna/remove_mutation_group(list/group, sources = GLOB.standard_mutation_sources)
	if(!group)
		return
	for(var/mutation in group)
		remove_mutation(mutation, sources)

/datum/dna/generate_unique_identity()
	. = ""
	for(var/block_type in GLOB.dna_identity_blocks)
		var/datum/dna_block/identity/block = GLOB.dna_identity_blocks[block_type]
		. += block.unique_block(holder)

/datum/dna/generate_unique_features()
	. = ""
	for(var/block_type in GLOB.dna_feature_blocks)
		var/datum/dna_block/feature/block = GLOB.dna_feature_blocks[block_type]
		if(isnull(features[block.feature_key]))
			. += random_string(block.block_length, GLOB.hex_characters)
			continue
		. += block.unique_block(holder)

/**
 * Picks what mutations this DNA has innate and generates DNA blocks for them
 *
 * * mutation_blacklist - Optional list of mutation typepaths to exclude from generation.
 */
/datum/dna/generate_dna_blocks(list/mutation_blacklist)
	// Some maplandmark NPCs are constructed before SSatoms loads mutation templates.
	if(!GET_INITIALIZED_MUTATION(/datum/mutation/race))
		return
	var/list/mutations_temp = list() + GLOB.good_mutations + GLOB.bad_mutations + GLOB.not_good_mutations
	if(cyberpunk_genetics_map())
		var/list/catalog = cyberpunk_genetic_catalog()
		mutations_temp = list()
		for(var/mutation_type in catalog)
			if(catalog[mutation_type] != 3 && (catalog[mutation_type] != 1 || cyberpunk_genetic_recipe_only(mutation_type)))
				continue
			var/datum/mutation/definition = GET_INITIALIZED_MUTATION(mutation_type)
			if(definition)
				mutations_temp += definition
	if(species?.inert_mutation)
		var/datum/mutation/inert = GET_INITIALIZED_MUTATION(species.inert_mutation)
		if(inert)
			mutations_temp |= inert
	for(var/mutation_type in mutation_blacklist)
		mutations_temp -= GET_INITIALIZED_MUTATION(mutation_type)
	if(!length(mutations_temp))
		return
	mutation_index.Cut()
	default_mutation_genes.Cut()
	shuffle_inplace(mutations_temp)
	mutation_index[/datum/mutation/race] = create_sequence(/datum/mutation/race, FALSE)
	default_mutation_genes[/datum/mutation/race] = mutation_index[/datum/mutation/race]
	for(var/i in 2 to min(DNA_MUTATION_BLOCKS, length(mutations_temp) + 1))
		var/datum/mutation/M = mutations_temp[i - 1]
		mutation_index[M.type] = create_sequence(M.type, FALSE, M.difficulty)
		default_mutation_genes[M.type] = mutation_index[M.type]
	shuffle_inplace(mutation_index)

//Used to generate original gene sequences for every mutation
/datum/dna/generate_unique_enzymes()
	. = ""
	if(istype(holder))
		real_name = holder.real_name
		. += md5(holder.real_name)
	else
		. += random_string(DNA_UNIQUE_ENZYMES_LEN, GLOB.hex_characters)
	return .

///Setter macro used to modify unique features blocks.
/datum/dna/set_uni_feature_block(blocknum, input)
	var/precesing_blocks = copytext(unique_features, 1, GLOB.total_uf_len_by_block[blocknum])
	var/succeeding_blocks = blocknum < GLOB.total_uf_len_by_block.len ? copytext(unique_features, GLOB.total_uf_len_by_block[blocknum+1]) : ""
	unique_features = precesing_blocks + input + succeeding_blocks

/datum/dna/update_ui_block(blocktype)
	if(isnull(blocktype))
		CRASH("UI block type is null")
	if(!ishuman(holder))
		CRASH("Non-human mobs shouldn't have DNA")
	var/datum/dna_block/identity/block = GLOB.dna_identity_blocks[blocktype]
	unique_identity = block.modified_hash(unique_identity, block.unique_block(holder))

/datum/dna/update_uf_block(blocktype)
	if(!blocktype)
		CRASH("UF block type is null")
	if(!ishuman(holder))
		CRASH("Non-human mobs shouldn't have DNA")
	var/datum/dna_block/feature/block = GLOB.dna_feature_blocks[blocktype]
	unique_features = block.modified_hash(unique_features, block.unique_block(holder))

/**
 * Checks if two DNAs are practically the same by comparing their most defining features
 *
 * Arguments:
 * * target_dna The DNA that we are comparing to
 */
/datum/dna/is_same_as(datum/dna/target_dna)
	if( \
		unique_identity == target_dna.unique_identity \
		&& mutation_index == target_dna.mutation_index \
		&& real_name == target_dna.real_name \
		&& species.type == target_dna.species.type \
		&& compare_list(features, target_dna.features) \
		&& blood_type.type == target_dna.blood_type.type \
	)
		return TRUE

	return FALSE

/datum/dna/proc/get_immunosuppressant_humanoidity_bonus()
	var/datum/reagent/medicine/immunosuppressant/medicine = holder?.reagents?.has_reagent(/datum/reagent/medicine/immunosuppressant, needs_metabolizing = TRUE)
	return medicine ? medicine.active_humanoidity_bonus() : 0

/datum/dna/proc/get_effective_humanoidity(include_immunosuppressant = TRUE)
	var/effective_bonus = humanoidity_stabilized_bonus
	if(include_immunosuppressant)
		effective_bonus += get_immunosuppressant_humanoidity_bonus()
		var/datum/reagent/inverse/cp13_immunosuppressant/inversion = holder?.reagents?.has_reagent(/datum/reagent/inverse/cp13_immunosuppressant, needs_metabolizing = TRUE)
		if(inversion)
			effective_bonus -= (inversion.overdosed ? 12 : 6) * min(inversion.volume, 1)
	var/datum/mutation/biotechcompat/biotech_compatibility = get_mutation(/datum/mutation/biotechcompat)
	if(biotech_compatibility)
		effective_bonus += biotech_compatibility.humanoidity_bonus
	return clamp(humanoidity + effective_bonus, 0, HUMANOIDITY_DEFAULT)

/datum/dna/proc/get_humanoidity_chromity_multiplier(include_immunosuppressant = TRUE)
	var/effective_humanoidity = get_effective_humanoidity(include_immunosuppressant)
	if(effective_humanoidity >= HUMANOIDITY_CHROMITY_START)
		return 1
	if(effective_humanoidity <= HUMANOIDITY_CHROMITY_ZERO)
		return 0
	return (effective_humanoidity - HUMANOIDITY_CHROMITY_ZERO) / (HUMANOIDITY_CHROMITY_START - HUMANOIDITY_CHROMITY_ZERO)

/datum/dna/proc/adjust_humanoidity_stabilized_bonus(amount)
	var/old_bonus = humanoidity_stabilized_bonus
	humanoidity_stabilized_bonus = clamp(humanoidity_stabilized_bonus + amount, 0, HUMANOIDITY_DEFAULT)
	if(holder && old_bonus != humanoidity_stabilized_bonus)
		update_humanoidity(FALSE)
	return humanoidity_stabilized_bonus - old_bonus

/datum/dna/proc/process_humanoidity_stabilization(seconds_per_tick)
	if(humanoidity_stabilized_bonus <= 0)
		return
	if(holder?.reagents?.has_reagent(/datum/reagent/medicine/immunosuppressant, needs_metabolizing = TRUE))
		return
	adjust_humanoidity_stabilized_bonus(-10 * seconds_per_tick)

/datum/dna/proc/adjust_humanoidity_genetic_penalty(amount, alert = TRUE)
	if(cp13_synthetic_species(species))
		return humanoidity
	humanoidity_genetic_penalty = max(0, humanoidity_genetic_penalty + amount)
	return update_humanoidity(alert)

/// A sequencing target must be the exact species used by a permitted mutatoxin.
/proc/cp13_genome_species()
	var/static/list/labels = list()
	if(!length(labels))
		var/list/catalog = cp13_mutatoxin_catalog()
		for(var/label in catalog)
			var/datum/reagent/mutationtoxin/toxin = catalog[label]
			var/datum/species/species_type = initial(toxin.race)
			labels[species_type] = label
	return labels

/obj/item/organ/proc/cp13_foreign_graft(native_id)
	if(!cp13_donor_species || cp13_donor_species == native_id || cp13_parent || !IS_ORGANIC_ORGAN(src) || is_implant())
		return FALSE
	var/donor = GLOB.species_list[cp13_donor_species]
	return donor && !cp13_synthetic_species(donor) && !cp13_synthetic_species(GLOB.species_list[native_id])

/// Charge each physical graft once, irrespective of the number of functions
/// it supplies. These points never alter the sequencer's donor percentages.
/obj/item/organ/proc/cp13_graft_load(native_id)
	if(!cp13_foreign_graft(native_id))
		return 0
	if(length(cp13_functions) && (slot == ORGAN_SLOT_BRAIN || slot == ORGAN_SLOT_HEART))
		return 15
	switch(slot)
		if(ORGAN_SLOT_EARS, ORGAN_SLOT_EYES, ORGAN_SLOT_TONGUE, ORGAN_SLOT_VOICE, "cp13_nose", "cp13_olfactory")
			return 2
		if(ORGAN_SLOT_EXTERNAL_TAIL, "cp13_claws", "cp13_throat", "cp13_molt", "cp13_silk", "cp13_breath", "cp13_spinner", "cp13_bladder", "cp13_blade_left", "cp13_blade_right", "cp13_hive")
			return 4
		if(ORGAN_SLOT_SPINE, ORGAN_SLOT_EXTERNAL_WINGS, "cp13_muscles", "cp13_bones", "cp13_shoulders", "cp13_flexors")
			return 6
		if(ORGAN_SLOT_HEART, ORGAN_SLOT_LIVER, ORGAN_SLOT_STOMACH, ORGAN_SLOT_LUNGS, ORGAN_SLOT_BRAIN, "cp13_tail_heart")
			return 8
		if(ORGAN_SLOT_SKIN)
			return 10
	return 0

/// The unassigned 20% is always the host. Missing organs and chrome supply no donor DNA.
/obj/item/organ/proc/cp13_foreign_share(native_id)
	if(!cp13_foreign_graft(native_id))
		return 0
	var/static/list/weights = list(
		ORGAN_SLOT_SKIN = 25,
		ORGAN_SLOT_HEART = 15,
		ORGAN_SLOT_LUNGS = 15,
		ORGAN_SLOT_LIVER = 10,
		ORGAN_SLOT_STOMACH = 10,
		ORGAN_SLOT_EYES = 5,
	)
	var/share = weights[slot] || 0
	for(var/key in cp13_functions)
		share += weights[key] || 0
	return share

/datum/dna/proc/cp13_genome_mix()
	var/list/mix = list()
	if(cp13_synthetic_species(species))
		return mix
	mix[species.id] = 100
	var/mob/living/carbon/patient = holder
	for(var/obj/item/organ/graft as anything in patient.organs)
		if(!graft.cp13_donor_species)
			continue
		var/share = graft.cp13_foreign_share(species.id)
		if(share)
			mix[species.id] -= share
			mix[graft.cp13_donor_species] += share
	return mix

/datum/dna/proc/update_humanoidity(alert = TRUE)
	var/old_humanoidity = humanoidity
	var/mutation_penalty = 0
	for(var/datum/mutation/mutation in mutations)
		if(istype(mutation, /datum/mutation/race))
			continue
		if(!(mutation.sources & GLOB.standard_mutation_sources))
			continue
		mutation_penalty += max(1, abs(mutation.instability) * GET_MUTATION_STABILIZER(mutation))
	var/infusion_penalty = 0
	var/mob/living/carbon/patient = holder
	if(istype(patient))
		for(var/obj/item/organ/organ as anything in patient.organs)
			infusion_penalty += organ.cyberpunk_infusion_humanoidity_cost
			if(organ.cp13_donor_species && species && cyberpunk_genetics_map())
				infusion_penalty += organ.cp13_foreign_share(species.id) / 5 + organ.cp13_graft_load(species.id)
	var/genetic_stress = species ? species.cyberpunk_genetic_stress : 1
	if(istype(patient) && patient.cp13_has(ORGAN_SLOT_LIVER, /obj/item/organ/liver/cp13_crop))
		genetic_stress *= 1.25
	humanoidity = clamp(HUMANOIDITY_DEFAULT - (humanoidity_genetic_penalty + mutation_penalty) * genetic_stress - infusion_penalty, 0, HUMANOIDITY_DEFAULT)
	if(holder && alert && humanoidity < old_humanoidity)
		to_chat(holder, span_warning("Your body feels less human."))
	if(holder && humanoidity <= 0)
		holder.apply_status_effect(/datum/status_effect/dna_melt)
	if(holder && get_effective_humanoidity() <= HUMANOIDITY_COLLAPSE_THRESHOLD && !humanoidity_collapsed && ishuman(holder))
		var/mob/living/carbon/human/human_holder = holder
		humanoidity_collapsed = TRUE
		human_holder.cy_check_humanoidity_collapse()
	return humanoidity

/// Updates the UI, UE, and UF of the DNA according to the features, appearance, name, etc. of the DNA / holder.
/datum/dna/update_dna_identity()
	if(!holder.has_dna())
		return
	unique_identity = generate_unique_identity()
	unique_enzymes = generate_unique_enzymes()
	unique_features = generate_unique_features()

/**
 * Sets up DNA codes and initializes some features.
 *
 * * newblood_type - Optional, the blood type to set the DNA to
 * * create_mutation_blocks - If true, generate_dna_blocks is called, which is used to set up mutation blocks (what a mob can naturally mutate).
 * * randomize_features - If true, all entries in the features list will be randomized.
 */
/datum/dna/initialize_dna(newblood_type = random_human_blood_type(), create_mutation_blocks = TRUE, randomize_features = TRUE)
	if(newblood_type)
		blood_type = newblood_type
	if(create_mutation_blocks) //I hate this
		generate_dna_blocks(mutation_blacklist = list(/datum/mutation/headless))
	if(randomize_features)
		for(var/species_type in GLOB.species_prototypes)
			var/list/new_features = GLOB.species_prototypes[species_type].randomize_features()
			for(var/feature in new_features)
				features[feature] = new_features[feature]

		features[FEATURE_MUTANT_COLOR] = "#[random_color()]"

	update_dna_identity()

/datum/dna/stored //subtype used by brain mob's stored_dna and the crew manifest

/datum/dna/stored/add_mutation(mutation_name, list/sources) //no mutation changes on stored dna.
	return

/datum/dna/stored/remove_mutation(mutation_name, list/sources)
	return

/datum/dna/stored/check_mutation(mutation_name)
	return

/datum/dna/stored/remove_all_mutations(list/classes, list/sources)
	return

/datum/dna/stored/remove_mutation_group(list/group)
	return

/////////////////////////// DNA MOB-PROCS //////////////////////

/mob/set_species(datum/species/mrace, icon_update = 1)
	return

/mob/living/brain/set_species(datum/species/mrace, icon_update = 1)
	if(mrace)
		if(ispath(mrace))
			stored_dna.species = new mrace()
		else
			stored_dna.species = mrace //not calling any species update procs since we're a brain, not a monkey/human


/mob/living/carbon/set_species(datum/species/mrace, icon_update = TRUE, pref_load = FALSE, replace_missing = TRUE)
	if(QDELETED(src))
		CRASH("You're trying to change your species post deletion, this is a recipe for madness")
	if(isnull(mrace))
		CRASH("set_species called without a species to set to")
	if(!has_dna())
		return

	// Spawning a chosen chassis and rendering a preview are not conversions.
	if(!pref_load && dna.species?.properly_gained && !istype(src, /mob/living/carbon/human/dummy) && (cp13_synthetic_species(dna.species) || cp13_synthetic_species(mrace)))
		return FALSE
	var/datum/species/new_race
	if(ispath(mrace))
		new_race = new mrace
	else if(istype(mrace))
		if(QDELING(mrace))
			CRASH("someone is calling set_species() and is passing it a qdeling species datum, this is VERY bad, stop it")
		new_race = mrace
	else
		CRASH("set_species called with an invalid mrace [mrace]")

	// A foreign graft is kept during organ regeneration. Reject incompatible
	// layouts before losing the original brain to a failed compound insertion.
	if(!pref_load && dna.species?.properly_gained && !istype(src, /mob/living/carbon/human/dummy) && new_race.type != dna.species.type)
		var/list/layout = new_race.cp13_layout()
		for(var/key in layout)
			if(!isnull(layout[key]))
				continue
			var/obj/item/organ/occupied = get_organ_slot(key)
			if(!occupied || occupied.cp13_parent || (occupied.type == dna.species.get_mutant_organ_type_for_slot(key) && !(occupied.organ_flags & ORGAN_UNREMOVABLE)))
				continue
			to_chat(src, span_warning("Смена вида невозможна. Сначала извлеките несовместимый орган — [occupied]."))
			if(ispath(mrace))
				qdel(new_race)
			return FALSE

	death_sound = new_race.death_sound

	var/datum/species/old_species = dna.species
	dna.species = new_race

	if (old_species.properly_gained)
		old_species.on_species_loss(src, new_race, pref_load)

	dna.species.on_species_gain(src, old_species, pref_load, icon_update, replace_missing)
	if(cp13_synthetic_species(new_race))
		add_traits(list(TRAIT_GENELESS, TRAIT_RADIMMUNE, TRAIT_NO_DNA_COPY, TRAIT_NO_DNA_SCRAMBLE), "cp13_chassis")
		dna.humanoidity_genetic_penalty = 0
	else if(cp13_synthetic_species(old_species))
		remove_traits(list(TRAIT_GENELESS, TRAIT_RADIMMUNE, TRAIT_NO_DNA_COPY, TRAIT_NO_DNA_SCRAMBLE), "cp13_chassis")
	if(old_species.cyberpunk_genetic_stress != new_race.cyberpunk_genetic_stress || (old_species.id != new_race.id && !pref_load && cyberpunk_genetics_map()))
		dna.update_humanoidity(alert = FALSE)
	log_mob_tag("TAG: [tag] SPECIES: [key_name(src)] \[[mrace]\]")

/mob/living/carbon/human/set_species(datum/species/mrace, icon_update = TRUE, pref_load = FALSE, replace_missing = TRUE)
	var/old_sprite_width = dna?.species?.cyberpunk_sprite_width || 1
	var/old_sprite_height = dna?.species?.cyberpunk_sprite_height || 1
	..()
	if(dna.species.cyberpunk_sprite_width != old_sprite_width || dna.species.cyberpunk_sprite_height != old_sprite_height)
		apply_preference_sprite_scale()
	if(icon_update)
		update_body(is_creating = TRUE)
		update_appearance(UPDATE_OVERLAYS)// no lizard with human hulk overlay please.

/mob/has_dna()
	return

/mob/living/carbon/has_dna()
	return dna

/// Returns TRUE if the mob is allowed to mutate via its DNA, or FALSE if otherwise.
/// Only an organic Carbon with valid DNA may mutate; not robots, AIs, aliens, Ians, or other mobs.
/mob/can_mutate()
	return FALSE

/mob/living/carbon/can_mutate()
	if(!(mob_biotypes & MOB_ORGANIC) || cp13_synthetic_species(dna?.species))
		return FALSE
	if(has_dna() && !HAS_TRAIT(src, TRAIT_GENELESS) && !HAS_TRAIT(src, TRAIT_BADDNA))
		return TRUE

/// Sets the DNA of the mob to the given DNA.
/mob/living/carbon/human/hardset_dna(unique_identity, list/mutation_index, list/default_mutation_genes, newreal_name, newblood_type, datum/species/mrace, newfeatures, list/mutations, force_transfer_mutations)
	if(!istype(src, /mob/living/carbon/human/dummy) && (cp13_synthetic_species(dna?.species) || cp13_synthetic_species(mrace)))
		return FALSE
	if(newfeatures)
		dna.features = newfeatures
		dna.generate_unique_features()

	if(mrace)
		var/datum/species/newrace = new mrace.type
		newrace.copy_properties_from(mrace)
		set_species(newrace, icon_update=0)

	if(newreal_name)
		dna.real_name = newreal_name
		dna.generate_unique_enzymes()

	if(newblood_type)
		set_blood_type(newblood_type)

	if(unique_identity)
		dna.unique_identity = unique_identity
		updateappearance(icon_update = 0)

	if(LAZYLEN(mutation_index))
		dna.mutation_index = mutation_index.Copy()
		if(LAZYLEN(default_mutation_genes))
			dna.default_mutation_genes = default_mutation_genes.Copy()
		else
			dna.default_mutation_genes = mutation_index.Copy()
		domutcheck()

	if(mrace || newfeatures || unique_identity)
		update_body(is_creating = TRUE)
		update_appearance(UPDATE_OVERLAYS)

	if(LAZYLEN(mutations) && force_transfer_mutations && can_mutate())
		for(var/datum/mutation/mutation as anything in mutations)
			var/list/allowed_sources = mutation.sources & GLOB.standard_mutation_sources
			if(allowed_sources)
				dna.add_mutation(mutation, allowed_sources)

/mob/living/carbon/create_dna()
	dna = new /datum/dna(src)
	if(!dna.species)
		var/rando_race = pick(get_selectable_species())
		dna.species = new rando_race()

//proc used to update the mob's appearance after its dna UI has been changed
//2025: Im unsure if dna is meant to be living, carbon, or human level.. there's contradicting stuff and bugfixes going back 8 years
//If youre reading this, and you know for sure, update this, or maybe remove the carbon part entirely
/mob/living/carbon/updateappearance(icon_update = TRUE, mutcolor_update = FALSE, mutations_overlay_update = FALSE)
	if(!has_dna())
		return

/mob/living/carbon/human/updateappearance(icon_update = TRUE, mutcolor_update = FALSE, mutations_overlay_update = FALSE)
	. = ..()
	for(var/block_type in GLOB.dna_identity_blocks)
		var/datum/dna_block/identity/block_to_apply = GLOB.dna_identity_blocks[block_type]
		block_to_apply.apply_to_mob(src, dna.unique_identity)

	for(var/block_type in GLOB.dna_feature_blocks)
		var/datum/dna_block/feature/block_to_apply = GLOB.dna_feature_blocks[block_type]
		if(dna.features[block_to_apply.feature_key])
			block_to_apply.apply_to_mob(src, dna.unique_features)

	for(var/obj/item/organ/organ in organs)
		organ.mutate_feature(dna.unique_features, src)

	if(icon_update)
		update_body(is_creating = mutcolor_update)
	if(mutations_overlay_update)
		update_appearance(UPDATE_OVERLAYS)

/mob/domutcheck()
	return

/mob/living/carbon/domutcheck()
	if(!has_dna())
		return

	for(var/mutation in dna.mutation_index)
		dna.check_block(mutation)

	update_appearance(UPDATE_OVERLAYS)

/datum/dna/check_block(mutation_path)
	var/datum/mutation/mutation = get_mutation(mutation_path)
	if(check_block_string(mutation_path))
		if(!mutation)
			add_mutation(mutation_path, MUTATION_SOURCE_ACTIVATED)
		return
	if(MUTATION_SOURCE_ACTIVATED in mutation?.sources)
		remove_mutation(mutation, MUTATION_SOURCE_ACTIVATED)

//Return the active mutation of a type if there is one
/datum/dna/get_mutation(mutation_path)
	if(istype(mutation_path, /datum/mutation))
		var/datum/mutation/mutation = mutation_path
		mutation_path = mutation.type
	for(var/datum/mutation/mutation as anything in mutations)
		if(mutation.type == mutation_path)
			return mutation
	return null

/datum/dna/check_block_string(mutation)
	if((LAZYLEN(mutation_index) > DNA_MUTATION_BLOCKS) || !(mutation in mutation_index))
		return FALSE
	return is_gene_active(mutation)

/datum/dna/is_gene_active(mutation)
	return (mutation_index[mutation] == GET_SEQUENCE(mutation))

/datum/dna/set_se(on=TRUE, datum/mutation/HM)
	if(cp13_synthetic_species(species))
		return FALSE
	if(!HM || !(HM.type in mutation_index) || (LAZYLEN(mutation_index) < DNA_MUTATION_BLOCKS))
		return
	. = TRUE
	if(on)
		mutation_index[HM.type] = GET_SEQUENCE(HM.type)
		default_mutation_genes[HM.type] = mutation_index[HM.type]
	else if(GET_SEQUENCE(HM.type) == mutation_index[HM.type])
		mutation_index[HM.type] = create_sequence(HM.type, FALSE, HM.difficulty)
		default_mutation_genes[HM.type] = mutation_index[HM.type]


/datum/dna/activate_mutation(mutation) //note that this returns a boolean and not a new mob
	if(cp13_synthetic_species(species))
		return FALSE
	if(!mutation)
		return FALSE
	var/mutation_type = mutation
	if(istype(mutation, /datum/mutation))
		var/datum/mutation/instance = mutation
		mutation_type = instance.type
	if(!mutation_in_sequence(mutation_type)) //can't activate what we don't have, use add_mutation
		return FALSE
	add_mutation(mutation, MUTATION_SOURCE_ACTIVATED)
	return TRUE

/////////////////////////// DNA HELPER-PROCS //////////////////////////////

/datum/dna/mutation_in_sequence(mutation)
	if(!mutation)
		return
	if(istype(mutation, /datum/mutation))
		var/datum/mutation/HM = mutation
		if(HM.type in mutation_index)
			return TRUE
	else if(mutation in mutation_index)
		return TRUE


/mob/living/carbon/random_mutate(list/candidates)
	if(!has_dna())
		CRASH("[src] does not have DNA")
	var/mutation = pick(candidates)
	. = dna.add_mutation(mutation, MUTATION_SOURCE_MUTATOR)

///Returns a random mutation typepath based on the given arguments. By default, all available mutations in the dna sequence but the monkey one.
/mob/living/carbon/get_random_mutation_path(quality = POSITIVE|NEGATIVE|MINOR_NEGATIVE, scrambled = TRUE, sequence = TRUE, list/excluded_mutations = list(/datum/mutation/race))
	if(!has_dna() || cp13_synthetic_species(dna.species))
		return null
	var/list/mutations = list()
	if(quality & POSITIVE)
		mutations += GLOB.good_mutations
	if(quality & NEGATIVE)
		mutations += GLOB.bad_mutations
	if(quality & MINOR_NEGATIVE)
		mutations += GLOB.not_good_mutations
	var/list/possible = list()
	for(var/datum/mutation/mutation in mutations)
		if((!sequence || dna.mutation_in_sequence(mutation.type)) && !dna.get_mutation(mutation.type))
			possible += mutation.type
	possible -= excluded_mutations
	return length(possible) ? pick(possible) : null //prevent runtimes from picking null

///Gives the mob a random mutation based on the given arguments.
/mob/living/carbon/easy_random_mutate(quality = POSITIVE|NEGATIVE|MINOR_NEGATIVE, scrambled = TRUE, sequence = TRUE, list/excluded_mutations = list(/datum/mutation/race))
	var/mutation_path = get_random_mutation_path(quality, scrambled, sequence, excluded_mutations)
	if(!mutation_path)
		return
	dna.add_mutation(mutation_path, MUTATION_SOURCE_ACTIVATED)
	if(!scrambled)
		return
	var/datum/mutation/mutation = dna.get_mutation(mutation_path)
	if(mutation)
		mutation.scrambled = FALSE	//set to FALSE to allow easy_random_mutate obtained genes to be saved in DNA consoles

/mob/living/carbon/random_mutate_unique_identity()
	if(cp13_synthetic_species(dna?.species))
		return
	if(!has_dna())
		CRASH("[src] does not have DNA")
	var/mutblock_path = pick(GLOB.dna_identity_blocks)
	var/datum/dna_block/identity/mutblock = GLOB.dna_identity_blocks[mutblock_path]
	dna.unique_identity = mutblock.modified_hash(dna.unique_identity, random_string(mutblock.block_length, GLOB.hex_characters))
	updateappearance(mutations_overlay_update = TRUE)

/mob/living/carbon/random_mutate_unique_features()
	if(cp13_synthetic_species(dna?.species))
		return
	if(!has_dna())
		CRASH("[src] does not have DNA")
	var/mutblock_path = pick(GLOB.dna_feature_blocks)
	var/datum/dna_block/feature/mutblock = GLOB.dna_feature_blocks[mutblock_path]
	dna.unique_features = mutblock.modified_hash(dna.unique_features, random_string(mutblock.block_length, GLOB.hex_characters))
	updateappearance(mutcolor_update = TRUE, mutations_overlay_update = TRUE)

/mob/living/carbon/clean_dna()
	if(!has_dna())
		CRASH("[src] does not have DNA")
	dna.remove_all_mutations()

/mob/living/carbon/clean_random_mutate(list/candidates, difficulty = 2)
	clean_dna()
	random_mutate(candidates, difficulty)

/mob/living/carbon/human/something_horrible(ignore_humanoidity)
	if(!has_dna()) //shouldn't ever happen anyway so it's just in really weird cases
		return
	var/humanoidity_deficit = HUMANOIDITY_DEFAULT - dna.get_effective_humanoidity()
	if(!ignore_humanoidity && (humanoidity_deficit < HUMANOIDITY_DEFAULT))
		return
	dna.remove_all_mutations()
	dna.update_humanoidity(FALSE)

	var/nonfatal = prob(max(70 - humanoidity_deficit, 0))

	if(!dna.nonfatal_meltdowns.len)
		for(var/datum/instability_meltdown/meltdown_type as anything in typecacheof(/datum/instability_meltdown, ignore_root_path = TRUE))
			if(initial(meltdown_type.abstract_type) == meltdown_type)
				continue

			if (initial(meltdown_type.fatal))
				dna.fatal_meltdowns[meltdown_type] = initial(meltdown_type.meltdown_weight)
				continue

			dna.nonfatal_meltdowns[meltdown_type] = initial(meltdown_type.meltdown_weight)

	var/picked_type = pick_weight(nonfatal ? dna.nonfatal_meltdowns : dna.fatal_meltdowns)
	var/datum/instability_meltdown/meltdown = new picked_type
	meltdown.meltdown(src)

/mob/living/carbon/human/something_horrible_mindmelt()
	if(!is_blind())
		var/obj/item/organ/eyes/eyes = locate(/obj/item/organ/eyes) in organs
		if(!eyes)
			return
		eyes.Remove(src)
		qdel(eyes)
		visible_message(span_notice("[src] looks up and their eyes melt away!"), span_userdanger("I understand now."))
		addtimer(CALLBACK(src, PROC_REF(adjust_organ_loss), ORGAN_SLOT_BRAIN, 200), 2 SECONDS)
