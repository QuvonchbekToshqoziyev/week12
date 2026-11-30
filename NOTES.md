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
