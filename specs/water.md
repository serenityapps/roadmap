# water: spec v1 (draft, 2026-12-25)

## 1. Summary
Log a drink in one tap, see progress toward a goal you set, and get gentle reminders only within the hours you
choose, which stop once you've reached the goal. History, a home-screen widget, a "+1 cup" action on the reminder
and CSV export. No hydration advice, no body-weight formulas. Repo `water`, app id `org.serenityapps.water`.
Store names: en **Water: Drink Reminder** · pt **Água: Lembrete de beber** · es **Agua: Recordatorio**.

## 2. Who it's for and the job
People who forget to drink during the day and want a nudge they control.
**Job:** "Log a glass in one tap and be reminded, only in my hours, until I've had enough."
**Path from launch:** **1 tap** (a quick-add chip on the home screen). From a reminder: 1 tap on "+250 ml" without
opening the app. From the widget: 1 tap.

## 3. Why ours beats the built-in app, and incumbents
| Built-in | What it does | Why ours is better |
| --- | --- | --- |
| **iOS Health app** | Stores "Water" samples that other apps write; you can add a sample by hand in a few taps (Browse → Nutrition → Water → Add Data) **(verify path on iOS 26)** | Health has no water reminders, no quick-add from a notification or widget, and no goal view; ours does all three with no account |
| **Samsung Health** | Water tracker with cup counting | Samsung users in its community forum ask for water reminders ([thread](https://r2.community.samsung.com/t5/Samsung-Health/Reminder-feature-for-quot-Water-quot/td-p/15208559)), which suggests they're missing or limited **(verify on a device)**; Samsung Health needs a Samsung account for sync and is a big multi-purpose app |
| **Google Fit** | Can store hydration data from other apps; no reminder feature found | Same as above; and Google Fit APIs are being deprecated during 2027 (see steps spec) |
Incumbent (R#30): "Drink Water Reminder" 10M+ (com.northpark.drinkwater); research complaint: **can't set your own
goal**. Ours: any goal, in ml or fl oz, and reminders that respect quiet hours.

## 4. Feature list v1.0
| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Home: today's total vs goal (`ProgressBarGoal` + big readout), quick-add chips for the user's cup sizes, today's log | Tap "250 ml" → total +250, entry appears in the log, haptic `success`, snackbar with Undo | MVP |
| F2 | Own goal and unit: ml or US fl oz (default from locale: en-US → oz), goal 250–10,000 ml | Set 2,500 ml → progress "40%" after 1,000; switch to oz shows 84.5 oz, stored values unchanged | MVP |
| F3 | Cup sizes: up to 6 chips, add/edit/delete/reorder, defaults 150/250/500 ml (or 8/12/16 oz) | Edited chips persist; chip labels use locale numbers | MVP |
| F4 | Custom amount and edit/delete any entry (amount and time), Undo | Edit yesterday 21:40 → 23:50 keeps it on yesterday; delete → Undo restores | MVP |
| F5 | Reminders within the user's hours: start, end, interval (30–240 min), days of week | Window 09:00–21:00, every 90 min, Mon–Fri → pending reminders only inside the window on those days | MVP |
| F6 | Reminders follow your last drink: next reminder = max(next slot, last drink + interval) | Drink at 10:05 with 90 min interval → next reminder 11:35, not 10:30 | MVP |
| F7 | Reminders stop for the day once the goal is reached | Log to goal → today's remaining reminders are cancelled; tomorrow's remain | MVP |
| F8 | "+<default cup>" action on the reminder, works without opening the app | Background handler adds the entry, reschedules (F6/F7), and the notification is dismissed | MVP |
| F9 | History: `HistoryView` with goal line (per-day goal), days at goal, daily average | Fixture month → average and days-at-goal correct; goal changes don't rewrite past days | MVP |
| F10 | Export CSV (entries; daily totals) and JSON backup; import JSON | Round trip restores identical rows; CSV escaped | MVP |
| F11 | Android widget: progress + one "+cup" button (default cup) | Tap on widget adds the entry; app shows it on resume | 1.0 |
| F12 | Reminder status card (reminder text has no personal data, so no lock-screen hiding option) (permission, channel on, next reminder, test reminder) | Denied notifications → card says reminders are off with "Turn on" | MVP |
| F13 | iOS widget (WidgetKit; interactive on iOS 17+) | After the Apple account (PLATFORM Q4) | 1.0 |

## 5. Out of scope / later, and anti-features
**Later:** writing to Apple Health / Health Connect (entitlement + Play health-permission declaration); drink
types (coffee, tea) with labels only; Wear OS/watch complications.
**Anti-features specific to water:**
- **No hydration advice and no "recommended intake" from weight, age, weather or activity.** The goal is the user's number;
  Help says "Set the goal that fits you or your clinician's advice."
- No "hydration factors" for coffee/tea/alcohol (pseudo-precise).
- No reminders outside the user's window, no reminders on by default: reminders start off; the home screen shows
  one inline tip "Want reminders? Set your hours" (closes forever in one tap, D04).
- No streaks, achievements, plant/fish/pet gamification.
- No guilt copy ("You're dehydrated!"). Reminder text is neutral and fixed: "Time for some water" (localized).

## 6. Screens
1. **Today (home).** `BigReadout` "1,250 ml" + "of 2,000 ml", `ProgressBarGoal`, `QuickAddChips` (cup sizes +
   "Other amount"), today's log list (time, amount, swipe or button to delete, tap to edit). States: **empty day**
   ("No drinks logged today" + the chips are the action), **goal reached** (quiet "Goal reached" line; reminders
   stopped for today note), **error** (DB error, cause + Try again). Inline tip about reminders until closed.
2. **Amount sheet.** `NumberField` with unit, time `TimeField` (defaults to now), Save / Delete (edit).
3. **History.** `HistoryView` (week/month/year bars with goal line); tap a day → that day's entries (editable).
4. **Reminders.** Switch, start/end `TimeField`s, interval `Stepper` (15 min steps), weekdays toggles
   (`ScheduleEditor` in window mode), "Stop for the day at goal" switch (default on),
   `ReminderStatusCard`. Permission denied state: card + "Turn on" on next tap.
5. **Settings.** Goal, Units, Cup sizes editor (reorder with buttons), Reminders entry, Export, Import, Haptics, Appearance, Help, Support, About.
6. **Widget (Android).** "1,250 / 2,000 ml", bar, "+250 ml" button; small variant shows only the bar and button.

## 7. Permissions and privacy
| Permission | When asked | Denied → |
| --- | --- | --- |
| Notifications (Android 13+ / iOS) | When the user turns reminders on | Reminders off with the status card; logging works |
| `RECEIVE_BOOT_COMPLETED` | — | Restores reminders after reboot (`notify.system_changes: true`) |
No exact alarms: inexact is fine (PLATFORM §7.1; a reminder a few minutes late is harmless). `network: false`.
**Store answers:** Data safety: none collected. Play Health apps declaration: **Nutrition and weight management**
or Activity and Fitness — pick the category Play's form lists for intake tracking **(verify the exact category name
in the form at store setup)**. App Store: Data Not Collected.

## 8. Implementation plan
### 8.1 Architecture
```
domain/models/     Intake(id, at: instant, day: DayKey, ml), Cup, Goal(effectiveDay, ml), ReminderPlan(window, every, weekdays, stopAtGoal)
domain/reminders/  ReminderPlanner: (plan, today's intakes, goal, now, tz) → Iterable<Occurrence> for the next N days
                   (applies F6 "after last drink" and F7 "stop at goal" to today; plain IntervalWindow for later days)
domain/units/      VolumeFormatter (ml ↔ US fl oz, 29.5735 ml; rounding for display only; storage always integer ml)
domain/use_cases/  LogIntake (one write path for UI, notification action and widget), EditIntake, DeleteIntake
data/services/     WaterDatabase (serenity_db)
data/repositories/ IntakeRepository, GoalRepository, CupRepository, ReminderRepository (KeyValueStore)
ui/today/ ui/history/ ui/reminders/ ui/settings/
background/        entrypoints for notification action and widget tap → LogIntake → reconcile → widget refresh
```
After every write (any path): `RollingScheduler.reconcile(ReminderPlanner.next(...))` and
`HomeWidgetBridge.publish('today', {ml, goalMl, cupMl}) + refresh()`.

### 8.2 Shared packages and new shared pieces
`serenity_core`, `serenity_time` (**DayKey/DailySeries/SeriesStats**, **`IntervalWindow` recurrence** — PLT-42), `serenity_text`
(**CsvWriter** — PLT-29), `serenity_ui` (W5 `BarChart`, `Stepper`; W9 `ProgressBarGoal`, `QuickAddChips`, `ScheduleEditor`
window mode, `TimeField`; **`HistoryView`** — PLT-46), `serenity_db`, `serenity_notify` (Notifier, RollingScheduler,
**background handler, system-change handler, ReminderStatusCard** — PLT-44/PLT-45), `serenity_permissions`, `serenity_homewidget`
(+ interactive action handler, PLT-44). All defined in habits.md §8.3; nothing water-only goes into kit.
`ScheduleEditor` needs a **window mode** (start, end, every, weekdays) besides habits/meds' times mode — part of
the W9 component, noted for PLT-43.

### 8.3 Data model (serenity_db v1)
```sql
CREATE TABLE intakes (id TEXT PRIMARY KEY, at INTEGER NOT NULL, day TEXT NOT NULL,
  ml INTEGER NOT NULL CHECK(ml BETWEEN 1 AND 5000), created_at INTEGER NOT NULL);
CREATE INDEX intakes_day ON intakes(day);
CREATE TABLE goals (effective_day TEXT PRIMARY KEY, ml INTEGER NOT NULL CHECK(ml BETWEEN 250 AND 10000));
CREATE TABLE cups (id TEXT PRIMARY KEY, ml INTEGER NOT NULL, position INTEGER NOT NULL);
```
`day` is the local date at logging (edits that change the time recompute it). The goal for a day is the latest
`effective_day ≤ day`. Reminder plan and unit in `KeyValueStore` (`water.v1.reminders` JSON, `water.v1.unit`).
Export: all three tables + reminder plan. CSV: `date,time,ml` and daily `date,total_ml,goal_ml`.

### 8.4 Notifications
One channel "Water reminders" (default importance, no sound override). Content fixed and neutral, with one action
`add_default` ("+250 ml", localized number). Notification ids from RollingScheduler. Budget: window 09–21 every
30 min = 25/day → 2 days on iOS within the 60 budget; reconciling on each log/open keeps it rolling. If the app isn't
opened and nothing is logged for the whole horizon, reminders stop; acceptable for water (stated in Help), not for meds.

### 8.5 Third-party packages
None app-direct; kit plugins only (sqflite, flutter_local_notifications, timezone, flutter_timezone, home_widget,
permission_handler). No GMS, no network.

### 8.6 serenity.yaml
`capabilities: [db, notify, permissions, homewidget, time, text]`, `permissions: {android: [POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED]}`,
`android: {exact_alarm: none}`, `notify: {system_changes: true}`, `homewidget: {android: [today_water]}`, size budget first measure + 10%.

## 9. Risks and unknowns
1. **Background writes** from notification action and widget: same as habits risk 1 (PLT-44 spike covers both).
2. **Inexact delivery and OEM killers:** a reminder can be 10+ minutes late or dropped on aggressive OEMs; low stakes,
   the status card explains.
3. **"Stop at goal" from a background log** needs reconcile to run in the background isolate (cancel ids) — covered
   by the same handler; test on emulator.
4. **Unit conversions:** US fl oz only (not imperial 28.41 ml); UK users default to ml. State "US fl oz" in Settings.
5. **iOS 64-notification limit** with short intervals: see §8.4; reminders stop if the app is ignored for days.

## 10. Plan items
Kit prerequisites (PLATFORM round 2 ids): PLT-33, PLT-35, PLT-42, PLT-43 (+ `ScheduleEditor` window mode), PLT-44, PLT-45, PLT-46, PLT-29.
| Id | Item | Done when |
| --- | --- | --- |
| WTR-1 | Repo from template, serenity.yaml, PRODUCT.md (F1–F13) | CI green; Today with fakes |
| WTR-2 | Domain: VolumeFormatter, ReminderPlanner (window, after-last-drink, stop-at-goal, DST) | 100% coverage; DST fixtures |
| WTR-3 | DB v1 + repositories + migration fixtures | Repo tests incl. out-of-range rows rejected |
| WTR-4 | Today screen + VM: chips, log, Undo, empty/goal states | F1, F4 ACs; goldens; a11y |
| WTR-5 | Goal, unit and cup-size settings | F2, F3 ACs |
| WTR-6 | Reminders screen + reconcile on launch/resume/write + permission flow + status card | F5, F6, F7, F12 ACs with FakeNotifier |
| WTR-7 | "+cup" notification action via background handler | F8 AC on emulator |
| WTR-8 | History screen with `HistoryView` + day editor | F9 AC |
| WTR-9 | Export/import | F10 AC |
| WTR-10 | l10n pt/es, listing (no health claims), store answers, icon | **MVP done** |
| WTR-11 | Android widget with "+cup" | F11 AC |
| WTR-12 | 1.0 RC: DELIGHT pass, restore test | Release PR ✅ |
| WTR-13 | iOS widget (after Apple account) | F13 AC |

## 11. Questions for the maintainer
1. **Default goal 2,000 ml (64 oz in the US), shown as "your goal", never as a recommendation?** Recommended: **yes**.
   The incumbent's top complaint is not being able to set your own goal; we make it editable from the first screen
   and avoid weight-based formulas (medical advice).
2. **Reminders off by default, turned on by the user with their own hours?** Recommended: **yes**
   (ANTI-FEATURES 24, D46).
