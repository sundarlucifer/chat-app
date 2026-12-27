# Code guidelines

Dart and Flutter conventions for this repo. Product behavior is in `PRD.md`
and `ALIGNMENT.md`; git conventions are in `GIT_GUIDELINES.md`.

## Lints and formatting

- `analysis_options.yaml` includes `very_good_analysis`, with
  `public_member_api_docs` disabled.
- Code passes `dart format` and `flutter analyze` with no issues.
- Fix the code rather than adding `// ignore`. An ignore needs a comment
  saying why.

## Structure

- `lib/<feature>/{data,bloc,ui}` for `auth`, `friends`, `chat`, `push`.
  Code shared by features goes in `lib/core/<area>/` (e.g. `theme`,
  `widgets`, `db`, `router`, `config`).
- Dependencies point one way: `ui` → `bloc` → `data`.
- Only `data` imports Supabase, Drift or Firebase. Blocs and widgets get
  app-owned models and exceptions, never SDK types or Drift rows.
- A feature uses another feature only through its repositories.
- Files are `snake_case`, one public class per file where practical.

## Web

- Web is for development only (Q78). The app must still start in a browser:
  guard Android-only code, such as push, with `kIsWeb`.

## State management

- Cubit by default. Use a Bloc when event ordering or concurrency matters
  (e.g. outbox, paging, search as you type).
- State classes are immutable, `sealed` where the states are distinct, and
  use `equatable`.
- Blocs don't take a `BuildContext` and don't depend on other blocs; share
  data through repository streams.
- Cancel stream subscriptions in `close()`.

## Dependency injection

- `RepositoryProvider` and `BlocProvider`, with constructor injection. No
  `get_it` or other service locator, and no mutable global singletons.
- Objects needed outside the widget tree are built in `main()` and passed
  through constructors. The FCM background handler runs in its own isolate
  and builds its own dependencies.
- Provide signed-in dependencies under the signed-in subtree, so logout
  disposes them.

## Navigation

- `go_router`, with routes defined in one place. Session redirects live in
  the router, not in screens.
- Pass IDs in routes, not model objects, so a push can open any screen from
  a cold start.

## Theme and UI

- `ThemeData` is built from `design/tokens.md` in `lib/core/theme/`. Tokens
  with no `ColorScheme` or `TextTheme` slot go in a `ThemeExtension`.
- Outside `lib/core/theme/`, no color literals, `Colors.*` (except
  `Colors.transparent`), font families or ad-hoc `TextStyle(...)`. Read from
  `Theme.of(context)`; adjust a theme style with `copyWith`.
- Shared spacing and radii are named constants in the theme. A dimension
  used by one widget can be a named constant in that widget.
- A value missing from the tokens is added to the theme and to
  `design/tokens.md`.
- Reuse shared widgets before writing a new one. Extract widget classes, not
  `_buildX()` methods.
- Layouts must not overflow with the keyboard open or with large system text.
- Icon-only buttons have a tooltip or semantic label; tap targets are at
  least 48x48 dp.
- Strings are hard-coded English (PRD 4.4).

## Errors and logging

- `data` turns SDK exceptions into app exceptions. No empty `catch`.
- UI text for failures follows PRD 4.5; never show exception text.
- Log only through the app logger, never `print` or `debugPrint`, and never
  message text, passwords or codes (PRD 4.3).

## Testing

- A failing test comes first (PRD 4.8).
- `test/` mirrors `lib/`; shared fakes and helpers are in `test/helpers/`.
- `mocktail` for mocks, `bloc_test` for blocs and cubits.
- Repository and database tests use an in-memory Drift database.
- No real network, and no real delays: inject the clock and use `fake_async`
  or `tester.pump`.

## Packages and generated code

- Add a package only when a story needs it, and name it in the PR
  description. Commit `pubspec.lock`.
- Code generation is for Drift only (no `freezed` or `json_serializable`).
  Commit the generated files; never edit them by hand.
