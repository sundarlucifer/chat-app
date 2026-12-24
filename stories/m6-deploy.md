## S-41: Hosted Supabase
Labels: area:infra, needs-user
Blocked by: S-1 to S-40
Read: PRD 4.1; Q2, Q6, Q46, Q71
Needs user: hosted Supabase project, Gmail account with app password.

Scope:
- Apply migrations, deploy the Edge Function, set secrets and the trigger's URL and shared secret per environment.
- Auth settings and code email templates matching local; Gmail SMTP.
- Deploy runbook with a settings checklist.

Acceptance:
- [ ] A signup on hosted receives a code by email and verifies.
- [ ] `otp_expiry` is confirmed as 3600 on hosted and recorded in the runbook.
- [ ] A message insert on hosted reaches the Edge Function.
- [ ] No hosted secret is in git.

Covers: AU6 (hosted)

## S-42: Signed release APK
Labels: area:infra, needs-user
Blocked by: S-41
Read: PRD 4.1; Q42
Needs user: release signing key and its backup.

Scope:
- Release signing from files outside git; build command with the hosted config.
- Runbook for building and sharing an update.

Acceptance:
- [ ] A signed release APK installs and reaches the hosted project.
- [ ] A second build installs over the first and keeps data.
- [ ] Keystore and passwords are not tracked by git.

Covers: XC1, XC7

## S-43: Real-phone checklist
Labels: area:infra, needs-user
Blocked by: S-42
Read: PRD 3.5, 4.1, 4.8; Q3, Q4, Q62
Needs user: a real Android phone.

Scope:
- Checklist document: killed-app and background push, lock screen, OEM battery behavior, real network switching, dead Wi-Fi, API 29 and pre-13 permission paths where a device is available.
- The user runs it before inviting the friend; bugs become new issues.

Acceptance:
- [ ] The checklist exists with steps and expected results.
- [ ] Every item is marked pass, fail with an issue link, or not testable with the reason.

Covers: PN5, PN7
