/area/cyberpunk
	static_lighting = TRUE
	base_lighting_alpha = 0
	base_lighting_color = null

#define COMSIG_CYBERPUNK_DARK_NIGHT "!cyberpunk_dark_night"

/// Only refresh HUDs when entering or leaving the fully dark part of the day.
/datum/controller/subsystem/cyberpunk_round/proc/set_cyberpunk_dark_night(dark)
	if(cyberpunk_dark_night == dark)
		return
	cyberpunk_dark_night = dark
	SEND_GLOBAL_SIGNAL(COMSIG_CYBERPUNK_DARK_NIGHT)

/datum/controller/subsystem/cyberpunk_round/proc/use_cyberpunk_night_glow(area/location)
	return cyberpunk_dark_night && (istype(location, /area/cyberpunk/overmap_surface) || cyberpunk_area_uses_daylight(location))

/datum/hud/proc/setup_cyberpunk_darkness()
	// Area changes propagate to occupants even when the car is the moving atom.
	mymob.become_area_sensitive(REF(src))
	RegisterSignal(mymob, COMSIG_ENTER_AREA, PROC_REF(update_cyberpunk_darkness))
	RegisterSignal(SSdcs, COMSIG_CYBERPUNK_DARK_NIGHT, PROC_REF(update_cyberpunk_darkness))
	update_cyberpunk_darkness()

/datum/hud/proc/update_cyberpunk_darkness(datum/source, area/destination)
	SIGNAL_HANDLER
	if(QDELETED(mymob))
		return
	var/dim = SScyberpunk_round.use_cyberpunk_night_glow(destination || get_area(mymob))
	mymob.overlay_fullscreen("see_through_darkness", dim ? /atom/movable/screen/fullscreen/see_through_darkness/cyberpunk : /atom/movable/screen/fullscreen/see_through_darkness)

/// Private lighting-plane overlay. Keep the falloff inside the viewer's tile at any zoom.
/atom/movable/screen/fullscreen/see_through_darkness/cyberpunk
	alpha = 180

/atom/movable/screen/fullscreen/see_through_darkness/cyberpunk/update_for_view(client_view)
	view = client_view
	transform = matrix(0.25, 0, 0, 0, 0.25, 0)

#undef COMSIG_CYBERPUNK_DARK_NIGHT
