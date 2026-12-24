//CYBERPUNK CORPORATIONS - Starlight edicts.
/proc/cyberpunk_starlight_edicts()
	return list(
		list("id" = "starlight_trade_subscription", "name" = "Trade Subscription", "level" = 1, "description" = "Citizens and businesses may subscribe for faster Starlight delivery and direct corporate hand-ins."),
		list("id" = "starlight_self_statistics", "name" = "Self-Statistics", "level" = 1, "description" = "Purchases, deliveries, contracts, sales, and Starlight vending generate market data."),
		list("id" = "starlight_supply_cert", "name" = "Supply Certification", "level" = 1, "description" = "Starlight vendors use larger and more frequent stock support."),
		list("id" = "starlight_trade_analysis", "name" = "Trade Analysis", "level" = 2, "description" = "Citizens may order goods to coordinates or beacons."),
		list("id" = "starlight_route_registry", "name" = "Route Registry", "level" = 2, "description" = "Starlight vehicles generate exploitation route data."),
		list("id" = "starlight_return_program", "name" = "Return Program", "level" = 2, "description" = "Non-Starlight goods may be returned for credits."),
		list("id" = "starlight_cargo_tracking", "name" = "Cargo Tracking", "level" = 3, "description" = "Starlight orders can be routed to drone beacons."),
		list("id" = "starlight_aggressive_ads", "name" = "Aggressive Advertising", "level" = 3, "description" = "Starlight infrastructure emits mood influence and market data collection waves."),
		list("id" = "starlight_suppression_loop", "name" = "Suppression Circuit", "level" = 3, "description" = "Starlight offensive systems can add control, psychic, or slowing effects."),
		list("id" = "starlight_log_help", "name" = "Logistics Help", "level" = 4, "description" = "Citizens may use cargo drones for coordinate movement and item delivery."),
		list("id" = "starlight_mass_production", "name" = "Mass Production", "level" = 4, "description" = "Assembly and production are faster on Starlight property, with copy chances."),
		list("id" = "starlight_phase_tuning", "name" = "Phase Tuning", "level" = 4, "description" = "Teleport and shimmer equipment works better on Starlight property."),
		list("id" = "starlight_log_observation", "name" = "Log Observation", "level" = 5, "description" = "Starlight cargo receives tracking beacons visible to buyers."),
		list("id" = "starlight_route_archive", "name" = "Route Archive", "level" = 5, "description" = "Transport and drone hauling provide research and foreign tech scanning."),
		list("id" = "starlight_phase_guardians", "name" = "Phase Guardians", "level" = 5, "description" = "Threats near Starlight infrastructure can trigger phase defense drones.")
	)

/proc/cy_starlight_directives()
	return list(
		list("id" = "starlight_service", "level" = 1, "branch" = "Машиностроение", "name" = "Транспортировка", "description" = "Вызванное через приложение такси приезжает за 2 минуты. С подпиской за минуту приезжает более прочная машина."),
		list("id" = "starlight_stock", "level" = 1, "branch" = "Логистика", "name" = "Сертификация поставок", "description" = "Обычный запас товаров вырастает на 15%. Пополнение трижды за игровые сутки."),
		list("id" = "starlight_dispenser", "level" = 1, "branch" = "Материаловедение", "name" = "Автоупаковка", "description" = "Автомат может выдвинуть химический диспенсер для приготовления смесей."),
		list("id" = "starlight_phase", "level" = 1, "branch" = "Прикладная физика", "name" = "Фазовая связь", "description" = "Подписчики получают доступ к гардеробу и вызову собственной машины через автомат."),
		list("id" = "starlight_exchange", "level" = 2, "branch" = "Машиностроение", "name" = "Обменный парк", "description" = "При замене машины в зачёт идёт 50% остаточной стоимости, с подпиской — 75%. Совместимые компоненты можно перенести, остальные возвращаются владельцу."),
		list("id" = "starlight_market", "level" = 2, "branch" = "Логистика", "name" = "Глобализация", "description" = "Если товар закончился, автомат предлагает заказать его с глобального рынка."),
		list("id" = "starlight_ore", "level" = 2, "branch" = "Материаловедение", "name" = "Разбор материалов", "description" = "Сдавайте руду и материалы для исследований. Подписчику платят 25 кр. за единицу руды и 50 кр. за готовый материал."),
		list("id" = "starlight_storage", "level" = 2, "branch" = "Прикладная физика", "name" = "Личные склады", "description" = "ПКМ по автомату позволяет сдать до 10 вещей с доставкой за 3 минуты. С подпиской — до 15 вещей за 1 минуту."),
		list("id" = "starlight_lift", "level" = 3, "branch" = "Машиностроение", "name" = "Стопкран", "description" = "Выдвижные распорки автомата позволяют установить автомобиль и заменить его детали."),
		list("id" = "starlight_distribution", "level" = 3, "branch" = "Логистика", "name" = "Подключение", "description" = "В режиме распределения автомат заказывает ресурсы и снабжает генераторы и автомобили в радиусе 2 клеток."),
		list("id" = "starlight_return", "level" = 3, "branch" = "Материаловедение", "name" = "Программа возврата", "description" = "Автомат выкупает неконтрактный товар другой корпорации за 40% цены, с подпиской — за 60%. Сданный предмет уничтожается."),
		list("id" = "starlight_portal", "level" = 3, "branch" = "Прикладная физика", "name" = "Фазовое пополнение", "description" = "Запасы пополняются мгновенно через порталы, включая поставки предприятий и шахты."),
	)
