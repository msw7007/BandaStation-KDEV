/datum/blood_type/skrell
	name = BLOOD_TYPE_SKRELL
	color = BLOOD_COLOR_SKRELL
	compatible_types = list(
		/datum/blood_type/skrell,
	)

/obj/item/reagent_containers/blood/skrell
	blood_type = BLOOD_TYPE_SKRELL

/datum/blood_type/moth
	name = BLOOD_TYPE_MOTH
	color = BLOOD_COLOR_MOTH
	compatible_types = list(
		/datum/blood_type/moth,
	)

/obj/item/reagent_containers/blood/moth
	blood_type = BLOOD_TYPE_MOTH

/datum/blood_type/cp13_dwarf_beer
	name = "Пиво"
	color = "#c58b34"
	reagent_type = /datum/reagent/blood/cp13_dwarf_beer
	restoration_chem = /datum/reagent/consumable/ethanol/beer

/datum/reagent/blood/cp13_dwarf_beer
	name = "Дварфское пиво"
	description = "Янтарная кровь дварфа, пригодная для переливания."
	color = "#c58b34"

/obj/item/reagent_containers/blood/cp13_dwarf_beer
	blood_type = "Пиво"

/datum/blood_type/cp13_nano
	name = "Нанокровь"
	color = "#56b8c4"
	reagent_type = /datum/reagent/blood/cp13_nano
	compatible_types = list(/datum/blood_type/cp13_nano)

/datum/reagent/blood/cp13_nano
	name = "Нанокровь"
	description = "Подвижная взвесь нанитов из сердечной матрицы резомера."
	color = "#56b8c4"

/obj/item/reagent_containers/blood/cp13_nano
	blood_type = "Нанокровь"
