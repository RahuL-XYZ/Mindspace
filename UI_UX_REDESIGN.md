# Mind Space redesign audit and plan

This is a source audit of the current app. Visual findings for the first release of the redesign will be checked against rendered Today screens.

| Screen group | Routes and surfaces reviewed | Findings |
| --- | --- | --- |
| Today | Home, greeting, date strip, overview grid, routines, priorities, categories, quick actions, affirmation and weekly mood chart | The date strip and action chips compete with the mood prompt. Mood appears again in the overview and chart. Nine overview tiles mix input, navigation and statistics. The Life and Journal shortcuts repeat destinations. The seven-day strip wraps on compact phones, and the priority list can render more than three imported items. |
| Life and day review | Track, Life Calendar, daily preferences, morning and evening check-ins | Track hides each module behind an expansion tile. Calendar already provides dated entry and history, yet Home carries a second date browser. Daily preferences expose switches for every dashboard section. Check-ins have useful saved drafts but get equal emphasis regardless of time or state. |
| Physical health and habits | Habit list and editor, sleep, hydration, nutrition, workouts, body measurements | Modules use different combinations of cards, chips, dialogs, bottom sheets and floating buttons for comparable actions. Hydration already provides fast logging. Meal and workout forms need more space than a quick-entry dialog. Completion summaries distinguish absent records from known zero values. |
| Productivity and digital discipline | Tasks and recurrence, focus and detox timer, digital usage, goals, reading, learning and challenges | These routes mix date-scoped and global history. Goals and challenges sit inside the growth tabs. Some quick manual values use a dialog while equivalent records use dedicated forms. |
| Finance and personal life | Expenses and income, budgets, savings, purchases, relationships, memories and achievements | Tab layouts preserve access to large collections, but cards and list actions compete with the primary entry point. The mix of quick actions and complex editing calls for different form layouts. |
| Journal and mood | Thought journal, quick capture, thought entry and detail, daily journal entry and detail, mood sheet and history | The journal hub combines tabs, filters, search and multiple creation actions. Long-form reading shares the dashboard component vocabulary. Mood selectors already expose selection semantics and wrap, though the face swatches add several competing colors at once. |
| Wellness | Exercises hub, breathing, grounding, reframing, mindful pause, session history, soundscape library, player, timer and mini player | The exercise and soundscape routes are functional and have separate content and controls. The photo player uses local overlay colors. Its contrast depends on the image and needs testing separately. Timer and playback states should remain recognizable across themes. |
| Insights | Insights, report hub, range selector, metric cards and charts | Range selection and empty states are already present. Chart density competes with observations when several series have data. Color scales and chart labels warrant a theme and accessibility pass. |
| Account and first use | Onboarding, authentication, profile, reminder settings and integrations | Profile occupies a primary tab alongside daily destinations. Settings include account, appearance, data and reminder controls. Onboarding illustrations and bespoke profile controls use a different visual vocabulary from tracking. |
| Shared UI | ThemeData, ColorScheme, theme extension, typography, spacing, app bars, cards, buttons, navigation, inputs, dialogs, loading and empty states, filters and charts | The existing theme and dimensions provide a base. Manrope is the sole typeface. Outlined and filled icons are mixed in navigation. Some component dimensions and chart treatments are set locally. Fixed toolbar heights, fitted titles and horizontal control groups need checking with enlarged text. |

## Direction for review

- Use warm paper and deep evergreen backgrounds with a single sage interaction color. Reserve warm accents for occasional emphasis. Use Lora for the greeting and Manrope for controls, labels and counts, both bundled locally.
- Keep Today, Life, Journal and Insights in the primary navigation. Open settings from the Today avatar. Retain existing route paths, including dated links and the soundscape player.
- Give Today a greeting, one progress surface, a compact mood selector, up to three editable priorities, up to four chosen metrics and one contextual wellness action. Put date browsing and supporting daily tools behind the header, and keep the existing modules reachable through their current routes.
- Reuse the existing tracking providers, stores and forms. Persist metric choices with the existing daily preferences. Keep historical data and move dashboard-only items into contextual access points.
- First review the design system, navigation and Today at phone widths, in both themes and with enlarged text. Run analysis, tests and an available build. Subsequent review phases cover Life and individual modules, Journal and Insights, and the remaining account, onboarding and form surfaces.

## Today contrast checks

| Color pair | Light | Dark |
| --- | ---: | ---: |
| Main text on the background | 13.84:1 | 16.03:1 |
| Supporting text on the background | 5.40:1 | 8.02:1 |
| Supporting text on the sage progress surface | 4.60:1 | 5.11:1 |
| Supporting text on the warm wellness surface | 4.83:1 | 5.57:1 |
| Primary action on the background | 5.55:1 | 10.01:1 |
| Progress fill against its track | 3.58:1 | 3.99:1 |

Light supporting text uses `#5B6860` so that smaller labels meet the 4.5:1 AA threshold on the sage progress surface. Lora and Manrope are available offline, with their Open Font Licenses bundled as assets. [Lora upstream source and license](https://github.com/google/fonts/tree/main/ofl/lora)

## First review build

- Today was rendered and visually inspected in both themes on the Android Pixel emulator. The captures use the same local test entries for direct comparison. [Light theme](portfolio-screenshots/today-light.png) · [Dark theme](portfolio-screenshots/today-dark.png)
- Today uses existing habit totals and falls back to priority completion when there are priorities and no scheduled habits. The date menu opens historical Today views, Life Calendar, Mood History and daily routines. Older Today preferences still apply to the sections retained on the dashboard. The preferences screen saves the selected metrics locally.
- All 87 Flutter tests passed. Widget coverage includes a 320 × 640 viewport at 2× text scale, Today navigation, mood and hydration logging, inline priority completion, metric preferences and routine drafts.
- Flutter analysis completed with zero errors or warnings and 118 informational diagnostics, mainly SDK deprecation notices. The Android debug APK built successfully.
