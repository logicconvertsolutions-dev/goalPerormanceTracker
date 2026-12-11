# Build phases

One phase per Claude Code session. `/clear` between phases. Do not start a phase
before its predecessor's DoD is green — RLS bugs are cheap now and expensive later.

**Status as of 2026-08-31: P0 through P7 shipped as planned below. P8
through P11 followed as unplanned post-launch iteration** — real bugs and
feature requests surfaced by QA, security review, and early use, not phases
anyone scoped in advance. They're documented after P7 rather than folded
into this file's phase structure, because that structure stopped being how
work actually got sequenced once the app was live. See
`docs/02-data-model.md` for the schema those four produced.

## P0 — Foundation (0.5 day) — ✅ done
Next.js 14 + TS strict + Tailwind + shadcn scaffold · `supabase init` ·
`CLAUDE.md` + `.claudeignore` · CI skeleton (typecheck, lint, build) ·
design tokens in `tailwind.config.ts` · fonts.
**DoD:** `npm run dev` renders a styled placeholder; CI green.

## P1 — Schema, hierarchy, RLS (2–3 days) — ✅ done ← the load-bearing phase
All tables, enums, indexes · `organizations` + same-org trigger · closure trigger
with cycle guard · `daily_metrics` + dirty queue + drain function + pg_cron jobs ·
`private` helper functions incl. `effective_target` · every policy · seed script
with two orgs · full pgTAP suite from `docs/05-testing.md` including the
`daily_metrics` fuzz test.
**No UI in this phase.** If you are tempted to build a screen, you are stalling.
**DoD:** pgTAP green, advisors clean, `npm run types` emits `types/database.ts`,
and a 500k-row seed produces a roster in under 300 ms.

## P2 — Auth, account, and shell (2–3 days) — ✅ done
Every screen in `docs/09-account-and-auth.md`: login, magic link, accept-invite,
onboarding, forgot/reset password, MFA setup with recovery codes, profile,
settings, logout, `/team/invites`, `/team/members`, `/admin/orgs`. Plus the app
shell — bottom tab bar on mobile, left rail on desktop — and route guards.
**DoD:** E2E test 1 passes; a leader cannot reach `/team` without MFA; an
associate hitting `/team` is redirected, not 403'd.

## P2.5 — Contacts and follow-ups (1–2 days) — ✅ done ← do not skip this
`contacts` table and find-or-create on log · `follow_up_on` · the `/today`
callback queue with snooze and mark-done · back-dating on `/log` · contact
detail with full history.
**This is the product's reason to exist** (see `docs/10-journeys.md`). Shipping
logging without follow-ups gives you a spreadsheet with a login page.
**DoD:** log a call with "call back Monday", see it on `/today` on Monday, tap
through to a pre-filled log form.

## P3 — Associate logging + import (2 days) — ✅ done
Quick-log screen · CRUD for all four logs · spreadsheet import with dry-run
(creates contacts from the workbook's name column) · offline queue + PWA
manifest · golden-file test against the real workbook.
**DoD:** log a call on a phone in five taps; the P3 half of the golden-file test
is green — imported workbook produces `daily_metrics` and derived values equal to
the workbook's Dashboard tab. No dashboard UI required for this.

## P4 — Associate dashboard + list filters (2 days) — ✅ done
Per `docs/08-screen-specs.md`: the shared `<FilterBar>` with URL search-param
state, KPI cards, the five charts, and filters + summary strips on the call,
appointment, sales, and recruiting lists.
**DoD:** the P4 half of the golden-file test is green — the rendered dashboard
displays the numbers P3 already proved correct; axe-core clean on `/dashboard`.

## P5 — SMD dashboard (2 days) — ✅ done
`team_week_summary` and friends · roster with sort/filter/colour bands · agent
multi-select and date filters · Summary/Daily view toggle · filter-to-one-agent
view reusing the P4 dashboard components · quiet-agent list · org-default and
per-agent target management · CSV export.
**DoD:** E2E tests 2 and 3 pass; roster under 300 ms at seeded scale.

## P5.5 — Notifications (1 day) — ✅ done
The three emails in `docs/09-account-and-auth.md` (evening nudge, Sunday summary,
Monday SMD digest), per-user toggles, one-click unsubscribe, and the SMD's
per-agent Nudge button. Rate limits enforced server-side, not in the UI.
**DoD:** each email sends once, respects the toggle, and never fires on a day the
person already logged.

## P6 — Admin + hardening (1 day) — ✅ done
Agent lifecycle, upline moves, audit viewer · security headers · rate limits ·
retention job · export/delete · privacy notice · `docs/incident-response.md` ·
restore drill.
**DoD:** the pre-launch gate in `docs/04-security.md`.

## P7 — Pilot — ✅ instrumentation shipped
Deepak + 2 associates for two weeks before the SMD ever sees it. Instrument
**daily active loggers**, not signups. If fewer than 2 of 3 log on 8 of 10
working days, the problem is the logging flow — fix P3, do not build features.
`/admin/pilot` (built this phase) is that instrument: daily active-logger
status per org over the last 10 working days, red-flagged under the 8-of-10
threshold. Whether the pilot itself has run, and with what result, is
Deepak's call to report — this file only tracks that the tool exists.

---

## P8 — Recruiting vocabulary + org branding (unplanned)
`recruit_status` enum gained values beyond the original five (see
`docs/02-data-model.md`) to match how recruiting conversations actually
progress, plus an org logo with a size cap. Small, single-migration scope —
never got its own multi-day plan the way P0–P7 did.

## P9 — Contacts phone, team roster, and a security pass (unplanned)
Six migrations, largely QA- and security-review-driven rather than planned
feature work:
- `contacts.phone` added — the original P1 schema deliberately omitted phone
  to keep PIPEDA surface small; revisited and added as mandatory once contact
  import needed it to de-duplicate people reliably.
- `team_roster` + `agent_training_reminders` — lets an SMD add prospective
  team members to a roster before they're invited, with training-reminder
  nudges for people who haven't accepted yet. New concept not in the original
  two-tier (agent / contact) data model.
- Three security-fix migrations closing gaps a CSO-style audit found:
  cross-org scoping holes in `admin_move_agent` / `admin_reactivate_agent`
  and `team_roster` read/write, and a rate-limit race in the nudge and
  training-reminder RPCs. Precise before/after for each is in
  `docs/04-security.md`.

## P10 — Feedback, terms acceptance, and a round of UX fixes (unplanned)
One migration set plus a batch of product/UX requests, not a planned
multi-day phase:
- `feedback` table + `/feedback` (account menu, every role) and
  `/admin/feedback` (list + status) — bug/issue/feature reports, emailed to
  every active admin via the existing Resend `sendEmail()` path.
- `agents.terms_accepted_at` + `/terms` (content) + `/terms/accept` (one-time
  gate for pre-existing agents, same shape as the MFA gate) — the accept-invite
  checkbox previously gated only the client submit button and recorded
  nothing; `acceptInvitation()` now rejects a missing agreement server-side
  (`z.literal(true)`) and stamps the timestamp itself for new agents.
- `/team/members`'s "Team roster" card retitled to "Team {org name}".
- `PageHeader` stacks title/actions vertically below `sm:` instead of forcing
  a `shrink-0` action row beside the title — fixes header buttons overflowing
  on `/contacts` (and every other page using the shared header) on narrow
  screens.
- `DailyBreakdownTable` (both `/dashboard`'s and `/team`'s Activity views)
  gained a Total row/card.
- `/login` copy de-emphasized "log calls" for generic performance-tracking
  language.
- Log Call: `ContactPicker` gained an `onSelect` callback and
  `searchContactsAction` now returns each contact's most recent call source;
  picking an existing contact with a known source auto-fills and collapses
  the Source field (with a "Change" escape hatch) instead of asking again.
- Meeting Notes: appointment `appt_type` moved out of the Details column into
  the Actions column, alongside the follow-up line, so the sheet shows what
  was actually done (e.g. "Solutions Presented").

No RLS/security-fix work this round — see `docs/04-security.md` if that
changes.

## P11 — Admin/org detachment, agent email change, and email-delivery bug fixes (unplanned)
Three migrations plus a batch of product requests, not a planned multi-day
phase. The largest structural change since P2's original shell design — see
`docs/09-account-and-auth.md`'s "Admin is not part of any organization" for
the full narrative:
- `agents.org_id`/`upline_id` are now nullable, but only for `role =
  'admin'` — enforced by two new check constraints, not just app code.
  Existing admins (and any of their own direct reports) were backfilled to
  match. Promoting an agent to admin nulls both columns and surfaces any of
  their direct reports as top-level; demoting one back out requires picking
  an org for them to rejoin. `invitations.org_id` got the same nullable
  treatment (an admin inviting another admin has no org to stamp it with),
  and `feedback.org_id` too (an admin can still submit feedback, unlike
  every other owner-scoped table, which stays raising-on-null — that's what
  keeps admin from ever logging activity of their own).
- Caught in the same pass, before it shipped as a live bug: `admin_move_agent`
  / `admin_reactivate_agent` / `admin_hard_delete_agent` / `admin_set_agent_role`
  all used "target agent's `org_id` is null" as their not-found check —
  which a real admin row now legitimately trips. Re-keyed to check row
  existence directly.
- Admin's nav is now a distinct set (Orgs · Agents · Audit · Pilot ·
  Feedback) that *replaces* the associate/leader tab bar/rail instead of
  extending it, and `requireLeader()` no longer admits admin — every
  `/team/*` screen is SMD-only now, admin's tools are entirely under
  `/admin/*`.
- `/admin/agents/[agentId]` (new) — a per-agent record page, reached by
  clicking an agent on `/admin/agents`, with a "change email" action:
  admin proposes a new email, the agent confirms it via a mailed link
  (`/confirm-email-change/[token]`, no login required) before it actually
  takes effect in `auth.users`/`agents.email`. New `agent_email_changes`
  table, same hashed-token/service-role-only shape as `invitations`.
- **Bug fix:** `provision_org` (admin's "New organization" form) only ever
  created the org and a hashed invitation row — it never sent the SMD their
  invite email. The Server Action now sends it, reusing the same
  `inviteEmail()` template `/team/invites` uses.
- **Bug fix:** the feedback-to-admins notification (`/feedback` →
  every active admin) used `Promise.all` across all admin recipients — one
  bad/bouncing address failed the whole batch silently. Switched to
  `Promise.allSettled` so one admin's delivery failure can't sink everyone
  else's.
- `team_roster` members are now automatically enrolled in a Wednesday/
  Saturday training-reminder email (`auto_reminders_enabled`, default
  `true`) the moment an SMD adds them — new `team_roster_reminder_log`
  table for idempotency, independent of the existing manual "Send reminder"
  button and its 7-day cooldown.
- Removed the "Audit" quick-link from the SMD's My Team page button row
  (product request; `/team/audit` itself is unchanged, just no longer a
  one-click nav item there).

No security-audit-driven work this round (P11c's not-found fix was
self-caught during the org_id migration, not an external finding) — see
`docs/04-security.md` if that changes.

## P13 — Contact phone reversed again, daily reminders, self-delete removed (unplanned)
Three migrations, all product-requested bug fixes rather than planned feature
work — see `docs/02-data-model.md`'s "P13" section for full detail:
- `contacts.phone`/`phone_normalized` dropped again (reversing P9a), taking
  any existing phone data with them; `contacts.notes` added in its place,
  captured on Add contact and searched from `/contacts` alongside name.
  Every create/import path (manual, device Contact Picker, Excel importer)
  no longer asks for, shows, or stores a phone number.
- `nudge_agent()` / `send_training_reminder()` / `send_roster_training_reminder()`
  cooldown shortened from 7 days to 1 day (same atomic P9f/P9e shape, just a
  shorter interval) — SMDs asked to be able to nudge/remind daily instead of
  weekly. The automatic Wednesday/Saturday roster reminder (P11a) is
  unaffected.
- `delete_my_account()` and its `/settings` "Delete my account" button
  removed outright — confirmed unreferenced elsewhere before dropping.
- `/logs`' Calls tab gained a Source filter (same enum as Log a call's
  Source field), client-driven via a small `CallsSourceFilter` so it
  actually re-queries on change (unlike `/appointments`' plain-form status
  filter).

## P14 — Bulk-load-safe notification pipeline + GitHub Actions retired (unplanned)
One migration, driven by a live incident: an associate's 7pm evening_nudge
was silently dropped because GitHub Actions' `schedule:` trigger (explicitly
best-effort) skipped the exact 15-minute window it needed. Investigating
that surfaced a second, bigger problem: the per-agent send path did "who's
due" and "send everyone's email" inside one HTTP request, which would also
break outright at real scale (thousands of agents, sequential per-recipient
Resend calls, one serverless function's execution-time limit). Product
decision on top of both fixes: no more dependency on GitHub Actions for
scheduling at all, so there's exactly one place (pg_cron, inside Postgres)
where every recurring job in this product lives and gets maintained — see
`docs/02-data-model.md`'s "P14a" section for the full design.
- `private.enqueue_due_notifications()` (pg_cron, every 5 min, pure SQL) +
  a `pgmq` queue (`notification_sends`) + `/api/cron/notifications/drain`
  (pg_cron → `pg_net` → bounded-batch Resend `/emails/batch` sends) replace
  the old per-agent loop in `src/app/api/cron/notifications/route.ts` for
  evening_nudge/sunday_summary/monday_digest.
- `notification_log` gained `status`/`attempts`/`last_error` — a row now
  means "claimed," not "confirmed sent," now that claiming and sending are
  two different processes.
- `src/lib/notifications/eligibility.ts` (`agentsDueNow`) is deleted —
  reimplemented as SQL inside `enqueue_due_notifications()`, since that's
  now the only place it runs. `window.ts` stays — `kindsInWindow`/
  `isRosterReminderWindow` are still used by the roster/auto-nudge paths
  that didn't move onto the queue — but both were widened from an exact
  15-minute slot to the same self-healing "any time from the target hour
  through end of local day" shape `enqueue_due_notifications()` uses.
- team_roster auto-reminders (P11a) and `auto_call_nudges` (P12a) keep
  their original request-per-tick logic, unbatched, in the same (now much
  smaller) route — neither is bounded by the full agent base, so neither
  needed the queue. What changed for them is only the trigger.
- **GitHub Actions retired entirely**: `.github/workflows/notifications-
  cron.yml` is deleted. A new `private.ping_legacy_notifications()` (pg_cron,
  every 5 min) now triggers the roster/auto-nudge route instead, sharing
  the same `private.ping_app_route()` helper and Vault secrets
  (`app_base_url`, `cron_secret`) as the drain-route pinger. No scheduled
  job in this product depends on GitHub Actions anymore — all of them are
  pg_cron, alongside `daily_metrics`' own three jobs.
- Manual, un-migrated follow-up: two Vault secrets (`app_base_url`,
  `cron_secret`) must be created once via the SQL editor before either
  ping function does anything — see the migration file's own trailing
  comment. Until then both no-op harmlessly on every tick; `enqueue-due-
  notifications` keeps claiming and queuing regardless, so nothing is lost,
  it just doesn't go out yet.

**P14b, found at go-live: `ping-notification-drain`'s schedule never fired.**
P14a scheduled it as a 6-field pg_cron sub-minute schedule (`*/30 * * * * *`,
"every 30 seconds"). Accepted without error by `cron.schedule()`, but
Supabase's managed pg_cron scheduler only evaluates jobs at whole-minute
boundaries — the job sat active with zero rows in `cron.job_run_details`
ever, while the pre-existing once-a-minute `drain-metrics` job kept firing
normally the whole time. Rescheduled to a standard 5-field once-a-minute
cadence, same shape as every other cron job in this project.

**P14c: `evening_nudge` widened to all 7 days (product decision).**
Previously weekdays only. Sunday from 19:00 local can now independently
qualify an associate for both `evening_nudge` and `sunday_summary` in the
same enqueue tick — accepted as a deliberate outcome, not a bug, since the
two serve different purposes and each has its own `notification_log` dedup
key. Required restructuring `enqueue_due_notifications()`'s `candidates`
CTE from a single-kind `case` expression (structurally one kind per agent)
to a cross join against the three kinds, each with an independent
condition. `auto_call_nudges` (P12a) inherits the same 7-day window since
it reuses `kindsInWindow('evening_nudge')` rather than a separate schedule.

**P14d: `/settings` notification toggles filtered by role.** All three
toggles (evening nudge, Sunday summary, Monday team digest) previously
showed to every non-admin agent, even though the backend only ever fires
evening_nudge/sunday_summary for associates and monday_digest for
leaders/admins — an associate could see and toggle "Monday team digest"
even though it could never reach them. Display-only fix
(`NotificationToggles` now takes a `role` prop and filters); the backend
eligibility was already correct.

## P16-P18 — the calendar week replaced by a 10-day cycle — ✅ done
Product ask: track and report on a 10-day cycle (day 1-10 / 11-20 /
21-end-of-month, the last chunk 8-11 days depending on the month) instead
of a Monday-Sunday week, everywhere that unit was the atomic tracking
period — the Dashboard/Activity Logs period filter and Goals. The 8-Week
Trend chart, calendar week display ("Week starts Monday" in `/settings`),
and the "call back Monday" follow-up quick-pick chip are all a separate,
still-weekly concept and were explicitly left alone.

- **P16 — date-math foundation + period filter.** `src/lib/dates.ts` gained
  `cycleBounds()`/`previousCycleBounds()`/`nextCycleStart()`/
  `cyclesInRange()`, the SQL twins `public.cycle_start()`/`cycle_end()`
  (mirroring `weekStart()`/`week_start()`'s "both sides must agree"
  convention, explicitly locked to `authenticated` like `week_start`
  already was). `PERIOD_PRESETS`' `this_week`/`last_week` became
  `current_cycle`/`previous_cycle`; `This Month`/`Last 30 Days`/`Custom`
  unchanged. All 14 pages/routes that read the period, plus `<FilterBar>`,
  updated their default preset and switched to a single centralized
  `isPeriodPreset()` (previously duplicated in every file).
- **P17 — Goals cadence.** `targets.calls_per_week`/`appts_held_per_week`/
  `premium_cents_per_week` renamed to `*_per_cycle` (existing rows keep
  their historical numbers; only rows inserted after this ships are sized
  for 10 days). `effective_target()`/`my_target()`/`team_target()`/
  `system_effective_target()`'s misleading `p_week` param renamed
  `p_period_start`. `team_week_summary` and its cron twin
  (`system_team_week_summary`/`private.team_week_summary_for`) retired --
  a hardcoded `+7` can't express a variable-length cycle -- in favor of the
  already-period-general `team_period_summary` (P7c) and a new
  service-role twin, `system_team_period_summary`/`private.
  team_period_summary_for`. `/team/targets` now anchors a saved goal to the
  next cycle instead of "next Monday." Side-fix: the 8-Week Trend chart's
  target reference line converts the now-cycle-sized target back to a
  weekly-equivalent number (`* 7/10`) so it doesn't silently overstate a
  week's goal by ~40% -- the chart's own weekly bucketing is unchanged.
- **P18 — notification cadence.** The associate summary and leader digest
  moved from Sunday-evening/Monday-morning to cycle-end-evening
  (day 10/20/end-of-month, 18:00+) and cycle-start-morning (day 1/11/21,
  08:00-19:00) -- `private.enqueue_due_notifications()`'s SQL and
  `kindsInWindow()`'s TS mirror both updated in lockstep, as always.
  `composeSundaySummary`/`composeMondayDigest` renamed to
  `composeCycleSummary`/`composeCycleDigest`; email subject/body copy and
  the `/settings` toggle labels dropped "Sunday"/"Monday"/"week" framing.
  Deliberately **not** renamed: the internal `sunday_summary`/
  `monday_digest` identifiers (`NotificationKind`, `notification_prefs`
  columns, `notification_log.kind`, unsubscribe-token scope) -- renaming
  those would need a `notification_prefs` migration and care around
  in-flight unsubscribe links, for no user-visible benefit once the copy
  itself no longer says "Sunday"/"Monday."

## P19 — deployment gap and post-P17 fallout, found via user bug reports — ✅ done
P16-P18 (above) had been written and committed across prior sessions but,
since that sandbox had no local Supabase/Docker instance, were only ever
verified with `tsc --noEmit`/`vitest run` — never actually applied to the
live Supabase project. The app was deployed against the new schema/RPC
shapes while the live database still had the old ones, surfacing as two
user-reported bugs (Dashboard showing calls with no target; Settings save
failing with a schema-cache error). Diagnosed directly against the live
project via the Supabase MCP tools, confirmed with the user, then applied
all 6 pending P15-P18 migrations to the live database in dependency order.
Applying them for real — for the first time — immediately surfaced three
more bugs P16-P18's `tsc`/`vitest`-only verification couldn't have caught,
plus two more found via a follow-up user report and a requested full audit:

- **p17a fix.** Its `create or replace function private.effective_target(...)`
  (and its three thin wrappers) renamed `RETURNS TABLE` output columns
  without a `drop function` first — Postgres rejects that in place
  (`42P13: cannot change return type of existing function`) even though the
  `(uuid, date)` argument signature was unchanged. Fixed in the migration
  file itself before it ever ran live.
- **P19a — `team_period_summary` still selected `calls_per_week` et al.**
  P17b updated `private.team_period_summary_for` and every other consumer
  of `effective_target`'s renamed columns, but missed `public.
  team_period_summary` itself — the RPC `/team`, `/team/targets`, and its
  CSV export all call. Every call raised `42703`; `/team/page.tsx` only
  reads `{ data }`, not `error`, so the failure silently rendered as
  "No one in your downline yet" for every leader, regardless of actual team
  size. Also fixed the empty-roster branch in `team/page.tsx` itself: the
  Organization/Goals/Invites/Members nav buttons only rendered on the
  non-empty path, stranding a leader who hit that empty state (bugged or
  genuinely empty) with no way to navigate anywhere else from `/team`.
- **P19b — leaders widened to all three notification kinds.** Originally
  (P14d) a leader only ever received the team cycle digest; evening nudge
  and cycle summary were associate-only, enforced in
  `private.enqueue_due_notifications()`'s SQL. Product decision (confirmed
  with the user): a leader logs their own activity and has their own
  Goals/streak just like an associate, so widened both to
  `role in ('associate', 'leader')` — `admin` deliberately excluded (no
  org, no activity, no target, nothing to nudge about). `/settings` now
  shows leaders all three toggles.
- **P19c — the `targets_audit` trigger still referenced `calls_per_week`.**
  `public.audit_target_change()` (the trigger from
  `20260818132848_p1j_invite_only_signup.sql`, untouched since) built its
  `audit_log` metadata straight off `new.calls_per_week`. Because it reads
  the base table row directly rather than going through `effective_target`,
  it fell outside P17b's "who else selects from `effective_target`'s
  return shape" review scope entirely — every insert or update on
  `public.targets` (saving any Goal) had been failing outright since P17a
  shipped. Caught by re-checking `pg_proc.prosrc` directly in the live
  database for the old column names, which is now the standard check after
  any column rename — a migration-file grep alone missed this one.
- **P19d — `set_target()` upsert, fixing a pre-existing bug the P17
  rollout merely exposed.** Saving a Goal a second time before the next
  cycle boundary was reached recomputed the same `effective_from` and hit
  `targets_org_default_uq`/`targets_agent_uq` — `"duplicate key value
  violates unique constraint."` Not a P16-P18 regression: `setTargetAction`
  had done a plain `.insert()` since P5's original implementation, and
  `nextMonday()` had the identical collision any time an SMD adjusted a
  pending goal twice in one week; it just hadn't been hit until now. Added
  `public.set_target()`, an atomic `insert ... on conflict ... where ...
  do update` RPC (a plain `.upsert()` can't target these partial indexes),
  since a not-yet-effective row has never scored anything and correcting
  it in place doesn't violate rule 8. A user request to then do "a
  thorough review on all savings" turned up one more instance of the same
  bug class — `findOrCreateContact()`'s check-then-insert race on
  `contacts_agent_name_uq`, shared by every activity-logging action —
  fixed by catching the unique-violation and returning the winning row
  instead of failing, plus the identical fix in its bulk-import sibling.

See `TODOS.md`'s 2026-09-06 entries for the full diagnosis-by-diagnosis
detail, including what was verified live vs. by test suite alone.

## P22 — Admin Reports (unplanned)
Renumbered from P21 -- `20260917100000_p21a_admin_org_roster.sql` (admin
adding roster members from `/admin/orgs/[orgId]`) landed on `dev`/`master`
under the P21 label while this work was still in progress on an older base,
including the exact same leading migration timestamp; see this migration's
own header comment for the collision this caused and how it was resolved.

A curated Reports tab for Admin: pick from four report types (Agent Roster,
Organization Summary, Activity Summary, Targets vs Actuals) instead of a
generic object/join builder, since CLAUDE.md rule 2 forbids exposing raw
activity tables to a cross-agent reader at all. Agent Roster/Org Summary
read `agents`/`organizations` directly (already admin-readable via existing
RLS); Activity Summary/Targets vs Actuals are two new `SECURITY DEFINER`
RPCs (`admin_activity_report`, `admin_targets_vs_actuals`), service-role
only like `admin_daily_active_loggers` (P7). Supports column selection, an
org filter, a date range for the two aggregate types, CSV export, and named
saved report definitions (`report_definitions`, config only — always re-run
against live data on load).

## P25 — Appointment lifecycle remediation (closed at Phase C — D moved out, E on hold)

Full plan: `.github/Spec Sheets/12-appointment-lifecycle-remediation.md`.
Five phases, each independently shippable and revertible.

- [x] **Phase 0 — characterization tests.** `007_appointment_lifecycle.sql`
      pinning the *then-current* behaviour, bugs included, plus
      `scripts/metrics-snapshot.sql` and `scripts/metrics-damage-report.sql`
      as the before/after review artifacts.
- [x] **Phase A — metrics integrity** (`20260920120000_p25a_metrics_integrity.sql`).
      DB only: no schema change, no app change, no UI change.
      - F1 — `recompute_day`'s delete guard hand-listed five counters, so a
        day whose only activity was a resolved appointment was inserted and
        immediately deleted again. Now driven off the row's own shape.
      - F2 — `purge_old_call_logs` re-marked purged days dirty, so retention
        rewrote history to zero. Now guarded by a transaction-local GUC.
      - F3 — `appts_set` counted rows *currently* `status='scheduled'`, so
        resolving an appointment erased the booking. Now counts the event.
      - F5 — imported appointments counted on the import day. Now bucketed by
        `appt_date` for imported rows, in the metric rather than by rewriting
        `created_at`.
      - **F4 deliberately deferred to Phase B** — deduping the two sources
        needs `appointments.source_call_log_id`; the heuristic alternative
        would flap as appointments resolve. Pinned by a test so it can't be
        forgotten.
      - Rebuild by marking agent-days dirty and letting `drain_metrics` run,
        never a hand-written `UPDATE` (that is what let P23/P24 drift).
- [x] **Phase B — additive schema** (`20260920130000_p25b_appointment_identity.sql`).
      `set_on`, `scheduled_for`, `resolved_on`, `source_call_log_id`,
      `rescheduled_to_id`. No UI change — and, as it turned out, no
      application change either.
      - F8 — resolving an appointment destroyed the record of when it
        actually was: `updateAppointmentStatusAction` rewrites `appt_date`
        to today and `updateAppointmentAction` additionally nulls
        `appointment_at`, so the two paths left different rows for the same
        action. `scheduled_for` now survives both.
      - E3 — `set_on` is a stored, immutable column, so an agent changing
        their time zone can no longer move a past day's Appts Set.
      - E20/E11 — links can't cross agents or point at themselves.
      - **Planned as an app-level dual-write; implemented as a BEFORE
        trigger instead.** The invariant then holds for every writer —
        the live app, the offline replay queue submitting a pre-Phase-B
        payload days later, the import path, psql — not just the code
        paths we remembered to change. `appt_date` stays as a
        compatibility column maintained by that same trigger.
      - **F4 still deferred.** The dedup clause ships here but is inert:
        nothing sets `source_call_log_id` until Phase C. Legacy rows are
        deliberately not retro-linked — guessing which call produced which
        appointment can merge two real ones, and it would push historical
        Appts Set *down* days after Phase A's restatement was announced as
        "no number goes down".
      - Verified on staging: all four acceptance tests passed, and a
        400-op fuzz proved `set_on` equals exactly what Phase A's
        expression computed — i.e. the migration moved no numbers.
- [x] **Phase C1 — call creates the appointment; My Day reads it**
      (`20260920140000_p25c1_call_creates_appointment.sql`). The invisible
      half of Phase C: one migration, no new screen, one optional select.
      - F4 — **closed.** Logging a call with outcome `appointment_set` now
        creates an `appointments` row stamped with `source_call_log_id`, so
        the dedup clause Phase B shipped inert starts matching and one
        booking counts once instead of twice. Nothing is backfilled, so no
        historical number moves and there is nothing to announce.
      - F11 — **closed.** An appointment booked from a call had no status
        and could never become Held / No-show / Cancelled;
        `appointment_done_at` fed nothing. It is now an ordinary
        appointments row, resolvable straight from My Day.
      - F12 — **closed.** `appointments.follow_up_on` had been written by
        the form since P20 and read by nothing. `my_followups` now has a
        branch for it.
      - `my_followups` returns four kinds across two tables. `call_id`
        keeps its name but now means "the id of the row this came from";
        `kind` says which table, and routes the row's actions.
      - Snooze moves `scheduled_for` in whole *agent-local* days (E4), and
        **Mark done is replaced by Held / No-show / Cancelled** for a
        pending appointment — there is no honest "done" in the status
        machine. Rescheduled waits for C2's successor picker (D1).
      - Resolving stamps `resolved_on` with the day the outcome was
        *recorded* (E6), in `updateAppointmentStatusAction` only — My Day
        delegates to it rather than growing a second definition, which is
        the shape F8 had.
      - **Beyond the section as written:** editing a call carries the edit
        across to the appointment it created (move the slot, create the row
        if the outcome just became `appointment_set`, drop a still-pending
        row if it stopped being one). Without it the call form could move
        an appointment on one screen and not the other — the divergence
        this phase exists to remove.
      - `appointments_source_call_log_idx` is now UNIQUE, so "one call
        produces at most one appointment" is a table invariant, not just a
        server-action convention (E16).
- [x] **Phase C2 — lifecycle UI**
      (`20260920150000_p25c2_reschedule_and_overdue.sql`). The visible half.
      With C1, **Phase C is complete**.
      - F9/D1 — reschedule was undefined; both plausible agent behaviours
        gave different numbers. It now terminates the original and creates
        a linked successor, which carries its own `set_on` (D2) and the
        predecessor's premium. Idempotent, and the successor is rolled back
        if the link-up fails.
      - E11 — a unique index makes the chain a list; a trigger rejects
        cycles and caps depth at ten.
      - F7 — Open Pipeline was structurally $0: the premium input was
        hidden on exactly the status the metric sums. Shown and submitted
        for both now.
      - F10 — three different no-show rates became one, in
        `noShowRateFrom`, with the §3/D3 denominator (outcomes only). **This
        is the restatement to announce.**
      - F6 — the edit form read `appointment_at` and fell back to *today*,
        so editing an imported appointment's notes moved it. It reads
        `scheduled_for` and falls back to the row's own date.
      - F15 — a linked sale took the date the page loaded with, not the one
        submitted.
      - F16 — deleting an appointment with a linked sale now names the
        premium at stake and offers *Keep it* / *Delete both*.
      - F14 — the appointment form submits its own booking day, clamped
        server-side. Both halves of F14 are now done.
      - Upcoming section on `/appointments`, outside the period filter,
        with a **Needs an outcome** band for pending appointments whose
        slot has passed.
      - **Deviation:** the "sheet" is built on the existing Dialog. The app
        has no sheet primitive and rule 11 forbids adding a dependency
        unasked, so on a phone it is a centred modal.
      - **Deviation:** the full form's Date field now writes `resolved_on`.
        It had been silently inert on a resolved row since Phase B.
- [~] **Phase D — moved out of P25 (decision 2026-09-22).** Reminders,
      push, a calendar view and a notifications icon are now one separate
      notifications project covering appointments, due calls and tasks for
      every user; existing email alerts stay. The D-1 branch
      (`claude/p25-phase-d-appointment-pe3n94`) is **not merged** and is kept
      only as input to that project — see spec 12 §5 Phase D for what it
      contains and the rename it needs before it could ever merge.
- [~] **Phase E — on hold.** Not needed for correctness. Revisit only if the
      duplicate `appointment_at` columns start costing more bugs like N1.
- [x] **P29 — appointment flow fixes after Phase C** (2026-09-22,
      `20260922120000_p29_appointment_slot_frozen.sql` + app). Found in a
      post-Phase-C review; see spec 12 §5 "After Phase C".
      - N1 — editing a pending appointment's date/time on the edit form was
        silently discarded (the form wrote `appointment_at`, the trigger
        kept `scheduled_for`). It now writes `scheduled_for`.
      - N2 — the full form and the quick status change could mark an
        appointment Rescheduled with no new time and no successor. Now only
        the reschedule picker can; a rescheduled row with a successor can't
        be reopened.
      - N3 — two simultaneous reschedules could leave an orphan successor
        (an extra Appts Set). The link-up is now conditional.
      - N4 — the quick status change validates its input (rule 7) and no
        longer reports success when nothing was saved.
      - N6 — DB guard: a resolved appointment's slot cannot be changed (E19).
      - N7 — changing the appointment type on the call edit form now
        reaches the appointment.
      - Build: `xlsx` pinned to the versioned 0.20.3 tarball instead of
        `xlsx-latest`, whose next release would have broken every `npm ci`
        against the lockfile's integrity hash.

## P30 — My Day redesign: calendar, To Do, reminders, notifications, web push

This is the separate notifications project that P25 Phase D was moved out to.
It is built fresh on current `dev`; the unmerged D-1 branch was not used.

- [x] **Database** (`20260923100000_p30_my_day_tasks_reminders_notifications.sql`,
      pgTAP `012_my_day_tasks_reminders_notifications.sql`).
      - `tasks`, `reminders`, `notifications`, `push_subscriptions`: all
        strictly owner-only (`agent_id = auth.uid()` and `org_id =
        private.my_org()`), with **no upline policy** (rule 2).
      - `reminders.sent_at` is job-only (column grants). Users can update
        only `notifications.read_at`. `push_subscriptions` is service-role
        read only; users go through `save_push_subscription` /
        `delete_push_subscription`.
      - `private.enqueue_due_pushes()` runs every minute. It turns due
        reminders, appointments starting within 15 min and an 8–11 AM local
        morning brief into `notifications` rows. It is idempotent on
        `(agent_id, source_key)`.
      - Push-flagged rows go on pgmq `push_sends`, drained by
        `/api/cron/push/drain`. `ping_push_drain` pings only when the queue
        is non-empty. Retention: 60 days.
      - `notification_prefs` gains `push_reminders`, `push_appointments`
        and `push_morning_brief` (default on).
      - Nothing touches `daily_metrics`.
- [x] **My Day** (`src/app/(app)/today/`).
      - Greeting header: time-of-day greeting in the agent's zone,
        `lib/greeting.ts`.
      - Clickable Due today / Overdue tiles open `/today/due`, which
        replaces the Next up card; `next-up-card.tsx` is kept, unused.
      - Day/Week/Month calendar: state in URL params, range helpers in
        `lib/dates.ts`, own rows only via `lib/calendar.ts`.
      - To Do and Reminders cards (Server Actions + Zod).
      - Recent activity status pills.
      - Daily quote (`lib/quotes.ts`, deterministic per local day).
      - Summit photo as the page backdrop and in the header/quote cards
        (static import, not `public/`).
      - Two columns from `lg`, one column below.
      - Yesterday's call count reads `daily_metrics` (rule 10).
- [x] **Notifications**
      - Header bell with an unread badge, a filterable sheet, mark-read, and
        the per-device *Enable* control.
      - iOS asks users to Add to Home Screen first.
      - `sw.js` handles `push` / `notificationclick`.
      - Settings has three push toggles.
- [x] **Dependency:** `web-push` (approved, rule 11), server-side only.
- [ ] **Before push works in an environment**
      - Set `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY` and `VAPID_SUBJECT` in
        Vercel; the public key reaches browsers from the server, so there
        is no `NEXT_PUBLIC_` var.
      - Vault `app_base_url` / `cron_secret` must exist (already required by
        the email pipeline).
      - Without VAPID keys the bell still works and pushes are skipped.


## P31 — My Day follow-ups from staging testing

Sixteen observations from testing P30 on staging (2026-09-24).

- [x] **Database** (`20260924100000_p31_notifications_clear_and_appt_push_title.sql`,
      pgTAP `013_p31_notifications_clear_and_appt_title.sql`).
      - `notifications.cleared_at`: the bell's soft clear. Users can update
        `read_at` and `cleared_at` only. It is not a DELETE, because
        `enqueue_due_pushes` dedupes on `(agent_id, source_key)`: a deleted
        row would come back and push again while its source is still due.
      - `enqueue_due_pushes()`: the appointment alert title names the type,
        e.g. "Marketing Presentation in 15 min". The body is "<contact> ·
        <time>". Labels mirror `lib/appointment-types.ts`.
      - The evening nudge also goes to the bell and out as a web push.
        `notifications.kind` gains `evening_nudge`, and
        `enqueue_due_notifications()` (rebuilt from P28's definition, loop
        body only) writes the row when it claims a nudge. It uses the same
        Evening nudge setting and the same `notification_log` claim as the
        email, so it is one eligibility rule, not two.
- [x] **Calendar**
      - Covers 12 AM–12 AM.
      - View/date changes fetch through `loadCalendarAction` and rewrite
        the URL with `history.replaceState`. A `<Link>` navigation used to
        swap in `today/loading.tsx` and jump the window to the top.
      - At most 3 to-dos per day, open ones first, oldest-created first
        (`lib/calendar-cap.ts`), plus "+N more to-dos" to
        `/today/tasks?date=`.
- [x] **To Do / Reminders**
      - Cards list pending items only: 5 below `lg`, 10 from `lg` up
        (CSS, no JS). "View all" opens the full lists.
      - To-dos can be added for a future day, with or without a time.
      - Tap a row to edit it (`updateTaskAction` / `updateReminderAction`).
      - A Web Audio chime plays on completing a task or reminder
        (`lib/chime.ts`, no file, no dependency).
      - New pages: `/today/tasks` (Open / Completed / All) and
        `/today/reminders` (Upcoming / Done).
- [x] **Bell**
      - "Clear all", and opening a notification clears it.
      - Swipe left to clear on touch screens; a × on each row for
        mouse/trackpad devices only.
- [x] **Shell**
      - Mobile header refresh button, plus an automatic refresh when the
        app returns to the foreground (`refresh-button.tsx`).
      - The backdrop is on every `(app)` page (`components/shell/page-backdrop.tsx`,
        with a per-section image map ready for more photos).
      - The rail is sticky on desktop.
      - Tab icon: `<link rel="icon">` was never emitted, because setting
        `metadata.icons` suppresses the `icon.tsx` convention; now listed
        explicitly.
- Not doable from web code: the "from …" line on a push notification is
  added by the OS or browser.

---

## P32 — Add to the My Day calendar

Part of the next combined release (with P30/P31, P33 and P34). No schema change.

- [x] **Tap to add**, as on a real calendar (`today/calendar-card.tsx`).
      - Day and Week views: tap an empty time slot. The time rounds down to
        its half hour (`minutesToSlotTime` in `lib/dates.ts`).
      - Month view: the first tap selects a day, and tapping the selected
        day again adds to it. The day panel also has "Add to this day".
      - The calendar header has an Add button: the next half hour today, or
        9 AM on any other day (`defaultSlotTime`).
      - Tapping an existing item keeps its own behaviour.
- [x] **Add sheet** (`today/calendar-add-dialog.tsx`): Appointment | Task | Reminder.
      - Appointment is the existing `AppointmentForm` with the slot filled in
        (new `prefillSlot` prop), so it counts as Appts Set exactly like
        `/appointments/new`. It is not a to-do labelled "meeting".
      - Task goes through `createTaskAction`. Reminder uses `ReminderForm`,
        split out of `ReminderDialog` so both share one form.
      - A to-do or reminder can't be in the past, so a past slot moves up to
        today for those two. An appointment keeps the tapped date.
- [x] Tests: `today/calendar-add-dialog.test.tsx`.

---

## P33 — Contact phone numbers, tap-to-call / WhatsApp, privacy + terms rewrite

Part of the next combined release (with P30/P31, P32 and P34).

- [x] **Database** (`20260928100000_p33_contact_phone_number.sql`, pgTAP
      `014_p33_contact_phone_number.sql`). Types: the three
      `contacts.phone_number` lines, generated from the local database.
      - `contacts.phone_number`, optional, E.164 only (check constraint).
      - pgTAP proves owner-only reads/writes, and that no SECURITY DEFINER
        function reads the column.
- [x] **Entry** (`lib/phone.ts`, `components/shell/phone-number-field.tsx`).
      - Phone field on Add/Edit contact. A number without a country code is
        refused, with a one-tap "+1" fix for North American numbers.
      - Server Actions re-validate with `optionalPhoneSchema`. Adding a
        contact whose name already exists fills in a missing number but
        never replaces a different one.
      - Contact picker asks for `tel` (where supported) after a notice
        saying what is saved. A local North American number becomes +1;
        anything it can't place imports the name only. Never overwrites an
        existing number.
- [x] **Call buttons** (`components/shell/contact-call-buttons.tsx`):
      Phone (`tel:`) and WhatsApp (`wa.me`, opens a chat — no deep link can
      start a WhatsApp call to a personal number).
      - On the contact page, the contacts list, the follow-up queue
        (`/today/due`), and open appointments/follow-ups in the My Day
        calendar's Day and Month lists.
      - Greyed out with "Add phone number to enable calling" when there is
        no number. `onDial` is the hook P34's call tracking uses.
      - Tasks and reminders are never linked to a contact in the UI, so
        they have no buttons.
- [x] **Compliance**
      - `/privacy` and `/terms` rewritten for the whole app (see
        04-security.md "Privacy", P33).
      - Re-acceptance gate on `LEGAL_VERSION_DATE` (`lib/legal.ts`).
      - Export completed; "Download everything" is shown to every user.
- [ ] **Before release**
      - [x] `LEGAL_OPERATOR` ("Kautis") and `PRIVACY_CONTACT_EMAIL`
        (privacy@kautis.ca) confirmed by the product owner, 2026-09-27.
        Make sure the mailbox is monitored.
      - [x] Migration reviewed and approved, 2026-09-27.
      - Set `LEGAL_VERSION_DATE` to the release day.
      - Have the privacy notice and terms reviewed by a lawyer.
      - Regenerate types with `npm run types` after the migration is live.

---

## P34 — Call tracking after tap-to-call / WhatsApp

Part of the next combined release (with P30/P31, P32 and P33).

- [x] **Database** (`20260928110000_p34_call_channel_and_pending_outcome.sql`,
      pgTAP `015_p34_call_channel_and_pending_outcome.sql`). Types: the
      `call_logs` channel/outcome lines, generated from the local database.
      - `call_logs.channel` is `phone` | `whatsapp` | null. Null means an
        ordinary log with no channel given.
      - `call_logs.outcome` is now nullable: null means "Outcome needed".
      - `recompute_day` is unchanged. The attempt counts in `calls_made` on
        its day and in no `out_*` bucket until it has an outcome. Filling
        the outcome in re-marks the day, fills the bucket, and doesn't
        change `calls_made` or the day (rule 12, proven in pgTAP 015).
- [x] **Detection** (`lib/pending-call.ts`,
      `components/shell/call-log-prompt.tsx`, mounted in the app shell).
      - `ContactCallButtons` records the contact, channel and a request id
        in sessionStorage before handing off.
      - `visibilitychange`/`pagehide` record that the agent left the app.
        Coming back (or a reload after leaving) opens "How did the call
        go?" once.
      - The pop-up is `LogForm` with the contact locked, the channel shown,
        the source taken from the contact's last call, and No answer
        suggesting a follow-up tomorrow.
- [x] **Outcome needed**
      - Save logs the call normally.
      - "Fill in later", ✕ or tapping outside saves the attempt with no
        outcome (`logCallAttemptAction`: today, the tapped channel, last
        source or `other`, idempotent on `client_request_id`).
      - "I didn't make this call" saves nothing.
      - Unanswered attempts appear in "Calls needing an outcome" on My Day,
        as "Add outcome" in the contact's call history, and as an "Outcome
        needed" badge everywhere an outcome is shown (`outcomeLabel`).
      - They are completed on `/log/[id]/edit` (new `returnTo`).
- [x] **Manual fallback**: "Log a call" (contact page and everywhere else)
      now has optional Phone / WhatsApp chips.
- [x] Tests: `lib/pending-call.test.ts`,
      `components/shell/call-log-prompt.test.tsx`, `log/call-attempt.test.ts`.
- [x] Migration reviewed and approved, 2026-09-27.
- [ ] **Staging**: try the round trip on a real iPhone (installed app and
      Safari) and an Android phone, for both Phone and WhatsApp. Detection
      varies by browser, and the manual button is the fallback.

---

## P35 — "Fill in later" doesn't log a call; Calls to finish

From staging testing, 2026-10-04 (product owner). It replaces P34's
"Outcome needed" calls, which logged the call straight away with no outcome.

- [x] **Database** (`20261004100000_p35_pending_calls.sql`, pgTAP
      `016_p35_pending_calls.sql`; `015` updated).
      - New `pending_calls` table: contact, channel, and the agent-local day
        the call was made.
      - Owner-only: RLS plus an org check, own-contact trigger, and
        select/insert/delete grants only (rule 4: revoked from anon and
        authenticated by name).
      - Not read by any SECURITY DEFINER function, and never counted.
      - P34's outcome-less `call_logs` rows (staging only) move into it,
        keeping their day.
      - `call_logs.outcome` is NOT NULL again: every `call_logs` row is a
        completed call.
- [x] **Prompt**: "Fill in later", ✕ or tapping outside save to
      `pending_calls` (`savePendingCallAction`, idempotent). Nothing is
      logged. "I didn't make this call" saves nothing.
- [x] **Calls to finish** (`components/shell/calls-to-finish.tsx`) on My Day
      and on the contact page. Each row has:
      - **Add outcome**: logs the call on the day it was made, then removes
        it from the list (`logCallAction` with `pendingCallId`).
      - **Didn't call**: removes it, with no trace (`deletePendingCallAction`).
      - Closing the form leaves it waiting.
- [x] It isn't in Calls logged, Activity Logs, `daily_metrics` or the SMD's
      totals until it's finished. "Download everything" includes it, and
      the privacy notice mentions it.
- [x] P34's "Outcome needed" UI is removed (My Day card, contact-page link,
      edit-page title).
- [x] Tests: `components/shell/calls-to-finish.test.tsx`,
      `log/pending-call-actions.test.ts`; `call-log-prompt.test.tsx` updated.

---

## P36 — My Day greeting merged into the header

From staging testing, 2026-10-04 (product owner): the separate greeting
card cost ~205px before the KPI strip on a phone. Now ~120px. No database
change.

- [x] `components/shell/app-header.tsx`: the app header. On `/today` it is
      transparent over the photo, with greeting and date/time beside the logo
      and + Log under the icons (beside them from `md`). Scrolling fades
      the greeting and fills in a slim navy pinned bar.
      `today/greeting-hero.tsx` and "Small steps. Big progress." are removed.
- [x] Date and time line (`dateTimeLine` in `lib/greeting.ts`, tested),
      agent-local, ticking on the minute.
- [x] Org name removed from the header on every page; logo only.
- [x] Every other page's header is the same navy bar My Day pins to (white
      logo and icons). A white bar made iOS paint the status bar white at
      rest when switching pages.
- [x] `PageBackdrop` adds the navy top shade on `/today`.
- [x] Home Screen app draws under the status bar (`black-translucent`,
      `viewport-fit=cover`). `StatusBarBand` keeps a navy strip behind
      the clock on every other page. Body, header and rail pad by the
      safe-area insets.
- [x] My Day loading skeleton no longer draws the old title row.

---

## P37 — Bulk contact import from a .vcf file; phone numbers in Excel import

From a client report, 2026-10-16: on Android, Chrome's contact picker only
ticks contacts one at a time (iOS lets you drag-select), so importing a full
address book meant tapping and scrolling through every contact. The picker
UI belongs to the browser and can't be changed from the page. No database
change.

- [x] `lib/import/parse-vcard.ts` (tested): vCard 2.1 (Android export,
      quoted-printable + charset), 3.0 (iOS, Google) and 4.0. Reads FN/N
      and the preferred-else-first TEL that can be placed (same +1 rule as
      the picker). Runs in the browser: a photo-laden export passes the
      Server Action body limit, the names and numbers don't.
- [x] `contacts/import-vcard-button.tsx`: "Import .vcf file" on /contacts,
      with how-to-export steps and a confirm showing counts before saving.
      Sends through `importDeviceContactsAction` (same Zod check, name
      match, rate limit, never replaces an existing number). The picker's
      notice points Android users at it.
- [x] Excel import reads an optional phone column on **every** sheet,
      found by header ("Phone", "Phone Number", "Mobile", "Cell", ...), so
      it can sit anywhere and older workbooks import unchanged; the Contacts
      sheet also takes an unlabelled column B. Both templates (contacts,
      clients) carry a **Phone Number** column. Normalised like the picker;
      one that can't be placed shows a preview warning and the row imports
      without it. `commitImport` saves it on new contacts and fills in,
      never replaces, a number on existing ones; re-checks E.164
      server-side.

---

## P38 — Tax Calculator tool (tablet/laptop)

A 2026 Canadian income tax estimator under a new rail "Tools" group,
combining https://turbotax.intuit.ca/tax-resources/canada-income-tax-calculator
(income types, refund/owing) with https://ca.talent.com/tax-calculator (pay
periods, net pay, employer "taxberg"). No database change, no new
dependency, nothing stored.

- [x] `lib/tax/rates-2026.ts`: federal + 13 jurisdictions' annual 2026
      brackets, personal amounts, credit rates, dividend credits; CPP/CPP2,
      QPP/QPP2, EI, QPIP; ON surtax/health premium/tax reduction; BC tax
      reduction. Annual T1 values, not T4127-JUL's half-year prorations
      (BC 5.60%, NL $13,094, PE 20%). Sources in the file header.
- [x] `lib/tax/calculate.ts` (tested): single-filer annual estimate.
      Golden tests: RCGT 2026 Quebec tax table, all 13 combined top
      marginal rates (ordinary, eligible, non-eligible), T4127 CPP/QPP/EI/
      QPIP maximums, T4127 bracket constants.
- [x] `lib/tax/params.ts` (tested): Zod URL parsing; garbage falls back to
      defaults.
- [x] `/tools/tax-calculator`: guarded page + client calculator; phone
      notice below `md`; admin redirected.
- [x] `DonutChart`: optional `formatValue`/`centerValue`/`centerLabel`/
      `valueHeader` (existing callers unchanged).
- [ ] Each January: add `rates-<year>.ts` and refresh the golden tests.
- Not modelled (in the on-page disclaimer): age/pension/spouse/dependant/
  tuition/medical/donation credits, OAS clawback, AMT, refundable benefits,
  Ontario LIFT and other provincial low-income credits, Quebec HSF on
  non-employment income, employer payroll taxes.

---

## P39 — Calculators remember inputs; Investment Calculator

From staging testing of P38: entering numbers in the Tax Calculator, going
to another page and coming back lost them. Plus a new Tools tab. No
database change, no new dependency.

- [x] `lib/tools/session-draft.ts` (tested) + `use-session-draft.ts`:
      calculator query string mirrored to the tab's sessionStorage; restored
      when the page opens without params (a link with params wins); saved
      only after the restore check so a blank first render can't overwrite
      it. `login-form.tsx` wipes every tool draft on mount (all sign-out
      paths land on `/login`).
- [x] Tax Calculator: session memory + **Reset**.
- [x] `lib/invest/` (tested): monthly-compounding projection per rate,
      start/end-of-month contributions, yearly contribution raise,
      inflation-adjusted view, goal month; Zod URL params.
- [x] `/tools/investment-calculator`: 4 editable/toggleable rates (4/6/8/10%
      default), 1–50 years, line chart + goal line, per-rate cards
      (put in vs growth), year table, Reset, Print / save as PDF; phone
      notice; admin redirected. Rail Tools entry.

---

## P40 — Tax Calculator: make refund/owing self-explanatory

From staging testing: it wasn't clear what "Income taxes paid" compares
against (copying "Total tax and contributions" showed a refund equal to
CPP + EI), and an RRSP/FHSA contribution seemed to change nothing while
the refund box was hidden. No engine rule changed.

- [x] Results show an **Income tax (federal + provincial)** line — the
      figure refund/owing is measured against.
- [x] **Tax saved by RRSP/FHSA** line (`TaxResult.rrspFhsaTaxSaving`,
      tested) whenever a contribution is entered.
- [x] "Income taxes paid" hint: income tax withheld only (T4 box 22), not
      CPP or EI; refund/owing explanation spells out the formula.
- [x] Paying exactly the income tax shows $0, never -$0 (tested).

---

## P41 — Contact import reliability, number choice, .vcf notes

From production logs, 2026-10-17: agents with 1,000+ contacts got almost
nothing imported (every 200-contact chunk rejected on
`contacts_agent_name_uq`), and a full phone-picker import of 1,500+ contacts
failed outright with "No contacts to import." No database change.

- [x] `lib/import/save-contacts.ts` (tested), shared by the picker/.vcf
      action and the Excel import: reads **all** of an agent's contacts in
      pages (PostgREST's `max_rows` 1000 cap silently truncated the old
      one-shot read, so names past it were re-inserted and collided); a
      chunk that still hits a unique violation is retried row by row.
- [x] `importDeviceContactsAction`: lenient Zod schema — a long name is
      cut to 200, a bad number dropped, an empty name skipped — instead of
      one bad contact rejecting the whole list. Returns created / already
      had / failed / skipped; both buttons show all four.
- [x] Progress: blocking "Importing N contacts…" dialog with a spinner and
      per-batch count; "Reading file…" while a .vcf is parsed. Calls are
      split by body size as well as count (`lib/import/batch-contacts.ts`).
- [x] Numbers (`lib/phone.ts`, `lib/nanp-area-codes.ts`, tested): a
      10-digit number only becomes +1 when its area code is a geographic
      NANP one (9876543210 no longer becomes a fake +1 987 number); of a
      contact's numbers, a Canadian/US one wins, else the first that can
      be placed — the picker now tries every number, not just the first.
      Applies to the Excel import's phone column too.
- [x] .vcf `NOTE` → contact notes (2,000-char cap, line breaks kept);
      fills an existing contact's notes only when empty. Nothing else
      (email, address, other numbers) is read. The privacy notice says so.
- [ ] Area-code list: add new overlays as they are announced.

---

## P42 — Contacts screen pages in the database; contact indexes

From the 2026-10-19 capacity review: the Contacts screen read every contact
plus every call logged against each one in one request, so it stopped
silently at PostgREST's 1,000-row cap (agents past ~1,000 contacts lost
everyone after roughly "M") and grew with every call. Migration
`20261019100000_p42_contacts_paging_and_indexes.sql`.

- [x] `public.my_contacts(p_q, p_limit, p_offset)`: one page of the
      caller's contacts, sorted by `lower(full_name), id`, with times
      called, last call + outcome, next open follow-up and the total match
      count computed in SQL. `SECURITY INVOKER` — RLS stays the boundary;
      it checks `agent_id` and `org_id` itself too (rule 8). Search is a
      case-insensitive substring of name or notes, LIKE wildcards escaped.
      Page size capped at 200. pgTAP `017_p42_my_contacts.sql` (new);
      `001` guard now names it alongside `my_followups` as an own-data
      exception.
- [x] `/contacts`: 50 per page, `?page=` in the URL alongside `?q=`
      (`contacts/paging.ts`, tested); a new search starts at page 1; a page
      past the end links back to page 1.
- [x] `pg_trgm` (in `extensions`) + trigram GIN indexes on
      `contacts.full_name` and `.notes` for the "contains" search.
- [x] Covering indexes on the `contact_id` FKs (call_logs, appointments,
      sales, recruiting_logs, tasks, reminders, pending_calls) and the
      `org_id` FKs on contacts, tasks, reminders, notifications,
      pending_calls, push_subscriptions (Supabase performance advisor).
- [x] Local check: 5,000 contacts / 50,000 calls for one agent — every
      page and search 15–20 ms.

---

## P43 — Client Snapshot tool (budget & balance, browser-only)

The agent's client intake template (household, income, savings, insurance,
tax refund, debts, expenses, goals) as a fourth rail Tool, with the
template's totals computed live and the analysis an FNA meeting needs. No
database change, no new dependency, nothing stored server-side.

- [x] `lib/snapshot/calculate.ts` (tested): every amount normalized to
      monthly (bi-weekly ×26/12); the template's Total Net Income → Net
      Income after savings → Total Expenses → **Balance Amount** chain;
      debt payments counted in expenses (entered, else estimated: 3% card
      minimum, interest-only LOC, amortized car/other, semi-annual
      compounding for mortgages), interest/month, payoff time, high-interest
      flag; RRSP/TFSA/FHSA room warnings for the rest of the calendar year;
      net worth; emergency-fund months on essential spending; per-person
      life-insurance gap (debts + N years' net income + education − cover −
      cash/TFSA/non-reg); goal monthly amount; age from DOB; take-home pay,
      marginal rate and RRSP/FHSA saving via `lib/tax/calculate.ts`;
      ordered talking points. Zero balance shows $0, never -$0 (P40).
- [x] `lib/snapshot/form.ts` (tested): text-as-typed form state, Zod-read
      session draft (bad fields repaired, foreign JSON → defaults).
      **Names and DOB never go in the URL** — unlike the calculators, the
      whole form lives only in the tab's sessionStorage as JSON (new
      `snapshot` key in `lib/tools/session-draft.ts`, so `/login` wipes it
      too). Email from the template is deliberately not captured: nothing
      browser-only would use it.
- [x] `/tools/client-snapshot`: guarded page, phone notice, admin
      redirected; spouse and children optional; "Use this estimate" fills
      net pay from gross; goals link to the Investment Calculator with
      `mo`/`goal`/`yrs` pre-filled (amounts only); Print / save as PDF puts
      the results first; Reset asks before clearing. Rail Tools entry.
- [ ] P45 (needs sign-off; was "P44" before that number shipped as admin
      deactivate): save a snapshot against a contact —
      `client_snapshots` with `org_id` + `agent_id`, agent-only RLS, no
      upline RPC (rules 1, 2, 8), pgTAP, migration review before push.
- Not modelled (on-page disclaimer): spousal/pension credits and the rest
  of the Tax Calculator's exclusions; variable-rate debt; investment growth
  inside goals (that's the Investment Calculator's job); a full insurance
  needs analysis.

---

## P43b — Client Snapshot: save to file, reopen, versions, recommendation notes

From staging testing of P43: agents need to keep a snapshot in the
client's folder and update it at the next meeting, and to record their own
advice next to the generated recommendations. Still browser-only: the file
goes from the browser to the agent's device and back, never the server.
No database change, no new dependency.

- [x] `lib/snapshot/file.ts` (tested): JSON file
      `{ kind: "kautis.client-snapshot", schema: 1, version, savedAt,
      client, form, summary }`; filename `<Client-Name>_<YYYY-MM-DD>_v<N>.json`
      (accents stripped, unsafe characters → `-`, 60-char cap, `Client`
      fallback, the agent's own local date via `browserTimeZone()`). The
      version goes up only when the form changed since the last
      download/open (FNV-1a hash); saving twice gives the same vN. Upload
      rejects non-JSON, the wrong `kind`, a newer `schema`, >1 MB, a damaged
      form; bad fields are repaired by the same Zod schema as the draft.
- [x] Session draft is now `{ form, meta }` (`parseDraft`/`serializeDraft`)
      so the version and "unsaved changes" survive leaving the page; P43
      drafts (form only) still restore.
- [x] Toolbar: **Download snapshot** · **Open snapshot** · Print · Reset,
      with a status chip ("Not saved to a file yet" / "Snapshot v3 · saved
      …" / "Unsaved changes since v3"). Reset and Open ask first when there
      are unsaved changes: Download snapshot first / Discard changes /
      Cancel. Closing or reloading the tab with unsaved changes gets the
      browser's leave-site prompt. The PDF prints "Snapshot vN · date".
- [x] "Talking points" → **Recommendations**, always shown. A note per
      automatic recommendation (500 chars), the agent's own
      recommendations, and Advisor notes (2,000 chars) — all saved in the
      file and the draft, and printed (notes as annotations, empty ones
      skipped). `suggestions()` returns `{ id, text }` with stable ids
      (`debt:<rowId>`, `emergency`, `insurance:client`, …) so a note stays
      attached while numbers change; a note whose recommendation no longer
      applies moves to "Earlier notes" instead of disappearing.
- Sign-out still wipes the tab's draft (all tools); the page says to
  download first.

---

## P43c — Client Snapshot: editable recommendations, auto net income, workplace deductions, 5% protection

From staging testing of P43b. Still browser-only; no database change, no
new dependency. Older snapshot files and drafts load with safe defaults.

- [x] **Recommendations editable and removable**
      (`recommendationEdits: Record<id, { text?, base?, hidden? }>`):
      - the pencil rewords an item; it gets an "Edited" tag and "Restore suggested";
      - when the generated wording changes with the numbers (compared with
        `base`), the page says so;
      - the trash removes an item; "N removed · Show" lists them with Restore;
      - removed items aren't printed.
- [x] **Net income fills itself in** (`netMode`):
      - **auto** shows the calculated monthly deposit from gross and
        recalculates as inputs change;
      - typing switches to **manual** (e.g. the actual bi-weekly deposit), and
        "Recalculate from gross" switches back;
      - P43b files with a typed net load as manual, so a typed figure is never
        overwritten.
- [x] **Workplace deductions per pay cheque** (`payroll[]`, pay frequency):
      group RRSP, pension, dues and other pre-tax items; benefit premiums,
      ESPP and other after-tax items; employer match where it applies
      (`PAYROLL_INFO` in `lib/snapshot/types.ts`).
      - **Deposit** = `calculateTax(gross, pre-tax as deduction).afterTaxIncome`
        − pre-tax − after-tax. CPP/EI stay on gross.
      - Pre-tax savings show as "already lowers the tax on each cheque by about
        $X, so no refund is expected for them".
      - Personal RRSP/FHSA from the bank show their expected refund separately.
      - Payroll savings and employer match are **"Saved through work"**: never
        subtracted from the deposit again, but counted in the savings rate.
      - Group RRSP plus the employer match count against RRSP room.
      - Savings fields are relabelled "From bank / month".
- [x] **Reconciliation:** a typed deposit more than $25 and 3% away from the
      calculation gets a prompt explaining likely workplace deductions (or
      bonus/overtime/province when higher).
- [x] **5% protection set-aside** (`PROTECTION_PCT`), from household net income:
      - recommendation `protection` with $/month and $/year, crediting the new
        default "Life / health insurance premiums" expense line;
      - shown alongside the Balance as "After 5% protection set-aside"; the
        Balance Amount itself is unchanged.
- [x] **Recommendation `employer-match:<person>`:** a group RRSP with no
      employer match entered.
- [x] Shared inputs moved to `client-snapshot/fields.tsx`; the payroll block is
      in `payroll-deductions.tsx`.

---

## P44 — Admins can deactivate agents

Inactive members kept receiving the scheduled reminder/summary emails: the
notification drain already skips `status <> 'active'`, but an admin had no
way to set it. `/admin/agents` offered only Reactivate and Hard-delete, and
`deactivate_agent()` can't serve an admin (it requires the target in the
caller's downline and org; an admin has neither). Migration
`20261211100000_p44_admin_deactivate_agent.sql`.

- [x] `public.admin_deactivate_agent(p_actor_id, p_agent_id)`: mirrors
      `admin_reactivate_agent`. SECURITY DEFINER, `search_path = ''`,
      audited as `agent.deactivated`, refuses self-deactivation. Revoked
      from `public, anon, authenticated` by name (rule 4), service-role only.
- [x] `deactivateAgentAction` (admin + MFA, Zod) and a Deactivate button
      with confirmation on `/admin/agents`, for active agents only.
- [x] pgTAP `018_p44_admin_deactivate_agent.sql`: privileges, status flip,
      audit row, self-deactivation blocked.
- [ ] After the migration is live: `npm run types`, drop the two `as never`
      casts in `src/app/(app)/admin/agents/actions.ts`.
- [ ] Staging database: the Kautis Staging project isn't applying migrations
      from the `staging` branch (empty migration history), so P44 hasn't run
      there.

---

## Working with Claude Code on this repo (token discipline)
> Session-by-session prompts live in `docs/07-getting-started.md`. If the two
> ever disagree, that file wins for *how to run a session*; this one wins for
> *what a phase contains*.
- `CLAUDE.md` stays under ~100 lines. Everything else lives in `docs/` and is
  read only when the task needs it. CLAUDE.md is re-sent every turn; `docs/` is not.
- `.claudeignore`: `node_modules/ .next/ dist/ coverage/ *.lock supabase/.temp/
  types/database.ts` (regenerate it, don't read it).
- Model routing: Sonnet for CRUD, forms, and tests. Opus for P1 (RLS design) and
  the import parser. Haiku for mechanical renames.
- One phase per session, then `/clear`. Never `/compact` mid-phase — you lose the
  schema details that make the policies correct.
- Ask for a plan before edits on P1 and P5; accept the diff, not the essay.
- Disable MCP servers you are not using in this repo — each adds tool-definition
  tokens to every message.
- Commit after every green DoD, so a bad session is one `git reset` away.
