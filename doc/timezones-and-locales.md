# Timezones & Locales

This is part of the [kalender](README.md) documentation.

## Locale

Kalender uses the [intl](https://pub.dev/packages/intl) package to localize day and month names. Call `initializeDateFormatting()` before `runApp`:

<!-- snippet: file -->
```dart
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  await initializeDateFormatting();
  runApp(const MyApp());
}
```

The function comes from `date_symbol_data_local.dart`, not from `intl.dart`. The intl package compiles in the `en_US` data only, so every other locale needs this call, including `en`. Without it, kalender throws an error naming the locale that failed and the call to add.

`KalenderView` has a `locale` property that controls day/month name formatting. It takes a `Locale`, and `Localizations.localeOf(context)` gives you the app's.

<!-- snippet: expression -->
```dart
KalenderView(
  locale: const Locale('af', 'ZA'),
  eventsController: eventsController,
  kalenderController: kalenderController,
)
```

The week number tooltip is the one string that defaults to English:

<!-- snippet: expression -->
```dart
MaterialApp(
  theme: ThemeData(
    extensions: [
      KalenderThemeData(
        weekNumberStyle: WeekNumberStyle(tooltip: 'Weeknummer'),
      ),
    ],
  ),
)
```

See [Theming](appearance.md#theming).

### Custom text

Apart from the week number tooltip, every string the calendar writes can be
replaced with a string builder on the matching `*Components` class. Each one
receives the `BuildContext`, so it can read
the calendar's own locale with `context.kalenderLocale`, which is not necessarily
the app's locale. intl takes a string, so pass `toLanguageTag()`:

<!-- snippet: expression -->
```dart
import 'package:intl/intl.dart';

KalenderView(
  locale: const Locale('af', 'ZA'),
  eventsController: eventsController,
  kalenderController: kalenderController,
  components: KalenderComponents(
    multiDayComponents: MultiDayComponents(
      headerComponents: MultiDayHeaderComponents(
        dayHeaderStringBuilder: (context, date) => DateFormat.E(context.kalenderLocale?.toLanguageTag()).format(date),
      ),
    ),
    overlayBuilders: OverlayBuilders(
      multiDayPortalOverlayButtonStringBuilder: (context, n) => '$n meer',
    ),
  ),
)
```

The builders are `dayHeaderStringBuilder` and `dayHeaderNumberStringBuilder` on
`MultiDayHeaderComponents`, `timelineStringBuilder` on `MultiDayBodyComponents`,
`monthDayHeaderStringBuilder` on `MonthBodyComponents`, `weekDayHeaderStringBuilder`
on `MonthHeaderComponents`, `leadingDateStringBuilder` on `ScheduleComponents`, and
`multiDayPortalOverlayButtonStringBuilder` on `OverlayBuilders`.

Where the app installs the `material_ui` `MaterialLocalizations`, as a
`material_ui` `MaterialApp` does for its supported locales, the timeline uses
them and follows the app's locale rather than `KalenderView.locale`. Otherwise it
follows the calendar's `locale`. Both use the 24-hour format when the device asks
for it, and the locale's own format otherwise. Fix the format with
`timelineStringBuilder`:

<!-- snippet: expression -->
```dart
MultiDayBodyComponents(
  timelineStringBuilder: (context, time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
)
```

---

## Location

`KalenderController` accepts a `Location` from the [timezone](https://pub.dev/packages/timezone) package. The `KalenderEvent` constructor automatically converts `start` and `end` to UTC, so events are always stored in UTC internally and converted to the given location for display.

<!-- snippet: expression -->
```dart
import 'package:timezone/timezone.dart' as tz;

KalenderController(
  viewConfiguration: viewConfiguration,
  location: tz.getLocation('America/New_York'),
)
```

Pre-initialize `DefaultEventsController` with the locations you expect to query for best performance:

<!-- snippet: statements -->
```dart
import 'package:timezone/timezone.dart' as tz;

final eventsController = DefaultEventsController(
  locations: [
    tz.getLocation('America/New_York'),
    tz.getLocation('Europe/London'),
    tz.getLocation('Asia/Tokyo'),
  ],
);
```

See the [timezone package](https://pub.dev/packages/timezone) for setup instructions per platform. The [web demo](../examples/web_demo) also provides a working example.

Setting the controller's `location` at runtime recreates the view in the new location. Location identifiers follow the [IANA Time Zone Database](https://www.iana.org/time-zones).

### Reading an event's time

`start` and `end` on an event are UTC instants. To show them, read the time in the calendar's location. Inside the calendar's widgets, such as a tile builder, `KalenderScope.locationOf` gives it. Outside them, such as in a dialog, use `kalenderController.location`.

<!-- snippet: file -->
```dart
FloatingDateTime startToShow(BuildContext context, KalenderEvent event) {
  return event.floatingStart(location: KalenderScope.locationOf(context));
}
```

`KalenderDateTimeRange` holds instants. `FloatingDateTimeRange` holds positions on the calendar and names no timezone. `FloatingDateTime.fromExternal(dateTime, location: location)` turns an instant into a position, and `forLocation(location: location)` turns it back. Step days with the `FloatingDateTime` members, not by adding a `Duration` to a local `DateTime`.

### Events from an external source

When events come from an `.ics` file, a device calendar, or an API, map each source time to the exact instant it represents before building the `KalenderEvent`. The constructor stores the instant as UTC, so what matters is that the `DateTime` you pass points at the right moment.

- **UTC instant** (an `.ics` time ending in `Z`, or an epoch): pass it as-is.
- **Zoned time** (an IANA `TZID`): build a `TZDateTime` in that zone so the instant is correct.

  <!-- snippet: statements -->
  ```dart
  import 'package:timezone/timezone.dart' as tz;

  final start = tz.TZDateTime(tz.getLocation('Europe/London'), 2025, 1, 6, 9);
  final event = KalenderEvent(
    start: start, end: start.add(const Duration(hours: 1)),
  );
  ```

- **Floating time** (no zone, common in `.ics`): decide which zone it should mean, usually the calendar's `location`, and build a `TZDateTime` there.

Then set the controller's `location` to the zone the calendar should display in. The [ics example](../examples/ics) shows this end to end.

### Now Callback

By default, the time indicator position and "today" header highlighting are derived from the calendar's `Location`. To resolve "now" differently from the calendar's `Location`, pass a `NowCallback`:

<!-- snippet: expression -->
```dart
MultiDayViewConfiguration.week(
  nowCallback: DateTime.now, // system local time
)
```

The callback's return value is used for:
- Positioning the time indicator on the calendar grid.
- Determining which day is "today" for header highlighting (`DayHeader`, `MonthDayHeader`, `ScheduleDate`).
- Evaluating `EmptyDayBehavior.showOnlyToday` in schedule views.
- Snapping to the time indicator while dragging or resizing an event (`KalenderSnapping.snapToTimeIndicator`).

Any `DateTime` subtype works, so the callback can return UTC or a `TZDateTime` in a
specific zone.

`nowCallback` is included in `==`, so store a closure rather than writing it inline.

When `nowCallback` is `null` (the default), the calendar reads the current time from the [clock](https://pub.dev/packages/clock) package and converts it with its `Location`. A test can fix that time with `withClock(Clock.fixed(...), () { ... })`, or with `fakeAsync` in a plain `test`. In a widget test the view configuration, the `KalenderController` and the pumps all go inside the `withClock` callback, since each reads the clock and a read outside it gets the test's own clock. A `nowCallback` replaces the clock for the uses listed above.

---

## Material types

kalender uses its own `KalenderTime` and `KalenderDateTimeRange`. `package:kalender/material.dart` converts to and from the `material_ui` `TimeOfDay` and `DateTimeRange`:

<!-- snippet: file -->
```dart
import 'package:kalender/material.dart';

Future<KalenderTime?> pickTime(BuildContext context, KalenderTime time) async {
  final picked = await showTimePicker(context: context, initialTime: time.toTimeOfDay());
  return picked?.toKalenderTime();
}
```
