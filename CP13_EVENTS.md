# События CyberPunk13 для Сторипланнера

## Базовые события

В базе `SSevents` в CyberPunk13 есть 111 событий. В колонке «Условия» указаны минимум живых игроков-гуманоидов без AFK, время от начала раунда и лимит запусков за раунд. Вызов требует пройти проверку контроллера, ограничение карты и предварительную проверку. Лимит 0 закрывает естественный запуск. Для обычной взвешенной выборки вес 0 исключает выбор, а у Сторипланнера веса пакетов свои. Принудительный админский вызов может обходить обычный допуск. [Контроллер](code/modules/events/_event.dm#L4), [Выбор событий](code/controllers/subsystem/events.dm#L25).

В репозитории `EVENTS_CONFIG_ENABLED` выключен. Поправки `events.json` в строках относятся к сборке, в которой этот флаг включён. Условия в таблице начинаются со значений DM и учитывают переопределения BandaStation. [Конфигурация](config/game_options.txt#L159), [Поправки](config/events.json).

Cyberpunk Test считается планетарной картой. Контроллеры с `EVENT_SPACE_ONLY` на ней не регистрируются. Лёгкая сборка дополнительно пропускает создание пустого космического Z и зоны рудников. [Карта](_maps/cyberpunk_test.json), [Загрузка уровней](code/controllers/subsystem/mapping.dm#L134).

### Район и экипаж

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Bureaucratic Error | Перераспределяет доступные слоты профессий и меняет роль по умолчанию для переполнения. | 0 / 20 мин / 1 | [bureaucratic_error](code/modules/events/bureaucratic_error.dm#L1) |
| Disease Outbreak: Advanced | Заражает подходящих членов экипажа сгенерированной болезнью. | 35 / 15 мин / 1 · Нужен подходящий живой кандидат для заражения. Сила ритуала волшебника 2–6. | [disease_outbreak](code/modules/events/disease_outbreak.dm#L168) |
| Disease Outbreak: Classic | Заражает подходящего члена экипажа одной из стандартных болезней. | 10 / 20 мин / 1 · Нужен подходящий живой кандидат для заражения. Сила ритуала волшебника 2–6. | [disease_outbreak](code/modules/events/disease_outbreak.dm#L26) |
| Fake Virus | Выдаёт здоровым персонажам временные ложные симптомы и сообщения о болезни. | 0 / 20 мин / 20 · Нужны сознательные игроки с ролью экипажа без иммунитета к вирусам. | [fake_virus](code/modules/events/fake_virus.dm#L1) |
| False Alarm | Проигрывает объявление другого события без его последствий. | 0 / 20 мин / 5 · Нужен хотя бы один эффект или Dynamic-правило с разрешённым ложным объявлением. | [false_alarm](code/modules/events/false_alarm.dm#L1) |
| Ion Storm | Добавляет случайный закон активному станционному ИИ. Настройки допускают другие изменения законов и сбои ботов. | 2 / 20 мин / 20 · Для эффекта на законы нужен живой дееспособный станционный ИИ. Сила ритуала волшебника 2–7. | [ion_storm](code/modules/events/ion_storm.dm#L1) |
| Mass Hallucination | Выбирает одинаковый сценарий галлюцинаций для подходящих живых персонажей. | 1 / 20 мин / 2 · Действует на подходящих живых углеродных мобов. Исключает ЦК и внестанционных мобов без клиента. Сила ритуала волшебника 0–2. | [mass_hallucination](code/modules/events/mass_hallucination.dm#L1) |
| Mice Migration | Заселяет станцию мышами и может создать Крысиного короля. | 0 / 20 мин / 20 · Для эффекта нужны цели штатного спавнера миграции. | [mice_migration](code/modules/events/mice_migration.dm#L1) |
| Random Heart Attack | Вызывает остановку сердца у подходящего персонажа. | 40 / 20 мин / 2 · Нужен подходящий игрок экипажа. Отсеиваются отсутствие работающего сердца, критическое состояние и уже идущая остановка сердца. Сила ритуала волшебника 6–7. | [heart_attack](code/modules/events/heart_attack.dm#L1) |
| Space Vines | Создаёт очаг растущих лоз. Среди мутаций возможны ловушки для людей. | 10 / 20 мин / 3 · Сила ритуала волшебника 4–7. | [vine_event](code/modules/events/space_vines/vine_event.dm#L1) |
| Spontaneous Brain Trauma | Выдаёт случайную травму мозга одному подходящему члену экипажа. | 13 / 20 мин / 20 · Нужен живой игрок экипажа с мозгом. Сила ритуала волшебника 2–6. | [brain_trauma](code/modules/events/brain_trauma.dm#L1) |
| Wisdom Cow | Спавнит корову, которая сообщает случайную мудрость. | 0 / 20 мин / 1 | [wisdomcow](code/modules/events/wisdomcow.dm#L1) |
| Wormholes | Создаёт подвижные порталы, телепортирующие наступивших на них существ и предметы. | 2 / 20 мин / 3 · Сила ритуала волшебника 3–7. | [wormholes](code/modules/events/wormholes.dm#L3) |

### Инфраструктура и экономика

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Brand Intelligence | Заражает автоматы один за одним. Они атакуют людей, пока не выведен из строя исходный автомат. | 15 / 20 мин / 1 · Нужен хотя бы один плотный автомат с onstation. Без цели setup прекращается. Сила ритуала волшебника 2–6. | [brand_intelligence](code/modules/events/brand_intelligence.dm#L1) |
| Camera Failure | Отключает случайно выбранные камеры наблюдения. | 0 / 20 мин / 20 · Для эффекта нужны включённые камеры на станционных Z. | [camerafailure](code/modules/events/camerafailure.dm#L1) |
| Communications Blackout | Даёт тяжёлый ЭМИ телекоммуникациям и контроллерам трамваев. Радиосвязь временно пропадает. | 0 / 20 мин / 20 · Нужны телекомы или контроллеры трамваев, чтобы получить наблюдаемый эффект. Сила ритуала волшебника 0–3. | [communications_blackout](code/modules/events/communications_blackout.dm#L1) |
| Electrical Storm | Выводит из строя лампы в нескольких зонах рядом с эпицентрами. | 5 / 10 мин / 20 · Нужны эпицентры на карте и АПЦ в зоне удара. Сила ритуала волшебника 0–4. | [electrical_storm](code/modules/events/electrical_storm.dm#L1) |
| Grey Tide | Блокирует двери одного или нескольких подразделений в открытом состоянии. | 5 / 20 мин / 2 · Для эффекта нужны подходящие двери станционных подразделений. Сила ритуала волшебника 0–7. | [grey_tide](code/modules/events/grey_tide.dm#L1) |
| Grid Check | Временно выключает станционные АПЦ. Их можно включить вручную. | 0 / 20 мин / 3 · Нужны станционные АПЦ. Для объявления действует отдельный кулдаун. Сила ритуала волшебника 0–4. | [grid_check](code/modules/events/grid_check.dm#L1) |
| Market Crash | Временно повышает инфляцию и цены автоматов. По окончании пересчитывает цены. | 0 / 20 мин / 20 · Действует через инфляцию SSeconomy. Для теста цен нужен автомат, учитывающий её. | [market_crash](code/modules/events/market_crash.dm#L6) |
| Night Shift | Включает ночной режим АПЦ приблизительно на 20 минут и временно снимает его при красной тревоге. | 0 / 30 с / 1 · ENABLE_NIGHT_SHIFTS должен быть включён. Иначе конструктор обнуляет лимит. В репозитории флаг выключен. | [nightshift](code/modules/events/nightshift.dm#L1) |
| Processor Overload | Повреждает процессоры телекоммуникаций ЭМИ, искажает речь и может уничтожить часть процессоров. | 20 / 20 мин / 20 · Для эффекта нужны процессоры телекоммуникаций. | [processor_overload](code/modules/events/processor_overload.dm#L1) |
| Radiation Leak | Превращает выбранную машину в источник локальной радиации. Источник можно найти и починить. | 0 / 20 мин / 3 · Нужна подходящая видимая и доступная машина с потреблением энергии. Сила ритуала волшебника 3–7. | [radiation_leak](code/modules/events/radiation_leak.dm#L1) |
| Shuttle Catastrophe | Заменяет эвакуационный шаттл случайным вариантом. | 0 / 20 мин / 1 · Шаттл не должен быть уже заменён принудительно, собран игроками или пристыкован. | [shuttle_catastrophe](code/modules/events/shuttle_catastrophe.dm#L1) |
| Shuttle Insurance | Предлагает карго страховку эвакуационного шаттла за деньги. | 0 / 20 мин / 1 · Нужен счёт карго. Шаттл не должен быть уже заменён принудительно, собран игроками или пристыкован. | [shuttle_insurance](code/modules/events/shuttle_insurance.dm#L3) |
| Shuttle Loan | Предлагает карго сдать грузовой шаттл. При согласии он возвращается с грузом и возможными врагами. | 0 / 7 мин / 3 · Одновременные предложения запрещены. Физический вылет и поставка требуют согласия карго и доступного грузового шаттла. | [shuttle_loan_event](code/modules/events/shuttle_loan/shuttle_loan_event.dm#L2) |
| Supermatter Surge | Повышает мощность и тепло кристаллов суперматерии и предупреждает об этом. | 0 / 20 мин / 1 · Нужна инженерная смена по проверке SSjob.has_minimum_jobs. Для эффекта нужен кристалл. Сила ритуала волшебника 4–7. | [supermatter_surge](code/modules/events/supermatter_surge.dm#L26) |
| Supermatter Surge: Poly's Revenge | Вызывает особый всплеск суперматерии, связанный с гибелью Поли в кристалле. | 0 / 20 мин / 0 · Автозапуск запрещён лимитом. Нужна инженерная смена по проверке SSjob.has_minimum_jobs. Сценарий рассчитан на гибель Поли в кристалле. | [supermatter_surge](code/modules/events/supermatter_surge.dm#L112) |
| Tram Malfunction | Аварийно останавливает трамвай. Инженер может сбросить сбой. | 0 / 15 мин / 3 · Автоматический допуск требует контроллер TRAMSTATION_LINE_1. Метро Cyberpunk — отдельная система. Сила ритуала волшебника 0–3. | [tram_malfunction](code/modules/events/tram_malfunction.dm#L4) |

### Аномалии

Для появления аномалии нужна разрешённая зона и свободная клетка. Типы станционных зон и опасные клетки исключает общий подбор места. [Размещение аномалий](code/modules/events/anomaly/anomaly_placer.dm).

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Anomaly: Bioscrambler | Меняет конечности гуманоидов вокруг аномалии. | 10 / 20 мин / 5 · Сила ритуала волшебника 0–2. | [anomaly_bioscrambler](code/modules/events/anomaly/anomaly_bioscrambler.dm#L1) |
| Anomaly: Bluespace | Телепортирует ближайших существ и предметы на другую площадку. | 1 / 20 мин / 1 · Сила ритуала волшебника 0–2. | [anomaly_bluespace](code/modules/events/anomaly/anomaly_bluespace.dm#L1) |
| Anomaly: Dimensional | Преобразует материалы окружения. | 10 / 20 мин / 5 · Сила ритуала волшебника 0–2. | [anomaly_dimensional](code/modules/events/anomaly/anomaly_dimensional.dm#L1) |
| Anomaly: Ectoplasmic Outburst | Создаёт эктоплазменный выброс. Его сила зависит от количества призраков рядом. | 30 / 20 мин / 2 · Сила ритуала волшебника 0–3. | [anomaly_ectoplasm](code/modules/events/anomaly/anomaly_ectoplasm.dm#L5) |
| Anomaly: Energetic Flux | Порождает базовую аномалию потока, которая бьёт током и взрывается. | 1 / 20 мин / 0 · Автозапуск запрещён лимитом. | [_anomaly](code/modules/events/anomaly/_anomaly.dm#L1) |
| Anomaly: Gravitational (High Intensity) | Создаёт сильное локальное гравитационное поле и отбрасывает объекты. | 1 / 20 мин / 1 · Сила ритуала волшебника 1–3. | [anomaly_grav](code/modules/events/anomaly/anomaly_grav.dm#L16) |
| Anomaly: Gravitational | Притягивает и разбрасывает находящиеся рядом подвижные объекты. | 1 / 20 мин / 5 · Сила ритуала волшебника 1–3. | [anomaly_grav](code/modules/events/anomaly/anomaly_grav.dm#L1) |
| Anomaly: Hallucination | Вызывает галлюцинации у существ рядом. | 10 / 20 мин / 5 · Сила ритуала волшебника 0–2. | [anomaly_hallucination](code/modules/events/anomaly/anomaly_hallucination.dm#L1) |
| Anomaly: Hyper-Energetic Flux | Бьёт током и заканчивается взрывом. | 10 / 20 мин / 5 · Сила ритуала волшебника 1–4. | [anomaly_flux](code/modules/events/anomaly/anomaly_flux.dm#L1) |
| Anomaly: Pyroclastic | Поджигает окружение и может выпустить пирокластического слайма. | 1 / 20 мин / 5 · Сила ритуала волшебника 1–4. | [anomaly_pyro](code/modules/events/anomaly/anomaly_pyro.dm#L1) |
| Anomaly: Thundering Weather | Запускает опасные погодные эффекты внутри здания, включая грозу и удары молнии. | 1 / 20 мин / 1 · Одновременно не должна обрабатываться другая погода. Сила ритуала волшебника 2–7. | [anomaly_weather](code/modules/events/anomaly/anomaly_weather.dm#L38) |
| Anomaly: Vortex | Втягивает окружающие предметы и наносит взрывной урон. | 20 / 20 мин / 2 · Сила ритуала волшебника 3–7. | [anomaly_vortex](code/modules/events/anomaly/anomaly_vortex.dm#L1) |
| Anomaly: Weather | Вызывает локальную погоду внутри здания. | 1 / 20 мин / 2 · Одновременно не должна обрабатываться другая погода. Сила ритуала волшебника 0–5. | [anomaly_weather](code/modules/events/anomaly/anomaly_weather.dm#L1) |

### Налёты и грузовые капсулы

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Portal Storm: Constructs | Открывает порталы, выпускающие конструктов Нар’Си. | 0 / 20 мин / 0 · Автозапуск запрещён лимитом. Сила ритуала волшебника 5–7. | [portal_storm](code/modules/events/portal_storm.dm#L17) |
| Portal Storm: Syndicate Shocktroops | Открывает порталы, из которых выходят ударные отряды Синдиката. | 15 / 30 мин / 20 | [portal_storm](code/modules/events/portal_storm.dm#L1) |
| Stray Cargo Pod | Сбрасывает капсулу со случайным грузом. В BandaStation посадка капсулы сопровождается взрывом. | 0 / 10 мин / 4 · Нужна подходящая область и свободный пол для посадки. | [stray_cargo](code/modules/events/stray_cargo.dm#L2), [BandaStation](modular_bandastation/balance/code/events.dm) |
| Stray Syndicate Cargo Pod | Сбрасывает капсулу со снаряжением Синдиката. В BandaStation посадка капсулы сопровождается взрывом. | 0 / 30 мин / 1 · Нужна подходящая область и свободный пол для посадки. Сила ритуала волшебника 3–6. | [stray_cargo](code/modules/events/stray_cargo.dm#L139), [BandaStation](modular_bandastation/balance/code/events.dm) |

### Вентиляция

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Scrubber Overflow: Catastrophic | Заливает окрестности скрубберов большим количеством пены и выбранных реагентов. | 35 / 45 мин / 1 · Нужен незаваренный скруббер на станционном Z. Сила ритуала волшебника 3–6. | [scrubber_overflow](code/modules/events/scrubber_overflow.dm#L140) |
| Scrubber Overflow: Every Vent | Выбрасывает пену и реагенты из каждого подходящего скруббера. | 10 / 20 мин / 0 · Автозапуск запрещён лимитом. Нужен незаваренный скруббер на станционном Z. | [scrubber_overflow](code/modules/events/scrubber_overflow.dm#L155) |
| Scrubber Overflow: Normal | Выбрасывает пену и случайные реагенты из части скрубберов. | 10 / 20 мин / 3 · Нужен незаваренный скруббер на станционном Z. | [scrubber_overflow](code/modules/events/scrubber_overflow.dm#L1) |
| Scrubber Overflow: Threatening | Создаёт более опасный выброс пены из скрубберов. | 25 / 35 мин / 1 · Нужен незаваренный скруббер на станционном Z. Сила ритуала волшебника 0–4. | [scrubber_overflow](code/modules/events/scrubber_overflow.dm#L125) |
| Ventilation Clog: Critical | Выпускает через вентиляцию особо опасную фауну. | 15 / 25 мин / 3 · Нужен незаваренный вентвыход на станционном Z в /area/station. Сила ритуала волшебника 3–6. | [vent_clog](code/modules/events/vent_clog.dm#L239) |
| Ventilation Clog: Major | Выпускает через вентиляцию опасных животных и насекомых. | 0 / 10 мин / 5 · Нужен незаваренный вентвыход на станционном Z в /area/station. Сила ритуала волшебника 0–4. | [vent_clog](code/modules/events/vent_clog.dm#L205) |
| Ventilation Clog: Minor | Выпускает через вентиляцию мелких вредителей и оставляет грязь. | 0 / 5 мин / 20 · Нужен незаваренный вентвыход на станционном Z в /area/station. | [vent_clog](code/modules/events/vent_clog.dm#L3) |
| Ventilation Clog: Strange | Выпускает необычных существ разной степени опасности. | 0 / 5 мин / 2 · Нужен незаваренный вентвыход на станционном Z в /area/station. Сила ритуала волшебника 0–7. | [vent_clog](code/modules/events/vent_clog.dm#L271) |

### Космос и погода

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Aurora Caelus | Показывает цветное сияние на космическом фоне. Кухонный эпизод имеет отдельный редкий триггер. | 0 / 5 мин / 1 · Нужен SSmapping.empty_space. LOWMEMORYMODE его не создаёт. | [aurora_caelus](code/modules/events/aurora_caelus.dm#L1) |
| Carp Migration | Спавнит стаи космических карпов на внешних точках миграции. Возможен крупный карп. | 12 / 10 мин / 6 · Нужны точки carpspawn. При Carp Infestation начальное время вдвое меньше, вес втрое больше, лимит вдвое выше. Сила ритуала волшебника 0–3. | [carp_migration](code/modules/events/carp_migration.dm#L1) |
| Chasmic Earthquake | Проводит разлом по карте и разрушает объекты на его пути. | 20 / 35 мин / 3 · Планетарная карта. Нужны generic_event_spawns. Сила ритуала волшебника 3–7. | [earthquake](code/modules/events/earthquake.dm#L5) |
| Dark Matt-eor | Запускает особый тёмный метеор по направлению к станции. | 0 / 20 мин / 0 · Автозапуск запрещён лимитом. Космическая карта. | [dark_matteor_event](code/modules/events/meteors/dark_matteor_event.dm#L1) |
| Immovable Rod | Запускает через станцию неостанавливаемый стержень, который повреждает объекты на пути. | 15 / 20 мин / 5 · Сила ритуала волшебника 6–7. | [immovable_rod_event](code/modules/events/immovable_rod/immovable_rod_event.dm#L3) |
| Major Space Dust | Запускает волну космической пыли. | 15 / 15 мин / 3 · Космическая карта. Сила ритуала волшебника 4–7. | [meteor_wave_events](code/modules/events/meteors/meteor_wave_events.dm#L96) |
| Meteor Wave: Catastrophic | Запускает тяжёлую волну метеоров с шансом метеора класса Tunguska. | 25 / 45 мин / 3 · Космическая карта. | [meteor_wave_events](code/modules/events/meteors/meteor_wave_events.dm#L71) |
| Meteor Wave: Meaty | Запускает волну мясных метеоров. | 15 / 25 мин / 1 · Космическая карта. | [meteor_wave_events](code/modules/events/meteors/meteor_wave_events.dm#L83) |
| Meteor Wave: Normal | Запускает обычную волну метеоров. | 15 / 25 мин / 3 · Космическая карта. | [meteor_wave_events](code/modules/events/meteors/meteor_wave_events.dm#L3) |
| Meteor Wave: Threatening | Запускает волну с повышенной долей крупных метеоров. | 20 / 35 мин / 3 · Космическая карта. | [meteor_wave_events](code/modules/events/meteors/meteor_wave_events.dm#L59) |
| Radiation Storm | Запускает радиационную погоду, которая может изменять внешность и гены незащищённых гуманоидов. | 0 / 20 мин / 1 · Погода работает на станционных Z, в помещениях вне списка укрытий. Подходящие незащищённые гуманоиды могут мутировать. В годовщину Чернобыля конструктор удваивает вес и добавляет два запуска. Сила ритуала волшебника 3–7. | [radiation_storm](code/modules/events/radiation_storm.dm#L1) |
| Sandstorm: Classic | Запускает длительную волну сильной пыли со всех сторон станции. | 0 / 0 / 0 · Автозапуск запрещён лимитом. Космическая карта. | [sandstorm](code/modules/events/sandstorm.dm#L67) |
| Sandstorm: Directional | Запускает непрерывную волну пыли с одного направления. | 35 / 35 мин / 3 · Космическая карта. Сила ритуала волшебника 6–7. | [sandstorm](code/modules/events/sandstorm.dm#L10) |
| Space Dust: Minor | Запускает один небольшой снаряд космической пыли. | 0 / 0 / 1000 · Космическая карта. | [dust](code/modules/events/dust.dm#L1) |
| Stray Meteor | Запускает один случайный метеор. | 15 / 20 мин / 3 · Космическая карта. Сила ритуала волшебника 3–7. | [stray_meteor_event](code/modules/events/meteors/stray_meteor_event.dm#L1) |

### Гостевые события и Dynamic

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Dynamic Tweak | Добавляет попытки подбора поздних антагонистов и событий середины раунда в Dynamic. | 0 / 20 мин / 1 · Нужен включённый Dynamic, эвакуация до точки невозврата. New меняет лимит на 0–2. | [dynamic_tweak](code/modules/events/dynamic_tweak.dm#L3) |
| Lone Operative | Даёт подходящему призраку роль одиночного ядерного оперативника. | 30 / 20 мин / 1 · Вес обычной случайной выборки 0. Разрешены гостевые события середины раунда. Нужны включённые antag events в Dynamic, желающий призрак и точка появления в космосе. Ядерный диск имеет отдельный сценарий вызова. При `events.json` игроки 0. | [events](modular_bandastation/balance/code/events.dm#L1), [operative](code/modules/events/ghost_role/operative.dm#L1) |
| Random Human-level Intelligence | Даёт призраку управление существующим животным или роботом. | 0 / 20 мин / 20 · Разрешены гостевые события середины раунда. Нужны желающий призрак и существующее животное или робот без игрока и разума на станционном Z. Сила ритуала волшебника 0–7. | [sentience](code/modules/events/ghost_role/sentience.dm#L25) |
| Spawn Bitrunning Glitch | Предлагает призраку временную роль сбоя в активном виртуальном домене. | 1 / 20 мин / 0 · Автозапуск запрещён лимитом. Разрешены гостевые события середины раунда. Нужны активный квантовый сервер с доменом ненулевой сложности, игроками и целью для мутации. | [event](code/modules/bitrunning/event.dm#L1) |
| Station-wide Human-level Intelligence | Раздаёт призракам управление несколькими подходящими животными и роботами, пока хватает кандидатов. | 0 / 20 мин / 20 · Вес обычной случайной выборки 0. Разрешены гостевые события середины раунда. Нужны подходящие животные или роботы и призраки. Число ролей ограничено числом кандидатов. Сила ритуала волшебника 0–7. | [sentience](code/modules/events/ghost_role/sentience.dm#L125) |

### Праздничные

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| 2 SPOOKY! (Halloween) | Раздаёт угощения и заменяет Иана и Поли праздничными версиями. | 0 / 0 / 1 · Хэллоуин. | [halloween](code/modules/events/holiday/halloween.dm#L1) |
| Easter Eggselence | Прячет яйца с сюрпризами в техтоннелях. | 0 / 0 / 1 · Пасха. Для закладки яиц нужны подходящие места в техтоннелях. | [easter](code/modules/events/holiday/easter.dm#L1) |
| Release the Rabbits! | Спавнит группу кроликов. | 0 / 20 мин / 10 · Пасха. | [easter](code/modules/events/holiday/easter.dm#L15) |
| Valentines! | Назначает случайные пары и даёт им цели защищать друг друга. | 0 / 0 / 1 · День святого Валентина. | [vday](code/modules/events/holiday/vday.dm#L8) |
| Visit by Santa | Создаёт Санту, который ходит по станции и раздаёт подарки. | 0 / 30 мин / 1 · Разрешены гостевые события середины раунда. Рождество. | [xmas](code/modules/events/holiday/xmas.dm#L70) |

### Магические

| Название в коде | Что делает | Условия | Источник |
| --- | --- | --- | --- |
| Change Faces! | Перемешивает имена людей на станции. | 0 / 0 / 5 · Пул событий волшебника. | [shuffle](code/modules/events/wizard/shuffle.dm#L41) |
| Change Minds! | Меняет персонажей телами, исключая волшебника. | 0 / 0 / 3 · Пул событий волшебника. | [shuffle](code/modules/events/wizard/shuffle.dm#L74) |
| Change Places! | Перемешивает местоположение людей на станции. | 0 / 0 / 5 · Пул событий волшебника. Сила ритуала волшебника 0–7. | [shuffle](code/modules/events/wizard/shuffle.dm#L4) |
| Curse of Madness | Назначает травму мозга участникам массового эффекта. | 0 / 0 / 20 · Пул событий волшебника. | [madness](code/modules/events/wizard/madness.dm#L1) |
| Cursed Items | Раздаёт проклятые предметы. | 0 / 0 / 3 · Пул событий волшебника. | [curseditems](code/modules/events/wizard/curseditems.dm#L14) |
| Departmental Uprising | Делает одно подразделение независимым и назначает ему сторону конфликта. | 0 / 0 / 1 · Вес обычной случайной выборки 0. Пул событий волшебника. | [departmentrevolt](code/modules/events/wizard/departmentrevolt.dm#L4) |
| Fake Nuclear Explosion | Показывает видеосцену ядерного взрыва для ложной тревоги. | 0 / 0 / 1 · Вес обычной случайной выборки 0. Пул событий волшебника. | [fakeexplosion](code/modules/events/wizard/fakeexplosion.dm#L1) |
| G-G-G-Ghosts! | Делает призраков видимыми. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 0–7. | [ghost](code/modules/events/wizard/ghost.dm#L1) |
| Greentext | Создаёт объект Green Text, который могут попытаться подобрать. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 5–7. | [greentext](code/modules/events/wizard/greentext.dm#L1) |
| Imposter Wizard | Создаёт двойника волшебника. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 2–7. | [imposter](code/modules/events/wizard/imposter.dm#L1) |
| Improved Casting | Улучшает заклинания волшебника. | 0 / 0 / 4 · Пул событий волшебника. Сила ритуала волшебника 0–7. | [aid](code/modules/events/wizard/aid.dm#L32) |
| Indoor Weather: Cats and Dogs (and Frogs) | Запускает дождь из небольших животных. | 0 / 0 / 2 · Пул событий волшебника. Сила ритуала волшебника 0–2. | [object_rain](code/modules/events/wizard/object_rain.dm#L11) |
| Indoor Weather: Chance of Meatballs | Запускает дождь из еды. | 0 / 0 / 2 · Пул событий волшебника. Сила ритуала волшебника 0–2. | [object_rain](code/modules/events/wizard/object_rain.dm#L22) |
| Indoor Weather: Fish | Запускает дождь из рыбы. | 0 / 0 / 2 · Пул событий волшебника. Сила ритуала волшебника 0–2. | [object_rain](code/modules/events/wizard/object_rain.dm#L32) |
| Indoor Weather: Loose Change | Запускает дождь из денег. | 0 / 0 / 2 · Пул событий волшебника. Сила ритуала волшебника 0–2. | [object_rain](code/modules/events/wizard/object_rain.dm#L27) |
| Invincibility | На короткое время раздаёт неуязвимость. | 0 / 0 / 5 · Пул событий волшебника. Сила ритуала волшебника 0–7. | [invincible](code/modules/events/wizard/invincible.dm#L1) |
| Magical Rain | Запускает волшебную грозу с необычными осадками. | 0 / 0 / 5 · Пул событий волшебника. Сила ритуала волшебника 2–7. | [magical_rain](code/modules/events/wizard/magical_rain.dm#L1) |
| Magicarp | Спавнит космических карпов, которые стреляют магическими снарядами. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 4–6. | [magicarp](code/modules/events/wizard/magicarp.dm#L1) |
| Make Everything Embeddable | Делает бросаемые предметы способными застревать в теле. | 0 / 0 / 1 · Пул событий волшебника. Исключается при уже активном глобальном встраивании предметов. Сила ритуала волшебника 3–7. | [embeddies](code/modules/events/wizard/embeddies.dm#L1) |
| Make Everything Sticky | Делает бросаемые предметы липкими. | 0 / 0 / 1 · Пул событий волшебника. Исключается при уже активном глобальном встраивании предметов. Сила ритуала волшебника 3–7. | [embeddies](code/modules/events/wizard/embeddies.dm#L24) |
| Mass Identity Spoof | Маскирует людей под волшебника и скрывает различия их внешности. | 0 / 20 мин / 1 · Пул событий волшебника. Исключается при уже активной глобальной анонимности. | [identity_spoof](code/modules/events/wizard/identity_spoof.dm#L1) |
| Petsplosion | Массово размножает подходящих живых животных. | 0 / 0 / 1 · Пул событий волшебника. На предварительной проверке требуется от 1 до 100 подходящих животных. Сила ритуала волшебника 0–4. | [petsplosion](code/modules/events/wizard/petsplosion.dm#L23) |
| Possessing G-G-G-Ghosts! | Делает призраков видимыми и даёт им возможность вселяться. | 0 / 0 / 5 · Пул событий волшебника. | [ghost](code/modules/events/wizard/ghost.dm#L18) |
| Race Swap | Назначает людям случайные виды. | 0 / 0 / 5 · Пул событий волшебника. | [race](code/modules/events/wizard/race.dm#L1) |
| Robeless Casting | Снимает с заклинаний волшебника требование носить мантию. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 4–7. | [aid](code/modules/events/wizard/aid.dm#L4) |
| RPG Loot | Заменяет названия предметов случайными фэнтезийными названиями. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 4–7. | [rpgloot](code/modules/events/wizard/rpgloot.dm#L1) |
| RPG Titles | Даёт персонажам видимые ролевые титулы. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 4–7. | [rpgtitles](code/modules/events/wizard/rpgtitles.dm#L1) |
| Summon Guns | Раздаёт оружие и может назначить участникам цель выживания. | 0 / 0 / 1 · Пул событий волшебника. При NO_SUMMON_GUNS конструктор устанавливает вес 0. | [summons](code/modules/events/wizard/summons.dm#L1) |
| Summon Magic | Раздаёт магические предметы и может назначить участникам цель выживания. | 0 / 0 / 1 · Пул событий волшебника. При NO_SUMMON_MAGIC конструктор устанавливает вес 0. | [summons](code/modules/events/wizard/summons.dm#L17) |
| The Floor Is LAVA! | На время делает пол опасной лавой. | 0 / 0 / 3 · Пул событий волшебника. Сила ритуала волшебника 5–7. | [lava](code/modules/events/wizard/lava.dm#L1) |
| Tower of Babel | Заменяет известные персонажам языки случайно выбранными. | 0 / 0 / 1 · Пул событий волшебника. Сила ритуала волшебника 5–7. | [tower_of_babel](code/modules/events/wizard/tower_of_babel.dm#L1) |
| Zombie Outbreak | Размещает споры блоба на трупах. | 0 / 20 мин / 3 · Пул событий волшебника. Сила ритуала волшебника 3–7. | [blobies](code/modules/events/wizard/blobies.dm#L1) |

## Связи со Сторипланнером

Источник автоматического подбора в CyberPunk13 — `SScyberpunk_round`. Самостоятельная случайная выборка в `SSevents.checkEvent()` отключена. Сторипланнер учитывает время, паузу после предыдущего запуска, профиль и запас хаоса. Для базовых событий он также спрашивает `can_spawn_event()` и запускает штатный `TriggerEvent()` с возможностью отмены администратором. Таблицы ниже показывают пакеты по умолчанию. [Подбор и исполнение](modular_bandastation/cyberpunk_modular/cyberpunk/code/controllers/subsystem/cyberpunk_round.dm#L2047), [Базовый пул](code/controllers/subsystem/events.dm#L81).

### 11 пакетов базовых событий

Начало окна у пакета и у самого события проверяется отдельно. Пауза действует между запусками одного пакета. Остальные условия берутся из строк с теми же названиями выше.

| Пакет | Идентификатор | Начало окна пакета | Пауза | Ограничение для Cyberpunk Test |
| --- | --- | --- | --- | --- |
| Aurora Caelus | `aurora` | 0 | 12 мин | В лёгкой сборке блокируется из-за отсутствия пустого космического Z. |
| Major Space Dust | `major_space_dust` | 15 мин | 14 мин | Космический контроллер отсутствует на планетарной карте. |
| Meteor Wave: Normal | `meteor_normal` | 25 мин | 18 мин | Космический контроллер отсутствует на планетарной карте. |
| Meteor Wave: Threatening | `meteor_threatening` | 35 мин | 22 мин | Космический контроллер отсутствует на планетарной карте. |
| Meteor Wave: Catastrophic | `meteor_catastrophic` | 45 мин | 35 мин | Космический контроллер отсутствует на планетарной карте. |
| Ion Storm | `ion_storm` | 10 мин | 12 мин | Нужен активный станционный ИИ для проверки эффекта на законы. |
| Communications Blackout | `communications_blackout` | 10 мин | 14 мин | Нужен работающий телеком или контроллер трамвая для наблюдаемого эффекта. |
| Market Crash | `market_crash` | 0 | 18 мин | Нужно проверить цены именно корпоративных автоматов. |
| Grid Check | `grid_check` | 0 | 12 мин | Нужны запитанные станционные АПЦ. |
| Radiation Storm | `radiation_storm` | 20 мин | 24 мин | Нужно проверить убежища. Список защиты использует станционные типы зон. |
| Mass Hallucination | `mass_hallucination` | 10 мин | 16 мин | Один подходящий игрок после базового времени запуска. |

### 7 городских пакетов

Пакеты вызывают собственные процедуры CyberPunk13. Их отслеживание и фактические последствия перечислены отдельно. [Городские обработчики](modular_bandastation/cyberpunk_modular/cyberpunk/code/controllers/subsystem/cyberpunk_round.dm#L2473), [Завершение](modular_bandastation/cyberpunk_modular/cyberpunk/code/controllers/subsystem/cyberpunk_round.dm#L313).

| Название | Что делает | Условия | Начало окна / пауза |
| --- | --- | --- | --- |
| District NPC Patrol Order (`npc_patrol`) | Ставит свободному городскому НПЦ задачу патруля на 90 секунд. | Нужны клетка района или резервная клетка городского района и свободный подходящий НПЦ. | 15 мин / 12 мин |
| District Emergency Response (`npc_emergency_response`) | Отправляет боеспособного городского НПЦ к точке реагирования на 90 секунд. | Нужны клетка назначения и свободный НПЦ с CP_AI_CAP_COMBAT. | 20 мин / 12 мин |
| District Repair Crew (`npc_repair_crew`) | Назначает НПЦ ремонт повреждённого объекта на срок до двух минут. | Нужны повреждённый, сломанный или обесточенный объект и свободный НПЦ с CP_AI_CAP_REPAIR. | 0 / 15 мин |
| Street Vendor Shift (`npc_vendor_shift`) | Включает существующую систему уличных продавцов. | Нужна SScyberpunk_city_ai. Пакет ставит флаг TRUE. Истечение записи его обратно не переключает. | 0 / 20 мин |
| Corporate Point of Interest (`poi_scan`) | Создаёт временную метку района и пытается назначить НПЦ разведку. | Для метки нужна клетка района, для разведки — свободный НПЦ с CP_AI_CAP_USE_TERMINAL. Запись события допускается даже без метки. | 10 мин / 10 мин |
| World Supply Shift (`market_supply_shift`) | Поднимает модификаторы цены грузов и наград на 0,05 за запуск, с ограничением от 0,5 до 2. | Для эффекта нужна SSeconomy. Истечение записи модификаторы не откатывает. | 0 / 18 мин |
| Guest Role Hook (`guest_hook`) | Оповещает призраков о подготовке гостевой роли. | Требуется дальнейшее решение администратора или сюжета. Само уведомление роль и тело не создаёт. | 20 мин / 20 мин |

### 12 подключённых пакетов Dynamic

Пакеты остаются правилами середины раунда. Общий допуск проверяет `SSdynamic` и `ruleset.can_be_selected()`. При запуске правила с гостевыми ролями также нужны кандидаты и подходящая точка или шаблон спавна. [Конфигурация пакетов](modular_bandastation/cyberpunk_modular/cyberpunk/code/controllers/subsystem/cyberpunk_round.dm#L369), [Проверка и запуск](modular_bandastation/cyberpunk_modular/cyberpunk/code/controllers/subsystem/cyberpunk_round.dm#L2071).

| Название | Что делает | Окно / пауза | Тип |
| --- | --- | --- | --- |
| Light Pirates (`pirates_light`) | Запускает лёгкий сценарий прибытия пиратов. | 15 мин / 24 мин | Лёгкий |
| Abductors (`abductors`) | Предлагает призракам роли похитителей. | 20 мин / 24 мин | Лёгкий |
| Revenant (`revenant`) | Предлагает призраку роль ревенанта. | 15 мин / 20 мин | Лёгкий |
| Nightmare (`nightmare`) | Предлагает призраку роль Кошмара. | 25 мин / 24 мин | Лёгкий |
| Blood Worm Infestation (`blood_worms`) | Запускает заражение кровавыми червями через роли призраков. | 25 мин / 26 мин | Лёгкий |
| Heavy Pirates (`pirates_heavy`) | Запускает тяжёлый сценарий прибытия пиратов. | 35 мин / 35 мин | Тяжёлый |
| Spiders (`spiders`) | Запускает нашествие пауков. | 35 мин / 35 мин | Тяжёлый |
| Blob (`blob`) | Предлагает призраку роль блоба. | 45 мин / 40 мин | Тяжёлый |
| Alien Infestation (`xenomorph`) | Запускает сценарий заражения ксеноморфами. | 45 мин / 40 мин | Тяжёлый |
| Midround Nukeops (`nukies`) | Предлагает роли ядерных оперативников середины раунда. | 60 мин / 50 мин | Тяжёлый |
| Midround Wizard (`wizard`) | Предлагает роль волшебника середины раунда. | 60 мин / 45 мин | Тяжёлый |
| Space Dragon (`space_dragon`) | Предлагает роль космического дракона. | 60 мин / 50 мин | Тяжёлый |

## Первый проход для Cyberpunk Test

- Проверить **Grid Check**, **Camera Failure**, **Brand Intelligence** и **Market Crash** на знакомых АПЦ, камерах и корп-автоматах. Для Camera Failure и Brand Intelligence сначала использовать админский вызов. Для каждого запуска записать цель, видимый результат, длительность и способ восстановления.
- Сопоставить **District Repair Crew** с испытательным техдроном и задачами у автоматов. Для подрядов мула и АВИ нужна городская точка погрузки, точка приёмки и подтверждение выгрузки.
- Проверить места укрытий для **Radiation Storm** и реальные цели телекомов для **Communications Blackout** до включения этих пакетов в испытательный цикл.
- Для космических метеоров и пыли задать самостоятельные городские сценарии, если нужна похожая ступень эскалации. Пакетам должна соответствовать карта и понятная точка воздействия.
