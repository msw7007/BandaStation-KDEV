///Check that input types that aren't living mobs have the TRAIT_VALID_DNA_INFUSION trait
/datum/unit_test/valid_dna_infusion

/datum/unit_test/valid_dna_infusion/Run()
	for(var/datum/infuser_entry/infuser_entry as anything in assoc_to_values(GLOB.infuser_entries))
		for(var/datum/input_type as anything in infuser_entry.input_obj_or_mob)
			if(ispath(input_type, /mob/living))
				continue
			if(input_type == input_type::abstract_type)
				input_type = pick(subtypesof(input_type))

			var/atom/movable/movable = allocate(input_type)
			if(!HAS_TRAIT(movable, TRAIT_VALID_DNA_INFUSION))
				//TEST_FAIL() doesn't early return the unit test so we can keep checking.
				TEST_FAIL("[input_type] is in the 'input_obj_or_mob' list for [infuser_entry.type] but doesn't have TRAIT_VALID_DNA_INFUSION.")

/// Checks that all "organ_set_bonus" status effects have unique "id" vars.
/// Required to ensure that the status effects are treated as "unique".
/datum/unit_test/organ_set_bonus_id

/datum/unit_test/organ_set_bonus_id/Run()
	var/list/bonus_effects = typesof(/datum/status_effect/organ_set_bonus)
	var/list/existing_ids = list()
	for(var/datum/status_effect/organ_set_bonus/bonus_effect as anything in bonus_effects)
		var/effect_id = initial(bonus_effect.id)
		TEST_ASSERT(!(effect_id in existing_ids), "The ID of [bonus_effect] was duplicated in another status effect.")
		existing_ids += effect_id

/// Checks that all implantable DNA Infuser organs are set up correctly and without error.
/// Tests the "organ set bonus" Elements and Status Effects, which are for the DNA Infuser.
/// This test ensures that the "organ_set_bonus" status effects activate and deactivate when expected.
/datum/unit_test/organ_set_bonus_sanity

/datum/unit_test/organ_set_bonus_sanity/Run()
	/// List of infuser_entry typepaths which contain species-changing organs.
	/// Species change swaps out all the organs, making test_organ un-usable after insertion.
	var/list/species_changing_entries = typecacheof(list(
		/datum/infuser_entry/fly,
	))
	// Fetch the globally instantiated DNA Infuser entries.
	for(var/datum/infuser_entry/infuser_entry as anything in assoc_to_values(GLOB.infuser_entries))
		var/output_organs = infuser_entry.output_organs
		var/mob/living/carbon/human/lab_rat = allocate(/mob/living/carbon/human/consistent)
		var/list/obj/item/organ/inserted_organs = list()

		// Attempt to insert entire list of mutant organs for the given infusion_entry.
		for(var/obj/item/organ/organ as anything in output_organs)
			organ = new organ()
			organ.Insert(lab_rat, special = TRUE, movement_flags = DELETE_IF_REPLACED)
			inserted_organs += organ

		// Search for added Status Effect.
		var/datum/status_effect/organ_set_bonus/added_status
		if(!infuser_entry.unreachable_effect)
			added_status = locate(/datum/status_effect/organ_set_bonus) in lab_rat.status_effects

		// If threshold_desc is filled-in, it implies the organ_set_bonus Status Effect should be activated.
		// Without it, we'll assume there isn't a Status Effect to look for.
		var/has_threshold = (infuser_entry.threshold_desc != DNA_INFUSION_NO_THRESHOLD)
		// How many organs the Status Effect requires to be inserted before it will activate.
		var/total_organs_needed = added_status?.organs_needed || 0
		// How many organs are available from the infuser entry.
		var/total_organs = length(infuser_entry.output_organs)
		// Quantity of successfully inserted organs.
		var/total_inserted = length(inserted_organs)

		// If Status Effect exists, ensure it has a matching threshold description and vice versa.
		// Otherwise, ensure both are falsy.
		TEST_ASSERT((added_status && has_threshold) || (!added_status && !has_threshold), "The threshold_desc variable for `[infuser_entry.type]` was an empty string when a description was expected.")

		if(has_threshold)
			TEST_ASSERT(added_status, "The `/datum/status_effect/organ_set_bonus` for `[infuser_entry.type]` was not added to the mob when expected.")
			TEST_ASSERT(total_organs_needed, "The `needed_organs` variable for `[added_status.type]` should be a positive number.")
			TEST_ASSERT(total_organs_needed <= total_organs, "The `output_organs` list for `[infuser_entry.type]` had a length of `[length(infuser_entry.output_organs)]` when a minimum of at least [total_organs_needed] organs was specified in `[added_status.type]`.")
			TEST_ASSERT(added_status.bonus_active, "The `[added_status.type]` bonus was not activated after inserting [total_inserted] of the [total_organs_needed] required organs in the mob, when it was expected.")

		// Nothing to do.
		if(total_inserted == 0)
			continue

		// Bonus of the Fly mutation swaps out all the organs, making it rather permanent.
		// As a result, the inserted_organs list is un-usable by this point.
		if(species_changing_entries[infuser_entry.type])
			continue

		// Remove all the organs which were just added.
		for(var/obj/item/organ/test_organ as anything in inserted_organs)
			test_organ.Remove(lab_rat, special = TRUE)

		var/datum/status_effect/organ_set_bonus/removed_status = (locate(/datum/status_effect/organ_set_bonus) in lab_rat.status_effects)

		// Search for added Status Effect.
		TEST_ASSERT(!removed_status || !added_status.bonus_active, "The `[added_status.type]` bonus was not deactivated after removing [total_inserted] of the [total_organs_needed] required organs from the mob, when it was expected.")


/datum/unit_test/cp13_cytology_inheritance
/datum/unit_test/cp13_cytology_inheritance/Run()
	var/turf/bench = run_loc_floor_bottom_left
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, bench)
	var/obj/item/petri_dish/dish = allocate(/obj/item/petri_dish, bench)
	var/obj/item/biogenic_sample/snail_sample = allocate(/obj/item/biogenic_sample, operator)
	var/obj/item/biogenic_sample/lizard_sample = allocate(/obj/item/biogenic_sample, operator)
	snail_sample.biogenic_genome = allocate(/datum/biogenic_genome, /mob/living/basic/snail, list("A+", "A+", "B+", "B+"))
	lizard_sample.biogenic_genome = allocate(/datum/biogenic_genome, /mob/living/basic/lizard, list("C+", "C+", "D0", "D0"))

	TEST_ASSERT_EQUAL(dish.item_interaction(operator, snail_sample, list()), ITEM_INTERACT_SUCCESS, "Could not place the first culture")
	TEST_ASSERT_EQUAL(dish.item_interaction(operator, lizard_sample, list()), ITEM_INTERACT_SUCCESS, "Could not cross the second culture")
	TEST_ASSERT_NULL(snail_sample.biogenic_genome, "First cartridge was not cleared")
	TEST_ASSERT_NULL(lizard_sample.biogenic_genome, "Second cartridge was not cleared")
	var/datum/micro_organism/cell_line/biogenic/dish_culture = dish.sample.get_biogenic_culture()
	TEST_ASSERT(dish_culture.crossed, "Cross was not recorded")
	TEST_ASSERT_EQUAL(dish_culture.genome.describe(), "A+ / C+ · B+ / D0", "Hybrid alleles do not match both parents")
	TEST_ASSERT_EQUAL(dish_culture.genome.form_type, /mob/living/basic/snail, "The dish changed form before growth")

	var/obj/machinery/vatgrower/vat = allocate(/obj/machinery/vatgrower, bench)
	TEST_ASSERT_EQUAL(vat.deposit_sample(operator, dish), ITEM_INTERACT_SUCCESS, "Could not place the hybrid in the vat")
	var/datum/micro_organism/cell_line/biogenic/vat_culture = vat.biological_sample.get_biogenic_culture()
	TEST_ASSERT_NOTEQUAL(vat_culture.genome, dish_culture.genome, "Vat and dish share a mutable genome")
	vat.reagents.add_reagent(/datum/reagent/consumable/nutriment/protein, 5)
	vat.reagents.add_reagent(/datum/reagent/consumable/liquidgibs, 5)
	vat_culture.growth = 99.9
	TEST_ASSERT(vat_culture.handle_growth(vat), "Hybrid culture could not complete growth")
	var/mob/living/basic/snail/biogenic_turbo/turbo = locate() in bench
	TEST_ASSERT_NOTNULL(turbo, "Three positive alleles in the snail line did not produce a turbo snail")
	allocated += turbo
	TEST_ASSERT_NULL(vat.biological_sample, "The completed single growth cycle left a sample in the vat")
	TEST_ASSERT_EQUAL(turbo.biogenic_genome.describe(), dish_culture.genome.describe(), "Vat offspring lost inherited alleles")
	TEST_ASSERT(/mob/living/basic/lizard in turbo.biogenic_genome.lineage, "Vat offspring lost the other parent's lineage")

	var/datum/biogenic_genome/second_generation = turbo.biogenic_genome.cross_with(turbo.biogenic_genome, /mob/living/basic/snail)
	var/atom/movable/child = second_generation.spawn_organism(bench)
	allocated += child
	TEST_ASSERT(istype(child, /mob/living/basic/snail/biogenic_turbo), "Hybrid parents cannot pass on the selected form")
	TEST_ASSERT(/mob/living/basic/lizard in child.biogenic_genome.lineage, "Second generation lost its ancestry")

	var/datum/biogenic_genome/slime_genome = allocate(/datum/biogenic_genome, /mob/living/basic/slime, list("I-", "J-", "K-", "L+"))
	TEST_ASSERT_EQUAL(slime_genome.get_cytology_form(), /mob/living/basic/slime/biogenic_unstable, "Three negative alleles did not produce an unstable slime")
	var/datum/biogenic_genome/cat_genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("I-", "J-", "K-", "L+"))
	TEST_ASSERT_EQUAL(cat_genome.get_cytology_form(), /mob/living/basic/pet/cat, "A cat wrongly qualified for the slime form")
	var/datum/biogenic_genome/ordinary_snail = allocate(/datum/biogenic_genome, /mob/living/basic/snail, list("A+", "B+", "C0", "D-"))
	TEST_ASSERT_EQUAL(ordinary_snail.get_cytology_form(), /mob/living/basic/snail, "Two positive alleles qualified for the turbo form")

/datum/unit_test/cp13_lavaland_biogenics
/datum/unit_test/cp13_lavaland_biogenics/Run()
	var/list/fauna = list(
		/mob/living/basic/mining/goliath,
		/mob/living/basic/mining/watcher,
		/mob/living/basic/mining/basilisk,
		/mob/living/basic/mining/hivelord,
		/mob/living/basic/mining/legion,
		/mob/living/basic/mining/legion_brood,
		/mob/living/basic/mining/lobstrosity/lava,
		/mob/living/basic/mining/bileworm,
		/mob/living/basic/mining/brimdemon,
		/mob/living/basic/mining/goldgrub,
		/mob/living/basic/mining/gutlunch,
		/mob/living/basic/mining/mook,
		/mob/living/basic/raptor,
	)
	for(var/mob_type in fauna)
		var/mob/living/basic/donor = allocate(mob_type, run_loc_floor_bottom_left)
		var/datum/biogenic_genome/genome = donor.get_biogenic_genome()
		TEST_ASSERT_NOTNULL(genome, "[mob_type] could not supply a genome")
		var/datum/micro_organism/cell_line/biogenic/culture = allocate(/datum/micro_organism/cell_line/biogenic)
		culture.set_genome(genome.copy_genome())
		var/atom/movable/offspring = culture.spawn_result(run_loc_floor_bottom_left)
		allocated += offspring
		TEST_ASSERT_EQUAL(offspring.type, mob_type, "Cytology replaced the base form of [mob_type]")
		TEST_ASSERT_EQUAL(offspring.biogenic_genome.describe(), genome.describe(), "[mob_type] lost its DNA during growth")
		if(istype(offspring, /mob/living/basic/mining/legion))
			var/mob/living/basic/mining/legion/legion = offspring
			TEST_ASSERT_EQUAL(legion.corpse_type, /obj/effect/mob_spawn/corpse/human/legioninfested/skeleton/charred, "Grown legion retained wild host loot")
		qdel(offspring)
		qdel(donor)

	for(var/boss_type in list(/mob/living/basic/mining/legion/large, /mob/living/basic/mining/tendril, /mob/living/simple_animal/hostile/megafauna/dragon))
		var/mob/living/boss = allocate(boss_type, run_loc_floor_bottom_left)
		TEST_ASSERT_NULL(boss.get_biogenic_genome(), "Boss or spawner [boss_type] was sampleable")
		qdel(boss)

#ifdef CP13_GENETICS_TESTS
/datum/unit_test/cp13_biogenic_inheritance
/datum/unit_test/cp13_biogenic_inheritance/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/adjacent = get_step(start, EAST)
	var/turf/away = get_step(adjacent, EAST)
	var/mob/living/basic/pet/cat/first = allocate(/mob/living/basic/pet/cat, start)
	var/mob/living/basic/pet/cat/second = allocate(/mob/living/basic/pet/cat, adjacent)
	TEST_ASSERT(first.get_biogenic_genome(), "Organic test cat rejected")
	TEST_ASSERT_EQUAL(length(first.biogenic_genome.alleles), 4, "Expected two pairs")
	for(var/allele in first.biogenic_genome.alleles)
		TEST_ASSERT(findtextEx("ABCDEFGH", copytext(allele, 1, 2)), "Cat allele out of range: [allele]")
	var/obj/item/fish/fish = allocate(/obj/item/fish/goldfish)
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, adjacent)
	TEST_ASSERT(fish.get_biogenic_genome(), "Fish sample rejected")
	TEST_ASSERT(!operator.get_biogenic_genome(), "Player body accepted as an animal")
	first.biogenic_genome = allocate(/datum/biogenic_genome, first.type, list("A+", "A+", "G0", "G0"))
	second.biogenic_genome = allocate(/datum/biogenic_genome, second.type, list("A-", "A-", "G+", "G+"))
	var/datum/biogenic_genome/child = first.biogenic_genome.cross_with(second.biogenic_genome)
	TEST_ASSERT_EQUAL(child.describe(), "A0 / A0 · G+ / G+", "Wrong resolution for opposite or neutral signs")
	qdel(child)
	var/obj/item/biogenic_sample/cartridge = allocate(/obj/item/biogenic_sample, adjacent)
	TEST_ASSERT(operator.put_in_hands(cartridge), "Could not hold the cartridge")
	TEST_ASSERT_EQUAL(cartridge.interact_with_atom(first, operator, list()), ITEM_INTERACT_SUCCESS, "Could not take sample")
	TEST_ASSERT(cartridge.biogenic_genome != first.biogenic_genome, "Sample aliases live DNA")
	TEST_ASSERT_EQUAL(cartridge.interact_with_atom(second, operator, list()), ITEM_INTERACT_BLOCKING, "Used sample overwritten")
	TEST_ASSERT(first.react_to_biogenic_mutagen(), "Neutral animal allele did not mutate")
	TEST_ASSERT(!first.react_to_biogenic_mutagen(), "Mutagen cooldown failed")
	TEST_ASSERT_EQUAL(cartridge.biogenic_genome.describe(), "A+ / A+ · G0 / G0", "Sample changed with donor")
	TEST_ASSERT_EQUAL(cartridge.interact_with_atom_secondary(first, operator, list()), ITEM_INTERACT_SUCCESS, "First animal cannot be marked")
	TEST_ASSERT_EQUAL(cartridge.interact_with_atom_secondary(second, operator, list()), ITEM_INTERACT_SUCCESS, "Adjacent pair cannot start")
	var/datum/biogenic_pair/pair = first.biogenic_pair
	TEST_ASSERT(pair && pair == second.biogenic_pair, "Parents lack a shared reservation")
	TEST_ASSERT_EQUAL(timeleft(pair.birth_timer), 1 MINUTES, "Incorrect breeding time")
	second.forceMove(away)
	TEST_ASSERT(!first.biogenic_pair && !second.biogenic_pair, "Moving apart failed to cancel and release the reservations")
	second.forceMove(adjacent)
	pair = allocate(/datum/biogenic_pair, first, second)
	deltimer(pair.birth_timer)
	pair.hatch()
	var/litter = 0
	for(var/mob/living/basic/pet/cat/kitten in start)
		if(kitten == first)
			continue
		allocated += kitten
		litter++
		TEST_ASSERT_EQUAL(length(kitten.biogenic_genome?.alleles), 4, "Offspring missing genome")
	TEST_ASSERT_EQUAL(litter, 1, "Exactly one offspring expected")
	TEST_ASSERT(!first.biogenic_pair && !second.biogenic_pair, "Parents remained reserved after birth")

/datum/unit_test/cp13_free_transplants/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
	var/mob/living/carbon/human/donor = allocate(/mob/living/carbon/human/consistent, start)
	donor.set_species(/datum/species/human/felinid)
	var/datum/cp13_passport/before = allocate(__IMPLIED_TYPE__)
	before.account = allocate(/datum/cp13_rep_account)
	before.subject = WEAKREF(patient)
	before.progress["funds"] = 0
	before.mark_issued(patient)
	before.save_transplants(donor)
	TEST_ASSERT(!length(before.progress["transplants"]), "Automatic species organs became free grafts.")

	var/obj/item/organ/ears/ears = donor.get_organ_slot(ORGAN_SLOT_EARS)
	ears.Remove(donor)
	TEST_ASSERT_EQUAL(ears.cp13_donor_species, SPECIES_FELINE, "Extraction lost the donor species.")
	TEST_ASSERT(ears.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Donor transplant failed.")
	var/obj/machinery/limbgrower/printer = allocate(__IMPLIED_TYPE__, start)
	printer.being_built = SSresearch.techweb_design_by_id("liztongue")
	printer.build_item(list())
	var/obj/item/organ/tongue/lizard/tongue = locate() in start
	TEST_ASSERT(tongue && tongue.cp13_donor_species == SPECIES_LIZARD, "Printed organ inherited the wrong species.")
	TEST_ASSERT(tongue.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Printed transplant failed.")
	var/obj/item/organ/biogenic_skin/skin = allocate(__IMPLIED_TYPE__)
	skin.apply_biogenic_sample(new /datum/biogenic_genome(/mob/living/basic/pet/cat, list("G+", "G+", "G+", "G+")))
	TEST_ASSERT(skin.Insert(patient), "Skin transplant failed.")
	allocate(/obj/item/pen, skin)
	for(var/kind in list(/obj/item/organ/heart/evolved, /obj/item/organ/lungs/cybernetic))
		var/obj/item/organ/upgrade = allocate(kind)
		upgrade.cp13_donor_species = SPECIES_HUMAN
		TEST_ASSERT(upgrade.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Could not install [kind] to check filtering.")

	before.settle()
	TEST_ASSERT(!before.frozen && !length(before.offers) && !length(before.progress["items"]) && !before.progress["funds"], "Transplants used gear or meta funds.")
	TEST_ASSERT_EQUAL(length(before.progress["transplants"]), 3, "Expected only donor ears, printed tongue and biogenic skin.")
	var/list/snapshot = json_decode(json_encode(before.history()))
	var/mob/living/carbon/human/next = allocate(/mob/living/carbon/human/consistent, start)
	var/datum/cp13_passport/after = allocate(__IMPLIED_TYPE__)
	after.load_history(snapshot)
	after.subject = WEAKREF(next)
	after.restore_transplants(next)
	var/obj/item/organ/restored = next.get_organ_slot(ORGAN_SLOT_EARS)
	TEST_ASSERT(istype(restored, /obj/item/organ/ears/cat) && restored != ears && restored.cp13_donor_species == SPECIES_FELINE, "Ear provenance lost across rounds.")
	TEST_ASSERT(istype(next.get_organ_slot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/lizard), "Printed tongue not restored.")
	var/obj/item/organ/restored_skin = next.get_organ_slot(ORGAN_SLOT_SKIN)
	TEST_ASSERT(restored_skin && !(locate(/obj/item/pen) in restored_skin) && HAS_TRAIT(next, TRAIT_NOBREATH), "Skin copied contents or lost its genetic effect.")
	restored.Remove(next)
	TEST_ASSERT_EQUAL(restored.cp13_donor_species, SPECIES_FELINE, "A second extraction overwrote the original donor.")
	qdel(restored)
	after.restore_transplants(next)
	TEST_ASSERT(!next.get_organ_slot(ORGAN_SLOT_EARS), "A second checkout duplicated a graft.")
	after.save_transplants(next)
	TEST_ASSERT(!after.progress["transplants"][ORGAN_SLOT_EARS], "An extracted organ was retained.")

	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human/consistent, start)
	var/obj/item/organ/ears/cybernetic/implant = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(implant.Insert(other, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Could not set up conflicting cybernetic ears.")
	var/datum/cp13_passport/conflict = allocate(__IMPLIED_TYPE__)
	conflict.subject = WEAKREF(other)
	conflict.load_history(snapshot)
	conflict.progress["transplants"][ORGAN_SLOT_SKIN]["alleles"] = list("G+", "G+", "G+", "G++")
	conflict.progress["transplants"][ORGAN_SLOT_TONGUE]["type"] = "/obj/item/organ/heart/evolved"
	conflict.restore_transplants(other)
	TEST_ASSERT(other.get_organ_slot(ORGAN_SLOT_EARS) == implant && !other.get_organ_slot(ORGAN_SLOT_SKIN) && !istype(other.get_organ_slot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/lizard), "Conflicting or corrupt transplant overwrote starting organs.")

/datum/unit_test/cp13_biogenic_growth
/datum/unit_test/cp13_biogenic_growth/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, get_step(start, EAST))
	var/obj/machinery/computer/biogenics/bench = allocate(/obj/machinery/computer/biogenics, start)
	bench.machine_stat &= ~NOPOWER
	var/obj/item/biogenic_sample/empty = allocate(/obj/item/biogenic_sample, start)
	TEST_ASSERT(operator.put_in_hands(empty), "Cannot hold empty sample")
	TEST_ASSERT_EQUAL(bench.item_interaction(operator, empty, list()), ITEM_INTERACT_BLOCKING, "Empty sample accepted")
	qdel(empty)
	var/obj/item/reagent_containers/cup/beaker/biogenics/reagents = allocate(/obj/item/reagent_containers/cup/beaker/biogenics, start)
	TEST_ASSERT_EQUAL(bench.item_interaction(operator, reagents, list()), ITEM_INTERACT_SUCCESS, "Starter reagents rejected")
	TEST_ASSERT_EQUAL(bench.growth_reagents.get_reagent_amount(/datum/reagent/medicine/c2/synthflesh), 30, "Starter flesh transfer failed")
	TEST_ASSERT_EQUAL(bench.growth_reagents.get_reagent_amount(/datum/reagent/consumable/liquidgibs), 15, "Starter biomass transfer failed")
	TEST_ASSERT_EQUAL(bench.growth_reagents.get_reagent_amount(/datum/reagent/toxin/mutagen), 5, "Starter mutagen transfer failed")
	for(var/minutes_saved in 0 to 3)
		var/obj/item/biogenic_sample/cartridge = make_sample(operator, list("G+", "G+", "G+", "G+"))
		TEST_ASSERT_EQUAL(bench.item_interaction(operator, cartridge, list()), ITEM_INTERACT_SUCCESS, "Sample rejected before clone")
		bench.begin_growth(minutes_saved)
		TEST_ASSERT_EQUAL(timeleft(bench.growth_timer), (4 - minutes_saved) MINUTES, "Incorrect time at acceleration [minutes_saved]")
		if(minutes_saved == 0)
			bench.machine_stat |= NOPOWER
			deltimer(bench.growth_timer)
			bench.finish_growth(0)
			TEST_ASSERT_EQUAL(bench.sample, cartridge, "Power failure ate the sample")
			TEST_ASSERT(!(locate(/mob/living/basic/pet/cat) in start), "Power failure allowed clone output")
			bench.machine_stat &= ~NOPOWER
			bench.begin_growth(0)
		deltimer(bench.growth_timer)
		bench.finish_growth(minutes_saved)
		var/mob/living/basic/pet/cat/clone = locate() in start
		TEST_ASSERT_NOTNULL(clone, "Clone missing at acceleration [minutes_saved]")
		TEST_ASSERT_EQUAL(length(clone.biogenic_genome?.alleles), 4, "Clone lacks four alleles")
		if(minutes_saved == 0)
			TEST_ASSERT_EQUAL(clone.biogenic_genome.describe(), "G+ / G+ · G+ / G+", "Normal clone changed DNA")
		bench.finish_growth(minutes_saved)
		var/number = 0
		for(var/mob/living/basic/pet/cat/candidate in start)
			number++
		TEST_ASSERT_EQUAL(number, 1, "Duplicate completion spawned a clone")
		qdel(clone)

	var/list/tissues = list(/obj/item/organ/biogenic_skin, /obj/item/organ/lungs, /obj/item/organ/heart, /obj/item/organ/liver, /obj/item/organ/stomach, /obj/item/organ/ears, /obj/item/organ/eyes)
	for(var/organ_type in tissues)
		var/obj/item/biogenic_sample/cartridge = make_sample(operator, list("G+", "G+", "G+", "G+"))
		bench.growth_reagents.add_reagent(/datum/reagent/medicine/c2/synthflesh, 10)
		bench.growth_reagents.add_reagent(/datum/reagent/consumable/liquidgibs, 5)
		var/flesh_before = bench.growth_reagents.get_reagent_amount(/datum/reagent/medicine/c2/synthflesh)
		TEST_ASSERT_EQUAL(bench.item_interaction(operator, cartridge, list()), ITEM_INTERACT_SUCCESS, "Sample rejected for [organ_type]")
		bench.begin_growth(0, organ_type)
		TEST_ASSERT_EQUAL(timeleft(bench.growth_timer), 2 MINUTES, "Incorrect tissue growth time")
		deltimer(bench.growth_timer)
		bench.finish_growth(0, organ_type)
		var/obj/item/organ/tissue = locate(organ_type) in start
		TEST_ASSERT_NOTNULL(tissue, "No [organ_type] output")
		var/gene_before = operator.biogenic_gene_strength("G")
		TEST_ASSERT(tissue.Insert(operator, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Transplant rejected for [organ_type]")
		if(organ_type == /obj/item/organ/lungs)
			TEST_ASSERT_EQUAL(operator.biogenic_factor("G", 1), 0, "Isolated G+ lungs did not remove oxygen demand")
			TEST_ASSERT(HAS_TRAIT(operator, TRAIT_NOBREATH), "Isolated G+ lungs did not grant the same breathing trait as skin")
		if(organ_type == /obj/item/organ/biogenic_skin)
			TEST_ASSERT(HAS_TRAIT(operator, TRAIT_NOBREATH), "G+ skin did not remove the need to breathe")
			var/obj/item/organ/biogenic_skin/extra = allocate(/obj/item/organ/biogenic_skin)
			TEST_ASSERT(!extra.Insert(operator, special = TRUE), "Second skin graft accepted")
			var/obj/item/organ/cyberimp/utility/skull/subdermal_armor/armor = allocate(/obj/item/organ/cyberimp/utility/skull/subdermal_armor)
			TEST_ASSERT(!armor.biogenic_can_implant(operator), "Transplanted skin accepted subdermal armor")
		tissue.Remove(operator, special = TRUE)
		qdel(tissue)
		TEST_ASSERT_EQUAL(operator.biogenic_gene_strength("G"), gene_before, "G remained active after transplanted organ removal")
		TEST_ASSERT_EQUAL(bench.growth_reagents.get_reagent_amount(/datum/reagent/medicine/c2/synthflesh), flesh_before - 10, "Tissue consumed wrong amount of starter flesh")

/datum/unit_test/cp13_biogenic_growth/proc/make_sample(mob/living/operator, list/alleles)
	var/obj/item/biogenic_sample/cartridge = allocate(/obj/item/biogenic_sample, get_turf(operator))
	cartridge.biogenic_genome = new /datum/biogenic_genome(/mob/living/basic/pet/cat, alleles)
	operator.put_in_hands(cartridge)
	return cartridge

/datum/unit_test/cp13_biogenic_effect_profiles
/datum/unit_test/cp13_biogenic_effect_profiles/Run()
	var/list/tissues = list(/obj/item/organ/biogenic_skin, /obj/item/organ/lungs, /obj/item/organ/heart, /obj/item/organ/liver, /obj/item/organ/stomach, /obj/item/organ/ears, /obj/item/organ/eyes)
	var/alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	for(var/letter_index in 1 to 26)
		var/letter = copytext(alphabet, letter_index, letter_index + 1)
		var/reachable = FALSE
		for(var/sign in list("+", "-", "0"))
			var/allele = letter + sign
			var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
			for(var/tissue in tissues)
				var/list/profile = biogenic_tissue_profile(genome, tissue)
				if(isnull(profile[letter]))
					continue
				reachable = TRUE
				var/sign_multiplier = sign == "+" ? 1 : (sign == "-" ? -1 : 0)
				TEST_ASSERT_EQUAL(profile[letter], sign_multiplier, "Wrong isolated effect for [allele] on [tissue]")
		TEST_ASSERT(reachable, "[letter] has no compatible tissue")
	var/datum/biogenic_genome/split = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("G+", "G+", "R+", "R+"))
	var/list/skin = biogenic_tissue_profile(split, /obj/item/organ/biogenic_skin)
	var/list/lungs = biogenic_tissue_profile(split, /obj/item/organ/lungs)
	TEST_ASSERT_EQUAL(skin["G"], 0.5, "Skin G split")
	TEST_ASSERT_EQUAL(skin["R"], 0.5, "Skin R split")
	TEST_ASSERT_EQUAL(lungs["G"], 0.5, "Organ G split")
	TEST_ASSERT_EQUAL(lungs["R"], 0.5, "Organ R split")
	var/datum/biogenic_genome/mixed = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("G+", "G+", "R-", "R-"))
	lungs = biogenic_tissue_profile(mixed, /obj/item/organ/lungs)
	TEST_ASSERT_EQUAL(lungs["G"], 1, "Negative gene took away from the single positive")
	TEST_ASSERT_EQUAL(lungs["R"], -1, "Mixed signs weakened the negative")


/datum/unit_test/cp13_biogenic_pair_matrix
/datum/unit_test/cp13_biogenic_pair_matrix/Run()
	var/list/crosses = list(
		"+" = list("+" = "+", "-" = "0", "0" = "+"),
		"-" = list("+" = "0", "-" = "-", "0" = "0"),
		"0" = list("+" = "+", "-" = "0", "0" = "0"),
	)
	var/alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var/datum/biogenic_genome/left = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat)
	var/datum/biogenic_genome/right = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat)
	for(var/letter_index in 1 to length(alphabet))
		var/letter = copytext(alphabet, letter_index, letter_index + 1)
		for(var/left_sign in crosses)
			var/list/expected_signs = crosses[left_sign]
			for(var/right_sign in expected_signs)
				var/left_allele = letter + left_sign
				var/right_allele = letter + right_sign
				left.alleles = list(left_allele, left_allele, left_allele, left_allele)
				right.alleles = list(right_allele, right_allele, right_allele, right_allele)
				var/allele = letter + expected_signs[right_sign]
				var/datum/biogenic_genome/offspring = left.cross_with(right)
				TEST_ASSERT_EQUAL(offspring.describe(), "[allele] / [allele] · [allele] / [allele]", "Unexpected [left_allele] by [right_allele] cross")
				qdel(offspring)

	var/list/tissues = list(
		/obj/item/organ/biogenic_skin = "ACDEFGHLMPQRSTUVXYZ",
		/obj/item/organ/lungs = "GRU",
		/obj/item/organ/heart = "EPY",
		/obj/item/organ/liver = "AIKNW",
		/obj/item/organ/stomach = "BDJK",
		/obj/item/organ/ears = "NOX",
		/obj/item/organ/eyes = "NX",
	)
	for(var/first_index in 1 to length(alphabet) - 1)
		var/first = copytext(alphabet, first_index, first_index + 1)
		for(var/second_index in first_index + 1 to length(alphabet))
			var/second = copytext(alphabet, second_index, second_index + 1)
			for(var/first_sign in list("+", "-"))
				for(var/second_sign in list("+", "-"))
					left.alleles = list(first + first_sign, first + first_sign, second + second_sign, second + second_sign)
					left.recalculate()
					var/positive_strength = first_sign == "+" && second_sign == "+" ? 0.5 : 1
					for(var/tissue in tissues)
						var/list/profile = biogenic_tissue_profile(left, tissue)
						var/first_expected = findtextEx(tissues[tissue], first) ? (first_sign == "+" ? positive_strength : -1) : 0
						var/second_expected = findtextEx(tissues[tissue], second) ? (second_sign == "+" ? positive_strength : -1) : 0
						TEST_ASSERT_EQUAL(profile[first] || 0, first_expected, "First effect mismatch in [left.describe()] for [tissue]")
						TEST_ASSERT_EQUAL(profile[second] || 0, second_expected, "Second effect mismatch in [left.describe()] for [tissue]")

/// FULL_BODY is an inventory bitmask. Height filters need an overlay location.
/datum/unit_test/cp13_mutation_height/Run()
	var/mob/living/carbon/human/species/monkey/subject = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(subject.mob_height != HUMAN_HEIGHT_MEDIUM, "Default height skips overlay filtering.")
	for(var/datum/mutation/variant as anything in subtypesof(/datum/mutation/adaptation) + list(/datum/mutation/radioactive))
		TEST_ASSERT_EQUAL(initial(variant.offset_location), ENTIRE_BODY, "Wrong height location on [variant].")
	subject.dna.add_mutation(/datum/mutation/adaptation/cold, MUTATION_SOURCE_MUTATOR)
	TEST_ASSERT(subject.dna.get_mutation(/datum/mutation/adaptation/cold), "Cold adaptation was not applied.")
	subject.update_appearance(UPDATE_OVERLAYS)
	subject.dna.remove_mutation(/datum/mutation/adaptation/cold, GLOB.standard_mutation_sources)

/datum/unit_test/cp13_genetics_catalog
/datum/unit_test/cp13_genetics_catalog/Run()
	TEST_ASSERT(cyberpunk_genetics_map(), "Run CP13 genetics tests on a city map (LOWMEMORYMODE)")
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent)
	var/obj/machinery/computer/dna_console/ordinary = allocate(/obj/machinery/computer/dna_console)
	var/obj/machinery/computer/dna_console/benn/benn = allocate(/obj/machinery/computer/dna_console/benn)
	ordinary.machine_stat &= ~NOPOWER
	benn.machine_stat &= ~NOPOWER
	var/list/catalog = cyberpunk_genetic_catalog()
	var/list/counts = list(0, 0, 0, 0, 0)
	var/datum/techweb/research = allocate(/datum/techweb)
	ordinary.stored_research = research
	benn.stored_research = research
	TEST_ASSERT_EQUAL(length(benn.city_genetics_data(operator)), 0, "Undiscovered catalogue disclosed mutation metadata")
	TEST_ASSERT(!benn.can_use_benn_genetics(operator), "Unsigned operator passed Benn admission")
	var/datum/mutation/hint_sample = GET_INITIALIZED_MUTATION(/datum/mutation/lay_on_hands)
	TEST_ASSERT_NULL(benn.get_analysis_hint(operator, hint_sample, "AT"), "Unkeyed operator got advanced analysis")
	var/obj/item/card/id/card = allocate(/obj/item/card/id)
	card.store_cyberpunk_crypto_access(cyberpunk_corporation_access_id(CYBERPUNK_CORP_BENN, "specialist"))
	operator.put_in_hands(card)
	TEST_ASSERT(benn.can_use_benn_genetics(operator), "Benn key rejected in gameplay access handler")
	TEST_ASSERT(!ordinary.can_use_benn_genetics(operator), "Benn key upgraded an ordinary board")
	TEST_ASSERT_NULL(ordinary.get_analysis_hint(operator, hint_sample, "AT"), "Ordinary board provided corporate analysis")
	TEST_ASSERT(findtext(benn.get_analysis_hint(operator, hint_sample, "AT"), "нагрузка на стабильность"), "Benn analysis did not reveal the mutation's load")
	for(var/mutation_type in catalog)
		var/tier = catalog[mutation_type]
		counts[tier]++
		var/datum/mutation/template = GET_INITIALIZED_MUTATION(mutation_type)
		TEST_ASSERT_NOTNULL(template, "Uninitialized [mutation_type]")
		TEST_ASSERT_EQUAL(ordinary.can_print_city_mutation(mutation_type, operator), tier == 1, "Wrong ordinary printing policy for [mutation_type]")
		var/printable_with_key = (tier in list(1, 2, 5))
		TEST_ASSERT_EQUAL(benn.can_print_city_mutation(mutation_type, operator), printable_with_key, "Wrong keyed printing policy for [mutation_type]")
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		var/obj/machinery/computer/dna_console/console = tier == 1 ? ordinary : benn
		var/list/params = list("id" = "[mutation_type]")
		var/source = "тестовая доза"
		if(tier == 3)
			source = "активация в обычном геноме"
			patient.dna.generate_dna_blocks(catalog - mutation_type)
			TEST_ASSERT(patient.dna.activate_mutation(mutation_type), "Natural mutation was missing from the generated genome: [mutation_type]")
		else if(console.is_city_control_sample(mutation_type, TRUE) && printable_with_key)
			source = tier == 1 ? "доза обычного секвенсора" : "доза секвенсора Бэнь"
			research.discovered_mutations |= mutation_type
			console.injector_ready = 0
			console.run_city_genetics("city_archive", params, operator)
			TEST_ASSERT(locate(mutation_type) in console.stored_mutations, "Could not archive control sample [mutation_type]")
			console.run_city_genetics("city_dose", params, operator)
			var/obj/item/dnainjector/dose = locate() in console.drop_location()
			TEST_ASSERT_NOTNULL(dose, "Control sample did not print [mutation_type]")
			allocated += dose
			TEST_ASSERT(dose.inject(patient, operator), "Printed injector rejected compatible body: [mutation_type]")
			qdel(dose)
		else
			var/obj/item/dnainjector/dose = allocate(/obj/item/dnainjector)
			dose.add_mutations = list(template.make_copy())
			TEST_ASSERT(dose.inject(patient, operator), "Test injector rejected compatible body: [mutation_type]")
			qdel(dose)
		if(mutation_type != /datum/mutation/bad_dna)
			TEST_ASSERT(patient.dna.get_mutation(mutation_type), "Mutation fails to attach in an eligible patient: [mutation_type]")
			for(var/trait in template.mutation_traits)
				TEST_ASSERT(HAS_TRAIT_FROM(patient, trait, GENETIC_MUTATION), "[mutation_type] did not grant [trait]")
			if(template.power_path)
				TEST_ASSERT(locate(template.power_path) in patient.actions, "Granted ability missing: [mutation_type]")
		else
			TEST_ASSERT_NULL(patient.dna.get_mutation(mutation_type), "Unstable DNA did not resolve immediately")
		patient.reagents.add_reagent(/datum/reagent/medicine/mutadone, 5)
		patient.reagents.metabolize(patient, 2)
		TEST_ASSERT_NULL(patient.dna.get_mutation(mutation_type), "Mutation remains after metabolizing mutadone: [mutation_type]")
		if(mutation_type != /datum/mutation/bad_dna)
			for(var/trait in template.mutation_traits)
				TEST_ASSERT(!HAS_TRAIT_FROM(patient, trait, GENETIC_MUTATION), "[mutation_type] left [trait] after mutadone")
			if(template.power_path)
				TEST_ASSERT(!(locate(template.power_path) in patient.actions), "Ability remains after removal: [mutation_type]")
		var/list/evidence = list()
		if(mutation_type == /datum/mutation/bad_dna)
			evidence += "разовый эффект"
		else
			evidence += "активация"
		if(length(template.mutation_traits))
			evidence += "признаки получены и сняты"
		if(template.power_path)
			evidence += "действие выдано и снято"
		log_test("CP13_MUTATION | [mutation_type] | [template.name] | [tier] | [source] | [jointext(evidence, ", ")] | прошло")
		qdel(patient)
	TEST_ASSERT_EQUAL(jointext(counts, ","), "18,13,9,8,9", "Catalogue tier counts drifted")

/datum/unit_test/cp13_genetics_dose_and_treatment
/datum/unit_test/cp13_genetics_dose_and_treatment/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/east = get_step(start, EAST)
	var/turf/north = get_step(start, NORTH)
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human/consistent, east)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, north)
	var/obj/machinery/computer/dna_console/ordinary = allocate(/obj/machinery/computer/dna_console, start)
	var/obj/machinery/computer/dna_console/benn/benn = allocate(/obj/machinery/computer/dna_console/benn, east)
	var/obj/machinery/dna_scannernew/scanner = allocate(/obj/machinery/dna_scannernew, north)
	ordinary.machine_stat &= ~NOPOWER
	benn.machine_stat &= ~NOPOWER
	scanner.machine_stat &= ~NOPOWER
	scanner.is_operational = TRUE
	patient.forceMove(scanner)
	scanner.occupant = patient
	scanner.state_open = FALSE
	ordinary.connected_scanner = scanner
	benn.connected_scanner = scanner
	var/datum/techweb/research = allocate(/datum/techweb)
	ordinary.stored_research = research
	benn.stored_research = research
	ordinary.injector_ready = 0
	benn.injector_ready = 0
	var/list/public_params = list("id" = "[/datum/mutation/farsight]")
	var/list/benn_params = list("id" = "[/datum/mutation/lay_on_hands]")
	benn.run_city_genetics("city_archive", benn_params, operator)
	TEST_ASSERT_EQUAL(length(benn.stored_mutations), 0, "Closed sample archived without key")
	ordinary.run_city_genetics("city_dose", public_params, operator)
	TEST_ASSERT(!(locate(/obj/item/dnainjector) in start), "Dose printed without archive entry")
	ordinary.run_city_genetics("city_archive", public_params, operator)
	TEST_ASSERT_EQUAL(length(ordinary.stored_mutations), 0, "Undiscovered mutation could be archived by ID")
	patient.dna.generate_dna_blocks(cyberpunk_genetic_catalog() - /datum/mutation/farsight)
	TEST_ASSERT(patient.dna.activate_mutation(/datum/mutation/farsight), "Could not activate the test locus")
	TEST_ASSERT_EQUAL(length(ordinary.city_genetics_data(operator)), 0, "An active mutation leaked before diagnostics")
	ordinary.run_city_genetics("city_analyze", list(), operator)
	TEST_ASSERT_EQUAL(length(ordinary.city_genetics_data(operator)), 1, "Diagnostics did not reveal the active mutation")
	patient.dna.remove_mutation(/datum/mutation/farsight, GLOB.standard_mutation_sources)
	ordinary.run_city_genetics("city_archive", public_params, operator)
	ordinary.run_city_genetics("city_archive", public_params, operator)
	TEST_ASSERT_EQUAL(length(ordinary.stored_mutations), 1, "Archive entry missing or duplicated")
	ordinary.run_city_genetics("city_dose", public_params, operator)
	var/obj/item/dnainjector/dose = locate() in start
	TEST_ASSERT_NOTNULL(dose, "Ordinary dose was not issued")
	allocated += dose
	ordinary.run_city_genetics("city_dose", public_params, operator)
	var/dose_count = 0
	for(var/obj/item/dnainjector/seen in start)
		dose_count++
	TEST_ASSERT_EQUAL(dose_count, 1, "Dose cooldown allowed a duplicate")
	TEST_ASSERT(dose.inject(patient, operator), "Ordinary dose failed on another body")
	TEST_ASSERT(patient.dna.get_mutation(/datum/mutation/farsight), "Ordinary dose did not attach")
	ordinary.run_city_genetics("city_suppress", public_params, operator)
	TEST_ASSERT(!patient.dna.get_mutation(/datum/mutation/farsight), "Ordinary treatment failed")
	// The preceding discovery fixture deliberately generates a single available locus.
	patient.dna.generate_dna_blocks()
	var/obj/item/card/id/card = allocate(/obj/item/card/id, east)
	card.store_cyberpunk_crypto_access(cyberpunk_corporation_access_id(CYBERPUNK_CORP_BENN, "specialist"))
	operator.put_in_hands(card)
	patient.dna.add_mutation(/datum/mutation/lay_on_hands, MUTATION_SOURCE_MUTATOR)
	benn.run_city_genetics("city_analyze", list(), operator)
	patient.dna.remove_mutation(/datum/mutation/lay_on_hands, GLOB.standard_mutation_sources)
	ordinary.run_city_genetics("city_archive", benn_params, operator)
	TEST_ASSERT(!(locate(/datum/mutation/lay_on_hands) in ordinary.stored_mutations), "Known Benn mutation archived without a sample")
	benn.run_city_genetics("city_archive", benn_params, operator)
	TEST_ASSERT_EQUAL(length(benn.stored_mutations), 1, "Known keyed Benn archive rejected")
	benn.run_city_genetics("city_dose", benn_params, operator)
	var/obj/item/dnainjector/corporate_dose = locate() in east
	TEST_ASSERT_NOTNULL(corporate_dose, "No dose from Benn board")
	allocated += corporate_dose
	TEST_ASSERT(corporate_dose.inject(patient, operator), "Finished Benn dose failed on unkeyed patient")
	TEST_ASSERT(patient.dna.get_mutation(/datum/mutation/lay_on_hands), "Benn dose did not attach")
	ordinary.run_city_genetics("city_archive", benn_params, operator)
	TEST_ASSERT(locate(/datum/mutation/lay_on_hands) in ordinary.stored_mutations, "Ordinary board rejected a discovered, active Benn mutation")
	TEST_ASSERT(!ordinary.can_print_city_mutation(/datum/mutation/lay_on_hands, operator), "Ordinary archive granted corporate printing rights")
	scanner.state_open = TRUE
	ordinary.run_city_genetics("city_suppress", benn_params, operator)
	TEST_ASSERT(patient.dna.get_mutation(/datum/mutation/lay_on_hands), "Treatment ran with the scanner open")
	scanner.state_open = FALSE
	ordinary.run_city_genetics("city_suppress", benn_params, operator)
	TEST_ASSERT(!patient.dna.get_mutation(/datum/mutation/lay_on_hands), "Ordinary board cannot treat a Benn dose")
	benn.injector_ready = 0
	TEST_ASSERT(benn.can_modify_occupant(), "Genuine scanner rejects the test patient")
	TEST_ASSERT_EQUAL(length(patient.dna.mutation_index), DNA_MUTATION_BLOCKS, "Scanner did not initialize a complete genome")
	TEST_ASSERT(patient.dna.mutation_index[/datum/mutation/race], "Scanner did not initialize the species locus")
	var/datum/mutation/archived = locate(/datum/mutation/lay_on_hands) in benn.stored_mutations
	var/replaced
	for(var/mutation_type in patient.dna.mutation_index)
		if(mutation_type != /datum/mutation/race && !patient.dna.get_mutation(mutation_type))
			replaced = mutation_type
			break
	TEST_ASSERT_NOTNULL(replaced, "Patient has no replaceable locus")
	var/count_before = length(patient.dna.mutation_index)
	TEST_ASSERT(!benn.replace_city_genetic_block(operator, patient.dna, archived, /datum/mutation/race), "Species block can be overwritten")
	scanner.state_open = TRUE
	TEST_ASSERT(!benn.replace_city_genetic_block(operator, patient.dna, archived, replaced), "Benn block replacement ran with door open")
	scanner.state_open = FALSE
	TEST_ASSERT(benn.replace_city_genetic_block(operator, patient.dna, archived, replaced), "Keyed Benn sequence replacement failed")
	TEST_ASSERT_EQUAL(length(patient.dna.mutation_index), count_before, "Replacement changed the genome size")
	TEST_ASSERT(!(replaced in patient.dna.mutation_index), "Replaced block remained in genome")
	TEST_ASSERT(patient.dna.get_mutation(/datum/mutation/lay_on_hands), "New sequence failed to activate")
	ordinary.run_city_genetics("city_suppress", benn_params, operator)
	TEST_ASSERT(!patient.dna.is_gene_active(/datum/mutation/lay_on_hands), "Suppression left the experimental sequence active")
	qdel(dose)
	qdel(corporate_dose)
	var/list/recipes = list(
		/datum/mutation/shock = list(/datum/mutation/insulated, /datum/mutation/radioactive),
		/datum/mutation/adaptation/thermal = list(/datum/mutation/adaptation/cold, /datum/mutation/adaptation/heat),
		/datum/mutation/hulk = list(/datum/mutation/inexorable, /datum/mutation/radioactive),
		/datum/mutation/hulk/ork = list(/datum/mutation/hulk, /datum/mutation/unintelligible),
		/datum/mutation/hulk/rescue = list(/datum/mutation/hulk, /datum/mutation/lay_on_hands),
		/datum/mutation/martyrdom = list(/datum/mutation/inexorable, /datum/mutation/bad_dna),
		/datum/mutation/tongue_spike/chem = list(/datum/mutation/tongue_spike, /datum/mutation/acidflesh),
	)
	// Unintelligibility is obtained from a patient's natural genome before the advanced Hulk recipe.
	patient.dna.generate_dna_blocks(cyberpunk_genetic_catalog() - /datum/mutation/unintelligible)
	TEST_ASSERT(patient.dna.activate_mutation(/datum/mutation/unintelligible), "Natural recipe ingredient could not be activated")
	benn.run_city_genetics("city_analyze", list(), operator)
	benn.run_city_genetics("city_archive", list("id" = "[/datum/mutation/unintelligible]"), operator)
	patient.reagents.add_reagent(/datum/reagent/medicine/mutadone, 5)
	patient.reagents.metabolize(patient, 2)
	ordinary.injector_ready = 0
	ordinary.run_city_genetics("city_control", list("tier" = 4), operator)
	TEST_ASSERT(/datum/mutation/radioactive in research.discovered_mutations, "Ordinary control failed to reveal the shock ingredient")
	for(var/recipe in recipes)
		var/list/ingredients = recipes[recipe]
		TEST_ASSERT_EQUAL(benn.get_console_mutation_recipe(ingredients[1], ingredients[2], operator), recipe, "Keyed recipe failed: [recipe]")
		TEST_ASSERT_EQUAL(benn.get_console_mutation_recipe(ingredients[2], ingredients[1], operator), recipe, "Recipe fails when reversed: [recipe]")
		TEST_ASSERT_EQUAL(ordinary.get_console_mutation_recipe(ingredients[1], ingredients[2], operator), recipe == /datum/mutation/shock ? recipe : null, "Wrong ordinary recipe result: [recipe]")
		TEST_ASSERT_NULL(benn.get_console_mutation_recipe(ingredients[1], ingredients[1], operator), "Identical pair produced [recipe]")
		var/obj/machinery/computer/dna_console/recipe_console = recipe == /datum/mutation/shock ? ordinary : benn
		for(var/ingredient in ingredients)
			research.discovered_mutations |= ingredient
			recipe_console.run_city_genetics("city_archive", list("id" = "[ingredient]"), operator)
		var/datum/mutation/first = locate(ingredients[1]) in recipe_console.stored_mutations
		var/datum/mutation/second = locate(ingredients[2]) in recipe_console.stored_mutations
		TEST_ASSERT_NOTNULL(first, "Missing first archived ingredient for [recipe]")
		TEST_ASSERT_NOTNULL(second, "Missing second archived ingredient for [recipe]")
		TEST_ASSERT(recipe_console.archive_console_mutation_combination(first, second, operator), "Mix failed to add [recipe] to the archive")
		TEST_ASSERT(locate(recipe) in recipe_console.stored_mutations, "Mixture was not present in the archive")
		recipe_console.injector_ready = 0
		recipe_console.run_city_genetics("city_dose", list("id" = "[recipe]"), operator)
		var/obj/item/dnainjector/recipe_dose = locate() in recipe_console.drop_location()
		TEST_ASSERT_NOTNULL(recipe_dose, "Recipe for [recipe] did not print")
		allocated += recipe_dose
		TEST_ASSERT(recipe_dose.inject(patient, operator), "Recipe dose [recipe] failed")
		TEST_ASSERT(patient.dna.get_mutation(recipe), "Printed recipe [recipe] was not acquired")
		patient.reagents.add_reagent(/datum/reagent/medicine/mutadone, 5)
		patient.reagents.metabolize(patient, 2)
		TEST_ASSERT_NULL(patient.dna.get_mutation(recipe), "Mutadone failed after recipe [recipe]")
		qdel(recipe_dose)
	TEST_ASSERT_NULL(benn.get_console_mutation_recipe(/datum/mutation/strong, /datum/mutation/radioactive, operator), "Legacy Strength recipe still accepted")
	var/obj/item/dnainjector/shock/test_dose = allocate(/obj/item/dnainjector/shock)
	patient.forceMove(north)
	test_dose.attack(patient, patient)
	TEST_ASSERT(test_dose.used, "The test shock injector did not inject a compatible subject")
	TEST_ASSERT(locate(/datum/action/cooldown/spell/touch/shock) in patient.actions, "The test shock injector did not grant Shock Touch")

/datum/unit_test/cp13_genetics_attributes_and_makeup
/datum/unit_test/cp13_genetics_attributes_and_makeup/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/donor = allocate(/mob/living/carbon/human/consistent)
	var/obj/machinery/computer/dna_console/console = allocate(/obj/machinery/computer/dna_console)
	patient.mind_initialize()
	for(var/attribute in ATTRIBUTE_ALL)
		var/value = patient.get_attribute_value(attribute)
		var/base = patient.mind.get_attribute_base_value(attribute)
		patient.apply_city_genetic_attribute(attribute, 2)
		TEST_ASSERT_EQUAL(patient.get_attribute_value(attribute), min(value + 2, ATTRIBUTE_EFFECTIVE_MAXIMUM), "Positive modifier failed for [attribute]")
		TEST_ASSERT_EQUAL(patient.mind.get_attribute_base_value(attribute), base, "Modifier changed base [attribute]")
		patient.apply_city_genetic_attribute(attribute, -1)
		TEST_ASSERT_EQUAL(patient.get_attribute_value(attribute), max(value - 1, ATTRIBUTE_MINIMUM), "Negative modifier stacked for [attribute]")
		TEST_ASSERT_EQUAL(timeleft(patient.city_genetics_attribute_timers[attribute]), 5 MINUTES, "Refresh did not reset the timer")
		deltimer(patient.city_genetics_attribute_timers[attribute])
		patient.clear_city_genetic_attribute(attribute)
		TEST_ASSERT_EQUAL(patient.get_attribute_value(attribute), value, "Permanent effect after expiry for [attribute]")
	var/datum/skill/skill = patient.mind.get_character_skill_datum(SKILL_ANALYSIS)
	TEST_ASSERT_NOTNULL(skill, "Missing analysis skill")
	patient.apply_city_genetic_attribute(skill.attribute_id, 2)
	TEST_ASSERT_EQUAL(patient.mind.reward_character_check_experience(SKILL_ANALYSIS, 10), 0, "Modified skill check earned experience")
	deltimer(patient.city_genetics_attribute_timers[skill.attribute_id])
	patient.clear_city_genetic_attribute(skill.attribute_id)
	TEST_ASSERT(patient.mind.reward_character_check_experience(SKILL_ANALYSIS, 10) > 0, "Skill check did not resume earning experience")
	console.connected_scanner = allocate(/obj/machinery/dna_scannernew)
	console.scanner_occupant = patient
	patient.real_name = "CP13 test patient"
	donor.real_name = "CP13 test donor"
	donor.set_haircolor("#247AC9", update = FALSE)
	donor.dna.unique_identity = donor.dna.generate_unique_identity()
	donor.dna.unique_enzymes = md5(donor.real_name)
	var/list/buffer = list("name" = donor.real_name, "UI" = donor.dna.unique_identity, "UE" = donor.dna.unique_enzymes, "UF" = donor.dna.unique_features, "blood_type" = donor.dna.blood_type)
	TEST_ASSERT(console.apply_genetic_makeup("ui", buffer), "Identity transfer failed")
	TEST_ASSERT_EQUAL(patient.dna.unique_identity, donor.dna.unique_identity, "Identity did not copy")
	TEST_ASSERT_EQUAL(lowertext(patient.hair_color), lowertext(donor.hair_color), "Identity did not change hair color")
	TEST_ASSERT_EQUAL(patient.real_name, "CP13 test patient", "Identity-only transfer renamed the patient")
	TEST_ASSERT(console.apply_genetic_makeup("ue", buffer), "Enzyme transfer failed")
	TEST_ASSERT_EQUAL(patient.real_name, donor.real_name, "Enzyme transfer did not change name")
	TEST_ASSERT_EQUAL(patient.dna.unique_enzymes, donor.dna.unique_enzymes, "Enzyme hash did not copy")
	TEST_ASSERT(console.apply_genetic_makeup("uf", buffer), "Species feature transfer failed")
	TEST_ASSERT_EQUAL(patient.dna.unique_features, donor.dna.unique_features, "Species feature data did not copy")


/datum/unit_test/cp13_genetics_actions
/datum/unit_test/cp13_genetics_actions/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/east = get_step(start, EAST)
	var/turf/north = get_step(start, NORTH)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
	var/mob/living/carbon/human/grabber = allocate(/mob/living/carbon/human/consistent, east)
	patient.dna.add_mutation(/datum/mutation/city_release, MUTATION_SOURCE_MUTATOR)
	var/datum/action/cooldown/city_gene/release/release = locate() in patient.actions
	TEST_ASSERT_NOTNULL(release, "Release action missing")
	grabber.start_pulling(patient)
	TEST_ASSERT_EQUAL(patient.pulledby, grabber, "Could not set up a grab")
	release.Activate()
	TEST_ASSERT_NULL(patient.pulledby, "Release did not break the grab")
	TEST_ASSERT(HAS_TRAIT(patient, TRAIT_PARALYSIS_L_ARM) || HAS_TRAIT(patient, TRAIT_PARALYSIS_R_ARM), "Release inflicted no arm numbness")
	patient.remove_city_gene_trait(TRAIT_PARALYSIS_L_ARM, "genetic_release")
	patient.remove_city_gene_trait(TRAIT_PARALYSIS_R_ARM, "genetic_release")

	patient.dna.add_mutation(/datum/mutation/city_tail, MUTATION_SOURCE_MUTATOR)
	var/datum/action/cooldown/city_gene/tail/tail = locate() in patient.actions
	TEST_ASSERT_NOTNULL(tail, "Tail action missing")
	var/obj/item/pen/pen = allocate(/obj/item/pen, start)
	TEST_ASSERT(patient.put_in_active_hand(pen), "Cannot put test pen in hand")
	tail.Activate()
	TEST_ASSERT_EQUAL(tail.held_item, pen, "Tail did not pick up a small item")
	TEST_ASSERT_NULL(patient.get_active_held_item(), "Tail did not free the hand")
	tail.Activate()
	TEST_ASSERT_NULL(tail.held_item, "Second click failed to return the item")
	TEST_ASSERT_EQUAL(pen.loc, patient, "Tail lost the returned item")
	patient.dropItemToGround(pen)

	patient.dna.add_mutation(/datum/mutation/city_suction, MUTATION_SOURCE_MUTATOR)
	var/datum/action/cooldown/city_gene/suction/suction = locate() in patient.actions
	TEST_ASSERT_NOTNULL(suction, "Suction action missing")
	var/obj/structure/closet/anchor = allocate(/obj/structure/closet, north)
	TEST_ASSERT(anchor.density, "Test anchor is not dense")
	suction.Activate()
	TEST_ASSERT_EQUAL(patient.vertical_anchor_turf, north, "Suction failed to acquire a nearby anchor")
	patient.set_vertical_state(VERTICAL_STATE_NONE)
	patient.forceMove(east)

	patient.dna.add_mutation(/datum/mutation/city_ink, MUTATION_SOURCE_MUTATOR)
	var/datum/action/cooldown/city_gene/ink/ink = locate() in patient.actions
	TEST_ASSERT_NOTNULL(ink, "Ink action missing")
	ink.Activate()
	var/obj/effect/city_genetic_ink/cloud = locate() in east
	TEST_ASSERT(cloud?.opacity, "Ink cloud failed to block sight")
	allocated += cloud

	patient.dna.add_mutation(/datum/mutation/city_stasis, MUTATION_SOURCE_MUTATOR)
	var/datum/action/cooldown/city_gene/stasis/stasis = locate() in patient.actions
	TEST_ASSERT_NOTNULL(stasis, "Stasis action missing")
	stasis.Activate()
	TEST_ASSERT(HAS_TRAIT(patient, TRAIT_STASIS), "Anabiosis did not start")
	SEND_SIGNAL(patient, COMSIG_CARBON_HELP_ACT, grabber)
	TEST_ASSERT(!HAS_TRAIT(patient, TRAIT_STASIS), "Assistance failed to wake the patient")
	TEST_ASSERT(!HAS_TRAIT(patient, TRAIT_HANDS_BLOCKED), "Assistance left hands blocked")

	patient = allocate(/mob/living/carbon/human/consistent, east)
	patient.dna.add_mutation(/datum/mutation/city_squeeze, MUTATION_SOURCE_MUTATOR)
	var/datum/action/cooldown/city_gene/squeeze/squeeze = locate() in patient.actions
	TEST_ASSERT_NOTNULL(squeeze, "Squeeze action missing")
	var/obj/item/pen/obstruction = allocate(/obj/item/pen, east)
	TEST_ASSERT(patient.put_in_active_hand(obstruction), "Cannot hold the test obstruction")
	squeeze.Activate()
	TEST_ASSERT(!HAS_TRAIT_FROM(patient, TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze"), "Squeeze allowed carrying equipment")
	TEST_ASSERT(patient.dropItemToGround(obstruction), "Could not put down the obstruction")
	squeeze.Activate()
	TEST_ASSERT(HAS_TRAIT_FROM(patient, TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze"), "Naked patient could not squeeze")
	var/obj/structure/mineral_door/wood/door = allocate(/obj/structure/mineral_door/wood, start)
	TEST_ASSERT(door.CanAllowThrough(patient, WEST), "Squeezed patient refused at a wooden door")
	patient.dna.remove_mutation(/datum/mutation/city_squeeze, GLOB.standard_mutation_sources)
	TEST_ASSERT(!HAS_TRAIT_FROM(patient, TRAIT_VENTCRAWLER_NUDE, "genetic_squeeze"), "Removing squeeze left the benefit")

/obj/item/organ/cp13_skin_test_implant
	name = "test skin implant"
	slot = ORGAN_SLOT_SKIN
	zone = BODY_ZONE_CHEST
	organ_flags = ORGAN_ROBOTIC

/datum/unit_test/cp13_biogenic_chromity
/datum/unit_test/cp13_biogenic_chromity/Run()
	var/list/cases = list(
		list(/obj/item/organ/biogenic_skin, list("A+", "A+", "A+", "A+"), 1),
		list(/obj/item/organ/biogenic_skin, list("A-", "A-", "A-", "A-"), -1),
		list(/obj/item/organ/liver, list("A+", "A+", "A+", "A+"), 1),
		list(/obj/item/organ/liver, list("A-", "A-", "A-", "A-"), -1),
		list(/obj/item/organ/biogenic_skin, list("A+", "A+", "G+", "G+"), 0.5),
		list(/obj/item/organ/liver, list("A+", "A+", "W+", "W+"), 0.5),
		list(/obj/item/organ/liver, list("A+", "A+", "G+", "G+"), 0.5),
		list(/obj/item/organ/liver, list("A+", "A+", "W-", "W-"), 1),
		list(/obj/item/organ/liver, list("A+", "A-", "W+", "W+"), 0),
		list(/obj/item/organ/liver, list("A0", "A0", "W0", "W0"), 0),
		list(/obj/item/organ/liver, list("N+", "N+", "W+", "W+"), 0),
		list(/obj/item/organ/liver, list("N-", "N-", "W-", "W-"), 0),
	)
	for(var/list/tissue_case in cases)
		var/tissue_type = tissue_case[1]
		var/expected = tissue_case[3]
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		var/baseline = patient.get_effective_chromity()
		var/list/base_metrics = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
		patient.mood = CYBERPSYCHOSIS_MIN_MOOD
		patient.chromity_overheat = baseline + 1
		TEST_ASSERT(patient.should_trigger_cyberpsychosis(), "Control does not cross the cyberpsychosis threshold")
		var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, tissue_case[2])
		var/obj/item/organ/graft = allocate(tissue_type)
		graft.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, tissue_type)
		TEST_ASSERT_EQUAL(graft.biogenic_tissue_bonuses[BIOGENIC_CHROMITY_GENE] || 0, expected, "Wrong A strength for [genome.describe()] in [tissue_type]")
		TEST_ASSERT(graft.Insert(patient, special = TRUE), "Chromity graft could not be implanted")
		var/chromity_delta = expected * BIOGENIC_CHROMITY_BONUS
		TEST_ASSERT_EQUAL(patient.get_effective_chromity(), baseline + chromity_delta, "A did not change the actual chrome threshold")
		TEST_ASSERT_EQUAL(patient.should_trigger_cyberpsychosis(), chromity_delta <= 1, "A did not change the cyberpsychosis gate")
		var/list/metrics = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
		TEST_ASSERT_EQUAL(metrics["chromityMax"], base_metrics["chromityMax"] + chromity_delta, "HUD missed the A chromity modifier")
		graft.Remove(patient, special = TRUE)
		TEST_ASSERT_EQUAL(patient.get_effective_chromity(), baseline, "Chrome threshold did not reset after removing the graft")

/datum/unit_test/cp13_biogenic_stacking
/datum/unit_test/cp13_biogenic_stacking/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/baseline = patient.get_effective_chromity()
	var/list/base_metrics = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
	var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("A+", "A+", "A+", "A+"))
	var/obj/item/organ/biogenic_skin/skin = allocate(/obj/item/organ/biogenic_skin)
	skin.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/biogenic_skin)
	TEST_ASSERT(skin.Insert(patient), "Skin graft rejected")
	var/obj/item/organ/liver/positive = allocate(/obj/item/organ/liver)
	positive.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/liver)
	TEST_ASSERT(positive.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Liver graft rejected")
	TEST_ASSERT_EQUAL(patient.get_effective_chromity() - baseline, 12, "Two full A+ sources did not stack past +6")
	var/list/metrics = cyberpunk_skill_interface_build_implant_metrics(patient, patient.mind)
	TEST_ASSERT_EQUAL(metrics["chromityMax"] - base_metrics["chromityMax"], 12, "Displayed limit did not include both grafts")
	positive.Remove(patient, special = TRUE)
	TEST_ASSERT_EQUAL(patient.get_effective_chromity() - baseline, 6, "Removing one source did not leave +6")
	genome.alleles = list("A-", "A-", "A-", "A-")
	genome.recalculate()
	var/obj/item/organ/liver/negative = allocate(/obj/item/organ/liver)
	negative.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/liver)
	TEST_ASSERT(negative.Insert(patient, special = TRUE), "Negative liver graft rejected")
	TEST_ASSERT_EQUAL(patient.get_effective_chromity(), baseline, "Opposite sources did not cancel")

/mob/living/carbon/human/consistent/cp13_strike_test_attacker/resolve_cyberpunk_precise_attack_zone(mob/living/target, desired_zone, accuracy, list/blacklisted_parts)
	return BODY_ZONE_CHEST

/datum/unit_test/cp13_biogenic_strike_damage
/datum/unit_test/cp13_biogenic_strike_damage/Run()
	var/list/punch_damage = list()
	var/list/boxing_damage = list()
	for(var/sign in list("0", "+", "-"))
		var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent/cp13_strike_test_attacker)
		var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human/consistent)
		var/obj/item/organ/biogenic_skin/skin = allocate(/obj/item/organ/biogenic_skin)
		var/allele = "S[sign]"
		var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
		skin.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/biogenic_skin)
		var/strength = attacker.get_attribute_value(ATTRIBUTE_STRENGTH)
		TEST_ASSERT(skin.Insert(attacker), "Could not install skin with [allele]")
		TEST_ASSERT_EQUAL(attacker.get_attribute_value(ATTRIBUTE_STRENGTH), strength, "[allele] modified the strength attribute")
		for(var/obj/item/bodypart/hand as anything in attacker.hand_bodyparts)
			hand.unarmed_damage_low = 8
			hand.unarmed_damage_high = 8
		ADD_TRAIT(attacker, TRAIT_PERFECT_ATTACKER, INNATE_TRAIT)
		attacker.set_combat_mode(TRUE)
		defender.attack_hand(attacker, list(RIGHT_CLICK = FALSE))
		punch_damage[sign] = defender.get_brute_loss()
		TEST_ASSERT(punch_damage[sign] > 0, "Ordinary strike did not land for [allele]")

		var/mob/living/carbon/human/sparring_partner = allocate(/mob/living/carbon/human/consistent)
		var/datum/martial_art/boxing/boxing = allocate(/datum/martial_art/boxing)
		boxing.harm_act(attacker, sparring_partner)
		boxing_damage[sign] = sparring_partner.get_stamina_loss()
		TEST_ASSERT(boxing_damage[sign] > 0, "Boxing strike did not land for [allele]")
	TEST_ASSERT(punch_damage["+"] > punch_damage["0"] && punch_damage["-"] < punch_damage["0"], "S did not adjust ordinary strike damage by sign")
	TEST_ASSERT(boxing_damage["+"] > boxing_damage["0"] && boxing_damage["-"] < boxing_damage["0"], "S did not adjust boxing strike damage by sign")

/datum/unit_test/cp13_biogenic_action_time
/datum/unit_test/cp13_biogenic_action_time/Run()
	var/action_time = 2.5 SECONDS
	var/list/cases = list(
		list(list("O0", "O0", "O0", "O0"), 1),
		list(list("O+", "O+", "O+", "O+"), 0.6),
		list(list("O-", "O-", "O-", "O-"), 1.4),
		list(list("O+", "O+", "X+", "X+"), 0.8),
	)
	for(var/list/action_case in cases)
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		patient.add_or_update_variable_actionspeed_modifier(/datum/actionspeed_modifier/base, multiplicative_slowdown = 1)
		var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, action_case[1])
		var/obj/item/organ/ears/graft = allocate(/obj/item/organ/ears)
		graft.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/ears)
		var/movement_delay = patient.cached_multiplicative_slowdown
		patient.changeNext_move(action_time)
		var/click_delay = patient.next_move - world.time
		TEST_ASSERT(graft.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "The O graft could not be implanted")
		TEST_ASSERT_EQUAL(patient.cached_multiplicative_slowdown, movement_delay, "O changed movement delay")
		patient.changeNext_move(action_time)
		TEST_ASSERT_EQUAL(patient.next_move - world.time, click_delay, "O changed click delay")
		patient.next_move = world.time

		var/base_duration = action_time * patient.cached_multiplicative_actions_slowdown * patient.get_city_cold_action_factor()
		TEST_ASSERT(base_duration > 0, "Test patient has no action wait")
		var/expected = base_duration * action_case[2]
		var/start_time = world.time
		TEST_ASSERT(do_after(patient, action_time, target = patient, progress = FALSE, hidden = TRUE), "Timed action was interrupted")
		var/elapsed = world.time - start_time
		TEST_ASSERT(abs(elapsed - expected) <= 0.25 SECONDS, "[genome.describe()] took [elapsed]ds, expected [expected]ds")

		var/deafness_time = 1 SECONDS
		var/sound_exposure = patient.soundbang_act(intensity = 10, stun_pwr = 0, damage_pwr = 0, deafen_pwr = deafness_time, send_sound = FALSE)
		TEST_ASSERT(sound_exposure > 0, "Test sound was blocked")
		TEST_ASSERT_EQUAL(graft.temporary_deafness, deafness_time * sound_exposure * graft.damage_multiplier, "O still changed temporary deafness")

		graft.Remove(patient, special = TRUE)
		TEST_ASSERT_EQUAL(patient.biogenic_factor(BIOGENIC_ACTION_TIME_GENE, BIOGENIC_ACTION_TIME_SCALE), 1, "Removing the O graft left its modifier active")

/datum/unit_test/cp13_biogenic_skin_slot
/datum/unit_test/cp13_biogenic_skin_slot/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/biogenic_skin/skin = allocate(/obj/item/organ/biogenic_skin)
	var/obj/item/organ/cp13_skin_test_implant/first = allocate(/obj/item/organ/cp13_skin_test_implant)
	var/obj/item/organ/cyberimp/utility/skull/opticamo_surface/second = allocate(/obj/item/organ/cyberimp/utility/skull/opticamo_surface)
	var/obj/item/organ/cyberimp/utility/skull/subdermal_armor/armor = allocate(/obj/item/organ/cyberimp/utility/skull/subdermal_armor)
	var/datum/surgery_operation/limb/organ_manipulation/surgery = allocate(/datum/surgery_operation/limb/organ_manipulation)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	TEST_ASSERT(first.Insert(patient), "Empty slot rejected artificial skin")
	TEST_ASSERT(!surgery.is_insert_available(chest, skin, BODY_ZONE_CHEST), "Surgery offered to overwrite artificial skin")
	TEST_ASSERT(!skin.Insert(patient, special = TRUE), "Quick insertion overwrote artificial skin")
	TEST_ASSERT(!second.Insert(patient, special = TRUE), "Quick insertion overwrote occupied skin slot")
	TEST_ASSERT(!patient.biogenic_skin_used, "Rejected graft consumed the one-time skin transplant")
	first.Remove(patient)
	TEST_ASSERT(armor.Insert(patient), "Baseline subdermal armor could not be installed")
	TEST_ASSERT(surgery.is_insert_available(chest, skin, BODY_ZONE_CHEST), "Available slot rejected biogenic skin in surgery")
	TEST_ASSERT(skin.Insert(patient), "Empty slot rejected biogenic skin")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_SKIN), skin, "Biogenic skin not tracked in the shared slot")
	TEST_ASSERT_NULL(armor.owner, "Existing subdermal armor was not rejected by the graft")
	TEST_ASSERT(!armor.Insert(patient), "Subdermal armor slipped in through the implant API")
	TEST_ASSERT(!surgery.is_insert_available(chest, second, BODY_ZONE_CHEST), "Surgery offered to overwrite biogenic skin")
	TEST_ASSERT(!second.Insert(patient, special = TRUE), "Artificial skin displaced biogenic skin")
	skin.Remove(patient)
	TEST_ASSERT(second.Insert(patient), "Artificial skin rejected after removing biogenic skin")
	second.Remove(patient)
	TEST_ASSERT(!skin.Insert(patient), "Removing skin reset the one-time biogenic graft limit")

/datum/unit_test/cp13_genome_sequencing/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
	var/obj/machinery/computer/dna_console/console = allocate(__IMPLIED_TYPE__, start)
	var/obj/machinery/dna_scannernew/scanner = allocate(__IMPLIED_TYPE__, get_step(start, NORTH))
	console.machine_stat &= ~NOPOWER
	console.is_operational = TRUE
	scanner.machine_stat &= ~NOPOWER
	scanner.is_operational = TRUE
	console.set_connected_scanner(scanner)
	patient.forceMove(scanner)
	scanner.occupant = patient
	scanner.state_open = FALSE
	var/list/params = list("patient" = REF(patient), "sourceSpecies" = SPECIES_HUMAN, "target" = SPECIES_FELINE)
	TEST_ASSERT_EQUAL(length(cp13_genome_species()), 10, "Unexpected sequencing targets.")
	TEST_ASSERT(!cp13_genome_species()[/datum/species/monkey] && !cp13_genome_species()[/datum/species/vulpkanin], "Unavailable forms in tissue catalogue.")
	TEST_ASSERT(!console.start_city_genome(patient, params), "Forged target worked without grafts.")

	var/obj/machinery/computer/biogenics/bench = allocate(__IMPLIED_TYPE__, start)
	bench.machine_stat &= ~NOPOWER
	for(var/synthetic_type in list(/datum/species/ipc, /datum/species/vox))
		TEST_ASSERT(!cp13_genome_species()[synthetic_type], "Synthetic [synthetic_type] appeared in the tissue catalogue.")
		var/mob/living/carbon/human/synthetic = allocate(/mob/living/carbon/human/consistent, start)
		synthetic.set_species(synthetic_type, pref_load = TRUE)
		TEST_ASSERT_EQUAL(synthetic.dna.species.type, synthetic_type, "Unable to create synthetic character.")
		var/obj/item/biogenic_sample/cartridge = allocate(__IMPLIED_TYPE__, start)
		TEST_ASSERT_EQUAL(cartridge.interact_with_atom(synthetic, synthetic), ITEM_INTERACT_BLOCKING, "Sampled a synthetic donor.")
		TEST_ASSERT(!cartridge.tissue_species && !cartridge.biogenic_genome, "Failed sampling filled the cartridge.")
		cartridge.tissue_species = synthetic_type
		cartridge.forceMove(bench)
		bench.sample = cartridge
		bench.growth_reagents.add_reagent(/datum/reagent/medicine/c2/synthflesh, 10)
		bench.growth_reagents.add_reagent(/datum/reagent/consumable/liquidgibs, 5)
		var/start_volume = bench.growth_reagents.total_volume
		bench.finish_growth(0, /obj/item/organ/biogenic_skin)
		TEST_ASSERT_EQUAL(bench.sample, cartridge, "Printing [synthetic_type] consumed its original cartridge.")
		TEST_ASSERT_EQUAL(bench.growth_reagents.total_volume, start_volume, "A stale synthetic sample consumed reagents.")
		bench.sample = null
		qdel(cartridge)
		var/obj/item/organ/biogenic_skin/bio_skin = allocate(__IMPLIED_TYPE__)
		bio_skin.cp13_donor_species = SPECIES_FELINE
		TEST_ASSERT(!bio_skin.Insert(synthetic, special = TRUE), "Synthetic accepted a biological donor skin.")
		qdel(bio_skin)
		var/obj/machinery/limbgrower/printer = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
		printer.selected_category = synthetic.dna.species.id
		printer.being_built = SSresearch.techweb_design_by_id("liztongue")
		printer.reagents.add_reagent(/datum/reagent/medicine/c2/synthflesh, 10)
		printer.build_item(list(/datum/reagent/medicine/c2/synthflesh = 10))
		TEST_ASSERT(printer.reagents.has_reagent(/datum/reagent/medicine/c2/synthflesh, 10), "A synthetic limb order consumed materials.")
		var/obj/item/organ/heart/grown_heart = allocate(__IMPLIED_TYPE__)
		grown_heart.apply_biogenic_sample(new /datum/biogenic_genome(/mob/living/basic/pet/cat))
		TEST_ASSERT(!grown_heart.Insert(synthetic, special = TRUE), "Synthetic accepted an animal genome.")
		var/obj/machinery/dna_infuser/infuser = allocate(__IMPLIED_TYPE__, start)
		var/mob/living/basic/pet/cat/source = allocate(__IMPLIED_TYPE__, infuser)
		TEST_ASSERT(!synthetic.can_infuse() && !synthetic.infuse_organ(GLOB.infuser_entries[/datum/infuser_entry/fly], source), "Synthetic accepted DNA infusion.")
		infuser.infusing_from = source
		synthetic.forceMove(infuser)
		infuser.occupant = synthetic
		infuser.state_open = FALSE
		infuser.start_infuse(synthetic)
		TEST_ASSERT(!infuser.infusing, "An infusion cycle started on a synthetic.")
		infuser.end_infuse(null, null, null)
		TEST_ASSERT(!QDELETED(source) && infuser.infusing_from == source, "An aborted cycle destroyed the source.")
	bench.sample = allocate(/obj/item/biogenic_sample, bench)
	bench.sample.tissue_species = /datum/species/human/felinid
	TEST_ASSERT(bench.ui_data(patient)["sample"]["tissueOnly"], "Humanoid DNA was treated as a cloneable animal.")
	bench.finish_growth(0, /obj/item/organ/biogenic_skin)
	var/obj/item/organ/biogenic_skin/skin = locate() in bench.drop_location()
	TEST_ASSERT(skin && skin.cp13_donor_species == SPECIES_FELINE, "The grown skin lost its donor.")
	allocated += skin
	TEST_ASSERT(skin.Insert(patient), "Could not install skin.")
	var/obj/item/organ/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	var/obj/item/organ/liver = patient.get_organ_slot(ORGAN_SLOT_LIVER)
	var/obj/item/organ/eyes = patient.get_organ_slot(ORGAN_SLOT_EYES)
	heart.cp13_donor_species = SPECIES_FELINE
	liver.cp13_donor_species = SPECIES_FELINE
	TEST_ASSERT_EQUAL(patient.dna.cp13_genome_mix()[SPECIES_FELINE], 50, "Skin, heart and liver should contribute 50%.")
	TEST_ASSERT(!console.start_city_genome(patient, params), "Tie should block conversion.")
	eyes.cp13_donor_species = SPECIES_FELINE
	var/list/view = console.city_genome_data(patient)
	TEST_ASSERT_EQUAL(view["graftLoad"], 28, "Expected skin 10, heart 8, liver 8 and eyes 2.")
	TEST_ASSERT_EQUAL(view["penalty"], 39, "55% donor DNA should add 11 to the organ load.")
	TEST_ASSERT_EQUAL(view["target"], SPECIES_FELINE, "Missing preview.")
	TEST_ASSERT_NULL(console.city_genome_end, "Preview started irradiation.")
	TEST_ASSERT(console.start_city_genome(patient, params), "Valid mix rejected.")
	TEST_ASSERT_EQUAL(console.city_genome_end, world.time + 30 SECONDS, "Wrong exposure duration.")
	TEST_ASSERT(!console.start_city_genome(patient, params), "Concurrent irradiation.")
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	var/baseline = chest.pain
	console.process_city_genome()
	TEST_ASSERT(chest.pain > baseline && patient.dna.species.id == SPECIES_HUMAN, "No pain or premature conversion.")
	eyes.cp13_donor_species = null
	console.process_city_genome()
	TEST_ASSERT_NULL(console.city_genome_end, "Changed composition did not abort.")
	eyes.cp13_donor_species = SPECIES_FELINE
	TEST_ASSERT(console.start_city_genome(patient, params), "Restart failed.")
	scanner.set_is_operational(FALSE)
	TEST_ASSERT_NULL(console.city_genome_end, "Power loss did not abort.")
	scanner.set_is_operational(TRUE)
	TEST_ASSERT(console.start_city_genome(patient, params), "Repowered scanner failed.")
	console.on_scanner_open()
	TEST_ASSERT_NULL(console.city_genome_end, "Door opening did not abort.")
	TEST_ASSERT(console.start_city_genome(patient, params), "Final exposure failed.")
	console.city_genome_end = world.time
	console.process_city_genome()
	TEST_ASSERT_EQUAL(patient.dna.species.id, SPECIES_FELINE, "Successful exposure did not convert.")
	TEST_ASSERT_EQUAL(console.city_genome_data(patient)["penalty"], 0, "Matching grafts still destabilize DNA.")

/datum/unit_test/cp13_genetics_appearance
/datum/unit_test/cp13_genetics_appearance/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human/consistent, start)
	var/obj/machinery/computer/dna_console/console = allocate(/obj/machinery/computer/dna_console, start)
	var/obj/machinery/dna_scannernew/scanner = allocate(/obj/machinery/dna_scannernew, get_step(start, NORTH))
	console.machine_stat &= ~NOPOWER
	scanner.machine_stat &= ~NOPOWER
	scanner.is_operational = TRUE
	patient.forceMove(scanner)
	scanner.occupant = patient
	scanner.state_open = FALSE
	console.connected_scanner = scanner
	var/enzymes = patient.dna.unique_enzymes
	var/features = patient.dna.unique_features
	var/patient_name = patient.real_name
	var/blood_type = patient.dna.blood_type
	var/list/view = console.city_appearance_data()
	TEST_ASSERT(view?["preview"], "Appearance panel has no patient preview")
	TEST_ASSERT(length(view["hairStyles"]), "Hair choices were not exposed to the UI")
	TEST_ASSERT_EQUAL(view["patient"], REF(patient), "Preview points at a different patient")
	TEST_ASSERT(!console.edit_city_appearance(other, list("patient" = REF(other), "field" = "hair", "value" = "Bald")), "Stale patient ref passed the action guard")
	var/list/cases = list("hair" = "Bald", "facial" = "Shaved", "skin" = "african2", "hairColor" = "#114488", "facialColor" = "#442255", "leftEye" = "#336699", "rightEye" = "#aa7744")
	for(var/field in cases)
		TEST_ASSERT(console.apply_city_appearance(patient.dna, field, cases[field]), "Cosmetic field refused [field]")
	TEST_ASSERT(!console.apply_city_appearance(patient.dna, "rightEye", "#oops"), "Invalid color was accepted")
	TEST_ASSERT(!console.apply_city_appearance(patient.dna, "skin", "invalid"), "Invalid skin tone was accepted")
	TEST_ASSERT(!console.apply_city_appearance(patient.dna, "name", "Forged"), "Cosmetic panel allowed changing identity")
	var/obj/item/bodypart/head = patient.get_bodypart(BODY_ZONE_HEAD)
	TEST_ASSERT_EQUAL(head.skin_tone, "african2", "The visible head retained its old skin tone")
	var/old_dir = patient.dir
	TEST_ASSERT(console.apply_city_appearance(patient.dna, "rotate", 90), "Preview rotation refused")
	TEST_ASSERT_EQUAL(patient.dir, old_dir, "Preview rotation turned the patient")
	TEST_ASSERT_EQUAL(console.city_appearance_direction, turn(SOUTH, 90), "Preview direction did not change")
	TEST_ASSERT(console.apply_city_appearance(patient.dna, "sprite_height", 1.1), "Valid sprite height refused")
	TEST_ASSERT_EQUAL(round(patient.preference_sprite_height, 0.01), 1.1, "Patient's sprite height was not applied")
	TEST_ASSERT(!console.apply_city_appearance(patient.dna, "sprite_width", 2), "Out-of-range sprite width accepted")
	view = console.city_appearance_data()
	for(var/field in cases)
		TEST_ASSERT_EQUAL(view[field], cases[field], "Rendered data mismatch for [field]")
	patient.set_eye_color("#000000")
	patient.set_haircolor("#000000")
	patient.skin_tone = "albino"
	patient.updateappearance()
	TEST_ASSERT_EQUAL(patient.eye_color_left, cases["leftEye"], "Left eye color did not survive DNA decode")
	TEST_ASSERT_EQUAL(patient.eye_color_right, cases["rightEye"], "Right eye color did not survive DNA decode")
	TEST_ASSERT_EQUAL(patient.hair_color, cases["hairColor"], "Hair color did not survive DNA decode")
	TEST_ASSERT_EQUAL(patient.skin_tone, cases["skin"], "Skin tone did not survive DNA decode")
	TEST_ASSERT_EQUAL(patient.dna.unique_enzymes, enzymes, "Cosmetics changed unique enzymes")
	TEST_ASSERT_EQUAL(patient.dna.unique_features, features, "Cosmetics changed species features")
	TEST_ASSERT_EQUAL(patient.dna.blood_type, blood_type, "Cosmetics changed blood type")
	TEST_ASSERT_EQUAL(patient.real_name, patient_name, "Cosmetics changed real name")
	scanner.state_open = TRUE
	TEST_ASSERT(!console.apply_city_appearance(patient.dna, "hair", "Bald"), "Open scanner accepted an edit")
	TEST_ASSERT_NULL(console.city_appearance_data(), "Open scanner kept serving a patient preview")

/datum/unit_test/cp13_biogenic_exposure
/datum/unit_test/cp13_biogenic_exposure/Run()
	var/mob/living/basic/pet/cat/cat = allocate(/mob/living/basic/pet/cat)
	var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, cat.type, list("A0", "B+", "C-", "D+"))
	cat.biogenic_genome = genome
	var/obj/item/reagent_containers/cup/beaker/biogenics/reagents = allocate(/obj/item/reagent_containers/cup/beaker/biogenics)
	reagents.reagents.expose(cat, INJECT)
	TEST_ASSERT_NOTEQUAL(genome.alleles[1], "A0", "Injected unstable mutagen did not change the sole neutral allele")
	TEST_ASSERT(findtextEx("AB", copytext(genome.alleles[1], 1, 2)), "Mutagen moved the allele by more than one position")
	TEST_ASSERT_EQUAL(jointext(genome.alleles.Copy(2), ","), "B+,C-,D+", "Mutagen changed signed alleles")
	var/result = genome.describe()
	SSradiation.irradiate(cat)
	TEST_ASSERT_EQUAL(genome.describe(), result, "Radiation bypassed the mutagen cooldown")
	cat.biogenic_mutagen_ready = 0
	genome.alleles = list("X0", "U+", "V-", "W+")
	genome.recalculate()
	TEST_ASSERT(SSradiation.irradiate(cat), "Radiation did not reach a living donor")
	TEST_ASSERT_NOTEQUAL(genome.alleles[1], "X0", "Radiation did not change the neutral allele")
	TEST_ASSERT(findtextEx("WXY", copytext(genome.alleles[1], 1, 2)), "Radiation moved the allele by more than one position")
	TEST_ASSERT_EQUAL(jointext(genome.alleles.Copy(2), ","), "U+,V-,W+", "Radiation changed signed alleles")
	var/mob/living/basic/pet/cat/unsampled = allocate(/mob/living/basic/pet/cat)
	SSradiation.irradiate(unsampled)
	TEST_ASSERT_NOTNULL(unsampled.biogenic_genome, "Fresh animal escaped the irradiation hook")

/datum/unit_test/cp13_biogenic_tissue_application
/datum/unit_test/cp13_biogenic_tissue_application/Run()
	var/list/tissues = list(/obj/item/organ/biogenic_skin, /obj/item/organ/lungs, /obj/item/organ/heart, /obj/item/organ/liver, /obj/item/organ/stomach, /obj/item/organ/ears, /obj/item/organ/eyes)
	var/obj/machinery/computer/biogenics/bench = allocate(/obj/machinery/computer/biogenics)
	bench.machine_stat &= ~NOPOWER
	var/alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	for(var/letter_index in 1 to 26)
		var/letter = copytext(alphabet, letter_index, letter_index + 1)
		for(var/sign in list("+", "-", "0"))
			var/allele = letter + sign
			var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
			var/tissue_type = /obj/item/organ/biogenic_skin
			if(sign != "0")
				for(var/candidate in tissues)
					var/list/profile = biogenic_tissue_profile(genome, candidate)
					if(profile[letter])
						tissue_type = candidate
						break
			var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
			var/obj/item/biogenic_sample/cartridge = allocate(/obj/item/biogenic_sample, bench)
			cartridge.biogenic_genome = genome
			bench.sample = cartridge
			bench.growth_reagents.add_reagent(/datum/reagent/medicine/c2/synthflesh, 10)
			bench.growth_reagents.add_reagent(/datum/reagent/consumable/liquidgibs, 5)
			bench.finish_growth(0, tissue_type)
			var/obj/item/organ/graft = locate(tissue_type) in bench.drop_location()
			TEST_ASSERT_NOTNULL(graft, "No tissue produced for [allele]")
			allocated += graft
			TEST_ASSERT(graft.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Implant rejected for [allele]")
			var/expected = sign == "+" ? 1 : (sign == "-" ? -1 : 0)
			TEST_ASSERT_EQUAL(patient.biogenic_gene_strength(letter), expected, "Incorrect in-body gene strength for [allele]")
			TEST_ASSERT_EQUAL(HAS_TRAIT(patient, TRAIT_NOBREATH), letter == "G" && expected >= 1, "Wrong NOBREATH state for [allele]")
			graft.Remove(patient, special = TRUE)
			TEST_ASSERT_EQUAL(patient.biogenic_gene_strength(letter), 0, "Effect persisted after removing [allele]")
			qdel(graft)
			qdel(patient)

/datum/unit_test/cp13_genetics_mutadone_sources
/datum/unit_test/cp13_genetics_mutadone_sources/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	patient.dna.generate_dna_blocks(cyberpunk_genetic_catalog() - /datum/mutation/farsight)
	patient.dna.add_mutation(/datum/mutation/farsight, list(MUTATION_SOURCE_GHOST_ROLE, MUTATION_SOURCE_ACTIVATED, MUTATION_SOURCE_MUTATOR))
	patient.dna.add_mutation(/datum/mutation/hulk/superhuman, MUTATION_SOURCE_GHOST_ROLE)
	patient.reagents.add_reagent(/datum/reagent/medicine/mutadone, 5)
	patient.reagents.metabolize(patient, 2)
	var/datum/mutation/remaining = patient.dna.get_mutation(/datum/mutation/farsight)
	TEST_ASSERT_NOTNULL(remaining, "Mutadone removed protected role mutation")
	TEST_ASSERT_EQUAL(jointext(remaining.sources, ","), MUTATION_SOURCE_GHOST_ROLE, "Mutadone did not remove both treatment-eligible sources")
	TEST_ASSERT(patient.dna.get_mutation(/datum/mutation/hulk/superhuman), "Superhuman did not survive from its live role source")

/datum/unit_test/cp13_biogenic_body_effects
/datum/unit_test/cp13_biogenic_body_effects/Run()
	var/mob/living/carbon/human/control = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/control_chest = control.get_bodypart(BODY_ZONE_CHEST)
	control_chest.receive_damage(brute = 4, burn = 4, forced = TRUE)
	var/normal_brute = control_chest.brute_dam
	var/normal_burn = control_chest.burn_dam
	TEST_ASSERT(normal_brute > 0 && normal_burn > 0, "Control takes no damage")
	TEST_ASSERT(control.spend_stamina(12, "run"), "Control could not run")
	var/normal_stamina = control.stamina
	var/obj/item/organ/liver/control_liver = control.get_organ_slot(ORGAN_SLOT_LIVER)
	control.apply_toxin_effects_to_organs(20)
	var/normal_liver_damage = control_liver.damage
	var/obj/item/organ/stomach/control_stomach = control.get_organ_slot(ORGAN_SLOT_STOMACH)
	var/normal_stomach_volume = control_stomach.reagents.maximum_volume
	for(var/sign in list("+", "-"))
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		var/obj/item/organ/biogenic_skin/skin = allocate(/obj/item/organ/biogenic_skin)
		var/datum/biogenic_genome/skin_genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("C[sign]", "V[sign]", "E[sign]", "E[sign]"))
		skin.biogenic_tissue_bonuses = biogenic_tissue_profile(skin_genome, /obj/item/organ/biogenic_skin)
		TEST_ASSERT(skin.Insert(patient), "Skin with three compatible genes refused [sign]")
		var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
		chest.receive_damage(brute = 4, burn = 4, forced = TRUE)
		TEST_ASSERT(sign == "+" ? chest.brute_dam < normal_brute : chest.brute_dam > normal_brute, "C[sign] did not change real limb damage")
		TEST_ASSERT(sign == "+" ? chest.burn_dam < normal_burn : chest.burn_dam > normal_burn, "V[sign] did not change real limb damage")
		TEST_ASSERT(patient.spend_stamina(12, "run"), "Graft patient could not run")
		TEST_ASSERT(sign == "+" ? patient.stamina > normal_stamina : patient.stamina < normal_stamina, "E[sign] did not change actual running cost")
		var/obj/item/organ/stomach/stomach = allocate(/obj/item/organ/stomach)
		var/datum/biogenic_genome/stomach_genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("J[sign]", "J[sign]", "K[sign]", "K[sign]"))
		stomach.biogenic_tissue_bonuses = biogenic_tissue_profile(stomach_genome, /obj/item/organ/stomach)
		stomach.biogenic_apply_organ_threshold()
		TEST_ASSERT(stomach.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Stomach refused [sign]")
		TEST_ASSERT(sign == "+" ? stomach.reagents.maximum_volume > normal_stomach_volume : stomach.reagents.maximum_volume < normal_stomach_volume, "J[sign] did not change stomach volume")
		var/obj/item/organ/liver/liver = allocate(/obj/item/organ/liver)
		var/datum/biogenic_genome/liver_genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list("N[sign]", "N[sign]", "W[sign]", "W[sign]"))
		liver.biogenic_tissue_bonuses = biogenic_tissue_profile(liver_genome, /obj/item/organ/liver)
		liver.biogenic_apply_organ_threshold()
		TEST_ASSERT(liver.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Liver refused [sign]")
		patient.apply_toxin_effects_to_organs(20)
		TEST_ASSERT(sign == "+" ? liver.damage < normal_liver_damage : liver.damage > normal_liver_damage, "W[sign] did not change actual liver damage")
		TEST_ASSERT(sign == "+" ? liver.high_threshold > control_liver.high_threshold : liver.high_threshold < control_liver.high_threshold, "N[sign] did not change actual organ failure threshold")

/mob/living/carbon/human/consistent/cp13_test_needs/uses_cyberpunk_survival_needs()
	return TRUE

/datum/unit_test/cp13_biogenic_physiology_signs
/datum/unit_test/cp13_biogenic_physiology_signs/Run()
	var/list/cases = list(
		"B" = /obj/item/organ/stomach,
		"D" = /obj/item/organ/stomach,
		"F" = /obj/item/organ/biogenic_skin,
		"G" = /obj/item/organ/lungs,
		"H" = /obj/item/organ/biogenic_skin,
		"I" = /obj/item/organ/liver,
		"K" = /obj/item/organ/stomach,
		"L" = /obj/item/organ/biogenic_skin,
		"M" = /obj/item/organ/biogenic_skin,
		"Q" = /obj/item/organ/biogenic_skin,
		"R" = /obj/item/organ/biogenic_skin,
		"T" = /obj/item/organ/biogenic_skin,
		"U" = /obj/item/organ/lungs,
		"X" = /obj/item/organ/ears,
		"Y" = /obj/item/organ/heart,
		"Z" = /obj/item/organ/biogenic_skin,
	)
	for(var/letter in cases)
		var/list/readings = list()
		var/tissue = cases[letter]
		for(var/sign in list("0", "+", "-"))
			var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent/cp13_test_needs)
			var/allele = letter + sign
			var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
			var/obj/item/organ/graft = allocate(tissue)
			graft.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, tissue)
			TEST_ASSERT(graft.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Could not implant [allele]")
			readings[sign] = measure_effect(patient, letter)
			TEST_ASSERT_NOTNULL(readings[sign], "No measurement for [allele]")
		TEST_ASSERT(readings["+"] < readings["0"] && readings["-"] > readings["0"], "[letter] readings [readings["+"]] / [readings["0"]] / [readings["-"]] are out of order")
		log_test("CP13_ALLELE | [letter] | [readings["+"]] | [readings["0"]] | [readings["-"]]")

/datum/unit_test/cp13_biogenic_physiology_signs/proc/measure_effect(mob/living/carbon/human/patient, letter)
	var/obj/item/bodypart/limb = patient.get_bodypart(BODY_ZONE_L_ARM)
	switch(letter)
		if("B", "D", "Z")
			patient.satiety = 300
			patient.hydration = 300
			patient.tireness = 300
			patient.drain_needs(120)
			switch(letter)
				if("B")
					return 300 - patient.satiety
				if("D")
					return 300 - patient.hydration
				if("Z")
					return 300 - patient.tireness
		if("F")
			patient.set_body_position(LYING_DOWN)
			patient.ZImpactDamage(get_turf(patient), 2)
			return patient.get_brute_loss()
		if("G")
			var/area/room = get_area(patient)
			var/starting_oxygen = room.oxygen_level
			var/starting_co2 = room.co2_level
			var/outdoor_state = room.cached_outdoor_state
			var/test_oxygen = 1
			room.oxygen_level = test_oxygen
			room.cached_outdoor_state = FALSE
			patient.breathe_from_area(2)
			var/consumed = test_oxygen - room.oxygen_level
			room.oxygen_level = starting_oxygen
			room.co2_level = starting_co2
			room.cached_outdoor_state = outdoor_state
			return consumed
		if("H")
			return limb.get_threshold_state(limb.max_damage * 0.4, 0.35, 0.6) + limb.get_threshold_state(limb.max_damage * 0.55, 0.35, 0.6)
		if("I")
			patient.reagents.add_reagent(/datum/reagent/medicine/spaceacillin, 10)
			patient.reagents.metabolize(patient, 2)
			return patient.reagents.get_reagent_amount(/datum/reagent/medicine/spaceacillin)
		if("K")
			var/obj/item/organ/liver/liver = patient.get_organ_slot(ORGAN_SLOT_LIVER)
			var/obj/item/organ/stomach/stomach = patient.get_organ_slot(ORGAN_SLOT_STOMACH)
			liver.toxTolerance = 10
			stomach.reagents.add_reagent(/datum/reagent/toxin, 8)
			patient.reagents.add_reagent(/datum/reagent/toxin, 4)
			patient.reagents.metabolize(patient, 2)
			return patient.get_tox_loss()
		if("L")
			limb.set_bodypart_pain(20)
			limb.handle_bodypart_pain(4)
			return limb.pain
		if("M")
			limb.add_bodypart_pain(20)
			return limb.pain
		if("Q")
			var/obj/item/bodypart/leg = patient.get_bodypart(BODY_ZONE_L_LEG)
			leg.force_wound_upwards(/datum/wound/blunt/bone/severe)
			var/datum/status_effect/limp/limp = patient.apply_status_effect(/datum/status_effect/limp)
			if(!limp)
				limp = patient.has_status_effect(/datum/status_effect/limp)
			if(limp)
				return limp.get_step_delay(limp.slowdown_left, 1)
		if("R")
			var/initial_stamina = patient.stamina
			patient.spend_stamina(12, "vertical_movement")
			return initial_stamina - patient.stamina
		if("T")
			var/datum/wound/burn/flesh/burn = limb.force_wound_upwards(/datum/wound/burn/flesh/severe)
			burn.handle_process(1)
			return burn.infection
		if("U")
			var/datum/status_effect/swimming/swimming = patient.apply_status_effect(/datum/status_effect/swimming, 20, 0)
			swimming.tick(5)
			return patient.get_stamina_loss()
		if("X")
			patient.soundbang_act(intensity = 10, stun_pwr = 2 SECONDS, damage_pwr = 0, deafen_pwr = 0, send_sound = FALSE)
			return patient.AmountKnockdown()
		if("Y")
			return patient.get_cyberpunk_stamina_regen_delay()

/datum/unit_test/cp13_biogenic_damage_variants
/datum/unit_test/cp13_biogenic_damage_variants/Run()
	var/list/damage_variants = list(
		BODYPART_DAMAGE_BLUNT = "C",
		BODYPART_DAMAGE_PIERCE = "C",
		BODYPART_DAMAGE_SLASH = "C",
		BODYPART_DAMAGE_HEAT = "V",
		BODYPART_DAMAGE_COLD = "V",
		BODYPART_DAMAGE_ACID = "V",
	)
	for(var/variant in damage_variants)
		var/letter = damage_variants[variant]
		var/list/readings = list()
		for(var/sign in list("0", "+", "-"))
			var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
			var/allele = letter + sign
			var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
			var/obj/item/organ/biogenic_skin/skin = allocate(/obj/item/organ/biogenic_skin)
			skin.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/biogenic_skin)
			TEST_ASSERT(skin.Insert(patient), "Could not implant [allele] for [variant]")
			if(letter == "C")
				patient.apply_damage(8, BRUTE, BODY_ZONE_L_ARM, forced = TRUE, wound_bonus = CANT_WOUND, brute_type = variant)
				readings[sign] = patient.get_brute_loss()
			else
				patient.apply_damage(8, BURN, BODY_ZONE_L_ARM, forced = TRUE, wound_bonus = CANT_WOUND, burn_type = variant)
				readings[sign] = patient.get_fire_loss()
		TEST_ASSERT(readings["+"] < readings["0"] && readings["-"] > readings["0"], "[letter] did not adjust [variant] by sign")
		log_test("CP13_DAMAGE | [variant] | [readings["+"]] | [readings["0"]] | [readings["-"]]")

/datum/unit_test/cp13_biogenic_flash_and_stun
	var/flash_length

/datum/unit_test/cp13_biogenic_flash_and_stun/Run()
	var/list/flashes = list()
	var/list/stuns = list()
	var/list/paralyzes = list()
	for(var/sign in list("0", "+", "-"))
		var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
		var/allele = "X[sign]"
		var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
		var/obj/item/organ/ears/graft = allocate(/obj/item/organ/ears)
		graft.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/ears)
		TEST_ASSERT(graft.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Could not implant [allele]")
		flash_length = null
		RegisterSignal(patient, COMSIG_MOB_FLASHED, PROC_REF(record_flash))
		TEST_ASSERT(patient.flash_act(length = 4 SECONDS), "Flash did not reach [allele]")
		UnregisterSignal(patient, COMSIG_MOB_FLASHED)
		TEST_ASSERT_NOTNULL(flash_length, "No flash duration for [allele]")
		flashes[sign] = flash_length
		patient.Stun(4 SECONDS)
		stuns[sign] = patient.AmountStun()
		patient.Paralyze(4 SECONDS)
		paralyzes[sign] = patient.AmountParalyzed()
	TEST_ASSERT(flashes["+"] < flashes["0"] && flashes["-"] > flashes["0"], "X did not adjust flash duration")
	TEST_ASSERT(stuns["+"] < stuns["0"] && stuns["-"] > stuns["0"], "X did not adjust stun duration")
	TEST_ASSERT(paralyzes["+"] < paralyzes["0"] && paralyzes["-"] > paralyzes["0"], "X did not adjust paralysis duration")

/datum/unit_test/cp13_biogenic_flash_and_stun/proc/record_flash(datum/source, intensity, override_blindness_check, affect_silicon, visual, type, length)
	SIGNAL_HANDLER
	flash_length = length

/datum/unit_test/cp13_biogenic_bloodloss_limit
/datum/unit_test/cp13_biogenic_bloodloss_limit/Run()
	for(var/sign in list("+", "-"))
		for(var/blood_delta in list(5, -5))
			var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
			var/obj/item/organ/heart/graft = allocate(/obj/item/organ/heart)
			var/allele = "P[sign]"
			var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
			graft.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/heart)
			TEST_ASSERT(graft.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Could not implant [allele]")
			ADD_TRAIT(patient, TRAIT_NOHUNGER, INNATE_TRAIT)
			patient.blood_volume = BLOOD_VOLUME_SURVIVE + blood_delta
			patient.handle_blood(1)
			TEST_ASSERT_EQUAL(patient.stat == DEAD, blood_delta < 0, "[allele] changed the lethal blood loss threshold")

	for(var/sign in list("+", "0", "-"))
		for(var/blood_delta in list(5, -5))
			var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
			var/obj/item/organ/heart/graft = allocate(/obj/item/organ/heart)
			var/allele = "P[sign]"
			var/datum/biogenic_genome/genome = allocate(/datum/biogenic_genome, /mob/living/basic/pet/cat, list(allele, allele, allele, allele))
			graft.biogenic_tissue_bonuses = biogenic_tissue_profile(genome, /obj/item/organ/heart)
			TEST_ASSERT(graft.Insert(patient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Could not implant [allele]")
			ADD_TRAIT(patient, TRAIT_NOHUNGER, INNATE_TRAIT)
			patient.blood_volume = BLOOD_VOLUME_SAFE + blood_delta
			patient.handle_blood(2000)
			var/expect_blur = sign == "-" || (sign == "0" && blood_delta < 0)
			TEST_ASSERT_EQUAL(!!patient.has_status_effect(/datum/status_effect/eye_blur), expect_blur, "[allele] did not shift the blood loss symptom threshold")

/datum/unit_test/cp13_biogenic_live_timers
/datum/unit_test/cp13_biogenic_live_timers/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/pair_turf = get_step(start, NORTH)
	var/turf/partner_turf = get_step(pair_turf, EAST)
	var/mob/living/basic/pet/cat/first = allocate(/mob/living/basic/pet/cat, pair_turf)
	var/mob/living/basic/pet/cat/second = allocate(/mob/living/basic/pet/cat, partner_turf)
	first.mobility_flags &= ~MOBILITY_MOVE
	second.mobility_flags &= ~MOBILITY_MOVE
	first.biogenic_genome = allocate(/datum/biogenic_genome, first.type, list("A+", "A+", "B+", "B+"))
	second.biogenic_genome = allocate(/datum/biogenic_genome, second.type, list("A-", "A-", "B0", "B0"))
	new /datum/biogenic_pair(first, second)
	var/list/benches = list()
	var/turf/bench_turf = start
	for(var/minutes_saved in 0 to 3)
		var/obj/machinery/computer/biogenics/bench = allocate(/obj/machinery/computer/biogenics, bench_turf)
		bench.use_power = NO_POWER_USE
		bench.machine_stat &= ~NOPOWER
		var/obj/item/biogenic_sample/cartridge = allocate(/obj/item/biogenic_sample, bench)
		cartridge.biogenic_genome = allocate(/datum/biogenic_genome, first.type, list("A+", "A+", "A+", "A+"))
		bench.sample = cartridge
		bench.begin_growth(minutes_saved)
		benches += bench
		bench_turf = get_step(bench_turf, EAST)

	var/list/tissues = list(/obj/item/organ/biogenic_skin, /obj/item/organ/lungs, /obj/item/organ/heart, /obj/item/organ/liver, /obj/item/organ/stomach, /obj/item/organ/ears, /obj/item/organ/eyes)
	var/list/tissue_benches = list()
	for(var/index in 1 to length(tissues))
		var/tissue = tissues[index]
		var/turf/growth_turf = locate(start.x + ((index - 1) % 4), start.y + 2 + floor((index - 1) / 4), start.z)
		var/obj/machinery/computer/biogenics/bench = allocate(/obj/machinery/computer/biogenics, growth_turf)
		bench.use_power = NO_POWER_USE
		bench.machine_stat &= ~NOPOWER
		var/obj/item/biogenic_sample/cartridge = allocate(/obj/item/biogenic_sample, bench)
		cartridge.biogenic_genome = allocate(/datum/biogenic_genome, first.type, list("G+", "N-", "X0", "R+"))
		bench.sample = cartridge
		bench.growth_reagents.add_reagent(/datum/reagent/medicine/c2/synthflesh, 10)
		bench.growth_reagents.add_reagent(/datum/reagent/consumable/liquidgibs, 5)
		bench.begin_growth(0, tissue)
		tissue_benches[tissue] = bench

	sleep(1 MINUTES + 2 SECONDS)
	var/mob/living/basic/pet/cat/child
	for(var/mob/living/basic/pet/cat/candidate in pair_turf)
		if(candidate != first)
			child = candidate
			allocated += child
	TEST_ASSERT_NOTNULL(child, "The real breeding timer did not produce offspring")
	TEST_ASSERT_EQUAL(child.biogenic_genome.describe(), "A0 / A0 · B+ / B+", "Timed offspring lost the neutral and positive crosses")
	for(var/index in 4 to 1 step -1)
		var/obj/machinery/computer/biogenics/bench = benches[index]
		if(bench.growth_timer)
			sleep(timeleft(bench.growth_timer) + 2 SECONDS)
		TEST_ASSERT_NULL(bench.sample, "Live growth timer failed at acceleration [index - 1]")
		var/mob/living/basic/pet/cat/clone = locate() in bench.drop_location()
		TEST_ASSERT_NOTNULL(clone, "Scheduled growth produced no clone")
		allocated += clone
		if(index == 1)
			TEST_ASSERT_EQUAL(clone.biogenic_genome.describe(), "A+ / A+ · A+ / A+", "Scheduled ordinary cloning changed DNA")
		if(index == 2)
			TEST_ASSERT_NOTEQUAL(clone.biogenic_genome.describe(), "A+ / A+ · A+ / A+", "Scheduled one-minute acceleration failed to mutate")
		for(var/allele in clone.biogenic_genome.alleles)
			TEST_ASSERT(findtextEx("ABCDEFG", copytext(allele, 1, 2)), "Accelerated clone exceeded its cumulative mutation span")

	for(var/tissue in tissue_benches)
		var/obj/machinery/computer/biogenics/bench = tissue_benches[tissue]
		TEST_ASSERT_NULL(bench.sample, "Live growth timer failed for [tissue]")
		var/obj/item/organ/graft = locate(tissue) in bench.drop_location()
		TEST_ASSERT_NOTNULL(graft, "Timed tissue growth produced no [tissue]")
		allocated += graft
		TEST_ASSERT_EQUAL(graft.biogenic_genome.describe(), "G+ / N- · X0 / R+", "Timed tissue growth changed the sample alleles")
		TEST_ASSERT_EQUAL(bench.growth_reagents.total_volume, 0, "Timed tissue growth consumed the wrong reagent amount")

#ifdef CP13_GENETICS_REAL_TIMERS
TEST_FOCUS(/datum/unit_test/cp13_biogenic_live_timers)
#endif
TEST_FOCUS(/datum/unit_test/cp13_biogenic_body_effects)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_pair_matrix)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_physiology_signs)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_damage_variants)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_flash_and_stun)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_bloodloss_limit)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_chromity)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_stacking)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_strike_damage)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_action_time)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_skin_slot)
TEST_FOCUS(/datum/unit_test/cp13_genetics_appearance)
TEST_FOCUS(/datum/unit_test/cp13_genome_sequencing)
TEST_FOCUS(/datum/unit_test/cp13_free_transplants)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_exposure)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_tissue_application)
TEST_FOCUS(/datum/unit_test/cp13_genetics_mutadone_sources)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_inheritance)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_growth)
TEST_FOCUS(/datum/unit_test/cp13_biogenic_effect_profiles)
TEST_FOCUS(/datum/unit_test/cp13_genetics_catalog)
TEST_FOCUS(/datum/unit_test/cp13_genetics_dose_and_treatment)
TEST_FOCUS(/datum/unit_test/cp13_genetics_attributes_and_makeup)
TEST_FOCUS(/datum/unit_test/cp13_genetics_actions)
#endif

/datum/unit_test/cp13_elf_organs/Run()
	if(!cyberpunk_genetics_map())
		return
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
	patient.set_species(/datum/species/cp13_dwarf)
	TEST_ASSERT_EQUAL(patient.get_blood_reagent(), /datum/reagent/blood/cp13_dwarf_beer, "No fermentation after changing species.")
	TEST_ASSERT(patient.cp13_has("cp13_bones", /obj/item/organ/cp13_bones), "Dwarf skeleton is missing.")
	TEST_ASSERT_EQUAL(patient.cp13_dwarf_defense(), 0.85, "Dwarf defense should require dense bones.")
	var/solo = patient.cp13_dwarf_strike()
	for(var/count in 1 to 4)
		var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human/consistent, get_step(start, NORTH))
		other.set_species(/datum/species/cp13_dwarf)
		TEST_ASSERT_EQUAL(patient.cp13_dwarf_strike(), count < 3 ? solo : solo * 2, "Dwarf group bonus threshold or stacking error.")
	var/obj/item/organ/dwarf_ears = patient.get_organ_slot(ORGAN_SLOT_EARS)
	dwarf_ears.Remove(patient)
	qdel(dwarf_ears)
	TEST_ASSERT_EQUAL(patient.cp13_dwarf_strike(), solo, "Group bonus survived ear removal.")
	var/obj/vehicle/sealed/car/car = allocate(/obj/vehicle/sealed/car, get_step(start, EAST))
	TEST_ASSERT(patient.cp13_can_tow_car(car), "Dwarf heart cannot tow a car.")
	TEST_ASSERT(!patient.cp13_can_tow_car(allocate(/obj/structure/table, start)), "Towing bonus applies to non-vehicles.")
	var/obj/item/organ/fermenter = patient.get_organ_slot(ORGAN_SLOT_LIVER)
	fermenter.Remove(patient)
	TEST_ASSERT_NOTEQUAL(patient.get_blood_reagent(), /datum/reagent/blood/cp13_dwarf_beer, "Beer blood persisted without its liver.")
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human/consistent, start)
	TEST_ASSERT(fermenter.Insert(recipient, special = TRUE, movement_flags = DELETE_IF_REPLACED), "Fermenter transplant failed.")
	TEST_ASSERT_EQUAL(recipient.get_blood_reagent(), /datum/reagent/blood/cp13_dwarf_beer, "Transplant did not change blood.")

	patient.set_species(/datum/species/ethereal)
	TEST_ASSERT(!patient.cp13_can_tow_car(car) && patient.cp13_dwarf_defense() == 1, "Dwarf organs leaked across forms.")
	TEST_ASSERT_EQUAL(patient.get_blood_reagent(), /datum/reagent/consumable/liquidelectricity, "Missing liquid electricity.")
	var/obj/item/organ/core = patient.get_organ_slot(ORGAN_SLOT_HEART)
	var/obj/item/organ/stomach = patient.get_organ_slot(ORGAN_SLOT_STOMACH)
	TEST_ASSERT(istype(core, /obj/item/organ/heart/cp13_light) && stomach?.cp13_parent == core, "No combined light heart and stomach.")
	TEST_ASSERT(patient.cp13_network_link() && patient.cp13_light_brain(), "Missing network organs.")
	TEST_ASSERT(patient.cp13_has(ORGAN_SLOT_EARS, /obj/item/organ/ears/cp13_elf) && patient.cp13_has(ORGAN_SLOT_EYES, /obj/item/organ/eyes/cp13_light), "Missing sensory organs.")
	var/datum/cyberspace_demon/program = allocate(/datum/cyberspace_demon)
	program.cooldown = 100
	program.activation_delay = 100
	TEST_ASSERT_EQUAL(program.get_effective_cooldown(patient), 80, "Parallel brain did not reduce cooldown.")
	TEST_ASSERT_EQUAL(program.get_effective_activation_delay(patient), 80, "Parallel brain did not reduce activation time.")

	patient.set_species(/datum/species/ethereal/cp13_twilight)
	TEST_ASSERT(!patient.cp13_light_brain(), "Parallel brain leaked after transformation.")
	TEST_ASSERT_EQUAL(program.get_effective_cooldown(patient), 100, "Cooldown persisted without a light brain.")
	TEST_ASSERT(HAS_TRAIT(patient, TRAIT_SHOCKIMMUNE), "Missing dielectric skin.")
	var/obj/item/organ/heart/ethereal/cp13_twilight/twilight = patient.get_organ_slot(ORGAN_SLOT_HEART)
	var/obj/item/organ/stomach/ethereal/cp13_twilight/capacitor = patient.get_organ_slot(ORGAN_SLOT_STOMACH)
	TEST_ASSERT(istype(twilight) && istype(capacitor), "Missing twilight anatomy.")
	capacitor.adjust_charge(-ETHEREAL_CHARGE_DANGEROUS)
	TEST_ASSERT(!twilight.can_crystallize(), "Empty capacitor allowed resurrection.")
	capacitor.adjust_charge(STANDARD_ETHEREAL_CHARGE)
	TEST_ASSERT(twilight.can_crystallize(), "Charged core cannot crystallize.")
	capacitor.Remove(patient)
	qdel(capacitor)
	TEST_ASSERT(!twilight.can_crystallize(), "Missing capacitor allowed resurrection.")
	patient.set_species(/datum/species/human)
	TEST_ASSERT(!HAS_TRAIT(patient, TRAIT_SHOCKIMMUNE) && !HAS_TRAIT(patient, "elf_network_diet"), "Organ traits leaked into a human.")

/datum/unit_test/cp13_rezomer_organs/Run()
	if(!cyberpunk_genetics_map())
		return
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	patient.set_species(/datum/species/resomi/cp13_rezomer)
	var/obj/item/organ/heart/cp13_rezomer/core = patient.get_organ_slot(ORGAN_SLOT_HEART)
	var/obj/item/organ/filter = patient.get_organ_slot(ORGAN_SLOT_LIVER)
	var/obj/item/organ/stomach/cp13_rezomer/stomach = patient.get_organ_slot(ORGAN_SLOT_STOMACH)
	TEST_ASSERT(istype(core) && filter?.cp13_parent == core, "The nanomatrix must also filter blood.")
	TEST_ASSERT_EQUAL(patient.get_blood_reagent(), /datum/reagent/blood/cp13_nano, "Missing nanoblood.")
	TEST_ASSERT(istype(stomach) && patient.cp13_has("cp13_muscles", /obj/item/organ/cp13_rezomer_muscles), "Missing thermal stomach or muscles.")
	TEST_ASSERT(patient.cp13_has(ORGAN_SLOT_SKIN, /obj/item/organ/biogenic_skin/cp13_rezomer), "Missing optical skin.")
	patient.chameleon_bonus = 100
	patient.start_stealth()
	TEST_ASSERT(patient.chameleon >= 2 * STEALTH_CHAMELEON_FADE_RATE, "Optical skin did not accelerate camouflage.")
	patient.end_stealth()
	patient.adjust_brute_loss(8)
	// Brute damage can also injure a random internal organ. Set the
	// thermal test's baseline after that hit, before the first life tick.
	core.set_organ_damage(8)
	var/before = patient.get_brute_loss()
	stomach.on_life(1)
	TEST_ASSERT_EQUAL(core.damage, 8, "Thermal healing triggered at normal temperature.")
	patient.bodytemperature = patient.get_body_temp_normal() + 21
	stomach.on_life(1)
	TEST_ASSERT(core.damage < 8 && core.damage == filter.damage && patient.get_brute_loss() < before, "Heat failed to repair the body and shared organs.")
	patient.cp13_repair_rezomer(10)
	TEST_ASSERT_EQUAL(core.damage, 0, "Welding failed to repair the nanomatrix.")
	patient.set_species(/datum/species/human)
	TEST_ASSERT_NOTEQUAL(patient.get_blood_reagent(), /datum/reagent/blood/cp13_nano, "Nanoblood persisted without its filter.")
	TEST_ASSERT(!patient.get_organ_slot("cp13_muscles") && !patient.cp13_has(ORGAN_SLOT_SKIN, /obj/item/organ/biogenic_skin/cp13_rezomer), "Rezomer organs leaked into a human.")

/datum/unit_test/cp13_balance/Run()
	if(!cyberpunk_genetics_map())
		return
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, start)
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human/consistent, get_step(start, EAST))
	patient.mind_initialize()
	patient.mind.key = "cp13balance"
	patient.set_species(/datum/species/cp13_dwarf)
	TEST_ASSERT_EQUAL(patient.cp13_machine_assembly_time(), 1.2, "Dense bones should slow assembly.")
	TEST_ASSERT_EQUAL(recipient.cp13_machine_assembly_time(), 1, "Human assembly changed.")
	patient.set_species(/datum/species/ethereal/cp13_twilight)
	TEST_ASSERT_EQUAL(patient.cp13_machine_assembly_time(), 1, "Assembly penalty survived the skeleton.")
	patient.dna.humanoidity_genetic_penalty = 20
	patient.dna.update_humanoidity(FALSE)
	TEST_ASSERT_EQUAL(patient.dna.humanoidity, HUMANOIDITY_DEFAULT - 25, "Twilight stress should amplify genetic penalties.")
	patient.dna.humanoidity_genetic_penalty = 0
	patient.set_species(/datum/species/skrell)
	var/obj/item/organ/cp13_bladder/bladder = patient.get_organ_slot("cp13_bladder")
	bladder.moisture = 0
	TEST_ASSERT(patient.cp13_dry_gills(), "Expected a dry skrell.")
	var/obj/item/clothing/suit/cp13_water/suit = allocate(/obj/item/clothing/suit/cp13_water)
	patient.equip_to_slot_if_possible(suit, ITEM_SLOT_OCLOTHING)
	bladder.on_life(1)
	TEST_ASSERT(!patient.cp13_dry_gills() && bladder.moisture == 3, "Worn water suit failed to replenish moisture.")
	patient.dropItemToGround(suit)
	bladder.on_life(3)
	TEST_ASSERT(patient.cp13_dry_gills(), "Discarded suit still works.")
	var/obj/item/organ/cp13_throat/throat = patient.get_organ_slot("cp13_throat")
	var/datum/action/item_action/organ_action/cp13_inflate/inflate = locate() in throat.actions
	patient.satiety = 100
	TEST_ASSERT(inflate && throat.ui_action_click(patient, inflate), "Cannot prepare a strike.")
	TEST_ASSERT(throat.inflated && patient.satiety == 80 && COOLDOWN_FINISHED(throat, inflate_delay), "Charging triggered cooldown or spent wrong amount.")
	var/obj/item/bodypart/chest = recipient.get_bodypart(BODY_ZONE_CHEST)
	SEND_SIGNAL(patient, COMSIG_HUMAN_PUNCHED, recipient, 0, BRUTE, chest, 0, FALSE, NONE)
	TEST_ASSERT(throat.inflated, "Miss expended a strike.")
	SEND_SIGNAL(patient, COMSIG_HUMAN_PUNCHED, recipient, 5, BRUTE, chest, 100, FALSE, NONE)
	TEST_ASSERT(throat.inflated, "Fully blocked strike expended a charge.")
	SEND_SIGNAL(patient, COMSIG_HUMAN_PUNCHED, recipient, 5, BRUTE, chest, 0, FALSE, NONE)
	TEST_ASSERT(!throat.inflated && !COOLDOWN_FINISHED(throat, inflate_delay) && !throat.ui_action_click(patient, inflate), "Hit failed to start cooldown.")
	var/baseline = recipient.dna.humanoidity
	throat.Remove(patient)
	throat.Insert(recipient)
	TEST_ASSERT(recipient.cp13_has("cp13_throat", /obj/item/organ/cp13_throat), "Failed real transplant.")
	TEST_ASSERT_EQUAL(recipient.dna.cp13_genome_mix()[SPECIES_HUMAN], 100, "Accessory organ added donor DNA.")
	TEST_ASSERT_EQUAL(throat.cp13_graft_load(SPECIES_HUMAN), 4, "Foreign gland did not retain its donor and load.")
	// Organ movement schedules one recalculation after all slots have settled.
	sleep(1 SECONDS)
	TEST_ASSERT_EQUAL(recipient.dna.humanoidity, baseline - 4, "No load for a zero-share foreign gland.")
	throat.Remove(recipient)
	qdel(throat)
	sleep(1 SECONDS)
	TEST_ASSERT_EQUAL(recipient.dna.humanoidity, baseline, "Extraction left a penalty.")
	patient.set_species(/datum/species/cp13_axian/phoronoid)
	var/obj/item/organ/lungs/cp13_phoron/gills = patient.get_organ_slot(ORGAN_SLOT_LUNGS)
	var/datum/action/cooldown/cp13_swim_lunge/swim = locate() in gills.actions
	TEST_ASSERT(swim && !swim.can_swim(patient, start), "Missing swim action or swimming on land.")
	TEST_ASSERT_EQUAL(gills.air_penalty(), -2, "Phoronoid breathing oxygen has no penalty.")
	var/air_value = patient.get_cyberpunk_status_attribute_modifier("strength")
	var/datum/gas_effect/plasma/gas = new
	var/obj/effect/gas_cloud/cloud = new(start, gas, 20)
	TEST_ASSERT(swim.can_swim(patient, start) && !swim.can_swim(recipient, start), "Phoron swim not bound to gills.")
	TEST_ASSERT_EQUAL(patient.get_cyberpunk_status_attribute_modifier("strength"), air_value + 2, "Penalty persisted in phoron.")
	qdel(cloud)
	qdel(gas)
	patient.set_species(/datum/species/moth)
	TEST_ASSERT_EQUAL(patient.cp13_elemental_multiplier(BODYPART_DAMAGE_HEAT), 1.5, "Moth heat weakness missing.")
	TEST_ASSERT_EQUAL(patient.cp13_elemental_multiplier(BODYPART_DAMAGE_ACID), 1, "Moth acid damage changed.")
	patient.set_species(/datum/species/jelly/slime)
	var/obj/item/organ/heart/cp13_slime/core = patient.get_organ_slot(ORGAN_SLOT_HEART)
	core.cp13_donor_species = patient.dna.species.id
	TEST_ASSERT_EQUAL(core.cp13_graft_load(patient.dna.species.id), 0, "Native core was taxed.")
	TEST_ASSERT_EQUAL(core.cp13_graft_load(SPECIES_HUMAN), 15, "Compound core must be billed once.")
