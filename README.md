# Field Visits

A small offline-first app for a field agent who visits shops all day and often
has no signal. Log a visit, see today's visits, and trust that nothing is lost
when the network drops.

Built with Flutter. The "server" is a local stub, so no account or backend is
needed.

## Run it

Needs Flutter 3.19 or newer and a running emulator or simulator.

```sh
sh run.sh
```

That generates the `android/` and `ios/` folders on first run (they are not
committed), installs packages, runs the tests, and starts the app. To do it by
hand:

```sh
flutter create --platforms=android,ios --project-name field_visits .
flutter pub get
flutter test
flutter run
```

## Try the offline case

1. Turn on **Simulate no signal** at the top of the main screen.
2. Tap **Log visit**, fill in a shop, pick an outcome, and save.
3. The visit appears in the list straight away, marked **Not synced**, with a
   banner saying how many are waiting.
4. Fully close the app and open it again. The visit is still there.
5. Turn the switch off. The app retries on its own (or tap **Sync now**), and
   the visit changes to **Synced**.

## How it works

The rule is: **save on the phone first, send second.**

| Piece | File | Job |
| --- | --- | --- |
| Visit | `lib/models/visit.dart` | The data. `syncedAt == null` means "not synced". |
| Store | `lib/data/visit_store.dart` | Saves all visits as JSON in `shared_preferences`, so they survive a restart. |
| Fake API | `lib/data/visit_api.dart` | Stand-in server. Can be switched offline. Ignores a repeated visit id. |
| Sync service | `lib/sync/sync_service.dart` | Sends one visit; retries 4 times with waits of 1s, 2s, 4s. |
| Controller | `lib/state/visit_controller.dart` | Owns the list, saves, and decides when to sync. |
| Screens | `lib/ui/` | Today's visits, and the log-a-visit form. |

Syncing is tried when: the app starts, a visit is saved, the user taps
**Sync now**, and every 30 seconds while something is waiting. Visits are sent
oldest first. If a visit still fails after its retries, the app stops for that
round (the network is probably down) instead of retrying every other visit too.

Each visit has an id made on the phone. It is sent with the upload, so if the
server got the visit but the reply was lost, the retry is recognised as a
duplicate and the visit is not stored twice.

## Tests

```sh
flutter test
```

- `test/sync_service_test.dart`: first-try success, retry with doubling waits,
  giving up after the last attempt, and no duplicate on a repeated send.
- `test/visit_controller_test.dart`: a visit logged offline is kept, is still
  there after a "restart" (a new controller reading the same storage), and syncs
  once signal returns.

## What I left out

- The shop-front photo, and the screen recording (both optional).
- A real backend. `FakeVisitApi` is the one place to replace.

## What I would change next

Replace the single JSON string with SQLite (for example `drift`). It is fine for
one day of visits, but it rewrites the whole list on every save, and a real app
would want history, and would sync only the changed rows.
