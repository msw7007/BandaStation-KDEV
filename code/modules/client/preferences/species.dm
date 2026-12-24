/// Species preference
/datum/preference/choiced/species
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "species"
	priority = PREFERENCE_PRIORITY_SPECIES
	randomize_by_default = FALSE

/datum/preference/choiced/species/deserialize(input, datum/preferences/preferences)
	if(preferences && cyberpunk_genetics_map() && !cp13_species_available(input, preferences.cp13_species_progress()))
		return /datum/species/human
	return GLOB.species_list[sanitize_inlist(input, get_choices_serialized(), SPECIES_HUMAN)]

/datum/preference/choiced/species/is_valid(value, datum/preferences/preferences)
	if(!..())
		return FALSE
	return !preferences || !cyberpunk_genetics_map() || cp13_species_available(serialize(value), preferences.cp13_species_progress())

/datum/preference/choiced/species/serialize(input)
	var/datum/species/species = input
	return initial(species.id)

/datum/preference/choiced/species/create_default_value()
	return /datum/species/human

/datum/preference/choiced/species/create_random_value(datum/preferences/preferences)
	if(cyberpunk_genetics_map())
		var/list/possible = list()
		var/list/progress = preferences?.cp13_species_progress()
		for(var/species_id in cp13_species_catalog())
			if(cp13_species_available(species_id, progress))
				possible += GLOB.species_list[species_id]
		return pick(possible)
	return pick(get_choices())

/datum/preference/choiced/species/init_possible_values()
	var/list/values = list()

	for (var/species_id in cp13_setup_species())
		values += GLOB.species_list[species_id]

	return values

/datum/preference/choiced/species/apply_to_human(mob/living/carbon/human/target, value)
	target.set_species(value, icon_update = FALSE, pref_load = TRUE)

/datum/preference/choiced/species/compile_constant_data()
	var/list/data = list()

	for (var/species_id in cp13_setup_species())
		var/species_type = GLOB.species_list[species_id]
		var/datum/species/species = GLOB.species_prototypes[species_type]

		data[species_id] = list()
		data[species_id]["name"] = species.name
		data[species_id]["family"] = species.cyberpunk_species_family
		data[species_id]["city_trait"] = species.cyberpunk_species_trait
		data[species_id]["sprite_width"] = species.cyberpunk_sprite_width
		data[species_id]["sprite_height"] = species.cyberpunk_sprite_height
		data[species_id]["desc"] = species.get_species_description()
		data[species_id]["lore"] = species.get_species_lore()
		data[species_id]["icon"] = sanitize_css_class_name(species.name)
		data[species_id]["use_skintones"] = (TRAIT_USES_SKINTONES in species.inherent_traits)
		data[species_id]["sexes"] = species.sexes
		data[species_id]["enabled_features"] = species.get_features()
		data[species_id]["perks"] = species.get_species_perks()
		data[species_id]["diet"] =  species.get_species_diet()
		if(cyberpunk_genetics_map())
			var/list/entry = cp13_species_catalog()[species_id]
			data[species_id]["family"] = entry[1]
			data[species_id]["name"] = entry[2]
			data[species_id]["desc"] = entry[3]
			data[species_id]["lore"] = list()

	return data

/// CP13 uses the same identifiers for the picker, the passport and the sequencer.
/// Only the last column affects access. A field toxin never updates the passport.
/proc/cp13_species_catalog()
	var/static/list/catalog = list(
		"human" = list("Человекоблизкие", "Человек", "Большинство рабочих мест Брайт-Сити рассчитано на человека. Врачи сверяют с ним параметры новых тел и имплантов."),
		"cp13_dwarf" = list("Человекоблизкие", "Дворф", "В ремонтных мастерских дворфы держат запас пива и за стойкой, и в медицинском шкафу."),
		"ethereal" = list("Эльфириалы", "Светлый эльфириал", "Первые эльфириалы появились при попытке дать ИИ живое тело. Светлая ветвь сохранила тесную связь с Сетью."),
		"cp13_twilight" = list("Эльфириалы", "Сумрачный эльфириал", "У сумрачной ветви вместо сетевого резерва развилось кристаллическое ядро. При пересадке врачи следят за его зарядом."),
		"felinid" = list("Полулюди", "Фелинид", "У фелинидов кошачьи черты проявились в нескольких поколениях после первых пересадок. Для закрепления вида нужен секвенсер.", "genome"),
		"cp13_kitsune" = list("Полулюди", "Кицунэ", "Лисьи уши и хвост кицунэ передаются вместе с геномом. Скопировать облик можно на ферме, закрепить его — в секвенсере.", "genome"),
		"lizard" = list("Полулюди", "Лизардман", "Врачи узнают лизардманов по чешуе и особенностям теплообмена. При переезде в город они часто поселяются у теплотрасс.", "genome"),
		"tajaran" = list("Антропоморфы", "Таяр", "Кошачья линия частных клиник. В тёмных переулках города глаза таяра постепенно привыкают к слабому освещению.", "paid"),
		"vulpkanin" = list("Антропоморфы", "Вульпера", "Владельцы дорогого собачьего облика различают следы по запаху. Частные сыщики ценят эту способность на местах происшествий.", "paid"),
		"cp13_lamia" = list("Антропоморфы", "Ламия", "Змеиная линия создаётся по индивидуальному заказу. Стоимость работы клиники сделала её приметой состоятельных жителей.", "paid"),
		"cp13_phoronoid" = list("Аквариусы", "Фороноид", "Предки фороноидов жили в водоёмах с примесью форона. Городские исследователи изучают их необычный обмен веществ.", "genome"),
		"skrell" = list("Аквариусы", "Скреллорид", "Скреллориды освоили прибрежные районы задолго до появления городских портов. Они свободно дышат под водой.", "genome"),
		"vox" = list("Синтетики", "Воксид", "Воксиды охотно работают в тесных шахтах и каналах. На складах после их смены часто недосчитываются обрезков металла."),
		"ipc" = list("Синтетики", "КПБ", "В корпусе КПБ живёт человеческое сознание. Для обслуживания тела пригодятся инструменты мастерской."),
		"moth" = list("Инсектоиды", "Мольперсон", "Мольперсоны берегут крылья от открытого огня. В городе особенно ценят одежду с прорезями на спине."),
		"fly" = list("Геннодестабильные", "Челомух", "Один из первых известных результатов генетической нестабильности. Пищеварение челомуха позволяет жить среди городских отходов."),
		"cp13_kidran" = list("Геннодестабильные", "Кидран", "Кидраны происходят от нестабильной насекомоподобной линии. Их отличает прочный панцирь."),
		"cp13_arachnoid" = list("Геннодестабильные", "Арахноид", "В историях о первых арахноидах упоминаются экспедиции за железами паучьей императрицы."),
		"cp13_rezomer" = list("Геннодестабильные", "Резомер", "В тканях резомеров находят следы наноматриц из заброшенных подземных комплексов."),
		"slime" = list("Геннодестабильные", "Слизнер", "Родословные первых слизнеров ведут к фермам за городской чертой. Слизистое тело чувствительно к холоду."),
		"shadow" = list("Геннодестабильные", "Тень", "Тени появились после неудачных опытов с кристаллами и телами эльфириалов. Укрытием им служат неосвещённые районы города."),
	)
	return catalog

/proc/cp13_setup_species()
	return cyberpunk_genetics_map() ? cp13_species_catalog() : get_selectable_species()

/proc/cp13_species_access(species_id)
	if(!istext(species_id))
		return
	var/list/entry = cp13_species_catalog()[species_id]
	if(!entry)
		return
	return length(entry) >= 4 ? entry[4] : "free"

/proc/cp13_species_available(species_id, list/progress)
	var/access = cp13_species_access(species_id)
	if(access == "free")
		return TRUE
	return access && (species_id in progress?["species_unlocks"])

#define CP13_ANTHRO_PRICE 50000

/datum/cp13_passport/proc/unlock_species(species_id, source)
	if(!(source in list("paid", "genome")) || cp13_species_access(species_id) != source || cp13_species_available(species_id, progress))
		return FALSE
	if(source == "paid")
		if(!isnum(progress["funds"]) || progress["funds"] < CP13_ANTHRO_PRICE)
			return FALSE
		progress["funds"] -= CP13_ANTHRO_PRICE
	if(!islist(progress["species_unlocks"]))
		progress["species_unlocks"] = list()
	progress["species_unlocks"] |= species_id
	save_history()
	return TRUE

/// Called exclusively on successful conversion, never from set_species or metabolism.
/mob/living/carbon/human/proc/cp13_unlock_genome()
	if(mind?.city_passport?.unlock_species(dna?.species?.id, "genome"))
		to_chat(src, span_notice("Геном закреплён в паспорте. Этот вид доступен в настройках персонажа."))
		return TRUE
	return FALSE

/datum/preferences/proc/cp13_species_progress()
	if(!parent?.ckey)
		return
	var/character_id = passport_character_id()
	if(!character_id)
		return
	var/datum/cp13_rep_account/account = cp13_registry().account_for(parent.ckey)
	var/list/history = account.storage.get_key(character_id)
	return history?["progress"]

/datum/preferences/proc/cp13_species_ui(list/data, list/progress)
	var/list/prices = list()
	var/list/locked = list()
	for(var/species_id in cp13_species_catalog())
		if(cp13_species_available(species_id, progress))
			continue
		if(cp13_species_access(species_id) == "paid")
			prices[species_id] = CP13_ANTHRO_PRICE
		else
			locked[species_id] = "Закрепите этот вид в генном секвенсере."
	data["cp13_species_prices"] = prices
	data["cp13_species_funds"] = progress?["funds"] || 0
	data["cp13_species_locked"] = locked

/datum/preferences/proc/cp13_buy_species(mob/user, slot, species_id)
	if(!parent || user?.client != parent || !cyberpunk_uses_city_comms() || slot != default_slot || cp13_species_access(species_id) != "paid")
		return FALSE
	var/character_id = passport_character_id()
	var/list/progress = cp13_species_progress()
	if(!character_id || progress?["funds"] < CP13_ANTHRO_PRICE || cp13_species_available(species_id, progress))
		return FALSE
	var/list/entry = cp13_species_catalog()[species_id]
	if(tgui_alert(user, "Открыть вид «[entry[2]]» для этого персонажа за [CP13_ANTHRO_PRICE] метасредств? Вы сможете выбирать его повторно бесплатно.", "Смена вида", list("Купить", "Отмена")) != "Купить")
		return FALSE
	if(QDELETED(user) || !parent || user.client != parent || parent.prefs != src || slot != default_slot || passport_character_id() != character_id)
		return FALSE
	for(var/datum/preference_middleware/handler as anything in middleware)
		if(handler.pre_set_preference(user, "species", species_id))
			return FALSE
	if(QDELETED(user) || !parent || user.client != parent || parent.prefs != src || slot != default_slot || passport_character_id() != character_id)
		return FALSE
	var/datum/cp13_passport_view/preview/preview = new(user)
	var/bought = preview.selected?.unlock_species(species_id, "paid")
	qdel(preview)
	if(!bought)
		return FALSE
	if(update_preference(GLOB.preference_entries[/datum/preference/choiced/species], species_id))
		for(var/datum/preference_middleware/handler as anything in middleware)
			handler.post_set_preference(user, "species", species_id)
		save_character()
	return TRUE

#undef CP13_ANTHRO_PRICE
