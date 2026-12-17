// Concrete Cyberpunk perk datums. Skills reference these types through perk_types.

/datum/skill_perk/physical/charisma/stealth/perk_1
	name = "Начинающий"
	desc = "Максимальный хамелеон в тени повышен на {value}%."
	effectiveness_values = list(20, 30, 40)

/datum/skill_perk/physical/charisma/stealth/perk_2
	name = "Умелый"
	desc = "При передвижении в скрытности хамелеон снижается до {value}%."
	effectiveness_values = list(30, 45, 60)

/datum/skill_perk/physical/charisma/stealth/perk_3
	name = "Обученный"
	desc = "Количество люменов для активации хамелеона снижается на {value} за уровень."
	effectiveness_values = list(0.25, 0.38, 0.5)

/datum/skill_perk/physical/charisma/stealth/perk_4
	name = "Эксперт"
	desc = "+{value}% скорости в режиме скрытности."
	effectiveness_values = list(10, 15, 20)

/datum/skill_perk/physical/charisma/stealth/perk_5
	name = "Профессионал"
	desc = "Атака из скрытности повышает множитель до x1.{value}."
	effectiveness_values = list(5, 7.5, 10)

/datum/skill_perk/physical/charisma/stealth/perk_6
	name = "Мастер"
	desc = "Хамелеон может составлять до {value}%."
	effectiveness_values = list(70, 85, 100)

/datum/skill_perk/physical/charisma/theft/perk_1
	name = "Начинающий"
	desc = "Позволяет ощупывать вещи и вытаскивать содержимое хранилищ."
	rank_descriptions = list(
		"Можно ощупать карманы и пояс, достать предмет из пояса.",
		"Можно обыскать карманы, пояс и куртку и достать вещь из них.",
		"Можно обыскать карманы, пояс, куртку и рюкзак и достать вещь из них.",
	)
	effectiveness_values = list(1, 2, 3)

/datum/skill_perk/physical/charisma/theft/perk_2
	name = "Умелый"
	desc = "Шанс заметить обыск или кражу снижен на {value} процентных пунктов."
	effectiveness_values = list(10, 15, 20)

/datum/skill_perk/physical/charisma/theft/perk_3
	name = "Обученный"
	desc = "При обыске и краже хамелеон на {value}% эффективнее скрывает вас от посторонних глаз."
	effectiveness_values = list(20, 30, 40)

/datum/skill_perk/physical/charisma/theft/perk_4
	name = "Эксперт"
	desc = "Скорость переподключения зажигания автомобиля увеличена на {value}%."
	effectiveness_values = list(50, 75, 100)

/datum/skill_perk/physical/charisma/theft/perk_5
	name = "Профессионал"
	desc = "Обыск, кража и восстановление после трюка ускорены на {value}%."
	effectiveness_values = list(50, 75, 100)

/datum/skill_perk/physical/charisma/theft/perk_6
	name = "Мастер"
	desc = "Ловкость рук позволяет красть одним движением."
	rank_descriptions = list(
		"Короткое нажатие СКМ позволяет мгновенно украсть вещь. Шанс успеха зависит от Ловкости. Для аккуратной кражи удерживайте СКМ.",
		"Можно обыскивать и красть на ходу, в том числе мгновенно.",
		"Можно обыскивать и красть на ходу с расстояния до двух клеток.",
	)
	effectiveness_values = list(1, 2, 3)

/datum/skill_perk/physical/charisma/inspiration/perk_1
	name = "Начинающий"
	desc = "{value}% опыта члена когорты передается остальным."
	effectiveness_values = list(25, 37.5, 50)

/datum/skill_perk/physical/charisma/inspiration/perk_2
	name = "Умелый"
	desc = "Размер когорты повышается на +{value} человека за уровень."
	effectiveness_values = list(2, 3, 4)

/datum/skill_perk/physical/charisma/inspiration/perk_3
	name = "Обученный"
	desc = "Положительные эффекты на одного члена когорты дают остальным {value}% эффекта."
	effectiveness_values = list(50, 75, 100)

/datum/skill_perk/physical/charisma/inspiration/perk_4
	name = "Эксперт"
	desc = "Полученное одним членом когорты настроение передается остальным с {value}% силой."
	effectiveness_values = list(50, 75, 100)

/datum/skill_perk/physical/charisma/inspiration/perk_5
	name = "Профессионал"
	desc = "При получении настроения время защиты членов когорты возрастает на {value}%."
	effectiveness_values = list(50, 75, 100)

/datum/skill_perk/physical/charisma/inspiration/perk_6
	name = "Мастер"
	desc = "При получении эффектов персонажи не теряют сознание. Смерть все еще возможна."
	effectiveness_values = list(1, 1, 1)

/datum/skill_perk/physical/charisma/style/perk_1
	name = "Начинающий"
	desc = "{value_1}% шанс, что осмотревший вас в течение {value_2} минут получит небольшой бонус настроения."
	effectiveness_values = list(10, 15, 20)
	effectiveness_by_key = list(
		"value_1" = list(10, 15, 20),
		"value_2" = list(5, 7.5, 10),
	)

/datum/skill_perk/physical/charisma/style/perk_2
	name = "Умелый"
	desc = "При осмотре видно состояние человека."
	rank_descriptions = list(
		"При осмотре видно настроение человека.",
		"При осмотре видны настроение, голод, жажда и усталость.",
		"При осмотре видны настроение, голод, жажда, усталость, боль и признаки стресса.",
	)
	effectiveness_values = list(1, 2, 3)

/datum/skill_perk/physical/charisma/style/perk_3
	name = "Обученный"
	desc = "После совершения действия предмет получает ваш статус на 30 секунд; любой, кто повторяет действие этим предметом, получает увеличенный на {value_2}% бонус опыта."
	effectiveness_values = list(20, 30, 40)
	effectiveness_by_key = list(
		"value_1" = list(30, 30, 30),
		"value_2" = list(20, 30, 40),
	)

/datum/skill_perk/physical/charisma/style/perk_4
	name = "Эксперт"
	desc = "Игроки в пределах видимости на расстоянии до 6 клеток получают {value}% вашего опыта. Недавние нападавшие исключены на 30 секунд."
	effectiveness_values = list(20, 30, 40)

/datum/skill_perk/physical/charisma/style/perk_5
	name = "Профессионал"
	desc = "Получаемый опыт от показателя стиля увеличен на +{value}%."
	effectiveness_values = list(20, 30, 40)

/datum/skill_perk/physical/charisma/style/perk_6
	name = "Мастер"
	desc = "Если вас успешно атакуют, есть {value}% шанс дезориентировать противника."
	effectiveness_values = list(20, 30, 40)
