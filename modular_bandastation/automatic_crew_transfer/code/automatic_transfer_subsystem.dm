SUBSYSTEM_DEF(automatic_transfer)
	name = "Automatic Transfer"
	ss_flags = SS_BACKGROUND
	runlevels = RUNLEVEL_GAME
	/// Time when next crew transfer vote will run
	COOLDOWN_DECLARE(automatic_crew_transfer_vote_cooldown)
	/// World time when the current shift will end after a successful vote.
	var/shift_ends_at = 0

/datum/controller/subsystem/automatic_transfer/Initialize()
	if(!CONFIG_GET(flag/enable_automatic_crew_transfer))
		ss_flags |= SS_NO_FIRE
		return SS_INIT_NO_NEED

	if(SSticker.current_state < GAME_STATE_PLAYING)
		RegisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING, PROC_REF(on_round_starting))
	else if(SSticker.current_state == GAME_STATE_PLAYING)
		on_round_starting()

	return SS_INIT_SUCCESS

/datum/controller/subsystem/automatic_transfer/fire(resumed)
	if(COOLDOWN_FINISHED(src, automatic_crew_transfer_vote_cooldown))
		start_crew_transfer_vote()

/datum/controller/subsystem/automatic_transfer/Recover()
	automatic_crew_transfer_vote_cooldown = SSautomatic_transfer.automatic_crew_transfer_vote_cooldown
	shift_ends_at = SSautomatic_transfer.shift_ends_at

/datum/controller/subsystem/automatic_transfer/proc/on_round_starting(datum/controller/subsystem/ticker)
	SIGNAL_HANDLER

	shift_ends_at = 0
	COOLDOWN_START(src, automatic_crew_transfer_vote_cooldown, CONFIG_GET(number/automatic_crew_transfer_vote_delay))

/datum/controller/subsystem/automatic_transfer/proc/start_crew_transfer_vote()
	PRIVATE_PROC(TRUE)

	if(shift_ends_at || SSticker.force_ending)
		return

	SSvote.initiate_vote(/datum/vote/crew_transfer, "Окончание смены", forced = TRUE)
	COOLDOWN_START(src, automatic_crew_transfer_vote_cooldown, CONFIG_GET(number/automatic_crew_transfer_vote_interval))

/datum/controller/subsystem/automatic_transfer/proc/start_shift_end_countdown()
	if(shift_ends_at || SSticker.force_ending || !SSticker.IsRoundInProgress())
		return FALSE
	shift_ends_at = world.time + 15 MINUTES
	priority_announce("Смена завершится через 15 минут.", "Окончание смены", has_important_message = TRUE)
	log_admin("The shift ends in 15 minutes after a successful shift-end vote.")
	return TRUE
