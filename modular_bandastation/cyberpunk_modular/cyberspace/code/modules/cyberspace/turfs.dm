// Cyberpunk 13 cyberspace: generated cyberspace turfs.

/turf/open/indestructible/cyberspace
	name = "cyberspace floor"
	desc = "A walkable digital surface projected by a neural interface."
	icon_state = "bitrunning"
	baseturfs = /turf/open/indestructible/cyberspace
	color = "#0b5f73"
	light_range = 1.5
	light_color = "#18d8ff"
	light_on = TRUE
	footstep = null
	barefootstep = null
	clawfootstep = null
	heavyfootstep = null

/turf/open/indestructible/cyberspace/veil
	name = "veil"
	desc = "A red unstable cyberspace edge where normal protections thin out."
	color = "#8f1020"
	// The layer is ambient-lit. A point light on every veil turf scales with the entire world.
	light_range = 0
	light_on = FALSE
