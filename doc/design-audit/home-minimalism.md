# Home page: minimalism audit (2026-11-30)

One question only: is the Home page (`/`, `pages/dashboard.html.erb` and its partials) clean and minimal enough for "start my workout, log my exercises, done for the day"?

Status (2026-11-30): all 12 cuts were done on the branch `claude/home-page-ui-minimalism-309606` (owner approved them). The audit below describes the page before.

Read-only. Nothing in the app was changed by the audit itself. The page was looked at in headless Chrome at 390×844 (phone) and 1280 wide, on a disposable copy of the dev database (`fitness_app_minimal_audit`, server on port 3002 from this worktree). Today in the copy is Monday 30 Nov, an Upper day of the split "UL".

Skills used: **impeccable** (distill: strip to essence), **apple-design** (purpose, "simplicity, not minimalism"), **emil-design-eng** (noise in the details), **remove-animations** (motion on trial), **mobile-native** (one-handed phone use).

Screenshots: [evidence/home-minimalism/](evidence/home-minimalism/) (`phone--home--first-screen.png`, `phone--home--full.png`, `phone--home--all-open.png`, `phone--home--empty-user.png`, `desktop--home.png`).

## The numbers today

| | Today |
|---|---|
| Page height on a phone | 1,927 px (2.3 screens); 4,643 px with every fold open |
| Links and buttons in the page | 50 |
| Words of visible text | 151 |
| Sections | 5: date heading + Exercises button (95 px), Today card (165 px), split card (397 px), calendar (421 px), Recent workouts (588 px) |
| First screen shows | the date, the Exercises button, the Today card and the top half of the split card |

## Verdict

The page is tidy: no decoration, little motion, good spacing. It is not cluttered, it is **crowded**: it answers six questions at once (what is today, what did I do last time, what is my week, how much have I done this week, what is my month, what did I do recently). Only the first two matter at the gym.

Three things show what is wrong:

1. **The week is shown three times.** The week strip, the "This week" tiles (with a "Show days" fold) and the calendar's current-week row all describe the same seven days.
2. **The one action is small and far from the thumb.** "Start workout" is a `btn-sm` in the top-right corner of the Today card, the hardest spot to reach with one hand. Everything else on the page is about the same visual weight.
3. **Four nested folds.** A recent workout opens a panel, the panel opens "Show exercises", and an exercise pill opens its sets. The Today card and "This week" have folds of their own. Each fold is a decision.

## Findings

### 1. The essence (impeccable distill, apple-design "Purpose")

- **The primary goal is one button: Start workout / Continue.** Everything on the first screen should either be that button or help decide to press it ("last time" helps; the month does not).
- **The "20% that gives 80%":** today's workout, last time's numbers (for progressive overload), and the week at a glance. The calendar, the weekly totals and five recent workouts are review tools. History and the Month page already exist for review.

### 2. What to remove, merge or move

| # | Element | Problem | Proposal | Severity |
|---|---|---|---|---|
| 1 | "This week" tiles: Workouts, Exercises, Sets, Top weight, and "Show days" (`pages/_week_overview`) | Repeats the week strip just above it. On most days it reads `0 0 0 –`. 150 px of the split card | Remove from Home. The Month page already has the same tiles (`_summary_tiles`) | P1 |
| 2 | Calendar (`pages/_calendar`), open by default, 421 px | The week strip already marks planned, missed and extra days for this week. The month is review, not gym use | Start it **folded** (one row: "November 2026 ⌄ · Month"), or move it to the Month page / History | P1 |
| 3 | "Start workout" (`_today_box.html.erb:20`) | `btn-sm`, top right, competes with "Change", "Move a workout" and "Month", which are the same size | Full-width, normal-size button at the bottom of the Today card, in the thumb zone. The only filled button on the page | P1 |
| 4 | "Exercises" button under the date (`dashboard.html.erb:15`) | 80 px of the first screen for the catalogue, which you reach from inside a workout anyway (the picker) | Move to the Account page (a row "Exercise catalogue") or the Splits page. Frees the top of the screen | P2 |
| 5 | Big date heading "Monday, November 30" | 36 px heading, 95 px tall, says less than the card below it | Merge into the Today card: small "Mon 30 Nov" over "Upper day", which becomes the page's `h1` | P2 |
| 6 | "Last time" line | "Last time · Monday, November 16 · 9 exercises · 27 sets · Upper in U/R/L/U/L" wraps to two lines; "Upper in U/R/L/U/L" repeats today's workout and split | "Last time · Mon 16 Nov" (link). Keep "Show exercises" with the heaviest sets: that is what you need to beat | P2 |
| 7 | Recent workouts: 5 rows, each a dropdown with folds nested 3 deep (`_recent_workout`) | 588 px; dropdown → "Show exercises" → pill → sets. History already does this | 3 rows, each a plain link to its workout (one tap). The nested panel goes | P2 |
| 8 | Recent rows "Timer only" / "Nothing logged" | Empty workouts take a slot in a short list | Leave them out of Home's recent list (History still lists them). **Owner rule today: Recent workouts lists them. Needs your OK** | P3 |
| 9 | "Move a workout" button (`_week_moves`) | A full button with its own row (60 px) for a once-a-week action | A quiet text link beside "Change" in the card header | P3 |
| 10 | Split card's indigo border (`.split-card.is-active`) | On Home it is the only split card; the "active" ring tells nothing | Plain card border, like the others | P3 |
| 11 | Card headers with a divider line (all cards) | Header, rule, body: four ruled boxes stacked. Heavy chrome for short content | Headers without the rule, or section titles over the content | P3 |
| 12 | Empty account: calendar, legend and "No workouts logged yet" shown with no split | Three boxes with nothing in them around the one thing to do | With no split, show only "Create your first split" | P3 |

### 3. Details that add noise (emil-design-eng)

| Before | After | Why |
| --- | --- | --- |
| `btn btn-primary btn-sm` top-right of the Today card | full-width `btn btn-primary` at the card's foot | One obvious next action, sized for a thumb |
| "Last time · Monday, November 16 · 9 exercises · 27 sets · Upper in U/R/L/U/L" | "Last time · Mon 16 Nov" | `short_date` is already the list format; counts and source repeat the card |
| `h1` "Monday, November 30" + `h2` "Upper day" | eyebrow "Mon 30 Nov" + `h1` "Upper day" | One headline, the one that matters |
| "This week" tiles + "Show days" fold | nothing (on the Month page) | Duplicates the strip, mostly zeros |
| Calendar open, with a 4-item legend | folded calendar; legend only inside the fold | Review info behind one tap |
| `.split-card.is-active` indigo ring | plain `.card` | Decoration with no meaning on this page |
| "Move a workout" `btn-light` with an icon | `link-quiet` "Move" in the header | Rare action, quiet weight |
| Recent row: dropdown, chips, chevron, nested folds | row link: name, date · sets, chevron | One tap to the workout, no nesting |
| Solid indigo `.chip-split` on rows from other splits | keep (owner, 2026-11-28) | You asked for it to stand out; listed only so it's a conscious choice |

### 4. Motion (remove-animations)

Already restrained: folds are `.22s $ease-out` (`config/_bootstrap_variables.scss:69`), chevrons rotate with them (`components/_list_toggle.scss:22,43,60`, `pages/_dashboard_recent.scss:23,59`, `pages/_dashboard_calendar.scss:14`), buttons press in `scale(.97)` (`components/_layout.scss:101`), and colours fade in `.15s`.

- **Delete: none on its own.** Every animation passes the gate (feedback or state indication, under 300 ms).
- **The real gain is fewer folds.** Removing "This week → Show days" and the recent rows' nested folds removes their motion with them.
- **Kept:** the press scale (feedback on every tap), the fold height + chevron (shows where the content went), and the calendar day colour fade (pointer only).

### 5. Phone, one hand (mobile-native)

The platform layer is already right (tap highlight off, hover gated, safe areas, 16 px inputs, `touch-action: manipulation`; fixed in the earlier audit). The gaps are about layout:

- **The primary button is in the hardest thumb spot** (top right, y ≈ 260 on an 844 screen). Bottom of the Today card puts it at about y ≈ 330 with the cuts above, full width, so either thumb reaches it.
- **First screen:** today it ends mid split card. With items 1, 2, 4 and 5 done, the first screen holds the Today card, the week strip and the start of Recent workouts, so the whole day fits without scrolling.
- Needs a real phone to confirm thumb reach and feel; headless Chrome can't.

### 6. Don't over-cut (apple-design: "Simplicity, not minimalism")

- Keep "last time's heaviest sets" one tap away: it is the number you are trying to beat.
- Keep the week strip with its missed/extra marks: it answers "where am I this week" in one row.
- Keep a way to a forgotten workout: missed days are links in the strip and the calendar. Folding the calendar keeps this; deleting it from Home would lose it on the page.
- Keep the rest-day choices (Cardio, Show workouts) as they are: they already fold.

## The proposed Home (phone, top to bottom)

1. **Today card:** "Mon 30 Nov" (small), **Upper day** (h1), "Last time · Mon 16 Nov", "Show exercises" (folded, heaviest sets), and a full-width **Start workout**.
2. **This week:** split name, with "Change" and "Move" as quiet links; the week strip. Nothing else.
3. **Recent workouts:** 3 rows, each one link. "History" in the header.
4. **Calendar:** folded, one row; "Month" link.

Removed from Home: the "This week" tiles and day list (on the Month page already), the Exercises button (to Account or Splits), the big date heading (merged), the recent rows' nested folds.

Estimated page height on a phone: about 1,000 px instead of 1,927, with all you need for the day on the first screen.

## Product rules this touches (need your OK)

- The Home page's order and contents were set on 2026-11-24 ("the Today box, the active split card, the calendar and Recent workouts"). The proposal keeps all four but folds the calendar and trims the split card.
- "History and Recent workouts still list such a workout" (empty ones): item 8 would change Recent workouts.
- `Dashboard#week_summary` and `week_overview` would no longer be shown on Home; the Month page keeps the tiles. `logs_count` and `sets_count` are already kept unshown at your request; the same can apply here.
- Tests that will change with it: `test/integration/dashboard_flow_test.rb` (8 checks of "This week" / the week overview), `cardio_flow_test.rb` (1), and possibly `navigation_flow_test.rb` (the Exercises link). Those would be updated only because you asked for the change, not to make them pass.
