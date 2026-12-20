# Alpha 0.1.0 — фактический статус P0

Все пункты P0, кроме явно отмеченных иначе; PARTIALLY_IMPLEMENTED означает наличие логики, но не доказательство критериев готовности. Общие блокеры и следующий шаг — полный ручной маршрут по `ALPHA_TEST_PLAN.md`, четыре фракции и обе развилки, отсутствие полного доказательства до итогов партии. Коммиты маршрута e9ea276/076b46f, если не указано иначе.


## H–I checkpoint (2026-12-17, commit `4484f31`)

Для четырёх реальных армий карты создано 20 индивидуальных книг по пять слотов; каждый из 100 слотов сыгран в headless JCK fixture и изменил боевое состояние. CI `50669707011` прошёл 48 полных боёв через `Journey.start → begin_battle_request → encounter`: все 16 направленных пар фракций × 3 seed завершились победителем, без round-limit исходов. Это не баланс-тест и не ручной плейтест. Таблица фактических runtime-характеристик, слотов, passives и ограничений: `ALPHA_PHASE_H_I_MATRIX.md`.

Остались блокеры: визуальный smoke `50669707020` падает на диагностике живого match UI (панель боя/скрытие hub/портреты); ручной UI playtest не выполнен; семь референсных Corn Lab карт всё ещё BLOCKED, а личности Cornataur/Corn Ronin/Husker Giant не сопоставлены с JCK ключами. PHASE D–G ограничения Alpha Ruleset остаются.


## J–L checkpoint (2026-12-17, implementation `b47d776`; parity/test follow-up through `9e3c180`)

Добавлен сохраняемый стратегический AI: развитие своих городов, найм из доступного недельного резерва, исследование по пути к видимому герою, одинаковые дневные бюджеты/расходы/навыки/стартовые ресурсы и захват объектов; нейтральные столкновения AI рассчитываются настоящим JCK движком. Встреча с героем остаётся обычным боем игрока. Победа — после поражения героя противника; поражение — когда армия игрока уничтожена. Оба исхода блокируют дальнейшую экономику и показывают экран итогов с новой партией/главным меню.

Последний JCK run `50672714669` прошёл, включая parity и `journey_alpha_check.gd` (дни и выплаты, AI movement/reveal/city growth/recruitment, одноразовый сбор ресурса, ограниченный AI-neutral бой, реальные AI hero-modifiers, victory/defeat/restart). Windows build `50672714670` прошёл. Godot route `50672714718`: replay, campaign/balance, AI sandbox, Windows export и native Windows verification прошли; Mesa visual-smoke завершился FAILED. Аннотации подтверждают, что тест дошёл до старта боя, генерации борта, портретов, скрытия hub и показа панели; точное упавшее утверждение не удаётся получить из hosted step log. Локально lint прошёл, Python suite — 138 passed. Это не ручное полное прохождение: финальная human campaign и визуальная проверка итогового экрана остаются открытыми. Подробно: `ALPHA_PHASE_J_K_L.md`.

| ID | Система | Приоритет | Текущее / цель | Статус | Блокер / тест / следующий шаг | Commit |
|---|---|---|---|---|---|---|
| ALPHA-001 | Main Menu | P0 | меню проекта; кадр; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-002 | New Game | P0 | setup; кадр; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-003 | World Generation | P0 | существующая генерация; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-004 | Adventure Map | P0 | существующая карта; кадр; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-005 | Hero Movement | P0 | маршрут на реальных клетках; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-006 | Fog of War | P0 | seen и тест инвариантов; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-007 | World Interactions | P0 | охрана в сценарии; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-008 | Resources | P0 | игрок и AI получают дневной доход; AI подбирает и учитывает ресурсы | PARTIALLY_IMPLEMENTED | Нет ручного полного матча; повторы закрыты тестами AI/Journey | b47d776 |
| ALPHA-009 | Town Management | P0 | AI строит уровни и экономические здания, игрок захватывает города | PARTIALLY_IMPLEMENTED | Ручной сценарий не пройден; UI-smoke blocker | b47d776 |
| ALPHA-010 | Construction | P0 | AI тратит те же ресурсы/стоимость и ограничивает постройки | PARTIALLY_IMPLEMENTED | Автоматизировано; ручной playtest отсутствует | b47d776 |
| ALPHA-011 | Recruitment | P0 | найм в маршрутном тесте; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-012 | Garrison | P0 | осада AI учитывает гарнизон через JCK battle resolver | PARTIALLY_IMPLEMENTED | Требуется ручная проверка осады/перевода между городами | b47d776 |
| ALPHA-013 | Heroes | P0 | AI преследует видимого героя; встреча запускает реальный бой | PARTIALLY_IMPLEMENTED | Не выполнено ручное полное прохождение кампании | b47d776 |
| ALPHA-014 | Army | P0 | реальные четыре карты-линейки; 48 AI-встреч прошли | PARTIALLY_IMPLEMENTED | Не выполнен ручной playtest и полный Alpha маршрут; `ALPHA_PHASE_H_I_MATRIX.md` | 4484f31 |
| ALPHA-015 | Creature Registry | P0 | 20 линейных существ, 5 личных слотов каждого; 100 effects checked | PARTIALLY_IMPLEMENTED | Семь Corn Lab эффектов BLOCKED; часть исходных идентичностей не подтверждена | 4484f31 |
| ALPHA-016 | Battle System | P0 | реальная сцена, JCK и 48 законченных faction encounters | PARTIALLY_IMPLEMENTED | Ручной playtest не выполнен; visual-smoke `50669707020` failed | 4484f31 |
| ALPHA-017 | Card System | P0 | 100 личных слотов сыграны и проверены на боевое изменение | PARTIALLY_IMPLEMENTED | Проверка покрывает личные книги, не означает интеграцию всех Corn Lab reference cards | 4484f31 |
| ALPHA-018 | Battle AI | P0 | способен завершить 48 боёв в faction matrix | PARTIALLY_IMPLEMENTED | Тактический баланс и UI decision quality не подтверждены | 4484f31 |
| ALPHA-019 | Adventure AI | P0 | движение, исследование, ресурсы, города, найм, нейтральные бои и преследование героя | PARTIALLY_IMPLEMENTED | Это rules-based pursuer, а не полный стратегический планировщик; manual campaign missing | b47d776 |
| ALPHA-020 | Battle Results | P0 | player/AI casualties persist; final campaign panel wired | PARTIALLY_IMPLEMENTED | Terminal panel not visually confirmed; visual-smoke fails | b47d776 |
| ALPHA-021 | Progression | P0 | player XP/level/stats affect JCK; AI hero gets battle XP/stats | PARTIALLY_IMPLEMENTED | Full progression path manual test outstanding | b47d776 |
| ALPHA-022 | Victory Conditions | P0 | defeat rival hero sets terminal victory and blocks further turns | PARTIALLY_IMPLEMENTED | End-to-end human victory is not manually played | b47d776 |
| ALPHA-023 | Defeat Conditions | P0 | no army at turn boundary or loss with no survivors sets defeat | PARTIALLY_IMPLEMENTED | End-to-end human defeat is not manually played | b47d776 |
| ALPHA-024 | Save and Load | P0 | terminal state and AI progression stored in Journey save state | PARTIALLY_IMPLEMENTED | Legacy migration + full campaign reload test remain | b47d776 |
| ALPHA-025 | Settings | P0 проверка/поддержка | существующие настройки, не полный аудит; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-026 | Audio | P0 проверка/поддержка | существует, не проверено комплексно; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-027 | Runtime UI | P0 проверка/поддержка | существующий HUD; цель — полный сценарий ТЗ | PARTIALLY_IMPLEMENTED | Не подтверждено полное прохождение; маршрут CI 50666742437, далее ручной playtest | 076b46f |
| ALPHA-028 | Automated Tests | P0 проверка/поддержка | H–I matrix + J–L check pass in JCK CI 50671835508 | PARTIALLY_IMPLEMENTED | Mesa visual smoke and manual campaign remain | b47d776 |
| ALPHA-029 | Export and Builds | P0 проверка/поддержка | Windows export/native verification passed in run 50671835532 | PARTIALLY_IMPLEMENTED | Manual campaign still outstanding | b47d776 |
| ALPHA-030 | Visual Smoke Tests | P0 проверка/поддержка | Mesa live match smoke failed in run 50671835532 | FAILED | Fix panel/hub/portrait diagnostics; final campaign screen also lacks visual proof | b47d776 |

Отдельные P0 без собственной строки: четыре фракции, захват объектов, конец дня/доход, полный матч против стратегического AI и рестарт партии — PARTIALLY_IMPLEMENTED / не доказаны сквозным тестом. Сохранение и повторное применение результата боя не эквивалентны сохранению состояния боя.
