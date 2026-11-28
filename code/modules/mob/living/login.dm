/mob/living/Login()
	. = ..()
	if(!. || !client)
		return FALSE
	if(SScyberpunk_round?.can_test_cyberpunk_daylight(client))
		add_verb(src, /mob/living/proc/cyberpunk_test_street_light)
	else
		remove_verb(src, /mob/living/proc/cyberpunk_test_street_light)

	//Mind updates
	sync_mind()

	update_damage_hud()
	update_health_hud()

	var/turf/T = get_turf(src)
	if (isturf(T))
		update_z(T.z)

	//Vents
	notify_ventcrawler_on_login()

	med_hud_set_status()

	update_fov_client()
	request_partial_wall_occlusion_update(immediate = TRUE)
