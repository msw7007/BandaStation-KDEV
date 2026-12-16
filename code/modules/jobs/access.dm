/**
 * Returns TRUE if this mob has sufficient access to use this object
 *
 * * accessor - mob trying to access this object, !!CAN BE NULL!! because of telekiesis because we're in hell
 */
/atom/movable/var/cyberpunk_public_access = FALSE
/atom/movable/var/cyberpunk_requires_device_key = FALSE
GLOBAL_LIST_EMPTY(cyberpunk_role_device_targets)

/atom/movable/proc/allowed(mob/accessor)
	//check if it doesn't require any access at all, or the user is an Adminghost
	if(cyberpunk_public_access || check_access(null) || isAdminGhostAI(accessor))
		return TRUE
	if(isnull(accessor)) //likely a TK user, and we checked for free access above.
		return FALSE

	//If the mob has the simple_access component with the requried access, we let them in.
	var/attempted_access = SEND_SIGNAL(accessor, COMSIG_MOB_TRIED_ACCESS, src)
	if(attempted_access & ACCESS_ALLOWED)
		return TRUE
	if(attempted_access & ACCESS_DISALLOWED)
		return FALSE

	var/list/player_access = accessor.get_access()

	//now let's check access we got from the signal.
	if(check_cyberpunk_crypto_access(accessor))
		return TRUE
	if(!isliving(accessor) && check_access_list(player_access))
		return TRUE

	if(HAS_SILICON_ACCESS(accessor))
		if(!(accessor.has_faction(ROLE_SYNDICATE)))
			if((ACCESS_SYNDICATE in req_access) || (ACCESS_SYNDICATE_LEADER in req_access) || (ACCESS_SYNDICATE in req_one_access) || (ACCESS_SYNDICATE_LEADER in req_one_access))
				return FALSE
			if(onSyndieBase() && loc != accessor)
				return FALSE
		return TRUE //AI can do whatever it wants
	return FALSE

// Check if an item has access to this object
/atom/movable/proc/check_access(obj/item/I)
	if(cyberpunk_public_access)
		return TRUE
	if(has_cyberpunk_direct_crypto_requirements() && !I)
		return FALSE
	if(check_cyberpunk_crypto_item_access(I))
		return TRUE
	return check_access_list(I ? I.GetAccess() : null)

//CYBERPUNK BUILD - rebuild and delete before release
/atom/movable/proc/check_access_list(list/access_list)
	if(cyberpunk_requires_device_key || has_cyberpunk_direct_crypto_requirements())
		return FALSE
	if(!length(req_access) && !length(req_one_access))
		return TRUE

	if(!length(access_list) || !islist(access_list))
		return FALSE

	for(var/req in req_access)
		if(!(req in access_list)) //doesn't have this access
			return FALSE

	if(length(req_one_access))
		for(var/req in req_one_access)
			if(req in access_list) //has an access from the single access list
				return TRUE
		return FALSE
	return TRUE
//CYBERPUNK BUILD - rebuild and delete before release

/proc/get_cyberpunk_crypto_access_code(access_id)
	if(!access_id)
		return null
	return uppertext(copytext(md5("cyberpunk-access|[access_id]"), 1, 21))

/proc/create_cyberpunk_crypto_access_key(access_id)
	if(!access_id)
		return null
	if(SSid_access)
		var/datum/cyberpunk_crypto_key/bank_key = SSid_access.get_cyberpunk_crypto_access_key(access_id)
		if(bank_key)
			return bank_key
	return new /datum/cyberpunk_crypto_key("access: [access_id]", "station access", get_cyberpunk_crypto_access_code(access_id))

/proc/cyberpunk_corporation_access_id(corporation_id, access_level = null)
	switch(lowertext("[corporation_id]"))
		if("benn")
			return access_level ? "corp:benn:[lowertext("[access_level]")]" : "corp:benn"
		if("ryaznov")
			return access_level ? "corp:ryaznov:[lowertext("[access_level]")]" : "corp:ryaznov"
		if("starlight")
			return access_level ? "corp:starlight:[lowertext("[access_level]")]" : "corp:starlight"
		if("field_medical", "ho_shi", "blackrock_investigate")
			var/corp_id = lowertext("[corporation_id]")
			return access_level ? "corp:[corp_id]:[lowertext("[access_level]")]" : "corp:[corp_id]"
		if("government", "gov")
			return "city:council"
	return null

/proc/cyberpunk_corporation_role_accesses(corporation_id, role_level)
	var/basic_access = cyberpunk_corporation_access_id(corporation_id, "basic")
	var/agent_access = cyberpunk_corporation_access_id(corporation_id, "agent")
	var/specialist_access = cyberpunk_corporation_access_id(corporation_id, "specialist")
	var/head_access = cyberpunk_corporation_access_id(corporation_id, "head")
	switch(lowertext("[role_level]"))
		if("basic", "intern")
			return list(basic_access)
		if("agent")
			return list(basic_access, agent_access)
		if("specialist")
			return list(basic_access, specialist_access)
		if("head", "representative")
			return list(basic_access, agent_access, specialist_access, head_access)
	return list()

/proc/cyberpunk_corporate_access_corporation_id(access_id)
	switch(lowertext("[access_id]"))
		if("corp:benn", "corp:benn:basic", "corp:benn:agent", "corp:benn:specialist", "corp:benn:head")
			return "benn"
		if("corp:ryaznov", "corp:ryaznov:basic", "corp:ryaznov:agent", "corp:ryaznov:specialist", "corp:ryaznov:head")
			return "ryaznov"
		if("corp:starlight", "corp:starlight:basic", "corp:starlight:agent", "corp:starlight:specialist", "corp:starlight:head")
			return "starlight"
		if("corp:field_medical", "corp:field_medical:basic", "corp:field_medical:agent", "corp:field_medical:specialist", "corp:field_medical:head")
			return "field_medical"
		if("corp:ho_shi", "corp:ho_shi:basic", "corp:ho_shi:agent", "corp:ho_shi:specialist", "corp:ho_shi:head")
			return "ho_shi"
		if("corp:blackrock_investigate", "corp:blackrock_investigate:basic", "corp:blackrock_investigate:agent", "corp:blackrock_investigate:specialist", "corp:blackrock_investigate:head")
			return "blackrock_investigate"
	return null

/proc/cyberpunk_corporate_access_level(access_id)
	switch(lowertext("[access_id]"))
		if("corp:benn", "corp:ryaznov", "corp:starlight", "corp:field_medical", "corp:ho_shi", "corp:blackrock_investigate")
			return "legacy"
		if("corp:benn:basic", "corp:ryaznov:basic", "corp:starlight:basic", "corp:field_medical:basic", "corp:ho_shi:basic", "corp:blackrock_investigate:basic")
			return "basic"
		if("corp:benn:agent", "corp:ryaznov:agent", "corp:starlight:agent", "corp:field_medical:agent", "corp:ho_shi:agent", "corp:blackrock_investigate:agent")
			return "agent"
		if("corp:benn:specialist", "corp:ryaznov:specialist", "corp:starlight:specialist", "corp:field_medical:specialist", "corp:ho_shi:specialist", "corp:blackrock_investigate:specialist")
			return "specialist"
		if("corp:benn:head", "corp:ryaznov:head", "corp:starlight:head", "corp:field_medical:head", "corp:ho_shi:head", "corp:blackrock_investigate:head")
			return "head"
	return null

/proc/cyberpunk_is_corporate_access(access_id)
	return !!cyberpunk_corporate_access_corporation_id(access_id)

/proc/cyberpunk_named_accesses()
	return list(
		"corp:benn" = list("Benn legacy corporate access", "Benn"),
		"corp:benn:basic" = list("Benn basic access", "Benn Basic"),
		"corp:benn:agent" = list("Benn agent access", "Benn Agent"),
		"corp:benn:specialist" = list("Benn specialist access", "Benn Specialist"),
		"corp:benn:head" = list("Benn head access", "Benn Head"),
		"corp:ryaznov" = list("Ryaznov legacy corporate access", "Ryaznov"),
		"corp:ryaznov:basic" = list("Ryaznov basic access", "Ryaznov Basic"),
		"corp:ryaznov:agent" = list("Ryaznov agent access", "Ryaznov Agent"),
		"corp:ryaznov:specialist" = list("Ryaznov specialist access", "Ryaznov Specialist"),
		"corp:ryaznov:head" = list("Ryaznov head access", "Ryaznov Head"),
		"corp:starlight" = list("Starlight legacy corporate access", "Starlight"),
		"corp:starlight:basic" = list("Starlight basic access", "Starlight Basic"),
		"corp:starlight:agent" = list("Starlight agent access", "Starlight Agent"),
		"corp:starlight:specialist" = list("Starlight specialist access", "Starlight Specialist"),
		"corp:starlight:head" = list("Starlight head access", "Starlight Head"),
		"city:council" = list("City Council access", "Council"),
		"city:police" = list("Police access", "Police"),
		"corp:heads" = list("Corporate heads access", "Corporate Heads"),
		"government:all" = list("Government master access", "Government"),
	)

/atom/movable/proc/has_cyberpunk_direct_crypto_requirements()
	return length(cyberpunk_crypto_keys) > 0

/atom/movable/proc/check_cyberpunk_crypto_access(mob/accessor, required_right = "use", for_role_grant = FALSE, allow_bypass = TRUE)
	var/mob/living/living_accessor = accessor
	if(!istype(living_accessor))
		return FALSE
	var/obj/machinery/machine = src
	if(!for_role_grant && istype(machine) && machine.has_cyberpunk_employee_device_access(living_accessor, required_right))
		return TRUE
	if(allow_bypass && !for_role_grant && required_right == "use" && istype(machine) && machine.has_cyberpunk_crypto_bypass(living_accessor))
		return TRUE
	if(cyberpunk_requires_device_key && !for_role_grant)
		return has_cyberpunk_network_access(living_accessor, required_right)
	if(has_cyberpunk_direct_crypto_requirements())
		return has_cyberpunk_direct_crypto_key(living_accessor, required_right) || (!for_role_grant && has_cyberpunk_network_access(living_accessor, required_right))
	if(!length(req_access) && !length(req_one_access))
		return TRUE
	if(has_cyberpunk_direct_crypto_key(living_accessor, required_right))
		return TRUE

	for(var/req in req_access)
		if(!living_accessor.has_cyberpunk_crypto_access(req))
			return !for_role_grant && has_cyberpunk_network_access(living_accessor, required_right)

	if(length(req_one_access))
		for(var/req in req_one_access)
			if(living_accessor.has_cyberpunk_crypto_access(req))
				return TRUE
		return !for_role_grant && has_cyberpunk_network_access(living_accessor, required_right)
	return TRUE

/atom/movable/proc/check_cyberpunk_crypto_item_access(obj/item/item, for_role_grant = FALSE)
	if(!item)
		return FALSE
	if(cyberpunk_requires_device_key && !for_role_grant)
		return item.has_cyberpunk_crypto_key(get_cyberpunk_device_key(src), "use")
	if(!for_role_grant && length(item.cyberpunk_crypto_keys) && (has_cyberpunk_direct_crypto_requirements() || length(req_access) || length(req_one_access)))
		if(item.has_cyberpunk_crypto_key(get_cyberpunk_device_key(src), "use"))
			return TRUE
	if(has_cyberpunk_direct_crypto_requirements())
		return item_has_cyberpunk_direct_crypto_key(item)
	if(!length(req_access) && !length(req_one_access))
		return TRUE
	if(item_has_cyberpunk_direct_crypto_key(item))
		return TRUE

	for(var/req in req_access)
		if(!item.has_cyberpunk_crypto_access(req))
			return FALSE

	if(length(req_one_access))
		for(var/req in req_one_access)
			if(item.has_cyberpunk_crypto_access(req))
				return TRUE
		return FALSE
	return TRUE

/// Policy keys select the device groups issued with a role or a corporate appointment.
/mob/living/proc/grant_cyberpunk_role_keys(list/access_ids, card_only = FALSE)
	var/uses_neural_memory = !card_only && has_neural_implant()
	var/obj/item/card/id/id_card = get_idcard(FALSE) || get_cyberpunk_access_card()
	if(!uses_neural_memory && !id_card)
		return FALSE
	for(var/access_id in access_ids)
		var/datum/cyberpunk_crypto_key/access_key = create_cyberpunk_crypto_access_key(access_id)
		if(uses_neural_memory)
			remember_cyberpunk_crypto_key(access_key)
		else
			id_card.store_cyberpunk_crypto_key(access_key)
	for(var/datum/weakref/target_ref as anything in GLOB.cyberpunk_role_device_targets)
		var/obj/machinery/target = target_ref.resolve()
		if(!target)
			continue
		var/has_access = target.check_cyberpunk_crypto_item_access(id_card, for_role_grant = TRUE) || (uses_neural_memory && target.check_cyberpunk_crypto_access(src, for_role_grant = TRUE))
		if(!has_access)
			continue
		var/datum/cyberspace_cryptokey/device_key = get_cyberpunk_device_key(target)
		if(uses_neural_memory)
			remember_cyberpunk_crypto_key(device_key)
		else
			id_card.store_cyberpunk_crypto_key(device_key)
	return TRUE

/atom/movable/proc/has_cyberpunk_network_access(mob/living/user, required_right = "use")
	if(!user || (!length(user.get_cyberpunk_crypto_memory()) && !user.get_cyberpunk_access_card()))
		return FALSE
	var/datum/cyberspace_cryptokey/key = get_cyberpunk_device_key(src)
	return user.has_cyberpunk_crypto_key(key, required_right) || user.held_or_neck_card_has_cyberpunk_crypto_key(key, required_right)

/atom/movable/proc/has_cyberpunk_direct_crypto_key(mob/living/accessor, required_right = "use")
	if(!accessor)
		return FALSE
	for(var/datum/cyberpunk_crypto_key/key_datum as anything in cyberpunk_crypto_keys)
		if(accessor.has_cyberpunk_crypto_key(key_datum, required_right) || accessor.held_or_neck_card_has_cyberpunk_crypto_key(key_datum, required_right))
			return TRUE
	return FALSE

/atom/movable/proc/item_has_cyberpunk_direct_crypto_key(obj/item/item)
	if(!item)
		return FALSE
	for(var/datum/cyberpunk_crypto_key/key_datum as anything in cyberpunk_crypto_keys)
		if(item.has_cyberpunk_crypto_key(key_datum, "use"))
			return TRUE
	return FALSE

/mob/living/proc/has_cyberpunk_crypto_access(access_id)
	if(!access_id)
		return TRUE
	if(access_id != "government:all" && has_cyberpunk_crypto_exact_access("government:all"))
		return TRUE
	if(access_id != "corp:heads" && cyberpunk_is_corporate_access(access_id) && has_cyberpunk_crypto_exact_access("corp:heads"))
		return TRUE
	var/corporation_id = cyberpunk_corporate_access_corporation_id(access_id)
	var/access_level = cyberpunk_corporate_access_level(access_id)
	if(corporation_id)
		var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.cyberpunk_corporations[corporation_id]
		if(corporation?.has_technical_policy_access(src, access_level))
			return TRUE
	if(corporation_id && access_level != "head")
		if(has_cyberpunk_crypto_exact_access(cyberpunk_corporation_access_id(corporation_id, "head")))
			return TRUE
		if(access_level != "legacy" && has_cyberpunk_crypto_exact_access(cyberpunk_corporation_access_id(corporation_id)))
			return TRUE
	return has_cyberpunk_crypto_exact_access(access_id)

/mob/living/proc/has_cyberpunk_crypto_exact_access(access_id)
	if(!access_id)
		return TRUE
	var/datum/cyberpunk_crypto_key/access_key = create_cyberpunk_crypto_access_key(access_id)
	if(has_cyberpunk_crypto_key(access_key))
		return TRUE
	return held_or_neck_card_has_cyberpunk_crypto_key(access_key)

/obj/item/proc/has_cyberpunk_crypto_access(access_id)
	if(!access_id)
		return TRUE
	if(access_id != "government:all" && has_cyberpunk_crypto_exact_access("government:all"))
		return TRUE
	if(access_id != "corp:heads" && cyberpunk_is_corporate_access(access_id) && has_cyberpunk_crypto_exact_access("corp:heads"))
		return TRUE
	var/corporation_id = cyberpunk_corporate_access_corporation_id(access_id)
	var/access_level = cyberpunk_corporate_access_level(access_id)
	if(corporation_id && access_level != "head")
		if(has_cyberpunk_crypto_exact_access(cyberpunk_corporation_access_id(corporation_id, "head")))
			return TRUE
		if(access_level != "legacy" && has_cyberpunk_crypto_exact_access(cyberpunk_corporation_access_id(corporation_id)))
			return TRUE
	return has_cyberpunk_crypto_exact_access(access_id)

/obj/item/proc/has_cyberpunk_crypto_exact_access(access_id)
	if(!access_id)
		return TRUE
	var/datum/cyberpunk_crypto_key/access_key = create_cyberpunk_crypto_access_key(access_id)
	if(has_cyberpunk_crypto_key(access_key))
		return TRUE
	return access_id in GetAccess()

/obj/item/proc/store_cyberpunk_crypto_access(access_id)
	var/datum/cyberpunk_crypto_key/access_key = create_cyberpunk_crypto_access_key(access_id)
	if(!access_key)
		return FALSE
	return store_cyberpunk_crypto_key(access_key)

/obj/item/proc/remove_cyberpunk_crypto_access(access_id)
	var/datum/cyberpunk_crypto_key/access_key = create_cyberpunk_crypto_access_key(access_id)
	if(!access_key)
		return FALSE
	. = remove_cyberpunk_crypto_key(access_key)

/obj/item/proc/clear_cyberpunk_crypto_access_keys()
	for(var/datum/cyberpunk_crypto_key/key_datum as anything in cyberpunk_crypto_keys)
		if(key_datum.owner == "station access" && findtext(key_datum.name, "access: ") == 1)
			cyberpunk_crypto_keys -= key_datum

/obj/item/proc/has_any_cyberpunk_crypto_access(list/accesses)
	if(!length(accesses))
		return TRUE
	for(var/access_id in accesses)
		if(has_cyberpunk_crypto_access(access_id))
			return TRUE
	return FALSE

/mob/living/proc/has_any_cyberpunk_crypto_access(list/accesses)
	if(!length(accesses))
		return TRUE
	for(var/access_id in accesses)
		if(has_cyberpunk_crypto_access(access_id))
			return TRUE
	return FALSE

//CYBERPUNK BUILD - rebuild and delete before release
/obj/item/proc/GetAccess()
	return list()

/obj/item/proc/GetID()
	return null

/obj/item/proc/remove_id()
	return null

/obj/item/proc/insert_id()
	return FALSE
//CYBERPUNK BUILD - rebuild and delete before release
