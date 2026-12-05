/// Requires all preferences to implement required methods.
/datum/unit_test/preferences_implement_everything

/datum/unit_test/preferences_implement_everything/Run()
	var/datum/preferences/preferences = new(new /datum/client_interface)
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human/consistent)

	for (var/preference_type in GLOB.preference_entries)
		var/datum/preference/preference = GLOB.preference_entries[preference_type]
		if (preference.savefile_identifier == PREFERENCE_CHARACTER)
			preference.apply_to_human(human, preference.create_informed_default_value(preferences))

		if (istype(preference, /datum/preference/choiced))
			var/datum/preference/choiced/choiced_preference = preference
			choiced_preference.init_possible_values()

		// Smoke-test is_valid
		preference.is_valid(TRUE)
		preference.is_valid("string")
		preference.is_valid(100)
		preference.is_valid(list(1, 2, 3))

/// Requires all preferences to have a valid, unique savefile_identifier.
/datum/unit_test/preferences_valid_savefile_key

/datum/unit_test/preferences_valid_savefile_key/Run()
	var/list/known_savefile_keys = list()

	for (var/preference_type in GLOB.preference_entries)
		var/datum/preference/preference = GLOB.preference_entries[preference_type]
		if (!istext(preference.savefile_key))
			TEST_FAIL("[preference_type] has an invalid savefile_key.")

		if (preference.savefile_key in known_savefile_keys)
			TEST_FAIL("[preference_type] has a non-unique savefile_key `[preference.savefile_key]`!")

		known_savefile_keys += preference.savefile_key

/// Requires all main features have a main_feature_name
/datum/unit_test/preferences_valid_main_feature_name

/datum/unit_test/preferences_valid_main_feature_name/Run()
	for (var/preference_type in GLOB.preference_entries)
		var/datum/preference/choiced/preference = GLOB.preference_entries[preference_type]
		if (!istype(preference))
			continue

		if (preference.category != PREFERENCE_CATEGORY_FEATURES && preference.category != PREFERENCE_CATEGORY_CLOTHING)
			continue

		TEST_ASSERT(!isnull(preference.main_feature_name), "Preference [preference_type] does not have a main_feature_name set!")

/// Validates that every choiced preference with should_generate_icons implements icon_for,
/// and that every one that doesn't, doesn't.
/datum/unit_test/preferences_should_generate_icons_sanity

/datum/unit_test/preferences_should_generate_icons_sanity/Run()
	for (var/preference_type in GLOB.preference_entries)
		var/datum/preference/choiced/choiced_preference = GLOB.preference_entries[preference_type]
		if (!istype(choiced_preference) || choiced_preference.abstract_type == preference_type)
			continue

		var/list/values = choiced_preference.get_choices()

		if (choiced_preference.should_generate_icons)
			for (var/value in values)
				var/icon = choiced_preference.icon_for(value)
				TEST_ASSERT(istype(icon, /datum/universal_icon) || ispath(icon), "[preference_type] gave [icon] as an icon for [value], which is not a valid value")
		else
			var/errored = FALSE

			try
				choiced_preference.icon_for(values[1])
			catch
				errored = TRUE

			TEST_ASSERT(errored, "[preference_type] implemented icon_for, but does not have should_generate_icons = TRUE")

/datum/unit_test/cyberpunk_city_role_merge/Run()
	TEST_ASSERT_NULL(SSjob.get_job("Government Officer"), "The separate government officer must be removed.")
	TEST_ASSERT_NULL(SSjob.get_job("Criminal Contractor"), "The separate contractor must be removed.")
	var/datum/job/councilor = SSjob.get_job(cyb_active_job_title("Government Officer"))
	var/datum/job/resident = SSjob.get_job(cyb_active_job_title("Criminal Contractor"))
	TEST_ASSERT(istype(councilor, /datum/job/cyberpunk/councilor) && istype(resident, /datum/job/cyberpunk/city_worker), "Retired job titles must resolve to their replacements.")

	var/mob/living/carbon/human/council_member = allocate(/mob/living/carbon/human/consistent)
	council_member.mind_initialize()
	council_member.mind.set_assigned_role(councilor)
	council_member.equipOutfit(/datum/outfit/job/cyberpunk_councilor)
	councilor.apply_cyberpunk_role_grants(council_member, card_only = TRUE)
	var/obj/item/card/id/id_card = council_member.get_idcard(FALSE)
	TEST_ASSERT(id_card, "The council loadout must provide an ID for its policy keys.")
	for(var/access in list("government:all", "city:council", "city:police", "corp:heads"))
		TEST_ASSERT(id_card.has_cyberpunk_crypto_exact_access(access), "The council must inherit the [access] key.")
	TEST_ASSERT(council_member.get_cyberpunk_city_emergency_vote_eligible(), "The council member must still retain the emergency vote.")

	var/mob/living/carbon/human/civilian = allocate(/mob/living/carbon/human/consistent)
	civilian.mind_initialize()
	civilian.mind.set_assigned_role(resident)
	var/datum/cyberpunk_contract/grey_contract = allocate(__IMPLIED_TYPE__)
	grey_contract.status = CYBERPUNK_CONTRACT_CREATED
	grey_contract.legal = FALSE
	grey_contract.public_contract = TRUE
	grey_contract.creator_character_key = grey_contract.user_character_key(council_member)
	TEST_ASSERT(grey_contract.can_accept(civilian), "A civilian must be able to accept a public off-ledger contract.")
	TEST_ASSERT(!civilian.get_cyberpunk_city_emergency_vote_eligible(), "A civilian must not inherit a seat on the council.")

/datum/unit_test/cyberpunk_role_allocations/Run()
	var/datum/client_interface/test_client = allocate(/datum/client_interface)
	var/datum/preferences/preferences = allocate(/datum/preferences, test_client)
	preferences.path = null
	var/datum/preference_middleware/jobs/editor = locate() in preferences.middleware
	var/datum/job/agent = SSjob.get_job("Benn Agent")
	var/datum/job/other_agent = SSjob.get_job("Ryaznov Agent")
	TEST_ASSERT(editor && agent && other_agent, "CP13 role settings require the live middleware and both jobs.")
	TEST_ASSERT_EQUAL(agent.spawn_positions, 19, "Benn must have nineteen roundstart agent slots.")
	TEST_ASSERT_EQUAL(agent.total_positions, 19, "Benn must have nineteen total agent slots.")
	TEST_ASSERT_EQUAL(agent.get_cyberpunk_role_attribute_points(), 2, "Benn agents receive two additional attribute points.")
	TEST_ASSERT_EQUAL(other_agent.get_cyberpunk_role_attribute_points(), 1, "Ryaznov agents receive one additional attribute point.")
	TEST_ASSERT_EQUAL(agent.cyberpunk_role_professional_skill_points, 4, "Benn agents receive four additional professional points.")

	preferences.character_setup_attributes = list(ATTRIBUTE_STRENGTH = 4, ATTRIBUTE_INTELLIGENCE = 4)
	preferences.character_setup_perks = list("[SKILL_SURGERY]" = list("1" = 1))
	TEST_ASSERT(!editor.adjust_role_attribute(list("job" = agent.title, "attribute" = ATTRIBUTE_STRENGTH, "delta" = 1)), "Redistribution must conserve the normal and role points.")
	for(var/index in 1 to 2)
		TEST_ASSERT(editor.adjust_role_attribute(list("job" = agent.title, "attribute" = ATTRIBUTE_INTELLIGENCE, "delta" = -1)), "Agent should be able to refund a point from the inherited Intelligence.")
		TEST_ASSERT(editor.adjust_role_attribute(list("job" = agent.title, "attribute" = ATTRIBUTE_STRENGTH, "delta" = 1)), "Agent should be able to spend the point on Strength.")
		TEST_ASSERT(editor.adjust_role_attribute(list("job" = other_agent.title, "attribute" = ATTRIBUTE_STRENGTH, "delta" = -1)), "The other agent should be able to refund inherited Strength.")
		TEST_ASSERT(editor.adjust_role_attribute(list("job" = other_agent.title, "attribute" = ATTRIBUTE_INTELLIGENCE, "delta" = 1)), "The other agent should be able to spend the point on Intelligence.")

	TEST_ASSERT(editor.adjust_role_perk(list("job" = agent.title, "skill" = "[SKILL_SURGERY]", "perk_index" = 1, "delta" = -1)), "A role can refund a rank bought in biometrics.")
	TEST_ASSERT(editor.adjust_role_perk(list("job" = agent.title, "skill" = "[SKILL_CHEMISTRY]", "perk_index" = 1, "delta" = 1)), "A role can spend its points on another skill.")

	var/list/save_data = list()
	preferences.save_character_setup_data(save_data)
	preferences.load_character_setup_data(save_data)
	var/mob/living/carbon/human/character = allocate(/mob/living/carbon/human/consistent)
	character.mind_initialize()
	preferences.apply_character_setup_to_mind(character.mind)
	preferences.apply_character_role_setup_to_human(character, agent)
	TEST_ASSERT_EQUAL(character.mind.get_attribute_base_value(ATTRIBUTE_STRENGTH), 6, "Agent override must replace Strength at spawn.")
	TEST_ASSERT_EQUAL(character.mind.get_attribute_base_value(ATTRIBUTE_INTELLIGENCE), 3, "Agent override must replace Intelligence at spawn.")
	TEST_ASSERT_EQUAL(character.mind.get_character_perk_rank(SKILL_SURGERY, 1), 0, "A refunded inherited perk must remain empty on the agent.")
	TEST_ASSERT_EQUAL(character.mind.get_character_perk_rank(SKILL_CHEMISTRY, 1), 1, "The agent's new perk must survive the save and spawn.")
	preferences.apply_character_role_setup_to_human(character, other_agent)
	TEST_ASSERT_EQUAL(character.mind.get_attribute_base_value(ATTRIBUTE_STRENGTH), 3, "The other agent must load its own Strength setup.")
	TEST_ASSERT_EQUAL(character.mind.get_attribute_base_value(ATTRIBUTE_INTELLIGENCE), 6, "The other agent must load its own Intelligence setup.")
	TEST_ASSERT_EQUAL(preferences.character_setup_attributes[ATTRIBUTE_STRENGTH], 4, "The shared biometric setup must stay independent.")
	TEST_ASSERT_EQUAL(preferences.character_setup_attributes[ATTRIBUTE_INTELLIGENCE], 4, "The shared biometric setup must stay independent.")

	preferences.character_role_setups[other_agent.title] = list("allocation" = list(
		"attributes" = list(ATTRIBUTE_STRENGTH = 5, ATTRIBUTE_INTELLIGENCE = 4, ATTRIBUTE_SPIRIT = 6),
		"perks" = preferences.character_setup_perks.Copy(),
	))
	var/datum/mind/adjusted_view = preferences.build_character_role_view(other_agent)
	TEST_ASSERT_EQUAL(adjusted_view.get_attribute_base_value(ATTRIBUTE_SPIRIT), ATTRIBUTE_DEFAULT, "The editor must reclaim the surplus Spirit point from an older Ryaznov allocation.")
	TEST_ASSERT_EQUAL(adjusted_view.level_points, 0, "The corrected allocation must use the current budget.")
	qdel(adjusted_view)
	preferences.apply_character_role_setup_to_human(character, other_agent)
	TEST_ASSERT_EQUAL(character.mind.get_attribute_base_value(ATTRIBUTE_SPIRIT), ATTRIBUTE_DEFAULT, "Spawn must apply the corrected allocation.")
	TEST_ASSERT_EQUAL(character.mind.get_character_perk_rank(SKILL_SURGERY, 1), 1, "Correcting the attribute budget must preserve a valid chosen perk.")

	preferences.exp[agent.title] = 600
	preferences.exp[other_agent.title] = 6000
	TEST_ASSERT(preferences.is_character_role_newcomer(agent), "Ten hours exactly must keep the newcomer flag.")
	TEST_ASSERT(!editor.set_role_newcomer(list("job" = agent.title, "active" = FALSE)), "The server must reject early opt-out.")
	preferences.exp[agent.title] = 601
	TEST_ASSERT(editor.set_role_newcomer(list("job" = agent.title, "active" = FALSE)), "Opt-out must work after ten hours.")
	TEST_ASSERT(!preferences.is_character_role_newcomer(agent), "Opt-out must take effect for this role.")
	TEST_ASSERT(editor.set_role_newcomer(list("job" = agent.title, "active" = TRUE)), "The player can opt back in below one hundred hours.")
	preferences.exp[agent.title] = 5999
	TEST_ASSERT(preferences.is_character_role_newcomer(agent), "Hours in another role must not remove the flag.")
	preferences.exp[agent.title] = 6000
	TEST_ASSERT(!preferences.is_character_role_newcomer(agent), "The flag must clear at one hundred hours.")
	TEST_ASSERT(!editor.set_role_newcomer(list("job" = agent.title, "active" = TRUE)), "The server must reject opt-in after one hundred hours.")

	var/datum/job/councilor = SSjob.get_job("Council Member")
	TEST_ASSERT(councilor, "Council Member must be available for the newcomer check.")
	preferences.exp[councilor.title] = 0
	TEST_ASSERT(isnull(preferences.get_character_role_newcomer_state(councilor)), "Council members must not receive a newcomer setting.")
	preferences.exp[councilor.title] = 601
	TEST_ASSERT(!editor.set_role_newcomer(list("job" = councilor.title, "active" = TRUE)), "Council members must not be able to enable newcomer status.")
