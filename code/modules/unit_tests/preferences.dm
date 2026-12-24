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

	var/starting_dexterity = ATTRIBUTE_DEFAULT + preferences.cp13_level()
	preferences.character_setup_attributes = list(ATTRIBUTE_STRENGTH = 4, ATTRIBUTE_INTELLIGENCE = 4, ATTRIBUTE_CHARISMA = 7, ATTRIBUTE_DEXTERITY = starting_dexterity)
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

	var/datum/job/resident = SSjob.get_job("City Worker")
	TEST_ASSERT(resident, "The resident role must be available.")
	preferences.character_setup_attributes[ATTRIBUTE_CHARISMA] = 6
	preferences.apply_character_setup_to_mind(character.mind)
	TEST_ASSERT_EQUAL(character.mind.level_points, 1, "The leftover biometric point must be restored.")
	preferences.apply_character_role_setup_to_human(character, resident)
	TEST_ASSERT_EQUAL(character.mind.level_points, 1, "The leftover biometric point must survive role setup and spawn.")
	preferences.character_setup_attributes[ATTRIBUTE_CHARISMA] = 7
	var/datum/mind/resident_view = preferences.build_character_role_view(resident)
	TEST_ASSERT_EQUAL(resident_view.level_points, 0, "The resident must start with the fully distributed biometric pool.")
	qdel(resident_view)
	TEST_ASSERT(editor.adjust_role_attribute(list("job" = resident.title, "attribute" = ATTRIBUTE_STRENGTH, "delta" = -1)), "A resident must be able to refund an inherited attribute with no extra role points.")
	TEST_ASSERT(editor.adjust_role_attribute(list("job" = resident.title, "attribute" = ATTRIBUTE_INTELLIGENCE, "delta" = 1)), "The refunded point must be spendable on another attribute.")
	preferences.character_setup_attributes[ATTRIBUTE_STRENGTH] = 5
	preferences.character_setup_attributes[ATTRIBUTE_CHARISMA] = 6
	preferences.character_setup_perks["[SKILL_COOKING]"] = list("1" = 1)
	resident_view = preferences.build_character_role_view(resident)
	TEST_ASSERT_EQUAL(resident_view.get_attribute_base_value(ATTRIBUTE_STRENGTH), 4, "The role must retain its refund relative to updated biometrics.")
	TEST_ASSERT_EQUAL(resident_view.get_attribute_base_value(ATTRIBUTE_INTELLIGENCE), 5, "The role must keep the reassigned point.")
	TEST_ASSERT_EQUAL(resident_view.get_character_perk_rank(SKILL_COOKING, 1), 1, "The role must inherit new biometric ranks that it did not edit.")
	qdel(resident_view)
	preferences.character_setup_attributes[ATTRIBUTE_STRENGTH] = 4
	preferences.character_setup_attributes[ATTRIBUTE_CHARISMA] = 7
	preferences.character_setup_perks -= "[SKILL_COOKING]"

	preferences.character_role_setups[other_agent.title] = list("allocation" = list(
		"attributes" = list(ATTRIBUTE_STRENGTH = 5, ATTRIBUTE_INTELLIGENCE = 4, ATTRIBUTE_SPIRIT = 6, ATTRIBUTE_CHARISMA = 7, ATTRIBUTE_DEXTERITY = starting_dexterity),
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

/// Character setup must expose and equip bilateral implants independently of their default side.
/datum/unit_test/character_setup_mirrored_implants/Run()
	var/list/arm_slots = list(ORGAN_SLOT_LEFT_ARM_AUG = BODY_ZONE_L_ARM, ORGAN_SLOT_RIGHT_ARM_AUG = BODY_ZONE_R_ARM)
	var/list/leg_slots = list(ORGAN_SLOT_LEFT_LEG_AUG = BODY_ZONE_L_LEG, ORGAN_SLOT_RIGHT_LEG_AUG = BODY_ZONE_R_LEG)
	var/list/implants = list(
		/obj/item/organ/cyberimp/arm/strongarm = arm_slots,
		/obj/item/organ/cyberimp/arm/toolkit/toolset = arm_slots,
		/obj/item/organ/cyberimp/arm/smart_link = arm_slots,
		/obj/item/organ/cyberimp/arm/shock_absorber = arm_slots,
		/obj/item/organ/cyberimp/arm/tactile_boost = arm_slots,
		/obj/item/organ/cyberimp/arm/toolkit/grapple_hand = arm_slots,
		/obj/item/organ/cyberimp/arm/toolkit/popup_shield = arm_slots,
		/obj/item/organ/cyberimp/arm/toolkit/modular_hand = arm_slots,
		/obj/item/organ/cyberimp/arm/toolkit/quick_change = arm_slots,
		/obj/item/organ/cyberimp/leg/speed = leg_slots,
		/obj/item/organ/cyberimp/leg/speed/t2 = leg_slots,
		/obj/item/organ/cyberimp/leg/speed/t3 = leg_slots,
		/obj/item/organ/cyberimp/leg/silent_step = leg_slots,
		/obj/item/organ/cyberimp/leg/grip_foot = leg_slots,
		/obj/item/organ/cyberimp/leg/vertical_booster = leg_slots,
		/obj/item/organ/cyberimp/leg/vertical_booster/reinforced = leg_slots,
		/obj/item/organ/cyberimp/leg/lynx_paws = leg_slots,
		/obj/item/organ/cyberimp/leg/skate_foot = leg_slots,
	)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	for(var/implant_type in implants)
		var/list/slots = implants[implant_type]
		var/implant_key = replacetext("[implant_type]", "/", "_")
		for(var/slot_id in slots)
			var/datum/body_modification/cybernetic_implant/modification = GLOB.body_modifications["cyberimp_[slot_id]_[implant_key]"]
			TEST_ASSERT(istype(modification), "[implant_type] is missing from [slot_id] in character setup")
			TEST_ASSERT_EQUAL(modification.body_zone, slots[slot_id], "The modification is listed on the wrong side")
			TEST_ASSERT(modification.apply_to_human(patient, list()), "Could not apply [implant_type] to [slot_id]")
		for(var/slot_id in slots)
			var/obj/item/organ/installed = patient.get_organ_slot(slot_id)
			TEST_ASSERT(istype(installed, implant_type), "Applying a mirrored implant overwrote or missed [slot_id]")
			TEST_ASSERT_EQUAL(installed.bodypart_owner, patient.get_bodypart(slots[slot_id]), "The implant is attached to the wrong limb")
	var/soundhand_key = replacetext("[/obj/item/organ/cyberimp/arm/soundhand]", "/", "_")
	TEST_ASSERT(GLOB.body_modifications["cyberimp_[ORGAN_SLOT_RIGHT_ARM_AUG]_[soundhand_key]"], "Soundhand is missing from its supported side")
	TEST_ASSERT_NULL(GLOB.body_modifications["cyberimp_[ORGAN_SLOT_LEFT_ARM_AUG]_[soundhand_key]"], "Right-only Soundhand was mirrored")

/datum/unit_test/character_setup_morpheus_prostheses/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/datum/species/original_species = patient.dna.species
	var/obj/item/bodypart/original_torso = patient.get_bodypart(BODY_ZONE_CHEST)
	var/obj/item/organ/brain = patient.get_organ_slot(ORGAN_SLOT_BRAIN)
	var/obj/item/organ/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	var/datum/body_modification/bodypart_prosthesis/head = GLOB.body_modifications["head_prosthesis"]
	var/datum/body_modification/bodypart_prosthesis/torso = GLOB.body_modifications["torso_prosthesis"]

	TEST_ASSERT_NOTNULL(head, "Morpheus head is missing from the catalog")
	TEST_ASSERT_NOTNULL(torso, "Morpheus torso is missing from the catalog")
	TEST_ASSERT_EQUAL(head.body_part, "head", "Morpheus head is listed in the wrong zone")
	TEST_ASSERT_EQUAL(torso.body_part, "torso", "Morpheus torso is listed in the wrong zone")
	TEST_ASSERT(head.apply_to_human(patient, head.default_preference_value()), "Could not apply the Morpheus head")
	TEST_ASSERT_EQUAL(patient.get_bodypart(BODY_ZONE_CHEST), original_torso, "Selecting a Morpheus head also replaced the torso")
	TEST_ASSERT(torso.apply_to_human(patient, torso.default_preference_value()), "Could not apply the Morpheus torso")
	TEST_ASSERT(istype(patient.get_bodypart(BODY_ZONE_HEAD), /obj/item/bodypart/head/robot/ipc/prosthesis), "Character did not get a Morpheus head")
	TEST_ASSERT(istype(patient.get_bodypart(BODY_ZONE_CHEST), /obj/item/bodypart/chest/robot/ipc/prosthesis), "Character did not get a Morpheus torso")
	TEST_ASSERT_EQUAL(patient.dna.species, original_species, "Applying prostheses changed the character's species")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_BRAIN), brain, "The original brain was lost")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_HEART), heart, "The original heart was lost")
	TEST_ASSERT_EQUAL(brain.bodypart_owner, patient.get_bodypart(BODY_ZONE_HEAD), "The original brain was not moved into the new head")
	TEST_ASSERT_EQUAL(heart.bodypart_owner, patient.get_bodypart(BODY_ZONE_CHEST), "The original heart was not moved into the new torso")

/datum/unit_test/character_setup_cp13_chassis_variants/Run()
	var/datum/body_modification/bodypart_prosthesis/head = GLOB.body_modifications["head_prosthesis"]
	var/datum/body_modification/bodypart_prosthesis/torso = GLOB.body_modifications["torso_prosthesis"]
	TEST_ASSERT_EQUAL(length(head.get_manufacturers()), 22, "The head variants list is incomplete")
	TEST_ASSERT_EQUAL(length(torso.get_manufacturers()), 13, "The torso variants list is incomplete")
	TEST_ASSERT(!head.preference_value_valid(list("selected_manufacturer" = "Cybersun Industries Heavy")), "A torso-only shell was offered for the head")
	TEST_ASSERT(!torso.preference_value_valid(list("selected_manufacturer" = "Bishop Cybernetics mtr.")), "A head-only shell was offered for the torso")
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/old_head = patient.get_bodypart(BODY_ZONE_HEAD)
	var/datum/preference/body_modifications/preferences = GLOB.preference_entries[/datum/preference/body_modifications]
	var/magnetic_key = "cyberimp_[ORGAN_SLOT_SPINE]_[replacetext("[/obj/item/organ/cyberimp/chest/ipc_upgrade/magnetic]", "/", "_")]"
	var/list/modifications = list()
	modifications[magnetic_key] = list()
	modifications["torso_prosthesis"] = list("selected_manufacturer" = "Cybersun Industries Heavy")
	preferences.apply_to_human(patient, modifications)
	var/obj/item/bodypart/robotic_torso = patient.get_bodypart(BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(robotic_torso.icon, 'modular_bandastation/species/icons/ipc/cybersun_cybersun_redheavy.dmi', "The chosen torso failed to apply")
	TEST_ASSERT(istype(patient.get_organ_slot(ORGAN_SLOT_SPINE), /obj/item/organ/cyberimp/chest/ipc_upgrade/magnetic), "The chassis-dependent module failed because it was selected before the torso")
	TEST_ASSERT_EQUAL(patient.get_bodypart(BODY_ZONE_HEAD), old_head, "The chassis choice unexpectedly replaced the head")
	var/obj/item/organ/tongue/tongue = patient.get_organ_slot(ORGAN_SLOT_TONGUE)
	var/obj/item/organ/cyberimp/mouth/fangs/fangs = allocate(/obj/item/organ/cyberimp/mouth/fangs/feline)
	TEST_ASSERT(fangs.Insert(patient), "Fangs could not be installed in the mouth slot")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_TONGUE, 2), fangs, "Fangs are missing from the mouth")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_TONGUE), tongue, "Installing fangs replaced the tongue")

/datum/unit_test/character_setup_cp13_new_implant_slots/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/tongue = patient.get_organ_slot(ORGAN_SLOT_TONGUE)
	var/obj/item/organ/ears = patient.get_organ_slot(ORGAN_SLOT_EARS)
	var/obj/item/organ/eyes = patient.get_organ_slot(ORGAN_SLOT_EYES)
	var/list/saved_slots = list(
		/obj/item/organ/cyberimp/mouth/fangs/ceramic = "fangs",
		/obj/item/organ/cyberimp/mouth/fangs/powerjaw = "jaw",
		/obj/item/organ/cyberimp/mouth/nasal_filter = "nasal_filter",
		/obj/item/organ/cyberimp/mouth/air_reserve = ORGAN_SLOT_NECK_AUG,
		/obj/item/organ/cyberimp/ears/radio_scanner = "ear_module",
		/obj/item/organ/cyberimp/eyes/sentry = ORGAN_SLOT_EYELID_AUG,
		/obj/item/organ/cyberimp/utility/skull/chitin = ORGAN_SLOT_SKIN,
	)
	for(var/obj/item/organ/implant_type as anything in saved_slots)
		var/saved_slot = saved_slots[implant_type]
		var/implant_key = replacetext("[implant_type]", "/", "_")
		var/datum/body_modification/cybernetic_implant/modification = GLOB.body_modifications["cyberimp_[saved_slot]_[implant_key]"]
		TEST_ASSERT(istype(modification) && modification.apply_to_human(patient, list()), "[implant_type] could not be equipped")
		TEST_ASSERT(istype(patient.get_organ_slot(initial(implant_type.slot), initial(implant_type.slot_index)), implant_type), "[implant_type] installed in an unrelated slot")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_TONGUE), tongue, "The jaw or teeth replaced the tongue")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_EARS), ears, "The radio module replaced the ears")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_EYES), eyes, "The eyelid implant replaced the eyes")

	var/obj/item/organ/cyberimp/mouth/air_reserve/air_reserve = patient.get_organ_slot(ORGAN_SLOT_NECK_AUG)
	air_reserve.ui_action_click()
	TEST_ASSERT(HAS_TRAIT(patient, TRAIT_NOBREATH), "The air reserve did not provide breathing support")
	air_reserve.Remove(patient, special = TRUE)
	TEST_ASSERT(!HAS_TRAIT(patient, TRAIT_NOBREATH), "Removing the air reserve left its breathing support active")

	var/obj/item/organ/cyberimp/mouth/nasal_filter/filter = allocate(/obj/item/organ/cyberimp/mouth/nasal_filter)
	TEST_ASSERT(filter.Insert(patient) && patient.has_smoke_protection(), "A filter in the neck must protect against smoke")
	var/datum/surgery_operation/limb/organ_manipulation/internal/operation = allocate(/datum/surgery_operation/limb/organ_manipulation/internal)
	var/obj/item/organ/cyberimp/mouth/fangs/fangs = allocate(/obj/item/organ/cyberimp/mouth/fangs)
	TEST_ASSERT(!operation.is_insert_available(patient.get_bodypart(BODY_ZONE_HEAD), fangs, BODY_ZONE_PRECISE_MOUTH), "A power jaw must occupy the same surgical position as fangs")
	TEST_ASSERT(!operation.is_insert_available(patient.get_bodypart(BODY_ZONE_HEAD), air_reserve, BODY_ZONE_PRECISE_NECK), "Nasal filters must occupy the same neck slot as air reserves")

	var/mob/living/carbon/human/ipc = allocate(/mob/living/carbon/human/consistent)
	ipc.set_species(/datum/species/ipc, pref_load = TRUE)
	var/obj/item/organ/cyberimp/chest/ipc_upgrade/repair/repair_module = allocate(/obj/item/organ/cyberimp/chest/ipc_upgrade/repair)
	TEST_ASSERT(repair_module.Insert(ipc), "A compatible IPC must accept the repair module")
	TEST_ASSERT_EQUAL(ipc.get_organ_slot(ORGAN_SLOT_SPINE), repair_module, "The repair module must occupy the spine")

/datum/unit_test/character_setup_cp13_os_and_memory_slots/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/cyberimp/brain/neural_interface/neural = allocate(/obj/item/organ/cyberimp/brain/neural_interface)
	TEST_ASSERT(neural.Insert(patient), "The memory test requires a functional neural interface.")
	var/obj/item/organ/cyberimp/brain/operating_system/sandevistan/combat_os = allocate(/obj/item/organ/cyberimp/brain/operating_system/sandevistan)
	var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2/network_os = allocate(/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/t2)
	var/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t3/memory = allocate(/obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk/t3)
	TEST_ASSERT(combat_os.Insert(patient) && network_os.Insert(patient) && memory.Insert(patient), "The two operating systems and Ex-Disk must install together.")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_OS), combat_os, "Installing network chrome replaced the combat OS.")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_NETWORK_OS), network_os, "The network OS is missing from its slot.")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_OS_MEMORY), memory, "Ex-Disk is missing from its slot.")
	TEST_ASSERT_EQUAL(network_os.internal_deck.get_memory_capacity(), 21, "The integrated deck did not pick up its tier and Ex-Disk memory.")
	memory.Remove(patient)
	TEST_ASSERT_EQUAL(network_os.internal_deck.get_memory_capacity(), 9, "The integrated deck retained the removed Ex-Disk capacity.")

/datum/unit_test/character_setup_cp13_linked_jump_energy/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/cyberimp/brain/neural_interface/neural = allocate(/obj/item/organ/cyberimp/brain/neural_interface)
	var/obj/item/organ/cyberimp/leg/vertical_booster/reinforced/left_drive = allocate(/obj/item/organ/cyberimp/leg/vertical_booster/reinforced)
	var/obj/item/organ/cyberimp/leg/vertical_booster/reinforced/right_drive = allocate(/obj/item/organ/cyberimp/leg/vertical_booster/reinforced)
	left_drive.slot = ORGAN_SLOT_LEFT_LEG_AUG
	left_drive.zone = BODY_ZONE_L_LEG
	TEST_ASSERT(neural.Insert(patient) && left_drive.Insert(patient), "The first leg drive needs a functioning neural interface.")
	TEST_ASSERT_EQUAL(left_drive.get_cp13_energy_cost(), 10, "A lone drive must have full cost.")
	TEST_ASSERT(right_drive.Insert(patient), "The right drive could not be installed.")
	TEST_ASSERT_EQUAL(left_drive.get_cp13_energy_cost(), 5, "Matching drives must share energy.")
	var/datum/action/left_action = left_drive.actions[1]
	var/datum/action/right_action = right_drive.actions[1]
	TEST_ASSERT_EQUAL(left_action.owner, patient, "The remaining button did not stay visible.")
	TEST_ASSERT_NULL(right_action.owner, "A paired drive must not have a second button.")
	patient.energy_pool = 8
	TEST_ASSERT(left_drive.try_cp13_implant_energy(), "The pair could not activate with sufficient energy.")
	TEST_ASSERT_EQUAL(patient.energy_pool, 3, "The activation charged the wrong amount.")
	left_drive.Remove(patient)
	TEST_ASSERT_EQUAL(right_drive.get_cp13_energy_cost(), 10, "Detaching the partner must restore full cost.")
	TEST_ASSERT_EQUAL(right_action.owner, patient, "The functioning drive lost its button after the other was removed.")
	TEST_ASSERT(!right_drive.try_cp13_implant_energy(), "A lone drive activated without sufficient energy.")
	TEST_ASSERT_EQUAL(patient.energy_pool, 3, "A rejected activation consumed energy.")


/datum/unit_test/cyberpunk_cryptokeys_follow_engram/Run()
	var/mob/living/carbon/human/original_body = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/new_body = allocate(/mob/living/carbon/human/consistent)
	original_body.mind_initialize()
	var/datum/mind/identity = original_body.mind
	var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
	if(!original_body.has_neural_implant())
		interface.Insert(original_body, special = TRUE)
	var/benn_access = cyberpunk_corporation_access_id(CYBERPUNK_CORP_BENN, "specialist")
	var/datum/cyberspace_cryptokey/device_key = get_cyberpunk_device_key(allocate(/obj/machinery/engrammator))
	original_body.remember_cyberpunk_crypto_key(create_cyberpunk_crypto_access_key(benn_access))
	TEST_ASSERT(identity.remember_cyber_cryptokey(device_key), "The device key should be learned by the mind.")
	TEST_ASSERT(original_body.has_cyberpunk_crypto_exact_access(benn_access), "The original body can use the known corporate key with an interface.")
	TEST_ASSERT(!new_body.has_cyberpunk_crypto_exact_access(benn_access), "Another mind cannot use the known key.")
	var/obj/item/cyberspace_engram_chip/chip = allocate(__IMPLIED_TYPE__)
	TEST_ASSERT(chip.bind_body(original_body), "The chip should bind to the source identity.")

	identity.transfer_to(new_body)
	TEST_ASSERT_EQUAL(chip.get_bound_body(), new_body, "The chip follows its original identity to its new body.")
	var/obj/item/organ/cyberimp/brain/neural_interface/new_interface = new_body.get_neural_interface()
	new_interface?.Remove(new_body, special = TRUE)
	TEST_ASSERT(!new_body.has_cyberpunk_crypto_exact_access(benn_access), "A physical body without an interface cannot present remembered keys.")
	var/datum/cyberspace_session/engram = allocate(__IMPLIED_TYPE__, new_body, CYBERSPACE_MODE_ENGRAM, chip)
	new_body.cyberspace_session = engram
	engram.active = TRUE
	TEST_ASSERT(identity.has_cyber_cryptokey(device_key), "A digital engram can present the remembered device key without an implant.")
	var/obj/item/modular_computer/pda/personal_computer = allocate(__IMPLIED_TYPE__)
	var/datum/computer_file/program/corporate_suite/catalog/catalog = allocate(__IMPLIED_TYPE__)
	catalog.bind_corporation(CYBERPUNK_CORP_BENN)
	TEST_ASSERT(personal_computer.can_install_cyberpunk_corporate_software(CYBERPUNK_CORP_BENN, new_body), "The engram can authorize software using the corporate key without a badge.")
	TEST_ASSERT(personal_computer.store_file(catalog, new_body), "Installation accepts the operator’s key through the file storage check.")
	TEST_ASSERT(!personal_computer.can_install_cyberpunk_corporate_software(CYBERPUNK_CORP_RYAZNOV, new_body), "A key for one corporation must not authorize another.")
	original_body.mind_initialize()
	TEST_ASSERT(!original_body.has_cyberpunk_crypto_exact_access(benn_access), "Reoccupying the old body does not recover the departed identity's keys.")


/datum/unit_test/cyberpunk_demon_disk_transfers_cryptokeys/Run()
	var/mob/living/carbon/human/sender = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	for(var/mob/living/carbon/human/person in list(sender, recipient))
		person.mind_initialize()
		if(!person.has_neural_implant())
			var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
			interface.Insert(person, special = TRUE)

	var/obj/vehicle/sealed/car/cyberpunk/standard_car/car = allocate(__IMPLIED_TYPE__, run_loc_floor_top_right)
	var/datum/cyberpunk_crypto_key/car_key = car.activate_vehicle_ignition()
	var/datum/cyberpunk_crypto_key/corporate_key = create_cyberpunk_crypto_access_key(cyberpunk_corporation_access_id(CYBERPUNK_CORP_BENN, "specialist"))
	var/datum/cyberspace_cryptokey/device_key = new
	device_key.key = device_key.code
	device_key.rights = list("view")
	for(var/datum/cyberpunk_crypto_key/key in list(car_key, corporate_key, device_key))
		sender.remember_cyberpunk_crypto_key(key)

	var/obj/item/cyberdemon_disk/disk = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(disk.download_cryptokeys(sender), "The disk should be able to copy the sender's keys.")
	TEST_ASSERT(disk.download_cryptokeys(sender), "Repeated export should be allowed.")
	TEST_ASSERT_EQUAL(disk.get_stored_cryptokey_count(), 3, "The disk should deduplicate vehicle, role and network keys.")
	var/obj/item/clothing/gloves/cyberdeck/deck = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	TEST_ASSERT(recipient.put_in_inactive_hand(deck), "The recipient should hold the deck with room for the disk.")
	TEST_ASSERT(recipient.put_in_active_hand(disk), "The recipient should take the disk.")
	TEST_ASSERT(deck.insert_demon_disk(disk, recipient), "Inserting the disk into a deck should load the keys into memory.")
	TEST_ASSERT(car.can_start_ignition(recipient), "The transferred vehicle key should authorize the recipient.")
	TEST_ASSERT(recipient.has_cyberpunk_crypto_key(corporate_key), "The transferred corporate key should be accepted.")
	TEST_ASSERT(recipient.has_cyberpunk_crypto_key(device_key, "view") && !recipient.has_cyberpunk_crypto_key(device_key, "control"), "The network key should retain its original rights.")
	TEST_ASSERT_EQUAL(disk.get_stored_cryptokey_count(), 3, "Import should leave the reusable disk intact.")

/datum/unit_test/cyberpunk_selective_memory_archive/Run()
	var/mob/living/carbon/human/sender = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	for(var/mob/living/carbon/human/person in list(sender, recipient))
		person.mind_initialize()
		if(!person.has_neural_implant())
			var/obj/item/organ/cyberimp/brain/neural_interface/interface = allocate(__IMPLIED_TYPE__)
			interface.Insert(person, special = TRUE)
		var/obj/item/organ/cyberimp/brain/operating_system/cyberdeck/implant = allocate(__IMPLIED_TYPE__)
		implant.Insert(person, special = TRUE)
	sender.mind.cyberpunk_memory_notes = list("Share this", "Keep this private")
	sender.mind.citylink_contacts = list("ABCD" = "A contact")
	sender.remember_data("identity:test", list("cyberpunk_kind" = "identity_snapshot", "name" = "Test person", "area" = "Parking", "last_seen_time" = 1, "snapshot" = "Wearing a blue jacket"))
	var/datum/cyberspace_demon/wall/demon = new
	TEST_ASSERT(sender.get_cyberpunk_memory_deck().store_demon(demon, sender), "The archive source must have a directly installed demon.")

	var/obj/item/cyberdemon_disk/disk = allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left)
	var/list/entries = sender.get_cyberpunk_memory_choices()
	for(var/id in entries)
		var/list/entry = entries[id]
		if(entry["label"] == "Keep this private")
			continue
		TEST_ASSERT(disk.store_memory_archive_entry(id, entry, sender), "Selected memory entries should be writable individually.")

	TEST_ASSERT(recipient.put_in_active_hand(disk), "The recipient should take the archive.")
	var/obj/item/clothing/gloves/cyberdeck/deck = recipient.get_cyberpunk_memory_deck()
	TEST_ASSERT(deck.insert_demon_disk(disk, recipient), "Inserting the archive should load its selected records.")
	TEST_ASSERT_EQUAL(length(recipient.mind.cyberpunk_memory_notes), 1, "Only the selected personal note should be copied.")
	TEST_ASSERT("Share this" in recipient.mind.cyberpunk_memory_notes, "The selected note should appear in memory.")
	TEST_ASSERT_EQUAL(recipient.mind.citylink_contacts["ABCD"], "A contact", "A selected number should import as a CityLink contact.")
	var/list/observations = recipient.get_cyberpunk_observations()
	var/list/observation = observations[observations[1]]
	TEST_ASSERT_EQUAL(observation?["snapshot"], "Wearing a blue jacket", "The observation should retain the clothing information.")
	TEST_ASSERT_EQUAL(length(deck.demons), 1, "A selected demon should be copied into the internal deck.")
	disk.load_memory_archive(recipient)
	TEST_ASSERT_EQUAL(length(deck.demons), 1, "Reloading the archive must not duplicate demons.")
