///Holds a biological sample which can then be put into the growing vat
/obj/item/petri_dish
	name = "petri dish"
	desc = "This makes you feel well-cultured."
	icon = 'icons/obj/science/vatgrowing.dmi'
	icon_state = "petri_dish"
	w_class = WEIGHT_CLASS_TINY
	///The sample stored on the dish
	var/datum/biological_sample/sample

/obj/item/petri_dish/Destroy()
	. = ..()
	QDEL_NULL(sample)

/obj/item/petri_dish/vv_edit_var(vname, vval)
	. = ..()
	if(vname == NAMEOF(src, sample))
		update_appearance()

/obj/item/petri_dish/examine(mob/user)
	. = ..()
	if(!sample)
		if(cyberpunk_genetics_map())
			. += span_notice("Внесите генотип картриджем биогеники. Вторым картриджем можно скрестить культуру.")
		return
	. += span_notice("You can see the following micro-organisms:")
	for(var/i in sample.micro_organisms)
		var/datum/micro_organism/MO = i
		. += MO.get_details()

/obj/item/petri_dish/wash(clean_types)
	. = ..()
	QDEL_NULL(sample)
	update_appearance()

/obj/item/petri_dish/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/biogenic_sample))
		return ..()
	var/obj/item/biogenic_sample/cartridge = tool
	if(!cartridge.biogenic_genome)
		balloon_alert(user, "картридж пуст")
		return ITEM_INTERACT_FAILURE
	var/datum/micro_organism/cell_line/biogenic/culture = sample?.get_biogenic_culture()
	if(sample && (!culture || culture.crossed))
		balloon_alert(user, "чашка уже занята")
		return ITEM_INTERACT_FAILURE
	if(culture)
		culture.crossed = TRUE
		culture.set_genome(culture.genome.cross_with(cartridge.biogenic_genome, culture.genome.donor_type))
		to_chat(user, span_notice("Гибридная культура готова к росту в чане. Генотип [culture.genome.describe()]."))
	else
		culture = new
		culture.set_genome(cartridge.biogenic_genome.copy_genome())
		var/datum/biological_sample/new_sample = new
		new_sample.micro_organisms += culture
		deposit_sample(user, new_sample)
		to_chat(user, span_notice("Добавьте вторую пробу для скрещивания или перенесите эту культуру в чан."))
	cartridge.biogenic_genome = null
	cartridge.name = initial(cartridge.name)
	return ITEM_INTERACT_SUCCESS

/obj/item/petri_dish/update_overlays()
	. = ..()
	if(!sample)
		return
	var/reagentcolor = sample.sample_color
	var/mutable_appearance/base_overlay = mutable_appearance(icon, "petri_dish_overlay", appearance_flags = RESET_COLOR|KEEP_APART)
	base_overlay.color = reagentcolor
	. += base_overlay
	var/mutable_appearance/overlay2 = mutable_appearance(icon, "petri_dish_overlay2")
	. += overlay2

/obj/item/petri_dish/proc/deposit_sample(user, datum/biological_sample/deposited_sample)
	sample = deposited_sample
	to_chat(user, span_notice("You deposit a sample into [src]."))
	update_appearance()

/// Petri dish with random sample already in it.
/obj/item/petri_dish/random
	var/static/list/possible_samples = list(
		list(CELL_LINE_TABLE_CORGI, CELL_VIRUS_TABLE_GENERIC_MOB, 1, 5),
		list(CELL_LINE_TABLE_SNAKE, CELL_VIRUS_TABLE_GENERIC_MOB, 1, 5),
		list(CELL_LINE_TABLE_COCKROACH, CELL_VIRUS_TABLE_GENERIC_MOB, 1, 7),
		list(CELL_LINE_TABLE_BLOBBERNAUT, CELL_VIRUS_TABLE_GENERIC_MOB, 1, 5)
	)
	name = "basic sample petri dish"

/obj/item/petri_dish/random/Initialize(mapload)
	. = ..()
	var/list/chosen = pick(possible_samples)
	sample = new
	sample.GenerateSample(chosen[1],chosen[2],chosen[3],chosen[4])
	update_appearance()
