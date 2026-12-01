# Kalender: Project Guidelines

Kalender is a Flutter calendar package with three views, multi-day (day and week), month and schedule, composed through `KalenderView` and the header and body `ViewParts` it picks for the active view. It is pre-1.0, so a minor version can break.

`examples/web_demo/AGENTS.md` covers the web demo.

## Repository layout

| Path | Purpose |
|------|---------|
| `lib/kalender.dart` | The public API, one export per file |
| `lib/kalender_extensions.dart` | `DateTimeExtensions`, `FloatingDateTime`, `FloatingDateTimeRange`, `KalenderDateTimeRange`, and `Location` and `TZDateTime` re-exported from `timezone` |
| `lib/material.dart` | Converters between the Material `DateTimeRange` and `TimeOfDay` and the kalender types |
| `lib/fix_data/` | Data-driven fixes for `dart fix`, see [Automating a migration](#automating-a-migration) |
| `lib/src/models/` | Controllers, events, view configurations, components, providers, mixins |
| `lib/src/widgets/` | One folder per view (`month/`, `multi_day/`, `schedule/`), plus `components/` (the replaceable defaults), `internal_components/`, `event_tiles/`, `events_widgets/`, `draggable/` and `drag_targets/` |
| `lib/src/layout_delegates/` | `EventLayoutStrategy` and `MultiDayLayoutStrategy` with their caches |
| `test/` | Grouped by area. `test/utilities.dart` holds the shared helpers and `test/tool/` tests the scripts |
| `test_fixes/` | Golden fixtures for the `dart fix` data |
| `doc/` | The guides, indexed by `doc/README.md`. Each guide is also a dartdoc category page, except `for-agents.md` |
| `examples/` | Runnable apps, indexed by `examples/README.md`. `example/` is the pub.dev Example tab and only links there |
| `tool/` | `check.dart`, `test_timezones_linux.dart`, `analyze_doc_snippets.dart`, `license_headers.dart`, `pin_release_links.dart` and `usage_metrics.dart` |
| `.claude/` | The `reviewer` agent and the `change` skill, see [Change process](#change-process) |
| `.github/workflows/` | `flutter_analyze_and_test.yml`, `analyze_examples.yml`, `performance_profiling.yml`, `usage_metrics.yml`, `publish.yml` and `site.yml` |
| `.github/actions/` | `store-benchmark-data`, which commits one file to `refs/benchmarks/data` |

Every example depends on the package by path, `../../../kalender/` for most of them, so the checkout has to sit in a folder named `kalender`.

## Commands

Use the Flutter version in `.fvmrc`. Formatting output depends on it.

`dart tool/check.dart` runs the checks below, picked by the files changed since `main`, with the SDK from `.fvmrc` when fvm has it. `--quick` runs the ones every change needs, `--full` runs everything including the frame profiling harness and the web build, and `--list` shows the selection without running it. The timezone matrix and the harness run on Linux only, the harness also needs a display, and the script says what it skipped.

```bash
flutter pub get
dart format lib test tool benchmark test_fixes
dart run tool/license_headers.dart           # --check in CI
dart analyze && flutter analyze
flutter test
TZ=America/New_York flutter test             # one timezone
dart tool/test_timezones_linux.dart [file]   # the CI timezone matrix, Linux only
dart run tool/analyze_doc_snippets.dart      # compiles the snippets in README.md and doc/
dart fix --compare-to-golden test_fixes      # the dart fix data
for d in examples/*/; do (cd "$d" && dart format . && flutter analyze); done
```

CI runs all of these. The `test` job runs in six timezones (`America/New_York`, `Europe/London`, `Asia/Tokyo`, `Australia/Sydney`, `Africa/Johannesburg` and `UTC`). `minimum-flutter` runs the floor `pubspec.yaml` declares, and `latest-stable` runs the newest stable without failing the workflow.

`flutter analyze` at the root excludes `examples/**` and does not warn when the package uses its own deprecated members, which is what the examples loop is for.

## Code style

- Lints and the formatter width are in `analysis_options.yaml`.
- Every Dart file carries the license header. `tool/license_headers.dart` adds it.
- View widgets take a `Body` or `Header` suffix, such as `MonthBody`.
- Public top-level constants take a `k` prefix. Top-level functions and static constants do not.
- Every public symbol carries a `{@category ...}` tag naming one of the seven categories in `dartdoc_options.yaml`. The category's page is the matching guide.
- Comments say what the code does now, not how it got there. A `TODO` stays `//`, since a `///` one renders in the API reference.
- A change that is not a fix and alters what an existing app draws is opt-in outside a breaking release. A configuration field keeps the old behaviour by default, and a test pins that default.

### Naming the two range spaces

`KalenderDateTimeRange` holds instants and is what an app hands in and reads back. `FloatingDateTimeRange` names no timezone and carries the date arithmetic. They are not interchangeable.

Name a member for what it is, not for its type. Say `range` rather than `dateTimeRange`, and let the type annotation say which space the value is in. Add a `floating` marker only where one class carries both spaces, as `KalenderEvent`, `KalenderController` and `PageIndexCalculator` do.

## Tests

- `test/` is grouped by area.
- Build widgets with the helpers in `test/utilities.dart`: `pumpKalender`, `pumpOverflowingMonth`, `freeScrollView`, `wrapWithMaterialApp`, `pumpAndSettleWithMaterialApp` and `TestProvider`. `resizeHandleFor`, `WidgetTesterUtils` and `KalenderControllerUtils` drive interactions.
- Timezone-sensitive tests use `testWithTimeZones` with the shared `datesToTest` and `locationsToTest`.
- A test for a fix fails on the code before the fix. Check it by reverting the fix.
- A `static Key` factory on an unexported class is a test helper. Do not add one to reach a widget from an app. Give the widget identifying fields and use `find.byType` with a predicate.

## Architecture

### Views

Each view has a `ViewController` (`models/controllers/view_controllers/`), a `ViewConfiguration` (`models/view_configurations/`), a body widget and, for multi-day and month, a header widget (`widgets/<view>/`), and a `ViewParts` subclass (`lib/src/view_parts.dart`). `KalenderView` shows the header and body of the first entry in its `views` that accepts the controller's configuration, a named one before an unnamed one. `ViewParts.gutterWidths` measures the week number and timeline columns the header and body share. The `interaction` and `callbacks` a header or body takes override the ones on `KalenderView`. `VerticalConfiguration` and `HorizontalConfiguration` are the abstract bases of the body and header configurations for the two axes.

### State

State reaches widgets through the `InheritedWidget` providers in `lib/src/models/providers/kalender_provider.dart`, one per value, plus `GutterWidths`, which `KalenderView` fills from `ViewParts.gutterWidths`. The providers are not exported. `KalenderScope` in `kalender_scope.dart` is the public accessor, one static per value in the shape of `MediaQuery`. Add an accessor there when a provider gains something an app should reach.

### Events

- `KalenderEvent` is extended to attach data. `start` and `end` are UTC. `floatingStart()` and `floatingEnd()` give the calendar position.
- A subclass overrides `copyWithData`, `==` and `hashCode`. `copyWithData` is `@mustBeOverridden`. `carryOver` reapplies `id`, `interaction`, `multiDayRule` and `isAllDay` afterwards, so a subclass never forwards them.
- `layoutEquals` returns true when two events occupy the same space on screen. The day body lays out again only when an event fails it.
- `EventInteraction` holds the per-event permissions.

### Controllers

- `KalenderController` drives the `KalenderView`s built on it: navigation, `visibleDateTimeRange`, `visibleEvents`, `selectedEvent`, `selectedRange` and `openDayOverlay`. It holds the active `viewConfiguration` and `location`, and owns the `ViewController` built from them.
- `EventsController` is the abstract store. `DefaultEventsController` is the one apps use.
- The calendar never selects a day on its own. An app selects from the callbacks.

### Dates and timezones

Events hold instants as UTC `DateTime`. Layout and view coordinates are `FloatingDateTime` and `FloatingDateTimeRange`, which carry the DST-safe arithmetic. `FloatingDateTime.fromExternal(dateTime, location: location)` converts for display. `Location` comes from the `timezone` package.

### Strategies

`EventLayoutStrategy.createDelegate` returns an `EventLayoutDelegate`, and `MultiDayLayoutStrategy.generateFrame` returns a `MultiDayLayoutFrame`. The bases stay open so an app can extend them. A strategy compares on `runtimeType` rather than `other is X`, or a subclass compares equal to what it extends. `EventSnapStrategy` follows the same rule.

A new field on a configuration or strategy is included in `==` and `hashCode`. A new function field on a configuration or strategy waits for the decision in [ROADMAP.md](ROADMAP.md).

### Components

`TileComponents` and `ScheduleTileComponents` hold the event tile builders, with defaults in `lib/src/widgets/components/default_tile_components.dart`. `KalenderComponents` holds the rest, one class per view. Every builder takes a `BuildContext` first and resolves its styles from `KalenderTheme.of(context)`. Only `tileBuilder` is required.

### Errors

Asserts are the only error handling: provider lookups and input validation, such as a `KalenderTimeRange` whose start is after its end. There are no exception classes.

## Versioning and migration

The minor version is the breaking slot until 1.0.0. Breaking changes are batched into as few releases as possible.

### Deprecations

- Deprecate only when the old member still gives a correct answer. A member that compiles and does nothing is worse than a compile error.
- The window is one minor release. A member deprecated in one minor release is removed in the next. Do not extend it or remove early.
- Every `@Deprecated` message names the replacement and the removal version. Check with `grep -rn "@Deprecated" lib/`.

```dart
@Deprecated('Use spansMultipleDays, which takes a location. Will be removed in 0.25.0.')
```

Some changes cannot be deprecated and go straight into a breaking batch with a migration entry:

- Turning a getter into a method of the same name. Dart rejects declaring both.
- Adding a named parameter to a method that subclasses override, optional or not. An override must accept every named parameter its supertype declares.
- Adding a member to a public mixin or abstract class, or narrowing what it can be applied to.
- Changing a function typedef's signature.

### Recording a change

- A deprecation gets a `### Deprecations` changelog entry naming the removal version.
- A breaking change gets a `### Breaking Changes` entry and a section in [MIGRATION.md](MIGRATION.md) with before and after code. `### Behavior Changes` is for code that still compiles and renders differently. Keep the two headings apart.
- Changelog entries are one line each and say what changed. The reasoning goes in the pull request.
- An entry for a change that resolves an issue ends with a link to the issue: `[#645](https://github.com/werner-scholtz/kalender/issues/645)`.
- Until the version is tagged, amend the existing entries rather than appending.

### Automating a migration

Ship a fix for everything that can carry one. Fixes live in `lib/fix_data/fix_*.yaml` and ship inside the package, so `dart fix --apply` in a user's project applies them. The format is at https://dart.dev/go/data-driven-fixes.

A fix can rename a class, typedef, mixin, enum, constructor, method, getter, setter or field, and rename, add or remove a named parameter. `addParameter` with an `argumentValue.expression` derives a new argument from an old one, so `dateTimeRange: r` can become `start: r.start, end: r.end`. A fix cannot rewrite the body of an override or reshape an override's parameters, and a type change with no rename gives it nothing to trigger on, so rename the parameter alongside the type change.

What a fix reaches, measured against a subclass overriding a `@mustBeOverridden` member:

| Change | Call sites | Override signature | Override body |
| --- | --- | --- | --- |
| `rename` of a method | yes | yes | not applicable |
| `renameParameter` | yes | yes | no, references are left undefined |
| `addParameter` with `removeParameter` | yes | no, reported as `invalid_override` | not applicable |

- A `renameParameter` reaches only the element it names. Give each function and method an app calls or overrides its own transform.
- A `renameParameter` on a constructor does not reach a subclass's `super.` parameter.
- A renamed extension member is rewritten only where the extension is applied explicitly, not in `context.oldName`. Keep the old member deprecated so the analyzer finds the call sites.
- `date` is the day the pull request merged.
- Every fix has a fixture pair in `test_fixes/<name>.dart` and `<name>.dart.expect`, checked by `dart fix --compare-to-golden test_fixes`. `dart fix --apply test_fixes` rewrites the inputs, so restore them with `git checkout -- test_fixes/` after one.
- A fixture for a fix that derives an argument from another passes an expression, not a variable, so the expected output shows the expression copied into each new argument.

Say in the migration guide which edits the fixes leave to the reader.

### Before 1.0.0

Audit before tagging it:

- `grep -rn "TODO" lib/`. Each is a decision still owed, held for a breaking window.
- `grep -rn "@Deprecated" lib/`. Nothing may be past its removal version.
- Function fields included in `==`. A closure written inline is a new function on every build. [ROADMAP.md](ROADMAP.md) carries the list and the options.

## Releasing

Publishing is triggered by a tag. The first change of a release adds the `## <version>` changelog heading. The release pull request bumps `version` in `pubspec.yaml`. Merge it to main, then tag the merge commit:

```bash
git tag -s v<version> -m v<version> && git push origin v<version>
```

`publish.yml` refuses a tag that is not on main or on the matching release branch, does not match `pubspec.yaml` or has no changelog heading. It then analyzes, tests, runs `tool/pin_release_links.dart <tag>` and publishes. The pinning rewrites the links in `README.md`, `example/README.md`, `CHANGELOG.md` and `doc/*.md` to the tag, inside the runner only, so the pub.dev pages link to the documentation they shipped with and the repository keeps its relative links. Preview it locally by running the script with any tag and restore with `git checkout -- README.md example/README.md CHANGELOG.md doc/`.

Once the release is on pub.dev, `site.yml` rebuilds the live demo from it, see [Site and benchmarks](#site-and-benchmarks).

A pre-release takes a `-dev.N` suffix, as in `v<version>-dev.1`. A patch for an older release goes on `release/<major>.<minor>.x`, made from its tag with `git branch release/<major>.<minor>.x v<major>.<minor>.0` and pushed. Its fixes land on main first, with their changelog entries under the patch's `## <version>` heading, and are cherry-picked onto a branch from it. A release branch made from a tag older than 0.35.0 also needs the `publish.yml` change that accepts a tag on it. The release pull request bumps the version, adds the changelog heading and targets the release branch. Tag the merge commit on that branch.

`.pubignore` keeps `AGENTS.md`, `ROADMAP.md`, the tests, examples and tools out of the archive. `flutter pub publish --dry-run` lists what ships.

## Site and benchmarks

`site.yml` publishes the [live demo](https://werner-scholtz.github.io/kalender/) and the [benchmarks dashboard](https://werner-scholtz.github.io/kalender/dev/bench/) to GitHub Pages. There is no `gh-pages` branch. It runs after a release is published, after a benchmark run on main, after a usage run, when `benchmark/dashboard/` or `site.yml` changes on main, and by hand.

- The demo is built from a release once `publish.yml` has published it. A dev release keeps the current demo, and a patch for an older minor version rebuilds the newest release.
- To publish the demo from another ref, run the Site workflow from main with `demo_ref` set, for example to `main`. The next release replaces it.
- Every other run reuses the last demo build from the Actions cache. It builds the latest release instead when the cache has expired or was made before that release.
- The dashboard is `benchmark/dashboard/index.html`, published from main. The release dates for its usage charts are read from pub.dev when the site is built.

`performance_profiling.yml` runs the micro-benchmarks in `benchmark/` and the frame profiling in `examples/testing/`. It runs on pushes to main that touch the package or the benchmarks, and on pull requests labelled `profile`. Each run is compared with the stored results, and the comparison is posted on the pull request. On main the run, with the Flutter version from `.fvmrc` and the runner's CPU model, is added to `data.json` on `refs/benchmarks/data`.

`usage_metrics.yml` runs `tool/usage_metrics.dart` daily and adds the pub.dev likes, points and 30-day downloads and the GitHub stars, forks, watchers, open issues and open pull requests to `usage.json` on `refs/benchmarks/data`. With a `TRAFFIC_TOKEN` secret, a fine-grained token with read access to the repository's Administration, it also records the daily views and clones, and the run fails after storing the file when the token is rejected. The two workflows push from the same concurrency group, and each keeps the other's file.

`refs/benchmarks/data` is outside `refs/heads`, so a clone does not download it:

```bash
git fetch origin refs/benchmarks/data && git show FETCH_HEAD:data.json
git show FETCH_HEAD:usage.json
```

Results are stored by series name. Renaming a benchmark starts a new series unless the names in `data.json` are changed to match.

## Documentation

- [README.md](README.md): features, quick start and links.
- [doc/README.md](doc/README.md): the guide index. A new public API rarely needs a new guide section.
- [CHANGELOG.md](CHANGELOG.md): what changed, one line per entry.
- [MIGRATION.md](MIGRATION.md): what to do about it, with before and after code.
- [ROADMAP.md](ROADMAP.md): why it was decided that way. An item that has an issue links it.

A guide links to a class through its pub.dev API page, not a `lib/src` URL. Every fenced Dart block in `README.md`, `example/README.md` and `doc/*.md` needs a directive comment, and `tool/analyze_doc_snippets.dart` documents them.

## Change process

A change moves through: branch, change with tests, `dart tool/check.dart --quick`, a review by the `reviewer` agent with no context from the author, fixes, `dart tool/check.dart`, a draft pull request, CI, a second review by the owner, fixes, ready for review, merge. The `change` skill runs it.

The reviewer names a tier, defined in [reviewer.md](.claude/agents/reviewer.md).

Two review rounds at most. Findings the author does not fix are listed on the pull request under "Left on purpose" with a reason each.

## Commits and pull requests

- Subject: `type: what changed`, lower case, no period. Types in use: `feat`, `fix`, `docs`, `refactor`, `test`, `chore` and `ci`. A breaking change takes `!`, as in `refactor!:`.
- Body: one line per change, saying what was done. No reasoning and no test counts.
- A pull request body says what changed and what it means for the package, followed by the Review block from the `change` skill: tier, checks run, public API changes, review rounds and the left-on-purpose list. Pull requests merge with a merge commit.
- A pull request that resolves an issue has `Fixes #<number>` on a line of its own in the body, one line per issue. GitHub links the two and closes the issue when the pull request merges into main. It ignores the keyword while the base is another branch, such as a branch below it in a stack or a `release/` branch, so check the issue after such a pull request merges. One that covers part of an issue has `Part of #<number>`, which leaves the issue open.
- Dependent pull requests are grouped in a GitHub stack. Merging one retargets the ones above it.
