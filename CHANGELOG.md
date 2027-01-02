# Changelog

All notable changes to Colorful Toad. Versions follow [Semantic Versioning](https://semver.org):
**MAJOR** for big or breaking changes, **MINOR** for new features, **PATCH** for fixes and small changes.
Bump with `scripts/bump-version.sh major|minor|patch "description"`.

<!-- next-version -->

## [0.43.1] - 2027-01-02 (build 91)

- Streaks: habits done the day before streaks existed show 1 instead of 0, so checking them off no longer jumps by 2

## [0.43.0] - 2027-01-02 (build 90)

- GitHub and Duolingo settings: Check now button to refresh the status manually

## [0.42.0] - 2027-01-02 (build 89)

- Calendar tiles on the home screen open Apple's Calendar at today (medium and large widgets)

## [0.41.0] - 2027-01-01 (build 88)

- Streaks for habits in the Components list: due periods in a row for normal habits, days in a row for GitHub (a year of data kept), Duolingo's own streak

## [0.40.0] - 2026-12-31 (build 87)

- Text components: vertical alignment (top, center, bottom); the calendar divider no longer moves the columns

## [0.39.1] - 2026-12-30 (build 86)

- GitHub components start with the GitHub logo as their icon (in the icon color); also in the icon list

## [0.39.0] - 2026-12-30 (build 85)

- Components may overlap on a widget: the tile placed or moved last lies on top; only tiles sticking out of the grid are flagged

## [0.38.0] - 2026-12-29 (build 84)

- News: list marker (none, dot, dash) and a choice between cutting off long headlines with … or wrapping them

## [0.37.1] - 2026-12-29 (build 83)

- Fix a name clash in the news tests

## [0.37.0] - 2026-12-29 (build 82)

- News component: top headlines of tagesschau.de (1–3), refreshed every 15 minutes, tap opens the article on the home screen

## [0.36.2] - 2026-12-29 (build 81)

- Calendar Today | Tomorrow: the divider line can be turned off

## [0.36.1] - 2026-12-28 (build 80)

- Inner padding split into left/right and top/bottom

## [0.36.0] - 2026-12-28 (build 79)

- Inner padding option for text, date, weather and calendar components

## [0.35.0] - 2026-12-28 (build 78)

- Done checkmark color per widget in Widget settings (green by default)

## [0.34.6] - 2026-12-27 (build 77)

- Calendar: all-day events without the "All day" prefix; empty days say "no events" in italics

## [0.34.5] - 2026-12-27 (build 76)

- Bordered texts keep the same gap to the line on every side, whatever the alignment

## [0.34.4] - 2026-12-27 (build 75)

- Bordered texts get a little inner padding

## [0.34.3] - 2026-12-27 (build 74)

- Fixes from the code review

## [0.34.2] - 2026-12-27 (build 73)

- Bold and light are set in the font, so the Bold font style keeps its weight

## [0.34.1] - 2026-12-27 (build 72)

- Bold and light text use one font weight, so bold can't be cancelled

## [0.34.0] - 2026-12-27 (build 71)

- Light font weight option for texts

## [0.33.0] - 2026-12-26 (build 70)

- Optional border around a component's tile (all components, off by default)

## [0.32.2] - 2026-12-26 (build 69)

- Text tiles no longer grow past their size: a tall calendar no longer spills over the editor's bar and form or over neighboring tiles; content taller than its tile starts at the top

## [0.32.1] - 2026-12-26 (build 68)

- Editor preview of tall components is shown smaller so it no longer covers the toolbar and form

## [0.32.0] - 2026-12-26 (build 67)

- Calendar layouts: Today | Tomorrow, grouped by day, next event, today only

## [0.31.0] - 2026-12-26 (build 66)

- Line spacing option for text components and habit texts

## [0.30.0] - 2026-12-25 (build 65)

- Small (2x2, 8 × 8 grid) and large (4x4, 20 × 20 grid) widgets with the same cell size; size chosen with +; components up to 20 rows high

## [0.29.1] - 2026-12-25 (build 64)

- Own icons fill 85 % of the shape at 100 % (was about half); pictures already scaled up keep their look

## [0.29.0] - 2026-12-24 (build 63)

- Duolingo component: done when the user's Duolingo streak was extended today (unofficial Duolingo interface), resets daily at midnight; tap checks again

## [0.28.0] - 2026-12-24 (build 62)

- Calendar component under Intelligent Components: upcoming events from today to the day after tomorrow, one per line (“Fri 14:00 Dentist”), 1–10 events, all-day events on/off, calendars on/off, same style options as text

## [0.27.0] - 2026-12-23 (build 61)

- GitHub component under Intelligent Components: a habit whose status comes from a user's GitHub contribution calendar (done when today has a contribution), resets daily at midnight, shows when it was last checked; tapping the status checks again

## [0.26.0] - 2026-12-23 (build 60)

- Your own icons: add pictures from Photos or Files in the icon picker (“Your icons”), use them for habits in the app and on widgets in their own colors; touch and hold to delete

## [0.25.0] - 2026-12-22 (build 59)

- Date component: 12 date formats to choose from, e.g. “Tue, 22.12.26”, “22.12.2026”, “22 Dec”, “Tuesday”, “2026-12-22”, “Week 52”

## [0.24.1] - 2026-12-22 (build 58)

- Components tab: each category has its own + (Habits, Text, Intelligent Components with Date/Weather) instead of one + for all; empty categories stay visible

## [0.24.0] - 2026-12-21 (build 57)

- Widget grid has 20 × 8 cells: four more columns on the right; cells are narrower, positions and sizes in cells stay the same

## [0.23.1] - 2026-12-21 (build 56)

- Test: text size limit is the 16-column grid

## [0.23.0] - 2026-12-21 (build 55)

- Finer widget grid: 16 × 8 instead of 8 × 4. Existing components double their size and widget tiles move to the same place (column × 2), so everything looks as before

## [0.22.2] - 2026-12-21 (build 54)

- Place search closes its search field and keyboard after picking a place; the habit checkmark is always shown completely inside its tile

## [0.22.1] - 2026-12-21 (build 53)

- Weather icons get a thin outline (on by default, can be turned off), so white clouds show in light mode

## [0.22.0] - 2026-12-21 (build 52)

- Weather component under Intelligent Components (Open-Meteo): current location or a fixed city, now / in 1–12 hours / today / tomorrow / day after tomorrow, 12 text formats, optional weather icon (position, size, color), refresh interval in Settings

## [0.21.3] - 2026-12-21 (build 51)

- Margin None zooms the grid evenly (same aspect ratio) until it reaches the left and right edges, with a small gap at top and bottom

## [0.21.2] - 2026-12-21 (build 50)

- Margin None zooms text together with the grid, so text is cut off in the same places as with the default margin

## [0.21.1] - 2026-12-21 (build 49)

- Previews (component editor, Edit widget canvas and component list) are drawn at the real widget size of this iPhone and the widget's margin, so text is cut off in the same places as on the home screen

## [0.21.0] - 2026-12-21 (build 48)

- Date component under Intelligent Components: shows today's date (e.g. “Monday, 21 December”) in the phone's language, with the same style options as text; widgets refresh at midnight

## [0.20.3] - 2026-12-21 (build 47)

- Every component below the widget can be dragged again, not only the first of each section

## [0.20.2] - 2026-12-21 (build 46)

- Edge radius 0–50 pt (default 10 for new habits); circle/rectangle sizes in square half-units so 1.5 × 1.5 is round/square and 'Back to circle' matches; default accent color #016E8F.

## [0.20.1] - 2026-12-21 (build 45)

- All SF Symbols with keywords in the app; fix a compile error

## [0.20.0] - 2026-12-20 (build 44)

- Icon search over all iOS 17 SF Symbols incl. Apple's keywords; −/+ steppers (title above) for shape and component size; edge radius for all shapes but circles (default 3 pt); 'Text covers icon' for top/bottom text; plain icon in the Icon row; accent color in Settings; more padding for clock and Default.

## [0.19.1] - 2026-12-21 (build 43)

- 1000 icons from Apple's SF Symbols catalogue

## [0.19.0] - 2026-12-20 (build 42)

- Rectangle and circle can be stretched (width/height in half cells); triangle/pentagon/hexagon behind More; icon search (1000 icons); color picker with Default for text and widget background; Status reset section with Interval and clock button; size steppers in one row; size at the far right in Components; more padding for the widget warning.

## [0.18.1] - 2026-12-20 (build 41)

- Fix one icon name that does not exist in SF Symbols

## [0.18.0] - 2026-12-20 (build 40)

- 250 icons. Widgets list: warning icon on the right, no chevron. Edit widget: collapsible sections, components shown at real size with their name, gear for name/size/background/margin (tap-to-rename removed). Components: Intelligent Components section (empty), status pill always visible, no time period subtitle, size hidden in edit mode. Version moved to Settings.

## [0.17.1] - 2026-12-20 (build 39)

- Component editor previews show the real widget size (about 38 × 32 pt per cell), so e.g. 2×2 and 2×3 differ.

## [0.17.0] - 2026-12-20 (build 38)

- 100 icons to choose from; the icon list moved into an overlay opened from the Icon row.

## [0.16.0] - 2026-12-20 (build 37)

- Size via −/+ steppers again; icon size up to 250 %; habit text defaults to 10 pt; 'Configure text' row with styled preview; footers under Shape/Text removed; collapsible Habits/Text sections; tiles that no longer fit are marked red in Edit widget and flagged in the Widgets list.

## [0.15.0] - 2026-12-20 (build 36)

- Habit editor: size via tap grid (also for texts), icon and shape size sliders, separate icon and shape colors, optional text (top/center/bottom) with its own style screen. Components edit mode shows an Open/Done status pill.

## [0.14.1] - 2026-12-20 (build 35)

- Fix a unit test that did not compile (raw string)

## [0.14.0] - 2026-12-20 (build 34)

- Habit status: tap a habit in a widget to mark it done (tap again to undo); done habits fade to 50 % with a green checkmark everywhere. Time period gets a reset time (default 00:00): the status goes back to open then on each due day. Status flag in Components edit mode.

## [0.13.1] - 2026-12-20 (build 33)

- Fix a unit test that no longer compiled with text components

## [0.13.0] - 2026-12-20 (build 32)

- Tabs are now Widgets | Components | Settings (Widgets opens first). Components lists Habits and a new Text section; + asks Habit or Text. Texts have a name, the widget text, size, font, text size, bold/italic, alignment and color, are cut off with … and can be dragged onto widgets like habits.

## [0.12.2] - 2026-12-20 (build 31)

- Bin hides when a tile drag ends anywhere, incl. navigation bar

## [0.12.1] - 2026-12-20 (build 30)

- Fix the wrong size and shape while dragging a habit onto a widget

## [0.12.0] - 2026-12-20 (build 29)

- Widget builder: new widgets start empty; drag habits from the list below the preview onto an 8×4 grid (highlight shows the cells, red when blocked), move placed tiles by dragging, drop them on the red bin to remove them. Tiles follow habit changes; deleted habits disappear. Old text/toggle settings hidden.

## [0.11.0] - 2026-12-20 (build 28)

- Habits: size shown per entry; duplicate button in edit mode. Edit widget: hint removed. More space between toad and title.

## [0.10.1] - 2026-12-20 (build 27)

- Show the toad next to screen titles (original colors, transparent background)

## [0.10.0] - 2026-12-20 (build 26)

- Pinned previews in Edit Entry and Edit widget (content scrolls underneath, less padding). Frog next to the tab titles. Edit widget: the widget's name is the title; tap it to rename.

## [0.9.0] - 2026-12-20 (build 25)

- Edit Entry: Size (width × height in widget grid cells) with a dashed preview of the icon's container. Large left-aligned titles. Tap a widget's name to rename it.

## [0.8.3] - 2026-12-20 (build 24)

- Compact inline titles on all tabs. Edit widget shows only the name (with a pen to rename) above the preview; text, font, size and toggle settings are hidden for now.

## [0.8.2] - 2026-12-20 (build 23)

- Edit Entry: with the keyboard open, swiping down closes only the keyboard. Keyboard Done buttons removed. Widgets uses the same Edit/Done button as Habits.

## [0.8.1] - 2026-12-20 (build 22)

- Keep the icon inside triangle badges; save habit changes right away so a quick close doesn't lose them

## [0.8.0] - 2026-12-20 (build 21)

- Bottom navigation: Habits (main list), Widgets (widget designer, moved out of Settings), Settings (empty).

## [0.7.2] - 2026-12-20 (build 20)

- Commits are authored as mrnh (Claude as co-author).

## [0.7.1] - 2026-12-20 (build 19)

- Edit widget: font back in a drop-down, each option previewed in its own style.

## [0.7.0] - 2026-12-20 (build 18)

- Edit widget: dashed layout guides (outline, quarters, eighths) on the preview only; font options are written in their own style.

## [0.6.1] - 2026-12-20 (build 17)

- Main screen shows the app version at the bottom.

## [0.6.0] - 2026-12-20 (build 16)

- List entries get a time period: daily, weekly (several weekdays), every nth week, monthly (last day in short months), every nth day (from a start date), every workday.

## [0.5.0] - 2026-12-20 (build 15)

- Main list: entries get an icon, shape (circle, triangle, square, pentagon, hexagon) and color. Delete and reorder only in edit mode.

## [0.4.5] - 2026-12-20 (build 14)

- Edit widget: keyboard closes with Done, Return or a swipe down.

## [0.4.4] - 2026-12-20 (build 13)

- Show list entry titles in the normal text color instead of green

## [0.4.3] - 2026-12-20 (build 12)

- Open a design's editor when tapping it in Manage widgets

## [0.4.2] - 2026-12-20 (build 11)

- Show the toggle circles on the home screen widget

## [0.4.1] - 2026-12-20 (build 10)

- Sign the app and widget with the App Group on the iPhone (set in Xcode)

## [0.4.0] - 2026-12-19 (build 9)

- Manage widgets: design medium home screen widgets (text, font, size, up to 5 toggles); add, delete, rename, duplicate, reorder. Home screen widget shows the chosen design with tappable toggles and replaces the frog widget.

## [0.3.1] - 2026-12-19 (build 8)

- Workflow: simulator check only for major bumps; Marian tests minor bumps first.

## [0.3.0] - 2026-12-19 (build 7)

- Main screen list: add, edit, delete (with confirmation) and reorder entries. Settings screen with an empty "Manage widgets" screen.

## [0.2.0] - 2026-12-19 (build 6)

- Medium (2×4) home screen widget showing the frog and the app name.

## [0.1.4] - 2026-12-19 (build 5)

- App icon: more padding around the frog.

## [0.1.3] - 2026-12-19 (build 4)

- App icon: even white background (removes faint rectangle around the frog).

## [0.1.2] - 2026-12-19 (build 3)

- App icon: colorful frog.

## [0.1.1] - 2026-12-19 (build 2)

- Use bundle ID com.mrnh.ColorfulToad; add working rules to CLAUDE.md.

## [0.1.0] - 2026-12-19 (build 1)

- Clean slate: the app shows only its name.
- Semantic versioning, changelog and bump script.
