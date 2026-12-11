/datum/computer_file/program/restock_tracker
	filename = "restockapp"
	filedesc = "NT Restock Tracker"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	program_open_overlay = "restock"
	extended_desc = "Сеть Nanotrasen IoT, в которой перечислены все торговые автоматы, находящиеся на станции, и насколько хорошо укомплектован каждый из них. Прибыльно!"
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 4
	program_icon = "cash-register"
	tgui_id = "NtosRestock"

/datum/computer_file/program/restock_tracker/ui_data()
	var/list/data = list()
	var/list/vending_list = list()
	var/id_increment = 1
	for(var/obj/machinery/vending/vendor as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/vending))
		if(vendor.all_products_free)
			continue
		var/list/total_legal_stock = vendor.total_stock(contrabrand = FALSE)
		if((!total_legal_stock[2] || (total_legal_stock[1] >= total_legal_stock[2])) && !vendor.credits_contained)
			continue
		vending_list += list(list(
			"name" = vendor.name,
			"location" = get_area_name(vendor),
			"credits" = vendor.credits_contained,
			"percentage" = (total_legal_stock[1] / total_legal_stock[2]) * 100,
			"id" = id_increment,
		))
		id_increment++
	data["vending_list"] = vending_list
	return data

//CYBERPUNK BUILD - rebuild and delete before release
/datum/computer_file/program/contracts
	filename = "contracts"
	filedesc = "Contracts"
	downloader_category = PROGRAM_CATEGORY_SUPPLY
	program_open_overlay = "generic"
	extended_desc = "A public and private contract board for paid work, deposits, deadlines, and completion tracking."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 6
	program_icon = FA_ICON_FILE_CONTRACT
	tgui_id = "NtosContracts"
	/// Direct contract id loaded by the user. Used for private/illegal contracts that are not listed publicly.
	var/direct_contract_id

/datum/computer_file/program/contracts/ui_data(mob/user)
	return cyberpunk_contracts_ui_data(user, direct_contract_id)

/datum/computer_file/program/contracts/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "direct_lookup")
		direct_contract_id = params["id"]
		return TRUE
	return cyberpunk_contracts_ui_act(action, params, ui.user, ui)

/datum/computer_file/program/contract_registry
	filename = "contractregistry"
	filedesc = "Contract Registry"
	downloader_category = PROGRAM_CATEGORY_SECURITY
	program_open_overlay = "generic"
	extended_desc = "A legal contract registry. Criminal and off-ledger contracts are not indexed."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 4
	program_icon = FA_ICON_FILE_CONTRACT
	tgui_id = "NtosContractRegistry"

/datum/computer_file/program/contract_registry/ui_data(mob/user)
	return cyberpunk_contract_registry_ui_data(user)

/datum/computer_file/program/cyberpunk_pc_interface
	filename = "cityshell"
	filedesc = "City Shell"
	downloader_category = PROGRAM_CATEGORY_DEVICE
	program_open_overlay = "generic"
	extended_desc = "A city workstation shell for contracts, corporate systems, network cracking, mail, and local services."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	can_run_on_flags = PROGRAM_ALL
	size = 6
	program_icon = "desktop"
	tgui_id = "CyberpunkPcInterface"
	var/selected_corporation_id

/datum/computer_file/program/cyberpunk_pc_interface/ui_data(mob/user)
	return cyberpunk_pc_interface_ui_data(user, selected_corporation_id, computer)

/datum/computer_file/program/cyberpunk_pc_interface/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		selected_corporation_id = params["corporation_id"]
		return TRUE
	if(cyberpunk_corporations_ui_act(action, params, ui.user))
		return TRUE
	return cyberpunk_pc_interface_ui_act(action, params, ui.user, src)

/datum/cyberpunk_tgui_style_guide_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_tgui_style_guide_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkUiStyleGuide", "TGUI Style Guide")
		ui.open()

/datum/cyberpunk_tgui_style_guide_ui/ui_data(mob/user)
	return list(
		"user_name" = user?.real_name || user?.name || "Unknown",
		"build_label" = "Cyberpunk UI reference",
		"progress_value" = 62,
		"danger_value" = 24,
		"options" = list("Primary", "Secondary", "Disabled", "Warning"),
	)

/datum/cyberpunk_tgui_style_guide_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	return TRUE

//CYBERPUNK BUILD - rebuild and delete before release
/datum/cyberpunk_contracts_verb_ui
	var/direct_contract_id

/datum/cyberpunk_contracts_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_contracts_verb_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosContracts", "Contracts")
		ui.open()

/datum/cyberpunk_contracts_verb_ui/ui_data(mob/user)
	return cyberpunk_contracts_ui_data(user, direct_contract_id)

/datum/cyberpunk_contracts_verb_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "direct_lookup")
		direct_contract_id = params["id"]
		return TRUE
	return cyberpunk_contracts_ui_act(action, params, ui.user, ui)

/datum/cyberpunk_contract_registry_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_contract_registry_verb_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosContractRegistry", "Contract Registry")
		ui.open()

/datum/cyberpunk_contract_registry_verb_ui/ui_data(mob/user)
	return cyberpunk_contract_registry_ui_data(user)

/datum/cyberpunk_contract_offer_verb_ui
	var/contract_id

/datum/cyberpunk_contract_offer_verb_ui/New(new_contract_id)
	. = ..()
	contract_id = new_contract_id

/datum/cyberpunk_contract_offer_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_contract_offer_verb_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosContractOffer", "Contract Offer")
		ui.open()

/datum/cyberpunk_contract_offer_verb_ui/ui_data(mob/user)
	return cyberpunk_contract_offer_ui_data(user, contract_id)

/datum/cyberpunk_contract_offer_verb_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	return cyberpunk_contract_offer_ui_act(action, params, ui.user, contract_id)

/datum/cyberpunk_skill_interface_verb_ui
	var/diagnostic_access = FALSE

/datum/cyberpunk_skill_interface_verb_ui/New(new_diagnostic_access = FALSE)
	. = ..()
	diagnostic_access = new_diagnostic_access

/datum/cyberpunk_skill_interface_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_skill_interface_verb_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkSkillInterface", "Skill Interface")
		ui.open()

/datum/cyberpunk_skill_interface_verb_ui/ui_data(mob/user)
	return cyberpunk_skill_interface_ui_data(user, diagnostic_access)

/datum/cyberpunk_skill_interface_verb_ui/ui_static_data(mob/user)
	var/static/list/skill_catalog
	if(!skill_catalog)
		skill_catalog = list()
		for(var/skill_type in GLOB.skill_types)
			var/datum/skill/skill_path = skill_type
			if(initial(skill_path.abstract_type) == skill_type)
				continue
			var/datum/skill/skill = GetSkillRef(skill_type)
			if(skill?.is_character_skill())
				skill_catalog += list(skill.get_character_skill_static_data())
	return list("skillCatalog" = skill_catalog)

/datum/cyberpunk_skill_interface_verb_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	return cyberpunk_skill_interface_ui_act(action, params, ui.user, diagnostic_access)

/mob/proc/open_cyberpunk_skill_interface(diagnostic_access = FALSE)
	var/datum/cyberpunk_skill_interface_verb_ui/interface = new(diagnostic_access)
	interface.ui_interact(src)

/datum/cyberpunk_pc_interface_verb_ui
	var/selected_corporation_id

/datum/cyberpunk_pc_interface_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_pc_interface_verb_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkPcInterface", "PC Interface")
		ui.open()

/datum/cyberpunk_pc_interface_verb_ui/ui_data(mob/user)
	return cyberpunk_pc_interface_ui_data(user, selected_corporation_id)

/datum/cyberpunk_pc_interface_verb_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		selected_corporation_id = params["corporation_id"]
		return TRUE
	if(cyberpunk_corporations_ui_act(action, params, ui.user))
		return TRUE
	return cyberpunk_pc_interface_ui_act(action, params, ui.user)

/datum/cyberpunk_picker_verb_ui
	var/kind

/datum/cyberpunk_picker_verb_ui/ui_state(mob/user)
	return GLOB.always_state

/datum/cyberpunk_picker_verb_ui/ui_data(mob/user)
	return list("kind" = kind)

/datum/cyberpunk_picker_verb_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || action != "picker_search")
		return FALSE
	return cyberpunk_picker_search(ui, params)

/mob/living/proc/open_cyberpunk_picker(kind)
	var/datum/cyberpunk_picker_verb_ui/picker = new
	picker.kind = kind
	var/datum/tgui/ui = new(src, picker, "CyberpunkPicker", "Поиск")
	ui.open()

/mob/living/verb/cyberpunk_picker_item_type()
	set name = "Фильтр типа предмета"
	set category = "IC"
	open_cyberpunk_picker("item_type")

/mob/living/verb/cyberpunk_picker_item_map()
	set name = "Фильтр предмета на карте"
	set category = "IC"
	open_cyberpunk_picker("item_map")

/mob/living/verb/cyberpunk_picker_inventory()
	set name = "Фильтр предмета из инвентаря"
	set category = "IC"
	open_cyberpunk_picker("inventory")

/mob/living/verb/cyberpunk_picker_mob_map()
	set name = "Фильтр мобов на карте"
	set category = "IC"
	open_cyberpunk_picker("mob_map")

/mob/living/verb/cyberpunk_picker_mob_role()
	set name = "Фильтр мобов по роли"
	set category = "IC"
	open_cyberpunk_picker("mob_role")

/mob/living/verb/cyberpunk_picker_mob_type()
	set name = "Фильтр мобов по расе и виду"
	set category = "IC"
	open_cyberpunk_picker("mob_type")

/mob/living/verb/cyberpunk_picker_machine_map()
	set name = "Фильтр машин на карте"
	set category = "IC"
	open_cyberpunk_picker("machine_map")

/mob/living/verb/cyberpunk_picker_machine_type()
	set name = "Фильтр типов машин"
	set category = "IC"
	open_cyberpunk_picker("machine_type")

/mob/living/verb/open_cyberpunk_contracts()
	set name = "(НА УДАЛЕНИЕ) Контракты"
	set desc = "Временно открыть приложение контрактов без КПК."
	set category = "IC"

	var/datum/cyberpunk_contracts_verb_ui/interface = new
	interface.ui_interact(src)

/mob/living/verb/open_cyberpunk_contract_registry()
	set name = "(НА УДАЛЕНИЕ) Реестр контрактов"
	set desc = "Временно открыть легальный реестр контрактов без КПК."
	set category = "IC"

	var/datum/cyberpunk_contract_registry_verb_ui/interface = new
	interface.ui_interact(src)

/mob/living/verb/open_cyberpunk_corporations()
	set name = "(НА УДАЛЕНИЕ) Corporate Interface"
	set desc = "Temporarily open the corporate research and decisions interface."
	set category = "IC"

	var/datum/cyberpunk_corporations_verb_ui/interface = new
	interface.ui_interact(src)

/mob/living/verb/open_cyberpunk_neurolink_interface()
	set name = "Skill Interface"
	set desc = "Открыть интерфейс характеристик и навыков."
	set category = "IC"

	open_cyberpunk_skill_interface()

/mob/living/verb/open_cyberpunk_pc_interface()
	set name = "(НА УДАЛЕНИЕ) PC Interface"
	set desc = "Open the city personal computer interface shell."
	set category = "IC"

	var/datum/cyberpunk_pc_interface_verb_ui/interface = new
	interface.ui_interact(src)

/mob/living/verb/open_cyberpunk_tgui_style_guide()
	set name = "(НА УДАЛЕНИЕ) TGUI Style Guide"
	set desc = "Open a bare cyberpunk TGUI component reference window."
	set category = "IC"

	var/datum/cyberpunk_tgui_style_guide_ui/interface = new
	interface.ui_interact(src)

/obj/machinery/computer/diagnostic_analysis
	name = "diagnostic analysis machine"
	desc = "A medical-grade diagnostic station that can inspect and tune a patient's skill interface without a neural implant."
	icon_screen = "medcomp"
	icon_keyboard = "med_key"
	light_color = LIGHT_COLOR_CYAN
	circuit = null
	cyberpunk_public_access = TRUE

/obj/machinery/computer/diagnostic_analysis/attack_hand(mob/user, list/modifiers)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/diagnostic_analysis/ui_interact(mob/user, datum/tgui/ui)
	. = ..()
	user.open_cyberpunk_skill_interface(TRUE)

/mob/living/verb/create_diagnostic_analysis_machine()
	set name = "Create Diagnostic Analysis Machine"
	set desc = "Temporarily create a diagnostic analysis machine for testing."
	set category = "IC"

	new /obj/machinery/computer/diagnostic_analysis(get_turf(src))

/obj/machinery/computer/apartment_terminal
	name = "apartment terminal"
	desc = "A residential persistence terminal. It binds an apartment area to a neural interface owner."
	icon_screen = "supply"
	icon_keyboard = "tech_key"
	light_color = LIGHT_COLOR_BLUE
	circuit = null
	var/apartment_id
	cyberpunk_public_access = TRUE

/obj/machinery/computer/apartment_terminal/Destroy()
	var/datum/cyberpunk_apartment/apartment = SScyberpunk_property.get_cyberpunk_apartment(apartment_id)
	if(apartment?.terminal == src)
		apartment.terminal = null
	return ..()

/obj/machinery/computer/apartment_terminal/attack_hand(mob/user, list/modifiers)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/apartment_terminal/ui_interact(mob/user, datum/tgui/ui)
	. = ..()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosApartmentTerminal", name)
		ui.open()

/obj/machinery/computer/apartment_terminal/ui_data(mob/user)
	return cyberpunk_apartment_terminal_ui_data(user, apartment_id, src)

/obj/machinery/computer/apartment_terminal/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "select")
		apartment_id = params["id"]
		return TRUE
	return cyberpunk_apartment_terminal_ui_act(action, params, ui.user, src, apartment_id)

/obj/machinery/computer/apartment_terminal/cyberpunk_test_receiver
	name = "Квартира Б · восстановление"
	desc = "Загружает обстановку квартиры А из предыдущего раунда в пустую квартиру Б."

/obj/machinery/computer/apartment_terminal/cyberpunk_test_receiver/ui_data(mob/user)
	var/list/data = ..()
	data["testReceiver"] = SSmapping.current_map?.map_name == "Cyberpunk Test"
	var/datum/cyberpunk_apartment/receiver = SScyberpunk_property.get_cyberpunk_apartment(apartment_id)
	data["testLoaded"] = receiver?.loaded_this_round
	return data

/obj/machinery/computer/apartment_terminal/cyberpunk_test_receiver/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(SSmapping.current_map?.map_name != "Cyberpunk Test")
		return ..()
	var/mob/living/owner = ui.user
	var/area/destination = get_area(src)
	if(action != "restore_test_apartment" || ui_status(owner, state) != UI_INTERACTIVE || !istype(owner) || !Adjacent(owner) || !is_operational || !istype(destination, /area/cyberpunk/city/housing/apartment/unit_02/test_receiver))
		return FALSE
	if(!owner.has_neural_implant())
		to_chat(owner, span_warning("Нужен нейроинтерфейс. На Z4 его выдаёт кнопка «Подготовить стенд» в торговой мастерской."))
		return TRUE
	var/source_type = /area/cyberpunk/city/housing/apartment/unit_01/test_apartment
	for(var/datum/cyberpunk_apartment/source as anything in SScyberpunk_property.get_cyberpunk_apartments_for_user(owner))
		if(source.apartment_area_type == source_type && source.saved_this_round)
			to_chat(owner, span_warning("Снимок квартиры А сделан в этом раунде. Вернись в квартиру Б в следующем."))
			return TRUE
	var/character_key = SScyberpunk_property.get_cyberpunk_business_key(owner, owner.get_bank_account())
	var/list/record = owner.cyberpunk_find_persistent_area_record(/datum/preference/cyberpunk_apartment_records, "[character_key]:[source_type]")
	var/list/snapshot = record?["snapshot"]
	if(!islist(snapshot) || !length(snapshot["turfs"]))
		to_chat(owner, span_warning("У этого персонажа нет снимка квартиры А."))
		return TRUE
	var/datum/cyberpunk_apartment/receiver = SScyberpunk_property.get_cyberpunk_apartment(apartment_id)
	if(!receiver)
		receiver = SScyberpunk_property.create_cyberpunk_apartment(owner, src, list("name" = "Квартира Б"))
	if(!receiver?.can_save_load(owner) || receiver.loaded_this_round || receiver.terminal != src)
		to_chat(owner, span_warning("Квартира Б уже занята или восстановлена в этом раунде."))
		return TRUE
	receiver.saved_snapshot = snapshot
	if(receiver.load_apartment(owner))
		to_chat(owner, span_notice("Снимок квартиры А восстановлен в квартире Б."))
	return TRUE

/mob/living/verb/create_cyberpunk_apartment_terminal()
	set name = "Create Apartment Terminal"
	set desc = "Temporarily create an apartment persistence terminal for testing."
	set category = "IC"

	new /obj/machinery/computer/apartment_terminal(get_turf(src))

//CYBERPUNK BUILD - rebuild and delete before release

/proc/cyberpunk_skill_interface_ui_data(mob/user, diagnostic_access = FALSE)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/mind/user_mind = user?.mind
	var/obj/item/organ/cyberimp/brain/neural_interface/neural_interface = living_user?.get_neural_interface()
	var/has_neural = living_user?.has_neural_implant() || FALSE
	var/access_granted = has_neural || diagnostic_access
	var/can_allocate = living_user && living_user.stat != DEAD && !!user_mind
	var/datum/mind/allocation = user_mind?.get_cyberpunk_allocation_view()

	var/obj/item/card/id/access_card = living_user?.get_cyberpunk_access_card()
	var/obj/item/crypto_write_target = living_user?.get_active_held_item() || access_card
	data["userName"] = user?.name || "unknown"
	data["hasNeuralInterface"] = has_neural
	data["diagnosticAccess"] = !!diagnostic_access
	data["accessGranted"] = access_granted
	data["implantEnabled"] = neural_interface?.skill_interface_enabled || FALSE
	data["accessCard"] = access_card?.name
	data["memoryKeys"] = length(living_user?.cyberpunk_crypto_memory)
	data["canWriteCryptoKey"] = !!(has_neural && length(living_user?.cyberpunk_crypto_memory) && crypto_write_target)
	data["cryptoKeyTarget"] = crypto_write_target?.name
	data["levelPoints"] = allocation?.level_points || 0
	data["skillPoints"] = allocation?.skill_points || 0
	data["professionalSkillPoints"] = allocation?.professional_skill_points || 0
	data["weaponSkillPoints"] = allocation?.weapon_skill_points || 0
	data["hasAllocationDraft"] = !!length(user_mind?.cyberpunk_allocation_edits)
	data["canConfirmAllocation"] = can_allocate
	data["unconvertedExperience"] = user_mind?.unconverted_general_experience || 0
	data["generalExperienceMax"] = ATTRIBUTE_LEVEL_POINT_EXPERIENCE
	data["attributes"] = cyberpunk_skill_interface_build_attributes(allocation, user_mind, can_allocate)
	data["runtimeSkills"] = cyberpunk_skill_interface_build_skills(allocation, can_allocate)
	data["skillchips"] = cyberpunk_skill_interface_build_skillchips(living_user)
	data["implantMetrics"] = cyberpunk_skill_interface_build_implant_metrics(living_user, user_mind)
	data["implants"] = cyberpunk_skill_interface_build_implants(living_user)
	return data

/proc/cyberpunk_skill_interface_build_attributes(datum/mind/user_mind, datum/mind/confirmed, can_edit)
	var/list/attributes = list()
	var/mob/living/body = confirmed?.current
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/genetic_modifier = istype(body) ? (body.city_genetics_attributes?[attribute_id] || 0) : 0
		attributes[attribute_id] = list(
			"value" = user_mind?.get_attribute_base_value(attribute_id) || ATTRIBUTE_DEFAULT,
			"min" = confirmed?.get_attribute_base_value(attribute_id) || ATTRIBUTE_DEFAULT,
			"effective_value" = istype(body) ? body.get_attribute_value(attribute_id) : (confirmed?.get_attribute_value(attribute_id) || ATTRIBUTE_DEFAULT),
			"genetic_modifier" = genetic_modifier,
			"genetic_seconds" = genetic_modifier ? CEILING(timeleft(body.city_genetics_attribute_timers[attribute_id]) / 10, 1) : 0,
			"max" = ATTRIBUTE_MAXIMUM,
			"effective_max" = ATTRIBUTE_EFFECTIVE_MAXIMUM,
			"super_threshold" = ATTRIBUTE_SUPER_THRESHOLD,
			"editable" = can_edit && !!confirmed,
			"disabled_reason" = null,
		)
	return attributes

/proc/cyberpunk_skill_interface_build_skills(datum/mind/user_mind, can_edit)
	var/list/skills = list()
	for(var/skill_type in GLOB.skill_types)
		var/datum/skill/skill_path = skill_type
		if(initial(skill_path.abstract_type) == skill_type)
			continue
		var/datum/skill/skill_datum = GetSkillRef(skill_type)
		if(!skill_datum || !skill_datum.is_character_skill())
			continue
		var/list/runtime_perks = list()
		if(skill_datum.uses_perks())
			for(var/perk_index in 1 to length(skill_datum.perks))
				var/perk_rank = user_mind?.get_character_perk_rank(skill_type, perk_index) || 0
				var/independent_perk = !skill_datum.requires_sequential_perks
				var/can_increase = can_edit && (user_mind?.can_set_character_perk_rank(skill_type, perk_index, perk_rank + 1, FALSE, independent_perk, TRUE) || FALSE)
				runtime_perks["[perk_index]"] = list(
					"rank" = perk_rank,
					"can_increase" = can_increase,
					"can_decrease" = FALSE,
				)
		var/level = user_mind?.get_character_skill_level(skill_type) || CHARACTER_SKILL_LEVEL_NONE
		var/is_weapon_skill = skill_datum.skill_kind == CHARACTER_SKILL_KIND_WEAPON
		var/converted_experience = user_mind?.converted_skill_experience[skill_type] || 0
		var/pending_experience = user_mind?.pending_skill_experience[skill_type] || 0
		var/experience_goal = user_mind?.get_character_skill_experience_goal(skill_type) || ATTRIBUTE_LEVEL_POINT_EXPERIENCE
		if(is_weapon_skill && level >= skill_datum.max_character_level)
			experience_goal = skill_datum.max_character_level * ATTRIBUTE_LEVEL_POINT_EXPERIENCE
			converted_experience = experience_goal
		var/can_pay_points = user_mind?.can_pay_character_skill_points(skill_type, 1)
		var/can_pay_experience = user_mind?.can_pay_character_skill_experience(skill_type, 1)
		var/can_increase_level = can_edit && can_pay_points && can_pay_experience && level < skill_datum.max_character_level
		var/disabled_reason
		if(can_edit)
			if(is_weapon_skill && level >= skill_datum.max_character_level)
				disabled_reason = "Достигнут максимальный уровень."
			else if(is_weapon_skill)
				can_increase_level = can_pay_points
				if(!can_pay_points)
					disabled_reason = "Уровень повышается автоматически с опытом этой боевой ветки."
			else if(!can_pay_experience)
				disabled_reason = "До следующего уровня нужно ещё [ceil(experience_goal - converted_experience)] опыта этого навыка."
			else if(!can_pay_points)
				switch(skill_datum.skill_kind)
					if(CHARACTER_SKILL_KIND_PROFESSIONAL)
						disabled_reason = "Нужно одно очко профессии."
					if(CHARACTER_SKILL_KIND_PHYSICAL)
						disabled_reason = "Лимит физической характеристики исчерпан."
		skills["[skill_type]"] = list(
			"level" = level,
			"spent_points" = user_mind?.get_character_skill_spent_points(skill_type) || 0,
			"converted_experience" = converted_experience,
			"pending_experience" = pending_experience,
			"experience_goal" = experience_goal,
			"perks" = runtime_perks,
			"can_increase" = can_increase_level,
			"can_decrease" = FALSE,
			"editable" = can_edit && !!user_mind,
			"disabled_reason" = disabled_reason,
		)
	return skills

/proc/cyberpunk_skill_interface_build_skillchips(mob/living/living_user)
	var/list/chips = list()
	var/obj/item/organ/brain/chippy_brain = living_user?.get_organ_by_type(/obj/item/organ/brain)
	for(var/obj/item/skillchip/skillchip as anything in chippy_brain?.skillchips)
		chips += list(list(
			"name" = skillchip.name,
			"ref" = REF(skillchip),
		))
	return chips

/proc/cyberpunk_skill_interface_build_implant_metrics(mob/living/living_user, datum/mind/user_mind, datum/preferences/profile)
	var/chromity_max = CHROMITY_DEFAULT
	var/ice_chromity_penalty = 0
	var/implant_chromity = 0
	var/overheat = 0
	var/overheat_floor = 0
	if(living_user)
		chromity_max = living_user.get_effective_chromity(include_ice = FALSE)
		ice_chromity_penalty = living_user.get_neural_ice_chromity_penalty()
		overheat = living_user.chromity_overheat
		overheat_floor = living_user.get_chromity_overheat_floor()
		var/mob/living/carbon/carbon_user = iscarbon(living_user) ? living_user : null
		for(var/obj/item/organ/organ as anything in carbon_user?.organs)
			if(organ.is_implant() || IS_ROBOTIC_ORGAN(organ))
				implant_chromity += organ.chromity_overheat
	else if(profile)
		var/datum/species/species_path = profile.read_preference(/datum/preference/choiced/species) || /datum/species/human
		var/obj/item/organ/cyberimp/brain/neural_interface/starting_interface = initial(species_path.mutantneuralimplant)
		var/has_neural_interface = starting_interface && !(/datum/quirk/no_neural_interface::name in profile.all_quirks)
		if(has_neural_interface)
			var/manufacturer = profile.read_preference(/datum/preference/choiced/corp_align)
			if(cyberpunk_normalize_manufacturer_id(manufacturer) == "none" || cyberpunk_is_restricted_player_neural_interface(manufacturer))
				manufacturer = initial(starting_interface.corp_manufacturer)
			ice_chromity_penalty = get_cyber_ice_model_points(get_starting_neural_ice_model(manufacturer))
		for(var/modification_key in profile.read_preference(/datum/preference/body_modifications))
			var/datum/body_modification/modification = GLOB.body_modifications[modification_key]
			implant_chromity += modification?.chromity_cost || 0
		overheat_floor = has_neural_interface ? implant_chromity : 0
		overheat = overheat_floor
		chromity_max = calculate_chromity_limit(
			CHROMITY_DEFAULT,
			user_mind?.get_character_perk_effectiveness(SKILL_COMPATIBILITY, 2) || 0,
			user_mind?.get_attribute_base_value(ATTRIBUTE_SPIRIT) || ATTRIBUTE_DEFAULT,
			initial(species_path.cyberpunk_chromity_bonus),
		)

	var/chromity_used = implant_chromity + ice_chromity_penalty
	return list(
		"chromity" = max(0, chromity_max - chromity_used),
		"chromityMax" = round(chromity_max, 0.1),
		"chromityUsed" = round(chromity_used, 0.1),
		"iceChromityPenalty" = ice_chromity_penalty,
		"overheat" = round(overheat, 0.1),
		"overheatFloor" = round(overheat_floor, 0.1),
		"overheatLimit" = round(max(0, chromity_max - ice_chromity_penalty), 0.1),
		"preview" = !living_user && !!profile,
	)

/proc/cyberpunk_skill_interface_implant_body_part(obj/item/organ/implant)
	if(!implant)
		return "torso"
	switch(implant.slot)
		if(ORGAN_SLOT_RIGHT_ARM_AUG)
			return "right_arm"
		if(ORGAN_SLOT_LEFT_ARM_AUG)
			return "left_arm"
		if(ORGAN_SLOT_RIGHT_LEG_AUG)
			return "right_leg"
		if(ORGAN_SLOT_LEFT_LEG_AUG)
			return "left_leg"
		if(ORGAN_SLOT_SPINE, ORGAN_SLOT_HEART, ORGAN_SLOT_LUNGS, ORGAN_SLOT_STOMACH, ORGAN_SLOT_LIVER, ORGAN_SLOT_BELLY_AUG, ORGAN_SLOT_CHEST_AUG, ORGAN_SLOT_SKIN)
			return "torso"
		if(ORGAN_SLOT_NECK_AUG, ORGAN_SLOT_NEURAL_IMPLANT, ORGAN_SLOT_OS, ORGAN_SLOT_BRAIN, ORGAN_SLOT_EYES, ORGAN_SLOT_EARS, ORGAN_SLOT_TONGUE, ORGAN_SLOT_EYELID_AUG)
			return "head"
	switch(implant.zone)
		if(BODY_ZONE_R_ARM)
			return "right_arm"
		if(BODY_ZONE_L_ARM)
			return "left_arm"
		if(BODY_ZONE_R_LEG)
			return "right_leg"
		if(BODY_ZONE_L_LEG)
			return "left_leg"
		if(BODY_ZONE_HEAD, BODY_ZONE_PRECISE_EYES, BODY_ZONE_PRECISE_MOUTH, BODY_ZONE_PRECISE_NOSE, BODY_ZONE_PRECISE_EARS, BODY_ZONE_PRECISE_NECK)
			return "head"
	return "torso"

/proc/cyberpunk_skill_interface_build_implants(mob/living/living_user)
	var/list/implants = list()
	var/mob/living/carbon/carbon_user = iscarbon(living_user) ? living_user : null
	for(var/obj/item/organ/organ as anything in carbon_user?.organs)
		if(!organ.is_implant())
			continue
		var/obj/item/organ/cyberimp/chrome = organ
		var/is_cyberimp = istype(chrome)
		var/is_neural_interface = organ.is_neural_interface()
		var/obj/item/organ/cyberimp/driver = is_cyberimp ? chrome.get_cp13_linked_action_source() : null
		var/paired = organ.get_cp13_implant_partner()
		var/shared_action = is_cyberimp && chrome.is_cp13_pair_secondary()
		var/implant_tier = ("implant_tier" in organ.vars) ? organ.vars["implant_tier"] : 1
		implants += list(list(
			"ref" = REF(organ),
			"name" = organ.name,
			"description" = organ.desc,
			"slot" = organ.slot,
			"bodyPart" = cyberpunk_skill_interface_implant_body_part(organ),
			"tier" = implant_tier || 1,
			"corp" = organ.get_cyberpunk_manufacturer() || "independent",
			"chromity" = organ.chromity_overheat,
			"activeOverheat" = organ.chromity_active_overheat_floor,
			"damage" = round(organ.damage, 0.1),
			"maxHealth" = round(organ.maxHealth, 0.1),
			"functional" = is_cyberimp ? !!driver : organ.is_implant_functional(),
			"toggleable" = is_cyberimp ? (!shared_action && chrome.can_skill_interface_toggle()) : !!length(organ.actions),
			"sharedAction" = !!shared_action,
			"paired" = !!paired,
			"sharedLoad" = !!(paired && driver && driver.get_cp13_implant_partner()?.is_implant_functional() && driver.get_cp13_energy_cost() < driver.implant_energy_cost / driver.get_corporate_synergy_multiplier()),
			"energyCost" = round((driver || organ).get_cp13_energy_cost(), 0.1),
			"powerSwitch" = organ.can_cp13_switch_power(),
			"powerOff" = organ.implant_power_off,
			"actionLabel" = is_cyberimp ? chrome.get_skill_interface_action_label() : null,
			"active" = is_cyberimp && chrome.get_skill_interface_active(),
			"isNeuralInterface" = is_neural_interface,
		))
	return implants

/proc/cyberpunk_skill_interface_ui_act(action, list/params, mob/user, diagnostic_access = FALSE)
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/mind/user_mind = user?.mind
	var/obj/item/organ/cyberimp/brain/neural_interface/neural_interface = living_user?.get_neural_interface()
	var/has_neural = living_user?.has_neural_implant() || FALSE
	var/access_granted = has_neural || diagnostic_access
	switch(action)
		if("adjust_attribute", "adjust_perk", "adjust_skill_level", "convert_level_points", "confirm_allocation", "reset_allocation")
			if(!living_user || living_user.stat == DEAD || !user_mind)
				return FALSE
		else
			if(!access_granted)
				return FALSE
	switch(action)
		if("toggle_implant")
			return FALSE
		if("switch_cyberimp_power")
			if(!living_user || !has_neural || living_user.stat != CONSCIOUS)
				return FALSE
			var/obj/item/organ/implant = locate(params["ref"])
			if(!istype(implant))
				return FALSE
			return implant.set_cp13_implant_power(living_user, implant.implant_power_off)
		if("toggle_cyberimp")
			if(!living_user || !has_neural)
				return FALSE
			var/obj/item/organ/implant = locate(params["ref"])
			if(!istype(implant) || implant.owner != living_user || living_user.stat != CONSCIOUS)
				return FALSE
			var/obj/item/organ/cyberimp/chrome = implant
			if(istype(chrome))
				return chrome.skill_interface_toggle(living_user)
			if(implant.is_implant_functional() && length(implant.actions) && !living_user.cyberdemon_implants_blocked())
				return implant.ui_action_click(living_user, null)
			return FALSE
		if("sync_card")
			if(!living_user || !neural_interface)
				return FALSE
			var/result = living_user.sync_cyberpunk_access_card_to_neural_interface()
			to_chat(living_user, span_notice(result))
			return TRUE
		if("write_crypto_key")
			if(!living_user || !neural_interface)
				return FALSE
			var/obj/item/target = living_user.get_active_held_item() || living_user.get_cyberpunk_access_card()
			var/result = living_user.write_cyberpunk_crypto_memory_to_item(target)
			to_chat(living_user, span_notice(result))
			return TRUE
		if("install_skillchip")
			if(!living_user || !neural_interface)
				return FALSE
			var/obj/item/held_item = living_user.get_active_held_item()
			var/obj/item/skillchip/skillchip = held_item
			if(!istype(skillchip))
				to_chat(living_user, span_warning("Hold a skillchip in your active hand."))
				return FALSE
			neural_interface.insert_skillchip(skillchip)
			return TRUE
		if("remove_skillchip")
			if(!living_user || !neural_interface)
				return FALSE
			var/obj/item/organ/brain/chippy_brain = living_user.get_organ_by_type(/obj/item/organ/brain)
			if(!chippy_brain)
				return FALSE
			neural_interface.remove_skillchip(chippy_brain)
			return TRUE
		if("adjust_perk")
			var/skill_type = text2path(params["skill"])
			if(!ispath(skill_type, /datum/skill))
				return FALSE
			var/raw_perk_index = params["perkIndex"]
			var/raw_delta = params["delta"]
			var/perk_index = round(text2num("[raw_perk_index]") || 0)
			var/delta = round(text2num("[raw_delta]") || 0)
			if(!perk_index || !delta)
				return FALSE
			var/datum/skill/skill_datum = GetSkillRef(skill_type)
			if(!skill_datum || !skill_datum.uses_perks())
				return FALSE
			return user_mind.edit_cyberpunk_allocation(action, skill_type, perk_index, delta)
		if("adjust_skill_level")
			var/skill_type = text2path(params["skill"])
			if(!ispath(skill_type, /datum/skill))
				return FALSE
			var/raw_delta = params["delta"]
			var/delta = round(text2num("[raw_delta]") || 0)
			if(!delta)
				return FALSE
			var/datum/skill/skill_datum = GetSkillRef(skill_type)
			if(!skill_datum || skill_datum.skill_kind != CHARACTER_SKILL_KIND_WEAPON)
				return FALSE
			return user_mind.edit_cyberpunk_allocation(action, skill_type, null, delta)
		if("adjust_attribute")
			var/attribute_id = params["attributeId"]
			if(!(attribute_id in ATTRIBUTE_ALL))
				return FALSE
			var/raw_delta = params["delta"]
			var/delta = round(text2num("[raw_delta]") || 0)
			return user_mind.edit_cyberpunk_allocation(action, attribute_id, null, delta)
		if("convert_level_points")
			return user_mind.edit_cyberpunk_allocation(action, null, null, 1)
		if("confirm_allocation")
			if(!user_mind.confirm_cyberpunk_allocation())
				to_chat(user, span_warning("Распределение не подтверждено. Проверь оставшиеся очки, опыт и порядок перков."))
				return FALSE
			return TRUE
		if("reset_allocation")
			user_mind.clear_cyberpunk_allocation()
			return TRUE
	return FALSE

/proc/cyberpunk_pc_app_entry(id, name, category, status, description, icon = "window-maximize", native_program = null)
	return list(
		"id" = id,
		"name" = name,
		"category" = category,
		"status" = status,
		"description" = description,
		"icon" = icon,
		"nativeProgram" = native_program,
	)

/proc/cyberpunk_pc_build_app_index(obj/item/modular_computer/host_computer = null)
	var/list/apps = list(
		cyberpunk_pc_app_entry("contracts", "Контракты", "Работа", "ready", "Создание, принятие и сопровождение контрактов, включая сервисные заявки по месту назначения.", FA_ICON_FILE_CONTRACT),
		cyberpunk_pc_app_entry("registry", "Реестр контрактов", "Работа", "ready", "Юридическая история контрактов и публичные записи.", FA_ICON_FILE_CONTRACT),
		cyberpunk_pc_app_entry("corporations", "Корпорации", "Корпорации", "info", "Публичная витрина корпораций: профиль, специализация и активные услуги.", "building-columns"),
		cyberpunk_pc_app_entry("skills", "Навыки", "Работа", "ready", "Просмотр и настройка нейроинтерфейса навыков.", "medal"),
		cyberpunk_pc_app_entry("citylink", "CityLink", "Связь", "program", "Модлинк для личных сообщений между устройствами и будущего смартфонного SMS-слоя.", "comment-alt", "nt_messenger"),
		cyberpunk_pc_app_entry("chat", "Городской чат", "Связь", "program", "Сетевые каналы NTNet и городские чаты.", FA_ICON_COMMENT_ALT, "ntnrc_client"),
		cyberpunk_pc_app_entry("navigator", "Навигация", "Город", "program", "Карта, текущее положение и навигационные маршруты.", "route", "ntos_navigator"),
		cyberpunk_pc_app_entry("pay", "Платежи", "Город", "program", "Счета, переводы и платежные операции.", "money-bill-wave", "ntpay"),
		cyberpunk_pc_app_entry("software", "Установка приложений", "Система", "program", "Загрузка и управление программами через NT Software Hub.", "download", "ntsoftwarehub"),
		cyberpunk_pc_app_entry("files", "Файлы", "Система", "program", "Локальные файлы, диски и документы.", "folder", "filemanager"),
		cyberpunk_pc_app_entry("notepad", "Заметки", "Система", "program", "Локальные текстовые заметки.", "book", "notepad"),
		cyberpunk_pc_app_entry("crew", "Список экипажа", "Город", "program", "Публичный список экипажа и назначений.", "clipboard-list", "plexagoncrew"),
		cyberpunk_pc_app_entry("bounty", "Доска заявок", "Город", "program", "Городские заявки и bounty-сеть.", FA_ICON_BOXES_STACKED, "bountyboard"),
		cyberpunk_pc_app_entry("cargo", "Заказы снабжения", "Город", "program", "Покупки, доставка и снабжение через NT Shopping Network.", FA_ICON_CART_FLATBED, "orderapp"),
	)
	if(!host_computer)
		for(var/list/app as anything in apps)
			if(app["nativeProgram"])
				app["status"] = "needs_pc"
		return apps
	for(var/list/app as anything in apps)
		var/native_program = app["nativeProgram"]
		if(!native_program)
			continue
		var/datum/computer_file/program/program = host_computer.find_file_by_name(native_program)
		if(!program)
			app["status"] = "not_installed"
			continue
		app["status"] = (program in host_computer.idle_threads) ? "running" : "installed"
		app["name"] = program.filedesc || app["name"]
		app["icon"] = program.program_icon || app["icon"]
	return apps

/proc/cyberpunk_pc_interface_ui_data(mob/user, selected_corporation_id = null, obj/item/modular_computer/host_computer = null)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/bank_account/account = living_user?.get_bank_account()
	var/obj/item/card/id/access_card = living_user?.get_cyberpunk_access_card()
	var/obj/item/crypto_write_target = host_computer?.get_cyberpunk_crypto_write_target()
	data["userName"] = user?.name || "unknown"
	data["accountName"] = account?.account_holder
	data["accountBalance"] = account?.account_balance || 0
	data["hasNeuralInterface"] = living_user?.has_neural_implant() || FALSE
	data["accessCard"] = access_card?.name
	data["memoryKeys"] = length(living_user?.cyberpunk_crypto_memory)
	data["canWriteCryptoKey"] = host_computer?.can_write_cyberpunk_crypto_memory(user) || FALSE
	data["cryptoKeyTarget"] = crypto_write_target?.name
	data["apps"] = cyberpunk_pc_build_app_index(host_computer)
	data["corporationsInterface"] = cyberpunk_corporations_ui_data(user, selected_corporation_id)
	data["activity"] = list(
		"City shell mounted.",
		"NTNet route accepted.",
		"Local app index synchronized.",
	)
	return data

/proc/cyberpunk_pc_interface_ui_act(action, list/params, mob/user, datum/computer_file/program/cyberpunk_pc_interface/host_program = null)
	switch(action)
		if("write_crypto_key")
			if(host_program?.computer?.write_cyberpunk_crypto_memory_to_inserted_storage(user))
				playsound(host_program.computer, 'sound/machines/terminal/terminal_processing.ogg', 15, TRUE)
			return TRUE
		if("open_app")
			var/app_id = params["app"]
			if(host_program?.computer)
				var/list/apps = cyberpunk_pc_build_app_index(host_program.computer)
				for(var/list/app as anything in apps)
					if(app["id"] != app_id)
						continue
					var/native_program = app["nativeProgram"]
					if(!native_program)
						break
					var/datum/computer_file/program/program = host_program.computer.find_file_by_name(native_program)
					if(program)
						host_program.computer.open_program(user, program)
						return TRUE
					to_chat(user, span_notice("Программа [app["name"]] не установлена на этом ПК. Установите её через NT Software Hub."))
					return TRUE
			switch(app_id)
				if("contracts")
					var/datum/cyberpunk_contracts_verb_ui/interface = new
					interface.ui_interact(user)
					return TRUE
				if("registry")
					var/datum/cyberpunk_contract_registry_verb_ui/interface = new
					interface.ui_interact(user)
					return TRUE
				if("skills")
					user.open_cyberpunk_skill_interface()
					return TRUE
			to_chat(user, span_notice("Это приложение требует установленной программы на ПК."))
			return TRUE
	return FALSE

/proc/cyberpunk_contracts_ui_data(mob/user, direct_contract_id = null)
	SSeconomy.ensure_cyberpunk_corporate_contracts_seeded()
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/bank_account/account = living_user?.get_bank_account()
	var/user_character_key = SSeconomy.get_cyberpunk_contract_participant_key(living_user, account)
	data["accountName"] = account?.account_holder
	data["accountBalance"] = account?.account_balance || 0
	data["userStats"] = SSeconomy.get_cyberpunk_contract_stats(user_character_key)
	data["contracts"] = list()
	data["offeredContracts"] = list()
	data["ownedContracts"] = list()
	data["organizationContracts"] = list()
	data["managedBusinessContracts"] = list()
	data["acceptedContracts"] = list()
	data["directContract"] = null
	data["recipientOptions"] = SSeconomy.get_cyberpunk_contract_recipient_options()
	data["reservableItems"] = list()
	for(var/obj/item/item as anything in living_user?.get_all_gear())
		if(!item || (item.item_flags & ABSTRACT))
			continue
		data["reservableItems"] += list(list(
			"ref" = REF(item),
			"name" = item.declent_ru(NOMINATIVE),
			"type" = "[item.type]",
			"tier" = item.get_cyberpunk_item_tier(),
			"amount" = isstack(item) ? item:get_amount() : 1,
			"value" = item.get_cyberpunk_price(living_user),
			"supportsCondition" = cyberpunk_contract_item_has_condition(item),
		))
	data["fundingOptions"] = list(list(
		"id" = 0,
		"name" = "Personal account",
		"balance" = account?.account_balance || 0,
	))
	for(var/datum/cyberpunk_business/business as anything in SScyberpunk_property.get_cyberpunk_businesses_for_user(living_user))
		if(!business?.has_access(living_user, CYBERPUNK_BUSINESS_ACCESS_CONTRACTS))
			continue
		var/datum/bank_account/business_account = business.get_account()
		data["fundingOptions"] += list(list(
			"id" = business.id,
			"name" = business.name,
			"balance" = business_account?.account_balance || 0,
		))
	for(var/contract_id in SSeconomy.cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = SSeconomy.cyberpunk_contracts[contract_id]
		if(!contract || !contract.can_view(living_user))
			continue
		var/list/contract_data = contract.to_ui_data(living_user, TRUE)
		if(contract.is_personal_creator(living_user))
			data["ownedContracts"] += list(contract_data)
		else if(contract.creator_business_id && contract.can_manage(living_user))
			data["managedBusinessContracts"] += list(contract_data)
		if(contract.is_contractor(living_user))
			data["acceptedContracts"] += list(contract_data)
		if(contract.can_refuse(living_user))
			data["offeredContracts"] += list(contract_data)
		if(contract.is_recipient_member(living_user) && ((contract.status in list(CYBERPUNK_CONTRACT_CREATED, CYBERPUNK_CONTRACT_ACCEPTED)) || contract_data["canCollectResources"]))
			data["organizationContracts"] += list(contract_data)
		if(contract.public_contract && contract.legal && contract.status == "created")
			data["contracts"] += list(contract_data)
	var/datum/cyberpunk_contract/direct_contract = SSeconomy.get_cyberpunk_contract(direct_contract_id)
	if(direct_contract?.can_direct_lookup(living_user, direct_contract_id))
		data["directContract"] = direct_contract.to_ui_data(living_user, TRUE)
	else
		for(var/contract_key in SSeconomy.cyberpunk_contracts)
			var/datum/cyberpunk_contract/private_contract = SSeconomy.cyberpunk_contracts[contract_key]
			if(private_contract?.can_direct_lookup(living_user, direct_contract_id))
				data["directContract"] = private_contract.to_ui_data(living_user, TRUE)
				break
	return data

/proc/cyberpunk_contract_offer_ui_data(mob/user, contract_id)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/cyberpunk_contract/contract = SSeconomy.get_cyberpunk_contract(contract_id)
	data["contract"] = contract?.can_view(living_user) ? contract.to_ui_data(living_user, TRUE) : null
	return data

/proc/cyberpunk_apartment_terminal_ui_data(mob/user, selected_apartment_id = null, obj/machinery/computer/apartment_terminal/terminal = null)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	var/datum/bank_account/account = living_user?.get_bank_account()
	data["accountName"] = account?.account_holder
	data["accountBalance"] = account?.account_balance || 0
	data["hasNeural"] = living_user?.has_neural_implant() || FALSE
	data["terminalAnchored"] = terminal?.anchored || FALSE
	data["apartments"] = list()
	for(var/datum/cyberpunk_apartment/apartment as anything in SScyberpunk_property.get_cyberpunk_apartments_for_user(living_user))
		data["apartments"] += list(apartment.to_ui_data(living_user, FALSE))
	var/datum/cyberpunk_apartment/selected = SScyberpunk_property.get_cyberpunk_apartment(selected_apartment_id)
	if(!selected?.can_view(living_user))
		selected = null
	if(!selected && length(data["apartments"]))
		var/list/first_apartment = data["apartments"][1]
		selected = SScyberpunk_property.get_cyberpunk_apartment(first_apartment["id"])
	data["apartment"] = selected?.to_ui_data(living_user, TRUE)
	return data

/proc/cyberpunk_contract_registry_ui_data(mob/user)
	var/list/data = list()
	var/mob/living/living_user = isliving(user) ? user : null
	data["contracts"] = list()
	data["activeCount"] = 0
	data["completedCount"] = 0
	data["failedCount"] = 0
	data["taxRate"] = 5
	for(var/contract_id in SSeconomy.cyberpunk_contracts)
		var/datum/cyberpunk_contract/contract = SSeconomy.cyberpunk_contracts[contract_id]
		if(!contract || !contract.legal)
			continue
		if(contract.status in list("created", "accepted"))
			data["activeCount"]++
		else if(contract.status == "completed")
			data["completedCount"]++
		else if(contract.status == "failed")
			data["failedCount"]++
		data["contracts"] += list(contract.to_ui_data(living_user, TRUE))
	return data

/proc/cyberpunk_contracts_ui_act(action, list/params, mob/user, datum/tgui/ui)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return FALSE
	var/datum/cyberpunk_contract/contract
	if(params && params["id"])
		contract = SSeconomy.get_cyberpunk_contract(params["id"])

	switch(action)
		if("picker_search")
			return cyberpunk_picker_search(ui, params)
		if("create")
			var/datum/cyberpunk_contract/new_contract = SSeconomy.create_cyberpunk_contract(living_user, params)
			if(!new_contract)
				to_chat(living_user, span_warning("Contract creation failed. Check your ID account and reserved payment."))
				return TRUE
			to_chat(living_user, span_notice("Contract #[new_contract.id] created."))
			return TRUE
		if("route")
			if(!contract?.route_to(living_user, params["recipient_route"]))
				to_chat(living_user, span_warning("Перенаправление недоступно."))
			return TRUE
		if("accept")
			if(contract?.accept(living_user))
				to_chat(living_user, span_notice("Contract accepted."))
			else
				to_chat(living_user, span_warning("Unable to accept this contract."))
			return TRUE
		if("refuse_offer")
			if(contract?.refuse_offer(living_user))
				to_chat(living_user, span_notice("Contract offer refused."))
			else
				to_chat(living_user, span_warning("Unable to refuse this contract offer."))
			return TRUE
		if("cancel")
			if(contract?.cancel(living_user))
				to_chat(living_user, span_notice("Contract cancelled."))
			else
				to_chat(living_user, span_warning("Unable to cancel this contract."))
			return TRUE
		if("abandon")
			if(contract?.can_act_as_contractor(living_user) && contract.fail("contractor abandoned contract"))
				to_chat(living_user, span_notice("Contract abandoned."))
			else
				to_chat(living_user, span_warning("Unable to abandon this contract."))
			return TRUE
		if("creator_complete")
			if(contract?.can_confirm_completion(living_user) && contract.complete_with_resource_delivery("creator confirmed completion"))
				to_chat(living_user, span_notice("Contract completed."))
			else
				to_chat(living_user, span_warning("Unable to complete this contract."))
			return TRUE
		if("disclose_evidence")
			if(contract?.disclose_evidence(living_user))
				to_chat(living_user, span_notice("Contract evidence disclosed."))
			else
				to_chat(living_user, span_warning("Unable to disclose this contract."))
			return TRUE
		if("submit_held")
			if(!contract?.submit_held_item(living_user))
				if(contract?.contract_type == CYBERPUNK_CONTRACT_MINING)
					to_chat(living_user, span_warning("Проверьте предмет в активной руке и пункт сдачи в карточке контракта."))
				else
					to_chat(living_user, span_warning("Held item does not satisfy this contract."))
			else if(contract.status == CYBERPUNK_CONTRACT_COMPLETED)
				var/claim_note = LAZYLEN(contract.submitted_resources) ? " Заказчик может забрать добычу из карточки контракта." : ""
				to_chat(living_user, span_notice("Контракт №[contract.id] выполнен.[claim_note]"))
			else if(contract.contract_type == CYBERPUNK_CONTRACT_MINING && contract.creator_confirm_required && contract.delivered_amount >= contract.required_amount)
				to_chat(living_user, span_notice("Добыча сдана. Контракт ждёт подтверждения заказчика."))
			else
				to_chat(living_user, span_notice("Submission recorded."))
			return TRUE
		if("collect_submitted_resources")
			return contract?.collect_submitted_resources(living_user)
		if("mark_held")
			if(contract?.mark_held_item(living_user))
				to_chat(living_user, span_notice("Held item marked as contract cargo."))
			else
				to_chat(living_user, span_warning("Unable to mark held item for this contract."))
			return TRUE
		if("check_target")
			if(contract?.contract_type == CYBERPUNK_CONTRACT_MINING && contract.can_act_as_contractor(living_user))
				to_chat(living_user, span_notice("Возьмите предмет в активную руку и нажмите «Сдать из рук»."))
			else if(contract?.check_nearby_target(living_user))
				to_chat(living_user, span_notice("Contract target check recorded."))
			else
				to_chat(living_user, span_warning("No nearby target satisfies this contract."))
			return TRUE
	return FALSE

/proc/cyberpunk_contract_offer_ui_act(action, list/params, mob/user, contract_id)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return FALSE
	var/datum/cyberpunk_contract/contract = SSeconomy.get_cyberpunk_contract(contract_id)
	switch(action)
		if("accept")
			if(contract?.accept(living_user))
				to_chat(living_user, span_notice("Contract accepted."))
			else
				to_chat(living_user, span_warning("Unable to accept this contract offer."))
			return TRUE
		if("refuse_offer")
			if(contract?.refuse_offer(living_user))
				to_chat(living_user, span_notice("Contract offer refused."))
			else
				to_chat(living_user, span_warning("Unable to refuse this contract offer."))
			return TRUE
	return FALSE

/proc/cyberpunk_apartment_terminal_ui_act(action, list/params, mob/user, obj/machinery/computer/apartment_terminal/terminal = null, selected_apartment_id = null)
	var/mob/living/living_user = isliving(user) ? user : null
	if(!living_user)
		return FALSE
	var/requested_apartment_id = params && params["id"] ? params["id"] : selected_apartment_id
	var/datum/cyberpunk_apartment/apartment = SScyberpunk_property.get_cyberpunk_apartment(requested_apartment_id)
	switch(action)
		if("create")
			var/datum/cyberpunk_apartment/new_apartment = SScyberpunk_property.create_cyberpunk_apartment(living_user, terminal, params)
			if(!new_apartment)
				to_chat(living_user, span_warning("Apartment binding failed. A functional neural interface and a terminal inside dormitory apartment area are required."))
			else
				to_chat(living_user, span_notice("Apartment #[new_apartment.id] linked to your neural interface."))
			return TRUE
		if("save")
			if(apartment?.save_apartment(living_user))
				to_chat(living_user, span_notice("Apartment snapshot saved."))
			else
				to_chat(living_user, span_warning("Unable to save apartment. Only the neural owner can save."))
			return TRUE
		if("load")
			if(apartment?.load_apartment(living_user))
				to_chat(living_user, span_notice("Apartment snapshot loaded."))
			else
				to_chat(living_user, span_warning("Unable to load apartment. Only one owner load is allowed per round."))
			return TRUE
	return FALSE
//CYBERPUNK BUILD - rebuild and delete before release
