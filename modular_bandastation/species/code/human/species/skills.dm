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
	var/mob/living/carbon/tracker = owner
	if(cyberpunk_genetics_map())
		if(!istype(tracker) || !tracker.cp13_has("cp13_nose", /obj/item/organ/cp13_nose/vulpkanin))
			return FALSE
		var/obj/item/organ/cp13_olfactory/bulb = tracker.get_organ_slot("cp13_olfactory")
		var/has_memory = istype(bulb) && bulb.cp13_working()
		sniffed_species_ue = has_memory ? bulb.known_blood : list()
		sniffed_species_ui = has_memory ? bulb.known_prints : list()
		if(ishuman(target) && !has_memory)
			owner.balloon_alert(owner, "нет обонятельной памяти")
			return FALSE
	var/list/fingerprints = GET_ATOM_SHIFF_FINGERPRINTS(target)
	var/list/blood = GET_ATOM_SHIFF_BLOOD_DNA(target)

	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		sniffed_species_ue[H.dna.unique_enzymes] = H.real_name
		sniffed_species_ui[md5(H.dna.unique_identity)] = H.real_name
	if(ishuman(target))
		if(do_after(owner, cast_time, target = target))
			if(cyberpunk_genetics_map() && (owner != tracker || !tracker.cp13_has("cp13_nose", /obj/item/organ/cp13_nose/vulpkanin) || !tracker.cp13_has("cp13_olfactory", /obj/item/organ/cp13_olfactory)))
				return FALSE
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
	name = "Переработать деталь"
	button_icon_state = "bci_magnetism"
	desc = "Микрофабрика переработает запчасть или чип навыка, восстанавливая конечность или повреждения корпуса."
	click_to_activate = TRUE

/datum/action/cooldown/cp13_metal_meal/Activate(atom/target)
	var/mob/living/carbon/human/vox = owner
	var/obj/item/metal = target
	if(!can_use_material(metal, vox) || !(istype(metal, /obj/item/skillchip) || istype(metal, /obj/item/stock_parts)))
		return FALSE
	var/obj/item/organ/stomach/cybernetic/cp13_vox/factory = vox.get_organ_slot(ORGAN_SLOT_STOMACH)
	if(!istype(factory) || !factory.cp13_working() || !do_after(vox, 3 SECONDS, target = metal))
		return FALSE
	if(owner != vox || QDELETED(factory) || factory.owner != vox || !factory.cp13_working() || !can_use_material(metal, vox) || !consume_material(metal, vox))
		return FALSE
	var/list/missing = vox.get_missing_limbs() & list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	if(length(missing))
		vox.regenerate_limb(pick(missing))
	else
		vox.heal_bodypart_damage(15, 15)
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

/datum/action/cooldown/cp13_swim_lunge/proc/can_swim(mob/living/carbon/swimmer, turf/tile)
	return isturf(tile) && (is_water_turf(tile) || (istype(swimmer) && swimmer.cp13_has(ORGAN_SLOT_LUNGS, /obj/item/organ/lungs/cp13_phoron) && cp13_phoron_cloud(tile)))

/datum/action/cooldown/cp13_swim_lunge/Activate(atom/target)
	var/mob/living/axian = owner
	if(!can_swim(axian, axian.loc) || axian.buckled || axian.incapacitated || HAS_TRAIT(axian, TRAIT_IMMOBILIZED))
		return FALSE
	var/direction = axian.dir
	var/turf/destination = get_step(axian, direction)
	if(!can_swim(axian, destination) || !axian.spend_stamina(8, "swim"))
		return FALSE
	for(var/i in 1 to 3)
		if(!can_swim(axian, destination) || !axian.Move(destination, direction))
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

/datum/species/cp13_dwarf/cp13_anatomy()
	return list(
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_dwarf,
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cp13_dwarf,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cp13_dwarf,
		"cp13_bones" = /obj/item/organ/cp13_bones,
	)

/// The liver carries the blood chemistry, never the previous owner's blood type.
/obj/item/organ/liver/cp13_dwarf
	name = "бродильная печень"
	desc = "Вырабатывает пивную кровь. Алкоголь питает владельца, но повреждённая печень превращает его в яд."
	parent_type = /obj/item/organ/liver/cp13_blood
	blood_id = "Пиво"

/obj/item/organ/liver/cp13_blood
	var/datum/blood_type/previous_blood
	var/blood_id

/obj/item/organ/liver/cp13_blood/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	if(!recipient.get_bloodtype()?.is_species_universal)
		previous_blood = recipient.get_bloodtype()
		recipient.set_blood_type(blood_id)

/obj/item/organ/liver/cp13_blood/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	if(recipient?.get_bloodtype() == get_blood_type(blood_id))
		recipient.set_blood_type(previous_blood || random_human_blood_type())
	previous_blood = null
	return ..()

/obj/item/organ/liver/cp13_dwarf/on_life(seconds_per_tick)
	if(owner.reagents?.has_reagent(/datum/reagent/consumable/ethanol, check_subtypes = TRUE))
		if(!cp13_working() || damage >= low_threshold)
			owner.adjust_tox_loss(0.5 * seconds_per_tick)
		else
			owner.adjust_satiation(seconds_per_tick)
	return ..()

/obj/item/organ/heart/cp13_dwarf
	name = "тяговое сердце дворфа"
	desc = "Позволяет тащить незакреплённый автомобиль с потерей 80% скорости."

/obj/item/organ/cp13_bones
	name = "плотный костяк дворфа"
	desc = "Снижает физический урон на 15%, усиливает удары на 15%, замедляет движение и увеличивает время сборки механизмов на 20%."
	slot = "cp13_bones"
	zone = BODY_ZONE_CHEST
	icon_state = "appendix"
	organ_flags = ORGAN_ORGANIC

/datum/movespeed_modifier/cp13_bones
	multiplicative_slowdown = 0.3

/obj/item/organ/cp13_bones/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	recipient.add_movespeed_modifier(/datum/movespeed_modifier/cp13_bones)

/obj/item/organ/cp13_bones/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	recipient?.remove_movespeed_modifier(/datum/movespeed_modifier/cp13_bones)
	return ..()

/obj/item/organ/ears/cp13_dwarf
	name = "резонансные уши дворфа"
	desc = "Если в пределах пяти клеток вместе с вами соберутся хотя бы четыре живых дворфа, сила удара и защита удваиваются."

/// Only check for a group on a hit, never on a global life tick.
/mob/living/carbon/proc/cp13_dwarf_group()
	if(!cp13_has(ORGAN_SLOT_EARS, /obj/item/organ/ears/cp13_dwarf) || HAS_TRAIT(src, TRAIT_DEAF))
		return FALSE
	var/count = 0
	for(var/mob/living/carbon/human/nearby in range(5, src))
		if(nearby.stat != DEAD && is_species(nearby, /datum/species/cp13_dwarf) && ++count >= 4)
			return TRUE
	return FALSE

/mob/living/carbon/proc/cp13_dwarf_strike()
	var/multiplier = cp13_has("cp13_bones", /obj/item/organ/cp13_bones) ? 1.15 : 1
	return cp13_dwarf_group() ? multiplier * 2 : multiplier

/mob/living/carbon/proc/cp13_dwarf_defense()
	var/multiplier = cp13_has("cp13_bones", /obj/item/organ/cp13_bones) ? 0.85 : 1
	return cp13_dwarf_group() ? multiplier * 0.5 : multiplier

/// Moving a car requires a working heart throughout the pull, without granting
/// permanent push force against doors, walls, other creatures or machinery.
/atom/movable/proc/cp13_can_tow_car(atom/movable/cargo)
	if(!istype(cargo, /obj/vehicle/sealed/car) || cargo.move_resist > MOVE_FORCE_VERY_STRONG || !iscarbon(src))
		return FALSE
	var/mob/living/carbon/puller = src
	return puller.cp13_has(ORGAN_SLOT_HEART, /obj/item/organ/heart/cp13_dwarf)

/obj/vehicle/sealed/car/can_be_pulled(atom/movable/user, force)
	if(ismovable(user) && user.cp13_can_tow_car(src))
		force = max(force, move_resist * MOVE_FORCE_PULL_RATIO)
	return ..(user, force)

/datum/species/ethereal/cp13_anatomy()
	return list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cp13_light,
		ORGAN_SLOT_STOMACH = null,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_elf,
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain/cp13_light,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/cp13_light,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cp13_elf,
	)

/datum/species/ethereal/cp13_twilight/cp13_anatomy()
	return list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart/ethereal/cp13_twilight,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/ethereal/cp13_twilight,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_elf,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_twilight,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cp13_elf/twilight,
	)

/obj/item/organ/liver/cp13_elf
	parent_type = /obj/item/organ/liver/cp13_blood
	name = "электролитическая печень"
	desc = "Заменяет кровь владельца жидким электричеством."
	blood_id = BLOOD_TYPE_ETHEREAL

/obj/item/organ/brain/cp13_light
	name = "параллельный мозг"
	desc = "На 20% сокращает подготовку, активацию и перезарядку демонов."

/mob/living/proc/cp13_light_brain()
	var/mob/living/carbon/body = src
	return iscarbon(body) && body.cp13_has(ORGAN_SLOT_BRAIN, /obj/item/organ/brain/cp13_light)

/mob/living/proc/cp13_network_link()
	var/mob/living/carbon/body = src
	return has_neural_implant() || (iscarbon(body) && body.has_living_brain() && body.cp13_has(ORGAN_SLOT_HEART, /obj/item/organ/heart/cp13_light))

/obj/item/organ/heart/cp13_light
	name = "сетевое сердце"
	desc = "Позволяет войти в Сеть без нейроинтерфейса и получать питание при активной проекции."
	cp13_functions = list(ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_light)
	actions_types = list(/datum/action/item_action/organ_action/cp13_connect)

/datum/action/item_action/organ_action/cp13_connect
	name = "Войти в Сеть"
	desc = "Проекция без нейроинтерфейса. Во время подключения сердце восстанавливает сытость."

/obj/item/organ/heart/cp13_light/ui_action_click()
	if(cp13_working() && owner.stat == CONSCIOUS && owner.cp13_network_link())
		return owner.start_cyberspace_session()
	return FALSE

/obj/item/organ/stomach/cp13_light
	name = "сетевой метаболизм"
	organ_traits = list(TRAIT_NOHUNGER, "elf_network_diet")

/obj/item/organ/heart/cp13_light/on_life(seconds_per_tick)
	. = ..()
	if(owner?.is_projected_into_cyberspace() && cp13_working())
		owner.adjust_satiation(2 * seconds_per_tick, network_feed = TRUE)

/obj/item/organ/ears/cp13_elf
	name = "заострённые уши светлого эльфириала"
	desc = "Улавливают направление до ближайшего сетевого узла на этаже."
	visual = TRUE
	dna_block = /datum/dna_block/feature/accessory/ears
	bodypart_overlay = /datum/bodypart_overlay/mutant/cat_ears/cp13_elf
	sprite_accessory_override = /datum/sprite_accessory/ears/cat/miqo
	actions_types = list(/datum/action/item_action/organ_action/cp13_locate, /datum/action/item_action/organ_action/cp13_ear_shape)
	COOLDOWN_DECLARE(listen_again)

/obj/item/organ/ears/cp13_elf/twilight
	name = "заострённые уши сумрачного эльфириала"
	desc = "Слышат ближайший источник энергии в радиусе 10 клеток."
	sprite_accessory_override = /datum/sprite_accessory/ears/cat/lynx

/// Elongated side fins. The accessory preference selects the profile, but
/// these ears have their own directional silhouette and cache key.
/datum/bodypart_overlay/mutant/cat_ears/cp13_elf
	layers = EXTERNAL_FRONT

/datum/bodypart_overlay/mutant/cat_ears/cp13_elf/icon_render_key(obj/item/bodypart/limb)
	. = ..()
	. += "cp13_elf"

/datum/bodypart_overlay/mutant/cat_ears/cp13_elf/get_image(image_layer, obj/item/bodypart/limb)
	var/static/list/profiles = list()
	var/style = get_base_icon_state()
	if(!profiles[style])
		var/icon/ear_icon = icon('icons/blanks/32x32.dmi', "nothing")
		for(var/facing in GLOB.cardinals)
			var/icon/frame = icon('icons/blanks/32x32.dmi', "nothing", SOUTH)
			for(var/side in list(-1, 1))
				if((facing == EAST && side == 1) || (facing == WEST && side == -1))
					continue
				var/start = (side == 1 ? 21 : 12)
				if(facing == EAST || facing == WEST)
					start -= side * 3
				for(var/step in 0 to 5)
					var/column = start + side * step
					var/top = 25 + round(step * (style == "big" ? 0.5 : 0.8))
					var/bottom = top - round((5 - step) * (style == "big" ? 0.92 : 0.72))
					frame.DrawBox("#664660", column, bottom, column, top)
					if(top > bottom)
						frame.DrawBox("#d49ab4", column, bottom + 1, column, top)
					frame.DrawBox("#ffd8da", column, top)
				if(style == "lynx")
					frame.DrawBox("#815383", start + 4 * side, 29, start + 4 * side, 31)
			ear_icon.Insert(frame, "nothing", facing)
		profiles[style] = ear_icon
	return mutable_appearance(profiles[style], "nothing", layer = image_layer)

/datum/action/item_action/organ_action/cp13_ear_shape
	name = "Выбрать форму ушей"

/datum/action/item_action/organ_action/cp13_ear_shape/do_effect(trigger_flags)
	var/obj/item/organ/ears/cp13_elf/ears = target
	var/static/list/styles = list("Удлинённые" = /datum/sprite_accessory/ears/cat/miqo, "С кисточками" = /datum/sprite_accessory/ears/cat/lynx, "Крупные" = /datum/sprite_accessory/ears/cat/big)
	var/choice = tgui_input_list(owner, "Форма ушей", name, styles)
	if(!choice || QDELETED(ears) || !owner || ears.owner != owner)
		return FALSE
	ears.bodypart_overlay.set_appearance(styles[choice])
	ears.owner.update_body_parts()
	return TRUE

/datum/action/item_action/organ_action/cp13_locate
	name = "Прислушаться к сигналу"

/obj/item/organ/ears/cp13_elf/proc/find_source()
	var/datum/cyberspace_layer/layer = SScyberspace?.get_layer()
	var/datum/cyberspace_node/node = layer?.get_nearest_node_matching(owner, TRUE)
	return get_turf(node?.anchor)

/obj/item/organ/ears/cp13_elf/twilight/find_source()
	var/turf/nearest
	for(var/obj/source in range(10, owner))
		if(!cp13_source_charge(source))
			continue
		if(!nearest || get_dist(owner, source) < get_dist(owner, nearest))
			nearest = get_turf(source)
	return nearest

/obj/item/organ/ears/cp13_elf/ui_action_click()
	if(!cp13_working() || HAS_TRAIT(owner, TRAIT_DEAF) || !COOLDOWN_FINISHED(src, listen_again))
		return FALSE
	COOLDOWN_START(src, listen_again, 5 SECONDS)
	var/turf/source = find_source()
	if(!source || source.z != owner.z)
		to_chat(owner, span_notice("Сигнал не обнаружен."))
		return FALSE
	to_chat(owner, span_notice("Источник сигнала на [get_dist(owner, source)] кл. от вас ([dir2text(get_dir(owner, source))])."))
	return TRUE

/obj/item/organ/eyes/cp13_light
	name = "сетчатка светлого эльфириала"
	desc = "На пять секунд отмечает видимые сетевые устройства."
	actions_types = list(/datum/action/item_action/organ_action/cp13_trace)
	COOLDOWN_DECLARE(trace_again)

/datum/action/item_action/organ_action/cp13_trace
	name = "Показать объекты Сети"

/obj/item/organ/eyes/cp13_light/ui_action_click()
	if(!cp13_working() || !owner.client || owner.is_blind() || !COOLDOWN_FINISHED(src, trace_again))
		return FALSE
	COOLDOWN_START(src, trace_again, 10 SECONDS)
	for(var/obj/machinery/device in view(7, owner))
		if(!device.is_operational || !is_cyberspace_network_object(device))
			continue
		var/image/trace = image('icons/mob/actions/actions_items.dmi', device, "bci_network", ABOVE_MOB_LAYER)
		trace.color = "#61f6ff"
		flick_overlay_global(trace, list(owner.client), 5 SECONDS)
	return TRUE

/obj/item/organ/biogenic_skin/cp13_twilight
	name = "диэлектрическая кожа"
	desc = "Изолирует ткани тела от ударов электрическим током."
	organ_traits = list(TRAIT_SHOCKIMMUNE)

/obj/item/organ/biogenic_skin/cp13_twilight/on_begin_failure()
	. = ..()
	if(owner)
		REMOVE_TRAIT(owner, TRAIT_SHOCKIMMUNE, REF(src))

/obj/item/organ/biogenic_skin/cp13_twilight/on_failure_recovery()
	. = ..()
	if(owner)
		ADD_TRAIT(owner, TRAIT_SHOCKIMMUNE, REF(src))

/obj/item/organ/stomach/ethereal/cp13_twilight
	name = "желудок-конденсатор"
	desc = "Заряжается от батарей и СМЕС по ПКМ, от АПЦ по ПКМ в боевом режиме. Четверть обычного заряда нужна для кристаллизации."
	organ_traits = list(TRAIT_NOHUNGER, "elf_network_diet")

/obj/item/organ/stomach/ethereal/cp13_twilight/adjust_charge(amount)
	if(amount > 0 && !cp13_working())
		return 0
	. = ..()
	if(. > 0 && owner)
		owner.adjust_satiation(100 * . / STANDARD_ETHEREAL_CHARGE, network_feed = TRUE)

/obj/machinery/power/smes/proc/cp13_available_charge()
	return (machine_stat & BROKEN) ? 0 : total_charge()

/proc/cp13_source_charge(obj/source)
	if(istype(source, /obj/machinery/power/smes))
		var/obj/machinery/power/smes/storage = source
		return storage.cp13_available_charge()
	if(istype(source, /obj/machinery/power/apc))
		var/obj/machinery/power/apc/controller = source
		return controller.cell?.charge() || 0
	if(istype(source, /obj/item/stock_parts/power_store))
		var/obj/item/stock_parts/power_store/cell = source
		return cell.charge()
	return 0

/obj/machinery/power/smes/attack_hand_secondary(mob/user, list/modifiers)
	var/mob/living/carbon/person = user
	if(!iscarbon(person) || !person.cp13_has(ORGAN_SLOT_STOMACH, /obj/item/organ/stomach/ethereal/cp13_twilight))
		return ..()
	var/obj/item/organ/stomach/ethereal/cp13_twilight/stomach = person.get_organ_slot(ORGAN_SLOT_STOMACH)
	if(stomach.drain_time > world.time || !person.can_perform_action(src) || !person.Adjacent(src))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	stomach.drain_time = world.time + 3 SECONDS
	if(do_after(person, 3 SECONDS, target = src) && !QDELETED(stomach) && stomach.owner == person && stomach.cp13_working() && person.Adjacent(src))
		var/to_drain = min(cp13_available_charge(), ETHEREAL_CHARGE_FULL - stomach.cell.charge(), 0.25 * STANDARD_ETHEREAL_CHARGE)
		if(to_drain > 0)
			var/taken = adjust_charge(-to_drain)
			stomach.adjust_charge(taken)
			balloon_alert(user, "заряд получен")
		else
			balloon_alert(user, "зарядка недоступна")
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/item/organ/heart/ethereal/cp13_twilight
	name = "сумрачное ядро"
	desc = "После смерти создаёт прочный восстанавливающий кристалл, если уцелело и заряжен желудок-конденсатор."

/obj/item/organ/heart/ethereal/cp13_twilight/proc/can_crystallize()
	if(!cp13_working() || !owner.cp13_has(ORGAN_SLOT_STOMACH, /obj/item/organ/stomach/ethereal/cp13_twilight))
		return FALSE
	var/obj/item/organ/stomach/ethereal/cp13_twilight/stomach = owner.get_organ_slot(ORGAN_SLOT_STOMACH)
	return stomach.cell.charge() >= 0.25 * STANDARD_ETHEREAL_CHARGE

/obj/item/organ/heart/ethereal/cp13_twilight/on_stat_change(mob/living/victim, new_stat)
	SIGNAL_HANDLER
	if(new_stat == DEAD && !can_crystallize())
		return
	return ..()

/obj/item/organ/heart/ethereal/cp13_twilight/crystalize(mob/living/ethereal)
	if(!can_crystallize())
		stop_crystalization_process(ethereal)
		return
	. = ..()
	if(current_crystal)
		var/obj/item/organ/stomach/ethereal/cp13_twilight/stomach = owner.get_organ_slot(ORGAN_SLOT_STOMACH)
		stomach.adjust_charge(-0.25 * STANDARD_ETHEREAL_CHARGE)

/obj/item/organ/heart/ethereal/cp13_twilight/on_begin_failure()
	. = ..()
	if(owner && crystalize_timer_id)
		stop_crystalization_process(owner)
	QDEL_NULL(current_crystal)

/datum/species/resomi/cp13_rezomer/cp13_anatomy()
	return list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cp13_rezomer,
		ORGAN_SLOT_LIVER = null,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_rezomer,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_rezomer,
		"cp13_muscles" = /obj/item/organ/cp13_rezomer_muscles,
	)

/obj/item/organ/heart/cp13_rezomer
	name = "наноматрица резомера"
	desc = "Перекачивает и фильтрует нанокровь. Заменяет сердце и печень."
	cp13_functions = list(ORGAN_SLOT_LIVER = /obj/item/organ/liver/cp13_rezomer)

/obj/item/organ/liver/cp13_rezomer
	parent_type = /obj/item/organ/liver/cp13_blood
	name = "фильтр наноматрицы"
	blood_id = "Нанокровь"

/obj/item/organ/biogenic_skin/cp13_rezomer
	name = "оптическая кожа резомера"
	desc = "Усиливает хамелеон на 30 единиц и ускоряет маскировку даже на бегу."

/obj/item/organ/stomach/cp13_rezomer
	name = "термический желудок резомера"
	desc = "Переваривает органическую пищу. При нагреве тела на 20 градусов ускоряет восстановление, но усиливает урон от холода на 50%."

/obj/item/organ/stomach/cp13_rezomer/on_life(seconds_per_tick)
	. = ..()
	if(!cp13_working() || owner.stat == DEAD)
		return
	if(owner.on_fire || owner.bodytemperature >= owner.get_body_temp_normal() + 20)
		owner.cp13_repair_rezomer((owner.on_fire ? 2 : 1) * seconds_per_tick)

/// Only the physical organs have a repairable health pool. The filter shares the heart's one.
/mob/living/carbon/proc/cp13_repair_rezomer(amount)
	heal_overall_damage(brute = amount, burn = amount)
	var/static/list/repairable = list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cp13_rezomer,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cp13_rezomer,
		ORGAN_SLOT_SKIN = /obj/item/organ/biogenic_skin/cp13_rezomer,
		"cp13_muscles" = /obj/item/organ/cp13_rezomer_muscles,
	)
	for(var/key in repairable)
		var/obj/item/organ/part = get_organ_slot(key)
		if(istype(part, repairable[key]) && part.damage > 0)
			part.apply_organ_damage(-amount)

/obj/item/organ/cp13_rezomer_muscles
	name = "наномышцы резомера"
	desc = "Усиливают колющие удары и позволяют заваривать повреждения тела и органов резомера сваркой вне боевого режима."
	slot = "cp13_muscles"
	zone = BODY_ZONE_CHEST
	icon_state = "appendix"
	organ_flags = ORGAN_ORGANIC

/obj/item/organ/cp13_rezomer_muscles/on_mob_insert(mob/living/carbon/recipient, special, movement_flags)
	. = ..()
	RegisterSignal(recipient, COMSIG_ATOM_TOOL_ACT(TOOL_WELDER), PROC_REF(on_weld))

/obj/item/organ/cp13_rezomer_muscles/on_mob_remove(mob/living/carbon/recipient, special, movement_flags)
	if(recipient)
		UnregisterSignal(recipient, COMSIG_ATOM_TOOL_ACT(TOOL_WELDER))
	return ..()

/obj/item/organ/cp13_rezomer_muscles/proc/on_weld(mob/living/carbon/patient, mob/living/user, obj/item/tool)
	SIGNAL_HANDLER
	if(user.combat_mode || patient != owner)
		return NONE
	INVOKE_ASYNC(src, PROC_REF(weld), patient, user, tool)
	return ITEM_INTERACT_BLOCKING

/obj/item/organ/cp13_rezomer_muscles/proc/weld(mob/living/carbon/patient, mob/living/user, obj/item/tool)
	if(!tool.tool_start_check(user, amount = 1))
		return
	patient.balloon_alert(user, "сварка тканей...")
	if(!tool.use_tool(patient, user, 3 SECONDS, amount = 1, volume = 50) || QDELETED(patient) || patient != owner)
		return
	patient.cp13_repair_rezomer(10)
	patient.balloon_alert(user, "ткани заварены")
