/datum/reagent/mutationtoxin/vulpkanin
	name = "Vulpkanin Mutation Toxin"
	description = "Мутационный токсин для превращения в вульпканина."
	color = "#949494"
	race = /datum/species/vulpkanin
	taste_description = "шерсти"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED

/datum/chemical_reaction/slime/slimevulpkanin
	results = list(/datum/reagent/mutationtoxin/vulpkanin = 1)
	required_reagents = list(/datum/reagent/consumable/nutriment/protein = 1)
	required_container = /obj/item/slime_extract/green

/datum/reagent/mutationtoxin/tajaran
	name = "Tajaran Mutation Toxin"
	description = "Мутационный токсин для превращения в таяр."
	color = "#949494"
	race = /datum/species/tajaran
	taste_description = "шерсти"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED

/datum/chemical_reaction/slime/slimetajaran
	results = list(/datum/reagent/mutationtoxin/tajaran = 1)
	required_reagents = list(/datum/reagent/consumable/cream = 1)
	required_container = /obj/item/slime_extract/green

/datum/chemical_reaction/slime/slimevulpkanin/pre_reaction_other_checks(datum/reagents/holder)
	return !cyberpunk_genetics_map() && ..()

/datum/chemical_reaction/slime/slimetajaran/pre_reaction_other_checks(datum/reagents/holder)
	return !cyberpunk_genetics_map() && ..()

/// Only these transformations are available from the CP13 field separator.
/// Labels are also printed on the bottle. Paid species and unstable forms
/// have old TG reagents, so the same allowlist is checked again at metabolism.
/proc/cp13_mutatoxin_catalog()
	var/static/list/catalog = list(
		"Человек" = /datum/reagent/mutationtoxin,
		"Дворф" = /datum/reagent/mutationtoxin/cp13_dwarf,
		"Светлый эльфириал" = /datum/reagent/mutationtoxin/ethereal,
		"Сумрачный эльфириал" = /datum/reagent/mutationtoxin/cp13_twilight,
		"Фелинид" = /datum/reagent/mutationtoxin/felinid,
		"Кицунэ" = /datum/reagent/mutationtoxin/cp13_kitsune,
		"Лизардман" = /datum/reagent/mutationtoxin/lizard,
		"Фороноид" = /datum/reagent/mutationtoxin/cp13_phoronoid,
		"Скреллорид" = /datum/reagent/mutationtoxin/cp13_skrell,
		"Воксид" = /datum/reagent/mutationtoxin/cp13_vox,
		"КПБ" = /datum/reagent/mutationtoxin/cp13_ipc,
		"Мольперсон" = /datum/reagent/mutationtoxin/moth,
	)
	return catalog

/datum/reagent/mutationtoxin/proc/cp13_permitted()
	var/static/list/allowed = list()
	if(!length(allowed))
		var/list/catalog = cp13_mutatoxin_catalog()
		for(var/label in catalog)
			var/datum/reagent/mutationtoxin/path = catalog[label]
			allowed[path] = initial(path.race)
	return allowed[type] == race && !isnull(race)

/datum/reagent/mutationtoxin/cp13_dwarf
	name = "Мутатоксин дворфа"
	description = "Преобразует организм в тело дворфа."
	race = /datum/species/cp13_dwarf
	color = "#dd974e"

/datum/reagent/mutationtoxin/cp13_twilight
	name = "Мутатоксин сумрачного эльфириала"
	description = "Формирует кристаллическое тело сумрачного эльфириала."
	race = /datum/species/ethereal/cp13_twilight
	color = "#a278cf"

/datum/reagent/mutationtoxin/cp13_kitsune
	name = "Мутатоксин кицунэ"
	description = "Преобразует организм в тело кицунэ."
	race = /datum/species/human/cp13_kitsune
	color = "#ed7149"

/datum/reagent/mutationtoxin/cp13_phoronoid
	name = "Мутатоксин фороноида"
	description = "Преобразует организм в тело фороноида."
	race = /datum/species/cp13_axian/phoronoid
	color = "#924bc8"

/datum/reagent/mutationtoxin/cp13_skrell
	name = "Мутатоксин скреллорида"
	description = "Преобразует организм в тело скреллорида."
	race = /datum/species/skrell
	color = "#75d4c9"

/datum/reagent/mutationtoxin/cp13_vox
	name = "Мутатоксин воксида"
	description = "Преобразует организм в тело воксида."
	race = /datum/species/vox
	color = "#8ab67a"

/datum/reagent/mutationtoxin/cp13_ipc
	name = "Мутатоксин КПБ"
	description = "Заменяет биологическое тело синтетическим корпусом КПБ."
	race = /datum/species/ipc
	color = "#91acc8"

/// Found only in an overmap slime farm. There is no printable board or recipe.
/obj/machinery/cp13_mutatoxin_station
	name = "полевой сепаратор мутатоксинов"
	desc = "Вставьте активный экстракт слайма и выберите вид. Изменится только текущее тело, до конца раунда."
	icon = 'icons/obj/machines/biogenerator.dmi'
	icon_state = "biogenerator"
	density = TRUE
	anchored = TRUE
	use_power = NO_POWER_USE
	processing_flags = NONE
	circuit = null

/obj/machinery/cp13_mutatoxin_station/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(user.combat_mode || !istype(tool, /obj/item/slime_extract))
		return ..()
	var/obj/item/slime_extract/sample = tool
	if(!is_operational || sample.extract_uses <= 0 || sample.qdel_timer)
		balloon_alert(user, "нужен активный экстракт")
		return ITEM_INTERACT_FAILURE
	var/choice = tgui_input_list(user, "Экстракт будет израсходован. Превращение действует до конца раунда.", name, cp13_mutatoxin_catalog())
	if(!choice || !separate_sample(user, sample, choice))
		return ITEM_INTERACT_FAILURE
	balloon_alert(user, "флакон готов")
	return ITEM_INTERACT_SUCCESS

/obj/machinery/cp13_mutatoxin_station/proc/separate_sample(mob/living/user, obj/item/slime_extract/sample, choice)
	if(!cyberpunk_genetics_map() || QDELETED(src) || !is_operational || !isturf(loc) || QDELETED(user) || !user.Adjacent(src) || user.incapacitated)
		return
	if(QDELETED(sample) || !istype(sample) || !user.is_holding(sample) || sample.extract_uses <= 0 || sample.qdel_timer || !istext(choice))
		return
	var/reagent_type = cp13_mutatoxin_catalog()[choice]
	if(!reagent_type || !user.transferItemToLoc(sample, src))
		return
	qdel(sample)
	var/obj/item/reagent_containers/cup/bottle/vial = new(drop_location())
	vial.name = "мутатоксин «[choice]»"
	vial.desc = "Меняет вид тела до конца раунда. Не открывает вид в настройках персонажа."
	vial.reagents.add_reagent(reagent_type, 10)
	user.put_in_hands(vial)
	return vial
