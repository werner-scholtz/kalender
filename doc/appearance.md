# Appearance

This is part of the [kalender](README.md) documentation.

What the calendar looks like: event tiles, theming, and replacing the default
components. For where tiles are placed rather than how they look, see
[Layout](layout.md).

## Tile Components

`TileComponents` is the primary way to control how events look in the calendar. Pass it as `tileComponents` to `MultiDayHeader`, `MultiDayBody` and `MonthBody`, the header and body widgets of the day, multi-day and month views. See [Headers and bodies](views.md#headers-and-bodies) for passing those to `KalenderView`.

For schedule views, use `ScheduleTileComponents` instead (passed via `ScheduleBody.tileComponents`).

### Simple tile

For most apps a plain `tileBuilder` is all you need:

<!-- snippet: expression -->
```dart
MultiDayBody(
  tileComponents: TileComponents(
    tileBuilder: (context, event, tileRange) {
      final myEvent = event as Event;
      return Container(
        decoration: BoxDecoration(
          color: myEvent.color ?? Colors.blue,
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.all(4),
        child: Text(myEvent.title, style: const TextStyle(color: Colors.white)),
      );
    },
  ),
)
```

### All TileComponents options

Only `tileBuilder` is required. Every other field defaults to null, which keeps
the package's own behavior: `overlayTileBuilder`, `tileWhenDraggingBuilder`,
`feedbackTileBuilder`, `dropTargetTile`, `dragAnchorStrategy`,
`resizeDragAnchorStrategy`, `resizeHandlePositioner`, `verticalResizeHandle` and
`horizontalResizeHandle`.

`mergeSemantics`, true by default, merges a tile's widgets into one semantics
node, the unit a screen reader announces. Set it to false when a tile holds its
own buttons or other controls.

`resizeHandlePositioner` places the resize handles. `details` carries the tile's
geometry and builds the detectors:

<!-- snippet: expression -->
```dart
TileComponents(
  tileBuilder: (context, event, tileRange) => Container(),
  resizeHandlePositioner: (context, details) => Stack(
    fit: StackFit.expand,
    children: [
      if (details.showStart)
        Positioned(top: 0, left: 0, right: 0, height: 8, child: details.startResizeDetector),
      if (details.showEnd)
        Positioned(bottom: 0, left: 0, right: 0, height: 8, child: details.endResizeDetector),
    ],
  ),
)
```

### ScheduleTileComponents

Schedule tiles take `tileBuilder`, `tileWhenDraggingBuilder`, `feedbackTileBuilder`, `dragAnchorStrategy` and `mergeSemantics`. The drop target is a row highlight, see [`ScheduleComponents`](#custom-components).

### Advanced tiles with event-tile utilities

For tiles that need to know the exact tapped time or find nearby events, use the provided mixins.

> [!TIP]
> The calendar handles taps on a tile only when `onEventTapped` or `onEventTappedWithDetail` is set. Leave both unset to handle taps in your tile.

<details>
  <summary>DayEventTileUtils (day / multi-day body tiles)</summary>

  <!-- snippet: file -->
  ```dart
  class CustomDayEventTile extends StatelessWidget with DayEventTileUtils {
    @override
    final KalenderEvent event;

    @override
    final KalenderDateTimeRange tileRange;

    const CustomDayEventTile({
      super.key,
      required this.event,
      required this.tileRange,
    });

    Event get myEvent => event as Event;

    @override
    Widget build(BuildContext context) {
      return GestureDetector(
        onTapUp: (details) {
          // Convert a local tap position into an exact DateTime.
          final tappedTime = dateTimeFromPosition(context, details.localPosition);
          debugPrint('Tapped at: $tappedTime');

          // Find events that overlap a ±15-minute window around this one.
          final nearby = nearbyEvents(
            context,
            before: const Duration(minutes: 15),
            after: const Duration(minutes: 15),
          );
          debugPrint('Found ${nearby.length} nearby events');
        },
        child: Container(
          decoration: BoxDecoration(
            color: myEvent.color ?? Colors.blue,
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.all(4),
          child: Text(myEvent.title, style: const TextStyle(color: Colors.white)),
        ),
      );
    }

    // Static factory. Pass directly to TileComponents.tileBuilder.
    static Widget builder(BuildContext context, KalenderEvent event, KalenderDateTimeRange tileRange) =>
        CustomDayEventTile(
          event: event,
          tileRange: tileRange,
        );
  }

  const dayTileComponents = TileComponents(tileBuilder: CustomDayEventTile.builder);
  ```
</details>

Month and multi-day header tiles mix in `MultiDayEventTileUtils`, which has `dateFromPosition` in place of `dateTimeFromPosition`.

---

## Theming

By default the calendar follows your app's Material 3 theme: line colors, text styles, and the rest are derived from the ambient `ColorScheme` and `TextTheme`.

To change how every calendar in the app looks, register a `KalenderThemeData` on your theme. Any field you leave out keeps its Material 3 default.

<!-- snippet: expression -->
```dart
MaterialApp(
  theme: ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
    extensions: [
      KalenderThemeData(
        hourLinesStyle: HourLinesStyle(thickness: 2),
        timeIndicatorStyle: TimeIndicatorStyle(lineColor: Colors.pink),
      ),
    ],
  ),
)
```

### Theming part of the app

Registering on `ThemeData` covers every calendar in the app. To theme one of
them differently, wrap it in a `KalenderTheme`:

<!-- snippet: expression -->
```dart
KalenderTheme(
  data: const KalenderThemeData(
    hourLinesStyle: HourLinesStyle(thickness: 2),
  ),
  child: KalenderView(
    eventsController: DefaultEventsController(),
    kalenderController: KalenderController(viewConfiguration: MultiDayViewConfiguration.week()),
  ),
)
```

The nearest one wins when they nest, and fields it leaves out fall through to
the theme registered on `ThemeData`, so a scope can change one thing without
restating the rest.

A `KalenderTheme` also reaches the tile that follows a drag.

### How a style is resolved

Four layers, most specific first. Each one fills in the fields the layer above
it leaves null.

1. A style passed directly to a widget, which is how a custom builder styles the widget it returns (see [Custom Components](#custom-components)).
2. The nearest `KalenderTheme` above the calendar.
3. The `KalenderThemeData` registered on `ThemeData.extensions`.
4. The Material 3 defaults.

> [!NOTE]
> The widths of the week number column and the timeline are not styles. Set them with `MonthBodyComponents.weekNumberWidth` or `MultiDayBodyComponents.timelineWidth`.

Switching themes transitions the calendar's colors along with the rest of the app. A `KalenderTheme` scope does not animate.

### The overflow overlay

The overlay listing a day's events, opened from the `+3` button that stands in for events that do not fit or from `KalenderController.showDayOverlay`, is themed the same way. Its card and close button take the `material_ui` `CardThemeData` and `ButtonStyle`.

<!-- snippet: expression -->
```dart
KalenderThemeData(
  multiDayOverlayStyle: MultiDayOverlayStyle(
    cardTheme: CardThemeData(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    closeButtonStyle: IconButton.styleFrom(backgroundColor: Colors.amber),
    // Dims the calendar behind the card. Transparent by default.
    barrierColor: Colors.black54,
    width: 320,
  ),
)
```

`closeButtonStyle` merges over the defaults of a filled tonal icon button, so set only the fields you change.

## Custom Components

Pass a `KalenderComponents` object to `KalenderView` to override the default widget builders.

> [!NOTE]
> Every builder receives a `BuildContext` as its first argument and resolves what
> it needs from it: styles with `KalenderTheme.of(context)`, and the state of the
> enclosing calendar with `KalenderScope`, one accessor per value.

<details>
  <summary>MultiDayComponents</summary>

  <!-- snippet: expression -->
  ```dart
  KalenderComponents(
    multiDayComponents: MultiDayComponents(
      headerComponents: MultiDayHeaderComponents(
        dayHeaderBuilder: (context, date) => CustomWidget(),
        weekNumberBuilder: (context, visibleDateTimeRange) => CustomWidget(),
        leftTriggerBuilder: (context, pageWidth) => SizedBox(width: pageWidth / 20),
        rightTriggerBuilder: (context, pageWidth) => SizedBox(width: pageWidth / 20),
        overlayBuilders: OverlayBuilders(
          multiDayPortalOverlayButtonBuilder:
              (context, portalController, numberOfHiddenRows) => SizedBox(),
        ),
      ),
      bodyComponents: MultiDayBodyComponents(
        hourLines: (context, heightPerMinute, timeOfDayRange) => CustomWidget(),
        timeline: (context, heightPerMinute, timeOfDayRange, eventBeingDragged, visibleDateTimeRange) =>
            CustomWidget(),
        // Sizes the timeline column, for example to fit a custom timeline's labels.
        timelineWidth: (context, timeOfDayRange) => 48,
        daySeparator: (context) => CustomWidget(),
        timeIndicator: (context, timeOfDayRange, heightPerMinute, location) => CustomWidget(),
        dayCellBuilder: (context, details) => CustomWidget(),
        leftTriggerBuilder: (context, pageWidth) => SizedBox(width: pageWidth / 20),
        rightTriggerBuilder: (context, pageWidth) => SizedBox(width: pageWidth / 20),
        topTriggerBuilder: (context, viewPortHeight) => SizedBox(height: viewPortHeight / 20),
        bottomTriggerBuilder: (context, viewPortHeight) => SizedBox(height: viewPortHeight / 20),
      ),
    ),
  )
  ```
</details>

<details>
  <summary>MonthComponents</summary>

  <!-- snippet: expression -->
  ```dart
  KalenderComponents(
    monthComponents: MonthComponents(
      headerComponents: MonthHeaderComponents(
        weekDayHeaderBuilder: (context, date) => SizedBox(),
      ),
      bodyComponents: MonthBodyComponents(
        monthDayHeaderBuilder: (context, date) => SizedBox(),
        // Custom per-cell background, or use the ready-made
        // MonthDayCell.shadeAdjacentMonths() to shade adjacent-month days.
        monthDayCellBuilder: (context, details) => SizedBox(),
        monthGridBuilder: (context, numberOfRows) => SizedBox(),
        weekNumberBuilder: (context, visibleDateTimeRange) => SizedBox(),
        leftTriggerBuilder: (context, pageWidth) => SizedBox(),
        rightTriggerBuilder: (context, pageWidth) => SizedBox(),
        overlayBuilders: OverlayBuilders(
          multiDayPortalOverlayButtonBuilder:
              (context, portalController, numberOfHiddenRows) => SizedBox(),
        ),
      ),
    ),
  )
  ```
</details>

<details>
  <summary>ScheduleComponents</summary>

  <!-- snippet: expression -->
  ```dart
  KalenderComponents(
    scheduleComponents: ScheduleComponents(
      // The date column shown beside the first row of each day.
      leadingDateBuilder: (context, date) => Container(),

      // Wraps a row to highlight it as the drop target during a drag.
      scheduleTileHighlightBuilder: (context, date, range, child) =>
          Container(child: child),

      // Optional: builder for days with no events.
      emptyItemBuilder: (context, tileRange) => Container(),

      // Optional: builder for the month heading rows.
      monthItemBuilder: (context, monthRange) => Container(),
    ),
  )
  ```
</details>

### Day cells

Two builders draw the background of a day, behind its events:

|             | Month                                               | Multi-day                                                            |
| ----------- | --------------------------------------------------- | -------------------------------------------------------------------- |
| Builder     | `MonthBodyComponents.monthDayCellBuilder`           | `MultiDayBodyComponents.dayCellBuilder`                              |
| Details     | `MonthDayCellDetails`                               | `DayCellDetails`                                                     |
| Fields      | `date`, `isToday`, `isSelected`, `isInFocusedMonth` | `date`, `isToday`, `isSelected`, `timeOfDayRange`, `heightPerMinute` |
| Fills       | One cell of the grid                                | One day column, behind the hour lines                                |
| Without one | `MonthDayCell`                                      | A tint on a selected day                                             |

`DayCellStyle.selectedColor` tints a selected day in both bodies when no builder is set. It is null by default, so a selected day shows only on its day number. A builder draws the selection itself from `isSelected`. In the month body, `MonthDayCell(isSelected: details.isSelected)` draws the tint.

<!-- snippet: expression -->
```dart
KalenderThemeData(
  dayCellStyle: DayCellStyle(selectedColor: Colors.blue.withValues(alpha: 0.12)),
)
```

`timeOfDayRange` and `heightPerMinute` place a widget at a time of day in the column. The [basic example](../examples/example/lib/working_hours_cell.dart) shades the hours outside 09:00 to 17:00 this way.
