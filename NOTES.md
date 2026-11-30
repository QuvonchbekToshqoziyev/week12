# Lab 12 · People Book — Lab Notes

## Part 1 · Setup and First Request

### 1. `seed` vs. no `seed`
- **With `seed=lab12` (`results=3`)**: Running `bin/peek.dart` twice returned the exact same three people both times (`Douglas Cruz`, `Ibralina da Mata`, `ایلیا قاسمی`).
- **Without `seed`**: Each run generated a random server seed (e.g. `d5ff6d3a7cd6d8f3`, `a438436ec5be4264`) and returned completely different people every time.
- **Why `seed` matters**:
  - **Paging**: Without a fixed `seed`, requesting `page=2` produces an unrelated random batch instead of continuing the same list.
  - **Tests**: A fixed seed guarantees repeatable responses for deterministic fixtures and manual verification.

### 2. Inspecting `test/fixtures/people.json`
- **Object nested two levels deep**: Inside each element of `results[]`, `location` contains nested objects such as `location.street` (`number`, `name`), `location.coordinates` (`latitude`, `longitude`), and `location.timezone` (`offset`, `description`).
- **Number sent as a string**: `location.coordinates.latitude` (e.g. `"87.3217"`) and `location.coordinates.longitude` (e.g. `"-113.9607"`). (Note: `location.postcode` can also arrive as a string depending on country.)
- **Unique ID candidate**: `login.uuid` (e.g. `"42f5dc11-3943-49d6-8f79-581949b5c22f"`), because `id.value` can be `null` (as seen in the 3rd person in `people.json`, where `nat` is `"IR"` and `id.value` is `null`).

### 3. `results=20` with `nat=us,gb,nl` — `postcode.runtimeType`
Running `results=20&nat=us,gb,nl` returned two types for `location['postcode']`:
- `int` for `US` postcodes (e.g. `87854`, `80171`).
- `String` for `GB` (e.g. `'G8 4AE'`, `'QD9 8WE'`) and `NL` (e.g. `'8861 JN'`, `'7254 DO'`) postcodes.

Casting directly with `as String` or `as int` would throw a `TypeError`; `.toString()` safely handles both.

### 4. Adding `gender=female` with `seed=lab12`
- Requesting `?results=5&seed=lab12&gender=female` returned `Douglas Cruz` (`male`), `Ibralina da Mata` (`female`), `ایلیا قاسمی` (`male`), `Kenan Rosvold` (`male`), and `Morgane Lambert` (`female`).
- **Observation**: `gender=female` is **not respected** when combined with `seed`; the `seed` takes precedence and replays the mixed-gender seeded sequence. (By contrast, `nat` *is* respected together with `seed`.)

### 5. No `total` in `info` — impact on "Load more"
- `info` only contains `seed`, `results`, `page`, and `version`—there is no total count.
- A "Load more" button cannot compute or display total pages (e.g. "Page 1 of 5") or know ahead of time when the dataset ends; it simply requests `page + 1` on demand with the same `seed` and stops/disables only if an empty `results` list comes back.

## Part 2 · Models and the API Service

### 1. `coordinates.latitude` as `"-69.8246"`
- Because the JSON value is a `String`, casting with `as double` throws a `TypeError` at runtime (`type 'String' is not a subtype of type 'double' in type cast`).
- The right call is `double.parse(coordinates['latitude'].toString())` (or `double.parse(coordinates['latitude'] as String)`), which converts the numeric string into a Dart `double`.

### 2. Why ignoring unused keys (like `login.password` and hashes) is the right default
- **Security & privacy**: Passwords and hashes should never be kept in memory, logs, or local SQLite storage when the app does not need them.
- **Resilience & decoupling**: Only parsing the fields the app actually uses keeps the model smaller and prevents crashes if the API changes or removes unused fields.

## Part 3 · A Cubit for the People List

### 1. Why Retry keeps the seed while pull-to-refresh changes it
- **Retry** recovers from a temporary network/API failure, so keeping the same `seed` ensures the user still gets the exact list they were trying to load (matching their saved settings and paging sequence).
- **Pull-to-refresh** explicitly asks for fresh people; generating a new `seed` gives a different generated dataset instead of returning the exact same people again.

### 2. Why Lab 11 needed a second request for details and this lab does not
- Lab 11's list endpoint returned summary items, requiring a second `GET /resource/:id` call to fetch full item details.
- `randomuser.me` is stateless and has no `/users/:id` lookup endpoint; instead, the single list response (`results[]`) already returns all fields needed for the details screen, so the `Person` object is passed directly.

## Part 4 · Settings with `shared_preferences`

### 1. What belongs in `shared_preferences` vs. what does not
- **Theme (`dark_mode`)** — **Belongs**: a single boolean preference read synchronously at startup so frame 1 renders in the chosen theme.
- **Login token** — **Does not belong**: `shared_preferences` writes unencrypted plain files on disk; sensitive credentials require encrypted storage (Android Keystore / iOS Keychain via `flutter_secure_storage`).
- **500 favourite people** — **Does not belong**: multi-column structured records that need querying, sorting, counting, and partial reads belong in SQLite rather than loading a huge key-value blob into memory.
- **Last seed** — **Belongs**: a single small string setting that restores the user's current list across restarts.

### 2. Misspelling the key in one getter only
- **Does the compiler complain?** No—keys are plain `String` literals/constants, so a typo compiles without warning.
- **What does the user see?** The setter writes under the real key while the misspelled getter looks up a non-existent key, gets `null`, and always returns the default value (making the setting appear broken or reset on every read/restart).

### 3. On-disk storage format (Android)
- On Android, `shared_preferences` stores values as an XML file inside the app's private data directory: `/data/data/<package_name>/shared_prefs/FlutterSharedPreferences.xml`.
- Inside the `<map>` element, each Dart key is prefixed with `flutter.` (for example: `<boolean name="flutter.dark_mode" value="true" />`, `<long name="flutter.page_size" value="50" />`, `<string name="flutter.seed">...</string>`).

### 4. Uninstalling and reinstalling the app
- Uninstalling deletes the app's private data directory (including `FlutterSharedPreferences.xml`), so reinstalling starts from defaults (`darkMode: false`, `pageSize: 20`, empty `nationalities`, and a new generated `seed`).

## Part 5 · Favourites in SQLite

### 1. Column type choices (`T16`)
- `birthday` (`DateTime`) → `TEXT NOT NULL` storing ISO-8601 (`toIso8601String()`), readable in SQL inspection and lossless via `DateTime.parse`.
- `latitude`, `longitude` (`double`) → `REAL NOT NULL`.
- `id_value` (`String?`) → `TEXT` (nullable, without `NOT NULL`).

### 2. String interpolation vs. `whereArgs` (`?`) on `"O'Brien"`
- **Interpolated SQL**: `'SELECT * FROM favourites WHERE first_name LIKE \'%$text%\' OR last_name LIKE \'%$text%\''` turns into `LIKE '%O'Brien%'`, which terminates the SQL string literal early at the apostrophe and throws a SQLite syntax error (`near "Brien": syntax error`), and also exposes the query to SQL injection.
- **`whereArgs` (`?`)**: Passes `'%O\'Brien%'` as a bound parameter so SQLite treats the entire string strictly as data, never as SQL syntax.

### 3. Why `no such column` happens after `T16`, and two ways to fix it
- **Cause**: `onCreate` runs only when the database file does not exist yet. A device that already created `people_book.db` at version 1 keeps the old columns, so inserts/queries referencing new columns fail with `no such column`.
- **Two fixes**:
  1. Uninstall/clear app data so `onCreate` runs again from scratch.
  2. Increment `version` and run `ALTER TABLE` inside `onUpgrade`.
- **Which is acceptable for real users**: Only **#2 (`version` + `onUpgrade`)** is acceptable in production because uninstalling destroys all saved user favourites.

### 4. Why the table stores the whole person instead of just `uuid`
- `randomuser.me` is stateless and read-only—it cannot look up a single person by `uuid`, and favourites must work offline (in airplane mode) without any network calls.

### 5. `SELECT nat, COUNT(*) FROM favourites GROUP BY nat`
- Run in Android Studio's **App Inspection → Database Inspector** on `people_book.db` while populated with favourites (for example, saving the 3 fixture people returns `US | 1`, `BR | 1`, `IR | 1`). *(Paste your live emulator/device output here during demo if requested.)*

### 6. Stretch Goal 4 · Why `POST https://dummyjson.com/users/add` cannot be fetched afterwards
- `dummyjson.com/users/add` is a stateless mock endpoint: it simulates creation and echoes back a new object with a synthetic `id` (e.g. `209`), but it never persists the record to a real server database, so a follow-up `GET /users/<id>` returns `404 Not Found`.

---

## Checkpoint Questions

### 1. Trace one person from HTTP response to SQLite row and back after an offline restart
1. **HTTP response body (`String`)** in `lib/data/people_api.dart` (`PeopleApi._get`).
2. **Decoded JSON (`Map<String, dynamic>`)** via `jsonDecode(response.body)` in `lib/data/people_api.dart`.
3. **Page wrapper (`PeoplePage`) and flattened model (`Person`)** via `PeoplePage.fromJson` (`lib/models/people_page.dart`) and `Person.fromJson` (`lib/models/person.dart`).
4. **Cubit state (`PeopleLoaded`)** emitted by `PeopleCubit.load` (`lib/cubit/people_cubit.dart`) and rendered in `PeopleScreen` (`lib/screens/people_screen.dart`).
5. **SQLite insert (`Map<String, Object?>` row)** via `Person.toMap()` (`lib/models/person.dart`) inside `FavouritesDb.add` (`lib/data/favourites_db.dart`), triggered by `FavouritesCubit.toggle` (`lib/cubit/favourites_cubit.dart`).
6. **After offline restart**: `main()` (`lib/main.dart`) opens `FavouritesDb.open()`, `FavouritesCubit.load()` queries `FavouritesDb.all()`, `Person.fromMap(row)` (`lib/models/person.dart`) reconstructs `Person` objects, `FavouritesCubit` emits `FavouritesLoaded`, and `FavouritesScreen` (`lib/screens/favourites_screen.dart`) renders them without network access.

### 2. Three storage layers in People Book
1. **Network (`randomuser.me`)**: Keeps generated people. Does not belong in `shared_preferences` (too large/structured) or solely in SQLite (needs internet to generate fresh random people).
2. **`shared_preferences` (`SettingsStore`)**: Keeps small key-value settings (`dark_mode`, `page_size`, `nationalities`, `seed`, `recent_searches`). Does not belong on the network (read-only API stores nothing) or SQLite (overkill for scalar settings needed synchronously before frame 1).
3. **SQLite (`FavouritesDb`)**: Keeps saved favourite `Person` records (and `cached_people`). Does not belong on the network (API is read-only) or `shared_preferences` (needs SQL filtering with `LIKE`, sorting, `COUNT(*)`, `AVG`/`GROUP BY`, and migrations).

### 3. `seed` + `page` together, and why the app saves the `seed`
- `seed` fixes the API's random generator stream so `page=1`, `page=2`, etc. form deterministic, non-overlapping slices of one list.
- Saving `seed` in `shared_preferences` ensures restarting the app restores the same people list instead of generating a completely different one on every launch.

### 4. `onCreate` vs. `onUpgrade`, and the cost of reinstalling
- `onCreate` runs **only once** when the database file does not exist yet.
- `onUpgrade` runs when an existing database file on disk has a lower `version` than `OpenDatabaseOptions.version`.
- Using reinstall/uninstall as a "migration" wipes the app's private data directory, permanently deleting every user's saved favourites and notes.

### 5. `?` query arguments and constant preference keys
- **`?` (`whereArgs`)**: Prevents SQL injection and syntax crashes when user text contains SQL metacharacters such as apostrophes (`O'Brien`).
- **Constant preference keys**: Prevents silent runtime key-mismatch bugs where a typo in a getter/setter string compiles cleanly yet reads `null` (resetting the setting to default) or writes to an orphaned key.

