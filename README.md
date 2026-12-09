# urfunfarming_mobile

[![CI](https://github.com/paramitasan/urFunFarming_mobile/actions/workflows/main.yaml/badge.svg)](https://github.com/paramitasan/urFunFarming_mobile/actions/workflows/main.yaml)

**Urban Farming Community and Local Harvest Marketplace**

Platform-Based Programming (PBP) Final Group Project (Theme: Sustainable Living)<br>
Faculty of Computer Science, Universitas Indonesia, Odd Semester 2026/2027



## Project Links

| Resource | Link |
| --- | --- |
| Repository | https://github.com/paramitasan/urFunFarming_mobile/ |
| Django website repository (backend and API) | https://github.com/paramitasan/urFunFarming |
| Deployed app (PWS) | https://paramita-santoso-urfunfarming.pws.cs.ui.ac.id/ |
| External API | [BMKG public weather forecast API](https://data.bmkg.go.id/prakiraan-cuaca/) |
| Figma design | https://www.figma.com/design/rDovEM0bwhNE0xkgKZhwV4/Farmerzz?node-id=832-265 |
| APK | [Download v1.0.2](https://github.com/paramitasan/urFunFarming_mobile/releases/tag/v1.0.2) |
| Promotion video | [Watch on YouTube](https://youtu.be/3Heea9llm2A) |



## About the App

urFunFarming connects small urban growers with each other and with people nearby who want locally grown food. A resident who grows vegetables or herbs on a balcony, rooftop, small garden or hydroponic setup can:

- record their gardens and the plants in them,
- keep a dated journal with photos of how each plant is growing,
- plan plant care around the weather forecast,
- post surplus harvest in a marketplace so buyers nearby can arrange pickup,
- ask and answer growing questions in a community forum.

**Why it matters:** many people in the city grow a few plants but learn alone, and extra harvest often goes to waste. The app helps them keep track of their plants, learn from other growers and sell surplus food locally, which means less food waste and more people growing their own food.

The app is the mobile version of our website. It has no database of its own: every page reads and saves through the website's REST API on PWS, so the app and the website always show the same data.



## Group Members and Modules

| Full name | NPM | Assigned module |
| --- | --- | --- |
| Angin Putih Ranulaksmi Tsurayya Hapsoro | 2506557936 | 3 |
| Azkal Azkiya Arifi Putra | 2506636991 | 2 |
| Marcel Mikula | 2606816592 | 4 |
| Muhamad Idris Kamal | 2506637073 | 1 |
| Paramita Santoso | 2506554171 | 6 |
| Tahir Ahmad | 2606816466 | 5 |

Module names: 1. Landing Page, Authentication and User Profiles; 2. Gardens and Plantings; 3. Plant Progress Journal; 4. Harvest Marketplace; 5. Care Planning and Weather; 6. Community Questions and Answers (Forum).

Everyone keeps the module they built on the website. For the app, each member writes the Django REST Framework endpoints for their module in the website repo and the Flutter pages that use them.



## User Roles

| Role | What they can do |
| --- | --- |
| Visitor (not logged in) | See the home page, browse marketplace listings, explore public gardens and read forum question titles. The app asks them to log in when they try to do something that needs an account. |
| Grower | Everything a buyer can do, plus manage their own gardens and plantings, write plant journal entries, set each plant journal public or private, plan care tasks and post harvest listings. |
| Buyer | See growers' contact details on listings, read public gardens and public plant journals, and ask, answer and vote in the forum. |
| Administrator | Manage users and moderate all records through the Django admin on the website. |

One account can be both a grower and a buyer (`accounts.Profile` has `is_grower` and `is_buyer`). Being logged in never lets a user edit someone else's records: the API checks the owner on every change, and private records are filtered out on the server, not only hidden in the app.



## App Navigation

Every module has its own page. Pages are reached from two floating bottom bars and from the tiles on the Home page.

| Module | Where in the app | Code |
| --- | --- | --- |
| 1. Authentication and Profiles | Avatar (top right) → Profile | `lib/auth/` |
| 2. Gardens and Plantings | Grower tools bar → My gardens; Main bar → Explore (public gardens); Home tiles | `lib/gardens/`, `lib/explore/` |
| 3. Plant Progress Journal | Grower tools bar → Plant journal; Home tile | `lib/journal/` |
| 4. Harvest Marketplace | Main bar → Market; Home tile | `lib/marketplace/` |
| 5. Care Planning and Weather | Grower tools bar → Plant care; Home tile | `lib/care/` |
| 6. Community Q&A Forum | Main bar → Forum; Home tile | `lib/forum/` |

The main bar (Home, Market, Forum, Explore) is shown to everyone. Growers also get a grower tools bar above it (My gardens, Plant journal, Plant care).



## How the App Is Built

**Stack:** Flutter and Dart, [`http`](https://pub.dev/packages/http) for the API, [`flutter_svg`](https://pub.dev/packages/flutter_svg) for the icons from Figma, [`provider`](https://pub.dev/packages/provider) for state and [`image_picker`](https://pub.dev/packages/image_picker) for photo uploads.

```
lib/
  main.dart          starts the app
  config.dart        the API address (PWS by default)
  theme.dart         ONE shared theme: AppColors, Poppins, AppCardStyle
  screens/           app shell (both bottom bars, navigation) and the home pages
  widgets/           shared widgets: buttons, fields, alerts, nav bars, empty state
  auth/              module 1
  gardens/, explore/ module 2
  journal/           module 3
  marketplace/       module 4
  care/              module 5
  forum/             module 6
assets/              Poppins font, SVG icons and images
docs/                longer pages for some modules
```

**Theme.** All colors and the font live in `lib/theme.dart`. Pages use `AppColors` and `AppCardStyle` instead of typing hex codes, so every module looks like one app. Font: Poppins. Main colors: green `#21C37E`, forest `#125133`, amber `#EA9E26`, background `#E6F0DC`, card `#FBFDFB`.

**State and data flow.**

```
page  ->  provider / page state  ->  api class  ->  REST endpoint (PWS)  ->  DRF view  ->  database
```

- Models are plain Dart classes with hand-written `fromJson`.
- Every finished page has loading, empty and error states (with a retry button), and actions give feedback with a SnackBar or a dialog.
- Search fields wait a moment after you stop typing before calling the API.



## Design and Screenshots

The design was made in Figma first, then built in Flutter. Each module has its own page in the group Figma file, with the normal screens plus loading, empty, error, form error and logged out states.

[Open the Figma file](https://www.figma.com/design/rDovEM0bwhNE0xkgKZhwV4/Farmerzz?node-id=832-265).

Here are three screens from the Figma file for each module. Gardens and Plant care are screenshots of the running app. Marketplace doesn't have its own app frames in Figma yet, so its screens come from the mobile layout of the website, which the app follows.

### Home and profile

Home in the morning, home in the evening, and the profile page.

<p>
  <img src="docs/screenshots/home.png" width="250" alt="Home and profile 1">
  <img src="docs/screenshots/home-2.png" width="250" alt="Home and profile 2">
  <img src="docs/screenshots/home-3.png" width="250" alt="Home and profile 3">
</p>

### Gardens

My gardens, Explore gardens, and the Add garden form, taken from the running app. The lists show "Could not load" because the gardens API wasn't on the live server yet when these were taken.

<p>
  <img src="docs/screenshots/gardens.png" width="250" alt="Gardens 1">
  <img src="docs/screenshots/gardens-2.png" width="250" alt="Gardens 2">
  <img src="docs/screenshots/gardens-3.png" width="250" alt="Gardens 3">
</p>

### Plant journal

Journal list, a plant timeline, and the filters sheet.

<p>
  <img src="docs/screenshots/journal.png" width="250" alt="Plant journal 1">
  <img src="docs/screenshots/journal-2.png" width="250" alt="Plant journal 2">
  <img src="docs/screenshots/journal-3.png" width="250" alt="Plant journal 3">
</p>

### Marketplace

Marketplace page, harvest listings, and the end of the list.

<p>
  <img src="docs/screenshots/marketplace.png" width="250" alt="Marketplace 1">
  <img src="docs/screenshots/marketplace-2.png" width="250" alt="Marketplace 2">
  <img src="docs/screenshots/marketplace-3.png" width="250" alt="Marketplace 3">
</p>

### Plant care

Plant care with today's BMKG weather, the task list, and the Add task form, taken from the running app.

<p>
  <img src="docs/screenshots/care.png" width="250" alt="Plant care 1">
  <img src="docs/screenshots/care-2.png" width="250" alt="Plant care 2">
  <img src="docs/screenshots/care-3.png" width="250" alt="Plant care 3">
</p>

### Forum

Forum feed, editing a post, and deleting a post.

<p>
  <img src="docs/screenshots/forum.png" width="250" alt="Forum 1">
  <img src="docs/screenshots/forum-2.png" width="250" alt="Forum 2">
  <img src="docs/screenshots/forum-3.png" width="250" alt="Forum 3">
</p>


## Web Service & Data Integration (Flutter ↔ PWS Django REST Framework)

`urfunfarming_mobile` communicates with the **urFunFarming** web application deployed on **PWS (Pacil Web Service)** through a RESTful JSON API built with **Django REST Framework (DRF)**. Both the web and mobile clients share the same backend database, so user accounts, gardens, plant journals, care tasks, marketplace listings and forum threads stay in sync. The Django code and the API live in the [website repo](https://github.com/paramitasan/urFunFarming), and the full API guide is [`docs/API_AUTH.md`](https://github.com/paramitasan/urFunFarming/blob/main/docs/API_AUTH.md).


### Architecture & Request Flow

1. **Client Layer (Flutter / Dart):** screens send HTTP requests (`http` package) to the PWS HTTPS endpoints and parse the JSON responses into Dart model classes (`fromJson`).
2. **API & Serialization Layer (Django REST Framework):** requests are routed to DRF views on PWS. Serializers and the website's own forms validate the data, so the app follows the same rules as the website.
3. **Authentication & Authorization:**
   - Users log in or register through the `/api/auth/` endpoints.
   - Login returns a token. The app keeps one session and sends `Authorization: Token <token>` with every later request, so all modules share the same login.
   - If the server answers 401 (the token expired), the app drops the token and retries the request once as a visitor, or asks the user to log in again where an account is required.
   - Role flags (`is_grower` and `is_buyer`) come back on login, so the app shows or hides grower and buyer actions, while DRF permission classes enforce ownership on the server.
4. **External Weather Integration:** care planning and marketplace pickup times use forecast data from the [BMKG public weather forecast API](https://data.bmkg.go.id/prakiraan-cuaca/), loaded and cached by the Django backend.


### Core API Endpoints Overview

| Module | Endpoint |
| --- | --- |
| Auth & Profiles | `POST /api/auth/register/`, `POST /api/auth/login/`, `POST /api/auth/logout/`, `GET /api/auth/me/`, `GET/POST /api/auth/profile/`, `GET /api/auth/locations/`, `POST /api/auth/password/`, `POST /api/auth/delete/` |
| Gardens & Plantings | `POST /gardens/api/`, `GET /gardens/api/mine/`, `GET /gardens/api/explore/`, `GET /gardens/api/explore/<id>/`, `GET/PUT/DELETE /gardens/api/<id>/`, `GET/POST /gardens/api/<id>/plantings/`, `GET/PUT/DELETE /gardens/api/<id>/plantings/<id>/` |
| Plant Progress Journal | `GET /api/journal/`, `GET /api/journal/my-plants/`, `GET /api/journal/plants/<id>/`, `POST /api/journal/plants/<id>/visibility/`, `DELETE /api/journal/plants/<id>/entries/`, `POST /api/journal/entries/`, `GET/PUT/DELETE /api/journal/entries/<id>/` |
| Harvest Marketplace | `GET/POST /api/marketplace/listings/`, `GET/PATCH/PUT/DELETE /api/marketplace/listings/<id>/`, `GET /api/marketplace/mine/`, `GET /api/marketplace/listings/<id>/pickup-weather/` |
| Care Planning & Weather | `GET/POST /api/care/tasks/`, `GET/PUT/DELETE /api/care/tasks/<id>/`, `POST /api/care/tasks/<id>/status/`, `GET /api/care/my-plantings/`, `GET/PUT /api/care/settings/`, `GET /api/care/weather/` |
| Community Q&A Forum | `GET/POST /api/forum/`, `GET/PUT/PATCH/DELETE /api/forum/<id>/`, `POST /api/forum/<id>/vote/`, `POST /api/forum/<id>/answered/`, `POST /api/forum/<id>/replies/`, `PUT/DELETE /api/forum/replies/<id>/`, `POST /api/forum/replies/<id>/vote/`, `GET /api/forum/topics/` |

- **Lists** are paged: `{count, page, num_pages, results}`.
- **Errors:** `400` with a message per field (the forms show it under that field), `401` without a valid token, `403` when the record isn't yours or your role can't do it, `404` when it doesn't exist.
- **Photos:** endpoints that take photos accept a link or a file upload (`multipart/form-data`).



## Per Module

### Module 1: Landing Page, Authentication and User Profiles (Idris)

- **Scope:** home page for visitors and members, register (as a grower, a buyer or both), log in, log out, view and edit the profile, change password and delete the account.


### Module 2: Gardens and Plantings (Azkal)

- **Scope:** browse public urban gardens, manage personal garden spaces (balcony, rooftop, hydroponic) and their plantings with full create, edit and delete.


### Module 3: Plant Progress Journal (Ranu)

- **Scope:** dated growth logs per planting (height, stage, health, notes and up to 5 photos), with search, filters and sorting, a full screen photo viewer, and public or private visibility per plant.
- **How to open it:** from **Plant journal** in the grower tools bar or the Home tile. It can also be opened through **Gardens** (Module 2): open a garden from **My gardens** or from the **Explore** tab, then tap a plant to see its journal. Gardens still has errors right now, so that way might not work.


### Module 4: Harvest Marketplace (Marcel)

- [Marcel Mikula · 2606816592: scope, mobile screens, Django API and local demo](docs/marketplace.md). Open it from the **Market** tab in the bottom bar.


### Module 5: Care Planning and Weather (Tahir)

- **Scope:** plant care task reminders paired with local weather forecasts from the BMKG API.
- [Tahir Ahmad · 2606816466: scope, mobile screens, Django API and local demo](docs/care.md). Open it from **Plant care** in the grower tools bar.


### Module 6: Community Questions and Answers (Paramita)

- **Scope:** community Q&A feed where buyers and growers post questions, reply, vote on helpful answers and mark a question as answered.



## How to Run

You need Flutter 3.24.5 or newer.

```bash
git clone https://github.com/paramitasan/urFunFarming_mobile.git
cd urFunFarming_mobile
flutter pub get
flutter run
```

The app uses the PWS site by default (set in `lib/config.dart`). To use another backend, for example Django on your own machine:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

To run the Django backend on your own machine, clone the [website repo](https://github.com/paramitasan/urFunFarming) and start it:

```bash
git clone https://github.com/paramitasan/urFunFarming.git
cd urFunFarming
python -m venv env
env\Scripts\activate   # on Mac or Linux: source env/bin/activate
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver
```

On the Android emulator use `http://10.0.2.2:8000` (that's how the emulator reaches your computer).

**To test it like a phone in Chrome:** press `Ctrl + Shift + I`, then `Ctrl + Shift + M` and pick a phone.

To try the marketplace in Chrome together with the Django API, `tool/demo_marketplace.sh` starts both and serves the app at http://127.0.0.1:8000/app/.

**Building the APK:**

```bash
flutter build apk --release
```

The file is `build/app/outputs/flutter-apk/app-release.apk`.



## Tests, CI and Releases

```bash
flutter analyze
flutter test
```

- The tests cover the API classes (with a fake server), the providers and the pages: loading, empty and error states, forms and their validation, navigation, login and logout.
- Tests never use the real internet. They use `MockClient` from the `http` package.
- **CI:** GitHub Actions (`.github/workflows/main.yaml`, using Very Good Workflows) checks formatting, runs `flutter analyze` and runs all tests on every pull request and on pushes to `main` and feature branches.
- **Releases:** pushing a tag like `v1.0.0` runs the checks again, builds the release APK and attaches it to a [GitHub Release](https://github.com/paramitasan/urFunFarming_mobile/releases).



## Git Flow and Team Rules

- Everyone works on their own branch (`feat/...`, `fix/...`, `docs/...`) and opens a pull request. Nobody commits straight to `main`.
- Commit messages start with `feat:`, `fix:`, `style:`, `refactor:`, `test:`, `docs:` or `chore:`, and each commit is one small change.
- Run `flutter analyze` and `flutter test` before opening a pull request.
- Changes to shared files (`app_shell.dart`, `theme.dart`, `pubspec.yaml`) stay small and are announced in the group chat.

### Keep the app building on Flutter 3.24.5

- Import `package:flutter/material.dart`, not `material_ui`. Put these two lines above the import in every new file:
  `// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.` and
  `// ignore: deprecated_member_use`.
- Use `withAlpha(...)` instead of `withValues(alpha: ...)`.
- Don't use `spacing:` on `Row` or `Column`; use `SizedBox` gaps.
- Style cards with `AppCardStyle` (in `lib/theme.dart`), not `cardTheme`.
- Use `value:` instead of `initialValue:` on `DropdownButtonFormField`.
- Don't commit `pubspec.lock`.



## Adding a Module to the App

The app shell, theme and login are already set up, so a module only needs its own folder in `lib/`:

1. **Models and API class** (copy `lib/journal/journal_api.dart` or `lib/care/care_api.dart`): read the token from the shared session and handle `401` the same way.
2. **Screens and widgets** in your module folder. Use `AppColors`, `AppCardStyle` and the shared widgets in `lib/widgets/`, and give every page a loading, an empty and an error state.
3. **Hook it up** in `lib/screens/app_shell.dart` by replacing your placeholder page with your real one (one line).
4. **Tests** in `test/`, with `MockClient` for the API.



## Packages

- `http`: calls the Django REST API.
- `flutter_svg`: draws the icons exported from our Figma design.
- `provider`: keeps page state (loading, data, error, filters) outside the widgets.
- `image_picker`: picks photos from the phone gallery for uploads.



## Credits

- **Font:** [Poppins](https://fonts.google.com/specimen/Poppins), SIL Open Font License (`assets/fonts/OFL.txt`).
- **Icons:** drawn in our Figma file and exported as SVG.
- **Weather data:** [BMKG public weather forecast API](https://data.bmkg.go.id/prakiraan-cuaca/).
- **Photos:** our own photos and free photos from Unsplash and Pexels, listed in the [website repo's `docs/credits.md`](https://github.com/paramitasan/urFunFarming/blob/main/docs/credits.md).
- **Packages:** Flutter, `http`, `flutter_svg`, `provider` and `image_picker`, each under its own open source license.



## AI Assistance

### 1. Landing Page, Authentication and User Profiles (Idris)

**Tools and purpose**

- **Claude** as a reference and troubleshooting assistant. I primarily used it to look up concepts and configurations that were not covered in class, such as setting up CI pipelines, configuring CORS headers for `flutter run -d chrome`, resolving Android Gradle and JDK 17 compatibility issues, configuring local emulators, and checking specific Flutter 3.24.5 APIs. It also helped review my implementation plans. Inside VS Code, I used Claude Code as a secondary coding and auditing assistant: while I wrote most of the Flutter application and Django API code myself, I used it for boilerplate scaffolding, writing CI configurations and unit/widget test cases with mock HTTP clients, and running a pre-merge audit to catch edge cases (such as layout overlaps and state refresh bugs).

**Workflow and prompt strategy**

- I designed the architecture, UI/UX flows, and backend endpoints myself, including the double bottom navbar, visitor-first mode with a login sheet, time-of-day greetings, removing the cart flow to match the web marketplace, adjusting the grower tools bar, and adding a scroll fade behind the floating bars.
- Work was split across two branches (feat/home-and-navigation and feat/auth-and-profile). Whenever I used Claude Code for scaffolding, CI setup, or test case generation, I constrained it to small, incremental steps and handled all Git staging, commit messages, branching, and merges manually.
- Before merging, I ran an audit prompt to check for layout clipping, state-sync delays, and small-screen scaling issues, reviewing each finding before applying fixes.

**Limitations and manual fixes**

- **Environment and local setup:** Running the app locally initially failed due to a mismatch between Android Studio's bundled Java version and the project's Gradle version, which I resolved manually by configuring JDK 17. Web testing in Chrome also failed due to blocked requests until I configured `localhost` CORS headers on `/api/` endpoints in Django.

- **UI and state edge cases:** During testing and auditing, several issues were identified and resolved with regression tests:
  - Floating bottom bars initially clipped card edges with a hard cutoff (fixed by adding a scroll fade) and covered the "Post a harvest" button in the marketplace.
  - Logging in from a listing or having a token expire did not immediately refresh the app bar and Home screen state until switching tabs.

### 2. Gardens and Plantings (Azkal)

<!-- Azkal adds their disclosure here. -->

### 3. Plant Progress Journal (Ranu)

**Tools and purpose**

- **Claude (chat)**, used for: planning my module in small steps, writing the prompt for each step, checking Claude Code's plans, explaining things I didn't understand (for example Hero animations, Info.plist and why CI failed), and putting together this README with the screenshots from our Figma file.
- **Claude Code (VS Code)**, used for: writing most of my code. On the Django side: the journal REST API (list with stage, health and sort filters, plant timeline, entry create, edit and delete, visibility, delete journal, photo uploads, the entry date rule) and its tests. On the Flutter side: the journal list, filters sheet, plant timeline, 3-step New journal, New and Edit entry forms, journal and entry menus, photo viewer, and their tests.
- I reviewed, tested and committed everything myself. I ran all the git commands.

**Prompt strategy**

- **One small piece at a time:** each step was one feature and one commit, for example the API filters, then the list screen, then the filters sheet.
- **Figma as the reference:** Claude Code compared its screens with the Figma frames using test screenshots, and showed me the pictures before I committed.
- **Asked it to list what wasn't in Figma:** for example the private journal row and the "Saving..." state, so I could decide if I wanted them.
- **Gave the team rules up front:** Flutter 3.24.5 support, the import comment our CI needs, the shared theme, and no changes to shared files without asking.
- **Asked for explanations, not only code:** when I didn't understand a change, I asked what it meant before committing.

**Limitations and manual fixes**

- The photo link check in the app was looser than the website's. I asked why it wasn't the same as Django, and it was changed to work like Django's URLField.
- It added image_picker ^1.2.4, which needs Flutter 3.41, so teammates on 3.24.5 couldn't run pub get. We lowered it to 1.1.2.
- The first date rule blocked entries before the planting date. That doesn't fit a journal, so I changed it: any past date for the first entry, a new entry can't be before the plant's latest entry, and an edited entry stays between its neighbours.
- Sometimes it misread what I meant (it showed the delete sheet when I asked about the edit buttons), so I had to say it again more clearly.
- I tested the app myself in Chrome and against the Django server, including logging in, filters, forms, photos and deleting.

**What I learned**

How token auth and multipart uploads work in DRF, how provider keeps the journal state, why PWS needs SECURE_PROXY_SSL_HEADER so photo links use https, and why the app and Django should check the same rules.

### 4. Harvest Marketplace (Marcel)

<!-- Marcel adds their disclosure here. -->

### 5. Care Planning and Weather (Tahir)

Claude (Anthropic) and ChatGPT (OpenAI) were used as supporting tools. On the Flutter side I used them for questions about calling the Django API from `CareApi`, parsing the JSON into the model classes, handling failed requests and keeping the Plant care page consistent with the backend. ChatGPT mostly helped me turn my own spoken explanations into clear prompts for Claude. Claude also generated test cases for `test/care_api_test.dart` and `test/care_page_test.dart`, which I reviewed and ran myself. I made the implementation decisions and integrated every change myself. The full disclosure and the chat log are in the Django repository under [AI Disclosure](https://github.com/paramitasan/urFunFarming/blob/main/README.md#ai-disclosure).

### 6. Community Q&A Forum (Paramita)

**Tools and purpose**

- **Claude Sonnet 5.5**, used for: generating the Django REST API for the forum feature (post and reply create, edit, and delete, upvotes, mark answered, and the topics endpoint) along with its automated tests; generating the Flutter/Dart forum code (models, form validation, API service, screens, and widgets) based on the Figma design.
- **Gemini Hydrogen 4**, used for: debugging failing Flutter widget test cases, resolving analyzer lint issues, and writing additional test scenarios to improve forum coverage.
- All code was reviewed, run, and integrated by me. AI output was treated as a draft, not as finished work.

**Prompt strategy**

- **Uploaded existing code as context:** Shared relevant backend and mobile files beforehand so generated code aligned with the project's existing architecture and conventions.
- **Gave the design as images:** Uploaded the Figma screens (forum list, form, and detail views) so the Dart UI could follow the Figma design accurately.
- **Stated rules and conventions explicitly:** Defined role-based behavior and constraints upfront (for example, visitors see titles only, while posting, replying, and upvoting require login, and only authors can edit or delete their own posts and replies).
- **Worked in small, targeted steps:** Each request focused on a single goal, split into parts that could be committed separately (forum CRUD and upvote, then reply CRUD and upvote, then models, service, screens, and tests), specifying which file to edit and where.
- **Asked Claude to flag missing context:** Prompted it to list any files it still needed to inspect before proceeding to the next step.

**Limitations and manual fixes**

- Neither AI tool could execute the code directly in our environment. Everything was run and verified manually against the Django server and inside the Flutter app using a manual checklist (visitor view, search, filters, paging, forms, replies, delete confirmations, and session expiry).
- Claude could not see certain existing files (such as `market_api.dart`, `theme.dart`, `main.dart`, and the app shell), so initial drafts relied on assumptions about shared API helpers, navigation, and styling.
- **Manual fixes and changes:** Adjusted colors and styles so the UI matched `theme.dart`, fixed Dart linter warnings (such as enclosing single-line `if` statements in curly braces), and refined widget test assertions and mock responses so the test suite ran cleanly without hanging or failing.
