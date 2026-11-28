/**
 * A screen object, which acts as a container for turfs and other things
 * you want to show on the map, which you usually attach to "vis_contents".
 * Additionally manages the plane masters required to display said container contents
 */
INITIALIZE_IMMEDIATE(/atom/movable/screen/map_view)
/atom/movable/screen/map_view
	name = "screen"
	// Map view has to be on the lowest plane to enable proper lighting
	layer = GAME_PLANE
	plane = GAME_PLANE
	del_on_map_removal = FALSE

	// Weakrefs of all our hud viewers -> a weakref to the hud datum they last used
	var/list/datum/weakref/viewers_to_huds = list()

/atom/movable/screen/map_view/Destroy()
	for(var/datum/weakref/client_ref in viewers_to_huds)
		var/client/viewer = client_ref.resolve()
		if(viewer)
			hide_from_client(viewer)
		else
			remove_viewer_hud(client_ref)

	return ..()

/atom/movable/screen/map_view/proc/generate_view(map_key)
	// Map keys have to start and end with an A-Z character,
	// and definitely NOT with a square bracket or even a number.
	// I wasted 6 hours on this. :agony:
	// -- Stylemistake
	assigned_map = map_key
	set_position(1, 1)

/**
 * Generates and displays the map view to a client
 * Make sure you at least try to pass tgui_window if map view needed on UI,
 * so it will wait a signal from TGUI, which tells windows is fully visible.
 *
 * If you use map view not in TGUI, just call it as usualy.
 * If UI needs planes, call display_to_client.
 *
 * * show_to - Mob which needs map view
 * * window - Optional. TGUI window which needs map view
 */
/atom/movable/screen/map_view/proc/display_to(mob/show_to, datum/tgui_window/window)
	if(window && !window.visible)
		RegisterSignal(window, COMSIG_TGUI_WINDOW_VISIBLE, PROC_REF(display_on_ui_visible))
	else
		display_to_client(show_to.client)

/atom/movable/screen/map_view/proc/display_on_ui_visible(datum/tgui_window/window, client/show_to)
	SIGNAL_HANDLER
	UnregisterSignal(window, COMSIG_TGUI_WINDOW_VISIBLE)
	display_to_client(show_to)

/atom/movable/screen/map_view/proc/display_to_client(client/show_to)
	var/datum/hud/viewing_hud = show_to?.mob?.hud_used
	if(QDELETED(viewing_hud) || QDELETED(show_to))
		return

	show_to.register_map_obj(src)
	var/datum/weakref/client_ref = WEAKREF(show_to)
	var/datum/weakref/previous_hud_ref = viewers_to_huds[client_ref]
	if(previous_hud_ref?.resolve() != viewing_hud)
		if(previous_hud_ref)
			remove_viewer_hud(client_ref)
		viewers_to_huds[client_ref] = WEAKREF(viewing_hud)
		RegisterSignal(show_to, COMSIG_QDELETING, PROC_REF(on_viewer_deleting), override = TRUE)

	return get_or_create_popup_planes(viewing_hud)

/// A popup can be displayed again while its HUD already owns the planes.
/atom/movable/screen/map_view/proc/get_or_create_popup_planes(datum/hud/viewing_hud)
	var/group_key = PLANE_GROUP_POPUP_WINDOW(src)
	var/datum/plane_master_group/popup/pop_planes = viewing_hud.get_plane_group(group_key)
	if(!QDELETED(pop_planes))
		return pop_planes
	pop_planes = new(group_key, assigned_map)
	pop_planes.attach_to(viewing_hud)
	return pop_planes

/atom/movable/screen/map_view/proc/on_viewer_deleting(client/viewer)
	SIGNAL_HANDLER
	hide_from_client(viewer)

/atom/movable/screen/map_view/proc/hide_from(mob/hide_from)
	hide_from_client(hide_from?.canon_client)

/atom/movable/screen/map_view/proc/hide_from_client(client/hide_from)
	if(!hide_from)
		return
	hide_from.clear_map(assigned_map)
	UnregisterSignal(hide_from, COMSIG_QDELETING)
	// The deletion signal fires after the client has been marked as deleted.
	remove_viewer_hud(hide_from.weak_reference)

/atom/movable/screen/map_view/proc/remove_viewer_hud(datum/weakref/client_ref)
	if(!client_ref)
		return
	var/datum/weakref/hud_ref = viewers_to_huds[client_ref]
	viewers_to_huds -= client_ref
	var/datum/hud/clear_from = hud_ref?.resolve()
	if(!clear_from)
		return

	var/datum/plane_master_group/popup/pop_planes = clear_from.get_plane_group(PLANE_GROUP_POPUP_WINDOW(src))
	qdel(pop_planes)
