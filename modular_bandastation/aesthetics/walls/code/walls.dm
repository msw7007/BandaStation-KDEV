// MARK: Falsewalls
/obj/structure/falsewall
	icon = 'modular_bandastation/aesthetics/walls/icons/false_walls.dmi'
	base_icon_state = "wall"
	icon_state = "wall-open"
	fake_icon = 'icons/turf/walls/32x40wall.dmi'

/obj/structure/falsewall/reinforced
	icon_state = "reinforced_wall-open"
	base_icon_state = "reinforced_wall"
	icon = 'modular_bandastation/aesthetics/walls/icons/false_walls.dmi'
	fake_icon = 'icons/turf/walls/32x40reinforced_wall.dmi'

/obj/structure/falsewall/uranium
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/gold
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/silver
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/diamond
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/plasma
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/bananium
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/sandstone
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/wood
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/bamboo
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/iron
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/abductor
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/titanium
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/plastitanium
	icon = 'icons/turf/walls/false_walls.dmi'

/obj/structure/falsewall/material
	icon = 'icons/turf/walls/false_walls.dmi'

// MARK: Wall floor continuation
/proc/cyberpunk_wall_continuation_underlay_icon(turf/source_floor, direction)
	var/static/list/icon_cache = list()
	var/source_state = source_floor.icon_state || initial(source_floor.icon_state)
	var/cache_key = "[source_floor.icon]|[source_state]|[source_floor.dir]|[direction]"
	var/icon/cached_icon = icon_cache[cache_key]
	if(cached_icon)
		return cached_icon

	// Copy only the matching half, leaving the other half fully transparent.
	var/first_pixel = direction == WEST ? 1 : 17
	var/icon/source_part = icon(source_floor.icon, source_state, source_floor.dir, 1)
	source_part.Crop(first_pixel, 1, first_pixel + 15, 32)
	var/icon/strip = icon('icons/blanks/32x32.dmi', "nothing")
	strip.Blend(source_part, ICON_OVERLAY, first_pixel, 1)
	icon_cache[cache_key] = strip
	return strip

/turf/closed/wall
	var/list/cyberpunk_neighbor_floor_underlays
	/// Daylight clipped to the floor continuation on each side.
	var/list/cyberpunk_daylight_edges

/turf/closed/wall/Initialize(mapload)
	. = ..()
	update_cyberpunk_neighbor_floor_underlay()

/turf/closed/wall/Destroy()
	clear_cyberpunk_neighbor_floor_underlay()
	for(var/side in cyberpunk_daylight_edges)
		cut_overlay(cyberpunk_daylight_edges[side])
	cyberpunk_daylight_edges = null
	return ..()

/turf/closed/wall/smooth_icon()
	. = ..()
	update_cyberpunk_neighbor_floor_underlay()

/turf/closed/wall/proc/clear_cyberpunk_neighbor_floor_underlay()
	if(!cyberpunk_neighbor_floor_underlays)
		return
	for(var/mutable_appearance/strip as anything in cyberpunk_neighbor_floor_underlays)
		underlays -= strip
	cyberpunk_neighbor_floor_underlays = null

/turf/closed/wall/proc/update_cyberpunk_neighbor_floor_underlay()
	clear_cyberpunk_neighbor_floor_underlay()
	for(var/direction as anything in list(WEST, EAST))
		var/turf/source_floor = get_step(src, direction)
		set_cyberpunk_daylight_edge(direction, SScyberpunk_round?.cyberpunk_daylight_tiles?[source_floor])
		if(!isopenturf(source_floor) || is_space_or_openspace(source_floor) || !source_floor.icon)
			continue
		var/icon/strip_icon = cyberpunk_wall_continuation_underlay_icon(source_floor, direction)
		var/mutable_appearance/strip = mutable_appearance(strip_icon, "", LOW_FLOOR_LAYER, src, FLOOR_PLANE)
		strip.appearance_flags |= RESET_COLOR | RESET_ALPHA
		strip.color = source_floor.color
		strip.alpha = source_floor.alpha
		LAZYADD(cyberpunk_neighbor_floor_underlays, strip)
		underlays += strip

/// Reuse the adjacent tile's animated daylight on this half of the wall tile.
/turf/closed/wall/proc/set_cyberpunk_daylight_edge(direction, mutable_appearance/floor_light)
	var/side = direction == WEST ? "west" : "east"
	var/mutable_appearance/previous = cyberpunk_daylight_edges?[side]
	if(previous?.render_source == floor_light?.render_source && previous?.alpha == floor_light?.alpha)
		return
	if(previous)
		cut_overlay(previous)
		LAZYREMOVE(cyberpunk_daylight_edges, side)
	if(!floor_light)
		return
	var/static/list/edge_lights = list()
	var/cache_key = "[floor_light.render_source]|[floor_light.alpha]|[side]"
	var/mutable_appearance/edge = edge_lights[cache_key]
	if(!edge)
		edge = new(floor_light)
		edge.filters = filter(type = "alpha", icon = icon('modular_bandastation/aesthetics/walls/icons/interior_wall_underlay_masks.dmi', side))
		edge_lights[cache_key] = edge
	LAZYSET(cyberpunk_daylight_edges, side, edge)
	add_overlay(edge)

/turf/closed/wall/cyberpunk
	name = "city wall"
	desc = "A compact interior city wall."

/turf/closed/wall/cyberpunk/interior
	name = "city interior wall"

/turf/closed/wall/cyberpunk/wood
	name = "деревянная стена"
	desc = "Стена из тёмных деревянных панелей."
	icon = 'modular_bandastation/aesthetics/walls/icons/32x40city_wood.dmi'

/turf/closed/wall/cyberpunk/stone
	name = "каменная стена"
	desc = "Стена из светлых каменных блоков."
	icon = 'modular_bandastation/aesthetics/walls/icons/32x40city_stone.dmi'

/turf/closed/wall/cyberpunk/panel
	name = "панельная стена"
	desc = "Городская стена с гладкой облицовкой."
	icon = 'modular_bandastation/aesthetics/walls/icons/32x40city_panel.dmi'
