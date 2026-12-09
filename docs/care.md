# Plant care: mobile scope and API

Module 5 · Tahir Ahmad · urFunFarming, PBP 2026/27

**Goal.** A grower in Jakarta keeps a to-do list for each planting, and plans it around the hourly BMKG forecast instead of guessing. A successful demo goes from a task created on the website to the same task in the app, from a limit changed in the app to a forecast hour that stops being green, and from a status tapped on the phone back to the same row in the database.

| User | In scope | Boundary |
| --- | --- | --- |
| Visitor | Nothing. The whole module is grower only | 401 with no token; the Plant care tab is not offered |
| Buyer | Nothing | 403 with the website's wording about the grower role |
| Grower | Own tasks, own plantings, own weather limits, the forecast for the registered village | Another grower's task is a 404, never a peek at it |
| Owner of a task | Create, edit, change status, delete | The owner comes from the token, never from the request body |

**Mobile flow:** Plant care → today's forecast with the green hours → the status filters with their counts → a task → Edit, Mark in progress, Mark completed or Delete. Add task opens the form, where the planting picker holds exactly what the website's dropdown holds. Change opens the limits sheet, and saving it recolours the forecast at once. Times are Jakarta local time, supplied by BMKG for the village in the grower's profile, not a street address. There is no notification, no calendar export and no sharing. An empty list, an expired token, a buyer, a form mistake and a weather outage are each handled explicitly.

### How the parts fit

Module owner: Tahir Ahmad, NPM 2606816466. The app has one sign-in, kept in `MarketApi.session`. Care reads the token from there through a callback, so it adds no second login and never imports the marketplace module. A rejected token is handed back to the shell, which drops the session the way `AuthApi` does.

| File | Responsibility |
| --- | --- |
| lib/screens/app_shell.dart | Builds one CareApi and opens CarePage with it; passes the token reader and the rejected-token callback |
| lib/care/screens/care_page.dart | Forecast card, limits row and sheet, task list with filters, sorts, counts and the row menu |
| lib/care/screens/task_form.dart | Create and edit a task; only the planting and the date are checked here |
| lib/care/care_api.dart, care_bootstrap.dart | HTTP, token header, JSON, the models, and the API origin |
| Django care/api_urls.py, api_views.py | URLs, authorization, filters, sorts, paging and the response shape |
| Django care/serializers.py, permissions.py | Output only; the labels and the object check |
| Django care/models.py, forms.py, planning.py | Data and rules shared with the website, unchanged by this module |
| Django weather/services.py | The cached BMKG forecast, shared with the website's weather card |

Validation never lives in the serializers. A request body goes through the website's own `CareTaskForm`, `StatusForm` and `CareSettingsForm`, so the app and the website share the rules and the messages word for word. The list filters, the four sorts and the status counts are written out again in `api_views.py` rather than pulled out of `care/views.py`, because the website was already handed in and its view stays untouched.

### API contract

The URLs start with **/api/care/**. Every one of them is grower only. Requests send `Accept: application/json`, and `Authorization: Token TOKEN` for the token. Write requests use `application/json`. `Bearer` does not work.

| Method & path | Access | Response |
| --- | --- | --- |
| GET /api/care/tasks/ | Grower | 200: count, page, num_pages, totals, results; 10 per page |
| POST /api/care/tasks/ | Grower | 201: the task |
| GET /api/care/tasks/{id}/ | Owner | 200: the task |
| PUT /api/care/tasks/{id}/ | Owner | 200: the task; every field again |
| DELETE /api/care/tasks/{id}/ | Owner | 204: no body |
| POST /api/care/tasks/{id}/status/ | Owner | 200: the task, with the new status |
| GET /api/care/my-plantings/ | Grower | 200: same wrapper without totals; only own plantings |
| GET /api/care/settings/ | Grower | 200: the three limits, their defaults, updated_at |
| PUT /api/care/settings/ | Grower | 200: the saved limits |
| GET /api/care/weather/ | Grower | 200: today, later and best_times; 200 even when BMKG is silent |

The list takes `status` (todo, in_progress, completed or all, default todo), `sort` (soonest, latest, plant or newest, default soonest) and `page`. An unknown value falls back to the default rather than failing. `totals` counts all of the grower's tasks per status, not only the ones left after filtering, so the app can label its tabs while a filter is on.

A task carries `activity`, `planting` (an id from my-plantings), `title`, `target_date` as YYYY-MM-DD, `target_time` as HH:MM or left out, `notes` and `status`. A blank title becomes the activity and the plant, so an empty title field gives "Water Cherry tomato". `target_time` comes back as null when there is none, `notes` as an empty string, never null. Each task also carries `activity_label`, `status_label` and `planting_label`, the last being the text the website's dropdown shows.

~~~json
{"activity":"water","planting":21,"title":"","target_date":"2026-12-10","target_time":"06:30","notes":"Soak until it drains.","status":"todo"}
~~~

POST this to the collection, read the id from the reply, then POST `{"status":"completed"}` to its status route. A form mistake gives 400 with the message under its field name, a non-object body gives 400 under `__all__`, no token gives 401, a buyer gives 403 and another grower's task gives 404. Choosing a planting that is not yours is a 400 on the planting field, not a 403, because the website's form refuses the choice.

`GET /api/care/weather/` never fails on the upstream server. When BMKG is silent, `available` is false, `error` carries the reason and `today.slots`, `later` and `best_times` are empty, still with HTTP 200, so a quiet forecast cannot take the task list down. Every forecast hour carries `good`, true when it is inside all three limits, which is what paints the hour green.

### Local demo

Use sibling checkouts named **urFunFarming** (Django) and **urFunFarming_mobile** (Flutter). In the Django checkout, with its virtual environment active:

~~~sh
python manage.py migrate && python manage.py seed_demo && python manage.py runserver
~~~

`seed_demo` creates demo growers with gardens, plantings and care tasks, and is safe to run more than once. In the mobile checkout, against that server:

~~~sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
~~~

`10.0.2.2` is how the Android emulator reaches the computer; use `http://localhost:8000` for a desktop or web build. Sign in as one of the seeded growers, the local demo password is the `DEMO_PASSWORD` setting in the web repo, then open **Plant care** from the grower tools. Without `--dart-define` the app talks to PWS, which needs this module's Django side deployed first, otherwise `/api/care/` answers 404.

Repeat the checks with `flutter test test/care_api_test.dart test/care_page_test.dart` in the mobile repo, or `python manage.py test care` in the Django environment. The Django side has 30 API tests next to the 45 website tests; the mobile side has 25 across the client and the page. No test calls BMKG: `weather/testing.py` patches it, so the suite runs without a network.

**Sources / AI:** Prepared with Claude Code (Anthropic) against the [web project](https://github.com/paramitasan/urFunFarming), the [group auth API](https://github.com/paramitasan/urFunFarming/blob/main/docs/API_AUTH.md), [BMKG weather data](https://data.bmkg.go.id/prakiraan-cuaca/) and the [official final project brief](https://pbp.cs.ui.ac.id/assignments/group/finalterm.html). The module's AI disclosure is in the web repo's README.
