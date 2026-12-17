GLOBAL_VAR_INIT(OOC_COLOR, null)//If this is null, use the CSS for OOC. Otherwise, use a custom colour.
GLOBAL_VAR_INIT(normal_ooc_colour, "#002eb8")

///talking in OOC uses this
/client/verb/ooc(msg as text)
	set name = VERB_OOC

	if(GLOB.say_disabled) //This is here to try to identify lag problems
		to_chat(usr, span_danger("Общение было заблокировано администрацией."))
		return

	var/client_initalized = VALIDATE_CLIENT_INITIALIZATION(src)
	if(isnull(mob) || !client_initalized)
		if(!client_initalized)
			unvalidated_client_error() // we only want to throw this warning message when it's directly related to client failure.

		to_chat(usr, span_warning("Failed to send your OOC message. You attempted to send the following message:\n[span_big(msg)]"))
		return

	if(isnull(holder))
		if(!GLOB.ooc_allowed)
			to_chat(src, span_danger("OOC is globally muted."))
			return
		if(!GLOB.dooc_allowed && (mob.stat == DEAD))
			to_chat(usr, span_danger("OOC for dead mobs has been turned off."))
			return
		if(prefs.muted & MUTE_OOC)
			to_chat(src, span_danger("You cannot use OOC (muted)."))
			return
	if(is_banned_from(ckey, "OOC"))
		to_chat(src, span_danger("You have been banned from OOC."))
		return
	if(QDELETED(src))
		return

	msg = trim(copytext_char(sanitize(msg), 1, MAX_MESSAGE_LEN))
	var/raw_msg = msg

	var/list/filter_result = is_ooc_filtered(msg)
	if (!CAN_BYPASS_FILTER(usr) && filter_result)
		REPORT_CHAT_FILTER_TO_USER(usr, filter_result)
		log_filter("OOC", msg, filter_result)
		return

	// Protect filter bypassers from themselves.
	// Demote hard filter results to soft filter results if necessary due to the danger of accidentally speaking in OOC.
	var/list/soft_filter_result = filter_result || is_soft_ooc_filtered(msg)

	if (soft_filter_result)
		if(tgui_alert(usr,"Your message contains \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\". \"[soft_filter_result[CHAT_FILTER_INDEX_REASON]]\", Are you sure you want to say it?", "Soft Blocked Word", list("Yes", "No")) != "Yes")
			return
		message_admins("[ADMIN_LOOKUPFLW(usr)] has passed the soft filter for \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\" they may be using a disallowed term. Message: \"[html_encode(msg)]\"")
		log_admin_private("[key_name(usr)] has passed the soft filter for \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\" they may be using a disallowed term. Message: \"[msg]\"")

	if(!msg)
		return

	msg = emoji_parse(msg)

	if(SSticker.HasRoundStarted() && ((msg[1] in list(".",";",":","#")) || findtext_char(msg, "say", 1, 5)))
		if(tgui_alert(usr,"Your message \"[raw_msg]\" looks like it was meant for in game communication, say it in OOC?", "Meant for OOC?", list("Yes", "No")) != "Yes")
			return

	if(!holder)
		if(handle_spam_prevention(msg,MUTE_OOC))
			return
		if(findtext(msg, "byond://"))
			to_chat(src, span_boldannounce("Advertising other servers is not allowed."))
			log_admin("[key_name(src)] has attempted to advertise in OOC: [msg]")
			message_admins("[key_name_admin(src)] has attempted to advertise in OOC: [msg]")
			return

	if(!(get_chat_toggles(src) & CHAT_OOC))
		to_chat(src, span_danger("You have OOC muted."))
		return

	mob.log_talk(raw_msg, LOG_OOC)
	// BANDASTATION EDIT START: CHAT BADGES REPLACE
	var/keyname = get_ooc_badged_name()
	/*
	var/keyname = key
	var/list/key_tags
	var/key_prefix = ""
	var/visible_unlock = prefs.unlock_content && (prefs.toggles & MEMBER_PUBLIC)

	// heart first lol
	if(prefs.hearted)
		LAZYADD(key_tags, "emoji-heart")
	if(visible_unlock)
		LAZYADD(key_tags, "byond_member")

	if(LAZYLEN(key_tags))
		var/datum/asset/spritesheet_batched/chat/sheet = get_asset_datum(/datum/asset/spritesheet_batched/chat)
		for(var/icon_name in key_tags)
			key_prefix = "[key_prefix][sheet.icon_tag(icon_name)]"
		key_prefix = "<span style='vertical-align: text-top; padding-right: 0.2em'>[key_prefix]</span>"

	keyname = "[key_prefix][keyname]"

	if(visible_unlock)
		keyname = "<font color='[prefs.read_preference(/datum/preference/color/ooc_color) || GLOB.normal_ooc_colour]'>[keyname]</font>"
	*/
	// BANDASTATION EDIT END: CHAT BADGES REPLACE

	//The linkify span classes and linkify=TRUE below make ooc text get clickable chat href links if you pass in something resembling a url
	for(var/client/receiver as anything in GLOB.clients)
		if(!receiver.prefs) // Client being created or deleted. Despite all, this can be null.
			continue
		if(!(get_chat_toggles(receiver) & CHAT_OOC))
			continue
		if(holder?.fakekey in receiver.prefs.ignoring)
			continue
		var/avoid_highlight = receiver == src
		if(holder)
			if(!holder.fakekey || receiver.holder)
				if(check_rights_for(src, R_ADMIN))
					var/ooc_color = ooc_colour ? ooc_colour : prefs.read_preference(/datum/preference/color/ooc_color)
					to_chat(receiver, span_adminooc("[CONFIG_GET(flag/allow_admin_ooccolor) && ooc_color ? "<font color=[ooc_color]>" :"" ][span_prefix("OOC:")] <EM>[keyname][holder.fakekey ? "/([holder.fakekey])" : ""]:</EM> <span class='message linkify'>[msg]</span>"), avoid_highlighting = avoid_highlight)
				else
					to_chat(receiver, span_adminobserverooc(span_prefix("OOC:</span> <EM>[keyname][holder.fakekey ? "/([holder.fakekey])" : ""]:</EM> <span class='message linkify'>[msg]")), avoid_highlighting = avoid_highlight)
			else
				if(GLOB.OOC_COLOR)
					to_chat(receiver, "<span class='oocplain'><font color='[GLOB.OOC_COLOR]'><b>[span_prefix("OOC:")] <EM>[holder.fakekey ? holder.fakekey : key]:</EM> <span class='message linkify'>[msg]</span></b></font></span>", avoid_highlighting = avoid_highlight)
				else
					to_chat(receiver, span_ooc(span_prefix("OOC:</span> <EM>[holder.fakekey ? holder.fakekey : key]:</EM> <span class='message linkify'>[msg]")), avoid_highlighting = avoid_highlight)

		else if(!(key in receiver.prefs.ignoring))
			if(ooc_colour)
				to_chat(receiver, "<span class='oocplain'><font color='[ooc_colour]'><b>[span_prefix("OOC:")] <EM>[keyname]:</EM> <span class='message linkify'>[msg]</span></b></font></span>", avoid_highlighting = avoid_highlight)
			else if(GLOB.OOC_COLOR)
				to_chat(receiver, "<span class='oocplain'><font color='[GLOB.OOC_COLOR]'><b>[span_prefix("OOC:")] <EM>[keyname]:</EM> <span class='message linkify'>[msg]</span></b></font></span>", avoid_highlighting = avoid_highlight)
			else
				to_chat(receiver, span_ooc(span_prefix("OOC:</span> <EM>[keyname]:</EM> <span class='message linkify'>[msg]")), avoid_highlighting = avoid_highlight)


/proc/toggle_ooc(toggle = null)
	if(toggle != null) //if we're specifically en/disabling ooc
		if(toggle != GLOB.ooc_allowed)
			GLOB.ooc_allowed = toggle
		else
			return
	else //otherwise just toggle it
		GLOB.ooc_allowed = !GLOB.ooc_allowed
	to_chat(world, "<span class='oocplain'><B>The OOC channel has been globally [GLOB.ooc_allowed ? "enabled" : "disabled"].</B></span>")

/proc/toggle_dooc(toggle = null)
	if(toggle != null)
		if(toggle != GLOB.dooc_allowed)
			GLOB.dooc_allowed = toggle
		else
			return
	else
		GLOB.dooc_allowed = !GLOB.dooc_allowed

/client/proc/set_ooc()
	set name = "Set Player OOC Color"
	set desc = "Modifies player OOC Color"
	set category = "Server"
	if(IsAdminAdvancedProcCall())
		return

ADMIN_VERB(set_ooc_color, R_FUN, "Set Player OOC Color", "Modifies the global OOC color.", ADMIN_CATEGORY_SERVER)
	var/newColor = tgui_color_picker(user, "Please select the new player OOC color.", "OOC color")
	if(isnull(newColor))
		return
	var/new_color = sanitize_color(newColor)
	message_admins("[key_name_admin(user)] has set the players' ooc color to [new_color].")
	log_admin("[key_name_admin(user)] has set the player ooc color to [new_color].")
	GLOB.OOC_COLOR = new_color

/client/proc/reset_ooc()
	set name = "Reset Player OOC Color"
	set desc = "Returns player OOC Color to default"
	set category = "Server"
	if(IsAdminAdvancedProcCall())
		return

ADMIN_VERB(reset_ooc_color, R_FUN, "Reset Player OOC Color", "Returns player OOC color to default.", ADMIN_CATEGORY_SERVER)
	if(tgui_alert(user, "Are you sure you want to reset the OOC color of all players?", "Reset Player OOC Color", list("Yes", "No")) != "Yes")
		return
	message_admins("[key_name_admin(user)] has reset the players' ooc color.")
	log_admin("[key_name_admin(user)] has reset player ooc color.")
	GLOB.OOC_COLOR = null

//Checks admin notice
/client/verb/admin_notice()
	set name = "Adminnotice"
	set category = "Admin"
	set desc = "Check the admin notice if it has been set"

	if(GLOB.admin_notice)
		to_chat(src, "[span_boldnotice("Admin Notice:")]\n \t [GLOB.admin_notice]")
	else
		to_chat(src, span_notice("There are no admin notices at the moment."))

/client/verb/motd()
	set name = "MOTD"
	set category = "OOC"
	set desc ="Check the Message of the Day"

	var/motd = global.config.motd
	if(motd)
		to_chat(src, "<span class='infoplain'><div class=\"motd\">[motd]</div></span>", handle_whitespace=FALSE)
	else
		to_chat(src, span_notice("The Message of the Day has not been set."))

/client/verb/codex()
	set name = "КОДЕКС"
	set category = "OOC"
	set desc = "Открыть Кодекс"

	if(!mob)
		return
	var/static/datum/codex/codex = new
	codex.ui_interact(mob)

/datum/codex
	var/static/list/codex_entries

/datum/codex/ui_state()
	return GLOB.always_state

/datum/codex/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Codex", "КОДЕКС")
		ui.open()

/datum/codex/ui_static_data(mob/user)
	return list(
		"blocks" = get_codex_entries(),
	)

/datum/codex/ui_data(mob/user)
	return list("keybindings" = user.client?.prefs?.key_bindings || list())

/datum/codex/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/json/keybindings))

/datum/codex/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!(action in list("set_keybindings", "reset_keybinds_to_defaults", "reset_all_keybinds")))
		return FALSE

	var/mob/user = ui.user
	var/datum/preferences/preferences = user.client?.prefs
	if(!preferences?.savefile)
		return FALSE
	var/datum/preference_middleware/keybindings/editor = locate() in preferences.middleware
	if(!editor)
		return FALSE

	if(action != "reset_all_keybinds")
		var/keybind_name = params["keybind_name"]
		if(!istext(keybind_name))
			return FALSE
		var/datum/keybinding/keybinding = GLOB.keybindings_by_name[keybind_name]
		if(!keybinding?.can_edit)
			return FALSE

	var/delegation = editor.action_delegations[action]
	if(!call(editor, delegation)(params, user))
		return FALSE

	preferences.save_preferences()
	if(action == "set_keybindings")
		preferences.update_static_data(user)
	return TRUE

/datum/codex/proc/get_codex_entries()
	if(codex_entries)
		return codex_entries

	codex_entries = list(
		list(
			"id" = "general_controls",
			"title" = "Общее управление",
			"items" = list(
				list(
					"id" = "general_mouse",
					"title" = "Мышь",
					"sections" = list(
						list(
							"title" = "Базовые клики",
							"body" = "- **LMB** — базовое действие: взять предмет, снять, открутить, использовать основной интеракт.\n- **RMB** — вторичное действие: дать, поставить, прикрутить, использовать вторичный интеракт.\n- **MMB** — специальное действие или подготовка/выпуск выбранного демона.\n- {{key:swap_hands}} — только сменить активную руку.\n\n**Эффект:** вне боя эти клики сначала ищут специальное действие объекта, затем падают в обычные интеракты."
						),
						list(
							"title" = "Модификаторы",
							"body" = "- **Shift+LMB** — рассмотреть человека или объект; на краю — посмотреть вниз.\n- **Shift+RMB** — открыть контекстное меню.\n- **Shift+MMB** — присмотреться вдаль; на персонаже — посмотреть наверх или прислушаться при удержании.\n- **Alt+LMB** — дополнительное базовое действие.\n- **Alt+RMB** — технический осмотр и модули предмета, у остальных целей — вторичное действие.\n- **Alt+MMB** — изучить груду.\n- **Ctrl+LMB** — захват или усиление захвата.\n- **Ctrl+RMB** — указать на цель.\n- **Ctrl+MMB** — снять указание.\n\n**Эффект:** Alt-действия тратят больше стамины, если переходят в боевой альтернативный удар."
						),
						list(
							"title" = "Речь и OOC",
							"body" = "- {{key:Say}} — говорить.\n- {{key:Whis}} — шепот.\n- {{key:Radio}} — гарнитурное сообщение.\n- {{key:LOOC}} — локальный OOC.\n- {{key:OOC}} — общий OOC.\n- **TAB** — переключить режим/канал речи персонажа.\n\n**Эффект:** TAB меняет то, как персонаж говорит, без открытия отдельного окна."
						),
						list(
							"title" = "Прочие клавиши",
							"body" = "- {{key:toggle_move_intent}} — бег, пока клавиша удерживается.\n- {{key:stop_pulling}} — бросить перенос.\n- {{key:toggle_throw_mode}} — приготовиться бросать.\n- {{key:Me}} — действие.\n- {{key:activate_inhand}} — активация предмета в руке.\n- {{key:drop_item}} — уронить из рук.\n- {{key:disable_combat_mode}} — выйти из боевого режима.\n- {{key:cyberpunk_slash_intent}} — выбрать рубящий интент.\n- {{key:cyberpunk_stab_intent}} — выбрать колющий интент.\n- {{key:enable_combat_mode}} — включить боевой режим.\n- {{key:toggle_combat_mode}} — переключить боевой режим.\n- {{key:cyberpunk_surrender}} или **СКМ по FIGHT** — сдаться (Yield).\n\n**Эффект:** бег расходует стамину за движение; при истощении персонаж замедляется и может сорваться с бега."
						),
						list(
							"title" = "Выбор зоны",
							"body" = "- {{key:target_right_leg}} — правая нога.\n- {{key:target_body_groin}} — пах.\n- {{key:target_left_leg}} — левая нога.\n- {{key:target_r_arm}} — правая рука.\n- {{key:target_body_chest}} — торс/грудь.\n- {{key:target_left_arm}} — левая рука.\n- {{key:target_mouths}} — цикл нос/рот.\n- {{key:target_head_cycle}} — цикл голова/шея.\n- {{key:target_eyes}} — цикл глаза/уши.\n\n**Эффект:** выбранная зона влияет на удары, операции и специальные захваты. Для захватов за торс выбранная зона определяет, какой точный прием будет выполнен."
						),
						list(
							"title" = "Руки, экипировка и сопротивление",
							"body" = "- {{key:swap_hands}} меняет активную руку. Клики и активация предмета используют её. {{key:quick_equip}} экипирует подходящий предмет из активной руки.\n- {{key:quick_equip_belt}}, {{key:quick_equip_bag}}, {{key:quick_equip_suit_storage}}, {{key:quick_equip_lpocket}} и {{key:quick_equip_rpocket}} дают быстрый доступ к соответствующим слотам. {{key:quick_accessory_draw}} используется для аксессуара с быстрым извлечением.\n- {{key:toggle_throw_mode}} включает бросок, {{key:hold_throw_mode}} включает его на время удержания. ЛКМ задаёт цель броска. {{key:Give_Item}} предлагает предмет соседу.\n- {{key:resist}} позволяет сопротивляться захвату и освобождаться из доступных удержаний. {{key:stop_interactions}} отменяет длительные взаимодействия."
						),
					),
				),
				list(
					"id" = "general_movement",
					"title" = "Перемещение",
					"sections" = list(
						list(
							"title" = "Ходьба и бег",
							"body" = "- {{key:North}} (север), {{key:South}} (юг), {{key:West}} (запад), {{key:East}} (восток) — ходьба в выбранном направлении.\n- {{key:toggle_move_intent}} — бег, пока клавиша удерживается.\n\n**Эффект:** ходьба не имеет прямой цены стамины за шаг. Бег расходует стамину за движение; при низкой стамине персонаж замедляется, при истощении срывается с бега, а столкновение с плотной преградой на бегу сбивает с ног."
						),
						list(
							"title" = "Прыжок",
							"body" = "- {{key:cyberpunk_jump}} — прыгнуть вперед по направлению взгляда.\n\n**Эффект:** прыжок требует стоять, не быть пристегнутым, не быть обездвиженным и иметь достаточно стамины. Обычный прыжок летит до двух клеток, беговой прыжок — до трех. Прыжок может перелетать climbable-преграды; при прокачанной акробатике может перелетать плотные живые цели. Столкновение при прыжке отбрасывает назад, если есть место, и сбивает с ног."
						),
						list(
							"title" = "Перелезание",
							"body" = "- **Перетянуть себя на climbable-объект** — перелезть или залезть на него.\n\n**Эффект:** перелезание преодолевает объект на текущей плоскости: стол, заборчик, рейлинг или похожую преграду. Оно запускает действие с задержкой, тратит стамину перед началом и ускоряется акробатикой. Это не вертикальное лазание."
						),
						list(
							"title" = "Вертикаль",
							"body" = "- {{key:Upwards}} — двигаться вверх по Z-уровню.\n- {{key:Downwards}} — двигаться вниз по Z-уровню.\n\n**Эффект:** если на тайле есть лестница, используется она. Иначе проверяется обычный Z-переход с короткой задержкой. При висении или карабканье вдоль вертикальной опоры движение вверх, вниз и вдоль опоры требует валидную соседнюю опору, свободную целевую клетку и задержку, уменьшаемую акробатикой."
						),
						list(
							"title" = "Стойка, скрытность и транспорт",
							"body" = "- {{key:rest}} даёт лечь или встать, когда состояние персонажа это позволяет. {{key:cyberpunk_toggle_stealth}} переключает скрытность.\n- {{key:look up}} и {{key:look down}} используются для обзора соседнего Z-уровня. Для перехода между этажами есть отдельные клавиши в разделе «Вертикаль».\n- В транспорте {{key:cyberpunk_exit_car}} позволяет выйти. Со стула или другого крепления можно встать через кнопку отстёгивания."
						),
					),
				),
			),
		),
		list(
			"id" = "combat_controls",
			"title" = "Боевое управление",
			"items" = list(
				list(
					"id" = "combat_attacks",
					"title" = "Атаки",
					"sections" = list(
						list(
							"title" = "Обычные удары",
							"body" = "- В боевом режиме **ЛКМ** бьёт предметом или рукой. **ПКМ** применяет вторичный удар оружия или толкает без оружия. **СКМ** выполняет специальное действие, если оно доступно.\n- Для заряженного удара удерживай **ЛКМ** на цели около секунды и отпусти. Выбранный колющий интент даёт заряженный укол. С остальными применяется рубящий удар.\n- Удержание **ПКМ** около четверти секунды готовит пинок, если он восстановился. Удары проходят проверки защиты, брони и дистанции."
						),
						list(
							"title" = "Стрельба и прицеливание",
							"body" = "- **ЛКМ** стреляет из готового оружия в активной руке. Проверь боеприпасы и состояние оружия.\n- **ПКМ** с поддерживающим это оружием вне боевого режима позволяет взять живую цель на прицел. Нужна цель в пределах прицеливания. Движение может прервать подготовку, если соответствующий перк не позволяет прицеливаться на ходу.\n- В боевом режиме **ПКМ** по живой цели вблизи применяет удар прикладом или штыком, если он доступен."
						),
						list(
							"title" = "Обход защиты",
							"body" = "- **Alt+LMB** — быстрый удар: готовится для обхода уклонения.\n- **Alt+RMB** — хитрый удар: готовится для обхода парирования.\n\n**Эффект:** если цель пытается соответствующую защиту, атака прерывает ее попытку. Такие удары расходуют больше стамины."
						),
						list(
							"title" = "Пинок",
							"body" = "- **Зажать RMB** в боевом режиме без оружия — пинок.\n\n**Эффект:** пинок толкает цель и пошатывает самого пинающего. Если цель уже пошатывается, успешный пинок роняет ее. При силе **10+** успешный пинок запускает цель на две клетки."
						),
					),
				),
				list(
					"id" = "combat_defense",
					"title" = "Защита",
					"sections" = list(
						list(
							"title" = "Повтор защиты",
							"body" = "- {{key:cyberpunk_defensive_action}} — повторить последнее защитное действие.\n\n**Эффект:** повтор запускается только после отжатия клавиши, чтобы удержание клавиши не сжигало стамину повторными срабатываниями."
						),
						list(
							"title" = "Парирование",
							"body" = "- Удерживай {{key:cyberpunk_defensive_action}} и нажми **ЛКМ** для парирования. Требуются запас выносливости, восстановившийся приём и свободная от захвата активная рука. Двуручный захват цели блокирует парирование.\n- Подготовка держится до 3 секунд, повтор доступен через 5 секунд. Парирование может перехватить входящую атаку. **Alt+ПКМ** применяет удар в обход парирования."
						),
						list(
							"title" = "Уклонение",
							"body" = "- Удерживай {{key:cyberpunk_defensive_action}} и нажми **ПКМ** для уклонения. Нужна выносливость и восстановившийся приём. Захват за ногу или удержание другой живой цели блокирует уклонение.\n- Подготовка держится до 2,4 секунды, повтор доступен через 6 секунд. При успехе атака проходит мимо и персонаж пытается сместиться на свободную соседнюю клетку. **Alt+ЛКМ** применяет удар в обход уклонения."
						),
					),
				),
			),
		),
		list(
			"id" = "grapples",
			"title" = "Захваты",
			"items" = list(
				list(
					"id" = "grapple_basics",
					"title" = "База захвата",
					"sections" = list(
						list(
							"title" = "Взять и усилить",
							"body" = "- **Ctrl+LMB** по цели — взять в захват.\n- **Ctrl+LMB** по удерживаемой цели — усилить захват.\n\n**Эффект:** усиленный хват считается агро-хватом. Зона захвата сохраняется отдельно от выбранной зоны тела."
						),
						list(
							"title" = "Указать",
							"body" = "- **Ctrl+RMB** — указать на цель.\n- **Ctrl+MMB** — снять указание.\n\n**Эффект:** указание используется для команд боевой кукле и обычного point-to. Повторное указание по кукле переключает ее атаку."
						),
						list(
							"title" = "Две цели",
							"body" = "- При удержании одной цели **RMB** по другой живой цели — ударить их лбами.\n\n**Эффект:** обе цели получают удар головой, стамина-урон и пошатывание. Доступно всегда при агро-хвате."
						),
					),
				),
				list(
					"id" = "aggressive_grab",
					"title" = "Агро-хват",
					"sections" = list(
						list(
							"title" = "Правило зон",
							"body" = "- **RMB** по удерживаемой цели в агро-хвате — выполнить особый прием выбранной зоны.\n\n**Эффект:** если вы держите конкретную зону, выбранная зона должна совпадать с ней. Если держите торс, выбранная зона определяет эффект. Пример: агро-хват за ногу + выбрана нога дает подсечку; агро-хват за торс + выбрана нога тоже дает подсечку; агро-хват за ногу + выбрана рука ничего не делает."
						),
						list(
							"title" = "Конечности",
							"body" = "- Выбрана **нога** — подсечка, цель падает.\n- Выбрана **рука** — залом, цель роняет предмет.\n\n**Эффект:** эти приемы требуют второго перка точного стиля или full unlock."
						),
						list(
							"title" = "Голова",
							"body" = "- С агрессивным хватом и вторым перком «Точечного рукопашного боя» **ПКМ** применяет приём по выбранной зоне. Голова даёт болевой приём, глаза — попытку ослепить, уши — воздействие на слух, рот — болевой приём с языком.\n- Для удара позвоночником об колено выбери шею и используй **ПКМ** при двуручном хвате со вторым перком «Силового рукопашного боя»."
						),
						list(
							"title" = "Торс",
							"body" = "- **ПКМ** по цели с aggressive-хватом за торс и выбранным торсом позволяет поднять её на руки со вторым перком «Точечного рукопашного боя». У персонажей должна быть возможность нести и быть переносимыми.\n- При тех же зонах в боевом режиме с удерживаемым бегом **ПКМ** сбивает цель с ног броском вперёд. Двуручный хват за торс даёт суплекс.\n- **ПКМ** по клетке при агрессивном хвате выполняет рестлинг-запуск. Требуется второй перк «Захватов».\n- С агрессивным хватом за конечность **ПКМ** по подходящей мебели позволяет ударить удерживаемой конечностью."
						),
						list(
							"title" = "Короткий перехват и столкновение двух целей",
							"body" = "- После проигранной силовой проверки захвата можно ненадолго перехватить руку цели. Оба бойца должны быть рядом и в боевом режиме. Нужны свободная рука и второй перк «Точечного рукопашного боя». Успей нажать **ЛКМ** по цели за две секунды для короткого удара. Цель может отойти или защититься.\n- При агрессивном хвате **ПКМ** по второй живой цели сталкивает их головами, если обе цели рядом."
						),
						list(
							"title" = "Контрудар после рестлинг-запуска",
							"body" = "- Пока цель бежит по инерции от рестлинг-запуска, нажми **ЛКМ** пустой рукой по цели в пределах одной клетки. Удар локтем прерывает бег и роняет цель. Для самого запуска нужен второй перк «Захватов»."
						),
					),
				),
				list(
					"id" = "two_handed_grab",
					"title" = "Хват двумя руками",
					"sections" = list(
						list(
							"title" = "Двуручный хват",
							"body" = "- Два обычных хвата одной цели — хват двумя руками.\n- Из хвата двумя руками можно кидать человека без требования держать шею.\n\n**Эффект:** цель удерживается обеими руками. Часть приемов требует конкретной выбранной зоны."
						),
						list(
							"title" = "Шея",
							"body" = "- **ЛКМ** или **Ctrl+ЛКМ** по удерживаемой цели при двуручном хвате за шею начинает удушение. Перк для этого не нужен.\n- **ПКМ** с выбранной шеей или **СКМ** по удерживаемой цели пытается выполнить удар позвоночником об колено. Требуются двуручный хват, шея в захвате или в прицеле и второй перк «Силового рукопашного боя».\n- При ударе цель получает оглушение и урон выносливости. Атакующий может пошатнуться и отпустить хват."
						),
						list(
							"title" = "Суплекс",
							"body" = "- **RMB** по удерживаемой цели при двуручном хвате за торс и выбранном торсе — немецкий суплекс.\n\n**Эффект:** цель бросается за спину атакующего, падает и получает стамина-урон. Живой щит вынесен на RMB-перетаскивание и не конфликтует с этим кликом."
						),
						list(
							"title" = "Обрушение",
							"body" = "- **RMB** при двуручном хвате за шею без выбранной шеи — обрушить цель на землю за собой, развернувшись.\n\n**Эффект:** оба падают, цель получает урон и стамина-урон. Требует второго перка захватов или full unlock."
						),
					),
				),
			),
		),
		list(
			"id" = "dragging",
			"title" = "Перетаскивания",
			"items" = list(
				list(
					"id" = "normal_dragging",
					"title" = "Обычные",
					"sections" = list(
						list(
							"title" = "На себя",
							"body" = "- **Перетянуть себя LMB** — сесть или пристегнуться.\n- **Перетянуть на себя RMB** — предложить понести человека на руках или плече.\n- **Перетянуть себя RMB** — попросить человека понести вас.\n- **Перетянуть себя MMB** — ERP.\n\n**Эффект:** эти действия не являются боевыми приемами захвата сами по себе."
						),
						list(
							"title" = "Живой щит",
							"body" = "- При агро-хвате **RMB-перетаскивание удерживаемой цели на себя** — сделать живой щит.\n\n**Эффект:** цель закрепляется на персонаже стоя и занимает руку через offhand-захват, пока ее не отпустят."
						),
					),
				),
				list(
					"id" = "stealth_dragging",
					"title" = "Скрытность и воровство",
					"sections" = list(
						list(
							"title" = "CLOAK и ловкость рук",
							"body" = "- На **CLOAK** нажмите **ЛКМ** для маскировки, **СКМ** для обыска или **ПКМ** для кражи. Повторное нажатие выключает режим. Хамелеон работает независимо.\n- Освободите активную руку, выберите зону на кукле и нажмите **СКМ по человеку**. Обыск покажет находки в чате. При краже вы схватите одну случайную вещь. Сначала рука тянется к содержимому, затем к экипировке.\n- Чтобы вернуться к обычному управлению СКМ, выключите обыск или кражу. Перетащите человека на себя для открытого раздевания."
						),
						list(
							"title" = "Куда тянуться",
							"body" = "- **Ноги** — оба кармана и обувь. **Руки** — предметы в руках, перчатки, наручи и кольца. Сторона не важна.\n- **Грудь** — плечи и рюкзак. **Живот** — одежда и броня. **Пах** — пояс и ID.\n- **Голова** — головной убор. **Глаза** — очки. **Рот или нос** — маска. **Уши** — гарнитура. **Шея** — щепки, съёмные чипы навыков и чип энграммы, затем аксессуары. Пока энграмма управляет телом, её чип заблокирован.\n- Без навыка в карман лезут вслепую. Первый ранг обыска открывает карманы и пояс, второй добавляет одежду, третий — рюкзак."
						),
						list(
							"title" = "Кража на ходу",
							"body" = "- **Мастер I** позволяет быстро отпустить СКМ для мгновенной кражи. Каждая единица Ловкости даёт 8% шанса извлечь вещь. Удерживайте СКМ до конца, чтобы обойти проверку Ловкости.\n- **Мастер II** позволяет работать на ходу. **Мастер III** увеличивает дальность до двух клеток. Стекло и стены мешают дотянуться.\n- Цель и свидетели могут заметить даже ловкий трюк. Каждый уровень Воровства компенсирует 3 пункта Восприятия. В боевой стойке цель получает ещё 5 пунктов. Хамелеон помогает скрыться от свидетелей, но жертва может почувствовать касание."
						),
						list(
							"title" = "Прижаться к стене",
							"body" = "- **Перетянуть себя на тайл LMB** — вжаться в стену.\n\n**Эффект:** в скрытности повышает хамелеон, замедляет движение и сбрасывает бег. Если рядом в направлении опоры продолжается стена, персонаж движется вдоль нее; при упоре может сменить сторону зацепа."
						),
						list(
							"title" = "Под мебель",
							"body" = "- В скрытности и лежа **перетянуть себя на стул, стол или кровать** — залезть под мебель.\n\n**Эффект:** персонаж прячется под спрайт и получает хамелеон. Для стеклянных столов скрытное залезание обходит механику ломания."
						),
					),
				),
				list(
					"id" = "combat_dragging",
					"title" = "Боевые",
					"sections" = list(
						list(
							"title" = "В мебель",
							"body" = "- В бою **перетянуть человека на стул, стол или кровать** — швырнуть туда человека.\n\n**Эффект:** цель получает жесткое столкновение, падение или стамина-урон в зависимости от объекта и состояния захвата."
						),
						list(
							"title" = "Перелезание",
							"body" = "- Перетянуть себя на climbable-объект — перелезть или залезть на него.\n\n**Эффект:** перелезание преодолевает объект на текущей плоскости: стол, заборчик или похожую преграду. Это не вертикальное лазание."
						),
					),
				),
			),
		),
		list(
			"id" = "medicine_cp13",
			"title" = "Медицина CP13",
			"items" = list(
				list(
					"id" = "medicine_health",
					"title" = "Здоровье",
					"sections" = list(
						list(
							"title" = "Общее состояние",
							"body" = "- Обычный человек стартует со 100/100 здоровья. Полоса учитывает физический урон, ожоги, токсины и кислородный урон.\n- Урон мозга, состояние органов, боль и выносливость учитываются отдельно. Потеря сознания, критическое состояние и смерть могут наступить по разным условиям.\n- Для диагноза определяй конкретную причину, проверяй раны и следи за кровью, дыханием и органами."
						),
						list(
							"title" = "Типы урона",
							"body" = "- **Brute / blunt, pierce, slash** — физический урон по телу и зонам.\n- **Burn / heat, cold, acid** — термический и кислотный урон.\n- **Toxin** — отравления и химические повреждения.\n- **Oxygen** — удушье, кровопотеря, проблемы дыхания.\n- **Brain** — повреждение мозга и нейронагрузка.\n- **Stamina** — стресс и боевое истощение, обычно роняет раньше, чем убивает.\n\n**Эффект:** лечение подбирается по причине. Общая полоска здоровья не заменяет лечение крови, органов, ран и реагентов."
						),
						list(
							"title" = "Кукла здоровья",
							"body" = "- Медицинский HUD и кукла здоровья обновляются при изменении здоровья и статуса.\n- У отдельных мобов может быть свой `health_doll_icon`, но базовая логика одна: показать состояние тела и предупредить о критическом статусе.\n- Кукла не является полным диагнозом и не показывает всю глубину CP13-повреждений.\n\n**Эффект:** используйте куклу как быстрый визуальный сигнал, а не как замену сканеру. Для точного диагноза нужен health analyzer или медицинская программа."
						),
					),
				),
				list(
					"id" = "medicine_scanning",
					"title" = "Сканирование",
					"sections" = list(
						list(
							"title" = "Базовый скан",
							"body" = "- Health Analyzer в CP13 вызывает `cyberpunk_healthscan`.\n- Базовый отчет показывает статус, Health/Max Health, brute, burn, toxin, oxygen, отсутствие мозгового сигнала и stamina stress.\n- Для карбонов дополнительно выводятся physical BLUNT/PIERCE/SLASH, thermal HEAT/COLD/ACID, oxygenation, blood pressure, pain и infection.\n\n**Эффект:** если пациент жив, но быстро падает, смотрите не только Health: низкая кислородность, давление, боль, инфекция и кровопотеря могут быть главной проблемой."
						),
						list(
							"title" = "Глубина скана",
							"body" = "- Базовый анализатор показывает общее состояние. Для ран выбери соответствующий режим сканирования.\n- Расширенный отчёт показывает повреждения по зонам, отсутствующие конечности и сведения о состоянии органов. Доступные детали зависят от прибора, режима и перков «Анализа».\n- Биоскан даёт подробности по ранам и состоянию органов. Для состава крови, желудка и других образцов используй поддерживаемый прибором химический режим, если хватает навыка."
						),
						list(
							"title" = "Органы и раны",
							"body" = "- Продвинутый ручной анализатор показывает целостность и эффективность внутренних органов и отмечает отказ органа. Расширенный текстовый отчёт также отдельно отмечает проколы лёгких.\n- Для местной травмы проверь повреждённую зону. При проблемах с дыханием или циркуляцией дополнительно проверь органы, объём крови и оксигенацию."
						),
					),
				),
				list(
					"id" = "medicine_cp13_branch_logic",
					"title" = "Логика медицины CP13",
					"sections" = list(
						list(
							"title" = "Health и пороги",
							"body" = "- У человека базовый MaxHealth обычно равен 100, но состояние карбона теперь определяется не одной полосой Health, а отдельными накопителями физического, кислородного и токсического урона.\n- Физический крит: 100 physical damage переводит в softcrit, 200 physical damage — в hardcrit/потерю сознания, 300 physical damage — смерть.\n- Кислород: 70 oxy loss валит с ног, 120 oxy loss считается oxygen hardcrit, 200 oxy loss убивает.\n- Токсины: 100 toxin damage — softcrit, 200 toxin damage — hardcrit, 300 toxin damage — смерть.\n- Chemical loss из медицинских сводок убран: химия теперь проявляется через реагенты, токсины, органы и системные эффекты.\n\n**Эффект:** пациент может выглядеть не смертельно по общей полосе, но быть в критическом состоянии из-за кислорода, токсинов, крови, давления, боли, инфекции или отказа органа."
						),
						list(
							"title" = "Кровь и оксигенация",
							"body" = "- Целевая оксигенация зависит от объёма крови, работы сердца и лёгких, давления и снабжения кислородом. Нормальный объём крови составляет 560 единиц. Смерть от кровопотери наступает при эффективном объёме ниже 20% нормы.\n- У стоящего персонажа давление возвращается к 100%. У спящего или лежащего при дефиците крови оно может опуститься до 90%. Следи отдельно за запасом крови, скоростью её потери и оксигенацией.\n- Низкая оксигенация накапливает кислородный урон и повреждает органы. Останови источник кровотечения, восстанови объём совместимой кровью или подходящим кровезаменителем и проверь сердце и лёгкие."
						),
						list(
							"title" = "Раны, боль и инфекция",
							"body" = "- Физический урон делится на BLUNT, PIERCE и SLASH. Термический урон делится на HEAT, COLD и ACID.\n- Органы получают повреждения через травмы тела и собственные обработчики. Импланты как органы не восстанавливаются естественно так же, как живая ткань.\n- Инфекция хранится по частям тела. Выше 50 она начинает давать токсический урон, с 60 может мешать конечности, а при 100 распространяется на другие части тела.\n- Базовое лечение снижает инфекцию ограниченно, хирургическая обработка раны способна снять более глубокое заражение.\n- Боль влияет на хирургию: каждые 5 боли добавляют шанс провала операции.\n\n**Эффект:** медицинский план должен смотреть не только на тип урона, но и на раны, боль, инфекцию, органы и путь попадания веществ."
						),
						list(
							"title" = "Диагностика",
							"body" = "- Health Analyzer вызывает CP13-скан и показывает Health/MaxHealth, brute, burn, toxin, oxygen, brain signal, stamina, физические/термические компоненты, оксигенацию, давление, боль и инфекцию.\n- Advanced-скан раскрывает зоны тела, отсутствующие конечности, боль, инфекции, травмы и органы.\n- Bioscanner дает более глубокие сведения по ранам, органам и химическому состоянию.\n- Medical Kiosk показывает состояние тела и органов отдельными вкладками: кислород, давление, боль, инфекция, физический и термический урон.\n\n**Эффект:** кукла здоровья — только быстрый визуальный сигнал. Полный диагноз требует сканера, киоска, биосканера или ручного осмотра."
						),
					),
				),
				list(
					"id" = "medicine_treatment",
					"title" = "Первая помощь и реанимация",
					"sections" = list(
						list(
							"title" = "Раны и кровь",
							"body" = "- Осмотри пациента и выбери повреждённую зону. Для открытых кровоточащих ран подходят повязки, швы или профильные средства. Давление на рану помогает выиграть время. После остановки кровотечения проверь объём крови.\n- Для ожогов важны обработка и защита раны от инфекции. При вывихе, переломе, глубоком проколе и потере конечности сверься с конкретной статьёй в «Справочнике ран». Критические повреждения могут потребовать операции.\n- Хирургический разрез и отдельная травма могут кровить одновременно. Закрытие кожи убирает хирургические состояния. Рваный разрез, прокол или повреждённый орган нужно проверить отдельно.\n- Токсины требуют прекращения воздействия и подходящего лечения. Продвинутые средства и фильтрация крови применяются по результатам диагностики. При низкой оксигенации проверь дыхание и циркуляцию."
						),
						list(
							"title" = "СЛР и возвращение к жизни",
							"body" = "- Для СЛР выключи боевой режим и нажми ЛКМ пустой рукой по бессознательному живому пациенту с оксигенацией ниже 90%. Пациент должен лежать и быть отстёгнут. Обоим нужен открытый рот, оказывающему помощь нужны работающие лёгкие и запас сил.\n- СЛР поддерживает дыхание. Одновременно устрани кровопотерю, проблемы с воздухом или повреждение органов, иначе состояние снова ухудшится.\n- Для мёртвого пациента проверь возможность реанимации и состояние мозга. В «Справочнике операций» есть требования дефибрилляции и варианты для синтетиков."
						),
					),
				),
				list(
					"id" = "medicine_surgery_field",
					"title" = "Операционное поле",
					"sections" = list(
						list(
							"title" = "Осмотр, инструменты и органы",
							"body" = "- Положи пациента на операционный стол, освободи нужную зону от одежды и примени инструмент вне боевого режима. На схеме появятся доступные этапы для текущего инструмента и состояния тела.\n- ПКМ по схеме выбирает часть тела. Наведи на этап в правом списке, чтобы выделить его траекторию. ЛКМ у начала прикладывает инструмент, движение мышью ведёт его по линии, второй ЛКМ завершает жест. Esc отменяет жест.\n- В нижних вкладках «Инструменты» и «Органы и импланты» можно брать доступные предметы из рук, карманов, пояса, сумки, соседнего лотка и с пола. Смена инструмента сначала пытается убрать текущий инструмент. Кнопки рядом кладут предмет в доступное место.\n- ЛКМ по операционному компьютеру открывает осмотр ближайшего лежащего пациента. ПКМ открывает меню протоколов. Открытый разрез можно осмотреть пустой рукой. Действия рукой, включая СЛР, имеют приоритет.\n- Слева показаны состояние, раны и кровотечение, когда рядом работает операционный компьютер или в руках есть анализатор. Справа видны доступные этапы и результат последнего действия."
						),
						list(
							"title" = "Этапы, требования и навык",
							"body" = "- Базовый доступ к тканям идёт через разрез кожи, разведение краёв и остановку кровотечения. Дальнейшие этапы зависят от зоны и цели. Например, работа внутри черепа может потребовать распилить кость, а коронарное шунтирование выполняется по точке сердца подходящим инструментом.\n- Для извлечения и пересадки выбирай этап нужного органа на схеме. Для вставки положи подходящий донорский орган в доступное место или возьми его в руку. Для имплантов и протезов действуют требования конкретной операции.\n- Завершив процедуру, проверь, какие этапы закрытия ещё доступны, закрой разрез и повторно проверь раны, кровопотерю и показания.\n- Навык хирургии от 0 до 5 влияет на время, допуск жеста и риск ошибки. Множитель ошибки падает от ×5 при 0/5 до ×1 при 5/5. На 0/5 несоответствие жеста 20% гарантирует провал. Продвинутые и редкие этапы могут давать дополнительный риск даже при точном жесте. Боль, время, инструмент и условия тоже могут вызвать осложнение."
						),
					),
				),
				list(
					"id" = "medicine_brain_care",
					"title" = "Повреждение и травмы мозга",
					"sections" = list(
						list(
							"title" = "Диагностика и лечение",
							"body" = "- Проверь одновременно физическое состояние головы, урон и эффективность мозга и отдельные диагнозы травм. Повреждение мозга может вызывать травму, симптомы которой остаются после восстановления органа. Длительная гипоксия тоже повреждает мозг.\n- Маннитол восстанавливает повреждение мозга. Для лёгких травм применяется нейрин. Травмы хирургической устойчивости лечатся нейрохирургией. Требования к доступу и инструментам есть у «Операции на мозге».\n- Для травм от раны головы сначала лечат саму рану. Некоторые травмы требуют специальной процедуры, а постоянные остаются. В «Справочнике травм мозга» ищи название диагноза, его признаки и обычную стойкость."
						),
					),
				),
				build_wound_reference(),
				build_brain_trauma_reference(),
				build_surgery_reference(),
				list(
					"id" = "medicine_cp13_implant_gene_logic",
					"title" = "Импланты, гены и нейросеть",
					"sections" = list(
						list(
							"title" = "Работа имплантов",
							"body" = "- CP13-импланты как органы проверяют владельца, смерть владельца, поломку, EMP-статус, временное отключение и наличие нейроимпланта, если конкретный имплант требует нейроинтерфейс.\n- Пассивные импланты могут работать без нейроинтерфейса. Активный хром и legacy-импланты с флагом neural interface требуют рабочий мозг и нейросвязь.\n- EMP отключает требующие нейроинтерфейс импланты на 1 минуту. Перегрев может отключать имплант на 30 секунд.\n- Внешние импланты принимают 75% входящего урона конечности, а конечность получает оставшиеся 25%. Если имплант сломан или отключен, защита не работает.\n- Ремонт импланта сбрасывает повреждения и перенастраивает его. Перенастройка снимает EMP/временное отключение без полного ремонта.\n\n**Эффект:** вопрос не только в том, вставлен ли имплант. Он должен быть цел, включен, совместим с мозгом и не заблокирован EMP, перегревом или отсутствием нейроинтерфейса."
						),
						list(
							"title" = "Слоты и установка",
							"body" = "- Система рассчитана на установку имплантов в конечности, позвоночник, сердце, легкие, желудок, печень, живот, грудь, шею, череп, мозг, глаза, уши, язык, челюсть, веки и слот нейроинтерфейса.\n- Внутренние импланты проходят через манипуляции органов. Внешние импланты и особенности тела проходят через отдельные хирургические действия.\n- Стальные, биотические и иные пассивные протезы могут не иметь перегрева и не требовать нейроинтерфейс, если это задано их флагами.\n\n**Эффект:** слот, тип импланта и его флаги важнее общей фразы \"есть хром\". Один имплант может быть простой заменой ткани, другой — активным сетевым устройством."
						),
						list(
							"title" = "Хромит и перегрев",
							"body" = "- Chromity — безопасная емкость тела под хром. Chromity Overheat — текущая нагрузка от имплантов, сетевых эффектов и активных способностей.\n- Если overheat выше effective chromity, система может выдать боль, временно отключить импланты, ошибочно активировать хром или нанести урон мозгу.\n- Охлаждение, холодовые эффекты и профильные медикаменты могут снижать перегрев. Иммуноподавляющие препараты также используются в связке с гуманоидностью и переносимостью хрома.\n- Effective chromity режется гуманоидностью: от 90 до 40 гуманоидности множитель падает линейно, на 40 и ниже емкость по гуманоидности становится нулевой.\n\n**Эффект:** генетика напрямую ограничивает безопасный объем хрома. Чем ниже гуманоидность, тем опаснее любой активный имплант."
						),
						list(
							"title" = "Гуманоидность и ДНК",
							"body" = "- CP13 использует существующие TG/Banda `/datum/dna`, `/datum/mutation`, DNA console, scanner, injector, chromosomes и infuser, а не отдельную параллельную генетику.\n- Базовая гуманоидность — 100. На эффективное значение влияют постоянный генетический штраф, нагрузка мутаций, временная стабилизация и совместимость биотеха.\n- DNA infuser тратит гуманоидность на органические, видовые и биомодификационные изменения. Стоимость записи не ниже `(tier + 1) * 5`.\n- Advanced DNA injector ограничен максимальной нагрузкой гуманоидности 50.\n- Genetic damage может оставлять постоянный шрам гуманоидности. Иммуноподавление временно дает стабилизирующий буфер и замедляет его спад.\n\n**Эффект:** косметические и слабые изменения дешевле, но сильные мутации, инфузии и органические переделки постепенно съедают способность тела оставаться человеком и переносить хром."
						),
						list(
							"title" = "Вицероид и опухоль",
							"body" = "- При падении эффективной гуманоидности до нуля тело может пройти forced humanoidity collapse и породить вицероида.\n- Вицероид имеет 260 здоровья, враждебен, атакует органические цели и проглатывает цели в softcrit, сне или бессознательном состоянии.\n- Проглоченная живая цель обычно умирает внутри вицероида. За каждую жертву вицероид получает +25 maxHealth и лечится на 50.\n- Исходное тело при превращении не убивается сразу: оно поглощается как origin и остается бессознательным 10 минут.\n- При гибели вицероида проглоченные тела выпускаются. Origin-тело и жертвы, пробывшие внутри 15 минут, получают genetic tumor.\n- Опухоль после спячки 10 минут растет 2 минуты до следующего превращения; стадия тяжести пересчитывается с интервалом 5 минут. Пока носитель мертв или находится внутри вицероида, рост не идет.\n\n**Эффект:** генетическая опухоль — это отложенный цикл повторного коллапса, а вицероид — активная угроза, которая переносит проблему на новых носителей."
						),
						list(
							"title" = "Нейроинтерфейс",
							"body" = "- Нейроинтерфейс занимает `ORGAN_SLOT_NEURAL_IMPLANT` и работает только при живом, не отказавшем мозге.\n- Он является связью между мозгом, skillchip bridge, хромом, ICE, корпоративными ключами и сетевыми проверками.\n- ICE дает штраф к effective chromity. Легальный ключ может обходить ICE, иначе открывается hack session против защиты интерфейса.\n- CQC-имплант и другие legacy-импланты с `requires_neural_interface` не активируются без нейроинтерфейса.\n- Интерфейс навыков теперь опирается на доступы и очки: может показывать эффективные максимумы, суперпороги, атрибуты, перки, skill points и перевод level points в skill points.\n\n**Эффект:** нейроинтерфейс — это не украшение, а центральное условие для активного хрома, скиллчипов, сетевой защиты и части боевых возможностей."
						),
					),
				),
				list(
					"id" = "medicine_implants",
					"title" = "Импланты",
					"sections" = list(
						list(
							"title" = "Киберимпланты",
							"body" = "- CP13-киберимпланты — это органы `/obj/item/organ/cyberimp`.\n- У имплантов есть слот, tier, manufacturer, состояние damage/maxHealth и базовая `chromity_overheat`.\n- Большинство имплантов требуют функциональный нейроинтерфейс, кроме самого нейроинтерфейса.\n\n**Эффект:** поврежденный или отключенный имплант может перестать отвечать. Медицинская диагностика имплантов смотрит функциональность, tier, корпорацию, хромит-нагрузку и активность."
						),
						list(
							"title" = "Хромит",
							"body" = "- **Chromity** — безопасная емкость тела под хром.\n- **Chromity Overheat** — текущий перегрев от имплантов, сетевых эффектов и активных способностей.\n- **Overheat floor** — минимальный перегрев, который поддерживают активные импланты.\n- Effective chromity повышается совместимостью и духом, меняется гуманоидностью и снижается ICE-штрафом нейроинтерфейса.\n\n**Эффект:** когда overheat выше effective chromity, нейроинтерфейс может давать боль мозга, отключать импланты, ошибочно активировать хром или наносить brain damage."
						),
						list(
							"title" = "Киберпсихоз",
							"body" = "- Киберпсихоз проверяется при низком mood и перегреве выше доли effective chromity.\n- При срабатывании персонаж получает brain damage, hallucination, jitter, confusion и временную потерю контроля.\n- Тело включает combat mode, получает иммунитет к стану и сну, ищет ближайшую живую цель и может само переключать активные импланты.\n\n**Эффект:** высокий хром без контроля настроения и перегрева превращает медицинскую проблему в боевую угрозу."
						),
					),
				),
				list(
					"id" = "medicine_neural_interface",
					"title" = "Нейроинтерфейс",
					"sections" = list(
						list(
							"title" = "Условие работы",
							"body" = "- Нейроинтерфейс занимает слот `ORGAN_SLOT_NEURAL_IMPLANT`.\n- Он функционален только при живом мозге: мозг должен существовать, не быть failing и иметь damage ниже maxHealth.\n- Сам нейроинтерфейс имеет `chromity_overheat = 0` и способен саморемонтироваться, превращая ремонт в боль.\n\n**Эффект:** без живого мозга и рабочего нейроинтерфейса тело не считается валидной сетевой целью и большинство хрома не должно работать штатно."
						),
						list(
							"title" = "ICE и ключи",
							"body" = "- Нейроинтерфейс генерирует cryptographic key и хранит личный datum ICE.\n- Корпоративный производитель переводит ICE в corporate model; independent использует basic.\n- Легальный ключ может обойти ICE, иначе открывается hack session против ICE.\n- ICE дает chromity penalty, который вычитается из effective chromity.\n\n**Эффект:** чем тяжелее защита интерфейса, тем дороже она для хромит-емкости тела. Корпоративные эдикты могут смягчать штрафы и таймеры."
						),
						list(
							"title" = "Скиллчипы",
							"body" = "- В нейроинтерфейсе **четыре общих разъёма**. В каждый входит чип навыка или щепка. Возьми чип в активную руку и нажми **Вставить чип или щепку** в окне персонажа. Можно также использовать действие нейроинтерфейса.\n- При подключении щепки загружаются ключи и записи из памяти. Для работы с другой щепкой нажми **Выбрать** в списке разъёмов. **Записать данные** позволяет выбрать записи из памяти для активной щепки.\n- Нажми **Извлечь** напротив нужного чипа или используй действие нейроинтерфейса с пустой рукой."
						),
					),
				),
				list(
					"id" = "medicine_genes",
					"title" = "Гены",
					"sections" = list(
						list(
							"title" = "ДНК и гуманоидность",
							"body" = "- У карбонов ДНК участвует в CP13-стабилизации гуманоидности во время life processing.\n- Гуманоидность влияет на effective chromity через `get_humanoidity_chromity_multiplier`.\n- В киберпространстве уже зарезервированы payload-типы `mutation` и `gene_sequence` для будущего генетического обмена данными.\n\n**Эффект:** генетика в CP13 связана не только с внешностью: она влияет на переносимость хрома и подготовлена к сетевым данным мутаций."
						),
						list(
							"title" = "Генетическая опухоль",
							"body" = "- `genetic tumor` — органическая опухоль в голове, оставленная visceroid collapse.\n- Она вставляется как орган, процессится в SSobj, имеет dormancy, growth и severity stage до 3.\n- Пока носитель мертв, опухоль не растет. Внутри visceroid она тоже не прогрессирует.\n- Когда growth достигает порога, у человека запускается принудительный humanoidity collapse.\n\n**Эффект:** генетическая опухоль — отложенная угроза, а не обычная рана. Ее надо искать как органическую проблему головы до завершения роста."
						),
						list(
							"title" = "Стабилизация",
							"body" = "- Основная безопасная работа с генетикой сейчас идет через гуманоидность, совместимость, временную стабилизацию и снижение нагрузки мутаций.\n- Генетическая опухоль не является обычной раной: она находится в органном слоте, обрабатывается как отдельный органический риск и после роста запускает forced humanoidity collapse.\n- Рост опухоли не идет, пока носитель мертв или находится внутри вицероида.\n\n**Эффект:** если нужно остановить цикл коллапса, лечить надо причину потери гуманоидности и саму опухоль как органическую проблему, а не просто закрывать симптомы."
						),
					),
				),
				list(
					"id" = "medicine_combat_doll",
					"title" = "Боевая кукла",
					"sections" = list(
						list(
							"title" = "Создание",
							"body" = "- IC-verb **Боевая кукла** доступен живому персонажу.\n- Команда удаляет старую куклу клиента и создает новую перед персонажем или у его ног.\n- Кукла привязывается к владельцу и слушает его указание.\n\n**Эффект:** это тренировочная цель для проверки атак и защит, а не медицинский пациент."
						),
						list(
							"title" = "Управление",
							"body" = "- **Указать на куклу** — запустить или остановить ее цикл атаки.\n- **Обнять/кликнуть рукой без боевого режима** — переключить режим.\n- Кукла подходит к владельцу, смотрит на него и выполняет выбранный режим раз в короткий цикл.\n\n**Эффект:** используйте ее для проверки stab/slash, charged pierce/chop, обхода parry/dodge, dodge и parry."
						),
						list(
							"title" = "Режимы",
							"body" = "- Простые удары: stab.\n- Charged pierce.\n- Простые удары: slash.\n- Charged chop.\n- Хитрый удар против парирования.\n- Быстрый удар против уклонения.\n- Уклонение.\n- Парирование.\n\n**Эффект:** кукла помогает проверить боевую медицину на практике: какие травмы оставляют разные атаки, что видно на сканере и как быстро цель теряет stamina или здоровье."
						),
					),
				),
			),
		),
		list(
			"id" = "kp13_objects",
			"title" = "КП13: Объекты",
			"items" = list(
				list(
					"id" = "kp13_structures",
					"title" = "Структуры",
					"sections" = list(
						list(
							"title" = "Роль",
							"body" = "- **Структуры** — размещаемые объекты мира: мебель, барьеры, станции обслуживания, медицинские установки, свет, контейнеры и похожие стационарные точки.\n- Легкая мобильная структура может быть сложена в предмет, перенесена в инвентаре и снова разложена.\n- Тяжелая структура не предназначена для переноски в руках: ее надо ставить, двигать как объект мира или фиксировать инструментом.\n\n**Эффект:** структуры закрывают физическое оформление сцены и дают профессиям точки работы, а не являются просто декором."
						),
						list(
							"title" = "Складные структуры",
							"body" = "- Реализованы складные варианты: столик, печь, микроволновка, концертная колонка JBL-типа, мехстанция, барьеры, биосканеры, операционные столы, каталки, кресла-каталки, лампы, хим-диспенсеры, бензиновый генератор, холодильник и стазис-кровать.\n- Старые переносные объекты переведены в ту же категорию, если они работают как структура после раскладки.\n- Складной предмет не требует батареи сам по себе: питание нужно только самой рабочей машине, если ее логика этого требует.\n\n**Эффект:** складные структуры дают быстрый полевой сетап без модульности и поэтому не заменяют полноценные стационарные версии."
						),
						list(
							"title" = "Контекст и навыки",
							"body" = "- Контекстные подсказки показывают доступные действия: закрепить, открепить, разложить, сложить, разобрать или обслужить.\n- Действия с инструментами и фиксацией выдают опыт по профессиональным навыкам: строительство, изобретательство, электрика, медицина или химия в зависимости от категории структуры.\n- Унификация идет через категорию структуры, а не через копирование отдельных проверок в каждый объект.\n\n**Эффект:** игрок должен понимать действие из подсказки, а профессия получает опыт за реальные точки своей работы."
						),
					),
				),
				list(
					"id" = "kp13_machinery",
					"title" = "Механизмы",
					"sections" = list(
						list(
							"title" = "База механизма",
							"body" = "- **Механизм** — рабочая машина с состоянием, панелью, обслуживанием, диагностикой, питанием и возможными модулями.\n- Машина может иметь слоты под механизмы, принимать совместимые модули, показывать статус и учитывать износ.\n- Панель открывается инструментом, после чего доступны установка, снятие, ремонт и проверка.\n\n**Эффект:** механизмы должны быть обслуживаемыми объектами, а не черными ящиками с одним кликом."
						),
						list(
							"title" = "Модули",
							"body" = "- Общие модули дают резерв питания, буфер износа, усиленную раму, сервисную шину и утилизацию.\n- Специализированные модули работают для химии, производства, медицины, безопасности, сетевых машин, дверей, зарядников, камер, турелей, торговых автоматов и генераторов.\n- У техники тоже есть слоты под механизмы, но лимит зависит от корпуса и ходовой части.\n\n**Эффект:** модульность усиливает стационарки и технику точечно, без превращения каждого складного предмета в модульную копию."
						),
						list(
							"title" = "Питание и генераторы",
							"body" = "- Энергосистема поддерживает обычные, бензиновые и более тяжелые КП13-генераторы.\n- Бензиновый генератор работает как обычный генератор, но требует горючее через топливную логику.\n- Состояние, нагрев, износ и качество обслуживания влияют на полезный выход.\n\n**Эффект:** генератор является источником инфраструктуры, а топливо и обслуживание становятся частью игры."
						),
						list(
							"title" = "Сбои, EMAG и навыки",
							"body" = "- Сбои и EMAG используют общую логику машинного состояния: машина может терять эффективность, отключаться, бить током, работать нестабильно или переходить в вредное поведение.\n- Отдельный сбой нужен только там, где машине есть что уникально сломать; иначе используется базовая деградация.\n- Диагностика, ремонт, взлом, модульная работа и обслуживание выдают опыт электрики, изобретательства, взлома, анализа или строительства.\n\n**Эффект:** система не плодит искусственные одинаковые поломки, но дает уникальное поведение там, где оно оправдано."
						),
					),
				),
				list(
					"id" = "kp13_vehicles",
					"title" = "Техника",
					"sections" = list(
						list(
							"title" = "Посадка, двери и ремни",
							"body" = "- **ЛКМ пустой рукой** по машине с закрытым капотом вне Fight или перетащи себя на неё левой кнопкой. Если машина требует ключ, без него можно ехать только пассажиром.\n- В меню **Салон** пристегнись. Ремень удержит тебя при резком ударе. Водитель может заблокировать двери снаружи. Изнутри всегда можно выйти через {{key:cyberpunk_exit_car}}, а на АВИ дождись посадки.\n- **Alt+ЛКМ** открывает личное хранилище, **Alt+ПКМ** — гардероб. Для обоих нужен ключ. У чужой машины с открытым капотом **ПКМ** вне Fight запускает переподключение систем."
						),
						list(
							"title" = "Как вытащить человека",
							"body" = "- Дождись остановки. **ПКМ пустой рукой в Fight** по занятой машине вытаскивает водителя к тебе. Перетащи машину **правой кнопкой** на соседнюю свободную клетку, чтобы выбрать человека и место. Человеку без сознания можно помочь вне Fight.\n- Если двери заперты и ключа нет, подтверди разбитие стекла в Fight и повтори действие. Для замены приложи лист стекла к машине.\n- На вытаскивание влияет сила. Ремень добавляет две секунды. Если вытаскивают тебя, открой **Салон** и нажми **Сопротивляться**. Свидетели могут поднять тревогу. Ключ остаётся у прежнего водителя."
						),
						list(
							"title" = "Такси и таксометр",
							"body" = "- Напечатай **модуль таксометра HoloPay** в автолате. Открой отвёрткой капот остановленной машины с пассажирским местом и установи модуль. Закрой капот.\n- Водитель открывает **Салон**, задаёт цену посадки, десяти клеток пути и минуты стоянки. Сохрани тариф и включи таксометр. Для работы нужен счёт на ID.\n- Каждый пассажир сам принимает тариф в **Салоне** и видит свой счёт. До согласия поездка не оплачивается. Считаются только полные десятки клеток и полные минуты стоянки после согласия.\n- При выходе платит только вышедший. Кнопка завершения поездки или выход водителя закрывает оставшиеся счета. Если платёж не прошёл, договоритесь о расчёте через HoloPay."
						),
						list(
							"title" = "Два класса транспорта",
							"body" = "- Простые средства передвижения — каталки, кресла, самокаты, животные и похожие тайловые объекты.\n- **КП13-техника** — машины с попиксельным движением, частями, повреждениями, топливом, пассажирами и вождением.\n- Внутренние тестовые машины на карте переведены на базовую КП13-машину, чтобы не путать тестовый корень с рабочей техникой.\n\n**Эффект:** не каждый транспорт обязан быть КП13-техникой, но киберпанк-машины играют по расширенным правилам."
						),
						list(
							"title" = "Части",
							"body" = "- Машина собирается из корпуса, ходовой части и двигателя.\n- Корпус задает массу, здоровье, места, груз и лимит механизмов. Ходовая задает сцепление, маневр и формат движения. Двигатель задает ускорение, ресурс и тип топлива или батареи.\n- Части имеют состояние, ремонтируются и могут ухудшать итоговые характеристики.\n\n**Эффект:** скорость и живучесть зависят не от одного числа, а от набора деталей и их состояния."
						),
						list(
							"title" = "Вождение и векторы",
							"body" = "- Ввод игрока задает желаемое направление.\n- `forward` — нос машины. Он поворачивается постепенно и является главным направлением наведения.\n- `velocity` — фактическая скорость и направление движения. При заносе машина может ехать не туда же, куда смотрит нос.\n- `grip` — направление сцепления. Разница между `forward`, `velocity` и `grip` дает скольжение.\n- Если нажать против носа, машина сначала тормозит. После остановки она может ехать назад с пониженной скоростью.\n\n**Эффект:** управление абсолютное по клавишам, но машина остается машиной: поворот, торможение, задний ход и занос не телепортируют нос мгновенно."
						),
						list(
							"title" = "Визуал",
							"body" = "- Текущий рабочий отладочный спрайт — один северный спрайт с прямоугольником и стрелкой.\n- Вид спрайта фиксирован в одном направлении, а поворот задается плавной 360-градусной матрицей.\n- Стрелка показывает нос машины, чтобы было понятно, где forward и где задний ход.\n\n**Эффект:** механика вождения читается по одному понятному направлению, без четырехсторонней путаницы."
						),
						list(
							"title" = "Пассажиры, столкновения и опыт",
							"body" = "- Пассажир может высунуться наружу специальной кнопкой: он остается на технике, но считается открытой целью и может вести огонь.\n- Если урон приходит по машине, он может попасть по высунувшимся пассажирам; при нескольких целях распределяется между ними.\n- Столкновение с живым существом не должно выбрасывать водителя. Живую цель отбрасывает пропорционально скорости.\n- Сильный удар о плотную преграду может выбросить водителя только выше повышенного порога.\n- Водитель получает опыт вождения за движение с интервалом, сниженным относительно редких профессиональных действий.\n\n**Эффект:** техника поддерживает боевую посадку, аварии, рискованные столкновения и прокачку за регулярное использование."
						),
					),
				),
			),
		),
		list(
			"id" = "items",
			"title" = "Предметы",
			"items" = list(
				list(
					"id" = "items_basics",
					"title" = "Базовый предмет",
					"sections" = list(
						list(
							"title" = "Состояние",
							"body" = "- У переносимых предметов есть состояние, прочность, качество, производитель, размер и базовая стоимость.\n- Износ, повреждения и испорченность доведены до общей шкалы состояния и влияют на цену, диагностику и пригодность вещи.\n- Базовые предметы получают полный набор данных, чтобы лут, торговля, контракты и инвентарь работали от одного описания."
						),
						list(
							"title" = "Качество и стоимость",
							"body" = "- Качество усиливает или ослабляет базовую ценность предмета и используется вместе с состоянием, редкостью, материалами и легальностью.\n- Стоимость не является только числом продажи: по ней сверяются рынки, торговцы, черный рынок, контракты и награды.\n- Производитель, навыки и перки могут менять эффективность, обслуживание, проверку или ценность предмета там, где это поддержано конкретной механикой."
						),
					),
				),
				list(
					"id" = "items_tiers",
					"title" = "Редкость и T1-T3",
					"sections" = list(
						list(
							"title" = "Тиры",
							"body" = "- **T1** - обычные вещи. Они чаще всего встречаются в луте, продаже и генерации.\n- **T2** - более редкие вещи с лучшими параметрами, ценой или качеством.\n- **T3** - редчайшие вещи. Они появляются редко и должны ощущаться как ценная находка.\n- Для оружия и защиты тир учитывает их базу, качество, материалы, состояние и боевую ценность."
						),
						list(
							"title" = "Лут",
							"body" = "- Лутгенераторы данжей и приключений используют редкость предмета при выборе награды.\n- T1 выпадает чаще всего, T2 заметно реже, T3 имеет минимальный шанс.\n- Испорченные, изношенные и поврежденные варианты могут выпадать отдельно от идеального состояния и влиять на итоговую стоимость."
						),
					),
				),
				list(
					"id" = "items_markets",
					"title" = "Продажа и рынки",
					"sections" = list(
						list(
							"title" = "Датумы продажи",
							"body" = "- Покупка предметов переведена на датумы продажи: один источник задает предмет, цену, наличие, запас, редкость и правила появления.\n- Магазины, торговцы, вендеры и черный рынок цепляются к этим данным, а не держат отдельные ручные списки поведения.\n- Цена продажи строится от предмета и его торгового профиля, поэтому состояние, качество и редкость сохраняют смысл."
						),
						list(
							"title" = "Ротация",
							"body" = "- Набор товаров меняется раз в игровые сутки, сейчас это 30 минут реального времени.\n- Черный рынок может выдать T3 с низким шансом, T2 с шансом выше, T1 чаще всего.\n- Обычные магазины и вендеры имеют более низкие шансы на редкие вещи, поэтому редкая продажа должна оставаться событием."
						),
					),
				),
				list(
					"id" = "items_contracts",
					"title" = "Контракты",
					"sections" = list(
						list(
							"title" = "Предмет в контракте",
							"body" = "- Контракт может требовать конкретный экземпляр предмета или предмет заданного типа. В карточке смотри состав, количество и способ сдачи. Если заказ закреплён за конкретной вещью, другой экземпляр не засчитается.\n- Сдай подходящий предмет тому, кто указан в заказе. Это может быть заказчик, получатель, терминал, зона или вестибюль корпорации. При сдаче через терминал держи предмет в активной руке. Проверь прогресс после сдачи каждой части заказа.\n- Почтовые отправления принимаются и выдаются через терминал. Для подходящих грузов терминал может предложить ИИ-курьера."
						),
						list(
							"title" = "Создание, принятие и расчёт",
							"body" = "- Открой «Работу по контрактам» на терминале или в программе телефона. При создании укажи тип работы, цель, оплату, срок, условия проверки и получателя. Варианты бюджета зависят от доступа к личному, корпоративному или бизнес-счёту.\n- Оплата резервируется сразу. Для принятия нужен банковский счёт и достаточно денег для залога, если он предусмотрен. Именные и корпоративные задания учитывают назначенного исполнителя и доступ к корпорации.\n- Следи за статусом и сроком в карточке. Часть работ подтверждается автоматически, для других нужен «Проверить» рядом с целью или подтверждение заказчика.\n- При выполнении платёж поступает на счёт исполнителя, залог возвращается. Легальный контракт облагается налогом. При отказе, провале или отмене действуют условия о залоге, штрафе и частичной оплате."
						),
						list(
							"title" = "Типы работ и подтверждение",
							"body" = "- **Доставка.** Доставь указанный предмет или партию в точку сдачи.\n- **Добыча.** Сдай подходящие ресурсы. Сверяй тип и количество в карточке.\n- **Ремонт.** Восстанови заданный объект до указанной целостности или работоспособности.\n- **Строительство.** Построй объект нужного типа в нужном месте. Выполнение проверяется при строительстве.\n- **Охрана.** Сохрани цель в безопасности до окончания срока. Кнопка проверки сообщает её текущее состояние. Частичная оплата возможна, если предусмотрена контрактом.\n- **Саботаж.** Система проверяет указанную цель по условию отключения, повреждения или уничтожения из карточки.\n- **Устранение.** В расчёт идёт указанная цель или подходящий тип цели, а подтверждение учитывает условия карточки."
						),
					),
				),
				list(
					"id" = "items_inventory",
					"title" = "Инвентарь",
					"sections" = list(
						list(
							"title" = "Сетка",
							"body" = "- Возьмите предмет в активную руку и наведите на сетку. Голубая рамка показывает, куда он поместится, красная — где ему не хватает места или он не подходит.\n- Нажмите **ЛКМ** по нужной клетке или перетащите вещь из руки. Указанная клетка станет нижним левым углом предмета.\n- При обычном возврате в тот же контейнер вещь займёт прежнее место. Если оно занято, найдётся другое свободное место."
						),
						list(
							"title" = "Поворот",
							"body" = "- **ПКМ** над сеткой поворачивает предмет в активной руке. Положение рамки обновится сразу.\n- С пустой активной рукой нажмите **ПКМ** по уже уложенной вещи, чтобы повернуть её. Если места для поворота нет, она останется на месте."
						),
					),
				),
			),
		),
		list(
			"id" = "production",
			"title" = "Производство",
			"items" = list(
				list(
					"id" = "production_food",
					"title" = "Еда",
					"sections" = list(
						list(
							"title" = "Идея блюда",
							"body" = "- Еда строится вокруг блюда-основы и дополнений к нему.\n- Блюдо создается из ингредиентов через кухонные инструменты: ножи, доски, духовки, грили, микроволновки, процессоры и похожее оборудование.\n- Готовую еду можно дополнять другой едой: дополнение накладывается на основу, хранится вместе с блюдом и учитывается при итоговом качестве.\n\n**Эффект:** кухня работает не только как список рецептов, а как цепочка обработки ингредиентов и сборки блюда."
						),
						list(
							"title" = "Качество",
							"body" = "- У ингредиентов и еды есть уровни качества: disgusting, bad, average, good, excellent.\n- Еда наследует качество продуктов и операций, из которых она была получена.\n- Итоговое качество блюда считается по среднему качеству основы и добавленных частей.\n- Обработка и готовка могут поднимать качество и усиливать эффекты, если блюдо собрано из подходящих ингредиентов.\n\n**Эффект:** хороший продукт и правильная обработка дают более полезную еду, а плохие ингредиенты тянут весь результат вниз."
						),
						list(
							"title" = "Совместимость ингредиентов",
							"body" = "- Любые пищевые связки допустимы, но противоположные вкусы и свойства ухудшают качество.\n- Система сравнивает пищевые типы и дополнительные свойства ингредиентов, чтобы оценить, насколько они подходят друг другу.\n- Несовместимость не запрещает эксперимент, но снижает итог и может сделать блюдо неприятным.\n\n**Эффект:** игрок может собрать странное блюдо, но качественный результат требует сочетаемых основ и добавок."
						),
						list(
							"title" = "Порча",
							"body" = "- Еда и ингредиенты, которые лежат вне холодных зон или холодильников, со временем теряют качество.\n- Порча переводит продукт в низкие уровни качества и может сделать употребление опасным.\n- Испорченная еда дает токсичный вклад и может вызвать рвоту.\n\n**Эффект:** хранение еды важно: холодильники и холодные зоны защищают качество, а оставленная на жаре еда деградирует."
						),
						list(
							"title" = "Пример: сосиска с рисом",
							"body" = "- Мясо пропускается через процессор и превращается в фарш или сырой мясной шар.\n- Мясную массу можно вытянуть в сосиску и пожарить на сковороде.\n- Рис проходит свою цепочку: сухой рис, влажный рис, рисовый шар.\n- Рисовый шар добавляется к сосиске как дополнение.\n- Качество готового блюда определяется средним качеством сосиски, риса и их совместимостью.\n\n**Эффект:** рецепт описывает производственную цепочку, а не одно мгновенное действие."
						),
					),
				),
				list(
					"id" = "production_botany",
					"title" = "Ботаника",
					"sections" = list(
						list(
							"title" = "Грядки и посадка",
							"body" = "- Растения выращиваются на почвенных грядках в земле, пустошах и трущобах либо в гидропонных лотках.\n- Грядку можно создать граблями. Те же грабли убирают сорняки.\n- Лопата используется, чтобы выкопать семена и часть плодов, особенно подземные культуры.\n- Плоды можно использовать как ингредиенты или извлекать из них семена.\n\n**Эффект:** ботаника должна работать не только в стационарных лотках, но и через полевые грядки."
						),
						list(
							"title" = "Вода и удобрения",
							"body" = "- Растения требуют воду и удобрения.\n- Удобрения можно покупать или производить переработкой пищевых продуктов, включая фрукты.\n- Удобрения влияют на скорость роста и плодовитость, вода поддерживает сам рост.\n- После созревания расход воды и удобрений увеличивается.\n- Без воды растение увядает. При низком удобрении рост замедляется, а увядание становится слабее из-за сниженного обмена.\n- Избыток воды или удобрений повреждает почву.\n- У каждого вида есть оптимальные минимумы и максимумы воды и удобрения.\n\n**Эффект:** уход за растением - это удержание ресурсов в рабочем диапазоне, а не простое заливание максимумом."
						),
						list(
							"title" = "Семена",
							"body" = "- Семя хранит оптимальный минимум и максимум воды.\n- Семя хранит оптимальный минимум и максимум удобрения.\n- Семя задает тип плодоношения: дерево с несколькими плодами, растение с одним плодом или подземная культура, которую надо выкапывать.\n- Семя определяет производимый плод, эффекты плода и качество плода.\n\n**Эффект:** семена являются носителем агрономических правил, результата урожая и качества."
						),
						list(
							"title" = "Анализаторы и генная мешалка",
							"body" = "- Семена можно собирать, анализировать и передавать данные между анализатором и генной мешалкой.\n- Генная мешалка позволяет прививать гены растений и химикатов, вызывая мутации.\n- Мутационный потенциал не постоянен: он выше у исходного семени и падает с каждым поколением.\n- При мутации плод может получить дополнительное свойство.\n- Шанс мутации повышается добавлением свойств в мешалке, но за одну операцию в семя можно вложить не больше 10 очков эффектов.\n- Эффекты имеют стоимость в очках.\n\n**Эффект:** селекция строится на ограниченном генетическом бюджете и деградации потенциала по поколениям."
						),
						list(
							"title" = "Риски мутаций",
							"body" = "- Слишком высокая мутационная нагрузка вызывает негативные мутации.\n- Негативные результаты включают опасные варианты вроде цветка-убийцы или живого томата.\n- Химикаты могут повышать мутацию.\n- Мутация снижает качество плода.\n- Качество можно поднять, потратив генетические очки.\n\n**Эффект:** сильная селекция дает новые свойства, но рискует качеством и безопасностью культуры."
						),
						list(
							"title" = "Пчелы и навыки",
							"body" = "- Пчелы ускоряют рост растений.\n- Вне улья пчелы агрессивны.\n- Укус пчелы вводит воспалительный яд.\n- Ботанические навыки усиливают работу с посадкой, ростом, поливом, сбором и мутациями растений.\n\n**Эффект:** пчелы полезны для фермы, но требуют контроля, а навыки повышают надежность ботаники."
						),
					),
				),
				list(
					"id" = "production_resources",
					"title" = "Ресурсы",
					"sections" = list(
						list(
							"title" = "Сущность ресурса",
							"body" = "- Ресурсы - это сущности, нужные для крафта и переработки.\n- Ресурсом считается любой предмет, участвующий в крафте, а также руды и обработанное сырье.\n- Ресурсы могут поступать через добычу, переработку, покупку или доставку, потому что город имеет порт.\n\n**Эффект:** экономика производства опирается на конкретные материальные входы, а не только на абстрактную валюту."
						),
						list(
							"title" = "Руды и плавка",
							"body" = "- Руды перерабатываются на рудных заводах в обработанную руду.\n- Качество руды определяет количество рудных единиц.\n- Металлы, компоненты и камни требуют разное количество единиц для плавки в драгоценные камни, компоненты, слитки или листы.\n- Можно потратить меньше единиц и получить худший продукт либо больше единиц и получить лучший продукт.\n\n**Эффект:** качество сырья и объем вложения напрямую меняют итоговый материал."
						),
						list(
							"title" = "Качество компонентов",
							"body" = "- Качество компонента влияет на характеристики результата крафта.\n- Плохой инструмент может работать заметно хуже: например, плохой гаечный ключ примерно на 40% медленнее.\n- Отличный защитный материал может дать сильный бонус: например, отличный кевлар примерно на 50% лучше отвратительного.\n\n**Эффект:** ресурсная цепочка сохраняет качество от сырья до готового предмета."
						),
						list(
							"title" = "Покупка и доставка",
							"body" = "- Ресурсы можно покупать и доставлять извне.\n- Городской порт объясняет регулярную доставку материалов, компонентов и обработанного сырья.\n- Рынки и контракты могут использовать качество, редкость и состояние ресурса при продаже.\n\n**Эффект:** производство не ограничено только добычей на карте, но доставка имеет экономический смысл."
						),
						list(
							"title" = "Переработка мусора",
							"body" = "- Альтернативный источник ресурсов - переработка мусора.\n- Из достаточного количества мусора можно получать базовые и продвинутые предметы.\n- Пример: стеклянный мусор может быть переработан в цепочку вплоть до алмазов, если хватает объема и технологий.\n\n**Эффект:** мусор становится запасным ресурсным контуром для города."
						),
						list(
							"title" = "Деконструкторы",
							"body" = "- Улучшенные деконструкторы могут давать шанс получить сложные ресурсы вместо простых.\n- Шанс и доступ к сложному выходу зависят от корпоративных решений, улучшений машины и установленных модулей.\n\n**Эффект:** апгрейды переработки открывают более глубокое восстановление материалов из предметов."
						),
					),
				),
			),
		),
		list(
			"id" = "network",
			"title" = "Сеть",
			"items" = list(
				list(
					"id" = "network_overview",
					"title" = "Киберпространство",
					"sections" = list(
						list(
							"title" = "Что это",
							"body" = "- **Киберпространство** - цифровой слой станции, который строится в масштабе **1:1** по объектам физического мира.\n- Узлы собирают сетевые объекты одной зоны: двери, камеры, свет, консоли, APC, тревоги, серверы, терминалы, турели, ботов и импланты.\n- Следы с подписью **TRACE** - быстрые якоря к отдельным объектам вроде дверей, камер и света.\n- Живые носители нейроимпланта отображаются как зеленые нейронные слепки.\n\n**Эффект:** киберпространство позволяет взламывать инфраструктуру, извлекать net-data, атаковать ICE, использовать демонов и взаимодействовать с объектами без физического доступа к ним."
						),
						list(
							"title" = "Аватар",
							"body" = "- Вход создает цифровой аватар рядом с ближайшим сетевым объектом.\n- Тело расслабляется и падает, пока сознание находится в сети.\n- Аватар может двигаться по киберпространству, атаковать узлы, открывать соединения и возвращаться к телу.\n- В обычной сети слишком дальний отход от ближайшей точки привязки замедляет аватар, вызывает перегрев и может повредить мозг.\n- Пока сознание в сети, тело в холодном помещении или рядом с заправленной льдом neural ice bath медленно снижает сетевой перегрев.\n\n**Эффект:** сеть дает удаленный доступ, но длинная незакрепленная проекция опасна для тела."
						),
						list(
							"title" = "Видимость и тревога",
							"body" = "- Провал ICE-последовательности или шумное подключение может поднять тревогу.\n- Камеры и нейроинтерфейсы рядом с целью усиливают обнаружение.\n- Навык взлома снижает заметность следа.\n- При тревоге появляется красный ping между атакующим и целью; сила сигнала зависит от сенсоров и навыка.\n\n**Эффект:** взлом рядом с камерами и владельцами нейроимплантов рискованнее, чем атака по изолированному объекту."
						),
					),
				),
				list(
					"id" = "network_entry",
					"title" = "Вход и выход",
					"sections" = list(
						list(
							"title" = "Нейроимплант",
							"body" = "- Для обычного входа нужен рабочий нейроинтерфейс и живой мозг.\n- Команда **Enter Cyberspace** открывает проекцию в локальный слой.\n- Команда **Exit Cyberspace** возвращает сознание, если аватар достаточно близко к телу или якорю.\n- Возврат блокируется, если аватар ушел слишком далеко от допустимой точки выхода.\n\n**Эффект:** нейроимплант является штатным входом в сеть и основным каналом обратной связи."
						),
						list(
							"title" = "Криптоключи",
							"body" = "- Объекты и нейроинтерфейсы могут иметь криптографический ключ.\n- Если у пользователя есть подходящий ключ, объектный ICE можно обойти как легальный доступ.\n- Ключи могут попадать в интерфейс через награды Завесы, демонов и сетевую работу.\n\n**Эффект:** ключ не ломает ICE, а открывает соответствующий endpoint без атаки."
						),
						list(
							"title" = "Терминалы",
							"body" = "- Кибертерминалы и серверные объекты считаются сильными сетевыми целями.\n- Через терминалы можно получить доступ к программам, демонам, декомпиляции и работе с дисками.\n- Серверные цели обычно имеют больше объектного ICE и больше net-data.\n\n**Эффект:** терминалы - удобный вход в глубокую сетевую игру, но они заметнее и лучше защищены."
						),
					),
				),
				list(
					"id" = "network_nodes",
					"title" = "Узлы, ICE и данные",
					"sections" = list(
						list(
							"title" = "Узлы",
							"body" = "- Узел - группа сетевых объектов, собранная по зоне и близости.\n- Узел имеет общий ICE и список объектов внутри.\n- Отдельные TRACE-объекты дополнительно имеют собственный объектный ICE.\n- После подключения к узлу можно смотреть список объектов и выполнять доступные функции.\n\n**Эффект:** общий ICE защищает вход в узел, а объектный ICE защищает конкретные двери, камеры, свет, серверы и устройства."
						),
						list(
							"title" = "ICE",
							"body" = "- Начни набор в **верхнем ряду**. Второй символ выбери в столбце первого, третий в строке второго. Дальше чередуй столбец и строку. В одном буфере можно собрать несколько цепочек. Любой следующий символ может начать ещё одну.\n- **Сбросить** позволяет начать новую цепочку сверху. Готовые цепочки сохраняются, время и шум не сбрасываются.\n- **Пробить** отправляет все отмеченные цепочки разом. Число на кнопке показывает, сколько защиты снимет удар.\n- При нулевом резерве доступ открыт до перезапуска. Щепка перезапуска на сервере восстанавливает его ЛЁД и защиту узла. В архиве исследований можно заодно сменить ключ сервера."
						),
						list(
							"title" = "Net-data",
							"body" = "- Net-data - цифровой ресурс, получаемый из объектов и пассивного присутствия в сети.\n- Двери, камеры и свет дают малые объемы данных.\n- Терминалы, серверы и важные машины дают больше.\n- Данные объекта извлекаются один раз после доступа, ключа или пробитого объектного ICE.\n\n**Эффект:** net-data тратится на сетевые возможности, разработку и работу с демонами."
						),
					),
				),
				list(
					"id" = "network_control",
					"title" = "Управление объектами",
					"sections" = list(
						list(
							"title" = "App Cracker",
							"body" = "- Программа App Cracker сканирует узлы, показывает DNS-метки, объекты, ICE, доступ и функции.\n- `ls` показывает найденные узлы, `ls -objs` - объекты подключенного узла.\n- `ping` проверяет цель, `select` выбирает объект, `crack` запускает взлом.\n- Команды функций работают только по объектам, к которым есть доступ.\n\n**Эффект:** App Cracker - основной текстовый инструмент для точечной сетевой работы."
						),
						list(
							"title" = "Функции",
							"body" = "- Двери можно открывать и закрывать.\n- Камеры можно глушить, свет - переключать.\n- APC, тревоги, консоли, устройства и интерфейсы имеют собственные endpoint-функции.\n- Если объектный ICE закрыт, функция недоступна до ключа или взлома.\n\n**Эффект:** контроль объекта всегда проверяет доступ именно к выбранному объекту, а не только к узлу."
						),
						list(
							"title" = "Стены",
							"body" = "- Киберстены могут замедлять или блокировать проход.\n- Незавершенная стена замедляет аватар, завершенная блокирует движение.\n- Стены ломаются демонами или прямым взломом кликом по стене.\n- Навык взлома ускоряет ручную атаку и повышает урон по стене.\n\n**Эффект:** стены создают маршрутные барьеры, но не являются абсолютной защитой."
						),
					),
				),
				list(
					"id" = "network_demons",
					"title" = "Демоны",
					"sections" = list(
						list(
							"title" = "Сущность демона",
							"body" = "- Купи на мировом рынке **установочный диск «Компилятор демонов»** за 5000 кр. Вставь его в ноутбук или консоль и в разделе **Диск** скопируй приложение на компьютер. Требуется 48 GQ. Копия приложения также есть на щепке из хранилища «Завесы» 5-го уровня.\n- Извлеки диск и вставь щепку в компьютер. В компиляторе собери демона сразу на щепку или сохрани в библиотеке компьютера и скопируй на щепку позже.\n- **Ручная дека** принимает щепку при применении на деку. Открой деку и выбери **Щепка → На деку**. Alt+ЛКМ по деке извлечёт щепку.\n- **Встроенная дека** доступна с сетевой ОС. Нажми ЛКМ на индикатор настроения и выбери **Открыть деку** на карточке сетевой ОС в разделе «Аугментации и импланты».\n- Вставь щепку через нейроинтерфейс или возьми её в руку. Дека сначала читает выбранную щепку нейроинтерфейса. В библиотеке выбери **Щепка → На деку**. Выбери демона на панели действий, удерживай **СКМ** до готовности и отпусти на цели. Датчики у цели могут засечь запуск и подсветить связь красным лучом. **Стелс** скрывает сигнал запуска.\n- В компиляторе выбери **Сеть**, **ИРЛ** или **Оба режима**. Дека сама выбирает версию при запуске. В Сети «Перегрев» нагревает импланты, в городе «Жар» оставляет ожоги.\n- В двойной сборке настрой каждую версию отдельно. У них общие модификаторы, ключи защиты и перезарядка.\n- Двойная сборка занимает на единицу памяти больше самой объёмной версии и стоит на четверть дороже самой дорогой. Копирование готовой программы бесплатно."
						),
						list(
							"title" = "Цели",
							"body" = "- В Сети можно атаковать ЛЁД узла или выбрать слепок конкретного устройства. Стена перекрывает проход в Сети, а в городе её аналог запирает электронную дверь.\n- Скачок переносит аватар. В городе это рывок по свободному пути. При маскировке аватар исчезает, а тело лишь становится полупрозрачным.\n- Для копирования ключа устройства и правки чужой памяти в городе нужен пробитый ЛЁД и прямой контакт. Для правки оставайся рядом с целью до конца операции."
						),
						list(
							"title" = "Корпорации",
							"body" = "- Демоны и нейроимпланты одного производителя лучше работают вместе. Эдикты корпорации могут усилить её прошивки."
						),
					),
				),
				list(
					"id" = "network_imprints",
					"title" = "Слепки и энграммы",
					"sections" = list(
						list(
							"title" = "Нейронный слепок",
							"body" = "- Подойди в Сети к зелёному слепку или аватару и нажми на него. Они ведут к одному нейроинтерфейсу.\n- После пробоя ЛЬДА можно смотреть глазами цели, вызвать сбой выбранного импланта или **атаковать мозг**. Атака удваивает силу или длительность враждебных демонов. Повторно усилить их нельзя.\n- Выбери имплант для вмешательства. Подавление и подмена настроек сохраняются до перезапуска ЛЬДА. Перехват сигнала длится до 8 секунд, просмотр глазами цели — до 10. Действие **Сопротивляться** прерывает перехват. Разрыв связи закрывает управление. Уже совершённые действия не отменяются.\n- В разделе **Память** можно скопировать отдельную запись, криптоключ или демона встроенной деки. Для чтения переписки нужен личный КПК при цели.\n- После пробоя примени к слепку или аватару демона **Внушение** или **Забвение**. У тебя 30 секунд на одно изменение. Стереть можно заметку, наблюдение, воспоминание или чужой номер в контактах.\n- Купи **щепку перезапуска ЛЬДА** в автомате «Полевая медицина». Активируй её в руке или через свой нейроинтерфейс. Врач может перезапустить защиту при настройке ЛЬДА."
						),
						list(
							"title" = "Энграмма",
							"body" = "- Активируй свободный **энграмматор** без чипа, чтобы выйти в Сеть. Пока ты в Сети, напарник может вставить чистый чип, нажать на сервер и забрать чип через **Alt + ЛКМ**.\n- Пока идёт сеанс, сознание держится за **якорь**. Сначала это сервер, после записи — чип. Чужую запись затереть нельзя. Для возврата подойди в Сети к якорю на 3 клетки или ближе. После переноса или возврата канал занят 5 минут.\n- Обесточенный сервер губит привязанную к нему энграмму. Если якорем стал чип, забери его из сервера. Разрушение активного якоря до освобождения смертельно.\n- Активируй чип с чужой энграммой в руке и выбери **Установить**. Действие **Энграмма** откроет внутренний диалог. Проекцию видите только вы двое.\n- Энграмма может выходить в Сеть и возвращаться к носителю раз в 3 секунды. Рядом с носителем обычная речь энграммы остаётся между вами. Для ответа выбери **Внутренний диалог**.\n- Через 3 минуты без альфа-блокатора энграмма рядом с носителем может перехватить тело. После предупреждения есть 10 секунд, чтобы извлечь чип или принять блокатор.\n- Захват длится до минуты. Носитель видит происходящее и может говорить с энграммой. Энграмма может вернуть тело раньше. Альфа-блокатор из медицинского автомата и «Душелов» прерывают захват."
						),
						list(
							"title" = "Свободная энграмма",
							"body" = "- Проведи 5 минут подряд в Завесе, чтобы освободиться. Связь с прежним носителем оборвётся, а запись на нём исчезнет.\n- В Завесе свободная энграмма восстанавливает по 2 ед. целостности за 4 с. Она не вызывает новых охотников. Старые продолжают погоню, патрули и охрана хранилищ видят её.\n- В обычной Сети поначалу приходится двигаться вдвое медленнее. После первых 30 минут в Завесе замедление и штраф к проверкам ослабевают, после следующих 30 исчезают. Ещё 30 минут усиливают демонов вне Завесы на 25%. Выход из Завесы сбрасывает прогресс текущей ступени."
						),
					),
				),
				list(
					"id" = "network_veil",
					"title" = "Завеса",
					"sections" = list(
						list(
							"title" = "Опасная зона",
							"body" = "- Чёрный Заслон (Завеса) — красная зона за пределами обычной сети.\n- В Заслоне аватар свободно движется без якорей и не получает перегрев от расстояния. Тело продолжает нагреваться от самого подключения. Чтобы завершить сеанс, вернись в радиус 7 клеток от тела.\n- Чем дальше от обычной Сети, тем чаще Заслон отвечает на вторжение. В 50 клетках от ближайшего участка Сети шанс достигает 100%. За одной проекцией Заслон отправляет до двух охотников одновременно. Патрули и охрана хранилищ могут присоединиться к погоне."
						),
						list(
							"title" = "Аналоги",
							"body" = "- Жёлтый силуэт в красной зоне — **Аналог**. Патруль замечает проекцию в радиусе 12 клеток. Если он уже взял след, оторваться за счёт расстояния нельзя. Охота продолжается по всей Завесе.\n- Прерви контакт через **Исчезновение** или выйди на голубой участок обычной Сети. Когда маскировка спадёт, ближайший охотник может заметить тебя снова.\n- У Аналога 45 ед. прочности. Бей его сетевым **Пробоем** или **Перегревом**. Вплотную он наносит 6–12 ед. урона каждые 0,6 с и может перегреть нейроинтерфейс, украсть данные или повредить демона на деке.\n- У аватара 30 ед. целостности. При нуле сеанс обрывается, а мозг получает 90 ед. урона от обратной связи."
						),
						list(
							"title" = "Хранилища",
							"body" = "- В Завесе могут появляться сетевые хранилища и старые data vault.\n- Хранилище можно вытянуть в физический мир и открыть дедигитайзером.\n- У старых хранилищ дежурят Аналоги. Гибель двух Аналогов рядом с хранилищем повышает его уровень и усиливает охрану. Попробуй увести охотников подальше.\n- Награда может включать данные, ключи и редкие цифровые объекты.\n\n**Эффект:** глубокая сеть дает лучший лут, но требует подготовки, защиты и пути назад."
						),
					),
				),
			),
		),
		list(
			"id" = "city_infrastructure",
			"title" = "Инфраструктура города",
			"items" = list(
				list(
					"id" = "city_power",
					"title" = "Энергетика",
					"sections" = list(
						list(
							"title" = "Сеть питания",
							"body" = "- Основа питания использует tgStation-систему: источники энергии, кабели, powernet, APC и потребление машин.\n- Внутренние помещения обычно питаются через APC своей Area.\n- Уличные, наружные и отдельные механизмы могут требовать прямой кабельной связи с внешней сетью или источником.\n- Источниками могут быть генераторы, городская инфраструктура, закупка энергии у правительства или корпоративная доставка энергии.\n\n**Эффект:** если механизм не получает питание через APC, ищите кабель, источник и связь с powernet."
						),
						list(
							"title" = "Машины и зарядки",
							"body" = "- Машины используют обычные проверки питания, каналы потребления и `use_energy()`.\n- Зарядные станции, батареи, генераторы и модульные улучшения работают через существующую систему машин.\n- Модули могут менять потребление, скорость зарядки и генерацию.\n- Электрика отвечает за питание, проводку, зарядки, генераторы и EMP-связанные задачи.\n\n**Эффект:** энергетика остается общей для города, машин и оборудования, а не отдельной ручной симуляцией."
						),
					),
				),
				list(
					"id" = "city_lightweight_atmos",
					"title" = "Воздух и атмосфера",
					"sections" = list(
						list(
							"title" = "Area-воздух",
							"body" = "- Полная станционная LINDA-атмосфера не используется как основная модель города.\n- Обычный кислород и CO2 хранятся в Area, а не как постоянная смесь на каждом turf.\n- Открытая Area считается бесконечно чистой и восполняет воздух.\n- Закрытая Area может постепенно терять кислород от дыхания и получать CO2.\n\n**Эффект:** для дыхания важна зона, в которой находится персонаж, а не скрытая газовая смесь каждого пола."
						),
						list(
							"title" = "Дыхание",
							"body" = "- Легкие берут кислород из Area.\n- При нехватке кислорода персонаж начинает задыхаться.\n- CO2 и токсичное качество воздуха могут наносить вред.\n- Маски, фильтры, внутренние баллоны и защиты от дыма продолжают влиять на дыхание.\n\n**Эффект:** закрытые помещения, подземные зоны и опасные среды имеют простой и быстрый учет воздуха."
						),
						list(
							"title" = "Трубы и установки",
							"body" = "- Трубы больше не означают полноценную комнатную LINDA-смесь.\n- Они работают как связь между канистрами, установками, вентами, скрубберами и совместимыми машинами.\n- Выпущенный газ преобразуется в временное облако, если попадает в среду.\n\n**Эффект:** трубная сеть обслуживает оборудование и выпуск газа, но не заставляет город считать атмосферу каждого тайла."
						),
					),
				),
				list(
					"id" = "city_clouds",
					"title" = "Дым, газ и облака",
					"sections" = list(
						list(
							"title" = "Облако",
							"body" = "- Облако - временный gas effect на turf: дым, токсин, plasma, огонь, холод, кислород, CO2, химический дым и другие эффекты.\n- Облако может нести реагенты, снижать видимость, действовать через дыхание или касание.\n- Облако постепенно рассеивается; малое количество исчезает.\n- Облака текут на соседние проходимые turf и реагируют на направление вентиляции.\n\n**Эффект:** необычный газ существует как локальное облако, а не как постоянное состояние комнаты."
						),
						list(
							"title" = "Химия и опасность",
							"body" = "- Химический дым теперь создает chemical cloud и переносит реагенты через lightweight atmos.\n- Реагенты могут попадать при дыхании или касании, если защита не блокирует эффект.\n- Пламя, холод, кислота, токсины и давление задаются типом облака.\n- Химия усиливает работу с дымом, реагентами и опасными облаками.\n\n**Эффект:** гранаты, реакции и машины дыма используют общий механизм облаков."
						),
						list(
							"title" = "Тревоги",
							"body" = "- Опасные облака могут запускать тревоги Area.\n- Вентиляция и скрубберы могут уводить или чистить scrubbable-облака.\n- Сильное облако может временно менять локальное чтение сканера и условия на своем turf.\n\n**Эффект:** опасность видна как локальная авария, но не превращает всю Area в постоянную газовую смесь."
						),
					),
				),
				list(
					"id" = "city_temperature",
					"title" = "Температура",
					"sections" = list(
						list(
							"title" = "Где хранится",
							"body" = "- Базовая температура хранится у Area.\n- Локальная температура может быть у облака на turf.\n- Обычный turf без облака не является постоянным хранилищем температуры.\n- Сканеры и живые существа получают итоговую температуру из Area и облака на текущем turf.\n\n**Эффект:** система быстрая: зона задает фон, облако задает локальную аномалию."
						),
						list(
							"title" = "Эффекты",
							"body" = "- Жара и холод могут наносить HEAT/COLD-урон через обычные проверки среды.\n- Холод может помогать снижать перегрев имплантов, если соответствующая механика использует температуру окружения.\n- Жара может усиливать перегрев механизмов и имплантов, если они реагируют на среду.\n- Вентиляция постепенно возвращает Area к нормальной температуре, а облака могут ее сдвигать.\n\n**Эффект:** температура влияет на комфорт, тело и технику без возврата к полной turf-атмосфере."
						),
					),
				),
				list(
					"id" = "city_vents_filters",
					"title" = "Вентиляция и фильтры",
					"sections" = list(
						list(
							"title" = "Венты и скрубберы",
							"body" = "- Венты пополняют Area воздухом из открытой чистой среды или совместимой системы.\n- Скрубберы чистят CO2 Area и scrubbable-облака.\n- Работа зависит от питания, включения, направления, сварки, поломки и целостности.\n- Устройства могут засоряться и терять эффективность.\n\n**Эффект:** вентиляция управляет воздухом, облаками и температурой, но не включает полную LINDA-атмосферу комнат."
						),
						list(
							"title" = "Обслуживание",
							"body" = "- Засоренные фильтры можно обслуживать инструментом.\n- Строительство ускоряет работу с корпусами, вентиляцией, стенами и укреплениями.\n- Электрика важна для питания, проводки и энергетической части оборудования.\n- Изобретательство связано с модулями, батареями, зарядными устройствами и механизмами.\n\n**Эффект:** технические навыки влияют на эксплуатацию городской инфраструктуры."
						),
					),
				),
				list(
					"id" = "city_environment_skills",
					"title" = "Навыки среды",
					"sections" = list(
						list(
							"title" = "Выживание",
							"body" = "- Выживание снижает тяжесть вреда от опасной среды, если персонаж проходит соответствующие проверки.\n- Это влияет на удушье, токсичность и вредные облака, но не усиливает полезные облака.\n- Защита, маски и внутренний воздух остаются важнее навыка.\n\n**Эффект:** выживание помогает пережить плохую среду, но не заменяет оборудование."
						),
						list(
							"title" = "Профессии",
							"body" = "- Химия отвечает за газы, реагенты, дым и опасные облака.\n- Электрика отвечает за питание, проводку, зарядки, генераторы и EMP.\n- Строительство отвечает за корпуса, вентиляцию, стены и укрепления.\n- Изобретательство отвечает за модули, батареи, зарядные устройства и механизмы.\n\n**Эффект:** инфраструктура города завязана на разные специализации, а не на один универсальный инженерный навык."
						),
					),
				),
			),
		),
		list(
			"id" = "city_roles",
			"title" = "Роли города",
			"items" = list(
				list(
					"id" = "city_roles_basics",
					"title" = "Общее",
					"sections" = list(
						list(
							"title" = "Что задает роль",
							"body" = "- Роль задает стартовое имущество, доступные стартовые задачи, стартовые бонусы и направление игры.\n- Роль не задает билд персонажа: характеристики, навыки, перки, черты и корпоративная привязка остаются отдельным выбором игрока.\n- Игрок может заранее подготовить очки и получить их из префов, а роль только задает стартовую рамку.\n\n**Эффект:** роль помогает войти в городскую жизнь, но не запирает персонажа в одном стиле игры."
						),
						list(
							"title" = "Жители",
							"body" = "- Житель - базовая городская роль для игроков, которые сами выбирают занятие.\n- Житель может работать, торговать, открывать бизнес, вступать в договоренности, выполнять услуги или просто быть частью жизни города.\n- Для NPC житель означает обычного городского персонажа, который поддерживает фон города и может получать простые городские задачи.\n\n**Эффект:** житель не обязан иметь отдельный сценарий от роли; его геймплей задает сам игрок."
						),
					),
				),
				list(
					"id" = "city_roles_civic",
					"title" = "Городские роли",
					"sections" = list(
						list(
							"title" = "Офицер",
							"body" = "- Офицер занимается патрулем, охраной важных лиц и зданий, разбором нелегальных ситуаций и доставкой задержанных.\n- На текущем этапе офицер получает отдельный полицейский skillchip для списка розыска и содержания.\n- НПЦ-полиция может доставлять задержанных в участок; активный розыск при доставке переводится в содержание.\n\n**Эффект:** офицер связан с городским порядком и полицейской инфраструктурой, но право и наказания остаются IC-вопросом."
						),
						list(
							"title" = "Член Совета",
							"body" = "- Член Совета - отдельная городская роль для работы с правительством и кризисными решениями.\n- Роль рассчитана на переговоры, сверку данных, работу с представителями корпораций и решения по чрезвычайному положению.\n- В городе для Совета предусмотрены защищенные зоны: гермоврата и терминал блокировки ближайших гермоврат.\n\n**Эффект:** член Совета получает политическую и защитную инфраструктуру, а не боевой билд."
						),
						list(
							"title" = "Наемник",
							"body" = "- Наемник работает через контракты: доставка, поиск, сопровождение, услуги, серые поручения и задания от бизнеса, корпораций или правительства.\n- Стартовая основа роли - особый телефон с предустановленным приложением контрактов.\n- Дополнительное оружие и снаряжение наемников не входят в этот блок.\n\n**Эффект:** роль сразу подключает игрока к контрактной работе без отдельной жесткой профессии."
						),
					),
				),
				list(
					"id" = "city_roles_corporate",
					"title" = "Корпоративные роли",
					"sections" = list(
						list(
							"title" = "Стажер, агент и специалист",
							"body" = "- Стажер - стартовая корпоративная роль без сильной власти, которую можно развить внутри корпорации.\n- Агент - боевое и оперативное направление: охрана, перехваты, саботаж, похищения и сопровождение задач.\n- Специалист - небоевое направление для развития корпорации, исследований, услуг, производства и контрактов.\n\n**Эффект:** корпоративная роль задает направление работы внутри корпорации, но билд игрок собирает отдельно."
						),
						list(
							"title" = "Корпоративные специализации",
							"body" = "- Benn тянет медицину, импланты, химию и биотехнологии.\n- Ryaznov тянет инженерку, строительство, добычу, ремонт и техническую экипировку.\n- Starlight тянет логистику, поставки, транспорт, маршруты и городскую доставку.\n- Представитель управляет местным подразделением и заинтересован в развитии корпорации и прибыли.\n\n**Эффект:** специализация объясняет, чем корпорат полезен корпорации, без создания отдельного билда вместо игрока."
						),
					),
				),
				list(
					"id" = "city_roles_limits",
					"title" = "Ограничения и NPC",
					"sections" = list(
						list(
							"title" = "Бонусы и ограничения",
							"body" = "- Роль может давать небольшой бонус к статам, навыку, стартовым деньгам, транспорту, доступу, экипировке или корпоративной связи.\n- Ограниченные роли выдаются по статистике игрока или решению администрации.\n- Ограничения роли не должны заменять билд и не должны автоматически решать IC-право.\n\n**Эффект:** роль дает стартовый вес, но не отменяет развитие персонажа и решения игроков."
						),
						list(
							"title" = "NPC на ролях",
							"body" = "- Важные городские роли могут временно занимать NPC, чтобы город не выглядел пустым.\n- NPC могут поддерживать патруль, охрану, доставку, ремонт, торговлю или нападения в пределах своей задачи.\n- Если игрок занимает роль, NPC-замещение для этой роли может быть удалено или не использоваться.\n\n**Эффект:** NPC закрывают пустоты города, но не заменяют живого игрока там, где игрок уже взял роль."
						),
						list(
							"title" = "Отложенные роли",
							"body" = "- Антагонисты, банды, мутанты, конструкты, рой и армия спасения остаются отдельной отложенной частью.\n- Их логика, цели и ограничения будут описываться после утверждения идей блока.\n\n**Эффект:** текущий Кодекс фиксирует городские, корпоративные и контрактные роли, не притворяясь, что антаги уже готовы."
						),
					),
				),
			),
		),
		list(
			"id" = "city_economy",
			"title" = "Городская экономика",
			"items" = list(
				list(
					"id" = "city_business",
					"title" = "Бизнес",
					"sections" = list(
						list(
							"title" = "Предприятие игрока",
							"body" = "- Бизнес - персистентное предприятие игрока в городе.\n- Создается через терминал ведения бизнеса и после развертывания привязывается к нейроинтерфейсу владельца.\n- Владелец управляет направлением, легальностью, складом, работниками, оплатой, счетом и доступами к терминалу.\n- Доступы можно выдавать другим персонажам, но сохранение и загрузка бизнеса не доступны для взлома ради защиты от грифа.\n\n**Правило:** сохранить бизнес можно сколько угодно раз, загрузить сохраненный бизнес можно только один раз за раунд."
						),
						list(
							"title" = "Сохранение",
							"body" = "- Сохранение фиксирует планировку, оборудование, мебель, склад, терминалы, автоматы, защитные системы и счет.\n- Загрузка восстанавливает сохраненное состояние в новом раунде.\n- Сохранение и загрузка считаются владельческими действиями, а не обычными правами доступа.\n\n**Эффект:** игрок может развивать устойчивое предприятие между раундами, не превращая сохранение в инструмент захвата чужого имущества."
						),
						list(
							"title" = "Легальный и нелегальный бизнес",
							"body" = "- Легальный бизнес зарегистрирован, платит налоги, виден в городском реестре бизнесов и может пользоваться наймом и контрактами.\n- Нелегальный бизнес существует без регистрации, не обязан занимать официальный лот и может работать хоть из квартиры или дома.\n- Нелегальный бизнес не использует системы официального найма и контрактов.\n- Главное различие - налоги, публичная известность и доступ к официальным системам города.\n\n**Эффект:** город поддерживает и витринные компании, и подпольную экономику."
						),
					),
				),
				list(
					"id" = "city_holopay",
					"title" = "HoloPay и таксопарк",
					"sections" = list(
						list(
							"title" = "Касса и чаевые",
							"body" = "- Нажми **ПКМ по своей ID** или примени её правой кнопкой к свободному полу. На территории предприятия касса сотрудника с доступом к терминалу подключится к предприятию. Перед расчётом проверь получателя.\n- Вне боя настройки откроются сразу. Чтобы вернуться к ним, нажми **ЛКМ по кассе** пустой рукой или той же ID. Выбери вывеску, значок, цену и долю. Нулевая цена позволяет покупателю указать сумму. Предприятие запоминает последнюю настройку каждого кассира.\n- Покупатель платит через проекцию, картой или чипом. Если разрешены чаевые, их отправляют отдельно прямо кассиру. **ПКМ своей картой** по кассе убирает проекцию."
						),
						list(
							"title" = "Доля от продаж",
							"body" = "- В бизнес-терминале открой **Персонал**. Владелец устанавливает долю сотрудника и её предел. Кассир может уменьшить свою долю и снова поднять её до предела. Эта настройка общая для кассы, мобильных счетов от предприятия и такси.\n- При доле 30% из 100 кр. за продажу 30 получит сотрудник, 70 уйдут предприятию. Распределение видно в истории предприятия. Оклад начисляется отдельно."
						),
						list(
							"title" = "Счёт без кассы",
							"body" = "- Встань рядом с клиентом или сядь с ним в одну машину. Для удалённого расчёта нажми на значок счёта рядом с контактом в Ситилинке. Оба нейроинтерфейса должны работать. Для расчёта на месте нажми **Alt+ЛКМ по клиенту** вне боя или выбери его через **IC → HoloPay — выставить счёт**. Выбери получателя, укажи услугу и сумму.\n- Покупатель выбирает счёт и подтверждает платёж. Кроме личного счёта доступны средства предприятия с правом на финансы и корпорации с правом управления. Отмена не списывает деньги."
						),
						list(
							"title" = "Привязка такси",
							"body" = "- На территории предприятия владелец прикладывает **модуль связи торгового автомата** к машине с таксометром под открытым капотом. Нужен доступ к зажиганию. Повторное применение снимает привязку. Заверши поездку перед обслуживанием.\n- Тариф таксопарка меняет владелец за рулём. Водителю нужны ключ и доступ к терминалу предприятия. На личной машине без привязки водитель получает всю оплату. Подробнее в разделе **Техника → Такси и таксометр**."
						),
					),
				),
				list(
					"id" = "city_warehouse_logistics",
					"title" = "Склады и логистика",
					"sections" = list(
						list(
							"title" = "Склад бизнеса",
							"body" = "- Склад - выделенная часть помещения, откуда бизнес пополняет товары, ингредиенты и ресурсы.\n- Автоматы, протолаты, фабрикаторы и другие машины могут брать материалы из связанного склада.\n- Для склада нужна зона разгрузки 3x3, через которую проходят погрузка и разгрузка дронов или машин.\n- Законно отвести все бизнес-помещение под склад или выставку.\n\n**Эффект:** ресурсы не нужно хранить по ящикам во всех комнатах, если бизнес настроил складскую зону."
						),
						list(
							"title" = "Цены и связи",
							"body" = "- Владелец выставляет цену за единицу товара и может задавать скидку или надбавку для корпораций и гражданских поставок.\n- Через терминал настраивается автопополнение и предел излишков, которые можно отдавать по запросам.\n- При восстановлении бизнеса владелец выбирает, с какими складами он связан для закупки и отдачи.\n- Доступ к отдельным складам можно блокировать или запрашивать.\n\n**Эффект:** склад работает как торговая и производственная точка, а не только как комната хранения."
						),
						list(
							"title" = "Доставка",
							"body" = "- Автоматические запросы на пополнение сначала выбирают склады с низкой ценой товара.\n- Между складами летает АВИ - заранее подготовленная транспортная машина; посадка и взлет являются визуальной частью процесса.\n- В автоматы и терминалы товары доставляются дронами: один вид товара за рейс, но в любом количестве.\n- АВИ вызываются владельцем через терминал бизнеса или терминал доставки склада.\n\n**Эффект:** логистика связывает бизнесы, склады, автоматы и городские поставки в одну экономическую сеть."
						),
					),
				),
				list(
					"id" = "city_credits_taxes",
					"title" = "Кредиты, счета и налоги",
					"sections" = list(
						list(
							"title" = "Кредит",
							"body" = "- Кредит - универсальная валюта обмена.\n- Деньги хранятся на банковских счетах игроков, корпораций и бизнесов.\n- Счет - уникальная виртуальная запись, с которой списываются и на которую зачисляются средства.\n- Банковские данные считаются размещенными на правительственных серверах.\n\n**Эффект:** экономика города строится вокруг счетов, переводов, налогов, закупок и продаж."
						),
						list(
							"title" = "Доходы и рынок",
							"body" = "- Игроки и корпорации могут зарабатывать продажей товаров за пределы карты.\n- Средства можно выводить через закупки извне.\n- Биржевые игры зависят от показателей корпорации, чьи акции используются.\n\n**Эффект:** городская экономика связана не только с локальными покупками, но и с внешним рынком."
						),
						list(
							"title" = "Налоги",
							"body" = "- Легальный бизнес и корпорации платят налоги правительству.\n- Неуплата отображается в правительственных или корпоративных терминалах.\n- Игроки сами решают, взыскивать долг, договариваться или урегулировать вопрос иначе.\n\n**Эффект:** налоги являются поводом для политики, давления и сделок, а не только автоматическим числом."
						),
					),
				),
				list(
					"id" = "city_corporations",
					"title" = "Корпорации",
					"sections" = list(
						list(
							"title" = "Роль в городе",
							"body" = "- Корпорации - ядро городской экономики и крупные публичные силы.\n- Базовые участники системы: Benn, Ryaznov, Starlight и правительственный блок.\n- Корпорации управляют счетами, сотрудниками, ролями, зарплатами, доступами, сервисами, исследованиями и эдиктами.\n- Корпоративная работа ведется через терминалы и программу Ntos Corporations.\n\n**Эффект:** корпорация дает направление, инфраструктуру, бренд и экономические рычаги."
						),
						list(
							"title" = "Сотрудники и роли",
							"body" = "- Сотрудников можно вводить в корпорацию, назначать им роль, зарплату и доступы.\n- Роли задают направление работы и не требуют отдельной системы автонайма или должностных шаблонов.\n- Зарплатные ведомости и выплаты проходят через корпоративный счет.\n\n**Эффект:** управление персоналом остается привязанным к ролям и живым решениям игроков."
						),
						list(
							"title" = "Исследования и эдикты",
							"body" = "- Корпорации накапливают исследовательские данные и открывают технологии.\n- Эдикты меняют правила работы корпорации, усиливают сервисы или задают корпоративную политику.\n- У корпораций есть публичная и закрытая информация, а также производители и брендовые линейки.\n\n**Эффект:** корпорация развивается не только деньгами, но и технологическим и политическим весом."
						),
					),
				),
				list(
					"id" = "city_corporate_services",
					"title" = "Сервисы, агенты и бренды",
					"sections" = list(
						list(
							"title" = "Сервисы",
							"body" = "- Benn работает с медициной, телом, химией, дыханием, скрытностью и страховыми эффектами.\n- Ryaznov закрывает технические, инженерные, ремонтные, энергетические и защитные задачи.\n- Starlight специализируется на доставке, возврате, транспорте, маяках, маршрутах и логистическом влиянии.\n- Заявка на сервис оплачивается и либо выполняется автоматически, либо уходит в очередь.\n\n**Эффект:** корпорации продают не только предметы, но и городские услуги."
						),
						list(
							"title" = "Агенты",
							"body" = "- У корпораций есть пул агентов для выполнения сервисных задач.\n- Временные NPC-агенты могут появляться для подтверждения и сопровождения услуги.\n- Невыполненные заявки можно выставлять как публичные аутсорс-контракты.\n\n**Эффект:** сервисы можно отыгрывать через игроков, агентов и контрактную систему."
						),
						list(
							"title" = "Брендовые предметы",
							"body" = "- Benn: Lifeline analyzer, ClearBreath medipen, PulseGuard vial, PulseTab и ClearTab.\n- Ryaznov: Rivet welder, Torque wrench, Gridkey multitool и Prybar.\n- Starlight: Beacon lamp, Burst radio, Pathfinder multitool и Quickjack.\n- Брендовые наборы поддерживают стиль и специализацию корпорации.\n\n**Эффект:** корпорации узнаются в игре через услуги, оборудование и расходники."
						),
					),
				),
				list(
					"id" = "city_government",
					"title" = "Правительство",
					"sections" = list(
						list(
							"title" = "Финансовый надзор",
							"body" = "- Правительство ведет налоговый мониторинг корпораций, бизнесов и жилья.\n- В терминале видны долги, ставки, принудительные переводы и сбор задолженностей.\n- Правительство может управлять директивами, арендой жилья и экстренными голосованиями.\n\n**Эффект:** правительство является финансовым и административным центром города."
						),
						list(
							"title" = "Санкции",
							"body" = "- Корпорации могут получать штраф, аудит или приостановку.\n- Бизнесы могут получать штраф, аудит или отзыв легального статуса.\n- Санкции являются игровым инструментом давления и урегулирования, а не заменой отыгрыша.\n\n**Эффект:** нарушения становятся поводом для конфликта, переговоров и административных решений."
						),
					),
				),
				list(
					"id" = "city_map_status",
					"title" = "Карта и тестовый режим",
					"sections" = list(
						list(
							"title" = "Текущее состояние",
							"body" = "- Настоящая карта города будет собираться отдельно.\n- Код корпораций, бизнеса, правительства, терминалов, плат и дизайнов существует независимо от финального расположения на карте.\n- Для тестов оставлен временный IC-verb `(TEMP) Create Corporate Terminal`, который создает корпоративный или правительственный терминал на текущем тайле.\n\n**Эффект:** механики можно тестировать до релизной карты."
						),
						list(
							"title" = "Что останется для карты",
							"body" = "- На настоящей карте нужно выбрать места для правительственных и корпоративных терминалов.\n- Нужно расставить офисы, бизнес-лоты, склады, зоны разгрузки, вывески и доступы.\n- Временный verb должен быть удален перед релизом, когда появится настоящая карта и нормальная выдача терминалов.\n\n**Эффект:** незакрытая часть карты - это размещение и оформление, а не отсутствие базового кода."
						),
					),
				),
			),
		),
		list(
			"id" = "cyberpunk_ai",
			"title" = "Городской ИИ",
			"items" = list(
				list(
					"id" = "cyberpunk_ai_civilians",
					"title" = "Гражданские NPC",
					"sections" = list(
						list(
							"title" = "Обычное поведение",
							"body" = "- Гражданские NPC используют стандартный tg AI controller: задачи, память и маршруты хранятся в blackboard, а действия выполняются через AI behaviors.\n- В спокойном состоянии они могут патрулировать район, выполнять простую работу, доставку, ремонт или ожидание по назначенной городской задаче.\n- Если рядом нет наблюдателей, часть задач может идти в фантомном режиме: NPC логически продолжает маршрут или работу без полного физического тика тела.\n\n**Эффект:** гражданские создают движение города, но не обязаны физически просчитываться каждую секунду вне зоны игроков."
						),
						list(
							"title" = "Реакция на события",
							"body" = "- Гражданский NPC реагирует на задачу, угрозу, повреждение, маршрут, груз и доступные возможности своего профиля.\n- При доставке он идет к источнику, подбирает груз, несет его получателю и при необходимости возвращается в точку возврата.\n- При ремонте он идет к цели и чинит ее, если профиль позволяет ремонт.\n- При исчезновении цели, груза или маршрута задача может быть провалена с причиной в blackboard.\n\n**Эффект:** поведение зависит не от скрытого сценария, а от текущего состояния задачи и возможностей NPC."
						),
						list(
							"title" = "Наблюдаемость",
							"body" = "- Если игрок, камера или другой наблюдатель может увидеть NPC, он должен быть физически представлен в актуальной фазе задачи.\n- При выходе из фантомного режима NPC появляется около своей расчетной позиции; если он нес груз, система пытается восстановить физическое состояние груза.\n- Cross-Z наблюдение учитывает соседние уровни у маршрута и целей, чтобы NPC не оставался невидимым там, где его можно заметить.\n\n**Эффект:** игрок не должен видеть пустое место там, где по расчету городской ИИ уже должен находиться."
						),
					),
				),
				list(
					"id" = "cyberpunk_ai_hostiles",
					"title" = "Враги и охрана",
					"sections" = list(
						list(
							"title" = "Угрозы",
							"body" = "- Враждебные, охранные и полицейские NPC используют threat blackboard: цель угрозы, уровень угрозы и профиль роли.\n- Боевой профиль разрешает реакцию на угрозы, помощь союзникам и передачу тревоги ближайшим боеспособным NPC.\n- Раненый NPC может сменить поведение: прекратить давление, отступить или запросить помощь, если его профиль и состояние это позволяют.\n\n**Эффект:** враги и охрана реагируют через общую систему AI, а не через отдельную глобальную боевую автоматику."
						),
						list(
							"title" = "Фракции и роли",
							"body" = "- Роль NPC задает вес задач: рабочие лучше подходят для ремонта и доставок, контракторы для контрактов, охрана и полиция для патруля и защиты.\n- Фракция может ограничивать, какой NPC примет задачу или чей приказ будет учитывать.\n- Охранные NPC могут получать задачу сопровождения или доставки задержанной цели в безопасную/служебную зону.\n\n**Эффект:** разные NPC могут использовать один механизм задач, но выбирать и исполнять их с разными приоритетами."
						),
						list(
							"title" = "Фантомное состояние",
							"body" = "- Вне наблюдения враг или охранник может продолжать простую задачу компактно: маршрут, возврат, ожидание или завершение работы.\n- Если NPC был ранен, фантомное состояние хранит здоровье и может ухудшаться со временем.\n- Уровень ИИ снижает шанс фантомного провала маршрута: слабый NPC чаще теряет задачу, сильный стабильнее доходит.\n\n**Эффект:** опасность не исчезает за пределами экрана, но и не требует полного физического просчета каждой скрытой сцены."
						),
					),
				),
				list(
					"id" = "cyberpunk_ai_delivery",
					"title" = "MULE и AVi",
					"sections" = list(
						list(
							"title" = "Общее назначение",
							"body" = "- **MULE** и **AVi** относятся к логистике Starlight и используются для доставки груза между точками.\n- Игрок указывает pickup, dropoff и список грузов; система проверяет валидность точек и запускает подходящий транспорт.\n- Стоимость Starlight-доставки зависит от типа транспорта и количества груза.\n\n**Эффект:** это сервисная доставка, а не ручное телепортирование предметов."
						),
						list(
							"title" = "MULE",
							"body" = "- MULE используется для наземной доставки.\n- Он требует, чтобы pickup и dropoff находились на одном Z-уровне.\n- Если маршрут или точки не подходят, заказ отклоняется и оплата должна быть возвращена логикой сервиса.\n\n**Эффект:** MULE дешевле и проще, но ограничен обычным наземным маршрутом."
						),
						list(
							"title" = "AVi",
							"body" = "- AVi используется для воздушной доставки и подходит для маршрутов, где наземный MULE неудобен.\n- Он создается на точке pickup и получает задачу доставки до dropoff через собственную логику транспорта.\n- AVi дороже, но лучше подходит для многоуровневого города и срочной логистики.\n\n**Эффект:** AVi закрывает воздушный слой доставки и помогает связывать районы, разделенные высотой или сложной геометрией."
						),
						list(
							"title" = "Связь с городским ИИ",
							"body" = "- Обычные NPC-курьеры и транспортная доставка используют разные исполнители, но одну городскую идею: источник, получатель, груз, состояние и результат.\n- NPC-курьер идет через AI controller и GOAP-задачу; MULE/AVi идут через транспортную логику.\n- Контрактная доставка может вызвать AI-курьера, если предмет подходит под условия контракта.\n\n**Эффект:** игрок выбирает между живым курьером, наземной машиной и воздушной доставкой по цене, доступности и риску."
						),
					),
				),
			),
		),
	)
	return codex_entries

/datum/codex/proc/build_wound_reference()
	var/list/sections = list()
	var/static/list/severities = list("Тривиальная", "Умеренная", "Тяжёлая", "Критическая", "Утрата")
	for(var/datum/wound/wound as anything in GLOB.all_wound_pregen_data)
		var/severity = severities[wound::severity + 1]
		var/body = "**Тяжесть** — [severity].\n\n[wound::desc]\n\n**Лечение**\n\n[wound::treat_text]"
		sections += list(list("id" = "[wound]", "title" = wound::name, "body" = body))
	return list("id" = "medicine_wound_reference", "title" = "Справочник ран", "sections" = sections)

/datum/codex/proc/build_brain_trauma_reference()
	var/list/sections = list()
	var/static/list/resilience = list("Базовая", "Хирургическая", "Требует специальной операции", "Связана с раной головы", "Необычная", "Постоянная")
	for(var/datum/brain_trauma/trauma as anything in valid_subtypesof(/datum/brain_trauma))
		if(!trauma::known_trauma || (ispath(trauma, /datum/brain_trauma/mild/phobia) && trauma != /datum/brain_trauma/mild/phobia))
			continue
		var/body = "**Диагноз сканера** — [trauma::scan_desc].\n\n**Обычная стойкость** — [resilience[trauma::resilience]].\n\n[trauma::desc]"
		if(trauma::symptoms)
			body += "\n\n**Симптомы**\n\n[trauma::symptoms]"
		sections += list(list("id" = "[trauma]", "title" = trauma::name, "body" = body))
	return list("id" = "medicine_trauma_reference", "title" = "Справочник травм мозга", "sections" = sections)

/datum/codex/proc/build_surgery_reference()
	var/list/sections = list()
	var/list/operations = list()
	for(var/path in GLOB.operations.operations_by_typepath)
		var/datum/surgery_operation/operation = GLOB.operations.operations_by_typepath[path]
		if(!(operation.operation_flags & OPERATION_NO_WIKI))
			operations += operation
	sortTim(operations, GLOBAL_PROC_REF(cmp_name_asc))
	var/static/list/requirement_titles = list("Обязательные условия", "Хотя бы одно из условий", "Дополнительные условия", "Что блокирует этап")
	for(var/datum/surgery_operation/operation as anything in operations)
		var/body = operation.rnd_desc || operation.desc
		var/list/tools = list()
		for(var/obj/item/tool as anything in operation.implements)
			if(tool == /obj/item/shovel/giant_wrench)
				continue
			if(tool == IMPLEMENT_HAND)
				tools += "Пустая рука"
			else if(istext(tool))
				tools += capitalize(tool)
			else if(tool == /obj/item)
				tools += operation.get_any_tool()
			else if(ispath(tool, /obj/item))
				tools += capitalize(format_text(tool::name))
		if(length(tools))
			body += "\n\n**Подходящие инструменты**\n\n- [jointext(tools, "\n- ")]"
		if(operation.type in GLOB.operations.locked)
			body += "\n\nЭтап требует доступного хирургического протокола."
		var/list/groups = operation.get_requirements()
		for(var/index in 1 to length(groups))
			var/list/requirements = groups[index]
			if(length(requirements))
				body += "\n\n**[requirement_titles[index]]**\n\n- [jointext(requirements, "\n- ")]"
		sections += list(list("id" = "[operation.type]", "title" = capitalize(operation.name), "body" = body))
	return list("id" = "medicine_surgery_reference", "title" = "Справочник операций", "sections" = sections)

/client/proc/self_notes()
	set name = "View Admin Remarks"
	set category = "OOC"
	set desc = "View the notes that admins have written about you"

	if(!CONFIG_GET(flag/see_own_notes))
		to_chat(usr, span_notice("Sorry, that function is not enabled on this server."))
		return

	browse_messages(null, usr.ckey, null, TRUE)

/client/proc/self_playtime()
	set name = "View tracked playtime"
	set category = "OOC"
	set desc = "View the amount of playtime for roles the server has tracked."

	if(!CONFIG_GET(flag/use_exp_tracking))
		to_chat(usr, span_notice("Sorry, tracking is currently disabled."))
		return

	new /datum/job_report_menu(src, usr)

// Ignore verb
/client/verb/select_ignore()
	set name = "Ignore"
	set category = "OOC"
	set desc ="Ignore a player's messages on the OOC channel"

	// Make a list to choose players from
	var/list/players = list()

	// Use keys and fakekeys for the same purpose
	var/displayed_key = ""

	// Try to add every player who's online to the list
	for(var/client/C in GLOB.clients)
		// Don't add ourself
		if(C == src)
			continue

		// Don't add players we've already ignored if they're not using a fakekey
		if((C.key in prefs.ignoring) && !C.holder?.fakekey)
			continue

		// Don't add players using a fakekey we've already ignored
		if(C.holder?.fakekey in prefs.ignoring)
			continue

		// Use the player's fakekey if they're using one
		if(C.holder?.fakekey)
			displayed_key = C.holder.fakekey

		// Use the player's key if they're not using a fakekey
		else
			displayed_key = C.key

		// Check if both we and the player are ghosts and they're not using a fakekey
		if(isobserver(mob) && isobserver(C.mob) && !C.holder?.fakekey)
			// Show us if the player is a ghost or not after their displayed key
			// Add the player's displayed key to the list
			players["[displayed_key](ghost)"] = displayed_key

		// Add the player's displayed key to the list if we or the player aren't a ghost or they're using a fakekey
		else
			players[displayed_key] = displayed_key

	// Check if the list is empty
	if(!length(players))
		// Express that there are no players we can ignore in chat
		to_chat(src, span_infoplain("There are no other players you can ignore!"))

		// Stop running
		return

	// Sort the list
	players = sort_list(players)

	// Request the player to ignore
	var/selection = tgui_input_list(src, "Select a player", "Ignore", players)

	// Stop running if we didn't receieve a valid selection
	if(isnull(selection) || !(selection in players))
		return

	// Store the selected player
	selection = players[selection]

	// Check if the selected player is on our ignore list
	if(selection in prefs.ignoring)
		// Express that the selected player is already on our ignore list in chat
		to_chat(src, span_infoplain("You are already ignoring [selection]!"))

		// Stop running
		return

	// Add the selected player to our ignore list
	prefs.ignoring.Add(selection)

	// Save our preferences
	prefs.save_preferences()

	// Express that we've ignored the selected player in chat
	to_chat(src, span_infoplain("You are now ignoring [selection] on the OOC channel."))

// Unignore verb
/client/verb/select_unignore()
	set name = "Unignore"
	set category = "OOC"
	set desc = "Stop ignoring a player's messages on the OOC channel"

	// Check if we've ignored any players
	if(!length(prefs.ignoring))
		// Express that we haven't ignored any players in chat
		to_chat(src, span_infoplain("You haven't ignored any players!"))

		// Stop running
		return

	// Request the player to unignore
	var/selection = tgui_input_list(src, "Select a player", "Unignore", prefs.ignoring)

	// Stop running if we didn't receive a selection
	if(isnull(selection))
		return

	// Check if the selected player is not on our ignore list
	if(!(selection in prefs.ignoring))
		// Express that the selected player is not on our ignore list in chat
		to_chat(src, span_infoplain("You are not ignoring [selection]!"))

		// Stop running
		return

	// Remove the selected player from our ignore list
	prefs.ignoring.Remove(selection)

	// Save our preferences
	prefs.save_preferences()

	// Express that we've unignored the selected player in chat
	to_chat(src, span_infoplain("You are no longer ignoring [selection] on the OOC channel."))

/client/proc/show_previous_roundend_report()
	set name = "Your Last Round"
	set category = "OOC"
	set desc = "View the last round end report you've seen"

	SSticker.show_roundend_report(src, report_type = PERSONAL_LAST_ROUND)

/client/proc/show_servers_last_roundend_report()
	set name = "Server's Last Round"
	set category = "OOC"
	set desc = "View the last round end report from this server"

	SSticker.show_roundend_report(src, report_type = SERVER_LAST_ROUND)

/client/verb/fit_viewport()
	set name = "Fit Viewport"
	set category = "Special" // BANDASTATION REPLACEMENT: Original: "OOC"
	set desc = "Fit the width of the map window to match the viewport"

	// Fetch aspect ratio
	var/view_size = getviewsize(view)
	var/aspect_ratio = view_size[1] / view_size[2]

	// Calculate desired pixel width using window size and aspect ratio
	var/list/sizes = params2list(winget(src, "[SKIN_MAINWINDOW_SPLIT];[SKIN_MAPWINDOW]", "size"))

	// Client closed the window? Some other error? This is unexpected behaviour, let's
	// CRASH with some info.
	if(!sizes["[SKIN_MAPWINDOW].size"])
		CRASH("sizes does not contain mapwindow.size key. This means a winget failed to return what we wanted. --- sizes var: [sizes] --- sizes length: [length(sizes)]")

	var/list/map_size = splittext(sizes["[SKIN_MAPWINDOW].size"], "x")

	var/split_size = splittext(sizes["[SKIN_MAINWINDOW_SPLIT].size"], "x")
	var/split_width = text2num(split_size[1])

	// Window is minimized, we can't get proper data so return to avoid division by 0
	if (!split_width)
		return

	// Gets the type of zoom we're currently using from our view datum
	// If it's 0 we do our pixel calculations based off the size of the mapwindow
	// If it's not, we already know how big we want our window to be, since zoom is the exact pixel ratio of the map
	var/zoom_value = src.view_size?.zoom || 0

	var/desired_width = 0
	if(zoom_value)
		desired_width = round(view_size[1] * zoom_value * ICON_SIZE_X)
	else

		// Looks like we expect mapwindow.size to be "ixj" where i and j are numbers.
		// If we don't get our expected 2 outputs, let's give some useful error info.
		if(length(map_size) != 2)
			CRASH("map_size of incorrect length --- map_size var: [map_size] --- map_size length: [length(map_size)]")
		var/height = text2num(map_size[2])
		desired_width = round(height * aspect_ratio)

	if (text2num(map_size[1]) == desired_width)
		// Nothing to do
		return

	// Avoid auto-resizing the statpanel and chat into nothing.
	desired_width = min(desired_width, split_width - 300)

	// Calculate and apply a best estimate
	// +4 pixels are for the width of the splitter's handle
	var/pct = 100 * (desired_width + 4) / split_width
	winset(src, SKIN_MAINWINDOW_SPLIT, "splitter=[pct]")

	// Apply an ever-lowering offset until we finish or fail
	var/delta
	for(var/safety in 1 to 10)
		var/after_size = winget(src, SKIN_MAPWINDOW, "size")
		map_size = splittext(after_size, "x")
		var/got_width = text2num(map_size[1])

		if (got_width == desired_width)
			// success
			return
		else if (isnull(delta))
			// calculate a probable delta value based on the difference
			delta = 100 * (desired_width - got_width) / split_width
		else if ((delta > 0 && got_width > desired_width) || (delta < 0 && got_width < desired_width))
			// if we overshot, halve the delta and reverse direction
			delta = -delta/2

		pct += delta
		winset(src, SKIN_MAINWINDOW_SPLIT, "splitter=[pct]")

/// Attempt to automatically fit the viewport, assuming the user wants it
/client/proc/attempt_auto_fit_viewport()
	if (!prefs?.read_preference(/datum/preference/toggle/auto_fit_viewport))
		return
	// No need to attempt to fit the viewport on non-initialized clients as they'll auto-fit viewport right before finishing init
	if(fully_created)
		INVOKE_ASYNC(src, VERB_REF(fit_viewport))

/client/verb/policy()
	set name = "Show Policy"
	set desc = "Show special server rules related to your current character."
	set category = null // BANDASTATION REPLACEMENT: Original: "OOC"

	//Collect keywords
	var/list/keywords = mob.get_policy_keywords()
	var/header = get_policy(POLICY_VERB_HEADER)
	var/list/policytext = list(header)
	var/anything = FALSE
	for(var/keyword in keywords)
		var/p = get_policy(keyword)
		if(p)
			policytext += p
			policytext += "<hr>"
			anything = TRUE
	if(!anything)
		policytext += "No related rules found."

	var/datum/browser/browser = new(usr, "policy", "Server Policy", 600, 500)
	browser.set_content(policytext.Join(""))
	browser.open()

/client/verb/fix_stat_panel()
	set name = "Fix Stat Panel"
	set hidden = TRUE

	init_verbs()

/client/proc/export_preferences()
	set name = "Export Preferences"
	set desc = "Export your current preferences to a file."
	set category = "Special" // BANDASTATION REPLACEMENT: Original: "OOC"

	ASSERT(prefs, "User attempted to export preferences while preferences were null!") // what the fuck

	prefs.savefile.export_json_to_client(usr, ckey)

/client/verb/map_vote_tally_count()
	set name = "Show Map Vote Tallies"
	set desc = "View the current map vote tally counts."
	set category = "OOC" // BANDASTATION REPLACEMENT: Original: "Server"
	to_chat(mob, SSmap_vote.tally_printout)


/client/verb/linkforumaccount()
	set category = null // BANDASTATION REPLACEMENT: Original: "OOC"
	set name = "Link Forum Account"
	set desc = "Validates your byond account to your forum account. Required to post on the forums."

	var/uri = CONFIG_GET(string/forum_link_uri)
	if(!uri)
		to_chat(src, span_warning("This feature is disabled."))
		return

	if (!SSdbcore.Connect())
		to_chat(src, span_danger("No connection to the database."))
		return

	if  (is_guest_key(ckey))
		to_chat(src, span_danger("Guests can not link accounts."))
		return

	var/token = generate_account_link_token()

	var/datum/db_query/query_set_token = SSdbcore.NewQuery("INSERT INTO phpbb.tg_byond_oauth_tokens (`token`, `key`) VALUES (:token, :key)", list("token" = token, "key" = key))
	if(!query_set_token.Execute())
		to_chat(src, span_danger("Failed to insert account link token into database, please try again later."))
		qdel(query_set_token)
		return

	qdel(query_set_token)

	to_chat(src, "Now opening a window to login to your forum account, your account will automatically be linked the moment you log in. If this window doesn't load, Please go to <a href=\"[uri]?token=[token]\">[uri]?token=[token]</a> - This link will expire in 30 minutes.")
	src << link("[uri]?token=[token]")

/client/proc/generate_account_link_token()
	var/static/entropychain
	if (!entropychain)
		if (fexists("data/entropychain.txt"))
			entropychain = file2text("entropychain.txt")
		else
			entropychain = "LOL THERE IS NO ENTROPY #HEATDEATH"
	else if (prob(rand(1,15)))
		text2file("data/entropychain.txt", entropychain)

	var/datum/db_query/query_get_token = SSdbcore.NewQuery("SELECT [random_string()], [random_string()]", list(random_string_args(entropychain), random_string_args(entropychain)))

	if(!query_get_token.Execute())
		to_chat(src, span_danger("Failed to get random string token from database. (Error #1)"))
		qdel(query_get_token)
		return

	if(!query_get_token.NextRow())
		to_chat(src, span_danger("Could not locate your token in the database. (Error #2)"))
		qdel(query_get_token)
		return

	entropychain = "[query_get_token.item[2]]"
	return query_get_token.item[1]


/client/proc/random_string()
	return "SHA2(CONCAT(RAND(),UUID(),?,RAND(),UUID()), 512)"

/client/proc/random_string_args(entropychain)
	return "[entropychain][GUID()][rand()*rand(999999)][world.time][GUID()][rand()*rand(999999)][world.timeofday][GUID()][rand()*rand(999999)][world.realtime][GUID()][rand()*rand(999999)][time2text(world.timeofday)][GUID()][rand()*rand(999999)][world.tick_usage][computer_id][address][ckey][key][GUID()][rand()*rand(999999)]"
