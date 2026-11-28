#define CHOICE_END_SHIFT "Завершить смену"
#define CHOICE_CONTINUE "Продолжить игру"

/datum/vote/crew_transfer
	name = "Окончание смены"
	default_choices = list(
		CHOICE_END_SHIFT,
		CHOICE_CONTINUE,
	)
	default_message = "При выборе окончания смены раунд завершится через 15 минут."

/datum/vote/crew_transfer/toggle_votable()
	CONFIG_SET(flag/allow_crew_transfer_vote, !CONFIG_GET(flag/allow_crew_transfer_vote))

/datum/vote/crew_transfer/is_config_enabled()
	return CONFIG_GET(flag/allow_crew_transfer_vote)

/datum/vote/crew_transfer/can_be_initiated(forced)
	. = ..()
	if(. != VOTE_AVAILABLE)
		return .

	switch(SSticker.current_state)
		if(GAME_STATE_PLAYING)
			if(SSautomatic_transfer.shift_ends_at || SSticker.force_ending)
				return "Раунд уже завершается."

			return VOTE_AVAILABLE
		if(GAME_STATE_FINISHED)
			return "Раунд уже закончен."
		else
			return "Раунд еще не начался."

/datum/vote/crew_transfer/finalize_vote(winning_option)
	switch(winning_option)
		if(CHOICE_CONTINUE)
			return
		if(CHOICE_END_SHIFT)
			SSautomatic_transfer.start_shift_end_countdown()
			return
		else
			CRASH("[type] wasn't passed a valid winning choice. (Got: [winning_option || "null"])")

#undef CHOICE_END_SHIFT
#undef CHOICE_CONTINUE
