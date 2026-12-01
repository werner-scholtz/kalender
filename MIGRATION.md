# Migration Guide

Each section covers one upgrade. Versions not listed below need no changes.

## Before you start: run `dart fix`

Kalender ships fixes for `dart fix`, so most renames are applied for you. Upgrade
the package first, then run it from your project root:

```bash
flutter pub upgrade kalender
dart fix --dry-run              # preview
dart fix --code=undefined_class,undefined_function,undefined_identifier,undefined_method,undefined_getter,undefined_named_parameter,undefined_extension_getter,missing_required_argument,invalid_override --apply
```

Those are the diagnostics kalender's own fixes attach to. Limit the run to these
codes. Without `--code`, `dart fix` also applies lint fixes such as `unused_import`
to code that does not compile yet, and can delete code you still need.

Fixes cover changes made in 0.28.0 and later, plus `CalendarEvent.copyWith` from
0.26.0. Upgrading from anything earlier is manual. Inside the covered range it
is safe to run across several versions at once.

0.27.0 is not covered.

What it does not do:

- Values it cannot rewrite safely, such as a `String` locale becoming a `Locale`.
- A replacement that is an expression rather than another member.
- The body of a method you override. The signature is rewritten and the body is
  not, so finish the edit where the compiler points.
- A parameter added to a method you override. The rename is applied and the new
  parameter is not, so the override still fails to compile.
- An extension member called without naming the extension, such as
  `context.calendarLocale`.
- A `const` call of a renamed class. `CalendarSnapping(...)` is rewritten and
  `const CalendarSnapping(...)` is not, because the analyzer reports a different
  diagnostic for it. Search for the old names once the fixes have run.
- A rename to a name a later version removed. `CalendarBody`, `CalendarHeader`,
  `defaultNewEventDuration` and the `internalVisibleRange:` parameter of the view
  controller constructors are left as they are. The section for the version that
  removed the new name says what replaces it.

The sections below cover what is left after the fixes have run.

| Upgrade | What changes |
| --- | --- |
| [v0.34.x → v0.35.0](#v034x--v0350) | Flutter 3.47 and `material_ui`. |
| [v0.33.x → v0.34.0](#v033x--v0340) | The members deprecated in 0.33.0 are removed. |
| [v0.32.x → v0.33.0](#v032x--v0330) | The controller holds the view configuration and location, views are `ViewParts`, the members deprecated in 0.32.0 are removed, the `ResizeHandleDetails` checks are getters, a configuration creates its view controller, the visible range, time of day and events are read-only on the controller, the visible range is never null, a view controller's location is final, the month body and multi-day header take their own configuration, and an event tile is one semantics node. |
| v0.31.x → v0.32.0 | No changes needed. |
| [v0.30.x → v0.31.0](#v030x--v0310) | The layout date types and their members are renamed to `Floating*`. |
| [v0.29.x → v0.30.0](#v029x--v0300) | The `Kalender*` renames and the replacements for `DateTimeRange` and `TimeOfDay`. |
| [v0.28.x → v0.29.0](#v028x--v0290) | `locale` takes a `Locale` and `GutterStyles` is removed. |
| [v0.27.x → v0.28.0](#v027x--v0280) | Two behavior changes, the `k` prefix on the `default*` constants, and several renames and removals. |
| [v0.26.x → v0.27.0](#v026x--v0270) | Every builder takes a `BuildContext`. |
| [v0.25.x → v0.26.0](#v025x--v0260) | The deprecated style fields are removed and `copyWith` becomes `copyWithData`. |
| [v0.24.x → v0.25.0](#v024x--v0250) | The deprecated `isMultiDayEvent` getter is removed. |
| [v0.23.x → v0.24.0](#v023x--v0240) | The timezone re-export, the deprecated string builders, the multi-day rule, and six smaller removals. |
| [v0.22.x → v0.23.0](#v022x--v0230) | String builders move off the style classes. |
| v0.19.x → v0.22.x | No changes needed. |
| [v0.18.x → v0.19.0](#v018x--v0190) | The timeline gutter width, view-transition controls, and the month day header's date type. |
| [v0.16.x → v0.17.0](#v016x--v0170) | Input mode replaces the mobile/desktop split. |
| [v0.15.x → v0.16.0](#v015x--v0160) | `CalendarEvent` is no longer generic and event ids become `String`. |

## v0.34.x → v0.35.0

Kalender's own fixes do not apply to this upgrade.

### Kalender is built on `material_ui`

Kalender requires Flutter 3.47 and Dart 3.13, and uses the
[`material_ui`](https://pub.dev/packages/material_ui) package in place of
`package:flutter/material.dart`. The two define separate classes with the same
names, so the calendar does not work in an app that still uses
`package:flutter/material.dart`. Where the app hands kalender a Material value,
such as `KalenderThemeData` in `ThemeData.extensions` or a `TimeOfDay`, it gets
a compile error. Where it does not, it compiles, and the calendar ignores the
app's theme and reports "No Material widget found" in the schedule view and the
overflow button. An app that stays on `package:flutter/material.dart` stays on
kalender 0.34.x.

`MultiDayOverlayStyle.cardTheme` and `MultiDayOverlayStyle.closeButtonStyle`
take the `material_ui` `CardThemeData` and `ButtonStyle`, so passing Flutter's
`CardThemeData` or `ButtonStyle` is a compile error as well.

The extensions in `package:kalender/material.dart`, such as `toTimeOfDay()` and
`toKalenderTime()`, convert the `material_ui` `DateTimeRange` and `TimeOfDay`.
Code that passes their results to a `package:flutter/material.dart` API, or
calls them on a value from one, is a compile error until its imports are
rewritten as below.

Migrate the app to `material_ui` with Flutter's fix, after adding the package:

```bash
flutter pub add material_ui
dart fix --apply --code=migrate_design_widgets
```

It rewrites the imports:

```dart
// Before
import 'package:flutter/material.dart';

// After
import 'package:material_ui/material_ui.dart';
```

Take the localization delegates from `material_ui`, and drop the
`flutter_localizations` import:

```dart
// Before
MaterialApp(
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
);

// After
MaterialApp(
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
);
```

A `MaterialUiCompatibilityBridge` added for kalender can be removed.
`KalenderThemeData` registers on the `material_ui` `ThemeData` as before:

```dart
ThemeData(
  extensions: const [KalenderThemeData(timeIndicatorStyle: TimeIndicatorStyle(lineColor: Color(0xFFE91E63)))],
);
```

### Kalender requires `intl` 0.20.3 or later within 0.20.x

Kalender 0.34.0 accepted `intl` from 0.19.0 up to, but not including, 0.23.0.
It now accepts `^0.20.3`, the range `flutter_localizations` requires in Flutter 3.47. An app
whose `intl` constraint allows no version in that range, such as `^0.19.0`, gets
a version solving error from `flutter pub get`.

```yaml
# Before
dependencies:
  intl: ^0.19.0

# After
dependencies:
  intl: ^0.20.3
```

## v0.33.x → v0.34.0

`dart fix` does not cover the removals below.

### The members deprecated in 0.33.0 are removed

| Removed | Use instead |
| --- | --- |
| `kDefaultToMonthly(old)`, `kDefaultToWeekly(old)`, `kDefaultToDaily(old)` and `kDefaultToSchedule(old)` | `old.snapshot().date` |
| `EventLayoutDelegate.findLongestChain` | No equivalent. `SideBySideLayoutDelegate.arrange` places the tiles, and its `SideBySidePlacement.columns` is the number of tiles running at once in a group, which is lower than the longest chain when tiles overlap one after another. |

## v0.32.x → v0.33.0

`dart fix` does not apply to this upgrade.

### The controller holds the view configuration and location

The compiler reports `viewConfiguration` and `location` as undefined on
`KalenderView`, and a missing required argument on `KalenderController()`.

```dart
// Before
final controller = KalenderController();

KalenderView(
  eventsController: eventsController,
  kalenderController: controller,
  viewConfiguration: configuration,
  location: location,
);

// After
final controller = KalenderController(viewConfiguration: configuration, location: location);

KalenderView(
  eventsController: eventsController,
  kalenderController: controller,
);
```

Switch the view or the location through the controller instead of rebuilding the
`KalenderView`:

```dart
// Before
setState(() => configuration = MultiDayViewConfiguration.singleDay());

// After
controller.viewConfiguration = MultiDayViewConfiguration.singleDay();
```

Set a configuration computed from `MediaQuery` or layout constraints in
`didChangeDependencies` or an event handler. Set during a build, the
controller's notification throws once a widget outside that build listens to the
controller. Delete calls to
`attach`, `detach`, `isAttached` and `isAttachedTo`, which are removed.
`viewController` is never null, so drop `?.` and `!` on it.

### Views are `ViewParts` on `KalenderView`

`KalenderBody`, `KalenderHeader` and `ScheduleHeader` are removed, and
`KalenderView` takes `views` in place of `header` and `body`. An app that passed
both without arguments deletes them.

```dart
// Before
KalenderView(
  eventsController: eventsController,
  kalenderController: controller,
  header: const KalenderHeader(),
  body: const KalenderBody(),
);

// After
KalenderView(eventsController: eventsController, kalenderController: controller);
```

Otherwise each view's arguments move to the header or body of its parts. An
`interaction` given to both halves moves to `KalenderView`.

```dart
// Before
KalenderView(
  eventsController: eventsController,
  kalenderController: controller,
  header: KalenderHeader(multiDayTileComponents: tiles),
  body: KalenderBody(
    multiDayBodyConfiguration: MultiDayBodyConfiguration(showMultiDayEvents: true),
    multiDayTileComponents: tiles,
    monthTileComponents: tiles,
    interaction: interaction,
  ),
);

// After
KalenderView(
  eventsController: eventsController,
  kalenderController: controller,
  interaction: interaction,
  views: [
    MultiDayViewParts(
      header: MultiDayHeader(tileComponents: tiles),
      body: MultiDayBody(
        configuration: MultiDayBodyConfiguration(showMultiDayEvents: true),
        tileComponents: tiles,
      ),
    ),
    MonthViewParts(body: MonthBody(tileComponents: tiles)),
    const ScheduleViewParts(),
  ],
);
```

| Before | After |
| --- | --- |
| `KalenderBody(multiDayBodyConfiguration:, multiDayTileComponents:, snapping:)` | `MultiDayViewParts(body: MultiDayBody(configuration:, tileComponents:, snapping:))` |
| `KalenderBody(monthBodyConfiguration:, monthTileComponents:)` | `MonthViewParts(body: MonthBody(configuration:, tileComponents:))` |
| `KalenderBody(scheduleBodyConfiguration:, scheduleTileComponents:)` | `ScheduleViewParts(body: ScheduleBody(configuration:, tileComponents:))` |
| `KalenderHeader(multiDayHeaderConfiguration:, multiDayTileComponents:)` | `MultiDayViewParts(header: MultiDayHeader(configuration:, tileComponents:))` |
| `KalenderBody(interaction:)` and `KalenderHeader(interaction:)` | `KalenderView(interaction:)`, or `interaction:` on one widget |
| `KalenderBody(callbacks:)` and `KalenderHeader(callbacks:)` | `callbacks:` on the widget |
| `ScheduleHeader()` | Nothing. The schedule has no header. |

A null `header` or `body` shows the built-in widget, and `SizedBox.shrink()`
shows none. An app that passed a body and no header passes `header: const
SizedBox.shrink()`. A header that wrapped `KalenderHeader`, such as a toolbar
above it, now wraps the built-in header in the parts of each view that shows it.
A widget that wrapped `KalenderBody` wraps the built-in body the same way.
Two views of one kind that need different widgets each get parts with the `name`
of their configuration.

A `KalenderBody(interaction:)` moved to `KalenderView` now also applies to the
multi-day header, which `KalenderHeader` did not take from the body.

### The members deprecated in 0.32.0 are removed

| Removed | Use instead |
| --- | --- |
| `ScheduleViewController.itemCount` | `itemCountForPage(currentPage)` |
| `ScheduleViewController.item(index)` | `indexItem(currentPage)[index]` |
| `ScheduleViewController.addItem(...)` | `addItemForPage(..., pageIndex: currentPage)` |
| `ScheduleViewController.clear()` | `clearPage(currentPage)` |
| `ScheduleViewController.initialScrollIndex(date)` | `closestIndex(date)` |
| `EventLayoutDelegate.calculateHeight` and `calculateDistanceFromStart` | `calculateVerticalLayoutData` |
| `DefaultEventStore.dateIds` | Nothing. It was never populated. |
| `kDefaultNewEventDuration` | Nothing. A created event is as long as the drag that created it. |
| The `events`, `tileHeight`, `getMultiDayEventLayoutRenderBox` and `overlayTileBuilder` arguments of `MultiDayOverlayPortal` | Delete them. The calendar builds the overlay. |
| The `getMultiDayEventLayoutRenderBox` and `overlayTileBuilder` parameters of a `MultiDayOverlayPortalBuilder` | Delete them from the builder's parameter list. |

### The `ResizeHandleDetails` checks are getters

`continuesBefore`, `continuesAfter`, `showStart` and `showEnd` are getters and
read the location the details carry.

```dart
// Before
if (details.showStart()) ...

// After
if (details.showStart) ...
```

### A configuration creates its view controller

A class that extends `ViewConfiguration` directly implements
`createViewController`, building the view controller from `resolveDate` and the
controller's location. The view controllers take one `initial` snapshot in place
of three parameters, and create their own visible range and visible events. A
class that extends `ViewController` passes its first visible range to `super` as
`initialVisibleRange` in place of a `floatingVisibleRange` notifier, and no
longer overrides `visibleEvents`. Its `dispose` override calls
`super.dispose()`.

```dart
// Before
MultiDayViewController(
  viewConfiguration: configuration,
  floatingVisibleRange: range,
  visibleEvents: events,
  initialDate: date,
  initialTimeOfDayOverride: time,
  initialHeightPerMinute: zoom,
);

// After
MultiDayViewController(
  viewConfiguration: configuration,
  initial: ViewSnapshot(date: date, timeOfDay: time, heightPerMinute: zoom),
);
```

```dart
// Before
class MyViewController extends ViewController {
  MyViewController({required super.floatingVisibleRange, super.location});
}

// After
class MyViewConfiguration extends ViewConfiguration {
  // ...

  @override
  MyViewController createViewController(KalenderController controller, ViewTransitionContext? transition) {
    final date = resolveDate(controller.location, transition);
    return MyViewController(
      viewConfiguration: this,
      initialVisibleRange: pageIndexCalculator.rangeFromDate(date, controller.location),
      location: controller.location,
    );
  }
}

class MyViewController extends ViewController {
  MyViewController({required this.viewConfiguration, required super.initialVisibleRange, super.location});

  @override
  final MyViewConfiguration viewConfiguration;

  // ...

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }
}
```

Replace a call to `kDefaultToMonthly`, `kDefaultToWeekly`, `kDefaultToDaily` or
`kDefaultToSchedule` with `old.snapshot().date`.

### The controller's visible range, time of day and events are read-only

`KalenderController.floatingVisibleRange`, `visibleDateTimeRange`,
`visibleTimeOfDay` and `visibleEvents` are `ValueListenable`s that follow
`viewController`. Read them as before. A write to the visible events
goes to the view controller's own notifier. The visible range and time of day
move with navigation, such as `jumpToDate` and `animateToDateTime`.

```dart
// Before
kalenderController.visibleEvents.value = events;
kalenderController.visibleDateTimeRange.value = range;

// After
kalenderController.viewController.visibleEvents.value = events;
kalenderController.jumpToDate(range.start);
```

A `timeline` builder receives the visible range as a `ValueListenable`, and
`TimeLine` takes one.

```dart
// Before
Widget timeline(
  BuildContext context,
  double heightPerMinute,
  KalenderTimeRange timeOfDayRange,
  ValueNotifier<KalenderEvent?> eventBeingDragged,
  ValueNotifier<KalenderDateTimeRange?> visibleDateTimeRange,
) => MyTimeline(visibleDateTimeRange: visibleDateTimeRange);

// After
Widget timeline(
  BuildContext context,
  double heightPerMinute,
  KalenderTimeRange timeOfDayRange,
  ValueNotifier<KalenderEvent?> eventBeingDragged,
  ValueListenable<KalenderDateTimeRange> visibleDateTimeRange,
) => MyTimeline(visibleDateTimeRange: visibleDateTimeRange);
```

### The visible range is never null

`ViewController.floatingVisibleRange`, `KalenderController.floatingVisibleRange`
and `visibleDateTimeRange` always hold a range, from the moment the controller is
created. Remove the null checks, `!` and `?.` on their values.

```dart
// Before
ValueListenableBuilder(
  valueListenable: kalenderController.visibleDateTimeRange,
  builder: (context, range, child) {
    if (range == null) return const SizedBox.shrink();
    return Text('${range.start}');
  },
);

// After
ValueListenableBuilder(
  valueListenable: kalenderController.visibleDateTimeRange,
  builder: (context, range, child) => Text('${range.start}'),
);
```

### A view controller's location is final

Set the location on the controller. `ViewController.location` is final, and a
change on `KalenderController` creates a view controller in the new location.

```dart
// Before
kalenderController.viewController!.location = location;

// After
kalenderController.location = location;
```

### The month body and multi-day header take their own configuration

`MonthBody.configuration` takes a `MonthBodyConfiguration` and
`MultiDayHeader.configuration` a `MultiDayHeaderConfiguration`. Pass the class
that matches the widget.

```dart
// Before
MonthBody(configuration: MultiDayHeaderConfiguration(tileHeight: 20))

// After
MonthBody(configuration: MonthBodyConfiguration(tileHeight: 20))
```

### An event tile is one semantics node

A tile merges the widgets inside it into one semantics node. A button or other
control inside a custom tile then has no node of its own. Keep those apart with
`mergeSemantics: false`.

```dart
// Before
TileComponents(tileBuilder: buildTileWithButtons)

// After
TileComponents(tileBuilder: buildTileWithButtons, mergeSemantics: false)
```

## v0.30.x → v0.31.0

### The two layout date types are renamed

`InternalDateTime` is now `FloatingDateTime`, `InternalDateTimeRange` is now
`FloatingDateTimeRange`, and `KalenderTime.toInternalDateTime` is now
`toFloatingDateTime`. `dart fix --apply` performs all three renames.

```dart
// Before
InternalDateTimeRange rangeFor(InternalDateTime date) => date.dayRange;

// After
FloatingDateTimeRange rangeFor(FloatingDateTime date) => date.dayRange;
```

### The members carrying those types are renamed

`dart fix --apply` rewrites every use, including the method and parameter names
in an override.

| Before | After |
| --- | --- |
| `KalenderEvent.internalStart` | `floatingStart` |
| `KalenderEvent.internalEnd` | `floatingEnd` |
| `KalenderEvent.internalRange` | `floatingRange` |
| `KalenderController.internalDateTimeRange` | `floatingVisibleRange` |
| `ViewController.internalVisibleRange` | `floatingVisibleRange` |
| `ScheduleViewController.highlightedDateTimeRange` | `highlightedRange` |
| `EventsController.eventsFromDateTimeRange` | `eventsInRange` |
| `EventStore.eventIdsFromDateTimeRange` | `eventIdsInRange` |
| `PageIndexCalculator.dateTimeRangeFromIndex` | `rangeFromIndex` |
| `PageIndexCalculator.dateTimeRangeFromDate` | `rangeFromDate` |
| `PageIndexCalculator.internalRange` | `floatingRange` |
| `EventTileUtils.internalTileRange` | `floatingTileRange` |
| `DragTargetUtilities.calculateDateTimeRangeFromStart` | `calculateRangeFromStart` |
| `DragTargetUtilities.calculateDateTimeRangeFromEnd` | `calculateRangeFromEnd` |
| `FloatingDateTimeRange.dateTimeRangeOnDate` | `rangeOnDate` |
| `ResizeHandleDetails.dateTimeRange` | `range` |
| `ResizeHandleDetails(dateTimeRange:)` | `range:` |
| `MultiDayLayoutFrame.dateTimeRange` | `range` |
| `ScheduleTileHighlight.dateTimeRange` | `range` |
| `MultiDayLayout.dateTimeRange` | `range` |
| `SchedulePositionList.dateTimeRange` | `range` |
| `MultiDayLayoutStrategy.generateFrame(visibleDateTimeRange:)` | `visibleRange:` |
| `defaultMultiDayFrameGenerator(visibleDateTimeRange:)` | `visibleRange:` |
| `MultiDayEventOverlayTile(dateTimeRange:)` | `floatingRange:` |
| `MonthWeek.internalRange` | `floatingRange` |
| `MonthWeek(internalRange:)` | `floatingRange:` |
| `ViewController(internalVisibleRange:)` and its subclasses | `floatingVisibleRange:` |
| `MonthViewConfiguration.copyWith(selectedDate:)` | `initialDateTime:` |

`KalenderEvent.dateTimeRange`, `KalenderController.visibleDateTimeRange` and the
`onPageChanged` callback keep their names.

A view controller subclass that declares `super.internalVisibleRange` in its
constructor renames it to `super.floatingVisibleRange` manually. The analyzer
reports it as an undefined parameter.

```dart
// Before
MyViewController({required super.internalVisibleRange});

// After
MyViewController({required super.floatingVisibleRange});
```

### The body of a `MultiDayLayoutStrategy.generateFrame` override

`dart fix` renames the parameter in your override's signature, not where the body
uses it. Rename those uses manually. The analyzer reports each one as an undefined
name.

```dart
// Before
@override
MultiDayLayoutFrame generateFrame({
  required InternalDateTimeRange visibleDateTimeRange,
  required List<KalenderEvent> events,
  required TextDirection textDirection,
  required Location? location,
  required MultiDayLayoutFrameCache? cache,
}) {
  return defaultMultiDayFrameGenerator(
    visibleDateTimeRange: visibleDateTimeRange,
    events: events,
    textDirection: textDirection,
    location: location,
    cache: cache,
  );
}

// After
@override
MultiDayLayoutFrame generateFrame({
  required FloatingDateTimeRange visibleRange,
  required List<KalenderEvent> events,
  required TextDirection textDirection,
  required Location? location,
  required MultiDayLayoutFrameCache? cache,
}) {
  return defaultMultiDayFrameGenerator(
    visibleRange: visibleRange,
    events: events,
    textDirection: textDirection,
    location: location,
    cache: cache,
  );
}
```

### `BuildContext.calendarLocale` is removed

`dart fix` renames `KalenderLocale(context).calendarLocale`. Change
`context.calendarLocale` manually.

```dart
// Before
Locale? locale = context.calendarLocale;

// After
Locale? locale = context.kalenderLocale;
```

### `initialDateTime` only applies when the calendar is first built

A view switch no longer returns to the incoming configuration's
`initialDateTime`. To force a date when switching to a view, return it from a
`dateResolver`. A `dateResolver` also runs when the location changes, which
`transition.locationChanged` reports. Return `kCarryFocusDate` then to keep the
date on screen:

```dart
// Before
MultiDayViewConfiguration.singleDay(initialDateTime: DateTime(2025, 1, 1))

// After
MultiDayViewConfiguration.singleDay(
  initialDateTime: DateTime(2025, 1, 1),
  dateResolver: (transition) => transition.locationChanged
      ? kCarryFocusDate(transition)
      : FloatingDateTime.fromDateTime(DateTime(2025, 1, 1)),
)
```

Rebuilding with a different `initialDateTime` no longer moves a built calendar.
Use the controller:

```dart
// Before
setState(() => config = MultiDayViewConfiguration.week(initialDateTime: date));

// After
kalenderController.jumpToDate(date);
```

### The value types are `final` classes

`KalenderDateTimeRange`, `KalenderTime`, `KalenderTimeRange`, `FloatingDateTime`
and `FloatingDateTimeRange` can no longer be extended or implemented. Hold a
value instead. There is nothing for `dart fix` to rename.

```dart
// Before
class WorkingHours extends KalenderTimeRange {
  WorkingHours() : super(start: const KalenderTime(hour: 9, minute: 0), end: const KalenderTime(hour: 17, minute: 0));
}

// After
final workingHours = KalenderTimeRange(
  start: const KalenderTime(hour: 9, minute: 0),
  end: const KalenderTime(hour: 17, minute: 0),
);
```

## v0.29.x → v0.30.0

### The `Calendar*` types are renamed to `Kalender*`

`dart fix` applies all of these.

| Before | After |
| --- | --- |
| `CalendarBody` | `KalenderBody` |
| `CalendarCallbacks` | `KalenderCallbacks` |
| `CalendarComponents` | `KalenderComponents` |
| `CalendarController` | `KalenderController` |
| `CalendarEvent` | `KalenderEvent` |
| `CalendarHeader` | `KalenderHeader` |
| `CalendarInteraction` | `KalenderInteraction` |
| `CalendarSnapping` | `KalenderSnapping` |

The `CalendarLocale` extension on `BuildContext` is `KalenderLocale` now.

### The members that named the controller follow their type

`dart fix` applies all four.

| Before | After |
| --- | --- |
| `KalenderView(calendarController: ...)` | `KalenderView(kalenderController: ...)` |
| `KalenderScope.calendarControllerOf` | `KalenderScope.kalenderControllerOf` |
| `KalenderScope.maybeCalendarControllerOf` | `KalenderScope.maybeKalenderControllerOf` |
| `ViewController.visibleDateTimeRange` | `ViewController.internalVisibleRange` |

`ViewController`'s changes type as well as name. `KalenderController.visibleDateTimeRange`
is a `KalenderDateTimeRange` and `ViewController`'s is an `InternalDateTimeRange`, so
check which one a call site holds.

`MultiDayRule.calendarDays` is unchanged.

### `context.calendarLocale` is `context.kalenderLocale`

`dart fix` does not apply this one. Removed in 0.31.0.

```dart
// Before
final locale = context.calendarLocale;

// After
final locale = context.kalenderLocale;
```

### `CalendarView` and `CalendarViewState` are removed

`dart fix` renames them to `KalenderView` and `KalenderViewState`.

### `KalenderDateTimeRange` replaces Material's `DateTimeRange`

`dart fix` cannot do this one. A project-wide replace of `DateTimeRange(` with
`KalenderDateTimeRange(` covers it, plus the annotations.

```dart
// Before
MultiDayViewConfiguration.week(displayRange: DateTimeRange(start: start, end: end))

// After
MultiDayViewConfiguration.week(displayRange: KalenderDateTimeRange(start: start, end: end))
```

It carries the same members as the type it replaces: `start`, `end`, `duration`,
`==` and `hashCode`.

The same substitution applies to the `tileRange` a tile builder receives,
`EmptyItemBuilder`, `MonthItemBuilder`, `OnPageChanged`,
`KalenderController.visibleDateTimeRange` and `ViewConfiguration.dateTimeRange`.

A range handed back by a Material API is converted rather than rewritten.
`package:kalender/material.dart` carries `toKalenderDateTimeRange` for that
direction, and `toDateTimeRange` for the other:

```dart
import 'package:kalender/material.dart';

final picked = await showDateRangePicker(context: context, firstDate: first, lastDate: last);
final range = picked?.toKalenderDateTimeRange();
```

### `InternalDateTimeRange` is its own class

It now carries `start`, `end`, `duration`, `==` and `hashCode` itself, and behaves
as before.

Two of its members change type. `forLocation` returns a `KalenderDateTimeRange`,
and `fromDateTimeRange` takes one. `overlaps` takes an `InternalDateTimeRange`,
which is what every call already passed.

An `InternalDateTimeRange` is no longer a `DateTimeRange`, so passing one where a
wall-clock range is expected needs `forLocation`:

```dart
// Before
MultiDayViewConfiguration.week(displayRange: someInternalRange)

// After
MultiDayViewConfiguration.week(displayRange: someInternalRange.forLocation(location: location))
```

### `KalenderTime` replaces Material's `TimeOfDay`

`dart fix` cannot do this one.

```dart
// Before
MultiDayViewConfiguration.week(initialTimeOfDay: const TimeOfDay(hour: 7, minute: 0))

// After
MultiDayViewConfiguration.week(initialTimeOfDay: const KalenderTime(hour: 7, minute: 0))
```

It carries `hour`, `minute`, `fromDateTime`, `now`, `replacing`, `hoursPerDay`,
`minutesPerHour`, `isBefore`, `isAfter`, `isAtSameTimeAs` and `compareTo`.

`format` is replaced by `DateTimeExtensions.timeLocalized`. `period`, `hourOfPeriod`
and `periodOffset` are gone. Compare `hour` against 12.

Calls into Material's own API still take Material's type, so convert at that
boundary. `package:kalender/material.dart` carries the conversions both ways, for
the time and the range:

```dart
import 'package:kalender/material.dart';

final picked = await showTimePicker(context: context, initialTime: time.toTimeOfDay());
final time = picked?.toKalenderTime();
```

### `TimeOfDayRange` is renamed to `KalenderTimeRange`

`dart fix` applies this one. It holds `KalenderTime` values now, and nothing else
about it changes.

```dart
// Before
TimeOfDayRange(start: TimeOfDay(hour: 8, minute: 0), end: TimeOfDay(hour: 18, minute: 0))

// After
KalenderTimeRange(start: KalenderTime(hour: 8, minute: 0), end: KalenderTime(hour: 18, minute: 0))
```

### `TimeOfDayStringBuilder` is renamed to `KalenderTimeStringBuilder`

`dart fix` applies this one. It is the type of
`MultiDayBodyComponents.timelineStringBuilder`, which keeps its name, and it takes
a `KalenderTime` now.

### `TimeOfDayExtension` is removed

`toInternalDateTime` and `toDateTime` are methods on `KalenderTime`, so a call on
a value that came from kalender is unchanged and only the type differs.

A call on a Material `TimeOfDay` of your own has no replacement, since the
extension that carried it is gone. Convert first:

```dart
// Before
final dateTime = timeOfDay.toDateTime(date);

// After, with package:kalender/material.dart imported
final dateTime = timeOfDay.toKalenderTime().toDateTime(date);
```

### `CalendarEvent` takes `start` and `end`

`dart fix` applies this at every call site, deriving the two arguments from the
range you were passing.

```dart
// Before
CalendarEvent(dateTimeRange: range)

// After
KalenderEvent(start: range.start, end: range.end)
```

The fix copies the argument into both parameters. Where the argument is an
expression rather than a variable, that expression appears twice and is evaluated
twice, so rewrite those call sites manually.

`dateTimeRange` survives as a getter, so `event.dateTimeRange` still returns a
`KalenderDateTimeRange`. `event.start` and `event.end` are usually what you want.

**Every subclass changes manually.** `copyWithData` carries `@mustBeOverridden`, and
a fix rewrites call sites rather than the declarations in your own code, so the
compiler points at each one:

```dart
// Before
class Event extends CalendarEvent {
  Event({super.id, required super.dateTimeRange, required this.title});
  final String title;

  @override
  Event copyWithData({required KalenderDateTimeRange dateTimeRange}) {
    return Event(dateTimeRange: dateTimeRange, title: title);
  }
}

// After
class Event extends KalenderEvent {
  Event({super.id, required super.start, required super.end, required this.title});
  final String title;

  @override
  Event copyWithData({required DateTime start, required DateTime end}) {
    return Event(start: start, end: end, title: title);
  }
}
```

`withDateTimeRange` is unchanged and still takes a `KalenderDateTimeRange`. It is
`@nonVirtual`, so it is called rather than overridden, and every caller already
holds a whole range.

### `PageIndexCalculator` takes `start` and `end`

`dart fix` applies this at every call site.

```dart
// Before
DayIndexCalculator(dateTimeRange: range)

// After
DayIndexCalculator(start: range.start, end: range.end)
```

The factories on `PageIndexCalculator` still take a range, so
`PageIndexCalculator.week(range, firstDayOfWeek)` is unchanged.
`MonthIndexCalculator.fromRange(range, firstDayOfWeek)` is the equivalent for the
month view.

A file constructing two or more subclasses directly stops `dart fix` with an
analysis server error. The run then applies nothing, in that file or any other, and
does not exit on its own. Change those call sites manually, or run `dart fix` over
one file at a time. Constructing one subclass per file is unaffected, and so is any
number of events.

### The schedule view converts what it reports

`onPageChanged`, `monthItemBuilder` and `emptyItemBuilder` now report ranges in the
calendar's location. Code reading those ranges against a `location` sees values
shifted by that location's offset from what it saw before.

## v0.28.x → v0.29.0

### `CalendarView` is renamed to `KalenderView`

Nothing breaks yet. `CalendarView` is a typedef to `KalenderView`, so it keeps
compiling and keeps building the same widget, and it is removed in 0.30.0.

```dart
// Before
CalendarView(...)

// After
KalenderView(...)
```

`CalendarViewState` becomes `KalenderViewState` the same way.

### `locale` takes a `Locale`

`KalenderView.locale` is a `Locale` now, along with `KalenderScope.localeOf`,
`BuildContext.calendarLocale` and the four localized methods on
`DateTimeExtensions`.

```dart
// Before
KalenderView(locale: 'af_ZA', ...)

// After
KalenderView(locale: const Locale('af', 'ZA'), ...)
```

`Localizations.localeOf(context)` gives you the app's locale if the calendar
should follow it.

intl takes a string, so a string builder reading the calendar's locale passes
`toLanguageTag()`:

```dart
// Before
dayHeaderStringBuilder: (context, date) => DateFormat.E(context.calendarLocale).format(date),

// After
dayHeaderStringBuilder: (context, date) => DateFormat.E(context.calendarLocale?.toLanguageTag()).format(date),
```

### The gutters share a width, not a style

`GutterStyles` and `GutterStyles.timelineStyleOf` are removed. Every style,
including `timelineStyle` and `weekNumberStyle`, resolves from the nearest
`KalenderTheme` like all the others:

```dart
// Before
final style = GutterStyles.timelineStyleOf(context);

// After
final style = KalenderTheme.of(context).timelineStyle ?? const TimelineStyle();
```

A scoped `KalenderTheme` no longer resizes a gutter. Set the width:

```dart
CalendarComponents(
  multiDayComponents: MultiDayComponents(
    bodyComponents: MultiDayBodyComponents(
      timelineWidth: (context, range) => 72,
    ),
  ),
  monthComponents: MonthComponents(
    bodyComponents: MonthBodyComponents(
      weekNumberWidth: (context) => 72,
    ),
  ),
)
```

### The month week number column has a fixed width

It is `kDefaultWeekNumberWidth`, 56.

A custom `weekNumberBuilder` wider than that needs `weekNumberWidth` set, where
it was measured for you before. Setting `WeekNumberStyle.buttonSize` still widens
the column, since `defaultWeekNumberWidth` reads it.

## v0.27.x → v0.28.0

### The free scroll band stops one day earlier

Nothing stops compiling. A free scroll calendar whose range ends at midnight loses
its last column. The default range ends at midnight. Extend the range by a day if
you relied on it.

### A schedule drop keeps the event's time of day

Nothing stops compiling. An event dropped in the schedule view keeps its time of
day on the target day.

The event handed to `onEventChanged` changes accordingly. Reset the time
yourself if you were relying on the old result:

```dart
CalendarCallbacks(
  onEventChanged: (original, updated) {
    final start = DateTime(updated.start.year, updated.start.month, updated.start.day);
    return save(updated.withDateTimeRange(DateTimeRange(start: start, end: start.add(updated.duration))));
  },
);
```

### `FreeScrollFunctions` is removed

`PageIndexCalculator.freeScroll` returns a `DayIndexCalculator` now, so only code
that names the removed type changes.

```dart
// Before
if (config.pageIndexCalculator is FreeScrollFunctions) { ... }

// After. This no longer tells a free scroll view from a single day one, since
// both use the same calculator. Read `MultiDayViewConfiguration.type` for that.
if (config.pageIndexCalculator is DayIndexCalculator) { ... }
```

### `CreateEventGesture` is now `EventInteractionGesture`

The `createEventGesture` and `modifyEventGesture` fields on `CalendarInteraction`
keep their names, so only the type changes.

```dart
// Before
CalendarInteraction(
  createEventGesture: CreateEventGesture.tap,
  modifyEventGesture: CreateEventGesture.longPress,
);

// After
CalendarInteraction(
  createEventGesture: EventInteractionGesture.tap,
  modifyEventGesture: EventInteractionGesture.longPress,
);
```

`dart fix` applies this, to the type and to each value.

### The tap callbacks drop their `RenderBox`

```dart
// Before
typedef OnEventTapped = void Function(CalendarEvent event, RenderBox renderBox);
typedef OnEventTappedWithDetail = void Function(CalendarEvent event, RenderBox renderBox, TapDetail detail);

// After
typedef OnEventTapped = void Function(CalendarEvent event);
typedef OnEventTappedWithDetail = void Function(CalendarEvent event, TapDetail detail);
```

Four fields on `CalendarCallbacks` use them. Drop the parameter where you ignored
it:

```dart
// Before
CalendarCallbacks(
  onEventTapped: (event, renderBox) => select(event),
  onEventSecondaryTapped: (event, renderBox) => showMenu(event),
);

// After
CalendarCallbacks(
  onEventTapped: (event) => select(event),
  onEventSecondaryTapped: (event) => showMenu(event),
);
```

If you used the box, move to the detail callback and read it from there:

```dart
// Before
CalendarCallbacks(
  onEventTapped: (event, renderBox) => showOverlay(event, renderBox),
);

// After
CalendarCallbacks(
  onEventTappedWithDetail: (event, detail) => showOverlay(event, detail.renderBox),
);
```

### `OnTappedWithDetails` and `OnLongPressedWithDetails` lose the plural

Rename the typedef where you name it. The fields that use it already had the
singular name and do not change.

```dart
// Before
OnTappedWithDetails onTapped = (details) { ... };
OnLongPressedWithDetails onLongPressed = (details) { ... };

// After
OnTappedWithDetail onTapped = (detail) { ... };
OnLongPressedWithDetail onLongPressed = (detail) { ... };
```

`OnWillAcceptWithDetailsVertical` and `OnWillAcceptWithDetailsHorizontal` keep
the plural, since they carry a `DragTargetDetails`.

`dart fix` applies both renames.

### The `default*` constants take a `k` prefix

Twelve public top-level constants are renamed, which `dart fix` applies. Four
already carried the prefix and are unchanged, and the `default*` top-level
functions keep their names.

| Before | After |
| --- | --- |
| `defaultTileHeight` | `kDefaultTileHeight` |
| `defaultNewEventDuration` | `kDefaultNewEventDuration` |
| `defaultShowMultiDayEvents` | `kDefaultShowMultiDayEvents` |
| `defaultEventLayoutStrategy` | `kDefaultEventLayoutStrategy` |
| `defaultMultiDayLayoutStrategy` | `kDefaultMultiDayLayoutStrategy` |
| `defaultFirstDayOfWeek` | `kDefaultFirstDayOfWeek` |
| `defaultShowEventTiles` | `kDefaultShowEventTiles` |
| `defaultInitialTimeOfDay` | `kDefaultInitialTimeOfDay` |
| `defaultHeightPerMinute` | `kDefaultHeightPerMinute` |
| `defaultHorizontalPadding` | `kDefaultHorizontalPadding` |
| `defaultMultiDayRule` | `kDefaultMultiDayRule` |
| `defaultSnapStrategy` | `kDefaultSnapStrategy` |

```dart
// Before
MultiDayViewConfiguration.week(initialHeightPerMinute: defaultHeightPerMinute);

// After
MultiDayViewConfiguration.week(initialHeightPerMinute: kDefaultHeightPerMinute);
```

The `static const default*` members on `CalendarInteraction` and
`CalendarSnapping` are unchanged.

### `WeekNumberStyle.visualDensity` becomes `buttonSize`

Give the size you want instead of a density:

```dart
// Before
WeekNumberStyle(visualDensity: VisualDensity.comfortable);

// After
WeekNumberStyle(buttonSize: Size(48, 48));
```

A calendar that never set it renders the same. The button keeps its natural size
when `buttonSize` is null, and the widget applies `VisualDensity.compact` itself,
which is what the default theme set.

## v0.26.x → v0.27.0

### `TimeOfDayRange.isAllDay` is removed

Deprecated in 0.26.0, which named this release. The getter reports whether the
range runs from 00:00 to 23:59, and it was renamed so `isAllDay` could describe
an event instead.

```dart
// Before
if (timeOfDayRange.isAllDay) { ... }

// After
if (timeOfDayRange.coversWholeDay) { ... }
```

`TimeOfDayRange.allDay()` is a different member and is unaffected.

### Every builder takes a `BuildContext`

Each builder gained a context as its first argument. The fifteen that carried a
style lost it, and resolve one from the context instead.

| Before | After |
| --- | --- |
| `hourLines: (heightPerMinute, range, style, timelineStyle) =>` | `hourLines: (context, heightPerMinute, range) =>` |
| `timeline: (heightPerMinute, range, style, dragged, visible) =>` | `timeline: (context, heightPerMinute, range, dragged, visible) =>` |
| `timelineWidth: (context, range, style) =>` | `timelineWidth: (context, range) =>` |
| `daySeparator: (style) =>` | `daySeparator: (context) =>` |
| `timeIndicator: (range, heightPerMinute, style, location) =>` | `timeIndicator: (context, range, heightPerMinute, location) =>` |
| `dayHeaderBuilder: (date, style) =>` | `dayHeaderBuilder: (context, date) =>` |
| `weekNumberBuilder: (range, style) =>` | `weekNumberBuilder: (context, range) =>` |
| `weekDayHeaderBuilder: (date, style) =>` | `weekDayHeaderBuilder: (context, date) =>` |
| `monthDayHeaderBuilder: (date, style) =>` | `monthDayHeaderBuilder: (context, date) =>` |
| `monthGridBuilder: (style, numberOfRows) =>` | `monthGridBuilder: (context, numberOfRows) =>` |
| `monthDayCellBuilder: (details) =>` | `monthDayCellBuilder: (context, details) =>` |
| `leadingDateBuilder: (date, style) =>` | `leadingDateBuilder: (context, date) =>` |
| `scheduleTileHighlightBuilder: (date, range, style, child) =>` | `scheduleTileHighlightBuilder: (context, date, range, child) =>` |
| `emptyItemBuilder: (tileRange) =>` | `emptyItemBuilder: (context, tileRange) =>` |
| `monthItemBuilder: (monthRange) =>` | `monthItemBuilder: (context, monthRange) =>` |
| `multiDayPortalOverlayButtonBuilder: (controller, rows, style) =>` | `multiDayPortalOverlayButtonBuilder: (context, controller, rows) =>` |
| `tileBuilder: (event, tileRange) =>` | `tileBuilder: (context, event, tileRange) =>` |
| `overlayTileBuilder: (event, tileRange) =>` | `overlayTileBuilder: (context, event, tileRange) =>` |
| `tileWhenDraggingBuilder: (event) =>` | `tileWhenDraggingBuilder: (context, event) =>` |
| `feedbackTileBuilder: (event, size) =>` | `feedbackTileBuilder: (context, event, size) =>` |
| `dropTargetTile: (event) =>` | `dropTargetTile: (context, event) =>` |
| `leftTriggerBuilder: (pageWidth) =>` | `leftTriggerBuilder: (context, pageWidth) =>` |
| `topTriggerBuilder: (viewPortHeight) =>` | `topTriggerBuilder: (context, viewPortHeight) =>` |

A builder that read the style it was passed reads it from the context instead:

```dart
// Before
daySeparator: (style) => ColoredBox(color: style?.color ?? Colors.grey),

// After
daySeparator: (context) {
  final style = KalenderTheme.of(context).daySeparatorStyle;
  return ColoredBox(color: style?.color ?? Colors.grey);
},
```

A builder written as a named function or a static takes the context the same way:

```dart
// Before
static EventTile builder(CalendarEvent event, DateTimeRange tileRange) => EventTile(event: event);

// After
static EventTile builder(BuildContext context, CalendarEvent event, DateTimeRange tileRange) =>
    EventTile(event: event);
```

The package's own `defaultTileBuilder`, `defaultTileWhenDraggingBuilder`,
`defaultFeedbackTileBuilder` and `defaultDropTargetBuilder` gained the context
the same way. Passing one as a tear-off needs no change. Calling one inside a
builder of your own means passing the context along.

A builder passed as a constructor tear-off no longer matches, since a constructor
cannot take a parameter it does not use. Make it a static function that ignores
the context:

```dart
// Before
tileBuilder: MyTile.new,

// After
static Widget build(BuildContext context, KalenderEvent event, DateTimeRange tileRange) =>
    MyTile(event: event, tileRange: tileRange);
```

Four cases need more than the signature change.

#### The timeline resolves from `GutterStyles`, not the theme

Its style decides the gutter width, which the body, the header and the drag
overlay all measure from. A theme scoped inside the calendar cannot move it.

```dart
timelineWidth: (context, range) => GutterStyles.timelineStyleOf(context).width ?? 56,
```

`GutterStyles` is removed in 0.29.0. Resolve with `KalenderTheme.of(context)`
instead.

`defaultTimelineWidth` resolves the style the same way, so it no longer takes
one. A builder that measured the default and adjusted it drops the argument:

```dart
// Before
timelineWidth: (context, range, style) => defaultTimelineWidth(context, range, style) + 8,

// After
timelineWidth: (context, range) => defaultTimelineWidth(context, range) + 8,
```

#### The month week number keeps its top alignment

The gutter publishes the style it measures with to the scope it draws in, so
`KalenderTheme.of(context).weekNumberStyle` returns the month's value there and
the calendar-wide value everywhere else.

```dart
// Before
weekNumberBuilder: (range, style) => Align(
  alignment: style?.alignment ?? Alignment.center,
  child: Text(weekNumberOf(range)),
),

// After
weekNumberBuilder: (context, range) {
  final style = KalenderTheme.of(context).weekNumberStyle;
  return Align(
    alignment: style?.alignment ?? Alignment.center,
    child: Text(weekNumberOf(range)),
  );
},
```

#### The two overlay builders take the context positionally

They take all their other arguments by name, so the context goes in front of
them:

```dart
// Before
multiDayOverlayBuilder: ({required date, required events, ..., required style}) => MyOverlay(style: style),

// After
multiDayOverlayBuilder: (context, {required date, required events, ...}) {
  final style = KalenderTheme.of(context).multiDayOverlayStyle;
  return MyOverlay(style: style);
},
```

`MultiDayOverlayPortalBuilder` loses its `overlayStyles` parameter the same way.
`OverlayStyles` is removed with it: once no signature named it, the class could
not answer anything. Read `multiDayOverlayStyle` and
`multiDayPortalOverlayButtonStyle` off `KalenderTheme.of(context)` instead.

The overlay is built into an `Overlay` rather than below the calendar.
`KalenderTheme` is an `InheritedTheme`, so `KalenderTheme.of` still reaches it
from the overlay builder's context.

#### `ResizeHandlePositioner` returns a plain `Widget`

It was the only builder that made you subclass an abstract class. `ResizeHandles`
is removed and its six values and nine helpers move to `ResizeHandleDetails`,
which the positioner receives. Return any widget you like.

```dart
// Before
resizeHandlePositioner: (event, interaction, tileComponents, dateTimeRange, size, axis, isImprecise) =>
    MyHandles(
      event: event,
      interaction: interaction,
      tileComponents: tileComponents,
      dateTimeRange: dateTimeRange,
      size: size,
      axis: axis,
      isImprecise: isImprecise,
    ),

class MyHandles extends ResizeHandles {
  const MyHandles({
    required super.event,
    required super.interaction,
    required super.tileComponents,
    required super.dateTimeRange,
    required super.size,
    required super.axis,
    required super.isImprecise,
  });

  @override
  Widget build(BuildContext context) => resizeHandle(axis);
}

// After
resizeHandlePositioner: (context, details) => details.resizeHandle(context),
```

`showStart`, `showEnd`, `continuesBefore`, `continuesAfter`, `isVertical`,
`eventInteraction`, `startResizeDetector` and `endResizeDetector` are unchanged
and are read off `details`. `resizeHandle` takes the context and resolves the
handle widgets from it, where it read them off a `tileComponents` field before,
so the axis is now optional and defaults to the one being resized.

The two key factories move to `ResizeDetector`, the widget they key, which
reaches any test that looks one up. The key strings change with them: both named
`DayEventTile` whatever the tile actually was.

```dart
// Before
find.byKey(ResizeHandles.startResizeDraggableKey(eventId))

// After
find.byKey(ResizeDetector.startResizeDraggableKey(eventId))
```

`ResizeDetector` is the draggable that wraps the handle widget you supply through
`TileComponents.verticalResizeHandle`. It is exported now, so a handle can also
be found without a key. It carries `event` and `direction`, which pin down one
where the type alone matches several:

```dart
find.byWidgetPredicate((w) => w is ResizeDetector && w.event.id == eventId && w.direction == ResizeDirection.top)
```

Scope with `find.descendant` where the same event may be built more than once,
which a page kept alive or an overlay can do.

`TileComponents.buildResizeHandles` takes the details rather than seven
positional arguments, and returns a `Widget`:

```dart
// Before
ResizeHandles.builder(event, interaction, tileComponents, dateTimeRange, size, axis, isImprecise)

// After
tileComponents.buildResizeHandles(context, details)
```

An app that needs its own `TileComponents` inside a positioner already holds the
object it passed to the calendar, so it can close over that.

### The `builder` and `fromContext` statics are removed

`TimeLine`, `HourLines`, `DaySeparator`, `TimeIndicator`, `DayHeader`,
`WeekNumber`, `WeekDayHeader`, `MonthGrid`, `MonthDayHeader`, `MonthDayCell`,
`ScheduleDate` and `ScheduleTileHighlight` no longer carry them. Construct the widget directly, or call the matching
`buildX` on the components class, which applies your override when you set one.
`MonthDayCell.shadeAdjacentMonths` is unaffected.

```dart
// Before
MultiDayBodyComponents(daySeparator: DaySeparator.builder)

// After: pass nothing. Null selects the default.
MultiDayBodyComponents()
```

## v0.25.x → v0.26.0

### The style fields on `CalendarComponents` are removed

Deprecated in 0.25.0, which named this release. Move each style to `KalenderThemeData`.

```dart
- CalendarComponents(
-   multiDayComponentStyles: MultiDayComponentStyles(
-     bodyStyles: MultiDayBodyComponentStyles(
-       hourLinesStyle: HourLinesStyle(thickness: 2),
-     ),
-   ),
- )

+ KalenderThemeData(hourLinesStyle: HourLinesStyle(thickness: 2))
```

Register that on `ThemeData.extensions` for the whole app, or wrap one calendar in a `KalenderTheme` to scope it. `CalendarComponents` keeps its builder fields, so only the four style arguments are deleted.

The seven container classes go with the fields, without a deprecation of their own, because nothing public reached them once the fields were gone. If you held one in a variable or named it in a signature, delete it:

`MonthComponentStyles`, `MonthBodyComponentStyles`, `MonthHeaderComponentStyles`, `MultiDayComponentStyles`, `MultiDayBodyComponentStyles`, `MultiDayHeaderComponentStyles`, `ScheduleComponentStyles`.

`OverlayStyles` is not one of them and stays, because `MultiDayOverlayPortalBuilder` names it. That typedef is unchanged. Its `overlayStyles` argument is now resolved from the theme, so a portal builder that reads it gets the app's overlay styles rather than an empty pair.

**If you styled the same thing differently per view,** the containers were how you did it, and a `KalenderTheme` around `CalendarHeader` or `CalendarBody` is how you do it now:

```dart
CalendarView(
  header: KalenderTheme(data: headerStyles, child: CalendarHeader()),
  body: KalenderTheme(data: bodyStyles, child: CalendarBody()),
)
```

`weekNumberStyle` and `timelineStyle` were the exception. They sized the gutters that both halves have to agree on, so the calendar resolved them above the header and the body and a scope inside either one did not reach them. That exception is removed in 0.29.0, see [The gutters share a width, not a style](#the-gutters-share-a-width-not-a-style).

### Custom component builders receive a resolved style

Nothing to change unless a builder falls back on the style argument being null.

A builder used to be handed whatever the deprecated container carried, which was an empty style unless the app had set one. It is now handed the style resolved from the theme, so the fallback below never runs:

```dart
- weekNumberBuilder: (range, style) => MyWeekNumber(textStyle: style?.textStyle ?? myBoldStyle)
+ weekNumberBuilder: (range, style) => MyWeekNumber(textStyle: myBoldStyle)
```

Override the fields you want rather than falling back on null, or merge your own over what you are given:

```dart
weekNumberBuilder: (range, style) => MyWeekNumber(
  textStyle: myBoldStyle.merge(style?.textStyle),
)
```

This applies to `dayHeaderBuilder`, `daySeparator`, `hourLines`, `monthDayHeaderBuilder`, `monthGridBuilder`, `timeIndicator`, `timeline`, `weekDayHeaderBuilder`, `weekNumberBuilder` and `leadingDateBuilder`, and to the `OverlayStyles` a `MultiDayOverlayPortalBuilder` receives.

`HourLines.fromContext` loses its `style` argument in the same pass. It resolved the style from the theme and discarded whatever was passed, so it silently did nothing. Delete the argument.

### The month week number's alignment moves to the theme

Nothing to change unless you set `KalenderThemeData.weekNumberStyle.alignment`. That had no effect in the month view before and now applies, so the month week number may move. It still sits at the top when the theme sets no alignment.

The theme field feeds both the month gutter and the multi-day header, so the two can no longer be given different alignments. `MonthBodyComponentStyles` was the only way to set them apart and it is gone.

Set it above the calendar rather than on a `KalenderTheme` scoped to the header or the body. That restriction is removed in 0.29.0, see [The gutters share a width, not a style](#the-gutters-share-a-width-not-a-style).

### `CalendarEvent.copyWith` becomes `copyWithData`

Every subclass changes. `copyWith` is gone from `CalendarEvent`, so an override of it no longer compiles.

`dart fix` renames the override and its call sites, which is the one change in this upgrade it covers. The body is yours to finish.

Rebuild only the fields your subclass adds:

```dart
- @override
- Event copyWith({DateTimeRange? dateTimeRange, EventInteraction? interaction, String? title}) {
-   return Event(
-     id: id,
-     dateTimeRange: dateTimeRange ?? this.dateTimeRange,
-     interaction: interaction ?? this.interaction,
-     multiDayRule: multiDayRule,
-     title: title ?? this.title,
-   );
- }

+ @override
+ Event copyWithData({required DateTimeRange dateTimeRange}) {
+   return Event(dateTimeRange: dateTimeRange, title: title);
+ }
```

`id`, `interaction` and `multiDayRule` are restored afterwards by `carryOver`, so do not pass them. That is the point of the change: a field added to `CalendarEvent` later reaches every subclass without any of them changing.

The calendar calls `withDateTimeRange`, which is not overridable. It applies your hook, asserts in debug that it returned your own type, then restores the base state.

**If you called `copyWith` yourself,** keep a method of your own. It is no longer an override, so it can take whatever parameters you like. Wrap the result in `carryOver` to keep the copy's identity:

```dart
Event copyWith({DateTimeRange? dateTimeRange, String? title}) {
  return carryOver(
    Event(dateTimeRange: dateTimeRange ?? this.dateTimeRange, title: title ?? this.title),
  );
}
```

**If you only moved an event,** call `withDateTimeRange` instead:

```dart
- final moved = event.copyWith(dateTimeRange: newRange);
+ final moved = event.withDateTimeRange(newRange) as Event;
```

**A subclass that writes no hook is reported twice.** `@mustBeOverridden` flags it in your own project's analysis, and a debug assert names the type on the first drag if the warning is ignored:

```
Event.copyWithData returned a CalendarEvent. Override copyWithData to return your own type,
otherwise every drag and resize replaces the event with a plain CalendarEvent and the data
your subclass adds is lost.
```

`CalendarEvent.interaction` and `CalendarEvent.multiDayRule` are getters rather than fields now, so that `carryOver` can restore them. Reading either is unchanged, and neither was assignable before.

### The three strategy fields become classes

`eventLayoutStrategy`, `generateMultiDayLayoutFrame` and `eventSnapStrategy` were function typedefs. Each is now an abstract class with value equality and named factories for the built-ins. A function cannot be deprecated into a class, so there is no window for these.

The layout strategy:

```dart
- MultiDayBodyConfiguration(eventLayoutStrategy: sideBySideLayoutStrategy)
+ MultiDayBodyConfiguration(eventLayoutStrategy: const EventLayoutStrategy.sideBySide())
```

`overlapLayoutStrategy` becomes `EventLayoutStrategy.overlap()`, the default either way.

The snap strategy:

```dart
- CalendarSnapping(eventSnapStrategy: defaultSnapStrategy)
+ CalendarSnapping(eventSnapStrategy: const EventSnapStrategy.interval())
```

`EventSnapStrategy.none()` is new and leaves the cursor position alone.

The multi-day frame generator also changes name, since the field now holds a strategy rather than a function:

```dart
- MonthBodyConfiguration(generateMultiDayLayoutFrame: myGenerator)
+ MonthBodyConfiguration(multiDayLayoutStrategy: const MyStrategy())
```

The field is no longer nullable. Passing `null` for the default becomes `const MultiDayLayoutStrategy.byDuration()`, or leave the argument out.

**If you wrote a custom layout strategy as a function,** it becomes a class. This is the shape `examples/advanced_example` had, as an inline closure:

```dart
- eventLayoutStrategy: (events, date, timeOfDayRange, heightPerMinute, minimumTileHeight, cache, location) {
-   return MyLayoutDelegate(events: events, date: date, /* ... */);
- }

+ class MyLayoutStrategy extends EventLayoutStrategy {
+   const MyLayoutStrategy();
+
+   @override
+   EventLayoutDelegate createDelegate({
+     required Iterable<CalendarEvent> events,
+     required InternalDateTime date,
+     required TimeOfDayRange timeOfDayRange,
+     required double heightPerMinute,
+     required double? minimumTileHeight,
+     required EventLayoutDelegateCache? cache,
+     required Location? location,
+   }) {
+     return MyLayoutDelegate(events: events, date: date, /* ... */);
+   }
+
+   @override
+   bool operator ==(Object other) => other.runtimeType == runtimeType;
+
+   @override
+   int get hashCode => (MyLayoutStrategy).hashCode;
+ }
+
+ eventLayoutStrategy: const MyLayoutStrategy(),
```

A strategy that carries fields compares them as well, as `PeopleLayoutStrategy` in `examples/advanced_example` does.

**If you wrote a custom multi-day strategy,** extend the base class and give it `==` and `hashCode`. `defaultMultiDayFrameGenerator` stays public, so a custom multi-day strategy can reuse the built-in row assignment and change only the sort order:

```dart
class FrameSortedByEnd extends MultiDayLayoutStrategy {
  const FrameSortedByEnd();

  @override
  MultiDayLayoutFrame generateFrame({
    required InternalDateTimeRange visibleDateTimeRange,
    required List<CalendarEvent> events,
    required TextDirection textDirection,
    required Location? location,
    required MultiDayLayoutFrameCache? cache,
  }) {
    return defaultMultiDayFrameGenerator(
      visibleDateTimeRange: visibleDateTimeRange,
      events: events,
      textDirection: textDirection,
      location: location,
      cache: cache,
      eventComparator: (a, b) => a.end.compareTo(b.end),
    );
  }

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => (FrameSortedByEnd).hashCode;
}
```

Compare on `runtimeType` rather than `other is FrameSortedByEnd`, so a subclass of your strategy does not compare equal to it. Without `==` at all the class compares by identity, which is what the function fields did. A strategy constructed inline in `build` then reads as a change on every build, so give it value equality or hold a single instance in a field.

The methods take named parameters where the typedefs took positional ones. `EventLayoutStrategy.createDelegate` and `EventSnapStrategy.snap` both changed shape this way.

## v0.24.x → v0.25.0

### Styles move off `CalendarComponents`

Deprecated in 0.25.0, removed in 0.26.0. Nothing breaks yet.

```dart
- CalendarComponents(
-   multiDayComponentStyles: MultiDayComponentStyles(
-     bodyStyles: MultiDayBodyComponentStyles(
-       hourLinesStyle: HourLinesStyle(thickness: 2),
-     ),
-   ),
- )

+ KalenderThemeData(hourLinesStyle: HourLinesStyle(thickness: 2))
```

Register that on `ThemeData.extensions` for the whole app, or wrap one calendar in a `KalenderTheme` to scope it. The same thirteen styles are reachable either way, and `multiDayOverlayStyle` in particular had four different homes.

`CalendarComponents` keeps its builder fields. Styles go to the theme, builders stay where they are.

**If you styled the same thing differently per view,** the containers were how you did it, and a `KalenderTheme` around `CalendarHeader` or `CalendarBody` is how you do it now:

```dart
CalendarView(
  header: KalenderTheme(data: headerStyles, child: CalendarHeader()),
  body: KalenderTheme(data: bodyStyles, child: CalendarBody()),
)
```

### `isMultiDayEvent` is removed

```dart
- if (event.isMultiDayEvent) { ... }
+ if (event.spansMultipleDays(location: location, defaultRule: viewConfiguration.multiDayRule)) { ... }
```

Deprecated in 0.24.0, and the deprecation message named this release. The 0.24.0 section below covers why the name changed and what to pass.

To keep the old answer exactly, including its two limitations, pass `location: null` and `defaultRule: defaultMultiDayRule`. Prefer the calendar's own location and rule unless you are pinning existing behaviour in a test.

## v0.23.x → v0.24.0

### The deprecated string builders are gone

The seven `String Function(...)` fields on the component style classes, deprecated in 0.23.0, are removed, along with `MonthDayHeaderStyle.textStyle`, which never had any effect.

If you are coming from 0.22.x or earlier and still setting them, the replacement table is under [v0.22.x → v0.23.0](#string-builders-moved-off-the-style-classes) below. Nothing about the replacements changed in this release, so a project already on the `*Components` builders needs no action.

### The timezone package is no longer re-exported

```dart
+ import 'package:timezone/timezone.dart';
```

kalender still exports `Location` and `TZDateTime`, since both appear in its own signatures. Everything else from the timezone package, most commonly `getLocation` and `initializeTimeZones`, now needs the direct import above. Add the package to your pubspec if it is not there yet:

```bash
flutter pub add timezone
```

If you only ever pass a `Location` into the calendar, nothing changes.

### Removals that outlived their deprecation window

- `CalendarCallbacks.onMultiDayTapped`: deprecated in 0.13.0 and never called since then, so deleting the argument changes nothing.
- `DateTimeExtensions.monthNameEnglish` and `dayNameEnglish`: use `monthNameLocalized('en')` and `dayNameLocalized('en')`.

### `ScheduleTileComponents` drops three parameters that did nothing

```dart
  ScheduleTileComponents(
    tileBuilder: MyTile.builder,
-   dropTargetTile: MyDropTarget.builder,
-   overlayTileBuilder: MyOverlayTile.builder,
-   resizeDragAnchorStrategy: childDragAnchorStrategy,
  )
```

Delete the arguments. The schedule view has no overflow overlay and cannot resize tiles, so it never read any of them.

The schedule marks the drop target by highlighting the destination row rather than rendering a tile at it. To change that highlight, set `ScheduleComponents.scheduleTileHighlightBuilder` or `ScheduleTileHighlightStyle` on the theme.

### `emptyItemBuilder` and `monthItemBuilder` moved to `ScheduleComponents`

```dart
  CalendarBody(
    scheduleTileComponents: ScheduleTileComponents(
      tileBuilder: MyTile.builder,
-     emptyItemBuilder: (tileRange) => MyEmptyItem(),
-     monthItemBuilder: (monthRange) => MyMonthItem(),
    ),
  )

  CalendarView(
    components: CalendarComponents(
      scheduleComponents: ScheduleComponents(
+       emptyItemBuilder: (tileRange) => MyEmptyItem(),
+       monthItemBuilder: (monthRange) => MyMonthItem(),
      ),
    ),
  )
```

These two build list rows rather than event tiles, so they now live with the other schedule row builders. Signatures and defaults are unchanged.

### `throttleMilliseconds` is gone

```dart
  CalendarInteraction(
    allowResizing: true,
-   throttleMilliseconds: 16,
  )
```

Delete the argument. Nothing replaces it.

Drag updates are now coalesced to one per frame rather than throttled against the clock, so they follow whatever rate the display refreshes at. The old default of 16ms assumed a 60Hz screen and capped updates at about 62 per second, which is half what a 120Hz display can show. There is no longer a value to choose.

### `DragTargetUtilities` can only be applied to a `State`

Only affects you if you apply the mixin yourself. Applied to a `State`, which is the usual case, nothing changes. The type argument is inferred from the superclass:

```dart
class _MyDragTargetState extends State<MyDragTarget> with DragTargetUtilities { }
```

Applied to anything else, it no longer compiles:

```dart
- class MyDragHandler with DragTargetUtilities {
-   @override
-   BuildContext get context => ...;
- }
```

The mixin defers move handling to the end of the frame, so it can outlive disposal and has to know whether its context is still usable. Reading `State.context` after disposal throws rather than returning null, so the host has to answer `mounted` correctly. `State` already does.

### `isMultiDayEvent` became `spansMultipleDays`

```dart
- if (event.isMultiDayEvent) { ... }
+ if (event.spansMultipleDays(location: location, defaultRule: viewConfiguration.multiDayRule)) { ... }
```

Pass the calendar's `location` and the rule from your view configuration. If you never set one, that rule is `defaultMultiDayRule`.

The old getter still works in 0.24.0 and is gone in 0.25.0. It answers as if the calendar were in UTC, because a getter cannot take a location, and as if no rule were set on the view.

The name had to change. Dart rejects a class declaring both a getter and a method called `isMultiDayEvent`, so reusing the name would have meant no deprecation period at all. Worse, `event.isMultiDayEvent` would have kept compiling anywhere a `dynamic` is accepted, silently becoming a function object rather than a boolean.

### Choosing what counts as multi-day

The rule is a `MultiDayRule` on the view configuration. The default is `MultiDayRule.minimumDuration(Duration(hours: 24))`, which is exactly the previous behavior, so nothing renders differently until you change it.

| Rule | Multi-day when |
| --- | --- |
| `MultiDayRule.minimumDuration(d)` | the event lasts at least `d` |
| `MultiDayRule.calendarDays()` | the event covers part of more than one calendar day |

Set it once, for the whole calendar:

```dart
MultiDayViewConfiguration.week(
  multiDayRule: const MultiDayRule.calendarDays(),
)
```

Changing it re-sorts the events you already have. There is no need to rebuild or re-add them.

One event can disagree with the rest, which is the closest the package gets to marking something all-day:

```dart
CalendarEvent(
  dateTimeRange: range,
  multiDayRule: const MultiDayRule.calendarDays(),
)
```

`CalendarEvent.multiDayRule` is null unless you set it, and null means "use the calendar's rule". It is included in `layoutEquals`, so two events differing only in their rule are not equal. A subclass overriding `layoutEquals` needs no change, since `super`'s comparison already covers it.

`copyWith` takes no `multiDayRule` parameter, because adding one to `CalendarEvent.copyWith` would make every subclass override invalid. A subclass has to forward it:

```dart
  Event({
    super.id,
    required super.dateTimeRange,
    required this.title,
+   super.multiDayRule,
  });

  @override
  Event copyWith({DateTimeRange? dateTimeRange, String? title}) {
    return Event(
      id: id,
      dateTimeRange: dateTimeRange ?? this.dateTimeRange,
+     multiDayRule: multiDayRule,
      title: title ?? this.title,
    );
  }
```

Without it, every drag or resize produces a copy without the rule.

For a rule none of these express, override `spansMultipleDays` rather than implementing `MultiDayRule`. Its signature is:

```dart
@override
bool spansMultipleDays({required Location? location, required MultiDayRule defaultRule}) => ...;
```

If you do implement `MultiDayRule`, its one method is `isMultiDay(event, location:)`. The concrete rules behind the two factories are private, so `MultiDayRule` and those factories are the whole surface.

### `eventsFromDateTimeRange` takes the rule

Only affects you if you implement `EventsController` yourself. The method sorts events into the header and the body, so it needs to know the rule:

```dart
  Iterable<CalendarEvent> eventsFromDateTimeRange(
    InternalDateTimeRange dateTimeRange, {
+   required MultiDayRule multiDayRule,
    bool includeMultiDayEvents = true,
    bool includeDayEvents = true,
    Location? location,
  });
```

Pass it on to `event.spansMultipleDays(location: location, defaultRule: multiDayRule)`. Callers supply the current view's `ViewConfiguration.multiDayRule`.

`dart fix` renames this method in 0.31.0 but cannot add the parameter, so an override upgraded across both versions compiles only once the parameter is added manually.

## v0.22.x → v0.23.0

Nothing here stops existing code from compiling. The old fields still work and are deprecated, and the changes that need action are ones that alter what the calendar renders.

### String builders moved off the style classes

The `String Function(...)` fields on the component style classes moved to the matching `*Components` class, and each now takes a `BuildContext` as its first argument.

They are formatting hooks, not visual style. Since 0.21.0 the style classes also live inside `KalenderThemeData`, a `ThemeExtension`, where a function field cannot interpolate during a theme animation and an inline lambda breaks the style's value equality on every rebuild. The `BuildContext` closes an older limitation too: a custom builder could not read the calendar's locale, while the package's own defaults could.

| Old | New |
| --- | --- |
| `DayHeaderStyle.stringBuilder` | `MultiDayHeaderComponents.dayHeaderStringBuilder` |
| `DayHeaderStyle.numberStringBuilder` | `MultiDayHeaderComponents.dayHeaderNumberStringBuilder` |
| `TimelineStyle.stringBuilder` | `MultiDayBodyComponents.timelineStringBuilder` |
| `MonthDayHeaderStyle.stringBuilder` | `MonthBodyComponents.monthDayHeaderStringBuilder` |
| `WeekDayHeaderStyle.stringBuilder` | `MonthHeaderComponents.weekDayHeaderStringBuilder` |
| `ScheduleDateStyle.stringBuilder` | `ScheduleComponents.leadingDateStringBuilder` |
| `MultiDayPortalOverlayButtonStyle.stringBuilder` | `OverlayBuilders.multiDayPortalOverlayButtonStringBuilder` |

The old fields are used whenever the new one is not set, so there is no rush. They are removed in 0.24.0.

**Before:**
```dart
CalendarComponents(
  multiDayComponentStyles: MultiDayComponentStyles(
    headerStyles: MultiDayHeaderComponentStyles(
      dayHeaderStyle: DayHeaderStyle(
        stringBuilder: (date) => DateFormat.E('de_DE').format(date),
      ),
    ),
  ),
)
```

**After:**
```dart
CalendarComponents(
  multiDayComponents: MultiDayComponents(
    headerComponents: MultiDayHeaderComponents(
      dayHeaderStringBuilder: (context, date) => DateFormat.E(context.calendarLocale).format(date),
    ),
  ),
)
```

Note the hardcoded locale is gone. `context.calendarLocale` is the locale the calendar formats with, which is not necessarily the app's.

### The overflow button is labelled `+3`

The button standing in for events that do not fit was labelled `3 more`. That was English, with no way for the calendar's locale to reach it. It is now a plus sign and the count, with the number formatted for the locale, so locales with their own numerals read correctly.

To keep the old wording:

```dart
CalendarComponents(
  overlayBuilders: OverlayBuilders(
    multiDayPortalOverlayButtonStringBuilder: (context, count) => '$count more',
  ),
)
```

### Schedule day names use the locale's own abbreviation

The schedule view built its abbreviation by cutting the full day name at three characters, which only matches the real abbreviation in English. German showed `Mit` instead of `Mi`, Russian `сре` instead of `ср`. It now uses `DateFormat.E`, like every other component.

No action needed unless you relied on the three-character width for layout.

### `MonthDayHeaderStyle.stringBuilder` now has an effect

The field was declared but never called, so setting it did nothing. Its replacement, `MonthBodyComponents.monthDayHeaderStringBuilder`, is wired up.

If you set the old field and worked around it doing nothing, the day number will now change. Remove the field, or move the value to the new builder.

### `MonthDayHeaderStyle.textStyle` is deprecated

It is documented as styling the day name, but `MonthDayHeader` renders only a day number, styled by `numberTextStyle`. It has never had any effect. Remove it. The Material 3 defaults no longer assign it either.

### Global overlay builders now apply in the month view

`MonthBodyComponents.overlayBuilders` defaulted to an empty `OverlayBuilders` rather than null, and the month body resolves the specific value before the global one, so the empty default always shadowed `CalendarComponents.overlayBuilders`.

If you set overlay builders globally and worked around them not applying in the month view, that workaround can go.

## v0.18.x → v0.19.0

### Timeline gutter width is now a single value (`prototypeTimeLine` removed)

The multi-day body, header and drag overlay previously worked out the left timeline gutter width in separate places, which could drift apart and misalign the header (see [#180](https://github.com/werner-scholtz/kalender/issues/180)). They now share one width, resolved by `MultiDayBodyComponents.timelineWidth`.

`MultiDayBodyComponents.prototypeTimeLine`, the `PrototypeTimeline` widget, and the `PrototypeTimeLineBuilder` typedef have been removed.

**If you only set `bodyStyles.timelineStyle`** (including a custom `stringBuilder`): no change needed. The header and body now always match.

**If you overrode `prototypeTimeLine`:** return the width as a `double` from `timelineWidth` instead of building a widget.

**Before:**
```dart
MultiDayBodyComponents(
  prototypeTimeLine: (heightPerMinute, timeOfDayRange, style) => const SizedBox(width: 80),
)
```

**After:**
```dart
MultiDayBodyComponents(
  timelineWidth: (context, timeOfDayRange, style) => 80,
)
```

**If you provide a fully custom `timeline` widget:** the body now fixes the gutter to `timelineWidth`, so you no longer need to make your widget's width match manually. Build the timeline to fill the given width, and set the width with either `TimelineStyle(width: …)` or a `timelineWidth` builder.

A new `TimelineStyle.width` field lets you set the gutter width directly without a builder:
```dart
MultiDayBodyComponentStyles(timelineStyle: TimelineStyle(width: 72))
```

### `monthDayHeaderBuilder` receives a localized `DateTime`

`monthDayHeaderBuilder` now provides a localized wall-clock `DateTime` (via `.forLocation()`), consistent with `dayHeaderBuilder`, instead of a UTC-flagged `InternalDateTime`. This fixes incorrect "today" comparisons against `DateTime.now()` in custom month-view day headers ([#248](https://github.com/werner-scholtz/kalender/issues/248)).

This only affects custom `monthDayHeaderBuilder` implementations that annotate the `date` parameter. Change the type from `InternalDateTime` to `DateTime`:

**Before:**
```dart
MonthComponents(
  bodyComponents: MonthBodyComponents(
    monthDayHeaderBuilder: (InternalDateTime date, style) => MyHeader(date),
  ),
)
```

**After:**
```dart
MonthComponents(
  bodyComponents: MonthBodyComponents(
    monthDayHeaderBuilder: (DateTime date, style) => MyHeader(date),
  ),
)
```

The received `date` is already in the calendar's configured location, so any manual `.forLocation()` conversion inside the builder is no longer needed.

### Default behaviour change: scroll & zoom are now preserved across view switches

> [!IMPORTANT]
> This changes what an unchanged calendar does on a view switch, even if you never touch the new API.

| On switching view type (e.g. Week → Month → Week) | Before (`0.18.x`) | Now (`0.19.0`) |
|---|---|---|
| Vertical scroll (time-of-day) | **Reset** to `initialTimeOfDay` every time | **Preserved** (`ScrollTransition.preserve`) |
| Zoom (`heightPerMinute`) | Preserved only between *adjacent* multi-day views. Lost through a non-scrolling view, for example Month | **Preserved**, including across a round-trip through Month (`ZoomTransition.preserve`) |
| Visible date | Carried forward from the outgoing view | Unchanged (`DateTransition.carryFocus`) |

To restore the old "always reset the scroll on a view change" behaviour:

```dart
MultiDayViewConfiguration.week(
  scrollTransition: ScrollTransition.reset,
  zoomTransition: ZoomTransition.reset, // if you also relied on zoom resetting
)
```

### `EmptyDayBehavior.showToday` renamed to `showOnlyToday`

`EmptyDayBehavior.showToday` has been renamed to `EmptyDayBehavior.showOnlyToday`. The behaviour is unchanged: among empty days, only today is shown. The new name removes the ambiguity, since it never showed *all* empty days plus today.

**Before:**
```dart
ScheduleBodyConfiguration(emptyDay: EmptyDayBehavior.showToday)
```

**After:**
```dart
ScheduleBodyConfiguration(emptyDay: EmptyDayBehavior.showOnlyToday)
```

### `initialDateSelectionStrategy` replaced by per-dimension view-transition controls

`ViewConfiguration.initialDateSelectionStrategy` has been removed. How a view switch transfers state is now expressed per dimension:

- **Date** (all views): `dateTransition`, either `DateTransition.carryFocus` (default) or `restorePerView`, plus an optional `dateResolver` for custom logic.
- **Scroll and zoom** (`MultiDayViewConfiguration` only): `scrollTransition` and `zoomTransition`, either `preserve` (default), `reset`, or `restorePerView`, plus optional `scrollResolver` and `zoomResolver`.

A custom `initialDateSelectionStrategy` becomes a `dateResolver`. The signature changes from named parameters to a single `ViewTransitionContext`, and the built-in `kDefaultTo*` helpers now take the outgoing `ViewController` directly (or use `kCarryFocusDate(transition)`).

**Before:**
```dart
InternalDateTime myStrategy({
  required ViewController oldViewController,
  required ViewConfiguration newViewConfiguration,
}) => nextBusinessDay(oldViewController.visibleDateTimeRange.value!.start);

MultiDayViewConfiguration.week(initialDateSelectionStrategy: myStrategy)
```

**After:**
```dart
InternalDateTime myResolver(ViewTransitionContext transition) =>
    nextBusinessDay(kCarryFocusDate(transition));

MultiDayViewConfiguration.week(dateResolver: myResolver)
```

Common intents map directly to enum values:

```dart
// Reopen each view where it last was (Day → Month → Day restores the day):
MultiDayViewConfiguration.singleDay(dateTransition: DateTransition.restorePerView)

// Always reset the scroll to initialTimeOfDay on a view change:
MultiDayViewConfiguration.week(scrollTransition: ScrollTransition.reset)
```

## v0.16.x → v0.17.0

### Input mode replaces platform-based mobile/desktop split

Resize handle behavior is now driven by **input precision** (`InputMode`) instead of platform detection (`isMobileDevice`). This affects how resize handles are positioned and when they become visible.

**New `InputMode` enum:**

| Value | Meaning |
|-------|---------|
| `auto` (default) | Detect dynamically. Hover indicates precise input, selection indicates imprecise |
| `precise` | Mouse, stylus, trackpad. Full-width handles, shown on hover |
| `imprecise` | Touch or finger. Corner handles, shown on selection |

**`CalendarInteraction` has two new fields:**
```dart
CalendarInteraction(
  inputMode: InputMode.auto,                  // NEW, defaults to auto
  allowHorizontalImpreciseResize: false,      // NEW, opt in for horizontal touch resize
)
```

### `ResizeHandlePositioner` typedef has a new `isImprecise` parameter

If you provide a custom `resizeHandlePositioner` in `TileComponents`, update it to accept the new parameter:

**Before:**
```dart
TileComponents(
  resizeHandlePositioner: (event, interaction, components, range, size, axis) {
    return MyCustomResizeHandles(...);
  },
)
```

**After:**
```dart
TileComponents(
  resizeHandlePositioner: (event, interaction, components, range, size, axis, isImprecise) {
    return MyCustomResizeHandles(..., isImprecise: isImprecise);
  },
)
```

### `ResizeHandles` abstract class requires `isImprecise`

If you extend `ResizeHandles`, add `isImprecise` to your constructor:

**Before:**
```dart
class MyResizeHandles extends ResizeHandles {
  const MyResizeHandles({
    required super.event,
    required super.axis,
    required super.interaction,
    required super.tileComponents,
    required super.dateTimeRange,
    required super.size,
  });
}
```

**After:**
```dart
class MyResizeHandles extends ResizeHandles {
  const MyResizeHandles({
    required super.event,
    required super.axis,
    required super.interaction,
    required super.tileComponents,
    required super.dateTimeRange,
    required super.size,
    required super.isImprecise,
  });
}
```

---

## v0.15.x → v0.16.0

### `CalendarEvent` is no longer generic

**Before:**
```dart
CalendarEvent<MyData>(dateTimeRange: range, data: MyData(...))
```

**After**, extend `CalendarEvent` instead:
```dart
class MyEvent extends CalendarEvent {
  final String title;
  final Color? color;

  MyEvent({
    required super.dateTimeRange,
    required this.title,
    this.color,
    super.interaction,
  });

  @override
  MyEvent copyWith({
    DateTimeRange? dateTimeRange,
    EventInteraction? interaction,
    String? title,
    Color? color,
  }) {
    final updated = MyEvent(
      dateTimeRange: dateTimeRange ?? this.dateTimeRange,
      interaction: interaction ?? this.interaction,
      title: title ?? this.title,
      color: color ?? this.color,
    );
    // Always carry the existing ID over to the new instance.
    updated.id = id;
    return updated;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return super == other &&
        other is MyEvent &&
        other.title == title &&
        other.color == color;
  }

  @override
  int get hashCode => Object.hash(super.hashCode, title, color);
}
```

> [!IMPORTANT]
> You **must** override `==` and `hashCode` to include your custom fields. The base `CalendarEvent` equality compared only `id`, `dateTimeRange`, and `interaction` at the time of this release, and `multiDayRule` joined it in 0.24.0. Either way it never covers your own fields, so without the override, calls like `eventsController.updateEvent(event: original, updatedEvent: updated)` will not cause tile rebuilds when only custom fields (title, color, etc.) change.

#### `layoutEquals`

`layoutEquals` is used internally to skip expensive layout recalculations. The default implementation compares `id`, `dateTimeRange`, and `interaction`, joined by `multiDayRule` in 0.24.0, which is correct for most subclasses. Only override it if a custom property changes the **size or position** of the tile (e.g. a flag that makes a tile render taller). Do **not** override it for content-only changes like color or title.

### Event IDs are now `String`

**Before:**
```dart
int id = eventsController.addEvent(event);
CalendarEvent? found = eventsController.byId(42);
```

**After:**
```dart
String id = eventsController.addEvent(event);
CalendarEvent? found = eventsController.byId('some-id');
```

IDs are auto-generated (10-character alphanumeric) when not provided.

### Renamed symbols

| Old name | New name |
|---|---|
| `MultiDayOverlayEventTile` | `MultiDayEventOverlayTile` |

### Extensions moved to `InternalDateTime` / `InternalDateTimeRange`

Most date/time extensions that were previously on `DateTime` and `DateTimeRange` have moved to `InternalDateTime` and `InternalDateTimeRange` for DST-safe arithmetic. `DateTime` retains only the locale-aware formatting extensions (`dayNameLocalized`, `monthNameLocalized`, etc.).

| Previously on `DateTime` | Now on `InternalDateTime` |
|---|---|
| `startOfDay` / `endOfDay` / `dayRange` | `InternalDateTime.startOfDay` / `.endOfDay` / `.dayRange` |
| `startOfMonth` / `endOfMonth` / `monthRange` | `InternalDateTime.startOfMonth` / `.endOfMonth` / `.monthRange` |
| `startOfYear` / `endOfYear` / `yearRange` | `InternalDateTime.startOfYear` / `.endOfYear` / `.yearRange` |
| `startOfWeek()` / `endOfWeek()` / `weekRange()` | `InternalDateTime.startOfWeek()` / `.endOfWeek()` / `.weekRange()` |
| `isSameDay()` | `InternalDateTime.isSameDay()` |

Range operations like `dates()`, `overlaps()`, and `dateTimeRangeOnDate()` are now on `InternalDateTimeRange`.

Use `InternalDateTime.fromExternal(dateTime)` and `InternalDateTimeRange.fromDateTimeRange(range)` to convert from the standard types when needed.

### `DayEventTileUtils` / `MultiDayEventTileUtils` no longer generic

The mixins no longer carry a type parameter. Remove `<T>` from the mixin application and update the `tileRange` field type from `DateTimeRange` to `InternalDateTimeRange`.

**Before:**
```dart
class MyTile extends StatelessWidget with DayEventTileUtils<MyData> {
  @override final CalendarEvent<MyData> event;
  @override final DateTimeRange tileRange;
```

**After:**
```dart
class MyTile extends StatelessWidget with DayEventTileUtils {
  @override final CalendarEvent event;
  @override final InternalDateTimeRange tileRange;
```
