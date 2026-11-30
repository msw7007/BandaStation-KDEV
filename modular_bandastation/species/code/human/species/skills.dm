#define GET_ATOM_SHIFF_FINGERPRINTS(atom) atom.forensics?.fingerprints
#define GET_ATOM_SHIFF_BLOOD_DNA(atom) atom.forensics?.blood_DNA

// MARK: Vulpkanin skills
/datum/action/cooldown/sniff
	name = "Вынюхать"
	desc = "Вы обнюхиваете предмет и определяете, кто с ним взаимодействовал. Также, вы можете запомнить запах определённого человека, обнюхав его."
	check_flags = AB_CHECK_IMMOBILE | AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED
	cooldown_time = 2 SECONDS
	button_icon = 'icons/bandastation/mob/species/vulpkanin/skills.dmi'
	button_icon_state = "sniff"
	overlay_icon = 'icons/bandastation/mob/species/vulpkanin/skills.dmi'
	overlay_icon_state = "frame_border"
	background_icon = 'icons/bandastation/mob/species/vulpkanin/skills.dmi'
	background_icon_state = "frame"
	click_to_activate = TRUE
	var/list/sniffed_species_ue = list()
	var/list/sniffed_species_ui = list()
	var/cast_time = 2 SECONDS

/datum/action/cooldown/sniff/Grant(mob/granted_to)
	. = ..()
	RegisterSignal(granted_to, COMSIG_CARBON_VULPKANIN_SNIFF, PROC_REF(smoke))

/datum/action/cooldown/sniff/Remove(mob/removed_from)
	. = ..()
	UnregisterSignal(removed_from, COMSIG_CARBON_VULPKANIN_SNIFF, PROC_REF(smoke))

/datum/action/cooldown/sniff/proc/smoke()
	StartCooldown(300 SECONDS)

/datum/action/cooldown/sniff/set_click_ability(mob/on_who)
	. = ..()
	if(!.)
		return

	on_who.update_icons()

/datum/action/cooldown/sniff/unset_click_ability(mob/on_who, refund_cooldown = TRUE)
	. = ..()
	if(!.)
		return

	on_who.update_icons()

/datum/action/cooldown/sniff/PreActivate(atom/target)
	if(get_dist(owner, target) > 1)
		return FALSE
	if(ishuman(target))
		owner.emote("sniffle", message = target.name, intentional = TRUE)
	else
		owner.emote("sniffle")
	if(HAS_TRAIT(owner, TRAIT_ANOSMIA))
		return TRUE

	var/mob/living/carbon/human/H = owner
	if(istype(H) && (H.has_smoke_protection() || H.can_breathe_internals()))
		return TRUE

	return ..()

/obj/item/cigarette/handle_reagents(seconds_per_tick)
	..()
	var/mob/living/carbon/smoker = loc
	if(istype(smoker))
		if(src == smoker.wear_mask)
			SEND_SIGNAL(smoker, "testsig")
	else if(istype(smoker, /obj/item/clothing/mask/gas))
		smoker = smoker.loc
		if(istype(smoker) && smoker.get_item_by_slot(ITEM_SLOT_MASK) == loc)
			SEND_SIGNAL(smoker, "testsig")

/datum/action/cooldown/sniff/Activate(atom/target)
	var/list/fingerprints = GET_ATOM_SHIFF_FINGERPRINTS(target)
	var/list/blood = GET_ATOM_SHIFF_BLOOD_DNA(target)

	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		sniffed_species_ue[H.dna.unique_enzymes] = H.real_name
		sniffed_species_ui[md5(H.dna.unique_identity)] = H.real_name
	if(ishuman(target))
		if(do_after(owner, cast_time, target = target))
			var/mob/living/carbon/human/H = target
			sniffed_species_ue[H.dna.unique_enzymes] = H.name
			sniffed_species_ui[md5(H.dna.unique_identity)] = H.name
			to_chat(owner, "Вы запомнили запах [H.name]")
			StartCooldown()
			return TRUE

	if(!length(fingerprints) && !length(blood))
		StartCooldown()
		return TRUE

	var/list/fingerprint_output = list()
	var/list/blood_output = list()

	for(var/mob/living/carbon/human/A as anything in GLOB.human_list)
		if(!A.dna)
			continue
		if(A.dna.unique_enzymes in blood)
			blood_output[A.dna.unique_enzymes] = list()
			blood_output[A.dna.unique_enzymes]["Gender"] = A.gender
			blood_output[A.dna.unique_enzymes]["Species"] = A.dna.species.name
			blood_output[A.dna.unique_enzymes]["Color"] = colorize_string(A.dna.unique_enzymes + A.dna.unique_identity)
		var/h = md5(A.dna.unique_identity)
		if(h in fingerprints)
			fingerprint_output[h] = list()
			fingerprint_output[h]["Gender"] = A.gender
			fingerprint_output[h]["Species"] = A.dna.species.name
			fingerprint_output[h]["Color"] = colorize_string(A.dna.unique_enzymes + A.dna.unique_identity)

	for(var/trace in fingerprints)
		if(!fingerprint_output[trace])
			fingerprint_output[trace] = list("Gender" = "пол неясен", "Species" = "старый след", "Color" = colorize_string(trace))
		fingerprint_output[trace]["Name"] = sniffed_species_ui[trace]
	for(var/trace in blood)
		if(!blood_output[trace])
			blood_output[trace] = list("Gender" = "пол неясен", "Species" = "старый след", "Color" = colorize_string(trace))
		blood_output[trace]["Name"] = sniffed_species_ue[trace]

	var/list/message = list()
	if(length(fingerprint_output) > 0)
		message += "<B>Вы чувствуете запах:</B>"
		for(var/i in fingerprint_output)
			var/name = fingerprint_output[i]["Name"] ? fingerprint_output[i]["Name"] : "Неизвестный"
			message += "<font color='#[fingerprint_output[i]["Color"]]'>[name], [fingerprint_output[i]["Gender"]], [fingerprint_output[i]["Species"]]</font>"
		to_chat(owner, jointext(message, "\n&bull; "))
	message = list()
	if(length(blood_output) > 0)
		message += "<B>Вы чувствуете запах <font color='red'>крови</font>:</B>"
		for(var/i in blood_output)
			var/name = blood_output[i]["Name"] ? blood_output[i]["Name"] : "Неизвестный"
			message += "<font color='#[blood_output[i]["Color"]]'>[name], [blood_output[i]["Gender"]], [blood_output[i]["Species"]]</font>"
		to_chat(owner, jointext(message, "\n&bull; "))

	StartCooldown()
	return TRUE

#undef GET_ATOM_SHIFF_FINGERPRINTS
#undef GET_ATOM_SHIFF_BLOOD_DNA

/datum/action/cooldown/cp13_species
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED
	button_icon = 'icons/mob/actions/actions_items.dmi'
	button_icon_state = "bci_info"
	cooldown_time = 2 SECONDS

/datum/action/cooldown/cp13_species/proc/consume_material(obj/item/material, mob/living/user)
	if(istype(material, /obj/item/stack))
		var/obj/item/stack/stack = material
		return stack.use(1)
	if(material.loc == user && !user.temporarilyRemoveItemFromInventory(material))
		return FALSE
	qdel(material)
	return TRUE

/datum/action/cooldown/cp13_species/proc/can_use_material(obj/item/material, mob/living/user)
	if(!istype(material) || QDELETED(material) || material.anchored || HAS_TRAIT(material, TRAIT_NODROP))
		return FALSE
	return (isturf(material.loc) && user.Adjacent(material)) || (material in user.held_items)

/datum/action/cooldown/cp13_metal_meal
	parent_type = /datum/action/cooldown/cp13_species
	name = "Съесть металл"
	button_icon_state = "bci_magnetism"
	desc = "Выберите лист металла, железную руду, прутья или металлическую деталь."
	click_to_activate = TRUE

/datum/action/cooldown/cp13_metal_meal/Activate(atom/target)
	var/mob/living/carbon/human/vox = owner
	var/obj/item/metal = target
	if(!can_use_material(metal, vox) || !(istype(metal, /obj/item/stack/sheet/iron) || istype(metal, /obj/item/stack/sheet/mineral/titanium) || istype(metal, /obj/item/stack/rods) || istype(metal, /obj/item/stack/ore/iron) || istype(metal, /obj/item/stock_parts)))
		return FALSE
	if(!do_after(vox, 3 SECONDS, target = metal) || owner != vox || !can_use_material(metal, vox) || !consume_material(metal, vox))
		return FALSE
	vox.adjust_satiation(35)
	vox.adjust_nutrition(20)
	StartCooldown()
	return TRUE

/datum/action/cooldown/cp13_listen
	parent_type = /datum/action/cooldown/cp13_species
	name = "Прислушаться"
	button_icon_state = "voice_of_god"
	desc = "Определить направление на источник недавно услышанного звука."

/datum/action/cooldown/cp13_listen/Activate(atom/target)
	var/mob/living/resomi = owner
	var/turf/origin = get_turf(resomi)
	var/turf/noise = resomi.cyberpunk_last_noise
	if(HAS_TRAIT(resomi, TRAIT_DEAF) || !noise || noise.z != origin?.z || world.time > resomi.cyberpunk_last_noise_time + 5 SECONDS)
		to_chat(resomi, span_notice("Свежих звуков не слышно."))
	else
		to_chat(resomi, span_notice("Последний звук: [origin == noise ? "совсем рядом" : dir2text(get_dir(origin, noise))]."))
	StartCooldown()
	return TRUE

/datum/action/cooldown/cp13_water_sense
	parent_type = /datum/action/cooldown/cp13_species
	name = "Почувствовать течение"
	button_icon_state = "scan"
	desc = "Найти направление на недавнее движение в ближайшей связанной воде."

/datum/action/cooldown/cp13_water_sense/Activate(atom/target)
	var/mob/living/axian = owner
	var/turf/start = get_turf(axian)
	if(!is_water_turf(start))
		return FALSE
	var/list/turf/frontier = list(start)
	var/list/visited = list()
	visited[start] = TRUE
	for(var/i in 1 to 5)
		var/list/turf/next_layer = list()
		for(var/turf/tile as anything in frontier)
			for(var/mob/living/swimmer in tile)
				if(swimmer != axian && swimmer.cyberpunk_last_swim_time && world.time <= swimmer.cyberpunk_last_swim_time + 4 SECONDS)
					to_chat(axian, span_notice("Колебание воды: [tile == start ? "совсем рядом" : dir2text(get_dir(start, tile))]."))
					StartCooldown()
					return TRUE
			for(var/direction in GLOB.cardinals)
				var/turf/neighbor = get_step(tile, direction)
				if(!is_water_turf(neighbor) || visited[neighbor] || neighbor.is_blocked_turf(exclude_mobs = TRUE))
					continue
				visited[neighbor] = TRUE
				next_layer += neighbor
		frontier = next_layer
	to_chat(axian, span_notice("Вода вокруг спокойна."))
	StartCooldown()
	return TRUE

/datum/action/cooldown/cp13_swim_lunge
	parent_type = /datum/action/cooldown/cp13_species
	name = "Рывок вплавь"
	button_icon_state = "flight"
	desc = "Быстро проплыть до трёх клеток в направлении взгляда."
	cooldown_time = 8 SECONDS

/datum/action/cooldown/cp13_swim_lunge/Activate(atom/target)
	var/mob/living/axian = owner
	if(!is_water_turf(axian.loc) || axian.buckled || axian.incapacitated || HAS_TRAIT(axian, TRAIT_IMMOBILIZED))
		return FALSE
	var/direction = axian.dir
	var/turf/destination = get_step(axian, direction)
	if(!is_water_turf(destination) || !axian.spend_stamina(8, "swim"))
		return FALSE
	for(var/i in 1 to 3)
		if(!is_water_turf(destination) || !axian.Move(destination, direction))
			break
		destination = get_step(axian, direction)
	StartCooldown()
	return TRUE

/datum/action/cooldown/cp13_make_part
	parent_type = /datum/action/cooldown/cp13_species
	name = "Смастерить деталь"
	button_icon_state = "bci_repair"
	desc = "Возьмите лист железа в активную руку и укажите на свободный предмет, который пойдёт на запчасти."
	click_to_activate = TRUE

/datum/action/cooldown/cp13_make_part/Activate(atom/target)
	var/mob/living/carbon/human/goblin = owner
	var/obj/item/stack/sheet/iron/iron = goblin.get_active_held_item()
	var/obj/item/scrap = target
	if(!istype(iron) || scrap == iron || !can_use_material(scrap, goblin) || length(scrap.contents) || istype(scrap, /obj/item/stock_parts) || (scrap.obj_flags & ABSTRACT))
		return FALSE
	var/static/list/recipes = list(
		"Конденсатор" = /obj/item/stock_parts/capacitor,
		"Сканирующий модуль" = /obj/item/stock_parts/scanning_module,
		"Микросерво" = /obj/item/stock_parts/servo,
		"Микролазер" = /obj/item/stock_parts/micro_laser,
		"Контейнер материи" = /obj/item/stock_parts/matter_bin,
	)
	var/choice = tgui_input_list(goblin, "Выберите деталь", name, recipes)
	var/obj/item/stock_parts/part_path = recipes[choice]
	if(!part_path || owner != goblin || !IsAvailable() || goblin.get_active_held_item() != iron || !can_use_material(scrap, goblin))
		return FALSE
	if(!do_after(goblin, 5 SECONDS, target = scrap) || owner != goblin || goblin.get_active_held_item() != iron || iron.get_amount() < 1 || !can_use_material(scrap, goblin) || length(scrap.contents))
		return FALSE
	if(!consume_material(scrap, goblin))
		return FALSE
	iron.use(1)
	var/obj/item/stock_parts/part = new part_path(goblin.drop_location())
	part.name = "самодельный [part.name]"
	part.desc += " Самодельные соединения изнашиваются после установки."
	part.RegisterSignal(part, COMSIG_MOVABLE_MOVED, TYPE_PROC_REF(/obj/item/stock_parts, cyberpunk_improvised_moved))
	goblin.put_in_hands(part)
	StartCooldown()
	return TRUE

/obj/item/stock_parts
	var/cp13_improvised_installed_for = 5 MINUTES
	var/cp13_improvised_installed_at
	var/cp13_improvised_timer

/obj/item/stock_parts/proc/cyberpunk_improvised_moved(obj/item/stock_parts/source, atom/old_location)
	SIGNAL_HANDLER
	if(cp13_improvised_timer)
		deltimer(cp13_improvised_timer)
		cp13_improvised_timer = null
		cp13_improvised_installed_for -= world.time - cp13_improvised_installed_at
	if(istype(loc, /obj/machinery))
		cp13_improvised_installed_at = world.time
		cp13_improvised_timer = addtimer(CALLBACK(src, PROC_REF(cyberpunk_improvised_fail)), max(1, cp13_improvised_installed_for), TIMER_STOPPABLE)

/obj/item/stock_parts/proc/cyberpunk_improvised_fail()
	var/obj/machinery/machine = loc
	if(!istype(machine) || !(src in machine.component_parts))
		return
	machine.visible_message(span_warning("Самодельная деталь в [machine] выходит из строя."))
	machine.component_parts -= src
	qdel(src)
	machine.RefreshParts()

/datum/action/cooldown/cp13_orc_pry
	parent_type = /datum/action/cooldown/cp13_species
	name = "Руки как лом"
	button_icon_state = "lungpunch"
	desc = "Использовать пустую активную руку как лом."
	click_to_activate = TRUE
	var/tool_path = /obj/item/crowbar
	var/effort = 8

/datum/action/cooldown/cp13_orc_pry/Activate(atom/target)
	var/mob/living/carbon/human/orc = owner
	if(!can_use_bare_hand_tool(orc, target))
		return FALSE
	if(!do_after(orc, 2 SECONDS, target) || owner != orc || !can_use_bare_hand_tool(orc, target) || !orc.spend_stamina(effort, "tool"))
		return FALSE
	var/obj/item/tool = new tool_path(orc)
	apply_tool(orc, target, tool)
	qdel(tool)
	StartCooldown()
	return TRUE

/datum/action/cooldown/cp13_orc_pry/proc/can_use_bare_hand_tool(mob/living/carbon/human/orc, atom/target)
	if(QDELETED(orc) || QDELETED(target) || ismob(target) || !orc.Adjacent(target) || orc.get_active_held_item() || !orc.has_active_hand())
		return FALSE
	return !ispath(tool_path, /obj/item/crowbar) || !orc.combat_mode

/datum/action/cooldown/cp13_orc_pry/proc/apply_tool(mob/living/orc, atom/target, obj/item/tool)
	var/obj/item/crowbar/crowbar = tool
	return crowbar.use_as_orc_hand(orc, target)

/// Apply the crowbar interaction without a fallback weapon swing.
/obj/item/crowbar/proc/use_as_orc_hand(mob/living/user, atom/target)
	return target.tool_act(user, src, list())

/datum/action/cooldown/cp13_orc_break
	parent_type = /datum/action/cooldown/cp13_orc_pry
	name = "Руки как кувалда"
	button_icon_state = "berserk_mode"
	desc = "Разбить породу или повредить конструкцию пустыми руками."
	tool_path = /obj/item/sledgehammer
	effort = 14

/datum/action/cooldown/cp13_orc_break/Activate(atom/target)
	if(!istype(target, /turf/closed/mineral) && !istype(target, /obj/structure))
		return FALSE
	return ..()

/datum/action/cooldown/cp13_orc_break/apply_tool(mob/living/orc, atom/target, obj/item/tool)
	if(istype(target, /turf/closed/mineral))
		var/turf/closed/mineral/mineral = target
		mineral.attackby(tool, orc)
		return
	// The racially spent stamina already covers the swing.
	target.attacked_by(tool, orc)

/datum/action/cooldown/cp13_ipc_charge
	parent_type = /datum/action/cooldown/cp13_species
	name = "Подключить батарею"
	button_icon_state = "bci_power"
	desc = "Зарядить корпус от переносной батареи или рабочего ЛКП."
	click_to_activate = TRUE

/datum/action/cooldown/cp13_ipc_charge/Activate(atom/target)
	var/mob/living/carbon/human/ipc = owner
	var/datum/species/ipc/species = ipc.dna.species
	if(!istype(species) || !ipc.Adjacent(target))
		return FALSE
	var/obj/machinery/power/apc/apc = target
	var/obj/item/stock_parts/power_store/cell = target
	if(istype(apc))
		cell = apc.cell
		if(!apc.is_operational)
			return FALSE
	if(!istype(cell) || !do_after(ipc, 3 SECONDS, target) || owner != ipc || !ipc.Adjacent(target))
		return FALSE
	if(istype(apc))
		if(!apc.is_operational || apc.cell != cell)
			return FALSE
	else if(cell.loc != ipc && !isturf(cell.loc))
		return FALSE
	if(!species.cyberpunk_charge_from(ipc, ipc, cell))
		return FALSE
	StartCooldown()
	return TRUE

/datum/movespeed_modifier/cp13_network_fed
	multiplicative_slowdown = -0.25

/datum/species/ethereal/proc/cyberpunk_network_life(mob/living/carbon/human/elf, seconds_per_tick)
	SIGNAL_HANDLER
	cyberpunk_network_reserve = max(0, cyberpunk_network_reserve - seconds_per_tick / 6)
	cyberpunk_refresh_network_traits(elf)

/datum/species/ethereal/proc/cyberpunk_refresh_network_traits(mob/living/carbon/human/elf)
	var/charged = cyberpunk_network_reserve > 0
	if(charged == HAS_TRAIT_FROM(elf, TRAIT_LUMINESCENT_EYES, "elf_network"))
		return
	if(charged)
		ADD_TRAIT(elf, TRAIT_LUMINESCENT_EYES, "elf_network")
		elf.add_movespeed_modifier(/datum/movespeed_modifier/cp13_network_fed)
	else
		REMOVE_TRAIT(elf, TRAIT_LUMINESCENT_EYES, "elf_network")
		elf.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_network_fed)
	elf.update_body_parts()

/datum/action/cooldown/cp13_network_feed
	parent_type = /datum/action/cooldown/cp13_species
	name = "Питаться от сети"
	button_icon_state = "bci_network"
	desc = "Подключиться к работающему компьютеру или серверу КиберСети."
	click_to_activate = TRUE
	cooldown_time = 20 SECONDS

/datum/action/cooldown/cp13_network_feed/Activate(atom/target)
	var/mob/living/carbon/human/elf = owner
	var/datum/species/ethereal/species = elf.dna.species
	var/obj/machinery/device = target
	if(!istype(species) || !is_network_feeder(elf, device))
		to_chat(elf, span_notice("Нужен работающий компьютер или сервер с узлом КиберСети рядом."))
		return FALSE
	if(!do_after(elf, 4 SECONDS, device) || owner != elf || !is_network_feeder(elf, device))
		return FALSE
	species.cyberpunk_network_reserve = min(100, species.cyberpunk_network_reserve + 35)
	elf.adjust_satiation(50, network_feed = TRUE)
	species.cyberpunk_refresh_network_traits(elf)
	StartCooldown()
	return TRUE

/datum/action/cooldown/cp13_network_feed/proc/is_network_feeder(mob/living/user, obj/machinery/device)
	if(QDELETED(device) || !user.Adjacent(device) || !istype(device) || !device.is_operational)
		return FALSE
	if(!istype(device, /obj/machinery/computer) && !istype(device, /obj/machinery/rnd/server) && !istype(device, /obj/machinery/telecomms/server) && !istype(device, /obj/machinery/cyberpunk_bank_server) && !istype(device, /obj/machinery/cyberspace_terminal) && !istype(device, /obj/machinery/modular_computer/preset/corporate_terminal))
		return FALSE
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	for(var/datum/cyberspace_node/node as anything in layer?.nodes)
		if(node.has_object(device))
			return TRUE
	return FALSE
