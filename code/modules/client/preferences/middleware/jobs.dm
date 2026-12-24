/datum/preference_middleware/jobs
	var/role_preview_job
	action_delegations = list(
		"adjust_role_attribute" = PROC_REF(adjust_role_attribute),
		"reset_role_allocation" = PROC_REF(reset_role_allocation),
		"set_role_newcomer" = PROC_REF(set_role_newcomer),
		"adjust_role_perk" = PROC_REF(adjust_role_perk),
		"adjust_role_skill_level" = PROC_REF(adjust_role_skill_level),
		"reset_role_preferences" = PROC_REF(reset_role_preferences),
		"set_job_preference" = PROC_REF(set_job_preference),
		"set_role_preview_job" = PROC_REF(set_role_preview_job),
		"set_role_custom_title" = PROC_REF(set_role_custom_title),
	)

/datum/preference_middleware/jobs/proc/set_role_preview_job(list/params, mob/user)
	var/datum/job/job
	if(!params["clear"])
		job = SSjob.get_job(params["job"])
		if(!job)
			return FALSE
	role_preview_job = job?.title
	var/atom/movable/screen/map_view/char_preview/preview = preferences.character_preview_view
	if(preview)
		preview.preview_job_override = job
		if(job)
			preview.show_job_clothes = TRUE
		preferences.loadout_preview_override = preferences.cyberpunk_build_assigned_loadout_preview_override()
		preview.update_body()
	return TRUE

/datum/preference_middleware/jobs/proc/set_job_preference(list/params, mob/user)
	var/job_title = params["job"]
	var/level = params["level"]

	if (level != null && level != JP_LOW && level != JP_MEDIUM && level != JP_HIGH)
		return FALSE

	var/datum/job/job = SSjob.get_job(job_title)

	if (isnull(job))
		return FALSE

	if (job.faction != FACTION_STATION)
		return FALSE

	if (!preferences.set_job_preference_level(job, level))
		return FALSE

	preferences.character_preview_view?.update_body()

	return TRUE

/datum/preference_middleware/jobs/proc/reset_role_preferences(list/params, mob/user)
	preferences.job_preferences = list()
	preferences.character_preview_view?.update_body()
	return TRUE

/datum/preference_middleware/jobs/get_constant_data()
	var/list/data = list()

	var/list/departments = list()
	var/list/jobs = list()

	for (var/datum/job/job as anything in SSjob.joinable_occupations)
		if (job.job_flags & JOB_LATEJOIN_ONLY)
			continue
		var/datum/job_department/menu_department = job.get_cyberpunk_role_menu_department()
		var/datum/job_department/department_type = menu_department || job.department_for_prefs || job.departments_list?[1]
		if (isnull(department_type))
			stack_trace("[job] does not have a department set, yet is a joinable occupation!")
			continue

		if (isnull(job.description))
			stack_trace("[job] does not have a description set, yet is a joinable occupation!")
			continue

		var/department_name = initial(department_type.department_name)
		if (isnull(departments[department_name]))
			var/datum/job/department_head_type = initial(department_type.department_head)

			departments[department_name] = list(
				"head" = department_head_type && initial(department_head_type.title),
				"color" = menu_department ? initial(menu_department.ui_color) : null,
			)

		jobs[job.title] = list(
			"description" = job.description,
			"department" = department_name,
			"role_menu_group" = menu_department ? department_name : null,
			"supervisors" = job.supervisors,
			"paycheck" = job.paycheck,
			"paycheck_department" = job.paycheck_department,
			"total_positions" = job.total_positions,
			"spawn_positions" = job.spawn_positions,
			"cyberpunk_role" = job.cyberpunk_serialize_role_data(),
			"outfit_items" = serialize_outfit_preview(job),
		)

	if(cyberpunk_uses_role_menu_groups())
		var/list/role_menu_groups = list()
		for(var/datum/job_department/department as anything in GLOB.latejoin_menu.get_role_menu_departments())
			if(departments[department.department_name])
				role_menu_groups += department.department_name
		data["role_menu_groups"] = role_menu_groups
	data["departments"] = departments
	data["jobs"] = jobs

	return data

/datum/preference_middleware/jobs/proc/serialize_outfit_preview(datum/job/job)
	var/list/outfit_items = list()
	var/datum/outfit/outfit_type = job.outfit
	if(!ispath(outfit_type, /datum/outfit))
		return outfit_items

	add_outfit_preview_item(outfit_items, "ID", outfit_type::id, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Uniform", outfit_type::uniform, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Suit", outfit_type::suit, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Suit storage", outfit_type::suit_store, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Back", outfit_type::back, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Belt", outfit_type::belt, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Ears", outfit_type::ears, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Glasses", outfit_type::glasses, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Gloves", outfit_type::gloves, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Head", outfit_type::head, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Mask", outfit_type::mask, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Neck", outfit_type::neck, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Shoes", outfit_type::shoes, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Left pocket", outfit_type::l_pocket, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Right pocket", outfit_type::r_pocket, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Left hand", outfit_type::l_hand, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Right hand", outfit_type::r_hand, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Accessory", outfit_type::accessory, "job outfit", TRUE)
	add_outfit_preview_item(outfit_items, "Survival box", outfit_type::box, "job outfit", TRUE)

	for(var/item_type in outfit_type::backpack_contents)
		add_outfit_preview_item(outfit_items, "Backpack", item_type, "backpack contents", FALSE, outfit_type::backpack_contents[item_type])
	for(var/item_type in outfit_type::belt_contents)
		add_outfit_preview_item(outfit_items, "Belt", item_type, "belt contents", FALSE, outfit_type::belt_contents[item_type])
	for(var/item_type in outfit_type::implants)
		add_outfit_preview_item(outfit_items, "Implant", item_type, "job implant", TRUE)
	for(var/item_type in outfit_type::skillchips)
		add_outfit_preview_item(outfit_items, "Skillchip", item_type, "job skillchip", TRUE)

	return outfit_items

/datum/preference_middleware/jobs/proc/add_outfit_preview_item(list/outfit_items, slot, item_type, source, guaranteed = TRUE, amount = 1)
	if(!ispath(item_type, /obj/item))
		return
	var/obj/item/item_path = item_type
	if(!isnum(amount) || amount < 1)
		amount = 1
	for(var/index in 1 to amount)
		outfit_items += list(list(
			"slot" = slot,
			"item_name" = item_path::name,
			"item_type" = "[item_type]",
			"icon" = item_path::icon_preview || item_path::icon,
			"icon_state" = item_path::icon_state_preview || item_path::icon_state,
			"source" = source,
			"guaranteed" = guaranteed,
			"warning" = guaranteed ? null : "Stored item; final placement depends on outfit/loadout equip logic.",
		))

/datum/preference_middleware/jobs/get_ui_data(mob/user)
	var/list/data = list()

	data["is_admin"] = is_admin(user.client)
	data["job_preferences"] = preferences.job_preferences
	var/list/newcomers = list()
	for(var/datum/job/job as anything in SSjob.joinable_occupations)
		var/state = preferences.get_character_role_newcomer_state(job)
		if(!state)
			continue
		var/active = preferences.is_character_role_newcomer(job)
		newcomers[job.title] = list(
			"active" = active,
			"state" = state,
			"minutes" = preferences.exp?[job.title] || 0,
			"title" = active ? job.get_cyberpunk_newcomer_title() : null,
		)
	data["character_role_newcomers"] = newcomers

	var/list/role_setups = list()
	var/datum/job/selected_job = role_preview_job ? SSjob.get_job(role_preview_job) : null
	if(selected_job?.cyberpunk_standalone_role)
		role_setups[selected_job.title] = serialize_character_role_setup(selected_job)
	data["character_role_setups"] = role_setups

	return data

/datum/preference_middleware/jobs/proc/get_role_setup(job_title)
	if(!preferences.character_role_setups[job_title])
		preferences.character_role_setups[job_title] = list()
	return preferences.character_role_setups[job_title]

/datum/preference_middleware/jobs/proc/prune_role_setup(job_title)
	var/list/setup = preferences.character_role_setups[job_title]
	if(!islist(setup))
		preferences.character_role_setups -= job_title
		return
	for(var/key in setup.Copy())
		if(islist(setup[key]) && !length(setup[key]))
			setup -= key
		else if(!setup[key])
			setup -= key
	if(!length(setup))
		preferences.character_role_setups -= job_title

/datum/preference_middleware/jobs/proc/set_role_newcomer(list/params, mob/user)
	var/datum/job/job = SSjob.get_job(params["job"])
	if(!job || !isnum(params["active"]) || preferences.get_character_role_newcomer_state(job) != "optional")
		return FALSE
	var/list/setup = get_role_setup(job.title)
	if(params["active"])
		setup -= "hide_newcomer"
	else
		setup["hide_newcomer"] = TRUE
	prune_role_setup(job.title)
	preferences.save_character()
	return TRUE

/datum/preference_middleware/jobs/proc/reset_role_allocation(list/params, mob/user)
	var/datum/job/job = SSjob.get_job(params["job"])
	if(!job?.cyberpunk_standalone_role)
		return FALSE
	var/list/setup = preferences.character_role_setups[job.title]
	if(!setup)
		return FALSE
	setup -= list("allocation", "perks", "skill_levels")
	prune_role_setup(job.title)
	preferences.save_character()
	return TRUE

/datum/preference_middleware/jobs/proc/save_role_allocation(datum/job/job, datum/mind/view)
	var/list/setup = get_role_setup(job.title)
	var/list/allocation = preferences.capture_character_role_allocation(view)
	allocation["baseline"] = preferences.get_character_role_baseline(job)
	setup["allocation"] = allocation
	setup -= list("perks", "skill_levels")
	preferences.save_character()

/datum/preference_middleware/jobs/proc/adjust_role_attribute(list/params, mob/user)
	var/datum/job/job = SSjob.get_job(params["job"])
	var/attribute_id = params["attribute"]
	var/delta = params["delta"]
	if(!job?.cyberpunk_standalone_role || !(attribute_id in ATTRIBUTE_ALL) || (delta != 1 && delta != -1))
		return FALSE
	var/datum/mind/cyberpunk_allocation_preview/view = preferences.build_character_role_view(job)
	var/value = view.get_attribute_base_value(attribute_id)
	var/changed = delta > 0 ? (view.level_points > 0 && value < preferences.cp13_setup_max()) : value > preferences.get_character_role_attribute_minimum(view, attribute_id)
	if(changed)
		view.set_attribute_value(attribute_id, value + delta)
		save_role_allocation(job, view)
	qdel(view)
	return changed

/datum/preference_middleware/jobs/proc/adjust_role_perk(list/params, mob/user)
	var/datum/job/job = SSjob.get_job(params["job"])
	var/skill_type = text2path(params["skill"])
	var/datum/skill/skill = GetSkillRef(skill_type)
	var/perk_index = params["perk_index"]
	var/delta = params["delta"]
	if(!job?.cyberpunk_standalone_role || !skill?.uses_perks() || !(skill.skill_kind in list(CHARACTER_SKILL_KIND_PHYSICAL, CHARACTER_SKILL_KIND_PROFESSIONAL)) || !isnum(perk_index) || (delta != 1 && delta != -1))
		return FALSE
	var/datum/mind/cyberpunk_allocation_preview/view = preferences.build_character_role_view(job)
	var/rank = view.get_character_perk_rank(skill_type, perk_index)
	var/changed = FALSE
	if(delta < 0 ? rank > 0 : (rank < skill.max_perk_rank && preferences.get_character_role_skill_attribute_room(view, skill, skill_type) > 0))
		changed = view.set_character_perk_rank(skill_type, perk_index, rank + delta)
	if(changed)
		save_role_allocation(job, view)
	qdel(view)
	return changed

/datum/preference_middleware/jobs/proc/adjust_role_skill_level(list/params, mob/user)
	var/datum/job/job = SSjob.get_job(params["job"])
	var/skill_type = text2path(params["skill"])
	var/datum/skill/skill = GetSkillRef(skill_type)
	var/delta = params["delta"]
	if(!job?.cyberpunk_standalone_role || skill?.skill_kind != CHARACTER_SKILL_KIND_WEAPON || (delta != 1 && delta != -1))
		return FALSE
	var/datum/mind/cyberpunk_allocation_preview/view = preferences.build_character_role_view(job)
	var/level = view.get_character_skill_level(skill_type)
	var/changed = FALSE
	if(delta < 0 ? level > 0 : (level < skill.max_character_level && preferences.get_character_role_skill_attribute_room(view, skill, skill_type) > 0))
		changed = view.set_character_skill_level(skill_type, level + delta)
	if(changed)
		save_role_allocation(job, view)
	qdel(view)
	return changed

/datum/preference_middleware/jobs/proc/set_role_custom_title(list/params, mob/user)
	var/datum/job/job = SSjob.get_job(params["job"])
	if(!job || !job.cyberpunk_allow_custom_title)
		return FALSE

	var/list/setup = get_role_setup(job.title)
	var/custom_title = preferences.sanitize_role_custom_title(params["title"])
	if(custom_title)
		setup["custom_title"] = custom_title
	else
		setup -= "custom_title"

	prune_role_setup(job.title)
	preferences.save_character()
	return TRUE

/datum/preference_middleware/jobs/proc/serialize_character_role_setup(datum/job/job)
	var/list/setup = preferences.character_role_setups[job.title]
	var/datum/mind/cyberpunk_allocation_preview/view = preferences.build_character_role_view(job)
	var/list/attributes = list()
	for(var/attribute_id in ATTRIBUTE_ALL)
		var/value = view.get_attribute_base_value(attribute_id)
		attributes[attribute_id] = list(
			"value" = value,
			"can_increase" = view.level_points > 0 && value < preferences.cp13_setup_max(),
			"can_decrease" = value > preferences.get_character_role_attribute_minimum(view, attribute_id),
		)

	var/list/skills = list()
	for(var/skill_type in GLOB.skill_types)
		var/datum/skill/skill = GetSkillRef(skill_type)
		if(!skill?.is_character_skill())
			continue
		var/level = view.get_character_skill_level(skill_type)
		var/has_attribute_room = preferences.get_character_role_skill_attribute_room(view, skill, skill_type) > 0
		var/list/perks = list()
		if(skill.uses_perks())
			for(var/perk_index in 1 to length(skill.perks))
				var/rank = view.get_character_perk_rank(skill_type, perk_index)
				perks["[perk_index]"] = list(
					"rank" = rank,
					"can_increase" = has_attribute_room && rank < skill.max_perk_rank && view.can_set_character_perk_rank(skill_type, perk_index, rank + 1),
					"can_decrease" = rank > 0 && view.can_set_character_perk_rank(skill_type, perk_index, rank - 1),
				)
		var/is_weapon = skill.skill_kind == CHARACTER_SKILL_KIND_WEAPON
		skills["[skill_type]"] = list(
			"level" = level,
			"spent_points" = view.get_character_skill_spent_points(skill_type),
			"reached_attribute_limit" = has_attribute_room ? null : view.get_attribute_base_value(skill.attribute_id),
			"perks" = perks,
			"can_increase" = is_weapon && has_attribute_room && view.weapon_skill_points > 0 && level < skill.max_character_level,
			"can_decrease" = is_weapon && level > 0,
			"editable" = TRUE,
		)

	var/list/result = list(
		"attributes" = attributes,
		"skills" = skills,
		"attribute_points" = view.level_points,
		"professional_skill_points" = view.professional_skill_points,
		"professional_skill_points_max" = PROFESSIONAL_SKILL_POINTS_DEFAULT + job.cyberpunk_role_professional_skill_points,
		"weapon_skill_points" = view.weapon_skill_points,
		"weapon_skill_points_max" = WEAPON_SKILL_POINTS_DEFAULT + job.cyberpunk_role_weapon_skill_points,
		"custom_title" = setup?["custom_title"],
		"can_rename" = job.cyberpunk_allow_custom_title,
		"has_allocation" = !!(setup?["allocation"] || setup?["perks"] || setup?["skill_levels"]),
	)
	qdel(view)
	return result

/datum/preference_middleware/jobs/get_ui_static_data(mob/user)
	var/list/data = list()

	var/list/required_job_playtime = get_required_job_playtime(user)
	if (!isnull(required_job_playtime))
		data += required_job_playtime

	var/list/job_bans = get_job_bans(user)
	if (job_bans.len)
		data["job_bans"] = job_bans

	return data.len > 0 ? data : null

/datum/preference_middleware/jobs/proc/get_required_job_playtime(mob/user)
	var/list/data = list()

	var/list/job_days_left = list()
	var/list/job_required_experience = list()

	for (var/datum/job/job as anything in SSjob.all_occupations)
		if (job.job_flags & JOB_LATEJOIN_ONLY)
			continue
		var/required_playtime_remaining = job.required_playtime_remaining(user.client)
		if (required_playtime_remaining)
			job_required_experience[job.title] = list(
				"experience_type" = job.get_exp_req_type(),
				"required_playtime" = required_playtime_remaining,
			)

			continue

		if (!job.player_old_enough(user.client))
			job_days_left[job.title] = job.available_in_days(user.client)

	if (job_days_left.len)
		data["job_days_left"] = job_days_left

	if (job_required_experience)
		data["job_required_experience"] = job_required_experience

	return data

/datum/preference_middleware/jobs/proc/get_job_bans(mob/user)
	var/list/data = list()

	for (var/datum/job/job as anything in SSjob.all_occupations)
		if (is_banned_from(user.client?.ckey, job.title))
			data += job.title

	return data
