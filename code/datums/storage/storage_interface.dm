/// Datum tracker for storage UI
/datum/storage_interface
	/// UI elements for this theme
	var/atom/movable/screen/close/closer
	var/atom/movable/screen/storage/cell/cells
	var/atom/movable/screen/storage/corner/corner_top_left
	var/atom/movable/screen/storage/corner/top_right/corner_top_right
	var/atom/movable/screen/storage/corner/bottom_left/corner_bottom_left
	var/atom/movable/screen/storage/corner/bottom_right/corner_bottom_right
	var/atom/movable/screen/storage/rowjoin/rowjoin_left
	var/atom/movable/screen/storage/rowjoin/right/rowjoin_right

	/// Storage that owns us
	var/datum/storage/parent_storage
	/// Placement hints belong to this viewer only. The item is not moved until insertion.
	var/atom/movable/screen/storage_preview/preview
	var/datum/weakref/preview_item
	var/preview_x
	var/preview_y
	var/preview_rotated
	var/dragging = FALSE
	var/grid_origin_x
	var/grid_origin_y

/datum/storage_interface/New(ui_style, datum/storage/parent_storage, mob/user)
	..()
	src.parent_storage = parent_storage
	var/datum/hud/owner_hud = user.hud_used
	closer = new(null, owner_hud, parent_storage)
	cells = new(null, owner_hud, parent_storage)
	corner_top_left = new(null, owner_hud, parent_storage)
	corner_top_right = new(null, owner_hud, parent_storage)
	corner_bottom_left = new(null, owner_hud, parent_storage)
	corner_bottom_right = new(null, owner_hud, parent_storage)
	rowjoin_left = new(null, owner_hud, parent_storage)
	rowjoin_right = new(null, owner_hud, parent_storage)
	for (var/atom/movable/screen/ui_elem as anything in list_ui_elements(initializing = TRUE))
		ui_elem.icon = ui_style
	closer.cp13_storage_style()
	if(parent_storage.cyberpunk_grid_width && parent_storage.cyberpunk_grid_height)
		preview = new(null, owner_hud)
		RegisterSignals(user, list(COMSIG_MOB_SWAP_HANDS, COMSIG_MOB_UNEQUIPPED_ITEM), PROC_REF(clear_preview))
		if(user.client)
			RegisterSignal(user.client, COMSIG_CLIENT_MOUSEDRAG, PROC_REF(on_grid_drag))
			RegisterSignal(user.client, COMSIG_CLIENT_MOUSEUP, PROC_REF(on_grid_release))
		cells.name = "ЛКМ — положить • ПКМ — повернуть"
		cells.mouse_opacity = MOUSE_OPACITY_OPAQUE
		cells.icon = cyberpunk_storage_cell_icon(1, 1)
		cells.icon_state = ""
		for(var/atom/movable/screen/edge as anything in list(corner_top_left, corner_top_right, corner_bottom_left, corner_bottom_right, rowjoin_left, rowjoin_right))
			edge.icon = null

/// Returns all UI elements under this theme
/datum/storage_interface/proc/list_ui_elements(initializing = FALSE)
	. = list(cells, corner_top_left, corner_top_right, corner_bottom_left, corner_bottom_right, rowjoin_left, rowjoin_right, closer)
	if(preview)
		. += preview

/datum/storage_interface/Destroy(force)
	QDEL_NULL(preview)
	QDEL_NULL(closer)
	QDEL_NULL(cells)
	QDEL_NULL(corner_top_left)
	QDEL_NULL(corner_top_right)
	QDEL_NULL(corner_bottom_left)
	QDEL_NULL(corner_bottom_right)
	QDEL_NULL(rowjoin_left)
	QDEL_NULL(rowjoin_right)
	parent_storage = null
	return ..()

/atom/movable/screen/storage_preview
	icon = null
	icon_state = ""
	plane = ABOVE_HUD_PLANE
	layer = ABOVE_ALL_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	animate_movement = NO_STEPS
	hud_group_key = HUD_GROUP_STORAGE

/datum/storage_interface/proc/clear_preview()
	SIGNAL_HANDLER
	dragging = FALSE
	preview_item = null
	if(preview?.screen_loc)
		preview.screen_loc = null
		preview.cut_overlays()

/// BYOND may report the hand HUD slot in place of the held item.
/datum/storage_interface/proc/grid_drag_item(mob/user, atom/dragged)
	RETURN_TYPE(/obj/item)
	if(istype(dragged, /atom/movable/screen/inventory/hand))
		var/atom/movable/screen/inventory/hand/hand = dragged
		if(hand.get_mob() == user && hand.held_index == user.active_hand_index)
			return user.get_active_held_item()
	else if(isitem(dragged) && (dragged.loc == parent_storage.real_location || dragged == user.get_active_held_item()))
		return dragged

/datum/storage_interface/proc/on_grid_drag(client/source, atom/dragged, atom/over, src_location, over_location, src_control, over_control, params)
	SIGNAL_HANDLER
	if(over != cells && (!isitem(over) || over.loc != parent_storage.real_location))
		clear_preview()
		return
	show_preview(source.mob, grid_drag_item(source.mob, dragged), params)
	dragging = !!preview_item

/datum/storage_interface/proc/on_grid_release(client/source, atom/over, location, control, params)
	SIGNAL_HANDLER
	if(!dragging)
		return
	// A right click while the left button is still held turns the pending placement.
	var/list/modifiers = params2list(params)
	var/obj/item/held = source.mob.get_active_held_item()
	if(modifiers[BUTTON] == RIGHT_CLICK && modifiers[LEFT_CLICK] && IS_WEAKREF_OF(held, preview_item))
		parent_storage.rotate_held_grid_item(source.mob, modifiers)
		return COMPONENT_CLIENT_MOUSEUP_INTERCEPT
	clear_preview()

/datum/storage_interface/proc/show_preview(mob/user, obj/item/item, params)
	if(!preview || user?.active_storage != parent_storage || QDELETED(item) || (item.loc != parent_storage.real_location && user.get_active_held_item() != item))
		clear_preview()
		return
	var/list/position = parent_storage.get_cyberpunk_grid_position_from_params(user, params)
	if(!position)
		clear_preview()
		return
	// MouseMove also fires within a cell. Only recheck capacity and draw when the placement changes.
	if(IS_WEAKREF_OF(item, preview_item) && preview_x == position[1] && preview_y == position[2] && preview_rotated == item.cyberpunk_grid_rotated)
		return
	preview_item = WEAKREF(item)
	preview_x = position[1]
	preview_y = position[2]
	preview_rotated = item.cyberpunk_grid_rotated
	var/fits = parent_storage.can_place_cyberpunk_grid_item_at(item, preview_x, preview_y)
	if(fits && item.loc != parent_storage.real_location)
		fits = parent_storage.can_insert(item, user, messages = FALSE)
	var/list/footprint = item.get_cyberpunk_grid_footprint()
	var/width = footprint[1]
	var/height = footprint[2]
	preview.screen_loc = offset_to_screen_loc(grid_origin_x + (preview_x - 1) * ICON_SIZE_X, grid_origin_y + (preview_y - 1) * ICON_SIZE_Y)
	preview.icon = cyberpunk_storage_cell_icon(width, height, preview_color = fits ? "#12e4ff" : "#ff334d")
	preview.cut_overlays()
	var/mutable_appearance/ghost = mutable_appearance(item.icon, item.icon_state, appearance_flags = APPEARANCE_UI)
	ghost.pixel_x = (width - 1) * ICON_SIZE_X / 2
	ghost.pixel_y = (height - 1) * ICON_SIZE_Y / 2
	ghost.dir = item.dir
	ghost.color = item.color
	ghost.alpha = 175
	preview.add_overlay(ghost)

/// Shared pixel art for empty cells and occupied footprints, cached by size.
/proc/cyberpunk_storage_cell_icon(columns, rows, occupied = FALSE, preview_color)
	var/static/list/icons = list()
	var/key = "[columns],[rows],[occupied],[preview_color]"
	var/icon/sprite = icons[key]
	if(sprite)
		return sprite

	var/width = columns * ICON_SIZE_X
	var/height = rows * ICON_SIZE_Y
	var/surface_color = occupied ? "#192036" : "#0f111b"
	var/border_color = occupied ? "#625f89" : "#40344c"
	if(preview_color)
		border_color = preview_color
		surface_color = "[preview_color]40"
	sprite = icon('icons/effects/alphacolors.dmi', "white")
	sprite.Crop(1, 1, width, height)
	sprite.DrawBox(null, 1, 1, width, height)
	sprite.DrawBox(border_color, 2, 2, width - 1, height - 1)
	sprite.DrawBox(surface_color, 3, 3, width - 2, height - 2)
	// Chamfer the top-left and bottom-right corners without resizing the border.
	sprite.DrawBox(null, 2, height - 3, 2, height - 1)
	sprite.DrawBox(null, 3, height - 2, 3, height - 1)
	sprite.DrawBox(null, 4, height - 1)
	sprite.DrawBox(border_color, 3, height - 3)
	sprite.DrawBox(border_color, 4, height - 2)
	sprite.DrawBox(null, width - 1, 2, width - 1, 4)
	sprite.DrawBox(null, width - 2, 2, width - 2, 3)
	sprite.DrawBox(null, width - 3, 2)
	sprite.DrawBox(border_color, width - 2, 4)
	sprite.DrawBox(border_color, width - 3, 3)
	if(occupied)
		sprite.DrawBox("#333e63", 7, height - 4, width - 4, height - 4)
		sprite.DrawBox("#333e63", 4, 4, width - 7, 4)
	icons[key] = sprite
	return sprite

/// A clickable footprint of the real item. BYOND routes its mouse events to the item.
/atom/movable/screen/cyberpunk_storage_footprint
	icon = null
	icon_state = ""
	plane = HUD_PLANE
	layer = ABOVE_OBJ_LAYER
	vis_flags = VIS_INHERIT_ID
	appearance_flags = APPEARANCE_UI_IGNORE_ALPHA | KEEP_APART
	mouse_opacity = MOUSE_OPACITY_ICON

/// Updates position of all UI elements
/datum/storage_interface/proc/update_position(
	screen_start_x,
	screen_pixel_x,
	screen_start_y,
	screen_pixel_y,
	columns,
	rows,
	mob/user_looking,
	atom/real_location,
	list/datum/numbered_display/numbered_contents,
)
	var/number_of_hands = user_looking.held_items.len
	while(number_of_hands > user_looking.default_hand_amount)
		number_of_hands /= user_looking.default_hand_amount
		screen_start_y++
	var/start_pixel_x = screen_start_x * 32 + screen_pixel_x
	var/start_pixel_y = screen_start_y * 32 + screen_pixel_y
	if(preview)
		grid_origin_x = start_pixel_x
		grid_origin_y = start_pixel_y
		clear_preview()
	var/end_pixel_x = start_pixel_x + (columns - 1) * 32
	var/end_pixel_y = start_pixel_y + (rows - 1) * 32

	cells.screen_loc = spanning_screen_loc(start_pixel_x, start_pixel_y, end_pixel_x, end_pixel_y)
	var/left_edge_loc = spanning_screen_loc(min(start_pixel_x + 32, end_pixel_x), start_pixel_y, end_pixel_x, end_pixel_y)
	var/right_edge_loc = spanning_screen_loc(start_pixel_x, start_pixel_y, max(start_pixel_x, end_pixel_x - 32), end_pixel_y)
	corner_top_left.screen_loc = left_edge_loc
	corner_bottom_left.screen_loc = left_edge_loc
	corner_top_right.screen_loc = right_edge_loc
	corner_bottom_right.screen_loc = right_edge_loc

	var/row_left_loc = spanning_screen_loc(start_pixel_x, start_pixel_y + 27, start_pixel_x, start_pixel_y + 27 + max(0, rows - 2) * 32)
	rowjoin_left.screen_loc = row_left_loc
	rowjoin_left.alpha = (rows > 1) * 255

	var/row_right_loc = spanning_screen_loc(end_pixel_x, start_pixel_y + 27, end_pixel_x, start_pixel_y + 27 + max(0, rows - 2) * 32)
	rowjoin_right.screen_loc = row_right_loc
	rowjoin_right.alpha = (rows > 1) * 255

	closer.screen_loc = "[screen_start_x + columns]:[screen_pixel_x],[screen_start_y]:[screen_pixel_y]"

	add_items(arglist(args))

/datum/storage_interface/proc/add_items(
	screen_start_x,
	screen_pixel_x,
	screen_start_y,
	screen_pixel_y,
	columns,
	rows,
	mob/user_looking,
	atom/real_location,
	list/datum/numbered_display/numbered_contents,
)

	var/current_x = screen_start_x
	var/current_y = screen_start_y
	var/turf/our_turf = get_turf(real_location)

	var/list/obj/storage_contents = list()
	if (islist(numbered_contents))
		for(var/content_type in numbered_contents)
			var/datum/numbered_display/numberdisplay = numbered_contents[content_type]
			storage_contents[numberdisplay.sample_object] = MAPTEXT("<font color='white'>[(numberdisplay.number > 1)? "[numberdisplay.number]" : ""]</font>")
	else
		for(var/obj/item as anything in real_location)
			storage_contents[item] = ""

	for(var/obj/item as anything in storage_contents)
		item.mouse_opacity = MOUSE_OPACITY_OPAQUE
		item.screen_loc = "[current_x]:[screen_pixel_x + item.base_pixel_x],[current_y]:[screen_pixel_y + item.base_pixel_y]"
		if(parent_storage.numerical_stacking)
			item.maptext = storage_contents[item]
		SET_PLANE(item, ABOVE_HUD_PLANE, our_turf)
		current_x++
		if(current_x - screen_start_x < columns)
			continue
		current_x = screen_start_x

		current_y++
		if(current_y - screen_start_y >= rows)
			break

///Silicon subtype of storage interface used by their model storage.
/datum/storage_interface/silicon
	var/obj/item/robot_model/robot_model

/datum/storage_interface/silicon/New(ui_style, datum/storage/parent_storage, mob/user)
	. = ..()
	robot_model = parent_storage.real_location

/datum/storage_interface/silicon/add_items(
	screen_start_x,
	screen_pixel_x,
	screen_start_y,
	screen_pixel_y,
	columns,
	rows,
	mob/user_looking,
	atom/real_location,
	list/datum/numbered_display/numbered_contents,
)
	var/list/usable_modules = robot_model.get_usable_modules()

	var/current_x = screen_start_x
	var/current_y = screen_start_y
	var/turf/our_turf = get_turf(real_location)

	for(var/obj/item/item in usable_modules)
		//Only for non active modules
		if(item.item_flags & IN_STORAGE)
			item.mouse_opacity = MOUSE_OPACITY_OPAQUE
			SET_PLANE(item, ABOVE_HUD_PLANE, our_turf)
			item.screen_loc = "[current_x]:[screen_pixel_x + item.base_pixel_x],[current_y]:[screen_pixel_y + item.base_pixel_y]"

		current_x++
		if(current_x - screen_start_x < columns)
			continue
		current_x = screen_start_x

		current_y++
		if(current_y - screen_start_y >= rows)
			break
