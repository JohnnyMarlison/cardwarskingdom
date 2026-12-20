# PROJECT 360° — мастер-план и статус выполнения

**Каноническое полное ТЗ:** [`docs/tasks/PROJECT 360° AUDIT, GAMEPLAY REVIEW & ALPHA COMPLETION PREPARATION.md`](../tasks/PROJECT%20360%C2%B0%20AUDIT,%20GAMEPLAY%20REVIEW%20&%20ALPHA%20COMPLETION%20PREPARATION.md). Это 2,341-строчный исходный мастер-план; он сохранён без сокращения. Этот файл — его индекс исполнения, а не замена ТЗ.

**Рабочая ветка:** `arena/8d63dd10-cardwarskingdom`
**Последний CI-tested HEAD на момент этого отчёта:** `3fc28fb` (`Start PROJECT 360 audit and integrate Alpha checkpoint tests`); workflow failure-summary edits below are still uncommitted.
**Область текущего старта:** разделы 00–05. Ни весь 360° review, ни Alpha 0.1.0 не объявляются завершёнными.

## Ограничения проекта

- Feature freeze: не добавлять новый контент, новые глобальные механики, архитектуру или баланс без отдельного согласования.
- Разрешены тестовая инфраструктура, диагностика и исправление воспроизводимых блокеров.
- Только текущая ветка; без merge в `main`, destructive reset, force-push и публичного релиза.
- Все сохранения для тестов — отдельный временный каталог; реальные пользовательские профили не затрагивать.
- Не подменять runtime-проверки lint/Python-тестами; автоматический сценарий не называть человеческим плейтестом.

## Этапы исходного ТЗ (разделы 00–34)

| Раздел | Тема | Статус на сейчас | Артефакт/критерий завершения |
|---|---|---|---|
| 00 | Core objective | IN_PROGRESS | Сводка отвечает на 16 заданных вопросов, только с доказательствами |
| 01 | Working restrictions | ACTIVE | Соблюдать ограничения выше |
| 02 | Establish baseline | IN_PROGRESS | `00_EXECUTIVE_SUMMARY.md`, `01_PROJECT_BASELINE.md`, `02_CHECKPOINT_RECONCILIATION.md` |
| 03 | Restore Godot runtime testing | RUNTIME RESTORED VIA CI; CURRENT WORKTREE PENDING | `03_RUNTIME_ENVIRONMENT.md`; CI на точном коде |
| 04 | Resolve visual-smoke failure | OPEN P0 | `04_VISUAL_SMOKE_INVESTIGATION.md`; успешный Mesa run без снятых assertion |
| 05 | Requirements traceability | IN_PROGRESS | Markdown + JSON + CSV по ALPHA-001…040 |
| 06 | Project architecture audit | NOT STARTED | Архитектурная схема/паспорт |
| 07 | Complete gameplay loop review | NOT STARTED | Сквозная проверка карты → бой → последствия → terminal/restart |
| 08 | Actual game rulebook | NOT STARTED | Сверка исходных правил, реализации и спорных решений |
| 09 | World generation review | NOT STARTED | Seeded-проверки и фактическая геометрия/баланс карты |
| 10 | Strategic map review | NOT STARTED | Движение, туман, взаимодействия, данные игрока/AI |
| 11 | Town and economy audit | NOT STARTED | Владение, здания, найм, ресурсы, доход, гарнизоны |
| 12 | Hero and army audit | NOT STARTED | Герои, армия, экземпляры, progression, лимиты |
| 13 | Complete creature database | NOT STARTED | Полный реестр 20 существ, source mapping и UI |
| 14 | Complete card database | NOT STARTED | 100 слотов, эффекты, источники и целевые тесты |
| 15 | Combat system deep audit | NOT STARTED | JCK runtime, результаты, casualties, правила и повторяемость |
| 16 | Artificial intelligence audit | NOT STARTED | Боевой и стратегический AI, информация, ограничения |
| 17 | Balance and simulation review | NOT STARTED | Воспроизводимые статистики и пороги приемки |
| 18 | Save and load reliability | IN PROGRESS / NOT VERIFIED | Межпроцессные тесты, миграции, corruption, idempotency |
| 19 | Complete visual and UI/UX audit | NOT STARTED | Содержательная UI-маршрутная проверка и human review |
| 20 | Runtime screenshot atlas | NOT STARTED | Реальные кадры с provenance и проверкой |
| 21 | Gameplay video capture | NOT STARTED | Запись реально выполненного автоматического сценария |
| 22 | Visual asset inventory | NOT STARTED | Реестр активов, плейсхолдеров и лицензий |
| 23 | Animation and VFX | NOT STARTED | Наблюдаемая runtime-проверка |
| 24 | Audio review | NOT STARTED | Runtime-проверка аудио/настроек |
| 25 | Performance and stability | NOT STARTED | Профилирование/краш-стабильность |
| 26 | Bug registry | OPEN | Дедуплицированные блокеры и регрессии с воспроизведением |
| 27 | Placeholder and unfinished content registry | NOT STARTED | Проверенный реестр активных заглушек и недоделок |
| 28 | Full end-to-end playtest | NOT STARTED | Повторяемая автоматизация + отдельная ручная приемка |
| 29 | Current Windows test build | PARTIAL | Экспорт и native CI прошли на runtime-HEAD; нужен артефакт актуального финального HEAD |
| 30 | Final completion roadmap | NOT STARTED | Приоритизированный план после полного аудита |
| 31 | Questions for game designer | NOT STARTED | Только решения, которые нельзя безопасно выводить из source/rules |
| 32 | Review package for external analysis | NOT STARTED | Полный пакет отчётов/данных/evidence |
| 33 | Artifact structure | NOT STARTED | Понятное размещение и происхождение артефактов |
| 34 | Final response format | NOT STARTED | Итоговые точные количества и gate status |

## Гейты и ближайший порядок

1. Закончить 00–05: baseline, checkpoint reconciliation, runtime route, точная диагностика Mesa, матрица 40 требований.
2. Закрыть все P0-ошибки, которые блокируют обычный запуск и UI-прохождение. Не удалять assertions.
3. Прогнать CI на точном HEAD и на включённых в него изменениях; не переносить результаты с предыдущих коммитов.
4. Дальше выполнять полную ревизию разделов 06–34 в порядке исходного ТЗ.
5. Release/human acceptance не наступает автоматически после зеленого CI: нужен отдельный реальный human playtest и подтверждение пользователя.

## Прогресс в этой сессии

- Fast-forward только активной ветки с `b10bc14` на актуальный task commit `4971a0b`; в `4971a0b` добавлено исходное полное ТЗ PROJECT 360°.
- Установлена точная причина локальной недоступности runtime: бинарника Godot 4.4.1 нет в PATH/локальных каталогах; TLS скачивание ранее падало. Это не блокирует тестирование, поскольку authenticated GitHub Actions доступны и официально скачивают Godot 4.4.1 с SHA512-проверкой.
- Исправлена compile-time ошибка `input_check.gd:96` (явный тип `Array`). JCK и полный scene workflow на `9c27560` прошли; это реальное CI runtime evidence. Mesa job на том же коммите остаётся красным.
- Диагностическая запись Control-преобразований и экспорт выбранных trace lines в GitHub annotations добавлены в `13ccc25`/`bc78d97`. Run `50684958906` повторил Mesa failure; runtime scene, export и native Windows verify прошли.
- Незакоммиченная часть рабочей копии содержит ранее начатые PHASE D–M изменения, тесты и отчёты. Они не эквивалентны CI на HEAD и должны быть интегрированы и прогнаны перед статусом VERIFIED.

## Текущее решение о готовности

**PROJECT REVIEW: IN PROGRESS.**
**ALPHA 0.1.0: INTERNAL TEST BUILD, NOT RELEASE READY.**
**P0: Mesa visual-smoke failure; current worktree CI; save/load full E2E.**
