/**
 * Attempts to perform a surgery with whatever tool is passed
 *
 * * src - the surgeon
 * * operating_on - the main thing being operated on, usually a mob, but can be a detached limb
 * * potential_tool - the tool being used for the operation (can be null / IMPLEMENT_HAND)
 * * intentionally_fail - if TRUE, forces the operation to fail (for testing purposes)
 *
 * Returns an ITEM_INTERACT_* flag
 */
/mob/living/proc/perform_surgery(atom/movable/operating_on, potential_tool = IMPLEMENT_HAND, intentionally_fail = FALSE, operating_zone = zone_selected)
	if(DOING_INTERACTION(src, (HAS_TRAIT(src, TRAIT_HIPPOCRATIC_OATH) ? operating_on : DOAFTER_SOURCE_SURGERY)))
		operating_on.balloon_alert(src, "операция уже проводится!")
		return ITEM_INTERACT_BLOCKING

	// allow cyborgs to use "hands"
	if(istype(potential_tool, /obj/item/borg/cyborghug))
		potential_tool = IMPLEMENT_HAND

	var/list/operations = get_available_operations(operating_on, potential_tool, operating_zone)

	// we failed to undertake any operations?
	if(!length(operations))
		if(!isitem(potential_tool))
			return NONE
		var/obj/item/realtool = potential_tool
		// try self-cauterization if applicable
		if(src == operating_on)
			var/manual_cauterization = try_manual_cauterize(realtool)
			if(manual_cauterization & ITEM_INTERACT_ANY_BLOCKER)
				return manual_cauterization
		// for surgical tools specifically, we have some special handling
		if(!(realtool.item_flags & SURGICAL_TOOL))
			return NONE
		// if the targeted limb isn't prepped for surgery, i suppose we can allow an attack
		var/obj/item/bodypart/operating = null
		if (isbodypart(operating_on))
			operating = operating_on
		else if (isliving(operating_on))
			var/mob/living/patient = operating_on
			operating = patient.get_bodypart(operating_zone)
		if(operating && !HAS_TRAIT(operating, TRAIT_READY_TO_OPERATE))
			return NONE
		// at this point we can be relatively sure they messed up so let's give a feedback message...
		if (isliving(operating_on))
			var/mob/living/patient = operating_on
			if(!patient.is_location_accessible(operating_zone, IGNORED_OPERATION_CLOTHING_SLOTS))
				patient.balloon_alert(src, "операционная зона перекрыта!")
			else if(!IS_LYING_OR_CANNOT_LIE(patient))
				patient.balloon_alert(src, "не лежит!")
			else
				patient.balloon_alert(src, "ничего не сделать с данным инструментом!")
		else
			operating.balloon_alert(src, "ничего не сделать с данным инструментом!")
		//  ...then, block attacking. prevents the surgeon from viciously stabbing the patient on a mistake
		return ITEM_INTERACT_BLOCKING

	if(!intentionally_fail && cyberpunk_uses_city_comms() && ishuman(src) && ishuman(operating_on))
		var/mob/living/carbon/human/surgeon = src
		if(surgeon.open_cp13_surgery_field(operating_on, potential_tool, operating_zone, operations))
			return ITEM_INTERACT_BLOCKING

	var/list/radial_operations = list()
	for(var/radial_slice in operations)
		radial_operations[radial_slice] = radial_slice // weird but makes it easier to index later

	sortTim(radial_operations, GLOBAL_PROC_REF(cmp_name_asc))

	var/picked = show_radial_menu(
		user = src,
		anchor = operating_on,
		choices = radial_operations,
		require_near = TRUE,
		autopick_single_option = TRUE,
		radius = 56,
		custom_check = CALLBACK(src, PROC_REF(surgery_check), potential_tool, operating_on),
	)
	if(isnull(picked))
		return ITEM_INTERACT_BLOCKING

	var/datum/surgery_operation/picked_op = operations[picked][1]
	var/atom/movable/operating = operations[picked][2]
	var/list/op_info = operations[picked][3]
	op_info[OPERATION_TARGET_ZONE] = operating_zone
	op_info[OPERATION_FORCE_FAIL] = intentionally_fail

	return picked_op.try_perform(operating, src, potential_tool, op_info)

/// Collect operations unlocked for this surgeon and patient.
/mob/living/proc/get_surgery_operation_catalog(atom/movable/operating_on)
	var/list/possible_operations = GLOB.operations.unlocked.Copy()
	// Signals can add hidden/special operation types to the list.
	SEND_SIGNAL(src, COMSIG_LIVING_OPERATING_ON, operating_on, possible_operations)
	SEND_SIGNAL(operating_on, COMSIG_ATOM_BEING_OPERATED_ON, src, possible_operations)
	return GLOB.operations.get_instances_from(possible_operations)

/**
 * Returns a list of all surgery operations the mob can currently perform on the target with the potential tool
 *
 * * src - the surgeon
 * * operating_on - the mob being operated on, or possibly a detached limb
 * * potential_tool - the tool being used for the operation (can be null / IMPLEMENT_HAND)
 * * operating_zone - the body zone being operated on
 *
 * Returns a list where the keys are radial menu slices and the values are lists of:
 * * [0] - the operation datum
 * * [1] - the atom being operated on
 * * [2] - a list of option-specific info
 */
/mob/living/proc/get_available_operations(atom/movable/operating_on, potential_tool = IMPLEMENT_HAND, operating_zone = zone_selected, list/catalog)
	if(isnull(catalog))
		catalog = get_surgery_operation_catalog(operating_on)
	var/list/operations = list()
	for(var/datum/surgery_operation/operation as anything in catalog)
		var/atom/movable/operate_on = operation.get_operation_target(operating_on, operating_zone)
		if(!operation.check_availability(isliving(operating_on) ? operating_on : null, operate_on, src, potential_tool, operating_zone))
			continue
		if(!operation.check_cyberpunk_availability(isliving(operating_on) ? operating_on : null, operate_on, src, potential_tool, operating_zone))
			continue
		var/potential_options = operation.get_radial_options(operate_on, potential_tool, operating_zone)
		if(!islist(potential_options))
			potential_options = list(potential_options)
		for(var/datum/radial_menu_choice/radial_slice as anything in potential_options)
			if(operations[radial_slice])
				stack_trace("Duplicate radial surgery option '[radial_slice.name]' detected for operation '[operation.type]'.")
				continue
			var/option_specific_info = potential_options[radial_slice] || list("[OPERATION_ACTION]" = "default")
			operations[radial_slice] = list(operation, operate_on, option_specific_info)

	return operations

/// Callback for checking if the surgery radial can be kept open
/mob/living/proc/surgery_check(obj/item/tool, atom/movable/operating_on)
	var/obj/item/holding = get_active_held_item()

	if(tool == IMPLEMENT_HAND)
		return isnull(holding) || istype(holding, /obj/item/borg/cyborghug) // still holding nothing (or "hands")

	if(QDELETED(holding))
		return FALSE // i dunno, a stack item? not our problem

	return tool == holding.get_proxy_attacker_for(operating_on, src) // tool (or its proxy) is still being held

/// src attempts to cauterize themselves to reset their surgery state. Basically a manual form of the real "close skin" operation
/mob/living/proc/try_manual_cauterize(obj/item/tool)
	var/cauterize_zone = deprecise_zone(zone_selected)
	var/obj/item/bodypart/limb = get_bodypart(cauterize_zone)
	if(!manual_cauterize_check(tool, limb))
		return NONE
	if(DOING_INTERACTION_WITH_TARGET(src, src))
		return ITEM_INTERACT_BLOCKING

	visible_message(
		span_notice("[declent_ru(NOMINATIVE)] пытается закрыть [ru_p_theirs()] [limb.ru_plaintext_zone[PREPOSITIONAL]] с помощью [tool.declent_ru(GENITIVE)]..."),
		span_notice("Вы пытаетесь закрыть свою [limb.ru_plaintext_zone[PREPOSITIONAL]] с помощью [tool.declent_ru(GENITIVE)]..."),
		span_hear("Вы слышите [tool?.get_temperature() ? "шипение" : "шуршание"]"),
		vision_distance = 5,
		visible_message_flags = ALWAYS_SHOW_SELF_MESSAGE,
	)
	playsound(src, istype(tool, /obj/item/stack/medical/suture) ? SFX_SUTURE_BEGIN : 'sound/items/handling/surgery/cautery1.ogg', 50, TRUE)
	if(!do_after(
		user = src,
		delay = /datum/surgery_operation/limb/close_skin::time * 2 * tool.toolspeed,
		target = src,
		extra_checks = CALLBACK(src, PROC_REF(manual_cauterize_check), tool, limb),
	))
		return ITEM_INTERACT_BLOCKING

	visible_message(
		span_notice("[declent_ru(NOMINATIVE)] закрывает [ru_p_theirs()] [limb.ru_plaintext_zone[ACCUSATIVE]] с помощью [tool.declent_ru(GENITIVE)]."),
		span_notice("Вы закрываете свою [limb.ru_plaintext_zone[ACCUSATIVE]] с помощью [tool.declent_ru(GENITIVE)]."),
		span_hear("Вы слышите [tool?.get_temperature() ? "шипение" : "шуршание"]"),
		vision_distance = 5,
		visible_message_flags = ALWAYS_SHOW_SELF_MESSAGE,
	)
	playsound(src, istype(tool, /obj/item/stack/medical/suture) ? SFX_SUTURE_END : 'sound/items/handling/surgery/cautery2.ogg', 50, TRUE)
	limb.remove_surgical_state(ALL_SURGERY_STATES_UNSET_ON_CLOSE)
	if(istype(tool, /obj/item/stack/medical/suture))
		var/obj/item/stack/medical/suture/suture_tool = tool
		suture_tool.use(1)
	else
		limb.receive_damage(burn = 5, wound_bonus = CANT_WOUND, damage_source = tool)
	return ITEM_INTERACT_SUCCESS

/// Callback for checking if the cauterization do-after can continue
/mob/living/proc/manual_cauterize_check(obj/item/tool, obj/item/bodypart/limb)
	PRIVATE_PROC(TRUE)

	if(QDELETED(limb) || limb.owner != src)
		return FALSE

	if(QDELETED(tool))
		return FALSE
	else if(istype(tool, /obj/item/stack/medical/suture))
		var/obj/item/stack/medical/suture/suture_tool = tool
		if(suture_tool.amount <= 0)
			return FALSE
	else if(tool.tool_behaviour != TOOL_CAUTERY)
		if(tool.get_temperature() <= FIRE_MINIMUM_TEMPERATURE_TO_EXIST)
			return FALSE

	// we need to have a surgery state worth closing
	var/states_to_check = ALL_SURGERY_STATES_UNSET_ON_CLOSE
	if(!LIMB_HAS_BONES(limb))
		states_to_check &= ~BONELESS_SURGERY_STATES
	if(!LIMB_HAS_VESSELS(limb))
		states_to_check &= ~VESSELLESS_SURGERY_STATES
	if(!LIMB_HAS_SKIN(limb))
		states_to_check &= ~SKINLESS_SURGERY_STATES
	if(!states_to_check || !LIMB_HAS_ANY_SURGERY_STATE(limb, states_to_check))
		return FALSE

	// skin has to be open or cut to do anything (we can't have a negative state without also having skin open anyways)
	if(!LIMB_HAS_ANY_SURGERY_STATE(limb, ALL_SURGERY_SKIN_STATES))
		return FALSE

	return TRUE

/// Debug proc to print all surgeries available to whoever called the proc
/mob/living/proc/debug_get_all_available_surgeries()
	var/mob/living/surgeon = usr
	if(!isliving(surgeon))
		return

	var/list/operations = surgeon.get_available_operations(src, surgeon.get_active_held_item())
	if(!length(operations))
		to_chat(surgeon, boxed_message(span_info("Нет доступных операций.")))
		return

	var/list/operations_info = list()
	for(var/radial_slice in operations)
		var/datum/surgery_operation/operation = operations[radial_slice][1]
		var/atom/movable/operating_on = operations[radial_slice][2]
		operations_info += "[radial_slice]: [operation.name] on [operating_on]"

	to_chat(surgeon, boxed_message(span_info("Доступные операции:<br><hr>[jointext(operations_info, "<br>")]")))

/// Takes a target zone and returns a list of readable surgery states for that zone.
/// Example output may be list("Skin is cut", "Blood vessels are unclamped", "Bone is sawed")
/mob/living/proc/get_surgery_state_as_list(target_zone)
	var/list/state = list()
	if(has_limbs)
		var/obj/item/bodypart/part = get_bodypart(target_zone)
		if(isnull(part))
			return list("Часть тела отсуствует")

		if(HAS_TRAIT(part, TRAIT_READY_TO_OPERATE))
			state += "Готов к операции"
		if(!is_location_accessible(target_zone, IGNORED_OPERATION_CLOTHING_SLOTS))
			state += "Часть тела закрыта одеждой"

		var/part_state = part?.surgery_state || NONE

		if(!LIMB_HAS_BONES(part))
			part_state &= ~BONELESS_SURGERY_STATES
			state += "В части тела отсутствуют кости (считается [jointext(bitfield_to_list(BONELESS_SURGERY_STATES, SURGERY_STATE_READABLE), ", ")])"
		if(!LIMB_HAS_VESSELS(part))
			part_state &= ~VESSELLESS_SURGERY_STATES
			state += "В части тела отсутствуют кровеносные сосуды (считается [jointext(bitfield_to_list(VESSELLESS_SURGERY_STATES, SURGERY_STATE_READABLE), ", ")])"
		if(!LIMB_HAS_SKIN(part))
			part_state &= ~SKINLESS_SURGERY_STATES
			state += "На части тела отсутствует кожа (считается [jointext(bitfield_to_list(SKINLESS_SURGERY_STATES, SURGERY_STATE_READABLE), ", ")])"

		state += bitfield_to_list(part_state, SURGERY_STATE_READABLE)

	else
		if(HAS_TRAIT(src, TRAIT_READY_TO_OPERATE))
			state += "Готов к операции"

		var/datum/status_effect/basic_surgery_state/state_holder = has_status_effect(__IMPLIED_TYPE__)
		state += bitfield_to_list(state_holder?.surgery_state, SURGERY_STATE_READABLE)

	return state

/**
 * Adds a speed modifier to this mob
 *
 * * id - id of the modifier, string
 * * amount - the multiplier to apply to surgery speed.
 * This is multiplicative with other modifiers.
 * * duration - how long the modifier should last in deciseconds.
 * If null, it will be permanent until removed.
 */
/mob/living/proc/add_surgery_speed_mod(id, amount, duration)
	ASSERT(!isnull(id), "Surgery speed mod ID cannot be null")
	ASSERT(isnum(amount), "Surgery speed mod amount must be a number")
	ASSERT(isnum(duration) || isnull(duration), "Surgery speed mod duration must be a number or null")

	var/existing = LAZYACCESS(mob_surgery_speed_mods, id)
	if(existing == amount)
		return

	if(isnum(existing))
		if(amount > 1 && existing > 1)
			// both are speed decreases, take the better one
			LAZYSET(mob_surgery_speed_mods, id, max(amount, existing))
		else if(amount < 1 && existing < 1)
			// both are speed increases, take the better one
			LAZYSET(mob_surgery_speed_mods, id, min(amount, existing))
		else
			// one of each, just multiply them
			LAZYSET(mob_surgery_speed_mods, id, amount * existing)
	else
		LAZYSET(mob_surgery_speed_mods, id, amount)

	if(isnum(duration))
		addtimer(CALLBACK(src, PROC_REF(remove_surgery_speed_mod), id), duration, TIMER_DELETE_ME|TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)

/**
 * Removes a speed modifier from this mob
 *
 * * id - id of the modifier to remove, string
 */
/mob/living/proc/remove_surgery_speed_mod(id)
	LAZYREMOVE(mob_surgery_speed_mods, id)

GLOBAL_DATUM_INIT(operations, /datum/operation_holder, new)

/// Singleton containing all surgery operation, as well as some helpers for organizing them
/datum/operation_holder
	/// All operation singletons, indexed by typepath
	/// It is recommended to use get_instances_from() where possible, rather than accessing this directly
	var/list/operations_by_typepath
	/// All operation typepaths which are unlocked by default, indexed by typepath
	var/list/unlocked
	/// All operation typepaths which are locked by something, indexed by typepath
	var/list/locked

/datum/operation_holder/New()
	. = ..()
	operations_by_typepath = list()
	unlocked = list()
	locked = list()

	for(var/operation_type in valid_subtypesof(/datum/surgery_operation))
		var/datum/surgery_operation/operation = new operation_type()
		if(isnull(operation.name))
			stack_trace("Surgery operation '[operation_type]' is missing a name!")

		operations_by_typepath[operation_type] = operation
		if(operation.operation_flags & OPERATION_LOCKED)
			locked += operation_type
		else
			unlocked += operation_type

/// Takes in a list of operation typepaths and returns their singleton instances. Optionally can filter out replaced surgeries and by certain operation flags.
/datum/operation_holder/proc/get_instances_from(list/typepaths, filter_replaced = TRUE)
	var/list/result = list()
	for(var/datum/surgery_operation/operation_type as anything in typepaths)
		var/datum/surgery_operation/operation = operations_by_typepath[operation_type]
		if(isnull(operation))
			continue
		if(filter_replaced && is_replaced(operation, typepaths))
			continue
		result += operation
	return result

/// Check if the passed operation has been replaced by a typepath in the provided operation pool
/datum/operation_holder/proc/is_replaced(datum/surgery_operation/operation, list/operation_pool)
	if(isnull(operation.replaced_by) || !length(operation_pool))
		return FALSE
	if(operation.replaced_by == operation.type)
		return FALSE
	if(operation.replaced_by in operation_pool)
		return TRUE
	// recursively check if the operation that replaces us is itself replaced
	var/datum/surgery_operation/next_highest_operation = operations_by_typepath[operation.replaced_by]
	if(isnull(next_highest_operation))
		return FALSE
	return is_replaced(next_highest_operation, operation_pool)

/**
 * ## Surgery operation datum
 *
 * A singleton datum which represents a surgical operation that can be performed on a mob.
 *
 * Surgery operations can be something simple, like moving between surgery states (tend wounds, clamp vessels),
 * or more complex, like outright replacing limbs or organs. As such the datum is very flexible.
 *
 * At most basic, you must implement the vars:
 * * - [name][/datum/surgery_operation/var/name]
 * * - [desc][/datum/surgery_operation/var/desc]
 * * - [implements][/datum/surgery_operation/var/implements]
 * And the procs:
 * * - [on success][/datum/surgery_operation/proc/on_success] - put the effects of the operation here
 * Other noteworthy vars and procs you probably want to implement or override:
 * * - [operation flags][/datum/surgery_operation/var/operation_flags] - flags modifying the behavior of the operation
 * * - [required surgery state][/datum/surgery_operation/var/all_surgery_states_required] - target must have ALL of these states to be eligible for the operation
 * * - [blocked surgery state][/datum/surgery_operation/var/any_surgery_states_blocked] - target must NOT have ANY these states to be eligible for the operation
 * * - [state check][/datum/surgery_operation/proc/state_check] - extra checks for if the operating target is valid
 * * - [get default radial image][/datum/surgery_operation/proc/get_default_radial_image] - what icon to use for this operation on the radial menu
 *
 * It's recommended to work off of [/datum/surgery_operation/limb] or [/datum/surgery_operation/organ]
 * as they implement a lot of common functionality for targeting limbs or organs for you.
 *
 * See also [/datum/surgery_operation/basic], which is a bit more complex to use
 * but allows for operations to target any mob type, rather than only those with limbs or organs.
 */
/datum/surgery_operation
	abstract_type = /datum/surgery_operation
	/// Required - Name of the operation, keep it short and format it like an action - "amputate limb", "remove organ"
	/// Don't capitalize it, it will be capitalized automatically where necessary.
	var/name
	/// Required - Description of the operation, keep it short and format it like an action - "Amputate a patient's limb.", "Remove a patient's organ.".
	// Use "a patient" instead of "the patient" to keep it generic.
	var/desc

	/// Optional - the name of the operation shown in RND consoles and the operating computer.
	/// You can get fancier here, givin an official surgery name ("Lobectomy") or rephrase it to be more descriptive ("Brain Lobectomy").
	/// Capitalize it as necessary.
	var/rnd_name
	/// Optional - the description of the operation shown in RND consoles and the operating computer.
	/// Here is where you may want to provide more information on why an operation is done ("Fixes a broken liver") or special requirements ("Requires Synthflesh").
	/// Use "the patient" instead of "a patient" to keep it specific.
	var/rnd_desc

	/**
	 * What tool(s) can be used to perform this operation?
	 *
	 * Assoc list of item typepath, TOOL_X, or IMPLEMENT_HAND to a multiplier for how effective that tool is at performing the operation.
	 * For example, list(TOOL_SCALPEL = 2, TOOL_SAW = 0.5) means that you can use a scalpel to operate, and it will double the time the operation takes.
	 * Likewise using a saw will halve the time it takes. If a tool is not listed, it cannot be used for this operation.
	 *
	 * Order matters! If a tool matches multiple entries, the first one will always be used.
	 * For example, if you have list(TOOL_SCREWDRIVER = 2, /obj/item/screwdriver = 1), and use a screwdriver
	 * it will use the TOOL_SCREWDRIVER modifier, making your operation 2x slower, even though the latter entry would have been faster.
	 *
	 * For this, it is handy to keep in mind SURGERY_MODIFIER_FAILURE_THRESHOLD.
	 * While speeds are soft capped and cannot be reduced beyond this point, larger modifiers still increase failure chances.
	 *
	 * Lastly, while most operations have its main tool with a 1x modifier (representing the "intended" tool),
	 * some will have its main tool's multiplier above or below 1x to represent an innately easier or harder operation
	 */
	var/list/implements
	/// Base time to perform this operation
	var/time = 1 SECONDS
	/// Cyberpunk surgery skill severity: 1 basic, 2 advanced, 3 rare/disk-grade.
	var/cyberpunk_step_severity = SURGERY_STEP_SEVERITY_BASIC

	/// Flags modifying the behavior of this operation
	var/operation_flags = NONE

	/// Charge this stamina once a cycle completes, instead of charging during its progress bar.
	var/stamina_cost_on_completion = 0

	/// The target must have ALL of these surgery states for the operation to be available
	var/all_surgery_states_required = NONE
	/// The target must have ANY of these surgery states for the operation to be available
	var/any_surgery_states_required = NONE
	/// The target must NOT have ANY of these surgery states for the operation to be available
	var/any_surgery_states_blocked = NONE

	/// Typepath of a surgical operation that supersedes this one
	/// If this operation and the replaced_by operation are both available, only the replaced_by one will be usable
	var/datum/surgery_operation/replaced_by

	/// SFX played before the do-after begins
	/// Can be a sound path or an assoc list of item typepath to sound path to make different sounds for different tools
	var/preop_sound
	/// SFX played on success, after the do-after
	/// Can be a sound path or an assoc list of item typepath to sound path to make different sounds for different tools
	var/success_sound
	/// SFX played on failure, after the do-after
	/// Can be a sound path or an assoc list of item typepath to sound path to make different sounds for different tools
	var/failure_sound

	/// The default radial menu choice for this operation, lazily created on first use
	/// Some subtypes won't have this set as they provide their own options
	VAR_PRIVATE/datum/radial_menu_choice/main_option

	/// Which mood event to give the patient when surgery is starting while they're conscious.
	/// This should be permanent/not have a timer until the surgery either succeeds or fails, as those states will immediately replace it.
	/// Mostly just flavor text.
	var/datum/mood_event/surgery/surgery_started_mood_event = /datum/mood_event/surgery
	/// Which mood event to give the conscious patient when surgery succeeds.
	/// Lasts far shorter than if it failed.
	var/datum/mood_event/surgery/surgery_success_mood_event = /datum/mood_event/surgery/success
	/// Which mood event to give the consious patient when surgery fails.
	/// Lasts muuuuuch longer.
	var/datum/mood_event/surgery/surgery_failure_mood_event = /datum/mood_event/surgery/failure

/**
 * Checks to see if this operation can be performed
 * This is the main entry point for checking availability
 */
/datum/surgery_operation/proc/check_availability(mob/living/patient, atom/movable/operating_on, mob/living/surgeon, tool, operated_zone)
	SHOULD_NOT_OVERRIDE(TRUE)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_BE_PURE(TRUE)

	if(isnull(operating_on))
		return FALSE

	if(get_tool_quality(tool) <= 0)
		return FALSE

	if(!is_available(operating_on, operated_zone))
		return FALSE

	if(isnull(patient))
		if(operation_flags & OPERATION_NO_PATIENT_REQUIRED)
			return snowflake_check_availability(operating_on, surgeon, tool, operated_zone)
		return FALSE

	if(!(operation_flags & OPERATION_STANDING_ALLOWED) && !IS_LYING_OR_CANNOT_LIE(patient))
		return FALSE

	return snowflake_check_availability(operating_on, surgeon, tool, operated_zone)

/**
 * Non-pure availability checks for cyberpunk skill gates.
 */
/datum/surgery_operation/proc/check_cyberpunk_availability(mob/living/patient, atom/movable/operating_on, mob/living/surgeon, tool, operated_zone)
	SHOULD_NOT_SLEEP(TRUE)

	if(!(operation_flags & OPERATION_SELF_OPERABLE) && patient == surgeon && !HAS_TRAIT(surgeon, TRAIT_SELF_SURGERY))
		return surgeon?.get_cyberpunk_self_surgery_success_chance(src) > 0

	return TRUE

/**
 * Snowflake checks for surgeries which need many interconnected conditions to be met
 */
/datum/surgery_operation/proc/snowflake_check_availability(atom/movable/operating_on, mob/living/surgeon, tool, operated_zone)
	PROTECTED_PROC(TRUE)
	return TRUE

/**
 * Returns the quality of the passed tool for this operation
 * Quality directly affects the time taken to perform the operation
 *
 * 0 = unusable
 * 1 = standard quality
 */
/datum/surgery_operation/proc/get_tool_quality(tool = IMPLEMENT_HAND)
	PROTECTED_PROC(TRUE)
	if(!length(implements))
		return 1
	if(!isitem(tool))
		return implements[tool]
	if(!tool_check(tool))
		return 0

	var/obj/item/realtool = tool
	return (realtool.toolspeed) * (implements[realtool.tool_behaviour] || is_type_in_list(realtool, implements, zebra = TRUE) || 0)

/**
 * Return a radial slice, a list of radial slices, or an assoc list of radial slice to operation info
 *
 * By default it returns a single option with the operation name and description,
 * but you can override this proc to return multiple options for one operation, like selecting which organ to operate on.
 */
/datum/surgery_operation/proc/get_radial_options(atom/movable/operating_on, obj/item/tool, operating_zone)
	if(!main_option)
		main_option = new()
		main_option.image = get_default_radial_image()
		main_option.name = name
		main_option.info = desc

	return main_option

/**
 * Checks to see if this operation can be performed on the provided target
 */
/datum/surgery_operation/proc/is_available(atom/movable/operating_on, operated_zone)
	PROTECTED_PROC(TRUE)
	SHOULD_CALL_PARENT(TRUE)

	if(all_surgery_states_required && !has_surgery_state(operating_on, all_surgery_states_required))
		return FALSE

	if(any_surgery_states_required && !has_any_surgery_state(operating_on, any_surgery_states_required))
		return FALSE

	if(any_surgery_states_blocked && has_any_surgery_state(operating_on, any_surgery_states_blocked))
		return FALSE

	var/mob/living/patient = get_patient(operating_on)
	if(isnull(patient))
		if (!(operation_flags & OPERATION_NO_PATIENT_REQUIRED))
			return FALSE
		return state_check(operating_on)

	if(!state_check(operating_on))
		return FALSE

	if(!(operation_flags & OPERATION_IGNORE_CLOTHES) && !patient.is_location_accessible(operated_zone, IGNORED_OPERATION_CLOTHING_SLOTS))
		return FALSE

	return TRUE

/// Check if the movable being operated on has all the passed surgery states
/datum/surgery_operation/proc/has_surgery_state(atom/movable/operating_on, state)
	PROTECTED_PROC(TRUE)
	return FALSE

/// Check if the movable being operated on has any of the passed surgery states
/datum/surgery_operation/proc/has_any_surgery_state(atom/movable/operating_on, state)
	PROTECTED_PROC(TRUE)
	return FALSE

/**
 * Any operation specific state checks, such as checking for traits or more complex state requirements
 */
/datum/surgery_operation/proc/state_check(atom/movable/operating_on)
	PROTECTED_PROC(TRUE)
	return TRUE

/**
 * Checks to see if the provided tool is valid for this operation
 * You can override this to add more specific checks, such as checking sharpness
 */
/datum/surgery_operation/proc/tool_check(obj/item/tool)
	PROTECTED_PROC(TRUE)
	return TRUE

/**
 * Returns the name of whatever tool is recommended for this operation, such as "hemostat"
 */
/datum/surgery_operation/proc/get_recommended_tool()
	if(!length(implements))
		return null
	var/recommendation = implements[1]
	if(istext(recommendation))
		return recommendation // handles tools or IMPLEMENT_HAND
	if(recommendation == /obj/item)
		return get_any_tool()
	if(ispath(recommendation, /obj/item))
		var/obj/item/tool = recommendation
		return tool::name
	return null

/**
 * For surgery operations that can be performed with any item, this explains what kind of item is needed
 */
/datum/surgery_operation/proc/get_any_tool()
	return "Любой предмет"

/**
 * Return a list of lists of strings indicating the various requirements for this operation
 */
/datum/surgery_operation/proc/get_requirements()
	SHOULD_NOT_OVERRIDE(TRUE)
	return list(
		all_required_strings(),
		any_required_strings(),
		any_optional_strings(),
		all_blocked_strings(),
	)

/// Returns a list of strings indicating requirements for this operation
/// "All requirements" are formatted as "All of the following must be true:"
/datum/surgery_operation/proc/all_required_strings()
	SHOULD_CALL_PARENT(TRUE)
	. = bitfield_to_list(all_surgery_states_required, SURGERY_STATE_GUIDES("требуется"))
	if(!(operation_flags & OPERATION_STANDING_ALLOWED))
		. += "пациент должен лежать"

/// Returns a list of strings indicating any of the requirements for this operation
/// "Any requirements" are formatted as "At least one of the following must be true:"
/datum/surgery_operation/proc/any_required_strings()
	SHOULD_CALL_PARENT(TRUE)
	. = list()
	// grouped states are filtered down to make it more readable
	var/parsed_any_flags = any_surgery_states_required
	if((parsed_any_flags & ALL_SURGERY_BONE_STATES) == ALL_SURGERY_BONE_STATES)
		parsed_any_flags &= ~ALL_SURGERY_BONE_STATES
		. += "кость должна быть распилена или просверлена"
	if((parsed_any_flags & ALL_SURGERY_SKIN_STATES) == ALL_SURGERY_SKIN_STATES)
		parsed_any_flags &= ~ALL_SURGERY_SKIN_STATES
		. += "кожа должна быть разрезана или вскрыта"
	if((parsed_any_flags & ALL_SURGERY_VESSEL_STATES) == ALL_SURGERY_VESSEL_STATES)
		parsed_any_flags &= ~ALL_SURGERY_VESSEL_STATES
		. += "кровеносные сосуды должны быть зажаты или разжаты" // weird phrasing but whatever

	. += bitfield_to_list(parsed_any_flags, SURGERY_STATE_GUIDES("требуется"))

/// Returns a list of strings indicating optional conditions for this operation
/// "Optional conditions" are formatted as "Additionally, any of the following may be true:"
/datum/surgery_operation/proc/any_optional_strings()
	SHOULD_CALL_PARENT(TRUE)
	. = list()
	if(operation_flags & OPERATION_SELF_OPERABLE)
		. += "хирург может сделать это самостоятельно"

/// Returns a list of strings indicating blocked states for this operation
/// "Blocked requirements" are formatted as "However, none of the following may be true:"
/datum/surgery_operation/proc/all_blocked_strings()
	SHOULD_CALL_PARENT(TRUE)
	. = list()
	// grouped states are filtered down to make it more readable
	var/parsed_blocked_flags = any_surgery_states_blocked
	if((parsed_blocked_flags & ALL_SURGERY_BONE_STATES) == ALL_SURGERY_BONE_STATES)
		parsed_blocked_flags &= ~ALL_SURGERY_BONE_STATES
		. += "кость должна быть целой"
	if((parsed_blocked_flags & ALL_SURGERY_SKIN_STATES) == ALL_SURGERY_SKIN_STATES)
		parsed_blocked_flags &= ~ALL_SURGERY_SKIN_STATES
		. += "кожа должна быть целой"
	if((parsed_blocked_flags & ALL_SURGERY_VESSEL_STATES) == ALL_SURGERY_VESSEL_STATES)
		parsed_blocked_flags &= ~ALL_SURGERY_VESSEL_STATES
		. += "кровеносные сосуды должны быть целы"

	. += bitfield_to_list(parsed_blocked_flags, SURGERY_STATE_GUIDES("не требуется"))
	if(!(operation_flags & OPERATION_IGNORE_CLOTHES))
		. += "рабочая область не должна быть закрыта одеждой"

/**
 * Returns what icon this surgery uses by default on the radial wheel if it does not implement its own radial options
 *
 * Also used when generating icons for the wiki
 */
/datum/surgery_operation/proc/get_default_radial_image()
	return image(icon = 'icons/effects/random_spawners.dmi', icon_state = "questionmark")

/// Helper to get a generic limb radial image based on body zone
/datum/surgery_operation/proc/get_generic_limb_radial_image(body_zone)
	SHOULD_NOT_OVERRIDE(TRUE)
	PROTECTED_PROC(TRUE)

	if(body_zone == BODY_ZONE_HEAD || body_zone == BODY_ZONE_CHEST || body_zone == BODY_ZONE_PRECISE_EYES || body_zone == BODY_ZONE_PRECISE_MOUTH)
		return image(icon = 'icons/obj/medical/surgery_ui.dmi', icon_state = "surgery_[body_zone]")
	if(body_zone == BODY_ZONE_L_ARM || body_zone == BODY_ZONE_R_ARM)
		return image(icon = 'icons/obj/medical/surgery_ui.dmi', icon_state = "surgery_arms")
	if(body_zone == BODY_ZONE_L_LEG || body_zone == BODY_ZONE_R_LEG)
		return image(icon = 'icons/obj/medical/surgery_ui.dmi', icon_state = "surgery_legs")
	return get_default_radial_image()

/**
 * Helper for constructing overlays to apply to a radial image
 *
 * Input can be
 * * - An atom typepath
 * * - An atom instance
 * * - Another image
 *
 * Returns a list of images
 */
/datum/surgery_operation/proc/add_radial_overlays(list/overlay_icons)
	SHOULD_NOT_OVERRIDE(TRUE)
	PROTECTED_PROC(TRUE)

	if(!islist(overlay_icons))
		overlay_icons = list(overlay_icons)

	var/list/created_list = list()
	for(var/input in overlay_icons)
		var/image/created = isimage(input) ? input : image(input)
		created.layer = FLOAT_LAYER
		created.plane = FLOAT_PLANE
		created.pixel_w = 0
		created.pixel_x = 0
		created.pixel_y = 0
		created.pixel_z = 0
		created_list += created

	return created_list


/**
 * Collates all time modifiers for this operation and returns the final modifier
 */
/datum/surgery_operation/proc/get_time_modifiers(atom/movable/operating_on, mob/living/surgeon, tool)
	PROTECTED_PROC(TRUE)
	var/total_mod = 1.0
	total_mod *= get_tool_quality(tool) || 1.0
	// Ignore alllll the penalties (but also all the bonuses)
	if(!HAS_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS))
		var/mob/living/patient = get_patient(operating_on)
		total_mod *= get_surgeon_surgery_speed_mod(patient, surgeon, tool)
		if(!isnull(patient)) // Some surgeries can lack patients
			total_mod *= get_location_modifier(get_turf(patient), patient, surgeon, tool)
			total_mod *= get_mob_surgery_speed_mod(patient, surgeon, tool)
		// Using TRAIT_SELF_SURGERY on a surgery which doesn't normally allow self surgery imparts a penalty
		if(operating_on == surgeon && HAS_TRAIT(surgeon, TRAIT_SELF_SURGERY) && !(operation_flags & OPERATION_SELF_OPERABLE))
			total_mod *= 1.5
	return round(total_mod, 0.01)

/// Returns a time modifier based on the mob's status
/datum/surgery_operation/proc/get_mob_surgery_speed_mod(mob/living/patient, mob/living/surgeon, tool)
	PROTECTED_PROC(TRUE)
	var/basemod = 1.0
	for(var/mod_id, mod_amt in patient.mob_surgery_speed_mods)
		basemod *= mod_amt
	if(HAS_TRAIT(patient, TRAIT_SURGICALLY_ANALYZED))
		basemod *= 0.8
	if(HAS_TRAIT(patient, TRAIT_ANALGESIA) || HAS_TRAIT(patient, TRAIT_STASIS) || patient.stat >= 2) // BANDASTATION EDIT
		basemod *= 0.8
	return basemod

/// Returns a time modifier based on the surgeon's status
/datum/surgery_operation/proc/get_surgeon_surgery_speed_mod(mob/living/patient, mob/living/surgeon, tool)
	PROTECTED_PROC(TRUE)
	var/basemod = 1.0
	if((operation_flags & OPERATION_MORBID) && HAS_MIND_TRAIT(surgeon, TRAIT_MORBID) && isitem(tool))
		var/obj/item/realtool = tool
		if(realtool.item_flags & CRUEL_IMPLEMENT)
			basemod *= 0.7

	var/drunkness = surgeon.get_drunk_amount()
	// being drunk gives upwards of a 12x speed penalty - unless you land in the ballmer peak
	if(drunkness >= BALLMER_PEAK_LOW_END && drunkness <= BALLMER_PEAK_HIGH_END)
		basemod *= 0.8
	else
		basemod *= 1 + round((drunkness ** 1.5) / 90, 0.1)

	return basemod

/// Gets the surgery speed modifier for a given mob, based off what sort of table/bed/whatever is on their turf.
/datum/surgery_operation/proc/get_location_modifier(turf/operation_turf, mob/living/patient, mob/living/surgeon, tool)
	PROTECTED_PROC(TRUE)
	// Technically this IS a typecache, just not the usual kind :3
	// The order of the modifiers matter, latter entries override earlier ones
	var/static/list/modifiers = zebra_typecacheof(list(
		/obj/structure/table = 1.25,
		/obj/structure/table/optable = 1.0,
		/obj/structure/table/optable/abductor = 0.85,
		/obj/machinery/stasis = 1.15,
		/obj/structure/bed = 1.5,
		/obj/structure/kitchenspike = 1.5,
	))
	var/mod = 2.0
	for(var/obj/thingy in operation_turf)
		mod = min(mod, modifiers[thingy.type] || 2.0)
	return mod

#define SURGERY_TOOL_MOD_GHETTO 10
#define SURGERY_TOOL_MOD_ADVANCED 0
#define SURGERY_TOOL_MOD_ALIEN 1
#define SURGERY_TOOL_MOD_AUGMENT 0
#define SURGERY_TOOL_MOD_BASIC 5
#define SURGERY_RING_FAIL_MOD 10

/datum/surgery_operation/proc/get_modified_failure_chance(operation_time, mob/living/patient, mob/living/surgeon, tool, list/operation_args)
	var/speed_modifier = operation_args[OPERATION_SPEED] || 1
	var/fail_chance = max(0, (speed_modifier - SURGERY_MODIFIER_FAILURE_THRESHOLD) * FAILURE_CHANCE_PER_SECOND)

	if(iscarbon(patient))
		var/mob/living/carbon/carbon_patient = patient
		fail_chance += carbon_patient.get_total_pain() / 5

	if(!(surgeon.has_nightvision() || isabductor(surgeon)))
		var/turf/patient_turf = get_turf(patient)
		if(patient_turf)
			var/light_amount = min(1, patient_turf.get_lumcount())
			if(light_amount < 0.5)
				fail_chance += (0.5 - light_amount) * 40

	var/tool_mod = 0
	if(isitem(tool))
		var/obj/item/realtool = tool
		var/tool_type = realtool.type
		if(implements[tool] > 1.15)
			tool_mod = SURGERY_TOOL_MOD_GHETTO
		else if(findtext("[tool_type]", "/advanced"))
			tool_mod = SURGERY_TOOL_MOD_ADVANCED
		else if(findtext("[tool_type]", "/alien"))
			tool_mod = SURGERY_TOOL_MOD_ALIEN
		else if(findtext("[tool_type]", "/augment"))
			tool_mod = SURGERY_TOOL_MOD_AUGMENT
		else
			tool_mod = SURGERY_TOOL_MOD_BASIC

	fail_chance += tool_mod

	var/obj/item/clothing/gloves/worn_gloves = surgeon.get_item_by_slot(ITEM_SLOT_GLOVES)
	if(istype(worn_gloves) && locate(/obj/item/clothing/accessory/gloves_accessory/ring) in worn_gloves.attached_accessories)
		fail_chance += SURGERY_RING_FAIL_MOD - 5

	fail_chance -= operation_args["cp13_processor_failure_reduction"] || 0
	if(patient == surgeon && HAS_TRAIT(surgeon, TRAIT_SELF_SURGERY))
		fail_chance -= 50

	return fail_chance

/datum/surgery_operation/proc/get_cyberpunk_step_severity()
	if(cyberpunk_step_severity != SURGERY_STEP_SEVERITY_BASIC)
		return clamp(cyberpunk_step_severity, SURGERY_STEP_SEVERITY_BASIC, SURGERY_STEP_SEVERITY_RARE)
	if(operation_flags & OPERATION_LOCKED)
		return SURGERY_STEP_SEVERITY_RARE
	if(operation_flags & OPERATION_NOTABLE)
		return SURGERY_STEP_SEVERITY_ADVANCED
	if(time >= 20 SECONDS)
		return SURGERY_STEP_SEVERITY_RARE
	if(time >= 10 SECONDS)
		return SURGERY_STEP_SEVERITY_ADVANCED
	return SURGERY_STEP_SEVERITY_BASIC

#undef SURGERY_TOOL_MOD_GHETTO
#undef SURGERY_TOOL_MOD_ADVANCED
#undef SURGERY_TOOL_MOD_ALIEN
#undef SURGERY_TOOL_MOD_AUGMENT
#undef SURGERY_TOOL_MOD_BASIC
#undef SURGERY_RING_FAIL_MOD

/**
 * Gets what movable is being operated on by a surgeon during this operation
 * Determines what gets passed into the try_perform() proc
 * If null is returned, the operation cannot be performed
 *
 * * operating_on - The mob or detached bodypart being operated on
 * * body_zone - The body zone being operated on
 *
 * Returns the atom/movable being operated on
 */
/datum/surgery_operation/proc/get_operation_target(atom/movable/operating_on, body_zone)
	return operating_on

/**
 * Called by operating computers to hint that this surgery could come next given the target's current state
 */
/datum/surgery_operation/proc/show_as_next_step(atom/movable/potential_target, operated_zone)
	var/atom/movable/operate_on = get_operation_target(potential_target, operated_zone)
	return !isnull(operate_on) && is_available(operate_on, operated_zone)


/**
 * The actual chain of performing the operation
 *
 * * operating_on - The atom being operated on, probably a bodypart or occasionally a mob directly
 * * surgeon - The mob performing the operation
 * * tool - The tool being used to perform the operation. CAN BE A STRING, ie, IMPLEMENT_HAND, be careful
 * * operation_args - Additional arguments passed into the operation. Contains largely niche info that only certain operations care about or can be accessed through other means
 *
 * Returns an item interaction flag - intended to be invoked from the interaction chain
 */
/datum/surgery_operation/proc/try_perform(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args = list())
	SHOULD_NOT_OVERRIDE(TRUE)
	var/mob/living/patient = get_patient(operating_on)

	if(!check_availability(patient, operating_on, surgeon, tool, operation_args[OPERATION_TARGET_ZONE]))
		return ITEM_INTERACT_BLOCKING
	if(!check_cyberpunk_availability(patient, operating_on, surgeon, tool, operation_args[OPERATION_TARGET_ZONE]))
		return ITEM_INTERACT_BLOCKING

	if(isitem(tool))
		var/obj/item/realtool = tool
		var/tool_return = SEND_SIGNAL(realtool, COMSIG_ITEM_USED_IN_SURGERY, src, operating_on, surgeon)
		if(tool_return & ITEM_INTERACT_ANY_BLOCKER)
			return tool_return

	if(!start_operation(operating_on, surgeon, tool, operation_args))
		return ITEM_INTERACT_BLOCKING

	var/was_sleeping = FALSE
	var/result = NONE

	if(patient)
		was_sleeping = (patient.stat != DEAD && HAS_TRAIT(patient, TRAIT_KNOCKEDOUT))
		update_surgery_mood(patient, SURGERY_STATE_STARTED)
		SEND_SIGNAL(patient, COMSIG_ATOM_SURGERY_STARTED, src, operating_on, tool)

	do
		operation_args[OPERATION_SPEED] = get_time_modifiers(operating_on, surgeon, tool)
		var/perk_time_multiplier = HAS_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS) ? 1 : surgeon.get_cyberpunk_surgery_time_multiplier(src)
		operation_args["cp13_processor_failure_reduction"] = 0
		var/obj/item/organ/cyberimp/brain/surgical_processor/processor = surgeon.get_organ_slot(ORGAN_SLOT_OS)
		if(!HAS_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS) && istype(processor) && processor.try_cp13_implant_energy())
			var/synergy = processor.get_corporate_synergy_multiplier()
			perk_time_multiplier /= processor.surgery_speed_multiplier * synergy
			operation_args["cp13_processor_failure_reduction"] = processor.surgery_failure_reduction * synergy

		if(!do_after(
			user = surgeon,
			// Poor conditions beyond the time cap add risk even when they cannot add more time.
			delay = time * min(operation_args[OPERATION_SPEED], SURGERY_MODIFIER_FAILURE_THRESHOLD) * perk_time_multiplier,
			target = patient || operating_on,
			timed_action_flags = stamina_cost_on_completion ? DO_AFTER_DEFER_STAMINA_COST : NONE,
			extra_checks = CALLBACK(src, PROC_REF(operate_check), patient, operating_on, surgeon, tool, operation_args),
			// You can only operate on one mob at a time without a hippocratic oath
			interaction_key = HAS_TRAIT(surgeon, TRAIT_HIPPOCRATIC_OATH) ? (patient || operating_on) : DOAFTER_SOURCE_SURGERY,
		))
			result |= ITEM_INTERACT_BLOCKING
			if (patient)
				update_surgery_mood(patient, SURGERY_STATE_FAILURE)
			break

		if(stamina_cost_on_completion)
			surgeon.spend_stamina(stamina_cost_on_completion, "progress", allow_negative = TRUE)

		var/list/patient_dna = get_patient_blood_dna(patient, operating_on)
		if (patient_dna)
			if (ishuman(surgeon))
				var/mob/living/carbon/human/surgeon_human = surgeon
				surgeon_human.add_blood_DNA_to_items(patient_dna, ITEM_SLOT_GLOVES)
			else
				surgeon.add_blood_DNA(patient_dna)

		// This will annoy doctors immensely
		// if(isitem(tool))
		// 	var/obj/item/realtool = tool
		// 	realtool.add_mob_blood(patient)

		// We modify speed modifier here AFTER the do after to increase failure chances, that's intentional
		// Think of it as modifying "effective time" rather than "real time". Failure chance goes up but the time it took is unchanged

		// Using TRAIT_SELF_SURGERY on a surgery which doesn't normally allow self surgery imparts a flat penalty
		// (On top of the 1.5x real time surgery modifier, an effective time modifier of 3x under standard conditions)
		if(patient == surgeon && !(operation_flags & OPERATION_SELF_OPERABLE))
			if(HAS_TRAIT(surgeon, TRAIT_SELF_SURGERY))
				operation_args[OPERATION_SPEED] += 1.5
			else
				var/self_surgery_chance = surgeon.get_cyberpunk_self_surgery_success_chance(src)
				if(!prob(self_surgery_chance))
					operation_args[OPERATION_FORCE_FAIL] = TRUE
				operation_args[OPERATION_SPEED] += 1.5

		// Otherwise if we have TRAIT_IGNORE_SURGERY_MODIFIERS we cannot possibly fail, unless we specifically allow failure
		if(HAS_TRAIT(surgeon, TRAIT_IGNORE_SURGERY_MODIFIERS) && !(operation_flags & OPERATION_ALWAYS_FAILABLE))
			operation_args[OPERATION_SPEED] = 0

		var/failure_chance = get_modified_failure_chance(time, patient, surgeon, tool, operation_args)
		failure_chance -= 2 * surgeon.get_character_skill_level(SKILL_SURGERY)
		// A failed gesture aborts the step even when a normal complication would only cause damage.
		var/gesture_risk = clamp(operation_args["cp13_gesture_penalty"] || 0, 0, 100)
		var/gesture_failure = gesture_risk >= 100 || (gesture_risk > 0 && prob(gesture_risk))
		var/complication = !gesture_failure && prob(clamp(failure_chance, 0, 99))
		var/has_special_failure = get_cyberpunk_step_severity() == SURGERY_STEP_SEVERITY_RARE || (operation_flags & OPERATION_ALWAYS_FAILABLE) || istype(src, /datum/surgery_operation/organ/repair/brain)
		if(operation_args[OPERATION_FORCE_FAIL] || gesture_failure || (complication && has_special_failure))
			failure(operating_on, surgeon, tool, operation_args)
			result |= ITEM_INTERACT_FAILURE
			if (patient)
				update_surgery_mood(patient, SURGERY_STATE_FAILURE)
		else
			if(complication)
				to_chat(surgeon, span_warning("Этап завершён, но вы задели ткани пациента."))
				apply_surgery_failure_damage(operating_on, surgeon, tool, operation_args)
			success(operating_on, surgeon, tool, operation_args)
			result |= ITEM_INTERACT_SUCCESS
			if (patient)
				update_surgery_mood(patient, SURGERY_STATE_SUCCESS)

		if(isstack(tool))
			var/obj/item/stack/tool_stack = tool
			tool_stack.use(1)

	while ((operation_flags & OPERATION_LOOPING) && can_loop(patient, operating_on, surgeon, tool, operation_args))

	if (!patient)
		return result

	SEND_SIGNAL(patient, COMSIG_ATOM_SURGERY_FINISHED, src, operating_on, tool)
	if(patient.stat == DEAD && was_sleeping)
		surgeon.client?.give_award(/datum/award/achievement/jobs/sandman, surgeon)

	return result

/datum/surgery_operation/proc/get_patient_blood_dna(mob/living/patient, atom/movable/operating_on)
	if (patient)
		return patient.get_blood_dna_list()

	if (isbodypart(operating_on))
		var/obj/item/bodypart/limb = operating_on
		return limb.blood_dna_info?.Copy()

	if (isorgan(operating_on))
		var/obj/item/organ/guts = operating_on
		return guts.blood_dna_info?.Copy()

/// Called after an operation to check if it can be repeated/looped
/datum/surgery_operation/proc/can_loop(mob/living/patient, atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)
	return operate_check(patient, operating_on, surgeon, tool, operation_args)

/// Called during the do-after to check if the operation can continue
/datum/surgery_operation/proc/operate_check(mob/living/patient, atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)

	if(isstack(tool))
		var/obj/item/stack/tool_stack = tool
		if(tool_stack.amount <= 0)
			return FALSE

	if(!surgeon.surgery_check(tool, (operation_flags & OPERATION_NO_PATIENT_REQUIRED) ? patient : (patient || operating_on)))
		return FALSE

	if(!check_availability(patient, operating_on, surgeon, tool, operation_args[OPERATION_TARGET_ZONE]))
		return FALSE
	if(!check_cyberpunk_availability(patient, operating_on, surgeon, tool, operation_args[OPERATION_TARGET_ZONE]))
		return FALSE

	return TRUE

/**
 * Allows for any extra checks or setup when the operation starts
 * If you want user input before for an operation, do it here
 *
 * This proc can sleep, sanity checks are automatically performed after it completes
 *
 * Return FALSE to cancel the operation
 * Return TRUE to continue
 */
/datum/surgery_operation/proc/pre_preop(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)
	return TRUE

/// Used to display messages to the surgeon and patient
/datum/surgery_operation/proc/display_results(mob/living/surgeon, mob/living/target, self_message, detailed_message, vague_message, target_detailed = FALSE)
	SHOULD_NOT_OVERRIDE(TRUE)
	PROTECTED_PROC(TRUE)

	ASSERT(istext(self_message), "[type] operation display_results must have a self_message!")
	ASSERT(istext(detailed_message), "[type] operation display_results must have a detailed_message!")
	ASSERT(istext(vague_message) || target_detailed, "[type] operation display_results must have either a vague_message or target_detailed = TRUE!")

	surgeon.visible_message(
		message = detailed_message,
		self_message = self_message,
		vision_distance = 1,
		ignored_mobs = target_detailed ? null : target
	)

	if(target_detailed)
		return

	if (!target)
		if (operation_flags & OPERATION_NO_PATIENT_REQUIRED)
			return
		CRASH("[type] operation attempted to call display_results without a patient, despite requiring one!")

	var/you_feel = pick("короткая боль", "ваше тело напрягается", "неприятное ощущение")
	target.show_message(
		msg = vague_message || detailed_message || span_notice("Вы чувствуете себя [you_feel], когда вас оперируют."),
		type = MSG_VISUAL,
		alt_msg = span_notice("Вы чувствуете себя [you_feel], когда вас оперируют."),
	)

/// Display pain message to the target based on their traits and condition
/datum/surgery_operation/proc/display_pain(mob/living/target, pain_message, mechanical_surgery = FALSE)
	SHOULD_NOT_OVERRIDE(TRUE)
	PROTECTED_PROC(TRUE)

	if(!pain_message)
		return

	if (!target)
		if (operation_flags & OPERATION_NO_PATIENT_REQUIRED)
			return
		CRASH("[type] operation attempted to call display_pain without a patient, despite requiring one!")

	// Determine how drunk our patient is
	var/drunken_patient = target.get_drunk_amount()
	// Create a probability to ignore the pain based on drunkenness level
	var/drunken_ignorance_probability = clamp(drunken_patient, 0, 90)

	if(target.stat >= UNCONSCIOUS || HAS_TRAIT(target, TRAIT_KNOCKEDOUT))
		return
	if(HAS_TRAIT(target, TRAIT_ANALGESIA) || HAS_TRAIT(target, TRAIT_STASIS) || drunken_patient && prob(drunken_ignorance_probability)) // BANDASTATION EDIT
		to_chat(target, span_notice("Вы испытываете притупленное покалывание, пока ваше тело оперируют."))
		return
	to_chat(target, span_userdanger(pain_message))
	if(prob(30) && !mechanical_surgery)
		target.emote("scream")

/// Plays a sound for the operation based on the tool used
/datum/surgery_operation/proc/play_operation_sound(atom/movable/operating_on, mob/living/surgeon, tool, sound_or_sound_list)
	PROTECTED_PROC(TRUE)

	if(isitem(tool) && (operation_flags & OPERATION_MECHANIC))
		var/obj/item/realtool = tool
		realtool.play_tool_sound(operating_on)
		return

	var/sound_to_play
	if(islist(sound_or_sound_list))
		var/list/sounds = sound_or_sound_list
		if(isitem(tool))
			var/obj/item/realtool = tool
			sound_to_play = sounds[realtool.tool_behaviour] || is_type_in_list(realtool, sounds, zebra = TRUE)
		else
			sound_to_play = sounds[tool]
	else
		sound_to_play = sound_or_sound_list

	if(sound_to_play)
		playsound(surgeon, sound_to_play, 50, TRUE)

/// Helper for getting the mob who is ultimately being operated on, given the movable that is truly being operated on.
/// For example in limb surgeries this would return the mob the limb is attached to.
/datum/surgery_operation/proc/get_patient(atom/movable/operating_on) as /mob/living
	return operating_on

/// Helper for getting an operating compupter the patient is linked to
/datum/surgery_operation/proc/locate_operating_computer(atom/movable/operating_on)
	SHOULD_NOT_OVERRIDE(TRUE)
	var/turf/operating_turf = get_turf(operating_on)
	if(isnull(operating_turf))
		return null

	var/obj/structure/table/optable/operating_table = locate() in operating_turf
	var/obj/machinery/computer/operating/operating_computer = operating_table?.computer

	if(isnull(operating_computer) || (operating_computer.machine_stat & (NOPOWER|BROKEN)))
		return null

	return operating_computer

/// Updates a patient's mood based on the surgery state and their traits
/datum/surgery_operation/proc/update_surgery_mood(mob/living/patient, surgery_state)
	PROTECTED_PROC(TRUE)
	if(!(operation_flags & OPERATION_AFFECTS_MOOD))
		return

	// Create a probability to ignore the pain based on drunkenness level
	var/drunk_ignore_prob = clamp(patient.get_drunk_amount(), 0, 90)

	if(HAS_TRAIT(patient, TRAIT_ANALGESIA) || HAS_TRAIT(patient, TRAIT_STASIS) || prob(drunk_ignore_prob))
		patient.clear_mood_event(SURGERY_MOOD_CATEGORY) //incase they gained the trait mid-surgery (or became drunk). has the added side effect that if someone has a bad surgical memory/mood and gets drunk & goes back to surgery, they'll forget they hated it, which is kinda funny imo.
		return
	if(patient.stat >= UNCONSCIOUS)
		var/datum/mood_event/surgery/target_mood_event = patient.mob_mood?.mood_events[SURGERY_MOOD_CATEGORY]
		if(!target_mood_event || target_mood_event.surgery_completed) //don't give sleeping mobs trauma. that said, if they fell asleep mid-surgery after already getting the bad mood, lets make sure they wake up to a (hopefully) happy memory.
			return
	switch(surgery_state)
		if(SURGERY_STATE_STARTED)
			patient.add_mood_event(SURGERY_MOOD_CATEGORY, surgery_started_mood_event)
		if(SURGERY_STATE_SUCCESS)
			patient.add_mood_event(SURGERY_MOOD_CATEGORY, surgery_success_mood_event)
		if(SURGERY_STATE_FAILURE)
			patient.add_mood_event(SURGERY_MOOD_CATEGORY, surgery_failure_mood_event)
		else
			CRASH("passed invalid surgery_state, \"[surgery_state]\".")

/**
 * Called when the operation initiates
 * Don't touch this proc, override on_preop() instead
 */
/datum/surgery_operation/proc/start_operation(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	SHOULD_NOT_OVERRIDE(TRUE)
	PRIVATE_PROC(TRUE)

	var/preop_time = world.time
	var/mob/living/patient = get_patient(operating_on)
	if(!pre_preop(operating_on, surgeon, tool, operation_args))
		return FALSE
	// if pre_preop slept, sanity check that everything is still valid
	if(preop_time != world.time)
		if(patient != get_patient(operating_on))
			return FALSE
		if(!in_range(patient || operating_on, surgeon))
			return FALSE
		if(!operate_check(patient, operating_on, surgeon, tool, operation_args))
			return FALSE

	play_operation_sound(operating_on, surgeon, tool, preop_sound)
	on_preop(operating_on, surgeon, tool, operation_args)
	return TRUE

/**
 * Used to customize behavior when the operation starts
 */
/datum/surgery_operation/proc/on_preop(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)
	var/mob/living/patient = get_patient(operating_on)
	var/atom/movable/display_target = patient || operating_on
	display_results(
		surgeon,
		patient,
		span_notice("Вы начинаете оперировать [display_target.declent_ru(GENITIVE)]..."),
		span_notice("[surgeon] начинает оперировать [display_target.declent_ru(GENITIVE)]."),
		span_notice("[surgeon] начинает оперировать [display_target.declent_ru(GENITIVE)]."),
	)

/**
 * Called when the operation is successful
 * Don't touch this proc, override on_success() instead
 */
/datum/surgery_operation/proc/success(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	SHOULD_NOT_OVERRIDE(TRUE)
	PRIVATE_PROC(TRUE)
	SHOULD_NOT_SLEEP(TRUE)

	if(operation_flags & OPERATION_NOTABLE)
		SSblackbox.record_feedback("tally", "surgeries_completed", 1, type)
		surgeon.add_mob_memory(/datum/memory/surgery, deuteragonist = get_patient(operating_on) || operating_on, surgery_type = name)
		cyberpunk_record_benn_biodata(operating_on, "benn_self_analysis", "Completed surgery")

	SEND_SIGNAL(surgeon, COMSIG_ATOM_SURGERY_SUCCESS, src, operating_on, tool)
	apply_surgery_sterility(operating_on, surgeon)
	play_operation_sound(operating_on, surgeon, tool, success_sound)
	on_success(operating_on, surgeon, tool, operation_args)

/datum/surgery_operation/proc/apply_surgery_sterility(atom/movable/operating_on, mob/living/surgeon)
	PROTECTED_PROC(TRUE)
	if(!surgeon?.get_cyberpunk_surgery_sterility_chance())
		return
	if(!prob(surgeon.get_cyberpunk_surgery_sterility_chance()))
		return
	var/obj/item/bodypart/limb
	if(isbodypart(operating_on))
		limb = operating_on
	else if(isorgan(operating_on))
		var/obj/item/organ/organ = operating_on
		limb = organ.cp13_surgical_limb()
	else
		var/mob/living/patient = get_patient(operating_on)
		if(iscarbon(patient))
			var/mob/living/carbon/carbon_patient = patient
			limb = carbon_patient.get_bodypart(BODY_ZONE_CHEST)
	if(limb)
		limb.sterile_until = max(limb.sterile_until, world.time + 5 MINUTES)

/**
 * Used to customize behavior when the operation is successful
 */
/datum/surgery_operation/proc/on_success(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)
	var/mob/living/patient = get_patient(operating_on)

	display_results(
		surgeon,
		patient,
		span_notice("Вы преуспеваете."),
		span_notice("[surgeon] преуспел!"),
		span_notice("[surgeon] заканчивает операцию."),
	)

/**
 * Called when the operation fails
 * Don't touch this proc, override on_failure() instead
 */
/datum/surgery_operation/proc/failure(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	SHOULD_NOT_OVERRIDE(TRUE)
	PRIVATE_PROC(TRUE)
	SHOULD_NOT_SLEEP(TRUE)

	if(operation_flags & OPERATION_NOTABLE)
		SSblackbox.record_feedback("tally", "surgeries_failed", 1, type)

	SEND_SIGNAL(surgeon, COMSIG_ATOM_SURGERY_FAILED, src, operating_on, tool)
	play_operation_sound(operating_on, surgeon, tool, failure_sound)
	apply_surgery_failure_damage(operating_on, surgeon, tool, operation_args)
	on_failure(operating_on, surgeon, tool, operation_args)

/datum/surgery_operation/proc/apply_surgery_failure_damage(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)
	var/damage_amount = max(5, round(time / (1 SECONDS)))
	if(isbodypart(operating_on))
		var/obj/item/bodypart/limb = operating_on
		limb.receive_damage(brute = damage_amount, wound_bonus = CANT_WOUND, sharpness = SHARP_EDGED, damage_source = tool, brute_type = BODYPART_DAMAGE_SLASH)
		return
	if(isorgan(operating_on))
		var/obj/item/organ/organ = operating_on
		organ.apply_organ_damage(damage_amount)
		organ.cp13_surgical_limb()?.receive_damage(brute = damage_amount, wound_bonus = CANT_WOUND, sharpness = SHARP_EDGED, damage_source = tool, brute_type = BODYPART_DAMAGE_SLASH)
		return
	var/mob/living/patient = get_patient(operating_on)
	if(patient)
		patient.apply_damage(damage_amount, BRUTE, operation_args[OPERATION_TARGET_ZONE] || BODY_ZONE_CHEST, wound_bonus = CANT_WOUND, sharpness = SHARP_EDGED, attacking_item = tool, brute_type = BODYPART_DAMAGE_SLASH)

/**
 * Used to customize behavior when the operation fails
 *
 * total_penalty_modifier is the final modifier applied to the time taken to perform the operation,
 * and it can be interpreted as how badly the operation was performed
 *
 * At its lowest, it will be just above 2.5 (the threshold for success), and can go up to infinity (theoretically)
 */
/datum/surgery_operation/proc/on_failure(atom/movable/operating_on, mob/living/surgeon, tool, list/operation_args)
	PROTECTED_PROC(TRUE)
	var/mob/living/patient = get_patient(operating_on)

	var/screwedmessage = ""
	switch(operation_args[OPERATION_SPEED])
		if(2.5 to 3)
			screwedmessage = " А ведь у вас почти получилось..."
		if(3 to 4)
			pass()
		if(4 to 5)
			screwedmessage = " В таких условиях это трудно сделать правильно..."
		if(5 to INFINITY)
			screwedmessage = " В данных условиях это практически невозможно..."
	if(operation_args[OPERATION_FORCE_FAIL])
		screwedmessage = " Намеренно."

	display_results(
		surgeon,
		patient,
		span_warning("Вы облажались![screwedmessage]"),
		span_warning("[surgeon] облажался!"),
		span_notice("[surgeon] заканчивает операцию."),
		TRUE, //By default the patient will notice if the wrong thing has been cut
	)

/**
 * Basic operations are a simple base type for surgeries that
 * 1. Target a specific zone on humans
 * 2. Work on non-humans
 *
 * Use this as a bsae if your surgery needs to work on everyone
 *
 * "operating_on" is the mob being operated on, be it carbon or non-carbon.
 * If the mob is carbon, we check the relevant bodypart for surgery states and traits. No bodypart, no operation.
 * If the mob is non-carbon, we just check the mob directly.
 */
/datum/surgery_operation/basic
	abstract_type = /datum/surgery_operation/basic
	/// Biotype required to perform this operation
	var/required_biotype = ~MOB_ROBOTIC
	/// The zone we are expected to be working on, even if the target is a non-carbon mob
	var/target_zone = BODY_ZONE_CHEST
	/// When working on carbons, what bodypart are we working on? Keep it representative of the required biotype
	var/required_bodytype = ~BODYTYPE_ROBOTIC

/datum/surgery_operation/basic/all_required_strings()
	. = list()
	if(required_biotype)
		. += "операция на [target_zone ? "[parse_zone(target_zone)] (цель: [parse_zone(target_zone)])" : "пациента"]"
	else if(target_zone)
		. += "операция на [parse_zone(target_zone)] (цель: [parse_zone(target_zone)])"
	. += ..()

/datum/surgery_operation/basic/all_blocked_strings()
	. = ..()
	if(required_biotype & MOB_ROBOTIC)
		. += "пациент не должен быть органиком"
	else if(required_biotype)
		. += "пациент не должен быть роботом"

/datum/surgery_operation/basic/is_available(mob/living/patient, operated_zone)
	SHOULD_NOT_OVERRIDE(TRUE)

	if(target_zone && target_zone != operated_zone)
		return FALSE
	if(!HAS_TRAIT(patient, TRAIT_READY_TO_OPERATE))
		return FALSE
	if(required_biotype && !(patient.mob_biotypes & required_biotype))
		return FALSE
	if(!patient.has_limbs || !target_zone)
		return ..()

	var/obj/item/bodypart/carbon_part = patient.get_bodypart(target_zone)
	if(isnull(carbon_part))
		return FALSE
	if(!HAS_TRAIT(carbon_part, TRAIT_READY_TO_OPERATE))
		return FALSE
	if(required_bodytype && !(carbon_part.bodytype & required_bodytype))
		return FALSE
	return ..()

/datum/surgery_operation/basic/has_surgery_state(mob/living/patient, state)
	var/obj/item/bodypart/carbon_part = patient.get_bodypart(target_zone)
	if(isnull(carbon_part)) // non-carbon
		var/datum/status_effect/basic_surgery_state/state_holder = patient.has_status_effect(__IMPLIED_TYPE__)
		return HAS_SURGERY_STATE(state_holder?.surgery_state, state & (SURGERY_BONE_SAWED|SURGERY_SKIN_OPEN)) // these are the only states basic mobs support, update this if that changes

	return LIMB_HAS_SURGERY_STATE(carbon_part, state)

/datum/surgery_operation/basic/has_any_surgery_state(mob/living/patient, state)
	var/obj/item/bodypart/carbon_part = patient.get_bodypart(target_zone)
	if(isnull(carbon_part)) // non-carbon
		var/datum/status_effect/basic_surgery_state/state_holder = patient.has_status_effect(__IMPLIED_TYPE__)
		return HAS_ANY_SURGERY_STATE(state_holder?.surgery_state, state)

	return LIMB_HAS_ANY_SURGERY_STATE(carbon_part, state)

/**
 * Limb opterations are a base focused on the limb the surgeon is targeting
 *
 * Use this if your surgery targets a specific limb on the mob
 *
 * "operating_on" is asserted to be a bodypart - the bodypart the surgeon is targeting.
 * If there is no bodypart, there's no operation.
 */
/datum/surgery_operation/limb
	abstract_type = /datum/surgery_operation/limb
	/// Body type required to perform this operation
	var/required_bodytype = NONE
	/// If TRUE, this operation can be performed on stumps.
	/// If FALSE, the target limb must be a full limb.
	var/allow_stumps = FALSE

/datum/surgery_operation/limb/all_blocked_strings()
	. = ..()
	if(required_bodytype & BODYTYPE_ROBOTIC)
		. += "конечность не должна быть органической"
	else if(required_bodytype & BODYTYPE_ORGANIC)
		. += "конечность не должна быть кибернетической"

/datum/surgery_operation/limb/get_operation_target(atom/movable/operating_on, body_zone)
	if (isliving(operating_on))
		var/mob/living/patient = operating_on
		return patient.get_bodypart(deprecise_zone(body_zone), allow_stumps)
	if (!isbodypart(operating_on))
		return null
	return operating_on

/datum/surgery_operation/limb/is_available(obj/item/bodypart/limb, operated_zone)
	SHOULD_NOT_OVERRIDE(TRUE)

	// targeting groin will redirect you to the chest
	if(limb.body_zone != deprecise_zone(operated_zone))
		return FALSE

	if(required_bodytype && !(limb.bodytype & required_bodytype))
		return FALSE

	return ..()

/datum/surgery_operation/limb/has_surgery_state(obj/item/bodypart/limb, state)
	return LIMB_HAS_SURGERY_STATE(limb, state)

/datum/surgery_operation/limb/has_any_surgery_state(obj/item/bodypart/limb, state)
	return LIMB_HAS_ANY_SURGERY_STATE(limb, state)

/datum/surgery_operation/limb/get_patient(obj/item/bodypart/limb)
	return limb.owner

/**
 * Organ operations are a base focused on a specific organ typepath
 *
 * Use this if your surgery targets a specific organ type
 *
 * "operating_on" is asserted to be an organ of the type defined by target_type.
 * No organ of that type, no operation.
 */
/datum/surgery_operation/organ
	abstract_type = /datum/surgery_operation/organ
	/// Biotype required to perform this operation
	var/required_organ_flag = ORGAN_TYPE_FLAGS & ~ORGAN_ROBOTIC
	/// The type of organ this operation can target
	var/obj/item/organ/target_type

/datum/surgery_operation/organ/all_required_strings()
	return list("операция на [target_type::name] (цель [target_type::zone])") + ..()

/datum/surgery_operation/organ/all_blocked_strings()
	. = ..()
	if(required_organ_flag & BODYTYPE_ROBOTIC)
		. += "орган не должен быть органическим"
	else if(required_organ_flag & ORGAN_TYPE_FLAGS)
		. += "орган не должен быть кибернетическим"

/datum/surgery_operation/organ/get_default_radial_image()
	return get_generic_limb_radial_image(target_type::zone)

/datum/surgery_operation/organ/get_operation_target(atom/movable/operating_on, body_zone)
	if (isliving(operating_on))
		var/mob/living/patient = operating_on
		return patient.get_organ_by_type(target_type)

	if (!isbodypart(operating_on))
		return null

	return locate(target_type) in operating_on

/datum/surgery_operation/organ/get_patient(obj/item/organ/organ)
	return organ.owner

/datum/surgery_operation/organ/is_available(obj/item/organ/organ, operated_zone)
	SHOULD_NOT_OVERRIDE(TRUE)

	if(organ.zone != operated_zone) // this check prevents eyes from showing up in head operations
		return FALSE
	if(required_organ_flag && !(organ.organ_flags & required_organ_flag))
		return FALSE
	if(!HAS_TRAIT(organ.cp13_surgical_limb(), TRAIT_READY_TO_OPERATE))
		return FALSE

	return ..()

/datum/surgery_operation/organ/has_surgery_state(obj/item/organ/organ, state)
	return LIMB_HAS_SURGERY_STATE(organ.cp13_surgical_limb(), state)

/datum/surgery_operation/organ/has_any_surgery_state(obj/item/organ/organ, state)
	return LIMB_HAS_ANY_SURGERY_STATE(organ.cp13_surgical_limb(), state)

/// The specimen is distinct from the operation target for organ insertion and removal.
/datum/surgery_operation/proc/get_surgery_field_organ(operating_on, tool, list/operation_args)
	return isorgan(operating_on) ? operating_on : null

// The operating proc remains the owner of the actual step.
#define CP13_SURGERY_FIELD_SIZE 1000
#define CP13_SURGERY_MAX_POINTS 128

/mob/living/carbon/human
	VAR_PRIVATE/datum/cp13_surgery_field/cp13_surgery_window
	VAR_PRIVATE/datum/cp13_surgery_field/observation/cp13_surgery_observation

/mob/living/carbon/human/proc/open_cp13_surgery_field(mob/living/carbon/human/patient, tool, zone, list/operations)
	if(!client || src == patient || (tool != IMPLEMENT_HAND && !isitem(tool)) || !surgery_check(tool, patient))
		return FALSE
	if(!can_perform_action(patient, FORBID_TELEKINESIS_REACH) || !IS_LYING_OR_CANNOT_LIE(patient) || !patient.get_bodypart(deprecise_zone(zone), include_stumps = TRUE))
		return FALSE
	QDEL_NULL(cp13_surgery_window)
	var/datum/cp13_surgery_field/session = new(src, patient, zone)
	cp13_surgery_window = session
	session.refresh_operations(operations)
	if(session.ui_interact(src))
		return TRUE
	qdel(session)
	return FALSE

/mob/living/carbon/human/proc/clear_cp13_surgery_field(datum/cp13_surgery_field/session)
	if(cp13_surgery_window == session)
		cp13_surgery_window = null

/mob/living/carbon/human/proc/get_exposed_cp13_surgery_parts()
	var/list/exposed = list()
	for(var/obj/item/bodypart/part as anything in bodyparts)
		if(LIMB_HAS_SKIN(part) && LIMB_HAS_ANY_SURGERY_STATE(part, ALL_SURGERY_SKIN_STATES) && is_location_accessible(part.body_zone, IGNORED_OPERATION_CLOTHING_SLOTS))
			exposed += part
	return exposed

/mob/living/carbon/human/proc/open_cp13_surgery_observation(mob/living/carbon/human/patient, obj/machinery/computer/operating/console)
	if(!client || src == patient || patient.body_position != LYING_DOWN || !cyberpunk_uses_city_comms())
		return FALSE
	if(!console && (combat_mode || get_active_held_item() || !length(patient.get_exposed_cp13_surgery_parts())))
		return FALSE

	if(cp13_surgery_observation?.patient == patient && cp13_surgery_observation.console == console)
		if(SStgui.try_update_ui(src, cp13_surgery_observation))
			return TRUE

	QDEL_NULL(cp13_surgery_observation)
	var/datum/cp13_surgery_field/observation/session = new(src, patient, console)
	cp13_surgery_observation = session
	if(session.ui_interact(src))
		return TRUE
	qdel(session)
	return FALSE

/mob/living/carbon/human/proc/clear_cp13_surgery_observation(datum/cp13_surgery_field/observation/session)
	if(cp13_surgery_observation == session)
		cp13_surgery_observation = null

/datum/cp13_surgery_field
	var/window_title = "Операционное поле"
	var/mob/living/carbon/human/surgeon
	var/mob/living/carbon/human/patient
	var/zone
	var/obj/item/bodypart/limb
	var/catalog_anatomy
	var/catalog_expires
	var/list/sites
	var/list/steps_by_zone
	var/list/field_steps
	var/catalog_skill
	var/focused_site
	var/obj/item/cached_tool
	var/cached_tool_behaviour
	var/list/operations
	var/selected = 1
	var/list/guide
	var/revision = 0
	var/busy = FALSE
	var/feedback
	var/accuracy
	var/penalty

/datum/cp13_surgery_field/New(mob/living/carbon/human/operator, mob/living/carbon/human/subject, target_zone)
	. = ..()
	surgeon = operator
	patient = subject
	zone = target_zone
	limb = subject.get_bodypart(deprecise_zone(zone), include_stumps = TRUE)
	RegisterSignals(surgeon, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_SWAP_HANDS, COMSIG_MOB_UNEQUIPPED_ITEM), PROC_REF(invalidate_gesture))
	RegisterSignal(patient, COMSIG_MOVABLE_MOVED, PROC_REF(invalidate_gesture))

/datum/cp13_surgery_field/Destroy(force)
	SStgui.close_uis(src)
	UnregisterSignal(surgeon, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_SWAP_HANDS, COMSIG_MOB_UNEQUIPPED_ITEM))
	UnregisterSignal(patient, COMSIG_MOVABLE_MOVED)
	surgeon?.clear_cp13_surgery_field(src)
	surgeon = null
	patient = null
	limb = null
	cached_tool = null
	sites = null
	steps_by_zone = null
	field_steps = null
	operations = null
	guide = null
	return ..()

/datum/cp13_surgery_field/proc/invalidate_gesture(datum/source)
	SIGNAL_HANDLER
	revision++

/datum/cp13_surgery_field/proc/can_operate(mob/user)
	return user == surgeon && !QDELETED(surgeon) && !QDELETED(patient) \
		&& !surgeon.combat_mode && IS_LYING_OR_CANNOT_LIE(patient) \
		&& HAS_TRAIT(patient, TRAIT_READY_TO_OPERATE) && surgeon.Adjacent(patient) \
		&& patient.get_bodypart(deprecise_zone(zone), include_stumps = TRUE) \
		&& surgeon.can_perform_action(patient, FORBID_TELEKINESIS_REACH)

/datum/cp13_surgery_field/ui_interact(mob/user, datum/tgui/ui)
	if(ui)
		return !!SStgui.try_update_ui(user, src, ui)
	ui = new(user, src, "CyberpunkSurgeryField", window_title)
	if(ui.open())
		return TRUE
	qdel(ui)
	return FALSE

/datum/cp13_surgery_field/ui_host(mob/user)
	return patient

/datum/cp13_surgery_field/ui_state(mob/user)
	return GLOB.always_state

/datum/cp13_surgery_field/ui_status(mob/user, datum/ui_state/state)
	return can_operate(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/cp13_surgery_field/ui_close(mob/user)
	if(!QDELING(src))
		qdel(src)

/datum/cp13_surgery_field/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/cp13_medical_scanner))

/datum/cp13_surgery_field/ui_static_data(mob/user)
	return list("patient" = patient.name)

/datum/cp13_surgery_field/observation
	window_title = "Осмотр пациента"
	var/obj/machinery/computer/operating/console

/datum/cp13_surgery_field/observation/New(mob/living/carbon/human/viewer, mob/living/carbon/human/subject, obj/machinery/computer/operating/console)
	. = ..(viewer, subject, BODY_ZONE_CHEST)
	src.console = console

/datum/cp13_surgery_field/observation/Destroy(force)
	surgeon?.clear_cp13_surgery_observation(src)
	console = null
	return ..()

/datum/cp13_surgery_field/observation/proc/can_observe(mob/user)
	if(user != surgeon || QDELETED(surgeon) || QDELETED(patient) || patient == surgeon || patient.body_position != LYING_DOWN)
		return FALSE
	if(console)
		return !QDELETED(console) && console.ui_check(surgeon) == UI_INTERACTIVE && console.can_interact(surgeon) && (patient in view(2, console))
	return !surgeon.combat_mode && surgeon.Adjacent(patient) && surgeon.can_perform_action(patient, FORBID_TELEKINESIS_REACH)

/datum/cp13_surgery_field/observation/can_operate(mob/user)
	return FALSE

/datum/cp13_surgery_field/observation/ui_status(mob/user, datum/ui_state/state)
	return can_observe(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/cp13_surgery_field/observation/ui_data(mob/user)
	if(!can_observe(user))
		return list()
	var/list/areas = list()
	for(var/obj/item/bodypart/part as anything in patient.get_exposed_cp13_surgery_parts())
		areas += list(list(
			"zoneId" = part.body_zone,
			"label" = part.ru_plaintext_zone?[NOMINATIVE] || part.plaintext_zone,
			"anchor" = cp13_surgery_anchor(part.body_zone),
			"states" = patient.get_surgery_state_as_list(part.body_zone),
		))
	var/list/vitals = get_vitals(console)
	return list("observation" = TRUE, "areas" = areas, "vitals" = vitals, "injuries" = get_injuries(!!vitals))

/datum/cp13_surgery_field/proc/select_zone(target_zone)
	if(!istext(target_zone) || !(target_zone in (GLOB.all_body_zones + GLOB.all_precise_body_zones)))
		return FALSE
	if(!patient.get_bodypart(deprecise_zone(target_zone), include_stumps = TRUE))
		revision++
		feedback = "Эта зона недоступна для операции."
		return FALSE
	refresh_operations()
	focused_site = null
	zone = target_zone
	use_catalog_selection()
	return TRUE

/datum/cp13_surgery_field/proc/select_site(site_id)
	if(!istext(site_id) || !length(sites?[site_id]?["steps"]))
		revision++
		feedback = "Этот участок больше недоступен для текущего инструмента."
		return FALSE
	focused_site = site_id
	use_catalog_selection()
	return TRUE

/datum/cp13_surgery_field/proc/get_held_surgery_tool()
	RETURN_TYPE(/obj/item)
	var/obj/item/held_item = surgeon.get_active_held_item()
	return held_item?.get_proxy_attacker_for(patient, surgeon)

/datum/cp13_surgery_field/proc/refresh_operations(list/available)
	var/obj/item/tool = get_held_surgery_tool()
	var/list/anatomy = list()
	var/list/candidate_zones = GLOB.all_body_zones.Copy()
	var/list/organ_zones = list(BODY_ZONE_PRECISE_MOUTH)
	for(var/body_zone in GLOB.all_body_zones)
		var/obj/item/bodypart/part = patient.get_bodypart(body_zone, include_stumps = TRUE)
		anatomy += "[REF(part)]:[part?.surgery_state]"
		if(!part)
			continue
		for(var/obj/item/organ/organ in part)
			organ_zones |= organ.zone
			organ_zones |= organ.valid_zones || list()
	if(isorgan(tool))
		var/obj/item/organ/donor = tool
		organ_zones |= donor.zone
		organ_zones |= donor.valid_zones || list()
	candidate_zones += GLOB.all_precise_body_zones & (organ_zones + list(zone))
	var/anatomy_signature = jointext(anatomy, "|")
	var/surgery_skill = surgeon.get_character_skill_level(SKILL_SURGERY)
	if(sites && operations && isnull(available) && catalog_anatomy == anatomy_signature && catalog_skill == surgery_skill && cached_tool == tool && cached_tool_behaviour == tool?.tool_behaviour && world.time < catalog_expires)
		return

	var/list/previous = length(operations) ? operations[selected] : null
	var/list/previous_field_steps = field_steps
	var/field_changed = catalog_skill != surgery_skill || cached_tool != tool || cached_tool_behaviour != tool?.tool_behaviour
	catalog_skill = surgery_skill
	catalog_anatomy = anatomy_signature
	catalog_expires = world.time + 1 SECONDS
	cached_tool = tool
	cached_tool_behaviour = tool?.tool_behaviour
	sites = list()
	steps_by_zone = list()
	field_steps = list()
	var/list/seen_steps = list()
	var/list/catalog = surgeon.get_surgery_operation_catalog(patient)
	for(var/target_zone in candidate_zones)
		if(!patient.get_bodypart(deprecise_zone(target_zone), include_stumps = TRUE))
			continue
		var/list/native_steps = target_zone == zone ? available : null
		var/list/candidates = get_field_candidates(target_zone, tool, catalog, native_steps)
		var/list/regional_steps = list()
		for(var/list/candidate as anything in candidates)
			var/label = candidate["label"]
			var/list/details = candidate["details"]
			var/datum/surgery_operation/operation = details[1]
			var/list/operation_args = details[3]
			var/action = operation_args?[OPERATION_ACTION]
			var/obj/item/organ/organ = operation.get_surgery_field_organ(details[2], tool, operation_args)
			var/list/site = cp13_surgery_site(operation, organ, target_zone)
			var/site_id = site["id"]
			var/identity = "[operation.type]|[REF(details[2])]|[REF(organ)]|[label]"
			var/list/step = list(
				"id" = "[identity]|[action]|[target_zone]",
				"label" = label,
				"operation" = operation,
				"target" = details[2],
				"organ" = organ,
				"action" = action,
				"zone" = target_zone,
				"site" = site,
				"shape" = cp13_surgery_motion(operation, action) || "line",
			)
			var/list/old_step = previous_field_steps?[step["id"]]
			step["guide"] = (!field_changed && old_step?["guide"]) || get_step_guide(step, surgery_skill)
			regional_steps += list(step)
			// A general limb operation is often also valid for each precise subzone.
			var/group_identity = "[site_id]|[identity]|[action]"
			if(seen_steps[group_identity] && target_zone != deprecise_zone(target_zone))
				continue
			seen_steps[group_identity] = TRUE
			field_steps[step["id"]] = step
			var/list/marker = sites[site_id]
			if(!marker)
				marker = site.Copy()
				marker["steps"] = list()
				sites[site_id] = marker
			var/list/marker_steps = marker["steps"]
			marker_steps += list(step)
		steps_by_zone[target_zone] = regional_steps
	if(!field_changed)
		if(length(previous_field_steps) != length(field_steps))
			field_changed = TRUE
		else
			for(var/index in 1 to length(field_steps))
				if(previous_field_steps[index] != field_steps[index])
					field_changed = TRUE
					break
	if(field_changed)
		revision++
	use_catalog_selection(previous, clear_feedback = FALSE)

/// Organ repairs can target every matching organ in the field, including separate implants of the same model.
/datum/cp13_surgery_field/proc/get_field_candidates(target_zone, obj/item/tool, list/catalog, list/native_steps)
	if(isnull(native_steps))
		native_steps = surgeon.get_available_operations(patient, tool || IMPLEMENT_HAND, target_zone, catalog)
	var/list/candidates = list()
	for(var/datum/radial_menu_choice/choice as anything in native_steps)
		var/list/details = native_steps[choice]
		if(!istype(details[1], /datum/surgery_operation/organ/repair/implant))
			candidates += list(list("label" = choice.name, "details" = details))
	var/obj/item/bodypart/target_limb = patient.get_bodypart(deprecise_zone(target_zone), include_stumps = TRUE)
	for(var/obj/item/organ/organ in target_limb)
		if(!organ.is_implant() || organ.zone != target_zone || organ.owner != patient)
			continue
		for(var/datum/surgery_operation/organ/repair/implant/operation in catalog)
			if(!istype(organ, operation.target_type) || !operation.check_availability(patient, organ, surgeon, tool || IMPLEMENT_HAND, target_zone))
				continue
			if(!operation.check_cyberpunk_availability(patient, organ, surgeon, tool || IMPLEMENT_HAND, target_zone))
				continue
			var/label = "[operation.name] · [organ.name]"
			if(organ.slot_capacity > 1)
				label += " (позиция [organ.slot_index])"
			candidates += list(list(
				"label" = label,
				"details" = list(operation, organ, list(OPERATION_ACTION = "default")),
			))
	return candidates

/datum/cp13_surgery_field/proc/use_catalog_selection(list/previous, clear_feedback = TRUE)
	var/list/marker = sites?[focused_site]
	var/list/point_steps = marker?["steps"]
	if(!length(point_steps))
		focused_site = null
	operations = point_steps || steps_by_zone?[zone] || list()
	selected = 1
	var/best_rank = INFINITY
	var/implement = cached_tool?.tool_behaviour || (cached_tool ? null : IMPLEMENT_HAND)
	for(var/index in 1 to length(operations))
		var/list/step = operations[index]
		if(previous && step["id"] == previous["id"])
			selected = index
			break
		var/datum/surgery_operation/operation = step["operation"]
		var/standard_tool = cp13_surgery_guide_tool(operation)
		var/rank = standard_tool && standard_tool == implement ? 0 : (operation.implements?[implement] || INFINITY)
		if(step["action"] == "remove")
			rank += 100
		if(rank < best_rank)
			selected = index
			best_rank = rank
	if(clear_feedback)
		feedback = null
		accuracy = null
		penalty = null
	var/list/active = length(operations) ? operations[selected] : null
	var/motion_changed = previous?["id"] != active?["id"]
	if(length(operations))
		zone = active["zone"]
	limb = patient.get_bodypart(deprecise_zone(zone), include_stumps = TRUE)
	if(motion_changed || clear_feedback || (!active && guide))
		make_guide()
	else
		guide = active?["guide"]

/datum/cp13_surgery_field/proc/select_step(step_id)
	for(var/index in 1 to length(operations))
		var/list/step = operations[index]
		if(step["id"] != step_id)
			continue
		selected = index
		zone = step["zone"]
		limb = patient.get_bodypart(deprecise_zone(zone), include_stumps = TRUE)
		feedback = null
		accuracy = null
		penalty = null
		make_guide()
		return TRUE
	return FALSE

/datum/cp13_surgery_field/proc/make_guide()
	revision++
	var/list/option = length(operations) ? operations[selected] : null
	guide = option?["guide"]

/datum/cp13_surgery_field/proc/get_step_guide(list/option, skill)
	var/list/site = option["site"]
	var/datum/surgery_operation/operation = option["operation"]
	var/severity = operation.get_cyberpunk_step_severity()
	var/shape = option["shape"]
	var/tolerance = cp13_surgery_tolerance(skill, severity)
	var/body_zone = deprecise_zone(option["zone"])
	var/arm_slope = 0
	if(body_zone == BODY_ZONE_L_ARM)
		arm_slope = 0.49
	else if(body_zone == BODY_ZONE_R_ARM)
		arm_slope = -0.49
	return list(
		"shape" = shape,
		"points" = cp13_surgery_points(shape, site["anchor"], arm_slope, site["scale"]),
		"tolerance" = tolerance,
		"directional" = cp13_surgery_motion_has_direction(shape),
		"severity" = severity,
		"minRisk" = cp13_surgery_gesture_risk(1, skill, severity),
	)

/datum/cp13_surgery_field/proc/get_vitals(obj/machinery/computer/operating/console)
	var/instrument = console?.name
	if(!instrument)
		for(var/obj/item/healthanalyzer/analyzer in surgeon.held_items)
			instrument = analyzer.name
			break
	if(!instrument)
		for(var/obj/machinery/computer/operating/computer in view(2, surgeon))
			if(computer.is_operational && get_dist(computer, patient) <= 2)
				instrument = computer.name
				break
	if(!instrument)
		return null
	return list(
		"source" = instrument,
		"state" = patient.stat,
		"health" = round(patient.health),
		"maxHealth" = patient.maxHealth,
		"oxygen" = round(patient.oxygenation),
		"pressure" = round(patient.blood_pressure * 100),
		"blood" = CAN_HAVE_BLOOD(patient) ? round(patient.get_blood_volume(apply_modifiers = TRUE) * 100 / BLOOD_VOLUME_NORMAL) : null,
		"bleedRate" = patient.stat != DEAD ? round(patient.get_bleed_rate(), 0.01) : 0,
		"bruteLoss" = round(patient.get_brute_loss(), 0.1),
		"fireLoss" = round(patient.get_fire_loss(), 0.1),
		"toxLoss" = round(patient.get_tox_loss(), 0.1),
		"oxyLoss" = round(patient.get_oxy_loss(), 0.1),
	)

/datum/cp13_surgery_field/proc/get_injuries(has_diagnostics)
	var/list/injuries = list()
	var/circulating = patient.stat != DEAD && patient.can_bleed()
	for(var/obj/item/bodypart/part as anything in patient.bodyparts)
		var/bleeding = circulating && part.cached_bleed_rate > 0
		if(!bleeding && !length(part.wounds))
			continue
		if(!has_diagnostics && !patient.is_location_accessible(part.body_zone, IGNORED_OPERATION_CLOTHING_SLOTS))
			continue
		var/list/wounds = list()
		for(var/datum/wound/wound as anything in part.wounds)
			wounds += list(list("id" = REF(wound), "name" = wound.name, "severity" = wound.severity_text()))
		injuries += list(list(
			"zoneId" = part.body_zone,
			"label" = part.ru_plaintext_zone?[NOMINATIVE] || part.plaintext_zone,
			"anchor" = cp13_surgery_anchor(part.body_zone),
			"bleeding" = bleeding,
			"wounds" = wounds,
		))
	return injuries

/datum/cp13_surgery_field/ui_data(mob/user)
	if(!can_operate(user))
		return list()
	if(!busy)
		refresh_operations()
	var/list/steps = list()
	for(var/list/option as anything in operations)
		steps += list(list("id" = option["id"], "label" = option["label"]))
	var/list/paths = list()
	for(var/step_id in field_steps)
		var/list/step = field_steps[step_id]
		var/list/site = step["site"]
		paths += list(list(
			"id" = step_id,
			"label" = step["label"],
			"site" = site["label"],
			"anchor" = site["anchor"],
			"guide" = step["guide"],
		))
	var/list/trays = nearby_trays()
	var/obj/item/active_tool = surgeon.get_active_held_item()
	var/list/destinations = find_stow_destinations(active_tool, trays)
	var/list/stow_options = list()
	for(var/kind in destinations)
		var/obj/item/container = destinations[kind]
		stow_options += list(list("kind" = kind, "ref" = REF(container), "name" = container.name))
	var/list/vitals = get_vitals()
	return list(
		"zone" = limb.ru_plaintext_zone?[NOMINATIVE] || limb.plaintext_zone,
		"zoneId" = limb.body_zone,
		"anchor" = cp13_surgery_anchor(limb.body_zone),
		"paths" = paths,
		"surgerySkill" = catalog_skill,
		"surgeryErrorMultiplier" = cp13_surgery_error_multiplier(catalog_skill),
		"steps" = steps,
		"selected" = selected,
		"guide" = guide,
		"revision" = revision,
		"busy" = busy,
		"feedback" = feedback,
		"accuracy" = accuracy,
		"penalty" = penalty,
		"skinCut" = LIMB_HAS_SURGERY_STATE(limb, SURGERY_SKIN_CUT),
		"skinOpen" = LIMB_HAS_SURGERY_STATE(limb, SURGERY_SKIN_OPEN),
		"clamped" = LIMB_HAS_SURGERY_STATE(limb, SURGERY_VESSELS_CLAMPED),
		"vitals" = vitals,
		"injuries" = get_injuries(!!vitals),
		"tools" = get_tools(trays),
		"activeTool" = get_held_surgery_tool()?.name || (!active_tool && length(paths) ? "Руки" : null),
		"activeToolRef" = active_tool ? REF(active_tool) : null,
		"canDropTool" = is_field_tool(active_tool),
		"stowOptions" = stow_options,
	)

/datum/cp13_surgery_field/proc/is_field_tool(obj/item/tool)
	if(cp13_surgery_item_is_candidate(tool))
		return TRUE
	if(!istype(tool) || limb?.body_zone != BODY_ZONE_CHEST || !LIMB_HAS_SURGERY_STATE(limb, SURGERY_CAVITY_WIDENED))
		return FALSE
	var/cavity_operation = /datum/surgery_operation/limb/cavity_implant
	if(!(cavity_operation in GLOB.operations.unlocked))
		return FALSE
	var/datum/surgery_operation/operation = GLOB.operations.operations_by_typepath[cavity_operation]
	return operation.check_availability(patient, limb, surgeon, tool, zone)

/datum/cp13_surgery_field/proc/add_tool(list/tools, obj/item/tool, group, obj/item/container)
	if(is_field_tool(tool))
		tools[tool] = list("ref" = REF(tool), "name" = tool.name, "group" = group, "held" = tool == surgeon.get_active_held_item(), "container" = container)

/datum/cp13_surgery_field/proc/add_storage_tools(list/tools, obj/item/container, group)
	var/datum/storage/storage = container?.atom_storage
	if(!storage || storage.locked || storage.real_location != container)
		return
	for(var/obj/item/tool in container)
		add_tool(tools, tool, group, container)

/datum/cp13_surgery_field/proc/nearby_trays()
	var/list/trays = list()
	for(var/obj/item/surgery_tray/tray in view(1, surgeon))
		if(isturf(tray.loc) && surgeon.can_perform_action(tray, FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY))
			trays += tray
	return trays

/datum/cp13_surgery_field/proc/find_stow_destinations(obj/item/tool, list/trays)
	var/list/destinations = list()
	if(!is_field_tool(tool))
		return destinations
	for(var/obj/item/surgery_tray/tray as anything in trays)
		if(tray.atom_storage?.can_insert(tool, surgeon, messages = FALSE))
			destinations["tray"] = tray
			break
	// Backpacks use shoulder slots in CP13. Keep the back slot for legacy storage.
	for(var/slot in list(ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT, ITEM_SLOT_BACK))
		var/obj/item/container = surgeon.get_item_by_slot(slot)
		if(container?.atom_storage?.can_insert(tool, surgeon, messages = FALSE))
			destinations["bag"] = container
			break
	var/obj/item/belt = surgeon.get_item_by_slot(ITEM_SLOT_BELT)
	if(belt?.atom_storage?.can_insert(tool, surgeon, messages = FALSE))
		destinations["belt"] = belt
	return destinations

/datum/cp13_surgery_field/proc/find_tools(list/trays)
	if(isnull(trays))
		trays = nearby_trays()
	var/list/tools = list()
	for(var/obj/item/tool in surgeon.held_items)
		add_tool(tools, tool, "Руки")
		if(istype(tool, /obj/item/storage/organbox))
			add_storage_tools(tools, tool, "Контейнер")
	for(var/slot in list(ITEM_SLOT_LPOCKET, ITEM_SLOT_RPOCKET, ITEM_SLOT_BELT, ITEM_SLOT_BACK, ITEM_SLOT_SHOULDER_LEFT, ITEM_SLOT_SHOULDER_RIGHT))
		var/obj/item/item = surgeon.get_item_by_slot(slot)
		var/group = slot == ITEM_SLOT_BELT ? "Пояс" : (slot & (ITEM_SLOT_BACK | ITEM_SLOT_SHOULDERS) ? "Спина" : "Карманы")
		add_tool(tools, item, group)
		add_storage_tools(tools, item, group)
	for(var/obj/item/surgery_tray/tray as anything in trays)
		add_storage_tools(tools, tray, "Лоток")
	for(var/obj/item/storage/organbox/box in view(1, surgeon))
		if(isturf(box.loc) && surgeon.can_perform_action(box, FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY))
			add_storage_tools(tools, box, "Контейнер")
	for(var/obj/item/tool in view(1, surgeon))
		if(isturf(tool.loc) && !tool.anchored && is_field_tool(tool) && surgeon.can_perform_action(tool, FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY))
			add_tool(tools, tool, "Рядом")
	return tools

/datum/cp13_surgery_field/proc/get_tools(list/trays)
	var/list/physical = find_tools(trays)
	var/list/unique_tools = list()
	for(var/obj/item/tool as anything in physical)
		var/list/entry = physical[tool]
		// Two specimens of the same type can differ in condition or implant configuration.
		var/is_donor = isorgan(tool) || isbodypart(tool)
		var/key = is_donor ? entry["ref"] : "[tool.type]:[tool.tool_behaviour]"
		// Discovery order favors held and worn items. The active hand wins over the other hand.
		if(!unique_tools[key] || entry["held"])
			unique_tools[key] = list(
				"key" = key,
				"ref" = entry["ref"],
				"name" = entry["name"],
				"group" = entry["group"],
				"held" = entry["held"],
				"donor" = is_donor,
				"icon" = tool.icon,
				"iconState" = tool.icon_state,
			)
	var/list/tools = list()
	for(var/key in unique_tools)
		tools += list(unique_tools[key])
	return tools

/datum/cp13_surgery_field/proc/take_tool(tool_ref)
	if(!istext(tool_ref))
		return
	var/list/tools = find_tools()
	var/obj/item/tool = locate(tool_ref)
	if(!istype(tool) || !(tool in tools))
		feedback = "Инструмент больше недоступен."
		return
	var/obj/item/current = surgeon.get_active_held_item()
	if(is_field_tool(current))
		if(!stow_active_tool_for_switch(current))
			if(!QDELETED(src))
				feedback = "Не удалось освободить руку. Нужно место в лотке, сумке, на поясе или в кармане."
			return
		if(QDELETED(src) || !can_operate(surgeon))
			return
		if(current == tool)
			feedback = null
			return
		// The requested item may have moved during the insertion delay.
		tools = find_tools()
		if(QDELETED(tool) || !(tool in tools))
			feedback = "Выбранный инструмент больше недоступен."
			return
	var/hand = surgeon.get_held_index_of_item(tool)
	if(hand)
		surgeon.swap_hand(hand)
		feedback = null
		return
	if(surgeon.get_active_held_item())
		var/list/empty_hands = surgeon.get_empty_held_indexes()
		if(!length(empty_hands))
			feedback = "Освободите руку, чтобы взять инструмент."
			return
		surgeon.swap_hand(empty_hands[1])
	var/list/source = tools[tool]
	var/obj/item/container = source["container"]
	if(container && (container.atom_storage?.locked || tool.loc != container))
		return
	tool.attack_hand(surgeon)
	if(QDELETED(src))
		return
	feedback = surgeon.get_active_held_item() == tool ? null : "Инструмент взять не удалось."

/datum/cp13_surgery_field/proc/stow_active_tool_for_switch(obj/item/tool)
	if(!surgeon.canUnEquip(tool))
		return FALSE
	var/list/destinations = find_stow_destinations(tool, nearby_trays())
	if(length(destinations))
		var/kind = destinations[1]
		return stow_tool(kind, REF(destinations[kind]), REF(tool))
	for(var/slot in list(ITEM_SLOT_LPOCKET, ITEM_SLOT_RPOCKET))
		if(!surgeon.get_item_by_slot(slot) && surgeon.equip_to_slot_if_possible(tool, slot, disable_warning = TRUE))
			return surgeon.get_item_by_slot(slot) == tool
	return FALSE

/datum/cp13_surgery_field/proc/stow_tool(kind, target_ref, tool_ref)
	if(!istext(kind) || !istext(target_ref) || !istext(tool_ref))
		return FALSE
	var/obj/item/tool = surgeon.get_active_held_item()
	if(!tool || REF(tool) != tool_ref)
		return FALSE
	var/list/destinations = find_stow_destinations(tool, nearby_trays())
	var/obj/item/container = destinations[kind]
	if(!container || REF(container) != target_ref)
		return FALSE
	var/datum/storage/storage = container.atom_storage
	if(!storage.wait_for_hand_insert(surgeon, tool) || QDELETED(src))
		return FALSE
	// A delayed insert can outlive a hand swap, movement or a change to the inventory.
	if(!can_operate(surgeon) || surgeon.get_active_held_item() != tool || QDELETED(storage))
		return FALSE
	destinations = find_stow_destinations(tool, nearby_trays())
	if(destinations[kind] != container || container.atom_storage != storage)
		return FALSE
	return storage.attempt_insert(tool, surgeon) && tool.loc == storage.real_location

/datum/cp13_surgery_field/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || busy || !can_operate(ui.user))
		return TRUE
	refresh_operations()
	switch(action)
		if("take")
			busy = TRUE
			revision++
			SStgui.update_uis(src)
			take_tool(params["ref"])
			if(!QDELETED(src))
				busy = FALSE
				if(can_operate(surgeon))
					refresh_operations()
			return TRUE
		if("stow")
			busy = TRUE
			revision++
			var/stored = stow_tool(params["kind"], params["ref"], params["tool"])
			if(!QDELETED(src))
				busy = FALSE
				feedback = stored ? null : "Не удалось убрать инструмент в выбранное хранилище."
				if(can_operate(surgeon))
					refresh_operations()
			return TRUE
		if("drop")
			var/obj/item/tool = surgeon.get_active_held_item()
			if(is_field_tool(tool))
				feedback = surgeon.dropItemToGround(tool) ? null : "Инструмент положить не удалось."
				refresh_operations()
			return TRUE
		if("select_zone")
			select_zone(params["zone"])
			return TRUE
		if("submit")
			if(istext(params["step"]))
				submit_stroke(params["revision"], params["points"], params["step"])
			return TRUE

/datum/cp13_surgery_field/proc/submit_stroke(expected_revision, list/points, step_id)
	var/list/option = step_id ? field_steps?[step_id] : (length(operations) ? operations[selected] : null)
	if(!can_operate(surgeon) || !option || expected_revision != revision)
		feedback = "Операционное поле изменилось. Начните жест заново."
		return
	revision++
	accuracy = null
	penalty = null
	var/list/chosen_guide = option["guide"]
	var/target_zone = option["zone"]
	if(chosen_guide)
		var/score = cp13_score_surgery_stroke(points, chosen_guide["points"], chosen_guide["tolerance"], chosen_guide["shape"] == "loop", chosen_guide["directional"])
		if(isnull(score))
			feedback = "Жест не завершён. Пройдите весь контур."
			return
		accuracy = round(score * 100, 0.1)
		penalty = cp13_surgery_gesture_risk(score, catalog_skill, chosen_guide["severity"])
	var/obj/item/held_tool = get_held_surgery_tool()
	var/tool = held_tool || IMPLEMENT_HAND
	var/list/catalog = surgeon.get_surgery_operation_catalog(patient)
	var/list/current = get_field_candidates(target_zone, held_tool, catalog)
	var/list/fresh
	for(var/list/entry as anything in current)
		var/list/details = entry["details"]
		var/list/choice_args = details[3]
		if(details[1] != option["operation"] || details[2] != option["target"] || entry["label"] != option["label"] || choice_args[OPERATION_ACTION] != option["action"])
			continue
		var/datum/surgery_operation/candidate = details[1]
		if(candidate.get_surgery_field_organ(details[2], held_tool, choice_args) == option["organ"])
			fresh = details
			break
	if(!fresh)
		feedback = "Этот этап больше недоступен."
		catalog_expires = 0
		refresh_operations()
		return
	var/datum/surgery_operation/operation = fresh[1]
	var/list/fresh_args = fresh[3]
	var/list/operation_args = fresh_args.Copy()
	zone = target_zone
	limb = patient.get_bodypart(deprecise_zone(zone), include_stumps = TRUE)
	var/list/site = option["site"]
	focused_site = site["id"]
	use_catalog_selection(option, clear_feedback = FALSE)
	operation_args[OPERATION_TARGET_ZONE] = target_zone
	operation_args["cp13_gesture_penalty"] = penalty || 0
	busy = TRUE
	feedback = "Выполняется операция…"
	SStgui.update_uis(src)
	var/result = operation.try_perform(fresh[2], surgeon, tool, operation_args)
	if(!QDELETED(src))
		busy = FALSE
		feedback = (result & ITEM_INTERACT_SUCCESS) ? "Этап выполнен." : ((result & ITEM_INTERACT_FAILURE) ? "Этап провален." : "Этап прерван.")
		operations = null
		if(can_operate(surgeon))
			refresh_operations()

/// Prioritize the main step when a dedicated implement is held.
/proc/cp13_surgery_guide_tool(datum/surgery_operation/operation)
	if(istype(operation, /datum/surgery_operation/limb/incise_skin) || istype(operation, /datum/surgery_operation/limb/incise_organs))
		return TOOL_SCALPEL
	if(istype(operation, /datum/surgery_operation/limb/saw_bones) || istype(operation, /datum/surgery_operation/limb/amputate))
		return TOOL_SAW
	if(istype(operation, /datum/surgery_operation/limb/drill_bones))
		return TOOL_DRILL
	if(istype(operation, /datum/surgery_operation/limb/retract_skin) || istype(operation, /datum/surgery_operation/limb/mechanical_open))
		return TOOL_RETRACTOR
	if(istype(operation, /datum/surgery_operation/limb/clamp_bleeders) || istype(operation, /datum/surgery_operation/limb/unclamp_bleeders))
		return TOOL_HEMOSTAT
	if(istype(operation, /datum/surgery_operation/limb/close_skin))
		return TOOL_CAUTERY
	return null

/// Portable alternatives come from the same implement declarations used by the operations.
/proc/cp13_surgery_item_is_candidate(obj/item/tool)
	if(!istype(tool) || QDELETED(tool) || (tool.item_flags & ABSTRACT))
		return FALSE
	if(tool.item_flags & SURGICAL_TOOL)
		return TRUE
	var/static/list/implements_by_type
	var/static/list/implements_by_behaviour
	if(isnull(implements_by_type))
		var/list/implement_paths = list()
		implements_by_behaviour = list()
		for(var/operation_path in GLOB.operations.operations_by_typepath)
			var/datum/surgery_operation/operation = GLOB.operations.operations_by_typepath[operation_path]
			for(var/implement in operation.implements)
				if(ispath(implement, /obj/item) && implement != /obj/item)
					implement_paths |= implement
				else if(istext(implement) && implement != IMPLEMENT_HAND)
					implements_by_behaviour[implement] = TRUE
		implements_by_type = typecacheof(implement_paths)
	var/sharpness = tool.get_sharpness()
	return !!(implements_by_behaviour[tool.tool_behaviour] || is_type_in_typecache(tool, implements_by_type) \
		|| (sharpness & SHARP_EDGED) || ((sharpness & SHARP_POINTY) && tool.force >= 10) \
		|| tool.get_temperature() >= FIRE_MINIMUM_TEMPERATURE_TO_EXIST)

/// Motion belongs to the operation, so every allowed substitute follows the same route.
/proc/cp13_surgery_motion(datum/surgery_operation/operation, action)
	if(istype(operation, /datum/surgery_operation/limb/organ_manipulation))
		return action == "insert" ? "insert" : "extract"

	var/static/list/motion_by_operation = list(
		// Incisions and cutting.
		/datum/surgery_operation/basic/incise_skin = "line",
		/datum/surgery_operation/limb/incise_skin = "line",
		/datum/surgery_operation/limb/incise_organs = "line",
		/datum/surgery_operation/limb/saw_bones = "saw",
		/datum/surgery_operation/basic/saw_bone = "saw",
		/datum/surgery_operation/limb/amputate = "saw",
		/datum/surgery_operation/limb/amputate/mechanic = "loosen",
		/datum/surgery_operation/limb/drill_bones = "drill",
		/datum/surgery_operation/limb/plastic_surgery = "line",
		/datum/surgery_operation/organ/lobotomy = "line",
		/datum/surgery_operation/organ/lobotomy/mechanic = "tune",
		/datum/surgery_operation/organ/repair/nerve_severing = "line",
		/datum/surgery_operation/organ/repair/lobectomy = "line",
		/datum/surgery_operation/organ/repair/lobectomy/mechanic = "loosen",
		/datum/surgery_operation/organ/repair/hepatectomy = "line",
		/datum/surgery_operation/organ/repair/hepatectomy/mechanic = "loosen",
		/datum/surgery_operation/organ/repair/gastrectomy = "line",
		/datum/surgery_operation/organ/repair/gastrectomy/mechanic = "loosen",

		// Access, bleeding and closure.
		/datum/surgery_operation/limb/retract_skin = "spread",
		/datum/surgery_operation/limb/prepare_cavity = "spread",
		/datum/surgery_operation/organ/asthmatic_bypass = "spread",
		/datum/surgery_operation/limb/clamp_bleeders = "loop",
		/datum/surgery_operation/limb/unclamp_bleeders = "spread",
		/datum/surgery_operation/basic/close_skin = "seal",
		/datum/surgery_operation/limb/close_skin = "seal",
		/datum/surgery_operation/limb/seal_veins = "seal",
		/datum/surgery_operation/limb/repair_puncture = "seal",
		/datum/surgery_operation/basic/viral_bonding = "seal",
		/datum/surgery_operation/organ/repair/coronary_bypass = "connect",
		/datum/surgery_operation/organ/repair/coronary_bypass/mechanic = "connect",
		/datum/surgery_operation/limb/debride = "sweep",
		/datum/surgery_operation/basic/tend_wounds = "seal",
		/datum/surgery_operation/limb/cp13_harvest_pelt = "sweep",
		/datum/surgery_operation/limb/lipoplasty = "sweep",
		/datum/surgery_operation/limb/lipoplasty/mechanic = "loosen",

		// Bones, fixation and replacements.
		/datum/surgery_operation/limb/repair_dislocation = "set",
		/datum/surgery_operation/limb/reset_compound = "set",
		/datum/surgery_operation/limb/repair_hairline = "brace",
		/datum/surgery_operation/limb/repair_compound = "brace",
		/datum/surgery_operation/limb/fix_bones = "brace",
		/datum/surgery_operation/limb/prepare_cranium_repair = "extract",
		/datum/surgery_operation/limb/repair_cranium = "brace",
		/datum/surgery_operation/limb/prosthetic_replacement = "insert",
		/datum/surgery_operation/limb/secure_arbitrary_prosthetic = "brace",
		/datum/surgery_operation/limb/replace_limb = "insert",
		/datum/surgery_operation/limb/augment_bodypart = "insert",
		/datum/surgery_operation/limb/cavity_implant = "insert",
		/datum/surgery_operation/limb/undo_cavity_implant = "extract",
		/datum/surgery_operation/limb/add_dental_implant = "insert",
		/datum/surgery_operation/limb/remove_dental_implant = "extract",
		/datum/surgery_operation/limb/add_plastic = "insert",
		/datum/surgery_operation/basic/implant_removal = "extract",
		/datum/surgery_operation/basic/core_removal = "extract",

		// Electronics, organs, diagnostics and circulation.
		/datum/surgery_operation/limb/mechanical_incision = "loosen",
		/datum/surgery_operation/limb/mechanical_open = "spread",
		/datum/surgery_operation/limb/mechanical_close = "tighten",
		/datum/surgery_operation/limb/mechanic_unwrench = "loosen",
		/datum/surgery_operation/limb/mechanic_wrench = "tighten",
		/datum/surgery_operation/limb/prepare_electronics = "connect",
		/datum/surgery_operation/organ/repair = "tune",
		/datum/surgery_operation/organ/repair/implant/configure_ice = "tune",
		/datum/surgery_operation/organ/brainwash = "tune",
		/datum/surgery_operation/organ/pacify = "tune",
		/datum/surgery_operation/limb/tune_vocal_cords = "tune",
		/datum/surgery_operation/organ/fix_wings = "brace",
		/datum/surgery_operation/limb/bioware = "tune",
		/datum/surgery_operation/limb/bioware/vein_threading = "connect",
		/datum/surgery_operation/limb/bioware/muscled_veins = "brace",
		/datum/surgery_operation/limb/bioware/ligament_hook = "brace",
		/datum/surgery_operation/limb/bioware/ligament_reinforcement = "brace",
		/datum/surgery_operation/limb/bionecrosis = "insert",
		/datum/surgery_operation/limb/autopsy = "sweep",
		/datum/surgery_operation/basic/dissection = "sweep",
		/datum/surgery_operation/limb/filter_blood = "connect",
		/datum/surgery_operation/organ/stomach_pump = "drain",
		/datum/surgery_operation/basic/revival = "shock",
		/datum/surgery_operation/cyberpunk_cpr = "press",
	)
	for(var/datum/surgery_operation/operation_type = operation.type; ispath(operation_type, /datum/surgery_operation); operation_type = operation_type::parent_type)
		if(motion_by_operation[operation_type])
			return motion_by_operation[operation_type]
	return null

/proc/cp13_surgery_motion_has_direction(shape)
	return shape in list("insert", "extract", "drill", "tighten", "loosen", "drain")

/proc/cp13_surgery_tolerance(skill, severity)
	var/static/list/base_tolerance = list(12, 7, 5)
	return base_tolerance[severity] + 3 * clamp(skill, 0, PROFESSIONAL_SKILL_MAX_LEVEL)

/proc/cp13_surgery_error_multiplier(skill)
	return 5 - 4 * clamp(skill, 0, PROFESSIONAL_SKILL_MAX_LEVEL) / PROFESSIONAL_SKILL_MAX_LEVEL

/proc/cp13_surgery_gesture_risk(score, skill, severity)
	var/error_multiplier = cp13_surgery_error_multiplier(skill)
	if(score <= 1 - 1 / error_multiplier)
		return 100
	var/static/list/untrained_risk = list(0, 12, 28)
	var/static/list/risk_reduction = list(0, 4, 6)
	var/risk_floor = max(0, untrained_risk[severity] - skill * risk_reduction[severity])
	var/scaled_error = (1 - score) * error_multiplier
	return min(99.9, round(risk_floor + scaled_error * (100 - risk_floor), 0.1))

/// Landmarks on the medical scanner art, centered at 440 by 880 in the 1000 by 1000 field.
/proc/cp13_surgery_anchor(body_zone)
	switch(body_zone)
		if(BODY_ZONE_HEAD)
			return list(500, 116)
		if(BODY_ZONE_L_ARM)
			return list(601, 308)
		if(BODY_ZONE_R_ARM)
			return list(399, 308)
		if(BODY_ZONE_L_LEG)
			return list(550, 630)
		if(BODY_ZONE_R_LEG)
			return list(450, 630)
	return list(500, 272)

/// Convert the native target into a point on the medical scanner art.
/proc/cp13_surgery_site(datum/surgery_operation/operation, obj/item/organ/organ, operated_zone)
	var/static/list/sites_by_slot = list(
		ORGAN_SLOT_BRAIN = "brain",
		ORGAN_SLOT_BRAIN_CEREBELLUM = "brain",
		ORGAN_SLOT_BRAIN_CNS = "brain",
		ORGAN_SLOT_BRAIN_HIPPOCAMPUS = "brain",
		ORGAN_SLOT_NEURAL_IMPLANT = "neural",
		ORGAN_SLOT_OS = "os",
		ORGAN_SLOT_NETWORK_OS = "os",
		ORGAN_SLOT_OS_MEMORY = "os",
		ORGAN_SLOT_EYES = "eyes",
		ORGAN_SLOT_HUD = "eyes",
		ORGAN_SLOT_EYELID_AUG = "eyes",
		ORGAN_SLOT_EARS = "ears",
		ORGAN_SLOT_TONGUE = "mouth",
		ORGAN_SLOT_VOICE = "voice",
		ORGAN_SLOT_BREATHING_TUBE = "neck",
		ORGAN_SLOT_NECK_AUG = "neck",
		ORGAN_SLOT_LUNGS = "lungs",
		ORGAN_SLOT_HEART = "heart",
		ORGAN_SLOT_HEART_AID = "heart",
		ORGAN_SLOT_LIVER = "liver",
		ORGAN_SLOT_STOMACH = "stomach",
		ORGAN_SLOT_STOMACH_AID = "stomach",
		ORGAN_SLOT_APPENDIX = "appendix",
		ORGAN_SLOT_CHEST_AUG = "chest_implants",
		ORGAN_SLOT_BELLY_AUG = "belly_implants",
		ORGAN_SLOT_SPINE = "spine",
		ORGAN_SLOT_SKIN = "skin",
		ORGAN_SLOT_EXTERNAL_WINGS = "back",
		ORGAN_SLOT_THRUSTERS = "back",
		ORGAN_SLOT_EXTERNAL_SPINES = "spine",
		ORGAN_SLOT_EXTERNAL_TAIL = "tail",
	)
	var/static/list/specialized_sites = list(
		/datum/surgery_operation/basic/revival = "brain",
		/datum/surgery_operation/cyberpunk_cpr = "heart",
		/datum/surgery_operation/limb/tune_vocal_cords = "voice",
		/datum/surgery_operation/limb/add_dental_implant = "mouth",
		/datum/surgery_operation/limb/remove_dental_implant = "mouth",
		/datum/surgery_operation/limb/prepare_cavity = "cavity",
		/datum/surgery_operation/limb/cavity_implant = "cavity",
		/datum/surgery_operation/limb/undo_cavity_implant = "cavity",
		/datum/surgery_operation/limb/filter_blood = "circulation",
		/datum/surgery_operation/limb/cp13_harvest_pelt = "skin",
		/datum/surgery_operation/limb/lipoplasty = "abdomen",
	)
	var/static/list/labels_and_coordinates = list(
		"brain" = list("Мозг", 500, 94, 0.66),
		"neural" = list("Н.О.С. и нейроинтерфейс", 545, 83, 0.62),
		"os" = list("ОС, сетевой модуль и память", 553, 118, 0.62),
		"eyes" = list("Глаза и веки", 505, 130, 0.62),
		"ears" = list("Уши", 455, 131, 0.62),
		"nose" = list("Нос", 501, 146, 0.62),
		"mouth" = list("Рот, язык и зубы", 502, 162, 0.62),
		"voice" = list("Голосовые связки", 495, 190, 0.64),
		"neck" = list("Шея", 549, 188, 0.67),
		"lungs" = list("Лёгкие", 449, 253, 0.78),
		"heart" = list("Сердце", 542, 269, 0.72),
		"liver" = list("Печень", 457, 341, 0.78),
		"stomach" = list("Желудок", 552, 354, 0.78),
		"abdomen" = list("Живот", 502, 398, 0.78),
		"appendix" = list("Аппендикс", 457, 416, 0.65),
		"groin" = list("Пах", 502, 479, 0.68),
		"belly_implants" = list("Брюшные импланты", 558, 445, 0.7),
		"chest_implants" = list("Грудные импланты", 570, 306, 0.7),
		"cavity" = list("Грудная полость", 500, 305, 0.83),
		"circulation" = list("Кровообращение", 493, 348, 0.76),
		"skin" = list("Кожа и подкожный слой", 427, 322, 0.83),
		"spine" = list("Позвоночник", 500, 243, 0.76),
		"back" = list("Спина", 571, 225, 0.76),
		"tail" = list("Хвост", 552, 480, 0.76),
		"l_hand" = list("Левая кисть", 692, 511, 0.77),
		"r_hand" = list("Правая кисть", 308, 511, 0.77),
		"l_foot" = list("Левая стопа", 563, 923, 0.77),
		"r_foot" = list("Правая стопа", 437, 923, 0.77),
	)
	var/site_id = sites_by_slot[organ?.slot]
	for(var/datum/surgery_operation/operation_type = operation.type; !site_id && ispath(operation_type, /datum/surgery_operation); operation_type = operation_type::parent_type)
		site_id = specialized_sites[operation_type]
	if(!site_id)
		// An insertable implant can be placed in either limb. Use the actual chosen limb.
		site_id = organ?.valid_zones ? operated_zone : (organ?.zone || deprecise_zone(operated_zone))
	var/list/location = labels_and_coordinates[site_id]
	if(location)
		return list("id" = site_id, "label" = location[1], "anchor" = list(location[2], location[3]), "scale" = location[4])
	var/body_zone = deprecise_zone(operated_zone)
	return list("id" = body_zone, "label" = capitalize(parse_zone(body_zone)), "anchor" = cp13_surgery_anchor(body_zone), "scale" = 1)

/proc/cp13_surgery_points(shape, list/anchor, arm_slope = 0, scale = 1)
	var/list/offsets = list()
	switch(shape)
		if("line")
			for(var/offset in -72 to 72 step 18)
				offsets += list(list(0, offset))
		if("spread")
			for(var/offset in -88 to 88 step 22)
				offsets += list(list(offset, abs(offset) * 0.25))
		if("loop")
			for(var/angle in 0 to 360 step 30)
				offsets += list(list(cos(angle) * 60, sin(angle) * 67))
		if("saw")
			for(var/index in 0 to 6)
				offsets += list(list(-60 + index * 20, index % 2 ? 17 : -17))
		if("drill")
			for(var/angle in 0 to 360 step 30)
				var/radius = 62 - angle / 7
				offsets += list(list(cos(angle) * radius, sin(angle) * radius))
		if("seal")
			for(var/index in 0 to 8)
				offsets += list(list(index % 2 ? 14 : -14, -64 + index * 16))
		if("set")
			offsets = list(list(-62, -47), list(-42, -46), list(-22, -25), list(0, 0), list(22, 25), list(42, 46), list(62, 47))
		if("brace")
			offsets = list(list(-66, 22), list(-60, -14), list(-34, -46), list(0, -55), list(34, -46), list(60, -14), list(66, 22))
		if("insert")
			offsets = list(list(70, 47), list(47, 42), list(26, 34), list(10, 20), list(0, 0))
		if("extract")
			offsets = list(list(0, 0), list(10, 20), list(26, 34), list(47, 42), list(70, 47))
		if("tighten", "loosen")
			var/direction = shape == "tighten" ? 1 : -1
			for(var/angle in 0 to 240 step 30)
				offsets += list(list(cos(angle * direction) * 54, sin(angle * direction) * 54))
		if("connect")
			offsets = list(list(-66, -28), list(-44, -49), list(-18, -36), list(0, 0), list(18, 36), list(44, 49), list(66, 28))
		if("tune")
			offsets = list(list(-47, -58), list(-32, -40), list(0, -40), list(0, -15), list(33, -15), list(33, 16), list(0, 16), list(0, 39), list(32, 57))
		if("sweep")
			offsets = list(list(-59, -35), list(-15, -52), list(28, -49), list(57, -29), list(35, -4), list(-22, 10), list(-57, 30), list(-32, 54), list(22, 57), list(62, 42))
		if("drain")
			offsets = list(list(0, -24), list(1, 0), list(7, 24), list(22, 44), list(44, 54), list(69, 54))
		if("shock")
			offsets = list(list(-60, 53), list(-24, -10), list(1, 15), list(30, -27), list(52, -13), list(72, -58))
		if("press")
			offsets = list(list(-53, -61), list(-33, -39), list(-19, 8), list(0, 45), list(19, 8), list(33, -39), list(53, -61))
	var/list/points = list()
	for(var/list/offset as anything in offsets)
		var/x = offset[1]
		var/y = offset[2]
		points += list(list(round(anchor[1] + scale * (x + y * arm_slope)), round(anchor[2] + scale * (y - x * arm_slope))))
	return points

/// Score by the length outside the corridor. Require coverage so a shortcut cannot pass as a complete gesture.
/proc/cp13_score_surgery_stroke(list/stroke, list/guide, tolerance, loop = FALSE, directional = FALSE)
	if(!islist(stroke) || length(stroke) < 2 || length(stroke) > CP13_SURGERY_MAX_POINTS || length(guide) < 2)
		return null
	for(var/entry as anything in stroke)
		if(!islist(entry))
			return null
		var/list/point = entry
		if(length(point) != 2 || !isnum(point[1]) || !isnum(point[2]) || point[1] < 0 || point[1] > CP13_SURGERY_FIELD_SIZE || point[2] < 0 || point[2] > CP13_SURGERY_FIELD_SIZE)
			return null
	var/list/start = stroke[1]
	var/list/finish = stroke[length(stroke)]
	var/list/guide_start = guide[1]
	var/list/guide_end = guide[length(guide)]
	var/reach = min(loop ? 28 : 42, tolerance * 1.65)
	var/reach_squared = reach * reach
	if(loop)
		if(cp13_surgery_distance_squared(start, finish) > reach_squared)
			return null
	else
		var/forward = cp13_surgery_distance_squared(start, guide_start) <= reach_squared && cp13_surgery_distance_squared(finish, guide_end) <= reach_squared
		var/reverse = !directional && cp13_surgery_distance_squared(start, guide_end) <= reach_squared && cp13_surgery_distance_squared(finish, guide_start) <= reach_squared
		if(!forward && !reverse)
			return null

	var/guide_length = 0
	for(var/index in 2 to length(guide))
		guide_length += sqrt(cp13_surgery_distance_squared(guide[index - 1], guide[index]))
	var/drawn = 0
	var/outside = 0
	var/tolerance_squared = tolerance * tolerance
	var/list/checkpoints = list()
	for(var/index in 2 to length(stroke))
		var/list/segment_start = stroke[index - 1]
		var/list/segment_end = stroke[index]
		var/segment = sqrt(cp13_surgery_distance_squared(segment_start, segment_end))
		if(segment <= 0)
			continue
		drawn += segment
		if(drawn > CP13_SURGERY_FIELD_SIZE * 3)
			return null
		var/samples = max(1, CEILING(segment / 8, 1))
		for(var/sample in 1 to samples)
			var/fraction = (sample - 0.5) / samples
			var/x = segment_start[1] + (segment_end[1] - segment_start[1]) * fraction
			var/y = segment_start[2] + (segment_end[2] - segment_start[2]) * fraction
			var/distance = INFINITY
			for(var/step_index in 2 to length(guide))
				var/list/a = guide[step_index - 1]
				var/list/b = guide[step_index]
				if((x - a[1]) ** 2 + (y - a[2]) ** 2 <= reach_squared)
					checkpoints |= step_index - 1
				var/dx = b[1] - a[1]
				var/dy = b[2] - a[2]
				var/projection = clamp(((x - a[1]) * dx + (y - a[2]) * dy) / (dx * dx + dy * dy), 0, 1)
				distance = min(distance, (x - a[1] - projection * dx) ** 2 + (y - a[2] - projection * dy) ** 2)
			if(distance > tolerance_squared)
				outside += segment / samples
	var/required_coverage = loop ? 0.9 : 0.75
	if(drawn < guide_length * 0.7 || length(checkpoints) < CEILING((length(guide) - 1) * required_coverage, 1) || (!loop && !(CEILING(length(guide) / 2, 1) in checkpoints)))
		return null
	return clamp(1 - outside / drawn, 0, 1)

/proc/cp13_surgery_distance_squared(list/a, list/b)
	return (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2

#undef CP13_SURGERY_FIELD_SIZE
#undef CP13_SURGERY_MAX_POINTS
