/datum/preference/text/flavor_text
	category = PREFERENCE_CATEGORY_NON_CONTEXTUAL
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "flavor_text"
	maximum_value_length = MAX_FLAVOR_LEN

/datum/preference/text/flavor_text/is_valid(value, datum/preferences/preferences)
	return istext(value) && length_char(value) < maximum_value_length

/datum/preference/text/flavor_text/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	target.dna.features["flavor_text"] = value

/datum/preference/text/silicon_flavor_text
	category = PREFERENCE_CATEGORY_NON_CONTEXTUAL
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "silicon_flavor_text"
	maximum_value_length = MAX_FLAVOR_LEN
	// This does not get a apply_to_human proc, this is read directly in silicon/robot/examine.dm

/datum/preference/text/silicon_flavor_text/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return FALSE // To prevent the not-implemented runtime

/// Only public, direct image links. Never fetch player-supplied URLs on the game server.
/proc/cp13_profile_image_url(url)
	if(!istext(url) || !length(url) || length(url) > 512 || findtext(url, "\n"))
		return FALSE
	var/static/regex/allowed = regex(@"^https://(i\.imgur\.com|i\.ibb\.co|i\.postimg\.cc|files\.catbox\.moe)/([a-z0-9_-]+/)*[a-z0-9_-][a-z0-9_.%-]*\.(png|jpe?g|webp|gif)$", "i")
	return !!allowed.Find(url)

/mob/living/carbon/human
	/// Per-body profile, independent of the owner's currently selected save slot.
	var/list/examine_profile

/datum/preference/text/profile_image
	abstract_type = /datum/preference/text/profile_image
	category = PREFERENCE_CATEGORY_NON_CONTEXTUAL
	savefile_identifier = PREFERENCE_CHARACTER
	randomize_by_default = FALSE
	can_randomize = FALSE
	should_update_preview = FALSE
	maximum_value_length = 8208
	var/max_links = 1

/datum/preference/text/profile_image/deserialize(input, datum/preferences/preferences)
	if(!istext(input) || length(input) >= maximum_value_length)
		return null
	var/list/links = list()
	for(var/line in splittext(input, "\n"))
		var/url = trim(line)
		if(!length(url))
			continue
		if(!cp13_profile_image_url(url))
			return null
		links |= url
		if(length(links) > max_links + (max_links > 1 ? 2 * clamp(preferences?.parent?.get_donator_level() || 0, 0, 5) : 0))
			return null
	return jointext(links, "\n")

/datum/preference/text/profile_image/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	if(!length(value))
		LAZYREMOVE(target.examine_profile, savefile_key)
		return
	LAZYSET(target.examine_profile, savefile_key, max_links == 1 ? value : splittext(value, "\n"))

/datum/preference/text/profile_image/headshot
	savefile_key = "profile_headshot"

/datum/preference/text/profile_image/art
	savefile_key = "profile_art"
	max_links = 6

/datum/preference/text/profile_image/nsfw_headshot
	savefile_key = "nsfw_headshot"

/datum/preference/text/profile_image/nsfw_art
	savefile_key = "nsfw_art"
	max_links = 6

/datum/preference/text/nsfw_flavor_text
	category = PREFERENCE_CATEGORY_NON_CONTEXTUAL
	savefile_identifier = PREFERENCE_CHARACTER
	savefile_key = "nsfw_flavor_text"
	maximum_value_length = MAX_FLAVOR_LEN
	randomize_by_default = FALSE
	can_randomize = FALSE
	should_update_preview = FALSE

/datum/preference/text/nsfw_flavor_text/is_valid(value, datum/preferences/preferences)
	return istext(value) && length_char(value) < maximum_value_length

/datum/preference/text/nsfw_flavor_text/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	if(length(value))
		LAZYSET(target.examine_profile, savefile_key, value)
	else
		LAZYREMOVE(target.examine_profile, savefile_key)
