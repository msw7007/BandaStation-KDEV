/datum/inventory_slot/human/undershirt
	name = "undershirt"
	icon_state = "uniform"
	icon_full = "template"
	screen_loc = ui_undershirt
	slot_id = ITEM_SLOT_UNDERSHIRT
	screen_group = HUD_GROUP_TOGGLEABLE_INVENTORY

/datum/inventory_slot/human/underwear
	name = "underwear"
	icon_state = "uniform"
	icon_full = "template"
	screen_loc = ui_underwear
	slot_id = ITEM_SLOT_UNDERWEAR
	screen_group = HUD_GROUP_TOGGLEABLE_INVENTORY

/datum/inventory_slot/human/tights
	name = "socks"
	icon_state = "shoes"
	icon_full = "template"
	screen_loc = ui_tights
	slot_id = ITEM_SLOT_TIGHTS
	screen_group = HUD_GROUP_TOGGLEABLE_INVENTORY

/datum/inventory_slot/human/shoulder_left
	name = "left shoulder"
	icon_state = "back"
	icon_full = "template_small"
	screen_loc = ui_shoulder_l
	slot_id = ITEM_SLOT_SHOULDER_LEFT
	screen_group = HUD_GROUP_TOGGLEABLE_INVENTORY

/datum/inventory_slot/human/shoulder_right
	name = "right shoulder"
	icon_state = "back"
	icon_full = "template_small"
	screen_loc = ui_shoulder_r
	slot_id = ITEM_SLOT_SHOULDER_RIGHT
	screen_group = HUD_GROUP_TOGGLEABLE_INVENTORY

/datum/inventory_slot/human/pants
	name = "pants"
	icon_state = "uniform"
	icon_full = "template"
	screen_loc = ui_pants
	slot_id = ITEM_SLOT_PANTS
	screen_group = HUD_GROUP_TOGGLEABLE_INVENTORY

#define CP13_HUD_GLYPHS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/glyphs_16x16.dmi'
#define CP13_HUD_LARGE_GLYPHS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/glyphs_32x32.dmi'
#define CP13_HUD_MOVEMENT 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/movement_32x16.dmi'
#define CP13_HUD_FRAME16 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/frames_16x16.dmi'
#define CP13_HUD_FRAME32 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/frames_32x32.dmi'
#define CP13_HUD_FRAME_WIDE 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/frames_32x16.dmi'
#define CP13_HUD_STATUS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/frames_16x32.dmi'
#define CP13_HUD_FLOOR 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/floor_16x32.dmi'
#define CP13_HUD_HANDS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/hands_32x32.dmi'
#define CP13_HUD_INVENTORY 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/inventory_32x32.dmi'
#define CP13_HUD_ACTION_FRAME 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/frames_24x16.dmi'
#define CP13_HUD_STATUS_CARDS 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/frames_24x32.dmi'
#define CP13_HUD_DOLL 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/health_doll_height38_width32.dmi'
#define CP13_HUD_DOLL_LOCATION "EAST-1:0,SOUTH:2"
#define CP13_HUD_VITALS_LOCATION "EAST-2:14,SOUTH+1:16"
#define CP13_HUD_MOOD_LOCATION "EAST-2:7,SOUTH+1:8"
#define CP13_HUD_ENERGY_LOCATION "EAST-2:14,SOUTH+1:2"
#define CP13_HUD_CARD_WIDTH 24
#define CP13_HUD_CARD_GAP 2
#define CP13_HUD_ACTIONS_PER_ROW 6
#define CP13_HUD_ACTION_LIMIT (2 * CP13_HUD_ACTIONS_PER_ROW)
#define CP13_HUD_STATUS_LIMIT 8

/datum/hud/human
	var/cp13_underwear_shown = FALSE
	var/datum/emote_panel/cp13_emote_panel
	/// Real alerts mapped to their owned compact cards; no empty placeholders.
	var/list/cp13_status_cards = list()

/atom/movable/screen
	var/cp13_frame_file
	var/cp13_frame_state
	var/cp13_frame_shape
	var/cp13_frame_hovered = FALSE
	var/atom/movable/screen/cp13_button_frame/cp13_frame

/atom/movable/screen/Destroy()
	QDEL_NULL(cp13_frame)
	return ..()

/atom/movable/screen/cp13_button_frame
	name = ""
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/cp13_button_frame/Destroy()
	get_mob()?.canon_client?.screen -= src
	invisibility = INVISIBILITY_ABSTRACT
	return ..()

/datum/hud/human/Destroy()
	QDEL_NULL(cp13_emote_panel)
	for(var/key in cp13_status_cards.Copy())
		qdel(cp13_status_cards[key])
	cp13_status_cards = null
	return ..()

/atom/movable/screen/proc/cp13_set_art(icon_file, state, frame_file = CP13_HUD_FRAME16, frame_state = "idle")
	// `in` binds below assignment in DM; without parentheses every resource is truthy.
	var/is_frame = (icon_file in list(CP13_HUD_FRAME16, CP13_HUD_FRAME32, CP13_HUD_FRAME_WIDE, CP13_HUD_STATUS))
	icon = icon_file
	icon_state = state
	if(is_frame)
		// Tint the frame, not maptext or the equipped item in vis_contents.
		icon = null
		frame_file = icon_file
		frame_state = state
	color = null
	cp13_frame_file = frame_file
	cp13_frame_state = frame_state
	if(!is_frame && mouse_opacity != MOUSE_OPACITY_TRANSPARENT)
		mouse_opacity = MOUSE_OPACITY_OPAQUE
	cp13_refresh_frame()

/atom/movable/screen/proc/cp13_refresh_frame()
	underlays = null
	if(!cp13_frame_file)
		QDEL_NULL(cp13_frame)
		return
	var/state = cp13_frame_state
	if(cp13_frame_hovered && (state in list("idle", "outline", "grid")))
		state = "hover"
	if(cp13_frame_shape)
		state = "[cp13_frame_shape]_[state]"
	if(isnull(icon))
		QDEL_NULL(cp13_frame)
		underlays = list(mutable_appearance(cp13_frame_file, state, appearance_flags = APPEARANCE_UI))
		return
	// Frame-only screen objects render independently of the glyph's appearance.
	// Defer during Initialize: the factory has not assigned the HUD group yet.
	if(!hud || !hud_group_key)
		return
	if(!cp13_frame)
		cp13_frame = hud.add_screen_object(/atom/movable/screen/cp13_button_frame, "cp13_frame:[REF(src)]", hud_group_key)
	else if(cp13_frame.hud_group_key != hud_group_key)
		hud.screen_groups?[cp13_frame.hud_group_key] -= cp13_frame
		LAZYOR(hud.screen_groups[hud_group_key], cp13_frame)
		cp13_frame.hud_group_key = hud_group_key
	cp13_frame.icon = cp13_frame_file
	cp13_frame.icon_state = state
	cp13_frame.screen_loc = screen_loc
	cp13_frame.plane = plane
	cp13_frame.layer = layer - 0.01
	cp13_frame.invisibility = invisibility

/atom/movable/screen/MouseEntered(location, control, params)
	. = ..()
	if(cp13_frame_file && mouse_opacity != MOUSE_OPACITY_TRANSPARENT && usr == get_mob())
		cp13_frame_hovered = TRUE
		cp13_refresh_frame()

/atom/movable/screen/MouseExited(location, control, params)
	. = ..()
	if(cp13_frame_hovered)
		cp13_frame_hovered = FALSE
		cp13_refresh_frame()

// Apply after the shared factory assigns ui_style, including late-created controls.
/datum/hud/human/add_screen_object(atom/movable/screen/new_object, hud_key, group_key = HUD_GROUP_STATIC, ui_icon, ui_loc, update_screen = FALSE)
	if(new_object == /atom/movable/screen/inventory)
		new_object = /atom/movable/screen/inventory/cp13
	else if(new_object == /atom/movable/screen/inventory/hand)
		new_object = /atom/movable/screen/inventory/hand/cp13
	else if(hud_key == HUD_MOB_PALETTE_UP)
		new_object = /atom/movable/screen/palette_scroll/cp13/up
	else if(hud_key == HUD_MOB_PALETTE_DOWN)
		new_object = /atom/movable/screen/palette_scroll/cp13/down
	else if(hud_key == HUD_MOB_TOGGLE_PALETTE)
		new_object = /atom/movable/screen/button_palette/cp13
	else if(hud_key == HUD_MOB_INTENTS)
		new_object = /atom/movable/screen/combattoggle/cp13
	else if(hud_key == HUD_MOB_SLEEP)
		new_object = /atom/movable/screen/sleep/cp13
	else if(hud_key == HUD_MOB_MEMORIES)
		new_object = /atom/movable/screen/memories/cp13
	else if(hud_key == HUD_MOB_ZONE_SELECTOR)
		new_object = /atom/movable/screen/zone_sel/cp13
		ui_icon = null
	else if(hud_key == HUD_MOB_HEALTHDOLL)
		new_object = /atom/movable/screen/healthdoll/cp13
	// Publish only after the glyph and its frame have both been registered.
	. = ..(new_object, hud_key, group_key, ui_icon, ui_loc, FALSE)
	var/atom/movable/screen/button = .
	switch(hud_key)
		if(HUD_MOB_LANGUAGE_MENU)
			button.cp13_frame_shape = "cut_top_right"
			button.cp13_set_art(CP13_HUD_GLYPHS, "language")
			button.screen_loc = "EAST:10,SOUTH+2:21"
		if(HUD_MOB_CRAFTING_MENU)
			button.cp13_frame_shape = "square"
			button.cp13_set_art(CP13_HUD_GLYPHS, "craft")
			button.screen_loc = "EAST:10,SOUTH+2:5"
		if(HUD_MOB_NAVIGATE_MENU)
			button.cp13_frame_shape = "square"
			button.cp13_set_art(CP13_HUD_GLYPHS, "navigate")
			button.screen_loc = "EAST:10,SOUTH:21"
		if(HUD_MOB_AREA_CREATOR)
			button.cp13_frame_shape = "cut_bottom_right"
			button.cp13_set_art(CP13_HUD_GLYPHS, "area_create")
			button.screen_loc = "EAST:10,SOUTH:5"
		if(HUD_MOB_THROW)
			button.cp13_frame_shape = "square"
			button.cp13_set_art(CP13_HUD_GLYPHS, mymob.throw_mode ? "act_throw_on" : "act_throw")
		if(HUD_MOB_FLOOR_CHANGER)
			button.cp13_set_art(CP13_HUD_FLOOR, "floor_change_v", CP13_HUD_STATUS, "split")
		if(HUD_MOB_MEMORIES)
			button.cp13_frame_shape = "square"
			button.cp13_set_art(CP13_HUD_GLYPHS, "memories")
		if(HUD_MOB_RESIST)
			button.cp13_frame_shape = "cut_top_right"
			button.cp13_set_art(CP13_HUD_GLYPHS, "resist")
		if(HUD_MOB_SLEEP)
			button.cp13_set_art(CP13_HUD_GLYPHS, "sleep")
			button.maptext_width = 16
			button.maptext_height = 16
		if(HUD_MOB_MOVE_INTENT, HUD_MOB_REST, HUD_MOB_CP13_JUMP, HUD_MOB_CP13_STEALTH)
			button.update_appearance()
		if(HUD_MOB_MOOD)
			button.screen_loc = CP13_HUD_MOOD_LOCATION
			button.transform = matrix(0.5, 0, 0, 0, 0.5, 0)
			var/atom/movable/screen/cp13_vital_meter/health/meter = screen_objects["cp13_health_meter"]
			meter?.refresh_badge()
		if(HUD_MOB_INTENTS)
			button.update_appearance()
	if(button.cp13_frame_file)
		button.cp13_refresh_frame()
	if(button.mouse_over_pointer == MOUSE_HAND_POINTER)
		button.mouse_over_pointer = 'icons/effects/mouse_pointers/examine_pointer.dmi'
	if(update_screen)
		show_hud(hud_version)

/datum/hud/human/initialize_screen_objects()
	. = ..()
	remove_screen_object(HUD_HUMAN_TOGGLE_INVENTORY, update = FALSE)
	add_screen_object(/atom/movable/screen/human/toggle/cp13, HUD_HUMAN_TOGGLE_INVENTORY, HUD_GROUP_STATIC)
	remove_screen_object(HUD_MOB_DROP, update = FALSE)
	add_screen_object(/atom/movable/screen/drop/cp13, HUD_MOB_DROP, HUD_GROUP_STATIC)
	remove_screen_object(HUD_MOB_PULL, update = FALSE)
	add_screen_object(/atom/movable/screen/cp13_emotes, "cp13_emotes", HUD_GROUP_STATIC)
	add_screen_object(/atom/movable/screen/cp13_jump, HUD_MOB_CP13_JUMP, HUD_GROUP_HOTKEYS)
	add_screen_object(/atom/movable/screen/cp13_stealth, HUD_MOB_CP13_STEALTH, HUD_GROUP_HOTKEYS)
	add_screen_object(/atom/movable/screen/cp13_underwear, "cp13_underwear", HUD_GROUP_TOGGLEABLE_INVENTORY)
	add_screen_object(/atom/movable/screen/cp13_accessories, "cp13_accessories", HUD_GROUP_TOGGLEABLE_INVENTORY)
	remove_screen_object(HUD_MOB_STAMINA, update = FALSE)
	add_screen_object(/atom/movable/screen/cp13_vital_meter/experience, "cp13_experience_meter", HUD_GROUP_INFO)
	add_screen_object(/atom/movable/screen/cp13_vital_meter/health, "cp13_health_meter", HUD_GROUP_INFO)
	add_screen_object(/atom/movable/screen/cp13_vital_meter/stamina, "cp13_stamina_meter", HUD_GROUP_INFO)
	add_screen_object(/atom/movable/screen/cp13_vital_meter/energy, "cp13_energy_meter", HUD_GROUP_INFO)
	add_screen_object(/atom/movable/screen/cp13_vital_pulse, "cp13_vital_pulse", HUD_GROUP_INFO)
	cp13_position_controls()
	cp13_update_health_meter()
	cp13_update_vitals()

/datum/hud/human/on_viewdata_update(datum/source, view)
	. = ..()
	listed_actions?.refresh_actions()

/mob/living/carbon/human/update_stamina_hud(shown_stamina_loss)
	. = ..()
	var/datum/hud/human/human_hud = hud_used
	if(client && istype(human_hud))
		human_hud.cp13_update_stamina_meter()

/datum/hud/human/proc/cp13_update_stamina_meter()
	var/mob/living/carbon/human/owner = mymob
	var/atom/movable/screen/cp13_vital_meter/stamina/meter = screen_objects["cp13_stamina_meter"]
	if(!istype(owner) || QDELETED(meter))
		return
	var/previous_stamina = meter.meter_percent
	meter.set_meter(owner.stat == DEAD ? 0 : owner.stamina, owner.get_cyberpunk_stamina_limit())
	if(owner.client && owner.stat != DEAD && previous_stamina - meter.meter_percent >= 5)
		cp13_pulse_vital(meter)

/datum/hud/human/proc/cp13_update_health_meter()
	var/mob/living/carbon/human/owner = mymob
	var/atom/movable/screen/cp13_vital_meter/health/meter = screen_objects["cp13_health_meter"]
	if(!istype(owner) || QDELETED(meter))
		return
	var/health_value = owner.health
	if(owner.stat != DEAD)
		var/datum/status_effect/grouped/screwy_hud/strongest_override
		for(var/datum/status_effect/grouped/screwy_hud/distortion in owner.status_effects)
			if(!strongest_override || distortion.priority > strongest_override.priority)
				strongest_override = distortion
		if(strongest_override)
			health_value = strongest_override.override_icon == "health0" ? owner.maxHealth : 0
	var/previous_health = meter.health_value
	meter.set_health(health_value, owner.maxHealth, owner.stat == DEAD)
	if(owner.client && !isnull(previous_health) && previous_health - meter.health_value >= 5)
		cp13_pulse_vital(meter)

/datum/hud/human/proc/cp13_update_vitals()
	var/mob/living/carbon/human/owner = mymob
	var/atom/movable/screen/cp13_vital_meter/experience/experience = screen_objects["cp13_experience_meter"]
	var/atom/movable/screen/cp13_vital_meter/energy/energy = screen_objects["cp13_energy_meter"]
	if(!istype(owner) || QDELETED(experience) || QDELETED(energy))
		return

	cp13_update_stamina_meter()
	experience.set_meter(owner.mind?.unconverted_general_experience || 0, ATTRIBUTE_LEVEL_POINT_EXPERIENCE)
	if(owner.stat == DEAD)
		energy.set_source("Личная энергия", 0, owner.max_energy_pool)
		return

	var/previous_source = energy.source_label
	var/previous_energy = energy.meter_percent
	var/obj/vehicle/sealed/mecha/mech = owner.loc
	var/obj/item/mod/control/suit = owner.back
	if(istype(mech) && mech.cell)
		energy.set_source("Заряд меха", mech.cell.charge, mech.cell.maxcharge)
	else if(istype(suit) && suit.core)
		energy.set_source("Заряд MOD-костюма", suit.get_charge(), suit.get_max_charge())
	else
		var/obj/item/organ/stomach/ethereal/ethereal_stomach = owner.get_organ_slot(ORGAN_SLOT_STOMACH)
		if(istype(ethereal_stomach) && ethereal_stomach.cell)
			energy.set_source("Электрический заряд", ethereal_stomach.cell.charge(), ETHEREAL_CHARGE_FULL)
		else
			energy.set_source("Личная энергия", owner.energy_pool, owner.max_energy_pool)

	var/source_changed = previous_source && previous_source != energy.source_label
	if(owner.client && (source_changed || previous_energy - energy.meter_percent >= 5))
		cp13_pulse_vital(energy)

/datum/hud/human/proc/cp13_pulse_vital(atom/movable/screen/cp13_vital_meter/meter)
	var/atom/movable/screen/cp13_vital_pulse/pulse = screen_objects["cp13_vital_pulse"]
	if(!QDELETED(pulse) && world.time >= pulse.next_pulse)
		pulse.next_pulse = world.time + 0.9 SECONDS
		pulse.screen_loc = meter.screen_loc
		flick(meter.meter_kind, pulse)

/atom/movable/screen/cp13_vital_pulse
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/vital_pulse_50x17.dmi'
	icon_state = "blank"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = 3
	var/next_pulse = 0

/atom/movable/screen/cp13_vital_meter
	icon = 'modular_bandastation/cyberpunk_modular/cyberpunk/icons/hud/cp13/vital_meters_50x17.dmi'
	mouse_opacity = MOUSE_OPACITY_ICON
	var/meter_kind
	var/meter_percent = 0

/atom/movable/screen/cp13_vital_meter/proc/set_meter(value, maximum)
	var/percent = maximum > 0 ? clamp(round(value / maximum * 100), 0, 100) : 0
	if(meter_percent == percent)
		return
	meter_percent = percent
	refresh_meter_icon()

/atom/movable/screen/cp13_vital_meter/proc/refresh_meter_icon()
	icon_state = "[meter_kind]_[meter_percent]"

/atom/movable/screen/cp13_vital_meter/MouseExited(location, control, params)
	. = ..()
	if(usr == get_mob())
		closeToolTip(usr)

/atom/movable/screen/cp13_vital_meter/health
	name = "Здоровье"
	meter_kind = "health"
	icon_state = "health_0"
	screen_loc = CP13_HUD_VITALS_LOCATION
	var/health_value
	var/owner_dead = FALSE

/atom/movable/screen/cp13_vital_meter/health/proc/set_health(value, maximum, is_dead)
	var/was_dead = owner_dead
	health_value = round(value)
	owner_dead = is_dead
	set_meter(is_dead ? 0 : value, maximum)
	if(was_dead != owner_dead)
		refresh_badge()

/atom/movable/screen/cp13_vital_meter/health/proc/refresh_badge()
	var/atom/movable/screen/mood/mood_icon = hud?.screen_objects[HUD_MOB_MOOD]
	if(!QDELETED(mood_icon))
		mood_icon.alpha = owner_dead ? 0 : initial(mood_icon.alpha)
		mood_icon.mouse_opacity = owner_dead ? MOUSE_OPACITY_TRANSPARENT : initial(mood_icon.mouse_opacity)
	update_appearance(UPDATE_OVERLAYS)

/atom/movable/screen/cp13_vital_meter/health/update_overlays()
	. = ..()
	if(owner_dead)
		. += mutable_appearance(icon, "skull")

/atom/movable/screen/cp13_vital_meter/stamina
	name = "Выносливость"
	meter_kind = "stamina"
	icon_state = "stamina_0"
	screen_loc = CP13_HUD_VITALS_LOCATION

/atom/movable/screen/cp13_vital_meter/stamina/MouseEntered(location, control, params)
	. = ..()
	var/mob/living/carbon/human/owner = get_mob()
	if(!istype(owner) || usr != owner)
		return
	var/stamina = owner.stat == DEAD ? 0 : round(owner.stamina)
	openToolTip(owner, src, params, title = "[name] [stamina]/[round(owner.get_cyberpunk_stamina_limit())]", content = "Вода [round(owner.hydration)] · Отдых [round(owner.tireness)]")

/atom/movable/screen/cp13_vital_meter/experience
	name = "Общий опыт"
	meter_kind = "experience"
	icon_state = "experience_0"
	screen_loc = CP13_HUD_VITALS_LOCATION

/atom/movable/screen/cp13_vital_meter/experience/MouseEntered(location, control, params)
	. = ..()
	var/mob/living/carbon/human/owner = get_mob()
	if(istype(owner) && usr == owner && owner.mind)
		openToolTip(owner, src, params, title = name, content = "[round(owner.mind.unconverted_general_experience, 0.1)] / [ATTRIBUTE_LEVEL_POINT_EXPERIENCE] до следующего очка")

/atom/movable/screen/cp13_vital_meter/energy
	name = "Энергия"
	meter_kind = "energy"
	icon_state = "energy_0"
	screen_loc = CP13_HUD_ENERGY_LOCATION
	var/source_label
	var/current_energy = 0
	var/maximum_energy = 0

/atom/movable/screen/cp13_vital_meter/energy/proc/set_source(source, value, maximum)
	source_label = source
	current_energy = value || 0
	maximum_energy = maximum || 0
	set_meter(current_energy, maximum_energy)

/atom/movable/screen/cp13_vital_meter/energy/MouseEntered(location, control, params)
	. = ..()
	var/mob/living/carbon/human/owner = get_mob()
	if(!istype(owner) || usr != owner || !source_label)
		return
	var/details = "Нагрев [round(owner.chromity_overheat, 0.1)]/[round(owner.get_effective_chromity(), 0.1)]"
	var/datum/reagent/medicine/immunosuppressant/medicine = owner.reagents?.has_reagent(/datum/reagent/medicine/immunosuppressant, needs_metabolizing = TRUE)
	if(medicine)
		details += "<br>Лимит без иммунодепрессанта [round(owner.get_effective_chromity(include_immunosuppressant = FALSE), 0.1)]"
		if(medicine.volume <= 1)
			details += "<br>Действие иммунодепрессанта ослабевает."
	if(source_label != "Личная энергия")
		details = "Личная энергия [round(owner.energy_pool)]/[round(owner.max_energy_pool)]<br>[details]"
	openToolTip(owner, src, params, title = "[source_label] [round(current_energy)]/[round(maximum_energy)]", content = details)

// These two native HUD entries share one drawing and retain their separate update hooks.
/atom/movable/screen/zone_sel/cp13
	name = "Состояние тела и выбор цели"
	desc = "ЛКМ выбирает зону. ПКМ осматривает свои раны."
	icon = CP13_HUD_DOLL
	icon_state = "aim_surface"
	overlay_icon = CP13_HUD_DOLL
	selected_overlay_plane = ABOVE_HUD_PLANE
	screen_loc = CP13_HUD_DOLL_LOCATION
	mouse_opacity = MOUSE_OPACITY_ICON
	layer = 2
	var/hovered_aim_zone

/atom/movable/screen/zone_sel/cp13/Click(location, control, params)
	var/mob/living/carbon/owner = get_mob()
	if(!istype(owner) || owner != usr)
		return
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		owner.check_self_for_injuries()
		return TRUE
	return ..()

/atom/movable/screen/zone_sel/cp13/MouseMove(location, control, params)
	var/client/owner_client = usr?.client
	if(!owner_client || usr != get_mob())
		return
	var/list/pointer = params2list(params)
	var/zone = get_zone_at(text2num(LAZYACCESS(pointer, ICON_X)), text2num(LAZYACCESS(pointer, ICON_Y)))
	if(hovered_aim_zone == zone)
		return
	hovered_aim_zone = zone
	update_appearance(UPDATE_OVERLAYS)
	SSmouse_entered.hovers[owner_client] = src

/atom/movable/screen/zone_sel/cp13/MouseExited(location, control, params)
	if(usr == get_mob() && hovered_aim_zone)
		hovered_aim_zone = null
		update_appearance(UPDATE_OVERLAYS)
	return ..()

/atom/movable/screen/zone_sel/cp13/get_tip_name()
	if(hovered_aim_zone == BODY_ZONE_PRECISE_ABDOMEN)
		return "живот"
	if(hovered_aim_zone == BODY_ZONE_PRECISE_GROIN)
		return "пах"
	if(hovered_aim_zone)
		return ru_parse_zone(hovered_aim_zone)
	return ..()

/atom/movable/screen/zone_sel/cp13/get_zone_at(icon_x, icon_y)
	var/static/icon/hit_mask = icon(CP13_HUD_DOLL, "hit_mask")
	if(icon_x < 1 || icon_x > hit_mask.Width() || icon_y < 1 || icon_y > hit_mask.Height())
		return null
	var/static/list/zones_by_color = list(
		"#110101" = BODY_ZONE_HEAD,
		"#110102" = BODY_ZONE_CHEST,
		"#110103" = BODY_ZONE_L_ARM,
		"#110104" = BODY_ZONE_R_ARM,
		"#110105" = BODY_ZONE_L_LEG,
		"#110106" = BODY_ZONE_R_LEG,
		"#110107" = BODY_ZONE_PRECISE_NECK,
		"#110108" = BODY_ZONE_PRECISE_EYES,
		"#110109" = BODY_ZONE_PRECISE_EARS,
		"#11010a" = BODY_ZONE_PRECISE_NOSE,
		"#11010b" = BODY_ZONE_PRECISE_MOUTH,
		"#11010c" = BODY_ZONE_PRECISE_ABDOMEN,
		"#11010d" = BODY_ZONE_PRECISE_GROIN,
	)
	var/pixel = hit_mask.GetPixel(icon_x, icon_y)
	return pixel ? zones_by_color[LOWER_TEXT(copytext(pixel, 1, 8))] : null

/atom/movable/screen/zone_sel/cp13/get_overlay_state(zone)
	switch(zone)
		if(BODY_ZONE_PRECISE_L_HAND)
			zone = BODY_ZONE_L_ARM
		if(BODY_ZONE_PRECISE_R_HAND)
			zone = BODY_ZONE_R_ARM
		if(BODY_ZONE_PRECISE_L_FOOT)
			zone = BODY_ZONE_L_LEG
		if(BODY_ZONE_PRECISE_R_FOOT)
			zone = BODY_ZONE_R_LEG
	return "[zone]_selected"

/atom/movable/screen/zone_sel/cp13/update_overlays()
	. = ..()
	var/mob/owner = hud?.mymob
	if(!hovered_aim_zone || !owner)
		return
	if(get_overlay_state(hovered_aim_zone) != get_overlay_state(owner.zone_selected))
		. += mutable_appearance(overlay_icon, "[hovered_aim_zone]_hover", offset_spokesman = src, plane = selected_overlay_plane)

/atom/movable/screen/healthdoll/cp13
	name = "Состояние тела"
	icon = CP13_HUD_DOLL
	icon_state = "blank"
	screen_loc = CP13_HUD_DOLL_LOCATION
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = 2.1

/atom/movable/screen/healthdoll/cp13/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	if(hud_owner?.mymob)
		RegisterSignals(hud_owner.mymob, list(SIGNAL_ADDTRAIT(TRAIT_ANALGESIA), SIGNAL_REMOVETRAIT(TRAIT_ANALGESIA)), PROC_REF(on_analgesia_changed))
		update_body_zones()

/atom/movable/screen/healthdoll/cp13/Destroy()
	if(hud?.mymob)
		UnregisterSignal(hud.mymob, list(SIGNAL_ADDTRAIT(TRAIT_ANALGESIA), SIGNAL_REMOVETRAIT(TRAIT_ANALGESIA)))
	return ..()

/atom/movable/screen/healthdoll/cp13/proc/on_analgesia_changed()
	SIGNAL_HANDLER
	update_appearance(UPDATE_OVERLAYS)

/atom/movable/screen/healthdoll/cp13/update_body_zones()
	update_appearance(UPDATE_OVERLAYS)

/atom/movable/screen/healthdoll/cp13/update_overlays()
	. = ..()
	var/mob/living/carbon/human/owner = hud?.mymob
	if(!istype(owner))
		return
	var/static/list/zones = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	var/list/parts = owner.get_bodyparts_by_zones()
	var/numb = HAS_TRAIT(owner, TRAIT_ANALGESIA)
	var/fake_healthy = owner.has_status_effect(/datum/status_effect/grouped/screwy_hud/fake_healthy)
	for(var/zone in zones)
		var/obj/item/bodypart/part = parts[zone]
		if(!part || IS_STUMP(part))
			. += mutable_appearance(CP13_HUD_DOLL, "[zone]_missing")
			continue

		var/fill = "numb"
		if(!numb)
			var/damage_percent = part.get_damage() * 100 / max(1, part.max_damage)
			var/list/overridable_key = list(0)
			if(SEND_SIGNAL(part, COMSIG_BODYPART_UPDATING_HEALTH_HUD, owner, overridable_key) & OVERRIDE_BODYPART_HEALTH_HUD)
				damage_percent = overridable_key[1] * 20
			else if(fake_healthy)
				damage_percent = 0
			fill = damage_percent > 50 ? "severe" : (damage_percent > 0 ? "hurt" : "healthy")
		. += mutable_appearance(CP13_HUD_DOLL, "[zone]_[fill]")

		var/has_cut = FALSE
		var/has_trauma = FALSE
		for(var/datum/wound/wound as anything in part.wounds)
			if(istype(wound, /datum/wound/slash))
				has_cut = TRUE
			else
				has_trauma = TRUE
		if(has_trauma)
			. += mutable_appearance(CP13_HUD_DOLL, "[zone]_trauma")
		if(part.bodypart_disabled || HAS_TRAIT_FROM(part, TRAIT_PARALYSIS, EMP_TRAIT))
			. += mutable_appearance(CP13_HUD_DOLL, "[zone]_disabled")
		if(has_cut)
			. += mutable_appearance(CP13_HUD_DOLL, "[zone]_cut")

/datum/hud/human/build_hand_slots(update_hud = FALSE)
	. = ..()
	cp13_position_controls()

/datum/hud/human/proc/cp13_position_controls()
	var/list/positions = list(
		HUD_MOB_REST = "WEST+1:6,SOUTH:21",
		HUD_MOB_MOVE_INTENT = "WEST+1:6,SOUTH:5",
		HUD_MOB_CP13_JUMP = "WEST+2:6,SOUTH:21",
		HUD_MOB_CP13_STEALTH = "WEST+2:6,SOUTH:5",
		HUD_MOB_FLOOR_CHANGER = "WEST+3:8,SOUTH:5",
		HUD_MOB_THROW = "CENTER-1:16,SOUTH+1:5",
		HUD_MOB_SWAPHAND_2 = "CENTER-1:0,SOUTH+1:5",
		HUD_MOB_INTENTS = "CENTER:0,SOUTH+1:5",
		HUD_MOB_DROP = "CENTER+1:0,SOUTH+1:5",
		HUD_MOB_RESIST = "CENTER+1:16,SOUTH+1:5",
		HUD_MOB_MEMORIES = "EAST:10,SOUTH+1:21",
		HUD_MOB_SLEEP = "CENTER:0,SOUTH+1:23",
		HUD_MOB_LANGUAGE_MENU = "EAST:10,SOUTH+2:21",
		HUD_MOB_CRAFTING_MENU = "EAST:10,SOUTH+2:5",
		HUD_MOB_NAVIGATE_MENU = "EAST:10,SOUTH:21",
		HUD_MOB_AREA_CREATOR = "EAST:10,SOUTH:5",
		HUD_MOB_HEALTH = null,
		HUD_MOB_MOOD = CP13_HUD_MOOD_LOCATION,
		HUD_MOB_SPACESUIT = "EAST-2:0,SOUTH+4:5",
		HUD_MOB_HUNGER = "EAST-2:0,SOUTH+3:5",
	)
	for(var/key in positions)
		var/atom/movable/screen/button = screen_objects[key]
		if(button)
			button.screen_loc = positions[key]
	var/atom/movable/screen/combattoggle/combat = screen_objects[HUD_MOB_INTENTS]
	if(combat)
		combat.default_screen_location = combat.screen_loc
		combat.update_appearance()
	var/atom/movable/screen/palette = screen_objects[HUD_MOB_TOGGLE_PALETTE]
	if(palette)
		palette.screen_loc = null
	var/atom/movable/screen/swap = screen_objects[HUD_MOB_SWAPHAND_2]
	if(swap)
		swap.cp13_frame_shape = "cut_top_left"
		swap.cp13_set_art(CP13_HUD_GLYPHS, "swap")
		swap.maptext = ""
	for(var/key in screen_objects.Copy())
		var/atom/movable/screen/control = screen_objects[key]
		if(control.cp13_frame_file)
			control.cp13_refresh_frame()

/datum/hud/human/create_inventory_slots()
	. = ..()
	var/list/positions = list(
		"[ITEM_SLOT_EYES]" = list("WEST:6,SOUTH+5:5", "glasses"),
		"[ITEM_SLOT_HEAD]" = list("WEST+1:6,SOUTH+5:5", "head"),
		"[ITEM_SLOT_EARS]" = list("WEST+2:6,SOUTH+5:5", "ears"),
		"[ITEM_SLOT_MASK]" = list("WEST:6,SOUTH+4:5", "mask"),
		"[ITEM_SLOT_OCLOTHING]" = list("WEST+1:6,SOUTH+4:5", "suit"),
		"[ITEM_SLOT_NECK]" = list("WEST+2:6,SOUTH+4:5", "neck"),
		"[ITEM_SLOT_SHOULDER_RIGHT]" = list("WEST:6,SOUTH+3:5", "shoulder_right"),
		"[ITEM_SLOT_ICLOTHING]" = list("WEST+1:6,SOUTH+3:5", "uniform"),
		"[ITEM_SLOT_SHOULDER_LEFT]" = list("WEST+2:6,SOUTH+3:5", "shoulder_left"),
		"[ITEM_SLOT_GLOVES]" = list("WEST:6,SOUTH+2:5", "gloves"),
		"[ITEM_SLOT_BELT]" = list("WEST+1:6,SOUTH+2:5", "belt"),
		"[ITEM_SLOT_PANTS]" = list("WEST:6,SOUTH+1:5", "pants"),
		"[ITEM_SLOT_FEET]" = list("WEST+1:6,SOUTH+1:5", "shoes"),
		"[ITEM_SLOT_UNDERSHIRT]" = list("WEST+3:6,SOUTH+3:5", "undershirt"),
		"[ITEM_SLOT_UNDERWEAR]" = list("WEST+3:6,SOUTH+2:5", "underwear"),
		"[ITEM_SLOT_TIGHTS]" = list("WEST+3:6,SOUTH+1:5", "tights"),
		"[ITEM_SLOT_LPOCKET]" = list("CENTER-2:16,SOUTH:5", "pocket"),
		"[ITEM_SLOT_RPOCKET]" = list("CENTER+1:16,SOUTH:5", "pocket"),
		"[ITEM_SLOT_BACK]" = list("WEST:6,SOUTH+6:5", "back"),
		"[ITEM_SLOT_ID]" = list("WEST+1:6,SOUTH+6:5", "id"),
		"[ITEM_SLOT_SUITSTORE]" = list("WEST+2:6,SOUTH+6:5", "suit_storage"),
	)
	var/list/slot_frames = list(
		"[ITEM_SLOT_BACK]" = "cut_top_left",
		"[ITEM_SLOT_SUITSTORE]" = "cut_top_right",
		"[ITEM_SLOT_LPOCKET]" = "cut_bottom_left",
		"[ITEM_SLOT_RPOCKET]" = "cut_bottom_right",
	)
	for(var/slot_key in positions)
		var/atom/movable/screen/inventory/slot = screen_objects[HUD_KEY_ITEM_SLOT(text2num(slot_key))]
		if(!slot)
			continue
		if(slot.slot_id in list(ITEM_SLOT_BACK, ITEM_SLOT_ID, ITEM_SLOT_SUITSTORE))
			screen_groups[slot.hud_group_key] -= slot
			screen_groups[HUD_GROUP_TOGGLEABLE_INVENTORY] |= slot
			slot.hud_group_key = HUD_GROUP_TOGGLEABLE_INVENTORY
		var/list/slot_settings = positions[slot_key]
		slot.icon = CP13_HUD_INVENTORY
		slot.icon_empty = slot_settings[2]
		slot.icon_full = "occupied"
		slot.cp13_frame_shape = slot_frames[slot_key] || "square"
		slot.screen_loc = slot_settings[1]
		slot.update_appearance()

/datum/hud/human/show_hud(version = 0, mob/viewmob)
	. = ..()
	if(.)
		cp13_position_controls()
		cp13_refresh_underwear(viewmob || mymob)
		if(hud_version == HUD_STYLE_REDUCED)
			var/mob/viewer = viewmob || mymob
			for(var/index in 1 to length(mymob.held_items))
				var/atom/movable/screen/hand = screen_objects[HUD_KEY_HAND_SLOT(index)]
				if(hand?.cp13_frame)
					viewer.client.screen |= hand.cp13_frame

/datum/hud/human/proc/cp13_refresh_underwear(mob/viewer)
	if(!viewer?.client)
		return
	for(var/slot_id in list(ITEM_SLOT_UNDERSHIRT, ITEM_SLOT_UNDERWEAR, ITEM_SLOT_TIGHTS))
		var/atom/movable/screen/slot = screen_objects[HUD_KEY_ITEM_SLOT(slot_id)]
		if(hud_version == HUD_STYLE_STANDARD && inventory_shown && cp13_underwear_shown)
			viewer.client.screen |= slot
			if(slot?.cp13_frame)
				viewer.client.screen |= slot.cp13_frame
		else
			viewer.client.screen -= slot
			if(slot?.cp13_frame)
				viewer.client.screen -= slot.cp13_frame

/datum/hud/human/build_action_groups()
	listed_actions = new /datum/action_group/listed/cp13(src)
	palette_actions = new /datum/action_group/palette/cp13(src)
	floating_actions = list()
	for(var/datum/action/action as anything in mymob.actions)
		var/atom/movable/screen/movable/action_button/button = action.viewers[src]
		if(!button)
			action.ShowTo(mymob)
		else
			position_action(button, button.location)
	listed_actions.refresh_actions()

/datum/hud/human/proc/cp13_action_location(index, view)
	if(index < 1 || index > CP13_HUD_ACTION_LIMIT)
		return null
	var/column = round(((index - 1) % CP13_HUD_ACTIONS_PER_ROW) / 2)
	var/row = round((index - 1) / CP13_HUD_ACTIONS_PER_ROW)
	if(index % 2 && column == 2)
		var/list/view_tiles = getviewsize(view || mymob.canon_client?.view || world.view)
		if(view_tiles[1] < 17)
			// The outer left cards would cover the floor arrows at this width.
			return "CENTER:[82 + row * (CP13_HUD_CARD_WIDTH + CP13_HUD_CARD_GAP)],SOUTH:41"
	var/distance = 64 + CP13_HUD_CARD_GAP + column * (CP13_HUD_CARD_WIDTH + CP13_HUD_CARD_GAP)
	var/offset_x = index % 2 ? 16 - distance - CP13_HUD_CARD_WIDTH : 16 + distance
	return "CENTER:[offset_x],SOUTH:[5 + row * (16 + CP13_HUD_CARD_GAP)]"

/datum/hud/human/position_action(atom/movable/screen/movable/action_button/button, position)
	. = ..()
	button?.cp13_fit()

/datum/hud/human/get_action_buttons_icons()
	. = ..()
	.["bg_icon"] = CP13_HUD_FRAME32
	.["bg_state"] = "idle"
	.["bg_state_active"] = "active"

/datum/hud/human/get_ui_alert_placement(index)
	. = ..()
	if(.)
		return "EAST-[index]:28,NORTH-2:5"

/// Presentation-only classification. Neutral/unknown alerts retain native placement.
/datum/hud/human/proc/cp13_status_kind(atom/movable/screen/alert/alert)
	var/static/list/buff_types = typecacheof(list(
		/atom/movable/screen/alert/status_effect/his_grace,
		/atom/movable/screen/alert/status_effect/wish_granters_gift,
		/atom/movable/screen/alert/status_effect/blooddrunk,
		/atom/movable/screen/alert/status_effect/fleshmend,
		/atom/movable/screen/alert/status_effect/exercised,
		/atom/movable/screen/alert/status_effect/regenerative_core,
		/atom/movable/screen/alert/status_effect/lightningorb,
		/atom/movable/screen/alert/status_effect/nest_sustenance,
		/atom/movable/screen/alert/status_effect/radiation_immunity,
		/atom/movable/screen/alert/status_effect/shadow_regeneration,
		/atom/movable/screen/alert/status_effect/temporary_xray,
		/atom/movable/screen/alert/status_effect/food,
		/atom/movable/screen/alert/status_effect/shockimmune,
		/atom/movable/screen/alert/status_effect/ashstorm_immune,
		/atom/movable/screen/alert/status_effect/determined,
	))
	var/static/list/debuff_types = typecacheof(list(
		/atom/movable/screen/alert/status_effect/cursed,
		/atom/movable/screen/alert/status_effect/decloning,
		/atom/movable/screen/alert/status_effect/asleep,
		/atom/movable/screen/alert/status_effect/stasis,
		/atom/movable/screen/alert/status_effect/his_wrath,
		/atom/movable/screen/alert/status_effect/trance,
		/atom/movable/screen/alert/status_effect/convulsing,
		/atom/movable/screen/alert/status_effect/dna_melt,
		/atom/movable/screen/alert/status_effect/go_away,
		/atom/movable/screen/alert/status_effect/ants,
		/atom/movable/screen/alert/status_effect/freezing_blast,
		/atom/movable/screen/alert/status_effect/discoordinated,
		/atom/movable/screen/alert/status_effect/midas_blight,
		/atom/movable/screen/alert/status_effect/designated_target,
		/atom/movable/screen/alert/status_effect/drunk,
		/atom/movable/screen/alert/status_effect/high,
		/atom/movable/screen/alert/status_effect/hooked,
		/atom/movable/screen/alert/status_effect/gravity_sickness,
		/atom/movable/screen/alert/status_effect/blind,
		/atom/movable/screen/alert/status_effect/tower_of_babel,
		/atom/movable/screen/alert/status_effect/slime_leech,
		/atom/movable/screen/alert/status_effect/terrified,
		/atom/movable/screen/alert/status_effect/slimed,
		/atom/movable/screen/alert/status_effect/strandling,
		/atom/movable/screen/alert/status_effect/woozy,
		/atom/movable/screen/alert/status_effect/high_blood_pressure,
		/atom/movable/screen/alert/status_effect/seizure,
		/atom/movable/screen/alert/status_effect/stoned,
		/atom/movable/screen/alert/status_effect/limp,
		/atom/movable/screen/alert/status_effect/mute,
	))
	if(is_type_in_typecache(alert, buff_types))
		return "buff"
	if(is_type_in_typecache(alert, debuff_types))
		return "debuff"
	return null

/datum/hud/human/proc/cp13_status_location(kind, index)
	if(index < 1 || index > CP13_HUD_STATUS_LIMIT)
		return null
	var/offset = (index - 1) * (CP13_HUD_CARD_WIDTH + CP13_HUD_CARD_GAP)
	return kind == "buff" ? "WEST:[6 + offset],NORTH:0" : "EAST:[32 - 6 - CP13_HUD_CARD_WIDTH - offset],NORTH:0"

/// Synchronize on native alert events/show_hud, never on a processing loop.
/datum/hud/human/proc/cp13_sync_status_cards()
	if(QDELING(src) || !mymob)
		return
	var/list/counts = list("buff" = 0, "debuff" = 0)
	var/list/seen = list()
	for(var/category in mymob.alerts)
		var/atom/movable/screen/alert/alert = mymob.alerts[category]
		if(QDELETED(alert))
			continue
		var/kind = cp13_status_kind(alert)
		if(!kind || counts[kind] >= CP13_HUD_STATUS_LIMIT)
			continue
		counts[kind] += 1
		var/key = REF(alert)
		seen += key
		var/atom/movable/screen/cp13_status_card/card = cp13_status_cards[key]
		if(!card)
			card = add_screen_object(/atom/movable/screen/cp13_status_card, "cp13_status:[key]", HUD_GROUP_INFO)
			cp13_status_cards[key] = card
			card.bind_alert(alert)
		card.icon_state = kind
		card.screen_loc = cp13_status_location(kind, counts[kind])
		card.update_appearance()
	for(var/key in cp13_status_cards.Copy())
		if(!(key in seen))
			qdel(cp13_status_cards[key])

/datum/hud/human/reorganize_alerts(mob/viewmob)
	cp13_sync_status_cards()
	. = ..()
	var/mob/viewer = viewmob || mymob
	if(!viewer?.client)
		return
	var/regular_index = 0
	for(var/category in mymob.alerts)
		var/atom/movable/screen/alert/alert = mymob.alerts[category]
		var/atom/movable/screen/cp13_status_card/card = cp13_status_cards[REF(alert)]
		if(card)
			viewer.client.screen -= alert
			if(hud_version == HUD_STYLE_STANDARD)
				viewer.client.screen |= card
			else
				viewer.client.screen -= card
		else
			// Neutral alerts and overflow keep native behavior without gaps.
			alert.screen_loc = get_ui_alert_placement(++regular_index)

/atom/movable/screen/cp13_status_card
	icon = CP13_HUD_STATUS_CARDS
	icon_state = "buff"
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	var/datum/weakref/alert_ref
	var/source_key

/atom/movable/screen/cp13_status_card/proc/bind_alert(atom/movable/screen/alert/alert)
	alert_ref = WEAKREF(alert)
	source_key = REF(alert)
	RegisterSignal(alert, COMSIG_QDELETING, PROC_REF(on_alert_deleted))
	RegisterSignal(alert, COMSIG_ATOM_UPDATED_ICON, PROC_REF(on_alert_updated))

/atom/movable/screen/cp13_status_card/Destroy()
	var/atom/movable/screen/alert/alert = alert_ref?.resolve()
	if(alert)
		UnregisterSignal(alert, list(COMSIG_QDELETING, COMSIG_ATOM_UPDATED_ICON))
	var/datum/hud/human/owner_hud = hud
	owner_hud?.cp13_status_cards -= source_key
	var/mob/owner = owner_hud?.mymob
	owner?.client?.screen -= src
	for(var/mob/viewer as anything in owner?.observers)
		viewer.client?.screen -= src
	alert_ref = null
	source_key = null
	return ..()

/atom/movable/screen/cp13_status_card/proc/on_alert_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/atom/movable/screen/cp13_status_card/proc/on_alert_updated(datum/source)
	SIGNAL_HANDLER
	update_appearance()

/atom/movable/screen/cp13_status_card/update_overlays()
	. = ..()
	var/atom/movable/screen/alert/alert = alert_ref?.resolve()
	if(!alert)
		return
	var/mutable_appearance/glyph
	if(alert.overlay_state)
		glyph = mutable_appearance(alert.overlay_icon, alert.overlay_state)
	else
		glyph = new(alert)
		glyph.underlays = null
	glyph.maptext = ""
	glyph.appearance_flags = APPEARANCE_UI|KEEP_TOGETHER
	glyph.layer = FLOAT_LAYER
	glyph.plane = FLOAT_PLANE
	var/list/dimensions = get_icon_dimensions(glyph.icon)
	var/width = dimensions["width"] || 32
	var/height = dimensions["height"] || 32
	var/scale = min(18 / width, 20 / height)
	glyph.pixel_x = 0
	glyph.pixel_y = 0
	glyph.transform = matrix(scale, 0, (CP13_HUD_CARD_WIDTH - width) / 2, 0, scale, (32 - height) / 2)
	. += glyph

/atom/movable/screen/cp13_status_card/MouseEntered(location, control, params)
	. = ..()
	var/atom/movable/screen/alert/status_effect/alert = alert_ref?.resolve()
	if(!alert)
		return
	var/details = alert.desc
	if(alert.attached_effect?.duration > 0)
		details += "<br>Осталось: [round(alert.attached_effect.duration / 10, 1)] с."
	openToolTip(usr, src, params, title = alert.name, content = details, theme = alert.alerttooltipstyle)

/atom/movable/screen/cp13_status_card/MouseExited()
	closeToolTip(usr)

/atom/movable/screen/cp13_status_card/Click(location, control, params)
	. = ..()
	if(usr == get_mob())
		var/atom/movable/screen/alert/alert = alert_ref?.resolve()
		alert?.Click(location, control, params)

/atom/movable/screen/inventory/cp13/update_icon_state()
	. = ..()
	if(icon_full == "occupied")
		cp13_set_art(CP13_HUD_INVENTORY, icon_state, CP13_HUD_FRAME32)

/atom/movable/screen/inventory/hand/cp13/update_icon_state()
	. = ..()
	if(held_index)
		var/mob/owner = get_mob()
		var/side = owner.held_index_to_dir(held_index)
		cp13_frame_shape = "classic"
		cp13_set_art(CP13_HUD_HANDS, "hand_[side]", CP13_HUD_FRAME32, owner.active_hand_index == held_index ? "active" : "idle")

/atom/movable/screen/inventory/hand/cp13/update_overlays()
	. = ..()
	if(held_index && cp13_frame_file)
		// The frame already shows the active hand. Retain the cuff and blocked overlays.
		. -= (IS_LEFT_INDEX(held_index) ? "lhandactive" : "rhandactive")
		var/mob/owner = get_mob()
		cp13_frame_state = owner.active_hand_index == held_index ? "active" : "idle"
		cp13_refresh_frame()

/// Keep the hover frame on the transient control instead of creating a persistent HUD button.
/atom/movable/screen/close/proc/cp13_storage_style()
	name = "Закрыть хранилище"
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	cp13_set_art(CP13_HUD_FRAME32, "idle")
	var/static/icon/cross
	if(!cross)
		cross = icon('icons/effects/alphacolors.dmi', "white")
		cross.DrawBox(null, 1, 1, 32, 32)
		for(var/i in 10 to 20)
			cross.DrawBox("#ff334d", i, i, i + 2, i + 2)
			cross.DrawBox("#ff334d", i, 30 - i, i + 2, 32 - i)
	add_overlay(mutable_appearance(cross, "", appearance_flags = APPEARANCE_UI))

/atom/movable/screen/combattoggle/cp13
	name = "FIGHT • ЛКМ — боевой режим, СКМ — сдаться (Yield)"
	icon = CP13_HUD_MOVEMENT
	icon_state = "fight"

/atom/movable/screen/combattoggle/cp13/Click(location, control, params)
	var/list/modifiers = params2list(params)
	if(!LAZYACCESS(modifiers, MIDDLE_CLICK))
		return ..()
	var/mob/living/owner = get_mob()
	if(istype(owner) && usr == owner)
		owner.emote("surrender", intentional = TRUE)

/atom/movable/screen/combattoggle/cp13/update_icon_state()
	. = ..()
	var/mob/living/owner = get_mob()
	cp13_set_art(CP13_HUD_MOVEMENT, owner?.combat_mode ? "fight_active" : "fight", CP13_HUD_FRAME_WIDE, owner?.combat_mode ? "combat" : "idle")
	maptext = ""

/atom/movable/screen/memories/cp13
	desc = "Right-click to show or hide abilities."

/atom/movable/screen/memories/cp13/Click(location, control, params)
	if(usr != get_mob())
		return
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		var/datum/hud/human/owner_hud = hud
		var/atom/movable/screen/button_palette/palette = owner_hud.screen_objects[HUD_MOB_TOGGLE_PALETTE]
		palette.set_expanded(!palette.expanded)
		return
	return ..()

/atom/movable/screen/human/toggle/cp13
	name = "Equipment"
	cp13_frame_shape = "cut_bottom_left"
	screen_loc = "WEST:6,SOUTH:5"
	maptext_width = 32
	maptext_height = 32

/atom/movable/screen/human/toggle/cp13/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	update_appearance()

/atom/movable/screen/human/toggle/cp13/update_icon_state()
	. = ..()
	cp13_set_art(CP13_HUD_LARGE_GLYPHS, "equipment", CP13_HUD_FRAME32, hud?.inventory_shown ? "active" : "idle")

/atom/movable/screen/human/toggle/cp13/Click(location, control, params)
	. = ..()
	var/datum/hud/human/owner_hud = hud
	owner_hud?.cp13_refresh_underwear(usr)

/atom/movable/screen/cp13_underwear
	name = "Underwear"
	icon = CP13_HUD_FRAME32
	icon_state = "idle"
	cp13_frame_shape = "square"
	screen_loc = "WEST+2:6,SOUTH+1:5"
	maptext_width = 32
	maptext_height = 32
	mouse_over_pointer = MOUSE_HAND_POINTER

/atom/movable/screen/cp13_underwear/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	cp13_set_art(CP13_HUD_LARGE_GLYPHS, "underwear", CP13_HUD_FRAME32)

/atom/movable/screen/cp13_underwear/Click(location, control, params)
	var/datum/hud/human/owner_hud = hud
	if(!istype(owner_hud) || usr != owner_hud.mymob)
		return
	owner_hud.cp13_underwear_shown = !owner_hud.cp13_underwear_shown
	cp13_set_art(CP13_HUD_LARGE_GLYPHS, "underwear", CP13_HUD_FRAME32, owner_hud.cp13_underwear_shown ? "active" : "idle")
	owner_hud.cp13_refresh_underwear(usr)

/atom/movable/screen/cp13_accessories
	name = "Hand accessories"
	icon = CP13_HUD_FRAME32
	icon_state = "idle"
	cp13_frame_shape = "square"
	screen_loc = "WEST+2:6,SOUTH+2:5"
	maptext_width = 32
	maptext_height = 32
	mouse_over_pointer = MOUSE_HAND_POINTER

/atom/movable/screen/cp13_accessories/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	cp13_set_art(CP13_HUD_LARGE_GLYPHS, "accessories", CP13_HUD_FRAME32)

/atom/movable/screen/cp13_accessories/Click(location, control, params)
	var/mob/living/carbon/human/owner = get_mob()
	if(usr != owner || !istype(owner) || owner.incapacitated)
		return
	if(owner.gloves)
		owner.gloves.try_show_cyberpunk_technical_report(owner)

/atom/movable/screen/drop/cp13
	cp13_frame_shape = "square"
	icon = CP13_HUD_GLYPHS
	icon_state = "drop"

/atom/movable/screen/drop/cp13/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	cp13_set_art(CP13_HUD_GLYPHS, "drop")

/atom/movable/screen/drop/cp13/Click(location, control, params)
	if(usr != get_mob() || usr.stat != CONSCIOUS)
		return
	var/list/modifiers = params2list(params)
	if(usr.pulling && (!usr.get_active_held_item() || LAZYACCESS(modifiers, RIGHT_CLICK)))
		usr.stop_pulling()
		return
	return ..()

/atom/movable/screen/mov_intent/update_icon_state()
	. = ..()
	var/mob/living/carbon/human/owner = get_mob()
	if(!istype(owner))
		return
	var/body = owner.get_organ_slot(ORGAN_SLOT_EXTERNAL_TAIL) ? "anthro" : "human"
	cp13_set_art(CP13_HUD_MOVEMENT, "[owner.move_intent == MOVE_INTENT_RUN ? "run" : "walk"]_[body]", CP13_HUD_FRAME_WIDE)

/atom/movable/screen/rest/update_icon_state()
	. = ..()
	var/mob/living/carbon/human/owner = get_mob()
	if(!istype(owner))
		return
	var/body = owner.get_organ_slot(ORGAN_SLOT_EXTERNAL_TAIL) ? "anthro" : "human"
	cp13_set_art(CP13_HUD_MOVEMENT, "rest_[body]", CP13_HUD_FRAME_WIDE, owner.resting ? "active" : "idle")

/atom/movable/screen/sleep/cp13/Click(location, control, params)
	var/mob/living/sleeper = get_mob()
	if(sleeper && usr == sleeper && LAZYACCESS(params2list(params), LEFT_CLICK))
		sleeper.mob_sleep()

// The first click already opens the confirmation. Never bypass preparation on a double click.
/atom/movable/screen/sleep/cp13/DblClick(location, control, params)
	return

/atom/movable/screen/cp13_jump
	name = "Режим прыжка (СКМ)"
	mouse_over_pointer = MOUSE_HAND_POINTER
	/// The next unmodified middle click on the map consumes this mode.
	var/armed = FALSE

/atom/movable/screen/cp13_jump/Click(location, control, params)
	if(usr != get_mob() || !LAZYACCESS(params2list(params), LEFT_CLICK))
		return
	set_armed(!armed)

/atom/movable/screen/cp13_jump/proc/set_armed(new_armed)
	armed = new_armed
	if(armed)
		var/mob/living/carbon/human/owner = get_mob()
		if(istype(owner))
			owner.set_cp13_sleight_mode(NONE)
			owner.disarm_cp13_demons()
	update_appearance(UPDATE_ICON_STATE)

/atom/movable/screen/cp13_jump/update_icon_state()
	. = ..()
	cp13_set_art(CP13_HUD_MOVEMENT, "jump", CP13_HUD_FRAME_WIDE, armed ? "active" : "idle")

/atom/movable/screen/cp13_jump/proc/try_aimed_jump(atom/target, list/modifiers)
	if(!armed)
		return FALSE
	set_armed(FALSE)

	var/mob/living/carbon/human/jumper = get_mob()
	var/turf/clicked_turf = get_turf(target)
	if(!isturf(jumper?.loc) || !clicked_turf || clicked_turf.z != jumper.z)
		return TRUE

	var/delta_x = (clicked_turf.x - jumper.x) * ICON_SIZE_X
	var/delta_y = (clicked_turf.y - jumper.y) * ICON_SIZE_Y
	if(isturf(target))
		// A turf's icon coordinates also let the player aim inside their own tile.
		delta_x += (text2num(LAZYACCESS(modifiers, ICON_X)) || ICON_SIZE_X / 2) - ICON_SIZE_X / 2
		delta_y += (text2num(LAZYACCESS(modifiers, ICON_Y)) || ICON_SIZE_Y / 2) - ICON_SIZE_Y / 2
	var/jump_dir = (delta_x || delta_y) ? angle2dir(delta_to_angle(delta_x, delta_y)) : jumper.dir
	jumper.try_jump_forward(jump_dir = jump_dir)
	return TRUE

/atom/movable/screen/cp13_stealth
	name = "CLOAK • ЛКМ — скрытность, СКМ — обыск, ПКМ — кража"
	mouse_over_pointer = MOUSE_HAND_POINTER

/atom/movable/screen/cp13_stealth/Click(location, control, params)
	var/mob/living/carbon/human/owner = get_mob()
	if(!istype(owner) || usr != owner)
		return
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		owner.set_cp13_sleight_mode(owner.cp13_sleight_mode == CP13_SLEIGHT_SEARCH ? NONE : CP13_SLEIGHT_SEARCH)
	else if(LAZYACCESS(modifiers, RIGHT_CLICK))
		owner.set_cp13_sleight_mode(owner.cp13_sleight_mode == CP13_SLEIGHT_STEAL ? NONE : CP13_SLEIGHT_STEAL)
	else if(LAZYACCESS(modifiers, LEFT_CLICK))
		owner.toggle_stealth_mode()

/atom/movable/screen/cp13_stealth/update_icon_state()
	. = ..()
	var/mob/living/carbon/human/owner = get_mob()
	var/mode = istype(owner) ? owner.cp13_sleight_mode : NONE
	var/label = mode == CP13_SLEIGHT_SEARCH ? "Обыск" : "Кража"
	name = mode ? "[label] • СКМ по человеку, зона на кукле" : initial(name)
	cp13_set_art(cloak_glyph(mode), "", CP13_HUD_FRAME_WIDE, owner?.stealth_mode ? "active" : "idle")

/// Cache the three small glyphs. The frame always shows the independent camouflage state.
/atom/movable/screen/cp13_stealth/proc/cloak_glyph(mode)
	var/static/list/glyphs = list()
	var/key = "[mode]"
	if(glyphs[key])
		return glyphs[key]
	var/ink = "#859aad"
	var/list/rows = list(
		".###.#.... .##. .##. #..#",
		"#....#.... #..# #..# #.#.",
		"#....#.... #..# #### ##..",
		"#....#.... #..# #..# #.#.",
		".###.####. .##. #..# #..#",
	)
	if(mode == CP13_SLEIGHT_SEARCH)
		ink = "#16e6ff"
		rows = list("....#####....", "..##.....##..", ".#...###...#.", "#....###....#", ".#...###...#.", "..##.....##..", "....#####....")
	else if(mode == CP13_SLEIGHT_STEAL)
		ink = "#ff354e"
		rows = list(".....#...", "...#.#.#.", "...#.#.##", "...#.#.##", "#..######", ".########", "..#######", "...#####.", "...#####.")
	var/icon/glyph = icon('icons/effects/alphacolors.dmi', "white")
	glyph.Crop(1, 1, 32, 16)
	glyph.DrawBox(null, 1, 1, 32, 16)
	var/left = 1 + round((32 - length(rows[1])) / 2)
	var/top = 16 - round((16 - length(rows)) / 2)
	for(var/y in 1 to length(rows))
		var/pixels = rows[y]
		for(var/x in 1 to length(pixels))
			if(copytext(pixels, x, x + 1) == "#")
				glyph.DrawBox(ink, left + x - 1, top - y + 1)
	glyphs[key] = glyph
	return glyph

/atom/movable/screen/cp13_emotes
	cp13_frame_shape = "square"
	name = "Emotes"
	icon = CP13_HUD_GLYPHS
	icon_state = "emote"
	screen_loc = "EAST:10,SOUTH+1:5"
	mouse_over_pointer = MOUSE_HAND_POINTER

/atom/movable/screen/cp13_emotes/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	cp13_set_art(CP13_HUD_GLYPHS, "emote")

/atom/movable/screen/cp13_emotes/Click(location, control, params)
	var/datum/hud/human/owner_hud = hud
	if(!istype(owner_hud) || usr != owner_hud.mymob)
		return
	owner_hud.cp13_emote_panel ||= new
	owner_hud.cp13_emote_panel.ui_interact(usr)

/atom/movable/screen/movable/action_button
	var/cp13_signal_registered = FALSE
	var/cp13_hovered = FALSE
	var/cp13_scale = 0.5
	var/cp13_content_width = 32
	var/cp13_content_height = 32

/atom/movable/screen/movable/action_button/Destroy()
	if(cp13_signal_registered && linked_action)
		UnregisterSignal(linked_action, COMSIG_ACTION_OVERLAY_APPLY)
	return ..()

/atom/movable/screen/movable/action_button/proc/cp13_fit()
	if(!linked_action)
		return
	if(!cp13_signal_registered)
		RegisterSignal(linked_action, COMSIG_ACTION_OVERLAY_APPLY, PROC_REF(cp13_action_updated))
		cp13_signal_registered = TRUE
	var/list/dimensions = icon ? get_icon_dimensions(icon) : list("width" = 32, "height" = 32)
	var/base_width = dimensions["width"] || 32
	var/base_height = dimensions["height"] || 32
	cp13_content_width = base_width
	cp13_content_height = base_height
	// Item actions put the target appearance in an overlay, not in button.icon.
	if(isnull(linked_action.button_icon_state) && isatom(linked_action.target))
		var/atom/target_atom = linked_action.target
		if(target_atom.icon)
			var/list/target_size = get_icon_dimensions(target_atom.icon)
			cp13_content_width = max(cp13_content_width, target_size["width"])
			cp13_content_height = max(cp13_content_height, target_size["height"])
	cp13_scale = 16 / max(cp13_content_width, cp13_content_height)
	// Item overlays may carry RESET_TRANSFORM: compose them before fitting the button.
	appearance_flags |= KEEP_TOGETHER
	var/offset_x = (CP13_HUD_CARD_WIDTH - base_width - (cp13_content_width - base_width) * cp13_scale) / 2
	var/offset_y = (16 - base_height - (cp13_content_height - base_height) * cp13_scale) / 2
	// Screen objects ignore pixel_x/y. Translate around the source center in the matrix.
	transform = matrix(cp13_scale, 0, offset_x, 0, cp13_scale, offset_y)
	pixel_x = 0
	pixel_y = 0
	cp13_action_frame()

/atom/movable/screen/movable/action_button/proc/cp13_action_updated(datum/source, atom/movable/screen/movable/action_button/button, force)
	SIGNAL_HANDLER
	if(button == src)
		cp13_fit()

/atom/movable/screen/movable/action_button/proc/cp13_action_frame()
	var/state = linked_action?.is_action_active(src) ? "active" : (cp13_hovered ? "hover" : "idle")
	var/image/frame = image(icon = CP13_HUD_ACTION_FRAME, icon_state = state, layer = layer - 0.01)
	frame.plane = plane
	frame.appearance_flags = APPEARANCE_UI|KEEP_APART
	// RESET_TRANSFORM keeps both scale and centering translation off the frame.
	underlays = list(frame)

/atom/movable/screen/movable/action_button/MouseEntered(location, control, params)
	. = ..()
	if(cp13_signal_registered)
		cp13_hovered = TRUE
		cp13_action_frame()

/atom/movable/screen/movable/action_button/MouseExited(location, control, params)
	. = ..()
	if(cp13_signal_registered)
		cp13_hovered = FALSE
		cp13_action_frame()

/datum/action_group/listed/cp13
	column_max = CP13_HUD_ACTIONS_PER_ROW
	max_rows = 2

/datum/action_group/listed/cp13/ButtonNumberToScreenCoords(number, landing = FALSE)
	var/datum/hud/human/owner_hud = owner
	if(number < CP13_HUD_ACTION_LIMIT)
		return owner_hud.cp13_action_location(number + 1)
	var/datum/action_group/palette/cp13/overflow = owner.palette_actions
	return overflow?.cp13_overflow_location(number - CP13_HUD_ACTION_LIMIT)

/datum/action_group/listed/cp13/refresh_actions()
	if(!owner || QDELING(owner))
		return
	. = ..()
	for(var/atom/movable/screen/movable/action_button/button as anything in actions)
		button.cp13_fit()
	if(landing)
		landing.transform = matrix(0.5, 0, -4, 0, 0.5, -8)
		landing.pixel_x = 0
		landing.pixel_y = 0

/datum/action_group/palette/cp13
	column_max = 8
	max_rows = 3

/datum/action_group/palette/cp13/proc/cp13_overflow_location(number)
	var/atom/movable/screen/button_palette/palette = owner.screen_objects[HUD_MOB_TOGGLE_PALETTE]
	if(!palette.expanded)
		return null
	var/row = round(number / column_max) - row_offset
	if(row < 0 || row >= max_rows)
		return null
	return "CENTER:[-104 + (number % column_max) * (CP13_HUD_CARD_WIDTH + CP13_HUD_CARD_GAP)],SOUTH+2:[8 + row * (16 + CP13_HUD_CARD_GAP)]"

/datum/action_group/palette/cp13/ButtonNumberToScreenCoords(number, landing = FALSE)
	return cp13_overflow_location(max(0, length(owner.listed_actions.actions) - CP13_HUD_ACTION_LIMIT) + number)

/datum/action_group/palette/cp13/refresh_actions()
	if(!owner || QDELING(owner))
		return
	var/datum/action_group/listed/listed = owner.listed_actions
	var/listed_overflow = max(0, length(listed.actions) - CP13_HUD_ACTION_LIMIT)
	var/count = listed_overflow + length(actions)
	row_offset = clamp(row_offset, 0, max(0, ROUND_UP(count / column_max) - max_rows))
	var/atom/movable/screen/button_palette/palette = owner.screen_objects[HUD_MOB_TOGGLE_PALETTE]
	palette.screen_loc = null
	for(var/index in CP13_HUD_ACTION_LIMIT + 1 to length(listed.actions))
		var/atom/movable/screen/movable/action_button/button = listed.actions[index]
		button.screen_loc = cp13_overflow_location(index - CP13_HUD_ACTION_LIMIT - 1)
	for(var/index in 1 to length(actions))
		var/atom/movable/screen/movable/action_button/button = actions[index]
		button.screen_loc = ButtonNumberToScreenCoords(index - 1)
		button.cp13_fit()
	if(landing)
		landing.screen_loc = ButtonNumberToScreenCoords(length(actions), TRUE)
		landing.transform = matrix(0.5, 0, -4, 0, 0.5, -8)
		landing.pixel_x = 0
		landing.pixel_y = 0
	var/atom/movable/screen/up = owner.screen_objects[HUD_MOB_PALETTE_UP]
	var/atom/movable/screen/down = owner.screen_objects[HUD_MOB_PALETTE_DOWN]
	up.screen_loc = palette.expanded && count > column_max * max_rows ? "CENTER:-104,SOUTH+4:0" : null
	down.screen_loc = palette.expanded && count > column_max * max_rows ? "CENTER:86,SOUTH+4:0" : null

/datum/action_group/palette/cp13/check_against_view()
	refresh_actions()

/atom/movable/screen/palette_scroll/cp13/refresh_owner()
	. = ..()
	cp13_set_art(CP13_HUD_GLYPHS, scroll_direction < 0 ? "arrow_up" : "arrow_down")

/atom/movable/screen/palette_scroll/cp13/up
	name = "Scroll Up"
	scroll_direction = -1

/atom/movable/screen/palette_scroll/cp13/down
	name = "Scroll Down"
	scroll_direction = 1

/atom/movable/screen/button_palette/cp13/set_expanded(new_expanded)
	var/datum/action_group/our_group = our_hud.palette_actions
	if(!length(our_group.actions) && length(our_hud.listed_actions.actions) <= 8)
		new_expanded = FALSE
	if(expanded == new_expanded)
		return
	expanded = new_expanded
	our_group.refresh_actions()
	update_appearance()
	if(!usr?.client)
		return
	if(expanded)
		RegisterSignal(usr.client, COMSIG_CLIENT_CLICK, PROC_REF(clicked_while_open))
	else
		UnregisterSignal(usr.client, COMSIG_CLIENT_CLICK)
	closeToolTip(usr)

/atom/movable/screen/button_palette/cp13/clicked_while_open(datum/source, atom/target, atom/location, control, params, mob/user)
	if(target == our_hud.screen_objects[HUD_MOB_MEMORIES])
		return
	return ..()

/atom/movable/screen/button_palette/refresh_owner()
	. = ..()
	if(istype(our_hud, /datum/hud/human))
		maptext_width = 16
		maptext_height = 16
		maptext = ""
		screen_loc = null
		update_appearance()

/atom/movable/screen/button_palette/update_icon_state()
	. = ..()
	if(istype(our_hud, /datum/hud/human))
		cp13_set_art(CP13_HUD_FRAME16, expanded ? "active" : "idle", null)

/atom/movable/screen/button_palette/disable_landing()
	. = ..()
	if(istype(our_hud, /datum/hud/human))
		invisibility = INVISIBILITY_ABSTRACT

#ifdef UNIT_TESTS
/datum/unit_test/cp13_combined_doll/Run()
	var/mob/living/carbon/human/consistent/dummy = allocate(__IMPLIED_TYPE__)
	dummy.set_hud_used(new /datum/hud/human(dummy))
	var/atom/movable/screen/zone_sel/cp13/selector = dummy.hud_used.screen_objects[HUD_MOB_ZONE_SELECTOR]
	var/atom/movable/screen/healthdoll/cp13/doll = dummy.hud_used.screen_objects[HUD_MOB_HEALTHDOLL]
	if(!istype(selector) || !istype(doll))
		return Fail("The human HUD must create both parts of the combined doll.", __FILE__, __LINE__)
	if(selector.screen_loc != doll.screen_loc)
		return Fail("Damage and selection must share one screen position.", __FILE__, __LINE__)
	var/list/target_samples = list(
		list(16, 38, BODY_ZONE_HEAD),
		list(14, 35, BODY_ZONE_PRECISE_EYES),
		list(14, 36, BODY_ZONE_PRECISE_EYES),
		list(19, 35, BODY_ZONE_PRECISE_EYES),
		list(19, 36, BODY_ZONE_PRECISE_EYES),
		list(17, 37, BODY_ZONE_HEAD),
		list(13, 35, BODY_ZONE_PRECISE_EARS),
		list(13, 34, BODY_ZONE_PRECISE_EARS),
		list(20, 35, BODY_ZONE_PRECISE_EARS),
		list(20, 34, BODY_ZONE_PRECISE_EARS),
		list(16, 34, BODY_ZONE_PRECISE_NOSE),
		list(17, 34, BODY_ZONE_PRECISE_NOSE),
		list(16, 33, BODY_ZONE_PRECISE_NOSE),
		list(17, 33, BODY_ZONE_PRECISE_NOSE),
		list(16, 31, BODY_ZONE_PRECISE_MOUTH),
		list(13, 30, BODY_ZONE_PRECISE_NECK),
		list(20, 30, BODY_ZONE_PRECISE_NECK),
		list(17, 29, BODY_ZONE_PRECISE_NECK),
		list(16, 27, BODY_ZONE_CHEST),
		list(16, 23, BODY_ZONE_PRECISE_ABDOMEN),
		list(16, 22, BODY_ZONE_PRECISE_ABDOMEN),
		list(1, 18, BODY_ZONE_R_ARM),
		list(32, 18, BODY_ZONE_L_ARM),
		list(10, 12, BODY_ZONE_R_LEG),
		list(23, 12, BODY_ZONE_L_LEG),
		list(11, 17, BODY_ZONE_PRECISE_GROIN),
		list(16, 17, BODY_ZONE_PRECISE_GROIN),
		list(16, 15, BODY_ZONE_PRECISE_GROIN),
	)
	var/mob/old_usr = usr
	for(var/list/sample as anything in target_samples)
		var/expected_zone = sample[3]
		usr = dummy
		selector.Click(null, null, list2params(list(LEFT_CLICK = 1, ICON_X = sample[1], ICON_Y = sample[2])))
		usr = old_usr
		if(dummy.zone_selected != expected_zone)
			return Fail("Click must select [expected_zone] at ([sample[1]], [sample[2]]).", __FILE__, __LINE__)
		if(selector.get_overlay_state(expected_zone) != "[expected_zone]_selected" || !icon_exists(selector.overlay_icon, "[expected_zone]_selected"))
			return Fail("The exact target must have its own selection state: [expected_zone].", __FILE__, __LINE__)
	if(!isnull(selector.get_zone_at(2, 2)))
		return Fail("The transparent margin must not select a body part.", __FILE__, __LINE__)
	if(!isnull(selector.get_zone_at(10, 25)) || !isnull(selector.get_zone_at(23, 25)))
		return Fail("The gaps between the arms and torso must not select a body part.", __FILE__, __LINE__)
	selector.hovered_aim_zone = BODY_ZONE_PRECISE_EYES
	if(selector.get_tip_name() != ru_parse_zone(BODY_ZONE_PRECISE_EYES))
		return Fail("The hover label must name the exact target.", __FILE__, __LINE__)
	var/list/selection_overlays = selector.update_overlays()
	if(length(selection_overlays) < 2)
		return Fail("The face must show both the locked marker and the exact hover preview.", __FILE__, __LINE__)
	var/mutable_appearance/locked = selection_overlays[length(selection_overlays) - 1]
	if(locked.icon_state != "groin_selected" || locked.plane != ABOVE_HUD_PLANE)
		return Fail("The locked marker must use the HUD overlay plane and the selected zone.", __FILE__, __LINE__)
	var/mutable_appearance/hover_preview = selection_overlays[length(selection_overlays)]
	if(hover_preview.icon_state != "eyes_hover" || hover_preview.plane != ABOVE_HUD_PLANE)
		return Fail("The exact aim preview must use its own marker on the HUD overlay plane.", __FILE__, __LINE__)
	selector.hovered_aim_zone = BODY_ZONE_PRECISE_GROIN
	if(length(selector.update_overlays()) != length(selection_overlays) - 1)
		return Fail("Hovering the selected zone must not duplicate its marker.", __FILE__, __LINE__)

/datum/unit_test/cp13_screentip_bounds/Run()
	var/mob/living/carbon/human/consistent/human = allocate(__IMPLIED_TYPE__)
	var/mob/dead/observer/ghost = allocate(__IMPLIED_TYPE__)
	var/datum/hud/human/human_hud = allocate(/datum/hud/human, human)
	var/datum/hud/ghost/ghost_hud = allocate(/datum/hud/ghost, ghost)
	for(var/datum/hud/owner_hud as anything in list(human_hud, ghost_hud))
		var/atom/movable/screen/screentip/tip = owner_hud.screentip_text
		for(var/view in list("15x15", "23x15", "17x17", "15x15"))
			tip.update_view(null, view)
			var/view_width = view_to_pixels(view)[1]
			if(tip.screen_loc != "WEST,NORTH" || tip.maptext_x <= 0 || tip.maptext_width + 2 * tip.maptext_x != view_width)
				return Fail("[owner_hud.type] screentip must remain centered with equal margins after resizing to [view]", __FILE__, __LINE__)

#ifdef CP13_HUD_TEST
/datum/unit_test/cp13_action_bar
	test_flags = UNIT_TEST_FOCUS
#endif

/datum/unit_test/cp13_action_bar/Run()
	var/mob/living/carbon/human/consistent/dummy = allocate(__IMPLIED_TYPE__)
	for(var/datum/action/existing as anything in dummy.actions?.Copy())
		existing.Remove(dummy)
	dummy.set_hud_used(new /datum/hud/human(dummy))
	// create_mob_hud() normally emits this after assigning hud_used.
	SEND_SIGNAL(dummy, COMSIG_MOB_HUD_CREATED)
	var/datum/hud/human/owner_hud = dummy.hud_used
	for(var/slot_id in owner_hud.inventory_slots)
		if(slot_id == ITEM_SLOT_HANDS)
			continue
		var/datum/inventory_slot/slot_data = owner_hud.inventory_slots[slot_id]
		var/atom/movable/screen/inventory/slot = slot_data.get_screen_slot(owner_hud)
		if(slot?.icon != CP13_HUD_INVENTORY || !icon_exists(slot.icon, slot.icon_empty))
			return Fail("Inventory slot [slot_id] has no purpose silhouette", __FILE__, __LINE__)
		if(!slot.cp13_frame || slot.cp13_frame.hud_group_key != slot.hud_group_key)
			return Fail("Inventory slot [slot_id] must share visibility with its frame", __FILE__, __LINE__)
	var/atom/movable/screen/inventory/eyes_slot = owner_hud.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_EYES)]
	var/atom/movable/screen/original_frame = eyes_slot.cp13_frame
	var/obj/item/clothing/glasses/sunglasses/test_glasses = allocate(__IMPLIED_TYPE__)
	if(!dummy.equip_to_slot_if_possible(test_glasses, ITEM_SLOT_EYES))
		return Fail("Could not equip the inventory silhouette test item", __FILE__, __LINE__)
	owner_hud.inventory_update(dummy)
	if(eyes_slot.icon_state != "occupied" || !(test_glasses in eyes_slot.vis_contents) || eyes_slot.cp13_frame != original_frame)
		return Fail("Equipping must clear the silhouette, show the item and retain its frame", __FILE__, __LINE__)
	dummy.dropItemToGround(test_glasses)
	owner_hud.inventory_update(dummy)
	if(eyes_slot.icon_state != eyes_slot.icon_empty || length(eyes_slot.vis_contents) || eyes_slot.cp13_frame != original_frame)
		return Fail("Unequipping must restore the silhouette without replacing its frame", __FILE__, __LINE__)
	for(var/index in 1 to 2)
		var/atom/movable/screen/inventory/hand/hand = owner_hud.screen_objects[HUD_KEY_HAND_SLOT(index)]
		log_test("CP13 hand [index]: [hand?.type], icon=[hand?.icon], state=[hand?.icon_state], frame=[hand?.cp13_frame], loc=[hand?.screen_loc]")
		if(!istype(hand, /atom/movable/screen/inventory/hand/cp13))
			return Fail("The human HUD factory did not create the CP13 hand subtype", __FILE__, __LINE__)
		for(var/update in 1 to 3)
			owner_hud.inventory_update(dummy)
			var/expected_state = "hand_[dummy.held_index_to_dir(index)]"
			if(hand.icon != CP13_HUD_HANDS || hand.icon_state != expected_state || !icon_exists(hand.icon, hand.icon_state))
				return Fail("Hand [index] lost its glyph after inventory update [update]: [hand.icon], [hand.icon_state]", __FILE__, __LINE__)
	for(var/key in list(
		HUD_KEY_HAND_SLOT(1), HUD_KEY_HAND_SLOT(2), HUD_HUMAN_TOGGLE_INVENTORY,
		HUD_MOB_REST, HUD_MOB_MOVE_INTENT, HUD_MOB_CP13_JUMP, HUD_MOB_CP13_STEALTH, HUD_MOB_FLOOR_CHANGER,
		HUD_MOB_SWAPHAND_2, HUD_MOB_THROW, HUD_MOB_DROP, HUD_MOB_RESIST,
		HUD_MOB_LANGUAGE_MENU, HUD_MOB_CRAFTING_MENU, HUD_MOB_MEMORIES,
		"cp13_emotes", HUD_MOB_NAVIGATE_MENU, HUD_MOB_AREA_CREATOR,
		"cp13_accessories", "cp13_underwear",
	))
		var/atom/movable/screen/control = owner_hud.screen_objects[key]
		var/atom/movable/screen/frame = control?.cp13_frame
		if(!frame || owner_hud.screen_objects[frame.hud_key] != frame)
			return Fail("Glyph controls must have a registered frame screen object: [key]", __FILE__, __LINE__)
		if(frame.plane != control.plane || frame.layer >= control.layer || frame.screen_loc != control.screen_loc)
			return Fail("Control frame must render directly below its glyph on the HUD plane: [key]", __FILE__, __LINE__)
		if(frame.hud_group_key != control.hud_group_key || !(frame in owner_hud.screen_groups[control.hud_group_key]))
			return Fail("Control and frame must share HUD visibility: [key]", __FILE__, __LINE__)
		if(frame.mouse_opacity != MOUSE_OPACITY_TRANSPARENT || control.mouse_opacity != MOUSE_OPACITY_OPAQUE)
			return Fail("The frame must not intercept clicks; the button must expose its whole cell: [key]", __FILE__, __LINE__)
		control.cp13_frame_hovered = TRUE
		control.cp13_refresh_frame()
		if(frame != control.cp13_frame)
			return Fail("Hover must reuse the registered frame object: [key]", __FILE__, __LINE__)
		control.cp13_frame_hovered = FALSE
		control.cp13_refresh_frame()
	var/list/test_actions = list()
	var/list/expected_action_columns = list(-74, 82, -100, 108, -126, 134)
	for(var/index in 1 to 13)
		var/datum/action/action = new(dummy)
		action.name = "CP13 action [index]"
		action.Grant(dummy)
		test_actions += action
		var/atom/movable/screen/movable/action_button/button = action.viewers[owner_hud]
		if(!button.cp13_signal_registered)
			return Fail("Native action must participate in automatic scaling", __FILE__, __LINE__)
		var/matrix/fitted = button.transform
		if(fitted.c != -4 || fitted.f != -8 || button.pixel_x || button.pixel_y)
			return Fail("Screen action centering must use matrix translation, not ignored pixel offsets", __FILE__, __LINE__)
		var/mutable_appearance/frame = new(button.underlays[1])
		if(frame.plane != button.plane || (frame.appearance_flags & (RESET_TRANSFORM|KEEP_APART)) != (RESET_TRANSFORM|KEEP_APART))
			return Fail("Action frame must stay unscaled on the HUD plane", __FILE__, __LINE__)
		if(index <= 12)
			var/offset_x = expected_action_columns[1 + (index - 1) % 6]
			var/offset_y = index <= 6 ? 5 : 23
			var/wide_position = "CENTER:[offset_x],SOUTH:[offset_y]"
			if(owner_hud.cp13_action_location(index, "19x15") != wide_position)
				return Fail("Quick slots in a wide view must alternate outward from the center", __FILE__, __LINE__)
			var/default_position = wide_position
			if(offset_x == -126)
				default_position = index <= 6 ? "CENTER:82,SOUTH:41" : "CENTER:108,SOUTH:41"
			if(button.screen_loc != default_position)
				return Fail("Quick slots in the default view must clear the floor arrows", __FILE__, __LINE__)
		else
			if(!isnull(button.screen_loc))
				return Fail("Overflow must stay hidden until expanded", __FILE__, __LINE__)
	var/datum/action/scale_action = test_actions[2]
	var/atom/movable/screen/movable/action_button/scale_button = scale_action.viewers[owner_hud]
	var/icon/wide = icon('icons/hud/screen_gen.dmi', "template")
	wide.Scale(64, 32)
	scale_button.icon = wide
	scale_button.cp13_fit()
	if(scale_button.cp13_scale != 0.25)
		return Fail("Wide icons must fit the same 16-pixel slot", __FILE__, __LINE__)
	var/matrix/wide_fit = scale_button.transform
	if(wide_fit.c != -20 || wide_fit.f != -8)
		return Fail("Wide source canvas must be centered inside its 24x16-pixel cell", __FILE__, __LINE__)
	scale_action.build_button_icon(scale_button, UPDATE_BUTTON_ICON, TRUE)
	var/atom/movable/screen/button_palette/palette = owner_hud.screen_objects[HUD_MOB_TOGGLE_PALETTE]
	palette.set_expanded(TRUE)
	var/datum/action/overflow = test_actions[13]
	var/atom/movable/screen/movable/action_button/overflow_button = overflow.viewers[owner_hud]
	if(isnull(overflow_button.screen_loc))
		return Fail("Listed overflow must open even with an empty native palette", __FILE__, __LINE__)
	var/datum/action/first = test_actions[1]
	first.Remove(dummy)
	var/datum/action/second = test_actions[2]
	var/atom/movable/screen/movable/action_button/second_button = second.viewers[owner_hud]
	if(second_button.screen_loc != owner_hud.cp13_action_location(1))
		return Fail("Removing an action must close the gap", __FILE__, __LINE__)
	for(var/datum/action/action as anything in test_actions)
		qdel(action)
	if(length(owner_hud.listed_actions.actions))
		return Fail("Removing the last action must clear the action group", __FILE__, __LINE__)
	for(var/index in 1 to CP13_HUD_ACTION_LIMIT)
		if(owner_hud.screen_objects["cp13_quick_[index]"])
			return Fail("Empty action slots must not create placeholder screen objects", __FILE__, __LINE__)
	var/list/left_pocket = screen_loc_to_offset(owner_hud.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_LPOCKET)].screen_loc, "15x15")
	var/list/right_pocket = screen_loc_to_offset(owner_hud.screen_objects[HUD_KEY_ITEM_SLOT(ITEM_SLOT_RPOCKET)].screen_loc, "15x15")
	var/list/floor_control = screen_loc_to_offset(owner_hud.screen_objects[HUD_MOB_FLOOR_CHANGER].screen_loc, "15x15")
	var/list/jump = screen_loc_to_offset(owner_hud.screen_objects[HUD_MOB_CP13_JUMP].screen_loc, "15x15")
	var/list/stealth = screen_loc_to_offset(owner_hud.screen_objects[HUD_MOB_CP13_STEALTH].screen_loc, "15x15")
	if(floor_control[1] != jump[1] + ICON_SIZE_X + CP13_HUD_CARD_GAP || floor_control[2] != stealth[2] || floor_control[2] + 16 != jump[2])
		return Fail("Floor arrows must sit next to and line up with Jump and Stealth", __FILE__, __LINE__)
	var/floor_x = floor_control[1] - ICON_SIZE_X
	for(var/index in 1 to CP13_HUD_ACTION_LIMIT)
		var/list/position = screen_loc_to_offset(owner_hud.cp13_action_location(index, "15x15"), "15x15")
		if(position[1] < right_pocket[1] && position[1] + CP13_HUD_CARD_WIDTH > left_pocket[1] - CP13_HUD_CARD_GAP)
			return Fail("Expanded action cards must retain a gutter before the left pocket", __FILE__, __LINE__)
		if(position[1] >= right_pocket[1] && position[1] < right_pocket[1] + 32 + CP13_HUD_CARD_GAP)
			return Fail("Expanded action cards must retain a gutter after the right pocket", __FILE__, __LINE__)
		// The offset helper counts WEST from a full tile and CENTER from the tile midpoint.
		var/action_x = position[1] - ICON_SIZE_X / 2
		if(action_x < floor_x + 16 && action_x + CP13_HUD_CARD_WIDTH > floor_x && position[2] < floor_control[2] + 32 && position[2] + 16 > floor_control[2])
			return Fail("Action cards must clear the floor control in the default view", __FILE__, __LINE__)
	owner_hud.cp13_sync_status_cards()
	if(length(owner_hud.cp13_status_cards))
		return Fail("No status effects must mean no status cards", __FILE__, __LINE__)
	var/list/test_effects = list()
	for(var/index in 1 to 17)
		var/datum/status_effect/effect = dummy.apply_status_effect(/datum/status_effect/cp13_hud_layout_test, index, index <= 9)
		test_effects += effect
	owner_hud.cp13_sync_status_cards()
	if(length(owner_hud.cp13_status_cards) != 16)
		return Fail("The HUD must support eight buff and eight debuff cards", __FILE__, __LINE__)
	for(var/kind in list("buff", "debuff"))
		var/list/previous_position
		for(var/index in 1 to 8)
			var/datum/status_effect/effect = test_effects[kind == "buff" ? index : index + 9]
			var/atom/movable/screen/cp13_status_card/card = owner_hud.cp13_status_cards[REF(effect.linked_alert)]
			if(!card || card.icon_state != kind || !length(card.overlays))
				return Fail("Live effects must create a correctly classified card with its real glyph", __FILE__, __LINE__)
			var/icon/card_image = icon(card.icon, card.icon_state)
			if(card_image.Width() != 24 || card_image.Height() != 32)
				return Fail("Status cards must be exactly 24x32", __FILE__, __LINE__)
			var/list/position = screen_loc_to_offset(card.screen_loc, "15x15")
			if(previous_position && abs(position[1] - previous_position[1]) != 26)
				return Fail("Adjacent status cards must have a two-pixel gutter", __FILE__, __LINE__)
			previous_position = position
	var/datum/status_effect/overflow_effect = test_effects[9]
	if(owner_hud.cp13_status_cards[REF(overflow_effect.linked_alert)])
		return Fail("Ninth buff must remain a native alert instead of overflowing the compact row", __FILE__, __LINE__)
	var/datum/status_effect/first_effect = test_effects[1]
	var/atom/movable/screen/cp13_status_card/first_card = owner_hud.cp13_status_cards[REF(first_effect.linked_alert)]
	qdel(first_effect)
	owner_hud.cp13_sync_status_cards()
	if(!QDELETED(first_card) || !owner_hud.cp13_status_cards[REF(overflow_effect.linked_alert)])
		return Fail("Removing an effect must delete its card and promote the next real effect", __FILE__, __LINE__)
	for(var/datum/status_effect/effect as anything in test_effects)
		if(!QDELETED(effect))
			qdel(effect)
	owner_hud.cp13_sync_status_cards()
	if(length(owner_hud.cp13_status_cards))
		return Fail("Removing all effects must remove every status card", __FILE__, __LINE__)

/datum/status_effect/cp13_hud_layout_test
	id = "cp13_hud_layout_test"
	duration = STATUS_EFFECT_PERMANENT
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_MULTIPLE

/datum/status_effect/cp13_hud_layout_test/on_creation(mob/living/new_owner, index, beneficial)
	id = "cp13_hud_layout_test_[index]"
	alert_type = beneficial ? /atom/movable/screen/alert/status_effect/exercised : /atom/movable/screen/alert/status_effect/woozy
	return ..()
#endif

#undef CP13_HUD_GLYPHS
#undef CP13_HUD_LARGE_GLYPHS
#undef CP13_HUD_MOVEMENT
#undef CP13_HUD_FRAME16
#undef CP13_HUD_FRAME32
#undef CP13_HUD_FRAME_WIDE
#undef CP13_HUD_STATUS
#undef CP13_HUD_FLOOR
#undef CP13_HUD_HANDS
#undef CP13_HUD_INVENTORY
#undef CP13_HUD_ACTION_FRAME
#undef CP13_HUD_STATUS_CARDS
#undef CP13_HUD_DOLL
#undef CP13_HUD_DOLL_LOCATION
#undef CP13_HUD_VITALS_LOCATION
#undef CP13_HUD_MOOD_LOCATION
#undef CP13_HUD_ENERGY_LOCATION
#undef CP13_HUD_CARD_WIDTH
#undef CP13_HUD_CARD_GAP
#undef CP13_HUD_ACTIONS_PER_ROW
#undef CP13_HUD_ACTION_LIMIT
#undef CP13_HUD_STATUS_LIMIT
