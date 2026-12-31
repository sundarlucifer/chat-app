# Deploying to hosted Supabase

Run everything from the repo root, in your own terminal. When a command asks
for confirmation, read the target and the change before answering. `<project-ref>` is the hosted project's reference.

## Before the first deploy

- A hosted project on Postgres 17 (`db.major_version` in
  `supabase/config.toml`), with these creation options: Data API on, automatic
  grants for new tables off, automatic RLS on.
- `supabase login`, then `supabase link --project-ref <project-ref>`.
- `config/hosted.json` (untracked): `config/example.json` with the hosted
  project's URL and publishable key. Also
  `config/fcm-service-account.json` (`SETUP.md`, "Push notifications").
- A Gmail account with 2-step verification and an app password (Q6).

`db push`, `migration list` and `db query` target the **local** stack unless
given `--remote`. Check the `Target:` line of every command.

## Deploy

### 1. Migrations

```sh
supabase db push --remote --dry-run
supabase db push --remote
supabase migration list --remote    # every local version has a remote one
```

### 2. Edge Function

```sh
supabase functions deploy push
```

`verify_jwt = false` comes from `supabase/config.toml`.

### 3. Push secrets

```sh
./tool/hosted_push_secrets.sh
```

It shows the target project and what it will change, and asks once, for both the
function secrets and the Vault secrets: type `yes`. The CLI's own prompts are
skipped (`--yes`), because the one for the Vault statement would show the
secret. It then makes a new shared secret, sets `PUSH_FUNCTION_SECRET` and
`FCM_SERVICE_ACCOUNT` on the function, and creates or replaces the Vault secrets
`push_function_url` and `push_function_secret`. The values only pass through a
temporary directory that it deletes.

Run it again to rotate the secret. If it fails, run it again: each run sets both
copies to one new value. Don't paste its output anywhere without reading it
first. The secrets in `supabase/functions/.env` are for local only.

### 4. SMTP

In the dashboard, Authentication > Emails > SMTP Settings. The app password is
typed there and nowhere else.

| Setting | Value |
|---|---|
| Custom SMTP | on |
| Host, port | `smtp.gmail.com`, `465` |
| Username, sender email | the Gmail address |
| Password | the Gmail app password |
| Sender name | `Dusk Chat` |

### 5. Auth settings and email templates

```sh
supabase config diff    # read-only
supabase config push    # shows the changes, default answer is no
```

Before answering yes, check that only `auth` settings change and that nothing
under `auth.email.smtp` does. Settings that `supabase/config.toml` doesn't
declare (SMTP, rate limits, site URL) are left as they are.

Then, in Authentication > Emails, compare each template's subject and body with
these, and paste the file's contents if they differ:

| Dashboard template | Subject | Body |
|---|---|---|
| Confirm signup | Your verification code | `supabase/templates/confirmation.html` |
| Magic link | Your verification code | `supabase/templates/magic_link.html` |
| Reset password | Your password reset code | `supabase/templates/recovery.html` |

## Settings checklist

`supabase config diff` lists no `auth` row with class `update`, and:

- [ ] `otp_expiry` is 3600 (Q46). Confirmed on hosted on 2026-12-30.
- [ ] Anonymous sign-ins are off. Confirmed on hosted on 2026-12-30.
- [ ] Email confirmation is on.
- [ ] Code length is 6.
- [ ] Minimum password length is 8.
- [ ] Minimum interval between emails is 60 seconds (the app's resend
      countdown).
- [ ] Email rate limit is 30 per hour.
- [ ] Custom SMTP is as in step 4.
- [ ] The three templates show a code and no link.

## Checks after a deploy

Use addresses whose inbox you can read.

1. Run the app against hosted:
   `flutter run --dart-define-from-file=config/hosted.json`.
2. Sign up: a 6-digit code arrives (look in spam too), it verifies, and account
   details can be finished.
3. Sign up with a second address, verify it, and close the app before finishing
   account details. Sign up again with the same address: a code arrives again
   (the `magic_link` template). Finish account details.
4. Make the two accounts friends and send a message. Then check that the
   database reached the function, in the SQL editor:

   ```sql
   select status_code, content, created
   from net._http_response order by created desc limit 5;
   ```

   `200` is success, also when the recipient has no push token. `401` means
   the two copies of the secret differ, so run step 3 of the deploy again.
   `500` means the push failed: see the `push` function's logs in the
   dashboard. No row means the Vault secrets are missing.
