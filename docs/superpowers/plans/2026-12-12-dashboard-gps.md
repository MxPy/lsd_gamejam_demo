# Deska, GPS i siatka ulic — plan implementacji

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Siatka ulic, kabina z zegarami i realną kierownicą, GPS w telefonie prowadzący do losowego celu.

**Architecture:** Dane o drogach i trasa to czysta logika w `world/road_map.gd`; świat buduje z niej geometrię, a GPS i mapa ją czytają. Kokpit tylko pokazuje podany stan; `main.gd` łączy auto, GPS i kokpit.

**Tech Stack:** Godot 4.7, GDScript ze statycznym typowaniem, `AStar2D`, rysowanie `_draw()`.

**Spec:** `docs/superpowers/specs/2026-12-12-dashboard-gps-design.md` — przeczytaj razem z planem.

## Global Constraints

- Spike: proste i działające. **Żadnych nowych testów**; istniejące, które łamie celowa zmiana, popraw krótko lub usuń. To zastępuje TDD.
- Statyczne typowanie, taby, pliki `snake_case` (skill `godot-gdscript`). Komentarze po polsku, jak w projekcie.
- Sceny i węzły przez narzędzia MCP `godot-ai` (skill `godot-scene`), nie ręczna edycja `.tscn`. `project.godot` tylko przez MCP.
- Pliki `.uid` commituj razem ze skryptami. Nie ruszaj `addons/godot_ai/`, `.godot/` ani niezatwierdzonej zmiany w `CLAUDE.md`.
- Grafika to kształty rysowane w Godocie, bez plików. Kokpit skaluje się z oknem: 1152×648, 1536×648, 1152×864.
- Kokpit nie zna auta ani węzłów świata (wolno mu czytać stałe z `road_map.gd`).
- Weryfikacja zadania: `bash scripts/godot-check.sh <pliki>`, `bash scripts/run-tests.sh`, jedno uruchomienie gry (`project_run`) i `logs_read` bez błędów.

## Review Focus

- Auto poza drogą (w kwartale, poza siatką przy ścianie): trasa startuje z najbliższego punktu drogi, nie jest pusta i nic się nie wywala.
- Auto i cel na tym samym odcinku: trasa idzie prosto, nie przez skrzyżowanie.
- Otwarta mapa i klik w telefon nie psują przeciągania lewarka ani jazdy.
- Trzy rozmiary okna: kierownica, telefon, lewarek i mapa nie nachodzą na siebie i nie wychodzą poza ekran (poza dołem kierownicy).
- Kierownica w spoczynku nie zasłania tarcz ani strzałek.

---

### Task 1: Siatka ulic i trasa

**Files:**
- Create: `world/road_map.gd`
- Modify: `world/world.gd`, `tests/test_world.gd`

**Interfaces — Produces** (`road_map.gd`, `extends RefCounted`, same stałe i funkcje statyczne; współrzędne `Vector2` to `(x, z)` świata):
- `const LINES: Array[float] = [-240.0, -120.0, 0.0, 120.0, 240.0]` — osie dróg na x i na z
- `const ROAD_WIDTH := 10.0`, `const HALF_SIZE := 300.0`
- `static func nearest_road_point(point: Vector2) -> Vector2`
- `static func distance_to_road(point: Vector2) -> float` — odległość od osi najbliższej drogi
- `static func route(from: Vector2, to: Vector2) -> PackedVector2Array` — od `nearest_road_point(from)` do `nearest_road_point(to)`, przez skrzyżowania
- `static func length(points: PackedVector2Array) -> float`

- [ ] **Step 1: Napisz `road_map.gd`.** `route`: `AStar2D` z 25 skrzyżowaniami; dołóż punkt startu i celu, każdy połącz z dwoma skrzyżowaniami na końcach jego odcinka; gdy leżą na tym samym odcinku, połącz je też bezpośrednio.
- [ ] **Step 2: Przebuduj `world.gd`** wg sekcji „Świat” specu. Teren i ściany z `RoadMap.HALF_SIZE`; drogi wzdłuż x pełne, wzdłuż z cięte między nimi (bez nakładania płaszczyzn); linia środkowa w węźle `CentreLine` (dzieci to `MeshInstance3D`); słupki i niskie bryły przy drogach ≥ 8 m od każdej osi (grupa `obstacle`); duże bryły wewnątrz kwartałów; stały `SEED`. Usuń stałe i funkcje dawnej pętli.
- [ ] **Step 3: Popraw `test_world.gd`:** `distance_to_road` z `RoadMap` z nowymi wartościami, liczba przeszkód `> 0` zamiast 30, kreski na osiach i dłuższym bokiem wzdłuż swojej drogi.
- [ ] **Step 4: Weryfikacja** (Global Constraints). Oczekiwane: `failed=0`, brak błędów w logach.
- [ ] **Step 5: Commit** `feat: replace the loop road with a street grid`

### Task 2: Deska rozdzielcza, zegary, kierownica i menu debug

**Files:**
- Create: `ui/gauge.gd`, `ui/debug_menu.gd`
- Modify: `car/car.gd`, `car/drivetrain.gd`, `ui/cockpit.gd`, `ui/cockpit.tscn`, `ui/steering_wheel.gd`, `ui/gear_lever.gd` (tylko oprawa), `main.gd`, `tests/test_cockpit.gd`, `project.godot` (przez `input_map_manage`)

**Interfaces — Produces:**
- `Drivetrain.engine_rpm(speed: float, gear: int, throttle: bool, clutch: bool) -> float` — docelowe obroty wg specu (900 jałowe, 6500 na prędkości maks. biegu, max 8000, 5000 na luzie/sprzęgle z gazem)
- `car.gd`: `var rpm: float` — dochodzi do celu przez `move_toward`, ok. 10000 obr/min na sekundę; `_STEER_RATE := 1.0`
- `cockpit.gd`: `show_state(speed_kmh: float, rpm: float, gear: int, clutch: bool, steer: float, left: bool, right: bool) -> void`; obrót kierownicy `steer * deg_to_rad(450.0)`
- `gauge.gd` (`extends Control`): `@export` `max_value: float`, `major_step: float`, `red_from: float` (< 0 = brak), `label_divisor: float`, `caption: String`; `var value: float` z `queue_redraw()`
- `debug_menu.gd`: `show_values(speed_kmh: float, rpm: float, gear: int, clutch: bool, wheel_degrees: float) -> void`; akcja `debug_toggle` = F1, domyślnie ukryte
- Węzły z unikalną nazwą w kokpicie: `%Dashboard`, `%SteeringWheel`, `%GearLever`, `%Speedometer`, `%Tachometer`, `%LeftArrow`, `%RightArrow`, `%DebugMenu`

- [ ] **Step 1: Model obrotów i wolniejszy skręt** w `drivetrain.gd` i `car.gd`.
- [ ] **Step 2: Dodaj akcję `debug_toggle`** (F1) przez `input_map_manage`.
- [ ] **Step 3: Przebuduj kokpit** wg szkicu „Deska” w specu: daszek z prędkościomierzem (0–140, co 20) i obrotomierzem (0–8000, co 1000, opis ÷1000, czerwone od 6500), żółte strzałki między nimi (zgaszone jako ciemny zarys), większa kierownica po lewej z zegarami widocznymi przez wieniec, nawiewy pośrodku z wolnym miejscem na telefon (Task 3), konsola z lewarkiem po prawej. `%Dashboard` zaczyna się poniżej połowy ekranu. Usuń `SpeedLabel`, `GearLabel`, `ClutchLabel` i strzałki w rogach.
- [ ] **Step 4: Menu debug** i podpięcie `rpm` w `main.gd`.
- [ ] **Step 5: Popraw `test_cockpit.gd`:** nowa sygnatura `show_state`, obrót `steer * deg_to_rad(450.0)` (porównuj bez zawijania kąta), usuń `test_show_state_updates_labels`.
- [ ] **Step 6: Weryfikacja** (Global Constraints) oraz jeden `editor_screenshot` działającej gry, żeby sprawdzić układ (Review Focus: kierownica a zegary).
- [ ] **Step 7: Commit** `feat: rebuild the dashboard with gauges, a real steering ratio and a debug menu`

### Task 3: GPS, telefon i mapa

**Files:**
- Create: `world/gps.gd`, `ui/phone.gd`, `ui/map_view.gd`
- Modify: `ui/cockpit.gd`, `ui/cockpit.tscn`, `main.gd`

**Interfaces — Consumes:** `RoadMap` z Task 1, kokpit z Task 2.

**Produces:**
- `gps.gd` (`extends RefCounted`): `var destination: Vector2`, `var route: PackedVector2Array`, `var distance: float`, `var arrived: bool`; `func update(car_position: Vector2, delta: float) -> void`. Stałe: `ARRIVAL_RADIUS := 12.0`, `MIN_ROUTE := 300.0`, `ARRIVAL_PAUSE := 3.0`, `REFRESH := 0.25`. Cel losowy (`randomize`), na drodze; dojazd liczony w linii prostej.
- `cockpit.gd`: `show_gps(route: PackedVector2Array, car_position: Vector2, car_heading: Vector2, destination: Vector2, distance: float, arrived: bool) -> void`
- `phone.gd`: `signal clicked`; tekst „1,20 km” (`"%.2f km" % (distance / 1000.0)`, przecinek) albo „Jesteś na miejscu”
- `map_view.gd`: ulice z `RoadMap.LINES`, trasa, strzałka auta, znacznik celu, dystans; -Z u góry; `mouse_filter = STOP`; leży nad deską, nie zasłania lewarka

- [ ] **Step 1: `gps.gd`.**
- [ ] **Step 2: Telefon i mapa** w kokpicie: telefon w uchwycie na środku deski; mapę otwiera/zamyka klik w telefon, zamyka też klik w mapę i Esc (`ui_cancel`).
- [ ] **Step 3: `main.gd`:** tworzy GPS, co klatkę woła `update` z `(x, z)` auta i `show_gps` z kierunkiem `(-basis.z.x, -basis.z.z)`.
- [ ] **Step 4: Weryfikacja** (Global Constraints) oraz `editor_screenshot` z otwartą mapą.
- [ ] **Step 5: Commit** `feat: add the phone GPS with a random destination`
