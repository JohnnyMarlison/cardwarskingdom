# PROJECT 360° — первый отчёт (разделы 00–05)

**Итог:** аудит запущен, а удалённый Godot runtime восстановлен. Текущий проект **не готов к Alpha 0.1.0**: на точном baseline CI есть воспроизводимый Mesa visual-smoke failure; полный save/load через процессы, полноценное прохождение партии, human acceptance и точный CI прогон текущего worktree ещё не подтверждены.

## Достоверные ответы на главные вопросы

1. **Что реализовано?** Имеются основной Godot проект/сцена, JCK боевой движок, стратегическая Journey-модель, карта, города, ресурсы, AI, 20 существ и книги карточек, UI walkthrough, GitHub Actions для Godot, Windows export и Mesa.
2. **Что частично?** Сквозная кампания/проигрыш-победа через обычный UI, отдельные правила PHASE D–G, все 100 card-slot семантик, контентное соответствие части существ, стратегическая полнота AI, save compatibility и UI/visual QA.
3. **Что только в документах/изолированных тестах?** Полный PROJECT 360° scope — пока в мастер-ТЗ; изменения CP2–4, 320-case матрица и межпроцессный save harness присутствуют в текущем незакоммиченном overlay, но ещё не были запущены на exact overlay CI. Тест, который напрямую меняет model fields, не считается обычным пользовательским прохождением.
4. **Что работает в настоящем Godot runtime?** На commit `9c27560` GitHub Actions с Godot 4.4.1 прошли JCK headless, 48-случайная фракционная матрица, Journey Alpha checks, JCK duel scene, main scene Mouse walkthrough, campaign/balance/sandbox, Windows export и native Windows EXE. Mesa visual job на том же commit упал.
5. **Что доступно игроку через UI?** Главная сцена `jck_duel.tscn` связана с hub/setup/campaign UI; synthetic viewport Mouse walkthrough прошёл. Это не доказательство всех кнопок/экранов/разрешений и не human playtest.
6. **Что не работает/блокирует?** Mesa visual-smoke: точный observed engine error `Condition "!is_inside_tree()" is true. Returning: Transform2D()` на gesture 51. Root cause пока не доказана. Ранее отдельно была compile ошибка `controls` без типа; она исправлена в `9c27560`.
7. **Какие связи существуют?** Стратегический encounter формирует фактические армии для JCK, результат связан с Journey; CI проверяет части перехода. Полное пользовательское прохождение, перезапуск сохранения и итоговый UI доказательств не имеют.
8. **Где расхождения?** 48 матчей в проверенном HEAD против 320-case target в текущем изменённом test source; JCK rules и legacy `battle.gd` — разные движки; части reference creature identity и Alpha rules остаются открытыми.
9. **Что является временным/непринятым?** Документированная CP2 audit помечает экспериментальные card interpretations и unresolved creature mapping. Human acceptance не проводилась.
10. **Что требует исправления?** Mesa diagnostic/transform failure и exact-HARD CI coverage текущих изменений; затем все выявленные P0.
11. **Что требует визуального аудита?** Все игровые состояния сверх отдельных старых скриншотов; Mesa route не завершён успешно.
12. **Что требует художественной доработки?** На уровне текущего первого среза известны placeholder/source-mapping gaps; полный asset inventory относится к дальнейшим секциям 22–23.
13. **Что требует балансировки?** 48 игр проверены по завершению, не являются широким баланс-анализом. 320 seed matrix из uncommitted source ещё не выполнена.
14. **Что мешает завершить матч?** Нет воспроизводимого обычного UI/перезапуска/терминального end-to-end и user confirmation; visual gate красный.
15. **Что нужно для Alpha?** Закрыть P0 матрицы и blockers; подтвердить save/reload/rewards; пройти faction/full-match routes; исправить Mesa; собрать exact-HEAD Windows release candidate; получить человеческий плейтест и подтверждение пользователя.
16. **Что воспроизводится на последнем полностью завершённом CI-коммите?** На `89f0104` JCK lint, headless checks, 320 encounters, Journey и scratch-only save/load прошли. JCK/native campaign снова failed `Stage locked 4 hero 1` после 100 попыток; playthrough acceptance не пройдена. Ошибка `foes[0]` не встречается в surfaced failure, но duel не достиг дальнейших acceptance checks. Mouse walkthrough и Windows build passed. Mesa снова failed на gesture 51 / T32 “hero meeting and transfer” с `!is_inside_tree()` at gesture end. Ни `call_deferred`, ни дополнительный process-frame delay не исправили это; delay reverted. В текущей незапущенной правке добавлены UI callback boundary markers, чтобы установить, возникает ли ошибка внутри redraw или после него. Ни persistence acceptance, ни human playthrough, ни release readiness не подтверждены.

## Текущий статус checkpoints 1–5

- **CP1 — IN PROGRESS / NOT CLOSED:** CI/runtime baseline восстановлен, parser blocker исправлен, полный matrix и Mesa fix ещё открыты.
- **CP2 — PARTIAL / NOT CLOSED:** source audit/tests и PHASE D–G изменения есть в worktree, но exact code/test acceptance не завершены; JCK/legacy не смешивать.
- **CP3 — PARTIAL / NOT CLOSED:** baseline Journey/48 matrix прошли; новые 100-map/320-battle изменения в worktree не тестировались.
- **CP4 — INCOMPLETE:** process save test и миграция ещё не получили реальный Godot CI результат; UI E2E и четыре натуральные победы/поражения отсутствуют.
- **CP5 — INCOMPLETE:** baseline Windows export/native verify есть, но Mesa не прошёл, текущий worktree не собран, human playtest отсутствует.

## Что сделано первым

- Fast-forward активной ветки до исходного PROJECT 360° master task.
- Установлен CI runtime route Godot 4.4.1 с проверкой SHA512; local executable отсутствует, но CI подтверждает исполняемый runtime.
- Исправлена ошибка компиляции, которая прерывала Mouse walkthrough и JCK duel scene.
- Повторная Mesa диагностика добавлена без ослабления assertions; результаты нового run ещё требуют чтения.
- Созданы baseline, checkpoint reconciliation, runtime report, visual-smoke report, requirements matrix JSON/CSV, master-plan index и blocker registry.

## Выпуск

**ALPHA 0.1.0 — INTERNAL TEST BUILD.** Не RC1, не стабильный релиз, не прошёл human acceptance. Полный status/evidence пакет: [`PROJECT_360_MASTER_PLAN.md`](PROJECT_360_MASTER_PLAN.md), [`02_CHECKPOINT_RECONCILIATION.md`](02_CHECKPOINT_RECONCILIATION.md), [`05_REQUIREMENTS_MATRIX.md`](05_REQUIREMENTS_MATRIX.md).
