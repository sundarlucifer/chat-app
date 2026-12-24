# chat-app

A 1:1 chat app in Flutter, Android first. The spec is in `PRD.md`.

## Local backend

Needs Docker and the Supabase CLI. Run these from the repo root.

```sh
supabase start           # first run downloads the images
supabase status -o env   # URLs and keys
supabase stop            # data is kept
```

Copy `config/example.json` to `config/local.json` (untracked) and set
`SUPABASE_ANON_KEY` to the `ANON_KEY` from `supabase status -o env`. Then run the app
on an emulator:

```sh
flutter run --dart-define-from-file=config/local.json
```

The emulator reaches the host's API at `http://10.0.2.2:54321`.

### Reading codes

The local stack sends no real email. Verification and password reset codes
arrive in the mail catcher at <http://127.0.0.1:54324>.

Settings and email templates are in `supabase/`. After changing them, run
`supabase stop` and `supabase start`.

## Tests

```sh
./tool/check.sh      # format, analyze, Dart tests, coverage gate
supabase test db     # pgTAP tests in supabase/tests, needs the stack running
```

`supabase db reset` rebuilds the local database from the migrations.
