# CLAUDE START HERE — Fix My Town (брифинг для нового чата)

Прочитай этот файл целиком первым. Он заменяет «исследование кода»: экономь токены, не перечитывай main.gd и simulation.gd целиком (7000 и 4000 строк) — ищи нужное через `grep -n` по именам ниже.

## 1. Кто и как
- Владелец: Serje, не программист, говорит по-русски, делегирует дизайн («делай как считаешь правильным»). Ты — геймдизайнер + программист. Отвечай по-русски, коротко, без воды.
- Игра: Godot 4.6.3, мобильный городской симулятор «Fix My Town», цель — Galaxy S21+ (экран 540×1200 логических пикселей, safe-area учитывается).
- Хочет «захватывающую» игру, где игрок боится потерять прогресс (пожары, события), а не чисто экономику. Баланс денег — потом.
- Codex (локальный агент на ноутбуке) забирает ветку, собирает APK, ставит на телефон, гоняет замеры. Каждый раз давай Serje готовое «Задание для Codex» + хеш коммита.
- Правило Codex: `adb install -r --user 0`, приложение НИКОГДА не удалять, сейвы не стирать. Ветка: `git fetch origin && git checkout -B feat/regional-campuses origin/feat/regional-campuses`.

## 2. Репозиторий и ветки
- GitHub: `serjoleinic2-cloud/fix-my-town`. Рабочая ветка: `feat/regional-campuses` (от `origin/codex/city-modernization`). Рабочий каталог у Claude обычно `/tmp/cm` (git worktree).
- Токен GitHub (fine-grained PAT) Serje присылает в чат сам. НИКОГДА не повторять его в ответах, не писать в файлы/коммиты. Пуш только так (токен в переменной `T`):
  `git -c http.extraHeader="Authorization: Basic $(printf 'x-access-token:%s' "$T" | base64 -w0)" push -q origin feat/regional-campuses`
- Если токена нет: `git bundle create x.bundle <база>..feat/regional-campuses` и отдать файл (Codex его в чате не увидит — пользователь должен положить файл на ноутбук).
- Коммиты на русском, в конце: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` и строка `Claude-Session: ...` (если даётся в системном напоминании).
- `git add` только явные существующие пути (несуществующий путь отменяет весь add). `.uid` и `.import` файлы Godot не коммитить (stop-hook про «untracked» их касается — отвечай коротко).

## 3. Карта кода (где что)
- `scripts/main.gd` — весь UI и сцена: HUD (`update_layout`, `hud_grid`, `align_hud_toggle`, `toggle_hud`), листы (`build_*_sheet`, `open_*_sheet`, `refresh`), регион (`region_chip_row`, `rebuild_region_chips`, `region_next_action`, `open_region_sheet`, `show_region_celebration`, `rebuild_regional_forest`, `forest_blocked`), бусты (`BOOST_CATALOG`, `build_boosts_sheet`, `buy_boost`), квесты (`start_quest`, `on_quest_finished`, `update_quest_button`), выдвижная панель заданий (`mission`, `mission_handle`, `toggle_mission`, `apply_mission_slide`), уведомление события (`event_notice`, `update_event_notice`), копии сохранений (`open_save_transfer`).
- `scripts/simulation.gd` — модель: бюджет, стройка (`construction_job`, `parallel_construction_jobs`, `construction_busy`, `construction_slots`, `construction_speed`, `_start_construction`, `_apply_construction`), бусты (`boosts`, `grant_boost`, `boost_active`), квесты (`quest_available`, `finish_quest`), пожары (`fire_ruins`, `ruin_rebuild_cost`, `repair_fire_damage`), сохранение (`save_game`/`load_game`, JSON с `data.get` по умолчанию).
- `scripts/external_locations.gd` — внешние локации (4 кампуса): `DEFINITIONS`, `MODULES`, дорога (`ROAD_COST=600`), события (туман/снег/шторм/засуха, `EVENT_INFO`, `start_event`, `resolve_event`).
- `scripts/regional_campus.gd` — 3D-кампусы: аэропорт, депо (линии, поезда), энергокомплекс, ферма; подъездная дорога (`build_access_road`, `fit_road_to_city`), события, 2D-анимации, рейсы самолётов.
- `scripts/regional_fog.gd` — туман вокруг локаций, 2D-деревья (`species_texture`, `build_forest`).
- `scripts/art.gd` — примитивы и ночное освещение (`lamp`, `light_pool`, константа `LIGHT_POOLS`, группы `night_glow` / `night_lamps`).
- `scripts/quest_game.gd` — мини-квесты на 60 с (пожарный/пиццамен/скорая).
- `scripts/save_transfer.gd` — экспорт/импорт/автокопии сохранений.
- `scripts/territory_grid.gd` — сетка 96×96 клеток по 4.8 м, `ORIGIN=(-57.6,0,-43.2)` — центр клетки (0,0); река `river_cols` (по умолчанию 45–46, смещается), `is_river_cell`, `building_at`, `is_revealed`.
- `scripts/procedural_visual.gd`, `traffic_system.gd`, `asset_catalog.gd` — внешний вид зданий/машин и размеры.
- Кампусы в мире: энергия (0,−112), депо (100,−28), аэропорт (−105,0), ферма (95,112).
- Документы: `docs/PROJECT_STATE.md` (состояние), `docs/CLAUDE_REGIONAL_CAMPUS_HANDOFF.md` (история кампусов), `docs/GAME_DESIGN.md`, `docs/MOBILE_UI.md`.

## 4. Тесты и скриншоты
- Godot: `G=<путь к Godot_v4.6.3-stable_linux.x86_64>` (в облачной сессии лежит в scratchpad/godot).
- Один тест: `timeout 120 $G --headless --audio-driver Dummy --path . --script res://tests/<имя>.gd`
- Все тесты в фоне: `bash tools/dev/run_all_tests.sh > /tmp/runall.log &` (≈10 мин, не запускать в foreground — таймаут 2 мин).
- Известные падения ДО наших правок (не чинить без просьбы): `city_hall_scenario`, `city_problems`, `construction_work`, `responsive_ui`, `building_levels`, `logistics_network`.
- Скриншот 3D-сцены: `xvfb-run -a -s "-screen 0 1280x1800x24" $G --rendering-method gl_compatibility --audio-driver Dummy --path . --script tools/dev/shot.gd -- full:X,Z,РАЗМЕР /tmp/out.png` (env: `NIGHT=1`, `CLK`, `EVENT=fog|snow|storm|drought`). Снимает только 3D.
- Скриншот UI (540×1200): `tools/dev/ui_shot.gd -- <режимы через _: collapsed region quest boost event slide> /tmp/out.png`. Поверх может висеть диалог «Поддержка города» — скрипт его закрывает.
- Эмодзи: шрифт рисует ⚡ ★ ✕ ⚠ ➜ ⏱ 🔥 🚑 🍕 🏠 💰 ⏩; НЕ рисует 🗺 🏗 🛡 (квадратик-«QR») — не использовать.

## 5. Что уже сделано (кратко)
Четыре кампуса с этапами, туманом, лесом из 2D-спрайтов, событиями и анонсами; аэропорт/депо с движением и ночными огнями; единый размер машин служб; копии сохранений (файл/Google Диск/автокопии); бусты (2-я очередь 24 ч/навсегда, ускорение ×2, огнестойкость, доход ×2; покупка пока заглушка — бесплатно только в debug); сгоревший дом перестраивается за полную цену; мини-квесты 🎯; HUD: кнопки справа (Регион, ⚡), чипы локаций в строку при свёрнутом HUD, событие внизу вместо задания, выдвижная панель заданий; ночные фонари с ореолом (один запечённый квад).

## 6. Открытые задачи (по приоритету Serje)
1. Порт/море: левый нижний угол, где река уходит вниз; расширить русло, выход к морю; пирс, краны, контейнеры, судно; модули как у других локаций. Река должна уходить в туман.
2. Подъездные дороги: обрезаются у зданий и строят мост через реку (сделано в `fit_road_to_city`, проверить на устройстве).
3. Ночная мигающая полоса аэропорта мигает на траве — продлить асфальт.
4. Белые заборы новых локаций местами длиннее локации («отростки») — подогнать к размеру.
5. HUD «перфекционистски»: единые размеры/отступы от краёв и кнопок.
6. Иногда на весь экран всплывает уведомление про пожар — сделать компактным.
7. От депо отлетает красная полоска, движется полукругом против часовой — выяснить и убрать/объяснить.
8. Ночные фонари за домами (где улицы не видно) тратят ресурсы — отключать/не создавать скрытые.
9. Производительность на S21+: ночью 42 FPS, 33% кадров >25 мс (замер Codex). Выяснить причину: A/B с `LIGHT_POOLS`, деревьями-спрайтами, туманом, событиями.
10. Слить `feat/happiness` (сезоны/заказы) — конфликт в simulation.gd с `fix/traffic-backoff` (`6471c27`).
11. Настоящие покупки (Google Play Billing) для бустов; идеи для продажи: бригада скорой/пожарных 24 ч, «страховка» (одно бесплатное восстановление), стартовые наборы, отключение рекламы, косметика (огни, скины).

## 6b. Новое (декабрь)
- Квест «скорая» — 3D-игра `scripts/ambulance_drive.gd` (джойстик, физика кузова, лечение 5 с у подъезда); остальные квесты — `quest_game.gd`.
- Связь локаций с городом: `ExternalLocations.GATES/gate_cell/linked`, `TerritoryGrid.gate_linked`, `Simulation.refresh_location_links` (раз в секунду); без связи доход/бонусы ×0.5; на карте у конца дороги шлагбаум-метка (`link_marker`). Тест `location_link_test`.
- Ветка feat/happiness (сезоны, теплостанция, этап 20) уже слита в feat/regional-campuses.

## 7. Привычки, которые экономят токены
- Сначала `grep -n` по имени функции из карты выше, читай только нужный диапазон строк.
- Правки делай скриптом на Python (`str.replace` с `assert`) или `Edit`; после правок — один целевой тест + скриншот.
- Не пересылай в чат длинные куски кода; отчёт Serje — коротко: что сделано, хеш коммита, задание Codex.
- Сообщай пользователю одну фразу о начале работы и не молчи долго.
